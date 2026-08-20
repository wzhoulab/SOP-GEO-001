# SOP-GEO-001 installation contract v1

<!-- REGISTER:INSTALL_CURRENT_STATUS:BEGIN -->
This contract is interpreted through Register revision `S3R-REV-20260817-10` and snapshot `S3R-20260817-0be695129e31` (`PENDING_PI_REVIEW`). Formal `ART-FORMAL-V100` is `RELEASE_PUBLISHED_AND_VERIFIED`; `ART-DEV-V100-PRERC` is the promoted source candidate retained for provenance.

Installation lifecycle capability (`CAP-OPS-004` through `CAP-OPS-006`) is conditional and platform claims require exact artifact, OS, architecture, runtime role, and accepted evidence.
<!-- REGISTER:INSTALL_CURRENT_STATUS:END -->

Source-versus-release boundary: this repository carries the current v1.2.0
development source. A checkout or source-built candidate does not, by itself,
establish formal release status; installation must use an explicitly frozen
candidate or exact formal artifact and its release record. The formal v1.0.0
identity remains historical and unchanged.

## Release inventory and fixed identities

The current VERSION-derived source bundle is one top-level directory with a
root lifecycle entrypoint and the following release members:

```text
SOP-GEO-001-v1.2.0/
├── SOP-GEO-001
├── README.md
├── uninstall.sh
├── bin/SOP-GEO-001
├── engine/SOP_GEO_001_v1.2.0.R
├── SHA256SUMS
├── RELEASE_MANIFEST.json
└── release_inventory.tsv
```

- The bundle is built from one fixed launcher and the current VERSION-derived R
  engine; runtime version discovery is prohibited.
- `SHA256SUMS` and `RELEASE_MANIFEST.json` bind the payload identities. The
  `.tar.gz` asset has a separate SHA-256 file for download verification.
- `INSTALL_MANIFEST.json` records a fixed schema version, product/version,
  home-relative paths, and SHA-256 identities for the installed launcher,
  engine, and uninstaller.
- The root `SOP-GEO-001` is the only bundle lifecycle entrypoint. The bundle
  does not contain `install.sh`; the repository copy under `packaging/` is the
  builder's implementation source.
- `INSTALL_MANIFEST.json` records the active release and every managed file.
  It is replaced only after a staged upgrade has passed local validation.
- Installed-manifest paths are records, not deletion instructions. The
  uninstaller uses only paths compiled into its approved script.
- `RELEASE_MANIFEST.json` `supported_platform` records product-bundle
  installation and use capability. It does not specify the host toolchain for
  deterministic release-archive construction.

## Installation states

| Observed state | Required behavior |
|---|---|
| Bundle file is missing, unsafe, or checksum-invalid | Stop before writing. |
| `HOME` is empty, relative, `/`, non-directory, a symlink, non-canonical through `.`/`..`, or contains an unsafe control component | Stop before writing. |
| An existing installation parent component is a symlink, not a directory, or lacks required access | Stop before writing. |
| `HOME`, a supported SHA-256 backend, a required install command, or `Rscript` is unavailable | Stop before writing with a specific diagnostic. |
| No destination files exist | Install engine, uninstaller, manifest, then launcher; run `--version`. |
| Every destination has the approved identity | Verify and succeed without overwriting. |
| Some files are approved and other fixed files are missing | Install only the missing fixed files, then verify the complete installation. |
| Any destination differs, is a symlink, or has an unsafe type | Stop before any write; install does not silently become an upgrade. |
| A different active release exists | Stop and direct the user to run `./SOP-GEO-001 --upgrade` from the new bundle. |

`./SOP-GEO-001 --upgrade` is driven only by the new, already downloaded and
verified bundle. It verifies the bundle and active installation, stages the
new release while the old launcher remains available, prevalidates the new
manifest and candidate launcher, then switches the launcher last. If final
publication or validation fails, the old launcher and active release are
restored and the new staging/release paths are removed. On success only the
previous active release and this transaction's temporary files are removed.
No archive scan, network lookup, rollback store, upgrade history, or second
version mapping is maintained.

Installation remains entirely within `$HOME`. The installer never uses
`sudo`, edits shell profiles, installs or updates R/packages, contacts GitHub,
scans versions, or touches `~/Lab_Project`. It requires Bash 3.2 or newer,
accepts `sha256sum` or `shasum -a 256`, validates every inventory-controlled destination,
and rejects symlinks in every installation-controlled parent component.

## Uninstallation states

| Observed state | Required behavior |
|---|---|
| `HOME` is empty, relative, `/`, non-directory, a symlink, non-canonical through `.`/`..`, or an installed parent component is a symlink | Stop before confirmation and deletion. |
| Launcher and product root are both absent | Report already uninstalled and exit successfully without requiring a checksum backend. |
| Installed manifest is missing, unsafe, or unsupported | Stop without deletion. |
| Existing program file matches its recorded SHA-256 | Eligible for deletion after confirmation. |
| Fixed program file is already missing | Treat as already removed. |
| Existing program file differs or is unsafe | Stop before confirmation and before every deletion. |
| Confirmation is `y`, `Y`, `yes`, or `YES` | Remove only fixed verified program files. |
| Confirmation is negative or input reaches EOF | Cancel successfully without deletion. |
| A fixed file removal fails | Stop immediately, report an incomplete uninstall, and retain the exact remaining suffix without rollback. |
| A known directory is non-empty | Retain it with a notice and continue successfully. |
| A known empty directory cannot be removed | Report an incomplete uninstall and exit unsuccessfully. |

The uninstaller requires Bash 3.2 or newer and selects either `sha256sum` or
`shasum -a 256`. It revalidates fixed parent components, the manifest, and all
remaining managed-file identities after confirmation and before every managed
file removal. It does not use recursive deletion. It may attempt
`rmdir` only for the exact release directory, releases directory, and product
directory. It never removes the shared `~/.local/bin`, `~/.local/share`,
`~/.local`, HOME, or any analysis data.

## Version and platform boundary

The fixed historical v0.8.1 launcher target remains exactly:

```text
~/.local/share/SOP-GEO-001/releases/0.8.1/SOP_GEO_001_v0.8.1.R
```

<!-- REGISTER:INSTALL_PLATFORM:BEGIN -->
For formal `ART-FORMAL-V081`, WSL x86_64 and native macOS arm64 user installation/use are qualified only under their exact evidence records. The macOS lineage uses artifact-only verified equivalence and preserves exact OS, architecture, and runtime role. The formal Linux/GNU builder record is maintainer-only and formal-artifact-only.

For formal product `ART-FORMAL-V100`, exact artifact relation `ART-DEV-V100-WSL-ARCHIVE` → `ART-FORMAL-V100` records WSL x86_64 user installation/use on Ubuntu 24.04.1 WSL2 x86_64. Ordinary native Linux and macOS arm64 are `POST_V1_DEFERRED` qualification work, not failures or incompatibilities; the formal v0.8.1 macOS qualification remains artifact-specific. Native Windows, bundled R, automatic update/upgrade/rollback, and private-GitHub authentication remain outside the contract.
<!-- REGISTER:INSTALL_PLATFORM:END -->

Formal v1.0.0 support is limited to WSL x86_64, directly qualified on Ubuntu 24.04.1 WSL2 x86_64. The current v1.2.0 source does not change that qualification. Ordinary native Linux and macOS arm64 remain `POST_V1_DEFERRED` work; this means not currently qualified, not failed or incompatible. The formal v0.8.1 macOS arm64 qualification remains bound only to its exact historical artifact.

The installed launcher handles only exact single-argument `--help` and
`--version` before HOME, engine, and Rscript checks. Those static commands do
not require R. `--doctor`, a valid GSE accession, and every nonexact input
continue to use the fixed R engine and retain its existing behavior.
