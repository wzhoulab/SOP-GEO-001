#!/usr/bin/env bash

# Build the fixed current SOP-GEO-001 WSL/Linux and macOS user-space bundle
# without network access. VERSION is the single source for bundle and launcher
# version identity.

set -uo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || {
  printf 'ERROR: could not resolve the bundle-builder directory\n' >&2
  exit 1
}
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || {
  printf 'ERROR: could not resolve the repository root\n' >&2
  exit 1
}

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
  printf 'ERROR: VERSION must contain exactly one semantic version.\n' >&2
  exit 1
fi
engine_filename="SOP_GEO_001_v${version}.R"
bundle_name="SOP-GEO-001-v${version}"
bundle_destination="$output_dir/$bundle_name"
archive_destination="$output_dir/$bundle_name.tar.gz"
archive_checksum_destination="$output_dir/$bundle_name.tar.gz.sha256"

for command_name in sha256sum tar gzip cmp Rscript uname grep; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    printf 'ERROR: required build command was not found on PATH: %s\n' "$command_name" >&2
    exit 127
  fi
done

if [[ $(uname -s 2>/dev/null) != 'Linux' ]]; then
  printf '%s\n' \
    'UNSUPPORTED_BY_AUTHORITY: deterministic release-archive construction is restricted to Linux/WSL maintainers.' >&2
  exit 2
fi
if ! tar --version 2>/dev/null | grep -Fq 'GNU tar'; then
  printf '%s\n' \
    'UNSUPPORTED_BY_AUTHORITY: deterministic release-archive construction requires GNU tar.' >&2
  exit 2
fi

mkdir -p -- "$output_dir" || {
  printf 'ERROR: could not create output directory: %s\n' "$output_dir" >&2
  exit 1
}

for destination in "$bundle_destination" "$archive_destination" "$archive_checksum_destination"; do
  if [[ -e $destination || -L $destination ]]; then
    printf 'ERROR: release output already exists: %s\n' "$destination" >&2
    exit 1
  fi
done

engine_source="$repo_root/$engine_filename"
launcher_source="$repo_root/bin/SOP-GEO-001"
launcher_renderer="$repo_root/scripts/render_launcher.sh"
install_source="$repo_root/packaging/install.sh"
uninstall_source="$repo_root/packaging/uninstall.sh"

for source_path in \
    "$engine_source" "$launcher_source" "$launcher_renderer" \
    "$install_source" "$uninstall_source"; do
  if [[ ! -f $source_path || -L $source_path || ! -r $source_path ]]; then
    printf 'ERROR: required release source is missing, unreadable or unsafe: %s\n' "$source_path" >&2
    exit 1
  fi
done

engine_sha=$(sha256sum -- "$engine_source") || exit 1
engine_sha=${engine_sha%% *}
engine_lines=$(wc -l < "$engine_source") || exit 1
engine_lines=${engine_lines//[[:space:]]/}
if [[ $engine_sha != '0bba986918ddff00100c08952442a42f4de2340b82d3c7132805a1adcc9d68be' ||
      $engine_lines != '14775' ]]; then
  printf 'ERROR: v%s engine does not match the approved current identity.\n' \
    "$version" >&2
  exit 1
fi

build_root=$(mktemp -d "$output_dir/.sop-geo-001-build.XXXXXX") || {
  printf 'ERROR: could not create a release staging directory.\n' >&2
  exit 1
}
cleanup() {
  rm -rf -- "$build_root"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

bundle_root="$build_root/$bundle_name"
mkdir -p -- "$bundle_root/bin" "$bundle_root/engine" || exit 1
cp -- "$install_source" "$bundle_root/install.sh" || exit 1
cp -- "$uninstall_source" "$bundle_root/uninstall.sh" || exit 1
bash "$launcher_renderer" "$bundle_root/bin/SOP-GEO-001" || exit 1
if ! cmp -s -- "$launcher_source" "$bundle_root/bin/SOP-GEO-001"; then
  printf '%s\n' \
    'ERROR: committed launcher does not match VERSION/template/engine rendering.' >&2
  exit 1
fi
cp -- "$engine_source" "$bundle_root/engine/$engine_filename" || exit 1
chmod 755 "$bundle_root/install.sh" "$bundle_root/uninstall.sh" "$bundle_root/bin/SOP-GEO-001" || exit 1
chmod 644 "$bundle_root/engine/$engine_filename" || exit 1

launcher_sha=$(sha256sum -- "$bundle_root/bin/SOP-GEO-001"); launcher_sha=${launcher_sha%% *}
install_sha=$(sha256sum -- "$bundle_root/install.sh"); install_sha=${install_sha%% *}
uninstall_sha=$(sha256sum -- "$bundle_root/uninstall.sh"); uninstall_sha=${uninstall_sha%% *}

printf '%s\n' \
  '{' \
  '  "schema_version": "sop-geo-001-release-manifest-v1",' \
  '  "product": "SOP-GEO-001",' \
  "  \"version\": \"$version\"," \
  '  "supported_platform": "WSL/Linux and macOS Bash",' \
  '  "runtime_included": false,' \
  "  \"launcher_sha256\": \"$launcher_sha\"," \
  "  \"engine_sha256\": \"$engine_sha\"," \
  "  \"install_sha256\": \"$install_sha\"," \
  "  \"uninstall_sha256\": \"$uninstall_sha\"" \
  '}' > "$bundle_root/RELEASE_MANIFEST.json" || exit 1
chmod 644 "$bundle_root/RELEASE_MANIFEST.json" || exit 1

(
  cd "$bundle_root" || exit 1
  sha256sum \
    RELEASE_MANIFEST.json \
    bin/SOP-GEO-001 \
    "engine/$engine_filename" \
    install.sh \
    uninstall.sh > SHA256SUMS
) || exit 1
chmod 644 "$bundle_root/SHA256SUMS" || exit 1

archive_staging="$build_root/$bundle_name.tar.gz"
(
  cd "$build_root" || exit 1
  tar --sort=name --mtime='@0' --owner=0 --group=0 --numeric-owner --format=ustar \
    -cf - "$bundle_name" | gzip -n > "$archive_staging"
) || exit 1

mv -- "$bundle_root" "$bundle_destination" || exit 1
mv -- "$archive_staging" "$archive_destination" || exit 1
archive_sha=$(sha256sum -- "$archive_destination") || exit 1
archive_sha=${archive_sha%% *}
printf '%s  %s\n' "$archive_sha" "$bundle_name.tar.gz" > "$archive_checksum_destination" || exit 1

printf 'Built release directory: %s\n' "$bundle_destination"
printf 'Built release archive: %s\n' "$archive_destination"
printf 'Archive SHA-256: %s\n' "$archive_sha"
