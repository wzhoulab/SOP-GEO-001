# Change and validation policy

## Purpose

This policy assigns validation evidence according to the highest risk implied
by a repository change. It does not replace PI approval, dataset-specific
scientific review, or controlled real-GEO validation.

The current release line is v1.6.0, qualified for WSL x86_64 and native macOS
arm64; native Linux remains outside the supported platform target. v1.6.0 is
the Current Formal release: its formal identity is established by the annotated
`v1.6.0` tag and the published assets recorded in
[validation/v1.6.0_formal_release_identity.md](../validation/v1.6.0_formal_release_identity.md).
The v1.5.0 formal identity remains bound to its exact tagged artifact and
validation records.

## Permanent boundaries

- Every approved annotated tag, tagged tree, formal executable identity, and
  published release artifact is immutable. Corrections require a new commit
  and, when release identity changes, a new version.
- The repository root contains exactly one current authoritative main script.
  Its identity is defined by the active development or formal release records.
  It and the current scientific contracts must not change without explicit
  authorization and evidence appropriate to the actual risk.
- A branch, working-tree file, filename, or untagged commit does not
  independently carry an approved release identity.
- Historical release identities are preserved by immutable annotated tags, the
  historical identity manifest, and Git object history. Superseded executable
  copies are not retained in the current tree and must not be restored as
  current execution or development baselines.
- Git may contain source, tests, governance, schemas, and sanitized fixtures.
  It must not contain real GEO downloads, expression matrices, routine run
  outputs, credentials, or machine-local absolute paths.
- Real-GEO acceptance and release approval remain PI-controlled actions.

## Responsibility and approval boundaries

- Routine users use an approved formal release, provide one GSE accession, and
  review finalized outputs. They do not independently change scientific logic.
- Developers implement only explicitly authorized changes and provide tests,
  contract review, and validation evidence proportionate to the actual risk.
- The PI independently approves real-GEO results, scientific changes, and
  formal release identity.
- AI may assist with authorized implementation, static analysis,
  documentation, and non-network testing. It cannot grant scientific or
  release approval.

## Classify before changing

Before editing, record:

1. intended paths and behavior;
2. expected risk level;
3. whether executable source, scientific contracts, dependencies, output
   semantics, or release identity can change;
4. required targeted, full-suite, historical-identity, or real-GEO evidence;
   and
5. stop or escalation conditions.

Observed impact overrides the initial label. A lower risk label cannot be used
to avoid evidence required by the actual change.

## L0 - Read-only inspection

### Scope

L0 covers actions that do not modify local or remote state, including:

- branch, commit, tag, tree, blob, hash, status, and diff inspection;
- reading source, documentation, tests, issues, PRs, or release metadata;
- checking whether expected files, refs, workflows, or protections exist; and
- comparing already available artifacts without executing the pipeline.

### Minimum evidence

- Record the inspected repository, ref, commit, or file identity.
- Report inaccessible or mismatched state as unverified.
- Do not infer a clean worktree or unchanged ref when it was not inspected.

No test run is required.

## L1 - Documentation and non-executable text

### Scope

L1 normally covers:

- documentation, spelling, comments, and explanatory examples;
- issue, PR, roadmap, and release-note text;
- non-executable status wording; and
- support descriptions that document existing behavior without changing an
  acceptance or stopping rule.

### Minimum evidence

- Confirm that only authorized paths changed.
- Review the complete diff and run `git diff --check`.
- Validate affected relative links and referenced identities.
- Parse an executable when comments or headers inside it changed and syntax
  risk is plausible.
- Confirm that no executable expression, golden identity, scientific claim,
  machine schema, or release status changed unintentionally.

Use targeted contracts, the applicable repository-defined validation
authorities with explicit denominators, or the historical identity gate when
the text is coupled to their behavior or fixed identities. Real-GEO validation
is not required for a verified documentation-only change. Escalate to L2 or L3
if text affects generated output, user decisions, executable behavior, or
scientific meaning.

## L2 - Interface, provenance, and reporting behavior

### Scope

L2 normally covers:

- CLI parsing, help, version, runner boundaries, and source-safe behavior;
- provenance, manifests, logging, Methods drafts, and report organization;
- deterministic output templates and non-scientific schema extensions;
- status-file handling and user-facing failure organization; and
- CI or test-runner configuration that does not change scientific processing.

### Minimum evidence

- Run targeted contracts for the changed behavior.
- Run every applicable repository-defined authority when the change crosses
  contracts or affects the production entry path. Report each denominator and
  every explicit authority exclusion; authority selection is not a case pass.
- Parse affected R and shell sources.
- Inspect relevant AST, exit-code, stdout, stderr, and side-effect boundaries.
- Confirm runner binding, locking, staging, failed-run retention, archive, and
  atomic publication contracts when they are in scope.
- Update deterministic goldens only when the new identity is intentional and
  PI-authorized.

A real-GEO regression is required when synthetic evidence cannot demonstrate
that run-derived facts, output presence, publication behavior, or Methods text
remain accurate. Methods generation must consume recorded facts; it must not
reclassify source, scale, annotation, or gene-level eligibility.

## L3 - Scientific logic or output semantics

### Scope

L3 includes changes to:

- source discovery, ranking, selection, fallback, or validation;
- technology or expression-scale classification;
- eligible-sample rosters, sample identity, metadata bijection, or column
  naming;
- annotation source, parsing, identifier mapping, or reference version;
- stable gene keys, conflict handling, collapse, or derived matrix values;
- scientific status, required output meaning, dimensions, or values;
- R, Bioconductor, critical package, API, or dependency versions that may
  alter results; and
- control-flow or directory changes that may alter execution order, failure
  handling, retained outputs, or publication.

### Minimum evidence

- Run every applicable repository-defined current-source, frozen-candidate,
  and release-builder authority, with explicit scope and exclusions. Test case
  counts are reports, never identity or authority.
- Run targeted scientific and synthetic contracts for the changed risk.
- Perform code, AST, protected-setting, and scientific-contract review.
- Run one or more PI-approved real-GEO regressions selected for the affected
  routes and risks.
- Record accession rationale, input identity, environment, dimensions, sample
  identity, numerical or semantic invariants, acceptance boundaries, and
  evidence SHA-256.
- Compare with an approved release or semantic baseline when applicable.
- Keep complete real-GEO evidence outside Git.

L3 changes cannot be approved by CLI or synthetic tests alone.

## Release and tag gate

A version promotion, release merge, annotated tag, or release asset requires a
final gate proportionate to all accumulated changes:

- confirm authorized commit parentage, tree, version, script path, line count,
  SHA-256, and provenance;
- run the six current responsibility domains (scientific contract; workflow
  and terminal state; output and machine records; CLI and Doctor; release,
  bundle and installation; validation-records consistency), the explicit
  frozen-candidate archive authority where requested, the release-builder
  authority where requested, and the independent v1.0.0 formal identity gate;
- rerun real-GEO evidence required by the highest included risk;
- verify repository hygiene and absence of prohibited data;
- bind evidence to the exact commit, tree, environment, and test suite;
- record limitations without turning representative evidence into a universal
  support claim; and
- obtain explicit PI authorization before merge, tag, Release, or
  distribution.

Historical annotated tags are immutable and must never be moved, rebuilt,
overwritten, or deleted.

These local gates prove source, product-bundle, builder, or Git-object
contracts only. Formal merge, annotated tag, GitHub Release, assets, sidecars,
and downloaded-asset readback require a separate post-release remote identity
gate; a local pass must not claim those remote objects exist.

## Evidence reuse

Evidence may be reused only when it remains linked to the same relevant commit
or tree, unchanged test code, and a sufficiently equivalent environment.

Rerun or replace evidence when:

- executable content or a relevant golden changed;
- environment, package, API, or external-source behavior changed;
- the tested tree cannot be proven identical to the proposed tree;
- earlier evidence did not cover the current impact surface; or
- refs, history, tags, or artifacts show unexpected drift.

Repeated testing of an unchanged tree is not required merely because a
read-only status or governance query was performed.

## Real-GEO triggers

Real-GEO validation is normally required when:

- source, scale, sample roster or mapping, annotation, collapse, keys, or
  scientific output semantics change;
- package or external API behavior can change a scientific result;
- Methods text begins using a new run-derived field or processing route;
- execution, failure, staging, archive, or publication changes may alter
  retained outputs; or
- existing real-GEO evidence cannot be associated with the proposed identity.

Verified documentation-only changes, issue management, ref inspection, and
same-tree governance operations do not require a real-GEO run.

## Test portfolio boundary

The local six-domain portfolio runs offline parsing, CLI, synthetic-runner,
contract, repository-hygiene, historical-identity, validation-record and
deterministic-template checks. It must not download real GEO data, install
uncontrolled latest dependencies, expose credentials, or commit generated
output.

The former GitHub Actions workflow `v1-current-source-required` was retired in
v1.6.0 Stage C. There is no replacement CI service or required hook: run
`bash tests/run_authority_inventory_tests.sh` and
`bash tests/run_current_source_acceptance_tests.sh` locally, or select domains
through the existing changed-path impact selector. The selected domains and
each runner failure are preserved exactly. The portfolio must not create a
combined denominator, run characterization, historical Stage suites, real-GEO,
platform qualification, consume a frozen candidate archive, query a remote
Release, or claim PI/release authority.

Real-GEO regression remains a controlled manual process with evidence retained
outside Git.

## Stop conditions

Stop and request PI direction when:

- a protected file, approved tag, pinned commit, blob, or hash does not match;
- an unexpected executable, scientific, schema, or release-identity diff
  appears;
- the worktree, index, ref, or tested tree cannot be resolved;
- required evidence is missing or cannot be linked to the proposed identity;
- a proposed change crosses its authorized scientific or release boundary;
- a real dataset, credential, host path, or prohibited output may enter Git;
  or
- an external write or destructive action is outside explicit authorization.

## Reporting

Reports should state what changed, observed risk, evidence produced or reused,
limitations and stop conditions, and the exact next approval required. Full
hash and ref appendices are expected at release boundaries, not after every
minor documentation change.
