###############################################################################
# SOP-GEO-001: GEO Expression Acquisition and Harmonization Workflow
#
# Version: 0.8.1
# Status: Current source; formal release identity is established externally
# Intended use: Internal laboratory research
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
# SOP MAINTAINER (PRINCIPAL INVESTIGATOR ONLY)
#
# Under current repository governance, the Principal Investigator is the only SOP
# maintainer. The maintainer reviews uncertain studies, approves scientific or
# software-environment changes, updates tests and completes regression
# validation before releasing a new version.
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
#   1. Run: Rscript SOP_GEO_001_v0.8.1.R GSE31056
#   2. Do not edit workflow logic or maintainer settings.
#   3. Open: ~/Lab_Project/Public_GEO/<GSE_ID>/
#   4. Confirm SUCCESS and read README.md.
#   5. Review source, data-type, sample-mapping and annotation reports before
#      using the expression matrix.
#
# Main project contents:
#
#   01_metadata/    sample metadata and expression-to-metadata mapping
#   02_annotation/  feature/gene annotation and applicable parsing audits
#   03_expression/  source-scale expression and optional derived matrices
#   07_reports/     source, technology, scale and mapping decisions
#   08_logs/        chronological run log
#   09_manifest/    canonical run/QC/config/artifact records and environment
#
# expression_as_downloaded preserves the numeric scale of the selected
# processed source; it does not mean assay-level raw data were processed.
# expression_log2_for_visualization is a convenience copy for inspection or
# plotting and must not replace raw counts in methods that require counts.
#
# =============================================================================
# 8. READING PATH AND DEVELOPMENT POLICY
# =============================================================================
#
# Routine users should read this header, CLI usage and each completed
# project's README. Users learning the scientific workflow should read the
# concise introductions to Sections 4 through 11. Maintainers should read the
# complete script, including local implementation comments and the accompanying
# offline contract tests.
#
# Pre-v0.4 development history is preserved in the validated v0.3.13 script and
# its Phase A/Phase B records. Versions v0.4.0 through v0.4.15 are
# documentation-only revisions; executable behavior is unchanged from v0.3.13
# except for the pipeline-version identifier. Future behavior changes require
# linked Issue/Change records, updated tests and regression validation.
#
###############################################################################

# ============================================================================
# COMMAND-LINE ENTRY -- v0.8.1
# ============================================================================
# Supply exactly one GSE accession to Rscript. Help, version, doctor and invalid
# invocations stop before main(), package handling, network access or directory
# creation. Doctor reads only the latest retained failed run under the fixed
# ~/Lab_Project root. The frozen v0.4.15 baseline remains unchanged.

# ============================================================================
# LABORATORY SETTINGS -- SOP MAINTAINERS ONLY
# ============================================================================
PIPELINE_NAME <- "SOP-GEO-001"
PIPELINE_VERSION <- "0.8.1"
LAB_PROJECT_ROOT <- file.path(path.expand("~"), "Lab_Project")
DATA_CATEGORY <- "Public_GEO"
KEEP_SOURCE_FILES <- TRUE
CREATE_LOG2_VISUALIZATION_COPY <- TRUE
LOG2_PSEUDOCOUNT <- 1
MICROARRAY_GENE_COLLAPSE <- "max_mean"  # max_mean | mean | none
ANNOTATION_REFERENCE_ID <- "ensembl-r110-gene-crosswalk-v1"
ANNOTATION_REFERENCE_RELEASE <- "110"
ANNOTATION_REFERENCE_SCHEMA_VERSION <- "annotation_reference_snapshot_v1"
ANNOTATION_REFERENCE_HOST <- "https://jul2023.archive.ensembl.org"
ANNOTATION_REFERENCE_ROOT <- Sys.getenv(
  "SOP_GEO_ANNOTATION_REFERENCE_ROOT",
  unset = file.path(LAB_PROJECT_ROOT, "Reference_Data", "annotation")
)
ANNOTATION_REFERENCE_BUNDLE_URL <-
  paste0(
    "https://github.com/wzhoulab/annotation-reference-artifacts/",
    "releases/download/annotation-r110-v1/",
    "ensembl110_gene_crosswalk_bundle_v1.tar.gz"
  )
ANNOTATION_REFERENCE_BUNDLE_FILENAME <-
  "ensembl110_gene_crosswalk_bundle_v1.tar.gz"
ANNOTATION_REFERENCE_BUNDLE_SHA256 <-
  "1ea3f03fc2c92bfaf38f0f9b966c7d438711b35ca69a4cc1fc69c05a3d441763"
ANNOTATION_REFERENCE_CANONICAL_FILES <- c(
  "ensembl110_human_gene_crosswalk.tsv",
  "ensembl110_human_gene_crosswalk.manifest.tsv",
  "ensembl110_mouse_gene_crosswalk.tsv",
  "ensembl110_mouse_gene_crosswalk.manifest.tsv"
)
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

# Stable machine-readable interface. These constants define serialization and
# validation only; they do not add or change a scientific decision.
MACHINE_RECORD_SCHEMA_VERSION <- "1"
CURRENT_SCRIPT_FILENAME <- "SOP_GEO_001_v0.8.1.R"
RUN_MANIFEST_COLUMNS <- c(
  "record_type", "schema_version", "accession", "run_id", "run_status",
  "overall_qc_status", "action_required_code", "pipeline_name",
  "pipeline_version", "script_filename", "script_sha256", "run_started_at",
  "run_completed_at", "technology", "expression_scale",
  "selected_source_type", "selected_source_name", "sample_count",
  "sample_mapping_status", "feature_row_count", "gene_row_count",
  "annotation_reference_status", "annotation_reference_id",
  "annotation_reference_release", "gene_level_status", "failure_stage",
  "failure_reason_code", "readme_path", "qc_summary_path",
  "configuration_snapshot_path", "artifact_inventory_path", "run_log_path"
)
QC_SUMMARY_COLUMNS <- c(
  "record_type", "schema_version", "check_id", "category", "status",
  "observed_value", "action_required_code", "evidence_path", "note"
)
CONFIGURATION_SNAPSHOT_COLUMNS <- c(
  "record_type", "schema_version", "key", "value", "value_type", "origin",
  "description"
)
ARTIFACT_INVENTORY_COLUMNS <- c(
  "record_type", "schema_version", "artifact_id", "role", "relative_path",
  "description", "required", "exists", "size_bytes", "sha256", "rows",
  "columns", "data_level", "expression_scale", "validation_status"
)
CORE_QC_CHECKS <- c(
  "RUN_COMPLETION", "TECHNOLOGY_CLASSIFICATION", "SOURCE_SELECTION",
  "EXPRESSION_SCALE_CLASSIFICATION", "SAMPLE_MAPPING",
  "ANNOTATION_REFERENCE", "GENE_LEVEL_OUTPUT",
  "REQUIRED_OUTPUT_VALIDATION"
)
CORE_QC_CATEGORIES <- c(
  "run", "technology", "source", "scale", "sample_mapping", "annotation",
  "gene_level", "output_validation"
)
CONFIGURATION_SNAPSHOT_KEYS <- c(
  "accession", "source_priority_policy", "strict_sample_mapping",
  "stop_when_uncertain", "annotation_reference_mode",
  "annotation_reference_id", "annotation_release",
  "annotation_reference_filename", "annotation_reference_sha256",
  "annotation_reference_resolution_method", "gene_key_contract",
  "rnaseq_count_collapse_method", "rnaseq_abundance_collapse_method",
  "microarray_collapse_method", "visualization_policy",
  "log2_pseudocount", "keep_source_files", "replace_existing_project",
  "preserve_failed_runs", "package_update_mode"
)
RUN_STATUS_VALUES <- c("SUCCESS", "STOPPED_FOR_REVIEW", "FAILED")
OVERALL_QC_STATUS_VALUES <- c(
  "PASS", "PASS_WITH_NOTE", "REVIEW_REQUIRED", "FAIL", "NOT_COMPLETED"
)
ACTION_REQUIRED_VALUES <- c(
  "NONE", "REVIEW_NOTES", "RERUN_AFTER_ENVIRONMENT_FIX",
  "RERUN_AFTER_EXTERNAL_ACCESS_RECOVERY", "MANUAL_SCIENTIFIC_REVIEW",
  "CONTACT_MAINTAINER"
)
QC_STATUS_VALUES <- c(
  "PASS", "PASS_WITH_NOTE", "REVIEW_REQUIRED", "FAIL", "NOT_APPLICABLE",
  "NOT_EVALUATED"
)
ARTIFACT_ROLE_VALUES <- c(
  "input", "metadata", "annotation", "expression", "report", "log",
  "manifest", "environment"
)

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
  "  SOP-GEO-001 --uninstall",
  "",
  "Run one dataset:",
  "  Replace GSEXXXXX with one GEO Series accession.",
  "  Submit exactly one GSE accession per run.",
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
  "      2. Open README.md.",
  "      3. Read Run Summary.",
  "      4. Read Review Notes.",
  "      5. Locate the files listed under Primary Outputs.",
  "      6. Read Applicable Limitations.",
  "",
  "  STOPPED_FOR_REVIEW",
  "    The run stopped safely because scientific review is required.",
  "    No final project was published.",
  "    Next step: SOP-GEO-001 --doctor",
  "",
  "  FAILED",
  paste0(
    "    The run failed because of an environment, external-access, ",
    "engineering or other execution problem."
  ),
  "    No final project was published.",
  "    If a retained run was reported, run SOP-GEO-001 --doctor.",
  "    Otherwise retain the terminal error and contact the maintainer.",
  "",
  "Options:",
  "  --help         Show this help and exit.",
  "  --version      Show the pipeline version and exit.",
  "  --doctor       Show the latest retained failure report and technical handoff."
)

# Explicit first-party runtime inventory. The manifest is verified before any
# production request can reach dependency, GEO, network or analysis effects.
SOFTWARE_TREE_MANIFEST_FILENAME <- "software_tree_manifest.tsv"
SOFTWARE_TREE_IDENTITY_PREFIX <- "SOP_GEO_SOFTWARE_TREE_SHA256_V1:"
SOFTWARE_TREE_ROLE_VALUES <- c(
  "R_ENTRYPOINT", "R_MODULE", "R_RUNTIME_RESOURCE"
)
CURRENT_RUNTIME_ARTIFACTS <- c(CURRENT_SCRIPT_FILENAME)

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

validate_software_tree_manifest <- function(manifest) {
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
      !identical(paths[roles == "R_ENTRYPOINT"], CURRENT_SCRIPT_FILENAME)) {
    stop("Software-tree manifest entrypoint identity is invalid.")
  }
  invisible(manifest)
}

read_software_tree_manifest <- function(path) {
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
  validate_software_tree_manifest(manifest)
  manifest
}

verify_software_tree <- function(runtime_root, manifest,
                                 loaded_paths = CURRENT_RUNTIME_ARTIFACTS) {
  runtime_root <- normalizePath(
    runtime_root, winslash = "/", mustWork = TRUE
  )
  validate_software_tree_manifest(manifest)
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

resolve_software_runtime_root <- function() {
  environment_root <- Sys.getenv("SOP_GEO_RUNTIME_ROOT", unset = "")
  frame_paths <- unlist(lapply(sys.frames(), function(frame) {
    value <- frame$ofile
    if (is.null(value)) character() else as.character(value)
  }), use.names = FALSE)
  script_args <- grep(
    "^--file=", commandArgs(trailingOnly = FALSE), value = TRUE
  )
  all_arguments <- commandArgs(trailingOnly = FALSE)
  argument_files <- all_arguments[
    basename(all_arguments) == CURRENT_SCRIPT_FILENAME &
      file.exists(all_arguments)
  ]
  invoking_files <- if (length(script_args)) {
    sub("^--file=", "", script_args)
  } else {
    character()
  }
  candidates <- c(
    if (nzchar(environment_root)) environment_root else character(),
    dirname(frame_paths[basename(frame_paths) == CURRENT_SCRIPT_FILENAME]),
    dirname(argument_files),
    if (length(script_args) && identical(
      basename(sub("^--file=", "", script_args[[1L]])),
      CURRENT_SCRIPT_FILENAME
    )) dirname(sub("^--file=", "", script_args[[1L]])) else character(),
    dirname(invoking_files),
    dirname(dirname(invoking_files)),
    getwd()
  )
  candidates <- unique(candidates[nzchar(candidates)])
  for (candidate in candidates) {
    entry <- file.path(candidate, CURRENT_SCRIPT_FILENAME)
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
  manifest <- read_software_tree_manifest(manifest_path)
  verify_software_tree(runtime_root, manifest)
  identity <- paste0(
    SOFTWARE_TREE_IDENTITY_PREFIX, software_sha256_file(manifest_path)
  )
  list(
    runtime_root = runtime_root,
    entry_path = file.path(runtime_root, CURRENT_SCRIPT_FILENAME),
    manifest_path = manifest_path,
    manifest = manifest,
    identity = identity
  )
}

SOFTWARE_RUNTIME <- initialize_software_runtime()
SOFTWARE_RUNTIME_ROOT <- SOFTWARE_RUNTIME$runtime_root
SOFTWARE_ENTRY_PATH <- SOFTWARE_RUNTIME$entry_path
SOFTWARE_TREE_MANIFEST <- SOFTWARE_RUNTIME$manifest
SOFTWARE_TREE_IDENTITY <- SOFTWARE_RUNTIME$identity

validate_cli_gse_id <- function(x) {
  if (!is.character(x) || length(x) != 1L || is.na(x)) {
    stop("gse_id must be one character value, for example 'GSE31056'.")
  }
  x <- toupper(trimws(x))
  if (!grepl("^GSE[0-9]+$", x)) {
    stop("Invalid GEO Series accession: ", x)
  }
  x
}

parse_cli_args <- function(args) {
  if (!is.character(args)) {
    stop("Internal CLI error: args must be a character vector.")
  }

  if (length(args) == 1L && identical(args[[1L]], "--help")) {
    return(list(action = "help", status = 0L))
  }
  if (length(args) == 1L && identical(args[[1L]], "--version")) {
    return(list(action = "version", status = 0L))
  }
  if (length(args) == 1L && identical(args[[1L]], "--doctor")) {
    return(list(action = "doctor", status = 0L))
  }
  if (length(args) == 0L) {
    return(list(
      action = "error", status = 2L,
      message = "Exactly one GSE accession is required."
    ))
  }
  if (length(args) != 1L) {
    return(list(
      action = "error", status = 2L,
      message = "Exactly one argument is required; extra arguments are not allowed."
    ))
  }
  if (startsWith(args[[1L]], "-")) {
    return(list(
      action = "error", status = 2L,
      message = paste0("Unknown option: ", args[[1L]])
    ))
  }

  validation <- tryCatch(
    list(gse_id = validate_cli_gse_id(args[[1L]]), error = NULL),
    error = function(e) list(gse_id = NULL, error = conditionMessage(e))
  )
  if (!is.null(validation$error)) {
    return(list(
      action = "error", status = 2L, message = validation$error
    ))
  }

  list(action = "run", status = 0L, gse_id = validation$gse_id)
}

check_analysis_start_directory <- function(
    current_directory = getwd(),
    home_directory = path.expand("~")) {

  current_directory <- normalizePath(
    current_directory, winslash = "/", mustWork = TRUE
  )
  home_directory <- normalizePath(
    home_directory, winslash = "/", mustWork = TRUE
  )

  list(
    allowed = identical(current_directory, home_directory),
    current_directory = current_directory,
    home_directory = home_directory
  )
}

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
    "09_manifest", paste0(gse_id, "_run_manifest.tsv")
  )
  manifest_path <- file.path(target$path, manifest_relative)
  log_relative <- file.path("08_logs", paste0(gse_id, "_run.log"))
  inventory_relative <- file.path(
    "09_manifest", paste0(gse_id, "_artifact_inventory.tsv")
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
    tryCatch(
      readLines(readme_path, warn = FALSE),
      error = function(error) {
        "README.md could not be read for this failed run."
      }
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
      actual_error <- display_value(sub(
        "^error_message:[[:space:]]*", "",
        error_lines[[length(error_lines)]], ignore.case = TRUE
      ))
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
  if (manifest_valid && "script_filename" %in% colnames(manifest)) {
    script_filename <- display_value(manifest$script_filename)
    if (!identical(script_filename, "Not recorded") &&
        !identical(script_filename, "Not reached before failure") &&
        !identical(script_filename, "Not applicable")) {
      add_support_file(file.path("04_scripts", basename(script_filename)))
    }
  }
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

approved_annotation_reference_bundle_url <- function(url) {
  if (!is.character(url) || length(url) != 1L || is.na(url)) return(FALSE)
  if (identical(url, ANNOTATION_REFERENCE_BUNDLE_URL)) return(TRUE)
  match <- regexec(
    "^https://([^/?#]+)(/[^?#]*)?(?:\\?[^#]*)?$",
    url, perl = TRUE
  )
  fields <- regmatches(url, match)[[1L]]
  if (length(fields) != 3L ||
      !identical(fields[[2L]], "release-assets.githubusercontent.com")) {
    return(FALSE)
  }
  grepl(
    paste0(
      "^/github-production-release-asset/1316741226/",
      "[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-",
      "[0-9a-f]{4}-[0-9a-f]{12}$"
    ),
    fields[[3L]], perl = TRUE
  )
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

condition_call_details <- function(error) {
  unknown <- list(
    known = FALSE, function_name = NA_character_,
    namespace = NA_character_, call_text = NA_character_,
    call_type = NA_character_
  )
  scalar_token <- function(value) {
    if (is.symbol(value)) {
      value <- as.character(value)
    }
    if (is.character(value) && length(value) == 1L &&
        !is.na(value) && nzchar(value)) {
      return(value)
    }
    NA_character_
  }
  tryCatch({
    if (!inherits(error, "condition")) return(unknown)
    raw_call <- tryCatch(conditionCall(error), error = function(e) NULL)
    if (is.null(raw_call)) return(unknown)
    details <- unknown
    details$call_type <- typeof(raw_call)
    details$call_text <- tryCatch(
      paste(deparse(raw_call), collapse = " "),
      error = function(e) NA_character_
    )
    if (is.symbol(raw_call)) {
      details$function_name <- scalar_token(raw_call)
      details$known <- !is.na(details$function_name)
      return(details)
    }
    if (!is.call(raw_call) || length(raw_call) < 1L) return(details)
    head <- raw_call[[1L]]
    if (is.symbol(head)) {
      details$function_name <- scalar_token(head)
      details$known <- !is.na(details$function_name)
      return(details)
    }
    if (!is.call(head) || length(head) < 3L) return(details)
    operator <- scalar_token(head[[1L]])
    if (!identical(operator, "::") && !identical(operator, ":::")) {
      return(details)
    }
    namespace <- scalar_token(head[[2L]])
    function_name <- scalar_token(head[[3L]])
    if (is.na(namespace) || is.na(function_name)) return(details)
    details$namespace <- namespace
    details$function_name <- function_name
    details$known <- TRUE
    details
  }, error = function(e) unknown)
}

condition_diagnostic_fields <- function(error) {
  unknown <- list(
    condition_class = "unknown", condition_call = "unknown",
    condition_message = "unknown condition"
  )
  tryCatch({
    if (!inherits(error, "condition")) return(unknown)
    classes <- as.character(class(error))
    classes <- classes[!is.na(classes) & nzchar(classes)]
    details <- condition_call_details(error)
    call_text <- details$call_text
    if (!is.character(call_text) || length(call_text) != 1L ||
        is.na(call_text) || !nzchar(call_text)) {
      call_text <- "unknown"
    }
    message <- tryCatch(
      conditionMessage(error), error = function(e) "unknown condition"
    )
    if (!is.character(message) || length(message) != 1L ||
        is.na(message) || !nzchar(message)) {
      message <- "unknown condition"
    }
    list(
      condition_class = if (length(classes)) {
        paste(classes, collapse = "/")
      } else {
        "unknown"
      },
      condition_call = call_text,
      condition_message = message
    )
  }, error = function(e) unknown)
}

is_dependency_failure_condition <- function(error, .depth = 0L) {
  tryCatch({
    if (!inherits(error, "condition") || length(.depth) != 1L ||
        is.na(.depth) || .depth > 8L) {
      return(FALSE)
    }
    if (inherits(error, c(
      "sop_geo_dependency_failure", "packageNotFoundError",
      "namespaceNotFoundError"
    ))) {
      return(TRUE)
    }
    details <- condition_call_details(error)
    dependency_functions <- c(
      "loadNamespace", "requireNamespace", "library"
    )
    direct <- isTRUE(details$known) &&
      is.character(details$function_name) &&
      length(details$function_name) == 1L &&
      !is.na(details$function_name) &&
      details$function_name %in% dependency_functions
    if (isTRUE(direct)) return(TRUE)
    parent <- tryCatch(error$parent, error = function(e) NULL)
    if (inherits(parent, "condition") && !identical(parent, error)) {
      return(isTRUE(is_dependency_failure_condition(parent, .depth + 1L)))
    }
    FALSE
  }, error = function(e) FALSE)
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
  data.frame(
    package = c("dplyr", "vctrs", "tibble"),
    source = rep("CRAN", 3L),
    minimum_version = c("1.2.1", "0.7.1", "3.2.0"),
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
  list(list(
    check_id = "geoquery_dplyr_mutate",
    packages = c("dplyr", "vctrs", "tibble"),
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
      if (length(cran)) {
        utils::install.packages(
          cran, lib = install_library, dependencies = NA,
          repos = "https://cloud.r-project.org"
        )
      }
      if (isTRUE(input$bootstrap_needed)) {
        utils::install.packages(
          bootstrap, lib = install_library,
          repos = "https://cloud.r-project.org"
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
  worker <- run_dependency_worker(
    "install",
    list(
      cran = cran, bioc = bioc, bootstrap = bootstrap,
      bootstrap_needed = isTRUE(bootstrap_needed),
      install_library = install_library,
      library_paths = library_paths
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
  .libPaths(unique(c(user_library, .libPaths())))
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

download_network_file <- function(
    url, destination, resource_role, sleep_fn = Sys.sleep,
    logger_fn = NULL, perform_fn = NULL,
    approved_url_fn = approved_ncbi_geo_url) {
  if (!is.function(approved_url_fn)) {
    stop("Network acquisition approved-URL predicate must be a function.")
  }
  if (file.exists(destination) && !dir.exists(destination) &&
      isTRUE(file.info(destination)$size > 0)) {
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
  unname(as.character(result)[[1L]])
}

# ============================================================================
# RNA-SEQ EXPECTED-SAMPLE COVERAGE -- SOURCE-SAFE CONTROL PLANE
# ============================================================================
# These helpers use base R only. They are top-level so offline tests can source
# this file and exercise the complete coverage/failure coordination path without
# calling main(), loading Bioconductor packages or accessing GEO/NCBI.

make_gsm_occurrences <- function(values, source, stage = source) {
  values <- as.character(values)
  canonical <- rep(NA_character_, length(values))
  parseable <- !is.na(values) & grepl("^GSM[0-9]+$", values)
  canonical[parseable] <- values[parseable]
  data.frame(
    source = rep(as.character(source), length(values)),
    stage = rep(as.character(stage), length(values)),
    position = seq_along(values),
    raw_value = values,
    canonical_gsm = canonical,
    parse_status = ifelse(parseable, "parsed", "unparseable"),
    stringsAsFactors = FALSE
  )
}

extract_expected_gsm_set <- function(series_membership) {
  if (!is.list(series_membership) || !isTRUE(series_membership$valid) ||
      !is.data.frame(series_membership$occurrences)) {
    stop("A valid authoritative Series SOFT membership audit is required.")
  }
  occurrences <- series_membership$occurrences
  list(
    occurrences = occurrences,
    canonical = sort(unique(occurrences$canonical_gsm[!is.na(
      occurrences$canonical_gsm
    )]))
  )
}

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

validate_series_soft_membership_header <- function(series_lines, header,
                                                   expected_series_accession) {
  if (!is.character(expected_series_accession) ||
      length(expected_series_accession) != 1L ||
      is.na(expected_series_accession) ||
      !grepl("^GSE[0-9]+$", expected_series_accession)) {
    stop("expected_series_accession must exactly match ^GSE[0-9]+$.")
  }

  if (length(series_lines) != 1L) {
    return(list(
      valid = FALSE, status = "coverage_probe_failed",
      detail = paste0("Expected exactly one ^SERIES record; found ",
                      length(series_lines), "."),
      series_accession = NA_character_,
      occurrences = make_gsm_occurrences(
        character(), "Series_SOFT_header", "expected"
      )
    ))
  }

  series_accession <- sub(
    "^\\^SERIES[[:space:]]*=[[:space:]]*\\\"?([^\\\"]+)\\\"?[[:space:]]*$",
    "\\1", series_lines[[1L]], perl = TRUE
  )
  if (!identical(series_accession, expected_series_accession)) {
    return(list(
      valid = FALSE, status = "coverage_probe_failed",
      detail = paste0("SOFT Series accession ", series_accession,
                      " does not exactly match requested accession ",
                      expected_series_accession, "."),
      series_accession = series_accession,
      occurrences = make_gsm_occurrences(
        character(), "Series_SOFT_header", "expected"
      )
    ))
  }

  membership_lines <- grep(
    "^!Series_sample_id[[:space:]]*=", header, value = TRUE
  )
  raw_membership <- sub(
    "^!Series_sample_id[[:space:]]*=[[:space:]]*", "", membership_lines
  )
  quoted <- grepl('^".*"$', raw_membership)
  raw_membership[quoted] <- substring(
    raw_membership[quoted], 2L, nchar(raw_membership[quoted]) - 1L
  )
  occurrences <- make_gsm_occurrences(
    raw_membership, "Series_SOFT_header", "expected"
  )
  unparseable <- sum(occurrences$parse_status == "unparseable")
  parsed_membership <- occurrences$canonical_gsm[
    !is.na(occurrences$canonical_gsm)
  ]
  membership_counts <- table(parsed_membership)
  duplicate_ids <- sort(names(membership_counts)[membership_counts > 1L])
  valid <- nrow(occurrences) > 0L && unparseable == 0L &&
    length(duplicate_ids) == 0L
  detail <- if (!nrow(occurrences)) {
    "Series SOFT header contains no !Series_sample_id membership."
  } else if (unparseable > 0L) {
    paste0("Series SOFT membership contains ", unparseable,
           " unparseable occurrence(s).")
  } else if (length(duplicate_ids)) {
    paste0("Series SOFT membership contains duplicate GSM ID(s): ",
           paste(duplicate_ids, collapse = ";"), ".")
  } else {
    "Authoritative Series SOFT membership is valid."
  }
  list(
    valid = valid,
    status = if (valid) "accepted" else "coverage_probe_failed",
    detail = detail,
    series_accession = series_accession,
    occurrences = occurrences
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
  if (length(accession) != 1L || is.na(accession) ||
      !grepl("^GSM[0-9]+$", accession)) {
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

classify_series_soft_sample_assay_roster <- function(metadata, full_roster) {
  if (!is.data.frame(metadata) || !nrow(metadata)) {
    stop("Series SOFT assay-roster classification requires sample metadata.")
  }
  if (!is.list(full_roster) || !is.data.frame(full_roster$occurrences) ||
      !length(full_roster$canonical)) {
    stop("Series SOFT assay-roster classification requires a full GSM roster.")
  }

  normalize_field <- function(x) {
    gsub("[^a-z0-9]", "", tolower(as.character(x)))
  }
  clean_value <- function(x) {
    x <- trimws(as.character(x))
    x[is.na(x) | x %in% c("", "---", "NA", "N/A", "null", "NULL")] <-
      NA_character_
    x
  }
  field_names <- colnames(metadata)
  normalized_fields <- normalize_field(field_names)
  find_fields <- function(pattern) {
    field_names[grepl(pattern, normalized_fields, perl = TRUE)]
  }
  collapse_row <- function(i, fields) {
    if (!length(fields)) return("")
    values <- clean_value(unlist(
      metadata[i, fields, drop = FALSE], use.names = FALSE
    ))
    paste(values[!is.na(values)], collapse = " | ")
  }
  exact_row_value <- function(i, fields) {
    values <- clean_value(unlist(
      metadata[i, fields, drop = FALSE], use.names = FALSE
    ))
    values <- unique(tolower(values[!is.na(values)]))
    if (length(values) == 1L) values[[1L]] else ""
  }

  accession_fields <- field_names[normalized_fields == "geoaccession"]
  if (length(accession_fields) != 1L) {
    stop("Series SOFT assay-roster metadata requires one geo_accession field.")
  }
  gsm <- toupper(clean_value(metadata[[accession_fields[[1L]]]]))
  full_order <- full_roster$occurrences$canonical_gsm
  full_order <- full_order[!is.na(full_order)]
  if (length(gsm) != length(full_order) || anyNA(gsm) ||
      any(!grepl("^GSM[0-9]+$", gsm)) || anyDuplicated(gsm) ||
      !identical(gsm, full_order)) {
    stop(
      "Series SOFT assay-roster metadata does not exactly match the full roster."
    )
  }

  platform_fields <- find_fields("^platformid$")
  title_fields <- find_fields("^(title|sampletitle)$")
  description_fields <- find_fields("^description[0-9]*$")
  characteristics_fields <- find_fields("^characteristics(ch[0-9]+)?[0-9]*$")
  type_fields <- find_fields("^type(ch[0-9]+)?[0-9]*$")
  molecule_fields <- find_fields("^molecule(ch[0-9]+)?[0-9]*$")
  library_strategy_fields <- find_fields(
    "^librarystrategy(ch[0-9]+)?[0-9]*$"
  )
  library_source_fields <- find_fields(
    "^librarysource(ch[0-9]+)?[0-9]*$"
  )
  library_selection_fields <- find_fields(
    "^libraryselection(ch[0-9]+)?[0-9]*$"
  )
  direct_fields <- unique(c(
    title_fields, description_fields, characteristics_fields,
    type_fields, molecule_fields
  ))

  bulk_expression_pattern <- paste0(
    "(^|[^a-z0-9])rna[[:space:]_-]*seq([^a-z0-9]|$)|",
    "expression[[:space:]_-]*profiling[[:space:]_-]*by[[:space:]_-]*",
    "high[[:space:]_-]*throughput[[:space:]_-]*sequencing|",
    "transcriptome[[:space:]_-]*sequencing|",
    "sequencing[[:space:]_-]*based[[:space:]_-]*expression"
  )
  out_of_scope_pattern <- paste0(
    "hits[[:space:]_-]*clip|clip[[:space:]_-]*seq|",
    "(^|[^a-z])(eclip|iclip)([^a-z]|$)|par[[:space:]_-]*clip|",
    "(^|[^a-z])rip[[:space:]_-]*seq([^a-z]|$)|",
    "rna[[:space:]_-]*binding|rna[[:space:]_-]*interactome|",
    "differential[[:space:]_-]*binding|",
    "chip[[:space:]_-]*seq|chromatin[[:space:]_-]*immunoprecipitation|",
    "atac[[:space:]_-]*seq|chromatin[[:space:]_-]*accessibility|",
    "methylation|bisulfite|cpg[[:space:]_-]*(array|profil|probe)"
  )

  rows <- lapply(seq_len(nrow(metadata)), function(i) {
    direct_text <- tolower(collapse_row(i, direct_fields))
    strategy <- exact_row_value(i, library_strategy_fields)
    library_source <- exact_row_value(i, library_source_fields)
    library_selection <- exact_row_value(i, library_selection_fields)
    platform_id <- collapse_row(i, platform_fields)
    direct_bulk <- nzchar(direct_text) &&
      grepl(bulk_expression_pattern, direct_text, perl = TRUE)
    out_of_scope_text <- paste(direct_text, strategy)
    direct_out_of_scope <- nzchar(out_of_scope_text) &&
      grepl(out_of_scope_pattern, out_of_scope_text, perl = TRUE)
    matched_term <- function(text, pattern) {
      match <- regexpr(pattern, text, perl = TRUE)
      if (match[[1L]] < 0L) "" else trimws(regmatches(text, match))
    }
    bulk_term <- if (direct_bulk) {
      matched_term(direct_text, bulk_expression_pattern)
    } else {
      ""
    }
    out_of_scope_term <- if (direct_out_of_scope) {
      matched_term(out_of_scope_text, out_of_scope_pattern)
    } else {
      ""
    }
    strategy_rnaseq <- identical(
      gsub("[^a-z0-9]", "", strategy), "rnaseq"
    )
    transcriptomic_source <- identical(
      gsub("[^a-z0-9]", "", library_source), "transcriptomic"
    )
    cdna_selection <- identical(
      gsub("[^a-z0-9]", "", library_selection), "cdna"
    )
    structured_bulk <- strategy_rnaseq && transcriptomic_source &&
      (cdna_selection || direct_bulk)
    conflict <- (direct_bulk && direct_out_of_scope) ||
      (strategy_rnaseq && direct_out_of_scope)

    status <- if (
      structured_bulk && !conflict
    ) {
      "eligible_bulk_expression"
    } else if (
      direct_out_of_scope && !direct_bulk && !strategy_rnaseq && !conflict
    ) {
      "explicitly_out_of_scope_assay"
    } else {
      "unresolved"
    }
    evidence <- c(
      if (nzchar(strategy)) paste0("library_strategy=", strategy),
      if (nzchar(library_source)) {
        paste0("library_source=", library_source)
      },
      if (nzchar(library_selection)) {
        paste0("library_selection=", library_selection)
      },
      if (direct_bulk) {
        paste0("sample_expression_assay=", bulk_term)
      },
      if (direct_out_of_scope) {
        paste0("sample_out_of_scope_assay=", out_of_scope_term)
      }
    )
    detail <- if (identical(status, "eligible_bulk_expression")) {
      "Direct GSM metadata establish transcriptomic RNA-seq expression."
    } else if (identical(status, "explicitly_out_of_scope_assay")) {
      paste0(
        "Direct GSM metadata establish an assay outside bulk-expression ",
        "abundance analysis."
      )
    } else if (conflict) {
      "Direct GSM assay evidence is conflicting."
    } else {
      "Direct GSM metadata do not establish one supported assay identity."
    }
    data.frame(
      geo_accession = gsm[[i]],
      platform_id = if (nzchar(platform_id)) platform_id else NA_character_,
      status = status,
      direct_evidence = paste(evidence, collapse = " | "),
      conflict = conflict,
      detail = detail,
      stringsAsFactors = FALSE
    )
  })
  audit <- do.call(rbind, rows)
  rownames(audit) <- NULL

  eligible <- audit$geo_accession[
    audit$status == "eligible_bulk_expression"
  ]
  excluded <- audit$geo_accession[
    audit$status == "explicitly_out_of_scope_assay"
  ]
  unresolved <- audit$geo_accession[audit$status == "unresolved"]
  make_roster <- function(values, source, stage) {
    occurrences <- make_gsm_occurrences(values, source, stage)
    list(
      occurrences = occurrences,
      canonical = sort(unique(occurrences$canonical_gsm[
        !is.na(occurrences$canonical_gsm)
      ]))
    )
  }
  valid <- nrow(audit) == length(full_order) &&
    length(eligible) >= 1L && !length(unresolved) &&
    length(eligible) + length(excluded) == length(full_order)
  summary <- list(
    full_series_samples = as.integer(length(full_order)),
    eligible_expression_samples = as.integer(length(eligible)),
    excluded_other_assay_samples = as.integer(length(excluded)),
    unresolved_samples = as.integer(length(unresolved))
  )
  detail <- paste0(
    "full_series_samples=", summary$full_series_samples,
    "; eligible_expression_samples=", summary$eligible_expression_samples,
    "; excluded_other_assay_samples=",
    summary$excluded_other_assay_samples,
    "; unresolved_samples=", summary$unresolved_samples
  )
  list(
    valid = valid,
    status = if (valid) {
      "accepted_eligible_expression_roster"
    } else {
      "unresolved_assay_roster"
    },
    detail = detail,
    summary = summary,
    audit = audit,
    full_series_roster = full_roster,
    eligible_expression_roster = make_roster(
      eligible, "Series_SOFT_eligible_expression", "expected"
    ),
    excluded_other_assay_roster = make_roster(
      excluded, "Series_SOFT_excluded_other_assay", "excluded"
    ),
    unresolved_roster = make_roster(
      unresolved, "Series_SOFT_unresolved_assay", "unresolved"
    )
  )
}

subset_series_soft_metadata_by_roster <- function(metadata, roster) {
  if (!is.data.frame(metadata) || !nrow(metadata) ||
      !is.list(roster) || !is.data.frame(roster$occurrences)) {
    stop("Eligible Series SOFT metadata subset inputs are invalid.")
  }
  normalized <- gsub("[^a-z0-9]", "", tolower(colnames(metadata)))
  accession_field <- which(normalized == "geoaccession")
  if (length(accession_field) != 1L) {
    stop("Eligible Series SOFT metadata requires one geo_accession field.")
  }
  accession <- toupper(trimws(as.character(metadata[[accession_field]])))
  expected <- roster$occurrences$canonical_gsm
  expected <- expected[!is.na(expected)]
  if (!length(expected) || anyDuplicated(expected) || anyNA(accession) ||
      anyDuplicated(accession)) {
    stop("Eligible Series SOFT metadata contains an invalid GSM identity.")
  }
  index <- match(expected, accession)
  if (anyNA(index)) {
    stop("Eligible Series SOFT metadata is missing one or more expected GSMs.")
  }
  out <- metadata[index, , drop = FALSE]
  observed <- toupper(trimws(as.character(out[[accession_field]])))
  if (!identical(observed, expected)) {
    stop("Eligible Series SOFT metadata could not be ordered by GSM identity.")
  }
  rownames(out) <- expected
  out
}

order_series_soft_metadata_for_count_columns <- function(
    metadata, expected_roster, count_columns) {
  metadata <- subset_series_soft_metadata_by_roster(
    metadata, expected_roster
  )
  count_columns <- toupper(trimws(as.character(count_columns)))
  if (!length(count_columns) || anyNA(count_columns) ||
      any(!grepl("^GSM[0-9]+$", count_columns)) ||
      anyDuplicated(count_columns)) {
    stop("NCBI count columns do not contain unique canonical GSM accessions.")
  }
  expected <- expected_roster$occurrences$canonical_gsm
  expected <- expected[!is.na(expected)]
  if (!setequal(count_columns, expected) ||
      length(count_columns) != length(expected)) {
    stop("NCBI count columns do not exactly match the eligible expression roster.")
  }
  normalized <- gsub("[^a-z0-9]", "", tolower(colnames(metadata)))
  accession_field <- which(normalized == "geoaccession")
  accession <- toupper(trimws(as.character(metadata[[accession_field]])))
  index <- match(count_columns, accession)
  if (anyNA(index) || anyDuplicated(index)) {
    stop("NCBI count columns do not map one-to-one to eligible metadata.")
  }
  out <- metadata[index, , drop = FALSE]
  if (!identical(
    toupper(trimws(as.character(out[[accession_field]]))), count_columns
  )) {
    stop("Eligible metadata ordering does not match NCBI count columns.")
  }
  rownames(out) <- count_columns
  out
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
  parseable <- !is.na(canonical) & grepl("^GSM[0-9]+$", canonical)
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
    identity_projection_mapping = identity_projection_mapping,
    identity_projection_candidates = identity_projection_candidates,
    identity_equivalent_alternatives = identity_equivalent_alternatives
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

build_blocked_source_decision <- function(status, detail,
                                          ncbi_available = TRUE,
                                          ncbi_attempted = TRUE,
                                          supplementary_available = NA,
                                          series_matrix_available = NA) {
  format_flag <- function(x) {
    if (length(x) != 1L || is.na(x)) "unknown" else as.character(isTRUE(x))
  }
  data.frame(
    priority = 1:3,
    source = c(
      "NCBI uniformly computed raw counts",
      "Author supplementary expression table",
      "GEO Series Matrix"
    ),
    available = vapply(
      list(ncbi_available, supplementary_available, series_matrix_available),
      format_flag, character(1)
    ),
    attempted = as.character(c(ncbi_attempted, FALSE, FALSE)),
    status = c(
      status, "blocked_by_higher_priority_failure",
      "blocked_by_higher_priority_failure"
    ),
    selected = as.character(c(FALSE, FALSE, FALSE)),
    detail = c(
      detail,
      paste0("Blocked because priority-1 NCBI route status was ", status, "."),
      paste0("Blocked because priority-1 NCBI route status was ", status, ".")
    ),
    stringsAsFactors = FALSE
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
  decisions <- build_blocked_source_decision(
    status, detail, ncbi_available, ncbi_attempted,
    supplementary_available, series_matrix_available
  )
  write_tsv_fn(decisions, evidence_paths$source_decision)
  invisible(decisions)
}

select_unique_validated_supplementary <- function(candidate_results,
                                                   candidate_scores = NULL) {
  if (!is.list(candidate_results)) {
    stop("Supplementary candidate results must be a list.")
  }
  if (!length(candidate_results)) {
    return(list(status = "not_available", selected_candidate = NA_character_,
                valid_candidates = character(),
                all_valid_candidates = character()))
  }
  candidate_names <- names(candidate_results)
  if (is.null(candidate_names) || any(!nzchar(candidate_names)) ||
      anyDuplicated(candidate_names)) {
    stop("Supplementary candidate results require unique non-empty names.")
  }
  valid_candidates <- candidate_names[vapply(
    candidate_results, function(x) is.list(x) && isTRUE(x$valid), logical(1)
  )]
  all_valid_candidates <- valid_candidates
  if (!is.null(candidate_scores)) {
    if (!is.numeric(candidate_scores) || is.null(names(candidate_scores)) ||
        anyDuplicated(names(candidate_scores)) ||
        !all(candidate_names %in% names(candidate_scores)) ||
        anyNA(candidate_scores[candidate_names])) {
      stop("Supplementary candidate scores must be complete named numeric values.")
    }
  }
  if (length(valid_candidates) > 1L) {
    equivalent <- function(a, b) {
      if (!is.list(a$parsed) || !is.list(b$parsed) ||
          !is.matrix(a$parsed$expr) || !is.matrix(b$parsed$expr) ||
          is.null(rownames(a$parsed$expr)) || is.null(rownames(b$parsed$expr)) ||
          is.null(colnames(a$parsed$expr)) || is.null(colnames(b$parsed$expr)) ||
          !setequal(rownames(a$parsed$expr), rownames(b$parsed$expr)) ||
          !setequal(colnames(a$parsed$expr), colnames(b$parsed$expr))) {
        return(FALSE)
      }
      report_fields <- c(
        "expression_scale", "metadata_mapping_status",
        "metadata_mapping_field", "metadata_mapping_projection"
      )
      report_equal <- all(vapply(report_fields, function(field) {
        if (!is.data.frame(a$report) || !is.data.frame(b$report) ||
            !field %in% colnames(a$report) || !field %in% colnames(b$report)) {
          return(FALSE)
        }
        identical(as.character(a$report[[field]]),
                  as.character(b$report[[field]]))
      }, logical(1)))
      if (!report_equal) return(FALSE)
      features <- sort(rownames(a$parsed$expr))
      samples <- sort(colnames(a$parsed$expr))
      identical(
        unname(a$parsed$expr[features, samples, drop = FALSE]),
        unname(b$parsed$expr[features, samples, drop = FALSE])
      )
    }
    reference <- candidate_results[[valid_candidates[[1L]]]]
    duplicates <- vapply(valid_candidates[-1L], function(candidate) {
      equivalent(reference, candidate_results[[candidate]])
    }, logical(1))
    if (length(duplicates) && all(duplicates)) {
      source_keys <- vapply(valid_candidates, function(candidate) {
        result <- candidate_results[[candidate]]
        paste(
          result$source_url %||% "", result$archive_member_path %||% candidate,
          result$source_sha256 %||% "", sep = "\034"
        )
      }, character(1))
      selected <- valid_candidates[order(source_keys)][[1L]]
      return(list(
        status = "accepted", selected_candidate = selected,
        valid_candidates = valid_candidates,
        all_valid_candidates = all_valid_candidates,
        duplicate_candidates = sort(valid_candidates)
      ))
    }
    return(list(
      status = "ambiguous", selected_candidate = NA_character_,
      valid_candidates = valid_candidates,
      all_valid_candidates = all_valid_candidates
    ))
  }
  if (length(valid_candidates) == 1L) {
    return(list(
      status = "accepted", selected_candidate = valid_candidates[[1L]],
      valid_candidates = valid_candidates,
      all_valid_candidates = all_valid_candidates
    ))
  }
  list(
    status = "validation_failed", selected_candidate = NA_character_,
    valid_candidates = character(), all_valid_candidates = character()
  )
}

machine_scalar <- function(value, field, allow_na = FALSE) {
  value <- as.character(value)
  if (length(value) != 1L) {
    stop("Machine record requires one ", field, " value.")
  }
  if (is.na(value)) {
    if (isTRUE(allow_na)) return(NA_character_)
    stop("Machine record requires a non-missing ", field, " value.")
  }
  value <- trimws(gsub("[\t\r\n]+", " ", enc2utf8(value)))
  if (!nzchar(value)) {
    if (isTRUE(allow_na)) return(NA_character_)
    stop("Machine record requires a non-empty ", field, " value.")
  }
  value
}

machine_optional_scalar <- function(value, field) {
  if (is.null(value) || !length(value) || is.na(value)) {
    return(NA_character_)
  }
  machine_scalar(value, field, allow_na = TRUE)
}

format_machine_timestamp <- function(value) {
  if (!inherits(value, "POSIXt")) {
    value <- as.POSIXct(value)
  }
  if (length(value) != 1L || is.na(value)) {
    stop("Machine timestamp must contain one valid time.")
  }
  timezone <- attr(value, "tzone")
  timezone <- if (length(timezone) && nzchar(timezone[[1L]])) {
    timezone[[1L]]
  } else {
    ""
  }
  stamp <- format(value, "%Y-%m-%dT%H:%M:%S%z", tz = timezone)
  sub("([+-][0-9]{2})([0-9]{2})$", "\\1:\\2", stamp)
}

write_canonical_tsv <- function(x, path) {
  if (!is.data.frame(x) || anyDuplicated(colnames(x))) {
    stop("Canonical TSV writer requires a data frame with unique columns.")
  }
  x[] <- lapply(x, function(column) {
    if (is.logical(column)) {
      ifelse(is.na(column), NA_character_, ifelse(column, "TRUE", "FALSE"))
    } else {
      as.character(column)
    }
  })
  values <- unlist(x, use.names = FALSE)
  values <- values[!is.na(values)]
  if (any(grepl("[\t\r\n]", values))) {
    stop("Canonical TSV values cannot contain tabs or line breaks.")
  }
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  utils::write.table(
    x, file = path, sep = "\t", quote = FALSE, row.names = FALSE,
    col.names = TRUE, na = "NA", eol = "\n", fileEncoding = "UTF-8"
  )
  invisible(x)
}

read_canonical_tsv <- function(path) {
  utils::read.delim(
    path, stringsAsFactors = FALSE, check.names = FALSE, quote = "",
    comment.char = "", colClasses = "character", na.strings = "NA",
    fileEncoding = "UTF-8"
  )
}

sha256_file_machine <- function(path) {
  if (!file.exists(path) || dir.exists(path)) {
    stop("Cannot checksum missing or non-file artifact: ", path)
  }
  sha256sum_path <- unname(Sys.which("sha256sum"))
  shasum_path <- unname(Sys.which("shasum"))
  if (nzchar(sha256sum_path)) {
    backend <- "sha256sum"
    command <- sha256sum_path
    arguments <- shQuote(path)
  } else if (nzchar(shasum_path)) {
    backend <- "shasum"
    command <- shasum_path
    arguments <- c("-a", "256", shQuote(path))
  } else {
    stop(
      paste0(
        "No supported SHA-256 backend is available: neither sha256sum nor ",
        "shasum was found on PATH."
      ),
      call. = FALSE
    )
  }
  output <- tryCatch(
    suppressWarnings(system2(
      command, arguments, stdout = TRUE, stderr = TRUE
    )),
    error = function(error) {
      stop(
        backend, " could not be executed for project artifact: ",
        conditionMessage(error), call. = FALSE
      )
    }
  )
  status <- attr(output, "status")
  if (!is.null(status) && status != 0L) {
    stop(
      backend, " failed for project artifact with exit status ", status, ".",
      call. = FALSE
    )
  }
  if (!length(output) || all(!nzchar(trimws(output)))) {
    stop(backend, " returned no checksum output.", call. = FALSE)
  }
  if (length(output) != 1L) {
    stop(
      backend, " returned non-canonical SHA-256 output.", call. = FALSE
    )
  }
  checksum <- strsplit(output[[1L]], "[[:space:]]+")[[1L]][[1L]]
  checksum <- tolower(checksum)
  if (!grepl("^[0-9a-f]{64}$", checksum)) {
    stop(
      backend, " returned a non-canonical SHA-256 digest.", call. = FALSE
    )
  }
  checksum
}

# ============================================================================
# STAGE 1 EXPRESSION-UNIT CONTRACT -- PURE CONTROL-PLANE HELPERS
# ============================================================================

STAGE1_SCHEMA_ID <- "sop-geo-001/expression-units/1"
STAGE1_NCBI_SOURCE_ID <- "ncbi_geo_uniform_counts"
STAGE1_NCBI_SOURCE_NAME <-
  "NCBI GEO uniformly computed RNA-seq counts"

new_stage1_review_condition <- function(reason_code, ..., provenance_reason = NA_character_) {
  reason_code <- as.character(reason_code)
  if (length(reason_code) != 1L || is.na(reason_code) ||
      !grepl("^[A-Z][A-Z0-9_]+$", reason_code)) {
    stop("Stage 1 scientific reason code is invalid.")
  }
  structure(
    list(
      message = paste0(..., collapse = ""), call = NULL,
      reason_code = reason_code,
      provenance_reason = as.character(provenance_reason)[[1L]]
    ),
    class = c(
      "sop_geo_stage1_scientific_review", "sop_geo_scientific_review_stop",
      "error", "condition"
    )
  )
}

stage1_stop_review <- function(reason_code, ..., provenance_reason = NA_character_) {
  stop(new_stage1_review_condition(
    reason_code, ..., provenance_reason = provenance_reason
  ))
}

stage1_sha256_text <- function(value) {
  value <- paste0(as.character(value), collapse = "")
  path <- tempfile("sop_geo_stage1_digest_")
  on.exit(unlink(path, force = TRUE), add = TRUE)
  connection <- file(path, open = "wb")
  on.exit(try(close(connection), silent = TRUE), add = TRUE)
  writeBin(charToRaw(enc2utf8(value)), connection)
  close(connection)
  sha256_file_machine(path)
}

stage1_canonical_gsm <- function(values, field = "GSM roster") {
  values <- toupper(trimws(as.character(values)))
  if (!length(values) || anyNA(values) ||
      any(!grepl("^GSM[0-9]+$", values))) {
    stage1_stop_review(
      "CANONICAL_GSM_IDENTITY_INVALID", field,
      " must contain only canonical GSM accessions."
    )
  }
  values
}

stage1_unit_identity <- function(gse_id, gsm_roster) {
  gse_id <- toupper(trimws(as.character(gse_id)))
  if (length(gse_id) != 1L || is.na(gse_id) ||
      !grepl("^GSE[0-9]+$", gse_id)) {
    stop("Expression-unit GSE identity is invalid.")
  }
  gsm_roster <- sort(unique(stage1_canonical_gsm(gsm_roster)))
  digest <- stage1_sha256_text(paste(gsm_roster, collapse = "\n"))
  list(
    unit_id = paste0(gse_id, "__EU__", substring(digest, 1L, 16L)),
    unit_digest_sha256 = digest,
    gsm_roster = gsm_roster
  )
}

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

stage1_validate_partition <- function(authoritative_in_scope, unit_rosters) {
  authoritative_in_scope <- sort(unique(stage1_canonical_gsm(
    authoritative_in_scope, "Authoritative in-scope roster"
  )))
  if (!is.list(unit_rosters) || !length(unit_rosters)) {
    stage1_stop_review(
      "GSE_UNIT_UNION_INCOMPLETE", "No non-empty expression unit was produced."
    )
  }
  units <- lapply(unit_rosters, function(x) {
    values <- stage1_canonical_gsm(x, "Expression-unit roster")
    if (anyDuplicated(values)) {
      stage1_stop_review(
        "DUPLICATE_GSM_WITHIN_UNIT", "An expression unit contains duplicate GSMs."
      )
    }
    sort(values)
  })
  combined <- unlist(units, use.names = FALSE)
  if (anyDuplicated(combined)) {
    stage1_stop_review(
      "GSE_UNITS_NOT_DISJOINT", "A canonical GSM belongs to multiple expression units."
    )
  }
  if (!identical(sort(combined), authoritative_in_scope)) {
    stage1_stop_review(
      "GSE_UNIT_UNION_INCOMPLETE",
      "Expression-unit union does not equal the authoritative in-scope roster."
    )
  }
  invisible(TRUE)
}

stage1_build_expression_units <- function(gse_id, authoritative_in_scope,
                                          membership_records) {
  roster <- sort(unique(stage1_canonical_gsm(authoritative_in_scope)))
  required <- c("gsm", "platform_accession", "experiment_id")
  if (!is.data.frame(membership_records) ||
      !all(required %in% colnames(membership_records))) {
    stop("Expression-unit membership records lack required fields.")
  }
  records <- membership_records
  records$gsm <- stage1_canonical_gsm(records$gsm, "Membership GSM")
  if (anyDuplicated(records$gsm) || !setequal(records$gsm, roster)) {
    stage1_stop_review(
      "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
      "Membership evidence does not map every in-scope GSM exactly once."
    )
  }
  for (field in c("platform_accession", "experiment_id")) {
    records[[field]] <- trimws(as.character(records[[field]]))
    if (anyNA(records[[field]]) || any(!nzchar(records[[field]]))) {
      stage1_stop_review(
        "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
        "Unit membership requires complete platform and experiment authority."
      )
    }
  }
  grouping <- paste(records$platform_accession, records$experiment_id, sep = "\034")
  grouped <- split(records$gsm, grouping)
  units <- lapply(grouped, function(unit_gsm) {
    identity <- stage1_unit_identity(gse_id, unit_gsm)
    indices <- match(identity$gsm_roster, records$gsm)
    c(identity, list(
      platform_accession = unique(records$platform_accession[indices])[[1L]],
      experiment_membership_authority = "author_declared_experiment_id",
      experiment_id = unique(records$experiment_id[indices])[[1L]],
      gsm_count = length(identity$gsm_roster)
    ))
  })
  unit_ids <- vapply(units, `[[`, character(1), "unit_id")
  if (anyDuplicated(unit_ids)) {
    stop("Truncated expression-unit digest collision.")
  }
  units <- units[order(unit_ids)]
  for (i in seq_along(units)) units[[i]]$unit_ordinal <- as.integer(i)
  stage1_validate_partition(roster, lapply(units, `[[`, "gsm_roster"))
  units
}

stage1_partition_soft_metadata <- function(gse_id, authoritative_in_scope,
                                           metadata) {
  roster <- sort(unique(stage1_canonical_gsm(authoritative_in_scope)))
  if (!is.data.frame(metadata) || !nrow(metadata)) {
    stage1_stop_review(
      "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
      "Series SOFT sample metadata are unavailable for unit partitioning."
    )
  }
  normalized <- gsub("[^a-z0-9]", "", tolower(colnames(metadata)))
  accession_field <- which(normalized == "geoaccession")
  if (length(accession_field) != 1L) {
    stage1_stop_review(
      "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
      "Unit partitioning requires one Series SOFT geo_accession field."
    )
  }
  accession <- toupper(trimws(as.character(metadata[[accession_field]])))
  index <- match(roster, accession)
  if (anyNA(index) || anyDuplicated(index)) {
    stage1_stop_review(
      "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
      "Series SOFT metadata do not cover every in-scope GSM exactly once."
    )
  }
  selected <- metadata[index, , drop = FALSE]
  collapse_fields <- function(fields) {
    if (!length(fields)) return(rep(NA_character_, nrow(selected)))
    vapply(seq_len(nrow(selected)), function(i) {
      values <- trimws(as.character(unlist(
        selected[i, fields, drop = FALSE], use.names = FALSE
      )))
      values <- values[!is.na(values) & nzchar(values)]
      if (!length(values)) NA_character_ else
        paste(tolower(gsub("[[:space:]]+", " ", values)), collapse = " | ")
    }, character(1))
  }
  platform_fields <- which(normalized == "platformid")
  organism_fields <- which(grepl("^(organism|taxid)(ch[0-9]+)?[0-9]*$", normalized))
  if (length(platform_fields) != 1L || !length(organism_fields)) {
    stage1_stop_review(
      "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
      "Unit partitioning requires complete platform and organism metadata."
    )
  }
  platform <- toupper(trimws(as.character(selected[[platform_fields]])))
  organism <- collapse_fields(organism_fields)
  if (anyNA(platform) || any(!grepl("^GPL[0-9]+$", platform)) ||
      anyNA(organism)) {
    stage1_stop_review(
      "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
      "Platform or organism membership evidence is incomplete."
    )
  }
  explicit_fields <- which(grepl(
    "^(experimentid|experimentaccession|experimentidentifier|experimentname)[0-9]*$",
    normalized
  ))
  processing_fields <- which(grepl("^dataprocessing[0-9]*$", normalized))
  explicit <- collapse_fields(explicit_fields)
  processing <- collapse_fields(processing_fields)
  experiment <- if (length(explicit_fields) && !anyNA(explicit)) {
    paste0("AUTHOR_EXPERIMENT__", explicit)
  } else if (length(processing_fields) && !anyNA(processing)) {
    paste0("PROCESSING_SEMANTICS__", processing)
  } else {
    rep("COMPLETE_SINGLE_EXPERIMENT", length(roster))
  }
  records <- data.frame(
    gsm = roster, platform_accession = platform,
    experiment_id = paste(organism, experiment, sep = "\035"),
    stringsAsFactors = FALSE
  )
  units <- stage1_build_expression_units(gse_id, roster, records)
  for (i in seq_along(units)) {
    unit_rows <- match(units[[i]]$gsm_roster, roster)
    units[[i]]$experiment_membership_authority <- if (
      startsWith(experiment[unit_rows[[1L]]], "AUTHOR_EXPERIMENT__")
    ) {
      "author_declared_experiment_identifier"
    } else if (startsWith(
      experiment[unit_rows[[1L]]], "PROCESSING_SEMANTICS__"
    )) {
      "complete_author_declared_processing_semantics"
    } else {
      "complete_single_experiment_roster"
    }
    units[[i]]$processing_semantics <- unique(processing[unit_rows])[[1L]] %||%
      "not_separately_declared"
    units[[i]]$organism_boundary <- unique(organism[unit_rows])[[1L]]
  }
  units
}

stage1_route_decision <- function(assay_class, series_matrix_available,
                                  ncbi_complete, supplementary_complete,
                                  ncbi_status = "unavailable") {
  assay_class <- tolower(trimws(as.character(assay_class)))
  if (identical(assay_class, "microarray")) {
    if (!isTRUE(series_matrix_available)) {
      stage1_stop_review(
        "NO_VALIDATED_EXPRESSION_SOURCE", "No validated PR-01 source is available."
      )
    }
    return(list(
      route_id = "PR-01", source_id = "geo_series_matrix",
      source_display_name = "GEO Series Matrix", legacy_compatible = TRUE,
      mix_sources = FALSE
    ))
  }
  if (!identical(assay_class, "rnaseq")) {
    stage1_stop_review(
      "ASSAY_CLASS_UNRESOLVED", "Expression assay class is not uniquely supported."
    )
  }
  if (isTRUE(ncbi_complete)) {
    return(list(
      route_id = "PR-02", source_id = STAGE1_NCBI_SOURCE_ID,
      source_display_name = STAGE1_NCBI_SOURCE_NAME,
      legacy_compatible = TRUE, mix_sources = FALSE
    ))
  }
  if (isTRUE(supplementary_complete)) {
    return(list(
      route_id = "PR-03", source_id = "validated_author_source",
      source_display_name = "Validated author expression source",
      legacy_compatible = TRUE, mix_sources = FALSE,
      fallback_from_ncbi = identical(ncbi_status, "incomplete")
    ))
  }
  stage1_stop_review(
    "NO_VALIDATED_EXPRESSION_SOURCE",
    "RNA-seq has no complete validated PR-02 or PR-03 source; Series Matrix expression is forbidden.",
    provenance_reason = if (isTRUE(series_matrix_available)) {
      "RNASEQ_SERIES_MATRIX_FORBIDDEN"
    } else {
      NA_character_
    }
  )
}

stage1_identity_normalize <- function(value, recipe) {
  value <- trimws(as.character(value))
  if (recipe %in% c("casefold", "whitespace_casefold", "title_prefix")) {
    value <- tolower(value)
  }
  if (recipe %in% c("whitespace_casefold", "title_prefix")) {
    value <- gsub("[[:space:]]+", " ", value, perl = TRUE)
  }
  if (identical(recipe, "title_prefix")) {
    has_delimiter <- grepl(": ", value, fixed = TRUE)
    value[has_delimiter] <- sub(": .*$", "", value[has_delimiter])
  }
  value
}

stage1_header_gsm_token <- function(header) {
  matches <- gregexpr("GSM[0-9]+", toupper(as.character(header)), perl = TRUE)
  lapply(seq_along(header), function(i) {
    values <- regmatches(toupper(as.character(header)[[i]]), matches[i])[[1L]]
    unique(values[values != ""])
  })
}

stage1_affix_scale_token <- function(scale_id) {
  scale_id <- tolower(trimws(as.character(scale_id)))
  tokens <- c(
    tpm = "TPM", cpm = "CPM", vst = "VST", rlog = "rlog",
    fpkm = "FPKM", rpkm = "RPKM", raw_counts = "counts",
    estimated_counts = "counts"
  )
  if (length(scale_id) != 1L || is.na(scale_id) || !scale_id %in% names(tokens)) {
    return(NA_character_)
  }
  unname(tokens[[scale_id]])
}

stage1_identity_base_normalize <- function(value, casefold = TRUE) {
  value <- trimws(as.character(value))
  value <- gsub("[[:space:]]+", " ", value, perl = TRUE)
  if (isTRUE(casefold)) value <- tolower(value)
  value
}

stage1_common_boundary_prefixes <- function(values) {
  display_values <- stage1_identity_base_normalize(values, casefold = FALSE)
  normalized_values <- stage1_identity_base_normalize(values, casefold = TRUE)
  if (!length(normalized_values) || anyNA(normalized_values) ||
      any(!nzchar(normalized_values))) {
    return(data.frame(
      normalized_prefix = character(), literal_prefix = character(),
      stringsAsFactors = FALSE
    ))
  }
  maximum <- min(nchar(normalized_values, type = "chars"))
  common_length <- 0L
  if (maximum > 0L) {
    for (position in seq_len(maximum)) {
      pieces <- substr(normalized_values, 1L, position)
      if (length(unique(pieces)) != 1L) break
      common_length <- position
    }
  }
  if (!common_length) {
    return(data.frame(
      normalized_prefix = character(), literal_prefix = character(),
      stringsAsFactors = FALSE
    ))
  }
  common <- substr(normalized_values[[1L]], 1L, common_length)
  positions <- which(vapply(seq_len(nchar(common, type = "chars")), function(i) {
    grepl("[-_:[:space:]]$", substr(common, 1L, i), perl = TRUE)
  }, logical(1)))
  if (!length(positions)) {
    return(data.frame(
      normalized_prefix = character(), literal_prefix = character(),
      stringsAsFactors = FALSE
    ))
  }
  data.frame(
    normalized_prefix = vapply(
      positions, function(i) substr(common, 1L, i), character(1)
    ),
    literal_prefix = vapply(
      positions,
      function(i) substr(display_values[[1L]], 1L, i), character(1)
    ),
    stringsAsFactors = FALSE
  )
}

stage1_remove_terminal_scale_suffix <- function(values, scale_token) {
  normalized <- stage1_identity_base_normalize(values, casefold = TRUE)
  token <- stage1_identity_base_normalize(scale_token, casefold = TRUE)
  suffix <- paste0(" ", token)
  has_suffix <- endsWith(normalized, suffix)
  normalized[has_suffix] <- substr(
    normalized[has_suffix], 1L,
    nchar(normalized[has_suffix], type = "chars") -
      nchar(suffix, type = "chars")
  )
  stage1_identity_base_normalize(normalized, casefold = TRUE)
}

stage1_project_boundary_affixes <- function(headers, metadata_values,
                                             scale_token, normalized_prefix) {
  header_base <- stage1_identity_base_normalize(headers, casefold = TRUE)
  metadata_base <- stage1_identity_base_normalize(
    metadata_values, casefold = TRUE
  )
  header_suffix_projected <- stage1_remove_terminal_scale_suffix(
    header_base, scale_token
  )
  remove_prefix_once <- function(values) {
    present <- startsWith(values, normalized_prefix)
    values[present] <- substr(
      values[present], nchar(normalized_prefix, type = "chars") + 1L,
      nchar(values[present], type = "chars")
    )
    stage1_identity_base_normalize(values, casefold = TRUE)
  }
  list(
    header_base = header_base,
    header_after_scale_suffix = header_suffix_projected,
    header_projected = remove_prefix_once(header_suffix_projected),
    metadata_base = metadata_base,
    metadata_projected = remove_prefix_once(metadata_base)
  )
}

stage1_map_sample_headers <- function(headers, metadata,
                                      validated_scale_id = NA_character_,
                                      source_scale_ids = validated_scale_id) {
  headers <- as.character(headers)
  if (!length(headers) || anyNA(headers) || !is.data.frame(metadata) ||
      !nrow(metadata)) {
    stage1_stop_review(
      "CANONICAL_GSM_BIJECTION_UNRESOLVED", "Sample identity inputs are incomplete."
    )
  }
  accession_fields <- which(
    gsub("[^a-z0-9]", "", tolower(colnames(metadata))) == "geoaccession"
  )
  if (length(accession_fields) != 1L) {
    stage1_stop_review(
      "CANONICAL_GSM_BIJECTION_UNRESOLVED", "Metadata requires one GEO accession field."
    )
  }
  roster <- stage1_canonical_gsm(metadata[[accession_fields]], "Metadata GSM")
  if (anyDuplicated(roster)) {
    stage1_stop_review(
      "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN", "Metadata GSM identity is duplicated."
    )
  }
  tokens <- stage1_header_gsm_token(headers)
  if (any(lengths(tokens) > 1L)) {
    stage1_stop_review(
      "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN",
      "An expression header contains multiple distinct GSM tokens."
    )
  }
  direct <- lengths(tokens) == 1L
  mapped <- rep(NA_character_, length(headers))
  mapped[direct] <- vapply(tokens[direct], `[[`, character(1), 1L)
  if (any(!mapped[direct] %in% roster) || anyDuplicated(mapped[direct])) {
    stage1_stop_review(
      "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN",
      "Direct GSM columns are duplicated or outside the authoritative roster."
    )
  }
  identity_method <- ifelse(direct, "direct_gsm_token", NA_character_)
  identity_field <- rep(NA_character_, length(headers))
  recipe_used <- rep(NA_character_, length(headers))
  original_metadata_value <- rep(NA_character_, length(headers))
  base_normalized_header <- rep(NA_character_, length(headers))
  scale_suffix_projected_header <- rep(NA_character_, length(headers))
  base_normalized_metadata <- rep(NA_character_, length(headers))
  projected_metadata_identity <- rep(NA_character_, length(headers))
  projected_identity <- rep(NA_character_, length(headers))
  literal_scale_suffix <- rep(NA_character_, length(headers))
  literal_shared_prefix <- rep(NA_character_, length(headers))
  candidate_audit <- list()
  remaining_columns <- which(!direct)
  if (length(remaining_columns)) {
    remaining_rows <- which(!roster %in% mapped[direct])
    fields <- setdiff(seq_along(metadata), accession_fields)
    recipes <- c("trim", "casefold", "whitespace_casefold", "title_prefix")
    candidates <- list()
    candidate_details <- list()
    for (field in fields) for (recipe in recipes) {
      field_values <- stage1_identity_normalize(metadata[[field]][remaining_rows], recipe)
      column_values <- stage1_identity_normalize(headers[remaining_columns], recipe)
      key <- paste(colnames(metadata)[[field]], recipe, sep = "\034")
      valid <- !(anyNA(field_values) || any(!nzchar(field_values)) ||
        anyDuplicated(field_values) || anyDuplicated(column_values))
      index <- if (valid) match(column_values, field_values) else integer()
      valid <- valid && !anyNA(index) &&
        length(unique(index)) == length(remaining_rows) &&
        length(index) == length(remaining_rows)
      candidate_audit[[length(candidate_audit) + 1L]] <- data.frame(
        identity_method = "global_strict_metadata_bijection",
        metadata_field = colnames(metadata)[[field]], recipe = recipe,
        scale_id = NA_character_, literal_scale_suffix = NA_character_,
        literal_shared_prefix = NA_character_, valid_bijection = valid,
        mapping_signature = if (valid) {
          paste(roster[remaining_rows][index], collapse = "\034")
        } else {
          NA_character_
        },
        transformation_count = match(recipe, recipes) - 1L,
        stringsAsFactors = FALSE
      )
      if (valid) {
        candidates[[key]] <- roster[remaining_rows][index]
        candidate_details[[key]] <- list(
          method = "global_strict_metadata_bijection",
          field = colnames(metadata)[[field]], recipe = recipe,
          metadata_values = as.character(metadata[[field]][remaining_rows]),
          metadata_projected = field_values, header_base = column_values,
          header_suffix_projected = column_values,
          header_projected = column_values, index = index,
          scale_id = NA_character_, scale_suffix = NA_character_,
          shared_prefix = NA_character_, transformation_count =
            match(recipe, recipes) - 1L
        )
      }
    }

    normalized_scale_ids <- tolower(trimws(as.character(source_scale_ids)))
    normalized_validated_scale <- tolower(trimws(as.character(validated_scale_id)))
    scale_token <- stage1_affix_scale_token(normalized_validated_scale)
    affix_scale_valid <- length(normalized_validated_scale) == 1L &&
      !is.na(normalized_validated_scale) && nzchar(normalized_validated_scale) &&
      !is.na(scale_token) && length(normalized_scale_ids) >= 1L &&
      !anyNA(normalized_scale_ids) && all(nzchar(normalized_scale_ids)) &&
      length(unique(normalized_scale_ids)) == 1L &&
      identical(unique(normalized_scale_ids), normalized_validated_scale)
    if (affix_scale_valid) for (field in fields) {
      metadata_values <- as.character(metadata[[field]][remaining_rows])
      prefixes <- stage1_common_boundary_prefixes(metadata_values)
      if (!nrow(prefixes)) next
      for (prefix_index in seq_len(nrow(prefixes))) {
        projected <- stage1_project_boundary_affixes(
          headers[remaining_columns], metadata_values, scale_token,
          prefixes$normalized_prefix[[prefix_index]]
        )
        valid <- !(anyNA(projected$metadata_projected) ||
          anyNA(projected$header_projected) ||
          any(!nzchar(projected$metadata_projected)) ||
          any(!nzchar(projected$header_projected)) ||
          anyDuplicated(projected$metadata_projected) ||
          anyDuplicated(projected$header_projected))
        index <- if (valid) {
          match(projected$header_projected, projected$metadata_projected)
        } else {
          integer()
        }
        valid <- valid && !anyNA(index) &&
          length(index) == length(remaining_rows) &&
          length(unique(index)) == length(remaining_rows)
        key <- paste(
          colnames(metadata)[[field]],
          "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION",
          prefixes$normalized_prefix[[prefix_index]], sep = "\034"
        )
        candidate_audit[[length(candidate_audit) + 1L]] <- data.frame(
          identity_method = "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION",
          metadata_field = colnames(metadata)[[field]],
          recipe = "trim+whitespace_collapse+casefold+boundary_affixes",
          scale_id = normalized_validated_scale,
          literal_scale_suffix = paste0(" ", scale_token),
          literal_shared_prefix = prefixes$literal_prefix[[prefix_index]],
          valid_bijection = valid,
          mapping_signature = if (valid) {
            paste(roster[remaining_rows][index], collapse = "\034")
          } else {
            NA_character_
          },
          transformation_count = 2L,
          stringsAsFactors = FALSE
        )
        if (valid) {
          candidates[[key]] <- roster[remaining_rows][index]
          candidate_details[[key]] <- list(
            method = "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION",
            field = colnames(metadata)[[field]],
            recipe = "trim+whitespace_collapse+casefold+boundary_affixes",
            metadata_values = metadata_values,
            metadata_projected = projected$metadata_projected,
            header_base = projected$header_base,
            header_suffix_projected = projected$header_after_scale_suffix,
            header_projected = projected$header_projected, index = index,
            scale_id = normalized_validated_scale,
            scale_suffix = paste0(" ", scale_token),
            shared_prefix = prefixes$literal_prefix[[prefix_index]],
            transformation_count = 2L
          )
        }
      }
    }
    if (!length(candidates)) {
      code <- if (any(direct)) {
        "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN"
      } else {
        "CANONICAL_GSM_BIJECTION_UNRESOLVED"
      }
      stage1_stop_review(code, "No global strict metadata-field bijection exists.")
    }
    mapping_signatures <- vapply(candidates, paste, collapse = "\034", character(1))
    if (length(unique(mapping_signatures)) > 1L) {
      candidate_methods <- vapply(
        candidate_details, `[[`, character(1), "method"
      )
      stage1_stop_review(
        if (any(candidate_methods == "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION")) {
          "CONFLICTING_CANONICAL_GSM_BIJECTIONS"
        } else {
          "CONFLICTING_METADATA_FIELD_BIJECTIONS"
        },
        "Multiple valid metadata fields imply conflicting GSM mappings."
      )
    }
    candidate_order <- order(
      vapply(candidate_details, `[[`, numeric(1), "transformation_count"),
      names(candidate_details)
    )
    selected_key <- names(candidate_details)[candidate_order][[1L]]
    selected <- candidate_details[[selected_key]]
    mapped[remaining_columns] <- candidates[[selected_key]]
    identity_method[remaining_columns] <- selected$method
    identity_field[remaining_columns] <- selected$field
    recipe_used[remaining_columns] <- selected$recipe
    original_metadata_value[remaining_columns] <-
      selected$metadata_values[selected$index]
    base_normalized_header[remaining_columns] <- selected$header_base
    scale_suffix_projected_header[remaining_columns] <-
      selected$header_suffix_projected
    base_normalized_metadata[remaining_columns] <-
      stage1_identity_base_normalize(
        selected$metadata_values[selected$index], casefold = TRUE
      )
    projected_metadata_identity[remaining_columns] <-
      selected$metadata_projected[selected$index]
    projected_identity[remaining_columns] <- selected$header_projected
    literal_scale_suffix[remaining_columns] <- selected$scale_suffix
    literal_shared_prefix[remaining_columns] <- selected$shared_prefix
  }
  if (anyNA(mapped) || anyDuplicated(mapped) || !setequal(mapped, roster)) {
    stage1_stop_review(
      "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN",
      "Canonical GSM mapping is not a complete bijection."
    )
  }
  result <- data.frame(
    original_header = headers, gsm = mapped,
    identity_method = identity_method, identity_field = identity_field,
    normalization_recipe = recipe_used,
    original_metadata_value = original_metadata_value,
    base_normalized_header = base_normalized_header,
    scale_suffix_projected_header = scale_suffix_projected_header,
    base_normalized_metadata = base_normalized_metadata,
    projected_metadata_identity = projected_metadata_identity,
    projected_identity = projected_identity,
    validated_scale_id = ifelse(
      identity_method == "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION",
      tolower(trimws(as.character(validated_scale_id))), NA_character_
    ),
    literal_scale_suffix = literal_scale_suffix,
    literal_shared_prefix = literal_shared_prefix,
    stringsAsFactors = FALSE
  )
  candidate_table <- if (length(candidate_audit)) {
    do.call(rbind, candidate_audit)
  } else {
    data.frame()
  }
  rownames(candidate_table) <- NULL
  attr(result, "identity_projection_candidates") <- candidate_table
  valid_candidates <- candidate_table[candidate_table$valid_bijection, , drop = FALSE]
  attr(result, "identity_equivalent_alternatives") <- valid_candidates
  result
}

stage1_candidate_key <- function(candidate) {
  paste(
    as.character(candidate$source_url %||% ""),
    as.character(candidate$member_path %||% ""),
    as.character(candidate$file_sha256 %||% ""), sep = "\034"
  )
}

stage1_candidate_compatible <- function(a, b) {
  fields <- c(
    "scale_id", "transform_state", "feature_identity_type",
    "reference_identity", "processing_semantics"
  )
  scalar_equal <- all(vapply(fields, function(field) {
    identical(as.character(a[[field]]), as.character(b[[field]]))
  }, logical(1)))
  scalar_equal && identical(sort(rownames(a$matrix)), sort(rownames(b$matrix))) &&
    !anyDuplicated(rownames(a$matrix)) && !anyDuplicated(rownames(b$matrix))
}

stage1_align_candidate_matrix <- function(candidate, feature_order, sample_order) {
  candidate$matrix[match(feature_order, rownames(candidate$matrix)),
                   match(sample_order, colnames(candidate$matrix)), drop = FALSE]
}

stage1_scientific_matrix_equivalent <- function(a, b) {
  if (!stage1_candidate_compatible(a, b) ||
      !setequal(colnames(a$matrix), colnames(b$matrix))) return(FALSE)
  features <- sort(rownames(a$matrix))
  samples <- sort(colnames(a$matrix))
  identical(
    unname(stage1_align_candidate_matrix(a, features, samples)),
    unname(stage1_align_candidate_matrix(b, features, samples))
  )
}

stage1_resolve_unit_source <- function(unit_roster, candidates) {
  roster <- sort(unique(stage1_canonical_gsm(unit_roster, "Unit roster")))
  if (!is.list(candidates) || !length(candidates)) {
    stage1_stop_review(
      "NO_VALIDATED_EXPRESSION_SOURCE", "No validated source candidate is available."
    )
  }
  for (i in seq_along(candidates)) {
    candidate <- candidates[[i]]
    if (!is.list(candidate) || !is.matrix(candidate$matrix) ||
        !nrow(candidate$matrix) || !ncol(candidate$matrix) ||
        is.null(rownames(candidate$matrix)) || is.null(colnames(candidate$matrix))) {
      stage1_stop_review(
        "SOURCE_CANDIDATE_INVALID", "A source candidate is not a feature-by-sample matrix."
      )
    }
    columns <- stage1_canonical_gsm(colnames(candidate$matrix), "Candidate columns")
    if (anyDuplicated(columns) || any(!columns %in% roster)) {
      stage1_stop_review(
        "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN",
        "A candidate contains duplicate, unmapped or foreign GSM columns."
      )
    }
    colnames(candidate$matrix) <- columns
    suppressWarnings(storage.mode(candidate$matrix) <- "numeric")
    if (any(!is.finite(candidate$matrix))) {
      stage1_stop_review(
        "SOURCE_CANDIDATE_INVALID", "A candidate contains non-finite expression values."
      )
    }
    candidates[[i]] <- candidate
  }

  complete <- which(vapply(candidates, function(candidate) {
    setequal(colnames(candidate$matrix), roster)
  }, logical(1)))
  if (length(complete) > 1L) {
    chosen_set <- candidates[complete]
    equivalent <- vapply(chosen_set[-1L], function(candidate) {
      stage1_scientific_matrix_equivalent(chosen_set[[1L]], candidate)
    }, logical(1))
    if (length(equivalent) && !all(equivalent)) {
      stage1_stop_review(
        "MULTIPLE_NONEQUIVALENT_COMPLETE_SOURCES",
        "Multiple scientifically non-equivalent complete sources are available."
      )
    }
  }

  check_overlap_conflicts <- function() {
    if (length(candidates) <= 1L) return(invisible(TRUE))
    for (i in seq_len(length(candidates) - 1L)) {
      for (j in seq.int(i + 1L, length(candidates))) {
        overlap <- intersect(colnames(candidates[[i]]$matrix),
                             colnames(candidates[[j]]$matrix))
        if (!length(overlap) ||
            !identical(sort(rownames(candidates[[i]]$matrix)),
                       sort(rownames(candidates[[j]]$matrix)))) next
        features <- sort(rownames(candidates[[i]]$matrix))
        left <- stage1_align_candidate_matrix(
          candidates[[i]], features, sort(overlap)
        )
        right <- stage1_align_candidate_matrix(
          candidates[[j]], features, sort(overlap)
        )
        if (!identical(unname(left), unname(right))) {
          stage1_stop_review(
            "OVERLAPPING_GSM_VALUE_CONFLICT",
            "Overlapping GSM values differ between candidate sources."
          )
        }
      }
    }
    invisible(TRUE)
  }

  if (length(complete)) {
    check_overlap_conflicts()
    chosen_set <- candidates[complete]
    keys <- vapply(chosen_set, stage1_candidate_key, character(1))
    chosen <- chosen_set[[order(keys)[[1L]]]]
    return(list(
      matrix = chosen$matrix[, roster, drop = FALSE],
      canonical_source = chosen,
      duplicate_source_ids = vapply(
        chosen_set, function(x) as.character(x$source_id), character(1)
      ),
      assembly = FALSE
    ))
  }

  candidate_count <- length(candidates)
  assemblies <- list()
  if (candidate_count <= 20L) {
    for (size in seq_len(candidate_count)) {
      combinations <- utils::combn(candidate_count, size, simplify = FALSE)
      for (indices in combinations) {
        subset <- candidates[indices]
        columns <- lapply(subset, function(x) colnames(x$matrix))
        combined <- unlist(columns, use.names = FALSE)
        if (anyDuplicated(combined) || !identical(sort(combined), roster)) next
        if (length(subset) > 1L && !all(vapply(subset[-1L], function(x) {
          stage1_candidate_compatible(subset[[1L]], x)
        }, logical(1)))) next
        key_order <- order(vapply(subset, stage1_candidate_key, character(1)))
        subset <- subset[key_order]
        feature_order <- rownames(subset[[1L]]$matrix)
        matrix <- do.call(cbind, lapply(subset, function(x) {
          stage1_align_candidate_matrix(x, feature_order, colnames(x$matrix))
        }))
        matrix <- matrix[, roster, drop = FALSE]
        assemblies[[length(assemblies) + 1L]] <- list(
          indices = indices, sources = subset, matrix = matrix
        )
      }
    }
  }
  if (!length(assemblies)) {
    check_overlap_conflicts()
    all_columns <- unlist(lapply(candidates, function(x) colnames(x$matrix)),
                          use.names = FALSE)
    if (setequal(unique(all_columns), roster)) {
      scales <- unique(vapply(candidates, function(x) {
        paste(x$scale_id, x$transform_state, sep = "/")
      }, character(1)))
      if (length(scales) > 1L) {
        stage1_stop_review(
          "INCOMPATIBLE_SCALE", "Candidate shards have incompatible scales or transforms."
        )
      }
      stage1_stop_review(
        "INCOMPATIBLE_FEATURE_REFERENCE",
        "Candidate shards have incompatible feature, reference or processing semantics."
      )
    }
    stage1_stop_review(
      "GSE_UNIT_UNION_INCOMPLETE", "Validated candidates do not cover the unit roster."
    )
  }
  signatures <- vapply(assemblies, function(x) {
    paste(c(dim(x$matrix), as.character(x$matrix)), collapse = "\034")
  }, character(1))
  if (length(unique(signatures)) > 1L) {
    stage1_stop_review(
      "MULTIPLE_NONEQUIVALENT_ASSEMBLIES",
      "Multiple scientifically non-equivalent complementary assemblies exist."
    )
  }
  check_overlap_conflicts()
  keys <- vapply(assemblies, function(x) {
    paste(vapply(x$sources, stage1_candidate_key, character(1)), collapse = "\035")
  }, character(1))
  chosen <- assemblies[[order(keys)[[1L]]]]
  list(
    matrix = chosen$matrix,
    canonical_source = chosen$sources[[1L]],
    duplicate_source_ids = vapply(
      chosen$sources, function(x) as.character(x$source_id), character(1)
    ),
    assembly = TRUE, constituent_sources = chosen$sources
  )
}

stage1_preserve_source_file <- function(path, destination_dir, url,
                                        archive_member_path = NA_character_,
                                        parent_archive_sha256 = NA_character_) {
  if (!file.exists(path) || dir.exists(path)) {
    stop("Source preservation requires an existing regular file.")
  }
  dir.create(destination_dir, recursive = TRUE, showWarnings = FALSE)
  destination <- file.path(destination_dir, basename(path))
  if (file.exists(destination)) {
    stop("Source preservation refuses to overwrite an existing file.")
  }
  if (!isTRUE(file.copy(path, destination, overwrite = FALSE, copy.mode = TRUE))) {
    stop("Source preservation copy failed.")
  }
  source_sha <- sha256_file_machine(path)
  if (!identical(sha256_file_machine(destination), source_sha)) {
    stop("Source preservation checksum mismatch.")
  }
  list(
    original_filename = basename(path), source_url = as.character(url),
    downloaded_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    byte_size = unname(file.info(path)$size), sha256 = source_sha,
    archive_member_path = archive_member_path,
    parent_archive_sha256 = parent_archive_sha256,
    preserved_path = destination
  )
}

stage1_scale_record <- function(source_wording, transform_state = "none") {
  wording <- trimws(as.character(source_wording))
  normalized <- tolower(wording)
  labels <- c(
    "raw counts" = "Raw counts", "estimated counts" = "Estimated counts",
    "tpm" = "TPM", "fpkm" = "FPKM", "rpkm" = "RPKM", "cpm" = "CPM",
    "vst" = "VST", "rlog" = "rlog",
    "processed signal/intensity" = "Processed signal/intensity"
  )
  keys <- names(labels)
  matched <- keys[vapply(keys, function(key) {
    grepl(key, normalized, fixed = TRUE)
  }, logical(1))]
  if (!length(matched)) {
    stage1_stop_review("SCALE_UNRESOLVED", "Expression scale cannot be determined safely.")
  }
  key <- matched[[1L]]
  list(
    scale_id = gsub("[^a-z0-9]+", "_", key),
    scale_label = unname(labels[[key]]),
    source_declared_wording = wording,
    transform_state = as.character(transform_state)
  )
}

stage1_ncbi_source_identity <- function() {
  list(source_id = STAGE1_NCBI_SOURCE_ID,
       source_display_name = STAGE1_NCBI_SOURCE_NAME)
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

stage1_terminal_mapping <- function(gate) {
  gate <- as.character(gate)
  if (gate %in% c(
    "checksum", "decompression", "serialization", "download", "dependency",
    "filesystem", "permission", "internal_invariant"
  )) return(list(terminal_status = "FAILED", exit_code = 1L))
  if (identical(gate, "cli_misuse")) {
    return(list(terminal_status = "CLI misuse", exit_code = 2L))
  }
  if (gate %in% c(
    "assay", "scope", "source", "scale", "identity", "membership",
    "completeness", "scientific_ambiguity"
  )) return(list(terminal_status = "STOPPED_FOR_REVIEW", exit_code = 3L))
  if (identical(gate, "complete")) {
    return(list(terminal_status = "SUCCESS", exit_code = 0L))
  }
  stop("Unknown Stage 1 terminal gate.")
}

stage1_gse_terminal_status <- function(authoritative_in_scope, units,
                                       spatial_only = FALSE) {
  if (!length(authoritative_in_scope)) {
    return(list(
      terminal_status = "STOPPED_FOR_REVIEW", exit_code = 3L,
      reason_codes = "NO_IN_SCOPE_EXPRESSION_GSM",
      evidence_state = if (isTRUE(spatial_only)) "OUT_OF_SCOPE" else "OUT_OF_SCOPE",
      delivery_states = rep("RETAINED_NONFINAL", length(units))
    ))
  }
  complete <- length(units) > 0L && all(vapply(units, function(unit) {
    identical(unit$unit_completeness, "COMPLETE")
  }, logical(1)))
  partition_valid <- tryCatch({
    stage1_validate_partition(
      authoritative_in_scope, lapply(units, `[[`, "gsm_roster")
    )
    TRUE
  }, error = function(e) FALSE)
  success <- complete && partition_valid
  list(
    terminal_status = if (success) "SUCCESS" else "STOPPED_FOR_REVIEW",
    exit_code = if (success) 0L else 3L,
    reason_codes = if (success) character() else "GSE_INCOMPLETE",
    evidence_state = NA_character_,
    delivery_states = rep(
      if (success) "FINAL" else "RETAINED_NONFINAL", length(units)
    )
  )
}

stage1_json_escape <- function(value) {
  value <- enc2utf8(as.character(value))
  value <- gsub("\\\\", "\\\\\\\\", value, fixed = TRUE)
  value <- gsub('"', '\\\\"', value, fixed = TRUE)
  value <- gsub("\b", "\\\\b", value, fixed = TRUE)
  value <- gsub("\f", "\\\\f", value, fixed = TRUE)
  value <- gsub("\n", "\\\\n", value, fixed = TRUE)
  value <- gsub("\r", "\\\\r", value, fixed = TRUE)
  gsub("\t", "\\\\t", value, fixed = TRUE)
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

stage1_controlled_scale <- function(legacy_scale, source_wording = legacy_scale) {
  legacy_scale <- tolower(trimws(as.character(legacy_scale)))
  mapping <- list(
    rnaseq_raw_counts = c("raw_counts", "Raw counts", "none"),
    rnaseq_estimated_counts = c("estimated_counts", "Estimated counts", "none"),
    rnaseq_tpm = c("tpm", "TPM", "none"),
    rnaseq_fpkm_rpkm = c("fpkm_or_rpkm", "FPKM/RPKM", "none"),
    rnaseq_cpm = c("cpm", "CPM", "none"),
    rnaseq_vst = c("vst", "VST", "variance_stabilizing_transform"),
    rnaseq_rlog = c("rlog", "rlog", "regularized_log"),
    microarray_processed_log_like = c(
      "processed_signal_intensity", "Processed signal/intensity", "log_transformed"
    ),
    microarray_processed_linear_intensity = c(
      "processed_signal_intensity", "Processed signal/intensity", "none"
    ),
    processed_log_like = c("processed_expression", "Processed expression", "log_transformed")
  )
  selected <- mapping[[legacy_scale]]
  if (is.null(selected)) {
    stage1_stop_review(
      "SCALE_UNRESOLVED", "Expression scale lacks a controlled Stage 1 label: ",
      legacy_scale, "."
    )
  }
  list(
    scale_id = selected[[1L]], scale_label = selected[[2L]],
    source_declared_wording = as.character(source_wording),
    transform_state = selected[[3L]]
  )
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

stage1_publish_single_unit_contract <- function(
    project_root, gse_id, run_id, script_sha256, authoritative_roster,
    in_scope_roster, excluded_manifest, sample_mapping, platform_accession,
    organism, taxid, assay_class, processing_semantics, route_id, source_id,
    source_display_name, selected_source_paths, scale, feature_identity_type,
    reference_identity, annotation_level, role_paths,
    reference_snapshot_identity = NA_character_) {
  authoritative_roster <- sort(unique(stage1_canonical_gsm(
    authoritative_roster, "Authoritative roster"
  )))
  in_scope_roster <- sort(unique(stage1_canonical_gsm(
    in_scope_roster, "In-scope roster"
  )))
  if (!all(in_scope_roster %in% authoritative_roster)) {
    stop("In-scope roster is not a subset of the authoritative roster.")
  }
  identity <- stage1_unit_identity(gse_id, in_scope_roster)
  stage1_validate_partition(in_scope_roster, list(identity$gsm_roster))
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
  unit_dir <- file.path(project_root, "units", identity$unit_id)
  dir.create(unit_dir, recursive = TRUE, showWarnings = FALSE)
  if (!dir.exists(unit_dir)) stop("Could not create expression-unit directory.")

  role_destinations <- c(
    feature_level_matrix = "feature_level_matrix.tsv",
    sample_metadata = "sample_metadata.tsv",
    sample_identity_map = "sample_identity_map.tsv",
    feature_annotation = "feature_annotation.tsv",
    provenance = "provenance.tsv",
    gene_level_matrix = "gene_level_matrix.tsv"
  )
  copied_roles <- lapply(names(role_destinations), function(role) {
    source <- role_paths[[role]] %||% NA_character_
    stage1_copy_role(source, file.path(unit_dir, role_destinations[[role]]))
  })
  names(copied_roles) <- names(role_destinations)
  required_roles <- c(
    "feature_level_matrix", "sample_metadata", "sample_identity_map",
    "feature_annotation", "provenance"
  )
  if (anyNA(unlist(copied_roles[required_roles], use.names = FALSE))) {
    stop("A required expression-unit artifact role was not materialized.")
  }
  selected_sources <- source_inventory[
    source_inventory$scientific_state == "SELECTED_CONSTITUENT", , drop = FALSE
  ]
  source_references <- selected_sources[, c(
    "original_filename", "relative_path", "byte_size", "sha256"
  ), drop = FALSE]
  stage1_write_tsv(source_references, file.path(unit_dir, "source_file_references.tsv"))

  unit_manifest <- list(
    schema_id = STAGE1_SCHEMA_ID, unit_id = identity$unit_id,
    unit_digest_sha256 = identity$unit_digest_sha256, unit_ordinal = 1L,
    gse_id = gse_id, organism = organism, taxid = as.integer(taxid),
    assay_class = assay_class, platform_accession = platform_accession,
    processing_semantics = processing_semantics,
    experiment_membership_authority = "complete_validated_single_unit_roster",
    gsm_roster = identity$gsm_roster, gsm_count = length(identity$gsm_roster),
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
    artifacts = lapply(copied_roles[!is.na(unlist(copied_roles))], basename),
    provenance = list(
      original_headers_preserved = TRUE, original_feature_order_preserved = TRUE,
      canonical_sample_headers = TRUE, source_digest_sha256 = source_instance$source_digest_sha256
    )
  )
  stage1_write_json(unit_manifest, file.path(unit_dir, "unit_manifest.json"))

  canonical_mapping <- data.frame(
    original_header = as.character(sample_mapping$expression_column),
    gsm = toupper(as.character(sample_mapping$geo_accession)),
    stringsAsFactors = FALSE
  )
  identity_method <- if ("match_method" %in% colnames(sample_mapping)) {
    ifelse(
      sample_mapping$match_method ==
        "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION",
      "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION",
      ifelse(
        grepl("GSM[0-9]+", toupper(canonical_mapping$original_header)),
        "direct_gsm_token", "global_strict_metadata_bijection"
      )
    )
  } else {
    ifelse(
      grepl("GSM[0-9]+", toupper(canonical_mapping$original_header)),
      "direct_gsm_token", "global_strict_metadata_bijection"
    )
  }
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
  stage1_write_tsv(manifest, file.path(project_root, "gsm_manifest.tsv"))
  stage1_write_tsv(source_inventory, file.path(project_root, "source_manifest.tsv"))

  terminal <- list(terminal_status = "SUCCESS", exit_code = 0L, reason_codes = list())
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
    source_inventory = "source_manifest.tsv",
    provenance = list(gsm_manifest = "gsm_manifest.tsv", unit_manifest = file.path(
      "units", identity$unit_id, "unit_manifest.json"
    )),
    reference_snapshot_identity = reference_snapshot_identity,
    run_identity = run_id,
    software_tree_identity = list(
      script_sha256 = script_sha256,
      git_tree = SOFTWARE_TREE_IDENTITY
    )
  )
  stage1_write_json(gse_manifest, file.path(project_root, "gse_manifest.json"))
  stage1_write_json(c(
    list(gse_id = gse_id, schema_id = STAGE1_SCHEMA_ID), terminal,
    list(completed_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))
  ), file.path(project_root, "run_status.json"))
  invisible(list(unit_id = identity$unit_id, unit_manifest = unit_manifest))
}

stage1_publish_multi_unit_contract <- function(
    project_root, gse_id, run_id, script_sha256, authoritative_roster,
    in_scope_roster, excluded_manifest, units, sample_mapping,
    organism, taxid, assay_class, route_id, source_id, source_display_name,
    selected_source_paths, scale, feature_identity_type, reference_identity,
    annotation_level, reference_snapshot_identity = NA_character_) {
  authoritative_roster <- sort(unique(stage1_canonical_gsm(
    authoritative_roster, "Authoritative roster"
  )))
  in_scope_roster <- sort(unique(stage1_canonical_gsm(
    in_scope_roster, "In-scope roster"
  )))
  if (!is.list(units) || length(units) < 2L) {
    stop("Multi-unit publisher requires at least two units.")
  }
  stage1_validate_partition(in_scope_roster, lapply(units, `[[`, "gsm_roster"))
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
  for (i in seq_along(units)) {
    unit <- units[[i]]
    identity <- stage1_unit_identity(gse_id, unit$gsm_roster)
    all_unit_ids[[i]] <- identity$unit_id
    if (!identical(identity$unit_id, unit$unit_id)) {
      stop("Expression-unit identity changed between partition and serialization.")
    }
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
    unit_route_id <- unit$route_id %||% route_id
    unit_source_id <- unit$source_id %||% source_id
    unit_source_display_name <-
      unit$source_display_name %||% source_display_name
    unit_scale <- unit$scale %||% scale
    unit_feature_identity_type <-
      unit$feature_identity_type %||% feature_identity_type
    unit_reference_identity <-
      unit$reference_identity %||% reference_identity
    unit_annotation_level <- unit$annotation_level %||% annotation_level
    unit_dir <- file.path(project_root, "units", identity$unit_id)
    dir.create(unit_dir, recursive = TRUE, showWarnings = FALSE)
    role_destinations <- c(
      feature_level_matrix = "feature_level_matrix.tsv",
      sample_metadata = "sample_metadata.tsv",
      sample_identity_map = "sample_identity_map.tsv",
      feature_annotation = "feature_annotation.tsv",
      provenance = "provenance.tsv",
      gene_level_matrix = "gene_level_matrix.tsv"
    )
    copied_roles <- lapply(names(role_destinations), function(role) {
      stage1_copy_role(
        unit$role_paths[[role]] %||% NA_character_,
        file.path(unit_dir, role_destinations[[role]])
      )
    })
    names(copied_roles) <- names(role_destinations)
    required_roles <- c(
      "feature_level_matrix", "sample_metadata", "sample_identity_map",
      "feature_annotation", "provenance"
    )
    if (anyNA(unlist(copied_roles[required_roles], use.names = FALSE))) {
      stop("A required multi-unit artifact role was not materialized.")
    }
    source_references <- selected_sources[, c(
      "original_filename", "relative_path", "byte_size", "sha256"
    ), drop = FALSE]
    stage1_write_tsv(
      source_references, file.path(unit_dir, "source_file_references.tsv")
    )
    unit_manifest <- list(
      schema_id = STAGE1_SCHEMA_ID, unit_id = identity$unit_id,
      unit_digest_sha256 = identity$unit_digest_sha256,
      unit_ordinal = as.integer(i), gse_id = gse_id,
      organism = organism, taxid = as.integer(taxid), assay_class = assay_class,
      platform_accession = unit$platform_accession,
      processing_semantics = unit$processing_semantics,
      experiment_membership_authority = unit$experiment_membership_authority,
      gsm_roster = identity$gsm_roster, gsm_count = length(identity$gsm_roster),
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
      artifacts = lapply(copied_roles[!is.na(unlist(copied_roles))], basename),
      provenance = list(
        original_source_file_preserved = TRUE,
        original_source_column_order_preserved = TRUE,
        derived_columns_are_canonical_gsm = TRUE,
        source_digest_sha256 = source_instance$source_digest_sha256,
        identity_projection = unit$identity_projection_provenance %||% list()
      )
    )
    stage1_write_json(unit_manifest, file.path(unit_dir, "unit_manifest.json"))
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
  direct <- grepl("GSM[0-9]+", toupper(original_headers))
  mapping_identity_methods <- if ("match_method" %in% colnames(sample_mapping)) {
    ifelse(
      sample_mapping$match_method ==
        "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION",
      "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION",
      ifelse(direct, "direct_gsm_token", "global_strict_metadata_bijection")
    )
  } else {
    ifelse(direct, "direct_gsm_token", "global_strict_metadata_bijection")
  }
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
      direct[mapping_rows], NA_character_, as.character(sample_mapping$match_field[mapping_rows])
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
  stage1_write_tsv(gsm_manifest, file.path(project_root, "gsm_manifest.tsv"))
  stage1_write_tsv(source_inventory, file.path(project_root, "source_manifest.tsv"))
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
    terminal_status = "SUCCESS", exit_code = 0L, reason_codes = list(),
    source_inventory = "source_manifest.tsv",
    provenance = list(gsm_manifest = "gsm_manifest.tsv", units_directory = "units"),
    reference_snapshot_identity = reference_snapshot_identity,
    run_identity = run_id,
    software_tree_identity = list(
      script_sha256 = script_sha256,
      git_tree = SOFTWARE_TREE_IDENTITY
    )
  )
  stage1_write_json(gse_manifest, file.path(project_root, "gse_manifest.json"))
  stage1_write_json(list(
    gse_id = gse_id, schema_id = STAGE1_SCHEMA_ID,
    terminal_status = "SUCCESS", exit_code = 0L, reason_codes = list(),
    completed_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  ), file.path(project_root, "run_status.json"))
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
  ), file.path(project_root, "run_status.json"))
  stage1_write_json(list(
    gse_id = gse_id, schema_id = STAGE1_SCHEMA_ID,
    authoritative_roster = list(), in_scope_roster = list(), excluded_roster = list(),
    expression_units = retained_units, gse_completeness = list(
      state = "INCOMPLETE", delivery_states = as.list(delivery_states)
    ), terminal_status = terminal_status, exit_code = as.integer(exit_code),
    reason_codes = as.list(reason_codes), source_inventory = "source_manifest.tsv",
    provenance = list(), reference_snapshot_identity = NA_character_,
    run_identity = run_id,
    software_tree_identity = list(
      script_sha256 = script_sha256, git_tree = SOFTWARE_TREE_IDENTITY
    )
  ), file.path(project_root, "gse_manifest.json"))
  source_inventory <- stage1_source_inventory(file.path(project_root, "00_source"))
  stage1_write_tsv(source_inventory, file.path(project_root, "source_manifest.tsv"))
  if (!file.exists(file.path(project_root, "gsm_manifest.tsv"))) {
    stage1_write_tsv(data.frame(
      gse_id = character(), gsm = character(), scope_state = character(),
      scope_reason = character(), unit_id = character(), platform_accession = character(),
      assay_class = character(), identity_method = character(), identity_field = character(),
      original_header = character(), route_id = character(), source_id = character(),
      delivery_state = character(), stringsAsFactors = FALSE
    ), file.path(project_root, "gsm_manifest.tsv"))
  }
  invisible(project_root)
}

capture_current_runtime <- function(project_root) {
  project_root <- normalizePath(project_root, winslash = "/", mustWork = TRUE)
  script_dir <- file.path(project_root, "04_scripts")
  dir.create(script_dir, recursive = TRUE, showWarnings = FALSE)
  for (relative_path in SOFTWARE_TREE_MANIFEST$relative_posix_path) {
    source_path <- file.path(SOFTWARE_RUNTIME_ROOT, relative_path)
    destination <- file.path(script_dir, relative_path)
    dir.create(dirname(destination), recursive = TRUE, showWarnings = FALSE)
    if (!isTRUE(file.copy(source_path, destination, overwrite = TRUE))) {
      stop("Could not retain runtime artifact: ", relative_path)
    }
  }
  manifest_destination <- file.path(
    script_dir, SOFTWARE_TREE_MANIFEST_FILENAME
  )
  if (!isTRUE(file.copy(
    SOFTWARE_RUNTIME$manifest_path, manifest_destination, overwrite = TRUE
  ))) {
    stop("Could not retain the software-tree manifest.")
  }
  verify_software_tree(script_dir, SOFTWARE_TREE_MANIFEST)
  retained_identity <- paste0(
    SOFTWARE_TREE_IDENTITY_PREFIX,
    software_sha256_file(manifest_destination)
  )
  if (!identical(retained_identity, SOFTWARE_TREE_IDENTITY)) {
    stop("Captured runtime software-tree identity changed.")
  }
  list(
    filename = CURRENT_SCRIPT_FILENAME,
    sha256 = software_sha256_file(file.path(
      script_dir, CURRENT_SCRIPT_FILENAME
    )),
    relative_path = file.path("04_scripts", CURRENT_SCRIPT_FILENAME),
    software_tree_identity = retained_identity,
    software_tree_manifest_relative_path = file.path(
      "04_scripts", SOFTWARE_TREE_MANIFEST_FILENAME
    ),
    runtime_artifacts = file.path(
      "04_scripts", SOFTWARE_TREE_MANIFEST$relative_posix_path
    )
  )
}

capture_current_script <- function(project_root) {
  capture_current_runtime(project_root)
}

is_relative_posix_path <- function(path) {
  path <- as.character(path)
  length(path) == 1L && !is.na(path) && nzchar(path) &&
    !grepl("\\\\", path) &&
    !grepl("^/", path) &&
    !grepl("^[A-Za-z]:", path) &&
    !grepl("^[A-Za-z][A-Za-z0-9+.-]*://", path) &&
    !grepl("(^|/)\\.\\.?(/|$)", path)
}

machine_values_are_safe <- function(x) {
  values <- unlist(x, use.names = FALSE)
  values <- values[!is.na(values)]
  if (!length(values)) return(TRUE)
  absolute_pattern <-
    "(^|[[:space:]\"'=:(])(/[A-Za-z0-9_.-]|[A-Za-z]:[/\\\\])"
  credential_pattern <- paste0(
    "(token|password|passwd|secret|credential|api[_-]?key)",
    "[[:space:]]*[:=]"
  )
  !any(grepl(absolute_pattern, values, perl = TRUE)) &&
    !any(grepl(credential_pattern, values, ignore.case = TRUE, perl = TRUE))
}

derive_overall_qc_status <- function(run_status, qc_status) {
  run_status <- machine_scalar(run_status, "run status")
  qc_status <- as.character(qc_status)
  if (identical(run_status, "FAILED") || any(qc_status == "FAIL")) {
    return("FAIL")
  }
  if (any(qc_status == "REVIEW_REQUIRED")) return("REVIEW_REQUIRED")
  if (any(qc_status == "PASS_WITH_NOTE")) return("PASS_WITH_NOTE")
  applicable <- qc_status[!qc_status %in% c(
    "NOT_APPLICABLE", "NOT_EVALUATED"
  )]
  if (length(applicable) && all(applicable == "PASS") &&
      !any(qc_status == "NOT_EVALUATED")) {
    return("PASS")
  }
  "NOT_COMPLETED"
}

build_qc_summary <- function(status, observed_value, action_required_code,
                             evidence_path, note) {
  inputs <- list(
    status = status, observed_value = observed_value,
    action_required_code = action_required_code,
    evidence_path = evidence_path, note = note
  )
  if (any(vapply(inputs, length, integer(1)) != length(CORE_QC_CHECKS))) {
    stop("QC summary inputs must cover every core check exactly once.")
  }
  qc <- data.frame(
    record_type = rep("qc_summary", length(CORE_QC_CHECKS)),
    schema_version = rep(MACHINE_RECORD_SCHEMA_VERSION,
                         length(CORE_QC_CHECKS)),
    check_id = CORE_QC_CHECKS,
    category = CORE_QC_CATEGORIES,
    status = as.character(status),
    observed_value = as.character(observed_value),
    action_required_code = as.character(action_required_code),
    evidence_path = as.character(evidence_path),
    note = as.character(note),
    stringsAsFactors = FALSE
  )
  qc[is.na(qc)] <- NA_character_
  qc
}

new_scientific_review_condition <- function(...) {
  structure(
    list(message = paste0(..., collapse = ""), call = NULL),
    class = c("sop_geo_scientific_review_stop", "error", "condition")
  )
}

pipeline_failure_classification <- function() {
  list(
    run_status = "FAILED", failure_stage = "PIPELINE_EXECUTION",
    failure_reason_code = "PIPELINE_ERROR",
    action_required_code = "CONTACT_MAINTAINER",
    note = paste0(
      "The run failed during pipeline execution. Review the run log and ",
      "contact the SOP maintainer."
    )
  )
}

classify_failure_record <- function(reason, requested_status = NULL,
                                    error = NULL) {
  reason <- machine_scalar(reason, "failure reason")
  requested_status <- if (is.null(requested_status)) {
    NA_character_
  } else {
    machine_scalar(requested_status, "requested failure status")
  }
  dependency_condition <- !is.null(error) &&
    is_dependency_failure_condition(error)
  review <- !dependency_condition && (
    inherits(error, "sop_geo_scientific_review_stop") ||
      identical(requested_status, "STOPPED_FOR_REVIEW")
  )
  external_condition <- !is.null(error) && inherits(
    error,
    c(
      "sop_geo_external_access_failure", "sop_geo_resource_absent",
      "httr2_failure", "curl_error"
    )
  )
  external <- !dependency_condition && (external_condition || grepl(
    paste(
      c(
        "could not resolve host", "timed? out", "connection",
        "cannot open.*url", "failed to download", "external access",
        "http[^[:alnum:]]*[45][0-9][0-9]", "network"
      ),
      collapse = "|"
    ),
    reason, ignore.case = TRUE
  ))
  environment <- dependency_condition || grepl(
    paste(
      c(
        "package.*unavailable", "package.*install", "namespace",
        "dependency", "library.*not found", "api.*unavailable"
      ),
      collapse = "|"
    ),
    reason, ignore.case = TRUE
  )
  output_validation <- grepl(
    paste(
      c(
        "canonical .*invalid", "required canonical", "artifact .*validation",
        "required output", "readme .*does not match",
        "serialization is not deterministic"
      ),
      collapse = "|"
    ),
    reason, ignore.case = TRUE
  )
  if (review) {
    return(list(
      run_status = "STOPPED_FOR_REVIEW",
      failure_stage = "SCIENTIFIC_REVIEW",
      failure_reason_code = "SCIENTIFIC_REVIEW_REQUIRED",
      action_required_code = "MANUAL_SCIENTIFIC_REVIEW",
      note = paste0(
        "The run stopped at an existing scientific-review boundary. ",
        "Review the detailed reports and run log."
      )
    ))
  }
  if (external) {
    return(list(
      run_status = "FAILED", failure_stage = "EXTERNAL_ACCESS",
      failure_reason_code = "EXTERNAL_ACCESS_FAILURE",
      action_required_code = "RERUN_AFTER_EXTERNAL_ACCESS_RECOVERY",
      note = paste0(
        "The run failed because required external access was unavailable. ",
        "Review the run log and rerun after access recovers."
      )
    ))
  }
  if (environment) {
    return(list(
      run_status = "FAILED", failure_stage = "ENVIRONMENT_SETUP",
      failure_reason_code = "ENVIRONMENT_FAILURE",
      action_required_code = "RERUN_AFTER_ENVIRONMENT_FIX",
      note = paste0(
        "The run failed during environment setup. Review package and session ",
        "records, correct the environment and rerun."
      )
    ))
  }
  if (output_validation) {
    return(list(
      run_status = "FAILED", failure_stage = "OUTPUT_VALIDATION",
      failure_reason_code = "REQUIRED_OUTPUT_VALIDATION_FAILED",
      action_required_code = "CONTACT_MAINTAINER",
      note = paste0(
        "The run failed final required-output validation. Review the retained ",
        "records and contact the SOP maintainer."
      )
    ))
  }
  pipeline_failure_classification()
}

classify_failure_record_safely <- function(
    reason, requested_status = NULL, error = NULL,
    classifier_fn = classify_failure_record) {
  if (!is.function(classifier_fn)) {
    classifier_error <- simpleError("Failure classifier is not callable.")
    return(list(
      classification = pipeline_failure_classification(),
      original_error = error, classifier_error = classifier_error
    ))
  }
  result <- tryCatch(
    classifier_fn(
      reason, requested_status = requested_status, error = error
    ),
    error = identity
  )
  if (inherits(result, "condition")) {
    return(list(
      classification = pipeline_failure_classification(),
      original_error = error, classifier_error = result
    ))
  }
  list(
    classification = result,
    original_error = error, classifier_error = NULL
  )
}

build_failure_qc_summary <- function(classification, failed_record_path) {
  if (!is.list(classification) ||
      !all(c(
        "run_status", "action_required_code", "note"
      ) %in% names(classification))) {
    stop("Failure QC requires a complete failure classification.")
  }
  first_status <- if (
    identical(classification$run_status, "STOPPED_FOR_REVIEW")
  ) {
    "REVIEW_REQUIRED"
  } else {
    "FAIL"
  }
  build_qc_summary(
    status = c(first_status, rep("NOT_EVALUATED", 7L)),
    observed_value = c(classification$run_status, rep(NA_character_, 7L)),
    action_required_code = c(
      classification$action_required_code, rep("NONE", 7L)
    ),
    evidence_path = c(failed_record_path, rep(NA_character_, 7L)),
    note = c(
      classification$note,
      rep("The run stopped before this check was completed.", 7L)
    )
  )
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
    file.path("07_reports", paste0(accession, "_data_type_report.tsv")),
    file.path("07_reports", paste0(accession, "_source_decision.tsv")),
    file.path("07_reports", paste0(accession, "_data_type_report.tsv")),
    file.path(
      "07_reports", paste0(accession, "_sample_bijection_report.tsv")
    ),
    file.path(
      "02_annotation", paste0(accession, "_feature_annotation.tsv")
    ),
    if (identical(gene_level_status, "GENERATED")) {
      file.path(
        "03_expression", paste0(accession, "_expression_gene_level.tsv")
      )
    } else {
      file.path(
        "02_annotation", paste0(accession, "_feature_annotation.tsv")
      )
    },
    file.path(
      "09_manifest", paste0(accession, "_artifact_inventory.tsv")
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
    if (!length(roster) || anyNA(roster) || anyDuplicated(roster) ||
        any(!grepl("^GSM[0-9]+$", roster))) {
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
    annotation_reference_resolution_method = NULL) {
  accession <- toupper(machine_scalar(accession, "accession"))
  environment_root <- Sys.getenv(
    "SOP_GEO_ANNOTATION_REFERENCE_ROOT", unset = ""
  )
  resolution_method <- annotation_reference_resolution_method
  if (is.null(resolution_method)) {
    resolution_method <- if (nzchar(environment_root)) {
      "environment_reference_root"
    } else {
      "default_project_reference_root"
    }
  }
  values <- c(
    accession,
    "per_unit:PR-01_microarray_series_matrix|PR-02_ncbi_geo_uniform_counts|PR-03_validated_author_source",
    "TRUE",
    "TRUE",
    "fixed_snapshot_only",
    ANNOTATION_REFERENCE_ID,
    ANNOTATION_REFERENCE_RELEASE,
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
    as.character(KEEP_SOURCE_FILES),
    as.character(REPLACE_EXISTING_PROJECT),
    as.character(PRESERVE_FAILED_RUNS),
    if (isTRUE(UPDATE_PIPELINE_PACKAGES)) "update_enabled" else "no_update"
  )
  value_type <- c(
    "character", "character", "boolean", "boolean", "character",
    "character", "integer", "character", "character", "character",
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
    "Pinned Ensembl release.",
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

build_run_manifest_record <- function(
    accession, run_id, run_status, overall_qc_status, action_required_code,
    pipeline_name, pipeline_version, script_filename, script_sha256,
    run_started_at, run_completed_at, technology = NA_character_,
    expression_scale = NA_character_, selected_source_type = NA_character_,
    selected_source_name = NA_character_, sample_count = NA_integer_,
    sample_mapping_status = "NOT_EVALUATED",
    feature_row_count = NA_integer_, gene_row_count = NA_integer_,
    annotation_reference_status = "NOT_EVALUATED",
    annotation_reference_id = NA_character_,
    annotation_reference_release = NA_character_,
    gene_level_status = "NOT_EVALUATED", failure_stage = NA_character_,
    failure_reason_code = NA_character_, readme_path = "README.md",
    qc_summary_path, configuration_snapshot_path, artifact_inventory_path,
    run_log_path = NA_character_) {
  count_value <- function(value, field) {
    if (length(value) != 1L || is.na(value)) return(NA_character_)
    value <- suppressWarnings(as.integer(value))
    if (is.na(value) || value < 0L) {
      stop("Machine record requires a non-negative ", field, " count.")
    }
    as.character(value)
  }
  values <- list(
    record_type = "run_manifest",
    schema_version = MACHINE_RECORD_SCHEMA_VERSION,
    accession = toupper(machine_scalar(accession, "accession")),
    run_id = machine_scalar(run_id, "run ID"),
    run_status = machine_scalar(run_status, "run status"),
    overall_qc_status = machine_scalar(overall_qc_status, "overall QC status"),
    action_required_code =
      machine_scalar(action_required_code, "action-required code"),
    pipeline_name = machine_scalar(pipeline_name, "pipeline name"),
    pipeline_version = machine_scalar(pipeline_version, "pipeline version"),
    script_filename = basename(machine_scalar(
      script_filename, "script filename"
    )),
    script_sha256 = machine_scalar(script_sha256, "script SHA-256"),
    run_started_at = if (inherits(run_started_at, "POSIXt")) {
      format_machine_timestamp(run_started_at)
    } else {
      machine_scalar(run_started_at, "run start timestamp")
    },
    run_completed_at = if (inherits(run_completed_at, "POSIXt")) {
      format_machine_timestamp(run_completed_at)
    } else {
      machine_scalar(run_completed_at, "run completion timestamp")
    },
    technology = machine_optional_scalar(technology, "technology"),
    expression_scale =
      machine_optional_scalar(expression_scale, "expression scale"),
    selected_source_type =
      machine_optional_scalar(selected_source_type, "selected source type"),
    selected_source_name = machine_optional_scalar(
      if (is.na(selected_source_name)) NA_character_ else
        basename(gsub("\\\\", "/", selected_source_name)),
      "selected source name"
    ),
    sample_count = count_value(sample_count, "sample"),
    sample_mapping_status =
      machine_scalar(sample_mapping_status, "sample mapping status"),
    feature_row_count = count_value(feature_row_count, "feature-row"),
    gene_row_count = count_value(gene_row_count, "gene-row"),
    annotation_reference_status = machine_optional_scalar(
      annotation_reference_status, "annotation reference status"
    ),
    annotation_reference_id = machine_optional_scalar(
      annotation_reference_id, "annotation reference ID"
    ),
    annotation_reference_release = machine_optional_scalar(
      annotation_reference_release, "annotation reference release"
    ),
    gene_level_status =
      machine_optional_scalar(gene_level_status, "gene-level status"),
    failure_stage = machine_optional_scalar(failure_stage, "failure stage"),
    failure_reason_code =
      machine_optional_scalar(failure_reason_code, "failure reason code"),
    readme_path = machine_scalar(readme_path, "README path"),
    qc_summary_path = machine_scalar(qc_summary_path, "QC-summary path"),
    configuration_snapshot_path = machine_scalar(
      configuration_snapshot_path, "configuration-snapshot path"
    ),
    artifact_inventory_path = machine_scalar(
      artifact_inventory_path, "artifact-inventory path"
    ),
    run_log_path = machine_optional_scalar(run_log_path, "run-log path")
  )
  record <- as.data.frame(values, stringsAsFactors = FALSE)
  record <- record[, RUN_MANIFEST_COLUMNS, drop = FALSE]
  record
}

artifact_role_for_path <- function(relative_path) {
  if (startsWith(relative_path, "00_source/") ||
      startsWith(relative_path, "04_scripts/")) {
    return("input")
  }
  if (startsWith(relative_path, "01_metadata/")) return("metadata")
  if (startsWith(relative_path, "02_annotation/")) return("annotation")
  if (startsWith(relative_path, "03_expression/")) return("expression")
  if (startsWith(relative_path, "08_logs/")) return("log")
  if (startsWith(relative_path, "09_manifest/")) {
    if (grepl(
      "(package_versions|sessionInfo|GEOquery_API_capabilities)",
      basename(relative_path)
    )) {
      return("environment")
    }
    return("manifest")
  }
  "report"
}

artifact_data_level_for_path <- function(relative_path) {
  name <- basename(relative_path)
  if (grepl("_expression_as_downloaded\\.tsv$", name)) return("feature")
  if (grepl("_expression_gene_level\\.tsv$", name)) return("gene")
  if (grepl("_expression_log2_for_visualization\\.tsv$", name)) {
    return("NA")
  }
  if (grepl("_sample_(metadata|mapping)\\.tsv$", name)) return("sample")
  if (grepl("_feature_", name)) return("feature")
  if (grepl("_gene_", name)) return("gene")
  if (startsWith(relative_path, "02_annotation/")) return("annotation")
  if (startsWith(relative_path, "07_reports/")) return("report")
  if (startsWith(relative_path, "08_logs/")) return("log")
  if (startsWith(relative_path, "09_manifest/")) {
    if (identical(artifact_role_for_path(relative_path), "environment")) {
      return("environment")
    }
    return("manifest")
  }
  if (startsWith(relative_path, "00_source/")) return("source")
  "project"
}

artifact_description_for_path <- function(relative_path, role) {
  name <- basename(relative_path)
  if (grepl("_run_manifest\\.tsv$", name)) {
    return("Canonical final run manifest.")
  }
  if (grepl("_qc_summary\\.tsv$", name)) {
    return("Canonical QC summary.")
  }
  if (grepl("_configuration_snapshot\\.tsv$", name)) {
    return("Canonical effective-configuration snapshot.")
  }
  if (grepl("_artifact_inventory\\.tsv$", name)) {
    return("Canonical persisted-artifact inventory.")
  }
  if (grepl("_package_versions", name)) {
    return("Detailed package-version record.")
  }
  if (grepl("_sessionInfo\\.txt$", name)) {
    return("Detailed R session information.")
  }
  if (identical(relative_path, "README.md")) {
    return("Human-readable run summary and record navigation.")
  }
  if (name %in% c("SUCCESS", "FAILED")) {
    return("Run lifecycle status record.")
  }
  paste0("Persisted ", role, " artifact.")
}

artifact_is_required <- function(relative_path, accession, run_status) {
  canonical <- file.path(
    "09_manifest",
    paste0(
      accession,
      c(
        "_run_manifest.tsv", "_qc_summary.tsv",
        "_configuration_snapshot.tsv", "_artifact_inventory.tsv"
      )
    )
  )
  status_record <- if (identical(run_status, "SUCCESS")) "SUCCESS" else "FAILED"
  always_required <- relative_path %in% c(
    canonical, "README.md", status_record,
    file.path("04_scripts", CURRENT_SCRIPT_FILENAME),
    file.path("08_logs", paste0(accession, "_run.log")),
    file.path("09_manifest", paste0(accession, "_sessionInfo.txt"))
  )
  success_required <- identical(run_status, "SUCCESS") && (
    grepl(
      paste0(
        "^(01_metadata|02_annotation|03_expression)/", accession,
        "_(sample_metadata|sample_mapping|feature_annotation|",
        "expression_as_downloaded|gene_annotation|",
        "expression_gene_level)\\.tsv$"
      ),
      relative_path
    ) ||
      relative_path %in% file.path(
        "07_reports",
        paste0(
          accession,
          c(
            "_data_type_report.tsv", "_source_decision.tsv",
            "_sample_bijection_report.tsv"
          )
        )
      ) ||
      relative_path == file.path(
        "09_manifest", paste0(accession, "_package_versions.tsv")
      )
  )
  always_required || success_required
}

build_artifact_inventory <- function(
    project_root, accession, run_status, inventory_path,
    matrix_metadata = NULL) {
  project_root <- normalizePath(
    project_root, winslash = "/", mustWork = TRUE
  )
  inventory_relative <- file.path(
    "09_manifest", paste0(accession, "_artifact_inventory.tsv")
  )
  expected_inventory_path <- file.path(project_root, inventory_relative)
  if (!identical(
    normalizePath(dirname(inventory_path), winslash = "/", mustWork = TRUE),
    dirname(expected_inventory_path)
  ) || !identical(basename(inventory_path), basename(expected_inventory_path))) {
    stop("Artifact inventory path does not match the canonical location.")
  }
  if (!file.exists(inventory_path)) {
    writeLines(character(), inventory_path, useBytes = TRUE)
  }
  files <- list.files(
    project_root, recursive = TRUE, full.names = TRUE, all.files = TRUE,
    include.dirs = FALSE, no.. = TRUE
  )
  files <- files[file.exists(files) & !dir.exists(files)]
  normalized <- normalizePath(files, winslash = "/", mustWork = TRUE)
  prefix <- paste0(project_root, "/")
  if (any(!startsWith(normalized, prefix))) {
    stop("Artifact inventory encountered a file outside the project root.")
  }
  relative <- substring(normalized, nchar(prefix) + 1L)
  relative <- gsub("\\\\", "/", relative)
  ordering <- order(relative, method = "radix")
  relative <- relative[ordering]
  normalized <- normalized[ordering]
  if (anyDuplicated(relative) || !all(vapply(
    relative, is_relative_posix_path, logical(1)
  ))) {
    stop("Artifact inventory paths are not unique relative POSIX paths.")
  }
  self <- relative == inventory_relative
  if (sum(self) != 1L) {
    stop("Artifact inventory must contain exactly one self row.")
  }
  role <- vapply(relative, artifact_role_for_path, character(1))
  info <- file.info(normalized)
  size_bytes <- format(
    info$size, scientific = FALSE, trim = TRUE, digits = 22
  )
  size_bytes[self] <- NA_character_
  sha256 <- vapply(
    seq_along(normalized),
    function(i) {
      if (self[[i]]) NA_character_ else sha256_file_machine(normalized[[i]])
    },
    character(1)
  )
  rows <- rep(NA_character_, length(relative))
  columns <- rep(NA_character_, length(relative))
  data_level <- vapply(relative, artifact_data_level_for_path, character(1))
  expression_scale <- rep(NA_character_, length(relative))
  if (!is.null(matrix_metadata) && nrow(matrix_metadata)) {
    required_metadata <- c(
      "relative_path", "rows", "columns", "data_level", "expression_scale"
    )
    if (!identical(colnames(matrix_metadata), required_metadata) ||
        anyDuplicated(matrix_metadata$relative_path)) {
      stop("Artifact matrix metadata schema is invalid.")
    }
    matched <- match(matrix_metadata$relative_path, relative)
    if (anyNA(matched)) {
      stop("Artifact matrix metadata points to a non-persisted file.")
    }
    rows[matched] <- as.character(matrix_metadata$rows)
    columns[matched] <- as.character(matrix_metadata$columns)
    data_level[matched] <- as.character(matrix_metadata$data_level)
    expression_scale[matched] <- as.character(
      matrix_metadata$expression_scale
    )
  }
  inventory <- data.frame(
    record_type = rep("artifact_inventory", length(relative)),
    schema_version = rep(MACHINE_RECORD_SCHEMA_VERSION, length(relative)),
    artifact_id = sprintf("artifact_%04d", seq_along(relative)),
    role = role,
    relative_path = relative,
    description = mapply(
      artifact_description_for_path, relative, role, USE.NAMES = FALSE
    ),
    required = vapply(
      relative, artifact_is_required, logical(1),
      accession = accession, run_status = run_status
    ),
    exists = rep(TRUE, length(relative)),
    size_bytes = size_bytes,
    sha256 = sha256,
    rows = rows,
    columns = columns,
    data_level = data_level,
    expression_scale = expression_scale,
    validation_status = ifelse(
      self, "SELF_NOT_CHECKSUMMED", "VALIDATED"
    ),
    stringsAsFactors = FALSE
  )
  inventory
}

action_required_text <- function(code) {
  switch(
    machine_scalar(code, "action-required code"),
    NONE = "None",
    REVIEW_NOTES = "Review notes below",
    RERUN_AFTER_ENVIRONMENT_FIX =
      "Correct the recorded environment problem and rerun.",
    RERUN_AFTER_EXTERNAL_ACCESS_RECOVERY =
      "Rerun after required external access has recovered.",
    MANUAL_SCIENTIFIC_REVIEW =
      "Complete the requested scientific review before rerunning.",
    CONTACT_MAINTAINER =
      "Review the retained evidence and contact the SOP maintainer.",
    stop("Unknown action-required code.")
  )
}


validate_machine_record_schema <- function(project_root, accession) {
  project_root <- normalizePath(
    project_root, winslash = "/", mustWork = TRUE
  )
  accession <- toupper(machine_scalar(accession, "accession"))
  canonical_relative <- c(
    run_manifest = file.path(
      "09_manifest", paste0(accession, "_run_manifest.tsv")
    ),
    qc_summary = file.path(
      "09_manifest", paste0(accession, "_qc_summary.tsv")
    ),
    configuration_snapshot = file.path(
      "09_manifest", paste0(accession, "_configuration_snapshot.tsv")
    ),
    artifact_inventory = file.path(
      "09_manifest", paste0(accession, "_artifact_inventory.tsv")
    )
  )
  canonical_paths <- stats::setNames(
    file.path(project_root, canonical_relative),
    names(canonical_relative)
  )
  if (!all(file.exists(canonical_paths))) {
    stop(
      "Required canonical machine record is missing: ",
      paste(canonical_relative[!file.exists(canonical_paths)], collapse = ", ")
    )
  }
  manifest <- read_canonical_tsv(canonical_paths[["run_manifest"]])
  qc <- read_canonical_tsv(canonical_paths[["qc_summary"]])
  configuration <- read_canonical_tsv(
    canonical_paths[["configuration_snapshot"]]
  )
  inventory <- read_canonical_tsv(
    canonical_paths[["artifact_inventory"]]
  )
  records <- list(
    manifest = manifest, qc = qc, configuration = configuration,
    inventory = inventory
  )
  unit_manifests <- list.files(
    file.path(project_root, "units"), pattern = "^unit_manifest\\.json$",
    recursive = TRUE, full.names = TRUE
  )
  is_multi_unit_delivery <- length(unit_manifests) >= 2L
  expected_columns <- list(
    manifest = RUN_MANIFEST_COLUMNS,
    qc = QC_SUMMARY_COLUMNS,
    configuration = CONFIGURATION_SNAPSHOT_COLUMNS,
    inventory = ARTIFACT_INVENTORY_COLUMNS
  )
  for (name in names(records)) {
    if (!identical(colnames(records[[name]]), expected_columns[[name]])) {
      stop("Canonical ", name, " columns do not match schema v1.")
    }
    if (!machine_values_are_safe(records[[name]])) {
      stop("Canonical ", name, " contains an absolute path or credential.")
    }
  }
  if (nrow(manifest) != 1L ||
      !identical(manifest$record_type, "run_manifest") ||
      !identical(manifest$schema_version, MACHINE_RECORD_SCHEMA_VERSION) ||
      !identical(manifest$accession, accession)) {
    stop("Run manifest identity or one-row contract is invalid.")
  }
  one_of <- function(value, vocabulary, field) {
    if (length(value) != 1L || is.na(value) || !value %in% vocabulary) {
      stop("Invalid ", field, " vocabulary value.")
    }
  }
  one_of(manifest$run_status, RUN_STATUS_VALUES, "run status")
  one_of(
    manifest$overall_qc_status, OVERALL_QC_STATUS_VALUES,
    "overall QC status"
  )
  one_of(
    manifest$action_required_code, ACTION_REQUIRED_VALUES,
    "action-required code"
  )
  one_of(
    manifest$sample_mapping_status,
    c("COMPLETE", "INCOMPLETE", "NOT_EVALUATED"),
    "sample-mapping status"
  )
  if (!(is_multi_unit_delivery && is.na(
    manifest$annotation_reference_status
  ))) {
    one_of(
      manifest$annotation_reference_status,
      c("AVAILABLE", "MISSING_REQUIRED", "NOT_APPLICABLE", "NOT_EVALUATED"),
      "annotation-reference status"
    )
  }
  if (!(is_multi_unit_delivery && is.na(manifest$gene_level_status))) {
    one_of(
      manifest$gene_level_status,
      c(
        "GENERATED", "NOT_APPLICABLE", "NOT_GENERATED_MISSING_REFERENCE",
        "NOT_EVALUATED"
      ),
      "gene-level status"
    )
  }
  timestamp_pattern <-
    "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}[+-][0-9]{2}:[0-9]{2}$"
  if (!grepl(timestamp_pattern, manifest$run_started_at) ||
      !grepl(timestamp_pattern, manifest$run_completed_at)) {
    stop("Run-manifest timestamps are not canonical ISO 8601 values.")
  }
  if (!grepl("^[0-9a-f]{64}$", manifest$script_sha256) ||
      grepl("[/\\\\]", manifest$script_filename)) {
    stop("Run-manifest script identity is invalid.")
  }
  count_fields <- c(
    "sample_count", "feature_row_count", "gene_row_count"
  )
  for (field in count_fields) {
    value <- manifest[[field]]
    if (!is.na(value) && !grepl("^(0|[1-9][0-9]*)$", value)) {
      stop("Run-manifest count is not canonical: ", field)
    }
  }
  if (identical(manifest$run_status, "SUCCESS")) {
    if (!is.na(manifest$failure_stage) ||
        !is.na(manifest$failure_reason_code)) {
      stop("Successful run manifest contains failure fields.")
    }
    required_success_fields <- if (is_multi_unit_delivery) {
      c("technology", "sample_count")
    } else {
      c(
        "technology", "expression_scale", "selected_source_type",
        "selected_source_name", "sample_count", "feature_row_count"
      )
    }
    if (anyNA(manifest[required_success_fields])) {
      stop("Successful run manifest is missing required scientific facts.")
    }
  } else {
    one_of(
      manifest$failure_stage,
      c(
        "SCIENTIFIC_REVIEW", "ENVIRONMENT_SETUP", "EXTERNAL_ACCESS",
        "PIPELINE_EXECUTION", "OUTPUT_VALIDATION"
      ),
      "failure stage"
    )
    one_of(
      manifest$failure_reason_code,
      c(
        "SCIENTIFIC_REVIEW_REQUIRED", "ENVIRONMENT_FAILURE",
        "EXTERNAL_ACCESS_FAILURE", "PIPELINE_ERROR",
        "REQUIRED_OUTPUT_VALIDATION_FAILED"
      ),
      "failure-reason code"
    )
  }
  expected_pointer_values <- c(
    readme_path = "README.md",
    qc_summary_path = unname(canonical_relative[["qc_summary"]]),
    configuration_snapshot_path =
      unname(canonical_relative[["configuration_snapshot"]]),
    artifact_inventory_path =
      unname(canonical_relative[["artifact_inventory"]])
  )
  for (field in names(expected_pointer_values)) {
    if (!identical(manifest[[field]], expected_pointer_values[[field]])) {
      stop("Run-manifest canonical pointer is invalid: ", field)
    }
  }
  path_fields <- c(
    "readme_path", "qc_summary_path", "configuration_snapshot_path",
    "artifact_inventory_path", "run_log_path"
  )
  for (field in path_fields) {
    value <- manifest[[field]]
    if (is.na(value)) next
    if (!is_relative_posix_path(value) ||
        !file.exists(file.path(project_root, value))) {
      stop("Run-manifest path contract failed: ", field)
    }
  }

  if (!identical(qc$record_type, rep("qc_summary", length(CORE_QC_CHECKS))) ||
      !identical(
        qc$schema_version,
        rep(MACHINE_RECORD_SCHEMA_VERSION, length(CORE_QC_CHECKS))
      ) ||
      !identical(qc$check_id, CORE_QC_CHECKS) ||
      !identical(qc$category, CORE_QC_CATEGORIES) ||
      anyDuplicated(qc$check_id)) {
    stop("QC-summary core row identity or order is invalid.")
  }
  if (any(!qc$status %in% QC_STATUS_VALUES) ||
      any(!qc$action_required_code %in% ACTION_REQUIRED_VALUES)) {
    stop("QC-summary controlled vocabulary is invalid.")
  }
  evidence <- qc$evidence_path[!is.na(qc$evidence_path)]
  if (length(evidence) &&
      (!all(vapply(evidence, is_relative_posix_path, logical(1))) ||
       !all(file.exists(file.path(project_root, evidence))))) {
    stop("QC-summary evidence path is missing or non-relative.")
  }
  derived_overall <- derive_overall_qc_status(
    manifest$run_status, qc$status
  )
  if (!identical(manifest$overall_qc_status, derived_overall)) {
    stop("Run-manifest overall QC status does not match fixed derivation.")
  }
  if (identical(manifest$run_status, "STOPPED_FOR_REVIEW") &&
      !any(qc$status == "REVIEW_REQUIRED")) {
    stop("STOPPED_FOR_REVIEW lacks a REVIEW_REQUIRED QC row.")
  }
  if (identical(manifest$overall_qc_status, "PASS") &&
      !identical(manifest$action_required_code, "NONE")) {
    stop("PASS run cannot require an action.")
  }
  if (identical(manifest$overall_qc_status, "PASS_WITH_NOTE") &&
      !identical(manifest$action_required_code, "REVIEW_NOTES")) {
    stop("PASS_WITH_NOTE must use REVIEW_NOTES.")
  }
  if (!identical(manifest$action_required_code, "NONE") &&
      !manifest$action_required_code %in% qc$action_required_code) {
    stop("Manifest action code is not represented in the QC summary.")
  }

  if (!identical(
    configuration$record_type,
    rep("configuration_snapshot", length(CONFIGURATION_SNAPSHOT_KEYS))
  ) ||
      !identical(
        configuration$schema_version,
        rep(
          MACHINE_RECORD_SCHEMA_VERSION, length(CONFIGURATION_SNAPSHOT_KEYS)
        )
      ) ||
      !identical(configuration$key, CONFIGURATION_SNAPSHOT_KEYS) ||
      anyDuplicated(configuration$key)) {
    stop("Configuration-snapshot key identity or order is invalid.")
  }
  if (any(!configuration$value_type %in% c(
    "character", "boolean", "integer", "numeric"
  )) ||
      any(!configuration$origin %in% c(
        "cli", "environment", "default", "derived"
      ))) {
    stop("Configuration-snapshot controlled vocabulary is invalid.")
  }
  boolean_rows <- configuration$value_type == "boolean"
  if (any(!configuration$value[boolean_rows] %in% c("TRUE", "FALSE"))) {
    stop("Configuration snapshot contains a non-canonical boolean.")
  }
  reference_sha <- configuration$value[
    configuration$key == "annotation_reference_sha256"
  ]
  if (!is.na(reference_sha) &&
      !grepl("^[0-9a-f]{64}$", reference_sha)) {
    stop("Configuration annotation-reference SHA-256 is invalid.")
  }

  if (!nrow(inventory) ||
      any(inventory$record_type != "artifact_inventory") ||
      any(inventory$schema_version != MACHINE_RECORD_SCHEMA_VERSION) ||
      anyDuplicated(inventory$artifact_id) ||
      anyDuplicated(inventory$relative_path) ||
      !identical(
        inventory$relative_path,
        sort(inventory$relative_path, method = "radix")
      ) ||
      !identical(
        inventory$artifact_id,
        sprintf("artifact_%04d", seq_len(nrow(inventory)))
      )) {
    stop("Artifact-inventory identity, uniqueness or order is invalid.")
  }
  if (any(!inventory$role %in% ARTIFACT_ROLE_VALUES) ||
      any(!inventory$required %in% c("TRUE", "FALSE")) ||
      any(inventory$exists != "TRUE") ||
      any(!inventory$validation_status %in% c(
        "VALIDATED", "SELF_NOT_CHECKSUMMED"
      )) ||
      !all(vapply(
        inventory$relative_path, is_relative_posix_path, logical(1)
      ))) {
    stop("Artifact-inventory controlled value is invalid.")
  }
  forbidden_new_records <- c(
    paste0(accession, "_failure_manifest.tsv"),
    paste0(accession, "_file_checksums.tsv"),
    paste0(accession, "_warning_summary.tsv")
  )
  if (any(basename(inventory$relative_path) %in% forbidden_new_records) ||
      any(grepl(
        "(structured[_-]?event|event[_-]?log)",
        basename(inventory$relative_path), ignore.case = TRUE
      ))) {
    stop("Artifact inventory contains a prohibited schema-v1 record.")
  }
  self <- inventory$relative_path ==
    canonical_relative[["artifact_inventory"]]
  if (sum(self) != 1L ||
      !all(is.na(inventory[self, c(
        "size_bytes", "sha256", "rows", "columns"
      )])) ||
      !identical(inventory$validation_status[self], "SELF_NOT_CHECKSUMMED")) {
    stop("Artifact-inventory self row is invalid.")
  }
  numeric_fields <- c("size_bytes", "rows", "columns")
  for (field in numeric_fields) {
    values <- inventory[[field]]
    invalid <- !is.na(values) & !grepl("^(0|[1-9][0-9]*)$", values)
    if (any(invalid)) {
      stop("Artifact inventory contains an invalid ", field, " value.")
    }
  }
  root_prefix <- paste0(project_root, "/")
  for (i in seq_len(nrow(inventory))) {
    relative_path <- inventory$relative_path[[i]]
    path <- file.path(project_root, relative_path)
    if (!file.exists(path) || dir.exists(path)) {
      stop("Artifact inventory points to a missing file.")
    }
    normalized <- normalizePath(path, winslash = "/", mustWork = TRUE)
    if (!startsWith(normalized, root_prefix)) {
      stop("Artifact inventory escaped the project root.")
    }
    if (!self[[i]] && !grepl("^[0-9a-f]{64}$", inventory$sha256[[i]])) {
      stop("Artifact inventory contains an invalid SHA-256: ", relative_path)
    }
  }
  required_inventory_paths <- c(
    unname(canonical_relative), "README.md",
    manifest$run_log_path[!is.na(manifest$run_log_path)]
  )
  if (!all(required_inventory_paths %in% inventory$relative_path)) {
    stop("Artifact inventory omits a canonical referenced file.")
  }
  script_rows <- which(
    basename(inventory$relative_path) == manifest$script_filename
  )
  if (length(script_rows) != 1L ||
      !startsWith(inventory$relative_path[script_rows], "04_scripts/") ||
      !identical(
        inventory$sha256[script_rows], manifest$script_sha256
      )) {
    stop("Run-manifest script identity does not match the script artifact.")
  }
  invisible(list(
    run_manifest = manifest, qc_summary = qc,
    configuration_snapshot = configuration,
    artifact_inventory = inventory
  ))
}

finalize_success_project <- function(
    project_dir, final_project_dir, archived_project_dir, accession,
    run_completed_at, inventory_path, matrix_metadata = NULL,
    close_logging_fn, log_message_fn, status_path_fn, write_status_fn,
    replace_existing_project = REPLACE_EXISTING_PROJECT,
    failure_context = NULL, run_context = NULL) {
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

  archived_existing <- FALSE
  if (file.exists(final_project_dir)) {
    if (!isTRUE(replace_existing_project)) {
      stop(
        "Final project appeared during execution; refusing to overwrite it: ",
        final_project_dir
      )
    }
    if (!isTRUE(file.rename(final_project_dir, archived_project_dir))) {
      stop("Could not archive the existing finalized project: ", final_project_dir)
    }
    archived_existing <- TRUE
  }

  published <- isTRUE(file.rename(project_dir, final_project_dir))
  if (!published) {
    if (archived_existing && !file.exists(final_project_dir)) {
      try(file.rename(archived_project_dir, final_project_dir), silent = TRUE)
    }
    stop(
      "Could not atomically publish the completed staging directory to: ",
      final_project_dir
    )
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
  if (is.null(classification)) {
    classification <- classify_failure_record(actual_error, run_status)
  }
  if (!is.list(classification) || !all(c(
    "run_status", "failure_stage", "failure_reason_code",
    "action_required_code", "note"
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
  action_required <- action_required_text(action_required_code)
  candidates <- c(
    "Source-decision report" = file.path(
      "07_reports", paste0(gse_id, "_source_decision.tsv")
    ),
    "Data-type report" = file.path(
      "07_reports", paste0(gse_id, "_data_type_report.tsv")
    ),
    "Run log" = file.path("08_logs", paste0(gse_id, "_run.log")),
    "Failure record" = "FAILED",
    "Run manifest" = file.path(
      "09_manifest", paste0(gse_id, "_run_manifest.tsv")
    ),
    "QC summary" = file.path(
      "09_manifest", paste0(gse_id, "_qc_summary.tsv")
    ),
    "Configuration snapshot" = file.path(
      "09_manifest", paste0(gse_id, "_configuration_snapshot.tsv")
    ),
    "Artifact inventory" = file.path(
      "09_manifest", paste0(gse_id, "_artifact_inventory.tsv")
    )
  )
  candidates <- candidates[vapply(
    candidates,
    function(path) file.exists(file.path(project_dir, path)),
    logical(1)
  )]
  c(
    paste0("# ", gse_id),
    "",
    "## Run Summary",
    "",
    "| Item | Result |",
    "|---|---|",
    paste0("| Pipeline version | ", pipeline_version, " |"),
    paste0("| Run ID | ", gsub("\\|", "/", run_id), " |"),
    paste0("| Run status | ", gsub("\\|", "/", run_status), " |"),
    paste0("| Failed/stopped stage | ", failed_stage, " |"),
    paste0("| Failure category | ", classification$failure_reason_code, " |"),
    paste0("| Reason | ", summary_reason, " |"),
    paste0("| Actual error | ", actual_error, " |"),
    paste0("| Action required | ", action_required, " |"),
    "",
    "## What Happened",
    "",
    summary_reason,
    "",
    paste0("Actual error: ", actual_error),
    "",
    "## Recommended Next Step",
    "",
    action_required,
    "",
    "## Detailed Records",
    "",
    if (length(candidates)) {
      paste0("- ", names(candidates), ": `", candidates, "`")
    } else {
      "No additional retained record files were available."
    }
  )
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
    "action_required_code", "note"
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
    )
  )
  write_canonical_tsv(configuration, paths$configuration_snapshot)
  writeLines(
    utils::capture.output(utils::sessionInfo()), paths$final_session_info,
    useBytes = TRUE
  )

  qc <- build_failure_qc_summary(classification, "FAILED")
  write_canonical_tsv(qc, paths$qc_summary)
  overall <- derive_overall_qc_status(
    classification$run_status, qc$status
  )
  run_log_relative <- file.path(
    "08_logs", paste0(gse_id, "_run.log")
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
      "09_manifest", basename(paths$qc_summary)
    ),
    configuration_snapshot_path = file.path(
      "09_manifest", basename(paths$configuration_snapshot)
    ),
    artifact_inventory_path = file.path(
      "09_manifest", basename(paths$artifact_inventory)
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
  validate_machine_record_schema(project_root, gse_id)
  invisible(list(
    run_manifest = manifest, qc_summary = qc,
    configuration_snapshot = configuration,
    artifact_inventory = inventory
  ))
}

prepare_failed_run <- function(failure_context, close_logging_fn,
                               file_rename_fn = file.rename) {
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

  retained_dir <- NULL
  if (isTRUE(failure_context$preserve_failed_runs)) {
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
# MAIN WORKFLOW
# ============================================================================
# The complete workflow is executed inside a function so that on.exit() can
# reliably close log sinks and file connections after either success or error.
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
#   09_manifest directories.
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
  scripts = file.path(project_dir, "04_scripts"),
  results = file.path(project_dir, "05_results"),
  figures = file.path(project_dir, "06_figures"),
  reports = file.path(project_dir, "07_reports"),
  logs = file.path(project_dir, "08_logs"),
  manifest = file.path(project_dir, "09_manifest")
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
failure_context$run_context <- run_context
failure_context$evidence_paths <- evidence_paths
failure_context$run_success <- FALSE
failure_context$failure_prepared <- FALSE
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
    try(
      prepare_failed_run(failure_context, close_logging),
      silent = TRUE
    )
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

log_message <- function(level = "INFO", ...) {
  message(sprintf("[%s] [%s] %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S"),
                  level, paste0(..., collapse = "")))
}

log_stage <- function(...) {
  stage_line <- paste0("[STAGE] ", paste0(..., collapse = ""))
  log_message("INFO", stage_line)
  if (!is.null(console_stderr)) {
    try({
      writeLines(stage_line, con = console_stderr, useBytes = TRUE)
      flush(console_stderr)
    }, silent = TRUE)
  }
  invisible(stage_line)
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
log_message("INFO", "Execution lock: ", normalizePath(lock_dir, winslash = "/", mustWork = FALSE))
log_message("INFO", "Staging directory: ", normalizePath(project_dir, winslash = "/", mustWork = FALSE))
log_message("INFO", "Final directory: ", normalizePath(final_project_dir, winslash = "/", mustWork = FALSE))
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
cran_packages <- c(
  "data.table", "dplyr", "httr2", "readxl", "rvest", "tibble", "vctrs",
  "xml2"
)
bioc_packages <- c("Biobase", "GEOquery", "S4Vectors", "SummarizedExperiment")
bootstrap_packages <- "BiocManager"
required_packages <- c(cran_packages, bioc_packages)
version_tracked_packages <- unique(c(bootstrap_packages, required_packages))
compatibility_rules <- dependency_compatibility_rules()
functional_checks <- dependency_functional_checks()

dependency_context <- dependency_library_context()
dependency_engine_path <- file.path(project_dir, script_identity$relative_path)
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
`%||%` <- function(x, y) if (is.null(x) || !length(x) || all(is.na(x))) y else x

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
  bundle_specs <- list(
    human = list(
      snapshot_id = "ensembl-r110-human-gene-crosswalk-v1",
      schema_version = ANNOTATION_REFERENCE_SCHEMA_VERSION,
      ensembl_release = ANNOTATION_REFERENCE_RELEASE,
      species = "human",
      dataset = "hsapiens_gene_ensembl",
      official_symbol_attribute = "hgnc_symbol",
      official_symbol_authority = "HGNC",
      expected_row_count = 75739L,
      expected_snapshot_sha256 =
        "5b9de1572db5cfecedbee00295ab7736e2c313ce209a3b0d2ac2ae67017fc788",
      expected_manifest_sha256 =
        "7bf6abdf3287b4a409b640a965dc54acbeb23ba7db443a522221fdbfbfd05904"
    ),
    mouse = list(
      snapshot_id = "ensembl-r110-mouse-gene-crosswalk-v1",
      schema_version = ANNOTATION_REFERENCE_SCHEMA_VERSION,
      ensembl_release = ANNOTATION_REFERENCE_RELEASE,
      species = "mouse",
      dataset = "mmusculus_gene_ensembl",
      official_symbol_attribute = "mgi_symbol",
      official_symbol_authority = "MGI",
      expected_row_count = 57286L,
      expected_snapshot_sha256 =
        "b3b08ca0b51a66be658d4c93cd817426c50d3568eb0294914f1e41f5822d2d74",
      expected_manifest_sha256 =
        "80599d106e4e747d38bab5710a02dbd774222c795f8f774ab1c2ed076f51cf97"
    )
  )
  canonical_sha256 <- c(
    ensembl110_human_gene_crosswalk.tsv =
      bundle_specs$human$expected_snapshot_sha256,
    ensembl110_human_gene_crosswalk.manifest.tsv =
      bundle_specs$human$expected_manifest_sha256,
    ensembl110_mouse_gene_crosswalk.tsv =
      bundle_specs$mouse$expected_snapshot_sha256,
    ensembl110_mouse_gene_crosswalk.manifest.tsv =
      bundle_specs$mouse$expected_manifest_sha256
  )
  spec <- bundle_specs[[species]]
  stem <- paste0("ensembl110_", species, "_gene_crosswalk")
  c(spec, list(
    reference_id = ANNOTATION_REFERENCE_ID,
    archive_host = ANNOTATION_REFERENCE_HOST,
    snapshot_path = file.path(reference_root, paste0(stem, ".tsv")),
    manifest_path = file.path(reference_root, paste0(stem, ".manifest.tsv")),
    bundle_specs = bundle_specs,
    canonical_sha256 = canonical_sha256
  ))
}

validate_annotation_snapshot_manifest <- function(manifest_path, snapshot_path,
                                                  expected_spec) {
  if (!file.exists(manifest_path) || !file.exists(snapshot_path)) {
    stop("Annotation snapshot or manifest is missing.")
  }
  manifest <- utils::read.delim(
    manifest_path, stringsAsFactors = FALSE, check.names = FALSE,
    quote = "", comment.char = "", colClasses = "character",
    na.strings = character()
  )
  expected_columns <- c("field", "value")
  expected_fields <- c(
    "snapshot_id", "schema_version", "archive_host", "ensembl_release",
    "species", "dataset", "official_symbol_attribute", "row_count",
    "file_sha256"
  )
  if (!identical(colnames(manifest), expected_columns) ||
      !identical(manifest$field, expected_fields) ||
      anyDuplicated(manifest$field)) {
    stop("Annotation snapshot manifest schema is invalid.")
  }
  observed_manifest_sha256 <- sha256_file_machine(manifest_path)
  if (!identical(
    observed_manifest_sha256, expected_spec$expected_manifest_sha256
  )) {
    stop(
      "Annotation snapshot manifest SHA-256 mismatch: expected ",
      expected_spec$expected_manifest_sha256,
      "; observed ", observed_manifest_sha256
    )
  }
  value <- function(field) manifest$value[match(field, manifest$field)]
  checks <- c(
    snapshot_id = expected_spec$snapshot_id,
    schema_version = expected_spec$schema_version,
    archive_host = expected_spec$archive_host,
    ensembl_release = expected_spec$ensembl_release,
    species = expected_spec$species,
    dataset = expected_spec$dataset,
    official_symbol_attribute = expected_spec$official_symbol_attribute
  )
  observed <- vapply(names(checks), value, character(1))
  if (!identical(unname(observed), unname(as.character(checks)))) {
    stop(
      "Annotation snapshot manifest identity mismatch: expected ",
      paste(names(checks), checks, sep = "=", collapse = ", "),
      "; observed ",
      paste(names(observed), observed, sep = "=", collapse = ", ")
    )
  }
  row_count <- suppressWarnings(as.integer(value("row_count")))
  if (is.na(row_count) || row_count < 1L ||
      !identical(as.character(row_count), value("row_count"))) {
    stop("Annotation snapshot manifest row_count is invalid.")
  }
  if (!identical(row_count, as.integer(expected_spec$expected_row_count))) {
    stop(
      "Annotation snapshot manifest row_count mismatch: expected ",
      expected_spec$expected_row_count, "; observed ", row_count
    )
  }
  expected_sha256 <- value("file_sha256")
  if (!grepl("^[0-9a-f]{64}$", expected_sha256)) {
    stop("Annotation snapshot manifest SHA-256 is invalid.")
  }
  if (!identical(
    expected_sha256, expected_spec$expected_snapshot_sha256
  )) {
    stop(
      "Annotation snapshot manifest file SHA-256 mismatch: expected ",
      expected_spec$expected_snapshot_sha256,
      "; observed ", expected_sha256
    )
  }
  observed_sha256 <- sha256_file_machine(snapshot_path)
  if (!identical(observed_sha256, expected_sha256) ||
      !identical(observed_sha256, expected_spec$expected_snapshot_sha256)) {
    stop(
      "Annotation snapshot SHA-256 mismatch: expected ", expected_sha256,
      "; observed ", observed_sha256
    )
  }
  list(
    table = manifest,
    values = stats::setNames(manifest$value, manifest$field),
    row_count = row_count,
    file_sha256 = observed_sha256,
    manifest_sha256 = observed_manifest_sha256
  )
}

build_annotation_reference_index <- function(snapshot) {
  entity_columns <- c(
    "ensembl_gene_id", "official_gene_symbol",
    "official_symbol_authority", "entrezgene_id", "description"
  )
  if (!all(entity_columns %in% colnames(snapshot))) {
    stop("Cannot index an annotation snapshot with missing entity fields.")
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

load_annotation_snapshot <- function(snapshot_path, manifest_path,
                                     expected_spec) {
  missing <- !file.exists(snapshot_path) || !file.exists(manifest_path)
  if (missing) {
    return(list(
      status = "missing", data = NULL, manifest = NULL,
      spec = expected_spec,
      detail = paste0(
        "Expected annotation snapshot and manifest were not both available: ",
        basename(snapshot_path), " / ", basename(manifest_path)
      )
    ))
  }
  manifest <- validate_annotation_snapshot_manifest(
    manifest_path, snapshot_path, expected_spec
  )
  snapshot <- utils::read.delim(
    snapshot_path, stringsAsFactors = FALSE, check.names = FALSE,
    quote = "", comment.char = "", colClasses = "character",
    na.strings = c("")
  )
  required <- c(
    "ensembl_gene_id", "official_gene_symbol",
    "official_symbol_authority", "entrezgene_id", "description"
  )
  if (!all(required %in% colnames(snapshot))) {
    stop(
      "Annotation snapshot is missing required columns: ",
      paste(setdiff(required, colnames(snapshot)), collapse = ", ")
    )
  }
  if (nrow(snapshot) != manifest$row_count) {
    stop(
      "Annotation snapshot row count mismatch: expected ", manifest$row_count,
      "; observed ", nrow(snapshot)
    )
  }
  snapshot <- snapshot[, unique(c(colnames(snapshot), required)), drop = FALSE]
  snapshot$ensembl_gene_id <- strip_ensembl_version(
    snapshot$ensembl_gene_id
  )
  snapshot$official_gene_symbol <- safe_character(
    snapshot$official_gene_symbol
  )
  snapshot$official_symbol_authority <- safe_character(
    snapshot$official_symbol_authority
  )
  snapshot$entrezgene_id <- safe_character(snapshot$entrezgene_id)
  snapshot$description <- safe_character(snapshot$description)
  nonempty_entrez <- !is.na(snapshot$entrezgene_id)
  if (any(nonempty_entrez & !is_valid_entrez_id(snapshot$entrezgene_id))) {
    stop("Annotation snapshot contains a non-scalar or nonnumeric Entrez ID.")
  }
  expected_authority <- if (identical(expected_spec$species, "human")) {
    "HGNC"
  } else if (identical(expected_spec$species, "mouse")) {
    "MGI"
  } else {
    NA_character_
  }
  authorities <- unique(
    snapshot$official_symbol_authority[
      !is.na(snapshot$official_symbol_authority)
    ]
  )
  if (!is.na(expected_authority) &&
      (!length(authorities) || any(authorities != expected_authority))) {
    stop("Annotation snapshot official-symbol authority is invalid.")
  }
  ensembl <- snapshot$ensembl_gene_id
  valid_ensembl <- is.na(ensembl) |
    if (identical(expected_spec$species, "human")) {
      grepl("^ENSG[0-9]+$", ensembl)
    } else if (identical(expected_spec$species, "mouse")) {
      grepl("^ENSMUSG[0-9]+$", ensembl)
    } else {
      FALSE
    }
  if (any(!valid_ensembl)) {
    stop("Annotation snapshot contains a wrong-species Ensembl gene ID.")
  }
  index <- build_annotation_reference_index(snapshot)
  list(
    status = "available",
    data = snapshot,
    index = index,
    manifest = manifest,
    spec = expected_spec,
    detail = "Fixed annotation snapshot verified."
  )
}

inspect_annotation_reference_installation <- function(
    reference_root, required_spec) {
  canonical <- ANNOTATION_REFERENCE_CANONICAL_FILES
  result <- list(
    root_exists = file.exists(reference_root) || dir.exists(reference_root),
    root_is_directory = dir.exists(reference_root),
    canonical_present_count = 0L,
    missing_canonical_files = canonical,
    extra_entries = character(),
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

  entries <- list.files(
    reference_root, all.files = TRUE, no.. = TRUE, recursive = FALSE
  )
  result$extra_entries <- setdiff(entries, canonical)
  present <- canonical[file.exists(file.path(reference_root, canonical))]
  result$canonical_present_count <- as.integer(length(present))
  result$missing_canonical_files <- setdiff(canonical, present)
  if (length(result$extra_entries)) {
    result$status <- "unsafe_extra_entries"
    return(result)
  }
  if (!length(present)) return(result)
  if (length(present) < length(canonical)) {
    result$status <- "incomplete"
    return(result)
  }

  validation <- tryCatch({
    canonical_paths <- file.path(reference_root, canonical)
    if (any(!file_test("-f", canonical_paths)) ||
        any(nzchar(Sys.readlink(canonical_paths)))) {
      stop("Annotation reference canonical artifacts must be ordinary files.")
    }
    expected_sha <- required_spec$canonical_sha256[canonical]
    if (length(expected_sha) != length(canonical) ||
        any(is.na(expected_sha)) ||
        any(!grepl("^[0-9a-f]{64}$", expected_sha))) {
      stop("Annotation reference canonical SHA-256 contract is incomplete.")
    }
    observed_sha <- vapply(
      canonical_paths,
      sha256_file_machine, character(1)
    )
    if (!identical(unname(observed_sha), unname(expected_sha))) {
      stop("Annotation reference canonical artifact SHA-256 mismatch.")
    }
    installed_spec <- required_spec
    installed_spec$snapshot_path <- file.path(
      reference_root, basename(required_spec$snapshot_path)
    )
    installed_spec$manifest_path <- file.path(
      reference_root, basename(required_spec$manifest_path)
    )
    loaded <- load_annotation_snapshot(
      installed_spec$snapshot_path,
      installed_spec$manifest_path,
      installed_spec
    )
    if (!identical(loaded$status, "available")) {
      stop("Required annotation snapshot did not validate as available.")
    }
    loaded
  }, error = identity)
  if (inherits(validation, "error")) {
    result$status <- "invalid"
    result$validation_error <- conditionMessage(validation)
    return(result)
  }
  result$status <- "local_valid"
  result$validation_error <- NA_character_
  result$loaded_snapshot <- validation
  result
}

ensure_annotation_snapshot <- function(
    required_spec, reference_root,
    bundle_url = ANNOTATION_REFERENCE_BUNDLE_URL,
    bundle_sha256 = ANNOTATION_REFERENCE_BUNDLE_SHA256,
    downloader = download_network_file) {
  if (!is.list(required_spec) || !is.function(downloader)) {
    stop("Annotation reference installer inputs are invalid.")
  }
  emit <- function(...) log_message("INFO", ...)
  inspection <- inspect_annotation_reference_installation(
    reference_root, required_spec
  )
  emit(
    "Annotation reference check: species=", required_spec$species,
    "; result=", inspection$status
  )
  if (identical(inspection$status, "local_valid")) {
    return(inspection$loaded_snapshot)
  }
  if (identical(inspection$status, "unsafe_extra_entries")) {
    stop(
      "Annotation reference root contains unsafe extra entries: ",
      paste(inspection$extra_entries, collapse = ", ")
    )
  }

  reference_parent <- dirname(reference_root)
  if (!dir.exists(reference_parent)) {
    if (!dir.create(
      reference_parent, recursive = TRUE, showWarnings = FALSE
    )) {
      stop("Could not create the annotation reference parent directory.")
    }
  }
  if (file.access(reference_parent, 2L) != 0L) {
    stop("Annotation reference parent directory is not writable.")
  }

  lock_path <- file.path(
    reference_parent, ".SOP_GEO_annotation_reference_install.lock"
  )
  lock_acquired <- dir.create(lock_path, showWarnings = FALSE)
  if (!isTRUE(lock_acquired)) {
    stop("Annotation reference installation lock already exists: ",
         basename(lock_path))
  }
  on.exit(unlink(lock_path, recursive = TRUE, force = TRUE), add = TRUE)

  inspection <- inspect_annotation_reference_installation(
    reference_root, required_spec
  )
  if (identical(inspection$status, "local_valid")) {
    emit(
      "Annotation reference check: species=", required_spec$species,
      "; result=local_valid"
    )
    return(inspection$loaded_snapshot)
  }
  if (identical(inspection$status, "unsafe_extra_entries")) {
    stop(
      "Annotation reference root contains unsafe extra entries: ",
      paste(inspection$extra_entries, collapse = ", ")
    )
  }

  install_root <- file.path(
    reference_parent,
    paste0(
      ".annotation_reference_install_",
      gsub("[^A-Za-z0-9_.-]", "_", run_id), "_", Sys.getpid()
    )
  )
  if (file.exists(install_root) || dir.exists(install_root)) {
    stop("Annotation reference installation temporary directory exists.")
  }
  if (!dir.create(install_root, showWarnings = FALSE)) {
    stop("Could not create annotation reference installation directory.")
  }
  on.exit(unlink(install_root, recursive = TRUE, force = TRUE), add = TRUE)
  bundle_root <- file.path(install_root, "bundle")
  candidate_root <- file.path(install_root, "candidate")
  dir.create(bundle_root)
  dir.create(candidate_root)
  bundle_path <- file.path(
    bundle_root, ANNOTATION_REFERENCE_BUNDLE_FILENAME
  )

  emit("Downloading approved Ensembl release 110 annotation bundle.")
  downloader(
    bundle_url, bundle_path, "annotation_reference_bundle",
    logger_fn = function(line) emit(line),
    approved_url_fn = approved_annotation_reference_bundle_url
  )
  observed_bundle_sha256 <- sha256_file_machine(bundle_path)
  if (!identical(observed_bundle_sha256, bundle_sha256)) {
    stop(
      "Annotation reference bundle SHA-256 mismatch: expected ",
      bundle_sha256, "; observed ", observed_bundle_sha256
    )
  }
  emit("Annotation reference bundle SHA-256 validation passed.")

  archive_entries <- utils::untar(bundle_path, list = TRUE)
  unsafe_archive <- grepl("^/", archive_entries) |
    grepl("(^|/)\\.\\.(/|$)", archive_entries) |
    grepl("/", archive_entries) |
    duplicated(archive_entries)
  if (any(unsafe_archive) ||
      !identical(
        archive_entries, ANNOTATION_REFERENCE_CANONICAL_FILES
      )) {
    stop("Annotation reference bundle archive contents are invalid.")
  }
  utils::untar(bundle_path, exdir = candidate_root)
  extracted <- list.files(
    candidate_root, all.files = TRUE, no.. = TRUE, recursive = FALSE
  )
  extracted_paths <- file.path(candidate_root, extracted)
  if (!identical(sort(extracted), sort(ANNOTATION_REFERENCE_CANONICAL_FILES)) ||
      any(!file_test("-f", extracted_paths)) ||
      any(nzchar(Sys.readlink(extracted_paths)))) {
    stop("Extracted annotation reference candidate contents are invalid.")
  }

  candidate_spec <- function(species) {
    spec <- required_spec$bundle_specs[[species]]
    if (is.null(spec)) {
      stop("Annotation reference bundle species contract is missing.")
    }
    stem <- paste0("ensembl110_", species, "_gene_crosswalk")
    c(spec, list(
      reference_id = required_spec$reference_id,
      archive_host = required_spec$archive_host,
      snapshot_path = file.path(candidate_root, paste0(stem, ".tsv")),
      manifest_path = file.path(
        candidate_root, paste0(stem, ".manifest.tsv")
      ),
      bundle_specs = required_spec$bundle_specs,
      canonical_sha256 = required_spec$canonical_sha256
    ))
  }
  candidate_snapshots <- lapply(c("human", "mouse"), function(species) {
    spec <- candidate_spec(species)
    loaded <- load_annotation_snapshot(
      spec$snapshot_path, spec$manifest_path, spec
    )
    if (!identical(loaded$status, "available")) {
      stop("Candidate annotation snapshot was not available: ", species)
    }
    loaded
  })
  names(candidate_snapshots) <- c("human", "mouse")
  emit("Human and mouse annotation snapshot validation passed.")

  root_link <- Sys.readlink(reference_root)
  root_is_link <- length(root_link) == 1L && !is.na(root_link) &&
    nzchar(root_link)
  root_present <- file.exists(reference_root) || dir.exists(reference_root) ||
    root_is_link
  if (root_present) {
    unlink(reference_root, recursive = TRUE, force = TRUE)
  }
  root_link <- Sys.readlink(reference_root)
  root_is_link <- length(root_link) == 1L && !is.na(root_link) &&
    nzchar(root_link)
  if (file.exists(reference_root) || dir.exists(reference_root) ||
      root_is_link) {
    stop("Could not remove the invalid annotation reference root.")
  }
  if (!isTRUE(file.rename(candidate_root, reference_root))) {
    stop("Could not atomically publish the annotation reference installation.")
  }
  emit("Annotation reference installation published successfully.")

  published <- inspect_annotation_reference_installation(
    reference_root, required_spec
  )
  if (!identical(published$status, "local_valid") ||
      !identical(published$loaded_snapshot$status, "available")) {
    stop("Published annotation reference installation failed validation.")
  }
  published$loaded_snapshot
}

extract_gsm <- function(x) {
  x <- as.character(x)
  m <- regexpr("GSM[0-9]+", toupper(x), perl = TRUE)
  out <- rep(NA_character_, length(x))
  ok <- m > 0
  out[ok] <- regmatches(toupper(x), m)[ok]
  out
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
  if (is.na(accession_col) && length(rn) == nrow(metadata) &&
      all(grepl("^GSM[0-9]+$", toupper(rn)))) {
    metadata$geo_accession <- toupper(rn)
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
  unresolved <- function(
      detail, expression_evidence = character(),
      unsupported_evidence = character(), microarray_evidence = character(),
      rnaseq_evidence = character(), technology_conflict = FALSE,
                         technology_detail = "") {
    list(
      platform_id = platform_id,
      status = "unresolved",
      expression_evidence = expression_evidence,
      unsupported_evidence = unsupported_evidence,
      technology_hint = "unresolved", microarray_evidence = microarray_evidence,
      rnaseq_evidence = rnaseq_evidence,
      technology_conflict = isTRUE(technology_conflict),
      technology_detail = technology_detail,
      sample_count = as.integer(sample_count),
      feature_count = as.integer(feature_count),
      detail = detail
    )
  }

  if (!sample_count || !feature_count) {
    return(unresolved(
      "The platform object has no feature-by-sample assay structure."
    ))
  }
  if (!nrow(metadata) || nrow(metadata) != sample_count) {
    return(unresolved(
      paste0(
        "Platform-specific sample metadata rows (", nrow(metadata),
        ") do not match assay columns (", sample_count, ")."
      )
    ))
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
  if (complete_rna && complete_expression && !expression_conflict) {
    technology_hint <- if (technology_conflict) "unresolved" else
      if (qualified_microarray) "microarray" else
        if (qualified_rnaseq) "rnaseq" else "unresolved"
    technology_detail <- if (technology_conflict) {
      paste0(
        "Conflicting platform-specific expression technology evidence: ",
        "microarray={", microarray_evidence, "}; rnaseq={", rnaseq_evidence, "}.")
    } else if (identical(technology_hint, "microarray")) {
      paste0(
        "Platform-specific expression technology hint=microarray; ",
        "evidence_classes=", microarray_evidence, ".")
    } else if (identical(technology_hint, "rnaseq")) {
      paste0(
        "Platform-specific expression technology hint=rnaseq; ",
        "evidence_classes=", rnaseq_evidence, ".")
    } else {
      "Platform-specific expression technology remained unresolved."
    }
    detail <- paste(c(expression_evidence, technology_detail), collapse = " ")
    return(list(
      platform_id = platform_id,
      status = "eligible_expression",
      expression_evidence = expression_evidence,
      unsupported_evidence = unsupported_evidence,
      technology_hint = technology_hint, microarray_evidence = microarray_evidence,
      rnaseq_evidence = rnaseq_evidence,
      technology_conflict = technology_conflict,
      technology_detail = technology_detail,
      sample_count = as.integer(sample_count),
      feature_count = as.integer(feature_count),
      detail = detail
    ))
  }
  if (complete_genomic && complete_unsupported &&
      !unsupported_conflict) {
    detail <- paste(
      c(
        unsupported_evidence,
        "The assay matrix is valid but outside the bulk-expression SOP."
      ),
      collapse = " "
    )
    return(list(
      platform_id = platform_id,
      status = "explicitly_unsupported_nonexpression",
      expression_evidence = expression_evidence,
      unsupported_evidence = unsupported_evidence,
      technology_hint = "unresolved", microarray_evidence = "",
      rnaseq_evidence = "", technology_conflict = FALSE,
      technology_detail = "Expression technology is not applicable to this unsupported assay.",
      sample_count = as.integer(sample_count),
      feature_count = as.integer(feature_count),
      detail = detail
    ))
  }

  unresolved(
    paste0(
      "Platform-specific evidence did not establish one conflict-free ",
      "expression or explicitly unsupported non-expression identity."
    ),
    expression_evidence = expression_evidence,
    unsupported_evidence = unsupported_evidence,
    microarray_evidence = microarray_evidence, rnaseq_evidence = rnaseq_evidence,
    technology_conflict = technology_conflict,
    technology_detail = "Platform-specific expression technology remained unresolved."
  )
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
        GEOquery::getGEO(
          filename = matrix_path, destdir = destination, getGPL = TRUE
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
profile_matrix <- function(expr) {
  expr <- as.matrix(expr)
  suppressWarnings(storage.mode(expr) <- "numeric")
  finite <- as.numeric(expr[is.finite(expr)])
  if (!length(finite)) stop("Expression matrix has no finite numeric values.")
  list(
    n_features = nrow(expr),
    n_samples = ncol(expr),
    minimum = min(finite),
    q01 = unname(stats::quantile(finite, 0.01)),
    median = stats::median(finite),
    q99 = unname(stats::quantile(finite, 0.99)),
    maximum = max(finite),
    missing_fraction = mean(is.na(expr)),
    zero_fraction = mean(expr == 0, na.rm = TRUE),
    negative_fraction = mean(expr < 0, na.rm = TRUE),
    integer_fraction = mean(abs(finite - round(finite)) < 1e-8)
  )
}

classify_study <- function(expression_object = NULL, supplementary_names = character(),
                           ncbi_counts_available = FALSE) {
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
    if (nrow(payload$expr) && ncol(payload$expr)) matrix_profile <- profile_matrix(payload$expr)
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

# This broader pattern is used only to block a linear-intensity decision. It
# intentionally includes explicit non-base-2 logarithms as well as RMA-family
# methods, while log2_metadata_pattern remains the specific positive evidence
# required for the processed-log2 route.
explicit_log_transformation_pattern <- paste0(
  log2_metadata_pattern, "|",
  "(^|[^a-z0-9])log[[:space:]_-]*transform(ed|ation)?([^a-z0-9]|$)|",
  "(^|[^a-z0-9])logarithm(ic|ically)?[[:space:]_-]*transform",
  "(ed|ation)?([^a-z0-9]|$)|",
  "(^|[^a-z0-9])log[[:space:]_-]*(base[[:space:]_-]*)?10",
  "([^a-z0-9]|$)|",
  "(^|[^a-z0-9])(natural[[:space:]_-]+log|ln[[:space:]_-]*transform)",
  "([^a-z0-9]|$)|",
  "(^|[^a-z0-9])(rma|gcrma|frma)([^a-z0-9]|$)|",
  "robust multi[- ]?array average"
)

classify_expression_scale <- function(
    expr, context_text = "", authoritative_text = "",
    source_type = "", technology = "unknown",
    candidate_specific_authoritative = FALSE) {
  p <- profile_matrix(expr)
  expr_numeric <- as.matrix(expr)
  suppressWarnings(storage.mode(expr_numeric) <- "numeric")
  context <- tolower(context_text)
  authoritative <- tolower(authoritative_text)
  source_type <- tolower(source_type)
  evidence <- character()
  count_shape <- p$integer_fraction >= 0.999 && p$negative_fraction == 0
  nonnegative <- p$negative_fraction == 0
  complete_finite_nonnegative <- all(is.finite(expr_numeric)) &&
    p$missing_fraction == 0 && nonnegative
  processed_log_shape <- p$q99 <= 50 && p$maximum <= 100
  microarray_linear_shape <- nonnegative && p$q99 > 100 && p$maximum > 1000
  mas5_pattern <- paste0(
    "(^|[^[:alnum:]])mas[[:space:]_.-]*5([.]0)?([^[:alnum:]]|$)|",
    "microarray[[:space:]_.-]*suite[[:space:]_.-]*5([.]0)?"
  )
  mas5_authoritative <- grepl(mas5_pattern, authoritative)
  explicit_log_transformation <- grepl(
    explicit_log_transformation_pattern,
    paste(authoritative, context)
  )
  label_patterns <- list(
    raw_counts = "raw[ _.-]*(gene[ _.-]*)?counts?|featurecounts|htseq",
    tpm = "(^|[^a-z])tpm([^a-z]|$)",
    fpkm_rpkm = "fpkm|rpkm",
    cpm = "(^|[^a-z])cpm([^a-z]|$)",
    vst = "vst|variance stabil",
    rlog = "rlog",
    processed_log = paste0(
      log2_metadata_pattern, "|log[- ]?transform|",
      "logarithm(ic|ically)?[- ]?transform|",
      "(^|[^a-z0-9])(rma|gcrma|frma)([^a-z0-9]|$)|",
      "robust multi[- ]?array average"
    )
  )
  context_hit <- vapply(label_patterns, grepl, logical(1), x = context)
  authoritative_hit <- vapply(label_patterns, grepl, logical(1), x = authoritative)
  declared_scales <- names(which(context_hit | authoritative_hit))
  if (length(declared_scales) > 1L) {
    return(list(
      type = "conflicting_scale_labels",
      confidence = "low",
      evidence = paste(
        "Conflicting scale labels detected:",
        paste(declared_scales, collapse = ", ")
      ),
      profile = p
    ))
  }
  explicit_candidate_count_metric <- isTRUE(
    candidate_specific_authoritative
  ) && grepl(
    paste0(
      "(^|[^a-z0-9])(raw|estimated)[ _.-]*",
      "(gene[ _.-]*|transcript[ _.-]*|isoform[ _.-]*)?counts?",
      "([^a-z0-9]|$)"
    ),
    authoritative, perl = TRUE
  )
  estimated_count_quantifier <- grepl(
    "(^|[^a-z0-9])(salmon|rsem|kallisto)([^a-z0-9]|$)",
    authoritative, perl = TRUE
  )
  estimated_count_conflict <- grepl(
    paste0(
      "(^|[^a-z0-9])(tpm|fpkm|rpkm|cpm)([^a-z0-9]|$)|",
      "normalized[ _.-]*(abundance|expression)|",
      "log([ _.-]*2)?[ _.-]*(transform|scale)|",
      "fold[ _.-]*change|differential[ _.-]*(expression|statistic)|",
      "p[ _.-]*value|q[ _.-]*value|(^|[^a-z0-9])fdr([^a-z0-9]|$)"
    ),
    authoritative, perl = TRUE
  )
  if (explicit_candidate_count_metric && estimated_count_conflict) {
    return(list(
      type = "conflicting_scale_labels",
      confidence = "low",
      evidence = paste0(
        "Candidate-specific count evidence conflicts with normalized, ",
        "transformed, abundance or differential-statistic evidence."
      ),
      profile = p
    ))
  }

  if (source_type == "ncbi_geo_uniform_counts" && count_shape) {
    type <- "rnaseq_raw_counts"; confidence <- "high"
    evidence <- c(evidence, "NCBI uniformly computed counts source", "Matrix is non-negative and integer-like")
  } else if (technology == "microarray" &&
             source_type == "series_matrix" &&
             mas5_authoritative &&
             microarray_linear_shape &&
             !explicit_log_transformation) {
    type <- "microarray_processed_linear_intensity"
    confidence <- "high"
    evidence <- c(
      evidence,
      "Authoritative processing metadata identifies MAS 5.0",
      paste0(
        "Microarray Series Matrix is non-negative with a high dynamic range ",
        "consistent with processed linear intensity"
      )
    )
  } else if ((authoritative_hit["raw_counts"] || context_hit["raw_counts"]) && count_shape) {
    type <- "rnaseq_raw_counts"
    confidence <- if (authoritative_hit["raw_counts"]) "high" else "medium"
    evidence <- c(evidence, "Raw-count label agrees with a non-negative integer-like matrix")
  } else if (technology == "rnaseq" &&
             explicit_candidate_count_metric &&
             estimated_count_quantifier &&
             complete_finite_nonnegative &&
             p$integer_fraction < 0.999) {
    type <- "rnaseq_estimated_counts"
    confidence <- "high"
    evidence <- c(
      evidence,
      "Candidate-specific metadata explicitly identifies count values",
      paste0(
        "Candidate-specific processing identifies transcript quantification ",
        "that can yield fractional count estimates"
      ),
      paste0(
        "Matrix is finite, non-negative and complete with integer fraction ",
        format(p$integer_fraction, digits = 6)
      )
    )
  } else if ((authoritative_hit["tpm"] || context_hit["tpm"]) && nonnegative) {
    type <- "rnaseq_tpm"; confidence <- if (authoritative_hit["tpm"]) "high" else "medium"
    evidence <- c(evidence, "TPM label agrees with a non-negative matrix")
  } else if ((authoritative_hit["fpkm_rpkm"] || context_hit["fpkm_rpkm"]) && nonnegative) {
    type <- "rnaseq_fpkm_rpkm"; confidence <- if (authoritative_hit["fpkm_rpkm"]) "high" else "medium"
    evidence <- c(evidence, "FPKM/RPKM label agrees with a non-negative matrix")
  } else if ((authoritative_hit["cpm"] || context_hit["cpm"]) && nonnegative) {
    type <- "rnaseq_cpm"; confidence <- if (authoritative_hit["cpm"]) "high" else "medium"
    evidence <- c(evidence, "CPM label agrees with a non-negative matrix")
  } else if (authoritative_hit["vst"] || context_hit["vst"]) {
    type <- "rnaseq_vst"; confidence <- if (authoritative_hit["vst"]) "high" else "medium"
    evidence <- c(evidence, "VST label detected; high confidence requires processing metadata")
  } else if (authoritative_hit["rlog"] || context_hit["rlog"]) {
    type <- "rnaseq_rlog"; confidence <- if (authoritative_hit["rlog"]) "high" else "medium"
    evidence <- c(evidence, "rlog label detected; high confidence requires processing metadata")
  } else if ((authoritative_hit["processed_log"] || context_hit["processed_log"]) &&
             processed_log_shape) {
    type <- "processed_log_like"
    confidence <- if (authoritative_hit["processed_log"]) "high" else "medium"
    evidence <- c(evidence, "Processed log-scale label agrees with the reported processing context")
  } else if (p$integer_fraction >= 0.999 && p$negative_fraction == 0 && p$maximum > 50) {
    type <- "count_like_unknown"; confidence <- "low"
    evidence <- c(evidence, "Numeric profile alone is count-like but does not establish raw counts")
  } else if (p$negative_fraction == 0 && p$q99 <= 30 && p$maximum <= 100) {
    type <- "processed_log_like"
    confidence <- if (technology == "microarray" && source_type == "series_matrix") "medium" else "low"
    evidence <- c(evidence, "Numeric range is compatible with processed log-scale expression but is not definitive")
  } else if (p$negative_fraction == 0) {
    type <- "linear_abundance_unknown"; confidence <- "low"
    evidence <- c(evidence, "Matrix is non-negative but its scale is not identifiable")
  } else {
    type <- "transformed_unknown"; confidence <- "low"
    evidence <- c(evidence, "Negative values indicate an unspecified transformed or centered scale")
  }

  list(type = type, confidence = confidence, evidence = evidence, profile = p)
}

assess_quantile_linear_microarray <- function(
    expr, authoritative_text = "", gsm_value_consensus = "",
    source_type = "", technology = "unknown") {
  p <- profile_matrix(expr)
  authoritative <- tolower(authoritative_text %||% "")
  gsm_consensus <- tolower(gsm_value_consensus %||% "")
  source_type <- tolower(source_type %||% "")
  technology <- tolower(technology %||% "unknown")

  primary_quantile <- grepl(
    quantile_normalization_pattern, authoritative
  )
  gsm_quantile <- grepl(
    quantile_normalization_pattern, gsm_consensus
  )
  explicit_log <- grepl(
    explicit_log_transformation_pattern,
    paste(authoritative, gsm_consensus)
  )
  linear_numeric_shape <-
    p$negative_fraction == 0 && p$q99 > 100 && p$maximum > 1000
  supported_context <-
    technology == "microarray" && source_type == "series_matrix"

  status <- if (!supported_context) {
    "unsupported_context"
  } else if (!primary_quantile) {
    "primary_quantile_metadata_missing"
  } else if (!gsm_quantile) {
    "gsm_quantile_consensus_missing"
  } else if (explicit_log) {
    "explicit_log_conflict"
  } else if (!linear_numeric_shape) {
    "numeric_profile_mismatch"
  } else {
    "eligible"
  }

  list(
    eligible = identical(status, "eligible"),
    status = status,
    primary_quantile = primary_quantile,
    gsm_quantile = gsm_quantile,
    explicit_log = explicit_log,
    linear_numeric_shape = linear_numeric_shape,
    supported_context = supported_context,
    profile = p,
    evidence = c(
      if (primary_quantile) {
        "Primary GEO processing metadata identifies quantile normalization"
      },
      if (gsm_quantile) {
        "Complete GSM VALUE-description consensus identifies quantile-normalized values"
      },
      if (linear_numeric_shape) {
        paste0(
          "Series Matrix is non-negative with q99 > 100 and maximum > 1000, ",
          "supporting processed linear intensity"
        )
      },
      if (explicit_log) {
        "Explicit log-transformation evidence conflicts with a linear-intensity decision"
      }
    )
  )
}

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

  for (i in seq_len(nrow(audit))) {
    gsm_id <- audit$geo_accession[i]
    if (is.na(gsm_id) || !grepl("^GSM[0-9]+$", gsm_id)) {
      audit$retrieval_status[i] <- "invalid_accession"
      audit$error_message[i] <- "Mapped sample lacks a valid GSM accession"
      next
    }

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
initial_study_class <- tryCatch(
  classify_study(
    preliminary_geo_object,
    supplementary_names = character(),
    ncbi_counts_available = FALSE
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
selected_candidate_provenance <- NA_character_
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
      ncbi_counts_available = FALSE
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
  if (length(valid) > 1L) {
    screening <- lapply(valid, function(index) {
      tryCatch(
        classify_geo_object_assay_eligibility(gse_objects[[index]]),
        error = function(e) {
          list(
            platform_id =
              geo_platform_id(gse_objects[[index]]) %||% "unknown_GPL",
            status = "unresolved",
            expression_evidence = character(),
            unsupported_evidence = character(),
            technology_hint = "unresolved", microarray_evidence = "",
            rnaseq_evidence = "", technology_conflict = FALSE,
            technology_detail = "Platform-specific expression technology remained unresolved.",
            sample_count = NA_integer_,
            feature_count = NA_integer_,
            detail = paste0(
              "Platform-specific eligibility could not be evaluated: ",
              conditionMessage(e)
            )
          )
        }
      )
    })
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
    if (isTRUE(standardized_counts_available)) {
      log_message(
        "INFO",
        "Multiple Series Matrix platform objects were detected, but they will not be selected ",
        "because the unified NCBI RNA-seq count matrix has higher source priority."
      )
      return(NULL)
    }
    statuses <- vapply(screening, `[[`, character(1), "status")
    eligible <- which(statuses == "eligible_expression")
    unresolved <- which(statuses == "unresolved")
    unsupported <- which(
      statuses == "explicitly_unsupported_nonexpression"
    )
    if (length(eligible) == 1L && !length(unresolved) &&
        length(unsupported) == length(screening) - 1L) {
      selected <- gse_objects[[valid[eligible[[1L]]]]]
      attr(selected, "sop_geo_object_screening") <- screening
      attr(selected, "sop_geo_object_eligibility") <-
        screening[[eligible[[1L]]]]
      log_message(
        "INFO",
        "Selected unique eligible expression platform ",
        screening[[eligible[[1L]]]]$platform_id,
        "; explicitly unsupported non-expression platforms were not ",
        "treated as expression sources."
      )
      return(selected)
    }
    authoritative_metadata_platforms <- unique(toupper(trimws(
      as.character(authoritative_metadata_platforms)
    )))
    authoritative_metadata_platforms <- authoritative_metadata_platforms[
      !is.na(authoritative_metadata_platforms) &
        nzchar(authoritative_metadata_platforms)
    ]
    screening_platforms <- toupper(vapply(
      screening, `[[`, character(1), "platform_id"
    ))
    authoritative_matches <- which(
      screening_platforms %in% authoritative_metadata_platforms
    )
    if (length(authoritative_metadata_platforms) == 1L &&
        length(authoritative_matches) == 1L) {
      selected <- gse_objects[[valid[authoritative_matches[[1L]]]]]
      attr(selected, "sop_geo_object_screening") <- screening
      attr(selected, "sop_geo_object_metadata_only") <- TRUE
      log_message(
        "INFO", "Selected platform ",
        authoritative_metadata_platforms[[1L]],
        " only as Series Matrix supporting metadata because the authoritative ",
        "Series SOFT assay roster assigns every in-scope expression GSM to it; ",
        "its expression payload remains ineligible for RNA-seq routing."
      )
      return(selected)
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
    if (length(unsupported) == length(screening)) stop(ambiguity_message)
    stop(new_scientific_review_condition(ambiguity_message))
  }
  gse_objects[[valid[1]]]
}

build_series_matrix_screening_source_decisions <- function(
    screening, selected_platform_id, selected_object_type,
    selected_assay_name) {
  if (is.null(screening) || !length(screening)) {
    return(data.frame(
      priority = integer(), source = character(), available = logical(),
      attempted = logical(), status = character(), selected = logical(),
      detail = character(), stringsAsFactors = FALSE
    ))
  }
  rows <- lapply(screening, function(result) {
    selected <- identical(result$platform_id, selected_platform_id) &&
      identical(result$status, "eligible_expression")
    status <- if (selected) {
      "accepted"
    } else if (identical(
      result$status, "explicitly_unsupported_nonexpression"
    )) {
      "excluded_unsupported_assay"
    } else {
      stop(
        "Successful Series Matrix routing retained an unresolved platform: ",
        result$platform_id
      )
    }
    detail <- if (selected) {
      paste0(
        "Selected as the eligible expression platform; object=",
        selected_object_type,
        ", assay=", selected_assay_name,
        "; platform=", result$platform_id,
        "; eligibility=eligible_expression; technology_hint=",
        result$technology_hint, "; ", result$detail
      )
    } else {
      paste0(
        "platform=", result$platform_id,
        "; eligibility=explicitly_unsupported_nonexpression; ",
        result$detail
      )
    }
    data.frame(
      priority = 1L,
      source = "GEO Series Matrix",
      available = TRUE,
      attempted = TRUE,
      status = status,
      selected = selected,
      detail = detail,
      stringsAsFactors = FALSE
    )
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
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
study_class <- classify_study(
  primary_geo_object,
  supp_names,
  ncbi_counts_available = ncbi_probe$available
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
metadata_identity_field_columns <- function(metadata) {
  if (is.null(metadata) || !ncol(metadata)) return(character())
  normalized <- normalize_name(colnames(metadata))
  eligible <- grepl(
    paste0(
      "^(batch|sample|source|run|experiment|library|sequencing)",
      "(name|id|accession)?(ch[0-9]+)?$"
    ),
    normalized, perl = TRUE
  ) | normalized %in% "description"
  canonical <- normalized %in% c(
    "geoaccession", "gsm", "title", "sampletitle"
  )
  colnames(metadata)[eligible & !canonical]
}

audit_metadata_field_bijections <- function(expr_names, metadata) {
  candidate_fields <- metadata_identity_field_columns(metadata)
  if (!length(candidate_fields)) {
    return(data.frame(
      identity_method = character(), projection = character(),
      metadata_field = character(), metadata_rows = integer(),
      complete_values = logical(), unique_values = logical(),
      exact_expression_matches = integer(), complete_exact_bijection = logical(),
      mapping_signature = character(), conflict = logical(),
      decision = character(),
      stringsAsFactors = FALSE
    ))
  }

  rows <- lapply(candidate_fields, function(field) {
    values <- safe_character(metadata[[field]])
    complete_values <- length(values) == nrow(metadata) && !anyNA(values)
    unique_values <- complete_values && !anyDuplicated(values)
    expression_match_counts <- if (complete_values) {
      vapply(values, function(value) sum(expr_names == value), integer(1))
    } else {
      integer()
    }
    expression_indices <- if (complete_values) match(values, expr_names) else integer()
    complete_bijection <- unique_values &&
      length(expr_names) == nrow(metadata) &&
      !anyDuplicated(expr_names) &&
      length(expression_indices) == nrow(metadata) &&
      !anyNA(expression_indices) &&
      all(expression_match_counts == 1L) &&
      !anyDuplicated(expression_indices)
    data.frame(
      identity_method = "exact_metadata_field_bijection",
      projection = "none",
      metadata_field = field,
      metadata_rows = nrow(metadata),
      complete_values = complete_values,
      unique_values = unique_values,
      exact_expression_matches = if (complete_values) {
        sum(expression_match_counts == 1L)
      } else {
        0L
      },
      complete_exact_bijection = complete_bijection,
      mapping_signature = if (complete_bijection) {
        paste(expression_indices, collapse = ",")
      } else {
        NA_character_
      },
      conflict = FALSE,
      decision = if (complete_bijection) "eligible" else "rejected",
      stringsAsFactors = FALSE
    )
  })
  do.call(rbind, rows)
}

project_metadata_title_prefix <- function(metadata) {
  title_col <- find_column(
    metadata, c("title", "sample_title", "sampletitle")
  )
  if (is.na(title_col)) {
    return(list(
      available = FALSE, title_field = NA_character_,
      values = character(), reason = "title field unavailable"
    ))
  }
  titles <- safe_character(metadata[[title_col]])
  complete <- length(titles) == nrow(metadata) && !anyNA(titles)
  pieces <- if (complete) {
    strsplit(titles, ": ", fixed = TRUE)
  } else {
    list()
  }
  exact_delimiter <- complete &&
    length(pieces) == nrow(metadata) &&
    all(lengths(pieces) == 2L)
  prefixes <- if (exact_delimiter) {
    vapply(pieces, `[[`, character(1), 1L)
  } else {
    character()
  }
  suffixes <- if (exact_delimiter) {
    vapply(pieces, `[[`, character(1), 2L)
  } else {
    character()
  }
  nonempty <- exact_delimiter &&
    all(nzchar(trimws(prefixes))) &&
    all(nzchar(trimws(suffixes)))
  list(
    available = isTRUE(nonempty),
    title_field = title_col,
    values = if (isTRUE(nonempty)) prefixes else character(),
    reason = if (!complete) {
      "title values are incomplete"
    } else if (!exact_delimiter) {
      "each title must contain exactly one literal ': ' delimiter"
    } else if (!nonempty) {
      "title prefix and suffix must both be non-empty"
    } else {
      "strict title-prefix projection available"
    }
  )
}

audit_metadata_title_prefix_bijection <- function(expr_names, metadata) {
  projection <- project_metadata_title_prefix(metadata)
  if (is.na(projection$title_field)) {
    return(audit_metadata_field_bijections(expr_names, metadata)[0, ])
  }
  values <- projection$values
  complete_values <- isTRUE(projection$available) &&
    length(values) == nrow(metadata)
  unique_values <- complete_values && !anyDuplicated(values)
  expression_match_counts <- if (complete_values) {
    vapply(values, function(value) sum(expr_names == value), integer(1))
  } else {
    integer()
  }
  expression_indices <- if (complete_values) {
    match(values, expr_names)
  } else {
    integer()
  }
  complete_bijection <- unique_values &&
    length(expr_names) == nrow(metadata) &&
    !anyDuplicated(expr_names) &&
    length(expression_indices) == nrow(metadata) &&
    !anyNA(expression_indices) &&
    all(expression_match_counts == 1L) &&
    !anyDuplicated(expression_indices)
  data.frame(
    identity_method = "exact_metadata_title_prefix_bijection",
    projection = "metadata_title_prefix_before_colon_space",
    metadata_field = projection$title_field,
    metadata_rows = nrow(metadata),
    complete_values = complete_values,
    unique_values = unique_values,
    exact_expression_matches = if (complete_values) {
      sum(expression_match_counts == 1L)
    } else {
      0L
    },
    complete_exact_bijection = complete_bijection,
    mapping_signature = if (complete_bijection) {
      paste(expression_indices, collapse = ",")
    } else {
      NA_character_
    },
    conflict = FALSE,
    decision = if (complete_bijection) {
      "eligible"
    } else {
      paste0("rejected: ", projection$reason)
    },
    stringsAsFactors = FALSE
  )
}

# Build an exact, auditable mapping between expression-column names and GEO
# metadata. Canonical GEO identifiers/titles are tried first. A characteristic
# or alias field is never mixed row-by-row with another field: one single field
# must independently map every metadata row to exactly one expression column.
build_sample_mapping <- function(expr_names, metadata,
                                 validated_scale_id = NA_character_,
                                 source_scale_ids = validated_scale_id) {
  if (is.null(metadata) || !nrow(metadata)) {
    out <- data.frame(
      expression_column = expr_names,
      geo_accession = NA_character_,
      sample_title = NA_character_,
      match_method = "metadata_unavailable",
      match_field = NA_character_,
      metadata_row = NA_integer_,
      stringsAsFactors = FALSE
    )
    attr(out, "metadata_field_audit") <- data.frame()
    attr(out, "metadata_field_mapping_status") <- "metadata_unavailable"
    attr(out, "metadata_field_used") <- NA_character_
    attr(out, "metadata_projection_used") <- NA_character_
    attr(out, "identity_projection_candidates") <- data.frame()
    attr(out, "identity_equivalent_alternatives") <- data.frame()
    attr(out, "identity_projection_mapping") <- data.frame()
    return(out)
  }

  gsm_col <- find_column(metadata, c("geo_accession", "geoaccession", "gsm"))
  title_col <- find_column(metadata, c("title", "sample_title", "sampletitle"))
  metadata_rownames <- safe_character(rownames(metadata))
  informative_rownames <- !identical(
    metadata_rownames, as.character(seq_len(nrow(metadata)))
  )
  gsm <- if (!is.na(gsm_col)) toupper(safe_character(metadata[[gsm_col]])) else toupper(rownames(metadata))
  valid_gsm <- !is.na(gsm) & grepl("^GSM[0-9]+$", gsm)
  gsm[!valid_gsm] <- NA_character_
  title <- if (!is.na(title_col)) safe_character(metadata[[title_col]]) else rep(NA_character_, nrow(metadata))
  if (is.null(gsm)) gsm <- rep(NA_character_, nrow(metadata))

  out <- data.frame(
    expression_column = expr_names,
    geo_accession = NA_character_,
    sample_title = NA_character_,
    match_method = "unmatched",
    match_field = NA_character_,
    metadata_row = NA_integer_,
    stringsAsFactors = FALSE
  )

  for (i in seq_along(expr_names)) {
    nm <- expr_names[i]
    extracted <- extract_gsm(nm)
    hits <- integer()
    method <- NA_character_
    field <- NA_character_

    if (!is.na(extracted)) {
      hits <- which(gsm == extracted)
      method <- "GSM_in_column_name"
      field <- "geo_accession"
    }
    if (!length(hits)) {
      hits <- which(normalize_name(gsm) == normalize_name(nm))
      method <- "exact_GSM"
      field <- "geo_accession"
    }
    if (!length(hits) && informative_rownames) {
      hits <- which(normalize_name(metadata_rownames) == normalize_name(nm))
      method <- "exact_metadata_rowname"
      field <- "rownames(metadata)"
    }
    if (!length(hits) && any(!is.na(title))) {
      hits <- which(normalize_name(title) == normalize_name(nm))
      method <- "exact_title"
      field <- title_col %||% "title"
    }

    if (length(hits) == 1L) {
      out$geo_accession[i] <- gsm[hits]
      out$sample_title[i] <- title[hits]
      out$match_method[i] <- method
      out$match_field[i] <- field
      out$metadata_row[i] <- hits
    } else if (length(hits) > 1L) {
      out$match_method[i] <- "ambiguous"
    }
  }

  canonical_complete <- nrow(out) == nrow(metadata) &&
    !anyNA(out$metadata_row) && !anyDuplicated(out$metadata_row) &&
    setequal(out$metadata_row, seq_len(nrow(metadata)))
  field_audit <- audit_metadata_field_bijections(expr_names, metadata)
  prefix_audit <- audit_metadata_title_prefix_bijection(expr_names, metadata)
  mapping_audit <- rbind(field_audit, prefix_audit)
  eligible <- which(mapping_audit$complete_exact_bijection)
  eligible_signatures <- unique(mapping_audit$mapping_signature[eligible])
  canonical_signature <- if (canonical_complete) {
    paste(match(seq_len(nrow(metadata)), out$metadata_row), collapse = ",")
  } else {
    NA_character_
  }

  if (canonical_complete &&
      (!length(eligible_signatures) ||
       all(eligible_signatures == canonical_signature))) {
    if (length(eligible)) {
      mapping_audit$decision[eligible] <- "eligible_equivalent_to_canonical"
    }
    mapping_status <- "canonical_mapping_complete"
    field_used <- NA_character_
    projection_used <- NA_character_
  } else if (canonical_complete) {
    mapping_audit$conflict[eligible] <- TRUE
    mapping_audit$decision[eligible] <-
      "conflicting_complete_bijection_rejected"
    out$geo_accession <- NA_character_
    out$sample_title <- NA_character_
    out$match_method <- "identity_conflict"
    out$match_field <- NA_character_
    out$metadata_row <- NA_integer_
    mapping_status <- "conflicting_complete_identity_mappings_rejected"
    field_used <- NA_character_
    projection_used <- NA_character_
  } else if (length(eligible) && length(eligible_signatures) == 1L) {
    chosen <- eligible[1]
    chosen_field <- mapping_audit$metadata_field[chosen]
    chosen_method <- mapping_audit$identity_method[chosen]
    chosen_projection <- mapping_audit$projection[chosen]
    values <- if (
      identical(
        chosen_projection,
        "metadata_title_prefix_before_colon_space"
      )
    ) {
      project_metadata_title_prefix(metadata)$values
    } else {
      safe_character(metadata[[chosen_field]])
    }
    expression_indices <- match(values, expr_names)

    # Discard every partial canonical match. The fallback result comes from one
    # field only, which prevents mixed-identity mappings from passing validation.
    out$geo_accession <- NA_character_
    out$sample_title <- NA_character_
    out$match_method <- "unmatched"
    out$match_field <- NA_character_
    out$metadata_row <- NA_integer_
    out$geo_accession[expression_indices] <- gsm
    out$sample_title[expression_indices] <- title
    out$match_method[expression_indices] <- chosen_method
    out$match_field[expression_indices] <- chosen_field
    out$metadata_row[expression_indices] <- seq_len(nrow(metadata))
    mapping_audit$decision[eligible] <- "eligible_equivalent"
    mapping_audit$decision[chosen] <- "accepted"
    mapping_status <- if (length(eligible) == 1L) {
      chosen_method
    } else {
      "exact_identity_bijection_equivalent_methods"
    }
    field_used <- chosen_field
    projection_used <- if (identical(chosen_projection, "none")) {
      NA_character_
    } else {
      chosen_projection
    }
  } else {
    if (length(eligible)) {
      mapping_audit$conflict[eligible] <- TRUE
      mapping_audit$decision[eligible] <-
        "conflicting_complete_bijection_rejected"
      mapping_status <- "conflicting_exact_identity_mappings_rejected"
    } else {
      mapping_status <- "no_exact_identity_bijection"
    }
    field_used <- NA_character_
    projection_used <- NA_character_
  }

  scale_ids <- tolower(trimws(as.character(source_scale_ids)))
  validated_scale <- tolower(trimws(as.character(validated_scale_id)))
  affix_scale_valid <- length(validated_scale) == 1L &&
    !is.na(validated_scale) && nzchar(validated_scale) &&
    !is.na(stage1_affix_scale_token(validated_scale)) &&
    length(scale_ids) >= 1L && !anyNA(scale_ids) && all(nzchar(scale_ids)) &&
    length(unique(scale_ids)) == 1L &&
    identical(unique(scale_ids), validated_scale)
  projection_candidates <- data.frame()
  equivalent_alternatives <- data.frame()
  projection_mapping <- data.frame()
  if (affix_scale_valid && !is.na(gsm_col)) {
    authoritative_fields <- unique(c(
      gsm_col, title_col, metadata_identity_field_columns(metadata)
    ))
    authoritative_fields <- authoritative_fields[
      !is.na(authoritative_fields) & nzchar(authoritative_fields)
    ]
    affix_metadata <- metadata[, authoritative_fields, drop = FALSE]
    affix_result <- tryCatch(
      stage1_map_sample_headers(
        expr_names, affix_metadata,
        validated_scale_id = validated_scale,
        source_scale_ids = scale_ids
      ),
      sop_geo_scientific_review_stop = identity
    )
    if (inherits(affix_result, "sop_geo_scientific_review_stop")) {
      if (identical(
        affix_result$reason_code,
        "CONFLICTING_CANONICAL_GSM_BIJECTIONS"
      )) {
        stop(affix_result)
      }
    } else {
      projection_candidates <- attr(
        affix_result, "identity_projection_candidates"
      ) %||% data.frame()
      equivalent_alternatives <- attr(
        affix_result, "identity_equivalent_alternatives"
      ) %||% data.frame()
      uses_affix <- any(
        affix_result$identity_method ==
          "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION"
      )
      affix_complete <- nrow(affix_result) == nrow(metadata) &&
        !anyNA(affix_result$gsm) && !anyDuplicated(affix_result$gsm) &&
        setequal(affix_result$gsm, gsm)
      if (uses_affix && affix_complete) {
        metadata_rows <- match(affix_result$gsm, gsm)
        out$geo_accession <- affix_result$gsm
        out$sample_title <- title[metadata_rows]
        out$match_method <- affix_result$identity_method
        out$match_field <- affix_result$identity_field
        out$metadata_row <- metadata_rows
        mapping_status <- "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION"
        field_used <- unique(affix_result$identity_field[
          affix_result$identity_method ==
            "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION"
        ])[[1L]]
        projection_used <- "global_exact_boundary_affix_bijection"
        projection_mapping <- affix_result
      }
    }
  }
  attr(out, "metadata_field_audit") <- mapping_audit
  attr(out, "metadata_field_mapping_status") <- mapping_status
  attr(out, "metadata_field_used") <- field_used
  attr(out, "metadata_projection_used") <- projection_used
  attr(out, "identity_projection_candidates") <- projection_candidates
  attr(out, "identity_equivalent_alternatives") <- equivalent_alternatives
  attr(out, "identity_projection_mapping") <- projection_mapping
  out
}

validate_sample_bijection <- function(mapping, metadata, context = "expression matrix") {
  reasons <- character()
  if (is.null(metadata) || !nrow(metadata)) {
    return(list(valid = FALSE, reasons = "sample metadata are unavailable"))
  }
  if (nrow(mapping) != nrow(metadata)) {
    reasons <- c(
      reasons,
      paste0(
        nrow(mapping), " expression columns versus ", nrow(metadata),
        " metadata rows"
      )
    )
  }
  if (any(is.na(mapping$metadata_row))) {
    reasons <- c(reasons, "one or more expression columns are unmatched or ambiguous")
  }
  mapped_rows <- mapping$metadata_row[!is.na(mapping$metadata_row)]
  if (anyDuplicated(mapped_rows)) {
    reasons <- c(reasons, "multiple expression columns map to the same metadata row")
  }
  missing_rows <- setdiff(seq_len(nrow(metadata)), mapped_rows)
  if (length(missing_rows)) {
    reasons <- c(
      reasons,
      paste0(length(missing_rows), " metadata row(s) have no expression column")
    )
  }
  if (!length(reasons) && !setequal(mapped_rows, seq_len(nrow(metadata)))) {
    reasons <- c(reasons, "mapped metadata rows do not form a complete set")
  }
  list(
    valid = !length(reasons),
    reasons = unique(reasons),
    context = context,
    n_expression_columns = nrow(mapping),
    n_metadata_rows = nrow(metadata),
    n_matched = length(mapped_rows),
    n_unique_metadata_rows = length(unique(mapped_rows)),
    n_missing_metadata_rows = length(missing_rows)
  )
}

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
  valid_geo <- !is.na(geo_accessions) & grepl("^GSM[0-9]+$", geo_accessions)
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
    validated_scale_id = NA_character_, source_scale_ids = character()) {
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
    mapping <- build_sample_mapping(
      colnames(df)[available_idx], metadata,
      validated_scale_id = validated_scale_id,
      source_scale_ids = source_scale_ids
    )
    mapped <- which(!is.na(mapping$metadata_row))
    if (!length(mapped)) {
      title_projection <- project_metadata_title_prefix(metadata)
      projected_values <- title_projection$values
      projected_indices <- if (
        isTRUE(title_projection$available) &&
        !anyDuplicated(projected_values)
      ) {
        match(projected_values, colnames(df)[available_idx])
      } else {
        integer()
      }
      if (length(projected_indices) == nrow(metadata) &&
          !anyNA(projected_indices) &&
          !anyDuplicated(projected_indices)) {
        mapped_idx <- available_idx[projected_indices]
        if (any(numeric_fraction[mapped_idx] < 0.95)) {
          bad <- colnames(df)[mapped_idx][numeric_fraction[mapped_idx] < 0.95]
          stop(
            "Title-prefix-mapped sample column(s) are not predominantly numeric: ",
            paste(bad, collapse = ", ")
          )
        }
        return(mapped_idx)
      }
    }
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
  expr_cols <- identify_expression_columns(
    df, metadata, excluded_columns,
    validated_scale_id = validated_scale_id,
    source_scale_ids = source_scale_ids
  )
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

  non_expr <- setdiff(seq_len(ncol(df)), expr_cols)
  if (is.na(id_col) && length(non_expr)) id_col <- colnames(df)[non_expr[1]]
  if (is.na(id_col)) stop("Could not identify a feature-ID column.")

  feature_id <- safe_character(df[[id_col]])
  if (anyNA(feature_id) || any(!nzchar(feature_id))) {
    stop("Feature-ID column contains missing or empty identifiers.")
  }

  expr <- as.matrix(df[, expr_cols, drop = FALSE])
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

  list(expr = expr, annotation = annotation, source_table = df,
       id_column = id_col, symbol_column = symbol_col)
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

validate_supplementary_candidate <- function(
    path, metadata, authoritative_text = "",
    candidate_specific_authoritative = FALSE,
    candidate_evidence_detail = "") {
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
  scale <- classify_expression_scale(
    expr_candidate,
    context_text = paste(file_name, colnames(expr_candidate), collapse = " "),
    authoritative_text = authoritative_text,
    source_type = "supplementary_candidate",
    technology = "rnaseq",
    candidate_specific_authoritative = candidate_specific_authoritative
  )
  validated_scale_id <- if (identical(scale$confidence, "high")) {
    tryCatch(
      stage1_controlled_scale(scale$type, authoritative_text)$scale_id,
      sop_geo_scientific_review_stop = function(e) NA_character_
    )
  } else {
    NA_character_
  }
  mapping <- build_sample_mapping(
    colnames(expr_candidate), metadata,
    validated_scale_id = validated_scale_id,
    source_scale_ids = validated_scale_id
  )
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
  bijection <- validate_sample_bijection(
    mapping, metadata, context = paste0("supplementary candidate ", file_name)
  )

  reasons <- character()
  if (nrow(expr_candidate) < 10L) reasons <- c(reasons, "fewer than 10 expression features")
  if (ncol(expr_candidate) < 2L) reasons <- c(reasons, "fewer than two sample columns")
  if (any(!is.finite(expr_candidate))) reasons <- c(reasons, "non-finite or missing expression values")
  if (!isTRUE(bijection$valid)) reasons <- c(reasons, bijection$reasons)
  if (scale$confidence == "low") reasons <- c(reasons, "expression scale has low confidence")
  if (scale$type %in% c("rnaseq_tpm", "rnaseq_fpkm_rpkm", "rnaseq_cpm") &&
      any(expr_candidate < 0)) {
    reasons <- c(reasons, "negative values conflict with the declared abundance scale")
  }

  is_valid <- !length(reasons)
  list(
    valid = is_valid,
    parsed = if (is_valid) parsed else NULL,
    mapping = mapping,
    scale = scale,
    validated_scale_id = validated_scale_id,
    identity_projection_mapping = identity_projection_mapping,
    identity_projection_candidates = identity_projection_candidates,
    identity_equivalent_alternatives = identity_equivalent_alternatives,
    mapping_audit = mapping_audit,
    report = data.frame(
      file_name = file_name,
      validation_status = if (is_valid) "accepted" else "rejected",
      reason = if (is_valid) "all automatic-selection checks passed" else paste(unique(reasons), collapse = " | "),
      n_features = nrow(expr_candidate),
      n_samples = ncol(expr_candidate),
      matched_samples = sum(matched),
      unique_metadata_rows = n_unique_rows,
      expression_scale = scale$type,
      scale_confidence = scale$confidence,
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
source_decision_rows <- list()
supplementary_metadata_field_audit_path <- NA_character_
supplementary_ranking_path <- NA_character_

record_source_decision <- function(priority, source, available, attempted,
                                   status, selected, detail) {
  source_decision_rows[[length(source_decision_rows) + 1L]] <<- data.frame(
    priority = priority,
    source = source,
    available = as.character(available),
    attempted = as.character(attempted),
    status = status,
    selected = as.character(selected),
    detail = detail,
    inventory_source = "Series_SOFT",
    supplementary_candidate_count =
      as.integer(series_soft$header$candidate_count),
    inventory_status = series_soft$header$inventory_status,
    selected_candidate_provenance = selected_candidate_provenance,
    stringsAsFactors = FALSE
  )
}

write_source_decision_report <- function() {
  if (!length(source_decision_rows)) return(invisible(NULL))
  report <- do.call(rbind, source_decision_rows)
  rownames(report) <- NULL
  write_tsv(
    report,
    evidence_paths$source_decision
  )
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
    assay_name = payload$assay_name
  )
  screening_decisions <- build_series_matrix_screening_source_decisions(
    attr(
      primary_geo_object, "sop_geo_object_screening", exact = TRUE
    ),
    selected_platform_id = payload$platform_id,
    selected_object_type = payload$object_type,
    selected_assay_name = payload$assay_name
  )
  if (nrow(screening_decisions)) {
    for (i in seq_len(nrow(screening_decisions))) {
      decision <- screening_decisions[i, , drop = FALSE]
      record_source_decision(
        decision$priority[[1L]], decision$source[[1L]],
        decision$available[[1L]], decision$attempted[[1L]],
        decision$status[[1L]], decision$selected[[1L]],
        decision$detail[[1L]]
      )
    }
  } else {
    record_source_decision(
      1L, "GEO Series Matrix", TRUE, TRUE, "accepted", TRUE,
      paste0("Selected for microarray; object=", payload$object_type,
             ", assay=", payload$assay_name)
    )
  }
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
          roster_error <- simpleError(paste0(
            "Series SOFT GSM assay classification did not establish one ",
            "complete conflict-free eligible expression roster: ",
            roster_summary_detail, "."
          ))
        } else {
          expected_gsm <- assay_roster_result$eligible_expression_roster
          eligible_series_metadata <-
            subset_series_soft_metadata_by_roster(
              series_soft_metadata_result$metadata, expected_gsm
            )
          stage1_expression_units <- stage1_partition_soft_metadata(
            gse_id, expected_gsm$canonical, eligible_series_metadata
          )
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
  } else if (ncbi_probe$available) {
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
      record_source_decision(
        1L, "NCBI uniformly computed raw counts", TRUE, TRUE,
        ncbi_result$status, FALSE, ncbi_result$detail
      )
      log_message(
        "WARNING", ncbi_result$detail,
        " Continuing to independently validate route 2."
      )
    }
  } else {
    record_source_decision(
      1L, "NCBI uniformly computed raw counts", FALSE, FALSE,
      ncbi_probe$status, FALSE,
      paste0(
        "Validated link gate did not establish exactly one NCBI raw-count/annotation pair; ",
        "GEOquery advisory=", ncbi_probe$advisory,
        ", raw_count_urls=", ncbi_probe$raw_count_url_count,
        ", annotation_urls=", ncbi_probe$annotation_url_count,
        "; ", roster_summary_detail
      )
    )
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
    ncbi_mapping <- build_sample_mapping(
      colnames(ncbi_payload$expr), ncbi_payload$metadata
    )
    ncbi_bijection <- validate_sample_bijection(
      ncbi_mapping, ncbi_payload$metadata,
      context = "NCBI uniformly computed counts"
    )
    ncbi_scale <- classify_expression_scale(
      ncbi_payload$expr,
      authoritative_text = "NCBI raw counts generated with featureCounts",
      source_type = "ncbi_geo_uniform_counts",
      technology = "rnaseq"
    )
    ncbi_reasons <- character()
    if (nrow(ncbi_payload$expr) < 10L) {
      ncbi_reasons <- c(ncbi_reasons, "fewer than 10 features")
    }
    if (ncol(ncbi_payload$expr) < 2L) {
      ncbi_reasons <- c(ncbi_reasons, "fewer than two samples")
    }
    if (any(!is.finite(ncbi_payload$expr))) {
      ncbi_reasons <- c(ncbi_reasons, "non-finite count values")
    }
    if (ncbi_scale$type != "rnaseq_raw_counts" ||
        ncbi_scale$confidence != "high") {
      ncbi_reasons <- c(
        ncbi_reasons, "matrix is not validated high-confidence raw counts"
      )
    }
    if (!isTRUE(ncbi_bijection$valid)) {
      ncbi_reasons <- c(ncbi_reasons, ncbi_bijection$reasons)
    }
    if (length(ncbi_reasons)) {
      return(make_route_result(
        "blocked", "validation_failed",
        paste(unique(ncbi_reasons), collapse = " | "),
        ncbi_object = gate_result$ncbi_object,
        ncbi_payload = ncbi_payload,
        coverage_audits = gate_result$coverage_audits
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
    record_source_decision(
      1L, "NCBI uniformly computed raw counts", TRUE, TRUE,
      "accepted", TRUE,
      paste0(
        "Validated eligible-expression Series coverage and internal sample ",
        "bijection; ", roster_summary_detail,
        "; NCBI eligible coverage=",
        gate_result$coverage_audits[[2L]]$summary$n_matched, "/",
        gate_result$coverage_audits[[2L]]$summary$n_expected,
        "; object=", ncbi_payload$object_type,
        ", assay=", ncbi_payload$assay_name
      )
    )
    record_source_decision(
      2L, "Author supplementary expression table", length(supp_names) > 0L,
      FALSE, "not_needed", FALSE,
      "A higher-priority standardized NCBI count source was accepted"
    )
    record_source_decision(
      3L, "GEO Series Matrix", !is.null(primary_geo_object), FALSE,
      "not_needed", FALSE,
      "A higher-priority standardized NCBI count source was accepted"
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
      study_class = accepted_study_class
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
      record_source_decision(
        2L, "Author supplementary expression table", length(supp_names) > 0L,
        FALSE, "not_attempted", FALSE,
        paste0(supplementary_metadata_source, " sample metadata are unavailable")
      )
      return(make_route_result(
        "blocked", "metadata_unavailable",
        "RNA-seq supplementary tables cannot be validated without GEO sample metadata."
      ))
    }

    candidate_names <- if (nrow(ranked)) {
      ranked$file_name[ranked$supported_tabular]
    } else character()
    if (length(candidate_names) > MAX_SUPPLEMENTARY_CANDIDATES) {
      record_source_decision(
        2L, "Author supplementary expression table", TRUE, FALSE,
        "manual_review_required", FALSE,
        paste0(length(candidate_names), " candidates exceed validation limit")
      )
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
                candidate_evidence_detail = candidate_evidence$detail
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
        selected_names[[unit_index]] <- selection$selected_candidate
        selected <- unit_candidate_results[[unit_index]][[
          selection$selected_candidate
        ]]
        selected$duplicate_source_names <- selection$all_valid_candidates
        selected_units[[unit_index]] <- selected
      }
      unit_scale_ids <- vapply(
        selected_units,
        function(result) as.character(result$validated_scale_id %||% NA_character_),
        character(1)
      )
      if (anyNA(unit_scale_ids) || any(!nzchar(unit_scale_ids)) ||
          length(unique(unit_scale_ids)) != 1L) {
        return(make_route_result(
          "blocked", "scale_unresolved",
          "All sources participating in the GSE-wide identity projection must have one independently validated scale."
        ))
      }
      global_headers <- unlist(lapply(
        selected_units, function(result) colnames(result$parsed$expr)
      ), use.names = FALSE)
      global_projection <- stage1_map_sample_headers(
        global_headers, supplementary_metadata,
        validated_scale_id = unique(unit_scale_ids)[[1L]],
        source_scale_ids = unit_scale_ids
      )
      if (nrow(global_projection) != length(global_headers) ||
          anyNA(global_projection$gsm) || anyDuplicated(global_projection$gsm) ||
          !setequal(global_projection$gsm, expected_gsm$canonical) ||
          !all(global_projection$identity_method ==
            "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION")) {
        stage1_stop_review(
          "CANONICAL_GSM_BIJECTION_UNRESOLVED",
          paste0(
            "Selected per-unit sources do not establish one GSE-wide exact ",
            "boundary-affix bijection over the full in-scope roster."
          )
        )
      }
      global_candidates <- attr(
        global_projection, "identity_projection_candidates"
      ) %||% data.frame()
      global_equivalents <- attr(
        global_projection, "identity_equivalent_alternatives"
      ) %||% data.frame()
      projection_offset <- 0L
      for (unit_index in seq_along(selected_units)) {
        unit_column_count <- ncol(selected_units[[unit_index]]$parsed$expr)
        projection_rows <- projection_offset + seq_len(unit_column_count)
        unit_projection <- global_projection[projection_rows, , drop = FALSE]
        local_gsm <- selected_units[[unit_index]]$mapping$geo_accession
        if (!identical(unit_projection$gsm, local_gsm) ||
            !setequal(
              unit_projection$gsm,
              stage1_expression_units[[unit_index]]$gsm_roster
            )) {
          stage1_stop_review(
            "CONFLICTING_CANONICAL_GSM_BIJECTIONS",
            paste0(
              "A per-unit identity result conflicts with the selected ",
              "GSE-wide boundary-affix bijection."
            )
          )
        }
        selected_units[[unit_index]]$identity_projection_mapping <-
          unit_projection
        selected_units[[unit_index]]$identity_projection_candidates <-
          global_candidates
        selected_units[[unit_index]]$identity_equivalent_alternatives <-
          global_equivalents
        projection_offset <- projection_offset + unit_column_count
      }
      write_supplementary_inventory_report(unique(selected_names))
      selected_candidate_provenance <<- paste(
        supp_inventory$provenance[
          match(unique(selected_names), supp_inventory$file_name)
        ],
        collapse = " | "
      )
      record_source_decision(
        2L, "Author supplementary expression tables", TRUE, TRUE,
        "accepted_per_unit", TRUE,
        paste0(
          "Each of ", length(selected_units),
          " expression units has one complete validated PR-03 source; selected=",
          paste(selected_names, collapse = ","),
          "; filename ranking was inspection order only"
        )
      )
      record_source_decision(
        3L, "GEO Series Matrix", !is.null(series_payload), FALSE,
        "RNASEQ_SERIES_MATRIX_FORBIDDEN", FALSE,
        "RNA-seq Series Matrix expression is forbidden; metadata remains supporting evidence only."
      )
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
          record_source_decision(
            2L, "Author supplementary expression table", TRUE, TRUE,
            "EXTERNAL_ACCESS_FAILURE", FALSE, detail
          )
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
            candidate_evidence_detail = candidate_evidence$detail
          )
          candidate_results[[candidate]]$report$candidate_evidence_status <-
            candidate_evidence$status
          candidate_results[[candidate]]$report$candidate_evidence_role <-
            candidate_evidence$role
          candidate_results[[candidate]]$report$metadata_roster_source <-
            supplementary_metadata_source
          if (isTRUE(candidate_results[[candidate]]$valid) &&
              isTRUE(supplementary_requires_eligible_roster)) {
            candidate_mapping <- build_sample_mapping(
              colnames(candidate_results[[candidate]]$parsed$expr),
              supplementary_metadata
            )
            candidate_coverage <- audit_mapped_expected_sample_coverage(
              expected_gsm, candidate_mapping,
              gate = "route2_supplementary_matrix"
            )
            candidate_coverage$detail <- paste0(
              "Candidate=", candidate,
              "; metadata_roster_source=", supplementary_metadata_source
            )
            candidate_results[[candidate]]$coverage_audit <-
              candidate_coverage
            candidate_results[[candidate]]$report$authoritative_coverage_status <-
              candidate_coverage$summary$status
            candidate_results[[candidate]]$report$authoritative_expected_samples <-
              candidate_coverage$summary$n_expected
            candidate_results[[candidate]]$report$authoritative_observed_samples <-
              candidate_coverage$summary$n_observed
            candidate_results[[candidate]]$report$authoritative_matched_samples <-
              candidate_coverage$summary$n_matched
            if (!isTRUE(candidate_coverage$valid)) {
              candidate_results[[candidate]]$valid <- FALSE
              candidate_results[[candidate]]$parsed <- NULL
              candidate_results[[candidate]]$report$validation_status <-
                "rejected"
              candidate_results[[candidate]]$report$reason <- paste0(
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
            }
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
      record_source_decision(
        2L, "Author supplementary expression table", TRUE, TRUE,
        "ambiguous", FALSE,
        paste("Multiple validated candidates:", paste(valid_candidates, collapse = ", "))
      )
      return(make_route_result(
        "blocked", "ambiguous",
        paste0(
          "Multiple supplementary expression matrices passed validation: ",
          paste(valid_candidates, collapse = ", "),
          ". This pipeline will not guess which biological scale should be primary."
        )
      ))
    } else if (identical(candidate_selection$status, "accepted")) {
      candidate <- candidate_selection$selected_candidate
      parsed <- candidate_results[[candidate]]$parsed
      selected_candidate_provenance <<- supp_inventory$provenance[
        match(candidate, supp_inventory$file_name)
      ][[1L]]
      write_supplementary_inventory_report(candidate)
      record_source_decision(
        2L, "Author supplementary expression table", TRUE, TRUE,
        "accepted", TRUE,
        paste0(
          "Unique scientifically validated candidate or canonical equivalent duplicate: ",
          candidate,
          "; filename inspection rank was not used as scientific authority",
          "; all_valid_candidates=",
          paste(candidate_selection$all_valid_candidates, collapse = ","),
          "; metadata_mapping=",
          candidate_results[[candidate]]$report$metadata_mapping_status,
          "; expression_scale=",
          candidate_results[[candidate]]$report$expression_scale,
          "; inventory_status=",
          series_soft$header$inventory_status,
          "; selected_candidate_provenance=",
          selected_candidate_provenance
        )
      )
      log_message("INFO", "Selected uniquely validated supplementary expression file: ", candidate)
      record_source_decision(
        3L, "GEO Series Matrix", !is.null(series_payload), FALSE,
        "not_needed", FALSE,
        "A higher-priority validated supplementary expression table was accepted"
      )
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
        identity_projection_mapping =
          candidate_results[[candidate]]$identity_projection_mapping,
        identity_projection_candidates =
          candidate_results[[candidate]]$identity_projection_candidates,
        identity_equivalent_alternatives =
          candidate_results[[candidate]]$identity_equivalent_alternatives
      ))
    } else {
      record_source_decision(
        2L, "Author supplementary expression table", length(candidate_names) > 0L,
        length(candidate_names) > 0L,
        if (length(candidate_names)) "validation_failed" else "not_available",
        FALSE,
        if (length(candidate_names)) "No candidate passed validation" else "No supported candidate was found"
      )
    }
    make_route_result(
      "unavailable", "not_available",
      "No unique supplementary expression table passed validation."
    )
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
    route_result <- ncbi_result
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
  } else {
    if (!identical(ncbi_result$outcome, "unavailable") &&
        !isTRUE(fallback_from_incomplete_ncbi)) {
      stop("RNA-seq routing received an invalid NCBI route outcome.")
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
      record_source_decision(
        3L, "GEO Series Matrix", !is.null(primary_geo_object), FALSE,
        "RNASEQ_SERIES_MATRIX_FORBIDDEN", FALSE, forbidden_detail
      )
      route_result <- make_route_result(
        "blocked", "NO_VALIDATED_EXPRESSION_SOURCE", forbidden_detail
      )
    }
  }
  if (identical(route_result$outcome, "blocked")) {
    if (!identical(ncbi_result$outcome, "blocked")) {
      write_source_decision_report()
    }
    if (identical(route_result$status, "EXTERNAL_ACCESS_FAILURE")) {
      stop(route_result$detail)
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
selected_identity_projection_mapping <-
  route_result$identity_projection_mapping %||% data.frame()
selected_identity_projection_candidates <-
  route_result$identity_projection_candidates %||% data.frame()
selected_identity_equivalent_alternatives <-
  route_result$identity_equivalent_alternatives %||% data.frame()
stage1_multi_unit_payload <- route_result$multi_unit_payload %||% list()
if (!is.null(route_result$study_class)) {
  study_class <- route_result$study_class
}

write_source_decision_report()

failure_context$technology <- study_class$technology
failure_context$selected_source_type <- selected_source
failure_context$selected_source_name <- selected_source_name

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
sample_mapping <- build_sample_mapping(
  colnames(expr), sample_metadata,
  validated_scale_id = selected_validated_scale_id,
  source_scale_ids = selected_validated_scale_id
)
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
sample_bijection <- validate_sample_bijection(
  sample_mapping, sample_metadata, context = "final selected expression matrix"
)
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
#   Human and mouse resolution uses only an immutable, checksum-verified
#   Ensembl release 110 snapshot. A missing snapshot leaves source fields
#   intact and omits stable-key gene output. Live annotation fallback is
#   prohibited.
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
        "gene_symbol", "ensembl_gene_id", "entrez_gene_id",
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
        "entrezgene_id"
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
    "ensembl_gene_id", "entrez_gene_id", "description", "gene_key",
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
    "^ENSG[0-9]+$"
  } else if (identical(species, "mouse")) {
    "^ENSMUSG[0-9]+$"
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
      description = "description"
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

gene_assignment_audit_path <- NA_character_
if (!is.null(gene_assignment_audit)) {
  gene_assignment_audit_path <- file.path(
    dirs$annotation,
    paste0(gse_id, "_gene_assignment_parsing_audit.tsv")
  )
  write_tsv(gene_assignment_audit, gene_assignment_audit_path)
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
  ANNOTATION_REFERENCE_RELEASE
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
    gene_annotation_rows[[j]] <- data.frame(
      gene_key = gene_key,
      gene_key_namespace = group_value("gene_key_namespace"),
      gene_key_value = group_value("gene_key_value"),
      official_gene_symbol = group_value("official_gene_symbol"),
      gene_symbol = group_value("gene_symbol"),
      ensembl_gene_id = group_value("ensembl_gene_id"),
      entrez_gene_id = group_value("entrez_gene_id"),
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
    "ensembl_gene_id", "entrez_gene_id"
  )
  gene_provenance_rows <- list()
  for (field in colnames(gene_ann)) {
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
      source_column_or_attribute <- ifelse(
        group_authority[keep_field] == "MGI",
        "mgi_symbol", "hgnc_symbol"
      )
    } else if (field == "entrez_gene_id") {
      source_column_or_attribute[] <- "entrezgene_id"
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
scale_class <- classify_expression_scale(
  expr,
  context_text = context_text,
  authoritative_text = authoritative_scale_text,
  source_type = selected_source,
  technology = study_class$technology,
  candidate_specific_authoritative = selected_scale_candidate_specific
)
sample_description_log2_consensus <-
  extract_complete_log2_description_consensus(sample_metadata_out)
if (nrow(sample_description_log2_consensus)) {
  scale_without_sample_description <- scale_class
  authoritative_scale_text <- paste(
    authoritative_scale_text,
    paste(sample_description_log2_consensus$text, collapse = " ")
  )
  scale_class <- classify_expression_scale(
    expr,
    context_text = context_text,
    authoritative_text = authoritative_scale_text,
    source_type = selected_source,
    technology = study_class$technology,
    candidate_specific_authoritative = selected_scale_candidate_specific
  )
  sample_description_helped <-
    scale_class$type == "processed_log_like" &&
    scale_class$confidence == "high" &&
    !(scale_without_sample_description$type == "processed_log_like" &&
      scale_without_sample_description$confidence == "high")
  if (isTRUE(sample_description_helped)) {
    scale_class$evidence <- unique(c(
      scale_class$evidence,
      sample_description_log2_consensus$evidence
    ))
  }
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
  scale_class$confidence == "low"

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
    if (isTRUE(gsm_value_description_consensus_log2)) {
      quantile_linear_assessment_status <- "not_evaluated_log2_consensus"
      scale_with_gsm_evidence <- classify_expression_scale(
        expr,
        context_text = context_text,
        authoritative_text = paste(
          authoritative_scale_text,
          gsm_value_description_consensus,
          collapse = " "
        ),
        source_type = selected_source,
        technology = study_class$technology
      )
      if (scale_with_gsm_evidence$type == "processed_log_like" &&
          scale_with_gsm_evidence$confidence == "high") {
        scale_class <- scale_with_gsm_evidence
        scale_class$evidence <- unique(c(
          scale_class$evidence,
          paste0(
            "Complete GSM VALUE-description consensus across ",
            gsm_value_description_n_confirmed, "/",
            gsm_value_description_n_expected, " samples: ",
            gsm_value_description_consensus
          )
        ))
        gsm_value_description_status <- "complete_log2_consensus_used"
        gsm_value_description_used <- TRUE
      } else {
        gsm_value_description_status <-
          "complete_log2_consensus_numeric_mismatch"
      }
    } else if (isTRUE(gsm_value_description_consensus_quantile)) {
      quantile_linear_assessment <- assess_quantile_linear_microarray(
        expr,
        authoritative_text = authoritative_scale_text,
        gsm_value_consensus = gsm_value_description_consensus,
        source_type = selected_source,
        technology = study_class$technology
      )
      quantile_linear_assessment_status <-
        quantile_linear_assessment$status
      if (isTRUE(quantile_linear_assessment$eligible)) {
        scale_class <- list(
          type = "microarray_processed_linear_intensity",
          confidence = "high",
          evidence = unique(c(
            quantile_linear_assessment$evidence,
            paste0(
              "Complete GSM VALUE-description consensus across ",
              gsm_value_description_n_confirmed, "/",
              gsm_value_description_n_expected, " samples: ",
              gsm_value_description_consensus
            )
          )),
          profile = quantile_linear_assessment$profile
        )
        gsm_value_description_status <-
          "complete_quantile_linear_consensus_used"
        gsm_value_description_used <- TRUE
      } else {
        gsm_value_description_status <- paste0(
          "complete_quantile_consensus_",
          quantile_linear_assessment$status
        )
      }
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

if (study_class$technology == "microarray" && scale_class$type == "processed_log_like") {
  scale_class$type <- "microarray_processed_log_like"
}
if (study_class$technology == "microarray" && scale_class$type == "linear_abundance_unknown") {
  scale_class$type <- "microarray_linear_intensity_unknown"
}

if (scale_class$confidence == "low") {
  stop(new_scientific_review_condition(
    "Expression scale could not be classified with adequate confidence: ",
    scale_class$type, ". GSM VALUE-description fallback status: ",
    gsm_value_description_status, ". No final expression files were written."
  ))
}
failure_context$expression_scale <- scale_class$type

feature_type <- infer_feature_type(annotation_std, study_class$technology)
gene_collapse_started_at <- Sys.time()
log_message(
  "INFO", "Stable-key gene collapse started: eligible_features=",
  sum(!is.na(choose_gene_key(annotation_std))),
  "; feature_type=", feature_type,
  "; scale_type=", scale_class$type
)
collapsed <- collapse_expression(
  expr, annotation_std, study_class$technology, scale_class$type, feature_type,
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
  collapsed_keys <- safe_character(collapsed$annotation$gene_key)
  valid_gene_key_contract <-
    length(collapsed_keys) == nrow(collapsed$expr) &&
    !any(is.na(collapsed_keys) | !nzchar(collapsed_keys)) &&
    !anyDuplicated(collapsed_keys) &&
    identical(unname(rownames(collapsed$expr)), unname(collapsed_keys))
  if (!isTRUE(valid_gene_key_contract)) {
    stop(
      "Gene-level output contract failed: matrix row names must be complete, ",
      "unique stable gene keys that exactly match gene_annotation.tsv."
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
  ANNOTATION_REFERENCE_RELEASE
}
source_fallback_from_incomplete_ncbi <- isTRUE(
  exists("fallback_from_incomplete_ncbi", inherits = FALSE) &&
    isTRUE(fallback_from_incomplete_ncbi) &&
    identical(selected_source, "validated_supplementary_table")
)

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
  annotation_reference_release <- scalar_text(
    annotation_reference_release, "annotation reference release"
  )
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

  sentence_one <- paste0(
    "For ", gse_id, ", ",
    if (identical(technology, "rnaseq")) "RNA-seq" else "microarray",
    " expression data were obtained from ", source_wording, source_detail,
    ", and ", scale_wording, "."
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
      identical(annotation_reference_status, "available") &&
      identical(annotation_reference_release, "110")
    ) {
      "stable gene identifiers from Ensembl release 110"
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

  sentence_three <- paste0(
    "No additional normalization or batch correction was performed."
  )
  sentences <- c(sentence_one, sentence_two, sentence_three)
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

human_readable_technology <- function(technology) {
  technology <- tolower(reporting_scalar_text(technology, "technology"))
  switch(
    technology,
    rnaseq = "RNA-seq",
    microarray = "Microarray",
    stop("Project reporting received an unsupported technology: ", technology)
  )
}

human_readable_expression_scale <- function(expression_scale) {
  expression_scale <- reporting_scalar_text(
    expression_scale, "expression scale"
  )
  switch(
    expression_scale,
    rnaseq_raw_counts = "Raw counts",
    rnaseq_estimated_counts = "Estimated counts",
    microarray_processed_log_like =
      "Processed microarray values on a log-like scale",
    processed_log_like = "Processed values on a log-like scale",
    rnaseq_tpm = "TPM abundance values",
    rnaseq_fpkm_rpkm = "FPKM/RPKM abundance values",
    rnaseq_fpkm = "FPKM abundance values",
    rnaseq_rpkm = "RPKM abundance values",
    rnaseq_cpm = "CPM abundance values",
    rnaseq_vst = "Variance-stabilized abundance values",
    rnaseq_rlog = "Regularized-log abundance values",
    "Deposited processed expression values"
  )
}

human_readable_selected_source <- function(
    selected_source, selected_source_name, expression_scale) {
  selected_source <- reporting_scalar_text(
    selected_source, "selected source"
  )
  selected_source_name <- basename(gsub(
    "\\\\", "/",
    reporting_scalar_text(selected_source_name, "selected source name")
  ))
  source_name <- gsub("\\|", "/", selected_source_name)
  switch(
    selected_source,
    ncbi_geo_uniform_counts =
      "NCBI GEO uniformly computed RNA-seq counts",
    validated_supplementary_table = paste0(
      if (identical(expression_scale, "rnaseq_raw_counts")) {
        "Author-supplied raw gene-count matrix"
      } else if (identical(
        expression_scale, "rnaseq_estimated_counts"
      )) {
        "Author-supplied estimated gene-count matrix"
      } else {
        "Author-supplied expression matrix"
      },
      " (", source_name, ")"
    ),
    series_matrix = paste0(
      "Processed GEO Series Matrix (", source_name, ")"
    ),
    stop(
      "Project reporting received an unsupported selected source: ",
      selected_source
    )
  )
}

build_review_notes <- function(
    technology, gene_level_generated, gene_level_features_excluded,
    annotation_conflict_count, annotation_ambiguous_count,
    annotation_unmapped_count, gene_level_duplicate_groups,
    collapse_methods = character(),
    source_fallback_from_incomplete_ncbi = FALSE,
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
  if (!is.logical(source_fallback_from_incomplete_ncbi) ||
      length(source_fallback_from_incomplete_ncbi) != 1L ||
      is.na(source_fallback_from_incomplete_ncbi)) {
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
  if (isTRUE(source_fallback_from_incomplete_ncbi)) {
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

build_run_summary <- function(
    pipeline_version, run_id, technology, selected_source,
    selected_source_name, expression_scale, sample_mapping_complete,
    feature_dimensions, gene_dimensions = NULL,
    annotation_reference_status, annotation_reference_release,
    action_required) {
  if (!is.logical(sample_mapping_complete) ||
      length(sample_mapping_complete) != 1L ||
      !isTRUE(sample_mapping_complete)) {
    stop("Successful Run Summary requires complete sample mapping.")
  }
  dimensions_text <- function(value, level) {
    value <- suppressWarnings(as.integer(value))
    if (length(value) != 2L || anyNA(value) || any(value < 0L)) {
      stop(level, " dimensions must contain non-negative rows and columns.")
    }
    paste0(
      "Generated (", format_reporting_count(value[[1L]]),
      " features × ", format_reporting_count(value[[2L]]), " samples)"
    )
  }
  feature_text <- dimensions_text(feature_dimensions, "Feature-level")
  gene_text <- if (is.null(gene_dimensions)) {
    "Not generated"
  } else {
    dimensions_text(gene_dimensions, "Gene-level")
  }
  annotation_text <- if (
    identical(annotation_reference_status, "available") &&
    identical(as.character(annotation_reference_release), "110")
  ) {
    "Ensembl release 110 fixed reference"
  } else if (identical(annotation_reference_status, "available")) {
    "Fixed annotation reference"
  } else {
    "No fixed annotation reference used"
  }
  values <- c(
    reporting_scalar_text(pipeline_version, "pipeline version"),
    reporting_scalar_text(run_id, "run ID"),
    "SUCCESS",
    human_readable_technology(technology),
    human_readable_selected_source(
      selected_source, selected_source_name, expression_scale
    ),
    human_readable_expression_scale(expression_scale),
    "Complete one-to-one match to GEO metadata",
    feature_text,
    gene_text,
    annotation_text,
    reporting_scalar_text(action_required, "action required")
  )
  values <- gsub("\\|", "/", values)
  fields <- c(
    "Pipeline version", "Run ID", "Run status", "Technology",
    "Selected source", "Expression scale", "Sample mapping",
    "Feature-level matrix", "Gene-level matrix", "Annotation reference",
    "Action required"
  )
  list(
    row_count = length(fields),
    readme_lines = c(
      "## Run Summary",
      "",
      "| Item | Result |",
      "|---|---|",
      paste0("| ", fields, " | ", values, " |")
    )
  )
}

build_primary_output_list <- function(primary_output_paths) {
  if (!is.character(primary_output_paths) || !length(primary_output_paths) ||
      is.null(names(primary_output_paths))) {
    stop("Primary Outputs requires a non-empty named character vector.")
  }
  output_names <- names(primary_output_paths)
  invalid_names <- is.na(output_names) | !nzchar(trimws(output_names))
  invalid_paths <- is.na(primary_output_paths) |
    !nzchar(trimws(primary_output_paths))
  if (any(invalid_names) || any(invalid_paths) ||
      anyDuplicated(output_names) || anyDuplicated(primary_output_paths)) {
    stop("Primary Outputs requires unique non-empty names and paths.")
  }
  if (!all(vapply(
    primary_output_paths, is_relative_posix_path, logical(1)
  ))) {
    stop("Primary Outputs requires safe project-relative paths.")
  }
  if (length(primary_output_paths) > 7L) {
    stop("Primary Outputs exceeded the seven-file reporting limit.")
  }
  list(
    paths = unname(primary_output_paths),
    readme_lines = c(
      "## Primary Outputs",
      "",
      paste0(
        "- ", names(primary_output_paths), ": `",
        primary_output_paths, "`"
      )
    )
  )
}

build_detailed_records <- function() {
  records <- data.frame(
    location = c("07_reports/", "08_logs/", "09_manifest/"),
    contents = c(
      "Detailed scientific decision evidence",
      "Execution history and technical messages",
      "Final run identity, provenance and file records"
    ),
    use = c(
      "Review source, scale, mapping and annotation decisions",
      "Troubleshoot the run",
      "Audit or reproduce the run"
    ),
    stringsAsFactors = FALSE
  )
  list(
    locations = records$location,
    readme_lines = c(
      "## Detailed Records",
      "",
      "| Location | Contents | Use |",
      "|---|---|---|",
      paste0(
        "| `", records$location, "` | ", records$contents,
        " | ", records$use, " |"
      ),
      "",
      paste0(
        "Complete package versions and session information are retained in ",
        "`09_manifest/`."
      )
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
    "- Human and mouse official symbols and stable identifiers are resolved only from the verified Ensembl release 110 snapshot; no live annotation fallback is used.",
    "- Affymetrix gene-assignment text is used only under the existing strict unique-symbol parsing rule; multi-symbol and malformed assignments remain excluded and audited.",
    "- MAS 5.0 Series Matrix values are accepted as processed linear microarray intensity only when the existing metadata and value-profile evidence agree.",
    "- Quantile normalization is a normalization method and is not, by itself, evidence of log transformation.",
    "- Quantile-normalized linear microarray values require the existing concordant processing metadata, complete sample-value description and value-profile evidence.",
    "- When primary metadata leave a microarray Series Matrix at low scale confidence, sample VALUE descriptions are used only under the existing complete study-wide consensus contract.",
    "- FASTQ, CEL, IDAT and other assay-level raw files require a separate technology-specific SOP."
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

validate_expression_output <- function(expr_matrix, output_sample_names) {
  expr_matrix <- as.matrix(expr_matrix)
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

write_feature_expression <- function(expr_matrix, path,
                                     output_sample_names) {
  validate_expression_output(expr_matrix, output_sample_names)
  expr_out <- expr_matrix
  colnames(expr_out) <- output_sample_names
  out <- data.frame(row_identifier = rownames(expr_out), expr_out,
                    check.names = FALSE, stringsAsFactors = FALSE)
  colnames(out)[1] <- "feature_row_id"
  write_tsv(out, path)
}

write_gene_expression <- function(expr_matrix, gene_annotation, path,
                                  output_sample_names) {
  validate_expression_output(expr_matrix, output_sample_names)
  required_gene_annotation <- c(
    "gene_key", "gene_key_namespace", "gene_key_value",
    "official_gene_symbol", "gene_symbol", "ensembl_gene_id",
    "entrez_gene_id", "description", "mapping_status",
    "annotation_reference_id", "n_source_features"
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
  out <- data.frame(
    official_gene_symbol = gene_annotation$official_gene_symbol,
    entrez_gene_id = gene_annotation$entrez_gene_id,
    ensembl_gene_id = gene_annotation$ensembl_gene_id,
    gene_key = gene_annotation$gene_key,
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
  for (unit_index in seq_along(stage1_multi_unit_payload)) {
    payload <- stage1_multi_unit_payload[[unit_index]]
    result <- payload$result
    unit_expr <- result$parsed$expr
    unit_mapping <- result$mapping
    unit_bijection <- validate_sample_bijection(
      unit_mapping, payload$metadata,
      context = paste0("expression unit ", payload$unit_id)
    )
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
    if (unit_index == 1L) {
      unit_annotation <- annotation_std
      unit_provenance <- annotation_field_provenance
      unit_collapsed <- collapsed
      unit_feature_type <- feature_type
    } else {
      unit_standardized <- standardize_annotation(
        result$parsed$annotation, rownames(unit_expr), "rnaseq",
        "validated_supplementary_table", geo_gpl_annotation_mode
      )
      unit_resolution <- resolve_annotation_fixed_reference(
        unit_standardized$annotation, unit_standardized$provenance,
        annotation_snapshot, "rnaseq", annotation_species
      )
      unit_annotation <- unit_resolution$annotation
      unit_provenance <- unit_resolution$provenance
      unit_feature_type <- infer_feature_type(unit_annotation, "rnaseq")
      unit_collapsed <- collapse_expression(
        unit_expr, unit_annotation, "rnaseq", result$scale$type,
        unit_feature_type, field_provenance = unit_provenance
      )
    }
    unit_root <- file.path(stage1_unit_temp_root, payload$unit_id)
    dir.create(unit_root, recursive = TRUE, showWarnings = FALSE)
    unit_feature_path <- file.path(unit_root, "feature_level_matrix.tsv")
    unit_metadata_path <- file.path(unit_root, "sample_metadata.tsv")
    unit_identity_path <- file.path(unit_root, "sample_identity_map.tsv")
    unit_annotation_path <- file.path(unit_root, "feature_annotation.tsv")
    unit_provenance_path <- file.path(unit_root, "provenance.tsv")
    unit_gene_path <- file.path(unit_root, "gene_level_matrix.tsv")
    write_feature_expression(unit_expr, unit_feature_path, unit_gsm)
    unit_metadata_out <- payload$metadata[
      unit_mapping$metadata_row, , drop = FALSE
    ]
    unit_metadata_out$original_header <-
      as.character(unit_mapping$expression_column)
    unit_metadata_out$gsm <- unit_gsm
    write_tsv(unit_metadata_out, unit_metadata_path)
    identity_projection <- result$identity_projection_mapping %||%
      data.frame()
    if (!is.data.frame(identity_projection) || !nrow(identity_projection)) {
      identity_projection <- data.frame(
        original_header = as.character(unit_mapping$expression_column),
        gsm = unit_gsm,
        identity_method = ifelse(
          grepl("GSM[0-9]+", toupper(unit_mapping$expression_column)),
          "direct_gsm_token", "global_strict_metadata_bijection"
        ),
        identity_field = as.character(unit_mapping$match_field),
        stringsAsFactors = FALSE
      )
    }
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
    write_tsv(unit_annotation, unit_annotation_path)
    write_tsv(unit_provenance, unit_provenance_path)
    unit_gene_generated <- !is.null(unit_collapsed$expr)
    if (unit_gene_generated) {
      write_gene_expression(
        unit_collapsed$expr, unit_collapsed$annotation,
        unit_gene_path, unit_gsm
      )
    }
    unit_scale <- stage1_controlled_scale(
      result$scale$type, result$scale_authoritative_text
    )
    payload$role_paths <- list(
      feature_level_matrix = unit_feature_path,
      sample_metadata = unit_metadata_path,
      sample_identity_map = unit_identity_path,
      feature_annotation = unit_annotation_path,
      provenance = unit_provenance_path,
      gene_level_matrix = if (unit_gene_generated) unit_gene_path else NA_character_
    )
    payload$route_id <- "PR-03"
    payload$source_id <- "validated_author_source"
    payload$source_display_name <- payload$source_name
    payload$selected_source_paths <- result$source_path
    payload$scale <- unit_scale
    payload$feature_identity_type <- unit_feature_type
    payload$reference_identity <- if (
      identical(annotation_snapshot_status, "available")
    ) {
      paste(ANNOTATION_REFERENCE_ID, ANNOTATION_REFERENCE_RELEASE, sep = "/")
    } else {
      "source_feature_identity"
    }
    payload$annotation_level <- if (
      unit_gene_generated
    ) "gene_level" else "feature_level"
    payload$technology <- "rnaseq"
    payload$expression_scale <- result$scale$type
    payload$selected_source_type <- "validated_supplementary_table"
    payload$selected_source_name <- payload$source_name
    payload$annotation_reference_status <- annotation_machine_status
    payload$annotation_reference_id <- annotation_manifest_id
    payload$annotation_reference_release <- annotation_manifest_release
    payload$gene_level_status <- if (unit_gene_generated) {
      "GENERATED"
    } else if (identical(annotation_machine_status, "MISSING_REQUIRED")) {
      "NOT_GENERATED_MISSING_REFERENCE"
    } else {
      "NOT_APPLICABLE"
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
  authoritative_roster <- sort(unique(full_expected_gsm$canonical))
  in_scope_roster <- sort(unique(expected_gsm$canonical))
  excluded_rows <- assay_roster_result$audit$status !=
    "eligible_bulk_expression"
  excluded_manifest <- data.frame(
    gsm = assay_roster_result$audit$geo_accession[excluded_rows],
    scope_reason = if (any(excluded_rows)) {
      paste0(
        "OUT_OF_SCOPE_ASSAY: ",
        assay_roster_result$audit$direct_evidence[excluded_rows]
      )
    } else {
      character()
    },
    stringsAsFactors = FALSE
  )
  stage1_contract_result <- stage1_publish_multi_unit_contract(
    project_root = project_dir, gse_id = gse_id, run_id = run_id,
    script_sha256 = script_identity$sha256,
    authoritative_roster = authoritative_roster,
    in_scope_roster = in_scope_roster,
    excluded_manifest = excluded_manifest,
    units = resolved_units, sample_mapping = combined_mapping,
    organism = if (identical(annotation_species, "human")) {
      "Homo sapiens"
    } else if (identical(annotation_species, "mouse")) {
      "Mus musculus"
    } else {
      "other"
    },
    taxid = if (identical(annotation_species, "human")) {
      9606L
    } else if (identical(annotation_species, "mouse")) {
      10090L
    } else {
      0L
    },
    assay_class = "rnaseq", route_id = "PR-03",
    source_id = "validated_author_source",
    source_display_name = "Validated author expression source",
    selected_source_paths = unique(selected_unit_sources),
    scale = resolved_units[[1L]]$scale,
    feature_identity_type = "unit_specific",
    reference_identity = "unit_specific",
    annotation_level = "unit_specific",
    reference_snapshot_identity = if (
      identical(annotation_snapshot_status, "available")
    ) annotation_reference_sha256 else NA_character_
  )
  writeLines(c(
    paste0("# ", gse_id), "", "## Run Summary", "",
    "The GSE completed with two independently validated expression units; use `gse_manifest.json` and `units/` to access them.",
    "Processed expression values were obtained from preserved author-deposited TPM matrices, and samples are identified by GEO GSM accession.",
    "Gene-level output was generated only for units with fixed-reference-compatible gene features; no additional normalization or batch correction was performed."
  ), file.path(project_dir, "README.md"))

  multi_unit_facts <- project_multi_unit_machine_facts(
    resolved_units, in_scope_roster
  )
  run_completed_at <- Sys.time()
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
  first_unit_root <- file.path("units", first_unit_id)
  multi_unit_qc$evidence_path[[6L]] <- file.path(
    first_unit_root, "feature_annotation.tsv"
  )
  first_gene_path <- file.path(first_unit_root, "gene_level_matrix.tsv")
  multi_unit_qc$evidence_path[[7L]] <- if (file.exists(file.path(
    project_dir, first_gene_path
  ))) {
    first_gene_path
  } else {
    file.path(first_unit_root, "feature_annotation.tsv")
  }
  overall_qc_status <- derive_overall_qc_status(
    "SUCCESS", multi_unit_qc$status
  )
  configuration_snapshot <- build_configuration_snapshot(
    accession = gse_id,
    annotation_reference_filename = annotation_reference_filename,
    annotation_reference_sha256 = annotation_reference_sha256
  )
  write_canonical_tsv(
    configuration_snapshot, evidence_paths$configuration_snapshot
  )
  write_canonical_tsv(multi_unit_qc, evidence_paths$qc_summary)
  multi_unit_manifest <- build_run_manifest_record(
    accession = gse_id,
    run_id = run_id,
    run_status = "SUCCESS",
    overall_qc_status = overall_qc_status,
    action_required_code = "NONE",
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
      "09_manifest", basename(evidence_paths$qc_summary)
    ),
    configuration_snapshot_path = file.path(
      "09_manifest", basename(evidence_paths$configuration_snapshot)
    ),
    artifact_inventory_path = file.path(
      "09_manifest", basename(evidence_paths$artifact_inventory)
    ),
    run_log_path = file.path("08_logs", basename(log_file))
  )
  write_canonical_tsv(multi_unit_manifest, evidence_paths$run_manifest)
  writeLines(
    utils::capture.output(utils::sessionInfo()),
    evidence_paths$final_session_info,
    useBytes = TRUE
  )
  finalized <- finalize_success_project(
    project_dir = project_dir,
    final_project_dir = final_project_dir,
    archived_project_dir = archived_project_dir,
    accession = gse_id,
    run_completed_at = run_completed_at,
    inventory_path = evidence_paths$artifact_inventory,
    matrix_metadata = NULL,
    close_logging_fn = close_logging,
    log_message_fn = log_message,
    status_path_fn = status_path,
    write_status_fn = write_status,
    failure_context = failure_context,
    run_context = run_context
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
    file.path(
      "03_expression", if (isTRUE(stage1_multi_unit)) {
        paste0(gse_id, "_source_wide_nonunit_projection.tsv")
      } else {
        paste0(gse_id, "_expression_as_downloaded.tsv")
      }
    ),
  "Feature annotation" =
    file.path("02_annotation", paste0(gse_id, "_feature_annotation.tsv"))
)
if (isTRUE(gene_level_generated)) {
  primary_output_paths[c(
    "Gene-level expression", "Gene annotation"
  )] <- c(
    file.path(
      "03_expression", if (isTRUE(stage1_multi_unit)) {
        paste0(gse_id, "_source_wide_nonunit_gene_projection.tsv")
      } else {
        paste0(gse_id, "_expression_gene_level.tsv")
      }
    ),
    file.path("02_annotation", paste0(gse_id, "_gene_annotation.tsv"))
  )
}

expression_source_path <- file.path(
  project_dir, primary_output_paths[["Expression as downloaded"]]
)
write_feature_expression(
  expr, expression_source_path, output_expression_columns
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
if (!is.null(collapsed$report) && nrow(collapsed$report)) {
  write_tsv(
    collapsed$report,
    file.path(dirs$annotation, paste0(gse_id, "_gene_collapse_report.tsv"))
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
  log_expr <- create_log2_copy(log_input, scale_class$type)
  if (!is.null(log_expr)) {
    primary_output_paths[["Visualization matrix"]] <- file.path(
      "03_expression",
      paste0(gse_id, "_expression_log2_for_visualization.tsv")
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
        log_expr, log_path, output_expression_columns
      )
    }
    visualization_output_status <- "generated"
  } else if (grepl(
    "processed_log|vst|rlog|transformed", scale_class$type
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
write_tsv(
  annotation_std,
  file.path(project_dir, primary_output_paths[["Feature annotation"]])
)
if (isTRUE(gene_level_generated)) {
  write_tsv(
    collapsed$annotation,
    file.path(project_dir, primary_output_paths[["Gene annotation"]])
  )
}
if (!is.null(collapsed$provenance) && nrow(collapsed$provenance)) {
  annotation_field_provenance <- rbind(
    annotation_field_provenance, collapsed$provenance
  )
}
write_tsv(
  annotation_field_provenance,
  file.path(
    dirs$annotation,
    paste0(gse_id, "_annotation_field_provenance.tsv")
  )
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

profile_df <- as.data.frame(scale_class$profile, stringsAsFactors = FALSE)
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
  expression_scale = scale_class$type,
  scale_confidence = scale_class$confidence,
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
  gene_assignment_audit_file = if (!is.na(gene_assignment_audit_path)) {
    file.path("02_annotation", basename(gene_assignment_audit_path))
  } else {
    "Not generated"
  },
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
    "07_reports", basename(ncbi_link_audit_path)
  ),
  sample_bijection_complete = sample_bijection$valid,
  metadata_field_mapping_status = metadata_field_mapping_status,
  metadata_field_mapping_used = metadata_field_mapping_used,
  metadata_field_mapping_audit_file = if (!is.na(
    metadata_field_mapping_audit_path
  )) {
    file.path("07_reports", basename(metadata_field_mapping_audit_path))
  } else {
    "Not generated"
  },
  supplementary_metadata_field_audit_file = if (!is.na(
    supplementary_metadata_field_audit_path
  )) {
    file.path(
      "07_reports", basename(supplementary_metadata_field_audit_path)
    )
  } else {
    "Not generated"
  },
  supplementary_ranking_file = if (!is.na(supplementary_ranking_path)) {
    file.path("09_manifest", basename(supplementary_ranking_path))
  } else {
    "Not generated"
  },
  expression_column_naming_mode = expression_column_naming_mode,
  platform_id = platform_id,
  microarray_evidence_categories = study_class$microarray_categories,
  rnaseq_evidence_categories = study_class$rnaseq_categories,
  technology_evidence = paste(study_class$evidence, collapse = " | "),
  scale_evidence = paste(scale_class$evidence, collapse = " | "),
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
  expression_scale = scale_class$type,
  geoquery_version = geoquery_version,
  sample_mapping_complete = sample_bijection$valid,
  annotation_reference_status = annotation_snapshot_status,
  annotation_reference_release = ANNOTATION_REFERENCE_RELEASE,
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
  source_fallback_from_incomplete_ncbi =
    source_fallback_from_incomplete_ncbi,
  approved_annotation_reference_missing =
    approved_annotation_reference_missing
)
run_summary <- build_run_summary(
  pipeline_version = PIPELINE_VERSION,
  run_id = run_id,
  technology = study_class$technology,
  selected_source = selected_source,
  selected_source_name = selected_source_name,
  expression_scale = scale_class$type,
  sample_mapping_complete = sample_bijection$valid,
  feature_dimensions = feature_dimensions,
  gene_dimensions = gene_dimensions,
  annotation_reference_status = annotation_snapshot_status,
  annotation_reference_release = ANNOTATION_REFERENCE_RELEASE,
  action_required = review_notes$action_required
)
scope_report_relative_path <- file.path(
  "07_reports", "SOP_GEO_001_scope_and_limitations.md"
)
scope_report_path <- file.path(project_dir, scope_report_relative_path)
write_scope_and_limitations_report(
  PIPELINE_VERSION, scope_report_path
)
primary_outputs <- build_primary_output_list(primary_output_paths)
detailed_records <- build_detailed_records()
applicable_limitations <- build_applicable_limitations(
  technology = study_class$technology,
  selected_source = selected_source,
  expression_scale = scale_class$type,
  gene_level_generated = gene_level_generated,
  gene_level_features_excluded = gene_level_features_excluded,
  scope_report_relative_path = scope_report_relative_path
)

readme <- c(
  paste0("# ", gse_id),
  "",
  run_summary$readme_lines,
  "",
  review_notes$readme_lines,
  "",
  methods_draft$readme_lines,
  "",
  primary_outputs$readme_lines,
  "",
  detailed_records$readme_lines,
  "",
  applicable_limitations$readme_lines
)
writeLines(readme, file.path(project_dir, "README.md"))

# Stage 1 schema records wrap the established single-matrix outputs without
# changing their compatibility paths. The unit copies use canonical GSM
# headers; the legacy top-level view retains the v0.8.1 readable labels.
stage1_mapping_gsm <- toupper(as.character(sample_mapping$geo_accession))
if (anyNA(stage1_mapping_gsm) || anyDuplicated(stage1_mapping_gsm) ||
    any(!grepl("^GSM[0-9]+$", stage1_mapping_gsm))) {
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
write_feature_expression(expr, stage1_feature_role, stage1_mapping_gsm)
if (isTRUE(gene_level_generated)) {
  write_gene_expression(
    collapsed$expr, collapsed$annotation, stage1_gene_role, stage1_mapping_gsm
  )
}
stage1_projection_map <- attr(
  sample_mapping, "identity_projection_mapping"
) %||% data.frame()
stage1_projection_candidates <- attr(
  sample_mapping, "identity_projection_candidates"
) %||% data.frame()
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
stage1_mapping_method <- ifelse(
  sample_mapping$match_method == "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION",
  "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION",
  ifelse(
    grepl("GSM[0-9]+", toupper(as.character(sample_mapping$expression_column))),
    "direct_gsm_token", "global_strict_metadata_bijection"
  )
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

stage1_in_scope_roster <- sort(unique(stage1_mapping_gsm))
stage1_authoritative_roster <- stage1_in_scope_roster
stage1_excluded_manifest <- data.frame(
  gsm = character(), scope_reason = character(), stringsAsFactors = FALSE
)
if (exists("full_expected_gsm", inherits = FALSE) &&
    is.list(full_expected_gsm) && length(full_expected_gsm$canonical)) {
  stage1_authoritative_roster <- sort(unique(full_expected_gsm$canonical))
}
if (exists("assay_roster_result", inherits = FALSE) &&
    is.list(assay_roster_result) && is.data.frame(assay_roster_result$audit)) {
  excluded_rows <- assay_roster_result$audit$status ==
    "explicitly_out_of_scope_assay"
  stage1_excluded_manifest <- data.frame(
    gsm = assay_roster_result$audit$geo_accession[excluded_rows],
    scope_reason = if (any(excluded_rows)) {
      paste0(
        "OUT_OF_SCOPE_ASSAY: ",
        assay_roster_result$audit$direct_evidence[excluded_rows]
      )
    } else {
      character()
    },
    stringsAsFactors = FALSE
  )
}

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
stage1_route <- switch(
  selected_source,
  series_matrix = "PR-01",
  ncbi_geo_uniform_counts = "PR-02",
  validated_supplementary_table = "PR-03",
  stop("Selected source lacks a Stage 1 route identity.")
)
stage1_source_id <- switch(
  selected_source,
  series_matrix = "geo_series_matrix",
  ncbi_geo_uniform_counts = STAGE1_NCBI_SOURCE_ID,
  validated_supplementary_table = "validated_author_source"
)
stage1_source_label <- if (identical(stage1_route, "PR-02")) {
  STAGE1_NCBI_SOURCE_NAME
} else if (identical(stage1_route, "PR-01")) {
  "GEO Series Matrix"
} else {
  selected_source_name
}
stage1_scale <- stage1_controlled_scale(
  scale_class$type, authoritative_scale_text
)
stage1_role_paths <- list(
  feature_level_matrix = stage1_feature_role,
  sample_metadata = file.path(
    project_dir, primary_output_paths[["Sample metadata"]]
  ),
  sample_identity_map = stage1_identity_role,
  feature_annotation = file.path(
    project_dir, primary_output_paths[["Feature annotation"]]
  ),
  provenance = file.path(
    dirs$annotation, paste0(gse_id, "_annotation_field_provenance.tsv")
  ),
  gene_level_matrix = if (isTRUE(gene_level_generated)) stage1_gene_role else NA_character_
)
stage1_reference_identity <- if (identical(
  annotation_snapshot_status, "available"
)) {
  paste(ANNOTATION_REFERENCE_ID, ANNOTATION_REFERENCE_RELEASE, sep = "/")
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
if (!isTRUE(stage1_multi_unit)) {
  stage1_contract_result <- stage1_publish_single_unit_contract(
    project_root = project_dir, gse_id = gse_id, run_id = run_id,
    script_sha256 = script_identity$sha256,
    authoritative_roster = stage1_authoritative_roster,
    in_scope_roster = stage1_in_scope_roster,
    excluded_manifest = stage1_excluded_manifest,
    sample_mapping = sample_mapping,
    platform_accession = platform_id,
    organism = stage1_organism, taxid = stage1_taxid,
    assay_class = study_class$technology,
    processing_semantics = paste(study_class$processing_text, collapse = " | "),
    route_id = stage1_route, source_id = stage1_source_id,
    source_display_name = stage1_source_label,
    selected_source_paths = stage1_source_paths, scale = stage1_scale,
    feature_identity_type = feature_type,
    reference_identity = stage1_reference_identity,
    annotation_level = if (isTRUE(gene_level_generated)) "gene_level" else "feature_level",
    role_paths = stage1_role_paths,
    reference_snapshot_identity = stage1_reference_snapshot_identity
  )
} else {
  stage1_unit_temp_root <- tempfile(paste0(gse_id, "_units_"))
  dir.create(stage1_unit_temp_root, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(stage1_unit_temp_root, recursive = TRUE, force = TRUE), add = TRUE)
  for (unit_index in seq_along(stage1_expression_units)) {
    unit <- stage1_expression_units[[unit_index]]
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
    unit_metadata <- file.path(unit_root, "metadata.tsv")
    unit_identity <- file.path(unit_root, "identity.tsv")
    write_feature_expression(
      expr[, positions, drop = FALSE], unit_feature, unit$gsm_roster
    )
    if (isTRUE(gene_level_generated)) {
      write_gene_expression(
        collapsed$expr[, positions, drop = FALSE], collapsed$annotation,
        unit_gene, unit$gsm_roster
      )
    }
    write_tsv(sample_metadata_out[positions, , drop = FALSE], unit_metadata)
    write_tsv(stage1_identity_map[positions, , drop = FALSE], unit_identity)
    unit$role_paths <- list(
      feature_level_matrix = unit_feature,
      sample_metadata = unit_metadata,
      sample_identity_map = unit_identity,
      feature_annotation = stage1_role_paths$feature_annotation,
      provenance = stage1_role_paths$provenance,
      gene_level_matrix = if (isTRUE(gene_level_generated)) unit_gene else NA_character_
    )
    stage1_expression_units[[unit_index]] <- unit
  }
  stage1_contract_result <- stage1_publish_multi_unit_contract(
    project_root = project_dir, gse_id = gse_id, run_id = run_id,
    script_sha256 = script_identity$sha256,
    authoritative_roster = stage1_authoritative_roster,
    in_scope_roster = stage1_in_scope_roster,
    excluded_manifest = stage1_excluded_manifest,
    units = stage1_expression_units, sample_mapping = sample_mapping,
    organism = stage1_organism, taxid = stage1_taxid,
    assay_class = study_class$technology,
    route_id = stage1_route, source_id = stage1_source_id,
    source_display_name = stage1_source_label,
    selected_source_paths = stage1_source_paths, scale = stage1_scale,
    feature_identity_type = feature_type,
    reference_identity = stage1_reference_identity,
    annotation_level = if (isTRUE(gene_level_generated)) "gene_level" else "feature_level",
    reference_snapshot_identity = stage1_reference_snapshot_identity
  )
}

# Final canonical machine records and software versions
run_completed_at <- Sys.time()
# Canonical schema-v1 records are constructed below from the final run state.
qc_summary <- build_success_qc_summary(
  accession = gse_id,
  technology = study_class$technology,
  selected_source_type = selected_source,
  expression_scale = scale_class$type,
  sample_count = sample_count,
  annotation_reference_status = annotation_machine_status,
  gene_level_status = gene_machine_status,
  feature_row_count = feature_row_count,
  gene_row_count = gene_row_count,
  source_fallback = source_fallback_from_incomplete_ncbi,
  annotation_excluded_count = gene_level_features_excluded,
  duplicate_group_count = gene_level_duplicate_groups
)
qc_actions <- unique(qc_summary$action_required_code)
action_required_code <- if (
  "MANUAL_SCIENTIFIC_REVIEW" %in% qc_actions
) {
  "MANUAL_SCIENTIFIC_REVIEW"
} else if ("REVIEW_NOTES" %in% qc_actions) {
  "REVIEW_NOTES"
} else {
  "NONE"
}
overall_qc_status <- derive_overall_qc_status("SUCCESS", qc_summary$status)
configuration_snapshot <- build_configuration_snapshot(
  accession = gse_id,
  annotation_reference_filename = annotation_reference_filename,
  annotation_reference_sha256 = annotation_reference_sha256
)
write_canonical_tsv(
  configuration_snapshot, evidence_paths$configuration_snapshot
)
write_canonical_tsv(qc_summary, evidence_paths$qc_summary)
run_manifest <- build_run_manifest_record(
  accession = gse_id,
  run_id = run_id,
  run_status = "SUCCESS",
  overall_qc_status = overall_qc_status,
  action_required_code = action_required_code,
  pipeline_name = PIPELINE_NAME,
  pipeline_version = PIPELINE_VERSION,
  script_filename = script_identity$filename,
  script_sha256 = script_identity$sha256,
  run_started_at = run_started_at,
  run_completed_at = run_completed_at,
  technology = study_class$technology,
  expression_scale = scale_class$type,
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
    "09_manifest", basename(evidence_paths$qc_summary)
  ),
  configuration_snapshot_path = file.path(
    "09_manifest", basename(evidence_paths$configuration_snapshot)
  ),
  artifact_inventory_path = file.path(
    "09_manifest", basename(evidence_paths$artifact_inventory)
  ),
  run_log_path = file.path("08_logs", basename(log_file))
)
write_canonical_tsv(run_manifest, evidence_paths$run_manifest)
writeLines(
  utils::capture.output(utils::sessionInfo()), evidence_paths$final_session_info,
  useBytes = TRUE
)

# The inventory is the final staged file. It replaces the v0.6.2 MD5/mtime
# checksum table with deterministic project-relative SHA-256 records.
matrix_metadata <- data.frame(
  relative_path = primary_output_paths[["Expression as downloaded"]],
  rows = feature_row_count,
  columns = sample_count,
  data_level = "feature",
  expression_scale = scale_class$type,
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
      expression_scale = scale_class$type,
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
  run_context = run_context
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
execute_pipeline <- function(gse_id) {
  run_context <- new.env(parent = emptyenv())
  tryCatch(
    {
      project_dir <- main(gse_id, run_context = run_context)
      list(run_status = "SUCCESS", project_dir = project_dir)
    },
    error = function(e) {
      error_text <- gsub("[\t\r\n]+", " ", conditionMessage(e))
      error_diagnostic <- condition_diagnostic_fields(e)
      failed_dir <- run_context$failed_dir
      failed_run_retained <- FALSE
      finalization_error <- NULL
      classification <- NULL
      if (!is.null(failed_dir) && dir.exists(failed_dir)) {
        retained_context <- run_context$failure_context
        if (is.environment(retained_context)) {
          retained_context$run_completed_at <- Sys.time()
          retained_context$actual_error <- error_text
          run_log_path <- file.path(
            failed_dir, "08_logs", paste0(retained_context$gse_id, "_run.log")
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
              ),
              file = run_log_path,
              append = TRUE
            )
          }
          classification_result <- classify_failure_record_safely(
            error_text, requested_status = NULL, error = e
          )
          classification <- classification_result$classification
          if (inherits(classification_result$classifier_error, "condition")) {
            classifier_text <- gsub(
              "[\t\r\n]+", " ",
              conditionMessage(classification_result$classifier_error)
            )
            if (file.exists(run_log_path)) {
              cat(
                sprintf(
                  "[%s] [ERROR] Failure classifier diagnostic: %s\n",
                  format(Sys.time(), "%Y-%m-%d %H:%M:%S"), classifier_text
                ),
                file = run_log_path, append = TRUE
              )
            }
          }
          finalization_error <- tryCatch(
            {
              write_failure_machine_records(
                retained_context, failed_dir, classification, error_text,
                original_condition = e
              )
              NULL
            },
            error = identity
          )
          if (inherits(finalization_error, "error")) {
            secondary <- gsub(
              "[\t\r\n]+", " ", conditionMessage(finalization_error)
            )
            cat(
              paste0("record_finalization_error: ", secondary, "\\n"),
              file = file.path(failed_dir, "FAILED"),
              append = TRUE
            )
            message(
              "[FATAL] Failure records could not be finalized completely: ",
              secondary
            )
          }
        }
        if (is.null(finalization_error) && identical(
          classification$run_status, "STOPPED_FOR_REVIEW"
        )) {
          return(list(
            run_status = "STOPPED_FOR_REVIEW", project_dir = failed_dir
          ))
        }
        message("[FATAL] Failed run retained at: ", failed_dir)
        failed_run_retained <- TRUE
      }
      message("[FATAL] ", error_text)
      if (failed_run_retained) {
        message(
          "Next step: run the same SOP-GEO-001 executable with --doctor."
        )
        stop(
          paste0(
            "SOP-GEO-001 failed. Review the FAILED record, canonical run ",
            "manifest, QC summary and run log if present."
          ),
          call. = FALSE
        )
      }
      stop(
        paste0(
          "SOP-GEO-001 stopped before a failed run could be retained; ",
          "review the fatal message above."
        ),
        call. = FALSE
      )
    }
  )
}

cli_entry <- function(args, runner = execute_pipeline) {
  parsed <- parse_cli_args(args)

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

  # Deliberately do not catch runner errors. Workflow failures must retain the
  # original outer failure handling and propagate as Rscript exit status 1.
  result <- runner(parsed$gse_id)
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
    writeLines(c(
      "[SUCCESS] SOP-GEO-001 completed successfully.",
      paste0("Final project: ", project_dir)
    ), con = stdout())
    return(invisible(0L))
  }
  writeLines(c(
    "[REVIEW REQUIRED] SOP-GEO-001 stopped safely for manual scientific review.",
    "No final project was published.",
    paste0("Retained run: ", project_dir),
    "Next step: run the same SOP-GEO-001 executable with --doctor."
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
