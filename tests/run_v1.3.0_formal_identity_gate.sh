#!/usr/bin/env bash

# Offline formal identity gate for the immutable v1.3.0 release. The
# annotated tag and its historical blobs are the product identity authorities;
# the current root is never used as a substitute for tagged source bytes.

set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$repo_root"

[[ $# -eq 2 ]] || { printf 'Usage: bash tests/run_v1.3.0_formal_identity_gate.sh ABSOLUTE_ARCHIVE EXPECTED_SHA256\n' >&2; exit 2; }
archive=$1
expected_sha=$2
[[ $archive == /* && -f $archive && ! -L $archive ]] || { printf 'ERROR: formal archive must be an existing absolute regular file.\n' >&2; exit 2; }
[[ ${archive##*/} == SOP-GEO-001-v1.3.0.tar.gz ]] || { printf 'ERROR: formal archive filename is not v1.3.0.\n' >&2; exit 2; }
[[ $expected_sha =~ ^[0-9a-f]{64}$ ]] || { printf 'ERROR: formal SHA must be lowercase hexadecimal.\n' >&2; exit 2; }
[[ $expected_sha == 28084c378aaef103ae8522feda617d02b3aeb5ee3ab209e0e3905a3af3853f1a ]]

tag=v1.3.0
source_commit=c2a4b935c78245f500793458ba5232874f560f2f
source_tree=00758ec0b4920167ed40d8b6bc2f52416ccbdcbf
tag_object=7ca0d1cc634eef2c84031fe54fa89bf6c6376954
entry=SOP_GEO_001_v1.3.0.R
entry_blob=26b6f3d1d0692b9d890cd283c0d5e064ea8bd0de
manifest_sha=d45524632199bf128d7a9a60af3f17be2f0f56e79bdf529e9d406a4a51bd2d16
inventory_sha=e6a294898606f9d06a901056657d913b51c92975545dc3333bbd6f03c8973bc2
archive_size=230785
sidecar_sha=21beea4cafd0e095c1d874edb050b85c2626e4b8cc5928c61f3226713edaffed
report_sha=142bb5aafd76837e7137f22c883bea233fef49b491fa9f9cab35048586850435

git rev-parse --is-inside-work-tree >/dev/null
[[ $(git cat-file -t "$tag") == tag ]]
[[ $(git rev-parse "$tag") == "$tag_object" ]]
[[ $(git rev-parse "$tag^{commit}") == "$source_commit" ]]
[[ $(git rev-parse "$tag^{tree}") == "$source_tree" ]]

[[ $(git show "$tag:VERSION") == 1.3.0 ]]
tag_entry=$(git show "$tag:software_tree_manifest.tsv" | awk -F '\t' '$2 == "R_ENTRYPOINT" { print $1 }')
[[ $tag_entry == "$entry" ]]
[[ $(git rev-parse "$tag:$entry") == "$entry_blob" ]]
tag_manifest_sha=$(git show "$tag:software_tree_manifest.tsv" | sha256sum | awk '{print $1}')
[[ $tag_manifest_sha == "$manifest_sha" ]]
tag_inventory_sha=$(git show "$tag:packaging/release_inventory.tsv" | sha256sum | awk '{print $1}')
[[ $tag_inventory_sha == "$inventory_sha" ]]

observed_sha=$(sha256sum "$archive" | awk '{print $1}')
[[ $observed_sha == "$expected_sha" ]]
[[ $(wc -c < "$archive" | tr -d ' ') == "$archive_size" ]]
sidecar="${archive}.sha256"
[[ -f $sidecar && ! -L $sidecar ]]
[[ $(sha256sum "$sidecar" | awk '{print $1}') == "$sidecar_sha" ]]
grep -Fxq "$expected_sha  SOP-GEO-001-v1.3.0.tar.gz" "$sidecar"

artifact='validation/records/artifact_refs.tsv'
awk -F '\t' '$1 == "ART-FORMAL-V130" { ok=($2=="FORMAL_RELEASE" && $3=="1.3.0" && $4=="c2a4b935c78245f500793458ba5232874f560f2f" && $5=="00758ec0b4920167ed40d8b6bc2f52416ccbdcbf" && $6=="d45524632199bf128d7a9a60af3f17be2f0f56e79bdf529e9d406a4a51bd2d16" && $7=="28084c378aaef103ae8522feda617d02b3aeb5ee3ab209e0e3905a3af3853f1a" && $8=="230785" && $10=="FORMAL_PRODUCT")} END { exit !ok }' "$artifact"
[[ $(sha256sum validation/v1.3.0_formal_release_identity.md | awk '{print $1}') == "$report_sha" ]]
grep -Fq 'PR #33' validation/v1.3.0_formal_release_identity.md
grep -Fq 'Release ID: `373470007`' validation/v1.3.0_formal_release_identity.md
grep -Fq 'WSL x86_64 only' validation/v1.3.0_formal_release_identity.md
grep -Fq 'AUTH-PI-V130-FORMAL-RELEASE' validation/v1.3.0_formal_release_identity.md

printf '%s\n' 'V1_3_0_FORMAL_IDENTITY_GATE_PASS'
