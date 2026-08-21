# Tests

The current regression authority is version-independent and has six product
responsibility domains. The portfolio is recorded in
`tests/fixtures/current_test_authority.tsv`; it contains no fixed suite or
case denominator.

The v1.5.0 formal product also removes the retired characterization and
proposal entrypoints listed in the current-main exit set. Historical formal
gates remain available through their explicit immutable runners.

| Responsibility domain | Runner | Default current CI |
| --- | --- | --- |
| Scientific contract | `tests/run_current_scientific_contract_tests.sh` | yes |
| Workflow and terminal state | `tests/run_current_workflow_terminal_tests.sh` | yes |
| Output and machine records | `tests/run_current_output_machine_record_tests.sh` | yes |
| CLI and Doctor | `tests/run_current_cli_doctor_contract_tests.sh` | yes |
| Release, bundle and installation | `tests/run_current_release_bundle_installation_tests.sh` | yes |
| Register current consistency | `tests/run_current_register_contract_tests.sh` | yes |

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
installer, dependency, science, output/schema and Register changes select the
minimum mapped domains. Mixed changes select the union.

The seven synthetic selector fixtures are checked by:

```sh
bash tests/run_impact_selector_tests.sh
```

The default portfolio is offline. It does not run real GEO, characterization,
frozen candidate archives, platform qualification, remote Release checks,
Mac ARM or native-Linux qualification.

## Explicit historical and candidate checks

The formal v1.0.0 identity gate is independent of current files and requires
an authoritative Git repository plus an explicit absolute archive and SHA:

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
evidence. They are not current authority and are not included in default CI.
