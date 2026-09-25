#!/usr/bin/env bash
set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$repo_root"

python3 tests/lib/validation_records_check.py "$repo_root"

# Negative control: a tampered record set must be rejected.
tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/sop-geo-001-validation-records.XXXXXX")
trap 'rm -rf -- "$tmp_root"' EXIT HUP INT TERM
cp -a validation "$tmp_root/validation"
printf 'tampered\n' >> "$tmp_root/validation/records/evidence.tsv"
if python3 tests/lib/validation_records_check.py "$tmp_root" >/dev/null 2>&1; then
  printf 'ERROR: tampered validation records were accepted.\n' >&2
  exit 1
fi

printf '%s\n' \
  'Validation-records consistency: migrated records, recorded snapshot binding and negative control PASS'
