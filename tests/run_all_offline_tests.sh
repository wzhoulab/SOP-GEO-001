#!/usr/bin/env bash

# Linux/WSL composition orchestrator for separate authorities.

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

if [[ $# -ne 2 ]]; then
  printf 'Usage: bash tests/run_all_offline_tests.sh ARCHIVE EXPECTED_SHA256\n' >&2
  exit 2
fi

observed_sha=$(authority_sha256_file "$1") || {
  printf 'STATUS: UNKNOWN\nERROR: could not hash frozen archive.\n' >&2
  exit 1
}
authority_print_environment linux-full-local-inventory \
  'current-source direct portfolio + frozen-RC authority + Linux release-builder authority' \
  'repository identity: NOT_RUN; separate Git-aware authority' \
  'post-release remote identity: NOT_RUN'
printf '%s\n' \
  'COMPOSITION: current-source direct portfolio; frozen-RC authority; Linux release-builder authority' \
  'POST_RELEASE_REMOTE_IDENTITY_STATUS: NOT_RUN' \
  "RC_FILENAME: ${1##*/}" \
  "RC_EXPECTED_SHA256: $2" \
  "RC_OBSERVED_SHA256: $observed_sha"

bash tests/run_authority_inventory_tests.sh || exit $?
bash tests/run_current_source_acceptance_tests.sh || exit $?
bash tests/run_frozen_rc_platform_acceptance_tests.sh "$1" "$2" || exit $?
bash tests/run_linux_release_builder_tests.sh || exit $?

printf '%s\n' 'STATUS: PASS' 'LINUX_FULL_LOCAL_INVENTORY: PASS'
