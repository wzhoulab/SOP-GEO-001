# SOP-GEO-001 installation contract v1

This contract is interpreted through the recorded validation revision
`S3R-REV-20260817-10` and snapshot `S3R-20260817-340dc62644c4`
(`PROPOSED_FOR_PI_REVIEW`). The current release line is v1.6.0, qualified for
WSL x86_64 and native macOS arm64; v1.5.0 (`ART-FORMAL-V150`) is the latest
published Formal product until the v1.6.0 release is published.

Installation lifecycle capability (`CAP-OPS-004` through `CAP-OPS-006`) is
conditional, and platform claims require exact artifact, OS, architecture,
runtime role, and accepted evidence.

Source-versus-release boundary: this repository carries the current v1.6.0
release source. A checkout or source-built candidate does not, by itself,
establish formal release status; Formal identity is established only by the
annotated v1.6.0 tag with the matching GitHub Release assets, and installation
must use an explicitly frozen candidate or exact formal artifact and its release
record. The formal v1.0.0 identity remains historical and unchanged. Native
Linux remains outside the supported platform target.

## One lifecycle implementation

`lifecycle/lifecycle.py` in the source tree is the single maintained
implementation of install, upgrade and uninstall. The release builder publishes
it as the bundle-root `lifecycle.py` and installs it at
`~/.local/share/SOP-GEO-001/lifecycle.py`. The bundle entrypoint and the
installed launcher only dispatch to that component; they do not maintain a
second algorithm. Python 3.11 or newer, standard library only, is required for
lifecycle actions and is enforced by the component itself.

## Release inventory and fixed identities

The current VERSION-derived release-candidate bundle is one top-level directory:

```text
SOP-GEO-001-v1.6.0/
├── SOP-GEO-001                 # bundle entry: --install or one-time --upgrade
├── README.md
├── lifecycle.py
├── dependency_preflight.sh
├── bin/SOP-GEO-001             # installed launcher
├── engine/SOP_GEO_001_v1.6.0.R
├── engine/software_tree_manifest.tsv
├── engine/config/product_dependencies.tsv
├── engine/references/...
├── SHA256SUMS
├── RELEASE_MANIFEST.json
└── release_inventory.tsv
```

- The bundle is built from one fixed launcher and the current VERSION-derived R
  engine; runtime version discovery is prohibited.
- `SHA256SUMS` and `RELEASE_MANIFEST.json` bind the payload identities. The
  `.tar.gz` asset has a separate SHA-256 file for download verification.
- `packaging/release_inventory.tsv` declares every bundle member, its installed
  target and mode. `RELEASE_MANIFEST.json` is generated from it.
- The installed `INSTALL_MANIFEST.json` records the product/version, the release
  manifest identity, and the exact `path`/`sha256`/`mode` of every owned file.
- Installed paths are records, not deletion instructions. The lifecycle removes
  only files declared by the matching release and installation records.
- `RELEASE_MANIFEST.json` `supported_platform` records product-bundle
  installation and use capability. It does not specify the host toolchain for
  deterministic release-archive construction.

## Installation

Run the extracted bundle entry from the bundle root:

```bash
tar -xzf SOP-GEO-001-v1.6.0.tar.gz
cd SOP-GEO-001-v1.6.0
./SOP-GEO-001 --install
```

| Observed state | Required behavior |
|---|---|
| Bundle files missing, unsafe, or checksum-invalid | Stop before writing. |
| `HOME` empty, relative, `/`, non-directory, a symlink, or unsafe | Stop before writing. |
| An existing controlled path is a symlink or non-directory | Stop before writing. |
| No installation exists | Stage, verify, publish the release payload and record, then publish the stable command last and run `--version`. |
| An intact identical installation exists | Return `ALREADY_INSTALLED` without rewriting files. |
| An older installation exists | Refuse and direct the user to `--upgrade`. |
| A newer installation exists | Refuse downgrade. |
| Same version, different identity/content | Refuse replacement. |
| Missing or changed installed files, invalid records, or unknown content | Refuse implicit repair and preserve existing objects. |
| Publication or the `--version` probe fails | Remove only objects created by this invocation and report incomplete cleanup. |

### One-time v1.5.0 adoption

The authentic v1.5.0 installed command predates the installed archive-upgrade
behavior. Running the explicit one-time dispatch `./SOP-GEO-001 --upgrade` from
the verified new bundle root performs a bounded adoption of exactly that known
installation. A plain `--install` never replaces an older installation; it
refuses with guidance to use the explicit dispatch.

1. The old `sop-geo-001-install-manifest-v1` record is checked against the
   documented v1.5.0 ownership layout and baseline: only the known control
   paths and the 1.5.0 release directory are accepted, every owned file is
   verified against its recorded SHA-256 and mode, and the old release
   declaration must identify product 1.5.0.
2. The new release and controls are staged, the installation record and stable
   command are switched, and the new `--version`/`--help` are verified.
3. Only verified old files are retired; the old release manifest is kept last as
   ownership evidence and empty owned directories are removed with `rmdir`.

Unknown or damaged historical layouts are refused rather than silently
imported. This is a one-time product adoption, not a general old-version
compatibility layer; later transitions use the installed `--upgrade`.

## Upgrade from an archive

Run the installed command from Home. Put exactly one matching archive and its
`.sha256` sidecar in Home, or select one archive explicitly:

```bash
cd ~
SOP-GEO-001 --upgrade
SOP-GEO-001 --upgrade --from "$HOME/Downloads/SOP-GEO-001-v1.6.0.tar.gz"
```

- Without `--from`, only Home itself is searched for `SOP-GEO-001-v*.tar.gz`.
  Zero candidates print guidance; multiple candidates require `--from`. There is
  no recursion, download, timestamp selection rather than explicit choice, or
  highest-version guess.
- The sidecar must contain exactly one standard entry naming the archive; the
  archive is read through the same open handle, extracted into a private
  work directory, and every member is checked against the release declaration
  before any installed file changes.
- Same-version identical bundles return `ALREADY_CURRENT`; same-version
  different content and downgrades are refused.
- On a preparation or switch failure, replaced controls are restored and only
  this attempt's objects are removed. After activation, old-file cleanup
  failures are reported without rollback.

## Uninstallation

Run the installed command from Home; no archive, network access or scientific
environment is needed:

```bash
cd ~
SOP-GEO-001 --uninstall
```

The command validates ownership, prints the product/version, program locations
and the user-data preservation boundary, then prompts exactly
`Continue uninstall? [Y/N]`. `Y`/`Yes` proceeds, `N`/`No`, blank input, EOF or
Ctrl-C cancels without writing. Ordinary payload that is already missing is
allowed; changed files, symlinks or invalid records refuse before confirmation.
Only validated ordinary files are deleted one at a time, and directory cleanup
uses `rmdir` only for empty owned directories. Shared `.local` parents, other
SOPs, scientific data/results, archives/checksums and user extraction
directories are preserved.

## Version and platform boundary

The fixed historical v0.8.1 launcher target remains exactly:

```text
~/.local/share/SOP-GEO-001/releases/0.8.1/SOP_GEO_001_v0.8.1.R
```

The v1.6.0 release target qualifies WSL x86_64 under `PLAT-FORMAL-V160-WSL` and
native macOS arm64 under `PLAT-FORMAL-V160-MAC`; the maintenance projection
uses those identities, but only the authorized publication establishes them as
Formal. The published v1.5.0 installation remains bound to
`PLAT-FORMAL-V150-WSL` / `PLAT-FORMAL-V150-MAC`. The GNU-tool builder remains
maintainer-only.

Native Linux, native Windows, bundled R, automatic update/rollback, and
private-GitHub authentication remain outside the contract.

The installed launcher handles exact single-argument `--help`, `--version` and
`--doctor` as Home-only information commands: the caller's working directory is
checked before any output or diagnosis, and a caller elsewhere is refused with
a nonzero status and a `cd ~` instruction. `--help` and `--version` remain
static and do not require R, Python or the engine; Doctor uses the fixed R
engine and stays read-only. `--upgrade [--from <archive>]` and `--uninstall`
run from Home and dispatch to the installed lifecycle component. A valid GSE
accession and every other input use the fixed R engine and retain its existing
behavior.

## Runtime requirements

`config/product_dependencies.tsv` declares the required host commands: Bash 3.2
or newer (bundle entry and launcher), Python 3.11 or newer (lifecycle), and
`Rscript` (scientific engine). The lifecycle enforces the Python floor itself;
the dependency preflight checks the declared commands and floors for the
actions that use it. GNU tar and GNU `sha256sum` requirements for the release
builder and the maintenance evidence archive are declared separately in
`config/dependency_manifest.tsv`; the ordinary lifecycle path uses `sha256sum` or
`shasum -a 256`. R package and route-specific requirements remain in
`config/dependency_manifest.tsv`.
