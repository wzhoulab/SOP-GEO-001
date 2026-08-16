# SOP-GEO-001 canonical machine-record values and assembly.
# Loaded only by the verified formal R entrypoint; this file has no dispatch.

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

is_relative_posix_path <- function(path) {
  path <- as.character(path)
  length(path) == 1L && !is.na(path) && nzchar(path) &&
    !grepl("\\\\", path) &&
    !grepl("^/", path) &&
    !grepl("^[A-Za-z]:", path) &&
    !grepl("^[A-Za-z][A-Za-z0-9+.-]*://", path) &&
    !grepl("(^|/)\\.\\.?(/|$)", path)
}

stage1_delivery_paths <- function(project_root = "") {
  join <- function(...) {
    if (nzchar(project_root)) file.path(project_root, ...) else file.path(...)
  }
  list(multi_units_root = join("03_expression", "units"),
       run_status = join("09_manifest", "delivery", "run_status.json"),
       gse_manifest = join("09_manifest", "delivery", "gse_manifest.json"),
       gsm_manifest = join("09_manifest", "delivery", "gsm_manifest.tsv"),
       source_manifest = join("09_manifest", "delivery", "source_manifest.tsv"))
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
  if (startsWith(relative_path, "03_expression/units/")) {
    name <- basename(relative_path)
    return(if (grepl("matrix", name)) "expression" else
      if (grepl("metadata|identity", name)) "metadata" else
      if (grepl("annotation|provenance", name)) "annotation" else "manifest")
  }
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
  if (startsWith(relative_path, "03_expression/units/")) {
    return(switch(name, feature_level_matrix.tsv = "feature",
      gene_level_matrix.tsv = "gene", sample_metadata.tsv = "sample",
      sample_identity_map.tsv = "sample", feature_annotation.tsv = "annotation",
      provenance.tsv = "annotation", unit_manifest.json = "manifest",
      source_file_references.tsv = "manifest", "project"))
  }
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
    unname(stage1_delivery_paths()[c(
      "run_status", "gse_manifest", "gsm_manifest", "source_manifest"
    )]),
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
      startsWith(relative_path, "03_expression/units/") ||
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
