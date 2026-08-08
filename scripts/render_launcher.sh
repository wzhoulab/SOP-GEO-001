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

for source in "$template" "$extractor" "$engine"; do
  if [[ ! -f $source || -L $source || ! -r $source ]]; then
    printf 'ERROR: required launcher-render source is missing, unreadable or unsafe: %s\n' \
      "$source" >&2
    exit 1
  fi
done
if ! command -v Rscript >/dev/null 2>&1; then
  printf 'ERROR: Rscript is required to parse the engine-owned CLI_USAGE value.\n' >&2
  exit 127
fi
if [[ $(grep -Fxc '@VERSION_ASSIGNMENT@' "$template") -ne 1 ||
      $(grep -Fxc '@CLI_HELP@' "$template") -ne 1 ]]; then
  printf 'ERROR: launcher template markers are missing or duplicated.\n' >&2
  exit 1
fi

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
    '@CLI_HELP@') cat -- "$help_file" ;;
    *) printf '%s\n' "$line" ;;
  esac
done < "$template" > "$rendered"

chmod 755 "$rendered"
mv -- "$rendered" "$output"
