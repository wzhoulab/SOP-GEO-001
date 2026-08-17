STAGE_2_6_IMPLEMENTATION_COMPLETE — PASS

# SOP-GEO-001 Stage 2.6 immutable final scale-authority ownership report

Date: 2026-08-10 (America/New_York)

## 1. Exact outcome

The test-first clean-room reimplementation is complete on
`stage/stage2.6-scale-authority-owner-reimplementation-1`. Direct acceptance,
all inherited floors, offline real-GEO equivalence, mutation/staleness
sentinels, ancestry, and authorization gates are closed without tolerance or
waiver.

## 2. Authority and complete-read ledger

The following direct authorities were identity-verified and read to EOF in
this order before repository mutation:

| Order | Authority | Lines | Bytes | SHA-256 |
|---:|---|---:|---:|---|
| 1 | `SOP-GEO-001-Stage-2.6-Test-First-Slice-Order-Violation-Decision-and-Reimplementation-Addendum-2026-08-10.md` | 583 | 20,576 | `4c1da671dd4ca3ebf7f1690dd1b540437fcd8478ea79fef5fd9c9de022a155ec` |
| 2 | `SOP-GEO-001-Stage-2.6-Immutable-Final-Scale-Authority-Ownership-Frozen-Modification-Contract-2026-08-10.md` | 1,567 | 53,304 | `d6fa3fbc36492f9e6d3fe83a8906dec33d48d4e68452cb3fe2baf23d8e8e023f` |
| 3 | `SOP-GEO-001-stage2.6-precontract-scale-authority-ownership-boundary-evidence.md` | 592 | 59,216 | `b195d46064685e2e76ff632cc996b33a107a5abf94577a8dd02ecfa9620c8b80` |
| 4 | Stage 2.6 reconnaissance directive | 957 | 34,439 | `1be220711ade244cce17386151ee996f777b567e4f4660ade1d7cce763c89e94` |
| 5 | `validation/stage2_5_matrix_integrity_owner_report.md` | 515 | 32,519 | `1ac42c753685ad84e8756bbb8a4d4f21a8b8047f79b29465ada49acb04194162` |
| 6 | Stage 2.5 frozen modification contract | 1,556 | 54,208 | `5dbb057e74ced40be8b038269224377e19a05d3cce7ad4f49b46200aa8a0c5b5` |
| 7 | Stage 2.5 accepted pre-contract evidence | 591 | 77,940 | `b4a8db1a2fb9529d669c5f750103a7db0a45a9967beeb89a39fd9e6f585c6041` |
| 8 | `docs/scientific_contracts.md` | 147 | 8,228 | `46d71181cfb1f31b52f2562d35ba32ad3b84a42700bbc57233f93f52a91f7579` |
| 9 | `AGENTS.md` | 45 | 1,995 | `d0488714c26cc8b41e42124957e57996147a8bf14f04aa0c3d2b45ebec6a78ed` |

Supporting accepted identities were reconciled when used: Stage 2.4 report
`d6ac630d2051bdfaa354b64b88d02787aa43bc289b9aa3441610d2e3e8be279c`,
Stage 2.4 contract `7fd4e79869182cabe0f87d7188ca518d666fc74d16c12a7e652edd513eaaf3fc`,
Stage 2.3 contract `cf900b12c84ebb0dd83bbe70c9b4c1e2a1f2d6ddd33a4dd2261676e7a612febf`,
Stage 2.3 report `2b94062f63f1e5e01a0b993f457c5f2785f0372d37996ef76cb1f215fc0d1266`,
Stage 2.2 contract `ccc95e7544e857846f368c5a9338f40606423e4e392c54a355cd34966d0d99de`,
Stage 2.2 report `6018f502b1528edc45630fd1146418feb9a349ba6c6bb29b6d2eab07f5b37fce`,
Stage 2.1 contract `0327b54068a0cdc1480fd2a0caaefb2b9abf6998da13febbf857c70702ed6530`,
Stage 2.1 report `26b93dfb43b152b0824fed3fd32340bc35a74adf04c07631a065ba7e055ae308`,
Stage 2.0 reconnaissance `5cf409f21f9db6ef4f74f761155c52559f0ca442343ca19d73602b5826ac3000`,
and Stage 1 report `a08e227c1123ddba9b1957c330a6ba7f57b20d7e7d63e10e2e8e9e3529b041c6`.

## 3. Initial repository and runtime start gate

The accepted start was repository
`/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage1`, branch
`stage/stage2.5-matrix-integrity-owner`, commit
`a59e84381ecc0c75807a64243cf02f525ce68b66`, tree
`82ee2b15088d1c14999e46d939e883f923c2cdc5`. Worktree, index, and untracked
sets were empty. `VERSION` was and remains `0.8.1`, bytes
`30 2e 38 2e 31 0a`, SHA-256
`aaf6721dc37c40b4233accfc081f25776ff3bd1d2a4b9d5cea760d1c2cf86665`.
The accepted runtime composite was
`1f10fac3b1ad3141c908a2ec575b530865eeb24c93d627c62c94b29d4282185d`;
the entrypoint was
`a2325db5eeb240cf6d79193175a49697ba21e0eebfa9e29ecc6e2a3683d1f0f0`;
and `R/scientific_matrix_integrity.R` was
`911b69658e2916d3a40e78506c265828f6f0c5f8a5cef502fc373ad6c7a156c4`.
Tags at the accepted HEAD, branch upstream, and submodules were respectively
`none / none / none`; the accepted tree contains no `.gitmodules` and zero
gitlink entries. Reconnaissance commits were empty: reconnaissance was a
read-only evidence activity and introduced no commit.

The exact accepted Stage 2.4 anchor was
`bdb183556ccd6603babaeffd2b2ba582b4d8a4da`, parent
`c90236d2e6ad39add409bee7b853f53dffdcc21b`, tree
`f6f46a3410ed53a421d8399bf2c381715bd68a36`, subject
`Reconcile Stage 2.4 evidence report`. `git rev-list` independently proves
exactly eight commits from that anchor to the accepted Stage 2.5 HEAD, with no
extra commit:

| Order | Commit | Parent | Tree | Subject |
|---:|---|---|---|---|
| 1 | `8b1ba9d7a4888b9abb8d4cec7f65d4cfd4d9bc39` | `bdb183556ccd6603babaeffd2b2ba582b4d8a4da` | `78aef194749b357a89b7dcd7e567ddf8e37379fd` | Reconcile Stage 2.4 R-02 subset contract |
| 2 | `eb8230d07dedb5dcdbaeb7411ada1d633440feb4` | `8b1ba9d7a4888b9abb8d4cec7f65d4cfd4d9bc39` | `07fd02d795af33a320c193f1cbe3fb831fe95299` | Document Stage 2.4 R-02 reconciliation |
| 3 | `2364e01f871d410baed1ae5a5785dcae44ce078f` | `eb8230d07dedb5dcdbaeb7411ada1d633440feb4` | `69a51157cc0b01f35f91f2ed0c1a9189dbe4aee7` | Fail closed on stale real-GEO runtime identity |
| 4 | `123fe0a1fa3aa64f264625e529b91039e1112a23` | `2364e01f871d410baed1ae5a5785dcae44ce078f` | `c77d2c292d35a594148682e26aaa5bc05d232d74` | Reconcile final-runtime real-GEO evidence |
| 5 | `1c815e1c122949a202ba1dc72d928eaabfba5d03` | `123fe0a1fa3aa64f264625e529b91039e1112a23` | `eb1eb75622a10e56f22e226b9c6c3512a42bc861` | Bound offline real-GEO run evidence |
| 6 | `fbea1b06a4fffbd6c395c9fc285b7bdaeb939ba1` | `1c815e1c122949a202ba1dc72d928eaabfba5d03` | `c053ea94147e8ecab237da655b4eacbd727ac4b3` | Document final-runtime real-GEO reconciliation |
| 7 | `c17bd29f0b5f2a03fdf96a4d20595ca030f3a6a8` | `fbea1b06a4fffbd6c395c9fc285b7bdaeb939ba1` | `78e710d129163c9b1e6eaf9aefd07da6e50a7148` | Implement Stage 2.5 matrix integrity owner |
| 8 | `a59e84381ecc0c75807a64243cf02f525ce68b66` | `c17bd29f0b5f2a03fdf96a4d20595ca030f3a6a8` | `82ee2b15088d1c14999e46d939e883f923c2cdc5` | Document Stage 2.5 matrix integrity closure |

Before branch creation, preserved attempt 1 was independently verified at
branch `stage/stage2.6-scale-authority-owner`, commit
`ca8901e4dfeb65912c33c3caf479919e1a06fff2`, tree
`69afc14813855413611e301b10508a2ee0f54c23`, with clean/clean/none Git state,
no tags/upstream/submodules, and `VERSION` 0.8.1. Its owner, entrypoint, and
manifest/composite identities were respectively
`710efc2db0f3ca736496f29f53f9537edc52cf473dfc85640964cee4958b3192`,
`eee32d6e4f20f290108ec59b48fad4dc4439e47913c64c757f6e26f4a7327dfa`,
and `cb3e7d1ad9322e1ee04cb866a2806318af228187454b7c17195420be2047292d`.

## 4. Branch-creation proof

The authorized branch was absent locally and remotely, then created at
`2026-08-10T17:51:46-04:00` directly from the exact accepted commit
`a59e84381ecc0c75807a64243cf02f525ce68b66`. Its merge base with both the
accepted baseline and attempt 1 is exactly that commit. Attempt-1 HEAD is not
an ancestor. No merge, rebase, cherry-pick, reset, or history rewrite was used.

## 5. Baseline-to-final implementation commits by slice

| Slice | Commit | Parent | Tree | Purpose |
|---:|---|---|---|---|
| 1 | `0f87e2bacdfdcbb7a06ddf993d066859d83d2fde` | `a59e84381ecc0c75807a64243cf02f525ce68b66` | `6a7f4998d68cc0719c6b2453e896dab07835ceb4` | Freeze test-first surface |
| 2 | `01a5e6874ea63433095944d58ac742cb32d81576` | `0f87e2bacdfdcbb7a06ddf993d066859d83d2fde` | `eea4926a2e80a2b26aaf4d990b15892fc335ee85` | Establish owner boundary |
| 3 | `9d4b5998aa50f2388c78f529dce24444ae6d8ee6` | `01a5e6874ea63433095944d58ac742cb32d81576` | `d37566e511da36ff66fb1278ecf5e9dd5f59c59d` | Move scientific decisions |
| 4 | `fabe8b86d063b216e1eb496d261b4050e6ba9b19` | `9d4b5998aa50f2388c78f529dce24444ae6d8ee6` | `41e1602f2ae542753cb23c98dddba8dc6254c34f` | Candidate and PR-02 integration |
| 5 | `3d894a00ed4c0f2c968c9f3580a4c20b532a4bec` | `fabe8b86d063b216e1eb496d261b4050e6ba9b19` | `235427bf310d0f4f69691af15786a58f976b3fb8` | Selected and staged PR-01 integration |
| 6 | `cf65855f6216f6f89bfe70b4759d560f92e11551` | `3d894a00ed4c0f2c968c9f3580a4c20b532a4bec` | `95e71f20085144eda8c4c1686d280dd54e1eb985` | Delete duplicate authorities |
| 7 | `c796d42257248008f0fc912b161a65023982578e` | `cf65855f6216f6f89bfe70b4759d560f92e11551` | `0d459e21dd0c7eaf0b5119f3c99590fec4798191` | Close multi-unit consumers and ledgers |
| 8 | `e71224e6575732497b3646df39f43fd034752a00` | `c796d42257248008f0fc912b161a65023982578e` | `1be354c1e452603c9e7e9120b16222f85a8a31fe` | Close full acceptance evidence |

## 6. Commit-to-path ledger

The complete repository-relative A/M/D ledger is:

| Commit | Parent | Tree | Count | Status and complete paths |
|---|---|---|---:|---|
| `0f87e2bacdfdcbb7a06ddf993d066859d83d2fde` | `a59e84381ecc0c75807a64243cf02f525ce68b66` | `6a7f4998d68cc0719c6b2453e896dab07835ceb4` | 8 | A `tests/evidence/stage2_6/slice1_test_first_proof.md`<br>A `tests/fixtures/stage2_6_contract_schema.tsv`<br>A `tests/fixtures/stage2_6_dependency_dag.tsv`<br>A `tests/fixtures/stage2_6_provider_call_region_ledger.tsv`<br>A `tests/fixtures/stage2_6_route_state_real_geo_ledger.tsv`<br>A `tests/fixtures/stage2_6_scale_baseline.tsv`<br>A `tests/lib/stage2_6_contract_helpers.R`<br>A `tests/run_stage2_6_contract_tests.R` |
| `01a5e6874ea63433095944d58ac742cb32d81576` | `0f87e2bacdfdcbb7a06ddf993d066859d83d2fde` | `eea4926a2e80a2b26aaf4d990b15892fc335ee85` | 6 | A `R/scientific_scale_authority.R`<br>M `SOP_GEO_001_v0.8.1.R`<br>M `software_tree_manifest.tsv`<br>M `tests/lib/stage2_6_contract_helpers.R`<br>M `tests/run_current_engineering_contract_tests.R`<br>M `tests/run_stage2_6_contract_tests.R` |
| `9d4b5998aa50f2388c78f529dce24444ae6d8ee6` | `01a5e6874ea63433095944d58ac742cb32d81576` | `d37566e511da36ff66fb1278ecf5e9dd5f59c59d` | 3 | M `R/scientific_scale_authority.R`<br>M `software_tree_manifest.tsv`<br>M `tests/run_stage2_6_contract_tests.R` |
| `fabe8b86d063b216e1eb496d261b4050e6ba9b19` | `9d4b5998aa50f2388c78f529dce24444ae6d8ee6` | `41e1602f2ae542753cb23c98dddba8dc6254c34f` | 6 | M `SOP_GEO_001_v0.8.1.R`<br>M `software_tree_manifest.tsv`<br>M `tests/fixtures/stage2_6_dependency_dag.tsv`<br>M `tests/run_current_engineering_contract_tests.R`<br>M `tests/run_current_scientific_reporting_tests.R`<br>M `tests/run_stage2_6_contract_tests.R` |
| `3d894a00ed4c0f2c968c9f3580a4c20b532a4bec` | `fabe8b86d063b216e1eb496d261b4050e6ba9b19` | `235427bf310d0f4f69691af15786a58f976b3fb8` | 4 | M `R/scientific_scale_authority.R`<br>M `SOP_GEO_001_v0.8.1.R`<br>M `software_tree_manifest.tsv`<br>M `tests/run_current_engineering_contract_tests.R` |
| `cf65855f6216f6f89bfe70b4759d560f92e11551` | `3d894a00ed4c0f2c968c9f3580a4c20b532a4bec` | `95e71f20085144eda8c4c1686d280dd54e1eb985` | 7 | M `SOP_GEO_001_v0.8.1.R`<br>M `software_tree_manifest.tsv`<br>M `tests/run_current_engineering_contract_tests.R`<br>M `tests/run_current_scientific_reporting_tests.R`<br>M `tests/run_stage2_1_contract_tests.R`<br>M `tests/run_stage2_2_contract_tests.R`<br>M `tests/run_stage2_5_contract_tests.R` |
| `c796d42257248008f0fc912b161a65023982578e` | `cf65855f6216f6f89bfe70b4759d560f92e11551` | `0d459e21dd0c7eaf0b5119f3c99590fec4798191` | 4 | M `SOP_GEO_001_v0.8.1.R`<br>M `software_tree_manifest.tsv`<br>M `tests/run_current_engineering_contract_tests.R`<br>M `tests/run_stage2_6_contract_tests.R` |
| `e71224e6575732497b3646df39f43fd034752a00` | `c796d42257248008f0fc912b161a65023982578e` | `1be354c1e452603c9e7e9120b16222f85a8a31fe` | 2 | A `tests/evidence/stage2_6/slice8_acceptance_proof.md`<br>M `tests/run_stage2_1_real_geo_comparators.R` |
| `6bce8159186602d3f24a4727b8aa825e2dce580b` | `e71224e6575732497b3646df39f43fd034752a00` | `d1cb8c41f9d21354caf8921a924c29ac49159068` | 1 | A `validation/stage2_6_scale_authority_owner_report.md` |

No implementation commit modified `VERSION` or any path outside the frozen
surface.

## 7. Final module, load, capture, manifest, and composite identities

`R/scientific_scale_authority.R` is 765 lines, 28,745 bytes, SHA-256
`dab4a49f0744d25ee019f60b97f2f9a592f29956082d6ab9e86098a94647f845`.
`SOP_GEO_001_v0.8.1.R` is 15,109 lines, 577,360 bytes, SHA-256
`e3479a556097d7f64ac6fbb759a332c178cf568bb0b877ae5681e66fe06e9a39`.
`software_tree_manifest.tsv` is 12 lines/1,123 bytes, contains 11 runtime
entries, and has SHA-256/runtime composite
`83693f53e4f7d454d62e6f51d7e33df9c2d67f785288a96bc1a041ccfb366a46`.
The owner is loaded once into `scale_authority_module_environment`; only its
two public closures are captured into runtime, then the module environment is
removed. The unchanged integrity owner remains externally loaded first.

## 8. Exact public and private binding inventory

The exact public API set is:

1. `derive_expression_scale_fact(integrity_fact, evidence_bundle)`;
2. `validate_expression_scale_fact(scale_fact, integrity_fact, evidence_bundle)`.

Private constants are `STAGE2_6_EVIDENCE_FIELDS`,
`STAGE2_6_SCALE_FACT_FIELDS`, `STAGE2_6_BINDING_FIELDS`,
`STAGE2_6_INTEGRITY_FIELDS`, `STAGE2_6_NUMERIC_PROFILE_FIELDS`,
`STAGE2_6_INTEGRITY_PROVENANCE_FIELDS`, `STAGE2_6_PROVENANCE_FIELDS`,
`stage2_6_log2_pattern`, `stage2_6_quantile_pattern`, and
`stage2_6_explicit_log_pattern`. Private functions are
`stage2_6_scale_digest`, `stage2_6_scale_invalid`,
`stage2_6_stop_scale_invalid`, `stage2_6_scalar_text_or_null`,
`stage2_6_validate_integrity_input`, `stage2_6_validate_evidence_bundle`,
`stage2_6_numeric_profile_binding`, `stage2_6_text`,
`stage2_6_label_conflict_decision`, `stage2_6_count_abundance_decision`,
`stage2_6_microarray_log_linear_decision`,
`stage2_6_quantile_linear_decision`, `stage2_6_controlled_projection`,
`stage2_6_core_decision`, and `stage2_6_fact_payload`. They remain private in
the discarded isolated environment; no second public API exists.

## 9. Exact schemas, types, nullability, and IDs

Evidence schema ID is `SOP_GEO_SCALE_EVIDENCE_BUNDLE_V1`, with exact order:
`schema_id`, `scope_id`, `source_type`, `source_identity`, `technology`,
`context_text`, `authoritative_text`, `candidate_specific_authoritative`,
`sample_description_evidence`, `gsm_value_evidence`. The first seven textual
fields are non-missing character scalars; candidate-specific is a logical
scalar. Sample-description evidence is `NULL` or an exact completed data frame;
GSM evidence is `NULL` or the exact completed five-field list. Partial objects
are rejected.

Scale fact schema ID is `SOP_GEO_EXPRESSION_SCALE_FACT_V1`, with exact order:
`schema_id`, `scope_id`, `type`, `confidence`, `scale_id`, `scale_label`,
`transform_state`, `source_declared_wording`, `evidence`, `status`,
`numeric_profile_binding`, `provenance`. IDs/text/confidence are scalar
character values; controlled projection fields and status use
`NA_character_` when absent; evidence is a character vector; binding and
provenance are exact named lists. The owner enforces controlled types,
confidence `{high,medium,low}`, transforms `{none,
variance_stabilizing_transform,regularized_log,log_transformed}`, controlled
scale IDs, and all six frozen quantile-status values.

## 10. Four-field binding and digest encoding

The exact binding order is `integrity_fact_digest`, `numeric_profile_digest`,
`integrity_provenance_digest`, `integrity_variant`. Each digest is SHA-256 of
`serialize(object, connection=NULL, ascii=FALSE, version=3)`; the variant is
copied exactly. Provenance uses schema
`SOP_GEO_SCALE_AUTHORITY_PROVENANCE_V1` and records the exact encoding,
evidence-bundle digest, binding digest, decision digest, and fact-payload
digest. Re-derivation and `identical()` validation reject stale or mismatched
facts.

## 11. Evidence adapters and bundle construction

Acquisition, parser, series-matrix, sample-description, and GSM VALUE adapters
remain outside the owner. They complete immutable observations and construct
the exact evidence bundle at each caller. The owner neither retrieves nor
normalizes external metadata. `source_identity` and `scope_id` bind each
bundle to its integrity fact; incomplete sample or GSM consensus cannot be
promoted. Tests C, F, G, J, and N prove exact construction, absence handling,
binding, and immutable inputs.

## 12. Decision precedence and staged-reclassification equivalence

The frozen decision order is preserved: conflicting explicit labels;
estimated/normalized conflict; NCBI uniform raw; compatible labeled raw;
MAS5; labeled estimated counts; TPM; FPKM/RPKM; CPM; VST; rlog; explicit
processed log; count-like unknown; numeric processed-log-like; linear
abundance unknown; transformed unknown. Numeric-profile incompatibility lowers
or conflicts rather than overriding evidence.

Staging applies the initial completed bundle, then complete sample-description
evidence, then complete GSM log2 consensus, then the bounded quantile-linear
assessment. Quantile status distinguishes unsupported context, missing primary
metadata, missing complete GSM consensus, explicit-log conflict,
numeric-profile mismatch, and eligible. This reproduces the accepted final
scale consequences while keeping acquisition and route eligibility outside
the owner. The 21-row frozen scale capture is 21/21 exact.

## 13. Route-labelled DAG and transitive-cycle proof

The final fixture contains 39 labelled edges. Each PR route is ordered
observations → mapping → integrity → scale → policy → route selection →
annotation/collapse and reporting/serialization → terminal translation.
PR-03 multi inserts unit-scoped derivation and multi-unit consistency policy.
Topological traversal and transitive reachability prove that integrity precedes
scale, no scale-to-integrity reverse path exists, and neither orchestration nor
route-selection dependencies enter the owner. Direct group B closes all four
dependency assertions; the graph is acyclic.

## 14. Final 48-row migration ledger

The complete ledger is:

| Row | Disposition | Region | Final responsibility |
|---|---|---|---|
| D01 | KEEP | `stage2_5_profile_matrix` | integrity numeric profile |
| D02 | KEEP | `stage1_affix_scale_token` | mapping affix helper |
| D03 | KEEP | `stage1_remove_terminal_scale_suffix` | mapping affix helper |
| D04 | KEEP | `stage1_project_boundary_affixes` | mapping affix helper |
| D05 | KEEP | `stage1_map_sample_headers` | mapping recipe |
| D06 | KEEP | `build_sample_mapping` | mapping composition |
| D07 | KEEP | `derive_validated_gsm_mapping_fact` | mapping fact owner |
| D08 | KEEP | `classify_study` | technology source evidence |
| D09 | MOVE | `stage1_controlled_scale` | owner-private decision |
| D10 | KEEP | `extract_complete_log2_description_consensus` | sample-description adapter |
| D11 | MOVE | `classify_expression_scale` | owner-private decision |
| D12 | MOVE | `assess_quantile_linear_microarray` | owner-private decision |
| D13 | KEEP | `normalize_gsm_value_description` | GSM evidence adapter |
| D14 | KEEP | `summarize_gsm_value_description_audit` | GSM evidence adapter |
| D15 | KEEP | `extract_gsm_value_description` | GSM evidence adapter |
| D16 | KEEP | `retrieve_gsm_value_descriptions` | GSM evidence acquisition |
| D17 | KEEP | `rank_supplementary_files` | inspection order |
| D18 | KEEP | `bind_supplementary_candidate_evidence` | candidate evidence adapter |
| D19 | KEEP | `identify_expression_columns` | parser column discovery |
| D20 | KEEP | `parse_expression_table` | parsed candidate owner |
| D21 | KEEP | `validate_supplementary_candidate` | candidate-local policy |
| D22 | KEEP | `make_route_result` | route transport |
| D23 | KEEP | `select_unique_validated_supplementary` | route candidate policy |
| D24 | KEEP | `collapse_expression` | annotation/collapse |
| D25 | DISPLAY_ONLY | `build_methods_draft` | report display |
| D26 | DISPLAY_ONLY | `human_readable_expression_scale` | report display |
| D27 | DISPLAY_ONLY | `build_review_notes` | report display |
| D28 | DISPLAY_ONLY | `build_run_summary` | report display |
| D29 | DISPLAY_ONLY | `build_applicable_limitations` | report display |
| D30 | DISPLAY_ONLY | `create_log2_copy` | visualization copy |
| D31 | SERIALIZE_ONLY | `build_run_manifest_record` | machine serialization |
| D32 | SERIALIZE_ONLY | `build_artifact_inventory` | machine serialization |
| D33 | SERIALIZE_ONLY | `validate_machine_record_schema` | machine schema validation |
| N01 | NEW | evidence-bundle validation | owner-private validation |
| N02 | NEW | `derive_expression_scale_fact` | owner public derive |
| N03 | NEW | `validate_expression_scale_fact` | owner public validate |
| R34 | KEEP | early mapping prerequisite scale ID | mapping prerequisite |
| R35 | COMPARE_ONLY | candidate minimum | candidate policy |
| R36 | COMPARE_ONLY | PR-02 raw-high minimum | PR-02 policy |
| R37 | COMPARE_ONLY | multi-unit consistency | multi-unit policy |
| R38 | KEEP | selected initial consumer | owner consumer |
| R39 | KEEP | staged sample-description consumer | owner consumer |
| R40 | DELETE_DUPLICATE | manual quantile scale list | deleted |
| R41 | DELETE_DUPLICATE | post-classifier microarray mutation | deleted |
| R42 | TERMINAL_TRANSLATION_ONLY | final low-confidence review | terminal translation |
| R43 | KEEP | route transport | fact transport |
| R44 | COMPARE_ONLY | multi-unit output equivalence | output policy |
| R45 | SERIALIZE_ONLY | top-level QC/profile manifest projection | serialization |

All 48/48 rows have an explicit disposition; no unresolved row remains.

## 15. Baseline-to-final whole-tree denominator reconciliation

The final tree was independently reparsed; baseline counts were not copied
from attempt 1. The method is identical to the accepted evidence method:
parse the exact manifest first, parse every listed first-party runtime file
with R `parse(path, keep.source=TRUE)`, obtain `getParseData`, count all
`FUNCTION` tokens and all `SYMBOL_FUNCTION_CALL` tokens, then reconcile the
frozen scale-bearing symbol ledger against those parser tokens. Parser-token
counts include named and anonymous functions.

| Frozen universe | Baseline | Additions | Removals | Final | Disposition and exact arithmetic |
|---|---:|---:|---:|---:|---|
| Runtime manifest artifacts | 10 | 1 | 0 | 11 | Added only `R/scientific_scale_authority.R`; `10+1-0=11` |
| Physical production `FUNCTION` tokens | 484 | 17 | 1 | 500 | Owner contributes 17; entrypoint contracts 365→364; unchanged modules retain 119; `484+17-1=500` and `119+17+364=500` |
| Entrypoint `FUNCTION` tokens | 365 | 0 | 1 | 364 | `365+0-1=364` |
| Owner `FUNCTION` tokens | 0 | 17 | 0 | 17 | `0+17-0=17` |
| Direct named production-call multiset | 9,525 | 296 | 13 | 9,808 | Callee-frequency multiset delta; `9525+296-13=9808` |
| Entrypoint direct-call multiset | 7,105 | 34 | 94 | 7,045 | `7105+34-94=7045` |
| Owner direct calls | 0 | 343 | 0 | 343 | `0+343-0=343` |
| Scale-responsibility named definitions | 33 | 17 | 3 | 47 | Removed legacy D09/D11/D12 symbols; added all 17 owner-local/public named functions; `33+17-3=47` |
| Scale-relevant direct calls | 88 | 59 | 9 | 138 | Retained frozen callees contribute 79, removed D09/D11/D12 calls were `3+5+1=9`, owner callees contribute 59; `88+59-9=138` and `79+59=138` |

For direct calls, the full-tree source-bucket identity also closes as
`2,420 unchanged-module calls + 7,045 entrypoint calls + 343 owner calls =
9,808`. The full-tree callee multiset is the additions/removals authority;
source-bucket counts independently corroborate its final total. For physical
function tokens, file-origin cardinality is used because every parser token has
the same literal text `function`; no semantic identity is inferred from line
movement.

The independently generated final parser inventory
`/tmp/sop_geo_stage2_6_correction_final_parser_inventory.tsv` is 13 lines/535 bytes,
SHA-256
`c048dd315aa1350b38139d6cde83e9cc395617f3c582541f64fddd527995ab76`.
The same-method parser `/tmp/sop_geo_stage2_6_correction_inventory.R` is 39
lines/1,409 bytes, SHA-256
`97c5aeda3d5633be4e22501b0ca3d6cd378f3b9e80ea7780a9110d84ae7cf03b`.
The accepted-baseline parser inventory
`/tmp/sop_geo_stage2_6_correction_baseline_parser_inventory.tsv` is 12
lines/488 bytes, SHA-256
`e7347ef501d3f03d25e6049aa4047693e2067e620ab319c849e79956df92568e`.
The 47-definition/138-call reconciliation ledger
`/tmp/sop_geo_stage2_6_correction_scale_universe.tsv` is 51 lines/2,118 bytes,
SHA-256
`8dd12edb6bb0950b3c6d147350f1de19c29d9f375e47d944fd45d9456c1175a1`.
The complete call-delta ledger
`/tmp/sop_geo_stage2_6_correction_call_delta.tsv` is 1,129 lines/42,401 bytes,
SHA-256
`8123201c0352664510b27540a713913432c2d6e809d3749da1e859aea7439c44`.

The remaining frozen, non-parser cardinalities remain closed: dynamic sites
6/6, vocabulary records 78/78, evidence classes 12/12, lifecycle traces 11/11,
derivation/comparison regions 9/9, mutation/I/O/global-state classes 14/14,
failure/review sites 15/15, and coverage-risk rows 24/24. Their disposition is
KEEP/MOVE/COMPARE/DELETE as recorded in the 48-row migration ledger, not a
false claim that the final physical token counts equal the baseline.

## 16. Unique provider and duplicate deletion

Final production has exactly one definition of
`derive_expression_scale_fact` and one of
`validate_expression_scale_fact`. It has zero definitions of the legacy
providers `stage1_controlled_scale`, `classify_expression_scale`, and
`assess_quantile_linear_microarray`. Only R40 and R41 duplicate final-scale
authorities were deleted; adapters, policy comparisons, display translation,
and serialization projections remain in their frozen owners.

## 17. Integrity externality and no-reprofile proof

The scale owner accepts a completed Stage 2.5 integrity fact and verifies its
exact 16-field schema, profile, provenance, source, mapping binding, and scope.
It never calls the raw matrix profiler, never derives integrity, and never
alters matrix bytes. Numeric-profile binding uses the already-owned profile.
There is no reverse DAG edge, provider call, or raw-profile call inside the
owner. J-01 through J-04 and the inherited integrity suite prove exact binding,
no reprofiling, stale rejection, and unchanged matrices.

## 18. Immutability, staleness, mutation, I/O, and global state

Owner derivation hashes both inputs before work and verifies them afterward.
Validation re-derives from exact inputs and rejects mutations to integrity,
numeric profile, provenance, evidence, scope, and source identity. Evidence,
fact, binding, and provenance names/order are sentineled. Direct N-01 through
N-05 close deterministic digest, immutability, evidence immutability, mutation
rejection, and stale binding. Static and runtime sentinels prove no network,
file read/write, package attachment, environment lookup, options, working
directory, global constant mutation, input/matrix mutation, logging,
publication, terminal exit, or lifecycle-state side effect in the owner.

## 19. Exact route traces

- PR-01: observations → mapping → integrity → initial owner fact → optional
  complete sample-description fact → low-microarray complete GSM evidence →
  bounded quantile fact → external fallback/source policy → downstream.
- PR-02: observations → mapping → integrity → owner fact → external raw/high
  minimum comparison → source selection → downstream.
- PR-03 ordinary: per-candidate P0/M1/P1/M2 → integrity → owner fact → local
  candidate validity → ambiguity/source selection → downstream.
- PR-03 multi: per-unit P0/M1/P1/M2 → per-unit integrity → per-unit owner fact
  → external scale consistency comparison → unchanged unit/population route
  policy → downstream.
- Metadata-only has no integrity fact and therefore no scale fact.

## 20. Candidate, policy, multi-unit, and failure-owner separation

The owner derives immutable facts only. Candidate validity, minimum confidence,
PR-02 raw/high rules, equivalent-candidate comparison, ambiguity, source
selection, multi-unit consistency, failure/review ownership, terminal wording,
visualization copies, and serialization remain outside. Low confidence is
preserved as a fact and rejected only by local policy. Unequal unit scales are
not rewritten; equal scales may be compared for route consistency. Groups K,
L, M, O, and P prove the boundary.

## 21. All 78 direct cases and 228 assertions by name

| Group | Case (assertions) |
|---|---|
| A | A-01 unique derive binding (3); A-02 unique validate binding (3); A-03 deterministic module load (3); A-04 no second public API (3) |
| B | B-01 integrity precedes scale (3); B-02 no reverse integrity edge (3); B-03 no orchestration import (2); B-04 no route selector import (2) |
| C | C-01 exact ten-field evidence bundle (4); C-02 exact twelve-field scale fact (4); C-03 exact controlled four-field projection (3); C-04 exact types order and nullability (3) |
| D | D-01 NCBI raw high (3); D-02 labeled raw compatible (3); D-03 raw shape conflict (3); D-04 strict estimated fractional (3); D-05 quantifier-only rejected (3); D-06 estimated-normalized conflict (3) |
| E | E-01 TPM (3); E-02 FPKM (3); E-03 RPKM (3); E-04 CPM (3); E-05 negative abundance conflict (3) |
| F | F-01 processed log2 (3); F-02 complete sample-description log2 (3); F-03 incomplete consensus ignored (3); F-04 VST and rlog preserved (3) |
| G | G-01 MAS5 linear (3); G-02 complete quantile eligible (4); G-03 primary metadata missing (3); G-04 GSM consensus missing (3); G-05 explicit-log and numeric mismatch (3) |
| H | H-01 multiple labels (3); H-02 count-normalized conflict (3); H-03 count-like unknown (3); H-04 linear unknown (3); H-05 transformed unknown (3); H-06 low remains low (3) |
| I | I-01 one exact early ID (3); I-02 ambiguous early ID absent (3); I-03 mapping-affix use only (3); I-04 final fact cannot remap (3) |
| J | J-01 exact profile binding (3); J-02 no raw-profiler call (3); J-03 stale integrity rejected (3); J-04 exact matrix unchanged (3) |
| K | K-01 PR-01 order (3); K-02 PR-02 order (3); K-03 PR-03-ordinary order (3); K-04 PR-03-multi order (3); K-05 metadata-only has no scale fact (3) |
| L | L-01 accepted fact consumed (3); L-02 low rejected locally (3); L-03 equivalent candidates compared downstream (3); L-04 ambiguous route blocks outside owner (3) |
| M | M-01 per-unit fact cardinality (3); M-02 equal scales consistent (3); M-03 unequal scales unchanged (3); M-04 no unit/population rewrite (3) |
| N | N-01 deterministic provenance digest (4); N-02 integrity input immutable (4); N-03 evidence bundle immutable (3); N-04 mutation rejected (4); N-05 stale binding rejected (3) |
| O | O-01 reports compare/consume only (3); O-02 serialization exact (3); O-03 terminal translation outside owner (2); O-04 visualization copy outside owner (2) |
| P | P-01 route/source unchanged (3); P-02 annotation/collapse unchanged (3); P-03 schemas status claims unchanged (2); P-04 VERSION/release boundary unchanged (2) |
| Q | Q-01 all inherited direct denominators (2); Q-02 current-runtime log identities (2) |
| R | R-01 GSE325374 (2); R-02 GSE164073 (2); R-03 GSE186775 (2); R-04 GSE188397 (2) |

Case arithmetic is
`4+4+4+6+5+4+5+6+4+4+5+4+4+5+4+4+2+4=78`; assertion arithmetic is
`12+10+14+18+15+12+16+18+12+12+15+12+12+18+10+10+4+8=228`.
Final result: 78/78 cases and 228/228 assertions PASS, numeric tolerance NONE;
log SHA-256
`1ac72fe93f20efda7a41e11c59e84420efd3a580421f1a6c09ca13fe8af3f06d`.

## 22. Inherited acceptance results

| Suite | Result | Log SHA-256 |
|---|---|---|
| Stage 2.5 | 100/100; 229/229 PASS | `eff84affae6d6c89981b352e2bc2d39c3b8016b2bdcd904d687828488bd9d699` |
| Stage 2.4 | 71/71; 172/172 PASS | `ed853d3f9989465ece37c7e823b8a8e88190aec9473dc421926998db304d9f06` |
| Stage 2.3 | 40/40 conformance; 52/52 controlled PASS | `30308efe62facd7a6e1bb52f458c75caab4478bcc407c13f59203ee7e9dbc554` |
| Stage 2.2 | 27/27 PASS | `b6c82f48a4f378ac8e9832116b7309763412e5af37879e852e66c836b7a14435` |
| Stage 2.1 | 30/30 PASS | `5c9b49f27bcd036ed8693a7731915f02aa71c1973bad2d9290986b7eea4adf3a` |
| Stage 1 current source | 177/177 PASS | `29039fb2ba641596177b6a3457528837c21661f2b5091eb4c175bc9cd4bff8a7` |

No inherited denominator was changed, skipped, or tolerated.

## 23. Four offline real-GEO comparator results

| GSE/route | Frozen route consequence | Generation log SHA-256 | Candidate manifest SHA-256 | Result |
|---|---|---|---|---|
| GSE325374 / PR-01 | T=A=20 | `31896e82722616e08849b019edb4d2f2030644867dc32126f27799174beb3ced` | `74dec388f2ef9f59f8d34b17815a620b6d549f0867b036e037ba39465340014d` | exact PASS |
| GSE164073 / PR-02 | T=A=18 | `15b999b5a075aa092bec1d474c6de60aa5d0813a81bb7f0d429e0c6db9fe5171` | `4490381d5d80fcb1a0987870be6f07b1055686d2a9f39d20c4c504e007b26841` | exact PASS |
| GSE186775 / PR-03 ordinary | T=A=34; 33394x34 | `a160bd3e82de745d364143c6f85ae3344c0bb16e3342900d32427b0a4ca6b50a` | `7402509a997d84ec9fdf1bb751208fa70939532ceceb085aa1998a0975eb8f23` | exact PASS |
| GSE188397 / PR-03 multi | T=19,A=7,X=12; units 5+2 | `cf6324187cf9f088a050641e9324fa1a20e282a030d375d270c1c78282e45702` | `752f82e40cff8f13d6cc7e04bd717512463b6cf70c685d9eaef6a48a6a2da19b` | exact PASS |

Comparator result is 4/4 PASS with tolerance NONE; log SHA-256
`8405e8e781c8c8a29d1a39f6604b0f4223e70b9daabf5db3f3757748578b4019`.
All candidates were freshly generated offline from the frozen local sources;
no GEO refresh or network source was used.

## 24. Exact evidence surfaces

For all four routes, comparison closed exact source identity and checksums;
validated GSM mapping and population/unit identity; matrix structure, values,
dimensions, numeric profile, integrity binding and provenance; immutable scale
fact, controlled projection, evidence and provenance; annotation identities;
collapse matrices and feature identities; output tables, manifests, statuses,
schemas, and claims. Accepted baseline checksums remained 184/184 and frozen
source checksums 21/21. Candidate generation captured the current composite
`SOP_GEO_SOFTWARE_TREE_SHA256_V1:83693f53e4f7d454d62e6f51d7e33df9c2d67f785288a96bc1a041ccfb366a46`.

## 25. Strict equivalence and unauthorized-delta ledger

Numeric tolerance is `NONE`; unauthorized observable deltas are `0`.
Candidates were compared only with accepted Stage 2.5 frozen baselines, never
with attempt 1 or with another candidate. A prior Stage 2.5 candidate was
correctly rejected as stale against the 11-file runtime closure; rejection log
SHA-256 is
`1c836528f92622fd0f874dcb6ffd047876c3958716bce46416d399e56b407bcf`.
No scale, route, mapping, annotation, collapse, output, schema, status, or claim
delta was waived.

## 26. Git closure and report-only commit proof

Immediately before report creation, implementation HEAD was
`e71224e6575732497b3646df39f43fd034752a00`, tree
`1be354c1e452603c9e7e9120b16222f85a8a31fe`, and Git state was
clean/clean/none. This primary report is the only path introduced after Slice
8. The final report-only commit changes only
`validation/stage2_6_scale_authority_owner_report.md`; therefore its parent
contains all accepted runtime/test/evidence bytes and its diff contains no
runtime byte. Final commit/tree/status/tag/upstream/submodule identities are
recorded independently in the external handoff because a report cannot contain
the hash of the commit that contains itself.

## 27. Authorization boundary and excluded-material attestation

No content from `SOP-GEO-001开发归档与对话交接 - 总结5` or renamed copies,
`SOP_GEO_expression_pipeline_v0.4.15.R`,
`SOP_GEO_expression_pipeline_v0.5.0-dev.R`, or historical
`geo_expression_downloader.R` was opened, read, parsed, searched, hashed as
authority, cited, or used. No later Stage 2 domain, Stage 3, version allocation,
push, PR, merge, tag, RC, release, or publication work was started.

## 28. Report identity

The absolute path, line count, byte count, SHA-256, report-only commit, and
final tree are supplied in the external handoff after this immutable report is
committed and independently measured.

## 29. Reimplementation addendum disclosures

### 29.1 Addendum identity and violation evidence

The addendum identity is 583 lines, 20,576 bytes,
`4c1da671dd4ca3ebf7f1690dd1b540437fcd8478ea79fef5fd9c9de022a155ec`;
it was read completely in this fresh WSL Codex session. Accepted attempt-1
chronology was owner creation 16:35:05, fixtures 16:47:46, runner 16:51:48,
with the complete mutation matrix first in `906daca...`. Accepted commit order
was `3857bef...` production, `aa9784c...` tests, `906daca...` mutation matrix,
and `ca8901e...` report. Production preceding the frozen test surface is the
accepted violation; final attempt-1 green output did not cure it.

### 29.2 Attempt-1 preservation and fresh ancestry

Attempt 1 remains byte-for-byte at
`ca8901e4dfeb65912c33c3caf479919e1a06fff2` /
`69afc14813855413611e301b10508a2ee0f54c23`; it was not amended, reset,
renamed, tagged, merged, or otherwise changed. The new branch point and merge
base are exactly `a59e84381ecc0c75807a64243cf02f525ce68b66`.
`git merge-base --is-ancestor ca8901e... HEAD` returns nonzero. All production
mutation descends from Slice 1.

### 29.3 Clean-room Slice 1 ledger and first mutation

Slice 1 used only the addendum, frozen contract, corrected accepted evidence,
inherited accepted authorities, accepted Stage 2.5 source/behavior, and frozen
baseline captures. Before its commit, no attempt-1 production, tests,
fixtures, report, diff, or content was read or searched; only authorized Git
metadata was inspected.

The first repository content creation was
`tests/fixtures/stage2_6_contract_schema.tsv` at
`2026-08-10 17:54:46.160102406 -0400`, followed by the helper at
17:55:15 and runner at 18:00:09. Production diff against the accepted baseline
was empty through Slice-1 commit `0f87e2b...`; the commit contains only eight
test/fixture/evidence paths.

The exact five fixtures are:

1. `tests/fixtures/stage2_6_contract_schema.tsv`;
2. `tests/fixtures/stage2_6_dependency_dag.tsv`;
3. `tests/fixtures/stage2_6_scale_baseline.tsv`;
4. `tests/fixtures/stage2_6_provider_call_region_ledger.tsv`;
5. `tests/fixtures/stage2_6_route_state_real_geo_ledger.tsv`.

The runner is `tests/run_stage2_6_contract_tests.R`; its helper is
`tests/lib/stage2_6_contract_helpers.R`. Inventory independently proved
78/78 uniquely named cases and 228/228 registered assertions, exit 0; log
84 lines/2,652 bytes, SHA-256
`022ccad5db6cdf1e3f1c81d5dfe6471f1ab2f89ce1cf0a59942258fbf0e4782f`.
Untouched Stage 2.5 production then honestly executed all 78 cases: 23 passed,
55 failed, 81 assertions reached, 228 registered, exit 1/RED; log 93
lines/4,996 bytes, SHA-256
`6550764d2bc2a09a632f1dff7d7472b0a79fdb7aa37451aff4b7a7a36f4ba020`.
The independent 21-row baseline capture passed 21/21, SHA-256
`b8966c49ea5111f169e870a054a10ed2c8d9f0603096e7f60c9f30c0f88ff40f`.

### 29.4 Per-slice tests and log identities

| Slice | Direct result at exact committed tree | Current-source result | Direct/current log SHA-256 |
|---:|---|---|---|
| 1 | 78 executed, 23 PASS; honest RED | untouched baseline | `6550764d...ba020` / production no-change |
| 2 | 78 executed, 30 PASS; 91 reached; RED | 177/177 PASS | `ed5955d1f35fa58f851d18500f5f47be08cf6d4d65fa49489912600f890a3c00` / `5ff78c3266cecb34264703b53264def7fab3f8587d8a560eedc9583291266b4e` |
| 3 | 78 executed, 71 PASS; 222 reached; RED | 177/177 PASS | `6cbd1add5996dff3397b464f8dd599e3e8b1c554b610308d6423340ed0a93683` / `08c61d8fce1a13d8e68d6b885fc31da8447ab400e4e074b2bbe4a84fcdd1200b` |
| 4 | 78 executed, 75 PASS; 226 reached; RED | 177/177 PASS | `b66172b97675036b1f16c7eae7e5fb0dfa0b498fc13bcc867be07df52f6a3541` / `4e05d9877b7b33558e916fa189be8ee8486eea0d10cdd9dae00c2e8322181c02` |
| 5 | 78 executed, 76 PASS; 226 reached; RED | 177/177 PASS | `d5c2e1432d86d0380f82ac3a6a81ae016880e88ac09c51a3b88cdf0de46e0ab9` / `b201465487d46389b3fccb1412806fa8acb2c6b9707de47da3c74abe9afb5150` |
| 6 | 78 executed, 76 PASS; 226 reached; RED | 177/177 PASS | `d5c2e1432d86d0380f82ac3a6a81ae016880e88ac09c51a3b88cdf0de46e0ab9` / `e04273d1957b1cbd033002648decb414af140c93cd13746e04debfd73d122bd0` |
| 7 | 78/78; 228/228 PASS | 177/177 PASS | `1ac72fe93f20efda7a41e11c59e84420efd3a580421f1a6c09ca13fe8af3f06d` / `c09dde9778fb846d7dc868699be902c9cf824bd64f645bff4f4d866d18162816` |
| 8 | full direct/inherited/real-GEO PASS | 177/177 PASS | final identities in Sections 21–23 |

The commits, parents, trees, and paths for every row are in Sections 5–6.
Every boundary was coherent; an intermediate RED represented responsibilities
assigned to later slices, not an ignored defect in the active slice.

### 29.5 Post-Slice-1 attempt reference-use ledger

After Slice 1 was committed, only bounded attempt-1 production diffs for the
three authorized production paths (owner, entrypoint, manifest) were viewed as
non-authoritative coding reference. No attempt-1 test, fixture, report, or
expected output was read; no attempt result was used as authority, comparator,
baseline, or acceptance proof. No attempt commit was merged, rebased, or
cherry-picked.

### 29.6 Inherited-runner mechanical mutation audit

- `tests/run_current_engineering_contract_tests.R`: updated exact entrypoint
  line/hash expectations, added test-local owner adapters, and retained the
  Stage anchor; no denominator or expectation reduction.
- `tests/run_current_scientific_reporting_tests.R`: extracts the owner through
  test-local wrappers and asserts the final owner type; display/reporting
  behavior remains unchanged.
- `tests/run_stage2_1_contract_tests.R`: mechanically changed the oracle anchor
  from the deleted legacy projection to owner derivation.
- `tests/run_stage2_2_contract_tests.R`: mechanically updated the exact runtime
  list from 10 to the authorized 11 artifacts.
- `tests/run_stage2_5_contract_tests.R`: routes test scale facts through the
  Stage 2.6 API while preserving 100 cases/229 assertions.
- `tests/run_stage2_1_real_geo_comparators.R`: recognizes and verifies exactly
  one new owner in the current 11-file runtime closure; comparator expectations
  and tolerance remain exact.
- `tests/run_stage2_6_contract_tests.R`: bounded contract-expressing corrections
  fixed K-05 newline scope, O-02 exact fact-variable matching, F-03/G-05 setup,
  and the frozen DAG policy name; case/assertion arithmetic never changed.
- Stage 2.4 and Stage 2.3 runners were not modified.

Across all inherited-runner edits: denominator reduction 0; expectation
relaxation 0; skip/bypass 0; numeric tolerance addition 0; broad fixture
regeneration 0. Fixtures were corrected only where required to express the
frozen contract.

### 29.7 Post-Slice-1 runner and fixture correction ledger

| Correction | Commit and path | Pre-correction expression problem | Frozen authority | Exact post-correction effect | Delta ledger |
|---|---|---|---|---|---|
| F-03 | `9d4b5998aa50f2388c78f529dce24444ae6d8ee6`; `tests/run_stage2_6_contract_tests.R` | The third assertion required `NA` scale ID even though absent sample consensus must be ignored while the unchanged numeric-compatible low result still has its accepted controlled projection. | Contract §§1, 8, 17 F-03 and Slice 1 exact-current-object capture; corrected evidence §§9.2 and 25 F-group. | Requires exact `processed_signal_intensity`; does not promote confidence or add sample evidence. | cases 0; assertions 0; frozen behavior 0; relaxation 0; skip/bypass 0; tolerance 0; regeneration 0; implementation-derived expectation 0 |
| G-05 | `9d4b5998aa50f2388c78f529dce24444ae6d8ee6`; `tests/run_stage2_6_contract_tests.R` | `integer_small` did not express the frozen incompatible numeric-profile branch for a quantile-linear mismatch. | Contract §§8, 17 G-05; corrected evidence quantile statuses and F06 failure row. | Uses `negative_small`, which independently exercises exact `numeric_profile_mismatch`; expected status/confidence are unchanged. | cases 0; assertions 0; frozen behavior 0; relaxation 0; skip/bypass 0; tolerance 0; regeneration 0; implementation-derived expectation 0 |
| DAG policy name and dependency-DAG fixture | `fabe8b86d063b216e1eb496d261b4050e6ba9b19`; `tests/fixtures/stage2_6_dependency_dag.tsv` | Two PR-02 edges named the compare-only responsibility `pr02_raw_high_minimum` rather than the frozen policy boundary. | Contract PR-02 DAG/policy separation and K-02; corrected evidence PR-02 lifecycle plus R36 compare-only disposition. | Both exact rows now use `pr02_raw_high_minimum_policy`; edge count/order/mode remain unchanged. | cases 0; assertions 0; frozen behavior 0; relaxation 0; skip/bypass 0; tolerance 0; regenerated rows 0 (two bounded cells); implementation-derived expectation 0 |
| K-05 | `fabe8b86d063b216e1eb496d261b4050e6ba9b19`; `tests/run_stage2_6_contract_tests.R` | A regex over one newline-containing blob had ambiguous line scope for the metadata-only/derive sentinel. | Contract K-05 and corrected evidence PR-01 metadata-only trace: no integrity, therefore no scale fact. | Applies the same forbidden pattern to individual production lines and rejects if any line matches; no route consequence changed. | cases 0; assertions 0; frozen behavior 0; relaxation 0; skip/bypass 0; tolerance 0; regeneration 0; implementation-derived expectation 0 |
| O-02 | `c796d42257248008f0fc912b161a65023982578e`; `tests/run_stage2_6_contract_tests.R` | The alternation recognized only literal `scale_fact` or legacy `scale_class`, not all exact route-scoped names ending in `scale_fact`. | Contract O-02 and serialization boundary; exact machine-owner hashes remain frozen. | Requires `expression_scale = <alnum_or_underscore>scale_fact$type`; it broadens variable-name recognition only and still requires the final fact field exactly. | cases 0; assertions 0; frozen behavior 0; relaxation 0; skip/bypass 0; tolerance 0; regeneration 0; implementation-derived expectation 0 |

Aggregate correction closure:

```text
Direct denominator reduction:       0
Expected-behavior relaxation:       0
New skip/bypass:                    0
Numeric tolerance:                  0
Broad fixture regeneration:         0
Implementation-derived expectation: 0
```

Every correction is visible in one of the existing immutable commits above;
this decision-layer correction changes none of those bytes or commits.

### 29.8 Final reimplementation attestations

Attempt-1 ancestry commits: 0. Slice-order violations: 0. Unresolved migration
rows: 0. Duplicate final providers: 0. Direct denominator reductions: 0.
Inherited denominator reductions: 0. Tolerances: NONE. Unauthorized observable
deltas: 0. Runtime I/O/global-state violations: 0. The preserved attempt branch
is unchanged. All original completion, runtime, Git, exclusion, and
authorization attestations remain binding and are satisfied. This work stops
at Stage 2.6 and awaits decision-layer review.

## 30. Decision-layer evidence correction

Correction substantive assessment: NONE — REPORT EVIDENCE COMPLETION ONLY

Decision-layer acceptance returned only the report evidence. Production,
tests, fixtures, Slice 1/8 evidence, manifest, and VERSION were not rejected
and remain byte-identical to tree
`d1cb8c41f9d21354caf8921a924c29ac49159068` outside this report. The correction
adds the independently recomputed inventories, complete nine-commit path
ledger, post-Slice-1 correction chronology, and complete Stage 2.5 start-gate
evidence. The correction commit is report-only and is identified externally
after the report is committed.
