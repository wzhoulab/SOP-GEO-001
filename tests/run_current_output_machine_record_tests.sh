#!/usr/bin/env bash
set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$repo_root"
bash tests/run_current_machine_record_tests.sh
exec Rscript --vanilla tests/run_current_layout_contract_tests.R
