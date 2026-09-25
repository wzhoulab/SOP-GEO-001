# SOP-GEO-001

## 1. What SOP-GEO-001 does

SOP-GEO-001 acquires and organizes processed bulk gene-expression data for one
NCBI GEO Series accession. It identifies the authoritative sample roster,
separates supported units, selects an allowed expression source, preserves
provenance, and publishes reviewable matrices and machine records. It does not
download raw FASTQ/SRA reads, perform differential expression or other
downstream statistics, or replace study-specific scientific interpretation.

## 2. Supported scope

The supported user platforms are WSL x86_64 and native macOS arm64. Inputs are GEO Series studies with
supported processed bulk-expression organization: NCBI uniformly computed
RNA-seq counts, validated author-provided count/TPM tables, and the supported
microarray Series Matrix route. Mixed organisms, platforms, units, and
out-of-scope GSMs are recorded explicitly. Raw-read alignment and
quantification, arbitrary GEO layouts, per-GSM aggregation, PSI/splicing
matrices, and downstream statistical analysis are outside this product.

## 3. Quick Start

The `.tar.gz` asset and its `.sha256` sidecar below must come from the same
formal GitHub Release. Use the formal release bundle, never GitHub's automatic
“Source code (zip/tar.gz)” archive. In WSL, `~` is the WSL home directory; it
is not the Windows path `C:\Users\...`.

```bash
cd ~
curl -fLO https://github.com/wzhoulab/SOP-GEO-001/releases/download/v1.5.0/SOP-GEO-001-v1.5.0.tar.gz
curl -fLO https://github.com/wzhoulab/SOP-GEO-001/releases/download/v1.5.0/SOP-GEO-001-v1.5.0.tar.gz.sha256
# WSL or a host with sha256sum
sha256sum -c SOP-GEO-001-v1.5.0.tar.gz.sha256
# macOS transport verification when shasum is used
shasum -a 256 -c SOP-GEO-001-v1.5.0.tar.gz.sha256
tar -xzf SOP-GEO-001-v1.5.0.tar.gz
cd SOP-GEO-001-v1.5.0
./SOP-GEO-001 --install
SOP-GEO-001 --doctor
SOP-GEO-001 GSE325374
```

Proceed to extraction only when checksum verification says `OK`. The archive
extracts to one top-level directory. A fresh install uses
`./SOP-GEO-001 --install`. If a supported v1.5.0 installation already exists,
its one-time adoption uses `./SOP-GEO-001 --upgrade` from the extracted bundle
root; `--install` refuses to replace an older installation. Later upgrades run
the installed command from Home with exactly one matching archive and its
`.sha256` sidecar in Home, or select one archive explicitly:

```bash
cd ~
SOP-GEO-001 --upgrade
SOP-GEO-001 --upgrade --from "$HOME/Downloads/SOP-GEO-001-v1.6.0.tar.gz"
```

## 4. Common commands

| Command | Purpose | Example |
|---|---|---|
| `--install` | Install a fresh user-level release from the current bundle. | `cd SOP-GEO-001-v1.6.0 && ./SOP-GEO-001 --install` |
| bundle `--upgrade` | One-time adoption of the supported v1.5.0 installation. | `cd SOP-GEO-001-v1.6.0 && ./SOP-GEO-001 --upgrade` |
| `--upgrade` | Verify and activate one archive from Home through the installed command. | `cd ~ && SOP-GEO-001 --upgrade` |
| `--doctor` | Show the latest retained failure and technical handoff. | `SOP-GEO-001 --doctor` |
| `--version` | Print the installed runtime version. | `SOP-GEO-001 --version` |
| `--help` | Print the runtime command and outcome guide. | `SOP-GEO-001 --help` |
| `--maintain` | Upgrade declared R dependencies, inspect Public_GEO, and write one evidence bundle. | `SOP-GEO-001 --maintain` |
| normal run | Process one GEO Series accession. | `SOP-GEO-001 GSE325374` |
| uninstall | Remove the verified user installation after confirmation. | `SOP-GEO-001 --uninstall` |

The installed `~/.local/bin/SOP-GEO-001` is the analysis launcher and the
lifecycle entry. `--upgrade [--from <archive.tar.gz>]` and `--uninstall` run
from Home through the installed product; upgrades use only an archive and
`.sha256` sidecar already in Home or named explicitly, and never contact the
network or guess a version.

Commands have two roles: the release-bundle root accepts `./SOP-GEO-001
--install` and the one-time `./SOP-GEO-001 --upgrade`; Home and the installed launcher accept analysis, help, version,
Doctor, `--maintain`, `--upgrade` and `--uninstall`. Maintenance is
maintainer-only and does not modify repository validation records, Git,
Release, scientific code, or GEO results.

| Location | Commands |
|---|---|
| Release bundle root | `./SOP-GEO-001 --install`, `./SOP-GEO-001 --upgrade` (one-time v1.5.0 adoption only) |
| Home / installed launcher | analysis, `--help`, `--version`, `--doctor`, `--maintain`, `--upgrade [--from]`, `--uninstall` |

## 5. Where to go after a run

After `SUCCESS`, start at:

```text
~/Lab_Project/Public_GEO/<GSE_ACCESSION>/
```

Confirm the `SUCCESS` marker, then read that run's `README.md`, overview,
per-unit facts, methods, limitations, terminal status, and next action. When a
run is `STOPPED_FOR_REVIEW` or `FAILED`, first run `SOP-GEO-001 --doctor` and
follow the reported status and action guidance. A failed or review-stopped run
does not publish a final project.

## 6. How to read output help

The run README and machine records explain the delivery at the same time:

- A **unit** is one disjoint, scientifically supported expression population;
  a study can produce more than one unit.
- A **sample** is a canonical GSM in the authoritative Series roster. The
  sample map and exclusions explain every in-scope and out-of-scope GSM.
- A **route** identifies the accepted expression-source path, such as NCBI
  uniformly computed RNA-seq counts, an author table, or the microarray Series
  Matrix route.
- A **scale** identifies the source measurement scale, such as raw counts,
  estimated counts, TPM, or microarray intensity, and is not inferred from a
  filename alone.
- A successful result always has the continuous top-level layout
  `00_source/` through `08_manifest/`; `04_results/` and `05_figures/` are
  reserved for future result classes and may be empty.
- For one unit, expression matrices are in `03_expression/` and the evidence
  is directly in `02_annotation/`. For multiple units, evidence is in
  `02_annotation/<unit_id>/` and matrices are named
  `03_expression/<unit_id>__<role>_expression_matrix.tsv` (or the matching
  log2 auxiliary role).
- For a single-platform unit, the published matrix names are
  `GSEXXXXX_feature_expression_matrix.tsv`,
  `GSEXXXXX_gene_expression_matrix.tsv`, and
  `GSEXXXXX_log2_visualization_matrix.tsv`. The log2 file exists only when
  the frozen conditions require it; already log-transformed input does not
  produce a redundant copy. Multi-platform and multi-unit outputs retain the
  `GSEXXXX_EU_<unit-hash>_...` naming.
- The recommended matrix is `gene_expression_matrix.tsv` when the fixed
  annotation and collapse rules produced it; otherwise it is the corresponding
  feature matrix. A multi-unit result must not be automatically combined into
  a GSE-wide matrix.
- `log2_visualization_matrix.tsv` is an auxiliary visualization input only; it
  never replaces the feature or gene matrix.
- A gene-level matrix is present only when the fixed annotation/reference and
  the route's gene-identity rules permit a complete, non-conflicting derivation.
  If it is absent, the dataset README and unit manifest state the reason;
  absence is not a silent fallback. The unit's direct evidence includes
  `sample_identity_map.tsv`, `source_file_references.tsv`, and the compressed
  `resolved_annotation_mapping.tsv.gz` with one row for every feature matrix
  row.

## 7. More help

- [Local CLI guide](docs/local_cli_guide.md)
- [Installation contract](docs/installation_contract_v1.md)
- [Scientific contracts](docs/scientific_contracts.md)
- [Formal evidence](validation/v1.0.0_stage8_6_six_domain_rc_audit.md)
- Maintainers: from Home, run `SOP-GEO-001 --maintain` through the installed
  launcher; it creates one transferable maintenance evidence bundle. See
  [the maintenance-window note](docs/maintenance_mode_v1.md).

The v1.5.0 release bundle supports WSL x86_64 and native macOS arm64. Formal
identity is established only by the annotated v1.5.0 tag and the two exact
assets published with that GitHub Release.
