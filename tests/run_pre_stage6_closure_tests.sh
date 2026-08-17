#!/usr/bin/env bash

set -euo pipefail
repo_root=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
Rscript --vanilla "$repo_root/tests/run_pre_stage6_closure_tests.R" "$repo_root"

preflight="$repo_root/packaging/dependency_preflight.sh"
manifest="$repo_root/dependency_manifest.tsv"
for requirement in \
  'SYSTEM_BUILD packaging.builder' \
  'SYSTEM_BUILD scripts.render_launcher' \
  'SYSTEM_INSTALL packaging.installer' \
  'SYSTEM_UNINSTALL packaging.uninstaller'; do
  read -r dependency_class consumer <<< "$requirement"
  bash "$preflight" --require "$manifest" "$dependency_class" "$consumer"
done

fixture_root=$(mktemp -d "${TMPDIR:-/tmp}/sop-geo-001-dependency-preflight.XXXXXX")
cleanup() { rm -rf -- "$fixture_root"; }
trap cleanup EXIT

expect_rejected() {
  if bash "$preflight" --require "$1" "$2" "$3" >/dev/null 2>&1; then
    printf 'ERROR: dependency preflight accepted negative fixture: %s\n' "$4" >&2
    exit 1
  fi
}

cp -- "$manifest" "$fixture_root/unknown-class.tsv"
sed -i '0,/R_BASE/s//UNSUPPORTED_CLASS/' "$fixture_root/unknown-class.tsv"
expect_rejected "$fixture_root/unknown-class.tsv" SYSTEM_BUILD packaging.builder unknown_class

cp -- "$manifest" "$fixture_root/duplicate-id.tsv"
sed -i '3s/^r\.biobase/r.base/' "$fixture_root/duplicate-id.tsv"
expect_rejected "$fixture_root/duplicate-id.tsv" SYSTEM_BUILD packaging.builder duplicate_id

cp -- "$manifest" "$fixture_root/unsafe-order.tsv"
sed -i '2s/^r\.base/z.base/' "$fixture_root/unsafe-order.tsv"
expect_rejected "$fixture_root/unsafe-order.tsv" SYSTEM_BUILD packaging.builder unsafe_order

cp -- "$manifest" "$fixture_root/missing-command.tsv"
sed -i 's/system\.build\.awk\tawk/system.build.awk\t__missing_sop_geo_command__/' \
  "$fixture_root/missing-command.tsv"
expect_rejected "$fixture_root/missing-command.tsv" SYSTEM_BUILD packaging.builder missing_command

printf 'canonical_preflight_positive=4/4\n'
printf 'canonical_preflight_negative=4/4\n'
printf 'PRE_STAGE6_CANONICAL_PREFLIGHT_PASS\n'
