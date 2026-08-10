STAGE_2_4_IMPLEMENTATION_COMPLETE — PASS

# SOP-GEO-001 Stage 2.4 Validated GSM Mapping Ownership Report

## 1. Outcome

Stage 2.4 established one lower stateless canonical-GSM identity primitive and
one production owner of validated GSM mapping facts. PR-01, PR-02, PR-03
ordinary, and PR-03 multi-unit execution now transport one immutable mapping
fact through route selection, coverage, publication, serialization, and
reporting. The only product-behavior change is the R-01 correction: a header
containing multiple distinct GSM tokens is rejected as ambiguous instead of
being accepted by first-token extraction.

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

R-01 was applied as the higher decision supplement. The superseded draft hash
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

Slices 1–8 were committed atomically because the frozen denominator, two load
boundaries, moved definitions, unique mapping owner, route-carried fact, and
consumer closure share one executable entry: committing an intermediate state
would leave either unresolved bindings, two runnable mapping implementations,
or a direct denominator that could not execute. Temporary duplicate ownership
did not survive the commit. Slice 9 was the clean-HEAD full acceptance run.
The separately containing report-only commit is identified by the external Git
handoff because this report cannot name its own commit in advance.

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
| A | `tests/fixtures/stage2_4_symbol_owner_ledger.tsv` | 28-symbol disposition |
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

No documentation, VERSION, launcher, installer, package, user schema, or
release file changed in the implementation commit.

## 7. Final module and symbol-owner ledger

`R/canonical_gsm_identity.R` uniquely owns canonical parsing, validation, full
header-token enumeration, and ambiguity detection. `R/scientific_gsm_mapping.R`
uniquely owns mapping normalization, metadata/title/affix candidate discovery,
strict mapping, compatibility mapping, bijection validation, fact construction,
fact validation, PR-02 projection, and mapping subsetting. The entry remains
the sole orchestrator. Population/unit ownership remains in
`R/scientific_population_units.R`.

Disposition totals are `MOVE=15`, `NEW=7`, `DELETE_DUPLICATE=1`, and `KEEP=5`
across 28 ledger rows. Every moved/new production binding has cardinality one.
`extract_gsm` has cardinality zero. `make_gsm_occurrences` and
`extract_expected_gsm_set` remain population owners; coverage stays an entry
consumer; label sanitation remains presentation-only.

## 8. Final route-labelled DAG and cycle proof

```text
canonical_gsm_identity
  -> scientific_population_units
  -> scientific_gsm_mapping

PR-01: orchestrator -> mapping fact -> mapped roster -> population/unit facts
PR-02: orchestrator -> population fact -> mapping fact -> consumers
PR-03 ordinary: orchestrator -> population/unit facts -> mapping fact -> consumers
PR-03 multi: orchestrator -> population/unit facts -> one GSE-wide mapping fact
               -> per-unit views -> unified consumers

mapping fact -> coverage / publisher / serializer / terminal translation
```

The 14 route-labelled edges in the committed fixture topologically sort with
no back edge. Neither scientific owner sources or calls the other. Both may
call only the lower primitive. There is no dynamic lookup that hides an edge,
and no mapping-to-population or population-to-mapping cycle.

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

Column discovery has no title-fallback mapping owner. Candidate validation
returns its fact; coverage compares against it; final orchestration consumes the
route fact. Single and multi publishers require the fact and consume recorded
method/projection/provenance. The identity serializer consumes recorded
projection rows. Reporters, machine serializers, QC, README, and Methods contain
no mapping-method regex and have no missing-fact reconstruction fallback.

## 14. Immutability, side effects, and failure ownership

Both new modules are top-level-definition-only and contain no filesystem,
network, process, output, option, environment, or working-directory side
effect. Fact validation and all consumers leave the input object structurally
identical. Mapping scientific uncertainty continues through the existing
`stage1_stop_review`/terminal owner; neither module calls `quit`, writes status,
or owns exit translation. Candidate-phase rejection remains phase-specific;
terminal ambiguity retains the frozen reason/message above.

## 15. Direct 71/71 conformance

Every frozen direct case passed:

| Group | Cases | Exact PASS coverage |
| --- | ---: | --- |
| A | 6/6 | A-01 identities; A-02 disposition; A-03 uniqueness; A-04 caller/provider; A-05 acyclic DAG; A-06 forbidden effects |
| B | 8/8 | B-01 uppercase; B-02 trim; B-03 invalid grammar; B-04 order; B-05 zero token; B-06 ambiguity; B-07 repeated token; B-08 unique primitive |
| C | 14/14 | C-01 PR-01; C-02 PR-02; C-03 PR-03; C-04 field; C-05 trim; C-06 casefold; C-07 whitespace; C-08 title; C-09 affix; C-10 GSE-wide; C-11 permutations; C-12 audits; C-13 provenance; C-14 no-remap validation |
| D | 13/13 | D-01 duplicate header; D-02 duplicate metadata; D-03 missing; D-04 extra; D-05 many-to-one; D-06 R-01; D-07 grammar; D-08 field conflict; D-09 affix conflict; D-10 scale absent; D-11 nonterminal suffix; D-12 per-sample affix; D-13 fuzzy/positional/manual/mixed rejection |
| E | 8/8 | E-01 no fallback; E-02 parser transport; E-03 coverage; E-04 final; E-05 PR-01 population; E-06 multi GSE fact; E-07 publisher/serializer; E-08 immutability |
| F | 17/17 | F-01 route; F-02 source; F-03 checksum; F-04 population; F-05 unit; F-06 matrix; F-07 one ULP; F-08 annotation; F-09 logical schema; F-10 machine schema; F-11 status; F-12 reason/message; F-13 action; F-14 exit; F-15 README; F-16 Methods; F-17 claim |
| G | 5/5 | G-01 Stage 2.3; G-02 Stage 2.2; G-03 Stage 2.1; G-04 Stage 1; G-05 real GEO |

Raw log: `stage2_4_71.log`, SHA-256
`ed853d3f9989465ece37c7e823b8a8e88190aec9473dc421926998db304d9f06`.

## 16. Inherited acceptance

| Authority | Result | Raw-log SHA-256 |
| --- | ---: | --- |
| Stage 2.3 conformance | 40/40 | `30308efe62facd7a6e1bb52f458c75caab4478bcc407c13f59203ee7e9dbc554` |
| Stage 2.3 controlled internal matrix | 52/52 | same Stage 2.3 log |
| Stage 2.2 conformance | 27/27 | `b6c82f48a4f378ac8e9832116b7309763412e5af37879e852e66c836b7a14435` |
| Stage 2.1 conformance | 30/30 | `5c9b49f27bcd036ed8693a7731915f02aa71c1973bad2d9290986b7eea4adf3a` |
| Stage 1 current-source | 177/177 | `98e0cf9c04254f72ed3b3ac7796b26bf428fcce55df7fa384fdd89286120e78f` |

Raw evidence is outside the repository under
`/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.4-evidence.MChZ0v/`.
No live GEO acquisition or baseline regeneration occurred.

## 17. Four real-GEO comparators

| GEO | Strict result |
| --- | --- |
| GSE325374 | PR-01; 20 GSM; source, matrix, mapping, max-mean collapse, reports and claims exact |
| GSE164073 | PR-02; 18 GSM; contemporaneous paired GPL bytes, NCBI counts, source and numeric sums exact |
| GSE186775 | PR-03 ordinary; 34 GSM; rejection/selection, mapping, matrices and collapse exact |
| GSE188397 | T=19/A=7/X=12; one GSE-wide mapping; two disjoint PR-03 units (5+2); TPM matrices and facts exact |

Each candidate independently reproduced composite identity
`SOP_GEO_SOFTWARE_TREE_SHA256_V1:bb873979ac3750a7d5c2c2105c8b0c945840a49d4f7e29e013d5d9239880272e`.

```text
REAL_GEO_COMPARATORS: 4/4
NUMERIC_TOLERANCE: NONE
STATUS: PASS
```

Raw-log SHA-256:
`aa325478f9c710e087b618a290ffc9a712040cdc32738f7274f70f20761fe807`.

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
| Runtime/module bytes, manifest, composite identity | authorized architecture delta | changed and rebound |
| Tests/fixtures for new owner and runtime closure | authorized conformance delta | changed |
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
| `SOP_GEO_001_v0.8.1.R` | `3f7307d2b15a7ae5140e6ee9299e9bab8ef6dc0625bcc9a35f2144111d2eda5c` |
| `R/canonical_gsm_identity.R` | `753fc2c07f912dfe25abd0ab72aa1bbc8c8d97919552126fb868a9e8dbe7a832` |
| `R/cli_contract.R` | `d5c64a3e02547ae270374108b650e2767290ac6fafdf59734650a087fa8cd075` |
| `R/machine_contract.R` | `a6f84b3f25c22d8fe627dffbdd6d3033b0f793cd585358bbe23a0bae5d69b8a0` |
| `R/machine_records.R` | `9b233d775cb5b15cff1b8e6830708eaeb22a38c4758941b6289ed39cc94f2465` |
| `R/machine_records_io.R` | `ece1f059b2e5c9a5aa4b2d0b11e43f01ce530ee06eb8c1f21b212444347164d0` |
| `R/scientific_gsm_mapping.R` | `a1ebf1675a4e902e5423f9faeec3e8a22ddc1a9a16b6db24ced0eef0ccf8087a` |
| `R/scientific_population_units.R` | `59c31ee50cca03e58e2c9c9e1a82e9a322357c4e7eb057fdbe1311a5904024c0` |
| `R/terminal_contract.R` | `6b462f635426e8ceb650d3106f25319316eb8bd014d624a30a027c992ef81ce7` |
| `software_tree_manifest.tsv` | `bb873979ac3750a7d5c2c2105c8b0c945840a49d4f7e29e013d5d9239880272e` |
| `VERSION` | `aaf6721dc37c40b4233accfc081f25776ff3bd1d2a4b9d5cea760d1c2cf86665` |

Composite identity:

```text
SOP_GEO_SOFTWARE_TREE_SHA256_V1:bb873979ac3750a7d5c2c2105c8b0c945840a49d4f7e29e013d5d9239880272e
```

## 21. Final Git closure

The last executable/test commit before this report is:

```text
branch: stage/stage2.4-validated-gsm-mapping-owner
HEAD:   1b6b94cddb20a038e7e82b82b7d9949e29f80d42
tree:   a2bbae637f9fc93a49e774b351c0b12275c08b9e
```

At that clean implementation boundary, worktree diff, index diff, status, and
untracked listing were empty; HEAD had no tag, the branch had no upstream, and
there were no submodules. `VERSION` remained six bytes and `0.8.1`. The external
handoff records the report-only containing commit and final tree and proves that
the report commit changes no runtime bytes.

## 22. Authorization-boundary attestation

No push, upstream, PR, merge, rebase, tag, RC, Release, product-version
allocation, dependency installation, or subsequent Stage work occurred.
`VERSION`, launcher, installer, packaging, formal release identity, and accepted
earlier Stage branches were not changed. Real-GEO work was read-only comparison
against external evidence copies; no GEO refresh or production download ran.
The formal released product remains v0.8.1.

## 23. Report identity and external handoff

This is the single primary Stage 2.4 in-repository report. Its exact line count,
byte count, SHA-256, report-only commit, final HEAD/tree, runtime identity, and
clean-state proof are supplied after the report-only commit in the external
terminal handoff, avoiding a self-referential report hash or commit identity.
