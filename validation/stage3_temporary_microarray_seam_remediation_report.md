# SOP-GEO-001 Stage 3 Temporary Microarray Seam Remediation Report

Date: corrected 2026-08-12  
Status: bounded correction implemented and resubmitted for PI artifact review  
Version: `0.8.1`

## Revision history

| Revision | Review state | Report identity |
|---|---|---|
| Initial remediation | returned by PI; behavior equivalence not established | SHA-256 `af600adde6d840d851101e6bb486b8cd12fec3fa4706f9b93aa0d883d243f34c`, 12,404 bytes |
| Bounded correction | current; acceptance pending PI review | this file; identity recorded by the corrected review package |

The PI found that the initial remediation incorrectly limited the accepted
`multiple objects + standardized counts available -> NULL` boundary to an
Owner B `accepted` outcome. It also found that the source identity validator
did not prove each member's exact Owner A-to-source binding, and that the first
machine result repeated harness target labels as observed failure codes. This
revision corrects those findings without changing Register bytes, public
schemas, public reason vocabulary, or terminal policy.

## Authority and accepted start point

The governing PI decision withdrew the earlier Stage 3C/Stage 3D naming and
authorized only the behavior-preserving repair of the temporary microarray
selection seam. It did not authorize a Register revision, commit, Stage 3
closeout, Stage 4, push, tag, or release.

The start gate independently reproduced the accepted Stage 3B checkpoint:

| Identity | Accepted value |
|---|---|
| Branch | `stage/stage3b-canonical-register-implementation-1` |
| HEAD | `377ab3e7cd9592933b25a790f1944f3d5422a39d` |
| Tree | `19ed319b56e6d6c3ad29cebd784732114996e31a` |
| Parent | `20b2a6e640b9900f95e054e9a8cbdedfc03bcfe3` |
| Commit message | `feat(register): implement accepted Stage 3B canonical register` |
| VERSION | `0.8.1` |
| Runtime composite | `a1c0f8052d501b8c5f42ccef4d294552553a0494ff079dd9c482ba5d12773838` |
| Accepted bundle SHA-256 | `56a462574e806551279a752d8dbd632556d82bcbd2849300a98a88202f367862` |
| Accepted bundle size | 1,794,355 bytes |

The bundle sidecar, `git bundle verify`, and `git bundle list-heads` passed.
The accepted worktree, index, and untracked set were empty. All 15 runtime
component hashes matched the manifest. No withdrawn Stage 3C or Stage 3D
branch existed, and no terminated-task commit or working-tree content was
found.

The Stage 3A reconnaissance report SHA-256 was independently confirmed as
`39bfdb36ec3dba241f0f9938df7a5081242df71c7a55309cbaedc9f6d5855cdb`.
The accepted Stage 3B implementation report remained
`45bb062ed63a7de10dca150e5d322f40b0576e40c9e83dc02aa3bc99067ea483`.
The accepted final Register validation report remained 3,265 bytes with
SHA-256 `26d98ca3de39828b344041a60e56b8ce1118e46791da7bd153a310391db33267`.

After the gate, exactly one branch was created from the accepted commit:
`stage/stage3-temporary-microarray-seam-remediation-1`.

Before this bounded correction, the current eight-file payload was compared
path-by-path, size-by-size, SHA-256-by-SHA-256, and byte-by-byte with the first
review archive
`SOP-GEO-001_Stage3_temporary_microarray_seam_review_delta_20260811.tar.gz`
(SHA-256 `3da8ded2de889607cc6e084bdb45a67e8c4faa49e1b51859e73f27bd20997001`).
All 8 files / 935,325 bytes matched. The prior archive was not overwritten.

## Baseline reproduction before modification

All required non-network baselines reproduced before any source edit:

| Suite | Cases | Assertions/result |
|---|---:|---:|
| Stage 2.7 Owner A direct | 16/16 | 48/48 |
| Stage 2.8 Owner B direct | 18/18 | 72/72 |
| Stage 2.9 Owner C direct | 50/50 | 200/200 |
| Stage 2.10 Owner D | 89/89 | 523/523 |
| Current engineering | 48/48 | PASS |
| Current scientific/reporting | 25/25 | PASS |
| Frozen strict real-GEO comparator | 4/4 | `NUMERIC_TOLERANCE: NONE` |
| Stage 3B Register positive validator | 90/90 | PASS |

The four accepted comparator identities were `GSE325374`/PR-01,
`GSE164073`/PR-02, `GSE186775`/PR-03 ordinary, and `GSE188397`/PR-03 multi.
Only the existing frozen local inputs were used; there was no GEO download,
source refresh, package installation, or network access.

## Root cause and responsibility repair

The production-reachable seam was `choose_geo_object()` plus its tightly
coupled Series Matrix screening/report projection. Before this change the
adapter built Owner A and Owner B facts, but then independently:

1. converted `standardized_counts_available` into a direct PR-01 suppression;
2. selected a member directly from Owner B `admissible_member_sets`; and
3. passed only the selected object or `NULL` downstream, so Owner C could not
   adjudicate the complete PR-01 set.

This was the frozen `MIXED_RESPONSIBILITY` /
`OWNER_AUTHORITY_CONTRADICTION` classified as `GAP-001`.

The repaired control flow is:

```text
valid GEO object enumeration and stable identity
  -> one immutable Owner A fact per complete PR-01 candidate
  -> one immutable Owner B fact over the complete candidate set
  -> PR-01 validation plus PR-02 availability observations
  -> validated immutable Owner C directive
  -> final fact when Owner C authorizes PR-01 finalization
  -> exact selected-member identity lookup in the original object list
  -> mechanical A/B/C report projection and unchanged consumers
```

Mechanics remain in the adapter: valid-object enumeration, stable identity,
object lookup, logging, and fact projection. Owner A remains the sole
candidate-local authority. Owner B remains the sole complete-set aggregate
authority. Owner C now exclusively owns standardized-count priority and the
final PR-01 member selection. For every multi-candidate set with standardized
counts available, regardless of whether Owner B says `accepted`, `unresolved`,
or `explicitly_unsupported_nonexpression`, Owner C emits the existing
validated `EVALUATE_PR02` / `authorized_route=PR-02` / `pending` directive.
The adapter mechanically consumes that action, emits the accepted log message,
and returns `NULL`; it does not reread availability or Owner B outcome. When
standardized counts are unavailable, Owner C emits `FINALIZE`, after which the
adapter either maps the exact selected identity or preserves the accepted
review/error boundary.

## Owner C extension

The frozen public Owner C API, directive schema, fact schema, policy ID,
reason vocabulary, and public function signatures were sufficient and were
not changed. The module received only private validation and decision helpers:

- exactly one PR-01 candidate-set Owner B context;
- exact Owner A coverage of Owner B members;
- complete and unique source/candidate identities;
- at the primary seam, exact per-member equality across Owner B member,
  bound Owner A context, Owner A candidate identity, source-record candidate
  identity, and the adapter's original-object identity table;
- standardized-count priority for multiple PR-01 candidates; and
- selection only through the canonical Owner C directive/fact derivation.

No filesystem, network, logging, global-write, or terminal behavior was added
to Owner C. The A-to-B binding order is built from Owner B's canonical member
order, so reversed adapter input cannot change the scientific outcome.

The report projection now requires exact Owner B and Owner C facts, validates
the selected identity against both, and projects the existing priority,
availability, evaluation, admissibility, and selection facts. It does not
recompute any of them.

## Targeted validation

`tests/run_stage3_temporary_microarray_seam_tests.R` dynamically constructs
all fixtures in temporary storage. The machine-readable result is
`validation/stage3_temporary_microarray_seam_test_results.tsv`.

Result: 25/25 cases and 75 assertions passed. Categories are positive cases,
negative fixtures, structural assertions, behavior-equivalence comparisons,
and an `OVERALL` summary.

The three standardized-available cases execute both the exact accepted `HEAD`
runtime and the current runtime on the same in-memory objects and directly
compare the NULL boundary and selected identity:

- multi accepted + standardized TRUE -> `NULL` in both;
- multi unresolved + standardized TRUE -> `NULL` in both; and
- all unsupported + standardized TRUE -> `NULL` in both.

The two standardized-unavailable cases likewise execute both runtimes and
compare rejection boundary, condition class, and complete condition message:

- multi unresolved + standardized FALSE -> the same scientific-review stop;
- all unsupported + standardized FALSE -> the same error stop.

Negative rows no longer claim that a harness label is an observed production
code. The TSV separately records `target_condition_id`, actual condition
classes, actual condition-carried reason codes, complete invalidity reasons,
actual message, whether rejection occurred, and whether the target matched.
No new production reason code was created. In particular, the swapped-source
fixture preserves both members, all Owner A/B facts, and every set membership,
but reverses only the two source `candidate_identity` values. Owner C rejects
it before directive generation with:

| Field | Actual value |
|---|---|
| Target label | `PR01_SOURCE_OWNER_A_IDENTITY_MISMATCH` |
| Condition class | `sop_geo_route_source_resolution_invalidity / error / condition` |
| Production reason codes | `NONE` |
| Invalidity reason | `PR-01 source candidate identities do not match their bound Owner A candidate identities.` |
| Condition message | same exact invalidity reason |

All other negative rows retain their complete actual classes, reasons, and
messages in the machine-readable TSV; none is replaced by the target label.

The suite additionally proves: single-object passthrough; unique admissible
multi-object selection; existing PR-02 priority; complete candidate identity
visibility at Owner C; one Owner A binding per member; one complete Owner B
fact; exact identity-to-original-object mapping; candidate-order invariance;
mechanical report projection; no dead duplicate adapter authority; Owner C
purity; and byte preservation of `should_probe_ncbi_rnaseq_links()` plus its
accepted discovery contract test block.

## Final regressions and behavior equivalence

| Suite | Final result |
|---|---:|
| Stage 3 targeted seam | 25/25 cases, 75 assertions |
| Stage 2.7 Owner A | 16/16 cases, 48/48 assertions |
| Stage 2.8 Owner B | 18/18 cases, 72/72 assertions |
| Stage 2.9 Owner C | 50/50 cases, 200/200 assertions |
| Stage 2.10 Owner D | 89/89 cases, 523/523 assertions |
| Current engineering | 48/48 |
| Current scientific/reporting | 25/25 |
| Frozen strict real-GEO comparator | 4/4 exact |

The 4/4 comparator passed with `NUMERIC_TOLERANCE: NONE`. It verified exact
source, route, selected identity, mapping, numeric matrix, scale, annotation,
collapse, reports, schema, status, action, reason, and normalized user-visible
messages. Only the comparator's already accepted timestamp, run-ID, duration,
output-root, and acquisition-log normalizations were used. The current runtime
identity in all four candidate outputs was
`SOP_GEO_SOFTWARE_TREE_SHA256_V1:49d3bcc2e60a1933cb477e9bb3b6c8904e162a34674cbcfb54a63e7544ae3f2b`.

The existing output column contracts remained exact in the current engineering
and scientific/reporting suites. No production output schema, terminal status,
terminal action, scientific reason code, fallback, technology-classification
criterion, or stop policy was added. `git diff --check` passed.

## Runtime identity

The final runtime manifest matches all 15 component bytes. The new composite
is the SHA-256 of the exact manifest bytes:

`49d3bcc2e60a1933cb477e9bb3b6c8904e162a34674cbcfb54a63e7544ae3f2b`

Only these production bytes changed:

| Component | Start SHA-256 | End SHA-256 |
|---|---|---|
| `SOP_GEO_001_v0.8.1.R` | `259f34cfd60f5bc41eea02c81f6498cb3855a6b6929f0bb234ffa0c67e2cf2ff` | `b68d496bd64a5fc40e2f124b6d990d962f0d0798da1224264d017303a69b7fe2` |
| `R/scientific_route_source_resolution.R` | `bdd621b8cc70a06bc400660f488c8a8775e32e73e2754b35c354aa8bc53388a9` | `94545c2b173766c6cd873d44044c26492c1eabdd4c8aaeff34e961011bbbd2fa` |

The other 13 runtime files are start/end byte-identical. `VERSION` remains
`0.8.1`. `should_probe_ncbi_rnaseq_links()` is start/end byte-identical.

## Register boundary and expected transient drift

No file under `register/`, no generated Register view, no Stage 3B report, and
no snapshot was modified. A full start/end digest inventory was byte-identical.
The three retained snapshots remain:

| Snapshot | Canonical hash | Manifest SHA-256 | Status under PI authority |
|---|---|---|---|
| `S3R-20260811-751135f002a1` | `751135f002a1234ffdb5387fdeff5c4c72fee6e3c7b3f8de5b29c2e426d84ccb` | `2907d7f3d4e9f2afc9dd463d7668f11da860b27083d9c28afcb1458031f59bc3` | retained, not accepted |
| `S3R-20260811-7701759d1246` | `7701759d1246796c093e05f42f257f3272e2c98a9077754bf3627907000f576e` | `ffa82c92d6797ea0b1766ef0363e3f1252313870cc97d753a9a608b7f6d699be` | retained, not accepted |
| `S3R-20260811-5327770508af` | `5327770508afd8aa391049aa221b070b79d524cc1526834618b1771ee2350a69` | `8d6a19de1048b497fede332f6ba6d484fe89698adbdcd68667739b3ca5d64145` | accepted as reviewed bytes |

The post-change read-only Register validator correctly exited 1 rather than
rewriting accepted history. Canonical presence, UTF-8, schemas, 205 unique IDs,
29 capabilities, 7 exclusions, references, Owner edges, claims, canonical
content hash, member digests, and manifest parsing all remained PASS. Runtime
identity drift produced these actual failure rows:

- `GENERATED_CURRENT_DRIFT`
- `SNAPSHOT_REPRODUCIBLE`
- `VALIDATION_REPORT_REPROOF`
- `VALIDATION_REPORT_EXPECTED_BYTES`
- `SNAPSHOT_FIELD_VALIDATION_RESULT`
- `SNAPSHOT_FIELD_VALIDATION_REPORT_SHA256`
- `SNAPSHOT_FIELD_VALIDATION_REPORT_SIZE_BYTES`
- `OVERALL`

The complete raw validator log is 7,329 bytes with SHA-256
`9c6514f45aa3c7837429ab32e085ed45d12782c083a59781cd0557235b7d33f8`.
The corrected review package contains that exact log, its exit status, digest,
size, and complete extracted failure-code set; it does not substitute an
expected-code list.

This is `EXPECTED_TRANSIENT_REGISTER_DRIFT_PENDING_PI_REVIEW`; it is not a
canonical corruption and was not repaired in this authorization. `GAP-001`
therefore remains unchanged in the accepted Register and is not declared
resolved by this report.

## Changed-file inventory

The complete repository diff is bounded to five modified tracked files and
three new untracked files:

| Status | Path |
|---|---|
| M | `SOP_GEO_001_v0.8.1.R` |
| M | `R/scientific_route_source_resolution.R` |
| M | `software_tree_manifest.tsv` |
| M | `tests/run_stage2_9_contract_tests.R` |
| M | `tests/run_current_engineering_contract_tests.R` |
| new | `tests/run_stage3_temporary_microarray_seam_tests.R` |
| new | `validation/stage3_temporary_microarray_seam_test_results.tsv` |
| new | `validation/stage3_temporary_microarray_seam_remediation_report.md` |

The index remains empty. No commit, Register refresh, snapshot generation,
release construction, or network action was performed.

## Review state

```text
STAGE_3_SEAM_REMEDIATION_CORRECTION_IMPLEMENTED
OWNER_C_AUTHORITY_REPAIR_RESUBMITTED_FOR_PI_REVIEW
BEHAVIOR_EQUIVALENCE_RESUBMITTED_FOR_PI_REVIEW
GAP_001_IMPLEMENTATION_REMEDIATION_PENDING_PI_REVIEW

REGISTER_NOT_MODIFIED
STAGE_3_OVERALL_NOT_YET_CLOSED
COMMIT_NOT_AUTHORIZED
FURTHER_ACTION_REQUIRES_PI_REVIEW
```
