# SOP-GEO-001 Stage 2.9 immutable route/source-resolution Owner C report

Date: 2026-08-11 (America/New_York)

Implementation outcome: `STAGE_2_9_R1_COMPLETE — IMMUTABLE_ROUTE_SOURCE_RESOLUTION_OWNER_C_REIMPLEMENTED`

This report records the R1 implementation checkpoint. It does not describe
Stage 2.9 as decision-layer accepted and does not begin Stage 2.10 or a
lifecycle/terminal-owner checkpoint.

## 1. Start gate and baseline reproduction

The start gate was evaluated before branch creation and passed exactly:

| Item | Required and observed value |
|---|---|
| Branch | `stage/stage2.8-aggregate-consistency-owner-reimplementation-1` |
| HEAD | `d4733e67810cc8c3070ef0b74732d82984ecb5a1` |
| Tree | `78c7748104fdcd45d63f809d7fe76403ef80b359` |
| VERSION | `0.8.1` |
| VERSION SHA-256 | `aaf6721dc37c40b4233accfc081f25776ff3bd1d2a4b9d5cea760d1c2cf86665` |
| Stage 2.8 report SHA-256 | `67385428a34319f8f949250bf7dedd662a6226df9994ec53a93205fd74046b2c` |
| Runtime composite | `6fe3a1929d230c95b78f6d17db0102544c8d4918562c4362b60de77cc248df68` |
| Worktree/index/untracked | clean / clean / none |
| Tags at HEAD / upstream / submodules | none / none / none |

The runtime-composite algorithm is SHA-256 over the canonical LF-terminated
bytes of `software_tree_manifest.tsv`. The manifest is ordered by
`relative_posix_path`; each data row is the tab-separated path, role and
SHA-256 of that exact runtime component. The accepted start manifest was:

| Order | Component | Role | SHA-256 |
|---:|---|---|---|
| 1 | `R/canonical_gsm_identity.R` | R_MODULE | `753fc2c07f912dfe25abd0ab72aa1bbc8c8d97919552126fb868a9e8dbe7a832` |
| 2 | `R/cli_contract.R` | R_MODULE | `d5c64a3e02547ae270374108b650e2767290ac6fafdf59734650a087fa8cd075` |
| 3 | `R/machine_contract.R` | R_MODULE | `a6f84b3f25c22d8fe627dffbdd6d3033b0f793cd585358bbe23a0bae5d69b8a0` |
| 4 | `R/machine_records.R` | R_MODULE | `9b233d775cb5b15cff1b8e6830708eaeb22a38c4758941b6289ed39cc94f2465` |
| 5 | `R/machine_records_io.R` | R_MODULE | `ece1f059b2e5c9a5aa4b2d0b11e43f01ce530ee06eb8c1f21b212444347164d0` |
| 6 | `R/scientific_aggregate_consistency.R` | R_MODULE | `2b904bcefb682f51b90b1f46d618e9ea45640739f95c0688cc7cbf1bd11403a9` |
| 7 | `R/scientific_candidate_assessment.R` | R_MODULE | `339723c66446510f03eaf43efd9b6a201794b0906ccf2c551ba975d5f6de9f35` |
| 8 | `R/scientific_gsm_mapping.R` | R_MODULE | `a712c5eaa984c194feae55abb6c71534120a1ec2f439a6bfdea97a76e3a12e3a` |
| 9 | `R/scientific_matrix_integrity.R` | R_MODULE | `911b69658e2916d3a40e78506c265828f6f0c5f8a5cef502fc373ad6c7a156c4` |
| 10 | `R/scientific_population_units.R` | R_MODULE | `59c31ee50cca03e58e2c9c9e1a82e9a322357c4e7eb057fdbe1311a5904024c0` |
| 11 | `R/scientific_scale_authority.R` | R_MODULE | `dab4a49f0744d25ee019f60b97f2f9a592f29956082d6ab9e86098a94647f845` |
| 12 | `R/terminal_contract.R` | R_MODULE | `6b462f635426e8ceb650d3106f25319316eb8bd014d624a30a027c992ef81ce7` |
| 13 | `SOP_GEO_001_v0.8.1.R` | R_ENTRYPOINT | `1c7d83fa840480a47171ed3cbe70902fee4467c6e1080ba0dda2f46378b0906c` |

Before production modification, the accepted Stage 2.9 baseline was
reproduced: Stage 2.8 18/18 and 72/72; Stage 2.7 16/16 and 48/48; Stage 2.6
78/78 and 228/228; Stage 2.5 100/100 and 229/229; current-source 177/177;
current engineering 48/48; scientific/reporting 25/25; and all four frozen
offline real-GEO comparisons. Numeric tolerance was NONE.

After the gate passed, the implementation branch was created exactly as
`stage/stage2.9-route-source-resolution-owner-reimplementation-1`.

## 2. Accepted reconciliation contract and ledger closure

The accepted RC-01 through RC-07 reconciliation contract was implemented
without reopening policy. The governed ledger is
`tests/fixtures/stage2_9_owner_c_ledger.tsv`, SHA-256
`3f629adab7d139661023dfdb9a57e65a113e5f141bb754b9b243a6b192b964a7`.
All 32/32 rows have one disposition and no uncertainty:

| Disposition | Closed rows |
|---|---:|
| `MOVE_TO_OWNER_C` | 12 |
| `KEEP_OUTSIDE_OWNER_C` | 6 |
| `REWIRE_TO_OWNER_C_FACT` | 7 |
| `REMOVE_DUPLICATE_RECOMPUTATION` | 1 |
| `MECHANICALLY_SEPARATE_TERMINAL_PROJECTION` | 5 |
| `COMPARE_ONLY` | 1 |

The 12 scientific responsibilities now owned by Owner C are evaluation
authorization, PR-02/PR-03 and Series Matrix priority, narrow fallback,
representative ordering/selection, final route and source construction,
blocked/selected scientific reason production and selected-source provenance.
The six kept mechanics remain acquisition/parsing/cache mechanics or
downstream I/O. All seven consumers use the immutable fact; the downstream
`stage1_route`/`stage1_source_id` switch recomputation was removed. Five
terminal/reporting projections remain mechanical consumers and the unused
legacy Stage 1 oracle remains compare-only.

## 3. Canonical module, APIs and policy

The canonical owner is `R/scientific_route_source_resolution.R` (861 lines),
SHA-256
`bdd621b8cc70a06bc400660f488c8a8775e32e73e2754b35c354aa8bc53388a9`.
Its isolated loader exports exactly four public functions:

```r
derive_route_source_evaluation_directive(
  scope_identity, technology, phase, owner_a_contexts, owner_b_contexts,
  route_observations, source_identity_records, evaluation_history,
  ordering_context
)

validate_route_source_evaluation_directive(
  route_source_evaluation_directive, scope_identity, technology, phase,
  owner_a_contexts, owner_b_contexts, route_observations,
  source_identity_records, evaluation_history, ordering_context
)

derive_route_source_resolution_fact(
  scope_identity, technology, phase, owner_a_contexts, owner_b_contexts,
  route_observations, source_identity_records, evaluation_history,
  ordering_context
)

validate_route_source_resolution_fact(
  route_source_resolution_fact, scope_identity, technology, phase,
  owner_a_contexts, owner_b_contexts, route_observations,
  source_identity_records, evaluation_history, ordering_context
)
```

The literal policy is `SOP_GEO_ROUTE_SOURCE_POLICY_V1`. Phases are `INITIAL`,
`POST_PR02`, `POST_PR03`; directive actions are `EVALUATE_PR02`,
`EVALUATE_PR03`, `FINALIZE`. Only
`derive_route_source_resolution_fact()` constructs a final Owner C fact.

## 4. Exact schemas and canonicalization

Every digest is lowercase SHA-256 of
`serialize(object, connection = NULL, ascii = FALSE, version = 3)`. The
validator reconstructs the expected directive or fact and requires
`identical()`.

### Evaluation directive

The directive has exactly these 16 ordered fields:

| # | Field | Type and rule |
|---:|---|---|
| 1 | `schema_id` | character scalar; `SOP_GEO_ROUTE_SOURCE_EVALUATION_DIRECTIVE_V1` |
| 2 | `policy_id` | character scalar; frozen policy ID |
| 3 | `scope_identity` | nonempty character scalar |
| 4 | `phase` | character scalar in the three frozen phases |
| 5 | `directive_sequence` | positive integer; contiguous history + 1 |
| 6 | `action` | character scalar in the three frozen actions |
| 7 | `authorized_route` | `PR-02` or `PR-03`; `NA_character_` only for `FINALIZE` |
| 8 | `finalization_authorized` | logical scalar; true iff action is `FINALIZE` |
| 9 | `provisional_outcome` | character scalar: `pending`, `selected`, or `blocked` |
| 10 | `reason_codes` | ordered character vector; may be empty |
| 11 | `consumed_observation_ids` | ordered character vector, preserving observation order |
| 12 | `owner_a_fact_identities` | named character SHA-256 vector, binding IDs radix-sorted |
| 13 | `owner_b_fact_identities` | named character SHA-256 vector, binding IDs radix-sorted |
| 14 | `input_digest` | lowercase SHA-256 scalar |
| 15 | `policy_digest` | lowercase SHA-256 scalar |
| 16 | `directive_digest` | lowercase SHA-256 scalar over the first 15 fields |

### Final Owner C fact

The final fact has exactly these 15 ordered top-level fields:

| # | Field | Type and rule |
|---:|---|---|
| 1 | `schema_id` | character scalar; `SOP_GEO_ROUTE_SOURCE_RESOLUTION_V1` |
| 2 | `policy_id` | character scalar; frozen policy ID |
| 3 | `scope_identity` | nonempty character scalar |
| 4 | `technology` | `microarray` or `rnaseq` |
| 5 | `resolution_outcome` | `selected` or `blocked` |
| 6 | `resolution_reason_codes` | ordered character vector; may be empty |
| 7 | `selected_route` | selected `PR-01`/`PR-02`/`PR-03`, otherwise `NA_character_` |
| 8 | `selected_source_type` | canonical selected source type, otherwise `NA_character_` |
| 9 | `publication_source_id` | compatibility publication identifier, otherwise `NA_character_` |
| 10 | `route_decisions` | exact typed table described below |
| 11 | `selected_sources` | exact typed per-source/per-unit table described below |
| 12 | `fallback` | exact four-field list described below |
| 13 | `evaluation_history` | exact validated directive-history table |
| 14 | `upstream_bindings` | exact six-field digest/binding list |
| 15 | `provenance` | exact five-field encoding/digest list |

`route_decisions` columns, in order, are `priority` (integer), `route`,
`source_type`, `availability` (character), `evaluation_authorized`, `evaluated`
(logical), `decision_status` (character), `selected` (logical), `reason_code`,
and `reason` (character). Rows follow policy priority, never acquisition order.

`selected_sources` columns, in order, are `selection_ordinal` (integer),
`selection_scope_id`, `unit_id`, `owner_b_binding_id`, `member_identity`,
`source_type`, `source_name`, `source_url`, `archive_member_path`,
`source_sha256`, `inventory_provenance`, `representative_key`, and
`publication_source_label` (character). Blocked facts contain a correctly
typed zero-row table; ordinary selections contain one row; multi-unit PR-03
contains one row per authoritative unit. This table, not the semicolon-joined
compatibility name, is scientific authority.

`fallback` is the ordered list `eligible`, `activated` (logical scalars),
`basis_observation_id`, `basis_status_code` (character scalars, conditionally
`NA_character_`). `evaluation_history` has columns `sequence` (integer),
`phase`, `action`, `authorized_route` (character), `finalization_authorized`
(logical), `directive_digest`, `input_digest`, `policy_digest` (character).

`upstream_bindings` contains, in order, `owner_a_fact_identities`,
`owner_b_fact_identities`, `route_observations_digest`,
`source_identity_records_digest`, `evaluation_history_digest`, and
`ordering_context_digest`. The two identity vectors bind the immutable facts;
the four digest scalars bind the remaining inputs without duplicating them.
`provenance` contains, in order, `digest_encoding`, `input_digest`,
`policy_digest`, `decision_digest`, and `fact_payload_digest`: one encoding
descriptor and four digests retained exactly as derived.

Input tables are exact and ordered: route observations have
`observation_id`, `route`, `evidence_stage`, `evidence_outcome`, `status_code`,
`detail`, `evidence_digest`; source identities have `selection_scope_id`,
`unit_ordinal`, `unit_id`, `member_identity`, `candidate_identity`,
`source_url`, `archive_member_path`, `source_sha256`, `inventory_provenance`.
They contain upstream observations and identities only—never attempted,
priority, fallback, authorization or selected state. Each Owner B-admissible
member occurs exactly once per selection scope.

The representative key is raw bytes for `source_url`, byte `0x1C`,
`archive_member_path` (NA falls back to candidate identity; empty does not),
byte `0x1C`, and `source_sha256`. Selection uses R `order(method = "auto",
na.last = TRUE, decreasing = FALSE)` under the recorded `LC_COLLATE`; ties
retain Owner B member order. Owner C never calls `Sys.setlocale()`.

## 5. Orchestration, priority and lazy acquisition

The entrypoint dispatcher `execute_route_source_evaluation_directive()`
validates a directive and dispatches solely on its `action`; it does not read
route status or implement priority/fallback. `prepare_lower_routes` remains a
mutable mechanics closure outside Owner C. It is invoked only by the callback
authorized by `EVALUATE_PR03`.

The exact preserved flow is:

1. INITIAL asks Owner C whether to evaluate PR-02, evaluate PR-03, or finalize.
2. Mechanics executes only the named validated action and appends pure route
   observations.
3. POST_PR02 finalizes accepted PR-02, authorizes PR-03 only for exact
   `rejected_incomplete_authoritative_coverage`, and blocks every other failure.
4. POST_PR03 finalizes from validated Owner A/Owner B facts and admissible
   source identities.
5. The final provider emits one immutable fact; downstream adapters translate
   it without scientific recomputation.

“Not attempted” is reconstructed from directive history. PR-03 is not acquired
after PR-02 acceptance or a non-narrow PR-02 failure. The 24 focused lazy and
fallback cases cover unavailable PR-02, exact narrow fallback and each frozen
non-narrow prohibition class.

## 6. Owner A/Owner B and reverse-edge closure

Owner C validates and digests Owner A facts but never derives, mutates, repairs
or replaces them. It validates Owner B facts/admissible sets, checks their
exact member bindings against current Owner A fact digests, and never
recomputes equivalence, unit/GSE consistency, completeness, outcome or reason.

For PR-01, the denominator remains exactly one existing admissible candidate.
Mapping, GSM VALUE and final scale mechanics occur before final Owner C
resolution. The final Owner A fact is derived for that one candidate; the
singleton/platform Owner B fact is then derived and validated against the
final Owner A digest. The stale-binding test rejects a replaced A fact. Route,
reason, collapse and report output remained exact in the real-GEO PR-01 case.

For multi-unit PR-03, scale and local/GSE mapping projections are calculated
for every member of each Owner B-admissible equivalence set before Owner C
selects representatives. Each admissible substitution is required to preserve
Owner B outcome, reasons and compatibility result identically. The multi-unit
GSE Owner B fact is validated before final Owner C resolution. The focused
substitution test and GSE188397 exact comparison both passed.

## 7. Single producer, provenance and purity proofs

Repository structural audits find exactly one production definition of
`derive_route_source_resolution_fact`, at the canonical module. The two
entrypoint call sites are route-family consumers of that one provider, not
independent producers. `select_unique_validated_supplementary()` now returns
the Owner B admissible set only; it no longer builds representative keys or
selects a member. Representative selection exists only in Owner C.

`make_route_result` is representation-only. The downstream route/source
switches were deleted. Mutable `selected_candidate_provenance` ceased to be
authority; downstream compatibility text is projected from immutable selected
source rows, while source identities and inventory provenance enter Owner C as
validated inputs.

The module contains no network/filesystem access, publication, logging,
global assignment, cache mutation, mutable closure call, lifecycle condition,
terminal status/action/message/exit construction, or `Sys.setlocale()`. The
focused structural cases also forbid Owner A/Owner B mutation, a second final
producer, dispatcher policy and downstream route/source overwrite.

## 8. Terminal and observable separation

`NO_VALIDATED_EXPRESSION_SOURCE` and
`RNASEQ_SERIES_MATRIX_FORBIDDEN` remain scientific Owner C reason/provenance
codes. `EXTERNAL_ACCESS_FAILURE` is consumed only as upstream evidence.
Lifecycle state, public `SUCCESS`/`STOPPED_FOR_REVIEW`/`FAILED`, public action,
message, exit behavior, report publication, filesystem and logging remain
downstream. Existing terminal normalization and public bytes were not
redesigned.

Reports, machine records, publisher and terminal adapters consume the final
fact or its representation projection and cannot overwrite it. Exact
baseline comparison demonstrates unchanged source-decision reports,
machine-readable records and publication-facing source projections.

## 9. Final validation

| Suite | Final result |
|---|---|
| Stage 2.9 focused | 50/50 cases; 200/200 assertions; exactly four per case |
| Stage 2.8 | 18/18 cases; 72/72 assertions |
| Stage 2.7 | 16/16 cases; 48/48 assertions |
| Stage 2.6 | 78/78 cases; 228/228 assertions |
| Stage 2.5 aggregate | 100/100 cases; 229/229 assertions |
| Stage 2.4 | 71/71 cases; 172/172 assertions |
| Stage 2.3 | 40/40 conformance; 52/52 controlled comparisons |
| Stage 2.2 | 27/27 |
| Stage 2.1 | 30/30 |
| Current-source | 177/177 |
| Current engineering | 48/48 |
| Scientific/reporting | 25/25 |

The Stage 2.9 matrix retained its frozen groups: API/schema 8,
lazy-orchestration/fallback 24, PR-01 policy 5,
representative/multi-representation 6, reverse-edge invariance 2, and
terminal/structure 5. `STATUS: PASS` applies to the test suite only.

Four candidates were regenerated with the same local toolchain and frozen
offline inputs, then compared against the accepted Stage 2.8 external
baseline:

| Accession | Frozen route coverage | Exact comparison |
|---|---|---|
| GSE325374 | PR-01 | exact |
| GSE164073 | PR-02 | exact |
| GSE186775 | PR-03 ordinary | exact |
| GSE188397 | PR-03 multi-unit | exact |

For all four, aggregate scientific outputs, route/source outputs, terminal
observable outputs, source-decision reports, machine-readable records and
publication-facing source projections were exact. The strict comparator was
4/4. Numeric tolerance was NONE. Unauthorized observable deltas were 0.
External regenerated evidence is outside the repository at
`/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.9-evidence.ICCmZzva/candidate-batch-final-v2`.

## 10. Final runtime identity and Git checkpoint

The final ordered runtime component manifest is:

| Order | Component | Role | SHA-256 |
|---:|---|---|---|
| 1 | `R/canonical_gsm_identity.R` | R_MODULE | `753fc2c07f912dfe25abd0ab72aa1bbc8c8d97919552126fb868a9e8dbe7a832` |
| 2 | `R/cli_contract.R` | R_MODULE | `d5c64a3e02547ae270374108b650e2767290ac6fafdf59734650a087fa8cd075` |
| 3 | `R/machine_contract.R` | R_MODULE | `a6f84b3f25c22d8fe627dffbdd6d3033b0f793cd585358bbe23a0bae5d69b8a0` |
| 4 | `R/machine_records.R` | R_MODULE | `9b233d775cb5b15cff1b8e6830708eaeb22a38c4758941b6289ed39cc94f2465` |
| 5 | `R/machine_records_io.R` | R_MODULE | `ece1f059b2e5c9a5aa4b2d0b11e43f01ce530ee06eb8c1f21b212444347164d0` |
| 6 | `R/scientific_aggregate_consistency.R` | R_MODULE | `2b904bcefb682f51b90b1f46d618e9ea45640739f95c0688cc7cbf1bd11403a9` |
| 7 | `R/scientific_candidate_assessment.R` | R_MODULE | `339723c66446510f03eaf43efd9b6a201794b0906ccf2c551ba975d5f6de9f35` |
| 8 | `R/scientific_gsm_mapping.R` | R_MODULE | `a712c5eaa984c194feae55abb6c71534120a1ec2f439a6bfdea97a76e3a12e3a` |
| 9 | `R/scientific_matrix_integrity.R` | R_MODULE | `911b69658e2916d3a40e78506c265828f6f0c5f8a5cef502fc373ad6c7a156c4` |
| 10 | `R/scientific_population_units.R` | R_MODULE | `59c31ee50cca03e58e2c9c9e1a82e9a322357c4e7eb057fdbe1311a5904024c0` |
| 11 | `R/scientific_route_source_resolution.R` | R_MODULE | `bdd621b8cc70a06bc400660f488c8a8775e32e73e2754b35c354aa8bc53388a9` |
| 12 | `R/scientific_scale_authority.R` | R_MODULE | `dab4a49f0744d25ee019f60b97f2f9a592f29956082d6ab9e86098a94647f845` |
| 13 | `R/terminal_contract.R` | R_MODULE | `6b462f635426e8ceb650d3106f25319316eb8bd014d624a30a027c992ef81ce7` |
| 14 | `SOP_GEO_001_v0.8.1.R` | R_ENTRYPOINT | `39c4a8942e92255727f1a1789326f16f5d017f8105988cb6ad314aadbfdf699e` |

The final runtime composite is
`91afd51d2c2b79691ee1fcf44b22fa54ab74500e7cf17781328264d11cd28a45`.
`VERSION` remains `0.8.1`, SHA-256
`aaf6721dc37c40b4233accfc081f25776ff3bd1d2a4b9d5cea760d1c2cf86665`.

Implementation commits before this report are:

1. `71be2a1091e234304d05676ff4ef845c71aa617b` — freeze Owner C contract;
2. `c6661b333bcc0cf502049c51494d1886472fc202` — establish immutable Owner C authority;
3. `0d02a90925e3bacc283eec02b6bccec05736454e` — extend inherited runtime closure;
4. `c71b8ade8bd7e05600fd264fcedccc96ef555709` — close representative and provenance authority.

At the validated implementation checkpoint, HEAD was
`c71b8ade8bd7e05600fd264fcedccc96ef555709` and tree was
`7c628f611bc0877b28e984d942cfd63eb6f0a8eb`. Against the accepted Stage 2.8
baseline, the implementation-before-report diff covered 10 paths, 2,341
insertions and 97 deletions. The report commit necessarily changes HEAD/tree;
its exact final commit, tree and this report's SHA-256 are recorded in the
external handoff response to avoid an impossible self-hash/self-commit
reference.

After the report-only commit, the required final state is the same branch with
clean worktree and index, no untracked paths, no tag at HEAD, no upstream and
no submodules. No network, dependency/toolchain change, push, PR, merge, tag,
release or VERSION change occurred.

## 11. Deferred boundaries

Lifecycle/status/action/message/exit and publication/I/O remain downstream of
Owner C. No Stage 2.10 or lifecycle/terminal-owner implementation was started.
Decision-layer acceptance of Stage 2.9 remains a later decision and is not
claimed here.
