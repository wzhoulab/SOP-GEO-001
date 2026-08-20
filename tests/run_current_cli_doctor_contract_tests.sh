#!/usr/bin/env bash
set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$repo_root"

version=$(tr -d '\n' < VERSION)
entry="SOP_GEO_001_v${version}.R"
tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/sop-geo-001-cli-doctor.XXXXXX")
trap 'rm -rf -- "$tmp_root"' EXIT HUP INT TERM

rendered="$tmp_root/launcher"
bash scripts/render_launcher.sh "$rendered" >/dev/null
cmp -s bin/SOP-GEO-001 "$rendered"

version_output=$(env -u HOME bin/SOP-GEO-001 --version)
[[ $version_output == "SOP-GEO-001 $version" ]]
help_output=$(env -u HOME bin/SOP-GEO-001 --help)
grep -Fq 'SOP-GEO-001' <<< "$help_output"

set +e
HOME="$tmp_root/home" SOP_GEO_RUNTIME_ROOT="$repo_root" Rscript --vanilla -e '
args <- commandArgs(trailingOnly = TRUE)
runtime <- new.env(parent = globalenv())
Sys.setenv(SOP_GEO_RUNTIME_ROOT = normalizePath(args[[1L]], winslash = "/", mustWork = TRUE))
sys.source(args[[1L]], envir = runtime)
status <- runtime$cli_entry(args[-1L], runner = runtime$execute_pipeline)
quit(save = "no", status = as.integer(status), runLast = FALSE)
' "$entry" --doctor >"$tmp_root/doctor.out" 2>"$tmp_root/doctor.err"
doctor_status=$?
set -e
[[ $doctor_status -eq 1 ]]
grep -Fq 'No retained failed run was found.' "$tmp_root/doctor.out"

printf '%s\n' \
  'CLI/Doctor contract: launcher rendering, static commands and read-only Doctor PASS' \
  'CURRENT_CLI_DOCTOR_CONTRACT_TESTS_PASS'

bash tests/run_current_maintenance_mode_tests.sh
