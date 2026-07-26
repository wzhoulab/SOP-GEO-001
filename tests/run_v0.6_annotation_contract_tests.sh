#!/usr/bin/env bash

# v0.6 annotation contract baseline, also invoked by run_all_offline_tests.sh.

set -euo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel)

cd "$repo_root"
bash tests/run_v0.6.3_soft_inventory_tests.sh
exec Rscript --vanilla tests/run_v0.6_annotation_contract_tests.R
