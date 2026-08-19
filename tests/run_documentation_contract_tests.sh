#!/usr/bin/env bash
set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$repo_root"
version=$(tr -d '\n' < VERSION)
grep -Fq 'SOP-GEO-001' README.md
grep -Fq 'docs/' docs/README.md
grep -Fq 'SOP_GEO_SOFTWARE_TREE_SHA256_V1' docs/software_tree_identity_v1.md
grep -Fq "v${version}" docs/local_cli_guide.md docs/installation_contract_v1.md
printf '%s\n' 'DOCUMENTATION_CONTRACT_TESTS_PASS'
