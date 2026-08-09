#!/usr/bin/env bash

set -uo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || exit 1

if [[ $# -lt 2 ]]; then
  printf 'Usage: bash tests/run_stage2_1_real_geo_comparators.sh BASELINE_ROOT CANDIDATE_BATCH_ROOT [ACCESSION=BASELINE_PROJECT ...]\n' >&2
  exit 2
fi

cd "$repo_root" || exit 1
exec Rscript --vanilla tests/run_stage2_1_real_geo_comparators.R "$@"
