# Annotation reference deployment v1

## Scope

The v1.6.0 annotation reference is the frozen GENCODE gene-table set:

| Species | Resource ID | Upstream release | Assembly |
|---|---|---|---|
| Human | `gencode-v36-gene-table-v1` | GENCODE v36 | GRCh38.p13 |
| Mouse | `gencode-m25-gene-table-v1` | GENCODE M25 | GRCm38.p6 |

The logical annotation-reference identity used in machine records is
`gencode-gene-table-v1`. Production annotation is table-only: it reads a
product-owned local resource and never calls live biomaRt, never downloads a
reference, and never substitutes a different release or an r110 fallback.

The resource bytes live with BENEDICT as the lab's maintained copies and are
carried in the SOP-GEO-001 product bundle. GEO does not require a BENEDICT
checkout or remote access at runtime.

## Resource location

The default reference directory is the installed product's own resource
directory:

```text
<installed runtime root>/references/
```

Before starting R, a different local directory may be selected with:

```sh
export SOP_GEO_ANNOTATION_REFERENCE_ROOT="<REFERENCE_ROOT>"
```

The override selects only an alternative location for the **same frozen
resource set**. It never selects an alternate release, and it cannot enable an
implicit fallback. The same identity and integrity checks apply to both roots.

## Canonical artifacts

```text
gencode_v36_gene_table.tsv
gencode_v36_provenance.json
gencode_vM25_gene_table.tsv
gencode_vM25_provenance.json
```

`resource_identity.tsv` records the selected BENEDICT commit and the exact
per-file digest and row count. The table bytes are immutable; renaming is not
allowed.

## Pinned identities

| Property | Human | Mouse |
|---|---|---|
| Table file | `gencode_v36_gene_table.tsv` | `gencode_vM25_gene_table.tsv` |
| Table SHA-256 | `ae202ea47fcb72eb926887bb4e52979f5b8650b29d4fe5ae499f20de8b841355` | `f71afe79d8e8eaa369753648080d993fcbc9ee83e2159e05ae01dd33c3fdca9a` |
| Provenance file | `gencode_v36_provenance.json` | `gencode_vM25_provenance.json` |
| Provenance SHA-256 | `0cbb30918aba4466b3ec9c973ea3d2f6afcade7e6f5aafaa4a38416f3035163d` | `dc42bc85680dad50fd1d83d71571def379072292015630ff4c20c8ebf6a91515` |
| Row count | 60,660 | 55,401 |
| Official-symbol authority | HGNC (GENCODE `gene_name`) | MGI (GENCODE `gene_name`) |

The loader verifies each artifact's SHA-256, the table schema, the species
Ensembl pattern (including `_PAR_Y`), the exact row count, and scalar Entrez
values before building the reference index. When a table row carries several
authoritative Entrez IDs, each becomes a separate candidate entity so the
existing one-to-many ambiguity rules apply; no representative is chosen.

## Failure behavior

| Observed state | Required behavior |
|---|---|
| Both frozen artifacts pass identity and loader validation | Load the resource. |
| Artifact missing or the root absent | Report `missing_snapshot`; write source-level output and omit reference-dependent gene-level output. |
| SHA-256, schema, row count, species, or release mismatch | Stop with a truthful diagnostic and leave no substituted reference. |

Production never downloads, repairs, or rewrites a missing or corrupt resource,
and never falls back to the old `annotation-reference-artifacts` r110 bundle.

## Manual verification

After installing the product, verify the bundled resources from the installed
runtime root:

```sh
runtime_root="${HOME}/.local/share/SOP-GEO-001/releases/<version>"
(cd "$runtime_root/references" && sha256sum \
  gencode_v36_gene_table.tsv gencode_v36_provenance.json \
  gencode_vM25_gene_table.tsv gencode_vM25_provenance.json)
```

Changing a table, provenance, filename, species, release, or checksum requires a
controlled maintenance window, complete annotation regression, and PI approval
with a new reference identity. Fallback to a current/latest reference or a live
remote mapping service is prohibited.
