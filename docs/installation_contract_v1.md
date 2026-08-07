# SOP-GEO-001 installation contract v1

This contract records the fixed v0.8.1 current-source user-level installation
layout and its program-file lifecycle for WSL/Linux and macOS Bash. Source,
packaging, and documentation consistency does not establish remote release
identity; a formal version is established separately by its formal merge,
annotated tag, GitHub Release, and asset readback. Formal v0.8.0 and earlier
release records and assets remain immutable. Neither identity alters or
interprets scientific input, results, terminal states, reports, or the machine
schema.

## Release inventory and fixed identities

The current source bundle contains exactly six user-facing files:

```text
SOP-GEO-001-v0.8.1/
├── install.sh
├── uninstall.sh
├── bin/SOP-GEO-001
├── engine/SOP_GEO_001_v0.8.1.R
├── SHA256SUMS
└── RELEASE_MANIFEST.json
```

- The bundle is built from one fixed launcher and the fixed current v0.8.1 R
  engine; runtime version discovery is prohibited.
- `SHA256SUMS` and `RELEASE_MANIFEST.json` bind the payload identities. The
  `.tar.gz` asset has a separate SHA-256 file for download verification.
- `INSTALL_MANIFEST.json` records a fixed schema version, product/version,
  home-relative paths, and SHA-256 identities for the installed launcher,
  engine, and uninstaller.
- Those three payloads plus `INSTALL_MANIFEST.json` itself are the exact four
  managed installation files. Installer, uninstaller, and regression-test
  inventories must remain aligned when this set changes.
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
| Any destination differs, is a symlink, or has an unsafe type | Stop before any write; do not treat the operation as an upgrade. |

Installation remains entirely within `$HOME`. The installer never uses
`sudo`, edits shell profiles, installs or updates R/packages, contacts GitHub,
scans versions, or touches `~/Lab_Project`. It requires Bash 3.2 or newer,
accepts `sha256sum` or `shasum -a 256`, validates all four fixed destinations,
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

The current product version is `0.8.1`, and the fixed current launcher
targets exactly:

```text
~/.local/share/SOP-GEO-001/releases/0.8.1/SOP_GEO_001_v0.8.1.R
```

The manifest identifies WSL/Linux and macOS Bash. Formal v0.8.0 retains its
Apple Silicon host and x86_64 R cold-start evidence. Native arm64 R validation
remains a later v0.8 exit requirement and is not part of this metadata
correction. Native Windows shells, bundled R runtimes, automatic update,
upgrade, rollback, and private-GitHub authentication remain outside this
contract.

Platform acceptance is partitioned by authority. Current-source acceptance is
`144` cases: metadata source-local `11`, scientific/reporting `25`,
engineering `48`, machine record `19`, launcher `37`, and installation
source-only `4`. Frozen-archive installation and bundle lifecycle acceptance
is `103` cases and requires an explicit archive path plus canonical expected
SHA-256; the archive is verified before extraction. Linux/WSL release-builder
authority is `3` cases: metadata bundle-build `1` and deterministic
build/rebuild `2`. Thus the Linux/WSL full local inventory is
`144 + 103 + 3 = 250`.

The planned native macOS arm64 denominator is `144 + 103 = 247` and remains
`NOT_RUN` until executed with a frozen, SHA-bound candidate archive. Builder
cases are explicitly `UNSUPPORTED_BY_AUTHORITY` there, not skipped and not
counted as passes. Historical annotated-tag identity and normalized engine
comparison are repository-only gates outside these denominators. Formal
merge, annotated tag, GitHub Release, asset, sidecar, and download readback
are post-release remote identity gates and remain `NOT_RUN` before release.

The installed launcher handles only exact single-argument `--help` and
`--version` before HOME, engine, and Rscript checks. Those static commands do
not require R. `--doctor`, a valid GSE accession, and every nonexact input
continue to use the fixed R engine and retain its existing behavior.
