#!/usr/bin/env bash

# Archive-only candidate contract. The archive and SHA are explicit inputs;
# this runner never treats the current development tree as the candidate.

set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
source "$script_dir/lib/authority_helpers.sh"
cd "$repo_root"

[[ $# -eq 2 ]] || { printf 'Usage: bash tests/run_frozen_rc_archive_contract_tests.sh ABSOLUTE_ARCHIVE EXPECTED_SHA256\n' >&2; exit 2; }
archive=$1
expected_sha=$2
[[ $archive == /* && -f $archive && ! -L $archive ]] || { printf 'ERROR: candidate archive must be an existing absolute regular file.\n' >&2; exit 2; }
[[ $expected_sha =~ ^[0-9a-f]{64}$ ]] || { printf 'ERROR: candidate SHA must be lowercase hexadecimal.\n' >&2; exit 2; }
observed_sha=$(authority_sha256_file "$archive")
[[ $observed_sha == "$expected_sha" ]] || { printf 'ERROR: candidate archive SHA mismatch.\n' >&2; exit 1; }

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/sop-geo-001-frozen-archive.XXXXXX")
trap 'rm -rf -- "$tmp_root"' EXIT HUP INT TERM
tar -xzf "$archive" -C "$tmp_root"
root_count=$(find "$tmp_root" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')
[[ $root_count -eq 1 ]] || { printf 'ERROR: candidate archive has an ambiguous root.\n' >&2; exit 1; }
bundle_root=$(find "$tmp_root" -mindepth 1 -maxdepth 1 -type d -print -quit)
version=$(tr -d '\n' < "$bundle_root/VERSION")
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
entry="SOP_GEO_001_v${version}.R"
[[ -f "$bundle_root/engine/$entry" ]]
[[ -f "$bundle_root/engine/software_tree_manifest.tsv" && -f "$bundle_root/SHA256SUMS" ]]
grep -Fq "engine/$entry" "$bundle_root/SHA256SUMS"
grep -Fq "\"version\": \"$version\"" "$bundle_root/RELEASE_MANIFEST.json"
authority_verify_sha256_manifest "$bundle_root" "$bundle_root/SHA256SUMS"

printf '%s\n' 'FROZEN_RC_ARCHIVE_CONTRACT: PASS' 'FROZEN_RC_ARCHIVE_CONTRACT_TESTS_PASS'
