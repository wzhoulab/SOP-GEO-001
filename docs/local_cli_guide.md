# Local CLI guide

The latest closed formal product is `ART-FORMAL-V150` (v1.5.0), qualified for WSL x86_64 and native macOS arm64 under its exact artifact. Native Linux remains outside formal support.

Historical product facts remain bound to recorded snapshot `S3R-20260817-340dc62644c4`; the v1.5.0 formal artifact and platform relations are recorded in the canonical [validation records](../validation/records).

Source-versus-release boundary: this repository carries the current v1.6.0
development source. A checkout or source-built candidate does not, by itself,
establish formal release status, and v1.6.0 has not been qualified on native
macOS arm64. Formal v1.0.0 installation and historical verification must use the
exact formal artifact and its release record; that identity remains historical
and unchanged.

v1.5.0 is the latest closed formal product, qualified for WSL x86_64 and native
macOS arm64. Native Linux remains outside the formal support scope.

## Current source bundle

The release builder creates this user-facing directory and matching `.tar.gz`
asset for the current VERSION-derived source identity. Its lifecycle entrypoint
is the executable `SOP-GEO-001` at the bundle root:

```text
SOP-GEO-001-v1.6.0/
├── SOP-GEO-001
├── README.md
├── lifecycle.py
├── dependency_preflight.sh
├── VERSION
├── release_inventory.tsv
├── bin/
│   └── SOP-GEO-001
├── engine/
│   └── SOP_GEO_001_v1.6.0.R
├── SHA256SUMS
└── RELEASE_MANIFEST.json
```

Place the archive and its external `.sha256` file in the same directory, then
verify before extraction:

```bash
sha256sum -c SOP-GEO-001-v1.6.0.tar.gz.sha256
tar -xzf SOP-GEO-001-v1.6.0.tar.gz
cd SOP-GEO-001-v1.6.0
./SOP-GEO-001 --install
cd ~
SOP-GEO-001 --version
SOP-GEO-001 --doctor
```

On macOS, use `shasum -a 256 -c` in place of `sha256sum -c`.

Linux/WSL release maintainers with GNU tar can build a source-validation
asset offline with:

```bash
bash scripts/build_release_bundle.sh OUTPUT_DIRECTORY
```

The builder is intentionally a Linux/WSL maintainer authority, not a product
platform requirement. It refuses non-Linux or non-GNU-tar environments and
existing outputs, verifies the VERSION-derived current engine identity, renders
the launcher from `VERSION` and the engine-owned
`CLI_USAGE`, emits an internally checksummed bundle and writes a separate
archive SHA-256 file. It does not commit, tag, push or contact GitHub.

Run the current validation-records consistency contract with:

```bash
bash tests/run_current_validation_records_tests.sh
```

This current gate proves the migrated validation records and the accepted
snapshot binding, and rejects a tampered record set. It does not prove an
annotated tag,
GitHub Release, or published Release asset; the v1.0.0 formal gate is a
separate explicit historical-object check.

## Source verification versus release installation

Formal v1.5.0 support is WSL x86_64 under `PLAT-FORMAL-V150-WSL` and native macOS arm64 under `PLAT-FORMAL-V150-MAC`.

Native Linux, native Windows, bundled R, automatic update/upgrade/rollback, and private-GitHub authentication remain outside the contract.

Formal v1.5.0 support is bound to its exact formal artifact on WSL x86_64 and native macOS arm64. Native Linux remains outside the formal support scope, and historical macOS arm64 qualification remains bound only to its exact artifact.

The release bundle contains the product README, lifecycle entrypoint, analysis
launcher payload, runtime closure, and release authorities above. It does not
contain Git history or repository tests; verify it with the external archive
checksum and the internal `SHA256SUMS`.

## Prerequisites

- WSL2, ordinary Linux, or macOS with Bash 3.2 or newer;
- `Rscript` already available on `PATH`;
- either `sha256sum` or `shasum` with SHA-256 support;
- a writable user home directory.

The bundle does not contain an R runtime. Shell installation and uninstallation
do not use `sudo`, install R or R packages, change a shell profile or access the
network. The installed maintainer-only `--maintain` command may update only the
declared R dependency set using the configured repositories. Analysis runs still require external access to GEO/NCBI. The fixed
annotation reference is product-owned: it is installed with the bundle and read
locally, so no reference acquisition or download occurs at run time.

At analysis startup, mandatory package probing, installation and final
loadability validation run in clean child processes using the same R executable,
HOME and user-library precedence as the analysis. Missing packages may therefore
require repository access at that time; package installation is not part of the
shell installer. A failed child-process validation remains a technical
environment failure and does not proceed to GEO acquisition.

An individually loadable namespace is not sufficient evidence that the runtime
package set is compatible. Current dplyr, vctrs and tibble constraints are
checked together, followed by an offline dplyr mutate smoke test in another
clean process. Any bounded repair is installed into the user's first
`R_LIBS_USER` library; system libraries are never overwritten. Failure output
retains the original condition class, call and message for `--doctor` review.

## Install

From the extracted release directory:

```bash
./SOP-GEO-001 --install
```

The lifecycle entrypoint first verifies the fixed release inventory and all payload
hashes. It then preflights every destination before writing anything. Existing
files with the exact approved identity are reused; any changed file, directory
in place of a file or symlink destination stops the install. A different or
older installation is never overwritten as an implicit upgrade.

The installed layout is:

```text
~/.local/bin/SOP-GEO-001
~/.local/share/SOP-GEO-001/
├── releases/0.8.1/
│   └── SOP_GEO_001_v0.8.1.R
├── uninstall.sh
└── INSTALL_MANIFEST.json
```

The engine, uninstaller and deterministic manifest are published before the
launcher. The launcher is published last and checked through `--version`.
Repeating `./SOP-GEO-001 --install` with the same bundle verifies the existing files
and succeeds without overwriting them.

To upgrade, download, verify, and extract the newer formal bundle, then run its
entrypoint from that new directory:

```bash
cd ~/SOP-GEO-001-v1.5.0
./SOP-GEO-001 --upgrade
```

For maintenance, use the installed launcher from Home:

```bash
cd ~
SOP-GEO-001 --maintain
```

This writes one self-validating evidence archive under
`~/Lab_Project/SOP_GEO_001_Maintenance/`; it does not modify repository
coverage/Register or project results. See [the maintenance-window note](maintenance_mode_v1.md).

The installed launcher does not search for archives or contact the network.
The new release is staged and validated before the launcher is switched; the
old active release is removed only after final local validation.

If `~/.local/bin` is not on `PATH`, the installer prints an exact `export`
command for the current shell. It deliberately does not edit `.bashrc`,
`.profile` or another shell file.

## Use

Information commands are Home-only; run analysis from Home as well:

```bash
cd ~
SOP-GEO-001 --version
SOP-GEO-001 --help
SOP-GEO-001 --doctor
SOP-GEO-001 GSEXXXXX
```

The launcher checks the caller's working directory against the resolved Home
root before printing `--help`/`--version` or starting Doctor. Elsewhere,
including a Home subdirectory, it refuses with a nonzero status and asks you to
run `cd ~` first; it never changes directory on its own. The three information
commands remain independent of the installed engine, Rscript, R packages,
analysis results and the network.

For Doctor and analysis operations the launcher enters `$HOME` and executes
only:

```text
Rscript --vanilla <fixed-approved-engine> <original-arguments>
```

The normal scientific task summarizes the requested action, the input accession
and the intended output directory, then asks `Proceed [P] / Quit [Q]`. `P` or
`Proceed` starts the run; `Q` or `Quit` cancels it without a scientific
outcome, and empty input, end of input or interruption does not start it.

During analysis, coarse unnumbered `[STAGE]` boundaries and progress lines with
actual completed counts are written to stderr and flushed before long
operations. They remain visible in non-interactive and redirected runs without
changing stdout, final outcome text, machine records, or exit status. They do
not represent percentages or time estimates.

The R engine remains solely responsible for GSE validation, Doctor output,
stage messages, scientific terminal states and the exit status. Success is 0
and `STOPPED_FOR_REVIEW` is 3; `FAILED` propagates as 1; invalid usage and a
non-Home information-command invocation are 2; cancelling at the
Proceed/Quit confirmation is 130 and is not a scientific failure. Direct
Rscript invocation retains matching `--help` and `--version` support. The
launcher never scans release directories or selects a highest version.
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

Before showing the confirmation prompt, the uninstaller validates a safe
absolute HOME, all fixed installed parent components, the fixed manifest
identity and SHA-256 of every remaining program file. It supports either
`sha256sum` or `shasum -a 256`. A changed, unsafe or unrecognized file stops all
deletion. After confirmation it repeats those checks immediately before the
first deletion, removes only the fixed launcher, engine, installed uninstaller
and manifest, then removes only known empty SOP directories. Non-empty known
directories are retained with a notice; an unexpected file- or empty-directory
removal failure reports an incomplete uninstall instead of a false success.

If both the fixed launcher and product root are absent, the matching bundle
copy reports that the product is already uninstalled. A missing manifest is
never treated as success while either of those installation entry points
remains.

If the installed launcher is missing, retain or re-download the exact matching
release bundle and run:

```bash
bash uninstall.sh
```

The release-bundle copy uses the same installed manifest and fixed targets.
Neither uninstall route deletes `~/Lab_Project`, analysis results, R, R
packages, a shell profile or another SOP.
