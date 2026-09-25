#!/usr/bin/env bash
set -euo pipefail
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$repo_root"

version=$(tr -d '\n' < VERSION)
entry="SOP_GEO_001_v${version}.R"
entry_abs="$repo_root/$entry"
tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/sop-geo-001-cli-doctor.XXXXXX")
trap 'rm -rf -- "$tmp_root"' EXIT HUP INT TERM

rendered="$tmp_root/launcher"
bash scripts/render_launcher.sh "$rendered" >/dev/null
cmp -s bin/SOP-GEO-001 "$rendered"

home_root="$tmp_root/home"
mkdir -p "$home_root"

# The information commands are Home-only. They succeed from the Home root.
version_output=$(cd "$home_root" && HOME="$home_root" "$repo_root/bin/SOP-GEO-001" --version)
[[ $version_output == "SOP-GEO-001 $version" ]]
help_output=$(cd "$home_root" && HOME="$home_root" "$repo_root/bin/SOP-GEO-001" --help)
grep -Fq 'SOP-GEO-001' <<< "$help_output"
grep -Fq 'Proceed [P] / Quit [Q]' <<< "$help_output"

# A caller outside Home, including a Home subdirectory, is refused without
# information output. An unresolved HOME is refused as well.
set +e
HOME="$home_root" bin/SOP-GEO-001 --version \
  >"$tmp_root/version-nonhome.out" 2>"$tmp_root/version-nonhome.err"
nonhome_status=$?
env -u HOME bin/SOP-GEO-001 --version \
  >"$tmp_root/version-nohome.out" 2>"$tmp_root/version-nohome.err"
nohome_status=$?
set -e
[[ $nonhome_status -eq 2 ]]
[[ ! -s "$tmp_root/version-nonhome.out" ]]
grep -Fq 'HOME_ONLY' "$tmp_root/version-nonhome.err"
[[ $nohome_status -eq 2 ]]
[[ ! -s "$tmp_root/version-nohome.out" ]]
grep -Fq 'HOME_ONLY' "$tmp_root/version-nohome.err"

run_doctor() {
  Rscript --vanilla -e '
args <- commandArgs(trailingOnly = TRUE)
runtime <- new.env(parent = globalenv())
Sys.setenv(SOP_GEO_RUNTIME_ROOT = dirname(normalizePath(args[[1L]], winslash = "/", mustWork = TRUE)))
sys.source(args[[1L]], envir = runtime)
status <- runtime$cli_entry(args[-1L], runner = runtime$execute_pipeline)
quit(save = "no", status = as.integer(status), runLast = FALSE)
' "$entry_abs" --doctor
}

# Doctor is read-only and Home-only. From Home it reports the absent retained
# run; from elsewhere it refuses before diagnosis.
set +e
(cd "$home_root" && HOME="$home_root" run_doctor) \
  >"$tmp_root/doctor.out" 2>"$tmp_root/doctor.err"
doctor_status=$?
(cd "$repo_root" && HOME="$home_root" run_doctor) \
  >"$tmp_root/doctor-nonhome.out" 2>"$tmp_root/doctor-nonhome.err"
doctor_nonhome_status=$?
set -e
[[ $doctor_status -eq 1 ]]
grep -Fq 'No retained failed run was found.' "$tmp_root/doctor.out"
[[ $doctor_nonhome_status -eq 2 ]]
grep -Fq 'must be run from the home directory' "$tmp_root/doctor-nonhome.err"

printf '%s\n' \
  'CLI/Doctor contract: Home-only launcher/information commands, rendering and read-only Doctor PASS' \
  'CURRENT_CLI_DOCTOR_CONTRACT_TESTS_PASS'

bash tests/run_current_maintenance_mode_tests.sh
