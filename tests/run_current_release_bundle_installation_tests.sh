#!/usr/bin/env bash
set -euo pipefail

script_dir=$(CDPATH= cd -- "${BASH_SOURCE[0]%/*}" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$repo_root"

version=$(tr -d '\n' < VERSION)
! grep -Fq -- '-printf' packaging/SOP-GEO-001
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
[[ -f "$bundle/lifecycle.py" ]]
[[ ! -e "$bundle/install.sh" ]]
[[ ! -e "$bundle/uninstall.sh" ]]
[[ -x "$bundle/bin/SOP-GEO-001" ]]
grep -Fq 'engine/SOP_GEO_001_v' "$bundle/SHA256SUMS"
grep -Fq 'engine/software_tree_manifest.tsv' "$bundle/SHA256SUMS"
grep -Fq 'engine/config/product_dependencies.tsv' "$bundle/SHA256SUMS"
grep -Fq 'engine/config/dependency_manifest.tsv' "$bundle/SHA256SUMS"
[[ -f "$bundle/engine/config/dependency_manifest.tsv" ]]
[[ ! -e "$bundle/engine/dependency_manifest.tsv" ]]
grep -Fq "\"version\": \"$version\"" "$bundle/RELEASE_MANIFEST.json"
grep -Fq '"supported_platform": "WSL x86_64 + native macOS arm64"' "$bundle/RELEASE_MANIFEST.json"
(cd "$bundle" && sha256sum -c SHA256SUMS >/dev/null)

# A requested host component that is not declared must fail, not pass silently.
HOSTS_TMP="$tmp_root/hosts-minimal.tsv"
printf 'component\tcommand\tmin_version\tnotes\nBash\tbash\t3.2\tlauncher\n' > "$HOSTS_TMP"
set +e
bash "$repo_root/packaging/dependency_preflight.sh" --hosts "$HOSTS_TMP" Python \
  >"$tmp_root/hosts-missing.out" 2>"$tmp_root/hosts-missing.err"
hosts_missing_status=$?
set -e
[[ $hosts_missing_status -eq 1 ]]
grep -Fq 'requested host dependency is not declared: Python' "$tmp_root/hosts-missing.err"
bash "$repo_root/packaging/dependency_preflight.sh" --hosts "$repo_root/config/product_dependencies.tsv" Bash R

HOME_ROOT="$tmp_root/home-fresh"
mkdir -p "$HOME_ROOT"
(cd "$bundle" && HOME="$HOME_ROOT" ./SOP-GEO-001 --install) >"$tmp_root/install.out"
grep -Fq "INSTALLED: SOP-GEO-001 $version" "$tmp_root/install.out"
installed="$HOME_ROOT/.local/bin/SOP-GEO-001"
[[ "$(cd "$HOME_ROOT" && HOME="$HOME_ROOT" "$installed" --version)" == "SOP-GEO-001 $version" ]]
(cd "$HOME_ROOT" && HOME="$HOME_ROOT" "$installed" --help) >"$tmp_root/help.out"
grep -Fq 'SOP-GEO-001 GSEXXXXX' "$tmp_root/help.out"
grep -Fq 'SOP-GEO-001 --upgrade' "$tmp_root/help.out"
grep -Fq 'Proceed [P] / Quit [Q]' "$tmp_root/help.out"
[[ -f "$HOME_ROOT/.local/share/SOP-GEO-001/lifecycle.py" ]]
[[ -f "$HOME_ROOT/.local/share/SOP-GEO-001/releases/$version/config/product_dependencies.tsv" ]]
[[ -f "$HOME_ROOT/.local/share/SOP-GEO-001/releases/$version/config/dependency_manifest.tsv" ]]
[[ ! -e "$HOME_ROOT/.local/share/SOP-GEO-001/releases/$version/dependency_manifest.tsv" ]]
(cd "$bundle" && HOME="$HOME_ROOT" ./SOP-GEO-001 --install) >"$tmp_root/reinstall.out"
grep -Fq "ALREADY_INSTALLED: SOP-GEO-001 $version" "$tmp_root/reinstall.out"

# --help, --version and --doctor are Home-only through the installed command.
set +e
HOME="$HOME_ROOT" "$installed" --version \
  >"$tmp_root/version-nonhome.out" 2>"$tmp_root/version-nonhome.err"
version_nonhome_status=$?
set -e
[[ $version_nonhome_status -eq 2 ]]
[[ ! -s "$tmp_root/version-nonhome.out" ]]
grep -Fq 'HOME_ONLY' "$tmp_root/version-nonhome.err"

set +e
(cd "$HOME_ROOT" && HOME="$HOME_ROOT" "$installed" --doctor) \
  >"$tmp_root/doctor.out" 2>"$tmp_root/doctor.err"
doctor_status=$?
set -e
[[ $doctor_status -eq 1 ]]
grep -Fq 'No retained failed run was found.' "$tmp_root/doctor.out"

# The routine run asks for one explicit Proceed/Quit boundary before any
# scientific work. The installed candidate is exercised for the paths that
# must not start a run; the explicit-Proceed path is covered by the workflow
# terminal runner with a recording runner.
run_scenario() {
  local input=$1
  local name=$2
  printf '%b' "$input" | (
    cd "$HOME_ROOT" && HOME="$HOME_ROOT" "$installed" GSE12345
  ) >"$tmp_root/$name.out" 2>"$tmp_root/$name.err"
}
set +e
run_scenario 'Q\n' quit
quit_status=$?
run_scenario '\nQ\n' empty
empty_status=$?
run_scenario 'maybe\nQ\n' invalid
invalid_status=$?
run_scenario '' eof
eof_status=$?
set -e
[[ $quit_status -eq 130 ]]
grep -Fq 'Proceed [P] / Quit [Q]' "$tmp_root/quit.out"
grep -Fq 'was not started' "$tmp_root/quit.out"
[[ $empty_status -eq 130 ]]
grep -Fq 'Please answer P or Proceed' "$tmp_root/empty.out"
[[ $invalid_status -eq 130 ]]
grep -Fq 'Please answer P or Proceed' "$tmp_root/invalid.out"
grep -Fq 'was not started' "$tmp_root/invalid.out"
[[ $eof_status -eq 130 ]]
grep -Fq 'No confirmation was received' "$tmp_root/eof.err"

# Lifecycle actions run from Home only through the installed command.
set +e
(cd "$HOME_ROOT" && HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --upgrade) >"$tmp_root/upgrade-none.out" 2>"$tmp_root/upgrade-none.err"
upgrade_none_status=$?
set -e
[[ $upgrade_none_status -eq 1 ]]
grep -Fq 'No bundle in Home' "$tmp_root/upgrade-none.err"
set +e
(cd "$tmp_root" && HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --uninstall) >"$tmp_root/uninstall-subdir.out" 2>"$tmp_root/uninstall-subdir.err"
uninstall_subdir_status=$?
set -e
[[ $uninstall_subdir_status -eq 2 ]]
grep -Fq 'HOME_ONLY' "$tmp_root/uninstall-subdir.err"

# Build an isolated newer candidate fixture bundle with a distinct release
# version through the real builder; it is a test fixture, not a release.
new_version=$(awk -F. '{ print $1 "." $2 "." ($3 + 1) }' <<<"$version")
fixture_repo="$tmp_root/fixture-repo"
mkdir -p "$fixture_repo"
tar -C "$repo_root" --exclude=.git -cf - . | tar -C "$fixture_repo" -xf -
(
  cd "$fixture_repo"
  mv "SOP_GEO_001_v$version.R" "SOP_GEO_001_v$new_version.R"
  printf '%s\n' "$new_version" > VERSION
  python3 - "$version" "$new_version" <<'PY'
import hashlib
import sys
from pathlib import Path

old, new = sys.argv[1], sys.argv[2]
manifest = Path("software_tree_manifest.tsv")
rows = []
for line in manifest.read_text().splitlines()[1:]:
    if not line.strip():
        continue
    path, role, _ = line.split("\t")
    if path == f"SOP_GEO_001_v{old}.R":
        path = f"SOP_GEO_001_v{new}.R"
    rows.append((path, role))


def sha(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


out = ["relative_posix_path\trole\tsha256"]
out += [f"{path}\t{role}\t{sha(path)}" for path, role in sorted(rows)]
manifest.write_text("\n".join(out) + "\n")
PY
  bash scripts/render_launcher.sh bin/SOP-GEO-001
  bash scripts/build_release_bundle.sh "$tmp_root/output-new" >/dev/null
)
new_archive="$tmp_root/output-new/SOP-GEO-001-v$new_version.tar.gz"
[[ -f "$new_archive" && -f "$new_archive.sha256" ]]

(cd "$HOME_ROOT" && HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --upgrade --from "$new_archive") >"$tmp_root/upgrade.out"
grep -Fq "UPGRADED: SOP-GEO-001 $version -> $new_version" "$tmp_root/upgrade.out"
[[ "$(cd "$HOME_ROOT" && HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --version)" == "SOP-GEO-001 $new_version" ]]
[[ -d "$HOME_ROOT/.local/share/SOP-GEO-001/releases/$new_version" ]]
[[ ! -e "$HOME_ROOT/.local/share/SOP-GEO-001/releases/$version" ]]
(cd "$HOME_ROOT" && HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --upgrade --from "$new_archive") >"$tmp_root/noop.out"
grep -Fq "ALREADY_CURRENT: SOP-GEO-001 $new_version" "$tmp_root/noop.out"
set +e
(cd "$HOME_ROOT" && HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --upgrade --from "$bundle/../SOP-GEO-001-v$version.tar.gz") >"$tmp_root/downgrade.out" 2>"$tmp_root/downgrade.err"
downgrade_status=$?
set -e
[[ $downgrade_status -eq 1 ]]
grep -Fq 'Downgrade refused' "$tmp_root/downgrade.err"

# A damaged sidecar is refused before any installed file changes.
cp "$new_archive" "$tmp_root/tampered.tar.gz"
sed "s/SOP-GEO-001-v$new_version.tar.gz/tampered.tar.gz/" "$new_archive.sha256" \
  > "$tmp_root/tampered.tar.gz.sha256"
printf '0' >> "$tmp_root/tampered.tar.gz"
set +e
(cd "$HOME_ROOT" && HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --upgrade --from "$tmp_root/tampered.tar.gz") \
  >"$tmp_root/tampered.out" 2>"$tmp_root/tampered.err"
tampered_status=$?
set -e
[[ $tampered_status -eq 1 ]]
grep -Fq 'checksum mismatch' "$tmp_root/tampered.err"
[[ "$(cd "$HOME_ROOT" && HOME="$HOME_ROOT" "$HOME_ROOT/.local/bin/SOP-GEO-001" --version)" == "SOP-GEO-001 $new_version" ]]

# Bounded v1.5.0 adoption fixture: the documented v1.5.0 record and layout.
# It exercises the reader and refusal boundaries; the authentic v1.5.0 Formal
# bundle transition is retained as focused durable evidence outside this suite.
# The fixture mirrors the authentic v1.5.0 release declaration shape: installed
# members carry their real paths, digests and modes; bundle-only members and the
# builder-generated release manifest follow the old installer's mapping.
make_legacy_home() {
  local home=$1
  mkdir -p "$home/.local/share/SOP-GEO-001/releases/1.5.0" "$home/.local/bin"
  printf '%s\n' '#!/usr/bin/env bash' 'echo SOP-GEO-001 1.5.0' \
    > "$home/.local/share/SOP-GEO-001/releases/1.5.0/SOP_GEO_001_v1.5.0.R"
  printf '%s\n' '#!/usr/bin/env bash' 'echo old-uninstaller' \
    > "$home/.local/share/SOP-GEO-001/uninstall.sh"
  printf '%s\n' '#!/usr/bin/env bash' 'echo old-preflight' \
    > "$home/.local/share/SOP-GEO-001/dependency_preflight.sh"
  printf '%s\n' '#!/usr/bin/env bash' 'echo SOP-GEO-001 1.5.0' \
    > "$home/.local/bin/SOP-GEO-001"
  chmod 0644 "$home/.local/share/SOP-GEO-001/releases/1.5.0/SOP_GEO_001_v1.5.0.R"
  chmod 0755 "$home/.local/share/SOP-GEO-001/uninstall.sh" \
    "$home/.local/share/SOP-GEO-001/dependency_preflight.sh" \
    "$home/.local/bin/SOP-GEO-001"
  python3 - "$home" <<'LEGACY_FIXTURE'
import hashlib
import json
import stat
import sys
from pathlib import Path

home = Path(sys.argv[1])
product_root = home / ".local/share/SOP-GEO-001"
release_dir = product_root / "releases/1.5.0"


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def mode(path):
    return format(stat.S_IMODE(path.stat().st_mode), "04o")


payload = [
    ("bin/SOP-GEO-001", ".local/bin/SOP-GEO-001"),
    ("uninstall.sh", ".local/share/SOP-GEO-001/uninstall.sh"),
    ("dependency_preflight.sh", ".local/share/SOP-GEO-001/dependency_preflight.sh"),
    ("engine/SOP_GEO_001_v1.5.0.R",
     ".local/share/SOP-GEO-001/releases/1.5.0/SOP_GEO_001_v1.5.0.R"),
]
members = [
    {"stable_id": "checksums", "bundle_path": "SHA256SUMS", "bundle_sha256": None,
     "install_disposition": "bundle_only", "installed_relative_path": "-",
     "mode": "0644"},
]
members += [
    {"stable_id": source, "bundle_path": source,
     "bundle_sha256": digest(home / target),
     "install_disposition": "installed", "installed_relative_path": target,
     "mode": mode(home / target)}
    for source, target in payload
]
members.append({
    "stable_id": "release_manifest", "bundle_path": "RELEASE_MANIFEST.json",
    "bundle_sha256": None, "install_disposition": "installed",
    "installed_relative_path":
        ".local/share/SOP-GEO-001/releases/1.5.0/RELEASE_MANIFEST.json",
    "mode": "0644",
})
release = {
    "schema_version": "sop-geo-001-release-manifest-v1",
    "product": "SOP-GEO-001", "version": "1.5.0",
    "supported_platform": "WSL x86_64 + macOS arm64", "members": members,
}
(release_dir / "RELEASE_MANIFEST.json").write_text(json.dumps(release) + "\n")
files = []
for member in members:
    if member["install_disposition"] != "installed":
        continue
    relative = member["installed_relative_path"]
    path = home / relative
    files.append({"path": relative, "bundle_path": None,
                  "sha256": digest(path), "mode": mode(path)})
files.append({"path": ".local/share/SOP-GEO-001/INSTALL_MANIFEST.json",
              "bundle_path": None, "sha256": None, "mode": "0644"})
record = {
    "schema_version": "sop-geo-001-install-manifest-v1",
    "product": "SOP-GEO-001",
    "version": "1.5.0",
    "active_release": "1.5.0",
    "install_scope": "user",
    "launcher_path": ".local/bin/SOP-GEO-001",
    "launcher_sha256": digest(home / ".local/bin/SOP-GEO-001"),
    "engine_path": ".local/share/SOP-GEO-001/releases/1.5.0/SOP_GEO_001_v1.5.0.R",
    "engine_sha256": digest(
        home / ".local/share/SOP-GEO-001/releases/1.5.0/SOP_GEO_001_v1.5.0.R"),
    "uninstaller_path": ".local/share/SOP-GEO-001/uninstall.sh",
    "uninstaller_sha256": digest(home / ".local/share/SOP-GEO-001/uninstall.sh"),
    "files": files,
}
(product_root / "INSTALL_MANIFEST.json").write_text(json.dumps(record) + "\n")
LEGACY_FIXTURE
}

LEGACY_HOME="$tmp_root/home-legacy"
make_legacy_home "$LEGACY_HOME"
(cd "$bundle" && HOME="$LEGACY_HOME" ./SOP-GEO-001 --upgrade) >"$tmp_root/legacy.out"
grep -Fq "MIGRATED: SOP-GEO-001 1.5.0 -> $version" "$tmp_root/legacy.out"
[[ ! -e "$LEGACY_HOME/.local/share/SOP-GEO-001/uninstall.sh" ]]
[[ ! -e "$LEGACY_HOME/.local/share/SOP-GEO-001/dependency_preflight.sh" ]]
[[ ! -e "$LEGACY_HOME/.local/share/SOP-GEO-001/releases/1.5.0" ]]
[[ -f "$LEGACY_HOME/.local/share/SOP-GEO-001/lifecycle.py" ]]
[[ "$(cd "$LEGACY_HOME" && HOME="$LEGACY_HOME" "$LEGACY_HOME/.local/bin/SOP-GEO-001" --version)" == "SOP-GEO-001 $version" ]]

# Install must not silently replace an older installation.
REFUSE_HOME="$tmp_root/home-legacy-install"
make_legacy_home "$REFUSE_HOME"
set +e
(cd "$bundle" && HOME="$REFUSE_HOME" ./SOP-GEO-001 --install) \
  >"$tmp_root/legacy-install.out" 2>"$tmp_root/legacy-install.err"
legacy_install_status=$?
set -e
[[ $legacy_install_status -eq 1 ]]
grep -Fq 'run ./SOP-GEO-001 --upgrade' "$tmp_root/legacy-install.err"
[[ -f "$REFUSE_HOME/.local/share/SOP-GEO-001/releases/1.5.0/SOP_GEO_001_v1.5.0.R" ]]
[[ ! -e "$REFUSE_HOME/.local/share/SOP-GEO-001/lifecycle.py" ]]

# A record claiming a path outside the product ownership is rejected and the
# foreign file is preserved.
FOREIGN_HOME="$tmp_root/home-legacy-foreign"
make_legacy_home "$FOREIGN_HOME"
mkdir -p "$FOREIGN_HOME/Lab_Project"
printf 'sentinel\n' > "$FOREIGN_HOME/Lab_Project/review_sentinel.txt"
python3 - "$FOREIGN_HOME" <<'FOREIGN_FIXTURE'
import hashlib
import json
import stat
import sys
from pathlib import Path

home = Path(sys.argv[1])
sentinel = home / "Lab_Project/review_sentinel.txt"
record_path = home / ".local/share/SOP-GEO-001/INSTALL_MANIFEST.json"
record = json.loads(record_path.read_text())
record["files"].insert(0, {
    "path": "Lab_Project/review_sentinel.txt",
    "bundle_path": None,
    "sha256": hashlib.sha256(sentinel.read_bytes()).hexdigest(),
    "mode": format(stat.S_IMODE(sentinel.stat().st_mode), "04o"),
})
record_path.write_text(json.dumps(record) + "\n")
FOREIGN_FIXTURE
set +e
(cd "$bundle" && HOME="$FOREIGN_HOME" ./SOP-GEO-001 --upgrade) \
  >"$tmp_root/legacy-foreign.out" 2>"$tmp_root/legacy-foreign.err"
legacy_foreign_status=$?
set -e
[[ $legacy_foreign_status -eq 1 ]]
grep -Fq 'not a declared release member' "$tmp_root/legacy-foreign.err"
[[ -f "$FOREIGN_HOME/Lab_Project/review_sentinel.txt" ]]
[[ -f "$FOREIGN_HOME/.local/share/SOP-GEO-001/releases/1.5.0/SOP_GEO_001_v1.5.0.R" ]]
[[ ! -e "$FOREIGN_HOME/.local/share/SOP-GEO-001/lifecycle.py" ]]

# A nonmember sentinel inside the old release directory cannot be authorized by
# adding it to the installation record with matching bytes and mode.
SENTINEL_HOME="$tmp_root/home-legacy-sentinel"
make_legacy_home "$SENTINEL_HOME"
SENTINEL_PATH="$SENTINEL_HOME/.local/share/SOP-GEO-001/releases/1.5.0/review_sentinel.txt"
printf 'sentinel\n' > "$SENTINEL_PATH"
python3 - "$SENTINEL_HOME" <<'SENTINEL_FIXTURE'
import hashlib
import json
import stat
import sys
from pathlib import Path

home = Path(sys.argv[1])
sentinel = home / ".local/share/SOP-GEO-001/releases/1.5.0/review_sentinel.txt"
record_path = home / ".local/share/SOP-GEO-001/INSTALL_MANIFEST.json"
record = json.loads(record_path.read_text())
record["files"].insert(0, {
    "path": ".local/share/SOP-GEO-001/releases/1.5.0/review_sentinel.txt",
    "bundle_path": None,
    "sha256": hashlib.sha256(sentinel.read_bytes()).hexdigest(),
    "mode": format(stat.S_IMODE(sentinel.stat().st_mode), "04o"),
})
record_path.write_text(json.dumps(record) + "\n")
SENTINEL_FIXTURE
set +e
(cd "$bundle" && HOME="$SENTINEL_HOME" ./SOP-GEO-001 --upgrade) \
  >"$tmp_root/legacy-sentinel.out" 2>"$tmp_root/legacy-sentinel.err"
legacy_sentinel_status=$?
set -e
[[ $legacy_sentinel_status -eq 1 ]]
grep -Fq 'not a declared release member' "$tmp_root/legacy-sentinel.err"
[[ -f "$SENTINEL_PATH" ]]
[[ -f "$SENTINEL_HOME/.local/share/SOP-GEO-001/releases/1.5.0/SOP_GEO_001_v1.5.0.R" ]]
[[ ! -e "$SENTINEL_HOME/.local/share/SOP-GEO-001/lifecycle.py" ]]

# The same external sentinel jointly declared in the old release members and in
# the installation record, with matching bytes/mode and an updated release
# digest, must still be refused: agreement between the two records cannot
# authorize ownership outside the fixed v1.5.0 layout.
JOINT_HOME="$tmp_root/home-legacy-joint"
make_legacy_home "$JOINT_HOME"
mkdir -p "$JOINT_HOME/Lab_Project"
printf 'sentinel\n' > "$JOINT_HOME/Lab_Project/review_sentinel.txt"
python3 - "$JOINT_HOME" <<'JOINT_FIXTURE'
import hashlib
import json
import stat
import sys
from pathlib import Path

home = Path(sys.argv[1])
product_root = home / ".local/share/SOP-GEO-001"
sentinel = home / "Lab_Project/review_sentinel.txt"
release_path = product_root / "releases/1.5.0/RELEASE_MANIFEST.json"
record_path = product_root / "INSTALL_MANIFEST.json"
release = json.loads(release_path.read_text())
record = json.loads(record_path.read_text())
digest = hashlib.sha256(sentinel.read_bytes()).hexdigest()
mode = format(stat.S_IMODE(sentinel.stat().st_mode), "04o")
release["members"].append({
    "stable_id": "outside_sentinel",
    "bundle_path": "Lab_Project/review_sentinel.txt",
    "bundle_sha256": digest,
    "install_disposition": "installed",
    "installed_relative_path": "Lab_Project/review_sentinel.txt",
    "mode": mode,
})
release_path.write_text(json.dumps(release) + "\n")
record["files"].append({
    "path": "Lab_Project/review_sentinel.txt",
    "bundle_path": None,
    "sha256": digest,
    "mode": mode,
})
release_sha = hashlib.sha256(release_path.read_bytes()).hexdigest()
for entry in record["files"]:
    if entry["path"] == (
        ".local/share/SOP-GEO-001/releases/1.5.0/RELEASE_MANIFEST.json"
    ):
        entry["sha256"] = release_sha
record_path.write_text(json.dumps(record) + "\n")
JOINT_FIXTURE
set +e
(cd "$bundle" && HOME="$JOINT_HOME" ./SOP-GEO-001 --upgrade) \
  >"$tmp_root/legacy-joint.out" 2>"$tmp_root/legacy-joint.err"
legacy_joint_status=$?
set -e
[[ $legacy_joint_status -eq 1 ]]
grep -Fq 'outside the documented layout' "$tmp_root/legacy-joint.err"
[[ -f "$JOINT_HOME/Lab_Project/review_sentinel.txt" ]]
[[ -f "$JOINT_HOME/.local/share/SOP-GEO-001/releases/1.5.0/SOP_GEO_001_v1.5.0.R" ]]
[[ ! -e "$JOINT_HOME/.local/share/SOP-GEO-001/lifecycle.py" ]]

# A record that omits a declared release member is refused before any change.
OMITTED_HOME="$tmp_root/home-legacy-omitted"
make_legacy_home "$OMITTED_HOME"
python3 - "$OMITTED_HOME" <<'OMITTED_FIXTURE'
import json
import sys
from pathlib import Path

home = Path(sys.argv[1])
record_path = home / ".local/share/SOP-GEO-001/INSTALL_MANIFEST.json"
record = json.loads(record_path.read_text())
record["files"] = [
    entry for entry in record["files"]
    if entry["path"] != ".local/share/SOP-GEO-001/uninstall.sh"
]
record_path.write_text(json.dumps(record) + "\n")
OMITTED_FIXTURE
set +e
(cd "$bundle" && HOME="$OMITTED_HOME" ./SOP-GEO-001 --upgrade) \
  >"$tmp_root/legacy-omitted.out" 2>"$tmp_root/legacy-omitted.err"
legacy_omitted_status=$?
set -e
[[ $legacy_omitted_status -eq 1 ]]
grep -Fq 'omits declared release members' "$tmp_root/legacy-omitted.err"
[[ -f "$OMITTED_HOME/.local/share/SOP-GEO-001/uninstall.sh" ]]
[[ -f "$OMITTED_HOME/.local/share/SOP-GEO-001/releases/1.5.0/SOP_GEO_001_v1.5.0.R" ]]
[[ ! -e "$OMITTED_HOME/.local/share/SOP-GEO-001/lifecycle.py" ]]

# Unclaimed user content inside product locations is preserved by refusing the
# adoption before publication instead of adopting or deleting it.
UNCLAIMED_HOME="$tmp_root/home-legacy-unclaimed"
make_legacy_home "$UNCLAIMED_HOME"
UNCLAIMED_PATH="$UNCLAIMED_HOME/.local/share/SOP-GEO-001/releases/1.5.0/user_notes.txt"
printf 'user notes\n' > "$UNCLAIMED_PATH"
set +e
(cd "$bundle" && HOME="$UNCLAIMED_HOME" ./SOP-GEO-001 --upgrade) \
  >"$tmp_root/legacy-unclaimed.out" 2>"$tmp_root/legacy-unclaimed.err"
legacy_unclaimed_status=$?
set -e
[[ $legacy_unclaimed_status -eq 1 ]]
grep -Fq 'no release declaration owns' "$tmp_root/legacy-unclaimed.err"
grep -Fq 'user_notes.txt' "$tmp_root/legacy-unclaimed.err"
[[ -f "$UNCLAIMED_PATH" ]]
[[ -f "$UNCLAIMED_HOME/.local/share/SOP-GEO-001/releases/1.5.0/SOP_GEO_001_v1.5.0.R" ]]
[[ ! -e "$UNCLAIMED_HOME/.local/share/SOP-GEO-001/lifecycle.py" ]]

# A post-switch failure restores the replaced controls and removes this
# attempt's new objects while the v1.5.0 installation remains intact.
RESTORE_HOME="$tmp_root/home-legacy-restore"
make_legacy_home "$RESTORE_HOME"
old_manifest_sha=$(sha256sum "$RESTORE_HOME/.local/share/SOP-GEO-001/INSTALL_MANIFEST.json" | cut -d ' ' -f1)
chmod 0555 "$RESTORE_HOME/.local/bin"
set +e
(cd "$bundle" && HOME="$RESTORE_HOME" ./SOP-GEO-001 --upgrade) \
  >"$tmp_root/legacy-restore.out" 2>"$tmp_root/legacy-restore.err"
legacy_restore_status=$?
set -e
chmod 0755 "$RESTORE_HOME/.local/bin"
[[ $legacy_restore_status -eq 1 ]]
grep -Fq 'v1.5.0 installation remains in place' "$tmp_root/legacy-restore.err"
[[ "$(sha256sum "$RESTORE_HOME/.local/share/SOP-GEO-001/INSTALL_MANIFEST.json" | cut -d ' ' -f1)" == "$old_manifest_sha" ]]
[[ ! -e "$RESTORE_HOME/.local/share/SOP-GEO-001/lifecycle.py" ]]
[[ ! -e "$RESTORE_HOME/.local/share/SOP-GEO-001/releases/$version" ]]

# A cleanup failure after activation preserves the old ownership record and
# reports the retained paths instead of deleting the only old evidence.
CLEANUP_HOME="$tmp_root/home-legacy-cleanup"
make_legacy_home "$CLEANUP_HOME"
chmod 0555 "$CLEANUP_HOME/.local/share/SOP-GEO-001/releases/1.5.0"
set +e
(cd "$bundle" && HOME="$CLEANUP_HOME" ./SOP-GEO-001 --upgrade) \
  >"$tmp_root/legacy-cleanup.out" 2>"$tmp_root/legacy-cleanup.err"
legacy_cleanup_status=$?
set -e
chmod 0755 "$CLEANUP_HOME/.local/share/SOP-GEO-001/releases/1.5.0"
[[ $legacy_cleanup_status -eq 1 ]]
grep -Fq 'new version remains active' "$tmp_root/legacy-cleanup.err"
grep -Fq 'Ownership record retained' "$tmp_root/legacy-cleanup.err"
[[ -f "$CLEANUP_HOME/.local/share/SOP-GEO-001/releases/1.5.0/RELEASE_MANIFEST.json" ]]
[[ "$(cd "$CLEANUP_HOME" && HOME="$CLEANUP_HOME" "$CLEANUP_HOME/.local/bin/SOP-GEO-001" --version)" == "SOP-GEO-001 $version" ]]

UNINSTALL_HOME="$tmp_root/home-uninstall"
mkdir -p "$UNINSTALL_HOME"
(cd "$bundle" && HOME="$UNINSTALL_HOME" ./SOP-GEO-001 --install) >/dev/null
printf 'n\n' | (cd "$UNINSTALL_HOME" && HOME="$UNINSTALL_HOME" "$UNINSTALL_HOME/.local/bin/SOP-GEO-001" --uninstall) >"$tmp_root/uninstall-cancel.out"
grep -Fq 'UNINSTALL_CANCELLED: SOP-GEO-001' "$tmp_root/uninstall-cancel.out"
[[ -x "$UNINSTALL_HOME/.local/bin/SOP-GEO-001" ]]
printf 'yes\n' | (cd "$UNINSTALL_HOME" && HOME="$UNINSTALL_HOME" "$UNINSTALL_HOME/.local/bin/SOP-GEO-001" --uninstall) >"$tmp_root/uninstall.out"
grep -Fq "UNINSTALLED: SOP-GEO-001 $version" "$tmp_root/uninstall.out"
[[ ! -e "$UNINSTALL_HOME/.local/bin/SOP-GEO-001" ]]
[[ ! -e "$UNINSTALL_HOME/.local/share/SOP-GEO-001" ]]

grep -Fq 'sha256sum -c' README.md
grep -Fq 'tar -xzf' README.md
grep -Fq './SOP-GEO-001 --install' README.md
grep -Fq -- '--upgrade' README.md
grep -Fq 'SOP-GEO-001 --doctor' README.md
grep -Fq 'SOP-GEO-001 GSE325374' README.md
grep -Fq 'Lab_Project/Public_GEO' README.md
grep -Fq 'SUCCESS' README.md
grep -Fq 'FAILED' README.md
grep -Fq 'action' README.md

printf '%s\n' \
  'Release/bundle lifecycle contract: inventory closure, fresh install, installed archive upgrade, refusal, v1.5.0 adoption, ownership preservation and uninstall PASS' \
  'CURRENT_RELEASE_BUNDLE_INSTALLATION_TESTS_PASS'
