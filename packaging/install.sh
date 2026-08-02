#!/usr/bin/env bash

# User-space installer for one fixed SOP-GEO-001 release bundle.
# This script deploys program files only. It never installs R, edits shell
# profiles, selects another engine version or touches analysis data.

set -uo pipefail

product='SOP-GEO-001'
version='0.7.0-dev'
bundle_engine_relative='engine/SOP_GEO_001_v0.7.0-dev.R'
installed_engine_relative='.local/share/SOP-GEO-001/releases/0.7.0-dev/SOP_GEO_001_v0.7.0-dev.R'
installed_launcher_relative='.local/bin/SOP-GEO-001'
installed_uninstaller_relative='.local/share/SOP-GEO-001/uninstall.sh'
installed_manifest_relative='.local/share/SOP-GEO-001/INSTALL_MANIFEST.json'

error_exit() {
  local status=$1
  shift
  printf 'ERROR: %s\n' "$*" >&2
  exit "$status"
}

if [[ -z ${HOME:-} ]]; then
  error_exit 2 'HOME is unset or empty; SOP-GEO-001 cannot resolve its user-level installation paths.'
fi

case $(uname -s 2>/dev/null || printf 'unknown') in
  Linux) ;;
  *) error_exit 2 'this v0.7 installer supports WSL/Linux only; macOS validation is reserved for v0.8.' ;;
esac

if ! command -v sha256sum >/dev/null 2>&1; then
  error_exit 127 'sha256sum was not found on PATH.'
fi

if ! command -v Rscript >/dev/null 2>&1; then
  printf '%s\n' \
    'ERROR: Rscript was not found on PATH.' \
    'Install R and make Rscript available on PATH, then retry.' >&2
  exit 127
fi

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || \
  error_exit 1 'could not resolve the release-bundle directory.'

launcher_source="$script_dir/bin/SOP-GEO-001"
engine_source="$script_dir/$bundle_engine_relative"
uninstaller_source="$script_dir/uninstall.sh"
release_manifest="$script_dir/RELEASE_MANIFEST.json"
checksum_manifest="$script_dir/SHA256SUMS"
quick_start="$script_dir/QUICK_START.md"

required_files=(
  "$script_dir/install.sh"
  "$uninstaller_source"
  "$launcher_source"
  "$engine_source"
  "$release_manifest"
  "$checksum_manifest"
  "$quick_start"
)

for required_file in "${required_files[@]}"; do
  if [[ ! -f $required_file || -L $required_file || ! -r $required_file ]]; then
    error_exit 1 "release bundle contains a missing, unreadable or unsafe file: ${required_file#"$script_dir/"}"
  fi
done

expected_checksum_paths=$'QUICK_START.md\nRELEASE_MANIFEST.json\nbin/SOP-GEO-001\nengine/SOP_GEO_001_v0.7.0-dev.R\ninstall.sh\nuninstall.sh'
observed_checksum_paths=$(awk '{print $2}' "$checksum_manifest" 2>/dev/null) || \
  error_exit 1 'release bundle checksum manifest could not be read.'
if [[ $observed_checksum_paths != "$expected_checksum_paths" ]]; then
  error_exit 1 'release bundle checksum manifest has an unexpected inventory.'
fi

if ! (cd "$script_dir" && sha256sum -c SHA256SUMS >/dev/null 2>&1); then
  error_exit 1 'release bundle integrity verification failed.'
fi

if ! grep -Fqx '  "schema_version": "sop-geo-001-release-manifest-v1",' "$release_manifest" ||
   ! grep -Fqx '  "product": "SOP-GEO-001",' "$release_manifest" ||
   ! grep -Fqx '  "version": "0.7.0-dev",' "$release_manifest"; then
  error_exit 1 'release manifest identity is invalid or unsupported.'
fi

launcher_sha=$(sha256sum -- "$launcher_source") || error_exit 1 'could not hash the bundled launcher.'
launcher_sha=${launcher_sha%% *}
engine_sha=$(sha256sum -- "$engine_source") || error_exit 1 'could not hash the bundled engine.'
engine_sha=${engine_sha%% *}
uninstaller_sha=$(sha256sum -- "$uninstaller_source") || error_exit 1 'could not hash the bundled uninstaller.'
uninstaller_sha=${uninstaller_sha%% *}

launcher_destination="$HOME/$installed_launcher_relative"
engine_destination="$HOME/$installed_engine_relative"
uninstaller_destination="$HOME/$installed_uninstaller_relative"
manifest_destination="$HOME/$installed_manifest_relative"
product_root="$HOME/.local/share/SOP-GEO-001"
release_root="$HOME/.local/share/SOP-GEO-001/releases/0.7.0-dev"
user_bin="$HOME/.local/bin"

manifest_work=$(mktemp "${TMPDIR:-/tmp}/sop-geo-001-install-manifest.XXXXXX") || \
  error_exit 1 'could not create a temporary installation manifest.'
publish_temporary=''
cleanup() {
  rm -f -- "$manifest_work"
  if [[ -n $publish_temporary ]]; then
    rm -f -- "$publish_temporary"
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
  '  "version": "0.7.0-dev",' \
  '  "install_scope": "user",' \
  '  "launcher_path": ".local/bin/SOP-GEO-001",' \
  "  \"launcher_sha256\": \"$launcher_sha\"," \
  '  "engine_path": ".local/share/SOP-GEO-001/releases/0.7.0-dev/SOP_GEO_001_v0.7.0-dev.R",' \
  "  \"engine_sha256\": \"$engine_sha\"," \
  '  "uninstaller_path": ".local/share/SOP-GEO-001/uninstall.sh",' \
  "  \"uninstaller_sha256\": \"$uninstaller_sha\"" \
  '}' > "$manifest_work" || error_exit 1 'could not render the installation manifest.'
chmod 644 "$manifest_work" || error_exit 1 'could not set the installation-manifest mode.'
manifest_sha=$(sha256sum -- "$manifest_work") || error_exit 1 'could not hash the installation manifest.'
manifest_sha=${manifest_sha%% *}

for directory_path in "$user_bin" "$product_root" "$HOME/.local/share/SOP-GEO-001/releases" "$release_root"; do
  if [[ -e $directory_path || -L $directory_path ]]; then
    if [[ ! -d $directory_path || -L $directory_path ]]; then
      error_exit 1 "existing installation directory path is unsafe: $directory_path"
    fi
  fi
done

all_present=1
check_destination() {
  local destination=$1
  local expected_sha=$2
  local actual_sha
  if [[ -e $destination || -L $destination ]]; then
    if [[ ! -f $destination || -L $destination || ! -r $destination ]]; then
      error_exit 1 "existing installation path is not a regular non-symlink file: $destination"
    fi
    actual_sha=$(sha256sum -- "$destination") || \
      error_exit 1 "could not hash existing installation file: $destination"
    actual_sha=${actual_sha%% *}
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

mkdir -p -- "$user_bin" "$release_root" || \
  error_exit 1 'could not create the user-level installation directories.'

publish_file() {
  local source=$1
  local destination=$2
  local mode=$3
  local expected_sha=$4
  local destination_parent actual_sha

  if [[ -e $destination || -L $destination ]]; then
    return 0
  fi

  destination_parent=$(dirname -- "$destination")
  publish_temporary=$(mktemp "$destination_parent/.sop-geo-001-install.XXXXXX") || \
    error_exit 1 "could not stage installation file: $destination"
  cp -- "$source" "$publish_temporary" || \
    error_exit 1 "could not stage installation file: $destination"
  chmod "$mode" "$publish_temporary" || \
    error_exit 1 "could not set installation-file mode: $destination"
  actual_sha=$(sha256sum -- "$publish_temporary") || \
    error_exit 1 "could not verify staged installation file: $destination"
  actual_sha=${actual_sha%% *}
  if [[ $actual_sha != "$expected_sha" ]]; then
    error_exit 1 "staged installation file failed identity verification: $destination"
  fi
  mv -n -- "$publish_temporary" "$destination" || \
    error_exit 1 "could not publish installation file: $destination"
  if [[ -e $publish_temporary ]]; then
    error_exit 1 "installation destination appeared during publication: $destination"
  fi
  publish_temporary=''
}

# Publish the command last so an interrupted install does not expose a launcher
# before its engine, uninstaller and manifest are present.
publish_file "$engine_source" "$engine_destination" 644 "$engine_sha"
publish_file "$uninstaller_source" "$uninstaller_destination" 755 "$uninstaller_sha"
publish_file "$manifest_work" "$manifest_destination" 644 "$manifest_sha"
publish_file "$launcher_source" "$launcher_destination" 755 "$launcher_sha"

version_stdout=$("$launcher_destination" --version 2>&1)
version_status=$?
if [[ $version_status -ne 0 || $version_stdout != 'SOP-GEO-001 0.7.0-dev' ]]; then
  error_exit 1 'installed launcher self-check failed; installed files were retained for diagnosis or verified reinstall.'
fi

if [[ $all_present -eq 1 ]]; then
  printf 'SUCCESS: SOP-GEO-001 0.7.0-dev is already installed and verified.\n'
else
  printf 'SUCCESS: SOP-GEO-001 0.7.0-dev installed.\n'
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
