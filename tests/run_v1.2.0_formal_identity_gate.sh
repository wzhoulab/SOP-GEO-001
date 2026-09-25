#!/usr/bin/env bash

# Offline formal identity gate for the immutable v1.2.0 release. The
# annotated tag and its historical blobs are the product identity authorities;
# the current root is never used as a substitute for tagged source bytes.

set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$repo_root"

[[ $# -eq 2 ]] || { printf 'Usage: bash tests/run_v1.2.0_formal_identity_gate.sh ABSOLUTE_ARCHIVE EXPECTED_SHA256\n' >&2; exit 2; }
archive=$1
expected_sha=$2
[[ $archive == /* && -f $archive && ! -L $archive ]] || { printf 'ERROR: formal archive must be an existing absolute regular file.\n' >&2; exit 2; }
[[ ${archive##*/} == SOP-GEO-001-v1.2.0.tar.gz ]] || { printf 'ERROR: formal archive filename is not v1.2.0.\n' >&2; exit 2; }
[[ $expected_sha =~ ^[0-9a-f]{64}$ ]] || { printf 'ERROR: formal SHA must be lowercase hexadecimal.\n' >&2; exit 2; }
[[ $expected_sha == 16ba7291aebf2a12c654aba83fecccc9931d4ebcf4b575c371e8697f94d220ee ]]

tag=v1.2.0
source_commit=c559f12f53a996b450dd4ba286f0de655541f9da
source_tree=1332a548e0515862a3a044905ccc072399cd916b
tag_object=0971de1c6434f8b965402e673c706f934de2c6c0
entry=SOP_GEO_001_v1.2.0.R
entry_blob=965b1651aaf010b611105d642ee679b2e4bd2c51
manifest_sha=344d9254268b793a55d4a25f9eeda94114c3f72f7e3514878c27c9cd28839735
inventory_sha=33ade6c1cec9264839a392c678d64741d1237e7b8da063ef2db46c2e8feae3d2
archive_size=222877
sidecar_sha=791e1bf64dc268d2ec60c501f5b6572b128a87d089decd5b0f8bd2c5f665319e
report_sha=bd9f8c24a067db781103896ebb1541a137dea19a8d3dcb90f21113499c45c74e

git rev-parse --is-inside-work-tree >/dev/null
[[ $(git cat-file -t "$tag") == tag ]]
[[ $(git rev-parse "$tag") == "$tag_object" ]]
[[ $(git rev-parse "$tag^{commit}") == "$source_commit" ]]
[[ $(git rev-parse "$tag^{tree}") == "$source_tree" ]]

[[ $(git show "$tag:VERSION") == 1.2.0 ]]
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
grep -Fxq "$expected_sha  SOP-GEO-001-v1.2.0.tar.gz" "$sidecar"

artifact='validation/records/artifact_refs.tsv'
awk -F '\t' '$1 == "ART-FORMAL-V120" { ok=($2=="FORMAL_RELEASE" && $3=="1.2.0" && $4=="c559f12f53a996b450dd4ba286f0de655541f9da" && $5=="1332a548e0515862a3a044905ccc072399cd916b" && $6=="344d9254268b793a55d4a25f9eeda94114c3f72f7e3514878c27c9cd28839735" && $7=="16ba7291aebf2a12c654aba83fecccc9931d4ebcf4b575c371e8697f94d220ee" && $8=="222877" && $10=="FORMAL_PRODUCT")} END { exit !ok }' "$artifact"
[[ $(sha256sum validation/v1.2.0_formal_release_identity.md | awk '{print $1}') == "$report_sha" ]]
grep -Fq 'PR #31' validation/v1.2.0_formal_release_identity.md
grep -Fq 'Release ID: `372814421`' validation/v1.2.0_formal_release_identity.md
grep -Fq 'WSL x86_64 only' validation/v1.2.0_formal_release_identity.md
grep -Fq 'AUTH-PI-V120-FORMAL-RELEASE' validation/v1.2.0_formal_release_identity.md

printf '%s\n' 'V1_2_0_FORMAL_IDENTITY_GATE_PASS'
