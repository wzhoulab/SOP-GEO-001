#!/usr/bin/env bash

# Cross-platform validation of one prebuilt, SHA-bound frozen candidate archive.

set -uo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || exit 1
source "$script_dir/lib/authority_helpers.sh" || exit 1
cd "$repo_root" || exit 1

if [[ $# -ne 2 ]]; then
  printf 'Usage: bash tests/run_frozen_rc_platform_acceptance_tests.sh ARCHIVE EXPECTED_SHA256\n' >&2
  exit 2
fi
archive=$1
expected_sha=$2
case $archive in
  /*) ;;
  *) printf 'ERROR: ARCHIVE must be an absolute path.\n' >&2; exit 2 ;;
esac
[[ $expected_sha =~ ^[0-9a-f]{64}$ ]] || {
  printf 'ERROR: EXPECTED_SHA256 must be canonical lowercase hex.\n' >&2
  exit 2
}
observed_sha=$(authority_sha256_file "$archive") || {
  printf 'STATUS: UNKNOWN\nERROR: could not hash frozen archive.\n' >&2
  exit 1
}

authority_print_environment frozen-rc-platform explicit-archive-and-sha \
  'current-source cases: NOT_RUN in this authority' \
  'Linux/WSL release-builder cases: NOT_RUN; archive must already exist' \
  'repository identity: NOT_RUN; separate Git-aware authority' \
  'post-release remote identity: NOT_RUN'
printf '%s\n' \
  "RC_FILENAME: ${archive##*/}" \
  "RC_EXPECTED_SHA256: $expected_sha" \
  "RC_OBSERVED_SHA256: $observed_sha"
[[ $observed_sha == "$expected_sha" ]] || {
  printf 'STATUS: FAIL\nERROR: frozen archive SHA-256 mismatch.\n' >&2
  exit 1
}
authority_require_rscript || exit $?

bash tests/run_frozen_rc_archive_contract_tests.sh "$archive" "$expected_sha" || exit $?
printf '%s\n' 'STATUS: PASS' 'FROZEN_RC_PLATFORM_ACCEPTANCE: PASS'
