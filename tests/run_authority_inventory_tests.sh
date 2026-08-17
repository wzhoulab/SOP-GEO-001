#!/usr/bin/env bash

# Static authority and direct-denominator gate; this is not a test-count KPI.

set -uo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || exit 1
cd "$repo_root" || exit 1

manifest='tests/fixtures/current_test_authority.tsv'
workflow='.github/workflows/v1-current-source-required.yml'
pass_count=0
fail_count=0
check_index=0

record_check() {
  local name=$1
  shift
  check_index=$((check_index + 1))
  if "$@"; then
    pass_count=$((pass_count + 1))
    printf 'ok %d - %s\n' "$check_index" "$name"
  else
    fail_count=$((fail_count + 1))
    printf 'not ok %d - %s\n' "$check_index" "$name"
  fi
}

check_manifest_schema() {
  [[ $(sed -n '1p' "$manifest") == $'suite\tauthority\tentry\trole\tcase_selector\tcase_count' ]]
}

check_current_portfolio() {
  awk -F '\t' '
    BEGIN {
      expected["metadata"] = "tests/run_current_metadata_consistency_tests.sh --source|primary-direct|1-12|12"
      expected["scientific"] = "tests/run_current_scientific_reporting_tests.sh|primary-direct|1-26|26"
      expected["engineering"] = "tests/run_current_engineering_contract_tests.sh|primary-direct|1-48|48"
      expected["machine-record"] = "tests/run_current_machine_record_tests.sh|primary-direct|1-19|19"
      expected["launcher"] = "tests/run_current_launcher_contract_tests.sh|primary-direct|1-37|37"
      expected["installation-source"] = "tests/run_current_installation_contract_tests.sh --source|primary-direct|1-4|4"
      expected["stage1-contract"] = "tests/run_stage1_contract_tests.sh|primary-direct|S1-SYN-01..13,S1-NEG-01..20|33"
      expected["stage4-information-view"] = "tests/run_stage4_information_view_contract_tests.sh|primary-direct|1-37|37"
    }
    NR == 1 { next }
    $2 == "current-source" { actual[$1] = $3 "|" $4 "|" $5 "|" $6; current++ }
    END {
      if (current != 8) exit 1
      for (suite in expected) if (!(suite in actual) || actual[suite] != expected[suite]) exit 1
      for (suite in actual) if (!(suite in expected)) exit 1
    }
  ' "$manifest"
}

check_direct_denominators() {
  awk -F '\t' '
    BEGIN {
      expected["metadata"] = 12; expected["scientific"] = 26
      expected["engineering"] = 48; expected["machine-record"] = 19
      expected["launcher"] = 37; expected["installation-source"] = 4
      expected["stage1-contract"] = 33; expected["stage4-information-view"] = 37
    }
    NR == 1 { next }
    $2 == "current-source" && (!(($1 in expected)) || ($6 + 0) != expected[$1]) { exit 1 }
    END { exit !(NR > 1) }
  ' "$manifest"
}

check_authority_total() {
  local authority=$1 expected=$2
  awk -F '\t' -v a="$authority" -v e="$expected" \
    'NR > 1 && $2 == a { n += $6 } END { exit !(n == e) }' "$manifest"
}

check_no_duplicate_rows() {
  awk -F '\t' 'NR > 1 { key=$1 ":" $2 ":" $3 ":" $5; if (seen[key]++) exit 1 }' "$manifest"
}

check_historical_excluded() {
  ! grep -Eiq 'stage2|v0\.8\.1|historical|run_historical' "$manifest"
}

check_runner_bindings() {
  local suite authority entry role selector count
  [[ $(grep -c '^run_direct_component ' tests/run_current_source_acceptance_tests.sh) -eq 8 ]] || return 1
  while IFS=$'\t' read -r suite authority entry role selector count; do
    [[ $suite == suite ]] && continue
    [[ $authority == current-source ]] || continue
    grep -Fq -- "$entry" tests/run_current_source_acceptance_tests.sh || return 1
  done < "$manifest"
  ! grep -Fq '214/214' tests/run_current_source_acceptance_tests.sh || return 1
  ! grep -Fq '250/250' tests/run_all_offline_tests.sh || return 1
  grep -Fq 'CURRENT_SOURCE_ORCHESTRATION: PASS' tests/run_current_source_acceptance_tests.sh || return 1
  grep -Fq 'COMPOSITION: current-source direct portfolio; frozen-RC authority; Linux release-builder authority' tests/run_all_offline_tests.sh || return 1
  ! grep -Eiq 'run_stage2|run_historical|v0\.8\.1' tests/run_current_source_acceptance_tests.sh || return 1
}

check_required_workflow_binding() {
  [[ -f $workflow && ! -L $workflow ]] || return 1
  grep -Fq 'v1-current-source-required' "$workflow" || return 1
  grep -Fq 'tests/run_authority_inventory_tests.sh' "$workflow" || return 1
  grep -Fq 'tests/run_current_source_acceptance_tests.sh' "$workflow" || return 1
  ! grep -Eiq 'real.?geo|run_frozen_rc|run_linux_release_builder|run_stage2' "$workflow"
}

check_remote_boundary() {
  grep -Fq 'POST_RELEASE_REMOTE_IDENTITY_STATUS: NOT_RUN' tests/run_all_offline_tests.sh
}

record_check 'authority manifest schema is fixed' check_manifest_schema
record_check 'current portfolio contains exactly the eight direct suites' check_current_portfolio
record_check 'each direct suite retains its own denominator' check_direct_denominators
record_check 'frozen-RC authority remains separate at 103 cases' check_authority_total frozen-rc-platform 103
record_check 'Linux release-builder authority remains separate at 3 cases' check_authority_total linux-release-builder 3
record_check 'no authority row is duplicated' check_no_duplicate_rows
record_check 'historical suites are excluded from current authority' check_historical_excluded
record_check 'A01/A02 preserve component authority and failure boundaries' check_runner_bindings
record_check 'required-check binds the existing inventory and A01 only' check_required_workflow_binding
record_check 'post-release remote identity remains NOT_RUN' check_remote_boundary

printf '\nAuthority inventory self-check: %d/%d passed\n' \
  "$pass_count" "$((pass_count + fail_count))"
[[ $fail_count -eq 0 ]]
