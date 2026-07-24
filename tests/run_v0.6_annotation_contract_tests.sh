#!/usr/bin/env bash

# Independent v0.6 annotation contract baseline.
# This wrapper is intentionally not part of run_all_offline_tests.sh.

set -euo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel)

cd "$repo_root"
exec Rscript --vanilla tests/run_v0.6_annotation_contract_tests.R
