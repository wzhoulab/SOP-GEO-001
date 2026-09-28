# Tests

The current regression authority is version-independent and has six product
responsibility domains. The portfolio is recorded in
`tests/fixtures/current_test_authority.tsv`; it contains no fixed suite or
case denominator.

| Responsibility domain | Runner | `default_portfolio` |
| --- | --- | --- |
| `scientific-contract` | `tests/run_current_scientific_contract_tests.sh` | TRUE |
| `workflow-terminal-state` | `tests/run_current_workflow_terminal_tests.sh` | TRUE |
| `output-machine-record` | `tests/run_current_output_machine_record_tests.sh` | TRUE |
| `cli-doctor` | `tests/run_current_cli_doctor_contract_tests.sh` | TRUE |
| `release-bundle-installation` | `tests/run_current_release_bundle_installation_tests.sh` | TRUE |
| `validation-records-consistency` | `tests/run_current_validation_records_tests.sh` | TRUE |

Run the portfolio and its authority self-check with:

```sh
bash tests/run_authority_inventory_tests.sh
bash tests/run_current_source_acceptance_tests.sh
bash tests/run_all_offline_tests.sh
```

The current orchestrator reads the portfolio, supports
`--responsibility DOMAIN` and changed-path selection, and reports observed
case counts only as runner output. README-only changes run documentation
checks; tests-only changes run authority checks and affected runners;
installer, dependency, science, output/schema and validation/evidence changes
select the minimum mapped domains. Mixed changes select the union.

The seven synthetic selector fixtures are checked by:

```sh
bash tests/run_impact_selector_tests.sh
```

The default portfolio is offline. It does not run real GEO, characterization,
frozen candidate archives, platform qualification, remote Release checks,
Mac ARM or native-Linux qualification.

## Explicit historical and candidate checks

The current formal v1.6.0 identity gate is offline and binds the published
archive and sidecar to the recorded formal identity report and the immutable
annotated tag:

```sh
bash tests/run_v1.6.0_formal_identity_gate.sh \
  /absolute/path/SOP-GEO-001-v1.6.0.tar.gz \
  d2498e554d0c428573353fb004a49cbe6b7c6e94d5422033df76e76d9cde5536
```

Historical formal identity gates (for example v1.0.0) are independent of
current files and require an authoritative Git repository plus an explicit
absolute archive and SHA:

```sh
bash tests/run_v1.0.0_formal_identity_gate.sh \
  /absolute/path/SOP-GEO-001-v1.0.0.tar.gz \
  670495ac8137c1b2e44f9b994023565ba9de6951f262af07fb4f337dda6a614c
```

Frozen candidate validation is similarly explicit and archive-bound:

```sh
bash tests/run_frozen_rc_platform_acceptance_tests.sh \
  /absolute/path/SOP-GEO-001-v1.2.0.tar.gz EXPECTED_SHA256
```

The candidate runner rejects relative paths and noncanonical SHA values. A
candidate is not a formal Release, and ordinary development does not create or
require one.

Historical-release and characterization runners remain specialized research
evidence. They are not current authority and are not included in the default
offline portfolio.
