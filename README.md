# SOP-GEO-001

SOP-GEO-001 is a private laboratory research-software repository for acquiring
and harmonizing processed bulk gene-expression data from NCBI GEO.

## Current status

This working tree contains formal SOP-GEO-001 v0.6.3 release content. It carries
Internal Stable Production Release identity only when obtained from the
PI-approved annotated `v0.6.3` tag.

- The current version is `0.6.3`, recorded in `VERSION`.
- The CLI entry point is
  `Rscript SOP_GEO_001_v0.6.3.R <GSE_ACCESSION>`; `--help` and
  `--version` are non-network informational actions.
- The annotated `v0.6.3` tag identifies this approved release and must not be
  moved or rebuilt.
- The annotated `v0.6.2` tag and its formal executable identity remain
  unmodified.
- The annotated `v0.6.1` tag and its formal executable identity remain
  unmodified.
- The annotated `v0.6.0` tag and its historical executable identity remain
  unmodified.
- `SOP_GEO_expression_pipeline_v0.5.1.R` and its annotated tag remain an
  unmodified historical release identity.
- `SOP_GEO_expression_pipeline_v0.5.0.R` and its annotated tag also remain
  unmodified historical release identities.
- `SOP_GEO_expression_pipeline_v0.4.15.R` remains the immutable Frozen Internal
  Development Baseline from which v0.5.0 was derived.
- v0.4.15 remains an internal development baseline, not a Stable Production
  Release or an approval for public distribution.
- Routine users must not modify source selection, technology classification,
  expression-scale assessment, sample mapping, annotation, gene-level rules,
  or other scientific workflow logic.
- Real-GEO validation and final scientific approval are performed by the
  Principal Investigator (PI).

The frozen baseline retains its approved `GSE325374` user input. Its approved
checksum is recorded in `validation/v0.4.15.sha256`.

The v0.6.3 machine interface is defined in
[machine-record schema v1](docs/machine_record_schema_v1.md). Project READMEs
remain concise human summaries; they do not duplicate the complete schema.

## v0.6 annotation reference and gene identity

Annotation follows [annotation_contract_v1](docs/annotation_contract_v1.md).
Human and mouse resolution uses immutable Ensembl release 110 snapshots with
HGNC and MGI as the respective official-symbol authorities. Production does not
perform live biomaRt fallback.

Gene-level machine identity follows `stable_gene_key_v1`: unique Ensembl gene
IDs take priority, with approved unique non-conflicting Entrez fallback.
Symbols are display fields and never machine keys. Ambiguous, conflicting and
unmapped features remain available at source level but do not enter gene-level
matrices. Source expression values, feature order and sample columns are
preserved.

Complete snapshots are external deployment artifacts and must not be committed.
Their canonical filenames, standard deployment location, manifests and
verification procedure are defined in
[the snapshot deployment guide](docs/annotation_reference_deployment_v1.md).

## Retained source and sample contract

The priority is NCBI uniformly computed counts, then one uniquely validated
author supplementary matrix, then a usable RNA-seq Series Matrix. Route 1 is
labelled `rejected_incomplete_authoritative_coverage` and allowed to continue to
route 2 only when the complete Series SOFT authoritative roster proves all of
the following: the standardized-count header schema is valid; observed sample
columns merely omit expected GSMs; and unexpected, duplicate and unparseable
counts are zero. Network, retrieval, object parsing, Gate 2, scale conflict,
identity ambiguity and other failure classes continue to stop safely.

Route 2 does not inherit acceptance from a route-1 rejection. Every author
matrix is independently validated against metadata parsed from the full Series
SOFT roster and exactly one candidate must pass the parser, mapping, coverage,
scale and bijection contracts.

## Network acquisition contract

Required public GEO/NCBI HTTPS resources use at most three transport attempts
with bounded backoff. Only approved transient access failures are retried;
content parsing, source routing, sample mapping, scale validation, annotation
and collapse are each evaluated once. Completed run-local files are reused,
and an exhausted transient request remains an external-access failure rather
than being reported as resource absence.

## Real-GEO validation scope

- GSE164073 passed 32/32 annotation acceptance checks: source expression
  39,376 x 18; gene-level expression 25,736 x 18.
- GSE186775 passed 25/25: source expression 33,394 x 34; gene-level expression
  32,122 x 34. All 23 Excel-date-like rows were flagged, and all 930 MSTRG
  rows remained feature-level.
- GSE325374 passed 26/26: source expression 70,523 x 20; gene-level expression
  19,669 x 20. All 206 multi-probe stable-key groups used the audited max-mean
  representative, and the already log-like input correctly omitted a redundant
  visualization transform.
- For all three datasets, source selection, source matrix dimensions, feature
  order, sample columns, numeric values, sample mapping, annotation and
  gene-level outputs remained invariant to the approved v0.6.2 release.

This evidence does not validate every GEO structure or establish that all
RNA-seq supplementary matrices are supported. Broader route/accession coverage
remains outside this release evidence. The sanitized v0.6.0 validation summary
is under `validation/`; complete run outputs remain outside the repository.

## Repository boundaries

Source code, governance documents, schemas, and sanitized non-network test
fixtures may be version controlled. Real GEO downloads, expression matrices,
run directories, credentials, and other research outputs must not be committed.

The script under `legacy/` is an archived educational prototype. It is not a
production implementation and is not automatically part of any future public
release package.

## Development authority

All development must follow `AGENTS.md` and the scientific contracts under
`docs/`. Commit, tag, push, network-download, and package-upgrade operations
require explicit PI approval.
