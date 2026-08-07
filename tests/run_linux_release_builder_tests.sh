#!/usr/bin/env bash

# Linux/WSL maintainer-only deterministic release-builder authority: 3 cases.

set -uo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || exit 1
source "$script_dir/lib/authority_helpers.sh" || exit 1
cd "$repo_root" || exit 1

authority_print_environment linux-release-builder 3 \
  'current-source cases: NOT_RUN in this authority' \
  'frozen-RC platform cases: NOT_RUN; no artifact acceptance is inferred' \
  'repository identity: NOT_RUN; separate Git-aware authority' \
  'post-release remote identity: NOT_RUN'

if [[ $(uname -s 2>/dev/null) != 'Linux' ]]; then
  printf '%s\n' \
    'STATUS: UNSUPPORTED_BY_AUTHORITY' \
    'ERROR: deterministic release-builder authority is restricted to Linux/WSL.' >&2
  exit 2
fi
if ! command -v sha256sum >/dev/null 2>&1; then
  printf '%s\n' 'STATUS: UNKNOWN' 'ERROR: sha256sum is required.' >&2
  exit 127
fi
if ! tar --version 2>/dev/null | grep -Fq 'GNU tar'; then
  printf '%s\n' \
    'STATUS: UNSUPPORTED_BY_AUTHORITY' \
    'ERROR: deterministic release-builder authority requires GNU tar.' >&2
  exit 2
fi
authority_require_rscript || exit $?

bash tests/run_current_metadata_consistency_tests.sh --builder || exit $?
bash tests/run_current_installation_contract_tests.sh --builder || exit $?
printf '%s\n' 'STATUS: PASS' 'LINUX_RELEASE_BUILDER: 3/3'
