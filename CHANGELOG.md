# Changelog

All notable repository-governance and pipeline changes will be documented here.

## 0.5.1 - 2026-07-22

- Promoted `SOP_GEO_expression_pipeline_v0.5.1.R` as the PI-approved Internal
  Stable Production Release, derived directly from the annotated v0.5.0
  release content.
- Added an authoritative expected-sample roster from the full Series SOFT
  `!Series_sample_id` header for the NCBI standardized RNA-seq count route.
- Added pre-retrieval and post-retrieval GSM coverage gates. Route 1 may be
  rejected as `rejected_incomplete_authoritative_coverage` and continue to
  route 2 only when its header schema is valid, observed columns merely omit
  expected GSMs, and unexpected, duplicate and unparseable counts are all zero.
- Required a route-2 author table to form a unique, complete bijection against
  metadata independently parsed from the full Series SOFT authoritative roster.
  Network, retrieval, object parsing, Gate 2, scale conflict, identity ambiguity
  and all other failure classes remain blocking.
- Recognized the explicit GEO processing phrase `raw gene counts` as raw-count
  scale evidence when the matrix is non-negative and integer-like.
- Added early package/API/advisory/session provenance and a production failure
  coordinator so early RNA-seq safe stops retain their evidence.
- Added fully synthetic, non-network Phase 0C tests for strict SOFT/header
  parsing, occurrence/set audits, callback blocking and fallback, complete
  author-table identity/scale validation, metadata preservation and real
  staging-to-failed coordination.
- Recorded PI-approved real-GEO validation: GSE164073 accepted the complete
  NCBI standardized raw-count route at 39,376 x 18 with 18/18 authoritative
  coverage; GSE186775 rejected the NCBI header at 31/34 and accepted the unique
  33,394 x 34 author matrix at 34/34. GSE325374 remains the earlier v0.5.0
  microarray technical-equivalence validation and was not rerun for v0.5.1.
- Recorded non-blocking risks: suspected Excel date-conversion-like author gene
  symbols; source-only retention of MSTRG and symbol-less features; dependence
  of C/N biological labels on the author's GEO submission; and deferral of
  broader accession/route coverage to a later version. These validations do not
  establish universal GEO-structure or supplementary-matrix support.

## 0.5.0 release content - 2026-07-19

- This repository tree contains the SOP-GEO-001 v0.5.0 release content. It is an
  Internal Stable Production Release only when obtained from the PI-approved
  annotated v0.5.0 tag.
- Added the source-safe, non-network command-line entry for a single GSE
  accession, `--help`, and `--version`.
- Preserved the complete v0.4.15 `main()` source, AST, 5172-line extent, and
  golden SHA-256 while retaining the approved scientific contracts.
- Replaced development-only candidate assertions with durable release-content
  identity and annotated-tag provenance tests.

## 0.4.15 - 2026-07-17

- Approved as the unique Frozen Internal Development Baseline for subsequent
  v0.5 development.
- Classified as an internal development baseline, not a Stable Production
  Release and not a public-release approval.
- Archived `geo_expression_downloader.R` as a legacy educational prototype.
