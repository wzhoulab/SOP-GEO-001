#!/usr/bin/env bash

# Offline formal identity gate for the immutable v1.0.0 release. Historical
# Git objects and the explicit archive are the authorities; current files are
# deliberately not consulted as substitutes.

set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$repo_root"

[[ $# -eq 2 ]] || { printf 'Usage: bash tests/run_v1.0.0_formal_identity_gate.sh ABSOLUTE_ARCHIVE EXPECTED_SHA256\n' >&2; exit 2; }
archive=$1
expected_sha=$2
[[ $archive == /* && -f $archive && ! -L $archive ]] || { printf 'ERROR: formal archive must be an existing absolute regular file.\n' >&2; exit 2; }
[[ ${archive##*/} == SOP-GEO-001-v1.0.0.tar.gz ]] || { printf 'ERROR: formal archive filename is not v1.0.0.\n' >&2; exit 2; }
[[ $expected_sha =~ ^[0-9a-f]{64}$ ]] || { printf 'ERROR: formal SHA must be lowercase hexadecimal.\n' >&2; exit 2; }
[[ $expected_sha == 670495ac8137c1b2e44f9b994023565ba9de6951f262af07fb4f337dda6a614c ]]

git rev-parse --is-inside-work-tree >/dev/null
[[ $(git cat-file -t v1.0.0) == tag ]]
[[ $(git rev-parse v1.0.0) == ddb32e13e6c62a7b95ed499b18908029049809ab ]] || exit 1
[[ $(git rev-parse v1.0.0^{}) == ef68dad98993ab58ccdba126f48a59656f15f2d2 ]] || exit 1
[[ $(git rev-parse ef68dad98993ab58ccdba126f48a59656f15f2d2^{tree}) == 656490e4428966b356869b1924cf4f85281d553e ]] || exit 1
[[ $(git show ef68dad98993ab58ccdba126f48a59656f15f2d2:VERSION) == 1.0.0 ]]
[[ $(git rev-parse ef68dad98993ab58ccdba126f48a59656f15f2d2:SOP_GEO_001_v1.0.0.R) == 2e9f27b82180de72426c0b6d576f77f4b3d57c15 ]] || exit 1
formal_manifest_sha=$(git show ef68dad98993ab58ccdba126f48a59656f15f2d2:software_tree_manifest.tsv | sha256sum | awk '{print $1}')
[[ $formal_manifest_sha == 639501046d55644f9df2e86e0a606a517993e1dadf4806a564703c82bb734266 ]]
observed_sha=$(sha256sum "$archive" | awk '{print $1}')
[[ $observed_sha == "$expected_sha" ]]
[[ $(wc -c < "$archive" | tr -d ' ') == 227079 ]]
sidecar="${archive}.sha256"
[[ -f $sidecar && ! -L $sidecar ]]
grep -Fq "$expected_sha  SOP-GEO-001-v1.0.0.tar.gz" "$sidecar"

artifact='validation/records/artifact_refs.tsv'
awk -F '\t' '$1 == "ART-FORMAL-V100" { ok=($2=="FORMAL_RELEASE" && $3=="1.0.0" && $4=="ef68dad98993ab58ccdba126f48a59656f15f2d2" && $5=="656490e4428966b356869b1924cf4f85281d553e" && $7=="670495ac8137c1b2e44f9b994023565ba9de6951f262af07fb4f337dda6a614c" && $10=="FORMAL_PRODUCT")} END { exit !ok }' "$artifact"
grep -Fq 'v1.0.0' validation/v1.0.0_stage8_7_formal_release_identity.md
printf '%s\n' 'V1_0_0_FORMAL_IDENTITY_GATE_PASS'
