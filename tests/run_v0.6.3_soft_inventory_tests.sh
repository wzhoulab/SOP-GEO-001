#!/usr/bin/env bash

set -euo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel)

cd "$repo_root"
exec Rscript --vanilla tests/run_v0.6.3_soft_inventory_tests.R
