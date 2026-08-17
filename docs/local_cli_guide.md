# Local CLI guide

<!-- REGISTER:CLI_CURRENT_STATUS:BEGIN -->
This guide distinguishes historical formal product `ART-FORMAL-V081` (v0.8.1) from published formal product `ART-FORMAL-V100` (v1.0.0).

The formal product is `RELEASE_PUBLISHED_AND_VERIFIED` and the promoted source candidate is `ART-DEV-V100-PRERC`. The six-domain RC audit, annotated tag, GitHub Release, exact assets, and remote readback are complete for the WSL x86_64 scope; native Linux and macOS arm64 remain post-v1 deferred. Current facts are bound to Register snapshot `S3R-20260817-a32f094807a2` (`PENDING_PI_REVIEW`).
<!-- REGISTER:CLI_CURRENT_STATUS:END -->

Source-versus-release boundary: this repository carries the current v1.0.0
source identity. A checkout or source-built candidate does not, by itself,
establish formal release status; user installation must use the exact formal
artifact and its release record. The formal v0.8.1 identity remains historical
and unchanged.

## Current source bundle

The release builder creates this user-facing directory and matching `.tar.gz`
asset for the current v1.0.0 source identity:

```text
SOP-GEO-001-v1.0.0/
├── install.sh
├── uninstall.sh
├── bin/
│   └── SOP-GEO-001
├── engine/
│   └── SOP_GEO_001_v1.0.0.R
├── SHA256SUMS
└── RELEASE_MANIFEST.json
```

Place the archive and its external `.sha256` file in the same directory, then
verify before extraction:

```bash
sha256sum -c SOP-GEO-001-v1.0.0.tar.gz.sha256
tar -xzf SOP-GEO-001-v1.0.0.tar.gz
cd SOP-GEO-001-v1.0.0
sha256sum -c SHA256SUMS
```

On macOS, use `shasum -a 256 -c` in place of `sha256sum -c`.

Linux/WSL release maintainers with GNU tar can build a source-validation
asset offline with:

```bash
bash scripts/build_release_bundle.sh OUTPUT_DIRECTORY
```

The builder is intentionally a Linux/WSL maintainer authority, not a product
platform requirement. It refuses non-Linux or non-GNU-tar environments and
existing outputs, verifies the fixed current v1.0.0
engine identity, renders the launcher from `VERSION` and the engine-owned
`CLI_USAGE`, emits an internally checksummed bundle and writes a separate
archive SHA-256 file. It does not commit, tag, push or contact GitHub.

Run the local formal-release metadata consistency gate with:

```bash
bash tests/run_current_metadata_consistency_tests.sh --source
```

This gate proves internal source, packaging, documentation, test, and
historical-manifest consistency. It does not prove an annotated tag, GitHub Release, or published Release asset; those identities belong to a separate
post-release readback gate.

## Source verification versus release installation

<!-- REGISTER:CLI_PLATFORM:BEGIN -->
Formal v0.8.1 and accepted Stage 3 qualifications remain artifact-specific. Formal v1.0.0 support is limited to WSL x86_64, with exact qualification recorded in `PLAT-FORMAL-V100-WSL`.

Ordinary native Linux and macOS arm64 are `POST_V1_DEFERRED` qualification work, not failures or incompatibilities. Historical v0.8.1 macOS arm64 qualification is not inherited by v1.0.0; native Windows, bundled R, automatic update/upgrade/rollback, and private-GitHub authentication remain outside the contract.
<!-- REGISTER:CLI_PLATFORM:END -->

Current/formal v1.0.0 support is limited to WSL x86_64, directly qualified on Ubuntu 24.04.1 WSL2 x86_64. Ordinary native Linux and macOS arm64 are `POST_V1_DEFERRED` qualification work, meaning not currently qualified rather than failed or incompatible. Historical macOS arm64 qualification remains bound only to the formal v0.8.1 artifact; no v1.0.0 qualification is inherited from historical macOS, WSL, or static Darwin tests.

The release bundle contains only the six files above. It does not contain Git
history or repository tests; verify it with the external archive checksum and
the internal `SHA256SUMS`.

## Prerequisites

- WSL2, ordinary Linux, or macOS with Bash 3.2 or newer;
- `Rscript` already available on `PATH`;
- either `sha256sum` or `shasum` with SHA-256 support;
- a writable user home directory.

The bundle does not contain an R runtime. No installation or uninstallation
step uses `sudo`, installs R or R packages, changes a shell profile or accesses
the network. Analysis runs still require external access to GEO/NCBI. The fixed
annotation bundle may also be acquired when controlled reference installation
is required.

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
├── releases/0.8.1/
│   └── SOP_GEO_001_v0.8.1.R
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

The launcher may be called from any directory. Exact single-argument `--help`
and `--version` commands return directly from the launcher before checking
HOME, the installed engine, or Rscript. Their output is generated from the same
approved help and version sources used by the R executable.

For Doctor and analysis operations the launcher enters `$HOME` and executes
only:

```text
Rscript --vanilla <fixed-approved-engine> <original-arguments>
```

During analysis, coarse unnumbered `[STAGE]` boundaries are written to stderr
and flushed before long operations. They remain visible in non-interactive and
redirected runs without changing stdout, final outcome text, machine records,
or exit status. They do not represent percentages or time estimates.

The R engine remains solely responsible for GSE validation, Doctor output,
stage messages, scientific terminal states and exits 0/1/2/3. Direct Rscript
invocation retains matching `--help` and `--version` support. The launcher
never scans release directories or selects a highest version.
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
