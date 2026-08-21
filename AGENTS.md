# SOP-GEO-001 Agent Rules

These rules apply to the entire repository.

## Frozen historical baseline and formal releases

- The approved v0.4.15 baseline script identity is the
  `SOP_GEO_expression_pipeline_v0.4.15.R` blob in the immutable annotated
  `v0.4.15` tag. Its approved SHA-256 is
  `4471ff14c0621ad9e26f5c2f5e2ae50f10b812d06838d664f6acba1a6cd2fd0d`,
  and its approved line count is 5525.
- The v0.5.0, v0.5.1, and later formal release identities are defined by their
  immutable annotated tags and `tests/fixtures/historical_release_identity.tsv`.
- Annotated tags, tagged commits, historical script blobs, and their fixed line
  counts and SHA-256 identities must not be moved, rebuilt, overwritten, or
  deleted.
- The current tree does not retain superseded executable copies. Historical
  scripts must not be restored as current execution or development baselines.
- A development candidate must never be presented as a historical formal
  release or as the approved v0.4.15 development baseline.

## Current, candidate and formal identity

- The current development source is VERSION-derived. `VERSION`, the matching
  `SOP_GEO_001_v<version>.R`, and the root `software_tree_manifest.tsv` prove
  only current runtime-tree consistency.
- A frozen candidate exists only when an explicit archive path and exact
  SHA-256 are supplied to its specialized acceptance runner. Daily current
  development does not create or require candidate identity.
- Formal v1.0.0 identity is historical and independent: its annotated tag,
  tagged commit/tree, formal archive/sidecar, Register record and release
  evidence must be checked from those historical authorities, never by
  substituting current root files.
- Formal v1.4.0 is the current closed product authority. The v1.5.0 branch is
  a current candidate only: its product identity is not formal until the
  exact candidate is qualified on the authorized Mac ARM host and the later
  release/Register closure is completed.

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
