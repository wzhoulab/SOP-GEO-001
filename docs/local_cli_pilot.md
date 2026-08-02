# Local CLI and installation pilot

This guide describes the Stage 2A launcher, Stage 2B distribution candidate and
Stage 2C runtime-guidance consolidation for WSL2 and ordinary Linux Bash.
macOS validation is reserved for v0.8, and native Windows CMD/PowerShell is not
supported.

The locally promoted output is a formal `0.7.0` release candidate. Its
`SOP-GEO-001-v0.7.0.tar.gz` asset must not be published until the remaining
default-branch, tag and publication stages are separately approved.

## Release bundle

The offline builder creates this user-facing directory and matching `.tar.gz`
asset:

```text
SOP-GEO-001-v0.7.0/
├── install.sh
├── uninstall.sh
├── bin/
│   └── SOP-GEO-001
├── engine/
│   └── SOP_GEO_001_v0.7.0.R
├── SHA256SUMS
└── RELEASE_MANIFEST.json
```

The intended formal distribution source is the laboratory's private GitHub
repository Releases page. Users should download the deliberately built release
asset, not GitHub's automatically generated `Source code` archives.

Repository maintainers can build the local formal asset offline with:

```bash
bash scripts/build_release_bundle.sh OUTPUT_DIRECTORY
```

The builder refuses existing outputs, verifies the approved formal v0.7.0
engine identity, emits an internally checksummed bundle and writes a separate
archive SHA-256 file. It does not commit, tag, push or contact GitHub.

## Implementation-candidate acceptance

An implementation-candidate ZIP is an exported source-and-test snapshot, not a
Git-history archive. After extracting it outside the Windows-mounted filesystem,
run the five current offline suites with:

```bash
bash tests/run_all_offline_tests.sh
```

The current entry points locate the project from their own script paths, so the
snapshot does not need `.git`. Final Stage 2C acceptance requires `142/142`
current contracts from this ZIP. The separate `9/9` historical release-identity
gate must run in the authoritative repository containing the fixed annotated
tags and their Git objects; it is not a candidate-ZIP contract.

Check ZIP integrity with either available local command:

```bash
unzip -t SOP-GEO-001_v0.7.0_stage-2C_implementation-candidate.zip
python3 -m zipfile -t SOP-GEO-001_v0.7.0_stage-2C_implementation-candidate.zip
```

Only one successful method is required. The Python command is the accepted
fallback when `unzip` is not installed.

## Prerequisites

- WSL2 or ordinary Linux with Bash;
- `Rscript` already available on `PATH`;
- `sha256sum`;
- a writable user home directory.

The bundle does not contain an R runtime. No installation or uninstallation
step uses `sudo`, installs R or R packages, changes a shell profile or accesses
the network. Analysis runs still require external access to GEO/NCBI.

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
├── releases/0.7.0/
│   └── SOP_GEO_001_v0.7.0.R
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
`SOP-GEO-001 --help` is the lasting installed runtime reference. It states the
SOP scope, the single-GSE command, the meaning and next action for each run
outcome, and where to begin reviewing a successful final project.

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

## RC-1 provenance and formal identity

The Stage 2C engine is 13,553 lines with SHA-256:

```text
bc1f33b25f45e70377e04dac5a9a216fc21a8f99bd8843667c4ac48030ae9abc
```

Relative to the approved Stage 1D identity, only `CLI_USAGE` changed. Scientific
analysis, dependency handling, Doctor behavior, output schemas and exit codes
remain unchanged.

The Stage 3C local promotion updates the engine filename, launcher path,
packaging identities and tests together. Normalizing the formal version and
filename literals back to their RC-1 values restores exact engine byte
identity; no scientific behavior changes. The local formal identity does not
itself create a tag or publish a Release.
