#!/usr/bin/env bash

# Offline formal identity gate for immutable SOP-GEO-001 v1.5.0. The product
# tag binds the source commit; the later Register closure commit is separate.

set -euo pipefail
script_dir=$(CDPATH= cd -- "${BASH_SOURCE[0]%/*}" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$repo_root"

[[ $# -eq 2 ]] || { printf 'Usage: bash tests/run_v1.5.0_formal_identity_gate.sh ABSOLUTE_ARCHIVE EXPECTED_SHA256\n' >&2; exit 2; }
archive=$1
expected_sha=$2
[[ $archive == /* && -f $archive && ! -L $archive ]] || { printf 'ERROR: formal archive must be an existing absolute regular file.\n' >&2; exit 2; }
[[ ${archive##*/} == SOP-GEO-001-v1.5.0.tar.gz ]] || { printf 'ERROR: formal archive filename is not v1.5.0.\n' >&2; exit 2; }
[[ $expected_sha =~ ^[0-9a-f]{64}$ ]] || { printf 'ERROR: formal SHA must be lowercase hexadecimal.\n' >&2; exit 2; }
[[ $expected_sha == e48f863072a2f233fd396483fd58c795d9fd9916b697a45967323819456fdb74 ]]

tag=v1.5.0
source_commit=29145f756fe84b949e83dcd1ee37fa31ed8d980f
source_tree=851fcf97922408c5caf2b7ee1d0e2499670feb2e
tag_object=784bb0ddeb68da877a467a7a2799e9f2d7e6e02f
entry=SOP_GEO_001_v1.5.0.R
entry_sha=463a32cd1c0671d23c8e1af6d499c5b51387243a8bb79f77b8f8eddc85645905
manifest_sha=3814d8610d60c2883a26f4b6e8499cc099c975b1cdd5ac0b0e017d0b5fd99e9e
dependency_sha=9e5035e7e61dd80fc27b6f42ec86ba899fd04fb52b287bde1990e02712aeb034
inventory_sha=e6a294898606f9d06a901056657d913b51c92975545dc3333bbd6f03c8973bc2
archive_size=239919
sidecar_sha=70cd47502fb165422fbcdbec1b3996b18912b52c12619d5f5dd7b2855e49be55
report_sha=7048578a09ef539dca30246e41f78ed4ce012061dc8de51006c71d46173b520b

[[ $(git cat-file -t "$tag") == tag ]]
[[ $(git rev-parse "$tag") == "$tag_object" ]]
[[ $(git rev-parse "$tag^{commit}") == "$source_commit" ]]
[[ $(git rev-parse "$tag^{tree}") == "$source_tree" ]]
[[ $(git show "$tag:VERSION") == 1.5.0 ]]
[[ $(git show "$tag:software_tree_manifest.tsv" | sha256sum | awk '{print $1}') == "$manifest_sha" ]]
[[ $(git show "$tag:dependency_manifest.tsv" | sha256sum | awk '{print $1}') == "$dependency_sha" ]]
[[ $(git show "$tag:packaging/release_inventory.tsv" | sha256sum | awk '{print $1}') == "$inventory_sha" ]]
[[ $(sha256sum "$archive" | awk '{print $1}') == "$expected_sha" ]]
[[ $(wc -c < "$archive" | tr -d ' ') == "$archive_size" ]]
sidecar="${archive}.sha256"
[[ -f $sidecar && ! -L $sidecar ]]
[[ $(sha256sum "$sidecar" | awk '{print $1}') == "$sidecar_sha" ]]
grep -Fxq "$expected_sha  SOP-GEO-001-v1.5.0.tar.gz" "$sidecar"

artifact='validation/records/artifact_refs.tsv'
awk -F '\t' '$1 == "ART-FORMAL-V150" { ok=($2=="FORMAL_RELEASE" && $3=="1.5.0" && $4=="29145f756fe84b949e83dcd1ee37fa31ed8d980f" && $5=="851fcf97922408c5caf2b7ee1d0e2499670feb2e" && $6=="3814d8610d60c2883a26f4b6e8499cc099c975b1cdd5ac0b0e017d0b5fd99e9e" && $7=="e48f863072a2f233fd396483fd58c795d9fd9916b697a45967323819456fdb74" && $8=="239919" && $10=="FORMAL_PRODUCT")} END { exit !ok }' "$artifact"
grep -Fq $'PLAT-FORMAL-V150-WSL\tWSL\tx86_64' validation/records/platform_qualification.tsv
grep -Fq $'PLAT-FORMAL-V150-MAC\tMACOS_NATIVE\tarm64' validation/records/platform_qualification.tsv
grep -Fq 'CLM-FORMAL-V150-WSL-SUPPORT' validation/records/claims.tsv
grep -Fq 'CLM-FORMAL-V150-MAC-SUPPORT' validation/records/claims.tsv
[[ $(sha256sum validation/v1.5.0_formal_release_identity.md | awk '{print $1}') == "$report_sha" ]]
grep -Fq 'AUTH-PI-V150-FORMAL-RELEASE' validation/v1.5.0_formal_release_identity.md
grep -Fq 'Release ID: `374189469`' validation/v1.5.0_formal_release_identity.md
grep -Fq 'WSL x86_64 and native macOS arm64' validation/v1.5.0_formal_release_identity.md

printf '%s\n' 'V1_5_0_FORMAL_IDENTITY_GATE_PASS'
