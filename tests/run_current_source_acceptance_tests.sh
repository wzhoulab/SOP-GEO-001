#!/usr/bin/env bash

# The single current-source orchestrator. Portfolio membership is read from
# current_test_authority.tsv; no suite or case denominator is an authority.

set -uo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || exit 1
source "$script_dir/lib/current_impact_selector.sh" || exit 1
source "$script_dir/lib/authority_helpers.sh" || exit 1
cd "$repo_root" || exit 1

authority_file='tests/fixtures/current_test_authority.tsv'
declare -a requested_domains=()
declare -a changed_paths=()
run_all=1

usage() {
  printf '%s\n' \
    'Usage: bash tests/run_current_source_acceptance_tests.sh [--responsibility DOMAIN[,DOMAIN...]] [--changed-path PATH ...] [--changed-paths FILE]' \
    'Without selectors, all default portfolio responsibility domains run.'
}

while [[ $# -gt 0 ]]; do
  case $1 in
    --responsibility)
      [[ $# -ge 2 ]] || { usage >&2; exit 2; }
      IFS=, read -r -a values <<< "$2"
      requested_domains+=("${values[@]}")
      run_all=0
      shift 2
      ;;
    --changed-path)
      [[ $# -ge 2 ]] || { usage >&2; exit 2; }
      changed_paths+=("$2")
      run_all=0
      shift 2
      ;;
    --changed-paths)
      [[ $# -ge 2 && -f $2 ]] || { usage >&2; exit 2; }
      while IFS= read -r path || [[ -n $path ]]; do
        [[ -n $path ]] && changed_paths+=("$path")
      done < "$2"
      run_all=0
      shift 2
      ;;
    --list)
      awk -F '\t' 'NR > 1 { print $1 }' "$authority_file"
      exit 0
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      usage >&2
      exit 2
      ;;
  esac
done

declare -a selected_domains=()
declare -a selected_runners=()
declare -A seen_domains=() seen_runners=()
add_domain() {
  local domain=$1 runner
  [[ -n ${seen_domains[$domain]+yes} ]] && return 0
  runner=$(awk -F '\t' -v domain="$domain" '$1 == domain { print $2; exit }' "$authority_file")
  [[ -n $runner ]] || { printf 'ERROR: unknown responsibility domain: %s\n' "$domain" >&2; return 1; }
  seen_domains[$domain]=1
  selected_domains+=("$domain")
  if [[ -z ${seen_runners[$runner]+yes} ]]; then
    seen_runners[$runner]=1
    selected_runners+=("$runner")
  fi
}

if (( run_all )); then
  while IFS=$'\t' read -r domain runner context default_ci trigger; do
    [[ $domain == responsibility_domain ]] && continue
    [[ $default_ci == TRUE ]] && add_domain "$domain" || exit 1
  done < "$authority_file"
else
  if [[ ${#requested_domains[@]} -gt 0 ]]; then
    for domain in "${requested_domains[@]}"; do add_domain "$domain" || exit 1; done
  fi
  if [[ ${#changed_paths[@]} -gt 0 ]]; then
    current_impact_select "${changed_paths[@]}"
    printf 'SELECTED_IMPACTS: %s\n' "${CURRENT_IMPACT_LABELS:-none}"
    IFS=, read -r -a impact_domains <<< "${CURRENT_SELECTED_DOMAINS:-}"
    for domain in "${impact_domains[@]}"; do
      [[ -z $domain || $domain == authority-self ]] && continue
      add_domain "$domain" || exit 1
    done
    if [[ ${CURRENT_IMPACT_LABELS:-} == *candidate-or-formal-special* ]]; then
      printf '%s\n' 'SPECIAL_SCOPE_REQUIRED: candidate/formal validation is explicit and not part of the current offline portfolio.'
    fi
  fi
fi

authority_require_rscript || exit $?
if [[ ${CURRENT_SELECTED_DOMAINS:-} == *authority-self* ]]; then
  printf '%s\n' 'CURRENT_RUNNER_START: tests/run_authority_inventory_tests.sh'
  bash tests/run_authority_inventory_tests.sh || exit $?
  printf '%s\n' 'CURRENT_RUNNER_RESULT: tests/run_authority_inventory_tests.sh PASS'
fi
if [[ ${CURRENT_IMPACT_LABELS:-} == *documentation* ]]; then
  printf '%s\n' 'CURRENT_RUNNER_START: tests/run_documentation_contract_tests.sh'
  bash tests/run_documentation_contract_tests.sh || exit $?
  printf '%s\n' 'CURRENT_RUNNER_RESULT: tests/run_documentation_contract_tests.sh PASS'
fi
printf 'CURRENT_TEST_PORTFOLIO: %s responsibility domains\n' "${#selected_domains[@]}"
printf 'SELECTED_DOMAINS: %s\n' "$(IFS=,; printf '%s' "${selected_domains[*]}")"

for runner in "${selected_runners[@]}"; do
  printf 'CURRENT_RUNNER_START: %s\n' "$runner"
  bash "$runner" || {
    status=$?
    printf 'CURRENT_RUNNER_RESULT: %s FAIL\n' "$runner" >&2
    exit "$status"
  }
  printf 'CURRENT_RUNNER_RESULT: %s PASS\n' "$runner"
done

printf '%s\n' 'STATUS: PASS' 'CURRENT_SOURCE_ORCHESTRATION: PASS'
