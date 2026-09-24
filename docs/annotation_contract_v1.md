# SOP-GEO-001 Annotation Scientific Contract v1

## Status and scope

This is the current PI-approved annotation scientific contract. It was first
established for v0.6.0 and retained by the historical formal releases through
v1.5.0. The v1.6.0 development stage replaces the Ensembl r110 reference with
the frozen GENCODE gene tables and adopts the common gene-level layout described
in Section 10; the mapping, eligibility, aggregation and provenance rules are
retained. Its contract identifiers are:

```text
annotation_schema_version: annotation_contract_v1
gene_key_contract_version: stable_gene_key_v1
annotation_reference_id: gencode-gene-table-v1
reference_release: human GENCODE v36 (GRCh38.p13) / mouse GENCODE M25 (GRCm38.p6)
```

This contract governs annotation standardization, stable gene identity,
feature-to-gene eligibility, derived gene-level expression, provenance, and
annotation evidence. Changing it requires explicit PI authorization and the
validation evidence defined by the current change policy.

The fixed reference is the frozen GENCODE gene-table set:

| Species | Resource ID | Official-symbol authority | Reference attributes |
|---|---|---|---|
| Human | `gencode-v36-gene-table-v1` | HGNC (GENCODE `gene_name`) | `ensembl_gene_id`, `entrez_gene_id`, `gene_type`, `official_gene_symbol` |
| Mouse | `gencode-m25-gene-table-v1` | MGI (GENCODE `gene_name`) | `ensembl_gene_id`, `entrez_gene_id`, `gene_type`, `official_gene_symbol` |

The v36/M25 tables carry no resource description column, so the derived
`description` field is populated from the source only. The logical machine-record
identity is `gencode-gene-table-v1`; the per-species release is `36` or `M25`.

Production annotation is table-only. Production must not call live `useEnsembl`,
`getBM`, a reference download, or an equivalent remote mapping fallback, and must
not substitute a different release or the old r110 resource. A reference release
may change only during a laboratory maintenance window after regression
validation and PI approval.

## 1. Feature annotation runtime fact and persisted projection

The annotation engine continues to use the complete internal feature fact with
the following fields; this object is a runtime input to the existing scientific
resolution and collapse rules and is not persisted as a large output table:

```text
feature_row_id
original_feature_id
feature_id_namespace
source_gene_symbol
source_ensembl_gene_id
source_entrez_gene_id
source_description
official_gene_symbol
official_symbol_authority
gene_symbol
ensembl_gene_id
entrez_gene_id
gene_type
description
gene_key
gene_key_namespace
gene_key_value
mapping_status
symbol_status
excel_date_like
annotation_source
annotation_reference_id
annotation_conflict_detail
```

Field requirements:

- `feature_row_id` is the complete unique row identity used by source-level
  expression.
- `original_feature_id` preserves the source value before row-uniqueness
  handling or identifier normalization.
- `feature_id_namespace` explicitly classifies a source identifier, including
  `ensembl_gene`, `ensembl_transcript`, `entrez_gene`, `affymetrix_probe`,
  `stringtie_mstrg`, `source_custom` or `unknown`.
- Every `source_*` value preserves source annotation. A reference value must
  never overwrite a source value.
- `official_gene_symbol` is populated only from the fixed reference table.
- `official_symbol_authority` is `HGNC` for human, `MGI` for mouse, and empty
  when no official symbol was selected.
- `gene_symbol` is a display and compatibility field, never a machine key. It
  uses an official symbol when one is uniquely resolved. Otherwise it may
  retain a non-conflicting, non-date-like source symbol for display only.
- Resolved `ensembl_gene_id`, `entrez_gene_id` and `gene_type` are scalar
  fields derived from the fixed reference table.
- `description` is a source display field only; the v36/M25 tables carry no
  resource description. Its field provenance identifies the source.
- `gene_key`, `gene_key_namespace` and `gene_key_value` obey
  `stable_gene_key_v1`.
- `excel_date_like` is a literal `TRUE` or `FALSE`.
- `annotation_source` is a row-level compatibility summary. It is not
  authoritative field provenance.
- `annotation_reference_id` is `gencode-gene-table-v1` for a reference-resolved
  row and empty when no reference value participates.
- `annotation_conflict_detail` is empty unless the row is ambiguous or
  conflicting. It must be deterministic and must not contain machine-local
  paths.

Allowed `mapping_status` values are:

```text
concordant
reference_mapped
source_only_unverified
ambiguous
conflict
unmapped
missing_snapshot
```

Allowed `symbol_status` values are:

```text
source_equals_official
source_missing_official_available
source_differs_from_official
suspected_excel_date
source_only_unverified
missing
```

## 2. Gene annotation runtime fact

The existing gene annotation fact used to write a gene matrix has the following
internal fields and is not persisted as a separate sidecar:

```text
gene_key
gene_key_namespace
gene_key_value
official_gene_symbol
gene_symbol
ensembl_gene_id
entrez_gene_id
gene_type
description
mapping_status
annotation_reference_id
n_source_features
source_gene_id
```

Requirements:

- `gene_key` is complete and unique and has the same order as the gene-level
  expression rows.
- `n_source_features` is a positive integer count of contributing feature rows.
- `source_gene_id` is the distinct source feature identifiers that contributed
  to the row, joined in source order by semicolons. Under Microarray `max_mean`
  only the selected representative contributes; the full feature-to-gene
  relationship remains in the mapping artifact.
- Gene annotation must be resolved across all contributing features. It must
  not copy arbitrary fields from the first feature in a group.
- Reference-derived fields describe the stable gene entity.
- Source-dependent fields used for a Microarray representative must refer to
  the selected representative feature.
- Conflicting or ambiguous feature rows are not contributors to a gene row.

## 3. Persisted unit mapping projection

Each expression unit persists exactly one transparent gzip TSV at
`02_annotation/resolved_annotation_mapping.tsv.gz` for a single unit or
`02_annotation/<unit_id>/resolved_annotation_mapping.tsv.gz` for a multi-unit
run. Its exact column order is:

```text
feature_row_id
source_feature_id
gene_key
gene_symbol
mapping_status
mapping_basis
collapse_disposition
reason_code
```

Contract:

- `feature_row_id` exactly identifies one feature-matrix row and occurs once.
- `source_feature_id`, `gene_key`, and `gene_symbol` are projections of the
  already resolved internal facts; the latter two are empty when unresolved.
- `mapping_status` uses the short controlled values `resolved`, `unresolved`,
  `ambiguous`, or `excluded`.
- `mapping_basis` and `reason_code` are short existing fact codes, not long
  source text or machine-local paths.
- `collapse_disposition` is `contributed`, `excluded`, or `not_applicable`.
- When a gene matrix exists, contributed `gene_key` values correspond exactly
  to its rows. When it does not exist, no empty gene matrix or collapse sidecar
  is created.
- Full GPL rows, descriptions, aliases, chromosome/GO fields, field-level
  provenance rows and independent collapse reports remain in memory only.

## 4. `stable_gene_key_v1`

The stable gene key is a serialized namespace/value pair.

Priority 1:

```text
ensembl_gene:<ENSEMBL_GENE_ID>
```

Priority 2, only when no unique Ensembl gene can be selected:

```text
entrez_gene:<ENTREZ_ID>
```

Rules:

1. Ensembl values are versionless gene stable IDs selected uniquely and without
   conflict against source/reference evidence.
2. Entrez fallback is allowed only for a character scalar matching
   `^[0-9]+$`, with one unique reference mapping and no source/reference
   Ensembl conflict.
3. A source symbol never directly becomes a gene key.
4. A symbol-only Microarray feature becomes eligible only when the official
   symbol uniquely resolves in the fixed snapshot to one stable gene entity.
5. Aliases, suspected date strings, ambiguous symbols and unmapped symbols
   remain feature-level only.
6. One-to-many Ensembl, Entrez or symbol results are ambiguous. The first
   candidate must not be selected.
7. Source Ensembl/Entrez evidence that points to different reference entities
   is conflicting.
8. `ambiguous`, `conflict`, `unmapped` and `missing_snapshot` features have
   empty `gene_key` and do not enter the gene-level matrix.
9. Different symbols that resolve to the same stable gene key are one gene
   group.
10. Identical source symbols that resolve to different stable gene keys are
    different gene groups.

## 5. Excel-date policy

Source symbols resembling spreadsheet date conversion are evidence flags, not
automatic corrections.

1. The raw value is preserved in `source_gene_symbol`.
2. Day-month and month-day strings using month names or abbreviations are
   marked `excel_date_like=TRUE`.
3. Their `symbol_status` is `suspected_excel_date` unless a stronger conflict
   status is required by stable-ID evidence.
4. Reverse-guessing a symbol from the date-like text is prohibited.
5. A unique source Ensembl or Entrez mapping may resolve an official symbol
   from the fixed snapshot. The raw date-like value remains preserved.
6. A date-like symbol without unique stable-ID evidence is feature-level only.
7. Collapse never groups by the date-like string; it groups by `gene_key`.
8. README and annotation reports/audits record detected, uniquely resolved,
   unresolved and conflicting date-like counts. The canonical run manifest
   records only the applicable schema-v1 summary fields.

## 6. Source/reference conflict policy

All available source identifiers are compared with the fixed reference.

- Concordant source Ensembl and Entrez values may select one entity.
- A source symbol differing from the official symbol is preserved and flagged;
  it cannot override stable-ID evidence.
- An alternative alias may display the official symbol after unique stable-ID
  resolution, but the source alias remains in `source_gene_symbol`.
- A source Ensembl mapping to more than one Entrez candidate is ambiguous unless
  other approved evidence reduces it to exactly one entity without conflict.
- A source Ensembl and source Entrez pointing to different reference entities
  is `conflict`.
- A source symbol mapping to multiple stable entities is `ambiguous`.
- Conflict and ambiguity are never resolved by row order, lexical order,
  maximum expression or first candidate.
- Conflict/ambiguity details list candidate namespaces and values in
  deterministic sorted order.

## 7. Scalar ID policy

- Ensembl and Entrez columns are character scalars.
- Empty values are represented by an empty TSV field.
- Entrez values must match `^[0-9]+$`.
- Ensembl gene values must match the approved species namespace and a gene-ID
  pattern.
- Ensembl transcript IDs cannot populate `ensembl_gene_id`.
- Delimited lists, including semicolon, comma, pipe and `///`, are prohibited in
  scalar ID fields.
- One-to-many candidates are represented as multiple provenance/audit rows.
- Input strings containing multiple IDs are ambiguous until independently
  reduced to a unique stable entity by approved evidence.

## 8. RNA-seq collapse policy

Eligibility:

- The feature must have one valid `gene_key`.
- `ambiguous`, `conflict`, `unmapped` and `missing_snapshot` rows are excluded.
- Transcript and custom source IDs require a unique reference-backed gene
  mapping before eligibility.

Aggregation:

- Confirmed raw-count rows sharing one gene key are summed sample-wise.
- Accepted non-count abundance rows sharing one gene key are averaged
  sample-wise.
- Count-like but unconfirmed raw-count data are not collapsed.
- Missing values follow the explicitly tested aggregation semantics; they must
  not change source-level output.
- Same symbol/different stable keys are not merged.
- Different aliases/same stable key are merged.

Audit:

- Each gene records contributor count, all contributor `feature_row_id` values,
  aggregation method and exclusions.
- Source expression values, feature order and sample columns remain unchanged.

## 9. Microarray collapse policy

Eligibility:

- A probe with a unique Ensembl or eligible Entrez key may enter gene-level
  derivation.
- A symbol-only probe requires a unique official-symbol lookup in the fixed
  snapshot.
- Alias, date-like, ambiguous, conflicting and unmapped symbol-only probes are
  excluded.
- Strict `gene_assignment` parsing remains required. Multi-symbol, malformed
  and symbol-free assignments are excluded.

Aggregation:

- `max_mean` selects the contributing probe with the largest row mean.
- `mean` averages eligible probes sample-wise.
- `none` omits gene-level Microarray output.
- Ties use a deterministic, explicitly tested feature-row rule.
- Under `max_mean`, source-dependent gene annotation must point to the selected
  probe, not the first probe in the group.
- Under every mode, grouping is by `gene_key`, never raw symbol.

## 10. Expression output schemas

### Source-level expression

The exact column order of `feature_expression_matrix.tsv` (or its
`<unit_id>__feature_expression_matrix.tsv` multi-unit form) is:

```text
source_feature_id
<sample columns...>
```

The annotation revision must not alter source numeric values, feature order or
sample columns. `source_feature_id` is the source dataset's exact original
feature identity and must match feature annotation in the same order. A raw
identifier that repeats in the source stays repeated in this column; the unique
internal row key — which may carry a generated uniqueness suffix such as `.1`
— exists only as `feature_row_id` in `resolved_annotation_mapping.tsv.gz` and
must never be substituted for the original identifier in the matrix.

### Gene-level expression

The exact column order of `gene_expression_matrix.tsv` (or its
`<unit_id>__gene_expression_matrix.tsv` multi-unit form) is:

```text
source_gene_id
official_gene_symbol
entrez_gene_id
ensembl_gene_id
gene_type
<sample columns...>
```

`source_gene_id` is the semicolon-separated set of contributing source
identifiers; the next four fields are the reference-derived annotation. The
internal `gene_key` remains the machine identity and is retained in
`resolved_annotation_mapping.tsv.gz`.

Requirements:

- `gene_key` is complete and unique in the mapping artifact.
- The five annotation columns and all sample columns have the same row order as
  the corresponding `gene_key` rows in `resolved_annotation_mapping.tsv.gz`.
- `source_gene_id` must be non-empty. `official_gene_symbol`, `entrez_gene_id`,
  `ensembl_gene_id` or `gene_type` may be empty when the approved key contract
  permits it.
- No sample numeric value is stored in the first five columns.

### Log2 visualization expression

- The identifier contract is defined by the applicable expression-output schema
  and recorded through README and the artifact inventory.
- Gene-level input uses the same first five columns as gene-level expression.
- Feature-level input uses `source_feature_id` followed by sample columns.
- A transformed/log-scale input is not transformed again.
- Visualization output never replaces source-scale or gene-level scientific
  output.

## 11. Reference integrity contract

The production reference table is immutable and carried in the product bundle.
For each species the loader pins:

```text
resource_id
release
assembly
species
official_symbol_attribute
row_count
table_sha256
provenance_sha256
```

Required human values: `resource_id` `gencode-v36-gene-table-v1`, release `36`,
assembly `GRCh38.p13`, authority HGNC, row count 60,660, and the table and
provenance SHA-256 listed in
[annotation reference deployment v1](annotation_reference_deployment_v1.md).
Required mouse values: `resource_id` `gencode-m25-gene-table-v1`, release `M25`,
assembly `GRCm38.p6`, authority MGI, row count 55,401, and the listed SHA-256.

Before lookup, production verifies the resource identity, table schema, species
Ensembl pattern (including `_PAR_Y`), row count, scalar Entrez values, and both
SHA-256 digests. Any mismatch is a reference-integrity failure. A row carrying
several authoritative Entrez IDs contributes one candidate entity per value;
generation must not semicolon-collapse or select a representative.

## 12. Missing reference behavior

- Production must not fall back to a remote annotation service, a download, or
  a different reference release.
- Source-level expression and source annotation may be written if every
  independent source/mapping/publication gate passes.
- Reference-derived fields remain empty.
- `mapping_status` is `missing_snapshot` where reference resolution is needed.
- Reference-dependent gene-level expression, gene annotation and collapse
  output are omitted.
- The canonical run manifest records annotation-reference status, logical ID,
  release and gene-level status. README and detailed annotation reports record
  the missing reference, affected species, expected resource ID and omitted
  outputs.
- A present-but-corrupt or wrong-species/-release resource stops with a truthful
  diagnostic and leaves no substituted reference.
- A missing or invalid reference must not cause source values, feature order,
  sample columns or source identifiers to change.

## 13. README and machine-record responsibility

The run README must give a human-readable summary of reference identity,
annotation completeness, date-like symbols, conflicts, ambiguity, unmapped
features, key namespaces, exclusions, collapse policy and every conditional
output actually produced.

From v0.6.3 onward, `docs/machine_record_schema_v1.md` is the sole canonical
run-manifest contract. The deprecated v0.6.0-v0.6.2 rich success-manifest field
list is superseded and must not be restored as a second manifest or added to
schema v1.

Annotation evidence is distributed by responsibility:

| Record | Responsibility |
|---|---|
| `README.md` | Human-readable annotation status, limitations, exclusions, collapse facts and conditional outputs. |
| `08_manifest/<GSE>_run_manifest.tsv` | Schema-v1 summary fields: annotation-reference status, logical ID/release and gene-level status. |
| `08_manifest/<GSE>_qc_summary.tsv` | Annotation and gene-level QC disposition, action code and evidence pointers. |
| `08_manifest/<GSE>_configuration_snapshot.tsv` | Effective fixed-reference mode, logical ID/release, resolved reference basename/SHA-256 and resolution method. |
| `08_manifest/<GSE>_artifact_inventory.tsv` | Identity, size and SHA-256 of the persisted unit mapping and expression artifacts. |
| Unit mapping TSV | One compact mapping/collapse/provenance projection per expression unit; detailed internal facts are not persisted as duplicate sidecars. |

The snapshot's own manifest remains the integrity record defined in Section 11;
it is not a run manifest. Paths in README and canonical machine records are
project-relative or artifact-relative as required by schema v1.

## 14. Real-GEO acceptance gates

Real-GEO validation requires PI-approved accessions and controlled evidence.
Every accession must pass:

1. The current formal executable, or the exact executable under validation,
   and the snapshot identity are pinned.
2. Source selection and expression-scale decisions match their separately
   approved contracts.
3. Source download identity, source expression dimensions, numeric values,
   feature order, sample columns and metadata bijection are unchanged by the
   annotation revision.
4. No run-time remote annotation call occurs.
5. Feature expression and feature annotation have an exact ordered row
   correspondence; `source_feature_id` is the feature-matrix identifier and
   `feature_row_id` remains the unique key in the mapping artifact.
6. The compact unit mapping conforms to its exact fixed columns and has one row
   for every feature-matrix row.
7. Reference identity, row count and SHA-256 verify before resolution.
8. Gene expression has an exact ordered `gene_key` correspondence to
   `collapse_disposition=contributed` mapping facts.
9. Every gene-level row is explained by the existing collapse facts and contains no
   ambiguous, conflicting, unmapped or missing-snapshot contributor.
10. Same-symbol/different-stable-ID cases remain separate.
11. Different-alias/same-stable-ID cases resolve to one entity.
12. Excel-date-like source symbols are preserved, flagged and never
    reverse-guessed.
13. Microarray representative annotation matches the selected representative
    probe.
14. README, canonical machine records, compact unit mapping and the artifact
    SHA-256 inventory collectively describe
    reference identity, field provenance, completeness, exclusions and
    conditional outputs.

Original v0.6.0 acceptance evidence and risk cases include:

- GSE164073: distinct Entrez entities sharing `TRNAV-CAC` and conflicting
  source Ensembl crosswalks;
- GSE186775: MSTRG rows, date-like source symbols, generic duplicate symbols
  and Ensembl/Entrez mapping completeness;
- GSE325374: strict `gene_assignment`, symbol-only eligibility, duplicate
  probes and max-mean representative provenance.

Passing an accession confirms the technical contract for that evidence scope;
it does not authorize general biological interpretation, universal support, or
a future release promotion.
