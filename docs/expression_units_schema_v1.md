# Expression-units schema v1

`sop-geo-001/expression-units/1` is the logical Stage 1 delivery schema. It is
not a product version and does not replace the formal v0.8.1 release identity.

Every started run retains `run_status.json`, `gse_manifest.json`,
`gsm_manifest.tsv`, `source_manifest.tsv`, a README, `units/`, and exact source
files. `gse_manifest.json` binds the authoritative, in-scope and excluded GSM
rosters; unit summaries; union/disjointness results; terminal/exit identity;
source inventory; reference snapshot; run identity; and exact script identity.

For a multi-unit `SUCCESS`, the logical unit records remain the detailed
scientific authority while machine-record schema v1 supplies the canonical
GSE/run summary. The summary uses the exact disjoint in-scope GSM union for
sample count, reports shared unit scalars only when identical and uses `NA` for
GSE-wide feature/gene row counts because no such matrix exists. See
[machine-record schema v1](machine_record_schema_v1.md).

Each `units/<unit_id>/unit_manifest.json` binds the full membership digest,
ordinal, organism/taxid, assay, platform, experiment-membership authority,
processing semantics, canonical GSM roster, PR-01/02/03 route, scientific
source and source-instance digest, files, precise scale/transform, feature and
reference identity, annotation level, completeness, preservation state and
artifact roles. Derived unit matrices use canonical GSM columns. Source file
references and provenance link back to exact preserved bytes and original
row/column identity.

`unit_id` is `<GSE>__EU__<first-16-hex>` of SHA-256 over the sorted unique
uppercase GSM roster joined with LF. The complete digest is stored in the unit
manifest. Ordinal is display-only and is assigned by full unit ID order.

`gsm_manifest.tsv` contains one row for every authoritative GSM. In-scope rows
link exactly one unit, route and source; excluded rows retain a scope reason.
`source_manifest.tsv` records every preserved candidate or metadata file with
relative path, download time, byte size, SHA-256, archive linkage and scientific
state.

For `STOPPED_FOR_REVIEW` and `FAILED`, the status and audit manifests remain,
completed units are `RETAINED_NONFINAL`, and no GSE success marker or legacy
success alias is created. `RETAINED_NONFINAL` is an artifact qualifier, not a
new terminal state.
