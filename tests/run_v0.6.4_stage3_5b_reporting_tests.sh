#!/usr/bin/env bash

# Temporary Stage 3.5B checkpoint; retire or merge in Stage 4.
# No network, package installation or real-GEO execution.

set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel)
cd "$repo_root"
comparison=validation/v0.6.4_stage3_5b_scientific_function_comparison.tsv
test "$(tail -n +2 "$comparison" | wc -l)" -eq 18
awk -F '\t' 'NR > 1 && $2 != "IDENTICAL" { bad = 1; print } END { exit bad }' "$comparison"
exec Rscript --vanilla tests/run_v0.6.4_stage3_5b_reporting_tests.R
