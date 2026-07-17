# SOP-GEO-001

SOP-GEO-001 is a private laboratory research-software repository for acquiring
and harmonizing processed bulk gene-expression data from NCBI GEO.

## Current status

- `SOP_GEO_expression_pipeline_v0.4.15.R` is the Frozen Internal Development
  Baseline for subsequent v0.5 development.
- v0.4.15 is not a Stable Production Release and is not approved for public
  distribution.
- Routine users must not modify source selection, technology classification,
  expression-scale assessment, sample mapping, annotation, gene-level rules,
  or other scientific workflow logic.
- Real-GEO validation and final scientific approval are performed by the
  Principal Investigator (PI).

The frozen baseline retains its approved `GSE325374` user input. Its approved
checksum is recorded in `validation/v0.4.15.sha256`.

## Repository boundaries

Source code, governance documents, schemas, and sanitized non-network test
fixtures may be version controlled. Real GEO downloads, expression matrices,
run directories, credentials, and other research outputs must not be committed.

The script under `legacy/` is an archived educational prototype. It is not a
production implementation and is not automatically part of any future public
release package.

## Development authority

All development must follow `AGENTS.md` and the scientific contracts under
`docs/`. Commit, tag, push, network-download, and package-upgrade operations
require explicit PI approval.
