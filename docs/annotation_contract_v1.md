# SOP-GEO-001 Annotation Scientific Contract v1

## Status and scope

This is the current PI-approved annotation scientific contract. It was first
established for v0.6.0, retained by the historical formal releases, and carried
unchanged through the current v1.4.0 formal release and v1.5.0 candidate. Its contract identifiers
are:

```text
annotation_schema_version: annotation_contract_v1
gene_key_contract_version: stable_gene_key_v1
annotation_reference_id: ensembl-r110-gene-crosswalk-v1
ensembl_release: 110
```

This contract governs annotation standardization, stable gene identity,
feature-to-gene eligibility, derived gene-level expression, provenance, and
annotation evidence. Changing it requires explicit PI authorization and the
validation evidence defined by the current change policy.

The fixed reference is Ensembl release 110:

| Species | Ensembl dataset | Official-symbol attribute | Stable attributes |
|---|---|---|---|
| Human | `hsapiens_gene_ensembl` | `hgnc_symbol` (HGNC authority) | `ensembl_gene_id`, `entrezgene_id`, `description` |
| Mouse | `mmusculus_gene_ensembl` | `mgi_symbol` (MGI authority) | `ensembl_gene_id`, `entrezgene_id`, `description` |

Production annotation is snapshot-only. Production must not call live
`useEnsembl`, `getBM` or an equivalent remote mapping fallback. A reference
release may change only during a laboratory maintenance window after regression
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
- `official_gene_symbol` is populated only from the fixed snapshot.
- `official_symbol_authority` is `HGNC` for human, `MGI` for mouse, and empty
  when no official symbol was selected.
- `gene_symbol` is a display and compatibility field, never a machine key. It
  uses an official symbol when one is uniquely resolved. Otherwise it may
  retain a non-conflicting, non-date-like source symbol for display only.
- Resolved `ensembl_gene_id` and `entrez_gene_id` are scalar fields.
- `description` is the selected display description. Its field provenance must
  identify whether it is source or reference derived.
- `gene_key`, `gene_key_namespace` and `gene_key_value` obey
  `stable_gene_key_v1`.
- `excel_date_like` is a literal `TRUE` or `FALSE`.
- `annotation_source` is a row-level compatibility summary. It is not
  authoritative field provenance.
- `annotation_reference_id` is
  `ensembl-r110-gene-crosswalk-v1` for a reference-resolved row and empty when
  no reference value participates.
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
description
mapping_status
annotation_reference_id
n_source_features
```

Requirements:

- `gene_key` is complete and unique and has the same order as the gene-level
  expression rows.
- `n_source_features` is a positive integer count of contributing feature rows.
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
feature_row_id
<sample columns...>
```

The annotation revision must not alter source numeric values, feature order or
sample columns. `feature_row_id` must match feature annotation one-to-one and
in the same order.

### Gene-level expression

The exact column order of `gene_expression_matrix.tsv` (or its
`<unit_id>__gene_expression_matrix.tsv` multi-unit form) is:

```text
official_gene_symbol
entrez_gene_id
ensembl_gene_id
gene_key
<sample columns...>
```

The first three fields support human review and database conversion.
`gene_key` is the only machine identity.

Requirements:

- `gene_key` is complete and unique.
- The four annotation columns and all sample columns have the same row order as
  the corresponding `gene_key` rows in `resolved_annotation_mapping.tsv.gz`.
- `official_gene_symbol`, `entrez_gene_id` or `ensembl_gene_id` may be empty
  when the approved key contract permits it; `gene_key` may not be empty.
- No sample numeric value is stored in the first four columns.

### Log2 visualization expression

- The identifier contract is defined by the applicable expression-output schema
  and recorded through README and the artifact inventory.
- Gene-level input uses the same first four columns as gene-level expression.
- Feature-level input uses `feature_row_id` followed by sample columns.
- A transformed/log-scale input is not transformed again.
- Visualization output never replaces source-scale or gene-level scientific
  output.

## 11. Snapshot integrity contract

The production snapshot is immutable and external to accession outputs. Its
manifest must include:

```text
snapshot_id
schema_version
archive_host
ensembl_release
species
dataset
official_symbol_attribute
row_count
file_sha256
```

Required values:

- `snapshot_id`: species-specific artifact identity derived from
  `ensembl-r110-gene-crosswalk-v1`;
- `schema_version`: `annotation_reference_snapshot_v1`;
- `archive_host`: `https://jul2023.archive.ensembl.org`;
- `ensembl_release`: `110`;
- `species`: `human` or `mouse`;
- `dataset`: `hsapiens_gene_ensembl` or `mmusculus_gene_ensembl`;
- `official_symbol_attribute`: `hgnc_symbol` or `mgi_symbol`;
- `row_count`: exact data-row count;
- `file_sha256`: lower-case 64-hex digest of exact snapshot bytes.

Before lookup, production verifies manifest schema, snapshot ID, release,
species, dataset, official-symbol attribute, row count and SHA-256. Any mismatch
is a snapshot-integrity failure. Snapshot candidates remain separate rows;
generation must not semicolon-collapse identifiers.

## 12. Missing snapshot behavior

- Production must not fall back to a remote annotation service.
- Source-level expression and source annotation may be written if every
  independent source/mapping/publication gate passes.
- Reference-derived fields remain empty.
- `mapping_status` is `missing_snapshot` where reference resolution is needed.
- Reference-dependent gene-level expression, gene annotation and collapse
  output are omitted.
- The canonical run manifest records annotation-reference status, logical ID,
  release and gene-level status. README and detailed annotation reports record
  the missing snapshot, affected species, expected snapshot ID and omitted
  outputs.
- A missing or invalid snapshot must not cause source values, feature order,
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
5. Feature expression and feature annotation have an exact ordered
   `feature_row_id` bijection.
6. The compact unit mapping conforms to its exact fixed columns and has one row
   for every feature-matrix row.
7. Snapshot manifest fields, row count and SHA-256 verify before resolution.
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
