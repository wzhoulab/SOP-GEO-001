# Legacy SOP-GEO-001 scripts

The files in this directory are retained only for historical traceability.
They are not part of the current formal SOP and must not be used as an
installation, runtime, or development baseline. The current formal main script
is [`SOP_GEO_001_v0.7.0.R`](../SOP_GEO_001_v0.7.0.R) in the repository root.

The seven versioned SOP scripts in the table were moved from the repository
root during the post-v0.7.0 layout cleanup. Their bytes and file modes were
preserved, and the immutable annotated release tags were not changed.
`geo_expression_downloader.R` was already present in `legacy/` before this
cleanup.

| File | Version or stage | Identity | Notes |
| --- | --- | --- | --- |
| `SOP_GEO_expression_pipeline_v0.4.15.R` | v0.4.15 | historical frozen baseline | PI-approved frozen internal development baseline preserved by the annotated `v0.4.15` tag; it was not a Stable Production Release. |
| `SOP_GEO_expression_pipeline_v0.5.0.R` | v0.5.0 | superseded release | File identity matches the immutable annotated `v0.5.0` release tag and is superseded by later formal versions. |
| `SOP_GEO_expression_pipeline_v0.5.1.R` | v0.5.1 | superseded release | File identity matches the immutable annotated `v0.5.1` release tag and is superseded by later formal versions. |
| `SOP_GEO_001_v0.6.3.R` | v0.6.3 | superseded release | File identity matches the immutable annotated `v0.6.3` release tag and is superseded by later formal versions. |
| `SOP_GEO_001_v0.6.4.R` | v0.6.4 | superseded release | File identity matches the immutable annotated `v0.6.4` release tag and is superseded by later formal versions. |
| `SOP_GEO_001_v0.6.5.R` | v0.6.5 | superseded release | File identity matches the immutable annotated `v0.6.5` release tag and is superseded by later formal versions. |
| `SOP_GEO_001_v0.6.6.R` | v0.6.6 | superseded release | File identity matches the immutable annotated `v0.6.6` release tag and is superseded by v0.7.0. |
| `geo_expression_downloader.R` | early prototype | historical prototype | Archived educational prototype retained for reference; it was already under `legacy/` and is not a validated production workflow. |

## Prototype line-ending provenance

- The originally imported `geo_expression_downloader.R` used CRLF line
  endings.
- Original CRLF SHA-256:
  `078575f75dcd0899ee3097162d52472b1b9e738ac3a5e16d03e4dde5fe295637`.
- The repository version has only been normalized to LF line endings.
- LF-normalized SHA-256:
  `a5b9ba4475f72088933148bba71e953fccd9172da010eb12c375633d084bc989`.
- No executable logic was changed.
