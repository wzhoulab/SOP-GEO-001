# SOP-GEO-001 Stage 2.7 candidate-local assessment owner report

Date: 2026-08-11 (America/New_York)

Outcome: `STAGE_2_7_COMPLETE — CANDIDATE_LOCAL_ASSESSMENT_OWNER_REIMPLEMENTED`

## Start gate and scope

The accepted start was branch
`stage/stage2.6-scale-authority-owner-reimplementation-1`, commit
`42fa94edcff4df1e025a3fd72d061ce6d3a34e72`, tree
`b47d3100bb227159466475b8915f710ed02d50be`. Worktree, index and untracked
sets were empty; tags at HEAD, upstream and submodules were none. `VERSION`
was `0.8.1`, SHA-256
`aaf6721dc37c40b4233accfc081f25776ff3bd1d2a4b9d5cea760d1c2cf86665`.
The runtime manifest SHA-256 was the required
`83693f53e4f7d454d62e6f51d7e33df9c2d67f785288a96bc1a041ccfb366a46`.
The exact Stage 2.6 gate passed 78/78 cases and 228/228 assertions with
numeric tolerance NONE; its log SHA-256 was
`1ac72fe93f20efda7a41e11c59e84420efd3a580421f1a6c09ca13fe8af3f06d`.

The implementation branch is
`stage/stage2.7-candidate-local-assessment-owner-reimplementation-1`.
No network, dependency/toolchain change, push, PR, merge, tag, release or
VERSION change occurred.

## Bounded denominator and readiness

The governed ledger is
`tests/fixtures/stage2_7_owner_a_ledger.tsv`. Its 18/18 rows have exactly one
classification and disposition.

| Classification | Count |
|---|---:|
| `UPSTREAM_EVIDENCE_ADAPTER` | 5 |
| `OWNER_A_DERIVATION` | 4 |
| `OWNER_A_DIRECT_CONSUMER` | 2 |
| `DOWNSTREAM_RECOMPUTATION` | 1 |
| `OWNER_B_OR_LATER` | 4 |
| `REPORT_OR_TERMINAL_PROJECTION` | 2 |

| Disposition | Count |
|---|---:|
| `MOVE` | 4 |
| `KEEP` | 6 |
| `REWIRE` | 7 |
| `DELETE_DUPLICATE` | 1 |

The bounded meanings were separable without a new scientific rule. Baseline
producer regions were PR-01 platform eligibility at entrypoint lines
6474–6824 and final scale sufficiency at 12674–12681; PR-02 raw/high minimum
at 9858–9883; PR-03 local minimum at 9277–9304; and the PR-03 authoritative
coverage overwrite at 10357–10415. Candidate selection, equivalence,
multi-unit/GSE scale consistency, route/source priority and lifecycle
translation were separable later-owner consumers.

## Implemented Owner A contract

The isolated owner is `R/scientific_candidate_assessment.R` with exactly two
exported bindings:

* `derive_candidate_local_assessment(candidate_identity, context_identity,
  route, parsed_candidate, mapping_fact, integrity_fact, scale_fact,
  scale_evidence_bundle, route_evidence)`;
* `validate_candidate_local_assessment(assessment, candidate_identity,
  context_identity, route, parsed_candidate, mapping_fact, integrity_fact,
  scale_fact, scale_evidence_bundle, route_evidence)`.

The canonical 11-field immutable-by-contract output is:
`schema_id`, `candidate_identity`, `context_identity`, `route`, `outcome`,
`evidence_completeness`, `reasons`, `upstream_fact_identities`,
`route_source_evidence_identity`, `scientific_evidence`, and `provenance`.
Upstream identities bind parsed-candidate, mapping, integrity, scale and scale
evidence objects by deterministic SHA-256 of R serialization. Provenance binds
the complete input, decision and fact payload. Validation recomputes the exact
fact; no consumer assigns to outcome or reasons.

The four private scientific modes preserve existing vocabulary and rules:
PR-01 `platform_assay`, PR-01 `scale_minimum`, PR-02
`raw_counts_minimum`, and PR-03 `supplementary_minimum`. Current producer/call
locations are owner derive/validate at lines 355 and 397; PR-01 platform
adapter at entrypoint lines 6495/6507 and scale-minimum call at 12683; PR-02
calls at 9888/9898; and PR-03 assessment at 9291 with upstream coverage fact
at 9263.

The old PR-02 and PR-03 inline reason accumulators were removed. The PR-03
coverage block no longer changes `valid`, clears `parsed`, or overwrites report
status/reason; coverage enters the one assessment construction and its already
decided evidence is projected in legacy column order. Platform and terminal
adapters translate immutable facts without independently deciding validity.

Static and direct tests prove one derive provider and one validate provider;
all frozen reason literals reside in Owner A except the upstream PR-03 coverage
fact explanation; no downstream assessment overwrite exists. The owner has no
filesystem/network I/O, global writes, selected candidate/route/source input,
candidate-set comparison, multi-unit aggregation, route policy or terminal
constructor.

## Validation and exact comparison

| Authority | Result | Evidence log SHA-256 |
|---|---|---|
| Stage 2.7 direct | 16/16 cases; 48/48 assertions; tolerance NONE | `ebc119641b99c4d33d34a8adc49e84ae8409960dd9973593f0b36dfb699f7304` |
| Stage 2.6 direct | 78/78 cases; 228/228 assertions; tolerance NONE | `1ac72fe93f20efda7a41e11c59e84420efd3a580421f1a6c09ca13fe8af3f06d` |
| Stage 2.5 aggregate | 100/100 cases; 229/229 assertions | `eff84affae6d6c89981b352e2bc2d39c3b8016b2bdcd904d687828488bd9d699` |
| Stage 2.4 inherited | 71/71 cases; 172/172 assertions | proved inside Stage 2.5 aggregate |
| Stage 2.3 inherited | 40/40 conformance; 52/52 controlled | proved inside Stage 2.5 aggregate |
| Stage 2.2 inherited | 27/27 | proved inside Stage 2.5 aggregate |
| Stage 2.1 inherited | 30/30 | proved inside Stage 2.5 aggregate |
| Stage 1 current source | 177/177 | `b0619fb8e3fcf5d20a35f418354fab3cc7f17ae52edcd5f66cae188fac5cbdad` |
| Offline real-GEO | 4/4 exact; tolerance NONE | `3e883add02c3867dd414e5db9c649eca815f39ce326c330d921ca48dc98bedc9` |

The exact Stage 2.6 commit was checked out into a detached external temporary
worktree and executed with the same R toolchain. Baseline and final Stage 2.6
logs were byte-identical by `cmp` and both had the accepted SHA-256
`1ac72fe93f20efda7a41e11c59e84420efd3a580421f1a6c09ca13fe8af3f06d`.

Four candidates were regenerated offline from the frozen local sources. The
strict comparator passed GSE325374/PR-01, GSE164073/PR-02,
GSE186775/PR-03 ordinary and GSE188397/PR-03 multi. Structure, source,
mapping, numeric values, integrity/scale consequences, annotation, collapse,
outputs, status, schema and claims were exact. Numeric tolerance was NONE and
unauthorized observable deltas were zero. The final runtime manifest SHA-256
is `7368ac93835a524066beba0be3a05777d382757935fc804179dce21585d40501`.

## Git and later checkpoints

The test-first checkpoint is
`f1c578d7aeda4f0a7a91ae1e9cc6e109ec8f7604`; the implementation checkpoint is
`d4eb85f2c1b5232957d01609d4bb6da001e41441`. Against the accepted baseline,
the implementation checkpoint has 13 paths, 894 insertions and 188 deletions.
The report-only checkpoint and final clean identity are recorded in the
external handoff response.

No Owner B or Owner C implementation occurred. Candidate ranking, winner and
tie selection, equivalent-candidate comparison, per-unit candidate-set
selection and multi-unit/GSE consistency remain assigned to the later Owner B
checkpoint. Route/source priority, narrow fallback and final source resolution
remain assigned to the later Owner C checkpoint. Lifecycle/status/action/
message/exit translation remains outside all three scientific owners.
