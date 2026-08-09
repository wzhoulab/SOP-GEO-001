# Stage 1 scope and PR-04 call-path map

Status: implementation scope map for the frozen, unreleased Stage 1 capability
closure. Baseline: `e91f361cb4e9b9ffd83db1a63fb8e3bddaaa71de`, tree
`abc0d9adeb5822b4168900594d09c41ced4fa3cc`.

## Scope map

| Path | Current role | Required Stage 1 change | Basis |
| --- | --- | --- | --- |
| `SOP_GEO_001_v0.8.1.R` | Formal production engine: discovery, SOFT and Series Matrix parsing, PR-01/02/03/04 routing, identity, scale, annotation, serializers and terminal mapping | Add expression-unit model and invariants; per-unit PR-01/02/03 routing; remove PR-04 expression selection; canonical GSM mapping; source preservation/provenance; schema/status/claim changes | Contract 3.1 production roles; modifications must remain local to the existing engine |
| `tests/run_current_scientific_reporting_tests.R` | Current scientific contracts, including source priority, identity, scale, annotation and Methods | Convert the retained PR-04 positive logical case into negative protection and update precise source/scale/Methods claims without reducing its case count | Contract 10 and 13.1 |
| `tests/run_current_engineering_contract_tests.R` | Current route, SOFT roster, supplementary selection and terminal/CLI contracts | Protect shared parsers, remove filename-score authority expectations, and cover Stage 1 terminal/source behavior while retaining 48 logical cases | Contract 5, 9, 10 and 13.1 |
| `tests/run_current_machine_record_tests.R` | Current persisted machine-record contracts | Migrate expected current schema/status/source fields while preserving old compatibility views where required | Contract 8, 9 and 13.1 |
| `tests/run_stage1_contract_tests.R` | New Stage 1 synthetic/negative acceptance suite | Add 13 synthetic and 20 negative logical cases, including the frozen boundary-affix positive and four negative cases, with exact structural/numeric/byte assertions | Contract 13.2-13.3 and Identity Contract Addendum 1 |
| `tests/run_stage1_contract_tests.sh` | Stage 1 suite entry point | Run and report the 33-case denominator | Contract 13.1-13.3 and Identity Contract Addendum 1 |
| `tests/run_current_source_acceptance_tests.sh` | Current-source acceptance coordinator | Add the Stage 1 suite and report a minimum 177-case logical denominator | Contract 13.1 and Identity Contract Addendum 1 |
| `tests/fixtures/current_test_authority.tsv` | Test authority/count inventory | Record the new 33-case suite and revised 177-case current-source denominator | Contract 13.1 and Identity Contract Addendum 1 |
| `tests/README.md` | Test authority documentation | Document Stage 1 denominator, comparison types and exclusions | Contract 13 and 17 |
| `README.md` | Primary user-facing route, support, output and evidence claims | Remove PR-04 claims; document expression units, precise sources/scales/species, unreleased status and evidence boundaries | Contract 8, 10-12 |
| `docs/scientific_contracts.md` | Scientific route and interpretation contract | Define unit membership/source/assembly/identity/completeness and Methods rules | Contract 4-7 and 11 |
| `docs/README.md` | Current documentation index | Link the Stage 1 logical schema without changing release identity | Contract 8 |
| `docs/machine_record_schema_v1.md` | Current machine-readable output contract | Document `sop-geo-001/expression-units/1`, GSE/unit manifests and non-success qualifiers | Contract 8-9 |
| `docs/expression_units_schema_v1.md` | New logical Stage 1 schema specification | Define GSE/unit manifests, stable identity, preservation and non-success linkage | Contract 8 |
| `validation/stage1_scope_and_call_path_map.md` | This scope and shared-code audit | Keep the path-to-authority map and precise PR-04 boundary auditable | Contract 3.1 and 10.3 |
| `validation/stage1_capability_closure_report.md` | New Stage Report | Record FD-01..FD-16, tests, real comparators, evidence and Git convergence | Contract 17 |

Paths outside this table require an explicit scope-map update before modification.
Installer, launcher, dependency/bootstrap, builder, packaging, release archive, tag,
release and historical identity artifacts are forbidden for Stage 1.

## PR-04 exclusive/shared map

| Location in baseline engine | Role | Stage 1 treatment |
| --- | --- | --- |
| `series_matrix_route()` and its RNA-seq invocation after PR-02/PR-03 | PR-04-exclusive expression selector | Remove/make unreachable; emit `NO_VALIDATED_EXPRESSION_SOURCE` and `RNASEQ_SERIES_MATRIX_FORBIDDEN` |
| RNA-seq source-priority strings and priority-3 source-decision rows | PR-04-exclusive labels/claims | Remove as a success route; retain rejection provenance only |
| `choose_geo_object()` use for RNA-seq fallback | PR-04-exclusive selection behavior mixed with discovery | Restrict expression selection to PR-01; retain safe metadata screening |
| `get_geo_series_objects()` and `extract_geo_payload()` | Shared PR-01 expression parser and PR-02/03 metadata infrastructure | Preserve; add explicit assay/route gates instead of deleting |
| `parse_series_soft_header()`, `read_series_soft_sample_metadata()`, `classify_series_soft_sample_assay_roster()` | Shared authoritative roster, supplementary inventory and assay classification | Preserve and extend for T/A/X and unit membership |
| `build_sample_mapping()`, `stage1_map_sample_headers()` and metadata-field audits | Shared PR-02/03 identity validation | Tighten to canonical GSM/global strict bijection and the frozen GSE-wide exact boundary-affix recipe; no fuzzy, internal-string, per-unit-field or positional behavior |
| `rank_supplementary_files()` | Shared PR-03 bounded parsing order | Preserve only as inspection order; remove score from scientific selection authority |
| Existing PR-04 positive synthetic expectation in current scientific tests | PR-04-exclusive test claim | Convert one-for-one to both forbidden-entry negative protections |
