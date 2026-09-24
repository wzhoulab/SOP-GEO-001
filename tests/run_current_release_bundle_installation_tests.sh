#!/usr/bin/env bash
set -euo pipefail

script_dir=$(CDPATH= cd -- "${BASH_SOURCE[0]%/*}" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$repo_root"

version=$(tr -d '\n' < VERSION)
! grep -Fq -- '-printf' packaging/install.sh
! grep -Fq -- '-printf' scripts/build_release_bundle.sh
! grep -Fq -- 'declare -A' scripts/build_release_bundle.sh
tmp_parent=${TMPDIR:-/tmp}
tmp_parent=${tmp_parent%/}
tmp_root=$(mktemp -d "$tmp_parent/sop-geo-001-release-contract.XXXXXX")
trap 'rm -rf -- "$tmp_root"' EXIT HUP INT TERM

bash scripts/build_release_bundle.sh "$tmp_root/output" >/dev/null
bundle="$tmp_root/output/SOP-GEO-001-v$version"
(
  cd "$tmp_root"
  bash "$repo_root/scripts/build_release_bundle.sh" relative-output >/dev/null
)
cmp -s "$tmp_root/output/SOP-GEO-001-v$version.tar.gz" \
  "$tmp_root/relative-output/SOP-GEO-001-v$version.tar.gz"
[[ -d "$bundle" ]]
[[ -f "$bundle/README.md" ]]
[[ -x "$bundle/SOP-GEO-001" ]]
[[ ! -e "$bundle/install.sh" ]]
[[ -x "$bundle/bin/SOP-GEO-001" ]]
grep -Fq 'engine/SOP_GEO_001_v' "$bundle/SHA256SUMS"
grep -Fq 'engine/software_tree_manifest.tsv' "$bundle/SHA256SUMS"
grep -Fq "\"version\": \"$version\"" "$bundle/RELEASE_MANIFEST.json"
grep -Fq '"supported_platform": "development evaluation only"' "$bundle/RELEASE_MANIFEST.json"
(cd "$bundle" && sha256sum -c SHA256SUMS >/dev/null)

HOME_ROOT="$tmp_root/home-fresh"
mkdir -p "$HOME_ROOT"
HOME="$HOME_ROOT" "$bundle/SOP-GEO-001" --install >"$tmp_root/install.out"
grep -Fq "SUCCESS: SOP-GEO-001 $version installed." "$tmp_root/install.out"
[[ "$(HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --version)" == "SOP-GEO-001 $version" ]]
HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --help >"$tmp_root/help.out"
grep -Fq 'SOP-GEO-001 GSEXXXXX' "$tmp_root/help.out"
set +e
HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --doctor >"$tmp_root/doctor.out" 2>"$tmp_root/doctor.err"
doctor_status=$?
set -e
[[ $doctor_status -eq 1 ]]
grep -Fq 'No retained failed run was found.' "$tmp_root/doctor.out"
set +e
HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --upgrade >"$tmp_root/installed-upgrade.out" 2>"$tmp_root/installed-upgrade.err"
installed_upgrade_status=$?
set -e
[[ $installed_upgrade_status -eq 2 ]]
grep -Fq './SOP-GEO-001 --upgrade' "$tmp_root/installed-upgrade.err"

# Build a second locally valid bundle fixture with a distinct release version.
# The installer still validates its complete inventory, runtime manifest,
# RELEASE_MANIFEST.json and SHA256SUMS; no product-only failure hook is used.
new_version=$(awk -F. '{ print $1 "." $2 "." ($3 + 1) }' <<<"$version")
new_bundle="$tmp_root/SOP-GEO-001-v$new_version"
cp -a "$bundle" "$new_bundle"
mv "$new_bundle/engine/SOP_GEO_001_v$version.R" "$new_bundle/engine/SOP_GEO_001_v$new_version.R"
old_version_pattern=${version//./\\.}
sed -i.bak "s/$old_version_pattern/$new_version/g" \
  "$new_bundle/VERSION" \
  "$new_bundle/bin/SOP-GEO-001" \
  "$new_bundle/engine/software_tree_manifest.tsv" \
  "$new_bundle/RELEASE_MANIFEST.json"
rm -f -- "$new_bundle/VERSION.bak" "$new_bundle/bin/SOP-GEO-001.bak" \
  "$new_bundle/engine/software_tree_manifest.tsv.bak" \
  "$new_bundle/RELEASE_MANIFEST.json.bak"
new_manifest_sha=$(sha256sum "$new_bundle/engine/software_tree_manifest.tsv" | cut -d ' ' -f1)
sed -i.bak "s/\"software_tree_manifest_sha256\": \"[0-9a-f]*\"/\"software_tree_manifest_sha256\": \"$new_manifest_sha\"/" \
  "$new_bundle/RELEASE_MANIFEST.json"
rm -f -- "$new_bundle/RELEASE_MANIFEST.json.bak"
(
  cd "$new_bundle"
  while IFS= read -r payload; do
    sha256sum "$payload"
  done < <(find . -type f ! -name SHA256SUMS -print |
    while IFS= read -r path; do printf '%s\n' "${path#./}"; done |
    LC_ALL=C sort)
) > "$new_bundle/SHA256SUMS"
(cd "$new_bundle" && sha256sum -c SHA256SUMS >/dev/null)

HOME="$HOME_ROOT" "$new_bundle/SOP-GEO-001" --upgrade >"$tmp_root/upgrade.out"
grep -Fq 'SUCCESS: SOP-GEO-001 upgraded from' "$tmp_root/upgrade.out"
[[ "$(HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --version)" == "SOP-GEO-001 $new_version" ]]
[[ -d "$HOME_ROOT/.local/share/SOP-GEO-001/releases/$new_version" ]]
[[ ! -e "$HOME_ROOT/.local/share/SOP-GEO-001/releases/$version" ]]
[[ ! -e "$HOME_ROOT/.local/share/SOP-GEO-001/releases/.sop-geo-001-upgrade."* ]]

# A real permission failure after staging must recover the old active release.
RECOVERY_HOME="$tmp_root/home-recovery"
mkdir -p "$RECOVERY_HOME"
HOME="$RECOVERY_HOME" "$bundle/SOP-GEO-001" --install >/dev/null
(
  stage=''
  while :; do
    stage=$(find "$RECOVERY_HOME/.local/share/SOP-GEO-001/releases" -mindepth 1 -maxdepth 1 -type d -name '.sop-geo-001-upgrade.*' -print -quit)
    [[ -n $stage ]] && break
    sleep 0.02
  done
  chmod 0555 "$RECOVERY_HOME/.local/bin"
  while [[ -d $stage ]]; do sleep 0.02; done
  chmod 0755 "$RECOVERY_HOME/.local/bin"
) &
watcher_pid=$!
set +e
HOME="$RECOVERY_HOME" "$new_bundle/SOP-GEO-001" --upgrade >"$tmp_root/recovery.out" 2>"$tmp_root/recovery.err"
recovery_status=$?
set -e
wait "$watcher_pid"
[[ $recovery_status -ne 0 ]]
grep -Fq 'previous launcher and active release were restored' "$tmp_root/recovery.err"
[[ "$(HOME="$RECOVERY_HOME" "$RECOVERY_HOME/.local/bin/SOP-GEO-001" --version)" == "SOP-GEO-001 $version" ]]
[[ -d "$RECOVERY_HOME/.local/share/SOP-GEO-001/releases/$version" ]]
[[ ! -e "$RECOVERY_HOME/.local/share/SOP-GEO-001/releases/$new_version" ]]
recovery_transaction_count=$(find "$RECOVERY_HOME/.local/share/SOP-GEO-001/releases" -mindepth 1 -maxdepth 1 -type d -name '.sop-geo-001-upgrade.*' | wc -l)
[[ $recovery_transaction_count -eq 0 ]]

UNINSTALL_HOME="$tmp_root/home-uninstall"
mkdir -p "$UNINSTALL_HOME"
HOME="$UNINSTALL_HOME" "$bundle/SOP-GEO-001" --install >/dev/null
printf 'y\n' | HOME="$UNINSTALL_HOME" PATH="$UNINSTALL_HOME/.local/bin:$PATH" \
  "$UNINSTALL_HOME/.local/bin/SOP-GEO-001" --uninstall >"$tmp_root/uninstall.out"
grep -Fq 'SUCCESS: SOP-GEO-001' "$tmp_root/uninstall.out"
[[ ! -e "$UNINSTALL_HOME/.local/bin/SOP-GEO-001" ]]

README_HASH_BEFORE=$(sha256sum README.md | cut -d ' ' -f1)
Rscript --vanilla scripts/generate_register_views.R >"$tmp_root/register-generation.out"
README_HASH_AFTER=$(sha256sum README.md | cut -d ' ' -f1)
[[ $README_HASH_BEFORE == $README_HASH_AFTER ]]
! grep -q 'REGISTER:' README.md

grep -Fq 'sha256sum -c' README.md
grep -Fq 'tar -xzf' README.md
grep -Fq './SOP-GEO-001 --install' README.md
grep -Fq './SOP-GEO-001 --upgrade' README.md
grep -Fq 'SOP-GEO-001 --doctor' README.md
grep -Fq 'SOP-GEO-001 GSE325374' README.md
grep -Fq 'Lab_Project/Public_GEO' README.md
grep -Fq 'SUCCESS' README.md
grep -Fq 'FAILED' README.md
grep -Fq 'action' README.md

printf '%s\n' \
  'Release/bundle lifecycle contract: inventory closure, fresh install, launcher checks, upgrade, recovery, README and Register isolation PASS' \
  'CURRENT_RELEASE_BUNDLE_INSTALLATION_TESTS_PASS'
