# Tests

Tests must default to non-network execution and must not create pipeline run
directories for CLI help, version, or invalid-argument cases.

Sanitized, minimal fixtures may use CSV, TSV, TXT, log, `SUCCESS`, or `FAILED`
files when needed to test schemas and controlled workflow states. Fixtures must
not contain real GEO expression data, credentials, personal data, or copied
production outputs.

Executable behavior changes require corresponding tests. Real-GEO validation
is outside automated-test authority and requires PI execution and approval.

## Default current-candidate entry point

Run the current v0.6.4 candidate contracts from the repository root:

```sh
bash tests/run_all_offline_tests.sh
```

The default runner is current-only. It runs exactly three long-term suites, in
this order:

1. `run_current_scientific_reporting_tests.sh`;
2. `run_current_engineering_contract_tests.sh`;
3. `run_current_machine_record_tests.sh`.

These suites target `SOP_GEO_001_v0.6.4-dev.R`. They do not claim to validate
historical release identity. Historical, migration-checkpoint and retired-
behavior-candidate files remain in `tests/` during Stage 4B1a solely for
migration comparison; they are excluded from the default runner and will be
retired or replaced in Stage 4B1b/4B2.

Real-GEO acceptance is not part of offline test authority. These suites do not
access the network, install packages or run a valid GEO accession.

## Current scientific and reporting contracts

Run:

```sh
bash tests/run_current_scientific_reporting_tests.sh
```

This suite owns current annotation snapshots and stable gene keys, annotation
resolution, expression collapse, technology and expression-scale
classification, sample identity, authoritative GEO roster/source gates and
human reporting contracts. Its synthetic fixtures preserve the long-term
behavior formerly spread across Phase 0C, Stage 1, Stage 3.5A and the v0.6
annotation/reporting suite. It does not freeze checkpoint hashes, helper
names, assignment counts or historical release bytes.

## Current engineering contracts

Run:

```sh
bash tests/run_current_engineering_contract_tests.sh
```

This suite owns source-safe CLI behavior, repository hygiene, bounded required-
request and download behavior, Series SOFT inventory safety, clear-Microarray
on-demand discovery, retained NCBI source files and the failure/publication
lifecycle. `GEOquery_API_capabilities.tsv` and `RNAseq_advisory.tsv` remain
supporting provenance, not stable public contracts; the suite therefore does
not freeze their writer count or implementation.

The clear-Microarray test uses the existing current main-local decision seam
with input/output assertions only, pending Stage 5 real-Microarray acceptance
review. No production API was added for testing.

## Current machine-record contracts

Run:

```sh
bash tests/run_current_machine_record_tests.sh
```

This suite owns schema-v1 columns, ordering and vocabularies; deterministic
canonical serialization and path safety; artifact inventory, checksums and
required-artifact rules; success/failure validation; supporting package and
session records; and persisted `SUCCESS`, `STOPPED_FOR_REVIEW` and `FAILED`
outcomes. It uses three representative success contexts and five failure
classifications. Exact scientific/reporting prose remains owned by the current
scientific/reporting suite.

## Retained migration-comparison suites

The following pre-Stage-4 suites remain directly runnable but are not invoked
by `run_all_offline_tests.sh`:

- `run_offline_tests.sh`;
- `run_phase1b_cli_tests.sh`;
- `run_phase0c_rnaseq_coverage_tests.sh`;
- all v0.6.4 Stage 1, Stage 2, Stage 3, Stage 3.5A and Stage 3.5B suites;
- `run_v0.6_annotation_contract_tests.sh`;
- `run_v0.6.3_machine_record_tests.sh`.

Their historical, checkpoint and retired-behavior responsibilities remain
documented below for migration review. Stage 4B1a does not delete them or claim
that Stage 4 is complete.

## Phase 1A offline regression entry point

Run every currently authorized offline check from the repository root:

```sh
bash tests/run_offline_tests.sh
```

The runner uses only shell utilities, Git, SHA-256 tooling, and base R. It does
not access the network, install packages, create a pipeline run directory,
source the frozen script, or execute any expression parsed from it. A failed
check prints an `ERROR` message and the runner exits nonzero.

The checks protect the following Phase 1A contracts:

- the frozen file has its approved root-level filename, 5525 lines, and
  SHA-256;
- `validation/v0.4.15.sha256` contains and verifies the approved checksum;
- neither the approved filename nor the approved file content is duplicated in
  the repository;
- base R `parse()` accepts the frozen script without sourcing or executing it;
- the annotated `v0.4.15` tag ref, exact tag object and payload remain pinned to
  the approved frozen commit; the frozen script blob in that commit, current
  `HEAD`, and the index remain identical; the working file retains its approved
  line count and SHA-256; and the frozen commit remains an ancestor of `HEAD`;
- repository text files have LF-only content and an applicable Git
  `text eol=lf` attribute (the policy files themselves are checked for LF bytes
  but exempted from checking whether they apply an attribute to themselves); and
- tracked paths and content do not match guarded GEO/raw-data, result,
  credential, large-binary, or machine-local absolute-path signatures.

The development-period freeze of `main` at v0.4.15 was enforced by the
pre-release governance gate. The durable Phase 1A contract does not require
`main` to remain equal to the frozen commit; it permanently pins the annotated
`v0.4.15` tag, frozen commit and frozen script blob instead.

These are static guardrails, not scientific validation. In particular, they
cannot prove that arbitrary, deceptively named text is not real GEO data or a
credential. PI-run real-GEO acceptance, CLI behavior, GSE argument handling,
and all v0.5.0 executable behavior remain outside Phase 1A.

## Phase 1B offline CLI entry point

Run the Phase 1B checks alone from the repository root:

```sh
bash tests/run_phase1b_cli_tests.sh
```

The Phase 1B suite uses base R, shell utilities, and isolated temporary
directories. It verifies the historical v0.5.0 release-content identity,
including the conditional tag-based status, the `VERSION` stored in the v0.5.0
tag, CLI identity and hard-coded full script SHA-256. It parses the derived
script and proves that its complete
`main()` source slice, golden SHA-256, and AST are identical to the frozen
v0.4.15 `main()`. It also protects the 16
unchanged maintainer settings, the internal GSE validator semantics, the original
`run_context`/outer-error-handler expressions, and the explicit production
binding from the direct-execution guard to `execute_pipeline`.

CLI subprocess checks cover `--help`, `--version`, missing arguments, extra
arguments, unknown options, and malformed/non-GSE accessions. Every case runs
under a new temporary working directory and asserts exact stdout, stderr, exit
status, and absence of filesystem side effects. Source-mode harnesses confirm
that inherited host arguments do not execute the CLI or `main()`. A fake runner
tests deterministic normalization of a legal GSE without entering the
scientific workflow, while sentinel failures confirm runner errors propagate
as workflow failures rather than CLI usage errors.

The CLI AST denylist is a defense-in-depth check, not a syscall-level network
or filesystem sandbox. The no-side-effect conclusion is supported jointly by
the AST check, the injected-runner boundary, source-mode tests, and isolated
temporary-working-directory checks.

## Phase 0C RNA-seq coverage entry point

Run the v0.5.1 expected-sample coverage and release checks alone from the
repository root:

```sh
bash tests/run_phase0c_rnaseq_coverage_tests.sh
```

The suite sources the formal historical
`SOP_GEO_expression_pipeline_v0.5.1.R` script into an isolated environment. It
verifies its filename, SHA-256, line count, `PIPELINE_VERSION`, CLI identity,
source safety, historical v0.4.15/v0.5.0 identities and annotated v0.5.1 tag
provenance. The repository-root `VERSION` may name a later release. To require
the v0.5.1 tag gate explicitly:

```sh
SOP_GEO_REQUIRE_V051_TAG=1 bash tests/run_all_offline_tests.sh
```

The suite calls the top-level base-R control helpers and extracts the release's
actual local
table-parsing, scale, mapping, bijection and supplementary-validation functions
from `main()` for offline execution. Synthetic SOFT headers, standardized-count
headers, matrix payloads and 34-sample author tables exercise both coverage
gates, exact rejection evidence, narrow route-2 fallback, unique-candidate
selection, GSEMatrix cross-checks and injected route callbacks. A retained-
failure test starts from an empty temporary staging root and executes the
production early-provenance writer, gate, dispatcher, blocked-decision writer,
outer error handler and failure coordinator. It verifies real staging-to-failed
movement and retained evidence without loading Bioconductor or contacting
GEO/NCBI.

## v0.6 annotation contract suite

Run the independent v0.6 annotation contract suite from the repository root:

```sh
bash tests/run_v0.6_annotation_contract_tests.sh
```

This suite runs immediately before the v0.6.3 machine-record phase in
`run_all_offline_tests.sh` and may also be run alone. It targets the current
`SOP_GEO_001_v0.6.4-dev.R` entry point and
uses only base R, Git, SHA-256 tooling, the frozen annotation contract and
minimal synthetic reference fixtures. It does not contact GEO or Ensembl, load
biomaRt, install packages or execute a production pipeline.

The first test group verifies the Ensembl 110 human/mouse fixture schemas,
manifests, row counts, SHA-256 values, character Entrez IDs, official-symbol
authorities and exact contract output columns. The second group loads selected
annotation helpers directly from the immutable v0.5.1 tag tree in memory and
records known differences from the v0.6 contract as
`EXPECTED_CONTRACT_FAILURE`. Expected legacy findings are calibration evidence,
not suite errors. The wrapper exits zero only when every fixture/contract check
passes, all expected legacy defects are detected and unexpected failures are
zero.

The current-candidate checks also exercise deterministic Suggested Methods
wording for NCBI raw counts, an author-supplied raw-count matrix, a microarray
Series Matrix with max-mean probe selection, and feature-level-only output.
The reporting checks cover stable success/failure README headings,
human-readable Run Summary values, applicable Review Notes, conditional primary
outputs, real Detailed Records paths, the project scope-and-limitations report,
exact preservation of the v0.6.1 Methods contract, and the
distinction between an unavailable approved annotation reference and a
legitimate feature-level-only context. The identity gates reconstruct the
formal v0.6.2 executable from the approved development commit using only the
eight authorized release-identity replacements.

## v0.6.3 machine-record schema suite

Run the synthetic schema-v1 tests alone from the repository root:

```sh
bash tests/run_v0.6.3_machine_record_tests.sh
```

The suite covers NCBI raw counts with sum collapse, author raw counts without
duplicate aggregation, microarray max-mean, legitimate feature-level-only,
missing fixed reference, `STOPPED_FOR_REVIEW`, external-access failure and
generic pipeline failure. It validates the four canonical files, shared
success/failure manifest schema, exact column and row order, status derivation,
relative paths, secret rejection, SHA-256 recomputation, README consistency,
configuration scope and artifact reality. Negative cases prove rejection of
missing files, altered columns, duplicate identifiers, invalid vocabulary,
absolute paths, credentials, invalid hashes, missing evidence and incorrect overall status. An independent
test oracle checks post-inventory artifact changes without restoring a second
production checksum pass.

The suite also compares README human-rendering helpers and scientific helper
bodies directly with the formal v0.6.2 executable. It asserts that no
`warning_summary.tsv`, legacy failure/checksum manifest, structured event log
or `--doctor` interface is produced.
## v0.6.4 Stage 2 record/failure tests

`run_v0.6.4_stage2_records_tests.sh` verifies the simplified final-record path: one failure classification, one canonical write pass, actual-error retention, one artifact hash pass, preparation-only failed-run retention, and one final `sessionInfo()` write per terminal outcome. It uses synthetic local projects only and performs no network or GEO access.
