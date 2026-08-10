# SOP-GEO-001 canonical machine-record filesystem and validation adapter.
# Loaded only by the verified formal R entrypoint; this file has no dispatch.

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
