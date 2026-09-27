# Scientific contracts

These are the scientific boundaries carried by the current v1.6.0 release
source, qualified for WSL x86_64 and native macOS arm64. They include the two
expression-scale identities approved by the v1.6.0 Stage E scientific amendment
in Issue #44 (see "Technology and expression scale"). The published v1.5.0
product does not include those two scale identities; the v1.6.0 release does
not otherwise change the scientific method or any frozen result contract.
Formal identity is established only by the authorized release, not by this
source document.

## Platform and source selection

- Series SOFT defines authoritative roster `T`. Every GSM is classified as
  in-scope `A` or excluded `X`, with a machine-readable reason for every `X`.
- Single-cell assays are outside the supported processed bulk-expression scope.
  A sample whose direct assay metadata or direct assay text establish a
  single-cell assay is an excluded unsupported sample, not an unresolved one;
  conflicting single-cell and structured bulk evidence remains unresolved.
- Final expression units are nonempty and disjoint, and their GSM union equals
  `A`. Different organisms and GPLs are separate; complete author-declared
  experiment or processing semantics may separate experiments on one GPL.
- Microarray units use PR-01 GEO Series Matrix. RNA-seq units use PR-02 NCBI
  GEO uniformly computed RNA-seq counts, then PR-03 validated author source.
  RNA-seq Series Matrix expression is forbidden.
- The NCBI route may be recorded as
  `rejected_incomplete_authoritative_coverage` and continue to the author route
  only when the authoritative Series SOFT roster proves that the header schema
  is valid, observed samples merely omit expected GSMs, and unexpected,
  duplicate, and unparseable counts are all zero.
- Network, retrieval, object parsing, post-retrieval coverage, scale conflict,
  and identity ambiguity are blocking; they do not authorize fallback.
- Priority is applied independently per unit and sources are never mixed
  within a unit. One physical source may serve multiple units only through
  explicit exact column projections while the original file is retained.
- Every reasonable Series supplementary candidate is inspected. Filename score
  affects bounded inspection order only. Non-equivalent complete sources or
  assemblies stop; byte/numeric-equivalent duplicates are selected stably and
  recorded.

## Eligible roster and sample identity

- Coverage is measured per unit and at GSE level against `A`, not every assay
  in a mixed study.
- Explicitly unsupported assay samples remain audited but are not required in
  the expression matrix. Any unresolved sample prevents roster narrowing.
- Every expression column maps to exactly one eligible GEO metadata row, and
  every expected eligible row appears exactly once.
- Canonical identity is uppercase `^GSM[0-9]+$`. A direct unambiguous GSM token
  has priority. Otherwise one metadata field and one normalization recipe must
  form a strict GSE-wide bijection. Basic recipes are trim, whitespace
  collapse, case folding, and the complete prefix before one literal `: `.
- `GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION` is the only boundary-affix recipe.
  It may remove one terminal whitespace-delimited scale token from author
  headers only when the scale was independently established and is common to
  every participating source. It may also remove one nonempty literal prefix,
  ending in `-`, `_`, `:` or whitespace, that is shared by every relevant
  value of the single selected metadata field. Each affix is removed at most
  once from the appropriate boundary and absence leaves a value unchanged.
  All fields and recipes are enumerated; fewer transformations win, equivalent
  mappings are recorded, and conflicting valid mappings stop.
- Fuzzy, substring, mixed-field, positional, partial, duplicate, or ambiguous
  matching is prohibited. Internal-string deletion, per-sample or per-unit
  prefixes, scale inference from headers, and identity-driven unit membership
  are also prohibited. Readable labels may be assigned only after exact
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
- Controlled scale identity and a precise user label are both required. Known
  TPM, FPKM, RPKM, CPM, VST and rlog values are never relabeled as generic
  processed expression.
- `nanostring_normalized_counts` is the approved controlled identity for
  submitter-normalized, non-log NanoString/nCounter gene-count abundance. It
  requires explicit NanoString/nCounter assay identity, recorded submitter
  normalization processing, submitted normalized-count VALUE wording, a
  complete study-wide GSM VALUE consensus and a consistent non-negative
  abundance profile. It is neither raw RNA-seq counts nor microarray
  fluorescence intensity, and raw RCC processing or control-based
  recalculation stays outside this product.
- `microarray_percentile_scaled_linear_intensity` is the approved controlled
  identity for microarray signal intensity normalized by percentile/channel
  scaling and retained on a linear scale. It requires explicit
  percentile-scaling evidence, a complete study-wide GSM VALUE consensus, the
  supported microarray Series Matrix context and the existing conservative
  linear-intensity profile. Percentile scaling is not quantile normalization,
  raw intensity or log-transformed expression; conflicting log evidence or an
  incompatible numeric profile remains blocking.

## Source preservation and delivery

- Every downloaded candidate used or rejected is retained byte-for-byte with
  URL, byte size and SHA-256. Archive members also bind the parent checksum and
  member path.
- Source feature/sample identities, row/column order, numeric values and scale
  wording remain traceable. Canonical matrices may reorder deterministically
  but must link every derived row and column to its source.
- Each run writes `08_manifest/delivery/run_status.json`,
  `08_manifest/delivery/gse_manifest.json`,
  `08_manifest/delivery/gsm_manifest.tsv` and
  `08_manifest/delivery/source_manifest.tsv` under schema
  `sop-geo-001/expression-units/1`. Single-unit evidence is directly under
  `02_annotation/`; multi-unit evidence is under
  `02_annotation/<unit_id>/`, with matrices directly under `03_expression/`.
- Multi-unit runs publish no source-wide, combined or GSE-wide expression
  projection. Each unit is a separate scientific analysis input.

## Annotation and stable gene identity

- Human and mouse resolution uses the immutable GENCODE v36 (GRCh38.p13) and
  M25 (GRCm38.p6) gene tables with HGNC and MGI as the official-symbol
  authorities. The tables are product-owned local resources carried in the
  bundle. Production does not download a reference and does not use a live
  biomaRt mapping fallback.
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
of every RSEM/Salmon output, raw-read processing, spatial support, ordinary
native Linux qualification, or rat/zebrafish gene-level support.
