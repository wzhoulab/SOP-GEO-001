#!/usr/bin/env bash

# Unified non-network entry point for historical release and current development checks.

set -uo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || {
  printf 'ERROR: could not resolve the offline-test directory\n' >&2
  exit 1
}
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel 2>/dev/null) || {
  printf 'ERROR: could not resolve the repository root\n' >&2
  exit 1
}

cd "$repo_root" || {
  printf 'ERROR: could not enter repository root: %s\n' "$repo_root" >&2
  exit 1
}

bash tests/run_offline_tests.sh || exit $?
bash tests/run_phase1b_cli_tests.sh || exit $?
bash tests/run_phase0c_rnaseq_coverage_tests.sh || exit $?
bash tests/run_v0.6.4_stage1_tests.sh || exit $?
bash tests/run_v0.6.4_stage2_records_tests.sh || exit $?
bash tests/run_v0.6.4_stage3_network_soft_tests.sh || exit $?
bash tests/run_v0.6.4_stage3_5a_control_tests.sh || exit $?
bash tests/run_v0.6.4_stage3_5b_reporting_tests.sh || exit $?
bash tests/run_v0.6_annotation_contract_tests.sh || exit $?
bash tests/run_v0.6.3_machine_record_tests.sh || exit $?

printf '\nAll SOP-GEO-001 offline test phases passed.\n'
