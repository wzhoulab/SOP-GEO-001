#!/usr/bin/env bash

# Safe user-space uninstaller for SOP-GEO-001 0.7.0-dev. Paths are fixed by
# this script; the manifest supplies identities but never arbitrary deletion
# targets. Analysis data, R and other software are outside this script's scope.

set -uo pipefail

product='SOP-GEO-001'
version='0.7.0-dev'

error_exit() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

if [[ -z ${HOME:-} ]]; then
  printf 'ERROR: HOME is unset or empty; SOP-GEO-001 cannot resolve its installed files.\n' >&2
  exit 2
fi

if ! command -v sha256sum >/dev/null 2>&1; then
  printf 'ERROR: sha256sum was not found on PATH.\n' >&2
  exit 127
fi

launcher="$HOME/.local/bin/SOP-GEO-001"
engine="$HOME/.local/share/SOP-GEO-001/releases/0.7.0-dev/SOP_GEO_001_v0.7.0-dev.R"
installed_uninstaller="$HOME/.local/share/SOP-GEO-001/uninstall.sh"
manifest="$HOME/.local/share/SOP-GEO-001/INSTALL_MANIFEST.json"
release_dir="$HOME/.local/share/SOP-GEO-001/releases/0.7.0-dev"
releases_dir="$HOME/.local/share/SOP-GEO-001/releases"
product_root="$HOME/.local/share/SOP-GEO-001"

if [[ ! -f $manifest || -L $manifest || ! -r $manifest ]]; then
  error_exit "installed manifest is missing, unreadable or unsafe: $manifest"
fi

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

require_manifest_value schema_version 'sop-geo-001-install-manifest-v1'
require_manifest_value product 'SOP-GEO-001'
require_manifest_value version '0.7.0-dev'
require_manifest_value install_scope 'user'
require_manifest_value launcher_path '.local/bin/SOP-GEO-001'
require_manifest_value engine_path '.local/share/SOP-GEO-001/releases/0.7.0-dev/SOP_GEO_001_v0.7.0-dev.R'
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
  actual_sha=$(sha256sum -- "$path") || error_exit "could not hash installed file: $path"
  actual_sha=${actual_sha%% *}
  if [[ $actual_sha != "$expected_sha" ]]; then
    error_exit "installed file identity does not match the installation manifest: $path"
  fi
}

# Verify every existing program file before prompting or deleting anything.
# A missing file is treated as already removed, allowing recovery from a
# partially damaged installation through the bundle copy of this script.
verify_installed_file "$launcher" "$launcher_sha"
verify_installed_file "$engine" "$engine_sha"
verify_installed_file "$installed_uninstaller" "$uninstaller_sha"

printf 'This will uninstall SOP-GEO-001 v0.7.0-dev.\n' >&2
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

remove_known_file() {
  local path=$1
  if [[ ! -e $path && ! -L $path ]]; then
    return 0
  fi
  rm -- "$path" || error_exit "could not remove installed file: $path"
}

remove_known_file "$launcher"
remove_known_file "$engine"
remove_known_file "$installed_uninstaller"
remove_known_file "$manifest"

# Only exact, known SOP directories are considered, and only when empty.
rmdir -- "$release_dir" 2>/dev/null || true
rmdir -- "$releases_dir" 2>/dev/null || true
rmdir -- "$product_root" 2>/dev/null || true

printf 'SUCCESS: SOP-GEO-001 0.7.0-dev uninstalled.\n'
