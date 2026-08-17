# SOP-GEO-001 Stage 2.8 aggregate-consistency owner report

Date: 2026-08-11 (America/New_York)

Outcome: `STAGE_2_8_COMPLETE — AGGREGATE_CONSISTENCY_OWNER_REIMPLEMENTED`

## Start gate and authorization

The accepted start was branch
`stage/stage2.7-candidate-local-assessment-owner-reimplementation-1`, commit
`1e1a2ccf28a0fc9e97d5ae5355eb1f49b571816a`, tree
`197c5681c28766719444b67e18c21e965bc7004b`. Worktree, index and untracked
sets were empty; tags at HEAD, upstream and submodules were none. `VERSION`
was `0.8.1`, SHA-256
`aaf6721dc37c40b4233accfc081f25776ff3bd1d2a4b9d5cea760d1c2cf86665`.
The Stage 2.7 report SHA-256 was
`65e4d7479dbb2c2dc4d561ca878f2ae12e78ee7d68fed0349b0fec465e6fa54c`.

The S28-01 resolution addendum corrected the final Stage 2.7 runtime
composite to
`7368ac93835a524066beba0be3a05777d382757935fc804179dce21585d40501`;
the committed manifest matched. The start gate then passed Stage 2.7 at
16/16 cases and 48/48 assertions, Stage 2.6 at 78/78 cases and 228/228
assertions, and Stage 2.5 at 100/100 cases and 229/229 assertions. Numeric
tolerance was NONE.

The implementation branch is
`stage/stage2.8-aggregate-consistency-owner-reimplementation-1`. No network,
dependency/toolchain change, push, PR, merge, tag, release or VERSION change
occurred.

## Bounded denominator and readiness

The governed ledger is `tests/fixtures/stage2_8_owner_b_ledger.tsv`. Its 26/26
rows have exactly one classification and disposition.

| Classification | Count |
|---|---:|
| `OWNER_A_FACT_ADAPTER` | 3 |
| `OWNER_B_SET_FORMATION` | 3 |
| `OWNER_B_EQUIVALENCE_OR_COMPATIBILITY` | 1 |
| `OWNER_B_UNIT_CONSISTENCY` | 3 |
| `OWNER_B_MULTI_UNIT_OR_GSE_CONSISTENCY` | 1 |
| `OWNER_B_DIRECT_CONSUMER` | 3 |
| `DOWNSTREAM_AGGREGATE_RECOMPUTATION` | 2 |
| `OWNER_C_SELECTION_OR_RESOLUTION` | 7 |
| `REPORT_OR_TERMINAL_PROJECTION` | 2 |
| `FALSE_POSITIVE_OR_NONEXECUTABLE` | 1 |

| Disposition | Count |
|---|---:|
| `MOVE` | 7 |
| `KEEP` | 4 |
| `REWIRE` | 11 |
| `MECHANICALLY_SEPARATE_OWNER_C` | 2 |
| `COMPARE_ONLY` | 2 |

Readiness passed because candidate-local facts, aggregate admissibility and
route/source selection were separable without a new rule. Baseline aggregate
producer regions were PR-01 platform-set derivation at entrypoint lines
8109–8168; PR-02 singleton acceptance at 9879–9913; PR-03 set formation,
equivalence and outcome at 3450–3543; per-unit consumption at 10157–10189;
multi-unit scale consistency at 10191–10218; GSE-wide mapping completeness at
10230–10243; and local/GSE mapping compatibility at 10250–10277. The unused
legacy Stage 1 pairwise helper surface at baseline lines 3587–3613 has no
current production caller and remains compare-only for inherited contracts.

## Implemented Owner B contract

The isolated owner is `R/scientific_aggregate_consistency.R`, SHA-256
`2b904bcefb682f51b90b1f46d618e9ea45640739f95c0688cc7cbf1bd11403a9`,
with exactly two exported bindings:

* `derive_aggregate_consistency_fact(scope_identity, scope_kind, route,
  member_assessments, aggregate_evidence)`;
* `validate_aggregate_consistency_fact(aggregate_consistency_fact,
  scope_identity, scope_kind, route, member_assessments,
  aggregate_evidence)`.

The canonical 14-field immutable-by-contract output is `schema_id`,
`scope_identity`, `scope_kind`, `route`, `member_assessment_identities`,
`equivalence_groups`, `admissible_member_sets`, `outcome`,
`evidence_completeness`, `reasons`, `scientific_evidence`,
`reason_member_identities`, `upstream_fact_identities`, and `provenance`.
Upstream identities bind every carried Owner A assessment and the complete
aggregate evidence object by deterministic SHA-256 of R serialization.
Validation reconstructs the exact fact; downstream code does not assign to
its outcome or reasons.

The four private modes preserve existing meanings:

1. `platform_candidate_set`: PR-01 unique eligible-expression platform,
   explicitly unsupported companions, exact authoritative metadata-only
   platform, all-unsupported and unresolved set semantics;
2. `singleton_candidate_set`: PR-02 accepted or failed singleton semantics;
3. `supplementary_candidate_set`: PR-03 accepted local facts, exact matrix and
   four-field report-signature equivalence, non-equivalent ambiguity and no
   accepted source semantics for ordinary and expression-unit scopes;
4. `multi_unit_gse`: accepted per-unit sets, one independently validated
   scale, full GSE boundary-affix bijection and exact local/GSE projection
   compatibility.

Current canonical producer functions are in the owner at lines 144–213
(PR-01), 214–235 (PR-02), 237–313 (PR-03 equivalence/set outcome), 315–395
(multi-unit/GSE), and public derive/validate at lines 411 and 454. Entrypoint
adapters invoke the owner at lines 3538/3542 (ordinary and per-unit PR-03),
8165/8169 (PR-01), 9981/9985 (PR-02), and 10367/10371 (multi-unit/GSE).

## Rewiring and authority separation

The old nested PR-03 `equivalent` producer was deleted. The adapter now forms
the explicit Owner A fact set and aggregate evidence, consumes one Owner B
fact, and only then applies the unchanged source-identity key at entrypoint
line 3557 to choose a representative from an already-admissible equivalent
set. Candidate filename scores remain validation-completeness checks only and
do not determine scientific admissibility.

PR-01 platform status counting and metadata compatibility moved into Owner B.
The unchanged `standardized_counts_available` branch remains outside at line
8188. PR-02 now passes its immutable local assessment through a singleton
aggregate fact before the existing route adapter.

The old downstream GSE-wide projection completeness and local/GSE projection
conflict blocks were removed. Their exact outcomes and reasons are produced
once by the multi-unit/GSE Owner B mode. Downstream assignments of mapping
views are representation transport only. Scale and mapping owners remain
upstream and are not reimplemented by Owner B.

The single-producer audit finds one derive provider and one validate provider;
no nested PR-03 equivalence producer, downstream aggregate overwrite, old
global-projection outcome block or local-projection conflict block remains.
The owner contains no filesystem/network I/O, global write, lifecycle
condition, reporting, selected candidate/route/source, priority or fallback
state. It does not call Owner A derivation and does not mutate an Owner A fact;
it validates the exact Owner A schema/route, records its digest and consumes
its existing outcome.

Owner C remains outside: source-key representative selection, PR-02 over
PR-03 priority, the narrow incomplete-NCBI fallback, Series Matrix priority
handling and final route/source construction are unchanged entrypoint
adapters. Lifecycle/status/action/message/exit translation remains downstream
of Owner C.

## Validation and exact comparison

| Authority | Result | Evidence log SHA-256 |
|---|---|---|
| Stage 2.8 direct | 18/18 cases; 72/72 assertions; tolerance NONE | `8934e4508988942967d5fcd9265615f593df8598d607106c2ae70c5573709a7d` |
| Stage 2.7 direct | 16/16 cases; 48/48 assertions; tolerance NONE | `ebc119641b99c4d33d34a8adc49e84ae8409960dd9973593f0b36dfb699f7304` |
| Stage 2.6 direct | 78/78 cases; 228/228 assertions; tolerance NONE | `1ac72fe93f20efda7a41e11c59e84420efd3a580421f1a6c09ca13fe8af3f06d` |
| Stage 2.5 aggregate | 100/100 cases; 229/229 assertions | `eff84affae6d6c89981b352e2bc2d39c3b8016b2bdcd904d687828488bd9d699` |
| Stage 2.4 inherited | 71/71 cases; 172/172 assertions | proved inside Stage 2.5 aggregate |
| Stage 2.3 inherited | 40/40 conformance; 52/52 controlled | proved inside Stage 2.5 aggregate |
| Stage 2.2 inherited | 27/27 | proved directly and inside Stage 2.5 aggregate |
| Stage 2.1 inherited | 30/30 | proved inside Stage 2.5 aggregate |
| Stage 1 current source | 177/177 | `e7f1c4c9797e6d291bc16a4add3901731266bdc5a7b592da815eeeb4495fb8e2` |
| Offline real-GEO | 4/4 exact; tolerance NONE | `805753219947cc2b346d1b69130bed4cc45c2bf3cf1c91a7b66a95f8135fd45e` |

The exact Stage 2.7 commit was checked out into a detached external worktree
and executed with the same R toolchain. Baseline and final Stage 2.7 logs were
byte-identical by `cmp`, both with SHA-256
`ebc119641b99c4d33d34a8adc49e84ae8409960dd9973593f0b36dfb699f7304`.
Baseline and final Stage 2.6 logs were also byte-identical, both with SHA-256
`1ac72fe93f20efda7a41e11c59e84420efd3a580421f1a6c09ca13fe8af3f06d`.

Four candidates were regenerated offline from frozen local sources. The
strict comparator passed GSE325374/PR-01, GSE164073/PR-02,
GSE186775/PR-03 ordinary and GSE188397/PR-03 multi. Structure, source,
mapping, numeric values, integrity/scale consequences, annotation, collapse,
outputs, status, schema and claims were exact. Only already-authorized run
timestamp, run ID, duration, output-root and acquisition-log normalization was
used. Numeric tolerance was NONE and unauthorized observable deltas were zero.

The final runtime manifest SHA-256 is
`6fe3a1929d230c95b78f6d17db0102544c8d4918562c4362b60de77cc248df68`.
The entrypoint is 15,301 lines and has SHA-256
`1c7d83fa840480a47171ed3cbe70902fee4467c6e1080ba0dda2f46378b0906c`.
`VERSION` remains `0.8.1` with the accepted SHA-256.

## Git and later checkpoints

The test-first checkpoint is
`8b120fa14029922d940a87d3cc17cd22c0b1a336`; the implementation checkpoint is
`044226b56bc744eaacf43b891c6d604a25265c91`; and the structural-audit checkpoint
is `157de2d08c378e61a91504b06b230ac6661f80e8`. Against the
accepted Stage 2.7 baseline through the audit checkpoint, the bounded diff has
12 paths, 1,302 insertions and 195 deletions. The report-only checkpoint and
final clean identity are recorded in the external handoff response.

External logs, the detached baseline worktree and regenerated candidate batch
are outside the repository at
`/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.8-evidence.MJSTYMJb`.
No ZIP was created.

No Owner C or route-policy implementation occurred. Route/source priority,
narrow fallback, final admissible-source resolution and representative choice
remain assigned to the later Owner C checkpoint. Lifecycle/status/action/
message/exit translation remains outside all three scientific owners. No
Stage 2.9 work was started.
