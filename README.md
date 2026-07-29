# SOP-GEO-001

SOP-GEO-001 is a private laboratory research-software repository for acquiring
and harmonizing processed bulk gene-expression data from NCBI GEO.

## Current status

This tree is the unreleased SOP-GEO-001 v0.6.5 development line. Its only
current feature target is a read-only, post-failure `--doctor` viewer for the
most recent retained failed run. It displays the existing failure README and a
compact technical handoff from the canonical run manifest. It is not a
preflight, new diagnosis engine or repair mode; it performs no network or
current-environment inspection and creates no persistent record.
The PI-approved annotated `v0.6.4` tag and `SOP_GEO_001_v0.6.4.R` remain the
current Stable Production Release.

- The development version is `0.6.5-dev`, recorded in `VERSION`.
- The development CLI entry point is
  `Rscript SOP_GEO_001_v0.6.5-dev.R <GSE_ACCESSION>`; `--help`, `--version`
  and `--doctor` remain non-network actions.
- Production was simplified from 12,809 to 11,196 executable lines without
  changing the approved scientific contracts.
- The current offline suites cover the development executable. The non-default
  historical gate fixes eight annotated releases through v0.6.4.
- GSE164073, GSE325374 and GSE186775 were all accepted against the approved
  v0.6.3 development-candidate pre-promotion baselines, with zero scientific
  differences and zero format-only differences.
- Machine-record schema v1 remains the sole canonical run-manifest contract;
  its four file names, columns, vocabularies and `schema_version=1` are
  unchanged.
- Source selection, technology/scale classification, sample mapping,
  annotation, stable gene keys, collapse, README structure, failure/publication
  lifecycle and bounded network behavior remain the approved contracts.

Earlier annotated tags and formal executable identities remain immutable. The
v0.4.15 frozen baseline and its approved checksum also remain unchanged.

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

Each required idempotent public GEO/NCBI HTTPS request is attempted once. A
recognized transient failure receives at most one retry after one three-second
wait, for at most two total attempts. HTTP 404/410 resource absence and
parsing/scientific failures are not retried. Completed run-local files are
reused, and an exhausted transient request remains an external-access failure
rather than being reported as resource absence.

## Real-GEO validation scope

- GSE164073: direct NCBI RNA-seq route; source expression 39,376 x 18;
  gene-level expression 25,736 x 18.
- GSE325374: Microarray Series Matrix route; source expression 70,523 x 20;
  gene-level expression 19,669 x 20.
- GSE186775: incomplete-NCBI to validated-supplementary fallback; source
  expression 33,394 x 34; gene-level expression 32,122 x 34.
- For all three datasets, selected source, sample mapping, annotation,
  collapse, matrix dimensions, row/column order, NA pattern and numeric values
  were exact relative to the approved v0.6.3 development-candidate
  pre-promotion baselines.

This evidence does not validate every GEO structure or establish that all
RNA-seq supplementary matrices are supported. Broader route/accession coverage
remains outside this release evidence. The v0.6.4 acceptance record is under
`validation/`; complete run outputs remain outside the repository.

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
