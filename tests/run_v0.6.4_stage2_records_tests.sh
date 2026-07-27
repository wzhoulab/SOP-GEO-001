#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
Rscript --vanilla tests/run_v0.6.4_stage2_records_tests.R
