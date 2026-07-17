# Project Context

## Purpose

SOP-GEO-001 is internal laboratory research software for retrieving and
harmonizing processed bulk gene-expression data from NCBI GEO while preserving
source evidence, sample identity, scientific uncertainty, and run provenance.

## Current baseline

`SOP_GEO_expression_pipeline_v0.4.15.R` is the PI-approved Frozen Internal
Development Baseline for v0.5 work. It is not a Stable Production Release and
does not carry public-release approval.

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
