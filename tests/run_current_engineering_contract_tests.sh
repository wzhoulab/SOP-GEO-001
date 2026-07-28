#!/usr/bin/env bash

# Current CLI/acquisition/failure contracts only; all external I/O is injected.

set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel)
cd "$repo_root"
exec Rscript --vanilla tests/run_current_engineering_contract_tests.R
