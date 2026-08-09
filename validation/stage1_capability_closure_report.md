# SOP-GEO-001 Stage 1 capability-closure report

## 1. Implementation result

`PASS`

The frozen Stage 1 modification contract and frozen Identity Contract
Addendum 1 were implemented on the authorized local branch. This is an
unreleased WSL candidate implementation, not a new product version, RC,
archive, tag, Release, ordinary-Linux qualification, or publication.

## 2. Exact baseline and continuity gate

| Item | Verified identity |
| --- | --- |
| Baseline branch | `dev/v0.8.1` |
| Baseline commit | `e91f361cb4e9b9ffd83db1a63fb8e3bddaaa71de` |
| Baseline tree | `abc0d9adeb5822b4168900594d09c41ced4fa3cc` |
| Formal archive | `SOP-GEO-001-v0.8.1.tar.gz`, 129,199 bytes |
| Archive SHA-256 | `e8f5da8c5ea6479d3c10e0887af7a022731d23008381e1ce86e9e7ec8fc28ff3` |
| Continued branch | `stage/stage1-capability-closure` |
| Continued stopped-state HEAD/tree | baseline commit/tree above |
| Final engine | 17,632 lines; SHA-256 `a27ae5c154d5e160088b1915a4ba0c0e972fa00d5a6b9dbe1cba3d2706f9d241` |

The Addendum continuation gate passed before further modification. The
stopped-state diff matched the preceding report and scope map; no unknown
post-report changes were present. The original worktree's 20 user-owned
mode-only changes (`100755` to `100644`) remained untouched. No reset,
discard, stash, overwrite, or baseline restart was performed. Excluded legacy
materials were not read or used. Missing merge/tag objects were not rebuilt.

## 3. Environment identity

| Field | Value |
| --- | --- |
| Date/time zone | 2026-08-09; America/New_York |
| Kernel | Linux `6.18.33.2-microsoft-standard-WSL2` |
| Architecture | `x86_64` |
| R | `4.6.1 (2026-06-24)`; `x86_64-conda-linux-gnu` |
| Candidate platform meaning | WSL implementation evidence only |
| Ordinary native Linux | `NOT_RUN` |
| Native Windows | `OUT_OF_SCOPE` |

## 4. Scope map and architecture

The complete `path -> role -> change -> authority` map and PR-04 shared-code
map are in `validation/stage1_scope_and_call_path_map.md`. Every changed path
is listed there. Installer, launcher, dependency/bootstrap, packaging,
release archive, version, tag, Release and historical identity files were not
modified.

Before Stage 1, the engine delivered one selected matrix for a GSE and could
select RNA-seq Series Matrix expression. After Stage 1, Series SOFT establishes
`T/A/X`; compatible samples are partitioned into stable expression units;
PR-01/02/03 source priority is applied per unit; unit and GSE completeness are
validated separately; and GSE/unit manifests link preserved source bytes to
canonical-GSM derived outputs. RNA-seq Series Matrix remains available only as
supporting metadata and cannot become an expression source.

## 5. FD-01 through FD-16

| Decision | Implementation/evidence | State |
| --- | --- | --- |
| FD-01 | GSE delivery object, expression units, union/disjointness and completeness | PASS |
| FD-02 | PR-04 expression selection removed; both old entry paths protected | PASS |
| FD-03 | Series SOFT authoritative `T/A/X` classifier and exclusion reasons | PASS |
| FD-04 | Membership SHA-256 unit identity, ordinal and collision invariant | PASS |
| FD-05 | Direct GSM, global strict metadata bijection, and Addendum boundary-affix method | PASS |
| FD-06 | Per-unit PR-01/02/03 priority; no within-unit source mixing | PASS |
| FD-07 | Complete candidate enumeration, assembly gates and duplicate equivalence | PASS |
| FD-08 | Raw-file preservation, byte size/SHA-256, source instance and lineage | PASS |
| FD-09 | `sop-geo-001/expression-units/1` serializers and single-unit compatibility | PASS |
| FD-10 | Product terminal/exit mapping and nonfinal partial qualifiers | PASS |
| FD-11 | Controlled source/scale labels and three-sentence Methods wording | PASS |
| FD-12 | Human/mouse fixed-reference boundary; other species feature-level only | PASS |
| FD-13 | 13 synthetic and 20 negative cases | `33/33 PASS` |
| FD-14 | Four frozen real-GEO comparators | `4/4 PASS` |
| FD-15 | Local branch and coherent local commits only | PASS |
| FD-16 | Baseline/archive identity and evidence boundaries | PASS |

## 6. PR-04 exclusive/shared code protection

The RNA-seq Series Matrix selector and success claim are unreachable. Both
PR-02-unavailable and PR-02-narrow-incomplete paths reject it with
`NO_VALIDATED_EXPRESSION_SOURCE` and provenance
`RNASEQ_SERIES_MATRIX_FORBIDDEN`. PR-01 Series Matrix expression,
Series Matrix download/parsing, metadata extraction, Series SOFT roster, and
shared PR-02/03 parsing remain active. GSE325374 directly verifies PR-01;
GSE164073 verifies PR-02; GSE186775 verifies the permitted narrow
PR-02-to-PR-03 transition.

## 7. Identity Contract Addendum 1

`GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION` was added as an identity method only.
Direct GSM remains first priority. Production enumerates authoritative fields
and valid recipes, prefers fewer transformations, records equivalent
alternatives, and stops on conflicting mappings. The method requires one
GSE-wide field, one independently established common scale, one optional
terminal whitespace-delimited scale token, one optional GSE-wide literal
boundary prefix, and a strict one-to-one/onto mapping over all in-scope
columns. Unit membership is established before and independently of identity.

The production GSE188397 run proved one seven-column string-set bijection with:

- metadata field `title`;
- `scale_id=tpm` and author suffix literal `" TPM"`;
- shared prefix literal `"SS5-"`;
- mappings `SS5-ctrl TPM -> GSM5680684`, `SS5-AS TPM -> GSM5680685`,
  `siCtrl -> GSM6205700`, `siG3BP1 -> GSM6205701`,
  `siG3BP2 -> GSM6205702`, `Total -> GSM6205703`, and
  `SG -> GSM6205704`.

The mapping was derived by projected string equality, not the listed order.
No accession, header, GSM, treatment meaning, or column position is hard-coded.

## 8. Output/schema migration

Every started run emits `run_status.json`, `gse_manifest.json`,
`gsm_manifest.tsv`, `source_manifest.tsv`, a README, preserved sources and
`units/`. Unit manifests contain stable IDs/digests, roster, route/source,
scale, feature/reference/annotation state, source instance, completeness and
provenance. Non-success records retain audit manifests and mark retained units
`RETAINED_NONFINAL`; they do not emit success markers or legacy aliases.
Complete single-unit runs retain the v0.8.1 top-level matrix views. Multi-unit
runs expose only explicit unit matrices through `gse_manifest.json`.

## 9. Terminal gate mapping

| Class | Product terminal |
| --- | --- |
| Complete scientific delivery and successful serialization | `SUCCESS/0` |
| Network/download/archive/checksum/dependency/filesystem/serialization/invariant failure | `FAILED/1` |
| Invalid CLI arguments or invocation directory | `CLI misuse/2` |
| Unresolved assay, membership, source, scale, GSM bijection, compatibility or completeness | `STOPPED_FOR_REVIEW/3` |

No fifth terminal was added. Partial artifacts are not a second success state.

## 10. Automated WSL acceptance

Final command: `bash tests/run_current_source_acceptance_tests.sh`

| Suite | Logical/physical result |
| --- | ---: |
| Source-local metadata | `11/11 PASS` |
| Scientific/reporting | `25/25 PASS` |
| Engineering | `48/48 PASS` |
| Machine record | `19/19 PASS` |
| Launcher | `37/37 PASS` |
| Installation source boundary | `4/4 PASS` |
| Stage 1 synthetic/negative | `33/33 PASS` |
| Total current-source denominator | `177/177 PASS` |

The 177 cases are the original 144 logical cases plus 13 synthetic and 20
negative Stage 1 cases. No case was deleted, skipped, xfailed, merged away, or
weakened. The former PR-04 positive was converted one-for-one to negative
protection. The exact engine identity guard was updated only after code
stabilized.

### Synthetic acceptance

| IDs | Result | Coverage |
| --- | --- | --- |
| S1-SYN-01..03 | PASS | PR-01, PR-02, complete PR-02-to-PR-03 fallback |
| S1-SYN-04..05 | PASS | multiple GPLs and two explicit experiments on one GPL |
| S1-SYN-06..07 | PASS | compatible assembly and equivalent duplicate selection |
| S1-SYN-08..09 | PASS | direct GSM and global strict metadata bijection |
| S1-SYN-10..12 | PASS | preservation, schema/stable keys, species/scale/source |
| S1-SYN-13 | PASS | GSE188397-shaped global exact boundary-affix bijection |

### Negative acceptance

| IDs | Result | Coverage |
| --- | --- | --- |
| S1-NEG-01..02 | PASS | both PR-04 re-entry paths forbidden |
| S1-NEG-03..07 | PASS | non-equivalent sources/assemblies, scale, feature/reference and overlap conflicts |
| S1-NEG-08..12 | PASS | incomplete union, prohibited identity, duplicate/unmapped columns and partial delivery |
| S1-NEG-13..16 | PASS | technical failure, CLI misuse, spatial/no-scope and species boundary |
| S1-NEG-17 | PASS | per-sample/per-unit prefixes forbidden |
| S1-NEG-18 | PASS | unvalidated/nonterminal suffix forbidden |
| S1-NEG-19 | PASS | collision, duplicate and unmapped projection rejected |
| S1-NEG-20 | PASS | conflicting valid affix mappings stop |

## 11. Real-GEO comparator results

All four are `DIRECT_CURRENT_VERSION_RUN`, bound to engine SHA-256
`a27ae5c154d5e160088b1915a4ba0c0e972fa00d5a6b9dbe1cba3d2706f9d241`
and candidate implementation commit/tree recorded in section 17.

| ID | Accession/run | Structural result | Numeric result |
| --- | --- | --- | --- |
| S1-REAL-01 | GSE325374 / `20260809T013126_pid72686` | PR-01; 20/20; one complete unit; 70,523 feature rows; 19,669 gene rows | source exact; 206 max-mean groups exact |
| S1-REAL-02 | GSE164073 / `20260809T013501_pid73180` | PR-02; 18/18; one complete unit; 39,376 feature rows; 25,736 gene rows | integer source exact; 91 duplicate-gene sums exact |
| S1-REAL-03 | GSE186775 / `20260809T012617_pid60104` | PR-02 header 31/34 rejected with GSM5660832/0847/0853 missing; PR-03 34/34; 33,394 feature rows; 32,122 gene rows | author source and single-feature gene values exact |
| S1-REAL-04 | GSE188397 / `20260809T013633_pid74204` | T=19, A=7, X=12; two complete disjoint GPL28038 units; both PR-03 TPM | both source matrices exact; gene-abundance canonical decimals exact |

The historical v0.8.1 lineage for GSE325374/GSE164073/GSE186775 remains
`INHERITED_BY_VERIFIED_EQUIVALENCE`; it was not relabeled. The rows above are
new Stage 1 candidate direct evidence and do not rewrite release history.

## 12. GSE188397 unit evidence

| Unit | GSM roster | Source / route / scale | Feature/gene result |
| --- | --- | --- | --- |
| `GSE188397__EU__eb983a83ed5db4fe` | GSM5680684, GSM5680685 | 2-column author matrix; PR-03; TPM | 256,980 transcript rows; feature-level complete |
| `GSE188397__EU__d63b4f4d55f93f09` | GSM6205700..GSM6205704 | 5-column author matrix; PR-03; TPM | 19,942 gene-feature rows; 19,698 fixed-reference gene rows |

Full unit digests are
`eb983a83ed5db4fe35815e0b4853001a7257cf44179428c253b703c889eb93f8`
and
`d63b4f4d55f93f09f7d917e6b3542d2507c347716cbc6e78a3612faa0e6fa66c`.
The union equals A and the intersection is empty. The 12 GPL20795 RIP-Seq
eCLIP/SMInput samples remain in `gsm_manifest.tsv` with explicit exclusions.

## 13. Exact structural/numeric/byte comparisons

No numeric tolerance was used.

| Comparator | Source-scale exact comparison | Gene/collapse exact comparison |
| --- | --- | --- |
| GSE325374 | 70,523 x 20; parsed vector exact; max absolute difference 0 | 19,669 keys; 206 max-mean groups; vector exact; difference 0 |
| GSE164073 | 39,376 x 18 integers; parsed vector exact; difference 0 | 25,736 keys; 91 sums; vector exact; difference 0 |
| GSE186775 | 33,394 x 34 integers; parsed vector exact; difference 0 | 32,122 keys; vector exact; difference 0 |
| GSE188397 Unit A | 256,980 x 2; features and parsed numeric vector exact; difference 0 | feature-level only, accurately declared |
| GSE188397 Unit B | 19,942 x 5; original features and parsed numeric vector exact; difference 0 | 19,698 keys; 17 abundance-mean groups; canonical decimal serialization exact |

Selected derived matrix checksums are:

- GSE325374 feature
  `42953d1e770b98677a979de84f3353321176cb4b8ad11292a780760c935f496c`,
  gene `7a03b34eeadbe6809b1645139e981f6df353caca656bc8ba949e70ed3d3d3446`;
- GSE164073 feature
  `c90803b5651f698dfa452fee036e49122cf2226538baf1bdb09e56886c7e4c10`,
  gene `33b07ab3ad200ed5032e7fa89cfcbded6fcbca2e9e70fbde226012b5fcc7aeed`;
- GSE186775 feature
  `ddfb79335459835f519de31c85770cc009471e2a267eef796aaefbd76fbe1fd1`,
  gene `6321009b2686e9951c7d8e1f4b6b4b72009691cfb59aa504ab77618de5fd9cdb`;
- GSE188397 Unit A feature
  `ab2da67ed5abba061ccf4674c4439568475d9ed7d14b056ab1d206bee2614b82`;
- GSE188397 Unit B feature
  `e0901f77bb7b11b30b26cb5ce58cf662d786cd34de26faf6c58b89b0724eb1ec`,
  gene `ae6bad27ee5430d2c0b90de1f668325c9c080eef4441f20e58ba60416c01925c`.

## 14. Source-preservation checksums

| Source | Bytes | SHA-256 | State |
| --- | ---: | --- | --- |
| GSE325374 Series Matrix | 2,416,062 | `04914022450f5e4548534f3163b4816b6e59c845fae7d86c037106b855f6113f` | selected/preserved |
| GSE164073 NCBI counts | 787,241 | `1590daab1a3e3978910efb0d34a2f03c1aa301c3be26c26fea51ab600d3a6492` | selected/preserved |
| GSE186775 incomplete NCBI counts | 1,481,390 | `1526877527b07e9fd01685b441df6a0f733f8a9a605df154d4c1c0834232f812` | rejected/preserved |
| GSE186775 author counts | 2,290,284 | `9ab221e7508b2fb89b78f7cae75c051f8f247ad937804ee40e3b8196002285ea` | selected/preserved |
| GSE188397 Series SOFT | 3,060 | `fb0fecbf471985adb6bd3a11b025a7b9a83bed9bdc889d22762957fac51ed3fb` | roster/provenance |
| GSE188397 2-column TPM | 2,980,279 | `0b31e32435e92e8bb54fdf75ecdf41e3ca4a8b191542df16bc513bdfeca48cdb` | selected/preserved |
| GSE188397 5-column TPM | 398,478 | `3247be0b5a5fcd89424f0de9355b0c4abbcc179a691e2d318956df4a907c252f` | selected/preserved |
| GSE188397 eCLIP peaks | 259,780 | `a681063caaaad6e43e100fc5b3eaa3967450d01f1aacc895f1d38ed40221bc87` | rejected/preserved |

## 15. Claims audit and evidence boundary

- Internal NCBI source ID is `ncbi_geo_uniform_counts`; user wording is
  “NCBI GEO uniformly computed RNA-seq counts”.
- TPM is labeled `tpm` / `TPM`; raw counts remain distinct; known abundance
  scales are not described as generic processed values.
- Human/mouse fixed-reference gene-level behavior and GSE325374 max-mean are
  retained. GSE188397's transcript-ID unit is accurately feature-level; its
  gene-ID unit has gene-level output.
- Rat, zebrafish and other species are not promoted to v1.0 gene-level support.
- Methods text describes actual source/scale, GSM/unit delivery, actual
  annotation/collapse and absence of added normalization/batch correction in
  no more than three sentences.
- Stage 1 remains unreleased. Formal v0.8.1 stays
  `RELEASE_PUBLISHED_AND_VERIFIED`.

Retained states:

| Object | State |
| --- | --- |
| GSE15709, GSE111900, GSE25099, 9-study challenge | `EVIDENCE_GAP` |
| Ordinary native Linux | `NOT_RUN` |
| Spatial, native Windows | `OUT_OF_SCOPE` |
| PR-04 positive real comparator | `REMOVED / NOT_APPLICABLE` |
| Historical 103 frozen-RC and 3 builder cases | v0.8.1 historical authority only |
| macOS affected Stage 1 paths | require later RC revalidation |

## 16. Remaining risks

- Real GEO and external service contents can change; exact retained bytes and
  checksums bind these runs.
- General author layouts outside tested gates can correctly stop for review;
  this is not universal GEO support.
- The GSE188397 transcript feature unit is feature-level because the frozen
  gene crosswalk does not claim transcript-to-gene conversion.
- Native macOS affected-path acceptance and ordinary native Linux evidence are
  outside this WSL stage.

## 17. Git convergence

| Field | Value |
| --- | --- |
| Implementation branch | `stage/stage1-capability-closure` |
| Baseline commit/tree | `e91f361cb4e9b9ffd83db1a63fb8e3bddaaa71de` / `abc0d9adeb5822b4168900594d09c41ced4fa3cc` |
| Candidate implementation HEAD | `4e2f0f3f732f824c75f84ea53d2916789fcf3b35` |
| Candidate implementation tree | `27ded2cca80327ab729df54d32be5dc429a6a129` |
| Implementation commits | `9dec09d` production/schema/docs; `4e2f0f3` tests/scope |
| File-mode changes | none in the Stage 1 worktree |
| Push/PR/merge/tag/RC/Release/version allocation | none |

The implementation diff at `4e2f0f3` contains 15 paths, 3,917 insertions and
394 deletions. The only subsequent convergence change is this Stage Report.
Because a tracked report cannot contain the hash of the commit/tree that
contains itself, the exact final report-only branch-tip HEAD/tree and clean
`git status --short` are recorded in the final external handoff. The candidate
implementation identity above is the tree exercised by all acceptance runs;
the report-only commit does not change production, tests, schema or claims.

No branch was pushed; no PR, merge, tag, RC, archive, Release or version was
created.
