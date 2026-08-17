#!/usr/bin/env bash

# Canonical dependency-manifest validator and system-tool preflight.
# This file intentionally has no product-specific command list: the TSV is the
# only authority for the selected management consumer.

set -uo pipefail
export LC_ALL=C

dependency_preflight_error() {
  printf 'ERROR: %s\n' "$*" >&2
  return 1
}

dependency_preflight_fail() {
  dependency_preflight_error "$*"
  return 1
}

dependency_preflight_has_consumer() {
  local consumers=$1 wanted=$2 consumer
  local -a values
  IFS=';' read -r -a values <<< "$consumers"
  for consumer in "${values[@]}"; do
    [[ $consumer == "$wanted" ]] && return 0
  done
  return 1
}

dependency_preflight_require_command() {
  local name=$1 consumer=$2 candidate
  local -a alternatives
  IFS='|' read -r -a alternatives <<< "$name"
  for candidate in "${alternatives[@]}"; do
    if command -v "$candidate" >/dev/null 2>&1; then
      return 0
    fi
  done
  if [[ $name == 'sha256sum|shasum' ]]; then
    printf 'ERROR: neither sha256sum nor shasum was found on PATH.\n' >&2
  elif [[ $candidate == 'Rscript' ]]; then
    printf 'ERROR: Rscript was not found on PATH.\n' >&2
  else
    case $consumer in
      packaging.builder) printf 'ERROR: required build command was not found on PATH: %s\n' "$name" >&2 ;;
      packaging.installer) printf 'ERROR: required install command was not found on PATH: %s\n' "$name" >&2 ;;
      packaging.uninstaller) printf 'ERROR: required uninstall command was not found on PATH: %s\n' "$name" >&2 ;;
      scripts.render_launcher) printf 'ERROR: required launcher-build command was not found on PATH: %s\n' "$name" >&2 ;;
      *) printf 'ERROR: required system dependency was not found on PATH: %s\n' "$name" >&2 ;;
    esac
  fi
  return 1
}

dependency_preflight_require() {
  local manifest=$1 expected_class=$2 expected_consumer=$3
  local header line previous='' field_count=0 matched=0
  local dependency_id name ecosystem dependency_class consumer_ids consumer_condition
  local version_policy missing_behavior installer_responsibility doctor_responsibility
  local platform_scope justification
  local -a fields

  [[ -f $manifest && ! -L $manifest && -r $manifest ]] ||
    dependency_preflight_fail "dependency manifest is missing or unsafe: $manifest" || return 1
  IFS= read -r header < "$manifest" ||
    dependency_preflight_fail 'dependency manifest is empty.' || return 1
  [[ $header == $'dependency_id\tname\tecosystem\tdependency_class\tconsumer_ids\tconsumer_condition\tversion_policy\tmissing_behavior\tinstaller_responsibility\tdoctor_responsibility\tplatform_scope\tjustification' ]] ||
    dependency_preflight_fail 'dependency manifest header is invalid.' || return 1

  while IFS= read -r line || [[ -n $line ]]; do
    [[ -n $line ]] || continue
    field_count=0
    IFS=$'\t' read -r -a fields <<< "$line"
    field_count=${#fields[@]}
    [[ $field_count -eq 12 ]] ||
      dependency_preflight_fail 'dependency manifest contains a malformed row.' || return 1
    dependency_id=${fields[0]}
    name=${fields[1]}
    ecosystem=${fields[2]}
    dependency_class=${fields[3]}
    consumer_ids=${fields[4]}
    consumer_condition=${fields[5]}
    version_policy=${fields[6]}
    missing_behavior=${fields[7]}
    installer_responsibility=${fields[8]}
    doctor_responsibility=${fields[9]}
    platform_scope=${fields[10]}
    justification=${fields[11]}
    [[ $dependency_id =~ ^[A-Za-z0-9._-]+$ && -n $name && -n $ecosystem &&
       -n $dependency_class && -n $consumer_ids && -n $consumer_condition &&
       -n $version_policy && -n $missing_behavior && -n $installer_responsibility &&
       -n $doctor_responsibility && -n $platform_scope && -n $justification ]] ||
      dependency_preflight_fail "dependency manifest contains an unsafe or empty row: $dependency_id" || return 1
    if [[ -n $previous ]] && {
      [[ $dependency_id < "$previous" ]] || [[ $dependency_id == "$previous" ]]
    }; then
      dependency_preflight_fail 'dependency manifest rows are not strictly canonical.' || return 1
    fi
    previous=$dependency_id
    case $dependency_class in
      R_BASE|R_RECOMMENDED|R_REQUIRED_RUNTIME|R_BOOTSTRAP|R_OPTIONAL_ROUTE|SYSTEM_RUNTIME|SYSTEM_INSTALL|SYSTEM_UNINSTALL|SYSTEM_BUILD|TEST_ONLY|DOCUMENTATION_MAINTENANCE_ONLY) ;;
      *) dependency_preflight_fail "unknown dependency class: $dependency_class" || return 1 ;;
    esac
    case $ecosystem in
      R/base|R/CRAN|R/Bioconductor)
        [[ $dependency_class != SYSTEM_RUNTIME && $dependency_class != SYSTEM_INSTALL &&
           $dependency_class != SYSTEM_UNINSTALL && $dependency_class != SYSTEM_BUILD ]] ||
          dependency_preflight_fail "R dependency has a system class: $dependency_id" || return 1
        ;;
      system)
        [[ $dependency_class == SYSTEM_RUNTIME || $dependency_class == SYSTEM_INSTALL ||
           $dependency_class == SYSTEM_UNINSTALL || $dependency_class == SYSTEM_BUILD ]] ||
          dependency_preflight_fail "system dependency has a non-system class: $dependency_id" || return 1
        ;;
      *) dependency_preflight_fail "unknown dependency ecosystem: $dependency_id" || return 1 ;;
    esac
    if [[ $dependency_class == "$expected_class" ]] &&
       dependency_preflight_has_consumer "$consumer_ids" "$expected_consumer"; then
      matched=$((matched + 1))
      dependency_preflight_require_command "$name" "$expected_consumer" || return 1
    fi
  done < <(tail -n +2 "$manifest")

  [[ $matched -gt 0 ]] ||
    dependency_preflight_fail "dependency manifest has no $expected_class row for $expected_consumer" || return 1
  return 0
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  [[ $# -eq 4 && $1 == --require ]] || {
    printf 'Usage: bash dependency_preflight.sh --require MANIFEST CLASS CONSUMER\n' >&2
    exit 2
  }
  dependency_preflight_require "$2" "$3" "$4" || exit $?
fi
