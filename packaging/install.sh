#!/usr/bin/env bash

# The single release-bundle lifecycle entrypoint. The release builder publishes
# this file as ./SOP-GEO-001; this repository copy is its implementation source.

set -uo pipefail
export LC_ALL=C

error_exit() {
  local status=$1
  shift
  printf 'ERROR: %s\n' "$*" >&2
  exit "$status"
}

usage() {
  printf '%s\n' \
    'Usage:' \
    '  ./SOP-GEO-001 --install' \
    '  ./SOP-GEO-001 --upgrade' >&2
}

[[ $# -eq 1 && ( $1 == '--install' || $1 == '--upgrade' ) ]] || {
  usage
  exit 2
}
operation=$1

validate_home() {
  [[ -n ${HOME:-} && $HOME == /* ]] || error_exit 2 'HOME is unset or not absolute.'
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

expand_version_template() {
  local path=$1 version_value=$2
  path=${path//\{version\}/$version_value}
  [[ $path != *$'{'* && $path != *$'}'* ]] || return 1
  printf '%s\n' "$path"
}

validate_installation_parent() {
  local path=$1
  if [[ -e $path || -L $path ]]; then
    [[ ! -L $path ]] || error_exit 1 "unsafe symlink in installation target path: $path"
    [[ -d $path && -r $path && -w $path && -x $path ]] ||
      error_exit 1 "installation target directory is not usable: $path"
  fi
}

validate_installation_parents_for() {
  local relative_path=$1 parent component current
  safe_relative_path "$relative_path" || error_exit 1 "unsafe install target: $relative_path"
  parent=$(dirname -- "$relative_path")
  current=$HOME
  local -a components=()
  IFS=/ read -r -a components <<< "$parent"
  for component in "${components[@]}"; do
    [[ -n $component && $component != . && $component != .. ]] || continue
    current="$current/$component"
    if [[ -e $current || -L $current ]]; then
      [[ ! -L $current ]] || error_exit 1 "unsafe symlink in installation target path: $relative_path"
      [[ -d $current && -r $current && -w $current && -x $current ]] ||
        error_exit 1 "installation target directory is not usable: $current"
    fi
  done
}

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) ||
  error_exit 1 'could not resolve the release-bundle directory.'
validate_home
operating_system=$(uname -s 2>/dev/null) || error_exit 2 'could not determine the operating system.'
case $operating_system in
  Linux|Darwin) ;;
  *) error_exit 2 "unsupported operating system: ${operating_system:-unknown}" ;;
esac

if command -v sha256sum >/dev/null 2>&1; then
  checksum_backend=sha256sum
elif command -v shasum >/dev/null 2>&1; then
  checksum_backend=shasum
else
  error_exit 127 'neither sha256sum nor shasum is available.'
fi

sha256_file() {
  local output
  if [[ $checksum_backend == sha256sum ]]; then
    output=$(sha256sum -- "$1") || return 1
  else
    output=$(shasum -a 256 -- "$1") || return 1
  fi
  printf '%s\n' "${output%% *}"
}

file_mode() {
  if stat -c '%a' "$1" >/dev/null 2>&1; then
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

bundle_tmp=$(mktemp -d "${TMPDIR:-/tmp}/sop-geo-001-bundle.XXXXXX") ||
  error_exit 1 'could not create bundle validation directory.'
cleanup_bundle() { rm -rf -- "$bundle_tmp"; }
trap cleanup_bundle EXIT

version=''
version_line_count=0
while IFS= read -r line || [[ -n $line ]]; do
  version=$line
  version_line_count=$((version_line_count + 1))
done < "$script_dir/VERSION"
[[ $version_line_count -eq 1 && $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ||
  error_exit 1 'bundled VERSION is invalid.'

software_manifest="$script_dir/engine/software_tree_manifest.tsv"
release_inventory="$script_dir/release_inventory.tsv"
release_manifest="$script_dir/RELEASE_MANIFEST.json"
checksum_manifest="$script_dir/SHA256SUMS"
dependency_manifest="$script_dir/engine/dependency_manifest.tsv"
dependency_preflight="$script_dir/dependency_preflight.sh"
for required_file in "$script_dir/SOP-GEO-001" "$script_dir/README.md" "$script_dir/VERSION" \
    "$script_dir/bin/SOP-GEO-001" "$script_dir/uninstall.sh" "$dependency_preflight" \
    "$dependency_manifest" "$release_inventory" "$release_manifest" "$checksum_manifest" \
    "$software_manifest"; do
  [[ -f $required_file && ! -L $required_file && -r $required_file ]] ||
    error_exit 1 "release bundle contains a missing, unreadable or unsafe file: ${required_file#$script_dir/}"
done
bash "$dependency_preflight" --require "$dependency_manifest" SYSTEM_INSTALL packaging.installer || exit $?

read_runtime_manifest() {
  local header path role digest previous='' entrypoints=0
  header=$(head -n 1 "$software_manifest")
  [[ $header == $'relative_posix_path\trole\tsha256' ]] || error_exit 1 'software-tree manifest header is invalid.'
  awk -F $'\t' 'NR > 1 && NF != 3 { exit 1 }' "$software_manifest" ||
    error_exit 1 'software-tree manifest contains malformed rows.'
  : > "$bundle_tmp/runtime_manifest.tsv"
  while IFS=$'\t' read -r path role digest; do
    [[ -n $path ]] || continue
    safe_relative_path "$path" || error_exit 1 "unsafe runtime path: $path"
    [[ -z $previous || $path > "$previous" ]] || error_exit 1 "software-tree manifest is not in canonical order: $path"
    [[ $role == R_ENTRYPOINT || $role == R_MODULE || $role == R_RUNTIME_RESOURCE ]] ||
      error_exit 1 "invalid runtime role: $path"
    [[ $digest =~ ^[0-9a-f]{64}$ ]] || error_exit 1 "invalid runtime digest: $path"
    if [[ $role == R_ENTRYPOINT ]]; then
      entrypoints=$((entrypoints + 1))
      [[ $path == "SOP_GEO_001_v$version.R" ]] || error_exit 1 'runtime entrypoint does not match VERSION.'
    fi
    [[ -f "$script_dir/engine/$path" && ! -L "$script_dir/engine/$path" ]] || error_exit 1 "runtime member is missing or unsafe: $path"
    [[ $(sha256_file "$script_dir/engine/$path") == "$digest" ]] || error_exit 1 "runtime member digest does not match software manifest: $path"
    printf '%s\t%s\t%s\n' "$path" "$role" "$digest" >> "$bundle_tmp/runtime_manifest.tsv"
    previous=$path
  done < <(tail -n +2 "$software_manifest")
  [[ $entrypoints -eq 1 ]] || error_exit 1 'software-tree manifest has an invalid entrypoint count.'
}

read_inventory_line() {
  local line=$1
  line=${line//$'	'/$'\x1f'}
  IFS=$'\x1f' read -r inventory_stable_id inventory_class inventory_authority \
    inventory_reference inventory_bundle inventory_disposition inventory_installed \
    inventory_mode inventory_required <<< "$line"
}

read_runtime_manifest
[[ $(head -n 1 "$release_inventory") == $'stable_id\tmember_class\tsource_authority\tsource_reference\tbundle_path\tinstall_disposition\tinstalled_relative_path\tmode\trequired' ]] ||
  error_exit 1 'release inventory header is invalid.'
awk -F $'\t' 'NR > 1 && NF != 9 { exit 1 }' "$release_inventory" || error_exit 1 'release inventory contains malformed rows.'

expected_bundle_files="$bundle_tmp/expected_bundle_files.txt"
install_map="$bundle_tmp/install_map.tsv"
: > "$expected_bundle_files"
: > "$install_map"
previous_stable=''
while IFS= read -r inventory_line; do
  [[ -n $inventory_line ]] || continue
  read_inventory_line "$inventory_line"
  [[ -n $inventory_stable_id ]] || continue
  [[ -z $previous_stable || $inventory_stable_id > "$previous_stable" ]] || error_exit 1 "release inventory is not in canonical order: $inventory_stable_id"
  previous_stable=$inventory_stable_id
  [[ $inventory_class =~ ^[A-Z0-9_]+$ ]] || error_exit 1 "invalid release member class: $inventory_stable_id"
  [[ $inventory_authority == repository || $inventory_authority == software_tree_manifest || $inventory_authority == builder ]] || error_exit 1 "invalid release source authority: $inventory_stable_id"
  [[ $inventory_disposition == installed || $inventory_disposition == bundle_only ]] || error_exit 1 "invalid install disposition: $inventory_stable_id"
  [[ $inventory_mode == 0644 || $inventory_mode == 0755 ]] || error_exit 1 "invalid release mode: $inventory_stable_id"
  [[ $inventory_required == TRUE ]] || error_exit 1 "release inventory row is not required: $inventory_stable_id"
  if [[ $inventory_stable_id == runtime_tree ]]; then
    while IFS=$'\t' read -r runtime_path runtime_role runtime_digest; do
      [[ -n $runtime_path ]] || continue
      bundle_path="engine/$runtime_path"
      installed_path=".local/share/SOP-GEO-001/releases/$version/$runtime_path"
      printf '%s\n' "$bundle_path" >> "$expected_bundle_files"
      printf '%s\t%s\t0644\n' "$bundle_path" "$installed_path" >> "$install_map"
    done < "$bundle_tmp/runtime_manifest.tsv"
    continue
  fi
  safe_relative_path "$inventory_bundle" || error_exit 1 "unsafe release bundle path: $inventory_stable_id"
  printf '%s\n' "$inventory_bundle" >> "$expected_bundle_files"
  if [[ $inventory_disposition == installed ]]; then
    installed_path=$(expand_version_template "$inventory_installed" "$version") || error_exit 1 "release inventory has an unresolved installed path: $inventory_stable_id"
    safe_relative_path "$installed_path" || error_exit 1 "unsafe installed path: $inventory_stable_id"
    printf '%s\t%s\t%s\n' "$inventory_bundle" "$installed_path" "$inventory_mode" >> "$install_map"
  else
    [[ -z $inventory_installed ]] || error_exit 1 "bundle-only member has an installed path: $inventory_stable_id"
  fi
done < <(tail -n +2 "$release_inventory")

LC_ALL=C sort -u -o "$expected_bundle_files" "$expected_bundle_files"
bundle_file_count=$(wc -l < "$expected_bundle_files")
bundle_unique_count=$(sort -u "$expected_bundle_files" | wc -l)
[[ $bundle_file_count -eq $bundle_unique_count ]] || error_exit 1 'release inventory contains duplicate bundle paths.'
installed_path_count=$(awk -F $'\t' 'NF { print $2 }' "$install_map" | wc -l)
installed_unique_count=$(awk -F $'\t' 'NF { print $2 }' "$install_map" | LC_ALL=C sort -u | wc -l)
[[ $installed_path_count -eq $installed_unique_count ]] || error_exit 1 'release inventory contains duplicate installed paths.'

bundle_symlink=$(find "$script_dir" -type l -print -quit)
[[ -z $bundle_symlink ]] || error_exit 1 'release bundle contains a symlink.'
bundle_unsafe_type=$(find "$script_dir" ! -type f ! -type d -print -quit)
[[ -z $bundle_unsafe_type ]] || error_exit 1 'release bundle contains an unauthorized file type.'
(
  cd "$script_dir" || exit 1
  find . -type f -print
) | while IFS= read -r bundle_path; do
  printf '%s\n' "${bundle_path#./}"
done | LC_ALL=C sort > "$bundle_tmp/actual_bundle_files.txt"
cmp -s "$expected_bundle_files" "$bundle_tmp/actual_bundle_files.txt" || error_exit 1 'release bundle has missing or unexpected payload files.'
while IFS= read -r bundle_path; do
  bundle_member="$script_dir/$bundle_path"
  [[ -f $bundle_member && ! -L $bundle_member ]] || error_exit 1 "bundle member is unsafe: $bundle_path"
  [[ $(file_link_count "$bundle_member") == 1 ]] || error_exit 1 "bundle member is a hardlink: $bundle_path"
done < "$expected_bundle_files"

grep -v '^SHA256SUMS$' "$expected_bundle_files" | LC_ALL=C sort -u > "$bundle_tmp/checksum_expected.sorted"
awk '{ print $2 }' "$checksum_manifest" | LC_ALL=C sort -u > "$bundle_tmp/checksum_observed.sorted"
cmp -s "$bundle_tmp/checksum_expected.sorted" "$bundle_tmp/checksum_observed.sorted" || error_exit 1 'release bundle checksum manifest has an unexpected inventory.'
if [[ $checksum_backend == sha256sum ]]; then
  (cd "$script_dir" && sha256sum -c SHA256SUMS >/dev/null) || error_exit 1 'release bundle integrity verification failed.'
else
  (cd "$script_dir" && shasum -a 256 -c SHA256SUMS >/dev/null) || error_exit 1 'release bundle integrity verification failed.'
fi

for required_manifest_line in \
  '  "schema_version": "sop-geo-001-release-manifest-v1",' \
  '  "product": "SOP-GEO-001",' \
  "  \"version\": \"$version\"," \
  '  "r_interpreter_embedded": false,' \
  '  "software_runtime_closure_complete": true,'; do
  grep -Fqx "$required_manifest_line" "$release_manifest" || error_exit 1 'release manifest identity is invalid or unsupported.'
done
manifest_runtime_sha=$(sha256_file "$software_manifest") || error_exit 1 'could not hash software manifest.'
manifest_inventory_sha=$(sha256_file "$release_inventory") || error_exit 1 'could not hash release inventory.'
grep -Fqx "  \"software_tree_manifest_sha256\": \"$manifest_runtime_sha\"," "$release_manifest" || error_exit 1 'release manifest software-tree identity is invalid.'
grep -Fqx "  \"release_inventory_sha256\": \"$manifest_inventory_sha\"," "$release_manifest" || error_exit 1 'release manifest inventory identity is invalid.'
while IFS= read -r bundle_path; do
  grep -Fq "\"bundle_path\":\"$bundle_path\"" "$release_manifest" || error_exit 1 "release manifest omits bundle member: $bundle_path"
done < "$expected_bundle_files"

product_root="$HOME/.local/share/SOP-GEO-001"
releases_root="$product_root/releases"
release_root="$releases_root/$version"
launcher_target="$HOME/.local/bin/SOP-GEO-001"
install_manifest_target="$product_root/INSTALL_MANIFEST.json"

build_manifest() {
  local output=$1 map_sorted="$bundle_tmp/install_map.sorted.tsv"
  LC_ALL=C sort -t $'\t' -k2,2 "$install_map" > "$map_sorted"
  local launcher_sha engine_sha uninstaller_sha map_count map_index bundle_path installed_path mode source_sha comma
  launcher_sha=$(sha256_file "$script_dir/bin/SOP-GEO-001") || error_exit 1 'could not hash launcher.'
  engine_sha=$(sha256_file "$script_dir/engine/SOP_GEO_001_v$version.R") || error_exit 1 'could not hash engine.'
  uninstaller_sha=$(sha256_file "$script_dir/uninstall.sh") || error_exit 1 'could not hash uninstaller.'
  {
    printf '%s\n' '{' '  "schema_version": "sop-geo-001-install-manifest-v1",' '  "product": "SOP-GEO-001",' \
      "  \"version\": \"$version\"," "  \"active_release\": \"$version\"," '  "install_scope": "user",' \
      '  "launcher_path": ".local/bin/SOP-GEO-001",' "  \"launcher_sha256\": \"$launcher_sha\"," \
      "  \"engine_path\": \".local/share/SOP-GEO-001/releases/$version/SOP_GEO_001_v$version.R\"," \
      "  \"engine_sha256\": \"$engine_sha\"," '  "uninstaller_path": ".local/share/SOP-GEO-001/uninstall.sh",' \
      "  \"uninstaller_sha256\": \"$uninstaller_sha\"," '  "files": ['
    map_count=$(wc -l < "$map_sorted")
    map_index=0
    while IFS=$'\t' read -r bundle_path installed_path mode; do
      map_index=$((map_index + 1))
      comma=','
      [[ $map_index -eq $map_count ]] && comma=''
      source_sha=$(sha256_file "$script_dir/$bundle_path") || error_exit 1 "could not hash install source: $bundle_path"
      printf '    {"path":"%s","bundle_path":"%s","sha256":"%s","mode":"%s"}%s\n' "$installed_path" "$bundle_path" "$source_sha" "$mode" "$comma"
    done < "$map_sorted"
    printf '%s\n' '    ,{"path":".local/share/SOP-GEO-001/INSTALL_MANIFEST.json","bundle_path":null,"sha256":null,"mode":"0644"}' '  ]' '}'
  } > "$output" || error_exit 1 'could not write installation manifest.'
  chmod 0644 "$output" || error_exit 1 'could not set installation manifest mode.'
}

validate_existing_target() {
  local target_relative=$1 expected_sha=$2 expected_mode=$3 target="$HOME/$1" observed
  if [[ -e $target || -L $target ]]; then
    [[ -f $target && ! -L $target ]] || error_exit 1 "existing installation path is not a regular file: $target_relative"
    observed=$(sha256_file "$target") || error_exit 1 "could not hash existing installation file: $target_relative"
    [[ $observed == "$expected_sha" ]] || error_exit 1 "existing installation file has different content: $target_relative"
    [[ $(file_mode "$target") == "$expected_mode" ]] || error_exit 1 "existing installation file has different mode: $target_relative"
  fi
}

publish_new_file() {
  local source=$1 target_relative=$2 mode=$3 target="$HOME/$2" parent temporary observed source_sha
  validate_installation_parents_for "$target_relative"
  parent=$(dirname -- "$target")
  mkdir -p -- "$parent" || error_exit 1 "could not create install parent: $parent"
  validate_installation_parent "$parent"
  temporary=$(mktemp "$parent/.sop-geo-001-publish.XXXXXX") || error_exit 1 "could not stage install target: $target_relative"
  cp -- "$source" "$temporary" || error_exit 1 "could not stage install target: $target_relative"
  chmod "$mode" "$temporary" || error_exit 1 "could not set install target mode: $target_relative"
  source_sha=$(sha256_file "$source") || error_exit 1 "could not hash install source: $target_relative"
  observed=$(sha256_file "$temporary") || error_exit 1 "could not hash staged install target: $target_relative"
  [[ $observed == "$source_sha" ]] || error_exit 1 "staged install target failed identity: $target_relative"
  mv -f -- "$temporary" "$target" || error_exit 1 "could not publish install target: $target_relative"
}

parse_manifest_scalar() {
  local key=$1 path=$2
  awk -F '"' -v key="$key" '$0 ~ "^  \"" key "\":" { print $4; exit }' "$path"
}

build_installed_map() {
  local inventory_path=$1 runtime_path=$2 installed_version=$3 output=$4
  local line stable class authority reference bundle disposition installed mode required path role digest
  [[ -f $inventory_path && -f $runtime_path ]] || return 1
  [[ $(head -n 1 "$inventory_path") == $'stable_id\tmember_class\tsource_authority\tsource_reference\tbundle_path\tinstall_disposition\tinstalled_relative_path\tmode\trequired' ]] || return 1
  [[ $(head -n 1 "$runtime_path") == $'relative_posix_path\trole\tsha256' ]] || return 1
  : > "$output"
  while IFS= read -r line; do
    [[ -n $line ]] || continue
    line=${line//$'	'/$'\x1f'}
    IFS=$'\x1f' read -r stable class authority reference bundle disposition installed mode required <<< "$line"
    [[ $disposition == installed ]] || continue
    if [[ $stable == runtime_tree ]]; then
      while IFS=$'\t' read -r path role digest; do
        [[ -n $path ]] || continue
        printf 'engine/%s\t.local/share/SOP-GEO-001/releases/%s/%s\t0644\n' "$path" "$installed_version" "$path" >> "$output"
      done < <(tail -n +2 "$runtime_path")
    else
      installed=$(expand_version_template "$installed" "$installed_version") || return 1
      printf '%s\t%s\t%s\n' "$bundle" "$installed" "$mode" >> "$output"
    fi
  done < <(tail -n +2 "$inventory_path")
  LC_ALL=C sort -u -t $'\t' -k2,2 "$output" -o "$output"
}

validate_installed_state() {
  local manifest=$install_manifest_target old_version active_release release_dir old_map records target installed_path bundle_path digest mode
  [[ -f $manifest && ! -L $manifest ]] || error_exit 1 'existing installation manifest is missing or unsafe.'
  grep -Fqx '  "schema_version": "sop-geo-001-install-manifest-v1",' "$manifest" || error_exit 1 'existing installation manifest is invalid.'
  grep -Fqx '  "product": "SOP-GEO-001",' "$manifest" || error_exit 1 'existing installation manifest is invalid.'
  old_version=$(parse_manifest_scalar version "$manifest")
  active_release=$(parse_manifest_scalar active_release "$manifest")
  [[ $old_version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || error_exit 1 'existing installation version is invalid.'
  [[ -n $active_release ]] || active_release=$old_version
  [[ $active_release == "$old_version" ]] || error_exit 1 'existing installation active release is invalid.'
  release_dir="$releases_root/$old_version"
  [[ -d $release_dir && ! -L $release_dir ]] || error_exit 1 'existing active release directory is missing or unsafe.'
  [[ -f $launcher_target && ! -L $launcher_target ]] || error_exit 1 'existing launcher is missing or unsafe.'
  [[ -f "$product_root/uninstall.sh" && ! -L "$product_root/uninstall.sh" ]] || error_exit 1 'existing uninstaller is missing or unsafe.'
  [[ -f "$product_root/dependency_preflight.sh" && ! -L "$product_root/dependency_preflight.sh" ]] || error_exit 1 'existing dependency preflight is missing or unsafe.'
  old_map="$bundle_tmp/installed-map.tsv"
  build_installed_map "$release_dir/release_inventory.tsv" "$release_dir/software_tree_manifest.tsv" "$old_version" "$old_map" ||
    error_exit 1 'existing release inventory or runtime manifest is invalid.'
  records="$bundle_tmp/installed-records.tsv"
  awk -F '"' '/^    \{"path":/ && !/"bundle_path":null/ { print $4 "\t" $8 "\t" $12 "\t" $16 }' "$manifest" > "$records"
  [[ -s $records ]] || error_exit 1 'existing installation manifest has no managed-file records.'
  awk -F $'\t' '{ print $2 "\t" $1 "\t" $3 }' "$old_map" | LC_ALL=C sort -u > "$bundle_tmp/expected-installed-records.tsv"
  awk -F $'\t' '{ print $1 "\t" $2 "\t" $4 }' "$records" | LC_ALL=C sort -u > "$bundle_tmp/observed-installed-records.tsv"
  if ! cmp -s "$bundle_tmp/expected-installed-records.tsv" "$bundle_tmp/observed-installed-records.tsv"; then
    error_exit 1 'existing installation manifest does not match its release inventory.'
  fi
  while IFS=$'\t' read -r installed_path bundle_path digest mode; do
    safe_relative_path "$installed_path" || error_exit 1 'existing installation manifest contains an unsafe path.'
    [[ $digest =~ ^[0-9a-f]{64}$ ]] || error_exit 1 'existing installation manifest contains an invalid digest.'
    [[ $mode == 0644 || $mode == 0755 ]] || error_exit 1 'existing installation manifest contains an invalid mode.'
    target="$HOME/$installed_path"
    [[ -f $target && ! -L $target ]] || error_exit 1 "existing managed file is missing or unsafe: $installed_path"
    [[ $(sha256_file "$target") == "$digest" ]] || error_exit 1 "existing managed file identity differs: $installed_path"
    [[ $(file_mode "$target") == "$mode" ]] || error_exit 1 "existing managed file mode differs: $installed_path"
  done < "$records"
  [[ "$(HOME=$HOME "$launcher_target" --version 2>/dev/null)" == "SOP-GEO-001 $old_version" ]] || error_exit 1 'existing launcher self-check failed.'
  ACTIVE_VERSION=$old_version
  ACTIVE_RELEASE_DIR=$release_dir
}

install_manifest_work="$bundle_tmp/INSTALL_MANIFEST.json"
build_manifest "$install_manifest_work"

if [[ $operation == '--install' ]]; then
  if [[ -e $product_root || -L $product_root || -e $launcher_target || -L $launcher_target ]]; then
    validate_installed_state
    if [[ $ACTIVE_VERSION != "$version" ]]; then
      error_exit 1 "SOP-GEO-001 $ACTIVE_VERSION is already installed; use ./SOP-GEO-001 --upgrade from the current $version bundle."
    fi
  fi
  while IFS=$'\t' read -r bundle_path installed_path mode; do
    source_sha=$(sha256_file "$script_dir/$bundle_path") || error_exit 1 "could not hash install source: $bundle_path"
    validate_existing_target "$installed_path" "$source_sha" "$mode"
    validate_installation_parents_for "$installed_path"
  done < "$install_map"
  validate_existing_target '.local/share/SOP-GEO-001/INSTALL_MANIFEST.json' "$(sha256_file "$install_manifest_work")" 0644
  while IFS=$'\t' read -r bundle_path installed_path mode; do
    [[ $installed_path == '.local/bin/SOP-GEO-001' ]] && continue
    publish_new_file "$script_dir/$bundle_path" "$installed_path" "$mode"
  done < "$install_map"
  publish_new_file "$install_manifest_work" '.local/share/SOP-GEO-001/INSTALL_MANIFEST.json' 0644
  publish_new_file "$script_dir/bin/SOP-GEO-001" '.local/bin/SOP-GEO-001' 0755
  [[ "$(HOME=$HOME "$launcher_target" --version 2>/dev/null)" == "SOP-GEO-001 $version" ]] || error_exit 1 'installed launcher self-check failed.'
  printf 'SUCCESS: SOP-GEO-001 %s installed.\n' "$version"
  printf '%s\n' 'Run: SOP-GEO-001 --doctor' 'Run: SOP-GEO-001 GSE325374'
  exit 0
fi

validate_installed_state
if [[ $ACTIVE_VERSION == "$version" ]]; then
  error_exit 1 "SOP-GEO-001 $version is already active; use --install only to verify the same bundle."
fi
[[ ! -e $release_root && ! -L $release_root ]] || error_exit 1 "target release already exists: $version"
validate_installation_parent "$HOME/.local"
validate_installation_parent "$HOME/.local/bin"
validate_installation_parent "$HOME/.local/share"
validate_installation_parent "$product_root"
validate_installation_parent "$releases_root"

transaction_root=$(mktemp -d "$releases_root/.sop-geo-001-upgrade.XXXXXX") || error_exit 1 'could not create upgrade staging directory.'
transaction_failed=1
upgrade_cleanup() {
  if [[ $transaction_failed -eq 1 ]]; then
    rm -rf -- "$release_root" "$transaction_root"
  else
    rm -rf -- "$transaction_root"
  fi
  rm -rf -- "$bundle_tmp"
}
trap upgrade_cleanup EXIT
staged_release="$transaction_root/release"
mkdir -p -- "$staged_release" "$transaction_root/control" "$transaction_root/backup" || error_exit 1 'could not create upgrade staging paths.'

while IFS=$'\t' read -r bundle_path installed_path mode; do
  source="$script_dir/$bundle_path"
  source_sha=$(sha256_file "$source") || error_exit 1 "could not hash upgrade source: $bundle_path"
  case $installed_path in
    .local/share/SOP-GEO-001/releases/$version/*)
      relative=${installed_path#".local/share/SOP-GEO-001/releases/$version/"}
      mkdir -p -- "$staged_release/$(dirname -- "$relative")"
      cp -- "$source" "$staged_release/$relative" || error_exit 1 "could not stage upgrade runtime: $relative"
      chmod "$mode" "$staged_release/$relative"
      [[ $(sha256_file "$staged_release/$relative") == "$source_sha" ]] || error_exit 1 "staged upgrade runtime identity failed: $relative"
      ;;
    .local/share/SOP-GEO-001/dependency_preflight.sh)
      cp -- "$source" "$transaction_root/control/dependency_preflight.sh" || error_exit 1 'could not stage upgrade dependency preflight.'
      chmod 0755 "$transaction_root/control/dependency_preflight.sh"
      ;;
    .local/share/SOP-GEO-001/uninstall.sh)
      cp -- "$source" "$transaction_root/control/uninstall.sh" || error_exit 1 'could not stage upgrade uninstaller.'
      chmod 0755 "$transaction_root/control/uninstall.sh"
      ;;
    .local/bin/SOP-GEO-001)
      cp -- "$source" "$transaction_root/launcher" || error_exit 1 'could not stage upgrade launcher.'
      chmod 0755 "$transaction_root/launcher"
      ;;
    *) error_exit 1 "release inventory produced an unsupported upgrade target: $installed_path" ;;
  esac
done < "$install_map"
cp -- "$install_manifest_work" "$transaction_root/control/INSTALL_MANIFEST.json" || error_exit 1 'could not stage upgrade installation manifest.'
chmod 0644 "$transaction_root/control/INSTALL_MANIFEST.json"
[[ -x "$transaction_root/launcher" && -f "$staged_release/SOP_GEO_001_v$version.R" ]] || error_exit 1 'upgrade staging is incomplete.'

mv -- "$staged_release" "$release_root" || error_exit 1 'could not publish staged upgrade release.'
[[ "$(HOME=$HOME "$transaction_root/launcher" --version 2>/dev/null)" == "SOP-GEO-001 $version" ]] || error_exit 1 'candidate launcher self-check failed.'
doctor_status=0
HOME="$HOME" "$transaction_root/launcher" --doctor >"$transaction_root/candidate-doctor.out" 2>"$transaction_root/candidate-doctor.err" || doctor_status=$?
[[ $doctor_status -eq 0 || $doctor_status -eq 1 ]] || error_exit 1 'candidate launcher local validation failed.'

for control in dependency_preflight.sh uninstall.sh; do
  target="$product_root/$control"
  cp -- "$target" "$transaction_root/backup/$control" || error_exit 1 "could not back up installed control file: $control"
done
cp -- "$install_manifest_target" "$transaction_root/backup/INSTALL_MANIFEST.json" || error_exit 1 'could not back up installed control manifest.'
cp -- "$launcher_target" "$transaction_root/backup/launcher" || error_exit 1 'could not back up installed launcher.'

publish_replacement() {
  local source=$1 target=$2 mode=$3 temporary
  temporary=$(mktemp "$(dirname -- "$target")/.sop-geo-001-control.XXXXXX") || return 1
  cp -- "$source" "$temporary" || return 1
  chmod "$mode" "$temporary" || return 1
  mv -f -- "$temporary" "$target" || return 1
}

restore_transaction() {
  publish_replacement "$transaction_root/backup/dependency_preflight.sh" "$product_root/dependency_preflight.sh" 0755 || true
  publish_replacement "$transaction_root/backup/uninstall.sh" "$product_root/uninstall.sh" 0755 || true
  publish_replacement "$transaction_root/backup/INSTALL_MANIFEST.json" "$install_manifest_target" 0644 || true
  publish_replacement "$transaction_root/backup/launcher" "$launcher_target" 0755 || true
  rm -rf -- "$release_root"
}

if ! publish_replacement "$transaction_root/control/dependency_preflight.sh" "$product_root/dependency_preflight.sh" 0755 ||
   ! publish_replacement "$transaction_root/control/uninstall.sh" "$product_root/uninstall.sh" 0755 ||
   ! publish_replacement "$transaction_root/control/INSTALL_MANIFEST.json" "$install_manifest_target" 0644 ||
   ! publish_replacement "$transaction_root/launcher" "$launcher_target" 0755; then
  restore_transaction
  error_exit 1 'upgrade publication failed; the previous launcher and active release were restored.'
fi

if [[ "$(HOME=$HOME "$launcher_target" --version 2>/dev/null)" != "SOP-GEO-001 $version" ]]; then
  restore_transaction
  error_exit 1 'upgrade final launcher validation failed; the previous launcher and active release were restored.'
fi
doctor_status=0
HOME="$HOME" "$launcher_target" --doctor >"$transaction_root/final-doctor.out" 2>"$transaction_root/final-doctor.err" || doctor_status=$?
if [[ $doctor_status -ne 0 && $doctor_status -ne 1 ]]; then
  restore_transaction
  error_exit 1 'upgrade final local validation failed; the previous launcher and active release were restored.'
fi

rm -rf -- "$ACTIVE_RELEASE_DIR" || {
  restore_transaction
  error_exit 1 'upgrade completed validation but could not remove the previous active release; the previous installation was restored.'
}
transaction_failed=0
printf 'SUCCESS: SOP-GEO-001 upgraded from %s to %s.\n' "$ACTIVE_VERSION" "$version"
printf '%s\n' 'Run: SOP-GEO-001 --doctor' 'Run: SOP-GEO-001 GSE325374'
