# Change and Validation Policy

## Purpose

This policy defines the minimum validation evidence required for changes after
the SOP-GEO-001 v0.5.0 internal release. It scales review effort to the actual
risk of a change while preserving the frozen v0.4.15 baseline, the v0.5.0
release identity, and the scientific contracts under `docs/`.

This policy does not replace PI approval, dataset-specific scientific review,
or controlled real-GEO validation. The highest risk reasonably implied by the
full change controls the classification.

## Permanent release boundaries

- `legacy/SOP_GEO_expression_pipeline_v0.4.15.R` and its approved annotated tag,
  commit, blob, line count, and SHA-256 remain immutable.
- The annotated `v0.5.0` tag must not be moved, rebuilt, overwritten, or
  deleted.
- A branch, working tree, filename, or untagged commit does not independently
  carry an approved release identity.
- Repository history may contain source, tests, governance documents, schemas,
  and sanitized fixtures. It must not contain real GEO downloads, expression
  matrices, routine run outputs, credentials, or machine-local absolute paths.
- Real-GEO acceptance and release approval remain PI-controlled actions.

## Classify before changing

Before editing, record:

1. the intended files and behavior;
2. the expected risk level;
3. whether executable source, scientific contracts, dependencies, output
   semantics, or release identity can change;
4. the minimum tests and review evidence required; and
5. the conditions that require stopping or escalating.

A task must be escalated when its observed impact is broader than its initial
classification. A lower risk label cannot be used to avoid evidence required
by the actual change.

## L0 - Read-only inspection

### Scope

L0 covers actions that do not modify local or remote state, including:

- branch, commit, tag, tree, blob, hash, status, and diff inspection;
- reading source, documentation, tests, issue metadata, or release metadata;
- checking whether expected files, branches, tags, or workflows exist; and
- comparing already available artifacts without executing the pipeline.

### Minimum evidence

- Record the inspected repository, ref, commit, or file identity.
- Report any mismatch or inaccessible state as unverified.
- Do not infer a clean working tree or unchanged remote ref when it was not
  directly inspected.

No test run is required.

## L1 - Documentation and non-executable text

### Scope

L1 normally covers:

- documentation, spelling, comments, and explanatory examples;
- issue, pull-request, roadmap, and release-note text;
- non-executable status wording; and
- a support matrix that documents existing behavior without changing
  acceptance or stopping rules.

### Minimum evidence

- Confirm that only authorized paths changed.
- Review the complete diff and run `git diff --check`.
- Parse an affected executable file when comments or headers inside that file
  were edited and syntax risk is plausible.
- Confirm that no executable expression, golden identity, scientific claim, or
  release status changed unintentionally.

The Phase 1A and Phase 1B suites and real-GEO validation are not required by
default. Escalate to L2 or L3 if an apparently textual change affects generated
output, user decisions, executable behavior, or scientific meaning.

## L2 - Interface, provenance, and reporting behavior

### Scope

L2 normally covers:

- CLI parsing, help, version, runner boundaries, and source-safe behavior;
- provenance, manifest, logging, Methods-draft generation, and report
  organization;
- deterministic output templates and non-scientific schema extensions;
- status-file handling and user-facing error organization; and
- CI or test-runner configuration that does not change scientific processing.

### Minimum evidence

- Run targeted unit and contract tests for the changed behavior.
- Run the complete offline suite when the change crosses several contracts or
  affects the production entry path.
- Parse affected R and shell sources.
- Inspect relevant AST, exit-code, stdout, stderr, and side-effect boundaries.
- Confirm that production runner binding, lock, staging, failed-run retention,
  archive, and atomic publication contracts remain intact when they are in the
  impact surface.
- Update deterministic goldens only when the new identity is intentional and
  PI-authorized.

A real-GEO regression is required when synthetic evidence cannot demonstrate
that run-derived facts, output presence, publication behavior, or Methods text
remain accurate. Methods generation must read recorded facts; it must not
reclassify source, scale, annotation, or gene-level eligibility.

## L3 - Scientific logic or output semantics

### Scope

L3 includes changes to:

- source discovery, ranking, selection, or validation;
- technology or expression-scale classification;
- sample identity, metadata bijection, or column naming;
- annotation source, parsing, identifier mapping, or annotation version;
- gene-level keys, one-to-many or many-to-one handling, collapse rules, and
  derived matrix values;
- required output meaning, scientific status, or matrix dimensions and values;
- R, Bioconductor, critical package, API, or dependency versions that may alter
  results; and
- refactoring or directory changes that may alter execution order, failure
  handling, or published content.

### Minimum evidence

- Run the complete offline suite.
- Perform code, AST, protected-setting, and scientific-contract review.
- Add or update targeted unit, contract, and synthetic tests.
- Run one or more PI-approved real-GEO regressions selected for the affected
  routes and risks.
- Record accession and selection rationale, input source identity, environment,
  matrix dimensions, sample identity, numerical or semantic invariants,
  acceptance boundaries, and report SHA-256.
- Compare with an approved release or semantic baseline when applicable.
- Keep complete real-GEO evidence outside the repository.

L3 changes cannot be approved by CLI tests alone.

## Release and tag gate

A version promotion, merge intended for release, annotated tag, or release
artifact requires a final gate proportionate to the accumulated changes:

- confirm the authorized commit, parentage, tree, version, script name, line
  count, SHA-256, and provenance identity;
- rerun the required offline and real-GEO evidence for the highest included
  risk;
- verify repository hygiene and absence of prohibited data;
- bind validation evidence to the exact commit, tree, environment, and test
  suite;
- record limitations without expanding dataset-specific validation into a
  universal support claim; and
- obtain explicit PI authorization before merge, tag, Release, or public
  distribution.

Historical annotated tags are immutable. A correction requires a new commit and
version, not movement of an approved tag.

## Evidence reuse

Existing evidence may be reused only when it remains linked to the same relevant
commit or tree, unchanged test code, and a sufficiently equivalent environment.

Rerun or replace evidence when:

- executable content or a relevant golden changed;
- the environment, package set, API, or external source behavior changed;
- the tested tree cannot be proven identical to the proposed tree;
- a previous result did not cover the current impact surface; or
- refs, history, or artifacts show unexpected drift.

Repeated testing of an unchanged commit and tree is not required merely because
a read-only status check or governance query was performed.

## Real-GEO triggers

Real-GEO validation is normally required when:

- source, scale, sample mapping, annotation, collapse, keys, or scientific
  output semantics change;
- package or external API behavior can change a scientific result;
- Methods text begins using a new run-derived field or processing route;
- execution-order, failure, staging, archive, or publication changes may alter
  retained outputs; or
- existing real-GEO evidence cannot be associated with the candidate identity.

Pure documentation, issue management, ref inspection, and same-tree governance
operations do not require a real-GEO run.

## CI boundary

Automated CI may run offline parsing, CLI, fake-runner, contract, AST,
repository-hygiene, and deterministic template tests. Default CI must not
download real GEO data, install uncontrolled latest dependencies, expose
credentials, or commit generated output.

Real-GEO regression remains a controlled, manually authorized process with
evidence retained outside Git.

## Stop conditions

Stop and request PI direction when:

- a frozen file, approved tag, pinned commit, blob, or hash does not match;
- an unexpected executable or scientific diff appears;
- the working tree, index, ref, or tested tree cannot be resolved;
- required evidence is missing or cannot be linked to the candidate identity;
- a proposed change crosses scientific-contract or release boundaries;
- a real dataset, credential, host path, or prohibited output may enter Git; or
- an external write or destructive action is outside the explicit
  authorization.

## Reporting

Routine reports should emphasize:

- what changed;
- the assigned and observed risk level;
- which new evidence was produced or reused;
- mismatches, limitations, and stop conditions; and
- the exact next approval required.

Full hash and ref appendices are expected at release boundaries, not after every
minor documentation change.
