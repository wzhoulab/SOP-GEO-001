#!/usr/bin/env bash

# Safe user-space uninstaller. The installed release inventory and software
# manifest validate the installed manifest's exact path denominator before any
# deletion; mutable JSON fields are never accepted as arbitrary delete paths.

set -uo pipefail
export LC_ALL=C

if ((BASH_VERSINFO[0] < 3 ||
    (BASH_VERSINFO[0] == 3 && BASH_VERSINFO[1] < 2))); then
  printf 'ERROR: SOP-GEO-001 requires Bash 3.2 or newer.\n' >&2
  exit 2
fi

error_exit() {
  local status=1
  if [[ $# -gt 1 && $1 =~ ^[0-9]+$ ]]; then
    status=$1
    shift
  fi
  printf 'ERROR: %s\n' "$*" >&2
  exit "$status"
}

validate_home() {
  [[ -n ${HOME:-} && $HOME == /* ]] || error_exit 2 'HOME is unset or not absolute.'
  case $HOME in
    /|//*|*/|*//*|*/./*|*/../*|*/.|*/..|*$'\n'*|*$'\r'*|*$'\t'*)
      error_exit 2 'HOME is unsafe or is the filesystem root.'
      ;;
  esac
  [[ -d $HOME && ! -L $HOME && -r $HOME && -w $HOME && -x $HOME ]] ||
    error_exit 2 'HOME must be a readable, writable and searchable non-symlink directory.'
}

safe_relative_path() {
  local path=$1
  [[ -n $path && $path != /* && $path != *$'\t'* && $path != *$'\r'* &&
    $path != *$'\n'* && $path != *//* ]] || return 1
  [[ $path != */ && $path != . && $path != .. && $path != ./* &&
    $path != ../* && $path != */./* && $path != */../* &&
    $path != */. && $path != */.. ]] || return 1
}

expand_version_template() {
  local path=$1 version_value=$2
  path=${path//\{version\}/$version_value}
  [[ $path != *'{'* && $path != *'}'* ]] || return 1
  printf '%s\n' "$path"
}

validate_installed_parents() {
  local relative_path=$1 parent component current
  safe_relative_path "$relative_path" || error_exit 'installed manifest contains an unsafe path.'
  case $relative_path in
    */*) parent=${relative_path%/*} ;;
    *) return 0 ;;
  esac
  current=$HOME
  local -a components
  IFS=/ read -r -a components <<< "$parent"
  for component in "${components[@]}"; do
    [[ -n $component ]] || continue
    current="$current/$component"
    [[ ! -L $current ]] || error_exit "unsafe symlink in installed path: $relative_path"
  done
}

validate_home
script_dir=$(CDPATH= cd "$(dirname "${BASH_SOURCE[0]}")" && pwd) ||
  error_exit 1 'could not resolve the uninstaller directory.'
product_root="$HOME/.local/share/SOP-GEO-001"
releases_root="$product_root/releases"
launcher="$HOME/.local/bin/SOP-GEO-001"
uninstaller="$product_root/uninstall.sh"
installed_manifest="$product_root/INSTALL_MANIFEST.json"

if [[ ! -e $launcher && ! -L $launcher && ! -e $product_root && ! -L $product_root ]]; then
  printf 'SUCCESS: SOP-GEO-001 is already uninstalled.\n'
  exit 0
fi
[[ ! -L $product_root ]] || error_exit "unsafe symlink in installed path: $product_root"
[[ -f $installed_manifest && ! -L $installed_manifest ]] || error_exit 'installed manifest is missing or unsafe.'

[[ -d $product_root && -d $releases_root ]] ||
  error_exit 'installed product root or releases directory is missing or unsafe.'
[[ ! -L $product_root ]] || error_exit "unsafe symlink in installed path: $product_root"
[[ ! -L $releases_root ]] || error_exit "unsafe symlink in installed path: $releases_root"

sha256_file() {
  local output
  case $checksum_backend in
    sha256sum) output=$(sha256sum "$1") || return 1 ;;
    shasum) output=$(shasum -a 256 "$1") || return 1 ;;
  esac
  printf '%s\n' "${output%% *}"
}

expected_map="${TMPDIR:-/tmp}/sop-geo-001-uninstall-expected.$$"
observed_map="${TMPDIR:-/tmp}/sop-geo-001-uninstall-observed.$$"
cleanup_dirs="${TMPDIR:-/tmp}/sop-geo-001-uninstall-dirs.$$"
removal_map="${TMPDIR:-/tmp}/sop-geo-001-uninstall-removal.$$"
cleanup_map="${TMPDIR:-/tmp}/sop-geo-001-uninstall-cleanup.$$"
trap 'rm -f "$expected_map" "$observed_map" "$observed_map.sorted" "$cleanup_dirs" "$removal_map" "$cleanup_map"' EXIT
[[ -f $installed_manifest && ! -L $installed_manifest ]] || error_exit 'installed manifest is missing or unsafe.'
release_name=''
while IFS= read -r manifest_line || [[ -n $manifest_line ]]; do
  case $manifest_line in
    '  "version": "'*)
      release_name=${manifest_line#'  "version": "'}
      release_name=${release_name%%,*}
      release_name=${release_name%\"}
      break
      ;;
  esac
done < "$installed_manifest"
[[ $release_name =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || error_exit 'installed release directory has an invalid version.'
release_dir="$releases_root/$release_name"
[[ ! -L $release_dir ]] || error_exit "unsafe symlink in installed path: $release_dir"
[[ -d $release_dir && ! -L $release_dir ]] || error_exit 'installation manifest is invalid or unsupported.'
release_inventory="$release_dir/release_inventory.tsv"
software_manifest="$release_dir/software_tree_manifest.tsv"
dependency_manifest="$release_dir/dependency_manifest.tsv"
release_manifest="$release_dir/RELEASE_MANIFEST.json"
if [[ -f "$script_dir/engine/dependency_manifest.tsv" && -f "$script_dir/dependency_preflight.sh" ]]; then
  preflight_manifest="$script_dir/engine/dependency_manifest.tsv"
  preflight_script="$script_dir/dependency_preflight.sh"
else
  preflight_manifest="$dependency_manifest"
  preflight_script="$product_root/dependency_preflight.sh"
fi
for source in "$installed_manifest" "$release_inventory" "$software_manifest" "$dependency_manifest" "$release_manifest" "$preflight_script"; do
  [[ -f $source && ! -L $source && -r $source ]] || error_exit "installed release authority is missing or unsafe: $source"
done
bash "$preflight_script" --require "$preflight_manifest" SYSTEM_UNINSTALL packaging.uninstaller || exit $?
if command -v sha256sum >/dev/null 2>&1; then
  checksum_backend=sha256sum
else
  checksum_backend=shasum
fi

grep -Fqx '  "schema_version": "sop-geo-001-install-manifest-v1",' "$installed_manifest" || error_exit 'installation manifest is invalid or unsupported.'
grep -Fqx '  "product": "SOP-GEO-001",' "$installed_manifest" || error_exit 'installation manifest is invalid or unsupported.'
grep -Fqx "  \"version\": \"$release_name\"," "$installed_manifest" || error_exit 'installation manifest is invalid or unsupported.'
grep -Fqx '  "install_scope": "user",' "$installed_manifest" || error_exit 'installation manifest is invalid or unsupported.'
[[ $(head -n 1 "$release_inventory") == $'stable_id\tmember_class\tsource_authority\tsource_reference\tbundle_path\tinstall_disposition\tinstalled_relative_path\tmode\trequired' ]] || error_exit 'installed release inventory header is invalid.'
awk -F '\t' 'NR > 1 && NF != 9 { exit 1 }' "$release_inventory" || error_exit 'installed release inventory is malformed.'
[[ $(head -n 1 "$software_manifest") == $'relative_posix_path\trole\tsha256' ]] || error_exit 'installed software manifest header is invalid.'
awk -F '\t' 'NR > 1 && NF != 3 { exit 1 }' "$software_manifest" || error_exit 'installed software manifest is malformed.'

: > "$expected_map"
: > "$observed_map"
while IFS= read -r inventory_line; do
  [[ -n $inventory_line ]] || continue
  inventory_line=${inventory_line//$'\t'/$'\x1f'}
  IFS=$'\x1f' read -r stable_id member_class source_authority source_reference bundle_path \
    disposition installed_path mode required <<< "$inventory_line"
  [[ $disposition == installed ]] || continue
  if [[ $stable_id == runtime_tree ]]; then
    while IFS=$'\t' read -r runtime_path runtime_role runtime_sha; do
      [[ -n $runtime_path ]] || continue
      expected_installed=".local/share/SOP-GEO-001/releases/$release_name/$runtime_path"
      printf '%s\t%s\t0644\n' "$expected_installed" "engine/$runtime_path" >> "$expected_map"
    done < <(tail -n +2 "$software_manifest")
  else
    safe_relative_path "$installed_path" || error_exit 'release inventory contains an unsafe installed path.'
    installed_path=$(expand_version_template "$installed_path" "$release_name") ||
      error_exit 'release inventory contains an unresolved installed path.'
    printf '%s\t%s\t%s\n' "$installed_path" "$bundle_path" "$mode" >> "$expected_map"
  fi
done < <(tail -n +2 "$release_inventory")
LC_ALL=C sort -u -o "$expected_map" "$expected_map"

expected_launcher_path=$(awk -F '\t' '$2 == "bin/SOP-GEO-001" { print $1; exit }' "$expected_map")
expected_engine_path=$(awk -F '\t' -v bundle="engine/SOP_GEO_001_v${release_name}.R" '$2 == bundle { print $1; exit }' "$expected_map")
expected_uninstaller_path=$(awk -F '\t' '$2 == "uninstall.sh" { print $1; exit }' "$expected_map")
[[ -n $expected_launcher_path && -n $expected_engine_path && -n $expected_uninstaller_path ]] ||
  error_exit 'installation manifest is invalid or unsupported.'
for manifest_key in launcher_path engine_path uninstaller_path; do
  manifest_count=$(grep -Ec "^  \"$manifest_key\": \"" "$installed_manifest")
  [[ $manifest_count -eq 1 ]] || error_exit 'installation manifest is invalid or unsupported.'
done
grep -Fqx "  \"launcher_path\": \"$expected_launcher_path\"," "$installed_manifest" || error_exit 'installation manifest is invalid or unsupported.'
grep -Fqx "  \"engine_path\": \"$expected_engine_path\"," "$installed_manifest" || error_exit 'installation manifest is invalid or unsupported.'
grep -Fqx "  \"uninstaller_path\": \"$expected_uninstaller_path\"," "$installed_manifest" || error_exit 'installation manifest is invalid or unsupported.'
for manifest_key in launcher_sha256 engine_sha256 uninstaller_sha256; do
  manifest_count=$(grep -Ec "^  \"$manifest_key\": \"[0-9a-f]{64}\"," "$installed_manifest")
  [[ $manifest_count -eq 1 ]] || error_exit 'installation manifest is invalid or unsupported.'
done

# Every managed record must use the generated record shape. The self-record is
# intentionally excluded from the map because it cannot carry its own digest.
awk -F '"' '/^    \{"path":"/ && /"sha256":"[0-9a-f]{64}"/ {
  print $4 "\t" $8 "\t" $12 "\t" $16
}' "$installed_manifest" > "$observed_map"
[[ -s $observed_map ]] || error_exit 'installed manifest has no managed-file records.'
while IFS=$'\t' read -r installed_path bundle_path digest mode; do
  safe_relative_path "$installed_path" || error_exit 'installed manifest contains an unsafe path.'
  safe_relative_path "$bundle_path" || error_exit 'installed manifest contains an unsafe bundle path.'
  [[ $digest =~ ^[0-9a-f]{64}$ ]] || error_exit 'installed manifest contains an invalid digest.'
  [[ $mode == 0644 || $mode == 0755 ]] || error_exit 'installed manifest contains an invalid mode.'
done < "$observed_map"

LC_ALL=C sort -u -o "$observed_map" "$observed_map"
cmp -s "$expected_map" <(awk -F '\t' '{ print $1 "\t" $2 "\t" $4 }' "$observed_map") ||
  error_exit 'installed manifest does not match the installed release inventory.'

while IFS=$'\t' read -r installed_path bundle_path digest mode; do
  validate_installed_parents "$installed_path"
  target="$HOME/$installed_path"
  if [[ -e $target || -L $target ]]; then
    [[ -f $target && ! -L $target ]] || error_exit "installed file is not a regular non-symlink file: $installed_path"
    observed_digest=$(sha256_file "$target") || error_exit "could not hash installed managed path: $installed_path"
    [[ $observed_digest == "$digest" ]] || error_exit 'installed file identity does not match the installation manifest.'
  fi
done < "$observed_map"

printf 'This will uninstall SOP-GEO-001 %s.\n' "$release_name" >&2
printf 'Analysis data under ~/Lab_Project will not be removed.\n' >&2
printf 'Continue? [y/N] ' >&2
answer=''
IFS= read -r answer || answer=''
case $answer in
  y|Y|yes|YES) ;;
  *) printf 'Uninstall cancelled.\n'; exit 0 ;;
esac

# Revalidate immediately before deletion.
while IFS=$'\t' read -r installed_path bundle_path digest mode; do
  validate_installed_parents "$installed_path"
  target="$HOME/$installed_path"
  if [[ -e $target || -L $target ]]; then
    [[ -f $target && ! -L $target ]] || error_exit "installed file is not a regular non-symlink file: $installed_path"
    [[ $(sha256_file "$target") == "$digest" ]] || error_exit 'installed file identity does not match the installation manifest.'
  fi
done < "$observed_map"

remove_managed_file() {
  local installed_path=$1
  local target="$HOME/$installed_path"
  safe_relative_path "$installed_path" || error_exit 'unsafe deletion path.'
  validate_installed_parents "$installed_path"
  if [[ ! -e $target && ! -L $target ]]; then return 0; fi
  [[ -f $target && ! -L $target ]] || error_exit "installed file is not a regular non-symlink file: $installed_path"
  if ! rm -f "$target"; then
    trap - EXIT
    printf 'ERROR: uninstall incomplete; could not remove installed file: %s\n' "$installed_path" >&2
    printf 'ERROR: Earlier managed files may already have been removed.\n' >&2
    exit 1
  fi
}

LC_ALL=C sort -r -t $'\t' -k1,1 "$observed_map" > "$removal_map" || error_exit 'could not order managed files for removal.'
while IFS=$'\t' read -r installed_path bundle_path digest mode; do
  [[ $installed_path == ".local/share/SOP-GEO-001/INSTALL_MANIFEST.json" ]] && continue
  [[ $installed_path == '.local/share/SOP-GEO-001/uninstall.sh' ]] && continue
  remove_managed_file "$installed_path"
done < "$removal_map"
remove_managed_file '.local/share/SOP-GEO-001/INSTALL_MANIFEST.json'
remove_managed_file '.local/share/SOP-GEO-001/uninstall.sh'

: > "$cleanup_dirs"
while IFS=$'\t' read -r installed_path bundle_path digest mode; do
  directory_path=$(dirname "$HOME/$installed_path")
  while [[ $directory_path == "$release_dir"/* ]]; do
    printf '%s\n' "$directory_path" >> "$cleanup_dirs"
    next_directory=$(dirname "$directory_path")
    [[ $next_directory != "$directory_path" ]] || break
    directory_path=$next_directory
  done
done < "$observed_map"
LC_ALL=C sort -r -u "$cleanup_dirs" > "$cleanup_map" || error_exit 'could not order installed directories for cleanup.'
while IFS= read -r directory_path; do
  [[ -d $directory_path && ! -L $directory_path ]] || error_exit "installed directory became unsafe: $directory_path"
  if rmdir "$directory_path" 2>/dev/null; then
    :
  elif [[ -n $(ls -A "$directory_path" 2>/dev/null) ]]; then
    printf 'NOTICE: retained non-empty directory: %s\n' "$directory_path" >&2
  else
    trap - EXIT
    printf 'ERROR: uninstall incomplete; could not remove empty installed directory: %s\n' "$directory_path" >&2
    printf 'ERROR: Earlier managed files may already have been removed.\n' >&2
    exit 1
  fi
done < "$cleanup_map"
for directory_path in "$release_dir" "$releases_root" "$product_root"; do
  [[ -e $directory_path || -L $directory_path ]] || continue
  [[ -d $directory_path && ! -L $directory_path ]] || error_exit "installed directory became unsafe: $directory_path"
  if rmdir "$directory_path" 2>/dev/null; then
    :
  elif [[ -n $(ls -A "$directory_path" 2>/dev/null) ]]; then
    printf 'NOTICE: retained non-empty directory: %s\n' "$directory_path" >&2
  else
    trap - EXIT
    printf 'ERROR: uninstall incomplete; could not remove empty installed directory: %s\n' "$directory_path" >&2
    printf 'ERROR: Earlier managed files may already have been removed.\n' >&2
    exit 1
  fi
done
printf 'SUCCESS: SOP-GEO-001 %s uninstalled.\n' "$release_name"
