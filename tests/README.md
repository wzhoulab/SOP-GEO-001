# Tests

Tests must default to non-network execution and must not create pipeline run
directories for CLI help, version, or invalid-argument cases.

Sanitized, minimal fixtures may use CSV, TSV, TXT, log, `SUCCESS`, or `FAILED`
files when needed to test schemas and controlled workflow states. Fixtures must
not contain real GEO expression data, credentials, personal data, or copied
production outputs.

Executable behavior changes require corresponding tests. Real-GEO validation
is outside automated-test authority and requires PI execution and approval.

## Unified offline entry point

Run every authorized Phase 1A and Phase 1B offline check from the repository
root:

```sh
bash tests/run_all_offline_tests.sh
```

The unified runner executes the unchanged Phase 1A suite first and stops if it
fails. It then runs the Phase 1B CLI suite. Neither phase performs a valid-GSE
production run, accesses the network, installs packages, or creates
`Lab_Project`.

## Phase 1A offline regression entry point

Run every currently authorized offline check from the repository root:

```sh
bash tests/run_offline_tests.sh
```

The runner uses only shell utilities, Git, SHA-256 tooling, and base R. It does
not access the network, install packages, create a pipeline run directory,
source the frozen script, or execute any expression parsed from it. A failed
check prints an `ERROR` message and the runner exits nonzero.

The checks protect the following Phase 1A contracts:

- the frozen file has its approved root-level filename, 5525 lines, and
  SHA-256;
- `validation/v0.4.15.sha256` contains and verifies the approved checksum;
- neither the approved filename nor the approved file content is duplicated in
  the repository;
- base R `parse()` accepts the frozen script without sourcing or executing it;
- local `main`, the annotated `v0.4.15` tag, and the pinned frozen commit map to
  the approved baseline, and the current work derives from that commit;
- repository text files have LF-only content and an applicable Git
  `text eol=lf` attribute (the policy files themselves are checked for LF bytes
  but exempted from checking whether they apply an attribute to themselves); and
- tracked paths and content do not match guarded GEO/raw-data, result,
  credential, large-binary, or machine-local absolute-path signatures.

The exact `main`-to-frozen-commit equality is a temporary guard for v0.5.0
development. Before formal merge or any approved advance of `main`, the PI must
approve an adjustment to this guard while the `v0.4.15` tag and frozen commit
remain pinned.

These are static guardrails, not scientific validation. In particular, they
cannot prove that arbitrary, deceptively named text is not real GEO data or a
credential. PI-run real-GEO acceptance, CLI behavior, GSE argument handling,
and all v0.5.0 executable behavior remain outside Phase 1A.

## Phase 1B offline CLI entry point

Run the Phase 1B checks alone from the repository root:

```sh
bash tests/run_phase1b_cli_tests.sh
```

The Phase 1B suite uses base R, shell utilities, and isolated temporary
directories. It verifies the `0.5.0` candidate identity, parses the derived
script, and proves that its complete `main()` source slice, golden SHA-256, and
AST are identical to the frozen v0.4.15 `main()`. It also protects the 16
unchanged maintainer settings, the internal GSE validator semantics, the original
`run_context`/outer-error-handler expressions, and the explicit production
binding from the direct-execution guard to `execute_pipeline`.

CLI subprocess checks cover `--help`, `--version`, missing arguments, extra
arguments, unknown options, and malformed/non-GSE accessions. Every case runs
under a new temporary working directory and asserts exact stdout, stderr, exit
status, and absence of filesystem side effects. Source-mode harnesses confirm
that inherited host arguments do not execute the CLI or `main()`. A fake runner
tests deterministic normalization of a legal GSE without entering the
scientific workflow, while sentinel failures confirm runner errors propagate
as workflow failures rather than CLI usage errors.

The CLI AST denylist is a defense-in-depth check, not a syscall-level network
or filesystem sandbox. The no-side-effect conclusion is supported jointly by
the AST check, the injected-runner boundary, source-mode tests, and isolated
temporary-working-directory checks.
