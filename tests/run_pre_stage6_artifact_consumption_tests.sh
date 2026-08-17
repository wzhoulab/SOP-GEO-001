#!/usr/bin/env bash

# One focused joint-artifact harness for the pre-Stage-6 closure. It builds no
# repository outputs, never installs an R package, and runs only against a
# caller-supplied candidate archive in task-scoped temporary directories.

set -euo pipefail
export LC_ALL=C

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)

[[ $# -eq 2 ]] || {
  printf 'Usage: bash tests/run_pre_stage6_artifact_consumption_tests.sh ARCHIVE ARCHIVE_SHA256\n' >&2
  exit 2
}
archive=$1
expected_archive_sha=$2
[[ -f $archive && ! -L $archive && $archive == /* ]] || {
  printf 'ERROR: archive must be an absolute regular file: %s\n' "$archive" >&2
  exit 2
}
[[ $expected_archive_sha =~ ^[0-9a-f]{64}$ ]] || {
  printf 'ERROR: expected archive SHA-256 is invalid.\n' >&2
  exit 2
}

sha256_file() {
  sha256sum -- "$1" | awk '{print $1}'
}

run_engine() {
  local label=$1 engine_path=$2 library=$3 home=$4 option=$5 expected_status=$6
  local output="$workspace/$label.$option.output"
  local error="$workspace/$label.$option.error"
  local cwd="$workspace/$label.cwd"
  mkdir -p -- "$home" "$cwd"
  set +e
  (
    cd "$cwd"
    env HOME="$home" \
      R_LIBS_USER="$library" \
      R_LIBS_SITE="$distribution_library" \
      SOP_GEO_ISOLATED_R_LIBRARY="$library" \
      SOP_GEO_ISOLATED_DISTRIBUTION_LIBRARY="$distribution_library" \
      SOP_GEO_DEPENDENCY_INSTALL_MODE=FORBID \
      Rscript --vanilla "$engine_path" "$option"
  ) > "$output" 2> "$error"
  local status=$?
  set -e
  [[ $status -eq $expected_status ]] || {
    printf 'ERROR: %s %s expected exit %s, observed %s.\n' \
      "$label" "$option" "$expected_status" "$status" >&2
    sed -n '1,80p' "$error" >&2
    return 1
  }
  printf '%s %s exit=%s\n' "$label" "$option" "$status"
}

run_full_artifact_validation() {
  local label=$1 engine_path=$2 library=$3 home=$4
  run_declared_dependency_preflight "$label" "$engine_path" "$library" "$home"
  run_engine "$label" "$engine_path" "$library" "$home" --version 0
  grep -Fqx 'SOP-GEO-001 1.0.0' "$workspace/$label.--version.output"
  run_engine "$label" "$engine_path" "$library" "$home" --help 0
  grep -Fq 'SOP-GEO-001' "$workspace/$label.--help.output"
  run_engine "$label" "$engine_path" "$library" "$home" --doctor 1
  grep -Fq 'SOP-GEO-001 Doctor' "$workspace/$label.--doctor.output"
}

run_declared_dependency_preflight() {
  local label=$1 engine_path=$2 library=$3 home=$4
  local output="$workspace/$label.dependency-preflight.output"
  local error="$workspace/$label.dependency-preflight.error"
  mkdir -p -- "$home"
  env HOME="$home" \
    R_LIBS_USER="$library" \
    R_LIBS_SITE="$distribution_library" \
    SOP_GEO_ISOLATED_R_LIBRARY="$library" \
    SOP_GEO_ISOLATED_DISTRIBUTION_LIBRARY="$distribution_library" \
    SOP_GEO_DEPENDENCY_INSTALL_MODE=FORBID \
    Rscript --vanilla - "$engine_path" > "$output" 2> "$error" <<'RS'
args <- commandArgs(trailingOnly = TRUE)
engine <- normalizePath(args[[1L]], mustWork = TRUE)
Sys.setenv(SOP_GEO_DEPENDENCY_WORKER = "1")
api <- new.env(parent = globalenv())
sys.source(engine, envir = api)
manifest <- api$DEPENDENCY_MANIFEST
cran <- manifest$name[
  manifest$ecosystem == "R/CRAN" &
    manifest$dependency_class == "R_REQUIRED_RUNTIME"
]
bioc <- manifest$name[
  manifest$ecosystem == "R/Bioconductor" &
    manifest$dependency_class == "R_REQUIRED_RUNTIME"
]
bootstrap <- manifest$name[manifest$dependency_class == "R_BOOTSTRAP"]
state <- api$bootstrap_dependencies_clean(
  cran = cran, bioc = bioc, bootstrap = bootstrap,
  engine_path = engine,
  rscript_path = api$current_rscript_path(),
  library_paths = c(Sys.getenv("R_LIBS_USER"), Sys.getenv("R_LIBS_SITE")),
  install_library = Sys.getenv("R_LIBS_USER"),
  compatibility_rules = api$dependency_compatibility_rules(),
  functional_checks = api$dependency_functional_checks()
)
cat("declared_dependency_preflight=PASS\n")
cat("declared_dependency_probe_rows=", nrow(state$final$records), "\n", sep = "")
RS
  grep -Fqx 'declared_dependency_preflight=PASS' "$output"
  grep -Fq 'declared_dependency_probe_rows=' "$output"
  printf '%s declared_dependency_preflight=PASS\n' "$label"
}

run_missing_dependency() {
  local package=$1 engine_path=$2 library=$3 home=$4 label="missing-$1"
  rm -rf -- "$library/$package"
  [[ ! -e "$library/$package" && ! -L "$library/$package" ]] || {
    printf 'ERROR: could not remove isolated package fixture: %s\n' "$package" >&2
    return 1
  }
  printf 'missing_fixture_%s=absent_from_task_library\n' "$package"
  local output="$workspace/$label.output"
  local error="$workspace/$label.error"
  local cwd="$workspace/$label.cwd"
  mkdir -p -- "$home" "$cwd"
  set +e
  (
    cd "$home"
    env HOME="$home" \
      R_LIBS_USER="$library" \
      R_LIBS_SITE="$distribution_library" \
      SOP_GEO_ISOLATED_R_LIBRARY="$library" \
      SOP_GEO_ISOLATED_DISTRIBUTION_LIBRARY="$distribution_library" \
      SOP_GEO_DEPENDENCY_INSTALL_MODE=FORBID \
      Rscript --vanilla "$engine_path" GSE12345
  ) > "$output" 2> "$error"
  local status=$?
  set -e
  [[ $status -ne 0 ]] || {
    printf 'ERROR: missing %s unexpectedly reached a successful science/runtime path.\n' "$package" >&2
    return 1
  }
  cat "$output" "$error" > "$workspace/$label.combined"
  if ! grep -Fq "$package" "$workspace/$label.combined"; then
    printf 'ERROR: missing-dependency output omitted package %s:\n' "$package" >&2
    sed -n '1,120p' "$workspace/$label.combined" >&2
    return 1
  fi
  if ! grep -Fq 'before science' "$workspace/$label.combined"; then
    printf 'ERROR: missing-dependency output omitted pre-science marker for %s:\n' \
      "$package" >&2
    sed -n '1,120p' "$workspace/$label.combined" >&2
    return 1
  fi
  printf 'missing_%s=PRE_SCIENCE_TERMINAL_FAILURE\n' "$package"
}

expect_install_rejected() {
  local label=$1 bundle=$2
  local home="$workspace/home-$label"
  local stdout="$workspace/$label.install.stdout"
  local stderr="$workspace/$label.install.stderr"
  mkdir -p -- "$home"
  set +e
  env HOME="$home" PATH="$PATH" bash "$bundle/install.sh" > "$stdout" 2> "$stderr"
  local status=$?
  set -e
  [[ $status -ne 0 ]] || {
    printf 'ERROR: negative extracted-tree fixture was accepted: %s\n' "$label" >&2
    return 1
  }
  printf 'negative_%s=REJECTED(exit=%s)\n' "$label" "$status"
}

copy_fixture_bundle() {
  local label=$1
  local destination="$workspace/fixture-$label/$bundle_name"
  mkdir -p -- "$(dirname -- "$destination")"
  cp -a -- "$artifact_root" "$destination"
  printf '%s\n' "$destination"
}

workspace=$(mktemp -d "${TMPDIR:-/tmp}/sop-geo-001-artifact-consumption.XXXXXX")
cleanup() { rm -rf -- "$workspace"; }
trap cleanup EXIT HUP INT TERM

observed_archive_sha=$(sha256_file "$archive")
[[ $observed_archive_sha == "$expected_archive_sha" ]] || {
  printf 'ERROR: archive SHA-256 mismatch: %s\n' "$observed_archive_sha" >&2
  exit 1
}

extraction_root="$workspace/extracted"
mkdir -p -- "$extraction_root"
tar --extract --file "$archive" --directory "$extraction_root" --no-same-owner --no-same-permissions
bundle_name=$(basename "$archive" .tar.gz)
artifact_root="$extraction_root/$bundle_name"
entrypoint=$(basename "$(find "$artifact_root/engine" -maxdepth 1 -type f -name 'SOP_GEO_001_v*.R' -print -quit)")
[[ -n $entrypoint && -f "$artifact_root/engine/$entrypoint" ]] || {
  printf 'ERROR: extracted artifact entrypoint is missing.\n' >&2
  exit 1
}

source_library=$(Rscript --vanilla -e 'cat(.libPaths()[1L])')
full_library="$workspace/isolated-full"
distribution_library="$workspace/isolated-r-distribution"
Rscript --vanilla "$repo_root/tests/materialize_declared_r_library.R" \
  "$artifact_root" "$source_library" "$full_library" "$distribution_library" \
  > "$workspace/materialize-full.output"
grep -Fq 'declared_direct_r_packages=' "$workspace/materialize-full.output"
grep -Fq 'materialized_dependency_closure=' "$workspace/materialize-full.output"
full_count=$(awk -F= '/^materialized_dependency_closure=/{print $2}' "$workspace/materialize-full.output")
[[ $full_count =~ ^[1-9][0-9]*$ ]]
printf 'isolated_declared_closure=%s packages\n' "$full_count"

run_full_artifact_validation extracted "$artifact_root/engine/$entrypoint" \
  "$full_library" "$workspace/home-extracted"

openssl_library="$workspace/isolated-no-openssl"
cp -a -- "$full_library" "$openssl_library"
run_missing_dependency openssl "$artifact_root/engine/$entrypoint" \
  "$openssl_library" "$workspace/home-no-openssl"

jsonlite_library="$workspace/isolated-no-jsonlite"
cp -a -- "$full_library" "$jsonlite_library"
run_missing_dependency jsonlite "$artifact_root/engine/$entrypoint" \
  "$jsonlite_library" "$workspace/home-no-jsonlite"

installed_home="$workspace/home-installed"
mkdir -p -- "$installed_home"
env HOME="$installed_home" PATH="$PATH" bash "$artifact_root/install.sh" \
  > "$workspace/install.stdout" 2> "$workspace/install.stderr"
installed_root="$installed_home/.local/share/SOP-GEO-001/releases/1.0.0"
[[ -f "$installed_home/.local/share/SOP-GEO-001/INSTALL_MANIFEST.json" ]] || {
  printf 'ERROR: installed manifest is missing.\n' >&2
  exit 1
}
run_full_artifact_validation installed "$installed_root/$entrypoint" \
  "$full_library" "$installed_home"
printf 'installed_runtime_closure=PASS\n'

fixture=$(copy_fixture_bundle unexpected)
printf 'unexpected payload\n' > "$fixture/unexpected.txt"
expect_install_rejected unexpected "$fixture"

fixture=$(copy_fixture_bundle absolute)
awk -F '\t' -v OFS='\t' '$1 == "release_inventory" {$5 = "/tmp/sop-geo-escape"} {print}' \
  "$fixture/release_inventory.tsv" > "$fixture/release_inventory.tsv.new"
mv -- "$fixture/release_inventory.tsv.new" "$fixture/release_inventory.tsv"
expect_install_rejected absolute "$fixture"

fixture=$(copy_fixture_bundle traversal)
awk -F '\t' -v OFS='\t' '$1 == "release_inventory" {$5 = "../escape"} {print}' \
  "$fixture/release_inventory.tsv" > "$fixture/release_inventory.tsv.new"
mv -- "$fixture/release_inventory.tsv.new" "$fixture/release_inventory.tsv"
expect_install_rejected traversal "$fixture"

fixture=$(copy_fixture_bundle symlink)
mv -- "$fixture/engine/dependency_manifest.tsv" "$fixture/engine/dependency_manifest.tsv.real"
ln -s -- dependency_manifest.tsv.real "$fixture/engine/dependency_manifest.tsv"
expect_install_rejected symlink "$fixture"

fixture=$(copy_fixture_bundle hardlink)
cp -- "$fixture/engine/dependency_manifest.tsv" "$workspace/hardlink-source.tsv"
rm -- "$fixture/engine/dependency_manifest.tsv"
ln -- "$workspace/hardlink-source.tsv" "$fixture/engine/dependency_manifest.tsv"
expect_install_rejected hardlink "$fixture"

fixture=$(copy_fixture_bundle nonregular)
rm -- "$fixture/engine/dependency_manifest.tsv"
mkfifo "$fixture/engine/dependency_manifest.tsv"
expect_install_rejected nonregular "$fixture"

printf 'negative_extracted_tree_fixtures=6/6\n'
printf 'PRE_STAGE6_ARTIFACT_CONSUMPTION_PASS\n'
