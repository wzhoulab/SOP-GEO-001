# SOP-GEO-001

SOP-GEO-001 is a private laboratory research-software repository for acquiring
and harmonizing processed bulk gene-expression data from NCBI GEO.

## Current status

This working tree is the SOP-GEO-001 v0.6.4 development line. It is derived
from the PI-approved annotated `v0.6.3` release but is **not** a Stable
Production Release.

- The development version is `0.6.4-dev`, recorded in `VERSION`.
- The development CLI entry point is
  `Rscript SOP_GEO_001_v0.6.4-dev.R <GSE_ACCESSION>`; `--help` and
  `--version` remain non-network informational actions.
- The stable production baseline remains the immutable annotated `v0.6.3` tag;
  this development branch does not move or rebuild that tag.
- Stage 1 removes runtime synthetic self-tests, an unused rich-manifest object,
  a derived NCBI RDS cache and the disable-able uncertainty switch. Every
  existing scientific uncertainty stop remains unconditional.
- The main workflow reuses the source-safe accession validator and shared
  SHA-256 implementation; unreferenced helper stubs were removed.
- Machine-record schema v1 remains the sole canonical run-manifest contract;
  its four file names, columns, vocabularies and `schema_version=1` are
  unchanged.
- Source selection, technology/scale classification, sample mapping,
  annotation, stable gene keys, collapse, README structure, failure/publication
  lifecycle and network retry semantics are outside the Stage 1 change scope.
- Real-GEO validation and final scientific/release approval remain PI-only.

Historical annotated tags and formal executable identities remain unmodified.
The v0.4.15 frozen baseline and its approved checksum also remain unchanged.

The machine interface is defined in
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
