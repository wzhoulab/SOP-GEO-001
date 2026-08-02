# Tests

All automated tests are offline. Fixtures must remain synthetic and sanitized:
no real GEO expression data, credentials, personal data or copied production
outputs.

Real-GEO acceptance is outside offline-test authority and requires separate PI
execution and approval.

## Default current-development-candidate runner

Run the current v0.7.0-dev development-candidate contracts from the repository root:

```sh
bash tests/run_all_offline_tests.sh
```

The default runner executes only these five suites, in order:

1. `run_current_scientific_reporting_tests.sh`;
2. `run_current_engineering_contract_tests.sh`;
3. `run_current_machine_record_tests.sh`;
4. `run_current_launcher_contract_tests.sh`;
5. `run_current_installation_contract_tests.sh`.

The runner targets `SOP_GEO_001_v0.7.0-dev.R`. It does not validate historical
release identity, access the network, install packages or run a real GEO
accession.

The first three suites retain 80 current R-engine contracts. The launcher suite
adds 32 Bash-only contracts and uses a synthetic `Rscript` subprocess seam; it
does not require R, source the engine or contact GEO. The installation suite
adds 30 Bash-only contracts using synthetic homes and `Rscript`; it builds and
exercises a local release asset without installing packages or accessing the
network.

The v0.7.0-dev suites retain the read-only `--doctor` contract and cover fixed
annotation auto-install, platform/assay screening, eligible-expression rosters,
strict structured supplementary mapping and estimated RNA-seq counts with
synthetic offline fixtures.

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

This 36/36 suite owns source-safe CLI behavior, structured-result diagnostics
and process exit codes, unnumbered user-visible stage reporting, the fixed-home output root,
off-home analysis preflight and working-directory-independent read-only
fixed-home Doctor lookup; repository hygiene, required-request and download
behavior; Series SOFT inventory safety, clear-Microarray on-demand discovery,
retained NCBI source files, structured scientific-review finalization and the
failure/publication lifecycle. GEOquery
capability and RNA-seq advisory files remain supporting provenance rather than
stable public contracts.

## Current machine-record contracts

```sh
bash tests/run_current_machine_record_tests.sh
```

This suite owns schema-v1 columns, ordering and vocabularies; deterministic
canonical serialization and relative-path safety; artifact inventory,
checksums and required-artifact rules; and persisted success, review and
failure outcomes.

## Current launcher contracts

```sh
bash tests/run_current_launcher_contract_tests.sh
```

This 32-case suite owns the Stage 2A WSL/Linux Bash launcher contract: one
fixed approved engine path, arbitrary-directory invocation through a home
working directory, exact argument forwarding, byte-transparent stdout/stderr,
transparent process exits, bootstrap diagnostics, PATH installation, paths
and arguments containing spaces, and rejection of higher-version interference.
It also owns direct-versus-launcher synthetic parity for GSE terminal states,
help, version, Doctor and invalid input.

The exact single argument `--uninstall` is the only management-routing
exception. The launcher must route it to the fixed installed uninstaller before
checking the R engine or `Rscript`; every nonexact form is forwarded unchanged
to the R engine. The actual installer and uninstaller are owned by the Stage 2B
suite below.

## Current installation and distribution contracts

```sh
bash tests/run_current_installation_contract_tests.sh
```

This 30-case suite owns the Stage 2B WSL/Linux user-space deployment contract:
the exact seven-file release inventory, internal and external SHA-256 records,
reproducible tar construction, fixed development identities, R prerequisite,
home-only layout, modes, manifest, non-overwriting repeat install, complete
conflict preflight, symlink rejection and PATH guidance without profile edits.

It also owns safe uninstall and emergency recovery: manifest and file identity
validation before deletion, default-negative confirmation, tolerance of
already-missing program files, fixed non-recursive targets and preservation of
`~/Lab_Project`, R files and other SOPs. All homes and payload mutations occur
under a temporary test directory.

## Historical release identity

Run the non-default historical identity gate when preparing a release or
auditing formal release provenance:

```sh
bash tests/run_historical_release_identity_tests.sh
```

The table-driven gate pins annotated releases v0.4.15 through v0.6.5 by tag
object, peeled commit, formal script path, script line count and script
SHA-256. It reads Git objects but does not source or execute any historical
production script or replay old CLI, scientific or failure behavior.

The former Phase 1A, Phase 1B and Phase 0C suites were replaced jointly by the
three current suites and this historical identity gate. Git history and
`validation/v0.6.4_stage4b1a_test_migration_map.tsv` preserve the migration
evidence.

## Consolidation status

Stage 4 test consolidation is complete. Checkpoint, legacy-current and
behavior-heavy historical suites are retired; the migration map and Git
history retain their migration evidence. The historical identity manifest
permanently fixes annotated releases v0.4.15 through v0.6.5.

The v0.7.0-dev R-engine development candidate is covered by 80 current
contracts, its Stage 2A launcher by 32 additional contracts and its Stage 2B
distribution layer by 30 additional contracts. Real-GEO acceptance remains
outside this runner; the approved v0.6.6 release evidence was reviewed
separately and is not copied into synthetic fixtures.
