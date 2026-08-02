# SOP-GEO-001 v0.7.0-dev quick start

This development release bundle supports WSL2 and ordinary Linux Bash. It
installs only into the current user's home directory and does not use `sudo`.
macOS validation is reserved for v0.8.

## Before installing

The machine must already provide `Rscript` on `PATH`. This bundle does not
install R, R packages or a complete runtime environment.

From the extracted release directory, run:

```bash
bash install.sh
```

The installer verifies the release payload, refuses to overwrite different
existing files, installs the fixed approved engine and runs a version
self-check. It does not edit `.bashrc`, `.profile` or another shell file.

If the installer reports that `~/.local/bin` is not on `PATH`, run the exact
`export PATH=...` command printed by the installer for the current shell.

## Use

```bash
SOP-GEO-001 --version
SOP-GEO-001 --help
SOP-GEO-001 --doctor
SOP-GEO-001 GSEXXXXX
```

Analysis runs are rooted at the user's home directory and write projects under
`~/Lab_Project` according to the R engine's existing contract.

## Uninstall

From any directory:

```bash
SOP-GEO-001 --uninstall
```

If the installed launcher has been deleted, run `bash uninstall.sh` from a
retained copy of this exact release bundle. The uninstaller verifies every
remaining program file before deletion. It never deletes `~/Lab_Project`, R,
R packages or another SOP.
