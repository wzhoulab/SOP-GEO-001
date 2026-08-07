# Scientific contracts

These are the current scientific capability and stopping boundaries retained
by the SOP-GEO-001 v0.8.1 source from formal v0.8.0. A scientific change
requires explicit PI authorization, updated targeted contracts, the complete
set of applicable validation authorities with explicit denominators, and
PI-selected real-GEO validation.

## Platform and source selection

- A multi-platform study must identify one unique supported expression
  platform from platform-specific assay evidence.
- Explicitly unsupported assays may be excluded only with an audit record.
  Unresolved samples, multiple supported expression cohorts, or conflicting
  platform evidence must stop.
- Microarray processing requires one scientifically unambiguous usable Series
  Matrix; incompatible expression platforms are not silently merged.
- Bulk RNA-seq priority is NCBI uniformly computed counts, then one uniquely
  validated author supplementary expression table, then a usable RNA-seq
  Series Matrix.
- The NCBI route may be recorded as
  `rejected_incomplete_authoritative_coverage` and continue to the author route
  only when the authoritative Series SOFT roster proves that the header schema
  is valid, observed samples merely omit expected GSMs, and unexpected,
  duplicate, and unparseable counts are all zero.
- Network, retrieval, object parsing, post-retrieval coverage, scale conflict,
  and identity ambiguity are blocking; they do not authorize fallback.
- Every lower-priority source is validated independently. A preferred-route
  rejection does not make an author table acceptable, and more than one valid
  author candidate stops as ambiguous.

## Eligible roster and sample identity

- Coverage is measured against the GSM-specific eligible-expression roster,
  not every assay in a mixed study.
- Explicitly unsupported assay samples remain audited but are not required in
  the expression matrix. Any unresolved sample prevents roster narrowing.
- Every expression column maps to exactly one eligible GEO metadata row, and
  every expected eligible row appears exactly once.
- An author matrix may use the prefix before one literal `: ` in sample titles
  only when every title has a non-empty unique prefix and the complete prefix
  set equals the matrix-column set exactly.
- Fuzzy, substring, mixed-field, positional, partial, duplicate, or ambiguous
  matching is prohibited. Readable labels may be assigned only after exact
  identity is established.

## Technology and expression scale

- Technology and expression-scale classification are separate decisions.
- Structured assay metadata and route-specific evidence take precedence over
  narrative wording or filename appearance.
- `rnaseq_raw_counts` remains restricted to non-negative integer-like values
  with approved raw-count evidence.
- `rnaseq_estimated_counts` applies only to explicitly documented fractional
  count estimates from the selected, candidate-specific supported
  quantification process. Values remain fractional.
- A quantifier name, count-like filename, or generic narrative alone is not
  sufficient scale evidence.
- Low-confidence or conflicting technology or scale evidence must stop rather
  than be published as a valid result.

## Annotation and stable gene identity

- Human and mouse resolution uses immutable Ensembl release 110 snapshots with
  HGNC and MGI as the official-symbol authorities. Production does not use a
  live biomaRt mapping fallback.
- Original feature identifiers and all source annotation remain preserved.
  Source expression values, feature order, and sample columns do not change
  when annotation or derived outputs are produced.
- `stable_gene_key_v1` uses a unique non-conflicting Ensembl gene ID first and
  approved unique Entrez fallback only when no Ensembl key can be selected.
  Symbols are display fields, never machine keys.
- Ambiguous, conflicting, unmapped, and unresolved-reference features remain
  traceable at source level but do not enter gene-level matrices.
- RNA-seq raw counts sharing one stable key are summed; accepted non-count
  abundance rows are averaged. Microarray collapse uses the configured
  `max_mean`, `mean`, or `none` rule and always groups by stable key.
- Same-symbol/different-key entities remain separate; different aliases that
  resolve to one stable key may collapse together.

The exact annotation schemas, provenance fields, conflict handling, Excel-date
policy, snapshot contract, and collapse requirements are normative in
[annotation contract v1](annotation_contract_v1.md).

## Evidence and change control

Every executable behavior change requires non-network tests where feasible.
Changes to these scientific contracts additionally require explicit PI review
and PI-approved real-GEO validation selected for the affected routes and risks.

## Current evidence boundary and residual risk

Approved representative evidence includes:

| Accession | Evidence scope |
|---|---|
| GSE164073 | Complete NCBI uniformly computed RNA-seq raw-count route |
| GSE186775 | Narrow incomplete-NCBI rejection followed by one uniquely validated author matrix |
| GSE325374 | Processed Microarray Series Matrix and max-mean probe collapse |
| GSE15709 | Unique supported expression platform in a mixed-assay Series |
| GSE111900 | Eligible five-sample RNA-seq roster within a thirteen-sample mixed-assay Series |
| GSE25099 | Controlled fixed-reference installation and use |

Separate failure-enriched evidence covers strict title-prefix mapping with
fractional estimated counts and a second standardized-count case. The first
three accessions also retain detailed annotation and stable-key acceptance
evidence under `validation/`.

Known residual risks remain explicit: author gene-symbol fields may contain
Excel date-conversion-like strings; MSTRG and symbol-less features may remain
source-level only; and biological group-label correctness depends on the GEO
submission. These limitations are not permission to infer missing annotation
or reinterpret author biology.

This evidence does not establish universal GEO support, automatic acceptance
of every RSEM/Salmon output, support for raw-read processing, or support for
every RNA-seq Series Matrix. No qualifying positive real-data case has yet
validated the RNA-seq Series Matrix route.
