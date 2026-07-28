#!/usr/bin/env bash

# Non-default historical release identity gate; never runs production scripts.

set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel)
cd "$repo_root"
exec Rscript --vanilla tests/run_historical_release_identity_tests.R
