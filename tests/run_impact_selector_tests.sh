#!/usr/bin/env bash
set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$repo_root"
source tests/lib/current_impact_selector.sh

assert_contains() {
  local value=$1 wanted=$2
  [[ ",${value}," == *",${wanted},"* ]] || { printf 'selector missing %s in %s\n' "$wanted" "$value" >&2; exit 1; }
}
assert_not_contains() {
  local value=$1 unwanted=$2
  [[ ",${value}," != *",${unwanted},"* ]] || { printf 'selector unexpectedly included %s in %s\n' "$unwanted" "$value" >&2; exit 1; }
}

check_fixture() {
  local fixture=$1 expected_impact=$2 expected_domain=$3
  mapfile -t paths < "tests/fixtures/impact_selector/${fixture}.paths"
  current_impact_select "${paths[@]}"
  assert_contains "$CURRENT_IMPACT_LABELS" "$expected_impact"
  assert_contains "$CURRENT_SELECTED_DOMAINS" "$expected_domain"
}

mapfile -t paths < tests/fixtures/impact_selector/README-only.paths
current_impact_select "${paths[@]}"
assert_contains "$CURRENT_IMPACT_LABELS" documentation
[[ -z ${CURRENT_SELECTED_DOMAINS:-} ]]
assert_not_contains "$CURRENT_SELECTED_DOMAINS" scientific-contract
check_fixture tests tests authority-self
check_fixture installer installer-launcher cli-doctor
check_fixture package package-dependency scientific-contract
check_fixture science science scientific-contract
check_fixture output output-schema output-machine-record
check_fixture validation validation-records validation-records-consistency
mapfile -t paths < tests/fixtures/impact_selector/mixed.paths
current_impact_select "${paths[@]}"
assert_contains "$CURRENT_IMPACT_LABELS" documentation
assert_contains "$CURRENT_IMPACT_LABELS" science
assert_contains "$CURRENT_IMPACT_LABELS" validation-records
assert_contains "$CURRENT_SELECTED_DOMAINS" scientific-contract
assert_contains "$CURRENT_SELECTED_DOMAINS" validation-records-consistency

current_impact_select validation/v1.4.0_formal_release_identity.md
assert_contains "$CURRENT_IMPACT_LABELS" validation-records
assert_contains "$CURRENT_SELECTED_DOMAINS" validation-records-consistency

current_impact_select unknown/current_identity.lock
for domain in scientific-contract workflow-terminal-state output-machine-record \
  cli-doctor release-bundle-installation validation-records-consistency; do
  assert_contains "$CURRENT_SELECTED_DOMAINS" "$domain"
done

printf '%s\n' 'IMPACT_SELECTOR_TESTS_PASS'
