#!/usr/bin/env bash
set -euo pipefail

script_dir=$(CDPATH= cd -- "${BASH_SOURCE[0]%/*}" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$repo_root"

version=$(tr -d '\n' < VERSION)
! grep -Fq -- '-printf' packaging/SOP-GEO-001
! grep -Fq -- '-printf' scripts/build_release_bundle.sh
! grep -Fq -- 'declare -A' scripts/build_release_bundle.sh
tmp_parent=${TMPDIR:-/tmp}
tmp_parent=${tmp_parent%/}
tmp_root=$(mktemp -d "$tmp_parent/sop-geo-001-release-contract.XXXXXX")
trap 'rm -rf -- "$tmp_root"' EXIT HUP INT TERM

bash scripts/build_release_bundle.sh "$tmp_root/output" >/dev/null
bundle="$tmp_root/output/SOP-GEO-001-v$version"
(
  cd "$tmp_root"
  bash "$repo_root/scripts/build_release_bundle.sh" relative-output >/dev/null
)
cmp -s "$tmp_root/output/SOP-GEO-001-v$version.tar.gz" \
  "$tmp_root/relative-output/SOP-GEO-001-v$version.tar.gz"
[[ -d "$bundle" ]]
[[ -f "$bundle/README.md" ]]
[[ -x "$bundle/SOP-GEO-001" ]]
[[ -f "$bundle/lifecycle.py" ]]
[[ ! -e "$bundle/install.sh" ]]
[[ ! -e "$bundle/uninstall.sh" ]]
[[ -x "$bundle/bin/SOP-GEO-001" ]]
grep -Fq 'engine/SOP_GEO_001_v' "$bundle/SHA256SUMS"
grep -Fq 'engine/software_tree_manifest.tsv' "$bundle/SHA256SUMS"
grep -Fq 'engine/config/product_dependencies.tsv' "$bundle/SHA256SUMS"
grep -Fq "\"version\": \"$version\"" "$bundle/RELEASE_MANIFEST.json"
grep -Fq '"supported_platform": "development evaluation only"' "$bundle/RELEASE_MANIFEST.json"
(cd "$bundle" && sha256sum -c SHA256SUMS >/dev/null)

HOME_ROOT="$tmp_root/home-fresh"
mkdir -p "$HOME_ROOT"
(cd "$bundle" && HOME="$HOME_ROOT" ./SOP-GEO-001 --install) >"$tmp_root/install.out"
grep -Fq "INSTALLED: SOP-GEO-001 $version" "$tmp_root/install.out"
[[ "$(HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --version)" == "SOP-GEO-001 $version" ]]
HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --help >"$tmp_root/help.out"
grep -Fq 'SOP-GEO-001 GSEXXXXX' "$tmp_root/help.out"
grep -Fq 'SOP-GEO-001 --upgrade' "$tmp_root/help.out"
[[ -f "$HOME_ROOT/.local/share/SOP-GEO-001/lifecycle.py" ]]
[[ -f "$HOME_ROOT/.local/share/SOP-GEO-001/releases/$version/config/product_dependencies.tsv" ]]
(cd "$bundle" && HOME="$HOME_ROOT" ./SOP-GEO-001 --install) >"$tmp_root/reinstall.out"
grep -Fq "ALREADY_INSTALLED: SOP-GEO-001 $version" "$tmp_root/reinstall.out"

set +e
HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --doctor >"$tmp_root/doctor.out" 2>"$tmp_root/doctor.err"
doctor_status=$?
set -e
[[ $doctor_status -eq 1 ]]
grep -Fq 'No retained failed run was found.' "$tmp_root/doctor.out"

# Lifecycle actions run from Home only through the installed command.
set +e
(cd "$HOME_ROOT" && HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --upgrade) >"$tmp_root/upgrade-none.out" 2>"$tmp_root/upgrade-none.err"
upgrade_none_status=$?
set -e
[[ $upgrade_none_status -eq 1 ]]
grep -Fq 'No bundle in Home' "$tmp_root/upgrade-none.err"
set +e
(cd "$tmp_root" && HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --uninstall) >"$tmp_root/uninstall-subdir.out" 2>"$tmp_root/uninstall-subdir.err"
uninstall_subdir_status=$?
set -e
[[ $uninstall_subdir_status -eq 2 ]]
grep -Fq 'HOME_ONLY' "$tmp_root/uninstall-subdir.err"

# Build an isolated newer candidate fixture bundle with a distinct release
# version through the real builder; it is a test fixture, not a release.
new_version=$(awk -F. '{ print $1 "." $2 "." ($3 + 1) }' <<<"$version")
fixture_repo="$tmp_root/fixture-repo"
mkdir -p "$fixture_repo"
tar -C "$repo_root" --exclude=.git -cf - . | tar -C "$fixture_repo" -xf -
(
  cd "$fixture_repo"
  mv "SOP_GEO_001_v$version.R" "SOP_GEO_001_v$new_version.R"
  printf '%s\n' "$new_version" > VERSION
  python3 - "$version" "$new_version" <<'PY'
import hashlib
import sys
from pathlib import Path

old, new = sys.argv[1], sys.argv[2]
manifest = Path("software_tree_manifest.tsv")
rows = []
for line in manifest.read_text().splitlines()[1:]:
    if not line.strip():
        continue
    path, role, _ = line.split("\t")
    if path == f"SOP_GEO_001_v{old}.R":
        path = f"SOP_GEO_001_v{new}.R"
    rows.append((path, role))


def sha(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


out = ["relative_posix_path\trole\tsha256"]
out += [f"{path}\t{role}\t{sha(path)}" for path, role in sorted(rows)]
manifest.write_text("\n".join(out) + "\n")
PY
  bash scripts/render_launcher.sh bin/SOP-GEO-001
  bash scripts/build_release_bundle.sh "$tmp_root/output-new" >/dev/null
)
new_archive="$tmp_root/output-new/SOP-GEO-001-v$new_version.tar.gz"
[[ -f "$new_archive" && -f "$new_archive.sha256" ]]

(cd "$HOME_ROOT" && HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --upgrade --from "$new_archive") >"$tmp_root/upgrade.out"
grep -Fq "UPGRADED: SOP-GEO-001 $version -> $new_version" "$tmp_root/upgrade.out"
[[ "$(HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --version)" == "SOP-GEO-001 $new_version" ]]
[[ -d "$HOME_ROOT/.local/share/SOP-GEO-001/releases/$new_version" ]]
[[ ! -e "$HOME_ROOT/.local/share/SOP-GEO-001/releases/$version" ]]
(cd "$HOME_ROOT" && HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --upgrade --from "$new_archive") >"$tmp_root/noop.out"
grep -Fq "ALREADY_CURRENT: SOP-GEO-001 $new_version" "$tmp_root/noop.out"
set +e
(cd "$HOME_ROOT" && HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --upgrade --from "$bundle/../SOP-GEO-001-v$version.tar.gz") >"$tmp_root/downgrade.out" 2>"$tmp_root/downgrade.err"
downgrade_status=$?
set -e
[[ $downgrade_status -eq 1 ]]
grep -Fq 'Downgrade refused' "$tmp_root/downgrade.err"

# A damaged sidecar is refused before any installed file changes.
cp "$new_archive" "$tmp_root/tampered.tar.gz"
sed "s/SOP-GEO-001-v$new_version.tar.gz/tampered.tar.gz/" "$new_archive.sha256" \
  > "$tmp_root/tampered.tar.gz.sha256"
printf '0' >> "$tmp_root/tampered.tar.gz"
set +e
(cd "$HOME_ROOT" && HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --upgrade --from "$tmp_root/tampered.tar.gz") \
  >"$tmp_root/tampered.out" 2>"$tmp_root/tampered.err"
tampered_status=$?
set -e
[[ $tampered_status -eq 1 ]]
grep -Fq 'checksum mismatch' "$tmp_root/tampered.err"
[[ "$(HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --version)" == "SOP-GEO-001 $new_version" ]]

# Bounded v1.5.0 adoption fixture: the exact known old record and layout.
LEGACY_HOME="$tmp_root/home-legacy"
mkdir -p "$LEGACY_HOME/.local/share/SOP-GEO-001/releases/1.5.0" "$LEGACY_HOME/.local/bin"
printf '%s\n' '#!/usr/bin/env bash' 'echo SOP-GEO-001 1.5.0' > "$LEGACY_HOME/.local/share/SOP-GEO-001/releases/1.5.0/old-engine.R"
printf '%s\n' '#!/usr/bin/env bash' 'echo old-uninstaller' > "$LEGACY_HOME/.local/share/SOP-GEO-001/uninstall.sh"
printf '%s\n' '#!/usr/bin/env bash' 'echo old-preflight' > "$LEGACY_HOME/.local/share/SOP-GEO-001/dependency_preflight.sh"
printf '%s\n' '#!/usr/bin/env bash' 'echo SOP-GEO-001 1.5.0' > "$LEGACY_HOME/.local/bin/SOP-GEO-001"
printf '%s\n' '{"product": "SOP-GEO-001", "version": "1.5.0"}' > "$LEGACY_HOME/.local/share/SOP-GEO-001/releases/1.5.0/RELEASE_MANIFEST.json"
chmod 0755 "$LEGACY_HOME/.local/share/SOP-GEO-001/releases/1.5.0/old-engine.R" \
  "$LEGACY_HOME/.local/share/SOP-GEO-001/uninstall.sh" \
  "$LEGACY_HOME/.local/share/SOP-GEO-001/dependency_preflight.sh" \
  "$LEGACY_HOME/.local/bin/SOP-GEO-001"
python3 - "$LEGACY_HOME" <<'PY'
import hashlib
import json
import os
import stat
import sys
from pathlib import Path

home = Path(sys.argv[1])
files = []
for relative in (
    ".local/bin/SOP-GEO-001",
    ".local/share/SOP-GEO-001/uninstall.sh",
    ".local/share/SOP-GEO-001/dependency_preflight.sh",
    ".local/share/SOP-GEO-001/releases/1.5.0/old-engine.R",
    ".local/share/SOP-GEO-001/releases/1.5.0/RELEASE_MANIFEST.json",
):
    path = home / relative
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    mode = format(stat.S_IMODE(path.stat().st_mode), "04o")
    files.append({"path": relative, "bundle_path": None, "sha256": digest, "mode": mode})
files.append({"path": ".local/share/SOP-GEO-001/INSTALL_MANIFEST.json", "bundle_path": None,
              "sha256": None, "mode": "0644"})
record = {
    "schema_version": "sop-geo-001-install-manifest-v1",
    "product": "SOP-GEO-001",
    "version": "1.5.0",
    "active_release": "1.5.0",
    "install_scope": "user",
    "launcher_path": ".local/bin/SOP-GEO-001",
    "launcher_sha256": files[0]["sha256"],
    "engine_path": ".local/share/SOP-GEO-001/releases/1.5.0/old-engine.R",
    "engine_sha256": files[3]["sha256"],
    "uninstaller_path": ".local/share/SOP-GEO-001/uninstall.sh",
    "uninstaller_sha256": files[1]["sha256"],
    "files": files,
}
(home / ".local/share/SOP-GEO-001/INSTALL_MANIFEST.json").write_text(json.dumps(record) + "\n")
PY
(cd "$bundle" && HOME="$LEGACY_HOME" ./SOP-GEO-001 --install) >"$tmp_root/legacy.out"
grep -Fq "MIGRATED: SOP-GEO-001 1.5.0 -> $version" "$tmp_root/legacy.out"
[[ ! -e "$LEGACY_HOME/.local/share/SOP-GEO-001/uninstall.sh" ]]
[[ ! -e "$LEGACY_HOME/.local/share/SOP-GEO-001/dependency_preflight.sh" ]]
[[ ! -e "$LEGACY_HOME/.local/share/SOP-GEO-001/releases/1.5.0" ]]
[[ -f "$LEGACY_HOME/.local/share/SOP-GEO-001/lifecycle.py" ]]

UNINSTALL_HOME="$tmp_root/home-uninstall"
mkdir -p "$UNINSTALL_HOME"
(cd "$bundle" && HOME="$UNINSTALL_HOME" ./SOP-GEO-001 --install) >/dev/null
printf 'n\n' | (cd "$UNINSTALL_HOME" && HOME="$UNINSTALL_HOME" "$UNINSTALL_HOME/.local/bin/SOP-GEO-001" --uninstall) >"$tmp_root/uninstall-cancel.out"
grep -Fq 'UNINSTALL_CANCELLED: SOP-GEO-001' "$tmp_root/uninstall-cancel.out"
[[ -x "$UNINSTALL_HOME/.local/bin/SOP-GEO-001" ]]
printf 'yes\n' | (cd "$UNINSTALL_HOME" && HOME="$UNINSTALL_HOME" "$UNINSTALL_HOME/.local/bin/SOP-GEO-001" --uninstall) >"$tmp_root/uninstall.out"
grep -Fq "UNINSTALLED: SOP-GEO-001 $version" "$tmp_root/uninstall.out"
[[ ! -e "$UNINSTALL_HOME/.local/bin/SOP-GEO-001" ]]
[[ ! -e "$UNINSTALL_HOME/.local/share/SOP-GEO-001" ]]

grep -Fq 'sha256sum -c' README.md
grep -Fq 'tar -xzf' README.md
grep -Fq './SOP-GEO-001 --install' README.md
grep -Fq -- '--upgrade' README.md
grep -Fq 'SOP-GEO-001 --doctor' README.md
grep -Fq 'SOP-GEO-001 GSE325374' README.md
grep -Fq 'Lab_Project/Public_GEO' README.md
grep -Fq 'SUCCESS' README.md
grep -Fq 'FAILED' README.md
grep -Fq 'action' README.md

printf '%s\n' \
  'Release/bundle lifecycle contract: inventory closure, fresh install, installed archive upgrade, refusal, v1.5.0 adoption, ownership preservation and uninstall PASS' \
  'CURRENT_RELEASE_BUNDLE_INSTALLATION_TESTS_PASS'
