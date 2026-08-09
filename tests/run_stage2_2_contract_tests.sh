#!/usr/bin/env bash

# Frozen Stage 2.2 contract-substrate conformance: exactly 27 cases.

set -uo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || exit 1
cd "$repo_root" || exit 1

if [[ ! -x "$(command -v Rscript)" ]]; then
  printf 'ERROR: Rscript is required for Stage 2.2 contract tests.\n' >&2
  exit 1
fi

Rscript --vanilla tests/run_stage2_2_contract_tests.R "$@"
