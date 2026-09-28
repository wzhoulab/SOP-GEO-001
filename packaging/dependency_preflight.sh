#!/usr/bin/env bash

# Canonical dependency validator and system-tool preflight.
# Two declarations are consumed here:
#   * config/product_dependencies.tsv  — required host runtimes/commands
#   * config/dependency_manifest.tsv   — action-specific R packages and tools
# This file intentionally has no product-specific command list: the declaration
# files are the only authority for their respective requirements.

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
      scripts.render_launcher) printf 'ERROR: required launcher-build command was not found on PATH: %s\n' "$name" >&2 ;;
      *) printf 'ERROR: required system dependency was not found on PATH: %s\n' "$name" >&2 ;;
    esac
  fi
  return 1
}

# Explicit floor probe for the declared host runtimes. This is not a general
# version comparator: only commands with a declared numeric floor are handled,
# and the Python floor is also enforced by the lifecycle component itself.
dependency_preflight_floor_ok() {
  local command=$1 minimum=$2 observed=''
  [[ -n $minimum ]] || return 0
  case $command in
    bash) observed="${BASH_VERSINFO[0]}.${BASH_VERSINFO[1]}" ;;
    python3)
      observed=$(python3 -c 'import sys; print("%d.%d" % sys.version_info[:2])' 2>/dev/null) || observed=''
      ;;
    *)
      dependency_preflight_fail "no functional version probe is implemented for declared floor: $command" || return 1
      return 0
      ;;
  esac
  [[ -n $observed ]] || {
    dependency_preflight_fail "could not determine $command version for its declared floor $minimum" || return 1
  }
  awk -v a="$observed" -v b="$minimum" 'BEGIN {
    split(a, x, "."); split(b, y, ".");
    for (i = 1; i <= 3; i++) { x[i] += 0; y[i] += 0 }
    for (i = 1; i <= 3; i++) { if (x[i] > y[i]) exit 0; if (x[i] < y[i]) exit 1 }
    exit 0
  }' || dependency_preflight_fail "declared floor not met: $command $observed < $minimum" || return 1
  return 0
}

# Validate the four-column host runtime checklist and check the requested
# components, or every declared component when none is named.
dependency_preflight_hosts() {
  local hosts=$1
  shift
  local -a requested=("$@")
  local header line field_count=0 previous='' component command minimum notes
  local matched_components=' '
  local -a fields
  [[ -f $hosts && ! -L $hosts && -r $hosts ]] ||
    dependency_preflight_fail "host dependency checklist is missing or unsafe: $hosts" || return 1
  IFS= read -r header < "$hosts" ||
    dependency_preflight_fail 'host dependency checklist is empty.' || return 1
  [[ $header == $'component\tcommand\tmin_version\tnotes' ]] ||
    dependency_preflight_fail 'host dependency checklist header is invalid.' || return 1
  while IFS= read -r line || [[ -n $line ]]; do
    [[ -n $line ]] || continue
    field_count=0
    # A tab-only IFS would collapse consecutive tabs; convert to a
    # non-whitespace separator so an empty min_version stays one field.
    IFS=$'\x1f' read -r -a fields <<< "${line//$'\t'/$'\x1f'}"
    field_count=${#fields[@]}
    [[ $field_count -eq 4 ]] ||
      dependency_preflight_fail 'host dependency checklist contains a malformed row.' || return 1
    component=${fields[0]}
    command=${fields[1]}
    minimum=${fields[2]}
    notes=${fields[3]}
    [[ -n $component && -n $command ]] ||
      dependency_preflight_fail 'host dependency checklist requires nonempty component and command.' || return 1
    [[ $command =~ ^[A-Za-z0-9._+-]+$ ]] ||
      dependency_preflight_fail "host dependency command must be one executable name: $command" || return 1
    if [[ -n $minimum && ! $minimum =~ ^[0-9]+(\.[0-9]+)*$ ]]; then
      dependency_preflight_fail "host dependency minimum version is malformed: $component" || return 1
    fi
    [[ $component != *' '* && -n $notes ]] ||
      dependency_preflight_fail "host dependency row is invalid: $component" || return 1
    if [[ -n $previous && ( $component < "$previous" || $component == "$previous" ) ]]; then
      dependency_preflight_fail 'host dependency rows are not strictly canonical.' || return 1
    fi
    previous=$component
    if [[ ${#requested[@]} -gt 0 ]]; then
      local selected=0 wanted
      for wanted in "${requested[@]}"; do
        [[ $wanted == "$component" ]] && selected=1
      done
      [[ $selected -eq 1 ]] || continue
      matched_components="$matched_components$component "
    fi
    dependency_preflight_require_command "$command" 'product.host' || return 1
    dependency_preflight_floor_ok "$command" "$minimum" || return 1
  done < <(tail -n +2 "$hosts")
  # Every explicitly requested component must be declared and checked. Silently
  # skipping an absent request would report success for a missing capability.
  if [[ ${#requested[@]} -gt 0 ]]; then
    local wanted
    for wanted in "${requested[@]}"; do
      [[ " $matched_components " == *" $wanted "* ]] ||
        dependency_preflight_fail "requested host dependency is not declared: $wanted" || return 1
    done
  fi
  return 0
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
      R_BASE|R_RECOMMENDED|R_REQUIRED_RUNTIME|R_BOOTSTRAP|R_OPTIONAL_ROUTE|SYSTEM_RUNTIME|SYSTEM_BUILD|TEST_ONLY|DOCUMENTATION_MAINTENANCE_ONLY) ;;
      *) dependency_preflight_fail "unknown dependency class: $dependency_class" || return 1 ;;
    esac
    case $ecosystem in
      R/base|R/CRAN|R/Bioconductor)
        [[ $dependency_class != SYSTEM_RUNTIME && $dependency_class != SYSTEM_BUILD ]] ||
          dependency_preflight_fail "R dependency has a system class: $dependency_id" || return 1
        ;;
      system)
        [[ $dependency_class == SYSTEM_RUNTIME || $dependency_class == SYSTEM_BUILD ]] ||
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
  { [[ $# -ge 2 && $1 == --hosts ]]; } || { [[ $# -eq 4 && $1 == --require ]]; } || {
    printf '%s\n' \
      'Usage:' \
      '  bash dependency_preflight.sh --hosts HOSTS [COMPONENT ...]' \
      '  bash dependency_preflight.sh --require MANIFEST CLASS CONSUMER' >&2
    exit 2
  }
  if [[ $1 == --hosts ]]; then
    hosts=$2
    shift 2
    dependency_preflight_hosts "$hosts" "$@" || exit $?
    exit 0
  fi
  dependency_preflight_require "$2" "$3" "$4" || exit $?
fi
