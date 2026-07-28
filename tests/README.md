# Tests

All automated tests are offline. Fixtures must remain synthetic and sanitized:
no real GEO expression data, credentials, personal data or copied production
outputs.

Real-GEO acceptance is outside offline-test authority and requires separate PI
execution and approval.

## Default current-candidate runner

Run the current v0.6.4 contracts from the repository root:

```sh
bash tests/run_all_offline_tests.sh
```

The default runner executes only these three suites, in order:

1. `run_current_scientific_reporting_tests.sh`;
2. `run_current_engineering_contract_tests.sh`;
3. `run_current_machine_record_tests.sh`.

The runner targets `SOP_GEO_001_v0.6.4-dev.R`. It does not validate historical
release identity, access the network, install packages or run a real GEO
accession.

## Current scientific and reporting contracts

```sh
bash tests/run_current_scientific_reporting_tests.sh
```

This suite owns fixed annotation snapshots and stable gene keys, annotation
resolution, expression collapse, technology and expression-scale
classification, sample identity, authoritative GEO roster/source behavior and
current human reporting contracts.

## Current engineering contracts

```sh
bash tests/run_current_engineering_contract_tests.sh
```

This suite owns source-safe CLI behavior, repository hygiene, required-request
and download behavior, Series SOFT inventory safety, clear-Microarray
on-demand discovery, retained NCBI source files and the failure/publication
lifecycle. GEOquery capability and RNA-seq advisory files remain supporting
provenance rather than stable public contracts.

## Current machine-record contracts

```sh
bash tests/run_current_machine_record_tests.sh
```

This suite owns schema-v1 columns, ordering and vocabularies; deterministic
canonical serialization and relative-path safety; artifact inventory,
checksums and required-artifact rules; and persisted success, review and
failure outcomes.

## Stage 4 transition

Stage 4B1b retired the superseded Stage 1, Stage 2, Stage 3, Stage 3.5A and
Stage 3.5B checkpoint suites, the older v0.6.3 retry/SOFT suites and the
replaced annotation/machine suites. Git history and
`validation/v0.6.4_stage4b1a_test_migration_map.tsv` retain the migration
evidence.

The Phase 1A, Phase 1B and Phase 0C files remain temporarily as non-default
historical material:

- `run_offline_tests.sh`;
- `run_phase1b_cli_tests.R` and `run_phase1b_cli_tests.sh`;
- `run_phase0c_rnaseq_coverage_tests.R` and
  `run_phase0c_rnaseq_coverage_tests.sh`.

Stage 4B2 will consolidate historical release identity behind one runner.
Formal v0.6.4 release remains blocked until Stage 4B2 is complete.
The retained historical files remain outside default current-candidate
authority until that consolidation is complete.
