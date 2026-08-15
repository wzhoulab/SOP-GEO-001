#!/usr/bin/env bash

# Offline contracts for the user-space installer, uninstaller, and release
# bundle. All homes, bundles, and payloads are synthetic or
# repository-local; this suite never contacts GitHub or GEO.

set -uo pipefail

# A copy of this runner named Rscript is the installation-test subprocess seam.
if [[ ${0##*/} == 'Rscript' ]]; then
  if [[ -n ${FAKE_RSCRIPT_CALLED_FILE:-} ]]; then
    printf 'called\n' > "$FAKE_RSCRIPT_CALLED_FILE"
  fi
  if [[ -n ${FAKE_RSCRIPT_ARGS_FILE:-} ]]; then
    printf '%s\0' "$@" > "$FAKE_RSCRIPT_ARGS_FILE"
  fi
  printf 'unexpected synthetic Rscript invocation\n' >&2
  exit 90
fi

# Copies named rm and rmdir provide deterministic deletion-failure seams. The
# real utility paths are supplied explicitly so the isolated PATH can expose
# exactly one checksum backend without changing deletion behavior.
if [[ ${0##*/} == 'rm' ]]; then
  count=0
  if [[ -f ${FAKE_RM_COUNT_FILE:-} ]]; then
    IFS= read -r count < "$FAKE_RM_COUNT_FILE" || count=0
  fi
  count=$((count + 1))
  printf '%s\n' "$count" > "$FAKE_RM_COUNT_FILE"
  if [[ $count -eq ${FAKE_RM_FAIL_AT:-0} ]]; then
    exit 88
  fi
  exec "$FAKE_REAL_RM" "$@"
fi

if [[ ${0##*/} == 'rmdir' ]]; then
  if [[ ${FAKE_RMDIR_ALWAYS_FAIL:-0} -eq 1 ]]; then
    exit 88
  fi
  exec "$FAKE_REAL_RMDIR" "$@"
fi

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || {
  printf 'ERROR: could not resolve the installation-test directory\n' >&2
  exit 1
}
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || {
  printf 'ERROR: could not resolve the repository root\n' >&2
  exit 1
}
source "$script_dir/lib/authority_helpers.sh" || exit 1

authority_mode=${1:-}
rc_archive=''
rc_expected_sha=''
case $authority_mode in
  --source)
    [[ $# -eq 1 ]] || exit 2
    authority_name='current-source'
    expected_count=4
    ;;
  --rc)
    [[ $# -eq 3 ]] || {
      printf 'Usage: bash tests/run_current_installation_contract_tests.sh --rc ARCHIVE EXPECTED_SHA256\n' >&2
      exit 2
    }
    authority_name='frozen-rc-platform'
    expected_count=103
    rc_archive=$2
    rc_expected_sha=$3
    ;;
  --builder)
    [[ $# -eq 1 ]] || exit 2
    authority_name='linux-release-builder'
    expected_count=2
    ;;
  *)
    printf '%s\n' \
      'Usage:' \
      '  bash tests/run_current_installation_contract_tests.sh --source' \
      '  bash tests/run_current_installation_contract_tests.sh --rc ARCHIVE EXPECTED_SHA256' \
      '  bash tests/run_current_installation_contract_tests.sh --builder' >&2
    exit 2
    ;;
esac

builder="$repo_root/scripts/build_release_bundle.sh"
install_source="$repo_root/packaging/install.sh"
uninstall_source="$repo_root/packaging/uninstall.sh"
launcher_source="$repo_root/bin/SOP-GEO-001"
launcher_template="$repo_root/packaging/SOP-GEO-001.launcher.in"
launcher_renderer="$repo_root/scripts/render_launcher.sh"
engine_source="$repo_root/SOP_GEO_001_v0.9.0.R"
bundle_name='SOP-GEO-001-v0.9.0'
engine_relative='.local/share/SOP-GEO-001/releases/0.9.0/SOP_GEO_001_v0.9.0.R'
launcher_relative='.local/bin/SOP-GEO-001'
uninstaller_relative='.local/share/SOP-GEO-001/uninstall.sh'
manifest_relative='.local/share/SOP-GEO-001/INSTALL_MANIFEST.json'
release_inventory_source="$repo_root/packaging/release_inventory.tsv"
software_manifest_source="$repo_root/software_tree_manifest.tsv"

test_root=$(mktemp -d "${TMPDIR:-/tmp}/sop-geo-001-install-tests.XXXXXX") || {
  printf 'ERROR: could not create the installation-test workspace\n' >&2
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
bundle_root=''
bundle_archive=''
bash_command=$(command -v bash) || {
  printf 'ERROR: bash was not found on PATH.\n' >&2
  exit 127
}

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

assert_file() {
  local path=$1
  [[ -f $path && ! -L $path ]] || fail_with "expected regular non-symlink file: $path"
}

assert_absent() {
  local path=$1
  [[ ! -e $path && ! -L $path ]] || fail_with "expected path to be absent: $path"
}

assert_contains() {
  local path=$1
  local expected=$2
  grep -Fq -- "$expected" "$path" || fail_with "expected text not found in $path: $expected"
}

assert_bytes() {
  local expected=$1
  local actual=$2
  cmp -s -- "$expected" "$actual" || fail_with "byte comparison failed: $actual"
}

assert_sha() {
  local expected_path=$1
  local actual_path=$2
  local expected actual
  expected=$(authority_sha256_file "$expected_path") || return 1
  actual=$(authority_sha256_file "$actual_path") || return 1
  [[ $actual == "$expected" ]] || fail_with "SHA-256 mismatch: $actual_path"
}

portable_file_mode() {
  local path=$1
  case $(uname -s 2>/dev/null) in
    Darwin) stat -f '%Lp' "$path" ;;
    Linux) stat -c '%a' "$path" ;;
    *) return 1 ;;
  esac
}

portable_file_inode() {
  local path=$1
  case $(uname -s 2>/dev/null) in
    Darwin) stat -f '%i' "$path" ;;
    Linux) stat -c '%i' "$path" ;;
    *) return 1 ;;
  esac
}

portable_sed_replace() {
  local expression=$1
  local path=$2
  local replacement="$path.portable-sed.$$"
  [[ ! -e $replacement && ! -L $replacement ]] || return 1
  sed "$expression" "$path" > "$replacement" || {
    rm -f -- "$replacement"
    return 1
  }
  chmod 644 "$replacement" || {
    rm -f -- "$replacement"
    return 1
  }
  mv "$replacement" "$path"
}

new_case_dir() {
  local label=$1
  local path="$test_root/$label"
  mkdir -p -- "$path"
  printf '%s\n' "$path"
}

prepare_fake_rscript() {
  local fake_bin=$1
  mkdir -p -- "$fake_bin"
  cp -- "$repo_root/tests/run_current_installation_contract_tests.sh" "$fake_bin/Rscript"
  chmod 755 "$fake_bin/Rscript"
}

prepare_no_r_path() {
  local no_r_bin=$1
  shift
  local command_name command_path
  mkdir -p -- "$no_r_bin"
  for command_name in "$@"; do
    if command_path=$(command -v "$command_name" 2>/dev/null); then
      ln -s -- "$command_path" "$no_r_bin/$command_name"
    elif [[ $command_name == 'sha256sum' ]] && \
         command_path=$(command -v shasum 2>/dev/null); then
      printf '%s\n' \
        '#!/usr/bin/env bash' \
        "shasum_command='$command_path'" \
        'if [[ ${1:-} == "-c" ]]; then exec "$shasum_command" -a 256 "$@"; fi' \
        'exec "$shasum_command" -a 256 "$@"' > "$no_r_bin/sha256sum"
      chmod 755 "$no_r_bin/sha256sum"
    else
      return 1
    fi
  done
}

prepare_fake_uname() {
  local fake_bin=$1
  local kernel_name=$2
  mkdir -p -- "$fake_bin"
  printf '%s\n' \
    '#!/usr/bin/env bash' \
    "printf '%s\\n' '$kernel_name'" > "$fake_bin/uname"
  chmod 755 "$fake_bin/uname"
}

prepare_isolated_installer_path() {
  local fake_bin=$1
  shift
  prepare_no_r_path "$fake_bin" \
    awk bash chmod cmp cp dirname env find grep head mkdir mktemp mv rm perl sort stat tail wc "$@"
  if [[ " $* " == *' shasum '* ]]; then
    local real_sha256sum
    real_sha256sum=$(command -v sha256sum) || return 1
    rm -f -- "$fake_bin/shasum"
    printf '%s\n' \
      '#!/usr/bin/env bash' \
      "sha256sum_command='$real_sha256sum'" \
      'if [[ ${1:-} == "-a" && ${2:-} == "256" ]]; then shift 2; fi' \
      'if [[ ${1:-} == "-c" ]]; then shift; exec "$sha256sum_command" -c "$@"; fi' \
      'exec "$sha256sum_command" "$@"' > "$fake_bin/shasum"
    chmod 755 "$fake_bin/shasum"
  fi
  prepare_fake_rscript "$fake_bin"
}

copy_bundle() {
  local destination=$1
  mkdir -p -- "$(dirname -- "$destination")"
  cp -a -- "$bundle_root" "$destination"
}

invoke_install() {
  local bundle=$1
  local home_dir=$2
  local fake_bin=$3
  local invoke_dir=$4
  local stdout_file=$5
  local stderr_file=$6
  (
    cd "$invoke_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin:$PATH" bash "$bundle/install.sh"
  ) > "$stdout_file" 2> "$stderr_file"
}

install_fresh() {
  local case_dir=$1
  local home_dir=$2
  local bundle=$3
  local fake_bin="$case_dir/fake-bin"
  local stdout_file="$case_dir/install.stdout"
  local stderr_file="$case_dir/install.stderr"
  mkdir -p -- "$home_dir"
  prepare_fake_rscript "$fake_bin"
  invoke_install "$bundle" "$home_dir" "$fake_bin" "$case_dir" "$stdout_file" "$stderr_file"
}

invoke_uninstall_launcher() {
  local home_dir=$1
  local answer=$2
  local stdout_file=$3
  local stderr_file=$4
  local path_value=${5:-$PATH}
  if [[ $answer == '<EOF>' ]]; then
    env HOME="$home_dir" PATH="$path_value" \
      "$home_dir/$launcher_relative" --uninstall \
      < /dev/null > "$stdout_file" 2> "$stderr_file"
  else
    printf '%s\n' "$answer" | env HOME="$home_dir" PATH="$path_value" \
      "$home_dir/$launcher_relative" --uninstall \
      > "$stdout_file" 2> "$stderr_file"
  fi
}

invoke_uninstall_bundle() {
  local bundle=$1
  local home_dir=$2
  local answer=$3
  local stdout_file=$4
  local stderr_file=$5
  local path_value=${6:-$PATH}
  if [[ $answer == '<EOF>' ]]; then
    env HOME="$home_dir" PATH="$path_value" bash "$bundle/uninstall.sh" \
      < /dev/null > "$stdout_file" 2> "$stderr_file"
  else
    printf '%s\n' "$answer" | env HOME="$home_dir" PATH="$path_value" \
      bash "$bundle/uninstall.sh" > "$stdout_file" 2> "$stderr_file"
  fi
}

prepare_uninstall_path() {
  local fake_bin=$1
  local backend=$2
  prepare_no_r_path "$fake_bin" awk bash cmp dirname grep head ls mkdir rm rmdir sort tail wc || return 1
  case $backend in
    sha256sum) prepare_no_r_path "$fake_bin" sha256sum ;;
    shasum) prepare_no_r_path "$fake_bin" shasum ;;
    none) ;;
    *) return 1 ;;
  esac
}

prepare_rm_fault_path() {
  local fake_bin=$1
  local backend=$2
  prepare_uninstall_path "$fake_bin" "$backend" || return 1
  rm -f -- "$fake_bin/rm"
  cp -- "$repo_root/tests/run_current_installation_contract_tests.sh" "$fake_bin/rm"
  chmod 755 "$fake_bin/rm"
}

prepare_rmdir_fault_path() {
  local fake_bin=$1
  local backend=$2
  prepare_uninstall_path "$fake_bin" "$backend" || return 1
  rm -f -- "$fake_bin/rmdir"
  cp -- "$repo_root/tests/run_current_installation_contract_tests.sh" "$fake_bin/rmdir"
  chmod 755 "$fake_bin/rmdir"
}

assert_no_confirmation_prompt() {
  local stderr_file=$1
  if grep -Fq -- 'Continue? [y/N]' "$stderr_file"; then
    fail_with "unexpected uninstall confirmation prompt: $stderr_file"
    return 1
  fi
}

assert_managed_state() {
  local home_dir=$1
  local launcher_expected=$2
  local engine_expected=$3
  local uninstaller_expected=$4
  local manifest_expected=$5
  local expected path
  for expected in \
      "$launcher_expected:$launcher_relative" \
      "$engine_expected:$engine_relative" \
      "$uninstaller_expected:$uninstaller_relative" \
      "$manifest_expected:$manifest_relative"; do
    path="$home_dir/${expected#*:}"
    case ${expected%%:*} in
      present) assert_file "$path" || return 1 ;;
      absent) assert_absent "$path" || return 1 ;;
      *) return 1 ;;
    esac
  done
}

test_stage2c_sources_exist() {
  local path runner
  for path in "$builder" "$install_source" "$uninstall_source"; do
    [[ -f $path ]] || fail_with "missing Stage 2C source: $path" || return 1
  done
  [[ -x $builder ]] || fail_with "bundle builder is not executable: $builder" || return 1
  [[ ! -e $repo_root/packaging/QUICK_START.md ]] || \
    fail_with 'cancelled QUICK_START.md remains in packaging sources' || return 1

  for runner in \
      tests/run_all_offline_tests.sh \
      tests/run_authority_inventory_tests.sh \
      tests/run_current_source_acceptance_tests.sh \
      tests/run_frozen_rc_platform_acceptance_tests.sh \
      tests/run_linux_release_builder_tests.sh \
      tests/run_current_scientific_reporting_tests.sh \
      tests/run_current_engineering_contract_tests.sh \
      tests/run_current_machine_record_tests.sh \
      tests/run_current_launcher_contract_tests.sh \
      tests/run_current_installation_contract_tests.sh; do
    path="$repo_root/$runner"
    [[ -f $path ]] || fail_with "missing current test entry point: $path" || return 1
    grep -Fq 'repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)' "$path" || \
      fail_with "current test entry point is not snapshot-portable: $runner" || return 1
    if sed -n '1,80p' "$path" | \
        grep -Eq 'git([[:space:]]|.*rev-parse).*--show-toplevel'; then
      fail_with "current test entry point still depends on Git root discovery: $runner"
      return 1
    fi
  done

  path="$repo_root/tests/run_historical_release_identity_tests.sh"
  [[ -f $path ]] || fail_with "missing historical test entry point: $path" || return 1
  grep -Fq 'repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)' "$path" || \
    fail_with 'historical entry point does not use script-relative root discovery' || return 1
  grep -Fq \
    'ERROR: historical identity verification requires the authoritative tagged Git repository.' \
    "$path" || fail_with 'historical entry point lacks the authoritative-repository diagnostic'
}

build_fixture_bundle() {
  local output_dir="$test_root/build-output"
  local stdout_file="$test_root/build.stdout"
  local stderr_file="$test_root/build.stderr"
  local status
  mkdir -p -- "$output_dir"
  bash "$builder" "$output_dir" > "$stdout_file" 2> "$stderr_file"
  status=$?
  assert_status 0 "$status" || return 1
  bundle_root="$output_dir/$bundle_name"
  bundle_archive="$output_dir/$bundle_name.tar.gz"
  assert_file "$bundle_root/install.sh" || return 1
  assert_file "$bundle_archive" || return 1
  assert_file "$output_dir/$bundle_name.tar.gz.sha256"
}

prepare_frozen_rc_bundle() {
  local observed inventory expected extraction_root
  case $rc_archive in
    /*) ;;
    *) fail_with 'frozen RC archive path must be absolute' ; return 1 ;;
  esac
  [[ -f $rc_archive && ! -L $rc_archive && -r $rc_archive ]] || {
    fail_with "frozen RC archive is missing, unreadable or unsafe: $rc_archive"
    return 1
  }
  [[ $rc_expected_sha =~ ^[0-9a-f]{64}$ ]] || {
    fail_with 'frozen RC expected SHA-256 is not canonical lowercase hex'
    return 1
  }
  observed=$(authority_sha256_file "$rc_archive") || {
    fail_with 'could not compute frozen RC archive SHA-256'
    return 1
  }
  [[ $observed == "$rc_expected_sha" ]] || {
    fail_with "frozen RC archive SHA-256 mismatch: $observed"
    return 1
  }
  inventory="$test_root/rc-pre-extract.inventory"
  expected="$test_root/rc-pre-extract.expected"
  tar -tzf "$rc_archive" | LC_ALL=C sort > "$inventory" || {
    fail_with 'could not read frozen RC archive inventory'
    return 1
  }
  expected_archive_inventory > "$expected"
  assert_bytes "$expected" "$inventory" || return 1
  extraction_root="$test_root/rc-extracted"
  mkdir -p -- "$extraction_root" || return 1
  tar -xzf "$rc_archive" -C "$extraction_root" || {
    fail_with 'could not extract verified frozen RC archive'
    return 1
  }
  bundle_archive=$rc_archive
  bundle_root="$extraction_root/$bundle_name"
  [[ -d $bundle_root && ! -L $bundle_root ]] || {
    fail_with 'verified frozen RC did not extract the expected bundle root'
    return 1
  }
}

expected_archive_inventory() {
  local expected_file path directory
  {
    printf '%s\n' "$bundle_name/"
    expected_bundle_files | while IFS= read -r expected_file; do
      path="$bundle_name/$expected_file"
      printf '%s\n' "$path"
      while [[ $path == */* ]]; do
        directory=${path%/*}
        printf '%s/\n' "$directory"
        [[ $directory == "$bundle_name" ]] && break
        path=$directory
      done
    done
  } | LC_ALL=C sort -u
}

expected_bundle_files() {
  local line stable_id member_class source_authority source_reference bundle_path
  local disposition installed_path mode required runtime_path runtime_role runtime_sha
  local inventory_path software_path
  if [[ -n $bundle_root && -f $bundle_root/release_inventory.tsv ]]; then
    inventory_path="$bundle_root/release_inventory.tsv"
    software_path="$bundle_root/engine/software_tree_manifest.tsv"
  else
    inventory_path="$release_inventory_source"
    software_path="$software_manifest_source"
  fi
  while IFS= read -r line; do
    [[ -n $line ]] || continue
    line=${line//$'\t'/$'\x1f'}
    IFS=$'\x1f' read -r stable_id member_class source_authority source_reference \
      bundle_path disposition installed_path mode required <<< "$line"
    if [[ $stable_id == runtime_tree ]]; then
      while IFS=$'\t' read -r runtime_path runtime_role runtime_sha; do
        [[ -n $runtime_path ]] && printf 'engine/%s\n' "$runtime_path"
      done < <(tail -n +2 "$software_path")
    else
      printf '%s\n' "$bundle_path"
    fi
  done < <(tail -n +2 "$inventory_path")
}

test_bundle_exact_inventory() {
  local actual="$test_root/bundle-inventory.actual"
  local expected="$test_root/bundle-inventory.expected"
  (
    cd "$bundle_root" || exit 1
    find . -type f -print | sed 's#^\./##' | LC_ALL=C sort
  ) > "$actual"
  expected_bundle_files | LC_ALL=C sort -u > "$expected"
  assert_bytes "$expected" "$actual"
}

test_bundle_checksums() {
  authority_verify_sha256_manifest \
    "$bundle_root" "$bundle_root/SHA256SUMS" || \
    fail_with 'bundle SHA256SUMS verification failed'
}

test_bundle_payload_identity() {
  local line stable_id member_class source_authority source_reference bundle_path
  local disposition installed_path mode required runtime_path runtime_role runtime_sha
  local source target
  while IFS= read -r line; do
    [[ -n $line ]] || continue
    line=${line//$'\t'/$'\x1f'}
    IFS=$'\x1f' read -r stable_id member_class source_authority source_reference \
      bundle_path disposition installed_path mode required <<< "$line"
    if [[ $stable_id == runtime_tree ]]; then
      while IFS=$'\t' read -r runtime_path runtime_role runtime_sha; do
        [[ -n $runtime_path ]] || continue
        assert_sha "$repo_root/$runtime_path" "$bundle_root/engine/$runtime_path" || return 1
      done < <(tail -n +2 "$bundle_root/engine/software_tree_manifest.tsv")
    elif [[ $source_authority == repository ]]; then
      source="$repo_root/$source_reference"
      target="$bundle_root/$bundle_path"
      assert_sha "$source" "$target" || return 1
    fi
  done < <(tail -n +2 "$bundle_root/release_inventory.tsv")
}

test_generated_launcher_and_version_contract() {
  local rendered="$test_root/launcher.rendered"
  local version
  version=$(< "$repo_root/VERSION") || return 1
  [[ $version == '0.9.0' ]] || fail_with "unexpected VERSION value: $version" || return 1
  bash "$launcher_renderer" "$rendered" || \
    fail_with 'launcher renderer failed' || return 1
  assert_bytes "$launcher_source" "$rendered" || return 1
  assert_bytes "$launcher_source" "$bundle_root/bin/SOP-GEO-001" || return 1
  if grep -Fq '0.9.0' "$launcher_template"; then
    fail_with 'launcher template manually embeds the release version'
    return 1
  fi
  grep -Fqx "version='$version'" "$launcher_source" || \
    fail_with 'rendered launcher version does not derive from VERSION' || return 1
  grep -Fqx 'PIPELINE_VERSION <- "0.9.0"' "$engine_source" || \
    fail_with 'engine version constant does not match VERSION' || return 1
  grep -Fqx '  "version": "0.9.0",' "$bundle_root/RELEASE_MANIFEST.json" || \
    fail_with 'release-manifest version does not match VERSION'
}

test_current_product_has_no_previous_identity() {
  local current_file root_engine root_engine_count
  root_engine_count=0
  for current_file in \
      "$repo_root/VERSION" \
      "$engine_source" \
      "$launcher_source" \
      "$install_source" \
      "$uninstall_source" \
      "$builder"; do
    if grep -Eq \
        '(^0\.7\.1$|v0\.7\.1|releases/0\.7\.1|version='"'"'0\.7\.1'"'"'|PIPELINE_VERSION[[:space:]]*<-[[:space:]]*"0\.7\.1"|"version"[[:space:]]*:[[:space:]]*"0\.7\.1")' \
        "$current_file"; then
      fail_with "current product surface retains the previous identity: $current_file"
      return 1
    fi
  done
  if [[ -e $repo_root/SOP_GEO_001_v0.7.1.R || -L $repo_root/SOP_GEO_001_v0.7.1.R ]]; then
    fail_with 'previous engine filename remains in the current checkout root'
    return 1
  fi
  for root_engine in "$repo_root"/SOP_GEO_001_v*.R; do
    [[ -e $root_engine ]] || continue
    root_engine_count=$((root_engine_count + 1))
    [[ $root_engine == "$engine_source" ]] || \
      fail_with "unexpected competing root engine entry point: $root_engine" || return 1
  done
  [[ $root_engine_count -eq 1 ]] || \
    fail_with "expected one current root engine entry point, found $root_engine_count"
}

test_release_manifest_identity() {
  local manifest="$bundle_root/RELEASE_MANIFEST.json"
  local expected_member_count observed_member_count software_sha inventory_sha
  grep -Fqx '  "schema_version": "sop-geo-001-release-manifest-v1",' "$manifest" || return 1
  grep -Fqx '  "r_interpreter_embedded": false,' "$manifest" || return 1
  grep -Fqx '  "software_runtime_closure_complete": true,' "$manifest" || return 1
  software_sha=$(authority_sha256_file "$bundle_root/engine/software_tree_manifest.tsv") || return 1
  inventory_sha=$(authority_sha256_file "$bundle_root/release_inventory.tsv") || return 1
  grep -Fqx "  \"software_tree_manifest_sha256\": \"$software_sha\"," "$manifest" || return 1
  grep -Fqx "  \"release_inventory_sha256\": \"$inventory_sha\"," "$manifest" || return 1
  expected_member_count=$(( $(awk 'NR > 1 { count += 1 } END { print count + 0 }' "$bundle_root/release_inventory.tsv") - 1 + $(awk 'NR > 1 { count += 1 } END { print count + 0 }' "$bundle_root/engine/software_tree_manifest.tsv") ))
  observed_member_count=$(grep -c '"stable_id"' "$manifest")
  [[ $observed_member_count -eq $expected_member_count ]] || return 1
  expected_bundle_files | while IFS= read -r bundle_path; do
    grep -Fq "\"bundle_path\":\"$bundle_path\"" "$manifest" || exit 1
  done
}

test_archive_inventory_and_external_hash() {
  local actual="$test_root/archive-inventory.actual"
  local expected="$test_root/archive-inventory.expected"
  local observed
  observed=$(authority_sha256_file "$bundle_archive") || return 1
  [[ $observed == "$rc_expected_sha" ]] || \
    fail_with 'external archive SHA-256 check failed' || return 1
  tar -tzf "$bundle_archive" | LC_ALL=C sort > "$actual" || return 1
  expected_archive_inventory > "$expected"
  assert_bytes "$expected" "$actual"
}

test_reproducible_archive() {
  local second_dir="$test_root/reproducible-build"
  local first_sha second_sha
  mkdir -p -- "$second_dir"
  bash "$builder" "$second_dir" > "$test_root/repro.stdout" 2> "$test_root/repro.stderr" || \
    fail_with 'second bundle build failed' || return 1
  first_sha=$(authority_sha256_file "$bundle_archive") || return 1
  second_sha=$(authority_sha256_file "$second_dir/$bundle_name.tar.gz") || return 1
  [[ $first_sha == "$second_sha" ]] || fail_with 'release archives are not reproducible'
}

test_install_home_unset() {
  local case_dir stdout_file stderr_file status fake_bin
  case_dir=$(new_case_dir home-unset)
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  fake_bin="$case_dir/fake-bin"
  prepare_fake_rscript "$fake_bin"
  (
    cd "$case_dir" || exit 98
    env -u HOME PATH="$fake_bin:$PATH" bash "$bundle_root/install.sh"
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?
  assert_status 2 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: HOME is unset or empty' || return 1
  [[ ! -s $stdout_file ]] || fail_with 'HOME failure emitted stdout'
}

test_install_rejects_unsafe_home() {
  local label=$1
  local case_dir physical_home home_value bundle fake_bin stdout_file stderr_file status
  case_dir=$(new_case_dir "install-home-$label")
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/fake-bin"
  stdout_file="$case_dir/install.stdout"
  stderr_file="$case_dir/install.stderr"
  physical_home=''
  home_value=''
  copy_bundle "$bundle"
  case $label in
    empty) ;;
    relative)
      physical_home="$case_dir/relative-home"
      home_value='relative-home'
      mkdir -p -- "$physical_home"
      ;;
    root) home_value='/' ;;
    dot)
      physical_home="$case_dir/dot-parent/pilot"
      home_value="$case_dir/dot-parent/./pilot"
      mkdir -p -- "$physical_home"
      ;;
    dotdot)
      physical_home="$case_dir/pilot"
      home_value="$case_dir/base/../pilot"
      mkdir -p -- "$case_dir/base" "$physical_home"
      ;;
    not-directory)
      home_value="$case_dir/home-file"
      printf 'not a directory\n' > "$home_value"
      ;;
    symlink)
      physical_home="$case_dir/physical-home"
      home_value="$case_dir/home-link"
      mkdir -p -- "$physical_home"
      ln -s -- "$physical_home" "$home_value"
      ;;
    *) return 1 ;;
  esac
  prepare_fake_rscript "$fake_bin"
  invoke_install "$bundle" "$home_value" "$fake_bin" "$case_dir" "$stdout_file" "$stderr_file"
  status=$?
  assert_status 2 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: HOME' || return 1
  [[ ! -s $stdout_file ]] || fail_with 'unsafe HOME failure emitted stdout' || return 1
  if [[ -n $physical_home ]]; then
    assert_absent "$physical_home/$launcher_relative" || return 1
    assert_absent "$physical_home/$engine_relative" || return 1
    assert_absent "$physical_home/$uninstaller_relative" || return 1
    assert_absent "$physical_home/$manifest_relative" || return 1
  fi
}

test_install_rejects_parent_symlink_component() {
  local label=$1
  local relative=$2
  local case_dir home_dir bundle fake_bin target outside stdout_file stderr_file status
  case_dir=$(new_case_dir "install-parent-symlink-$label")
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/fake-bin"
  target="$home_dir/$relative"
  outside="$case_dir/outside-$label"
  stdout_file="$case_dir/install.stdout"
  stderr_file="$case_dir/install.stderr"
  mkdir -p -- "$(dirname -- "$target")" "$outside"
  printf 'outside sentinel\n' > "$outside/keep.txt"
  ln -s -- "$outside" "$target"
  copy_bundle "$bundle"
  prepare_fake_rscript "$fake_bin"
  invoke_install "$bundle" "$home_dir" "$fake_bin" "$case_dir" "$stdout_file" "$stderr_file"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: unsafe symlink in installation target path:' || return 1
  assert_contains "$outside/keep.txt" 'outside sentinel' || return 1
  assert_absent "$home_dir/$launcher_relative" || return 1
  assert_absent "$home_dir/$engine_relative"
}

test_installer_bash_32_portability_contract() {
  bash -n "$install_source" || fail_with 'installer does not pass Bash syntax validation' || return 1
  if grep -En -- \
      '(^|[;&[:space:]])(mapfile|readarray|coproc)([;&[:space:]]|$)|declare[[:space:]]+-A|(&>>|\^\^|,,)' \
      "$install_source" > "$test_root/bash-newer-than-32.matches"; then
    fail_with 'installer contains syntax or builtins introduced after Bash 3.2'
    return 1
  fi
  if grep -En -- \
      '(dirname|cp|mv|rm|mkdir)[[:space:]][^\n]*--|sha256sum[[:space:]]+--' \
      "$install_source" > "$test_root/gnu-option.matches"; then
    fail_with 'installer contains GNU-style option separators on the macOS runtime path'
    return 1
  fi
}

test_darwin_reaches_rscript_capability_preflight() {
  local case_dir home_dir stdout_file stderr_file status fake_bin
  case_dir=$(new_case_dir darwin-no-rscript)
  home_dir="$case_dir/home"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  fake_bin="$case_dir/fake-bin"
  mkdir -p -- "$home_dir"
  prepare_no_r_path "$fake_bin" \
    awk bash chmod cmp cp dirname env find grep head mkdir mktemp mv rm sha256sum sort stat tail wc || return 1
  prepare_fake_uname "$fake_bin" Darwin || return 1
  (
    cd "$case_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin" "$bash_command" "$bundle_root/install.sh"
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?
  assert_status 127 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: Rscript was not found on PATH.' || return 1
  if grep -Fq 'supports WSL/Linux only' "$stderr_file"; then
    fail_with 'Darwin was rejected before capability preflight'
    return 1
  fi
  assert_absent "$home_dir/$launcher_relative"
}

test_unknown_os_is_rejected() {
  local case_dir home_dir stdout_file stderr_file status fake_bin
  case_dir=$(new_case_dir unknown-os)
  home_dir="$case_dir/home"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  fake_bin="$case_dir/fake-bin"
  mkdir -p -- "$home_dir"
  prepare_no_r_path "$fake_bin" bash env || return 1
  prepare_fake_uname "$fake_bin" Plan9 || return 1
  (
    cd "$case_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin" "$bash_command" "$bundle_root/install.sh"
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?
  assert_status 2 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: unsupported operating system: Plan9' || return 1
  assert_absent "$home_dir/$launcher_relative"
}

test_darwin_shasum_fallback_installs() {
  local case_dir home_dir stdout_file stderr_file status fake_bin
  case_dir=$(new_case_dir darwin-shasum)
  home_dir="$case_dir/home"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  fake_bin="$case_dir/fake-bin"
  mkdir -p -- "$home_dir"
  prepare_isolated_installer_path "$fake_bin" shasum || return 1
  prepare_fake_uname "$fake_bin" Darwin || return 1
  (
    cd "$case_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin" "$bash_command" "$bundle_root/install.sh"
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?
  assert_status 0 "$status" || return 1
  assert_contains "$stdout_file" 'SUCCESS: SOP-GEO-001 0.9.0 installed.' || return 1
  assert_file "$home_dir/$launcher_relative" || return 1
  assert_sha "$launcher_source" "$home_dir/$launcher_relative" || return 1
  assert_sha "$engine_source" "$home_dir/$engine_relative"
}

test_install_requires_checksum_backend_before_writes() {
  local case_dir home_dir stdout_file stderr_file status fake_bin
  case_dir=$(new_case_dir no-checksum-backend)
  home_dir="$case_dir/home"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  fake_bin="$case_dir/fake-bin"
  mkdir -p -- "$home_dir"
  prepare_isolated_installer_path "$fake_bin" || return 1
  prepare_fake_uname "$fake_bin" Linux || return 1
  (
    cd "$case_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin" "$bash_command" "$bundle_root/install.sh"
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?
  assert_status 127 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: neither sha256sum nor shasum was found on PATH.' || return 1
  assert_absent "$home_dir/$launcher_relative"
}

test_install_requires_used_commands_before_writes() {
  local case_dir home_dir stdout_file stderr_file status fake_bin
  case_dir=$(new_case_dir missing-awk)
  home_dir="$case_dir/home"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  fake_bin="$case_dir/fake-bin"
  mkdir -p -- "$home_dir"
  prepare_no_r_path "$fake_bin" \
    bash chmod cmp cp dirname env find grep head mkdir mktemp mv rm sha256sum sort stat tail wc || return 1
  prepare_fake_rscript "$fake_bin" || return 1
  prepare_fake_uname "$fake_bin" Linux || return 1
  (
    cd "$case_dir" || exit 98
    env HOME="$home_dir" PATH="$fake_bin" "$bash_command" "$bundle_root/install.sh"
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?
  assert_status 127 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: required install command was not found on PATH: awk' || return 1
  assert_absent "$home_dir/$launcher_relative"
}

test_install_requires_writable_target_before_writes() {
  local case_dir home_dir stdout_file stderr_file status fake_bin
  case_dir=$(new_case_dir unwritable-target)
  home_dir="$case_dir/home"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  fake_bin="$case_dir/fake-bin"
  mkdir -p -- "$home_dir/.local"
  chmod 555 "$home_dir/.local" || return 1
  prepare_fake_rscript "$fake_bin"
  invoke_install "$bundle_root" "$home_dir" "$fake_bin" "$case_dir" "$stdout_file" "$stderr_file"
  status=$?
  chmod 755 "$home_dir/.local" || return 1
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" \
    'ERROR: installation target directory is not readable, writable and searchable:' || return 1
  assert_absent "$home_dir/$launcher_relative"
}

test_install_requires_rscript_before_writes() {
  local case_dir home_dir stdout_file stderr_file status no_r_bin
  case_dir=$(new_case_dir no-rscript)
  home_dir="$case_dir/home"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  no_r_bin="$case_dir/no-r-bin"
  mkdir -p -- "$home_dir"
  prepare_no_r_path "$no_r_bin" \
    awk bash chmod cmp cp dirname env find grep head mkdir mktemp mv rm sha256sum sort stat tail wc uname || return 1
  (
    cd "$case_dir" || exit 98
    env HOME="$home_dir" PATH="$no_r_bin" "$bash_command" "$bundle_root/install.sh"
  ) > "$stdout_file" 2> "$stderr_file"
  status=$?
  assert_status 127 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: Rscript was not found on PATH.' || return 1
  assert_absent "$home_dir/$launcher_relative"
}

test_install_rejects_changed_bundle() {
  local case_dir home_dir bundle fake_bin stdout_file stderr_file status
  case_dir=$(new_case_dir changed-bundle)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/fake-bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  copy_bundle "$bundle"
  printf '\nchanged\n' >> "$bundle/bin/SOP-GEO-001"
  mkdir -p -- "$home_dir"
  prepare_fake_rscript "$fake_bin"
  invoke_install "$bundle" "$home_dir" "$fake_bin" "$case_dir" "$stdout_file" "$stderr_file"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: release bundle integrity verification failed.' || return 1
  assert_absent "$home_dir/$launcher_relative"
}

test_clean_install_layout_modes_and_identity() {
  local case_dir home_dir bundle status
  case_dir=$(new_case_dir clean-install)
  home_dir="$case_dir/home"
  bundle="$case_dir/release with spaces/$bundle_name"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle"
  status=$?
  assert_status 0 "$status" || return 1
  assert_file "$home_dir/$launcher_relative" || return 1
  assert_file "$home_dir/$engine_relative" || return 1
  assert_file "$home_dir/$uninstaller_relative" || return 1
  assert_file "$home_dir/$manifest_relative" || return 1
  [[ $(portable_file_mode "$home_dir/$launcher_relative") == 755 ]] || \
    fail_with 'launcher mode is not 0755' || return 1
  [[ $(portable_file_mode "$home_dir/$engine_relative") == 644 ]] || \
    fail_with 'engine mode is not 0644' || return 1
  [[ $(portable_file_mode "$home_dir/$uninstaller_relative") == 755 ]] || \
    fail_with 'uninstaller mode is not 0755' || return 1
  [[ $(portable_file_mode "$home_dir/$manifest_relative") == 644 ]] || \
    fail_with 'manifest mode is not 0644' || return 1
  assert_sha "$launcher_source" "$home_dir/$launcher_relative" || return 1
  assert_sha "$engine_source" "$home_dir/$engine_relative" || return 1
  assert_sha "$uninstall_source" "$home_dir/$uninstaller_relative" || return 1
  assert_contains "$case_dir/install.stdout" 'SUCCESS: SOP-GEO-001 0.9.0 installed.'
}

test_installed_static_fast_paths_bypass_failing_rscript() {
  local case_dir home_dir bundle fake_bin launcher called option stdout_file stderr_file expected status
  case_dir=$(new_case_dir installed-fast-path-fake-r)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/fake-bin"
  launcher="$home_dir/$launcher_relative"
  called="$case_dir/rscript.called"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1

  for option in --version --help; do
    stdout_file="$case_dir/${option#--}.stdout"
    stderr_file="$case_dir/${option#--}.stderr"
    expected="$case_dir/${option#--}.expected"
    if [[ $option == '--version' ]]; then
      printf 'SOP-GEO-001 0.9.0\n' > "$expected"
    else
      cp -- "$help_expected" "$expected"
    fi
    env HOME="$home_dir" PATH="$fake_bin:$PATH" \
      FAKE_RSCRIPT_CALLED_FILE="$called" "$launcher" "$option" \
      > "$stdout_file" 2> "$stderr_file"
    status=$?
    assert_status 0 "$status" || return 1
    assert_bytes "$expected" "$stdout_file" || return 1
    [[ ! -s $stderr_file ]] || fail_with "installed $option emitted stderr" || return 1
    [[ ! -e $called ]] || fail_with "installed $option invoked fake Rscript" || return 1
  done
}

test_installed_static_fast_paths_without_rscript() {
  local case_dir home_dir bundle no_r_bin launcher option stdout_file stderr_file expected status
  case_dir=$(new_case_dir installed-fast-path-no-r)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  no_r_bin="$case_dir/no-r-bin"
  launcher="$home_dir/$launcher_relative"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  prepare_no_r_path "$no_r_bin" bash || return 1

  for option in --version --help; do
    stdout_file="$case_dir/${option#--}.stdout"
    stderr_file="$case_dir/${option#--}.stderr"
    expected="$case_dir/${option#--}.expected"
    if [[ $option == '--version' ]]; then
      printf 'SOP-GEO-001 0.9.0\n' > "$expected"
    else
      cp -- "$help_expected" "$expected"
    fi
    env HOME="$home_dir" PATH="$no_r_bin" "$launcher" "$option" \
      > "$stdout_file" 2> "$stderr_file"
    status=$?
    assert_status 0 "$status" || return 1
    assert_bytes "$expected" "$stdout_file" || return 1
    [[ ! -s $stderr_file ]] || fail_with "installed no-R $option emitted stderr" || return 1
  done
}

test_installed_engine_routes_remain_delegated() {
  local case_dir home_dir bundle fake_bin launcher called args_file expected_args status
  local -a command_args
  case_dir=$(new_case_dir installed-engine-delegation)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/fake-bin"
  launcher="$home_dir/$launcher_relative"
  called="$case_dir/rscript.called"
  args_file="$case_dir/args.bin"
  expected_args="$case_dir/expected-args.bin"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1

  for command_spec in doctor gse help-extra version-extra; do
    case $command_spec in
      doctor) command_args=(--doctor) ;;
      gse) command_args=(GSE12345) ;;
      help-extra) command_args=(--help extra) ;;
      version-extra) command_args=(--version extra) ;;
    esac
    rm -f -- "$called" "$args_file" "$expected_args"
    printf '%s\0' '--vanilla' "$home_dir/$engine_relative" \
      "${command_args[@]}" > "$expected_args"
    env HOME="$home_dir" PATH="$fake_bin:$PATH" \
      FAKE_RSCRIPT_CALLED_FILE="$called" FAKE_RSCRIPT_ARGS_FILE="$args_file" \
      "$launcher" "${command_args[@]}" \
      > "$case_dir/$command_spec.stdout" 2> "$case_dir/$command_spec.stderr"
    status=$?
    assert_status 90 "$status" || return 1
    [[ -f $called ]] || fail_with "installed route did not invoke Rscript: $command_spec" || return 1
    assert_bytes "$expected_args" "$args_file" || return 1
  done
}

test_install_manifest_contract() {
  local case_dir home_dir bundle manifest launcher_sha engine_sha uninstaller_sha
  case_dir=$(new_case_dir install-manifest)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  manifest="$home_dir/$manifest_relative"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  launcher_sha=$(authority_sha256_file "$launcher_source") || return 1
  engine_sha=$(authority_sha256_file "$engine_source") || return 1
  uninstaller_sha=$(authority_sha256_file "$uninstall_source") || return 1
  assert_contains "$manifest" '"schema_version": "sop-geo-001-install-manifest-v1"' || return 1
  assert_contains "$manifest" '"install_scope": "user"' || return 1
  assert_contains "$manifest" '"launcher_path": ".local/bin/SOP-GEO-001"' || return 1
  assert_contains "$manifest" '"engine_path": ".local/share/SOP-GEO-001/releases/0.9.0/SOP_GEO_001_v0.9.0.R"' || return 1
  assert_contains "$manifest" "$launcher_sha" || return 1
  assert_contains "$manifest" "$engine_sha" || return 1
  assert_contains "$manifest" "$uninstaller_sha"
}

test_managed_inventory_alignment() {
  local runtime_count inventory_count installed_count
  [[ -f $release_inventory_source && -f $software_manifest_source ]] || \
    fail_with 'release inventory authorities are missing' || return 1
  grep -Fq 'release_inventory' "$install_source" || \
    fail_with 'installer does not consume release inventory authority' || return 1
  grep -Fq 'release_inventory' "$uninstall_source" || \
    fail_with 'uninstaller does not consume release inventory authority' || return 1
  grep -Fq 'software_manifest' "$install_source" || \
    fail_with 'installer does not consume software-tree manifest authority' || return 1
  grep -Fq 'software_manifest' "$uninstall_source" || \
    fail_with 'uninstaller does not consume software-tree manifest authority' || return 1
  runtime_count=$(awk -F '\t' 'NR > 1 && NF == 3 { count += 1 } END { print count + 0 }' "$software_manifest_source")
  inventory_count=$(awk -F '\t' 'NR > 1 && NF == 9 { count += 1 } END { print count + 0 }' "$release_inventory_source")
  installed_count=$(awk -F '\t' 'NR > 1 && $6 == "installed" { count += 1 } END { print count + 0 }' "$release_inventory_source")
  [[ $runtime_count -gt 0 && $inventory_count -gt 0 && $installed_count -gt 0 ]] || \
    fail_with 'release authorities have no resolved members' || return 1
  grep -Fq '  "files": [' "$install_source" || \
    fail_with 'installer does not generate install-manifest files projection' || return 1
  [[ $runtime_count -ge 16 ]] || fail_with 'runtime denominator unexpectedly narrowed' || return 1
}

test_install_does_not_modify_profiles_or_data() {
  local case_dir home_dir bundle profile_before
  case_dir=$(new_case_dir preserve-user-state)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  profile_before="$case_dir/profile.before"
  mkdir -p -- "$home_dir/Lab_Project" "$home_dir/R/library" "$home_dir/.local/share/OTHER-SOP"
  printf 'profile sentinel\n' > "$home_dir/.bashrc"
  printf 'analysis sentinel\n' > "$home_dir/Lab_Project/keep.txt"
  printf 'R sentinel\n' > "$home_dir/R/library/keep.txt"
  printf 'other SOP sentinel\n' > "$home_dir/.local/share/OTHER-SOP/keep.txt"
  cp -- "$home_dir/.bashrc" "$profile_before"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  assert_bytes "$profile_before" "$home_dir/.bashrc" || return 1
  assert_contains "$home_dir/Lab_Project/keep.txt" 'analysis sentinel' || return 1
  assert_contains "$home_dir/R/library/keep.txt" 'R sentinel' || return 1
  assert_contains "$home_dir/.local/share/OTHER-SOP/keep.txt" 'other SOP sentinel' || return 1
  assert_contains "$case_dir/install.stderr" "export PATH=\"$home_dir/.local/bin:\$PATH\""
}

test_repeat_install_is_idempotent() {
  local case_dir home_dir bundle first_inode second_inode fake_bin stdout_file stderr_file status
  case_dir=$(new_case_dir repeat-install)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/fake-bin"
  stdout_file="$case_dir/repeat.stdout"
  stderr_file="$case_dir/repeat.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  first_inode=$(portable_file_inode "$home_dir/$launcher_relative") || return 1
  invoke_install "$bundle" "$home_dir" "$fake_bin" "$case_dir" "$stdout_file" "$stderr_file"
  status=$?
  second_inode=$(portable_file_inode "$home_dir/$launcher_relative") || return 1
  assert_status 0 "$status" || return 1
  [[ $first_inode == "$second_inode" ]] || fail_with 'repeat install overwrote the launcher' || return 1
  assert_contains "$stdout_file" 'SUCCESS: SOP-GEO-001 0.9.0 is already installed and verified.'
}

test_conflicting_launcher_stops_before_writes() {
  local case_dir home_dir bundle fake_bin stdout_file stderr_file status
  case_dir=$(new_case_dir launcher-conflict)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/fake-bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  mkdir -p -- "$home_dir/.local/bin"
  printf 'different launcher\n' > "$home_dir/$launcher_relative"
  copy_bundle "$bundle"
  prepare_fake_rscript "$fake_bin"
  invoke_install "$bundle" "$home_dir" "$fake_bin" "$case_dir" "$stdout_file" "$stderr_file"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: existing installation file has different content' || return 1
  assert_contains "$home_dir/$launcher_relative" 'different launcher' || return 1
  assert_absent "$home_dir/$engine_relative"
}

test_conflicting_engine_stops_before_writes() {
  local case_dir home_dir bundle fake_bin stdout_file stderr_file status engine
  case_dir=$(new_case_dir engine-conflict)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/fake-bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  engine="$home_dir/$engine_relative"
  mkdir -p -- "$(dirname -- "$engine")"
  printf 'different engine\n' > "$engine"
  copy_bundle "$bundle"
  prepare_fake_rscript "$fake_bin"
  invoke_install "$bundle" "$home_dir" "$fake_bin" "$case_dir" "$stdout_file" "$stderr_file"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: existing installation file has different content' || return 1
  assert_absent "$home_dir/$launcher_relative"
  assert_contains "$engine" 'different engine'
}

test_conflicting_uninstaller_stops_before_writes() {
  local case_dir home_dir bundle fake_bin stdout_file stderr_file status uninstaller
  case_dir=$(new_case_dir uninstaller-conflict)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/fake-bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  uninstaller="$home_dir/$uninstaller_relative"
  mkdir -p -- "$(dirname -- "$uninstaller")"
  printf 'different uninstaller\n' > "$uninstaller"
  copy_bundle "$bundle"
  prepare_fake_rscript "$fake_bin"
  invoke_install "$bundle" "$home_dir" "$fake_bin" "$case_dir" "$stdout_file" "$stderr_file"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: existing installation file has different content' || return 1
  assert_absent "$home_dir/$launcher_relative" || return 1
  assert_absent "$home_dir/$engine_relative" || return 1
  assert_contains "$uninstaller" 'different uninstaller'
}

test_conflicting_manifest_stops_before_writes() {
  local case_dir home_dir bundle fake_bin stdout_file stderr_file status manifest
  case_dir=$(new_case_dir manifest-conflict)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/fake-bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  manifest="$home_dir/$manifest_relative"
  mkdir -p -- "$(dirname -- "$manifest")"
  printf '{"different":true}\n' > "$manifest"
  copy_bundle "$bundle"
  prepare_fake_rscript "$fake_bin"
  invoke_install "$bundle" "$home_dir" "$fake_bin" "$case_dir" "$stdout_file" "$stderr_file"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: existing installation file has different content' || return 1
  assert_absent "$home_dir/$launcher_relative" || return 1
  assert_absent "$home_dir/$engine_relative" || return 1
  assert_contains "$manifest" '"different":true'
}

test_symlink_destination_is_rejected() {
  local case_dir home_dir bundle fake_bin stdout_file stderr_file status sentinel
  case_dir=$(new_case_dir symlink-conflict)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/fake-bin"
  stdout_file="$case_dir/stdout"
  stderr_file="$case_dir/stderr"
  sentinel="$case_dir/outside"
  mkdir -p -- "$home_dir/.local/bin"
  printf 'outside sentinel\n' > "$sentinel"
  ln -s -- "$sentinel" "$home_dir/$launcher_relative"
  copy_bundle "$bundle"
  prepare_fake_rscript "$fake_bin"
  invoke_install "$bundle" "$home_dir" "$fake_bin" "$case_dir" "$stdout_file" "$stderr_file"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: existing installation path is not a regular non-symlink file' || return 1
  assert_contains "$sentinel" 'outside sentinel' || return 1
  assert_absent "$home_dir/$engine_relative"
}

test_cancelled_uninstall_preserves_installation() {
  local case_dir home_dir bundle stdout_file stderr_file status
  case_dir=$(new_case_dir uninstall-cancel)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  invoke_uninstall_launcher "$home_dir" n "$stdout_file" "$stderr_file"
  status=$?
  assert_status 0 "$status" || return 1
  assert_file "$home_dir/$launcher_relative" || return 1
  assert_file "$home_dir/$engine_relative" || return 1
  assert_contains "$stdout_file" 'Uninstall cancelled.'
}

test_eof_uninstall_preserves_installation() {
  local case_dir home_dir bundle stdout_file stderr_file status
  case_dir=$(new_case_dir uninstall-eof)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  invoke_uninstall_launcher "$home_dir" '<EOF>' "$stdout_file" "$stderr_file"
  status=$?
  assert_status 0 "$status" || return 1
  assert_file "$home_dir/$launcher_relative" || return 1
  assert_contains "$stdout_file" 'Uninstall cancelled.'
}

test_confirmed_uninstall_removes_only_program() {
  local case_dir home_dir bundle fake_bin stdout_file stderr_file counter real_rm status managed_count expected_rm_count actual_rm_count
  case_dir=$(new_case_dir uninstall-success)
  home_dir="$case_dir/home with spaces"
  bundle="$case_dir/release with spaces/$bundle_name"
  fake_bin="$case_dir/uninstall-bin"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  counter="$case_dir/rm.count"
  real_rm=$(command -v rm) || return 1
  mkdir -p -- "$home_dir/Lab_Project" "$home_dir/R/library" "$home_dir/.local/share/OTHER-SOP"
  printf 'analysis\n' > "$home_dir/Lab_Project/keep.txt"
  printf 'R package\n' > "$home_dir/R/library/keep.txt"
  printf 'other SOP\n' > "$home_dir/.local/share/OTHER-SOP/keep.txt"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  managed_count=$(grep -c '^    {"path":' "$home_dir/$manifest_relative") || return 1
  expected_rm_count=$((managed_count + 1))
  prepare_rm_fault_path "$fake_bin" sha256sum || return 1
  (
    export FAKE_RM_COUNT_FILE="$counter"
    export FAKE_RM_FAIL_AT=0
    export FAKE_REAL_RM="$real_rm"
    invoke_uninstall_launcher "$home_dir" y "$stdout_file" "$stderr_file" "$fake_bin"
  )
  status=$?
  assert_status 0 "$status" || return 1
  actual_rm_count=$(< "$counter")
  [[ $actual_rm_count -ge $expected_rm_count && $actual_rm_count -le $((expected_rm_count + 1)) ]] || \
    fail_with "confirmed uninstall did not remove the full managed inventory: expected $expected_rm_count-$((expected_rm_count + 1)) rm calls, observed $actual_rm_count" || return 1
  assert_absent "$home_dir/$launcher_relative" || return 1
  assert_absent "$home_dir/$engine_relative" || return 1
  assert_absent "$home_dir/$uninstaller_relative" || return 1
  assert_absent "$home_dir/$manifest_relative" || return 1
  assert_contains "$home_dir/Lab_Project/keep.txt" 'analysis' || return 1
  assert_contains "$home_dir/R/library/keep.txt" 'R package' || return 1
  assert_contains "$home_dir/.local/share/OTHER-SOP/keep.txt" 'other SOP' || return 1
  assert_contains "$stdout_file" 'SUCCESS: SOP-GEO-001 0.9.0 uninstalled.'
}

test_uninstall_works_without_engine_or_rscript() {
  local case_dir home_dir bundle stdout_file stderr_file status no_r_bin
  case_dir=$(new_case_dir uninstall-no-engine-r)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  no_r_bin="$case_dir/no-r-bin"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  rm -- "$home_dir/$engine_relative"
  prepare_no_r_path "$no_r_bin" awk bash cmp dirname grep head ls mkdir rm rmdir sha256sum sort tail wc || return 1
  invoke_uninstall_launcher "$home_dir" y "$stdout_file" "$stderr_file" "$no_r_bin"
  status=$?
  assert_status 0 "$status" || return 1
  assert_absent "$home_dir/$launcher_relative" || return 1
  assert_absent "$home_dir/$uninstaller_relative" || return 1
  assert_absent "$home_dir/$manifest_relative"
}

test_uninstall_hash_mismatch_stops_before_delete() {
  local case_dir home_dir bundle stdout_file stderr_file status
  case_dir=$(new_case_dir uninstall-hash-mismatch)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  printf '\nmodified\n' >> "$home_dir/$engine_relative"
  invoke_uninstall_launcher "$home_dir" y "$stdout_file" "$stderr_file"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: installed file identity does not match the installation manifest' || return 1
  assert_file "$home_dir/$launcher_relative" || return 1
  assert_file "$home_dir/$uninstaller_relative" || return 1
  assert_file "$home_dir/$manifest_relative"
}

test_changed_uninstaller_detected_by_fallback() {
  local case_dir home_dir bundle stdout_file stderr_file status
  case_dir=$(new_case_dir changed-uninstaller)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  printf '\nmodified\n' >> "$home_dir/$uninstaller_relative"
  printf 'y\n' | env HOME="$home_dir" PATH="$PATH" bash "$bundle/uninstall.sh" \
    > "$stdout_file" 2> "$stderr_file"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: installed file identity does not match the installation manifest' || return 1
  assert_file "$home_dir/$launcher_relative"
}

test_malformed_manifest_stops_before_delete() {
  local case_dir home_dir bundle stdout_file stderr_file status manifest
  case_dir=$(new_case_dir malformed-manifest)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  manifest="$home_dir/$manifest_relative"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  portable_sed_replace \
    's/"product": "SOP-GEO-001"/"product": "ALTERED"/' "$manifest" || return 1
  printf 'y\n' | env HOME="$home_dir" PATH="$PATH" bash "$bundle/uninstall.sh" \
    > "$stdout_file" 2> "$stderr_file"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: installation manifest is invalid or unsupported' || return 1
  assert_file "$home_dir/$launcher_relative" || return 1
  assert_file "$home_dir/$engine_relative"
}

test_emergency_bundle_uninstaller_without_launcher() {
  local case_dir home_dir bundle stdout_file stderr_file status
  case_dir=$(new_case_dir emergency-uninstall)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  rm -- "$home_dir/$launcher_relative"
  printf 'y\n' | env HOME="$home_dir" PATH="$PATH" bash "$bundle/uninstall.sh" \
    > "$stdout_file" 2> "$stderr_file"
  status=$?
  assert_status 0 "$status" || return 1
  assert_absent "$home_dir/$engine_relative" || return 1
  assert_absent "$home_dir/$uninstaller_relative" || return 1
  assert_absent "$home_dir/$manifest_relative"
}

test_uninstaller_bash_32_portability_contract() {
  bash -n "$uninstall_source" || fail_with 'uninstaller does not pass Bash syntax validation' || return 1
  if grep -En -- \
      '(^|[;&[:space:]])(mapfile|readarray|coproc)([;&[:space:]]|$)|declare[[:space:]]+-A|(&>>|\^\^|,,)' \
      "$uninstall_source" > "$test_root/uninstall-bash-newer-than-32.matches"; then
    fail_with 'uninstaller contains syntax or builtins introduced after Bash 3.2'
    return 1
  fi
  if grep -En -- \
      '(readlink[[:space:]]+-f|realpath|stat[[:space:]]|sed[[:space:]]|find[[:space:]]|xargs[[:space:]])' \
      "$uninstall_source" > "$test_root/uninstall-nonportable-command.matches"; then
    fail_with 'uninstaller depends on a prohibited path or GNU-only utility interface'
    return 1
  fi
  if grep -En -- \
      '(sha256sum|shasum|rm|rmdir|ls)[[:space:]][^\n]*--' \
      "$uninstall_source" > "$test_root/uninstall-gnu-option.matches"; then
    fail_with 'uninstaller contains GNU-style option separators on the macOS runtime path'
    return 1
  fi
  if grep -En -- \
      'rm[[:space:]]+(-[^[:space:]]*[rR]|--recursive)|rm[[:space:]]+-[a-zA-Z]*f[a-zA-Z]*[rR]|(^|[^[:alnum:]_])eval([[:space:]]|$)' \
      "$uninstall_source" > "$test_root/uninstall-destructive-syntax.matches"; then
    fail_with 'uninstaller contains recursive deletion or eval'
    return 1
  fi
  grep -Fq 'BASH_VERSINFO[0]' "$uninstall_source" || \
    fail_with 'uninstaller lacks an explicit Bash version gate' || return 1
  grep -Fq 'release_inventory' "$uninstall_source" || \
    fail_with 'uninstaller does not consume the installed release inventory' || return 1
  grep -Fq 'software_manifest' "$uninstall_source" || \
    fail_with 'uninstaller does not consume the installed software manifest' || return 1
  grep -Fq 'INSTALL_MANIFEST.json' "$uninstall_source" || \
    fail_with 'uninstaller does not validate the installed manifest'
}

test_uninstall_checksum_backend_success() {
  local backend=$1
  local case_dir home_dir bundle fake_bin stdout_file stderr_file status
  case_dir=$(new_case_dir "uninstall-backend-$backend")
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/uninstall-bin"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  prepare_uninstall_path "$fake_bin" "$backend" || return 1
  invoke_uninstall_launcher "$home_dir" y "$stdout_file" "$stderr_file" "$fake_bin"
  status=$?
  assert_status 0 "$status" || return 1
  assert_managed_state "$home_dir" absent absent absent absent || return 1
  assert_contains "$stdout_file" 'SUCCESS: SOP-GEO-001 0.9.0 uninstalled.'
}

test_uninstall_checksum_mismatch_backend() {
  local backend=$1
  local case_dir home_dir bundle fake_bin stdout_file stderr_file status
  case_dir=$(new_case_dir "uninstall-mismatch-$backend")
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/uninstall-bin"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  printf '\nmodified\n' >> "$home_dir/$engine_relative"
  prepare_uninstall_path "$fake_bin" "$backend" || return 1
  invoke_uninstall_launcher "$home_dir" y "$stdout_file" "$stderr_file" "$fake_bin"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: installed file identity does not match the installation manifest' || return 1
  assert_no_confirmation_prompt "$stderr_file" || return 1
  assert_managed_state "$home_dir" present present present present
}

test_uninstall_requires_checksum_backend() {
  local case_dir home_dir bundle fake_bin stdout_file stderr_file status
  case_dir=$(new_case_dir uninstall-no-checksum-backend)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/uninstall-bin"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  prepare_uninstall_path "$fake_bin" none || return 1
  invoke_uninstall_launcher "$home_dir" y "$stdout_file" "$stderr_file" "$fake_bin"
  status=$?
  assert_status 127 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: neither sha256sum nor shasum was found on PATH.' || return 1
  assert_no_confirmation_prompt "$stderr_file" || return 1
  assert_managed_state "$home_dir" present present present present
}

test_uninstall_requires_external_command() {
  local missing=$1
  local case_dir home_dir bundle fake_bin stdout_file stderr_file status command_name
  case_dir=$(new_case_dir "uninstall-missing-command-$missing")
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/uninstall-bin"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  prepare_no_r_path "$fake_bin" bash sha256sum || return 1
  for command_name in awk cmp dirname grep head ls mkdir rm rmdir sort tail wc; do
    if [[ $command_name != "$missing" ]]; then
      prepare_no_r_path "$fake_bin" "$command_name" || return 1
    fi
  done
  invoke_uninstall_launcher "$home_dir" y "$stdout_file" "$stderr_file" "$fake_bin"
  status=$?
  assert_status 127 "$status" || return 1
  assert_contains "$stderr_file" "ERROR: required uninstall command was not found on PATH: $missing" || return 1
  assert_no_confirmation_prompt "$stderr_file" || return 1
  assert_managed_state "$home_dir" present present present present
}

test_uninstall_rejects_unsafe_home() {
  local label=$1
  local case_dir physical_home home_value bundle stdout_file stderr_file status
  case_dir=$(new_case_dir "uninstall-home-$label")
  bundle="$case_dir/bundle"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  physical_home=''
  case $label in
    empty) home_value='' ;;
    relative)
      physical_home="$case_dir/relative-home"
      home_value='relative-home'
      ;;
    root) home_value='/' ;;
    dot)
      physical_home="$case_dir/dot-parent/pilot"
      home_value="$case_dir/dot-parent/./pilot"
      ;;
    dotdot)
      physical_home="$case_dir/pilot"
      home_value="$case_dir/base/../pilot"
      mkdir -p -- "$case_dir/base"
      ;;
    not-directory)
      home_value="$case_dir/home-file"
      printf 'not a directory\n' > "$home_value"
      ;;
    symlink)
      physical_home="$case_dir/physical-home"
      home_value="$case_dir/home-link"
      ln -s -- "$physical_home" "$home_value"
      ;;
    *) return 1 ;;
  esac
  if [[ -n $physical_home ]]; then
    install_fresh "$case_dir" "$physical_home" "$bundle" || return 1
  fi
  (
    cd "$case_dir" || exit 98
    printf 'y\n' | env HOME="$home_value" PATH="$PATH" bash "$bundle/uninstall.sh" \
      > "$stdout_file" 2> "$stderr_file"
  )
  status=$?
  assert_status 2 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: HOME' || return 1
  assert_no_confirmation_prompt "$stderr_file" || return 1
  if [[ -n $physical_home ]]; then
    assert_managed_state "$physical_home" present present present present || return 1
  fi
}

test_uninstall_rejects_parent_symlink_component() {
  local label=$1
  local relative=$2
  local case_dir home_dir bundle target outside stdout_file stderr_file status
  case_dir=$(new_case_dir "uninstall-parent-symlink-$label")
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  target="$home_dir/$relative"
  outside="$case_dir/outside-$label"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  mv -- "$target" "$outside" || return 1
  ln -s -- "$outside" "$target" || return 1
  invoke_uninstall_bundle "$bundle" "$home_dir" y "$stdout_file" "$stderr_file"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: unsafe symlink in installed path:' || return 1
  assert_no_confirmation_prompt "$stderr_file" || return 1
  assert_managed_state "$home_dir" present present present present
}

test_bundle_uninstaller_rejects_installed_uninstaller_symlink() {
  local case_dir home_dir bundle installed outside stdout_file stderr_file status
  case_dir=$(new_case_dir uninstall-final-symlink)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  installed="$home_dir/$uninstaller_relative"
  outside="$case_dir/outside-uninstaller"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  mv -- "$installed" "$outside" || return 1
  ln -s -- "$outside" "$installed" || return 1
  invoke_uninstall_bundle "$bundle" "$home_dir" y "$stdout_file" "$stderr_file"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: installed file is not a regular non-symlink file' || return 1
  assert_no_confirmation_prompt "$stderr_file" || return 1
  [[ -L $installed ]] || fail_with 'installed uninstaller symlink was removed' || return 1
  assert_file "$outside" || return 1
  assert_file "$home_dir/$launcher_relative" || return 1
  assert_file "$home_dir/$engine_relative" || return 1
  assert_file "$home_dir/$manifest_relative"
}

test_uninstall_missing_managed_matrix() {
  local label=$1
  local missing=$2
  local case_dir home_dir bundle stdout_file stderr_file status item
  case_dir=$(new_case_dir "uninstall-missing-$label")
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  for item in $missing; do
    case $item in
      launcher) rm -f -- "$home_dir/$launcher_relative" ;;
      engine) rm -f -- "$home_dir/$engine_relative" ;;
      uninstaller) rm -f -- "$home_dir/$uninstaller_relative" ;;
      *) return 1 ;;
    esac
  done
  invoke_uninstall_bundle "$bundle" "$home_dir" y "$stdout_file" "$stderr_file"
  status=$?
  assert_status 0 "$status" || return 1
  assert_managed_state "$home_dir" absent absent absent absent
}

test_uninstall_tampered_managed_file() {
  local field=$1
  local case_dir home_dir bundle target stdout_file stderr_file status
  case_dir=$(new_case_dir "uninstall-tampered-$field")
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  case $field in
    launcher) target="$home_dir/$launcher_relative" ;;
    engine) target="$home_dir/$engine_relative" ;;
    uninstaller) target="$home_dir/$uninstaller_relative" ;;
    *) return 1 ;;
  esac
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  printf '\nmodified\n' >> "$target"
  invoke_uninstall_bundle "$bundle" "$home_dir" y "$stdout_file" "$stderr_file"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: installed file identity does not match the installation manifest' || return 1
  assert_no_confirmation_prompt "$stderr_file" || return 1
  assert_managed_state "$home_dir" present present present present
}

test_uninstall_missing_manifest_is_incomplete() {
  local case_dir home_dir bundle stdout_file stderr_file status
  case_dir=$(new_case_dir uninstall-missing-manifest)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  rm -f -- "$home_dir/$manifest_relative"
  invoke_uninstall_bundle "$bundle" "$home_dir" y "$stdout_file" "$stderr_file"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: installed manifest is missing' || return 1
  assert_no_confirmation_prompt "$stderr_file" || return 1
  assert_managed_state "$home_dir" present present present absent
}

test_uninstall_rejects_manifest_state() {
  local state=$1
  local case_dir home_dir bundle manifest stdout_file stderr_file status
  case_dir=$(new_case_dir "uninstall-manifest-$state")
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  manifest="$home_dir/$manifest_relative"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  case $state in
    product) portable_sed_replace 's/"product": "SOP-GEO-001"/"product": "UNKNOWN"/' "$manifest" || return 1 ;;
    version) portable_sed_replace 's/"version": "0.9.0"/"version": "9.9.9"/' "$manifest" || return 1 ;;
    schema) portable_sed_replace 's/sop-geo-001-install-manifest-v1/unknown-schema/' "$manifest" || return 1 ;;
    missing-field) portable_sed_replace '/"engine_path":/d' "$manifest" || return 1 ;;
    duplicate-field) portable_sed_replace '/"launcher_path":/p' "$manifest" || return 1 ;;
    *) return 1 ;;
  esac
  invoke_uninstall_bundle "$bundle" "$home_dir" y "$stdout_file" "$stderr_file"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: installation manifest is invalid or unsupported.' || return 1
  assert_no_confirmation_prompt "$stderr_file" || return 1
  assert_managed_state "$home_dir" present present present present
}

test_manifest_path_cannot_redirect_deletion() {
  local case_dir home_dir bundle manifest outside stdout_file stderr_file status
  case_dir=$(new_case_dir uninstall-manifest-outside-path)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  manifest="$home_dir/$manifest_relative"
  outside="$case_dir/outside.keep"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  printf 'outside sentinel\n' > "$outside"
  portable_sed_replace \
    's#"launcher_path": ".local/bin/SOP-GEO-001"#"launcher_path": "../../outside.keep"#' \
    "$manifest" || return 1
  invoke_uninstall_bundle "$bundle" "$home_dir" y "$stdout_file" "$stderr_file"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: installation manifest is invalid or unsupported.' || return 1
  assert_no_confirmation_prompt "$stderr_file" || return 1
  assert_contains "$outside" 'outside sentinel' || return 1
  assert_managed_state "$home_dir" present present present present
}

test_uninstall_already_absent_is_idempotent() {
  local case_dir home_dir bundle fake_bin stdout_file stderr_file status
  case_dir=$(new_case_dir uninstall-already-absent)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/uninstall-bin"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  mkdir -p -- "$home_dir"
  copy_bundle "$bundle"
  prepare_uninstall_path "$fake_bin" none || return 1
  invoke_uninstall_bundle "$bundle" "$home_dir" '<EOF>' "$stdout_file" "$stderr_file" "$fake_bin"
  status=$?
  assert_status 0 "$status" || return 1
  assert_contains "$stdout_file" 'SUCCESS: SOP-GEO-001 is already uninstalled.' || return 1
  assert_no_confirmation_prompt "$stderr_file"
}

test_repeat_uninstall_is_idempotent() {
  local case_dir home_dir bundle fake_bin first_stdout first_stderr second_stdout second_stderr status
  case_dir=$(new_case_dir uninstall-repeat)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/uninstall-bin"
  first_stdout="$case_dir/first.stdout"
  first_stderr="$case_dir/first.stderr"
  second_stdout="$case_dir/second.stdout"
  second_stderr="$case_dir/second.stderr"
  mkdir -p -- "$home_dir/Lab_Project/results"
  printf 'analysis result sentinel\n' > "$home_dir/Lab_Project/results/keep.txt"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  invoke_uninstall_launcher "$home_dir" y "$first_stdout" "$first_stderr"
  status=$?
  assert_status 0 "$status" || return 1
  prepare_uninstall_path "$fake_bin" none || return 1
  invoke_uninstall_bundle "$bundle" "$home_dir" '<EOF>' \
    "$second_stdout" "$second_stderr" "$fake_bin"
  status=$?
  assert_status 0 "$status" || return 1
  assert_contains "$second_stdout" 'SUCCESS: SOP-GEO-001 is already uninstalled.' || return 1
  assert_no_confirmation_prompt "$second_stderr" || return 1
  assert_contains "$home_dir/Lab_Project/results/keep.txt" 'analysis result sentinel' || return 1
  assert_managed_state "$home_dir" absent absent absent absent
}

test_manifest_missing_with_residual_state_fails() {
  local state=$1
  local case_dir home_dir bundle stdout_file stderr_file status
  case_dir=$(new_case_dir "uninstall-residual-$state")
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  mkdir -p -- "$home_dir"
  copy_bundle "$bundle"
  case $state in
    launcher)
      mkdir -p -- "$home_dir/.local/bin"
      cp -- "$launcher_source" "$home_dir/$launcher_relative"
      chmod 755 "$home_dir/$launcher_relative"
      ;;
    product-root) mkdir -p -- "$home_dir/.local/share/SOP-GEO-001" ;;
    engine)
      mkdir -p -- "$(dirname -- "$home_dir/$engine_relative")"
      cp -- "$engine_source" "$home_dir/$engine_relative"
      ;;
    *) return 1 ;;
  esac
  invoke_uninstall_bundle "$bundle" "$home_dir" y "$stdout_file" "$stderr_file"
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: installed manifest is missing' || return 1
  assert_no_confirmation_prompt "$stderr_file"
}

test_uninstall_rm_failure_residuals() {
  local fail_at=$1
  local launcher_state=$2
  local engine_state=$3
  local uninstaller_state=$4
  local manifest_state=$5
  local case_dir home_dir bundle fake_bin stdout_file stderr_file counter real_rm real_rmdir status
  case_dir=$(new_case_dir "uninstall-rm-failure-$fail_at")
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/uninstall-bin"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  counter="$case_dir/rm.count"
  real_rm=$(command -v rm) || return 1
  real_rmdir=$(command -v rmdir) || return 1
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  prepare_rm_fault_path "$fake_bin" sha256sum || return 1
  (
    export FAKE_RM_COUNT_FILE="$counter"
    export FAKE_RM_FAIL_AT="$fail_at"
    export FAKE_REAL_RM="$real_rm"
    export FAKE_REAL_RMDIR="$real_rmdir"
    invoke_uninstall_launcher "$home_dir" y "$stdout_file" "$stderr_file" "$fake_bin"
  )
  status=$?
  assert_status 1 "$status" || return 1
  assert_contains "$stderr_file" 'ERROR: uninstall incomplete; could not remove installed file:' || return 1
  assert_contains "$stderr_file" 'Earlier managed files may already have been removed.' || return 1
  [[ $(< "$counter") -eq $fail_at ]] || fail_with 'uninstaller continued calling rm after the injected failure' || return 1
  assert_file "$home_dir/$uninstaller_relative" || return 1
  assert_file "$home_dir/$manifest_relative" || return 1
  [[ -d $home_dir/.local/share/SOP-GEO-001/releases/0.9.0 ]] || \
    fail_with 'file-removal failure unexpectedly entered directory cleanup'
}

test_uninstall_cleans_empty_directories_only() {
  local case_dir home_dir bundle stdout_file stderr_file status
  case_dir=$(new_case_dir uninstall-empty-directories)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  invoke_uninstall_launcher "$home_dir" y "$stdout_file" "$stderr_file"
  status=$?
  assert_status 0 "$status" || return 1
  assert_absent "$home_dir/.local/share/SOP-GEO-001" || return 1
  [[ -d $home_dir/.local/bin ]] || fail_with 'uninstaller removed shared ~/.local/bin' || return 1
  [[ -d $home_dir/.local/share ]] || fail_with 'uninstaller removed shared ~/.local/share' || return 1
  [[ -d $home_dir/.local ]] || fail_with 'uninstaller removed shared ~/.local' || return 1
  [[ -d $home_dir ]] || fail_with 'uninstaller removed HOME'
}

test_uninstall_retains_nonempty_directory() {
  local state=$1
  local case_dir home_dir bundle sentinel stdout_file stderr_file status
  case_dir=$(new_case_dir "uninstall-retained-$state")
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  case $state in
    unknown)
      sentinel="$home_dir/.local/share/SOP-GEO-001/unknown.keep"
      ;;
    sibling-version)
      sentinel="$home_dir/.local/share/SOP-GEO-001/releases/9.9.9/keep"
      mkdir -p -- "$(dirname -- "$sentinel")"
      ;;
    *) return 1 ;;
  esac
  printf 'sentinel\n' > "$sentinel"
  invoke_uninstall_launcher "$home_dir" y "$stdout_file" "$stderr_file"
  status=$?
  assert_status 0 "$status" || return 1
  assert_managed_state "$home_dir" absent absent absent absent || return 1
  assert_contains "$sentinel" 'sentinel' || return 1
  assert_contains "$stderr_file" 'NOTICE: retained non-empty directory:' || return 1
  assert_contains "$stdout_file" 'SUCCESS: SOP-GEO-001 0.9.0 uninstalled.'
}

test_uninstall_rmdir_failure_is_incomplete() {
  local case_dir home_dir bundle fake_bin stdout_file stderr_file real_rmdir status
  case_dir=$(new_case_dir uninstall-rmdir-failure)
  home_dir="$case_dir/home"
  bundle="$case_dir/bundle"
  fake_bin="$case_dir/uninstall-bin"
  stdout_file="$case_dir/uninstall.stdout"
  stderr_file="$case_dir/uninstall.stderr"
  real_rmdir=$(command -v rmdir) || return 1
  copy_bundle "$bundle"
  install_fresh "$case_dir" "$home_dir" "$bundle" || return 1
  prepare_rmdir_fault_path "$fake_bin" sha256sum || return 1
  (
    export FAKE_RMDIR_ALWAYS_FAIL=1
    export FAKE_REAL_RMDIR="$real_rmdir"
    invoke_uninstall_launcher "$home_dir" y "$stdout_file" "$stderr_file" "$fake_bin"
  )
  status=$?
  assert_status 1 "$status" || return 1
  assert_managed_state "$home_dir" absent absent absent absent || return 1
  [[ -d $home_dir/.local/share/SOP-GEO-001/releases/0.9.0 ]] || \
    fail_with 'expected empty release directory to remain after injected rmdir failure' || return 1
  [[ -d $home_dir/.local/share/SOP-GEO-001/releases ]] || \
    fail_with 'expected releases directory to remain after injected rmdir failure' || return 1
  [[ -d $home_dir/.local/share/SOP-GEO-001 ]] || \
    fail_with 'expected product root to remain after injected rmdir failure' || return 1
  assert_contains "$stderr_file" 'ERROR: uninstall incomplete; could not remove empty installed directory:' || return 1
  if grep -Fq 'SUCCESS:' "$stdout_file"; then
    fail_with 'rmdir failure emitted a false SUCCESS message'
    return 1
  fi
}

test_uninstaller_has_no_recursive_delete() {
  if grep -En -- 'rm[[:space:]]+(-[^[:space:]]*r|--recursive)|rm[[:space:]]+-rf|rm[[:space:]]+-fr' \
      "$uninstall_source" > "$test_root/recursive-delete.matches"; then
    fail_with 'uninstaller contains a recursive delete command'
    return 1
  fi
  return 0
}

test_default_runner_includes_stage2c_installation_suite() {
  grep -Fq 'run_current_source_acceptance_tests.sh' \
    "$repo_root/tests/run_all_offline_tests.sh" &&
    grep -Fq 'run_frozen_rc_platform_acceptance_tests.sh' \
      "$repo_root/tests/run_all_offline_tests.sh" &&
    grep -Fq 'run_linux_release_builder_tests.sh' \
      "$repo_root/tests/run_all_offline_tests.sh" || \
    fail_with 'full inventory runner does not execute all three authorities'
}

case $authority_mode in
  --source)
    record_case 'Stage 2C sources exist and current test entry points are snapshot-portable' test_stage2c_sources_exist
    ;;
  --builder)
    record_case 'release bundle builds offline' build_fixture_bundle
    ;;
  --rc)
    prepare_frozen_rc_bundle || {
      printf 'STATUS: FAIL\nERROR: %s\n' "$failure_detail" >&2
      exit 1
    }
    ;;
esac

if [[ $authority_mode == '--rc' && -n $bundle_root && -d $bundle_root ]]; then
  record_case 'release bundle has the exact user-facing inventory' test_bundle_exact_inventory
  record_case 'release bundle internal checksums verify' test_bundle_checksums
  record_case 'release bundle payloads preserve approved source bytes' test_bundle_payload_identity
  record_case 'VERSION generates launcher identity and aligns engine, manifest and bundle' \
    test_generated_launcher_and_version_contract
  record_case 'current product surfaces contain no previous version identity or engine entry point' \
    test_current_product_has_no_previous_identity
  record_case 'release manifest exactly matches the approved content' test_release_manifest_identity
  record_case 'tar asset inventory and external SHA-256 verify' test_archive_inventory_and_external_hash
  record_case 'installer rejects an unset HOME' test_install_home_unset
  record_case 'installer rejects an empty HOME' test_install_rejects_unsafe_home empty
  record_case 'installer rejects a relative HOME' test_install_rejects_unsafe_home relative
  record_case 'installer rejects root as HOME' test_install_rejects_unsafe_home root
  record_case 'installer rejects HOME containing a dot component' \
    test_install_rejects_unsafe_home dot
  record_case 'installer rejects HOME containing a dot-dot component' \
    test_install_rejects_unsafe_home dotdot
  record_case 'installer rejects a non-directory HOME' \
    test_install_rejects_unsafe_home not-directory
  record_case 'installer rejects a symlink HOME' test_install_rejects_unsafe_home symlink
  record_case 'installer remains within the Bash 3.2 and macOS utility syntax subset' \
    test_installer_bash_32_portability_contract
  record_case 'Darwin reaches the Rscript capability preflight' \
    test_darwin_reaches_rscript_capability_preflight
  record_case 'unknown operating systems are rejected explicitly' test_unknown_os_is_rejected
  record_case 'Darwin installs with shasum when sha256sum is absent' \
    test_darwin_shasum_fallback_installs
  record_case 'installer requires a SHA-256 backend before writing' \
    test_install_requires_checksum_backend_before_writes
  record_case 'installer preflights every command it actually uses' \
    test_install_requires_used_commands_before_writes
  record_case 'installer rejects an unwritable target before writing' \
    test_install_requires_writable_target_before_writes
  record_case 'installer requires Rscript before writing' test_install_requires_rscript_before_writes
  record_case 'installer rejects a changed release payload' test_install_rejects_changed_bundle
  record_case 'clean install preserves layout, modes and identities' test_clean_install_layout_modes_and_identity
  record_case 'installed --version and --help bypass a recording failing Rscript' \
    test_installed_static_fast_paths_bypass_failing_rscript
  record_case 'installed --version and --help succeed without Rscript' \
    test_installed_static_fast_paths_without_rscript
  record_case 'installed Doctor, GSE and nonexact static options still delegate to R' \
    test_installed_engine_routes_remain_delegated
  record_case 'installed manifest records fixed paths and hashes' test_install_manifest_contract
  record_case 'installer, manifest, uninstaller and tests share one four-file inventory' \
    test_managed_inventory_alignment
  record_case 'install preserves profiles, analysis data, R and sibling SOPs' test_install_does_not_modify_profiles_or_data
  record_case 'repeat install is verified and non-overwriting' test_repeat_install_is_idempotent
  record_case 'conflicting launcher stops before any write' test_conflicting_launcher_stops_before_writes
  record_case 'conflicting engine stops before any write' test_conflicting_engine_stops_before_writes
  record_case 'conflicting uninstaller stops before any write' test_conflicting_uninstaller_stops_before_writes
  record_case 'conflicting install manifest stops before any write' test_conflicting_manifest_stops_before_writes
  record_case 'symlink destination is rejected without following it' test_symlink_destination_is_rejected
  record_case 'installer rejects symlinked ~/.local' \
    test_install_rejects_parent_symlink_component local '.local'
  record_case 'installer rejects symlinked ~/.local/bin' \
    test_install_rejects_parent_symlink_component bin '.local/bin'
  record_case 'installer rejects symlinked ~/.local/share' \
    test_install_rejects_parent_symlink_component share '.local/share'
  record_case 'installer rejects a symlinked product root' \
    test_install_rejects_parent_symlink_component product '.local/share/SOP-GEO-001'
  record_case 'installer rejects a symlinked releases root' \
    test_install_rejects_parent_symlink_component releases '.local/share/SOP-GEO-001/releases'
  record_case 'installer rejects a symlinked release directory' \
    test_install_rejects_parent_symlink_component release '.local/share/SOP-GEO-001/releases/0.9.0'
  record_case 'negative uninstall confirmation preserves installation' test_cancelled_uninstall_preserves_installation
  record_case 'EOF uninstall confirmation preserves installation' test_eof_uninstall_preserves_installation
  record_case 'confirmed uninstall removes only SOP program files' test_confirmed_uninstall_removes_only_program
  record_case 'uninstall works after engine and Rscript are absent' test_uninstall_works_without_engine_or_rscript
  record_case 'installed-file hash mismatch blocks every deletion' test_uninstall_hash_mismatch_stops_before_delete
  record_case 'fallback uninstaller detects changed installed uninstaller' test_changed_uninstaller_detected_by_fallback
  record_case 'malformed install manifest blocks every deletion' test_malformed_manifest_stops_before_delete
  record_case 'bundle uninstaller recovers from missing launcher' test_emergency_bundle_uninstaller_without_launcher
  record_case 'sha256sum-only PATH supports confirmed uninstall' \
    test_uninstall_checksum_backend_success sha256sum
  record_case 'shasum-only PATH supports confirmed uninstall' \
    test_uninstall_checksum_backend_success shasum
  record_case 'sha256sum detects mismatch before confirmation or deletion' \
    test_uninstall_checksum_mismatch_backend sha256sum
  record_case 'shasum detects mismatch before confirmation or deletion' \
    test_uninstall_checksum_mismatch_backend shasum
  record_case 'missing checksum backends stop before confirmation or deletion' \
    test_uninstall_requires_checksum_backend
  record_case 'missing awk stops before confirmation or deletion' \
    test_uninstall_requires_external_command awk
  record_case 'missing cmp stops before confirmation or deletion' \
    test_uninstall_requires_external_command cmp
  record_case 'missing rmdir stops before confirmation or deletion' \
    test_uninstall_requires_external_command rmdir
  record_case 'empty HOME is rejected before confirmation or deletion' \
    test_uninstall_rejects_unsafe_home empty
  record_case 'relative HOME is rejected before confirmation or deletion' \
    test_uninstall_rejects_unsafe_home relative
  record_case 'root HOME is rejected before confirmation or deletion' \
    test_uninstall_rejects_unsafe_home root
  record_case 'HOME containing a dot component is rejected before deletion' \
    test_uninstall_rejects_unsafe_home dot
  record_case 'HOME containing a dot-dot component is rejected before deletion' \
    test_uninstall_rejects_unsafe_home dotdot
  record_case 'non-directory HOME is rejected before confirmation or deletion' \
    test_uninstall_rejects_unsafe_home not-directory
  record_case 'symlink HOME is rejected before confirmation or deletion' \
    test_uninstall_rejects_unsafe_home symlink
  record_case 'symlinked ~/.local is rejected before confirmation or deletion' \
    test_uninstall_rejects_parent_symlink_component local '.local'
  record_case 'symlinked ~/.local/bin is rejected before confirmation or deletion' \
    test_uninstall_rejects_parent_symlink_component bin '.local/bin'
  record_case 'symlinked ~/.local/share is rejected before confirmation or deletion' \
    test_uninstall_rejects_parent_symlink_component share '.local/share'
  record_case 'symlinked product root is rejected before confirmation or deletion' \
    test_uninstall_rejects_parent_symlink_component product '.local/share/SOP-GEO-001'
  record_case 'symlinked releases root is rejected before confirmation or deletion' \
    test_uninstall_rejects_parent_symlink_component releases '.local/share/SOP-GEO-001/releases'
  record_case 'symlinked release directory is rejected before confirmation or deletion' \
    test_uninstall_rejects_parent_symlink_component release '.local/share/SOP-GEO-001/releases/0.9.0'
  record_case 'bundle-copy uninstaller rejects installed uninstaller symlink' \
    test_bundle_uninstaller_rejects_installed_uninstaller_symlink
  record_case 'missing launcher remains recoverable through bundle uninstaller' \
    test_uninstall_missing_managed_matrix launcher launcher
  record_case 'missing engine remains recoverable through bundle uninstaller' \
    test_uninstall_missing_managed_matrix engine engine
  record_case 'missing installed uninstaller remains recoverable through bundle copy' \
    test_uninstall_missing_managed_matrix uninstaller uninstaller
  record_case 'missing launcher and engine remain recoverable' \
    test_uninstall_missing_managed_matrix launcher-engine 'launcher engine'
  record_case 'missing launcher and installed uninstaller remain recoverable' \
    test_uninstall_missing_managed_matrix launcher-uninstaller 'launcher uninstaller'
  record_case 'missing engine and installed uninstaller remain recoverable' \
    test_uninstall_missing_managed_matrix engine-uninstaller 'engine uninstaller'
  record_case 'all three missing managed files remain recoverable' \
    test_uninstall_missing_managed_matrix all 'launcher engine uninstaller'
  record_case 'tampered launcher stops before confirmation and every deletion' \
    test_uninstall_tampered_managed_file launcher
  record_case 'tampered engine stops before confirmation and every deletion' \
    test_uninstall_tampered_managed_file engine
  record_case 'tampered installed uninstaller stops bundle-copy deletion' \
    test_uninstall_tampered_managed_file uninstaller
  record_case 'missing manifest with managed artifacts is an incomplete state' \
    test_uninstall_missing_manifest_is_incomplete
  record_case 'unknown manifest product stops every deletion' \
    test_uninstall_rejects_manifest_state product
  record_case 'unknown manifest version stops every deletion' \
    test_uninstall_rejects_manifest_state version
  record_case 'unknown manifest schema stops every deletion' \
    test_uninstall_rejects_manifest_state schema
  record_case 'missing required manifest field stops every deletion' \
    test_uninstall_rejects_manifest_state missing-field
  record_case 'duplicate required manifest field stops every deletion' \
    test_uninstall_rejects_manifest_state duplicate-field
  record_case 'manifest paths cannot redirect deletion outside the fixed installation' \
    test_manifest_path_cannot_redirect_deletion
  record_case 'fully absent installation is a narrow idempotent success' \
    test_uninstall_already_absent_is_idempotent
  record_case 'a second uninstall is idempotent and preserves analysis results' \
    test_repeat_uninstall_is_idempotent
  record_case 'manifest-free launcher residue is not already uninstalled' \
    test_manifest_missing_with_residual_state_fails launcher
  record_case 'manifest-free product-root residue is not already uninstalled' \
    test_manifest_missing_with_residual_state_fails product-root
  record_case 'manifest-free engine residue is not already uninstalled' \
    test_manifest_missing_with_residual_state_fails engine
  record_case 'first rm failure leaves every managed file and stops' \
    test_uninstall_rm_failure_residuals 1 present present present present
  record_case 'second rm failure leaves engine, uninstaller and manifest' \
    test_uninstall_rm_failure_residuals 2 absent present present present
  record_case 'third rm failure leaves installed uninstaller and manifest' \
    test_uninstall_rm_failure_residuals 3 absent absent present present
  record_case 'fourth rm failure leaves only the install manifest' \
    test_uninstall_rm_failure_residuals 4 absent absent absent present
  record_case 'confirmed uninstall removes empty product directories only' \
    test_uninstall_cleans_empty_directories_only
  record_case 'unknown product sentinel is retained with NOTICE' \
    test_uninstall_retains_nonempty_directory unknown
  record_case 'sibling version is retained with NOTICE' \
    test_uninstall_retains_nonempty_directory sibling-version
  record_case 'empty-directory rmdir failure prevents false SUCCESS' \
    test_uninstall_rmdir_failure_is_incomplete
fi
if [[ $authority_mode == '--builder' && -n $bundle_root && -d $bundle_root ]]; then
  record_case 'release tar asset is reproducible' test_reproducible_archive
fi
if [[ $authority_mode == '--source' ]]; then
  record_case 'uninstaller remains within Bash 3.2 and macOS utility syntax subset' \
    test_uninstaller_bash_32_portability_contract
  record_case 'uninstaller contains no recursive deletion' test_uninstaller_has_no_recursive_delete
  record_case 'default offline runner includes Stage 2C suite' test_default_runner_includes_stage2c_installation_suite
fi

if [[ $case_index -ne $expected_count ]]; then
  printf 'ERROR: %s installation denominator is %d, expected %d\n' \
    "$authority_name" "$case_index" "$expected_count" >&2
  exit 1
fi
printf '\nInstallation contracts (%s): %d/%d passed\n' \
  "$authority_name" "$pass_count" "$case_index"

if [[ $fail_count -ne 0 ]]; then
  exit 1
fi
