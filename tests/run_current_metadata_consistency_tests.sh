#!/usr/bin/env bash

# Local current-tree metadata consistency gate. This gate is deliberately
# source-local: it does not inspect or claim an annotated tag, GitHub Release,
# or published Release asset.

set -uo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || {
  printf 'ERROR: could not resolve the metadata-test directory\n' >&2
  exit 1
}
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd) || {
  printf 'ERROR: could not resolve the repository root\n' >&2
  exit 1
}
cd "$repo_root" || exit 1

authority_mode=${1:---source}
case $authority_mode in
  --source) authority_name='current-source'; expected_count=12 ;;
  --builder) authority_name='linux-release-builder'; expected_count=1 ;;
  *)
    printf 'Usage: bash tests/run_current_metadata_consistency_tests.sh [--source|--builder]\n' >&2
    exit 2
    ;;
esac

test_root=$(mktemp -d "${TMPDIR:-/tmp}/sop-geo-001-metadata-tests.XXXXXX") || {
  printf 'ERROR: could not create the metadata-test workspace\n' >&2
  exit 1
}
trap 'rm -rf -- "$test_root"' EXIT HUP INT TERM

pass_count=0
fail_count=0
case_index=0
failure_detail=''

record_case() {
  local name=$1
  shift
  case_index=$((case_index + 1))
  failure_detail=''
  if "$@"; then
    pass_count=$((pass_count + 1))
    printf 'ok %d - %s\n' "$case_index" "$name"
  else
    fail_count=$((fail_count + 1))
    printf 'not ok %d - %s\n' "$case_index" "$name"
    if [[ -n $failure_detail ]]; then
      printf '  %s\n' "$failure_detail"
    fi
  fi
}

fail_with() {
  failure_detail=$1
  return 1
}

require_fixed_line() {
  local path=$1
  local expected=$2
  grep -Fqx -- "$expected" "$path" ||
    fail_with "missing exact metadata in $path: $expected"
}

test_version_and_engine_name() {
  local version
  local engine engines=''
  IFS= read -r version < VERSION || return 1
  [[ $version == '1.0.0' ]] ||
    fail_with "VERSION is $version, expected 1.0.0" || return 1
  for engine in ./SOP_GEO_001_v*.R; do
    [[ -f $engine && ! -L $engine ]] || continue
    engines=${engines}${engines:+$'\n'}${engine#./}
  done
  engines=$(printf '%s\n' "$engines" | LC_ALL=C sort)
  [[ $engines == 'SOP_GEO_001_v1.0.0.R' ]] ||
    fail_with "current root engine inventory is not exactly SOP_GEO_001_v1.0.0.R" || return 1
}

test_engine_metadata() {
  local engine='SOP_GEO_001_v1.0.0.R'
  local machine_contract='R/machine_contract.R'
  [[ -f $engine ]] || fail_with "missing current engine: $engine" || return 1
  [[ -f $machine_contract ]] ||
    fail_with "missing current machine contract: $machine_contract" || return 1
  require_fixed_line "$engine" '# Version: 1.0.0' || return 1
  require_fixed_line "$engine" '# Status: Current source identity; release status is established by its formal release record' || return 1
  require_fixed_line "$engine" 'PIPELINE_VERSION <- "1.0.0"' || return 1
  require_fixed_line "$engine" 'CURRENT_SCRIPT_FILENAME <- basename(SOFTWARE_ENTRY_PATH)' || return 1
  if grep -Fq 'CURRENT_SCRIPT_FILENAME <- "SOP_GEO_001_v0.8.1.R"' "$machine_contract"; then
    fail_with 'legacy v0.8.1 current-script binding remains in machine_contract'
    return 1
  fi
  if grep -Fqx 'CURRENT_SCRIPT_FILENAME <- "SOP_GEO_001_v1.0.0.R"' "$engine"; then
    fail_with 'current script filename is hard-coded instead of manifest-derived'
    return 1
  fi
}

normalize_bootstrap_engine() {
  local source=$1
  local output=$2
  sed '/^# The accepted machine-contract module remains byte-identical to the Stage 3$/,/^CURRENT_SCRIPT_FILENAME <- basename(SOFTWARE_ENTRY_PATH)$/d' "$source" |
    sed -E \
      -e 's/SOP_GEO_001_v0\.[89]\.[01]\.R/SOP_GEO_001_v@VERSION@.R/g' \
      -e 's/v0\.[89]\.[01]/v@VERSION@/g' \
      -e 's/"0\.[89]\.[01]"/"@VERSION@"/g' \
      -e 's/^# Version: 0\.[89]\.[01]$/# Version: @VERSION@/' \
      -e 's/^# Status: .*$/# Status: @CURRENT_STATUS@/' |
    awk 'BEGIN { blank=0 } /^$/ { if (!blank) print; blank=1; next } { blank=0; print }' > "$output"
}

test_current_engine_identity_closure() {
  local engine='SOP_GEO_001_v1.0.0.R'
  local manifest='software_tree_manifest.tsv'
  local observed expected row_count role actual_hash manifest_hash
  [[ -f $engine ]] || fail_with "missing current engine: $engine" || return 1
  [[ -f $manifest ]] || fail_with "missing software-tree manifest: $manifest" || return 1
  [[ ! -e SOP_GEO_001_v0.8.1.R ]] ||
    fail_with 'legacy v0.8.1 entrypoint must not be present as a current engine' || return 1
  row_count=$(awk -F '\t' '$1 == "SOP_GEO_001_v1.0.0.R" { count += 1 } END { print count + 0 }' "$manifest")
  [[ $row_count == 1 ]] ||
    fail_with "software-tree manifest must contain exactly one current engine row; found $row_count" || return 1
  role=$(awk -F '\t' '$1 == "SOP_GEO_001_v1.0.0.R" { print $2; exit }' "$manifest")
  [[ $role == 'R_ENTRYPOINT' ]] ||
    fail_with "current engine manifest role is $role, expected R_ENTRYPOINT" || return 1
  manifest_hash=$(awk -F '\t' '$1 == "SOP_GEO_001_v1.0.0.R" { print $3; exit }' "$manifest")
  [[ $manifest_hash =~ ^[0-9a-f]{64}$ ]] ||
    fail_with "current engine manifest hash is malformed: $manifest_hash" || return 1
  actual_hash=$(sha256sum "$engine" | awk '{ print $1 }')
  [[ $actual_hash == "$manifest_hash" ]] ||
    fail_with "current engine hash $actual_hash does not match manifest hash $manifest_hash" || return 1
  IFS= read -r version < VERSION || return 1
  [[ $version == '1.0.0' ]] ||
    fail_with "VERSION $version is inconsistent with current engine v1.0.0" || return 1
}

test_launcher_identity() {
  local rendered="$test_root/SOP-GEO-001"
  bash scripts/render_launcher.sh "$rendered" >/dev/null ||
    fail_with 'launcher rendering failed' || return 1
  cmp -s -- bin/SOP-GEO-001 "$rendered" ||
    fail_with 'committed launcher differs from VERSION/template/engine rendering' || return 1
  require_fixed_line bin/SOP-GEO-001 "version='1.0.0'" || return 1
}

test_installer_uninstaller_identity() {
  if grep -Fq '0.8.0' packaging/install.sh packaging/uninstall.sh; then
    fail_with 'packaging scripts retain the obsolete current-product 0.8.0 identity'
    return 1
  fi
  grep -Fq 'release_inventory.tsv' packaging/install.sh ||
    fail_with 'installer does not consume release_inventory.tsv' || return 1
  grep -Fq 'release_inventory' packaging/uninstall.sh ||
    fail_with 'uninstaller does not consume the installed release inventory' || return 1
  grep -Fq 'INSTALL_MANIFEST.json' packaging/install.sh ||
    fail_with 'installer does not emit INSTALL_MANIFEST.json' || return 1
  grep -Fq 'INSTALL_MANIFEST.json' packaging/uninstall.sh ||
    fail_with 'uninstaller does not validate INSTALL_MANIFEST.json'
}

test_bundle_manifest_identity() {
  local output="$test_root/bundle"
  bash scripts/build_release_bundle.sh "$output" >/dev/null ||
    fail_with 'release bundle build failed current identity checks' || return 1
  local root="$output/SOP-GEO-001-v1.0.0"
  [[ -f $root/engine/SOP_GEO_001_v1.0.0.R ]] ||
    fail_with 'bundle engine path does not use v1.0.0 identity' || return 1
  require_fixed_line "$root/RELEASE_MANIFEST.json" '  "version": "1.0.0",' || return 1
  require_fixed_line "$root/RELEASE_MANIFEST.json" '  "supported_platform": "WSL x86_64",' || return 1
  grep -Fq 'engine/SOP_GEO_001_v1.0.0.R' "$root/SHA256SUMS" ||
    fail_with 'bundle checksum inventory does not use the v1.0.0 engine' || return 1
}

test_release_facing_current_identity() {
  local path
  local docs=(
    README.md
    docs/local_cli_guide.md
    docs/installation_contract_v1.md
    docs/scientific_contracts.md
    docs/annotation_contract_v1.md
    docs/annotation_reference_deployment_v1.md
  )
  for path in "${docs[@]}"; do
    grep -Fq 'v0.8.1' "$path" ||
      fail_with "$path does not preserve formal v0.8.1 identity" || return 1
  done
}

test_no_stale_latest_release_claim() {
  if grep -Eqi 'latest formal (release|distribution).{0,100}v0\.7\.1' README.md docs/*.md; then
    fail_with 'release-facing documentation still calls v0.7.1 the latest formal release'
    return 1
  fi
}

test_changelog_release_history() {
  grep -Fq '## 0.8.1 - Metadata and governance correction' CHANGELOG.md ||
    fail_with 'CHANGELOG lacks the v0.8.1 correction entry' || return 1
  grep -Fq '## 0.8.0 - Internal Stable Production Release' CHANGELOG.md ||
    fail_with 'CHANGELOG does not record the v0.8.0 formal release' || return 1
}

test_historical_identity_fixture() {
  local manifest='tests/fixtures/historical_release_identity.tsv'
  awk -F '\t' 'NR > 1 { count++ } END { exit(count == 13 ? 0 : 1) }' "$manifest" ||
    fail_with 'historical identity fixture does not contain exactly 13 releases' || return 1
  require_fixed_line "$manifest" $'v0.8.0\tv0.8.0\tad858ee11b9d91238fe8495b709a91b46e732e6d\ta0dcbc2c9f054a1b5df8bb8eb973857d0fe45fe0\tSOP_GEO_001_v0.8.0.R\t14775\t169404417954eaff2c4cb247d6e9da9e15ed2650c07129bba9f39957fa13de07' || return 1
}

test_historical_gate_scope() {
  grep -Fq '"v0.7.0", "v0.7.1", "v0.8.0"' tests/run_historical_release_identity_tests.R ||
    fail_with 'historical test expected versions do not extend through v0.8.0' || return 1
  grep -Fq 'nrow(manifest) != 13L' tests/run_historical_release_identity_tests.R ||
    fail_with 'historical test does not require exactly 13 releases' || return 1
}

test_current_test_identity() {
  local paths=(
    tests/run_current_scientific_reporting_tests.R
    tests/run_current_engineering_contract_tests.R
    tests/run_current_machine_record_tests.R
    tests/run_current_launcher_contract_tests.sh
    tests/run_current_installation_contract_tests.sh
  )
  if grep -Fq '0.8.0' "${paths[@]}"; then
    fail_with 'a current-product test retains 0.8.0 identity'
    return 1
  fi
  grep -Fq 'run_current_metadata_consistency_tests.sh --source' \
    tests/run_current_source_acceptance_tests.sh ||
    fail_with 'the current-source runner does not include the source-local metadata gate' || return 1
}

test_gate_responsibility_boundary() {
  grep -Fq 'does not prove an annotated tag, GitHub Release, or published Release asset' \
    docs/local_cli_guide.md ||
    fail_with 'local guide does not state the metadata gate responsibility boundary' || return 1
}

if [[ $authority_mode == '--source' ]]; then
  record_case 'VERSION and sole root engine use v1.0.0' test_version_and_engine_name
  record_case 'engine header and runtime identity agree' test_engine_metadata
  record_case 'current engine identity, version, and software-tree manifest are closed' test_current_engine_identity_closure
  record_case 'committed launcher matches generated v1.0.0 identity' test_launcher_identity
  record_case 'installer and uninstaller use v1.0.0 identity' test_installer_uninstaller_identity
  record_case 'release-facing docs preserve formal v0.8.1 identity' test_release_facing_current_identity
  record_case 'release-facing docs do not call v0.7.1 latest' test_no_stale_latest_release_claim
  record_case 'CHANGELOG records v0.8.0 formal and v0.8.1 correction' test_changelog_release_history
  record_case 'historical fixture contains the v0.8.0 formal identity' test_historical_identity_fixture
  record_case 'historical gate covers all 13 prior formal releases' test_historical_gate_scope
  record_case 'current tests and required runner use v1.0.0 identity' test_current_test_identity
  record_case 'local-versus-post-release gate boundary is explicit' test_gate_responsibility_boundary
else
  record_case 'bundle and generated manifest use v1.0.0 identity' test_bundle_manifest_identity
fi

if [[ $case_index -ne $expected_count ]]; then
  printf 'ERROR: %s metadata denominator is %d, expected %d\n' \
    "$authority_name" "$case_index" "$expected_count" >&2
  exit 1
fi
printf '\nMetadata consistency (%s): %d/%d passed\n' \
  "$authority_name" "$pass_count" "$case_index"
if ((fail_count > 0)); then
  printf 'METADATA_CONSISTENCY_TESTS_FAILED\n' >&2
  exit 1
fi
printf 'METADATA_CONSISTENCY_TESTS_PASS\n'
