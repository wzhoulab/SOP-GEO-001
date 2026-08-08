#!/usr/bin/env bash

# Static denominator and authority-partition gate; this is not part of 250.

set -uo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || exit 1
cd "$repo_root" || exit 1

manifest='tests/fixtures/current_test_authority.tsv'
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

expanded_inventory() {
  awk -F '\t' '
    NR == 1 { next }
    {
      declared = $4 + 0
      expanded = 0
      parts_n = split($3, parts, ",")
      for (i = 1; i <= parts_n; i++) {
        if (parts[i] ~ /^[0-9]+-[0-9]+$/) {
          split(parts[i], bounds, "-")
          for (case_id = bounds[1]; case_id <= bounds[2]; case_id++) {
            print $1 "\t" $2 "\t" case_id
            expanded++
          }
        } else if (parts[i] ~ /^[0-9]+$/) {
          print $1 "\t" $2 "\t" parts[i]
          expanded++
        } else {
          exit 2
        }
      }
      if (expanded != declared) exit 3
    }
  ' "$manifest"
}

check_manifest_schema() {
  [[ $(sed -n '1p' "$manifest") == $'suite\tauthority\tcase_selector\tcase_count' ]]
}

check_authority_total() {
  local authority=$1 expected=$2
  [[ $(expanded_inventory | awk -F '\t' -v a="$authority" '$2 == a { n++ } END { print n + 0 }') -eq $expected ]]
}

check_no_duplicate_cases() {
  expanded_inventory | awk -F '\t' \
    '{ key=$1 ":" $3; if (seen[key]++) exit 1 }'
}

check_complete_inventory() {
  expanded_inventory | awk -F '\t' '
    { seen[$1 ":" $3] = 1; total++ }
    END {
      expected["metadata"] = 12
      expected["scientific"] = 25
      expected["engineering"] = 48
      expected["machine-record"] = 19
      expected["launcher"] = 37
      expected["installation"] = 109
      if (total != 250) exit 1
      for (suite in expected) {
        for (i = 1; i <= expected[suite]; i++) {
          if (!seen[suite ":" i]) exit 1
        }
      }
    }
  '
}

check_runner_bindings() {
  grep -Fq 'run_current_metadata_consistency_tests.sh --source' tests/run_current_source_acceptance_tests.sh &&
    grep -Fq 'run_current_installation_contract_tests.sh --source' tests/run_current_source_acceptance_tests.sh &&
    grep -Fq 'run_current_installation_contract_tests.sh' tests/run_frozen_rc_platform_acceptance_tests.sh &&
    grep -Fq -- '--rc "$archive" "$expected_sha"' tests/run_frozen_rc_platform_acceptance_tests.sh &&
    grep -Fq 'run_current_metadata_consistency_tests.sh --builder' tests/run_linux_release_builder_tests.sh &&
    grep -Fq 'run_current_installation_contract_tests.sh --builder' tests/run_linux_release_builder_tests.sh
}

check_remote_boundary() {
  grep -Fq 'POST_RELEASE_REMOTE_IDENTITY_STATUS: NOT_RUN' tests/run_all_offline_tests.sh
}

record_check 'authority manifest schema is fixed' check_manifest_schema
record_check 'current-source denominator is exactly 144' check_authority_total current-source 144
record_check 'frozen-RC denominator is exactly 103' check_authority_total frozen-rc-platform 103
record_check 'Linux release-builder denominator is exactly 3' check_authority_total linux-release-builder 3
record_check 'no case belongs to more than one authority' check_no_duplicate_cases
record_check 'all 250 local contract cases are present exactly once' check_complete_inventory
record_check 'runners bind the frozen authorities and remote boundary' check_runner_bindings
record_check 'post-release remote identity remains NOT_RUN' check_remote_boundary

printf '\nAuthority inventory self-check: %d/%d passed\n' \
  "$pass_count" "$((pass_count + fail_count))"
[[ $fail_count -eq 0 ]]
