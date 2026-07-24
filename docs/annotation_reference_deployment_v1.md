# Annotation reference deployment v1

## Scope

SOP-GEO-001 v0.6.0 resolves human and mouse annotation only from immutable
Ensembl release 110 gene-crosswalk snapshots. Production must not call live
biomaRt or substitute another Ensembl release.

Complete snapshots are controlled laboratory artifacts and are not stored in
Git. The repository stores their schema, minimal synthetic fixtures and pinned
checksums only.

## Standard deployment location

The standard reference directory is:

```text
<LAB_PROJECT_ROOT>/Reference_Data/annotation/
```

With default settings, `LAB_PROJECT_ROOT` is `Lab_Project` under the process
working directory. A centrally managed location may be selected before starting
R with:

```sh
export SOP_GEO_ANNOTATION_REFERENCE_ROOT="<REFERENCE_ROOT>"
```

The variable must name the directory containing the four artifacts below, not
its parent. A run records the snapshot identity and artifact-relative filename;
it must not copy the complete snapshot into the repository.

## Canonical artifacts

```text
ensembl110_human_gene_crosswalk.tsv
ensembl110_human_gene_crosswalk.manifest.tsv
ensembl110_mouse_gene_crosswalk.tsv
ensembl110_mouse_gene_crosswalk.manifest.tsv
```

Renaming an artifact is not allowed. Snapshot TSV files are immutable after
verification.

## Manifest contract

Each manifest is a two-column, tab-separated `field`/`value` table with fields
in this exact order:

```text
snapshot_id
schema_version
archive_host
ensembl_release
species
dataset
official_symbol_attribute
row_count
file_sha256
```

Pinned identities are:

| Property | Human | Mouse |
|---|---|---|
| `snapshot_id` | `ensembl-r110-human-gene-crosswalk-v1` | `ensembl-r110-mouse-gene-crosswalk-v1` |
| `schema_version` | `annotation_reference_snapshot_v1` | `annotation_reference_snapshot_v1` |
| `archive_host` | `https://jul2023.archive.ensembl.org` | `https://jul2023.archive.ensembl.org` |
| `ensembl_release` | `110` | `110` |
| `species` | `human` | `mouse` |
| `dataset` | `hsapiens_gene_ensembl` | `mmusculus_gene_ensembl` |
| `official_symbol_attribute` | `hgnc_symbol` | `mgi_symbol` |
| `row_count` | `75739` | `57286` |
| TSV SHA-256 | `5b9de1572db5cfecedbee00295ab7736e2c313ce209a3b0d2ac2ae67017fc788` | `b3b08ca0b51a66be658d4c93cd817426c50d3568eb0294914f1e41f5822d2d74` |

The production loader checks manifest schema and identity, TSV schema, row
count, official-symbol authority and TSV SHA-256 before building the keyed
reference index. A missing snapshot produces the contract-defined
`missing_snapshot` behavior; an invalid or corrupted present artifact stops.

## Deployment verification

The repository checksum file
`validation/ensembl110_annotation_snapshot_artifacts.sha256` pins both snapshot
TSVs and both manifests. From any repository checkout:

```sh
repo_root="$(git rev-parse --show-toplevel)"
reference_root="${SOP_GEO_ANNOTATION_REFERENCE_ROOT:-${PWD}/Lab_Project/Reference_Data/annotation}"
(cd "$reference_root" && sha256sum -c \
  "${repo_root}/validation/ensembl110_annotation_snapshot_artifacts.sha256")
```

All four lines must report `OK`. The manifest `file_sha256` must also equal the
corresponding TSV digest, and the number of TSV data rows must equal
`row_count`. These checks are mandatory before a reference directory is made
available to production.

Changing a snapshot, manifest, filename, release, host or checksum requires a
laboratory maintenance window, complete annotation regression, PI approval and
a new reference identity. Production fallback to a current/latest reference is
prohibited.
