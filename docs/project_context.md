# Project context

## Purpose

SOP-GEO-001 is internal laboratory research software for retrieving and
harmonizing processed bulk gene-expression data from NCBI GEO while preserving
source evidence, sample identity, scientific uncertainty, and run provenance.

## Current formal release

SOP-GEO-001 v0.7.0 is the current formal release. Its immutable annotated
`v0.7.0` tag points to release merge commit
`125312d091acaa5503a33f1c0f697bdbbfc13631`, and the corresponding GitHub
Release contains the formal WSL/Linux distribution.

The repository root contains one current formal main script:
`SOP_GEO_001_v0.7.0.R`. It is 13,553 lines with SHA-256
`de2ab105b78fae9173b37236af449feda24ae0be533ace909d9fbec338541695`.
Current `main` may contain post-release repository and documentation
housekeeping, but it does not rewrite the tagged release tree, published asset,
or formal engine identity.

The v0.7.0 CLI and distribution retain the v0.6.6 scientific contracts.
Earlier annotated release identities and the v0.4.15 frozen internal baseline
remain historical and immutable.

## Current scientific and operational boundaries

- Scientific source, platform, sample, scale, annotation, stable-key, and
  collapse rules are defined in [scientific contracts](scientific_contracts.md)
  and [annotation contract v1](annotation_contract_v1.md).
- Human and mouse annotation uses fixed Ensembl release 110 snapshots. The
  default missing or safely replaceable canonical reference can use the
  controlled installer described in
  [annotation reference deployment v1](annotation_reference_deployment_v1.md).
- Machine-record schema v1 remains the sole canonical run-manifest interface;
  see [machine-record schema v1](machine_record_schema_v1.md).
- The formal WSL/Linux CLI uses one fixed installed engine. Installation and
  removal are governed by [installation contract v1](installation_contract_v1.md)
  and the [local CLI guide](local_cli_guide.md).
- Raw-read alignment/quantification, per-GSM processed-table aggregation,
  PSI/splicing-event matrices, automatic upgrades, and universal GEO-layout
  support remain outside the current boundaries.
- Unresolved source, supported-platform, sample, scale, or mapping identity is
  a scientific stop rather than permission to guess or silently broaden scope.

## Validation status

The five required offline suites pass `142/142`: 80 engine contracts, 32
launcher contracts, and 30 installation/packaging contracts. The independent
historical identity gate passes `11/11` through annotated v0.7.0.

Approved representative real-GEO evidence covers:

- GSE164073: NCBI uniformly computed RNA-seq raw counts;
- GSE186775: independently validated author-supplementary fallback;
- GSE325374: Microarray Series Matrix;
- GSE15709: unique supported expression-platform selection in a mixed-assay
  Series;
- GSE111900: an eligible five-sample RNA-seq roster within a thirteen-sample
  mixed-assay Series; and
- GSE25099: controlled installation and use of the fixed Ensembl 110 reference
  bundle.

Five final regression studies reproduced approved scientific and canonical
outputs. GSE25099 was a separate reference-install acceptance. Nine
failure-enriched studies produced five supported successes and four correct
scientific safe stops, with no false success. This evidence is representative;
it does not validate every GEO structure, every supplementary matrix, or a
positive RNA-seq Series Matrix route.

## Roles

- Routine users provide one GSE accession and review finalized outputs; they do
  not alter scientific logic.
- Developers implement explicitly authorized changes with risk-appropriate
  tests and contract review.
- The PI alone approves real-GEO results, scientific changes, and release
  identity.
- AI may assist with authorized implementation, static analysis, and
  non-network testing, but cannot grant scientific or release approval.

## Repository and data boundary

The repository may contain source, governance, schemas, validation summaries,
and sanitized test fixtures. It must not contain real downloaded GEO data,
expression matrices, routine run outputs, host-specific manifests,
credentials, or secrets. Generated projects belong outside version control
under ignored working directories.
