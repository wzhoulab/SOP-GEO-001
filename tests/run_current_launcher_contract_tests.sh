#!/usr/bin/env bash

# Offline contracts for the current thin Bash launcher.

set -uo pipefail

# Copies of this runner act as the synthetic subprocess seams when their fixed
# test-local basename is Rscript or uninstall.sh. Keeping the seams here avoids
# adding files outside the approved launcher-test boundary.
if [[ ${0##*/} == 'Rscript' ]]; then
  if [[ -n ${FAKE_RSCRIPT_CALLED_FILE:-} ]]; then
    printf 'called\n' > "$FAKE_RSCRIPT_CALLED_FILE"
  fi
  if [[ -n ${FAKE_RSCRIPT_CWD_FILE:-} ]]; then
    pwd > "$FAKE_RSCRIPT_CWD_FILE"
  fi
  if [[ -n ${FAKE_RSCRIPT_ARGS_FILE:-} ]]; then
    if [[ $# -eq 0 ]]; then
      printf '' > "$FAKE_RSCRIPT_ARGS_FILE"
    else
      printf '%s\0' "$@" > "$FAKE_RSCRIPT_ARGS_FILE"
    fi
  fi
  if [[ -n ${FAKE_RSCRIPT_STDOUT:-} ]]; then
    printf '%s' "$FAKE_RSCRIPT_STDOUT"
  fi
  if [[ -n ${FAKE_RSCRIPT_STDERR:-} ]]; then
    printf '%s' "$FAKE_RSCRIPT_STDERR" >&2
  fi
  exit "${FAKE_RSCRIPT_EXIT:-0}"
fi

if [[ ${0##*/} == 'uninstall.sh' ]]; then
  if [[ -n ${FAKE_UNINSTALL_CALLED_FILE:-} ]]; then
    printf 'called\n' > "$FAKE_UNINSTALL_CALLED_FILE"
  fi
  if [[ -n ${FAKE_UNINSTALL_CWD_FILE:-} ]]; then
    pwd > "$FAKE_UNINSTALL_CWD_FILE"
  fi
  if [[ -n ${FAKE_UNINSTALL_ARGS_FILE:-} ]]; then
    if [[ $# -eq 0 ]]; then
      printf '' > "$FAKE_UNINSTALL_ARGS_FILE"
    else
      printf '%s\0' "$@" > "$FAKE_UNINSTALL_ARGS_FILE"
    fi
  fi
  if [[ -n ${FAKE_UNINSTALL_STDOUT:-} ]]; then
    printf '%s' "$FAKE_UNINSTALL_STDOUT"
  fi
  if [[ -n ${FAKE_UNINSTALL_STDERR:-} ]]; then
    printf '%s' "$FAKE_UNINSTALL_STDERR" >&2
  fi
  exit "${FAKE_UNINSTALL_EXIT:-0}"
fi

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || {
  printf 'ERROR: could not resolve the launcher-test directory\n' >&2
  exit 1
}
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || {
  printf 'ERROR: could not resolve the repository root\n' >&2
  exit 1
}

launcher="$repo_root/bin/SOP-GEO-001"
engine_relative='.local/share/SOP-GEO-001/releases/0.8.1/SOP_GEO_001_v0.8.1.R'
engine_display='~/.local/share/SOP-GEO-001/releases/0.8.1/SOP_GEO_001_v0.8.1.R'
engine_source="$repo_root/SOP_GEO_001_v0.8.1.R"

test_root=$(mktemp -d "${TMPDIR:-/tmp}/sop-geo-001-launcher-tests.XXXXXX") || {
  printf 'ERROR: could not create the launcher-test workspace\n' >&2
  exit 1
}
trap 'rm -rf -- "$test_root"' EXIT HUP INT TERM

help_expected="$test_root/help.expected"
Rscript --vanilla "$repo_root/scripts/extract_cli_help.R" "$engine_source" \
  > "$help_expected" || {
  printf 'ERROR: could not extract the engine-owned CLI_USAGE value\n' >&2
  exit 1
}

pass_count=0
fail_count=0
case_index=0
failure_detail=''

record_case() {
  local name=$1
  shift
  case_index=$((case_index + 1))
  failure_detail=''
  if "$@"; then
    pass_count=$((pass_count + 1))
    printf 'ok %d - %s\n' "$case_index" "$name"
  else
    fail_count=$((fail_count + 1))
    printf 'not ok %d - %s\n' "$case_index" "$name"
    if [[ -n $failure_detail ]]; then
      printf '  %s\n' "$failure_detail"
    fi
  fi
}

fail_with() {
  failure_detail=$1
  return 1
}

assert_status() {
  local expected=$1
  local actual=$2
  [[ $actual -eq $expected ]] || fail_with "expected exit $expected, observed $actual"
}

assert_empty() {
  local path=$1
  [[ ! -s $path ]] || fail_with "expected empty file: $path"
}

assert_bytes() {
  local expected=$1
  local actual=$2
  cmp -s -- "$expected" "$actual" || fail_with "byte comparison failed: $actual"
}

new_case_dir() {
  local label=$1
  local path="$test_root/$label"
  mkdir -p -- "$path"
  printf '%s\n' "$path"
}

prepare_home() {
  local home_dir=$1
  local fake_bin=$2
  local engine="$home_dir/$engine_relative"

  mkdir -p -- "$(dirname -- "$engine")" "$fake_bin"
  cp -- "$engine_source" "$engine"
  cp -- "$repo_root/tests/run_current_launcher_contract_tests.sh" "$fake_bin/Rscript"
  ln -s -- "$(command -v bash)" "$fake_bin/bash"
  chmod 755 "$fake_bin/Rscript"
}

invoke_launcher() {
  local invoke_dir=$1
  local home_dir=$2
  local fake_bin=$3
  local stdout_file=$4
  local stderr_file=$5
  shift 5

  (
    cd "$invoke_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin" "$launcher" "$@"
  ) > "$stdout_file" 2> "$stderr_file"
}

test_launcher_exists() {
  [[ -f $launcher && -x $launcher ]] || fail_with "expected executable launcher: $launcher"
}

test_fixed_engine_and_arguments() {
  local case_dir home_dir fake_bin args_file expected_args stdout_file stderr_file status
  case_dir=$(new_case_dir fixed-engine)
  home_dir="$case_dir/home"
  fake_bin="$case_dir/bin"
  args_file="$case_dir/args.bin"
  expected_args="$case_dir/expected-args.bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  prepare_home "$home_dir" "$fake_bin"

  printf '%s\0' '--vanilla' "$home_dir/$engine_relative" 'GSE12345' 'argument with spaces' > "$expected_args"
  (
    cd "$case_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin" FAKE_RSCRIPT_ARGS_FILE="$args_file" \
      "$launcher" 'GSE12345' 'argument with spaces'
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?

  assert_status 0 "$status" || return 1
  assert_bytes "$expected_args" "$args_file" || return 1
  assert_empty "$stdout_file" || return 1
  assert_empty "$stderr_file"
}

test_arbitrary_cwd_enters_home() {
  local case_dir home_dir fake_bin invoke_dir cwd_file stdout_file stderr_file status expected
  case_dir=$(new_case_dir arbitrary-cwd)
  home_dir="$case_dir/home"
  fake_bin="$case_dir/bin"
  invoke_dir="$case_dir/elsewhere/deep"
  cwd_file="$case_dir/cwd"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  expected="$case_dir/expected-cwd"
  mkdir -p -- "$invoke_dir"
  prepare_home "$home_dir" "$fake_bin"
  printf '%s\n' "$home_dir" > "$expected"

  (
    cd "$invoke_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin" FAKE_RSCRIPT_CWD_FILE="$cwd_file" \
      "$launcher" GSE12345
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?

  assert_status 0 "$status" || return 1
  assert_bytes "$expected" "$cwd_file"
}

test_stream_transparency() {
  local case_dir home_dir fake_bin stdout_file stderr_file expected_stdout expected_stderr status
  case_dir=$(new_case_dir stream-transparency)
  home_dir="$case_dir/home"
  fake_bin="$case_dir/bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  expected_stdout="$case_dir/expected-stdout"
  expected_stderr="$case_dir/expected-stderr"
  prepare_home "$home_dir" "$fake_bin"
  printf 'SUCCESS\n/path with spaces/result\n' > "$expected_stdout"
  printf '[STAGE] synthetic stage\nwarning: synthetic\n' > "$expected_stderr"

  (
    cd "$case_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin" \
      FAKE_RSCRIPT_STDOUT=$'SUCCESS\n/path with spaces/result\n' \
      FAKE_RSCRIPT_STDERR=$'[STAGE] synthetic stage\nwarning: synthetic\n' \
      "$launcher" GSE12345
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?

  assert_status 0 "$status" || return 1
  assert_bytes "$expected_stdout" "$stdout_file" || return 1
  assert_bytes "$expected_stderr" "$stderr_file"
}

test_exit_passthrough() {
  local expected_status=$1
  local case_dir home_dir fake_bin stdout_file stderr_file status
  case_dir=$(new_case_dir "exit-$expected_status")
  home_dir="$case_dir/home"
  fake_bin="$case_dir/bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  prepare_home "$home_dir" "$fake_bin"

  (
    cd "$case_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin" FAKE_RSCRIPT_EXIT="$expected_status" \
      "$launcher" GSE12345
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?

  assert_status "$expected_status" "$status" || return 1
  assert_empty "$stdout_file" || return 1
  assert_empty "$stderr_file"
}

test_higher_version_is_ignored() {
  local case_dir home_dir fake_bin args_file expected_args stdout_file stderr_file status
  case_dir=$(new_case_dir higher-version)
  home_dir="$case_dir/home"
  fake_bin="$case_dir/bin"
  args_file="$case_dir/args.bin"
  expected_args="$case_dir/expected-args.bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  prepare_home "$home_dir" "$fake_bin"
  mkdir -p -- "$home_dir/.local/share/SOP-GEO-001/releases/99.99.99"
  cp -- "$engine_source" \
    "$home_dir/.local/share/SOP-GEO-001/releases/99.99.99/SOP_GEO_001_v99.99.99.R"
  printf '%s\0' '--vanilla' "$home_dir/$engine_relative" GSE12345 > "$expected_args"

  (
    cd "$case_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin" FAKE_RSCRIPT_ARGS_FILE="$args_file" \
      "$launcher" GSE12345
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?

  assert_status 0 "$status" || return 1
  assert_bytes "$expected_args" "$args_file"
}

test_path_smoke() {
  local case_dir home_dir fake_bin installed_bin stdout_file stderr_file expected status
  case_dir=$(new_case_dir path-smoke)
  home_dir="$case_dir/home"
  fake_bin="$case_dir/runtime-bin"
  installed_bin="$home_dir/.local/bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  expected="$case_dir/expected"
  prepare_home "$home_dir" "$fake_bin"
  mkdir -p -- "$installed_bin"
  cp -- "$launcher" "$installed_bin/SOP-GEO-001"
  chmod 755 "$installed_bin/SOP-GEO-001"
  ln -s -- "$fake_bin/Rscript" "$installed_bin/Rscript"
  ln -s -- "$(command -v bash)" "$installed_bin/bash"
  printf 'SOP-GEO-001 0.8.1\n' > "$expected"

  (
    cd "$case_dir" || exit 98
    env HOME="$home_dir" PATH="$installed_bin" \
      FAKE_RSCRIPT_STDOUT=$'synthetic Rscript must not run\n' \
      FAKE_RSCRIPT_EXIT=91 \
      SOP_GEO_001_PATH_SMOKE=1 \
      SOP-GEO-001 --version
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?

  assert_status 0 "$status" || return 1
  assert_bytes "$expected" "$stdout_file" || return 1
  assert_empty "$stderr_file"
}

test_static_fast_path_bypasses_failing_rscript() {
  local option=$1
  local case_dir home_dir fake_bin called stdout_file stderr_file expected status
  case_dir=$(new_case_dir "fast-path-fake-${option#--}")
  home_dir="$case_dir/home"
  fake_bin="$case_dir/bin"
  called="$case_dir/rscript.called"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  expected="$case_dir/expected"
  prepare_home "$home_dir" "$fake_bin"
  if [[ $option == '--version' ]]; then
    printf 'SOP-GEO-001 0.8.1\n' > "$expected"
  else
    cp -- "$help_expected" "$expected"
  fi

  (
    cd "$case_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin" \
      FAKE_RSCRIPT_CALLED_FILE="$called" \
      FAKE_RSCRIPT_STDERR=$'synthetic Rscript must not run\n' \
      FAKE_RSCRIPT_EXIT=91 \
      "$launcher" "$option"
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?

  assert_status 0 "$status" || return 1
  assert_bytes "$expected" "$stdout_file" || return 1
  assert_empty "$stderr_file" || return 1
  [[ ! -e $called ]] || fail_with "fast path invoked fake Rscript: $option"
}

test_static_fast_path_without_rscript() {
  local option=$1
  local case_dir home_dir no_r_bin stdout_file stderr_file expected status
  case_dir=$(new_case_dir "fast-path-no-r-${option#--}")
  home_dir="$case_dir/home"
  no_r_bin="$case_dir/no-r-bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  expected="$case_dir/expected"
  mkdir -p -- "$home_dir" "$no_r_bin"
  ln -s -- "$(command -v bash)" "$no_r_bin/bash"
  if [[ $option == '--version' ]]; then
    printf 'SOP-GEO-001 0.8.1\n' > "$expected"
  else
    cp -- "$help_expected" "$expected"
  fi

  env HOME="$home_dir" PATH="$no_r_bin" "$launcher" "$option" \
    > "$stdout_file" 2> "$stderr_file"
  status=$?

  assert_status 0 "$status" || return 1
  assert_bytes "$expected" "$stdout_file" || return 1
  assert_empty "$stderr_file"
}

test_nonexact_static_option_is_forwarded() {
  local option=$1
  local case_dir home_dir fake_bin args_file expected_args stdout_file stderr_file status
  case_dir=$(new_case_dir "nonexact-${option#--}")
  home_dir="$case_dir/home"
  fake_bin="$case_dir/bin"
  args_file="$case_dir/args.bin"
  expected_args="$case_dir/expected-args.bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  prepare_home "$home_dir" "$fake_bin"
  printf '%s\0' '--vanilla' "$home_dir/$engine_relative" "$option" extra > "$expected_args"

  env HOME="$home_dir" PATH="$fake_bin" FAKE_RSCRIPT_ARGS_FILE="$args_file" \
    "$launcher" "$option" extra > "$stdout_file" 2> "$stderr_file"
  status=$?

  assert_status 0 "$status" || return 1
  assert_bytes "$expected_args" "$args_file" || return 1
  assert_empty "$stdout_file" || return 1
  assert_empty "$stderr_file"
}

test_home_and_arguments_with_spaces() {
  local case_dir home_dir fake_bin args_file expected_args stdout_file stderr_file status
  case_dir=$(new_case_dir spaces)
  home_dir="$case_dir/home directory"
  fake_bin="$case_dir/runtime bin"
  args_file="$case_dir/args.bin"
  expected_args="$case_dir/expected-args.bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  prepare_home "$home_dir" "$fake_bin"
  printf '%s\0' '--vanilla' "$home_dir/$engine_relative" 'value with spaces' > "$expected_args"

  (
    cd "$case_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin" FAKE_RSCRIPT_ARGS_FILE="$args_file" \
      "$launcher" 'value with spaces'
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?

  assert_status 0 "$status" || return 1
  assert_bytes "$expected_args" "$args_file"
}

test_engine_missing() {
  local case_dir home_dir fake_bin stdout_file stderr_file expected status
  case_dir=$(new_case_dir engine-missing)
  home_dir="$case_dir/home"
  fake_bin="$case_dir/bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  expected="$case_dir/expected-stderr"
  mkdir -p -- "$home_dir" "$fake_bin"
  cp -- "$repo_root/tests/run_current_launcher_contract_tests.sh" "$fake_bin/Rscript"
  ln -s -- "$(command -v bash)" "$fake_bin/bash"
  chmod 755 "$fake_bin/Rscript"
  printf 'ERROR: approved SOP-GEO-001 engine is missing: %s\n' "$engine_display" > "$expected"

  invoke_launcher "$case_dir" "$home_dir" "$fake_bin" "$stdout_file" "$stderr_file" GSE12345
  status=$?

  assert_status 127 "$status" || return 1
  assert_empty "$stdout_file" || return 1
  assert_bytes "$expected" "$stderr_file"
}

test_engine_unusable() {
  local case_dir home_dir fake_bin engine stdout_file stderr_file expected status
  case_dir=$(new_case_dir engine-unusable)
  home_dir="$case_dir/home"
  fake_bin="$case_dir/bin"
  engine="$home_dir/$engine_relative"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  expected="$case_dir/expected-stderr"
  mkdir -p -- "$engine" "$fake_bin"
  cp -- "$repo_root/tests/run_current_launcher_contract_tests.sh" "$fake_bin/Rscript"
  ln -s -- "$(command -v bash)" "$fake_bin/bash"
  chmod 755 "$fake_bin/Rscript"
  printf 'ERROR: approved SOP-GEO-001 engine is not a readable regular file: %s\n' \
    "$engine_display" > "$expected"

  invoke_launcher "$case_dir" "$home_dir" "$fake_bin" "$stdout_file" "$stderr_file" GSE12345
  status=$?

  assert_status 126 "$status" || return 1
  assert_empty "$stdout_file" || return 1
  assert_bytes "$expected" "$stderr_file"
}

test_rscript_missing() {
  local case_dir home_dir fake_bin stdout_file stderr_file expected status
  case_dir=$(new_case_dir rscript-missing)
  home_dir="$case_dir/home"
  fake_bin="$case_dir/bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  expected="$case_dir/expected-stderr"
  mkdir -p -- "$(dirname -- "$home_dir/$engine_relative")" "$fake_bin"
  cp -- "$engine_source" "$home_dir/$engine_relative"
  ln -s -- "$(command -v bash)" "$fake_bin/bash"
  printf '%s\n' \
    'ERROR: Rscript was not found on PATH.' \
    'Install R and make Rscript available on PATH, then retry.' > "$expected"

  invoke_launcher "$case_dir" "$home_dir" "$fake_bin" "$stdout_file" "$stderr_file" GSE12345
  status=$?

  assert_status 127 "$status" || return 1
  assert_empty "$stdout_file" || return 1
  assert_bytes "$expected" "$stderr_file"
}

test_home_unset() {
  local case_dir fake_bin stdout_file stderr_file expected status
  case_dir=$(new_case_dir home-unset)
  fake_bin="$case_dir/bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  expected="$case_dir/expected-stderr"
  mkdir -p -- "$fake_bin"
  ln -s -- "$(command -v bash)" "$fake_bin/bash"
  printf '%s\n' \
    'ERROR: HOME is unset or empty; SOP-GEO-001 cannot resolve its approved engine or analysis root.' \
    > "$expected"

  (
    cd "$case_dir" || exit 98
    env -u HOME PATH="$fake_bin" "$launcher" GSE12345
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?

  assert_status 2 "$status" || return 1
  assert_empty "$stdout_file" || return 1
  assert_bytes "$expected" "$stderr_file"
}

test_home_empty() {
  local case_dir fake_bin stdout_file stderr_file expected status
  case_dir=$(new_case_dir home-empty)
  fake_bin="$case_dir/bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  expected="$case_dir/expected-stderr"
  mkdir -p -- "$fake_bin"
  ln -s -- "$(command -v bash)" "$fake_bin/bash"
  printf '%s\n' \
    'ERROR: HOME is unset or empty; SOP-GEO-001 cannot resolve its approved engine or analysis root.' \
    > "$expected"

  (
    cd "$case_dir" || exit 98
    env HOME='' PATH="$fake_bin" "$launcher" GSE12345
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?

  assert_status 2 "$status" || return 1
  assert_empty "$stdout_file" || return 1
  assert_bytes "$expected" "$stderr_file"
}

test_home_invalid() {
  local case_dir home_dir fake_bin stdout_file stderr_file expected status
  case_dir=$(new_case_dir home-invalid)
  home_dir="$case_dir/does-not-exist"
  fake_bin="$case_dir/bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  expected="$case_dir/expected-stderr"
  mkdir -p -- "$fake_bin"
  ln -s -- "$(command -v bash)" "$fake_bin/bash"
  printf 'ERROR: SOP-GEO-001 could not enter the home directory: %s\n' "$home_dir" > "$expected"

  invoke_launcher "$case_dir" "$home_dir" "$fake_bin" "$stdout_file" "$stderr_file" GSE12345
  status=$?

  assert_status 2 "$status" || return 1
  assert_empty "$stdout_file" || return 1
  assert_bytes "$expected" "$stderr_file"
}

test_exact_uninstall_routing() {
  local case_dir home_dir fake_bin uninstaller args_file cwd_file stdout_file stderr_file expected_stdout status
  case_dir=$(new_case_dir uninstall-route)
  home_dir="$case_dir/home"
  fake_bin="$case_dir/bin"
  uninstaller="$home_dir/.local/share/SOP-GEO-001/uninstall.sh"
  args_file="$case_dir/args.bin"
  cwd_file="$case_dir/cwd"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  expected_stdout="$case_dir/expected-stdout"
  mkdir -p -- "$(dirname -- "$uninstaller")" "$fake_bin"
  cp -- "$repo_root/tests/run_current_launcher_contract_tests.sh" "$uninstaller"
  chmod 755 "$uninstaller"
  ln -s -- "$(command -v bash)" "$fake_bin/bash"
  printf 'synthetic uninstall\n' > "$expected_stdout"

  (
    cd "$case_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin" \
      FAKE_UNINSTALL_ARGS_FILE="$args_file" \
      FAKE_UNINSTALL_CWD_FILE="$cwd_file" \
      FAKE_UNINSTALL_STDOUT=$'synthetic uninstall\n' \
      FAKE_UNINSTALL_EXIT=23 \
      "$launcher" --uninstall
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?

  assert_status 23 "$status" || return 1
  assert_empty "$args_file" || return 1
  assert_bytes "$expected_stdout" "$stdout_file" || return 1
  assert_empty "$stderr_file"
}

test_uninstaller_symlink_is_rejected() {
  local case_dir home_dir fake_bin uninstaller outside called stdout_file stderr_file status
  case_dir=$(new_case_dir uninstall-symlink)
  home_dir="$case_dir/home"
  fake_bin="$case_dir/bin"
  uninstaller="$home_dir/.local/share/SOP-GEO-001/uninstall.sh"
  outside="$case_dir/outside-uninstaller"
  called="$case_dir/uninstaller.called"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  mkdir -p -- "$(dirname -- "$uninstaller")" "$fake_bin"
  cp -- "$repo_root/tests/run_current_launcher_contract_tests.sh" "$outside"
  chmod 755 "$outside"
  ln -s -- "$outside" "$uninstaller"
  ln -s -- "$(command -v bash)" "$fake_bin/bash"

  env HOME="$home_dir" PATH="$fake_bin" FAKE_UNINSTALL_CALLED_FILE="$called" \
    "$launcher" --uninstall > "$stdout_file" 2> "$stderr_file"
  status=$?

  assert_status 126 "$status" || return 1
  assert_empty "$stdout_file" || return 1
  [[ ! -e $called ]] || fail_with 'launcher followed and executed the installed uninstaller symlink' || return 1
  grep -Fq 'ERROR: installed SOP-GEO-001 uninstaller is unusable:' "$stderr_file" || \
    fail_with 'launcher did not report the symlinked uninstaller as unusable'
}

test_nonexact_uninstall_is_forwarded() {
  local case_dir home_dir fake_bin args_file expected_args stdout_file stderr_file status
  case_dir=$(new_case_dir uninstall-not-exact)
  home_dir="$case_dir/home"
  fake_bin="$case_dir/bin"
  args_file="$case_dir/args.bin"
  expected_args="$case_dir/expected-args.bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  prepare_home "$home_dir" "$fake_bin"
  printf '%s\0' '--vanilla' "$home_dir/$engine_relative" '--uninstall' 'extra' > "$expected_args"

  (
    cd "$case_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin" FAKE_RSCRIPT_ARGS_FILE="$args_file" \
      "$launcher" --uninstall extra
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?

  assert_status 0 "$status" || return 1
  assert_bytes "$expected_args" "$args_file"
}

test_parity_case() {
  local label=$1
  local expected_status=$2
  local synthetic_stdout=$3
  local synthetic_stderr=$4
  shift 4
  local case_dir home_dir fake_bin invoke_dir engine direct_stdout direct_stderr launcher_stdout launcher_stderr
  local direct_status launcher_status
  case_dir=$(new_case_dir "parity-$label")
  home_dir="$case_dir/home"
  fake_bin="$case_dir/bin"
  invoke_dir="$case_dir/invoked-elsewhere"
  engine="$home_dir/$engine_relative"
  direct_stdout="$case_dir/direct-stdout"
  direct_stderr="$case_dir/direct-stderr"
  launcher_stdout="$case_dir/launcher-stdout"
  launcher_stderr="$case_dir/launcher-stderr"
  mkdir -p -- "$invoke_dir"
  prepare_home "$home_dir" "$fake_bin"

  (
    cd "$home_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin" \
      FAKE_RSCRIPT_EXIT="$expected_status" \
      FAKE_RSCRIPT_STDOUT="$synthetic_stdout" \
      FAKE_RSCRIPT_STDERR="$synthetic_stderr" \
      "$fake_bin/Rscript" --vanilla "$engine" "$@"
  ) > "$direct_stdout" 2> "$direct_stderr"
  direct_status=$?

  (
    cd "$invoke_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin" \
      FAKE_RSCRIPT_EXIT="$expected_status" \
      FAKE_RSCRIPT_STDOUT="$synthetic_stdout" \
      FAKE_RSCRIPT_STDERR="$synthetic_stderr" \
      "$launcher" "$@"
  ) > "$launcher_stdout" 2> "$launcher_stderr"
  launcher_status=$?

  assert_status "$expected_status" "$direct_status" || return 1
  assert_status "$direct_status" "$launcher_status" || return 1
  assert_bytes "$direct_stdout" "$launcher_stdout" || return 1
  assert_bytes "$direct_stderr" "$launcher_stderr"
}

printf 'TAP version 13\n'

record_case 'launcher exists and is executable' test_launcher_exists

if [[ ! -f $launcher || ! -x $launcher ]]; then
  printf '1..%d\n' "$case_index"
  printf '\nLauncher contract tests: %d passed, %d failed.\n' "$pass_count" "$fail_count"
  exit 1
fi

record_case 'fixed approved engine and arguments are forwarded exactly' test_fixed_engine_and_arguments
record_case 'invocation from an arbitrary directory enters HOME' test_arbitrary_cwd_enters_home
record_case 'stdout and stderr are byte-transparent' test_stream_transparency
record_case 'engine exit 0 is preserved' test_exit_passthrough 0
record_case 'engine exit 1 is preserved' test_exit_passthrough 1
record_case 'engine exit 2 is preserved' test_exit_passthrough 2
record_case 'engine exit 3 is preserved' test_exit_passthrough 3
record_case 'a nonstandard engine exit is preserved' test_exit_passthrough 42
record_case 'a higher-version interference file is ignored' test_higher_version_is_ignored
record_case 'installed command resolves through PATH' test_path_smoke
record_case 'exact --version bypasses a recording failing Rscript' \
  test_static_fast_path_bypasses_failing_rscript --version
record_case 'exact --help matches engine CLI_USAGE and bypasses a recording failing Rscript' \
  test_static_fast_path_bypasses_failing_rscript --help
record_case 'exact --version succeeds when Rscript is unavailable' \
  test_static_fast_path_without_rscript --version
record_case 'exact --help succeeds when Rscript is unavailable' \
  test_static_fast_path_without_rscript --help
record_case 'nonexact --version input is forwarded to the engine' \
  test_nonexact_static_option_is_forwarded --version
record_case 'nonexact --help input is forwarded to the engine' \
  test_nonexact_static_option_is_forwarded --help
record_case 'HOME paths and arguments containing spaces are preserved' test_home_and_arguments_with_spaces
record_case 'missing approved engine fails on stderr with exit 127' test_engine_missing
record_case 'unusable approved engine fails on stderr with exit 126' test_engine_unusable
record_case 'missing Rscript fails on stderr with exit 127' test_rscript_missing
record_case 'unset HOME fails before runtime bootstrap' test_home_unset
record_case 'empty HOME fails before runtime bootstrap' test_home_empty
record_case 'an inaccessible HOME fails with exit 2' test_home_invalid
record_case 'exact single --uninstall bypasses engine and Rscript' test_exact_uninstall_routing
record_case 'exact --uninstall rejects an installed uninstaller symlink' test_uninstaller_symlink_is_rejected
record_case 'nonexact --uninstall input is forwarded to the engine' test_nonexact_uninstall_is_forwarded

record_case 'direct parity: synthetic GSE SUCCESS' test_parity_case success 0 \
  $'SUCCESS\n/synthetic-home/Lab_Project/GSE12345\n' $'[STAGE] Finalizing\n' GSE12345
record_case 'direct parity: synthetic ordinary failure' test_parity_case failure 1 \
  '' $'ERROR: synthetic ordinary failure\n' GSE12345
record_case 'direct parity: no arguments' test_parity_case no-args 2 \
  '' $'Invalid command. For help: SOP-GEO-001 --help.\nUsage: synthetic\n'
record_case 'direct parity: synthetic STOPPED_FOR_REVIEW' test_parity_case review 3 \
  '' $'STOPPED_FOR_REVIEW\nReason: synthetic\nReview: synthetic\nPath: synthetic\n' GSE12345
record_case 'direct parity: --doctor with complete records' test_parity_case doctor-complete 0 \
  $'SOP-GEO-001 Doctor\nStatus: FAILED\n' '' --doctor
record_case 'direct parity: --doctor without valid records' test_parity_case doctor-invalid 1 \
  '' $'ERROR: no valid retained failure record was found.\n' --doctor
record_case 'direct parity: multiple arguments' test_parity_case multiple 2 \
  '' $'ERROR: unexpected extra argument.\n' GSE12345 extra
record_case 'direct parity: unknown option' test_parity_case unknown-option 2 \
  '' $'ERROR: unknown option: --unknown\n' --unknown
record_case 'direct parity: malformed internal result' test_parity_case malformed 1 \
  '' $'ERROR: internal result did not satisfy the CLI contract.\n' GSE12345
record_case 'direct parity: stage output remains engine-owned' test_parity_case stage 0 \
  $'SUCCESS\n/synthetic-home/Lab_Project/GSE12345\n' \
  $'[STAGE] Preparing\n[STAGE] Acquiring\n[STAGE] Finalizing\n' GSE12345

printf '1..%d\n' "$case_index"
printf '\nLauncher contract tests: %d passed, %d failed.\n' "$pass_count" "$fail_count"

if [[ $fail_count -ne 0 ]]; then
  exit 1
fi

exit 0
