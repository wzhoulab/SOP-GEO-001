# SOP-GEO-001

## 1. What SOP-GEO-001 does

SOP-GEO-001 acquires and organizes processed bulk gene-expression data for one
NCBI GEO Series accession. It identifies the authoritative sample roster,
separates supported units, selects an allowed expression source, preserves
provenance, and publishes reviewable matrices and machine records. It does not
download raw FASTQ/SRA reads, perform differential expression or other
downstream statistics, or replace study-specific scientific interpretation.

## 2. Supported scope and version status

The supported user platforms are WSL x86_64 and native macOS arm64. Inputs are GEO Series studies with
supported processed bulk-expression organization: NCBI uniformly computed
RNA-seq counts, validated author-provided count/TPM tables, and the supported
microarray Series Matrix route, including the approved submitter-normalized
NanoString nCounter gene-count and percentile/channel-scaled linear microarray
signal-intensity scales. Mixed organisms, platforms, units, and
out-of-scope GSMs are recorded explicitly: a sample whose direct assay metadata
or direct assay text establish a single-cell assay is an excluded unsupported
sample, not an unresolved one. Raw-read alignment and quantification,
single-cell processing, arbitrary GEO layouts, per-GSM aggregation,
PSI/splicing matrices, and downstream statistical analysis are outside this
product.

**Version status:** v1.6.0 is the current release line, qualified for WSL
x86_64 and native macOS arm64. Formal identity is established only by the
annotated `v1.6.0` tag together with the matching `SOP-GEO-001-v1.6.0.tar.gz`
and `.sha256` assets published in its GitHub Release. A source checkout, a
local candidate build or a maintenance projection does not establish Formal
status. Native Linux remains outside the supported platform target.

## 3. Quick Start

The `.tar.gz` asset and its `.sha256` sidecar below must come from the same
`v1.6.0` GitHub Release of this repository. Repository access is required; no
unauthenticated download route is provided. Use the release bundle, never
GitHub's automatic “Source code (zip/tar.gz)” archive. In WSL, `~` is the WSL
home directory; it is not the Windows path `C:\Users\...`.

1. From the `v1.6.0` GitHub Release, download `SOP-GEO-001-v1.6.0.tar.gz` and
   `SOP-GEO-001-v1.6.0.tar.gz.sha256` into Home.
2. Verify, extract and install:

```bash
cd ~
# WSL or a host with sha256sum
sha256sum -c SOP-GEO-001-v1.6.0.tar.gz.sha256
# macOS transport verification when shasum is used
shasum -a 256 -c SOP-GEO-001-v1.6.0.tar.gz.sha256
tar -xzf SOP-GEO-001-v1.6.0.tar.gz
cd SOP-GEO-001-v1.6.0
./SOP-GEO-001 --install
cd ~
SOP-GEO-001 --version
SOP-GEO-001 --doctor
SOP-GEO-001 GSE325374
```

Proceed to extraction only when checksum verification says `OK`. The archive
extracts to one top-level directory. A fresh install uses
`./SOP-GEO-001 --install`. If a supported v1.5.0 installation already exists,
its one-time adoption uses `./SOP-GEO-001 --upgrade` from this extracted
v1.6.0 bundle root; `--install` refuses to replace an older installation.
Later upgrades run the installed command from Home with exactly one matching
archive and its `.sha256` sidecar in Home, or select one archive explicitly:

```bash
cd ~
SOP-GEO-001 --upgrade
SOP-GEO-001 --upgrade --from "$HOME/Downloads/SOP-GEO-001-v1.6.0.tar.gz"
```

## 4. Routine use

Run one dataset from Home:

```bash
cd ~
SOP-GEO-001 GSE325374
```

Before formal execution, the run summarizes the requested action, the input
accession and the intended output directory, then asks:

```text
Proceed [P] / Quit [Q]
```

`P` or `Proceed` starts the run. `Q` or `Quit` cancels it without a scientific
outcome; empty input, end of input and interruption do not start it. During
execution, unnumbered `[STAGE]` lines name the current step, and progress lines
report actual completed counts for operations that have a known total.

The run ends with a human-facing summary derived from the authoritative result:
`[SUCCESS]` with the real result location, or `[FAIL]` with a short cause, the
retained evidence location when one exists, and the supported Doctor command.
`STOPPED_FOR_REVIEW`, `FAILED`, completeness and the display markers remain
distinct; `[FAIL]` does not replace the recorded scientific state.

## 5. Common commands

| Command | Purpose | Run from / example |
|---|---|---|
| `--install` | Install a fresh user-level release from the current bundle. | `cd SOP-GEO-001-v1.6.0 && ./SOP-GEO-001 --install` |
| bundle `--upgrade` | One-time adoption of the supported v1.5.0 installation. | `cd SOP-GEO-001-v1.6.0 && ./SOP-GEO-001 --upgrade` |
| `--upgrade` | Verify and activate one archive from Home through the installed command. | `cd ~ && SOP-GEO-001 --upgrade` |
| `--doctor` | Read retained evidence and report the recorded status, cause and next action. | `cd ~ && SOP-GEO-001 --doctor` |
| `--version` | Print the invoked product version. | `cd ~ && SOP-GEO-001 --version` |
| `--help` | Print the command-line reference and outcome guide. | `cd ~ && SOP-GEO-001 --help` |
| `--maintain` | Upgrade declared R dependencies, inspect Public_GEO, and write one evidence bundle. | `cd ~ && SOP-GEO-001 --maintain` |
| normal run | Process one GEO Series accession after the Proceed/Quit confirmation. | `cd ~ && SOP-GEO-001 GSE325374` |
| uninstall | Remove the verified user installation after confirmation. | `cd ~ && SOP-GEO-001 --uninstall` |

The installed `~/.local/bin/SOP-GEO-001` is the analysis launcher and the
lifecycle entry. `--upgrade [--from <archive.tar.gz>]` and `--uninstall` run
from Home through the installed product; upgrades use only an archive and
`.sha256` sidecar already in Home or named explicitly, and never contact the
network or guess a version.

`--help`, `--version` and `--doctor` are Home-only. Invoked from another
directory, including a Home subdirectory, the product refuses with a nonzero
status and asks you to run `cd ~` first; it never changes directory by itself.
Doctor is read-only: it explains retained run evidence and never resumes,
repairs, reruns or modifies a result.

Commands have two roles: the release-bundle root accepts `./SOP-GEO-001
--install` and the one-time `./SOP-GEO-001 --upgrade`; Home and the installed launcher accept analysis, help, version,
Doctor, `--maintain`, `--upgrade` and `--uninstall`. Maintenance is
maintainer-only and does not modify repository validation records, Git,
Release, scientific code, or GEO results.

| Location | Commands |
|---|---|
| Release bundle root | `./SOP-GEO-001 --install`, `./SOP-GEO-001 --upgrade` (one-time v1.5.0 adoption only) |
| Home / installed launcher | analysis, `--help`, `--version`, `--doctor`, `--maintain`, `--upgrade [--from]`, `--uninstall` |

## 6. Where to go after a run

After `SUCCESS`, start at:

```text
~/Lab_Project/Public_GEO/<GSE_ACCESSION>/
```

Confirm the `SUCCESS` marker, then open that run's `README.md`. The run report
is the researcher-first result report and follows this fixed order:

1. Run summary
2. Methods draft
3. Key outputs
4. Next steps
5. Inputs and task scope
6. Processing and interpretation
7. Checks and limitations

Start with the Run summary and its Start-here link, use the Key outputs to
choose the right matrix, and read the Checks and limitations before downstream
use. The Methods draft is researcher-editable suggested wording that describes
only the processing actually performed; it is not automatically publishable
text.

When a run is `STOPPED_FOR_REVIEW` or `FAILED`, no final project was published.
Run `cd ~` then `SOP-GEO-001 --doctor` first and follow the reported status and
action guidance. A failed or review-stopped run does not publish a final
project.

## 7. How to read output help

The run README and machine records explain the delivery at the same time:

- A **unit** is one disjoint, scientifically supported expression population;
  a study can produce more than one unit.
- A **sample** is a canonical GSM in the authoritative Series roster. The
  sample map and exclusions explain every in-scope and out-of-scope GSM.
- A **route** identifies the accepted expression-source path, such as NCBI
  uniformly computed RNA-seq counts, an author table, or the microarray Series
  Matrix route.
- A **scale** identifies the source measurement scale, such as raw counts,
  estimated counts, TPM, microarray intensity, submitter-normalized NanoString
  gene counts, or percentile-scaled linear microarray intensity, and is not
  inferred from a filename alone.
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

## 8. More help

These links point to the `v1.6.0` release source on GitHub; the extracted
bundle does not carry `docs/` or `validation/`.

- [Local CLI guide](https://github.com/wzhoulab/SOP-GEO-001/blob/v1.6.0/docs/local_cli_guide.md)
- [Installation contract](https://github.com/wzhoulab/SOP-GEO-001/blob/v1.6.0/docs/installation_contract_v1.md)
- [Scientific contracts](https://github.com/wzhoulab/SOP-GEO-001/blob/v1.6.0/docs/scientific_contracts.md)
- [Change and validation policy](https://github.com/wzhoulab/SOP-GEO-001/blob/v1.6.0/docs/change_validation_policy.md)

Annotation reference provenance: the installed runtime reads the bundled human
GENCODE v36 (GRCh38.p13) and mouse GENCODE M25 (GRCm38.p6) gene tables from
`engine/references/`. The exact resource identities, upstream sources and
checksums are recorded in the bundled `engine/references/resource_identity.tsv`
and the two `engine/references/*_provenance.json` files
([repository copy](https://github.com/wzhoulab/SOP-GEO-001/blob/v1.6.0/references/resource_identity.tsv)).

- Maintainers: from Home, run `SOP-GEO-001 --maintain` through the installed
  launcher; it creates one transferable maintenance evidence bundle. See the
  [maintenance-window note](https://github.com/wzhoulab/SOP-GEO-001/blob/v1.6.0/docs/maintenance_mode_v1.md).
- Maintainers: `bash scripts/build_release_bundle.sh OUTPUT_DIRECTORY` builds
  the platform-local release candidate from the current VERSION-derived source
  with the declared build tools. It does not commit, tag, push or publish, and
  it does not by itself establish a Formal release.

The qualified platforms are WSL x86_64 and native macOS arm64. Formal identity
is established only by the annotated `v1.6.0` tag and the two exact assets
published with its GitHub Release.
