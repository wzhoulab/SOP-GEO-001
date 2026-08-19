#!/usr/bin/env bash

# Default current offline portfolio. Specialized candidate/platform checks
# remain explicit runners and are intentionally not part of this command.

set -uo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || {
  printf 'ERROR: could not resolve the offline-test directory\n' >&2
  exit 1
}
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || {
  printf 'ERROR: could not resolve the repository root\n' >&2
  exit 1
}
source "$script_dir/lib/authority_helpers.sh" || exit 1

cd "$repo_root" || {
  printf 'ERROR: could not enter repository root: %s\n' "$repo_root" >&2
  exit 1
}

if [[ $# -ne 0 ]]; then
  printf '%s\n' 'Usage: bash tests/run_all_offline_tests.sh' >&2
  printf '%s\n' 'Candidate validation is explicit: run_frozen_rc_platform_acceptance_tests.sh ARCHIVE EXPECTED_SHA256' >&2
  exit 2
fi

bash tests/run_authority_inventory_tests.sh || exit $?
bash tests/run_current_source_acceptance_tests.sh || exit $?
printf '%s\n' \
  'SPECIALIZED: candidate archive, platform qualification, real GEO, characterization and remote Release checks are not run.' \
  'POST_RELEASE_REMOTE_IDENTITY_STATUS: NOT_RUN' \
  'STATUS: PASS' \
  'CURRENT_OFFLINE_PORTFOLIO: PASS'
