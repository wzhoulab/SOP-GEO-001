# Changelog

All notable repository-governance and pipeline changes will be documented here.

## 1.6.0

- Repaired the maintainer `--maintain` record-copy path and the maintenance
  manifest self-digest defect, and restored the installed maintenance entry
  (Stage A).
- Replaced the Ensembl r110 annotation reference with the frozen GENCODE gene
  tables: human v36 (GRCh38.p13) and mouse M25 (GRCm38.p6). Both tables and
  their provenance are carried in the product bundle and read from the installed
  runtime; production no longer downloads a reference or falls back to another
  release. The explicit `SOP_GEO_ANNOTATION_REFERENCE_ROOT` override selects only
  an alternative location for the same frozen set.
- Changed the common gene-level matrix layout to
  `source_gene_id`, `official_gene_symbol`, `entrez_gene_id`, `ensembl_gene_id`,
  `gene_type`, then sample columns. Feature-level matrices now use
  `source_feature_id`. Contributing source IDs for a derived gene row are
  retained semicolon-separated in source order; the full relationship remains in
  the mapping artifact.
- Preserved source qualification, sample identity, expression scale, values and
  aggregation methods. The r110 files, published archive and released v1.5.0
  consumers are preserved unchanged.
- Adopted BENEDICT's lifecycle component as the single install/upgrade/uninstall
  implementation (`lifecycle/lifecycle.py`), with installed archive upgrade from
  Home, strict version/identity refusal, bounded failure restoration, a
  explicit one-time `--upgrade` adoption of the supported v1.5.0 installation
  (install refuses to replace an older installation), and confirmation-based
  uninstall. The superseded shell installer/uninstaller were retired (Stage C).
- Added `config/product_dependencies.tsv` (Bash 3.2, Python 3.11, Rscript) and
  aligned the dependency preflight and `config/dependency_manifest.tsv` with the
  adopted lifecycle; retired installer/uninstaller-only shell declarations.
- Migrated the accepted Register records, generated views and snapshot binding
  into `validation/` and retired the Register generator/validator/schema
  machinery. Historical run script identities are now evaluated against the
  accepted `validation/historical_runtime_identity.tsv` evidence instead of
  requiring the old engine under the renamed runtime.
- Registered the available v1.5.0-era outcome inventory (17 published successes
  and 15 retained review/failure attempts) with cause groups and scoped
  follow-ups, and retired the `v1-current-source-required` workflow.
- Derived v1.5.0 adoption membership from the authentic release declaration and
  its old-installer mapping, confined every declared target to the fixed
  documented legacy layout, rejected missing, extra or inconsistent claimed
  members, and refuse before publication when product locations contain
  unclaimed user content instead of adopting or deleting it.
- Removed maintenance coverage attribution entirely: a maintenance project
  resolves an evidence identity only from its own project-local evidence
  binding. Accepted coverage records remain historical records of their own
  runs and are never transplanted to another project by accession, version or
  summary-fact equality.
- Aligned researcher-facing interaction and reporting (Stage D): the routine
  run asks one `Proceed [P] / Quit [Q]` confirmation before formal execution;
  `--help`, `--version` and `--doctor` operate only from the Home root; stage
  and progress lines report actual work units and counts; the run README uses
  the adopted seven-section researcher-first order with its Methods draft
  limited to processing actually performed; and cancellation is reported as
  cancellation rather than a scientific failure.
- Diagnosed challenge-HTML acquisition responses at the acquisition boundary
  (Stage D): a bot-challenge page received with HTTP 200 is reported as an
  external access condition instead of a parser, source or scale error, and a
  retained challenge file is not silently reused as source data.
- Aligned the Series SOFT assay classifier with the frozen single-cell scope
  (Stage D review): a sample whose direct assay metadata or direct assay text
  establish a single-cell assay is now an explicitly out-of-scope sample rather
  than an unresolved one, and a series with no eligible bulk-expression samples
  stops with an explicit out-of-scope explanation. Mixed bulk and single-cell
  series retain only their eligible bulk samples; conflicting single-cell and
  structured bulk evidence stays unresolved. No new source route, per-GSM
  aggregation or eligibility expansion is introduced.
- Implemented the two owner-approved expression-scale extensions (Stage E,
  Issue #44): `nanostring_normalized_counts` for submitter-normalized
  NanoString/nCounter gene-count abundance and
  `microarray_percentile_scaled_linear_intensity` for percentile/channel-scaled
  linear microarray signal intensity. Both use the existing scale authority
  and controlled projection, with explicit evidence requirements, distinct
  labels, Methods/limitations wording and focused positive/rejection tests;
  they remain distinct from raw RNA-seq counts, microarray fluorescence
  intensity and quantile normalization.
- Qualified the release on WSL x86_64 and native macOS arm64 through the
  installed command (Stage E): real-GEO runs, lifecycle and maintenance
  evidence on both platforms, and exact cross-platform scientific equality for
  GSE186775, GSE62362 and GSE202379. GSE126848 remains a truthful
  external-access limitation at the NCBI annotation challenge; GSE111585
  remains a truthful safe stop for generic `Normalized signal intensity`.
- Corrected the Run README sample-identity wording (Stage E review): each
  expression column is described as linked to one canonical GSM through the
  retained sample mapping, readable headers may use GEO sample titles, and
  sample titles are not interpreted as biological groups.
- Prepared and published the v1.6.0 release (Stage F): corrected the engine
  header version, made the installed maintenance projection carry the intended
  release identities (`ART-FORMAL-V160`, `PLAT-FORMAL-V160-WSL` /
  `PLAT-FORMAL-V160-MAC`, `USER_INSTALL_USE`) for the current release source,
  and projected the qualified support scope `WSL x86_64 + native macOS arm64`
  in the release manifest. v1.6.0 is published as Current Formal through the
  annotated `v1.6.0` tag and its GitHub Release assets
  (`validation/v1.6.0_formal_release_identity.md`); a Candidate or source
  checkout does not establish Formal identity by itself.

## 1.5.0

- Corrected single-platform expression publication to use accession-prefixed
  matrix basenames without changing matrix content or scientific contracts.
- Closed GNU tar and `sha256sum` dependency capability checks for the installed
  maintainer evidence archive and connected current Required CI to the existing impact
  selector.
- Completed BSD/POSIX installer and deterministic-builder portability work and
  recorded native macOS arm64 maintenance evidence.
- Formal support is WSL x86_64 and native macOS arm64. The scientific runtime
  and frozen scientific contracts are unchanged.

## 1.4.0 - Formal release

- Added the maintainer-only Home `--maintain` window, transferable maintenance
  evidence, validated real-GEO coverage and the associated documentation and
  validation contracts.

## 1.3.0 - Formal release

- Unified the product README and bundle lifecycle, published the final
  expression/annotation layout, removed `04_scripts`, and retained the frozen
  scientific, machine-record and terminal contracts.

## 1.2.0 and 1.1.0 - Formal historical releases

- Retained as immutable formal authorities. Their tags, archives, identity
  gates, scientific evidence and Register records are not rewritten by current
  development.

## 1.0.0 - Current source identity

- Established the current v1.0.0 source identity and its pre-RC Register
  candidate binding without changing scientific or runtime behavior.
- Limited current/formal v1.0.0 platform support to directly qualified WSL
  x86_64 on Ubuntu 24.04.1 WSL2 x86_64. Ordinary native Linux and macOS arm64
  qualification is post-v1.0.0 work; deferred scope is not a failure or
  incompatibility. Historical macOS arm64 qualification remains specific to
  the formal v0.8.1 artifact and is not inherited by v1.0.0.
- Formal release status remains established only by the separately authorized
  annotated tag, GitHub Release, release assets, and formal Register promotion.

## 0.8.1 - Metadata and governance correction

- Corrected post-v0.8.0 current-product metadata and synchronized `VERSION`,
  the sole root engine, launcher, installer, uninstaller, release-bundle
  builder, manifests, current tests, and release-facing documentation to the
  v0.8.1 source identity.
- Added a local formal-release metadata consistency gate. It verifies internal
  source, packaging, documentation, test, and historical-manifest consistency;
  it does not claim or verify an annotated tag, GitHub Release, or published
  Release asset.
- Extended immutable historical release identity coverage from `12/12` through
  v0.7.1 to `13/13` through formal v0.8.0. The current-source contract covers
  every formal release before v0.8.1 and does not pre-register a v0.8.1 tag.
- Renamed the current engine to `SOP_GEO_001_v0.8.1.R` and changed only its
  version/header/current-filename metadata. Scientific decision logic,
  acquisition, mapping, collapse, classification, bootstrap behavior, route
  eligibility, terminal states, and output semantics are unchanged.
- Formal v0.8.1 identity is not inferred from these source edits. It can be
  established only by the separately authorized formal merge, annotated tag,
  GitHub Release, and Release-asset readback.

## 0.8.0 - Internal Stable Production Release

- Released from normal merge commit
  `a0dcbc2c9f054a1b5df8bb8eb973857d0fe45fe0` with release tree
  `7b8e0606a3bc011d0531bd38ca6d53a6129b74da` under immutable annotated tag
  object `ad858ee11b9d91238fe8495b709a91b46e732e6d` (`v0.8.0`) and published the
  formal [GitHub Release](https://github.com/wzhoulab/SOP-GEO-001/releases/tag/v0.8.0).
- Established `SOP_GEO_001_v0.8.0.R` as the formal executable: 14,775 lines,
  SHA-256
  `169404417954eaff2c4cb247d6e9da9e15ed2650c07129bba9f39957fa13de07`.
- Published the 129,199-byte formal archive with SHA-256
  `5c8768793d0949a45916e3c9e4eea5b7348a5d35461be70163112eb9b0395a88`.
- The frozen release passed the WSL current offline gate `238/238`, the
  pre-registration historical gate `12/12`, macOS Apple Silicon host and
  x86_64 R cold-start validation, and one approved GSE325374 production run.

- Added Bash 3.2-compatible `sha256sum`/`shasum -a 256` selection and explicit
  command preflight to the fixed v0.8.0-layout installer and uninstaller.
- Added safe absolute, non-symlink HOME checks; fixed managed-path validation;
  installed-parent-component checks; launcher rejection of an installed
  uninstaller symlink; and a complete state recheck before every deletion.
- Defined narrow already-uninstalled behavior, deterministic partial-removal
  diagnostics, retained-directory notices, and failure for an empty directory
  that cannot be removed. Recursive deletion, unknown-file deletion, update,
  migration and manifest signing remain excluded.
- Added synthetic checksum, abnormal-path, symlink, repeated-uninstall,
  four-file inventory, data-retention, state-matrix, deletion-fault and
  directory-cleanup contracts for Linux and a not-for-release macOS pilot.
- Promoted the current product identity to `0.8.0`, renamed the sole root
  candidate engine to `SOP_GEO_001_v0.8.0.R`, and aligned the launcher,
  installation paths, manifests, checksums, bundle metadata, tests, and current
  documentation.
- Added portable engine artifact hashing with `sha256sum` preferred and
  `shasum -a 256` used when it is unavailable. Registered the failed-run
  retention handler before current-script capture and made extremely early
  failures preserve their original `FAILED` diagnostic before canonical record
  finalization. Scientific execution logic and output schemas are unchanged.
- Kept unnumbered stage boundaries outside the run-log message sink, flushed
  them immediately to process stderr, and added a dependency-initialization
  boundary before package availability work. Redirected direct and launcher
  tests now prove that a stage is readable while a controlled delayed process
  is still running and before final `SUCCESS`; outcome and machine-record
  contracts are unchanged.
- Declared every directly used non-base namespace, including mandatory CRAN
  `httr2`, `rvest`, and `xml2` and Bioconductor `S4Vectors`, so dependency
  preflight, bootstrap, version capture, and provenance cover the acquisition
  implementation. Package and namespace-load failures now retain the existing
  technical `FAILED / ENVIRONMENT_SETUP / ENVIRONMENT_FAILURE` contract across
  acquisition catch boundaries instead of becoming scientific review stops.
- Moved dependency probing, installation and final namespace validation to
  structured child processes using the same R, HOME and library precedence.
  The production process no longer loads pre-install namespaces, so installing
  a package such as `rvest` together with a newer dependency such as `xml2`
  cannot leave acquisition bound to the older in-memory namespace. Original
  namespace condition classes, messages, package paths and versions remain
  available to technical failure diagnostics.
- Added an explicit CRAN runtime compatibility contract for `dplyr`, `vctrs`
  and `tibble`, with package source, verified minimum version, selected library
  path and reason recorded before acquisition. Bootstrap now creates a bounded
  repair plan and writes only to `R_LIBS_USER`, then requires both clean-process
  namespace/version validation and an offline dplyr mutate smoke test. This
  rejects the loadable but incompatible dplyr 1.0.8/vctrs 0.7.3 combination
  observed in the RC-4 macOS pilot without changing system libraries or
  updating unrelated packages.
- Made dependency-condition classification total for NULL, symbols, ordinary
  and namespaced calls, other language objects, lists and malformed calls.
  Classifier faults now fall back to the existing generic technical failure
  vocabulary without replacing the original condition; retained diagnostics
  preserve its class, call and message.
- The formal v0.7.1 tag, Release, engine SHA-256, historical identity gate and
  published assets remain unchanged.
- Passed all five current offline suites, `238/238`: 92 engine, 37 launcher,
  and 109 installation/packaging contracts. The independent historical
  identity gate remains `12/12` through v0.7.1.

## 0.7.1 - 2026-08-02

- Released from normal merge commit
  `8641b1053017fc097c088f14fc0fc494d0b33675` under immutable annotated tag
  `v0.7.1` and published the formal
  [GitHub Release](https://github.com/wzhoulab/SOP-GEO-001/releases/tag/v0.7.1).
- Fixed the approximately 35-second startup cost for installed `--help` and
  `--version`. The root cause was the thin launcher forwarding these static
  commands to the complete R engine before it could reach its CLI parser.
- Added launcher fast paths for only the exact single arguments `--help` and
  `--version`. Help remains byte-for-byte derived from the approved engine
  `CLI_USAGE`, and version output is exactly `SOP-GEO-001 0.7.1`.
- Made `VERSION` the single version source used to render the launcher during
  release construction. The committed launcher is verified against that
  deterministic rendering before an asset can be built.
- Kept `--doctor`, valid GSE commands, nonexact static-option inputs and all
  other runtime paths delegated to `Rscript --vanilla` and the fixed engine.
- Established `SOP_GEO_001_v0.7.1.R` with only release-identity metadata
  changes from v0.7.0 and corrected the inherited pre-publication header
  wording to `Formal release`.
- Passed all five current offline suites, `150/150`: 80 engine, 36 launcher,
  and 34 installation/packaging contracts. The pre-publication historical
  identity gate passed `11/11`; after immutable tag registration the complete
  gate passes `12/12`.
- No scientific decision, runtime analysis, GEO acquisition, sample mapping,
  annotation, collapse, QC, output schema, output behavior, failure retention,
  Doctor behavior, or GSE execution path changed.
- The annotated v0.7.0 tag, GitHub Release, assets, historical file bytes and
  identity records remain immutable and unchanged.

## 0.7.0 - 2026-08-02

- Released from merge/tag commit
  `125312d091acaa5503a33f1c0f697bdbbfc13631` under the immutable annotated
  `v0.7.0` tag and published the formal
  [GitHub Release](https://github.com/wzhoulab/SOP-GEO-001/releases/tag/v0.7.0).
- Established `SOP_GEO_001_v0.7.0.R` as the formal executable: 13,553 lines,
  SHA-256
  `de2ab105b78fae9173b37236af449feda24ae0be533ace909d9fbec338541695`.
- Published the formal six-file WSL/Linux distribution with the fixed launcher,
  engine, installer, uninstaller, `SHA256SUMS`, and release manifest.
- Retained the complete v0.6.6 scientific logic and machine-record schema while
  adding the formal local CLI and distribution identity.
- Passed all five current offline suites, `142/142`, before release.
- The `0.7.0-dev` entries below are retained as pre-release development
  history; they do not describe the current release status.

Post-v0.7.0 repository housekeeping on `main`:

- made `SOP_GEO_001_v0.7.0.R` the only root main script and moved superseded
  scripts into `legacy/` without changing their bytes or tagged histories;
- centralized shell LF policy, converged current test documentation, and
  extended historical release identity verification to `11/11` through
  v0.7.0; and
- added a current docs index, converged active contract and deployment
  guidance, renamed the local CLI guide, and removed completed plan and empty
  placeholder documents without changing scientific or runtime behavior; and
- removed a redundant standalone current-background document after retaining
  its still-unique user, developer, PI, and AI responsibility and approval
  boundaries in the change-validation policy, with no scientific or runtime
  behavior change; and
- pruned superseded development records from `validation/` while retaining the
  current annotation checksum, annotation acceptance summary, and Stage 5
  real-GEO acceptance evidence. Removed records remain recoverable from Git
  history and old tags; scientific rules, runtime behavior, schemas, tests, and
  formal release identity are unchanged; and
- removed superseded executable and early-prototype copies from the current
  `legacy/` directory and added a concise README version history and recovery
  guide. Historical scripts remain preserved by annotated tags, the identity
  manifest, and Git history; `geo_expression_downloader.R` remains recoverable
  from its `v0.4.15` tag path. Scientific logic, runtime behavior, schemas,
  tests, formal release identities, tags, and assets are unchanged; and
- documented the frozen v0.7.0 executable header's retained pre-publication
  status wording and clarified the authoritative formal-release records.
  README and the docs index now link the three selectively retained validation
  artifacts. The formal script, runtime, science, schemas, tests, release
  identities, tags, and assets remain unchanged.

## 0.7.0-dev - Stage 2C installed runtime guidance

- Made `SOP-GEO-001 --help` the lasting installed runtime reference for SOP
  scope, the one-GSE command, run outcomes and successful-result review.
- Kept successful-result location and reading order under the `SUCCESS`
  outcome; `STOPPED_FOR_REVIEW` and ordinary `FAILED` retain distinct next
  actions.
- Removed `QUICK_START.md` and reduced the deterministic release bundle from
  seven files to six. Removed its checksum entry and release-manifest field
  without changing manifest schema v1 before release.
- Updated the 36-case engineering suite in place to protect the complete help
  contract and the 30-case installation/distribution suite in place to protect
  the six-file bundle contract.
- Changed only `CLI_USAGE` in the R engine. The Stage 2C development identity is
  13,553 lines with SHA-256
  `bc1f33b25f45e70377e04dac5a9a216fc21a8f99bd8843667c4ac48030ae9abc`.
  Scientific behavior, dependency handling, Doctor behavior, output schemas,
  launcher bytes and exit codes remain unchanged.
- No network access, package installation, real-GEO run, user-HOME install,
  commit, tag, push or release publication was performed.
- Removed Git-based root discovery from all current test entry points so an
  exported implementation-candidate ZIP can run the full `142/142` current
  acceptance suite. The historical wrapper now fails once with an explicit
  authoritative-tagged-repository requirement outside that repository; its
  `9/9` identity gate remains unchanged and separate.
- Accepted `python3 -m zipfile -t` as the ZIP-integrity fallback when `unzip`
  is unavailable. This acceptance-infrastructure repair does not change the R
  engine, launcher, installer, uninstaller or release-bundle payload.
- Completed snapshot portability inside the engineering suite by replacing its
  remaining Git-index hygiene scan with a `.git`-excluding source-tree scan.
  The release-manifest test now compares the complete approved manifest bytes,
  so missing, changed or extra fields fail without naming a cancelled field.

## 0.7.0-dev - Stage 2B user-space distribution

- Added a self-contained WSL/Linux development release bundle with
  `install.sh`, `uninstall.sh`, the approved launcher and engine, internal
  checksums, a release manifest and a concise quick-start guide.
- Added a deterministic offline bundle builder that pins the 13,508-line
  v0.7.0-dev engine at SHA-256
  `2e5c7eaa852acac9f2af3631ea5b416c840932981a73685e6f2f7b743825dbc1`
  and emits a `.tar.gz` asset plus its external SHA-256 file.
- Added a user-home installer that verifies the complete bundle, requires an
  existing `Rscript`, refuses changed or unsafe destination files, publishes
  the launcher last and performs an installed `--version` self-check.
- Added deterministic `INSTALL_MANIFEST.json` identity records and safe repeat
  installation. Automatic update, version scanning, shell-profile edits,
  `sudo`, R installation and package installation remain excluded.
- Implemented the launcher-owned `SOP-GEO-001 --uninstall` route and an
  emergency bundle-copy fallback. The uninstaller verifies all remaining
  program files before confirmation and deletion, uses only fixed paths and
  never recursively deletes a directory.
- Added 30 offline installation/distribution contracts covering reproducible
  bundle construction, integrity, paths with spaces, PATH guidance, conflicts,
  symlinks, repeat installation, damaged partial installations and strict
  preservation of `~/Lab_Project`, R files and sibling SOPs.
- Kept the R engine, scientific/reporting behavior, machine schemas and Stage
  2A launcher bytes unchanged. No GitHub release was created and no real GEO
  task was run.

## 0.7.0-dev - Stage 2A local CLI launcher

- Added a thin WSL/Linux Bash launcher at `bin/SOP-GEO-001` that enters the
  user's home directory and executes only the fixed approved v0.7.0-dev engine
  through `Rscript --vanilla`.
- Preserved all engine-owned argument parsing, help/version/Doctor behavior,
  stage and terminal messages, stdout/stderr streams, signals and exit status.
- Reserved the exact single management argument `--uninstall` for the Stage 2B
  installed uninstaller; all nonexact inputs remain engine-owned.
- Added 32 offline launcher contracts covering fixed-engine identity,
  arbitrary-directory invocation, transparent subprocess behavior, bootstrap
  errors, PATH use, spaces, higher-version interference and synthetic
  direct-versus-launcher parity.
- Added a manual development-pilot guide. No installer, uninstaller, manifest,
  release bundle, automatic update or shell-profile modification is included
  in Stage 2A.
- Kept `SOP_GEO_001_v0.7.0-dev.R`, `VERSION`, scientific/reporting behavior and
  machine-record schemas byte-identical to the Stage 1D checkpoint.

## 0.6.6 - 2026-07-31

- Released from merge commit
  `c717e1a7e939a01ff8a8ea200f2e7c30660d99aa` under the immutable annotated
  `v0.6.6` tag.
- Added controlled installation of the approved Ensembl release 110 human and
  mouse annotation bundle, including bundle SHA-256 verification, safe archive
  validation, complete snapshot validation and atomic publication.
- Added platform-specific assay screening so one uniquely eligible expression
  platform can be selected while explicitly unsupported assays are excluded;
  unresolved or conflicting platforms remain scientific safe stops.
- Propagated structured platform-specific technology evidence into final
  Microarray/RNA-seq classification without coupling technology to expression
  scale.
- Added full, eligible-expression, excluded-assay and unresolved sample rosters
  so NCBI RNA-seq coverage is evaluated against the supported expression cohort.
- Added strict supplementary-matrix mapping through a complete, unique and exact
  title-prefix projection; fuzzy, substring and positional matching remain
  prohibited.
- Added `rnaseq_estimated_counts` for explicitly identified fractional count
  estimates. Fractional values are preserved, and the existing integer contract
  for `rnaseq_raw_counts` is unchanged.
- Corrected the no-validated-RNA-seq-matrix message so it covers unresolved
  processed sources or scales without incorrectly asserting FASTQ/SRA-only data.
- Passed 73/73 current offline contracts and 8/8 pre-promotion historical
  release identities; the release gate passed 9/9 after pinning the immutable
  v0.6.5 identity. Five final real-data regressions reproduced
  approved scientific and canonical outputs exactly, and GSE25099 passed
  controlled annotation auto-install acceptance with identical references.
- The formal `SOP_GEO_001_v0.6.6.R` executable is 13,402 lines with SHA-256
  `4e15eaf98bc74d5dc8754e5bb0037d5698069e443eabc5936cdd0823eb1217f6`.
- Across nine historical failure-enriched challenge studies, five completed
  successfully and four retained the approved scientific safe stop; there were
  no false successes.
- Raw-read alignment/quantification, per-GSM processed-table aggregation and
  PSI/splicing-event sources remain out of scope. Unresolved source, sample or
  scale identity remains a safe stop, and no qualifying real-data case has yet
  validated the positive RNA-seq Series Matrix route.

## 0.6.5 - 2026-07-29

- Added a read-only viewer for the most recent retained failed run.
- The viewer displays the existing failure README, canonical run-manifest
  state, recorded error and retained support-file paths.
- No scientific workflow, failure schema or normal-run behavior changed.
- Released from main merge commit
  `26ec9c23884fdc9f4b72159ad1119f88b32ee51b` under annotated tag `v0.6.5`
  (tag object `dfdfb374cad7dcc152b62fb7409b543a3fa2bc46`, peeled to the same
  commit).
- The formal `SOP_GEO_001_v0.6.5.R` executable is 11,465 lines with SHA-256
  `184daba8a1a46214eb29027fbe29135111682aa1c785fecb3a19c992ef0dc99d`.
- Passed 59/59 post-merge current tests and 8/8 historical release-identity
  checks
  covering annotated releases through v0.6.4.
- No real-GEO run was performed during the v0.6.5 release stage; broader
  real-GEO validation is reserved for v0.6.6.

## 0.6.4 - 2026-07-28

- Promoted formal `SOP_GEO_001_v0.6.4.R` from the approved release-preparation
  baseline commit `186197c9b126d22f37ed944c2ac60346ce9ed0a3`.
- Changed only nine release-identity lines during executable promotion. The
  formal executable is 11,196 lines with SHA-256
  `d745be65358ee9b0df97352f16ac16874de3c526f17bfa59c042e05b4795191d`.
- Passed 54/54 current-release offline contracts and 7/7 historical release
  identities.
- Accepted GSE164073, GSE325374 and GSE186775 at real-GEO Stage 5 with zero
  scientific differences and zero format-only differences. The original
  acceptance commit is `53c462d138e4fb80908980c37e0955af74b1e9bf`.

- Began the PI-approved production-simplification and test-consolidation line
  from annotated tag `v0.6.3`; no Stable Production Release status is claimed.
- Established machine-record schema v1 as the sole canonical run-manifest
  contract for v0.6.3 and later, and aligned the annotation contract's record
  responsibility without adding or changing machine fields.
- Removed production runtime synthetic contract checks and retained their
  high-value scientific cases in an external, base-R Stage 1 test suite.
- Removed the unused rich field/value `manifest`/`annotation_manifest` object
  that was no longer written or consumed after schema v1.
- Removed the derived NCBI RNA-seq object RDS write while retaining downloaded
  raw-count and annotation source files and all accepted scientific outputs.
- Removed the disable-able `STOP_WHEN_UNCERTAIN` setting and made every existing
  technology, assay, source-availability, source-ambiguity and scale stop
  unconditional. The schema-v1 configuration key remains fixed at `TRUE`.
- Reused the source-safe CLI GSE validator inside `main()`, reused the existing
  machine-record SHA-256 helper for annotation snapshots, and removed three
  unreferenced helper/variable definitions.
- Did not change source priority, coverage/fallback, sample mapping, technology
  or scale classification, annotation, stable gene-key selection, collapse,
  README/output schemas, failure/publication lifecycle or network retry
  behavior.
- Simplified Stage 2 terminal record handling so failed staging is retained by
  `on.exit()` without provisional canonical records, and the outer error
  boundary classifies the actual condition and writes the final failed-run
  records once.
- Retained actual error text in the chronological log, `FAILED` marker and
  failed-run README while preserving schema-v1 failure stage/reason/action
  vocabulary.
- Consolidated final configuration/session writes, removed immediate duplicate
  artifact rehashing, runtime TSV rewrite comparison and README reverse parsing,
  without changing canonical file names, columns or scientific decisions.
- Replaced the v0.6.3 three-attempt acquisition framework with one optional
  retry for the specific idempotent resource currently required; parsing and
  scientific validation remain outside the retry boundary.
- Removed live `/suppl/` directory corroboration, merge/conflict states and
  duplicate inventory reports. One Series SOFT header read now provides both
  the authoritative GSM roster and the supplementary-file inventory.
- Clear single-matrix, high-confidence microarray studies no longer request
  Series SOFT or the RNA-seq download page. Other studies retain the approved
  RNA-seq source priority and coverage, mapping, scale and ambiguity gates.
- For RNA-seq, unavailable or unparseable authoritative Series SOFT evidence
  remains blocking; the pipeline does not reinterpret an access failure as an
  empty supplementary inventory or select a lower-priority source.

- Consolidated Series SOFT acquisition and NCBI link inspection into one
  run-local state object each, removing parallel status variables without
  changing acquisition, classification or blocking behavior.
- Replaced the callback RNA-seq route dispatcher with direct priority control,
  retained lazy preparation of lower-priority inputs, and derived the narrow
  incomplete-NCBI fallback fact once.
- Removed a provenance-only writer wrapper, unused dependency variables and
  routine computation of maintenance-only package snapshots. The same
  package/API/advisory files and maintenance records remain.
- Unified final selected-payload assignment for Microarray and RNA-seq while
  preserving every route-specific scientific validation and output.
- Derived successful-run dimensions, annotation manifest values and the
  validated-supplementary fallback flag once after gene-level validation, then
  reused those facts across README, QC, configuration, run-manifest and
  artifact-metadata construction.
- Defined one ordered Primary Outputs path vector for writers, README and
  matrix metadata without changing output paths or README text.
- Reduced the Primary Outputs and Detailed Records builders to validation and
  formatting of already determined reporting inputs, and removed the
  caller-side duplicate scope-report existence check while retaining the
  writer-side check and final artifact/schema validation.
- Established long-term current scientific/reporting, engineering and
  machine-record suites, and changed the default offline runner to execute
  only those current-candidate contracts.
- Retained all historical and checkpoint test files as Stage 4B1a migration
  comparisons for later Stage 4B1b/4B2 retirement or replacement.
- Preserved the production script byte-for-byte while migrating the existing
  scientific, engineering, failure-publication and schema-v1 contracts; no
  real GEO run was performed.
- Retired 18 superseded checkpoint and legacy-current test files after every
  long-term contract had migrated to the three current suites.
- Removed one-time token, AST, byte-identity and assignment-count checks, along
  with tests for behavior no longer present in production; the current default
  runner remains 54 cases.
- Kept Phase 1A, Phase 1B and Phase 0C temporarily for Stage 4B2 historical
  consolidation. The production script remains byte-identical, and no real GEO
  validation was performed.
- Added one non-default, table-driven historical release identity gate that
  pins annotated releases v0.4.15 through v0.6.3 by tag object, peeled commit,
  formal script path, line count and SHA-256.
- Retired the behavior-heavy Phase 1A, Phase 1B and Phase 0C suites after
  current behavior moved to the three current suites and formal release
  identity moved to the historical gate. The default current runner remains 54
  cases.
- Preserved the production script and current suite logic byte-for-byte. No
  real GEO validation was performed.
- Completed Stage 4 test consolidation and added the final v0.6.4
  simplification ledger.
- Retained the Stage 0 decision record and 39-row migration map as durable
  authorities, and retired 14 superseded audit, checkpoint and
  function-comparison records.
- Retained three current contract suites with a 54-case default runner and one
  non-default historical identity gate covering seven annotated releases.
- Preserved production, current-test, historical-runner, identity-manifest and
  migration-map bytes.
- Completed Stage 5 real-GEO acceptance for GSE164073, GSE325374 and
  GSE186775 across the direct NCBI RNA-seq, Microarray Series Matrix and
  incomplete-NCBI supplementary-fallback workflows.
- Confirmed byte-identical and parsed-exact scientific matrices and outputs
  against the approved v0.6.3 development-candidate pre-promotion baselines,
  with zero scientific differences and zero format-only differences.
- Preserved the accepted scientific production content while promoting the
  formal executable through release-identity changes only.

## 0.6.3 - 2026-07-26

- Promoted `SOP_GEO_001_v0.6.3.R` from approved development commit
  `3d0eb370d5251ce30a66000086fcefb5be4abb6f` using release-identity
  replacements only.
- Added a three-attempt bounded retry boundary for transient public GEO/NCBI
  acquisition failures, with fresh requests, 2/5-second backoff, auditable
  attempt logging and no retry of parsing or scientific validation.
- Added attempt-specific partial-file cleanup and run-local reuse for Series
  SOFT, Series Matrix, standardized counts/annotation, supplementary files and
  required GPL/GSM metadata; no fixed IP, Cookie or browser header is used.
- Recovered supplementary-file inventory from the official full-Series SOFT
  record, with directory corroboration when available and an auditable SOFT
  fallback when directory access fails.

- Added schema-v1 canonical run manifest, QC summary, effective-configuration
  snapshot and SHA-256 artifact inventory with one exact success/failure
  manifest schema and deterministic TSV validation.
- Consolidated the retained session record at `<GSE>_sessionInfo.txt`, kept
  package-version records, and replaced new-run failure manifests and
  MD5/mtime checksum tables with canonical status and artifact records.
- Added fixed QC-status derivation, project-relative evidence paths, logical
  annotation-reference identity and validation against absolute paths,
  credentials, malformed vocabulary, missing evidence and checksum mismatch.
- Preserved the v0.6.2 README human helpers and scientific helper bodies while
  adding synthetic coverage for five successful/review contexts and three
  stopped/failed contexts.
- Did not add structured event logging, doctor/preflight behavior, a
  maintenance CLI, new scientific QC, JSON/YAML dependencies, multi-GSE
  project storage or historical run-directory migration.
- Preserved the approved v0.6.2 source selection, sample mapping, expression
  matrices, annotation and gene-level scientific outputs for GSE164073,
  GSE186775 and GSE325374.

## 0.6.2 - 2026-07-25

- Promoted `SOP_GEO_001_v0.6.2.R` from approved feature commit
  `7b4f666941032220aba6b21f1106128e61bcc4ec` using release-identity
  replacements only.
- Reorganized successful project READMEs into concise Run Summary, Review
  Notes, Suggested Methods wording, Primary Outputs, Detailed Records and
  Applicable Limitations sections while retaining detailed facts in existing
  reports, logs and manifests.
- Added an external scope-and-limitations report and a concise retained-failure
  README without changing run status, exit behavior or manifest schema.
- Clarified that a missing approved annotation reference requires action only
  when its absence prevents an otherwise applicable standardized gene-level
  matrix; legitimate feature-level-only contexts remain unchanged.
- Retained the approved v0.6.1 Methods meaning and all source selection, scale,
  sample mapping, annotation, collapse and contract-relevant scientific
  outputs for GSE164073, GSE186775 and GSE325374.

## 0.6.1 - 2026-07-25

- Adopted the unified executable filename `SOP_GEO_001_v0.6.1.R` and prepared
  the formal candidate from functional baseline
  `0cdfcfd8d352d884d4deb3038ef50f612bd3321a` using release-identity
  replacements only.
- Added deterministic, researcher-editable Suggested Methods wording to each
  successful project README using actual source, scale, GEOquery, sample
  mapping, annotation and collapse provenance.
- Added the four minimal Methods audit fields to the success manifest without
  storing the complete draft text.
- Refined paper-facing source and scale wording to avoid exposing internal
  expression-scale enums while preserving their original manifest values.
- Retained the approved v0.6.0 source selection, scale classification, sample
  mapping, annotation and gene-collapse behavior.

## 0.6.0 - 2026-07-24

- Prepared `SOP_GEO_expression_pipeline_v0.6.0.R` as the formal v0.6.0
  release file. Stable Production Release identity remains conditional on a
  future PI-approved annotated `v0.6.0` tag.
- Added `annotation_contract_v1` with source annotation preservation,
  field-level provenance, fixed Ensembl release 110 human/mouse references,
  `stable_gene_key_v1`, explicit ambiguity/conflict handling, Excel-date flags,
  and stable-key gene-level output schemas.
- Added immutable snapshot loading with exact manifest, row-count and SHA-256
  validation. Production has no live biomaRt fallback.
- Indexed Ensembl, Entrez and official-symbol reference summaries and
  vectorized contributor/provenance construction to keep resolution and
  gene-collapse provenance practical at real-GEO scale.
- Added synthetic human/mouse fixtures and independent annotation contract
  tests, including official HGNC/MGI authority behavior and provenance.
- Recorded controlled real-GEO validation: GSE164073 passed 32/32 with
  39,376 x 18 source and 25,736 x 18 gene-level matrices; GSE186775 passed
  25/25 with 33,394 x 34 source and 32,122 x 34 gene-level matrices; and
  GSE325374 passed 26/26 with 70,523 x 20 source and 19,669 x 20 gene-level
  matrices. Source selection, feature order, sample columns, numeric values and
  sample mapping remained invariant to their v0.5.1 baselines.
- Documented the standard external snapshot deployment layout and added a
  repository checksum manifest containing only approved artifact identities,
  not complete snapshots or GEO data.

## 0.5.1 - 2026-07-22

- Promoted `SOP_GEO_expression_pipeline_v0.5.1.R` as the PI-approved Internal
  Stable Production Release, derived directly from the annotated v0.5.0
  release content.
- Added an authoritative expected-sample roster from the full Series SOFT
  `!Series_sample_id` header for the NCBI standardized RNA-seq count route.
- Added pre-retrieval and post-retrieval GSM coverage gates. Route 1 may be
  rejected as `rejected_incomplete_authoritative_coverage` and continue to
  route 2 only when its header schema is valid, observed columns merely omit
  expected GSMs, and unexpected, duplicate and unparseable counts are all zero.
- Required a route-2 author table to form a unique, complete bijection against
  metadata independently parsed from the full Series SOFT authoritative roster.
  Network, retrieval, object parsing, Gate 2, scale conflict, identity ambiguity
  and all other failure classes remain blocking.
- Recognized the explicit GEO processing phrase `raw gene counts` as raw-count
  scale evidence when the matrix is non-negative and integer-like.
- Added early package/API/advisory/session provenance and a production failure
  coordinator so early RNA-seq safe stops retain their evidence.
- Added fully synthetic, non-network Phase 0C tests for strict SOFT/header
  parsing, occurrence/set audits, callback blocking and fallback, complete
  author-table identity/scale validation, metadata preservation and real
  staging-to-failed coordination.
- Recorded PI-approved real-GEO validation: GSE164073 accepted the complete
  NCBI standardized raw-count route at 39,376 x 18 with 18/18 authoritative
  coverage; GSE186775 rejected the NCBI header at 31/34 and accepted the unique
  33,394 x 34 author matrix at 34/34. GSE325374 remains the earlier v0.5.0
  microarray technical-equivalence validation and was not rerun for v0.5.1.
- Recorded non-blocking risks: suspected Excel date-conversion-like author gene
  symbols; source-only retention of MSTRG and symbol-less features; dependence
  of C/N biological labels on the author's GEO submission; and deferral of
  broader accession/route coverage to a later version. These validations do not
  establish universal GEO-structure or supplementary-matrix support.

## 0.5.0 release content - 2026-07-19

- This repository tree contains the SOP-GEO-001 v0.5.0 release content. It is an
  Internal Stable Production Release only when obtained from the PI-approved
  annotated v0.5.0 tag.
- Added the source-safe, non-network command-line entry for a single GSE
  accession, `--help`, and `--version`.
- Preserved the complete v0.4.15 `main()` source, AST, 5172-line extent, and
  golden SHA-256 while retaining the approved scientific contracts.
- Replaced development-only candidate assertions with durable release-content
  identity and annotated-tag provenance tests.

## 0.4.15 - 2026-07-17

- Approved as the unique Frozen Internal Development Baseline for subsequent
  v0.5 development.
- Classified as an internal development baseline, not a Stable Production
  Release and not a public-release approval.
- Archived `geo_expression_downloader.R` as a legacy educational prototype.
