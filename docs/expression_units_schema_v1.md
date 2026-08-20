# Expression-units schema v1

`sop-geo-001/expression-units/1` is the logical Stage 1 delivery schema. It is
not a product version and does not replace the formal v0.8.1 release identity.

Every started run retains `08_manifest/delivery/run_status.json`,
`08_manifest/delivery/gse_manifest.json`,
`08_manifest/delivery/gsm_manifest.tsv`,
`08_manifest/delivery/source_manifest.tsv`, a README, and exact source files.
For a multi-unit delivery, unit evidence is under
`02_annotation/<unit_id>/` and matrices are directly under `03_expression/`.
A single-unit delivery places its evidence directly under `02_annotation/` and
its matrices directly under `03_expression/`.
`gse_manifest.json` binds the authoritative, in-scope and excluded GSM
rosters; unit summaries; union/disjointness results; terminal/exit identity;
source inventory; reference snapshot; run identity; and exact script identity.
Schema-v1 JSON strings encode every U+0000-U+001F control character with a
standards-compliant JSON escape. Parsing restores the exact decoded value;
escaping changes only document representation, not scientific or provenance
facts such as an internal U+001C-delimited mapping signature.

For a multi-unit `SUCCESS`, the logical unit records remain the detailed
scientific authority while machine-record schema v1 supplies the canonical
GSE/run summary. The summary uses the exact disjoint in-scope GSM union for
sample count, reports shared unit scalars only when identical and uses `NA` for
GSE-wide feature/gene row counts because no such matrix exists. See
[machine-record schema v1](machine_record_schema_v1.md).

Each multi-unit `02_annotation/<unit_id>/unit_manifest.json` binds the full membership digest,
ordinal, organism/taxid, assay, platform, experiment-membership authority,
processing semantics, canonical GSM roster, PR-01/02/03 route, scientific
source and source-instance digest, files, precise scale/transform, feature and
reference identity, annotation level, completeness, preservation state and
artifact roles. Derived unit matrices use canonical GSM columns. Source file
references and provenance link back to exact preserved bytes and original
row/column identity.

The validated `08_manifest/delivery/gse_manifest.json` expression-unit list is the sole authority
for unit cardinality and identity. Validation rejects duplicate expected IDs
before inspecting member records, then requires exact equality among expected
IDs, annotation unit directories, `unit_manifest.json` identities and
artifact-inventory unit paths. Recursive file counts, list position and nearby
stray manifests do not select single- versus multi-unit rules.

Each expression unit has one compressed `resolved_annotation_mapping.tsv.gz`
with the fixed columns
`feature_row_id`, `source_feature_id`, `gene_key`, `gene_symbol`,
`mapping_status`, `mapping_basis`, `collapse_disposition`, and `reason_code`.
It has exactly one row for every feature-matrix row. Full annotation objects,
field-level provenance and independent collapse reports are runtime facts only
and are not persisted as output sidecars.

`source_decision.tsv` remains a fact-scoped route-decision view. It has one row
per Owner C route decision and does not duplicate rows per unit. Native Owner C
`selected_sources` rows with non-missing `unit_id` cross-check exactly against
unit manifests and retained source bytes; candidate-set selections with
`unit_id=NA` remain candidate-set scoped.

`unit_id` is `<GSE>__EU__<first-16-hex>` of SHA-256 over the sorted unique
uppercase GSM roster joined with LF. The complete digest is stored in the unit
manifest. Ordinal is display-only and is assigned by full unit ID order.

`gsm_manifest.tsv` contains one row for every authoritative GSM. In-scope rows
link exactly one unit, route and source; excluded rows retain a scope reason.
`source_manifest.tsv` records every preserved candidate or metadata file with
relative path, download time, byte size, SHA-256, archive linkage and scientific
state.

Acquired source retention is a fixed invariant. Configuration records
`keep_source_files=TRUE`; false or invalid internal injection is rejected
before acquisition or publication.

For `STOPPED_FOR_REVIEW` and `FAILED`, the status and audit manifests remain,
completed units are `RETAINED_NONFINAL`, and no GSE success marker or legacy
success alias is created. `RETAINED_NONFINAL` is an artifact qualifier, not a
new terminal state.
