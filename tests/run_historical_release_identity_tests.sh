#!/usr/bin/env bash

# Non-default historical release identity gate; never runs production scripts.

set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || {
  printf 'ERROR: could not resolve the historical-test directory\n' >&2
  exit 1
}
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || {
  printf 'ERROR: could not resolve the repository root\n' >&2
  exit 1
}
git_root=$(git -C "$repo_root" rev-parse --show-toplevel 2>/dev/null) || {
  printf '%s\n' \
    'ERROR: historical identity verification requires the authoritative tagged Git repository.' >&2
  exit 1
}
if [[ $git_root != "$repo_root" ]]; then
  printf '%s\n' \
    'ERROR: historical identity verification requires the authoritative tagged Git repository.' >&2
  exit 1
fi
cd "$repo_root" || {
  printf 'ERROR: could not enter repository root: %s\n' "$repo_root" >&2
  exit 1
}
exec Rscript --vanilla tests/run_historical_release_identity_tests.R
