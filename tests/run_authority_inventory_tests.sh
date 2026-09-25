#!/usr/bin/env bash

# Self-check for the six-domain current test authority portfolio.

set -uo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || exit 1
cd "$repo_root" || exit 1

manifest='tests/fixtures/current_test_authority.tsv'
pass_count=0
fail_count=0
check_index=0

record_check() {
  local name=$1
  shift
  check_index=$((check_index + 1))
  if "$@"; then
    pass_count=$((pass_count + 1))
    printf 'ok %d - %s\n' "$check_index" "$name"
  else
    fail_count=$((fail_count + 1))
    printf 'not ok %d - %s\n' "$check_index" "$name"
  fi
}

check_schema() {
  [[ -f $manifest ]] || return 1
  [[ $(sed -n '1p' "$manifest") == $'responsibility_domain\trunner\texecution_context\tdefault_portfolio\ttrigger' ]] || return 1
  awk -F '\t' 'NR > 1 && NF != 5 { bad=1 } END { exit bad }' "$manifest"
}

check_domains_and_bindings() {
  awk -F '\t' '
    BEGIN {
      expected["scientific-contract"] = 1
      expected["workflow-terminal-state"] = 1
      expected["output-machine-record"] = 1
      expected["cli-doctor"] = 1
      expected["release-bundle-installation"] = 1
      expected["validation-records-consistency"] = 1
    }
    NR == 1 { next }
    {
      if (!($1 in expected) || seen_domain[$1]++ || seen_runner[$2]++ || $2 == "" || $3 != "current-offline" || $4 !~ /^(TRUE|FALSE)$/ || $5 == "") bad=1
      actual[$1]=1
    }
    END {
      for (d in expected) if (!(d in actual)) bad=1
      exit bad
    }
  ' "$manifest"
}

check_runner_paths() {
  local bad=0 runner
  while IFS=$'\t' read -r runner; do
    [[ -f $runner && -x $runner ]] || bad=1
  done < <(awk -F '\t' 'NR > 1 { print $2 }' "$manifest")
  return "$bad"
}

record_check 'portfolio schema is valid' check_schema
record_check 'six responsibility domains are unique and complete' check_domains_and_bindings
record_check 'authority runner paths exist and are executable' check_runner_paths

printf '\nAuthority inventory self-check: %d/%d passed\n' "$pass_count" "$((pass_count + fail_count))"
[[ $fail_count -eq 0 ]]
