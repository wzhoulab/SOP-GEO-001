# Project Context

## Purpose

SOP-GEO-001 is internal laboratory research software for retrieving and
harmonizing processed bulk gene-expression data from NCBI GEO while preserving
source evidence, sample identity, scientific uncertainty, and run provenance.

## Current release content

This tree contains v0.5.1 release content. It carries the Internal Stable
Production Release identity only through the PI-approved annotated `v0.5.1`
tag. The version is `0.5.1`; the CLI is
`Rscript SOP_GEO_expression_pipeline_v0.5.1.R <GSE_ACCESSION>`, with `--help`
and `--version` as non-network informational actions. A branch, working tree or
untagged commit does not independently carry release identity.

The v0.5.0 script and annotated tag remain unmodified historical release
identities. The v0.5.1 executable was promoted from the Phase 0C candidate by
changing only version identity and filename references.

## v0.5.1 RNA-seq source decision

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

## v0.5.1 validation boundary

- GSE164073: complete NCBI standardized raw-count route 1, 39,376 x 18 and
  authoritative sample coverage 18/18.
- GSE186775: NCBI Gate 1 rejected at 31/34; the unique validated author matrix
  was 33,394 x 34 with authoritative coverage 34/34.
- GSE325374: v0.5.0 microarray technical-equivalence validation, not rerun in
  this release cycle.

The validated accessions are representative release evidence, not a claim that
every GEO layout or RNA-seq supplementary matrix is supported. Wider
route/accession validation is deferred. Non-blocking risks include suspected
Excel date-conversion-like strings in author gene symbols, source-only MSTRG and
symbol-less features, and reliance on the author's GEO submission for the
biological correctness of C/N labels.

## Frozen historical baseline

`SOP_GEO_expression_pipeline_v0.4.15.R` is the PI-approved Frozen Internal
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
