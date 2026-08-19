#!/usr/bin/env bash
set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$repo_root"

version=$(tr -d '\n' < VERSION)
tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/sop-geo-001-release-contract.XXXXXX")
trap 'rm -rf -- "$tmp_root"' EXIT HUP INT TERM

bash scripts/build_release_bundle.sh "$tmp_root/output" >/dev/null
bundle="$tmp_root/output/SOP-GEO-001-v${version}"
[[ -f "$bundle/engine/SOP_GEO_001_v${version}.R" ]]
[[ -f "$bundle/engine/software_tree_manifest.tsv" ]]
[[ -f "$bundle/release_inventory.tsv" ]]
grep -Fq "engine/SOP_GEO_001_v${version}.R" "$bundle/SHA256SUMS"
grep -Fq 'engine/software_tree_manifest.tsv' "$bundle/SHA256SUMS"
grep -Fq "\"version\": \"$version\"" "$bundle/RELEASE_MANIFEST.json"

home="$tmp_root/home"
mkdir -p "$home"
HOME="$home" bash "$bundle/install.sh" >/dev/null
installed_version=$(HOME="$home" "$home/.local/bin/SOP-GEO-001" --version)
[[ $installed_version == "SOP-GEO-001 $version" ]]
set +e
HOME="$home" "$home/.local/bin/SOP-GEO-001" --doctor >"$tmp_root/installed-doctor.out" 2>"$tmp_root/installed-doctor.err"
doctor_status=$?
set -e
[[ $doctor_status -eq 1 ]]
grep -Fq 'No retained failed run was found.' "$tmp_root/installed-doctor.out"
printf 'y\n' | HOME="$home" PATH="$home/.local/bin:$PATH" "$home/.local/bin/SOP-GEO-001" --uninstall >/dev/null
[[ ! -e "$home/.local/bin/SOP-GEO-001" ]]

printf '%s\n' \
  'Release/bundle/installation contract: build, install, version path and uninstall PASS' \
  'CURRENT_RELEASE_BUNDLE_INSTALLATION_TESTS_PASS'
