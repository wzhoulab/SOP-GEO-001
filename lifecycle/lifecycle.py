#!/usr/bin/env python3
"""SOP-GEO-001 lifecycle: install, upgrade and uninstall.

Adopted from the BENEDICT lifecycle reference (see
`templates/lifecycle/README.md` at BENEDICT main
`3081ead99eb349053aca5753caf92fc9a294c239`, component blob
`fdeccd286262842f60efc09512cfb2861adcce50`) and maintained locally as the single
implementation for all three operations. Python standard library only.

Product identity and payload mappings come from the bundle's existing
`RELEASE_MANIFEST.json`. The installed `INSTALL_MANIFEST.json` records the actual
owned objects. No scientific runtime, repair, network or version-discovery
operations are performed here.

GEO-specific adaptations, kept deliberately small:
* members use the existing `bundle_sha256` digest and `bundle_only` disposition;
* the builder-generated `RELEASE_MANIFEST.json` member is reserved, not a payload;
* the one-time transition from the known v1.5.0 installation
  (`schema_version == "sop-geo-001-install-manifest-v1"`) is implemented here as a
  bounded adoption step, not a general historical-compatibility layer.
"""

from __future__ import annotations

import errno
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import stat
import subprocess
import sys
import tarfile
import tempfile

PRODUCT = 'SOP-GEO-001'
LEGACY_SCHEMA = 'sop-geo-001-install-manifest-v1'
LEGACY_VERSION = '1.5.0'
LEGACY_INSTALL_RECORD = '.local/share/SOP-GEO-001/INSTALL_MANIFEST.json'
RELEASE_RECORD_NAME = 'RELEASE_MANIFEST.json'


class InstallError(Exception):
    pass


class RestorationError(InstallError):
    """The transient control backup must survive this failed lifecycle action."""


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open('rb') as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b''):
            digest.update(block)
    return digest.hexdigest()


def safe_relative(value: str) -> str:
    if not isinstance(value, str) or not value or '\\' in value:
        raise InstallError('Unsafe relative path in product record.')
    if PurePosixPath(value).is_absolute() or any(p in {'', '.', '..'} for p in value.split('/')):
        raise InstallError(f'Unsafe relative path: {value!r}')
    if any(ord(c) < 32 or ord(c) == 127 for c in value):
        raise InstallError('Control character in product path.')
    return value


def owned_path(root: Path, relative: str) -> Path:
    """Do not follow symlinks in any existing controlled path component."""
    parts = safe_relative(relative).split('/')
    current = root
    for index, part in enumerate(parts):
        current = current / part
        if current.is_symlink():
            raise InstallError(f'Symlink in product path: {current}')
        if current.exists() and index < len(parts) - 1 and not current.is_dir():
            raise InstallError(f'Non-directory product parent: {current}')
    return current


def read_json(path: Path) -> dict:
    try:
        value = json.loads(path.read_text(encoding='utf-8'))
    except (OSError, ValueError) as error:
        raise InstallError(f'Cannot read product record {path}: {error}') from error
    if not isinstance(value, dict):
        raise InstallError(f'Expected an object in {path}')
    return value


def version_tuple(value: str) -> tuple[int, int, int]:
    if not isinstance(value, str) or not re.fullmatch(r'[0-9]+\.[0-9]+\.[0-9]+', value):
        raise InstallError('Product version must have the form major.minor.patch.')
    return tuple(int(part) for part in value.split('.'))


def validate_identity(record: dict) -> tuple[str, str]:
    product, version = record.get('product'), record.get('version')
    if not isinstance(product, str) or not re.fullmatch(r'[A-Za-z][A-Za-z0-9_-]*', product):
        raise InstallError('Invalid product command name.')
    version_tuple(version)
    return product, version


def validate_target(relative: str, product: str, version: str) -> str:
    relative = safe_relative(relative)
    product_root = f'.local/share/{product}'
    if relative not in {f'.local/bin/{product}', f'{product_root}/lifecycle.py'} and not relative.startswith(f'{product_root}/releases/{version}/'):
        raise InstallError(f'Target is outside this product release: {relative}')
    return relative


def check_file(path: Path, record: dict) -> None:
    if not path.is_file() or path.is_symlink():
        raise InstallError(f'Missing or unsafe product file: {path}')
    if record.get('mode') not in {'0644', '0755'}:
        raise InstallError(f'Invalid mode declaration: {path}')
    if format(stat.S_IMODE(path.stat().st_mode), '04o') != record['mode']:
        raise InstallError(f'Product file mode mismatch: {path}')
    declared = record.get('sha256')
    if not isinstance(declared, str) or not re.fullmatch(r'[0-9a-f]{64}', declared):
        raise InstallError(f'Invalid file digest declaration: {path}')
    if sha256_file(path) != declared:
        raise InstallError(f'Product file checksum mismatch: {path}')


def regular_files(root: Path) -> set[str]:
    result = set()
    for path in root.rglob('*'):
        if path.is_symlink() or not (path.is_dir() or path.is_file()):
            raise InstallError(f'Unexpected file type: {path}')
        if path.is_file():
            result.add(path.relative_to(root).as_posix())
    return result


def declared_members(manifest: dict) -> list[dict]:
    """Normalise the existing GEO release declaration into installed members."""
    product, version = validate_identity(manifest)
    members = manifest.get('members')
    if not isinstance(members, list) or not members:
        raise InstallError('Bundle has no declared members.')
    sources, targets, installed = set(), set(), []
    for member in members:
        if not isinstance(member, dict):
            raise InstallError('Invalid bundle member.')
        source = safe_relative(member.get('bundle_path'))
        if source in sources:
            raise InstallError(f'Duplicate bundle member: {source}')
        sources.add(source)
        if source == RELEASE_RECORD_NAME:
            # Builder-generated record, not a payload member.
            continue
        if member.get('install_disposition') == 'bundle_only':
            if member.get('installed_relative_path') not in {None, '-', ''}:
                raise InstallError('Bundle-only member has an installed target.')
            continue
        if member.get('install_disposition') != 'installed':
            raise InstallError('Invalid installation disposition.')
        target = validate_target(member.get('installed_relative_path'), product, version)
        if target in targets:
            raise InstallError(f'Duplicate installed target: {target}')
        targets.add(target)
        digest = member.get('bundle_sha256')
        if not isinstance(digest, str) or not re.fullmatch(r'[0-9a-f]{64}', digest):
            raise InstallError(f'Invalid file identity in release declaration: {source}')
        if member.get('mode') not in {'0644', '0755'}:
            raise InstallError(f'Invalid mode declaration: {source}')
        installed.append({'path': target, 'sha256': digest, 'mode': member['mode']})
    if f'.local/bin/{product}' not in targets:
        raise InstallError('Bundle and installed product entrypoints must be declared.')
    return installed


def installation_record(manifest: dict, identity: str) -> dict:
    """Derive installed ownership from the existing release declaration."""
    product, version = validate_identity(manifest)
    installed = declared_members(manifest)
    release_record = f'.local/share/{product}/releases/{version}/{RELEASE_RECORD_NAME}'
    paths = {entry['path'] for entry in installed}
    if release_record in paths:
        raise InstallError('Installed release manifest path is reserved.')
    installed.append({'path': release_record, 'sha256': identity, 'mode': '0644'})
    return {'product': product, 'version': version, 'release_identity': identity,
            'files': sorted(installed, key=lambda item: item['path'])}


def validate_bundle(bundle: Path) -> tuple[dict, dict]:
    manifest_path = owned_path(bundle, RELEASE_RECORD_NAME)
    manifest = read_json(manifest_path)
    record = installation_record(manifest, sha256_file(manifest_path))
    for member in manifest['members']:
        if member.get('bundle_path') == RELEASE_RECORD_NAME:
            continue
        digest = member.get('bundle_sha256')
        if not isinstance(digest, str):
            continue  # builder-generated bundle-only member with no payload digest
        check_file(owned_path(bundle, member['bundle_path']),
                   {'mode': member.get('mode'), 'sha256': digest})
    sources = {member['bundle_path'] for member in manifest['members']}
    if regular_files(bundle) != sources | {RELEASE_RECORD_NAME}:
        raise InstallError('Bundle contains missing or undeclared files.')
    return manifest, record


def read_installation(home: Path, product: str, retiring_paths: set[str] | None = None, *, for_uninstall: bool = False) -> dict | None:
    """Uninstall alone tolerates absent payload and preserves unlisted content."""
    validate_identity({'product': product, 'version': '0.0.0'})
    product_relative = f'.local/share/{product}'
    product_root = owned_path(home, product_relative)
    launcher = owned_path(home, f'.local/bin/{product}')
    manifest_path = owned_path(home, f'{product_relative}/INSTALL_MANIFEST.json')
    if not manifest_path.exists():
        if launcher.exists() or (product_root.exists() and (not product_root.is_dir() or any(product_root.iterdir()))):
            raise InstallError('Existing product content has no installation record; nothing was changed.')
        return None
    current = read_json(manifest_path)
    if current.get('schema_version') == LEGACY_SCHEMA:
        raise InstallError('A v1.5.0 installation is present; run ./SOP-GEO-001 --upgrade from the verified new bundle root to adopt it.')
    current_product, current_version = validate_identity(current)
    if current_product != product:
        raise InstallError('Installed product identity conflict.')
    release_record = f'{product_relative}/releases/{current_version}/{RELEASE_RECORD_NAME}'
    required = {f'.local/bin/{product}', f'{product_relative}/lifecycle.py', release_record}
    files = current.get('files')
    if not isinstance(files, list) or not files:
        raise InstallError('Installation record has no owned files.')
    paths = set()
    for entry in files:
        if not isinstance(entry, dict):
            raise InstallError('Invalid installation file record.')
        relative = validate_target(entry.get('path'), product, current_version)
        if relative in paths:
            raise InstallError('Duplicate installed file record.')
        paths.add(relative)
        target = owned_path(home, relative)
        if not for_uninstall or relative in required or target.exists():
            check_file(target, entry)
    if f'.local/bin/{product}' not in paths:
        raise InstallError('Installation record omits the stable command.')
    release_entry = next((entry for entry in files if entry['path'] == release_record), None)
    if release_entry is None or release_entry['sha256'] != current.get('release_identity'):
        raise InstallError('Installed release identity is missing or inconsistent.')
    release = read_json(home / release_record)
    if validate_identity(release) != (product, current_version):
        raise InstallError('Installed release manifest identity conflict.')
    if installation_record(release, current['release_identity']) != current:
        raise InstallError('Installation record does not match the release declaration; nothing was changed.')
    if for_uninstall:
        if not required <= paths:
            raise InstallError('Required lifecycle controls are not declared; explicit product migration is required.')
        return current
    actual = {f'{product_relative}/{p}' for p in regular_files(product_root)}
    expected_paths = paths - {f'.local/bin/{product}'} | {f'{product_relative}/INSTALL_MANIFEST.json'}
    if actual - expected_paths - (retiring_paths or set()) or expected_paths - actual:
        raise InstallError('Unknown or missing installed content; nothing was changed.')
    return current


def inspect_installation(home: Path, expected: dict) -> bool:
    """Return True only for an intact byte-identical installation; never write."""
    product, version = validate_identity(expected)
    current = read_installation(home, product)
    if current is None:
        return False
    current_version = current['version']
    if version_tuple(current_version) < version_tuple(version):
        raise InstallError(f'{product} {current_version} is installed; run {product} --upgrade from Home.')
    if version_tuple(current_version) > version_tuple(version):
        raise InstallError(f'{product} {current_version} is newer; --install does not downgrade.')
    if current != expected:
        raise InstallError('Same-version product identity conflict; nothing was changed.')
    return True


def make_parents(path: Path, home: Path, created: list[Path]) -> None:
    if path == home:
        return
    owned_path(home, path.relative_to(home).as_posix())
    if path.exists():
        if not path.is_dir() or not os.access(path, os.W_OK | os.X_OK):
            raise InstallError(f'Installation directory is not usable: {path}')
        return
    make_parents(path.parent, home, created)
    try:
        path.mkdir()
        created.append(path)
    except FileExistsError:
        if path.is_symlink() or not path.is_dir():
            raise InstallError(f'Installation parent changed: {path}')


def post_activation_probe(home: Path, record: dict, *, check_help: bool = False) -> None:
    result = subprocess.run(
        [str(home / '.local/bin' / record['product']), '--version'],
        cwd=home, env={**os.environ, 'HOME': str(home), 'PYTHONDONTWRITEBYTECODE': '1'},
        capture_output=True, text=True, timeout=30, check=False,
    )
    if result.returncode != 0 or result.stdout.split()[:2] != [record['product'], record['version']]:
        raise InstallError('Installed --version check failed; no scientific task was run.')
    if check_help:
        result = subprocess.run(
            [str(home / '.local/bin' / record['product']), '--help'],
            cwd=home, env={**os.environ, 'HOME': str(home), 'PYTHONDONTWRITEBYTECODE': '1'},
            capture_output=True, text=True, timeout=30, check=False,
        )
        if result.returncode != 0 or not result.stdout.strip():
            raise InstallError('Installed --help check failed; no scientific task was run.')


def stage_bundle(bundle: Path, stage: Path, manifest: dict, record: dict) -> str:
    """Prepare exactly the same payload and installation record for either action."""
    for member in manifest['members']:
        if member.get('install_disposition') != 'installed':
            continue
        if member.get('bundle_path') == RELEASE_RECORD_NAME:
            continue
        target = stage / member['installed_relative_path']
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(bundle / member['bundle_path'], target)
        target.chmod(int(member['mode'], 8))
        check_file(target, {'mode': member['mode'], 'sha256': member['bundle_sha256']})
    release_record = f'.local/share/{record["product"]}/releases/{record["version"]}/{RELEASE_RECORD_NAME}'
    staged_manifest = stage / release_record
    staged_manifest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(bundle / RELEASE_RECORD_NAME, staged_manifest)
    staged_manifest.chmod(0o644)
    check_file(staged_manifest, {'mode': '0644', 'sha256': record['release_identity']})
    install_record = f'.local/share/{record["product"]}/INSTALL_MANIFEST.json'
    staged_record = stage / install_record
    staged_record.write_text(json.dumps(record, indent=2, sort_keys=True) + '\n', encoding='utf-8')
    staged_record.chmod(0o644)
    return install_record


def user_home(home: Path) -> Path:
    if not home.is_absolute() or home == Path('/') or home.is_symlink() or not home.is_dir():
        raise InstallError('HOME must be an existing absolute user directory, not filesystem root.')
    return home.resolve(strict=True)


def install_bundle(bundle: Path, home: Path) -> str:
    bundle = bundle.resolve(strict=True)
    if Path.cwd().resolve() != bundle:
        raise InstallError(f'Run --install from the extracted bundle root: {bundle}')
    home = user_home(home)
    manifest, record = validate_bundle(bundle)
    if record['product'] != PRODUCT:
        raise InstallError('Bundle belongs to a different product.')
    if legacy_installation(home) is not None:
        raise InstallError(
            'An existing v1.5.0 installation was found; run ./SOP-GEO-001 '
            '--upgrade from the verified new bundle root to adopt it.'
        )
    if inspect_installation(home, record):
        return f'ALREADY_INSTALLED: {record["product"]} {record["version"]}; no files changed.'
    # Check every final path before creating even the staging directory.
    for entry in record['files']:
        target = owned_path(home, entry['path'])
        if target.exists():
            raise InstallError(f'Installation target already exists: {target}')
    created_dirs: list[Path] = []
    published: list[tuple[Path, int, int]] = []
    stage = None
    try:
        make_parents(home / '.local/share', home, created_dirs)
        stage = Path(tempfile.mkdtemp(prefix=f'.{record["product"]}-install-', dir=home / '.local/share'))
        install_record = stage_bundle(bundle, stage, manifest, record)
        launcher = f'.local/bin/{record["product"]}'
        order = [entry['path'] for entry in record['files'] if entry['path'] != launcher] + [install_record, launcher]
        for relative in order:
            target = owned_path(home, relative)
            make_parents(target.parent, home, created_dirs)
            # Atomic no-clobber publication. Hard-link staging stays within ~/.local.
            source = stage / relative
            source_stat = source.stat()
            os.link(source, target)
            published.append((target, source_stat.st_dev, source_stat.st_ino))
        inspect_installation(home, record)
        post_activation_probe(home, record)
        shutil.rmtree(stage)
        stage = None
    except BaseException as error:
        cleanup_errors = []
        for target, device, inode in reversed(published):
            try:
                owned_path(home, target.relative_to(home).as_posix())
                current = target.lstat()
                if (current.st_dev, current.st_ino) != (device, inode):
                    raise InstallError('Path changed after publication; preserved.')
                target.unlink()
            except FileNotFoundError:
                pass
            except (OSError, InstallError) as cleanup_error:
                cleanup_errors.append(f'{target}: {cleanup_error}')
        if stage is not None:
            try:
                shutil.rmtree(stage)
            except OSError as cleanup_error:
                cleanup_errors.append(f'{stage}: {cleanup_error}')
        for directory in reversed(created_dirs):
            try:
                directory.rmdir()
            except FileNotFoundError:
                pass
            except OSError as cleanup_error:
                cleanup_errors.append(f'{directory}: {cleanup_error}')
        if cleanup_errors:
            raise InstallError(f'Installation failed: {error}; cleanup incomplete: ' + '; '.join(cleanup_errors)) from error
        raise
    return f'INSTALLED: {record["product"]} {record["version"]}'


def legacy_installation(home: Path) -> dict | None:
    """Return the known v1.5.0 installation record, or None for any other state."""
    path = home / LEGACY_INSTALL_RECORD
    if not path.is_file() or path.is_symlink():
        return None
    try:
        record = read_json(path)
    except InstallError:
        return None
    if record.get('schema_version') != LEGACY_SCHEMA:
        return None
    return record


def legacy_owned_path(relative: str) -> bool:
    """Membership in the approved v1.5.0 installation layout.

    Only the documented v1.5.0 control paths and the 1.5.0 release directory
    are product-owned. A release declaration or installation record naming
    another product, a project file or another HOME-relative location is
    rejected even when the two records agree.
    """
    product_root = f'.local/share/{PRODUCT}'
    release_prefix = f'{product_root}/releases/{LEGACY_VERSION}/'
    return relative in {
        f'.local/bin/{PRODUCT}',
        f'{product_root}/dependency_preflight.sh',
        f'{product_root}/uninstall.sh',
        LEGACY_INSTALL_RECORD,
    } or relative.startswith(release_prefix)


def legacy_release_members(home: Path) -> dict[str, dict]:
    """Derive the expected v1.5.0 installed membership from its own declaration.

    The old installer mapped the release declaration's installed members onto
    the documented targets and handled the builder-generated release manifest
    and the installation record itself specially. Every declared target must
    also lie inside the fixed legacy layout: agreement between the declaration
    and the installation record does not authorize ownership elsewhere.
    """
    product_root = f'.local/share/{PRODUCT}'
    release_prefix = f'{product_root}/releases/{LEGACY_VERSION}/'
    release_record = f'{release_prefix}{RELEASE_RECORD_NAME}'
    release = read_json(home / release_record)
    if validate_identity(release) != (PRODUCT, LEGACY_VERSION):
        raise InstallError('Existing v1.5.0 release declaration identity conflict.')
    members = release.get('members')
    if not isinstance(members, list) or not members:
        raise InstallError('Existing v1.5.0 release declaration has no members.')
    expected: dict[str, dict] = {}
    for member in members:
        if not isinstance(member, dict):
            raise InstallError('Existing v1.5.0 release declaration member is invalid.')
        disposition = member.get('install_disposition')
        if disposition == 'bundle_only':
            continue
        if disposition != 'installed':
            raise InstallError('Existing v1.5.0 release declaration has an invalid installation disposition.')
        relative = safe_relative(member.get('installed_relative_path'))
        if not legacy_owned_path(relative):
            raise InstallError(
                'Existing v1.5.0 release declaration targets a path outside the documented '
                f'layout: {relative}'
            )
        if relative in expected:
            raise InstallError(f'Existing v1.5.0 release declaration has a duplicate member: {relative}')
        if member.get('mode') not in {'0644', '0755'}:
            raise InstallError(f'Existing v1.5.0 release declaration has an invalid mode: {relative}')
        digest = member.get('bundle_sha256')
        if relative == release_record:
            # The declaration cannot carry its own digest; its bytes are
            # verified through the installation record's entry.
            expected[relative] = {'path': relative, 'sha256': None, 'mode': member['mode']}
            continue
        if not isinstance(digest, str) or not re.fullmatch(r'[0-9a-f]{64}', digest):
            raise InstallError(f'Existing v1.5.0 release declaration has an invalid file identity: {relative}')
        expected[relative] = {'path': relative, 'sha256': digest, 'mode': member['mode']}
    if release_record not in expected:
        raise InstallError('Existing v1.5.0 release declaration omits itself.')
    expected[LEGACY_INSTALL_RECORD] = {'path': LEGACY_INSTALL_RECORD, 'sha256': None, 'mode': '0644'}
    return expected


def legacy_unclaimed_content(home: Path, expected: dict[str, dict]) -> list[str]:
    """Report content in v1.5.0 product locations that no declaration owns.

    User-added or foreign content must survive migration. The bounded adoption
    refuses before publication when it cannot distinguish such content from
    product files instead of adopting or deleting it.
    """
    product_root = home / f'.local/share/{PRODUCT}'
    if not product_root.is_dir():
        return []
    owned_directories = set()
    for relative in expected:
        parent = Path(relative).parent
        while parent != Path('.'):
            owned_directories.add(parent.as_posix())
            parent = parent.parent
    unclaimed = []
    for path in sorted(product_root.rglob('*')):
        relative = path.relative_to(home).as_posix()
        if path.is_symlink() or not (path.is_dir() or path.is_file()):
            unclaimed.append(relative)
        elif path.is_dir():
            if relative not in owned_directories:
                unclaimed.append(relative)
        elif relative not in expected:
            unclaimed.append(relative)
    return unclaimed


def verify_legacy_installation(home: Path, legacy: dict) -> list[dict]:
    """Verify the exact known v1.5.0 layout against its declared membership.

    Expected installed membership comes from the release declaration and the
    old installer's mapping, never from the installation record's self-declared
    paths alone. Claimed files are cross-checked against declared paths,
    digests and modes; unclaimed content refuses the adoption before any
    installed bytes change.
    """
    release_prefix = f'.local/share/{PRODUCT}/releases/{LEGACY_VERSION}/'
    release_record = f'{release_prefix}{RELEASE_RECORD_NAME}'
    if legacy.get('product') != PRODUCT or legacy.get('version') != LEGACY_VERSION:
        raise InstallError('Existing installation is not the supported v1.5.0 layout.')
    if legacy.get('install_scope') != 'user' or legacy.get('active_release') != LEGACY_VERSION:
        raise InstallError('Existing v1.5.0 installation record is inconsistent.')
    expected = legacy_release_members(home)
    files = legacy.get('files')
    if not isinstance(files, list) or not files:
        raise InstallError('Existing v1.5.0 installation has no owned files.')
    verified, seen = [], set()
    for entry in files:
        if not isinstance(entry, dict):
            raise InstallError('Existing v1.5.0 installation file record is invalid.')
        relative = safe_relative(entry.get('path'))
        if relative in seen:
            raise InstallError(f'Existing v1.5.0 installation record has a duplicate path: {relative}')
        seen.add(relative)
        declared = expected.get(relative)
        if declared is None:
            raise InstallError(
                'Existing v1.5.0 installation record owns a path that is not a declared '
                f'release member: {relative}'
            )
        if declared['sha256'] is not None and entry.get('sha256') != declared['sha256']:
            raise InstallError(
                f'Existing v1.5.0 installation record disagrees with the release declaration: {relative}'
            )
        if entry.get('mode') != declared['mode']:
            raise InstallError(
                f'Existing v1.5.0 installation record disagrees with the declared mode: {relative}'
            )
        if relative == LEGACY_INSTALL_RECORD:
            continue
        target = owned_path(home, relative)
        check_file(target, entry)
        verified.append({'path': relative, 'sha256': entry['sha256'], 'mode': entry['mode']})
    missing = sorted(set(expected) - seen)
    if missing:
        raise InstallError(
            'Existing v1.5.0 installation record omits declared release members: '
            + ', '.join(missing)
        )
    release_entry = next((item for item in verified if item['path'] == release_record), None)
    if release_entry is None or not isinstance(release_entry['sha256'], str) or \
            not re.fullmatch(r'[0-9a-f]{64}', release_entry['sha256']):
        raise InstallError('Existing v1.5.0 release declaration is not verified by its installation record.')
    for path_key, digest_key in (
        ('launcher_path', 'launcher_sha256'),
        ('engine_path', 'engine_sha256'),
        ('uninstaller_path', 'uninstaller_sha256'),
    ):
        declared_path, declared_digest = legacy.get(path_key), legacy.get(digest_key)
        entry = next((item for item in verified if item['path'] == declared_path), None)
        if entry is None or entry['sha256'] != declared_digest:
            raise InstallError(f'Existing v1.5.0 {path_key} is missing or inconsistent.')
    # Bind the known v1.5.0 baseline: the documented engine filename must be a
    # declared member at the documented path.
    if legacy.get('engine_path') != f'{release_prefix}SOP_GEO_001_v{LEGACY_VERSION}.R':
        raise InstallError('Existing v1.5.0 installation does not use the documented engine path.')
    unclaimed = legacy_unclaimed_content(home, expected)
    if unclaimed:
        raise InstallError(
            'Existing v1.5.0 locations contain content that no release declaration owns; '
            'adoption refused and content preserved: ' + ', '.join(unclaimed)
        )
    return verified


def upgrade_from_bundle_root(bundle: Path, home: Path, source: str | None = None) -> str:
    """One-time explicit transition from the supported v1.5.0 installation.

    The bundle-root command performs only this documented adoption. A current
    installation is handled by the installed command from Home; a missing
    installation uses --install.
    """
    bundle = bundle.resolve(strict=True)
    if Path.cwd().resolve() != bundle:
        raise InstallError(f'Run --upgrade from the extracted bundle root: {bundle}')
    home = user_home(home)
    if source is not None:
        raise InstallError('--from applies to the installed command; run the bundle-root adoption without it.')
    if not (bundle / RELEASE_RECORD_NAME).is_file():
        raise InstallError('The bundle root has no release declaration.')
    legacy = legacy_installation(home)
    if legacy is not None:
        return migrate_legacy_installation(bundle, home, legacy)
    if read_installation(home, PRODUCT) is None:
        raise InstallError('No installation; use ./SOP-GEO-001 --install from the extracted bundle root first.')
    raise InstallError(
        'A current installation exists; use the installed command from Home: '
        'cd ~ && SOP-GEO-001 --upgrade [--from <archive.tar.gz>].'
    )


def migrate_legacy_installation(bundle: Path, home: Path, legacy: dict) -> str:
    """One-time bounded adoption of the known v1.5.0 installation.

    Verifies the old owned files against the old record, publishes the new
    release and controls, then retires only verified old files. It is not a
    general compatibility layer and does not accept unknown historical layouts.
    """
    old_files = verify_legacy_installation(home, legacy)
    old_version = legacy['version']
    manifest, record = validate_bundle(bundle)
    product = record['product']
    if product != PRODUCT:
        raise InstallError('Bundle belongs to a different product.')
    if version_tuple(record['version']) <= version_tuple(old_version):
        raise InstallError('Adoption bundle is not newer than the existing installation.')
    replaced = {f'.local/bin/{product}', LEGACY_INSTALL_RECORD}
    old_paths = {entry['path'] for entry in old_files}
    new_paths = {entry['path'] for entry in record['files']}
    release = owned_path(home, f'.local/share/{product}/releases/{record["version"]}')
    if release.exists():
        raise InstallError(f'New release target already exists; preserved: {release}')
    for relative in new_paths - replaced:
        if owned_path(home, relative).exists():
            raise InstallError(f'Adoption target already exists; preserved: {relative}')
    created_dirs: list[Path] = []
    published: list[tuple[Path, int, int]] = []
    switched: list[tuple[Path, int, int, Path]] = []
    work = Path(tempfile.mkdtemp(prefix=f'.{product}-adopt-', dir=home / '.local/share'))
    backup = work / 'controls'
    backup.mkdir()
    saved = {}
    try:
        stage = work / 'staged'
        stage_bundle(bundle, stage, manifest, record)
        # Save the controls that will be replaced; their inodes guard switching.
        for relative in sorted(replaced):
            target = owned_path(home, relative)
            saved_path = backup / Path(relative).name
            os.link(target, saved_path)
            saved[relative] = (saved_path, target.stat())
        # Publish new files first, then the record, then the stable command.
        launcher = f'.local/bin/{product}'
        order = [entry['path'] for entry in record['files'] if entry['path'] not in replaced and entry['path'] != launcher]
        order += [LEGACY_INSTALL_RECORD, launcher]
        for relative in order:
            target = owned_path(home, relative)
            make_parents(target.parent, home, created_dirs)
            source = stage / relative
            info = source.stat()
            if relative in replaced:
                saved_path, previous = saved[relative]
                current = target.stat()
                if (current.st_dev, current.st_ino) != (previous.st_dev, previous.st_ino):
                    raise InstallError(f'Control changed during adoption; preserved: {target}')
                os.replace(source, target)
                switched.append((target, info.st_dev, info.st_ino, saved_path))
            else:
                os.link(source, target)
                published.append((target, info.st_dev, info.st_ino))
        if read_installation(home, product, old_paths - new_paths) != record:
            raise InstallError('Adopted installation identity mismatch.')
        post_activation_probe(home, record, check_help=True)
    except BaseException as error:
        restore_errors = []
        for target, device, inode, saved_path in reversed(switched):
            try:
                owned_path(home, target.relative_to(home).as_posix())
                info = target.lstat()
                if (info.st_dev, info.st_ino) != (device, inode):
                    raise InstallError('Control changed after publication; preserved.')
                os.replace(saved_path, target)
            except (OSError, InstallError) as restore_error:
                restore_errors.append(f'{target}: {restore_error}')
        if restore_errors:
            raise RestorationError(f'Adoption failed: {error}; restoration incomplete; retained {work}: '
                                   + '; '.join(restore_errors)) from error
        cleanup_errors = []
        for target, device, inode in reversed(published):
            try:
                owned_path(home, target.relative_to(home).as_posix())
                info = target.lstat()
                if (info.st_dev, info.st_ino) != (device, inode):
                    raise InstallError('Published path changed; preserved.')
                target.unlink()
            except FileNotFoundError:
                pass
            except (OSError, InstallError) as cleanup_error:
                cleanup_errors.append(f'{target}: {cleanup_error}')
        for directory in reversed(created_dirs):
            try:
                directory.rmdir()
            except FileNotFoundError:
                pass
            except OSError as cleanup_error:
                cleanup_errors.append(f'{directory}: {cleanup_error}')
        if cleanup_errors:
            raise InstallError(f'Adoption failed: {error}; controls restored; new-file cleanup incomplete: '
                               + '; '.join(cleanup_errors)) from error
        raise InstallError(f'Adoption failed: {error}; v1.5.0 installation remains in place.') from error
    # Activation is complete. Remove only verified old files; keep the old record
    # last as ownership evidence, then remove empty owned directories.
    cleanup_errors = []
    retired = sorted((entry for entry in old_files if entry['path'] not in replaced and entry['path'] not in new_paths),
                     key=lambda entry: entry['path'].endswith(f'releases/{old_version}/{RELEASE_RECORD_NAME}'))
    for entry in retired:
        if cleanup_errors and entry['path'].endswith(f'releases/{old_version}/{RELEASE_RECORD_NAME}'):
            cleanup_errors.append(f'Ownership record retained: {home / entry["path"]}')
            continue
        try:
            remove_owned_file(home, entry)
        except (OSError, InstallError) as cleanup_error:
            cleanup_errors.append(f'{home / entry["path"]}: {cleanup_error}')
    release_root = home / f'.local/share/{product}/releases/{old_version}'
    directories = {release_root}
    for entry in retired:
        parent = (home / entry['path']).parent
        while parent == release_root or release_root in parent.parents:
            directories.add(parent)
            parent = parent.parent
    for directory in sorted(directories, key=lambda path: len(path.parts), reverse=True):
        try:
            owned_path(home, directory.relative_to(home).as_posix())
            directory.rmdir()
        except FileNotFoundError:
            pass
        except (OSError, InstallError) as cleanup_error:
            cleanup_errors.append(f'{directory}: {cleanup_error}')
    try:
        shutil.rmtree(work)
    except OSError as cleanup_error:
        cleanup_errors.append(f'{work}: {cleanup_error}')
    result = f'MIGRATED: {product} {old_version} -> {record["version"]}'
    if cleanup_errors:
        raise InstallError(f'{result}; new version remains active; old-file cleanup incomplete: '
                           + '; '.join(cleanup_errors))
    return result


def select_archive(home: Path, product: str, source: str | None) -> Path:
    if source is None:
        candidates = sorted(home.glob(f'{product}-v*.tar.gz'))
        if not candidates:
            raise InstallError('No bundle in Home; place the archive and checksum there or use --upgrade --from <archive>.')
        if len(candidates) != 1:
            raise InstallError('Multiple bundle candidates; use --upgrade --from with one exact path: '
                               + ', '.join(str(path) for path in candidates))
        archive = candidates[0]
    else:
        archive = Path(source)
        if not archive.is_absolute():
            archive = home / archive
    if archive.is_symlink() or not archive.is_file() or not archive.name.endswith('.tar.gz'):
        raise InstallError(f'Expected one regular .tar.gz archive: {archive}')
    return archive


def extract_bundle(archive: Path, destination: Path) -> Path:
    """Verify one checksum entry, then unpack only regular files under one root."""
    sidecar = archive.with_name(archive.name + '.sha256')
    if sidecar.is_symlink() or not sidecar.is_file():
        raise InstallError(f'Missing or unsafe matching checksum: {sidecar}')
    lines = sidecar.read_text(encoding='utf-8').splitlines()
    match = re.fullmatch(r'([0-9a-fA-F]{64}) [ *](.+)', lines[0]) if len(lines) == 1 else None
    if match is None or match[2] != archive.name:
        raise InstallError('Checksum sidecar must contain exactly one SHA-256 entry for this archive basename.')
    with archive.open('rb') as stream:
        digest = hashlib.sha256()
        for block in iter(lambda: stream.read(1024 * 1024), b''):
            digest.update(block)
        if digest.hexdigest() != match[1].lower():
            raise InstallError('Archive checksum mismatch; installed files were not changed.')
        stream.seek(0)
        with tarfile.open(fileobj=stream, mode='r:gz') as package:
            members = package.getmembers()
            seen, roots = set(), set()
            for member in members:
                name = safe_relative(member.name.rstrip('/') if member.isdir() else member.name)
                if name in seen or not (member.isdir() or member.isreg()) or member.issparse():
                    raise InstallError(f'Unsafe or duplicate archive member: {name}')
                if member.mode not in ({0o755} if member.isdir() else {0o644, 0o755}):
                    raise InstallError(f'Unsupported archive mode: {name}')
                seen.add(name)
                roots.add(name.split('/')[0])
                if '/' not in name and not member.isdir():
                    raise InstallError('Archive must contain one enclosing bundle directory.')
            if len(roots) != 1:
                raise InstallError('Archive must contain exactly one bundle root.')
            destination.mkdir()
            for member in members:
                name = member.name.rstrip('/') if member.isdir() else member.name
                target = destination / name
                if member.isdir():
                    target.mkdir(parents=True, exist_ok=True)
                else:
                    target.parent.mkdir(parents=True, exist_ok=True)
                    with package.extractfile(member) as source, target.open('xb') as output:
                        shutil.copyfileobj(source, output)
                    target.chmod(member.mode)
    return destination / roots.pop()


def remove_owned_file(home: Path, entry: dict, *, missing_ok: bool = False) -> None:
    target = owned_path(home, entry['path'])
    if missing_ok and not target.exists():
        return
    check_file(target, entry)
    target.unlink()


def remove_retired_files(home: Path, current: dict, retained: set[str]) -> None:
    """Remove only verified old files; keep the old release manifest on failure."""
    errors = []
    retired = [entry for entry in current['files'] if entry['path'] not in retained]
    retired.sort(key=lambda entry: entry['path'].endswith(f'/{RELEASE_RECORD_NAME}'))
    for entry in retired:
        if errors and entry['path'].endswith(f'/{RELEASE_RECORD_NAME}'):
            errors.append(f'Ownership record retained: {home / entry["path"]}')
            continue
        try:
            remove_owned_file(home, entry)
        except (OSError, InstallError) as error:
            errors.append(f'{home / entry["path"]}: {error}')
    release = home / f'.local/share/{current["product"]}/releases/{current["version"]}'
    directories = {release}
    for entry in retired:
        parent = (home / entry['path']).parent
        while parent != release and release in parent.parents:
            directories.add(parent)
            parent = parent.parent
    for directory in sorted(directories, key=lambda path: len(path.parts), reverse=True):
        try:
            owned_path(home, directory.relative_to(home).as_posix())
            directory.rmdir()  # Never recursively delete an old release directory.
        except FileNotFoundError:
            pass
        except (OSError, InstallError) as error:
            errors.append(f'{directory}: {error}')
    if errors:
        raise InstallError('Old-file cleanup incomplete: ' + '; '.join(errors))


def upgrade_bundle(bundle: Path, home: Path, work: Path, current: dict) -> str:
    manifest, record = validate_bundle(bundle)
    product = current['product']
    if record['product'] != product:
        raise InstallError('Upgrade bundle belongs to a different product.')
    if version_tuple(record['version']) < version_tuple(current['version']):
        raise InstallError('Downgrade refused; installed files were not changed.')
    if version_tuple(record['version']) == version_tuple(current['version']):
        if record != current:
            raise InstallError('Same-version product identity conflict; nothing was changed.')
        return f'ALREADY_CURRENT: {product} {current["version"]}; no installed files changed.'
    old_files = {entry['path']: entry for entry in current['files']}
    new_files = {entry['path']: entry for entry in record['files']}
    install_record = f'.local/share/{product}/INSTALL_MANIFEST.json'
    controls = [f'.local/share/{product}/lifecycle.py', f'.local/bin/{product}', install_record]
    if not set(controls[:-1]) <= old_files.keys() & new_files.keys():
        raise InstallError('Unsupported lifecycle layout; explicit product migration is required.')
    release = owned_path(home, f'.local/share/{product}/releases/{record["version"]}')
    if release.exists():
        raise InstallError(f'New release target already exists; preserved: {release}')
    for relative in new_files.keys() - old_files.keys():
        if owned_path(home, relative).exists():
            raise InstallError(f'Upgrade target already exists; preserved: {relative}')
    stage = work / 'staged'
    stage_bundle(bundle, stage, manifest, record)
    if read_installation(home, product) != current:
        raise InstallError('Installation changed while preparing upgrade; nothing was replaced.')
    # A bounded, transient backup of controls, not a user rollback/history store.
    backup = work / 'controls'
    backup.mkdir()
    old_control_stats = {}
    for relative in controls:
        target = owned_path(home, relative)
        os.link(target, backup / Path(relative).name)
        old_control_stats[relative] = target.stat()
    published, switched, created_dirs = [], [], []
    try:
        for relative in sorted(new_files.keys() - old_files.keys()):
            target = owned_path(home, relative)
            make_parents(target.parent, home, created_dirs)
            source = stage / relative
            info = source.stat()
            os.link(source, target)
            published.append((target, info.st_dev, info.st_ino))
        # The active version is selected from INSTALL_MANIFEST: switch it last.
        for relative in controls:
            target = owned_path(home, relative)
            info = target.stat()
            previous = old_control_stats[relative]
            if (info.st_dev, info.st_ino) != (previous.st_dev, previous.st_ino):
                raise InstallError(f'Control changed during upgrade; preserved: {target}')
            if relative in old_files:
                check_file(target, old_files[relative])
            elif read_json(target) != current:
                raise InstallError('Installation record changed during upgrade.')
            source = stage / relative
            info = source.stat()
            os.replace(source, target)
            switched.append((target, info.st_dev, info.st_ino, backup / Path(relative).name))
        if read_installation(home, product, set(old_files) - set(new_files)) != record:
            raise InstallError('Activated installation identity mismatch.')
        post_activation_probe(home, record, check_help=True)
    except BaseException as error:
        restore_errors = []
        for target, device, inode, saved in reversed(switched):
            try:
                owned_path(home, target.relative_to(home).as_posix())
                info = target.lstat()
                if (info.st_dev, info.st_ino) != (device, inode):
                    raise InstallError('Control changed after publication; preserved.')
                os.replace(saved, target)
            except (OSError, InstallError) as restore_error:
                restore_errors.append(f'{target}: {restore_error}')
        # If restoration is incomplete, retain the new payload and control backups.
        if restore_errors:
            raise RestorationError(f'Upgrade failed: {error}; restoration incomplete; retained {work}: '
                                   + '; '.join(restore_errors)) from error
        cleanup_errors = []
        for target, device, inode in reversed(published):
            try:
                owned_path(home, target.relative_to(home).as_posix())
                info = target.lstat()
                if (info.st_dev, info.st_ino) != (device, inode):
                    raise InstallError('Published path changed; preserved.')
                target.unlink()
            except FileNotFoundError:
                pass
            except (OSError, InstallError) as cleanup_error:
                cleanup_errors.append(f'{target}: {cleanup_error}')
        for directory in reversed(created_dirs):
            try:
                directory.rmdir()
            except FileNotFoundError:
                pass
            except OSError as cleanup_error:
                cleanup_errors.append(f'{directory}: {cleanup_error}')
        if cleanup_errors:
            raise InstallError(f'Upgrade failed: {error}; old controls restored; new-file cleanup incomplete: '
                               + '; '.join(cleanup_errors)) from error
        raise InstallError(f'Upgrade failed: {error}; {product} {current["version"]} remains installed; '
                           'replaced controls restored.') from error
    # Activation is complete. Never roll back after old-file deletion has started.
    result = f'UPGRADED: {product} {current["version"]} -> {record["version"]}'
    try:
        remove_retired_files(home, current, set(new_files))
        if read_installation(home, product) != record:
            raise InstallError('Post-cleanup installation identity mismatch.')
    except (OSError, InstallError, KeyboardInterrupt) as error:
        raise InstallError(f'{result}; new version remains active; cleanup incomplete: {error}') from error
    return result


def upgrade_archive(home: Path, product: str, source: str | None = None) -> str:
    home = user_home(home)
    if Path.cwd().resolve() != home:
        raise InstallError('HOME_ONLY: run cd ~ and retry --upgrade.')
    current = read_installation(home, product)
    if current is None:
        raise InstallError('No installation; use --install from the extracted bundle root first.')
    archive = select_archive(home, product, source)
    work = Path(tempfile.mkdtemp(prefix=f'.{product}-upgrade-', dir=home / '.local/share'))
    result, failure = None, None
    try:
        bundle = extract_bundle(archive, work / 'extracted')
        result = upgrade_bundle(bundle, home, work, current)
    except BaseException as error:
        failure = error
    # A failed restoration may have left the saved controls essential for recovery.
    keep_controls = isinstance(failure, RestorationError)
    try:
        if keep_controls:
            for directory in (work / 'extracted', work / 'staged'):
                if directory.exists():
                    shutil.rmtree(directory)
        else:
            shutil.rmtree(work)
    except OSError as error:
        raise InstallError(f'{failure or result}; temporary cleanup incomplete; retained {work}: {error}') from error
    if failure is not None:
        raise failure
    return result


def uninstall_empty_dirs(home: Path, product: str, paths: set[str]) -> list[Path]:
    """Only remove ancestors of declared files, bounded to this product root."""
    root = home / f'.local/share/{product}'
    directories = {root}
    for relative in paths:
        parent = (home / relative).parent
        while parent == root or root in parent.parents:
            directories.add(parent)
            parent = parent.parent
    retained = []
    for directory in sorted(directories, key=lambda path: (len(path.parts), str(path)), reverse=True):
        owned_path(home, directory.relative_to(home).as_posix())
        try:
            directory.rmdir()
        except FileNotFoundError:
            pass
        except OSError as error:
            if error.errno not in {errno.ENOTEMPTY, errno.EEXIST}:
                raise InstallError(f'Could not remove empty product directory {directory}: {error}') from error
            retained.append(directory)
    return retained


def uninstall(home: Path, product: str, input_fn=input) -> str:
    home = user_home(home)
    if Path.cwd().resolve() != home:
        raise InstallError('HOME_ONLY: run cd ~ and retry --uninstall.')
    current = read_installation(home, product, for_uninstall=True)
    if current is None:
        return f'ALREADY_UNINSTALLED: {product}; no files changed.'
    print(f'Uninstall {product} {current["version"]}')
    print(f'Program locations: {home / ".local/bin" / product}, {home / ".local/share" / product}')
    print('User data, results, shared runtimes, shell profiles, archives and user-extracted bundles are preserved.')
    while True:
        try:
            answer = input_fn('Continue uninstall? [Y/N] ').strip().lower()
        except (EOFError, KeyboardInterrupt):
            answer = ''
        if answer in {'', 'n', 'no'}:
            return f'UNINSTALL_CANCELLED: {product}; no files changed.'
        if answer in {'y', 'yes'}:
            break
        print('Please enter Y, Yes, N, or No.')
    # Recheck after the user has had time to review the confirmation.
    if read_installation(home, product, for_uninstall=True) != current:
        raise InstallError('Installation changed before uninstall; nothing was removed.')
    product_relative = f'.local/share/{product}'
    install_record = f'{product_relative}/INSTALL_MANIFEST.json'
    controls = [f'{product_relative}/releases/{current["version"]}/{RELEASE_RECORD_NAME}',
                f'{product_relative}/lifecycle.py', install_record, f'.local/bin/{product}']
    files = {entry['path']: entry for entry in current['files']}
    work = Path(tempfile.mkdtemp(prefix=f'.{product}-uninstall-', dir=home / '.local/share'))
    saved = {}
    try:
        for relative in controls:
            target = owned_path(home, relative)
            backup = work / Path(relative).name
            os.link(target, backup)
            saved[relative] = backup
        for relative in sorted(files.keys() - set(controls)):
            remove_owned_file(home, files[relative], missing_ok=True)
        # Retire the records and entrypoints only after all ordinary payload.
        for relative in controls:
            if relative == install_record:
                target = owned_path(home, relative)
                if read_json(target) != current:
                    raise InstallError('Installation record changed during uninstall.')
                target.unlink()
            else:
                remove_owned_file(home, files[relative])
        retained = uninstall_empty_dirs(home, product, set(files) | {install_record})
    except BaseException as error:
        restore_errors = []
        for relative, backup in saved.items():
            try:
                target = owned_path(home, relative)
                if target.exists():
                    if not os.path.samestat(target.stat(), backup.stat()):
                        raise InstallError('Control was replaced during uninstall; preserved.')
                else:
                    make_parents(target.parent, home, [])
                    os.link(backup, target)  # No overwrite of a newly occupied control path.
            except (OSError, InstallError) as restore_error:
                restore_errors.append(f'{home / relative}: {restore_error}')
        if restore_errors:
            raise RestorationError(f'Uninstall incomplete: {error}; control restoration incomplete; retained {work}: '
                                   + '; '.join(restore_errors)) from error
        try:
            shutil.rmtree(work)
        except OSError as cleanup_error:
            raise InstallError(f'Uninstall incomplete: {error}; controls retained/restored; temporary cleanup incomplete at {work}: {cleanup_error}') from error
        raise InstallError(f'Uninstall incomplete: {error}; controls retained/restored. Resolve the reported problem and retry '
                           f'{product} --uninstall from Home. Ordinary program files may already be removed.') from error
    result = f'UNINSTALLED: {product} {current["version"]}'
    try:
        shutil.rmtree(work)
    except OSError as error:
        raise InstallError(f'{result}; temporary cleanup incomplete; retained {work}: {error}') from error
    if retained:
        result += '\nRetained non-owned content in: ' + ', '.join(str(path) for path in retained)
    return result


def main() -> int:
    if sys.version_info < (3, 11):
        print('LIFECYCLE: Python 3.11 or newer is required.', file=sys.stderr)
        return 2
    args = sys.argv[1:]
    installing = args == ['--install']
    upgrading = args == ['--upgrade'] or (len(args) == 3 and args[:2] == ['--upgrade', '--from'])
    uninstalling = args == ['--uninstall']
    if not (installing or upgrading or uninstalling):
        print('Usage: ./<SOP-ID> --install (bundle root), or <SOP-ID> --upgrade [--from <archive.tar.gz>] / --uninstall (Home).', file=sys.stderr)
        return 2
    try:
        raw_home = os.environ.get('HOME', '')
        if not raw_home:
            raise InstallError('HOME is unset or empty.')
        if upgrading or uninstalling:
            home = user_home(Path(raw_home))
            component = Path(__file__).resolve()
            installed_component = home / '.local/share' / PRODUCT / 'lifecycle.py'
            source = args[2] if len(args) == 3 else None
            if uninstalling:
                if component != installed_component:
                    raise InstallError('Use the installed product command from Home for --uninstall.')
                print(uninstall(home, PRODUCT))
                return 0
            if component == installed_component:
                print(upgrade_archive(home, PRODUCT, source))
                print('Archive and checksum retained. No scientific task or runtime update was performed.')
                return 0
            if component.parent == Path.cwd().resolve() and (component.parent / RELEASE_RECORD_NAME).is_file():
                print(upgrade_from_bundle_root(component.parent, home, source))
                print('Product adoption finished; scientific dependencies and network readiness were not tested.')
                return 0
            raise InstallError('Use the installed product command from Home for this lifecycle action.')
        bundle = Path(__file__).resolve().parent
        result = install_bundle(bundle, Path(raw_home))
        print(result)
        record = read_json(bundle / RELEASE_RECORD_NAME)
        print('Product files are installed; scientific dependencies and network readiness were not tested.')
        command_dir = str(Path(raw_home).resolve() / '.local/bin')
        if command_dir not in os.environ.get('PATH', '').split(os.pathsep):
            print('For this shell: export PATH="$HOME/.local/bin:$PATH"')
        print('Next: cd ~')
        print(f'      {record["product"]} --version')
        return 0
    except (InstallError, OSError, UnicodeError, tarfile.TarError, subprocess.SubprocessError) as error:
        label = 'INSTALL_FAILED' if installing else 'UNINSTALL_NOT_COMPLETED' if uninstalling else 'UPGRADE_NOT_COMPLETED'
        print(f'{label}: {error}', file=sys.stderr)
        return 1


if __name__ == '__main__':
    raise SystemExit(main())
