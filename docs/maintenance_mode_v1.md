# Maintenance window

The \`--maintain\` mode is maintainer-only and runs from the real Home
through the installed launcher:

~~~bash
cd ~
SOP-GEO-001 --maintain
~~~

The installed runtime reads the one declared dependency manifest, upgrades only
the SOP-declared R packages and resolver-required dependencies using the
configured repositories, and then performs package-load, Doctor, and
runtime-functional compatibility checks. It does not upgrade R, change the
Bioconductor release line, scan the whole library, use sudo, run a GEO
analysis, modify scientific code, or perform Git/Release actions.

The fixed project root is \`~/Lab_Project/Public_GEO\`. The command reads
canonical run manifests, machine-record closure, GSE manifests, and unit
manifests. It never edits a GEO project, repository coverage, the Register,
version files, or a Release.

A successful collection writes exactly one transferable archive in:

~~~text
~/Lab_Project/SOP_GEO_001_Maintenance/
SOP-GEO-001_maintenance_<UTC_TIMESTAMP>_v<PRODUCT_VERSION>.tar.gz
~~~

The archive contains only:

~~~text
maintenance_manifest.json
coverage_candidates.tsv
package_maintenance.tsv
review_summary.tsv
records/
files.sha256
~~~

\`maintenance_manifest.json\` binds the installed runtime, software-tree
manifest, product identity, any established Formal artifact identity, observed
platform facts, R and
Bioconductor facts, scan counts, check results, and the bundle inventory.
For a v1.6.0 development bundle, Formal artifact and platform IDs are null;
the installed development runtime and its archive SHA-256 identify that evaluation.
\`files.sha256\` covers every other member. The runtime extracts and re-reads the
archive before reporting its absolute path and SHA-256.
The manifest's \`bundle_files\` entries cover the remaining members; the
manifest itself is checked by \`files.sha256\` to avoid a self-referential digest.

Only real SUCCESS projects with complete canonical records, expression-unit
closure, and a genuinely attributable existing evidence identity enter
\`coverage_candidates.tsv\`. The reader uses a project-local evidence binding
when the project carries one; otherwise it attributes an accepted coverage
record only when the project's original run version, observed platform and
recorded unit/source facts correspond to that record. Accession equality alone
never transfers another run's evidence. FAILED and STOPPED_FOR_REVIEW projects
appear only in \`review_summary.tsv\`; they never block other projects and never
become coverage facts. An empty \`Public_GEO\` directory is a valid
zero-candidate result.
Historical layouts or run identities that the installed reader cannot validate
remain review observations. Their available machine and unit records are copied
under \`records/<project directory>/\` for inspection without changing the
original projects or turning them into coverage candidates.

The archive is evidence for the development environment. A maintainer transfers
it to the development worktree, validates its checksums and canonical records,
and then uses the existing Register/coverage process to import accepted facts.
There is no public importer CLI, synchronization service, second records
system, or persistent review queue.
