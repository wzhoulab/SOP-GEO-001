#!/usr/bin/env bash

# Current-source direct portfolio orchestrator.

set -uo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || exit 1
source "$script_dir/lib/authority_helpers.sh" || exit 1
cd "$repo_root" || exit 1

authority_print_environment current-source \
  '8 direct suites; each suite reports its own formal denominator' \
  'frozen-RC platform cases: NOT_RUN; require a separately frozen archive and canonical SHA-256' \
  'Linux/WSL release-builder cases: UNSUPPORTED_BY_AUTHORITY outside that authority' \
  'repository identity: NOT_RUN; separate Git-aware authority' \
  'post-release remote identity: NOT_RUN'
authority_require_rscript || exit $?

run_direct_component() {
  local suite=$1
  local denominator=$2
  shift 2
  printf 'DIRECT_COMPONENT_START: %s denominator=%s\n' "$suite" "$denominator"
  "$@"
  local status=$?
  if [[ $status -ne 0 ]]; then
    printf 'DIRECT_COMPONENT_RESULT: %s FAIL exit=%s\n' "$suite" "$status" >&2
    return "$status"
  fi
  printf 'DIRECT_COMPONENT_RESULT: %s PASS denominator=%s\n' "$suite" "$denominator"
}

run_direct_component metadata 12 \
  bash tests/run_current_metadata_consistency_tests.sh --source || exit $?
run_direct_component scientific 26 \
  bash tests/run_current_scientific_reporting_tests.sh || exit $?
run_direct_component engineering 48 \
  bash tests/run_current_engineering_contract_tests.sh || exit $?
run_direct_component machine-record 19 \
  bash tests/run_current_machine_record_tests.sh || exit $?
run_direct_component launcher 37 \
  bash tests/run_current_launcher_contract_tests.sh || exit $?
run_direct_component installation-source 4 \
  bash tests/run_current_installation_contract_tests.sh --source || exit $?
run_direct_component stage1-contract 33 \
  bash tests/run_stage1_contract_tests.sh || exit $?
run_direct_component stage4-information-view 37 \
  bash tests/run_stage4_information_view_contract_tests.sh || exit $?

printf '%s\n' 'STATUS: PASS' 'CURRENT_SOURCE_ORCHESTRATION: PASS'
