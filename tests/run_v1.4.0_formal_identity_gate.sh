#!/usr/bin/env bash

# Offline formal identity gate for immutable SOP-GEO-001 v1.4.0. Product
# identity is bound to the annotated tag and its source commit, not to the
# later product merge or formal closure commit.

set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$repo_root"

[[ $# -eq 2 ]] || { printf 'Usage: bash tests/run_v1.4.0_formal_identity_gate.sh ABSOLUTE_ARCHIVE EXPECTED_SHA256\n' >&2; exit 2; }
archive=$1
expected_sha=$2
[[ $archive == /* && -f $archive && ! -L $archive ]] || { printf 'ERROR: formal archive must be an existing absolute regular file.\n' >&2; exit 2; }
[[ ${archive##*/} == SOP-GEO-001-v1.4.0.tar.gz ]] || { printf 'ERROR: formal archive filename is not v1.4.0.\n' >&2; exit 2; }
[[ $expected_sha =~ ^[0-9a-f]{64}$ ]] || { printf 'ERROR: formal SHA must be lowercase hexadecimal.\n' >&2; exit 2; }
[[ $expected_sha == 50ed3a9e2f527488ec70f36d7f2cca674be040129b27e9d33e9df3975b6550d3 ]]

tag=v1.4.0
source_commit=57f5e929970c3ba8c2bd18c7b6420100ff82f9d7
source_tree=cbb248c4da1702762521c16f812b2d152d9b303b
tag_object=b2fec69864761ad96759764686a47d725ca54448
entry=SOP_GEO_001_v1.4.0.R
entry_blob=90e5ed3dda15a9a54e607a2aae31c8b7ef4211cc
manifest_sha=1aa50275c29e4e3663d0544c4093f977ee997193ec3214c0c56d5ac917ec7883
inventory_sha=e6a294898606f9d06a901056657d913b51c92975545dc3333bbd6f03c8973bc2
archive_size=238353
sidecar_sha=bf37f17ca4f186d421c81e4e7a3daaa2d3f6c6569c22528528d8dfcb3952841a
report_sha=d307f23dbeea39557431ae13f936e6c8944e272963bc311067cd439612ce75dd

[[ $(git cat-file -t "$tag") == tag ]]
[[ $(git rev-parse "$tag") == "$tag_object" ]]
[[ $(git rev-parse "$tag^{commit}") == "$source_commit" ]]
[[ $(git rev-parse "$tag^{tree}") == "$source_tree" ]]
[[ $(git show "$tag:VERSION") == 1.4.0 ]]
tag_entry=$(git show "$tag:software_tree_manifest.tsv" | awk -F '\t' '$2 == "R_ENTRYPOINT" { print $1 }')
[[ $tag_entry == "$entry" ]]
[[ $(git rev-parse "$tag:$entry") == "$entry_blob" ]]
[[ $(git show "$tag:software_tree_manifest.tsv" | sha256sum | awk '{print $1}') == "$manifest_sha" ]]
[[ $(git show "$tag:packaging/release_inventory.tsv" | sha256sum | awk '{print $1}') == "$inventory_sha" ]]

[[ $(sha256sum "$archive" | awk '{print $1}') == "$expected_sha" ]]
[[ $(wc -c < "$archive" | tr -d ' ') == "$archive_size" ]]
sidecar="${archive}.sha256"
[[ -f $sidecar && ! -L $sidecar ]]
[[ $(sha256sum "$sidecar" | awk '{print $1}') == "$sidecar_sha" ]]
grep -Fxq "$expected_sha  SOP-GEO-001-v1.4.0.tar.gz" "$sidecar"

artifact='validation/records/artifact_refs.tsv'
awk -F '\t' '$1 == "ART-FORMAL-V140" { ok=($2=="FORMAL_RELEASE" && $3=="1.4.0" && $4=="57f5e929970c3ba8c2bd18c7b6420100ff82f9d7" && $5=="cbb248c4da1702762521c16f812b2d152d9b303b" && $6=="1aa50275c29e4e3663d0544c4093f977ee997193ec3214c0c56d5ac917ec7883" && $7=="50ed3a9e2f527488ec70f36d7f2cca674be040129b27e9d33e9df3975b6550d3" && $8=="238353" && $10=="FORMAL_PRODUCT")} END { exit !ok }' "$artifact"
[[ $(sha256sum validation/v1.4.0_formal_release_identity.md | awk '{print $1}') == "$report_sha" ]]
grep -Fq 'PR #35' validation/v1.4.0_formal_release_identity.md
grep -Fq 'Release ID: `373521586`' validation/v1.4.0_formal_release_identity.md
grep -Fq 'WSL x86_64 only' validation/v1.4.0_formal_release_identity.md
grep -Fq 'AUTH-PI-V140-FORMAL-RELEASE' validation/v1.4.0_formal_release_identity.md

printf '%s\n' 'V1_4_0_FORMAL_IDENTITY_GATE_PASS'
