# SOP-GEO-001 Agent Rules

These rules apply to the entire repository.

## Frozen baseline

- `SOP_GEO_expression_pipeline_v0.4.15.R` is immutable. Do not edit, format,
  normalize line endings, rename, move, or regenerate it.
- Its approved SHA-256 is
  `4471ff14c0621ad9e26f5c2f5e2ae50f10b812d06838d664f6acba1a6cd2fd0d`,
  and its approved line count is 5525.
- v0.5 work may only be derived from this frozen baseline and must not silently
  replace it.

## Scientific change control

Do not change source selection, technology classification, expression-scale
assessment, the complete sample-metadata bijection, annotation behavior, or
gene-level derivation rules without explicit PI direction. Any change to
executable behavior must add or update tests that demonstrate the intended
behavior and protect the scientific contracts.

## AI permissions and prohibitions

AI agents may make authorized code changes outside the frozen baseline, perform
static checks, and run non-network tests. AI agents may not approve real GEO
results or substitute their judgment for PI scientific validation.

Without explicit PI approval, do not:

- commit, tag, or push;
- download from the network;
- install or upgrade packages;
- publish a repository or release;
- add real GEO data, expression matrices, run outputs, or credentials.

Stop and request PI direction whenever a proposed change could alter a
scientific contract or release status.
