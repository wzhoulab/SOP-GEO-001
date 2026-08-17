# SOP-GEO-001 Stage 2.2 Architecture Foundation and Contract Conformance Report

## 1. Outcome grammar and exact scope claim

```text
Stage checkpoint outcome: PASS
```

Stage 2.2 implemented only the frozen non-scientific contract substrate:
immutable machine configuration/constants, terminal status/reason/action/exit
semantics, pure canonical machine-record builders/serializers, and canonical
machine-record filesystem I/O/current direct validation. The formal entry
remains the only production entrypoint and retains bootstrap, orchestration,
lifecycle, diagnostics, logical-schema codecs, scientific processing and
reporting responsibilities.

This result is not a product release, does not assign a version, and does not
authorize Stage 2.3 or any scientific-responsibility migration.

## 2. Frozen contract identity and complete-read attestation

Before any repository mutation, the complete 999-line contract was read and
verified:

```text
Filename: SOP-GEO-001-Stage-2.2-Frozen-Modification-Contract-2026-08-09.md
SHA-256: ccc95e7544e857846f368c5a9338f40606423e4e392c54a355cd34966d0d99de
Line count: 999
Decision state: FROZEN — AUTHORIZED
```

The accepted Stage 2.2 Pre-contract Boundary Evidence Report was completely
read from the decision-layer record; its frozen identity was
`ea09939f76167fbd8f13f29e14fab04ce9399e540b0c1445ec52b6dab76d0a31`.
The complete accepted Stage 2.1 Architecture Foundation and Contract
Conformance Report was read and independently verified at
`26b93dfb43b152b0824fed3fd32340bc35a74adf04c07631a065ba7e055ae308`.
Every one of the 68 tracked baseline files was byte-read before mutation.

The prohibited historical files and summaries were not used as baseline,
production authority or recovery sources.

## 3. Initial exact baseline gate

Slice 0 passed in full before branch creation or file mutation:

| Identity | Required and observed value |
| --- | --- |
| Repository root | `<HOME>/SOP_GEO_Development/SOP-GEO-001-stage1` (snapshot-safe rendering of the exact user-supplied root) |
| Branch | `stage/stage2.1-architecture-foundation` |
| HEAD | `c296037c71812e8be5486d9df9e640ee733ad448` |
| HEAD tree | `c8691043d2b1d35484745ec4fef0c220bee94d70` |
| Engine SHA-256 | `04cad2aa113b2aef4adbd41885a0c706b5d90f8878b90ff86b01f5ce716b4695` |
| CLI module SHA-256 | `d5c64a3e02547ae270374108b650e2767290ac6fafdf59734650a087fa8cd075` |
| Software-tree manifest SHA-256 | `11941831518e37b6c95e12b504c0c518d828895a70138ec942e96ffae4d9627a` |
| VERSION | `0.8.1` |
| Tracked-file count | `68` |
| Worktree/index | clean |
| Untracked files | none |
| HEAD tag | none |
| Branch upstream | none |

No reset, restore, checkout to another commit, stash, clean, rebase, merge,
fetch or pull was used.

## 4. Branch and full commit list

Only the authorized branch was created:

```text
stage/stage2.2-contract-substrate
```

Complete baseline-to-evidence-HEAD commit list:

| Full commit | Responsibility |
| --- | --- |
| `e01fd02ff54e5dd8247de81ace1fe23f7667e5ea` | Freeze the 27-case conformance authority, exact A-binding fixture, 84-entry symbol ledger, validator baseline and DAG fixtures. |
| `b4df4dff3a1fc6b1e241f12c731c51bf6565b520` | Extract the immutable machine contract. |
| `4e80a43e3f2e22a2efa073bb276802852282e5cb` | Extract terminal semantics while retaining distinct review constructors and unchanged scientific trigger call sites. |
| `220e95e79cfd34d72c76bf33fa205bd80439400e` | Extract pure canonical machine-record builders. |
| `d66f1741fdbc838d4b1728720a88e815cc45409c` | Extract canonical machine-record I/O, project hashing and the current validator. |
| `763fccc163ea1336c119b02caf79022bada8384c` | Close unique-owner, dependency-DAG, runtime-closure and current-identity guards. |
| `670c81081d2d6bcb1035e9230e9ca852999e9396` | Extend the strict real-GEO comparator to the four authorized modules. |
| `e995f9833088c0a616f3d86f4e7c4fbec61379bd` | Synchronize authorized identity, ownership and test documentation. |
| `456f2dce4dc7700ea0bcd454e8a78ea81a4840da` | Add the submitted Stage 2.2 validation report; changed only `validation/stage2_2_contract_substrate_report.md`. |
| `f916aaf9217dcf0790309ee15d084b36c6e1dc1a` | Replace one HOME absolute path in that report with the repository hygiene placeholder; changed only `validation/stage2_2_contract_substrate_report.md`. |

The evidence-correction commit containing the reconciled C-06 fixture and this
corrected report is identified by the external terminal handoff, avoiding a
self-referential final-commit identity claim.

## 5. Final runtime identities and composite identity

The runtime bytes at evidence closure are:

| Runtime artifact | SHA-256 |
| --- | --- |
| `SOP_GEO_001_v0.8.1.R` | `dc85d9e4171acfff2b5ab90f6f0e81d9ca92010b1a6aff38c30a3729cf3d06bd` |
| `R/cli_contract.R` | `d5c64a3e02547ae270374108b650e2767290ac6fafdf59734650a087fa8cd075` |
| `R/machine_contract.R` | `a6f84b3f25c22d8fe627dffbdd6d3033b0f793cd585358bbe23a0bae5d69b8a0` |
| `R/terminal_contract.R` | `6b462f635426e8ceb650d3106f25319316eb8bd014d624a30a027c992ef81ce7` |
| `R/machine_records.R` | `9b233d775cb5b15cff1b8e6830708eaeb22a38c4758941b6289ed39cc94f2465` |
| `R/machine_records_io.R` | `ece1f059b2e5c9a5aa4b2d0b11e43f01ce530ee06eb8c1f21b212444347164d0` |
| `software_tree_manifest.tsv` | `8738bcb58d54e20c7bca186b74b76cd488795c2485803be23a905d795f0d0171` |
| `VERSION` | `aaf6721dc37c40b4233accfc081f25776ff3bd1d2a4b9d5cea760d1c2cf86665` |

Composite runtime identity:

```text
SOP_GEO_SOFTWARE_TREE_SHA256_V1:8738bcb58d54e20c7bca186b74b76cd488795c2485803be23a905d795f0d0171
```

Evidence HEAD before this report commit was
`e995f9833088c0a616f3d86f4e7c4fbec61379bd`, tree
`9200149da3332369cb26c0f838bb42c0fb07ca98`. Documentation and this report are
outside the runtime manifest, so the runtime hashes and composite identity do
not change when the report is committed.

## 6. Complete symbol/binding disposition ledger

The machine-readable 84-entry ledger is
`tests/fixtures/stage2_2_symbol_owner_ledger.tsv`; it fixes baseline/final
owner, MOVE/KEEP disposition, responsibility class, consumers, forbidden
dependencies and evidence for every entry. The complete disposition is listed
below by final owner.

### `R/machine_contract.R` — MOVE (14)

```text
MACHINE_RECORD_SCHEMA_VERSION
CURRENT_SCRIPT_FILENAME
RUN_MANIFEST_COLUMNS
QC_SUMMARY_COLUMNS
CONFIGURATION_SNAPSHOT_COLUMNS
ARTIFACT_INVENTORY_COLUMNS
CORE_QC_CHECKS
CORE_QC_CATEGORIES
CONFIGURATION_SNAPSHOT_KEYS
RUN_STATUS_VALUES
OVERALL_QC_STATUS_VALUES
ACTION_REQUIRED_VALUES
QC_STATUS_VALUES
ARTIFACT_ROLE_VALUES
```

### `R/terminal_contract.R` — MOVE (11)

```text
condition_call_details
condition_diagnostic_fields
is_dependency_failure_condition
new_stage1_review_condition
stage1_stop_review
derive_overall_qc_status
new_scientific_review_condition
pipeline_failure_classification
classify_failure_record
classify_failure_record_safely
action_required_text
```

`new_stage1_review_condition` and `new_scientific_review_condition` remain
distinct constructors. Scientific review-trigger call sites did not move.

### `R/machine_records.R` — MOVE (12)

```text
machine_scalar
machine_optional_scalar
format_machine_timestamp
is_relative_posix_path
machine_values_are_safe
build_qc_summary
build_failure_qc_summary
build_run_manifest_record
artifact_role_for_path
artifact_data_level_for_path
artifact_description_for_path
artifact_is_required
```

### `R/machine_records_io.R` — MOVE (5)

```text
write_canonical_tsv
read_canonical_tsv
sha256_file_machine
build_artifact_inventory
validate_machine_record_schema
```

`sha256_file_machine` moved only to this project-artifact I/O owner.

### Formal entry — KEEP (37)

```text
lines_231_275_configuration
CLI_USAGE
software_runtime_bootstrap
dependency_worker_constants
stage1_scientific_constants
doctor_find_latest_failed_run
doctor_run
network_condition_helpers
new_network_access_condition
new_dependency_failure_condition
capture_acquisition_result
stage1_write_non_success_contract
build_success_qc_summary
project_multi_unit_machine_facts
finalize_success_project
build_failure_readme
failure_context_value
rebase_failure_context
write_failure_machine_records
prepare_failed_run
execute_pipeline
cli_entry
top_level_dispatch
software_sha256_file
validate_software_tree_manifest
read_software_tree_manifest
verify_software_tree
resolve_software_runtime_root
initialize_software_runtime
stage1_json_escape
stage1_json_encode
stage1_write_json
stage1_write_tsv
build_configuration_snapshot
scientific_reporting_helpers
validate_expression_output
expression_matrix_writers
```

`software_sha256_file` remains entry/bootstrap-owned and is not an alias of
`sha256_file_machine`.

### Formal-entry local closures — KEEP (4)

```text
status_path
write_status
logging_closures
main_local_write_tsv
```

### Delivery entry — KEEP (1)

```text
bin/SOP-GEO-001: launcher_status_exit_chain
```

### Ledger closure

```text
Ledger entries: 84/84
MOVE entries: 42/42
KEEP entries: 42/42
Duplicate production bindings: 0
Unclassified entries: 0
```

## 7. Final caller-to-dependency DAG and forbidden-edge proof

Caller-to-provider edges are exactly:

| Caller/consumer | Dependency/provider | Reason |
| --- | --- | --- |
| `terminal_contract` | `machine_contract` | controlled machine vocabularies |
| `machine_records` | `machine_contract` | columns and record vocabularies |
| `machine_records` | `terminal_contract` | consume established terminal classification only |
| `machine_records_io` | `machine_contract` | schema columns and vocabularies |
| `machine_records_io` | `terminal_contract` | overall-QC derivation |
| `machine_records_io` | `machine_records` | canonical values and artifact metadata |
| formal entry | `cli_contract` | request parsing |
| formal entry | `terminal_contract` | terminal transport/classification |
| formal entry | `machine_records` | record construction |
| formal entry | `machine_records_io` | canonical filesystem I/O/validation |

Static guards prove no edge from machine contract to another owner; no
terminal-to-record/I/O/science/lifecycle/reporter edge; no record-builder to
I/O/science/lifecycle/reporter edge; no record-I/O to bootstrap/science/
lifecycle/reporter edge; no production-to-test edge; and no verified module to
the bootstrap verifier. The graph is acyclic, the former B↔C cycle is absent,
and every migrated symbol has one production binding.

## 8. Module load order, runtime artifact set and pre-load verification

The entry first resolves the runtime root, parses and structurally validates
the manifest, verifies exact manifest/artifact-set equality, and recomputes all
listed hashes. Only after that gate passes does it load:

```text
1. R/machine_contract.R
2. R/terminal_contract.R
3. R/machine_records.R
4. R/machine_records_io.R
5. R/cli_contract.R
```

The verified/captured runtime set is those five modules plus
`SOP_GEO_001_v0.8.1.R`; `software_tree_manifest.tsv` is captured beside them
and is not self-listed. Every successful or retained project captures the same
closure under `04_scripts/`. Missing, extra, duplicated, reordered or
hash-mismatched runtime members fail before production effects.

## 9. Validator-preservation evidence and full C-06 results

The baseline fixture was produced before the validator move, then the same
fixture bytes and mutations were replayed after extraction. Every acceptance
class and every rejection diagnostic was exact:

| Mutation/control | Direct result | Exact diagnostic when rejected |
| --- | --- | --- |
| missing canonical file | reject | `Required canonical machine record is missing: 09_manifest/GSE922001_configuration_snapshot.tsv` |
| removed column | reject | `Canonical qc columns do not match schema v1.` |
| added column | reject | `Canonical qc columns do not match schema v1.` |
| reordered column | reject | `Canonical qc columns do not match schema v1.` |
| bad run status | reject | `Invalid run status vocabulary value.` |
| bad failure reason | reject | `Invalid failure-reason code vocabulary value.` |
| bad action | reject | `Invalid action-required code vocabulary value.` |
| bad QC value | reject | `QC-summary controlled vocabulary is invalid.` |
| removed QC identity | reject | `QC-summary core row identity or order is invalid.` |
| duplicate QC identity | reject | `QC-summary core row identity or order is invalid.` |
| reordered QC identity | reject | `QC-summary core row identity or order is invalid.` |
| overall-QC mismatch | reject | `Run-manifest overall QC status does not match fixed derivation.` |
| absolute path | reject | `Canonical manifest contains an absolute path or credential.` |
| parent-traversing and project-escaping path `../outside` | reject | `Run-manifest path contract failed: run_log_path` |
| missing artifact | reject | `Artifact inventory points to a missing file.` |
| malformed SHA-256 | reject | `Artifact inventory contains an invalid SHA-256: 04_scripts/R/cli_contract.R` |
| entry hash mismatch | reject | `Run-manifest script identity does not match the script artifact.` |
| duplicate artifact path | reject | `Artifact-inventory identity, uniqueness or order is invalid.` |
| same-length non-entry artifact tamper | accept | direct non-enforcement preserved; independent checksum test rejects integrity |
| same-length README prose tamper | accept | direct non-enforcement preserved; README/contract authority owns detection |
| repeat serialization control | accept | direct validator not expanded; separate serialization bytes are identical |

```text
Controlled matrix: 21/21 exact
Validator expansion: none
Validator contraction: none
```

The missing reason row was reconciled through an isolated comparison of the
exact accepted baseline `c296037c71812e8be5486d9df9e640ee733ad448`
against the Stage 2.2 candidate. For each authority an accepted technical-
failure control used `failure_reason_code=PIPELINE_ERROR`; the mutation changed
only that field to `OUT_OF_VOCABULARY_REASON`. Baseline and candidate both
rejected with condition class `simpleError/error/condition` and complete
diagnostic `Invalid failure-reason code vocabulary value.`

The existing `parent_path` fixture is also the required project-escaping-path
fixture: its exact manifest value is `run_log_path=../outside`, which leaves the
project root through its parent. Baseline and candidate both reject it with
condition class `simpleError/error/condition` and diagnostic
`Run-manifest path contract failed: run_log_path`. No additional path mutation
is needed.

The documentation-to-direct-validator allocation discrepancy is recorded as a
deferred governance item and was not resolved through new enforcement or loss
of an independent authority surface.

## 10. Stage 2.2 conformance: 27/27 case-by-case

| Case | Result | Contract proved |
| --- | --- | --- |
| A-01 | PASS | immutable values match frozen baseline |
| A-02 | PASS | immutable owner is side-effect-free |
| A-03 | PASS | every immutable binding has one owner |
| A-04 | PASS | excluded constants remain outside immutable owner |
| A-05 | PASS | manifest and verified load order exact |
| A-06 | PASS | delivery identity and formal entry unchanged |
| A-07 | PASS | HOME/annotation evaluation remains entry-owned |
| B-01 | PASS | terminal classification fixtures exact |
| B-02 | PASS | dependency/review precedence exact |
| B-03 | PASS | classifier fail-safe exact |
| B-04 | PASS | product exit namespace exact |
| B-05 | PASS | launcher-only exits/passthrough exact |
| B-06 | PASS | review constructors distinct and exact |
| B-07 | PASS | recognized raw-message families exact |
| B-08 | PASS | CLI byte/stream evidence active |
| B-09 | PASS | terminal symbols have one owner |
| B-10 | PASS | status/reason/action wording exact |
| C-01 | PASS | canonical TSV deterministic and exact |
| C-02 | PASS | Stage 1 logical TSV remains separate |
| C-03 | PASS | Stage 1 JSON remains separate |
| C-04 | PASS | canonical schemas/bytes exact |
| C-05 | PASS | accepted direct-validator result exact |
| C-06 | PASS | controlled matrix exact |
| C-07 | PASS | machine modules have no scientific-owner dependency |
| C-08 | PASS | module effects remain within frozen boundary |
| C-09 | PASS | bootstrap/project checksum owners distinct |
| C-10 | PASS | three TSV protocols retain unique owners |

```text
STAGE_2_2_CONFORMANCE: 27/27
STATUS: PASS
```

## 11. Unchanged Stage 2.1 conformance: 30/30

| Group | Result |
| --- | ---: |
| multi-unit canonical conformance | 7/7 |
| composite software identity | 8/8 |
| test-helper authority isolation | 7/7 |
| module/entry architecture | 4/4 |
| strict comparator rules | 4/4 |
| **Total** | **30/30 PASS** |

No Stage 2.1 case, case meaning or denominator changed.

## 12. Unchanged Stage 1 regression: 177/177

| Suite | Result |
| --- | ---: |
| metadata consistency | 11/11 |
| scientific/reporting | 25/25 |
| engineering | 48/48 |
| machine record | 19/19 |
| launcher | 37/37 |
| installation source boundary | 4/4 |
| Stage 1 contract | 33/33 |
| **Total** | **177/177 PASS** |

The exact original partition and denominator are unchanged.

## 13. Four real-GEO comparator identities and exact results

All four candidates were direct current-source runs under isolated HOME roots,
using the accepted fixed annotation bytes. For GSE164073, the accepted
contemporaneous Stage 1 paired baseline was retained because live unselected
GPL metadata had changed before Stage 2.1.

| Accession | Candidate run | Exact result |
| --- | --- | --- |
| GSE325374 | `20260809T203117_pid200622` | PR-01; 20 GSM; feature/gene rows 70,523/19,669; source, matrix and max-mean collapse exact |
| GSE164073 | `20260809T203500_pid201540` | PR-02; 18 GSM; feature/gene rows 39,376/25,736; NCBI counts source and numeric sums exact |
| GSE186775 | `20260809T203641_pid202851` | PR-03 fallback; 34 GSM; feature/gene rows 33,394/32,122; rejected/selected sources exact |
| GSE188397 | `20260809T202904_pid198908` | T=19, A=7, X=12; two disjoint PR-03 TPM units; matrices and unit facts exact |

Every candidate independently reproduced composite identity
`SOP_GEO_SOFTWARE_TREE_SHA256_V1:8738bcb58d54e20c7bca186b74b76cd488795c2485803be23a905d795f0d0171`.

```text
REAL_GEO_COMPARATORS: 4/4
STATUS: PASS
```

An initial GSE188397 attempt encountered host `/tmp` exhaustion while writing
and was retained as a failed temporary run. Redirecting `TMPDIR` to an isolated
workspace-backed temporary directory resolved the environmental condition;
the successful candidate above passed the full comparator. No production code,
test expectation or observable-equivalence rule was changed for that retry.

## 14. Numeric tolerance

```text
numeric tolerance = NONE
```

No epsilon, rounding allowance, row dropping, type coercion or numeric
normalization was introduced.

## 15. Strict-equivalence delta ledger

| Delta | Frozen authority | Result |
| --- | --- | --- |
| entry script bytes/hash | responsibility extraction | changed and independently rebound |
| four new module files | exact Stage 2.2 owners | additive, verified and captured |
| software manifest rows/hash/composite identity | verified runtime closure | changed exactly to six runtime artifacts |
| run ID, timestamp, PID, elapsed time and absolute temporary/output roots | existing comparator nondeterminism | normalized only at named tokens |
| artifact inventory/runtime capture rows | verified runtime closure | exact authorized additions only |
| direct validator behavior | DR-S2.2-01/C-06 | exact; no enforcement delta |
| CLI bytes and launcher behavior | frozen Stage 2.1/Stage 1 | byte/value exact |
| status/reason/action/exit/schema/null/order | frozen Stage 1 | exact; no delta |
| route/source/roster/unit/GSM/scale/numeric/annotation/collapse | frozen Stage 1 | exact; no delta |
| README/Methods/support/scientific claims | frozen Stage 1 | exact; no generated-output delta |

```text
Unauthorized observable deltas: 0
```

## 16. Product, history, packaging and VERSION no-change proof

- `VERSION` remains `0.8.1`, byte identity
  `aaf6721dc37c40b4233accfc081f25776ff3bd1d2a4b9d5cea760d1c2cf86665`.
- `R/cli_contract.R` remains byte-identical at
  `d5c64a3e02547ae270374108b650e2767290ac6fafdf59734650a087fa8cd075`.
- No launcher, installer, uninstaller, package inventory, release builder,
  archive, CHANGELOG, generated run README/Methods template, support statement
  or scientific contract changed.
- No historical source or tag was modified or used as implementation authority.
- No version was allocated; no tag, RC, Release, push, PR or merge occurred.
- Formal v0.8.1 release identity remains unchanged and unreleased Stage 2.2
  remains branch-local.

## 17. Explicit remaining monolith responsibilities and non-claims

The 16,407-line formal entry intentionally still owns runtime bootstrap and
software hashing; HOME/output/reference configuration; dependency deployment;
network and GEO acquisition; route/source/roster/unit/GSM decisions; matrix,
scale, annotation and collapse science; logical expression-unit JSON/TSV;
success and failure lifecycle/publication; diagnostics; logging; human reports,
README and Methods; scientific output validation; and top-level CLI/process
dispatch.

Stage 2.2 does **not** claim that these remaining responsibilities are already
separated, that the entry is now only an orchestrator, that all configuration
has moved, that all serializers/validators have moved, or that a future
scientific-domain boundary has been approved. It creates no second runnable
implementation and makes no language-migration decision.

## 18. Post-evidence commit boundary and final Git proof

The submitted checkpoint passed an exact clean gate before this evidence-only
correction:

```text
branch: stage/stage2.2-contract-substrate
HEAD: f916aaf9217dcf0790309ee15d084b36c6e1dc1a
tree: 54f0caa61ed167b6b372e5f43b85773c3540fe7b
git status --short: empty
index diff: empty
untracked files: none
HEAD tags: none
upstream: none
```

Commit-boundary inspection is exact:

| Commit | Changed paths | Boundary result |
| --- | --- | --- |
| `456f2dce4dc7700ea0bcd454e8a78ea81a4840da` | added `validation/stage2_2_contract_substrate_report.md` | authorized validation report only |
| `f916aaf9217dcf0790309ee15d084b36c6e1dc1a` | modified `validation/stage2_2_contract_substrate_report.md` | authorized validation report only |

There was no other changed path in either commit. This correction changes only
the Stage 2.2 test helper, frozen validator-observation fixture and validation
report. It does not modify a production/runtime artifact. The external
terminal handoff records the correction commit, final HEAD/tree, recomputed
runtime hashes, and repeated worktree/index/untracked/tag/upstream proofs.

```text
Stage checkpoint outcome: PASS
```
