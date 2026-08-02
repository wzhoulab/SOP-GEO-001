# Project Context

## Purpose

SOP-GEO-001 is internal laboratory research software for retrieving and
harmonizing processed bulk gene-expression data from NCBI GEO while preserving
source evidence, sample identity, scientific uncertainty, and run provenance.

## Current formal v0.7.0 context

Formal promotion and publication for SOP-GEO-001 v0.7.0 are complete. The
current formal executable is `SOP_GEO_001_v0.7.0.R` in the repository root;
the immutable annotated `v0.7.0` tag identifies that release. It retains the
v0.6.6 scientific contracts. The v0.6.6 release and all earlier annotated
release identities remain historical and immutable.

The three current offline suites pass 73/73 and the historical identity gate
passes 9/9 through annotated v0.6.5. Five final real-data regressions reproduced
approved scientific and canonical outputs exactly. Controlled GSE25099
annotation auto-install reproduced the approved four-file Ensembl release 110
bundle and outputs exactly. Across nine historical failure-enriched studies,
five succeeded and four retained the approved scientific safe stop; no false
success occurred.

Deferred boundaries remain raw-read alignment/quantification, per-GSM
processed-table aggregation, PSI/splicing-event sources and a qualifying
positive real-data case for the RNA-seq Series Matrix route. Unresolved source,
sample, platform or scale identity remains a scientific safe stop. No further
feature work is planned for the v0.6 series; v0.6.6 closes this development
series.

## Historical v0.7 Stage 2C usability boundary

The historical `0.7.0-dev` Stage 2C line added local WSL/Linux command-line
distribution without changing the v0.6.6 scientific contracts. Stage 2A added
the fixed-engine thin launcher, and Stage 2B added the user-space installer,
verified uninstaller and deterministic release builder.

Stage 2C removes the disposable `QUICK_START.md` and makes
`SOP-GEO-001 --help` the lasting installed runtime reference. The help text is
limited to the SOP purpose, the one-GSE command, the three run outcomes and the
starting point for successful-result review. Installation training, PATH and
dependency troubleshooting remain outside the help text. The release bundle
contains exactly six files, and the only R-engine change is `CLI_USAGE`.
Current test entry points resolve the project from their script paths and can
therefore run all `142/142` current contracts from an exported candidate ZIP.
Historical identity remains a separate `9/9` gate in the authoritative tagged
Git repository; the candidate ZIP does not duplicate Git tags or objects.

## v0.6.3 machine-record boundary

Schema v1 defines one-row success/failure run identity, fixed-order QC,
effective configuration and a project-relative SHA-256 artifact inventory.
Package versions and `sessionInfo()` remain detailed environment records.
Scientific evidence stays in `07_reports/`, execution history stays in
`08_logs/`, and canonical final state stays in `09_manifest/`.

The complete interface is in `docs/machine_record_schema_v1.md`. It does not
add structured event logging, doctor/preflight behavior, a maintenance CLI,
new scientific QC or historical run-directory migration.

## v0.6.4 Stage 1 boundary

Stage 1 is a PI-authorized zero-scientific-change cleanup. It removes production
runtime synthetic contract checks, the deprecated unused rich field/value
manifest object, a derived NCBI `SummarizedExperiment` RDS cache and the
`STOP_WHEN_UNCERTAIN` switch. The five existing uncertainty boundaries remain
unconditional, and schema v1 continues to record `stop_when_uncertain=TRUE` as
a fixed invariant. The main workflow now reuses the source-safe CLI accession
validator and the existing machine-record SHA-256 helper; unreferenced helper
stubs were removed without changing scientific outputs.

The downloaded NCBI raw-count and annotation files remain in `00_source/` under
existing `KEEP_SOURCE_FILES` behavior. Stage 1 does not change source routing,
coverage gates, sample mapping, technology/scale rules, annotation resolution,
stable gene keys, collapse, output schemas, README structure, failure handling,
publication or bounded network acquisition.

## Retained RNA-seq source decision

Bulk RNA-seq source priority is NCBI uniformly computed counts, then one unique
validated author supplementary matrix, then a usable RNA-seq Series Matrix.

Route 1 may continue to route 2 with status
`rejected_incomplete_authoritative_coverage` only when a complete Series SOFT
authoritative roster proves that the header schema is valid, the observed set
only lacks expected GSMs, and the unexpected, duplicate and unparseable counts
are all zero. Network, retrieval, object parsing, Gate 2, scale conflict,
identity ambiguity and other failures remain blocking. Route 2 must be
independently validated against metadata parsed from the full Series SOFT
roster; route-1 rejection never grants route-2 acceptance.

## v0.6.0 annotation and validation boundary

- Annotation uses fixed Ensembl release 110 human/mouse snapshots and
  `stable_gene_key_v1`; complete snapshots remain outside Git.
- GSE164073 passed 32/32: source 39,376 x 18; gene-level 25,736 x 18.
- GSE186775 passed 25/25: source 33,394 x 34; gene-level 32,122 x 34.
- GSE325374 passed 26/26: source 70,523 x 20; gene-level 19,669 x 20.
- Source selection, feature order, sample columns, numeric values and sample
  mapping remained invariant to the approved v0.5.1 baselines.

The validated accessions are representative release evidence, not a claim that
every GEO layout or RNA-seq supplementary matrix is supported. Wider
route/accession validation remains outside this evidence boundary. Snapshot
deployment is specified in `docs/annotation_reference_deployment_v1.md`, and
the sanitized result is in `validation/v0.6.0_annotation_validation_summary.md`.

## Frozen historical baseline

`legacy/SOP_GEO_expression_pipeline_v0.4.15.R` is the PI-approved Frozen Internal
Development Baseline from which v0.5.0 was derived. It remains historical and
immutable. It is not a Stable Production Release and does not carry
public-release approval.

The frozen file intentionally retains `GSE325374`. Its identity is fixed by the
checksum in `validation/v0.4.15.sha256`; development must not modify the file.

## Roles

- Routine users may provide a GSE accession and review finalized outputs, but
  must not alter scientific logic.
- Developers may implement PI-authorized changes with tests and documented
  contract review.
- The PI alone performs real-GEO validation, accepts scientific results, and
  approves release status.
- AI may assist with authorized implementation, static analysis, and
  non-network testing, but cannot grant scientific or release approval.

## Repository and data boundary

The repository may contain source, governance, schemas, validation summaries,
and sanitized test fixtures. It must not contain real downloaded GEO data,
expression matrices, routine run outputs, host-specific manifests, credentials,
or secrets. Generated projects belong outside version control under ignored
working directories.
## v0.6.4 Stage 2 terminal-record simplification

Stage 2 keeps schema v1 and all scientific decisions unchanged while reducing terminal record handling to one final write path. `on.exit()` now performs cleanup and failed-staging retention only; the outer error boundary records the actual condition once. Final configuration, session, QC, manifest, README/status and artifact inventory are written from the terminal outcome, and production no longer immediately rehashes every artifact, rewrites TSV files for byte comparison or reverse-parses its own README.

## v0.6.4 Stage 3 on-demand acquisition boundary

Stage 3 requests only the resources needed by the current route. A clear
single-Series-Matrix, high-confidence microarray study does not request the
full-Series SOFT file or the RNA-seq download page. Other studies read one
full-Series SOFT header, which is the sole authority for both the expected GSM
roster and the supplementary-file inventory; the live `/suppl/` directory,
dual-source merge states and inventory-conflict gate are removed.

Each required idempotent GEO/NCBI request is attempted once and receives at
most one retry after a recognized transient failure, with one three-second
delay. HTTP 404/410 are recorded as resource absence and are not retried;
parsing, source selection, sample coverage, sample mapping, scale,
annotation and collapse are never retried. Local non-empty files, one `.part`
file, zero-byte rejection, cleanup and atomic publication remain. For a
confirmed RNA-seq study, an unavailable or unparseable authoritative Series
SOFT header remains blocking; it is not treated as an empty inventory.

Stage 3 does not change the RNA-seq source priority, the narrow 31/34-style
Route-1 coverage rejection that permits independent Route-2 validation, the
requirement to detect multiple valid supplementary candidates, or any
technology, scale, mapping, annotation or collapse rule.

## v0.6.4 Stage 3.5A control-plane simplification

Stage 3.5A changes only non-scientific control flow. Series SOFT acquisition and
NCBI link inspection each use one run-local state object; the RNA-seq source
priority is executed directly rather than through a callback dispatcher; the
narrow incomplete-NCBI fallback fact is derived once; and Microarray/RNA-seq
selected payloads share one final assignment. Lower-priority scientific inputs
remain lazy and are not prepared after a blocked preferred route.

The three early package/API/advisory TSV files are written directly,
maintenance-only package snapshots are computed only in maintenance mode, and
unused dependency variables are removed. Teaching comments, technology and
scale classification, sample coverage and bijection, supplementary parsing,
annotation, collapse, output files, schema v1, failure retention and atomic
publication are unchanged.

## v0.6.4 Stage 4 and Stage 5 completion

Stage 4 established three long-term scientific/reporting, engineering and
machine-record suites. With the v0.6.5 Doctor contracts, the post-merge current
tests pass 59/59. The non-default historical identity gate retains eight
annotated releases through v0.6.4.

Stage 5 real-GEO acceptance is complete. GSE164073, GSE325374 and GSE186775
cover the direct NCBI RNA-seq route, the Microarray Series Matrix route and the
incomplete-NCBI supplementary fallback. Their accepted v0.6.4 scientific
outputs were exact relative to the approved v0.6.3 development-candidate
pre-promotion baselines, with zero scientific and zero format-only
differences. These representative datasets do not claim coverage of every GEO
layout.

No real-GEO run was performed during the v0.6.5 release stage; broader
real-GEO validation is reserved for v0.6.6.
