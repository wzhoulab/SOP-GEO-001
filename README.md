# SOP-GEO-001

SOP-GEO-001 is a private laboratory research-software repository for acquiring
and harmonizing processed bulk gene-expression data from NCBI GEO.

## Current status

The current stable scientific baseline is SOP-GEO-001 v0.6.6, with formal
executable `SOP_GEO_001_v0.6.6.R`. The immutable annotated `v0.6.6` tag
identifies that Internal Stable Production Release. This working tree contains
the local formal `0.7.0` release candidate for CLI and distribution without
changing the v0.6.6 scientific contracts.

- The formal release-candidate version recorded in `VERSION` is `0.7.0`.
- A release-candidate installation runs one study with
  `SOP-GEO-001 GSEXXXXX`; `--help`, `--version` and the read-only retained-
  failure `--doctor` remain non-network CLI actions.
- The v0.6.6 release-validation offline suite passed 73/73. The non-default
  historical identity gate fixes nine annotated releases through v0.6.5.
- Five final real-data regressions reproduced their approved scientific and
  canonical outputs exactly. A separate GSE25099 acceptance confirmed
  controlled annotation auto-install with identical fixed-reference artifacts.
- Nine failure-enriched challenge studies yielded five supported successes and
  four correct scientific safe stops, with no false success.
- Machine-record schema v1 remains the sole canonical run-manifest contract;
  no CLI mode, source type, report type or machine field was added.

Earlier annotated tags and formal executable identities remain immutable. The
v0.4.15 frozen baseline and its approved checksum also remain unchanged.
The current `main` branch may contain documentation corrections made after the
v0.6.6 tag. Neither those corrections nor the v0.7 promotion rewrite or replace
immutable tagged release trees.

The machine interface is defined in
[machine-record schema v1](docs/machine_record_schema_v1.md). Project READMEs
remain concise human summaries; they do not duplicate the complete schema.

## v0.7 local CLI and distribution

Stage 2A added a thin WSL/Linux Bash launcher, and Stage 2B added a user-space
installer, manifest-verified uninstaller and deterministic release-bundle
builder. Stage 2C consolidated lasting runtime guidance into `--help`, removed
the disposable Quick Start file and changed only `CLI_USAGE` in the frozen
v0.7.0-dev RC-1 engine. Stage 3C promotes only its identity to the formal
`SOP_GEO_001_v0.7.0.R` engine. A release-candidate installation exposes these
commands:

```text
SOP-GEO-001 GSEXXXXX
SOP-GEO-001 --help
SOP-GEO-001 --version
SOP-GEO-001 --doctor
```

The launcher always uses one fixed approved engine under the user's home
directory and transparently preserves the engine's arguments, output and exit
status. The release bundle installs entirely under `$HOME`, does not use
`sudo`, does not edit shell profiles and does not bundle R. Installation,
uninstallation and current platform limits are in the
[local CLI pilot guide](docs/local_cli_pilot.md), with fixed safety rules in
the [installation contract](docs/installation_contract_v1.md).

The current contract inventory remains 80 R-engine cases, 32 launcher cases
and 30 installation/distribution cases. The six-file bundle is a local formal
release candidate: default-branch integration, the `v0.7.0` tag and private
GitHub Release publication remain separate gates. Current-suite entry points
also run from an extracted implementation-candidate snapshot without Git
metadata; the separate historical identity gate remains restricted to the
authoritative tagged repository.

## v0.6 annotation reference and gene identity

Annotation follows [annotation_contract_v1](docs/annotation_contract_v1.md).
Human and mouse resolution uses immutable Ensembl release 110 snapshots with
HGNC and MGI as the respective official-symbol authorities. Production does not
perform live biomaRt fallback.

Gene-level machine identity follows `stable_gene_key_v1`: unique Ensembl gene
IDs take priority, with approved unique non-conflicting Entrez fallback.
Symbols are display fields and never machine keys. Ambiguous, conflicting and
unmapped features remain available at source level but do not enter gene-level
matrices. Source expression values, feature order and sample columns are
preserved.

Complete snapshots are external deployment artifacts and must not be committed.
When the default project reference root is missing, v0.6.6 can install the
approved human/mouse bundle through a pinned URL and SHA-256, strict archive
validation, full two-species loader validation and atomic publication. An
existing valid snapshot is reused; unsafe or unresolved reference state stops
the run. Canonical filenames, deployment location and verification details are
defined in [the snapshot deployment guide](docs/annotation_reference_deployment_v1.md).

## Retained source and sample contract

For multi-platform studies, platform-specific assay evidence must identify one
unique supported expression platform. Explicitly unsupported assays are
recorded and excluded; unresolved or conflicting platforms stop safely.

Bulk RNA-seq priority remains NCBI uniformly computed counts, then one uniquely
validated author supplementary matrix, then a usable RNA-seq Series Matrix.
Coverage is evaluated against the GSM-specific eligible-expression roster;
excluded other-assay samples are audited but are not required in an expression
matrix, while any unresolved sample prevents roster narrowing.

Author matrices must form a complete exact metadata bijection. A title prefix
before one literal `: ` delimiter may be used only when every title provides a
non-empty unique prefix and the complete prefix set exactly equals the matrix
columns. Fuzzy, substring, mixed-field and positional matching are prohibited.

`rnaseq_estimated_counts` identifies explicitly documented fractional count
estimates from a candidate-specific supported quantification process. Values
remain fractional; this does not relax the non-negative integer contract for
`rnaseq_raw_counts`. A quantifier name or count-like filename alone is not
sufficient scale evidence.

Raw-read alignment/quantification, per-GSM processed-table aggregation and
PSI/splicing-event matrices remain out of scope. Unresolved source, sample or
scale identity remains a scientific safe stop. The positive RNA-seq Series
Matrix path has not yet received a qualifying real-data acceptance case.

## Network acquisition contract

Each required idempotent public GEO/NCBI HTTPS request is attempted once. A
recognized transient failure receives at most one retry after one three-second
wait, for at most two total attempts. HTTP 404/410 resource absence and
parsing/scientific failures are not retried. Completed run-local files are
reused, and an exhausted transient request remains an external-access failure
rather than being reported as resource absence.

## Real-GEO validation scope

- GSE164073 covers standardized NCBI RNA-seq raw counts.
- GSE186775 covers validated author-supplementary fallback.
- GSE325374 covers the Microarray Series Matrix route.
- GSE15709 covers unique expression-platform selection in a mixed-assay Series.
- GSE111900 covers an eligible five-sample RNA-seq roster within a thirteen-
  sample mixed-assay Series.
- GSE25099 confirms controlled installation and use of the fixed Ensembl 110
  annotation bundle.

Separate challenge-set evidence includes strict title-prefix supplementary
mapping with fractional estimated counts and a second standardized-count case.

This evidence does not claim universal GEO support, automatic acceptance of all
RSEM/Salmon outputs, or support for every RNA-seq Series Matrix. Complete run
outputs remain outside the repository.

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
