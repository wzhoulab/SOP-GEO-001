# SOP-GEO-001

SOP-GEO-001 is private laboratory research software for acquiring and
harmonizing processed bulk gene-expression data from NCBI GEO.

## Current status

The current formal release is SOP-GEO-001 v0.7.0. Its active executable is
`SOP_GEO_001_v0.7.0.R`, the only current main script in the repository root.
The immutable annotated `v0.7.0` tag points to release merge commit
`125312d091acaa5503a33f1c0f697bdbbfc13631`, and the corresponding
[GitHub Release](https://github.com/wzhoulab/SOP-GEO-001/releases/tag/v0.7.0)
contains the formal six-file WSL/Linux distribution.

- `VERSION` records `0.7.0`.
- The formal script is 13,553 lines with SHA-256
  `de2ab105b78fae9173b37236af449feda24ae0be533ace909d9fbec338541695`.
- The five required offline suites pass `142/142`: 80 engine, 32 launcher,
  and 30 installation/packaging contracts.
- The independent historical identity gate passes `11/11` through annotated
  v0.7.0.
- Machine-record schema v1 remains the sole canonical run-manifest contract.

Current `main` includes post-v0.7.0 repository, test-documentation, and docs
housekeeping. Those commits do not alter the tagged release tree, published
Release asset, current engine bytes, or earlier annotated identities.

The [documentation index](docs/README.md) links the current scientific,
machine-interface, installation, deployment, governance, and project-context
documents. Historical development process remains in Git, this changelog, and
the corresponding `validation/` evidence.

## CLI and distribution

A v0.7.0 installation exposes:

```text
SOP-GEO-001 GSEXXXXX
SOP-GEO-001 --help
SOP-GEO-001 --version
SOP-GEO-001 --doctor
```

The launcher always uses one fixed approved engine under the user's home
directory and preserves its arguments, stdout, stderr, and exit status. The
release bundle installs entirely under `$HOME`, does not use `sudo`, does not
edit shell profiles, and does not bundle R.

Installation, uninstallation, bundle verification, maintainer build usage, and
platform limits are in the [local CLI guide](docs/local_cli_guide.md). Fixed
lifecycle and safety rules are in the
[installation contract](docs/installation_contract_v1.md).

An exported source snapshot can run the current offline suites but is not the
six-file formal release bundle. Historical identity verification additionally
requires the authoritative repository and its Git tag objects.

## Scientific boundary

The v0.7.0 CLI and distribution retain the v0.6.6 scientific contracts.
Normative capability and stopping rules are in
[scientific contracts](docs/scientific_contracts.md); exact annotation schemas,
stable keys, provenance, conflicts, and collapse behavior are in
[annotation contract v1](docs/annotation_contract_v1.md).

For multi-platform studies, platform-specific assay evidence must identify one
unique supported expression platform. Explicitly unsupported assays may be
excluded with an audit record; unresolved samples or conflicting platform
evidence stop safely.

Bulk RNA-seq priority remains NCBI uniformly computed counts, then one uniquely
validated author supplementary matrix, then a usable RNA-seq Series Matrix.
Coverage uses the eligible-expression GSM roster. An author matrix must form a
complete, unique, exact metadata bijection; fuzzy, substring, mixed-field, and
positional matching are prohibited.

`rnaseq_estimated_counts` is limited to explicitly documented fractional count
estimates from the selected supported quantification process. This does not
relax the non-negative integer requirement for `rnaseq_raw_counts`.

Raw-read alignment/quantification, per-GSM processed-table aggregation,
PSI/splicing-event matrices, and universal GEO-layout support remain out of
scope. Unresolved source, sample, platform, scale, or mapping identity remains
a scientific stop. The positive RNA-seq Series Matrix route has no qualifying
real-data acceptance case.

## Annotation reference and gene identity

Human and mouse resolution uses immutable Ensembl release 110 snapshots with
HGNC and MGI as official-symbol authorities. Production does not perform live
biomaRt mapping fallback.

Gene-level machine identity follows `stable_gene_key_v1`: a unique
non-conflicting Ensembl gene ID has priority, with approved unique Entrez
fallback. Symbols are display fields, never machine keys. Ambiguous,
conflicting, and unmapped features remain traceable at source level but do not
enter gene-level matrices. Source values, feature order, and sample columns are
preserved.

Complete snapshots are external deployment artifacts. A valid installed
reference is reused. A missing, incomplete, or canonical-only integrity-failed
root may be replaced through the fixed bundle, complete human/mouse validation,
and controlled publication path. Unknown extra content or a state that cannot
be proven safe stops without overwrite. See
[annotation reference deployment v1](docs/annotation_reference_deployment_v1.md).

## Network acquisition

Each required idempotent public GEO/NCBI HTTPS request is attempted once. A
recognized transient failure receives at most one retry after one three-second
wait. HTTP 404/410 resource absence and parsing or scientific failures are not
retried. Complete run-local files are reused; an exhausted transient request is
an external-access failure, not resource absence.

## Validation scope

Approved representative evidence includes:

- GSE164073: NCBI uniformly computed RNA-seq raw counts;
- GSE186775: validated author-supplementary fallback;
- GSE325374: Microarray Series Matrix;
- GSE15709: unique supported expression platform in a mixed-assay Series;
- GSE111900: eligible five-sample RNA-seq roster within a thirteen-sample
  mixed-assay Series; and
- GSE25099: controlled fixed-reference installation and use.

Five final regressions reproduced approved scientific and canonical outputs.
GSE25099 was a separate reference-install acceptance. Nine failure-enriched
studies produced five supported successes and four correct scientific safe
stops, with no false success. Separate challenge evidence covers strict
title-prefix supplementary mapping with fractional estimated counts and a
second standardized-count case.

These results do not establish universal GEO support, automatic acceptance of
all RSEM/Salmon outputs, or support for every RNA-seq Series Matrix. Complete
run outputs remain outside the repository.

## Repository boundaries

Source, governance, schemas, validation summaries, and sanitized non-network
fixtures may be version controlled. Real GEO downloads, expression matrices,
run directories, credentials, and research outputs must not be committed.

Superseded scripts and the archived educational prototype remain under
[`legacy/`](legacy/README.md) for traceability. They are not active
executables, development baselines, or automatic release-package contents.

## Development authority

Development follows `AGENTS.md`, the current docs, and the
[change and validation policy](docs/change_validation_policy.md). Commit, tag,
push, network download, package upgrade, scientific change, and release
operations require their applicable explicit authorization.
