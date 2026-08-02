#!/usr/bin/env bash

# Current scientific/reporting contracts only; no historical identity replay.

set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || {
  printf 'ERROR: could not resolve the scientific-test directory\n' >&2
  exit 1
}
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || {
  printf 'ERROR: could not resolve the repository root\n' >&2
  exit 1
}
cd "$repo_root" || {
  printf 'ERROR: could not enter repository root: %s\n' "$repo_root" >&2
  exit 1
}
exec Rscript --vanilla tests/run_current_scientific_reporting_tests.R
