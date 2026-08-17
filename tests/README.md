# Tests

All automated tests are offline. Fixtures must remain synthetic and sanitized:
no real GEO expression data, credentials, personal data, or copied production
outputs. Real-GEO acceptance is outside offline-test authority and requires
separate PI execution and approval.

<!-- REGISTER:TESTS_CURRENT_STATUS:BEGIN -->
The formal product is `ART-FORMAL-V100` (`RELEASE_PUBLISHED_AND_VERIFIED`), with promoted source candidate `ART-DEV-V100-PRERC`, bound to Register revision `S3R-REV-20260817-10` and snapshot `S3R-20260817-a32f094807a2` (`PENDING_PI_REVIEW`).

The exact v1.0.0 archive has WSL x86_64 qualification on Ubuntu 24.04.1 WSL2 x86_64; the six-domain RC audit and formal identity readback are PASS. Ordinary native Linux and macOS arm64 are `POST_V1_DEFERRED` qualification work, not failures or incompatibilities. GAP-012 is resolved by the exact tag/Release/archive/checksum closure. Accepted Stage 3 seam evidence and historical v0.8.1 macOS qualification remain bound to their exact artifacts.
<!-- REGISTER:TESTS_CURRENT_STATUS:END -->

Current/formal v1.0.0 support is limited to WSL x86_64, directly qualified on Ubuntu 24.04.1 WSL2 x86_64. Ordinary native Linux and macOS arm64 are `POST_V1_DEFERRED` qualification work, not failures or incompatibilities. Historical v0.8.1 macOS arm64 qualification remains bound to its exact artifact; no v1.0.0 platform qualification is inherited from historical macOS, WSL, or static Darwin tests.

## Validation authorities

Authority selection is not a test case and is never reported as a case PASS.
The v1.0 current automated portfolio consists of exactly these eight existing
direct suites. Each row owns its own denominator, artifact and oracle. There
is no formal combined denominator and arithmetic sums are informational only.

| Suite | Command | Direct denominator |
| --- | --- | ---: |
| Metadata consistency | `bash tests/run_current_metadata_consistency_tests.sh --source` | 12 |
| Scientific/reporting | `bash tests/run_current_scientific_reporting_tests.sh` | 26 |
| Engineering | `bash tests/run_current_engineering_contract_tests.sh` | 48 |
| Machine records | `bash tests/run_current_machine_record_tests.sh` | 19 |
| Launcher | `bash tests/run_current_launcher_contract_tests.sh` | 37 |
| Installation source boundary | `bash tests/run_current_installation_contract_tests.sh --source` | 4 |
| Stage 1 core contract | `bash tests/run_stage1_contract_tests.sh` | 33 |
| Stage 4 information views | `bash tests/run_stage4_information_view_contract_tests.sh` | 37 |

The authority inventory for these rows is
`tests/fixtures/current_test_authority.tsv`, checked by
`tests/run_authority_inventory_tests.sh`. The current-source runner is an
orchestrator only: it preserves each child failure and prints component
results, but it does not create a mixed PASS/FAIL denominator.

Run the authority inventory and current-source orchestration from a repository
or exported implementation snapshot:

```sh
bash tests/run_authority_inventory_tests.sh
bash tests/run_current_source_acceptance_tests.sh
```

The arithmetic sum of the eight direct denominators is 216 for orientation
only; `216/216` is not a release authority or maturity KPI. Frozen-candidate
platform acceptance requires one separately built archive and its canonical
SHA-256:

```sh
bash tests/run_frozen_rc_platform_acceptance_tests.sh \
  /absolute/path/SOP-GEO-001-v1.0.0.tar.gz EXPECTED_SHA256
```

That runner verifies the archive SHA before extraction, never calls the
builder, and runs 103 bundle and installation lifecycle cases. The archive is
still only a local candidate unless separately promoted; the test does not
create a formal RC, tag, Release, or published asset.

Linux/WSL maintainers run the 3-case GNU deterministic-builder authority with:

```sh
bash tests/run_linux_release_builder_tests.sh
```

The historical v0.8.1 Linux/WSL composition remains a separate collection of
current-source, frozen-RC and Linux release-builder authorities. Its old
combined total is informational and non-authoritative; it is not the current
required check:

```sh
bash tests/run_all_offline_tests.sh \
  /absolute/path/SOP-GEO-001-v0.8.1.tar.gz EXPECTED_SHA256
```

The future native macOS arm64 R planned/applicable denominator is 247 and is
`NOT_RUN` until real native-host evidence exists. Every authority runner prints
its environment, planned denominator, explicit exclusions, status, and frozen
archive identity where applicable; no exclusion is a silent skip.

## Metadata consistency contracts

```sh
bash tests/run_current_metadata_consistency_tests.sh --source
```

This 12-case source-local gate binds `VERSION`, the sole engine filename and
internal constants, generated launcher, installer/uninstaller paths,
release-facing current wording, CHANGELOG, current tests, and the historical
identity fixture. Its separate one-case `--builder` mode checks generated
bundle/manifest identity under Linux release-builder authority. Neither mode
inspects or claims an annotated tag, GitHub Release, or published Release
asset. Those identities require a separate post-release readback gate.

## Scientific and reporting contracts

```sh
bash tests/run_current_scientific_reporting_tests.sh
```

This 26-case suite covers fixed annotation snapshots and stable gene keys;
annotation resolution and expression collapse; technology and expression-scale
classification; sample identity; authoritative GEO roster/source behavior;
current human reporting contracts; and the Stage 4 native-grain source-decision
projection.

## Stage 4 information-view contracts

```sh
bash tests/run_stage4_information_view_contract_tests.sh
```

This synthetic suite independently covers one-, two- and three-unit shared
views; heterogeneous unit facts; Owner C fact-scoped route projection; native
unit/source bindings; manifest and inventory exact-set failures; fixed source
retention; terminal/log presentation; and legacy-observation non-authority. It
also covers the complete JSON control range, exact decoded-byte round trips,
GSE188397-shaped multi-unit closure, literal-control rejection, lossy mutation
rejection and unchanged ordinary schema-v1 formatting. Registered-root log
normalization covers structured and captured third-party output, overlapping
roots, path metacharacters, unknown paths and retained non-success diagnostics.
The fail-closed Stage 4 legacy-JSON migration fixture binds every authorized
expected-side correction to one baseline file, JSON pointer, decoded-value
identity and source-lineage identity without modifying historical projects.

## Engineering contracts

```sh
bash tests/run_current_engineering_contract_tests.sh
```

This 48-case suite covers source-safe CLI behavior, structured-result
diagnostics and process exits, stage reporting (including temporal stderr
visibility during redirected direct and launcher runs), fixed-home output and
Doctor lookup, snapshot hygiene, bounded requests and downloads, source
inventory and selection safety, retained source files, review finalization,
and the failure/publication lifecycle. It also verifies that direct namespace
calls are declared dependencies, missing mandatory packages retain technical
failure records, and acquisition catches do not convert dependency failures to
scientific review. Local package fixtures reproduce an old-loaded/new-installed
dependency conflict and verify clean-process probing, installation orchestration,
fresh validation, environment/library inheritance and original namespace
diagnostics without changing the test machine's R libraries. A second local
package fixture reproduces the loadable but incompatible dplyr 1.0.8/vctrs
0.7.3 operation, verifies a bounded user-library repair and functional mutate
validation, and exercises total condition classification across arbitrary call
types. It owns the stable `--help` contract.

## Machine-record contracts

```sh
bash tests/run_current_machine_record_tests.sh
```

This 19-case suite covers schema-v1 columns, ordering and vocabularies;
deterministic canonical serialization and relative-path safety; artifact
inventory, checksums and required-artifact rules; and persisted success,
review, and failure outcomes.

## Launcher contracts

```sh
bash tests/run_current_launcher_contract_tests.sh
```

This 37-case Bash suite covers exact `--help` and `--version` launcher fast
paths with byte-exact output, failing fake-Rscript non-invocation, operation
without Rscript, and preservation of nonexact argument semantics. It also
covers the fixed approved engine path,
arbitrary-directory invocation, exact argument forwarding, byte-transparent
output, process exits, bootstrap diagnostics, PATH installation, safe handling
of paths and arguments, and rejection of higher-version interference. It also
covers direct-versus-launcher parity and exact `--uninstall` routing. Synthetic
subprocess seams avoid R execution and network access.

## Installation and packaging contracts

```sh
bash tests/run_current_installation_contract_tests.sh --source
```

One shared implementation is partitioned without duplication:

- `--source`: 4 current-source boundary cases;
- `--rc ARCHIVE EXPECTED_SHA256`: 103 frozen-archive platform cases; and
- `--builder`: 2 Linux/WSL deterministic build/rebuild cases.

These are separate authorities; their arithmetic sum is not a current-source
or release PASS denominator.

Across those authorities it covers the exact release inventory, internal and
external SHA-256 records, reproducible packaging, manifest content, R
prerequisites, home-only installation, modes and identities, conflict and
symlink rejection, and PATH guidance without profile edits. It also covers
safe uninstall, exact four-file managed inventory, both SHA-256 backends,
abnormal HOME values, parent symlinks, repeated uninstall, and emergency
recovery while preserving `~/Lab_Project`, R files, and other SOPs. It verifies
VERSION-driven launcher generation and the same fast-path and delegation
behavior after installation. All homes, bundles, and payload mutations are
synthetic or temporary.

## Historical release identity

Run the independent historical identity gate only in the authoritative tagged
Git repository:

```sh
bash tests/run_historical_release_identity_tests.sh
```

The table-driven gate validates 13 annotated releases from v0.4.15 through
v0.8.0. It pins each tag object, peeled commit, historical script path, line
count, and SHA-256 computed from the tagged Git blob. It reads Git objects but
never sources or executes a historical production script, installs packages,
accesses the network, or runs real GEO data.

The historical `13/13` gate is separate from the current-source, frozen-RC
and Linux release-builder authorities. Any old combined inventory total is
informational and non-authoritative. The formal v0.8.0 release record remains
`238/238`. An exported
implementation snapshot intentionally lacks Git tag and object history, so
historical identity verification must run in the authoritative repository.

## Stage 2.1 architecture-foundation authority

Stage 2.1 remains a separate inherited/historical conformance authority; it
does not enter the eight-suite current required check:

```sh
bash tests/run_stage2_1_contract_tests.sh
```

The fixed groups are multi-unit canonical conformance (7), composite software
identity (8), test-helper authority isolation (7), module/entry architecture
(4) and strict comparator rules (4). These tests are synthetic/static and do
not run GEO acquisition.

The four approved real-GEO comparisons remain a separate evidence authority:

```sh
bash tests/run_stage2_1_real_geo_comparators.sh \
  /absolute/path/to/stage1/projects \
  /absolute/path/to/stage2.1/batch \
  GSE164073=/optional/path/to/contemporaneous/stage1/GSE164073
```

An optional `ACCESSION=BASELINE_PROJECT` supplies a contemporaneous exact
Stage 1 run when live upstream metadata bytes changed between evidence times;
it changes the baseline project, not the normalization allowlist. The
comparator permits only frozen run ID/time/process/path tokens plus DR-S2-01/02
deltas, validates captured runtime identity and canonical files, and compares
scientific source/roster/mapping/matrix/collapse/README content exactly with no
numeric tolerance.

## Stage 2.2 contract-substrate authority

Stage 2.2 remains a separate inherited 27-case conformance authority; it does
not enter or absorb the eight-suite current required check:

```sh
bash tests/run_stage2_2_contract_tests.sh
```

The frozen groups cover exact symbol disposition and unique owners; immutable
machine-contract bindings; distinct terminal constructors and status/action/
exit projection; pure record builders and deterministic serialization;
machine-record I/O and the complete controlled validator matrix; caller-to-
provider dependency direction; verified runtime load/capture closure; and
current identity/documentation guards. The suite is synthetic/static and does
not run GEO acquisition.

The same four-project comparator command remains the real-GEO authority for
Stage 2.2. Its authorized runtime closure now adds
`R/machine_contract.R`, `R/terminal_contract.R`, `R/machine_records.R` and
`R/machine_records_io.R` alongside the existing CLI module and software-tree
manifest. No scientific, numeric, schema, status, reason, action, exit,
README, Methods or claim delta is permitted; numeric tolerance remains NONE.

<!-- REGISTER:TESTS_STAGE2_INDEX:BEGIN -->
Accepted Stage 2 checkpoints are 2.1 (30/30), 2.2 (27/27), 2.3 (40/40 plus 52/52 controlled), 2.4 (71/71; 172 assertions), 2.5 (100/100; 229 assertions), 2.6 (78/78; 228 assertions), 2.7 Owner A (16/16; 48 assertions), 2.8 Owner B (18/18; 72 assertions), 2.9 Owner C (50/50; 200 assertions), and 2.10 Owner D (89/89; 523 assertions).

The deterministic accepted-report link projection is [`register/generated/accepted_stage2_evidence.md`](../register/generated/accepted_stage2_evidence.md). Stage 1 scientific acceptance remains 177/177 with 4/4 exact real-GEO comparators and numeric tolerance NONE.
<!-- REGISTER:TESTS_STAGE2_INDEX:END -->

## v0.8.1 metadata-only engine comparison

Run this non-default Git-aware comparison in the authoritative repository:

```sh
bash tests/run_v0.8.1_metadata_only_engine_comparison.sh
```

It extracts the immutable formal v0.8.0 engine blob, verifies both engine
identities, prints the raw unified diff, and maps exactly six complete metadata
lines to fixed placeholders. The normalized files must then be byte-identical.
It does not delete lines, ignore sections, or use fuzzy regular expressions.
