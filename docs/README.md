# Current documentation

The current release line is v1.6.0, qualified for WSL x86_64 and native macOS
arm64; native Linux remains outside the supported platform target. Formal
identity is established by the annotated v1.6.0 tag together with the matching
GitHub Release assets (see
[validation/v1.6.0_formal_release_identity.md](../validation/v1.6.0_formal_release_identity.md));
v1.0.0–v1.5.0 formal reports, gates and validation records remain immutable
audit material.

The `docs/` directory contains only current SOP-GEO-001 contracts and guides.
Historical development sequence and retired plans remain available through Git
history and `CHANGELOG.md`. The current tree retains only selective annotation
and real-GEO acceptance evidence; status statements in those files reflect
their original recording time. Current documentation may summarize historical
evidence, but it does not alter facts or identities preserved by immutable
annotated tags.

## Retained validation evidence

- [GENCODE v36/M25 annotation reference identity](../references/resource_identity.tsv)
- [Ensembl 110 annotation artifact checksums](../validation/ensembl110_annotation_snapshot_artifacts.sha256)
  (preserved historical v1.5.0 evidence; no longer the v1.6.0 runtime reference)

## Scientific contracts

- [Scientific contracts](scientific_contracts.md)
- [Annotation scientific contract v1](annotation_contract_v1.md)

## Machine interface

- [Machine-record schema v1](machine_record_schema_v1.md)
- [Expression-units schema v1](expression_units_schema_v1.md)
- [Software-tree identity v1](software_tree_identity_v1.md)

The current non-scientific contract substrate is split into unique owners for
immutable machine constants, terminal semantics, pure machine-record builders,
and machine-record I/O/validation. The formal entry remains the sole runtime
bootstrap and orchestration owner; scientific responsibilities remain in the
accepted engine.

## Architecture conformance evidence

The deterministic historical Stage 2 evidence projection is
[`validation/generated/accepted_stage2_evidence.md`](../validation/generated/accepted_stage2_evidence.md),
bound to recorded snapshot `S3R-20260817-340dc62644c4`.

It covers accepted Stage 2.1 through Stage 2.10 as historical foundation.
Formal v1.6.0 (`ART-FORMAL-V160`) is the current published product layer; the
v1.5.0 formal layer and historical source, archive, WSL qualification and RC
evidence remain bound to their exact artifact relations in
[`validation/records`](../validation/records).

## Installation and deployment

- [Annotation reference deployment v1](annotation_reference_deployment_v1.md)
- [Installation contract v1](installation_contract_v1.md)
- [Local CLI guide](local_cli_guide.md)
- [Maintenance window](maintenance_mode_v1.md)

## Change governance

- [Change and validation policy](change_validation_policy.md)

## Current validation index

- [Validated real-GEO coverage](../validation/validated_real_geo_coverage.tsv)
