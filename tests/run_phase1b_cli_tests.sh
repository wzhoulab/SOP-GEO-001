#!/usr/bin/env bash

# Phase 1B offline CLI and structural checks. No valid production run is made.

set -uo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || {
  printf 'ERROR: could not resolve the Phase 1B test directory\n' >&2
  exit 1
}
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel 2>/dev/null) || {
  printf 'ERROR: could not resolve the repository root\n' >&2
  exit 1
}

cd "$repo_root" || {
  printf 'ERROR: could not enter repository root: %s\n' "$repo_root" >&2
  exit 1
}

exec Rscript --vanilla tests/run_phase1b_cli_tests.R
