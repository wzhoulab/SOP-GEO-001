# Tests

All automated tests are offline. Fixtures must remain synthetic and sanitized:
no real GEO expression data, credentials, personal data, or copied production
outputs. Real-GEO acceptance is outside offline-test authority and requires
separate PI execution and approval.

## Required offline suite

Run the current checkout's fixed-engine and distribution contracts from the
repository root or an exported implementation snapshot:

```sh
bash tests/run_all_offline_tests.sh
```

The runner targets `SOP_GEO_001_v0.8.1.R` and executes these suites in order:

| Suite | Command | Contracts |
| --- | --- | ---: |
| Metadata consistency | `bash tests/run_current_metadata_consistency_tests.sh` | 12 |
| Scientific and reporting | `bash tests/run_current_scientific_reporting_tests.sh` | 25 |
| Engineering | `bash tests/run_current_engineering_contract_tests.sh` | 48 |
| Machine record | `bash tests/run_current_machine_record_tests.sh` | 19 |
| Launcher | `bash tests/run_current_launcher_contract_tests.sh` | 37 |
| Installation and packaging | `bash tests/run_current_installation_contract_tests.sh` | 109 |

The required current-source total is `250/250`. The runner does not
validate historical tag identity, access the network, install packages, or run
a real GEO accession. Current-suite entry points resolve the project root from
their own paths and do not require `.git` metadata.

## Metadata consistency contracts

```sh
bash tests/run_current_metadata_consistency_tests.sh
```

This 12-case local gate binds `VERSION`, the sole engine filename and internal
constants, generated launcher, installer/uninstaller paths, bundle manifest,
release-facing current wording, CHANGELOG, current tests, and the historical
identity fixture. It deliberately does not inspect or claim an annotated tag,
GitHub Release, or published Release asset. Those external identities require
a separate post-release readback gate.

## Scientific and reporting contracts

```sh
bash tests/run_current_scientific_reporting_tests.sh
```

This 25-case suite covers fixed annotation snapshots and stable gene keys;
annotation resolution and expression collapse; technology and expression-scale
classification; sample identity; authoritative GEO roster/source behavior;
and current human reporting contracts.

## Engineering contracts

```sh
bash tests/run_current_engineering_contract_tests.sh
```

This 48-case suite covers source-safe CLI behavior, structured-result
diagnostics and process exits, stage reporting (including temporal stderr
visibility during redirected direct and launcher runs), fixed-home output and
Doctor lookup, snapshot hygiene, bounded requests and downloads, source
inventory and selection safety, retained source files, review finalization,
and the failure/publication lifecycle. It also verifies that direct namespace
calls are declared dependencies, missing mandatory packages retain technical
failure records, and acquisition catches do not convert dependency failures to
scientific review. Local package fixtures reproduce an old-loaded/new-installed
dependency conflict and verify clean-process probing, installation orchestration,
fresh validation, environment/library inheritance and original namespace
diagnostics without changing the test machine's R libraries. A second local
package fixture reproduces the loadable but incompatible dplyr 1.0.8/vctrs
0.7.3 operation, verifies a bounded user-library repair and functional mutate
validation, and exercises total condition classification across arbitrary call
types. It owns the stable `--help` contract.

## Machine-record contracts

```sh
bash tests/run_current_machine_record_tests.sh
```

This 19-case suite covers schema-v1 columns, ordering and vocabularies;
deterministic canonical serialization and relative-path safety; artifact
inventory, checksums and required-artifact rules; and persisted success,
review, and failure outcomes.

## Launcher contracts

```sh
bash tests/run_current_launcher_contract_tests.sh
```

This 37-case Bash suite covers exact `--help` and `--version` launcher fast
paths with byte-exact output, failing fake-Rscript non-invocation, operation
without Rscript, and preservation of nonexact argument semantics. It also
covers the fixed approved engine path,
arbitrary-directory invocation, exact argument forwarding, byte-transparent
output, process exits, bootstrap diagnostics, PATH installation, safe handling
of paths and arguments, and rejection of higher-version interference. It also
covers direct-versus-launcher parity and exact `--uninstall` routing. Synthetic
subprocess seams avoid R execution and network access.

## Installation and packaging contracts

```sh
bash tests/run_current_installation_contract_tests.sh
```

This 109-case Bash suite covers the exact release inventory, internal and
external SHA-256 records, reproducible packaging, manifest content, R
prerequisites, home-only installation, modes and identities, conflict and
symlink rejection, and PATH guidance without profile edits. It also covers
safe uninstall, exact four-file managed inventory, both SHA-256 backends,
abnormal HOME values, parent symlinks, repeated uninstall, and emergency
recovery while preserving `~/Lab_Project`, R files, and other SOPs. It verifies
VERSION-driven launcher generation and the same fast-path and delegation
behavior after installation. All homes, bundles, and payload mutations are
synthetic or temporary.

## Historical release identity

Run the independent historical identity gate only in the authoritative tagged
Git repository:

```sh
bash tests/run_historical_release_identity_tests.sh
```

The table-driven gate validates 13 annotated releases from v0.4.15 through
v0.8.0. It pins each tag object, peeled commit, historical script path, line
count, and SHA-256 computed from the tagged Git blob. It reads Git objects but
never sources or executes a historical production script, installs packages,
accesses the network, or runs real GEO data.

The historical `13/13` gate is separate from the required current-source
`250/250` suite. The formal v0.8.0 release record remains `238/238`. An exported
implementation snapshot intentionally lacks Git tag and object history, so
historical identity verification must run in the authoritative repository.

## v0.8.1 metadata-only engine comparison

Run this non-default Git-aware comparison in the authoritative repository:

```sh
bash tests/run_v0.8.1_metadata_only_engine_comparison.sh
```

It extracts the immutable formal v0.8.0 engine blob, verifies both engine
identities, prints the raw unified diff, and maps exactly six complete metadata
lines to fixed placeholders. The normalized files must then be byte-identical.
It does not delete lines, ignore sections, or use fuzzy regular expressions.
