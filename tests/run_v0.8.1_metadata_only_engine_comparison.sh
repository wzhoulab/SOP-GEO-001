#!/usr/bin/env bash

# Non-default, Git-aware proof that v0.8.1 changes only six approved engine
# metadata lines from the immutable formal v0.8.0 engine.

set -uo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || exit 1
source "$script_dir/lib/authority_helpers.sh" || exit 1
cd "$repo_root" || exit 1

baseline_commit='a0dcbc2c9f054a1b5df8bb8eb973857d0fe45fe0'
baseline_object="$baseline_commit:SOP_GEO_001_v0.8.0.R"
current_engine='SOP_GEO_001_v0.8.1.R'
baseline_sha='169404417954eaff2c4cb247d6e9da9e15ed2650c07129bba9f39957fa13de07'
current_sha='0bba986918ddff00100c08952442a42f4de2340b82d3c7132805a1adcc9d68be'

test_root=$(mktemp -d "${TMPDIR:-/tmp}/sop-geo-001-engine-compare.XXXXXX") || exit 1
trap 'rm -rf -- "$test_root"' EXIT HUP INT TERM
baseline_engine="$test_root/SOP_GEO_001_v0.8.0.R"
baseline_normalized="$test_root/v0.8.0.normalized.R"
current_normalized="$test_root/v0.8.1.normalized.R"
raw_diff="$test_root/raw.diff"

git cat-file blob "$baseline_object" > "$baseline_engine" || {
  printf 'ERROR: could not extract immutable v0.8.0 engine blob\n' >&2
  exit 1
}

check_identity() {
  local path=$1
  local expected_sha=$2
  local observed_sha
  local observed_lines
  observed_sha=$(authority_sha256_file "$path") || return 1
  observed_lines=$(wc -l < "$path") || return 1
  observed_lines=${observed_lines//[[:space:]]/}
  [[ $observed_sha == "$expected_sha" && $observed_lines == '14775' ]]
}

check_identity "$baseline_engine" "$baseline_sha" || {
  printf 'ERROR: frozen v0.8.0 engine identity mismatch\n' >&2
  exit 1
}
check_identity "$current_engine" "$current_sha" || {
  printf 'ERROR: current v0.8.1 engine identity mismatch\n' >&2
  exit 1
}

normalize_engine() {
  local variant=$1
  local input=$2
  local output=$3
  local line
  local replacements=0
  while IFS= read -r line || [[ -n $line ]]; do
    case "$variant:$line" in
      'frozen:# Version: 0.8.0'|'current:# Version: 0.8.1')
        printf '# Version: <CURRENT_VERSION>\n'
        replacements=$((replacements + 1))
        ;;
      'frozen:# Status: Development candidate; not a formal release'|'current:# Status: Current source; formal release identity is established externally')
        printf '# Status: <RELEASE_METADATA>\n'
        replacements=$((replacements + 1))
        ;;
      'frozen:#   1. Run: Rscript SOP_GEO_001_v0.8.0.R GSE31056'|'current:#   1. Run: Rscript SOP_GEO_001_v0.8.1.R GSE31056')
        printf '#   1. Run: Rscript <CURRENT_ENGINE> GSE31056\n'
        replacements=$((replacements + 1))
        ;;
      'frozen:# COMMAND-LINE ENTRY -- v0.8.0'|'current:# COMMAND-LINE ENTRY -- v0.8.1')
        printf '# COMMAND-LINE ENTRY -- <CURRENT_VERSION>\n'
        replacements=$((replacements + 1))
        ;;
      'frozen:PIPELINE_VERSION <- "0.8.0"'|'current:PIPELINE_VERSION <- "0.8.1"')
        printf 'PIPELINE_VERSION <- "<CURRENT_VERSION>"\n'
        replacements=$((replacements + 1))
        ;;
      'frozen:CURRENT_SCRIPT_FILENAME <- "SOP_GEO_001_v0.8.0.R"'|'current:CURRENT_SCRIPT_FILENAME <- "SOP_GEO_001_v0.8.1.R"')
        printf 'CURRENT_SCRIPT_FILENAME <- "<CURRENT_ENGINE>"\n'
        replacements=$((replacements + 1))
        ;;
      *)
        printf '%s\n' "$line"
        ;;
    esac
  done < "$input" > "$output"
  if [[ $replacements -ne 6 ]]; then
    printf 'ERROR: %s engine matched %d/6 exact approved metadata lines\n' \
      "$variant" "$replacements" >&2
    return 1
  fi
}

set +e
diff -u --label 'formal-v0.8.0/SOP_GEO_001_v0.8.0.R' \
  --label 'current-v0.8.1/SOP_GEO_001_v0.8.1.R' \
  "$baseline_engine" "$current_engine" > "$raw_diff"
diff_status=$?
set -e
if [[ $diff_status -ne 1 ]]; then
  printf 'ERROR: raw diff returned unexpected status %d\n' "$diff_status" >&2
  exit 1
fi

printf '%s\n' 'Raw engine diff:'
sed -n '1,160p' "$raw_diff"

normalize_engine frozen "$baseline_engine" "$baseline_normalized" || exit 1
normalize_engine current "$current_engine" "$current_normalized" || exit 1
if ! cmp -s -- "$baseline_normalized" "$current_normalized"; then
  printf 'ERROR: normalized engines differ outside the six approved metadata lines\n' >&2
  exit 1
fi

printf '%s\n' \
  'Normalized engine comparison: PASS (6/6 exact metadata mappings; all remaining bytes identical).'
