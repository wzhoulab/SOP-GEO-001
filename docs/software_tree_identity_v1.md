# SOP-GEO-001 software-tree identity v1

## Scope

`SOP_GEO_SOFTWARE_TREE_SHA256_V1` identifies the exact first-party analysis
runtime closure used by a run. It is independent of Git identity, third-party
R packages, annotation snapshots, output data and the launcher/installer/
release archive delivery identity.

The current runtime closure contains one formal R entry script and five
non-scientific contract modules. The entry remains the only production
entrypoint and loads the modules in a deterministic provider order only after
manifest validation succeeds.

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

The current canonical manifest is:

```text
relative_posix_path	role	sha256
R/cli_contract.R	R_MODULE	d5c64a3e02547ae270374108b650e2767290ac6fafdf59734650a087fa8cd075
R/machine_contract.R	R_MODULE	a6f84b3f25c22d8fe627dffbdd6d3033b0f793cd585358bbe23a0bae5d69b8a0
R/machine_records.R	R_MODULE	9b233d775cb5b15cff1b8e6830708eaeb22a38c4758941b6289ed39cc94f2465
R/machine_records_io.R	R_MODULE	ece1f059b2e5c9a5aa4b2d0b11e43f01ce530ee06eb8c1f21b212444347164d0
R/terminal_contract.R	R_MODULE	6b462f635426e8ceb650d3106f25319316eb8bd014d624a30a027c992ef81ce7
SOP_GEO_001_v0.8.1.R	R_ENTRYPOINT	dc85d9e4171acfff2b5ab90f6f0e81d9ca92010b1a6aff38c30a3729cf3d06bd
```

Its manifest SHA-256 is
`8738bcb58d54e20c7bca186b74b76cd488795c2485803be23a905d795f0d0171`.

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
