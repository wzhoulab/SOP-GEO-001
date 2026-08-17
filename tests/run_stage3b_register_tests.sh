#!/usr/bin/env bash
set -euo pipefail

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
exec Rscript --vanilla "$repo_root/tests/run_stage3b_register_tests.R" --root "$repo_root" "$@"
