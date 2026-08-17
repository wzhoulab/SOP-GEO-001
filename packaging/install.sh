#!/usr/bin/env bash

# User-space installer for one SOP-GEO-001 release bundle. The release
# inventory drives every installed path; the installer does not embed a
# runtime-member count or a second installed-layout policy.

set -uo pipefail
export LC_ALL=C

error_exit() {
  local status=$1
  shift
  printf 'ERROR: %s\n' "$*" >&2
  exit "$status"
}

validate_home() {
  if [[ -z ${HOME:-} ]]; then
    error_exit 2 'HOME is unset or empty; SOP-GEO-001 cannot resolve its user-level installation paths.'
  fi
  case $HOME in
    /*) ;;
    *) error_exit 2 'HOME must be an absolute directory.' ;;
  esac
  case $HOME in
    /|//*|*/|*//*|*/./*|*/../*|*/.|*/..|*$'\n'*|*$'\r'*|*$'\t'*)
      error_exit 2 'HOME must be a safe absolute non-root directory.'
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

validate_home
script_dir=$(CDPATH= cd "$(dirname "${BASH_SOURCE[0]}")" && pwd) ||
  error_exit 1 'could not resolve the release-bundle directory.'
operating_system=$(uname -s 2>/dev/null) || error_exit 2 'could not determine the operating system.'
case $operating_system in
  Linux|Darwin) ;;
  *) error_exit 2 "unsupported operating system: ${operating_system:-unknown}" ;;
esac
dependency_preflight="$script_dir/dependency_preflight.sh"
dependency_manifest="$script_dir/engine/dependency_manifest.tsv"
[[ -f $dependency_preflight && ! -L $dependency_preflight && -r $dependency_preflight ]] ||
  error_exit 1 'canonical dependency preflight is missing or unsafe.'
bash "$dependency_preflight" --require "$dependency_manifest" SYSTEM_INSTALL packaging.installer || exit $?
if command -v sha256sum >/dev/null 2>&1; then
  checksum_backend=sha256sum
else
  checksum_backend=shasum
fi

version=''
version_line_count=0
while IFS= read -r version_line || [[ -n $version_line ]]; do
  version=$version_line
  version_line_count=$((version_line_count + 1))
done < "$script_dir/VERSION"
[[ $version_line_count -eq 1 && $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ||
  error_exit 1 'bundled VERSION is invalid.'

software_manifest="$script_dir/engine/software_tree_manifest.tsv"
release_inventory="$script_dir/release_inventory.tsv"
release_manifest="$script_dir/RELEASE_MANIFEST.json"
checksum_manifest="$script_dir/SHA256SUMS"
for required_file in "$script_dir/install.sh" "$script_dir/uninstall.sh" \
    "$script_dir/bin/SOP-GEO-001" "$script_dir/VERSION" "$software_manifest" \
    "$script_dir/engine/dependency_manifest.tsv" "$script_dir/dependency_preflight.sh" "$release_inventory" \
    "$release_manifest" "$checksum_manifest"; do
  [[ -f $required_file && ! -L $required_file && -r $required_file ]] ||
    error_exit 1 "release bundle contains a missing, unreadable or unsafe file: ${required_file#"$script_dir/"}"
done

sha256_file() {
  local output
  case $checksum_backend in
    sha256sum) output=$(sha256sum "$1") || return 1 ;;
    shasum) output=$(shasum -a 256 "$1") || return 1 ;;
  esac
  printf '%s\n' "${output%% *}"
}

file_mode() {
  if command -v stat >/dev/null 2>&1 && stat -c '%a' "$1" >/dev/null 2>&1; then
    printf '%04d\n' "$(stat -c '%a' "$1")"
  else
    printf '%04d\n' "$(stat -f '%Lp' "$1")"
  fi
}

file_link_count() {
  if stat -c '%h' "$1" >/dev/null 2>&1; then
    stat -c '%h' "$1"
  else
    stat -f '%l' "$1"
  fi
}

read_inventory_line() {
  local line=$1
  line=${line//$'\t'/$'\x1f'}
  IFS=$'\x1f' read -r inventory_stable_id inventory_class inventory_authority \
    inventory_reference inventory_bundle inventory_disposition inventory_installed \
    inventory_mode inventory_required <<< "$line"
}

read_versioned_manifest() {
  local header path role digest previous='' entrypoints=0
  header=$(head -n 1 "$software_manifest")
  [[ $header == $'relative_posix_path\trole\tsha256' ]] ||
    error_exit 1 'software-tree manifest header is invalid.'
  awk -F '\t' 'NR > 1 && NF != 3 { exit 1 }' "$software_manifest" ||
    error_exit 1 'software-tree manifest contains malformed rows.'
  while IFS=$'\t' read -r path role digest; do
    [[ -n $path ]] || continue
    safe_relative_path "$path" || error_exit 1 "unsafe runtime path: $path"
    [[ $path != "$previous" ]] || error_exit 1 "duplicate runtime path: $path"
    [[ $role == R_ENTRYPOINT || $role == R_MODULE || $role == R_RUNTIME_RESOURCE ]] ||
      error_exit 1 "invalid runtime role: $path"
    [[ $digest =~ ^[0-9a-f]{64}$ ]] || error_exit 1 "invalid runtime digest: $path"
    if [[ -n $previous && $path < $previous ]]; then
      error_exit 1 'software-tree manifest is not in canonical order.'
    fi
    previous=$path
    if [[ $role == R_ENTRYPOINT ]]; then
      entrypoints=$((entrypoints + 1))
      [[ $path == "SOP_GEO_001_v${version}.R" ]] || error_exit 1 'runtime entrypoint does not match VERSION.'
    fi
  done < <(tail -n +2 "$software_manifest")
  [[ $entrypoints -eq 1 ]] || error_exit 1 'software-tree manifest has an invalid entrypoint count.'
}

read_versioned_manifest
awk -F '\t' 'NR > 1 && NF != 9 { exit 1 }' "$release_inventory" ||
  error_exit 1 'release inventory contains malformed rows.'
[[ $(head -n 1 "$release_inventory") == $'stable_id\tmember_class\tsource_authority\tsource_reference\tbundle_path\tinstall_disposition\tinstalled_relative_path\tmode\trequired' ]] ||
  error_exit 1 'release inventory header is invalid.'

temporary_root=$(mktemp -d "${TMPDIR:-/tmp}/sop-geo-001-install.XXXXXX") ||
  error_exit 1 'could not create installer validation directory.'
cleanup() { rm -rf "$temporary_root"; }
trap cleanup EXIT
expected_bundle_files="$temporary_root/expected_bundle_files.txt"
map_file="$temporary_root/install_map.tsv"
: > "$expected_bundle_files"
: > "$map_file"
while IFS= read -r inventory_line; do
  [[ -n $inventory_line ]] || continue
  read_inventory_line "$inventory_line"
  if [[ $inventory_stable_id == runtime_tree ]]; then
    while IFS=$'\t' read -r runtime_path runtime_role runtime_sha; do
      [[ -n $runtime_path ]] || continue
      runtime_bundle="engine/$runtime_path"
      runtime_installed=".local/share/SOP-GEO-001/releases/$version/$runtime_path"
      printf '%s\n' "$runtime_bundle" >> "$expected_bundle_files"
      printf '%s\t%s\t0644\n' "$runtime_bundle" "$runtime_installed" >> "$map_file"
    done < <(tail -n +2 "$software_manifest")
  else
    safe_relative_path "$inventory_bundle" || error_exit 1 "unsafe release bundle path: $inventory_bundle"
    printf '%s\n' "$inventory_bundle" >> "$expected_bundle_files"
    if [[ $inventory_disposition == installed ]]; then
      safe_relative_path "$inventory_installed" || error_exit 1 "unsafe installed path: $inventory_installed"
      printf '%s\t%s\t%s\n' "$inventory_bundle" "$inventory_installed" "$inventory_mode" >> "$map_file"
    else
      [[ -z $inventory_installed ]] || error_exit 1 "bundle-only member has an installed path: $inventory_stable_id"
    fi
  fi
done < <(tail -n +2 "$release_inventory")
bundle_file_count=$(wc -l < "$expected_bundle_files")
bundle_unique_count=$(LC_ALL=C sort -u "$expected_bundle_files" | wc -l)
[[ $bundle_file_count -eq $bundle_unique_count ]] || error_exit 1 'release bundle inventory contains duplicate paths.'
installed_path_count=$(awk -F '\t' 'NF { count += 1 } END { print count + 0 }' "$map_file")
installed_unique_count=$(awk -F '\t' 'NF { print $2 }' "$map_file" | LC_ALL=C sort -u | wc -l)
[[ $installed_path_count -eq $installed_unique_count ]] || error_exit 1 'installed path mapping contains duplicate paths.'
LC_ALL=C sort -u -o "$expected_bundle_files" "$expected_bundle_files"

expected_actual_files="$temporary_root/actual_bundle_files.txt"
bundle_symlink=$(find "$script_dir" -type l -print)
[[ -z $bundle_symlink ]] || error_exit 1 'release bundle contains a symlink.'
bundle_unsafe_type=$(find "$script_dir" ! -type f ! -type d -print -quit)
[[ -z $bundle_unsafe_type ]] || error_exit 1 'release bundle contains an unauthorized file type.'
find "$script_dir" -type f -print |
  while IFS= read -r bundle_file; do
    printf '%s\n' "${bundle_file#"$script_dir/"}"
  done | LC_ALL=C sort > "$expected_actual_files"
cmp -s "$expected_bundle_files" "$expected_actual_files" ||
  error_exit 1 'release bundle has missing or unexpected payload files.'
while IFS= read -r bundle_path; do
  bundle_member="$script_dir/$bundle_path"
  [[ -f $bundle_member && ! -L $bundle_member ]] ||
    error_exit 1 "release bundle member is not a regular file: $bundle_path"
  [[ $(file_link_count "$bundle_member") == 1 ]] ||
    error_exit 1 "release bundle member is a hardlink: $bundle_path"
done < "$expected_bundle_files"

expected_checksum_paths="$temporary_root/expected_checksum_paths.txt"
cp "$expected_bundle_files" "$expected_checksum_paths"
grep -v '^SHA256SUMS$' "$expected_checksum_paths" | LC_ALL=C sort -u > "$temporary_root/checksum_expected.sorted"
awk '{print $2}' "$checksum_manifest" | LC_ALL=C sort -u > "$temporary_root/checksum_observed.sorted"
cmp -s "$temporary_root/checksum_expected.sorted" "$temporary_root/checksum_observed.sorted" ||
  error_exit 1 'release bundle checksum manifest has an unexpected inventory.'
case $checksum_backend in
  sha256sum) (cd "$script_dir" && sha256sum -c SHA256SUMS >/dev/null) ;;
  shasum) (cd "$script_dir" && shasum -a 256 -c SHA256SUMS >/dev/null) ;;
esac || error_exit 1 'release bundle integrity verification failed.'

for required_manifest_line in \
  '  "schema_version": "sop-geo-001-release-manifest-v1",' \
  '  "product": "SOP-GEO-001",' \
  "  \"version\": \"$version\"," \
  '  "r_interpreter_embedded": false,' \
  '  "software_runtime_closure_complete": true,'; do
  grep -Fqx "$required_manifest_line" "$release_manifest" ||
    error_exit 1 'release manifest identity is invalid or unsupported.'
done
manifest_runtime_sha=$(sha256_file "$software_manifest") || error_exit 1 'could not hash bundled software manifest.'
grep -Fqx "  \"software_tree_manifest_sha256\": \"$manifest_runtime_sha\"," "$release_manifest" ||
  error_exit 1 'release manifest software-tree identity is invalid.'
while IFS= read -r bundle_path; do
  grep -Fq "\"bundle_path\":\"$bundle_path\"" "$release_manifest" ||
    error_exit 1 "release manifest omits bundle member: $bundle_path"
done < "$expected_bundle_files"

product_root="$HOME/.local/share/SOP-GEO-001"
release_root="$product_root/releases/$version"
user_bin="$HOME/.local/bin"
validate_installation_parent() {
  local path=$1
  if [[ -e $path || -L $path ]]; then
    [[ ! -L $path ]] || error_exit 1 "unsafe symlink in installation target path: $path"
    [[ -d $path && -r $path && -w $path && -x $path ]] ||
      error_exit 1 "installation target directory is not readable, writable and searchable: $path"
  fi
}
for directory_path in "$HOME" "$HOME/.local" "$user_bin" "$HOME/.local/share" \
    "$product_root" "$product_root/releases" "$release_root"; do
  validate_installation_parent "$directory_path"
done

manifest_work="$temporary_root/INSTALL_MANIFEST.json"
map_sorted="$temporary_root/install_map.sorted.tsv"
LC_ALL=C sort -t $'\t' -k2,2 "$map_file" > "$map_sorted"
launcher_path=$(awk -F '\t' '$1 == "bin/SOP-GEO-001" { print $2; exit }' "$map_sorted")
engine_path=$(awk -F '\t' -v expected=".local/share/SOP-GEO-001/releases/$version/SOP_GEO_001_v$version.R" '$2 == expected { print $2; exit }' "$map_sorted")
installed_uninstaller_path=$(awk -F '\t' '$1 == "uninstall.sh" { print $2; exit }' "$map_sorted")
[[ -n $launcher_path && -n $engine_path && -n $installed_uninstaller_path ]] ||
  error_exit 1 'release inventory did not resolve launcher, engine and uninstaller paths.'
launcher_sha=$(sha256_file "$script_dir/bin/SOP-GEO-001") || error_exit 1 'could not hash bundled launcher.'
engine_sha=$(sha256_file "$script_dir/engine/SOP_GEO_001_v$version.R") || error_exit 1 'could not hash bundled engine.'
uninstaller_sha=$(sha256_file "$script_dir/uninstall.sh") || error_exit 1 'could not hash bundled uninstaller.'
{
  printf '%s\n' '{' '  "schema_version": "sop-geo-001-install-manifest-v1",' \
    '  "product": "SOP-GEO-001",' "  \"version\": \"$version\"," \
    '  "install_scope": "user",' \
    "  \"launcher_path\": \"$launcher_path\"," \
    "  \"launcher_sha256\": \"$launcher_sha\"," \
    "  \"engine_path\": \"$engine_path\"," \
    "  \"engine_sha256\": \"$engine_sha\"," \
    "  \"uninstaller_path\": \"$installed_uninstaller_path\"," \
    "  \"uninstaller_sha256\": \"$uninstaller_sha\"," \
    '  "files": ['
  map_count=$(wc -l < "$map_sorted")
  map_index=0
  while IFS=$'\t' read -r bundle_path installed_path mode; do
    map_index=$((map_index + 1))
    comma=','
    [[ $map_index -eq $map_count ]] && comma=''
    source_sha=$(sha256_file "$script_dir/$bundle_path") || error_exit 1 "could not hash install source: $bundle_path"
    printf '    {"path":"%s","bundle_path":"%s","sha256":"%s","mode":"%s"}%s\n' \
      "$installed_path" "$bundle_path" "$source_sha" "$mode" "$comma"
  done < "$map_sorted"
  printf '%s\n' '    ,{"path":".local/share/SOP-GEO-001/INSTALL_MANIFEST.json","bundle_path":null,"sha256":null,"mode":"0644"}' \
    '  ]' '}'
} > "$manifest_work" || error_exit 1
chmod 0644 "$manifest_work" || error_exit 1
manifest_sha=$(sha256_file "$manifest_work") || error_exit 1

install_manifest_relative=".local/share/SOP-GEO-001/INSTALL_MANIFEST.json"

validate_existing_target() {
  local source=$1 target_relative=$2 mode=$3 expected_sha=$4
  local target="$HOME/$target_relative" observed
  if [[ -e $target || -L $target ]]; then
    [[ -f $target && ! -L $target ]] ||
      error_exit 1 "existing installation path is not a regular non-symlink file: $target_relative"
    observed=$(sha256_file "$target") || error_exit 1 "could not hash existing installation file: $target_relative"
    [[ $observed == "$expected_sha" ]] ||
      error_exit 1 "existing installation file has different content: $target_relative"
    [[ $(file_mode "$target") == "$mode" ]] ||
      error_exit 1 "existing installation file has different mode: $target_relative"
  fi
}

# Validate every pre-existing managed path before publishing any new path.
# This makes conflicts non-destructive even when a later map member is the one
# that differs.
while IFS=$'\t' read -r bundle_path installed_path mode; do
  source_sha=$(sha256_file "$script_dir/$bundle_path") || error_exit 1 "could not hash install source: $bundle_path"
  validate_existing_target "$script_dir/$bundle_path" "$installed_path" "$mode" "$source_sha"
done < "$map_sorted"
validate_existing_target "$manifest_work" "$install_manifest_relative" 0644 "$manifest_sha"

all_present=1

publish_file() {
  local source=$1 target_relative=$2 mode=$3 expected_sha=$4
  local target="$HOME/$target_relative" parent temporary observed
  safe_relative_path "$target_relative" || error_exit 1 "unsafe install target: $target_relative"
  parent=$(dirname "$target")
  mkdir -p "$parent" || error_exit 1 "could not create install parent: $parent"
  validate_installation_parent "$parent"
  if [[ -e $target || -L $target ]]; then
    [[ -f $target && ! -L $target ]] || error_exit 1 "existing installation path is not a regular non-symlink file: $target_relative"
    observed=$(sha256_file "$target") || error_exit 1 "could not hash existing install target: $target_relative"
    [[ $observed == "$expected_sha" ]] || error_exit 1 "existing installation file has different content: $target_relative"
    [[ $(file_mode "$target") == "$mode" ]] || error_exit 1 "existing installation file has different mode: $target_relative"
    return 0
  fi
  all_present=0
  temporary=$(mktemp "$parent/.sop-geo-001-install.XXXXXX") || error_exit 1 "could not stage install target: $target_relative"
  cp "$source" "$temporary" || error_exit 1 "could not stage install target: $target_relative"
  chmod "$mode" "$temporary" || error_exit 1 "could not set install target mode: $target_relative"
  observed=$(sha256_file "$temporary") || error_exit 1 "could not hash staged install target: $target_relative"
  [[ $observed == "$expected_sha" ]] || error_exit 1 "staged install target failed identity: $target_relative"
  mv -n "$temporary" "$target" || error_exit 1 "could not publish install target: $target_relative"
  [[ ! -e $temporary ]] || error_exit 1 "install target appeared during publication: $target_relative"
}

while IFS=$'\t' read -r bundle_path installed_path mode; do
  source_sha=$(sha256_file "$script_dir/$bundle_path") || error_exit 1 "could not hash install source: $bundle_path"
  publish_file "$script_dir/$bundle_path" "$installed_path" "$mode" "$source_sha"
done < "$map_sorted"
publish_file "$manifest_work" "$install_manifest_relative" 0644 "$manifest_sha"

for map_target in $(awk -F '\t' '{print $2}' "$map_sorted"); do
  [[ -f "$HOME/$map_target" && ! -L "$HOME/$map_target" ]] || error_exit 1 "installed managed file is missing: $map_target"
done
[[ -f "$HOME/$install_manifest_relative" && ! -L "$HOME/$install_manifest_relative" ]] || error_exit 1 'installed manifest is missing.'
version_stdout=$("$HOME/.local/bin/SOP-GEO-001" --version 2>&1)
version_status=$?
[[ $version_status -eq 0 && $version_stdout == "SOP-GEO-001 $version" ]] ||
  error_exit 1 'installed launcher self-check failed.'

if [[ $all_present -eq 1 ]]; then
  printf 'SUCCESS: SOP-GEO-001 %s is already installed and verified.\n' "$version"
else
  printf 'SUCCESS: SOP-GEO-001 %s installed.\n' "$version"
fi
printf 'Command: %s\n' "$HOME/.local/bin/SOP-GEO-001"
case :$PATH: in
  *:"$HOME/.local/bin":*) ;;
  *)
    printf 'NOTICE: ~/.local/bin is not currently on PATH.\n' >&2
    printf 'For this shell, run: export PATH="%s:$PATH"\n' "$HOME/.local/bin" >&2
    ;;
esac
