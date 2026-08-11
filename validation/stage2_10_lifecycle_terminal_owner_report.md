# SOP-GEO-001 Stage 2.10 lifecycle/terminal Owner D implementation report

Date: 2026-08-11 (America/New_York)

Implementation outcome: `STAGE_2_10_R1_IMPLEMENTATION_COMPLETE — OWNER_D_IMPLEMENTED_AND_READY_FOR_ACCEPTANCE_DECISION`

This report records the R1 implementation checkpoint. It does not claim
decision-layer acceptance, perform Stage 2 closeout, or begin Stage 2.11.

## 1. Start gate

The gate was evaluated before branch creation and matched exactly:

| Item | Required and observed value |
|---|---|
| Branch | `stage/stage2.9-route-source-resolution-owner-reimplementation-1` |
| HEAD | `753ad532640ee9e20612ca5cea99bd758326d080` |
| Tree | `63cc4d7cc7b9322a7fc48138770e121ee7fcc059` |
| Runtime composite | `91afd51d2c2b79691ee1fcf44b22fa54ab74500e7cf17781328264d11cd28a45` |
| VERSION | `0.8.1` |
| VERSION SHA-256 | `aaf6721dc37c40b4233accfc081f25776ff3bd1d2a4b9d5cea760d1c2cf86665` |
| Worktree/index/untracked | clean / clean / none |
| Tags at HEAD / upstream / submodules | none / none / none |

The runtime composite was reproduced as SHA-256 of the exact canonical,
LF-terminated `software_tree_manifest.tsv` bytes. Rows are radix ordered by
`relative_posix_path` and contain path, role, and exact component SHA-256.
After the gate passed, branch
`stage/stage2.10-lifecycle-terminal-owner-reimplementation-1` was created.

## 2. Canonical owner and public API

The canonical pure owner is `R/lifecycle_terminal_decision.R`, SHA-256
`aee814004475af865df640bc351da5782e8289b03795cef8dc62590688364075`.
Its public surface is exactly:

```r
derive_lifecycle_terminal_directive(
  scope_identity, execution_context, scientific_bindings,
  scientific_reason_evidence, operational_evidence, qc_evidence,
  action_observations, protocol_history, previous_directive
)

validate_lifecycle_terminal_directive(
  directive, scope_identity, execution_context, scientific_bindings,
  scientific_reason_evidence, operational_evidence, qc_evidence,
  action_observations, protocol_history, previous_directive
)

derive_lifecycle_terminal_fact(
  finalize_directive, scope_identity, execution_context, scientific_bindings,
  scientific_reason_evidence, operational_evidence, qc_evidence,
  action_observations, protocol_history, previous_directive
)

validate_lifecycle_terminal_fact(
  fact, finalize_directive, scope_identity, execution_context,
  scientific_bindings, scientific_reason_evidence, operational_evidence,
  qc_evidence, action_observations, protocol_history, previous_directive
)
```

Policy/schema identities are
`SOP_GEO_LIFECYCLE_TERMINAL_POLICY_V1`,
`SOP_GEO_LIFECYCLE_TERMINAL_DIRECTIVE_V1`, and
`SOP_GEO_LIFECYCLE_TERMINAL_FACT_V1`. All identities and row payloads use
`SHA-256(serialize(object, NULL, ascii = FALSE, version = 3))`.

The exact 23-field directive order is:

`schema_id`, `policy_id`, `scope_identity`, `protocol_state`,
`directive_sequence`, `action`, `authorized_adapter`,
`finalization_authorized`, `provisional_terminal_class`,
`terminal_projection`, `terminal_projection_digest`,
`allowed_observation_contract`, `consumed_scientific_reason_ids`,
`consumed_operational_evidence_ids`, `consumed_qc_evidence_ids`,
`consumed_action_observation_ids`, `upstream_bindings`, `protocol_history`,
`input_digest`, `history_digest`, `policy_digest`,
`directive_payload_digest`, `directive_digest`.

The exact 20-field immutable fact order is:

`schema_id`, `policy_id`, `scope_identity`, `execution_context`,
`terminal_status`, `normalized_public_reason_codes`, `scientific_reasons`,
`failure_stage`, `action_required_code`, `action_required_text`,
`overall_qc_status`, `message_segments`, `exit_mode`, `exit_code`,
`publication_decision`, `record_projection_authority`,
`compatibility_projections`, `protocol_history`, `upstream_bindings`,
`provenance`.

There is one fact per `GSE:run_id`. Scientific bindings embed immutable Owner
A/B/C facts and their digests; B-to-A and C-to-A/B references are validated
against the current binding identities. Scientific reasons are neutral ordered
evidence and contain no requested status. Operational, QC, observation, and
history tables have exact ordered schemas, contiguous sequence identities,
controlled vocabularies, and row digests. Stale bindings, digests,
observations, histories, and transitions are rejected. Validators derive the
canonical object again and require `identical()`.

`lifecycle_state` is intentionally absent because reachable current behavior
assigns it no accepted meaning independent from `terminal_status`. Actual I/O
state, process state, publication mutation, and post-action mutable state are
forbidden in the fact. Public message authority is an ordered segment table,
which preserves composite failure-message order, stream, rendered bytes, and
newline behavior.

## 3. Executable transition policy

The module contains one executable 35-row contract table, consumed by both
implementation and tests. `RS` is record-set state, `LS` location state, and
`AS` archive state.

| ID | State | Precondition | Action / outcome | RS / LS / AS | State after; next |
|---|---|---|---|---|---|
| M01 | START | SUCCESS | MATERIALIZE_SUCCESS_RECORDS / completed | MATERIALIZED / STAGING / N/A | SUCCESS_RECORDS_MATERIALIZED; VALIDATE_SUCCESS_RECORDS |
| M02 | START | SUCCESS | MATERIALIZE_SUCCESS_RECORDS / failed_none | NONE / STAGING / N/A | NONFINAL_DISPOSITION_PENDING; context disposition |
| M03 | START | SUCCESS | MATERIALIZE_SUCCESS_RECORDS / failed_partial | PARTIAL / STAGING / N/A | NONFINAL_DISPOSITION_PENDING; context disposition |
| M04 | SUCCESS_RECORDS_MATERIALIZED | RECORDS_COMPLETE | VALIDATE_SUCCESS_RECORDS / completed | VALIDATED / STAGING / N/A | SUCCESS_RECORDS_VALIDATED; ARCHIVE_EXISTING |
| M05 | SUCCESS_RECORDS_MATERIALIZED | RECORDS_COMPLETE | VALIDATE_SUCCESS_RECORDS / failed | MATERIALIZED / STAGING / N/A | NONFINAL_DISPOSITION_PENDING; context disposition |
| M06 | SUCCESS_RECORDS_VALIDATED | FINAL_ABSENT | ARCHIVE_EXISTING / not_available | VALIDATED / STAGING / UNCHANGED | ARCHIVE_RESOLVED; PUBLISH_ATOMIC |
| M07 | SUCCESS_RECORDS_VALIDATED | FINAL_PRESENT | ARCHIVE_EXISTING / completed | VALIDATED / STAGING / ARCHIVED | ARCHIVE_RESOLVED; PUBLISH_ATOMIC |
| M08 | SUCCESS_RECORDS_VALIDATED | FINAL_PRESENT | ARCHIVE_EXISTING / failed | VALIDATED / STAGING / UNCHANGED | NONFINAL_DISPOSITION_PENDING; context disposition |
| M09 | ARCHIVE_RESOLVED | ARCHIVE_UNCHANGED | PUBLISH_ATOMIC / completed | VALIDATED / FINAL_ROOT / UNCHANGED | PUBLISH_ATTEMPTED; FINALIZE |
| M10 | ARCHIVE_RESOLVED | ARCHIVE_ARCHIVED | PUBLISH_ATOMIC / completed | VALIDATED / FINAL_ROOT / ARCHIVED | PUBLISH_ATTEMPTED; FINALIZE |
| M11 | ARCHIVE_RESOLVED | ARCHIVE_UNCHANGED | PUBLISH_ATOMIC / failed | VALIDATED / STAGING / UNCHANGED | NONFINAL_DISPOSITION_PENDING; context disposition |
| M12 | ARCHIVE_RESOLVED | ARCHIVE_ARCHIVED | PUBLISH_ATOMIC / failed | VALIDATED / STAGING / ARCHIVED | PUBLISH_ATTEMPTED; RESTORE_ARCHIVED |
| M13 | PUBLISH_ATTEMPTED | FAILED_PUBLISH_ARCHIVED | RESTORE_ARCHIVED / completed | VALIDATED / STAGING / RESTORED | ARCHIVE_RESTORE_ATTEMPTED; context disposition |
| M14 | PUBLISH_ATTEMPTED | FAILED_PUBLISH_ARCHIVED | RESTORE_ARCHIVED / failed | VALIDATED / STAGING / RESTORE_FAILED | ARCHIVE_RESTORE_ATTEMPTED; context disposition |
| M15 | NONFINAL_DISPOSITION_PENDING | PRESERVE | RETAIN_NONFINAL / completed | CARRY_FORWARD / FAILED_ROOT / CARRY_FORWARD | NONFINAL_LOCATION_RESOLVED; retained or FINALIZE |
| M16 | NONFINAL_DISPOSITION_PENDING | PRESERVE | RETAIN_NONFINAL / fallback_retained_in_place | CARRY_FORWARD / STAGING / CARRY_FORWARD | NONFINAL_LOCATION_RESOLVED; retained or FINALIZE |
| M17 | NONFINAL_DISPOSITION_PENDING | PRESERVE_ABSENT | RETAIN_NONFINAL / not_available | NONE / ABSENT / CARRY_FORWARD | NONFINAL_LOCATION_RESOLVED; FINALIZE |
| M18 | NONFINAL_DISPOSITION_PENDING | PRESERVE | RETAIN_NONFINAL / failed | CARRY_FORWARD / UNKNOWN / CARRY_FORWARD | NONFINAL_LOCATION_RESOLVED; FINALIZE |
| M19 | ARCHIVE_RESTORE_ATTEMPTED | PRESERVE | RETAIN_NONFINAL / completed | VALIDATED / FAILED_ROOT / CARRY_FORWARD | NONFINAL_LOCATION_RESOLVED; MATERIALIZE_NON_SUCCESS_RECORDS |
| M20 | ARCHIVE_RESTORE_ATTEMPTED | PRESERVE | RETAIN_NONFINAL / fallback_retained_in_place | VALIDATED / STAGING / CARRY_FORWARD | NONFINAL_LOCATION_RESOLVED; MATERIALIZE_NON_SUCCESS_RECORDS |
| M21 | ARCHIVE_RESTORE_ATTEMPTED | PRESERVE_ABSENT | RETAIN_NONFINAL / not_available | NONE / ABSENT / CARRY_FORWARD | NONFINAL_LOCATION_RESOLVED; FINALIZE |
| M22 | ARCHIVE_RESTORE_ATTEMPTED | PRESERVE | RETAIN_NONFINAL / failed | CARRY_FORWARD / UNKNOWN / CARRY_FORWARD | NONFINAL_LOCATION_RESOLVED; FINALIZE |
| M23 | NONFINAL_DISPOSITION_PENDING | DISCARD | DISCARD_NONFINAL / completed | NONE / ABSENT / CARRY_FORWARD | NONFINAL_LOCATION_RESOLVED; FINALIZE |
| M24 | NONFINAL_DISPOSITION_PENDING | DISCARD | DISCARD_NONFINAL / failed | CARRY_FORWARD / STAGING / CARRY_FORWARD | NONFINAL_LOCATION_RESOLVED; FINALIZE |
| M25 | ARCHIVE_RESTORE_ATTEMPTED | DISCARD | DISCARD_NONFINAL / completed | NONE / ABSENT / CARRY_FORWARD | NONFINAL_LOCATION_RESOLVED; FINALIZE |
| M26 | ARCHIVE_RESTORE_ATTEMPTED | DISCARD | DISCARD_NONFINAL / failed | VALIDATED / STAGING / CARRY_FORWARD | NONFINAL_LOCATION_RESOLVED; FINALIZE |
| M27 | NONFINAL_LOCATION_RESOLVED | RETAINED | MATERIALIZE_NON_SUCCESS_RECORDS / completed | MATERIALIZED / FAILED_ROOT_OR_STAGING / CARRY_FORWARD | NON_SUCCESS_RECORDS_MATERIALIZED; VALIDATE_NON_SUCCESS_RECORDS |
| M28 | NONFINAL_LOCATION_RESOLVED | RETAINED | MATERIALIZE_NON_SUCCESS_RECORDS / failed_none | NONE / FAILED_ROOT_OR_STAGING / CARRY_FORWARD | NON_SUCCESS_RECORD_FINALIZATION_FAILED; FINALIZE |
| M29 | NONFINAL_LOCATION_RESOLVED | RETAINED | MATERIALIZE_NON_SUCCESS_RECORDS / failed_partial | PARTIAL / FAILED_ROOT_OR_STAGING / CARRY_FORWARD | NON_SUCCESS_RECORD_FINALIZATION_FAILED; FINALIZE |
| M30 | NON_SUCCESS_RECORDS_MATERIALIZED | RECORDS_COMPLETE | VALIDATE_NON_SUCCESS_RECORDS / completed | VALIDATED / FAILED_ROOT_OR_STAGING / CARRY_FORWARD | NON_SUCCESS_RECORDS_VALIDATED; FINALIZE |
| M31 | NON_SUCCESS_RECORDS_MATERIALIZED | RECORDS_COMPLETE | VALIDATE_NON_SUCCESS_RECORDS / failed | MATERIALIZED / FAILED_ROOT_OR_STAGING / CARRY_FORWARD | NON_SUCCESS_RECORD_FINALIZATION_FAILED; FINALIZE |
| M32 | PUBLISH_ATTEMPTED | PUBLISH_COMPLETED | FINALIZE / no observation | VALIDATED / FINAL_ROOT / CARRY_FORWARD | FINALIZED; none |
| M33 | NONFINAL_LOCATION_RESOLVED | NO_AUTHORITATIVE_RECORDS | FINALIZE / no observation | NONE_OR_PARTIAL_OR_MATERIALIZED_OR_VALIDATED / ABSENT_OR_STAGING_OR_UNKNOWN / CARRY_FORWARD | FINALIZED; none |
| M34 | NON_SUCCESS_RECORDS_VALIDATED | RECORDS_VALIDATED | FINALIZE / no observation | VALIDATED / FAILED_ROOT_OR_STAGING / CARRY_FORWARD | FINALIZED; none |
| M35 | NON_SUCCESS_RECORD_FINALIZATION_FAILED | RECORD_FINALIZATION_FAILED | FINALIZE / no observation | NONE_OR_PARTIAL_OR_MATERIALIZED / FAILED_ROOT_OR_STAGING / CARRY_FORWARD | FINALIZED; none |

Only M32–M35 permit final-fact construction. The supplied FINALIZE history is
pre-final; the sole fact provider validates it and appends the immutable
FINALIZE history row, avoiding a recursive digest. Every non-final directive
authorizes exactly one named adapter. Longest reachable progress is nine
directives, proved by exhaustive traversal in `CROSS03_MAXIMUM_NINE`.

## 4. Mechanical closure and unidirectional dataflow

The five required implementation closures are explicit:

1. M33 accepts every reachable `NONE`, `PARTIAL`, `MATERIALIZED`, or
   `VALIDATED` record-set state.
2. Observation-less transitions derive exact initial state from validated
   execution/protocol inputs; no transition depends on undefined “same”.
3. FINALIZE uses pre-final history and appends one nonrecursive final row.
4. Action text, compatibility columns/order, messages/streams/newlines,
   condition classes, locator validation, and digest order are frozen from
   current source.
5. M01–M35 is one executable internal table shared by policy and tests.

Before: scientific and operational conditions fed mutable terminal
classification, retention/publication branches, record writers, publisher,
and CLI projections that could independently derive terminal meaning.

After:

`Owner A -> Owner B -> Owner C -> Owner D directive -> one mechanics action -> immutable observation -> ... -> FINALIZE -> immutable Owner D fact -> report/publisher/CLI adapters`.

The former `stage1_stop_review()` responsibility is split into neutral reason
transport, Owner D interpretation, and external unwind mechanics. Success and
non-success materialization/validation, archive/restore, atomic publication,
retain/discard, console emission, and process exit are external action-only
mechanics. Pre-publication records consume a validated directive projection;
after successful mechanics, the final fact re-derives the identical
projection. No atomically published directory is mutated afterward.

The unique production final-fact call is to
`derive_lifecycle_terminal_fact()`; tests reject a second producer. CLI and
launcher apply `exit_mode`/`exit_code` and ordered messages without selecting
them. Reports, machine records, Stage-1 compatibility projections, publisher,
and README consume Owner D authority without overwriting it.

Owner D has no network, filesystem, logging, console, cache, global mutation,
publication, process-exit, route/source selection, candidate-set change, or
scientific recomputation. Owner A/B/C facts remain consume-only. Structural
tests prove those exclusions and prove mechanics do not inspect policy inputs
or reproduce precedence.

## 5. Closed responsibility ledger

The governed ledger is `tests/fixtures/stage2_10_owner_d_ledger.tsv`. Every
reachable responsibility has exactly one disposition:

| Disposition | Rows |
|---|---:|
| `MOVE_TO_OWNER_D` | 12 |
| `KEEP_OUTSIDE_OWNER_D` | 8 |
| `REWIRE_TO_OWNER_D_FACT` | 14 |
| `REMOVE_DUPLICATE_RECOMPUTATION` | 5 |
| `MECHANICALLY_SEPARATE_SIDE_EFFECT_ADAPTER` | 11 |
| `COMPARE_ONLY` | 1 |
| **Total** | **51/51** |

All 51 rows identify exact symbols, canonical owner, R1 modification, and
focused proof. No reachable lifecycle/terminal responsibility remains
unassigned or mutable.

## 6. Validation and exact comparisons

| Suite | Final candidate result |
|---|---|
| Stage 2.10 focused | 89/89 cases; 523/523 assertions |
| Stage 2.9 | 50/50; 200/200 assertions |
| Stage 2.8 | 18/18; 72/72 assertions |
| Stage 2.7 | 16/16; 48/48 assertions |
| Stage 2.6 | 78/78; 228/228 assertions |
| Stage 2.5 aggregate | 100/100; 229/229 assertions |
| Stage 2.4 | 71/71; 172/172 assertions |
| Stage 2.3 | 40/40 conformance; 52/52 controlled matrix |
| Stage 2.2 | 27/27 |
| Stage 2.1 | 30/30 |
| Stage 1 | 33/33 |
| Current-source | 177/177 |
| Current engineering | 48/48 |
| Scientific/reporting | 25/25 |
| Machine records | 19/19 |
| Launcher | 37/37 |
| Installation | 4/4 |

The focused denominator is the accepted executable appendix denominator:
35 transition cases, 6 invalid/stale protocol cases, 4 composite-message
cases, 4 record-authority cases, 8 API/schema cases, 12 terminal-policy cases,
8 QC cases, 8 structural cases, and 4 cross-contract cases. Every M01–M35 row
and every permitted action/outcome/state combination is directly table-driven.

Frozen offline candidates were generated once with the current local toolchain
and compared strictly with the accepted external baseline:

| Accession | Route coverage | Result |
|---|---|---|
| GSE325374 | PR-01 | exact |
| GSE164073 | PR-02 | exact |
| GSE186775 | PR-03 ordinary | exact |
| GSE188397 | PR-03 multi-unit | exact |

The strict 4/4 comparison covers structure, aggregate science, route/source,
mapping, numeric values, collapse, reports, machine records, claims, captured
runtime identity, and publication/filesystem projection. Focused and inherited
CLI/terminal contracts additionally prove byte-exact status, reason,
message/stream/newline, exit-mode/code, review, failure, and success behavior.
Numeric tolerance is NONE. Unauthorized observable deltas are 0.

External candidate evidence is at
`/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.10-evidence/candidate-batch`.

## 7. Final runtime manifest and implementation checkpoint

| Order | Component | Role | SHA-256 |
|---:|---|---|---|
| 1 | `R/canonical_gsm_identity.R` | R_MODULE | `753fc2c07f912dfe25abd0ab72aa1bbc8c8d97919552126fb868a9e8dbe7a832` |
| 2 | `R/cli_contract.R` | R_MODULE | `d5c64a3e02547ae270374108b650e2767290ac6fafdf59734650a087fa8cd075` |
| 3 | `R/lifecycle_terminal_decision.R` | R_MODULE | `aee814004475af865df640bc351da5782e8289b03795cef8dc62590688364075` |
| 4 | `R/machine_contract.R` | R_MODULE | `a6f84b3f25c22d8fe627dffbdd6d3033b0f793cd585358bbe23a0bae5d69b8a0` |
| 5 | `R/machine_records.R` | R_MODULE | `9b233d775cb5b15cff1b8e6830708eaeb22a38c4758941b6289ed39cc94f2465` |
| 6 | `R/machine_records_io.R` | R_MODULE | `ece1f059b2e5c9a5aa4b2d0b11e43f01ce530ee06eb8c1f21b212444347164d0` |
| 7 | `R/scientific_aggregate_consistency.R` | R_MODULE | `2b904bcefb682f51b90b1f46d618e9ea45640739f95c0688cc7cbf1bd11403a9` |
| 8 | `R/scientific_candidate_assessment.R` | R_MODULE | `339723c66446510f03eaf43efd9b6a201794b0906ccf2c551ba975d5f6de9f35` |
| 9 | `R/scientific_gsm_mapping.R` | R_MODULE | `a712c5eaa984c194feae55abb6c71534120a1ec2f439a6bfdea97a76e3a12e3a` |
| 10 | `R/scientific_matrix_integrity.R` | R_MODULE | `911b69658e2916d3a40e78506c265828f6f0c5f8a5cef502fc373ad6c7a156c4` |
| 11 | `R/scientific_population_units.R` | R_MODULE | `59c31ee50cca03e58e2c9c9e1a82e9a322357c4e7eb057fdbe1311a5904024c0` |
| 12 | `R/scientific_route_source_resolution.R` | R_MODULE | `bdd621b8cc70a06bc400660f488c8a8775e32e73e2754b35c354aa8bc53388a9` |
| 13 | `R/scientific_scale_authority.R` | R_MODULE | `dab4a49f0744d25ee019f60b97f2f9a592f29956082d6ab9e86098a94647f845` |
| 14 | `R/terminal_contract.R` | R_MODULE | `846918ee780c1d34cf88974e4fb323ba3b12e4e723069253776d0230c7609559` |
| 15 | `SOP_GEO_001_v0.8.1.R` | R_ENTRYPOINT | `259f34cfd60f5bc41eea02c81f6498cb3855a6b6929f0bb234ffa0c67e2cf2ff` |

Final runtime composite:
`a1c0f8052d501b8c5f42ccef4d294552553a0494ff079dd9c482ba5d12773838`.

`VERSION` remains `0.8.1`, SHA-256
`aaf6721dc37c40b4233accfc081f25776ff3bd1d2a4b9d5cea760d1c2cf86665`.

Implementation commit before this report:
`cb8ac495684f79532d384d75fbfa98ab20ad3db5` —
`refactor(stage2.10): establish immutable terminal authority`.

At the validated implementation checkpoint, tree was
`702b45d83fe25fe557796e855acce4d5eea5d691`. Against accepted Stage 2.9 HEAD,
the implementation-before-report diff covered 13 paths, 2,868 insertions, and
220 deletions. This report-only commit necessarily changes HEAD/tree; its final
identity and report SHA-256 are recorded in the external handoff response.

## 8. Remaining Stage 2 work

No independent material implementation capability remains and Stage 2.11 is
not required by current evidence. Remaining work is acceptance mechanics only:
decision-layer review of Stage 2.10 followed, if accepted, by Stage 2 closeout
identity/ledger reconciliation and explicit Stage 2 PASS/ACCEPTED decision.
The complete regression and real-GEO evidence above may be reused only while
HEAD, tree, runtime composite, environment evidence, and clean worktree identity
remain unchanged. No closeout, merge, push, tag, publication, release, or
VERSION change was performed.
