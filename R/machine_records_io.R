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

read_stage4_json_record <- function(path) {
  if (!file.exists(path) || dir.exists(path)) {
    stop("Stage 4 JSON record is missing: ", path)
  }
  if (!requireNamespace("jsonlite", quietly = TRUE)) {
    stop(
      "Stage 4 manifest validation requires the installed jsonlite namespace.",
      call. = FALSE
    )
  }
  jsonlite::fromJSON(path, simplifyVector = FALSE)
}

stage4_manifest_scalar <- function(value, field) {
  value <- as.character(value)
  if (length(value) != 1L || is.na(value) || !nzchar(trimws(value))) {
    stop("Stage 4 manifest requires one non-empty ", field, ".")
  }
  trimws(value)
}

stage4_expected_unit_ids <- function(gse_manifest) {
  if (!is.list(gse_manifest) ||
      !identical(gse_manifest$schema_id, "sop-geo-001/expression-units/1") ||
      !is.list(gse_manifest$expression_units)) {
    stop("Stage 4 GSE manifest schema is invalid.")
  }
  units <- gse_manifest$expression_units
  ids <- vapply(units, function(unit) {
    if (!is.list(unit)) {
      stop("Stage 4 GSE manifest contains a malformed unit summary.")
    }
    stage4_manifest_scalar(unit$unit_id, "expected unit ID")
  }, character(1))
  if (anyDuplicated(ids)) {
    stop("Stage 4 expected unit IDs are duplicated.")
  }
  if (length(ids) && any(grepl("[/\\\\\t\r\n]", ids))) {
    stop("Stage 4 expected unit ID is unsafe.")
  }
  ids
}

validate_stage4_manifest_closure <- function(
    project_root, gse_manifest, unit_manifests,
    artifact_relative_paths = NULL) {
  project_root <- normalizePath(
    project_root, winslash = "/", mustWork = TRUE
  )
  expected_ids <- stage4_expected_unit_ids(gse_manifest)
  layout <- stage1_delivery_paths(project_root)
  relative_layout <- stage1_delivery_paths()
  is_multi_unit_delivery <- length(expected_ids) >= 2L
  annotation_root <- layout$unit_annotation_root
  unit_relative_root <- relative_layout$unit_annotation_root
  actual_directories <- if (is_multi_unit_delivery && dir.exists(annotation_root)) {
    paths <- list.dirs(annotation_root, recursive = FALSE, full.names = TRUE)
    basename(paths[nzchar(paths)])
  } else {
    character()
  }
  actual_directories <- sort(actual_directories, method = "radix")
  if (is_multi_unit_delivery && (anyDuplicated(actual_directories) ||
      !setequal(actual_directories, expected_ids))) {
    stop("Stage 4 unit-directory set does not equal the expected unit set.")
  }
  if (!is_multi_unit_delivery && length(actual_directories)) {
    stop("Single-unit annotation evidence cannot contain unit directories.")
  }

  expected_manifest_paths <- if (is_multi_unit_delivery) {
    file.path(unit_relative_root, expected_ids, "unit_manifest.json")
  } else {
    file.path(unit_relative_root, "unit_manifest.json")
  }
  observed_manifest_paths <- if (is_multi_unit_delivery) {
    list.files(
      annotation_root, pattern = "^unit_manifest\\.json$", recursive = TRUE,
      full.names = TRUE, all.files = TRUE, no.. = TRUE
    )
  } else {
    file.path(annotation_root, "unit_manifest.json")
  }
  observed_manifest_paths <- observed_manifest_paths[file.exists(observed_manifest_paths)]
  prefix <- paste0(project_root, "/")
  observed_manifest_paths <- gsub(
    "\\\\", "/",
    substring(
      normalizePath(
        observed_manifest_paths, winslash = "/", mustWork = TRUE
      ),
      nchar(prefix) + 1L
    )
  )
  if (anyDuplicated(observed_manifest_paths) ||
      !setequal(observed_manifest_paths, expected_manifest_paths)) {
    stop("Stage 4 unit_manifest.json set does not equal the expected set.")
  }

  if (!is.list(unit_manifests) || length(unit_manifests) != length(expected_ids)) {
    stop("Stage 4 unit-manifest object count is invalid.")
  }
  manifest_ids <- vapply(unit_manifests, function(unit) {
    if (!is.list(unit)) stop("Stage 4 unit-manifest object is malformed.")
    stage4_manifest_scalar(unit$unit_id, "unit-manifest ID")
  }, character(1))
  if (anyDuplicated(manifest_ids)) {
    stop("Stage 4 unit-manifest IDs are duplicated.")
  }
  if (!setequal(manifest_ids, expected_ids)) {
    stop("Stage 4 unit-manifest ID set does not equal the expected unit set.")
  }

  delivery_names <- c(
    "run_status", "gse_manifest", "gsm_manifest", "source_manifest"
  )
  expected_delivery <- relative_layout[delivery_names]
  if (!all(file.exists(unlist(layout[delivery_names], use.names = FALSE)))) {
    stop("Stage 4 delivery-record set is incomplete.")
  }

  gse_id <- stage4_manifest_scalar(gse_manifest$gse_id, "GSE ID")
  summaries <- gse_manifest$expression_units
  names(summaries) <- expected_ids
  names(unit_manifests) <- manifest_ids
  unit_manifests <- unit_manifests[expected_ids]
  for (unit_id in expected_ids) {
    summary <- summaries[[unit_id]]
    manifest <- unit_manifests[[unit_id]]
    if (!identical(stage4_manifest_scalar(manifest$gse_id, "unit GSE ID"),
                   gse_id) ||
        !identical(stage4_manifest_scalar(manifest$schema_id,
                                          "unit schema ID"),
                   "sop-geo-001/expression-units/1") ||
        !identical(stage4_manifest_scalar(manifest$route_id,
                                          "unit route ID"),
                   stage4_manifest_scalar(summary$route_id,
                                          "summary route ID")) ||
        !identical(stage4_manifest_scalar(manifest$source_id,
                                          "unit source ID"),
                   stage4_manifest_scalar(summary$source_id,
                                          "summary source ID"))) {
      stop("Stage 4 unit manifest disagrees with its GSE unit summary: ",
           unit_id)
    }
  }

  path_value <- function(value) if (is.null(value)) NA_character_ else as.character(value)
  provenance <- if (is.list(gse_manifest$provenance)) gse_manifest$provenance else list()
  observed_paths <- c(path_value(gse_manifest$source_inventory),
    path_value(provenance$gsm_manifest), path_value(if (is_multi_unit_delivery) {
      provenance$units_directory
    } else provenance$unit_manifest))
  expected_paths <- c(expected_delivery[c("source_manifest", "gsm_manifest")],
    if (is_multi_unit_delivery) relative_layout$unit_annotation_root else if (
      length(expected_manifest_paths)
    ) expected_manifest_paths[[1L]] else NA_character_)
  if (any(!is.na(observed_paths) & observed_paths != expected_paths)) {
    stop("Stage 4 GSE manifest contains a non-canonical path.")
  }
  if (!is.null(artifact_relative_paths)) {
    artifact_relative_paths <- as.character(artifact_relative_paths)
    if (anyNA(artifact_relative_paths) ||
        anyDuplicated(artifact_relative_paths)) {
      stop("Stage 4 artifact inventory paths are missing or duplicated.")
    }
    recorded_unit_manifests <- artifact_relative_paths[grepl(
      if (is_multi_unit_delivery) {
        paste0("^", unit_relative_root,
               "/[^/]+/unit_manifest\\.json$")
      } else {
        paste0("^", unit_relative_root, "/unit_manifest\\.json$")
      }, artifact_relative_paths
    )]
    if (!setequal(recorded_unit_manifests, expected_manifest_paths)) {
      stop("Stage 4 artifact inventory unit-manifest set is not exact.")
    }
    required_unit_artifacts <- unlist(lapply(unit_manifests, function(unit) {
      artifacts <- unlist(unit$artifacts, use.names = FALSE)
      artifacts <- as.character(artifacts[!is.na(artifacts) & nzchar(artifacts)])
      artifacts
    }), use.names = FALSE)
    required_sources <- unique(unlist(lapply(unit_manifests, function(unit) {
      as.character(unlist(unit$source_files, use.names = FALSE))
    }), use.names = FALSE))
    required_paths <- c(
      expected_manifest_paths, required_unit_artifacts, required_sources,
      expected_delivery[["source_manifest"]]
    )
    required_paths <- required_paths[!is.na(required_paths) & nzchar(required_paths)]
    if (!all(required_paths %in% artifact_relative_paths)) {
      stop("Stage 4 artifact inventory omits a required unit or source artifact.")
    }
  }
  invisible(list(
    expected_unit_ids = sort(expected_ids, method = "radix"),
    unit_manifests = unit_manifests
  ))
}

build_artifact_inventory <- function(
    project_root, accession, run_status, inventory_path,
    matrix_metadata = NULL) {
  project_root <- normalizePath(
    project_root, winslash = "/", mustWork = TRUE
  )
  inventory_relative <- file.path(
    "08_manifest", paste0(accession, "_artifact_inventory.tsv")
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

# A historical run records the engine that produced it. The current runtime no
# longer carries that renamed engine, so its identity is accepted only from the
# product-owned record of accepted historical formal entrypoints. This is not a
# general version-compatibility layer: the exact filename and digest must match
# the immutable historical identity evidence.
historical_runtime_script_identity <- function(runtime_root, filename, digest) {
  path <- file.path(
    runtime_root, "validation", "historical_runtime_identity.tsv"
  )
  if (!file.exists(path) || dir.exists(path)) return(NULL)
  table <- tryCatch(
    utils::read.delim(
      path, sep = "\t", header = TRUE, quote = "", comment.char = "",
      stringsAsFactors = FALSE, check.names = FALSE, colClasses = "character"
    ),
    error = function(error) NULL
  )
  expected_columns <- c(
    "product_version", "entrypoint_filename", "entrypoint_sha256",
    "identity_reference"
  )
  if (is.null(table) || !identical(colnames(table), expected_columns)) {
    return(NULL)
  }
  matches <- which(
    table$entrypoint_filename == filename &
      table$entrypoint_sha256 == digest
  )
  if (length(matches) != 1L) return(NULL)
  table[matches, , drop = FALSE]
}

validate_machine_record_schema <- function(project_root, accession) {
  project_root <- normalizePath(
    project_root, winslash = "/", mustWork = TRUE
  )
  accession <- toupper(machine_scalar(accession, "accession"))
  canonical_relative <- c(
    run_manifest = file.path(
      "08_manifest", paste0(accession, "_run_manifest.tsv")
    ),
    qc_summary = file.path(
      "08_manifest", paste0(accession, "_qc_summary.tsv")
    ),
    configuration_snapshot = file.path(
      "08_manifest", paste0(accession, "_configuration_snapshot.tsv")
    ),
    artifact_inventory = file.path(
      "08_manifest", paste0(accession, "_artifact_inventory.tsv")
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
  layout <- stage1_delivery_paths(project_root)
  relative_layout <- stage1_delivery_paths()
  gse_manifest_path <- layout$gse_manifest
  stage4_closure <- NULL
  if (file.exists(gse_manifest_path)) {
    gse_manifest <- read_stage4_json_record(gse_manifest_path)
    expected_unit_ids <- stage4_expected_unit_ids(gse_manifest)
    if (!length(expected_unit_ids)) {
      is_multi_unit_delivery <- FALSE
    } else {
      unit_manifest_paths <- if (length(expected_unit_ids) >= 2L) {
      file.path(
        project_root, relative_layout$unit_annotation_root,
        expected_unit_ids, "unit_manifest.json"
      )
      } else {
        file.path(
          project_root, relative_layout$unit_annotation_root,
          "unit_manifest.json"
        )
      }
      unit_manifests <- lapply(unit_manifest_paths, read_stage4_json_record)
      stage4_closure <- validate_stage4_manifest_closure(
        project_root, gse_manifest, unit_manifests,
        artifact_relative_paths = inventory$relative_path
      )
      is_multi_unit_delivery <- length(
        stage4_closure$expected_unit_ids
      ) >= 2L
    }
  } else {
    is_multi_unit_delivery <- FALSE
  }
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
  keep_source_files <- configuration$value[
    configuration$key == "keep_source_files"
  ]
  if (!identical(keep_source_files, "TRUE")) {
    stop("Configuration snapshot violates fixed source retention.")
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
  obsolete_output_pattern <- paste0(
    "(^|/)(units/|04_scripts/)|",
    "source_wide_nonunit|source_wide_nonunit_gene|",
    "_expression_as_downloaded\\.tsv$|_expression_gene_level\\.tsv$|",
    "_expression_log2_for_visualization\\.tsv$|",
    "_feature_annotation\\.tsv$|_gene_annotation\\.tsv$|",
    "_gene_collapse_report\\.tsv$|_annotation_field_provenance\\.tsv$|",
    "(^|/)provenance\\.tsv$"
  )
  if (any(grepl(obsolete_output_pattern, inventory$relative_path))) {
    stop("Artifact inventory contains an obsolete Stage 2/3 output path.")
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
  required_inventory_paths <- c(
    required_inventory_paths,
    if (file.exists(gse_manifest_path)) unname(relative_layout[c(
      "run_status", "gse_manifest", "gsm_manifest", "source_manifest"
    )]) else NULL
  )
  if (!all(required_inventory_paths %in% inventory$relative_path)) {
    stop("Artifact inventory omits a canonical referenced file.")
  }
  if (length(manifest$script_filename) != 1L ||
      is.na(manifest$script_filename) || !nzchar(manifest$script_filename) ||
      grepl("[/\\\\]", manifest$script_filename) ||
      !grepl("^[0-9a-f]{64}$", manifest$script_sha256)) {
    stop("Run-manifest script identity is malformed.")
  }
  runtime_root <- Sys.getenv("SOP_GEO_RUNTIME_ROOT", unset = "")
  script_identity_verified <- FALSE
  if (nzchar(runtime_root)) {
    runtime_script <- file.path(runtime_root, manifest$script_filename)
    script_identity_verified <- file.exists(runtime_script) &&
      !dir.exists(runtime_script) &&
      identical(sha256_file_machine(runtime_script), manifest$script_sha256)
    if (!script_identity_verified) {
      # Historical runs are accepted only through the accepted historical
      # entrypoint identity record; they are never required to exist under the
      # renamed current runtime.
      script_identity_verified <- !is.null(historical_runtime_script_identity(
        runtime_root, manifest$script_filename, manifest$script_sha256
      ))
    }
  }
  if (!script_identity_verified) {
    stop(
      "Run-manifest script identity matches neither the verified runtime nor ",
      "an accepted historical entrypoint identity."
    )
  }
  invisible(list(
    run_manifest = manifest, qc_summary = qc,
    configuration_snapshot = configuration,
    artifact_inventory = inventory
  ))
}
