# SOP-GEO-001 software-tree identity v1

## Scope

`SOP_GEO_SOFTWARE_TREE_SHA256_V1` identifies the exact first-party analysis
runtime closure used by a run. It is independent of Git identity, third-party
R packages, annotation snapshots, output data and the launcher/installer/
release archive delivery identity.

<!-- REGISTER:SOFTWARE_IDENTITY:BEGIN -->
The sole canonical runtime member list is the repository-root [`software_tree_manifest.tsv`](../software_tree_manifest.tsv). This document does not duplicate its rows.

For exact candidate `ART-DEV-V090-BOOTSTRAP`, the manifest has 15 runtime components and SHA-256 `6627af3033c538e192ce90e63f28830962b5213bd37524199b9d79c71c384ba9`. The deterministic non-authoritative projection is [`register/generated/runtime_identity.tsv`](../register/generated/runtime_identity.tsv), bound to proposed snapshot `S3R-20260812-a814927edc4c`.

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

Every final or retained run captures the entry, all listed modules and the
manifest below `04_scripts/`. The captured bytes are verified again and the
manifest digest must independently reproduce the recorded composite identity.
`script_filename` and `script_sha256` retain their historical entry-only
semantics; `gse_manifest.json` carries the composite identity without a schema
version change.

Tests, fixtures, docs, validation reports, Git metadata, packages, downloads,
cache, logs, output data, launcher and packaging files are outside this
identity. Their existing authorities remain separate.
