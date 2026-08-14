#!/usr/bin/env bash

# WSL current-source acceptance: 214 logical cases.

set -uo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || exit 1
source "$script_dir/lib/authority_helpers.sh" || exit 1
cd "$repo_root" || exit 1

authority_print_environment current-source 214 \
  'frozen-RC platform cases: NOT_RUN; require a separately frozen archive and canonical SHA-256' \
  'Linux/WSL release-builder cases: UNSUPPORTED_BY_AUTHORITY outside that authority' \
  'repository identity: NOT_RUN; separate Git-aware authority' \
  'post-release remote identity: NOT_RUN'
authority_require_rscript || exit $?

bash tests/run_current_metadata_consistency_tests.sh --source || exit $?
bash tests/run_current_scientific_reporting_tests.sh || exit $?
bash tests/run_current_engineering_contract_tests.sh || exit $?
bash tests/run_current_machine_record_tests.sh || exit $?
bash tests/run_current_launcher_contract_tests.sh || exit $?
bash tests/run_current_installation_contract_tests.sh --source || exit $?
bash tests/run_stage1_contract_tests.sh || exit $?
bash tests/run_stage4_information_view_contract_tests.sh || exit $?

printf '%s\n' 'STATUS: PASS' 'CURRENT_SOURCE_ACCEPTANCE: 214/214'
