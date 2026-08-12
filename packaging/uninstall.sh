#!/usr/bin/env bash

# Safe user-space uninstaller for SOP-GEO-001 0.9.0. Paths are fixed by
# this script; the manifest supplies identities but never arbitrary deletion
# targets. Analysis data, R and other software are outside this script's scope.

set -uo pipefail

product='SOP-GEO-001'
version='0.9.0'
installed_launcher_relative='.local/bin/SOP-GEO-001'
installed_engine_relative='.local/share/SOP-GEO-001/releases/0.9.0/SOP_GEO_001_v0.9.0.R'
installed_uninstaller_relative='.local/share/SOP-GEO-001/uninstall.sh'
installed_manifest_relative='.local/share/SOP-GEO-001/INSTALL_MANIFEST.json'

error_exit() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

status_error_exit() {
  local status=$1
  shift
  printf 'ERROR: %s\n' "$*" >&2
  exit "$status"
}

incomplete_exit() {
  printf 'ERROR: uninstall incomplete; %s\n' "$*" >&2
  printf 'Earlier managed files may already have been removed.\n' >&2
  exit 1
}

if ((BASH_VERSINFO[0] < 3 ||
    (BASH_VERSINFO[0] == 3 && BASH_VERSINFO[1] < 2))); then
  status_error_exit 2 'SOP-GEO-001 requires Bash 3.2 or newer.'
fi

validate_home() {
  if [[ -z ${HOME:-} ]]; then
    status_error_exit 2 'HOME is unset or empty; SOP-GEO-001 cannot resolve its installed files.'
  fi
  case $HOME in
    /*) ;;
    *) status_error_exit 2 'HOME must be an absolute directory without dot or dot-dot path components.' ;;
  esac
  case $HOME in
    /|//*|*/|*//*|*/./*|*/../*|*/.|*/..|*$'\n'*|*$'\r'*|*$'\t'*)
      status_error_exit 2 'HOME must be a safe absolute directory and cannot be / or contain unsafe path components.'
      ;;
  esac
  if [[ -L $HOME || ! -d $HOME ]]; then
    status_error_exit 2 'HOME must be an existing non-symlink directory.'
  fi
  if [[ ! -r $HOME || ! -w $HOME || ! -x $HOME ]]; then
    status_error_exit 2 'HOME must be a readable, writable and searchable directory.'
  fi
}

validate_home

launcher="$HOME/$installed_launcher_relative"
engine="$HOME/$installed_engine_relative"
installed_uninstaller="$HOME/$installed_uninstaller_relative"
manifest="$HOME/$installed_manifest_relative"
release_dir="$HOME/.local/share/SOP-GEO-001/releases/0.9.0"
releases_dir="$HOME/.local/share/SOP-GEO-001/releases"
product_root="$HOME/.local/share/SOP-GEO-001"

validate_managed_file_path() {
  local path=$1
  local expected_relative=$2
  case $expected_relative in
    ''|.|..|/*|//*|*/|*//*|./*|../*|*/./*|*/../*|*/.|*/..|*$'\n'*|*$'\r'*|*$'\t'*)
      error_exit "compiled installed path is unsafe: $expected_relative"
      ;;
  esac
  if [[ $path != "$HOME/$expected_relative" ]]; then
    error_exit "installed path escaped HOME: $path"
  fi
}

validate_installation_paths() {
  local directory_path
  for directory_path in \
      "$HOME" \
      "$HOME/.local" \
      "$HOME/.local/bin" \
      "$HOME/.local/share" \
      "$product_root" \
      "$releases_dir" \
      "$release_dir"; do
    if [[ -L $directory_path ]]; then
      error_exit "unsafe symlink in installed path: $directory_path"
    fi
    if [[ -e $directory_path && ! -d $directory_path ]]; then
      error_exit "installed path component is not a directory: $directory_path"
    fi
    if [[ -e $directory_path &&
          (! -r $directory_path || ! -w $directory_path || ! -x $directory_path) ]]; then
      error_exit "installed directory is not readable, writable and searchable: $directory_path"
    fi
  done
}

validate_managed_file_path "$launcher" "$installed_launcher_relative"
validate_managed_file_path "$engine" "$installed_engine_relative"
validate_managed_file_path "$installed_uninstaller" "$installed_uninstaller_relative"
validate_managed_file_path "$manifest" "$installed_manifest_relative"
validate_installation_paths

# Narrow idempotence is allowed only when neither entry point into the
# installation remains. Any product-root or launcher residue still requires a
# valid manifest and is treated as an unknown or incomplete state.
if [[ ! -e $launcher && ! -L $launcher &&
      ! -e $product_root && ! -L $product_root ]]; then
  printf 'SUCCESS: SOP-GEO-001 0.9.0 is already uninstalled.\n'
  exit 0
fi

for command_name in ls rm rmdir; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    status_error_exit 127 "required uninstall command was not found on PATH: $command_name"
  fi
done

if command -v sha256sum >/dev/null 2>&1; then
  checksum_backend='sha256sum'
elif command -v shasum >/dev/null 2>&1; then
  checksum_backend='shasum'
else
  status_error_exit 127 'neither sha256sum nor shasum was found on PATH.'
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

manifest_value() {
  local key=$1
  local line regex value=''
  local count=0
  regex="^[[:space:]]*\"${key}\"[[:space:]]*:[[:space:]]*\"([^\"]*)\"[[:space:]]*,?[[:space:]]*$"
  while IFS= read -r line || [[ -n $line ]]; do
    if [[ $line =~ $regex ]]; then
      count=$((count + 1))
      value=${BASH_REMATCH[1]}
    fi
  done < "$manifest"
  if [[ $count -ne 1 ]]; then
    return 1
  fi
  printf '%s\n' "$value"
}

require_manifest_value() {
  local key=$1
  local expected=$2
  local observed
  observed=$(manifest_value "$key") || \
    error_exit 'installation manifest is invalid or unsupported.'
  if [[ $observed != "$expected" ]]; then
    error_exit 'installation manifest is invalid or unsupported.'
  fi
}

verify_installed_file() {
  local path=$1
  local expected_sha=$2
  local actual_sha
  if [[ ! -e $path && ! -L $path ]]; then
    return 0
  fi
  if [[ ! -f $path || -L $path || ! -r $path ]]; then
    error_exit "installed file is not a regular non-symlink file: $path"
  fi
  actual_sha=$(sha256_file "$path") || error_exit "could not hash installed file: $path"
  if [[ $actual_sha != "$expected_sha" ]]; then
    error_exit "installed file identity does not match the installation manifest: $path"
  fi
}

verify_installation_state() {
  local launcher_sha engine_sha uninstaller_sha expected_sha

  if [[ ! -f $manifest || -L $manifest || ! -r $manifest ]]; then
    error_exit "installed manifest is missing, unreadable or unsafe: $manifest"
  fi

  require_manifest_value schema_version 'sop-geo-001-install-manifest-v1'
  require_manifest_value product 'SOP-GEO-001'
  require_manifest_value version '0.9.0'
  require_manifest_value install_scope 'user'
  require_manifest_value launcher_path '.local/bin/SOP-GEO-001'
  require_manifest_value engine_path '.local/share/SOP-GEO-001/releases/0.9.0/SOP_GEO_001_v0.9.0.R'
  require_manifest_value uninstaller_path '.local/share/SOP-GEO-001/uninstall.sh'

  launcher_sha=$(manifest_value launcher_sha256) || \
    error_exit 'installation manifest is invalid or unsupported.'
  engine_sha=$(manifest_value engine_sha256) || \
    error_exit 'installation manifest is invalid or unsupported.'
  uninstaller_sha=$(manifest_value uninstaller_sha256) || \
    error_exit 'installation manifest is invalid or unsupported.'

  for expected_sha in "$launcher_sha" "$engine_sha" "$uninstaller_sha"; do
    if [[ ! $expected_sha =~ ^[0-9a-f]{64}$ ]]; then
      error_exit 'installation manifest is invalid or unsupported.'
    fi
  done

  verify_installed_file "$launcher" "$launcher_sha"
  verify_installed_file "$engine" "$engine_sha"
  verify_installed_file "$installed_uninstaller" "$uninstaller_sha"
}

# Verify every existing program file before prompting or deleting anything. A
# missing managed file is treated as already removed so the matching bundle
# copy can recover a partially damaged installation.
verify_installation_state

printf 'This will uninstall SOP-GEO-001 v0.9.0.\n' >&2
printf 'Analysis data under ~/Lab_Project will not be removed.\n' >&2
printf 'Continue? [y/N] ' >&2
answer=''
IFS= read -r answer || answer=''
case $answer in
  y|Y|yes|YES) ;;
  *)
    printf 'Uninstall cancelled.\n'
    exit 0
    ;;
esac

# Recheck fixed path components, manifest identity and all remaining managed
# files after confirmation and immediately before the first deletion.
validate_installation_paths
verify_installation_state

remove_known_file() {
  local path=$1
  validate_installation_paths
  if [[ ! -e $path && ! -L $path ]]; then
    return 0
  fi
  if [[ ! -f $path || -L $path ]]; then
    incomplete_exit "installed file became unsafe: $path"
  fi
  rm -f "$path" || incomplete_exit "could not remove installed file: $path"
}

cleanup_known_directory() {
  local path=$1
  local directory_entries
  local ls_status
  validate_installation_paths
  if [[ ! -e $path && ! -L $path ]]; then
    return 0
  fi
  if [[ -L $path || ! -d $path ]]; then
    incomplete_exit "installed directory became unsafe: $path"
  fi
  if rmdir "$path" 2>/dev/null; then
    return 0
  fi
  if [[ ! -e $path && ! -L $path ]]; then
    return 0
  fi
  if [[ -L $path || ! -d $path ]]; then
    incomplete_exit "installed directory became unsafe: $path"
  fi
  directory_entries=$(ls -A "$path" 2>/dev/null)
  ls_status=$?
  if [[ $ls_status -ne 0 ]]; then
    incomplete_exit "could not inspect retained installed directory: $path"
  fi
  if [[ -n $directory_entries ]]; then
    printf 'NOTICE: retained non-empty directory: %s\n' "$path" >&2
    return 0
  fi
  incomplete_exit "could not remove empty installed directory: $path"
}

# Keep this fixed order. A failed file removal stops immediately without
# deleting later files and without attempting a misleading rollback.
for managed_file in "$launcher" "$engine" "$installed_uninstaller" "$manifest"; do
  # The manifest remains until last; before each removal, revalidate every
  # remaining managed identity and every fixed parent path.
  validate_installation_paths
  verify_installation_state
  remove_known_file "$managed_file"
done

# Only exact known SOP directories are considered. Empty directories are
# removed; non-empty directories are retained with an explicit notice.
cleanup_known_directory "$release_dir"
cleanup_known_directory "$releases_dir"
cleanup_known_directory "$product_root"

printf 'SUCCESS: SOP-GEO-001 0.9.0 uninstalled.\n'
