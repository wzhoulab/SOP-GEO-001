###############################################################################
# SOP-GEO-001: GEO Expression Acquisition and Harmonization Workflow
#
# Version: 0.6.3
# Status: Internal Stable Production Release only when obtained from the PI-approved annotated v0.6.3 tag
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
#   3. selects the highest-priority source that passes validation;
#   4. verifies every expression sample against GEO metadata;
#   5. determines the expression-value scale;
#   6. standardizes feature annotation;
#   7. creates a gene-level matrix only when scientifically supported; and
#   8. records the evidence, software environment, logs and checksums.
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
#   - a GEO Series Matrix;
#   - NCBI uniformly computed RNA-seq raw counts; or
#   - a validated author-supplied tabular expression matrix.
#
# MICROARRAY
#   One scientifically unambiguous Series Matrix is used. Multiple platforms
#   are not silently merged or discarded.
#
# BULK RNA-SEQ SOURCE PRIORITY
#   1. NCBI uniformly computed raw counts;
#   2. one uniquely validated author supplementary expression table;
#   3. a usable RNA-seq Series Matrix.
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
# SUCCESS confirms that one approved source was selected, technology and scale
# checks passed, samples formed a complete metadata bijection, required files
# were written, checksums were generated and the staged project was published.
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
#   1. Run: Rscript SOP_GEO_001_v0.6.3.R GSE31056
#   2. Do not edit workflow logic or maintainer settings.
#   3. Open: Lab_Project/Public_GEO/<GSE_ID>/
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
# complete script, including local implementation comments and contract tests.
#
# Pre-v0.4 development history is preserved in the validated v0.3.13 script and
# its Phase A/Phase B records. Versions v0.4.0 through v0.4.15 are
# documentation-only revisions; executable behavior is unchanged from v0.3.13
# except for the pipeline-version identifier. Future behavior changes require
# linked Issue/Change records, updated tests and regression validation.
#
###############################################################################

# ============================================================================
# COMMAND-LINE ENTRY -- v0.6.3
# ============================================================================
# Supply exactly one GSE accession to Rscript. Help, version and invalid
# invocations stop before main(), package handling, network access or directory
# creation. The frozen v0.4.15 baseline remains unchanged.

# ============================================================================
# LABORATORY SETTINGS -- SOP MAINTAINERS ONLY
# ============================================================================
PIPELINE_NAME <- "SOP-GEO-001"
PIPELINE_VERSION <- "0.6.3"
LAB_PROJECT_ROOT <- file.path(getwd(), "Lab_Project")
DATA_CATEGORY <- "Public_GEO"
STOP_WHEN_UNCERTAIN <- TRUE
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
MAX_SUPPLEMENTARY_CANDIDATES <- 10L
RUN_INTERNAL_CONTRACT_CHECKS <- TRUE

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
CURRENT_SCRIPT_FILENAME <- "SOP_GEO_001_v0.6.3.R"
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
  "Usage: Rscript SOP_GEO_001_v0.6.3.R <GSE_ACCESSION>",
  "       Rscript SOP_GEO_001_v0.6.3.R --help",
  "       Rscript SOP_GEO_001_v0.6.3.R --version",
  "",
  "Arguments:",
  "  GSE_ACCESSION  One GEO Series accession matching GSE followed by digits.",
  "",
  "Options:",
  "  --help         Show this help and exit.",
  "  --version      Show the pipeline version and exit."
)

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

# ============================================================================
# BOUNDED GEO/NCBI NETWORK ACQUISITION
# ============================================================================
# Retry is limited to one idempotent network acquisition. Parsing, source
# selection, sample mapping, scientific validation, annotation, collapse and
# publication are deliberately outside this boundary.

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

network_url_hostname <- function(url) {
  if (!is.character(url) || length(url) != 1L || is.na(url)) {
    return("unknown")
  }
  host <- sub(
    "^https://([^/?#]+).*$", "\\1", trimws(url),
    ignore.case = TRUE, perl = TRUE
  )
  if (identical(host, trimws(url))) "unknown" else tolower(host)
}

network_condition_url <- function(error, fallback_url) {
  candidates <- c(
    tryCatch(error$request$url, error = function(e) NULL),
    tryCatch(error$resp$url, error = function(e) NULL),
    tryCatch(error$url, error = function(e) NULL),
    fallback_url
  )
  candidates <- as.character(candidates)
  candidates <- candidates[
    !is.na(candidates) & nzchar(candidates) &
      grepl("^https://", candidates, ignore.case = TRUE)
  ]
  if (length(candidates)) candidates[[1L]] else fallback_url
}

network_condition_http_status <- function(error) {
  candidates <- suppressWarnings(as.integer(c(
    tryCatch(error$status, error = function(e) NA_integer_),
    tryCatch(error$status_code, error = function(e) NA_integer_),
    tryCatch(error$resp$status_code, error = function(e) NA_integer_)
  )))
  candidates <- candidates[!is.na(candidates) & candidates >= 100L &
                             candidates <= 599L]
  if (length(candidates)) return(candidates[[1L]])
  NA_integer_
}

classify_network_condition <- function(error, fallback_url) {
  actual_url <- network_condition_url(error, fallback_url)
  approved <- approved_ncbi_geo_url(actual_url)
  status <- network_condition_http_status(error)
  detail <- tolower(conditionMessage(error))
  transport_condition <- inherits(error, c(
    "httr2_failure", "curl_error", "sop_geo_transport_error"
  ))
  category <- "non_network_error"
  network_failure <- FALSE
  retryable <- FALSE

  if (!is.na(status)) {
    network_failure <- TRUE
    category <- paste0("http_", status)
    retryable <- approved && status %in% c(
      403L, 408L, 429L, 500L, 502L, 503L, 504L
    )
  } else if (inherits(error, "sop_geo_zero_byte_transport")) {
    network_failure <- TRUE
    category <- "zero_byte_transport"
    retryable <- approved
  } else if (transport_condition && grepl(
    "tls.*(unexpected eof|non-properly terminated)|unexpected eof.*tls",
    detail, perl = TRUE
  )) {
    network_failure <- TRUE
    category <- "tls_unexpected_eof"
    retryable <- approved
  } else if (transport_condition && grepl(
    "connection reset|recv failure|reset by peer", detail, perl = TRUE
  )) {
    network_failure <- TRUE
    category <- "connection_reset"
    retryable <- approved
  } else if (transport_condition &&
             grepl("timed? out|timeout", detail, perl = TRUE)) {
    network_failure <- TRUE
    category <- "timeout"
    retryable <- approved
  } else if (transport_condition && grepl(
    "could not resolve|couldn't resolve|temporary failure in name resolution|name or service not known",
    detail, perl = TRUE
  )) {
    network_failure <- TRUE
    category <- "temporary_dns_failure"
    retryable <- approved
  }

  if (network_failure && !approved) {
    category <- "unapproved_hostname"
    retryable <- FALSE
  }
  list(
    network_failure = network_failure,
    retryable = retryable,
    category = category,
    http_status = status,
    url = actual_url,
    hostname = network_url_hostname(actual_url),
    resource_absent = !is.na(status) && status %in% c(404L, 410L)
  )
}

new_network_failure_condition <- function(resource_role, info, detail) {
  absent <- isTRUE(info$resource_absent)
  prefix <- if (absent) "RESOURCE_ABSENT" else "EXTERNAL_ACCESS_FAILURE"
  message <- paste0(
    prefix, ": resource_role=", resource_role,
    "; hostname=", info$hostname,
    "; category=", info$category,
    if (!is.na(info$http_status)) {
      paste0("; http_status=", info$http_status)
    } else {
      ""
    },
    "; detail=", gsub("[\t\r\n]+", " ", detail)
  )
  structure(
    list(
      message = message, call = NULL, resource_role = resource_role,
      hostname = info$hostname, category = info$category,
      http_status = info$http_status, retryable = info$retryable,
      url = info$url
    ),
    class = c(
      if (absent) "sop_geo_resource_absent" else
        "sop_geo_external_access_failure",
      "error", "condition"
    )
  )
}

network_retry_log_line <- function(resource_role, attempt, max_attempts,
                                   hostname, http_status, category,
                                   retryable, final_status) {
  paste0(
    "NETWORK_ACQUISITION resource_role=", resource_role,
    " attempt=", attempt,
    " max_attempts=", max_attempts,
    " hostname=", hostname,
    " http_status=", if (is.na(http_status)) "NA" else http_status,
    " error_category=", category,
    " retryable=", if (isTRUE(retryable)) "TRUE" else "FALSE",
    " final=", final_status
  )
}

with_bounded_network_retry <- function(
    resource_role, url, operation_fn, max_attempts = 3L,
    backoff_seconds = c(2, 5), sleep_fn = Sys.sleep,
    logger_fn = NULL, zero_byte_check_fn = NULL, cleanup_fn = NULL) {
  if (!approved_ncbi_geo_url(url)) {
    stop("Network acquisition URL is not an approved public NCBI/GEO HTTPS URL.")
  }
  if (!is.character(resource_role) || length(resource_role) != 1L ||
      is.na(resource_role) || !nzchar(resource_role)) {
    stop("Network acquisition resource_role must be one non-empty value.")
  }
  max_attempts <- as.integer(max_attempts)
  if (length(max_attempts) != 1L || is.na(max_attempts) ||
      max_attempts < 1L) {
    stop("max_attempts must be a positive integer.")
  }
  if (!is.function(operation_fn) || !is.function(sleep_fn)) {
    stop("Network acquisition operation and sleep dependencies must be functions.")
  }
  if (!is.null(logger_fn) && !is.function(logger_fn)) {
    stop("Network acquisition logger must be NULL or a function.")
  }
  if (!is.null(zero_byte_check_fn) && !is.function(zero_byte_check_fn)) {
    stop("zero_byte_check_fn must be NULL or a function.")
  }
  if (!is.null(cleanup_fn) && !is.function(cleanup_fn)) {
    stop("cleanup_fn must be NULL or a function.")
  }
  if (max_attempts > 1L &&
      length(backoff_seconds) < max_attempts - 1L) {
    stop("backoff_seconds must cover every possible retry.")
  }

  emit <- function(line) {
    if (!is.null(logger_fn)) logger_fn(line)
    invisible(line)
  }
  last_error <- NULL
  for (attempt in seq_len(max_attempts)) {
    result <- tryCatch(operation_fn(attempt), error = identity)
    zero_byte <- FALSE
    if (!is.null(zero_byte_check_fn)) {
      zero_byte <- isTRUE(tryCatch(
        zero_byte_check_fn(result, attempt),
        error = function(e) FALSE
      ))
    }
    if (!inherits(result, "error") && !zero_byte) {
      status <- attr(result, "network_http_status", exact = TRUE)
      if (is.null(status) || length(status) != 1L) status <- NA_integer_
      emit(network_retry_log_line(
        resource_role, attempt, max_attempts,
        network_url_hostname(url), as.integer(status), "none", FALSE,
        "success"
      ))
      return(result)
    }
    if (zero_byte) {
      result <- structure(
        list(message = "Expected non-empty network resource returned zero bytes.",
             call = NULL),
        class = c("sop_geo_zero_byte_transport", "error", "condition")
      )
    }
    last_error <- result
    info <- classify_network_condition(result, url)
    will_retry <- isTRUE(info$retryable) && attempt < max_attempts
    emit(network_retry_log_line(
      resource_role, attempt, max_attempts, info$hostname,
      info$http_status, info$category, info$retryable,
      if (will_retry) "retrying" else "failure"
    ))
    if (!is.null(cleanup_fn)) {
      try(cleanup_fn(attempt, result), silent = TRUE)
    }
    if (will_retry) {
      sleep_fn(backoff_seconds[[attempt]])
      next
    }
    if (isTRUE(info$network_failure)) {
      stop(new_network_failure_condition(
        resource_role, info, conditionMessage(result)
      ))
    }
    stop(result)
  }
  stop(last_error)
}

download_network_file <- function(
    url, destination, resource_role, max_attempts = 3L,
    backoff_seconds = c(2, 5), sleep_fn = Sys.sleep,
    logger_fn = NULL, perform_fn = NULL) {
  if (file.exists(destination) && !dir.exists(destination) &&
      isTRUE(file.info(destination)$size > 0)) {
    if (!is.null(logger_fn)) {
      logger_fn(network_retry_log_line(
        resource_role, 0L, max_attempts, network_url_hostname(url),
        NA_integer_, "local_reuse", FALSE, "success"
      ))
    }
    return(destination)
  }
  if (file.exists(destination) && !dir.exists(destination) &&
      identical(as.numeric(file.info(destination)$size), 0)) {
    unlink(destination)
  }
  dir.create(dirname(destination), recursive = TRUE, showWarnings = FALSE)
  if (is.null(perform_fn)) {
    perform_fn <- function(request_url, part_path, attempt) {
      timeout_seconds <- max(getOption("timeout"), 120)
      request <- httr2::request(request_url)
      request <- httr2::req_timeout(request, timeout_seconds)
      response <- httr2::req_perform(request, path = part_path)
      if (!approved_ncbi_geo_url(httr2::resp_url(response))) {
        stop("Network acquisition redirected to an unapproved URL.")
      }
      httr2::resp_status(response)
    }
  }
  if (!is.function(perform_fn)) stop("perform_fn must be a function.")

  result <- with_bounded_network_retry(
    resource_role = resource_role,
    url = url,
    max_attempts = max_attempts,
    backoff_seconds = backoff_seconds,
    sleep_fn = sleep_fn,
    logger_fn = logger_fn,
    operation_fn = function(attempt) {
      part_path <- paste0(destination, ".attempt-", attempt, ".part")
      if (file.exists(part_path)) unlink(part_path)
      completed <- FALSE
      on.exit({
        if (!completed && file.exists(part_path)) unlink(part_path)
      }, add = TRUE)
      status <- perform_fn(url, part_path, attempt)
      status <- suppressWarnings(as.integer(status))
      if (length(status) != 1L || is.na(status)) {
        stop("Network performer did not return one HTTP status.")
      }
      if (!status %in% c(200L, 206L)) {
        stop(structure(
          list(
            message = paste0("HTTP ", status, " while downloading resource."),
            call = NULL, status = status, url = url
          ),
          class = c(paste0("sop_geo_http_", status), "error", "condition")
        ))
      }
      if (!file.exists(part_path) ||
          !isTRUE(file.info(part_path)$size > 0)) {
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
    role = "expected",
    source = "Series_SOFT_header",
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
    role = "observed",
    source = "NCBI_standardized_counts",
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
      series_accession = NA_character_, roster = character(),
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
      series_accession = series_accession, roster = character(),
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
    roster = occurrences$canonical_gsm,
    occurrences = occurrences
  )
}

parse_series_soft_membership <- function(lines, expected_series_accession) {
  if (!is.character(lines)) stop("SOFT input must be a character vector.")
  series_lines <- grep("^\\^SERIES[[:space:]]*=", lines, value = TRUE)
  first_sample <- grep("^\\^SAMPLE[[:space:]]*=", lines)[1L]
  header_end <- if (length(first_sample) && !is.na(first_sample)) {
    first_sample - 1L
  } else {
    length(lines)
  }
  header <- if (header_end > 0L) lines[seq_len(header_end)] else character()
  validate_series_soft_membership_header(
    series_lines, header, expected_series_accession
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

geo_supplementary_directory_url <- function(accession) {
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

normalize_ncbi_geo_supplementary_url <- function(
    raw_url, accession, provenance = "series_soft") {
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
  scheme <- tolower(fields[[2L]])
  host <- tolower(fields[[3L]])
  path <- fields[[4L]]
  if (!identical(host, "ftp.ncbi.nlm.nih.gov")) {
    return(list(
      valid = FALSE, ignored = FALSE, reason = "foreign_host_rejected",
      raw_url = value, url = NA_character_, file_name = NA_character_
    ))
  }
  if (identical(provenance, "directory")) {
    path <- gsub("/+", "/", path)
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
    geo_supplementary_directory_url(accession)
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

parse_series_soft_supplementary_inventory <- function(
    lines, expected_series_accession) {
  if (!is.character(lines)) stop("SOFT input must be a character vector.")
  accession <- toupper(trimws(as.character(expected_series_accession)))
  geo_series_stub(accession)
  series_start <- grep("^\\^SERIES[[:space:]]*=", lines)[1L]
  if (!length(series_start) || is.na(series_start)) {
    stop("Series SOFT contains no ^SERIES block.")
  }
  first_sample <- grep("^\\^SAMPLE[[:space:]]*=", lines)[1L]
  block_end <- if (length(first_sample) && !is.na(first_sample)) {
    first_sample - 1L
  } else {
    length(lines)
  }
  if (block_end < series_start) {
    stop("Series SOFT has an invalid SERIES/SAMPLE block order.")
  }
  series_block <- lines[series_start:block_end]
  series_lines <- grep(
    "^\\^SERIES[[:space:]]*=", series_block, value = TRUE
  )
  if (length(series_lines) != 1L) {
    stop("Series SOFT inventory requires exactly one ^SERIES record.")
  }
  recorded_accession <- sub(
    "^\\^SERIES[[:space:]]*=[[:space:]]*\\\"?([^\\\"]+)\\\"?[[:space:]]*$",
    "\\1", series_lines[[1L]], perl = TRUE
  )
  if (!identical(recorded_accession, accession)) {
    stop(
      "SOFT Series accession ", recorded_accession,
      " does not match requested accession ", accession, "."
    )
  }
  supplementary_lines <- grep(
    "^!Series_supplementary_file[[:space:]]*=",
    series_block, value = TRUE
  )
  raw_values <- sub(
    "^!Series_supplementary_file[[:space:]]*=[[:space:]]*",
    "", supplementary_lines
  )
  parsed <- lapply(
    raw_values,
    normalize_ncbi_geo_supplementary_url,
    accession = accession, provenance = "series_soft"
  )
  audit <- data.frame(
    position = seq_along(raw_values),
    raw_value = raw_values,
    normalized_url = vapply(
      parsed, function(x) x$url, character(1)
    ),
    file_name = vapply(
      parsed, function(x) x$file_name, character(1)
    ),
    parse_status = vapply(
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
    provenance = rep("series_soft", length(parsed)),
    stringsAsFactors = FALSE
  )
  accepted <- which(vapply(parsed, `[[`, logical(1), "valid"))
  inventory <- if (length(accepted)) {
    data.frame(
      raw_url = vapply(parsed[accepted], `[[`, character(1), "raw_url"),
      url = vapply(parsed[accepted], `[[`, character(1), "url"),
      file_name = vapply(
        parsed[accepted], `[[`, character(1), "file_name"
      ),
      provenance = rep("series_soft", length(accepted)),
      stringsAsFactors = FALSE
    )
  } else {
    empty_supplementary_inventory()
  }
  if (nrow(inventory)) {
    duplicate <- duplicated(inventory$url)
    if (any(duplicate)) {
      duplicate_urls <- inventory$url[duplicate]
      audit$parse_status[
        audit$normalized_url %in% duplicate_urls &
          duplicated(audit$normalized_url)
      ] <- "accepted_duplicate"
      audit$reason[
        audit$normalized_url %in% duplicate_urls &
          duplicated(audit$normalized_url)
      ] <- "duplicate_url_deduplicated"
      inventory <- inventory[!duplicate, , drop = FALSE]
      rownames(inventory) <- NULL
    }
  }
  list(
    accession = accession,
    inventory = inventory,
    audit = audit,
    status = if (nrow(inventory)) "available" else "not_available",
    candidate_count = nrow(inventory)
  )
}

read_series_soft_supplementary_inventory <- function(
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
    stop("SOFT supplementary reader dependencies must be functions.")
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
  parse_series_soft_supplementary_inventory(
    header, expected_series_accession
  )
}

retrieve_directory_supplementary_inventory <- function(
    accession, listing_fn) {
  if (!is.function(listing_fn)) {
    stop("Directory supplementary inventory requires a listing function.")
  }
  directory_url <- geo_supplementary_directory_url(accession)
  response <- tryCatch(listing_fn(directory_url), error = identity)
  if (inherits(response, "error")) {
    detail <- gsub("[\t\r\n]+", " ", conditionMessage(response))
    access_status <- if (inherits(
      response, "sop_geo_external_access_failure"
    )) {
      "connection_failed"
    } else if (grepl("403|Forbidden", detail, ignore.case = TRUE)) {
      "http_403"
    } else if (grepl("timed? out|timeout", detail, ignore.case = TRUE)) {
      "timeout"
    } else if (grepl(
      "connect|resolve|network|SSL|TLS", detail, ignore.case = TRUE
    )) {
      "connection_failed"
    } else {
      "request_failed"
    }
    return(list(
      inventory = empty_supplementary_inventory(),
      audit = data.frame(
        position = integer(), raw_value = character(),
        normalized_url = character(), file_name = character(),
        parse_status = character(), reason = character(),
        provenance = character(), stringsAsFactors = FALSE
      ),
      request_status = "failed", response_status = "error",
      access_status = access_status, parse_outcome = "not_parsed",
      response_row_count = 0L, error_detail = detail,
      directory_url = directory_url
    ))
  }
  file_names <- trimws(as.character(unlist(response, use.names = FALSE)))
  file_names <- file_names[!is.na(file_names) & nzchar(file_names)]
  raw_urls <- paste0(directory_url, file_names)
  parsed <- lapply(
    raw_urls,
    normalize_ncbi_geo_supplementary_url,
    accession = accession, provenance = "directory"
  )
  audit <- data.frame(
    position = seq_along(raw_urls),
    raw_value = raw_urls,
    normalized_url = vapply(
      parsed, function(x) x$url, character(1)
    ),
    file_name = vapply(
      parsed, function(x) x$file_name, character(1)
    ),
    parse_status = vapply(
      parsed, function(x) if (isTRUE(x$valid)) "accepted" else "rejected",
      character(1)
    ),
    reason = vapply(parsed, `[[`, character(1), "reason"),
    provenance = rep("directory", length(parsed)),
    stringsAsFactors = FALSE
  )
  accepted <- which(vapply(parsed, `[[`, logical(1), "valid"))
  inventory <- if (length(accepted)) {
    data.frame(
      raw_url = vapply(parsed[accepted], `[[`, character(1), "raw_url"),
      url = vapply(parsed[accepted], `[[`, character(1), "url"),
      file_name = vapply(
        parsed[accepted], `[[`, character(1), "file_name"
      ),
      provenance = rep("directory", length(accepted)),
      stringsAsFactors = FALSE
    )
  } else {
    empty_supplementary_inventory()
  }
  if (nrow(inventory)) {
    inventory <- inventory[!duplicated(inventory$url), , drop = FALSE]
    rownames(inventory) <- NULL
  }
  list(
    inventory = inventory, audit = audit,
    request_status = "completed", response_status = "received",
    access_status = if (!length(file_names)) {
      "empty_inventory"
    } else if (nrow(inventory)) {
      "available"
    } else {
      "parse_rejected"
    },
    parse_outcome = if (!length(file_names)) {
      "empty"
    } else if (nrow(inventory) == length(file_names)) {
      "parsed"
    } else {
      "parsed_with_rejections"
    },
    response_row_count = length(file_names), error_detail = NA_character_,
    directory_url = directory_url
  )
}

merge_supplementary_inventories <- function(series_soft_result,
                                             directory_result) {
  if (!is.list(series_soft_result) ||
      !is.data.frame(series_soft_result$inventory) ||
      !is.list(directory_result) ||
      !is.data.frame(directory_result$inventory)) {
    stop("Supplementary merge requires SOFT and directory inventory results.")
  }
  soft <- series_soft_result$inventory
  directory <- directory_result$inventory
  soft_urls <- unique(soft$url)
  directory_urls <- unique(directory$url)
  soft_nonempty <- length(soft_urls) > 0L
  directory_nonempty <- length(directory_urls) > 0L
  soft_access_failed <- identical(
    series_soft_result$status, "access_failed"
  )
  directory_access_failed <- identical(
    directory_result$request_status, "failed"
  )
  merge_status <- if (soft_access_failed && directory_access_failed) {
    "indeterminate_access_failure"
  } else if (soft_nonempty && directory_nonempty &&
                      setequal(soft_urls, directory_urls)) {
    "corroborated"
  } else if (soft_nonempty && !directory_nonempty) {
    "series_soft_fallback"
  } else if (!soft_nonempty && directory_nonempty) {
    "directory_only"
  } else if (soft_nonempty && directory_nonempty) {
    "conflict"
  } else {
    "not_available"
  }
  if (identical(merge_status, "corroborated")) {
    merged <- soft
    merged$provenance <- "series_soft+directory"
    inventory_source <- "series_soft+directory"
  } else if (identical(merge_status, "series_soft_fallback")) {
    merged <- soft
    inventory_source <- "series_soft"
  } else if (identical(merge_status, "directory_only")) {
    merged <- directory
    inventory_source <- "directory"
  } else if (identical(merge_status, "conflict")) {
    merged <- rbind(soft, directory)
    all_urls <- unique(merged$url)
    merged <- do.call(rbind, lapply(all_urls, function(url) {
      rows <- merged[merged$url == url, , drop = FALSE]
      rows <- rows[1L, , drop = FALSE]
      rows$provenance <- paste(
        sort(unique(merged$provenance[merged$url == url])),
        collapse = "+"
      )
      rows
    }))
    rownames(merged) <- NULL
    inventory_source <- "conflicting_sources"
  } else if (identical(merge_status, "indeterminate_access_failure")) {
    merged <- empty_supplementary_inventory()
    inventory_source <- "indeterminate"
  } else {
    merged <- empty_supplementary_inventory()
    inventory_source <- "none"
  }
  list(
    inventory = merged,
    inventory_status = merge_status,
    inventory_source = inventory_source,
    conflict_status = if (identical(merge_status, "conflict")) {
      "conflict"
    } else {
      "none"
    },
    blocked = merge_status %in% c(
      "conflict", "indeterminate_access_failure"
    ),
    series_soft_candidate_count = nrow(soft),
    directory_candidate_count = nrow(directory),
    series_soft_urls = soft_urls,
    directory_urls = directory_urls
  )
}

build_supplementary_inventory_evidence <- function(
    merge_result, directory_result, selected_candidate = NA_character_) {
  if (!is.list(merge_result) || !is.list(directory_result)) {
    stop("Supplementary inventory evidence requires merge results.")
  }
  selected_candidate <- as.character(selected_candidate)
  if (length(selected_candidate) != 1L) {
    stop("Selected supplementary candidate must be scalar.")
  }
  summary <- data.frame(
    record_type = "summary",
    inventory_source = merge_result$inventory_source,
    series_soft_candidate_count = merge_result$series_soft_candidate_count,
    directory_candidate_count = merge_result$directory_candidate_count,
    inventory_merge_status = merge_result$inventory_status,
    inventory_conflict_status = merge_result$conflict_status,
    directory_request_status = directory_result$request_status,
    directory_response_status = directory_result$response_status,
    directory_access_status = directory_result$access_status,
    directory_parse_outcome = directory_result$parse_outcome,
    file_name = NA_character_, raw_url = NA_character_,
    normalized_url = NA_character_, candidate_provenance = NA_character_,
    selected_candidate_provenance = NA_character_,
    stringsAsFactors = FALSE
  )
  inventory <- merge_result$inventory
  if (!nrow(inventory)) return(summary)
  selected_provenance <- rep(NA_character_, nrow(inventory))
  if (!is.na(selected_candidate) && nzchar(selected_candidate)) {
    selected_provenance[
      inventory$file_name == selected_candidate
    ] <- inventory$provenance[inventory$file_name == selected_candidate]
  }
  candidates <- data.frame(
    record_type = "candidate",
    inventory_source = rep(merge_result$inventory_source, nrow(inventory)),
    series_soft_candidate_count = rep(
      merge_result$series_soft_candidate_count, nrow(inventory)
    ),
    directory_candidate_count = rep(
      merge_result$directory_candidate_count, nrow(inventory)
    ),
    inventory_merge_status = rep(
      merge_result$inventory_status, nrow(inventory)
    ),
    inventory_conflict_status = rep(
      merge_result$conflict_status, nrow(inventory)
    ),
    directory_request_status = rep(
      directory_result$request_status, nrow(inventory)
    ),
    directory_response_status = rep(
      directory_result$response_status, nrow(inventory)
    ),
    directory_access_status = rep(
      directory_result$access_status, nrow(inventory)
    ),
    directory_parse_outcome = rep(
      directory_result$parse_outcome, nrow(inventory)
    ),
    file_name = inventory$file_name,
    raw_url = inventory$raw_url,
    normalized_url = inventory$url,
    candidate_provenance = inventory$provenance,
    selected_candidate_provenance = selected_provenance,
    stringsAsFactors = FALSE
  )
  rbind(summary, candidates)
}

read_series_soft_membership <- function(path, expected_series_accession,
                                        connection_factory_fn = function(x) {
                                          if (grepl("\\.gz$", x, ignore.case = TRUE)) {
                                            gzfile(x, open = "rt")
                                          } else {
                                            file(x, open = "rt")
                                          }
                                        },
                                        read_lines_fn = readLines,
                                        chunk_size = 10000L) {
  if (!is.function(connection_factory_fn) || !is.function(read_lines_fn)) {
    stop("SOFT reader dependencies must be functions.")
  }
  con <- connection_factory_fn(path)
  on.exit(try(close(con), silent = TRUE), add = TRUE)
  series_lines <- character()
  header <- character()
  before_first_sample <- TRUE
  repeat {
    chunk <- read_lines_fn(con, n = chunk_size, warn = FALSE)
    if (!length(chunk)) break
    series_lines <- c(
      series_lines,
      grep("^\\^SERIES[[:space:]]*=", chunk, value = TRUE)
    )
    if (isTRUE(before_first_sample)) {
      first_sample <- grep("^\\^SAMPLE[[:space:]]*=", chunk)[1L]
      if (length(first_sample) && !is.na(first_sample)) {
        if (first_sample > 1L) {
          header <- c(header, chunk[seq_len(first_sample - 1L)])
        }
        before_first_sample <- FALSE
      } else {
        header <- c(header, chunk)
      }
    }
  }
  validate_series_soft_membership_header(
    series_lines, header, expected_series_accession
  )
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
    role = "observed", source = "mapped_supplementary_expression",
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
    role = "expected", source = "Series_SOFT_header",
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

combine_expected_sample_coverage_reports <- function(audits) {
  if (!length(audits)) return(data.frame())
  reports <- lapply(audits, build_expected_sample_coverage_report)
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
                              coverage_audits = list(), study_class = NULL) {
  list(
    outcome = outcome, status = status, detail = detail,
    selected = isTRUE(selected), source = source, source_name = source_name,
    expr = expr, sample_metadata = sample_metadata,
    feature_annotation = feature_annotation, platform_id = platform_id,
    object_type = object_type, assay_name = assay_name,
    ncbi_object = ncbi_object, ncbi_payload = ncbi_payload,
    coverage_audits = coverage_audits, study_class = study_class
  )
}

run_ncbi_expected_sample_gates <- function(expected_gsm, raw_count_url,
                                           read_header_fn,
                                           retrieve_ncbi_fn,
                                           extract_payload_fn) {
  for (callback in list(read_header_fn, retrieve_ncbi_fn, extract_payload_fn)) {
    if (!is.function(callback)) stop("NCBI gate dependencies must be functions.")
  }
  header_result <- tryCatch(read_header_fn(raw_count_url), error = identity)
  if (inherits(header_result, "error")) {
    return(make_route_result(
      "blocked",
      if (inherits(
        header_result, "sop_geo_external_access_failure"
      )) "EXTERNAL_ACCESS_FAILURE" else "coverage_probe_failed",
      conditionMessage(header_result)
    ))
  }
  header_audit <- tryCatch(
    parse_ncbi_standardized_count_header(header_result), error = identity
  )
  if (inherits(header_audit, "error")) {
    return(make_route_result(
      "blocked", "coverage_probe_failed", conditionMessage(header_audit)
    ))
  }
  gate1 <- audit_expected_sample_coverage(
    expected_gsm, header_audit$observed, gate = "gate1_header"
  )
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

  ncbi_object <- tryCatch(retrieve_ncbi_fn(), error = identity)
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
  ncbi_payload <- tryCatch(extract_payload_fn(ncbi_object), error = identity)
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
                                         write_tsv_fn,
                                         ncbi_available = TRUE,
                                         ncbi_attempted = TRUE,
                                         supplementary_available = NA,
                                         series_matrix_available = NA) {
  if (length(coverage_audits)) {
    write_tsv_fn(
      combine_expected_sample_coverage_reports(coverage_audits),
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

dispatch_rnaseq_source_routes <- function(ncbi_result,
                                          accept_ncbi_fn,
                                          supplementary_route_fn,
                                          series_matrix_route_fn,
                                          blocked_failure_fn) {
  callbacks <- list(
    accept_ncbi_fn, supplementary_route_fn, series_matrix_route_fn,
    blocked_failure_fn
  )
  if (!all(vapply(callbacks, is.function, logical(1)))) {
    stop("RNA-seq route dispatcher dependencies must be functions.")
  }
  if (identical(ncbi_result$outcome, "blocked")) {
    blocked_failure_fn(ncbi_result)
    return(ncbi_result)
  }
  if (identical(ncbi_result$outcome, "available")) {
    accepted <- tryCatch(accept_ncbi_fn(ncbi_result), error = identity)
    if (inherits(accepted, "error")) {
      accepted <- make_route_result(
        "blocked", "validation_failed", conditionMessage(accepted),
        ncbi_object = ncbi_result$ncbi_object,
        ncbi_payload = ncbi_result$ncbi_payload,
        coverage_audits = ncbi_result$coverage_audits
      )
    }
    if (identical(accepted$outcome, "blocked")) {
      blocked_failure_fn(accepted)
    }
    return(accepted)
  }
  fallback_eligible_rejection <-
    identical(ncbi_result$outcome, "rejected") &&
    identical(
      ncbi_result$status,
      "rejected_incomplete_authoritative_coverage"
    )
  if (!identical(ncbi_result$outcome, "unavailable") &&
      !isTRUE(fallback_eligible_rejection)) {
    stop("RNA-seq dispatcher received an invalid NCBI route outcome.")
  }
  supplementary <- tryCatch(supplementary_route_fn(), error = identity)
  if (inherits(supplementary, "error")) {
    supplementary <- make_route_result(
      "blocked", "supplementary_route_failed",
      conditionMessage(supplementary)
    )
  }
  if (identical(supplementary$outcome, "selected") ||
      identical(supplementary$outcome, "blocked")) {
    return(supplementary)
  }
  series <- tryCatch(series_matrix_route_fn(), error = identity)
  if (inherits(series, "error")) {
    series <- make_route_result(
      "blocked", "series_matrix_route_failed", conditionMessage(series)
    )
  }
  series
}

select_unique_validated_supplementary <- function(candidate_results) {
  if (!is.list(candidate_results)) {
    stop("Supplementary candidate results must be a list.")
  }
  if (!length(candidate_results)) {
    return(list(status = "not_available", selected_candidate = NA_character_,
                valid_candidates = character()))
  }
  candidate_names <- names(candidate_results)
  if (is.null(candidate_names) || any(!nzchar(candidate_names)) ||
      anyDuplicated(candidate_names)) {
    stop("Supplementary candidate results require unique non-empty names.")
  }
  valid_candidates <- candidate_names[vapply(
    candidate_results, function(x) is.list(x) && isTRUE(x$valid), logical(1)
  )]
  if (length(valid_candidates) > 1L) {
    return(list(
      status = "ambiguous", selected_candidate = NA_character_,
      valid_candidates = valid_candidates
    ))
  }
  if (length(valid_candidates) == 1L) {
    return(list(
      status = "accepted", selected_candidate = valid_candidates[[1L]],
      valid_candidates = valid_candidates
    ))
  }
  list(
    status = "validation_failed", selected_candidate = NA_character_,
    valid_candidates = character()
  )
}

write_rnaseq_early_provenance <- function(provenance, evidence_paths,
                                          write_tsv_fn, write_lines_fn) {
  required <- c(
    "package_versions", "api_capabilities", "advisory", "early_session_info"
  )
  if (!all(required %in% names(provenance))) {
    stop("Early provenance object is incomplete.")
  }
  required_paths <- c(
    "package_versions", "geoquery_api_capabilities", "rnaseq_advisory",
    "early_session_info"
  )
  if (!all(required_paths %in% names(evidence_paths))) {
    stop("Early provenance paths are incomplete.")
  }
  write_tsv_fn(provenance$package_versions, evidence_paths$package_versions)
  write_tsv_fn(provenance$api_capabilities,
               evidence_paths$geoquery_api_capabilities)
  write_tsv_fn(provenance$advisory, evidence_paths$rnaseq_advisory)
  write_lines_fn(provenance$early_session_info,
                 evidence_paths$early_session_info)
  invisible(evidence_paths[required_paths])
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
  output <- suppressWarnings(system2(
    "sha256sum", shQuote(path), stdout = TRUE, stderr = TRUE
  ))
  status <- attr(output, "status")
  if (!is.null(status) && status != 0L) {
    stop("sha256sum failed for project artifact.")
  }
  checksum <- strsplit(output[[1L]], "[[:space:]]+")[[1L]][[1L]]
  checksum <- tolower(checksum)
  if (!grepl("^[0-9a-f]{64}$", checksum)) {
    stop("sha256sum returned a non-canonical digest.")
  }
  checksum
}

capture_current_script <- function(project_root) {
  script_args <- grep(
    "^--file=", commandArgs(trailingOnly = FALSE), value = TRUE
  )
  candidates <- c(
    if (length(script_args)) sub("^--file=", "", script_args[[1L]]) else NULL,
    file.path(getwd(), CURRENT_SCRIPT_FILENAME),
    CURRENT_SCRIPT_FILENAME
  )
  candidates <- unique(candidates[
    basename(candidates) == CURRENT_SCRIPT_FILENAME & file.exists(candidates)
  ])
  if (!length(candidates)) {
    stop("Could not resolve the current SOP executable for machine identity.")
  }
  source_path <- normalizePath(
    candidates[[1L]], winslash = "/", mustWork = TRUE
  )
  script_dir <- file.path(project_root, "04_scripts")
  dir.create(script_dir, recursive = TRUE, showWarnings = FALSE)
  destination <- file.path(script_dir, CURRENT_SCRIPT_FILENAME)
  if (!isTRUE(file.copy(source_path, destination, overwrite = TRUE))) {
    stop("Could not retain the current SOP executable.")
  }
  list(
    filename = CURRENT_SCRIPT_FILENAME,
    sha256 = sha256_file_machine(destination),
    relative_path = file.path("04_scripts", CURRENT_SCRIPT_FILENAME)
  )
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

classify_failure_record <- function(reason, requested_status = NULL) {
  reason <- machine_scalar(reason, "failure reason")
  requested_status <- if (is.null(requested_status)) {
    NA_character_
  } else {
    machine_scalar(requested_status, "requested failure status")
  }
  review <- identical(requested_status, "STOPPED_FOR_REVIEW") ||
    grepl(
      paste(
        c(
          "manual scientific review", "scientific review is required",
          "stopped for review", "requires review before"
        ),
        collapse = "|"
      ),
      reason, ignore.case = TRUE
    )
  external <- grepl(
    paste(
      c(
        "could not resolve host", "timed? out", "connection",
        "cannot open.*url", "failed to download", "external access",
        "http[^[:alnum:]]*[45][0-9][0-9]", "network"
      ),
      collapse = "|"
    ),
    reason, ignore.case = TRUE
  )
  environment <- grepl(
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
    "ncbi_uniform_counts>validated_supplementary_table>series_matrix",
    "TRUE",
    as.character(STOP_WHEN_UNCERTAIN),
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
    "The existing stop-when-uncertain policy.",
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
    annotation_reference_status = machine_scalar(
      annotation_reference_status, "annotation reference status"
    ),
    annotation_reference_id = machine_optional_scalar(
      annotation_reference_id, "annotation reference ID"
    ),
    annotation_reference_release = machine_optional_scalar(
      annotation_reference_release, "annotation reference release"
    ),
    gene_level_status =
      machine_scalar(gene_level_status, "gene-level status"),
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

validate_readme_machine_consistency <- function(
    project_root, manifest, readme_path) {
  display_count <- function(value) {
    format(
      as.integer(value), big.mark = ",", scientific = FALSE, trim = TRUE
    )
  }
  display_technology <- function(value) {
    switch(
      value, rnaseq = "RNA-seq", microarray = "Microarray",
      stop("README validation received an unsupported technology.")
    )
  }
  display_scale <- function(value) {
    switch(
      value,
      rnaseq_raw_counts = "Raw counts",
      microarray_processed_log_like =
        "Processed microarray values on a log-like scale",
      processed_log_like = "Processed values on a log-like scale",
      rnaseq_tpm = "TPM abundance values",
      rnaseq_fpkm = "FPKM abundance values",
      rnaseq_rpkm = "RPKM abundance values",
      rnaseq_cpm = "CPM abundance values",
      rnaseq_vst = "Variance-stabilized abundance values",
      rnaseq_rlog = "Regularized-log abundance values",
      "Deposited processed expression values"
    )
  }
  display_source <- function(source_type, source_name, scale) {
    source_name <- basename(gsub("\\\\", "/", source_name))
    switch(
      source_type,
      ncbi_uniform_counts =
        "NCBI uniformly computed RNA-seq count matrix",
      validated_supplementary_table = paste0(
        if (identical(scale, "rnaseq_raw_counts")) {
          "Author-supplied raw gene-count matrix"
        } else {
          "Author-supplied expression matrix"
        },
        " (", gsub("\\|", "/", source_name), ")"
      ),
      series_matrix = paste0(
        "Processed GEO Series Matrix (",
        gsub("\\|", "/", source_name), ")"
      ),
      stop("README validation received an unsupported selected source.")
    )
  }
  lines <- readLines(readme_path, warn = FALSE, encoding = "UTF-8")
  if (!length(lines) ||
      !identical(lines[[1L]], paste0("# ", manifest$accession[[1L]]))) {
    stop("README accession does not match the run manifest.")
  }
  table_lines <- lines[grepl("^\\| [^|]+ \\| .+ \\|$", lines)]
  table_lines <- table_lines[!grepl("^\\|---", table_lines)]
  table_content <- sub(" \\|$", "", sub("^\\| ", "", table_lines))
  split_rows <- strsplit(table_content, " \\| ")
  fields <- vapply(split_rows, `[[`, character(1), 1L)
  values <- vapply(split_rows, `[[`, character(1), 2L)
  summary <- stats::setNames(values, fields)
  expect_value <- function(field, value) {
    if (!field %in% names(summary) || !identical(summary[[field]], value)) {
      stop("README ", field, " does not match the run manifest.")
    }
  }
  expect_value("Pipeline version", manifest$pipeline_version[[1L]])
  expect_value("Run ID", manifest$run_id[[1L]])
  expect_value("Run status", manifest$run_status[[1L]])
  expect_value(
    "Action required",
    if (identical(manifest$action_required_code[[1L]],
                  "MANUAL_SCIENTIFIC_REVIEW") &&
        identical(manifest$run_status[[1L]], "SUCCESS")) {
      paste0(
        "Provide the approved annotation reference and rerun if a ",
        "standardized gene-level matrix is required."
      )
    } else {
      action_required_text(manifest$action_required_code[[1L]])
    }
  )
  if (!is.na(manifest$technology[[1L]])) {
    expect_value(
      "Technology", display_technology(manifest$technology[[1L]])
    )
  }
  if (!is.na(manifest$selected_source_type[[1L]])) {
    expect_value(
      "Selected source",
      display_source(
        manifest$selected_source_type[[1L]],
        manifest$selected_source_name[[1L]],
        manifest$expression_scale[[1L]]
      )
    )
  }
  if (!is.na(manifest$expression_scale[[1L]])) {
    expect_value(
      "Expression scale",
      display_scale(manifest$expression_scale[[1L]])
    )
  }
  if (identical(manifest$sample_mapping_status[[1L]], "COMPLETE")) {
    expect_value("Sample mapping", "Complete one-to-one match to GEO metadata")
  }
  if (!is.na(manifest$feature_row_count[[1L]]) &&
      !is.na(manifest$sample_count[[1L]])) {
    expect_value(
      "Feature-level matrix",
      paste0(
        "Generated (",
        display_count(manifest$feature_row_count[[1L]]),
        " features × ",
        display_count(manifest$sample_count[[1L]]), " samples)"
      )
    )
  }
  if (identical(manifest$gene_level_status[[1L]], "GENERATED")) {
    expect_value(
      "Gene-level matrix",
      paste0(
        "Generated (",
        display_count(manifest$gene_row_count[[1L]]),
        " features × ",
        display_count(manifest$sample_count[[1L]]), " samples)"
      )
    )
  } else if (identical(manifest$run_status[[1L]], "SUCCESS")) {
    expect_value("Gene-level matrix", "Not generated")
  }
  if (identical(manifest$annotation_reference_status[[1L]], "AVAILABLE")) {
    expected <- if (identical(
      manifest$annotation_reference_release[[1L]], "110"
    )) {
      "Ensembl release 110 fixed reference"
    } else {
      "Fixed annotation reference"
    }
    expect_value("Annotation reference", expected)
  } else if (identical(manifest$run_status[[1L]], "SUCCESS")) {
    expect_value("Annotation reference", "No fixed annotation reference used")
  }
  invisible(TRUE)
}

canonical_tsv_matches_serialization <- function(data, path) {
  temporary <- tempfile("machine_record_", fileext = ".tsv")
  on.exit(unlink(temporary, force = TRUE), add = TRUE)
  write_canonical_tsv(data, temporary)
  identical(
    readBin(path, what = "raw", n = file.info(path)$size),
    readBin(temporary, what = "raw", n = file.info(temporary)$size)
  )
}

validate_machine_record_schema <- function(project_root, accession,
                                           check_readme = TRUE) {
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
  record_paths <- list(
    manifest = canonical_paths[["run_manifest"]],
    qc = canonical_paths[["qc_summary"]],
    configuration = canonical_paths[["configuration_snapshot"]],
    inventory = canonical_paths[["artifact_inventory"]]
  )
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
  one_of(
    manifest$annotation_reference_status,
    c("AVAILABLE", "MISSING_REQUIRED", "NOT_APPLICABLE", "NOT_EVALUATED"),
    "annotation-reference status"
  )
  one_of(
    manifest$gene_level_status,
    c(
      "GENERATED", "NOT_APPLICABLE", "NOT_GENERATED_MISSING_REFERENCE",
      "NOT_EVALUATED"
    ),
    "gene-level status"
  )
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
    if (anyNA(manifest[c(
      "technology", "expression_scale", "selected_source_type",
      "selected_source_name", "sample_count", "feature_row_count"
    )])) {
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
    stop("Artifact inventory contains a prohibited v0.6.3 record.")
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
    if (self[[i]]) next
    if (!grepl("^[0-9a-f]{64}$", inventory$sha256[[i]]) ||
        !identical(sha256_file_machine(path), inventory$sha256[[i]])) {
      stop("Artifact SHA-256 validation failed: ", relative_path)
    }
    actual_size <- format(
      file.info(path)$size, scientific = FALSE, trim = TRUE, digits = 22
    )
    if (!identical(actual_size, inventory$size_bytes[[i]])) {
      stop("Artifact size validation failed: ", relative_path)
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
  for (name in names(records)) {
    if (!canonical_tsv_matches_serialization(
      records[[name]], record_paths[[name]]
    )) {
      stop("Canonical ", name, " serialization is not deterministic.")
    }
  }
  if (isTRUE(check_readme)) {
    validate_readme_machine_consistency(
      project_root, manifest, file.path(project_root, manifest$readme_path)
    )
  }
  invisible(list(
    run_manifest = manifest, qc_summary = qc,
    configuration_snapshot = configuration,
    artifact_inventory = inventory
  ))
}

build_failure_readme <- function(
    gse_id, pipeline_version, run_id, reason, project_dir,
    failed_stage = NULL, run_status = NULL,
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
  classification <- classify_failure_record(reason, run_status)
  reason <- gsub("\\|", "/", classification$note)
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
    paste0("| Reason | ", reason, " |"),
    paste0("| Action required | ", action_required, " |"),
    "",
    "## What Happened",
    "",
    reason,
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

write_failure_machine_records <- function(
    failure_context, project_root, classification) {
  paths <- failure_context$evidence_paths
  gse_id <- failure_context$gse_id
  project_root <- normalizePath(
    project_root, winslash = "/", mustWork = TRUE
  )
  if (!file.exists(paths$configuration_snapshot)) {
    write_canonical_tsv(
      build_configuration_snapshot(gse_id),
      paths$configuration_snapshot
    )
  }
  if (!file.exists(paths$final_session_info)) {
    writeLines(
      utils::capture.output(sessionInfo()), paths$final_session_info,
      useBytes = TRUE
    )
  }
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
  if (!file.exists(paths$artifact_inventory)) {
    writeLines(character(), paths$artifact_inventory, useBytes = TRUE)
  }
  writeLines(
    build_failure_readme(
      gse_id = gse_id,
      pipeline_version = failure_context$pipeline_version,
      run_id = failure_context$run_id,
      reason = classification$note,
      project_dir = project_root,
      failed_stage = classification$failure_stage,
      run_status = classification$run_status,
      action_required_code = classification$action_required_code
    ),
    file.path(project_root, "README.md"),
    useBytes = TRUE
  )
  inventory <- build_artifact_inventory(
    project_root, gse_id, classification$run_status,
    paths$artifact_inventory
  )
  write_canonical_tsv(inventory, paths$artifact_inventory)
  validate_machine_record_schema(project_root, gse_id)
  invisible(list(
    run_manifest = manifest, qc_summary = qc,
    artifact_inventory = inventory
  ))
}

finalize_failed_run <- function(failure_context, close_logging_fn,
                                now_fn = Sys.time,
                                file_rename_fn = file.rename) {
  if (!is.environment(failure_context)) {
    stop("failure_context must be an environment.")
  }
  if (!is.function(close_logging_fn) || !is.function(now_fn) ||
      !is.function(file_rename_fn)) {
    stop("Failure-coordinator dependencies must be functions.")
  }
  logging_closed <- FALSE
  close_logging_once <- function() {
    if (!isTRUE(logging_closed)) {
      close_logging_fn()
      logging_closed <<- TRUE
    }
    invisible(TRUE)
  }
  on.exit(try(close_logging_once(), silent = TRUE), add = TRUE)
  if (isTRUE(failure_context$run_success)) {
    close_logging_once()
    return(invisible(NULL))
  }
  if (isTRUE(failure_context$failure_finalized)) return(invisible(NULL))
  failure_context$failure_finalized <- TRUE
  paths <- failure_context$evidence_paths
  project_dir <- failure_context$project_dir
  if (!dir.exists(project_dir)) {
    close_logging_once()
    return(invisible(NULL))
  }

  try(failure_context$failure_log_fn(), silent = TRUE)
  unlink(c(paths$running, paths$success), force = TRUE)
  dir.create(dirname(paths$run_manifest), recursive = TRUE,
             showWarnings = FALSE)
  failure_time <- now_fn()
  failure_context$run_completed_at <- failure_time
  classification <- classify_failure_record(
    failure_context_value(
      failure_context, "failure_reason",
      "The pipeline stopped during execution."
    ),
    failure_context_value(failure_context, "requested_run_status", NULL)
  )
  writeLines(
    c(
      paste0("status: ", classification$run_status),
      paste0("pipeline: ", failure_context$pipeline_name, " v",
             failure_context$pipeline_version),
      paste0("gse_id: ", failure_context$gse_id),
      paste0("run_id: ", failure_context$run_id),
      paste0("time: ", format(failure_time, "%Y-%m-%d %H:%M:%S %Z")),
      "error_message: Review the canonical run manifest, QC summary and run log."
    ),
    paths$failed, useBytes = TRUE
  )
  close_logging_once()
  write_failure_machine_records(
    failure_context, project_dir, classification
  )
  retained_dir <- NULL
  if (isTRUE(failure_context$preserve_failed_runs)) {
    moved <- isTRUE(file_rename_fn(project_dir, failure_context$failed_dir))
    retained_dir <- if (moved) failure_context$failed_dir else project_dir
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
validate_gse_id <- function(x) {
  if (!is.character(x) || length(x) != 1L || is.na(x)) {
    stop("gse_id must be one character value, for example 'GSE31056'.")
  }
  x <- toupper(trimws(x))
  if (!grepl("^GSE[0-9]+$", x)) {
    stop("Invalid GEO Series accession: ", x)
  }
  x
}

gse_id <- validate_gse_id(gse_id)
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
  early_session_info = file.path(
    dirs$manifest, paste0(gse_id, "_sessionInfo.txt")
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
  series_soft_supplementary_audit = file.path(
    dirs$manifest,
    paste0(gse_id, "_Series_SOFT_supplementary_audit.tsv")
  ),
  directory_supplementary_audit = file.path(
    dirs$manifest,
    paste0(gse_id, "_directory_supplementary_audit.tsv")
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

write_status("RUNNING", extra = paste0("target: ", final_project_dir))

logging_active <- FALSE
log_con <- NULL
close_logging <- function() {
  if (isTRUE(logging_active)) {
    try(sink(type = "message"), silent = TRUE)
    try(sink(type = "output"), silent = TRUE)
    try(close(log_con), silent = TRUE)
    logging_active <<- FALSE
  }
  invisible(TRUE)
}

script_identity <- capture_current_script(project_dir)
failure_context <- new.env(parent = emptyenv())
failure_context$pipeline_name <- PIPELINE_NAME
failure_context$pipeline_version <- PIPELINE_VERSION
failure_context$script_filename <- script_identity$filename
failure_context$script_sha256 <- script_identity$sha256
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
failure_context$failure_finalized <- FALSE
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
      finalize_failed_run(failure_context, close_logging),
      silent = TRUE
    )
  } else {
    close_logging()
  }
}, add = TRUE)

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

write_canonical_tsv(
  build_configuration_snapshot(gse_id),
  evidence_paths$configuration_snapshot
)
writeLines(
  utils::capture.output(sessionInfo()), evidence_paths$final_session_info,
  useBytes = TRUE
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

# ============================================================================
# SECTION 2. DEPENDENCIES AND GEOQUERY API VALIDATION
# ============================================================================
#
# PURPOSE
#   Confirm that the R environment can support the workflow before downloading
#   or interpreting GEO data.
#
# NORMAL MODE
#   UPDATE_PIPELINE_PACKAGES is FALSE. Missing approved packages are installed,
#   but packages already present are not upgraded. Their actual versions are
#   recorded for provenance.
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
cran_packages <- c("data.table", "readxl")
bioc_packages <- c("GEOquery", "Biobase", "SummarizedExperiment")
required_packages <- c(cran_packages, bioc_packages)
version_tracked_packages <- unique(c("BiocManager", required_packages))

package_is_available <- function(pkg) {
  requireNamespace(pkg, quietly = TRUE)
}

get_package_versions <- function(packages) {
  data.frame(
    package = packages,
    version = vapply(
      packages,
      function(pkg) {
        if (requireNamespace(pkg, quietly = TRUE)) {
          as.character(utils::packageVersion(pkg))
        } else {
          NA_character_
        }
      },
      character(1)
    ),
    stringsAsFactors = FALSE
  )
}

ensure_biocmanager <- function() {
  if (!requireNamespace("BiocManager", quietly = TRUE)) {
    log_message("INFO", "Installing BiocManager from CRAN.")
    tryCatch(
      utils::install.packages("BiocManager", repos = "https://cloud.r-project.org"),
      error = function(e) {
        stop("Failed to install BiocManager. ", conditionMessage(e))
      }
    )
  }
  if (!requireNamespace("BiocManager", quietly = TRUE)) {
    stop("BiocManager remains unavailable after automatic installation.")
  }
  invisible(TRUE)
}

install_missing_packages <- function(cran, bioc) {
  missing_cran <- cran[!vapply(cran, package_is_available, logical(1))]
  if (length(missing_cran)) {
    log_message("INFO", "Installing missing CRAN package(s): ",
                paste(missing_cran, collapse = ", "))
    tryCatch(
      utils::install.packages(missing_cran, dependencies = NA,
                              repos = "https://cloud.r-project.org"),
      error = function(e) {
        stop("Failed to install CRAN package(s): ",
             paste(missing_cran, collapse = ", "), ". ", conditionMessage(e))
      }
    )
  }

  ensure_biocmanager()
  missing_bioc <- bioc[!vapply(bioc, package_is_available, logical(1))]
  if (length(missing_bioc)) {
    log_message("INFO", "Installing missing Bioconductor package(s): ",
                paste(missing_bioc, collapse = ", "))
    tryCatch(
      BiocManager::install(
        missing_bioc, ask = FALSE, update = FALSE, dependencies = NA
      ),
      error = function(e) {
        stop("Failed to install Bioconductor package(s): ",
             paste(missing_bioc, collapse = ", "), ". ", conditionMessage(e))
      }
    )
  }

  still_missing <- required_packages[
    !vapply(required_packages, package_is_available, logical(1))
  ]
  if (length(still_missing)) {
    stop(
      "The following package(s) are still unavailable after automatic installation: ",
      paste(still_missing, collapse = ", "),
      ". Check internet access, repository settings and installation permissions."
    )
  }
  invisible(TRUE)
}

update_pipeline_packages <- function(cran, bioc) {
  log_message("WARNING", "Package maintenance mode is enabled.")
  log_message("INFO", "Updating only the packages used directly by this SOP: ",
              paste(c(cran, bioc), collapse = ", "))

  if (length(cran)) {
    tryCatch(
      utils::install.packages(cran, dependencies = NA,
                              repos = "https://cloud.r-project.org"),
      error = function(e) {
        stop("Failed while updating CRAN pipeline packages. ", conditionMessage(e))
      }
    )
  }

  ensure_biocmanager()
  if (length(bioc)) {
    tryCatch(
      BiocManager::install(
        bioc,
        ask = FALSE,
        update = FALSE,
        dependencies = NA,
        force = FALSE
      ),
      error = function(e) {
        stop("Failed while updating Bioconductor pipeline packages. ",
             conditionMessage(e))
      }
    )
  }
  invisible(TRUE)
}

# Always make sure required packages exist first.
install_missing_packages(cran_packages, bioc_packages)

package_versions_before_update <- get_package_versions(version_tracked_packages)
before_update_path <- file.path(
  dirs$manifest, paste0(gse_id, "_package_versions_before_update.tsv")
)
after_update_path <- file.path(
  dirs$manifest, paste0(gse_id, "_package_versions_after_update.tsv")
)

if (isTRUE(UPDATE_PIPELINE_PACKAGES)) {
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

  update_pipeline_packages(cran_packages, bioc_packages)
  install_missing_packages(cran_packages, bioc_packages)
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

package_versions <- get_package_versions(version_tracked_packages)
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
bioconductor_version <- if (requireNamespace("BiocManager", quietly = TRUE)) {
  as.character(BiocManager::version())
} else {
  "Not available"
}
package_versions_path <- evidence_paths$package_versions
geoquery_api_path <- evidence_paths$geoquery_api_capabilities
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

sha256_file <- function(path) {
  if (!is.character(path) || length(path) != 1L || is.na(path) ||
      !file.exists(path)) {
    stop("SHA-256 target does not exist: ", path %||% "missing path")
  }
  executable <- Sys.which("sha256sum")
  if (!nzchar(executable)) {
    stop("Required local SHA-256 utility is unavailable: sha256sum")
  }
  output <- suppressWarnings(
    system2(executable, path, stdout = TRUE, stderr = TRUE)
  )
  status <- attr(output, "status")
  if (!is.null(status) && status != 0L) {
    stop("SHA-256 calculation failed for ", path, ": ",
         paste(output, collapse = " "))
  }
  digest <- strsplit(output[[1L]], "[[:space:]]+")[[1L]][[1L]]
  if (!grepl("^[0-9a-f]{64}$", digest)) {
    stop("SHA-256 utility returned an invalid digest for: ", path)
  }
  digest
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
  human <- identical(species, "human")
  stem <- paste0("ensembl110_", species, "_gene_crosswalk")
  list(
    reference_id = ANNOTATION_REFERENCE_ID,
    snapshot_id = paste0(
      "ensembl-r110-", species, "-gene-crosswalk-v1"
    ),
    schema_version = ANNOTATION_REFERENCE_SCHEMA_VERSION,
    ensembl_release = ANNOTATION_REFERENCE_RELEASE,
    species = species,
    dataset = if (human) {
      "hsapiens_gene_ensembl"
    } else {
      "mmusculus_gene_ensembl"
    },
    official_symbol_attribute = if (human) "hgnc_symbol" else "mgi_symbol",
    official_symbol_authority = if (human) "HGNC" else "MGI",
    archive_host = ANNOTATION_REFERENCE_HOST,
    snapshot_path = file.path(reference_root, paste0(stem, ".tsv")),
    manifest_path = file.path(reference_root, paste0(stem, ".manifest.tsv"))
  )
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
  expected_sha256 <- value("file_sha256")
  if (!grepl("^[0-9a-f]{64}$", expected_sha256)) {
    stop("Annotation snapshot manifest SHA-256 is invalid.")
  }
  observed_sha256 <- sha256_file(snapshot_path)
  if (!identical(observed_sha256, expected_sha256)) {
    stop(
      "Annotation snapshot SHA-256 mismatch: expected ", expected_sha256,
      "; observed ", observed_sha256
    )
  }
  list(
    table = manifest,
    values = stats::setNames(manifest$value, manifest$field),
    row_count = row_count,
    file_sha256 = observed_sha256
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

extract_gsm <- function(x) {
  x <- as.character(x)
  m <- regexpr("GSM[0-9]+", toupper(x), perl = TRUE)
  out <- rep(NA_character_, length(x))
  ok <- m > 0
  out[ok] <- regmatches(toupper(x), m)[ok]
  out
}

escape_regex <- function(x) {
  gsub("([][{}()+*^$|\\?.])", "\\\\\\1", x)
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

geo_object_metadata_text <- function(x) {
  entries <- geo_object_metadata_entries(x)
  paste(entries$value, collapse = " ")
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

get_geo_series_objects <- function(accession, destination) {
  directory_url <- geo_series_matrix_directory_url(accession)
  matrix_files <- with_bounded_network_retry(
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
    gpl_result <- tryCatch(
      {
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
      },
      error = identity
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
    raw_count_path, annotation_path, annotation_url, series_object) {
  if (!is_geo_expression_object(series_object)) {
    stop("NCBI count construction requires one locally retrieved GEO Series object.")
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
  series_se <- methods::as(series_object, "SummarizedExperiment")
  object_metadata <- S4Vectors::metadata(series_se)
  object_metadata$genomeInfo <- extract_genome_info(annotation_url)
  object_metadata$created_at <- Sys.time()
  SummarizedExperiment::SummarizedExperiment(
    assays = list(counts = quantifications$quants),
    rowData = quantifications$annotation,
    colData = SummarizedExperiment::colData(series_se),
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
  assay_metadata_text <- ""
  series_assay_metadata_text <- ""
  series_narrative_text <- ""
  direct_assay_metadata_text <- ""
  object_metadata_text <- ""
  matrix_profile <- NULL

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
      processing_text <- paste(unlist(pd[, processing_cols, drop = FALSE]), collapse = " ")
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
      assay_metadata_text, series_assay_metadata_text
    )
    if (nrow(payload$expr) && ncol(payload$expr)) matrix_profile <- profile_matrix(payload$expr)
  }

  platform_lower <- tolower(platform_text)
  processing_lower <- tolower(processing_text)
  direct_assay_lower <- tolower(direct_assay_metadata_text)
  narrative_lower <- tolower(series_narrative_text)
  supplementary_lower <- tolower(paste(supplementary_names, collapse = " "))

  microarray_direct_assay <- grepl(
    "expression profiling by array|microarray|oligonucleotide array|in situ oligonucleotide",
    direct_assay_lower
  )
  rnaseq_direct_assay <- grepl(
    "expression profiling by high throughput sequencing|rna[- ]?seq|transcriptome sequencing",
    direct_assay_lower
  )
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
    direct_assay_metadata = microarray_direct_assay,
    corroborated_series_narrative = microarray_narrative_used,
    platform_signature = microarray_platform,
    matrix_profile = matrix_microarray_like
  )
  rnaseq_categories <- c(
    ncbi_uniform_counts = isTRUE(ncbi_counts_available),
    direct_assay_metadata = rnaseq_direct_assay,
    corroborated_series_narrative = rnaseq_narrative_used,
    quantification_context = rnaseq_quantification_context,
    matrix_profile = matrix_count_like
  )

  evidence <- character()
  if (isTRUE(ncbi_counts_available)) evidence <- c(evidence, "NCBI uniformly computed RNA-seq counts are available")
  if (microarray_direct_assay) evidence <- c(evidence, "Direct GEO assay metadata explicitly identifies expression profiling by array")
  if (rnaseq_direct_assay) evidence <- c(evidence, "Direct GEO assay metadata explicitly identifies expression profiling by sequencing")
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
  metadata_conflict <- microarray_direct_assay && rnaseq_direct_assay

  if (!metadata_conflict && microarray_metadata && microarray_score > rnaseq_score) {
    technology <- "microarray"
  } else if (!metadata_conflict && (rnaseq_metadata || isTRUE(ncbi_counts_available)) &&
             rnaseq_score > microarray_score) {
    technology <- "rnaseq"
  } else if (!metadata_conflict && microarray_score >= 1L &&
             matrix_microarray_like && rnaseq_score == 0L) {
    technology <- "microarray"
  } else if (!metadata_conflict && rnaseq_score >= 2L && microarray_score == 0L) {
    technology <- "rnaseq"
  } else {
    technology <- "unknown"
  }

  chosen_categories <- if (technology == "microarray") microarray_categories else rnaseq_categories
  chosen_metadata <- if (technology == "microarray") microarray_metadata else
    (rnaseq_metadata || isTRUE(ncbi_counts_available))
  confidence <- if (technology == "unknown") {
    "low"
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
    assay_metadata_text = assay_metadata_text,
    series_assay_metadata_text = series_assay_metadata_text,
    direct_assay_metadata_text = direct_assay_metadata_text,
    series_narrative_text = series_narrative_text,
    object_metadata_text = object_metadata_text,
    ncbi_counts_available = isTRUE(ncbi_counts_available)
  )
}

log2_metadata_pattern <- paste0(
  "(^|[^a-z0-9])log[[:space:]_-]*(base[[:space:]_-]*)?2([^a-z0-9]|$)|",
  "(^|[^a-z0-9])base[[:space:]_-]*2[[:space:]_-]*(log|logarithm)",
  "([^a-z0-9]|$)|",
  "(^|[^a-z0-9])logarithm[[:space:]_-]*(to[[:space:]_-]*)?",
  "base[[:space:]_-]*2([^a-z0-9]|$)"
)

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

classify_expression_scale <- function(expr, context_text = "", authoritative_text = "",
                                      source_type = "", technology = "unknown") {
  p <- profile_matrix(expr)
  context <- tolower(context_text)
  authoritative <- tolower(authoritative_text)
  source_type <- tolower(source_type)
  evidence <- character()
  count_shape <- p$integer_fraction >= 0.999 && p$negative_fraction == 0
  nonnegative <- p$negative_fraction == 0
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

  if (source_type == "ncbi_uniform_counts" && count_shape) {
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
    gsm_object <- tryCatch(
      retrieve_gsm_fn(gsm_id, destination),
      error = function(e) e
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

    value_definition <- tryCatch(
      extract_gsm_value_description(gsm_object),
      error = function(e) e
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
#   Begin study-specific investigation: retrieve Series Matrix objects, inspect
#   the supplementary inventory, validate the preferred NCBI RNA-seq link route
#   and apply the Section 4 technology classifier.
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
#   This section records the Series Matrix inventory, supplementary inventory,
#   GPL mode, RNA-seq advisory, NCBI link audit, candidate primary object and
#   technology/confidence evidence.
#
# SAFE STOP
#   Processing stops when the assay is unsupported, direct technology evidence
#   conflicts, technology confidence is inadequate, multiple platforms are
#   unresolved or RNA-seq requires an unavailable API. No expression source is
#   finalized in this section.
# ----------------------------------------------------------------------------
log_message("INFO", "Downloading GEO Series Matrix metadata/expression objects...")
gse_list <- tryCatch(
  get_geo_series_objects(gse_id, dirs$source),
  error = function(e) {
    if (inherits(e, "sop_geo_external_access_failure")) stop(e)
    log_message("ERROR", "getGEO failed: ", conditionMessage(e))
    NULL
  }
)
if (is.null(gse_list)) gse_list <- list()
geo_gpl_annotation_mode <- attr(gse_list, "sop_gpl_annotation_mode") %||%
  "SeriesMatrix_unavailable"
log_message("INFO", "GEO GPL annotation mode: ", geo_gpl_annotation_mode)

log_message("INFO", "Retrieving full-Series SOFT discovery evidence...")
soft_path <- NA_character_
series_soft_fetch_error <- NA_character_
series_soft_access_failed <- FALSE
soft_url <- geo_full_series_soft_url(gse_id)
soft_file <- tryCatch(
  download_network_file(
    soft_url, file.path(dirs$source, paste0(gse_id, ".soft.gz")),
    resource_role = "series_soft", logger_fn = network_log
  ),
  error = identity
)
if (inherits(soft_file, "error")) {
  series_soft_access_failed <- inherits(
    soft_file, "sop_geo_external_access_failure"
  )
  series_soft_fetch_error <- gsub(
    "[\t\r\n]+", " ", conditionMessage(soft_file)
  )
  log_message(
    "WARNING", "Could not retrieve full-Series SOFT evidence: ",
    series_soft_fetch_error
  )
} else {
  soft_path <- as.character(soft_file)[1L]
  if (is.na(soft_path) || !nzchar(soft_path) || !file.exists(soft_path)) {
    series_soft_fetch_error <-
      "Series SOFT acquisition did not return an existing local file."
    soft_path <- NA_character_
    log_message("WARNING", series_soft_fetch_error)
  }
}

series_soft_supplementary_result <- if (
  !is.na(soft_path) && file.exists(soft_path)
) {
  tryCatch(
    read_series_soft_supplementary_inventory(soft_path, gse_id),
    error = identity
  )
} else {
  simpleError(series_soft_fetch_error %||% "Series SOFT is unavailable.")
}
if (inherits(series_soft_supplementary_result, "error")) {
  series_soft_inventory_error <- gsub(
    "[\t\r\n]+", " ",
    conditionMessage(series_soft_supplementary_result)
  )
  series_soft_supplementary_result <- list(
    accession = gse_id,
    inventory = empty_supplementary_inventory(),
    audit = data.frame(
      position = integer(), raw_value = character(),
      normalized_url = character(), file_name = character(),
      parse_status = character(), reason = character(),
      provenance = character(), stringsAsFactors = FALSE
    ),
    status = if (isTRUE(series_soft_access_failed)) {
      "access_failed"
    } else {
      "parse_failed"
    },
    candidate_count = 0L,
    error_detail = series_soft_inventory_error
  )
  log_message(
    "WARNING", "Could not parse Series SOFT supplementary inventory: ",
    series_soft_inventory_error
  )
}

log_message("INFO", "Inspecting live supplementary directory inventory...")
directory_url <- geo_supplementary_directory_url(gse_id)
directory_listing_fn <- function(url) {
  with_bounded_network_retry(
    resource_role = "supplementary_directory",
    url = url,
    operation_fn = function(attempt) read_geo_directory_listing_once(url),
    logger_fn = network_log
  )
}
directory_supplementary_result <-
  retrieve_directory_supplementary_inventory(
    gse_id, listing_fn = directory_listing_fn
  )
if (!identical(directory_supplementary_result$access_status, "available")) {
  directory_detail <- directory_supplementary_result$error_detail
  if (is.na(directory_detail) || !nzchar(directory_detail)) {
    directory_detail <- paste0(
      "rows=", directory_supplementary_result$response_row_count,
      "; parse_outcome=", directory_supplementary_result$parse_outcome
    )
  }
  log_message(
    "WARNING", "Supplementary directory inventory status=",
    directory_supplementary_result$access_status, "; ", directory_detail
  )
}

supplementary_inventory_merge <- merge_supplementary_inventories(
  series_soft_supplementary_result, directory_supplementary_result
)
supp_inventory <- supplementary_inventory_merge$inventory
supp_names <- if (nrow(supp_inventory)) {
  supp_inventory$file_name
} else {
  character()
}
selected_candidate_provenance <- NA_character_
write_supplementary_inventory_report <- function(
    selected_candidate = NA_character_) {
  write_tsv(
    build_supplementary_inventory_evidence(
      supplementary_inventory_merge,
      directory_supplementary_result,
      selected_candidate = selected_candidate
    ),
    evidence_paths$supplementary_inventory
  )
}
write_tsv(
  series_soft_supplementary_result$audit,
  evidence_paths$series_soft_supplementary_audit
)
write_tsv(
  directory_supplementary_result$audit,
  evidence_paths$directory_supplementary_audit
)
write_supplementary_inventory_report()
log_message(
  "INFO", "Supplementary inventory merge status=",
  supplementary_inventory_merge$inventory_status,
  "; Series_SOFT_candidates=",
  supplementary_inventory_merge$series_soft_candidate_count,
  "; directory_candidates=",
  supplementary_inventory_merge$directory_candidate_count
)

ncbi_counts_advisory_error <- NA_character_
ncbi_counts_probe_error <- NA_character_
ncbi_counts_probe_access_failure <- FALSE
ncbi_download_links <- if (rnaseq_geoquery_api_available) {
  tryCatch(
    {
      links <- with_bounded_network_retry(
        resource_role = "ncbi_link_inventory",
        url = ncbi_geo_download_page_url(gse_id),
        operation_fn = function(attempt) {
          get_gse_download_page_urls_once(gse_id)
        },
        logger_fn = network_log
      )
      safe_character(unlist(links, use.names = FALSE))
    },
    error = function(e) {
      ncbi_counts_probe_access_failure <<- inherits(
        e, "sop_geo_external_access_failure"
      )
      ncbi_counts_probe_error <<- conditionMessage(e)
      ncbi_counts_advisory_error <<- conditionMessage(e)
      character()
    }
  )
} else {
  character()
}
ncbi_counts_geoquery_advisory <- if (
  rnaseq_advisory_geoquery_api_available &&
  is.na(ncbi_counts_probe_error)
) {
  raw_link_getter <- get(
    "getRNAQuantRawCountsURL", envir = asNamespace("GEOquery"),
    inherits = FALSE
  )
  advisory_links <- ncbi_download_links
  class(advisory_links) <- c("geoDownloadLinks", class(advisory_links))
  length(raw_link_getter(advisory_links)) > 0L
} else {
  NA
}
ncbi_link_validation <- audit_ncbi_rnaseq_links(ncbi_download_links)
ncbi_counts_available <- isTRUE(ncbi_link_validation$available)
ncbi_counts_raw_url_count <- length(ncbi_link_validation$raw_count_urls)
ncbi_counts_annotation_url_count <- length(ncbi_link_validation$annotation_urls)
ncbi_counts_probe_status <- if (!rnaseq_geoquery_api_available) {
  "not_probed_api_unavailable"
} else if (!is.na(ncbi_counts_probe_error)) {
  if (isTRUE(ncbi_counts_probe_access_failure)) {
    "EXTERNAL_ACCESS_FAILURE"
  } else {
    "link_inventory_failed"
  }
} else if (isTRUE(ncbi_counts_geoquery_advisory) &&
           ncbi_link_validation$status %in% c(
             "not_available_no_links", "not_available_no_genuine_links"
           )) {
  "geoquery_false_positive_rejected"
} else {
  ncbi_link_validation$status
}
ncbi_link_audit_path <- file.path(
  dirs$reports, paste0(gse_id, "_NCBI_RNAseq_link_audit.tsv")
)
write_tsv(ncbi_link_validation$audit, ncbi_link_audit_path)

# Persist run-specific environment/API/advisory evidence before any full SOFT
# retrieval or raw-count header probe can cause an RNA-seq safe stop. These are
# the canonical package/API files for both successful and failed runs.
rnaseq_advisory_report <- data.frame(
  field = c(
    "gse_id", "geoquery_rnaseq_quantification_advisory",
    "geoquery_rnaseq_advisory_error", "ncbi_link_probe_status",
    "ncbi_link_probe_error", "raw_count_url_count", "annotation_url_count"
  ),
  value = c(
    gse_id, as.character(ncbi_counts_geoquery_advisory),
    if (is.na(ncbi_counts_advisory_error)) "None" else
      ncbi_counts_advisory_error,
    ncbi_counts_probe_status,
    if (is.na(ncbi_counts_probe_error)) "None" else ncbi_counts_probe_error,
    as.character(ncbi_counts_raw_url_count),
    as.character(ncbi_counts_annotation_url_count)
  ),
  stringsAsFactors = FALSE
)
write_rnaseq_early_provenance(
  provenance = list(
    package_versions = package_versions,
    api_capabilities = geoquery_api_report,
    advisory = rnaseq_advisory_report,
    early_session_info = utils::capture.output(sessionInfo())
  ),
  evidence_paths = evidence_paths,
  write_tsv_fn = write_tsv,
  write_lines_fn = function(x, path) writeLines(x, path, useBytes = TRUE)
)

if (ncbi_counts_available) {
  log_message(
    "INFO",
    "Validated one genuine NCBI RNA-seq raw-count URL and one annotation URL."
  )
} else if (!is.na(ncbi_counts_probe_error)) {
  log_message(
    "WARNING", "Could not inspect NCBI RNA-seq download links: ",
    ncbi_counts_probe_error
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
} else if (identical(ncbi_counts_probe_status, "geoquery_false_positive_rejected")) {
  log_message(
    "WARNING",
    "GEOquery reported RNA-seq quantifications, but no unique genuine NCBI ",
    "type=rnaseq_counts raw-count/annotation pair was present. The advisory ",
    "result was rejected; author supplementary files remain eligible for validation."
  )
} else {
  log_message(
    "INFO", "Validated NCBI RNA-seq count pair is unavailable (",
    ncbi_counts_probe_status, ")."
  )
}

# Select one Series Matrix object only when scientifically unambiguous.
choose_geo_object <- function(gse_objects, standardized_counts_available = FALSE) {
  if (!length(gse_objects)) return(NULL)
  valid <- which(vapply(gse_objects, is_geo_expression_object, logical(1)))
  if (!length(valid)) return(NULL)
  if (length(valid) > 1L) {
    if (isTRUE(standardized_counts_available)) {
      log_message(
        "INFO",
        "Multiple Series Matrix platform objects were detected, but they will not be selected ",
        "because the unified NCBI RNA-seq count matrix has higher source priority."
      )
      return(NULL)
    }
    object_names <- names(gse_objects)[valid]
    if (is.null(object_names) || any(!nzchar(object_names))) {
      object_names <- vapply(
        gse_objects[valid],
        function(x) geo_platform_id(x) %||% "unknown_GPL",
        character(1)
      )
    }
    stop(
      "Multiple GEO platform matrices were detected: ",
      paste(object_names, collapse = ", "),
      ". This pipeline will not silently discard platforms or merge incompatible ",
      "matrices. Process each platform with a platform-aware workflow."
    )
  }
  gse_objects[[valid[1]]]
}

primary_geo_object <- choose_geo_object(gse_list, ncbi_counts_available)
study_class <- classify_study(
  primary_geo_object,
  supp_names,
  ncbi_counts_available = ncbi_counts_available
)
log_message("INFO", "Technology classification: ", study_class$technology,
            " (confidence: ", study_class$confidence, ")")
if (length(study_class$evidence)) {
  for (x in study_class$evidence) log_message("INFO", "Classification evidence: ", x)
}
if ((study_class$technology == "unknown" || study_class$confidence == "low") &&
    STOP_WHEN_UNCERTAIN) {
  stop("Could not distinguish microarray from RNA-seq with adequate confidence. ",
       "Review the log and supplementary inventory; no expression output was created.")
}
if (isTRUE(study_class$unsupported_assay_detected) && STOP_WHEN_UNCERTAIN) {
  stop(
    "The GEO metadata indicate an unsupported non-expression assay. ",
    "No expression output was created."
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
    !is.na(ncbi_counts_probe_error) && STOP_WHEN_UNCERTAIN) {
  write_blocked_rnaseq_failure(
    "link_inventory_failed", ncbi_counts_probe_error, evidence_paths,
    write_tsv_fn = write_tsv, ncbi_available = NA,
    ncbi_attempted = TRUE,
    supplementary_available = length(supp_names) > 0L,
    series_matrix_available = !is.null(primary_geo_object)
  )
  stop(
    "RNA-seq was detected, but availability of the preferred NCBI standardized-count ",
    "source could not be determined: ", ncbi_counts_probe_error,
    ". Refusing to select a lower-priority source automatically."
  )
}
if (study_class$technology == "rnaseq" &&
    identical(ncbi_link_validation$status, "ambiguous_pair_rejected") &&
    STOP_WHEN_UNCERTAIN) {
  write_blocked_rnaseq_failure(
    "ambiguous_pair_rejected",
    "Direct NCBI link audit did not identify a unique raw-count/annotation pair.",
    evidence_paths, write_tsv_fn = write_tsv, ncbi_available = NA,
    ncbi_attempted = TRUE,
    supplementary_available = length(supp_names) > 0L,
    series_matrix_available = !is.null(primary_geo_object)
  )
  stop(
    "RNA-seq was detected, but direct NCBI link inspection found multiple ",
    "candidate standardized raw-count or annotation URLs. Manual source review ",
    "is required; the pipeline will not bypass an ambiguous preferred source."
  )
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
# INTERNAL CONTRACT CHECKS
#   Synthetic checks protect the rules learned from prior failures: genuine
#   versus author NCBI links, filename-token boundaries, complete sample
#   bijections, deterministic labels and strict Affymetrix parsing. A failed
#   contract stops the workflow before a study result is published.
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
      metadata_field = character(), metadata_rows = integer(),
      complete_values = logical(), unique_values = logical(),
      exact_expression_matches = integer(), complete_exact_bijection = logical(),
      mapping_signature = character(), decision = character(),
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
      length(expression_indices) == nrow(metadata) &&
      !anyNA(expression_indices) &&
      all(expression_match_counts == 1L) &&
      !anyDuplicated(expression_indices)
    data.frame(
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
      decision = if (complete_bijection) "eligible" else "rejected",
      stringsAsFactors = FALSE
    )
  })
  do.call(rbind, rows)
}

# Build an exact, auditable mapping between expression-column names and GEO
# metadata. Canonical GEO identifiers/titles are tried first. A characteristic
# or alias field is never mixed row-by-row with another field: one single field
# must independently map every metadata row to exactly one expression column.
build_sample_mapping <- function(expr_names, metadata) {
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
  if (canonical_complete) {
    attr(out, "metadata_field_audit") <- data.frame()
    attr(out, "metadata_field_mapping_status") <- "canonical_mapping_complete"
    attr(out, "metadata_field_used") <- NA_character_
    return(out)
  }

  field_audit <- audit_metadata_field_bijections(expr_names, metadata)
  eligible <- which(field_audit$complete_exact_bijection)
  eligible_signatures <- unique(field_audit$mapping_signature[eligible])
  if (length(eligible) && length(eligible_signatures) == 1L) {
    chosen <- eligible[1]
    chosen_field <- field_audit$metadata_field[chosen]
    values <- safe_character(metadata[[chosen_field]])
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
    out$match_method[expression_indices] <- "exact_metadata_field_bijection"
    out$match_field[expression_indices] <- chosen_field
    out$metadata_row[expression_indices] <- seq_len(nrow(metadata))
    field_audit$decision[eligible] <- "eligible_equivalent"
    field_audit$decision[chosen] <- "accepted"
    mapping_status <- if (length(eligible) == 1L) {
      "exact_metadata_field_bijection"
    } else {
      "exact_metadata_field_bijection_equivalent_fields"
    }
    field_used <- chosen_field
  } else {
    if (length(eligible)) {
      field_audit$decision[eligible] <- "conflicting_complete_bijection_rejected"
      mapping_status <- "conflicting_exact_metadata_fields_rejected"
    } else {
      mapping_status <- "no_exact_metadata_field_bijection"
    }
    field_used <- NA_character_
  }
  attr(out, "metadata_field_audit") <- field_audit
  attr(out, "metadata_field_mapping_status") <- mapping_status
  attr(out, "metadata_field_used") <- field_used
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

run_internal_contract_checks <- function() {
  genuine_ncbi_links <- c(
    paste0(
      "https://www.ncbi.nlm.nih.gov/geo/download/?format=file&",
      "type=rnaseq_counts&file=GSE000000_raw_counts_GRCh38.tsv.gz"
    ),
    paste0(
      "https://www.ncbi.nlm.nih.gov/geo/download/?format=file&",
      "type=rnaseq_counts&file=Human.GRCh38.p13.annot.tsv.gz"
    )
  )
  genuine_link_audit <- audit_ncbi_rnaseq_links(genuine_ncbi_links)
  author_raw_counts_audit <- audit_ncbi_rnaseq_links(
    paste0(
      "https://www.ncbi.nlm.nih.gov/geo/download/?acc=GSE000000&",
      "format=file&type=supp&file=GSE000000_raw_counts_All_Samples.txt.gz"
    )
  )
  ambiguous_link_audit <- audit_ncbi_rnaseq_links(c(
    genuine_ncbi_links,
    sub("GSE000000", "GSE000000_duplicate", genuine_ncbi_links[1], fixed = TRUE)
  ))
  if (!isTRUE(genuine_link_audit$available) ||
      genuine_link_audit$status != "validated_complete_pair") {
    stop("Internal contract check failed: a genuine NCBI RNA-seq link pair was rejected.")
  }
  if (isTRUE(author_raw_counts_audit$available) ||
      author_raw_counts_audit$status != "not_available_no_genuine_links") {
    stop("Internal contract check failed: an author raw_counts filename was treated as NCBI standardized data.")
  }
  if (isTRUE(ambiguous_link_audit$available) ||
      ambiguous_link_audit$status != "ambiguous_pair_rejected") {
    stop("Internal contract check failed: an ambiguous NCBI RNA-seq link pair was accepted.")
  }

  gse304579_count_file <-
    "GSE304579_raw_counts_All_Samples_SUGH.txt.gz"
  raw_assay_files <- c(
    "sample1.sam", "sample2.sam.gz", "sample3.bam", "sample4.cram",
    "sample5.fastq.gz", "sample6.fq.gz", "sample7.sra",
    "sample8.CEL.gz", "sample9.idat", "sample10.bam.bai",
    "fastq_summary.txt"
  )
  ordinary_sample_word_files <- c(
    "sampling_expression_matrix.txt",
    "Samples_normalized_expression.tsv",
    "CEL-seq_raw_counts.tsv",
    "SAM_counts.tsv"
  )
  ranking_contract <- rank_supplementary_files(
    c(
      gse304579_count_file, raw_assay_files,
      ordinary_sample_word_files
    ),
    "rnaseq"
  )
  gse304579_ranking <- ranking_contract[
    ranking_contract$file_name == gse304579_count_file, , drop = FALSE
  ]
  required_ranking_audit_fields <- c(
    "tabular_bonus", "raw_count_bonus", "expression_name_bonus",
    "result_table_penalty", "raw_assay_extension_match",
    "raw_assay_token_match", "raw_assay_penalty",
    "raw_assay_match_reason", "score"
  )
  if (nrow(gse304579_ranking) != 1L ||
      !isTRUE(gse304579_ranking$supported_tabular) ||
      gse304579_ranking$tabular_bonus != 20L ||
      gse304579_ranking$raw_count_bonus != 25L ||
      gse304579_ranking$raw_assay_penalty != 0L ||
      gse304579_ranking$score != 45L ||
      !all(required_ranking_audit_fields %in% colnames(ranking_contract))) {
    stop("Internal contract check failed: the GSE304579 author count matrix was not ranked as an eligible +45 tabular raw-count candidate.")
  }
  raw_assay_ranking <- ranking_contract[
    match(raw_assay_files, ranking_contract$file_name), , drop = FALSE
  ]
  if (anyNA(raw_assay_ranking$file_name) ||
      any(raw_assay_ranking$raw_assay_penalty != -50L) ||
      any(raw_assay_ranking$raw_assay_match_reason == "none")) {
    stop("Internal contract check failed: a real extension/token-aware raw-assay filename escaped the ranking penalty.")
  }
  ordinary_word_ranking <- ranking_contract[
    match(ordinary_sample_word_files, ranking_contract$file_name), ,
    drop = FALSE
  ]
  if (anyNA(ordinary_word_ranking$file_name) ||
      any(ordinary_word_ranking$raw_assay_penalty != 0L) ||
      any(ordinary_word_ranking$raw_assay_match_reason != "none")) {
    stop("Internal contract check failed: Samples or sampling text was mistaken for a SAM raw-assay token.")
  }

  synthetic_metadata <- data.frame(
    geo_accession = c("GSM1", "GSM2", "GSM3"),
    title = c("sample_a", "sample_b", "sample_c"),
    row.names = c("GSM1", "GSM2", "GSM3"),
    stringsAsFactors = FALSE
  )
  complete_mapping <- build_sample_mapping(
    c("GSM1", "GSM2", "GSM3"), synthetic_metadata
  )
  incomplete_mapping <- build_sample_mapping(c("GSM1", "GSM2"), synthetic_metadata)
  duplicated_mapping <- complete_mapping
  duplicated_mapping$metadata_row[3] <- duplicated_mapping$metadata_row[2]

  if (!isTRUE(validate_sample_bijection(complete_mapping, synthetic_metadata)$valid)) {
    stop("Internal contract check failed: a complete sample bijection was rejected.")
  }
  if (isTRUE(validate_sample_bijection(incomplete_mapping, synthetic_metadata)$valid)) {
    stop("Internal contract check failed: an incomplete sample mapping was accepted.")
  }
  if (isTRUE(validate_sample_bijection(duplicated_mapping, synthetic_metadata)$valid)) {
    stop("Internal contract check failed: a duplicate sample mapping was accepted.")
  }

  fallback_metadata <- synthetic_metadata
  fallback_metadata$`batch:ch1` <- c("PE1_S1", "PE1_S2", "OSCC2N_S13")
  fallback_mapping <- build_sample_mapping(
    c("PE1_S1", "PE1_S2", "OSCC2N_S13"), fallback_metadata
  )
  if (!isTRUE(validate_sample_bijection(
        fallback_mapping, fallback_metadata
      )$valid) ||
      attr(fallback_mapping, "metadata_field_mapping_status") !=
        "exact_metadata_field_bijection" ||
      attr(fallback_mapping, "metadata_field_used") != "batch:ch1" ||
      !all(fallback_mapping$match_field == "batch:ch1")) {
    stop("Internal contract check failed: a complete batch:ch1 bijection was rejected.")
  }
  duplicate_field_metadata <- fallback_metadata
  duplicate_field_metadata$`batch:ch1`[3] <- "PE1_S2"
  duplicate_field_mapping <- build_sample_mapping(
    c("PE1_S1", "PE1_S2", "OSCC2N_S13"), duplicate_field_metadata
  )
  partial_field_mapping <- build_sample_mapping(
    c("PE1_S1", "PE1_S2"), fallback_metadata
  )
  case_mismatch_mapping <- build_sample_mapping(
    c("pe1_s1", "PE1_S2", "OSCC2N_S13"), fallback_metadata
  )
  if (isTRUE(validate_sample_bijection(
        duplicate_field_mapping, duplicate_field_metadata
      )$valid) ||
      isTRUE(validate_sample_bijection(
        partial_field_mapping, fallback_metadata
      )$valid) ||
      isTRUE(validate_sample_bijection(
        case_mismatch_mapping, fallback_metadata
      )$valid)) {
    stop("Internal contract check failed: an incomplete, duplicate or case-inexact metadata-field mapping was accepted.")
  }
  conflicting_field_metadata <- fallback_metadata
  conflicting_field_metadata$library_id <- c(
    "PE1_S2", "PE1_S1", "OSCC2N_S13"
  )
  conflicting_field_mapping <- build_sample_mapping(
    c("PE1_S1", "PE1_S2", "OSCC2N_S13"), conflicting_field_metadata
  )
  if (attr(conflicting_field_mapping, "metadata_field_mapping_status") !=
        "conflicting_exact_metadata_fields_rejected" ||
      isTRUE(validate_sample_bijection(
        conflicting_field_mapping, conflicting_field_metadata
      )$valid)) {
    stop("Internal contract check failed: conflicting metadata identity fields were accepted.")
  }

  title_labels <- build_output_sample_labels(complete_mapping)
  if (!identical(title_labels$labels, synthetic_metadata$title) ||
      title_labels$mode != "metadata_title") {
    stop("Internal contract check failed: unique metadata titles were not used exactly.")
  }
  duplicate_title_mapping <- complete_mapping
  duplicate_title_mapping$sample_title[1:2] <- "control"
  duplicate_title_labels <- build_output_sample_labels(duplicate_title_mapping)
  if (!identical(
        duplicate_title_labels$labels[1:2],
        c("control [GSM1]", "control [GSM2]")
      ) || anyDuplicated(duplicate_title_labels$labels)) {
    stop("Internal contract check failed: duplicate titles were not safely disambiguated.")
  }
  missing_title_mapping <- complete_mapping
  missing_title_mapping$sample_title[3] <- NA_character_
  missing_title_labels <- build_output_sample_labels(missing_title_mapping)
  if (missing_title_labels$labels[3] != "GSM3") {
    stop("Internal contract check failed: a missing title did not fall back to GSM.")
  }

  synthetic_abundance <- matrix(c(1, 2, 3, 4), nrow = 2)
  filename_only <- classify_expression_scale(
    synthetic_abundance, context_text = "example_TPM.tsv", technology = "rnaseq"
  )
  metadata_supported <- classify_expression_scale(
    synthetic_abundance, authoritative_text = "values reported as TPM",
    technology = "rnaseq"
  )
  if (filename_only$confidence == "high") {
    stop("Internal contract check failed: filename-only scale evidence was rated high.")
  }
  if (metadata_supported$type != "rnaseq_tpm" || metadata_supported$confidence != "high") {
    stop("Internal contract check failed: corroborated TPM metadata was not rated high.")
  }

  synthetic_mas5_linear <- matrix(
    c(20, 45, 90, 200, 500, 1000, 5000, 20000), nrow = 2
  )
  mas5_supported <- classify_expression_scale(
    synthetic_mas5_linear,
    authoritative_text = "Expression values were normalized and scaled using MAS 5.0",
    source_type = "series_matrix",
    technology = "microarray"
  )
  if (mas5_supported$type != "microarray_processed_linear_intensity" ||
      mas5_supported$confidence != "high") {
    stop("Internal contract check failed: corroborated MAS 5.0 linear intensity was rejected.")
  }

  mas5_filename_only <- classify_expression_scale(
    synthetic_mas5_linear,
    context_text = "example_MAS5_expression.tsv",
    source_type = "series_matrix",
    technology = "microarray"
  )
  if (mas5_filename_only$type == "microarray_processed_linear_intensity" ||
      mas5_filename_only$confidence == "high") {
    stop("Internal contract check failed: filename-only MAS 5.0 evidence was accepted.")
  }

  synthetic_mas5_log2 <- matrix(c(4, 5, 6, 7, 8, 9, 10, 12), nrow = 2)
  mas5_explicit_log2 <- classify_expression_scale(
    synthetic_mas5_log2,
    authoritative_text = "MAS 5.0 expression signals were log2 transformed",
    source_type = "series_matrix",
    technology = "microarray"
  )
  if (mas5_explicit_log2$type != "processed_log_like" ||
      mas5_explicit_log2$confidence != "high") {
    stop("Internal contract check failed: explicitly log2-transformed MAS 5.0 data were misclassified.")
  }

  mas5_wrong_source <- classify_expression_scale(
    synthetic_mas5_linear,
    authoritative_text = "Expression values were calculated using MAS 5.0",
    source_type = "supplementary_candidate",
    technology = "microarray"
  )
  if (mas5_wrong_source$type == "microarray_processed_linear_intensity" ||
      mas5_wrong_source$confidence == "high") {
    stop("Internal contract check failed: MAS 5.0 evidence was applied to an unverified source.")
  }

  quantile_linear_supported <- assess_quantile_linear_microarray(
    synthetic_mas5_linear,
    authoritative_text = "Quantile normalisation was performed",
    gsm_value_consensus = "quantile normalized",
    source_type = "series_matrix",
    technology = "microarray"
  )
  if (!isTRUE(quantile_linear_supported$eligible) ||
      quantile_linear_supported$status != "eligible") {
    stop("Internal contract check failed: corroborated quantile-normalized linear intensity was rejected.")
  }

  quantile_primary_only <- assess_quantile_linear_microarray(
    synthetic_mas5_linear,
    authoritative_text = "Quantile normalization was performed",
    gsm_value_consensus = "normalized expression",
    source_type = "series_matrix",
    technology = "microarray"
  )
  quantile_gsm_only <- assess_quantile_linear_microarray(
    synthetic_mas5_linear,
    authoritative_text = "Processed expression values",
    gsm_value_consensus = "quantile normalized",
    source_type = "series_matrix",
    technology = "microarray"
  )
  if (isTRUE(quantile_primary_only$eligible) ||
      isTRUE(quantile_gsm_only$eligible)) {
    stop("Internal contract check failed: one-sided quantile evidence was accepted.")
  }

  quantile_log_conflict <- assess_quantile_linear_microarray(
    synthetic_mas5_linear,
    authoritative_text = "Quantile normalized and log2 transformed",
    gsm_value_consensus = "quantile normalized",
    source_type = "series_matrix",
    technology = "microarray"
  )
  quantile_rma_conflict <- assess_quantile_linear_microarray(
    synthetic_mas5_linear,
    authoritative_text = "RMA quantile normalization",
    gsm_value_consensus = "quantile normalized",
    source_type = "series_matrix",
    technology = "microarray"
  )
  quantile_base10_conflict <- assess_quantile_linear_microarray(
    synthetic_mas5_linear,
    authoritative_text = "Quantile normalized and log10 transformed",
    gsm_value_consensus = "quantile normalized",
    source_type = "series_matrix",
    technology = "microarray"
  )
  quantile_numeric_mismatch <- assess_quantile_linear_microarray(
    synthetic_mas5_log2,
    authoritative_text = "Quantile normalized",
    gsm_value_consensus = "quantile normalized",
    source_type = "series_matrix",
    technology = "microarray"
  )
  if (quantile_log_conflict$status != "explicit_log_conflict" ||
      quantile_rma_conflict$status != "explicit_log_conflict" ||
      quantile_base10_conflict$status != "explicit_log_conflict" ||
      quantile_numeric_mismatch$status != "numeric_profile_mismatch") {
    stop("Internal contract check failed: unsafe quantile-linear look-alikes were accepted.")
  }

  quantile_not_log_label <- classify_expression_scale(
    synthetic_mas5_log2,
    authoritative_text = "Quantile normalization was performed",
    source_type = "series_matrix",
    technology = "microarray"
  )
  quantile_filename_only <- classify_expression_scale(
    synthetic_mas5_linear,
    context_text = "example_quantile_normalized.tsv",
    source_type = "series_matrix",
    technology = "microarray"
  )
  if (quantile_not_log_label$confidence == "high" ||
      quantile_filename_only$confidence == "high" ||
      quantile_filename_only$type == "microarray_processed_linear_intensity") {
    stop("Internal contract check failed: quantile normalization alone determined expression scale.")
  }

  log2_label_variants <- c(
    "Normalized values (log2)",
    "Normalized values (log 2)",
    "Normalized values (log base2)",
    "Normalized values (log base 2)",
    "Normalized values using a base-2 logarithm"
  )
  if (!all(grepl(log2_metadata_pattern, tolower(log2_label_variants))) ||
      grepl(log2_metadata_pattern, "normalized values (log base10)")) {
    stop("Internal contract check failed: log-base-2 metadata labels were not specific.")
  }

  synthetic_centered_log2 <- matrix(
    c(-15.5, -6, -1, 0, 1, 6, 10, 14.08), nrow = 2
  )
  gsm_log2_supported <- classify_expression_scale(
    synthetic_centered_log2,
    authoritative_text = "Normalized values (log base2)",
    source_type = "series_matrix",
    technology = "microarray"
  )
  if (gsm_log2_supported$type != "processed_log_like" ||
      gsm_log2_supported$confidence != "high") {
    stop("Internal contract check failed: authoritative log-base-2 data were rejected.")
  }
  gsm_base10_rejected <- classify_expression_scale(
    synthetic_centered_log2,
    authoritative_text = "Normalized values (log base10)",
    source_type = "series_matrix",
    technology = "microarray"
  )
  if (gsm_base10_rejected$confidence == "high" ||
      gsm_base10_rejected$type == "processed_log_like") {
    stop("Internal contract check failed: log-base-10 metadata were accepted as log2.")
  }

  synthetic_gsm_audit <- data.frame(
    retrieval_status = rep("success", 3),
    value_definition_status = rep("complete", 3),
    value_description = c(
      "Normalized values (log base2)",
      " normalized values (log base2) ",
      "NORMALIZED VALUES (LOG BASE2)"
    ),
    normalized_value_description = normalize_gsm_value_description(c(
      "Normalized values (log base2)",
      " normalized values (log base2) ",
      "NORMALIZED VALUES (LOG BASE2)"
    )),
    stringsAsFactors = FALSE
  )
  consistent_gsm_summary <- summarize_gsm_value_description_audit(
    synthetic_gsm_audit
  )
  if (!isTRUE(consistent_gsm_summary$complete_consensus) ||
      consistent_gsm_summary$n_confirmed != 3L) {
    stop("Internal contract check failed: complete GSM VALUE consensus was rejected.")
  }
  inconsistent_gsm_audit <- synthetic_gsm_audit
  inconsistent_gsm_audit$value_description[3] <-
    "Normalized values (log base10)"
  inconsistent_gsm_audit$normalized_value_description[3] <-
    normalize_gsm_value_description("Normalized values (log base10)")
  if (isTRUE(summarize_gsm_value_description_audit(
        inconsistent_gsm_audit
      )$complete_consensus)) {
    stop("Internal contract check failed: inconsistent GSM VALUE descriptions were accepted.")
  }
  incomplete_gsm_audit <- synthetic_gsm_audit
  incomplete_gsm_audit$retrieval_status[3] <- "retrieval_failed"
  incomplete_gsm_audit$value_definition_status[3] <- "not_evaluated"
  incomplete_gsm_audit$normalized_value_description[3] <- NA_character_
  if (isTRUE(summarize_gsm_value_description_audit(
        incomplete_gsm_audit
      )$complete_consensus)) {
    stop("Internal contract check failed: incomplete GSM VALUE retrieval was accepted.")
  }

  synthetic_quantile_gsm_audit <- synthetic_gsm_audit
  synthetic_quantile_gsm_audit$value_description <- c(
    "quantile normalized", " Quantile Normalized ", "QUANTILE NORMALIZED"
  )
  synthetic_quantile_gsm_audit$normalized_value_description <-
    normalize_gsm_value_description(
      synthetic_quantile_gsm_audit$value_description
    )
  synthetic_quantile_gsm_summary <- summarize_gsm_value_description_audit(
    synthetic_quantile_gsm_audit
  )
  synthetic_quantile_chain <- assess_quantile_linear_microarray(
    synthetic_mas5_linear,
    authoritative_text = "Quantile normalisation was performed",
    gsm_value_consensus = synthetic_quantile_gsm_summary$consensus,
    source_type = "series_matrix",
    technology = "microarray"
  )
  if (!isTRUE(synthetic_quantile_gsm_summary$complete_consensus) ||
      !isTRUE(synthetic_quantile_chain$eligible)) {
    stop("Internal contract check failed: complete GSM quantile consensus did not support the guarded linear route.")
  }

  synthetic_gene_assignment <- c(
    "NM_000546 // TP53 // tumor protein p53 // 17p13.1 // 7157",
    paste(
      "NM_000546 // TP53 // tumor protein p53 // 17p13.1 // 7157",
      "NM_001126112 // TP53 // tumor protein p53 // 17p13.1 // 7157",
      sep = " /// "
    ),
    paste(
      "NM_000546 // TP53 // tumor protein p53 // 17p13.1 // 7157",
      "NM_018081 // WRAP53 // WD repeat containing antisense to TP53 // 17p13.1 // 55135",
      sep = " /// "
    ),
    "---",
    "unstructured annotation text",
    "NM_000546 // --- // missing symbol // 17p13.1 // 7157"
  )
  synthetic_assignment_audit <- parse_affymetrix_gene_assignment(
    synthetic_gene_assignment,
    paste0("feature", seq_along(synthetic_gene_assignment))
  )
  expected_assignment_status <- c(
    "unique_symbol", "unique_symbol", "multiple_symbols_excluded",
    "not_available", "malformed_assignment", "no_valid_symbol"
  )
  if (!identical(
        synthetic_assignment_audit$parse_status,
        expected_assignment_status
      ) ||
      !identical(
        synthetic_assignment_audit$unique_gene_symbol[1:2],
        c("TP53", "TP53")
      ) ||
      !is.na(synthetic_assignment_audit$unique_gene_symbol[3])) {
    stop("Internal contract check failed: Affymetrix gene_assignment parsing was unsafe.")
  }

  synthetic_matrix <- matrix(
    seq_len(6), nrow = 2,
    dimnames = list(c("gene1", "gene2"), c("GSM1", "GSM2", "GSM3"))
  )
  synthetic_se <- SummarizedExperiment::SummarizedExperiment(
    assays = list(counts = synthetic_matrix),
    colData = S4Vectors::DataFrame(synthetic_metadata),
    rowData = S4Vectors::DataFrame(
      gene_id = c("gene1", "gene2"), row.names = c("gene1", "gene2")
    )
  )
  synthetic_payload <- extract_geo_payload(synthetic_se, preferred_assay = "counts")
  if (!identical(dim(synthetic_payload$expr), c(2L, 3L)) ||
      synthetic_payload$object_type != "SummarizedExperiment" ||
      synthetic_payload$assay_name != "counts") {
    stop("Internal contract check failed: SummarizedExperiment adapter contract was violated.")
  }

  make_scope_test_se <- function(expr, col_data, metadata_values) {
    rownames(expr) <- paste0("feature", seq_len(nrow(expr)))
    colnames(expr) <- paste0("GSM", seq_len(ncol(expr)))
    row_data <- S4Vectors::DataFrame(
      feature_id = rownames(expr), row.names = rownames(expr)
    )
    SummarizedExperiment::SummarizedExperiment(
      assays = list(exprs = expr),
      colData = S4Vectors::DataFrame(col_data),
      rowData = row_data,
      metadata = metadata_values
    )
  }
  scope_microarray_matrix <- matrix(
    c(2.25, 4.10, 6.35, 10.60, 15.75, 19.93), nrow = 2
  )
  scope_base_metadata <- data.frame(
    geo_accession = c("GSM1", "GSM2", "GSM3"),
    title = c("scope_a", "scope_b", "scope_c"),
    row.names = c("GSM1", "GSM2", "GSM3"),
    stringsAsFactors = FALSE
  )

  # GSE325374-like case: the current assay is explicitly microarray, while the
  # abstract merely describes comparison with external TCGA RNA-seq datasets.
  gse325374_metadata <- scope_base_metadata
  gse325374_metadata$type <- "Expression profiling by array"
  gse325374_like <- make_scope_test_se(
    scope_microarray_matrix,
    gse325374_metadata,
    list(
      platform_id = "GPL17586",
      title = "Affymetrix Human Transcriptome Array 2.0 study",
      abstract = paste(
        "The current microarray cohort was compared with external",
        "TCGA RNA-seq datasets."
      )
    )
  )
  gse325374_class <- classify_study(gse325374_like)
  if (gse325374_class$technology != "microarray" ||
      gse325374_class$confidence != "high" ||
      !isTRUE(gse325374_class$microarray_direct_assay) ||
      !isTRUE(gse325374_class$rnaseq_narrative_mention) ||
      isTRUE(gse325374_class$rnaseq_narrative_used) ||
      isTRUE(gse325374_class$direct_assay_metadata_conflict)) {
    stop("Internal contract check failed: external TCGA RNA-seq narrative overrode a direct microarray assay.")
  }

  # GSE9844-like case: when structured assay fields are absent, Series-level
  # microarray wording remains usable only because the matrix independently
  # has a processed-microarray profile.
  gse9844_like <- make_scope_test_se(
    scope_microarray_matrix,
    scope_base_metadata,
    list(
      platform_id = "GPL570",
      title = "Microarray expression profiling study",
      abstract = "Processed oligonucleotide array expression values"
    )
  )
  gse9844_class <- classify_study(gse9844_like)
  if (gse9844_class$technology != "microarray" ||
      gse9844_class$confidence != "high" ||
      isTRUE(gse9844_class$microarray_direct_assay) ||
      !isTRUE(gse9844_class$microarray_narrative_used)) {
    stop("Internal contract check failed: the corroborated GSE9844-like Series narrative fallback was lost.")
  }

  # A genuine conflict in direct assay fields must remain a safe-stop signal.
  conflict_metadata <- gse325374_metadata
  conflict_metadata$library_strategy <- "RNA-Seq"
  direct_conflict_like <- make_scope_test_se(
    scope_microarray_matrix,
    conflict_metadata,
    list(title = "Conflicting structured assay metadata")
  )
  direct_conflict_class <- classify_study(direct_conflict_like)
  if (direct_conflict_class$technology != "unknown" ||
      direct_conflict_class$confidence != "low" ||
      !isTRUE(direct_conflict_class$direct_assay_metadata_conflict)) {
    stop("Internal contract check failed: a genuine direct microarray/RNA-seq conflict was not rejected.")
  }

  # Conversely, Series RNA-seq wording becomes usable when both the file
  # inventory and numeric matrix independently support raw counts.
  scope_count_matrix <- matrix(
    c(0, 5, 20, 100, 500, 2000), nrow = 2
  )
  narrative_rnaseq_like <- make_scope_test_se(
    scope_count_matrix,
    scope_base_metadata,
    list(
      title = "Transcriptome sequencing study",
      abstract = "RNA-seq analysis of the study cohort"
    )
  )
  narrative_rnaseq_class <- classify_study(
    narrative_rnaseq_like,
    supplementary_names = "GSE000000_raw_counts.txt.gz"
  )
  if (narrative_rnaseq_class$technology != "rnaseq" ||
      narrative_rnaseq_class$confidence != "high" ||
      isTRUE(narrative_rnaseq_class$rnaseq_direct_assay) ||
      !isTRUE(narrative_rnaseq_class$rnaseq_narrative_used)) {
    stop("Internal contract check failed: corroborated RNA-seq Series narrative was rejected.")
  }
  invisible(TRUE)
}

if (isTRUE(RUN_INTERNAL_CONTRACT_CHECKS)) {
  run_internal_contract_checks()
  log_message("INFO", "Internal data-contract checks passed.")
}

identify_expression_columns <- function(df, metadata = NULL, excluded_columns = character()) {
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
    mapping <- build_sample_mapping(colnames(df)[available_idx], metadata)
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
      return(mapped_idx)
    }
    stop("No supplementary-table columns could be mapped exactly to GEO sample metadata.")
  }

  # Metadata-free fallback is intentionally conservative and excludes common
  # numeric annotation/result fields. Final candidate validation will reject
  # metadata-free automatic selection when STOP_WHEN_UNCERTAIN is TRUE.
  header <- normalize_name(colnames(df))
  annotation_like <- grepl(
    "geneid|entrez|symbol|description|length|chrom|start|end|strand|pvalue|padj|fdr|logfc|foldchange|basemean",
    header
  )
  which(numeric_fraction >= 0.95 & !annotation_like & seq_along(header) %in% available_idx)
}

parse_expression_table <- function(path, metadata = NULL) {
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
  expr_cols <- identify_expression_columns(df, metadata, excluded_columns)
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

validate_supplementary_candidate <- function(path, metadata, authoritative_text = "") {
  file_name <- basename(path)
  parsed <- tryCatch(
    parse_expression_table(path, metadata = metadata),
    error = function(e) e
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
        metadata_mapping_field = NA_character_, stringsAsFactors = FALSE
      )
    ))
  }

  expr_candidate <- parsed$expr
  mapping <- build_sample_mapping(colnames(expr_candidate), metadata)
  metadata_mapping_status <- attr(
    mapping, "metadata_field_mapping_status"
  ) %||% "not_recorded"
  metadata_mapping_field <- attr(
    mapping, "metadata_field_used"
  ) %||% "Not used"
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
  scale <- classify_expression_scale(
    expr_candidate,
    context_text = paste(file_name, colnames(expr_candidate), collapse = " "),
    authoritative_text = authoritative_text,
    source_type = "supplementary_candidate",
    technology = "rnaseq"
  )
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
    scale = scale,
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
      stringsAsFactors = FALSE
    )
  )
}

# ============================================================================
# SECTION 7. SOURCE ROUTING AND EXPRESSION MATRIX SELECTION
# ============================================================================
#
# PURPOSE
#   Apply the approved source priority to produce one selected expression
#   matrix, sample metadata table and source annotation payload.
#
# MICROARRAY ROUTE
#   A usable, unambiguous Series Matrix is required. Assay-level CEL/IDAT files
#   are outside this SOP.
#
# RNA-SEQ ROUTES
#   1. Validated NCBI uniformly computed raw counts.
#   2. One uniquely validated author supplementary expression table.
#   3. A usable RNA-seq Series Matrix.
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
#   Ranking limits which files are downloaded first, but validation decides
#   acceptance. The source is selected only when exactly one table passes. Zero
#   valid tables or multiple valid tables cause a safe stop.
#
# SERIES MATRIX FALLBACK
#   RNA-seq Series Matrix data are considered only after higher-priority routes
#   are unavailable or an incomplete NCBI Gate 1 was explicitly rejected, and
#   must still cover the same authoritative roster in the latter case.
#
# OUTPUTS / SAFE STOP
#   The section sets selected_source, source name/object/assay, expression,
#   metadata, feature annotation and platform ID, and writes the source-decision
#   audit. It stops when the required source fails, the priority chain remains
#   unresolved or no unique validated expression matrix exists.
# ----------------------------------------------------------------------------
selected_source <- NULL
selected_source_name <- NULL
expr <- NULL
feature_annotation <- NULL
sample_metadata <- NULL
platform_id <- NA_character_
selected_object_type <- NA_character_
selected_assay_name <- NA_character_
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
    inventory_source = supplementary_inventory_merge$inventory_source,
    series_soft_candidate_count =
      supplementary_inventory_merge$series_soft_candidate_count,
    directory_candidate_count =
      supplementary_inventory_merge$directory_candidate_count,
    inventory_merge_status =
      supplementary_inventory_merge$inventory_status,
    inventory_conflict_status =
      supplementary_inventory_merge$conflict_status,
    directory_access_status =
      directory_supplementary_result$access_status,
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
  expr <- payload$expr
  sample_metadata <- payload$metadata
  feature_annotation <- payload$annotation
  platform_id <- payload$platform_id
  selected_source <- "series_matrix"
  selected_source_name <- platform_id
  selected_object_type <- payload$object_type
  selected_assay_name <- payload$assay_name
  record_source_decision(
    1L, "GEO Series Matrix", TRUE, TRUE, "accepted", TRUE,
    paste0("Selected for microarray; object=", payload$object_type,
           ", assay=", payload$assay_name)
  )
} else if (study_class$technology == "rnaseq") {
  # Priority 1: NCBI uniformly computed raw counts.
  # Lower-priority ranking/payload preparation is lazy. A blocked priority-1
  # route must not invoke any priority-2 or priority-3 scientific callback.
  lower_route_state <- new.env(parent = emptyenv())
  lower_route_state$prepared <- FALSE
  prepare_lower_routes <- function() {
    if (!isTRUE(lower_route_state$prepared)) {
      lower_route_state$ranked <- rank_supplementary_files(supp_names, "rnaseq")
      supplementary_ranking_path <<- file.path(
        dirs$manifest, paste0(gse_id, "_supplementary_ranking.tsv")
      )
      write_tsv(lower_route_state$ranked, supplementary_ranking_path)
      lower_route_state$series_payload <- if (!is.null(primary_geo_object)) {
        extract_geo_payload(primary_geo_object)
      } else NULL
      lower_route_state$prepared <- TRUE
    }
    invisible(lower_route_state)
  }

  gsematrix_metadata_by_object <- lapply(gse_list, function(x) {
    if (!is_geo_expression_object(x)) return(NULL)
    tryCatch(extract_geo_sample_metadata(x), error = function(e) NULL)
  })
  expected_gsm <- NULL

  if (ncbi_counts_available) {
    log_message(
      "INFO",
      "Reading authoritative full-Series SOFT membership before NCBI counts."
    )
    soft_membership <- tryCatch(
      {
        if (is.na(soft_path) || !nzchar(soft_path) || !file.exists(soft_path)) {
          stop(
            "Full-Series SOFT discovery evidence is unavailable: ",
            series_soft_fetch_error
          )
        }
        read_series_soft_membership(soft_path, gse_id)
      },
      error = identity
    )
    if (inherits(soft_membership, "error")) {
      ncbi_result <- make_route_result(
        "blocked", "coverage_probe_failed", conditionMessage(soft_membership)
      )
    } else if (!isTRUE(soft_membership$valid)) {
      ncbi_result <- make_route_result(
        "blocked", "coverage_probe_failed", soft_membership$detail,
        coverage_audits = list(
          build_series_membership_failure_audit(soft_membership)
        )
      )
    } else {
      expected_gsm <- extract_expected_gsm_set(soft_membership)
      gsematrix_gsm <- extract_gsematrix_gsm_set(gsematrix_metadata_by_object)
      write_tsv(
        build_gsematrix_roster_crosscheck_report(expected_gsm, gsematrix_gsm),
        evidence_paths$gsematrix_roster_crosscheck
      )
      raw_count_url <- ncbi_link_validation$raw_count_urls[[1L]]
      annotation_url <- ncbi_link_validation$annotation_urls[[1L]]
      raw_count_path <- NA_character_
      series_metadata_objects <- Filter(
        is_geo_expression_object, gse_list
      )
      series_metadata_object <- if (length(series_metadata_objects)) {
        series_metadata_objects[[1L]]
      } else {
        NULL
      }
      log_message(
        "INFO",
        "Acquiring the standardized raw-count file before the coverage gate."
      )
      ncbi_result <- run_ncbi_expected_sample_gates(
        expected_gsm = expected_gsm,
        raw_count_url = raw_count_url,
        read_header_fn = function(url) {
          raw_count_path <<- download_network_file(
            url,
            file.path(dirs$source, ncbi_download_filename(url)),
            resource_role = "ncbi_uniform_counts",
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
          build_ncbi_rnaseq_data_from_local_files(
            raw_count_path, annotation_path, annotation_url,
            series_metadata_object
          )
        },
        extract_payload_fn = function(x) {
          extract_geo_payload(x, preferred_assay = "counts")
        }
      )
      if (length(ncbi_result$coverage_audits)) {
        write_tsv(
          combine_expected_sample_coverage_reports(
            ncbi_result$coverage_audits
          ),
          evidence_paths$ncbi_expected_sample_coverage
        )
      }
      if (identical(ncbi_result$outcome, "rejected") &&
          identical(
            ncbi_result$status,
            "rejected_incomplete_authoritative_coverage"
          )) {
        record_source_decision(
          1L, "NCBI uniformly computed raw counts", TRUE, TRUE,
          ncbi_result$status, FALSE, ncbi_result$detail
        )
        log_message(
          "WARNING", ncbi_result$detail,
          " Continuing to independently validate route 2."
        )
      }
    }
  } else {
    record_source_decision(
      1L, "NCBI uniformly computed raw counts", FALSE, FALSE,
      ncbi_counts_probe_status, FALSE,
      paste0(
        "Validated link gate did not establish exactly one NCBI raw-count/annotation pair; ",
        "GEOquery advisory=", ncbi_counts_geoquery_advisory,
        ", raw_count_urls=", ncbi_counts_raw_url_count,
        ", annotation_urls=", ncbi_counts_annotation_url_count
      )
    )
    ncbi_result <- make_route_result(
      "unavailable", ncbi_counts_probe_status,
      "The direct link audit did not establish a unique NCBI count pair."
    )
  }

  accept_ncbi_route <- function(gate_result) {
    ncbi_payload <- gate_result$ncbi_payload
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
      source_type = "ncbi_uniform_counts",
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
    if (KEEP_SOURCE_FILES) {
      saveRDS(
        gate_result$ncbi_object,
        file.path(dirs$source, paste0(gse_id, "_NCBI_RNAseq_counts_object.rds"))
      )
    }
    record_source_decision(
      1L, "NCBI uniformly computed raw counts", TRUE, TRUE,
      "accepted", TRUE,
      paste0(
        "Validated authoritative Series coverage and internal sample bijection; object=",
        ncbi_payload$object_type, ", assay=", ncbi_payload$assay_name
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
      source = "ncbi_uniform_counts",
      source_name = "GEOquery::getRNASeqData",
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
    prepare_lower_routes()
    ranked <- lower_route_state$ranked
    series_payload <- lower_route_state$series_payload
    if (isTRUE(supplementary_inventory_merge$blocked)) {
      access_indeterminate <- identical(
        supplementary_inventory_merge$inventory_status,
        "indeterminate_access_failure"
      )
      detail <- if (access_indeterminate) {
        paste0(
          "EXTERNAL_ACCESS_FAILURE: both Series SOFT and live directory ",
          "supplementary inventories were indeterminate after bounded ",
          "network acquisition failures."
        )
      } else {
        paste0(
          "Series SOFT and live directory supplementary inventories conflict; ",
          "Series_SOFT_urls=",
          paste(
            supplementary_inventory_merge$series_soft_urls, collapse = ";"
          ),
          "; directory_urls=",
          paste(
            supplementary_inventory_merge$directory_urls, collapse = ";"
          ),
          ". Automatic supplementary selection is blocked."
        )
      }
      status <- if (access_indeterminate) {
        "EXTERNAL_ACCESS_FAILURE"
      } else {
        "inventory_conflict"
      }
      record_source_decision(
        2L, "Author supplementary expression table", TRUE, FALSE,
        status, FALSE, detail
      )
      return(make_route_result("blocked", status, detail))
    }
    fallback_from_incomplete_ncbi <-
      identical(ncbi_result$outcome, "rejected") &&
      identical(
        ncbi_result$status,
        "rejected_incomplete_authoritative_coverage"
      )
    supplementary_metadata <- if (isTRUE(fallback_from_incomplete_ncbi)) {
      if (!exists(
            "series_soft_metadata_result", envir = lower_route_state,
            inherits = FALSE
          )) {
        lower_route_state$series_soft_metadata_result <- tryCatch(
          read_series_soft_sample_metadata(soft_path, expected_gsm),
          error = identity
        )
      }
      metadata_result <- lower_route_state$series_soft_metadata_result
      if (inherits(metadata_result, "error")) {
        record_source_decision(
          2L, "Author supplementary expression table",
          length(supp_names) > 0L, TRUE, "metadata_unavailable", FALSE,
          paste0(
            "Complete Series SOFT sample metadata could not be constructed: ",
            conditionMessage(metadata_result)
          )
        )
        return(make_route_result(
          "blocked", "metadata_unavailable",
          paste0(
            "RNA-seq supplementary tables cannot be validated against the ",
            "authoritative Series SOFT roster: ",
            conditionMessage(metadata_result)
          )
        ))
      }
      write_tsv(
        metadata_result$metadata,
        evidence_paths$series_soft_sample_metadata
      )
      write_tsv(
        build_expected_sample_coverage_report(
          metadata_result$coverage_audit
        ),
        evidence_paths$series_soft_metadata_coverage
      )
      metadata_result$metadata
    } else {
      series_payload$metadata
    }
    supplementary_metadata_source <- if (isTRUE(fallback_from_incomplete_ncbi)) {
      "complete Series SOFT GSM records"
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
      ranked$file_name[ranked$supported_tabular & ranked$score > 0]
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

    candidate_results <- list()
    if (length(candidate_names)) {
      for (candidate in candidate_names) {
        log_message("INFO", "Validating supplementary candidate: ", candidate)
        candidate_path <- tryCatch(
          download_supplementary_file(candidate),
          error = function(e) e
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
              metadata_mapping_field = NA_character_, stringsAsFactors = FALSE
            )
          )
        } else {
          candidate_results[[candidate]] <- validate_supplementary_candidate(
            candidate_path,
            supplementary_metadata,
            authoritative_text = paste(
              study_class$processing_text, study_class$object_metadata_text
            )
          )
          candidate_results[[candidate]]$report$metadata_roster_source <-
            supplementary_metadata_source
          if (isTRUE(candidate_results[[candidate]]$valid) &&
              isTRUE(fallback_from_incomplete_ncbi)) {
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
      candidate_results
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
          "Unique validated candidate: ", candidate,
          "; inventory_merge_status=",
          supplementary_inventory_merge$inventory_status,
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
        platform_id = series_payload$platform_id,
        object_type = "data.frame", assay_name = "author_supplied_expression"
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

  # Priority 3 is reached only when priority 2 has no unique accepted candidate
  # and priority 1 is unavailable or was narrowly rejected for incomplete Gate
  # 1 coverage. The latter case retains the authoritative-roster requirement.
  series_matrix_route <- function() {
    prepare_lower_routes()
    series_payload <- lower_route_state$series_payload
    if (!is.null(series_payload) &&
      nrow(series_payload$expr) > 0L && ncol(series_payload$expr) > 0L) {
      fallback_from_incomplete_ncbi <-
        identical(ncbi_result$outcome, "rejected") &&
        identical(
          ncbi_result$status,
          "rejected_incomplete_authoritative_coverage"
        )
      if (isTRUE(fallback_from_incomplete_ncbi)) {
        series_observed <- extract_observed_gsm_set(
          colnames(series_payload$expr), stage = "route3_series_matrix"
        )
        series_coverage <- audit_expected_sample_coverage(
          expected_gsm, series_observed, gate = "route3_series_matrix"
        )
        if (!isTRUE(series_coverage$valid)) {
          detail <- paste0(
            "Series Matrix was rejected against the authoritative Series SOFT roster: ",
            "expected=", series_coverage$summary$n_expected,
            ", observed=", series_coverage$summary$n_observed,
            ", matched=", series_coverage$summary$n_matched,
            ", missing=", series_coverage$summary$n_missing, "."
          )
          record_source_decision(
            3L, "GEO Series Matrix", TRUE, TRUE,
            "rejected_incomplete_authoritative_coverage", FALSE, detail
          )
          return(make_route_result(
            "blocked", "rejected_incomplete_authoritative_coverage",
            detail, coverage_audits = list(series_coverage)
          ))
        }
      }
      record_source_decision(
        3L, "GEO Series Matrix", TRUE, TRUE, "accepted", TRUE,
        "Used only after standardized counts and validated supplementary tables were unavailable"
      )
      return(make_route_result(
        "selected", "accepted", selected = TRUE,
        source = "series_matrix", source_name = series_payload$platform_id,
        expr = series_payload$expr,
        sample_metadata = series_payload$metadata,
        feature_annotation = series_payload$annotation,
        platform_id = series_payload$platform_id,
        object_type = series_payload$object_type,
        assay_name = series_payload$assay_name
      ))
    }
    record_source_decision(
      3L, "GEO Series Matrix", !is.null(series_payload), FALSE,
      "not_usable", FALSE, "No usable lower-priority expression matrix"
    )
    make_route_result(
      "blocked", "not_usable",
      paste0(
        "RNA-seq study detected, but no validated expression matrix was found. ",
        "FASTQ/SRA-only studies require a separate RNA-seq alignment and quantification SOP."
      )
    )
  }

  blocked_failure <- function(blocked_result) {
    write_blocked_rnaseq_failure(
      blocked_result$status, blocked_result$detail, evidence_paths,
      coverage_audits = blocked_result$coverage_audits,
      write_tsv_fn = write_tsv,
      ncbi_available = TRUE, ncbi_attempted = TRUE,
      supplementary_available = length(supp_names) > 0L,
      series_matrix_available = !is.null(primary_geo_object)
    )
  }

  route_result <- dispatch_rnaseq_source_routes(
    ncbi_result = ncbi_result,
    accept_ncbi_fn = accept_ncbi_route,
    supplementary_route_fn = supplementary_route,
    series_matrix_route_fn = series_matrix_route,
    blocked_failure_fn = blocked_failure
  )
  if (identical(route_result$outcome, "blocked")) {
    if (!identical(ncbi_result$outcome, "blocked")) {
      write_source_decision_report()
    }
    stop(route_result$detail)
  }
  if (!isTRUE(route_result$selected)) {
    stop("RNA-seq route dispatcher did not return one selected source.")
  }
  expr <- route_result$expr
  sample_metadata <- route_result$sample_metadata
  feature_annotation <- route_result$feature_annotation
  platform_id <- route_result$platform_id
  selected_source <- route_result$source
  selected_source_name <- route_result$source_name
  selected_object_type <- route_result$object_type
  selected_assay_name <- route_result$assay_name
  if (!is.null(route_result$study_class)) {
    study_class <- route_result$study_class
  }
}

write_source_decision_report()

if (is.null(expr) || !nrow(expr) || !ncol(expr)) stop("No usable expression matrix was produced.")
if (is.null(rownames(expr))) rownames(expr) <- paste0("feature_", seq_len(nrow(expr)))
if (is.null(colnames(expr))) stop("Expression matrix has no sample column names.")
if (anyDuplicated(colnames(expr))) stop("Expression matrix contains duplicate sample column names.")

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
sample_mapping <- build_sample_mapping(colnames(expr), sample_metadata)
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
  stop(
    "Expression columns and GEO metadata do not form a complete one-to-one mapping: ",
    paste(sample_bijection$reasons, collapse = " | ")
  )
}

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
  } else if (selected_source == "ncbi_uniform_counts") {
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
  source_kind <- if (selected_source == "ncbi_uniform_counts") {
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
  load_annotation_snapshot(
    annotation_snapshot_spec$snapshot_path,
    annotation_snapshot_spec$manifest_path,
    annotation_snapshot_spec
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
    } else if (scale_type == "rnaseq_raw_counts") {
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

context_text <- paste(
  c(colnames(expr), selected_source_name),
  collapse = " "
)
authoritative_scale_text <- if (selected_source == "ncbi_uniform_counts") {
  "NCBI uniformly computed raw counts generated with featureCounts"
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
  technology = study_class$technology
)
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

if (scale_class$confidence == "low" && STOP_WHEN_UNCERTAIN) {
  stop("Expression scale could not be classified with adequate confidence: ",
       scale_class$type, ". GSM VALUE-description fallback status: ",
       gsm_value_description_status,
       ". No final expression files were written.")
}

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

  source_wording <- switch(
    selected_source,
    ncbi_uniform_counts =
      "the NCBI uniformly computed RNA-seq count matrix",
    validated_supplementary_table = if (
      identical(expression_scale, "rnaseq_raw_counts")
    ) {
      "the author-supplied raw gene-count matrix"
    } else {
      "the author-supplied expression matrix"
    },
    series_matrix = "the processed GEO Series Matrix",
    stop("Methods draft selected source is unsupported: ", selected_source)
  )
  scale_wording <- switch(
    expression_scale,
    rnaseq_raw_counts = "values were retained as raw counts",
    processed_log_like =
      "the deposited values were used on their processed log-like scale",
    microarray_processed_log_like =
      "the deposited values were used on their processed log-like scale",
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
    " expression data were obtained with GEOquery version ",
    geoquery_version, " from ", source_wording, source_detail,
    ", and ", scale_wording, "."
  )

  basis <- c(
    "selected_source", "technology", "scale", "sample_mapping"
  )
  mapping_clause <- paste0(
    "Expression columns were verified to map one-to-one to GEO sample ",
    "metadata"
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
      "raw counts were summed within stable gene identifiers"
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

  sentences <- c(sentence_one, sentence_two)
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
    microarray_processed_log_like =
      "Processed microarray values on a log-like scale",
    processed_log_like = "Processed values on a log-like scale",
    rnaseq_tpm = "TPM abundance values",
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
    ncbi_uniform_counts =
      "NCBI uniformly computed RNA-seq count matrix",
    validated_supplementary_table = paste0(
      if (identical(expression_scale, "rnaseq_raw_counts")) {
        "Author-supplied raw gene-count matrix"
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

build_primary_output_list <- function(
    project_dir, gse_id, gene_level_generated,
    visualization_output_status, visualization_output_file) {
  project_dir <- reporting_scalar_text(project_dir, "project directory")
  gse_id <- toupper(reporting_scalar_text(gse_id, "GSE accession"))
  if (!grepl("^GSE[0-9]+$", gse_id)) {
    stop("Primary Outputs received an invalid GSE accession.")
  }
  if (!is.logical(gene_level_generated) ||
      length(gene_level_generated) != 1L ||
      is.na(gene_level_generated)) {
    stop("Primary Outputs gene-level status must be one logical value.")
  }
  candidates <- c(
    "Sample metadata" =
      file.path("01_metadata", paste0(gse_id, "_sample_metadata.tsv")),
    "Sample mapping" =
      file.path("01_metadata", paste0(gse_id, "_sample_mapping.tsv")),
    "Expression as downloaded" =
      file.path("03_expression", paste0(
        gse_id, "_expression_as_downloaded.tsv"
      )),
    "Feature annotation" =
      file.path("02_annotation", paste0(gse_id, "_feature_annotation.tsv"))
  )
  if (isTRUE(gene_level_generated)) {
    candidates <- c(
      candidates,
      "Gene-level expression" =
        file.path("03_expression", paste0(
          gse_id, "_expression_gene_level.tsv"
        )),
      "Gene annotation" =
        file.path("02_annotation", paste0(
          gse_id, "_gene_annotation.tsv"
        ))
    )
  }
  if (identical(visualization_output_status, "generated")) {
    visualization_output_file <- reporting_scalar_text(
      visualization_output_file, "visualization output file"
    )
    candidates <- c(
      candidates, "Visualization matrix" = visualization_output_file
    )
  }
  exists <- vapply(
    candidates,
    function(path) file.exists(file.path(project_dir, path)),
    logical(1)
  )
  if (!all(exists)) {
    stop(
      "Primary Outputs cannot point to missing files: ",
      paste(candidates[!exists], collapse = ", ")
    )
  }
  if (length(candidates) > 7L) {
    stop("Primary Outputs exceeded the seven-file reporting limit.")
  }
  list(
    paths = unname(candidates),
    readme_lines = c(
      "## Primary Outputs",
      "",
      paste0("- ", names(candidates), ": `", candidates, "`")
    )
  )
}

build_detailed_records <- function(project_dir) {
  project_dir <- reporting_scalar_text(project_dir, "project directory")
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
  exists <- vapply(
    sub("/$", "", records$location),
    function(path) dir.exists(file.path(project_dir, path)),
    logical(1)
  )
  records <- records[exists, , drop = FALSE]
  if (!nrow(records)) {
    stop("Detailed Records found no existing record directories.")
  }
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
    "- For RNA-seq, the workflow prioritizes NCBI uniformly computed raw counts, followed by validated supplementary tables and then Series Matrix data.",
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
  if (identical(expression_scale, "rnaseq_raw_counts")) {
    limitations <- c(
      limitations,
      paste0(
        "Deposited count values were used; raw-read alignment and raw-read ",
        "preprocessing were not performed."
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

expression_source_path <- file.path(
  dirs$expression, paste0(gse_id, "_expression_as_downloaded.tsv")
)
write_feature_expression(
  expr, expression_source_path, output_expression_columns
)

if (!is.null(collapsed$expr)) {
  write_gene_expression(
    collapsed$expr,
    collapsed$annotation,
    file.path(dirs$expression, paste0(gse_id, "_expression_gene_level.tsv")),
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

visualization_input_level <- if (!is.null(collapsed$expr)) {
  "gene_level"
} else {
  "feature_level"
}
visualization_identifier_column <- if (!is.null(collapsed$expr)) {
  "gene_key"
} else {
  "feature_row_id"
}
visualization_output_status <- if (CREATE_LOG2_VISUALIZATION_COPY) {
  "not_generated"
} else {
  "disabled"
}
visualization_output_file <- "Not generated"
if (CREATE_LOG2_VISUALIZATION_COPY) {
  log_input_is_gene_level <- !is.null(collapsed$expr)
  log_input <- if (log_input_is_gene_level) collapsed$expr else expr
  log_expr <- create_log2_copy(log_input, scale_class$type)
  if (!is.null(log_expr)) {
    log_path <- file.path(
      dirs$expression,
      paste0(gse_id, "_expression_log2_for_visualization.tsv")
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
    visualization_output_file <- file.path(
      "03_expression", basename(log_path)
    )
  } else if (grepl(
    "processed_log|vst|rlog|transformed", scale_class$type
  )) {
    visualization_output_status <- "not_generated_input_already_transformed"
  } else if (any(log_input < 0, na.rm = TRUE)) {
    visualization_output_status <- "not_generated_negative_values"
  }
}

write_tsv(sample_metadata_out,
          file.path(dirs$metadata, paste0(gse_id, "_sample_metadata.tsv")))
write_tsv(sample_mapping,
          file.path(dirs$metadata, paste0(gse_id, "_sample_mapping.tsv")))
write_tsv(sample_bijection_report,
          file.path(dirs$reports, paste0(gse_id, "_sample_bijection_report.tsv")))
write_tsv(annotation_std,
          file.path(dirs$annotation, paste0(gse_id, "_feature_annotation.tsv")))
if (!is.null(collapsed$annotation)) {
  write_tsv(collapsed$annotation,
            file.path(dirs$annotation, paste0(gse_id, "_gene_annotation.tsv")))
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
annotation_source_symbol_nonempty <- sum(
  annotation_nonempty(annotation_std$source_gene_symbol)
)
annotation_official_symbol_nonempty <- sum(
  annotation_nonempty(annotation_std$official_gene_symbol)
)
annotation_ensembl_nonempty <- sum(
  annotation_nonempty(annotation_std$ensembl_gene_id)
)
annotation_entrez_nonempty <- sum(
  annotation_nonempty(annotation_std$entrez_gene_id)
)
annotation_all_three_nonempty <- sum(
  annotation_nonempty(annotation_std$official_gene_symbol) &
    annotation_nonempty(annotation_std$ensembl_gene_id) &
    annotation_nonempty(annotation_std$entrez_gene_id)
)
annotation_excel_date_like_count <- sum(annotation_std$excel_date_like)
annotation_excel_date_resolved_count <- sum(
  annotation_std$excel_date_like &
    annotation_nonempty(annotation_std$gene_key)
)
annotation_excel_date_unresolved_count <-
  annotation_excel_date_like_count - annotation_excel_date_resolved_count
annotation_conflict_count <- sum(annotation_std$mapping_status == "conflict")
annotation_ambiguous_count <- sum(
  annotation_std$mapping_status == "ambiguous"
)
annotation_unmapped_count <- sum(annotation_std$mapping_status == "unmapped")
gene_level_features_eligible <- sum(
  annotation_nonempty(annotation_std$gene_key)
)
gene_level_features_excluded <-
  nrow(annotation_std) - gene_level_features_eligible
excluded_status <- annotation_std$mapping_status[
  !annotation_nonempty(annotation_std$gene_key)
]
excluded_status_counts <- sort(table(excluded_status))
gene_level_exclusion_reasons <- if (length(excluded_status_counts)) {
  paste(
    names(excluded_status_counts), as.integer(excluded_status_counts),
    sep = "=", collapse = ";"
  )
} else {
  "None"
}
gene_key_namespaces <- annotation_std$gene_key_namespace[
  annotation_nonempty(annotation_std$gene_key)
]
gene_key_namespace_table <- sort(table(gene_key_namespaces))
gene_key_namespace_counts <- if (length(gene_key_namespace_table)) {
  paste(
    names(gene_key_namespace_table), as.integer(gene_key_namespace_table),
    sep = "=", collapse = ";"
  )
} else {
  "None"
}
eligible_key_counts <- table(annotation_std$gene_key[
  annotation_nonempty(annotation_std$gene_key)
])
gene_level_duplicate_groups <- sum(eligible_key_counts > 1L)

annotation_reference_dataset <- if (is.null(annotation_snapshot_spec)) {
  "Not resolved"
} else {
  annotation_snapshot_spec$dataset
}
annotation_reference_attributes <- if (is.null(annotation_snapshot_spec)) {
  "Not resolved"
} else {
  paste(
    annotation_snapshot_spec$official_symbol_attribute,
    "ensembl_gene_id", "entrezgene_id", "description",
    sep = ";"
  )
}
annotation_reference_snapshot_file <- if (
  is.null(annotation_snapshot_spec)
) {
  "Not resolved"
} else {
  basename(annotation_snapshot_spec$snapshot_path)
}
annotation_reference_snapshot_sha256 <- if (
  identical(annotation_snapshot$status, "available")
) {
  annotation_snapshot$manifest$file_sha256
} else {
  "Not available"
}
annotation_reference_snapshot_rows <- if (
  identical(annotation_snapshot$status, "available")
) {
  as.character(annotation_snapshot$manifest$row_count)
} else {
  "0"
}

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
  ncbi_uniform_counts_available = ncbi_counts_available,
  ncbi_uniform_counts_probe_status = ncbi_counts_probe_status,
  ncbi_rnaseq_link_validation_status = ncbi_link_validation$status,
  ncbi_rnaseq_link_probe_error = ncbi_counts_probe_error %||% "None",
  geoquery_rnaseq_quantification_advisory = ncbi_counts_geoquery_advisory,
  geoquery_rnaseq_advisory_error = ncbi_counts_advisory_error %||% "None",
  ncbi_rnaseq_raw_count_url_count = ncbi_counts_raw_url_count,
  ncbi_rnaseq_annotation_url_count = ncbi_counts_annotation_url_count,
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
  !is.null(collapsed$expr) &&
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
  gene_level_generated = !is.null(collapsed$expr),
  collapse_methods = actual_collapse_methods
)

# The exact executable was copied and hashed when staging was established so
# retained failures and successes use the same script-identity contract.

# Package versions and GEOquery API capabilities were already written by the
# early-provenance coordinator. Rewriting them here could create contradictory
# success/failure evidence, so the successful path reuses those canonical files.

# README
source_fallback_from_incomplete_ncbi <- isTRUE(
  identical(study_class$technology, "rnaseq") &&
    exists("ncbi_result", inherits = FALSE) &&
    identical(ncbi_result$outcome, "rejected") &&
    identical(
      ncbi_result$status,
      "rejected_incomplete_authoritative_coverage"
    ) &&
    identical(selected_source, "validated_supplementary_table")
)
review_notes <- build_review_notes(
  technology = study_class$technology,
  gene_level_generated = !is.null(collapsed$expr),
  gene_level_features_excluded = gene_level_features_excluded,
  annotation_conflict_count = annotation_conflict_count,
  annotation_ambiguous_count = annotation_ambiguous_count,
  annotation_unmapped_count = annotation_unmapped_count,
  gene_level_duplicate_groups = gene_level_duplicate_groups,
  collapse_methods = actual_collapse_methods,
  source_fallback_from_incomplete_ncbi =
    source_fallback_from_incomplete_ncbi,
  approved_annotation_reference_missing =
    !is.null(annotation_snapshot_spec) &&
    identical(annotation_snapshot_status, "missing")
)
run_summary <- build_run_summary(
  pipeline_version = PIPELINE_VERSION,
  run_id = run_id,
  technology = study_class$technology,
  selected_source = selected_source,
  selected_source_name = selected_source_name,
  expression_scale = scale_class$type,
  sample_mapping_complete = sample_bijection$valid,
  feature_dimensions = c(nrow(expr), ncol(expr)),
  gene_dimensions = if (!is.null(collapsed$expr)) {
    c(nrow(collapsed$expr), ncol(collapsed$expr))
  } else {
    NULL
  },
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
if (!file.exists(scope_report_path)) {
  stop("The complete scope-and-limitations report is missing.")
}
primary_outputs <- build_primary_output_list(
  project_dir = project_dir,
  gse_id = gse_id,
  gene_level_generated = !is.null(collapsed$expr),
  visualization_output_status = visualization_output_status,
  visualization_output_file = visualization_output_file
)
detailed_records <- build_detailed_records(project_dir)
applicable_limitations <- build_applicable_limitations(
  technology = study_class$technology,
  selected_source = selected_source,
  expression_scale = scale_class$type,
  gene_level_generated = !is.null(collapsed$expr),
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

# Manifest and software versions
run_completed_at <- Sys.time()
manifest <- data.frame(
  field = c(
    "pipeline_name", "pipeline_version", "gse_id", "run_id",
    "run_started_at", "run_completed_at", "run_status", "replacement_mode",
    "project_directory", "execution_lock_directory",
    "execution_staging_directory", "replacement_archive_directory",
    "technology", "technology_confidence",
    "direct_assay_metadata_conflict",
    "microarray_direct_assay_evidence", "rnaseq_direct_assay_evidence",
    "microarray_series_narrative_mention",
    "rnaseq_series_narrative_mention",
    "microarray_series_narrative_used", "rnaseq_series_narrative_used",
    "unsupported_direct_assay_evidence",
    "unsupported_series_narrative_mention",
    "expression_scale", "scale_confidence",
    "gsm_value_description_status", "gsm_value_description_used",
    "gsm_value_description_consensus_log2",
    "gsm_value_description_consensus_quantile",
    "primary_quantile_metadata",
    "quantile_linear_assessment_status",
    "gsm_value_description_samples_expected",
    "gsm_value_description_samples_confirmed",
    "gsm_value_description_consensus",
    "gsm_value_description_audit_file",
    "gene_assignment_status", "gene_assignment_column",
    "gene_assignment_features_available",
    "gene_assignment_unique_symbol_features",
    "gene_assignment_features_used",
    "gene_assignment_multiple_symbols_excluded",
    "gene_assignment_malformed_excluded",
    "gene_assignment_no_valid_symbol",
    "gene_assignment_audit_file", "feature_type",
    "gene_level_identifier", "selected_source",
    "selected_source_name", "selected_object_type", "selected_assay_name",
    "geo_gpl_annotation_mode",
    "ncbi_uniform_counts_available", "ncbi_uniform_counts_probe_status",
    "ncbi_rnaseq_link_validation_status", "ncbi_rnaseq_link_probe_error",
    "geoquery_rnaseq_quantification_advisory",
    "geoquery_rnaseq_advisory_error",
    "ncbi_rnaseq_raw_count_url_count",
    "ncbi_rnaseq_annotation_url_count", "ncbi_rnaseq_link_audit_file",
    "sample_bijection_complete",
    "methods_draft_status", "methods_draft_sentence_count",
    "methods_draft_basis", "methods_draft_readme_section",
    "metadata_field_mapping_status",
    "metadata_field_mapping_used", "metadata_field_mapping_audit_file",
    "supplementary_metadata_field_audit_file",
    "supplementary_ranking_file",
    "expression_column_naming_mode",
    "platform_id", "R_version",
    "Bioconductor_version", "package_update_mode_this_run",
    "maintenance_test_gse", "package_versions_file",
    "package_versions_before_update_file", "package_versions_after_update_file",
    "source_decision_file", "sample_bijection_report_file",
    "GEOquery_API_capabilities_file", "RNAseq_advisory_file",
    "early_sessionInfo_file", "NCBI_expected_sample_coverage_file",
    "Series_SOFT_sample_metadata_file",
    "Series_SOFT_metadata_coverage_file",
    "supplementary_expected_sample_coverage_file",
    "supplementary_validation_file",
    "GSEMatrix_roster_crosscheck_file"
  ),
  value = c(
    PIPELINE_NAME, PIPELINE_VERSION, gse_id, run_id,
    as.character(run_started_at), as.character(run_completed_at), "SUCCESS",
    as.character(REPLACE_EXISTING_PROJECT),
    normalizePath(final_project_dir, winslash = "/", mustWork = FALSE),
    normalizePath(lock_dir, winslash = "/", mustWork = FALSE),
    normalizePath(project_dir, winslash = "/", mustWork = FALSE),
    if (isTRUE(REPLACE_EXISTING_PROJECT) && file.exists(final_project_dir)) {
      normalizePath(archived_project_dir, winslash = "/", mustWork = FALSE)
    } else "Not applicable",
    study_class$technology, study_class$confidence,
    as.character(study_class$direct_assay_metadata_conflict),
    as.character(study_class$microarray_direct_assay),
    as.character(study_class$rnaseq_direct_assay),
    as.character(study_class$microarray_narrative_mention),
    as.character(study_class$rnaseq_narrative_mention),
    as.character(study_class$microarray_narrative_used),
    as.character(study_class$rnaseq_narrative_used),
    as.character(study_class$unsupported_direct_assay),
    as.character(study_class$unsupported_narrative_mention),
    scale_class$type, scale_class$confidence,
    gsm_value_description_status,
    as.character(gsm_value_description_used),
    as.character(gsm_value_description_consensus_log2),
    as.character(gsm_value_description_consensus_quantile),
    as.character(primary_quantile_metadata),
    quantile_linear_assessment_status,
    as.character(gsm_value_description_n_expected),
    as.character(gsm_value_description_n_confirmed),
    gsm_value_description_consensus %||% "Not available",
    if (!is.na(gsm_value_description_audit_path)) {
      file.path("07_reports", basename(gsm_value_description_audit_path))
    } else "Not generated",
    gene_assignment_status,
    gene_assignment_column %||% "Not available",
    as.character(gene_assignment_n_available),
    as.character(gene_assignment_n_unique),
    as.character(gene_assignment_n_used),
    as.character(gene_assignment_n_multiple_excluded),
    as.character(gene_assignment_n_malformed),
    as.character(gene_assignment_n_no_valid_symbol),
    if (!is.na(gene_assignment_audit_path)) {
      file.path("02_annotation", basename(gene_assignment_audit_path))
    } else "Not generated",
    feature_type,
    gene_level_identifier, selected_source,
    selected_source_name, selected_object_type, selected_assay_name,
    geo_gpl_annotation_mode,
    as.character(ncbi_counts_available), ncbi_counts_probe_status,
    ncbi_link_validation$status, ncbi_counts_probe_error %||% "None",
    as.character(ncbi_counts_geoquery_advisory),
    ncbi_counts_advisory_error %||% "None",
    as.character(ncbi_counts_raw_url_count),
    as.character(ncbi_counts_annotation_url_count),
    file.path("07_reports", basename(ncbi_link_audit_path)),
    as.character(sample_bijection$valid),
    methods_draft$status,
    as.character(methods_draft$sentence_count),
    methods_draft$basis,
    methods_draft$readme_section,
    metadata_field_mapping_status,
    metadata_field_mapping_used,
    if (!is.na(metadata_field_mapping_audit_path)) {
      file.path("07_reports", basename(metadata_field_mapping_audit_path))
    } else "Not generated",
    if (!is.na(supplementary_metadata_field_audit_path)) {
      file.path(
        "07_reports", basename(supplementary_metadata_field_audit_path)
      )
    } else "Not generated",
    if (!is.na(supplementary_ranking_path)) {
      file.path("09_manifest", basename(supplementary_ranking_path))
    } else "Not generated",
    expression_column_naming_mode,
    platform_id, R.version.string,
    bioconductor_version,
    as.character(UPDATE_PIPELINE_PACKAGES), MAINTENANCE_TEST_GSE,
    file.path("09_manifest", basename(package_versions_path)),
    if (isTRUE(UPDATE_PIPELINE_PACKAGES)) {
      file.path("09_manifest", basename(before_update_path))
    } else "Not generated",
    if (isTRUE(UPDATE_PIPELINE_PACKAGES)) {
      file.path("09_manifest", basename(after_update_path))
    } else "Not generated",
    file.path("07_reports", paste0(gse_id, "_source_decision.tsv")),
    file.path("07_reports", paste0(gse_id, "_sample_bijection_report.tsv")),
    file.path("09_manifest", basename(geoquery_api_path)),
    file.path("09_manifest", basename(evidence_paths$rnaseq_advisory)),
    file.path("09_manifest", basename(evidence_paths$early_session_info)),
    if (file.exists(evidence_paths$ncbi_expected_sample_coverage)) {
      file.path(
        "07_reports", basename(evidence_paths$ncbi_expected_sample_coverage)
      )
    } else "Not generated",
    if (file.exists(evidence_paths$series_soft_sample_metadata)) {
      file.path(
        "00_source", basename(evidence_paths$series_soft_sample_metadata)
      )
    } else "Not generated",
    if (file.exists(evidence_paths$series_soft_metadata_coverage)) {
      file.path(
        "07_reports", basename(evidence_paths$series_soft_metadata_coverage)
      )
    } else "Not generated",
    if (file.exists(evidence_paths$supplementary_expected_sample_coverage)) {
      file.path(
        "07_reports",
        basename(evidence_paths$supplementary_expected_sample_coverage)
      )
    } else "Not generated",
    if (file.exists(evidence_paths$supplementary_validation)) {
      file.path(
        "07_reports", basename(evidence_paths$supplementary_validation)
      )
    } else "Not generated",
    if (file.exists(evidence_paths$gsematrix_roster_crosscheck)) {
      file.path(
        "07_reports", basename(evidence_paths$gsematrix_roster_crosscheck)
      )
    } else "Not generated"
  ),
  stringsAsFactors = FALSE
)
annotation_manifest <- data.frame(
  field = c(
    "annotation_schema_version",
    "annotation_reference_mode",
    "annotation_reference_id",
    "annotation_reference_release",
    "annotation_reference_species",
    "annotation_reference_dataset",
    "annotation_reference_host",
    "annotation_reference_attributes",
    "annotation_reference_snapshot_file",
    "annotation_reference_snapshot_sha256",
    "annotation_reference_snapshot_rows",
    "annotation_reference_status",
    "annotation_source_symbol_nonempty",
    "annotation_official_symbol_nonempty",
    "annotation_ensembl_nonempty",
    "annotation_entrez_nonempty",
    "annotation_all_three_nonempty",
    "annotation_excel_date_like_count",
    "annotation_excel_date_resolved_count",
    "annotation_excel_date_unresolved_count",
    "annotation_conflict_count",
    "annotation_ambiguous_count",
    "annotation_unmapped_count",
    "gene_key_contract_version",
    "gene_key_namespace_counts",
    "gene_level_features_eligible",
    "gene_level_features_excluded",
    "gene_level_exclusion_reasons",
    "gene_level_duplicate_groups",
    "annotation_field_provenance_file",
    "visualization_output_status",
    "visualization_input_level",
    "visualization_identifier_column",
    "visualization_output_file"
  ),
  value = c(
    "annotation_contract_v1",
    "fixed_snapshot_only",
    ANNOTATION_REFERENCE_ID,
    ANNOTATION_REFERENCE_RELEASE,
    annotation_species %||% "Not resolved",
    annotation_reference_dataset,
    ANNOTATION_REFERENCE_HOST,
    annotation_reference_attributes,
    annotation_reference_snapshot_file,
    annotation_reference_snapshot_sha256,
    annotation_reference_snapshot_rows,
    annotation_snapshot_status,
    as.character(annotation_source_symbol_nonempty),
    as.character(annotation_official_symbol_nonempty),
    as.character(annotation_ensembl_nonempty),
    as.character(annotation_entrez_nonempty),
    as.character(annotation_all_three_nonempty),
    as.character(annotation_excel_date_like_count),
    as.character(annotation_excel_date_resolved_count),
    as.character(annotation_excel_date_unresolved_count),
    as.character(annotation_conflict_count),
    as.character(annotation_ambiguous_count),
    as.character(annotation_unmapped_count),
    "stable_gene_key_v1",
    gene_key_namespace_counts,
    as.character(gene_level_features_eligible),
    as.character(gene_level_features_excluded),
    gene_level_exclusion_reasons,
    as.character(gene_level_duplicate_groups),
    file.path(
      "02_annotation",
      paste0(gse_id, "_annotation_field_provenance.tsv")
    ),
    visualization_output_status,
    visualization_input_level,
    visualization_identifier_column,
    visualization_output_file
  ),
  stringsAsFactors = FALSE
)
detailed_run_facts <- rbind(manifest, annotation_manifest)
if (anyDuplicated(detailed_run_facts$field)) {
  stop("Detailed run facts contain duplicate field names.")
}

annotation_machine_status <- if (
  identical(annotation_snapshot_status, "available")
) {
  "AVAILABLE"
} else if (!is.null(annotation_snapshot_spec)) {
  "MISSING_REQUIRED"
} else {
  "NOT_APPLICABLE"
}
gene_machine_status <- if (!is.null(collapsed$expr)) {
  "GENERATED"
} else if (identical(annotation_machine_status, "MISSING_REQUIRED")) {
  "NOT_GENERATED_MISSING_REFERENCE"
} else {
  "NOT_APPLICABLE"
}
action_required_code <- if (
  identical(annotation_machine_status, "MISSING_REQUIRED") &&
    is.null(collapsed$expr)
) {
  "MANUAL_SCIENTIFIC_REVIEW"
} else if (review_notes$note_count > 0L) {
  "REVIEW_NOTES"
} else {
  "NONE"
}
qc_summary <- build_success_qc_summary(
  accession = gse_id,
  technology = study_class$technology,
  selected_source_type = selected_source,
  expression_scale = scale_class$type,
  sample_count = ncol(expr),
  annotation_reference_status = annotation_machine_status,
  gene_level_status = gene_machine_status,
  feature_row_count = nrow(expr),
  gene_row_count = if (is.null(collapsed$expr)) {
    NA_integer_
  } else {
    nrow(collapsed$expr)
  },
  source_fallback = source_fallback_from_incomplete_ncbi,
  annotation_excluded_count = gene_level_features_excluded,
  duplicate_group_count = gene_level_duplicate_groups
)
overall_qc_status <- derive_overall_qc_status("SUCCESS", qc_summary$status)
configuration_snapshot <- build_configuration_snapshot(
  accession = gse_id,
  annotation_reference_filename = if (is.null(annotation_snapshot_spec)) {
    NA_character_
  } else {
    basename(annotation_snapshot_spec$snapshot_path)
  },
  annotation_reference_sha256 = if (
    identical(annotation_snapshot_status, "available")
  ) {
    annotation_snapshot$manifest$file_sha256
  } else {
    NA_character_
  }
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
  sample_count = ncol(expr),
  sample_mapping_status = "COMPLETE",
  feature_row_count = nrow(expr),
  gene_row_count = if (is.null(collapsed$expr)) {
    NA_integer_
  } else {
    nrow(collapsed$expr)
  },
  annotation_reference_status = annotation_machine_status,
  annotation_reference_id = if (
    identical(annotation_machine_status, "NOT_APPLICABLE")
  ) {
    NA_character_
  } else {
    ANNOTATION_REFERENCE_ID
  },
  annotation_reference_release = if (
    identical(annotation_machine_status, "NOT_APPLICABLE")
  ) {
    NA_character_
  } else {
    ANNOTATION_REFERENCE_RELEASE
  },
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
  utils::capture.output(sessionInfo()), evidence_paths$final_session_info,
  useBytes = TRUE
)

failure_context$technology <- study_class$technology
failure_context$expression_scale <- scale_class$type
failure_context$selected_source_type <- selected_source
failure_context$selected_source_name <- selected_source_name
failure_context$sample_count <- ncol(expr)
failure_context$sample_mapping_status <- "COMPLETE"
failure_context$feature_row_count <- nrow(expr)
failure_context$gene_row_count <- if (is.null(collapsed$expr)) {
  NA_integer_
} else {
  nrow(collapsed$expr)
}
failure_context$annotation_reference_status <- annotation_machine_status
failure_context$annotation_reference_id <- run_manifest$annotation_reference_id
failure_context$annotation_reference_release <-
  run_manifest$annotation_reference_release
failure_context$gene_level_status <- gene_machine_status

log_message("INFO", "Workflow completed successfully.")
log_message("INFO", "Final publication target: ", final_project_dir)
log_message("INFO", "Closing the run log before artifact inventory generation.")
close_logging()

unlink(status_path("RUNNING"), force = TRUE)
write_status(
  "SUCCESS",
  extra = c(
    paste0("completed_at: ", format(run_completed_at, "%Y-%m-%d %H:%M:%S %Z")),
    paste0("published_to: ", final_project_dir)
  )
)

# The inventory is the final staged file. It replaces the v0.6.2 MD5/mtime
# checksum table with deterministic project-relative SHA-256 records.
matrix_metadata <- data.frame(
  relative_path = file.path(
    "03_expression", basename(expression_source_path)
  ),
  rows = nrow(expr),
  columns = ncol(expr),
  data_level = "feature",
  expression_scale = scale_class$type,
  stringsAsFactors = FALSE
)
if (!is.null(collapsed$expr)) {
  matrix_metadata <- rbind(
    matrix_metadata,
    data.frame(
      relative_path = file.path(
        "03_expression",
        paste0(gse_id, "_expression_gene_level.tsv")
      ),
      rows = nrow(collapsed$expr),
      columns = ncol(collapsed$expr),
      data_level = "gene",
      expression_scale = scale_class$type,
      stringsAsFactors = FALSE
    )
  )
}
if (identical(visualization_output_status, "generated")) {
  visualization_rows <- if (is.null(collapsed$expr)) {
    nrow(expr)
  } else {
    nrow(collapsed$expr)
  }
  matrix_metadata <- rbind(
    matrix_metadata,
    data.frame(
      relative_path = visualization_output_file,
      rows = visualization_rows,
      columns = ncol(expr),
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
artifact_inventory <- build_artifact_inventory(
  project_dir, gse_id, "SUCCESS", evidence_paths$artifact_inventory,
  matrix_metadata = matrix_metadata
)
write_canonical_tsv(
  artifact_inventory, evidence_paths$artifact_inventory
)
validate_machine_record_schema(project_dir, gse_id)

archived_existing <- FALSE
if (file.exists(final_project_dir)) {
  if (!isTRUE(REPLACE_EXISTING_PROJECT)) {
    stop("Final project appeared during execution; refusing to overwrite it: ", final_project_dir)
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
  stop("Could not atomically publish the completed staging directory to: ", final_project_dir)
}

failure_context$run_success <- TRUE
if (!is.null(run_context)) {
  run_context$final_dir <- final_project_dir
  run_context$failed_dir <- NULL
}
invisible(final_project_dir)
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
# When main() completes successfully, the finalized project path is returned
# and no failure handling is required.
#
# ----------------------------------------------------------------------------
# FAILURE EXECUTION
# ----------------------------------------------------------------------------
#
# If an error occurs anywhere inside main(), the cleanup procedures registered
# in Section 1 run first.
#
# These procedures close the log, remove provisional success indicators,
# preserve the failed staging project when configured and release the execution
# lock when appropriate.
#
# After cleanup, this outer handler:
#
# - receives the final error message;
# - checks whether a failed-run directory was retained;
# - appends the error message to the FAILED record and failure Manifest;
# - reports the failed-run location when available; and
# - terminates Rscript with a non-zero exit status.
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
# When a failed-run directory is retained, review its FAILED record, failure
# Manifest and run log.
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
    main(gse_id, run_context = run_context),
    error = function(e) {
      error_text <- gsub("[\t\r\n]+", " ", conditionMessage(e))
      failed_dir <- run_context$failed_dir
      failed_run_retained <- FALSE
      if (!is.null(failed_dir) && dir.exists(failed_dir)) {
        failed_status <- file.path(failed_dir, "FAILED")
        retained_run_id <- if (
          !is.null(run_context$run_id) &&
          length(run_context$run_id) == 1L &&
          !is.na(run_context$run_id) &&
          nzchar(as.character(run_context$run_id))
        ) {
          as.character(run_context$run_id)
        } else {
          "Not available"
        }
        classification <- classify_failure_record(error_text)
        retained_context <- run_context$failure_context
        if (is.environment(retained_context)) {
          old_root <- normalizePath(
            retained_context$project_dir,
            winslash = "/", mustWork = FALSE
          )
          old_prefix <- paste0(old_root, "/")
          retained_context$evidence_paths <- lapply(
            retained_context$evidence_paths,
            function(path) {
              normalized <- normalizePath(
                path, winslash = "/", mustWork = FALSE
              )
              if (startsWith(normalized, old_prefix)) {
                file.path(
                  failed_dir,
                  substring(normalized, nchar(old_prefix) + 1L)
                )
              } else {
                path
              }
            }
          )
          retained_context$project_dir <- failed_dir
          retained_context$failure_reason <- error_text
          retained_context$requested_run_status <-
            classification$run_status
          writeLines(
            c(
              paste0("status: ", classification$run_status),
              paste0("pipeline: ", PIPELINE_NAME, " v", PIPELINE_VERSION),
              paste0("gse_id: ", toupper(trimws(gse_id))),
              paste0("run_id: ", retained_run_id),
              paste0(
                "time: ",
                format(
                  retained_context$run_completed_at,
                  "%Y-%m-%d %H:%M:%S %Z"
                )
              ),
              paste0("error_message: ", error_text)
            ),
            failed_status, useBytes = TRUE
          )
          write_failure_machine_records(
            retained_context, failed_dir, classification
          )
        }
        message("[FATAL] Failed run retained at: ", failed_dir)
        failed_run_retained <- TRUE
      }
      message("[FATAL] ", error_text)
      if (failed_run_retained) {
        stop(
          paste0(
            "SOP-GEO-001 failed. Review the FAILED record, canonical run ",
            "manifest, QC summary and run log if present."
          ),
          call. = FALSE
        )
      }
      stop(
        "SOP-GEO-001 stopped before staging began; no failed-run directory was created. Review the fatal message above.",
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

  # Deliberately do not catch runner errors. Workflow failures must retain the
  # original outer failure handling and propagate as Rscript exit status 1.
  runner(parsed$gse_id)
  invisible(0L)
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
