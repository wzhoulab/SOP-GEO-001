#!/usr/bin/env bash

# User-space installer for one fixed SOP-GEO-001 release bundle.
# This script deploys program files only. It never installs R, edits shell
# profiles, selects another engine version or touches analysis data.

set -uo pipefail

product='SOP-GEO-001'
version='0.9.0'
bundle_engine_relative='engine/SOP_GEO_001_v0.9.0.R'
installed_engine_relative='.local/share/SOP-GEO-001/releases/0.9.0/SOP_GEO_001_v0.9.0.R'
installed_launcher_relative='.local/bin/SOP-GEO-001'
installed_uninstaller_relative='.local/share/SOP-GEO-001/uninstall.sh'
installed_manifest_relative='.local/share/SOP-GEO-001/INSTALL_MANIFEST.json'

error_exit() {
  local status=$1
  shift
  printf 'ERROR: %s\n' "$*" >&2
  exit "$status"
}

if ((BASH_VERSINFO[0] < 3 ||
    (BASH_VERSINFO[0] == 3 && BASH_VERSINFO[1] < 2))); then
  error_exit 2 'SOP-GEO-001 requires Bash 3.2 or newer.'
fi

validate_home() {
  if [[ -z ${HOME:-} ]]; then
    error_exit 2 'HOME is unset or empty; SOP-GEO-001 cannot resolve its user-level installation paths.'
  fi
  case $HOME in
    /*) ;;
    *) error_exit 2 'HOME must be an absolute directory without dot or dot-dot path components.' ;;
  esac
  case $HOME in
    /|//*|*/|*//*|*/./*|*/../*|*/.|*/..|*$'\n'*|*$'\r'*|*$'\t'*)
      error_exit 2 'HOME must be a safe absolute directory and cannot be / or contain unsafe path components.'
      ;;
  esac
  if [[ -L $HOME || ! -d $HOME ]]; then
    error_exit 2 'HOME must be an existing non-symlink directory.'
  fi
  if [[ ! -r $HOME || ! -w $HOME || ! -x $HOME ]]; then
    error_exit 2 'HOME must be a readable, writable and searchable directory.'
  fi
}

validate_home

if ! command -v uname >/dev/null 2>&1; then
  error_exit 127 'required install command was not found on PATH: uname'
fi
operating_system=$(uname -s 2>/dev/null) || \
  error_exit 2 'could not determine the operating system with uname -s.'
case $operating_system in
  Linux|Darwin) ;;
  *) error_exit 2 "unsupported operating system: ${operating_system:-unknown}" ;;
esac

for command_name in awk bash chmod cp dirname env grep mkdir mktemp mv rm; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    error_exit 127 "required install command was not found on PATH: $command_name"
  fi
done

if command -v sha256sum >/dev/null 2>&1; then
  checksum_backend='sha256sum'
elif command -v shasum >/dev/null 2>&1; then
  checksum_backend='shasum'
else
  error_exit 127 'neither sha256sum nor shasum was found on PATH.'
fi

if ! command -v Rscript >/dev/null 2>&1; then
  printf '%s\n' \
    'ERROR: Rscript was not found on PATH.' \
    'Install R and make Rscript available on PATH, then retry.' >&2
  exit 127
fi

sha256_file() {
  local path=$1
  local output
  case $checksum_backend in
    sha256sum) output=$(sha256sum "$path") || return 1 ;;
    shasum) output=$(shasum -a 256 "$path") || return 1 ;;
  esac
  printf '%s\n' "${output%% *}"
}

verify_sha256_manifest() {
  local directory=$1
  case $checksum_backend in
    sha256sum) (cd "$directory" && sha256sum -c SHA256SUMS) ;;
    shasum) (cd "$directory" && shasum -a 256 -c SHA256SUMS) ;;
  esac
}

script_dir=$(CDPATH= cd "$(dirname "${BASH_SOURCE[0]}")" && pwd) || \
  error_exit 1 'could not resolve the release-bundle directory.'

launcher_source="$script_dir/bin/SOP-GEO-001"
engine_source="$script_dir/$bundle_engine_relative"
uninstaller_source="$script_dir/uninstall.sh"
release_manifest="$script_dir/RELEASE_MANIFEST.json"
checksum_manifest="$script_dir/SHA256SUMS"

required_files=(
  "$script_dir/install.sh"
  "$uninstaller_source"
  "$launcher_source"
  "$engine_source"
  "$release_manifest"
  "$checksum_manifest"
)

for required_file in "${required_files[@]}"; do
  if [[ ! -f $required_file || -L $required_file || ! -r $required_file ]]; then
    error_exit 1 "release bundle contains a missing, unreadable or unsafe file: ${required_file#"$script_dir/"}"
  fi
done

expected_checksum_paths=$'RELEASE_MANIFEST.json\nbin/SOP-GEO-001\nengine/SOP_GEO_001_v0.9.0.R\ninstall.sh\nuninstall.sh'
observed_checksum_paths=$(awk '{print $2}' "$checksum_manifest" 2>/dev/null) || \
  error_exit 1 'release bundle checksum manifest could not be read.'
if [[ $observed_checksum_paths != "$expected_checksum_paths" ]]; then
  error_exit 1 'release bundle checksum manifest has an unexpected inventory.'
fi

if ! verify_sha256_manifest "$script_dir" >/dev/null 2>&1; then
  error_exit 1 'release bundle integrity verification failed.'
fi

if ! grep -Fqx '  "schema_version": "sop-geo-001-release-manifest-v1",' "$release_manifest" ||
   ! grep -Fqx '  "product": "SOP-GEO-001",' "$release_manifest" ||
   ! grep -Fqx '  "version": "0.9.0",' "$release_manifest"; then
  error_exit 1 'release manifest identity is invalid or unsupported.'
fi

launcher_sha=$(sha256_file "$launcher_source") || error_exit 1 'could not hash the bundled launcher.'
engine_sha=$(sha256_file "$engine_source") || error_exit 1 'could not hash the bundled engine.'
uninstaller_sha=$(sha256_file "$uninstaller_source") || error_exit 1 'could not hash the bundled uninstaller.'

launcher_destination="$HOME/$installed_launcher_relative"
engine_destination="$HOME/$installed_engine_relative"
uninstaller_destination="$HOME/$installed_uninstaller_relative"
manifest_destination="$HOME/$installed_manifest_relative"
product_root="$HOME/.local/share/SOP-GEO-001"
release_root="$HOME/.local/share/SOP-GEO-001/releases/0.9.0"
user_bin="$HOME/.local/bin"

validate_managed_file_path() {
  local path=$1
  local expected_relative=$2
  case $expected_relative in
    ''|.|..|/*|//*|*/|*//*|./*|../*|*/./*|*/../*|*/.|*/..|*$'\n'*|*$'\r'*|*$'\t'*)
      error_exit 1 "compiled installation path is unsafe: $expected_relative"
      ;;
  esac
  if [[ $path != "$HOME/$expected_relative" ]]; then
    error_exit 1 "installation path escaped HOME: $path"
  fi
}

validate_installation_paths() {
  local directory_path
  for directory_path in \
      "$HOME" \
      "$HOME/.local" \
      "$user_bin" \
      "$HOME/.local/share" \
      "$product_root" \
      "$HOME/.local/share/SOP-GEO-001/releases" \
      "$release_root"; do
    if [[ -L $directory_path ]]; then
      error_exit 1 "unsafe symlink in installation target path: $directory_path"
    fi
    if [[ -e $directory_path && ! -d $directory_path ]]; then
      error_exit 1 "installation target path is not a directory: $directory_path"
    fi
    if [[ -e $directory_path &&
          (! -r $directory_path || ! -w $directory_path || ! -x $directory_path) ]]; then
      error_exit 1 "installation target directory is not readable, writable and searchable: $directory_path"
    fi
  done
}

validate_managed_file_path "$launcher_destination" "$installed_launcher_relative"
validate_managed_file_path "$engine_destination" "$installed_engine_relative"
validate_managed_file_path "$uninstaller_destination" "$installed_uninstaller_relative"
validate_managed_file_path "$manifest_destination" "$installed_manifest_relative"
validate_installation_paths

manifest_work=$(mktemp "${TMPDIR:-/tmp}/sop-geo-001-install-manifest.XXXXXX") || \
  error_exit 1 'could not create a temporary installation manifest.'
publish_temporary=''
cleanup() {
  rm -f "$manifest_work"
  if [[ -n $publish_temporary ]]; then
    rm -f "$publish_temporary"
  fi
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

printf '%s\n' \
  '{' \
  '  "schema_version": "sop-geo-001-install-manifest-v1",' \
  '  "product": "SOP-GEO-001",' \
  '  "version": "0.9.0",' \
  '  "install_scope": "user",' \
  '  "launcher_path": ".local/bin/SOP-GEO-001",' \
  "  \"launcher_sha256\": \"$launcher_sha\"," \
  '  "engine_path": ".local/share/SOP-GEO-001/releases/0.9.0/SOP_GEO_001_v0.9.0.R",' \
  "  \"engine_sha256\": \"$engine_sha\"," \
  '  "uninstaller_path": ".local/share/SOP-GEO-001/uninstall.sh",' \
  "  \"uninstaller_sha256\": \"$uninstaller_sha\"" \
  '}' > "$manifest_work" || error_exit 1 'could not render the installation manifest.'
chmod 644 "$manifest_work" || error_exit 1 'could not set the installation-manifest mode.'
manifest_sha=$(sha256_file "$manifest_work") || error_exit 1 'could not hash the installation manifest.'

all_present=1
check_destination() {
  local destination=$1
  local expected_sha=$2
  local actual_sha
  if [[ -e $destination || -L $destination ]]; then
    if [[ ! -f $destination || -L $destination || ! -r $destination ]]; then
      error_exit 1 "existing installation path is not a regular non-symlink file: $destination"
    fi
    actual_sha=$(sha256_file "$destination") || \
      error_exit 1 "could not hash existing installation file: $destination"
    if [[ $actual_sha != "$expected_sha" ]]; then
      error_exit 1 "existing installation file has different content: $destination"
    fi
  else
    all_present=0
  fi
}

# Complete the entire conflict preflight before creating a destination.
check_destination "$launcher_destination" "$launcher_sha"
check_destination "$engine_destination" "$engine_sha"
check_destination "$uninstaller_destination" "$uninstaller_sha"
check_destination "$manifest_destination" "$manifest_sha"

mkdir -p "$user_bin" "$release_root" || \
  error_exit 1 'could not create the user-level installation directories.'
validate_installation_paths

publish_file() {
  local source=$1
  local destination=$2
  local mode=$3
  local expected_sha=$4
  local expected_relative=$5
  local destination_parent actual_sha

  validate_installation_paths
  validate_managed_file_path "$destination" "$expected_relative"
  if [[ -e $destination || -L $destination ]]; then
    if [[ ! -f $destination || -L $destination || ! -r $destination ]]; then
      error_exit 1 "existing installation path is not a regular non-symlink file: $destination"
    fi
    actual_sha=$(sha256_file "$destination") || \
      error_exit 1 "could not hash existing installation file: $destination"
    if [[ $actual_sha != "$expected_sha" ]]; then
      error_exit 1 "existing installation file has different content: $destination"
    fi
    return 0
  fi

  destination_parent=$(dirname "$destination")
  publish_temporary=$(mktemp "$destination_parent/.sop-geo-001-install.XXXXXX") || \
    error_exit 1 "could not stage installation file: $destination"
  cp "$source" "$publish_temporary" || \
    error_exit 1 "could not stage installation file: $destination"
  chmod "$mode" "$publish_temporary" || \
    error_exit 1 "could not set installation-file mode: $destination"
  actual_sha=$(sha256_file "$publish_temporary") || \
    error_exit 1 "could not verify staged installation file: $destination"
  if [[ $actual_sha != "$expected_sha" ]]; then
    error_exit 1 "staged installation file failed identity verification: $destination"
  fi
  mv -n "$publish_temporary" "$destination" || \
    error_exit 1 "could not publish installation file: $destination"
  if [[ -e $publish_temporary ]]; then
    error_exit 1 "installation destination appeared during publication: $destination"
  fi
  publish_temporary=''
}

# Publish the command last so an interrupted install does not expose a launcher
# before its engine, uninstaller and manifest are present.
publish_file "$engine_source" "$engine_destination" 644 "$engine_sha" "$installed_engine_relative"
publish_file "$uninstaller_source" "$uninstaller_destination" 755 "$uninstaller_sha" "$installed_uninstaller_relative"
publish_file "$manifest_work" "$manifest_destination" 644 "$manifest_sha" "$installed_manifest_relative"
publish_file "$launcher_source" "$launcher_destination" 755 "$launcher_sha" "$installed_launcher_relative"

validate_installation_paths
check_destination "$launcher_destination" "$launcher_sha"
check_destination "$engine_destination" "$engine_sha"
check_destination "$uninstaller_destination" "$uninstaller_sha"
check_destination "$manifest_destination" "$manifest_sha"

version_stdout=$("$launcher_destination" --version 2>&1)
version_status=$?
if [[ $version_status -ne 0 || $version_stdout != 'SOP-GEO-001 0.9.0' ]]; then
  error_exit 1 'installed launcher self-check failed; installed files were retained for diagnosis or verified reinstall.'
fi

if [[ $all_present -eq 1 ]]; then
  printf 'SUCCESS: SOP-GEO-001 0.9.0 is already installed and verified.\n'
else
  printf 'SUCCESS: SOP-GEO-001 0.9.0 installed.\n'
fi
printf 'Command: %s\n' "$launcher_destination"

case :${PATH:-}: in
  *:"$user_bin":*) ;;
  *)
    printf '%s\n' \
      'NOTICE: ~/.local/bin is not currently on PATH.' \
      "For this shell, run: export PATH=\"$user_bin:\$PATH\"" >&2
    ;;
esac
