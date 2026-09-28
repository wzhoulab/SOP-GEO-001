#!/usr/bin/env bash

# Deterministic user-space SOP-GEO-001 release builder. The software-tree and
# release inventories are the only member authorities; this script expands
# them, validates every source/staging/archive identity, and emits no network
# or repository metadata.

set -uo pipefail
export LC_ALL=C

error_exit() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) ||
  error_exit 'could not resolve the bundle-builder directory.'
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) ||
  error_exit 'could not resolve the repository root.'

if [[ $# -ne 1 ]]; then
  printf 'Usage: bash scripts/build_release_bundle.sh OUTPUT_DIRECTORY\n' >&2
  exit 2
fi

output_dir=$1
version=''
version_line_count=0
while IFS= read -r version_line || [[ -n $version_line ]]; do
  version=$version_line
  version_line_count=$((version_line_count + 1))
done < "$repo_root/VERSION"
if [[ $version_line_count -ne 1 || ! $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  error_exit 'VERSION must contain exactly one semantic version.'
fi

bundle_name="SOP-GEO-001-v${version}"
bundle_destination="$output_dir/$bundle_name"
archive_destination="$output_dir/$bundle_name.tar.gz"
archive_checksum_destination="$output_dir/$bundle_name.tar.gz.sha256"
engine_filename="SOP_GEO_001_v${version}.R"
software_manifest_source="$repo_root/software_tree_manifest.tsv"
release_inventory_source="$repo_root/packaging/release_inventory.tsv"
dependency_manifest_source="$repo_root/config/dependency_manifest.tsv"
host_dependencies_source="$repo_root/config/product_dependencies.tsv"
dependency_preflight="$repo_root/packaging/dependency_preflight.sh"

[[ -f $dependency_preflight && ! -L $dependency_preflight && -r $dependency_preflight ]] ||
  error_exit 'canonical dependency preflight is missing or unsafe.'
bash "$dependency_preflight" --hosts "$host_dependencies_source" Bash ||
  error_exit 'declared host runtime preflight failed.'
bash "$dependency_preflight" --require "$dependency_manifest_source" SYSTEM_BUILD packaging.builder ||
  error_exit 'canonical SYSTEM_BUILD dependency preflight failed.'
builder_os=$(uname -s 2>/dev/null) ||
  error_exit 'could not resolve the builder operating system.'
builder_arch=$(uname -m 2>/dev/null) ||
  error_exit 'could not resolve the builder architecture.'
if [[ $builder_os != 'Linux' &&
      ! ( $builder_os == 'Darwin' && $builder_arch == 'arm64' ) ]]; then
  printf '%s\n' \
    'UNSUPPORTED_BY_AUTHORITY: deterministic release-archive construction requires Linux/WSL or native macOS arm64.' >&2
  exit 2
fi
if ! tar --version 2>/dev/null | grep -Fq 'GNU tar'; then
  printf '%s\n' \
    'UNSUPPORTED_BY_AUTHORITY: deterministic release-archive construction requires GNU tar.' >&2
  exit 2
fi

mkdir -p -- "$output_dir" || error_exit "could not create output directory: $output_dir"
output_dir=$(CDPATH= cd -- "$output_dir" && pwd -P) ||
  error_exit "could not resolve output directory: $output_dir"
bundle_destination="$output_dir/$bundle_name"
archive_destination="$output_dir/$bundle_name.tar.gz"
archive_checksum_destination="$output_dir/$bundle_name.tar.gz.sha256"
for destination in "$bundle_destination" "$archive_destination" "$archive_checksum_destination"; do
  if [[ -e $destination || -L $destination ]]; then
    error_exit "release output already exists: $destination"
  fi
done

safe_relative_path() {
  local path=$1
  [[ -n $path && $path != /* && $path != *$'\t'* && $path != *$'\r'* &&
    $path != *$'\n'* && $path != *//* ]] || return 1
  [[ $path != */ && $path != . && $path != .. && $path != ./* &&
    $path != ../* && $path != */./* && $path != */../* &&
    $path != */. && $path != */.. ]] || return 1
  return 0
}

validate_software_manifest() {
  local header entrypoint_count=0 previous=''
  IFS= read -r header < "$software_manifest_source" ||
    error_exit 'software-tree manifest is missing or empty.'
  [[ $header == $'relative_posix_path\trole\tsha256' ]] ||
    error_exit 'software-tree manifest header is invalid.'
  awk -F '\t' 'NR > 1 && NF != 3 { exit 1 }' "$software_manifest_source" ||
    error_exit 'software-tree manifest contains malformed rows.'
  local seen_paths=$'\n'
  while IFS=$'\t' read -r relative_path role source_sha; do
    [[ -n $relative_path ]] || continue
    [[ $seen_paths != *$'\n'"$relative_path"$'\n'* ]] ||
      error_exit "software-tree manifest path is duplicated: $relative_path"
    seen_paths+="$relative_path"$'\n'
    safe_relative_path "$relative_path" ||
      error_exit "software-tree manifest path is unsafe: $relative_path"
    [[ $role == R_ENTRYPOINT || $role == R_MODULE ||
      $role == R_RUNTIME_RESOURCE ]] ||
      error_exit "software-tree manifest role is invalid: $role"
    [[ $source_sha =~ ^[0-9a-f]{64}$ ]] ||
      error_exit "software-tree manifest digest is invalid: $relative_path"
    if [[ -n $previous && "$relative_path" < "$previous" ]]; then
      error_exit 'software-tree manifest rows are not in canonical order.'
    fi
    previous=$relative_path
    if [[ $role == R_ENTRYPOINT ]]; then
      entrypoint_count=$((entrypoint_count + 1))
      [[ $relative_path == "$engine_filename" ]] ||
        error_exit 'software-tree manifest entrypoint does not match VERSION.'
    fi
  done < <(tail -n +2 "$software_manifest_source")
  [[ $entrypoint_count -eq 1 ]] ||
    error_exit 'software-tree manifest must contain exactly one entrypoint.'
}

validate_release_inventory() {
  local header previous='' stable_id member_class source_authority source_reference
  local bundle_path install_disposition installed_relative_path mode required
  IFS= read -r header < "$release_inventory_source" ||
    error_exit 'release inventory is missing or empty.'
  [[ $header == $'stable_id\tmember_class\tsource_authority\tsource_reference\tbundle_path\tinstall_disposition\tinstalled_relative_path\tmode\trequired' ]] ||
    error_exit 'release inventory header is invalid.'
  awk -F '\t' 'NR > 1 && NF != 9 { exit 1 }' "$release_inventory_source" ||
    error_exit 'release inventory contains malformed rows.'
  [[ $(awk -F '\t' 'NR > 1 && $1 == "runtime_tree" { n++ } END { print n + 0 }' "$release_inventory_source") -eq 1 ]] ||
    error_exit 'release inventory must contain one runtime_tree expansion row.'
  local stable_ids=$'\n' bundle_paths=$'\n' installed_paths=$'\n'
  while IFS= read -r inventory_line; do
    [[ -n $inventory_line ]] || continue
    inventory_line=${inventory_line//$'\t'/$'\x1f'}
    IFS=$'\x1f' read -r stable_id member_class source_authority source_reference \
      bundle_path install_disposition installed_relative_path mode required <<< "$inventory_line"
    [[ $stable_ids != *$'\n'"$stable_id"$'\n'* ]] ||
      error_exit "release inventory stable_id is duplicated: $stable_id"
    stable_ids+="$stable_id"$'\n'
    if [[ -n $previous && "$stable_id" < "$previous" ]]; then
      error_exit 'release inventory rows are not in canonical order.'
    fi
    previous=$stable_id
    [[ $member_class =~ ^[A-Z0-9_]+$ ]] || error_exit "invalid release member class: $stable_id"
    [[ $source_authority == repository || $source_authority == software_tree_manifest ||
      $source_authority == builder ]] || error_exit "invalid release source authority: $stable_id"
    [[ $install_disposition == installed || $install_disposition == bundle_only ]] ||
      error_exit "invalid install disposition: $stable_id"
    [[ $mode == 0644 || $mode == 0755 ]] || error_exit "invalid release mode: $stable_id"
    [[ $required == TRUE ]] || error_exit "release inventory required must be TRUE: $stable_id"
    if [[ $bundle_path == *'{relative_posix_path}'* ]]; then
      [[ $stable_id == runtime_tree && $source_reference == software_tree_manifest.tsv ]] ||
        error_exit "only runtime_tree may use the runtime path template: $stable_id"
    else
      safe_relative_path "$bundle_path" || error_exit "unsafe bundle path: $stable_id"
      [[ $bundle_paths != *$'\n'"$bundle_path"$'\n'* ]] ||
        error_exit "release bundle path is duplicated: $bundle_path"
      bundle_paths+="$bundle_path"$'\n'
    fi
    if [[ $install_disposition == installed ]]; then
      safe_relative_path "$installed_relative_path" ||
        error_exit "unsafe installed path: $stable_id"
    [[ $installed_relative_path == *'{version}'* ||
        $installed_relative_path == *"$version"* ||
        $installed_relative_path == '.local/bin/SOP-GEO-001' ||
        $installed_relative_path == '.local/share/SOP-GEO-001/lifecycle.py' ]] ||
        error_exit "installed path does not identify release version: $stable_id"
      [[ $installed_paths != *$'\n'"$installed_relative_path"$'\n'* ]] ||
        error_exit "installed path is duplicated: $stable_id"
      installed_paths+="$installed_relative_path"$'\n'
    else
      [[ -z $installed_relative_path ]] || error_exit "bundle-only member has installed path: $stable_id"
    fi
  done < <(tail -n +2 "$release_inventory_source")
}

validate_software_manifest
validate_release_inventory

build_root=$(mktemp -d "$output_dir/.sop-geo-001-build.XXXXXX") ||
  error_exit 'could not create release staging directory.'
cleanup() { rm -rf -- "$build_root"; }
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

bundle_root="$build_root/$bundle_name"
mkdir -p -- "$bundle_root/bin" "$bundle_root/engine" ||
  error_exit 'could not create release staging directories.'
resolved_data="$build_root/resolved.tsv"
: > "$resolved_data" || error_exit 'could not create resolved release inventory.'

sha256_file() {
  local result
  result=$(sha256sum -- "$1") || return 1
  printf '%s\n' "${result%% *}"
}

expand_version_template() {
  local path=$1
  path=${path//\{version\}/$version}
  [[ $path != *'{'* && $path != *'}'* ]] ||
    error_exit "release inventory contains an unresolved installed-path template: $1"
  printf '%s\n' "$path"
}

file_link_count() {
  if [[ $builder_os == 'Darwin' ]]; then
    stat -f '%l' -- "$1"
  else
    stat -c '%h' -- "$1"
  fi
}

file_mode() {
  if [[ $builder_os == 'Darwin' ]]; then
    stat -f '%Lp' -- "$1"
  else
    stat -c '%a' -- "$1"
  fi
}

relative_regular_files() {
  local root=$1 path
  while IFS= read -r path; do
    printf '%s\n' "${path#"$root"/}"
  done < <(find "$root" -type f -print)
}

copy_payload() {
  local source=$1 destination=$2 mode=$3 source_sha observed_sha
  [[ -f $source && ! -L $source && -r $source ]] ||
    error_exit "release source is missing, unreadable or unsafe: $source"
  [[ $(file_link_count "$source") == 1 ]] ||
    error_exit "release source is a hardlink rather than an independent regular file: $source"
  source_sha=$(sha256_file "$source") || error_exit "could not hash release source: $source"
  mkdir -p -- "$(dirname -- "$destination")" || error_exit "could not create staging parent: $destination"
  cp -- "$source" "$destination" || error_exit "could not stage release member: $destination"
  chmod "$mode" "$destination" || error_exit "could not set release member mode: $destination"
  observed_sha=$(sha256_file "$destination") || error_exit "could not hash staged release member: $destination"
  [[ $source_sha == "$observed_sha" ]] || error_exit "source/staging digest mismatch: $source"
  if [[ -n ${installed_path_current:-} ]]; then
    resolved_installed_path=$(expand_version_template "$installed_path_current") || exit 1
  else
    resolved_installed_path='-'
  fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$stable_id_current" "$class_current" "$authority_current" "$reference_current" \
    "$bundle_path_current" "$disposition_current" "$resolved_installed_path" \
    "$mode_current" "$required_current" "$source_sha" "$observed_sha" >> "$resolved_data"
}

while IFS= read -r inventory_line; do
  [[ -n $inventory_line ]] || continue
  inventory_line=${inventory_line//$'\t'/$'\x1f'}
  IFS=$'\x1f' read -r stable_id_current class_current authority_current reference_current \
    bundle_path_current disposition_current installed_path_current mode_current required_current <<< "$inventory_line"
  [[ -n $stable_id_current ]] || continue
  if [[ $stable_id_current == runtime_tree ]]; then
    while IFS=$'\t' read -r runtime_path runtime_role runtime_sha; do
      [[ -n $runtime_path ]] || continue
      runtime_bundle_path="engine/$runtime_path"
      runtime_installed_path=".local/share/SOP-GEO-001/releases/$version/$runtime_path"
      safe_relative_path "$runtime_bundle_path" || error_exit "unsafe expanded runtime path: $runtime_path"
      [[ -z $(awk -F '\t' -v path="$runtime_bundle_path" '$5 == path { print 1 }' "$resolved_data") ]] ||
        error_exit "expanded runtime path collides with a release member: $runtime_bundle_path"
      source_path="$repo_root/$runtime_path"
      [[ -f $source_path && ! -L $source_path ]] || error_exit "runtime member is missing: $runtime_path"
      [[ $(file_link_count "$source_path") == 1 ]] ||
        error_exit "runtime member is a hardlink rather than an independent regular file: $runtime_path"
      observed_source_sha=$(sha256_file "$source_path") || error_exit "could not hash runtime member: $runtime_path"
      [[ $observed_source_sha == "$runtime_sha" ]] || error_exit "runtime source digest drift: $runtime_path"
      destination="$bundle_root/$runtime_bundle_path"
      mkdir -p -- "$(dirname -- "$destination")" || error_exit "could not create runtime staging parent: $runtime_path"
      cp -- "$source_path" "$destination" || error_exit "could not stage runtime member: $runtime_path"
      chmod 0644 "$destination" || error_exit "could not set runtime member mode: $runtime_path"
      [[ $(file_link_count "$destination") == 1 ]] ||
        error_exit "runtime staging member is a hardlink: $runtime_path"
      staged_sha=$(sha256_file "$destination") || error_exit "could not hash staged runtime member: $runtime_path"
      [[ $staged_sha == "$runtime_sha" ]] || error_exit "runtime staging digest mismatch: $runtime_path"
      printf '%s\t%s\tsoftware_tree_manifest\t%s\t%s\tinstalled\t%s\t0644\tTRUE\t%s\t%s\n' \
        "runtime:$runtime_path" "$runtime_role" "$runtime_path" "$runtime_bundle_path" \
        "$runtime_installed_path" "$runtime_sha" "$staged_sha" >> "$resolved_data"
    done < <(tail -n +2 "$software_manifest_source")
    continue
  fi
  if [[ $authority_current == builder ]]; then
    if [[ -n ${installed_path_current:-} ]]; then
      resolved_installed_path=$(expand_version_template "$installed_path_current") || exit 1
    else
      resolved_installed_path='-'
    fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t-\t-\n' \
      "$stable_id_current" "$class_current" "$authority_current" "$reference_current" \
      "$bundle_path_current" "$disposition_current" "$resolved_installed_path" \
      "$mode_current" "$required_current" >> "$resolved_data"
    continue
  fi
  source_path="$repo_root/$reference_current"
  destination="$bundle_root/$bundle_path_current"
  copy_payload "$source_path" "$destination" "$mode_current"
done < <(tail -n +2 "$release_inventory_source")

release_manifest_path="$bundle_root/RELEASE_MANIFEST.json"
checksums_path="$bundle_root/SHA256SUMS"
printf '%s\n' \
  '{' \
  '  "schema_version": "sop-geo-001-release-manifest-v1",' \
  '  "product": "SOP-GEO-001",' \
  "  \"version\": \"$version\"," \
  '  "supported_platform": "WSL x86_64 + native macOS arm64",' \
  '  "r_interpreter_embedded": false,' \
  '  "software_runtime_closure_complete": true,' \
  "  \"software_tree_manifest_sha256\": \"$(sha256_file "$software_manifest_source")\"," \
  "  \"software_tree_composite_identity\": \"SOP_GEO_SOFTWARE_TREE_SHA256_V1:$(sha256_file "$software_manifest_source")\"," \
  "  \"release_inventory_sha256\": \"$(sha256_file "$release_inventory_source")\"," \
  '  "members": [' \
  > "$release_manifest_path" || error_exit 'could not start release manifest.'

resolved_sorted="$build_root/resolved.sorted.tsv"
LC_ALL=C sort -t $'\t' -k1,1 "$resolved_data" > "$resolved_sorted" ||
  error_exit 'could not order resolved release members.'
member_count=$(wc -l < "$resolved_sorted")
member_index=0
while IFS=$'\t' read -r stable_id member_class source_authority source_reference bundle_path \
    install_disposition installed_relative_path mode required source_sha bundle_sha; do
  member_index=$((member_index + 1))
  comma=','
  [[ $member_index -eq $member_count ]] && comma=''
  json_source_sha='null'
  json_bundle_sha='null'
  [[ $source_sha != '-' ]] && json_source_sha="\"$source_sha\""
  [[ $bundle_sha != '-' ]] && json_bundle_sha="\"$bundle_sha\""
  printf '    {"stable_id":"%s","member_class":"%s","source_authority":"%s","source_reference":"%s","source_sha256":%s,"bundle_path":"%s","bundle_sha256":%s,"install_disposition":"%s","installed_relative_path":"%s","mode":"%s","required":true}%s\n' \
    "$stable_id" "$member_class" "$source_authority" "$source_reference" \
    "$json_source_sha" "$bundle_path" "$json_bundle_sha" "$install_disposition" \
    "$installed_relative_path" "$mode" "$comma" >> "$release_manifest_path"
done < "$resolved_sorted"
printf '%s\n' '  ]' '}' >> "$release_manifest_path"
chmod 0644 "$release_manifest_path" || error_exit 'could not set release manifest mode.'

checksum_paths="$build_root/checksum_paths.txt"
awk -F '\t' '$5 != "SHA256SUMS" { print $5 }' "$resolved_sorted" | LC_ALL=C sort -u > "$checksum_paths"
: > "$checksums_path" || error_exit 'could not create SHA256SUMS.'
while IFS= read -r payload_path; do
  [[ -n $payload_path ]] || continue
  payload_sha=$(sha256_file "$bundle_root/$payload_path") || error_exit "could not hash payload: $payload_path"
  printf '%s  %s\n' "$payload_sha" "$payload_path" >> "$checksums_path"
done < "$checksum_paths"
chmod 0644 "$checksums_path" || error_exit 'could not set checksum-manifest mode.'
if ! (cd "$bundle_root" && sha256sum -c SHA256SUMS >/dev/null); then
  error_exit 'staged payload checksum validation failed.'
fi

expected_files="$build_root/expected_files.txt"
awk -F '\t' '{ print $5 }' "$resolved_sorted" | LC_ALL=C sort -u > "$expected_files"
printf '%s\n' RELEASE_MANIFEST.json SHA256SUMS >> "$expected_files"
LC_ALL=C sort -u -o "$expected_files" "$expected_files"
actual_files="$build_root/actual_files.txt"
relative_regular_files "$bundle_root" | LC_ALL=C sort > "$actual_files"
cmp -s "$expected_files" "$actual_files" || error_exit 'staging contains missing or unexpected files.'
staging_unsafe_type=$(find "$bundle_root" ! -type f ! -type d -print -quit)
[[ -z $staging_unsafe_type ]] || error_exit "staging contains an unauthorized file type: ${staging_unsafe_type#"$bundle_root/"}"
while IFS=$'\t' read -r stable_id member_class source_authority source_reference bundle_path \
    install_disposition installed_relative_path mode required source_sha bundle_sha; do
  [[ -f $bundle_root/$bundle_path && ! -L $bundle_root/$bundle_path ]] ||
    error_exit "staged member is not a regular file: $bundle_path"
  [[ $(file_link_count "$bundle_root/$bundle_path") == 1 ]] ||
    error_exit "staged member is a hardlink: $bundle_path"
  actual_mode=$(printf '%04d' "$(file_mode "$bundle_root/$bundle_path" 2>/dev/null)") ||
    error_exit "could not inspect staged member mode: $bundle_path"
  [[ $actual_mode == "$mode" ]] || error_exit "staged member mode mismatch: $bundle_path"
done < "$resolved_sorted"

archive_staging="$build_root/$bundle_name.tar.gz"
(
  cd "$build_root" || exit 1
  LC_ALL=C tar --sort=name --mtime='@0' --owner=0 --group=0 --numeric-owner \
    --format=ustar -cf - "$bundle_name" |
    gzip -n > "$archive_staging"
) || error_exit 'could not create deterministic release archive.'

extraction_root="$build_root/extracted"
mkdir -p -- "$extraction_root" || error_exit 'could not create archive validation directory.'
tar --extract --file "$archive_staging" --directory "$extraction_root" --no-same-owner --no-same-permissions ||
  error_exit 'release archive extraction validation failed.'
extracted_bundle="$extraction_root/$bundle_name"
[[ -d $extracted_bundle && ! -L $extracted_bundle ]] || error_exit 'archive root is missing or unsafe.'
archive_symlink=$(find "$extracted_bundle" -type l -print -quit)
[[ -z $archive_symlink ]] || error_exit 'release archive contains a symlink.'
archive_unsafe_type=$(find "$extracted_bundle" ! -type f ! -type d -print -quit)
[[ -z $archive_unsafe_type ]] || error_exit 'release archive contains an unauthorized file type.'
relative_regular_files "$extracted_bundle" | LC_ALL=C sort > "$build_root/extracted_files.txt"
cmp -s "$expected_files" "$build_root/extracted_files.txt" ||
  error_exit 'archive inventory contains missing or unexpected files.'
if ! (cd "$extracted_bundle" && sha256sum -c SHA256SUMS >/dev/null); then
  error_exit 'archive extraction payload checksum validation failed.'
fi
while IFS= read -r payload_path; do
  [[ $(file_link_count "$extracted_bundle/$payload_path") == 1 ]] ||
    error_exit "archive extraction contains a hardlink: $payload_path"
done < "$expected_files"

mv -- "$bundle_root" "$bundle_destination" || error_exit 'could not publish release directory.'
mv -- "$archive_staging" "$archive_destination" || error_exit 'could not publish release archive.'
archive_sha=$(sha256_file "$archive_destination") || error_exit 'could not hash release archive.'
printf '%s  %s\n' "$archive_sha" "$bundle_name.tar.gz" > "$archive_checksum_destination" ||
  error_exit 'could not write archive checksum sidecar.'

printf 'Built release directory: %s\n' "$bundle_destination"
printf 'Built release archive: %s\n' "$archive_destination"
printf 'Archive SHA-256: %s\n' "$archive_sha"
