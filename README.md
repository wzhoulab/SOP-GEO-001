# SOP-GEO-001

SOP-GEO-001 is a private laboratory research-software repository for acquiring
and harmonizing processed bulk gene-expression data from NCBI GEO.

## Current status

This repository tree contains the SOP-GEO-001 v0.5.1 release content. It is an
Internal Stable Production Release only when obtained from the PI-approved
annotated `v0.5.1` tag; a branch, working tree or untagged commit does not carry
that release identity.

- The current version is `0.5.1`, recorded in `VERSION`.
- The CLI entry point is
  `Rscript SOP_GEO_expression_pipeline_v0.5.1.R <GSE_ACCESSION>`; `--help` and
  `--version` are non-network informational actions.
- `SOP_GEO_expression_pipeline_v0.5.0.R` and its annotated tag remain unmodified
  historical release identities.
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

## v0.5.1 bulk RNA-seq source contract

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

## Real-GEO validation scope

- GSE164073 exercised the complete NCBI standardized raw-count route 1:
  39,376 features x 18 samples with authoritative coverage 18/18.
- GSE186775 exercised the narrow fallback: the NCBI header was rejected at
  31/34; one 33,394-feature x 34-sample author matrix passed independently at
  34/34.
- GSE325374 is the earlier v0.5.0 microarray technical-equivalence validation.
  It was not rerun for v0.5.1.

This evidence does not validate every GEO structure or establish that all
RNA-seq supplementary matrices are supported. Broader route/accession coverage
is deferred to a later version. Non-blocking scientific risks remain: some
author gene symbols resemble Excel date conversions; MSTRG and features without
a symbol remain only in source-level output; and the biological correctness of
C/N labels depends on the author's GEO submission.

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
