#!/usr/bin/env bash

# Render the formal launcher from the repository VERSION and engine CLI_USAGE.

set -euo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)

if [[ $# -ne 1 ]]; then
  printf 'Usage: bash scripts/render_launcher.sh OUTPUT_FILE\n' >&2
  exit 2
fi

output=$1
version_file="$repo_root/VERSION"
template="$repo_root/packaging/SOP-GEO-001.launcher.in"
extractor="$script_dir/extract_cli_help.R"
software_manifest="$repo_root/software_tree_manifest.tsv"
release_inventory="$repo_root/packaging/release_inventory.tsv"
dependency_manifest="$repo_root/config/dependency_manifest.tsv"
host_dependencies="$repo_root/config/product_dependencies.tsv"
dependency_preflight="$repo_root/packaging/dependency_preflight.sh"

version=''
version_line_count=0
while IFS= read -r version_line || [[ -n $version_line ]]; do
  version=$version_line
  version_line_count=$((version_line_count + 1))
done < "$version_file"
if [[ $version_line_count -ne 1 || ! $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  printf 'ERROR: VERSION must contain exactly one semantic version.\n' >&2
  exit 1
fi
engine="$repo_root/SOP_GEO_001_v${version}.R"

for source in "$template" "$extractor" "$engine" "$software_manifest" "$release_inventory"; do
  if [[ ! -f $source || -L $source || ! -r $source ]]; then
    printf 'ERROR: required launcher-render source is missing, unreadable or unsafe: %s\n' \
      "$source" >&2
    exit 1
  fi
done
[[ -f $dependency_preflight && ! -L $dependency_preflight && -r $dependency_preflight ]] || {
  printf 'ERROR: canonical dependency preflight is missing or unsafe.\n' >&2
  exit 1
}
bash "$dependency_preflight" --hosts "$host_dependencies" Bash R || exit $?
bash "$dependency_preflight" --require "$dependency_manifest" SYSTEM_BUILD scripts.render_launcher || exit $?
if [[ $(grep -Fxc '@VERSION_ASSIGNMENT@' "$template") -ne 1 ||
      $(grep -Fxc '@ENGINE_RELATIVE_ASSIGNMENT@' "$template") -ne 1 ||
      $(grep -Fxc '@LIFECYCLE_RELATIVE_ASSIGNMENT@' "$template") -ne 1 ||
      $(grep -Fxc '@CLI_HELP@' "$template") -ne 1 ]]; then
  printf 'ERROR: launcher template markers are missing or duplicated.\n' >&2
  exit 1
fi

entrypoint_relative=''
while IFS=$'\t' read -r relative_path role digest; do
  [[ -n $relative_path ]] || continue
  if [[ $role == R_ENTRYPOINT ]]; then
    entrypoint_relative=$relative_path
  fi
done < <(tail -n +2 "$software_manifest")
[[ -n $entrypoint_relative ]] || {
  printf 'ERROR: software-tree manifest has no entrypoint.\n' >&2
  exit 1
}
runtime_template=$(awk -F '\t' '$1 == "runtime_tree" { print $7; exit }' "$release_inventory")
lifecycle_relative=$(awk -F '\t' '$1 == "lifecycle" { print $7; exit }' "$release_inventory")
if [[ -z $runtime_template || $runtime_template != *'{relative_posix_path}'* ]]; then
  printf 'ERROR: release inventory has no runtime installed-path template.\n' >&2
  exit 1
fi
if [[ -z $lifecycle_relative || $lifecycle_relative == /* || $lifecycle_relative == *//* ||
      $lifecycle_relative == */../* || $lifecycle_relative == */./* ||
      $lifecycle_relative == *'{'* || $lifecycle_relative == *'}'* ||
      $lifecycle_relative == *$'\t'* || $lifecycle_relative == *$'\r'* ||
      $lifecycle_relative == *$'\n'* ]]; then
  printf 'ERROR: release inventory has no safe installed lifecycle path.\n' >&2
  exit 1
fi
engine_relative=${runtime_template//\{relative_posix_path\}/$entrypoint_relative}
engine_relative=${engine_relative//\{version\}/$version}
case $engine_relative in
  /*|*//*|*/../*|*/./*|*$'\t'*|*$'\r'*|*$'\n'*|*'{'*|*'}'*)
    printf 'ERROR: release inventory produced an unsafe launcher engine path.\n' >&2
    exit 1
    ;;
esac

output_parent=$(dirname -- "$output")
mkdir -p -- "$output_parent"
help_file=$(mktemp "${TMPDIR:-/tmp}/sop-geo-001-cli-help.XXXXXX")
rendered=$(mktemp "$output_parent/.sop-geo-001-launcher.XXXXXX")
cleanup() {
  rm -f -- "$help_file" "$rendered"
}
trap cleanup EXIT

Rscript --vanilla "$extractor" "$engine" > "$help_file"
if [[ ! -s $help_file ]]; then
  printf 'ERROR: engine-owned CLI_USAGE rendered no help text.\n' >&2
  exit 1
fi

while IFS= read -r line || [[ -n $line ]]; do
  case $line in
    '@VERSION_ASSIGNMENT@') printf "version='%s'\n" "$version" ;;
    '@ENGINE_RELATIVE_ASSIGNMENT@') printf "engine_relative='%s'\n" "$engine_relative" ;;
    '@LIFECYCLE_RELATIVE_ASSIGNMENT@') printf "lifecycle_relative='%s'\n" "$lifecycle_relative" ;;
    '@CLI_HELP@') cat -- "$help_file" ;;
    *) printf '%s\n' "$line" ;;
  esac
done < "$template" > "$rendered"

chmod 755 "$rendered"
mv -- "$rendered" "$output"
