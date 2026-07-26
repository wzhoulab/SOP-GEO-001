# Project Context

## Purpose

SOP-GEO-001 is internal laboratory research software for retrieving and
harmonizing processed bulk gene-expression data from NCBI GEO while preserving
source evidence, sample identity, scientific uncertainty, and run provenance.

## Current release content

This tree contains formal v0.6.3 release content. It carries Internal Stable
Production Release identity only when obtained from the PI-approved annotated
`v0.6.3` tag. The current version is `0.6.3`; the CLI is
`Rscript SOP_GEO_001_v0.6.3.R <GSE_ACCESSION>`, with `--help` and `--version`
as non-network informational actions. The formal executable was promoted from
approved development commit `3d0eb370d5251ce30a66000086fcefb5be4abb6f`
using release-identity replacements only.

The formal v0.6.2 executable and annotated tag remain unmodified historical
release identities.

The `SOP_GEO_expression_pipeline_v0.5.1.R` and v0.5.0 scripts and annotated tags
remain unmodified historical release identities. The v0.6.0 executable was
promoted from the validated v0.6.0-dev candidate by changing only version
identity and filename references.

The v0.6.1 executable was promoted from functional baseline
`0cdfcfd8d352d884d4deb3038ef50f612bd3321a` by changing only release identity
and current executable filename references.

The v0.6.2 executable was promoted from approved feature commit
`7b4f666941032220aba6b21f1106128e61bcc4ec` by changing only release identity
and current executable filename references.

## v0.6.3 machine-record boundary

Schema v1 defines one-row success/failure run identity, fixed-order QC,
effective configuration and a project-relative SHA-256 artifact inventory.
Package versions and `sessionInfo()` remain detailed environment records.
Scientific evidence stays in `07_reports/`, execution history stays in
`08_logs/`, and canonical final state stays in `09_manifest/`.

The complete interface is in `docs/machine_record_schema_v1.md`. It does not
add structured event logging, doctor/preflight behavior, a maintenance CLI,
new scientific QC or historical run-directory migration.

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
