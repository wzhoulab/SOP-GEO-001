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
manifests. It never edits a GEO project, repository coverage, version files, or
a Release.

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
manifest, product identity, the release-source Formal artifact and platform
projection, observed platform facts, R and
Bioconductor facts, scan counts, check results, and the bundle inventory.
For the v1.6.0 release source the projection is \`ART-FORMAL-V160\` with
\`PLAT-FORMAL-V160-WSL\` or \`PLAT-FORMAL-V160-MAC\` and runtime role
\`USER_INSTALL_USE\`. That projection is a property of the maintained release
source; it does not publish or designate a Formal release, which still requires
the authorized annotated tag and published assets.
\`files.sha256\` covers every other member. The runtime extracts and re-reads the
archive before reporting its absolute path and SHA-256.
The manifest's \`bundle_files\` entries cover the remaining members; the
manifest itself is checked by \`files.sha256\` to avoid a self-referential digest.

Only real SUCCESS projects with complete canonical records, expression-unit
closure, and a project-local evidence binding enter \`coverage_candidates.tsv\`.
The accepted coverage records in \`validation/\` describe their own validated
runs; the reader does not transfer those identities to another project on
accession, version or summary-fact equality. A project without its own binding
keeps the precise missing-evidence review outcome. FAILED and STOPPED_FOR_REVIEW
projects appear only in \`review_summary.tsv\`; they never block other projects
and never become coverage facts. An empty \`Public_GEO\` directory is a valid
zero-candidate result.
Historical layouts or run identities that the installed reader cannot validate
remain review observations. Their available machine and unit records are copied
under \`records/<project directory>/\` for inspection without changing the
original projects or turning them into coverage candidates.

The archive is maintenance evidence. A maintainer transfers it to the
development worktree, validates its checksums and canonical records, and then
incorporates accepted facts through the existing \`validation/\` coverage
process. There is no public importer CLI, synchronization service, second
records system, or persistent review queue.
