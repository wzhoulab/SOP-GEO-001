# SOP-GEO-001

SOP-GEO-001 is private laboratory research software for acquiring and
harmonizing processed bulk gene-expression data from NCBI GEO.

## Current status

<!-- REGISTER:ROOT_CURRENT_STATUS:BEGIN -->
Canonical current facts: Register revision `S3R-REV-20260817-09`, proposed snapshot `S3R-20260817-16374bc63aef` (`PENDING_PI_REVIEW`).

- Formal product `ART-FORMAL-V081`: v0.8.1, `RELEASE_PUBLISHED_AND_VERIFIED`.
- Current proposed development artifact `ART-DEV-V100-PRERC`: v1.0.0, `V100_RC_AUDIT_PASS_PENDING_FORMAL_RELEASE`, commit `ef68dad98993ab58ccdba126f48a59656f15f2d2`, tree `656490e4428966b356869b1924cf4f85281d553e`.
- Accepted Stage 3 checkpoint `ART-STAGE3-SEAM-ACCEPTED` remains immutable and is the exact ancestor of this development line.
- Formal product `v0.8.1`, accepted Stage 3 checkpoint, and the exact `v1.0.0` RC-audit candidate are distinct artifacts.
- Six-domain RC audit status is PASS for the exact WSL x86_64 candidate/archive; formal tag/release identity and v1 readiness remain pending.
- The candidate may proceed only to independently authorized Stage 8.7; no main, tag, GitHub Release, formal promotion, or Issue #4 closure authority is implied.
- `SOP_GEO_001_v1.0.0.R` is the only current production entrypoint; Register tooling is outside the runtime closure.
<!-- REGISTER:ROOT_CURRENT_STATUS:END -->

Source-versus-release boundary: this repository carries the current v1.0.0
source identity. A checkout or source-built candidate is not, by itself, a
formal published release; user installation must use the exact formal artifact
and its release record. The formal v0.8.1 identity documented below remains
historical and unchanged.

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

<!-- REGISTER:ROOT_PLATFORM:BEGIN -->
Formal v0.8.1 WSL x86_64 user use is `QUALIFIED`; formal native macOS arm64 user use is `QUALIFIED` only under its exact historical artifact lineage.

Current/formal v1.0.0 support is limited to WSL x86_64: exact archive artifact `ART-DEV-V100-WSL-ARCHIVE` has WSL user-install qualification `QUALIFIED_WITH_SCOPE` for Ubuntu 24.04.1 WSL2 x86_64. Ordinary native Linux and macOS arm64 are `POST_V1_DEFERRED` qualification work, not failures or incompatibilities. No platform status is inherited from historical macOS, WSL, or static Darwin tests; accepted Stage 3 evidence remains bound only to `ART-STAGE3-SEAM-ACCEPTED`.
<!-- REGISTER:ROOT_PLATFORM:END -->

Current/formal v1.0.0 support is limited to WSL x86_64, directly qualified on Ubuntu 24.04.1 WSL2 x86_64. Ordinary native Linux and macOS arm64 are post-v1.0.0 qualification work: `POST_V1_DEFERRED` means not currently qualified, not failed or incompatible. The formal v0.8.1 macOS arm64 qualification remains bound only to `ART-FORMAL-V081`; no v1.0.0 platform qualification is inherited from historical macOS, WSL, or static Darwin tests.

## Scientific boundary

<!-- REGISTER:ROOT_SCIENCE:BEGIN -->
The canonical denominator is 29/29 unique capability cells plus 7/7 excluded axes (`AUTH-STAGE1-SCIENCE`). Current dispositions are SUPPORTED=14, SUPPORTED_CONDITIONAL=12, SUPPORTED_FOR_FORMAL_ARTIFACT_ONLY=1, UNSUPPORTED=2.

The Register records applicability and support only; Stage 1 owns scientific definitions and the Owner A→B→C→D DAG owns runtime decisions. `GAP-001` retains `MIXED_RESPONSIBILITY` / `OWNER_AUTHORITY_CONTRADICTION` history and is now `RESOLVED` with `RESOLVED_FOR_STAGE3_OVERALL`. Stage 3 implementation completion does not imply v1 readiness; remaining v1 blockers are GAP-012.
<!-- REGISTER:ROOT_SCIENCE:END -->

Normative scientific definitions remain in [scientific contracts](docs/scientific_contracts.md);
exact annotation schemas, stable keys, provenance, conflicts, and collapse
behavior remain in [annotation contract v1](docs/annotation_contract_v1.md).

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

<!-- REGISTER:ROOT_EVIDENCE:BEGIN -->
Accepted WSL evidence remains bound to exact Stage 3 artifact `ART-STAGE3-SEAM-ACCEPTED`: `EVD-S3-SEAM-TARGETED`, `EVD-S3-OWNER-CLOSURE`, and `EVD-S3-REAL-EXACT`. It is not silently rebound to the v1.0.0 candidate.

`EVD-DEV-V100-CURRENT-SOURCE` records direct current-source checks for `ART-DEV-V100-PRERC` as `PENDING_REVIEW`. Exact archive evidence `EVD-DEV-V100-BUILDER`, `EVD-DEV-V100-CONSUMPTION`, and `EVD-DEV-V100-WSL-USE` is bound to `ART-DEV-V100-WSL-ARCHIVE`; `EVD-DEV-V100-RC-AUDIT` records the six-domain PASS for the exact source/archive and formal-identity-pending boundary. Stage 2 evidence remains historical foundation, and `GAP-009` is an accepted nonblocking limitation while `GAP-012` remains the sole v1 blocker.
<!-- REGISTER:ROOT_EVIDENCE:END -->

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
