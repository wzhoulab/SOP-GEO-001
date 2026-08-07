# SOP-GEO-001

SOP-GEO-001 is private laboratory research software for acquiring and
harmonizing processed bulk gene-expression data from NCBI GEO.

## Current status

The current source identity is SOP-GEO-001 v0.8.1. Its engine,
`SOP_GEO_001_v0.8.1.R`, is the only current main script in the repository root.
This source identity is release-neutral: a corresponding formal release
identity is established only by the separately authorized formal merge,
annotated tag, GitHub Release, and Release-asset readback.

- `VERSION` records `0.8.1`.
- The engine is 14,775 lines with SHA-256
  `0bba986918ddff00100c08952442a42f4de2340b82d3c7132805a1adcc9d68be`.
- Cross-platform current-source acceptance contains 144 cases: 11 source-local
  metadata, 25 scientific/reporting, 48 engineering, 19 machine-record, 37
  launcher, and 4 installation source-boundary contracts.
- Frozen-candidate platform acceptance contains 103 installation and bundle
  lifecycle cases and requires an explicit archive path plus its canonical
  expected SHA-256. The runner never builds its own candidate.
- Three deterministic archive-builder contracts are a separate Linux/WSL
  maintainer authority. Together, 144 + 103 + 3 form the 250-case Linux/WSL
  complete local inventory; they are not 250 current-source cases.
- The independent historical identity gate covers all 13 formal releases
  before the current source, through annotated v0.8.0.
- Machine-record schema v1 remains the sole canonical run-manifest contract.

The latest established formal release is SOP-GEO-001 v0.8.0. Its immutable
annotated tag object `ad858ee11b9d91238fe8495b709a91b46e732e6d`
peels to commit `a0dcbc2c9f054a1b5df8bb8eb973857d0fe45fe0` and tree
`7b8e0606a3bc011d0531bd38ca6d53a6129b74da`; the corresponding
[GitHub Release](https://github.com/wzhoulab/SOP-GEO-001/releases/tag/v0.8.0)
establishes the published distribution. Its engine is 14,775 lines with
SHA-256 `169404417954eaff2c4cb247d6e9da9e15ed2650c07129bba9f39957fa13de07`.
The 129,199-byte archive has SHA-256
`5c8768793d0949a45916e3c9e4eea5b7348a5d35461be70163112eb9b0395a88`.

The frozen v0.7.0 executable header still contains the pre-publication status
string `Local formal release candidate; not yet published`. This is a preserved
release-metadata inconsistency in the released bytes and does not affect
runtime, scientific behavior, outputs, or test conclusions. Formal v0.7.0
release status is established by the immutable annotated `v0.7.0` tag, the
GitHub Release, `VERSION`, and the CHANGELOG and formal release records. The
tagged executable and release assets must not be rewritten. The v0.7.1 formal
executable corrects that wording without changing scientific or analysis logic.

The current source builds on that immutable history without altering the
tagged release tree, published Release asset, or earlier annotated identities.

The [documentation index](docs/README.md) links the current scientific,
machine-interface, installation, deployment, and governance documents.
Historical development process remains in Git and this changelog; selected
current-tree validation evidence is linked below.

## CLI and distribution

A v0.8.1 source-built installation exposes:

```text
SOP-GEO-001 GSEXXXXX
SOP-GEO-001 --help
SOP-GEO-001 --version
SOP-GEO-001 --doctor
```

Exact single-argument `--help` and `--version` commands are handled directly by
the launcher before HOME, engine, or Rscript checks. All other engine commands,
including `--doctor` and GSE analysis, continue through the one fixed approved
R engine under the user's home directory with their arguments, stdout, stderr,
and exit status preserved. The release bundle installs entirely under `$HOME`,
does not use `sudo`, does not edit shell profiles, and does not bundle R.

Analysis runs emit coarse, unnumbered `[STAGE]` boundaries on stderr before
long operations and flush them immediately. Final `SUCCESS`,
`STOPPED_FOR_REVIEW`, and failure outcomes and their exit statuses are
unchanged; the stages do not claim a percentage or estimated completion time.

Mandatory package availability, installation and final loadability are handled
in clean child processes using the same R executable, HOME and user-library
precedence as the analysis. The production process loads analysis namespaces
only after fresh-process validation, so a dependency upgraded during bootstrap
cannot leave a stale pre-install namespace active for acquisition.
Namespace availability alone is not treated as package-set compatibility: the
candidate applies explicit version rules to the dplyr/vctrs/tibble runtime set
and runs a small, offline dplyr mutate operation in a fresh process. A required
repair is installed only into the product-controlled user library; system
libraries are not modified. Failed validation remains an environment failure,
and its original condition class, call and message are retained for diagnosis.

Installation, uninstallation, bundle verification, maintainer build usage, and
platform limits are in the [local CLI guide](docs/local_cli_guide.md). Fixed
lifecycle and safety rules are in the
[installation contract](docs/installation_contract_v1.md).

An exported source snapshot can run the 144-case current-source acceptance but
is not a frozen six-file release asset. The 103-case platform lifecycle gate
also requires one separately built, SHA-bound candidate archive. The future
native Apple Silicon arm64 R target is 144 + 103 = 247 applicable cases; that
Mac validation is currently `NOT_RUN`, not `247/247`. Historical identity
verification additionally requires the authoritative repository and its Git
tag objects.

The `supported_platform` field in `RELEASE_MANIFEST.json` describes where the
bundle may be installed and used. It does not claim that the deterministic
GNU-tar release builder is supported on every product platform.

## Scientific boundary

The v0.8.1 source CLI and distribution retain the scientific contracts
approved through formal v0.8.0 and v0.6.6.
Normative capability and stopping rules are in
[scientific contracts](docs/scientific_contracts.md); exact annotation schemas,
stable keys, provenance, conflicts, and collapse behavior are in
[annotation contract v1](docs/annotation_contract_v1.md).

For multi-platform studies, platform-specific assay evidence must identify one
unique supported expression platform. Explicitly unsupported assays may be
excluded with an audit record; unresolved samples or conflicting platform
evidence stop safely.

Bulk RNA-seq priority remains NCBI uniformly computed counts, then one uniquely
validated author supplementary matrix, then a usable RNA-seq Series Matrix.
Coverage uses the eligible-expression GSM roster. An author matrix must form a
complete, unique, exact metadata bijection; fuzzy, substring, mixed-field, and
positional matching are prohibited.

`rnaseq_estimated_counts` is limited to explicitly documented fractional count
estimates from the selected supported quantification process. This does not
relax the non-negative integer requirement for `rnaseq_raw_counts`.

Raw-read alignment/quantification, per-GSM processed-table aggregation,
PSI/splicing-event matrices, and universal GEO-layout support remain out of
scope. Unresolved source, sample, platform, scale, or mapping identity remains
a scientific stop. The positive RNA-seq Series Matrix route has no qualifying
real-data acceptance case.

## Annotation reference and gene identity

Human and mouse resolution uses immutable Ensembl release 110 snapshots with
HGNC and MGI as official-symbol authorities. Production does not perform live
biomaRt mapping fallback.

Gene-level machine identity follows `stable_gene_key_v1`: a unique
non-conflicting Ensembl gene ID has priority, with approved unique Entrez
fallback. Symbols are display fields, never machine keys. Ambiguous,
conflicting, and unmapped features remain traceable at source level but do not
enter gene-level matrices. Source values, feature order, and sample columns are
preserved.

Complete snapshots are external deployment artifacts. A valid installed
reference is reused. A missing, incomplete, or canonical-only integrity-failed
root may be replaced through the fixed bundle, complete human/mouse validation,
and controlled publication path. Unknown extra content or a state that cannot
be proven safe stops without overwrite. See
[annotation reference deployment v1](docs/annotation_reference_deployment_v1.md).

## Network acquisition

Each required idempotent public GEO/NCBI HTTPS request is attempted once. A
recognized transient failure receives at most one retry after one three-second
wait. HTTP 404/410 resource absence and parsing or scientific failures are not
retried. Complete run-local files are reused; an exhausted transient request is
an external-access failure, not resource absence.

## Validation scope

Approved representative evidence includes:

- GSE164073: NCBI uniformly computed RNA-seq raw counts;
- GSE186775: validated author-supplementary fallback;
- GSE325374: Microarray Series Matrix;
- GSE15709: unique supported expression platform in a mixed-assay Series;
- GSE111900: eligible five-sample RNA-seq roster within a thirteen-sample
  mixed-assay Series; and
- GSE25099: controlled fixed-reference installation and use.

Five final regressions reproduced approved scientific and canonical outputs.
GSE25099 was a separate reference-install acceptance. Nine failure-enriched
studies produced five supported successes and four correct scientific safe
stops, with no false success. Separate challenge evidence covers strict
title-prefix supplementary mapping with fractional estimated counts and a
second standardized-count case.

These results do not establish universal GEO support, automatic acceptance of
all RSEM/Salmon outputs, or support for every RNA-seq Series Matrix. Complete
run outputs remain outside the repository.

Current-tree validation evidence is intentionally selective:

- [Ensembl 110 annotation artifact checksums](validation/ensembl110_annotation_snapshot_artifacts.sha256);
- [v0.6.0 annotation validation summary](validation/v0.6.0_annotation_validation_summary.md); and
- [v0.6.4 Stage 5 real-GEO acceptance evidence](validation/v0.6.4_stage5_real_geo_acceptance.md).

The complete development sequence and removed validation records remain
recoverable from Git history and older tags. Status statements in the retained
files describe their original recording time. For example, `v0.6.4 remains
unreleased` in the Stage 5 evidence was true at that checkpoint; it is not the
current release status. These retained evidence files remain unchanged.

## Repository boundaries

Source, governance, schemas, validation summaries, and sanitized non-network
fixtures may be version controlled. Real GEO downloads, expression matrices,
run directories, credentials, and research outputs must not be committed.

## Historical versions and recovery

### Authoritative sources

The repository root retains only the current authoritative main
script. Historical formal scripts are preserved by immutable annotated tags
and Git object history, not by superseded executable copies in the current
tree. The
[historical release identity manifest](tests/fixtures/historical_release_identity.tsv)
indexes each approved historical identity's tag, commit, script path, line
count, and SHA-256; the
[historical identity test](tests/run_historical_release_identity_tests.R)
verifies those objects directly. See the [GitHub Tags page](https://github.com/wzhoulab/SOP-GEO-001/tags)
for immutable snapshots and the [CHANGELOG](CHANGELOG.md) for detailed,
human-readable history.

Removing current-tree copies does not remove historical commits, tags, or
script content. Superseded executables should not be restored as current
execution or development baselines.

### Brief version history

| Version/stage | Brief role |
| --- | --- |
| Early prototype | `geo_expression_downloader.R` was an educational prototype and was never a formal production workflow. |
| v0.4.15 | Frozen Internal Development Baseline; not a Stable Production Release. |
| v0.5.0 | Established the source-safe, single-GSE, non-network CLI entry and a formal tagged release identity. |
| v0.5.1 | Added the authoritative sample roster, coverage gates, and strict complete-bijection validation for author matrices. |
| v0.6.0 | Introduced fixed Ensembl 110 annotation, stable gene keys, conflict handling, and collapse contracts. |
| v0.6.1 | Added concise Suggested Methods drafts derived from actual run provenance. |
| v0.6.2 | Reorganized researcher-facing result READMEs, Review Notes, limitations, and retained-failure guidance. |
| v0.6.3 | Established machine-record schema v1, normalized provenance, and network-acquisition records. |
| v0.6.4 | Completed production-code simplification, test convergence, and acceptance of three core real-GEO routes. |
| v0.6.5 | Added a read-only Doctor/viewer for the most recent retained failure. |
| v0.6.6 | Completed annotation-bundle deployment, platform/roster/mapping extensions, and the approved scientific capability boundary. |
| v0.7.0 | Released the thin CLI launcher, user-space installation, and formal six-file WSL/Linux distribution. |
| v0.7.1 | Added launcher-owned exact `--help` and `--version` fast paths without changing R analysis behavior. |
| v0.8.0 | Released portable Linux/macOS installation lifecycle safety, clean-process dependency validation, and the approved GSE325374 production evidence. |
| v0.8.1 source | Corrects current metadata/governance identity without changing scientific or runtime decisions. |

### Recovering a formal historical version

Fetch tags, then use the `script_path` recorded for the desired tag in the
historical release identity manifest. For example:

```bash
git fetch --tags origin

git show v0.6.6:SOP_GEO_001_v0.6.6.R \
  > /tmp/SOP_GEO_001_v0.6.6.R
```

For read-only inspection:

```bash
git show v0.6.6:SOP_GEO_001_v0.6.6.R | less
```

Recovered files should normally be written to `/tmp` or another location
outside the repository. Do not place an old script back in the current
repository root.

### Recovering the early prototype

`geo_expression_downloader.R` has no independent tag. It is preserved as an
early prototype in the complete `v0.4.15` repository snapshot at
`legacy/geo_expression_downloader.R`; it is not the formal v0.4.15 main script.
Recover its LF-normalized tag copy with:

```bash
git show v0.4.15:legacy/geo_expression_downloader.R \
  > /tmp/geo_expression_downloader.R
```

It can also be viewed on
[GitHub](https://github.com/wzhoulab/SOP-GEO-001/blob/v0.4.15/legacy/geo_expression_downloader.R).

## Development authority

Development follows `AGENTS.md`, the current docs, and the
[change and validation policy](docs/change_validation_policy.md). Commit, tag,
push, network download, package upgrade, scientific change, and release
operations require their applicable explicit authorization.
