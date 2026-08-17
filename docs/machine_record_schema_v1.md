# SOP-GEO-001 machine-record schema v1

## Purpose and boundary

Schema v1 remains the compatible TSV machine-readable interface for one
SOP-GEO-001 run.
It records final run state, QC disposition, effective configuration and
persisted artifacts without changing source selection, technology or scale
classification, sample mapping, annotation, collapse, matrices or project
publication lifecycle. README presentation is a projection of the same v1
facts and does not extend the machine vocabulary.

Detailed scientific evidence remains in `07_reports/`. The chronological
human-readable log remains in `08_logs/`. Canonical final state and retained
environment records are in `09_manifest/`. Schema v1 does not define structured
event logging, a doctor/preflight interface or a maintenance CLI. Stage 1 also
writes logical schema `sop-geo-001/expression-units/1`; see
[expression-units schema v1](expression_units_schema_v1.md).

The Stage 2.2 responsibility substrate assigns one production owner to each
non-scientific layer: `R/machine_contract.R` owns immutable schema constants
and vocabularies; `R/terminal_contract.R` owns status/reason/action/exit
projection; `R/machine_records.R` owns pure canonical record construction and
serialization; and `R/machine_records_io.R` owns project-artifact hashing,
record persistence and the current direct schema validator. The formal entry
continues to own bootstrap software hashing and orchestration. These ownership
boundaries do not change this schema or any scientific fact.

## Canonical files

Every final or retained run for which the staging project was established has:

```text
09_manifest/<GSE>_run_manifest.tsv
09_manifest/<GSE>_qc_summary.tsv
09_manifest/<GSE>_configuration_snapshot.tsv
09_manifest/<GSE>_artifact_inventory.tsv
```

Stage 1 also requires:

```text
09_manifest/delivery/run_status.json
09_manifest/delivery/gse_manifest.json
09_manifest/delivery/gsm_manifest.tsv
09_manifest/delivery/source_manifest.tsv
03_expression/units/<unit_id>/  # multi-unit deliveries only
```

These records carry scientific membership, completeness, source preservation
and terminal linkage. The compatible TSV records do not authorize an ambiguous
multi-unit top-level matrix alias.

All schema-v1 JSON artifacts use standards-compliant string escaping for the
complete U+0000-U+001F control range. A conforming parser recovers the exact
original decoded bytes; this representation rule does not sanitize TSVs, logs,
digests or in-memory facts and does not add a field, vocabulary or schema ID.

The following detailed environment records remain:

```text
09_manifest/<GSE>_package_versions.tsv
09_manifest/<GSE>_sessionInfo.txt
```

Other existing supporting records may remain, but they are not part of the
four-file canonical interface. A schema-v1 run does not create
`<GSE>_failure_manifest.tsv`, `<GSE>_file_checksums.tsv`,
`warning_summary.tsv` or a structured event log.

The existing detailed `07_reports/<GSE>_source_decision.tsv` has exactly these
ordered columns:

```text
priority
source
available
attempted
status
selected
detail
inventory_source
supplementary_candidate_count
inventory_status
selected_candidate_provenance
```

Its grain is one row per Owner C `route_decisions` row in policy-priority
order. Columns 1–7 are exact Owner C projections; the historical `source`
column contains the exact route ID. Columns 8–11 are non-decisional context.
Multiple selected-source provenance values are never concatenated: the scalar
is present only when all native selections share one non-missing value.
Per-unit selected-source identity remains in Owner C native selections,
`unit_manifest.json` and `source_manifest.tsv`.

## Common serialization contract

- Encoding is UTF-8 and line endings are LF.
- Fields are tab-separated and never quoted.
- The header and data-column order are exact.
- Missing values are the two characters `NA`.
- Booleans are `TRUE` or `FALSE`.
- Timestamps use ISO 8601 with a numeric timezone offset, for example
  `2026-07-25T13:49:07-04:00`.
- Field names are lowercase `snake_case`.
- Paths use `/`, are relative to the project root, contain no `.` or `..`
  segment and are not URLs.
- Records contain no absolute path, token, password, API key, credential or
  other secret.
- SHA-256 values are 64 lowercase hexadecimal characters.
- Row order is deterministic as specified below.
- `schema_version` is `1`.

## Run manifest

`<GSE>_run_manifest.tsv` has exactly one data row and these columns:

```text
record_type
schema_version
accession
run_id
run_status
overall_qc_status
action_required_code
pipeline_name
pipeline_version
script_filename
script_sha256
run_started_at
run_completed_at
technology
expression_scale
selected_source_type
selected_source_name
sample_count
sample_mapping_status
feature_row_count
gene_row_count
annotation_reference_status
annotation_reference_id
annotation_reference_release
gene_level_status
failure_stage
failure_reason_code
readme_path
qc_summary_path
configuration_snapshot_path
artifact_inventory_path
run_log_path
```

`record_type` is `run_manifest`. Success and failure use this same filename and
schema.

### Run-manifest vocabularies

`run_status`:

```text
SUCCESS
STOPPED_FOR_REVIEW
FAILED
```

`overall_qc_status`:

```text
PASS
PASS_WITH_NOTE
REVIEW_REQUIRED
FAIL
NOT_COMPLETED
```

`action_required_code`:

```text
NONE
REVIEW_NOTES
RERUN_AFTER_ENVIRONMENT_FIX
RERUN_AFTER_EXTERNAL_ACCESS_RECOVERY
MANUAL_SCIENTIFIC_REVIEW
CONTACT_MAINTAINER
```

`sample_mapping_status`:

```text
COMPLETE
INCOMPLETE
NOT_EVALUATED
```

`annotation_reference_status`:

```text
AVAILABLE
MISSING_REQUIRED
NOT_APPLICABLE
NOT_EVALUATED
```

`gene_level_status`:

```text
GENERATED
NOT_APPLICABLE
NOT_GENERATED_MISSING_REFERENCE
NOT_EVALUATED
```

`failure_stage` is `NA` for `SUCCESS`; otherwise it is one of
`SCIENTIFIC_REVIEW`, `ENVIRONMENT_SETUP`, `EXTERNAL_ACCESS`,
`PIPELINE_EXECUTION` or `OUTPUT_VALIDATION`.

`failure_reason_code` is `NA` for `SUCCESS`; otherwise it is one of
`SCIENTIFIC_REVIEW_REQUIRED`, `ENVIRONMENT_FAILURE`,
`EXTERNAL_ACCESS_FAILURE`, `PIPELINE_ERROR` or
`REQUIRED_OUTPUT_VALIDATION_FAILED`.

Technology, scale and source fields use the existing pipeline outcomes; schema
v1 does not add a scientific classification. They are `NA` when the run stops
before the fact was established. `selected_source_name` is a logical name,
platform accession or basename, never an absolute path or URL.

Counts are non-negative base-10 integers or `NA`. `script_filename` is a
basename and `script_sha256` identifies the exact copied executable.

### Multi-unit success projection

The canonical record is a GSE/run summary; expression-unit detail remains in
logical schema `sop-geo-001/expression-units/1`. A multi-unit `SUCCESS` is
valid only after every delivered unit gate passes, the unit GSM rosters are
disjoint and their union exactly equals the confirmed in-scope roster.

For more than one unit, `sample_count` is that canonical unique GSM union and
`sample_mapping_status` is `COMPLETE`. Technology, expression scale, selected
source type/name, annotation-reference fields and gene-level status are
reported only when the unit values are identical; otherwise the existing
missing representation `NA` is used. `feature_row_count` and `gene_row_count`
are always `NA`, because no single GSE-wide matrix exists. Unit row counts are
never summed to manufacture a GSE-wide dimension. The existing success/QC and
action vocabularies are unchanged.

Multi-unit status is derived from the validated GSE manifest cardinality, not
from recursive `unit_manifest.json` counts. Expected unit IDs, unit-directory
IDs, unit-manifest IDs and corresponding artifact-inventory paths must be
unique and equal as exact sets.

The five record pointers are project-relative. `readme_path`,
`qc_summary_path`, `configuration_snapshot_path` and
`artifact_inventory_path` are required. `run_log_path` is `NA` only when a run
stopped before a log file could be created.

## QC summary

`<GSE>_qc_summary.tsv` has exactly these columns:

```text
record_type
schema_version
check_id
category
status
observed_value
action_required_code
evidence_path
note
```

`record_type` is `qc_summary`. It contains exactly one row for each core check,
in this order:

```text
RUN_COMPLETION
TECHNOLOGY_CLASSIFICATION
SOURCE_SELECTION
EXPRESSION_SCALE_CLASSIFICATION
SAMPLE_MAPPING
ANNOTATION_REFERENCE
GENE_LEVEL_OUTPUT
REQUIRED_OUTPUT_VALIDATION
```

The matching `category` values are, in order:

```text
run
technology
source
scale
sample_mapping
annotation
gene_level
output_validation
```

`status`:

```text
PASS
PASS_WITH_NOTE
REVIEW_REQUIRED
FAIL
NOT_APPLICABLE
NOT_EVALUATED
```

`action_required_code` uses the run-manifest vocabulary. An evidence path is
project-relative and must exist when it is not `NA`.

Normal exclusion of features under the existing annotation contract does not
by itself change a check from `PASS`. A contract-satisfying fallback,
aggregation or other fact already presented as a README review note may use
`PASS_WITH_NOTE`. A missing required fixed annotation reference that prevents
gene-level output uses `REVIEW_REQUIRED`. A check not reached after an early
stop uses `NOT_EVALUATED`; a check outside the applicable scientific route uses
`NOT_APPLICABLE`.

### Overall-QC derivation

The manifest value is derived from QC rows in this order:

1. `run_status == FAILED` or any QC `FAIL` gives `FAIL`.
2. Otherwise any `REVIEW_REQUIRED` gives `REVIEW_REQUIRED`.
3. Otherwise any `PASS_WITH_NOTE` gives `PASS_WITH_NOTE`.
4. Otherwise, if every applicable check is `PASS`, the result is `PASS`.
5. Otherwise an incomplete run whose QC cannot be completed gives
   `NOT_COMPLETED`.

A `STOPPED_FOR_REVIEW` record must contain at least one
`REVIEW_REQUIRED` row. An overall status is never supplied independently of
this derivation.

## Configuration snapshot

`<GSE>_configuration_snapshot.tsv` has exactly these columns:

```text
record_type
schema_version
key
value
value_type
origin
description
```

`record_type` is `configuration_snapshot`. `value_type` is one of `character`,
`boolean`, `integer` or `numeric`. `origin` is one of:

```text
cli
environment
default
derived
```

The SOP writer emits the following effective keys in this deterministic order:

```text
accession
source_priority_policy
strict_sample_mapping
stop_when_uncertain
annotation_reference_mode
annotation_reference_id
annotation_release
annotation_reference_filename
annotation_reference_sha256
annotation_reference_resolution_method
gene_key_contract
rnaseq_count_collapse_method
rnaseq_abundance_collapse_method
microarray_collapse_method
visualization_policy
log2_pseudocount
keep_source_files
replace_existing_project
preserve_failed_runs
package_update_mode
```

`stop_when_uncertain` remains the literal boolean `TRUE` for schema-v1
compatibility. From v0.6.4 onward it records an unconditional scientific
invariant rather than a maintainer switch; no permissive override exists.

`keep_source_files` likewise remains literal `TRUE`. It is a fixed retention
invariant, not a user switch; false or invalid internal input is rejected by
configuration validation before acquisition or publication.

The snapshot contains only values that affected the run. An unresolved or
inapplicable derived reference filename/checksum is `NA`. Reference identity is
represented by logical ID, release, basename, checksum and resolution method;
the annotation root is never recorded. The file contains no environment dump,
temporary R object, token or credential.

## Artifact inventory

`<GSE>_artifact_inventory.tsv` has exactly these columns:

```text
record_type
schema_version
artifact_id
role
relative_path
description
required
exists
size_bytes
sha256
rows
columns
data_level
expression_scale
validation_status
```

`record_type` is `artifact_inventory`. `role` is one of:

```text
input
metadata
annotation
expression
report
log
manifest
environment
```

Rows contain only files actually persisted under the project root. Discovered
but unpersisted candidate sources are not artifacts; their selection and
exclusion remain in the source-decision report.

Rows are sorted bytewise by `relative_path`; `artifact_id` is assigned after
sorting as `artifact_0001`, `artifact_0002`, and so on. Both `artifact_id` and
`relative_path` are unique. `required` expresses whether the file was required
for this particular run. Because only persisted files are listed, `exists` is
`TRUE`.

Every regular artifact except the inventory itself records `size_bytes` and
lowercase SHA-256. The inventory includes its own relative path so the
persisted-file set is complete, but its `size_bytes`, `sha256`, `rows` and
`columns` are `NA`, and its `validation_status` is
`SELF_NOT_CHECKSUMMED`. Other checksum-verified rows use `VALIDATED`.

Expression matrices record their scientific matrix row and sample-column
counts, `data_level` (`feature` or `gene`) and the existing expression-scale
value whenever applicable. Non-matrix values are `NA`. The inventory never
reads, lists or checksums a file outside the project root.

The inventory also records the captured formal entry script, runtime modules
and `software_tree_manifest.tsv`. These additive provenance artifacts do not
change schema v1 or the meaning of `script_filename`/`script_sha256`; the
latter remain entry-script-only fields. See
[software-tree identity v1](software_tree_identity_v1.md).

## Validation contract

The schema-v1 validator rejects a project unless:

- all four canonical files exist;
- every file has its exact required columns;
- the run manifest has one row;
- core QC checks are unique and in the required order;
- configuration keys are unique and in the required order;
- artifact IDs and paths are unique and artifact rows are path-sorted;
- every controlled value uses its allowed vocabulary;
- paths obey the relative POSIX contract;
- timestamps, booleans, counts and SHA-256 strings have canonical forms;
- referenced evidence and artifact paths exist when required;
- all recorded SHA-256 values can be recomputed;
- manifest script identity matches the copied script artifact;
- overall QC status equals the fixed derivation;
- README cross-fields agree with the manifest; and
- serializing the same record again produces identical bytes.

Validation occurs inside the existing staged project before its atomic
directory publication. The same validator and atomic publication owner apply
to ordinary and multi-unit success. Schema v1 creates no additional
publication or migration mechanism and does not modify historical tagged code
or old run directories.

### Recorded validator-governance discrepancy

The validation list above is the existing documented combined validation
surface; it is not a statement that every check is performed inside the one
`validate_machine_record_schema` call. At the accepted Stage 2.1 checkpoint,
the direct validator rejects missing canonical files; canonical column drift;
invalid controlled values; missing, duplicated or reordered QC identities;
inconsistent overall QC; unsafe paths; missing referenced artifacts; malformed
SHA-256 text; formal-entry identity inconsistency; and duplicate artifact
paths. It preserves acceptance for a same-length non-entry artifact tamper with
a still well-formed recorded hash and for a same-length README prose tamper.
Independent checksum-integrity, README/contract and deterministic
serialization tests own those separate checks.

Stage 2.2 preserves those direct enforcement and non-enforcement boundaries
exactly. The broader documentation-to-direct-validator allocation remains a
deferred governance item; this stage neither expands the validator nor removes
any separately enforced authority surface.
