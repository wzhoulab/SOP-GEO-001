# SOP-GEO-001

SOP-GEO-001 is private laboratory research software for acquiring and
harmonizing processed bulk gene-expression data from NCBI GEO.

## Current status

The formal product version remains SOP-GEO-001 v0.8.1 with status
`RELEASE_PUBLISHED_AND_VERIFIED`. This branch is an unreleased Stage 1
capability modification of that exact source; it is not a new version, RC or
Release. `SOP_GEO_001_v0.8.1.R` remains the only production engine.

- `VERSION` records `0.8.1`.
- The Stage 1 engine identity is recorded by the Stage Report and bound into
  each run by its exact script SHA-256.
- WSL Stage 1 current-source acceptance contains 177 logical cases: 11 source-local
  metadata, 25 scientific/reporting, 48 engineering, 19 machine-record, 37
  launcher, 4 installation source-boundary contracts, and 33 Stage 1
  synthetic/negative contracts.
- Frozen-candidate platform acceptance contains 103 installation and bundle
  lifecycle cases and requires an explicit archive path plus its canonical
  expected SHA-256. The runner never builds its own candidate.
- The historical 103 frozen-RC and 3 builder cases remain formal v0.8.1
  evidence. They are not Stage 1 candidate acceptance and do not expand the
  177-case WSL denominator.
- The independent historical identity gate covers all 13 formal releases
  before the current source, through annotated v0.8.0.
- Machine-record schema v1 remains available; Stage 1 adds logical schema
  `sop-geo-001/expression-units/1` for GSE/unit delivery linkage.

The latest established formal release is SOP-GEO-001 v0.8.1. Its exact release
tree is `abc0d9adeb5822b4168900594d09c41ced4fa3cc`; the 129,199-byte
`SOP-GEO-001-v0.8.1.tar.gz` archive has SHA-256
`e8f5da8c5ea6479d3c10e0887af7a022731d23008381e1ce86e9e7ec8fc28ff3`.
Stage 1 does not modify that tree, tag, archive or release record.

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

An exported Stage 1 source snapshot can run the 177-case WSL current-source
acceptance but is not a frozen release asset. The formal v0.8.1 macOS evidence
is historical; affected Stage 1 paths require later RC revalidation. Ordinary
native Linux remains `NOT_RUN`, and WSL or the GNU builder must not be reported
as ordinary Linux. Historical identity verification additionally requires the
authoritative repository and its Git tag objects.

The `supported_platform` field in `RELEASE_MANIFEST.json` describes where the
bundle may be installed and used. It does not claim that the deterministic
GNU-tar release builder is supported on every product platform.

## Scientific boundary

The unreleased Stage 1 source retains PR-01, PR-02 and PR-03 while changing the
delivery model from one selected GSE matrix to one or more complete,
scientifically compatible expression units.
Normative capability and stopping rules are in
[scientific contracts](docs/scientific_contracts.md); exact annotation schemas,
stable keys, provenance, conflicts, and collapse behavior are in
[annotation contract v1](docs/annotation_contract_v1.md).

Series SOFT defines the authoritative GSM roster. Every in-scope GSM is
delivered exactly once across disjoint units; explicitly out-of-scope GSMs
remain in `gsm_manifest.tsv` with reasons. Different organisms and platforms
are separate, and complete author-declared experiment/processing evidence may
separate experiments on the same platform. The implementation never splits
conditions by treatment/control inference.

Bulk RNA-seq priority is applied independently per unit: NCBI GEO uniformly
computed RNA-seq counts, then one uniquely validated author source. RNA-seq
Series Matrix expression is forbidden; Series Matrix metadata and the PR-01
Microarray expression path remain supported. Author candidates are completely
enumerated, with filename score used only as bounded inspection order. Every
derived sample identity is canonical GSM, established directly or by one
global strict metadata-field bijection. When basic normalization is
insufficient, `GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION` may remove one
independently validated terminal scale token from author headers and one
literal boundary-terminated prefix shared by every relevant value of the
single selected metadata field. The resulting mapping must still be one
GSE-wide string-set bijection; fuzzy, substring, internal-string,
sample-specific, mixed-field and positional matching are prohibited.

`rnaseq_estimated_counts` is limited to explicitly documented fractional count
estimates from the selected supported quantification process. This does not
relax the non-negative integer requirement for `rnaseq_raw_counts`.

Raw-read alignment/quantification, per-GSM processed-table aggregation,
PSI/splicing-event matrices, and universal GEO-layout support remain out of
scope. Unresolved source, sample, unit membership, platform, scale, mapping
identity, or GSE completeness is `STOPPED_FOR_REVIEW/3`. Technical failures
remain `FAILED/1`, and CLI misuse remains exit 2.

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
