#!/usr/bin/env bash

# Offline formal identity gate for immutable SOP-GEO-001 v1.6.0. The annotated
# tag binds the product source commit; the later post-release closure commit is
# separate. The gate verifies the published archive/sidecar pair and the
# recorded formal identity report against pinned v1.6.0 facts.

set -euo pipefail
script_dir=$(CDPATH= cd -- "${BASH_SOURCE[0]%/*}" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$repo_root"

[[ $# -eq 2 ]] || { printf 'Usage: bash tests/run_v1.6.0_formal_identity_gate.sh ABSOLUTE_ARCHIVE EXPECTED_SHA256\n' >&2; exit 2; }
archive=$1
expected_sha=$2
[[ $archive == /* && -f $archive && ! -L $archive ]] || { printf 'ERROR: formal archive must be an existing absolute regular file.\n' >&2; exit 2; }
[[ ${archive##*/} == SOP-GEO-001-v1.6.0.tar.gz ]] || { printf 'ERROR: formal archive filename is not v1.6.0.\n' >&2; exit 2; }
[[ $expected_sha =~ ^[0-9a-f]{64}$ ]] || { printf 'ERROR: formal SHA must be lowercase hexadecimal.\n' >&2; exit 2; }
[[ $expected_sha == d2498e554d0c428573353fb004a49cbe6b7c6e94d5422033df76e76d9cde5536 ]]

tag=v1.6.0
source_commit=f96712f115b5d8b4eb4db7886ee3025a74aba85c
source_tree=ad0e5490aacae48efb25170d7a9d850492239ac9
tag_object=7d7c95447df0158dc047191d821e870b3cf25372
entry=SOP_GEO_001_v1.6.0.R
entry_sha=539399adfb32771e9e79383937d532e76a295204a987424aa50a0e0ecf7e3527
manifest_sha=879999d9d5f3928501b7365caf65b31857283ca3511db864948cd5534c776c23
dependency_sha=eb0957c006301b3a0d4ba7206da98ac030b088fadafb05caf19ce7422c68ccac
host_deps_sha=476b9804931ef2ce7422822e102c711c27dc5eb52d5d20a8c42b04c3a11737a3
inventory_sha=b4cdc798baa408080ca21bf63de9881b8a50d85eefc18fa7a62a40d74c7bbbd2
archive_sha=d2498e554d0c428573353fb004a49cbe6b7c6e94d5422033df76e76d9cde5536
archive_size=1910877
sidecar_sha=ed7c8af35a7d4304560eef80044047ca1856957337611d1f46e0c29958e0c5ae
report_sha=ce5b593cedcb06c9ba51d564bfbd2b11ce53ee8534176076151b73f63949522a
release_id=397973597

[[ $(git cat-file -t "$tag") == tag ]]
[[ $(git rev-parse "$tag") == "$tag_object" ]]
[[ $(git rev-parse "$tag^{commit}") == "$source_commit" ]]
[[ $(git rev-parse "$tag^{tree}") == "$source_tree" ]]
[[ $(git show "$tag:VERSION") == 1.6.0 ]]
[[ $(git show "$tag:$entry" | sha256sum | awk '{print $1}') == "$entry_sha" ]]
[[ $(git show "$tag:software_tree_manifest.tsv" | sha256sum | awk '{print $1}') == "$manifest_sha" ]]
[[ $(git show "$tag:config/dependency_manifest.tsv" | sha256sum | awk '{print $1}') == "$dependency_sha" ]]
[[ $(git show "$tag:config/product_dependencies.tsv" | sha256sum | awk '{print $1}') == "$host_deps_sha" ]]
[[ $(git show "$tag:packaging/release_inventory.tsv" | sha256sum | awk '{print $1}') == "$inventory_sha" ]]
[[ $(sha256sum "$archive" | awk '{print $1}') == "$expected_sha" ]]
[[ $expected_sha == "$archive_sha" ]]
[[ $(wc -c < "$archive" | tr -d ' ') == "$archive_size" ]]
sidecar="${archive}.sha256"
[[ -f $sidecar && ! -L $sidecar ]]
[[ $(sha256sum "$sidecar" | awk '{print $1}') == "$sidecar_sha" ]]
grep -Fxq "$expected_sha  SOP-GEO-001-v1.6.0.tar.gz" "$sidecar"
[[ $(wc -l < "$sidecar" | tr -d ' ') == 1 ]]

report='validation/v1.6.0_formal_release_identity.md'
[[ -f $report && ! -L $report ]]
[[ $(sha256sum "$report" | awk '{print $1}') == "$report_sha" ]]
grep -Fq "Release ID: \`$release_id\`" "$report"
grep -Fq 'WSL x86_64 and native macOS arm64' "$report"
grep -Fq '5863960584' "$report"
grep -Fq 'Native Linux remains outside the formal support scope' "$report"
grep -Fq 'GitHub-generated source archives are not formal assets' "$report"

printf '%s\n' 'V1_6_0_FORMAL_IDENTITY_GATE_PASS'
