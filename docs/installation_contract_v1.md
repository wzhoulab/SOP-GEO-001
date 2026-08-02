# SOP-GEO-001 installation contract v1

This contract owns only distribution and user-level program-file lifecycle for
the v0.7 WSL/Linux pilot. It does not alter or interpret any scientific input,
result, terminal state, report or machine schema.

## Authorities and fixed identities

- The release asset is built from one approved launcher and one approved R
  engine; runtime version discovery is prohibited.
- The release bundle records payload SHA-256 identities in `SHA256SUMS` and
  `RELEASE_MANIFEST.json`; its `.tar.gz` has a separate SHA-256 file for
  download verification.
- `INSTALL_MANIFEST.json` records a fixed schema version, product/version,
  home-relative paths and SHA-256 identities for the launcher, engine and
  installed uninstaller.
- Paths in the installed manifest are records, not deletion instructions. The
  uninstaller uses only paths compiled into its approved script.

## Installation states

| Observed state | Required behavior |
| --- | --- |
| Bundle file missing, unsafe or checksum-invalid | Stop before writing. |
| `HOME`, `sha256sum` or `Rscript` unavailable | Stop before writing with a specific diagnostic. |
| No destination files exist | Install engine, uninstaller, manifest, then launcher; run `--version`. |
| Every destination has the approved identity | Verify and succeed without overwriting. |
| Some files are approved and other fixed files are missing | Install only the missing fixed files, then verify the complete installation. |
| Any destination differs, is a symlink or has an unsafe type | Stop before any write; do not treat the operation as an upgrade. |

Installation is entirely within `$HOME`. The installer never uses `sudo`,
edits shell profiles, installs or updates R/packages, contacts GitHub, scans
versions or touches `~/Lab_Project`.

## Uninstallation states

| Observed state | Required behavior |
| --- | --- |
| Installed manifest missing, unsafe or unsupported | Stop without deletion. |
| Existing program file matches its recorded SHA-256 | Eligible for deletion after confirmation. |
| Fixed program file is already missing | Treat as already removed. |
| Existing program file differs or is unsafe | Stop before confirmation and before every deletion. |
| Confirmation is `y`, `Y`, `yes` or `YES` | Remove only fixed verified program files. |
| Confirmation is negative or input reaches EOF | Cancel successfully without deletion. |

The uninstaller must not use recursive deletion. It may attempt `rmdir` only
for the exact release directory, releases directory and product directory, and
only succeeds when they are empty. It never removes the shared `~/.local/bin`
directory.

## Version and platform boundary

The implementation candidate uses `0.7.0-dev` because the approved Stage 2A
launcher targets that exact engine path. WSL/Linux is the only current platform
contract. macOS behavior, full runtime packaging, automatic update, upgrade,
rollback and private-GitHub authentication are outside this contract.
