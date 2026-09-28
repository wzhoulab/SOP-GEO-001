###############################################################################
# SOP-GEO-001: GEO Expression Acquisition and Harmonization Workflow
#
# Version: 1.6.0
# Status: Current source identity; release status is established by its formal release record
# Intended use: Internal laboratory research under the accepted SOP contract.
#
# =============================================================================
# 1. PURPOSE
# =============================================================================
#
# This SOP retrieves and organizes processed bulk gene-expression data from
# NCBI GEO. The routine user supplies one GSE accession. The workflow then:
#
#   1. discovers the available expression-data sources;
#   2. classifies the study as Microarray or bulk RNA-seq;
#   3. partitions all authoritative in-scope GSMs into compatible expression
#      units and selects one validated scientific source per unit;
#   4. verifies every expression sample as a canonical GEO GSM accession;
#   5. determines the expression-value scale for every unit;
#   6. standardizes feature annotation where formally supported;
#   7. creates gene-level matrices only for supported human/mouse units; and
#   8. records source bytes, evidence, environment, lineage and checksums.
#
# The workflow does not force every GSE into an output table. When source
# identity, sample identity or expression scale remains uncertain, stopping is
# the correct result. A final project is published only after all required
# checks pass.
#
# =============================================================================
# 2. USERS AND RESPONSIBILITIES
# =============================================================================
#
# ROUTINE LABORATORY USERS
#
#   - Supply exactly one GSE accession through the command line.
#   - Run the complete script without editing workflow logic.
#   - Use only a finalized project containing a SUCCESS record.
#   - Read README.md and the main reports before downstream analysis.
#   - Report failures, warnings or unexpected results to the SOP maintainer.
#
# Routine users must not change source priorities, confidence rules, sample
# mapping, annotation rules or maintainer settings to make a dataset pass.
#
# GOVERNANCE BOUNDARY
#
# Scientific policy and machine contracts are owned by the accepted authorities
# outside this script. Runtime code consumes those facts and stops when they are
# absent or contradictory; it must not be edited to make an uncertain study
# pass.
#
# =============================================================================
# 3. BASIC GEO CONCEPTS
# =============================================================================
#
# GEO
#   The Gene Expression Omnibus is an NCBI repository containing functional
#   genomics studies submitted by many independent research groups.
#
# GSE -- GEO SERIES
#   A GSE accession identifies a study. A study may contain multiple samples,
#   one or more platforms, processed data tables and supplementary files.
#
# GSM -- GEO SAMPLE
#   A GSM accession identifies one GEO sample record. Its metadata may describe
#   the biological material, treatment, disease state, time point or other
#   experimental information supplied by the original authors.
#
# GPL -- GEO PLATFORM
#   A GPL accession describes the assay platform, such as a Microarray design.
#   For Microarray studies, the platform table may provide probe annotation.
#
# EXPRESSION MATRIX
#   A numeric table in which rows represent measured features and columns
#   represent samples. A feature may be a Microarray probe, gene, transcript or
#   another identifier, depending on the source.
#
# SAMPLE METADATA
#   A table describing the GEO samples. Metadata are kept separate from the
#   expression matrix and are used to verify sample identity.
#
# FEATURE ANNOTATION
#   Information connecting expression-matrix rows to biological identifiers,
#   such as gene symbols, Ensembl gene IDs or Entrez Gene IDs.
#
# SERIES MATRIX
#   A processed GEO table that may contain expression values, sample metadata
#   and platform-derived feature information. Not every Series Matrix contains
#   a usable expression matrix.
#
# SUPPLEMENTARY FILE
#   An author-uploaded file associated with the GSE. Supplementary files may
#   include expression matrices, raw assay files, analysis results, figures or
#   unrelated supporting material. A filename alone does not establish that a
#   supplementary file is an expression matrix.
#
# =============================================================================
# 4. SUPPORTED SCOPE AND SOURCE PRIORITY
# =============================================================================
#
# Supported inputs are processed bulk-expression matrices available as:
#
#   - a GEO Series Matrix for Microarray only;
#   - NCBI uniformly computed RNA-seq raw counts; or
#   - a validated author-supplied tabular expression matrix.
#
# MICROARRAY
#   Each scientifically compatible unit uses its GEO Series Matrix. Multiple
#   platforms or independent experiments are delivered separately.
#
# BULK RNA-SEQ SOURCE PRIORITY
#   1. NCBI GEO uniformly computed RNA-seq counts;
#   2. one uniquely validated author source, including a strictly compatible
#      complementary matrix set when required.
#   RNA-seq Series Matrix expression is forbidden.
#
# Supported scales include processed log-like or linear Microarray values,
# RNA-seq raw counts, TPM, FPKM/RPKM, CPM, VST, rlog and other clearly
# identified processed abundance matrices. A scale label alone does not make a
# matrix acceptable; source, structure and sample identity must also pass.
#
# OUT OF SCOPE
#
# This SOP does not process FASTQ/SRA reads, BAM/CRAM alignments, CEL, IDAT,
# single-cell data or other assay-level raw formats. It also does not perform
# alignment, quantification, differential expression, group assignment,
# survival analysis or pathway interpretation. Those tasks require separate
# technology- or analysis-specific SOPs.
#
# =============================================================================
# 5. CORE SCIENTIFIC RULES
# =============================================================================
#
# SOURCE IDENTITY
#   A filename, package advisory or numeric appearance cannot establish source
#   identity by itself. Candidate sources must pass route-specific validation.
#
# SAMPLE IDENTITY
#   Every expression column must map to exactly one metadata row, and every
#   expected metadata row must appear exactly once. Positional, partial and
#   mixed-field matching are prohibited. Metadata titles are display labels,
#   not automatically inferred experimental groups.
#
# TECHNOLOGY AND SCALE
#   Technology and value scale are separate questions. RNA-seq may provide raw
#   counts or normalized abundance; Microarray values may be processed on a
#   log or linear scale. The workflow combines structured metadata, source
#   identity and numeric evidence. Low-confidence results are not published.
#
# ANNOTATION
#   Original feature IDs are preserved. Description fields are not assumed to
#   be gene symbols, and ambiguous or multi-gene annotation is not reduced to
#   the first identifier. Gene-level expression is an optional derived output.
#
# RUN INTEGRITY
#   Each run is assembled in an isolated staging directory. Existing results
#   are protected, failed runs are marked, and publication occurs only after
#   the required outputs and audit records are complete.
#
# =============================================================================
# 6. WHAT A SUCCESSFUL RUN MEANS
# =============================================================================
#
# SUCCESS confirms that every authoritative in-scope GSM belongs to exactly one
# complete expression unit, every unit has one approved source, technology and
# scale checks passed, required files and checksums were written, and the staged
# GSE delivery was published.
#
# SUCCESS does not confirm that the original study design is appropriate, that
# author metadata are biologically correct, that every feature is annotated,
# that a gene-level matrix exists or that one downstream method is suitable.
# Warnings and limitations must still be reviewed.
#
# A stopped run can be scientifically correct. It prevents uncertain data from
# appearing as a valid laboratory result.
#
# =============================================================================
# 7. ROUTINE USE AND OUTPUTS
# =============================================================================
#
#   1. Run the canonical entrypoint with one GSE accession.
#   2. Do not edit workflow logic or maintainer settings.
#   3. Open the finalized project directory for the requested GSE.
#   4. Confirm SUCCESS and read README.md.
#   5. Review source, data-type, sample-mapping and annotation reports before
#      using the expression matrix.
#
# Main project contents:
#
#   01_metadata/    sample metadata and expression-to-metadata mapping
#   02_annotation/  unit identity, source references and compact mapping evidence
#   03_expression/  source-scale expression and optional derived matrices
#   06_reports/     source, technology, scale and mapping decisions
#   07_logs/        chronological run log
#   08_manifest/    canonical run/QC/config/artifact records and environment
#
# feature_expression_matrix preserves the numeric scale of the selected
# processed source; it does not mean assay-level raw data were processed.
# log2_visualization_matrix is a convenience copy for inspection or
# plotting and must not replace raw counts in methods that require counts.
#
# =============================================================================
# 8. READING PATH AND MAINTENANCE BOUNDARY
# =============================================================================
#
# Routine users should read this header, the CLI usage and each completed
# project's README. Readers learning the scientific workflow should then follow
# Sections 4 through 11 in order. Maintainers should read the relevant module
# boundary before changing mechanics: comments may explain a validated fact or
# safety invariant, but source priority, schema, terminal semantics and
# publication rules belong to their canonical authorities.
#
###############################################################################

# ============================================================================
# COMMAND-LINE ENTRY -- current VERSION
# ============================================================================
# Supply exactly one GSE accession to Rscript. Help, version, doctor and invalid
# invocations stop before main(), package handling, network access or directory
# creation. Doctor reads only the latest retained failed run under the fixed
# ~/Lab_Project root. The frozen v0.4.15 baseline remains unchanged.

# ============================================================================
# LABORATORY SETTINGS -- SOP MAINTAINERS ONLY
# ============================================================================
PIPELINE_NAME <- "SOP-GEO-001"

# VERSION is the sole current-source version authority.  This small bootstrap
# reader runs before the verified runtime tree is loaded so the entrypoint can
# be discovered from its invocation path without naming a historical release.
current_source_version_from_paths <- function(paths) {
  paths <- unique(paths[nzchar(paths)])
  for (path in paths) {
    version_path <- file.path(path, "VERSION")
    if (!file.exists(version_path) || dir.exists(version_path)) next
    lines <- readLines(version_path, warn = FALSE, encoding = "UTF-8")
    if (length(lines) == 1L && grepl("^[0-9]+\\.[0-9]+\\.[0-9]+$", lines[[1L]])) {
      return(lines[[1L]])
    }
  }
  stop("Could not resolve one semantic current VERSION.")
}

current_source_version_paths <- function() {
  all_arguments <- commandArgs(trailingOnly = FALSE)
  file_arguments <- sub("^--file=", "", grep("^--file=", all_arguments, value = TRUE))
  frame_paths <- unlist(lapply(sys.frames(), function(frame) {
    value <- frame$ofile
    if (is.null(value)) character() else as.character(value)
  }), use.names = FALSE)
  c(
    Sys.getenv("SOP_GEO_RUNTIME_ROOT", unset = ""),
    dirname(file_arguments), dirname(frame_paths), getwd()
  )
}

PIPELINE_VERSION <- current_source_version_from_paths(current_source_version_paths())
CURRENT_ENTRYPOINT_FILENAME <- paste0("SOP_GEO_001_v", PIPELINE_VERSION, ".R")
LAB_PROJECT_ROOT <- file.path(path.expand("~"), "Lab_Project")
DATA_CATEGORY <- "Public_GEO"
KEEP_SOURCE_FILES <- TRUE
CREATE_LOG2_VISUALIZATION_COPY <- TRUE
LOG2_PSEUDOCOUNT <- 1
MICROARRAY_GENE_COLLAPSE <- "max_mean"  # max_mean | mean | none
# The v1.6.0 annotation reference is the frozen GENCODE gene-table set
# (human v36 / mouse M25). The logical identity below is shared across species;
# the species-specific resource identity, upstream release, exact filenames and
# pinned checksums are declared in annotation_reference_spec(). The selected
# tables are product-owned local resources read from the installed runtime
# (or, if explicitly set, SOP_GEO_ANNOTATION_REFERENCE_ROOT). Production never
# downloads or substitutes a different reference release.
ANNOTATION_REFERENCE_ID <- "gencode-gene-table-v1"
MAX_SUPPLEMENTARY_CANDIDATES <- 10L

# Existing finalized results are protected by default. When a maintainer sets
# this to TRUE, the previous finalized directory is archived rather than
# deleted, and replacement occurs only after the new run is complete.
REPLACE_EXISTING_PROJECT <- FALSE
PRESERVE_FAILED_RUNS <- TRUE

# Package maintenance mode. Keep FALSE for normal analysis.
# Set TRUE only during planned SOP maintenance to update the packages used by
# this pipeline. Restore it to FALSE after testing.
UPDATE_PIPELINE_PACKAGES <- FALSE
MAINTENANCE_TEST_GSE <- "GSE31056"

# Stable machine-readable definitions are loaded from the verified
# R/machine_contract.R owner before any production dispatch.

# ============================================================================
# COMMAND-LINE PARSING -- NON-SCIENTIFIC ENTRY LAYER
# ============================================================================
CLI_USAGE <- c(
  "SOP-GEO-001",
  "",
  "Purpose:",
  paste0(
    "  Retrieve and organize processed bulk gene-expression data from one ",
    "NCBI GEO Series."
  ),
  paste0(
    "  Raw FASTQ/SRA download and downstream statistical analysis are ",
    "not included."
  ),
  "",
  "Usage:",
  "  SOP-GEO-001 GSEXXXXX",
  "  SOP-GEO-001 --help",
  "  SOP-GEO-001 --version",
  "  SOP-GEO-001 --doctor",
  "  SOP-GEO-001 --maintain",
  "  SOP-GEO-001 --upgrade [--from <archive.tar.gz>]",
  "  SOP-GEO-001 --uninstall",
  "",
  "Entry points:",
  "  Installed command (this executable): analysis runs and the information,",
  "    maintenance and lifecycle commands listed above.",
  "  Release bundle root: the extracted bundle's ./SOP-GEO-001 accepts",
  "    --install and the one-time --upgrade of a supported earlier installation.",
  "",
  "Run one dataset:",
  "  Replace GSEXXXXX with one GEO Series accession.",
  "  Start from Home (~). Submit exactly one GSE accession per run.",
  paste0(
    "  The run first summarizes the requested action, input and intended ",
    "output location, then asks:"
  ),
  "    Proceed [P] / Quit [Q]",
  paste0(
    "  P or Proceed starts the run; Q or Quit cancels it without a ",
    "scientific outcome."
  ),
  "",
  "Working location:",
  "  Analysis runs and --help, --version and --doctor must run from the",
  "  user's Home root (~). In another directory SOP-GEO-001 refuses and",
  "  asks you to run 'cd ~' first; it never changes directory by itself.",
  "  --maintain, --upgrade and --uninstall also run from Home.",
  "",
  "Progress:",
  "  During a run, [STAGE] lines name the current step, and progress lines",
  "  report actual completed counts where an operation has a known total.",
  "",
  "Run outcomes:",
  "  SUCCESS",
  "    A complete final project was published.",
  "    Open the path printed after \"Final project:\".",
  "",
  "    Default location:",
  "      ~/Lab_Project/Public_GEO/<GSE_ACCESSION>/",
  "",
  "    In the final project:",
  "      1. Confirm that the project root contains SUCCESS.",
  "      2. Open README.md and read the Run summary and Start here.",
  "      3. Read the Methods draft and the Checks and limitations.",
  "      4. Follow the Next steps.",
  "",
  "  STOPPED_FOR_REVIEW",
  "    The run stopped safely because scientific review is required.",
  "    No final project was published.",
  "    Next step: cd ~ && SOP-GEO-001 --doctor",
  "",
  "  FAILED",
  paste0(
    "    The run failed because of an environment, external-access, ",
    "engineering or other execution problem."
  ),
  "    No final project was published.",
  "    If a retained run was reported, run 'cd ~ && SOP-GEO-001 --doctor'.",
  "    Otherwise retain the terminal error and contact the maintainer.",
  "",
  "Options:",
  "  --help         Show this help and exit; run from Home (~).",
  "  --version      Show the product version and exit; run from Home (~).",
  "  --doctor       Explain the latest retained failed run and the supported",
  "                 next action; read-only; run from Home (~).",
  "  --maintain     Maintainer-only Home maintenance window; emits one evidence archive.",
  "                 Run it from Home through the installed SOP-GEO-001 launcher.",
  "  --upgrade      Upgrade from one verified archive and its .sha256 sidecar; run from Home.",
  "                 Without --from, exactly one matching SOP-GEO-001-v*.tar.gz in Home is used.",
  "  --uninstall    Remove the owned product files after one confirmation.",
  "                 Scientific data, other SOPs and shared runtimes are preserved."
)

# Explicit first-party runtime inventory. The manifest is verified before any
# production request can reach dependency, GEO, network or analysis effects.
SOFTWARE_TREE_MANIFEST_FILENAME <- "software_tree_manifest.tsv"
DEPENDENCY_MANIFEST_FILENAME <- "config/dependency_manifest.tsv"
DEPENDENCY_WORKER_MODE <- identical(
  Sys.getenv("SOP_GEO_DEPENDENCY_WORKER", unset = ""), "1"
)
configure_declared_r_library <- function() {
  isolated <- Sys.getenv("SOP_GEO_ISOLATED_R_LIBRARY", unset = "")
  distribution <- Sys.getenv(
    "SOP_GEO_ISOLATED_DISTRIBUTION_LIBRARY", unset = ""
  )
  if (!nzchar(isolated)) return(invisible(FALSE))
  if (!dir.exists(isolated) || (nzchar(distribution) && !dir.exists(distribution))) {
    stop("Declared-dependencies-only R library is missing or unsafe.")
  }
  paths <- c(isolated, if (nzchar(distribution)) distribution else character())
  .libPaths(unique(normalizePath(paths, winslash = "/", mustWork = TRUE)))
  invisible(TRUE)
}
configure_declared_r_library()
SOFTWARE_TREE_IDENTITY_PREFIX <- "SOP_GEO_SOFTWARE_TREE_SHA256_V1:"
SOFTWARE_TREE_ROLE_VALUES <- c(
  "R_ENTRYPOINT", "R_MODULE", "R_RUNTIME_RESOURCE"
)

software_sha256_file <- function(path) {
  if (!is.character(path) || length(path) != 1L || is.na(path) ||
      !file.exists(path) || dir.exists(path)) {
    stop("Software identity requires one existing regular file.")
  }
  commands <- list(
    list(command = Sys.which("sha256sum"), args = c("--", path)),
    list(command = Sys.which("shasum"), args = c("-a", "256", "--", path))
  )
  for (specification in commands) {
    if (!nzchar(specification$command)) next
    output <- tryCatch(
      system2(
        specification$command, specification$args,
        stdout = TRUE, stderr = TRUE
      ),
      error = identity
    )
    if (inherits(output, "error")) next
    status <- attr(output, "status")
    if (!is.null(status) && !identical(as.integer(status), 0L)) next
    match <- regexpr("[0-9A-Fa-f]{64}", paste(output, collapse = " "))
    if (match[[1L]] > 0L) {
      return(tolower(regmatches(paste(output, collapse = " "), match)))
    }
  }
  stop("No usable SHA-256 command is available for software identity.")
}

validate_software_tree_manifest <- function(manifest,
                                            entrypoint = CURRENT_ENTRYPOINT_FILENAME) {
  expected_columns <- c("relative_posix_path", "role", "sha256")
  if (!is.data.frame(manifest) ||
      !identical(colnames(manifest), expected_columns) || !nrow(manifest)) {
    stop("Software-tree manifest schema is invalid.")
  }
  paths <- as.character(manifest$relative_posix_path)
  roles <- as.character(manifest$role)
  hashes <- as.character(manifest$sha256)
  safe_paths <- !is.na(paths) & nzchar(paths) &
    !grepl("[\\\\\t\r\n]", paths) & !grepl("^/", paths) &
    !grepl("(^|/)\\.{1,2}(/|$)", paths) & !grepl("//", paths)
  if (!all(safe_paths) || anyDuplicated(paths)) {
    stop("Software-tree manifest paths are unsafe or duplicated.")
  }
  if (anyNA(roles) || any(!roles %in% SOFTWARE_TREE_ROLE_VALUES)) {
    stop("Software-tree manifest role is invalid.")
  }
  if (anyNA(hashes) || any(!grepl("^[0-9a-f]{64}$", hashes))) {
    stop("Software-tree manifest SHA-256 is invalid.")
  }
  ordering <- order(paths, roles, method = "radix")
  if (!identical(ordering, seq_len(nrow(manifest)))) {
    stop("Software-tree manifest rows are not in canonical bytewise order.")
  }
  if (sum(roles == "R_ENTRYPOINT") != 1L ||
      !identical(
        paths[roles == "R_ENTRYPOINT"], entrypoint
      )) {
    stop("Software-tree manifest entrypoint identity is invalid.")
  }
  invisible(manifest)
}

read_software_tree_manifest <- function(path,
                                        entrypoint = CURRENT_ENTRYPOINT_FILENAME) {
  if (!file.exists(path) || dir.exists(path)) {
    stop("Software-tree manifest is missing: ", path)
  }
  raw <- readBin(path, what = "raw", n = file.info(path)$size)
  if (!length(raw) || any(raw == as.raw(13)) ||
      raw[[length(raw)]] != as.raw(10)) {
    stop("Software-tree manifest must be UTF-8 LF text with a final newline.")
  }
  manifest <- utils::read.delim(
    path, sep = "\t", header = TRUE, quote = "", comment.char = "",
    stringsAsFactors = FALSE, check.names = FALSE,
    colClasses = "character", fileEncoding = "UTF-8"
  )
  validate_software_tree_manifest(manifest, entrypoint)
  manifest
}

verify_software_tree <- function(runtime_root, manifest, loaded_paths = NULL) {
  runtime_root <- normalizePath(
    runtime_root, winslash = "/", mustWork = TRUE
  )
  validate_software_tree_manifest(manifest, basename(file.path(runtime_root,
                                                               manifest$relative_posix_path[manifest$role == "R_ENTRYPOINT"])))
  if (is.null(loaded_paths)) loaded_paths <- manifest$relative_posix_path
  loaded_paths <- as.character(loaded_paths)
  if (anyNA(loaded_paths) || anyDuplicated(loaded_paths) ||
      !setequal(loaded_paths, manifest$relative_posix_path)) {
    stop("Loaded runtime artifacts do not exactly match the explicit manifest.")
  }
  observed <- vapply(manifest$relative_posix_path, function(relative_path) {
    path <- file.path(runtime_root, relative_path)
    if (!file.exists(path) || dir.exists(path)) {
      stop("Manifest-listed runtime artifact is missing: ", relative_path)
    }
    software_sha256_file(path)
  }, character(1))
  if (!identical(unname(observed), unname(manifest$sha256))) {
    mismatched <- manifest$relative_posix_path[observed != manifest$sha256]
    stop(
      "Software-tree runtime artifact hash mismatch: ",
      paste(mismatched, collapse = ", ")
    )
  }
  invisible(TRUE)
}

DEPENDENCY_CLASS_VALUES <- c(
  "R_BASE", "R_RECOMMENDED", "R_REQUIRED_RUNTIME", "R_BOOTSTRAP",
  "R_OPTIONAL_ROUTE", "SYSTEM_RUNTIME", "SYSTEM_BUILD", "TEST_ONLY",
  "DOCUMENTATION_MAINTENANCE_ONLY"
)

validate_dependency_manifest <- function(manifest) {
  expected_columns <- c(
    "dependency_id", "name", "ecosystem", "dependency_class",
    "consumer_ids", "consumer_condition", "version_policy",
    "missing_behavior", "installer_responsibility",
    "doctor_responsibility", "platform_scope", "justification"
  )
  if (!is.data.frame(manifest) ||
      !identical(colnames(manifest), expected_columns) || !nrow(manifest)) {
    stop("Dependency manifest schema is invalid.")
  }
  values <- lapply(manifest, as.character)
  if (any(vapply(values, function(column) anyNA(column) ||
                  any(!nzchar(column)) || any(grepl("[\t\r\n]", column)),
                logical(1)))) {
    stop("Dependency manifest contains empty or unsafe fields.")
  }
  ids <- values$dependency_id
  if (anyDuplicated(ids) ||
      any(!grepl("^[A-Za-z0-9._-]+$", ids))) {
    stop("Dependency manifest identifiers are invalid or duplicated.")
  }
  classes <- values$dependency_class
  if (any(!classes %in% DEPENDENCY_CLASS_VALUES)) {
    stop("Dependency manifest contains an unsupported dependency class.")
  }
  ecosystems <- values$ecosystem
  if (any(!ecosystems %in% c("R/base", "R/CRAN", "R/Bioconductor", "system"))) {
    stop("Dependency manifest contains an unsupported ecosystem.")
  }
  if (any(!values$platform_scope %in% c(
      "all", "WSL/Linux and macOS", "WSL/Linux and macOS Bash",
      "WSL/Linux", "macOS"
  ))) {
    stop("Dependency manifest platform scope is invalid.")
  }
  if (any(!values$consumer_condition %in% c(
      "unconditional", "conditional_route", "conditional_install", "build_only",
      "test_only", "documentation_only"))) {
    stop("Dependency manifest consumer condition is invalid.")
  }
  ordering <- order(ids, method = "radix")
  if (!identical(ordering, seq_len(nrow(manifest)))) {
    stop("Dependency manifest rows are not in canonical bytewise order.")
  }
  r_rows <- grepl("^R/", ecosystems)
  if (any(classes[r_rows] %in% c("SYSTEM_RUNTIME", "SYSTEM_BUILD")) ||
      any(!r_rows & !classes %in% c(
        "SYSTEM_RUNTIME", "SYSTEM_BUILD",
        "TEST_ONLY", "DOCUMENTATION_MAINTENANCE_ONLY"
      ))) {
    stop("Dependency manifest ecosystem and class do not agree.")
  }
  invisible(manifest)
}

read_dependency_manifest <- function(path) {
  if (!file.exists(path) || dir.exists(path)) {
    stop("Dependency manifest is missing: ", path)
  }
  raw <- readBin(path, what = "raw", n = file.info(path)$size)
  if (!length(raw) || any(raw == as.raw(13)) ||
      raw[[length(raw)]] != as.raw(10)) {
    stop("Dependency manifest must be UTF-8 LF text with a final newline.")
  }
  manifest <- utils::read.delim(
    path, sep = "\t", header = TRUE, quote = "", comment.char = "",
    stringsAsFactors = FALSE, check.names = FALSE,
    colClasses = "character", fileEncoding = "UTF-8"
  )
  validate_dependency_manifest(manifest)
  manifest
}

resolve_software_runtime_root <- function() {
  environment_root <- Sys.getenv("SOP_GEO_RUNTIME_ROOT", unset = "")
  frame_paths <- unlist(lapply(sys.frames(), function(frame) {
    value <- frame$ofile
    if (is.null(value)) character() else as.character(value)
  }), use.names = FALSE)
  all_arguments <- commandArgs(trailingOnly = FALSE)
  script_args <- sub("^--file=", "", grep("^--file=", all_arguments, value = TRUE))
  invoking_files <- all_arguments[file.exists(all_arguments) &
    grepl("\\.R$", all_arguments)]
  candidates <- c(
    if (nzchar(environment_root)) environment_root else character(),
    dirname(frame_paths),
    dirname(script_args),
    dirname(invoking_files),
    dirname(invoking_files),
    dirname(dirname(invoking_files)),
    getwd()
  )
  candidates <- unique(candidates[nzchar(candidates)])
  for (candidate in candidates) {
    version_path <- file.path(candidate, "VERSION")
    if (!file.exists(version_path) || dir.exists(version_path)) next
    version_lines <- readLines(version_path, warn = FALSE, encoding = "UTF-8")
    if (length(version_lines) != 1L ||
        !grepl("^[0-9]+\\.[0-9]+\\.[0-9]+$", version_lines[[1L]])) next
    entry <- file.path(candidate, paste0("SOP_GEO_001_v", version_lines[[1L]], ".R"))
    manifest <- file.path(candidate, SOFTWARE_TREE_MANIFEST_FILENAME)
    if (file.exists(entry) && file.exists(manifest)) {
      return(normalizePath(candidate, winslash = "/", mustWork = TRUE))
    }
  }
  stop("Could not resolve the verified SOP-GEO-001 runtime root.")
}

initialize_software_runtime <- function() {
  runtime_root <- resolve_software_runtime_root()
  manifest_path <- file.path(runtime_root, SOFTWARE_TREE_MANIFEST_FILENAME)
  version_lines <- readLines(file.path(runtime_root, "VERSION"), warn = FALSE,
                             encoding = "UTF-8")
  if (length(version_lines) != 1L || !identical(version_lines[[1L]], PIPELINE_VERSION)) {
    stop("Current VERSION does not match the invoking runtime root.")
  }
  entrypoint <- paste0("SOP_GEO_001_v", version_lines[[1L]], ".R")
  manifest <- read_software_tree_manifest(manifest_path, entrypoint)
  verify_software_tree(
    runtime_root, manifest, loaded_paths = manifest$relative_posix_path
  )
  identity <- paste0(
    SOFTWARE_TREE_IDENTITY_PREFIX, software_sha256_file(manifest_path)
  )
  list(
    runtime_root = runtime_root,
    entry_path = file.path(runtime_root, entrypoint),
    manifest_path = manifest_path,
    manifest = manifest,
    identity = identity
  )
}

SOFTWARE_RUNTIME <- initialize_software_runtime()
SOFTWARE_RUNTIME_ROOT <- SOFTWARE_RUNTIME$runtime_root
# Default annotation-reference resolution is relative to the installed product.
# The explicit override selects another local directory holding the same frozen
# resource set; it never selects an alternate release.
ANNOTATION_REFERENCE_DIRNAME <- "references"
ANNOTATION_REFERENCE_ROOT <- Sys.getenv(
  "SOP_GEO_ANNOTATION_REFERENCE_ROOT",
  unset = file.path(SOFTWARE_RUNTIME_ROOT, ANNOTATION_REFERENCE_DIRNAME)
)
SOFTWARE_ENTRY_PATH <- SOFTWARE_RUNTIME$entry_path
SOFTWARE_TREE_MANIFEST <- SOFTWARE_RUNTIME$manifest
SOFTWARE_TREE_IDENTITY <- SOFTWARE_RUNTIME$identity
DEPENDENCY_MANIFEST_PATH <- file.path(
  SOFTWARE_RUNTIME_ROOT, DEPENDENCY_MANIFEST_FILENAME
)
DEPENDENCY_MANIFEST <- read_dependency_manifest(DEPENDENCY_MANIFEST_PATH)
`%||%` <- function(x, y) if (is.null(x) || !length(x) || all(is.na(x))) y else x
for (module_relative_path in c(
    "R/machine_contract.R", "R/terminal_contract.R", "R/machine_records.R",
    "R/machine_records_io.R", "R/canonical_gsm_identity.R",
    "R/scientific_population_units.R", "R/scientific_gsm_mapping.R",
    "R/cli_contract.R", "R/maintenance_mode.R")) {
  sys.source(
    file.path(SOFTWARE_RUNTIME_ROOT, module_relative_path),
    envir = environment()
  )
}
rm(module_relative_path)
# The manifest-verified load list above also retains explicit load/capture
# evidence for the shared identity, mapping, and population owners. This is
# descriptive evidence only; software_tree_manifest.tsv remains the sole
# runtime-membership authority.
# R/canonical_gsm_identity.R R/scientific_gsm_mapping.R R/scientific_population_units.R

# The accepted machine-contract module remains byte-identical to the Stage 3
# checkpoint. Current development filename identity is mechanically derived
# from the manifest-verified entrypoint after that module is loaded.
CURRENT_SCRIPT_FILENAME <- basename(SOFTWARE_ENTRY_PATH)

matrix_integrity_module_environment <- new.env(parent = environment())
sys.source(
  file.path(
    SOFTWARE_RUNTIME_ROOT, "R/scientific_matrix_integrity.R"
  ),
  envir = matrix_integrity_module_environment
)
derive_matrix_integrity_fact <- get(
  "derive_matrix_integrity_fact",
  envir = matrix_integrity_module_environment,
  inherits = FALSE
)
validate_matrix_integrity_fact <- get(
  "validate_matrix_integrity_fact",
  envir = matrix_integrity_module_environment,
  inherits = FALSE
)
rm(matrix_integrity_module_environment)

scale_authority_module_environment <- new.env(parent = environment())
sys.source(
  file.path(
    SOFTWARE_RUNTIME_ROOT, "R/scientific_scale_authority.R"
  ),
  envir = scale_authority_module_environment
)
derive_expression_scale_fact <- get(
  "derive_expression_scale_fact",
  envir = scale_authority_module_environment,
  inherits = FALSE
)
validate_expression_scale_fact <- get(
  "validate_expression_scale_fact",
  envir = scale_authority_module_environment,
  inherits = FALSE
)
rm(scale_authority_module_environment)

candidate_assessment_module_environment <- new.env(parent = environment())
sys.source(
  file.path(
    SOFTWARE_RUNTIME_ROOT, "R/scientific_candidate_assessment.R"
  ),
  envir = candidate_assessment_module_environment
)
derive_candidate_local_assessment <- get(
  "derive_candidate_local_assessment",
  envir = candidate_assessment_module_environment,
  inherits = FALSE
)
validate_candidate_local_assessment <- get(
  "validate_candidate_local_assessment",
  envir = candidate_assessment_module_environment,
  inherits = FALSE
)
rm(candidate_assessment_module_environment)

aggregate_consistency_module_environment <- new.env(parent = environment())
sys.source(
  file.path(
    SOFTWARE_RUNTIME_ROOT, "R/scientific_aggregate_consistency.R"
  ),
  envir = aggregate_consistency_module_environment
)
derive_aggregate_consistency_fact <- get(
  "derive_aggregate_consistency_fact",
  envir = aggregate_consistency_module_environment,
  inherits = FALSE
)
validate_aggregate_consistency_fact <- get(
  "validate_aggregate_consistency_fact",
  envir = aggregate_consistency_module_environment,
  inherits = FALSE
)
rm(aggregate_consistency_module_environment)

route_source_resolution_module_environment <- new.env(parent = environment())
sys.source(
  file.path(
    SOFTWARE_RUNTIME_ROOT, "R/scientific_route_source_resolution.R"
  ),
  envir = route_source_resolution_module_environment
)
for (route_source_api_name in c(
    "derive_route_source_evaluation_directive",
    "validate_route_source_evaluation_directive",
    "derive_route_source_resolution_fact",
    "validate_route_source_resolution_fact")) {
  assign(
    route_source_api_name,
    get(
      route_source_api_name,
      envir = route_source_resolution_module_environment,
      inherits = FALSE
    ),
    envir = environment()
  )
}
rm(route_source_api_name, route_source_resolution_module_environment)

lifecycle_terminal_module_environment <- new.env(parent = environment())
sys.source(
  file.path(
    SOFTWARE_RUNTIME_ROOT, "R/lifecycle_terminal_decision.R"
  ),
  envir = lifecycle_terminal_module_environment
)
for (lifecycle_terminal_api_name in c(
    "derive_lifecycle_terminal_directive",
    "validate_lifecycle_terminal_directive",
    "derive_lifecycle_terminal_fact",
    "validate_lifecycle_terminal_fact")) {
  assign(
    lifecycle_terminal_api_name,
    get(
      lifecycle_terminal_api_name,
      envir = lifecycle_terminal_module_environment,
      inherits = FALSE
    ),
    envir = environment()
  )
}
rm(lifecycle_terminal_api_name, lifecycle_terminal_module_environment)

doctor_find_latest_failed_run <- function(
    failed_root = file.path(
      LAB_PROJECT_ROOT, DATA_CATEGORY, "_runs", "failed"
    )) {
  if (!dir.exists(failed_root)) {
    return(list(
      target = NULL,
      message = paste0(
        "No retained failed-run root exists under ",
        "~/Lab_Project/Public_GEO/_runs/failed."
      )
    ))
  }

  directories <- list.dirs(
    failed_root, full.names = TRUE, recursive = FALSE
  )
  directory_names <- basename(directories)
  pattern <- "^(GSE[0-9]+)_([0-9]{8}T[0-9]{6})_pid([0-9]+)$"
  matches <- regexec(pattern, directory_names, perl = TRUE)
  fields <- regmatches(directory_names, matches)
  valid <- lengths(fields) == 4L

  if (!any(valid)) {
    return(list(
      target = NULL,
      message = "No valid retained failed-run directory was found."
    ))
  }

  directories <- directories[valid]
  directory_names <- directory_names[valid]
  fields <- fields[valid]
  accessions <- vapply(fields, `[[`, character(1), 2L)
  timestamps <- vapply(fields, `[[`, character(1), 3L)
  process_ids <- as.numeric(vapply(fields, `[[`, character(1), 4L))
  selected <- order(
    timestamps, process_ids, decreasing = TRUE, method = "radix"
  )[[1L]]

  list(
    target = list(
      path = directories[[selected]],
      directory = directory_names[[selected]],
      accession = accessions[[selected]],
      run_id = paste0(
        timestamps[[selected]], "_pid", process_ids[[selected]]
      )
    ),
    message = NULL
  )
}

doctor_run <- function(
    failed_root = file.path(
      LAB_PROJECT_ROOT, DATA_CATEGORY, "_runs", "failed"
    )) {
  selected <- doctor_find_latest_failed_run(failed_root)
  if (is.null(selected$target)) {
    writeLines(c(
      "SOP-GEO-001 Doctor",
      "",
      "No retained failed run was found.",
      paste0("Reason: ", selected$message)
    ))
    return(invisible(1L))
  }

  target <- selected$target
  gse_id <- target$accession
  failed_relative <- file.path(
    "Lab_Project", DATA_CATEGORY, "_runs", "failed", target$directory
  )
  readme_path <- file.path(target$path, "README.md")
  failed_path <- file.path(target$path, "FAILED")
  manifest_relative <- file.path(
    "08_manifest", paste0(gse_id, "_run_manifest.tsv")
  )
  manifest_path <- file.path(target$path, manifest_relative)
  log_relative <- file.path("07_logs", paste0(gse_id, "_run.log"))
  inventory_relative <- file.path(
    "08_manifest", paste0(gse_id, "_artifact_inventory.tsv")
  )

  display_value <- function(value) {
    if (is.null(value) || !length(value) || is.na(value[[1L]]) ||
        !nzchar(trimws(as.character(value[[1L]])))) {
      return("Not recorded")
    }
    value <- trimws(as.character(value[[1L]]))
    if (identical(toupper(value), "NOT_EVALUATED")) {
      return("Not reached before failure")
    }
    if (identical(toupper(value), "NOT_APPLICABLE")) {
      return("Not applicable")
    }
    value
  }

  readme_lines <- if (file.exists(readme_path)) {
    c(
      "README.md is retained at the project root.",
      paste0(
        "Canonical status, reason and action below come from the run manifest, ",
        "not README prose."
      )
    )
  } else {
    "README.md was not retained for this failed run."
  }

  actual_error <- "Not recorded"
  if (file.exists(failed_path)) {
    failed_lines <- tryCatch(
      readLines(failed_path, warn = FALSE),
      error = function(error) character()
    )
    error_lines <- grep(
      "^error_message:[[:space:]]*", failed_lines,
      ignore.case = TRUE, value = TRUE
    )
    if (length(error_lines)) {
      actual_error <- sanitize_stage4_text(display_value(sub(
        "^error_message:[[:space:]]*", "",
        error_lines[[length(error_lines)]], ignore.case = TRUE
      )))
    }
  }

  manifest <- NULL
  manifest_valid <- FALSE
  if (file.exists(manifest_path)) {
    manifest <- tryCatch(
      read_canonical_tsv(manifest_path),
      error = function(error) NULL
    )
    manifest_valid <- !is.null(manifest) &&
      nrow(manifest) == 1L &&
      all(c("accession", "run_id") %in% colnames(manifest)) &&
      identical(as.character(manifest$accession[[1L]]), gse_id) &&
      identical(as.character(manifest$run_id[[1L]]), target$run_id)
  }

  manifest_value <- function(field) {
    if (!manifest_valid || !field %in% colnames(manifest)) {
      return("Not recorded")
    }
    display_value(manifest[[field]])
  }

  support_files <- character()
  add_support_file <- function(relative_path) {
    if (file.exists(file.path(target$path, relative_path))) {
      support_files <<- c(support_files, relative_path)
    }
  }
  add_support_file(manifest_relative)
  add_support_file(log_relative)
  add_support_file(inventory_relative)
  support_files <- unique(support_files)

  output <- c(
    "SOP-GEO-001 Doctor",
    paste0("Dataset: ", gse_id),
    paste0("Run: ", target$run_id),
    "Retained failure:",
    failed_relative,
    "",
    "FAILURE REPORT",
    "",
    readme_lines,
    "",
    "TECHNICAL HANDOFF",
    ""
  )

  if (manifest_valid) {
    output <- c(
      output,
      paste0("Run status: ", manifest_value("run_status")),
      paste0(
        "Overall QC status: ", manifest_value("overall_qc_status")
      ),
      paste0("Failure stage: ", manifest_value("failure_stage")),
      paste0("Failure code: ", manifest_value("failure_reason_code")),
      paste0(
        "Action required code: ",
        manifest_value("action_required_code")
      ),
      paste0("Actual error: ", actual_error),
      "",
      "State recorded before the stop:",
      paste0("- Technology: ", manifest_value("technology")),
      paste0(
        "- Selected source: ",
        manifest_value("selected_source_type")
      ),
      paste0(
        "- Expression scale: ", manifest_value("expression_scale")
      ),
      paste0("- Sample count: ", manifest_value("sample_count")),
      paste0(
        "- Sample mapping: ",
        manifest_value("sample_mapping_status")
      ),
      paste0(
        "- Annotation reference: ",
        manifest_value("annotation_reference_status")
      ),
      paste0(
        "- Gene-level output: ",
        manifest_value("gene_level_status")
      ),
      "",
      "Recorded executable:",
      paste0(
        "- Pipeline version: ", manifest_value("pipeline_version")
      ),
      paste0("- Script: ", manifest_value("script_filename")),
      paste0("- SHA-256: ", manifest_value("script_sha256"))
    )
  } else {
    output <- c(
      output,
      paste0(
        "Canonical run manifest is missing, unreadable or inconsistent."
      ),
      paste0("Actual error: ", actual_error)
    )
  }

  output <- c(
    output,
    "",
    "FILES FOR SUPPORT",
    "",
    "Paste this complete doctor output for the first review.",
    "",
    paste0(
      "Share these retained files only when the maintainer or AI requests"
    ),
    "deeper evidence:",
    if (length(support_files)) {
      paste0("- ", support_files)
    } else {
      "- No listed support file was retained."
    }
  )

  writeLines(output)
  invisible(if (manifest_valid) 0L else 1L)
}

# ============================================================================
# BOUNDED GEO/NCBI NETWORK ACQUISITION
# ============================================================================
# A required idempotent request receives at most one retry after a transient
# external failure. Parsing, source selection, sample mapping, scientific
# validation, annotation, collapse and publication are never retried.

approved_ncbi_geo_url <- function(url) {
  if (!is.character(url) || length(url) != 1L || is.na(url)) return(FALSE)
  match <- regexec(
    "^https://([^/?#]+)(/[^?#]*)?(?:[?#].*)?$",
    trimws(url), ignore.case = TRUE, perl = TRUE
  )
  fields <- regmatches(trimws(url), match)[[1L]]
  if (length(fields) < 2L) return(FALSE)
  hostname <- tolower(fields[[2L]])
  path <- if (length(fields) >= 3L && nzchar(fields[[3L]])) {
    fields[[3L]]
  } else {
    "/"
  }
  hostname %in% c(
    "ftp.ncbi.nlm.nih.gov", "www.ncbi.nlm.nih.gov", "ncbi.nlm.nih.gov"
  ) && startsWith(path, "/geo/")
}

network_condition_http_status <- function(error) {
  candidates <- suppressWarnings(as.integer(c(
    tryCatch(error$status, error = function(e) NA_integer_),
    tryCatch(error$status_code, error = function(e) NA_integer_),
    tryCatch(error$resp$status_code, error = function(e) NA_integer_)
  )))
  candidates <- candidates[
    !is.na(candidates) & candidates >= 100L & candidates <= 599L
  ]
  if (length(candidates)) candidates[[1L]] else NA_integer_
}

network_condition_url <- function(error, fallback_url) {
  candidates <- as.character(c(
    tryCatch(error$request$url, error = function(e) NULL),
    tryCatch(error$resp$url, error = function(e) NULL),
    tryCatch(error$url, error = function(e) NULL),
    fallback_url
  ))
  candidates <- candidates[
    !is.na(candidates) & nzchar(candidates) &
      grepl("^https://", candidates, ignore.case = TRUE)
  ]
  if (length(candidates)) candidates[[1L]] else fallback_url
}

network_condition_info <- function(
    error, fallback_url, approved_url_fn = approved_ncbi_geo_url) {
  if (!is.function(approved_url_fn)) {
    stop("Network acquisition approved-URL predicate must be a function.")
  }
  status <- network_condition_http_status(error)
  actual_url <- network_condition_url(error, fallback_url)
  detail <- tolower(conditionMessage(error))
  transport <- inherits(error, c(
    "httr2_failure", "httr2_error", "curl_error",
    "sop_geo_transport_error",
    "sop_geo_zero_byte_transport"
  ))
  recognized_transport <- transport && grepl(
    paste0(
      "tls|ssl|unexpected eof|connect|connection|recv failure|reset by peer|",
      "timed? out|timeout|could not resolve|couldn't resolve|",
      "temporary failure in name resolution|name or service not known|",
      "zero bytes|transferred a partial file|end of response"
    ),
    detail, perl = TRUE
  )
  network_failure <- !is.na(status) || recognized_transport
  resource_absent <- !is.na(status) && status %in% c(404L, 410L)
  retryable <- approved_url_fn(actual_url) && (
    (!is.na(status) && status %in% c(
      403L, 408L, 429L, 500L, 502L, 503L, 504L
    )) || recognized_transport
  )
  list(
    network_failure = network_failure,
    resource_absent = resource_absent,
    retryable = retryable && !resource_absent,
    http_status = status,
    url = actual_url
  )
}

new_network_access_condition <- function(resource_role, info, detail) {
  absent <- isTRUE(info$resource_absent)
  prefix <- if (absent) "RESOURCE_ABSENT" else "EXTERNAL_ACCESS_FAILURE"
  message <- paste0(
    prefix,
    ": resource_role=", resource_role,
    if (!is.na(info$http_status)) {
      paste0("; http_status=", info$http_status)
    } else {
      ""
    },
    "; detail=", gsub("[\t\r\n]+", " ", detail)
  )
  structure(
    list(
      message = message,
      call = NULL,
      resource_role = resource_role,
      http_status = info$http_status,
      url = info$url
    ),
    class = c(
      if (absent) "sop_geo_resource_absent" else
        "sop_geo_external_access_failure",
      "error", "condition"
    )
  )
}

new_dependency_failure_condition <- function(..., packages = character(),
                                             cause = NULL,
                                             diagnostics = NULL) {
  structure(
    list(
      message = paste0(..., collapse = ""),
      call = NULL,
      packages = unique(as.character(packages)),
      cause = cause,
      diagnostics = diagnostics
    ),
    class = c("sop_geo_dependency_failure", "error", "condition")
  )
}


capture_acquisition_result <- function(operation_fn) {
  if (!is.function(operation_fn)) {
    stop("Acquisition operation must be a function.")
  }
  result <- tryCatch(operation_fn(), error = identity)
  if (inherits(result, "error") &&
      is_dependency_failure_condition(result)) {
    stop(result)
  }
  result
}

DEPENDENCY_WORKER_SCHEMA <- "sop-geo-001-dependency-worker-v1"
DEPENDENCY_ENVIRONMENT_KEYS <- c(
  "HOME", "R_USER", "R_LIBS_USER", "R_LIBS_SITE"
)

current_rscript_path <- function() {
  candidate <- file.path(R.home("bin"), "Rscript")
  candidate <- normalizePath(candidate, winslash = "/", mustWork = TRUE)
  if (!file.exists(candidate) || dir.exists(candidate) ||
      file.access(candidate, mode = 1L) != 0L) {
    stop(new_dependency_failure_condition(
      "The current R installation does not provide an executable Rscript: ",
      candidate, "."
    ))
  }
  candidate
}

dependency_environment_snapshot <- function() {
  values <- Sys.getenv(
    DEPENDENCY_ENVIRONMENT_KEYS, unset = NA_character_, names = TRUE
  )
  values[DEPENDENCY_ENVIRONMENT_KEYS]
}

dependency_compatibility_rules <- function() {
  packages <- c("dplyr", "vctrs", "tibble")
  rows <- DEPENDENCY_MANIFEST[match(packages, DEPENDENCY_MANIFEST$name), , drop = FALSE]
  if (nrow(rows) != length(packages) || anyNA(rows$dependency_id) ||
      any(rows$ecosystem != "R/CRAN")) {
    stop("Dependency manifest is missing functional compatibility packages.")
  }
  data.frame(
    package = rows$name,
    source = rep("CRAN", 3L),
    minimum_version = sub("^minimum_", "", rows$version_policy),
    rule = rep("minimum_version_and_functional_smoke", 3L),
    reason = c(
      paste0(
        "dplyr 1.2.1 is the lowest locally verified build whose metadata ",
        "requires the vctrs API generation used by this candidate; the ",
        "dplyr 1.0.8/vctrs 0.7.3 combination failed on macOS."
      ),
      paste0(
        "dplyr 1.2.1 declares vctrs >= 0.7.1; vctrs 0.7.x removed the ",
        "deprecated vec_is_vector C callable used by older dplyr builds."
      ),
      "dplyr 1.2.1 declares tibble >= 3.2.0."
    ),
    stringsAsFactors = FALSE
  )
}

dependency_functional_checks <- function() {
  packages <- c("dplyr", "vctrs", "tibble")
  if (!all(packages %in% DEPENDENCY_MANIFEST$name)) {
    stop("Dependency manifest is missing functional smoke packages.")
  }
  list(list(
    check_id = "geoquery_dplyr_mutate",
    packages = packages,
    repair_packages = "dplyr"
  ))
}

execute_dependency_functional_check <- function(check) {
  if (!is.list(check) || !identical(
    as.character(check$check_id), "geoquery_dplyr_mutate"
  )) {
    stop("Unknown dependency functional check.")
  }
  mutate_fn <- getExportedValue("dplyr", "mutate")
  as_tibble_fn <- getExportedValue("tibble", "as_tibble")
  accessions <- c("GSM900001", "GSM900002")
  frame <- data.frame(
    value = c(1, 2), row.names = accessions,
    stringsAsFactors = FALSE
  )
  frame_result <- mutate_fn(frame, accession = rownames(frame))
  tibble_input <- as_tibble_fn(frame)
  tibble_result <- mutate_fn(tibble_input, accession = accessions)
  valid <- is.data.frame(frame_result) && is.data.frame(tibble_result) &&
    identical(as.character(frame_result$accession), accessions) &&
    identical(as.character(tibble_result$accession), accessions)
  if (!isTRUE(valid)) {
    stop("dplyr mutate functional check returned an invalid result.")
  }
  invisible(TRUE)
}

empty_dependency_functional_result <- function() {
  list(
    records = data.frame(
      check_id = character(), passed = logical(), packages = character(),
      package_versions = character(), package_paths = character(),
      condition_class = character(), condition_message = character(),
      condition_call = character(), stringsAsFactors = FALSE
    ),
    conditions = list(), process_id = NA_integer_,
    rscript_path = NA_character_, library_paths = character(),
    environment = dependency_environment_snapshot()
  )
}

dependency_worker_entry <- function(input_path, output_path) {
  save_result <- function(result) {
    saveRDS(result, output_path, version = 2L)
    if (isTRUE(result$ok)) 0L else 1L
  }
  input <- tryCatch(readRDS(input_path), error = identity)
  if (inherits(input, "error") || !is.list(input) ||
      !identical(input$schema, DEPENDENCY_WORKER_SCHEMA)) {
    condition <- if (inherits(input, "error")) input else
      simpleError("Dependency worker input is invalid.")
    return(save_result(list(
      schema = DEPENDENCY_WORKER_SCHEMA, operation = NA_character_,
      ok = FALSE, condition = condition, records = NULL,
      conditions = list(), process_id = Sys.getpid(),
      environment = dependency_environment_snapshot(),
      library_paths = .libPaths(), r_home = R.home()
    )))
  }
  requested_library_paths <- unique(as.character(input$library_paths))
  requested_library_paths <- requested_library_paths[
    !is.na(requested_library_paths) & nzchar(requested_library_paths)
  ]
  if (length(requested_library_paths)) {
    .libPaths(requested_library_paths)
  }
  base_result <- list(
    schema = DEPENDENCY_WORKER_SCHEMA,
    operation = as.character(input$operation),
    process_id = Sys.getpid(),
    environment = dependency_environment_snapshot(),
    library_paths = .libPaths(),
    r_home = normalizePath(R.home(), winslash = "/", mustWork = TRUE)
  )

  if (identical(input$operation, "probe")) {
    packages <- unique(as.character(input$packages))
    packages <- packages[!is.na(packages) & nzchar(packages)]
    isolated_only <- nzchar(
      Sys.getenv("SOP_GEO_ISOLATED_R_LIBRARY", unset = "")
    )
    isolated_roots <- if (isolated_only) {
      roots <- c(
        Sys.getenv("SOP_GEO_ISOLATED_R_LIBRARY", unset = ""),
        Sys.getenv("SOP_GEO_ISOLATED_DISTRIBUTION_LIBRARY", unset = "")
      )
      normalizePath(roots[nzchar(roots)], winslash = "/", mustWork = TRUE)
    } else character()
    path_is_isolated <- function(path) {
      length(path) == 1L && !is.na(path) && nzchar(path) && any(
        path == isolated_roots |
          startsWith(path, paste0(isolated_roots, "/"))
      )
    }
    conditions <- vector("list", length(packages))
    rows <- lapply(seq_along(packages), function(index) {
      package <- packages[[index]]
      disk_path <- tryCatch(
        find.package(package, quiet = TRUE), error = function(e) character()
      )
      if (!length(disk_path)) disk_path <- NA_character_ else
        disk_path <- normalizePath(
          disk_path[[1L]], winslash = "/", mustWork = TRUE
        )
      if (isolated_only && !path_is_isolated(disk_path)) {
        condition <- structure(
          simpleError(paste0(
            "package '", package,
            "' is absent from the declared isolated R library"
          )),
          class = c("packageNotFoundError", "error", "condition")
        )
        attr(condition, "package") <- package
        conditions[[index]] <<- condition
        return(data.frame(
          package = package, available = FALSE,
          condition_class = paste(class(condition), collapse = "/"),
          condition_message = conditionMessage(condition),
          condition_call = NA_character_, condition_package = package,
          loaded_before = FALSE,
          loaded_version = NA_character_, loaded_path = NA_character_,
          disk_version = NA_character_, disk_path = NA_character_,
          stringsAsFactors = FALSE
        ))
      }
      disk_version <- if (is.na(disk_path)) {
        NA_character_
      } else {
        tryCatch(
          as.character(utils::packageDescription(
            package, lib.loc = dirname(disk_path), fields = "Version"
          )),
          error = function(e) NA_character_
        )
      }
      loaded_before <- package %in% loadedNamespaces()
      namespace <- tryCatch(loadNamespace(package), error = identity)
      if (inherits(namespace, "error")) {
        conditions[[index]] <<- namespace
        condition_call <- conditionCall(namespace)
        condition_call <- if (is.null(condition_call)) NA_character_ else
          paste(deparse(condition_call), collapse = " ")
        condition_package <- tryCatch(
          as.character(namespace$package), error = function(e) character()
        )
        if (!length(condition_package) || is.na(condition_package[[1L]]) ||
            !nzchar(condition_package[[1L]])) {
          condition_package <- package
        } else {
          condition_package <- condition_package[[1L]]
        }
        return(data.frame(
          package = package, available = FALSE,
          condition_class = paste(class(namespace), collapse = "/"),
          condition_message = conditionMessage(namespace),
          condition_call = condition_call,
          condition_package = condition_package,
          loaded_before = loaded_before,
          loaded_version = NA_character_, loaded_path = NA_character_,
          disk_version = disk_version, disk_path = disk_path,
          stringsAsFactors = FALSE
        ))
      }
      loaded_path <- tryCatch(
        getNamespaceInfo(namespace, "path"), error = function(e) NA_character_
      )
      loaded_path <- if (length(loaded_path) == 1L &&
                         !is.na(loaded_path) && nzchar(loaded_path)) {
        normalizePath(loaded_path, winslash = "/", mustWork = TRUE)
      } else {
        NA_character_
      }
      data.frame(
        package = package, available = TRUE,
        condition_class = NA_character_, condition_message = NA_character_,
        condition_call = NA_character_, condition_package = package,
        loaded_before = loaded_before,
        loaded_version = as.character(getNamespaceVersion(namespace)),
        loaded_path = loaded_path,
        disk_version = disk_version, disk_path = disk_path,
        stringsAsFactors = FALSE
      )
    })
    records <- if (length(rows)) do.call(rbind, rows) else data.frame(
      package = character(), available = logical(),
      condition_class = character(), condition_message = character(),
      condition_call = character(), condition_package = character(),
      loaded_before = logical(), loaded_version = character(),
      loaded_path = character(), disk_version = character(),
      disk_path = character(), stringsAsFactors = FALSE
    )
    names(conditions) <- packages
    return(save_result(c(base_result, list(
      ok = TRUE, condition = NULL, records = records,
      conditions = conditions
    ))))
  }

  if (identical(input$operation, "functional")) {
    checks <- input$checks
    if (!is.list(checks)) checks <- list()
    conditions <- vector("list", length(checks))
    rows <- lapply(seq_along(checks), function(index) {
      check <- checks[[index]]
      check_id <- tryCatch(
        as.character(check$check_id), error = function(e) character()
      )
      if (length(check_id) != 1L || is.na(check_id) || !nzchar(check_id)) {
        check_id <- paste0("invalid_check_", index)
      }
      packages <- tryCatch(
        unique(as.character(check$packages)), error = function(e) character()
      )
      packages <- packages[!is.na(packages) & nzchar(packages)]
      result <- tryCatch(
        {
          execute_dependency_functional_check(check)
          NULL
        },
        error = identity
      )
      if (inherits(result, "condition")) conditions[[index]] <<- result
      package_details <- lapply(packages, function(package) {
        namespace <- tryCatch(loadNamespace(package), error = identity)
        if (inherits(namespace, "condition")) {
          return(c(version = NA_character_, path = NA_character_))
        }
        path <- tryCatch(
          normalizePath(
            getNamespaceInfo(namespace, "path"),
            winslash = "/", mustWork = TRUE
          ),
          error = function(e) NA_character_
        )
        c(
          version = as.character(getNamespaceVersion(namespace)),
          path = path
        )
      })
      names(package_details) <- packages
      versions <- if (length(package_details)) vapply(
        package_details, function(value) value[["version"]], character(1)
      ) else character()
      paths <- if (length(package_details)) vapply(
        package_details, function(value) value[["path"]], character(1)
      ) else character()
      call_details <- if (inherits(result, "condition")) {
        condition_call_details(result)
      } else {
        list(call_text = NA_character_)
      }
      data.frame(
        check_id = check_id,
        passed = !inherits(result, "condition"),
        packages = paste(packages, collapse = ","),
        package_versions = paste(
          paste0(names(versions), "=", versions), collapse = ";"
        ),
        package_paths = paste(
          paste0(names(paths), "=", paths), collapse = ";"
        ),
        condition_class = if (inherits(result, "condition")) {
          paste(class(result), collapse = "/")
        } else {
          NA_character_
        },
        condition_message = if (inherits(result, "condition")) {
          conditionMessage(result)
        } else {
          NA_character_
        },
        condition_call = call_details$call_text,
        stringsAsFactors = FALSE
      )
    })
    records <- if (length(rows)) do.call(rbind, rows) else
      empty_dependency_functional_result()$records
    names(conditions) <- vapply(
      checks, function(check) as.character(check$check_id), character(1)
    )
    return(save_result(c(base_result, list(
      ok = TRUE, condition = NULL, records = records,
      conditions = conditions
    ))))
  }

  if (identical(input$operation, "install")) {
    installation <- tryCatch({
      install_library <- as.character(input$install_library)
      if (length(install_library) != 1L || is.na(install_library) ||
          !nzchar(install_library) || !dir.exists(install_library)) {
        stop("Dependency worker install library is unavailable.")
      }
      cran <- unique(as.character(input$cran))
      cran <- cran[!is.na(cran) & nzchar(cran)]
      bioc <- unique(as.character(input$bioc))
      bioc <- bioc[!is.na(bioc) & nzchar(bioc)]
      bootstrap <- unique(as.character(input$bootstrap))
      bootstrap <- bootstrap[!is.na(bootstrap) & nzchar(bootstrap)]
      cran_repos <- input$cran_repos
      if (is.null(cran_repos) || !length(cran_repos)) {
        cran_repos <- c(CRAN = "https://cloud.r-project.org")
      }
      repo_names <- names(cran_repos)
      cran_repos <- as.character(cran_repos)
      if (is.null(names(cran_repos)) && !is.null(repo_names)) {
        names(cran_repos) <- repo_names
      }
      if (is.null(names(cran_repos)) || any(!nzchar(names(cran_repos))) ||
          any(!grepl("^https?://", cran_repos))) {
        stop("Dependency worker received an invalid configured CRAN repository.")
      }
      if (length(cran)) {
        utils::install.packages(
          cran, lib = install_library, dependencies = NA,
          repos = cran_repos
        )
      }
      if (isTRUE(input$bootstrap_needed)) {
        utils::install.packages(
          bootstrap, lib = install_library,
          repos = cran_repos
        )
      }
      if (length(bioc)) {
        if (!length(bootstrap)) {
          stop("Bioconductor installation requires one bootstrap package.")
        }
        manager <- loadNamespace(bootstrap[[1L]])
        installer <- getExportedValue(bootstrap[[1L]], "install")
        installer(
          bioc, lib = install_library, ask = FALSE,
          update = FALSE, dependencies = NA, force = FALSE
        )
      }
      list(ok = TRUE, condition = NULL)
    }, error = function(e) list(ok = FALSE, condition = e))
    return(save_result(c(base_result, list(
      ok = installation$ok, condition = installation$condition,
      records = NULL, conditions = list()
    ))))
  }

  save_result(c(base_result, list(
    ok = FALSE,
    condition = simpleError("Dependency worker operation is invalid."),
    records = NULL, conditions = list()
  )))
}

run_dependency_worker <- function(
    operation, payload, engine_path, rscript_path = current_rscript_path(),
    logger_fn = NULL, system2_fn = system2) {
  if (!is.function(system2_fn) ||
      (!is.null(logger_fn) && !is.function(logger_fn))) {
    stop("Dependency worker dependencies must be functions or NULL.")
  }
  engine_path <- normalizePath(
    engine_path, winslash = "/", mustWork = TRUE
  )
  rscript_path <- normalizePath(
    rscript_path, winslash = "/", mustWork = TRUE
  )
  worker_root <- tempfile("sop_geo_dependency_worker_")
  dir.create(worker_root, recursive = TRUE, showWarnings = FALSE)
  if (!dir.exists(worker_root)) {
    stop(new_dependency_failure_condition(
      "Could not create the dependency-worker directory."
    ))
  }
  on.exit(unlink(worker_root, recursive = TRUE, force = TRUE), add = TRUE)
  input_path <- file.path(worker_root, "input.rds")
  output_path <- file.path(worker_root, "output.rds")
  wrapper_path <- file.path(worker_root, "worker.R")
  stdout_path <- file.path(worker_root, "stdout.log")
  stderr_path <- file.path(worker_root, "stderr.log")
  input <- c(list(
    schema = DEPENDENCY_WORKER_SCHEMA,
    operation = operation,
    expected_environment = dependency_environment_snapshot()
  ), payload)
  saveRDS(input, input_path, version = 2L)
  writeLines(c(
    "args <- commandArgs(trailingOnly = TRUE)",
    "Sys.setenv(SOP_GEO_DEPENDENCY_WORKER = '1')",
    "api <- new.env(parent = globalenv())",
    "sys.source(args[[1L]], envir = api)",
    "status <- api$dependency_worker_entry(args[[2L]], args[[3L]])",
    "quit(save = 'no', status = status, runLast = FALSE)"
  ), wrapper_path)
  launch <- tryCatch(
    list(status = suppressWarnings(system2_fn(
      rscript_path,
      c(
        "--vanilla", shQuote(wrapper_path), shQuote(engine_path),
        shQuote(input_path), shQuote(output_path)
      ),
      stdout = stdout_path, stderr = stderr_path
    ))),
    error = function(e) list(error = e)
  )
  stdout_lines <- if (file.exists(stdout_path)) {
    readLines(stdout_path, warn = FALSE)
  } else character()
  stderr_lines <- if (file.exists(stderr_path)) {
    readLines(stderr_path, warn = FALSE)
  } else character()
  if (!is.null(logger_fn)) {
    for (line in stdout_lines) {
      logger_fn("INFO", "Dependency worker stdout: ", line)
    }
    for (line in stderr_lines) {
      logger_fn("INFO", "Dependency worker stderr: ", line)
    }
  }
  if (inherits(launch$error, "condition")) {
    stop(new_dependency_failure_condition(
      "Could not launch the clean R dependency worker: ",
      paste(class(launch$error), collapse = "/"), ": ",
      conditionMessage(launch$error),
      cause = launch$error,
      diagnostics = list(stdout = stdout_lines, stderr = stderr_lines)
    ))
  }
  status <- if (is.null(launch$status)) 0L else as.integer(launch$status)
  if (!file.exists(output_path)) {
    stop(new_dependency_failure_condition(
      "Dependency worker exited with status ", status,
      " without a structured result.",
      diagnostics = list(stdout = stdout_lines, stderr = stderr_lines)
    ))
  }
  result <- tryCatch(readRDS(output_path), error = identity)
  if (inherits(result, "error") || !is.list(result) ||
      !identical(result$schema, DEPENDENCY_WORKER_SCHEMA) ||
      !identical(result$operation, operation)) {
    stop(new_dependency_failure_condition(
      "Dependency worker returned an invalid structured result.",
      cause = if (inherits(result, "error")) result else NULL,
      diagnostics = list(stdout = stdout_lines, stderr = stderr_lines)
    ))
  }
  if (!identical(
    unname(result$environment[DEPENDENCY_ENVIRONMENT_KEYS]),
    unname(input$expected_environment[DEPENDENCY_ENVIRONMENT_KEYS])
  )) {
    stop(new_dependency_failure_condition(
      "Dependency worker did not preserve HOME/R library environment.",
      diagnostics = list(
        expected = input$expected_environment,
        observed = result$environment
      )
    ))
  }
  if (!identical(
    normalizePath(result$r_home, winslash = "/", mustWork = TRUE),
    normalizePath(R.home(), winslash = "/", mustWork = TRUE)
  )) {
    stop(new_dependency_failure_condition(
      "Dependency worker used a different R installation."
    ))
  }
  list(
    status = status, result = result,
    stdout = stdout_lines, stderr = stderr_lines,
    rscript_path = rscript_path
  )
}

probe_dependency_namespaces_fresh <- function(
    packages, engine_path, rscript_path = current_rscript_path(),
    library_paths = .libPaths(), logger_fn = NULL,
    system2_fn = system2) {
  packages <- unique(as.character(packages))
  packages <- packages[!is.na(packages) & nzchar(packages)]
  worker <- run_dependency_worker(
    "probe",
    list(packages = packages, library_paths = library_paths),
    engine_path = engine_path, rscript_path = rscript_path,
    logger_fn = logger_fn, system2_fn = system2_fn
  )
  if (worker$status != 0L || !isTRUE(worker$result$ok) ||
      !is.data.frame(worker$result$records)) {
    stop(new_dependency_failure_condition(
      "Fresh dependency probe failed before returning package records.",
      cause = worker$result$condition,
      diagnostics = worker$result
    ))
  }
  list(
    records = worker$result$records,
    conditions = worker$result$conditions,
    rscript_path = worker$rscript_path,
    library_paths = worker$result$library_paths,
    environment = worker$result$environment,
    process_id = worker$result$process_id
  )
}

run_dependency_functional_checks_fresh <- function(
    checks, engine_path, rscript_path = current_rscript_path(),
    library_paths = .libPaths(), logger_fn = NULL,
    system2_fn = system2) {
  if (!length(checks)) return(empty_dependency_functional_result())
  worker <- run_dependency_worker(
    "functional",
    list(checks = checks, library_paths = library_paths),
    engine_path = engine_path, rscript_path = rscript_path,
    logger_fn = logger_fn, system2_fn = system2_fn
  )
  if (worker$status != 0L || !isTRUE(worker$result$ok) ||
      !is.data.frame(worker$result$records)) {
    stop(new_dependency_failure_condition(
      "Fresh dependency functional validation failed before returning records.",
      cause = worker$result$condition,
      diagnostics = worker$result
    ))
  }
  list(
    records = worker$result$records,
    conditions = worker$result$conditions,
    rscript_path = worker$rscript_path,
    library_paths = worker$result$library_paths,
    environment = worker$result$environment,
    process_id = worker$result$process_id
  )
}

evaluate_dependency_compatibility <- function(probe, rules) {
  required_columns <- c(
    "package", "source", "minimum_version", "rule", "reason"
  )
  if (!is.data.frame(rules) ||
      !all(required_columns %in% colnames(rules)) ||
      anyDuplicated(rules$package)) {
    stop(new_dependency_failure_condition(
      "Dependency compatibility rules are invalid."
    ))
  }
  validate_dependency_probe_result(probe, unique(probe$records$package))
  if (!nrow(rules)) {
    return(data.frame(
      package = character(), source = character(),
      minimum_version = character(), current_version = character(),
      library_path = character(), satisfied = logical(),
      reason = character(), stringsAsFactors = FALSE
    ))
  }
  index <- match(rules$package, probe$records$package)
  current_version <- rep(NA_character_, nrow(rules))
  library_path <- rep(NA_character_, nrow(rules))
  available <- rep(FALSE, nrow(rules))
  present <- !is.na(index)
  current_version[present] <- probe$records$loaded_version[index[present]]
  library_path[present] <- probe$records$loaded_path[index[present]]
  available[present] <- probe$records$available[index[present]]
  version_ok <- vapply(seq_len(nrow(rules)), function(row) {
    if (!isTRUE(available[[row]]) || is.na(current_version[[row]]) ||
        !nzchar(current_version[[row]])) {
      return(FALSE)
    }
    tryCatch(
      utils::compareVersion(
        current_version[[row]], rules$minimum_version[[row]]
      ) >= 0L,
      error = function(e) FALSE
    )
  }, logical(1))
  status_reason <- vapply(seq_len(nrow(rules)), function(row) {
    if (!isTRUE(available[[row]])) {
      return("namespace_unavailable")
    }
    if (!isTRUE(version_ok[[row]])) {
      return(paste0(
        "version_below_verified_minimum; current=", current_version[[row]],
        "; required>=", rules$minimum_version[[row]]
      ))
    }
    paste0(
      "version_rule_satisfied; current=", current_version[[row]],
      "; required>=", rules$minimum_version[[row]]
    )
  }, character(1))
  data.frame(
    package = rules$package, source = rules$source,
    minimum_version = rules$minimum_version,
    current_version = current_version, library_path = library_path,
    satisfied = available & version_ok,
    reason = paste0(status_reason, "; basis=", rules$reason),
    stringsAsFactors = FALSE
  )
}

build_dependency_installation_plan <- function(
    cran, bioc, bootstrap, probe, compatibility, functional,
    functional_checks, update = FALSE) {
  declared <- unique(c(cran, bioc, bootstrap))
  validate_dependency_probe_result(probe, declared)
  unavailable <- probe$records$package[!probe$records$available]
  incompatible <- if (is.data.frame(compatibility) &&
      all(c("package", "satisfied") %in% colnames(compatibility))) {
    compatibility$package[!compatibility$satisfied]
  } else {
    character()
  }
  failed_checks <- if (is.list(functional) &&
      is.data.frame(functional$records) &&
      all(c("check_id", "passed") %in% colnames(functional$records))) {
    functional$records$check_id[!functional$records$passed]
  } else {
    character()
  }
  functional_repairs <- unique(unlist(lapply(functional_checks, function(check) {
    if (as.character(check$check_id) %in% failed_checks) {
      as.character(check$repair_packages)
    } else {
      character()
    }
  }), use.names = FALSE))
  requested <- if (isTRUE(update)) {
    unique(c(cran, bioc))
  } else {
    unique(c(unavailable, incompatible, functional_repairs))
  }
  undeclared <- setdiff(requested, declared)
  if (length(undeclared)) {
    stop(new_dependency_failure_condition(
      "Dependency repair plan contains undeclared package(s): ",
      paste(undeclared, collapse = ", "), ".",
      packages = undeclared
    ))
  }
  reasons <- vapply(requested, function(package) {
    values <- c(
      if (package %in% unavailable) "namespace_unavailable",
      if (package %in% incompatible) "version_rule_unsatisfied",
      if (package %in% functional_repairs) "functional_smoke_failed",
      if (isTRUE(update)) "maintenance_update"
    )
    paste(unique(values), collapse = ";")
  }, character(1))
  records <- data.frame(
    package = requested,
    source = ifelse(
      requested %in% cran, "CRAN",
      ifelse(requested %in% bioc, "Bioconductor", "bootstrap")
    ),
    reason = reasons,
    install_library_scope = rep("R_LIBS_USER", length(requested)),
    stringsAsFactors = FALSE
  )
  list(
    cran = intersect(cran, requested),
    bioc = intersect(bioc, requested),
    bootstrap_needed = length(intersect(bootstrap, requested)) > 0L,
    records = records
  )
}

install_dependencies_fresh <- function(
    cran, bioc, bootstrap, bootstrap_needed, install_library,
    engine_path, rscript_path = current_rscript_path(),
    library_paths = .libPaths(), logger_fn = NULL,
    system2_fn = system2) {
  configured_repos <- getOption("repos")
  configured_cran <- if (is.null(configured_repos) ||
                         is.null(names(configured_repos))) {
    ""
  } else as.character(configured_repos[["CRAN"]])
  if (length(configured_cran) != 1L || is.na(configured_cran) ||
      !grepl("^https?://", configured_cran) || configured_cran == "@CRAN@") {
    configured_cran <- "https://cloud.r-project.org"
  }
  cran_repos <- c(CRAN = configured_cran)
  worker <- run_dependency_worker(
    "install",
    list(
      cran = cran, bioc = bioc, bootstrap = bootstrap,
      bootstrap_needed = isTRUE(bootstrap_needed),
      install_library = install_library,
      library_paths = library_paths, cran_repos = cran_repos
    ),
    engine_path = engine_path, rscript_path = rscript_path,
    logger_fn = logger_fn, system2_fn = system2_fn
  )
  list(
    ok = worker$status == 0L && isTRUE(worker$result$ok),
    condition = worker$result$condition,
    status = worker$status, stdout = worker$stdout, stderr = worker$stderr,
    rscript_path = worker$rscript_path,
    library_paths = worker$result$library_paths,
    environment = worker$result$environment,
    process_id = worker$result$process_id
  )
}

validate_dependency_probe_result <- function(probe, packages) {
  required_columns <- c(
    "package", "available", "condition_class", "condition_message",
    "condition_call", "condition_package", "loaded_before",
    "loaded_version", "loaded_path", "disk_version", "disk_path"
  )
  if (!is.list(probe) || !is.data.frame(probe$records) ||
      !all(required_columns %in% colnames(probe$records)) ||
      anyDuplicated(probe$records$package) ||
      !setequal(probe$records$package, packages)) {
    stop(new_dependency_failure_condition(
      "Dependency probe result does not cover the declared package set."
    ))
  }
  invisible(probe)
}

format_dependency_probe_failures <- function(probe) {
  failed <- probe$records[!probe$records$available, , drop = FALSE]
  if (!nrow(failed)) return(character())
  vapply(seq_len(nrow(failed)), function(index) {
    row <- failed[index, , drop = FALSE]
    paste0(
      "package=", row$package,
      "; condition_class=", row$condition_class,
      "; condition_message=", row$condition_message,
      "; condition_package=", row$condition_package,
      "; loaded_version=", row$loaded_version,
      "; loaded_path=", row$loaded_path,
      "; disk_version=", row$disk_version,
      "; disk_path=", row$disk_path
    )
  }, character(1))
}

bootstrap_dependencies_clean <- function(
    cran, bioc, bootstrap, engine_path,
    update = FALSE, rscript_path = current_rscript_path(),
    library_paths = .libPaths(), install_library = library_paths[[1L]],
    probe_fn = probe_dependency_namespaces_fresh,
    install_fn = install_dependencies_fresh,
    compatibility_rules = dependency_compatibility_rules()[0L, , drop = FALSE],
    functional_checks = list(),
    functional_fn = run_dependency_functional_checks_fresh,
    plan_fn = build_dependency_installation_plan,
    loaded_namespaces_fn = loadedNamespaces,
    logger_fn = NULL) {
  for (callback in list(
    probe_fn, install_fn, functional_fn, plan_fn, loaded_namespaces_fn
  )) {
    if (!is.function(callback)) {
      stop("Dependency bootstrap callbacks must be functions.")
    }
  }
  packages <- unique(c(cran, bioc, bootstrap))
  mandatory <- unique(c(cran, bioc))
  already_loaded <- intersect(mandatory, loaded_namespaces_fn())
  if (length(already_loaded)) {
    stop(new_dependency_failure_condition(
      "Mandatory namespace(s) were loaded before clean dependency bootstrap: ",
      paste(already_loaded, collapse = ", "), ".",
      packages = already_loaded
    ))
  }
  initial <- probe_fn(
    packages, engine_path = engine_path, rscript_path = rscript_path,
    library_paths = library_paths, logger_fn = logger_fn
  )
  validate_dependency_probe_result(initial, packages)
  initial_compatibility <- evaluate_dependency_compatibility(
    initial, compatibility_rules
  )
  initial_functional <- functional_fn(
    functional_checks, engine_path = engine_path,
    rscript_path = rscript_path, library_paths = library_paths,
    logger_fn = logger_fn
  )
  plan <- plan_fn(
    cran = cran, bioc = bioc, bootstrap = bootstrap,
    probe = initial, compatibility = initial_compatibility,
    functional = initial_functional,
    functional_checks = functional_checks, update = update
  )
  if (!is.null(logger_fn)) {
    if (nrow(plan$records)) {
      for (row in seq_len(nrow(plan$records))) {
        logger_fn(
          "INFO", "DEPENDENCY_INSTALL_PLAN package=",
          plan$records$package[[row]], "; source=",
          plan$records$source[[row]], "; reason=",
          plan$records$reason[[row]], "; install_library_scope=",
          plan$records$install_library_scope[[row]],
          "; install_library=", install_library
        )
      }
    } else {
      logger_fn("INFO", "DEPENDENCY_INSTALL_PLAN no repair required.")
    }
  }
  cran_install <- plan$cran
  bioc_install <- plan$bioc
  bootstrap_needed <- isTRUE(plan$bootstrap_needed)
  installed <- length(cran_install) || length(bioc_install) || bootstrap_needed
  final <- initial
  final_compatibility <- initial_compatibility
  final_functional <- initial_functional
  if (isTRUE(installed) && identical(
      Sys.getenv("SOP_GEO_DEPENDENCY_INSTALL_MODE", unset = "ALLOW"),
      "FORBID"
    )) {
    stop(new_dependency_failure_condition(
      "Declared dependency validation failed before science because dependency installation is disabled: ",
      paste(unique(c(cran_install, bioc_install, bootstrap[bootstrap_needed])), collapse = ", "),
      packages = unique(c(cran_install, bioc_install, bootstrap[bootstrap_needed])),
      diagnostics = list(
        installation_plan = plan$records,
        install_library = install_library,
        dependency_install_mode = "FORBID"
      )
    ))
  }
  if (isTRUE(installed)) {
    if (!is.null(logger_fn)) {
      if (length(cran_install)) {
        logger_fn(
          "INFO", "Installing CRAN package(s) in a clean R process: ",
          paste(cran_install, collapse = ", ")
        )
      }
      if (isTRUE(bootstrap_needed)) {
        logger_fn(
          "INFO", "Installing dependency bootstrap package in a clean R process: ",
          paste(bootstrap, collapse = ", ")
        )
      }
      if (length(bioc_install)) {
        logger_fn(
          "INFO", "Installing Bioconductor package(s) in a clean R process: ",
          paste(bioc_install, collapse = ", ")
        )
      }
    }
    installation <- install_fn(
      cran = cran_install, bioc = bioc_install, bootstrap = bootstrap,
      bootstrap_needed = bootstrap_needed,
      install_library = install_library,
      engine_path = engine_path, rscript_path = rscript_path,
      library_paths = library_paths, logger_fn = logger_fn
    )
    if (!is.list(installation) || !isTRUE(installation$ok)) {
      cause <- if (is.list(installation)) installation$condition else NULL
      detail <- if (inherits(cause, "condition")) {
        paste0(
          paste(class(cause), collapse = "/"), ": ",
          conditionMessage(cause)
        )
      } else {
        "dependency installer returned no condition"
      }
      stop(new_dependency_failure_condition(
        "Fresh dependency installation failed: ", detail,
        packages = unique(c(cran_install, bioc_install, bootstrap)),
        cause = cause, diagnostics = installation
      ))
    }
    final <- probe_fn(
      packages, engine_path = engine_path, rscript_path = rscript_path,
      library_paths = library_paths, logger_fn = logger_fn
    )
    validate_dependency_probe_result(final, packages)
    final_compatibility <- evaluate_dependency_compatibility(
      final, compatibility_rules
    )
    final_functional <- functional_fn(
      functional_checks, engine_path = engine_path,
      rscript_path = rscript_path, library_paths = library_paths,
      logger_fn = logger_fn
    )
  }
  if (!is.null(logger_fn)) {
    if (nrow(final_compatibility)) {
      for (row in seq_len(nrow(final_compatibility))) {
        logger_fn(
          "INFO", "DEPENDENCY_COMPATIBILITY package=",
          final_compatibility$package[[row]], "; source=",
          final_compatibility$source[[row]], "; minimum_version=",
          final_compatibility$minimum_version[[row]], "; current_version=",
          final_compatibility$current_version[[row]], "; library_path=",
          final_compatibility$library_path[[row]], "; satisfied=",
          as.character(final_compatibility$satisfied[[row]]), "; reason=",
          final_compatibility$reason[[row]]
        )
      }
    }
    if (nrow(final_functional$records)) {
      for (row in seq_len(nrow(final_functional$records))) {
        logger_fn(
          "INFO", "DEPENDENCY_FUNCTIONAL_VALIDATION check_id=",
          final_functional$records$check_id[[row]], "; packages=",
          final_functional$records$packages[[row]], "; package_versions=",
          final_functional$records$package_versions[[row]],
          "; package_paths=", final_functional$records$package_paths[[row]],
          "; passed=", as.character(
            final_functional$records$passed[[row]]
          ), "; condition_class=",
          final_functional$records$condition_class[[row]],
          "; condition_call=",
          final_functional$records$condition_call[[row]],
          "; condition_message=",
          final_functional$records$condition_message[[row]]
        )
      }
    }
  }
  failed <- final$records$package[!final$records$available]
  if (length(failed)) {
    failed_index <- match(failed[[1L]], final$records$package)
    cause <- final$conditions[[failed_index]]
    detail <- format_dependency_probe_failures(final)
    stop(new_dependency_failure_condition(
      "Fresh-process dependency validation failed: ",
      paste(detail, collapse = " | "),
      packages = failed, cause = cause, diagnostics = final$records
    ))
  }
  incompatible <- final_compatibility$package[
    !final_compatibility$satisfied
  ]
  if (length(incompatible)) {
    detail <- final_compatibility[
      !final_compatibility$satisfied, , drop = FALSE
    ]
    detail_text <- vapply(seq_len(nrow(detail)), function(row) {
      paste0(
        "package=", detail$package[[row]],
        "; source=", detail$source[[row]],
        "; current_version=", detail$current_version[[row]],
        "; required>=", detail$minimum_version[[row]],
        "; library_path=", detail$library_path[[row]],
        "; reason=", detail$reason[[row]]
      )
    }, character(1))
    stop(new_dependency_failure_condition(
      "Fresh-process dependency version validation failed: ",
      paste(detail_text, collapse = " | "),
      packages = incompatible, diagnostics = list(
        package_records = final$records,
        compatibility = final_compatibility,
        installation_plan = plan$records
      )
    ))
  }
  failed_functional <- final_functional$records[
    !final_functional$records$passed, , drop = FALSE
  ]
  if (nrow(failed_functional)) {
    failed_index <- which(!final_functional$records$passed)[[1L]]
    cause <- final_functional$conditions[[failed_index]]
    detail_text <- vapply(seq_len(nrow(failed_functional)), function(row) {
      paste0(
        "check_id=", failed_functional$check_id[[row]],
        "; packages=", failed_functional$packages[[row]],
        "; package_versions=", failed_functional$package_versions[[row]],
        "; package_paths=", failed_functional$package_paths[[row]],
        "; condition_class=", failed_functional$condition_class[[row]],
        "; condition_call=", failed_functional$condition_call[[row]],
        "; condition_message=", failed_functional$condition_message[[row]]
      )
    }, character(1))
    stop(new_dependency_failure_condition(
      "Fresh-process dependency functional validation failed: ",
      paste(detail_text, collapse = " | "),
      packages = unique(unlist(lapply(
        functional_checks, function(check) as.character(check$packages)
      ), use.names = FALSE)),
      cause = cause,
      diagnostics = list(
        package_records = final$records,
        compatibility = final_compatibility,
        functional = final_functional$records,
        installation_plan = plan$records
      )
    ))
  }
  loaded_after <- intersect(mandatory, loaded_namespaces_fn())
  if (length(loaded_after)) {
    stop(new_dependency_failure_condition(
      "Dependency bootstrap polluted the production process namespace state: ",
      paste(loaded_after, collapse = ", "), ".",
      packages = loaded_after
    ))
  }
  list(
    initial = initial, final = final,
    initial_compatibility = initial_compatibility,
    final_compatibility = final_compatibility,
    initial_functional = initial_functional,
    final_functional = final_functional,
    installation_plan = plan$records,
    installed = isTRUE(installed)
  )
}

dependency_versions_from_probe <- function(probe, packages) {
  validate_dependency_probe_result(probe, unique(probe$records$package))
  index <- match(packages, probe$records$package)
  if (anyNA(index)) {
    stop(new_dependency_failure_condition(
      "Dependency probe omitted package-version records for: ",
      paste(packages[is.na(index)], collapse = ", "), ".",
      packages = packages[is.na(index)]
    ))
  }
  data.frame(
    package = packages,
    version = probe$records$loaded_version[index],
    stringsAsFactors = FALSE
  )
}

dependency_library_context <- function() {
  user_spec <- Sys.getenv("R_LIBS_USER", unset = "")
  candidates <- strsplit(user_spec, .Platform$path.sep, fixed = TRUE)[[1L]]
  candidates <- path.expand(candidates[nzchar(candidates)])
  if (!length(candidates)) {
    stop(new_dependency_failure_condition(
      "R_LIBS_USER does not identify a user package library."
    ))
  }
  user_library <- candidates[[1L]]
  if (!grepl("^/", user_library)) {
    stop(new_dependency_failure_condition(
      "R_LIBS_USER must resolve to an absolute package-library path."
    ))
  }
  dir.create(user_library, recursive = TRUE, showWarnings = FALSE)
  if (!dir.exists(user_library) || file.access(user_library, mode = 2L) != 0L) {
    stop(new_dependency_failure_condition(
      "R user package library is unavailable or unwritable: ", user_library,
      "."
    ))
  }
  user_library <- normalizePath(
    user_library, winslash = "/", mustWork = TRUE
  )
  isolated <- Sys.getenv("SOP_GEO_ISOLATED_R_LIBRARY", unset = "")
  distribution <- Sys.getenv(
    "SOP_GEO_ISOLATED_DISTRIBUTION_LIBRARY", unset = ""
  )
  if (nzchar(isolated)) {
    paths <- c(
      user_library,
      if (nzchar(distribution)) distribution else character()
    )
  } else {
    paths <- c(user_library, .libPaths())
  }
  .libPaths(unique(paths))
  list(user_library = user_library, library_paths = .libPaths())
}

network_acquisition_log_line <- function(resource_role, attempt, result,
                                         http_status = NA_integer_) {
  paste0(
    "NETWORK_ACQUISITION resource_role=", resource_role,
    " attempt=", attempt,
    " max_attempts=2",
    " http_status=", if (is.na(http_status)) "NA" else http_status,
    " result=", result
  )
}

retry_network_request <- function(
    resource_role, url, operation_fn, sleep_fn = Sys.sleep,
    logger_fn = NULL, approved_url_fn = approved_ncbi_geo_url) {
  if (!is.function(approved_url_fn)) {
    stop("Network acquisition approved-URL predicate must be a function.")
  }
  if (!approved_url_fn(url)) {
    stop("Network acquisition URL is not approved for this resource.")
  }
  if (!is.character(resource_role) || length(resource_role) != 1L ||
      is.na(resource_role) || !nzchar(resource_role)) {
    stop("Network acquisition resource_role must be one non-empty value.")
  }
  if (!is.function(operation_fn) || !is.function(sleep_fn)) {
    stop("Network acquisition operation and sleep dependencies must be functions.")
  }
  if (!is.null(logger_fn) && !is.function(logger_fn)) {
    stop("Network acquisition logger must be NULL or a function.")
  }
  emit <- function(line) {
    if (!is.null(logger_fn)) logger_fn(line)
    invisible(line)
  }

  for (attempt in 1:2) {
    result <- tryCatch(operation_fn(attempt), error = identity)
    if (!inherits(result, "error")) {
      status <- attr(result, "network_http_status", exact = TRUE)
      if (is.null(status) || length(status) != 1L) status <- NA_integer_
      emit(network_acquisition_log_line(
        resource_role, attempt, "success", as.integer(status)
      ))
      return(result)
    }

    info <- network_condition_info(result, url, approved_url_fn)
    if (!isTRUE(info$network_failure)) stop(result)
    if (isTRUE(info$retryable) && attempt == 1L) {
      emit(network_acquisition_log_line(
        resource_role, attempt, "retrying", info$http_status
      ))
      sleep_fn(3)
      next
    }
    emit(network_acquisition_log_line(
      resource_role, attempt, "failure", info$http_status
    ))
    stop(new_network_access_condition(
      resource_role, info, conditionMessage(result)
    ))
  }
  stop("Unreachable network retry state.")
}

# A transport-level 200 response can still be an HTML bot-challenge page (for
# example a reCAPTCHA interstitial) rather than the requested GEO/NCBI data.
# Inspect retained bytes at the acquisition boundary so challenge HTML never
# reaches a scientific parser and is reported as the external access condition
# it is. The condition keeps the existing sop_geo_external_access_failure class
# so the recorded terminal mapping does not change.
challenge_html_response_markers <- c(
  "recaptchachallengepageui",
  "checking your browser - recaptcha",
  "google.com/recaptcha/challengepage"
)

# Classify a retained response body as "none", "html" (an unexpected HTML page
# without a challenge marker) or "challenge" (an anti-bot/reCAPTCHA page).
# Both HTML states must stay out of scientific parsers; only the challenge
# state may be described as bot protection.
network_response_html_state <- function(path) {
  if (!is.character(path) || length(path) != 1L || is.na(path) ||
      !file.exists(path) || dir.exists(path)) {
    return("none")
  }
  size <- suppressWarnings(as.numeric(file.info(path)$size))
  if (length(size) != 1L || is.na(size) || size <= 0) return("none")
  bytes <- tryCatch(
    readBin(path, what = "raw", n = as.integer(min(size, 4096))),
    error = function(error) raw()
  )
  if (!length(bytes)) return("none")
  # Binary payloads (for example gzip) are never HTML; a NUL byte cannot appear
  # in the ASCII HTML prefix and makes rawToChar fail.
  if (any(bytes[seq_len(min(length(bytes), 1024L))] == as.raw(0))) {
    return("none")
  }
  text <- tryCatch(rawToChar(bytes), error = function(error) "")
  if (!nzchar(text)) return("none")
  text <- tolower(text)
  text <- sub("^\xef\xbb\xbf", "", text, useBytes = TRUE)
  text <- sub("^[[:space:]]+", "", text)
  html_start <- grepl("^<!doctype[[:space:]]+html", text) ||
    grepl("^<html([[:space:]>]|$)", text)
  marker <- any(vapply(
    challenge_html_response_markers,
    function(value) grepl(value, text, fixed = TRUE),
    logical(1)
  ))
  if (html_start && marker) "challenge"
  else if (html_start || marker) "html"
  else "none"
}

network_response_is_challenge_html <- function(path) {
  identical(network_response_html_state(path), "challenge")
}

network_response_is_unexpected_html <- function(path) {
  !identical(network_response_html_state(path), "none")
}

inspect_network_response_content <- function(path, resource_role, url,
                                             logger_fn = NULL) {
  state <- network_response_html_state(path)
  if (identical(state, "none")) return(invisible(path))
  challenge <- identical(state, "challenge")
  if (!is.null(logger_fn)) {
    logger_fn(network_acquisition_log_line(
      resource_role, 0L,
      if (challenge) "challenge_html" else "unexpected_html"
    ))
  }
  message_text <- if (challenge) {
    paste0(
      "External access failure: the ", resource_role,
      " endpoint returned an HTML bot-challenge page instead of the ",
      "expected GEO or NCBI data."
    )
  } else {
    paste0(
      "External access failure: the ", resource_role,
      " endpoint returned an unexpected HTML page instead of the ",
      "expected GEO or NCBI data."
    )
  }
  stop(structure(
    list(
      message = message_text,
      call = NULL,
      resource_role = resource_role,
      url = url,
      http_status = 200L
    ),
    class = c(
      if (challenge) {
        "sop_geo_challenge_html_response"
      } else {
        "sop_geo_unexpected_html_response"
      },
      "sop_geo_external_access_failure",
      "error", "condition"
    )
  ))
}

download_network_file <- function(
    url, destination, resource_role, sleep_fn = Sys.sleep,
    logger_fn = NULL, perform_fn = NULL,
    approved_url_fn = approved_ncbi_geo_url) {
  if (!is.function(approved_url_fn)) {
    stop("Network acquisition approved-URL predicate must be a function.")
  }
  if (file.exists(destination) && !dir.exists(destination) &&
      isTRUE(file.info(destination)$size > 0)) {
    inspect_network_response_content(
      destination, resource_role, url, logger_fn = logger_fn
    )
    if (!is.null(logger_fn)) {
      logger_fn(network_acquisition_log_line(
        resource_role, 0L, "local_reuse"
      ))
    }
    return(destination)
  }
  if (file.exists(destination) && !dir.exists(destination)) unlink(destination)
  dir.create(dirname(destination), recursive = TRUE, showWarnings = FALSE)

  if (is.null(perform_fn)) {
    perform_fn <- function(request_url, part_path, attempt) {
      timeout_seconds <- max(getOption("timeout"), 120)
      request <- httr2::request(request_url)
      request <- httr2::req_timeout(request, timeout_seconds)
      response <- httr2::req_perform(request, path = part_path)
      if (!approved_url_fn(httr2::resp_url(response))) {
        stop("Network acquisition redirected to an unapproved URL.")
      }
      httr2::resp_status(response)
    }
  }
  if (!is.function(perform_fn)) stop("perform_fn must be a function.")

  part_path <- paste0(destination, ".part")
  result <- retry_network_request(
    resource_role = resource_role,
    url = url,
    sleep_fn = sleep_fn,
    logger_fn = logger_fn,
    approved_url_fn = approved_url_fn,
    operation_fn = function(attempt) {
      if (file.exists(part_path)) unlink(part_path)
      completed <- FALSE
      on.exit({
        if (!completed && file.exists(part_path)) unlink(part_path)
      }, add = TRUE)

      status <- suppressWarnings(as.integer(
        perform_fn(url, part_path, attempt)
      ))
      if (length(status) != 1L || is.na(status)) {
        stop("Network performer did not return one HTTP status.")
      }
      if (!status %in% c(200L, 206L)) {
        stop(structure(
          list(
            message = paste0("HTTP ", status, " while downloading resource."),
            call = NULL, status = status, url = url
          ),
          class = c("sop_geo_http_error", "error", "condition")
        ))
      }
      if (!file.exists(part_path) || !isTRUE(file.info(part_path)$size > 0)) {
        stop(structure(
          list(
            message = "Expected non-empty network resource returned zero bytes.",
            call = NULL, url = url
          ),
          class = c(
            "sop_geo_zero_byte_transport", "error", "condition"
          )
        ))
      }
      if (file.exists(destination)) {
        stop("Refusing to overwrite an existing acquisition destination.")
      }
      if (!isTRUE(file.rename(part_path, destination))) {
        stop("Could not atomically publish the downloaded network resource.")
      }
      completed <- TRUE
      output <- destination
      attr(output, "network_http_status") <- status
      output
    }
  )
  destination <- unname(as.character(result)[[1L]])
  inspect_network_response_content(
    destination, resource_role, url, logger_fn = logger_fn
  )
  destination
}

# ============================================================================
# RNA-SEQ EXPECTED-SAMPLE COVERAGE -- SOURCE-SAFE CONTROL PLANE
# ============================================================================
# These helpers use base R only. They are top-level so offline tests can source
# this file and exercise the complete coverage/failure coordination path without
# calling main(), loading Bioconductor packages or accessing GEO/NCBI.

extract_observed_gsm_set <- function(sample_names, stage = "observed") {
  occurrences <- make_gsm_occurrences(
    sample_names, source = "NCBI_standardized_counts", stage = stage
  )
  list(
    occurrences = occurrences,
    canonical = sort(unique(occurrences$canonical_gsm[!is.na(
      occurrences$canonical_gsm
    )]))
  )
}

empty_supplementary_inventory <- function() {
  data.frame(
    raw_url = character(), url = character(), file_name = character(),
    provenance = character(), stringsAsFactors = FALSE
  )
}

geo_series_stub <- function(accession) {
  accession <- toupper(trimws(as.character(accession)))
  if (length(accession) != 1L || is.na(accession) ||
      !grepl("^GSE[0-9]+$", accession)) {
    stop("Supplementary inventory accession must match ^GSE[0-9]+$.")
  }
  digits <- substring(accession, 4L)
  prefix_length <- max(0L, nchar(digits) - 3L)
  paste0(
    "GSE",
    if (prefix_length > 0L) substring(digits, 1L, prefix_length) else "",
    "nnn"
  )
}

geo_full_series_soft_url <- function(accession) {
  accession <- toupper(trimws(as.character(accession)))
  paste0(
    "https://ftp.ncbi.nlm.nih.gov/geo/series/",
    geo_series_stub(accession), "/", accession, "/soft/",
    accession, "_family.soft.gz"
  )
}

geo_series_matrix_directory_url <- function(accession) {
  accession <- toupper(trimws(as.character(accession)))
  paste0(
    "https://ftp.ncbi.nlm.nih.gov/geo/series/",
    geo_series_stub(accession), "/", accession, "/matrix/"
  )
}

geo_supplementary_base_url <- function(accession) {
  accession <- toupper(trimws(as.character(accession)))
  paste0(
    "https://ftp.ncbi.nlm.nih.gov/geo/series/",
    geo_series_stub(accession), "/", accession, "/suppl/"
  )
}

geo_gsm_soft_url <- function(accession) {
  accession <- toupper(trimws(as.character(accession)))
  parsed_accession <- stage1_parse_canonical_gsm(accession)
  if (length(accession) != 1L || is.na(accession) ||
      !parsed_accession$valid) {
    stop("GSM metadata accession must match ^GSM[0-9]+$.")
  }
  paste0(
    "https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?targ=self&acc=",
    accession, "&form=text&view=full"
  )
}

geo_gpl_soft_url <- function(accession) {
  accession <- toupper(trimws(as.character(accession)))
  if (length(accession) != 1L || is.na(accession) ||
      !grepl("^GPL[0-9]+$", accession)) {
    stop("GPL metadata accession must match ^GPL[0-9]+$.")
  }
  paste0(
    "https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?targ=self&acc=",
    accession, "&form=text&view=full"
  )
}

ncbi_geo_download_page_url <- function(accession) {
  accession <- toupper(trimws(as.character(accession)))
  geo_series_stub(accession)
  paste0("https://ncbi.nlm.nih.gov/geo/download/?acc=", accession)
}

ncbi_download_filename <- function(url) {
  if (!is.character(url) || length(url) != 1L || is.na(url) ||
      !grepl("[?&]file=", url)) {
    stop("NCBI download URL does not contain one file parameter.")
  }
  encoded <- sub("^.*[?&]file=([^&]+).*$", "\\1", url, perl = TRUE)
  decoded <- utils::URLdecode(encoded)
  if (!nzchar(decoded) || !identical(decoded, basename(decoded)) ||
      decoded %in% c(".", "..")) {
    stop("NCBI download URL contains an unsafe file parameter.")
  }
  decoded
}

read_geo_directory_listing_once <- function(url) {
  timeout_seconds <- max(getOption("timeout"), 120)
  request <- httr2::request(url)
  request <- httr2::req_timeout(request, timeout_seconds)
  response <- httr2::req_perform(request)
  if (!approved_ncbi_geo_url(httr2::resp_url(response))) {
    stop("GEO directory request redirected to an unapproved URL.")
  }
  document <- xml2::read_html(httr2::resp_body_string(response))
  hrefs <- xml2::xml_text(xml2::xml_find_all(document, "//a/@href"))
  grep("^G", hrefs, value = TRUE)
}

get_gse_download_page_urls_once <- function(accession) {
  timeout_seconds <- 15
  request <- httr2::request(
    "https://ncbi.nlm.nih.gov/geo/download/"
  )
  request <- httr2::req_timeout(request, timeout_seconds)
  request <- httr2::req_url_query(request, acc = accession)
  response <- httr2::req_perform(request)
  if (!approved_ncbi_geo_url(httr2::resp_url(response))) {
    stop("NCBI download-page request redirected to an unapproved URL.")
  }
  document <- rvest::read_html(httr2::resp_body_string(response))
  links <- rvest::html_attr(rvest::html_elements(document, "a"), "href")
  links <- sub(
    "^/geo/", "https://www.ncbi.nlm.nih.gov/geo/", links
  )
  links <- sub("^ftp://", "https://", links)
  class(links) <- c("geoDownloadLinks", class(links))
  links
}

normalize_ncbi_geo_supplementary_url <- function(raw_url, accession) {
  if (!is.character(raw_url) || length(raw_url) != 1L || is.na(raw_url)) {
    return(list(
      valid = FALSE, ignored = FALSE, reason = "missing_url",
      raw_url = NA_character_, url = NA_character_,
      file_name = NA_character_
    ))
  }
  value <- trimws(raw_url)
  if (nchar(value) >= 2L) {
    first <- substring(value, 1L, 1L)
    last <- substring(value, nchar(value), nchar(value))
    if ((first == '"' && last == '"') ||
        (first == "'" && last == "'")) {
      value <- trimws(substring(value, 2L, nchar(value) - 1L))
    }
  }
  if (!nzchar(value) || tolower(value) == "none") {
    return(list(
      valid = FALSE, ignored = TRUE, reason = "empty_or_none",
      raw_url = value, url = NA_character_, file_name = NA_character_
    ))
  }
  if (grepl("[?#]", value)) {
    return(list(
      valid = FALSE, ignored = FALSE, reason = "query_or_fragment_rejected",
      raw_url = value, url = NA_character_, file_name = NA_character_
    ))
  }
  match <- regexec(
    "^(ftp|https)://([^/]+)(/.*)$", value,
    ignore.case = TRUE, perl = TRUE
  )
  fields <- regmatches(value, match)[[1L]]
  if (length(fields) != 4L) {
    return(list(
      valid = FALSE, ignored = FALSE, reason = "unsupported_url_form",
      raw_url = value, url = NA_character_, file_name = NA_character_
    ))
  }
  host <- tolower(fields[[3L]])
  path <- fields[[4L]]
  if (!identical(host, "ftp.ncbi.nlm.nih.gov")) {
    return(list(
      valid = FALSE, ignored = FALSE, reason = "foreign_host_rejected",
      raw_url = value, url = NA_character_, file_name = NA_character_
    ))
  }
  decoded_path <- utils::URLdecode(path)
  if (grepl("[?#]", decoded_path)) {
    return(list(
      valid = FALSE, ignored = FALSE,
      reason = "encoded_query_or_fragment_rejected",
      raw_url = value, url = NA_character_, file_name = NA_character_
    ))
  }
  segments <- strsplit(decoded_path, "/", fixed = TRUE)[[1L]]
  if (any(segments %in% c(".", ".."))) {
    return(list(
      valid = FALSE, ignored = FALSE, reason = "path_traversal_rejected",
      raw_url = value, url = NA_character_, file_name = NA_character_
    ))
  }
  expected_prefix <- sub(
    "^https://ftp\\.ncbi\\.nlm\\.nih\\.gov", "",
    geo_supplementary_base_url(accession)
  )
  if (!startsWith(decoded_path, expected_prefix)) {
    return(list(
      valid = FALSE, ignored = FALSE,
      reason = "cross_accession_or_non_suppl_path_rejected",
      raw_url = value, url = NA_character_, file_name = NA_character_
    ))
  }
  decoded_file_name <- substring(
    decoded_path, nchar(expected_prefix) + 1L
  )
  if (!nzchar(decoded_file_name) || grepl("/", decoded_file_name, fixed = TRUE)) {
    return(list(
      valid = FALSE, ignored = FALSE, reason = "non_file_url_rejected",
      raw_url = value, url = NA_character_, file_name = NA_character_
    ))
  }
  canonical_url <- paste0("https://", host, path)
  list(
    valid = TRUE, ignored = FALSE, reason = "accepted",
    raw_url = value, url = canonical_url,
    file_name = decoded_file_name
  )
}

parse_series_soft_header <- function(lines, expected_series_accession) {
  if (!is.character(lines)) stop("SOFT input must be a character vector.")
  accession <- toupper(trimws(as.character(expected_series_accession)))
  geo_series_stub(accession)

  first_sample <- grep("^\\^SAMPLE[[:space:]]*=", lines)[1L]
  header_end <- if (length(first_sample) && !is.na(first_sample)) {
    first_sample - 1L
  } else {
    length(lines)
  }
  header <- if (header_end > 0L) lines[seq_len(header_end)] else character()
  series_lines <- grep("^\\^SERIES[[:space:]]*=", header, value = TRUE)
  membership <- validate_series_soft_membership_header(
    series_lines, header, accession
  )
  if (length(series_lines) != 1L) {
    stop("Series SOFT header requires exactly one ^SERIES record.")
  }
  if (!identical(membership$series_accession, accession)) {
    stop(
      "SOFT Series accession ", membership$series_accession,
      " does not match requested accession ", accession, "."
    )
  }

  supplementary_lines <- grep(
    "^!Series_supplementary_file[[:space:]]*=",
    header, value = TRUE
  )
  raw_values <- sub(
    "^!Series_supplementary_file[[:space:]]*=[[:space:]]*",
    "", supplementary_lines
  )
  parsed <- lapply(
    raw_values, normalize_ncbi_geo_supplementary_url,
    accession = accession
  )
  audit <- data.frame(
    position = seq_along(raw_values),
    raw_value = raw_values,
    url = vapply(parsed, function(x) x$url, character(1)),
    file_name = vapply(parsed, function(x) x$file_name, character(1)),
    validation_status = vapply(
      parsed,
      function(x) {
        if (isTRUE(x$valid)) "accepted" else if (isTRUE(x$ignored)) {
          "ignored"
        } else {
          "rejected"
        }
      },
      character(1)
    ),
    reason = vapply(parsed, `[[`, character(1), "reason"),
    stringsAsFactors = FALSE
  )
  accepted <- which(vapply(parsed, `[[`, logical(1), "valid"))
  inventory <- if (length(accepted)) {
    data.frame(
      raw_url = vapply(parsed[accepted], `[[`, character(1), "raw_url"),
      url = vapply(parsed[accepted], `[[`, character(1), "url"),
      file_name = vapply(parsed[accepted], `[[`, character(1), "file_name"),
      provenance = rep("series_soft", length(accepted)),
      stringsAsFactors = FALSE
    )
  } else {
    empty_supplementary_inventory()
  }
  if (nrow(inventory)) {
    duplicate <- duplicated(inventory$url)
    if (any(duplicate)) {
      duplicate_positions <- accepted[duplicate]
      audit$validation_status[duplicate_positions] <- "accepted_duplicate"
      audit$reason[duplicate_positions] <- "duplicate_url_deduplicated"
      inventory <- inventory[!duplicate, , drop = FALSE]
      rownames(inventory) <- NULL
    }
  }

  list(
    accession = accession,
    membership = membership,
    inventory = inventory,
    audit = audit,
    inventory_status = if (nrow(inventory)) "available" else "not_available",
    candidate_count = nrow(inventory)
  )
}

read_series_soft_header <- function(
    path, expected_series_accession,
    connection_factory_fn = function(x) {
      if (grepl("\\.gz$", x, ignore.case = TRUE)) {
        gzfile(x, open = "rt")
      } else {
        file(x, open = "rt")
      }
    },
    read_lines_fn = readLines, chunk_size = 10000L) {
  if (!is.function(connection_factory_fn) || !is.function(read_lines_fn)) {
    stop("SOFT header-reader dependencies must be functions.")
  }
  con <- connection_factory_fn(path)
  on.exit(try(close(con), silent = TRUE), add = TRUE)
  header <- character()
  repeat {
    chunk <- read_lines_fn(con, n = chunk_size, warn = FALSE)
    if (!length(chunk)) break
    first_sample <- grep("^\\^SAMPLE[[:space:]]*=", chunk)[1L]
    if (length(first_sample) && !is.na(first_sample)) {
      if (first_sample > 1L) {
        header <- c(header, chunk[seq_len(first_sample - 1L)])
      }
      break
    }
    header <- c(header, chunk)
  }
  parse_series_soft_header(header, expected_series_accession)
}

build_series_soft_inventory_report <- function(
    soft_header_result, selected_candidate = NA_character_) {
  if (!is.list(soft_header_result) ||
      !is.data.frame(soft_header_result$audit)) {
    stop("Supplementary inventory report requires a Series SOFT header result.")
  }
  selected_candidate <- as.character(selected_candidate)
  selected_candidate <- unique(selected_candidate[
    !is.na(selected_candidate) & nzchar(selected_candidate)
  ])
  summary <- data.frame(
    record_type = "summary",
    inventory_source = "Series_SOFT",
    candidate_count = as.integer(soft_header_result$candidate_count),
    file_name = NA_character_,
    url = NA_character_,
    validation_status = soft_header_result$inventory_status,
    selected = FALSE,
    reason = switch(
      soft_header_result$inventory_status,
      available = "Series SOFT lists one or more accepted supplementary files.",
      not_available = "Series SOFT lists no accepted supplementary files.",
      not_requested_confirmed_microarray = paste0(
        "Series SOFT was not requested because the Series Matrix provided ",
        "high-confidence microarray evidence without RNA-seq evidence."
      ),
      access_failed = "Series SOFT could not be accessed.",
      parse_failed = "Series SOFT header could not be parsed.",
      "Series SOFT inventory status was not recognized."
    ),
    stringsAsFactors = FALSE
  )
  audit <- soft_header_result$audit
  if (!nrow(audit)) return(summary)
  candidates <- data.frame(
    record_type = "candidate",
    inventory_source = "Series_SOFT",
    candidate_count = rep(
      as.integer(soft_header_result$candidate_count), nrow(audit)
    ),
    file_name = audit$file_name,
    url = audit$url,
    validation_status = audit$validation_status,
    selected = !is.na(audit$file_name) &
      audit$file_name %in% selected_candidate &
      audit$validation_status == "accepted",
    reason = audit$reason,
    stringsAsFactors = FALSE
  )
  rbind(summary, candidates)
}

read_series_soft_sample_metadata <- function(
    path, expected_gsm,
    get_geo_fn = function(filename) GEOquery::getGEO(filename = filename),
    gsm_list_fn = function(x) GEOquery::GSMList(x),
    meta_fn = function(x) GEOquery::Meta(x)) {
  dependencies <- list(get_geo_fn, gsm_list_fn, meta_fn)
  if (!all(vapply(dependencies, is.function, logical(1)))) {
    stop("Series SOFT metadata-reader dependencies must be functions.")
  }
  if (!is.list(expected_gsm) || !is.data.frame(expected_gsm$occurrences) ||
      !length(expected_gsm$canonical)) {
    stop("A valid authoritative Series SOFT roster is required.")
  }

  series_object <- get_geo_fn(path)
  gsm_objects <- gsm_list_fn(series_object)
  if (!is.list(gsm_objects) || is.null(names(gsm_objects))) {
    stop("Complete Series SOFT parsing did not return a named GSM list.")
  }
  object_names <- toupper(as.character(names(gsm_objects)))
  observed_occurrences <- make_gsm_occurrences(
    object_names, source = "Series_SOFT_GSMList",
    stage = "series_soft_sample_metadata"
  )
  observed_gsm <- list(
    role = "observed", source = "Series_SOFT_GSMList",
    occurrences = observed_occurrences,
    canonical = sort(unique(observed_occurrences$canonical_gsm[
      !is.na(observed_occurrences$canonical_gsm)
    ]))
  )
  coverage <- audit_expected_sample_coverage(
    expected_gsm, observed_gsm, gate = "series_soft_sample_metadata"
  )
  if (!isTRUE(coverage$valid)) {
    stop(
      "Parsed Series SOFT GSM objects do not match the authoritative roster: ",
      "expected=", coverage$summary$n_expected,
      ", observed=", coverage$summary$n_observed,
      ", matched=", coverage$summary$n_matched,
      ", missing=", coverage$summary$n_missing,
      ", unexpected=", coverage$summary$n_unexpected, "."
    )
  }

  roster_order <- expected_gsm$occurrences$canonical_gsm
  roster_order <- roster_order[!is.na(roster_order)]
  object_index <- match(roster_order, object_names)
  if (anyNA(object_index)) {
    stop("Series SOFT GSM objects could not be ordered by authoritative roster.")
  }
  metadata_lists <- lapply(object_index, function(i) meta_fn(gsm_objects[[i]]))
  if (!all(vapply(metadata_lists, is.list, logical(1)))) {
    stop("One or more Series SOFT GSM metadata payloads were not lists.")
  }
  metadata_fields <- unique(unlist(
    lapply(metadata_lists, names), use.names = FALSE
  ))
  metadata_fields <- metadata_fields[
    !is.na(metadata_fields) & nzchar(metadata_fields)
  ]
  if (!length(metadata_fields)) {
    stop("Series SOFT GSM records contained no sample metadata fields.")
  }
  collapse_metadata_value <- function(value) {
    values <- tryCatch(
      trimws(as.character(unlist(value, use.names = FALSE))),
      error = function(e) character()
    )
    values <- values[!is.na(values) & nzchar(values)]
    if (!length(values)) NA_character_ else paste(values, collapse = " | ")
  }
  metadata <- as.data.frame(
    matrix(
      NA_character_, nrow = length(roster_order),
      ncol = length(metadata_fields),
      dimnames = list(roster_order, metadata_fields)
    ),
    stringsAsFactors = FALSE, check.names = FALSE
  )
  for (i in seq_along(metadata_lists)) {
    fields <- intersect(names(metadata_lists[[i]]), metadata_fields)
    for (field in fields) {
      metadata[i, field] <- collapse_metadata_value(
        metadata_lists[[i]][[field]]
      )
    }
  }
  normalized_fields <- gsub("[^a-z0-9]", "", tolower(colnames(metadata)))
  accession_column <- which(normalized_fields == "geoaccession")
  if (length(accession_column) > 1L) {
    stop("Series SOFT metadata contains multiple geo_accession fields.")
  }
  if (length(accession_column) == 1L) {
    recorded_accession <- toupper(trimws(metadata[[accession_column]]))
    if (!identical(recorded_accession, roster_order)) {
      stop("Series SOFT sample metadata geo_accession values conflict with the authoritative roster.")
    }
    colnames(metadata)[accession_column] <- "geo_accession"
  } else {
    metadata$geo_accession <- roster_order
  }
  rownames(metadata) <- roster_order
  list(
    metadata = metadata,
    coverage_audit = coverage,
    object_type = paste(class(series_object), collapse = "/")
  )
}


build_series_soft_assay_roster_report <- function(roster_result) {
  if (!is.list(roster_result) || !is.data.frame(roster_result$audit) ||
      is.null(roster_result$summary)) {
    stop("Series SOFT assay-roster report requires a classifier result.")
  }
  summary_values <- roster_result$summary
  summary <- build_coverage_probe_failure_report(
    roster_result$status, roster_result$detail
  )
  summary$record_type <- "roster_summary"
  summary$gate <- "series_soft_assay_roster"
  summary$side <- "full_series"
  summary$valid <- as.character(roster_result$valid)
  summary$n_expected <- summary_values$full_series_samples
  summary$n_observed <- nrow(roster_result$audit)
  summary$n_matched <- summary_values$eligible_expression_samples
  summary$n_unexpected <- summary_values$unresolved_samples
  summary$n_duplicate_expected <- 0L
  summary$n_duplicate_observed <- 0L
  summary$n_unparseable_expected <- 0L
  summary$n_unparseable_observed <- 0L
  summary$unexpected_gsm <- paste(
    roster_result$unresolved_roster$canonical, collapse = ";"
  )
  audit <- roster_result$audit
  occurrences <- summary[rep(1L, nrow(audit)), , drop = FALSE]
  occurrences$record_type <- "assay_roster"
  occurrences$category <- audit$status
  occurrences$position <- seq_len(nrow(audit))
  occurrences$raw_value <- audit$geo_accession
  occurrences$canonical_gsm <- audit$geo_accession
  occurrences$detail <- paste0(
    "platform=", ifelse(
      is.na(audit$platform_id), "not_recorded", audit$platform_id
    ),
    "; conflict=", audit$conflict,
    "; evidence=", audit$direct_evidence,
    "; ", audit$detail
  )
  occurrences$valid <- as.character(audit$status != "unresolved")
  occurrences$status <- audit$status
  summary_fields <- c(
    "n_expected", "n_observed", "n_matched", "n_missing", "n_unexpected",
    "n_duplicate_expected", "n_duplicate_observed",
    "n_unparseable_expected", "n_unparseable_observed", "missing_gsm",
    "unexpected_gsm", "duplicate_expected_gsm", "duplicate_observed_gsm"
  )
  occurrences[, summary_fields] <- NA
  rbind(summary, occurrences)
}

extract_gsematrix_gsm_set <- function(metadata_by_matrix) {
  if (is.null(metadata_by_matrix)) metadata_by_matrix <- list()
  if (!is.list(metadata_by_matrix)) {
    stop("metadata_by_matrix must be a list of data frames.")
  }
  rows <- list()
  add_values <- function(values, matrix_index, field) {
    if (!length(values)) return(invisible(NULL))
    occurrence <- make_gsm_occurrences(
      values, source = paste0("GSEMatrix_", matrix_index),
      stage = "cross_check"
    )
    occurrence$matrix_index <- matrix_index
    occurrence$metadata_field <- field
    rows[[length(rows) + 1L]] <<- occurrence
    invisible(NULL)
  }
  for (i in seq_along(metadata_by_matrix)) {
    metadata <- metadata_by_matrix[[i]]
    if (is.null(metadata)) next
    metadata <- as.data.frame(metadata, stringsAsFactors = FALSE)
    if (!is.null(rownames(metadata)) &&
        !identical(rownames(metadata), as.character(seq_len(nrow(metadata))))) {
      add_values(rownames(metadata), i, "rownames")
    }
    normalized_names <- gsub(
      "[^a-z0-9]", "", tolower(colnames(metadata))
    )
    accession_columns <- which(normalized_names %in% c(
      "geoaccession", "geoaccessionch1", "gsm", "sampleaccession"
    ))
    for (j in accession_columns) {
      add_values(metadata[[j]], i, colnames(metadata)[[j]])
    }
  }
  if (!length(rows)) {
    return(list(
      occurrences = data.frame(
        source = character(), stage = character(), position = integer(),
        raw_value = character(), canonical_gsm = character(),
        parse_status = character(), matrix_index = integer(),
        metadata_field = character(), stringsAsFactors = FALSE
      ),
      canonical = character()
    ))
  }
  occurrences <- do.call(rbind, rows)
  rownames(occurrences) <- NULL
  list(
    occurrences = occurrences,
    canonical = sort(unique(occurrences$canonical_gsm[
      !is.na(occurrences$canonical_gsm)
    ]))
  )
}

build_gsematrix_roster_crosscheck_report <- function(expected_gsm,
                                                     gsematrix_gsm) {
  expected <- expected_gsm$canonical
  observed <- gsematrix_gsm$canonical
  occurrences <- gsematrix_gsm$occurrences
  if (!nrow(occurrences)) {
    return(data.frame(
      record_type = "summary", matrix_index = NA_integer_,
      metadata_field = NA_character_, position = NA_integer_,
      raw_value = NA_character_, canonical_gsm = NA_character_,
      parse_status = NA_character_, membership_status = "not_available",
      n_authoritative = length(expected), n_crosscheck_unique = 0L,
      missing_from_crosscheck = paste(expected, collapse = ";"),
      unexpected_in_crosscheck = "", stringsAsFactors = FALSE
    ))
  }
  occurrences$record_type <- "occurrence"
  occurrences$membership_status <- ifelse(
    is.na(occurrences$canonical_gsm), "unparseable_crosscheck",
    ifelse(occurrences$canonical_gsm %in% expected, "matched_crosscheck",
           "unexpected_crosscheck")
  )
  occurrences$n_authoritative <- NA_integer_
  occurrences$n_crosscheck_unique <- NA_integer_
  occurrences$missing_from_crosscheck <- NA_character_
  occurrences$unexpected_in_crosscheck <- NA_character_
  occurrence_report <- occurrences[c(
    "record_type", "matrix_index", "metadata_field", "position",
    "raw_value", "canonical_gsm", "parse_status", "membership_status",
    "n_authoritative", "n_crosscheck_unique", "missing_from_crosscheck",
    "unexpected_in_crosscheck"
  )]
  summary <- data.frame(
    record_type = "summary", matrix_index = NA_integer_,
    metadata_field = NA_character_, position = NA_integer_,
    raw_value = NA_character_, canonical_gsm = NA_character_,
    parse_status = NA_character_,
    membership_status = if (setequal(expected, observed)) "consistent" else
      "different_non_authoritative_crosscheck",
    n_authoritative = length(expected), n_crosscheck_unique = length(observed),
    missing_from_crosscheck = paste(sort(setdiff(expected, observed)), collapse = ";"),
    unexpected_in_crosscheck = paste(sort(setdiff(observed, expected)), collapse = ";"),
    stringsAsFactors = FALSE
  )
  rbind(summary, occurrence_report)
}

split_tsv_header_preserving_empty <- function(header_line) {
  if (!is.character(header_line) || length(header_line) != 1L ||
      is.na(header_line)) {
    stop("The raw-count header must be exactly one character line.")
  }
  tab_count <- nchar(header_line, type = "bytes") -
    nchar(gsub("\t", "", header_line, fixed = TRUE), type = "bytes")
  fields <- strsplit(header_line, "\t", fixed = TRUE)[[1L]]
  required_fields <- tab_count + 1L
  if (length(fields) < required_fields) {
    fields <- c(fields, rep("", required_fields - length(fields)))
  }
  fields
}

parse_ncbi_standardized_count_header <- function(header_line) {
  fields <- split_tsv_header_preserving_empty(header_line)
  gene_id_column <- if (length(fields)) fields[[1L]] else NA_character_
  sample_names <- if (length(fields) > 1L) fields[-1L] else character()
  observed <- extract_observed_gsm_set(sample_names, stage = "gate1_header")
  duplicate_observed <- anyDuplicated(observed$canonical[!is.na(
    observed$canonical
  )]) > 0L || anyDuplicated(observed$occurrences$canonical_gsm[
    !is.na(observed$occurrences$canonical_gsm)
  ]) > 0L
  valid <- length(fields) >= 2L && !is.na(gene_id_column) &&
    nzchar(gene_id_column) &&
    all(observed$occurrences$parse_status == "parsed") &&
    !duplicate_observed
  reasons <- character()
  if (length(fields) < 2L) reasons <- c(reasons, "no sample columns")
  if (is.na(gene_id_column) || !nzchar(gene_id_column)) {
    reasons <- c(reasons, "empty first-position gene-ID column")
  }
  if (any(observed$occurrences$parse_status == "unparseable")) {
    reasons <- c(reasons, "every column after the gene-ID column must be a strict GSM")
  }
  if (duplicate_observed) reasons <- c(reasons, "duplicate GSM header")
  list(
    valid = valid,
    status = if (valid) "accepted" else "incomplete_expected_sample_coverage",
    detail = if (valid) "Standardized raw-count header schema is valid." else
      paste(unique(reasons), collapse = " | "),
    gene_id_column = gene_id_column,
    fields = fields,
    observed = observed
  )
}

read_ncbi_standardized_count_header <- function(raw_count_url,
                                                connection_factory_fn = function(x) {
                                                  if (grepl(
                                                    "^https://", x,
                                                    ignore.case = TRUE
                                                  )) {
                                                    gzcon(url(x, open = "rb"))
                                                  } else if (grepl(
                                                    "[.]gz$", x,
                                                    ignore.case = TRUE
                                                  )) {
                                                    gzfile(x, open = "rt")
                                                  } else {
                                                    file(x, open = "rt")
                                                  }
                                                },
                                                read_lines_fn = readLines) {
  if (!is.function(connection_factory_fn) || !is.function(read_lines_fn)) {
    stop("Raw-count header reader dependencies must be functions.")
  }
  con <- connection_factory_fn(raw_count_url)
  on.exit(try(close(con), silent = TRUE), add = TRUE)
  header <- read_lines_fn(con, n = 1L, warn = FALSE)
  if (length(header) != 1L) stop("The standardized raw-count file has no header line.")
  header[[1L]]
}

audit_expected_sample_coverage <- function(expected_gsm, observed_gsm,
                                           gate = "coverage") {
  expected_occ <- expected_gsm$occurrences
  observed_occ <- observed_gsm$occurrences
  expected_values <- expected_occ$canonical_gsm[!is.na(expected_occ$canonical_gsm)]
  observed_values <- observed_occ$canonical_gsm[!is.na(observed_occ$canonical_gsm)]
  expected_unique <- sort(unique(expected_values))
  observed_unique <- sort(unique(observed_values))
  expected_counts <- table(expected_values)
  observed_counts <- table(observed_values)
  duplicate_expected <- sort(names(expected_counts)[expected_counts > 1L])
  duplicate_observed <- sort(names(observed_counts)[observed_counts > 1L])
  missing <- sort(setdiff(expected_unique, observed_unique))
  unexpected <- sort(setdiff(observed_unique, expected_unique))
  matched <- sort(intersect(expected_unique, observed_unique))
  n_unparseable_expected <- sum(expected_occ$parse_status == "unparseable")
  n_unparseable_observed <- sum(observed_occ$parse_status == "unparseable")
  valid <- length(expected_unique) > 0L &&
    !length(missing) && !length(unexpected) &&
    !length(duplicate_expected) && !length(duplicate_observed) &&
    n_unparseable_expected == 0L && n_unparseable_observed == 0L
  list(
    gate = gate,
    valid = valid,
    status = if (valid) "accepted" else "incomplete_expected_sample_coverage",
    expected = expected_gsm,
    observed = observed_gsm,
    matched = matched,
    missing = missing,
    unexpected = unexpected,
    duplicate_expected = duplicate_expected,
    duplicate_observed = duplicate_observed,
    summary = list(
      valid = valid,
      status = if (valid) "accepted" else "incomplete_expected_sample_coverage",
      n_expected = nrow(expected_occ),
      n_observed = nrow(observed_occ),
      n_matched = length(matched),
      n_missing = length(missing),
      n_unexpected = length(unexpected),
      n_duplicate_expected = length(duplicate_expected),
      n_duplicate_observed = length(duplicate_observed),
      n_unparseable_expected = n_unparseable_expected,
      n_unparseable_observed = n_unparseable_observed,
      missing_gsm = paste(missing, collapse = ";"),
      unexpected_gsm = paste(unexpected, collapse = ";"),
      duplicate_expected_gsm = paste(duplicate_expected, collapse = ";"),
      duplicate_observed_gsm = paste(duplicate_observed, collapse = ";")
    )
  )
}

audit_mapped_expected_sample_coverage <- function(
    expected_gsm, mapping, gate = "mapped_expression_columns") {
  required <- c("expression_column", "geo_accession")
  if (!is.data.frame(mapping) ||
      !all(required %in% colnames(mapping))) {
    stop("Mapped coverage requires expression_column and geo_accession fields.")
  }
  canonical <- toupper(trimws(as.character(mapping$geo_accession)))
  parsed_canonical <- stage1_parse_canonical_gsm(canonical)
  parseable <- parsed_canonical$valid
  canonical[parseable] <- parsed_canonical$canonical[parseable]
  canonical[!parseable] <- NA_character_
  occurrences <- data.frame(
    source = rep("mapped_supplementary_expression", nrow(mapping)),
    stage = rep(gate, nrow(mapping)),
    position = seq_len(nrow(mapping)),
    raw_value = as.character(mapping$expression_column),
    canonical_gsm = canonical,
    parse_status = ifelse(parseable, "parsed", "unparseable"),
    stringsAsFactors = FALSE
  )
  observed <- list(
    occurrences = occurrences,
    canonical = sort(unique(canonical[!is.na(canonical)]))
  )
  audit_expected_sample_coverage(expected_gsm, observed, gate = gate)
}

build_series_membership_failure_audit <- function(series_membership) {
  occurrences <- series_membership$occurrences
  if (!is.data.frame(occurrences)) {
    occurrences <- make_gsm_occurrences(
      character(), "Series_SOFT_header", "expected"
    )
  }
  expected <- list(
    occurrences = occurrences,
    canonical = sort(unique(occurrences$canonical_gsm[
      !is.na(occurrences$canonical_gsm)
    ]))
  )
  observed <- extract_observed_gsm_set(character(), stage = "not_probed")
  audit <- audit_expected_sample_coverage(
    expected, observed, gate = "authoritative_series_roster"
  )
  audit$status <- "coverage_probe_failed"
  audit$summary$status <- "coverage_probe_failed"
  audit$detail <- series_membership$detail
  audit
}

build_expected_sample_coverage_report <- function(audit) {
  summary_values <- audit$summary
  summary <- data.frame(
    record_type = "summary", gate = audit$gate, side = NA_character_,
    category = NA_character_, position = NA_integer_, raw_value = NA_character_,
    canonical_gsm = NA_character_,
    gene_id_column = if (is.null(audit$gene_id_column)) {
      NA_character_
    } else audit$gene_id_column,
    detail = if (is.null(audit$detail)) NA_character_ else audit$detail,
    valid = as.character(summary_values$valid),
    status = summary_values$status,
    n_expected = summary_values$n_expected,
    n_observed = summary_values$n_observed,
    n_matched = summary_values$n_matched,
    n_missing = summary_values$n_missing,
    n_unexpected = summary_values$n_unexpected,
    n_duplicate_expected = summary_values$n_duplicate_expected,
    n_duplicate_observed = summary_values$n_duplicate_observed,
    n_unparseable_expected = summary_values$n_unparseable_expected,
    n_unparseable_observed = summary_values$n_unparseable_observed,
    missing_gsm = summary_values$missing_gsm,
    unexpected_gsm = summary_values$unexpected_gsm,
    duplicate_expected_gsm = summary_values$duplicate_expected_gsm,
    duplicate_observed_gsm = summary_values$duplicate_observed_gsm,
    stringsAsFactors = FALSE
  )
  occurrence_rows <- function(occurrences, side) {
    if (!nrow(occurrences)) return(NULL)
    canonical <- occurrences$canonical_gsm
    duplicate_ids <- if (identical(side, "expected")) {
      audit$duplicate_expected
    } else {
      audit$duplicate_observed
    }
    category <- ifelse(
      is.na(canonical), paste0("unparseable_", side),
      ifelse(
        canonical %in% duplicate_ids, paste0("duplicate_", side),
        ifelse(
          identical(side, "expected") & canonical %in% audit$missing,
          "missing_from_source",
          ifelse(
            identical(side, "observed") & canonical %in% audit$unexpected,
            "unexpected_in_source", "matched"
          )
        )
      )
    )
    data.frame(
      record_type = "occurrence", gate = audit$gate, side = side,
      category = category, position = occurrences$position,
      raw_value = occurrences$raw_value, canonical_gsm = canonical,
      gene_id_column = NA_character_,
      detail = NA_character_,
      valid = NA_character_, status = NA_character_,
      n_expected = NA_integer_, n_observed = NA_integer_,
      n_matched = NA_integer_, n_missing = NA_integer_,
      n_unexpected = NA_integer_, n_duplicate_expected = NA_integer_,
      n_duplicate_observed = NA_integer_, n_unparseable_expected = NA_integer_,
      n_unparseable_observed = NA_integer_, missing_gsm = NA_character_,
      unexpected_gsm = NA_character_, duplicate_expected_gsm = NA_character_,
      duplicate_observed_gsm = NA_character_, stringsAsFactors = FALSE
    )
  }
  rows <- Filter(Negate(is.null), list(
    summary,
    occurrence_rows(audit$expected$occurrences, "expected"),
    occurrence_rows(audit$observed$occurrences, "observed")
  ))
  report <- do.call(rbind, rows)
  rownames(report) <- NULL
  report
}

combine_expected_sample_coverage_reports <- function(
    audits, additional_reports = list()) {
  if (!is.list(audits) || !is.list(additional_reports)) {
    stop("Coverage reports require audit and additional-report lists.")
  }
  reports <- c(
    additional_reports,
    lapply(audits, build_expected_sample_coverage_report)
  )
  reports <- Filter(
    function(x) is.data.frame(x) && nrow(x) > 0L, reports
  )
  if (!length(reports)) return(data.frame())
  expected_columns <- colnames(reports[[1L]])
  if (any(vapply(
    reports,
    function(x) !identical(colnames(x), expected_columns),
    logical(1)
  ))) {
    stop("Coverage report columns are inconsistent.")
  }
  report <- do.call(rbind, reports)
  rownames(report) <- NULL
  report
}

build_coverage_probe_failure_report <- function(status, detail) {
  data.frame(
    record_type = "summary", gate = "coverage_probe", side = NA_character_,
    category = NA_character_, position = NA_integer_, raw_value = NA_character_,
    canonical_gsm = NA_character_, gene_id_column = NA_character_,
    detail = detail, valid = "FALSE", status = status,
    n_expected = NA_integer_, n_observed = NA_integer_,
    n_matched = NA_integer_, n_missing = NA_integer_,
    n_unexpected = NA_integer_, n_duplicate_expected = NA_integer_,
    n_duplicate_observed = NA_integer_, n_unparseable_expected = NA_integer_,
    n_unparseable_observed = NA_integer_, missing_gsm = NA_character_,
    unexpected_gsm = NA_character_, duplicate_expected_gsm = NA_character_,
    duplicate_observed_gsm = NA_character_, stringsAsFactors = FALSE
  )
}

make_route_result <- function(outcome, status, detail = "", selected = FALSE,
                              source = NULL, source_name = NULL,
                              expr = NULL, sample_metadata = NULL,
                              feature_annotation = NULL, platform_id = NA_character_,
                              object_type = NA_character_, assay_name = NA_character_,
                              ncbi_object = NULL, ncbi_payload = NULL,
                              coverage_audits = list(), study_class = NULL,
                              scale_authoritative_text = "",
                              scale_candidate_specific = FALSE,
                              validated_scale_id = NA_character_,
                              multi_unit_payload = NULL,
                              mapping_fact = NULL,
                              parsed_candidate = NULL,
                              integrity_fact = NULL,
                              scale_evidence_bundle = NULL,
                              scale_fact = NULL,
                              candidate_assessment = NULL,
                              aggregate_consistency_fact = NULL,
                              route_source_resolution_fact = NULL,
                              owner_a_resolution_contexts = list(),
                              owner_b_resolution_contexts = list(),
                              source_identity_records = NULL,
                              identity_projection_mapping = data.frame(),
                              identity_projection_candidates = data.frame(),
                              identity_equivalent_alternatives = data.frame()) {
  list(
    outcome = outcome, status = status, detail = detail,
    selected = isTRUE(selected), source = source, source_name = source_name,
    expr = expr, sample_metadata = sample_metadata,
    feature_annotation = feature_annotation, platform_id = platform_id,
    object_type = object_type, assay_name = assay_name,
    ncbi_object = ncbi_object, ncbi_payload = ncbi_payload,
    coverage_audits = coverage_audits, study_class = study_class,
    scale_authoritative_text = scale_authoritative_text,
    scale_candidate_specific = isTRUE(scale_candidate_specific),
    validated_scale_id = validated_scale_id,
    multi_unit_payload = multi_unit_payload,
    mapping_fact = mapping_fact,
    parsed_candidate = parsed_candidate,
    integrity_fact = integrity_fact,
    scale_evidence_bundle = scale_evidence_bundle,
    scale_fact = scale_fact,
    candidate_assessment = candidate_assessment,
    aggregate_consistency_fact = aggregate_consistency_fact,
    route_source_resolution_fact = route_source_resolution_fact,
    owner_a_resolution_contexts = owner_a_resolution_contexts,
    owner_b_resolution_contexts = owner_b_resolution_contexts,
    source_identity_records = source_identity_records,
    identity_projection_mapping = identity_projection_mapping,
    identity_projection_candidates = identity_projection_candidates,
    identity_equivalent_alternatives = identity_equivalent_alternatives
  )
}

route_source_ordering_context <- function() {
  list(
    collation_engine = "R_order", lc_collate = Sys.getlocale("LC_COLLATE"),
    order_method = "auto", na_last = TRUE, decreasing = FALSE,
    separator_hex = "1C"
  )
}

new_route_observation <- function(observation_id, route, evidence_stage,
                                  evidence_outcome, status_code, detail = "") {
  row <- data.frame(
    observation_id = observation_id, route = route,
    evidence_stage = evidence_stage, evidence_outcome = evidence_outcome,
    status_code = status_code, detail = detail, stringsAsFactors = FALSE
  )
  sha256_raw <- getExportedValue("openssl", "sha256")
  row$evidence_digest <- paste0(sha256_raw(serialize(
    as.list(row[1L, , drop = FALSE]), connection = NULL,
    ascii = FALSE, version = 3
  )))
  row
}

empty_source_identity_records <- function() {
  data.frame(
    selection_scope_id = character(), unit_ordinal = integer(),
    unit_id = character(), member_identity = character(),
    candidate_identity = character(), source_url = character(),
    archive_member_path = character(), source_sha256 = character(),
    inventory_provenance = character(), stringsAsFactors = FALSE
  )
}

empty_route_evaluation_history <- function() {
  data.frame(
    sequence = integer(), phase = character(), action = character(),
    authorized_route = character(), finalization_authorized = logical(),
    directive_digest = character(), input_digest = character(),
    policy_digest = character(), stringsAsFactors = FALSE
  )
}

append_route_evaluation_history <- function(history, directive) {
  rbind(history, data.frame(
    sequence = as.integer(directive$directive_sequence),
    phase = directive$phase, action = directive$action,
    authorized_route = directive$authorized_route,
    finalization_authorized = directive$finalization_authorized,
    directive_digest = directive$directive_digest,
    input_digest = directive$input_digest,
    policy_digest = directive$policy_digest,
    stringsAsFactors = FALSE
  ))
}

execute_route_source_evaluation_directive <- function(directive, callbacks) {
  if (!is.list(directive) || !is.list(callbacks)) {
    stop("Route/source dispatcher requires a validated directive and callbacks.")
  }
  action <- directive$action
  if (identical(action, "FINALIZE")) return(invisible(NULL))
  callback <- callbacks[[action]]
  if (!is.function(callback)) {
    stop("Validated route/source directive names no available callback: ", action)
  }
  callback()
}

bind_owner_a_resolution_context <- function(
    binding_id, assessment_fact, parsed_candidate, mapping_fact,
    integrity_fact, scale_fact, scale_evidence_bundle, route_evidence) {
  list(
    binding_id = binding_id,
    candidate_identity = assessment_fact$candidate_identity,
    context_identity = assessment_fact$context_identity,
    route = assessment_fact$route,
    assessment_fact = assessment_fact,
    parsed_candidate = parsed_candidate, mapping_fact = mapping_fact,
    integrity_fact = integrity_fact, scale_fact = scale_fact,
    scale_evidence_bundle = scale_evidence_bundle,
    route_evidence = route_evidence
  )
}

bind_owner_b_resolution_context <- function(
    binding_id, aggregate_consistency_fact, member_assessment_binding_ids,
    aggregate_evidence) {
  list(
    binding_id = binding_id,
    scope_identity = aggregate_consistency_fact$scope_identity,
    scope_kind = aggregate_consistency_fact$scope_kind,
    route = aggregate_consistency_fact$route,
    aggregate_consistency_fact = aggregate_consistency_fact,
    member_assessment_binding_ids = member_assessment_binding_ids,
    aggregate_evidence = aggregate_evidence
  )
}

project_route_source_decisions <- function(
    route_source_resolution_fact, inventory_source, candidate_count,
    inventory_status) {
  if (!is.list(route_source_resolution_fact) ||
      !is.data.frame(route_source_resolution_fact$route_decisions) ||
      !is.data.frame(route_source_resolution_fact$selected_sources) ||
      !all(c(
        "priority", "route", "availability", "evaluated",
        "decision_status", "selected", "reason"
      ) %in% colnames(route_source_resolution_fact$route_decisions))) {
    stop("Source-decision projection requires one Owner C final fact.")
  }
  decisions <- route_source_resolution_fact$route_decisions
  if (!nrow(decisions) || anyDuplicated(decisions$route) ||
      anyDuplicated(decisions$priority) ||
      !identical(decisions$priority, seq_len(nrow(decisions)))) {
    stop("Owner C route decisions are missing, duplicated or out of order.")
  }
  scalar_context <- function(value, field, integer = FALSE) {
    if (!length(value) || is.null(value) || is.na(value[[1L]])) {
      return(if (integer) NA_integer_ else NA_character_)
    }
    if (length(value) != 1L) {
      stop("Source-decision context requires one ", field, " value.")
    }
    if (integer) {
      value <- suppressWarnings(as.integer(value))
      if (is.na(value) || value < 0L) {
        stop("Source-decision candidate count is invalid.")
      }
      return(value)
    }
    value <- as.character(value)
    if (!nzchar(trimws(value))) return(NA_character_)
    value
  }
  selected_provenance <- NA_character_
  if (nrow(route_source_resolution_fact$selected_sources) &&
      "inventory_provenance" %in%
        colnames(route_source_resolution_fact$selected_sources)) {
    values <- as.character(
      route_source_resolution_fact$selected_sources$inventory_provenance
    )
    if (length(values) && !anyNA(values) && all(nzchar(values)) &&
        length(unique(values)) == 1L) {
      selected_provenance <- values[[1L]]
    }
  }
  selected_route <- route_source_resolution_fact$selected_route
  provenance <- rep(NA_character_, nrow(decisions))
  if (length(selected_route) == 1L && !is.na(selected_route)) {
    selected_row <- decisions$route == selected_route
    if (sum(selected_row) != 1L ||
        !isTRUE(decisions$selected[selected_row][[1L]])) {
      stop("Owner C selected route does not match its route-decision row.")
    }
    provenance[selected_row] <- selected_provenance
  } else if (any(decisions$selected)) {
    stop("Owner C route decisions select a route without a top-level route.")
  }
  data.frame(
    priority = decisions$priority,
    source = decisions$route,
    available = decisions$availability,
    attempted = decisions$evaluated,
    status = decisions$decision_status,
    selected = decisions$selected,
    detail = decisions$reason,
    inventory_source = rep(
      scalar_context(inventory_source, "inventory source"), nrow(decisions)
    ),
    supplementary_candidate_count = rep(
      scalar_context(candidate_count, "candidate count", integer = TRUE),
      nrow(decisions)
    ),
    inventory_status = rep(
      scalar_context(inventory_status, "inventory status"), nrow(decisions)
    ),
    selected_candidate_provenance = provenance,
    stringsAsFactors = FALSE
  )
}

validate_keep_source_files <- function(value = KEEP_SOURCE_FILES) {
  if (!is.logical(value) || length(value) != 1L || !isTRUE(value)) {
    stop(
      "KEEP_SOURCE_FILES must remain TRUE before acquisition or publication.",
      call. = FALSE
    )
  }
  TRUE
}

stage4_required_unit_value <- function(unit, field) {
  value <- unit[[field]]
  if (is.null(value) || length(value) != 1L || is.na(value) ||
      !nzchar(trimws(as.character(value)))) {
    stop(
      "Stage 4 view requires unit-local field '", field,
      "' for unit ", as.character(unit$unit_id), "."
    )
  }
  as.character(value)
}

stage4_shared_scalar <- function(units, field) {
  if (!length(units)) return(NA_character_)
  values <- vapply(units, stage4_required_unit_value, character(1), field)
  values <- unique(values)
  if (length(values) == 1L) values[[1L]] else NA_character_
}

sanitize_stage4_text <- function(value) {
  value <- enc2utf8(as.character(value))
  value <- gsub("[\t\r\n]+", " ", value)
  value <- gsub(
    "([?&](access_token|api_key|apikey|authorization|credential|password|secret|token)=)[^&#[:space:]]+",
    "\\1[REDACTED]", value, ignore.case = TRUE, perl = TRUE
  )
  value <- gsub(
    "(https?://)[^/@[:space:]]+:[^/@[:space:]]+@",
    "\\1[REDACTED]@", value, ignore.case = TRUE, perl = TRUE
  )
  gsub("\\|", "/", value)
}

stage4_log_path_registry <- function(
    project_root = character(), run_root = character(),
    home_root = path.expand("~"), runtime_root = SOFTWARE_RUNTIME_ROOT,
    library_paths = .libPaths()) {
  entries <- data.frame(root = character(), replacement = character(),
                        stringsAsFactors = FALSE)
  add <- function(paths, replacements) {
    paths <- as.character(paths)
    keep <- !is.na(paths) & nzchar(paths)
    paths <- paths[keep]
    replacements <- rep(as.character(replacements), length.out = length(keep))[keep]
    if (!length(paths)) return(invisible(NULL))
    normalized <- vapply(paths, function(path) normalizePath(
      path, winslash = "/", mustWork = FALSE
    ), character(1))
    entries <<- rbind(entries, data.frame(
      root = sub("/+$", "", normalized), replacement = replacements,
      stringsAsFactors = FALSE
    ))
    invisible(NULL)
  }
  add(project_root, ".")
  add(run_root, "$RUN_ROOT")
  add(runtime_root, "$RUNTIME_ROOT")
  add(library_paths, paste0("$R_LIBRARY[", seq_along(library_paths), "]"))
  add(home_root, "$HOME")
  entries <- entries[!duplicated(entries$root), , drop = FALSE]
  entries <- entries[order(-nchar(entries$root), entries$root,
                           method = "radix"), , drop = FALSE]
  rownames(entries) <- NULL
  entries
}

stage4_replace_registered_path <- function(value, root, replacement) {
  if (!nzchar(root) || !nzchar(value)) return(value)
  locations <- gregexpr(root, value, fixed = TRUE)[[1L]]
  if (!length(locations) || locations[[1L]] < 0L) return(value)
  for (start in rev(locations)) {
    finish <- start + nchar(root, type = "bytes") - 1L
    previous <- if (start == 1L) "" else substr(value, start - 1L, start - 1L)
    following <- if (finish == nchar(value, type = "bytes")) "" else
      substr(value, finish + 1L, finish + 1L)
    left_boundary <- !nzchar(previous) || grepl(
      "[[:space:]=;:,('\\\"\\[]", previous, perl = TRUE
    )
    right_boundary <- !nzchar(following) || identical(following, "/")
    if (!left_boundary || !right_boundary) next
    prefix <- if (start > 1L) substr(value, 1L, start - 1L) else ""
    suffix <- if (finish < nchar(value, type = "bytes")) {
      substr(value, finish + 1L, nchar(value, type = "bytes"))
    } else ""
    value <- paste0(prefix, replacement, suffix)
  }
  value
}

stage4_normalize_log_paths <- function(value, registry) {
  value <- enc2utf8(as.character(value))
  if (!is.data.frame(registry) ||
      !identical(names(registry), c("root", "replacement"))) {
    stop("Stage 4 log path registry is malformed.")
  }
  for (row in seq_len(nrow(registry))) {
    value <- vapply(value, stage4_replace_registered_path, character(1),
                    root = registry$root[[row]],
                    replacement = registry$replacement[[row]],
                    USE.NAMES = FALSE)
  }
  value
}

stage4_capture_logged_output <- function(operation_fn, logger_fn, registry) {
  if (!is.function(operation_fn) || !is.function(logger_fn)) {
    stop("Captured log output requires operation and logger functions.")
  }
  result <- NULL
  operation_error <- NULL
  messages <- character()
  output <- utils::capture.output(
    result <- tryCatch(
      withCallingHandlers(
        operation_fn(),
        message = function(condition) {
          messages <<- c(messages, conditionMessage(condition))
          invokeRestart("muffleMessage")
        }
      ),
      error = function(error) {
        operation_error <<- error
        NULL
      }
    ),
    type = "output"
  )
  messages <- unlist(strsplit(messages, "\n", fixed = TRUE), use.names = FALSE)
  for (line in c(output, messages)) {
    logger_fn("INFO", stage4_normalize_log_paths(line, registry))
  }
  if (inherits(operation_error, "error")) stop(operation_error)
  result
}

stage4_manifest_scope_values <- function(values) {
  values <- as.character(unlist(values, use.names = FALSE))
  values[!is.na(values) & nzchar(values)]
}

stage4_optional_text <- function(value) {
  if (is.null(value) || !length(value)) return(NA_character_)
  value <- as.character(value[[1L]])
  if (is.na(value) || !nzchar(trimws(value))) NA_character_ else trimws(value)
}

build_stage4_information_view_model <- function(
    gse_manifest, unit_manifests, terminal_reason_codes = character(),
    next_action, methods_sentences, limitations = character(),
    navigation = character(), run_log_path = NA_character_,
    keep_source_files = KEEP_SOURCE_FILES,
    checks = NULL, run_identity = NULL, terminal_context = NULL) {
  validate_keep_source_files(keep_source_files)
  expected_ids <- stage4_expected_unit_ids(gse_manifest)
  if (!is.list(unit_manifests) || length(unit_manifests) != length(expected_ids)) {
    stop("Stage 4 view unit-manifest cardinality is not exact.")
  }
  manifest_ids <- vapply(unit_manifests, function(unit) {
    stage4_required_unit_value(unit, "unit_id")
  }, character(1))
  if (anyDuplicated(manifest_ids)) {
    stop("Stage 4 view unit IDs are duplicated.")
  }
  if (!setequal(expected_ids, manifest_ids)) {
    stop("Stage 4 view unit ID set does not equal the GSE manifest.")
  }
  names(unit_manifests) <- manifest_ids
  unit_manifests <- unit_manifests[sort(expected_ids, method = "radix")]
  required_fields <- c(
    "route_id", "source_id", "source_display_name", "scale_id",
    "organism", "taxid", "reference_identity", "annotation_level",
    "feature_identity_type", "unit_completeness"
  )
  unit_rows <- lapply(unit_manifests, function(unit) {
    values <- stats::setNames(lapply(required_fields, function(field) {
      stage4_required_unit_value(unit, field)
    }), required_fields)
    gsm_roster <- as.character(unlist(unit$gsm_roster, use.names = FALSE))
    gsm_roster <- gsm_roster[!is.na(gsm_roster) & nzchar(gsm_roster)]
    gsm_count <- if (is.null(unit$gsm_count)) {
      as.integer(length(gsm_roster))
    } else {
      suppressWarnings(as.integer(unit$gsm_count[[1L]]))
    }
    if (length(gsm_count) != 1L || is.na(gsm_count) || gsm_count < 0L ||
        !identical(gsm_count, as.integer(length(gsm_roster)))) {
      stop("Stage 4 view GSM count does not match the unit roster.")
    }
    c(
      list(unit_id = as.character(unit$unit_id)), values,
      list(
        collapse_method = stage4_optional_text(unit$stage4_collapse_method),
        limitation = stage4_optional_text(unit$stage4_limitation),
        gsm_roster = gsm_roster, gsm_count = gsm_count,
        scale_label = stage4_optional_text(unit$scale_label),
        transform_state = stage4_optional_text(unit$transform_state),
        source_type = stage4_optional_text(unit$source_type),
        source_files = as.character(
          unlist(unit$source_files, use.names = FALSE)
        ),
        artifacts = unlist(unit$artifacts, use.names = TRUE)
      )
    )
  })
  names(unit_rows) <- names(unit_manifests)
  terminal_status <- stage4_manifest_scalar(
    gse_manifest$terminal_status, "terminal status"
  )
  if (!terminal_status %in% c("SUCCESS", "STOPPED_FOR_REVIEW", "FAILED")) {
    stop("Stage 4 view received an invalid terminal status.")
  }
  terminal_reason_codes <- unique(as.character(terminal_reason_codes))
  terminal_reason_codes <- terminal_reason_codes[
    !is.na(terminal_reason_codes) & nzchar(terminal_reason_codes)
  ]
  next_action <- stage4_manifest_scalar(next_action, "next action")
  methods_sentences <- as.character(methods_sentences)
  if (length(methods_sentences) > 3L ||
      anyNA(methods_sentences) || any(!nzchar(trimws(methods_sentences)))) {
    stop("Stage 4 Methods requires zero to three complete sentences.")
  }
  limitations <- unique(as.character(limitations))
  limitations <- limitations[!is.na(limitations) & nzchar(limitations)]
  navigation <- unique(as.character(navigation))
  navigation <- navigation[!is.na(navigation) & nzchar(navigation)]
  if (length(navigation) && !all(vapply(
    navigation, is_relative_posix_path, logical(1)
  ))) {
    stop("Stage 4 navigation paths must be project-relative.")
  }
  if (!is.na(run_log_path) &&
      !is_relative_posix_path(as.character(run_log_path))) {
    stop("Stage 4 log path must be project-relative.")
  }
  authoritative <- stage4_manifest_scope_values(
    gse_manifest$authoritative_roster
  )
  in_scope <- stage4_manifest_scope_values(gse_manifest$in_scope_roster)
  excluded <- stage4_manifest_scope_values(gse_manifest$excluded_roster)
  if (length(in_scope) && length(setdiff(in_scope, authoritative))) {
    stop("Stage 4 view in-scope roster is not part of the authoritative roster.")
  }
  completeness <- gse_manifest$gse_completeness
  delivered_count <- if (is.list(completeness) &&
      length(completeness$delivered_count) == 1L &&
      !is.na(suppressWarnings(as.integer(completeness$delivered_count)))) {
    as.integer(completeness$delivered_count)
  } else {
    sum(vapply(unit_rows, function(unit) unit$gsm_count, integer(1)))
  }
  if (length(delivered_count) != 1L || is.na(delivered_count) ||
      delivered_count < 0L) {
    stop("Stage 4 view delivered count is invalid.")
  }
  if (length(in_scope) && delivered_count > length(in_scope)) {
    stop("Stage 4 view delivered count exceeds the in-scope roster.")
  }
  completeness_state <- if (is.list(completeness)) {
    stage4_optional_text(completeness$state)
  } else NA_character_
  if (is.na(completeness_state) && length(in_scope) &&
      delivered_count == length(in_scope)) {
    completeness_state <- "COMPLETE"
  }
  if (!is.null(checks)) {
    if (!is.data.frame(checks) || !nrow(checks) ||
        !all(c("check_id", "status", "note") %in% colnames(checks))) {
      stop("Stage 4 checks require a non-empty check_id/status/note table.")
    }
    checks <- checks[, c("check_id", "status", "note"), drop = FALSE]
    checks$check_id <- as.character(checks$check_id)
    checks$status <- as.character(checks$status)
    checks$note <- as.character(checks$note)
    if (anyNA(checks$check_id) || anyNA(checks$status) ||
        anyDuplicated(checks$check_id) ||
        any(!checks$check_id %in% CORE_QC_CHECKS)) {
      stop("Stage 4 checks contain an unknown or duplicated check identity.")
    }
  }
  run_identity <- if (is.null(run_identity)) {
    list(run_id = NA_character_, run_date = NA_character_)
  } else {
    if (!is.list(run_identity)) stop("Stage 4 run identity must be a list.")
    list(
      run_id = stage4_optional_text(run_identity$run_id),
      run_date = stage4_optional_text(run_identity$run_date)
    )
  }
  terminal_context <- if (is.null(terminal_context)) {
    list(
      failure_stage = NA_character_, failure_reason_code = NA_character_,
      reason_text = NA_character_, actual_error = NA_character_
    )
  } else {
    if (!is.list(terminal_context)) {
      stop("Stage 4 terminal context must be a list.")
    }
    list(
      failure_stage = stage4_optional_text(terminal_context$failure_stage),
      failure_reason_code = stage4_optional_text(
        terminal_context$failure_reason_code
      ),
      reason_text = stage4_optional_text(terminal_context$reason_text),
      actual_error = stage4_optional_text(terminal_context$actual_error)
    )
  }
  list(
    gse_id = stage4_manifest_scalar(gse_manifest$gse_id, "GSE ID"),
    unit_count = as.integer(length(unit_rows)),
    units = unit_rows,
    summary = list(
      route_id = stage4_shared_scalar(unit_rows, "route_id"),
      source_id = stage4_shared_scalar(unit_rows, "source_id"),
      scale_id = stage4_shared_scalar(unit_rows, "scale_id"),
      organism = stage4_shared_scalar(unit_rows, "organism"),
      reference_identity = stage4_shared_scalar(
        unit_rows, "reference_identity"
      ),
      annotation_level = stage4_shared_scalar(
        unit_rows, "annotation_level"
      )
    ),
    scopes = list(
      authoritative_count = as.integer(length(authoritative)),
      in_scope_count = as.integer(length(in_scope)),
      excluded_count = as.integer(length(excluded)),
      delivered_count = as.integer(delivered_count),
      state = completeness_state
    ),
    checks = checks,
    run_identity = run_identity,
    terminal_context = terminal_context,
    keep_source_files = TRUE,
    methods_sentences = methods_sentences,
    limitations = limitations,
    terminal_status = terminal_status,
    terminal_reason_codes = terminal_reason_codes,
    run_log_path = as.character(run_log_path),
    next_action = next_action,
    navigation = navigation
  )
}

# Stage C accepted implementation, restored verbatim in its original location.
# It validates that the Owner C route/source decision, the unit manifests, the
# expected unit set and the retained source inventory agree before the report
# and canonical records are built. Do not weaken or bypass these checks.
validate_stage4_owner_c_source_bindings <- function(
    route_source_resolution_fact, gse_manifest, unit_manifests,
    source_manifest) {
  if (!is.list(route_source_resolution_fact) ||
      !is.data.frame(route_source_resolution_fact$selected_sources) ||
      !is.data.frame(source_manifest) ||
      !all(c("sha256", "scientific_state") %in% colnames(source_manifest))) {
    stop("Stage 4 source binding validation received malformed facts.")
  }
  expected_ids <- stage4_expected_unit_ids(gse_manifest)
  manifest_ids <- vapply(unit_manifests, function(unit) {
    stage4_required_unit_value(unit, "unit_id")
  }, character(1))
  if (anyDuplicated(manifest_ids) || !setequal(manifest_ids, expected_ids)) {
    stop("Stage 4 source binding unit-manifest set is not exact.")
  }
  names(unit_manifests) <- manifest_ids
  selected <- route_source_resolution_fact$selected_sources
  if (!nrow(selected)) return(invisible(TRUE))
  required <- c("unit_id", "source_sha256")
  if (!all(required %in% colnames(selected))) {
    stop("Owner C selected-source schema is incomplete.")
  }
  unit_rows <- !is.na(selected$unit_id) & nzchar(selected$unit_id)
  if (!any(unit_rows)) return(invisible(TRUE))
  selected_unit_ids <- as.character(selected$unit_id[unit_rows])
  if (anyDuplicated(selected_unit_ids) ||
      !setequal(selected_unit_ids, expected_ids)) {
    stop("Owner C expression-unit selections do not equal the expected unit set.")
  }
  selected_route <- stage4_manifest_scalar(
    route_source_resolution_fact$selected_route, "Owner C selected route"
  )
  publication_source_id <- stage4_manifest_scalar(
    route_source_resolution_fact$publication_source_id,
    "Owner C publication source ID"
  )
  for (row in which(unit_rows)) {
    unit_id <- as.character(selected$unit_id[[row]])
    manifest <- unit_manifests[[unit_id]]
    if (!identical(as.character(manifest$route_id), selected_route) ||
        !identical(as.character(manifest$source_id), publication_source_id)) {
      stop("Owner C and unit-manifest route/source facts disagree: ", unit_id)
    }
    sha256 <- as.character(selected$source_sha256[[row]])
    if (!is.na(sha256) && nzchar(sha256)) {
      matches <- which(
        !is.na(source_manifest$sha256) &
          tolower(source_manifest$sha256) == tolower(sha256)
      )
      if (length(matches) != 1L ||
          !identical(
            as.character(source_manifest$scientific_state[[matches]]),
            "SELECTED_CONSTITUENT"
          )) {
        stop("Owner C selected source does not match one retained source: ",
             unit_id)
      }
    }
  }
  invisible(TRUE)
}

render_stage4_readme <- function(view_model) {
  if (!is.list(view_model) || !is.list(view_model$units) ||
      !is.list(view_model$summary) ||
      !isTRUE(view_model$keep_source_files)) {
    stop("Stage 4 README renderer requires one validated view model.")
  }
  text_value <- function(value, default = "Not available") {
    if (is.null(value) || !length(value)) return(default)
    value <- as.character(value[[1L]])
    if (is.na(value) || !nzchar(trimws(value))) {
      default
    } else {
      sanitize_stage4_text(value)
    }
  }
  table_text <- function(value) {
    gsub("|", "/", text_value(value, ""), fixed = TRUE)
  }
  count_value <- function(value) {
    if (is.null(value) || !length(value) ||
        is.na(suppressWarnings(as.integer(value[[1L]])))) {
      return(NA_integer_)
    }
    as.integer(value[[1L]])
  }
  count_text <- function(value) {
    if (length(value) != 1L || is.na(value)) return("Not determined")
    format(value, big.mark = ",", scientific = FALSE, trim = TRUE)
  }
  sample_count_text <- function(value) {
    if (length(value) != 1L || is.na(value)) return("Not determined samples")
    paste0(
      count_text(value), if (identical(as.integer(value), 1L)) " sample" else " samples"
    )
  }
  ensure_period <- function(value) {
    value <- text_value(value, "")
    if (!nzchar(value) || grepl("[.!?]$", value)) value else paste0(value, ".")
  }
  units <- view_model$units
  unit_count <- as.integer(view_model$unit_count)
  scopes <- view_model$scopes %||% list()
  terminal_context <- view_model$terminal_context %||% list()
  run_identity <- view_model$run_identity %||% list()
  status_text <- text_value(view_model$terminal_status, "UNKNOWN")
  gse_id <- text_value(view_model$gse_id, "GSE")
  unit_artifact <- function(unit, role) {
    artifacts <- unit$artifacts
    if (!length(artifacts) || is.null(names(artifacts))) {
      return(NA_character_)
    }
    hit <- artifacts[names(artifacts) == role]
    hit <- hit[!is.na(hit) & nzchar(hit)]
    if (length(hit)) hit[[1L]] else NA_character_
  }
  unit_recommended <- function(unit) {
    gene <- unit_artifact(unit, "gene_expression_matrix")
    if (!is.na(gene)) return(gene)
    unit_artifact(unit, "feature_expression_matrix")
  }
  unit_sample_text <- function(unit) {
    roster <- as.character(unit$gsm_roster)
    roster <- roster[!is.na(roster) & nzchar(roster)]
    if (!length(roster)) return("Not available")
    paste0(
      count_text(as.integer(length(roster))), " samples (",
      roster[[1L]], " to ", roster[[length(roster)]], ")"
    )
  }
  unique_unit_text <- function(field, heterogeneous = "Varies by expression unit") {
    values <- unique(vapply(units, function(unit) {
      text_value(unit[[field]])
    }, character(1)))
    values <- values[values != "Not available"]
    if (!length(values)) return("Not available")
    if (length(values) == 1L) values else heterogeneous
  }
  has_gene <- any(vapply(units, function(unit) {
    !is.na(unit_artifact(unit, "gene_expression_matrix"))
  }, logical(1)))
  has_feature <- any(vapply(units, function(unit) {
    !is.na(unit_artifact(unit, "feature_expression_matrix"))
  }, logical(1)))
  has_log2 <- any(vapply(units, function(unit) {
    !is.na(unit_artifact(unit, "log2_visualization_matrix"))
  }, logical(1)))
  delivered_count <- count_value(scopes$delivered_count)
  in_scope_count <- count_value(scopes$in_scope_count)
  excluded_count <- count_value(scopes$excluded_count)
  authoritative_count <- count_value(scopes$authoritative_count)
  completeness_state <- text_value(scopes$state, "")
  limitation_items <- as.character(view_model$limitations)
  limitation_items <- limitation_items[
    !is.na(limitation_items) & nzchar(limitation_items)
  ]
  main_limitation <- if (length(limitation_items)) {
    sanitize_stage4_text(limitation_items[[1L]])
  } else {
    "No additional run-specific limitation was recorded."
  }

  outcome_meaning <- switch(
    status_text,
    SUCCESS = paste0(
      "the requested dataset was processed and a final project was published"
    ),
    STOPPED_FOR_REVIEW = paste0(
      "the run stopped safely because scientific review is required; ",
      "no final project was published"
    ),
    FAILED = "the run failed before a final project was published",
    paste0("the recorded outcome is ", status_text)
  )
  matrix_roles <- c(
    if (has_feature) "feature-level matrix",
    if (has_gene) "gene-level matrix",
    if (has_log2) "auxiliary log2 visualization matrix"
  )
  summary_sentence <- if (unit_count > 0L) {
    paste0(
      "For ", gse_id, ", ", count_text(unit_count),
      if (unit_count == 1L) {
        " expression unit covering "
      } else {
        " expression units covering "
      },
      count_text(delivered_count), " canonical GSM ",
      if (identical(delivered_count, 1L)) "sample" else "samples",
      " was published."
    )
  } else {
    paste0(
      "For ", gse_id,
      ", no usable expression deliverable was published for this run."
    )
  }
  delivered_text <- if (unit_count > 0L) {
    paste0(
      sample_count_text(delivered_count), " in ", count_text(unit_count),
      if (unit_count == 1L) " expression unit" else " expression units",
      if (length(matrix_roles)) {
        paste0("; delivered matrix roles: ", paste(matrix_roles, collapse = ", "))
      } else {
        ""
      },
      "."
    )
  } else {
    "No usable expression deliverable was published."
  }
  coverage_text <- if (!is.na(in_scope_count) && in_scope_count > 0L) {
    paste0(
      count_text(delivered_count), " of ", count_text(in_scope_count),
      if (identical(in_scope_count, 1L)) {
        " in-scope sample delivered"
      } else {
        " in-scope samples delivered"
      },
      if (nzchar(completeness_state)) {
        paste0("; GSE completeness: ", completeness_state)
      } else {
        ""
      },
      "."
    )
  } else if (unit_count > 0L) {
    "The delivered matrices cover the selected in-scope population."
  } else {
    "No accepted delivery scope was established for this run."
  }
  start_here <- if (unit_count > 0L) {
    recommended <- unit_recommended(units[[1L]])
    if (!is.na(recommended)) {
      label <- if (unit_count == 1L) {
        basename(recommended)
      } else {
        paste0(text_value(units[[1L]]$unit_id, "unit"), " recommended matrix")
      }
      paste0("- **Start here:** [", label, "](", recommended, ").")
    } else {
      NULL
    }
  } else {
    NULL
  }
  failure_detail_lines <- if (unit_count == 0L &&
      !identical(status_text, "SUCCESS")) {
    c(
      if (!is.na(terminal_context$failure_stage)) {
        paste0("- **Stopped during:** ", terminal_context$failure_stage)
      } else {
        NULL
      },
      if (!is.na(terminal_context$failure_reason_code)) {
        paste0(
          "- **Recorded reason code:** ", terminal_context$failure_reason_code
        )
      } else {
        NULL
      },
      if (!is.na(terminal_context$reason_text)) {
        paste0("- **Recorded reason:** ", terminal_context$reason_text)
      } else {
        NULL
      },
      if (!is.na(terminal_context$actual_error)) {
        paste0("- **Actual error:** ", terminal_context$actual_error)
      } else {
        NULL
      }
    )
  } else {
    NULL
  }
  summary_lines <- c(
    "## 1. Run summary",
    "",
    paste0("**Outcome: ", status_text, " - ", outcome_meaning, ".**"),
    "",
    summary_sentence,
    "",
    paste0("- **Delivered:** ", delivered_text),
    paste0("- **Coverage:** ", coverage_text),
    paste0("- **Main limitation:** ", main_limitation),
    failure_detail_lines,
    start_here,
    ""
  )
  methods_text <- if (length(view_model$methods_sentences)) {
    paste(
      sanitize_stage4_text(as.character(view_model$methods_sentences)),
      collapse = " "
    )
  } else {
    paste0(
      "No Methods draft is provided because this run produced no accepted ",
      "scientific result."
    )
  }
  methods_lines <- c(
    "## 2. Methods draft",
    "",
    if (length(view_model$methods_sentences)) {
      c("*Suggested wording for researcher review and adaptation.*", "", methods_text)
    } else {
      methods_text
    },
    ""
  )
  key_output_lines <- c("## 3. Key outputs", "")
  if (unit_count > 0L) {
    key_output_lines <- c(
      key_output_lines,
      paste0(
        "Open the recommended matrix for the intended use; the companion ",
        "rows support interpretation."
      ),
      "",
      "| Output | File or location | Contents | Intended use |",
      "| --- | --- | --- | --- |"
    )
    for (unit in units) {
      unit_label <- text_value(unit$unit_id, "unit")
      label_prefix <- if (unit_count > 1L) paste0(unit_label, " ") else ""
      gene <- unit_artifact(unit, "gene_expression_matrix")
      feature <- unit_artifact(unit, "feature_expression_matrix")
      log2_path <- unit_artifact(unit, "log2_visualization_matrix")
      identity <- unit_artifact(unit, "sample_identity_map")
      recommended <- unit_recommended(unit)
      if (!is.na(gene)) {
        key_output_lines <- c(key_output_lines, paste0(
          "| ", label_prefix,
          if (identical(recommended, gene)) {
            "Recommended gene-level matrix"
          } else {
            "Gene-level matrix"
          },
          " | [", basename(gene), "](", gene, ") | Gene-level expression values; ",
          unit_sample_text(unit), " | ",
          if (identical(recommended, gene)) {
            "Recommended starting matrix."
          } else {
            "Gene-level values for downstream use."
          },
          " |"
        ))
      }
      if (!is.na(feature)) {
        key_output_lines <- c(key_output_lines, paste0(
          "| ", label_prefix,
          if (identical(recommended, feature)) {
            "Recommended feature-level matrix"
          } else {
            "Feature-level matrix"
          },
          " | [", basename(feature), "](", feature, ") | ",
          "Feature-level expression values with source feature identity; ",
          unit_sample_text(unit),
          " | Use when source feature identity must be preserved. |"
        ))
      }
      if (!is.na(log2_path)) {
        key_output_lines <- c(key_output_lines, paste0(
          "| ", label_prefix, "Log2 visualization matrix",
          " | [", basename(log2_path), "](", log2_path, ") | ",
          "Auxiliary log2 visualization copy; ", unit_sample_text(unit),
          " | Visualization input only; it does not replace the expression ",
          "matrices. |"
        ))
      }
      if (!is.na(identity)) {
        key_output_lines <- c(key_output_lines, paste0(
          "| ", label_prefix, "Sample identity map",
          " | [", basename(identity), "](", identity, ") | ",
          "One canonical GSM per expression column. | Confirm column identity ",
          "before downstream use. |"
        ))
      }
    }
    key_output_lines <- c(key_output_lines, "")
  } else {
    key_output_lines <- c(
      key_output_lines,
      paste0(
        "No key output table is provided because this run published no ",
        "usable expression deliverable. Section 1 records what happened; ",
        "section 4 gives the supported next action."
      ),
      ""
    )
  }
  action_items <- c(
    ensure_period(view_model$next_action),
    if (unit_count > 0L) {
      c(
        paste0(
          "Start from the matrix linked under Start here and confirm its ",
          "sample columns with the sample identity map."
        ),
        if (unit_count > 1L) {
          paste0(
            "Treat each expression unit as an independent result; do not ",
            "combine units into a GSE-wide matrix."
          )
        } else {
          NULL
        },
        if (length(limitation_items)) {
          paste0(
            "Read the Main limitation in section 1 and the Checks and ",
            "limitations before downstream use."
          )
        } else {
          NULL
        }
      )
    } else {
      c(
        paste0(
          "This run published no final project; the retained records in ",
          "this directory are evidence, not a usable result."
        ),
        paste0(
          "For diagnostic guidance, run from Home: `cd ~` then ",
          "`SOP-GEO-001 --doctor`."
        )
      )
    }
  )
  next_steps_lines <- c(
    "## 4. Next steps",
    "",
    paste0(seq_along(action_items), ". ", action_items),
    ""
  )
  organism_text <- if (!unit_count) {
    "Not recorded"
  } else {
    unique_unit_text("organism")
  }
  selected_task_text <- paste0(
    "Process the selected population of ", gse_id,
    " into reviewable processed bulk gene-expression matrices."
  )
  unit_meaning <- paste0(
    "Expression unit: one disjoint, scientifically supported sample ",
    "population; each matrix column is one canonical GSM sample."
  )
  scope_lines <- c(
    "## 5. Inputs and task scope",
    "",
    paste0("- **Data source and input:** One NCBI GEO Series, ", gse_id, "."),
    paste0("- **Organism:** ", organism_text, "."),
    paste0("- **Selected task:** ", selected_task_text),
    paste0("- **Analysis or delivery unit:** ", unit_meaning),
    ""
  )
  if (unit_count > 0L) {
    not_completed <- if (is.na(in_scope_count)) {
      NA_integer_
    } else {
      max(in_scope_count - delivered_count, 0L)
    }
    resolved_scope <- nzchar(completeness_state) &&
      identical(completeness_state, "COMPLETE")
    scope_lines <- c(
      scope_lines,
      "| Scope | Count and unit | Meaning |",
      "| --- | --- | --- |",
      paste0(
        "| Full Series roster | ", sample_count_text(authoritative_count),
        " | All GSMs recorded for the Series. |"
      ),
      paste0(
        "| Selected for this task | ", sample_count_text(in_scope_count),
        " | GSMs in scope after the existing sample-scope rules. |"
      ),
      paste0(
        "| Expected delivery | ", sample_count_text(in_scope_count),
        " | In-scope samples expected in the delivered matrices. |"
      ),
      paste0(
        "| Accepted or delivered | ", sample_count_text(delivered_count),
        " | Samples delivered in the published expression units. |"
      ),
      paste0(
        "| Excluded before selection | ", sample_count_text(excluded_count),
        " | GSMs recorded as outside the supported assay scope. |"
      ),
      paste0(
        "| Not completed | ", sample_count_text(not_completed),
        " | In-scope samples not delivered. |"
      ),
      paste0(
        "| Unresolved scope | ",
        if (resolved_scope) "0 samples" else "Not determined",
        " | ",
        if (resolved_scope) {
          "No unresolved in-scope population was recorded."
        } else {
          "In-scope completeness was not established."
        },
        " |"
      ),
      ""
    )
  } else {
    scope_lines <- c(
      scope_lines,
      paste0(
        "No scope table is provided because the run stopped before an ",
        "accepted delivery scope was established."
      ),
      ""
    )
  }
  reference_text <- unique_unit_text("reference_identity")
  scale_ids_text <- unique_unit_text("scale_id")
  scale_labels_text <- unique_unit_text("scale_label")
  scale_display <- if (!identical(scale_labels_text, "Not available") &&
      !identical(scale_labels_text, "Varies by expression unit") &&
      !identical(scale_labels_text, scale_ids_text)) {
    paste0(scale_labels_text, " (", scale_ids_text, ")")
  } else {
    scale_ids_text
  }
  processing_lines <- c(
    "## 6. Processing and interpretation",
    "",
    if (unit_count > 0L) {
      paste0(
        "This run acquired deposited processed expression data and ",
        "organized it into reviewable matrices. Alignment, quantification ",
        "and any normalization represented in the deposited values were ",
        "performed by GEO or the original submitters; this run did not ",
        "repeat that source processing."
      )
    } else {
      paste0(
        "No scientific processing result was accepted for this run; the ",
        "operations below were not completed."
      )
    },
    ""
  )
  if (unit_count > 0L) {
    collapse_methods <- unique(unlist(lapply(units, function(unit) {
      value <- unit$collapse_method
      if (is.null(value) || !length(value) || all(is.na(value))) {
        character()
      } else {
        as.character(value)
      }
    }), use.names = FALSE))
    collapse_methods <- collapse_methods[
      !is.na(collapse_methods) & nzchar(collapse_methods)
    ]
    operation_rows <- c(
      paste0(
        "| Expression source acquisition and selection | Selected source: ",
        table_text(unique_unit_text("source_display_name")),
        " (source ID: ", table_text(unique_unit_text("source_id")),
        "; route: ", table_text(unique_unit_text("route_id")),
        ") | Defines the delivered expression values; acquired source files ",
        "are retained under `00_source/`. |"
      ),
      paste0(
        "| Sample identity mapping | Each expression column was mapped ",
        "one-to-one to GEO sample metadata by canonical GSM accession. | ",
        "Each column is linked to one canonical GSM; readable headers may ",
        "use GEO sample titles, which are not inferred biological groups. |"
      ),
      paste0(
        "| Feature annotation | Reference identity: ",
        table_text(reference_text), " | Adds stable identifiers from the ",
        "fixed reference where the existing rules permit. |"
      )
    )
    if (has_gene) {
      operation_rows <- c(operation_rows, paste0(
        "| Duplicate-feature aggregation | Actual collapse method(s): ",
        table_text(if (length(collapse_methods)) {
          paste(collapse_methods, collapse = ", ")
        } else {
          "Not available"
        }),
        " | Produces the gene-level matrix from eligible feature rows. |"
      ))
    }
    if (has_log2) {
      operation_rows <- c(operation_rows, paste0(
        "| Log2 visualization copy | log2(value + ", LOG2_PSEUDOCOUNT,
        ") computed only for visualization. | Auxiliary visualization ",
        "input; it does not replace the expression matrices. |"
      ))
    }
    processing_lines <- c(
      processing_lines,
      "| Operation performed in this run | Actual method or choice | Effect on the delivered result |",
      "| --- | --- | --- |",
      operation_rows,
      ""
    )
  }
  interpretation_lines <- if (unit_count > 0L) {
    c(
      paste0("- **Reference used:** ", reference_text, "."),
      paste0(
        "- **Data organization:** Each sample column is linked to a canonical ",
        "GSM accession through the retained sample mapping; readable column ",
        "headers may use GEO sample titles. ",
        if (has_gene) {
          paste0(
            "Feature-level rows retain the original source feature ",
            "identifiers; gene-level rows use the stable gene-key contract."
          )
        } else {
          "Feature-level rows retain the original source feature identifiers."
        }
      ),
      paste0(
        "- **Values and scale:** Deposited scale: ", scale_display,
        ". This run applies no additional normalization or transformation ",
        "to the published expression matrices.",
        if (has_log2) " The log2 matrix is an auxiliary copy." else ""
      ),
      paste0(
        "- **Relationship between outputs:** ",
        if (has_gene) {
          "The gene-level matrix is derived from the feature-level matrix."
        } else {
          "Only the feature-level expression matrix was generated."
        },
        if (unit_count > 1L) {
          paste0(
            " Independent expression units must not be combined ",
            "automatically into a GSE-wide matrix."
          )
        } else {
          ""
        }
      ),
      paste0(
        "- **Outside this run's scope:** Raw-read preprocessing and ",
        "alignment, differential expression and other downstream ",
        "statistics, and biological interpretation are not performed."
      )
    )
  } else {
    c(
      paste0(
        "- **Reference used:** Not established; no accepted scientific ",
        "result was produced for this run."
      ),
      "- **Data organization:** No output organization was established for this run.",
      "- **Values and scale:** No expression values were published for this run.",
      paste0(
        "- **Relationship between outputs:** No expression output ",
        "relationships were established for this run."
      ),
      paste0(
        "- **Outside this run's scope:** Raw-read preprocessing and ",
        "alignment, differential expression and other downstream ",
        "statistics, and biological interpretation are not performed."
      )
    )
  }
  processing_lines <- c(processing_lines, interpretation_lines, "")
  checks_lines <- c("## 7. Checks and limitations", "")
  if (is.data.frame(view_model$checks) && nrow(view_model$checks) > 0L) {
    check_labels <- c(
      RUN_COMPLETION = "Workflow completion",
      TECHNOLOGY_CLASSIFICATION = "Technology classification",
      SOURCE_SELECTION = "Expression-source selection",
      EXPRESSION_SCALE_CLASSIFICATION = "Expression-scale classification",
      SAMPLE_MAPPING = "Sample identity mapping",
      ANNOTATION_REFERENCE = "Annotation reference",
      GENE_LEVEL_OUTPUT = "Gene-level output",
      REQUIRED_OUTPUT_VALIDATION = "Required output validation"
    )
    status_labels <- c(
      PASS = "Passed", PASS_WITH_NOTE = "Passed with note",
      REVIEW_REQUIRED = "Review required", FAIL = "Failed",
      NOT_APPLICABLE = "Not applicable", NOT_EVALUATED = "Not evaluated"
    )
    check_rows <- vapply(seq_len(nrow(view_model$checks)), function(index) {
      check_id <- as.character(view_model$checks$check_id[[index]])
      status <- as.character(view_model$checks$status[[index]])
      note <- as.character(view_model$checks$note[[index]])
      label <- if (!is.na(check_id) && check_id %in% names(check_labels)) {
        check_labels[[check_id]]
      } else {
        check_id
      }
      status_label <- if (!is.na(status) && status %in% names(status_labels)) {
        status_labels[[status]]
      } else {
        status
      }
      meaning <- if (is.na(note) || !nzchar(trimws(note))) {
        "Recorded in the run records."
      } else {
        sanitize_stage4_text(note)
      }
      paste0(
        "| ", table_text(label), " | ", table_text(status_label), " | ",
        gsub("|", "/", meaning, fixed = TRUE), " |"
      )
    }, character(1))
    checks_lines <- c(
      checks_lines,
      "| Check relevant to using this result | Observed outcome | Meaning for the researcher |",
      "| --- | --- | --- |",
      check_rows,
      ""
    )
  } else if (unit_count == 0L) {
    checks_lines <- c(
      checks_lines,
      "| Check relevant to using this result | Observed outcome | Meaning for the researcher |",
      "| --- | --- | --- |",
      paste0(
        "| Run completion | Not completed (", status_text,
        ") | The run stopped before accepted completion; section 1 records ",
        "the stop. |"
      ),
      ""
    )
  } else {
    checks_lines <- c(
      checks_lines,
      "No check table was retained with this report.",
      ""
    )
  }
  checks_lines <- c(
    checks_lines,
    "**Limitations affecting use**",
    "",
    if (length(limitation_items)) {
      paste0("- ", sanitize_stage4_text(limitation_items))
    } else {
      "No additional run-specific limitation was recorded."
    },
    ""
  )
  c(
    paste0("# ", gse_id, " - Run report"),
    "",
    paste0("**SOP:** ", PIPELINE_NAME, " ", PIPELINE_VERSION, "  "),
    paste0(
      "**Run:** ", text_value(run_identity$run_id, "Not recorded"),
      " - **Date:** ", text_value(run_identity$run_date, "Not recorded")
    ),
    "",
    summary_lines,
    methods_lines,
    key_output_lines,
    next_steps_lines,
    scope_lines,
    processing_lines,
    checks_lines
  )
}

run_ncbi_expected_sample_gates <- function(expected_gsm, raw_count_url,
                                           read_header_fn,
                                           retrieve_ncbi_fn,
                                           extract_payload_fn,
                                           permitted_excluded_gsm = character()) {
  for (callback in list(read_header_fn, retrieve_ncbi_fn, extract_payload_fn)) {
    if (!is.function(callback)) stop("NCBI gate dependencies must be functions.")
  }
  header_result <- capture_acquisition_result(
    function() read_header_fn(raw_count_url)
  )
  if (inherits(header_result, "error")) {
    return(make_route_result(
      "blocked",
      if (inherits(
        header_result, "sop_geo_external_access_failure"
      )) "EXTERNAL_ACCESS_FAILURE" else "coverage_probe_failed",
      conditionMessage(header_result)
    ))
  }
  header_audit <- capture_acquisition_result(
    function() parse_ncbi_standardized_count_header(header_result)
  )
  if (inherits(header_audit, "error")) {
    return(make_route_result(
      "blocked", "coverage_probe_failed", conditionMessage(header_audit)
    ))
  }
  gate1 <- audit_expected_sample_coverage(
    expected_gsm, header_audit$observed, gate = "gate1_header"
  )
  permitted_excluded_gsm <- if (length(permitted_excluded_gsm)) {
    sort(unique(stage1_canonical_gsm(
      permitted_excluded_gsm, "Permitted out-of-scope NCBI columns"
    )))
  } else {
    character()
  }
  allow_excluded_projection <- function(audit) {
    unexpected <- audit$summary$unexpected_gsm
    unexpected <- if (is.na(unexpected) || !nzchar(unexpected)) {
      character()
    } else {
      strsplit(unexpected, ";", fixed = TRUE)[[1L]]
    }
    projected_valid <- audit$summary$n_missing == 0L &&
      audit$summary$n_duplicate_expected == 0L &&
      audit$summary$n_duplicate_observed == 0L &&
      audit$summary$n_unparseable_expected == 0L &&
      audit$summary$n_unparseable_observed == 0L &&
      length(unexpected) > 0L && all(unexpected %in% permitted_excluded_gsm)
    if (isTRUE(projected_valid)) {
      audit$valid <- TRUE
      audit$status <- "accepted_with_out_of_scope_projection"
      audit$summary$status <- "accepted_with_out_of_scope_projection"
      audit$detail <- paste0(
        audit$detail,
        " All unexpected columns are authoritative out-of-scope GSMs and will be excluded before per-unit delivery."
      )
    }
    audit
  }
  gate1 <- allow_excluded_projection(gate1)
  gate1$gene_id_column <- header_audit$gene_id_column
  if (!isTRUE(header_audit$valid)) {
    return(make_route_result(
      "blocked", "incomplete_expected_sample_coverage",
      paste(c(header_audit$detail,
              "Gate 1 did not match the authoritative Series roster."),
            collapse = " "),
      coverage_audits = list(gate1)
    ))
  }
  incomplete_only <- !isTRUE(gate1$valid) &&
    gate1$summary$n_missing > 0L &&
    gate1$summary$n_matched > 0L &&
    gate1$summary$n_unexpected == 0L &&
    gate1$summary$n_duplicate_expected == 0L &&
    gate1$summary$n_duplicate_observed == 0L &&
    gate1$summary$n_unparseable_expected == 0L &&
    gate1$summary$n_unparseable_observed == 0L
  if (isTRUE(incomplete_only)) {
    gate1$status <- "rejected_incomplete_authoritative_coverage"
    gate1$summary$status <- "rejected_incomplete_authoritative_coverage"
    return(make_route_result(
      "rejected", "rejected_incomplete_authoritative_coverage",
      paste0(
        "NCBI Gate 1 was rejected against the authoritative Series SOFT roster: ",
        "expected=", gate1$summary$n_expected,
        ", observed=", gate1$summary$n_observed,
        ", matched=", gate1$summary$n_matched,
        ", missing=", gate1$summary$n_missing,
        ", unexpected=", gate1$summary$n_unexpected,
        ", duplicate_expected=", gate1$summary$n_duplicate_expected,
        ", duplicate_observed=", gate1$summary$n_duplicate_observed,
        ", unparseable_expected=", gate1$summary$n_unparseable_expected,
        ", unparseable_observed=", gate1$summary$n_unparseable_observed,
        "; missing_gsm=", gate1$summary$missing_gsm, "."
      ),
      coverage_audits = list(gate1)
    ))
  }
  if (!isTRUE(gate1$valid)) {
    return(make_route_result(
      "blocked", "incomplete_expected_sample_coverage",
      "Gate 1 contains a coverage or identity failure that is not eligible for automatic fallback.",
      coverage_audits = list(gate1)
    ))
  }

  ncbi_object <- capture_acquisition_result(retrieve_ncbi_fn)
  if (inherits(ncbi_object, "error")) {
    return(make_route_result(
      "blocked",
      if (inherits(
        ncbi_object, "sop_geo_external_access_failure"
      )) "EXTERNAL_ACCESS_FAILURE" else "retrieval_failed",
      conditionMessage(ncbi_object),
      coverage_audits = list(gate1)
    ))
  }
  ncbi_payload <- capture_acquisition_result(
    function() extract_payload_fn(ncbi_object)
  )
  if (inherits(ncbi_payload, "error")) {
    return(make_route_result(
      "blocked", "object_parse_failed", conditionMessage(ncbi_payload),
      ncbi_object = ncbi_object, coverage_audits = list(gate1)
    ))
  }
  observed_gate2 <- extract_observed_gsm_set(
    colnames(ncbi_payload$expr), stage = "gate2_retrieved_matrix"
  )
  gate2 <- audit_expected_sample_coverage(
    expected_gsm, observed_gate2, gate = "gate2_retrieved_matrix"
  )
  gate2 <- allow_excluded_projection(gate2)
  if (!identical(gate1$observed$canonical, observed_gate2$canonical)) {
    return(make_route_result(
      "blocked", "gate_sample_set_mismatch",
      "Gate 1 header and Gate 2 retrieved matrix contain different unique GSM sets.",
      ncbi_object = ncbi_object, ncbi_payload = ncbi_payload,
      coverage_audits = list(gate1, gate2)
    ))
  }
  if (!isTRUE(gate2$valid)) {
    return(make_route_result(
      "blocked", "incomplete_expected_sample_coverage",
      "Gate 2 retrieved matrix did not match the authoritative Series roster.",
      ncbi_object = ncbi_object, ncbi_payload = ncbi_payload,
      coverage_audits = list(gate1, gate2)
    ))
  }
  make_route_result(
    "available", "coverage_accepted",
    "Both NCBI expected-sample coverage gates passed.",
    ncbi_object = ncbi_object, ncbi_payload = ncbi_payload,
    coverage_audits = list(gate1, gate2)
  )
}

write_blocked_rnaseq_failure <- function(status, detail, evidence_paths,
                                         coverage_audits = list(),
                                         additional_coverage_reports = list(),
                                         write_tsv_fn,
                                         ncbi_available = TRUE,
                                         ncbi_attempted = TRUE,
                                         supplementary_available = NA,
                                         series_matrix_available = NA) {
  if (length(coverage_audits)) {
    write_tsv_fn(
      combine_expected_sample_coverage_reports(
        coverage_audits, additional_coverage_reports
      ),
      evidence_paths$ncbi_expected_sample_coverage
    )
  } else if (length(additional_coverage_reports)) {
    write_tsv_fn(
      combine_expected_sample_coverage_reports(
        list(), additional_coverage_reports
      ),
      evidence_paths$ncbi_expected_sample_coverage
    )
  } else {
    write_tsv_fn(
      build_coverage_probe_failure_report(status, detail),
      evidence_paths$ncbi_expected_sample_coverage
    )
  }
  # A pre-final lifecycle blocker has no Owner C final fact and therefore no
  # formal source_decision.tsv. Coverage evidence remains independently useful.
  invisible(NULL)
}

select_unique_validated_supplementary <- function(
    candidate_results, candidate_scores = NULL) {
  if (!is.list(candidate_results)) {
    stop("Supplementary candidate results must be a list.")
  }
  candidate_names <- names(candidate_results)
  if (length(candidate_results) &&
      (is.null(candidate_names) || any(!nzchar(candidate_names)) ||
       anyDuplicated(candidate_names))) {
    stop("Supplementary candidate results require unique non-empty names.")
  }
  if (!is.null(candidate_scores)) {
    if (!is.numeric(candidate_scores) || is.null(names(candidate_scores)) ||
        anyDuplicated(names(candidate_scores)) ||
        !all(candidate_names %in% names(candidate_scores)) ||
        anyNA(candidate_scores[candidate_names])) {
      stop("Supplementary candidate scores must be complete named numeric values.")
    }
  }
  assessments <- candidate_results[vapply(candidate_results, function(result) {
    is.list(result) && is.list(result$candidate_assessment) &&
      identical(
        result$candidate_assessment$schema_id,
        "SOP_GEO_CANDIDATE_LOCAL_ASSESSMENT_V1"
      )
  }, logical(1))]
  assessments <- lapply(assessments, `[[`, "candidate_assessment")
  report_fields <- c(
    "expression_scale", "metadata_mapping_status",
    "metadata_mapping_field", "metadata_mapping_projection"
  )
  matrices <- lapply(candidate_results, function(result) {
    if (is.list(result$parsed) && is.matrix(result$parsed$expr)) {
      result$parsed$expr
    } else NULL
  })
  matrices <- matrices[!vapply(matrices, is.null, logical(1))]
  report_signatures <- lapply(candidate_results, function(result) {
    if (!is.data.frame(result$report) ||
        !all(report_fields %in% colnames(result$report))) return(NULL)
    unlist(lapply(report_fields, function(field) {
      as.character(result$report[[field]])
    }), use.names = FALSE)
  })
  report_signatures <- report_signatures[
    !vapply(report_signatures, is.null, logical(1))
  ]
  aggregate_evidence <- list(
    mode = "supplementary_candidate_set",
    candidate_identities = candidate_names %||% character(),
    matrices = matrices,
    report_signatures = report_signatures
  )
  scope_kind <- if (any(vapply(candidate_results, function(result) {
    is.data.frame(result$report) && "unit_id" %in% colnames(result$report)
  }, logical(1)))) "expression_unit" else "candidate_set"
  scope_identity <- if (identical(scope_kind, "expression_unit")) {
    unit_ids <- unique(unlist(lapply(candidate_results, function(result) {
      if (is.data.frame(result$report) && "unit_id" %in% colnames(result$report)) {
        as.character(result$report$unit_id)
      } else character()
    }), use.names = FALSE))
    paste0("PR-03:expression-unit:", paste(unit_ids, collapse = "|"))
  } else {
    "PR-03:supplementary-candidate-set"
  }
  aggregate_consistency_fact <- derive_aggregate_consistency_fact(
    scope_identity, scope_kind, "PR-03", assessments,
    aggregate_evidence
  )
  aggregate_validation <- validate_aggregate_consistency_fact(
    aggregate_consistency_fact, scope_identity, scope_kind, "PR-03",
    assessments, aggregate_evidence
  )
  if (!isTRUE(aggregate_validation$valid)) {
    stop("Supplementary candidate set received an invalid aggregate fact.")
  }
  valid_candidates <- if (identical(
    aggregate_consistency_fact$outcome, "accepted"
  )) {
    aggregate_consistency_fact$admissible_member_sets[[1L]]
  } else {
    aggregate_consistency_fact$reason_member_identities
  }
  if (identical(aggregate_consistency_fact$outcome, "accepted")) {
    return(list(
      status = "accepted", selected_candidate = NA_character_,
      valid_candidates = valid_candidates,
      all_valid_candidates = valid_candidates,
      duplicate_candidates = if (length(valid_candidates) > 1L) {
        sort(valid_candidates)
      } else NULL,
      aggregate_consistency_fact = aggregate_consistency_fact,
      aggregate_evidence = aggregate_evidence
    ))
  }
  legacy_status <- switch(
    aggregate_consistency_fact$outcome,
    not_available = "not_available",
    ambiguous = "ambiguous",
    "validation_failed"
  )
  list(
    status = legacy_status, selected_candidate = NA_character_,
    valid_candidates = valid_candidates,
    all_valid_candidates = valid_candidates,
    aggregate_consistency_fact = aggregate_consistency_fact,
    aggregate_evidence = aggregate_evidence
  )
}

build_supplementary_owner_c_bindings <- function(
    candidate_results, aggregate_consistency_fact, aggregate_evidence,
    selection_scope_id, scope_kind, unit_ordinal = 1L,
    unit_id = NA_character_, inventory = data.frame()) {
  assessment_members <- aggregate_consistency_fact$member_assessment_identities
  owner_a_contexts <- list()
  member_bindings <- stats::setNames(character(length(assessment_members)),
                                    assessment_members)
  for (member in assessment_members) {
    result <- candidate_results[[member]]
    binding_id <- paste("A", selection_scope_id, member, sep = "::")
    route_evidence <- result$candidate_assessment$scientific_evidence
    owner_a_contexts[[binding_id]] <- bind_owner_a_resolution_context(
      binding_id, result$candidate_assessment,
      result$parsed$parsed_candidate %||% NULL, result$mapping_fact %||% NULL,
      result$integrity_fact %||% NULL, result$scale_fact %||% NULL,
      result$scale_evidence_bundle %||% NULL, route_evidence
    )
    member_bindings[[member]] <- binding_id
  }
  binding_b <- paste("B", selection_scope_id, sep = "::")
  owner_b_contexts <- list()
  owner_b_contexts[[binding_b]] <- bind_owner_b_resolution_context(
    binding_b, aggregate_consistency_fact, member_bindings,
    aggregate_evidence
  )
  admissible <- if (identical(
    aggregate_consistency_fact$outcome, "accepted"
  )) unique(unlist(
    aggregate_consistency_fact$admissible_member_sets, use.names = FALSE
  )) else character()
  source_records <- empty_source_identity_records()
  if (length(admissible)) {
    rows <- lapply(admissible, function(member) {
      result <- candidate_results[[member]]
      inventory_row <- if (is.data.frame(inventory) && nrow(inventory) &&
          "file_name" %in% names(inventory)) {
        inventory[inventory$file_name == member, , drop = FALSE]
      } else data.frame()
      source_url <- result$source_url %||% if (
        nrow(inventory_row) && "url" %in% names(inventory_row)
      ) inventory_row$url[[1L]] else NA_character_
      source_path <- result$source_path %||% NA_character_
      data.frame(
        selection_scope_id = selection_scope_id,
        unit_ordinal = as.integer(unit_ordinal), unit_id = unit_id,
        member_identity = member, candidate_identity = member,
        source_url = source_url,
        archive_member_path = result$archive_member_path %||% NA_character_,
        source_sha256 = result$source_sha256 %||% if (
          length(source_path) == 1L && !is.na(source_path) &&
            file.exists(source_path)
        ) sha256_file_machine(source_path) else NA_character_,
        inventory_provenance = if (
          nrow(inventory_row) && "provenance" %in% names(inventory_row)
        ) inventory_row$provenance[[1L]] else NA_character_,
        stringsAsFactors = FALSE
      )
    })
    source_records <- do.call(rbind, rows)
    rownames(source_records) <- NULL
  }
  list(
    owner_a_contexts = owner_a_contexts,
    owner_b_contexts = owner_b_contexts,
    source_identity_records = source_records,
    member_assessment_binding_ids = member_bindings
  )
}

build_multi_supplementary_owner_c_bindings <- function(
    unit_candidate_results, unit_selections, expression_units,
    gse_aggregate_consistency_fact, gse_aggregate_evidence,
    inventory = data.frame()) {
  owner_a_contexts <- list()
  owner_b_contexts <- list()
  source_records <- empty_source_identity_records()
  gse_member_bindings <- character()
  for (unit_index in seq_along(expression_units)) {
    unit <- expression_units[[unit_index]]
    selection <- unit_selections[[unit_index]]
    bindings <- build_supplementary_owner_c_bindings(
      unit_candidate_results[[unit_index]],
      selection$aggregate_consistency_fact, selection$aggregate_evidence,
      paste0("PR-03:expression-unit:", unit$unit_id),
      "expression_unit", unit_index, unit$unit_id, inventory
    )
    owner_a_contexts <- c(owner_a_contexts, bindings$owner_a_contexts)
    owner_b_contexts <- c(owner_b_contexts, bindings$owner_b_contexts)
    source_records <- rbind(source_records, bindings$source_identity_records)
    for (member in names(bindings$member_assessment_binding_ids)) {
      gse_member_bindings[[paste(unit$unit_id, member, sep = "::")]] <-
        bindings$member_assessment_binding_ids[[member]]
    }
  }
  gse_binding <- paste0(
    "B::", gse_aggregate_consistency_fact$scope_identity
  )
  owner_b_contexts[[gse_binding]] <- bind_owner_b_resolution_context(
    gse_binding, gse_aggregate_consistency_fact, gse_member_bindings,
    gse_aggregate_evidence
  )
  list(
    owner_a_contexts = owner_a_contexts,
    owner_b_contexts = owner_b_contexts,
    source_identity_records = source_records
  )
}



# ============================================================================
# STAGE 1 EXPRESSION-UNIT CONTRACT -- PURE CONTROL-PLANE HELPERS
# ============================================================================

STAGE1_SCHEMA_ID <- "sop-geo-001/expression-units/1"
STAGE1_NCBI_SOURCE_NAME <-
  "NCBI GEO uniformly computed RNA-seq counts"


stage1_source_instance_identity <- function(file_sha256) {
  digests <- sort(unique(tolower(as.character(file_sha256))))
  if (!length(digests) || anyNA(digests) ||
      any(!grepl("^[0-9a-f]{64}$", digests))) {
    stop("Source-instance constituent checksums are invalid.")
  }
  digest <- stage1_sha256_text(paste(digests, collapse = "\n"))
  list(
    source_instance_id = paste0("SRC__", substring(digest, 1L, 16L)),
    source_digest_sha256 = digest,
    constituent_sha256 = digests
  )
}








stage1_species_support <- function(taxid) {
  taxid <- as.integer(taxid)
  gene_level <- taxid %in% c(9606L, 10090L)
  list(
    taxid = taxid,
    organism = switch(
      as.character(taxid), `9606` = "Homo sapiens", `10090` = "Mus musculus",
      `10116` = "Rattus norvegicus", `7955` = "Danio rerio", "other"
    ),
    annotation_level = if (gene_level) "gene_level" else "feature_level",
    gene_level_supported = gene_level,
    support_note = if (gene_level) {
      "Fixed-reference gene-level support."
    } else {
      "Feature-level only; no fixed gene-level reference claim."
    }
  )
}

stage1_json_escape_bytes <- function(value) {
  if (!is.raw(value)) stop("JSON byte escaping requires a raw vector.")
  if (!length(value)) return("")
  escaped <- raw()
  for (byte in as.integer(value)) {
    replacement <- switch(
      as.character(byte),
      `8` = "\\b", `9` = "\\t", `10` = "\\n", `12` = "\\f",
      `13` = "\\r", `34` = '\\"', `92` = "\\\\", NULL
    )
    if (is.null(replacement) && byte < 32L) {
      replacement <- sprintf("\\u%04x", byte)
    }
    escaped <- c(
      escaped,
      if (is.null(replacement)) as.raw(byte) else charToRaw(replacement)
    )
  }
  rawToChar(escaped)
}

stage1_json_escape <- function(value) {
  value <- enc2utf8(as.character(value))
  stage1_json_escape_bytes(charToRaw(value))
}

stage1_json_encode <- function(value, indent = 0L) {
  spacing <- function(n) paste(rep(" ", n), collapse = "")
  next_indent <- indent + 2L
  if (is.null(value)) return("null")
  if (is.data.frame(value)) {
    rows <- lapply(seq_len(nrow(value)), function(i) {
      as.list(value[i, , drop = FALSE])
    })
    return(stage1_json_encode(rows, indent))
  }
  if (is.list(value)) {
    if (!length(value)) return("[]")
    named <- !is.null(names(value)) && all(nzchar(names(value)))
    pieces <- if (named) {
      vapply(seq_along(value), function(i) {
        paste0(
          spacing(next_indent), '"', stage1_json_escape(names(value)[[i]]),
          '": ', stage1_json_encode(value[[i]], next_indent)
        )
      }, character(1))
    } else {
      vapply(value, function(item) {
        paste0(spacing(next_indent), stage1_json_encode(item, next_indent))
      }, character(1))
    }
    return(paste0(
      if (named) "{" else "[", "\n", paste(pieces, collapse = ",\n"),
      "\n", spacing(indent), if (named) "}" else "]"
    ))
  }
  if (length(value) > 1L) {
    return(stage1_json_encode(as.list(value), indent))
  }
  if (!length(value) || is.na(value)) return("null")
  if (is.logical(value)) return(if (isTRUE(value)) "true" else "false")
  if (is.numeric(value)) {
    if (!is.finite(value)) stop("JSON serialization refuses non-finite numbers.")
    return(format(value, scientific = FALSE, trim = TRUE, digits = 15L))
  }
  paste0('"', stage1_json_escape(value), '"')
}

stage1_write_json <- function(value, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  if (!dir.exists(dirname(path))) stop("Could not create JSON destination directory.")
  temporary <- tempfile(paste0(".", basename(path), "."), dirname(path))
  on.exit(unlink(temporary, force = TRUE), add = TRUE)
  writeLines(c(stage1_json_encode(value), ""), temporary, useBytes = TRUE)
  if (file.exists(path)) unlink(path, force = TRUE)
  if (!isTRUE(file.rename(temporary, path))) {
    stop("Could not atomically publish JSON record: ", path)
  }
  invisible(path)
}

stage1_write_tsv <- function(value, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  utils::write.table(
    value, file = path, sep = "\t", quote = FALSE, row.names = FALSE,
    col.names = TRUE, na = "", fileEncoding = "UTF-8"
  )
  if (!file.exists(path)) stop("Could not write Stage 1 TSV record: ", path)
  invisible(path)
}

stage1_source_inventory <- function(source_root, selected_paths = character()) {
  files <- sort(list.files(
    source_root, recursive = TRUE, full.names = TRUE, all.files = TRUE,
    no.. = TRUE
  ))
  files <- files[file.exists(files) & !dir.exists(files)]
  selected_paths <- normalizePath(
    selected_paths[file.exists(selected_paths)], winslash = "/", mustWork = TRUE
  )
  if (!length(files)) {
    return(data.frame(
      original_filename = character(), relative_path = character(),
      source_url = character(), downloaded_at = character(),
      byte_size = numeric(), sha256 = character(), archive_member_path = character(),
      parent_archive_sha256 = character(), scientific_state = character(),
      stringsAsFactors = FALSE
    ))
  }
  normalized <- normalizePath(files, winslash = "/", mustWork = TRUE)
  data.frame(
    original_filename = basename(files),
    relative_path = substring(
      normalized, nchar(normalizePath(dirname(source_root), winslash = "/")) + 2L
    ),
    source_url = NA_character_,
    downloaded_at = format(file.info(files)$mtime, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    byte_size = unname(file.info(files)$size),
    sha256 = vapply(files, sha256_file_machine, character(1)),
    archive_member_path = NA_character_, parent_archive_sha256 = NA_character_,
    scientific_state = ifelse(
      normalized %in% selected_paths, "SELECTED_CONSTITUENT", "PRESERVED_CANDIDATE_OR_METADATA"
    ),
    stringsAsFactors = FALSE
  )
}

stage1_copy_role <- function(source, destination) {
  if (is.null(source) || length(source) != 1L || is.na(source) ||
      !file.exists(source) || dir.exists(source)) return(NA_character_)
  dir.create(dirname(destination), recursive = TRUE, showWarnings = FALSE)
  if (!isTRUE(file.copy(source, destination, overwrite = FALSE, copy.mode = TRUE))) {
    stop("Could not retain expression-unit artifact role: ", basename(destination))
  }
  destination
}

stage1_write_gzip_tsv <- function(value, path) {
  if (!is.data.frame(value) || anyDuplicated(colnames(value))) {
    stop("Compressed Stage 1 TSV requires a data frame with unique columns.")
  }
  values <- unlist(value, use.names = FALSE)
  values <- values[!is.na(values)]
  if (any(grepl("[\t\r\n]", values))) {
    stop("Compressed Stage 1 TSV values cannot contain tabs or line breaks.")
  }
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  connection <- gzfile(path, open = "wt", encoding = "UTF-8")
  on.exit(close(connection), add = TRUE)
  utils::write.table(
    value, file = connection, sep = "\t", quote = FALSE, row.names = FALSE,
    col.names = TRUE, na = "", eol = "\n"
  )
  if (!file.exists(path)) stop("Could not write compressed Stage 1 TSV: ", path)
  invisible(path)
}

stage1_resolved_annotation_mapping <- function(annotation, collapsed = NULL) {
  if (!is.data.frame(annotation) || !"feature_row_id" %in% colnames(annotation)) {
    stop("Annotation mapping projection requires feature_row_id.")
  }
  feature_row_id <- as.character(annotation$feature_row_id)
  if (!length(feature_row_id) || anyNA(feature_row_id) ||
      any(!nzchar(feature_row_id)) || anyDuplicated(feature_row_id)) {
    stop("Annotation mapping feature rows must be unique and non-empty.")
  }
  get_field <- function(name, fallback = NA_character_) {
    if (name %in% colnames(annotation)) {
      return(as.character(annotation[[name]]))
    }
    rep(fallback, nrow(annotation))
  }
  source_feature_id <- get_field("original_feature_id")
  source_feature_id[is.na(source_feature_id) | !nzchar(source_feature_id)] <-
    feature_row_id[is.na(source_feature_id) | !nzchar(source_feature_id)]
  gene_key <- get_field("gene_key")
  gene_symbol <- get_field("official_gene_symbol")
  fallback_symbol <- get_field("gene_symbol")
  gene_symbol[is.na(gene_symbol) | !nzchar(gene_symbol)] <-
    fallback_symbol[is.na(gene_symbol) | !nzchar(gene_symbol)]
  original_status <- tolower(get_field("mapping_status"))
  mapping_status <- ifelse(
    original_status %in% c("concordant", "reference_mapped", "resolved"),
    "resolved",
    ifelse(original_status %in% c("ambiguous", "conflict"), "ambiguous",
           ifelse(original_status %in% c("excluded"), "excluded", "unresolved"))
  )
  reference_id <- get_field("annotation_reference_id")
  mapping_basis <- ifelse(
    original_status %in% c("concordant", "reference_mapped"),
    ifelse(!is.na(reference_id) & nzchar(reference_id),
           "annotation_reference_crosswalk", "stable_gene_key_v1"),
    ifelse(original_status == "conflict", "source_reference_conflict",
           ifelse(original_status == "ambiguous", "source_mapping_ambiguous",
                  ifelse(original_status == "missing_snapshot",
                         "fixed_reference_missing",
                         "source_feature_unresolved")))
  )
  reason_code <- rep(NA_character_, nrow(annotation))
  reason_code[original_status == "conflict"] <- "MAPPING_CONFLICT"
  reason_code[original_status == "ambiguous"] <- "MAPPING_AMBIGUOUS"
  reason_code[original_status %in% c("unmapped", "missing_snapshot") |
                is.na(original_status) | !nzchar(original_status)] <-
    "MAPPING_UNRESOLVED"
  reason_code[original_status == "excluded"] <- "MAPPING_EXCLUDED"
  collapse_disposition <- rep("not_applicable", nrow(annotation))
  if (is.null(collapsed)) {
    collapse_disposition[mapping_status != "resolved"] <- "excluded"
  } else if (is.list(collapsed) && is.data.frame(collapsed$contributors)) {
    contributors <- collapsed$contributors
    if (!all(c("feature_row_id", "contribution_role") %in%
             colnames(contributors))) {
      stop("Collapse contributor facts are incomplete.")
    }
    contributor_rows <- match(feature_row_id, as.character(contributors$feature_row_id))
    available <- !is.na(contributor_rows)
    collapse_disposition[available] <- ifelse(
      as.character(contributors$contribution_role[contributor_rows[available]]) ==
        "not_selected_probe", "excluded", "contributed"
    )
    reason_code[available & collapse_disposition == "excluded"] <-
      "COLLAPSE_NON_SELECTED_PROBE"
    collapse_disposition[!available & mapping_status != "resolved"] <- "excluded"
  }
  mapping <- data.frame(
    feature_row_id = feature_row_id,
    source_feature_id = source_feature_id,
    gene_key = gene_key,
    gene_symbol = gene_symbol,
    mapping_status = mapping_status,
    mapping_basis = mapping_basis,
    collapse_disposition = collapse_disposition,
    reason_code = reason_code,
    stringsAsFactors = FALSE
  )
  if (nrow(mapping) != nrow(annotation) ||
      anyDuplicated(mapping$feature_row_id)) {
    stop("Annotation mapping does not cover feature rows exactly once.")
  }
  mapping
}

stage1_validate_terminal_projection <- function(terminal_projection) {
  if (!is.list(terminal_projection) || !identical(
    names(terminal_projection),
    c("terminal_status", "exit_code", "reason_codes", "success_marker")
  ) || !terminal_projection$terminal_status %in%
      c("SUCCESS", "STOPPED_FOR_REVIEW", "FAILED") ||
      !is.integer(terminal_projection$exit_code) ||
      length(terminal_projection$exit_code) != 1L ||
      !is.character(terminal_projection$reason_codes) ||
      !is.logical(terminal_projection$success_marker) ||
      length(terminal_projection$success_marker) != 1L ||
      !identical(
        terminal_projection$success_marker,
        identical(terminal_projection$terminal_status, "SUCCESS")
      )) {
    stop("Stage-1 publisher requires one validated Owner D terminal projection.")
  }
  terminal_projection
}

stage1_publish_single_unit_contract <- function(
    project_root, gse_id, run_id, script_sha256, population_facts,
    unit_bundle, sample_mapping, mapping_fact, taxid, assay_class, route_id, source_id,
    source_display_name, selected_source_paths, scale, feature_identity_type,
    reference_identity, annotation_level, role_paths, terminal_projection,
    reference_snapshot_identity = NA_character_) {
  terminal_projection <- stage1_validate_terminal_projection(
    terminal_projection
  )
  validate_authoritative_population_unit_facts(
    population_facts, unit_bundle
  )
  if (!isTRUE(validate_validated_gsm_mapping_fact(mapping_fact)$valid)) {
    stop("Single-unit publisher requires one validated mapping fact.")
  }
  if (length(unit_bundle$units) != 1L ||
      !identical(unit_bundle$gse_id, gse_id)) {
    stop("Single-unit publisher requires one matching authoritative unit.")
  }
  authoritative_roster <- population_facts$authoritative_roster
  in_scope_roster <- population_facts$in_scope_roster
  excluded_manifest <- population_facts$excluded_manifest
  unit_fact <- unit_bundle$units[[1L]]
  identity <- list(
    unit_id = unit_fact$unit_id,
    unit_digest_sha256 = unit_fact$unit_digest_sha256,
    gsm_roster = unit_fact$gsm_roster
  )
  platform_accession <- unit_fact$platform_accession
  processing_semantics <- unit_fact$processing_semantics
  organism <- unit_fact$organism_boundary
  source_inventory <- stage1_source_inventory(
    file.path(project_root, "00_source"), selected_source_paths
  )
  constituent <- source_inventory$sha256[
    source_inventory$scientific_state == "SELECTED_CONSTITUENT"
  ]
  if (!length(constituent)) {
    stop("No exact selected source constituent was bound to the unit.")
  }
  source_instance <- stage1_source_instance_identity(constituent)
  annotation_root <- file.path(project_root, "02_annotation")
  dir.create(annotation_root, recursive = TRUE, showWarnings = FALSE)
  if (!dir.exists(annotation_root)) {
    stop("Could not create single-unit annotation directory.")
  }
  identity_destination <- file.path(annotation_root, "sample_identity_map.tsv")
  if (is.na(stage1_copy_role(
    role_paths$sample_identity_map %||% NA_character_, identity_destination
  ))) {
    stop("A required single-unit identity map was not materialized.")
  }
  mapping_destination <- file.path(
    annotation_root, "resolved_annotation_mapping.tsv.gz"
  )
  if (!file.exists(mapping_destination)) {
    stop("A required single-unit annotation mapping was not materialized.")
  }
  expression_roles <- c(
    role_paths$feature_level_matrix %||% NA_character_,
    role_paths$gene_level_matrix %||% NA_character_,
    role_paths$log2_visualization_matrix %||% NA_character_
  )
  expression_roles <- expression_roles[
    !is.na(expression_roles) & nzchar(expression_roles)
  ]
  if (length(expression_roles) && any(!file.exists(expression_roles))) {
    stop("A single-unit expression artifact is missing.")
  }
  selected_sources <- source_inventory[
    source_inventory$scientific_state == "SELECTED_CONSTITUENT", , drop = FALSE
  ]
  source_references <- selected_sources[, c(
    "original_filename", "relative_path", "byte_size", "sha256"
  ), drop = FALSE]
  stage1_write_tsv(
    source_references, file.path(annotation_root, "source_file_references.tsv")
  )

  single_feature_path <- file.path(
    "03_expression", paste0(gse_id, "_feature_expression_matrix.tsv")
  )
  single_gene_path <- file.path(
    "03_expression", paste0(gse_id, "_gene_expression_matrix.tsv")
  )
  single_log2_path <- file.path(
    "03_expression", paste0(gse_id, "_log2_visualization_matrix.tsv")
  )
  artifacts <- list(
    feature_expression_matrix = single_feature_path,
    sample_identity_map = "02_annotation/sample_identity_map.tsv",
    source_file_references = "02_annotation/source_file_references.tsv",
    resolved_annotation_mapping =
      "02_annotation/resolved_annotation_mapping.tsv.gz"
  )
  if (!is.null(role_paths$gene_level_matrix) &&
      length(role_paths$gene_level_matrix) &&
      !is.na(role_paths$gene_level_matrix) &&
      nzchar(role_paths$gene_level_matrix)) {
    artifacts$gene_expression_matrix <- single_gene_path
  }
  if (!is.null(role_paths$log2_visualization_matrix) &&
      length(role_paths$log2_visualization_matrix) &&
      !is.na(role_paths$log2_visualization_matrix) &&
      nzchar(role_paths$log2_visualization_matrix)) {
    artifacts$log2_visualization_matrix <- single_log2_path
  }

  unit_manifest <- list(
    schema_id = STAGE1_SCHEMA_ID, unit_id = identity$unit_id,
    unit_digest_sha256 = identity$unit_digest_sha256,
    unit_ordinal = unit_fact$unit_ordinal,
    gse_id = gse_id, organism = organism, taxid = as.integer(taxid),
    assay_class = assay_class, platform_accession = platform_accession,
    processing_semantics = processing_semantics,
    experiment_membership_authority =
      unit_fact$experiment_membership_authority,
    gsm_roster = identity$gsm_roster, gsm_count = unit_fact$gsm_count,
    route_id = route_id, source_id = source_id,
    source_display_name = source_display_name,
    source_instance_id = source_instance$source_instance_id,
    source_instance_digest_sha256 = source_instance$source_digest_sha256,
    source_type = if (identical(route_id, "PR-01")) "series_matrix" else
      if (identical(route_id, "PR-02")) "uniform_counts" else "author_source",
    source_files = as.list(source_references$relative_path),
    scale_id = scale$scale_id, scale_label = scale$scale_label,
    source_declared_scale = scale$source_declared_wording,
    transform_state = scale$transform_state,
    feature_identity_type = feature_identity_type,
    reference_identity = reference_identity, annotation_level = annotation_level,
    unit_completeness = "COMPLETE", source_preservation_state = "PRESERVED",
    artifacts = artifacts,
    provenance = list(
      original_headers_preserved = TRUE, original_feature_order_preserved = TRUE,
      canonical_sample_headers = TRUE, source_digest_sha256 = source_instance$source_digest_sha256
    )
  )
  stage1_write_json(unit_manifest, file.path(annotation_root, "unit_manifest.json"))

  canonical_mapping <- data.frame(
    original_header = as.character(sample_mapping$expression_column),
    gsm = toupper(as.character(sample_mapping$geo_accession)),
    stringsAsFactors = FALSE
  )
  projection <- mapping_fact$identity_projection_mapping
  projection_rows <- match(
    paste(canonical_mapping$original_header, canonical_mapping$gsm, sep = "\034"),
    paste(projection$original_header, projection$gsm, sep = "\034")
  )
  if (anyNA(projection_rows)) {
    stop("Single-unit publisher mapping fact lacks identity provenance.")
  }
  identity_method <- as.character(
    projection$identity_method[projection_rows]
  )
  metadata_rows <- sample_mapping$metadata_row
  manifest <- data.frame(
    gse_id = gse_id, gsm = authoritative_roster,
    scope_state = ifelse(authoritative_roster %in% in_scope_roster, "IN_SCOPE", "EXCLUDED"),
    scope_reason = NA_character_, unit_id = NA_character_,
    platform_accession = NA_character_, assay_class = NA_character_,
    identity_method = NA_character_, identity_field = NA_character_,
    original_header = NA_character_, route_id = NA_character_,
    source_id = NA_character_, delivery_state = NA_character_,
    stringsAsFactors = FALSE
  )
  in_rows <- match(in_scope_roster, manifest$gsm)
  mapping_rows <- match(in_scope_roster, canonical_mapping$gsm)
  manifest$unit_id[in_rows] <- identity$unit_id
  manifest$platform_accession[in_rows] <- platform_accession
  manifest$assay_class[in_rows] <- assay_class
  manifest$identity_method[in_rows] <- identity_method[mapping_rows]
  manifest$identity_field[in_rows] <- ifelse(
    identity_method[mapping_rows] == "direct_gsm_token", NA_character_,
    as.character(sample_mapping$match_field[mapping_rows])
  )
  manifest$original_header[in_rows] <- canonical_mapping$original_header[mapping_rows]
  manifest$route_id[in_rows] <- route_id
  manifest$source_id[in_rows] <- source_id
  manifest$delivery_state[in_rows] <- "FINAL"
  excluded <- setdiff(authoritative_roster, in_scope_roster)
  if (length(excluded)) {
    excluded_rows <- match(excluded, manifest$gsm)
    reasons <- rep("OUT_OF_SCOPE_ASSAY", length(excluded))
    if (is.data.frame(excluded_manifest) && all(c("gsm", "scope_reason") %in%
        colnames(excluded_manifest))) {
      reason_rows <- match(excluded, toupper(as.character(excluded_manifest$gsm)))
      available <- !is.na(reason_rows)
      reasons[available] <- as.character(excluded_manifest$scope_reason[reason_rows[available]])
    }
    manifest$scope_reason[excluded_rows] <- reasons
    manifest$delivery_state[excluded_rows] <- "EXCLUDED"
  }
  stage1_write_tsv(manifest, file.path(project_root, stage1_delivery_paths()$gsm_manifest))
  stage1_write_tsv(source_inventory, file.path(project_root, stage1_delivery_paths()$source_manifest))

  terminal <- list(
    terminal_status = terminal_projection$terminal_status,
    exit_code = terminal_projection$exit_code,
    reason_codes = as.list(terminal_projection$reason_codes)
  )
  gse_manifest <- list(
    gse_id = gse_id, schema_id = STAGE1_SCHEMA_ID,
    authoritative_roster = authoritative_roster,
    in_scope_roster = in_scope_roster,
    excluded_roster = setdiff(authoritative_roster, in_scope_roster),
    expression_units = list(list(
      unit_id = identity$unit_id, unit_ordinal = 1L,
      gsm_roster = identity$gsm_roster, route_id = route_id,
      source_id = source_id, unit_completeness = "COMPLETE"
    )),
    gse_completeness = list(
      state = "COMPLETE", authoritative_count = length(authoritative_roster),
      in_scope_count = length(in_scope_roster), excluded_count = length(excluded),
      delivered_count = length(in_scope_roster), union_equals_in_scope = TRUE,
      units_disjoint = TRUE
    ),
    terminal_status = terminal$terminal_status, exit_code = terminal$exit_code,
    reason_codes = terminal$reason_codes,
    source_inventory = stage1_delivery_paths()$source_manifest,
    provenance = list(
      gsm_manifest = stage1_delivery_paths()$gsm_manifest,
      unit_manifest = "02_annotation/unit_manifest.json"
    ),
    reference_snapshot_identity = reference_snapshot_identity,
    run_identity = run_id,
    software_tree_identity = list(
      script_sha256 = script_sha256,
      git_tree = SOFTWARE_TREE_IDENTITY
    )
  )
  stage1_write_json(gse_manifest, file.path(project_root, stage1_delivery_paths()$gse_manifest))
  stage1_write_json(c(
    list(gse_id = gse_id, schema_id = STAGE1_SCHEMA_ID), terminal,
    list(completed_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))
  ), file.path(project_root, stage1_delivery_paths()$run_status))
  invisible(list(
    unit_id = identity$unit_id, unit_manifest = unit_manifest,
    gse_manifest = gse_manifest
  ))
}

stage1_publish_multi_unit_contract <- function(
    project_root, gse_id, run_id, script_sha256, population_facts,
    unit_bundle, units, sample_mapping, mapping_fact,
    assay_class, route_id, source_id,
    selected_source_paths,
    terminal_projection,
    reference_snapshot_identity = NA_character_) {
  terminal_projection <- stage1_validate_terminal_projection(
    terminal_projection
  )
  validate_authoritative_population_unit_facts(
    population_facts, unit_bundle
  )
  if (!isTRUE(validate_validated_gsm_mapping_fact(mapping_fact)$valid)) {
    stop("Multi-unit publisher requires one validated mapping fact.")
  }
  authoritative_roster <- population_facts$authoritative_roster
  in_scope_roster <- population_facts$in_scope_roster
  excluded_manifest <- population_facts$excluded_manifest
  scientific_units <- unit_bundle$units
  if (!identical(unit_bundle$gse_id, gse_id) ||
      !is.list(units) || length(units) < 2L ||
      length(units) != length(scientific_units)) {
    stop("Multi-unit publisher requires at least two units.")
  }
  source_inventory <- stage1_source_inventory(
    file.path(project_root, "00_source"), selected_source_paths
  )
  constituent <- source_inventory$sha256[
    source_inventory$scientific_state == "SELECTED_CONSTITUENT"
  ]
  if (!length(constituent)) {
    stop("No exact selected source constituent was bound to the units.")
  }
  unit_summaries <- vector("list", length(units))
  manifest_units <- vector("list", length(units))
  all_unit_ids <- character(length(units))
  require_unit_fact <- function(unit, field) {
    value <- unit[[field]]
    if (is.null(value) || !length(value) || anyNA(value) ||
        any(!nzchar(trimws(as.character(value))))) {
      stage1_stop_review(
        "EXPRESSION_UNIT_FACT_INCOMPLETE",
        paste0(
          "Multi-unit publication requires unit-local field '", field,
          "' for unit ", unit$unit_id, "."
        )
      )
    }
    value
  }
  for (i in seq_along(units)) {
    unit <- units[[i]]
    unit_fact <- scientific_units[[i]]
    if (!identical(unit$unit_id, unit_fact$unit_id) ||
        !identical(unit$gsm_roster, unit_fact$gsm_roster)) {
      stop("Delivery unit does not match its authoritative scientific unit.")
    }
    identity <- list(
      unit_id = unit_fact$unit_id,
      unit_digest_sha256 = unit_fact$unit_digest_sha256,
      gsm_roster = unit_fact$gsm_roster
    )
    all_unit_ids[[i]] <- identity$unit_id
    unit_source_paths <- unit$selected_source_paths %||% selected_source_paths
    unit_source_paths <- unit_source_paths[file.exists(unit_source_paths)]
    unit_source_sha256 <- vapply(
      unit_source_paths, sha256_file_machine, character(1)
    )
    selected_sources <- source_inventory[
      source_inventory$sha256 %in% unit_source_sha256, , drop = FALSE
    ]
    if (!nrow(selected_sources)) {
      stop("An expression unit lacks an exact selected source constituent.")
    }
    source_instance <- stage1_source_instance_identity(
      selected_sources$sha256
    )
    unit_route_id <- require_unit_fact(unit, "route_id")
    unit_source_id <- require_unit_fact(unit, "source_id")
    unit_source_display_name <- require_unit_fact(
      unit, "source_display_name"
    )
    unit_scale <- require_unit_fact(unit, "scale")
    unit_feature_identity_type <- require_unit_fact(
      unit, "feature_identity_type"
    )
    unit_reference_identity <- require_unit_fact(
      unit, "reference_identity"
    )
    unit_annotation_level <- require_unit_fact(
      unit, "annotation_level"
    )
    unit_organism <- require_unit_fact(unit, "organism")
    unit_taxid <- as.integer(unit$taxid)
    unit_annotation_dir <- file.path(
      project_root, "02_annotation", identity$unit_id
    )
    expression_dir <- file.path(project_root, "03_expression")
    dir.create(unit_annotation_dir, recursive = TRUE, showWarnings = FALSE)
    dir.create(expression_dir, recursive = TRUE, showWarnings = FALSE)
    if (!dir.exists(unit_annotation_dir) || !dir.exists(expression_dir)) {
      stop("Could not create multi-unit delivery directories.")
    }
    role_destinations <- c(
      feature_level_matrix = file.path(
        expression_dir,
        paste0(identity$unit_id, "__feature_expression_matrix.tsv")
      ),
      sample_identity_map = file.path(
        unit_annotation_dir, "sample_identity_map.tsv"
      ),
      feature_annotation = file.path(
        unit_annotation_dir, "resolved_annotation_mapping.tsv.gz"
      ),
      gene_level_matrix = file.path(
        expression_dir,
        paste0(identity$unit_id, "__gene_expression_matrix.tsv")
      ),
      log2_visualization_matrix = file.path(
        expression_dir,
        paste0(identity$unit_id, "__log2_visualization_matrix.tsv")
      )
    )
    copied_roles <- lapply(names(role_destinations), function(role) {
      stage1_copy_role(
        unit$role_paths[[role]] %||% NA_character_, role_destinations[[role]]
      )
    })
    names(copied_roles) <- names(role_destinations)
    required_roles <- c(
      "feature_level_matrix", "sample_identity_map", "feature_annotation"
    )
    if (anyNA(unlist(copied_roles[required_roles], use.names = FALSE))) {
      stop("A required multi-unit artifact role was not materialized.")
    }
    source_references <- selected_sources[, c(
      "original_filename", "relative_path", "byte_size", "sha256"
    ), drop = FALSE]
    stage1_write_tsv(
      source_references,
      file.path(unit_annotation_dir, "source_file_references.tsv")
    )
    artifacts <- list(
      feature_expression_matrix = file.path(
        "03_expression",
        paste0(identity$unit_id, "__feature_expression_matrix.tsv")
      ),
      sample_identity_map = file.path(
        "02_annotation", identity$unit_id, "sample_identity_map.tsv"
      ),
      source_file_references = file.path(
        "02_annotation", identity$unit_id, "source_file_references.tsv"
      ),
      resolved_annotation_mapping = file.path(
        "02_annotation", identity$unit_id,
        "resolved_annotation_mapping.tsv.gz"
      )
    )
    if (!is.na(copied_roles$gene_level_matrix)) {
      artifacts$gene_expression_matrix <- file.path(
        "03_expression",
        paste0(identity$unit_id, "__gene_expression_matrix.tsv")
      )
    }
    if (!is.na(copied_roles$log2_visualization_matrix)) {
      artifacts$log2_visualization_matrix <- file.path(
        "03_expression",
        paste0(identity$unit_id, "__log2_visualization_matrix.tsv")
      )
    }
    unit_manifest <- list(
      schema_id = STAGE1_SCHEMA_ID, unit_id = identity$unit_id,
      unit_digest_sha256 = identity$unit_digest_sha256,
      unit_ordinal = as.integer(i), gse_id = gse_id,
      organism = unit_organism, taxid = unit_taxid, assay_class = assay_class,
      platform_accession = unit_fact$platform_accession,
      processing_semantics = unit_fact$processing_semantics,
      experiment_membership_authority =
        unit_fact$experiment_membership_authority,
      gsm_roster = identity$gsm_roster, gsm_count = unit_fact$gsm_count,
      route_id = unit_route_id, source_id = unit_source_id,
      source_display_name = unit_source_display_name,
      source_instance_id = source_instance$source_instance_id,
      source_instance_digest_sha256 = source_instance$source_digest_sha256,
      source_type = if (identical(unit_route_id, "PR-02")) "uniform_counts" else
        "author_source",
      source_files = as.list(source_references$relative_path),
      source_column_projection = unit$source_column_projection %||%
        identity$gsm_roster,
      scale_id = unit_scale$scale_id, scale_label = unit_scale$scale_label,
      source_declared_scale = unit_scale$source_declared_wording,
      transform_state = unit_scale$transform_state,
      feature_identity_type = unit_feature_identity_type,
      reference_identity = unit_reference_identity,
      annotation_level = unit_annotation_level,
      unit_completeness = "COMPLETE", source_preservation_state = "PRESERVED",
      artifacts = artifacts,
      provenance = list(
        original_source_file_preserved = TRUE,
        original_source_column_order_preserved = TRUE,
        derived_columns_are_canonical_gsm = TRUE,
        source_digest_sha256 = source_instance$source_digest_sha256,
        identity_projection = unit$identity_projection_provenance %||% list()
      )
    )
    stage1_write_json(
      unit_manifest, file.path(unit_annotation_dir, "unit_manifest.json")
    )
    manifest_units[[i]] <- unit_manifest
    unit_summaries[[i]] <- list(
      unit_id = identity$unit_id, unit_ordinal = as.integer(i),
      gsm_roster = identity$gsm_roster, route_id = unit_route_id,
      source_id = unit_source_id, unit_completeness = "COMPLETE"
    )
  }
  if (anyDuplicated(all_unit_ids)) stop("Truncated expression-unit digest collision.")

  original_headers <- as.character(sample_mapping$expression_column)
  mapped_gsm <- toupper(as.character(sample_mapping$geo_accession))
  projection <- mapping_fact$identity_projection_mapping
  projection_rows <- match(
    paste(original_headers, mapped_gsm, sep = "\034"),
    paste(projection$original_header, projection$gsm, sep = "\034")
  )
  if (anyNA(projection_rows)) {
    stop("Multi-unit publisher mapping fact lacks identity provenance.")
  }
  mapping_identity_methods <- as.character(
    projection$identity_method[projection_rows]
  )
  mapping_identity_fields <- as.character(
    projection$identity_field[projection_rows]
  )
  gsm_manifest <- data.frame(
    gse_id = gse_id, gsm = authoritative_roster,
    scope_state = ifelse(authoritative_roster %in% in_scope_roster, "IN_SCOPE", "EXCLUDED"),
    scope_reason = NA_character_, unit_id = NA_character_,
    platform_accession = NA_character_, assay_class = NA_character_,
    identity_method = NA_character_, identity_field = NA_character_,
    original_header = NA_character_, route_id = NA_character_,
    source_id = NA_character_, delivery_state = NA_character_,
    stringsAsFactors = FALSE
  )
  for (i in seq_along(units)) {
    roster <- units[[i]]$gsm_roster
    rows <- match(roster, gsm_manifest$gsm)
    mapping_rows <- match(roster, mapped_gsm)
    if (anyNA(rows) || anyNA(mapping_rows)) {
      stop("Unit GSM cannot be linked to the canonical sample mapping.")
    }
    gsm_manifest$unit_id[rows] <- units[[i]]$unit_id
    gsm_manifest$platform_accession[rows] <- units[[i]]$platform_accession
    gsm_manifest$assay_class[rows] <- assay_class
    gsm_manifest$identity_method[rows] <-
      mapping_identity_methods[mapping_rows]
    gsm_manifest$identity_field[rows] <- ifelse(
      mapping_identity_methods[mapping_rows] == "direct_gsm_token",
      NA_character_, mapping_identity_fields[mapping_rows]
    )
    gsm_manifest$original_header[rows] <- original_headers[mapping_rows]
    gsm_manifest$route_id[rows] <- units[[i]]$route_id %||% route_id
    gsm_manifest$source_id[rows] <- units[[i]]$source_id %||% source_id
    gsm_manifest$delivery_state[rows] <- "FINAL"
  }
  excluded <- setdiff(authoritative_roster, in_scope_roster)
  if (length(excluded)) {
    excluded_rows <- match(excluded, gsm_manifest$gsm)
    reasons <- rep("OUT_OF_SCOPE_ASSAY", length(excluded))
    if (is.data.frame(excluded_manifest) && all(c("gsm", "scope_reason") %in%
        colnames(excluded_manifest))) {
      reason_rows <- match(excluded, toupper(as.character(excluded_manifest$gsm)))
      available <- !is.na(reason_rows)
      reasons[available] <- as.character(excluded_manifest$scope_reason[reason_rows[available]])
    }
    gsm_manifest$scope_reason[excluded_rows] <- reasons
    gsm_manifest$delivery_state[excluded_rows] <- "EXCLUDED"
  }
  stage1_write_tsv(gsm_manifest, file.path(project_root, stage1_delivery_paths()$gsm_manifest))
  stage1_write_tsv(source_inventory, file.path(project_root, stage1_delivery_paths()$source_manifest))
  gse_manifest <- list(
    gse_id = gse_id, schema_id = STAGE1_SCHEMA_ID,
    authoritative_roster = authoritative_roster, in_scope_roster = in_scope_roster,
    excluded_roster = excluded, expression_units = unit_summaries,
    gse_completeness = list(
      state = "COMPLETE", authoritative_count = length(authoritative_roster),
      in_scope_count = length(in_scope_roster), excluded_count = length(excluded),
      delivered_count = sum(vapply(units, function(x) length(x$gsm_roster), integer(1))),
      union_equals_in_scope = TRUE, units_disjoint = TRUE
    ),
    terminal_status = terminal_projection$terminal_status,
    exit_code = terminal_projection$exit_code,
    reason_codes = as.list(terminal_projection$reason_codes),
    source_inventory = stage1_delivery_paths()$source_manifest,
    provenance = list(
      gsm_manifest = stage1_delivery_paths()$gsm_manifest,
      units_directory = "02_annotation"
    ),
    reference_snapshot_identity = reference_snapshot_identity,
    run_identity = run_id,
    software_tree_identity = list(
      script_sha256 = script_sha256,
      git_tree = SOFTWARE_TREE_IDENTITY
    )
  )
  stage1_write_json(gse_manifest, file.path(project_root, stage1_delivery_paths()$gse_manifest))
  stage1_write_json(list(
    gse_id = gse_id, schema_id = STAGE1_SCHEMA_ID,
    terminal_status = terminal_projection$terminal_status,
    exit_code = terminal_projection$exit_code,
    reason_codes = as.list(terminal_projection$reason_codes),
    completed_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  ), file.path(project_root, stage1_delivery_paths()$run_status))
  invisible(list(units = manifest_units, gse_manifest = gse_manifest))
}

stage1_write_non_success_contract <- function(
    project_root, gse_id, run_id, terminal_status, exit_code, reason_codes,
    script_sha256, retained_units = list()) {
  if (!terminal_status %in% c("STOPPED_FOR_REVIEW", "FAILED")) {
    stop("Non-success contract received a success terminal.")
  }
  delivery_states <- rep("RETAINED_NONFINAL", length(retained_units))
  stage1_write_json(list(
    gse_id = gse_id, schema_id = STAGE1_SCHEMA_ID,
    terminal_status = terminal_status, exit_code = as.integer(exit_code),
    reason_codes = as.list(reason_codes), success_marker = FALSE,
    completed_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  ), file.path(project_root, stage1_delivery_paths()$run_status))
  stage1_write_json(list(
    gse_id = gse_id, schema_id = STAGE1_SCHEMA_ID,
    authoritative_roster = list(), in_scope_roster = list(), excluded_roster = list(),
    expression_units = retained_units, gse_completeness = list(
      state = "INCOMPLETE", delivery_states = as.list(delivery_states)
    ), terminal_status = terminal_status, exit_code = as.integer(exit_code),
    reason_codes = as.list(reason_codes),
    source_inventory = stage1_delivery_paths()$source_manifest,
    provenance = list(), reference_snapshot_identity = NA_character_,
    run_identity = run_id,
    software_tree_identity = list(
      script_sha256 = script_sha256, git_tree = SOFTWARE_TREE_IDENTITY
    )
  ), file.path(project_root, stage1_delivery_paths()$gse_manifest))
  source_inventory <- stage1_source_inventory(file.path(project_root, "00_source"))
  stage1_write_tsv(source_inventory, file.path(project_root, stage1_delivery_paths()$source_manifest))
  if (!file.exists(file.path(project_root, stage1_delivery_paths()$gsm_manifest))) {
    stage1_write_tsv(data.frame(
      gse_id = character(), gsm = character(), scope_state = character(),
      scope_reason = character(), unit_id = character(), platform_accession = character(),
      assay_class = character(), identity_method = character(), identity_field = character(),
      original_header = character(), route_id = character(), source_id = character(),
      delivery_state = character(), stringsAsFactors = FALSE
    ), file.path(project_root, stage1_delivery_paths()$gsm_manifest))
  }
  invisible(project_root)
}

capture_current_runtime <- function(project_root) {
  project_root <- normalizePath(project_root, winslash = "/", mustWork = TRUE)
  if (!dir.exists(SOFTWARE_RUNTIME_ROOT)) {
    stop("The verified installed runtime root is unavailable.")
  }
  runtime_script <- file.path(SOFTWARE_RUNTIME_ROOT, CURRENT_SCRIPT_FILENAME)
  if (!file.exists(runtime_script) || dir.exists(runtime_script)) {
    stop("The verified installed runtime entrypoint is unavailable.")
  }
  verify_software_tree(SOFTWARE_RUNTIME_ROOT, SOFTWARE_TREE_MANIFEST)
  retained_identity <- paste0(
    SOFTWARE_TREE_IDENTITY_PREFIX,
    software_sha256_file(SOFTWARE_RUNTIME$manifest_path)
  )
  if (!identical(retained_identity, SOFTWARE_TREE_IDENTITY)) {
    stop("Captured runtime software-tree identity changed.")
  }
  list(
    filename = CURRENT_SCRIPT_FILENAME,
    sha256 = software_sha256_file(runtime_script),
    relative_path = CURRENT_SCRIPT_FILENAME,
    software_tree_identity = retained_identity,
    software_tree_manifest_relative_path = SOFTWARE_TREE_MANIFEST_FILENAME,
    runtime_artifacts = SOFTWARE_TREE_MANIFEST$relative_posix_path
  )
}

capture_current_script <- function(project_root) {
  capture_current_runtime(project_root)
}



build_success_qc_summary <- function(
    accession, technology, selected_source_type, expression_scale,
    sample_count, annotation_reference_status, gene_level_status,
    feature_row_count, gene_row_count, source_fallback = FALSE,
    annotation_excluded_count = 0L, duplicate_group_count = 0L) {
  accession <- toupper(machine_scalar(accession, "accession"))
  annotation_excluded_count <- as.integer(annotation_excluded_count)
  duplicate_group_count <- as.integer(duplicate_group_count)
  if (anyNA(c(annotation_excluded_count, duplicate_group_count)) ||
      any(c(annotation_excluded_count, duplicate_group_count) < 0L)) {
    stop("Success QC counts must be non-negative.")
  }
  statuses <- rep("PASS", length(CORE_QC_CHECKS))
  actions <- rep("NONE", length(CORE_QC_CHECKS))
  observed <- c(
    "SUCCESS",
    technology,
    selected_source_type,
    expression_scale,
    paste0(sample_count, "_samples_complete"),
    annotation_reference_status,
    gene_level_status,
    "canonical_outputs_present"
  )
  evidence <- c(
    "SUCCESS",
    file.path("06_reports", paste0(accession, "_data_type_report.tsv")),
    file.path("06_reports", paste0(accession, "_source_decision.tsv")),
    file.path("06_reports", paste0(accession, "_data_type_report.tsv")),
    file.path(
      "06_reports", paste0(accession, "_sample_bijection_report.tsv")
    ),
    file.path("02_annotation", "resolved_annotation_mapping.tsv.gz"),
    if (identical(gene_level_status, "GENERATED")) {
      file.path(
      "03_expression", paste0(accession, "_gene_expression_matrix.tsv")
      )
    } else {
      file.path(
        "02_annotation", "resolved_annotation_mapping.tsv.gz"
      )
    },
    file.path(
      "08_manifest", paste0(accession, "_artifact_inventory.tsv")
    )
  )
  notes <- c(
    "The staged workflow completed and produced its final status record.",
    "Technology uses the existing classification outcome.",
    "The selected source uses the existing source-priority decision.",
    "Expression scale uses the existing classification outcome.",
    "Every expression sample maps one-to-one to GEO metadata.",
    "Annotation-reference applicability uses the existing contract.",
    "Gene-level applicability uses the existing annotation and collapse contract.",
    "Required outputs are present and canonical records validate."
  )
  if (isTRUE(source_fallback)) {
    statuses[[3L]] <- "PASS_WITH_NOTE"
    actions[[3L]] <- "REVIEW_NOTES"
    notes[[3L]] <- paste0(
      "The accepted author matrix followed the existing incomplete-coverage ",
      "rejection of the NCBI count source."
    )
  }
  if (identical(annotation_reference_status, "MISSING_REQUIRED")) {
    statuses[[6L]] <- "REVIEW_REQUIRED"
    actions[[6L]] <- "MANUAL_SCIENTIFIC_REVIEW"
    notes[[6L]] <- paste0(
      "The required fixed annotation reference was unavailable; feature-level ",
      "outputs were retained."
    )
  } else if (identical(annotation_reference_status, "NOT_APPLICABLE")) {
    statuses[[6L]] <- "NOT_APPLICABLE"
    notes[[6L]] <- "A fixed annotation reference was not applicable."
  } else if (annotation_excluded_count > 0L) {
    statuses[[6L]] <- "PASS_WITH_NOTE"
    actions[[6L]] <- "REVIEW_NOTES"
    notes[[6L]] <- paste0(
      annotation_excluded_count,
      " feature rows were normally excluded under the existing annotation ",
      "contract; this is not a warning or a new QC finding."
    )
  }
  if (identical(gene_level_status, "NOT_GENERATED_MISSING_REFERENCE")) {
    statuses[[7L]] <- "REVIEW_REQUIRED"
    actions[[7L]] <- "MANUAL_SCIENTIFIC_REVIEW"
    notes[[7L]] <- paste0(
      "Gene-level output was not generated because the required fixed ",
      "reference was unavailable."
    )
  } else if (identical(gene_level_status, "NOT_APPLICABLE")) {
    statuses[[7L]] <- "NOT_APPLICABLE"
    notes[[7L]] <- "Gene-level output was legitimately not applicable."
  } else if (duplicate_group_count > 0L) {
    statuses[[7L]] <- "PASS_WITH_NOTE"
    actions[[7L]] <- "REVIEW_NOTES"
    notes[[7L]] <- paste0(
      duplicate_group_count,
      " duplicate groups used the existing scale-specific collapse rule."
    )
  }
  build_qc_summary(
    status = statuses,
    observed_value = observed,
    action_required_code = actions,
    evidence_path = evidence,
    note = notes
  )
}

project_multi_unit_machine_facts <- function(
    units, authoritative_roster, defaults = list()) {
  if (!is.list(units) || length(units) < 2L) {
    stop("Multi-unit machine projection requires at least two units.")
  }
  if (any(!vapply(
    units, function(unit) !identical(unit$gates_pass, FALSE), logical(1)
  ))) {
    stop("A multi-unit success projection cannot include a failed unit gate.")
  }
  unit_rosters <- lapply(units, function(unit) {
    roster <- toupper(as.character(unit$gsm_roster))
    parsed_roster <- stage1_parse_canonical_gsm(roster)
    if (!length(roster) || anyNA(roster) || anyDuplicated(roster) ||
        any(!parsed_roster$valid)) {
      stop("A multi-unit success projection contains an invalid GSM roster.")
    }
    roster
  })
  union_roster <- sort(unique(unlist(unit_rosters, use.names = FALSE)))
  authoritative_roster <- sort(unique(toupper(as.character(
    authoritative_roster
  ))))
  if (anyDuplicated(unlist(unit_rosters, use.names = FALSE)) ||
      !identical(union_roster, authoritative_roster)) {
    stop("The multi-unit GSM union does not equal the confirmed in-scope roster.")
  }
  unit_value <- function(unit, field) {
    value <- unit[[field]]
    if (is.null(value)) defaults[[field]] else value
  }
  shared_scalar <- function(field) {
    values <- lapply(units, unit_value, field = field)
    values <- lapply(values, function(value) {
      if (length(value) != 1L || is.null(value) || is.na(value)) {
        NA_character_
      } else {
        as.character(value)
      }
    })
    first <- values[[1L]]
    if (all(vapply(values, identical, logical(1), first))) first else NA_character_
  }
  list(
    technology = shared_scalar("technology"),
    expression_scale = shared_scalar("expression_scale"),
    selected_source_type = shared_scalar("selected_source_type"),
    selected_source_name = shared_scalar("selected_source_name"),
    route_id = shared_scalar("route_id"),
    source_id = shared_scalar("source_id"),
    sample_count = as.integer(length(union_roster)),
    sample_mapping_status = "COMPLETE",
    feature_row_count = NA_integer_,
    gene_row_count = NA_integer_,
    annotation_reference_status = shared_scalar(
      "annotation_reference_status"
    ),
    annotation_reference_id = shared_scalar("annotation_reference_id"),
    annotation_reference_release = shared_scalar(
      "annotation_reference_release"
    ),
    gene_level_status = shared_scalar("gene_level_status"),
    gates_pass = TRUE
  )
}

build_configuration_snapshot <- function(
    accession, annotation_reference_filename = NA_character_,
    annotation_reference_sha256 = NA_character_,
    annotation_reference_resolution_method = NULL,
    annotation_reference_release = NA_character_,
    keep_source_files = KEEP_SOURCE_FILES) {
  validate_keep_source_files(keep_source_files)
  accession <- toupper(machine_scalar(accession, "accession"))
  environment_root <- Sys.getenv(
    "SOP_GEO_ANNOTATION_REFERENCE_ROOT", unset = ""
  )
  resolution_method <- annotation_reference_resolution_method
  if (is.null(resolution_method)) {
    resolution_method <- if (nzchar(environment_root)) {
      "environment_reference_root"
    } else {
      "default_product_reference_root"
    }
  }
  values <- c(
    accession,
    "per_unit:PR-01_microarray_series_matrix|PR-02_ncbi_geo_uniform_counts|PR-03_validated_author_source",
    "TRUE",
    "TRUE",
    "fixed_snapshot_only",
    ANNOTATION_REFERENCE_ID,
    machine_optional_scalar(
      annotation_reference_release, "annotation release"
    ),
    machine_optional_scalar(
      annotation_reference_filename, "annotation reference filename"
    ),
    machine_optional_scalar(
      annotation_reference_sha256, "annotation reference SHA-256"
    ),
    machine_scalar(resolution_method, "annotation resolution method"),
    "stable_gene_key_v1",
    "sum",
    "mean",
    MICROARRAY_GENE_COLLAPSE,
    if (isTRUE(CREATE_LOG2_VISUALIZATION_COPY)) {
      "log2_plus_pseudocount_when_applicable"
    } else {
      "disabled"
    },
    as.character(LOG2_PSEUDOCOUNT),
    "TRUE",
    as.character(REPLACE_EXISTING_PROJECT),
    as.character(PRESERVE_FAILED_RUNS),
    if (isTRUE(UPDATE_PIPELINE_PACKAGES)) "update_enabled" else "no_update"
  )
  value_type <- c(
    "character", "character", "boolean", "boolean", "character",
    "character", "character", "character", "character", "character",
    "character", "character", "character", "character", "character",
    "numeric", "boolean", "boolean", "boolean", "character"
  )
  origin <- c(
    "cli", rep("default", 6L), "derived", "derived",
    if (nzchar(environment_root)) "environment" else "default",
    rep("default", 10L)
  )
  description <- c(
    "GEO Series accession supplied to this run.",
    "Effective source-priority policy.",
    "Complete one-to-one sample mapping is required.",
    "Scientific uncertainty stops are an unconditional pipeline invariant.",
    "Fixed offline annotation-reference mode.",
    "Logical annotation-reference identity.",
    "Pinned upstream GENCODE release (per species).",
    "Resolved reference basename without its root.",
    "Verified reference-file SHA-256.",
    "Method used to resolve the reference without storing its root.",
    "Stable gene-key contract.",
    "Duplicate raw-count collapse method.",
    "Duplicate abundance collapse method.",
    "Microarray duplicate-probe collapse method.",
    "Visualization-copy policy.",
    "Visualization log2 pseudocount.",
    "Whether selected source files are retained.",
    "Whether an existing finalized project may be replaced.",
    "Whether failed staging projects are retained.",
    "Effective package-update mode."
  )
  snapshot <- data.frame(
    record_type = rep(
      "configuration_snapshot", length(CONFIGURATION_SNAPSHOT_KEYS)
    ),
    schema_version = rep(
      MACHINE_RECORD_SCHEMA_VERSION, length(CONFIGURATION_SNAPSHOT_KEYS)
    ),
    key = CONFIGURATION_SNAPSHOT_KEYS,
    value = values,
    value_type = value_type,
    origin = origin,
    description = description,
    stringsAsFactors = FALSE
  )
  snapshot
}










owner_d_execution_context <- function(failure_context) {
  if (!is.environment(failure_context)) {
    stop("Owner D execution context requires the run failure context.")
  }
  final_exists <- file.exists(failure_context$final_project_dir)
  list(
    accession = failure_context$gse_id,
    run_id = failure_context$run_id,
    request_kind = "ANALYSIS_RUN",
    staging_state = if (dir.exists(failure_context$project_dir)) {
      "CREATED"
    } else "NOT_CREATED",
    preserve_failed_runs = isTRUE(failure_context$preserve_failed_runs),
    replace_existing_project = isTRUE(failure_context$replace_existing_project),
    final_project_observation = if (final_exists) "PRESENT" else "ABSENT",
    public_project_locator = failure_context$final_project_dir,
    retained_project_locator = failure_context$failed_dir
  )
}

owner_d_apply_message_segments <- function(fact, include_signal = FALSE) {
  for (segment in fact$message_segments) {
    if (identical(segment$delivery, "SIGNAL_ERROR")) {
      if (isTRUE(include_signal)) {
        stop(segment$rendered_lines[[1L]], call. = FALSE)
      }
      next
    }
    connection <- if (identical(segment$delivery, "WRITE_STDOUT")) {
      stdout()
    } else stderr()
    writeLines(segment$rendered_lines, con = connection, useBytes = TRUE)
  }
  invisible(fact$exit_code)
}

apply_owner_d_qc_projection <- function(qc_summary, owner_d_directive) {
  if (!is.data.frame(qc_summary) || !is.list(owner_d_directive) ||
      !is.list(owner_d_directive$terminal_projection)) {
    stop("QC projection requires one validated Owner D directive.")
  }
  projection <- owner_d_directive$terminal_projection$
    compatibility_projections$qc_summary
  if (!is.data.frame(projection) || nrow(projection) != nrow(qc_summary) ||
      !identical(projection$check_id, qc_summary$check_id) ||
      !identical(projection$category, qc_summary$category) ||
      !identical(projection$status, qc_summary$status) ||
      !identical(
        projection$action_required_code, qc_summary$action_required_code
      )) {
    stop("QC compatibility projection differs from accepted raw evidence.")
  }
  qc_summary$status <- projection$status
  qc_summary$action_required_code <- projection$action_required_code
  qc_summary
}

finalize_success_project <- function(
    project_dir, final_project_dir, archived_project_dir, accession,
    run_completed_at, inventory_path, matrix_metadata = NULL,
    close_logging_fn, log_message_fn, status_path_fn, write_status_fn,
    replace_existing_project = REPLACE_EXISTING_PROJECT,
    failure_context = NULL, run_context = NULL, owner_d_session = NULL) {
  log_message_fn("INFO", "Workflow outputs prepared; validating final artifacts.")
  log_message_fn("INFO", "Final publication target: ", final_project_dir)
  log_message_fn(
    "INFO", "Closing the run log before artifact inventory generation."
  )
  close_logging_fn()

  unlink(status_path_fn("RUNNING"), force = TRUE)
  write_status_fn(
    "SUCCESS",
    extra = c(
      paste0(
        "completed_at: ",
        format(run_completed_at, "%Y-%m-%d %H:%M:%S %Z")
      ),
      paste0("published_to: ", final_project_dir)
    )
  )

  artifact_inventory <- build_artifact_inventory(
    project_dir, accession, "SUCCESS", inventory_path,
    matrix_metadata = matrix_metadata
  )
  write_canonical_tsv(artifact_inventory, inventory_path)
  validate_machine_record_schema(project_dir, accession)
  if (!is.null(owner_d_session)) {
    if (!identical(owner_d_session$directive$action,
                   "VALIDATE_SUCCESS_RECORDS")) {
      stop("Owner D did not authorize success-record validation.")
    }
    owner_d_observe(
      owner_d_session, "completed", "VALIDATED",
      records_written_count = as.integer(nrow(artifact_inventory)),
      location_state = "STAGING", archive_state = "NOT_APPLICABLE",
      adapter_locator = project_dir
    )
    if (!identical(owner_d_session$directive$action, "ARCHIVE_EXISTING")) {
      stop("Owner D did not authorize existing-project archive mechanics.")
    }
  }

  archived_existing <- FALSE
  if (file.exists(final_project_dir)) {
    if (!isTRUE(replace_existing_project)) {
      stop(
        "Final project appeared during execution; refusing to overwrite it: ",
        final_project_dir
      )
    }
    if (!isTRUE(file.rename(final_project_dir, archived_project_dir))) {
      if (!is.null(owner_d_session)) {
        owner_d_observe(
          owner_d_session, "failed", "VALIDATED",
          records_written_count = as.integer(nrow(artifact_inventory)),
          location_state = "STAGING", archive_state = "UNCHANGED",
          error_condition_classes = "simpleError/error/condition",
          error_message = paste0(
            "Could not archive the existing finalized project: ",
            final_project_dir
          ), adapter_locator = final_project_dir
        )
      }
      stop("Could not archive the existing finalized project: ", final_project_dir)
    }
    archived_existing <- TRUE
  }
  if (!is.null(owner_d_session)) {
    owner_d_observe(
      owner_d_session,
      if (archived_existing) "completed" else "not_available",
      "VALIDATED", records_written_count = as.integer(nrow(artifact_inventory)),
      location_state = "STAGING",
      archive_state = if (archived_existing) "ARCHIVED" else "UNCHANGED",
      adapter_locator = if (archived_existing) archived_project_dir else
        final_project_dir
    )
    if (!identical(owner_d_session$directive$action, "PUBLISH_ATOMIC")) {
      stop("Owner D did not authorize atomic publication.")
    }
  }

  published <- isTRUE(file.rename(project_dir, final_project_dir))
  if (!published) {
    if (!is.null(owner_d_session)) {
      owner_d_observe(
        owner_d_session, "failed", "VALIDATED",
        records_written_count = as.integer(nrow(artifact_inventory)),
        location_state = "STAGING",
        archive_state = if (archived_existing) "ARCHIVED" else "UNCHANGED",
        error_condition_classes = "simpleError/error/condition",
        error_message = paste0(
          "Could not atomically publish the completed staging directory to: ",
          final_project_dir
        ), adapter_locator = project_dir
      )
    }
    if (archived_existing && !file.exists(final_project_dir)) {
      restored <- isTRUE(file.rename(archived_project_dir, final_project_dir))
      if (!is.null(owner_d_session)) {
        if (!identical(owner_d_session$directive$action, "RESTORE_ARCHIVED")) {
          stop("Owner D did not authorize archive restoration.")
        }
        owner_d_observe(
          owner_d_session, if (restored) "completed" else "failed",
          "VALIDATED", records_written_count = as.integer(nrow(artifact_inventory)),
          location_state = "STAGING",
          archive_state = if (restored) "RESTORED" else "RESTORE_FAILED",
          error_condition_classes = if (restored) NA_character_ else
            "simpleError/error/condition",
          error_message = if (restored) NA_character_ else paste0(
            "Could not restore the archived finalized project: ",
            archived_project_dir
          ), adapter_locator = if (restored) final_project_dir else
            archived_project_dir
        )
      }
    }
    stop(
      "Could not atomically publish the completed staging directory to: ",
      final_project_dir
    )
  }

  if (!is.null(owner_d_session)) {
    owner_d_observe(
      owner_d_session, "completed", "VALIDATED",
      records_written_count = as.integer(nrow(artifact_inventory)),
      location_state = "FINAL_ROOT",
      archive_state = if (archived_existing) "ARCHIVED" else "UNCHANGED",
      adapter_locator = final_project_dir
    )
    if (!identical(owner_d_session$directive$action, "FINALIZE")) {
      stop("Owner D did not authorize successful finalization.")
    }
    owner_d_fact <- owner_d_finalize(owner_d_session)
    if (!identical(owner_d_fact$terminal_status, "SUCCESS") ||
        !identical(owner_d_fact$record_projection_authority, "VALIDATED")) {
      stop("Owner D successful final fact is invalid.")
    }
    if (is.environment(run_context)) run_context$owner_d_fact <- owner_d_fact
  }

  if (is.environment(failure_context)) failure_context$run_success <- TRUE
  if (is.environment(run_context)) {
    run_context$final_dir <- final_project_dir
    run_context$failed_dir <- NULL
  }
  invisible(final_project_dir)
}

build_failure_readme <- function(
    gse_id, pipeline_version, run_id, reason, project_dir,
    classification = NULL, failed_stage = NULL, run_status = NULL,
    action_required_code = NULL) {
  scalar_text <- function(value, field) {
    value <- as.character(value)
    if (length(value) != 1L || is.na(value) || !nzchar(trimws(value))) {
      stop("Failure README requires one non-empty ", field, " value.")
    }
    trimws(value)
  }
  gse_id <- toupper(scalar_text(gse_id, "GSE accession"))
  if (!grepl("^GSE[0-9]+$", gse_id)) {
    stop("Failure README received an invalid GSE accession.")
  }
  pipeline_version <- scalar_text(pipeline_version, "pipeline version")
  run_id <- scalar_text(run_id, "run ID")
  actual_error <- gsub(
    "[|\t\r\n]+", " ", scalar_text(reason, "actual error")
  )
  if (!is.list(classification) || !all(c(
    "run_status", "failure_stage", "failure_reason_code",
    "action_required_code", "action_required_text", "note"
  ) %in% names(classification))) {
    stop("Failure README requires one complete failure classification.")
  }
  summary_reason <- gsub("\\|", "/", classification$note)
  failed_stage <- if (is.null(failed_stage)) {
    classification$failure_stage
  } else {
    gsub("\\|", "/", scalar_text(failed_stage, "failed stage"))
  }
  run_status <- if (is.null(run_status)) {
    classification$run_status
  } else {
    scalar_text(run_status, "run status")
  }
  action_required_code <- if (is.null(action_required_code)) {
    classification$action_required_code
  } else {
    scalar_text(action_required_code, "action-required code")
  }
  project_dir <- scalar_text(project_dir, "failed project directory")
  action_required <- scalar_text(
    classification$action_required_text, "action-required text"
  )
  candidates <- c(
    "Source-decision report" = file.path(
      "06_reports", paste0(gse_id, "_source_decision.tsv")
    ),
    "Data-type report" = file.path(
      "06_reports", paste0(gse_id, "_data_type_report.tsv")
    ),
    "Run log" = file.path("07_logs", paste0(gse_id, "_run.log")),
    "Failure record" = "FAILED",
    "Run manifest" = file.path(
      "08_manifest", paste0(gse_id, "_run_manifest.tsv")
    ),
    "QC summary" = file.path(
      "08_manifest", paste0(gse_id, "_qc_summary.tsv")
    ),
    "Configuration snapshot" = file.path(
      "08_manifest", paste0(gse_id, "_configuration_snapshot.tsv")
    ),
    "Artifact inventory" = file.path(
      "08_manifest", paste0(gse_id, "_artifact_inventory.tsv")
    )
  )
  candidates <- candidates[vapply(
    candidates,
    function(path) file.exists(file.path(project_dir, path)),
    logical(1)
  )]
  view_model <- build_stage4_information_view_model(
    list(
      gse_id = gse_id, schema_id = STAGE1_SCHEMA_ID,
      expression_units = list(), terminal_status = run_status
    ),
    list(),
    terminal_reason_codes = classification$failure_reason_code,
    next_action = action_required,
    methods_sentences = character(),
    limitations = c(
      paste0("Actual error: ", actual_error),
      paste0("Failure stage: ", failed_stage, "."),
      summary_reason,
      paste0(
        "Pipeline version: ", pipeline_version, "; run ID: ", run_id, "."
      )
    ),
    navigation = unname(candidates),
    run_log_path = if (file.exists(file.path(
      project_dir, "07_logs", paste0(gse_id, "_run.log")
    ))) {
      file.path("07_logs", paste0(gse_id, "_run.log"))
    } else {
      NA_character_
    },
    keep_source_files = KEEP_SOURCE_FILES,
    run_identity = list(run_id = run_id, run_date = NA_character_),
    terminal_context = list(
      failure_stage = failed_stage,
      failure_reason_code = classification$failure_reason_code,
      reason_text = summary_reason,
      actual_error = actual_error
    )
  )
  render_stage4_readme(view_model)
}

failure_context_value <- function(context, name, default = NA_character_) {
  if (exists(name, envir = context, inherits = FALSE)) {
    get(name, envir = context, inherits = FALSE)
  } else {
    default
  }
}

rebase_failure_context <- function(failure_context, new_root) {
  if (!is.environment(failure_context)) {
    stop("failure_context must be an environment.")
  }
  old_root <- normalizePath(
    failure_context$project_dir, winslash = "/", mustWork = FALSE
  )
  new_root <- normalizePath(new_root, winslash = "/", mustWork = FALSE)
  old_prefix <- paste0(old_root, "/")
  failure_context$evidence_paths <- lapply(
    failure_context$evidence_paths,
    function(path) {
      normalized <- normalizePath(path, winslash = "/", mustWork = FALSE)
      if (startsWith(normalized, old_prefix)) {
        file.path(new_root, substring(normalized, nchar(old_prefix) + 1L))
      } else {
        path
      }
    }
  )
  failure_context$project_dir <- new_root
  invisible(failure_context)
}

write_failure_machine_records <- function(
    failure_context, project_root, classification, actual_error,
    original_condition = NULL) {
  if (!is.environment(failure_context)) {
    stop("failure_context must be an environment.")
  }
  if (!is.list(classification) || !all(c(
    "run_status", "failure_stage", "failure_reason_code",
    "action_required_code", "action_required_text", "note", "qc_summary"
  ) %in% names(classification))) {
    stop("Failure records require one complete failure classification.")
  }
  actual_error <- machine_scalar(actual_error, "actual error")
  paths <- failure_context$evidence_paths
  gse_id <- failure_context$gse_id
  project_root <- normalizePath(
    project_root, winslash = "/", mustWork = TRUE
  )
  dir.create(dirname(paths$run_manifest), recursive = TRUE, showWarnings = FALSE)
  dir.create(dirname(paths$final_session_info), recursive = TRUE,
             showWarnings = FALSE)
  condition_lines <- character()
  if (inherits(original_condition, "condition")) {
    diagnostic <- condition_diagnostic_fields(original_condition)
    condition_lines <- c(
      paste0(
        "error_condition_class: ",
        gsub("[\t\r\n]+", " ", diagnostic$condition_class)
      ),
      paste0(
        "error_condition_call: ",
        gsub("[\t\r\n]+", " ", diagnostic$condition_call)
      )
    )
  }
  writeLines(
    c(
      paste0("status: ", classification$run_status),
      paste0("pipeline: ", failure_context$pipeline_name, " v",
             failure_context$pipeline_version),
      paste0("gse_id: ", gse_id),
      paste0("run_id: ", failure_context$run_id),
      paste0(
        "time: ",
        format(failure_context$run_completed_at, "%Y-%m-%d %H:%M:%S %Z")
      ),
      paste0("failure_reason_code: ", classification$failure_reason_code),
      paste0("error_message: ", gsub("[\t\r\n]+", " ", actual_error)),
      condition_lines
    ),
    paths$failed,
    useBytes = TRUE
  )

  configuration <- build_configuration_snapshot(
    accession = gse_id,
    annotation_reference_filename = failure_context_value(
      failure_context, "annotation_reference_filename", NA_character_
    ),
    annotation_reference_sha256 = failure_context_value(
      failure_context, "annotation_reference_sha256", NA_character_
    ),
    annotation_reference_resolution_method = failure_context_value(
      failure_context, "annotation_reference_resolution_method", NULL
    ),
    annotation_reference_release = failure_context_value(
      failure_context, "annotation_reference_release", NA_character_
    )
  )
  write_canonical_tsv(configuration, paths$configuration_snapshot)
  writeLines(
    utils::capture.output(utils::sessionInfo()), paths$final_session_info,
    useBytes = TRUE
  )

  qc <- classification$qc_summary
  if (!is.data.frame(qc) || !all(c(
    "check_id", "evidence_path", "note"
  ) %in% names(qc))) {
    stop("Failure records require the validated Owner D QC projection.")
  }
  completion_row <- which(qc$check_id == "RUN_COMPLETION")
  if (length(completion_row) != 1L) {
    stop("Failure records require one Owner D RUN_COMPLETION QC row.")
  }
  qc$evidence_path[[completion_row]] <- "FAILED"
  write_canonical_tsv(qc, paths$qc_summary)
  overall <- machine_scalar(
    classification$overall_qc_status, "overall QC status"
  )
  run_log_relative <- file.path(
    "07_logs", paste0(gse_id, "_run.log")
  )
  if (!file.exists(file.path(project_root, run_log_relative))) {
    run_log_relative <- NA_character_
  }
  manifest <- build_run_manifest_record(
    accession = gse_id,
    run_id = failure_context$run_id,
    run_status = classification$run_status,
    overall_qc_status = overall,
    action_required_code = classification$action_required_code,
    pipeline_name = failure_context$pipeline_name,
    pipeline_version = failure_context$pipeline_version,
    script_filename = failure_context$script_filename,
    script_sha256 = failure_context$script_sha256,
    run_started_at = failure_context$run_started_at,
    run_completed_at = failure_context$run_completed_at,
    technology = failure_context_value(
      failure_context, "technology", NA_character_
    ),
    expression_scale = failure_context_value(
      failure_context, "expression_scale", NA_character_
    ),
    selected_source_type = failure_context_value(
      failure_context, "selected_source_type", NA_character_
    ),
    selected_source_name = failure_context_value(
      failure_context, "selected_source_name", NA_character_
    ),
    sample_count = failure_context_value(
      failure_context, "sample_count", NA_integer_
    ),
    sample_mapping_status = failure_context_value(
      failure_context, "sample_mapping_status", "NOT_EVALUATED"
    ),
    feature_row_count = failure_context_value(
      failure_context, "feature_row_count", NA_integer_
    ),
    gene_row_count = failure_context_value(
      failure_context, "gene_row_count", NA_integer_
    ),
    annotation_reference_status = failure_context_value(
      failure_context, "annotation_reference_status", "NOT_EVALUATED"
    ),
    annotation_reference_id = failure_context_value(
      failure_context, "annotation_reference_id", NA_character_
    ),
    annotation_reference_release = failure_context_value(
      failure_context, "annotation_reference_release", NA_character_
    ),
    gene_level_status = failure_context_value(
      failure_context, "gene_level_status", "NOT_EVALUATED"
    ),
    failure_stage = classification$failure_stage,
    failure_reason_code = classification$failure_reason_code,
    qc_summary_path = file.path(
      "08_manifest", basename(paths$qc_summary)
    ),
    configuration_snapshot_path = file.path(
      "08_manifest", basename(paths$configuration_snapshot)
    ),
    artifact_inventory_path = file.path(
      "08_manifest", basename(paths$artifact_inventory)
    ),
    run_log_path = run_log_relative
  )
  write_canonical_tsv(manifest, paths$run_manifest)
  writeLines(
    build_failure_readme(
      gse_id = gse_id,
      pipeline_version = failure_context$pipeline_version,
      run_id = failure_context$run_id,
      reason = actual_error,
      project_dir = project_root,
      classification = classification,
      failed_stage = classification$failure_stage,
      run_status = classification$run_status,
      action_required_code = classification$action_required_code
    ),
    file.path(project_root, "README.md"),
    useBytes = TRUE
  )
  stage1_reason_code <- if (
    inherits(original_condition, "sop_geo_stage1_scientific_review") &&
    !is.null(original_condition$reason_code)
  ) {
    as.character(original_condition$reason_code)
  } else {
    as.character(classification$failure_reason_code)
  }
  stage1_write_non_success_contract(
    project_root = project_root, gse_id = gse_id,
    run_id = failure_context$run_id,
    terminal_status = classification$run_status,
    exit_code = if (identical(
      classification$run_status, "STOPPED_FOR_REVIEW"
    )) 3L else 1L,
    reason_codes = stage1_reason_code,
    script_sha256 = failure_context$script_sha256
  )
  if (!file.exists(paths$artifact_inventory)) {
    writeLines(character(), paths$artifact_inventory, useBytes = TRUE)
  }
  inventory <- build_artifact_inventory(
    project_root, gse_id, classification$run_status,
    paths$artifact_inventory
  )
  write_canonical_tsv(inventory, paths$artifact_inventory)
  invisible(list(
    run_manifest = manifest, qc_summary = qc,
    configuration_snapshot = configuration,
    artifact_inventory = inventory
  ))
}

prepare_failed_run <- function(failure_context, close_logging_fn,
                               file_rename_fn = file.rename,
                               authorized_action = NULL) {
  if (!is.environment(failure_context)) {
    stop("failure_context must be an environment.")
  }
  if (!is.function(close_logging_fn) || !is.function(file_rename_fn)) {
    stop("Failure preparation dependencies must be functions.")
  }
  if (isTRUE(failure_context$run_success)) {
    close_logging_fn()
    return(invisible(NULL))
  }
  if (isTRUE(failure_context$failure_prepared)) {
    return(invisible(failure_context$project_dir))
  }
  failure_context$failure_prepared <- TRUE
  try(failure_context$failure_log_fn(), silent = TRUE)
  unlink(
    c(failure_context$evidence_paths$running,
      failure_context$evidence_paths$success),
    force = TRUE
  )
  close_logging_fn()
  project_dir <- failure_context$project_dir
  if (!dir.exists(project_dir)) return(invisible(NULL))

  action <- if (is.null(authorized_action)) {
    if (isTRUE(failure_context$preserve_failed_runs)) {
      "RETAIN_NONFINAL"
    } else "DISCARD_NONFINAL"
  } else as.character(authorized_action)
  if (!action %in% c("RETAIN_NONFINAL", "DISCARD_NONFINAL")) {
    stop("Failure preparation received an unauthorized mechanics action.")
  }
  retained_dir <- NULL
  if (identical(action, "RETAIN_NONFINAL")) {
    moved <- isTRUE(file_rename_fn(project_dir, failure_context$failed_dir))
    retained_dir <- if (moved) failure_context$failed_dir else project_dir
    rebase_failure_context(failure_context, retained_dir)
  } else {
    unlink(project_dir, recursive = TRUE, force = TRUE)
  }
  if (!is.null(failure_context$run_context)) {
    failure_context$run_context$failed_dir <- retained_dir
    failure_context$run_context$failure_context <- failure_context
  }
  invisible(retained_dir)
}

# ============================================================================
# Terminal line emission shared by stage and progress reporting. The line is
# recorded through the run logger and written directly to the process stderr
# descriptor so it stays visible while ordinary message output is logged. The
# console connection and logger are optional so the emission contract can be
# exercised without a live run.
emit_terminal_line <- function(line, console_connection = NULL,
                               logger_fn = NULL) {
  line <- as.character(line)
  if (!is.null(logger_fn)) logger_fn(line)
  if (!is.null(console_connection)) {
    try({
      writeLines(line, con = console_connection, useBytes = TRUE)
      flush(console_connection)
    }, silent = TRUE)
  }
  invisible(line)
}

# MAIN WORKFLOW
# ============================================================================
# The complete workflow is executed inside a function so that on.exit() can
# reliably close log sinks and file connections after either success or error.
build_methods_draft <- function(
    gse_id, technology, selected_source, selected_source_name,
    expression_scale, geoquery_version, sample_mapping_complete,
    annotation_reference_status, annotation_reference_release,
    gene_level_generated, collapse_methods = character()) {
  scalar_text <- function(value, field) {
    value <- as.character(value)
    if (length(value) != 1L || is.na(value) || !nzchar(trimws(value))) {
      stop("Methods draft requires one non-empty ", field, " value.")
    }
    trimws(value)
  }

  gse_id <- toupper(scalar_text(gse_id, "GSE accession"))
  if (!grepl("^GSE[0-9]+$", gse_id)) {
    stop("Methods draft GSE accession is invalid.")
  }
  technology <- tolower(scalar_text(technology, "technology"))
  selected_source <- scalar_text(selected_source, "selected source")
  selected_source_name <- scalar_text(
    selected_source_name, "selected source name"
  )
  expression_scale <- scalar_text(expression_scale, "expression scale")
  geoquery_version <- scalar_text(geoquery_version, "GEOquery version")
  annotation_reference_status <- scalar_text(
    annotation_reference_status, "annotation reference status"
  )
  # A non-human/mouse run, or a multi-unit run whose units differ, has no single
  # upstream release; the methods clause only needs the reference status.
  annotation_reference_release <- as.character(annotation_reference_release)
  if (length(annotation_reference_release) != 1L ||
      is.na(annotation_reference_release) ||
      !nzchar(trimws(annotation_reference_release))) {
    annotation_reference_release <- "not_applicable"
  } else {
    annotation_reference_release <- trimws(annotation_reference_release)
  }
  if (!is.logical(sample_mapping_complete) ||
      length(sample_mapping_complete) != 1L ||
      !isTRUE(sample_mapping_complete)) {
    stop("Methods draft requires a confirmed sample-metadata bijection.")
  }
  if (!is.logical(gene_level_generated) ||
      length(gene_level_generated) != 1L ||
      is.na(gene_level_generated)) {
    stop("Methods draft gene-level status must be one logical value.")
  }
  if (!technology %in% c("rnaseq", "microarray")) {
    stop("Methods draft technology is unsupported: ", technology)
  }
  if (identical(selected_source, "series_matrix") &&
      !identical(technology, "microarray")) {
    stop("Methods draft cannot report RNA-seq Series Matrix expression.")
  }

  source_wording <- switch(
    selected_source,
    ncbi_geo_uniform_counts =
      "NCBI GEO uniformly computed RNA-seq counts",
    validated_supplementary_table = if (
      identical(expression_scale, "rnaseq_raw_counts")
    ) {
      "the author-supplied raw gene-count matrix"
    } else if (identical(
      expression_scale, "rnaseq_estimated_counts"
    )) {
      "the author-supplied estimated gene-count matrix"
    } else {
      "the author-supplied expression matrix"
    },
    series_matrix = "the processed GEO Series Matrix",
    stop("Methods draft selected source is unsupported: ", selected_source)
  )
  scale_wording <- switch(
    expression_scale,
    rnaseq_raw_counts = "values were retained as raw counts",
    rnaseq_estimated_counts = paste0(
      "fractional estimated counts were retained without rounding, ",
      "log transformation or normalization"
    ),
    processed_log_like =
      "the deposited values were used on their processed log-like scale",
    microarray_processed_log_like =
      "the deposited values were used on their processed log-like scale",
    rnaseq_tpm = "values were retained as TPM",
    rnaseq_fpkm = "values were retained as FPKM",
    rnaseq_rpkm = "values were retained as RPKM",
    rnaseq_cpm = "values were retained as CPM",
    rnaseq_vst = "values were retained on the VST scale",
    rnaseq_rlog = "values were retained on the rlog scale",
    nanostring_normalized_counts = paste0(
      "the submitted normalized gene counts were retained without rounding, ",
      "log transformation or additional normalization"
    ),
    microarray_percentile_scaled_linear_intensity = paste0(
      "the submitted percentile-scaled linear signal intensities were ",
      "retained on that scale without log transformation or quantile ",
      "normalization"
    ),
    "values were retained on the deposited expression scale"
  )
  source_name <- basename(gsub("\\\\", "/", selected_source_name))
  source_name_forbidden <- paste(
    c(
      "sop-geo-001", "sop_geo_001_v", "internal laboratory pipeline",
      "private repository", "git commit", "git tag", "git tree", "run id",
      "staging", "lock", "archive", "checksum", "internal qc gate",
      "contract-test", "package-maintenance", "route 1", "route 2", "route 3"
    ),
    collapse = "|"
  )
  source_detail <- if (
    nzchar(source_name) &&
    !grepl(source_name_forbidden, source_name, ignore.case = TRUE)
  ) {
    paste0(" (", source_name, ")")
  } else {
    ""
  }

  # NanoString nCounter abundance shares the legacy processed Series Matrix
  # routing category with microarrays; the researcher-facing Methods wording
  # must name the actual assay instead of calling it a fluorescence microarray.
  assay_wording <- if (
    identical(expression_scale, "nanostring_normalized_counts")
  ) {
    "NanoString nCounter gene-count abundance data"
  } else if (identical(technology, "rnaseq")) {
    "RNA-seq expression data"
  } else {
    "microarray expression data"
  }
  sentence_one <- paste0(
    "For ", gse_id, ", ", assay_wording, " were obtained from ",
    source_wording, source_detail, ", and ", scale_wording, "."
  )

  basis <- c(
    "selected_source", "technology", "scale", "sample_mapping"
  )
  mapping_clause <- paste0(
    "Samples were identified by GEO GSM accession and delivered in ",
    "scientifically compatible expression units"
  )
  if (isTRUE(gene_level_generated)) {
    collapse_methods <- sort(unique(as.character(collapse_methods)))
    collapse_methods <- collapse_methods[
      !is.na(collapse_methods) & nzchar(collapse_methods)
    ]
    supported_methods <- c(
      "single_feature", "rnaseq_duplicate_gene_sum",
      "duplicate_abundance_mean", "microarray_max_mean_probe",
      "microarray_probe_mean"
    )
    if (!length(collapse_methods) ||
        any(!collapse_methods %in% supported_methods)) {
      stop("Methods draft requires supported actual collapse methods.")
    }
    reference_clause <- if (
      identical(annotation_reference_status, "available")
    ) {
      release_label <- if (
        grepl("^[0-9]+$", annotation_reference_release)
      ) {
        paste0("v", annotation_reference_release, " ")
      } else if (identical(annotation_reference_release, "not_applicable")) {
        ""
      } else {
        paste0(annotation_reference_release, " ")
      }
      paste0(
        "stable gene identifiers from the fixed GENCODE ",
        release_label, "gene table"
      )
    } else {
      "stable gene identifiers"
    }
    collapse_clause <- if (
      "rnaseq_duplicate_gene_sum" %in% collapse_methods
    ) {
      if (identical(expression_scale, "rnaseq_estimated_counts")) {
        "estimated counts were summed within stable gene identifiers"
      } else {
        "raw counts were summed within stable gene identifiers"
      }
    } else if ("duplicate_abundance_mean" %in% collapse_methods) {
      "abundance values were averaged within stable gene identifiers"
    } else if ("microarray_max_mean_probe" %in% collapse_methods) {
      paste0(
        "a representative probe was selected for each stable gene identifier ",
        "by highest mean expression"
      )
    } else if ("microarray_probe_mean" %in% collapse_methods) {
      "probe values were averaged within stable gene identifiers"
    } else {
      "no duplicate-feature aggregation was required"
    }
    sentence_two <- paste0(
      mapping_clause, ", and a gene-level matrix was generated using ",
      reference_clause, "; ", collapse_clause, "."
    )
    basis <- c(basis, "annotation", "collapse")
  } else {
    if (length(collapse_methods)) {
      stop("Feature-level Methods draft cannot record a collapse method.")
    }
    sentence_two <- paste0(
      mapping_clause,
      "; the feature-level matrix was retained without gene-level aggregation."
    )
  }

  # Methods ordinarily uses two sentences. A third is retained only when the
  # deposited values are already processed or transformed, where stating that
  # this run performed no additional normalization or batch correction is a
  # necessary scientific qualification. Count and labelled-abundance wording
  # already states that values were retained as deposited.
  needs_normalization_qualification <- expression_scale %in% c(
    "processed_log_like", "microarray_processed_log_like",
    "rnaseq_vst", "rnaseq_rlog"
  )
  sentences <- c(
    sentence_one, sentence_two,
    if (needs_normalization_qualification) {
      "No additional normalization or batch correction was performed."
    } else {
      NULL
    }
  )
  readme_section <- "Suggested Methods wording"
  readme_lines <- c(
    paste0("## ", readme_section),
    "_Researcher-editable suggested wording; not an automatically publishable statement._",
    "",
    paste(sentences, collapse = " ")
  )
  forbidden_output <- c(
    "SOP-GEO-001", "SOP_GEO_001_v", "internal laboratory pipeline",
    "private repository", "Git commit", "Git tag", "Git tree", "run ID",
    "staging", "lock", "archive", "checksum", "internal QC gate",
    "contract-test", "package-maintenance", "route 1", "route 2", "route 3"
  )
  methods_text <- paste(readme_lines, collapse = "\n")
  methods_text_lower <- tolower(methods_text)
  if (any(vapply(
    forbidden_output,
    function(value) grepl(
      tolower(value), methods_text_lower, fixed = TRUE
    ),
    logical(1)
  ))) {
    stop("Methods draft contains forbidden internal content.")
  }

  list(
    status = "generated",
    sentence_count = length(sentences),
    basis = paste(basis, collapse = "|"),
    readme_section = readme_section,
    sentences = sentences,
    readme_lines = readme_lines
  )
}

reporting_scalar_text <- function(value, field) {
  value <- as.character(value)
  if (length(value) != 1L || is.na(value) || !nzchar(trimws(value))) {
    stop("Project reporting requires one non-empty ", field, " value.")
  }
  trimws(value)
}

reporting_nonnegative_count <- function(value, field) {
  value <- suppressWarnings(as.integer(value))
  if (length(value) != 1L || is.na(value) || value < 0L) {
    stop("Project reporting requires one non-negative ", field, " count.")
  }
  value
}

format_reporting_count <- function(value) {
  format(
    reporting_nonnegative_count(value, "display"),
    big.mark = ",", scientific = FALSE, trim = TRUE
  )
}

build_applicable_limitations <- function(
    technology, selected_source, expression_scale, gene_level_generated,
    gene_level_features_excluded, scope_report_relative_path) {
  technology <- tolower(reporting_scalar_text(technology, "technology"))
  selected_source <- reporting_scalar_text(
    selected_source, "selected source"
  )
  expression_scale <- reporting_scalar_text(
    expression_scale, "expression scale"
  )
  if (!is.logical(gene_level_generated) ||
      length(gene_level_generated) != 1L ||
      is.na(gene_level_generated)) {
    stop("Applicable Limitations gene-level status must be logical.")
  }
  excluded <- reporting_nonnegative_count(
    gene_level_features_excluded, "excluded feature"
  )
  limitations <- character()
  if (expression_scale %in% c(
    "rnaseq_raw_counts", "rnaseq_estimated_counts"
  )) {
    limitations <- c(
      limitations,
      if (identical(expression_scale, "rnaseq_estimated_counts")) {
        paste0(
          "Deposited fractional estimated counts were retained without ",
          "rounding, log transformation or normalization; raw-read alignment ",
          "and raw-read preprocessing were not performed."
        )
      } else {
        paste0(
          "Deposited count values were used; raw-read alignment and raw-read ",
          "preprocessing were not performed."
        )
      }
    )
  } else if (identical(expression_scale, "nanostring_normalized_counts")) {
    limitations <- c(
      limitations,
      paste0(
        "Deposited submitter-normalized NanoString gene counts were used ",
        "without rounding, recalculation from raw nCounter controls or ",
        "additional normalization; raw RCC processing requires a separate ",
        "technology-specific SOP."
      )
    )
  } else if (identical(
    expression_scale, "microarray_percentile_scaled_linear_intensity"
  )) {
    limitations <- c(
      limitations,
      paste0(
        "Deposited percentile-scaled linear microarray signal intensities ",
        "were used without quantile normalization or log transformation; raw ",
        "assay files require a separate technology-specific SOP."
      )
    )
  } else if (identical(technology, "microarray") &&
             identical(selected_source, "series_matrix")) {
    limitations <- c(
      limitations,
      paste0(
        "Deposited processed microarray values were used; raw assay files ",
        "require a separate technology-specific SOP."
      )
    )
  } else {
    limitations <- c(
      limitations,
      "Deposited processed expression values were used without raw-assay preprocessing."
    )
  }
  limitations <- c(
    limitations,
    paste0(
      "GEO sample titles were retained as readable labels and were not ",
      "interpreted as biological groups."
    )
  )
  if (isTRUE(gene_level_generated) && excluded > 0L) {
    limitations <- c(
      limitations,
      paste0(
        "Features not eligible for the gene-level matrix remain only in the ",
        "feature-level expression and annotation outputs."
      )
    )
  }
  if (!isTRUE(gene_level_generated)) {
    limitations <- c(
      limitations,
      "No gene-level matrix was generated for this run."
    )
  }
  if (length(limitations) < 2L || length(limitations) > 5L) {
    stop("Applicable Limitations must contain two to five run-specific items.")
  }
  scope_report_relative_path <- reporting_scalar_text(
    scope_report_relative_path, "scope report path"
  )
  list(
    limitations = limitations,
    readme_lines = c(
      "## Applicable Limitations",
      "",
      paste0("- ", limitations),
      "",
      paste0(
        "Complete scope and limitations: `",
        scope_report_relative_path, "`."
      )
    )
  )
}

main <- function(gse_id, run_context = NULL) {

# ============================================================================
# SECTION 1. VALIDATION, DIRECTORIES, LOGGING
# ============================================================================
#
# PURPOSE
#   Establish a controlled run before any GEO data are interpreted. This
#   section validates the accession, creates the standard directory structure,
#   acquires a per-GSE lock and registers success/failure cleanup.
#
# KEY RULES
#   - Only accessions matching GSE followed by digits are accepted.
#   - A run is built in an isolated staging directory, never directly in the
#     final project directory.
#   - An atomic lock prevents two processes from writing the same GSE.
#   - Existing finalized projects are protected unless a maintainer explicitly
#     enables replacement; replacement archives the prior result.
#   - on.exit() handlers close logs, release locks and preserve a failed run
#     even when an error occurs deep in the workflow.
#
# OUTPUTS
#   This section creates the run ID, staging/final/archive paths, RUNNING record,
#   lock-owner record, log connection and standard 00_source through
#   08_manifest directories.
#
# SAFE STOP
#   The workflow stops before analysis if the accession is invalid, required
#   directories cannot be created, another run holds the lock or an existing
#   final result is protected. A stale lock must be reviewed; it is never
#   broken automatically.
#
# A final project does not exist at this stage. Files in staging or a retained
# failed-run directory are audit evidence, not approved scientific outputs.
# ----------------------------------------------------------------------------
validate_keep_source_files(KEEP_SOURCE_FILES)
gse_id <- validate_cli_gse_id(gse_id)
run_started_at <- Sys.time()
run_id <- paste0(format(run_started_at, "%Y%m%dT%H%M%S"), "_pid", Sys.getpid())
category_dir <- file.path(LAB_PROJECT_ROOT, DATA_CATEGORY)
run_admin_dir <- file.path(category_dir, "_runs")
staging_root <- file.path(run_admin_dir, "staging")
failed_root <- file.path(run_admin_dir, "failed")
archive_root <- file.path(run_admin_dir, "archive")
lock_root <- file.path(run_admin_dir, "locks")
lock_dir <- file.path(lock_root, paste0(gse_id, ".lock"))
final_project_dir <- file.path(category_dir, gse_id)
project_dir <- file.path(staging_root, paste0(gse_id, "_", run_id))
archived_project_dir <- file.path(archive_root, paste0(gse_id, "_", run_id))

invisible(lapply(
  c(category_dir, staging_root, failed_root, archive_root, lock_root),
  dir.create, recursive = TRUE, showWarnings = FALSE
))
required_admin_dirs <- c(category_dir, staging_root, failed_root, archive_root, lock_root)
if (!all(vapply(required_admin_dirs, dir.exists, logical(1)))) {
  stop("Failed to create the run-administration directory structure.")
}

# dir.create() is used as an atomic lock operation. A second process for the
# same GSE must stop before it creates a staging run. Locks are never broken
# automatically because doing so could corrupt a genuinely active run.
lock_acquired <- isTRUE(dir.create(lock_dir, showWarnings = FALSE))
if (!lock_acquired) {
  lock_owner_path <- file.path(lock_dir, "owner.tsv")
  lock_owner <- if (file.exists(lock_owner_path)) {
    paste(readLines(lock_owner_path, warn = FALSE), collapse = "; ")
  } else {
    "owner metadata unavailable"
  }
  stop(
    "Another run for ", gse_id, " holds the execution lock at ", lock_dir,
    ". Lock record: ", lock_owner,
    ". If the earlier process was forcibly terminated, confirm that it is no ",
    "longer running before a maintainer removes this lock directory."
  )
}

# Register lock release immediately so errors during staging setup cannot leave
# a false active-run record. A hard kill or machine crash may still leave the
# lock intentionally, requiring explicit maintainer review.
on.exit({
  if (isTRUE(lock_acquired) && dir.exists(lock_dir)) {
    unlink(lock_dir, recursive = TRUE, force = TRUE)
  }
}, add = TRUE, after = TRUE)

lock_owner <- data.frame(
  field = c(
    "pipeline_name", "pipeline_version", "gse_id", "run_id", "process_id",
    "host", "started_at", "staging_directory", "intended_final_directory"
  ),
  value = c(
    PIPELINE_NAME, PIPELINE_VERSION, gse_id, run_id, as.character(Sys.getpid()),
    as.character(Sys.info()[["nodename"]]), as.character(run_started_at),
    normalizePath(project_dir, winslash = "/", mustWork = FALSE),
    normalizePath(final_project_dir, winslash = "/", mustWork = FALSE)
  ),
  stringsAsFactors = FALSE
)
utils::write.table(
  lock_owner,
  file = file.path(lock_dir, "owner.tsv"),
  sep = "\t", quote = FALSE, row.names = FALSE, col.names = TRUE, na = ""
)

dir.create(project_dir, recursive = TRUE, showWarnings = FALSE)
if (!dir.exists(project_dir)) stop("Failed to create the isolated staging directory.")

# Define every output and failure-evidence path before registering the failure
# coordinator. No on.exit() path may depend on a variable bound later in main().
dirs <- list(
  source = file.path(project_dir, "00_source"),
  metadata = file.path(project_dir, "01_metadata"),
  annotation = file.path(project_dir, "02_annotation"),
  expression = file.path(project_dir, "03_expression"),
  results = file.path(project_dir, "04_results"),
  figures = file.path(project_dir, "05_figures"),
  reports = file.path(project_dir, "06_reports"),
  logs = file.path(project_dir, "07_logs"),
  manifest = file.path(project_dir, "08_manifest")
)
evidence_paths <- list(
  running = file.path(project_dir, "RUNNING"),
  success = file.path(project_dir, "SUCCESS"),
  failed = file.path(project_dir, "FAILED"),
  run_manifest = file.path(
    dirs$manifest, paste0(gse_id, "_run_manifest.tsv")
  ),
  qc_summary = file.path(
    dirs$manifest, paste0(gse_id, "_qc_summary.tsv")
  ),
  configuration_snapshot = file.path(
    dirs$manifest, paste0(gse_id, "_configuration_snapshot.tsv")
  ),
  artifact_inventory = file.path(
    dirs$manifest, paste0(gse_id, "_artifact_inventory.tsv")
  ),
  package_versions = file.path(
    dirs$manifest, paste0(gse_id, "_package_versions.tsv")
  ),
  geoquery_api_capabilities = file.path(
    dirs$manifest, paste0(gse_id, "_GEOquery_API_capabilities.tsv")
  ),
  rnaseq_advisory = file.path(
    dirs$manifest, paste0(gse_id, "_RNAseq_advisory.tsv")
  ),
  final_session_info = file.path(
    dirs$manifest, paste0(gse_id, "_sessionInfo.txt")
  ),
  ncbi_expected_sample_coverage = file.path(
    dirs$reports, paste0(gse_id, "_NCBI_expected_sample_coverage.tsv")
  ),
  series_soft_sample_metadata = file.path(
    dirs$source, paste0(gse_id, "_Series_SOFT_sample_metadata.tsv")
  ),
  series_soft_metadata_coverage = file.path(
    dirs$reports, paste0(gse_id, "_Series_SOFT_metadata_coverage.tsv")
  ),
  supplementary_expected_sample_coverage = file.path(
    dirs$reports,
    paste0(gse_id, "_supplementary_expected_sample_coverage.tsv")
  ),
  supplementary_validation = file.path(
    dirs$reports, paste0(gse_id, "_supplementary_validation.tsv")
  ),
  supplementary_inventory = file.path(
    dirs$manifest, paste0(gse_id, "_supplementary_inventory.tsv")
  ),
  gsematrix_roster_crosscheck = file.path(
    dirs$reports, paste0(gse_id, "_GSEMatrix_roster_crosscheck.tsv")
  ),
  source_decision = file.path(
    dirs$reports, paste0(gse_id, "_source_decision.tsv")
  )
)

if (!is.null(run_context)) {
  run_context$run_id <- run_id
  run_context$work_dir <- project_dir
  run_context$failed_dir <- NULL
  run_context$final_dir <- final_project_dir
  run_context$lock_dir <- lock_dir
}

status_path <- function(status, root = project_dir) file.path(root, status)
write_status <- function(status, root = project_dir, extra = character()) {
  writeLines(
    c(
      paste0("status: ", status),
      paste0("pipeline: ", PIPELINE_NAME, " v", PIPELINE_VERSION),
      paste0("gse_id: ", gse_id),
      paste0("run_id: ", run_id),
      paste0("time: ", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")),
      extra
    ),
    status_path(status, root)
  )
}

logging_active <- FALSE
log_con <- NULL
console_stderr <- NULL
close_logging <- function() {
  if (isTRUE(logging_active)) {
    try(sink(type = "message"), silent = TRUE)
    try(sink(type = "output"), silent = TRUE)
    try(close(log_con), silent = TRUE)
    logging_active <<- FALSE
  }
  if (!is.null(console_stderr)) {
    try(close(console_stderr), silent = TRUE)
    console_stderr <<- NULL
  }
  invisible(TRUE)
}

failure_context <- new.env(parent = emptyenv())
failure_context$pipeline_name <- PIPELINE_NAME
failure_context$pipeline_version <- PIPELINE_VERSION
failure_context$script_filename <- CURRENT_SCRIPT_FILENAME
failure_context$script_sha256 <- NA_character_
failure_context$gse_id <- gse_id
failure_context$run_id <- run_id
failure_context$run_started_at <- run_started_at
failure_context$project_dir <- project_dir
failure_context$final_project_dir <- final_project_dir
failure_context$failed_dir <- file.path(failed_root, paste0(gse_id, "_", run_id))
  failure_context$preserve_failed_runs <- PRESERVE_FAILED_RUNS
  failure_context$replace_existing_project <- REPLACE_EXISTING_PROJECT
failure_context$run_context <- run_context
failure_context$evidence_paths <- evidence_paths
failure_context$run_success <- FALSE
  failure_context$failure_prepared <- FALSE
  failure_context$owner_d_session <- NULL
failure_context$failure_log_fn <- function() {
  if (isTRUE(logging_active)) {
    message("[", format(Sys.time(), "%Y-%m-%d %H:%M:%S"),
            "] [ERROR] Workflow terminated before successful publication.")
  }
  invisible(NULL)
}
if (!is.null(run_context)) {
  run_context$failure_context <- failure_context
}

on.exit({
  if (!isTRUE(failure_context$run_success)) {
    try(failure_context$failure_log_fn(), silent = TRUE)
    unlink(
      c(failure_context$evidence_paths$running,
        failure_context$evidence_paths$success),
      force = TRUE
    )
    close_logging()
  } else {
    close_logging()
  }
}, add = TRUE)

write_status("RUNNING", extra = paste0("target: ", final_project_dir))
script_identity <- capture_current_script(project_dir)
failure_context$script_filename <- script_identity$filename
failure_context$script_sha256 <- script_identity$sha256

if (file.exists(final_project_dir) && !isTRUE(REPLACE_EXISTING_PROJECT)) {
  stop(
    "A finalized project already exists at ", final_project_dir,
    ". Existing results were not modified. A maintainer must explicitly set ",
    "REPLACE_EXISTING_PROJECT <- TRUE to archive and replace them."
  )
}

invisible(lapply(dirs, dir.create, recursive = TRUE, showWarnings = FALSE))
if (!all(vapply(dirs, dir.exists, logical(1)))) {
  stop("Failed to create the standard project directory structure.")
}

# A saved stderr() connection follows R's message sink. Open the process-level
# descriptor instead so stage lines remain visible while messages are logged.
console_stderr <- tryCatch(
  suppressWarnings(file("/dev/stderr", open = "at")),
  error = function(e) NULL
)
log_file <- file.path(dirs$logs, paste0(gse_id, "_run.log"))
log_con <- file(log_file, open = "wt")
logging_active <- TRUE
sink(log_con, type = "output", split = TRUE)
sink(log_con, type = "message", append = TRUE)

log_path_registry <- stage4_log_path_registry(
  project_root = project_dir,
  run_root = run_admin_dir,
  home_root = path.expand("~"),
  runtime_root = SOFTWARE_RUNTIME_ROOT,
  library_paths = .libPaths()
)

log_message <- function(level = "INFO", ...) {
  text <- paste0(..., collapse = "")
  text <- stage4_normalize_log_paths(text, log_path_registry)
  text <- sanitize_stage4_text(text)
  message(sprintf("[%s] [%s] %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S"),
                  level, text))
}

log_stage <- function(...) {
  stage_line <- paste0("[STAGE] ", paste0(..., collapse = ""))
  emit_terminal_line(
    stage_line, console_stderr, function(line) log_message("INFO", line)
  )
}

# Progress lines report actual completed counts for repeated operations with a
# known total. They are visible on the terminal like stage lines and never
# determine scientific success. The named unit is the operation's own unit
# (here: downloaded and parsed GSM metadata files), not samples or expression
# units.
log_progress <- function(...) {
  progress_line <- paste0(..., collapse = "")
  emit_terminal_line(
    progress_line, console_stderr, function(line) log_message("INFO", line)
  )
}

network_log <- function(message) {
  level <- if (grepl("final=failure", message, fixed = TRUE)) {
    "WARNING"
  } else {
    "INFO"
  }
  log_message(level, message)
}

log_message("INFO", "Starting ", PIPELINE_NAME, " v", PIPELINE_VERSION)
log_message("INFO", "GEO accession: ", gse_id)
log_message("INFO", "Run ID: ", run_id)
log_message("INFO", "Execution lock: ", file.path(
  "_runs", "locks", basename(lock_dir)
))
log_message("INFO", "Staging directory: ", file.path(
  "_runs", "staging", basename(project_dir)
))
log_message("INFO", "Final directory: ", gse_id)
log_stage("Checking R dependencies and GEOquery capabilities...")

# ============================================================================
# SECTION 2. DEPENDENCIES AND GEOQUERY API VALIDATION
# ============================================================================
#
# PURPOSE
#   Confirm that the R environment can support the workflow before downloading
#   or interpreting GEO data.
#
# NORMAL MODE
#   UPDATE_PIPELINE_PACKAGES is FALSE. Missing approved packages and declared
#   compatibility repairs are installed into R_LIBS_USER. Packages satisfying
#   the version and functional contracts are not upgraded. Actual versions and
#   selected library paths are recorded for provenance and diagnosis.
#
# MAINTENANCE MODE
#   Only the SOP maintainer may enable package updates. The workflow records
#   versions before and after the update and limits updates to the approved
#   package list. Updated environments still require regression testing.
#
# GEOQUERY API LEVELS
#   - Baseline functions are required for every study.
#   - RNA-seq functions are required only if the study needs the preferred NCBI
#     standardized-count route.
#   - The RNA-seq availability advisory is informative, not authoritative;
#     direct NCBI link validation remains decisive.
#   - GSM table-header access is needed only for a controlled Microarray scale
#     fallback.
#
# WHY BOTH PACKAGES AND FUNCTIONS ARE CHECKED
#   A package can be installed yet lack an API required by this SOP. Package
#   presence and function availability are therefore recorded separately.
#
# OUTPUTS / SAFE STOP
#   This section retains package versions, maintenance records and API
#   capabilities for the later README and Manifest. It stops when required
#   packages cannot be installed or baseline APIs are missing. Technology-
#   specific missing APIs produce a warning now and a stop later only if that
#   route is actually required.
# ----------------------------------------------------------------------------
if (!isTRUE(DEPENDENCY_WORKER_MODE)) {
cran_packages <- DEPENDENCY_MANIFEST$name[
  DEPENDENCY_MANIFEST$ecosystem == "R/CRAN" &
    DEPENDENCY_MANIFEST$dependency_class == "R_REQUIRED_RUNTIME"
]
bioc_packages <- DEPENDENCY_MANIFEST$name[
  DEPENDENCY_MANIFEST$ecosystem == "R/Bioconductor" &
    DEPENDENCY_MANIFEST$dependency_class == "R_REQUIRED_RUNTIME"
]
bootstrap_packages <- DEPENDENCY_MANIFEST$name[
  DEPENDENCY_MANIFEST$dependency_class == "R_BOOTSTRAP"
]
required_packages <- unique(c(cran_packages, bioc_packages))
version_tracked_packages <- unique(c(bootstrap_packages, required_packages))
compatibility_rules <- dependency_compatibility_rules()
functional_checks <- dependency_functional_checks()

dependency_context <- dependency_library_context()
dependency_engine_path <- file.path(SOFTWARE_RUNTIME_ROOT, script_identity$filename)
dependency_state <- bootstrap_dependencies_clean(
  cran = cran_packages,
  bioc = bioc_packages,
  bootstrap = bootstrap_packages,
  engine_path = dependency_engine_path,
  update = FALSE,
  library_paths = dependency_context$library_paths,
  install_library = dependency_context$user_library,
  compatibility_rules = compatibility_rules,
  functional_checks = functional_checks,
  logger_fn = log_message
)

if (isTRUE(UPDATE_PIPELINE_PACKAGES)) {
  package_versions_before_update <- dependency_versions_from_probe(
    dependency_state$final,
    version_tracked_packages
  )
  before_update_path <- file.path(
    dirs$manifest, paste0(gse_id, "_package_versions_before_update.tsv")
  )
  after_update_path <- file.path(
    dirs$manifest, paste0(gse_id, "_package_versions_after_update.tsv")
  )
  # write.table is used here because write_tsv() is defined in Section 3.
  utils::write.table(
    package_versions_before_update,
    file = before_update_path,
    sep = "\t", quote = FALSE, row.names = FALSE, col.names = TRUE, na = ""
  )

  if (!identical(gse_id, toupper(MAINTENANCE_TEST_GSE))) {
    log_message(
      "WARNING",
      "Package update mode is enabled, but the current dataset (", gse_id,
      ") is not the designated maintenance test dataset (",
      MAINTENANCE_TEST_GSE, ")."
    )
  }

  log_message("WARNING", "Package maintenance mode is enabled.")
  log_message("INFO", "Updating only the packages used directly by this SOP: ",
              paste(c(cran_packages, bioc_packages), collapse = ", "))
  dependency_state <- bootstrap_dependencies_clean(
    cran = cran_packages,
    bioc = bioc_packages,
    bootstrap = bootstrap_packages,
    engine_path = dependency_engine_path,
    update = TRUE,
    library_paths = dependency_context$library_paths,
    install_library = dependency_context$user_library,
    compatibility_rules = compatibility_rules,
    functional_checks = functional_checks,
    logger_fn = log_message
  )
}

suppressPackageStartupMessages({
  library(GEOquery)
  library(Biobase)
})

# Baseline APIs are mandatory for every study. NCBI RNA-seq APIs are checked
# now but required only after a study is classified as RNA-seq. This permits an
# older, otherwise compatible GEOquery release to process microarray data while
# preserving the rule that RNA-seq must not bypass the preferred NCBI counts
# route simply because the installed package cannot inspect that route.
baseline_geoquery_api <- c("getGEO", "getGEOSuppFiles")
# getGSEDownloadPageURLs is intentionally accessed from the GEOquery namespace:
# the pipeline must inspect the actual download links instead of accepting the
# package's broad raw_counts filename heuristic as proof of standardized data.
rnaseq_geoquery_api <- c(
  "getRNASeqData", "getGSEDownloadPageURLs", "getGEOfile"
)
rnaseq_advisory_geoquery_api <- c("hasRNASeqQuantifications")
gsm_header_geoquery_api <- c("Columns")
geoquery_api_names <- c(
  baseline_geoquery_api, rnaseq_geoquery_api, rnaseq_advisory_geoquery_api,
  gsm_header_geoquery_api
)
geoquery_api_available <- vapply(
  geoquery_api_names,
  function(fn) exists(fn, envir = asNamespace("GEOquery"), inherits = FALSE),
  logical(1)
)
baseline_geoquery_api_available <- all(
  geoquery_api_available[baseline_geoquery_api]
)
rnaseq_geoquery_api_available <- all(
  geoquery_api_available[rnaseq_geoquery_api]
)
rnaseq_advisory_geoquery_api_available <- all(
  geoquery_api_available[rnaseq_advisory_geoquery_api]
)
gsm_header_geoquery_api_available <- all(
  geoquery_api_available[gsm_header_geoquery_api]
)
if (!baseline_geoquery_api_available) {
  stop(
    "The installed GEOquery package lacks baseline API(s) required for all studies: ",
    paste(
      baseline_geoquery_api[!geoquery_api_available[baseline_geoquery_api]],
      collapse = ", "
    ),
    ". Run this SOP in planned package-maintenance mode before analysis."
  )
}
if (!rnaseq_geoquery_api_available) {
  log_message(
    "WARNING",
    "The installed GEOquery package lacks optional-at-startup RNA-seq API(s): ",
    paste(
      rnaseq_geoquery_api[!geoquery_api_available[rnaseq_geoquery_api]],
      collapse = ", "
    ),
    ". Microarray studies may continue; RNA-seq studies will stop after classification."
  )
}
if (!rnaseq_advisory_geoquery_api_available) {
  log_message(
    "WARNING",
    "The installed GEOquery package lacks the optional RNA-seq availability advisory: ",
    paste(
      rnaseq_advisory_geoquery_api[
        !geoquery_api_available[rnaseq_advisory_geoquery_api]
      ],
      collapse = ", "
    ),
    ". Direct NCBI link-pair validation remains authoritative."
  )
}
if (!gsm_header_geoquery_api_available) {
  log_message(
    "WARNING",
    "The installed GEOquery package lacks the optional GSM table-header accessor: ",
    paste(
      gsm_header_geoquery_api[!geoquery_api_available[gsm_header_geoquery_api]],
      collapse = ", "
    ),
    ". Routine Series Matrix processing may continue, but an uncertain ",
    "microarray scale cannot use the GSM VALUE-description fallback."
  )
}

package_versions <- dependency_versions_from_probe(
  dependency_state$final,
  version_tracked_packages
)
if (isTRUE(UPDATE_PIPELINE_PACKAGES)) {
  utils::write.table(
    package_versions,
    file = after_update_path,
    sep = "\t", quote = FALSE, row.names = FALSE, col.names = TRUE, na = ""
  )
}
geoquery_version <- as.character(utils::packageVersion("GEOquery"))
geoquery_api_report <- data.frame(
  api = c(geoquery_api_names, "getGEO_returnType_argument"),
  requirement_scope = c(
    rep("baseline_all_studies", length(baseline_geoquery_api)),
    rep("required_for_rnaseq_only", length(rnaseq_geoquery_api)),
    rep(
      "advisory_only_not_source_authority",
      length(rnaseq_advisory_geoquery_api)
    ),
    rep(
      "required_for_uncertain_microarray_GSM_header_fallback_only",
      length(gsm_header_geoquery_api)
    ),
    "compatibility_information"
  ),
  available = c(
    unname(geoquery_api_available),
    "returnType" %in% names(formals(GEOquery::getGEO))
  ),
  GEOquery_version = geoquery_version,
  stringsAsFactors = FALSE
)
log_message("INFO", "Dependency check completed. All required packages are available.")
}

# ============================================================================
# SECTION 3. GENERAL HELPERS
# ============================================================================
#
# PURPOSE
#   Define reusable technical operations so later scientific sections apply
#   one consistent rule to names, IDs, GEO objects, URLs and files. Defining a
#   helper does not execute the analysis.
#
# HELPER GROUPS
#   - Value/table helpers: missing text, name normalization and TSV writing.
#   - Identifier helpers: Ensembl versions, GSM accessions and URL parameters.
#   - Source-audit helpers: genuine NCBI RNA-seq count/annotation link pairs.
#   - Provenance helpers: paths, file metadata and SHA-256 checksums.
#   - GEO adapters: normalize ExpressionSet/SummarizedExperiment payloads and
#     retrieve Series Matrix objects with an explicit GPL fallback.
#
# IMPORTANT BOUNDARIES
#   Normalizing a name does not change the original value. Extracting a GSM
#   from a string does not prove sample identity. A checksum proves file
#   integrity, not scientific correctness. A helper prepares evidence; the
#   later section that owns the decision must still validate it.
#
# NCBI STANDARDIZED RNA-SEQ LINKS
#   Availability requires exactly one genuine type=rnaseq_counts raw-count URL
#   and exactly one matching annotation URL. Author files containing
#   "raw_counts" are not accepted as standardized NCBI data merely because of
#   their names.
#
# Changes to shared helpers can affect several routes and therefore require
# targeted contract checks and regression review.
# ----------------------------------------------------------------------------
write_tsv <- function(x, path, row_names = FALSE) {
  utils::write.table(x, file = path, sep = "\t", quote = FALSE,
                     row.names = row_names, col.names = TRUE, na = "")
}

normalize_name <- function(x) {
  gsub("[^a-z0-9]", "", tolower(as.character(x)))
}

find_column <- function(df, candidates) {
  if (is.null(df) || !ncol(df)) return(NA_character_)
  cn <- normalize_name(colnames(df))
  for (candidate in candidates) {
    hit <- match(normalize_name(candidate), cn)
    if (!is.na(hit)) return(colnames(df)[hit])
  }
  NA_character_
}

safe_character <- function(x) {
  x <- trimws(as.character(x))
  x[x %in% c("", "---", "NA", "N/A", "null", "NULL")] <- NA_character_
  x
}

strip_ensembl_version <- function(x) {
  x <- safe_character(x)
  sub("\\.[0-9]+$", "", x)
}

is_ensembl_gene <- function(x) {
  grepl("^ENS[A-Z]{0,6}G[0-9]+", strip_ensembl_version(x))
}

is_valid_entrez_id <- function(x) {
  x <- safe_character(x)
  !is.na(x) & grepl("^[0-9]+$", x)
}

unique_scalar <- function(x) {
  values <- unique(safe_character(x))
  values <- values[!is.na(values)]
  if (length(values) == 1L) values else NA_character_
}

is_excel_date_like_symbol <- function(x) {
  x <- safe_character(x)
  month <- paste(
    c(
      "Jan", "Feb", "Mar", "Apr", "May", "Jun",
      "Jul", "Aug", "Sep", "Sept", "Oct", "Nov", "Dec"
    ),
    collapse = "|"
  )
  pattern <- paste0(
    "^(?:[0-3]?[0-9][\\-_/ ](?:", month, ")|",
    "(?:", month, ")[\\-_/ ][0-3]?[0-9])$"
  )
  out <- !is.na(x) & grepl(pattern, x, ignore.case = TRUE, perl = TRUE)
  out[is.na(out)] <- FALSE
  out
}

classify_feature_id_namespace <- function(x, technology = NA_character_) {
  x <- safe_character(x)
  out <- rep("unknown", length(x))
  out[!is.na(x) & grepl("^MSTRG(?:[._-]|$)", x, ignore.case = TRUE)] <-
    "stringtie_mstrg"
  out[!is.na(x) &
        grepl("^ENS[A-Z]{0,6}T[0-9]+(?:\\.[0-9]+)?$", x)] <-
    "ensembl_transcript"
  out[!is.na(x) &
        grepl("^ENS[A-Z]{0,6}G[0-9]+(?:\\.[0-9]+)?$", x)] <-
    "ensembl_gene"
  out[!is.na(x) & grepl("^[0-9]+$", x)] <- "entrez_gene"
  if (identical(technology, "microarray")) {
    probe <- !is.na(x) & out == "unknown"
    out[probe] <- "affymetrix_probe"
  }
  out[!is.na(x) & out == "unknown"] <- "source_custom"
  out
}

annotation_reference_spec <- function(species,
                                      reference_root = ANNOTATION_REFERENCE_ROOT) {
  species <- tolower(safe_character(species))
  if (length(species) != 1L || is.na(species) ||
      !species %in% c("human", "mouse")) {
    return(NULL)
  }
  resource_specs <- list(
    human = list(
      resource_id = "gencode-v36-gene-table-v1",
      release = "36",
      assembly = "GRCh38.p13",
      species = "human",
      official_symbol_attribute = "gene_name",
      official_symbol_authority = "HGNC",
      ensembl_gene_pattern = "^ENSG[0-9]+(_PAR_Y)?$",
      table_filename = "gencode_v36_gene_table.tsv",
      provenance_filename = "gencode_v36_provenance.json",
      expected_row_count = 60660L,
      expected_snapshot_sha256 =
        "ae202ea47fcb72eb926887bb4e52979f5b8650b29d4fe5ae499f20de8b841355",
      expected_provenance_sha256 =
        "0cbb30918aba4466b3ec9c973ea3d2f6afcade7e6f5aafaa4a38416f3035163d"
    ),
    mouse = list(
      resource_id = "gencode-m25-gene-table-v1",
      release = "M25",
      assembly = "GRCm38.p6",
      species = "mouse",
      official_symbol_attribute = "gene_name",
      official_symbol_authority = "MGI",
      ensembl_gene_pattern = "^ENSMUSG[0-9]+(_PAR_Y)?$",
      table_filename = "gencode_vM25_gene_table.tsv",
      provenance_filename = "gencode_vM25_provenance.json",
      expected_row_count = 55401L,
      expected_snapshot_sha256 =
        "f71afe79d8e8eaa369753648080d993fcbc9ee83e2159e05ae01dd33c3fdca9a",
      expected_provenance_sha256 =
        "dc42bc85680dad50fd1d83d71571def379072292015630ff4c20c8ebf6a91515"
    )
  )
  spec <- resource_specs[[species]]
  c(spec, list(
    reference_id = ANNOTATION_REFERENCE_ID,
    snapshot_id = spec$resource_id,
    snapshot_path = file.path(reference_root, spec$table_filename),
    provenance_path = file.path(reference_root, spec$provenance_filename),
    reference_root = reference_root
  ))
}

validate_annotation_reference_identity <- function(snapshot_path,
                                                   provenance_path,
                                                   expected_spec) {
  if (!file.exists(snapshot_path) || !file.exists(provenance_path)) {
    stop("Annotation reference table or provenance is missing.")
  }
  if (any(!file_test("-f", c(snapshot_path, provenance_path))) ||
      any(nzchar(Sys.readlink(c(snapshot_path, provenance_path))))) {
    stop("Annotation reference artifacts must be ordinary files.")
  }
  observed_snapshot_sha256 <- sha256_file_machine(snapshot_path)
  if (!identical(
    observed_snapshot_sha256, expected_spec$expected_snapshot_sha256
  )) {
    stop(
      "Annotation reference table SHA-256 mismatch: expected ",
      expected_spec$expected_snapshot_sha256,
      "; observed ", observed_snapshot_sha256
    )
  }
  observed_provenance_sha256 <- sha256_file_machine(provenance_path)
  if (!identical(
    observed_provenance_sha256, expected_spec$expected_provenance_sha256
  )) {
    stop(
      "Annotation reference provenance SHA-256 mismatch: expected ",
      expected_spec$expected_provenance_sha256,
      "; observed ", observed_provenance_sha256
    )
  }
  list(
    file_sha256 = observed_snapshot_sha256,
    provenance_sha256 = observed_provenance_sha256
  )
}

normalize_annotation_reference_entities <- function(snapshot, expected_spec) {
  required <- c(
    "official_gene_symbol", "entrez_gene_id", "ensembl_gene_id", "gene_type"
  )
  if (!all(required %in% colnames(snapshot))) {
    stop(
      "Annotation reference table is missing required columns: ",
      paste(setdiff(required, colnames(snapshot)), collapse = ", ")
    )
  }
  if (nrow(snapshot) != as.integer(expected_spec$expected_row_count)) {
    stop(
      "Annotation reference row count mismatch: expected ",
      expected_spec$expected_row_count, "; observed ", nrow(snapshot)
    )
  }
  ensembl <- strip_ensembl_version(snapshot$ensembl_gene_id)
  valid_ensembl <- is.na(ensembl) |
    grepl(expected_spec$ensembl_gene_pattern, ensembl)
  if (any(!valid_ensembl)) {
    stop("Annotation reference contains a wrong-species Ensembl gene ID.")
  }
  symbol <- safe_character(snapshot$official_gene_symbol)
  gene_type <- safe_character(snapshot$gene_type)
  authority <- expected_spec$official_symbol_authority
  entrez_raw <- safe_character(snapshot$entrez_gene_id)
  # A gene row may carry several authoritative Entrez IDs. Each distinct value
  # becomes an entity row so lookups stay scalar and the existing
  # one-to-many/ambiguity rules apply; no representative is chosen.
  entity_rows <- vector("list", nrow(snapshot))
  for (i in seq_len(nrow(snapshot))) {
    values <- if (is.na(entrez_raw[i])) {
      NA_character_
    } else {
      parts <- trimws(strsplit(entrez_raw[i], ";", fixed = TRUE)[[1L]])
      parts <- parts[nzchar(parts)]
      if (length(parts)) parts else NA_character_
    }
    entity_rows[[i]] <- data.frame(
      ensembl_gene_id = rep(ensembl[i], length(values)),
      official_gene_symbol = rep(symbol[i], length(values)),
      official_symbol_authority = rep(authority, length(values)),
      entrezgene_id = values,
      description = rep(NA_character_, length(values)),
      gene_type = rep(gene_type[i], length(values)),
      stringsAsFactors = FALSE
    )
  }
  entities <- unique(do.call(rbind, entity_rows))
  rownames(entities) <- NULL
  nonempty_entrez <- !is.na(entities$entrezgene_id)
  if (any(nonempty_entrez & !is_valid_entrez_id(entities$entrezgene_id))) {
    stop("Annotation reference contains a non-scalar or nonnumeric Entrez ID.")
  }
  entities
}

build_annotation_reference_index <- function(snapshot) {
  entity_columns <- c(
    "ensembl_gene_id", "official_gene_symbol",
    "official_symbol_authority", "entrezgene_id", "description",
    "gene_type"
  )
  if (!all(entity_columns %in% colnames(snapshot))) {
    stop("Cannot index an annotation reference with missing entity fields.")
  }
  entities <- unique(snapshot[, entity_columns, drop = FALSE])
  rownames(entities) <- NULL
  pair_separator <- "\034"
  pair_key <- ifelse(
    !is.na(entities$ensembl_gene_id) & !is.na(entities$entrezgene_id),
    paste(
      entities$ensembl_gene_id, entities$entrezgene_id,
      sep = pair_separator
    ),
    NA_character_
  )
  build_keyed_summary <- function(values) {
    valid <- !is.na(values) & nzchar(values)
    keys <- unique(values[valid])
    if (!length(keys)) {
      return(data.frame(
        key = character(),
        candidate_signature = character(),
        n_candidates = integer(),
        entity_row = integer(),
        stringsAsFactors = FALSE
      ))
    }
    key_index <- match(values[valid], keys)
    groups <- split(
      which(valid),
      factor(key_index, levels = seq_along(keys)),
      drop = FALSE
    )
    n_candidates <- lengths(groups)
    data.frame(
      key = keys,
      candidate_signature = vapply(
        groups, paste, collapse = ",", character(1)
      ),
      n_candidates = as.integer(n_candidates),
      entity_row = as.integer(vapply(
        groups,
        function(rows) if (length(rows) == 1L) rows else NA_integer_,
        integer(1)
      )),
      stringsAsFactors = FALSE
    )
  }
  list(
    schema_version = "annotation_reference_index_v1",
    pair_separator = pair_separator,
    entities = entities,
    ensembl_gene_id = build_keyed_summary(entities$ensembl_gene_id),
    entrez_gene_id = build_keyed_summary(entities$entrezgene_id),
    official_gene_symbol =
      build_keyed_summary(entities$official_gene_symbol),
    ensembl_entrez_pair = build_keyed_summary(pair_key)
  )
}

load_annotation_snapshot <- function(snapshot_path, provenance_path,
                                     expected_spec) {
  missing <- !file.exists(snapshot_path) || !file.exists(provenance_path)
  if (missing) {
    return(list(
      status = "missing", data = NULL, index = NULL, manifest = NULL,
      spec = expected_spec,
      detail = paste0(
        "Expected annotation reference table and provenance were not both ",
        "available: ", basename(snapshot_path), " / ",
        basename(provenance_path)
      )
    ))
  }
  identity <- validate_annotation_reference_identity(
    snapshot_path, provenance_path, expected_spec
  )
  snapshot <- utils::read.delim(
    snapshot_path, stringsAsFactors = FALSE, check.names = FALSE,
    quote = "", comment.char = "", colClasses = "character",
    na.strings = character()
  )
  entities <- normalize_annotation_reference_entities(snapshot, expected_spec)
  index <- build_annotation_reference_index(entities)
  list(
    status = "available",
    data = entities,
    index = index,
    manifest = list(
      file_sha256 = identity$file_sha256,
      provenance_sha256 = identity$provenance_sha256,
      row_count = nrow(snapshot),
      entity_row_count = nrow(entities),
      resource_id = expected_spec$snapshot_id,
      release = expected_spec$release,
      species = expected_spec$species
    ),
    spec = expected_spec,
    detail = "Product-owned annotation reference table verified."
  )
}

inspect_annotation_reference_installation <- function(
    reference_root, required_spec) {
  canonical <- c(required_spec$table_filename, required_spec$provenance_filename)
  result <- list(
    root_exists = file.exists(reference_root) || dir.exists(reference_root),
    root_is_directory = dir.exists(reference_root),
    canonical_present_count = 0L,
    missing_canonical_files = canonical,
    status = "missing",
    validation_error = NA_character_,
    loaded_snapshot = NULL
  )
  if (!result$root_exists) return(result)
  if (!result$root_is_directory) {
    result$status <- "invalid"
    result$validation_error <- "Annotation reference root is not a directory."
    return(result)
  }

  present <- canonical[file.exists(file.path(reference_root, canonical))]
  result$canonical_present_count <- as.integer(length(present))
  result$missing_canonical_files <- setdiff(canonical, present)
  if (!length(present)) return(result)
  if (length(present) < length(canonical)) {
    result$status <- "incomplete"
    return(result)
  }

  installed_spec <- required_spec
  installed_spec$snapshot_path <- file.path(
    reference_root, required_spec$table_filename
  )
  installed_spec$provenance_path <- file.path(
    reference_root, required_spec$provenance_filename
  )
  validation <- tryCatch(
    load_annotation_snapshot(
      installed_spec$snapshot_path, installed_spec$provenance_path,
      installed_spec
    ),
    error = identity
  )
  if (inherits(validation, "error")) {
    result$status <- "invalid"
    result$validation_error <- conditionMessage(validation)
    return(result)
  }
  if (!identical(validation$status, "available")) {
    result$status <- "invalid"
    result$validation_error <-
      "Required annotation reference did not validate as available."
    return(result)
  }
  result$status <- "local_valid"
  result$validation_error <- NA_character_
  result$loaded_snapshot <- validation
  result
}

ensure_annotation_snapshot <- function(
    required_spec, reference_root = ANNOTATION_REFERENCE_ROOT) {
  if (!is.list(required_spec)) {
    stop("Annotation reference specification is invalid.")
  }
  inspection <- inspect_annotation_reference_installation(
    reference_root, required_spec
  )
  log_message(
    "INFO", "Annotation reference check: species=", required_spec$species,
    "; resource=", required_spec$snapshot_id,
    "; result=", inspection$status
  )
  if (identical(inspection$status, "local_valid")) {
    return(inspection$loaded_snapshot)
  }
  if (inspection$status %in% c("missing", "incomplete")) {
    return(list(
      status = "missing", data = NULL, index = NULL, manifest = NULL,
      spec = required_spec,
      detail = paste0(
        "Required annotation reference ", required_spec$snapshot_id,
        " is not installed; missing: ",
        paste(inspection$missing_canonical_files, collapse = ", ")
      )
    ))
  }
  # A present-but-corrupt or wrong-species/-release resource is rejected with a
  # truthful diagnostic. Production never downloads, substitutes or rewrites it.
  stop(
    "Annotation reference ", required_spec$snapshot_id,
    " is unavailable: ", inspection$validation_error
  )
}



get_url_query_parameter <- function(urls, key) {
  vapply(urls, function(url) {
    url <- gsub("&amp;", "&", as.character(url), fixed = TRUE)
    query <- sub("^[^?]*\\?", "", url)
    if (identical(query, url) || !nzchar(query)) return(NA_character_)
    parts <- strsplit(query, "&", fixed = TRUE)[[1]]
    names_raw <- sub("=.*$", "", parts)
    decoded_names <- vapply(
      names_raw,
      function(x) tryCatch(utils::URLdecode(x), error = function(e) x),
      character(1)
    )
    hit <- which(tolower(decoded_names) == tolower(key))
    if (length(hit) != 1L) return(NA_character_)
    value <- sub("^[^=]*=", "", parts[hit])
    if (!nzchar(value) || identical(value, parts[hit])) return(NA_character_)
    tryCatch(utils::URLdecode(value), error = function(e) NA_character_)
  }, character(1), USE.NAMES = FALSE)
}

audit_ncbi_rnaseq_links <- function(links) {
  links <- unique(safe_character(links))
  links <- links[!is.na(links)]
  if (!length(links)) {
    audit <- data.frame(
      url = character(), ncbi_geo_download_url = logical(), query_type = character(),
      file_name = character(), rnaseq_counts_type = logical(),
      standardized_role = character(), qualification_status = character(),
      stringsAsFactors = FALSE
    )
    return(list(
      audit = audit, available = FALSE, raw_count_urls = character(),
      annotation_urls = character(), status = "not_available_no_links"
    ))
  }

  query_type <- get_url_query_parameter(links, "type")
  file_name <- get_url_query_parameter(links, "file")
  ncbi_geo_download <- grepl(
    "^https?://([A-Za-z0-9-]+\\.)*ncbi\\.nlm\\.nih\\.gov/geo/download/\\?",
    links, ignore.case = TRUE, perl = TRUE
  )
  rnaseq_type <- !is.na(query_type) & tolower(query_type) == "rnaseq_counts"
  raw_role <- ncbi_geo_download & rnaseq_type & !is.na(file_name) &
    grepl("raw_counts", file_name, ignore.case = TRUE) &
    !grepl("annot\\.tsv\\.gz$", file_name, ignore.case = TRUE)
  annotation_role <- ncbi_geo_download & rnaseq_type & !is.na(file_name) &
    grepl("annot\\.tsv\\.gz$", file_name, ignore.case = TRUE)

  role <- rep("not_standardized_rnaseq", length(links))
  role[ncbi_geo_download & rnaseq_type] <- "unrecognized_rnaseq_counts_file"
  role[raw_role] <- "raw_counts"
  role[annotation_role] <- "annotation"
  qualification <- ifelse(
    role %in% c("raw_counts", "annotation"), "qualified", "rejected"
  )
  audit <- data.frame(
    url = links,
    ncbi_geo_download_url = ncbi_geo_download,
    query_type = query_type,
    file_name = file_name,
    rnaseq_counts_type = rnaseq_type,
    standardized_role = role,
    qualification_status = qualification,
    stringsAsFactors = FALSE
  )

  raw_urls <- links[raw_role]
  annotation_urls <- links[annotation_role]
  available <- length(raw_urls) == 1L && length(annotation_urls) == 1L
  status <- if (available) {
    "validated_complete_pair"
  } else if (!length(raw_urls) && !length(annotation_urls)) {
    "not_available_no_genuine_links"
  } else if (length(raw_urls) > 1L || length(annotation_urls) > 1L) {
    "ambiguous_pair_rejected"
  } else {
    "incomplete_pair_rejected"
  }
  list(
    audit = audit, available = available, raw_count_urls = raw_urls,
    annotation_urls = annotation_urls, status = status
  )
}

is_geo_expression_object <- function(x) {
  inherits(x, "ExpressionSet") || inherits(x, "SummarizedExperiment")
}

geo_object_type <- function(x) {
  if (inherits(x, "ExpressionSet")) return("ExpressionSet")
  if (inherits(x, "SummarizedExperiment")) return("SummarizedExperiment")
  class(x)[1] %||% "unknown"
}

normalize_sample_metadata <- function(metadata) {
  metadata <- as.data.frame(metadata, stringsAsFactors = FALSE)
  rn <- rownames(metadata)
  accession_col <- find_column(metadata, c("geo_accession", "geoaccession", "gsm"))
  parsed_rownames <- stage1_parse_canonical_gsm(rn)
  if (is.na(accession_col) && length(rn) == nrow(metadata) &&
      all(parsed_rownames$valid)) {
    metadata$geo_accession <- parsed_rownames$canonical
  }
  metadata
}

geo_platform_id <- function(x) {
  if (inherits(x, "ExpressionSet")) {
    value <- Biobase::annotation(x)
    return(if (length(value) && !is.na(value[1]) && nzchar(value[1])) {
      as.character(value[1])
    } else {
      NA_character_
    })
  }
  if (inherits(x, "SummarizedExperiment")) {
    md <- S4Vectors::metadata(x)
    candidates <- c(md$platform_id, md$platform, md$annotation)
    cd <- as.data.frame(SummarizedExperiment::colData(x), stringsAsFactors = FALSE)
    platform_col <- find_column(cd, c("platform_id", "platform", "gpl", "annotation"))
    if (!is.na(platform_col)) candidates <- c(candidates, unique(safe_character(cd[[platform_col]])))
    candidates <- safe_character(unlist(candidates, use.names = FALSE))
    candidates <- candidates[!is.na(candidates)]
    if (length(candidates)) return(candidates[1])
  }
  NA_character_
}

geo_object_metadata_entries <- function(x) {
  rows <- list()
  add_values <- function(field, value) {
    if (is.null(value) || is.environment(value) || is.function(value)) {
      return(invisible(NULL))
    }
    if (is.list(value)) {
      value_names <- names(value)
      if (is.null(value_names)) value_names <- rep("", length(value))
      for (i in seq_along(value)) {
        child_name <- value_names[i]
        if (is.na(child_name) || !nzchar(child_name)) {
          child_name <- paste0("item", i)
        }
        add_values(paste(field, child_name, sep = "."), value[[i]])
      }
      return(invisible(NULL))
    }
    values <- tryCatch(
      safe_character(as.character(unlist(value, use.names = FALSE))),
      error = function(e) character()
    )
    values <- values[!is.na(values)]
    if (length(values)) {
      rows[[length(rows) + 1L]] <<- data.frame(
        field = rep(field, length(values)), value = values,
        stringsAsFactors = FALSE
      )
    }
    invisible(NULL)
  }

  if (inherits(x, "ExpressionSet")) {
    experiment_data <- Biobase::experimentData(x)
    for (slot_name in slotNames(experiment_data)) {
      slot_value <- tryCatch(
        methods::slot(experiment_data, slot_name),
        error = function(e) NULL
      )
      add_values(
        paste("experimentData", slot_name, sep = "."), slot_value
      )
    }
  } else if (inherits(x, "SummarizedExperiment")) {
    add_values("metadata", S4Vectors::metadata(x))
  }

  if (!length(rows)) {
    return(data.frame(
      field = character(), value = character(), stringsAsFactors = FALSE
    ))
  }
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}

extract_geo_sample_metadata <- function(x) {
  if (inherits(x, "ExpressionSet")) {
    return(normalize_sample_metadata(Biobase::pData(x)))
  }
  if (inherits(x, "SummarizedExperiment")) {
    return(normalize_sample_metadata(SummarizedExperiment::colData(x)))
  }
  stop("Unsupported GEOquery expression object: ", paste(class(x), collapse = "/"))
}

extract_geo_payload <- function(x, preferred_assay = NULL) {
  if (inherits(x, "ExpressionSet")) {
    expr <- Biobase::exprs(x)
    metadata <- normalize_sample_metadata(Biobase::pData(x))
    annotation <- as.data.frame(Biobase::fData(x), stringsAsFactors = FALSE)
    assay_name <- "exprs"
  } else if (inherits(x, "SummarizedExperiment")) {
    n_assays <- length(SummarizedExperiment::assays(x))
    if (!n_assays) stop("SummarizedExperiment contains no assays.")
    assay_names <- SummarizedExperiment::assayNames(x)
    display_assay_names <- if (length(assay_names) == n_assays) {
      assay_names
    } else {
      paste0("assay_", seq_len(n_assays))
    }
    assay_index <- 1L
    if (!is.null(preferred_assay) && length(assay_names) && preferred_assay %in% assay_names) {
      assay_index <- match(preferred_assay, assay_names)
    } else if (length(assay_names) && "counts" %in% assay_names) {
      assay_index <- match("counts", assay_names)
    }
    expr <- SummarizedExperiment::assay(x, assay_index)
    metadata <- normalize_sample_metadata(SummarizedExperiment::colData(x))
    annotation <- as.data.frame(SummarizedExperiment::rowData(x), stringsAsFactors = FALSE)
    assay_name <- display_assay_names[assay_index]
  } else {
    stop("Unsupported GEOquery expression object: ", paste(class(x), collapse = "/"))
  }

  expr <- as.matrix(expr)
  suppressWarnings(storage.mode(expr) <- "numeric")
  if (!nrow(annotation)) {
    annotation <- data.frame(feature_id = rownames(expr), stringsAsFactors = FALSE)
  }
  if (is.null(rownames(annotation)) && !is.null(rownames(expr))) {
    rownames(annotation) <- rownames(expr)
  }
  list(
    expr = expr,
    metadata = metadata,
    annotation = annotation,
    platform_id = geo_platform_id(x),
    object_type = geo_object_type(x),
    assay_name = assay_name
  )
}

classify_geo_object_assay_eligibility <- function(x) {
  if (!is_geo_expression_object(x)) {
    stop("Assay eligibility requires a GEO expression object.")
  }

  payload <- extract_geo_payload(x)
  metadata <- as.data.frame(payload$metadata, stringsAsFactors = FALSE)
  sample_count <- ncol(payload$expr)
  feature_count <- nrow(payload$expr)
  platform_id <- payload$platform_id %||% "unknown_GPL"
  assess_platform <- function(evidence) {
    defaults <- list(
      mode = "platform_assay", platform_id = platform_id,
      sample_count = as.integer(sample_count),
      feature_count = as.integer(feature_count),
      source_identity = list(
        platform_id = platform_id, object_type = payload$object_type,
        assay_name = payload$assay_name
      ),
      precondition_detail = NULL,
      expression_evidence = character(), unsupported_evidence = character(),
      microarray_evidence = "", rnaseq_evidence = "",
      technology_conflict = FALSE,
      technology_detail =
        "Platform-specific expression technology remained unresolved.",
      complete_rna = FALSE, complete_expression = FALSE,
      expression_conflict = FALSE, complete_genomic = FALSE,
      complete_unsupported = FALSE, unsupported_conflict = FALSE,
      qualified_microarray = FALSE, qualified_rnaseq = FALSE
    )
    route_evidence <- utils::modifyList(defaults, evidence)
    assessment <- derive_candidate_local_assessment(
      candidate_identity = platform_id,
      context_identity = "PR-01:platform-assay", route = "PR-01",
      parsed_candidate = NULL, mapping_fact = NULL, integrity_fact = NULL,
      scale_fact = NULL, scale_evidence_bundle = NULL,
      route_evidence = route_evidence
    )
    projection <- assessment$scientific_evidence$legacy_projection
    attr(projection, "candidate_assessment") <- assessment
    projection
  }

  if (!sample_count || !feature_count) {
    return(assess_platform(list(
      precondition_detail =
        "The platform object has no feature-by-sample assay structure."
    )))
  }
  if (!nrow(metadata) || nrow(metadata) != sample_count) {
    return(assess_platform(list(
      precondition_detail = paste0(
        "Platform-specific sample metadata rows (", nrow(metadata),
        ") do not match assay columns (", sample_count, ")."
      )
    )))
  }

  field_names <- colnames(metadata)
  normalized_fields <- normalize_name(field_names)
  matching_fields <- function(pattern) {
    field_names[grepl(pattern, normalized_fields, perl = TRUE)]
  }
  substrate_fields <- matching_fields(
    "^(type|molecule(ch[0-9]+)?|moleculetype(ch[0-9]+)?)$"
  )
  direct_assay_fields <- unique(c(
    matching_fields(
      paste0(
        "^(assay|technology|librarystrategy|librarysource)(ch[0-9]+)?$"
      )
    ),
    matching_fields(
      paste0(
        "^(description[0-9]*|dataprocessing[0-9]*|",
        "platform(title|technology|description)[0-9]*)$"
      )
    )
  ))
  processing_fields <- matching_fields("^dataprocessing[0-9]*$")
  label_protocol_fields <- matching_fields("^labelprotocol(ch[0-9]+)?[0-9]*$")
  hybridization_protocol_fields <- matching_fields(
    "^(hybprotocol|hybridizationprotocol)(ch[0-9]+)?[0-9]*$")
  scan_protocol_fields <- matching_fields("^scanprotocol(ch[0-9]+)?[0-9]*$")
  library_strategy_fields <- matching_fields("^librarystrategy(ch[0-9]+)?[0-9]*$")
  library_source_fields <- matching_fields("^librarysource(ch[0-9]+)?[0-9]*$")
  instrument_fields <- matching_fields("^instrumentmodel(ch[0-9]+)?[0-9]*$")
  file_identity_fields <- matching_fields(
    "^(relation|supplementaryfile)(ch[0-9]+)?[0-9]*$")
  row_text <- function(fields) {
    if (!length(fields)) return(rep("", nrow(metadata)))
    vapply(seq_len(nrow(metadata)), function(i) {
      values <- safe_character(unlist(
        metadata[i, fields, drop = FALSE], use.names = FALSE
      ))
      paste(values[!is.na(values)], collapse = " ")
    }, character(1))
  }
  complete_nonempty <- function(fields) {
    if (!length(fields)) return(FALSE)
    values <- trimws(row_text(fields))
    normalized_values <- tolower(gsub("[[:space:]]+", " ", values, perl = TRUE))
    length(values) == sample_count && all(nzchar(values)) &&
      length(unique(normalized_values)) == 1L
  }
  complete_match <- function(fields, pattern) {
    if (!length(fields)) return(FALSE)
    values <- tolower(row_text(fields))
    length(values) == sample_count && all(grepl(pattern, values, perl = TRUE))
  }

  substrate_text <- tolower(row_text(substrate_fields))
  direct_assay_text <- tolower(row_text(direct_assay_fields))
  rna_pattern <- paste0(
    "(^|[^a-z])(",
    "rna|mrna|messenger[[:space:]]+rna|total[[:space:]]+rna",
    ")([^a-z]|$)"
  )
  genomic_dna_pattern <- paste0(
    "(^|[^a-z])(",
    "genomic([[:space:]]+dna)?|genomicdna",
    ")([^a-z]|$)"
  )
  expression_pattern <- paste0(
    "gene[[:space:]_-]*expression|expression[[:space:]_-]*profiling|",
    "transcript(ome)?[[:space:]_-]*expression|expression[[:space:]_-]*microarray"
  )
  unsupported_pattern <- paste0(
    "methylation|differential[[:space:]_-]*methylation|",
    "cpg([[:space:]_-]*(array|profil|probe))?|bisulfite"
  )
  microarray_pattern <- paste0(
    "microarray|microarray[[:space:]]+suite|mas[ ._-]*5|",
    "affymetrix|oligonucleotide[[:space:]_-]*array"
  )

  rna_rows <- grepl(rna_pattern, substrate_text, perl = TRUE)
  genomic_rows <- grepl(genomic_dna_pattern, substrate_text, perl = TRUE)
  expression_rows <- grepl(
    expression_pattern, direct_assay_text, perl = TRUE
  )
  unsupported_rows <- grepl(
    unsupported_pattern, direct_assay_text, perl = TRUE
  )
  microarray_rows <- grepl(
    microarray_pattern, direct_assay_text, perl = TRUE
  )
  array_protocol_class <- complete_nonempty(label_protocol_fields) &&
    complete_nonempty(hybridization_protocol_fields) &&
    complete_nonempty(scan_protocol_fields)
  array_identity_pattern <- paste0(
    "expression[[:space:]_-]*(beadchip|beadarray|array)|",
    "transcript([[:space:]_-]*expression)?[[:space:]_-]*array|",
    "microarray|oligonucleotide[[:space:]_-]*(beads?|array)|",
    "in[[:space:]_-]*situ[[:space:]_-]*oligonucleotide"
  )
  array_identity_class <- complete_match(direct_assay_fields, array_identity_pattern)
  processing_lower_rows <- tolower(row_text(processing_fields))
  processing_concepts <- cbind(
    expression_signal = grepl(
      "expression[[:space:]_-]*(intensit|signal|values?)",
      processing_lower_rows, perl = TRUE),
    background = grepl(
      "background[[:space:]_-]*(correct|adjust)",
      processing_lower_rows, perl = TRUE),
    normalization = grepl(
      "quantile|normali[sz]|global[[:space:]_-]*scal",
      processing_lower_rows, perl = TRUE),
    array_software = grepl(
      paste0(
        "microarray[[:space:]]+suite|",
        "(^|[^a-z0-9])(mas[ ._-]*5|rma|gcrma)([^a-z0-9]|$)"),
      processing_lower_rows, perl = TRUE) | grepl(
      "beadstudio|genomestudio|probe[[:space:]_-]*(summari[sz]|level)",
      processing_lower_rows, perl = TRUE)
  )
  array_processing_class <- length(processing_lower_rows) == sample_count &&
    all(rowSums(processing_concepts) >= 2L) &&
    all(processing_concepts[, "expression_signal"] |
          processing_concepts[, "array_software"])
  feature_fields <- normalize_name(colnames(payload$annotation))
  probe_feature_class <- sum(grepl(
    "probe|sequence|arrayaddress|oligonucleotide", feature_fields,
    perl = TRUE)) >= 2L
  microarray_classes <- c(
    array_experimental_protocol = array_protocol_class,
    structured_array_identity = array_identity_class,
    array_expression_processing = array_processing_class,
    probe_feature_corroboration = probe_feature_class
  )

  rnaseq_identity_pattern <- paste0(
    "rna[[:space:]_-]*seq|",
    "expression[[:space:]_-]*profiling[[:space:]_-]*by[[:space:]_-]*",
    "high[[:space:]_-]*throughput[[:space:]_-]*sequencing|",
    "transcriptome[[:space:]_-]*sequencing|",
    "sequencing[[:space:]_-]*based[[:space:]_-]*expression"
  )
  rnaseq_identity_class <- complete_match(
    unique(c(direct_assay_fields, library_strategy_fields)),
    rnaseq_identity_pattern)
  transcriptomic_library_class <- complete_match(
    library_source_fields, "(^|[^a-z])transcriptomic([^a-z]|$)")
  sequencing_instrument_class <- complete_match(instrument_fields, "sequenc")
  read_file_class <- complete_match(
    file_identity_fields,
    "([^a-z0-9]|^)(fastq|fq|bam|cram|sra)([^a-z0-9]|$)")
  sequencing_processing_class <- complete_match(
    processing_fields,
    paste0(
      "(^|[^a-z])(star|hisat|tophat|featurecounts|htseq|",
      "salmon|kallisto)([^a-z]|$)")
  )
  sequencing_abundance_class <- complete_match(
    unique(c(processing_fields, file_identity_fields)),
    paste0(
      "read[[:space:]_-]*counts?|gene[[:space:]_-]*counts?|",
      "transcript[[:space:]_-]*counts?|raw[[:space:]_-]*counts?|",
      "(^|[^a-z])(tpm|fpkm|rpkm|cpm)([^a-z]|$)")
  )
  rnaseq_classes <- c(
    transcriptomic_library = transcriptomic_library_class,
    sequencing_instrument = sequencing_instrument_class,
    read_file_identity = read_file_class,
    sequencing_processing = sequencing_processing_class,
    sequencing_abundance = sequencing_abundance_class
  )
  core_array_classes <- c(
    "array_experimental_protocol", "structured_array_identity",
    "array_expression_processing")
  qualified_microarray <- sum(microarray_classes) >= 2L &&
    any(microarray_classes[core_array_classes])
  qualified_rnaseq <- rnaseq_identity_class && any(rnaseq_classes)
  technology_conflict <- qualified_microarray && qualified_rnaseq
  microarray_evidence <- paste(
    names(microarray_classes)[microarray_classes], collapse = " | ")
  rnaseq_evidence <- paste(
    c(
      if (rnaseq_identity_class) "sequencing_identity",
      names(rnaseq_classes)[rnaseq_classes]),
    collapse = " | ")
  complete_rna <- length(rna_rows) == sample_count && all(rna_rows)
  complete_genomic <- length(genomic_rows) == sample_count &&
    all(genomic_rows)
  complete_expression <- length(expression_rows) == sample_count &&
    all(expression_rows)
  complete_unsupported <- length(unsupported_rows) == sample_count &&
    all(unsupported_rows)
  expression_evidence <- character()
  unsupported_evidence <- character()
  if (complete_rna) {
    expression_evidence <- c(
      expression_evidence,
      paste0(
        "Complete platform-specific RNA substrate evidence across ",
        sample_count, "/", sample_count, " samples (fields: ",
        paste(substrate_fields, collapse = ", "), ")."
      )
    )
  }
  if (complete_expression) {
    expression_evidence <- c(
      expression_evidence,
      paste0(
        "Complete platform-specific gene-expression evidence across ",
        sample_count, "/", sample_count, " samples (fields: ",
        paste(direct_assay_fields, collapse = ", "), ")."
      )
    )
  }
  if (length(microarray_rows) == sample_count && all(microarray_rows)) {
    expression_evidence <- c(
      expression_evidence,
      paste0(
        "Complete platform-specific microarray-method corroboration across ",
        sample_count, "/", sample_count, " samples."
      )
    )
  }
  if (complete_genomic) {
    unsupported_evidence <- c(
      unsupported_evidence,
      paste0(
        "Complete platform-specific genomic-DNA substrate evidence across ",
        sample_count, "/", sample_count, " samples (fields: ",
        paste(substrate_fields, collapse = ", "), ")."
      )
    )
  }
  if (complete_unsupported) {
    unsupported_evidence <- c(
      unsupported_evidence,
      paste0(
        "Complete platform-specific methylation-assay evidence across ",
        sample_count, "/", sample_count, " samples (fields: ",
        paste(direct_assay_fields, collapse = ", "), ")."
      )
    )
  }

  expression_conflict <- any(genomic_rows) || any(unsupported_rows)
  unsupported_conflict <- any(rna_rows) || any(expression_rows)
  assess_platform(list(
    expression_evidence = expression_evidence,
    unsupported_evidence = unsupported_evidence,
    microarray_evidence = microarray_evidence,
    rnaseq_evidence = rnaseq_evidence,
    technology_conflict = technology_conflict,
    complete_rna = complete_rna,
    complete_expression = complete_expression,
    expression_conflict = expression_conflict,
    complete_genomic = complete_genomic,
    complete_unsupported = complete_unsupported,
    unsupported_conflict = unsupported_conflict,
    qualified_microarray = qualified_microarray,
    qualified_rnaseq = qualified_rnaseq
  ))
}

get_geo_series_objects <- function(accession, destination) {
  directory_url <- geo_series_matrix_directory_url(accession)
  matrix_files <- retry_network_request(
    resource_role = "series_matrix",
    url = directory_url,
    operation_fn = function(attempt) {
      read_geo_directory_listing_once(directory_url)
    },
    logger_fn = network_log
  )
  matrix_files <- unique(as.character(matrix_files))
  unsafe <- is.na(matrix_files) | !nzchar(matrix_files) |
    basename(matrix_files) != matrix_files |
    grepl("[?#]", matrix_files)
  if (any(unsafe)) {
    stop("Series Matrix directory returned an unsafe filename.")
  }
  if (!length(matrix_files)) {
    result <- list()
    attr(result, "sop_gpl_annotation_mode") <- "SeriesMatrix_unavailable"
    return(result)
  }

  matrix_paths <- vapply(matrix_files, function(file_name) {
    download_network_file(
      paste0(directory_url, file_name),
      file.path(destination, file_name),
      resource_role = "series_matrix",
      logger_fn = network_log
    )
  }, character(1))
  names(matrix_paths) <- matrix_files

  gpl_annotation_mode <- "GPL_included"
  result <- lapply(matrix_paths, function(matrix_path) {
    matrix_without_gpl <- GEOquery::getGEO(
      filename = matrix_path, destdir = destination, getGPL = FALSE
    )
    matrix_object <- if (is.list(matrix_without_gpl) &&
                         length(matrix_without_gpl) == 1L) {
      matrix_without_gpl[[1L]]
    } else {
      matrix_without_gpl
    }
    gpl_id <- geo_platform_id(matrix_object)
    gpl_result <- capture_acquisition_result(
      function() {
        if (is.na(gpl_id) || !grepl("^GPL[0-9]+$", gpl_id)) {
          stop("Series Matrix did not identify one valid GPL accession.")
        }
        download_network_file(
          geo_gpl_soft_url(gpl_id),
          file.path(destination, paste0(gpl_id, ".soft.gz")),
          resource_role = "gpl_metadata", logger_fn = network_log
        )
        stage4_capture_logged_output(
          function() GEOquery::getGEO(
            filename = matrix_path, destdir = destination, getGPL = TRUE
          ),
          logger_fn = log_message,
          registry = log_path_registry
        )
      }
    )
    if (inherits(gpl_result, "sop_geo_external_access_failure")) {
      stop(gpl_result)
    }
    if (inherits(gpl_result, "error")) {
      log_message(
        "WARNING",
        "Series Matrix GPL annotation was unavailable or malformed; ",
        "using the already parsed local matrix without GPL data. ",
        conditionMessage(gpl_result)
      )
      gpl_annotation_mode <<- "SeriesMatrix_fallback_without_GPL"
      matrix_without_gpl
    } else {
      gpl_result
    }
  })
  names(result) <- matrix_files
  attr(result, "sop_gpl_annotation_mode") <- gpl_annotation_mode
  result
}

build_ncbi_rnaseq_data_from_local_files <- function(
    raw_count_path, annotation_path, annotation_url, series_object = NULL,
    series_soft_metadata = NULL, expected_gsm = NULL) {
  use_series_object <- is.null(series_soft_metadata)
  if (use_series_object && !is_geo_expression_object(series_object)) {
    stop("NCBI count construction requires one locally retrieved GEO Series object.")
  }
  if (!use_series_object &&
      (!is.data.frame(series_soft_metadata) || !nrow(series_soft_metadata) ||
       !is.list(expected_gsm))) {
    stop(
      "NCBI count construction requires eligible Series SOFT metadata and roster."
    )
  }
  read_counts <- get(
    "readRNAQuantRawCounts", envir = asNamespace("GEOquery"),
    inherits = FALSE
  )
  read_annotation <- get(
    "readRNAQuantAnnotation", envir = asNamespace("GEOquery"),
    inherits = FALSE
  )
  extract_genome_info <- get(
    "urlExtractRNASeqQuantGenomeInfo", envir = asNamespace("GEOquery"),
    inherits = FALSE
  )
  quantifications <- list(
    quants = read_counts(raw_count_path),
    annotation = read_annotation(annotation_path)
  )
  if (use_series_object) {
    series_se <- methods::as(series_object, "SummarizedExperiment")
    sample_metadata <- SummarizedExperiment::colData(series_se)
    object_metadata <- S4Vectors::metadata(series_se)
  } else {
    ordered_metadata <- order_series_soft_metadata_for_count_columns(
      series_soft_metadata, expected_gsm,
      colnames(quantifications$quants)
    )
    sample_metadata <- S4Vectors::DataFrame(
      ordered_metadata, row.names = rownames(ordered_metadata)
    )
    object_metadata <- list()
  }
  object_metadata$genomeInfo <- extract_genome_info(annotation_url)
  object_metadata$created_at <- Sys.time()
  SummarizedExperiment::SummarizedExperiment(
    assays = list(counts = quantifications$quants),
    rowData = quantifications$annotation,
    colData = sample_metadata,
    metadata = object_metadata
  )
}

# ============================================================================
# SECTION 4. MATRIX PROFILING, TECHNOLOGY AND SCALE CLASSIFICATION
# ============================================================================
#
# PURPOSE
#   Define the evidence rules for two separate questions: which supported
#   technology produced the data, and what the selected matrix values mean.
#   These functions are applied later after GEO discovery and source routing.
#
# TECHNOLOGY IS NOT SCALE
#   Technology may be Microarray or bulk RNA-seq. Scale may be raw counts,
#   normalized RNA-seq abundance, VST/rlog, processed log-like Microarray
#   expression or processed linear Microarray intensity. One does not determine
#   the other.
#
# EVIDENCE HIERARCHY
#   The classifier combines source identity, structured assay/processing
#   metadata, platform information, contextual narrative and numeric matrix
#   properties. Narrative text and numeric shape are corroborating evidence;
#   neither can override contradictory direct assay evidence.
#
# MATRIX PROFILE
#   The numeric profile records dimensions, range, percentiles, missing/zero/
#   negative fractions and integer-likeness. These properties test whether a
#   declared scale is plausible. They do not establish biological meaning by
#   themselves.
#
# TECHNOLOGY CLASSIFICATION
#   Direct GEO assay fields are separated from Series titles, abstracts and
#   designs. Narrative mentions may describe comparison datasets rather than
#   the deposited assay. Unsupported direct evidence such as ChIP-seq,
#   ATAC-seq, methylation or small-RNA profiling is not reinterpreted as bulk
#   expression simply because a numeric table exists.
#
# CONFIDENCE
#   High confidence generally requires an explicit evidence source plus
#   independent support. Medium confidence is supported but less complete. Low
#   confidence is insufficient for routine automated publication. Scores aid
#   audit but never cancel conflicts.
#
# SCALE CLASSIFICATION
#   Source identity, authoritative metadata and numeric compatibility are
#   evaluated together. Conflicting scale labels remain low confidence. Numeric
#   shapes without adequate metadata receive cautious labels such as
#   count_like_unknown, linear_abundance_unknown or transformed_unknown.
#
# CONTROLLED MICROARRAY ROUTES
#   - MAS 5.0 linear intensity requires authoritative MAS5 metadata,
#     non-negative high dynamic range and no explicit log/RMA evidence.
#   - Quantile normalization alone says nothing about log transformation. The
#     quantile-linear route additionally requires primary metadata, complete
#     GSM VALUE-description consensus, compatible values and no log evidence.
#   - GSM VALUE descriptions are inspected only when primary Microarray scale
#     evidence remains weak. Every mapped GSM must return exactly one complete,
#     consistent definition; partial consensus is rejected.
#
# CLASSIFICATION DOES NOT TRANSFORM DATA
#   These functions do not normalize, calculate TPM/FPKM/CPM/VST/rlog, apply
#   log transformation or reverse a transformation. They classify the values
#   deposited by GEO; optional visualization output is created later.
#
# OUTPUTS / SAFE STOP
#   The functions return profiles, technology/scale types, confidence and
#   auditable evidence. Later control stops when technology is unsupported or
#   conflicting, scale confidence remains low, count values are incompatible,
#   or required GSM evidence is incomplete.
# ----------------------------------------------------------------------------
adapt_matrix_integrity_candidate <- function(
    expr, source_identity, source_table_schema, physical_headers,
    feature_column = NA_character_, excluded_columns = character(),
    expression_column_indices, parser_evidence) {
  list(
    schema_id = "SOP_GEO_PARSED_CANDIDATE_V1",
    source_identity = source_identity,
    source_table_schema = source_table_schema,
    physical_headers = physical_headers,
    feature_column = feature_column,
    excluded_columns = excluded_columns,
    expression_column_indices = as.integer(expression_column_indices),
    expression_headers = colnames(expr),
    feature_ids = if (is.null(rownames(expr))) {
      paste0("feature_", seq_len(nrow(expr)))
    } else {
      rownames(expr)
    },
    matrix = expr,
    parser_evidence = parser_evidence
  )
}

derive_geo_object_integrity_bundle <- function(expression_object) {
  if (is.null(expression_object)) {
    return(list(mapping_fact = NULL, integrity_fact = NULL))
  }
  payload <- extract_geo_payload(expression_object)
  mapping_fact <- derive_validated_gsm_mapping_fact(
    colnames(payload$expr), payload$metadata,
    variant = "PR-01", final_strict = TRUE
  )
  if (!nrow(payload$expr) || !ncol(payload$expr)) {
    return(list(
      mapping_fact = mapping_fact,
      parsed_candidate = NULL,
      integrity_fact = NULL
    ))
  }
  parsed_candidate <- adapt_matrix_integrity_candidate(
    payload$expr,
    source_identity = list(
      route = "PR-01", source = "series_matrix",
      platform_id = payload$platform_id,
      object_type = payload$object_type,
      assay_name = payload$assay_name
    ),
    source_table_schema = list(
      adapter = "PR-01-assay",
      expression_discovery = "not_rerun",
      physical_header_source = "assay_colnames"
    ),
    physical_headers = colnames(payload$expr),
    expression_column_indices = seq_len(ncol(payload$expr)),
    parser_evidence = list(
      adapter = "PR-01-assay",
      source_row_order = seq_len(nrow(payload$expr)),
      coercion = "accepted_assay_matrix_unchanged",
      all_nonfinite_filtering = "not_rerun",
      feature_relabeling = "not_rerun",
      expression_column_discovery = "not_rerun"
    )
  )
  list(
    mapping_fact = mapping_fact,
    parsed_candidate = parsed_candidate,
    integrity_fact = derive_matrix_integrity_fact(
      parsed_candidate, mapping_fact, "PR-01"
    )
  )
}

classify_study <- function(expression_object = NULL, supplementary_names = character(),
                           ncbi_counts_available = FALSE,
                           integrity_fact = NULL,
                           validated_mapping_fact = NULL) {
  platform_text <- ""
  processing_text <- ""
  processing_entries <- character()
  assay_metadata_text <- ""
  series_assay_metadata_text <- ""
  series_narrative_text <- ""
  direct_assay_metadata_text <- ""
  object_metadata_text <- ""
  matrix_profile <- NULL
  selected_eligibility <- if (!is.null(expression_object)) {
    attr(expression_object, "sop_geo_object_eligibility", exact = TRUE)
  } else {
    NULL
  }
  platform_screened_expression <- is.list(selected_eligibility) &&
    identical(selected_eligibility$status, "eligible_expression")
  platform_technology_hint <- if (platform_screened_expression) {
    selected_eligibility$technology_hint %||% "unresolved"
  } else {
    "unresolved"
  }
  platform_microarray_hint <- identical(platform_technology_hint, "microarray")
  platform_rnaseq_hint <- identical(platform_technology_hint, "rnaseq")
  platform_technology_conflict <- platform_screened_expression && isTRUE(
    selected_eligibility$technology_conflict)
  platform_technology_unresolved <- platform_screened_expression && identical(
    platform_technology_hint, "unresolved")
  platform_specific_eligibility_text <- if (
      platform_screened_expression
  ) {
    paste(selected_eligibility$expression_evidence, collapse = " ")
  } else {
    ""
  }

  if (!is.null(expression_object)) {
    payload <- extract_geo_payload(expression_object)
    object_metadata_entries <- geo_object_metadata_entries(expression_object)
    object_metadata_text <- paste(
      object_metadata_entries$value, collapse = " "
    )
    if (nrow(object_metadata_entries)) {
      normalized_metadata_fields <- normalize_name(
        object_metadata_entries$field
      )
      structured_assay_entry <- grepl(
        "(type|assay|technology|librarystrategy|librarysource)$",
        normalized_metadata_fields, perl = TRUE
      )
      narrative_entry <- grepl(
        "(title|abstract|summary|overalldesign|description)$",
        normalized_metadata_fields, perl = TRUE
      )
      series_assay_metadata_text <- paste(
        object_metadata_entries$value[structured_assay_entry],
        collapse = " "
      )
      series_narrative_text <- paste(
        object_metadata_entries$value[narrative_entry],
        collapse = " "
      )
    }
    pd <- payload$metadata
    fd <- payload$annotation
    platform_text <- paste(
      payload$platform_id,
      paste(colnames(fd), collapse = " "),
      collapse = " "
    )
    processing_cols <- grep(
      "data_processing|extract_protocol|normalization|processing",
      colnames(pd), ignore.case = TRUE, value = TRUE
    )
    if (length(processing_cols)) {
      processing_entries <- unique(safe_character(
        unlist(pd[, processing_cols, drop = FALSE], use.names = FALSE)
      ))
      processing_entries <- processing_entries[
        !is.na(processing_entries) & nzchar(trimws(processing_entries))
      ]
      processing_text <- paste(processing_entries, collapse = " ")
    }
    normalized_sample_fields <- normalize_name(colnames(pd))
    assay_cols <- colnames(pd)[grepl(
      paste0(
        "^(type|assay|technology|librarystrategy|librarysource)",
        "(ch[0-9]+)?$"
      ),
      normalized_sample_fields, perl = TRUE
    )]
    if (length(assay_cols)) {
      assay_metadata_text <- paste(unlist(pd[, assay_cols, drop = FALSE]), collapse = " ")
    }
    direct_assay_metadata_text <- paste(
      assay_metadata_text,
      if (platform_screened_expression) {
        platform_specific_eligibility_text
      } else {
        series_assay_metadata_text
      }
    )
    if (nrow(payload$expr) && ncol(payload$expr)) {
      integrity_validation <- validate_matrix_integrity_fact(
        integrity_fact, validated_mapping_fact
      )
      if (!isTRUE(integrity_validation$valid)) {
        stop("Technology classification requires a valid matrix integrity fact.")
      }
      if (!identical(integrity_fact$matrix, payload$expr)) {
        stop("Technology classification received a stale matrix integrity fact.")
      }
      matrix_profile <- integrity_fact$numeric_profile
    }
  }

  platform_lower <- tolower(platform_text)
  processing_lower <- tolower(processing_text)
  direct_assay_lower <- tolower(direct_assay_metadata_text)
  narrative_lower <- tolower(series_narrative_text)
  supplementary_lower <- tolower(paste(supplementary_names, collapse = " "))

  microarray_text_direct_assay <- grepl(
    "expression profiling by array|microarray|oligonucleotide array|in situ oligonucleotide",
    direct_assay_lower
  )
  rnaseq_text_direct_assay <- grepl(
    "expression profiling by high throughput sequencing|rna[- ]?seq|transcriptome sequencing",
    direct_assay_lower
  )
  microarray_direct_assay <- microarray_text_direct_assay ||
    platform_microarray_hint
  rnaseq_direct_assay <- rnaseq_text_direct_assay || platform_rnaseq_hint
  microarray_narrative_mention <- grepl(
    "expression profiling by array|microarray|oligonucleotide array|in situ oligonucleotide",
    narrative_lower
  )
  rnaseq_narrative_mention <- grepl(
    "expression profiling by high throughput sequencing|rna[- ]?seq|transcriptome sequencing",
    narrative_lower
  )
  microarray_platform <- grepl(
    "affymetrix|agilent|illumina.*(bead|array)|microarray|oligonucleotide",
    platform_lower
  )
  rnaseq_quantification_context <- grepl(
    "featurecounts|htseq|salmon|kallisto|rna[- ]?seq|transcriptome sequencing",
    processing_lower
  ) || grepl(
    "raw[_. -]*counts?|featurecounts|htseq|salmon|kallisto|(^|[^a-z])(tpm|fpkm|rpkm|cpm)([^a-z]|$)",
    supplementary_lower
  )
  matrix_count_like <- !is.null(matrix_profile) &&
    matrix_profile$integer_fraction >= 0.999 &&
    matrix_profile$negative_fraction == 0 && matrix_profile$maximum > 50
  matrix_microarray_like <- !is.null(matrix_profile) &&
    matrix_profile$q99 <= 25 && matrix_profile$maximum <= 100 &&
    matrix_profile$integer_fraction < 0.95

  microarray_narrative_used <- microarray_narrative_mention &&
    !rnaseq_direct_assay && (microarray_platform || matrix_microarray_like)
  rnaseq_narrative_used <- rnaseq_narrative_mention &&
    !microarray_direct_assay && (
      isTRUE(ncbi_counts_available) || rnaseq_quantification_context ||
      matrix_count_like
    )
  microarray_metadata <- microarray_direct_assay || microarray_narrative_used
  rnaseq_metadata <- rnaseq_direct_assay || rnaseq_narrative_used

  microarray_categories <- c(
    platform_specific_screening_hint = platform_microarray_hint,
    direct_assay_metadata = microarray_text_direct_assay,
    corroborated_series_narrative = microarray_narrative_used,
    platform_signature = microarray_platform,
    matrix_profile = matrix_microarray_like
  )
  rnaseq_categories <- c(
    ncbi_geo_uniform_counts = isTRUE(ncbi_counts_available),
    platform_specific_screening_hint = platform_rnaseq_hint,
    direct_assay_metadata = rnaseq_text_direct_assay,
    corroborated_series_narrative = rnaseq_narrative_used,
    quantification_context = rnaseq_quantification_context,
    matrix_profile = matrix_count_like
  )

  evidence <- character()
  if (isTRUE(ncbi_counts_available)) evidence <- c(evidence, "NCBI uniformly computed RNA-seq counts are available")
  if (platform_screened_expression) {
    evidence <- c(
      evidence,
      paste0(
        "Platform-specific screening selected ",
        selected_eligibility$platform_id,
        " as the unique eligible expression platform"
      ),
      paste0(
        "Mixed SuperSeries assay fields were retained as context only; ",
        "platform-specific sample evidence controlled the selected assay identity"
      )
    )
    if (!identical(platform_technology_hint, "unresolved")) {
      evidence <- c(
        evidence,
        paste0(
          "Selected platform-specific screening classified expression ",
          "technology as ", platform_technology_hint, ": ",
          selected_eligibility$technology_detail
        )
      )
    }
    if (platform_technology_conflict) evidence <- c(
      evidence,
      paste0(
        "Selected platform-specific screening retained a technology ",
        "conflict: ", selected_eligibility$technology_detail))
    if (platform_technology_unresolved &&
        !platform_technology_conflict) evidence <- c(
      evidence,
      "Selected platform-specific expression technology remained unresolved")
  }
  if (microarray_text_direct_assay) evidence <- c(evidence, "Direct GEO assay metadata explicitly identifies expression profiling by array")
  if (rnaseq_text_direct_assay) evidence <- c(evidence, "Direct GEO assay metadata explicitly identifies expression profiling by sequencing")
  if (microarray_narrative_mention) {
    evidence <- c(
      evidence,
      if (microarray_narrative_used) {
        "Series narrative mentions microarray technology and independent platform/matrix evidence corroborates it"
      } else {
        "Series narrative mentions microarray technology but was not used as authoritative assay evidence"
      }
    )
  }
  if (rnaseq_narrative_mention) {
    evidence <- c(
      evidence,
      if (rnaseq_narrative_used) {
        "Series narrative mentions RNA-seq and independent count/quantification evidence corroborates it"
      } else {
        "Series narrative mentions RNA-seq but was not used as authoritative assay evidence"
      }
    )
  }
  if (microarray_platform) evidence <- c(evidence, "Platform signature independently supports microarray technology")
  if (rnaseq_quantification_context) evidence <- c(evidence, "Processing metadata or supplementary inventory supports RNA-seq quantification")
  if (matrix_count_like) evidence <- c(evidence, "Matrix profile independently supports count-like RNA-seq data")
  if (matrix_microarray_like) evidence <- c(evidence, "Matrix profile independently supports processed microarray data")

  microarray_score <- sum(microarray_categories)
  rnaseq_score <- sum(rnaseq_categories)
  metadata_conflict <- platform_technology_conflict ||
    (microarray_direct_assay && rnaseq_direct_assay)

  if (platform_technology_unresolved || metadata_conflict) {
    technology <- "unknown"
  } else if (microarray_metadata && microarray_score > rnaseq_score) {
    technology <- "microarray"
  } else if ((rnaseq_metadata || isTRUE(ncbi_counts_available)) &&
             rnaseq_score > microarray_score) {
    technology <- "rnaseq"
  } else if (microarray_score >= 1L &&
             matrix_microarray_like && rnaseq_score == 0L) {
    technology <- "microarray"
  } else if (rnaseq_score >= 2L && microarray_score == 0L) {
    technology <- "rnaseq"
  } else {
    technology <- "unknown"
  }

  chosen_categories <- if (technology == "microarray") microarray_categories else rnaseq_categories
  chosen_metadata <- if (technology == "microarray") microarray_metadata else
    (rnaseq_metadata || isTRUE(ncbi_counts_available))
  platform_hint_used <- (technology == "microarray" &&
    platform_microarray_hint) || (technology == "rnaseq" &&
    platform_rnaseq_hint)
  confidence <- if (technology == "unknown") {
    "low"
  } else if (platform_hint_used && chosen_metadata) {
    "high"
  } else if (chosen_metadata && sum(chosen_categories) >= 2L) {
    "high"
  } else if (chosen_metadata || sum(chosen_categories) >= 2L) {
    "medium"
  } else if (technology == "microarray" && matrix_microarray_like && rnaseq_score == 0L) {
    "medium"
  } else {
    "low"
  }

  unsupported_pattern <- paste0(
    "chip[- ]?seq|atac[- ]?seq|methylation profiling|genome binding|",
    "chromatin accessibility|small rna profiling"
  )
  unsupported_direct_assay <- grepl(
    unsupported_pattern, paste(direct_assay_lower, platform_lower)
  )
  unsupported_narrative_mention <- grepl(
    unsupported_pattern, narrative_lower
  )
  unsupported_assay_detected <- unsupported_direct_assay ||
    (!microarray_metadata && !rnaseq_metadata &&
       unsupported_narrative_mention)
  expression_assay_confirmed <- (microarray_metadata || rnaseq_metadata ||
    isTRUE(ncbi_counts_available)) && !unsupported_direct_assay

  list(
    technology = technology,
    confidence = confidence,
    expression_assay_confirmed = expression_assay_confirmed,
    unsupported_assay_detected = unsupported_assay_detected,
    microarray_score = microarray_score,
    rnaseq_score = rnaseq_score,
    direct_assay_metadata_conflict = metadata_conflict,
    platform_technology_hint = platform_technology_hint,
    platform_technology_conflict = platform_technology_conflict,
    microarray_direct_assay = microarray_direct_assay,
    rnaseq_direct_assay = rnaseq_direct_assay,
    microarray_narrative_mention = microarray_narrative_mention,
    rnaseq_narrative_mention = rnaseq_narrative_mention,
    microarray_narrative_used = microarray_narrative_used,
    rnaseq_narrative_used = rnaseq_narrative_used,
    unsupported_direct_assay = unsupported_direct_assay,
    unsupported_narrative_mention = unsupported_narrative_mention,
    microarray_categories = paste(names(microarray_categories)[microarray_categories], collapse = " | "),
    rnaseq_categories = paste(names(rnaseq_categories)[rnaseq_categories], collapse = " | "),
    evidence = unique(evidence),
    platform_text = platform_text,
    processing_text = processing_text,
    processing_entries = processing_entries,
    assay_metadata_text = assay_metadata_text,
    series_assay_metadata_text = series_assay_metadata_text,
    direct_assay_metadata_text = direct_assay_metadata_text,
    series_narrative_text = series_narrative_text,
    object_metadata_text = object_metadata_text,
    ncbi_counts_available = isTRUE(ncbi_counts_available)
  )
}

should_probe_ncbi_rnaseq_links <- function(
    preliminary_classification, valid_series_matrix_count) {
  if (!is.list(preliminary_classification) ||
      length(valid_series_matrix_count) != 1L ||
      is.na(valid_series_matrix_count)) {
    return(TRUE)
  }
  clear_microarray <- valid_series_matrix_count == 1L &&
    identical(preliminary_classification$technology, "microarray") &&
    identical(preliminary_classification$confidence, "high") &&
    identical(preliminary_classification$rnaseq_score, 0L) &&
    !isTRUE(preliminary_classification$unsupported_assay_detected)
  !clear_microarray
}

log2_metadata_pattern <- paste0(
  "(^|[^a-z0-9])log[[:space:]_-]*(base[[:space:]_-]*)?2([^a-z0-9]|$)|",
  "(^|[^a-z0-9])base[[:space:]_-]*2[[:space:]_-]*(log|logarithm)",
  "([^a-z0-9]|$)|",
  "(^|[^a-z0-9])logarithm[[:space:]_-]*(to[[:space:]_-]*)?",
  "base[[:space:]_-]*2([^a-z0-9]|$)"
)

extract_complete_log2_description_consensus <- function(metadata) {
  empty <- data.frame(
    field = character(),
    text = character(),
    n_samples = integer(),
    evidence = character(),
    stringsAsFactors = FALSE
  )
  if (is.null(metadata) || !is.data.frame(metadata) ||
      !nrow(metadata) || !ncol(metadata)) {
    return(empty)
  }

  normalized_fields <- normalize_name(colnames(metadata))
  description_fields <- colnames(metadata)[grepl(
    "^description[0-9]*$", normalized_fields, perl = TRUE
  )]
  if (!length(description_fields)) return(empty)

  consensus <- lapply(description_fields, function(field) {
    values <- safe_character(metadata[[field]])
    if (length(values) != nrow(metadata) || anyNA(values)) return(NULL)
    values <- gsub("[\t\r\n]+", " ", values)
    values <- trimws(gsub("[[:space:]]+", " ", values))
    normalized_values <- tolower(values)
    if (length(unique(normalized_values)) != 1L ||
        !grepl(log2_metadata_pattern, normalized_values[[1L]])) {
      return(NULL)
    }
    representative <- values[[1L]]
    data.frame(
      field = field,
      text = representative,
      n_samples = nrow(metadata),
      evidence = paste0(
        "Complete sample-description log2 consensus across ",
        nrow(metadata), "/", nrow(metadata), " mapped samples (field: ",
        field, "): ", representative
      ),
      stringsAsFactors = FALSE
    )
  })
  consensus <- Filter(Negate(is.null), consensus)
  if (!length(consensus)) return(empty)
  do.call(rbind, consensus)
}

quantile_normalization_pattern <- paste0(
  "(^|[^a-z0-9])quantile[[:space:]_.-]*normali[sz]",
  "(ation|ed|e|ing)?([^a-z0-9]|$)"
)

normalize_gsm_value_description <- function(x) {
  x <- safe_character(x)
  x <- tolower(x)
  x <- gsub("[\t\r\n]+", " ", x)
  trimws(gsub("[[:space:]]+", " ", x))
}

summarize_gsm_value_description_audit <- function(audit) {
  expected <- nrow(audit)
  if (!expected) {
    return(list(
      status = "no_mapped_samples",
      complete_consensus = FALSE,
      consensus = NA_character_,
      n_expected = 0L,
      n_confirmed = 0L
    ))
  }

  retrieval_complete <- audit$retrieval_status == "success"
  definition_complete <- audit$value_definition_status == "complete"
  description_complete <- !is.na(audit$normalized_value_description) &
    nzchar(audit$normalized_value_description)
  confirmed <- retrieval_complete & definition_complete & description_complete
  n_confirmed <- sum(confirmed)

  if (!all(retrieval_complete)) {
    status <- "incomplete_retrieval"
  } else if (!all(definition_complete & description_complete)) {
    status <- "invalid_value_definition"
  } else if (length(unique(audit$normalized_value_description)) != 1L) {
    status <- "inconsistent_descriptions"
  } else {
    status <- "complete_consensus"
  }

  complete_consensus <- identical(status, "complete_consensus")
  list(
    status = status,
    complete_consensus = complete_consensus,
    consensus = if (complete_consensus) audit$value_description[1] else NA_character_,
    n_expected = expected,
    n_confirmed = n_confirmed
  )
}

extract_gsm_value_description <- function(gsm_object) {
  columns_accessor <- get(
    "Columns", envir = asNamespace("GEOquery"), inherits = FALSE
  )
  columns_df <- as.data.frame(
    columns_accessor(gsm_object), stringsAsFactors = FALSE, check.names = FALSE
  )
  if (!nrow(columns_df)) {
    return(list(count = 0L, description = NA_character_))
  }

  column_name_col <- find_column(
    columns_df, c("Column", "column", "column_name", "name", "field")
  )
  description_col <- find_column(
    columns_df,
    c("Description", "description", "labelDescription", "column_description")
  )
  column_names <- if (!is.na(column_name_col)) {
    safe_character(columns_df[[column_name_col]])
  } else {
    candidate_rownames <- safe_character(rownames(columns_df))
    if (length(candidate_rownames) == nrow(columns_df) &&
        !identical(candidate_rownames, as.character(seq_len(nrow(columns_df))))) {
      candidate_rownames
    } else {
      rep(NA_character_, nrow(columns_df))
    }
  }
  value_rows <- which(toupper(column_names) == "VALUE")
  description <- if (length(value_rows) == 1L && !is.na(description_col)) {
    safe_character(columns_df[[description_col]][value_rows])
  } else {
    NA_character_
  }
  list(count = length(value_rows), description = description)
}

retrieve_gsm_value_descriptions <- function(
    mapping, destination,
    retrieve_gsm_fn = function(gsm_id, destination) {
      gsm_url <- geo_gsm_soft_url(gsm_id)
      gsm_path <- download_network_file(
        gsm_url, file.path(destination, paste0(gsm_id, ".soft")),
        resource_role = "gsm_metadata", logger_fn = network_log
      )
      GEOquery::getGEO(
        filename = gsm_path, GSEMatrix = FALSE, getGPL = FALSE,
        destdir = destination
      )
    }) {
  required <- c("expression_column", "geo_accession")
  if (!all(required %in% colnames(mapping))) {
    stop("GSM VALUE-description fallback requires expression/GSM mapping columns.")
  }
  dir.create(destination, recursive = TRUE, showWarnings = FALSE)
  if (!dir.exists(destination)) {
    stop("Could not create the GSM VALUE-description source directory.")
  }

  audit <- data.frame(
    expression_column = safe_character(mapping$expression_column),
    geo_accession = toupper(safe_character(mapping$geo_accession)),
    retrieval_status = "not_attempted",
    object_class = NA_character_,
    value_column_count = NA_integer_,
    value_definition_status = "not_evaluated",
    value_description = NA_character_,
    normalized_value_description = NA_character_,
    error_message = NA_character_,
    stringsAsFactors = FALSE
  )

  if (!gsm_header_geoquery_api_available) {
    audit$retrieval_status <- "api_unavailable"
    audit$error_message <- "GEOquery Columns accessor is unavailable"
    return(list(audit = audit, summary = summarize_gsm_value_description_audit(audit)))
  }
  if (!is.function(retrieve_gsm_fn)) {
    stop("GSM metadata retriever must be a function.")
  }

  # Expose the final observed count even when the operation is interrupted; the
  # counter is advanced only for iterations that completed.
  completed_count <- 0L
  on.exit({
    log_progress(
      "Processed GSM metadata files: ", completed_count, "/", nrow(audit)
    )
  }, add = TRUE)
  for (i in seq_len(nrow(audit))) {
    completed_count <- i - 1L
    gsm_id <- audit$geo_accession[i]
    if (is.na(gsm_id) || !stage1_parse_canonical_gsm(gsm_id)$valid) {
      audit$retrieval_status[i] <- "invalid_accession"
      audit$error_message[i] <- "Mapped sample lacks a valid GSM accession"
      next
    }

    log_progress(
      "Processing GSM metadata file ", i, "/", nrow(audit), ": ", gsm_id
    )
    log_message(
      "INFO", "Inspecting GSM VALUE definition ", i, "/", nrow(audit),
      ": ", gsm_id
    )
    gsm_object <- capture_acquisition_result(
      function() retrieve_gsm_fn(gsm_id, destination)
    )
    if (inherits(gsm_object, "error")) {
      if (inherits(gsm_object, "sop_geo_external_access_failure")) {
        stop(gsm_object)
      }
      audit$retrieval_status[i] <- "retrieval_failed"
      audit$error_message[i] <- gsub(
        "[\t\r\n]+", " ", conditionMessage(gsm_object)
      )
      next
    }
    if (is.list(gsm_object) && length(gsm_object) == 1L &&
        methods::is(gsm_object[[1]], "GSM")) {
      gsm_object <- gsm_object[[1]]
    }
    audit$object_class[i] <- paste(class(gsm_object), collapse = "/")
    if (!methods::is(gsm_object, "GSM")) {
      audit$retrieval_status[i] <- "unexpected_object"
      audit$error_message[i] <- "getGEO did not return a GSM object"
      next
    }

    value_definition <- capture_acquisition_result(
      function() extract_gsm_value_description(gsm_object)
    )
    if (inherits(value_definition, "error")) {
      audit$retrieval_status[i] <- "parse_failed"
      audit$error_message[i] <- gsub(
        "[\t\r\n]+", " ", conditionMessage(value_definition)
      )
      next
    }

    audit$retrieval_status[i] <- "success"
    audit$value_column_count[i] <- value_definition$count
    audit$value_description[i] <- value_definition$description
    audit$normalized_value_description[i] <-
      normalize_gsm_value_description(value_definition$description)
    audit$value_definition_status[i] <- if (value_definition$count == 0L) {
      "VALUE_missing"
    } else if (value_definition$count > 1L) {
      "multiple_VALUE_definitions"
    } else if (is.na(value_definition$description) ||
               !nzchar(value_definition$description)) {
      "description_missing"
    } else {
      "complete"
    }
  }
  completed_count <- nrow(audit)

  list(audit = audit, summary = summarize_gsm_value_description_audit(audit))
}

# ============================================================================
# SECTION 5. GEO DATA DISCOVERY AND TECHNOLOGY CLASSIFICATION
# ============================================================================
#
# PURPOSE
#   Begin study-specific investigation with the Series Matrix. Clear microarray
#   studies stop discovery there. Other studies read one Series SOFT header for
#   sample membership and supplementary files, then inspect the preferred NCBI
#   RNA-seq link route only when the technology evidence still requires it.
#
# DISCOVERY IS NOT SOURCE SELECTION
#   Finding a Series Matrix, supplementary file or advisory does not mean it
#   has been selected. Final source routing occurs in Section 7 after route-
#   specific validation.
#
# KEY RULES
#   - GPL annotation is requested with the Series Matrix. If that request fails,
#     the fallback is explicit and annotation limitations remain visible.
#   - Multiple Series Matrix objects are not silently merged. A single object
#     may be chosen only when the choice is unambiguous under approved rules.
#   - GEOquery's RNA-seq availability result is advisory. The standardized
#     route exists only when direct page inspection finds one genuine count URL
#     and one annotation URL.
#   - Structured assay evidence is separated from narrative mentions before
#     technology is assigned.
#
# OUTPUTS
#   This section records the Series Matrix inventory, the single-source Series
#   SOFT supplementary inventory when requested, GPL mode, applicable RNA-seq
#   advisory/link evidence, and technology/confidence evidence.
#
# SAFE STOP
#   Processing stops when the assay is unsupported, direct technology evidence
#   conflicts, technology confidence is inadequate, multiple platforms are
#   unresolved or RNA-seq requires an unavailable API. No expression source is
#   finalized in this section.
# ----------------------------------------------------------------------------
log_stage("Discovering and validating expression sources...")
log_message("INFO", "Downloading GEO Series Matrix metadata/expression objects...")
gse_result <- capture_acquisition_result(
  function() get_geo_series_objects(gse_id, dirs$source)
)
gse_list <- if (inherits(gse_result, "error")) {
  if (inherits(gse_result, "sop_geo_external_access_failure")) {
    stop(gse_result)
  }
  log_message("ERROR", "getGEO failed: ", conditionMessage(gse_result))
  NULL
} else {
  gse_result
}
if (is.null(gse_list)) gse_list <- list()
geo_gpl_annotation_mode <- attr(gse_list, "sop_gpl_annotation_mode") %||%
  "SeriesMatrix_unavailable"
log_message("INFO", "GEO GPL annotation mode: ", geo_gpl_annotation_mode)

valid_geo_object_indices <- which(vapply(
  gse_list, is_geo_expression_object, logical(1)
))
preliminary_geo_object <- if (length(valid_geo_object_indices) == 1L) {
  gse_list[[valid_geo_object_indices[[1L]]]]
} else {
  NULL
}
initial_integrity_bundle <- tryCatch(
  derive_geo_object_integrity_bundle(preliminary_geo_object),
  error = function(e) NULL
)
initial_study_class <- tryCatch(
  classify_study(
    preliminary_geo_object,
    supplementary_names = character(),
    ncbi_counts_available = FALSE,
    integrity_fact = initial_integrity_bundle$integrity_fact,
    validated_mapping_fact = initial_integrity_bundle$mapping_fact
  ),
  error = function(e) NULL
)
skip_rnaseq_discovery <- !should_probe_ncbi_rnaseq_links(
  initial_study_class,
  length(valid_geo_object_indices)
)

empty_series_soft_header_result <- function(status, error_detail = NULL) {
  list(
    accession = gse_id,
    membership = validate_series_soft_membership_header(
      character(), character(), gse_id
    ),
    inventory = empty_supplementary_inventory(),
    audit = data.frame(
      position = integer(), raw_value = character(),
      url = character(), file_name = character(),
      validation_status = character(), reason = character(),
      stringsAsFactors = FALSE
    ),
    inventory_status = status,
    candidate_count = 0L,
    error_detail = error_detail
  )
}

series_soft <- list(
  path = NA_character_,
  header = empty_series_soft_header_result(
    "not_requested_confirmed_microarray"
  )
)
if (isTRUE(skip_rnaseq_discovery)) {
  log_message(
    "INFO",
    "Skipping full-Series SOFT and RNA-seq service discovery because one ",
    "Series Matrix provides high-confidence microarray evidence with no ",
    "RNA-seq evidence."
  )
} else {
  log_message("INFO", "Retrieving full-Series SOFT header evidence...")
  soft_file <- capture_acquisition_result(
    function() download_network_file(
      geo_full_series_soft_url(gse_id),
      file.path(dirs$source, paste0(gse_id, ".soft.gz")),
      resource_role = "series_soft", logger_fn = network_log
    )
  )
  if (inherits(soft_file, "error")) {
    error_text <- gsub("[\t\r\n]+", " ", conditionMessage(soft_file))
    series_soft$header <- empty_series_soft_header_result(
      if (inherits(
        soft_file,
        c("sop_geo_external_access_failure", "sop_geo_resource_absent")
      )) "access_failed" else "parse_failed",
      error_text
    )
    log_message(
      "WARNING", "Could not retrieve full-Series SOFT evidence: ", error_text
    )
  } else {
    series_soft$path <- as.character(soft_file)[1L]
    if (is.na(series_soft$path) || !nzchar(series_soft$path) ||
        !file.exists(series_soft$path)) {
      error_text <-
        "Series SOFT acquisition did not return an existing local file."
      series_soft$path <- NA_character_
      series_soft$header <- empty_series_soft_header_result(
        "parse_failed", error_text
      )
      log_message("WARNING", error_text)
    } else {
      parsed_header <- capture_acquisition_result(
        function() read_series_soft_header(series_soft$path, gse_id)
      )
      if (inherits(parsed_header, "error")) {
        error_text <- gsub(
          "[\t\r\n]+", " ", conditionMessage(parsed_header)
        )
        series_soft$header <- empty_series_soft_header_result(
          "parse_failed", error_text
        )
        log_message(
          "WARNING", "Could not parse Series SOFT header evidence: ",
          error_text
        )
      } else {
        series_soft$header <- parsed_header
      }
    }
  }
}
supp_inventory <- series_soft$header$inventory
supp_names <- if (nrow(supp_inventory)) {
  supp_inventory$file_name
} else {
  character()
}
write_supplementary_inventory_report <- function(
    selected_candidate = NA_character_) {
  write_tsv(
    build_series_soft_inventory_report(
      series_soft$header,
      selected_candidate = selected_candidate
    ),
    evidence_paths$supplementary_inventory
  )
}
write_supplementary_inventory_report()
log_message(
  "INFO", "Series SOFT supplementary inventory status=",
  series_soft$header$inventory_status,
  "; candidates=", series_soft$header$candidate_count
)

preliminary_study_class <- if (isTRUE(skip_rnaseq_discovery)) {
  initial_study_class
} else {
  tryCatch(
    classify_study(
      preliminary_geo_object,
      supp_names,
      ncbi_counts_available = FALSE,
      integrity_fact = initial_integrity_bundle$integrity_fact,
      validated_mapping_fact = initial_integrity_bundle$mapping_fact
    ),
    error = function(e) NULL
  )
}
skip_ncbi_link_probe <- isTRUE(skip_rnaseq_discovery) ||
  !should_probe_ncbi_rnaseq_links(
    preliminary_study_class,
    length(valid_geo_object_indices)
  )
if (!isTRUE(skip_rnaseq_discovery) && isTRUE(skip_ncbi_link_probe)) {
  log_message(
    "INFO",
    "Skipping the RNA-seq download-page probe after Series SOFT because the ",
    "study now has high-confidence microarray evidence with no RNA-seq evidence."
  )
}

ncbi_probe <- list(
  links = character(),
  validation = NULL,
  advisory = NA,
  advisory_error = NA_character_,
  error = NA_character_,
  external_failure = FALSE,
  resource_absent = FALSE,
  available = FALSE,
  status = NA_character_,
  raw_count_url_count = 0L,
  annotation_url_count = 0L
)
if (rnaseq_geoquery_api_available && !isTRUE(skip_ncbi_link_probe)) {
  link_result <- capture_acquisition_result(
    function() retry_network_request(
      resource_role = "ncbi_link_inventory",
      url = ncbi_geo_download_page_url(gse_id),
      operation_fn = function(attempt) {
        get_gse_download_page_urls_once(gse_id)
      },
      logger_fn = network_log
    )
  )
  if (inherits(link_result, "error")) {
    error_text <- conditionMessage(link_result)
    ncbi_probe$resource_absent <- inherits(
      link_result, "sop_geo_resource_absent"
    )
    ncbi_probe$external_failure <- inherits(
      link_result, "sop_geo_external_access_failure"
    )
    ncbi_probe$advisory_error <- error_text
    if (!isTRUE(ncbi_probe$resource_absent)) {
      ncbi_probe$error <- error_text
    }
  } else {
    ncbi_probe$links <- safe_character(unlist(link_result, use.names = FALSE))
  }
}
if (rnaseq_advisory_geoquery_api_available &&
    !isTRUE(skip_ncbi_link_probe) && is.na(ncbi_probe$error)) {
  raw_link_getter <- get(
    "getRNAQuantRawCountsURL", envir = asNamespace("GEOquery"),
    inherits = FALSE
  )
  advisory_links <- ncbi_probe$links
  class(advisory_links) <- c("geoDownloadLinks", class(advisory_links))
  ncbi_probe$advisory <- length(raw_link_getter(advisory_links)) > 0L
}
ncbi_probe$validation <- audit_ncbi_rnaseq_links(ncbi_probe$links)
ncbi_probe$available <- isTRUE(ncbi_probe$validation$available)
ncbi_probe$raw_count_url_count <- length(
  ncbi_probe$validation$raw_count_urls
)
ncbi_probe$annotation_url_count <- length(
  ncbi_probe$validation$annotation_urls
)
ncbi_probe$status <- if (isTRUE(skip_ncbi_link_probe)) {
  "not_probed_confirmed_microarray"
} else if (isTRUE(ncbi_probe$resource_absent)) {
  "not_available_resource_absent"
} else if (!rnaseq_geoquery_api_available) {
  "not_probed_api_unavailable"
} else if (!is.na(ncbi_probe$error)) {
  if (isTRUE(ncbi_probe$external_failure)) {
    "EXTERNAL_ACCESS_FAILURE"
  } else {
    "link_inventory_failed"
  }
} else if (isTRUE(ncbi_probe$advisory) &&
           ncbi_probe$validation$status %in% c(
             "not_available_no_links", "not_available_no_genuine_links"
           )) {
  "geoquery_false_positive_rejected"
} else {
  ncbi_probe$validation$status
}

ncbi_link_audit_path <- file.path(
  dirs$reports, paste0(gse_id, "_NCBI_RNAseq_link_audit.tsv")
)
write_tsv(ncbi_probe$validation$audit, ncbi_link_audit_path)

# Persist run-specific environment/API/advisory evidence before a raw-count
# header probe can cause an RNA-seq safe stop. These are the canonical
# package/API files for both successful and failed runs.
rnaseq_advisory_report <- data.frame(
  field = c(
    "gse_id", "geoquery_rnaseq_quantification_advisory",
    "geoquery_rnaseq_advisory_error", "ncbi_link_probe_status",
    "ncbi_link_probe_error", "raw_count_url_count", "annotation_url_count"
  ),
  value = c(
    gse_id, as.character(ncbi_probe$advisory),
    if (is.na(ncbi_probe$advisory_error)) "None" else
      ncbi_probe$advisory_error,
    ncbi_probe$status,
    if (is.na(ncbi_probe$error)) "None" else ncbi_probe$error,
    as.character(ncbi_probe$raw_count_url_count),
    as.character(ncbi_probe$annotation_url_count)
  ),
  stringsAsFactors = FALSE
)
write_tsv(package_versions, evidence_paths$package_versions)
write_tsv(geoquery_api_report, evidence_paths$geoquery_api_capabilities)
write_tsv(rnaseq_advisory_report, evidence_paths$rnaseq_advisory)

if (ncbi_probe$available) {
  log_message(
    "INFO",
    "Validated one genuine NCBI RNA-seq raw-count URL and one annotation URL."
  )
} else if (!is.na(ncbi_probe$error)) {
  log_message(
    "WARNING", "Could not inspect NCBI RNA-seq download links: ",
    ncbi_probe$error
  )
  log_message(
    "WARNING",
    "The link-inventory error will be evaluated after technology classification; ",
    "a confirmed microarray study does not require the RNA-seq service."
  )
} else if (!rnaseq_geoquery_api_available) {
  log_message(
    "INFO",
    "NCBI RNA-seq links were not inspected because the installed GEOquery build ",
    "lacks the required RNA-seq APIs."
  )
} else if (identical(ncbi_probe$status, "geoquery_false_positive_rejected")) {
  log_message(
    "WARNING",
    "GEOquery reported RNA-seq quantifications, but no unique genuine NCBI ",
    "type=rnaseq_counts raw-count/annotation pair was present. The advisory ",
    "result was rejected; author supplementary files remain eligible for validation."
  )
} else {
  log_message(
    "INFO", "Validated NCBI RNA-seq count pair is unavailable (",
    ncbi_probe$status, ")."
  )
}

# Select one Series Matrix object only when scientifically unambiguous.
choose_geo_object <- function(gse_objects, standardized_counts_available = FALSE,
                              authoritative_metadata_platforms = character()) {
  if (!length(gse_objects)) return(NULL)
  valid <- which(vapply(gse_objects, is_geo_expression_object, logical(1)))
  if (!length(valid)) return(NULL)
  screening <- lapply(valid, function(index) {
    tryCatch(
      classify_geo_object_assay_eligibility(gse_objects[[index]]),
      error = function(e) {
        platform_id <-
          geo_platform_id(gse_objects[[index]]) %||% "unknown_GPL"
        detail <- paste0(
          "Platform-specific eligibility could not be evaluated: ",
          conditionMessage(e)
        )
        assessment <- derive_candidate_local_assessment(
          candidate_identity = platform_id,
          context_identity = "PR-01:platform-assay", route = "PR-01",
          parsed_candidate = NULL, mapping_fact = NULL,
          integrity_fact = NULL, scale_fact = NULL,
          scale_evidence_bundle = NULL,
          route_evidence = list(
            mode = "platform_assay", platform_id = platform_id,
            sample_count = NA_integer_, feature_count = NA_integer_,
            source_identity = list(platform_id = platform_id),
            precondition_detail = detail,
            expression_evidence = character(),
            unsupported_evidence = character(), microarray_evidence = "",
            rnaseq_evidence = "", technology_conflict = FALSE,
            technology_detail =
              "Platform-specific expression technology remained unresolved.",
            complete_rna = FALSE, complete_expression = FALSE,
            expression_conflict = FALSE, complete_genomic = FALSE,
            complete_unsupported = FALSE, unsupported_conflict = FALSE,
            qualified_microarray = FALSE, qualified_rnaseq = FALSE
          )
        )
        projection <- assessment$scientific_evidence$legacy_projection
        attr(projection, "candidate_assessment") <- assessment
        projection
      }
    )
  })
  candidate_ids <- vapply(screening, `[[`, character(1), "platform_id")
  if (anyNA(candidate_ids) || any(!nzchar(candidate_ids)) ||
      anyDuplicated(candidate_ids)) {
    stop("Series Matrix candidate identities are missing or not unique.")
  }
  member_ids <- paste0("PR-01:series-matrix:", candidate_ids)
  member_assessments <- stats::setNames(lapply(screening, function(result) {
    attr(result, "candidate_assessment", exact = TRUE)
  }), member_ids)
  platform_records <- data.frame(
    member_identity = member_ids,
    platform_id = vapply(screening, `[[`, character(1), "platform_id"),
    status = vapply(screening, `[[`, character(1), "status"),
    stringsAsFactors = FALSE
  )
  aggregate_evidence <- list(
    mode = "platform_candidate_set",
    platform_records = platform_records,
    authoritative_metadata_platforms = authoritative_metadata_platforms
  )
  aggregate_consistency_fact <- derive_aggregate_consistency_fact(
    "PR-01:platform-candidate-set", "candidate_set", "PR-01",
    member_assessments, aggregate_evidence
  )
  aggregate_validation <- validate_aggregate_consistency_fact(
    aggregate_consistency_fact, "PR-01:platform-candidate-set",
    "candidate_set", "PR-01", member_assessments, aggregate_evidence
  )
  if (!isTRUE(aggregate_validation$valid)) {
    stop("Series Matrix platform set received an invalid aggregate fact.")
  }
  canonical_member_ids <-
    aggregate_consistency_fact$member_assessment_identities
  canonical_indices <- match(canonical_member_ids, member_ids)
  owner_a_binding_ids <- paste0("A::", canonical_member_ids)
  owner_a_contexts <- stats::setNames(lapply(seq_along(canonical_member_ids), function(i) {
    candidate_index <- canonical_indices[[i]]
    bind_owner_a_resolution_context(
      owner_a_binding_ids[[i]], member_assessments[[canonical_member_ids[[i]]]],
      parsed_candidate = NULL, mapping_fact = NULL, integrity_fact = NULL,
      scale_fact = NULL, scale_evidence_bundle = NULL,
      route_evidence = list(
        mode = "platform_assay",
        candidate_identity = candidate_ids[[candidate_index]]
      )
    )
  }), owner_a_binding_ids)
  member_bindings <- stats::setNames(owner_a_binding_ids, canonical_member_ids)
  owner_b_binding_id <- "B::PR-01:platform-candidate-set"
  owner_b_contexts <- list()
  owner_b_contexts[[owner_b_binding_id]] <- bind_owner_b_resolution_context(
    owner_b_binding_id, aggregate_consistency_fact, member_bindings,
    aggregate_evidence
  )
  source_identity_records <- data.frame(
    selection_scope_id = rep(
      aggregate_consistency_fact$scope_identity, length(member_ids)
    ),
    unit_ordinal = rep(1L, length(member_ids)),
    unit_id = rep(NA_character_, length(member_ids)),
    member_identity = member_ids,
    candidate_identity = candidate_ids,
    source_url = rep(NA_character_, length(member_ids)),
    archive_member_path = rep(NA_character_, length(member_ids)),
    source_sha256 = rep(NA_character_, length(member_ids)),
    inventory_provenance = rep(
      "geoquery_series_matrix_object", length(member_ids)
    ),
    stringsAsFactors = FALSE
  )
  pr01_observation_outcome <- if (
    identical(aggregate_consistency_fact$outcome, "accepted")
  ) {
    "accepted"
  } else if (identical(aggregate_consistency_fact$outcome, "unresolved")) {
    "ambiguous"
  } else {
    "blocked"
  }
  route_observations <- rbind(
    new_route_observation(
      "PR01_SERIES_MATRIX_CANDIDATE_SET", "PR-01", "VALIDATION",
      pr01_observation_outcome, aggregate_consistency_fact$outcome,
      paste(aggregate_consistency_fact$reasons, collapse = " | ")
    ),
    new_route_observation(
      "PR02_STANDARDIZED_COUNT_AVAILABILITY", "PR-02", "PROBE",
      if (isTRUE(standardized_counts_available)) "available" else "unavailable",
      if (isTRUE(standardized_counts_available)) {
        "unique_pair_available"
      } else {
        "not_available"
      },
      "Validated NCBI standardized-count availability observation."
    )
  )
  evaluation_history <- empty_route_evaluation_history()
  directive <- derive_route_source_evaluation_directive(
    "PR-01:series-matrix-selection", "microarray", "INITIAL",
    owner_a_contexts, owner_b_contexts, route_observations,
    source_identity_records, evaluation_history,
    route_source_ordering_context()
  )
  directive_validation <- validate_route_source_evaluation_directive(
    directive, "PR-01:series-matrix-selection", "microarray", "INITIAL",
    owner_a_contexts, owner_b_contexts, route_observations,
    source_identity_records, evaluation_history,
    route_source_ordering_context()
  )
  if (!isTRUE(directive_validation$valid)) {
    stop("Series Matrix Owner C directive is invalid.")
  }
  if (length(valid) > 1L) {
    for (result in screening) {
      log_message(
        "INFO",
        "Series Matrix platform screening: platform=", result$platform_id,
        "; eligibility=", result$status,
        "; technology_hint=", result$technology_hint,
        "; samples=", result$sample_count,
        "; features=", result$feature_count,
        "; detail=", result$detail
      )
    }
  }
  if (identical(directive$action, "EVALUATE_PR02")) {
    log_message(
      "INFO",
      "Multiple Series Matrix platform objects were detected, but they will not be selected ",
      "because the unified NCBI RNA-seq count matrix has higher source priority."
    )
    return(NULL)
  }
  if (!identical(directive$action, "FINALIZE")) {
    stop("Series Matrix Owner C directive did not authorize finalization.")
  }
  evaluation_history <- append_route_evaluation_history(
    evaluation_history, directive
  )
  execute_route_source_evaluation_directive(directive, list())
  resolution_fact <- derive_route_source_resolution_fact(
    "PR-01:series-matrix-selection", "microarray", "INITIAL",
    owner_a_contexts, owner_b_contexts, route_observations,
    source_identity_records, evaluation_history,
    route_source_ordering_context()
  )
  resolution_validation <- validate_route_source_resolution_fact(
    resolution_fact, "PR-01:series-matrix-selection", "microarray", "INITIAL",
    owner_a_contexts, owner_b_contexts, route_observations,
    source_identity_records, evaluation_history,
    route_source_ordering_context()
  )
  if (!isTRUE(resolution_validation$valid)) {
    stop("Series Matrix Owner C fact is invalid.")
  }
  if (length(valid) > 1L) {
    if (nrow(resolution_fact$selected_sources) == 1L) {
      member <- resolution_fact$selected_sources$member_identity[[1L]]
      aggregate_index <- which(member_ids == member)
      if (length(aggregate_index) != 1L) {
        stop("Owner C selected identity does not map to exactly one Series Matrix object.")
      }
      chosen_object <- gse_objects[[valid[aggregate_index]]]
      attr(chosen_object, "sop_geo_object_screening") <- screening
      attr(chosen_object, "sop_geo_object_owner_b_fact") <-
        aggregate_consistency_fact
      attr(chosen_object, "sop_geo_object_owner_c_fact") <- resolution_fact
      basis <- aggregate_consistency_fact$scientific_evidence$admissibility_basis
      if (identical(basis, "eligible_expression")) {
        attr(chosen_object, "sop_geo_object_eligibility") <-
          screening[[aggregate_index]]
        log_message(
          "INFO",
          "Selected unique eligible expression platform ",
          screening[[aggregate_index]]$platform_id,
          "; explicitly unsupported non-expression platforms were not ",
          "treated as expression sources."
        )
      } else {
        attr(chosen_object, "sop_geo_object_metadata_only") <- TRUE
        log_message(
          "INFO", "Selected platform ",
          screening[[aggregate_index]]$platform_id,
          " only as Series Matrix supporting metadata because the authoritative ",
          "Series SOFT assay roster assigns every in-scope expression GSM to it; ",
          "its expression payload remains ineligible for RNA-seq routing."
        )
      }
      return(chosen_object)
    }
    status_text <- vapply(screening, function(result) {
      paste0(result$platform_id, "=", result$status)
    }, character(1))
    ambiguity_message <- paste0(
      "Multiple GEO platform matrices remained unresolved after ",
      "platform-specific assay screening: ",
      paste(status_text, collapse = ", "),
      ". The pipeline will not select by object order, sample count, feature ",
      "count or platform identifier, and will not merge incompatible matrices."
    )
    if (identical(
      aggregate_consistency_fact$outcome,
      "explicitly_unsupported_nonexpression"
    )) {
      stop(ambiguity_message)
    }
    stop(new_scientific_review_condition(ambiguity_message))
  }
  if (nrow(resolution_fact$selected_sources) != 1L) {
    stop("Owner C did not select the single valid Series Matrix identity.")
  }
  selected_member <- resolution_fact$selected_sources$member_identity[[1L]]
  selected_index <- which(member_ids == selected_member)
  if (length(selected_index) != 1L) {
    stop("Owner C selected identity does not map to exactly one Series Matrix object.")
  }
  chosen_object <- gse_objects[[valid[selected_index]]]
  attr(chosen_object, "sop_geo_object_screening") <- screening
  attr(chosen_object, "sop_geo_object_owner_b_fact") <-
    aggregate_consistency_fact
  attr(chosen_object, "sop_geo_object_owner_c_fact") <- resolution_fact
  chosen_object
}

stage1_preclassified_metadata_platforms <- character()
stage1_preclassified_roster <- NULL
stage1_preclassification_error <- NULL
if (!is.null(series_soft$header$membership) &&
    is.list(series_soft$header$membership) &&
    isTRUE(series_soft$header$membership$valid)) {
  stage1_preclassification <- tryCatch(
    {
      preflight_full_gsm <- extract_expected_gsm_set(
        series_soft$header$membership
      )
      preflight_metadata <- read_series_soft_sample_metadata(
        series_soft$path, preflight_full_gsm
      )
      list(
        roster = classify_series_soft_sample_assay_roster(
          preflight_metadata$metadata, preflight_full_gsm
        ),
        error = NULL
      )
    },
    error = function(e) list(roster = NULL, error = conditionMessage(e))
  )
  stage1_preclassified_roster <- stage1_preclassification$roster
  stage1_preclassification_error <- stage1_preclassification$error
}
if (!is.null(stage1_preclassification_error)) {
  log_message(
    "WARN", "Authoritative roster preclassification was unavailable: ",
    stage1_preclassification_error
  )
}
if (is.list(stage1_preclassified_roster) &&
    isTRUE(stage1_preclassified_roster$valid)) {
  stage1_preclassified_metadata_platforms <- unique(
    stage1_preclassified_roster$audit$platform_id[
      stage1_preclassified_roster$audit$status ==
        "eligible_bulk_expression"
    ]
  )
  stage1_preclassified_metadata_platforms <-
    stage1_preclassified_metadata_platforms[
      !is.na(stage1_preclassified_metadata_platforms) &
        nzchar(stage1_preclassified_metadata_platforms)
    ]
  log_message(
    "INFO", "Preclassified authoritative expression metadata platforms: ",
    paste(stage1_preclassified_metadata_platforms, collapse = ",")
  )
}
primary_geo_object <- choose_geo_object(
  gse_list, ncbi_probe$available,
  authoritative_metadata_platforms = stage1_preclassified_metadata_platforms
)
study_integrity_bundle <- derive_geo_object_integrity_bundle(
  primary_geo_object
)
study_class <- classify_study(
  primary_geo_object,
  supp_names,
  ncbi_counts_available = ncbi_probe$available,
  integrity_fact = study_integrity_bundle$integrity_fact,
  validated_mapping_fact = study_integrity_bundle$mapping_fact
)
log_message("INFO", "Technology classification: ", study_class$technology,
            " (confidence: ", study_class$confidence, ")")
if (length(study_class$evidence)) {
  for (x in study_class$evidence) log_message("INFO", "Classification evidence: ", x)
}
if (isTRUE(study_class$unsupported_assay_detected)) {
  stop(
    "The GEO metadata indicate an unsupported non-expression assay. ",
    "No expression output was created."
  )
}
if (study_class$technology == "unknown" ||
    study_class$confidence == "low") {
  stop(new_scientific_review_condition(
    "Could not distinguish microarray from RNA-seq with adequate confidence. ",
    "Review the log and supplementary inventory; no expression output was created."
  ))
}
failure_context$technology <- study_class$technology

if (study_class$technology == "rnaseq" &&
    series_soft$header$inventory_status %in% c(
      "access_failed", "parse_failed"
    )) {
  series_soft_required_error <- series_soft$header$error_detail %||%
    "Required full-Series SOFT evidence is unavailable."
  write_blocked_rnaseq_failure(
    "series_soft_unavailable", series_soft_required_error, evidence_paths,
    write_tsv_fn = write_tsv,
    ncbi_available = ncbi_probe$available,
    ncbi_attempted = !isTRUE(skip_ncbi_link_probe),
    supplementary_available = NA,
    series_matrix_available = !is.null(primary_geo_object)
  )
  stop(
    "RNA-seq was detected, but the authoritative full-Series SOFT header ",
    "could not be obtained and parsed: ", series_soft_required_error,
    ". Refusing to select a lower-priority source without the authoritative ",
    "sample roster and supplementary inventory."
  )
}

if (study_class$technology == "rnaseq" && !rnaseq_geoquery_api_available) {
  missing_api_detail <- paste0(
    "Missing required GEOquery RNA-seq API(s): ",
    paste(
      rnaseq_geoquery_api[!geoquery_api_available[rnaseq_geoquery_api]],
      collapse = ", "
    )
  )
  write_blocked_rnaseq_failure(
    "api_capability_missing", missing_api_detail, evidence_paths,
    write_tsv_fn = write_tsv, ncbi_available = NA,
    ncbi_attempted = FALSE,
    supplementary_available = length(supp_names) > 0L,
    series_matrix_available = !is.null(primary_geo_object)
  )
  stop(
    "RNA-seq was detected, but the installed GEOquery package lacks API(s) ",
    "required to inspect and retrieve the preferred NCBI standardized-count source: ",
    paste(
      rnaseq_geoquery_api[!geoquery_api_available[rnaseq_geoquery_api]],
      collapse = ", "
    ),
    ". Microarray processing remains supported in this environment, but RNA-seq ",
    "requires a compatible GEOquery installation. No lower-priority source was selected."
  )
}
if (study_class$technology == "rnaseq" &&
    !is.na(ncbi_probe$error)) {
  write_blocked_rnaseq_failure(
    "link_inventory_failed", ncbi_probe$error, evidence_paths,
    write_tsv_fn = write_tsv, ncbi_available = NA,
    ncbi_attempted = TRUE,
    supplementary_available = length(supp_names) > 0L,
    series_matrix_available = !is.null(primary_geo_object)
  )
  stop(
    "RNA-seq was detected, but availability of the preferred NCBI standardized-count ",
    "source could not be determined: ", ncbi_probe$error,
    ". Refusing to select a lower-priority source automatically."
  )
}
if (study_class$technology == "rnaseq" &&
    identical(ncbi_probe$validation$status, "ambiguous_pair_rejected")) {
  write_blocked_rnaseq_failure(
    "ambiguous_pair_rejected",
    "Direct NCBI link audit did not identify a unique raw-count/annotation pair.",
    evidence_paths, write_tsv_fn = write_tsv, ncbi_available = NA,
    ncbi_attempted = TRUE,
    supplementary_available = length(supp_names) > 0L,
    series_matrix_available = !is.null(primary_geo_object)
  )
  stop(new_scientific_review_condition(
    "RNA-seq was detected, but direct NCBI link inspection found multiple ",
    "candidate standardized raw-count or annotation URLs. Manual source review ",
    "is required; the pipeline will not bypass an ambiguous preferred source."
  ))
}
if (!isTRUE(study_class$expression_assay_confirmed)) {
  msg <- paste0(
    "Bulk expression assay identity was not explicitly confirmed by GEO assay metadata ",
    "or the standardized NCBI RNA-seq service."
  )
  log_message("WARNING", msg, " Classification remains ",
              study_class$confidence, " and is recorded for review.")
}

# ============================================================================
# SECTION 6. SUPPLEMENTARY TABLE PARSING AND VALIDATION
# ============================================================================
#
# PURPOSE
#   Define how author supplementary tables are ranked, parsed and validated as
#   possible expression sources. These helpers also implement the strict sample
#   mapping and annotation parsing needed during candidate validation.
#
# FILENAME RANKING
#   Scores prioritize files worth inspecting; they never prove source identity.
#   Tabular expression/count labels add points, while result tables and real
#   raw-assay formats receive penalties. Raw formats are recognized by terminal
#   extensions or delimiter-bounded tokens with descriptors, so words such as
#   Samples, sampling, SAM_counts and CEL-seq do not trigger false penalties.
#
# TABLE PARSING
#   Supported text/CSV/Excel tables are inspected for numeric sample columns,
#   feature identifiers and optional annotation. A table must be large enough
#   to represent expression and must preserve its original values and order.
#
# SAMPLE IDENTITY DURING CANDIDATE VALIDATION
#   Canonical GSM IDs, metadata row names and exact titles are tried first. A
#   non-canonical field such as batch:ch1 is eligible only when that one field
#   alone is complete, unique and exactly matches every expression column.
#   Partial matches, positional matches and row-wise mixtures of fields are
#   rejected. Equivalent complete fields may agree; conflicting complete
#   mappings cause rejection.
#
# OUTPUT LABELS
#   Readable titles are assigned only after the bijection passes. Missing titles
#   fall back to stable identifiers; duplicate titles receive a stable GSM or
#   source identifier. Labels never define biological groups.
#
# AFFYMETRIX GENE_ASSIGNMENT
#   Composite assignments are parsed record by record. A symbol is accepted
#   only when all records are structurally valid and resolve to one unique gene
#   symbol. Multi-symbol, malformed and symbol-free assignments are excluded
#   and audited rather than reduced to the first record.
#
# OFFLINE REGRESSION COVERAGE
#   Synthetic cases for NCBI-link identity, filename-token boundaries, sample
#   bijections, deterministic labels and strict Affymetrix parsing are executed
#   by the offline test suite rather than during an ordinary production run.
#
# CANDIDATE ACCEPTANCE
#   A supplementary candidate must parse into finite numeric expression,
#   provide a defensible feature identity, reach adequate scale confidence and
#   form a complete sample bijection. Candidate rejection is recorded rather
#   than hidden. Section 7 stops if zero or more than one candidate passes.
#
# OUTPUTS / SAFE STOP
#   This section produces ranking, parsing, mapping, annotation and validation
#   audit objects. It rejects missing/non-finite data, weak scale evidence,
#   incomplete identity, ambiguous mappings and unsupported table structure.
#   Routine users must not rename samples or select a candidate manually.
# ----------------------------------------------------------------------------
rank_supplementary_files <- function(file_names, technology) {
  if (!length(file_names)) {
    return(data.frame(
      file_name = character(), supported_tabular = logical(),
      tabular_bonus = integer(), raw_count_bonus = integer(),
      expression_matrix_bonus = integer(), abundance_label_bonus = integer(),
      normalized_bonus = integer(), microarray_series_matrix_bonus = integer(),
      expression_name_bonus = integer(), result_table_penalty = integer(),
      raw_assay_extension_match = logical(), raw_assay_token_match = logical(),
      raw_assay_penalty = integer(), raw_assay_match_reason = character(),
      score = integer(),
      stringsAsFactors = FALSE
    ))
  }
  lower <- tolower(file_names)
  tabular <- grepl("\\.(txt|tsv|csv)(\\.gz)?$|\\.xlsx?$", lower)
  raw_count_name <- grepl(
    "raw[_. -]*counts?|featurecounts|htseq", lower
  )
  expression_matrix_name <- grepl(
    paste0(
      "gene[_. -]*(counts?|expression)|expression[_. -]*matrix|",
      "count[_. -]*matrix"
    ),
    lower
  )
  tpm_name <- grepl("(^|[^a-z])tpm([^a-z]|$)", lower)
  fpkm_rpkm_cpm_name <- grepl(
    "(^|[^a-z])(fpkm|rpkm|cpm)([^a-z]|$)", lower
  )
  normalized_name <- grepl("normalized|norm", lower)
  result_table_name <- grepl(
    paste0(
      "deg|differential|significant|result|pvalue|annotation|metadata|",
      "clinical"
    ),
    lower
  )
  microarray_series_matrix_name <- technology == "microarray" &
    grepl("series[_. -]*matrix", lower)

  # A raw-assay file is recognized by a real terminal extension. Within a
  # tabular filename, a delimiter-bounded format token is penalized only when
  # paired with an explicit raw-file descriptor such as summary, manifest, QC,
  # reads or alignment. Consequently, .sam and fastq_summary are recognized,
  # while Samples, sampling, SAM_counts and CEL-seq_raw_counts are not.
  raw_assay_token <- "(fastq|fq|bam|sam|cram|sra|cel|idat|bai|crai)"
  raw_assay_descriptor <-
    "(raw|files?|manifest|list|qc|summary|reads?|alignment|aligned)"
  raw_assay_extension_match <- grepl(
    paste0("\\.", raw_assay_token, "(\\.gz)?$"), lower, perl = TRUE
  )
  raw_assay_token_match <- grepl(
    paste0(
      "(^|[_. -])(",
      raw_assay_token, "[_. -]+", raw_assay_descriptor, "|",
      raw_assay_descriptor, "[_. -]+", raw_assay_token,
      ")([_. -]|$)"
    ),
    lower, perl = TRUE
  )
  raw_assay_like <- raw_assay_extension_match | raw_assay_token_match
  raw_assay_match_reason <- ifelse(
    raw_assay_extension_match & raw_assay_token_match,
    "terminal_extension_and_delimited_token",
    ifelse(
      raw_assay_extension_match, "terminal_extension",
      ifelse(raw_assay_token_match, "delimited_token", "none")
    )
  )

  tabular_bonus <- ifelse(tabular, 20L, 0L)
  raw_count_bonus <- ifelse(raw_count_name, 25L, 0L)
  expression_matrix_bonus <- ifelse(expression_matrix_name, 15L, 0L)
  abundance_label_bonus <- ifelse(
    tpm_name, 12L, ifelse(fpkm_rpkm_cpm_name, 8L, 0L)
  )
  normalized_bonus <- ifelse(normalized_name, 5L, 0L)
  microarray_series_matrix_bonus <- ifelse(
    microarray_series_matrix_name, 10L, 0L
  )
  expression_name_bonus <- raw_count_bonus + expression_matrix_bonus +
    abundance_label_bonus + normalized_bonus + microarray_series_matrix_bonus
  result_table_penalty <- ifelse(result_table_name, -30L, 0L)
  raw_assay_penalty <- ifelse(raw_assay_like, -50L, 0L)
  score <- tabular_bonus + expression_name_bonus + result_table_penalty +
    raw_assay_penalty

  data.frame(
    file_name = file_names,
    supported_tabular = tabular,
    tabular_bonus = tabular_bonus,
    raw_count_bonus = raw_count_bonus,
    expression_matrix_bonus = expression_matrix_bonus,
    abundance_label_bonus = abundance_label_bonus,
    normalized_bonus = normalized_bonus,
    microarray_series_matrix_bonus = microarray_series_matrix_bonus,
    expression_name_bonus = expression_name_bonus,
    result_table_penalty = result_table_penalty,
    raw_assay_extension_match = raw_assay_extension_match,
    raw_assay_token_match = raw_assay_token_match,
    raw_assay_penalty = raw_assay_penalty,
    raw_assay_match_reason = raw_assay_match_reason,
    score = score,
    stringsAsFactors = FALSE
  )[order(-score, file_names), ]
}

bind_supplementary_candidate_evidence <- function(file_name,
                                                   processing_entries) {
  file_lower <- tolower(basename(file_name))
  entries <- unique(safe_character(processing_entries))
  entries <- entries[!is.na(entries) & nzchar(trimws(entries))]
  role_patterns <- c(
    gene_counts = "(^|[_. -])raw[_. -]*gene[_. -]*counts?([_. -]|$)",
    isoform_counts = "(^|[_. -])raw[_. -]*isoform[_. -]*counts?([_. -]|$)",
    exon_counts = "(^|[_. -])exon[_. -]*counts?([_. -]|$)",
    intron_counts = "(^|[_. -])intron[_. -]*counts?([_. -]|$)",
    known_splice_junction_counts =
      "(^|[_. -])known[_. -]*(sj|splice[_. -]*junction)[_. -]*counts?([_. -]|$)",
    novel_splice_junction_counts =
      "(^|[_. -])novel[_. -]*(sj|splice[_. -]*junction)[_. -]*counts?([_. -]|$)",
    tpm_abundance = "(^|[_. -])tpm(s)?([_. -]|$)",
    fpkm_abundance = "(^|[_. -])fpkm(s)?([_. -]|$)",
    rpkm_abundance = "(^|[_. -])rpkm(s)?([_. -]|$)",
    cpm_abundance = "(^|[_. -])cpm(s)?([_. -]|$)",
    vst_expression = "(^|[_. -])vst([_. -]|$)",
    rlog_expression = "(^|[_. -])rlog([_. -]|$)"
  )
  evidence_patterns <- c(
    gene_counts = "^[[:space:]]*raw[[:space:]]+gene[[:space:]]+counts?[[:space:]]*:",
    isoform_counts =
      "^[[:space:]]*raw[[:space:]]+isoform[[:space:]]+counts?[[:space:]]*:",
    exon_counts = "^[[:space:]]*exon[[:space:]]+counts?[[:space:]]*:",
    intron_counts = "^[[:space:]]*intron[[:space:]]+counts?[[:space:]]*:",
    known_splice_junction_counts =
      "^[[:space:]]*known[[:space:]]+splice[[:space:]]+junctions?[[:space:]]*:",
    novel_splice_junction_counts =
      "^[[:space:]]*novel[[:space:]]+splice[[:space:]]+junctions?[[:space:]]*:",
    tpm_abundance =
      "(^|[^a-z])(tpm|transcripts?[[:space:]]+per[[:space:]]+million)([^a-z]|$)",
    fpkm_abundance =
      "(^|[^a-z])(fpkm|fragments?[[:space:]]+per[[:space:]]+kilobase[^.]*million)([^a-z]|$)",
    rpkm_abundance =
      "(^|[^a-z])(rpkm|reads?[[:space:]]+per[[:space:]]+kilobase[^.]*million)([^a-z]|$)",
    cpm_abundance =
      "(^|[^a-z])(cpm|counts?[[:space:]]+per[[:space:]]+million)([^a-z]|$)",
    vst_expression =
      "(^|[^a-z])(vst|variance[[:space:]_-]*stabili[sz])([^a-z]|$)",
    rlog_expression = "(^|[^a-z])rlog([^a-z]|$)"
  )
  roles <- names(role_patterns)[vapply(
    role_patterns, grepl, logical(1), x = file_lower, perl = TRUE
  )]
  if (length(roles) != 1L) {
    return(list(
      status = "unresolved", role = NA_character_, authoritative_text = "",
      candidate_specific = FALSE,
      detail = "Candidate filename did not identify one supported file role."
    ))
  }
  role <- roles[[1L]]
  matching_entries <- entries[grepl(
    evidence_patterns[[role]], entries, ignore.case = TRUE, perl = TRUE
  )]
  if (!length(matching_entries)) {
    return(list(
      status = "unresolved", role = role, authoritative_text = "",
      candidate_specific = FALSE,
      detail = paste0(
        "No candidate-specific processing entry was bound to role=", role, "."
      )
    ))
  }
  list(
    status = "bound", role = role,
    authoritative_text = paste(unique(matching_entries), collapse = " "),
    candidate_specific = TRUE,
    detail = paste0(
      "Candidate-specific processing evidence bound to role=", role,
      "; entries=", length(unique(matching_entries)), "."
    )
  )
}

read_tabular_file <- function(path) {
  lower <- tolower(path)
  if (grepl("\\.xlsx?$", lower)) {
    if (!requireNamespace("readxl", quietly = TRUE)) {
      stop("Excel supplementary file detected but package 'readxl' is unavailable.")
    }
    return(as.data.frame(readxl::read_excel(path, sheet = 1), check.names = FALSE))
  }
  if (requireNamespace("data.table", quietly = TRUE)) {
    return(as.data.frame(data.table::fread(path, data.table = FALSE, check.names = FALSE)))
  }
  opener <- if (grepl("\\.gz$", lower)) gzfile(path, "rt") else file(path, "rt")
  on.exit(close(opener), add = TRUE)
  first <- readLines(opener, n = 1)
  close(opener)
  opener <- if (grepl("\\.gz$", lower)) gzfile(path, "rt") else file(path, "rt")
  sep <- if (grepl("\t", first)) "\t" else if (grepl(",", first)) "," else "\t"
  utils::read.table(opener, header = TRUE, sep = sep, quote = "",
                    comment.char = "", fill = TRUE, check.names = FALSE,
                    stringsAsFactors = FALSE)
}

# Candidate fallback fields must describe sample identity, not experimental
# groups or phenotypes. Generic condition/treatment/group fields are therefore
# intentionally ineligible. GEO characteristic fields such as batch:ch1 are
# accepted only through the complete-field bijection audit below.




# Build an exact, auditable mapping between expression-column names and GEO
# metadata. Canonical GEO identifiers/titles are tried first. A characteristic
# or alias field is never mixed row-by-row with another field: one single field
# must independently map every metadata row to exactly one expression column.


sanitize_output_sample_label <- function(x) {
  x <- safe_character(x)
  x <- gsub("[\t\r\n]+", " ", x)
  x <- gsub("[ ]+", " ", x)
  safe_character(x)
}

# Output labels are derived only after the expression-to-metadata bijection is
# complete. Titles are display labels, not inferred biological groups. Duplicate
# titles remain readable but receive a stable identifier so two biological
# samples can never become indistinguishable expression columns.
build_output_sample_labels <- function(mapping) {
  required <- c("expression_column", "geo_accession", "sample_title", "metadata_row")
  missing_required <- setdiff(required, colnames(mapping))
  if (length(missing_required)) {
    stop("Sample mapping lacks output-label field(s): ",
         paste(missing_required, collapse = ", "))
  }
  if (any(is.na(mapping$metadata_row))) {
    stop("Output sample labels cannot be created before sample mapping is complete.")
  }

  source_names <- sanitize_output_sample_label(mapping$expression_column)
  geo_accessions <- toupper(sanitize_output_sample_label(mapping$geo_accession))
  valid_geo <- stage1_parse_canonical_gsm(geo_accessions)$valid
  stable_identifier <- source_names
  stable_identifier[valid_geo] <- geo_accessions[valid_geo]
  if (any(is.na(stable_identifier) | !nzchar(stable_identifier))) {
    stop("One or more samples lack both a GEO accession and a usable source column name.")
  }

  titles <- sanitize_output_sample_label(mapping$sample_title)
  has_title <- !is.na(titles) & nzchar(titles)
  labels <- stable_identifier
  method <- ifelse(
    valid_geo, "geo_accession_fallback", "source_expression_column_fallback"
  )
  labels[has_title] <- titles[has_title]
  method[has_title] <- "metadata_title"

  duplicated_title <- has_title & (
    duplicated(titles) | duplicated(titles, fromLast = TRUE)
  )
  if (any(duplicated_title)) {
    labels[duplicated_title] <- paste0(
      titles[duplicated_title], " [", stable_identifier[duplicated_title], "]"
    )
    method[duplicated_title] <- "metadata_title_plus_identifier"
  }

  # Protect against the rarer collision between a unique title and another
  # sample's fallback identifier. This is deterministic and never uses
  # make.unique(), whose numeric suffixes would depend on column order.
  collision <- duplicated(labels) | duplicated(labels, fromLast = TRUE)
  if (any(collision)) {
    labels[collision] <- paste0(labels[collision], " [", stable_identifier[collision], "]")
    method[collision] <- paste0(method[collision], "_collision_disambiguated")
  }
  if (any(is.na(labels) | !nzchar(labels)) || anyDuplicated(labels)) {
    stop("Could not construct complete, unique expression-output sample labels.")
  }

  list(
    labels = labels,
    method = method,
    mode = paste(sort(unique(method)), collapse = "+")
  )
}

# Affymetrix composite platform annotations use " /// " between assignment
# records and " // " between fields within one record. The second field is the
# gene symbol and the fifth field, when present, is the Entrez Gene identifier.
# Parsing is deliberately strict: one malformed or symbol-free record makes the
# whole feature assignment ineligible for automatic gene-level use.
parse_affymetrix_gene_assignment <- function(assignments, feature_ids = NULL) {
  assignments <- safe_character(assignments)
  n <- length(assignments)
  if (is.null(feature_ids)) feature_ids <- as.character(seq_len(n))
  feature_ids <- as.character(feature_ids)
  if (length(feature_ids) != n) {
    stop("gene_assignment feature-ID count does not match assignment count.")
  }

  audit <- data.frame(
    feature_id = feature_ids,
    raw_gene_assignment = assignments,
    parsed_gene_symbols = NA_character_,
    n_unique_gene_symbols = integer(n),
    parsed_entrez_gene_ids = NA_character_,
    n_unique_entrez_gene_ids = integer(n),
    n_assignment_records = integer(n),
    n_structurally_malformed_records = integer(n),
    n_records_without_valid_symbol = integer(n),
    unique_gene_symbol = NA_character_,
    unique_entrez_gene_id = NA_character_,
    parse_status = rep("not_available", n),
    stringsAsFactors = FALSE
  )

  for (i in seq_len(n)) {
    raw <- assignments[i]
    if (is.na(raw)) next

    records <- trimws(strsplit(raw, "///", fixed = TRUE)[[1]])
    records <- records[nzchar(records)]
    audit$n_assignment_records[i] <- length(records)
    if (!length(records)) {
      audit$parse_status[i] <- "no_valid_symbol"
      next
    }

    fields <- lapply(records, function(record) {
      trimws(strsplit(record, "//", fixed = TRUE)[[1]])
    })
    structured <- vapply(fields, length, integer(1)) >= 5L
    symbols <- rep(NA_character_, length(fields))
    symbols[structured] <- vapply(
      fields[structured], function(parts) parts[2], character(1)
    )
    symbols <- safe_character(symbols)
    valid_symbol <- !is.na(symbols)
    audit$n_structurally_malformed_records[i] <- sum(!structured)
    audit$n_records_without_valid_symbol[i] <- sum(structured & !valid_symbol)

    valid_symbols <- sort(unique(symbols[valid_symbol]))
    audit$parsed_gene_symbols[i] <- if (length(valid_symbols)) {
      paste(valid_symbols, collapse = ";")
    } else {
      NA_character_
    }
    audit$n_unique_gene_symbols[i] <- length(valid_symbols)

    entrez <- rep(NA_character_, length(fields))
    has_entrez_field <- structured
    entrez[has_entrez_field] <- vapply(
      fields[has_entrez_field], function(parts) parts[5], character(1)
    )
    entrez <- safe_character(entrez)
    entrez[!is.na(entrez) & !grepl("^[0-9]+$", entrez)] <- NA_character_
    valid_entrez <- sort(unique(entrez[!is.na(entrez)]))
    audit$parsed_entrez_gene_ids[i] <- if (length(valid_entrez)) {
      paste(valid_entrez, collapse = ";")
    } else {
      NA_character_
    }
    audit$n_unique_entrez_gene_ids[i] <- length(valid_entrez)

    if (any(!structured)) {
      audit$parse_status[i] <- "malformed_assignment"
    } else if (!length(valid_symbols)) {
      audit$parse_status[i] <- "no_valid_symbol"
    } else if (any(!valid_symbol)) {
      audit$parse_status[i] <- "malformed_assignment"
    } else if (length(valid_symbols) > 1L) {
      audit$parse_status[i] <- "multiple_symbols_excluded"
    } else {
      audit$parse_status[i] <- "unique_symbol"
      audit$unique_gene_symbol[i] <- valid_symbols
      if (length(valid_entrez) == 1L) {
        audit$unique_entrez_gene_id[i] <- valid_entrez
      }
    }
  }

  audit
}

identify_expression_columns <- function(
    df, metadata = NULL, excluded_columns = character(),
    validated_scale_id = NA_character_, source_scale_ids = character(),
    mapping_fact = NULL, return_mapping_fact = FALSE) {
  numeric_fraction <- vapply(df, function(x) {
    x <- as.character(x)
    suppressWarnings(y <- as.numeric(x))
    nonempty <- !is.na(x) & nzchar(trimws(x))
    if (!any(nonempty)) return(0)
    mean(!is.na(y[nonempty]))
  }, numeric(1))

  excluded_idx <- match(excluded_columns, colnames(df), nomatch = 0L)
  available_idx <- setdiff(seq_len(ncol(df)), excluded_idx)

  # When GEO metadata are available, sample identity is the primary evidence.
  # Numeric appearance alone is not sufficient because annotation, length and
  # statistical-result columns are often numeric too.
  if (!is.null(metadata) && nrow(metadata)) {
    mapping <- if (is.null(mapping_fact)) {
      build_sample_mapping(
        colnames(df)[available_idx], metadata,
        validated_scale_id = validated_scale_id,
        source_scale_ids = source_scale_ids
      )
    } else {
      fact_validation <- validate_validated_gsm_mapping_fact(mapping_fact)
      if (!isTRUE(fact_validation$valid)) {
        stop("Supplementary-table column discovery received a malformed mapping fact.")
      }
      mapping_fact$mapping
    }
    mapped <- which(!is.na(mapping$metadata_row))
    if (length(mapped)) {
      mapped_idx <- available_idx[mapped]
      if (length(mapped_idx) < 2L) {
        stop("Fewer than two sample columns could be mapped to GEO metadata.")
      }
      if (any(numeric_fraction[mapped_idx] < 0.95)) {
        bad <- colnames(df)[mapped_idx][numeric_fraction[mapped_idx] < 0.95]
        stop("Mapped sample column(s) are not predominantly numeric: ",
             paste(bad, collapse = ", "))
      }
      if (anyDuplicated(mapping$metadata_row[mapped])) {
        stop("Multiple expression columns map to the same GEO metadata row.")
      }
      if (isTRUE(return_mapping_fact)) {
        return(list(
          indices = mapped_idx,
          mapping = mapping,
          numeric_fraction = numeric_fraction,
          available_indices = available_idx
        ))
      }
      return(mapped_idx)
    }
    stop("No supplementary-table columns could be mapped exactly to GEO sample metadata.")
  }

  # Metadata-free fallback is intentionally conservative and excludes common
  # numeric annotation/result fields. Final candidate validation will reject
  # metadata-free automatic selection remains prohibited by the strict
  # scientific uncertainty boundary.
  header <- normalize_name(colnames(df))
  annotation_like <- grepl(
    "geneid|entrez|symbol|description|length|chrom|start|end|strand|pvalue|padj|fdr|logfc|foldchange|basemean",
    header
  )
  which(numeric_fraction >= 0.95 & !annotation_like & seq_along(header) %in% available_idx)
}

parse_expression_table <- function(
    path, metadata = NULL, validated_scale_id = NA_character_,
    source_scale_ids = character()) {
  df <- read_tabular_file(path)
  if (nrow(df) < 2 || ncol(df) < 2) stop("Supplementary table is too small to be an expression matrix.")

  id_candidates <- c(
    "gene_id", "geneid", "ensembl_gene_id", "ensembl", "feature_id",
    "probe_id", "probeset_id", "id", "targetid", "transcript_id",
    "entrez_gene_id", "Entrez gene id"
  )
  symbol_candidates <- c(
    "gene_symbol", "genesymbol", "symbol", "external_gene_name",
    "gene_name", "genename"
  )
  description_candidates <- c("description", "gene_description", "gene_title")
  id_col <- find_column(df, id_candidates)
  symbol_col <- find_column(df, symbol_candidates)
  description_col <- find_column(df, description_candidates)

  excluded_columns <- c(id_col, symbol_col, description_col)
  excluded_columns <- excluded_columns[!is.na(excluded_columns)]
  expression_selection <- identify_expression_columns(
    df, metadata, excluded_columns,
    validated_scale_id = validated_scale_id,
    source_scale_ids = source_scale_ids,
    return_mapping_fact = !is.null(metadata) && nrow(metadata) > 0L
  )
  expr_cols <- if (is.list(expression_selection) &&
      !is.null(expression_selection$indices)) {
    expression_selection$indices
  } else {
    expression_selection
  }
  expression_names <- tolower(colnames(df)[expr_cols])
  scale_patterns <- c(
    "raw[ _. -]*counts?|featurecounts|htseq",
    "(^|[^a-z])tpm([^a-z]|$)",
    "fpkm|rpkm",
    "(^|[^a-z])cpm([^a-z]|$)"
  )
  for (pattern in scale_patterns) {
    scale_cols <- expr_cols[grepl(pattern, expression_names)]
    if (length(scale_cols)) {
      expr_cols <- scale_cols
      break
    }
  }
  if (!length(expr_cols)) stop("No predominantly numeric expression columns were found.")

  mapping_fact <- NULL
  if (is.list(expression_selection) &&
      !is.null(expression_selection$mapping)) {
    mapping_rows <- match(
      colnames(df)[expr_cols], expression_selection$mapping$expression_column
    )
    if (anyNA(mapping_rows)) {
      stop("Selected expression columns are absent from the mapping-owner result.")
    }
    selected_mapping <- expression_selection$mapping[
      mapping_rows, , drop = FALSE
    ]
    mapping_fact <- new_validated_gsm_mapping_fact(
      selected_mapping, metadata,
      variant = "PR-03-candidate",
      authoritative_roster = metadata[[find_column(
        metadata, c("geo_accession", "geoaccession", "gsm")
      )]]
    )
  }

  non_expr <- setdiff(seq_len(ncol(df)), expr_cols)
  if (is.na(id_col) && length(non_expr)) id_col <- colnames(df)[non_expr[1]]
  if (is.na(id_col)) stop("Could not identify a feature-ID column.")

  feature_id <- safe_character(df[[id_col]])
  if (anyNA(feature_id) || any(!nzchar(feature_id))) {
    stop("Feature-ID column contains missing or empty identifiers.")
  }

  expr <- as.matrix(df[, expr_cols, drop = FALSE])
  expression_source_types <- vapply(
    df[, expr_cols, drop = FALSE], typeof, character(1)
  )
  suppressWarnings(storage.mode(expr) <- "numeric")
  keep <- rowSums(is.finite(expr)) > 0
  expr <- expr[keep, , drop = FALSE]
  feature_id <- feature_id[keep]
  rownames(expr) <- make.unique(feature_id)

  annotation <- data.frame(
    feature_row_id = rownames(expr),
    original_feature_id = feature_id,
    stringsAsFactors = FALSE
  )
  if (!is.na(symbol_col)) annotation$gene_symbol <- safe_character(df[[symbol_col]][keep])
  if (grepl("entrez", normalize_name(id_col))) annotation$entrez_gene_id <- feature_id
  if (!is.na(description_col)) annotation$description <- safe_character(df[[description_col]][keep])
  annotation$ensembl_gene_id <- ifelse(is_ensembl_gene(feature_id),
                                       strip_ensembl_version(feature_id), NA_character_)

  parsed_candidate <- list(
    schema_id = "SOP_GEO_PARSED_CANDIDATE_V1",
    source_identity = list(
      path = as.character(path)[[1L]],
      inventory_provenance = attr(
        path, "inventory_provenance", exact = TRUE
      )
    ),
    source_table_schema = list(
      adapter = "PR-03-tabular-parser",
      n_source_rows = nrow(df),
      n_source_columns = ncol(df),
      source_column_types = vapply(df, typeof, character(1))
    ),
    physical_headers = colnames(df),
    feature_column = id_col,
    excluded_columns = excluded_columns,
    expression_column_indices = as.integer(expr_cols),
    expression_headers = colnames(expr),
    feature_ids = rownames(expr),
    matrix = expr,
    parser_evidence = list(
      expression_numeric_fraction = if (is.list(expression_selection)) {
        expression_selection$numeric_fraction
      } else {
        NULL
      },
      available_column_indices = if (is.list(expression_selection)) {
        expression_selection$available_indices
      } else {
        setdiff(seq_len(ncol(df)), match(excluded_columns, colnames(df)))
      },
      selected_expression_column_indices = as.integer(expr_cols),
      selected_expression_headers = colnames(expr),
      expression_source_types = expression_source_types,
      coercion_target_storage_mode = storage.mode(expr),
      source_row_order = seq_len(nrow(df)),
      retained_source_rows = which(keep),
      dropped_all_nonfinite_rows = which(!keep),
      feature_ids_before_relabeling = feature_id,
      feature_ids_after_relabeling = rownames(expr),
      feature_relabeling = "make.unique"
    )
  )

  list(expr = expr, annotation = annotation, source_table = df,
       id_column = id_col, symbol_column = symbol_col,
       mapping_fact = mapping_fact, parsed_candidate = parsed_candidate)
}

download_supplementary_file <- function(file_name) {
  inventory_index <- which(supp_inventory$file_name == file_name)
  if (length(inventory_index) != 1L) {
    stop(
      "Supplementary download requires one unique inventory URL for: ",
      file_name
    )
  }
  inventory_row <- supp_inventory[inventory_index, , drop = FALSE]
  candidate_provenance <- inventory_row$provenance[[1L]]
  candidate_path <- file.path(dirs$source, file_name)
  candidate_path <- download_network_file(
    inventory_row$url[[1L]], candidate_path,
    resource_role = "supplementary_file",
    logger_fn = network_log
  )
  if (!file.exists(candidate_path)) {
    hits <- list.files(dirs$source, recursive = TRUE, full.names = TRUE)
    matched_hits <- hits[basename(hits) == file_name]
    candidate_path <- if (length(matched_hits)) matched_hits[1] else NA_character_
  }
  if (is.na(candidate_path) || !file.exists(candidate_path)) {
    stop("Supplementary file was not downloaded successfully: ", file_name)
  }
  attr(candidate_path, "inventory_provenance") <- candidate_provenance
  candidate_path
}

assemble_expression_scale_evidence_bundle <- function(
    scope_id, source_type, source_identity, technology,
    context_text, authoritative_text,
    candidate_specific_authoritative = FALSE,
    sample_description_evidence = NULL,
    gsm_value_evidence = NULL) {
  list(
    schema_id = "SOP_GEO_SCALE_EVIDENCE_BUNDLE_V1",
    scope_id = scope_id,
    source_type = source_type,
    source_identity = source_identity,
    technology = technology,
    context_text = context_text,
    authoritative_text = authoritative_text,
    candidate_specific_authoritative =
      candidate_specific_authoritative,
    sample_description_evidence = sample_description_evidence,
    gsm_value_evidence = gsm_value_evidence
  )
}

validate_supplementary_candidate <- function(
    path, metadata, authoritative_text = "",
    candidate_specific_authoritative = FALSE,
    candidate_evidence_detail = "", scale_scope_id = NULL,
    expected_gsm = NULL, coverage_gate = "route2_supplementary_matrix",
    coverage_detail = "") {
  file_name <- basename(path)
  independent_scale_id <- NA_character_
  if (isTRUE(candidate_specific_authoritative)) {
    authoritative_lower <- tolower(authoritative_text)
    scale_hits <- c(
      raw_counts = grepl(
        "(^|[^a-z0-9])raw[ _.-]*(gene[ _.-]*|transcript[ _.-]*|isoform[ _.-]*)?counts?([^a-z0-9]|$)",
        authoritative_lower, perl = TRUE
      ),
      tpm = grepl(
        "(^|[^a-z])(tpm|transcripts?[[:space:]]+per[[:space:]]+million)([^a-z]|$)",
        authoritative_lower, perl = TRUE
      ),
      fpkm = grepl("(^|[^a-z])fpkm([^a-z]|$)", authoritative_lower, perl = TRUE),
      rpkm = grepl("(^|[^a-z])rpkm([^a-z]|$)", authoritative_lower, perl = TRUE),
      cpm = grepl(
        "(^|[^a-z])(cpm|counts?[[:space:]]+per[[:space:]]+million)([^a-z]|$)",
        authoritative_lower, perl = TRUE
      ),
      vst = grepl(
        "(^|[^a-z])(vst|variance[[:space:]_-]*stabili[sz])([^a-z]|$)",
        authoritative_lower, perl = TRUE
      ),
      rlog = grepl("(^|[^a-z])rlog([^a-z]|$)", authoritative_lower, perl = TRUE)
    )
    if (sum(scale_hits) == 1L) {
      independent_scale_id <- switch(
        names(scale_hits)[scale_hits][[1L]],
        raw_counts = "raw_counts", tpm = "tpm", fpkm = "fpkm",
        rpkm = "rpkm", cpm = "cpm", vst = "vst", rlog = "rlog"
      )
    }
  }
  parsed <- capture_acquisition_result(
    function() parse_expression_table(
      path, metadata = metadata,
      validated_scale_id = independent_scale_id,
      source_scale_ids = independent_scale_id
    )
  )

  if (inherits(parsed, "error")) {
    return(list(
      valid = FALSE,
      parsed = NULL,
      mapping_audit = data.frame(),
      report = data.frame(
        file_name = file_name, validation_status = "rejected",
        reason = conditionMessage(parsed), n_features = NA_integer_,
        n_samples = NA_integer_, matched_samples = NA_integer_,
        unique_metadata_rows = NA_integer_, expression_scale = NA_character_,
        scale_confidence = NA_character_, metadata_mapping_status = NA_character_,
        metadata_mapping_field = NA_character_,
        metadata_mapping_projection = NA_character_,
        candidate_evidence_detail = candidate_evidence_detail,
        stringsAsFactors = FALSE
      )
    ))
  }

  expr_candidate <- parsed$expr
  mapping_fact <- parsed$mapping_fact
  if (is.null(mapping_fact)) {
    mapping_fact <- derive_validated_gsm_mapping_fact(
      colnames(expr_candidate), metadata, variant = "PR-03-candidate",
      validated_scale_id = independent_scale_id,
      source_scale_ids = independent_scale_id
    )
  }
  fact_validation <- validate_validated_gsm_mapping_fact(mapping_fact)
  if (!isTRUE(fact_validation$valid)) {
    stop("Supplementary candidate received a malformed mapping fact.")
  }
  integrity_fact <- derive_matrix_integrity_fact(
    parsed$parsed_candidate, mapping_fact, "PR-03-candidate"
  )
  candidate_scale_evidence_bundle <-
    assemble_expression_scale_evidence_bundle(
      scope_id = scale_scope_id %||%
        paste0("PR-03-candidate:", file_name),
      source_type = "supplementary_candidate",
      source_identity = integrity_fact$source_identity,
      technology = "rnaseq",
      context_text = paste(
        file_name, colnames(expr_candidate), collapse = " "
      ),
      authoritative_text = authoritative_text,
      candidate_specific_authoritative = candidate_specific_authoritative,
      sample_description_evidence = NULL,
      gsm_value_evidence = NULL
    )
  candidate_scale_fact <- derive_expression_scale_fact(
    integrity_fact, candidate_scale_evidence_bundle
  )
  candidate_scale_validation <- validate_expression_scale_fact(
    candidate_scale_fact, integrity_fact,
    candidate_scale_evidence_bundle
  )
  if (!isTRUE(candidate_scale_validation$valid)) {
    stop("Supplementary candidate received an invalid scale fact.")
  }
  validated_scale_id <- if (
    identical(candidate_scale_fact$confidence, "high")
  ) {
    candidate_scale_fact$scale_id
  } else {
    NA_character_
  }
  mapping <- mapping_fact$mapping
  metadata_mapping_status <- attr(
    mapping, "metadata_field_mapping_status"
  ) %||% "not_recorded"
  metadata_mapping_field <- attr(
    mapping, "metadata_field_used"
  ) %||% "Not used"
  metadata_mapping_projection <- attr(
    mapping, "metadata_projection_used"
  ) %||% "Not used"
  identity_projection_mapping <- attr(
    mapping, "identity_projection_mapping"
  ) %||% data.frame()
  identity_projection_candidates <- attr(
    mapping, "identity_projection_candidates"
  ) %||% data.frame()
  identity_equivalent_alternatives <- attr(
    mapping, "identity_equivalent_alternatives"
  ) %||% data.frame()
  mapping_audit <- attr(mapping, "metadata_field_audit")
  if (is.data.frame(mapping_audit) && nrow(mapping_audit)) {
    mapping_audit$file_name <- file_name
    mapping_audit <- mapping_audit[, c(
      "file_name", setdiff(colnames(mapping_audit), "file_name")
    ), drop = FALSE]
  } else {
    mapping_audit <- data.frame()
  }
  matched <- !is.na(mapping$metadata_row)
  n_unique_rows <- length(unique(mapping$metadata_row[matched]))
  coverage_required <- is.list(expected_gsm)
  candidate_coverage <- if (coverage_required) {
    audit <- audit_mapped_expected_sample_coverage(
      expected_gsm, mapping_fact$mapping, gate = coverage_gate
    )
    audit$detail <- coverage_detail
    audit
  } else {
    NULL
  }
  coverage_reason <- if (
      coverage_required && !isTRUE(candidate_coverage$valid)
  ) {
    paste0(
      "authoritative Series SOFT coverage failed: expected=",
      candidate_coverage$summary$n_expected,
      ", observed=", candidate_coverage$summary$n_observed,
      ", matched=", candidate_coverage$summary$n_matched,
      ", missing=", candidate_coverage$summary$n_missing,
      ", unexpected=", candidate_coverage$summary$n_unexpected,
      ", duplicate_observed=",
      candidate_coverage$summary$n_duplicate_observed,
      ", unparseable_observed=",
      candidate_coverage$summary$n_unparseable_observed
    )
  } else {
    ""
  }
  assessment_route_evidence <- list(
    mode = "supplementary_minimum",
    source_identity = integrity_fact$source_identity,
    coverage_required = coverage_required,
    coverage_valid = !coverage_required || isTRUE(candidate_coverage$valid),
    coverage_reason = coverage_reason
  )
  candidate_assessment <- derive_candidate_local_assessment(
    candidate_identity = file_name,
    context_identity = scale_scope_id %||%
      paste0("PR-03-candidate:", file_name),
    route = "PR-03", parsed_candidate = parsed$parsed_candidate,
    mapping_fact = mapping_fact, integrity_fact = integrity_fact,
    scale_fact = candidate_scale_fact,
    scale_evidence_bundle = candidate_scale_evidence_bundle,
    route_evidence = assessment_route_evidence
  )
  assessment_validation <- validate_candidate_local_assessment(
    candidate_assessment, file_name,
    scale_scope_id %||% paste0("PR-03-candidate:", file_name),
    "PR-03", parsed$parsed_candidate, mapping_fact, integrity_fact,
    candidate_scale_fact, candidate_scale_evidence_bundle,
    assessment_route_evidence
  )
  if (!isTRUE(assessment_validation$valid)) {
    stop("Supplementary candidate received an invalid local assessment.")
  }
  is_valid <- identical(candidate_assessment$outcome, "accepted")
  result <- list(
    valid = is_valid,
    parsed = if (is_valid) parsed else NULL,
    mapping = mapping,
    mapping_fact = mapping_fact,
    integrity_fact = integrity_fact,
    scale = candidate_scale_fact,
    scale_evidence_bundle = candidate_scale_evidence_bundle,
    scale_fact = candidate_scale_fact,
    candidate_assessment = candidate_assessment,
    validated_scale_id = validated_scale_id,
    identity_projection_mapping = identity_projection_mapping,
    identity_projection_candidates = identity_projection_candidates,
    identity_equivalent_alternatives = identity_equivalent_alternatives,
    mapping_audit = mapping_audit,
    report = data.frame(
      file_name = file_name,
      validation_status = if (is_valid) "accepted" else "rejected",
      reason = if (is_valid) "all automatic-selection checks passed" else
        paste(candidate_assessment$reasons, collapse = " | "),
      n_features = nrow(expr_candidate),
      n_samples = ncol(expr_candidate),
      matched_samples = sum(matched),
      unique_metadata_rows = n_unique_rows,
      expression_scale = candidate_scale_fact$type,
      scale_confidence = candidate_scale_fact$confidence,
      metadata_mapping_status = metadata_mapping_status,
      metadata_mapping_field = metadata_mapping_field,
      metadata_mapping_projection = metadata_mapping_projection,
      metadata_mapping_scale_id = validated_scale_id,
      metadata_mapping_scale_suffix = if (
        is.data.frame(identity_projection_mapping) &&
        nrow(identity_projection_mapping)
      ) unique(identity_projection_mapping$literal_scale_suffix)[[1L]] else NA_character_,
      metadata_mapping_shared_prefix = if (
        is.data.frame(identity_projection_mapping) &&
        nrow(identity_projection_mapping)
      ) unique(identity_projection_mapping$literal_shared_prefix)[[1L]] else NA_character_,
      candidate_evidence_detail = candidate_evidence_detail,
      stringsAsFactors = FALSE
    ),
    scale_authoritative_text = authoritative_text,
    scale_candidate_specific = isTRUE(candidate_specific_authoritative)
  )
  coverage_applied <- isTRUE(
    candidate_assessment$scientific_evidence$coverage_applied
  )
  if (coverage_applied) {
    result$coverage_audit <- candidate_coverage
  }
  result
}

# ============================================================================
# SECTION 7. SOURCE ROUTING AND EXPRESSION MATRIX SELECTION
# ============================================================================
#
# PURPOSE
#   Apply the approved per-unit source priority to expression data, sample
#   metadata and source annotation payloads.
#
# MICROARRAY ROUTE
#   A usable, unambiguous Series Matrix is required. Assay-level CEL/IDAT files
#   are outside this SOP.
#
# RNA-SEQ ROUTES
#   1. Validated NCBI GEO uniformly computed RNA-seq counts.
#   2. One uniquely validated author source (one matrix or compatible shards).
#   RNA-seq Series Matrix expression is forbidden.
#
# A higher-priority route is never bypassed silently. One narrow Gate 1 case --
# a valid NCBI header that contains only incomplete authoritative coverage --
# is rejected with full evidence and permits independent route-2 validation.
# Retrieval, parsing, scale and ambiguous-identity failures remain blocking.
#
# NCBI COUNTS
#   The count and annotation URLs must form the genuine complete pair validated
#   in Section 5. Retrieved rowData and sample metadata must align with the
#   selected assay.
#
# AUTHOR SUPPLEMENTARY TABLES
#   Ranking determines bounded inspection order only. Every reasonable tabular
#   inventory member is evaluated. Content, identity, scale, feature/reference
#   semantics and completeness alone determine scientific acceptance.
#
# OUTPUTS / SAFE STOP
#   The section sets selected_source, source name/object/assay, expression,
#   metadata, feature annotation and platform ID, and writes the source-decision
#   audit. It stops when the required source fails, the priority chain remains
#   unresolved or no unique validated expression matrix exists.
# ----------------------------------------------------------------------------
route_result <- NULL
supplementary_metadata_field_audit_path <- NA_character_
supplementary_ranking_path <- NA_character_

write_source_decision_report <- function(route_source_resolution_fact) {
  if (is.null(route_source_resolution_fact)) {
    return(invisible(NULL))
  }
  report <- project_route_source_decisions(
    route_source_resolution_fact,
    inventory_source = "Series_SOFT",
    candidate_count = series_soft$header$candidate_count %||% NA_integer_,
    inventory_status = series_soft$header$inventory_status %||% NA_character_
  )
  write_tsv(report, evidence_paths$source_decision)
  invisible(report)
}

if (study_class$technology == "microarray") {
  if (is.null(primary_geo_object)) {
    stop("Microarray study detected, but no usable Series Matrix was available. ",
         "Technology-specific raw CEL/IDAT processing is outside this universal workflow.")
  }
  payload <- extract_geo_payload(primary_geo_object)
  if (!nrow(payload$expr) || !ncol(payload$expr)) {
    stop("Microarray Series Matrix contains no usable expression values.")
  }
  route_result <- make_route_result(
    "selected", "accepted", selected = TRUE,
    source = "series_matrix", source_name = payload$platform_id,
    expr = payload$expr, sample_metadata = payload$metadata,
    feature_annotation = payload$annotation,
    platform_id = payload$platform_id, object_type = payload$object_type,
    assay_name = payload$assay_name,
    mapping_fact = study_integrity_bundle$mapping_fact,
    parsed_candidate = study_integrity_bundle$parsed_candidate,
    integrity_fact = study_integrity_bundle$integrity_fact,
    aggregate_consistency_fact = attr(
      primary_geo_object, "sop_geo_object_owner_b_fact", exact = TRUE
    ),
    route_source_resolution_fact = attr(
      primary_geo_object, "sop_geo_object_owner_c_fact", exact = TRUE
    )
  )
} else if (study_class$technology == "rnaseq") {
  # Priority 1: NCBI uniformly computed raw counts.
  # Lower-priority ranking/payload preparation is lazy. A blocked priority-1
  # route must not invoke any priority-2 or priority-3 scientific callback.
  lower_routes <- NULL
  prepare_lower_routes <- function() {
    if (is.null(lower_routes)) {
      ranked <- rank_supplementary_files(supp_names, "rnaseq")
      supplementary_ranking_path <<- file.path(
        dirs$manifest, paste0(gse_id, "_supplementary_ranking.tsv")
      )
      write_tsv(ranked, supplementary_ranking_path)
      lower_routes <<- list(
        ranked = ranked,
        series_payload = if (!is.null(primary_geo_object)) {
          extract_geo_payload(primary_geo_object)
        } else NULL
      )
    }
    lower_routes
  }

  gsematrix_metadata_by_object <- lapply(gse_list, function(x) {
    if (!is_geo_expression_object(x)) return(NULL)
    tryCatch(extract_geo_sample_metadata(x), error = function(e) NULL)
  })
  full_expected_gsm <- NULL
  expected_gsm <- NULL
  series_soft_metadata_result <- NULL
  eligible_series_metadata <- NULL
  assay_roster_result <- NULL
  assay_roster_report <- data.frame()
  roster_summary_detail <- "Series SOFT assay roster was not evaluated."
  eligible_roster_is_full <- FALSE
  eligible_expression_platform_id <- NA_character_
  ncbi_route_attempted <- FALSE
  stage1_population_facts <- NULL
  stage1_unit_bundle <- NULL
  stage1_expression_units <- list()

  soft_membership <- if (!is.null(
    series_soft$header$error_detail
  )) {
    simpleError(series_soft$header$error_detail)
  } else {
    series_soft$header$membership
  }
  roster_error <- NULL
  if (inherits(soft_membership, "error")) {
    roster_error <- soft_membership
  } else if (!isTRUE(soft_membership$valid)) {
    roster_error <- simpleError(soft_membership$detail)
  } else {
    full_expected_gsm <- extract_expected_gsm_set(soft_membership)
    gsematrix_gsm <- extract_gsematrix_gsm_set(gsematrix_metadata_by_object)
    write_tsv(
      build_gsematrix_roster_crosscheck_report(
        full_expected_gsm, gsematrix_gsm
      ),
      evidence_paths$gsematrix_roster_crosscheck
    )
    series_soft_metadata_result <- capture_acquisition_result(
      function() read_series_soft_sample_metadata(
        series_soft$path, full_expected_gsm
      )
    )
    if (inherits(series_soft_metadata_result, "error")) {
      roster_error <- series_soft_metadata_result
    } else {
      assay_roster_result <- capture_acquisition_result(
        function() classify_series_soft_sample_assay_roster(
          series_soft_metadata_result$metadata, full_expected_gsm
        )
      )
      if (inherits(assay_roster_result, "error")) {
        roster_error <- assay_roster_result
      } else {
        assay_roster_report <- build_series_soft_assay_roster_report(
          assay_roster_result
        )
        roster_summary_detail <- assay_roster_result$detail
        log_message(
          "INFO", "Series SOFT eligible-expression roster: ",
          roster_summary_detail
        )
        if (!isTRUE(assay_roster_result$valid)) {
          roster_error <- simpleError(
            series_soft_assay_roster_error_message(assay_roster_result)
          )
        } else {
          stage1_population_facts <- derive_authoritative_population_facts(
            population_authority = "series_soft_membership",
            gse_id = gse_id,
            series_membership = soft_membership,
            metadata = series_soft_metadata_result$metadata,
            classification_result = assay_roster_result
          )
          expected_gsm <- assay_roster_result$eligible_expression_roster
          eligible_series_metadata <-
            subset_series_soft_metadata_by_roster(
              series_soft_metadata_result$metadata, expected_gsm
            )
          stage1_unit_bundle <- construct_authoritative_expression_unit_facts(
            population_facts = stage1_population_facts,
            gse_id = gse_id,
            metadata = eligible_series_metadata
          )
          stage1_expression_units <- stage1_unit_bundle$units
          eligible_platform_ids <- unique(
            assay_roster_result$audit$platform_id[
              assay_roster_result$audit$status ==
                "eligible_bulk_expression"
            ]
          )
          eligible_platform_ids <- eligible_platform_ids[
            !is.na(eligible_platform_ids) & nzchar(eligible_platform_ids)
          ]
          if (length(eligible_platform_ids) == 1L) {
            eligible_expression_platform_id <- eligible_platform_ids[[1L]]
          }
          full_order <- full_expected_gsm$occurrences$canonical_gsm
          full_order <- full_order[!is.na(full_order)]
          eligible_order <- expected_gsm$occurrences$canonical_gsm
          eligible_order <- eligible_order[!is.na(eligible_order)]
          eligible_roster_is_full <- identical(
            full_order, eligible_order
          )
          if (!eligible_roster_is_full) {
            write_tsv(
              series_soft_metadata_result$metadata,
              evidence_paths$series_soft_sample_metadata
            )
            write_tsv(
              build_expected_sample_coverage_report(
                series_soft_metadata_result$coverage_audit
              ),
              evidence_paths$series_soft_metadata_coverage
            )
          }
          write_tsv(
            assay_roster_report,
            evidence_paths$ncbi_expected_sample_coverage
          )
        }
      }
    }
  }

  route_observations <- new_route_observation(
    "PR02_PROBE", "PR-02", "PROBE",
    if (!is.null(roster_error)) "blocked" else if (
      isTRUE(ncbi_probe$available)
    ) "available" else "unavailable",
    if (!is.null(roster_error)) "assay_roster_unresolved" else ncbi_probe$status,
    paste0(
      "Validated-link observation: available=", isTRUE(ncbi_probe$available),
      "; status=", ncbi_probe$status
    )
  )
  route_evaluation_history <- empty_route_evaluation_history()
  initial_route_directive <- derive_route_source_evaluation_directive(
    gse_id, "rnaseq", "INITIAL", list(), list(), route_observations,
    empty_source_identity_records(), route_evaluation_history,
    route_source_ordering_context()
  )
  initial_route_directive_validation <-
    validate_route_source_evaluation_directive(
      initial_route_directive, gse_id, "rnaseq", "INITIAL", list(), list(),
      route_observations, empty_source_identity_records(),
      route_evaluation_history, route_source_ordering_context()
    )
  if (!isTRUE(initial_route_directive_validation$valid)) {
    stop("Initial Owner C route directive is invalid.")
  }
  route_evaluation_history <- append_route_evaluation_history(
    route_evaluation_history, initial_route_directive
  )
  ncbi_evaluation_authorized <- FALSE
  pr03_evaluation_authorized <- FALSE
  execute_route_source_evaluation_directive(
    initial_route_directive,
    list(
      EVALUATE_PR02 = function() {
        ncbi_evaluation_authorized <<- TRUE
        invisible(NULL)
      },
      EVALUATE_PR03 = function() {
        pr03_evaluation_authorized <<- TRUE
        invisible(NULL)
      }
    )
  )

  if (!is.null(roster_error)) {
    ncbi_result <- make_route_result(
      "blocked", "assay_roster_unresolved",
      conditionMessage(roster_error),
      coverage_audits = if (
        inherits(soft_membership, "list") &&
        !isTRUE(soft_membership$valid)
      ) {
        list(build_series_membership_failure_audit(soft_membership))
      } else {
        list()
      }
    )
  } else if (isTRUE(ncbi_evaluation_authorized)) {
    log_message(
      "INFO",
      "Using the authoritative eligible-expression roster for NCBI counts."
    )
    raw_count_url <- ncbi_probe$validation$raw_count_urls[[1L]]
    annotation_url <- ncbi_probe$validation$annotation_urls[[1L]]
    raw_count_path <- NA_character_
    series_metadata_objects <- Filter(
      is_geo_expression_object, gse_list
    )
    series_metadata_object <- if (
      eligible_roster_is_full && length(series_metadata_objects)
    ) {
      series_metadata_objects[[1L]]
    } else {
      NULL
    }
    log_message(
      "INFO",
      "Acquiring the standardized raw-count file before the coverage gate."
    )
    ncbi_route_attempted <- TRUE
    ncbi_result <- run_ncbi_expected_sample_gates(
      expected_gsm = expected_gsm,
      raw_count_url = raw_count_url,
      read_header_fn = function(url) {
        raw_count_path <<- download_network_file(
          url,
          file.path(dirs$source, ncbi_download_filename(url)),
          resource_role = "ncbi_geo_uniform_counts",
          logger_fn = network_log
        )
        read_ncbi_standardized_count_header(raw_count_path)
      },
      retrieve_ncbi_fn = function() {
        log_message(
          "INFO",
          "Acquiring NCBI annotation and constructing the preferred ",
          "uniformly computed RNA-seq count object from local files."
        )
        annotation_path <- download_network_file(
          annotation_url,
          file.path(
            dirs$source, ncbi_download_filename(annotation_url)
          ),
          resource_role = "ncbi_annotation",
          logger_fn = network_log
        )
        if (is.na(raw_count_path) || !file.exists(raw_count_path)) {
          stop(
            "The locally acquired raw-count file was not available for reuse."
          )
        }
        if (eligible_roster_is_full) {
          build_ncbi_rnaseq_data_from_local_files(
            raw_count_path, annotation_path, annotation_url,
            series_object = series_metadata_object
          )
        } else {
          build_ncbi_rnaseq_data_from_local_files(
            raw_count_path, annotation_path, annotation_url,
            series_soft_metadata = series_soft_metadata_result$metadata,
            expected_gsm = full_expected_gsm
          )
        }
      },
      extract_payload_fn = function(x) {
        extract_geo_payload(x, preferred_assay = "counts")
      },
      permitted_excluded_gsm = if (
        is.list(assay_roster_result) &&
        is.list(assay_roster_result$excluded_other_assay_roster)
      ) {
        assay_roster_result$excluded_other_assay_roster$canonical
      } else {
        character()
      }
    )
    if (length(ncbi_result$coverage_audits)) {
      write_tsv(
        combine_expected_sample_coverage_reports(
          ncbi_result$coverage_audits,
          additional_reports = list(assay_roster_report)
        ),
        evidence_paths$ncbi_expected_sample_coverage
      )
    }
    if (identical(ncbi_result$outcome, "rejected") &&
        identical(
          ncbi_result$status,
          "rejected_incomplete_authoritative_coverage"
        )) {
      ncbi_result$detail <- paste(
        ncbi_result$detail, roster_summary_detail
      )
      log_message(
        "WARNING", ncbi_result$detail,
        " Continuing to independently validate route 2."
      )
    }
  } else {
    ncbi_result <- make_route_result(
      "unavailable", ncbi_probe$status,
      "The direct link audit did not establish a unique NCBI count pair."
    )
  }

  fallback_from_incomplete_ncbi <-
    identical(ncbi_result$outcome, "rejected") &&
    identical(
      ncbi_result$status,
      "rejected_incomplete_authoritative_coverage"
    )

  accept_ncbi_route <- function(gate_result) {
    ncbi_payload <- gate_result$ncbi_payload
    eligible_columns <- expected_gsm$canonical
    ncbi_physical_headers <- colnames(ncbi_payload$expr)
    payload_columns <- toupper(trimws(colnames(ncbi_payload$expr)))
    eligible_positions <- match(eligible_columns, payload_columns)
    if (anyNA(eligible_positions) || anyDuplicated(eligible_positions)) {
      return(make_route_result(
        "blocked", "incomplete_expected_sample_coverage",
        "NCBI payload cannot be projected exactly to the in-scope GSM roster.",
        ncbi_object = gate_result$ncbi_object,
        ncbi_payload = ncbi_payload,
        coverage_audits = gate_result$coverage_audits
      ))
    }
    ncbi_payload$expr <- ncbi_payload$expr[, eligible_positions, drop = FALSE]
    colnames(ncbi_payload$expr) <- eligible_columns
    metadata_names <- gsub(
      "[^a-z0-9]", "", tolower(colnames(ncbi_payload$metadata))
    )
    metadata_accession_field <- which(metadata_names == "geoaccession")
    if (length(metadata_accession_field) != 1L) {
      return(make_route_result(
        "blocked", "identity_unresolved",
        "NCBI payload metadata lack one canonical GEO accession field.",
        coverage_audits = gate_result$coverage_audits
      ))
    }
    metadata_accession <- toupper(trimws(as.character(
      ncbi_payload$metadata[[metadata_accession_field]]
    )))
    metadata_positions <- match(eligible_columns, metadata_accession)
    if (anyNA(metadata_positions) || anyDuplicated(metadata_positions)) {
      return(make_route_result(
        "blocked", "identity_unresolved",
        "NCBI payload metadata cannot be projected to the in-scope GSM roster.",
        coverage_audits = gate_result$coverage_audits
      ))
    }
    ncbi_payload$metadata <- ncbi_payload$metadata[
      metadata_positions, , drop = FALSE
    ]
    rownames(ncbi_payload$metadata) <- eligible_columns
    ncbi_mapping_fact <- derive_validated_gsm_mapping_fact(
      colnames(ncbi_payload$expr), ncbi_payload$metadata,
      variant = "PR-02", authoritative_roster = eligible_columns,
      final_strict = TRUE
    )
    ncbi_parsed_candidate <- adapt_matrix_integrity_candidate(
      ncbi_payload$expr,
      source_identity = list(
        route = "PR-02", source = "ncbi_geo_uniform_counts",
        object_type = ncbi_payload$object_type,
        assay_name = ncbi_payload$assay_name
      ),
      source_table_schema = list(
        adapter = "PR-02-projected-count-matrix",
        expression_discovery = "eligible_positions_supplied",
        physical_header_source = "count_matrix_colnames"
      ),
      physical_headers = ncbi_physical_headers,
      expression_column_indices = eligible_positions,
      parser_evidence = list(
        adapter = "PR-02-projected-count-matrix",
        eligible_positions = eligible_positions,
        eligible_headers = eligible_columns,
        source_row_order = seq_len(nrow(ncbi_payload$expr)),
        coercion = "accepted_count_matrix_unchanged",
        all_nonfinite_filtering = "not_rerun",
        feature_relabeling = "not_rerun"
      )
    )
    ncbi_integrity_fact <- derive_matrix_integrity_fact(
      ncbi_parsed_candidate, ncbi_mapping_fact, "PR-02"
    )
    ncbi_scale_evidence_bundle <-
      assemble_expression_scale_evidence_bundle(
      scope_id = "PR-02:ncbi_geo_uniform_counts",
      source_type = "ncbi_geo_uniform_counts",
      source_identity = ncbi_integrity_fact$source_identity,
      technology = "rnaseq",
      context_text = "",
      authoritative_text = "NCBI raw counts generated with featureCounts",
      candidate_specific_authoritative = FALSE,
      sample_description_evidence = NULL,
      gsm_value_evidence = NULL
    )
    ncbi_scale_fact <- derive_expression_scale_fact(
      ncbi_integrity_fact, ncbi_scale_evidence_bundle
    )
    ncbi_scale_validation <- validate_expression_scale_fact(
      ncbi_scale_fact, ncbi_integrity_fact,
      ncbi_scale_evidence_bundle
    )
    if (!isTRUE(ncbi_scale_validation$valid)) {
      stop("PR-02 received an invalid scale fact.")
    }
    ncbi_candidate_assessment <- derive_candidate_local_assessment(
      candidate_identity = "ncbi_geo_uniform_counts",
      context_identity = "PR-02:ncbi_geo_uniform_counts", route = "PR-02",
      parsed_candidate = ncbi_parsed_candidate,
      mapping_fact = ncbi_mapping_fact,
      integrity_fact = ncbi_integrity_fact,
      scale_fact = ncbi_scale_fact,
      scale_evidence_bundle = ncbi_scale_evidence_bundle,
      route_evidence = list(
        mode = "raw_counts_minimum",
        source_identity = ncbi_integrity_fact$source_identity
      )
    )
    ncbi_assessment_validation <- validate_candidate_local_assessment(
      ncbi_candidate_assessment, "ncbi_geo_uniform_counts",
      "PR-02:ncbi_geo_uniform_counts", "PR-02", ncbi_parsed_candidate,
      ncbi_mapping_fact, ncbi_integrity_fact, ncbi_scale_fact,
      ncbi_scale_evidence_bundle,
      list(
        mode = "raw_counts_minimum",
        source_identity = ncbi_integrity_fact$source_identity
      )
    )
    if (!isTRUE(ncbi_assessment_validation$valid)) {
      stop("PR-02 received an invalid candidate-local assessment.")
    }
    ncbi_aggregate_evidence <- list(mode = "singleton_candidate_set")
    ncbi_member_assessments <- list(
      ncbi_geo_uniform_counts = ncbi_candidate_assessment
    )
    ncbi_aggregate_consistency_fact <- derive_aggregate_consistency_fact(
      "PR-02:ncbi-candidate-set", "candidate_set", "PR-02",
      ncbi_member_assessments, ncbi_aggregate_evidence
    )
    ncbi_aggregate_validation <- validate_aggregate_consistency_fact(
      ncbi_aggregate_consistency_fact, "PR-02:ncbi-candidate-set",
      "candidate_set", "PR-02", ncbi_member_assessments,
      ncbi_aggregate_evidence
    )
    if (!isTRUE(ncbi_aggregate_validation$valid)) {
      stop("PR-02 received an invalid aggregate-consistency fact.")
    }
    if (!identical(ncbi_aggregate_consistency_fact$outcome, "accepted")) {
      return(make_route_result(
        "blocked", "validation_failed",
        paste(ncbi_candidate_assessment$reasons, collapse = " | "),
        ncbi_object = gate_result$ncbi_object,
        ncbi_payload = ncbi_payload,
        coverage_audits = gate_result$coverage_audits,
        candidate_assessment = ncbi_candidate_assessment,
        aggregate_consistency_fact = ncbi_aggregate_consistency_fact
      ))
    }

    accepted_study_class <- study_class
    accepted_study_class$confidence <- "high"
    accepted_study_class$rnaseq_score <- max(
      accepted_study_class$rnaseq_score, 2L
    )
    existing_rnaseq_categories <- strsplit(
      accepted_study_class$rnaseq_categories, " \\| ", fixed = FALSE
    )[[1L]]
    existing_rnaseq_categories <- existing_rnaseq_categories[
      nzchar(existing_rnaseq_categories)
    ]
    accepted_study_class$rnaseq_categories <- paste(
      unique(c(existing_rnaseq_categories, "validated_ncbi_count_matrix")),
      collapse = " | "
    )
    accepted_study_class$evidence <- unique(c(
      accepted_study_class$evidence,
      "Retrieved NCBI matrix independently validates non-negative integer raw counts"
    ))
    ncbi_owner_a_binding <- "A::PR-02:ncbi_geo_uniform_counts"
    ncbi_owner_a_contexts <- list()
    ncbi_owner_a_contexts[[ncbi_owner_a_binding]] <-
      bind_owner_a_resolution_context(
        ncbi_owner_a_binding, ncbi_candidate_assessment,
        ncbi_parsed_candidate, ncbi_mapping_fact, ncbi_integrity_fact,
        ncbi_scale_fact, ncbi_scale_evidence_bundle,
        list(
          mode = "raw_counts_minimum",
          source_identity = ncbi_integrity_fact$source_identity
        )
      )
    ncbi_member_bindings <- c(
      ncbi_geo_uniform_counts = ncbi_owner_a_binding
    )
    ncbi_owner_b_binding <- "B::PR-02:ncbi-candidate-set"
    ncbi_owner_b_contexts <- list()
    ncbi_owner_b_contexts[[ncbi_owner_b_binding]] <-
      bind_owner_b_resolution_context(
        ncbi_owner_b_binding, ncbi_aggregate_consistency_fact,
        ncbi_member_bindings, ncbi_aggregate_evidence
      )
    ncbi_source_identity_records <- data.frame(
      selection_scope_id = "PR-02:ncbi-candidate-set",
      unit_ordinal = 1L, unit_id = NA_character_,
      member_identity = "ncbi_geo_uniform_counts",
      candidate_identity = "ncbi_geo_uniform_counts",
      source_url = raw_count_url, archive_member_path = NA_character_,
      source_sha256 = if (
        length(raw_count_path) == 1L && !is.na(raw_count_path) &&
          file.exists(raw_count_path)
      ) sha256_file_machine(raw_count_path) else NA_character_,
      inventory_provenance = "validated_ncbi_link_pair",
      stringsAsFactors = FALSE
    )
    make_route_result(
      "selected", "accepted", selected = TRUE,
      source = "ncbi_geo_uniform_counts",
      source_name = "NCBI GEO uniformly computed RNA-seq counts",
      expr = ncbi_payload$expr,
      sample_metadata = ncbi_payload$metadata,
      feature_annotation = ncbi_payload$annotation,
      platform_id = ncbi_payload$platform_id,
      object_type = ncbi_payload$object_type,
      assay_name = ncbi_payload$assay_name,
      ncbi_object = gate_result$ncbi_object,
      ncbi_payload = ncbi_payload,
      coverage_audits = gate_result$coverage_audits,
      study_class = accepted_study_class,
      mapping_fact = ncbi_mapping_fact,
      parsed_candidate = ncbi_parsed_candidate,
      integrity_fact = ncbi_integrity_fact,
      scale_evidence_bundle = ncbi_scale_evidence_bundle,
      scale_fact = ncbi_scale_fact,
      candidate_assessment = ncbi_candidate_assessment,
      aggregate_consistency_fact = ncbi_aggregate_consistency_fact,
      owner_a_resolution_contexts = ncbi_owner_a_contexts,
      owner_b_resolution_contexts = ncbi_owner_b_contexts,
      source_identity_records = ncbi_source_identity_records
    )
  }

  # Priority 2 callback retains the v0.5.0 scientific ranking, parsing and
  # validation rules. It returns the payload instead of assigning main locals.
  supplementary_route <- function() {
    lower_route_inputs <- prepare_lower_routes()
    ranked <- lower_route_inputs$ranked
    series_payload <- lower_route_inputs$series_payload
    supplementary_requires_eligible_roster <-
      isTRUE(fallback_from_incomplete_ncbi) ||
      !isTRUE(eligible_roster_is_full)
    supplementary_metadata <- if (
      isTRUE(supplementary_requires_eligible_roster)
    ) {
      eligible_series_metadata
    } else {
      series_payload$metadata
    }
    supplementary_metadata_source <- if (
      isTRUE(supplementary_requires_eligible_roster)
    ) {
      "eligible-expression Series SOFT GSM records"
    } else {
      "GEO Series Matrix"
    }
    if (is.null(supplementary_metadata) || !nrow(supplementary_metadata)) {
      return(make_route_result(
        "blocked", "metadata_unavailable",
        "RNA-seq supplementary tables cannot be validated without GEO sample metadata."
      ))
    }

    candidate_names <- if (nrow(ranked)) {
      ranked$file_name[ranked$supported_tabular]
    } else character()
    if (length(candidate_names) > MAX_SUPPLEMENTARY_CANDIDATES) {
      return(make_route_result(
        "blocked", "manual_review_required",
        paste0(
          "Found ", length(candidate_names),
          " plausible supplementary tables, exceeding the automatic-validation limit of ",
          MAX_SUPPLEMENTARY_CANDIDATES, ". Manual source review is required."
        )
      ))
    }

    if (length(stage1_expression_units) > 1L) {
      metadata_names <- gsub(
        "[^a-z0-9]", "", tolower(colnames(supplementary_metadata))
      )
      accession_field <- which(metadata_names == "geoaccession")
      if (length(accession_field) != 1L) {
        return(make_route_result(
          "blocked", "identity_unresolved",
          "Multi-unit source validation requires one authoritative GEO accession field."
        ))
      }
      metadata_gsm <- toupper(trimws(as.character(
        supplementary_metadata[[accession_field]]
      )))
      unit_metadata <- lapply(stage1_expression_units, function(unit) {
        rows <- match(unit$gsm_roster, metadata_gsm)
        if (anyNA(rows) || anyDuplicated(rows)) {
          stage1_stop_review(
            "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
            "Authoritative metadata cannot be projected exactly to an expression unit."
          )
        }
        supplementary_metadata[rows, , drop = FALSE]
      })
      unit_candidate_results <- lapply(
        stage1_expression_units, function(unit) list()
      )
      multi_reports <- list()
      downloaded_paths <- list()
      for (candidate in candidate_names) {
        log_message(
          "INFO", "Validating supplementary candidate against every unit: ",
          candidate
        )
        candidate_evidence <- bind_supplementary_candidate_evidence(
          candidate, study_class$processing_entries %||% character()
        )
        candidate_path <- capture_acquisition_result(
          function() download_supplementary_file(candidate)
        )
        if (inherits(candidate_path, "sop_geo_external_access_failure")) {
          return(make_route_result(
            "blocked", "EXTERNAL_ACCESS_FAILURE",
            conditionMessage(candidate_path)
          ))
        }
        if (!inherits(candidate_path, "error")) {
          downloaded_paths[[candidate]] <- candidate_path
        }
        for (unit_index in seq_along(stage1_expression_units)) {
          unit <- stage1_expression_units[[unit_index]]
          result <- if (inherits(candidate_path, "error")) {
            list(
              valid = FALSE, parsed = NULL, mapping = data.frame(),
              mapping_audit = data.frame(),
              report = data.frame(
                file_name = candidate, validation_status = "rejected",
                reason = conditionMessage(candidate_path),
                stringsAsFactors = FALSE
              )
            )
          } else {
            capture_acquisition_result(function() {
              validate_supplementary_candidate(
                candidate_path, unit_metadata[[unit_index]],
                authoritative_text = candidate_evidence$authoritative_text,
                candidate_specific_authoritative =
                  candidate_evidence$candidate_specific,
                candidate_evidence_detail = candidate_evidence$detail,
                scale_scope_id = paste0(
                  "PR-03-multi:", unit$unit_id, ":", candidate
                )
              )
            })
          }
          if (inherits(result, "error")) {
            result <- list(
              valid = FALSE, parsed = NULL, mapping = data.frame(),
              mapping_audit = data.frame(),
              report = data.frame(
                file_name = candidate, validation_status = "rejected",
                reason = conditionMessage(result), stringsAsFactors = FALSE
              )
            )
          }
          result$source_path <- if (!inherits(candidate_path, "error")) {
            candidate_path
          } else {
            NA_character_
          }
          result$source_url <- supp_inventory$url[
            match(candidate, supp_inventory$file_name)
          ][[1L]]
          result$source_sha256 <- if (
            !inherits(candidate_path, "error") && file.exists(candidate_path)
          ) sha256_file_machine(candidate_path) else NA_character_
          result$report$unit_id <- unit$unit_id
          result$report$candidate_evidence_status <- candidate_evidence$status
          result$report$candidate_evidence_role <- candidate_evidence$role
          result$report$metadata_roster_source <-
            "per-unit eligible-expression Series SOFT GSM records"
          unit_candidate_results[[unit_index]][[candidate]] <- result
          multi_reports[[length(multi_reports) + 1L]] <- result$report
          log_message(
            "INFO", "Per-unit supplementary validation: unit=", unit$unit_id,
            "; candidate=", candidate,
            "; status=", result$report$validation_status[[1L]],
            "; reason=", result$report$reason[[1L]]
          )
        }
      }
      if (length(multi_reports)) {
        report_fields <- unique(unlist(lapply(
          multi_reports, colnames
        ), use.names = FALSE))
        multi_reports <- lapply(multi_reports, function(report) {
          missing <- setdiff(report_fields, colnames(report))
          for (field in missing) report[[field]] <- NA
          report[, report_fields, drop = FALSE]
        })
        write_tsv(
          do.call(rbind, multi_reports),
          evidence_paths$supplementary_validation
        )
      }
      selected_units <- vector("list", length(stage1_expression_units))
      selected_names <- character(length(stage1_expression_units))
      unit_aggregate_facts <- vector("list", length(stage1_expression_units))
      unit_selections <- vector("list", length(stage1_expression_units))
      for (unit_index in seq_along(stage1_expression_units)) {
        selection <- select_unique_validated_supplementary(
          unit_candidate_results[[unit_index]],
          candidate_scores = stats::setNames(
            ranked$score, ranked$file_name
          )
        )
        if (!identical(selection$status, "accepted")) {
          detail <- if (identical(selection$status, "ambiguous")) {
            paste0(
              "Expression unit ",
              stage1_expression_units[[unit_index]]$unit_id,
              " has multiple non-equivalent complete author sources."
            )
          } else {
            paste0(
              "Expression unit ",
              stage1_expression_units[[unit_index]]$unit_id,
              " has no validated complete PR-03 source."
            )
          }
          return(make_route_result(
            "blocked", "NO_VALIDATED_EXPRESSION_SOURCE", detail
          ))
        }
        unit_selections[[unit_index]] <- selection
        unit_aggregate_facts[[unit_index]] <-
          selection$aggregate_consistency_fact
      }
      invariant_results <- lapply(seq_along(unit_selections), function(index) {
        admissible <- unit_selections[[index]]$all_valid_candidates
        unit_candidate_results[[index]][admissible]
      })
      substitution_scale_ids <- lapply(invariant_results, function(results) {
        vapply(results, function(result) {
          validation <- validate_expression_scale_fact(
            result$scale_fact, result$integrity_fact,
            result$scale_evidence_bundle
          )
          if (!isTRUE(validation$valid)) {
            stop("Multi-unit route received an invalid scale fact.")
          }
          as.character(result$scale_fact$scale_id %||% NA_character_)
        }, character(1))
      })
      substitution_mapping_gsm <- lapply(
        invariant_results, function(results) lapply(results, function(result) {
          as.character(result$mapping$geo_accession)
        })
      )
      substitution_invariant <- vapply(seq_along(invariant_results), function(index) {
        scales <- substitution_scale_ids[[index]]
        mappings <- substitution_mapping_gsm[[index]]
        !anyNA(scales) && length(unique(scales)) == 1L &&
          all(vapply(mappings, identical, logical(1), mappings[[1L]]))
      }, logical(1))
      if (!all(substitution_invariant)) {
        stop(
          "Owner B substitution invariant failed before PR-03 representative selection."
        )
      }
      unit_scale_ids <- vapply(
        substitution_scale_ids, `[[`, character(1), 1L
      )
      names(unit_scale_ids) <- vapply(
        stage1_expression_units, `[[`, character(1), "unit_id"
      )
      scale_ready <- !anyNA(unit_scale_ids) && all(nzchar(unit_scale_ids)) &&
        length(unique(unit_scale_ids)) == 1L
      invariant_representatives <- lapply(
        invariant_results, `[[`, 1L
      )
      global_headers <- if (scale_ready) unlist(lapply(
        invariant_representatives,
        function(result) colnames(result$parsed$expr)
      ), use.names = FALSE) else character()
      global_mapping_fact <- if (scale_ready) {
        derive_validated_gsm_mapping_fact(
          global_headers, supplementary_metadata,
          variant = "PR-03-multi-GSE-wide",
          authoritative_roster = expected_gsm$canonical,
          validated_scale_id = unique(unit_scale_ids)[[1L]],
          source_scale_ids = unit_scale_ids,
          final_strict = TRUE
        )
      } else NULL
      global_projection <- if (is.list(global_mapping_fact)) {
        global_mapping_fact$identity_projection_mapping
      } else {
        data.frame(gsm = character(), identity_method = character(),
                   stringsAsFactors = FALSE)
      }
      gse_member_assessments <- list()
      unit_member_identities <- vector(
        "list", length(stage1_expression_units)
      )
      names(unit_member_identities) <- names(unit_scale_ids)
      for (unit_index in seq_along(stage1_expression_units)) {
        unit_id <- stage1_expression_units[[unit_index]]$unit_id
        admissible <- unit_aggregate_facts[[unit_index]][[
          "admissible_member_sets"
        ]][[1L]]
        aggregate_ids <- paste(unit_id, admissible, sep = "::")
        unit_member_identities[[unit_id]] <- aggregate_ids
        for (member_index in seq_along(admissible)) {
          gse_member_assessments[[aggregate_ids[[member_index]]]] <-
            unit_candidate_results[[unit_index]][[
              admissible[[member_index]]
            ]]$candidate_assessment
        }
      }
      unit_rosters <- stats::setNames(lapply(
        stage1_expression_units, `[[`, "gsm_roster"
      ), names(unit_scale_ids))
      local_mapping_gsm <- stats::setNames(lapply(
        substitution_mapping_gsm, `[[`, 1L
      ), names(unit_scale_ids))
      gse_aggregate_evidence <- list(
        mode = "multi_unit_gse",
        unit_member_identities = unit_member_identities,
        unit_scale_ids = unit_scale_ids,
        authoritative_roster = expected_gsm$canonical,
        unit_rosters = unit_rosters,
        global_mapping = global_projection[, c(
          "gsm", "identity_method"
        ), drop = FALSE],
        local_mapping_gsm = local_mapping_gsm
      )
      gse_aggregate_consistency_fact <- derive_aggregate_consistency_fact(
        paste0("PR-03-multi:", gse_id), "gse", "PR-03",
        gse_member_assessments, gse_aggregate_evidence
      )
      gse_aggregate_validation <- validate_aggregate_consistency_fact(
        gse_aggregate_consistency_fact, paste0("PR-03-multi:", gse_id),
        "gse", "PR-03", gse_member_assessments,
        gse_aggregate_evidence
      )
      if (!isTRUE(gse_aggregate_validation$valid)) {
        stop("Multi-unit route received an invalid aggregate-consistency fact.")
      }
      if (identical(
        gse_aggregate_consistency_fact$outcome, "scale_unresolved"
      )) {
        return(make_route_result(
          "blocked", "scale_unresolved",
          gse_aggregate_consistency_fact$reasons[[1L]],
          aggregate_consistency_fact = gse_aggregate_consistency_fact
        ))
      }
      if (identical(
        gse_aggregate_consistency_fact$outcome,
        "CANONICAL_GSM_BIJECTION_UNRESOLVED"
      )) {
        stage1_stop_review(
          "CANONICAL_GSM_BIJECTION_UNRESOLVED",
          gse_aggregate_consistency_fact$reasons[[1L]]
        )
      }
      if (identical(
        gse_aggregate_consistency_fact$outcome,
        "CONFLICTING_CANONICAL_GSM_BIJECTIONS"
      )) {
        stage1_stop_review(
          "CONFLICTING_CANONICAL_GSM_BIJECTIONS",
          gse_aggregate_consistency_fact$reasons[[1L]]
        )
      }
      if (!identical(gse_aggregate_consistency_fact$outcome, "accepted")) {
        stop("Multi-unit aggregate-consistency outcome is invalid.")
      }
      multi_owner_c_bindings <- build_multi_supplementary_owner_c_bindings(
        unit_candidate_results, unit_selections, stage1_expression_units,
        gse_aggregate_consistency_fact, gse_aggregate_evidence,
        supp_inventory
      )
      multi_owner_c_provisional <- make_route_result(
        "selected", "accepted", selected = TRUE,
        owner_a_resolution_contexts = multi_owner_c_bindings$owner_a_contexts,
        owner_b_resolution_contexts = multi_owner_c_bindings$owner_b_contexts,
        source_identity_records = multi_owner_c_bindings$source_identity_records
      )
      multi_owner_c_provisional <- finalize_owner_c_route(
        multi_owner_c_provisional, "POST_PR03", "PR-03"
      )
      selected_source_rows <-
        multi_owner_c_provisional$route_source_resolution_fact$selected_sources
      for (unit_index in seq_along(stage1_expression_units)) {
        unit <- stage1_expression_units[[unit_index]]
        selection_scope <- paste0("PR-03:expression-unit:", unit$unit_id)
        selected_member <- selected_source_rows$member_identity[
          selected_source_rows$selection_scope_id == selection_scope
        ]
        if (length(selected_member) != 1L) {
          stop("Owner C did not select exactly one source for each unit.")
        }
        selected_names[[unit_index]] <- selected_member[[1L]]
        selected <- unit_candidate_results[[unit_index]][[
          selected_member[[1L]]
        ]]
        selected$duplicate_source_names <-
          unit_selections[[unit_index]]$all_valid_candidates
        selected_units[[unit_index]] <- selected
      }
      global_candidates <- attr(
        global_projection, "identity_projection_candidates"
      ) %||% data.frame()
      global_equivalents <- attr(
        global_projection, "identity_equivalent_alternatives"
      ) %||% data.frame()
      for (unit_index in seq_along(selected_units)) {
        unit_mapping_view <- stage1_subset_sample_mapping(
          global_mapping_fact,
          stage1_expression_units[[unit_index]]$gsm_roster
        )
        unit_projection <- unit_mapping_view$identity_projection_mapping
        selected_units[[unit_index]]$identity_projection_mapping <-
          unit_projection
        selected_units[[unit_index]]$identity_projection_candidates <-
          global_candidates
        selected_units[[unit_index]]$identity_equivalent_alternatives <-
          global_equivalents
        selected_units[[unit_index]]$gse_mapping_fact <- global_mapping_fact
      }
      write_supplementary_inventory_report(unique(selected_names))
      return(make_route_result(
        "selected", "accepted", selected = TRUE,
        source = "validated_supplementary_table",
        source_name = paste(selected_names, collapse = ";"),
        expr = selected_units[[1L]]$parsed$expr,
        sample_metadata = unit_metadata[[1L]],
        feature_annotation = selected_units[[1L]]$parsed$annotation,
        platform_id = eligible_expression_platform_id,
        object_type = "multi_unit_data_frames",
        assay_name = "author_supplied_expression_units",
        scale_authoritative_text = paste(vapply(
          selected_units, `[[`, character(1), "scale_authoritative_text"
        ), collapse = " | "),
        scale_candidate_specific = TRUE,
        validated_scale_id = unique(unit_scale_ids)[[1L]],
        mapping_fact = selected_units[[1L]]$mapping_fact,
        parsed_candidate = selected_units[[1L]]$parsed$parsed_candidate,
        integrity_fact = selected_units[[1L]]$integrity_fact,
        scale_evidence_bundle =
          selected_units[[1L]]$scale_evidence_bundle,
        scale_fact = selected_units[[1L]]$scale_fact,
        candidate_assessment =
          selected_units[[1L]]$candidate_assessment,
        aggregate_consistency_fact =
          gse_aggregate_consistency_fact,
        owner_a_resolution_contexts = multi_owner_c_bindings$owner_a_contexts,
        owner_b_resolution_contexts = multi_owner_c_bindings$owner_b_contexts,
        source_identity_records =
          multi_owner_c_bindings$source_identity_records,
        route_source_resolution_fact =
          multi_owner_c_provisional$route_source_resolution_fact,
        multi_unit_payload = Map(
          function(unit, metadata, result, source_name) {
            c(unit, list(
              metadata = metadata, result = result,
              source_name = source_name, route_id = "PR-03",
              source_id = "validated_author_source"
            ))
          },
          stage1_expression_units, unit_metadata, selected_units,
          selected_names
        )
      ))
    }

    candidate_results <- list()
    if (length(candidate_names)) {
      for (candidate in candidate_names) {
        log_message("INFO", "Validating supplementary candidate: ", candidate)
        candidate_evidence <- bind_supplementary_candidate_evidence(
          candidate, study_class$processing_entries %||% character()
        )
        candidate_path <- capture_acquisition_result(
          function() download_supplementary_file(candidate)
        )
        if (inherits(
          candidate_path, "sop_geo_external_access_failure"
        )) {
          detail <- conditionMessage(candidate_path)
          return(make_route_result(
            "blocked", "EXTERNAL_ACCESS_FAILURE", detail
          ))
        }
        if (inherits(candidate_path, "error")) {
          candidate_results[[candidate]] <- list(
            valid = FALSE, parsed = NULL, mapping_audit = data.frame(),
            report = data.frame(
              file_name = candidate, validation_status = "rejected",
              reason = conditionMessage(candidate_path), n_features = NA_integer_,
              n_samples = NA_integer_, matched_samples = NA_integer_,
              unique_metadata_rows = NA_integer_, expression_scale = NA_character_,
              scale_confidence = NA_character_, metadata_mapping_status = NA_character_,
              metadata_mapping_field = NA_character_,
              metadata_mapping_projection = NA_character_,
              candidate_evidence_detail = candidate_evidence$detail,
              stringsAsFactors = FALSE
            )
          )
        } else {
          candidate_results[[candidate]] <- validate_supplementary_candidate(
            candidate_path,
            supplementary_metadata,
            authoritative_text = candidate_evidence$authoritative_text,
            candidate_specific_authoritative =
              candidate_evidence$candidate_specific,
            candidate_evidence_detail = candidate_evidence$detail,
            expected_gsm = if (
              isTRUE(supplementary_requires_eligible_roster)
            ) expected_gsm else NULL,
            coverage_detail = paste0(
              "Candidate=", candidate,
              "; metadata_roster_source=", supplementary_metadata_source
            )
          )
          candidate_results[[candidate]]$source_path <- candidate_path
          candidate_results[[candidate]]$source_url <- supp_inventory$url[
            match(candidate, supp_inventory$file_name)
          ][[1L]]
          candidate_results[[candidate]]$source_sha256 <-
            sha256_file_machine(candidate_path)
          candidate_results[[candidate]]$report$candidate_evidence_status <-
            candidate_evidence$status
          candidate_results[[candidate]]$report$candidate_evidence_role <-
            candidate_evidence$role
          candidate_results[[candidate]]$report$metadata_roster_source <-
            supplementary_metadata_source
          candidate_coverage <-
            candidate_results[[candidate]]$coverage_audit %||% NULL
          if (is.list(candidate_coverage)) {
            candidate_results[[candidate]]$report$authoritative_coverage_status <-
              candidate_coverage$summary$status
            candidate_results[[candidate]]$report$authoritative_expected_samples <-
              candidate_coverage$summary$n_expected
            candidate_results[[candidate]]$report$authoritative_observed_samples <-
              candidate_coverage$summary$n_observed
            candidate_results[[candidate]]$report$authoritative_matched_samples <-
              candidate_coverage$summary$n_matched
          }
        }
      }
    }

    if (length(candidate_results)) {
      candidate_reports <- lapply(candidate_results, `[[`, "report")
      candidate_report_fields <- unique(unlist(
        lapply(candidate_reports, colnames), use.names = FALSE
      ))
      candidate_reports <- lapply(candidate_reports, function(report) {
        missing_fields <- setdiff(candidate_report_fields, colnames(report))
        for (field in missing_fields) report[[field]] <- NA
        report[, candidate_report_fields, drop = FALSE]
      })
      candidate_report <- do.call(rbind, candidate_reports)
      rownames(candidate_report) <- NULL
      write_tsv(
        candidate_report,
        evidence_paths$supplementary_validation
      )
      candidate_coverage_audits <- lapply(
        candidate_results,
        function(x) x$coverage_audit %||% NULL
      )
      candidate_coverage_audits <- Filter(
        Negate(is.null), candidate_coverage_audits
      )
      if (length(candidate_coverage_audits)) {
        write_tsv(
          combine_expected_sample_coverage_reports(
            candidate_coverage_audits
          ),
          evidence_paths$supplementary_expected_sample_coverage
        )
      }
      candidate_mapping_audits <- lapply(
        candidate_results,
        function(x) x$mapping_audit %||% data.frame()
      )
      candidate_mapping_audits <- candidate_mapping_audits[vapply(
        candidate_mapping_audits,
        function(x) is.data.frame(x) && nrow(x) > 0L,
        logical(1)
      )]
      if (length(candidate_mapping_audits)) {
        combined_mapping_audit <- do.call(rbind, candidate_mapping_audits)
        rownames(combined_mapping_audit) <- NULL
        supplementary_metadata_field_audit_path <<- file.path(
          dirs$reports,
          paste0(gse_id, "_supplementary_metadata_field_audit.tsv")
        )
        write_tsv(
          combined_mapping_audit, supplementary_metadata_field_audit_path
        )
      }
    }

    candidate_selection <- select_unique_validated_supplementary(
      candidate_results,
      candidate_scores = stats::setNames(ranked$score, ranked$file_name)
    )
    valid_candidates <- candidate_selection$valid_candidates

    if (identical(candidate_selection$status, "ambiguous")) {
      return(make_route_result(
        "blocked", "ambiguous",
        paste0(
          "Multiple supplementary expression matrices passed validation: ",
          paste(valid_candidates, collapse = ", "),
          ". This pipeline will not guess which biological scale should be primary."
        ),
        aggregate_consistency_fact =
          candidate_selection$aggregate_consistency_fact
      ))
    } else if (identical(candidate_selection$status, "accepted")) {
      owner_c_bindings <- build_supplementary_owner_c_bindings(
        candidate_results,
        candidate_selection$aggregate_consistency_fact,
        candidate_selection$aggregate_evidence,
        "PR-03:supplementary-candidate-set", "candidate_set",
        inventory = supp_inventory
      )
      owner_c_provisional <- make_route_result(
        "selected", "accepted", selected = TRUE,
        owner_a_resolution_contexts = owner_c_bindings$owner_a_contexts,
        owner_b_resolution_contexts = owner_c_bindings$owner_b_contexts,
        source_identity_records = owner_c_bindings$source_identity_records
      )
      owner_c_provisional <- finalize_owner_c_route(
        owner_c_provisional, "POST_PR03", "PR-03"
      )
      candidate <- owner_c_provisional$route_source_resolution_fact$
        selected_sources$member_identity[[1L]]
      parsed <- candidate_results[[candidate]]$parsed
      write_supplementary_inventory_report(candidate)
      log_message("INFO", "Selected uniquely validated supplementary expression file: ", candidate)
      return(make_route_result(
        "selected", "accepted", selected = TRUE,
        source = "validated_supplementary_table", source_name = candidate,
        expr = parsed$expr, sample_metadata = supplementary_metadata,
        feature_annotation = parsed$annotation,
        platform_id = if (!is.null(series_payload)) {
          series_payload$platform_id
        } else {
          eligible_expression_platform_id
        },
        object_type = "data.frame", assay_name = "author_supplied_expression",
        scale_authoritative_text =
          candidate_results[[candidate]]$scale_authoritative_text,
        scale_candidate_specific =
          candidate_results[[candidate]]$scale_candidate_specific,
        validated_scale_id =
          candidate_results[[candidate]]$validated_scale_id,
        mapping_fact = candidate_results[[candidate]]$mapping_fact,
        parsed_candidate = parsed$parsed_candidate,
        integrity_fact = candidate_results[[candidate]]$integrity_fact,
        scale_evidence_bundle =
          candidate_results[[candidate]]$scale_evidence_bundle,
        scale_fact = candidate_results[[candidate]]$scale_fact,
        candidate_assessment =
          candidate_results[[candidate]]$candidate_assessment,
        aggregate_consistency_fact =
          candidate_selection$aggregate_consistency_fact,
        owner_a_resolution_contexts = owner_c_bindings$owner_a_contexts,
        owner_b_resolution_contexts = owner_c_bindings$owner_b_contexts,
        source_identity_records = owner_c_bindings$source_identity_records,
        route_source_resolution_fact =
          owner_c_provisional$route_source_resolution_fact,
        identity_projection_mapping =
          candidate_results[[candidate]]$identity_projection_mapping,
        identity_projection_candidates =
          candidate_results[[candidate]]$identity_projection_candidates,
        identity_equivalent_alternatives =
          candidate_results[[candidate]]$identity_equivalent_alternatives
      ))
    }
    make_route_result(
      "unavailable", "not_available",
      "No unique supplementary expression table passed validation.",
      aggregate_consistency_fact =
        candidate_selection$aggregate_consistency_fact
    )
  }

  finalize_owner_c_route <- function(result, phase, route) {
    evidence_outcome <- if (identical(result$outcome, "selected")) {
      "accepted"
    } else if (identical(result$outcome, "blocked")) {
      "blocked"
    } else if (identical(result$outcome, "rejected")) {
      "rejected"
    } else {
      "unavailable"
    }
    observation_id <- paste(route, phase, nrow(route_observations) + 1L,
                            sep = "::")
    route_observations <<- rbind(
      route_observations,
      new_route_observation(
        observation_id, route, "VALIDATION", evidence_outcome,
        result$status, result$detail
      )
    )
    owner_a_contexts <- result$owner_a_resolution_contexts %||% list()
    owner_b_contexts <- result$owner_b_resolution_contexts %||% list()
    source_records <- result$source_identity_records
    if (!is.data.frame(source_records)) {
      source_records <- empty_source_identity_records()
    }
    final_directive <- derive_route_source_evaluation_directive(
      gse_id, "rnaseq", phase, owner_a_contexts, owner_b_contexts,
      route_observations, source_records, route_evaluation_history,
      route_source_ordering_context()
    )
    final_directive_validation <- validate_route_source_evaluation_directive(
      final_directive, gse_id, "rnaseq", phase, owner_a_contexts,
      owner_b_contexts, route_observations, source_records,
      route_evaluation_history, route_source_ordering_context()
    )
    if (!isTRUE(final_directive_validation$valid) ||
        !identical(final_directive$action, "FINALIZE")) {
      stop("Owner C did not authorize final route/source resolution.")
    }
    route_evaluation_history <<- append_route_evaluation_history(
      route_evaluation_history, final_directive
    )
    execute_route_source_evaluation_directive(final_directive, list())
    fact <- derive_route_source_resolution_fact(
      gse_id, "rnaseq", phase, owner_a_contexts, owner_b_contexts,
      route_observations, source_records, route_evaluation_history,
      route_source_ordering_context()
    )
    validation <- validate_route_source_resolution_fact(
      fact, gse_id, "rnaseq", phase, owner_a_contexts, owner_b_contexts,
      route_observations, source_records, route_evaluation_history,
      route_source_ordering_context()
    )
    if (!isTRUE(validation$valid)) {
      stop("Final Owner C route/source fact is invalid.")
    }
    if (identical(result$outcome, "selected") &&
        !identical(fact$selected_route, route)) {
      stop("Owner C selected route does not match its upstream payload adapter.")
    }
    result$route_source_resolution_fact <- fact
    result
  }

  if (identical(ncbi_result$outcome, "blocked")) {
    write_blocked_rnaseq_failure(
      ncbi_result$status, ncbi_result$detail, evidence_paths,
      coverage_audits = ncbi_result$coverage_audits,
      additional_coverage_reports = if (nrow(assay_roster_report)) {
        list(assay_roster_report)
      } else {
        list()
      },
      write_tsv_fn = write_tsv,
      ncbi_available = ncbi_probe$available,
      ncbi_attempted = ncbi_route_attempted,
      supplementary_available = length(supp_names) > 0L,
      series_matrix_available = !is.null(primary_geo_object)
    )
    route_result <- finalize_owner_c_route(ncbi_result, "POST_PR02", "PR-02")
  } else if (identical(ncbi_result$outcome, "available")) {
    route_result <- capture_acquisition_result(
      function() accept_ncbi_route(ncbi_result)
    )
    if (inherits(route_result, "error")) {
      route_result <- make_route_result(
        "blocked", "validation_failed", conditionMessage(route_result),
        ncbi_object = ncbi_result$ncbi_object,
        ncbi_payload = ncbi_result$ncbi_payload,
        coverage_audits = ncbi_result$coverage_audits
      )
    }
    if (identical(route_result$outcome, "blocked")) {
      write_blocked_rnaseq_failure(
        route_result$status, route_result$detail, evidence_paths,
        coverage_audits = route_result$coverage_audits,
        additional_coverage_reports = if (nrow(assay_roster_report)) {
          list(assay_roster_report)
        } else {
          list()
        },
        write_tsv_fn = write_tsv,
        ncbi_available = TRUE, ncbi_attempted = TRUE,
        supplementary_available = length(supp_names) > 0L,
        series_matrix_available = !is.null(primary_geo_object)
      )
    }
    route_result <- finalize_owner_c_route(
      route_result, "POST_PR02", "PR-02"
    )
  } else {
    if (!identical(ncbi_result$outcome, "unavailable") &&
        !isTRUE(fallback_from_incomplete_ncbi)) {
      stop("RNA-seq routing received an invalid NCBI route outcome.")
    }
    if (isTRUE(fallback_from_incomplete_ncbi)) {
      route_observations <- rbind(
        route_observations,
        new_route_observation(
          "PR02_NARROW_REJECTION", "PR-02", "VALIDATION", "rejected",
          ncbi_result$status, ncbi_result$detail
        )
      )
      fallback_directive <- derive_route_source_evaluation_directive(
        gse_id, "rnaseq", "POST_PR02", list(), list(),
        route_observations, empty_source_identity_records(),
        route_evaluation_history, route_source_ordering_context()
      )
      fallback_validation <- validate_route_source_evaluation_directive(
        fallback_directive, gse_id, "rnaseq", "POST_PR02", list(), list(),
        route_observations, empty_source_identity_records(),
        route_evaluation_history, route_source_ordering_context()
      )
      if (!isTRUE(fallback_validation$valid)) {
        stop("Narrow-fallback Owner C directive is invalid.")
      }
      route_evaluation_history <- append_route_evaluation_history(
        route_evaluation_history, fallback_directive
      )
      execute_route_source_evaluation_directive(
        fallback_directive,
        list(EVALUATE_PR03 = function() {
          pr03_evaluation_authorized <<- TRUE
          invisible(NULL)
        })
      )
    }
    if (!isTRUE(pr03_evaluation_authorized)) {
      stop("PR-03 mechanics were not authorized by Owner C.")
    }
    route_result <- capture_acquisition_result(supplementary_route)
    if (inherits(route_result, "error")) {
      route_result <- make_route_result(
        "blocked", "supplementary_route_failed",
        conditionMessage(route_result)
      )
    }
    if (!identical(route_result$outcome, "selected") &&
        !identical(route_result$outcome, "blocked")) {
      forbidden_detail <- paste0(
        "No validated PR-02 or PR-03 expression source covers the complete ",
        "RNA-seq unit. GEO Series Matrix expression was rejected by Stage 1."
      )
      route_result <- make_route_result(
        "blocked", "NO_VALIDATED_EXPRESSION_SOURCE", forbidden_detail
      )
    }
    if (is.null(route_result$route_source_resolution_fact)) {
      route_result <- finalize_owner_c_route(
        route_result, "POST_PR03", "PR-03"
      )
    }
  }
  if (identical(route_result$outcome, "blocked")) {
    write_source_decision_report(
      route_result$route_source_resolution_fact
    )
    if (identical(route_result$status, "EXTERNAL_ACCESS_FAILURE")) {
      # Re-raise the blocked route as the existing external-access condition so
      # the recorded terminal mapping stays FAILED/EXTERNAL_ACCESS instead of a
      # generic pipeline error. The original detail is preserved verbatim.
      stop(new_network_access_condition(
        "required_ncbi_resource",
        list(
          network_failure = TRUE, resource_absent = FALSE, retryable = FALSE,
          http_status = NA_integer_, url = NA_character_
        ),
        route_result$detail
      ))
    }
    reason_code <- if (identical(
      route_result$status, "NO_VALIDATED_EXPRESSION_SOURCE"
    )) route_result$status else "NO_VALIDATED_EXPRESSION_SOURCE"
    stop(new_stage1_review_condition(
      reason_code, route_result$detail,
      provenance_reason = if (!is.null(primary_geo_object)) {
        "RNASEQ_SERIES_MATRIX_FORBIDDEN"
      } else {
        NA_character_
      }
    ))
  }
  if (!isTRUE(route_result$selected)) {
    stop("RNA-seq routing did not return one selected source.")
  }
}

expr <- route_result$expr
sample_metadata <- route_result$sample_metadata
feature_annotation <- route_result$feature_annotation
platform_id <- route_result$platform_id
selected_source <- route_result$source
selected_source_name <- route_result$source_name
selected_object_type <- route_result$object_type
selected_assay_name <- route_result$assay_name
selected_scale_authoritative_text <-
  route_result$scale_authoritative_text %||% ""
selected_scale_candidate_specific <-
  isTRUE(route_result$scale_candidate_specific)
selected_validated_scale_id <-
  route_result$validated_scale_id %||% NA_character_
selected_parsed_candidate <- route_result$parsed_candidate
matrix_integrity_fact <- route_result$integrity_fact
route_candidate_assessment <- route_result$candidate_assessment
route_aggregate_consistency <- route_result$aggregate_consistency_fact
route_source_resolution_fact <- route_result$route_source_resolution_fact
stage1_multi_unit_payload <- route_result$multi_unit_payload %||% list()
if (!is.null(route_result$study_class)) {
  study_class <- route_result$study_class
}

write_source_decision_report(route_source_resolution_fact)

failure_context$technology <- study_class$technology
failure_context$selected_source_type <- selected_source
failure_context$selected_source_name <- selected_source_name
failure_context$owner_a_fact <- route_candidate_assessment
failure_context$owner_b_fact <- route_aggregate_consistency
failure_context$owner_c_fact <- route_source_resolution_fact

if (is.null(expr) || !nrow(expr) || !ncol(expr)) stop("No usable expression matrix was produced.")
if (is.null(rownames(expr))) rownames(expr) <- paste0("feature_", seq_len(nrow(expr)))
if (is.null(colnames(expr))) stop("Expression matrix has no sample column names.")
if (anyDuplicated(colnames(expr))) stop("Expression matrix contains duplicate sample column names.")

log_stage("Verifying sample mapping...")

# ============================================================================
# SECTION 8. STRICT SAMPLE MAPPING AND OUTPUT LABELING
# ============================================================================
#
# PURPOSE
#   Prove that expression columns and GEO metadata describe the same complete
#   sample set before readable output labels are assigned.
#
# COMPLETE BIJECTION
#   The mapping passes only when:
#   - expression and metadata contain the same number of samples;
#   - every expression column maps to exactly one metadata row;
#   - no metadata row is used twice; and
#   - no expected metadata row is missing.
#
# MATCHING RULES
#   Canonical GSM IDs and exact metadata identities are preferred. If they do
#   not form a complete mapping, one eligible metadata field may be used only
#   when its values are complete, unique and exact for the entire study.
#   Positional matching, partial matching, fuzzy matching and mixed-field
#   repair are prohibited.
#
# WHY THIS PRECEDES TITLES
#   A metadata title is author-provided descriptive text. It becomes a readable
#   output label only after identity has been independently established. Titles
#   are never interpreted as group assignments.
#
# OUTPUT LABELS
#   Unique non-empty titles are used when available. Missing titles fall back
#   to GSM/source identifiers. Duplicate titles receive a bracketed stable
#   identifier, and rare title/identifier collisions are resolved
#   deterministically without changing sample order.
#
# OUTPUTS / SAFE STOP
#   This section creates the mapping table, bijection report, optional fallback-
#   field audit and output-label method. Any unmatched, duplicated, missing or
#   conflicting sample identity stops the workflow before expression files are
#   written.
# ----------------------------------------------------------------------------
if (is.null(sample_metadata) || !nrow(sample_metadata)) {
  stop("Sample metadata are required; expression-only output is not permitted by this SOP.")
}
sample_mapping_fact <- route_result$mapping_fact
if (is.null(sample_mapping_fact)) {
  sample_mapping_fact <- derive_validated_gsm_mapping_fact(
    colnames(expr), sample_metadata,
    variant = if (identical(selected_source, "series_matrix")) {
      "PR-01"
    } else if (identical(selected_source, "ncbi_geo_uniform_counts")) {
      "PR-02"
    } else {
      "PR-03"
    },
    authoritative_roster = if (
      exists("stage1_population_facts", inherits = FALSE) &&
      is.list(stage1_population_facts)
    ) {
      stage1_population_facts$in_scope_roster
    } else {
      NULL
    },
    validated_scale_id = selected_validated_scale_id,
    source_scale_ids = selected_validated_scale_id,
    final_strict = TRUE
  )
}
mapping_fact_validation <- validate_validated_gsm_mapping_fact(
  sample_mapping_fact
)
if (!isTRUE(mapping_fact_validation$valid)) {
  stop("Final orchestration received a malformed validated GSM mapping fact.")
}
matrix_integrity_validation <- validate_matrix_integrity_fact(
  matrix_integrity_fact, sample_mapping_fact
)
if (!isTRUE(matrix_integrity_validation$valid) ||
    !identical(matrix_integrity_fact$matrix, expr)) {
  stop("Final orchestration received a stale matrix integrity fact.")
}
sample_mapping <- sample_mapping_fact$mapping
if (!identical(
  as.character(sample_mapping$expression_column), as.character(colnames(expr))
)) {
  stop("Final mapping fact does not correspond exactly to the selected matrix.")
}
metadata_field_mapping_audit <- attr(sample_mapping, "metadata_field_audit")
metadata_field_mapping_status <- attr(
  sample_mapping, "metadata_field_mapping_status"
) %||% "not_recorded"
metadata_field_mapping_used <- attr(
  sample_mapping, "metadata_field_used"
) %||% "Not used"
metadata_field_mapping_audit_path <- NA_character_
if (is.data.frame(metadata_field_mapping_audit) &&
    nrow(metadata_field_mapping_audit)) {
  metadata_field_mapping_audit_path <- file.path(
    dirs$reports, paste0(gse_id, "_metadata_field_mapping_audit.tsv")
  )
  write_tsv(metadata_field_mapping_audit, metadata_field_mapping_audit_path)
}
sample_bijection <- sample_mapping_fact$validation
if (!isTRUE(sample_bijection$valid)) {
  stop(new_scientific_review_condition(
    "Expression columns and GEO metadata do not form a complete one-to-one mapping: ",
    paste(sample_bijection$reasons, collapse = " | ")
  ))
}
failure_context$sample_count <- ncol(expr)
failure_context$sample_mapping_status <- "COMPLETE"
failure_context$feature_row_count <- nrow(expr)

output_sample_labels <- build_output_sample_labels(sample_mapping)
output_expression_columns <- output_sample_labels$labels
expression_column_naming_mode <- output_sample_labels$mode
sample_mapping$output_expression_column <- output_expression_columns
sample_mapping$output_name_method <- output_sample_labels$method
sample_mapping <- sample_mapping[, c(
  "expression_column", "output_expression_column", "output_name_method",
  setdiff(
    colnames(sample_mapping),
    c("expression_column", "output_expression_column", "output_name_method")
  )
), drop = FALSE]
log_message(
  "INFO", "Expression-output sample naming mode: ",
  expression_column_naming_mode
)

sample_metadata_out <- sample_metadata[sample_mapping$metadata_row, , drop = FALSE]
sample_metadata_out$expression_column <- sample_mapping$expression_column
sample_metadata_out$output_expression_column <- sample_mapping$output_expression_column
sample_metadata_out <- sample_metadata_out[, c(
  "expression_column", "output_expression_column",
  setdiff(
    colnames(sample_metadata_out),
    c("expression_column", "output_expression_column")
  )
), drop = FALSE]

sample_bijection_report <- data.frame(
  metric = c(
    "bijection_complete", "expression_columns", "metadata_rows",
    "matched_columns", "unique_metadata_rows", "missing_metadata_rows",
    "metadata_field_mapping_status", "metadata_field_mapping_used",
    "output_column_names_unique", "output_column_naming_mode"
  ),
  value = c(
    "TRUE", sample_bijection$n_expression_columns, sample_bijection$n_metadata_rows,
    sample_bijection$n_matched, sample_bijection$n_unique_metadata_rows,
    sample_bijection$n_missing_metadata_rows,
    metadata_field_mapping_status, metadata_field_mapping_used,
    as.character(!anyDuplicated(output_expression_columns)),
    expression_column_naming_mode
  ),
  stringsAsFactors = FALSE
)

# ============================================================================
# SECTION 9. ANNOTATION STANDARDIZATION
# ============================================================================
#
# PURPOSE
#   Align annotation to the selected expression rows, preserve provenance and
#   create standard identifier fields without inventing gene identities.
#
# ALIGNMENT
#   Annotation is reordered when every expression feature ID matches an
#   annotation row name. Partial overlap is not used to annotate a convenient
#   subset. If alignment cannot be established, a feature-indexed table is
#   retained and the limitation remains explicit.
#
# STANDARD FIELDS
#   The annotation_contract_v1 schema keeps source fields separate from
#   official and resolved fields, records stable-key components, mapping and
#   symbol status, reference identity, Excel-date flags and conflict detail.
#   Missing values remain missing.
#
# PROVENANCE
#   Row-level annotation_source is a compatibility summary. The separate
#   field-provenance table records every selected source/reference field,
#   locator, attribute, transformation and resolution status.
#
# AFFYMETRIX FALLBACK
#   A direct symbol is preferred. Strict gene_assignment parsing fills only a
#   missing direct symbol and only when one unique symbol is supported. Multi-
#   symbol or malformed assignments remain excluded and are reported.
#
# FIXED REFERENCE
#   Human and mouse resolution uses only the immutable, checksum-verified
#   GENCODE v36/M25 gene tables carried in the product bundle. A missing
#   reference leaves source fields intact and omits stable-key gene output.
#   Live annotation or reference download fallback is prohibited.
#
# OUTPUTS / SAFE STOP
#   This section creates feature annotation and applicable parsing/enrichment
#   audits. It stops when row alignment or annotation structure would make the
#   output internally inconsistent. Annotation completeness is reported; it is
#   not achieved by silently choosing ambiguous identifiers.
# ----------------------------------------------------------------------------
standardize_annotation <- function(annotation_df, feature_ids, technology,
                                   selected_source, gpl_annotation_mode) {
  feature_ids <- safe_character(feature_ids)
  if (!length(feature_ids) || any(is.na(feature_ids)) ||
      anyDuplicated(feature_ids)) {
    stop("Feature-row identifiers must be complete and unique.")
  }
  annotation_df <- as.data.frame(annotation_df, stringsAsFactors = FALSE)
  annotation_was_empty <- nrow(annotation_df) == 0L
  if (annotation_was_empty) {
    annotation_df <- data.frame(row.names = feature_ids)
  } else {
    alignment_columns <- unique(c(
      find_column(annotation_df, c("feature_row_id")),
      find_column(annotation_df, c(
        "original_feature_id", "ID_REF", "ID", "probe_id", "probeset_id",
        "feature_id"
      ))
    ))
    alignment_columns <- alignment_columns[!is.na(alignment_columns)]
    aligned <- FALSE
    for (column in alignment_columns) {
      values <- safe_character(annotation_df[[column]])
      if (length(values) == length(feature_ids) &&
          !any(is.na(values)) && !anyDuplicated(values) &&
          setequal(values, feature_ids)) {
        annotation_df <- annotation_df[match(feature_ids, values), , drop = FALSE]
        rownames(annotation_df) <- feature_ids
        aligned <- TRUE
        break
      }
    }
    if (!aligned) {
      annotation_rows <- safe_character(rownames(annotation_df))
      nondefault_rows <- !identical(
        annotation_rows, as.character(seq_len(nrow(annotation_df)))
      )
      if (nondefault_rows && !any(is.na(annotation_rows)) &&
          !anyDuplicated(annotation_rows) &&
          setequal(annotation_rows, feature_ids)) {
        annotation_df <- annotation_df[
          match(feature_ids, annotation_rows), , drop = FALSE
        ]
        rownames(annotation_df) <- feature_ids
        aligned <- TRUE
      }
    }
    if (!aligned) {
      stop(
        "Annotation rows cannot be matched one-to-one to expression ",
        "feature_row_id values; positional alignment is prohibited."
      )
    }
  }

  id_col <- find_column(annotation_df, c(
    "original_feature_id", "ID", "ID_REF", "probe_id", "probeset_id",
    "feature_id", "transcript_id"
  ))
  symbol_col <- find_column(annotation_df, c(
    "Gene Symbol", "GENE_SYMBOL", "gene_symbol", "Symbol",
    "external_gene_name", "gene_name"
  ))
  entrez_col <- find_column(annotation_df, c(
    "ENTREZ_GENE_ID", "Entrez_Gene_ID", "ENTREZID", "Gene ID", "gene_id"
  ))
  ensembl_col <- find_column(annotation_df, c(
    "ENSEMBL", "ENSEMBL_ID", "ensembl_gene_id", "Ensembl Gene ID"
  ))
  description_col <- find_column(annotation_df, c(
    "Gene Title", "GENE_TITLE", "Description", "description",
    "gene_description"
  ))
  gene_assignment_col <- find_column(annotation_df, c(
    "gene_assignment", "Gene Assignment"
  ))

  annotation_has_payload <- ncol(annotation_df) > 0L && any(vapply(
    annotation_df,
    function(x) any(!is.na(safe_character(x))),
    logical(1)
  ))
  annotation_source_label <- if (!annotation_has_payload) {
    "annotation_unavailable"
  } else if (selected_source == "ncbi_geo_uniform_counts") {
    "NCBI_uniform_counts_rowData"
  } else if (selected_source == "validated_supplementary_table") {
    "author_supplementary_table"
  } else if (technology == "microarray" &&
             identical(gpl_annotation_mode, "GPL_included")) {
    "GEO_GPL_annotation"
  } else if (selected_source == "series_matrix") {
    "GEO_SeriesMatrix_rowData"
  } else {
    "source_object_annotation"
  }
  source_kind <- if (selected_source == "ncbi_geo_uniform_counts") {
    "NCBI_rowData"
  } else if (selected_source == "validated_supplementary_table") {
    "author_table"
  } else if (technology == "microarray" &&
             identical(gpl_annotation_mode, "GPL_included")) {
    "GEO_GPL"
  } else if (selected_source == "series_matrix") {
    "GEO_SeriesMatrix"
  } else {
    "author_table"
  }

  original_id <- if (!is.na(id_col)) {
    safe_character(annotation_df[[id_col]])
  } else {
    feature_ids
  }
  source_symbol <- if (!is.na(symbol_col)) {
    safe_character(annotation_df[[symbol_col]])
  } else {
    rep(NA_character_, length(feature_ids))
  }
  source_ensembl <- if (!is.na(ensembl_col)) {
    safe_character(annotation_df[[ensembl_col]])
  } else {
    ifelse(is_ensembl_gene(original_id), original_id, NA_character_)
  }
  source_entrez <- if (!is.na(entrez_col)) {
    safe_character(annotation_df[[entrez_col]])
  } else {
    rep(NA_character_, length(feature_ids))
  }
  generic_entrez_column <- !is.na(entrez_col) &&
    identical(normalize_name(entrez_col), "geneid")
  if (generic_entrez_column) {
    source_entrez[!is_valid_entrez_id(source_entrez)] <- NA_character_
  }
  source_description <- if (!is.na(description_col)) {
    safe_character(annotation_df[[description_col]])
  } else {
    rep(NA_character_, length(feature_ids))
  }
  annotation_source <- rep(annotation_source_label, length(feature_ids))
  gene_assignment_audit <- NULL

  if (technology == "microarray" && !is.na(gene_assignment_col)) {
    gene_assignment_audit <- parse_affymetrix_gene_assignment(
      annotation_df[[gene_assignment_col]], feature_ids
    )
    use_assignment <-
      is.na(source_symbol) &
      gene_assignment_audit$parse_status == "unique_symbol" &
      !is.na(gene_assignment_audit$unique_gene_symbol)
    source_symbol[use_assignment] <-
      gene_assignment_audit$unique_gene_symbol[use_assignment]
    fill_entrez <-
      use_assignment & is.na(source_entrez) &
      is_valid_entrez_id(gene_assignment_audit$unique_entrez_gene_id)
    source_entrez[fill_entrez] <-
      gene_assignment_audit$unique_entrez_gene_id[fill_entrez]
    annotation_source[use_assignment] <- paste0(
      annotation_source_label, "_gene_assignment_unique_symbol"
    )
    gene_assignment_audit$direct_gene_symbol <- if (!is.na(symbol_col)) {
      safe_character(annotation_df[[symbol_col]])
    } else {
      NA_character_
    }
    gene_assignment_audit$direct_entrez_gene_id <- if (!is.na(entrez_col)) {
      safe_character(annotation_df[[entrez_col]])
    } else {
      NA_character_
    }
    gene_assignment_audit$selected_gene_symbol <- source_symbol
    gene_assignment_audit$selected_entrez_gene_id <- source_entrez
    gene_assignment_audit$gene_assignment_used <- use_assignment
    gene_assignment_audit$selection_status <- gene_assignment_audit$parse_status
    gene_assignment_audit$selection_status[
      !is.na(gene_assignment_audit$direct_gene_symbol)
    ] <- "direct_gene_symbol_preferred"
    gene_assignment_audit$selection_status[use_assignment] <-
      "gene_assignment_unique_symbol_used"
  }

  excel_date_like <- is_excel_date_like_symbol(source_symbol)
  source_present <- !is.na(source_symbol) | !is.na(source_ensembl) |
    !is.na(source_entrez) | !is.na(source_description)
  out <- data.frame(
    feature_row_id = feature_ids,
    original_feature_id = original_id,
    feature_id_namespace = classify_feature_id_namespace(
      original_id, technology
    ),
    source_gene_symbol = source_symbol,
    source_ensembl_gene_id = source_ensembl,
    source_entrez_gene_id = source_entrez,
    source_description = source_description,
    official_gene_symbol = NA_character_,
    official_symbol_authority = NA_character_,
    gene_symbol = ifelse(excel_date_like, NA_character_, source_symbol),
    ensembl_gene_id = NA_character_,
    entrez_gene_id = NA_character_,
    gene_type = NA_character_,
    description = source_description,
    gene_key = NA_character_,
    gene_key_namespace = NA_character_,
    gene_key_value = NA_character_,
    mapping_status = ifelse(
      source_present, "source_only_unverified", "unmapped"
    ),
    symbol_status = ifelse(
      excel_date_like, "suspected_excel_date",
      ifelse(!is.na(source_symbol), "source_only_unverified", "missing")
    ),
    excel_date_like = excel_date_like,
    annotation_source = annotation_source,
    annotation_reference_id = NA_character_,
    annotation_conflict_detail = NA_character_,
    stringsAsFactors = FALSE
  )

  source_fields <- list(
    original_feature_id = list(original_id, id_col, "none"),
    source_gene_symbol = list(source_symbol, symbol_col, "trim"),
    source_ensembl_gene_id = list(
      source_ensembl,
      if (!is.na(ensembl_col)) ensembl_col else id_col,
      "trim"
    ),
    source_entrez_gene_id = list(source_entrez, entrez_col, "trim"),
    source_description = list(source_description, description_col, "trim")
  )
  provenance_rows <- list()
  for (field in names(source_fields)) {
    values <- source_fields[[field]][[1L]]
    column <- source_fields[[field]][[2L]]
    transformation <- source_fields[[field]][[3L]]
    used_assignment <- if (
      field %in% c("source_gene_symbol", "source_entrez_gene_id") &&
      !is.null(gene_assignment_audit)
    ) {
      gene_assignment_audit$gene_assignment_used
    } else {
      rep(FALSE, length(feature_ids))
    }
    row_kind <- rep(source_kind, length(feature_ids))
    row_column <- rep(if (is.na(column)) NA_character_ else column,
                      length(feature_ids))
    row_transform <- rep(transformation, length(feature_ids))
    if (length(used_assignment) == length(feature_ids) &&
        any(used_assignment)) {
      row_kind[used_assignment] <- "gene_assignment"
      row_column[used_assignment] <- gene_assignment_col
      row_transform[used_assignment] <- "strict_gene_assignment_parse"
    }
    provenance_rows[[length(provenance_rows) + 1L]] <- data.frame(
      record_type = "feature",
      record_id = feature_ids,
      field_name = field,
      field_value = values,
      source_kind = row_kind,
      source_locator = annotation_source_label,
      source_column_or_attribute = row_column,
      reference_id = NA_character_,
      transformation = row_transform,
      resolution_status = ifelse(
        is.na(values), "unmapped", "selected"
      ),
      stringsAsFactors = FALSE
    )
  }
  provenance <- do.call(rbind, provenance_rows)
  rownames(provenance) <- NULL

  list(
    annotation = out,
    provenance = provenance,
    gene_assignment_audit = gene_assignment_audit,
    gene_assignment_column = if (!is.null(gene_assignment_audit)) {
      gene_assignment_col
    } else {
      NA_character_
    }
  )
}

complete_selected_annotation_provenance <- function(
    annotation, provenance, snapshot_result, reference_id) {
  provenance_columns <- c(
    "record_type", "record_id", "field_name", "field_value", "source_kind",
    "source_locator", "source_column_or_attribute", "reference_id",
    "transformation", "resolution_status"
  )
  key_separator <- "\035"
  selected_rows <- provenance$record_type == "feature" &
    provenance$resolution_status == "selected"
  selected_key <- paste(
    provenance$record_id[selected_rows],
    provenance$field_name[selected_rows],
    sep = key_separator
  )
  if (anyDuplicated(selected_key)) {
    stop("Field provenance has multiple selected records for one field.")
  }
  selected_index <- which(selected_rows)
  names(selected_index) <- selected_key
  derived_attribute <- c(
    feature_row_id = "expression_rowname",
    feature_id_namespace = "original_feature_id",
    gene_key = "stable_gene_key_v1",
    gene_key_namespace = "stable_gene_key_v1",
    gene_key_value = "stable_gene_key_v1",
    mapping_status = "annotation_contract_v1",
    symbol_status = "annotation_contract_v1",
    excel_date_like = "excel_date_policy_v1",
    annotation_source = "annotation_contract_v1",
    annotation_conflict_detail = "source_reference_conflict_policy_v1"
  )
  symbol_attribute <- if (
    is.list(snapshot_result$spec) &&
    !is.null(snapshot_result$spec$official_symbol_attribute)
  ) {
    snapshot_result$spec$official_symbol_attribute
  } else {
    "official_gene_symbol"
  }
  snapshot_id <- if (
    is.list(snapshot_result$spec) &&
    !is.null(snapshot_result$spec$snapshot_id)
  ) {
    snapshot_result$spec$snapshot_id
  } else {
    "annotation_contract_v1"
  }
  append_rows <- list()
  for (field in colnames(annotation)) {
    values <- safe_character(annotation[[field]])
    keep <- which(!is.na(values))
    if (!length(keep)) next
    field_key <- paste(
      annotation$feature_row_id[keep], field, sep = key_separator
    )
    keep <- keep[is.na(match(field_key, selected_key))]
    if (!length(keep)) next

    n <- length(keep)
    source_kind <- rep("derived_contract_field", n)
    source_locator <- rep("annotation_contract_v1", n)
    source_attribute <- rep(
      if (field %in% names(derived_attribute)) {
        unname(derived_attribute[field])
      } else {
        field
      },
      n
    )
    provenance_reference_id <- rep(NA_character_, n)
    transformation <- rep(
      if (field == "feature_id_namespace") {
        "namespace_classification"
      } else if (field == "excel_date_like") {
        "excel_date_detection"
      } else if (field %in% c(
        "gene_key", "gene_key_namespace", "gene_key_value"
      )) {
        "stable_gene_key_v1"
      } else {
        "none"
      },
      n
    )

    source_field <- rep(NA_character_, n)
    source_symbol <- safe_character(annotation$source_gene_symbol[keep])
    source_description <- safe_character(annotation$source_description[keep])
    annotation_reference <- safe_character(
      annotation$annotation_reference_id[keep]
    )
    if (field == "gene_symbol") {
      copied <- is.na(annotation_reference) &
        !is.na(source_symbol) & values[keep] == source_symbol
      source_field[copied] <- "source_gene_symbol"
    } else if (field == "description") {
      copied <- !is.na(source_description) &
        values[keep] == source_description
      source_field[copied] <- "source_description"
    }
    source_copy <- which(!is.na(source_field))
    if (length(source_copy)) {
      template_key <- paste(
        annotation$feature_row_id[keep[source_copy]],
        source_field[source_copy],
        sep = key_separator
      )
      template_index <- unname(selected_index[template_key])
      valid_template <- !is.na(template_index)
      target <- source_copy[valid_template]
      template_index <- template_index[valid_template]
      source_kind[target] <- provenance$source_kind[template_index]
      source_locator[target] <- provenance$source_locator[template_index]
      source_attribute[target] <-
        provenance$source_column_or_attribute[template_index]
      provenance_reference_id[target] <-
        provenance$reference_id[template_index]
      transformation[target] <- "display_selection"
    }

    reference_derived <- !is.na(annotation_reference) & (
      field %in% c(
        "official_gene_symbol", "official_symbol_authority",
        "gene_symbol", "ensembl_gene_id", "entrez_gene_id", "gene_type",
        "annotation_reference_id"
      ) |
        (
          field == "description" &
            is.na(source_description)
        )
    )
    if (any(reference_derived)) {
      source_kind[reference_derived] <- "reference_snapshot"
      source_locator[reference_derived] <- snapshot_id
      provenance_reference_id[reference_derived] <- reference_id
      source_attribute[reference_derived] <- if (
        field %in% c(
          "official_gene_symbol", "official_symbol_authority", "gene_symbol"
        )
      ) {
        symbol_attribute
      } else if (field == "entrez_gene_id") {
        "entrez_gene_id"
      } else if (field == "gene_type") {
        "gene_type"
      } else {
        field
      }
      transformation[reference_derived] <- if (field == "gene_symbol") {
        "display_selection"
      } else if (field == "annotation_reference_id") {
        "none"
      } else {
        "reference_crosswalk"
      }
    }

    append_rows[[length(append_rows) + 1L]] <- data.frame(
      record_type = "feature",
      record_id = annotation$feature_row_id[keep],
      field_name = field,
      field_value = values[keep],
      source_kind = source_kind,
      source_locator = source_locator,
      source_column_or_attribute = source_attribute,
      reference_id = provenance_reference_id,
      transformation = transformation,
      resolution_status = "selected",
      stringsAsFactors = FALSE
    )
  }
  if (length(append_rows)) {
    provenance <- rbind(provenance, do.call(rbind, append_rows))
  }
  rownames(provenance) <- NULL
  provenance[, provenance_columns, drop = FALSE]
}

resolve_annotation_fixed_reference <- function(
    annotation_df, source_provenance, snapshot_result,
    technology, species) {
  feature_columns <- c(
    "feature_row_id", "original_feature_id", "feature_id_namespace",
    "source_gene_symbol", "source_ensembl_gene_id",
    "source_entrez_gene_id", "source_description",
    "official_gene_symbol", "official_symbol_authority", "gene_symbol",
    "ensembl_gene_id", "entrez_gene_id", "gene_type", "description",
    "gene_key",
    "gene_key_namespace", "gene_key_value", "mapping_status",
    "symbol_status", "excel_date_like", "annotation_source",
    "annotation_reference_id", "annotation_conflict_detail"
  )
  provenance_columns <- c(
    "record_type", "record_id", "field_name", "field_value", "source_kind",
    "source_locator", "source_column_or_attribute", "reference_id",
    "transformation", "resolution_status"
  )
  annotation_df <- as.data.frame(annotation_df, stringsAsFactors = FALSE)
  source_provenance <- as.data.frame(
    source_provenance, stringsAsFactors = FALSE
  )
  if (!identical(colnames(annotation_df), feature_columns)) {
    stop("Feature annotation does not match annotation contract v1.")
  }
  if (!identical(colnames(source_provenance), provenance_columns)) {
    stop("Source provenance does not match annotation contract v1.")
  }
  if (!is.list(snapshot_result) ||
      !snapshot_result$status %in% c("available", "missing")) {
    stop("Fixed annotation snapshot result is invalid.")
  }
  reference_id <- ANNOTATION_REFERENCE_ID
  if (identical(snapshot_result$status, "missing")) {
    annotation_df$mapping_status <- "missing_snapshot"
    annotation_df$gene_key <- NA_character_
    annotation_df$gene_key_namespace <- NA_character_
    annotation_df$gene_key_value <- NA_character_
    annotation_df$ensembl_gene_id <- NA_character_
    annotation_df$entrez_gene_id <- NA_character_
    annotation_df$gene_type <- NA_character_
    annotation_df$official_gene_symbol <- NA_character_
    annotation_df$official_symbol_authority <- NA_character_
    annotation_df$annotation_reference_id <- NA_character_
    annotation_df$annotation_conflict_detail <- NA_character_
    source_provenance <- complete_selected_annotation_provenance(
      annotation_df, source_provenance, snapshot_result, reference_id
    )
    return(list(
      annotation = annotation_df,
      provenance = source_provenance,
      snapshot_status = "missing"
    ))
  }
  if (!is.list(snapshot_result$index) ||
      !identical(
        snapshot_result$index$schema_version,
        "annotation_reference_index_v1"
      )) {
    stop("Fixed annotation snapshot lacks the required keyed index.")
  }

  index <- snapshot_result$index
  entities <- index$entities
  species <- tolower(safe_character(species))
  expected_ensembl_pattern <- if (identical(species, "human")) {
    "^ENSG[0-9]+(_PAR_Y)?$"
  } else if (identical(species, "mouse")) {
    "^ENSMUSG[0-9]+(_PAR_Y)?$"
  } else {
    stop("Fixed annotation resolution supports only human or mouse.")
  }
  n_features <- nrow(annotation_df)
  source_ensembl <- strip_ensembl_version(
    annotation_df$source_ensembl_gene_id
  )
  source_entrez <- safe_character(annotation_df$source_entrez_gene_id)
  source_symbol <- safe_character(annotation_df$source_gene_symbol)
  ensembl_is_multi <- !is.na(source_ensembl) &
    grepl("///|;|\\||,", source_ensembl)
  entrez_is_multi <- !is.na(source_entrez) &
    grepl("///|;|\\||,", source_entrez)
  source_is_multi <- ensembl_is_multi | entrez_is_multi
  has_ensembl <- !is.na(source_ensembl)
  has_entrez <- !is.na(source_entrez) &
    is_valid_entrez_id(source_entrez)
  wrong_species <- has_ensembl &
    is_ensembl_gene(source_ensembl) &
    !grepl(expected_ensembl_pattern, source_ensembl)
  usable <- !source_is_multi & !wrong_species

  lookup <- function(values, keyed_summary) {
    position <- match(values, keyed_summary$key)
    list(
      signature = keyed_summary$candidate_signature[position],
      n_candidates = keyed_summary$n_candidates[position],
      entity_row = keyed_summary$entity_row[position]
    )
  }
  ensembl_lookup <- lookup(source_ensembl, index$ensembl_gene_id)
  entrez_lookup <- lookup(source_entrez, index$entrez_gene_id)
  symbol_lookup <- lookup(source_symbol, index$official_gene_symbol)
  pair_key <- ifelse(
    has_ensembl & has_entrez,
    paste(source_ensembl, source_entrez, sep = index$pair_separator),
    NA_character_
  )
  pair_lookup <- lookup(pair_key, index$ensembl_entrez_pair)
  lookup_count <- function(x) {
    out <- x$n_candidates
    out[is.na(out)] <- 0L
    as.integer(out)
  }
  ensembl_count <- lookup_count(ensembl_lookup)
  entrez_count <- lookup_count(entrez_lookup)
  symbol_count <- lookup_count(symbol_lookup)
  pair_count <- lookup_count(pair_lookup)

  mapping_status <- rep("unmapped", n_features)
  candidate_signature <- rep(NA_character_, n_features)
  candidate_count <- integer(n_features)
  candidate_entity_row <- rep(NA_integer_, n_features)
  base_mapping_status <- rep("unmapped", n_features)

  both <- usable & has_ensembl & has_entrez
  concordant <- both & pair_count > 0L
  pair_conflict <- both & pair_count == 0L &
    (ensembl_count > 0L | entrez_count > 0L)
  ensembl_only <- usable & has_ensembl & !has_entrez
  entrez_only <- usable & !has_ensembl & has_entrez
  symbol_only <- usable & !has_ensembl & !has_entrez &
    identical(technology, "microarray") &
    !is.na(source_symbol) & !annotation_df$excel_date_like

  candidate_signature[concordant] <- pair_lookup$signature[concordant]
  candidate_count[concordant] <- pair_count[concordant]
  candidate_entity_row[concordant] <- pair_lookup$entity_row[concordant]
  base_mapping_status[concordant] <- "concordant"
  candidate_signature[ensembl_only] <-
    ensembl_lookup$signature[ensembl_only]
  candidate_count[ensembl_only] <- ensembl_count[ensembl_only]
  candidate_entity_row[ensembl_only] <-
    ensembl_lookup$entity_row[ensembl_only]
  base_mapping_status[ensembl_only & ensembl_count > 0L] <-
    "reference_mapped"
  candidate_signature[entrez_only] <- entrez_lookup$signature[entrez_only]
  candidate_count[entrez_only] <- entrez_count[entrez_only]
  candidate_entity_row[entrez_only] <-
    entrez_lookup$entity_row[entrez_only]
  base_mapping_status[entrez_only & entrez_count > 0L] <-
    "reference_mapped"
  candidate_signature[symbol_only] <- symbol_lookup$signature[symbol_only]
  candidate_count[symbol_only] <- symbol_count[symbol_only]
  candidate_entity_row[symbol_only] <-
    symbol_lookup$entity_row[symbol_only]
  base_mapping_status[symbol_only & symbol_count > 0L] <-
    "reference_mapped"

  signature_rows <- function(signature) {
    if (is.na(signature) || !nzchar(signature)) return(integer())
    as.integer(strsplit(signature, ",", fixed = TRUE)[[1L]])
  }
  combine_signatures <- function(first, second) {
    rows <- sort(unique(c(
      signature_rows(first), signature_rows(second)
    )))
    if (length(rows)) paste(rows, collapse = ",") else NA_character_
  }
  if (any(pair_conflict)) {
    unique_pairs <- unique(pair_key[pair_conflict])
    representative <- match(unique_pairs, pair_key)
    conflict_signatures <- mapply(
      combine_signatures,
      ensembl_lookup$signature[representative],
      entrez_lookup$signature[representative],
      USE.NAMES = FALSE
    )
    candidate_signature[pair_conflict] <- conflict_signatures[
      match(pair_key[pair_conflict], unique_pairs)
    ]
    mapping_status[pair_conflict] <- "conflict"
  }
  mapping_status[source_is_multi] <- "ambiguous"
  mapping_status[wrong_species & !source_is_multi] <- "conflict"

  candidate_present <- candidate_count > 0L &
    !pair_conflict & !source_is_multi & !wrong_species
  multiple_candidates <- candidate_present & candidate_count > 1L
  mapping_status[multiple_candidates] <- "ambiguous"
  scalar_candidate <- candidate_present & candidate_count == 1L
  scalar_rows <- candidate_entity_row[scalar_candidate]
  scalar_has_stable_id <- !is.na(entities$ensembl_gene_id[scalar_rows]) |
    !is.na(entities$entrezgene_id[scalar_rows])
  no_stable_id <- rep(FALSE, n_features)
  no_stable_id[which(scalar_candidate)] <- !scalar_has_stable_id
  mapping_status[no_stable_id] <- "ambiguous"
  resolved <- scalar_candidate & !no_stable_id
  mapping_status[resolved] <- base_mapping_status[resolved]

  candidate_detail <- function(prefix, signature = NA_character_,
                               source_tokens = character()) {
    candidate_rows <- signature_rows(signature)
    reference_tokens <- character()
    if (length(candidate_rows)) {
      reference_tokens <- c(
        paste0(
          "ensembl_gene:",
          safe_character(entities$ensembl_gene_id[candidate_rows])
        ),
        paste0(
          "entrez_gene:",
          safe_character(entities$entrezgene_id[candidate_rows])
        )
      )
    }
    tokens <- sort(unique(c(source_tokens, reference_tokens)))
    tokens <- tokens[
      !is.na(tokens) & !grepl(":NA$", tokens, perl = TRUE)
    ]
    paste0(
      prefix,
      if (length(tokens)) paste0(" [", paste(tokens, collapse = "|"), "]")
      else ""
    )
  }
  split_source_ids <- function(value, namespace) {
    if (is.na(value)) return(character())
    pieces <- safe_character(
      unlist(strsplit(value, "///|;|\\||,", perl = TRUE))
    )
    pieces <- pieces[!is.na(pieces)]
    paste0(namespace, ":", sort(unique(pieces)))
  }
  conflict_detail <- rep(NA_character_, n_features)
  if (any(source_is_multi)) {
    multi_key <- paste(
      source_ensembl[source_is_multi],
      source_entrez[source_is_multi],
      sep = "\035"
    )
    unique_multi <- unique(multi_key)
    representative <- which(source_is_multi)[match(unique_multi, multi_key)]
    multi_detail <- vapply(
      representative,
      function(i) {
        candidate_detail(
          "source_identifier_contains_multiple_scalar_candidates",
          source_tokens = c(
            split_source_ids(source_ensembl[i], "ensembl_gene"),
            split_source_ids(source_entrez[i], "entrez_gene")
          )
        )
      },
      character(1)
    )
    conflict_detail[source_is_multi] <- multi_detail[
      match(multi_key, unique_multi)
    ]
  }
  species_conflict <- wrong_species & !source_is_multi
  if (any(species_conflict)) {
    conflict_detail[species_conflict] <- paste0(
      "source_ensembl_gene_id_wrong_species [ensembl_gene:",
      source_ensembl[species_conflict], "]"
    )
  }
  if (any(pair_conflict)) {
    pair_prefix <- ifelse(
      ensembl_count[pair_conflict] > 0L &
        entrez_count[pair_conflict] > 0L,
      "source_ensembl_and_entrez_resolve_to_different_entities",
      "source_identifier_pair_not_concordant_in_reference"
    )
    detail_key <- paste(
      pair_prefix, candidate_signature[pair_conflict],
      source_ensembl[pair_conflict], source_entrez[pair_conflict],
      sep = "\035"
    )
    unique_detail <- unique(detail_key)
    representative <- which(pair_conflict)[match(unique_detail, detail_key)]
    details <- vapply(
      representative,
      function(i) {
        candidate_detail(
          if (
            ensembl_count[i] > 0L && entrez_count[i] > 0L
          ) {
            "source_ensembl_and_entrez_resolve_to_different_entities"
          } else {
            "source_identifier_pair_not_concordant_in_reference"
          },
          candidate_signature[i],
          c(
            paste0("ensembl_gene:", source_ensembl[i]),
            paste0("entrez_gene:", source_entrez[i])
          )
        )
      },
      character(1)
    )
    conflict_detail[pair_conflict] <- details[
      match(detail_key, unique_detail)
    ]
  }
  ambiguous_candidate <- multiple_candidates | no_stable_id
  if (any(ambiguous_candidate)) {
    ambiguity_prefix <- ifelse(
      no_stable_id[ambiguous_candidate],
      "no_unique_scalar_stable_gene_identifier",
      "fixed_reference_returned_multiple_gene_candidates"
    )
    ambiguity_key <- paste(
      ambiguity_prefix, candidate_signature[ambiguous_candidate],
      sep = "\035"
    )
    unique_ambiguity <- unique(ambiguity_key)
    representative <- which(ambiguous_candidate)[
      match(unique_ambiguity, ambiguity_key)
    ]
    details <- vapply(
      representative,
      function(i) {
        candidate_detail(
          if (no_stable_id[i]) {
            "no_unique_scalar_stable_gene_identifier"
          } else {
            "fixed_reference_returned_multiple_gene_candidates"
          },
          candidate_signature[i]
        )
      },
      character(1)
    )
    conflict_detail[ambiguous_candidate] <- details[
      match(ambiguity_key, unique_ambiguity)
    ]
  }

  if (any(resolved)) {
    resolved_rows <- candidate_entity_row[resolved]
    selected <- entities[resolved_rows, , drop = FALSE]
    selected_ensembl <- safe_character(selected$ensembl_gene_id)
    selected_entrez <- safe_character(selected$entrezgene_id)
    selected_symbol <- safe_character(selected$official_gene_symbol)
    selected_authority <- safe_character(
      selected$official_symbol_authority
    )
    selected_authority[is.na(selected_symbol)] <- NA_character_
    selected_description <- safe_character(selected$description)
    selected_gene_type <- safe_character(selected$gene_type)
    key_namespace <- ifelse(
      !is.na(selected_ensembl), "ensembl_gene", "entrez_gene"
    )
    key_value <- ifelse(
      !is.na(selected_ensembl), selected_ensembl, selected_entrez
    )
    annotation_df$official_gene_symbol[resolved] <- selected_symbol
    annotation_df$official_symbol_authority[resolved] <- selected_authority
    annotation_df$gene_symbol[resolved] <- selected_symbol
    annotation_df$ensembl_gene_id[resolved] <- selected_ensembl
    annotation_df$entrez_gene_id[resolved] <- selected_entrez
    annotation_df$gene_type[resolved] <- selected_gene_type
    source_description <- safe_character(
      annotation_df$source_description[resolved]
    )
    annotation_df$description[resolved] <- ifelse(
      !is.na(source_description), source_description, selected_description
    )
    annotation_df$gene_key_namespace[resolved] <- key_namespace
    annotation_df$gene_key_value[resolved] <- key_value
    annotation_df$gene_key[resolved] <- paste(
      key_namespace, key_value, sep = ":"
    )
    annotation_df$annotation_source[resolved] <-
      "fixed_reference_snapshot"
    annotation_df$annotation_reference_id[resolved] <- reference_id
    resolved_source_symbol <- source_symbol[resolved]
    annotation_df$symbol_status[resolved] <- ifelse(
      annotation_df$excel_date_like[resolved],
      "suspected_excel_date",
      ifelse(
        is.na(resolved_source_symbol),
        "source_missing_official_available",
        ifelse(
          !is.na(selected_symbol) &
            resolved_source_symbol == selected_symbol,
          "source_equals_official",
          "source_differs_from_official"
        )
      )
    )
  }
  annotation_df$mapping_status <- mapping_status
  annotation_df$annotation_conflict_detail <- conflict_detail

  candidate_provenance <- list()
  candidate_features <- which(
    mapping_status %in% c("ambiguous", "conflict") &
      !is.na(candidate_signature)
  )
  if (length(candidate_features)) {
    candidate_group <- paste(
      mapping_status[candidate_features],
      candidate_signature[candidate_features],
      sep = "\035"
    )
    unique_groups <- unique(candidate_group)
    attribute_map <- c(
      ensembl_gene_id = "ensembl_gene_id",
      official_gene_symbol =
        snapshot_result$spec$official_symbol_attribute,
      official_symbol_authority =
        snapshot_result$spec$official_symbol_attribute,
      entrezgene_id = "entrezgene_id",
      description = "description",
      gene_type = "gene_type"
    )
    for (group in unique_groups) {
      feature_rows <- candidate_features[candidate_group == group]
      entity_rows <- signature_rows(
        candidate_signature[feature_rows[1L]]
      )
      resolution_status <- mapping_status[feature_rows[1L]]
      for (field in names(attribute_map)) {
        values <- safe_character(entities[[field]][entity_rows])
        keep <- which(!is.na(values))
        if (!length(keep)) next
        candidate_provenance[[
          length(candidate_provenance) + 1L
        ]] <- data.frame(
          record_type = "feature",
          record_id = rep(
            annotation_df$feature_row_id[feature_rows],
            each = length(keep)
          ),
          field_name = if (field == "entrezgene_id") {
            "entrez_gene_id"
          } else {
            field
          },
          field_value = rep(values[keep], times = length(feature_rows)),
          source_kind = "reference_snapshot",
          source_locator = snapshot_result$spec$snapshot_id,
          source_column_or_attribute = unname(attribute_map[field]),
          reference_id = reference_id,
          transformation = "reference_crosswalk",
          resolution_status = resolution_status,
          stringsAsFactors = FALSE
        )
      }
    }
  }
  provenance <- if (length(candidate_provenance)) {
    rbind(source_provenance, do.call(rbind, candidate_provenance))
  } else {
    source_provenance
  }
  provenance <- complete_selected_annotation_provenance(
    annotation_df, provenance, snapshot_result, reference_id
  )
  list(
    annotation = annotation_df[, feature_columns, drop = FALSE],
    provenance = provenance[, provenance_columns, drop = FALSE],
    snapshot_status = "available"
  )
}

log_stage("Resolving feature annotation...")
annotation_result <- standardize_annotation(
  feature_annotation,
  rownames(expr),
  study_class$technology,
  selected_source,
  geo_gpl_annotation_mode
)
annotation_std <- annotation_result$annotation
annotation_field_provenance <- annotation_result$provenance
gene_assignment_audit <- annotation_result$gene_assignment_audit
gene_assignment_column <- annotation_result$gene_assignment_column

gene_assignment_status <- if (is.null(gene_assignment_audit)) {
  "not_available"
} else {
  "parsed_with_strict_unique_symbol_rule"
}
gene_assignment_n_available <- if (is.null(gene_assignment_audit)) 0L else
  sum(!is.na(gene_assignment_audit$raw_gene_assignment))
gene_assignment_n_unique <- if (is.null(gene_assignment_audit)) 0L else
  sum(gene_assignment_audit$parse_status == "unique_symbol")
gene_assignment_n_used <- if (is.null(gene_assignment_audit)) 0L else
  sum(gene_assignment_audit$gene_assignment_used)
gene_assignment_n_multiple_excluded <- if (is.null(gene_assignment_audit)) 0L else
  sum(gene_assignment_audit$parse_status == "multiple_symbols_excluded")
gene_assignment_n_malformed <- if (is.null(gene_assignment_audit)) 0L else
  sum(gene_assignment_audit$parse_status == "malformed_assignment")
gene_assignment_n_no_valid_symbol <- if (is.null(gene_assignment_audit)) 0L else
  sum(gene_assignment_audit$parse_status == "no_valid_symbol")

if (!is.null(gene_assignment_audit)) {
  log_message(
    "INFO", "Affymetrix gene_assignment parsed: ",
    gene_assignment_n_unique, " unique-symbol features; ",
    gene_assignment_n_used, " used to fill missing direct symbols; ",
    gene_assignment_n_multiple_excluded, " multi-symbol features excluded."
  )
}

organism_cols <- if (!is.null(sample_metadata_out))
  grep("organism", colnames(sample_metadata_out), ignore.case = TRUE, value = TRUE) else character()
organism_text <- if (length(organism_cols)) unlist(sample_metadata_out[, organism_cols, drop = FALSE]) else ""
organism_normalized <- tolower(paste(organism_text, collapse = " "))
annotation_species <- if (grepl("homo sapiens|human", organism_normalized)) {
  "human"
} else if (grepl("mus musculus|mouse", organism_normalized)) {
  "mouse"
} else {
  NA_character_
}
annotation_snapshot_spec <- annotation_reference_spec(annotation_species)
annotation_reference_release <- if (is.null(annotation_snapshot_spec)) {
  NA_character_
} else {
  annotation_snapshot_spec$release
}
annotation_snapshot <- if (is.null(annotation_snapshot_spec)) {
  list(
    status = "missing", data = NULL, manifest = NULL, spec = NULL,
    detail = "Human or mouse species could not be established."
  )
} else {
  ensure_annotation_snapshot(
    required_spec = annotation_snapshot_spec,
    reference_root = ANNOTATION_REFERENCE_ROOT
  )
}
annotation_resolution_started_at <- Sys.time()
log_message(
  "INFO", "Fixed-reference annotation resolution started: features=",
  nrow(annotation_std), "; snapshot_status=", annotation_snapshot$status,
  if (identical(annotation_snapshot$status, "available")) {
    paste0(
      "; snapshot_rows=", nrow(annotation_snapshot$data),
      "; indexed_entities=", nrow(annotation_snapshot$index$entities)
    )
  } else {
    ""
  }
)
annotation_resolution <- resolve_annotation_fixed_reference(
  annotation_std, annotation_field_provenance, annotation_snapshot,
  study_class$technology, annotation_species
)
annotation_resolution_elapsed_seconds <- as.numeric(
  difftime(Sys.time(), annotation_resolution_started_at, units = "secs")
)
log_message(
  "INFO", "Fixed-reference annotation resolution completed: elapsed_seconds=",
  format(round(annotation_resolution_elapsed_seconds, 3), nsmall = 3),
  "; mapped=", sum(
    annotation_resolution$annotation$mapping_status %in%
      c("concordant", "reference_mapped")
  ),
  "; ambiguous=", sum(
    annotation_resolution$annotation$mapping_status == "ambiguous"
  ),
  "; conflict=", sum(
    annotation_resolution$annotation$mapping_status == "conflict"
  ),
  "; unmapped=", sum(
    annotation_resolution$annotation$mapping_status %in%
      c("unmapped", "missing_snapshot")
  )
)
annotation_std <- annotation_resolution$annotation
annotation_field_provenance <- annotation_resolution$provenance
annotation_snapshot_status <- annotation_resolution$snapshot_status
annotation_machine_status <- if (
  identical(annotation_snapshot_status, "available")
) {
  "AVAILABLE"
} else if (!is.null(annotation_snapshot_spec)) {
  "MISSING_REQUIRED"
} else {
  "NOT_APPLICABLE"
}
failure_context$annotation_reference_status <- annotation_machine_status
failure_context$annotation_reference_id <- if (
  identical(annotation_machine_status, "NOT_APPLICABLE")
) {
  NA_character_
} else {
  ANNOTATION_REFERENCE_ID
}
failure_context$annotation_reference_release <- if (
  identical(annotation_machine_status, "NOT_APPLICABLE")
) {
  NA_character_
} else {
  annotation_reference_release
}
failure_context$annotation_reference_filename <- if (
  is.null(annotation_snapshot_spec)
) {
  NA_character_
} else {
  basename(annotation_snapshot_spec$snapshot_path)
}
failure_context$annotation_reference_sha256 <- if (
  identical(annotation_snapshot_status, "available")
) {
  annotation_snapshot$manifest$file_sha256
} else {
  NA_character_
}

# ============================================================================
# SECTION 10. FINAL SCALE CLASSIFICATION AND GENE-LEVEL EXPRESSION
# ============================================================================
#
# PURPOSE
#   Finalize the value-scale decision and determine whether the traceable
#   feature-level matrix can also support a gene-level derived matrix.
#
# FINAL SCALE
#   Source identity, technology, authoritative processing metadata and numeric
#   compatibility are evaluated together. If a Microarray scale remains weak,
#   the controlled all-GSM VALUE-description audit may be used. The workflow
#   stops if confidence remains inadequate.
#
# FEATURE LEVEL IS PRIMARY
#   The feature-level output preserves rows from the selected source. Gene-level
#   expression is optional and is created only when feature type, scale and
#   stable_gene_key_v1 eligibility support the required aggregation.
#
# STABLE GENE-KEY CONTRACT
#   Gene-level row identifiers are complete, unique serialized Ensembl or
#   approved Entrez keys. Symbols remain display fields and never become
#   machine identity. Ambiguous, conflicting, unmapped and missing-snapshot
#   features remain feature-level only.
#
# COLLAPSE RULES
#   - Duplicate Microarray probes are selected by highest mean, averaged or
#     left uncollapsed according to the approved maintainer setting.
#   - Duplicate RNA-seq raw-count rows are summed.
#   - Duplicate rows for other accepted RNA-seq abundance scales are averaged.
#   - Transcript-level or unknown features are not automatically treated as
#     gene-level measurements.
#
# The collapse report records every contributing feature and method. Reference
# fields must agree within a stable-key group. Source-dependent Microarray
# annotation follows the explicitly selected max-mean representative.
#
# OUTPUTS / SAFE STOP
#   This section creates the final scale evidence, optional GSM audit, inferred
#   feature type, optional gene-level matrix/annotation, collapse report and
#   gene-level identifier status. It stops if scale confidence is inadequate or
#   generated gene-level files would violate the identifier contract.
# ----------------------------------------------------------------------------
choose_gene_key <- function(annotation_df) {
  required <- c(
    "gene_key", "gene_key_namespace", "gene_key_value", "mapping_status"
  )
  if (!all(required %in% colnames(annotation_df))) {
    stop("Stable gene-key fields are missing from feature annotation.")
  }
  key <- safe_character(annotation_df$gene_key)
  expected <- ifelse(
    is.na(annotation_df$gene_key_namespace) |
      is.na(annotation_df$gene_key_value),
    NA_character_,
    paste(
      annotation_df$gene_key_namespace,
      annotation_df$gene_key_value,
      sep = ":"
    )
  )
  invalid_status <- annotation_df$mapping_status %in% c(
    "ambiguous", "conflict", "unmapped", "missing_snapshot",
    "source_only_unverified"
  )
  if (any(!is.na(key) & (invalid_status | is.na(expected) | key != expected))) {
    stop("Feature annotation violates stable_gene_key_v1.")
  }
  key
}

infer_feature_type <- function(annotation_df, technology) {
  if (technology == "microarray") return("microarray_probe")
  n <- nrow(annotation_df)
  if (!n) return("unknown")

  namespace <- safe_character(annotation_df$feature_id_namespace)
  ensembl_gene_fraction <- mean(
    namespace == "ensembl_gene" |
      is_ensembl_gene(annotation_df$source_ensembl_gene_id),
    na.rm = TRUE
  )
  original <- safe_character(annotation_df$original_feature_id)
  transcript_fraction <- mean(
    namespace == "ensembl_transcript" |
      grepl(
        "^ENS[A-Z]{0,6}T[0-9]+",
        strip_ensembl_version(original)
      ),
    na.rm = TRUE
  )
  entrez_fraction <- mean(
    namespace == "entrez_gene" |
      is_valid_entrez_id(annotation_df$source_entrez_gene_id),
    na.rm = TRUE
  )

  if (ensembl_gene_fraction >= 0.80 || entrez_fraction >= 0.80) {
    "gene"
  } else if (transcript_fraction >= 0.80) {
    "transcript"
  } else {
    "unknown"
  }
}

collapse_expression <- function(
    expr, annotation_df, technology, scale_type, feature_type,
    field_provenance = NULL) {
  if (technology == "rnaseq" && feature_type != "gene") {
    return(list(
      expr = NULL,
      annotation = NULL,
      report = data.frame(
        note = paste0(
          "Gene-level collapse skipped: RNA-seq feature type is '",
          feature_type, "', not confidently gene-level."
        ),
        stringsAsFactors = FALSE
      )
    ))
  }
  if (technology == "rnaseq" && scale_type == "count_like_unknown") {
    return(list(
      expr = NULL,
      annotation = NULL,
      report = data.frame(
        note = "Gene-level collapse skipped: count-like scale is not confirmed as raw counts.",
        stringsAsFactors = FALSE
      )
    ))
  }

  expr <- as.matrix(expr)
  if (is.null(rownames(expr)) || anyDuplicated(rownames(expr))) {
    stop("Stable-key collapse requires unique expression feature rows.")
  }
  feature_match <- match(rownames(expr), annotation_df$feature_row_id)
  if (any(is.na(feature_match)) ||
      anyDuplicated(annotation_df$feature_row_id)) {
    stop("Expression and feature annotation do not align by feature_row_id.")
  }
  annotation_df <- annotation_df[feature_match, , drop = FALSE]
  key <- choose_gene_key(annotation_df)
  keep <- !is.na(key) & nzchar(key)
  if (!any(keep)) {
    return(list(
      expr = NULL,
      annotation = NULL,
      provenance = NULL,
      report = data.frame(
        record_type = "excluded_feature",
        gene_key = NA_character_,
        feature_row_id = annotation_df$feature_row_id,
        n_features = NA_integer_,
        source_feature_rows = NA_character_,
        selected_feature_row = NA_character_,
        collapse_method = NA_character_,
        exclusion_reason = annotation_df$mapping_status,
        stringsAsFactors = FALSE
      )
    ))
  }
  expr2 <- expr[keep, , drop = FALSE]
  ann2 <- annotation_df[keep, , drop = FALSE]
  key2 <- key[keep]
  groups <- split(seq_along(key2), key2)
  if (!is.null(field_provenance)) {
    field_provenance <- as.data.frame(
      field_provenance, stringsAsFactors = FALSE
    )
    required_provenance <- c(
      "record_type", "record_id", "field_name", "field_value",
      "source_kind", "source_locator", "source_column_or_attribute",
      "reference_id", "transformation", "resolution_status"
    )
    if (!identical(colnames(field_provenance), required_provenance)) {
      stop("Field provenance does not match annotation contract v1.")
    }
  }

  out <- matrix(NA_real_, nrow = length(groups), ncol = ncol(expr2),
                dimnames = list(names(groups), colnames(expr2)))
  selected_rows <- rep(NA_character_, length(groups))
  method <- character(length(groups))
  contribution_role <- rep(NA_character_, nrow(ann2))
  group_authority <- rep(NA_character_, length(groups))
  gene_annotation_rows <- vector("list", length(groups))

  j <- 0L
  for (gene_key in names(groups)) {
    j <- j + 1L
    idx <- groups[[gene_key]]
    sub <- expr2[idx, , drop = FALSE]
    selected_local <- NA_integer_
    if (length(idx) == 1L) {
      out[j, ] <- sub[1, ]
      selected_local <- 1L
      selected_rows[j] <- ann2$feature_row_id[idx[1L]]
      method[j] <- "single_feature"
      contribution_role[idx] <- "selected_single_feature"
    } else if (technology == "microarray" && MICROARRAY_GENE_COLLAPSE == "max_mean") {
      feature_means <- rowMeans(sub, na.rm = TRUE)
      feature_means[is.nan(feature_means)] <- -Inf
      tied <- which(feature_means == max(feature_means, na.rm = TRUE))
      local <- tied[order(ann2$feature_row_id[idx[tied]])][1L]
      out[j, ] <- sub[local, ]
      selected_local <- local
      selected_rows[j] <- ann2$feature_row_id[idx[local]]
      method[j] <- "microarray_max_mean_probe"
      contribution_role[idx] <- "not_selected_probe"
      contribution_role[idx[local]] <- "selected_max_mean_probe"
    } else if (technology == "microarray" && MICROARRAY_GENE_COLLAPSE == "mean") {
      out[j, ] <- colMeans(sub, na.rm = TRUE)
      method[j] <- "microarray_probe_mean"
      contribution_role[idx] <- "mean_contributor"
    } else if (technology == "microarray" && MICROARRAY_GENE_COLLAPSE == "none") {
      return(list(expr = NULL, annotation = NULL, provenance = NULL,
                  report = data.frame(note = "Gene-level collapse disabled")))
    } else if (scale_type %in% c(
      "rnaseq_raw_counts", "rnaseq_estimated_counts"
    )) {
      out[j, ] <- colSums(sub, na.rm = TRUE)
      method[j] <- "rnaseq_duplicate_gene_sum"
      contribution_role[idx] <- "sum_contributor"
    } else {
      out[j, ] <- colMeans(sub, na.rm = TRUE)
      method[j] <- "duplicate_abundance_mean"
      contribution_role[idx] <- "mean_contributor"
    }

    group_annotation <- ann2[idx, , drop = FALSE]
    group_authority[j] <- unique_scalar(
      group_annotation$official_symbol_authority
    )
    representative <- if (!is.na(selected_local)) {
      group_annotation[selected_local, , drop = FALSE]
    } else {
      NULL
    }
    group_value <- function(field, representative_dependent = FALSE) {
      if (representative_dependent && !is.null(representative)) {
        return(safe_character(representative[[field]])[1L])
      }
      unique_scalar(group_annotation[[field]])
    }
    contributing_local <- idx[
      is.na(contribution_role[idx]) |
        contribution_role[idx] != "not_selected_probe"
    ]
    contributing_source_ids <- safe_character(
      ann2$original_feature_id[contributing_local]
    )
    missing_source_ids <- is.na(contributing_source_ids) |
      !nzchar(contributing_source_ids)
    contributing_source_ids[missing_source_ids] <-
      ann2$feature_row_id[contributing_local][missing_source_ids]
    group_source_gene_id <- paste(
      unique(contributing_source_ids), collapse = ";"
    )
    gene_annotation_rows[[j]] <- data.frame(
      gene_key = gene_key,
      gene_key_namespace = group_value("gene_key_namespace"),
      gene_key_value = group_value("gene_key_value"),
      official_gene_symbol = group_value("official_gene_symbol"),
      gene_symbol = group_value("gene_symbol"),
      ensembl_gene_id = group_value("ensembl_gene_id"),
      entrez_gene_id = group_value("entrez_gene_id"),
      gene_type = group_value("gene_type"),
      description = group_value(
        "description",
        representative_dependent = identical(technology, "microarray")
      ),
      mapping_status = {
        statuses <- unique(safe_character(group_annotation$mapping_status))
        statuses <- statuses[!is.na(statuses)]
        if (length(statuses) == 1L) {
          statuses
        } else if (all(statuses %in% c("concordant", "reference_mapped"))) {
          "reference_mapped"
        } else {
          NA_character_
        }
      },
      annotation_reference_id = group_value("annotation_reference_id"),
      n_source_features = length(idx),
      source_gene_id = group_source_gene_id,
      stringsAsFactors = FALSE
    )
  }

  gene_ann <- do.call(rbind, gene_annotation_rows)
  rownames(gene_ann) <- gene_ann$gene_key
  report <- data.frame(
    record_type = "gene_group",
    gene_key = names(groups),
    feature_row_id = NA_character_,
    n_features = lengths(groups),
    source_feature_rows = vapply(
      groups,
      function(idx) paste(ann2$feature_row_id[idx], collapse = ";"),
      character(1)
    ),
    selected_feature_row = selected_rows,
    collapse_method = method,
    contribution_roles = vapply(
      groups,
      function(idx) paste(contribution_role[idx], collapse = ";"),
      character(1)
    ),
    stringsAsFactors = FALSE
  )
  excluded <- which(!keep)
  if (length(excluded)) {
    exclusion_report <- data.frame(
      record_type = "excluded_feature",
      gene_key = NA_character_,
      feature_row_id = annotation_df$feature_row_id[excluded],
      n_features = NA_integer_,
      source_feature_rows = NA_character_,
      selected_feature_row = NA_character_,
      collapse_method = NA_character_,
      contribution_roles = NA_character_,
      exclusion_reason = annotation_df$mapping_status[excluded],
      stringsAsFactors = FALSE
    )
    report$exclusion_reason <- NA_character_
    report <- rbind(report, exclusion_report)
  } else {
    report$exclusion_reason <- NA_character_
  }
  contributor_map <- data.frame(
    gene_key = key2,
    feature_row_id = ann2$feature_row_id,
    contribution_role = contribution_role,
    contributor_order = seq_along(key2),
    stringsAsFactors = FALSE
  )
  if (any(is.na(contributor_map$contribution_role)) ||
      anyDuplicated(contributor_map$feature_row_id)) {
    stop("Stable-key collapse contributor map is incomplete or duplicated.")
  }

  gene_provenance_started_at <- Sys.time()
  provenance_join <- NULL
  if (!is.null(field_provenance)) {
    selected_feature_provenance <- field_provenance[
      field_provenance$record_type == "feature" &
        field_provenance$resolution_status == "selected",
      c(
        "record_id", "field_name", "field_value", "source_kind",
        "source_locator", "source_column_or_attribute", "reference_id",
        "transformation", "resolution_status"
      ),
      drop = FALSE
    ]
    colnames(selected_feature_provenance)[
      colnames(selected_feature_provenance) == "record_id"
    ] <- "feature_row_id"
    selected_feature_provenance$provenance_order <-
      seq_len(nrow(selected_feature_provenance))
    provenance_join <- merge(
      contributor_map,
      selected_feature_provenance,
      by = "feature_row_id",
      all = FALSE,
      sort = FALSE
    )
    provenance_join <- provenance_join[
      order(
        provenance_join$contributor_order,
        provenance_join$provenance_order
      ),
      , drop = FALSE
    ]
    rownames(provenance_join) <- NULL
  }

  lineage_summary <- NULL
  if (!is.null(provenance_join) && nrow(provenance_join)) {
    description_lineage <- provenance_join[
      provenance_join$field_name == "description" &
        !is.na(provenance_join$field_value) &
        provenance_join$contribution_role != "not_selected_probe",
      c(
        "gene_key", "field_value", "source_kind", "source_locator",
        "source_column_or_attribute", "reference_id"
      ),
      drop = FALSE
    ]
    description_lineage <- unique(description_lineage)
    if (nrow(description_lineage)) {
      lineage_key <- paste(
        description_lineage$gene_key,
        description_lineage$field_value,
        sep = "\035"
      )
      key_levels <- unique(lineage_key)
      key_index <- match(lineage_key, key_levels)
      key_count <- tabulate(key_index, nbins = length(key_levels))
      first <- !duplicated(lineage_key)
      lineage_summary <- description_lineage[first, , drop = FALSE]
      lineage_summary$lineage_key <- lineage_key[first]
      lineage_summary$n_lineages <- key_count[
        match(lineage_summary$lineage_key, key_levels)
      ]
    }
  }

  reference_fields <- c(
    "official_gene_symbol", "gene_symbol",
    "ensembl_gene_id", "entrez_gene_id", "gene_type"
  )
  gene_provenance_rows <- list()
  for (field in colnames(gene_ann)) {
    # source_gene_id is a projection of the contributing source features, not a
    # reference- or key-derived field, so it has no gene-level provenance row.
    if (field == "source_gene_id") next
    values <- safe_character(gene_ann[[field]])
    keep_field <- which(!is.na(values))
    if (!length(keep_field)) next
    n_field <- length(keep_field)
    is_reference <- field %in% reference_fields
    source_kind <- rep(
      if (is_reference) {
        "reference_snapshot"
      } else {
        "derived_contract_field"
      },
      n_field
    )
    source_locator <- if (is_reference) {
      safe_character(gene_ann$annotation_reference_id[keep_field])
    } else {
      rep("stable_gene_key_v1", n_field)
    }
    source_column_or_attribute <- rep(field, n_field)
    if (field %in% c("official_gene_symbol", "gene_symbol")) {
      # Both GENCODE gene tables carry the official symbol in the gene_name
      # attribute; the authority (HGNC/MGI) is recorded separately.
      source_column_or_attribute[] <- "gene_name"
    } else if (field == "entrez_gene_id") {
      source_column_or_attribute[] <- "entrez_gene_id"
    }
    provenance_reference_id <- if (is_reference) {
      safe_character(gene_ann$annotation_reference_id[keep_field])
    } else {
      rep(NA_character_, n_field)
    }
    transformation <- if (
      field == "description"
    ) {
      ifelse(
        !is.na(selected_rows[keep_field]),
        "representative_feature_selection",
        "stable_key_collapse"
      )
    } else {
      rep("stable_key_collapse", n_field)
    }

    if (field == "description" && !is.null(lineage_summary)) {
      target_key <- paste(
        gene_ann$gene_key[keep_field], values[keep_field], sep = "\035"
      )
      lineage_position <- match(
        target_key, lineage_summary$lineage_key
      )
      has_lineage <- !is.na(lineage_position) &
        lineage_summary$n_lineages[lineage_position] == 1L
      if (any(has_lineage)) {
        position <- lineage_position[has_lineage]
        source_kind[has_lineage] <-
          lineage_summary$source_kind[position]
        source_locator[has_lineage] <-
          lineage_summary$source_locator[position]
        source_column_or_attribute[has_lineage] <-
          lineage_summary$source_column_or_attribute[position]
        provenance_reference_id[has_lineage] <-
          lineage_summary$reference_id[position]
      }
    }
    gene_provenance_rows[[
      length(gene_provenance_rows) + 1L
    ]] <- data.frame(
      record_type = "gene",
      record_id = gene_ann$gene_key[keep_field],
      field_name = field,
      field_value = values[keep_field],
      source_kind = source_kind,
      source_locator = source_locator,
      source_column_or_attribute = source_column_or_attribute,
      reference_id = provenance_reference_id,
      transformation = transformation,
      resolution_status = "selected",
      stringsAsFactors = FALSE
    )
  }
  gene_provenance <- if (length(gene_provenance_rows)) {
    do.call(rbind, gene_provenance_rows)
  } else {
    NULL
  }
  if (!is.null(gene_provenance)) {
    gene_provenance_key <- paste(
      gene_provenance$record_id,
      gene_provenance$field_name,
      sep = "\035"
    )
    if (anyDuplicated(gene_provenance_key)) {
      stop("Gene-level selected provenance is duplicated by gene and field.")
    }
    rownames(gene_provenance) <- NULL
  }
  gene_provenance_elapsed_seconds <- as.numeric(
    difftime(Sys.time(), gene_provenance_started_at, units = "secs")
  )
  list(
    expr = out, annotation = gene_ann,
    provenance = gene_provenance, report = report,
    contributors = contributor_map[, c(
      "gene_key", "feature_row_id", "contribution_role"
    ), drop = FALSE],
    timing = list(
      gene_provenance_elapsed_seconds =
        gene_provenance_elapsed_seconds
    )
  )
}

log_stage("Determining expression scale and gene-level applicability...")
context_text <- paste(
  c(colnames(expr), selected_source_name),
  collapse = " "
)
authoritative_scale_text <- if (selected_source == "ncbi_geo_uniform_counts") {
  "NCBI uniformly computed raw counts generated with featureCounts"
} else if (
  selected_source == "validated_supplementary_table" &&
  selected_scale_candidate_specific
) {
  selected_scale_authoritative_text
} else {
  paste(
    study_class$processing_text, study_class$assay_metadata_text,
    study_class$object_metadata_text,
    collapse = " "
  )
}
initial_authoritative_scale_text <- authoritative_scale_text
selected_scale_evidence_bundle <-
  assemble_expression_scale_evidence_bundle(
    scope_id = paste0("PR-01:selected:", gse_id, ":", selected_source),
    source_type = selected_source,
    source_identity = matrix_integrity_fact$source_identity,
    technology = study_class$technology,
    context_text = context_text,
    authoritative_text = initial_authoritative_scale_text,
    candidate_specific_authoritative = selected_scale_candidate_specific,
    sample_description_evidence = NULL,
    gsm_value_evidence = NULL
  )
selected_scale_fact <- derive_expression_scale_fact(
  matrix_integrity_fact, selected_scale_evidence_bundle
)
selected_scale_validation <- validate_expression_scale_fact(
  selected_scale_fact, matrix_integrity_fact,
  selected_scale_evidence_bundle
)
if (!isTRUE(selected_scale_validation$valid)) {
  stop("Selected expression matrix received an invalid scale fact.")
}
sample_description_log2_consensus <-
  extract_complete_log2_description_consensus(sample_metadata_out)
if (nrow(sample_description_log2_consensus)) {
  staged_scale_evidence_bundle <-
    assemble_expression_scale_evidence_bundle(
      scope_id = paste0(
        "PR-01:selected:", gse_id, ":", selected_source,
        ":sample-description"
      ),
      source_type = selected_source,
      source_identity = matrix_integrity_fact$source_identity,
      technology = study_class$technology,
      context_text = context_text,
      authoritative_text = initial_authoritative_scale_text,
      candidate_specific_authoritative = selected_scale_candidate_specific,
      sample_description_evidence = sample_description_log2_consensus,
      gsm_value_evidence = NULL
    )
  staged_scale_fact <- derive_expression_scale_fact(
    matrix_integrity_fact, staged_scale_evidence_bundle
  )
  staged_scale_validation <- validate_expression_scale_fact(
    staged_scale_fact, matrix_integrity_fact,
    staged_scale_evidence_bundle
  )
  if (!isTRUE(staged_scale_validation$valid)) {
    stop("Staged sample-description evidence produced an invalid scale fact.")
  }
  selected_scale_evidence_bundle <- staged_scale_evidence_bundle
  selected_scale_fact <- staged_scale_fact
  authoritative_scale_text <- paste(
    initial_authoritative_scale_text,
    paste(sample_description_log2_consensus$text, collapse = " ")
  )
}
primary_quantile_metadata <- grepl(
  quantile_normalization_pattern,
  tolower(authoritative_scale_text %||% "")
)

gsm_value_description_status <- "not_requested"
gsm_value_description_consensus <- NA_character_
gsm_value_description_consensus_log2 <- FALSE
gsm_value_description_consensus_quantile <- FALSE
gsm_value_description_used <- FALSE
gsm_value_description_n_expected <- nrow(sample_mapping)
gsm_value_description_n_confirmed <- 0L
gsm_value_description_audit_path <- NA_character_
quantile_linear_assessment_status <- "not_evaluated"

gsm_fallback_needed <-
  study_class$technology == "microarray" &&
  selected_source == "series_matrix" &&
    selected_scale_fact$confidence == "low"

if (isTRUE(gsm_fallback_needed)) {
  log_message(
    "INFO",
    "Primary metadata left the microarray scale at low confidence; ",
    "inspecting all matched GSM VALUE definitions."
  )
  gsm_value_result <- retrieve_gsm_value_descriptions(
    sample_mapping,
    file.path(dirs$source, "gsm_value_description")
  )
  gsm_value_description_audit_path <- file.path(
    dirs$reports, paste0(gse_id, "_GSM_value_description_audit.tsv")
  )
  write_tsv(gsm_value_result$audit, gsm_value_description_audit_path)

  gsm_summary <- gsm_value_result$summary
  gsm_value_description_status <- gsm_summary$status
  gsm_value_description_consensus <- gsm_summary$consensus
  gsm_value_description_n_expected <- gsm_summary$n_expected
  gsm_value_description_n_confirmed <- gsm_summary$n_confirmed

  if (isTRUE(gsm_summary$complete_consensus)) {
    gsm_value_description_consensus_log2 <- grepl(
      log2_metadata_pattern,
      tolower(gsm_value_description_consensus)
    )
    gsm_value_description_consensus_quantile <- grepl(
      quantile_normalization_pattern,
      tolower(gsm_value_description_consensus)
    )
    gsm_scale_evidence_bundle <-
      assemble_expression_scale_evidence_bundle(
      scope_id = paste0(
        "PR-01:selected:", gse_id, ":", selected_source, ":gsm-value"
      ),
      source_type = selected_source,
      source_identity = matrix_integrity_fact$source_identity,
      technology = study_class$technology,
      context_text = context_text,
      authoritative_text = initial_authoritative_scale_text,
      candidate_specific_authoritative =
        selected_scale_candidate_specific,
      sample_description_evidence = if (
        nrow(sample_description_log2_consensus)
      ) sample_description_log2_consensus else NULL,
      gsm_value_evidence = gsm_summary
    )
    gsm_scale_fact <- derive_expression_scale_fact(
      matrix_integrity_fact, gsm_scale_evidence_bundle
    )
    gsm_scale_validation <- validate_expression_scale_fact(
      gsm_scale_fact, matrix_integrity_fact,
      gsm_scale_evidence_bundle
    )
    if (!isTRUE(gsm_scale_validation$valid)) {
      stop("Staged GSM VALUE evidence produced an invalid scale fact.")
    }
    if (isTRUE(gsm_value_description_consensus_log2)) {
      quantile_linear_assessment_status <- "not_evaluated_log2_consensus"
      if (gsm_scale_fact$type == "microarray_processed_log_like" &&
          gsm_scale_fact$confidence == "high") {
        selected_scale_evidence_bundle <- gsm_scale_evidence_bundle
        selected_scale_fact <- gsm_scale_fact
        gsm_value_description_status <- "complete_log2_consensus_used"
        gsm_value_description_used <- TRUE
      } else {
        gsm_value_description_status <-
          "complete_log2_consensus_numeric_mismatch"
      }
    } else if (isTRUE(gsm_value_description_consensus_quantile)) {
      quantile_linear_assessment_status <-
        gsm_scale_fact$status
      if (identical(gsm_scale_fact$status, "eligible")) {
        selected_scale_evidence_bundle <- gsm_scale_evidence_bundle
        selected_scale_fact <- gsm_scale_fact
        gsm_value_description_status <-
          "complete_quantile_linear_consensus_used"
        gsm_value_description_used <- TRUE
      } else {
        gsm_value_description_status <- paste0(
          "complete_quantile_consensus_",
          gsm_scale_fact$status
        )
      }
    } else if (
      gsm_scale_fact$type %in% c(
        "nanostring_normalized_counts",
        "microarray_percentile_scaled_linear_intensity"
      ) && identical(gsm_scale_fact$confidence, "high")
    ) {
      # The complete GSM VALUE consensus established one of the two approved
      # controlled scales through the existing authority. Use that fact; the
      # type-specific evidence is retained in the scale fact and data report.
      selected_scale_evidence_bundle <- gsm_scale_evidence_bundle
      selected_scale_fact <- gsm_scale_fact
      gsm_value_description_used <- TRUE
      gsm_value_description_status <- if (identical(
        gsm_scale_fact$type, "nanostring_normalized_counts"
      )) {
        "complete_nanostring_normalized_consensus_used"
      } else {
        "complete_percentile_linear_consensus_used"
      }
      quantile_linear_assessment_status <-
        "not_evaluated_non_quantile_consensus"
    } else {
      gsm_value_description_status <- "complete_non_log2_consensus"
      quantile_linear_assessment_status <-
        "not_evaluated_non_quantile_consensus"
    }
  } else {
    quantile_linear_assessment_status <-
      "not_evaluated_incomplete_consensus"
  }

  log_message(
    "INFO", "GSM VALUE-description fallback status: ",
    gsm_value_description_status, "; confirmed ",
    gsm_value_description_n_confirmed, "/",
    gsm_value_description_n_expected,
    "; quantile-linear assessment: ",
    quantile_linear_assessment_status
  )
}

selected_assessment_evidence <- list(
  mode = "scale_minimum",
  source_identity = matrix_integrity_fact$source_identity,
  gsm_value_description_status = gsm_value_description_status
)
selected_candidate_identity <- paste0(
  selected_source, ":", selected_source_name
)
selected_candidate_context <- paste0(
  "PR-01:selected:", gse_id, ":", selected_source
)
if (identical(selected_source, "series_matrix")) {
  selected_candidate_assessment <- derive_candidate_local_assessment(
    selected_candidate_identity, selected_candidate_context, "PR-01",
    selected_parsed_candidate, sample_mapping_fact, matrix_integrity_fact,
    selected_scale_fact, selected_scale_evidence_bundle,
    selected_assessment_evidence
  )
  selected_assessment_validation <- validate_candidate_local_assessment(
    selected_candidate_assessment, selected_candidate_identity,
    selected_candidate_context, "PR-01", selected_parsed_candidate,
    sample_mapping_fact, matrix_integrity_fact, selected_scale_fact,
    selected_scale_evidence_bundle, selected_assessment_evidence
  )
  if (!isTRUE(selected_assessment_validation$valid)) {
    stop("Selected expression matrix received an invalid local assessment.")
  }
  if (!identical(selected_candidate_assessment$outcome, "accepted")) {
    stop(new_scientific_review_condition(
      paste(selected_candidate_assessment$reasons, collapse = " | ")
    ))
  }
  pr01_member_assessments <- list()
  pr01_member_assessments[[selected_candidate_identity]] <-
    selected_candidate_assessment
  pr01_aggregate_evidence <- list(
    mode = "platform_candidate_set",
    platform_records = data.frame(
      member_identity = selected_candidate_identity,
      platform_id = selected_source_name,
      status = selected_candidate_assessment$outcome,
      stringsAsFactors = FALSE
    ),
    authoritative_metadata_platforms = selected_source_name
  )
  pr01_scope_identity <- paste0("PR-01:selected-candidate-set:", gse_id)
  pr01_aggregate_fact <- derive_aggregate_consistency_fact(
    pr01_scope_identity, "candidate_set", "PR-01",
    pr01_member_assessments, pr01_aggregate_evidence
  )
  pr01_aggregate_validation <- validate_aggregate_consistency_fact(
    pr01_aggregate_fact, pr01_scope_identity, "candidate_set", "PR-01",
    pr01_member_assessments, pr01_aggregate_evidence
  )
  if (!isTRUE(pr01_aggregate_validation$valid)) {
    stop("Final PR-01 Owner B binding is invalid.")
  }
  pr01_owner_a_binding <- paste0("A::", selected_candidate_context)
  pr01_owner_a_contexts <- list()
  pr01_owner_a_contexts[[pr01_owner_a_binding]] <-
    bind_owner_a_resolution_context(
      pr01_owner_a_binding, selected_candidate_assessment,
      selected_parsed_candidate, sample_mapping_fact, matrix_integrity_fact,
      selected_scale_fact, selected_scale_evidence_bundle,
      selected_assessment_evidence
    )
  pr01_member_bindings <- stats::setNames(
    pr01_owner_a_binding, selected_candidate_identity
  )
  pr01_owner_b_binding <- paste0("B::", pr01_scope_identity)
  pr01_owner_b_contexts <- list()
  pr01_owner_b_contexts[[pr01_owner_b_binding]] <-
    bind_owner_b_resolution_context(
      pr01_owner_b_binding, pr01_aggregate_fact, pr01_member_bindings,
      pr01_aggregate_evidence
    )
  pr01_source_records <- data.frame(
    selection_scope_id = pr01_scope_identity, unit_ordinal = 1L,
    unit_id = NA_character_, member_identity = selected_candidate_identity,
    candidate_identity = selected_source_name, source_url = NA_character_,
    archive_member_path = NA_character_, source_sha256 = NA_character_,
    inventory_provenance = "selected_series_matrix_object",
    stringsAsFactors = FALSE
  )
  pr01_observations <- new_route_observation(
    "PR01_FINAL_ASSESSMENT", "PR-01", "VALIDATION", "accepted",
    "accepted", "The final PR-01 candidate-local and singleton facts passed."
  )
  pr01_history <- empty_route_evaluation_history()
  pr01_directive <- derive_route_source_evaluation_directive(
    gse_id, "microarray", "INITIAL", pr01_owner_a_contexts,
    pr01_owner_b_contexts, pr01_observations, pr01_source_records,
    pr01_history, route_source_ordering_context()
  )
  pr01_directive_validation <- validate_route_source_evaluation_directive(
    pr01_directive, gse_id, "microarray", "INITIAL",
    pr01_owner_a_contexts, pr01_owner_b_contexts, pr01_observations,
    pr01_source_records, pr01_history, route_source_ordering_context()
  )
  if (!isTRUE(pr01_directive_validation$valid)) {
    stop("Final PR-01 Owner C directive is invalid.")
  }
  pr01_history <- append_route_evaluation_history(
    pr01_history, pr01_directive
  )
  execute_route_source_evaluation_directive(pr01_directive, list())
  route_source_resolution_fact <- derive_route_source_resolution_fact(
    gse_id, "microarray", "INITIAL", pr01_owner_a_contexts,
    pr01_owner_b_contexts, pr01_observations, pr01_source_records,
    pr01_history, route_source_ordering_context()
  )
  pr01_fact_validation <- validate_route_source_resolution_fact(
    route_source_resolution_fact, gse_id, "microarray", "INITIAL",
    pr01_owner_a_contexts, pr01_owner_b_contexts, pr01_observations,
    pr01_source_records, pr01_history, route_source_ordering_context()
  )
  if (!isTRUE(pr01_fact_validation$valid)) {
    stop("Final PR-01 Owner C fact is invalid.")
  }
} else {
  selected_candidate_assessment <- route_candidate_assessment
}
failure_context$expression_scale <- selected_scale_fact$type

feature_type <- infer_feature_type(annotation_std, study_class$technology)
gene_collapse_started_at <- Sys.time()
log_message(
  "INFO", "Stable-key gene collapse started: eligible_features=",
  sum(!is.na(choose_gene_key(annotation_std))),
  "; feature_type=", feature_type,
  "; scale_type=", selected_scale_fact$type
)
collapsed <- collapse_expression(
  expr, annotation_std, study_class$technology, selected_scale_fact$type,
  feature_type,
  field_provenance = annotation_field_provenance
)
gene_collapse_elapsed_seconds <- as.numeric(
  difftime(Sys.time(), gene_collapse_started_at, units = "secs")
)
gene_provenance_elapsed_seconds <- if (
  is.list(collapsed$timing) &&
  !is.null(collapsed$timing$gene_provenance_elapsed_seconds)
) {
  collapsed$timing$gene_provenance_elapsed_seconds
} else {
  NA_real_
}
log_message(
  "INFO", "Stable-key gene collapse completed: elapsed_seconds=",
  format(round(gene_collapse_elapsed_seconds, 3), nsmall = 3),
  "; gene_provenance_elapsed_seconds=",
  if (is.na(gene_provenance_elapsed_seconds)) {
    "not_applicable"
  } else {
    format(round(gene_provenance_elapsed_seconds, 3), nsmall = 3)
  },
  "; gene_rows=",
  if (is.null(collapsed$expr)) 0L else nrow(collapsed$expr)
)
gene_level_identifier <- "not_generated"
if (!is.null(collapsed$expr)) {
  if (!is.null(selected_parsed_candidate)) {
    matrix_integrity_fact <- derive_matrix_integrity_fact(
      selected_parsed_candidate, sample_mapping_fact,
      matrix_integrity_fact$variant
    )
  }
  collapsed_keys <- safe_character(collapsed$annotation$gene_key)
  valid_gene_key_contract <-
    length(collapsed_keys) == nrow(collapsed$expr) &&
    !any(is.na(collapsed_keys) | !nzchar(collapsed_keys)) &&
    !anyDuplicated(collapsed_keys) &&
    identical(unname(rownames(collapsed$expr)), unname(collapsed_keys))
  if (!isTRUE(valid_gene_key_contract)) {
    stop(
      "Gene-level output contract failed: matrix row names must be complete, ",
      "unique stable gene keys that exactly match gene_expression_matrix.tsv."
    )
  }
  gene_level_identifier <- "stable_gene_key_v1"
}

gene_level_generated <- !is.null(collapsed$expr)
sample_count <- ncol(expr)
feature_row_count <- nrow(expr)
gene_row_count <- if (isTRUE(gene_level_generated)) {
  nrow(collapsed$expr)
} else {
  NA_integer_
}
feature_dimensions <- c(feature_row_count, sample_count)
gene_dimensions <- if (isTRUE(gene_level_generated)) {
  c(gene_row_count, sample_count)
} else {
  NULL
}
approved_annotation_reference_missing <-
  !is.null(annotation_snapshot_spec) &&
  identical(annotation_snapshot_status, "missing")
annotation_reference_filename <- if (is.null(annotation_snapshot_spec)) {
  NA_character_
} else {
  basename(annotation_snapshot_spec$snapshot_path)
}
annotation_reference_sha256 <- if (
  identical(annotation_snapshot_status, "available")
) {
  annotation_snapshot$manifest$file_sha256
} else {
  NA_character_
}
annotation_manifest_id <- if (
  identical(annotation_machine_status, "NOT_APPLICABLE")
) {
  NA_character_
} else {
  ANNOTATION_REFERENCE_ID
}
annotation_manifest_release <- if (
  identical(annotation_machine_status, "NOT_APPLICABLE")
) {
  NA_character_
} else {
  annotation_reference_release
}
gene_machine_status <- if (isTRUE(gene_level_generated)) {
  "GENERATED"
} else if (identical(annotation_machine_status, "MISSING_REQUIRED")) {
  "NOT_GENERATED_MISSING_REFERENCE"
} else {
  "NOT_APPLICABLE"
}
failure_context$gene_row_count <- gene_row_count
failure_context$gene_level_status <- gene_machine_status

# ============================================================================
# SECTION 11. OUTPUTS, PROVENANCE, AND FINAL PUBLICATION
# ============================================================================
#
# PURPOSE
#   Write validated scientific outputs and audit records, then publish the
#   complete staging project atomically to its final location.
#
# SCIENTIFIC OUTPUTS
#   Expression writers require complete unique row IDs and sample labels. The
#   source-scale feature matrix is always traceable. Gene-level expression,
#   annotation, collapse reports and a log2 visualization copy are written only
#   when applicable. The visualization copy never replaces the original scale.
#
# PROVENANCE
#   README.md summarizes the run for users. The canonical run/QC/configuration
#   and artifact records, package/API tables, session information,
#   source/mapping reports, log and exact script copy record how the result was
#   produced.
#
# FINALIZATION ORDER
#   1. Write data, reports and provenance.
#   2. Close the final log and replace RUNNING with SUCCESS.
#   3. Write and validate the deterministic SHA-256 artifact inventory.
#   4. Archive an existing result only when replacement was approved.
#   5. Rename the completed staging directory to the final project path.
#
# This order prevents a partial directory from appearing as a final result. If
# publication fails after archival, the workflow attempts to restore the prior
# project.
#
# SAFE STOP / USER INTERPRETATION
#   Missing identifiers, write failures, unexpected existing projects, archive
#   failures or publication failures stop finalization and trigger Section 1
#   cleanup. Only the finalized project containing SUCCESS is valid for use.
#   SUCCESS confirms workflow completion, not the scientific quality of the
#   original GEO study or downstream interpretation.
# ----------------------------------------------------------------------------
build_review_notes <- function(
    technology, gene_level_generated, gene_level_features_excluded,
    annotation_conflict_count, annotation_ambiguous_count,
    annotation_unmapped_count, gene_level_duplicate_groups,
    collapse_methods = character(),
    source_fallback_activated = FALSE,
    approved_annotation_reference_missing = FALSE) {
  technology <- tolower(reporting_scalar_text(technology, "technology"))
  if (!technology %in% c("rnaseq", "microarray")) {
    stop("Review Notes received an unsupported technology.")
  }
  if (!is.logical(gene_level_generated) ||
      length(gene_level_generated) != 1L ||
      is.na(gene_level_generated)) {
    stop("Review Notes gene-level status must be one logical value.")
  }
  if (!is.logical(source_fallback_activated) ||
      length(source_fallback_activated) != 1L ||
      is.na(source_fallback_activated)) {
    stop("Review Notes fallback status must be one logical value.")
  }
  if (!is.logical(approved_annotation_reference_missing) ||
      length(approved_annotation_reference_missing) != 1L ||
      is.na(approved_annotation_reference_missing)) {
    stop("Review Notes annotation-reference status must be one logical value.")
  }
  excluded <- reporting_nonnegative_count(
    gene_level_features_excluded, "excluded feature"
  )
  conflict <- reporting_nonnegative_count(
    annotation_conflict_count, "conflicting feature"
  )
  ambiguous <- reporting_nonnegative_count(
    annotation_ambiguous_count, "ambiguous feature"
  )
  unmapped <- reporting_nonnegative_count(
    annotation_unmapped_count, "unmapped feature"
  )
  duplicate_groups <- reporting_nonnegative_count(
    gene_level_duplicate_groups, "duplicate stable-key group"
  )
  collapse_methods <- sort(unique(as.character(collapse_methods)))
  collapse_methods <- collapse_methods[
    !is.na(collapse_methods) & nzchar(collapse_methods)
  ]

  notes <- character()
  missing_reference_prevented_gene_level <-
    isTRUE(approved_annotation_reference_missing) &&
    !isTRUE(gene_level_generated)
  if (isTRUE(source_fallback_activated)) {
    notes <- c(
      notes,
      paste0(
        "The NCBI uniformly computed count matrix did not cover the complete ",
        "authoritative GEO sample roster, so the uniquely validated ",
        "author-supplied matrix was used."
      )
    )
  }
  if (missing_reference_prevented_gene_level) {
    notes <- c(
      notes,
      "The approved fixed annotation reference was not available for this run.",
      paste0(
        "A gene-level matrix was therefore not generated; feature-level ",
        "outputs were retained."
      )
    )
  }
  if (!isTRUE(gene_level_generated) &&
      !isTRUE(approved_annotation_reference_missing) &&
      excluded > 0L) {
    notes <- c(
      notes,
      paste0(
        "No source features had an eligible stable gene key under the ",
        "approved annotation contract."
      ),
      paste0(
        "A gene-level matrix was therefore not generated; feature-level ",
        "outputs were retained."
      )
    )
  }
  if (isTRUE(gene_level_generated) && excluded > 0L) {
    reason_parts <- c(
      if (unmapped > 0L) {
        paste0(format_reporting_count(unmapped), " unmapped")
      } else NULL,
      if (ambiguous > 0L) {
        paste0(format_reporting_count(ambiguous), " ambiguous")
      } else NULL,
      if (conflict > 0L) {
        paste0(format_reporting_count(conflict), " conflicting")
      } else NULL
    )
    reason_text <- if (length(reason_parts)) {
      paste0(" (", paste(reason_parts, collapse = ", "), ")")
    } else {
      ""
    }
    notes <- c(
      notes,
      paste0(
        format_reporting_count(excluded),
        " source features were not included in the gene-level matrix",
        reason_text,
        "; they remain available in the feature-level expression and ",
        "feature-annotation outputs."
      )
    )
  }
  if (isTRUE(gene_level_generated) && duplicate_groups > 0L) {
    collapse_note <- if (
      "rnaseq_duplicate_gene_sum" %in% collapse_methods
    ) {
      paste0(
        format_reporting_count(duplicate_groups),
        " duplicate stable-gene groups were summed to produce gene-level ",
        "raw counts."
      )
    } else if ("duplicate_abundance_mean" %in% collapse_methods) {
      paste0(
        format_reporting_count(duplicate_groups),
        " duplicate stable-gene groups were averaged to produce the ",
        "gene-level abundance matrix."
      )
    } else if ("microarray_max_mean_probe" %in% collapse_methods) {
      paste0(
        format_reporting_count(duplicate_groups),
        " stable-gene groups had multiple probes; the probe with the highest ",
        "mean expression was selected as the representative."
      )
    } else if ("microarray_probe_mean" %in% collapse_methods) {
      paste0(
        format_reporting_count(duplicate_groups),
        " stable-gene groups had multiple probes whose values were averaged."
      )
    } else {
      stop(
        "Review Notes cannot describe duplicate groups without the actual ",
        "aggregation method."
      )
    }
    notes <- c(notes, collapse_note)
  }

  list(
    notes = notes,
    note_count = length(notes),
    action_required = if (missing_reference_prevented_gene_level) {
      paste0(
        "Provide the approved annotation reference and rerun if a ",
        "standardized gene-level matrix is required."
      )
    } else if (length(notes)) {
      "Review notes below"
    } else {
      "None"
    },
    readme_lines = c(
      "## Review Notes",
      "",
      if (length(notes)) {
        paste0("- ", notes)
      } else {
        "No review notes were generated for this run."
      }
    )
  )
}

scope_and_limitations_report_lines <- function(pipeline_version) {
  pipeline_version <- reporting_scalar_text(
    pipeline_version, "pipeline version"
  )
  c(
    "# SOP-GEO-001 scope and limitations",
    "",
    paste0("- Generated by pipeline version: ", pipeline_version),
    "",
    "This file records the complete general scope and limitations text retained with the project.",
    "",
    "## General scope and limitations",
    "",
    "- Technology classification treats structured sample and Series assay fields as direct evidence, platform and matrix properties as independent corroboration, and Series title, abstract and design wording as narrative evidence only. Narrative mentions cannot create a direct conflict or override the opposing technology's direct assay evidence.",
    "- For each RNA-seq expression unit, the workflow prioritizes NCBI GEO uniformly computed RNA-seq counts followed by one validated author source; RNA-seq Series Matrix expression is forbidden.",
    "- GEOquery RNA-seq availability information is advisory; standardized counts are available only when direct link inspection establishes one raw-count file and one annotation file.",
    "- NCBI standardized-count sample coverage must match the authoritative full-Series sample roster before and after matrix retrieval. Only the existing narrowly defined incomplete-coverage result may continue to independent author-table validation; other validation failures remain blocking.",
    "- Supplementary-file ranking distinguishes plausible expression tables from assay-level raw files using the existing filename and descriptor rules. Ranking does not itself validate a matrix.",
    "- Every selected expression matrix must form a complete one-to-one mapping with GEO sample metadata.",
    "- A non-canonical metadata identity field is used only when that one field has complete, non-missing, unique values and exact case-sensitive matches for every sample.",
    "- Expression columns use matched metadata titles as readable labels. Titles are not inferred experimental-group assignments; missing or duplicate titles retain stable identifiers.",
    "- Gene-level expression contains only rows eligible under the stable-gene-key contract. The as-downloaded table retains source feature order and numeric values.",
    "- Human and mouse official symbols and stable identifiers are resolved only from the verified GENCODE v36/M25 gene tables; no live annotation or reference-download fallback is used.",
    "- Affymetrix gene-assignment text is used only under the existing strict unique-symbol parsing rule; multi-symbol and malformed assignments remain excluded and audited.",
    "- MAS 5.0 Series Matrix values are accepted as processed linear microarray intensity only when the existing metadata and value-profile evidence agree.",
    "- Quantile normalization is a normalization method and is not, by itself, evidence of log transformation.",
    "- Quantile-normalized linear microarray values require the existing concordant processing metadata, complete sample-value description and value-profile evidence.",
    "- Submitter-normalized NanoString/nCounter gene counts are a distinct controlled scale: they require explicit NanoString assay identity, recorded submitter normalization processing, submitted normalized-count VALUE wording, a complete study-wide sample consensus and a consistent non-negative abundance profile. They are neither raw RNA-seq counts nor microarray fluorescence intensity, and raw RCC processing is outside this product.",
    "- Percentile/channel-scaled linear microarray signal intensity is a distinct controlled scale: it requires explicit percentile-scaling evidence, a complete study-wide sample consensus, the supported microarray Series Matrix context and the existing conservative linear-intensity profile. Percentile scaling is not quantile normalization, raw intensity or log-transformed expression.",
    "- When primary metadata leave a microarray Series Matrix at low scale confidence, sample VALUE descriptions are used only under the existing complete study-wide consensus contract.",
    "- FASTQ, CEL, IDAT, RCC and other assay-level raw files require a separate technology-specific SOP."
  )
}

write_scope_and_limitations_report <- function(
    pipeline_version, path, write_lines_fn = writeLines) {
  if (!is.function(write_lines_fn)) {
    stop("Scope-and-limitations writer dependency must be a function.")
  }
  path <- reporting_scalar_text(path, "scope-and-limitations path")
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  write_lines_fn(scope_and_limitations_report_lines(pipeline_version), path)
  if (!file.exists(path)) {
    stop("Scope-and-limitations report was not written.")
  }
  invisible(path)
}

validate_expression_output <- function(
    expr_matrix, output_sample_names,
    integrity_fact = NULL, validated_mapping_fact = NULL) {
  expr_matrix <- as.matrix(expr_matrix)
  if (!is.null(integrity_fact) || !is.null(validated_mapping_fact)) {
    integrity_validation <- validate_matrix_integrity_fact(
      integrity_fact, validated_mapping_fact
    )
    if (!isTRUE(integrity_validation$valid) ||
        !identical(integrity_fact$matrix, expr_matrix)) {
      stop("Expression output received a stale matrix integrity fact.")
    }
  }
  if (length(output_sample_names) != ncol(expr_matrix)) {
    stop("Output sample-label count does not match expression-matrix columns.")
  }
  if (any(is.na(output_sample_names) | !nzchar(output_sample_names)) ||
      anyDuplicated(output_sample_names)) {
    stop("Expression output requires complete, unique sample labels.")
  }
  row_ids <- rownames(expr_matrix)
  if (is.null(row_ids) || length(row_ids) != nrow(expr_matrix) ||
      any(is.na(row_ids) | !nzchar(row_ids)) || anyDuplicated(row_ids)) {
    stop("Expression output requires complete, unique row identifiers.")
  }
  invisible(expr_matrix)
}

write_feature_expression <- function(
    expr_matrix, path, output_sample_names,
    integrity_fact = NULL, validated_mapping_fact = NULL,
    source_feature_ids = NULL) {
  validate_expression_output(
    expr_matrix, output_sample_names,
    integrity_fact, validated_mapping_fact
  )
  expr_out <- expr_matrix
  colnames(expr_out) <- output_sample_names
  # Feature-level matrices use source_feature_id for the exact original source
  # feature identity. A repeated raw identifier stays repeated here; the unique
  # internal row key (possibly carrying a make.unique suffix) exists only in the
  # annotation mapping artifact as feature_row_id.
  if (is.null(source_feature_ids)) {
    source_feature_ids <- rownames(expr_out)
  }
  source_feature_ids <- as.character(source_feature_ids)
  if (length(source_feature_ids) != nrow(expr_out) ||
      anyNA(source_feature_ids) || any(!nzchar(source_feature_ids))) {
    stop("Feature output requires one original source feature ID per row.")
  }
  out <- data.frame(row_identifier = source_feature_ids, expr_out,
                    check.names = FALSE, stringsAsFactors = FALSE)
  colnames(out)[1] <- "source_feature_id"
  write_tsv(out, path)
}

write_gene_expression <- function(expr_matrix, gene_annotation, path,
                                  output_sample_names) {
  validate_expression_output(expr_matrix, output_sample_names)
  required_gene_annotation <- c(
    "gene_key", "gene_key_namespace", "gene_key_value",
    "official_gene_symbol", "gene_symbol", "ensembl_gene_id",
    "entrez_gene_id", "gene_type", "description", "mapping_status",
    "annotation_reference_id", "n_source_features", "source_gene_id"
  )
  if (!identical(colnames(gene_annotation), required_gene_annotation)) {
    stop("Gene annotation does not match annotation contract v1.")
  }
  match_rows <- match(rownames(expr_matrix), gene_annotation$gene_key)
  if (any(is.na(match_rows)) || anyDuplicated(gene_annotation$gene_key)) {
    stop("Gene expression and annotation do not align by gene_key.")
  }
  gene_annotation <- gene_annotation[match_rows, , drop = FALSE]
  expr_out <- expr_matrix
  colnames(expr_out) <- output_sample_names
  # Approved common gene-level layout: the contributing source gene IDs, the
  # reference-derived annotation, then the sample columns. gene_key remains the
  # internal machine identity and is retained in the mapping artifact.
  out <- data.frame(
    source_gene_id = gene_annotation$source_gene_id,
    official_gene_symbol = gene_annotation$official_gene_symbol,
    entrez_gene_id = gene_annotation$entrez_gene_id,
    ensembl_gene_id = gene_annotation$ensembl_gene_id,
    gene_type = gene_annotation$gene_type,
    expr_out,
    check.names = FALSE,
    stringsAsFactors = FALSE
  )
  write_tsv(out, path)
}

log_stage("Writing, validating, and publishing outputs...")
if (length(stage1_multi_unit_payload) > 1L) {
  stage1_unit_temp_root <- tempfile(paste0(gse_id, "_resolved_units_"))
  dir.create(stage1_unit_temp_root, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(stage1_unit_temp_root, recursive = TRUE, force = TRUE), add = TRUE)
  resolved_units <- vector("list", length(stage1_multi_unit_payload))
  combined_mappings <- vector("list", length(stage1_multi_unit_payload))
  selected_unit_sources <- character()
  resolve_unit_species <- function(organism_boundary) {
    raw <- paste(as.character(organism_boundary), collapse = " ")
    tokens <- trimws(unlist(strsplit(raw, "|", fixed = TRUE)))
    tokens <- tolower(trimws(tokens))
    tokens <- unique(tokens[nzchar(tokens)])
    normalized_organism <- paste(tokens, collapse = " | ")
    if (!length(tokens)) {
      return(list(
        organism = trimws(raw),
        normalized_organism = normalized_organism,
        species = NA_character_,
        taxid = NA_integer_,
        species_status = "unknown_conflict",
        safe = FALSE,
        unsafe_reason = "EXPRESSION_UNIT_SPECIES_UNRESOLVED"
      ))
    }
    human_tokens <- tokens %in% c("homo sapiens", "human", "9606")
    mouse_tokens <- tokens %in% c("mus musculus", "mouse", "10090")
    unknown_tokens <- tokens %in% c(
      "na", "unknown", "unknown-conflicting-organism",
      "not available", "unresolved", "conflict", "mixed",
      "multiple species"
    ) | grepl("unknown|unresolved|not available|conflict|mixed|multiple species",
              tokens, perl = TRUE)
    numeric_tokens <- grepl("^[0-9]+$", tokens)
    other_tokens <- tokens[!human_tokens & !mouse_tokens & !unknown_tokens &
                             !numeric_tokens]
    other_taxids <- tokens[numeric_tokens & !human_tokens & !mouse_tokens]
    human_evidence <- any(human_tokens)
    mouse_evidence <- any(mouse_tokens)
    other_evidence <- length(other_tokens) > 0L || length(other_taxids) > 0L
    unknown_evidence <- any(unknown_tokens)
    conflict <- (human_evidence && mouse_evidence) ||
      (unknown_evidence && (human_evidence || mouse_evidence || other_evidence)) ||
      (human_evidence && other_evidence) ||
      (mouse_evidence && other_evidence)
    if (!human_evidence && !mouse_evidence && !other_evidence) {
      return(list(
        organism = trimws(raw),
        normalized_organism = normalized_organism,
        species = NA_character_,
        taxid = NA_integer_,
        species_status = "unknown_conflict",
        safe = FALSE,
        unsafe_reason = "EXPRESSION_UNIT_SPECIES_UNRESOLVED"
      ))
    }
    if (conflict) {
      return(list(
        organism = trimws(raw),
        normalized_organism = normalized_organism,
        species = NA_character_,
        taxid = NA_integer_,
        species_status = "unknown_conflict",
        safe = FALSE,
        unsafe_reason = "EXPRESSION_UNIT_SPECIES_UNRESOLVED"
      ))
    }
    if (human_evidence) {
      return(list(
        organism = "Homo sapiens",
        normalized_organism = normalized_organism,
        species = "human",
        taxid = 9606L,
        species_status = "human",
        safe = TRUE,
        unsafe_reason = NA_character_
      ))
    }
    if (mouse_evidence) {
      return(list(
        organism = "Mus musculus",
        normalized_organism = normalized_organism,
        species = "mouse",
        taxid = 10090L,
        species_status = "mouse",
        safe = TRUE,
        unsafe_reason = NA_character_
      ))
    }
    known_taxid <- if (length(other_taxids) == 1L) {
      as.integer(other_taxids[[1L]])
    } else {
      NA_integer_
    }
    list(
      organism = if (length(other_tokens)) {
        paste(other_tokens, collapse = " ")
      } else {
        trimws(raw)
      },
      normalized_organism = normalized_organism,
      species = NA_character_,
      taxid = known_taxid,
      species_status = "known_other",
      safe = TRUE,
      unsafe_reason = NA_character_
    )
  }
  unit_reference_snapshot <- function(species) {
    if (!species %in% c("human", "mouse")) {
      return(list(
        status = "missing", data = NULL, manifest = NULL,
        spec = NULL, detail = "No fixed reference applies to this species."
      ))
    }
    spec <- annotation_reference_spec(species, ANNOTATION_REFERENCE_ROOT)
    inspection <- inspect_annotation_reference_installation(
      ANNOTATION_REFERENCE_ROOT, spec
    )
    if (identical(inspection$status, "local_valid")) {
      inspection$loaded_snapshot
    } else {
      list(
        status = "missing", data = NULL, manifest = NULL, spec = spec,
        detail = paste0(
          "Fixed annotation reference unavailable: ", inspection$status
        )
      )
    }
  }
  multi_unit_reference_releases <- character()
  for (unit_index in seq_along(stage1_multi_unit_payload)) {
    payload <- stage1_multi_unit_payload[[unit_index]]
    result <- payload$result
    unit_expr <- result$parsed$expr
    unit_mapping_fact <- result$mapping_fact
    if (!isTRUE(validate_validated_gsm_mapping_fact(unit_mapping_fact)$valid)) {
      stop("A multi-unit source carries a malformed mapping fact.")
    }
    unit_mapping <- unit_mapping_fact$mapping
    unit_bijection <- unit_mapping_fact$validation
    if (!isTRUE(unit_bijection$valid)) {
      stage1_stop_review(
        "CANONICAL_GSM_BIJECTION_UNRESOLVED",
        paste(unit_bijection$reasons, collapse = " | ")
      )
    }
    unit_gsm <- toupper(as.character(unit_mapping$geo_accession))
    if (!setequal(unit_gsm, payload$gsm_roster) ||
        anyDuplicated(unit_gsm)) {
      stage1_stop_review(
        "GSE_UNIT_UNION_INCOMPLETE",
        "A selected source projection does not equal its expression-unit roster."
      )
    }
    unit_species <- resolve_unit_species(payload$organism_boundary)
    unit_standardized <- standardize_annotation(
      result$parsed$annotation, rownames(unit_expr), "rnaseq",
      "validated_supplementary_table", geo_gpl_annotation_mode
    )
    unit_snapshot <- unit_reference_snapshot(unit_species$species)
    unit_resolution <- resolve_annotation_fixed_reference(
      unit_standardized$annotation, unit_standardized$provenance,
      unit_snapshot, "rnaseq", unit_species$species
    )
    unit_annotation <- unit_resolution$annotation
    unit_provenance <- unit_resolution$provenance
    unit_feature_type <- infer_feature_type(unit_annotation, "rnaseq")
    unit_collapsed <- collapse_expression(
      unit_expr, unit_annotation, "rnaseq", result$scale_fact$type,
      unit_feature_type, field_provenance = unit_provenance
    )
    unit_root <- file.path(stage1_unit_temp_root, payload$unit_id)
    dir.create(unit_root, recursive = TRUE, showWarnings = FALSE)
    unit_feature_path <- file.path(unit_root, "feature_level_matrix.tsv")
    unit_identity_path <- file.path(unit_root, "sample_identity_map.tsv")
    unit_annotation_path <- file.path(
      unit_root, "resolved_annotation_mapping.tsv.gz"
    )
    unit_gene_path <- file.path(unit_root, "gene_level_matrix.tsv")
    unit_log2_path <- file.path(unit_root, "log2_visualization_matrix.tsv")
    write_feature_expression(
      unit_expr, unit_feature_path, unit_gsm,
      result$integrity_fact, unit_mapping_fact,
      source_feature_ids = unit_annotation$original_feature_id
    )
    gse_mapping_fact <- result$gse_mapping_fact
    if (!isTRUE(validate_validated_gsm_mapping_fact(gse_mapping_fact)$valid)) {
      stop("A multi-unit source lacks the GSE-wide mapping fact.")
    }
    identity_projection <- gse_mapping_fact$identity_projection_mapping
    projection_rows <- match(
      paste(unit_mapping$expression_column, unit_gsm, sep = "\034"),
      paste(
        identity_projection$original_header, identity_projection$gsm,
        sep = "\034"
      )
    )
    if (anyNA(projection_rows)) {
      stage1_stop_review(
        "CANONICAL_GSM_BIJECTION_UNRESOLVED",
        "Identity projection provenance does not link every unit column."
      )
    }
    identity_projection <- identity_projection[projection_rows, , drop = FALSE]
    identity_projection$gse_id <- gse_id
    identity_projection$unit_id <- payload$unit_id
    identity_projection$source_filename <- basename(result$source_path)
    identity_projection$source_bytes <- unname(file.info(result$source_path)$size)
    identity_projection$source_sha256 <- sha256_file_machine(result$source_path)
    write_tsv(identity_projection, unit_identity_path)
    unit_mapping_projection <- stage1_resolved_annotation_mapping(
      unit_annotation,
      collapsed = if (!is.null(unit_collapsed$expr)) unit_collapsed else NULL
    )
    stage1_write_gzip_tsv(unit_mapping_projection, unit_annotation_path)
    unit_gene_generated <- !is.null(unit_collapsed$expr)
    if (unit_gene_generated) {
      write_gene_expression(
        unit_collapsed$expr, unit_collapsed$annotation,
        unit_gene_path, unit_gsm
      )
    }
    unit_log2_generated <- FALSE
    unit_log_input <- if (unit_gene_generated) unit_collapsed$expr else unit_expr
    if (CREATE_LOG2_VISUALIZATION_COPY &&
        !grepl("processed_log|vst|rlog|transformed", result$scale_fact$type) &&
        !any(unit_log_input < 0, na.rm = TRUE)) {
      unit_log_expr <- log2(unit_log_input + LOG2_PSEUDOCOUNT)
      if (unit_gene_generated) {
        write_gene_expression(
          unit_log_expr, unit_collapsed$annotation, unit_log2_path, unit_gsm
        )
      } else {
        write_feature_expression(
          unit_log_expr, unit_log2_path, unit_gsm,
          source_feature_ids = unit_annotation$original_feature_id
        )
      }
      unit_log2_generated <- TRUE
    }
    unit_scale_fact <- result$scale_fact
    unit_scale_validation <- validate_expression_scale_fact(
      unit_scale_fact, result$integrity_fact,
      result$scale_evidence_bundle
    )
    if (!isTRUE(unit_scale_validation$valid)) {
      stop("A multi-unit output received an invalid scale fact.")
    }
    unit_scale <- unit_scale_fact[c(
      "scale_id", "scale_label", "source_declared_wording",
      "transform_state"
    )]
    payload$feature_row_count <- as.integer(nrow(unit_expr))
    payload$gene_row_count <- if (unit_gene_generated) as.integer(
      nrow(unit_collapsed$expr)
    ) else NA_integer_
    payload$role_paths <- list(
      feature_level_matrix = unit_feature_path,
      sample_identity_map = unit_identity_path,
      feature_annotation = unit_annotation_path,
      gene_level_matrix = if (unit_gene_generated) unit_gene_path else NA_character_,
      log2_visualization_matrix = if (unit_log2_generated) unit_log2_path else NA_character_
    )
    payload$route_id <- "PR-03"
    payload$source_id <- "validated_author_source"
    payload$source_display_name <- payload$source_name
    payload$selected_source_paths <- result$source_path
    payload$scale <- unit_scale
    payload$feature_identity_type <- unit_feature_type
    payload$organism <- unit_species$organism
    payload$taxid <- unit_species$taxid
    payload$species <- unit_species$species
    payload$species_status <- unit_species$species_status
    payload$safe <- unit_species$safe
    payload$unsafe_reason <- unit_species$unsafe_reason
    payload$reference_snapshot_status <- unit_snapshot$status
    payload$reference_snapshot_identity <- if (
      identical(unit_snapshot$status, "available") &&
      is.list(unit_snapshot$manifest)
    ) {
      unit_snapshot$manifest$file_sha256
    } else {
      NA_character_
    }
    unit_reference_release <- if (is.list(unit_snapshot$spec)) {
      unit_snapshot$spec$release
    } else {
      NA_character_
    }
    payload$reference_identity <- if (
      identical(unit_snapshot$status, "available")
    ) {
      paste(ANNOTATION_REFERENCE_ID, unit_reference_release, sep = "/")
    } else {
      "source_feature_identity"
    }
    payload$annotation_level <- if (
      unit_gene_generated
    ) "gene_level" else "feature_level"
    payload$technology <- "rnaseq"
    payload$expression_scale <- unit_scale_fact$type
    payload$selected_source_type <- "validated_supplementary_table"
    payload$selected_source_name <- payload$source_name
    payload$annotation_reference_status <- if (
      identical(unit_snapshot$status, "available")
    ) {
      "AVAILABLE"
    } else if (unit_species$species %in% c("human", "mouse")) {
      "MISSING_REQUIRED"
    } else {
      "NOT_APPLICABLE"
    }
    payload$annotation_reference_id <- if (
      payload$annotation_reference_status %in% c("AVAILABLE", "MISSING_REQUIRED")
    ) {
      ANNOTATION_REFERENCE_ID
    } else {
      NA_character_
    }
    payload$annotation_reference_release <- if (
      payload$annotation_reference_status %in% c("AVAILABLE", "MISSING_REQUIRED")
    ) {
      unit_reference_release
    } else {
      NA_character_
    }
    multi_unit_reference_releases <- c(
      multi_unit_reference_releases, payload$annotation_reference_release
    )
    payload$gene_level_status <- if (unit_gene_generated) {
      "GENERATED"
    } else if (payload$annotation_reference_status == "MISSING_REQUIRED") {
      "NOT_GENERATED_MISSING_REFERENCE"
    } else {
      "NOT_APPLICABLE"
    }
    payload$stage4_collapse_method <- if (
      unit_gene_generated && is.data.frame(unit_collapsed$report) &&
      "collapse_method" %in% colnames(unit_collapsed$report)
    ) {
      methods <- sort(unique(as.character(
        unit_collapsed$report$collapse_method
      )), method = "radix")
      methods <- methods[!is.na(methods) & nzchar(methods)]
      if (length(methods)) paste(methods, collapse = ", ") else NA_character_
    } else {
      NA_character_
    }
    payload$stage4_limitation <- if (!unit_gene_generated) {
      "No gene-level matrix was generated for this unit."
    } else {
      NA_character_
    }
    payload$gates_pass <- TRUE
    payload$source_column_projection <- identity_projection[, c(
      "original_header", "gsm"
    ), drop = FALSE]
    payload$identity_projection_provenance <- list(
      method = unique(identity_projection$identity_method),
      mapping = identity_projection,
      candidates = result$identity_projection_candidates %||% data.frame(),
      equivalent_alternatives =
        result$identity_equivalent_alternatives %||% data.frame()
    )
    resolved_units[[unit_index]] <- payload
    combined_mappings[[unit_index]] <- unit_mapping
    selected_unit_sources <- c(selected_unit_sources, result$source_path)
  }
  combined_mapping_fields <- unique(unlist(lapply(
    combined_mappings, colnames
  ), use.names = FALSE))
  combined_mappings <- lapply(combined_mappings, function(mapping) {
    missing <- setdiff(combined_mapping_fields, colnames(mapping))
    for (field in missing) mapping[[field]] <- NA
    mapping[, combined_mapping_fields, drop = FALSE]
  })
  combined_mapping <- do.call(rbind, combined_mappings)
  rownames(combined_mapping) <- NULL
  unsafe_units <- Filter(function(unit) !isTRUE(unit$safe), resolved_units)
  if (length(unsafe_units)) {
    stage1_stop_review(
      "EXPRESSION_UNIT_SPECIES_UNRESOLVED",
      paste(
        "One or more required expression units could not be safely resolved:",
        paste(
          vapply(unsafe_units, function(unit) {
            paste0(unit$unit_id, ":", unit$unsafe_reason)
          }, character(1)),
          collapse = "; "
        )
      )
    )
  }
  incomplete_unit_ids <- vapply(resolved_units, function(unit) {
    missing <- character()
    if (is.null(unit$organism) || length(unit$organism) != 1L ||
        is.na(unit$organism) || !nzchar(trimws(as.character(unit$organism)))) {
      missing <- c(missing, "organism")
    }
    if (is.null(unit$reference_identity) || length(unit$reference_identity) != 1L ||
        is.na(unit$reference_identity) ||
        !nzchar(trimws(as.character(unit$reference_identity)))) {
      missing <- c(missing, "reference_identity")
    }
    if (is.null(unit$feature_identity_type) ||
        length(unit$feature_identity_type) != 1L ||
        is.na(unit$feature_identity_type) ||
        !nzchar(trimws(as.character(unit$feature_identity_type)))) {
      missing <- c(missing, "feature_identity_type")
    }
    if (is.null(unit$annotation_level) || length(unit$annotation_level) != 1L ||
        is.na(unit$annotation_level) ||
        !nzchar(trimws(as.character(unit$annotation_level)))) {
      missing <- c(missing, "annotation_level")
    }
    if (is.null(unit$annotation_reference_status) ||
        length(unit$annotation_reference_status) != 1L ||
        is.na(unit$annotation_reference_status) ||
        !nzchar(trimws(as.character(unit$annotation_reference_status)))) {
      missing <- c(missing, "annotation_reference_status")
    }
    if (length(missing)) {
      paste0(unit$unit_id, ":", paste(missing, collapse = ","))
    } else {
      NA_character_
    }
  }, character(1))
  incomplete_unit_ids <- incomplete_unit_ids[!is.na(incomplete_unit_ids)]
  if (length(incomplete_unit_ids)) {
    stage1_stop_review(
      "EXPRESSION_UNIT_FACT_INCOMPLETE",
      paste(
        "Multi-unit publication requires complete unit-local scientific facts:",
        paste(incomplete_unit_ids, collapse = "; ")
      )
    )
  }
  multi_unit_facts <- project_multi_unit_machine_facts(
    resolved_units, stage1_population_facts$in_scope_roster
  )
  multi_unit_qc <- build_success_qc_summary(
    accession = gse_id,
    technology = multi_unit_facts$technology,
    selected_source_type = multi_unit_facts$selected_source_type,
    expression_scale = multi_unit_facts$expression_scale,
    sample_count = multi_unit_facts$sample_count,
    annotation_reference_status = multi_unit_facts$annotation_reference_status,
    gene_level_status = multi_unit_facts$gene_level_status,
    feature_row_count = multi_unit_facts$feature_row_count,
    gene_row_count = multi_unit_facts$gene_row_count
  )
  first_unit_id <- resolved_units[[1L]]$unit_id
  first_unit_root <- file.path("02_annotation", first_unit_id)
  first_unit_manifest <- file.path(first_unit_root, "unit_manifest.json")
  multi_unit_qc$evidence_path[[2L]] <- first_unit_manifest
  multi_unit_qc$evidence_path[[4L]] <- first_unit_manifest
  multi_unit_qc$evidence_path[[5L]] <-
    stage1_delivery_paths()$gsm_manifest
  multi_unit_qc$evidence_path[[6L]] <- file.path(
    first_unit_root, "resolved_annotation_mapping.tsv.gz"
  )
  first_gene_path <- file.path(
    "03_expression", paste0(first_unit_id, "__gene_expression_matrix.tsv")
  )
  multi_unit_qc$evidence_path[[7L]] <- if (identical(
    resolved_units[[1L]]$gene_level_status, "GENERATED"
  )) first_gene_path else file.path(
    first_unit_root, "resolved_annotation_mapping.tsv.gz"
  )
  owner_d_session <- start_owner_d_success_session(
    failure_context, multi_unit_qc,
    owner_a = route_candidate_assessment,
    owner_b = route_aggregate_consistency,
    owner_c = route_source_resolution_fact
  )
  owner_d_projection <- owner_d_session$directive$terminal_projection
  owner_d_stage1_projection <-
    owner_d_projection$compatibility_projections$stage1_terminal
  owner_d_manifest_projection <-
    owner_d_projection$compatibility_projections$run_manifest_terminal
  stage1_contract_result <- stage1_publish_multi_unit_contract(
    project_root = project_dir, gse_id = gse_id, run_id = run_id,
    script_sha256 = script_identity$sha256,
    population_facts = stage1_population_facts,
    unit_bundle = stage1_unit_bundle,
    units = resolved_units, sample_mapping = combined_mapping,
    mapping_fact = stage1_multi_unit_payload[[1L]]$result$gse_mapping_fact,
    assay_class = "rnaseq", route_id = "PR-03",
    source_id = "validated_author_source",
    selected_source_paths = unique(selected_unit_sources),
    terminal_projection = owner_d_stage1_projection,
    reference_snapshot_identity = {
      snapshot_ids <- unique(vapply(
        resolved_units,
        function(unit) as.character(unit$reference_snapshot_identity %||% NA_character_),
        character(1)
      ))
      snapshot_ids <- snapshot_ids[!is.na(snapshot_ids) & nzchar(snapshot_ids)]
      if (length(snapshot_ids) == 1L) snapshot_ids[[1L]] else NA_character_
    }
  )
  stage4_unit_views <- Map(function(manifest, unit) {
    manifest$stage4_collapse_method <- unit$stage4_collapse_method
    manifest$stage4_limitation <- unit$stage4_limitation
    manifest
  }, stage1_contract_result$units, resolved_units)
  validate_stage4_manifest_closure(
    project_dir, stage1_contract_result$gse_manifest, stage4_unit_views
  )
  stage4_source_manifest <- utils::read.delim(
    stage1_delivery_paths(project_dir)$source_manifest,
    stringsAsFactors = FALSE, check.names = FALSE, quote = "",
    comment.char = "", na.strings = c("", "NA")
  )
  multi_matrix_metadata <- do.call(rbind, lapply(resolved_units, function(unit) {
    gene <- identical(unit$gene_level_status, "GENERATED")
    log2_generated <- "log2_visualization_matrix" %in% names(unit$role_paths) &&
      !is.na(unit$role_paths$log2_visualization_matrix)
    paths <- c(
      file.path("03_expression", paste0(
        unit$unit_id, "__feature_expression_matrix.tsv"
      )),
      if (gene) file.path("03_expression", paste0(
        unit$unit_id, "__gene_expression_matrix.tsv"
      )),
      if (log2_generated) file.path("03_expression", paste0(
        unit$unit_id, "__log2_visualization_matrix.tsv"
      ))
    )
    data.frame(
      relative_path = paths,
      rows = c(
        unit$feature_row_count, if (gene) unit$gene_row_count,
        if (log2_generated) if (gene) unit$gene_row_count else unit$feature_row_count
      ),
      columns = length(unit$gsm_roster),
      data_level = c(
        "feature", if (gene) "gene", if (log2_generated) if (gene) "gene" else "feature"
      ),
      expression_scale = c(
        rep(unit$expression_scale, 1L + as.integer(gene)),
        if (log2_generated) "log2_visualization_copy"
      ),
      stringsAsFactors = FALSE
    )
  }))
  validate_stage4_owner_c_source_bindings(
    route_source_resolution_fact, stage1_contract_result$gse_manifest,
    stage4_unit_views, stage4_source_manifest
  )
  stage4_view_model <- build_stage4_information_view_model(
    stage1_contract_result$gse_manifest, stage4_unit_views,
    terminal_reason_codes = owner_d_stage1_projection$reason_codes,
    next_action = "Review the per-unit facts before downstream analysis.",
    methods_sentences = c(
      paste0(
        "For ", gse_id, ", expression sources were selected by the ",
        "validated per-unit route policy and retained at their deposited scales."
      ),
      paste0(
        "Samples were identified by GEO GSM accession and delivered in ",
        "scientifically compatible expression units."
      ),
      "No additional normalization or batch correction was performed."
    ),
    limitations = c(
      "Raw-assay preprocessing was outside this workflow.",
      paste0(
        "This GSE contains multiple expression units that cannot be ",
        "scientifically combined; no GSE-wide expression matrix was created."
      ),
      if (any(vapply(stage4_unit_views, function(unit) {
        !identical(unit$scale_id, stage4_unit_views[[1L]]$scale_id) ||
          !identical(unit$organism, stage4_unit_views[[1L]]$organism) ||
          !identical(
            unit$reference_identity,
            stage4_unit_views[[1L]]$reference_identity
          )
      }, logical(1)))) {
        "Unit-local scientific facts vary and are reported in the per-unit table."
      } else NULL
    ),
    navigation = c(
      unname(unlist(stage1_delivery_paths()[c(
        "gse_manifest", "gsm_manifest", "source_manifest"
      )], use.names = FALSE)),
      unname(multi_matrix_metadata$relative_path),
      file.path("08_manifest", basename(evidence_paths$run_manifest))
    ),
    run_log_path = file.path("07_logs", basename(log_file)),
    keep_source_files = KEEP_SOURCE_FILES
  )
  writeLines(
    render_stage4_readme(stage4_view_model),
    file.path(project_dir, "README.md"), useBytes = TRUE
  )

  run_completed_at <- Sys.time()
  multi_unit_reference_releases <- unique(
    multi_unit_reference_releases[
      !is.na(multi_unit_reference_releases) &
        nzchar(multi_unit_reference_releases)
    ]
  )
  multi_unit_annotation_release <- if (
    length(multi_unit_reference_releases) == 1L
  ) {
    multi_unit_reference_releases[[1L]]
  } else {
    NA_character_
  }
  configuration_snapshot <- build_configuration_snapshot(
    accession = gse_id,
    annotation_reference_filename = annotation_reference_filename,
    annotation_reference_sha256 = annotation_reference_sha256,
    annotation_reference_release = multi_unit_annotation_release
  )
  write_canonical_tsv(
    configuration_snapshot, evidence_paths$configuration_snapshot
  )
  multi_unit_qc <- apply_owner_d_qc_projection(
    multi_unit_qc, owner_d_session$directive
  )
  write_canonical_tsv(multi_unit_qc, evidence_paths$qc_summary)
  multi_unit_manifest <- build_run_manifest_record(
    accession = gse_id,
    run_id = run_id,
    run_status = owner_d_manifest_projection$run_status,
    overall_qc_status = owner_d_manifest_projection$overall_qc_status,
    action_required_code = owner_d_manifest_projection$action_required_code,
    pipeline_name = PIPELINE_NAME,
    pipeline_version = PIPELINE_VERSION,
    script_filename = script_identity$filename,
    script_sha256 = script_identity$sha256,
    run_started_at = run_started_at,
    run_completed_at = run_completed_at,
    technology = multi_unit_facts$technology,
    expression_scale = multi_unit_facts$expression_scale,
    selected_source_type = multi_unit_facts$selected_source_type,
    selected_source_name = multi_unit_facts$selected_source_name,
    sample_count = multi_unit_facts$sample_count,
    sample_mapping_status = multi_unit_facts$sample_mapping_status,
    feature_row_count = multi_unit_facts$feature_row_count,
    gene_row_count = multi_unit_facts$gene_row_count,
    annotation_reference_status =
      multi_unit_facts$annotation_reference_status,
    annotation_reference_id = multi_unit_facts$annotation_reference_id,
    annotation_reference_release =
      multi_unit_facts$annotation_reference_release,
    gene_level_status = multi_unit_facts$gene_level_status,
    qc_summary_path = file.path(
      "08_manifest", basename(evidence_paths$qc_summary)
    ),
    configuration_snapshot_path = file.path(
      "08_manifest", basename(evidence_paths$configuration_snapshot)
    ),
    artifact_inventory_path = file.path(
      "08_manifest", basename(evidence_paths$artifact_inventory)
    ),
    run_log_path = file.path("07_logs", basename(log_file))
  )
  write_canonical_tsv(multi_unit_manifest, evidence_paths$run_manifest)
  writeLines(
    utils::capture.output(utils::sessionInfo()),
    evidence_paths$final_session_info,
    useBytes = TRUE
  )
  owner_d_observe(
    owner_d_session, "completed", "MATERIALIZED",
    records_written_count = 4L, location_state = "STAGING",
    archive_state = "NOT_APPLICABLE", adapter_locator = project_dir
  )
  finalized <- finalize_success_project(
    project_dir = project_dir,
    final_project_dir = final_project_dir,
    archived_project_dir = archived_project_dir,
    accession = gse_id,
    run_completed_at = run_completed_at,
    inventory_path = evidence_paths$artifact_inventory,
    matrix_metadata = multi_matrix_metadata,
    close_logging_fn = close_logging,
    log_message_fn = log_message,
    status_path_fn = status_path,
    write_status_fn = write_status,
    failure_context = failure_context,
    run_context = run_context, owner_d_session = owner_d_session
  )
  return(invisible(finalized))
}
stage1_multi_unit <- study_class$technology == "rnaseq" &&
  exists("stage1_expression_units", inherits = FALSE) &&
  is.list(stage1_expression_units) && length(stage1_expression_units) > 1L
primary_output_paths <- c(
  "Sample metadata" =
    file.path("01_metadata", paste0(gse_id, "_sample_metadata.tsv")),
  "Sample mapping" =
    file.path("01_metadata", paste0(gse_id, "_sample_mapping.tsv")),
  "Expression as downloaded" =
    file.path("03_expression", paste0(gse_id, "_feature_expression_matrix.tsv")),
  "Feature annotation" =
    file.path("02_annotation", "resolved_annotation_mapping.tsv.gz")
)
if (isTRUE(gene_level_generated)) {
  primary_output_paths["Gene-level expression"] <-
    file.path("03_expression", paste0(gse_id, "_gene_expression_matrix.tsv"))
}

expression_source_path <- file.path(
  project_dir, primary_output_paths[["Expression as downloaded"]]
)
write_feature_expression(
  expr, expression_source_path, output_expression_columns,
  matrix_integrity_fact, sample_mapping_fact,
  source_feature_ids = annotation_std$original_feature_id
)

if (isTRUE(gene_level_generated)) {
  write_gene_expression(
    collapsed$expr,
    collapsed$annotation,
    file.path(
      project_dir, primary_output_paths[["Gene-level expression"]]
    ),
    output_expression_columns
  )
}
create_log2_copy <- function(expr_matrix, scale_type) {
  already_transformed <- grepl("processed_log|vst|rlog|transformed", scale_type)
  if (already_transformed) return(NULL)
  if (any(expr_matrix < 0, na.rm = TRUE)) {
    log_message("WARNING", "Log2 copy skipped because negative values are present.")
    return(NULL)
  }
  log2(expr_matrix + LOG2_PSEUDOCOUNT)
}

visualization_input_level <- if (isTRUE(gene_level_generated)) {
  "gene_level"
} else {
  "feature_level"
}
visualization_output_status <- if (CREATE_LOG2_VISUALIZATION_COPY) {
  "not_generated"
} else {
  "disabled"
}
if (CREATE_LOG2_VISUALIZATION_COPY) {
  log_input_is_gene_level <- gene_level_generated
  log_input <- if (log_input_is_gene_level) collapsed$expr else expr
  log_expr <- create_log2_copy(log_input, selected_scale_fact$type)
  if (!is.null(log_expr)) {
    primary_output_paths[["Visualization matrix"]] <- file.path(
      "03_expression",
      paste0(gse_id, "_log2_visualization_matrix.tsv")
    )
    log_path <- file.path(
      project_dir, primary_output_paths[["Visualization matrix"]]
    )
    if (log_input_is_gene_level) {
      write_gene_expression(
        log_expr, collapsed$annotation, log_path, output_expression_columns
      )
    } else {
      write_feature_expression(
        log_expr, log_path, output_expression_columns,
        source_feature_ids = annotation_std$original_feature_id
      )
    }
    visualization_output_status <- "generated"
  } else if (grepl(
    "processed_log|vst|rlog|transformed", selected_scale_fact$type
  )) {
    visualization_output_status <- "not_generated_input_already_transformed"
  } else if (any(log_input < 0, na.rm = TRUE)) {
    visualization_output_status <- "not_generated_negative_values"
  }
}

write_tsv(
  sample_metadata_out,
  file.path(project_dir, primary_output_paths[["Sample metadata"]])
)
write_tsv(
  sample_mapping,
  file.path(project_dir, primary_output_paths[["Sample mapping"]])
)
write_tsv(sample_bijection_report,
          file.path(dirs$reports, paste0(gse_id, "_sample_bijection_report.tsv")))
stage1_mapping_projection <- stage1_resolved_annotation_mapping(
  annotation_std, collapsed = if (isTRUE(gene_level_generated)) collapsed else NULL
)
stage1_write_gzip_tsv(
  stage1_mapping_projection,
  file.path(project_dir, primary_output_paths[["Feature annotation"]])
)

annotation_nonempty <- function(x) {
  x <- safe_character(x)
  !is.na(x) & nzchar(x)
}
annotation_conflict_count <- sum(annotation_std$mapping_status == "conflict")
annotation_ambiguous_count <- sum(
  annotation_std$mapping_status == "ambiguous"
)
annotation_unmapped_count <- sum(annotation_std$mapping_status == "unmapped")
gene_level_features_excluded <- sum(
  !annotation_nonempty(annotation_std$gene_key)
)
eligible_key_counts <- table(annotation_std$gene_key[
  annotation_nonempty(annotation_std$gene_key)
])
gene_level_duplicate_groups <- sum(eligible_key_counts > 1L)

profile_df <- as.data.frame(
  matrix_integrity_fact$numeric_profile, stringsAsFactors = FALSE
)
type_report <- data.frame(
  gse_id = gse_id,
  technology = study_class$technology,
  technology_confidence = study_class$confidence,
  expression_assay_confirmed = study_class$expression_assay_confirmed,
  unsupported_assay_detected = study_class$unsupported_assay_detected,
  direct_assay_metadata_conflict =
    study_class$direct_assay_metadata_conflict,
  microarray_direct_assay_evidence = study_class$microarray_direct_assay,
  rnaseq_direct_assay_evidence = study_class$rnaseq_direct_assay,
  microarray_series_narrative_mention =
    study_class$microarray_narrative_mention,
  rnaseq_series_narrative_mention = study_class$rnaseq_narrative_mention,
  microarray_series_narrative_used = study_class$microarray_narrative_used,
  rnaseq_series_narrative_used = study_class$rnaseq_narrative_used,
  unsupported_direct_assay_evidence = study_class$unsupported_direct_assay,
  unsupported_series_narrative_mention =
    study_class$unsupported_narrative_mention,
  expression_scale = selected_scale_fact$type,
  scale_confidence = selected_scale_fact$confidence,
  gsm_value_description_status = gsm_value_description_status,
  gsm_value_description_used = gsm_value_description_used,
  gsm_value_description_consensus_log2 =
    gsm_value_description_consensus_log2,
  gsm_value_description_consensus_quantile =
    gsm_value_description_consensus_quantile,
  primary_quantile_metadata = primary_quantile_metadata,
  quantile_linear_assessment_status =
    quantile_linear_assessment_status,
  gsm_value_description_samples_expected =
    gsm_value_description_n_expected,
  gsm_value_description_samples_confirmed =
    gsm_value_description_n_confirmed,
  gsm_value_description_consensus = gsm_value_description_consensus,
  gene_assignment_status = gene_assignment_status,
  gene_assignment_column = gene_assignment_column %||% "Not available",
  gene_assignment_features_available = gene_assignment_n_available,
  gene_assignment_unique_symbol_features = gene_assignment_n_unique,
  gene_assignment_features_used = gene_assignment_n_used,
  gene_assignment_multiple_symbols_excluded =
    gene_assignment_n_multiple_excluded,
  gene_assignment_malformed_excluded = gene_assignment_n_malformed,
  gene_assignment_no_valid_symbol = gene_assignment_n_no_valid_symbol,
  feature_type = feature_type,
  gene_level_identifier = gene_level_identifier,
  selected_source = selected_source,
  selected_source_name = selected_source_name,
  selected_object_type = selected_object_type,
  selected_assay_name = selected_assay_name,
  geo_gpl_annotation_mode = geo_gpl_annotation_mode,
  ncbi_geo_uniform_counts_available = ncbi_probe$available,
  ncbi_geo_uniform_counts_probe_status = ncbi_probe$status,
  ncbi_rnaseq_link_validation_status = ncbi_probe$validation$status,
  ncbi_rnaseq_link_probe_error = ncbi_probe$error %||% "None",
  geoquery_rnaseq_quantification_advisory = ncbi_probe$advisory,
  geoquery_rnaseq_advisory_error = ncbi_probe$advisory_error %||% "None",
  ncbi_rnaseq_raw_count_url_count = ncbi_probe$raw_count_url_count,
  ncbi_rnaseq_annotation_url_count = ncbi_probe$annotation_url_count,
  ncbi_rnaseq_link_audit_file = file.path(
    "06_reports", basename(ncbi_link_audit_path)
  ),
  sample_bijection_complete = sample_bijection$valid,
  metadata_field_mapping_status = metadata_field_mapping_status,
  metadata_field_mapping_used = metadata_field_mapping_used,
  metadata_field_mapping_audit_file = if (!is.na(
    metadata_field_mapping_audit_path
  )) {
    file.path("06_reports", basename(metadata_field_mapping_audit_path))
  } else {
    "Not generated"
  },
  supplementary_metadata_field_audit_file = if (!is.na(
    supplementary_metadata_field_audit_path
  )) {
    file.path(
      "06_reports", basename(supplementary_metadata_field_audit_path)
    )
  } else {
    "Not generated"
  },
  supplementary_ranking_file = if (!is.na(supplementary_ranking_path)) {
    file.path("08_manifest", basename(supplementary_ranking_path))
  } else {
    "Not generated"
  },
  expression_column_naming_mode = expression_column_naming_mode,
  platform_id = platform_id,
  microarray_evidence_categories = study_class$microarray_categories,
  rnaseq_evidence_categories = study_class$rnaseq_categories,
  technology_evidence = paste(study_class$evidence, collapse = " | "),
  scale_evidence = paste(selected_scale_fact$evidence, collapse = " | "),
  stringsAsFactors = FALSE
)
type_report <- cbind(type_report, profile_df)
write_tsv(type_report,
          file.path(dirs$reports, paste0(gse_id, "_data_type_report.tsv")))

actual_collapse_methods <- if (
  isTRUE(gene_level_generated) &&
  !is.null(collapsed$report) &&
  "collapse_method" %in% colnames(collapsed$report)
) {
  sort(unique(safe_character(collapsed$report$collapse_method[
    !is.na(collapsed$report$collapse_method) &
      nzchar(collapsed$report$collapse_method)
  ])))
} else {
  character()
}
methods_draft <- build_methods_draft(
  gse_id = gse_id,
  technology = study_class$technology,
  selected_source = selected_source,
  selected_source_name = selected_source_name,
  expression_scale = selected_scale_fact$type,
  geoquery_version = geoquery_version,
  sample_mapping_complete = sample_bijection$valid,
  annotation_reference_status = annotation_snapshot_status,
  annotation_reference_release = annotation_reference_release,
  gene_level_generated = gene_level_generated,
  collapse_methods = actual_collapse_methods
)

# The exact executable was copied and hashed when staging was established so
# retained failures and successes use the same script-identity contract.

# Package versions and GEOquery API capabilities were already written by the
# early-provenance coordinator. Rewriting them here could create contradictory
# success/failure evidence, so the successful path reuses those canonical files.

# README
review_notes <- build_review_notes(
  technology = study_class$technology,
  gene_level_generated = gene_level_generated,
  gene_level_features_excluded = gene_level_features_excluded,
  annotation_conflict_count = annotation_conflict_count,
  annotation_ambiguous_count = annotation_ambiguous_count,
  annotation_unmapped_count = annotation_unmapped_count,
  gene_level_duplicate_groups = gene_level_duplicate_groups,
  collapse_methods = actual_collapse_methods,
  source_fallback_activated =
    isTRUE(route_source_resolution_fact$fallback$activated),
  approved_annotation_reference_missing =
    approved_annotation_reference_missing
)
scope_report_relative_path <- file.path(
  "06_reports", "SOP_GEO_001_scope_and_limitations.md"
)
scope_report_path <- file.path(project_dir, scope_report_relative_path)
write_scope_and_limitations_report(
  PIPELINE_VERSION, scope_report_path
)
applicable_limitations <- build_applicable_limitations(
  technology = study_class$technology,
  selected_source = selected_source,
  expression_scale = selected_scale_fact$type,
  gene_level_generated = gene_level_generated,
  gene_level_features_excluded = gene_level_features_excluded,
  scope_report_relative_path = scope_report_relative_path
)

# The final README is rendered once from the validated Stage 1/Owner D records
# after the native expression-unit manifests have been materialized.

# The final layout records the established scientific matrices once with
# canonical GSM headers; unit manifests bind the project-relative artifacts.
stage1_mapping_gsm <- toupper(as.character(sample_mapping$geo_accession))
stage1_mapping_gsm_parsed <- stage1_parse_canonical_gsm(stage1_mapping_gsm)
if (anyNA(stage1_mapping_gsm) || anyDuplicated(stage1_mapping_gsm) ||
    any(!stage1_mapping_gsm_parsed$valid)) {
  stage1_stop_review(
    "CANONICAL_GSM_BIJECTION_UNRESOLVED",
    "The successful source did not retain one canonical GSM per matrix column."
  )
}
stage1_feature_role <- tempfile(paste0(gse_id, "_feature_"), fileext = ".tsv")
stage1_gene_role <- tempfile(paste0(gse_id, "_gene_"), fileext = ".tsv")
stage1_identity_role <- tempfile(paste0(gse_id, "_identity_"), fileext = ".tsv")
on.exit(unlink(
  c(stage1_feature_role, stage1_gene_role, stage1_identity_role), force = TRUE
), add = TRUE)
write_feature_expression(
  expr, stage1_feature_role, stage1_mapping_gsm,
  matrix_integrity_fact, sample_mapping_fact,
  source_feature_ids = annotation_std$original_feature_id
)
if (isTRUE(gene_level_generated)) {
  write_gene_expression(
    collapsed$expr, collapsed$annotation, stage1_gene_role, stage1_mapping_gsm
  )
}
stage1_projection_map <- sample_mapping_fact$identity_projection_mapping
stage1_projection_candidates <-
  sample_mapping_fact$identity_projection_candidates
stage1_projection_rows <- if (
  is.data.frame(stage1_projection_map) && nrow(stage1_projection_map)
) {
  match(
    paste(
      as.character(sample_mapping$expression_column), stage1_mapping_gsm,
      sep = "\034"
    ),
    paste(
      stage1_projection_map$original_header, stage1_projection_map$gsm,
      sep = "\034"
    )
  )
} else {
  rep(NA_integer_, nrow(sample_mapping))
}
if (anyNA(stage1_projection_rows)) {
  stage1_stop_review(
    "CANONICAL_GSM_BIJECTION_UNRESOLVED",
    "The mapping fact does not contain one identity projection per column."
  )
}
stage1_mapping_method <- as.character(
  stage1_projection_map$identity_method[stage1_projection_rows]
)
projection_value <- function(field) {
  values <- rep(NA_character_, nrow(sample_mapping))
  available <- !is.na(stage1_projection_rows)
  if (is.data.frame(stage1_projection_map) && field %in% colnames(stage1_projection_map)) {
    values[available] <- as.character(
      stage1_projection_map[[field]][stage1_projection_rows[available]]
    )
  }
  values
}
equivalent_alternatives <- if (
  is.data.frame(stage1_projection_candidates) &&
  nrow(stage1_projection_candidates)
) {
  valid <- stage1_projection_candidates[
    stage1_projection_candidates$valid_bijection, , drop = FALSE
  ]
  paste(apply(valid, 1L, function(row) paste(row, collapse = "|")), collapse = ";")
} else {
  NA_character_
}
stage1_identity_map <- data.frame(
  gse_id = gse_id,
  original_header = as.character(sample_mapping$expression_column),
  gsm = stage1_mapping_gsm,
  identity_method = stage1_mapping_method,
  identity_field = as.character(sample_mapping$match_field),
  metadata_row = as.integer(sample_mapping$metadata_row),
  original_metadata_value = projection_value("original_metadata_value"),
  base_normalization = ifelse(
    stage1_mapping_method == "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION",
    "trim+whitespace_collapse+casefold", NA_character_
  ),
  base_normalized_header = projection_value("base_normalized_header"),
  scale_id = projection_value("validated_scale_id"),
  literal_scale_suffix = projection_value("literal_scale_suffix"),
  scale_suffix_projected_header = projection_value(
    "scale_suffix_projected_header"
  ),
  literal_shared_prefix = projection_value("literal_shared_prefix"),
  base_normalized_metadata = projection_value("base_normalized_metadata"),
  projected_metadata_identity = projection_value(
    "projected_metadata_identity"
  ),
  projected_identity = projection_value("projected_identity"),
  equivalent_alternatives = rep(
    equivalent_alternatives, nrow(sample_mapping)
  ),
  stringsAsFactors = FALSE
)
write_tsv(stage1_identity_map, stage1_identity_role)

stage1_source_paths <- character()
if (identical(selected_source, "validated_supplementary_table")) {
  candidate_path <- file.path(dirs$source, selected_source_name)
  if (file.exists(candidate_path)) stage1_source_paths <- candidate_path
} else if (identical(selected_source, "ncbi_geo_uniform_counts") &&
           exists("raw_count_path", inherits = FALSE) &&
           is.character(raw_count_path) && length(raw_count_path) == 1L &&
           !is.na(raw_count_path) && file.exists(raw_count_path)) {
  stage1_source_paths <- raw_count_path
} else if (identical(selected_source, "series_matrix")) {
  matrix_files <- list.files(
    dirs$source, pattern = "series_matrix", ignore.case = TRUE,
    recursive = TRUE, full.names = TRUE
  )
  stage1_source_paths <- matrix_files[file.exists(matrix_files) &
                                       !dir.exists(matrix_files)]
}
if (!length(stage1_source_paths)) {
  stop("Could not bind the selected scientific source to exact preserved bytes.")
}

stage1_metadata_names <- gsub(
  "[^a-z0-9]", "", tolower(colnames(sample_metadata_out))
)
stage1_taxid_fields <- which(grepl("taxid", stage1_metadata_names))
stage1_organism_fields <- which(grepl("organism", stage1_metadata_names))
stage1_taxid_values <- if (length(stage1_taxid_fields)) {
  unique(suppressWarnings(as.integer(unlist(
    sample_metadata_out[, stage1_taxid_fields, drop = FALSE], use.names = FALSE
  ))))
} else integer()
stage1_taxid_values <- stage1_taxid_values[!is.na(stage1_taxid_values)]
stage1_taxid <- if (length(stage1_taxid_values) == 1L) {
  stage1_taxid_values[[1L]]
} else if (identical(annotation_species, "human")) {
  9606L
} else if (identical(annotation_species, "mouse")) {
  10090L
} else {
  0L
}
stage1_organism_values <- if (length(stage1_organism_fields)) {
  unique(trimws(as.character(unlist(
    sample_metadata_out[, stage1_organism_fields, drop = FALSE], use.names = FALSE
  ))))
} else character()
stage1_organism_values <- stage1_organism_values[
  !is.na(stage1_organism_values) & nzchar(stage1_organism_values)
]
if (length(stage1_organism_values) > 1L) {
  stage1_stop_review(
    "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
    "A single unit cannot contain multiple organisms."
  )
}
stage1_organism <- if (length(stage1_organism_values)) {
  stage1_organism_values[[1L]]
} else {
  stage1_species_support(stage1_taxid)$organism
}
if (!is.list(route_source_resolution_fact) ||
    !identical(route_source_resolution_fact$resolution_outcome, "selected")) {
  stop("Publication requires one immutable selected Owner C fact.")
}
stage1_route <- route_source_resolution_fact$selected_route
stage1_source_id <- route_source_resolution_fact$publication_source_id
stage1_source_label <- if (identical(stage1_route, "PR-02")) {
  STAGE1_NCBI_SOURCE_NAME
} else if (identical(stage1_route, "PR-01")) {
  "GEO Series Matrix"
} else {
  selected_source_name
}
stage1_scale <- selected_scale_fact[c(
  "scale_id", "scale_label", "source_declared_wording", "transform_state"
)]
if (identical(stage1_route, "PR-01")) {
  stage1_population_facts <- derive_authoritative_population_facts(
    population_authority = "validated_pr01_mapped_roster",
    gse_id = gse_id,
    validated_mapped_roster = stage1_mapping_gsm
  )
} else {
  if (!is.list(stage1_population_facts) ||
      !identical(
        sort(unique(stage1_mapping_gsm), method = "radix"),
        stage1_population_facts$in_scope_roster
      )) {
    stage1_stop_review(
      "CANONICAL_GSM_BIJECTION_UNRESOLVED",
      "Final mapping does not equal the authoritative in-scope roster."
    )
  }
}
if (!isTRUE(stage1_multi_unit)) {
  stage1_unit_bundle <- construct_authoritative_expression_unit_facts(
    population_facts = stage1_population_facts,
    gse_id = gse_id,
    metadata = if (identical(
      stage1_population_facts$population_authority,
      "series_soft_membership"
    )) eligible_series_metadata else NULL,
    platform_accession = platform_id,
    organism_boundary = stage1_organism,
    processing_semantics = paste(
      study_class$processing_text, collapse = " | "
    )
  )
}
validate_authoritative_population_unit_facts(
  stage1_population_facts, stage1_unit_bundle
)
stage1_role_paths <- list(
  feature_level_matrix = stage1_feature_role,
  sample_identity_map = stage1_identity_role,
  feature_annotation = file.path(
    project_dir, primary_output_paths[["Feature annotation"]]
  ),
  gene_level_matrix = if (isTRUE(gene_level_generated)) stage1_gene_role else NA_character_,
  log2_visualization_matrix = if (identical(visualization_output_status, "generated")) {
    file.path(project_dir, primary_output_paths[["Visualization matrix"]])
  } else NA_character_
)
stage1_reference_identity <- if (identical(
  annotation_snapshot_status, "available"
)) {
  paste(ANNOTATION_REFERENCE_ID, annotation_reference_release, sep = "/")
} else {
  "source_feature_identity"
}
stage1_reference_snapshot_identity <- if (identical(
  annotation_snapshot_status, "available"
)) {
  annotation_reference_sha256
} else {
  NA_character_
}
qc_summary <- build_success_qc_summary(
  accession = gse_id,
  technology = study_class$technology,
  selected_source_type = selected_source,
  expression_scale = selected_scale_fact$type,
  sample_count = sample_count,
  annotation_reference_status = annotation_machine_status,
  gene_level_status = gene_machine_status,
  feature_row_count = feature_row_count,
  gene_row_count = gene_row_count,
  source_fallback = isTRUE(route_source_resolution_fact$fallback$activated),
  annotation_excluded_count = gene_level_features_excluded,
  duplicate_group_count = gene_level_duplicate_groups
)
owner_d_session <- start_owner_d_success_session(
  failure_context, qc_summary,
  owner_a = route_candidate_assessment,
  owner_b = route_aggregate_consistency,
  owner_c = route_source_resolution_fact
)
owner_d_projection <- owner_d_session$directive$terminal_projection
owner_d_stage1_projection <-
  owner_d_projection$compatibility_projections$stage1_terminal
owner_d_manifest_projection <-
  owner_d_projection$compatibility_projections$run_manifest_terminal
if (!isTRUE(stage1_multi_unit)) {
  stage1_contract_result <- stage1_publish_single_unit_contract(
    project_root = project_dir, gse_id = gse_id, run_id = run_id,
    script_sha256 = script_identity$sha256,
    population_facts = stage1_population_facts,
    unit_bundle = stage1_unit_bundle,
    sample_mapping = sample_mapping,
    mapping_fact = sample_mapping_fact,
    taxid = stage1_taxid,
    assay_class = study_class$technology,
    route_id = stage1_route, source_id = stage1_source_id,
    source_display_name = stage1_source_label,
    selected_source_paths = stage1_source_paths, scale = stage1_scale,
    feature_identity_type = feature_type,
    reference_identity = stage1_reference_identity,
    annotation_level = if (isTRUE(gene_level_generated)) "gene_level" else "feature_level",
    role_paths = stage1_role_paths,
    terminal_projection = owner_d_stage1_projection,
    reference_snapshot_identity = stage1_reference_snapshot_identity
  )
} else {
  stage1_unit_temp_root <- tempfile(paste0(gse_id, "_units_"))
  dir.create(stage1_unit_temp_root, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(stage1_unit_temp_root, recursive = TRUE, force = TRUE), add = TRUE)
  stage1_delivery_units <- stage1_unit_bundle$units
  for (unit_index in seq_along(stage1_delivery_units)) {
    unit <- stage1_delivery_units[[unit_index]]
    positions <- match(unit$gsm_roster, stage1_mapping_gsm)
    if (anyNA(positions) || anyDuplicated(positions)) {
      stage1_stop_review(
        "GSE_UNIT_UNION_INCOMPLETE",
        "A unit cannot be projected exactly from the selected source matrix."
      )
    }
    unit_root <- file.path(stage1_unit_temp_root, unit$unit_id)
    dir.create(unit_root, recursive = TRUE, showWarnings = FALSE)
    unit_feature <- file.path(unit_root, "feature.tsv")
    unit_gene <- file.path(unit_root, "gene.tsv")
    unit_identity <- file.path(unit_root, "identity.tsv")
    unit_mapping <- file.path(unit_root, "resolved_annotation_mapping.tsv.gz")
    unit_log2 <- file.path(unit_root, "log2_visualization_matrix.tsv")
    write_feature_expression(
      expr[, positions, drop = FALSE], unit_feature, unit$gsm_roster,
      source_feature_ids = annotation_std$original_feature_id[positions]
    )
    if (isTRUE(gene_level_generated)) {
      write_gene_expression(
        collapsed$expr[, positions, drop = FALSE], collapsed$annotation,
        unit_gene, unit$gsm_roster
      )
    }
    write_tsv(stage1_identity_map[positions, , drop = FALSE], unit_identity)
    stage1_write_gzip_tsv(
      stage1_resolved_annotation_mapping(
        annotation_std[positions, , drop = FALSE],
        collapsed = if (isTRUE(gene_level_generated)) collapsed else NULL
      ), unit_mapping
    )
    unit_log2_generated <- FALSE
    if (identical(visualization_output_status, "generated")) {
      log_input <- if (isTRUE(gene_level_generated)) {
        collapsed$expr[, positions, drop = FALSE]
      } else {
        expr[, positions, drop = FALSE]
      }
      log_input <- log2(log_input + LOG2_PSEUDOCOUNT)
      if (isTRUE(gene_level_generated)) {
        write_gene_expression(
          log_input, collapsed$annotation, unit_log2, unit$gsm_roster
        )
      } else {
        write_feature_expression(
          log_input, unit_log2, unit$gsm_roster,
          source_feature_ids = annotation_std$original_feature_id[positions]
        )
      }
      unit_log2_generated <- TRUE
    }
    unit$role_paths <- list(
      feature_level_matrix = unit_feature,
      sample_identity_map = unit_identity,
      feature_annotation = unit_mapping,
      gene_level_matrix = if (isTRUE(gene_level_generated)) unit_gene else NA_character_,
      log2_visualization_matrix = if (unit_log2_generated) unit_log2 else NA_character_
    )
    stage1_delivery_units[[unit_index]] <- unit
  }
  stage1_contract_result <- stage1_publish_multi_unit_contract(
    project_root = project_dir, gse_id = gse_id, run_id = run_id,
    script_sha256 = script_identity$sha256,
    population_facts = stage1_population_facts,
    unit_bundle = stage1_unit_bundle,
    units = stage1_delivery_units, sample_mapping = sample_mapping,
    mapping_fact = sample_mapping_fact,
    assay_class = study_class$technology,
    route_id = stage1_route, source_id = stage1_source_id,
    selected_source_paths = stage1_source_paths,
    terminal_projection = owner_d_stage1_projection,
    reference_snapshot_identity = stage1_reference_snapshot_identity
  )
}

stage4_unit_views <- if (!is.null(stage1_contract_result$unit_manifest)) {
  list(stage1_contract_result$unit_manifest)
} else {
  stage1_contract_result$units
}
stage4_collapse_method <- if (length(actual_collapse_methods)) {
  paste(sort(actual_collapse_methods, method = "radix"), collapse = ", ")
} else {
  NA_character_
}
stage4_unit_views <- lapply(stage4_unit_views, function(manifest) {
  manifest$stage4_collapse_method <- stage4_collapse_method
  manifest$stage4_limitation <- if (!isTRUE(gene_level_generated)) {
    "No gene-level matrix was generated for this unit."
  } else {
    NA_character_
  }
  manifest
})
validate_stage4_manifest_closure(
  project_dir, stage1_contract_result$gse_manifest, stage4_unit_views
)
stage4_source_manifest <- utils::read.delim(
  stage1_delivery_paths(project_dir)$source_manifest,
  stringsAsFactors = FALSE, check.names = FALSE, quote = "",
  comment.char = "", na.strings = c("", "NA")
)
validate_stage4_owner_c_source_bindings(
  route_source_resolution_fact, stage1_contract_result$gse_manifest,
  stage4_unit_views, stage4_source_manifest
)
# The projected QC statuses are the authoritative check facts for the report
# and for the canonical record written below; project them once here.
qc_summary <- apply_owner_d_qc_projection(
  qc_summary, owner_d_session$directive
)
stage4_view_model <- build_stage4_information_view_model(
  stage1_contract_result$gse_manifest, stage4_unit_views,
  terminal_reason_codes = owner_d_stage1_projection$reason_codes,
  next_action = if (identical(review_notes$action_required, "None")) {
    "Review the Run summary and Key outputs before downstream analysis."
  } else {
    review_notes$action_required
  },
  checks = qc_summary,
  run_identity = list(
    run_id = run_id,
    run_date = format(Sys.time(), "%Y-%m-%d %H:%M %Z")
  ),
  methods_sentences = methods_draft$sentences,
  limitations = c(applicable_limitations$limitations, if (isTRUE(stage1_multi_unit)) paste("Expression units are published independently and cannot be automatically combined into a GSE-wide matrix.") else NULL),
  navigation = unique(c(
    unname(unlist(stage1_delivery_paths()[c(
      "gse_manifest", "gsm_manifest", "source_manifest"
    )], use.names = FALSE)),
    if (isTRUE(stage1_multi_unit)) unname(unlist(lapply(stage4_unit_views, function(unit) c(
      file.path("02_annotation", unit$unit_id, "unit_manifest.json"),
      unlist(unit$artifacts, use.names = FALSE)
    )), use.names = FALSE)) else unname(primary_output_paths),
    file.path("08_manifest", basename(evidence_paths$run_manifest))
  )),
  run_log_path = file.path("07_logs", basename(log_file)),
  keep_source_files = KEEP_SOURCE_FILES
)
writeLines(
  render_stage4_readme(stage4_view_model),
  file.path(project_dir, "README.md"), useBytes = TRUE
)

# Final canonical machine records and software versions
run_completed_at <- Sys.time()
# Canonical schema-v1 records are constructed below from the final run state.
configuration_snapshot <- build_configuration_snapshot(
  accession = gse_id,
  annotation_reference_filename = annotation_reference_filename,
  annotation_reference_sha256 = annotation_reference_sha256,
  annotation_reference_release = annotation_reference_release
)
write_canonical_tsv(
  configuration_snapshot, evidence_paths$configuration_snapshot
)
write_canonical_tsv(qc_summary, evidence_paths$qc_summary)
run_manifest <- build_run_manifest_record(
  accession = gse_id,
  run_id = run_id,
  run_status = owner_d_manifest_projection$run_status,
  overall_qc_status = owner_d_manifest_projection$overall_qc_status,
  action_required_code = owner_d_manifest_projection$action_required_code,
  pipeline_name = PIPELINE_NAME,
  pipeline_version = PIPELINE_VERSION,
  script_filename = script_identity$filename,
  script_sha256 = script_identity$sha256,
  run_started_at = run_started_at,
  run_completed_at = run_completed_at,
  technology = study_class$technology,
  expression_scale = selected_scale_fact$type,
  selected_source_type = selected_source,
  selected_source_name = selected_source_name,
  sample_count = sample_count,
  sample_mapping_status = "COMPLETE",
  feature_row_count = feature_row_count,
  gene_row_count = gene_row_count,
  annotation_reference_status = annotation_machine_status,
  annotation_reference_id = annotation_manifest_id,
  annotation_reference_release = annotation_manifest_release,
  gene_level_status = gene_machine_status,
  qc_summary_path = file.path(
    "08_manifest", basename(evidence_paths$qc_summary)
  ),
  configuration_snapshot_path = file.path(
    "08_manifest", basename(evidence_paths$configuration_snapshot)
  ),
  artifact_inventory_path = file.path(
    "08_manifest", basename(evidence_paths$artifact_inventory)
  ),
  run_log_path = file.path("07_logs", basename(log_file))
)
write_canonical_tsv(run_manifest, evidence_paths$run_manifest)
writeLines(
  utils::capture.output(utils::sessionInfo()), evidence_paths$final_session_info,
  useBytes = TRUE
)
owner_d_observe(
  owner_d_session, "completed", "MATERIALIZED",
  records_written_count = 4L, location_state = "STAGING",
  archive_state = "NOT_APPLICABLE", adapter_locator = project_dir
)

# The inventory is the final staged file. It replaces the v0.6.2 MD5/mtime
# checksum table with deterministic project-relative SHA-256 records.
matrix_metadata <- data.frame(
  relative_path = primary_output_paths[["Expression as downloaded"]],
  rows = feature_row_count,
  columns = sample_count,
  data_level = "feature",
  expression_scale = selected_scale_fact$type,
  stringsAsFactors = FALSE
)
if (isTRUE(gene_level_generated)) {
  matrix_metadata <- rbind(
    matrix_metadata,
    data.frame(
      relative_path = primary_output_paths[["Gene-level expression"]],
      rows = gene_row_count,
      columns = sample_count,
      data_level = "gene",
      expression_scale = selected_scale_fact$type,
      stringsAsFactors = FALSE
    )
  )
}
if (identical(visualization_output_status, "generated")) {
  visualization_rows <- if (isTRUE(gene_level_generated)) {
    gene_row_count
  } else {
    feature_row_count
  }
  matrix_metadata <- rbind(
    matrix_metadata,
    data.frame(
      relative_path = primary_output_paths[["Visualization matrix"]],
      rows = visualization_rows,
      columns = sample_count,
      data_level = if (identical(
        visualization_input_level, "gene_level"
      )) {
        "gene"
      } else {
        "feature"
      },
      expression_scale = "log2_visualization_copy",
      stringsAsFactors = FALSE
    )
  )
}
finalize_success_project(
  project_dir = project_dir,
  final_project_dir = final_project_dir,
  archived_project_dir = archived_project_dir,
  accession = gse_id,
  run_completed_at = run_completed_at,
  inventory_path = evidence_paths$artifact_inventory,
  matrix_metadata = matrix_metadata,
  close_logging_fn = close_logging,
  log_message_fn = log_message,
  status_path_fn = status_path,
  write_status_fn = write_status,
  failure_context = failure_context,
  run_context = run_context, owner_d_session = owner_d_session
)
}

###############################################################################
# END OF MAIN WORKFLOW DEFINITION
###############################################################################

###############################################################################
# TOP-LEVEL EXECUTION AND FAILURE REPORTING
###############################################################################
#
# This final block starts the complete workflow and provides the outermost
# error boundary for Sections 1 through 11.
#
# It is placed after main() because all workflow functions must be defined
# before the complete pipeline is called.
#
# ----------------------------------------------------------------------------
# NORMAL EXECUTION
# ----------------------------------------------------------------------------
#
# The run_context environment allows main() to communicate the current final or
# failed-run directory to this outer execution block.
#
# When main() completes successfully, its finalized project path is returned in
# a structured SUCCESS result and no failure handling is required.
#
# ----------------------------------------------------------------------------
# FAILURE EXECUTION
# ----------------------------------------------------------------------------
#
# If an error occurs anywhere inside main(), the cleanup procedures registered
# in Section 1 run first.
#
# These procedures close the log, remove provisional status indicators,
# preserve the failed staging project when configured and release the execution
# lock when appropriate. They do not write provisional canonical records.
#
# After cleanup, this outer handler:
#
# - receives the actual error condition and classifies it once;
# - checks whether a failed-run directory was retained;
# - writes the final failed-run records once from the retained facts;
# - reports the failed-run location when available; and
# - returns a structured Review result only after its records finalize, or
#   propagates the error.
#
# If the workflow failed before staging was created, no failed-run directory
# exists. In that case, the fatal console message is the primary failure record.
#
# ----------------------------------------------------------------------------
# USER INTERPRETATION
# ----------------------------------------------------------------------------
#
# A non-zero Rscript exit status means that the workflow did not produce a
# successfully published project.
#
# When a failed-run directory is retained, review its FAILED record, canonical
# run manifest, README and run log.
#
# Partial files from a failed run must not be copied into a final laboratory
# analysis project.
#
# This block reports and preserves failures. It does not retry the workflow,
# bypass scientific stop conditions or convert a failed run into SUCCESS.
###############################################################################
owner_d_record_count <- function(failure_context) {
  paths <- unlist(failure_context$evidence_paths[c(
    "run_manifest", "qc_summary", "configuration_snapshot",
    "artifact_inventory", "final_session_info"
  )], use.names = FALSE)
  as.integer(sum(file.exists(paths)))
}

owner_d_observe_pending_failure <- function(session, error, failure_context) {
  action <- session$directive$action
  if (action %in% c("RETAIN_NONFINAL", "DISCARD_NONFINAL", "FINALIZE")) {
    return(invisible(session))
  }
  count <- owner_d_record_count(failure_context)
  detail <- gsub("[\t\r\n]+", " ", conditionMessage(error))
  classes <- paste(class(error), collapse = "/")
  if (identical(action, "MATERIALIZE_SUCCESS_RECORDS")) {
    owner_d_observe(
      session, "failed", if (count) "PARTIAL" else "NONE", count,
      "STAGING", "NOT_APPLICABLE", classes, detail,
      failure_context$project_dir
    )
  } else if (identical(action, "VALIDATE_SUCCESS_RECORDS")) {
    owner_d_observe(
      session, "failed", "MATERIALIZED", max(1L, count),
      "STAGING", "NOT_APPLICABLE", classes, detail,
      failure_context$project_dir
    )
  }
  invisible(session)
}

owner_d_failure_classification_projection <- function(projection) {
  qc <- projection$compatibility_projections$qc_summary
  if (!is.data.frame(qc) || !all(c(
    "check_id", "note"
  ) %in% names(qc))) {
    stop("Owner D failure projection requires its QC projection.")
  }
  completion_row <- which(qc$check_id == "RUN_COMPLETION")
  if (length(completion_row) != 1L) {
    stop("Owner D failure projection requires one RUN_COMPLETION row.")
  }
  list(
    run_status = projection$terminal_status,
    overall_qc_status = projection$overall_qc_status,
    failure_stage = projection$failure_stage,
    failure_reason_code = utils::tail(
      projection$normalized_public_reason_codes, 1L
    ),
    action_required_code = projection$action_required_code,
    action_required_text = projection$action_required_text,
    note = qc$note[[completion_row]],
    qc_summary = qc
  )
}

owner_d_complete_failure_protocol <- function(run_context, error) {
  failure_context <- run_context$failure_context
  if (!is.environment(failure_context)) return(NULL)
  session <- failure_context$owner_d_session
  if (is.null(session)) {
    context <- owner_d_execution_context(failure_context)
    session <- new_owner_d_session(
      paste0(context$accession, ":", context$run_id), context,
      owner_d_scientific_bindings(
        failure_context_value(failure_context, "owner_a_fact", NULL),
        failure_context_value(failure_context, "owner_b_fact", NULL),
        failure_context_value(failure_context, "owner_c_fact", NULL)
      ),
      owner_d_reason_evidence_from_condition(
        error, paste0(context$accession, ":", context$run_id)
      ),
      owner_d_operational_evidence(error)
    )
    failure_context$owner_d_session <- session
  } else {
    owner_d_observe_pending_failure(session, error, failure_context)
  }
  action <- session$directive$action
  if (!action %in% c("RETAIN_NONFINAL", "DISCARD_NONFINAL")) {
    stop("Owner D did not authorize failure disposition mechanics.")
  }
  source_dir <- failure_context$project_dir
  retained <- prepare_failed_run(
    failure_context, close_logging_fn = function() invisible(NULL),
    authorized_action = action
  )
  if (identical(action, "RETAIN_NONFINAL")) {
    outcome <- if (is.null(retained)) {
      "not_available"
    } else if (identical(
      normalizePath(retained, winslash = "/", mustWork = FALSE),
      normalizePath(failure_context$failed_dir, winslash = "/", mustWork = FALSE)
    )) "completed" else "fallback_retained_in_place"
    location <- switch(
      outcome, completed = "FAILED_ROOT",
      fallback_retained_in_place = "STAGING", not_available = "ABSENT"
    )
    error_class <- if (identical(outcome, "fallback_retained_in_place")) {
      "file_rename_returned_false"
    } else NA_character_
    error_message <- if (identical(outcome, "fallback_retained_in_place")) {
      "Failed-run rename returned false; staging was retained in place."
    } else NA_character_
  } else {
    retained <- NULL
    outcome <- if (dir.exists(source_dir)) "failed" else "completed"
    location <- if (identical(outcome, "completed")) "ABSENT" else "STAGING"
    error_class <- if (identical(outcome, "failed")) {
      "discard_returned_without_removal"
    } else NA_character_
    error_message <- if (identical(outcome, "failed")) {
      "Failed-run discard did not remove the staging directory."
    } else NA_character_
  }
  prior_record <- if (nrow(session$action_observations)) {
    tail(session$action_observations$record_set_state, 1L)
  } else "NONE"
  prior_count <- if (nrow(session$action_observations)) {
    tail(session$action_observations$records_written_count, 1L)
  } else 0L
  if (is.na(prior_count)) prior_count <- 0L
  prior_archive <- if (nrow(session$action_observations)) {
    tail(session$action_observations$archive_state, 1L)
  } else "NOT_APPLICABLE"
  no_records <- identical(outcome, "not_available") ||
    identical(action, "DISCARD_NONFINAL") && identical(outcome, "completed")
  owner_d_observe(
    session, outcome, if (no_records) "NONE" else prior_record,
    if (no_records) 0L else prior_count, location, prior_archive,
    error_class, error_message,
    if (is.null(retained)) NA_character_ else retained
  )
  if (identical(session$directive$action,
                "MATERIALIZE_NON_SUCCESS_RECORDS")) {
    classification <- owner_d_failure_classification_projection(
      session$directive$terminal_projection
    )
    actual_error <- gsub("[\t\r\n]+", " ", conditionMessage(error))
    before_count <- owner_d_record_count(failure_context)
    write_error <- tryCatch({
      write_failure_machine_records(
        failure_context, retained, classification, actual_error,
        original_condition = error
      )
      NULL
    }, error = identity)
    after_count <- owner_d_record_count(failure_context)
    if (inherits(write_error, "error")) {
      owner_d_observe(
        session, "failed", if (after_count) "PARTIAL" else "NONE",
        after_count, location, prior_archive,
        paste(class(write_error), collapse = "/"),
        gsub("[\t\r\n]+", " ", conditionMessage(write_error)), retained
      )
    } else {
      owner_d_observe(
        session, "completed", "MATERIALIZED",
        max(1L, after_count - before_count), location, prior_archive,
        adapter_locator = retained
      )
      validation_error <- tryCatch({
        validate_machine_record_schema(retained, failure_context$gse_id)
        NULL
      }, error = identity)
      if (inherits(validation_error, "error")) {
        owner_d_observe(
          session, "failed", "MATERIALIZED", max(1L, after_count),
          location, prior_archive,
          paste(class(validation_error), collapse = "/"),
          gsub("[\t\r\n]+", " ", conditionMessage(validation_error)),
          retained
        )
      } else {
        owner_d_observe(
          session, "completed", "VALIDATED", max(1L, after_count),
          location, prior_archive, adapter_locator = retained
        )
      }
    }
  }
  if (!identical(session$directive$action, "FINALIZE")) {
    stop("Owner D failure protocol did not reach FINALIZE.")
  }
  fact <- owner_d_finalize(session)
  run_context$owner_d_fact <- fact
  fact
}

execute_pipeline <- function(gse_id, include_owner_d_fact = FALSE) {
  run_context <- new.env(parent = emptyenv())
  tryCatch(
    {
      project_dir <- main(gse_id, run_context = run_context)
      if (exists("owner_d_fact", envir = run_context, inherits = FALSE) &&
          (!is.list(run_context$owner_d_fact) ||
           !identical(run_context$owner_d_fact$terminal_status, "SUCCESS"))) {
        stop("Successful execution did not produce a validated Owner D fact.")
      }
      result <- list(run_status = "SUCCESS", project_dir = project_dir)
      if (isTRUE(include_owner_d_fact) &&
          exists("owner_d_fact", envir = run_context, inherits = FALSE)) {
        attr(result, "owner_d_fact") <- run_context$owner_d_fact
      }
      result
    },
    error = function(e) {
      error_text <- gsub("[\t\r\n]+", " ", conditionMessage(e))
      error_diagnostic <- condition_diagnostic_fields(e)
      retained_context <- run_context$failure_context
      if (!is.environment(retained_context)) {
        message("[FAIL] SOP-GEO-001 stopped before a failed run could be retained.")
        message("[FAIL] Reason: ", error_text)
        stop(
          paste0(
            "SOP-GEO-001 stopped before a failed run could be retained; ",
            "review the failure message above."
          ), call. = FALSE
        )
      }
      retained_context$run_completed_at <- Sys.time()
      retained_context$actual_error <- error_text
      run_log_path <- file.path(
        retained_context$project_dir, "07_logs",
        paste0(retained_context$gse_id, "_run.log")
      )
      if (file.exists(run_log_path)) {
        cat(
          sprintf(
            paste0(
              "[%s] [ERROR] Actual error: %s\n",
              "[%s] [ERROR] Original condition: class=%s; ",
              "call=%s; message=%s\n"
            ),
            format(Sys.time(), "%Y-%m-%d %H:%M:%S"), error_text,
            format(Sys.time(), "%Y-%m-%d %H:%M:%S"),
            gsub("[\t\r\n]+", " ", error_diagnostic$condition_class),
            gsub("[\t\r\n]+", " ", error_diagnostic$condition_call),
            gsub("[\t\r\n]+", " ", error_diagnostic$condition_message)
          ), file = run_log_path, append = TRUE
        )
      }
      fact <- owner_d_complete_failure_protocol(run_context, e)
      if (identical(fact$terminal_status, "STOPPED_FOR_REVIEW") &&
          identical(fact$record_projection_authority, "VALIDATED")) {
        retained_rows <- retained_context$owner_d_session$action_observations
        retained_rows <- retained_rows[
          retained_rows$action == "RETAIN_NONFINAL" &
            retained_rows$outcome %in% c(
              "completed", "fallback_retained_in_place"
            ), , drop = FALSE
        ]
        retained <- tail(retained_rows$adapter_locator, 1L)
        result <- list(
          run_status = "STOPPED_FOR_REVIEW", project_dir = retained
        )
        if (isTRUE(include_owner_d_fact)) attr(result, "owner_d_fact") <- fact
        return(result)
      }
      owner_d_apply_message_segments(fact, include_signal = TRUE)
    }
  )
}

# Information commands (`--help`, `--version`, `--doctor`) are Home-only: the
# caller's resolved working directory must equal the user's Home root. This is
# a user-facing convention for the supported wet-lab path, not a security
# boundary. The convention is shared with BENEDICT's help/version and Doctor
# guidance; the launcher enforces the same rule for its static help/version
# path so neither entrypoint silently changes directory.
cli_home_location <- function() {
  tryCatch(
    check_analysis_start_directory(),
    error = function(error) list(
      allowed = FALSE,
      current_directory = tryCatch(
        getwd(), error = function(nested_error) "unresolved"
      ),
      home_directory = "unresolved"
    )
  )
}

cli_home_only_error <- function(location) {
  writeLines(c(
    paste0(
      "ERROR: SOP-GEO-001 --help, --version and --doctor must be run from ",
      "the home directory."
    ),
    paste0("Current directory: ", location$current_directory),
    paste0("Required directory: ", location$home_directory),
    "Run 'cd ~' and retry."
  ), con = stderr())
  invisible(2L)
}

# One explicit pre-execution boundary for the routine scientific task. The
# summary states the action being authorized before substantive acquisition,
# computation or publication begins. Cancellation at this boundary is a user
# cancellation, not a scientific FAILED or STOPPED_FOR_REVIEW result.
confirm_formal_execution <- function(gse_id, read_line_fn = NULL) {
  if (is.null(read_line_fn)) {
    # The process standard input is opened explicitly: under `Rscript FILE`,
    # stdin() is the script's own input connection, while file("stdin") is the
    # caller's input in both file mode and -e mode.
    input_connection <- file("stdin", open = "r")
    on.exit(try(close(input_connection), silent = TRUE), add = TRUE)
    read_line_fn <- function() {
      readLines(con = input_connection, n = 1L, warn = FALSE)
    }
  }
  if (!is.function(read_line_fn)) {
    stop("Confirmation input reader must be a function.")
  }
  writeLines(c(
    paste0(
      "Action: acquire and organize processed bulk gene-expression data for ",
      "one GEO Series."
    ),
    paste0("Input: ", gse_id),
    paste0(
      "Output directory: ", file.path(LAB_PROJECT_ROOT, DATA_CATEGORY, gse_id)
    ),
    "Proceed [P] / Quit [Q]"
  ))
  repeat {
    answer <- read_line_fn()
    if (!length(answer)) {
      # End of input (for example a closed stdin) never authorizes a run.
      writeLines(
        "No confirmation was received; the formal run was not started.",
        con = stderr()
      )
      return("eof")
    }
    normalized <- tolower(trimws(as.character(answer[[1L]])))
    if (normalized %in% c("p", "proceed")) return("proceed")
    if (normalized %in% c("q", "quit")) return("quit")
    writeLines(
      "Please answer P or Proceed to start the run, or Q or Quit to cancel.",
      con = stdout()
    )
  }
}

cli_entry <- function(args, runner = execute_pipeline) {
  parsed <- parse_cli_args(args)

  if (parsed$action %in% c("help", "version", "doctor")) {
    location <- cli_home_location()
    if (!isTRUE(location$allowed)) {
      return(invisible(cli_home_only_error(location)))
    }
  }
  if (identical(parsed$action, "help")) {
    writeLines(CLI_USAGE, con = stdout())
    return(invisible(0L))
  }
  if (identical(parsed$action, "version")) {
    writeLines(paste(PIPELINE_NAME, PIPELINE_VERSION), con = stdout())
    return(invisible(0L))
  }
  if (identical(parsed$action, "doctor")) {
    return(invisible(doctor_run()))
  }
  if (identical(parsed$action, "maintain")) {
    if (!nzchar(Sys.getenv("SOP_GEO_RUNTIME_ROOT", unset = ""))) {
      writeLines(c(
        "ERROR: --maintain is available through the installed launcher only.",
        "Install the release bundle, then run 'cd ~ && SOP-GEO-001 --maintain'."
      ), con = stderr())
      return(invisible(2L))
    }
    return(invisible(maintain_run()))
  }
  if (identical(parsed$action, "error")) {
    writeLines(paste0("ERROR: ", parsed$message), con = stderr())
    writeLines("Run with --help for usage.", con = stderr())
    return(invisible(2L))
  }
  if (!identical(parsed$action, "run")) {
    stop("Internal CLI error: unrecognized parser action.")
  }
  if (!is.function(runner)) {
    stop("Internal CLI error: runner must be a function.")
  }
  start_directory <- check_analysis_start_directory()
  if (!isTRUE(start_directory$allowed)) {
    writeLines(c(
      "ERROR: SOP-GEO-001 analysis runs must be started from the home directory.",
      paste0("Current directory: ", start_directory$current_directory),
      paste0("Required directory: ", start_directory$home_directory),
      "Run 'cd ~' and retry."
    ), con = stderr())
    return(invisible(2L))
  }

  confirmation <- confirm_formal_execution(parsed$gse_id)
  if (!identical(confirmation, "proceed")) {
    if (identical(confirmation, "quit")) {
      writeLines(
        paste0(
          "Cancelled: the formal run for ", parsed$gse_id, " was not started."
        ),
        con = stdout()
      )
    }
    return(invisible(130L))
  }

  # Deliberately do not catch runner errors. Workflow failures must retain the
  # original outer failure handling and propagate as Rscript exit status 1.
  result <- if (identical(runner, execute_pipeline)) {
    runner(parsed$gse_id, include_owner_d_fact = TRUE)
  } else runner(parsed$gse_id)
  owner_d_fact <- attr(result, "owner_d_fact", exact = TRUE)
  result_names <- names(result)
  if (!is.list(result) || length(result) != 2L ||
      is.null(result_names) || length(result_names) != 2L ||
      anyNA(result_names) || anyDuplicated(result_names) != 0L ||
      !setequal(result_names, c("run_status", "project_dir"))) {
    stop(
      paste0(
        "Internal CLI contract error: runner must return a named list with ",
        "exactly one run_status and one project_dir field."
      )
    )
  }
  run_status <- result[["run_status"]]
  project_dir <- result[["project_dir"]]
  if (!is.character(run_status) || length(run_status) != 1L ||
      is.na(run_status) || !nzchar(trimws(run_status)) ||
      !run_status %in% c("SUCCESS", "STOPPED_FOR_REVIEW")) {
    stop(
      paste0(
        "Internal CLI contract error: run_status must be one non-empty ",
        "character value: SUCCESS or STOPPED_FOR_REVIEW."
      )
    )
  }
  if (!is.character(project_dir) || length(project_dir) != 1L ||
      is.na(project_dir) || !nzchar(trimws(project_dir))) {
    stop(
      paste0(
        "Internal CLI contract error: project_dir must be one non-empty ",
        "character value."
      )
    )
  }
  if (identical(run_status, "SUCCESS")) {
    if (is.list(owner_d_fact)) {
      owner_d_apply_message_segments(owner_d_fact)
      return(invisible(owner_d_fact$exit_code))
    }
    writeLines(c(
      "[SUCCESS] SOP-GEO-001 completed successfully.",
      paste0("Final project: ", project_dir)
    ), con = stdout())
    return(invisible(0L))
  }
  if (is.list(owner_d_fact)) {
    owner_d_apply_message_segments(owner_d_fact)
    return(invisible(owner_d_fact$exit_code))
  }
  writeLines(c(
    "[FAIL] SOP-GEO-001 stopped during SCIENTIFIC_REVIEW.",
    "Status: STOPPED_FOR_REVIEW",
    "Reason: the run stopped at an existing scientific-review boundary.",
    "No final project was published.",
    paste0("Evidence: ", project_dir),
    "For more information, run from Home:",
    "  cd ~",
    "  SOP-GEO-001 --doctor"
  ), con = stderr())
  invisible(3L)
}

# Direct Rscript execution uses the production runner explicitly. Sourcing this
# file defines the functions only and never consumes the host process arguments.
if (sys.nframe() == 0L) {
  cli_status <- cli_entry(
    commandArgs(trailingOnly = TRUE), runner = execute_pipeline
  )
  quit(save = "no", status = cli_status, runLast = FALSE)
}

###############################################################################
# END OF SOP-GEO-001
###############################################################################
