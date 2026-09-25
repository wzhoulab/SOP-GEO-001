#!/usr/bin/env python3
"""Consistency check for the product validation records.

The accepted evidence formerly held under ``register/`` now lives under
``validation/``.  This check verifies the migrated record set, the accepted
snapshot binding (mapping each historical ``register/...`` digest path to its
current ``validation/...`` location), and the preserved Formal identities.
"""

from __future__ import annotations

import csv
import hashlib
import sys
from pathlib import Path

EXPECTED_HEADERS = {
    "artifact_refs.tsv": "artifact_id\tartifact_kind\tversion\tgit_commit\tgit_tree\truntime_manifest_sha256\tfile_sha256\tsize_bytes\treference\trole",
    "authority_refs.tsv": "authority_id\tauthority_kind\tartifact_id\tlocator\tauthority_status\tcanonical_fact_key",
    "capabilities.tsv": "capability_id\tdomain\tcell_key\tapplicability_state\tsupport_disposition\tscience_authority_id\tproduct_owner_id",
    "claims.tsv": "claim_id\tclaim_kind\taudience\tstatement\tclaim_state\tartifact_id",
    "evidence.tsv": "evidence_id\tevidence_type\tscope_key\toracle_authority_id\tevidence_state\tresult_state\tvalidity_state\tartifact_id\tinherited_from_artifact_id\tdataset_id\tenvironment_ref\tos_class\tarchitecture\truntime_role",
    "exclusions.tsv": "exclusion_id\taxis_key\treason_code\tauthority_id",
    "gaps.tsv": "gap_id\tgap_code\tclassification\tcontradiction_code\tgap_state\timpact_class\tstage3_impact\tv1_blocking\tdisposition\tauthority_id",
    "platform_qualification.tsv": "platform_id\tos_class\tarchitecture\truntime_role\tartifact_id\tqualification_state\tevidence_id",
    "relations.tsv": "relation_id\trelation_type\tfrom_id\tto_id\trequired",
}
SNAPSHOT_ID = "S3R-20260817-340dc62644c4"


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def fail(message: str) -> None:
    print(f"ERROR: {message}", file=sys.stderr)
    raise SystemExit(1)


def read_tsv(path: Path) -> list[dict[str, str]]:
    with path.open("r", encoding="utf-8", newline="") as handle:
        return list(csv.DictReader(handle, delimiter="\t"))


def main() -> int:
    if len(sys.argv) != 2:
        fail("usage: validation_records_check.py REPO_ROOT")
    root = Path(sys.argv[1]).resolve()

    if (root / "register").exists():
        fail("the retired root register/ directory is still present")
    records = root / "validation" / "records"
    if not records.is_dir():
        fail("validation/records is missing")

    for name, header in EXPECTED_HEADERS.items():
        path = records / name
        if not path.is_file() or path.is_symlink():
            fail(f"validation record is missing or unsafe: {name}")
        first = path.read_text(encoding="utf-8").splitlines()[0]
        if first != header:
            fail(f"validation record header changed: {name}")
        if len(read_tsv(path)) < 1:
            fail(f"validation record has no data rows: {name}")

    platform = (records / "platform_qualification.tsv").read_text(encoding="utf-8")
    for identity in (
        "PLAT-FORMAL-V150-WSL\tWSL\tx86_64",
        "PLAT-FORMAL-V150-MAC\tMACOS_NATIVE\tarm64",
    ):
        if identity not in platform:
            fail(f"accepted platform identity missing: {identity.split(chr(9))[0]}")
    claims = (records / "claims.tsv").read_text(encoding="utf-8")
    for identity in ("CLM-FORMAL-V150-WSL-SUPPORT", "CLM-FORMAL-V150-MAC-SUPPORT"):
        if identity not in claims:
            fail(f"accepted support claim missing: {identity}")
    artifacts = (records / "artifact_refs.tsv").read_text(encoding="utf-8")
    if "ART-FORMAL-V150" not in artifacts:
        fail("accepted Formal artifact identity ART-FORMAL-V150 is missing")

    snapshot = root / "validation" / "snapshots" / SNAPSHOT_ID
    manifest_path = snapshot / "snapshot_manifest.tsv"
    if not manifest_path.is_file():
        fail(f"recorded snapshot manifest is missing: {SNAPSHOT_ID}")
    manifest_rows = read_tsv(manifest_path)
    if len(manifest_rows) != 1:
        fail("recorded snapshot manifest must contain exactly one row")
    manifest = manifest_rows[0]
    if manifest.get("snapshot_id") != SNAPSHOT_ID:
        fail("recorded snapshot manifest identity changed")

    def migrated(historical: str) -> Path:
        if not historical.startswith("register/"):
            fail(f"unexpected historical digest path: {historical}")
        return root / "validation" / historical[len("register/"):]

    digests_path = migrated(manifest["member_digest_path"])
    if not digests_path.is_file():
        fail("recorded snapshot member digest file is missing")
    if sha256_file(digests_path) != manifest["member_digest_sha256"]:
        fail("recorded snapshot member digest file no longer matches its manifest")
    for row in read_tsv(digests_path):
        target = migrated(row["relative_path"])
        if not target.is_file():
            fail(f"canonical member is missing after migration: {row['relative_path']}")
        if sha256_file(target) != row["sha256"]:
            fail(f"canonical member bytes changed in migration: {row['relative_path']}")
        if str(target.stat().st_size) != row["size_bytes"]:
            fail(f"canonical member size changed in migration: {row['relative_path']}")

    # The accepted validation report belongs with the snapshot; its historical
    # manifest path is register/validation/register_validation.tsv.
    report_path = snapshot / Path(manifest["validation_report_path"]).name
    if not report_path.is_file():
        fail("recorded snapshot validation report is missing")
    if sha256_file(report_path) != manifest["validation_report_sha256"]:
        fail("recorded snapshot validation report no longer matches its manifest")

    generated = root / "validation" / "generated"
    for name in ("accepted_stage2_evidence.md", "allowed_claims.md", "capability_support.tsv"):
        path = generated / name
        if not path.is_file() or SNAPSHOT_ID not in path.read_text(encoding="utf-8"):
            fail(f"generated view is missing its recorded snapshot binding: {name}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
