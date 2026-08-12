# SOP-GEO-001 Stage 3B canonical Register implementation report

Date: 2026-08-11 (America/New_York)  
Branch: `stage/stage3b-canonical-register-implementation-1`  
Review state: `STAGE_3B_PASS_SUBMITTED_FOR_PI_REVIEW`  
Commit state: `UNCOMMITTED`  
Snapshot acceptance: `PENDING_PI_REVIEW`

## Revision history

| Revision | State | Exact identity |
| --- | --- | --- |
| Initial Stage 3B submission | submitted; not accepted | report SHA-256 `41c2ff58d69760cf587d9229c4a8f486c57b7a979f0dc338b2df1912628c9f41`; snapshot `S3R-20260811-751135f002a1`; canonical content hash `751135f002a1234ffdb5387fdeff5c4c72fee6e3c7b3f8de5b29c2e426d84ccb` |
| Bounded correction | implemented; pending independent artifact review | Register revision `S3R-REV-20260811-02`; schema/generator/validator version `1.1.0`; snapshot `S3R-20260811-7701759d1246`; canonical content hash `7701759d1246796c093e05f42f257f3272e2c98a9077754bf3627907000f576e` |
| Second bounded correction | implemented; pending independent artifact review | prior report SHA-256 `c8e6a885367e8213965915349b156da83b959ea31cc124af63b71229d239d1ba`; Register revision `S3R-REV-20260811-03`; schema/generator `1.1.0`; validator/snapshot tool `1.2.0`; snapshot `S3R-20260811-5327770508af`; canonical content hash `5327770508afd8aa391049aa221b070b79d524cc1526834618b1771ee2350a69` |

The first and second proposed snapshot directories and all four files are
retained byte-for-byte. Both were reviewed but neither was accepted; neither
was overwritten, renamed, or reclassified. Each correction is a new proposal,
not a historical rewrite.

## 1. Result and authorization boundary

The bounded Stage 3B correction passes its validation arithmetic and is
submitted for independent PI artifact review. It does not declare Stage 3B accepted, close Stage 3
overall, authorize temporary-seam remediation, start Stage 4, allocate a
version, or authorize a commit or release action.

The latest PI decision applied to this revision is:

```text
STAGE_3B_SECOND_BOUNDED_CORRECTION_AUTHORIZED
STAGE_3B_ACCEPTANCE_NOT_GRANTED
CURRENT_PROPOSED_SNAPSHOT_NOT_ACCEPTED
TEMPORARY_MICROARRAY_SEAM_REMEDIATION_NOT_AUTHORIZED
STAGE_4_NOT_AUTHORIZED
COMMIT_NOT_AUTHORIZED
```

## 2. Local Stage 3A re-verification and exact start gate

The supplied Stage 3A report SHA-256 was independently verified as
`39bfdb36ec3dba241f0f9938df7a5081242df71c7a55309cbaedc9f6d5855cdb`.
The 21-page Stage 3 handoff, the complete Stage 3A report, repository
`AGENTS.md`, necessary accepted Stage 1/2 reports, current docs/tests, and the
bounded implementation surface were read before mutation.

| Gate | Required and observed value | Result |
| --- | --- | --- |
| accepted branch | `stage/stage2.10-lifecycle-terminal-owner-reimplementation-1` | MATCH |
| HEAD | `20b2a6e640b9900f95e054e9a8cbdedfc03bcfe3` | MATCH |
| tree | `442d196cc1fed8c7500860841af19512220a0cce` | MATCH |
| `VERSION` | `0.8.1` | MATCH |
| runtime manifest SHA-256 | `a1c0f8052d501b8c5f42ccef4d294552553a0494ff079dd9c482ba5d12773838` | MATCH |
| runtime members | 15/15 file SHA-256 values matched their manifest rows | PASS |
| worktree/index/untracked | clean / clean / none | PASS |
| tag at HEAD | none | PASS |
| submodules | none | PASS |
| accepted branch upstream | none | PASS |
| Stage 3B target branch before creation | absent | PASS |

The full pre-change `git status` was:

```text
On branch stage/stage2.10-lifecycle-terminal-owner-reimplementation-1
nothing to commit, working tree clean
```

Start-gate result:

```text
LOCAL_STAGE_3A_REVERIFICATION_PASS
STAGE_3A_ACCEPTED
STAGE_3B_START_GATE_PASS
AUTHORIZED_FOR_STAGE_3B
```

Exactly one local development branch was created from that commit:
`stage/stage3b-canonical-register-implementation-1`. No other branch, commit,
tag, push, PR, merge, RC, Release, or remote action occurred.

Before bounded correction, the same branch remained at that HEAD/tree with
`VERSION=0.8.1`, an empty index, and exactly the reviewed six modified tracked
plus 30 non-ignored untracked paths. The sorted paths matched the prior review
allowlist byte-for-byte, and all 36 SHA-256/size pairs matched the prior minimal
review export's `source_file_manifest.tsv`. The report SHA-256 was
`41c2ff58d69760cf587d9229c4a8f486c57b7a979f0dc338b2df1912628c9f41`.
The entrypoint and 14 `R/` modules matched all 15 runtime manifest rows. The
original snapshot files matched their reviewed SHA-256 values. Therefore the
correction gate recorded:

```text
STAGE_3B_CORRECTION_START_GATE_PASS
REVIEWED_IMPLEMENTATION_BYTES_CONFIRMED
STAGE_3B_BOUNDED_CORRECTION_AUTHORIZED
```

Before the second bounded correction, the corrected review archive and its
sidecar matched SHA-256
`f22d3d1094e7232ee50f3010a5f324e167fbf933a480fbf80c09f24a8e6add6a`.
Its `source_file_manifest.tsv` identified exactly six modified tracked and 32
untracked files; all 38 current files matched reviewed payload SHA-256 and size
and byte-compared equal to the payload. The implementation report matched
`c8e6a885367e8213965915349b156da83b959ea31cc124af63b71229d239d1ba`,
the validation report matched 3,228 bytes and SHA-256
`0b5c791ccd13904abc2c04b3f1ba4dc8101b378417b370a123e2cbe08885f7b5`,
the index was empty, and runtime identity was 15/15. The second gate recorded:

```text
STAGE_3B_SECOND_CORRECTION_START_GATE_PASS
SECOND_REVIEWED_IMPLEMENTATION_BYTES_CONFIRMED
STAGE_3B_SECOND_BOUNDED_CORRECTION_AUTHORIZED
```

## 3. Stage 3A duplicate normalization

The exact SHA-verified Markdown report contains one `CAP-OPS-006` occurrence
and one platform-inference rule occurrence. The PI-identified duplicated
rendered rows/bullets have identical content and introduce no new fact. They
were normalized once: the denominator is 29 unique capability cells,
`CAP-OPS-006` occurs once, and platform non-extrapolation is implemented once.
No non-duplicate 30th cell or additional scientific disagreement was found.

## 4. Changed-file inventory and diff scope

Six previously tracked current-view files are modified:

- `README.md`
- `docs/README.md`
- `docs/installation_contract_v1.md`
- `docs/local_cli_guide.md`
- `docs/software_tree_identity_v1.md`
- `tests/README.md`

Thirty-four new, uncommitted files comprise the bounded Stage 3B implementation
and both corrections:

- canonical control/schema: `register/control/register_control.tsv`,
  `register/schema/record_fields.tsv`, `register/schema/vocabulary.tsv`;
- canonical records: `register/records/artifact_refs.tsv`,
  `authority_refs.tsv`, `capabilities.tsv`, `claims.tsv`, `evidence.tsv`,
  `exclusions.tsv`, `gaps.tsv`, `platform_qualification.tsv`, `relations.tsv`;
- generated projections: `register/generated/accepted_stage2_evidence.md`,
  `allowed_claims.md`, `capability_support.tsv`, `runtime_identity.tsv`;
- validation and proposed snapshot:
  `register/validation/register_validation.tsv`,
  `register/snapshots/S3R-20260811-751135f002a1/canonical_member_digests.tsv`,
  `snapshot_manifest.tsv`,
  `register/snapshots/S3R-20260811-7701759d1246/canonical_member_digests.tsv`,
  `snapshot_manifest.tsv`,
  `register/snapshots/S3R-20260811-5327770508af/canonical_member_digests.tsv`,
  `snapshot_manifest.tsv`;
- base-R tools: `scripts/register_lib.R`, `validate_register.R`,
  `generate_register_views.R`, `create_register_snapshot.R`;
- Register tests/results: `tests/run_stage3b_register_tests.R`,
  `tests/run_stage3b_register_tests.sh`,
  `validation/stage3b_register_test_results.tsv`;
- Maintenance Inbox: `maintenance_inbox/README.md`, `inbox_schema.tsv`,
  `observations_template.tsv`;
- this report: `validation/stage3b_canonical_register_implementation_report.md`.

Before adding this report, the tracked documentation diff was 6 files, 73
insertions, and 152 deletions. All other additions are new non-runtime files.
No historical CHANGELOG, accepted report, scientific oracle, production output
schema, `VERSION`, entrypoint, `R/` module, or `software_tree_manifest.tsv` was
modified.

## 5. Canonical package, schema, and vocabulary

Canonical bytes are limited to the 12 sorted UTF-8/LF files under
`register/control`, `register/schema`, and `register/records`. Generated views,
validation output, snapshots, this report, and the Maintenance Inbox are not a
second authority and are excluded from the canonical content hash.

`record_fields.tsv` declares field order, requiredness, controlled vocabulary,
and typed reference targets. `vocabulary.tsv` keeps applicability, support,
evidence, result, platform, gap, claim, relation, product-state, and snapshot
dimensions separate. In particular, `NOT_RUN`, `OUT_OF_SCOPE`,
`SYNTHETIC_ONLY`, `EVIDENCE_GAP`, and `UNSUPPORTED` remain distinct values in
distinct dimensions.

The second correction raises the canonical Register revision to
`S3R-REV-20260811-03` and validator/snapshot-tool version to `1.2.0`.
Schema and projection generator remain `1.1.0` because neither changed.
The control record is the unique canonical source for these tool versions.
Evidence records now carry structured `os_class`, `architecture`, and
`runtime_role` fields in addition to exact artifact and environment IDs. The
typed relation `VERIFIED_EQUIVALENCE_ARTIFACT_ONLY` authorizes only artifact
inheritance; it never authorizes OS, architecture, or runtime-role changes.
`GAP_EVIDENCED_BY` closes the pre-existing structural orphan by relating
`GAP-009` to `EVD-LEGACY-COMPARATOR-GAP` without changing either fact.

Formal product `ART-FORMAL-V081` and accepted candidate `ART-STAGE2-10` are
separate artifact records. Both say `0.8.1`, but their tree/archive/runtime
identities and roles are distinct. Evidence and platform records always bind
an exact artifact ID.

## 6. Denominator and exclusions

The canonical denominator is 29/29 unique capability cells:

| Dimension | Count |
| --- | ---: |
| `IN_SCOPE` | 19 |
| `CONDITIONAL_IN_SCOPE` | 7 |
| `FORBIDDEN_BY_CONTRACT` | 2 |
| `MAINTAINER_ONLY` | 1 |
| `SUPPORTED` | 14 |
| `SUPPORTED_CONDITIONAL` | 12 |
| `SUPPORTED_FOR_FORMAL_ARTIFACT_ONLY` | 1 |
| `UNSUPPORTED` | 2 |

All 7/7 excluded axes occur exactly once with reason codes and accepted
authority references: raw-read/assay-level processing; spatial/non-bulk/
non-expression assays; per-GSM table and splicing aggregation; other-species
gene-level output; universal layout/automatic quantifier acceptance; native
Windows runtime; and automatic update/rollback/private-GitHub authentication.

## 7. Fact ownership and reference map

| Fact class | Canonical owner | Register treatment |
| --- | --- | --- |
| formal product identity | PI/release authority | exact artifact ID/tree/archive reference |
| scientific applicability | Stage 1 accepted authority | `AUTH-STAGE1-SCIENCE` or `AUTH-ANNOTATION` only |
| population and units | Stage 2 population owner | `AUTH-OWNER-POPULATION` |
| GSM identity | Stage 2 mapping owner | `AUTH-OWNER-GSM` |
| matrix integrity | Stage 2 integrity owner | `AUTH-OWNER-INTEGRITY` |
| final scale | Stage 2 scale owner | `AUTH-OWNER-SCALE` |
| candidate assessment | Owner A | `AUTH-OWNER-A` |
| aggregate consistency | Owner B | `AUTH-OWNER-B` |
| route/source resolution | Owner C | `AUTH-OWNER-C` |
| lifecycle/terminal | Owner D | `AUTH-OWNER-D` |
| evidence, platform, gaps, claims | Formal Register records | exact IDs and typed relations |
| field observations | Maintenance Inbox | non-authoritative intake only |

`OWNER_DEPENDS_ON` relations encode A→B→C→D consumption as B→A, C→B, and
D→C dependency edges. The validator proves both acyclicity and the presence of
each of these three required edges; deleting any transition has its own
targeted negative fixture. Capability rows
contain only applicability/support plus stable authority/owner IDs; they do not
copy algorithms, evidence results, platform prose, gap narrative, or claim
text.

## 8. Evidence, platform, and claim intersection

All accepted evidence records bind exact artifact, oracle, scope, dataset,
environment, OS class, architecture, and runtime-role fields.
`EVD-FORMAL-MAC` is the sole inherited record and has an exact
`VERIFIED_EQUIVALENCE_ARTIFACT_ONLY` relation from `ART-FORMAL-V080` to
`ART-FORMAL-V081`. Its source evidence must be accepted PASS evidence for the
exact source artifact with the same OS, architecture, and runtime role. The
validator rejects a missing equivalence relation and independently rejects a
change to any one of the four platform axes. No free-text `scope_key` parsing,
substring inference, or hard-coded row number establishes this binding.

Nine platform records bind artifact, OS class, architecture, runtime role, and
evidence ID. Positive claims require supported capability relations, accepted
PASS evidence for the same artifact, an exactly qualified platform, and no
open claim-blocking gap. Results are zero claim-intersection violations and
zero platform extrapolations. Five allowed/qualified boundary/readiness claims
are projected; three positive claims are withheld for candidate Linux,
candidate macOS, and candidate builder gaps. Six unresolved v1-blocking gaps
prevent any `READY_FOR_V1_0` claim, so the only readiness statement is
`NOT_READY_FOR_V1_0`.

## 9. Updated 12-gap ledger

| Gap | Stage 3B state | Stage 3 / v1 treatment |
| --- | --- | --- |
| GAP-001 temporary seam | `DEFERRED` | blocks Stage 3 overall adjudication; v1-blocking; remediation not authorized |
| GAP-002 builder identity rejection | `OPEN` | recorded, Stage 3B repair excluded; v1-blocking |
| GAP-003 native Linux not run | `OPEN` | recorded platform gap; v1-blocking |
| GAP-004 candidate macOS paths not run | `OPEN` | recorded platform gap; v1-blocking |
| GAP-005 current status/evidence drift | `RESOLVED` | bounded generated blocks |
| GAP-006 stale runtime identity view | `RESOLVED` | canonical manifest plus deterministic projection |
| GAP-007 unscoped platform claims | `RESOLVED` | exact artifact/OS/architecture/role bindings |
| GAP-008 release ref absent from transport | `ACCEPTED_LIMITATION` | exact external artifact reference; non-v1-blocking |
| GAP-009 legacy comparator gap | `ACCEPTED_LIMITATION` | remains `EVIDENCE_GAP`; claim-dependent and v1-blocking |
| GAP-010 Register/validator/snapshot absent | `RESOLVED` | implemented in Stage 3B |
| GAP-011 Inbox schema absent | `RESOLVED` | schema/template and boundary implemented |
| GAP-012 same version/different bytes | `ACCEPTED_LIMITATION` | exact artifact IDs resolve Register ambiguity; v1 version identity remains blocking |

The ledger has 5 resolved, 3 open, 3 accepted limitations, and 1 deferred gap.
Every row has explicit Stage 3 impact and v1-blocking classification.

## 10. Maintenance Inbox/Formal Register boundary

The Inbox is append-only observation intake. Its minimum schema is
`observation_id`, time, reporter, exact artifact ID, environment reference,
dataset/accession, local result, run-artifact reference, and triage state.
Observations may be incomplete, duplicate, or unverified; they are never Formal
Evidence and cannot change denominator, support, platform, claim, version, or
release status. Promotion requires a separately authorized maintenance
revision and creates new Formal Register records without overwriting the
observation. No daily runtime writer was added.

## 11. Validator, generator, fixtures, and regression results

The base-R tools use no R package dependency and no network access. SHA-256 is
obtained through the existing system `sha256sum` backend with a `shasum -a 256`
fallback. They are outside `software_tree_manifest.tsv` and daily production.

### 11.1 PI artifact-review findings and corrections

| Finding / root cause | Correction | Validation and targeted fixture |
| --- | --- | --- |
| Snapshot checker trusted most manifest values after checking only existence/content hash. | Every one of the current manifest's 24 fields is deterministically recomputed or exact-bound to canonical control, canonical bytes, accepted evidence, tool identity, PI decision, or final validation bytes. The accepted-evidence list is independently deduplicated and radix-sorted; the member path is the exact path inside the derived snapshot directory. | 24 table-driven syntax-valid semantic mutants, each rejected by its target `SNAPSHOT_FIELD_<FIELD>` code; report path/digest/size mutants also hit the corresponding semantic binding code. The original canonical-content-hash mutant is retained as the `SNAPSHOT_FIELD_CANONICAL_CONTENT_HASH` case. |
| Platform validation reliably covered artifact identity only; OS, architecture, and runtime role were implicit in prose-like scope values. | Evidence carries four explicit machine-readable axes. Platform rows must equal evidence on all axes. Artifact-only inheritance requires the typed equivalence edge and an accepted exact-source record with unchanged OS, architecture, and runtime role. | Independent cross-artifact, cross-OS, cross-architecture, and cross-runtime-role fixtures hit `PLATFORM_ARTIFACT_BINDING`, `PLATFORM_OS_BINDING`, `PLATFORM_ARCHITECTURE_BINDING`, and `PLATFORM_RUNTIME_ROLE_BINDING`. |
| Structural rules did not enforce raw-byte exclusions, record-specific participation/cardinality, all required Owner edges, or exclusion-axis uniqueness. | Raw bytes are checked before TSV parsing for invalid UTF-8, BOM, NUL, CR, other forbidden C0 controls, DEL, and final LF. Record-specific contracts cover capability authority/evidence, exclusion reason/authority, platform evidence, gap impacts, claim relations, evidence participation, and all Owner transitions. | Separate NUL/CR/C0/DEL/invalid-UTF-8/BOM fixtures; missing-relation and orphan-evidence fixtures; three Owner-edge deletion fixtures; duplicate `axis_key` fixture retaining seven rows and seven unique exclusion IDs. |
| The old harness counted any failure, could accept unrelated errors, and conflated a summary row with functional checks. | Every negative starts from a fresh copy that must first pass the real CLI validator. After one mutation, the harness requires nonzero exit, the target code, and no harness error, and records all observed failure codes. Manifest cases require their field-specific code; path/digest/size cases may additionally hit the corresponding semantic binding code. Categories and denominators are explicit. | Machine-readable results distinguish functional checks, positive cases, negative fixtures, assertions, and `OVERALL`; `OVERALL` is never counted as a functional check. |

### 11.2 Second PI review: final validation truth binding

The remaining root cause was that manifest report path/hash/size equality was
treated as sufficient evidence. `validation_result` was set to `PASS` from a
`final=TRUE` flag, creator searched only for two PASS rows, and the verifier did
not reconstruct the report from raw current inputs. Therefore an old complete
report, incomplete report, or forged PASS report could be self-consistently
rehashed into a manifest without proving current truth.

`register_functional_check_catalog()` in `scripts/register_lib.R` is now the
single machine-readable authority for the fixed 47 functional rows and order.
The same source owns the pure base-check computation, deterministic renderer,
report contract checker, creator gate, and read-only verifier. No report row,
manifest status, caller PASS, timestamp, PID, temporary path, duration, report
digest, or manifest digest is trusted as an input to expected report bytes.

The deterministic sequence is:

1. recompute 46 base checks from raw canonical/generated/current inputs;
2. render the prospective 47-row report with derived `OVERALL`;
3. build two temporary final-form snapshots bound to those prospective bytes;
4. require byte identity and full read-only semantic verification for both;
5. derive `SNAPSHOT_REPRODUCIBLE=PASS` only from that proof;
6. atomically publish the unique final report bytes;
7. derive manifest `validation_result` from the report contract result;
8. stage and semantically verify the third snapshot before atomic publication;
9. have the final read-only verifier independently re-run the proof and compare
   expected and actual report bytes, functional set/order/cardinality/results,
   canonical identity, manifest report binding, all manifest fields, member
   digests, and canonical hash.

The final report contains neither its own digest nor a manifest digest, so this
dependency order has no self-reference cycle.

New targeted fixtures are:

| Fixture | Required target code |
| --- | --- |
| complete prior-revision report with synchronized manifest digest/size | `VALIDATION_REPORT_EXPECTED_BYTES` |
| forged two-line PASS passed to creator | `VALIDATION_REPORT_FUNCTIONAL_SET` |
| missing required functional row | `VALIDATION_REPORT_FUNCTIONAL_SET` |
| extra syntactically legal FAIL row | `VALIDATION_REPORT_UNEXPECTED_ROWS` |
| duplicated `OVERALL` | `VALIDATION_REPORT_OVERALL_CARDINALITY` |
| missing `OVERALL` | `VALIDATION_REPORT_OVERALL_CARDINALITY` |

The stale-report fixture explicitly requires
`VALIDATION_REPORT_MANIFEST_DIGEST_BINDING` not to fail: the bytes and manifest
digest/size agree, and rejection is therefore semantic rather than a hash
mismatch. The creator fixture also proves that the official target directory
remains absent after rejection.

### 11.3 Exact validation arithmetic

| Category | Result |
| --- | --- |
| pre-snapshot final report | 47/47 functional checks PASS; `OVERALL` is a separate summary |
| final read-only validator | 90/90 functional checks PASS; `OVERALL` is a separate summary |
| positive test cases | 6/6 PASS |
| negative fixtures | 57/57 intercepted with target code |
| harness assertions | 436/436 PASS |
| manifest field mutants | 24/24 rejected by the expected field code |
| platform axis mutants | 4/4 rejected independently |
| generation | before/run 1/run 2 byte-identical PASS |
| independent temporary snapshot builds | 2/2 byte-identical PASS |
| current-source acceptance safety run | 177/177 PASS |
| Stage 2.10 Owner D safety run | 89/89 cases; 523/523 assertions PASS |

The 57 negative fixtures retain all original 51 missing-denominator,
duplicate owner/ID/cell, invalid reference, illegal combination, claim
overreach, prohibited READY claim, current-view drift, canonical-content drift,
and snapshot mutation coverage, plus the six final-report/creator cases above. Each result records validator exit status,
target failure code, every observed failure code, and assertion counts in
`validation/stage3b_register_test_results.tsv`.

The existing safety runs are not reinterpreted as new scientific, real-GEO, or
platform qualification evidence.

## 12. Current-view drift result

Four deterministic generated views and 12 bounded blocks across the six
authorized documents are byte-exact: 16/16 drift targets PASS. Root README
current status, platform, science summary, and evidence boundary are governed.
The software-tree identity document references the actual 15-row canonical
manifest and generated identity view rather than copying a stale table.
Documentation and test indices cover accepted Stage 2.1-2.10. Historical
CHANGELOG and validation reports remain unmodified and time-scoped.

Drift validation is invoked only by Register tooling/tests. It does not change
ordinary production execution.

## 13. Proposed snapshot and reproducible hash evidence

Canonical member paths are POSIX-relative and byte-sorted. The exact
LF-terminated digest table has columns `relative_path`, `sha256`, and
`size_bytes`. Its SHA-256, which is also the canonical content hash, is:

```text
5327770508afd8aa391049aa221b070b79d524cc1526834618b1771ee2350a69
```

The proposed immutable snapshot ID is:

```text
S3R-20260811-5327770508af
```

The third member digest table is 1,268 bytes and has the same SHA-256 as the
canonical content hash. The third snapshot manifest is 1,297 bytes with SHA-256
`8d6a19de1048b497fede332f6ba6d484fe89698adbdcd68667739b3ca5d64145`.
It binds schema/revision, both artifact IDs, review cutoff, the independently
derived sorted accepted-evidence IDs, canonical hash, member-digest
path/digest/size, generator/validator identity and version, final validation
path/digest/size, PI decision `AUTH-PI-STAGE3B`, and `PENDING_PI_REVIEW`.

Finalization has no hash cycle: (1) 46 base functional results are recomputed;
(2) the prospective report drives two byte-identical, semantically verified
temporary snapshots; (3) only that proof produces
`SNAPSHOT_REPRODUCIBLE=PASS`; (4) the unique 47-functional-row report plus one
derived `OVERALL` row is published once; (5) those exact 3,265 bytes hash to
`26d98ca3de39828b344041a60e56b8ce1118e46791da7bd153a310391db33267`;
(6) manifest `validation_result=PASS` is derived from the independently checked
report semantics; (7) a staged snapshot passes full semantic verification;
and (8) final read-only verification re-renders the report exact bytes and
rechecks all bindings without modifying any input or output.
Generated views, validation output, Inbox bytes, and snapshot manifests are
excluded from the canonical hash. The generator refuses snapshot overwrite.

The first snapshot remains `S3R-20260811-751135f002a1`, canonical hash
`751135f002a1234ffdb5387fdeff5c4c72fee6e3c7b3f8de5b29c2e426d84ccb`,
manifest SHA-256
`2907d7f3d4e9f2afc9dd463d7668f11da860b27083d9c28afcb1458031f59bc3`,
and status not accepted. The second snapshot remains
`S3R-20260811-7701759d1246`, canonical hash
`7701759d1246796c093e05f42f257f3272e2c98a9077754bf3627907000f576e`,
manifest SHA-256
`ffa82c92d6797ea0b1766ef0363e3f1252313870cc97d753a9a608b7f6d699be`,
and status not accepted. All four prior snapshot files retain their reviewed
bytes.

## 14. Start/end production-byte identity proof

The final audit reproduces the start identities:

| Production object | Start SHA-256 | End result |
| --- | --- | --- |
| `software_tree_manifest.tsv` | `a1c0f8052d501b8c5f42ccef4d294552553a0494ff079dd9c482ba5d12773838` | MATCH |
| `SOP_GEO_001_v0.8.1.R` | `259f34cfd60f5bc41eea02c81f6498cb3855a6b6929f0bb234ffa0c67e2cf2ff` | MATCH |
| all 14 `R/` modules | exact start hashes from manifest | 14/14 MATCH |
| total runtime components | exact start hashes from manifest | 15/15 MATCH |
| `VERSION` | `0.8.1` | MATCH |

HEAD remains the accepted commit because no commit is authorized. Its stored
tree remains `442d196cc1fed8c7500860841af19512220a0cce`; the intended Stage 3B work is
an uncommitted working-tree diff and untracked-file set.

## 15. Final uncommitted state and handoff

Final expected `git status --short --untracked-files=all` scope is six modified
tracked current-view files and the 34 new files enumerated in section 4.
Index changes are zero. No production runtime path is present in the diff.

```text
STAGE_3B_SECOND_BOUNDED_CORRECTION_IMPLEMENTED
STAGE_3B_FINAL_VALIDATION_REPORT_BINDING_REMEDIATION_PASS
STAGE_3B_PASS_SUBMITTED_FOR_PI_REVIEW
STAGE_3B_ACCEPTANCE_PENDING_PI
FIRST_AND_SECOND_PROPOSED_SNAPSHOTS_RETAINED_NOT_ACCEPTED
THIRD_PROPOSED_SNAPSHOT_PENDING_PI_REVIEW
TEMPORARY_MICROARRAY_SEAM_REMEDIATION_NOT_AUTHORIZED
STAGE_4_NOT_AUTHORIZED
COMMIT_NOT_AUTHORIZED
```
