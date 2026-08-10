# Stage 2.6 reimplementation Slice 1 test-first proof

Status: `SLICE_1_TEST_FIRST_SURFACE_COMPLETE`

## Clean-room source ledger

The Slice 1 surface was derived only from the following permitted sources:

1. the exact Stage 2.6 reimplementation addendum (`583 / 20,576 / 4c1da671dd4ca3ebf7f1690dd1b540437fcd8478ea79fef5fd9c9de022a155ec`);
2. the exact original frozen Stage 2.6 contract (`1,567 / 53,304 / d6fa3fbc36492f9e6d3fe83a8906dec33d48d4e68452cb3fe2baf23d8e8e023f`);
3. the exact accepted corrected Stage 2.6 evidence (`592 / 59,216 / b195d46064685e2e76ff632cc996b33a107a5abf94577a8dd02ecfa9620c8b80`);
4. the identity-verified inherited authorities required by the original contract; and
5. exact accepted Stage 2.5 commit `a59e84381ecc0c75807a64243cf02f525ce68b66`, tree `82ee2b15088d1c14999e46d939e883f923c2cdc5`, its current source, behavior, and inherited test surface.

No attempt-1 production, test, fixture, report, diff, or content was opened,
searched, copied, or used before this proof and the Slice 1 commit were closed.
Only the attempt-1 Git metadata and exact identities authorized by addendum
Section 4 were inspected.

## Branch and first-mutation chronology

- branch created at `2026-08-10T17:51:46-04:00` directly from `a59e84381ecc0c75807a64243cf02f525ce68b66`;
- first repository content creation: `tests/fixtures/stage2_6_contract_schema.tsv`, birth/mtime `2026-08-10 17:54:46.160102406 -0400`;
- helper creation: `tests/lib/stage2_6_contract_helpers.R`, birth/mtime `2026-08-10 17:55:15.832093234 -0400`;
- runner creation: `tests/run_stage2_6_contract_tests.R`, birth/mtime `2026-08-10 18:00:09.168022096 -0400`;
- no production path existed in the changed/untracked path ledger at any point before this proof.

## Materialized paths

Exactly five Stage 2.6 fixtures:

1. `tests/fixtures/stage2_6_contract_schema.tsv`;
2. `tests/fixtures/stage2_6_dependency_dag.tsv`;
3. `tests/fixtures/stage2_6_scale_baseline.tsv`;
4. `tests/fixtures/stage2_6_provider_call_region_ledger.tsv`; and
5. `tests/fixtures/stage2_6_route_state_real_geo_ledger.tsv`.

Runner and helper:

- `tests/run_stage2_6_contract_tests.R`;
- `tests/lib/stage2_6_contract_helpers.R`.

The five fixtures include the frozen 10/12/4 schemas and vocabularies, route
DAG, current scale-object expectations, complete 48-row provider/call/region
migration ledger, exact route consequences, 14-class I/O/global-state ledger,
whole-tree denominators, inherited floors, and all four real-GEO identities.
The runner includes top-level evidence/fact/binding mutation and order
sentinels, integrity/profile/provenance/scope/source staleness sentinels, and
the complete frozen direct matrix.

The 21-row current scale-object capture was independently replayed against the
untouched Stage 2.5 classifier, controlled projection, quantile assessment,
and exact final microarray relabel consequences. Result:
`STAGE_2_6_BASELINE_SCALE_CAPTURE: 21/21 PASS`. Detached capture log:
`/tmp/sop_geo_stage2_6_slice1_baseline_capture.log`; 1 line; 45 bytes;
SHA-256 `b8966c49ea5111f169e870a054a10ed2c8d9f0603096e7f60c9f30c0f88ff40f`.

## Independent inventory proof

Command:

```text
Rscript --vanilla tests/run_stage2_6_contract_tests.R --inventory
```

Result: exit `0`; `INVENTORY_STATUS: PASS`; `78/78` uniquely named registered
cases and `228/228` registered assertions. The proof occurs after all cases are
registered and before the engine or new owner is loaded.

```text
Cases:      4+4+4+6+5+4+5+6+4+4+5+4+4+5+4+4+2+4=78
Assertions: 12+10+14+18+15+12+16+18+12+12+15+12+12+18+10+10+4+8=228
```

Detached inventory log: `/tmp/sop_geo_stage2_6_slice1_inventory.log`; 84
lines; 2,652 bytes; SHA-256
`022ccad5db6cdf1e3f1c81d5dfe6471f1ab2f89ce1cf0a59942258fbf0e4782f`.

## Honest RED execution

Command:

```text
Rscript --vanilla tests/run_stage2_6_contract_tests.R
```

Result: exit `1`; all `78/78` cases executed; `23/78` passed; `55/78` failed;
`81/228` assertions reached before individual fail-fast assertions;
`228/228` assertions remained registered and independently discoverable;
`STAGE_2_6_DIRECT_RESULT: RED`. Failures are caused by the intentionally
absent owner, absent loader/manifest entry, and absent production routing.

Detached RED log: `/tmp/sop_geo_stage2_6_slice1_red.log`; 93 lines; 4,996
bytes; SHA-256
`6550764d2bc2a09a632f1dff7d7472b0a79fdb7aa37451aff4b7a7a36f4ba020`.

No expectation was changed to alter the RED profile.

## Production no-change proof

The following command returned no path:

```text
git diff --name-only a59e84381ecc0c75807a64243cf02f525ce68b66 -- R SOP_GEO_001_v0.8.1.R software_tree_manifest.tsv VERSION
```

Required baseline identities remain:

- `R/scientific_matrix_integrity.R`: `911b69658e2916d3a40e78506c265828f6f0c5f8a5cef502fc373ad6c7a156c4`;
- `SOP_GEO_001_v0.8.1.R`: `a2325db5eeb240cf6d79193175a49697ba21e0eebfa9e29ecc6e2a3683d1f0f0`;
- `software_tree_manifest.tsv` / runtime composite: `1f10fac3b1ad3141c908a2ec575b530865eeb24c93d627c62c94b29d4282185d`;
- `VERSION`: `0.8.1`, SHA-256 `aaf6721dc37c40b4233accfc081f25776ff3bd1d2a4b9d5cea760d1c2cf86665`.

No owner, entrypoint, manifest, inherited runner, validation report, or other
production/documentation path was created or modified in Slice 1.
