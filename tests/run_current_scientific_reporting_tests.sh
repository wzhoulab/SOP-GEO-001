#!/usr/bin/env bash

# Current scientific/reporting contracts only; no historical identity replay.

set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel)
cd "$repo_root"
exec Rscript --vanilla tests/run_current_scientific_reporting_tests.R
