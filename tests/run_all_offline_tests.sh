#!/usr/bin/env bash

# Current checkout non-network contract entry point.

set -uo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || {
  printf 'ERROR: could not resolve the offline-test directory\n' >&2
  exit 1
}
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || {
  printf 'ERROR: could not resolve the repository root\n' >&2
  exit 1
}

cd "$repo_root" || {
  printf 'ERROR: could not enter repository root: %s\n' "$repo_root" >&2
  exit 1
}

bash tests/run_current_metadata_consistency_tests.sh || exit $?
bash tests/run_current_scientific_reporting_tests.sh || exit $?
bash tests/run_current_engineering_contract_tests.sh || exit $?
bash tests/run_current_machine_record_tests.sh || exit $?
bash tests/run_current_launcher_contract_tests.sh || exit $?
bash tests/run_current_installation_contract_tests.sh || exit $?

printf '\nAll current SOP-GEO-001 offline contract suites passed.\n'
