#!/usr/bin/env bash

# Shared Bash 3.2-compatible helpers for platform-authority test runners.

authority_sha256_backend() {
  if command -v sha256sum >/dev/null 2>&1; then
    printf '%s\n' sha256sum
  elif command -v shasum >/dev/null 2>&1; then
    printf '%s\n' shasum
  else
    return 127
  fi
}

authority_sha256_file() {
  local path=$1
  local backend output digest
  backend=$(authority_sha256_backend) || return $?
  case $backend in
    sha256sum) output=$(sha256sum "$path") || return 1 ;;
    shasum) output=$(shasum -a 256 "$path") || return 1 ;;
    *) return 1 ;;
  esac
  case $output in
    *$'\n'*) return 1 ;;
  esac
  digest=${output%%[[:space:]]*}
  [[ $digest =~ ^[0-9a-fA-F]{64}$ ]] || return 1
  printf '%s\n' "$digest" | tr 'A-F' 'a-f'
}

authority_verify_sha256_manifest() {
  local directory=$1
  local manifest=$2
  local expected expected_lower path observed count=0
  while IFS=' ' read -r expected path || [[ -n $expected || -n $path ]]; do
    while [[ $path == ' '* ]]; do path=${path# }; done
    [[ $expected =~ ^[0-9a-fA-F]{64}$ && -n $path ]] || return 1
    [[ -f $directory/$path && ! -L $directory/$path ]] || return 1
    observed=$(authority_sha256_file "$directory/$path") || return 1
    expected_lower=$(printf '%s\n' "$expected" | tr 'A-F' 'a-f')
    [[ $observed == "$expected_lower" ]] || return 1
    count=$((count + 1))
  done < "$manifest"
  [[ $count -gt 0 ]]
}

authority_print_environment() {
  local authority=$1
  local denominator=$2
  shift 2
  local bash_path rscript_path r_identity exclusion
  bash_path=$(command -v bash 2>/dev/null || printf '%s' UNKNOWN)
  rscript_path=$(command -v Rscript 2>/dev/null || printf '%s' UNKNOWN)
  r_identity='UNKNOWN'
  if [[ $rscript_path != 'UNKNOWN' ]]; then
    r_identity=$(Rscript --vanilla -e 'arch <- R.version$arch; if (is.null(arch) || !length(arch) || !nzchar(arch)) arch <- .Platform$r_arch; cat(R.version$platform, " / ", arch, sep = "")' 2>/dev/null) || r_identity='UNKNOWN'
  fi
  printf '%s\n' \
    "AUTHORITY: $authority" \
    'STATUS: UNKNOWN' \
    "OS_KERNEL: $(uname -s 2>/dev/null || printf UNKNOWN) $(uname -r 2>/dev/null || printf UNKNOWN)" \
    "HARDWARE_ARCHITECTURE: $(uname -m 2>/dev/null || printf UNKNOWN)" \
    "BASH: $bash_path / ${BASH_VERSION:-UNKNOWN}" \
    "RSCRIPT: $rscript_path" \
    "R_PLATFORM_ARCHITECTURE: $r_identity" \
    "TMPDIR: ${TMPDIR:-/tmp}" \
    "PLANNED_DENOMINATOR: $denominator" \
    'EXCLUSIONS:'
  if [[ $# -eq 0 ]]; then
    printf '%s\n' '  - none'
  else
    for exclusion in "$@"; do
      printf '  - %s\n' "$exclusion"
    done
  fi
}

authority_require_rscript() {
  if ! command -v Rscript >/dev/null 2>&1; then
    printf '%s\n' 'STATUS: UNKNOWN' 'ERROR: Rscript was not found on PATH.' >&2
    return 127
  fi
}
