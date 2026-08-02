# Local CLI and installation pilot

This guide describes the Stage 2A launcher and Stage 2B distribution candidate
for WSL2 and ordinary Linux Bash. macOS validation is reserved for v0.8, and
native Windows CMD/PowerShell is not supported.

The Stage 2B output is still a `0.7.0-dev` implementation candidate. A formal
`SOP-GEO-001-v0.7.0.tar.gz` private-GitHub Release asset can exist only after
the remaining v0.7 validation and release-promotion stages are approved.

## Release bundle

The offline builder creates this user-facing directory and matching `.tar.gz`
asset:

```text
SOP-GEO-001-v0.7.0-dev/
├── install.sh
├── uninstall.sh
├── bin/
│   └── SOP-GEO-001
├── engine/
│   └── SOP_GEO_001_v0.7.0-dev.R
├── SHA256SUMS
├── RELEASE_MANIFEST.json
└── QUICK_START.md
```

The intended formal distribution source is the laboratory's private GitHub
repository Releases page. Users should download the deliberately built release
asset, not GitHub's automatically generated `Source code` archives.

Repository maintainers can build the development asset offline with:

```bash
bash scripts/build_release_bundle.sh OUTPUT_DIRECTORY
```

The builder refuses existing outputs, verifies the frozen v0.7.0-dev engine
identity, emits an internally checksummed bundle and writes a separate archive
SHA-256 file. It does not commit, tag, push or contact GitHub.

## Prerequisites

- WSL2 or ordinary Linux with Bash;
- `Rscript` already available on `PATH`;
- `sha256sum`;
- a writable user home directory.

The bundle does not contain an R runtime. No step uses `sudo`, installs R or R
packages, changes a shell profile or accesses the network.

## Install

From the extracted release directory:

```bash
bash install.sh
```

The installer first verifies the fixed release inventory and all payload
hashes. It then preflights every destination before writing anything. Existing
files with the exact approved identity are reused; any changed file, directory
in place of a file or symlink destination stops the install. A different or
older installation is never overwritten as an implicit upgrade.

The installed layout is:

```text
~/.local/bin/SOP-GEO-001
~/.local/share/SOP-GEO-001/
├── releases/0.7.0-dev/
│   └── SOP_GEO_001_v0.7.0-dev.R
├── uninstall.sh
└── INSTALL_MANIFEST.json
```

The engine, uninstaller and deterministic manifest are published before the
launcher. The launcher is published last and checked through `--version`.
Repeating `bash install.sh` with the same bundle verifies the existing files
and succeeds without overwriting them.

If `~/.local/bin` is not on `PATH`, the installer prints an exact `export`
command for the current shell. It deliberately does not edit `.bashrc`,
`.profile` or another shell file.

## Use

```bash
SOP-GEO-001 --version
SOP-GEO-001 --help
SOP-GEO-001 --doctor
SOP-GEO-001 GSEXXXXX
```

The launcher may be called from any directory. For engine operations it enters
`$HOME` and executes only:

```text
Rscript --vanilla <fixed-approved-engine> <original-arguments>
```

The R engine remains solely responsible for GSE validation, help/version and
Doctor output, stage messages, scientific terminal states and exits 0/1/2/3.
The launcher never scans release directories or selects a highest version.

## Uninstall

From any directory:

```bash
SOP-GEO-001 --uninstall
```

This exact single argument is handled before the launcher checks the R engine
or `Rscript`. Uninstallation therefore remains available if R has been removed
or the engine is already missing.

Before showing the confirmation prompt, the uninstaller validates the fixed
manifest identity and SHA-256 of every remaining program file. A changed,
unsafe or unrecognized file stops all deletion. After confirmation, it removes
only the fixed launcher, engine, installed uninstaller and manifest, then tries
to remove only known SOP directories that are empty.

If the installed launcher is missing, retain or re-download the exact matching
release bundle and run:

```bash
bash uninstall.sh
```

The release-bundle copy uses the same installed manifest and fixed targets.
Neither uninstall route deletes `~/Lab_Project`, analysis results, R, R
packages, a shell profile or another SOP.

## Development identity

The approved Stage 1D engine remains 13,508 lines with SHA-256:

```text
2e5c7eaa852acac9f2af3631ea5b416c840932981a73685e6f2f7b743825dbc1
```

Formal `0.7.0` promotion must update the engine filename, launcher path,
packaging identities and tests together. Stage 2B does not masquerade the
development engine as a formal release.
