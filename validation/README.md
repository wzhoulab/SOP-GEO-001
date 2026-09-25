# Validation records

This directory is the single current canonical location for SOP-GEO-001
validation and historical identity records. It replaces the retired root
`register/` subsystem. The accepted evidence bytes were moved unchanged; the
Register generator, validator, snapshot progression and earlier snapshots were
retired, and their history remains available through Git.

## Contents

| Path | Responsibility |
|---|---|
| `records/*.tsv` | Accepted capability, claim, evidence, platform, authority, artifact, exclusion, gap and relation facts. |
| `control/register_control.tsv`, `schema/*.tsv` | Accepted snapshot members that documented the evidence revision and field vocabulary. Retained only because the recorded snapshot identity covers them. |
| `generated/*` | Deterministic human-readable projections bound to the recorded snapshot. |
| `snapshots/S3R-20260817-340dc62644c4/` | The recorded snapshot manifest, canonical member digests and validation report. |
| `historical_runtime_identity.tsv` | Accepted historical Formal entrypoint filename/digest identities used when reading historical runs. |
| `v150_outcome_inventory.tsv` | Available v1.5.0-era run outcomes: 17 published SUCCESS projects and 15 retained STOPPED_FOR_REVIEW/FAILED attempts, with cause groups and scoped follow-ups. |
| `v1.*_formal_release_identity.md` | Immutable Formal release identity records. |
| `validated_real_geo_coverage.tsv` | Accepted real-GEO coverage facts. |
| `ensembl110_annotation_snapshot_artifacts.sha256` | Preserved historical v1.5.0 r110 artifact checksums. |

## Historical path mapping

The recorded snapshot manifest and canonical member digests were created while
the records lived under `register/`. Their recorded relative paths and the
canonical content hash are immutable historical identities and were not
rewritten. Each recorded `register/<relative>` path now resolves to
`validation/<relative>` with identical bytes, and the snapshot validation
report is kept beside the snapshot manifest. `tests/lib/validation_records_check.py`
verifies that mapping against the accepted manifest, and
`tests/run_current_validation_records_tests.sh` also proves that a tampered
record set is rejected. Earlier snapshots (`S3R-20260811-*`, `S3R-20260812-*`)
are preserved by Git history only.

Ordinary user runs keep their results with the task and do not write into this
repository. These records document accepted product facts; they do not
themselves accept a new result.
