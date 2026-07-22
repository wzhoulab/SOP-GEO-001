# Scientific Contracts

These contracts summarize behavior that must remain unchanged unless the PI
explicitly authorizes a scientific change and corresponding tests are added.

## Source selection

- Microarray processing requires one scientifically unambiguous usable Series
  Matrix; incompatible platforms are not silently merged or discarded.
- Bulk RNA-seq priority is: NCBI uniformly computed raw counts, then one
  uniquely validated author supplementary expression table, then a usable
  RNA-seq Series Matrix.
- Route 1 may be recorded as
  `rejected_incomplete_authoritative_coverage` and continue to route 2 only
  when the complete Series SOFT authoritative roster proves that the header
  schema is valid, observed samples merely omit expected GSMs, and unexpected,
  duplicate and unparseable counts are all zero.
- Network, retrieval, object parsing, Gate 2, expression-scale conflict and
  identity ambiguity are blocking failures; they do not authorize fallback.
- Route 2 must be validated independently against sample metadata parsed from
  the full Series SOFT authoritative roster. A route-1 rejection does not make
  an author table acceptable, and more than one valid author candidate stops as
  ambiguous.
- Ambiguous or failed source identity must stop rather than be guessed around.

## Technology and scale

- Technology classification and expression-scale classification are separate.
- Structured assay metadata and route-specific evidence take precedence over
  narrative wording or filename appearance.
- Low-confidence or conflicting evidence must not be published as a valid
  result.

## Sample identity

- Every expression column must map to exactly one GEO metadata row, and every
  expected metadata row must appear exactly once.
- Positional, partial, ambiguous, duplicate, or mixed-field matching is not an
  acceptable substitute for a complete bijection.
- Readable sample labels may be assigned only after identity is established.

## Annotation and gene-level output

- Original feature identifiers are preserved.
- Description fields are not assumed to be gene symbols, and ambiguous or
  multi-gene assignments are not reduced to an arbitrary first identifier.
- Gene-level output is derived only when identifier and aggregation rules are
  scientifically supported; otherwise it is omitted with an audit record.
- Source-scale expression remains traceable even when optional derived outputs
  are produced.

## Change evidence

Every executable behavior change must have non-network tests where feasible.
Changes to these contracts additionally require explicit PI review and real-GEO
validation selected and approved by the PI.

## v0.5.1 evidence boundary and residual risk

The PI-approved v0.5.1 real-GEO scope consists of GSE164073 on the complete NCBI
raw-count route (39,376 x 18; 18/18) and GSE186775 on the narrow incomplete-
coverage fallback (NCBI 31/34 rejected; unique author matrix 33,394 x 34 and
34/34 accepted). GSE325374 is prior v0.5.0 microarray technical-equivalence
evidence and was not rerun for v0.5.1. This scope does not validate every GEO
structure or all RNA-seq supplementary matrices; broader accession and route
coverage is deferred.

Known non-blocking scientific risks are retained explicitly: author gene-symbol
fields include strings that may reflect Excel date conversion; MSTRG and
symbol-less features remain available only at source level; and C/N label
correctness depends on the author's GEO submission. These limitations must not
be silently reinterpreted as validated biological annotations.
