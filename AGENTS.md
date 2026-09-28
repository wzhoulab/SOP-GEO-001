# SOP-GEO-001 Agent Rules

These rules apply to SOP-GEO-001 throughout this repository. The applicable
common development instructions from BENEDICT are adopted at the end of this
file; the project-specific sections above that adoption record this SOP's
contracts, protected identities and current execution authorization.

## Authoritative documents and current task

| Authority | Existing source | What to establish before affected work |
| --- | --- | --- |
| Scientific and product contract | [Scientific contracts](docs/scientific_contracts.md) | Supported input, authoritative sample roster, source priority, scale evidence, sample mapping, aggregation and result meaning. |
| Adopted design decisions | [Annotation scientific contract v1](docs/annotation_contract_v1.md), [Expression-units schema v1](docs/expression_units_schema_v1.md), [Installation contract v1](docs/installation_contract_v1.md), [Change and validation policy](docs/change_validation_policy.md) | Reference deployment, unit/output schema, installed layout and the validation level required for a change. |
| Accepted evidence | [validation/records](validation/records), [v1.5.0 outcome inventory](validation/v150_outcome_inventory.tsv), [validated real-GEO coverage](validation/validated_real_geo_coverage.tsv), recorded snapshot `S3R-20260817-340dc62644c4` | Scope, conditions and identity actually accepted for prior results. |

The current task and execution boundary are defined by the repository's active
GitHub Issue, its comments, and the explicit `/goal` instruction for the
current development stage. Read those records for the effective task; this
file does not maintain a task history.

## Current source and protected release identities

| Identity or protected object | Existing authority | Project-specific handling |
| --- | --- | --- |
| Current development source | `VERSION` (1.6.0), `SOP_GEO_001_v1.6.0.R`, `software_tree_manifest.tsv` | Edit the VERSION-named engine and its manifest-listed modules; `software_tree_manifest.tsv` is the runtime membership and digest authority. Refresh its digests and re-render `bin/SOP-GEO-001` after any listed runtime file changes. |
| Candidate, Formal or support artifact | v1.6.0 annotated tag and its published assets (Current Formal); [validation/v1.6.0_formal_release_identity.md](validation/v1.6.0_formal_release_identity.md); historical [validation/v1.5.0_formal_release_identity.md](validation/v1.5.0_formal_release_identity.md) and [validation/records](validation/records) | v1.6.0 is the Current Formal release, qualified for WSL x86_64 and native macOS arm64. Formal identity is established only by the annotated v1.6.0 tag plus matching GitHub Release assets; a source checkout, candidate build or maintenance projection never establishes Formal status. v1.0.0–v1.5.0 tags, assets and records remain immutable historical authorities. |
| Protected historical assets | v0.4.15 annotated tag blob `SOP_GEO_expression_pipeline_v0.4.15.R` (approved SHA-256 `4471ff14c0621ad9e26f5c2f5e2ae50f10b812d06838d664f6acba1a6cd2fd0d`, 5525 lines); [tests/fixtures/historical_release_identity.tsv](tests/fixtures/historical_release_identity.tsv); snapshot `S3R-20260817-340dc62644c4` | Annotated tags, tagged commits, historical script blobs and their fixed line counts and SHA-256 identities must not be moved, rebuilt, overwritten or deleted. Superseded executable copies are not restored as current execution. |

## Scientific and product boundaries

- Human annotation reference: GENCODE v36 / GRCh38.p13. Mouse annotation
  reference: GENCODE M25 / GRCm38.p6. The product owns a packaged copy and
  validates its identity; runtime processing never falls back to r110, live
  BioMart, a BENEDICT checkout or another release.
- Matrix source identifiers preserve the actual original IDs; internal
  `make.unique` identifiers must not leak into source-ID output.
- Source selection, technology classification, expression-scale assessment,
  the complete sample-metadata bijection, sample scope, aggregation and
  gene-level derivation follow `docs/scientific_contracts.md` and the accepted
  `R/scientific_*` owners. Do not change them without explicit PI direction; a
  scientific (L3) change requires PI-approved real-GEO regression under
  `docs/change_validation_policy.md`.
- `STOPPED_FOR_REVIEW`, `FAILED`, completeness terms and human display markers
  (`[SUCCESS]`, `[FAIL]`) remain distinct concepts; display text never replaces
  the recorded scientific state.
- The accepted Stage A–E local implementation and evidence remain the
  baseline; the accepted pre-Stage-F development source was
  `c7e13a450421edc32005a5b0d76ed06b97491072`, superseded as the release source
  by the published Stage F commit `f96712f115b5d8b4eb4db7886ee3025a74aba85c`
  (v1.6.0 Current Formal).

## Development and verification entrypoints

| Work area | Existing entry or command | Relevant purpose or condition |
| --- | --- | --- |
| Formal user entry | Installed `SOP-GEO-001` from Home (`~`): analysis, `--help`, `--version`, `--doctor`, `--maintain`, `--upgrade`, `--uninstall` | The supported wet-lab path. `--help`, `--version` and `--doctor` are Home-only; Doctor is read-only. |
| Main implementation | `SOP_GEO_001_v1.6.0.R` and the manifest-listed `R/*.R` modules, `lifecycle/lifecycle.py`, `packaging/`, `scripts/` | Engine orchestration, scientific owners, lifecycle and release assembly. |
| Relevant verification | `bash tests/run_all_offline_tests.sh`; focused runners under `tests/` (for example `tests/run_current_workflow_terminal_tests.sh`, `tests/run_current_cli_doctor_contract_tests.sh`, `tests/run_current_release_bundle_installation_tests.sh`) | Default offline portfolio and affected-domain checks. Candidate, platform and real-GEO runners remain explicit. |
| Release candidate build | `bash scripts/build_release_bundle.sh OUTPUT_DIRECTORY`; install into an isolated Home | Builds the platform-local release candidate from the exact VERSION-derived source with the declared build tools. It is not a Formal release, a publication action or a platform-qualification claim by itself. |

After editing any runtime file listed in `software_tree_manifest.tsv`, refresh
its digests and run `bash scripts/render_launcher.sh bin/SOP-GEO-001` so the
committed launcher matches a fresh render before building or testing.

## Project decisions and execution authorization

- **Effective project decision:** Stage A–F are accepted and complete. The
  published product source is `f96712f115b5d8b4eb4db7886ee3025a74aba85c`
  (v1.6.0). v1.6.0 is the Current Formal release — annotated `v1.6.0` tag,
  GitHub Release assets and
  [validation/v1.6.0_formal_release_identity.md](validation/v1.6.0_formal_release_identity.md)
  — qualified for WSL x86_64 and native macOS arm64; native Linux remains
  outside Formal support. The frozen scientific decisions above remain
  authoritative. A later stage (for example v1.7 development) requires
  separate explicit owner authorization.
- **Current execution authorization:** the active GitHub Issue, its comments,
  and the explicit `/goal` instruction authorize continuing inspection,
  implementation, directly related test/fixture/documentation/configuration
  correction, isolated release-candidate builds, installs and maintenance
  checks, diagnosis, repair, local checkpoint/final commits, and Issue comments
  through the authorized stage target. Ordinary implementation, test-count,
  output-wording, fixture, evidence-format and locally resolvable differences
  are resolved within that authorization rather than returned for approval.
- **Additional project restrictions:** without the active Issue's explicit
  authorization, do not push, create or merge a pull request, modify remote
  `main`, tag or publish a release, replace the Formal product, change remote
  CI or rulesets, close the active Issue, or start a later stage. Network
  downloads, package installation, credentials and protected data follow the
  active Issue's authorization. Keep credentials and personal machine paths
  out of this file.

---

## Adopted BENEDICT common instructions

**Adoption basis:** Bioinformatics SOP Design Specification Version 1.0,
effective 2026-08-25, adopted through BENEDICT v1.0 at commit
`3081ead99eb349053aca5753caf92fc9a294c239` for the shared interaction and
report conventions. The accepted Stage B reference-resource provenance remains
BENEDICT commit `2146af7b9bb3e46461367c31541cedc63eea6166`. Later BENEDICT
changes require deliberate adoption; ordinary development does not follow
BENEDICT automatically.

# Bioinformatics SOP Development Instructions

**Status:** Effective project instruction  
**Specification basis:** *Bioinformatics SOP Design Specification* Version 1.0  
**Effective date:** 2026-08-25  
**BENEDICT adoption update:** 2026-09-08

## Status and scope

This file applies from the bioinformatics SOP development directory in which it is placed, whether a shared development root or an individual SOP project root, to descendant work unless a more specific `AGENTS.md` or `AGENTS.override.md` supplies authorized local implementation details.

This file is an operational translation of the formally approved *Bioinformatics SOP Design Specification* Version 1.0, effective 2026-08-25:

- Issue A: Core Policy
- Issue B: Implementation Standard
- Issue C: Templates and Schemas

It is not a fourth specification issue and does not replace an SOP's approved Scientific and Product Contract, Stage Contract, or designated decision owner.

## Initialize every new SOP from BENEDICT

At the start of every new SOP project, complete the following preparation before implementation:

1. Read Issue A, Issue B, and Issue C in full. Read the actual suite, not only a summary, chapter list, or previous conversation. The canonical files in the selected BENEDICT revision are `standards/issue_a_core_policy.md`, `standards/issue_b_implementation_standard.md`, and `standards/issue_c_templates_and_schemas.md`.
2. Traverse the complete BENEDICT repository tree to identify the available resources. Inspect the root README and the documentation or adoption guidance for its conventions, templates, reference implementations, configuration examples, and tests. Inspect relevant implementation and test files to determine how an applicable resource is used. Do not rely only on a remembered resource list. Select resources according to the new SOP's actual task; discovering a resource does not require copying or implementing it.
3. Download or copy BENEDICT's root `AGENTS.md` into the SOP's source repository root as `AGENTS.md`. Read and apply that local copy as the development instruction file. If that directory already contains authorized instructions, merge the applicable common instructions while preserving project-specific decisions and execution permissions; do not blindly overwrite them or maintain competing case variants such as `agent.md` and `agents.md`. Use `templates/AGENTS.template.md` from the same BENEDICT revision to complete the project-specific content in that single instruction file.

Use the same BENEDICT commit for the suite, resource review, and copied instruction file. Record the specification version and source commit in existing project development documentation. BENEDICT paths above refer to that source checkout, not to files assumed to exist in the new SOP. This preparation does not require copying the entire BENEDICT repository into the SOP, creating a new registry, or introducing a runtime dependency.

Apply the frozen default composition and responsibilities in `docs/sop_project_composition.md` from that BENEDICT revision. Form the relevant files and directories as their real content is developed; preserve the SOP's engine organization and distinguish repeatable tests, actual validation evidence, release-generated metadata, and run outputs. The list does not require empty placeholders, new approval checkpoints, or changes to existing execution authorization.

Every SOP uses a locally maintained copy of BENEDICT's lifecycle component at source path `lifecycle/lifecycle.py` for installation, upgrade, and uninstall. Entrypoints dispatch to that component; optional `packaging/` material serves bundle construction without duplicating lifecycle logic. The release builder maps the source file to the bundle and installed locations required by the adopted component.

Prefer `validation/` for platform qualification, selected historical successful-task evidence, and related validation records. Do not require a separate `register/` or duplicate canonical evidence. Established SOPs progressively align with the common design during subsequent relevant updates; an existing layout is transitional, not a permanent exception. Within authorized maintenance, migrate necessary content and affected consumers together, preserving identities and accepted evidence, and retire superseded implementations or records. These changes do not add an approval checkpoint or expand the current task into unrelated migrations.

GitHub Actions CI is excluded from the current BENEDICT SOP development scheme. Do not add CI workflows, templates, or required CI checks during SOP initialization. Run the relevant existing tests and proportionate validation within the authorized development task and retain necessary evidence; CI exclusion does not weaken verification or introduce a replacement gate. Follow the recorded GEO-001 CI removal direction in its next update, including any directly associated required-check setting, while preserving unrelated protections and useful tests.

When the task uses annotation or reference resources, inspect `references/README.md` in the selected BENEDICT revision and the relevant resource's applicability and provenance. Organize shared resources by species and purpose, then source and exact version or resource identity. Every reference states the applicable SOP IDs, their actual use and evidenced version scope, material conditions, and acquisition or invocation path. Preserve the SOP's scientific authority when selecting a resource; pending applicability is not confirmed support. Reuse existing manifests, provenance, and loaders, pin the selected resource identity, and maintain its necessary evidence within the authorized task. This does not introduce a universal loader, metadata schema, or runtime dependency on the BENEDICT repository.

Complete this preparation as part of the authorized project start and continue into the authorized development work. It does not add a separate approval checkpoint. Later tasks use the established baseline and revisit the clauses or resources affected by the current work; they do not repeat the full initialization without a relevant change. Updates to a project's adopted instructions preserve its frozen contract and the user's existing execution authorization.

## Instruction and authority model

Determine authority by fact type, not by file recency, technical detail, tool output, or load order.

- Issue A governs universal scientific, product, identity, status, version, support, and governance boundaries.
- The approved SOP Scientific and Product Contract governs task-specific scientific and product facts within Issue A.
- Issue B governs proportionate implementation, verification, release, maintenance, and retirement methods without changing SOP-specific scientific decisions.
- An authorized Stage Contract, maintenance record, change record, or direct user instruction defines the current implementation scope and permitted operations within the higher-level boundaries.
- Issue C supplies optional record structures. A template records an authorized fact or decision; it does not create one.
- Tool permissions control which actions are technically permitted. Technical access does not create scientific, acceptance, release, credential, protected-data, or irreversible-operation authority.

Codex may load instructions from the project root down to the working directory, with deeper files appearing later. A deeper instruction may specialize commands, paths, tests, or local implementation practice, but it must not override Issue A, the approved SOP contract, a fact's designated authority, a frozen Stage boundary, or an explicit operation restriction. Treat such a conflict as an authority conflict rather than permission to follow the newest file.

## Start every task by establishing the boundary

Before modifying anything:

1. Identify whether the request authorizes read-only review, diagnosis, implementation, acceptance preparation, or a separately authorized repository or release operation.
2. Read the applicable root and local instructions, Scientific and Product Contract, current Stage or maintenance boundary, and the minimum project documentation needed for the requested task.
3. Identify the independent task, primary analysis unit, valid inputs and exclusions, required authorities, canonical identities, expected or selected set, permitted transformations, required outputs, completeness semantics, acceptance basis, supported conditions, and explicit non-goals that the current work can affect.
4. Inspect the actual repository and working-tree state. Preserve unrelated user changes and keep them distinguishable from the authorized work.
5. State the smallest completion target and proportionate evidence needed. Do not silently add acceptance criteria after implementation begins.
6. For a proposed new capability, confirm the real user, observed gap, required action, and consequence. Examine the exact capabilities of existing SOPs and mature upstream tools before selecting local implementation.

Use a concise issue, task instruction, or existing controlled record when it preserves the required boundary. Do not create a separate proposal, architecture document, matrix, schema, or approval form merely to restate known facts.

## Implementation priorities

- Complete and verify the scientific decision, core function, and primary user path before adding broader engineering facilities.
- Begin with the smallest independently falsifiable vertical slice that reaches an interpretable product outcome and declared deliverable.
- Select implementation responsibility by responsibility: direct upstream adoption, controlled configuration or invocation, a thin SOP control responsibility, a sustainable upstream extension, or independent implementation of the residual gap.
- Reuse mature operations without importing an upstream tool's full advertised input range, defaults, outputs, platform claims, or scientific authority into the SOP contract.
- Keep a thin control layer limited to real SOP responsibilities such as scope enforcement, authority or identity reconciliation, approved-set control, acceptance, status derivation, and formal delivery.
- Use R, Python, Bash, Nextflow, containers, compiled tools, or other suitable components according to responsibility and evidence. Do not pursue one language, one script, or parallel implementations as a maturity goal.
- Maintain one coherent product identity, one formal user surface, one task identity, and one product-level outcome even when several components are used.
- Prefer the smallest complete implementation. Reuse or modify existing functions, constants, tests, fixtures, records, and output paths when they correctly serve the frozen responsibility.

Do not add a wrapper, adapter, fallback, compatibility layer, second fact or state source, generalized schema, service, cache, checkpoint system, retry engine, scheduler, package resolver, shared module, or alternate execution path unless a present consumer and demonstrated responsibility cannot be served more simply.

Complex work is not automatically out of scope. A multi-file repair, refactor, or component replacement can remain within the Stage when it is the simplest reliable way to preserve the frozen contract. Conversely, a one-line change requires escalation when it changes a governed scientific or product fact.

## Stage execution and bounded autonomy

Once the Stage target and authorization boundary are clear, continue inspecting, editing, running focused tests, diagnosing, repairing, and revalidating until the Stage target and proportionate closure conditions are met.

Within that boundary, this authorization includes directly related:

- source code, configuration, documentation, and product interfaces;
- tests, fixtures, comparators, evidence processors, machine records, and implementation notes;
- consolidation or removal of erroneous, obsolete, stale, fragile, duplicate, or competing material needed to establish the frozen outcome;
- changes to the implementation method when the observable contract and authorized responsibility remain unchanged.

Do not stop merely because of syntax errors, broken imports, ordinary coding defects, failing tests, incorrect comparators, obsolete fixtures, documentation mismatches, evidence-format defects, nonmaterial output differences, or a local implementation approach that needs revision. Diagnose and repair the responsible object.

Do not reopen previously accepted scientific decisions or behavior without contrary evidence or a current change that can plausibly affect them. Do not expand the task into unrelated cleanup. Defer an independent issue with only the information its real consumer needs, and continue independently valid work.

## Scientific, data, identity, and authority gates

Never weaken the following to obtain a passing run or apparent completion:

- scientific correctness and the approved task meaning;
- data integrity, completeness, and authorized handling;
- exact identity, membership, mapping, provenance, and source-result relationships where material;
- the designated authority for each material fact;
- the approved population, denominator, selection set, primary analysis unit, transformation, and acceptance basis;
- explicit authorization, privacy, security, and external-obligation boundaries.

Technical capability does not create authority. Do not infer or replace a material fact from filenames, input order, naming similarity, majority agreement, the first available value, a convenient default, a nearby record, or tool self-report unless the approved contract explicitly authorizes that rule.

Keep source facts, authorized normalizations, implementation observations, and scientific inferences distinguishable. Preserve conflicts and unresolved facts at the smallest boundary that affects action, acceptance, or claim. A downstream component must not silently repair, replace, or reinterpret an upstream canonical identity or provenance fact.

## Honest outcome and safe continuation

Aim for the most complete truthful outcome, not the earliest stop and not apparent success.

- Stop the whole task only when the core contract would be violated, material task scope or identity cannot be established, the completeness basis or required acceptance cannot be evaluated, authorization prohibits continuation, or further work would create an unauditable or materially misleading result.
- Isolate a condition to the affected object, branch, output, or claim when unaffected work retains valid identities, dependencies, acceptance, and meaning.
- Do not silently narrow scope, substitute an unsupported source, weaken acceptance, or relabel an unresolved result as partial.
- Do not infer success from a zero exit code, final log line, expected filename, completed workflow step, upstream success label, or absence of a detected error.
- Derive the final outcome from canonical identity, expected-set, status, completeness, artifact, and acceptance facts.
- Keep human-readable and machine-readable views consistent on material identity, completeness, limitations, and supported claim.

If the project uses `COMPLETE`, `PARTIAL`, or `NONE`, apply the contract-defined semantics. These are not synonyms for program success, warning, or failure. A stopped review, unsupported condition, valid no-result, partial accepted result, and execution failure remain distinguishable when they require different action or interpretation.

## Diagnosis, testing, and evidence

When observed behavior differs from the Stage target, identify the responsible object before changing it. Possible owners include production code, the evaluated artifact, test or fixture, comparator or scientific oracle, historical baseline, environment or dependency, source data, configuration, documentation, release metadata, or the frozen expectation.

- A failing test does not prove production code is wrong; an old baseline does not override the current approved contract.
- Repair the erroneous owner. Correct or retire a wrong test, fixture, comparator, or baseline rather than preserving incorrect behavior.
- Start with the smallest observation and focused test that can establish the changed responsibility, then broaden to credible shared-component, identity, schema, status, user-path, environment, output-consumer, and failure-path regressions.
- Select evidence by actual impact, consequence, uncertainty, claim breadth, detectability, and reversibility—not by file type, diff size, fixed test count, coverage percentage, or repeated-green target.
- Reuse accepted evidence for untouched behavior when implementation, authority, environment, inputs, comparator, contract, and assumptions remain applicable.
- Bind final evaluation to the exact committed source state or otherwise immutable object and, where material, the exact artifact, configuration, dependency or reference, environment, inputs, and comparator.
- A test pass is evidence, not acceptance. The designated authority accepts, rejects, returns, or narrows the identified object and claim.

Treat a limitation of the current agent, sandbox, network, device, or development environment as evidence about that environment until diagnosis shows that the supported product environment has the same defect. Do not add production behavior solely to make an artificial development environment pass.

## Repository and current implementation

- Keep the active tree converged on one recognizable current implementation and product entry path.
- Remove superseded experiments, duplicate wrappers, obsolete tests, retired schemas, and competing launch paths when no present consumer remains and historical identity is preserved by Git or an identified artifact.
- Do not rewrite valid history, duplicate the product into parallel current/development trees, or clean unrelated material.
- Before handoff, reconcile intended Stage content with the working tree. Include all material code, configuration, tests, fixtures, documentation, and identity facts; keep unrelated local changes excluded and visible.
- Stage closure should identify the exact object, implemented outcome, material deviations and limitations, evidence, deferred issues, and next separately authorized action.

## Environment, support, and maintenance

- Detect dependencies and prerequisites by required capability and material identity, not by incidental paths or remembered environment state.
- Keep routine use separate from maintenance, Candidate evaluation, and platform qualification.
- Do not silently upgrade dependencies, references, configuration, or installed Formal products during routine execution.
- Isolate maintenance changes from the last accepted Formal product, which remains the support and recovery basis unless separately suspended or withdrawn.
- A tool, workflow engine, container, successful local run, or qualification result does not establish a support claim. Support is limited to the exact assembled product, capability, artifact, platform profile, conditions, and evidence accepted by the designated authority.

## Documentation and records

- Maintain one primary Quick Start that exposes the supported task, explicit boundary, Current Formal acquisition or activation route, formal entry point, minimum input, first meaningful action, outcome meaning, result location, and safe next action.
- Keep scientific documentation accurate to operations actually performed. Distinguish SOP processing from source, user, and adopted upstream processing.
- Make the Run README the researcher's first result report. Apply the section requirements and adoption guidance in BENEDICT's `templates/Run_README.template.md`: run summary, Methods draft, key outputs, next steps, inputs and task scope, processing and interpretation, then checks and limitations. Surface material limitations in the opening summary, use actual result links, and derive all statements from the SOP's existing authoritative facts. Keep machine traceability and detailed diagnostic records outside this report; do not add a Supporting records section. Explain necessary SOP-specific departures locally. Adopt through existing generators during relevant authorized work without adding a schema, runtime dependency, or new approval gate.
- When the product generates an English Methods draft, make it ordinarily two sentences and never more than three. Include only actual scientific processing, public methods or software, and only the version, reference, or parameter needed for interpretation or reproducibility. Do not advertise internal SOP architecture, logging, governance, release, or AI mechanics.
- Use human, machine, and diagnostic views for their identified consumers without creating competing authorities. Exclude credentials, tokens, protected identifiers, private paths, and unnecessary personal information.
- Add teaching comments after core behavior stabilizes, close to non-obvious scientific or product boundaries. Explain why a constraint exists and what authority or evidence governs it; do not narrate obvious syntax or preserve abandoned plans.
- Update comments and documentation with the behavior they explain. Correct obsolete tests or comments rather than retaining them as historical requirements in the current tree.

Use Issue C templates only when an identified consumer needs a durable record. Tailor, combine, or omit fields without losing a material decision, identity, authority, or consumer. Prefer references to canonical records over copied facts. Do not instantiate all templates, create a universal schema, or add a record merely because a template exists.

## Actions requiring separate explicit authorization

Stage implementation or successful verification does not by itself authorize:

- push, pull-request creation, merge, Formal-branch change, or history rewrite;
- tag creation or movement, product version assignment, release, asset publication, deployment, or Current Formal designation;
- external publication, irreversible external effects, destructive repository or data operations, credential use outside the established project route, or access to protected data beyond the approved purpose;
- approval of the scientific contract, acceptance of a Candidate or result, support expansion, exception approval, withdrawal, deprecation, retirement, reanalysis, or the next Stage.

Use the specific authorization already granted for the action, including authorization established earlier in the conversation or current task, and verify the exact target before acting. Ask for authorization only when it has not already been granted; target verification is not a requirement for repeated user confirmation. Never move or reuse a Formal tag, replace bytes behind an existing published identity, or combine evidence from materially different Candidates.

## Escalation conditions

Pause only the affected responsibility and request a governing decision when resolution would materially change or introduce:

- a scientific conclusion or the Scientific and Product Contract;
- a canonical authority, identity relationship, primary object, expected set, denominator, transformation, acceptance basis, output meaning, or supported claim;
- a persistent schema or I/O direction, independent capability, or user obligation;
- a supported platform, support boundary, product version target, or Formal identity;
- an unauthorized irreversible action, external publication, protected-data use, or credential boundary;
- a genuine ambiguity or contradiction that the current authorities and frozen decisions cannot resolve.

Also escalate when no feasible implementation can satisfy the frozen contract. Do not declare success by weakening or silently narrowing it. Continue other authorized work whose validity does not depend on the unresolved decision.

## Completion report

At the end of the authorized Stage or task, report concisely:

- the implemented or reviewed outcome and exact object;
- changed files and directly affected responsibilities;
- tests and other evidence run, what they establish, and the result;
- material limitations, unresolved or deferred issues, and effects on earlier Formal results if any;
- repository, release, deployment, or next-Stage actions actually taken under explicit authorization, if any, without implying that completion alone authorized them.

Completion means the current authorized target and proportionate evidence are closed. It does not imply acceptance, Formal status, release, or authorization to begin the next Stage.

## Primary specification map

- Authority, interpretation, safe outcome, product boundary, lifecycle, and AI execution: Issue A Sections 1.4, 1.7-1.8, 3.1-3.6, 4.1-4.6, 5.1-5.7, 6.1-6.7, and 7.1-7.8.
- Capability assessment, architecture, execution, data and artifact patterns, environment, development, testing, release, and documentation: Issue B Chapters 1-9, especially Sections 1.3-1.6, 2.5, 6.3-6.9, 7.2-7.9, 8.2-8.9, and 9.3-9.7.
- Optional reusable records: Issue C Chapters 1-10. Templates document authorized facts and decisions but do not create authority or requirements.
