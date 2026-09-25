#!/usr/bin/env bash

# Offline formal identity gate for the immutable v1.1.0 release. The
# annotated tag and its historical blobs are the product identity authorities;
# the current root is never used as a substitute for tagged source bytes.

set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$repo_root"

[[ $# -eq 2 ]] || { printf 'Usage: bash tests/run_v1.1.0_formal_identity_gate.sh ABSOLUTE_ARCHIVE EXPECTED_SHA256\n' >&2; exit 2; }
archive=$1
expected_sha=$2
[[ $archive == /* && -f $archive && ! -L $archive ]] || { printf 'ERROR: formal archive must be an existing absolute regular file.\n' >&2; exit 2; }
[[ ${archive##*/} == SOP-GEO-001-v1.1.0.tar.gz ]] || { printf 'ERROR: formal archive filename is not v1.1.0.\n' >&2; exit 2; }
[[ $expected_sha =~ ^[0-9a-f]{64}$ ]] || { printf 'ERROR: formal SHA must be lowercase hexadecimal.\n' >&2; exit 2; }
[[ $expected_sha == 512bc0e81738b0d884c8416b6799086732c960a7834cd94463f69086e4e7ecc0 ]]

tag=v1.1.0
source_commit=b8c7c722e1eb7565c1c92c061b20c9bde98e664d
source_tree=173c87ed23228703312bf3d8c1a4ad3fcd14537a
tag_object=8028e1059d46cfde636d41a41bba3dc4fa21740e
entry=SOP_GEO_001_v1.1.0.R
entry_blob=202ed21b0843be4caf741b7e8ce8db2032776054
manifest_sha=c783fd55cd5cd859bdb13a55e97834652a9c6f546e23959e55f931ab78e8deb0
inventory_sha=f9cdf3a2b2a8deab3c1ac7805cf3c16f575e1337f591e7d92713b6e8b8d56af2
archive_size=227625
sidecar_sha=e0ba5ac644f80d1a06263600ccef88534df859c206d88f1ce3cffb38ffc8d8b7
report_sha=011647911e5ba27327453a06c41539918a855781cd253bf42744ccd24e602956

git rev-parse --is-inside-work-tree >/dev/null
[[ $(git cat-file -t "$tag") == tag ]]
[[ $(git rev-parse "$tag") == "$tag_object" ]]
[[ $(git rev-parse "$tag^{commit}") == "$source_commit" ]]
[[ $(git rev-parse "$tag^{tree}") == "$source_tree" ]]

[[ $(git show "$tag:VERSION") == 1.1.0 ]]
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
grep -Fxq "$expected_sha  SOP-GEO-001-v1.1.0.tar.gz" "$sidecar"

artifact='validation/records/artifact_refs.tsv'
awk -F '\t' '$1 == "ART-FORMAL-V110" { ok=($2=="FORMAL_RELEASE" && $3=="1.1.0" && $4=="b8c7c722e1eb7565c1c92c061b20c9bde98e664d" && $5=="173c87ed23228703312bf3d8c1a4ad3fcd14537a" && $6=="c783fd55cd5cd859bdb13a55e97834652a9c6f546e23959e55f931ab78e8deb0" && $7=="512bc0e81738b0d884c8416b6799086732c960a7834cd94463f69086e4e7ecc0" && $8=="227625" && $10=="FORMAL_PRODUCT")} END { exit !ok }' "$artifact"
[[ $(sha256sum validation/v1.1.0_formal_release_identity.md | awk '{print $1}') == "$report_sha" ]]
grep -Fq 'PR #29' validation/v1.1.0_formal_release_identity.md
grep -Fq 'Release ID: `372752261`' validation/v1.1.0_formal_release_identity.md
grep -Fq 'WSL x86_64 only' validation/v1.1.0_formal_release_identity.md
grep -Fq 'AUTH-PI-V110-FORMAL-RELEASE' validation/v1.1.0_formal_release_identity.md

printf '%s\n' 'V1_1_0_FORMAL_IDENTITY_GATE_PASS'
