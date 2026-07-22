#!/usr/bin/env bash

# Phase 0C offline RNA-seq coverage checks. No production dataset is run.

set -uo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || {
  printf 'ERROR: could not resolve the Phase 0C test directory\n' >&2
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

exec Rscript --vanilla tests/run_phase0c_rnaseq_coverage_tests.R
