# Local CLI pilot

This document describes the Stage 2A development-pilot layout for the thin
`SOP-GEO-001` launcher. It is limited to WSL2 and ordinary Linux Bash
environments. macOS validation is reserved for v0.8, and native Windows
CMD/PowerShell is not supported.

Stage 2A does not provide an installer or release bundle. The manual copy below
is for development verification only. Stage 2B will provide the approved
user-facing `install.sh`, installed uninstaller, installation manifest and
private-GitHub release asset.

## Prerequisites

- Bash;
- `Rscript` available on `PATH`;
- a writable user home directory;
- the complete approved v0.7.0-dev repository tree.

No step requires `sudo`, changes a shell profile, installs R or installs an R
package.

## Fixed pilot layout

```text
~/.local/bin/SOP-GEO-001
~/.local/share/SOP-GEO-001/releases/0.7.0-dev/
└── SOP_GEO_001_v0.7.0-dev.R
```

The launcher contains this exact engine path. It never scans release
directories, reads `VERSION`, selects a highest version, follows a
`current`/`latest` pointer or falls back to another engine.

Before copying, stop if either destination already exists and is not the same
approved file. Stage 2A does not define replacement or upgrade behavior.

From the repository root, the manual pilot copy is:

```bash
mkdir -p "$HOME/.local/bin"
mkdir -p "$HOME/.local/share/SOP-GEO-001/releases/0.7.0-dev"

cp bin/SOP-GEO-001 \
  "$HOME/.local/bin/SOP-GEO-001"
cp SOP_GEO_001_v0.7.0-dev.R \
  "$HOME/.local/share/SOP-GEO-001/releases/0.7.0-dev/SOP_GEO_001_v0.7.0-dev.R"

chmod 755 "$HOME/.local/bin/SOP-GEO-001"
chmod 644 \
  "$HOME/.local/share/SOP-GEO-001/releases/0.7.0-dev/SOP_GEO_001_v0.7.0-dev.R"
```

The approved Stage 1D engine identity is 13,508 lines with SHA-256:

```text
2e5c7eaa852acac9f2af3631ea5b416c840932981a73685e6f2f7b743825dbc1
```

If `~/.local/bin` is not already on `PATH`, it may be added to the current Bash
session without changing a profile:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Permanent PATH configuration remains a deliberate user or administrator
action. Stage 2A does not edit `.bashrc`, `.profile` or other shell files.

## Pilot verification and use

```bash
SOP-GEO-001 --version
SOP-GEO-001 --help
SOP-GEO-001 --doctor
SOP-GEO-001 GSEXXXXX
```

The launcher may be called from any directory. For all engine operations it
enters `$HOME`, verifies the one approved engine, checks `Rscript`, then runs:

```text
Rscript --vanilla <fixed-approved-engine> <original-arguments>
```

The R engine remains solely responsible for GSE validation, help/version and
Doctor output, stage messages, scientific terminal states and process exits
0/1/2/3. Consequently, Stage 2A intentionally preserves the engine's current
`Rscript ...` wording in `--help`.

## Stage 2A removal

The default command `SOP-GEO-001 --uninstall` is already reserved in the
launcher contract, but the installed uninstaller and manifest are Stage 2B
deliverables. Until Stage 2B is implemented, this development-pilot copy must
be removed manually:

```bash
rm "$HOME/.local/bin/SOP-GEO-001"
rm "$HOME/.local/share/SOP-GEO-001/releases/0.7.0-dev/SOP_GEO_001_v0.7.0-dev.R"
rmdir "$HOME/.local/share/SOP-GEO-001/releases/0.7.0-dev" 2>/dev/null || true
rmdir "$HOME/.local/share/SOP-GEO-001/releases" 2>/dev/null || true
rmdir "$HOME/.local/share/SOP-GEO-001" 2>/dev/null || true
```

These commands target program files only. They do not remove `~/Lab_Project`,
analysis results, R, R packages or any other SOP.
