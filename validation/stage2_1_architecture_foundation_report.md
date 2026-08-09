# SOP-GEO-001 Stage 2.1 Architecture Foundation and Contract Conformance Report

## 1. Executive outcome

Stage 2.1 completed the frozen
`ARCHITECTURE_FOUNDATION_AND_CONTRACT_CONFORMANCE_CLOSURE` scope:

- author-multi-unit success now produces and validates the canonical four
  machine records before atomic publication;
- composite software-tree identity v1 covers the actual first-party runtime;
- one bounded non-scientific CLI responsibility is an R module while the entry
  and execution chain remain unique;
- seven embedded Stage 1 test-contract helpers are isolated under test
  authority;
- the independent 30-case conformance suite, unchanged 177-case Stage 1 suite
  and four approved real-GEO comparators all pass.

No scientific route, roster, mapping, scale, numeric value, annotation,
collapse, Methods/claim, terminal vocabulary, exit, schema version or product
version changed. No Python, compiled component or new runtime was introduced.

```text
Stage checkpoint outcome: PASS
```

This outcome applies only to the Stage 2.1 contract. It is not complete Stage
2 architecture closure and is not a version, RC or Release decision.

## 2. Initial exact baseline

Both authorities were read completely before repository mutation:

| Input | Lines | SHA-256 |
| --- | ---: | --- |
| Stage 2.1 modification contract | 854 | `0327b54068a0cdc1480fd2a0caaefb2b9abf6998da13febbf857c70702ed6530` |
| Stage 2.0 reconnaissance report | 1,616 | `5cf409f21f9db6ef4f74f761155c52559f0ca442343ca19d73602b5826ac3000` |

Slice 0 observed:

| Identity | Exact value |
| --- | --- |
| Repository root | `<local-repository-root>/SOP-GEO-001-stage1` (exact local path retained in external handoff) |
| Branch | `stage/stage1-capability-closure` |
| HEAD | `127a8507abf5487756c4711e24bf86ae2c230b70` |
| HEAD tree | `e03c5588326980da640ee0ae016b728c8eccb59e` |
| Engine SHA-256 | `a27ae5c154d5e160088b1915a4ba0c0e972fa00d5a6b9dbe1cba3d2706f9d241` |
| VERSION | `0.8.1` |
| Worktree/untracked | empty / none |
| HEAD tags | none |
| Branch upstream | none |

The gate passed before branch creation or file mutation.

## 3. Branch, commits and implementation identity

Authorized branch: `stage/stage2.1-architecture-foundation`.

| Commit | Responsibility |
| --- | --- |
| `301597f` | frozen 30-case Stage 2.1 conformance matrix |
| `650a312` | common multi-unit canonical validator/publication tail |
| `64f8e16` | composite runtime manifest, verification and capture |
| `35e680a` | bounded CLI request-contract R module |
| `835d73b` | seven Stage 1 test-contract helpers isolated under tests |
| `ebff0c4` | strict-equivalence comparator and final conformance gates |

The exercised implementation HEAD/tree before this documentation-only
closeout is
`ebff0c464ad569f8935884af64bd0281ff2ff3e9` /
`3e06373cf3c838d0f9a8419e2104a4cf36906ead`. Because a tracked report cannot
contain the hash of the commit containing itself, the final report-containing
HEAD/tree and clean proof are recorded in the external Stage handoff.

## 4. DR-S2-01 multi-unit implementation and artifact matrix

`project_multi_unit_machine_facts` owns the frozen GSE-level projection.
`finalize_success_project` is the single success validator/atomic publisher for
ordinary and author-multi-unit paths.

| Contract fact | Ordinary success | Multi-unit success |
| --- | --- | --- |
| canonical four files | retained | added and required |
| canonical validator before publish | yes | yes |
| sample count | matrix GSM count | unique disjoint unit union = A |
| shared scalar facts | ordinary scalar | scalar iff identical, otherwise `NA` |
| feature/gene row count | actual GSE matrix rows | `NA` / `NA` |
| QC PASS | existing gates | every unit/run gate must pass |
| terminal/action vocabulary | unchanged | `SUCCESS` / `NONE` |
| atomic replacement/rollback | common finalizer | common finalizer |

GSE188397 now adds exactly:

```text
09_manifest/GSE188397_run_manifest.tsv
09_manifest/GSE188397_qc_summary.tsv
09_manifest/GSE188397_configuration_snapshot.tsv
09_manifest/GSE188397_artifact_inventory.tsv
09_manifest/GSE188397_sessionInfo.txt
```

The first four are the canonical interface; `sessionInfo.txt` is its existing
supporting environment record. Existing logical/unit/source/GSM manifests,
matrices, README and Methods text remain exact.

## 5. DR-S2-02 identity specification and recomputation proof

The current exact manifest bytes are:

```text
relative_posix_path	role	sha256
R/cli_contract.R	R_MODULE	d5c64a3e02547ae270374108b650e2767290ac6fafdf59734650a087fa8cd075
SOP_GEO_001_v0.8.1.R	R_ENTRYPOINT	04cad2aa113b2aef4adbd41885a0c706b5d90f8878b90ff86b01f5ce716b4695
```

Manifest SHA-256:
`11941831518e37b6c95e12b504c0c518d828895a70138ec942e96ffae4d9627a`.

Composite identity:
`SOP_GEO_SOFTWARE_TREE_SHA256_V1:11941831518e37b6c95e12b504c0c518d828895a70138ec942e96ffae4d9627a`.

The conformance suite mutates and removes captured artifacts to prove stale or
incomplete manifests fail. Every real candidate captured the entry, module and
manifest below `04_scripts/`; independent SHA-256 recomputation reproduced the
recorded composite identity. `script_filename` and `script_sha256` continue to
identify only the formal entry.

## 6. Production runtime artifact inventory and load order

| Order | Artifact | Role | Action |
| ---: | --- | --- | --- |
| 1 | `SOP_GEO_001_v0.8.1.R` | `R_ENTRYPOINT` | only formal entry; defines identity verifier |
| 2 | `software_tree_manifest.tsv` | identity authority, not self-listed | structurally read and SHA-bound |
| 3 | `R/cli_contract.R` | `R_MODULE` | loaded by deterministic `sys.source` only after closure verification |
| 4 | entry dispatch | execution owner | parses one request and invokes the existing runtime chain |

`CURRENT_RUNTIME_ARTIFACTS` and the manifest must be set-equal with no
duplicates. Verification precedes dependency, GEO, network and analysis
effects. Production never loads `tests/`.

## 7. Bounded CLI module extraction owner map

| Symbol | Current unique owner | Responsibility |
| --- | --- | --- |
| `validate_cli_gse_id` | `R/cli_contract.R` | exact GSE argument validation |
| `parse_cli_args` | `R/cli_contract.R` | help/version/doctor/run/error request parsing |
| `check_analysis_start_directory` | `R/cli_contract.R` | frozen home-directory preflight |

The module has no `commandArgs`, `quit`, top-level dispatch or direct runnable
mode. The formal entry still owns usage bytes, command dispatch, terminal
status and exit. Direct R, repository launcher and dependency-worker tests all
use the same verified runtime root and identity authority.

## 8. Seven-helper disposition

| Helper | Disposition | Actual production-path evidence |
| --- | --- | --- |
| `stage1_route_decision` | test-contract helper | real discovery owner and clear-microarray engineering test |
| `stage1_resolve_unit_source` | test-contract helper | supplementary selection owner and strict-title projection test |
| `stage1_preserve_source_file` | test-contract helper | source inventory/preservation owner and nonempty-source test |
| `stage1_scale_record` | test-contract helper | controlled-scale owner and scale-classifier tests |
| `stage1_ncbi_source_identity` | test-contract helper | current NCBI source constant and selected-source tests |
| `stage1_terminal_mapping` | test-contract helper | failure classification owner and process-accurate status tests |
| `stage1_gse_terminal_status` | test-contract helper | common success finalizer and normal-success machine test |

All seven now live only in `tests/lib/stage1_contract_helpers.R`, remain direct
independent test oracles, have no production binding/caller and are never
runtime-loaded. No helper revealed missing frozen production behavior.

## 9. Stage 2.1 conformance results

```text
Multi-unit contract:          7/7 PASS
Composite identity:           8/8 PASS
Test-helper authority:        7/7 PASS
Module/entry architecture:    4/4 PASS
Strict comparator rules:      4/4 PASS
Stage 2.1 conformance:       30/30 PASS
```

The executable guards include unique entry/bindings, manifest completeness,
load ordering, test isolation, direct/launcher identity parity, common
multi-unit finalization, packaging byte identity and absence of new language
runtime sources.

## 10. Stage 1 regression results

The original denominator and authority partition are unchanged:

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

## 11. Four real-GEO comparator results

All candidates were direct current-version runs under isolated HOME roots.

| Comparator | Candidate run | Exact result |
| --- | --- | --- |
| GSE325374 | `20260809T164323_pid128752` | PR-01, 20 GSM, 70,523/19,669 rows; source/matrix/max-mean exact |
| GSE164073 | `20260809T164701_pid129514` | PR-02, 18 GSM, 39,376/25,736 rows; integer source/sums exact |
| GSE186775 | `20260809T164836_pid130701` | PR-03 fallback, 34 GSM, 33,394/32,122 rows; rejected and selected source exact |
| GSE188397 | `20260809T165015_pid131410` | T=19, A=7, X=12; two disjoint PR-03 TPM units; matrices/units exact |

```text
Real-GEO comparators: 4/4 PASS
Numeric tolerance: NONE
```

GEO's unselected GPL18573 metadata changed after the original Stage 1 run
(`08f039f2…` to `2263b634…`). An exact Stage 1 engine from commit `127a850`
was therefore rerun contemporaneously for GSE164073 under the same source
authority. It independently produced `2263b634…`, exactly matching the Stage
2.1 candidate. The comparator used that paired Stage 1 project; it did not
normalize or ignore the file. The selected NCBI counts remained exact at
`1590daab1a3e3978910efb0d34a2f03c1aa301c3be26c26fea51ab600d3a6492`.

## 12. Strict-equivalence delta ledger

| Delta | Authority | Disposition |
| --- | --- | --- |
| run ID, timestamps, PID, run/temp absolute paths and corresponding log timing tokens | DR-S2-06 | normalized only at named fields/tokens |
| entry `script_sha256` and composite identity | DR-S2-02 | changed, independently recomputed, never ignored |
| captured CLI module and software manifest | DR-S2-02 | additive and inventory-validated |
| GSE188397 canonical records/supporting session info and publication log tail | DR-S2-01 | additive, schema-validated before publish |
| scientific source/route/roster/mapping/matrix/collapse/claims | frozen Stage 1 | exact; no delta |
| status/reason/action/exit/schema/null/order | frozen Stage 1 | exact; no delta |

Unauthorized observable deltas: `0`.

## 13. Documentation and evidence changes

- `docs/machine_record_schema_v1.md`: authoritative multi-unit projection and
  common validator/publication owner;
- `docs/software_tree_identity_v1.md`: composite manifest/digest/runtime and
  capture contract;
- `docs/expression_units_schema_v1.md`: logical-detail versus canonical-summary
  boundary;
- `docs/README.md`: current machine-interface index;
- `tests/README.md`: separate 30-case and four-real-comparator authorities;
- this validation report.

No CHANGELOG, release notes, Methods/support claim or formal release wording
was changed.

## 14. Packaging and history no-change attestation

`tests/fixtures/stage2_1_frozen_delivery_identity.tsv` pins `VERSION`, launcher,
installer, uninstaller, builder and launcher-support script bytes. S2-MOD-01
recomputed all eight hashes exactly. Formal packaging still describes the
historical v0.8.1 delivery boundary; current modular source was not silently
cut into an archive.

`VERSION` remains `0.8.1`. No historical fixture/tag/archive was changed. No
push, PR, merge, tag, RC, Release or version allocation occurred.

## 15. Remaining monolith responsibilities and explicit non-claims

The 17,657-line entry still owns configuration/constants, dependency worker,
GEO/network acquisition, PR-01/02/03 routing, roster/unit construction,
canonical GSM mapping, source selection, matrix parsing, scale/numeric gates,
annotation, collapse, schema/status/reporting and orchestration. Stage 2.1 did
not migrate or rewrite those scientific responsibilities.

This report does not claim a thin orchestrator, complete dependency DAG,
unique scientific-owner closure, reporter no-recomputation closure, packaging
cutover, language migration, or full Stage 2 completion.

## 16. Final Git identity and clean-worktree proof

The exercised implementation identity is recorded in section 3. The
report-containing documentation commit adds no production/test behavior. The
external handoff records its exact final HEAD/tree after commit and proves:

```text
branch: stage/stage2.1-architecture-foundation
VERSION: 0.8.1
tag at HEAD: none
upstream: none
git status --short: empty
untracked files: none
```

No file-mode change exists except the intentional executable mode of the new
real-comparator shell runner. The production engine/module/manifest identities
remain those in section 5.

## 17. Recommendation for the next scientific responsibility migration Stage

Do not start the next migration without a new frozen contract. The lowest-risk
sequence remains: first isolate immutable configuration, typed status and pure
serializers; then migrate one coarse scientific domain. The recommended first
scientific domain is **GEO authoritative roster and expression-unit
construction**, with explicit preserved-evidence inputs and T/A/X/unit outputs.

That future contract should require one production owner, forbid route/scale/
mapping recomputation in the orchestrator or reporter, retain the current R
runtime, and gate every slice with the 177 + 30 suites and exact four-real-GEO
comparators. Any roster, unit digest, mapping, status, schema or claim delta
must return to the decision layer.

```text
Stage checkpoint outcome: PASS
```
