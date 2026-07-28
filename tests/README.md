# Tests

Tests must default to non-network execution and must not create pipeline run
directories for CLI help, version, or invalid-argument cases.

Sanitized, minimal fixtures may use CSV, TSV, TXT, log, `SUCCESS`, or `FAILED`
files when needed to test schemas and controlled workflow states. Fixtures must
not contain real GEO expression data, credentials, personal data, or copied
production outputs.

Executable behavior changes require corresponding tests. Real-GEO validation
is outside automated-test authority and requires PI execution and approval.

## Unified offline entry point

Run every authorized Phase 1A, Phase 1B and Phase 0C offline check from the
repository root:

```sh
bash tests/run_all_offline_tests.sh
```

The unified runner executes the Phase 1A suite first and stops if it fails. It
then runs the historical Phase 1B/Phase 0C suites, the v0.6.4 Stage 1 and Stage
2 checkpoint suites, the Stage 3 network/SOFT suite, the Stage 3.5A current
control-plane suite, the temporary Stage 3.5B reporting suite, the v0.6
annotation/reporting contract suite and the schema-v1 machine-record suite.
Historical suites continue to protect immutable release identities; current
suites target `SOP_GEO_001_v0.6.4-dev.R`. No phase performs a valid-GSE
production run, accesses the network, installs packages, or creates
`Lab_Project`.

## v0.6.4 Stage 1 zero-scientific-change suite

Run the development cleanup checks alone from the repository root:

```sh
bash tests/run_v0.6.4_stage1_tests.sh
```

The suite targets `SOP_GEO_001_v0.6.4-dev.R`. It verifies development identity,
source-safe CLI behavior, removal of runtime synthetic self-tests, removal of
the deprecated rich-manifest object and NCBI object RDS, the fixed
`stop_when_uncertain=TRUE` invariant, reuse of the single GSE validator and
shared SHA-256 helper, preservation of local NCBI source files, and alignment
of the annotation contract with machine-record schema v1. Representative
scientific cases formerly run inside every production invocation are exercised
with synthetic, non-network inputs. The suite does not claim real-GEO
validation or release approval.

## v0.6.4 Stage 3 network/SOFT suite

Run the current minimal acquisition checks alone from the repository root:

```sh
bash tests/run_v0.6.4_stage3_network_soft_tests.sh
```

The suite uses injected local operations only. It verifies one retry for a
transient failure, no retry for resource absence or parsing/scientific errors,
local-file reuse, one `.part` file with cleanup and atomic publication, and one
Series SOFT header read that supplies both the authoritative GSM roster and the
supplementary-file inventory. It also verifies that clear single-matrix
microarray studies do not request Series SOFT or the RNA-seq download page. The
removed v0.6.3 directory-corroboration and 23-case retry suites remain
historical files until Stage 4 consolidation and are not part of the current
default runner.

## v0.6.4 Stage 3.5A control-plane suite

Run the non-scientific control-flow checks alone from the repository root:

```sh
bash tests/run_v0.6.4_stage3_5a_control_tests.sh
```

The wrapper first confirms byte-identical bodies for 18 high-risk scientific
functions relative to the Stage 3 checkpoint. The R suite then verifies one
Series SOFT state, one NCBI probe state, direct RNA-seq source-priority control,
one derivation of the narrow incomplete-NCBI fallback, one shared selected
payload assignment, three direct early-provenance TSV writes, and maintenance-
only package snapshots. It performs no network request, package installation or
production GEO run.

## v0.6.4 Stage 3.5B reporting suite

Run the temporary successful-reporting checkpoint alone from the repository
root:

```sh
bash tests/run_v0.6.4_stage3_5b_reporting_tests.sh
```

The suite verifies one derivation of final successful-run scalars, reuse of the
Stage 3.5A incomplete-NCBI fallback fact, one ordered Primary Outputs path
vector, unchanged README output lines, parameterless Detailed Records
formatting and removal of duplicate README-builder artifact existence checks.
It also confirms byte-identical bodies for the same 18 high-risk scientific
functions relative to the Stage 3.5A checkpoint. This small checkpoint suite
must be retired or merged during Stage 4; it must not permanently constrain
production helper names. It performs no network request, package installation
or production GEO run.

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
