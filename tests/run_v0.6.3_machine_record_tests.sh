#!/usr/bin/env bash

# Synthetic, non-network schema-v1 machine-record tests.

set -euo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel)

cd "$repo_root"
exec Rscript --vanilla tests/run_v0.6.3_machine_record_tests.R
