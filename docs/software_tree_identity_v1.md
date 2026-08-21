# SOP-GEO-001 software-tree identity v1

## Scope

The v1.4.0 formal runtime remains the latest closed product authority while
v1.5.0 development updates only the current VERSION-derived runtime tree.
The v1.5.0 tree is a candidate until its exact artifact receives Mac ARM
qualification and the formal release/Register closure is completed.

`SOP_GEO_SOFTWARE_TREE_SHA256_V1` identifies the exact first-party analysis
runtime closure used by a run. It is independent of Git identity, third-party
R packages, annotation snapshots, output data and the launcher/installer/
release archive delivery identity.

<!-- REGISTER:SOFTWARE_IDENTITY:BEGIN -->
The sole canonical runtime member list is the repository-root [`software_tree_manifest.tsv`](../software_tree_manifest.tsv). This document does not duplicate its rows.

For exact formal product `ART-FORMAL-V100`, the historical tagged manifest has 16 runtime components and SHA-256 `639501046d55644f9df2e86e0a606a517993e1dadf4806a564703c82bb734266`. The deterministic non-authoritative projection is [`register/generated/runtime_identity.tsv`](../register/generated/runtime_identity.tsv), bound to proposed snapshot `S3R-20260817-aa2c7420feef`. The current root manifest is checked separately and never substitutes for this formal object.

Register tools, generated views, validation output, snapshots, docs, and tests are outside `SOP_GEO_SOFTWARE_TREE_SHA256_V1`.
<!-- REGISTER:SOFTWARE_IDENTITY:END -->

## Canonical manifest and digest

`software_tree_manifest.tsv` has exact columns:

```text
relative_posix_path<TAB>role<TAB>sha256
```

It is UTF-8 LF text with one final newline. Rows are sorted bytewise by
relative POSIX path and then role; paths are unique, relative and contain no
`.`/`..` segment, backslash, tab or newline. SHA-256 values are lowercase
64-hex strings. The manifest does not list itself.

Allowed roles are `R_ENTRYPOINT`, `R_MODULE` and `R_RUNTIME_RESOURCE`.
The identity is:

```text
SOP_GEO_SOFTWARE_TREE_SHA256_V1:<SHA-256 of exact manifest bytes>
```

## Runtime and capture contract

Before dependency, GEO, network or analysis effects, runtime initialization:

1. resolves one runtime root independently of the user's current directory;
2. reads and structurally validates the explicit manifest;
3. proves that the explicit loaded-artifact set equals the manifest set;
4. recomputes each listed artifact SHA-256; and
5. only then loads `R/machine_contract.R`, `R/terminal_contract.R`,
   `R/machine_records.R`, `R/machine_records_io.R` and `R/cli_contract.R`, in
   that dependency order, into the entry environment.

Missing, duplicated, unlisted or hash-mismatched runtime artifacts are
technical failures and cannot silently continue.

Every final or retained run records the entry filename, entry SHA-256 and
composite runtime identity from the already verified installed runtime. The
entry, modules and software manifest are not copied into the result directory;
the manifest digest continues to reproduce the recorded composite identity.
`script_filename` and `script_sha256` retain their historical entry-only
semantics; `gse_manifest.json` carries the composite identity without a schema
version change.

Tests, fixtures, docs, validation reports, Git metadata, packages, downloads,
cache, logs, output data, launcher and packaging files are outside this
identity. Their existing authorities remain separate.
