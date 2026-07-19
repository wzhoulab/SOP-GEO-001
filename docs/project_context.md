# Project Context

## Purpose

SOP-GEO-001 is internal laboratory research software for retrieving and
harmonizing processed bulk gene-expression data from NCBI GEO while preserving
source evidence, sample identity, scientific uncertainty, and run provenance.

## Current release content

This repository tree contains the SOP-GEO-001 v0.5.0 release content. It is an
Internal Stable Production Release only when obtained from the PI-approved
annotated v0.5.0 tag.

The current version is `0.5.0`. Its CLI entry point is
`Rscript SOP_GEO_expression_pipeline_v0.5.0.R <GSE_ACCESSION>`, with `--help`
and `--version` available as non-network informational actions. A branch,
working tree, or untagged commit containing these files does not by itself carry
the conditional Internal Stable Production Release identity.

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
