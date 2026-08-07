# Annotation reference deployment v1

## Scope

The v0.8.0 candidate retains the formal v0.7.1/v0.6.6 controlled deployment
behavior for immutable Ensembl release 110 human and mouse gene-crosswalk
snapshots. Production annotation is snapshot-only: it does not call live
biomaRt or substitute another Ensembl release.

Complete snapshots are controlled external artifacts and are not stored in
Git. The repository stores their contract, pinned identities, checksums, and
minimal synthetic fixtures.

## Reference location

The default reference directory is:

```text
~/Lab_Project/Reference_Data/annotation/
```

Before starting R, a different directory may be selected with:

```sh
export SOP_GEO_ANNOTATION_REFERENCE_ROOT="<REFERENCE_ROOT>"
```

The value names the directory containing the four canonical artifacts, not its
parent. The formal script applies the same inspection, validation, and
controlled-installation rules to the default and environment-selected roots.
The selected parent must be writable when installation or replacement is
needed.

## Canonical artifacts

```text
ensembl110_human_gene_crosswalk.tsv
ensembl110_human_gene_crosswalk.manifest.tsv
ensembl110_mouse_gene_crosswalk.tsv
ensembl110_mouse_gene_crosswalk.manifest.tsv
```

Renaming an artifact is not allowed. Verified artifact bytes are immutable.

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

The loader verifies manifest schema and identity, manifest SHA-256, TSV schema,
row count, official-symbol authority, species-compatible identifiers, and TSV
SHA-256 before building the reference index.

## Controlled automatic installation

The formal implementation pins this bundle:

```text
URL: https://github.com/wzhoulab/annotation-reference-artifacts/releases/download/annotation-r110-v1/ensembl110_gene_crosswalk_bundle_v1.tar.gz
SHA-256: 1ea3f03fc2c92bfaf38f0f9b966c7d438711b35ca69a4cc1fc69c05a3d441763
```

Reference state is handled as follows:

| Observed state | Required behavior |
|---|---|
| All four canonical files pass identity and loader validation | Reuse them without downloading or rewriting. |
| Root is missing or contains no canonical artifacts | Acquire and validate the fixed bundle, then publish the reference. |
| Root is incomplete, or a canonical-only set fails integrity or loader validation | Replace it only through the same controlled bundle acquisition, complete candidate validation, and publication path. |
| Root contains unknown extra entries | Stop before downloading or deleting anything; preserve the existing content. |
| An installation lock already exists, the parent is not writable, or safe replacement/publication cannot be established | Stop without publishing a replacement. |
| Download, bundle checksum, archive safety, canonical inventory, or either species loader validation fails | Stop and leave no candidate as the active reference. |

Before publication, the implementation:

1. acquires an installation lock in the reference parent;
2. downloads only the approved bundle through the bounded request path;
3. verifies the bundle SHA-256;
4. rejects absolute, nested, duplicate, missing, extra, non-regular, or symlink
   archive entries;
5. validates the complete human and mouse snapshots and manifests in a
   temporary candidate directory; and
6. publishes the validated candidate by directory rename, then validates the
   published reference again.

Only roots whose state is recognized as safely replaceable enter the
replacement path. Unknown content, ambiguous identity, or an inability to
prove safe replacement is a stop condition.

## Manual deployment and verification

The repository checksum file
`validation/ensembl110_annotation_snapshot_artifacts.sha256` pins both TSVs
and both manifests. After placing the four canonical artifacts in the selected
reference root, verify them from a repository checkout:

```sh
repo_root="$(git rev-parse --show-toplevel)"
reference_root="${SOP_GEO_ANNOTATION_REFERENCE_ROOT:-${HOME}/Lab_Project/Reference_Data/annotation}"
(cd "$reference_root" && sha256sum -c \
  "${repo_root}/validation/ensembl110_annotation_snapshot_artifacts.sha256")
```

All four lines must report `OK`. The manifest `file_sha256` must equal the
corresponding TSV digest, and the number of TSV data rows must equal
`row_count`. Production repeats the full loader validation before use.

Changing a snapshot, manifest, filename, release, host, URL, or checksum
requires a controlled maintenance window, complete annotation regression, and
PI approval with a new reference identity. Fallback to a current/latest
reference or live remote mapping service is prohibited.
