# Phase 0C-B3 validation record: GSE186775

## Scope and identity

- Accession: `GSE186775`
- Candidate version: `0.5.1-dev`
- Candidate SHA-256:
  `07382a6978e7a5722593198d92bbb7ecbf4614136f0bc95b68bb00b6053bfd2b`
- Candidate line count: 7204
- Validation route: NCBI route-1 incomplete-coverage rejection followed by
  independent author supplementary route-2 validation

## Sanitized result

- Final status: `SUCCESS`
- Route 1: valid standardized-count header schema; 34 authoritative samples,
  31 observed and 31 matched. Three expected GSMs were missing; unexpected,
  duplicate and unparseable counts were all zero. The source was rejected as
  `rejected_incomplete_authoritative_coverage` before retrieval.
- Route 2: exactly one author matrix passed independent parsing, scale,
  metadata mapping, authoritative coverage and sample-bijection validation
  against full Series SOFT sample metadata.
- Selected source: `validated_supplementary_table`
- Expression dimensions: 33,394 features x 34 samples
- Authoritative coverage and metadata bijection: 34/34
- Scale: `rnaseq_raw_counts`, high confidence

## Acceptance and retained risks

The PI formally accepted and closed Phase 0C-B3 for v0.5.1. Non-blocking risks
remain: some author gene-symbol values resemble Excel date conversions; MSTRG
and features without a symbol remain only in source-level output; and the
biological correctness of C/N labels depends on the author's GEO submission.
This record does not establish support for every GEO structure or every RNA-seq
supplementary matrix. Full downloads, expression values, run output and
host-specific paths remain outside the repository.
