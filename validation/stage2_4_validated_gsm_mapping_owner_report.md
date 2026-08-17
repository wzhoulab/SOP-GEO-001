STAGE_2_4_IMPLEMENTATION_COMPLETE — PASS

# SOP-GEO-001 Stage 2.4 Validated GSM Mapping Ownership Report

## 1. Outcome

Stage 2.4 established one lower stateless canonical-GSM identity primitive and
one production owner of validated GSM mapping facts. PR-01, PR-02, PR-03
ordinary, and PR-03 multi-unit execution now transport one immutable mapping
fact through route selection, coverage, publication, serialization, and
reporting. The only product-behavior change is the R-01 correction: a header
containing multiple distinct GSM tokens is rejected as ambiguous instead of
being accepted by first-token extraction. The R-02 decision supplement also
formally authorizes exactly one public subset/view API. Its bounded correction
projects an already validated GSE-wide fact onto an explicit authoritative
unit roster without running a mapping recipe or changing scientific identity.

```text
Stage 2.4 direct:               71/71 PASS
Stage 2.3 conformance:          40/40 PASS
Stage 2.3 controlled matrix:    52/52 PASS
Stage 2.2 conformance:          27/27 PASS
Stage 2.1 conformance:          30/30 PASS
Stage 1 current-source:        177/177 PASS
Real-GEO comparators:             4/4 PASS
Unauthorized observable deltas:     0
Numeric tolerance:                NONE
```

This is an implementation result for decision-layer review. It does not accept
the Stage, merge the branch, begin Stage 2.5, or alter the formal v0.8.1 release.

## 2. Authority/read ledger

Every required authority was identity-verified and read completely before
repository mutation. No same-named substitute or excluded historical source
was used.

| Authority | Exact identity |
| --- | --- |
| Stage 2.4 frozen modification contract; 1,494 lines; 51,825 bytes | `7fd4e79869182cabe0f87d7188ca518d666fc74d16c12a7e652edd513eaaf3fc` |
| Accepted Stage 2.4 pre-contract evidence; 602 lines; 47,350 bytes | `2a538f66fd9f05b653da8e44a22e564725474936ded044c663faf3b584cb1dad` |
| Stage 2.4 reconnaissance directive; 518 lines; 26,584 bytes | `401fa8b859b55286ef54e14b3f8916baf7aa9b08c00c397cd29547703daa16f8` |
| Accepted Stage 2.3 implementation report; 391 lines; 18,678 bytes | `2b94062f63f1e5e01a0b993f457c5f2785f0372d37996ef76cb1f215fc0d1266` |
| Stage 2.3 frozen contract; 1,562 lines | `cf900b12c84ebb0dd83bbe70c9b4c1e2a1f2d6ddd33a4dd2261676e7a612febf` |
| Stage 2.3 pre-contract report; 846 lines; 47,338 bytes | `ff628c85c596260065f68eb19117767ccdffbb95a5f34613cd7af181eb7a8173` |
| Stage 2.3 pre-contract directive | `052e885b99dbf647c5f88f0aecd0e2f0fa9ce077e41394c5c54969a53bb41bdd` |
| Exact U1–U12 / Stage 1 / Stage 2 handoff PDF | `248556b27e0ae5e93d954f36d4046a816067b1e40a61c2dcb742cdf2380fc3a3` |
| Stage 2.2 pre-contract evidence | `ea09939f76167fbd8f13f29e14fab04ce9399e540b0c1445ec52b6dab76d0a31` |
| Stage 2.2 frozen contract | `ccc95e7544e857846f368c5a9338f40606423e4e392c54a355cd34966d0d99de` |
| Accepted Stage 2.2 implementation report | `6018f502b1528edc45630fd1146418feb9a349ba6c6bb29b6d2eab07f5b37fce` |
| Stage 2.1 frozen contract | `0327b54068a0cdc1480fd2a0caaefb2b9abf6998da13febbf857c70702ed6530` |
| Accepted Stage 2.1 implementation report | `26b93dfb43b152b0824fed3fd32340bc35a74adf04c07631a065ba7e055ae308` |
| Stage 2.0 architecture report | `5cf409f21f9db6ef4f74f761155c52559f0ca442343ca19d73602b5826ac3000` |
| Stage 1 capability-closure report | `a08e227c1123ddba9b1957c330a6ba7f57b20d7e7d63e10e2e8e9e3529b041c6` |
| `docs/scientific_contracts.md`; 147 lines; 8,228 bytes | `46d71181cfb1f31b52f2562d35ba32ad3b84a42700bbc57233f93f52a91f7579` |

R-01 and the inline frozen R-02 decision supplement were applied as the higher
decision authorities. R-02 authorizes only `stage1_subset_sample_mapping` and
leaves every other frozen-contract term unchanged. The superseded draft hash
`ef0f1203...` and the excluded Summary 5, v0.4.15, v0.5.0-dev, and historical
downloader were not used.

## 3. Initial repository and runtime gate

Slice 0 matched exactly before branch creation or mutation:

| Field | Observed value |
| --- | --- |
| Repository | `/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage1` |
| Branch | `stage/stage2.3-population-unit-owner` |
| HEAD | `fdc789ead68e0367e38f28064e799aba66c2f319` |
| Tree | `78efe864822c4acf94bac5866ed4c849d93214bb` |
| Engine SHA-256 | `9a7690845405e8f3b177d9c80702ee1b5746e2fb102b8e1e5971fbde8fd4e48d` |
| Population owner SHA-256 | `8b5a4e35f3fd94f5b2c79784fd8f360bbdf8dd79a6efc1736da86c6190bc3552` |
| Manifest/composite SHA-256 | `b47a27564e7dfc83e3e4a9914923ff064c846a965c5df5e966de022be8c8f32e` |
| VERSION value/bytes/hash | `0.8.1`; `30 2e 38 2e 31 0a`; `aaf6721dc37c40b4233accfc081f25776ff3bd1d2a4b9d5cea760d1c2cf86665` |
| Worktree/index/untracked | empty / empty / none |
| Tags/upstream/submodules | none / none / none |

## 4. Branch-creation proof

Only `stage/stage2.4-validated-gsm-mapping-owner` was created, directly from
`fdc789ead68e0367e38f28064e799aba66c2f319`. No other branch, worktree, ref,
tag, upstream, RC, or Release was created.

## 5. Baseline-to-candidate commit list by slice

| Commit | Slices | Result |
| --- | --- | --- |
| `1b6b94cddb20a038e7e82b82b7d9949e29f80d42` | Slices 1–8 | `Establish validated GSM mapping ownership` |
| `c90236d2e6ad39add409bee7b853f53dffdcc21b` | Slice 9 | `Record Stage 2.4 conformance evidence` |
| `bdb183556ccd6603babaeffd2b2ba582b4d8a4da` | decision-layer reconciliation | `Reconcile Stage 2.4 evidence report` |
| `8b1ba9d7a4888b9abb8d4cec7f65d4cfd4d9bc39` | R-02 bounded correction | `Reconcile Stage 2.4 R-02 subset contract` |
| `eb8230d07dedb5dcdbaeb7411ada1d633440feb4` | R-02 report-only closure | `Document Stage 2.4 R-02 reconciliation` |
| `2364e01f871d410baed1ae5a5785dcae44ce078f` | final-runtime identity gate | `Fail closed on stale real-GEO runtime identity` |
| `123fe0a1fa3aa64f264625e529b91039e1112a23` | bounded real-GEO comparator evidence | `Reconcile final-runtime real-GEO evidence` |
| `1c815e1c122949a202ba1dc72d928eaabfba5d03` | bounded offline-run evidence | `Bound offline real-GEO run evidence` |

Slices 1–8 were committed atomically because the frozen denominator, two load
boundaries, moved definitions, unique mapping owner, route-carried fact, and
consumer closure share one executable entry: committing an intermediate state
would leave either unresolved bindings, two runnable mapping implementations,
or a direct denominator that could not execute. Temporary duplicate ownership
did not survive the commit. Slice 9 was the clean-HEAD full acceptance run.
The final containing report-only commit is identified by the external Git
handoff because this report cannot name its own commit in advance. Commits
`2364e01...`, `123fe0a...`, and `1c815e1...` modify tests only; they do not
modify production/runtime bytes.

## 6. Commit-to-path ledger

The implementation commit changed only the following authorized paths:

| Status | Path | Purpose |
| --- | --- | --- |
| A | `R/canonical_gsm_identity.R` | lower common primitive |
| A | `R/scientific_gsm_mapping.R` | unique validated mapping owner |
| M | `R/scientific_population_units.R` | consume the lower primitive; no mapping edge |
| M | `SOP_GEO_001_v0.8.1.R` | load/capture, orchestration, fact threading, consumers |
| M | `software_tree_manifest.tsv` | exact nine-artifact runtime closure |
| A | `tests/run_stage2_4_contract_tests.R` | frozen 71-case authority |
| A | `tests/lib/stage2_4_contract_helpers.R` | test-only assertions/loaders |
| A | `tests/fixtures/stage2_4_symbol_owner_ledger.tsv` | 29-symbol disposition |
| A | `tests/fixtures/stage2_4_dependency_dag.tsv` | route-labelled DAG |
| A | `tests/fixtures/stage2_4_mapping_schema.tsv` | six-field mapping schema |
| M | `tests/run_stage2_1_real_geo_comparators.R` | authorized runtime closure additions |
| M | `tests/run_stage2_2_contract_tests.R` | inherited runtime-set/load adaptation |
| M | `tests/fixtures/stage2_2_validator_baseline.tsv` | added-module diagnostic path only |
| M | `tests/run_stage2_3_contract_tests.R` | canonical owner relocation adaptation |
| M | `tests/fixtures/stage2_3_symbol_owner_ledger.tsv` | later lower-owner identity |
| M | `tests/run_current_engineering_contract_tests.R` | current engine/owner snapshot adaptation |
| M | `tests/run_current_scientific_reporting_tests.R` | resolve moved top-level symbols |
| M | `tests/run_stage1_contract_tests.R` | consume explicit mapping fact in publisher test |

R-02 commit `8b1ba9d...` modified only the mapping owner, entry orchestration,
runtime manifest, 29-row ledger, Stage 2.4 direct authority, and the current
engine-identity assertion. No VERSION, launcher, installer, package, user
schema, release file, or second report changed.

The final-runtime reconciliation modifies only
`tests/run_stage2_1_real_geo_comparators.R`,
`tests/run_stage2_1_contract_tests.R`, and this primary report. The comparator
now derives the current composite from the repository manifest and rejects a
candidate unless its verified captured-runtime identity equals that composite.

## 7. Final module and symbol-owner ledger

`R/canonical_gsm_identity.R` uniquely owns canonical parsing, validation, full
header-token enumeration, and ambiguity detection. `R/scientific_gsm_mapping.R`
uniquely owns mapping normalization, metadata/title/affix candidate discovery,
strict mapping, compatibility mapping, bijection validation, fact construction,
fact validation, PR-02 projection, and mapping subsetting. The entry remains
the sole orchestrator. Population/unit ownership remains in
`R/scientific_population_units.R`.

The complete committed 29-row disposition ledger follows. Its exact fixture is
`tests/fixtures/stage2_4_symbol_owner_ledger.tsv` (29 data rows; SHA-256
`218361fd05ad74248ba5a5d8bcf836cc92f05dff51cb181b40032d660bd1c264`).

| # | Symbol | Previous owner | Current owner | Disposition | Responsibility |
| ---: | --- | --- | --- | --- | --- |
| 1 | `stage1_parse_canonical_gsm` | none | `R/canonical_gsm_identity.R` | NEW | canonical vector parse |
| 2 | `stage1_canonical_gsm` | `R/scientific_population_units.R` | `R/canonical_gsm_identity.R` | MOVE | canonical vector validation |
| 3 | `stage1_header_gsm_token` | `SOP_GEO_001_v0.8.1.R` | `R/canonical_gsm_identity.R` | MOVE | full header token enumeration |
| 4 | `stage1_validate_header_gsm_tokens` | none | `R/canonical_gsm_identity.R` | NEW | ambiguity detection |
| 5 | `order_series_soft_metadata_for_count_columns` | `SOP_GEO_001_v0.8.1.R` | `R/scientific_gsm_mapping.R` | MOVE | PR-02 direct projection |
| 6 | `stage1_identity_normalize` | `SOP_GEO_001_v0.8.1.R` | `R/scientific_gsm_mapping.R` | MOVE | basic identity normalization |
| 7 | `stage1_affix_scale_token` | `SOP_GEO_001_v0.8.1.R` | `R/scientific_gsm_mapping.R` | MOVE | affix scale projection |
| 8 | `stage1_identity_base_normalize` | `SOP_GEO_001_v0.8.1.R` | `R/scientific_gsm_mapping.R` | MOVE | boundary identity normalization |
| 9 | `stage1_common_boundary_prefixes` | `SOP_GEO_001_v0.8.1.R` | `R/scientific_gsm_mapping.R` | MOVE | global prefix enumeration |
| 10 | `stage1_remove_terminal_scale_suffix` | `SOP_GEO_001_v0.8.1.R` | `R/scientific_gsm_mapping.R` | MOVE | terminal scale projection |
| 11 | `stage1_project_boundary_affixes` | `SOP_GEO_001_v0.8.1.R` | `R/scientific_gsm_mapping.R` | MOVE | boundary-affix projection |
| 12 | `stage1_map_sample_headers` | `SOP_GEO_001_v0.8.1.R` | `R/scientific_gsm_mapping.R` | MOVE | strict mapping |
| 13 | `metadata_identity_field_columns` | `SOP_GEO_001_v0.8.1.R` | `R/scientific_gsm_mapping.R` | MOVE | eligible-field enumeration |
| 14 | `audit_metadata_field_bijections` | `SOP_GEO_001_v0.8.1.R` | `R/scientific_gsm_mapping.R` | MOVE | field-candidate audit |
| 15 | `project_metadata_title_prefix` | `SOP_GEO_001_v0.8.1.R` | `R/scientific_gsm_mapping.R` | MOVE | strict-title projection |
| 16 | `audit_metadata_title_prefix_bijection` | `SOP_GEO_001_v0.8.1.R` | `R/scientific_gsm_mapping.R` | MOVE | title-candidate audit |
| 17 | `build_sample_mapping` | `SOP_GEO_001_v0.8.1.R` | `R/scientific_gsm_mapping.R` | MOVE | compatibility mapping surface |
| 18 | `validate_sample_bijection` | `SOP_GEO_001_v0.8.1.R` | `R/scientific_gsm_mapping.R` | MOVE | mapping validation |
| 19 | `stage1_subset_sample_mapping` | none | `R/scientific_gsm_mapping.R` | NEW | immutable GSE-wide mapping-fact subset |
| 20 | `new_validated_gsm_mapping_fact` | none | `R/scientific_gsm_mapping.R` | NEW | immutable fact construction |
| 21 | `derive_validated_gsm_mapping_fact` | none | `R/scientific_gsm_mapping.R` | NEW | coarse mapping-fact derivation |
| 22 | `validate_validated_gsm_mapping_fact` | none | `R/scientific_gsm_mapping.R` | NEW | compare-only fact validation |
| 23 | `derive_pr02_canonical_mapping_fact` | none | `R/scientific_gsm_mapping.R` | NEW | PR-02 explicit projection |
| 24 | `extract_gsm` | `SOP_GEO_001_v0.8.1.R` | none | DELETE_DUPLICATE | first-match extraction removed |
| 25 | `make_gsm_occurrences` | `R/scientific_population_units.R` | `R/scientific_population_units.R` | KEEP | population occurrence construction |
| 26 | `extract_expected_gsm_set` | `R/scientific_population_units.R` | `R/scientific_population_units.R` | KEEP | population roster projection |
| 27 | `audit_mapped_expected_sample_coverage` | `SOP_GEO_001_v0.8.1.R` | `SOP_GEO_001_v0.8.1.R` | KEEP | mapping-fact coverage validation |
| 28 | `sanitize_output_sample_label` | `SOP_GEO_001_v0.8.1.R` | `SOP_GEO_001_v0.8.1.R` | KEEP | presentation only |
| 29 | `build_output_sample_labels` | `SOP_GEO_001_v0.8.1.R` | `SOP_GEO_001_v0.8.1.R` | KEEP | presentation only |

Frozen R-02 totals are `MOVE=16`, `NEW=7`, `DELETE_DUPLICATE=1`, and
`KEEP=5`, total 29. Every moved/new formal binding has cardinality one;
`stage1_subset_sample_mapping` has one provider and one production call site;
`extract_gsm` has zero bindings.

### 7.1 Definition/helper and direct-call denominator closure

The accepted pre-contract denominator was 42 mapping-relevant definitions and
helpers: 29 named production functions plus 13 lexically visible nested/local
helpers. Final lineage accounting is `42/42`: 41 remain, moved or were
reclassified, and the single first-match duplicate `extract_gsm` was deleted.
No baseline item disappeared without a disposition.

| Baseline group | Baseline | Final lineage disposition | Final physical definitions |
| --- | ---: | --- | ---: |
| canonical/strict mapping named symbols | 18 | 16 MOVE, 1 KEEP, 1 DELETE_DUPLICATE | 17 |
| population/coverage named symbols | 5 | 5 KEEP/MOVE as ledgered | 5 |
| parser/presentation named consumers | 6 | 6 KEEP | 6 |
| nested/local helpers | 13 | 13 retained with enclosing owners | 13 |
| new canonical owner helpers | 0 | NEW: parser + ambiguity validator | 2 |
| new mapping-owner public fact APIs | 0 | NEW: constructor/derive/validate/PR-02/subset | 5 |
| new mapping-owner auxiliary helpers | 0 | `%mapping_or%`, safe character, normalize, find-column | 4 |
| **Total** | **42** | **42/42 closed** | **52 physical final definitions** |

The 13 nested/local helpers are: GSE-matrix `add_values`; token, boundary,
normalized-prefix and literal-prefix callbacks; `remove_prefix_once`; metadata
field row and exact-count callbacks; title-prefix exact-count callback; numeric
fraction callback; parse callback; review handler; and serializer
`projection_value`. They moved only with their enclosing owner or remained at
the same consumer. The 52 physical final count is not a denominator expansion:
it is 41 surviving baseline lineage items plus 11 new owner helpers/APIs.

The accepted direct-call-site denominator was 77. All 77 baseline edges were
rebound or explicitly removed with `extract_gsm`; none was silently dropped.
Static final counting finds 106 calls across the closed lineage/new-owner API:
the net `+29` comprises explicit canonical parsing, fact construction,
compare-only validation and owner calls. By provider, the accepted 77 are
closed as follows:

```text
make_gsm_occurrences 8; extract_expected_gsm_set 3;
stage1_canonical_gsm 9; extract_observed_gsm_set 3;
order_series_soft_metadata_for_count_columns 1;
extract_gsematrix_gsm_set 1; parse_ncbi_standardized_count_header 1;
audit_expected_sample_coverage 5; audit_mapped_expected_sample_coverage 1;
stage1_identity_normalize 2; stage1_header_gsm_token 1;
stage1_affix_scale_token 2; stage1_identity_base_normalize 9;
stage1_common_boundary_prefixes 1; stage1_remove_terminal_scale_suffix 1;
stage1_project_boundary_affixes 1; stage1_map_sample_headers 2;
extract_gsm 1 -> DELETE_DUPLICATE; metadata_identity_field_columns 2;
audit_metadata_field_bijections 2; project_metadata_title_prefix 3;
audit_metadata_title_prefix_bijection 1; build_sample_mapping 5;
validate_sample_bijection 4; sanitize_output_sample_label 3;
build_output_sample_labels 1; identify_expression_columns 1;
parse_expression_table 1; validate_supplementary_candidate 2.
```

Final provider distribution (106) is:

```text
make_gsm_occurrences 8; extract_expected_gsm_set 3;
stage1_canonical_gsm 13; extract_observed_gsm_set 3;
order_series_soft_metadata_for_count_columns 2;
extract_gsematrix_gsm_set 1; parse_ncbi_standardized_count_header 1;
audit_expected_sample_coverage 5; audit_mapped_expected_sample_coverage 1;
stage1_identity_normalize 2; stage1_header_gsm_token 3;
stage1_affix_scale_token 2; stage1_identity_base_normalize 9;
stage1_common_boundary_prefixes 1; stage1_remove_terminal_scale_suffix 1;
stage1_project_boundary_affixes 1; stage1_map_sample_headers 1;
metadata_identity_field_columns 2; audit_metadata_field_bijections 2;
project_metadata_title_prefix 2; audit_metadata_title_prefix_bijection 1;
build_sample_mapping 2; validate_sample_bijection 1;
sanitize_output_sample_label 3; build_output_sample_labels 1;
identify_expression_columns 1; parse_expression_table 1;
validate_supplementary_candidate 2; stage1_parse_canonical_gsm 12;
stage1_validate_header_gsm_tokens 3; new_validated_gsm_mapping_fact 2;
derive_validated_gsm_mapping_fact 5;
validate_validated_gsm_mapping_fact 8;
stage1_subset_sample_mapping 1; derive_pr02_canonical_mapping_fact 0.
```

The apparent decreases in legacy direct calls are reclassifications to one
coarse owner invocation plus immutable-fact consumption; the corresponding
new primitive/fact calls account for the physical increase. The sole removed
edge is the `extract_gsm` first-match duplicate, as frozen by R-01.

The independent static accounting used parsed calls, not text substitution;
the committed 29-row fixture plus the list above permits reproduction of both
the symbol lineage and direct-call closure.

## 8. Final route-labelled DAG and cycle proof

The complete committed 14-edge graph follows; fixture SHA-256 is
`85003f6f23326ac47bd96b5d71f6da4a0910f31afece9e1d55a848c34f275563`.

| # | Route | Caller/consumer | Dependency/provider | Data contract |
| ---: | --- | --- | --- | --- |
| 1 | ALL | `scientific_population_units` | `canonical_gsm_identity` | `canonical_gsm_values` |
| 2 | ALL | `scientific_gsm_mapping` | `canonical_gsm_identity` | `canonical_gsm_and_header_tokens` |
| 3 | PR-01 | `formal_orchestrator` | `scientific_gsm_mapping` | `validated_mapping_fact` |
| 4 | PR-01 | `formal_orchestrator` | `scientific_population_units` | `validated_mapped_roster` |
| 5 | PR-02 | `formal_orchestrator` | `scientific_population_units` | `authoritative_population_fact` |
| 6 | PR-02 | `formal_orchestrator` | `scientific_gsm_mapping` | `validated_mapping_fact` |
| 7 | PR-03 | `formal_orchestrator` | `scientific_population_units` | `authoritative_population_fact` |
| 8 | PR-03 | `formal_orchestrator` | `scientific_gsm_mapping` | `validated_mapping_fact` |
| 9 | PR-03-MULTI | `formal_orchestrator` | `scientific_population_units` | `authoritative_population_and_units` |
| 10 | PR-03-MULTI | `formal_orchestrator` | `scientific_gsm_mapping` | `gse_wide_mapping_fact` |
| 11 | ALL | `coverage_consumer` | `scientific_gsm_mapping` | `immutable_mapping_fact` |
| 12 | ALL | `publisher_consumer` | `scientific_gsm_mapping` | `immutable_mapping_fact` |
| 13 | ALL | `serializer_consumer` | `scientific_gsm_mapping` | `immutable_mapping_fact` |
| 14 | ALL | `terminal_contract` | `scientific_gsm_mapping` | `typed_mapping_condition` |

The fixture topologically sorts with no back edge. Neither scientific owner
sources or calls the other; both may call only the lower primitive. There is no
mapping-to-population or population-to-mapping cycle and no dynamic lookup that
hides one.

## 9. Common canonical-GSM primitive proof

The only complete-accession grammar is `^GSM[0-9]+$`; the only header token
enumerator uses `GSM[0-9]+` with full `gregexpr` enumeration. Uppercasing and
outer trimming precede complete-value validation. Header token order is
preserved, duplicate appearances of the same token collapse to one distinct
identity, zero tokens are not direct success, and two or more distinct tokens
are ambiguous. B-01–B-08 pass and static binding/grammar counts equal one.

## 10. Final mapping API and exact fact contract

Public owner APIs are `new_validated_gsm_mapping_fact`,
`derive_validated_gsm_mapping_fact`, `validate_validated_gsm_mapping_fact`,
`derive_pr02_canonical_mapping_fact`, and `stage1_subset_sample_mapping`.

The inner mapping data frame retains exactly:

| Position | Field | Type |
| ---: | --- | --- |
| 1 | `expression_column` | character |
| 2 | `geo_accession` | character |
| 3 | `sample_title` | character |
| 4 | `match_method` | character |
| 5 | `match_field` | character |
| 6 | `metadata_row` | integer |

Its base attributes are `names`, `row.names`, and `class`; mapping evidence is
carried by `metadata_field_audit`, `metadata_field_mapping_status`,
`metadata_field_used`, `metadata_projection_used`,
`identity_projection_candidates`, `identity_equivalent_alternatives`, and
`identity_projection_mapping`.

The immutable outer fact has exactly 15 ordered members:

```text
variant                              character
authoritative_roster                 character
mapping                              list/data.frame
mapping_status                       character
metadata_field_used                  character
metadata_projection_used             character
metadata_field_audit                 list/data.frame
identity_projection_mapping          list/data.frame
identity_projection_candidates       list/data.frame
identity_equivalent_alternatives      list/data.frame
validation                           list
unmatched_headers                    character
ambiguous_headers                    character
provenance                           list
valid                                logical scalar
```

The outer fact has only its `names` attribute. Construction validates the
bijection and authoritative roster; validation is compare-only and does not
mutate the fact.

### 10.1 R-02 bounded subset/view contract

`stage1_subset_sample_mapping(mapping_fact, authoritative_unit_roster)` first
requires a structurally valid fact whose own `valid` member is true. It accepts
only a nonempty, duplicate-free, exact-character roster that is a strict subset
of the fact roster. Equal, empty, duplicate, invalid, or foreign rosters fail.

Selection is a membership view over recorded `geo_accession` values, so mapping
rows and identity-projection rows retain original source-header order even if
the authoritative unit roster is presented in another order. The output keeps
the exact 15-member fact schema, member types, mapping/projection schemas and
types, custom attributes, non-view fact members, and provenance. Only the
authoritative roster, row views, and corresponding validation counts change.
The input fact is byte-identical under R serialization before and after.

The production call appears exactly once, in PR-03 multi after derivation of
the validated GSE-wide fact and before the existing local-versus-global
identity comparison. It replaces the former positional projection slice; it
does not replace the per-unit metadata-row mapping. Sentinels replace all
direct, metadata, title, boundary-affix, PR-02, construction, and other mapping
recipes with fail-fast functions while R-02 subsetting succeeds, proving no
recipe is rerun. The owner still reads no external state and decides no route,
source, population, unit, status, action, or exit.

## 11. R-01 and D-06 proof

Before the correction, D-06 executed against the exact accepted Stage 2.3
engine and failed with:

```text
[FAIL] D-06 D-06 baseline defect: multi-distinct-GSM header reached SUCCESS mapping.
```

Against the candidate, `GSM1_and_GSM9` with the `GSM1,GSM2` roster is rejected
before final SUCCESS mapping. Exact terminal scientific evidence is:

```text
reason:  DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN
message: An expression header contains multiple distinct GSM tokens.
```

No first/last/expected-roster token preference remains. Repeated occurrences
of the same GSM retain the accepted single-distinct-token semantics. D-06 is a
negative rejection case and passes.

## 12. Route-by-route behavior

| Route | Mapping production and transport | Result |
| --- | --- | --- |
| PR-01 | selected matrix/metadata derive one strict fact; population consumes its mapped roster | exact except R-01 |
| PR-02 | count columns and ordered SOFT metadata enter `derive_pr02_canonical_mapping_fact`; later gates consume it | exact |
| PR-03 ordinary | accepted candidate carries parser-produced fact through coverage and final selection | exact |
| PR-03 multi | one mapping owner derives one GSE-wide fact over A; each unit receives an immutable subset/view | exact |

Route/source precedence, candidate phase translations, T/A/X, unit identity,
matrix parsing, scale decisions, annotation, and collapse ownership did not
move. The multi-unit path does not derive per-unit mappings in place of the
GSE-wide authority.

## 13. Consumer and recomputation closure

The accepted 18 consumer regions close as 12 former recomputation regions and
six transport/presentation/validation regions. The final locations below are
line ranges in `SOP_GEO_001_v0.8.1.R` unless an owner file is named.

| # | Baseline consumer region | Final location | Class | Final disposition |
| ---: | --- | --- | --- | --- |
| 1 | PR-02 metadata/count-column ordering | mapping owner:28-69; entry:9845-9858 | recomputation closure | owner derives one PR-02 fact; route transports it |
| 2 | expression-column discovery/title fallback | entry:9028-9120 | recomputation closure | discovery identifies columns only; no mapping/title fallback |
| 3 | supplementary candidate validation | entry:9303-9366 | recomputation closure | consumes parser-returned `mapping_fact`; compare-only validation |
| 4 | NCBI standardized-count acceptance | entry:9850-9858 | recomputation closure | calls mapping owner once; uses recorded validation |
| 5 | PR-03 multi GSE-wide mapping | entry:10173-10226 | recomputation closure | one GSE-wide fact; immutable per-unit subsets/views |
| 6 | ordinary PR-03 candidate coverage | entry:10335-10342 | recomputation closure | validates and reads carried candidate fact/mapping |
| 7 | final route mapping | entry:10699-10750 | recomputation closure | consumes `route_result$mapping_fact`; compatibility fallback is owner call only |
| 8 | single-unit publisher | entry:3722-3832 | recomputation closure | validates fact and consumes recorded mapping/projection |
| 9 | multi-unit publisher | entry:3918-4071 | recomputation closure | validates fact and consumes recorded mapping/projection |
| 10 | multi-unit fallback/assembly | entry:13617-13781 | recomputation closure | consumes unit/GSE facts; combined mapping is transport aggregation |
| 11 | mapped expected-sample coverage | entry:2949-2976, 10335-10342 | recomputation closure | coverage compares mapping-fact roster; does not derive mapping |
| 12 | identity-projection serializer | entry:14302-14310 | recomputation closure | consumes recorded projection rows; no regex/method inference |
| 13 | metadata ordering/output labels | entry:8858-8894 | transport/presentation | label sanitation consumes final mapping rows only |
| 14 | sample-mapping TSV publication | entry:14302-14342 | transport/presentation | serializes mapping/projection fields without remapping |
| 15 | sample-bijection report | entry:10723-10758 | validation consumer | reads fact validation and writes status context |
| 16 | QC/machine scalar projection | entry:14146, 14662; machine modules | transport/presentation | transports `COMPLETE` and recorded mapping scalars |
| 17 | README/Methods/claim rendering | entry publishers/final report blocks | transport/presentation | no GSM regex or mapping-method decision |
| 18 | publisher link/provenance projection | entry:3826-3832, 4063-4071 | transport/presentation | consumes recorded projection/provenance only |

Thus recomputation disposition is `12/12 CLOSED`; transport/presentation/
validation disposition is `6/6 CONSUMER_ONLY`; total consumer closure is
`18/18`. Column discovery has no title-fallback producer, candidate validation
returns its fact, coverage compares against it, final orchestration consumes the
route fact, and reporters/serializers have no missing-fact reconstruction path.

### 13.1 Mapping-relevant dynamic-site closure

The accepted denominator was eight sites: one fixed module load plus seven
lexically resolved `do.call(rbind, ...)` aggregations. None performs dynamic
symbol selection; all callees/closures are statically visible.

| # | Baseline role | Final site | Final disposition |
| ---: | --- | --- | --- |
| 1 | fixed runtime module loader | entry:536-542 `sys.source(module_path, envir=.GlobalEnv)` | KEEP; manifest-fixed path, not scientific dispatch |
| 2 | population occurrence-row aggregation | population owner:200 | KEEP with population owner |
| 3 | GSE-matrix GSM occurrence aggregation | entry:2764 | KEEP validation aggregation |
| 4 | expected-sample coverage-row aggregation | entry:3070 | KEEP validation aggregation |
| 5 | mapped-coverage report aggregation | entry:3096 | KEEP validation aggregation |
| 6 | strict-mapping candidate-audit aggregation | mapping owner:434 | MOVE with unique mapping owner |
| 7 | metadata-field audit aggregation | mapping owner:515 | MOVE with unique mapping owner |
| 8 | final multi-unit mapping-row aggregation | entry:13773 | RECLASSIFIED transport aggregation of existing fact rows |

Final disposition is `8/8 RESOLVED`, unresolved dynamic callers `0`.
`candidate_mapping_audits` at entry:10421 is route-report aggregation and was
not part of the accepted eight-site mapping-derivation denominator; it remains
a consumer of recorded audit rows and is stated here to make the classification
boundary explicit.

## 14. Immutability, side effects, and failure ownership

Both new modules are top-level-definition-only and contain no filesystem,
network, process, output, option, environment, or working-directory side
effect. Fact validation, R-02 subsetting, and all consumers leave the input
object structurally identical. Mapping scientific uncertainty continues
through the existing
`stage1_stop_review`/terminal owner; neither module calls `quit`, writes status,
or owns exit translation. Candidate-phase rejection remains phase-specific;
terminal ambiguity retains the frozen reason/message above.

## 15. Direct 71/71 conformance

Every frozen case passed. `Assertions` is the number of direct assertions
actually executed by that top-level case. “none” means the case has no named
intra-case subcontrol; it does not mean zero assertions.

| Case | Exact result | Named subcontrols and status | Assertions |
| --- | --- | --- | ---: |
| A-01 | PASS — module/load/capture/manifest identities | none | 8 |
| A-02 | PASS — 29-row ledger and 16/7/1/5 totals | none | 4 |
| A-03 | PASS — moved/new bindings unique | none | 24 |
| A-04 | PASS — public/internal closure, unique subset provider/call | none | 9 |
| A-05 | PASS — route DAG acyclic | none | 2 |
| A-06 | PASS — no forbidden dependency/effect | none | 4 |
| B-01 | PASS — uppercase canonicalization | none | 1 |
| B-02 | PASS — outer trim | none | 1 |
| B-03 | PASS — invalid grammar typed handling | none | 2 |
| B-04 | PASS — one direct token/order | none | 1 |
| B-05 | PASS — zero token not success | none | 1 |
| B-06 | PASS — multiple distinct tokens reject | none | 3 |
| B-07 | PASS — order/repeated-same token | none | 1 |
| B-08 | PASS — unique grammar/enumerator | none | 2 |
| C-01 | PASS — PR-01 direct mapping | none | 2 |
| C-02 | PASS — PR-02 direct mapping | none | 2 |
| C-03 | PASS — PR-03 direct mapping | none | 2 |
| C-04 | PASS — eligible metadata field | none | 1 |
| C-05 | PASS — trim normalization | none | 1 |
| C-06 | PASS — casefold normalization | none | 1 |
| C-07 | PASS — whitespace collapse | none | 1 |
| C-08 | PASS — strict title prefix | none | 1 |
| C-09 | PASS — global boundary affix | none | 1 |
| C-10 | PASS — GSE188397 GSE-wide surface | none | 1 |
| C-11 | PASS — header/metadata permutations | none | 2 |
| C-12 | PASS — candidate/equivalent audit facts | none | 1 |
| C-13 | PASS — provenance transport/no I/O | none | 1 |
| C-14 | PASS — canonical no-remap validation | none | 1 |
| D-01 | PASS — duplicate source header | none | 2 |
| D-02 | PASS — duplicate metadata GSM | none | 2 |
| D-03 | PASS — missing expected GSM | none | 2 |
| D-04 | PASS — extra mapped GSM | none | 2 |
| D-05 | PASS — many-to-one failure | none | 1 |
| D-06 | PASS — R-01 ambiguous rejection | none | 3 |
| D-07 | PASS — invalid GSM grammar | none | 2 |
| D-08 | PASS — conflicting basic fields | none | 2 |
| D-09 | PASS — conflicting affix signatures | none | 2 |
| D-10 | PASS — absent scale evidence | none | 2 |
| D-11 | PASS — nonterminal scale suffix | none | 2 |
| D-12 | PASS — per-sample affix rejection | none | 2 |
| D-13 | PASS — fuzzy/positional/manual/mixed rejection | none | 2 |
| E-01 | PASS — no title fallback producer | none | 1 |
| E-02 | PASS — candidate transports parser fact | none | 1 |
| E-03 | PASS — coverage consumes fact | none | 1 |
| E-04 | PASS — final consumes route fact | none | 1 |
| E-05 | PASS — PR-01 population consumes roster | none | 1 |
| E-06 | PASS — full R-02 immutable GSE-wide subset contract | no-remap sentinels; schema/type/attribute/provenance/order; four invalid-roster classes | 21 |
| E-07 | PASS — publisher/serializer no method regex | none | 2 |
| E-08 | PASS — validation/subset whole-fact immutability | none | 2 |
| F-01 | PASS — route mutation sentinel | none | 1 |
| F-02 | PASS — source mutation sentinel | none | 1 |
| F-03 | PASS — checksum mutation sentinel | none | 1 |
| F-04 | PASS — population mutation sentinel | none | 1 |
| F-05 | PASS — unit mutation sentinel | none | 1 |
| F-06 | PASS — matrix mutation sentinel | none | 1 |
| F-07 | PASS — one-ULP mutation sentinel | none | 1 |
| F-08 | PASS — annotation mutation sentinel | none | 1 |
| F-09 | PASS — logical-schema mutation sentinel | none | 1 |
| F-10 | PASS — machine-schema mutation sentinel | none | 1 |
| F-11 | PASS — status mutation sentinel | none | 1 |
| F-12 | PASS — reason/message mutation sentinel | none | 1 |
| F-13 | PASS — action mutation sentinel | none | 1 |
| F-14 | PASS — exit mutation sentinel | none | 1 |
| F-15 | PASS — README mutation sentinel | none | 1 |
| F-16 | PASS — Methods mutation sentinel | none | 1 |
| F-17 | PASS — claim mutation sentinel | none | 1 |
| G-01 | PASS — Stage 2.3 40/40 + 52/52 | Stage 2.3 A-01–E-04: 40/40 PASS; matrix B-02a–d, B-10a–f, C-07a–b, C-08a, C-09a, C-10a–b, C-11a–d, E-02a–k, E-03a–l, E-04a–i: 52/52 PASS | 4 orchestration assertions |
| G-02 | PASS — Stage 2.2 27/27 | Stage 2.2 A-01–C-10: 27/27 PASS | 3 orchestration assertions |
| G-03 | PASS — Stage 2.1 30/30 | Stage 2.1 denominator: 30/30 PASS | 3 orchestration assertions |
| G-04 | PASS — Stage 1 current-source | current-source denominator: 177/177 PASS | 3 orchestration assertions |
| G-05 | PASS — real-GEO closure | GSE325374, GSE164073, GSE186775, GSE188397: each PASS; tolerance NONE | 5 orchestration assertions |

Totals are `71/71` top-level cases and 172 direct Stage 2.4 assertions:
`A=51`, `B=12`, `C=18`, `D=26`, `E=30`, `F=17`, `G=18`.
The inherited denominators invoked as named G controls are separately counted,
not added to 172. The rerun raw log is `stage2_4_direct.log`: 75 lines,
3,186 bytes, SHA-256
`ed853d3f9989465ece37c7e823b8a8e88190aec9473dc421926998db304d9f06`.

## 16. Inherited acceptance

All commands below were rerun during reconciliation from working directory
`/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage1`. Redirection is
part of each exact command. Every command exited 0.

| Authority | Exact command | Result | Raw log identity |
| --- | --- | ---: | --- |
| Stage 2.4 direct | `SOP_GEO_STAGE2_4_BASELINE_ROOT=/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-evidence.MChZ0v/baseline-root SOP_GEO_STAGE2_4_CANDIDATE_ROOT=/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/candidate-batch-final Rscript --vanilla tests/run_stage2_4_contract_tests.R > /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/final_stage2_4_direct.log 2>&1` | 71/71 | 75 lines; 3,186 bytes; `ed853d3f9989465ece37c7e823b8a8e88190aec9473dc421926998db304d9f06` |
| Stage 2.3 + matrix | `Rscript --vanilla tests/run_stage2_3_contract_tests.R > /tmp/stage2.4-r02-evidence.hbCszpb5/stage2_3_conformance.log 2>&1` | 40/40 + 52/52 | 97 lines; 4,454 bytes; `30308efe62facd7a6e1bb52f458c75caab4478bcc407c13f59203ee7e9dbc554` |
| Stage 2.2 | `Rscript --vanilla tests/run_stage2_2_contract_tests.R > /tmp/stage2.4-r02-evidence.hbCszpb5/stage2_2_conformance.log 2>&1` | 27/27 | 52 lines; 3,462 bytes; `b6c82f48a4f378ac8e9832116b7309763412e5af37879e852e66c836b7a14435` |
| Stage 2.1 | `Rscript --vanilla tests/run_stage2_1_contract_tests.R > /tmp/stage2.4-r02-evidence.hbCszpb5/stage2_1_conformance.log 2>&1` | 30/30 | 32 lines; 1,943 bytes; `5c9b49f27bcd036ed8693a7731915f02aa71c1973bad2d9290986b7eea4adf3a` |
| Stage 1 current-source | `bash tests/run_current_source_acceptance_tests.sh > /tmp/stage2.4-r02-evidence.hbCszpb5/stage1_current_source.log 2>&1` | 177/177 | 223 lines; 13,479 bytes; `d87925076660ec567f4d289031c0486eb10bdf2dbea1b2eeb2f5de076a82e9b7` |

The earlier inherited raw logs remain outside the repository under
`/tmp/stage2.4-r02-evidence.hbCszpb5/`. G-01 through G-04 were also executed by
the final direct authority. Their production runtime identity is the same
`aac786...` composite because no production/runtime byte changed after
`8b1ba9d...`. Stage 2.1 was additionally rerun after the identity-gate change:
30/30, 32 lines, 1,943 bytes, SHA-256
`5c9b49f27bcd036ed8693a7731915f02aa71c1973bad2d9290986b7eea4adf3a`.

## 17. Four real-GEO comparators

| GEO | Strict result |
| --- | --- |
| GSE325374 | PR-01; 20 GSM; source, matrix, mapping, max-mean collapse, reports and claims exact |
| GSE164073 | PR-02; 18 GSM; contemporaneous paired GPL bytes, NCBI counts, source and numeric sums exact |
| GSE186775 | PR-03 ordinary; 34 GSM; rejection/selection, mapping, matrices and collapse exact |
| GSE188397 | T=19/A=7/X=12; one GSE-wide mapping; two disjoint PR-03 units (5+2); TPM matrices and facts exact |

### 17.1 Current-runtime candidate generation

The final candidates were regenerated from the frozen local inputs under
`/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/candidate-batch-final`.
The working directory for all four commands was
`/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage1`. The external
offline harness was 110 lines, 4,050 bytes, SHA-256
`bca61b8fb763d668a5fa63d9a914edf1064d42608bc20ea2910807686a6deb40`.
It sourced the final repository runtime, staged only same-basename files from
each frozen `00_source`, forced production acquisition through `local_reuse`,
failed closed if a requested source was absent, and copied the frozen
annotation files to the candidate's default project reference root only after
per-file SHA-256 equality checks. It did not provide a network fallback.

Exact commands, including redirection, were:

```text
R_LIBS_USER=/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/r-library Rscript --vanilla /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/run_current_runtime_candidate.R /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage1 GSE325374 /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/candidate-batch-final/GSE325374 /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.2-real-geo.rEY7E9DC/GSE325374/Lab_Project/Public_GEO/GSE325374 /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.2-real-geo.rEY7E9DC/GSE325374/Lab_Project/Public_GEO/GSE325374/07_reports/GSE325374_NCBI_RNAseq_link_audit.tsv /home/yangeforever/Lab_Project/Reference_Data/annotation > /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/generate_final_GSE325374.log 2>&1
R_LIBS_USER=/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/r-library Rscript --vanilla /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/run_current_runtime_candidate.R /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage1 GSE164073 /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/candidate-batch-final/GSE164073 /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.2-real-geo.rEY7E9DC/GSE164073/Lab_Project/Public_GEO/GSE164073 /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.2-real-geo.rEY7E9DC/GSE164073/Lab_Project/Public_GEO/GSE164073/07_reports/GSE164073_NCBI_RNAseq_link_audit.tsv /home/yangeforever/Lab_Project/Reference_Data/annotation > /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/generate_final_GSE164073.log 2>&1
R_LIBS_USER=/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/r-library Rscript --vanilla /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/run_current_runtime_candidate.R /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage1 GSE186775 /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/candidate-batch-final/GSE186775 /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.2-real-geo.rEY7E9DC/GSE186775/Lab_Project/Public_GEO/GSE186775 /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.2-real-geo.rEY7E9DC/GSE186775/Lab_Project/Public_GEO/GSE186775/07_reports/GSE186775_NCBI_RNAseq_link_audit.tsv /home/yangeforever/Lab_Project/Reference_Data/annotation > /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/generate_final_GSE186775.log 2>&1
R_LIBS_USER=/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/r-library Rscript --vanilla /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/run_current_runtime_candidate.R /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage1 GSE188397 /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/candidate-batch-final/GSE188397 /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.2-real-geo.rEY7E9DC/GSE188397/Lab_Project/Public_GEO/GSE188397 /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.2-real-geo.rEY7E9DC/GSE188397/Lab_Project/Public_GEO/GSE188397/07_reports/GSE188397_NCBI_RNAseq_link_audit.tsv /home/yangeforever/Lab_Project/Reference_Data/annotation > /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/generate_final_GSE188397.log 2>&1
```

Every command exited 0. Each generation log is 4 lines and 318 bytes; their
SHA-256 values in command order are
`5267f9250dbcb1a4e834512656d9562b36043742d65e755496a6bde4bd64fd4d`,
`9a46c842825e762fde0b6fcdac0b66974f639d622b23c2711a1eaf4493113e20`,
`9f01456c4b5ae3918ff7061a9fe7f236aa2086570366f210c75958bc0ad5721b`,
and `efd0a70867a81fc648e0d447fbbf84e5e0c3f36fc7795c3f65c9ccc5fa99f2d6`.

### 17.2 Candidate record identities and identity gate

| GEO | `gse_manifest.json` SHA-256 | Captured manifest SHA-256 / recorded composite |
| --- | --- | --- |
| GSE325374 | `05a7e59cb5a5f6faa292157ed41240406eb4dc315b402aaa5a4b62ebd0fccc88` | `aac78686896d16a6c6c7cdb41b8589aa150931ac9fb342df6318524810bd22b7` |
| GSE164073 | `95b22d018fc94fceb1a3c7bc539ec87b610a44feb908da3cb5b808ab8d9c85a2` | `aac78686896d16a6c6c7cdb41b8589aa150931ac9fb342df6318524810bd22b7` |
| GSE186775 | `f2d0860e45df1426f39173331261aba9b52718bf480dee762b2c75d9d76b723b` | `aac78686896d16a6c6c7cdb41b8589aa150931ac9fb342df6318524810bd22b7` |
| GSE188397 | `d3d730bd07dece659187756aba7db369f46bced9047e9672d70292b39d43c3a8` | `aac78686896d16a6c6c7cdb41b8589aa150931ac9fb342df6318524810bd22b7` |

Every record contains entry SHA-256 `7a6cab675b3d27aaba124fca55ef4fac8661fb76aff0aff2f387a8163ba9e37b`
and the exact value:

```text
SOP_GEO_SOFTWARE_TREE_SHA256_V1:aac78686896d16a6c6c7cdb41b8589aa150931ac9fb342df6318524810bd22b7
```

The comparator independently hashes the repository manifest, verifies every
captured runtime artifact and manifest row, derives each candidate composite,
and requires candidate and current-runtime identities to be identical. The
old `bb873979ac3750a7d5c2c2105c8b0c945840a49d4f7e29e013d5d9239880272e`
batch therefore failed 0/4 with exit 1; its 6-line, 1,298-byte
rejection log has SHA-256
`c81a003470f483fa044a183acd24f2f6d7144ee7aa6fbceeae12d8de1f27d8ac`.

### 17.3 Final strict comparator

```text
REAL_GEO_COMPARATORS: 4/4
NUMERIC_TOLERANCE: NONE
STATUS: PASS
```

Raw-log SHA-256:
`a21b17ffd9d06f80b7e60d38bcb710ba5a5af92b38f90b45178a68a355c2988d`.

Exact comparator execution (same working directory as Section 16; exit 0):

```text
Rscript --vanilla tests/run_stage2_1_real_geo_comparators.R /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-evidence.MChZ0v/baseline-root /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/candidate-batch-final > /home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-r02-runtime-evidence.dPvFKkKD/final_runtime_real_geo_comparators.log 2>&1
```

The raw log is 7 lines, 827 bytes. The comparator permits only frozen-run
nondeterminism (timestamps, paths, durations, offline acquisition tokens,
timezone, and network-discovery namespace loading), DR-S2-01/02 runtime
capture, and the R-02 GSE-wide candidate-audit provenance correction. For
R-02 it requires both unit records to share one candidate audit, requires every
valid mapping signature to cover exactly A, and compares every other unit
field exactly. No scientific or numeric field is normalized.

The accepted baseline remained unchanged: its 184-file manifest before and
after generation is byte-identical (`cmp` exit 0), 22,543 bytes, SHA-256
`6908795f8cb454df7549abf33c820425ba0fda748acd99bfabae43e8155eb027`.
The four frozen `00_source` roots likewise retain a byte-identical 21-file
manifest (`cmp` exit 0), 2,476 bytes, SHA-256
`89d3e653647b83e4ebf34f1e2957089a011e1bfb563ac1729ea34fc11a93c3d1`.
No accepted baseline was rebuilt and no GEO or other network access occurred.

## 18. Numeric, source, annotation, and collapse evidence

F-02/F-03 reject source/checksum changes; F-06 and F-07 reject matrix and
one-ULP numeric changes; F-08 rejects annotation changes; the controlled and
real-GEO comparators retain type, missingness, row/column order, feature/gene
identities, raw-count sum, abundance mean, and microarray max-mean collapse.
No epsilon, rounding, tolerance, unordered comparison, row dropping, or
candidate-derived real-GEO baseline was introduced.

## 19. Strict-equivalence and authorized-delta ledger

| Surface | Classification | Result |
| --- | --- | --- |
| Multi-distinct-GSM header | authorized R-01 correction | first-token acceptance -> ambiguous rejection |
| GSE-wide fact to authoritative unit view | authorized R-02 correction | strict immutable subset; no remapping |
| Runtime/module bytes, manifest, composite identity | authorized architecture delta | changed and rebound |
| Tests/fixtures for new owner and runtime closure | authorized conformance delta | changed |
| Candidate/runtime identity gate | authorized evidence delta | stale `bb873...` candidates rejected 4/4 |
| Offline acquisition/session tokens | authorized run nondeterminism | bounded to acquisition tokens, timezone, and network-only namespace loading |
| GSE-wide candidate-audit provenance in unit record | authorized R-02 correction | exact outside the one provenance member; both units share one fact covering A |
| Science routes/precedence/source eligibility | unauthorized | 0 deltas |
| Mapping recipes other than R-01 | unauthorized | 0 deltas |
| T/A/X and unit facts | unauthorized | 0 deltas |
| Numeric values/types/order/missingness | unauthorized | 0 deltas; tolerance NONE |
| Schema/status/reason/action/exit | unauthorized | 0 deltas |
| README/Methods/claims/support | unauthorized | 0 deltas |
| Annotation/collapse/output paths/file set | unauthorized | 0 deltas |
| Launcher/installer/packaging/VERSION | unauthorized | 0 deltas |

## 20. Final runtime, module, manifest, and composite identities

| Runtime file | SHA-256 |
| --- | --- |
| `SOP_GEO_001_v0.8.1.R` | `7a6cab675b3d27aaba124fca55ef4fac8661fb76aff0aff2f387a8163ba9e37b` |
| `R/canonical_gsm_identity.R` | `753fc2c07f912dfe25abd0ab72aa1bbc8c8d97919552126fb868a9e8dbe7a832` |
| `R/cli_contract.R` | `d5c64a3e02547ae270374108b650e2767290ac6fafdf59734650a087fa8cd075` |
| `R/machine_contract.R` | `a6f84b3f25c22d8fe627dffbdd6d3033b0f793cd585358bbe23a0bae5d69b8a0` |
| `R/machine_records.R` | `9b233d775cb5b15cff1b8e6830708eaeb22a38c4758941b6289ed39cc94f2465` |
| `R/machine_records_io.R` | `ece1f059b2e5c9a5aa4b2d0b11e43f01ce530ee06eb8c1f21b212444347164d0` |
| `R/scientific_gsm_mapping.R` | `a712c5eaa984c194feae55abb6c71534120a1ec2f439a6bfdea97a76e3a12e3a` |
| `R/scientific_population_units.R` | `59c31ee50cca03e58e2c9c9e1a82e9a322357c4e7eb057fdbe1311a5904024c0` |
| `R/terminal_contract.R` | `6b462f635426e8ceb650d3106f25319316eb8bd014d624a30a027c992ef81ce7` |
| `software_tree_manifest.tsv` | `aac78686896d16a6c6c7cdb41b8589aa150931ac9fb342df6318524810bd22b7` |
| `VERSION` | `aaf6721dc37c40b4233accfc081f25776ff3bd1d2a4b9d5cea760d1c2cf86665` |

Composite identity:

```text
SOP_GEO_SOFTWARE_TREE_SHA256_V1:aac78686896d16a6c6c7cdb41b8589aa150931ac9fb342df6318524810bd22b7
```

## 21. Final Git closure

The exact current-runtime reconciliation checkpoint was:

```text
branch: stage/stage2.4-validated-gsm-mapping-owner
HEAD:   eb8230d07dedb5dcdbaeb7411ada1d633440feb4
tree:   07fd02d795af33a320c193f1cbe3fb831fe95299
```

Complete accepted-baseline-to-pre-report commit list:

```text
1b6b94cddb20a038e7e82b82b7d9949e29f80d42 a2bbae637f9fc93a49e774b351c0b12275c08b9e Establish validated GSM mapping ownership
c90236d2e6ad39add409bee7b853f53dffdcc21b 28e503650ccb0ca24ff2ec882290a7a67c6d2d77 Record Stage 2.4 conformance evidence
bdb183556ccd6603babaeffd2b2ba582b4d8a4da f6f46a3410ed53a421d8399bf2c381715bd68a36 Reconcile Stage 2.4 evidence report
8b1ba9d7a4888b9abb8d4cec7f65d4cfd4d9bc39 78aef194749b357a89b7dcd7e567ddf8e37379fd Reconcile Stage 2.4 R-02 subset contract
eb8230d07dedb5dcdbaeb7411ada1d633440feb4 07fd02d795af33a320c193f1cbe3fb831fe95299 Document Stage 2.4 R-02 reconciliation
2364e01f871d410baed1ae5a5785dcae44ce078f 69a51157cc0b01f35f91f2ed0c1a9189dbe4aee7 Fail closed on stale real-GEO runtime identity
123fe0a1fa3aa64f264625e529b91039e1112a23 c77d2c292d35a594148682e26aaa5bc05d232d74 Reconcile final-runtime real-GEO evidence
1c815e1c122949a202ba1dc72d928eaabfba5d03 eb1eb75622a10e56f22e226b9c6c3512a42bc861 Bound offline real-GEO run evidence
```

At the pre-report boundary, HEAD/tree are
`1c815e1c122949a202ba1dc72d928eaabfba5d03` /
`eb1eb75622a10e56f22e226b9c6c3512a42bc861`. The current reconciliation is
bounded by these exact pre-commit checks:

```text
git diff --name-status
  M validation/stage2_4_validated_gsm_mapping_owner_report.md
git diff --cached --name-status
  <empty>
git status --short
  M validation/stage2_4_validated_gsm_mapping_owner_report.md
git ls-files --others --exclude-standard
  <empty>
git diff --check
  exit 0
```

The containing report-only commit and tree are necessarily reported in the
external handoff to avoid making the report commit self-referential. The full
Stage 2.4 list is verified with:

```text
git diff-tree --no-commit-id --name-status -r eb8230d07dedb5dcdbaeb7411ada1d633440feb4..HEAD
git log --reverse --format='%H %T %s' fdc789ead68e0367e38f28064e799aba66c2f319..HEAD
```

The first command must emit exactly three paths with status `M`:
`tests/run_stage2_1_contract_tests.R`,
`tests/run_stage2_1_real_geo_comparators.R`, and this report.

### 21.1 Exact Git/runtime verification ledger

The following commands were run before the report-only commit and are run
again after it; final results are emitted in the external Git handoff:

```text
git branch --show-current
git rev-parse HEAD
git rev-parse 'HEAD^{tree}'
git diff --exit-code
git diff --cached --exit-code
git status --short
git ls-files --others --exclude-standard
git tag --points-at HEAD
git rev-parse --abbrev-ref --symbolic-full-name '@{upstream}'
git submodule status
wc -c VERSION
od -An -tx1 VERSION
sha256sum VERSION SOP_GEO_001_v0.8.1.R R/canonical_gsm_identity.R R/cli_contract.R R/machine_contract.R R/machine_records.R R/machine_records_io.R R/scientific_gsm_mapping.R R/scientific_population_units.R R/terminal_contract.R software_tree_manifest.tsv
```

At the pre-report boundary the branch was the checkpoint branch; worktree
contained only this report; index and untracked were empty; tag output was
empty; upstream returned “no upstream configured”; submodule output was empty.
`VERSION` was 6 bytes, byte sequence `30 2e 38 2e 31 0a`, value `0.8.1`,
SHA-256 `aaf6721dc37c40b4233accfc081f25776ff3bd1d2a4b9d5cea760d1c2cf86665`.

The runtime checksums in Section 20 equal the accepted final R-02 identities.
After the report-only commit the same command is rerun, proving all production,
module, VERSION and manifest bytes remain unchanged.

## 22. Authorization-boundary attestation

No push, upstream, PR, merge, rebase, tag, RC, Release, product-version
allocation, dependency installation, or subsequent Stage work occurred.
`VERSION`, launcher, installer, packaging, formal release identity, and accepted
earlier Stage branches were not changed. Real-GEO candidates were generated
only in a new external evidence root from immutable frozen local source and
annotation bytes; production acquisition executed only its `local_reuse` path.
No GEO refresh, network access, accepted-baseline rewrite, or scientific
contract change occurred. The formal released product remains v0.8.1.

## 23. Report identity and external handoff

This is the single primary Stage 2.4 in-repository report. Its exact line count,
byte count, SHA-256, report-only commit, final HEAD/tree, runtime identity, and
clean-state proof are supplied after the report-only commit in the external
terminal handoff, avoiding a self-referential report hash or commit identity.
The handoff also supplies the complete commit list and the exact output of
the post-commit commands in Section 21.1.
