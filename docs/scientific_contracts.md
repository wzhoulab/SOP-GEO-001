# Scientific Contracts

These contracts summarize behavior that must remain unchanged unless the PI
explicitly authorizes a scientific change and corresponding tests are added.

## Source selection

- Microarray processing requires one scientifically unambiguous usable Series
  Matrix; incompatible platforms are not silently merged or discarded.
- Bulk RNA-seq priority is: NCBI uniformly computed raw counts, then one
  uniquely validated author supplementary expression table, then a usable
  RNA-seq Series Matrix.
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
