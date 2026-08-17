# SOP-GEO-001 Stage 2.3 Scientific Population/Unit Owner Conformance Report

## 1. Executive outcome

```text
Stage checkpoint outcome: PASS
```

Stage 2.3 established one verified runtime owner for authoritative population
and expression-unit facts. The implementation preserves the Stage 2.2 accepted
product behavior, keeps `VERSION` at `0.8.1`, and does not authorize Stage 2.4,
merge, release, or version allocation.

Final executable acceptance before this report-only commit:

```text
Stage 2.3 conformance: 40/40 PASS
Stage 2.3 controlled internal matrix: 52/52 PASS
Stage 2.2 conformance: 27/27 PASS
Stage 2.1 conformance: 30/30 PASS
Stage 1 current-source: 177/177 PASS
Real-GEO comparators: 4/4 PASS
Numeric tolerance: NONE
Unauthorized observable deltas: 0
```

## 2. Authority identity and read ledger

Every authority below was identity-verified and read completely before the
applicable implementation work.

| Authority | Identity |
| --- | --- |
| Stage 2.3 Frozen Modification Contract; 1,562 lines | `cf900b12c84ebb0dd83bbe70c9b4c1e2a1f2d6ddd33a4dd2261676e7a612febf` |
| Stage 2.3 Pre-contract Scientific Boundary Evidence Report; 846 lines; 47,338 bytes | `ff628c85c596260065f68eb19117767ccdffbb95a5f34613cd7af181eb7a8173` |
| Stage 2.3 Pre-contract Evidence Directive | `052e885b99dbf647c5f88f0aecd0e2f0fa9ce077e41394c5c54969a53bb41bdd` |
| Stage 2.2 Pre-contract Boundary Evidence Report | `ea09939f76167fbd8f13f29e14fab04ce9399e540b0c1445ec52b6dab76d0a31` |
| U1–U12 / Stage 1 / Stage 2 handoff PDF | `248556b27e0ae5e93d954f36d4046a816067b1e40a61c2dcb742cdf2380fc3a3` |
| Stage 2.2 Frozen Modification Contract | `ccc95e7544e857846f368c5a9338f40606423e4e392c54a355cd34966d0d99de` |
| Stage 2.2 implementation report | `6018f502b1528edc45630fd1146418feb9a349ba6c6bb29b6d2eab07f5b37fce` |
| Stage 2.1 frozen contract | `0327b54068a0cdc1480fd2a0caaefb2b9abf6998da13febbf857c70702ed6530` |
| Stage 2.1 implementation report | `26b93dfb43b152b0824fed3fd32340bc35a74adf04c07631a065ba7e055ae308` |
| Stage 2.0 reconnaissance report | `5cf409f21f9db6ef4f74f761155c52559f0ca442343ca19d73602b5826ac3000` |
| Stage 1 capability closure report | `a08e227c1123ddba9b1957c330a6ba7f57b20d7e7d63e10e2e8e9e3529b041c6` |
| Scientific contracts | `46d71181cfb1f31b52f2562d35ba32ad3b84a42700bbc57233f93f52a91f7579` |

No historical superseded implementation was used as production authority.

## 3. Initial repository and runtime gate

Slice 0 observed and accepted:

| Field | Exact value |
| --- | --- |
| Repository root | `/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage1` |
| Branch | `stage/stage2.2-contract-substrate` |
| HEAD | `8160d12b8857bca96cb0a5e2436197cbc9c3e5e6` |
| Tree | `7898dfc66cdb46330c78c224123bfad0087129f7` |
| Engine SHA-256 | `dc85d9e4171acfff2b5ab90f6f0e81d9ca92010b1a6aff38c30a3729cf3d06bd` |
| CLI SHA-256 | `d5c64a3e02547ae270374108b650e2767290ac6fafdf59734650a087fa8cd075` |
| Software-tree manifest SHA-256 | `8738bcb58d54e20c7bca186b74b76cd488795c2485803be23a905d795f0d0171` |
| VERSION | `0.8.1` |
| Tracked files | 80 |
| Worktree/index/untracked | clean / empty / empty |
| HEAD tags | none |
| Upstream | none |

All required hashes, module identities, manifest closure, tag/upstream state,
and clean-state gates matched before branch creation or mutation.

## 4. Branch creation proof

Only the authorized branch was created:

```text
git switch -c stage/stage2.3-population-unit-owner 8160d12b8857bca96cb0a5e2436197cbc9c3e5e6
```

No other branch, worktree, tag, RC, or release identity was created.

## 5. Baseline-to-candidate commit list

| Commit | Slice responsibility |
| --- | --- |
| `6c3e726` | Slice 1: freeze 40-case/52-control conformance authority |
| `884926e` | Slice 2: establish empty verified owner/load/capture boundary |
| `2f7c53e` | Slice 3: move SOFT membership primitives |
| `a6ecec1` | Slice 4: move T/A/X classifier and create authority adapters |
| `aebdc60` | Slice 5: move unit primitives and construct immutable unit bundles |
| `0e95ee6` | Slices 6–8: make single/multi publishers and downstream paths consume facts |
| `995f22a` | Slice 8: close owner, DAG, manifest, and equivalence guards |
| `b97aed4` | Slice 8: prove consumer execution leaves facts structurally identical |

The containing report commit is supplied by the external Git handoff because
this report cannot name its own commit in advance.

## 6. Commit-to-path and slice ledger

| Slice | Authorized paths |
| --- | --- |
| 1 | `tests/run_stage2_3_contract_tests.{R,sh}`, `tests/lib/stage2_3_contract_helpers.R` |
| 2–5 | `R/scientific_population_units.R`, engine, software-tree manifest |
| 6–8 | engine consumers and narrowly adapted Stage 1/2.2 tests |
| 8 | Stage 2.3 owner/DAG fixtures and exact runtime-identity comparator expectations |
| 9 | No repository mutation; evidence logs are external |
| 10 | This validation report only |

Baseline through `b97aed4` changed 12 paths: the engine, new owner, manifest,
six Stage 2.3 test/fixture/helper paths, and three inherited test/comparator
paths plus the Stage 1 publisher test. The net pre-report diff was 1,526
insertions and 698 deletions. No public documentation, schema, launcher,
packaging, installer, `VERSION`, or scientific-contract file changed.

## 7. Final symbol owner ledger

The machine-readable ledger is
`tests/fixtures/stage2_3_symbol_owner_ledger.tsv`.

| Disposition | Symbols | Final owner |
| --- | --- | --- |
| MOVE | `make_gsm_occurrences`, `extract_expected_gsm_set`, `validate_series_soft_membership_header`, `classify_series_soft_sample_assay_roster`, `subset_series_soft_metadata_by_roster`, `stage1_sha256_text`, `stage1_canonical_gsm`, `stage1_unit_identity`, `stage1_validate_partition`, `stage1_build_expression_units`, `stage1_partition_soft_metadata` | `R/scientific_population_units.R` |
| NEW API | `derive_authoritative_population_facts`, `construct_authoritative_expression_unit_facts`, `validate_authoritative_population_unit_facts` | `R/scientific_population_units.R` |
| KEEP consumer | acquisition/parser, route/source, mapping, matrix/scale, annotation/collapse, serializer, machine, reporting, terminal/lifecycle | existing accepted owners |

Every moved symbol has exactly one production binding. Duplicate moved
bindings: 0. Unclassified moved bindings: 0. Runnable scientific owner count:
1.

## 8. Provider/caller DAG and cycle proof

The complete coarse graph is frozen at
`tests/fixtures/stage2_3_dependency_dag.tsv`.

```text
acquisition/parser evidence -> scientific_population_units
validated PR-01 mapping     -> scientific_population_units
scientific_population_units -> terminal_contract (existing review condition)
scientific_population_units -> machine_records_io (accepted SHA-256 backend)
scientific_population_units -> base R
scientific_population_units -> logical publishers / mapping checks /
                               machine projection / QC / reporting consumers
logical publishers          -> machine_records_io
```

Transitive-closure testing found no diagonal reachability: cycle count 0.
The owner has no route/source selection, mapping, matrix/header inference,
network, CLI, package bootstrap, persistent publication, reporting, or
lifecycle edge. Its only filesystem effect is the existing function-scoped
temporary digest adapter with `on.exit()` cleanup.

## 9. Population authority variants and shape proof

Exactly two variants exist:

| Variant | T/A/X authority |
| --- | --- |
| `series_soft_membership` | T from validated SOFT membership; A/X from complete classifier evidence |
| `validated_pr01_mapped_roster` | T=A from final strict mapped GSM roster; X empty; SOFT evidence NULL |

Exact field order:

```text
authoritative_roster
in_scope_roster
excluded_manifest
unresolved_roster
ordered_occurrences
classification_audit
counts
population_authority
valid
```

The `counts` vector is integer and ordered `T`, `A`, `X`, `unresolved`.
The zero-row exclusion manifest retains character columns `gsm` and
`scope_reason`. PR-01 alone uses NULL for the two inapplicable SOFT evidence
fields. Tests cover mixed 13-sample, all-expression, PR-01, permutations,
projection order, field types, and empty semantics.

## 10. Unit object, digest, ordering, and collision proof

Unit bundle order is exactly `gse_id`, `population_authority`, `units`,
`partition_summary`. Each unit is ordered exactly:

```text
gse_id, unit_id, unit_digest_sha256, unit_ordinal, gsm_roster, gsm_count,
platform_accession, experiment_membership_authority, experiment_id,
processing_semantics, organism_boundary, partition_summary
```

The identity implementation canonicalizes GSMs, bytewise sorts them, joins
with LF without terminal LF, hashes the UTF-8 bytes with the accepted backend,
uses all 64 lowercase hex characters as the full digest, and uses the first 16
characters only in `<GSE>__EU__<prefix>`. Units are sorted by full unit ID
before integer ordinal assignment.

An injected equal 16-character prefix with distinct full digests rejects as:

```text
class: simpleError / error / condition
diagnostic: Truncated expression-unit digest collision.
```

No prefix extension, counter, fallback ordering, or unit selection occurs.

## 11. Invalid populations emit no facts

The owner does not create partial objects with `valid=FALSE`. Duplicate,
unparseable, missing and wrong-GSE membership retain the accepted diagnostic
result. Unresolved evidence, conflicting eligible/out-of-scope evidence, and
empty A raise the accepted nonpublishable error carrier. Formal orchestration
then retains the existing `sop_geo_stage1_scientific_review` terminal path.
Roster narrowing and unresolved-to-A/X coercion are absent.

## 12. Preclassification two-call lifecycle proof

The runtime has exactly the two accepted orchestration calls:

- warning-tolerant preclassification at engine line 8,830;
- formal RNA population classification at engine line 10,426.

Both resolve to the moved owner. The formal result is passed into the adapter,
so it is not classified a third time. The first call remains inside the
existing `tryCatch`, preserves the exact warning
`Authoritative roster preclassification was unavailable: ...`, and is not
cached for the formal call. The formal second-call failure remains terminal.

## 13. Consumer and immutability proof

Single and multi publishers require `population_facts` and `unit_bundle`.
They no longer calculate T/A/X, digest, unit ID, ordinal, membership, or
partition. Multi-unit route/source/artifact fields are attached only to a
separate delivery list. Mapping remains GSE-wide and compare-only against the
pre-existing units.

The Stage 2.3 D-08 case snapshots both objects, runs validation, delivery
augmentation and machine projection, then proves `identical()` for each
snapshot. The Stage 1 multi-publisher test separately snapshots both objects,
runs actual persistent publication, and proves both remain identical afterward.
Real-GEO comparison closes single/multi serializer, machine, README, Methods,
QC, and reporting surfaces.

## 14. Stage 2.3 top-level denominator: 40/40

| Group | Cases | Result |
| --- | --- | ---: |
| A: module/ownership | A-01–A-06 | 6/6 |
| B: population facts | B-01–B-10 | 10/10 |
| C: expression-unit facts | C-01–C-12 | 12/12 |
| D: consumers/recomputation | D-01–D-08 | 8/8 |
| E: strict equivalence/mutations | E-01–E-04 | 4/4 |
| **Total** | **A-01–E-04** | **40/40 PASS** |

## 15. Controlled internal matrix: 52/52

Every listed subcontrol passed exact comparison with no tolerance:

| Matrix | Named controls | Result |
| --- | --- | ---: |
| Membership | B-02a duplicate; B-02b unparseable; B-02c missing; B-02d wrong GSE | 4/4 |
| Invalid population | B-10a unresolved; B-10b conflict; B-10c empty A; B-10d formal membership; B-10e warning-tolerant first call; B-10f terminal second call | 6/6 |
| Unit union | C-07a missing; C-07b unexpected | 2/2 |
| Unit overlap | C-08a shared GSM | 1/1 |
| Within-unit duplicate | C-09a duplicate occurrence | 1/1 |
| Canonical GSM | C-10a canonicalizable; C-10b invalid grammar | 2/2 |
| Unit order/collision | C-11a roster order; C-11b metadata order; C-11c group order; C-11d 16-character collision | 4/4 |
| Population/unit mutations | E-02a T; b A; c X; d reason; e unit ID; f full digest; g ordinal/order; h membership; i union; j disjoint; k delivered count | 11/11 |
| Adjacent/public mutations | E-03a route; b source/checksum; c mapping; d logical schema; e machine schema; f status; g reason; h action; i exit; j README; k Methods; l claim | 12/12 |
| Data integrity | E-04a numeric; b row order; c column order; d R type; e serialized type; f NA/NULL; g NA/empty; h annotation; i collapse | 9/9 |
| **Total** | **all named controls** | **52/52 PASS** |

Negative review diagnostics remain exactly
`GSE_UNIT_UNION_INCOMPLETE`, `GSE_UNITS_NOT_DISJOINT`,
`DUPLICATE_GSM_WITHIN_UNIT`, and `CANONICAL_GSM_IDENTITY_INVALID` with the
existing review-condition class. The collision remains an ordinary invariant
failure.

## 16. Inherited acceptance

| Authority | Final result | Raw log |
| --- | ---: | --- |
| Stage 2.3 | 40/40 and 52/52 | `stage2_3_40_52.log` (`30308efe62facd7a6e1bb52f458c75caab4478bcc407c13f59203ee7e9dbc554`) |
| Stage 2.2 | 27/27 | `stage2_2_27.log` (`f99d0f54f9ed1be4a106e1fdf8102d1d144b7cb820a5603533f2b00c9d0aaa6e`) |
| Stage 2.1 | 30/30 | `stage2_1_30.log` (`5c9b49f27bcd036ed8693a7731915f02aa71c1973bad2d9290986b7eea4adf3a`) |
| Stage 1 current-source | 177/177 | `stage1_177.log` (`a9e12cae4378ef212c90b2ae2549487a4aae16b652d1f137d2edb0863add4048`) |

All raw logs are under the external evidence root
`/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.3-evidence.z4eGC90t/`.

## 17. Four real-GEO comparators

The frozen contract prohibited GEO refresh. The comparator therefore used the
accepted Stage 1 projects, the accepted contemporaneous GSE164073 paired
baseline, and an external copy of the accepted Stage 2.2 paired projects. Only
the allowlisted Stage 2.3 runtime capture, software-identity fields, canonical
inventory hashes, and copied-root path tokens were projected into that external
candidate copy. No scientific/source/matrix/unit/report bytes were regenerated
from candidate behavior and no upstream access occurred.

| GEO | Exact result |
| --- | --- |
| GSE325374 | PR-01; T=A=20; unit `GSE325374__EU__6440cc9f1b80072e`; source, matrix and max-mean collapse exact |
| GSE164073 | PR-02; T=A=18; unit `GSE164073__EU__007c1cead1ce2a3f`; NCBI counts/source/numeric sums exact |
| GSE186775 | PR-03 ordinary; T=A=34; unit `GSE186775__EU__2e66a2ab17bc0582`; rejected/selected sources exact |
| GSE188397 | T=19/A=7/X=12; PR-03 two-unit disjoint 5+2 partition; mapping, TPM matrices and unit facts exact |

GSE188397 full digests remained:

- `d63b4f4d55f93f09f7d917e6b3542d2507c347716cbc6e78a3612faa0e6fa66c`
- `eb983a83ed5db4fe35815e0b4853001a7257cf44179428c253b703c889eb93f8`

```text
REAL_GEO_COMPARATORS: 4/4
NUMERIC_TOLERANCE: NONE
```

Raw log: `real_geo_4.log`, SHA-256
`4110b5e3528603c121565cb1b108cd57ed39ff32c5ce449c11a6c183a76561a6`.

## 18. Strict-equivalence delta ledger

| Delta | Classification |
| --- | --- |
| Engine moved definitions/provider calls and SHA-256 | authorized runtime structure |
| New owner bytes/hash | authorized runtime structure |
| Manifest row/hash and composite identity | authorized software identity |
| Captured `04_scripts/R/scientific_population_units.R` | authorized runtime capture |
| Artifact inventory runtime row/checksums | mechanically required identity |
| New Stage 2.3 tests/helpers/fixtures | authorized conformance authority |
| Inherited expected engine line/hash/runtime closure | narrow identity-only test adaptation |
| Publisher test consumes facts and checks immutability | required owner-boundary conformance |
| This validation report | authorized Stage 2.3 evidence |

Observed deltas in science, routes, sources, mapping, schema, status, reason,
action, exit, README, Methods, support claims, numeric values/types/order,
annotation, collapse, output paths, launcher, installer, packaging, or product
version: 0.

## 19. Numeric/source/annotation/collapse evidence

Numeric tolerance was and remains `NONE`. E-04 detects one-ULP numeric change,
row/column reordering, R/serialized type change, missing-value change,
annotation change, and stable-key collapse change. The four exact GEO
comparators independently retain source checksums, matrix bytes/types/order,
annotation outputs, GSE325374 max-mean behavior, RNA abundance/count behavior,
and GSE188397 TPM unit matrices. No normalization, rounding, epsilon, omitted
file, unordered comparison, or new mask was introduced.

## 20. Final runtime identities

| Runtime file | SHA-256 |
| --- | --- |
| `SOP_GEO_001_v0.8.1.R` | `9a7690845405e8f3b177d9c80702ee1b5746e2fb102b8e1e5971fbde8fd4e48d` |
| `R/cli_contract.R` | `d5c64a3e02547ae270374108b650e2767290ac6fafdf59734650a087fa8cd075` |
| `R/machine_contract.R` | `a6f84b3f25c22d8fe627dffbdd6d3033b0f793cd585358bbe23a0bae5d69b8a0` |
| `R/terminal_contract.R` | `6b462f635426e8ceb650d3106f25319316eb8bd014d624a30a027c992ef81ce7` |
| `R/machine_records.R` | `9b233d775cb5b15cff1b8e6830708eaeb22a38c4758941b6289ed39cc94f2465` |
| `R/machine_records_io.R` | `ece1f059b2e5c9a5aa4b2d0b11e43f01ce530ee06eb8c1f21b212444347164d0` |
| `R/scientific_population_units.R` | `8b5a4e35f3fd94f5b2c79784fd8f360bbdf8dd79a6efc1736da86c6190bc3552` |
| `software_tree_manifest.tsv` | `b47a27564e7dfc83e3e4a9914923ff064c846a965c5df5e966de022be8c8f32e` |
| `VERSION` | `aaf6721dc37c40b4233accfc081f25776ff3bd1d2a4b9d5cea760d1c2cf86665` |

Composite identity:

```text
SOP_GEO_SOFTWARE_TREE_SHA256_V1:b47a27564e7dfc83e3e4a9914923ff064c846a965c5df5e966de022be8c8f32e
```

## 21. Final Git closure

The last executable/test commit before this report was:

```text
branch: stage/stage2.3-population-unit-owner
HEAD:   b97aed4bdc8da2489028a5c686d57d52e20bb1c1
tree:   acbcec04029eb183a0478dc5f7c9e10624d9e6f9
```

At that point `git status --short`, cached diff, working-tree diff, and
untracked listing were empty; HEAD had no tag and the branch had no upstream.
The external handoff records the report-only containing commit and final clean
HEAD/tree.

## 22. Authorization boundary attestation

No Stage 2.4 work began. No push, PR, merge, tag, RC, Release, product-version
allocation, dependency installation, new language/runtime, or `VERSION`
change occurred. The formal released product identity remains v0.8.1. This
Stage 2.3 PASS is an implementation result for decision-layer review and does
not authorize merge, release, or the next Stage.

