#!/usr/bin/env bash
set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel)
cd "$repo_root"
comparison=validation/v0.6.4_stage3_5a_scientific_function_comparison.tsv
awk -F '\t' 'NR > 1 && $2 != "IDENTICAL" { bad = 1; print } END { exit bad }' "$comparison"
exec Rscript --vanilla tests/run_v0.6.4_stage3_5a_control_tests.R
