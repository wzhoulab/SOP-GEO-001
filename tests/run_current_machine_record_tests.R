#!/usr/bin/env Rscript

# Long-term current schema-v1 machine-record contracts.
# Synthetic persisted projects only; no network, package installation or GEO.
# Human reporting wording and historical helper bytes are tested elsewhere or
# intentionally outside current authority.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) != 1L) {
  stop("Could not resolve the current machine-record test path.", call. = FALSE)
}
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root)
Sys.setenv(TZ = "UTC")

CURRENT_VERSION <- trimws(readLines("VERSION", warn = FALSE)[[1L]])
CANDIDATE <- paste0("SOP_GEO_001_v", CURRENT_VERSION, ".R")
pipeline <- new.env(parent = baseenv())
sys.source(CANDIDATE, envir = pipeline)

tests_run <- 0L
tests_passed <- 0L
fail <- function(...) stop(paste0(..., collapse = ""), call. = FALSE)
expect_true <- function(value, message) {
  if (!isTRUE(value)) fail(message)
  invisible(TRUE)
}
expect_identical <- function(actual, expected, message) {
  if (!identical(actual, expected)) {
    fail(
      message,
      "\nExpected: ", paste(capture.output(str(expected)), collapse = " "),
      "\nActual: ", paste(capture.output(str(actual)), collapse = " ")
    )
  }
  invisible(TRUE)
}
expect_error <- function(fn, message) {
  error <- tryCatch({
    fn()
    NULL
  }, error = identity)
  if (!inherits(error, "error")) fail(message)
  invisible(error)
}
run_test <- function(description, fn) {
  tests_run <<- tests_run + 1L
  passed <- tryCatch({
    fn()
    TRUE
  }, error = function(e) {
    cat("[FAIL] ", description, ": ", conditionMessage(e), "\n", sep = "")
    FALSE
  })
  if (passed) {
    tests_passed <<- tests_passed + 1L
    cat("[PASS] ", description, "\n", sep = "")
  }
  invisible(passed)
}

machine_paths <- function(root, accession) {
  list(
    run_manifest = file.path(
      root, "08_manifest", paste0(accession, "_run_manifest.tsv")
    ),
    qc_summary = file.path(
      root, "08_manifest", paste0(accession, "_qc_summary.tsv")
    ),
    configuration_snapshot = file.path(
      root, "08_manifest", paste0(accession, "_configuration_snapshot.tsv")
    ),
    artifact_inventory = file.path(
      root, "08_manifest", paste0(accession, "_artifact_inventory.tsv")
    ),
    session_info = file.path(
      root, "08_manifest", paste0(accession, "_sessionInfo.txt")
    )
  )
}

write_minimal_readme <- function(root, accession, status, reason = NULL) {
  lines <- c(
    paste0("# ", accession), "",
    "## Run Summary", "",
    paste0("Run status: ", status),
    if (!is.null(reason)) paste0("Reason: ", reason) else NULL,
    "", "## Review Notes", "", "Synthetic machine-record fixture.",
    "", "## Suggested Methods wording", "",
    "Human wording is owned by the scientific/reporting suite.",
    "", "## Primary Outputs", "", "Synthetic persisted files.",
    "", "## Detailed Records", "",
    "`06_reports/`, `07_logs/`, and `08_manifest/`.",
    "", "## Applicable Limitations", "",
    "Synthetic machine-record fixture only."
  )
  writeLines(lines, file.path(root, "README.md"), useBytes = TRUE)
}

make_directories <- function(root) {
  for (directory in sprintf("%02d_%s", 0:8, c(
    "source", "metadata", "annotation", "expression", "results",
    "figures", "reports", "logs", "manifest"
  ))) {
    dir.create(file.path(root, directory), recursive = TRUE)
  }
}

success_cases <- list(
  list(
    name = "normal success with generated gene-level matrix",
    accession = "GSE910001", technology = "rnaseq",
    source_type = "ncbi_geo_uniform_counts",
    source_name = "NCBI GEO uniformly computed RNA-seq counts",
    expression_scale = "rnaseq_raw_counts",
    samples = 3L, feature_rows = 20L, gene_rows = 10L,
    annotation_status = "AVAILABLE", gene_status = "GENERATED",
    source_fallback = FALSE, excluded = 2L, duplicates = 3L,
    expected_overall = "PASS_WITH_NOTE", expected_action = "REVIEW_NOTES"
  ),
  list(
    name = "legitimate feature-level-only success",
    accession = "GSE910002", technology = "rnaseq",
    source_type = "series_matrix", source_name = "GPL910002",
    expression_scale = "processed_log_like",
    samples = 3L, feature_rows = 18L, gene_rows = NA_integer_,
    annotation_status = "NOT_APPLICABLE", gene_status = "NOT_APPLICABLE",
    source_fallback = FALSE, excluded = 0L, duplicates = 0L,
    expected_overall = "PASS", expected_action = "NONE"
  ),
  list(
    name = "missing required annotation reference requires manual review",
    accession = "GSE910003", technology = "rnaseq",
    source_type = "ncbi_geo_uniform_counts",
    source_name = "NCBI GEO uniformly computed RNA-seq counts",
    expression_scale = "rnaseq_raw_counts",
    samples = 3L, feature_rows = 20L, gene_rows = NA_integer_,
    annotation_status = "MISSING_REQUIRED",
    gene_status = "NOT_GENERATED_MISSING_REFERENCE",
    source_fallback = FALSE, excluded = 20L, duplicates = 0L,
    expected_overall = "REVIEW_REQUIRED",
    expected_action = "MANUAL_SCIENTIFIC_REVIEW"
  ),
  list(
    name = "available reference with no stable gene key requires review notes",
    accession = "GSE910004", technology = "microarray",
    source_type = "series_matrix", source_name = "GPL910004",
    expression_scale = "microarray_processed_log_like",
    samples = 3L, feature_rows = 20L, gene_rows = NA_integer_,
    annotation_status = "AVAILABLE", gene_status = "NOT_APPLICABLE",
    source_fallback = FALSE, excluded = 20L, duplicates = 0L,
    expected_overall = "PASS_WITH_NOTE",
    expected_action = "REVIEW_NOTES"
  )
)

make_success_project <- function(case) {
  root <- tempfile(paste0("current_machine_", case$accession, "_"))
  make_directories(root)
  paths <- machine_paths(root, case$accession)
  script <- pipeline$capture_current_script(root)
  writeLines("status: SUCCESS", file.path(root, "SUCCESS"), useBytes = TRUE)
  writeLines(
    "synthetic success log",
    file.path(root, "07_logs", paste0(case$accession, "_run.log")),
    useBytes = TRUE
  )
  evidence <- c(
    file.path("06_reports", paste0(case$accession, "_data_type_report.tsv")),
    file.path("06_reports", paste0(case$accession, "_source_decision.tsv")),
    file.path(
      "06_reports", paste0(case$accession, "_sample_bijection_report.tsv")
    ),
    file.path(
      "02_annotation", "resolved_annotation_mapping.tsv.gz"
    ),
    file.path(
      "03_expression",
      paste0(case$accession, "_feature_expression_matrix.tsv")
    )
  )
  if (identical(case$gene_status, "GENERATED")) {
    evidence <- c(
      evidence,
      file.path(
        "03_expression", paste0(case$accession, "_gene_expression_matrix.tsv")
      )
    )
  }
  for (relative in evidence) {
    writeLines("synthetic persisted artifact", file.path(root, relative))
  }
  package_path <- file.path(
    root, "08_manifest", paste0(case$accession, "_package_versions.tsv")
  )
  pipeline$write_canonical_tsv(
    data.frame(
      package = c("GEOquery", "Biobase"),
      version = c("2.74.0", "2.66.0"),
      stringsAsFactors = FALSE
    ),
    package_path
  )
  writeLines("synthetic sessionInfo", paths$session_info)
  write_minimal_readme(root, case$accession, "SUCCESS")

  qc <- pipeline$build_success_qc_summary(
    accession = case$accession,
    technology = case$technology,
    selected_source_type = case$source_type,
    expression_scale = case$expression_scale,
    sample_count = case$samples,
    annotation_reference_status = case$annotation_status,
    gene_level_status = case$gene_status,
    feature_row_count = case$feature_rows,
    gene_row_count = case$gene_rows,
    source_fallback = case$source_fallback,
    annotation_excluded_count = case$excluded,
    duplicate_group_count = case$duplicates
  )
  overall <- pipeline$derive_overall_qc_status("SUCCESS", qc$status)
  qc_actions <- unique(qc$action_required_code)
  action <- if ("MANUAL_SCIENTIFIC_REVIEW" %in% qc_actions) {
    "MANUAL_SCIENTIFIC_REVIEW"
  } else if ("REVIEW_NOTES" %in% qc_actions) {
    "REVIEW_NOTES"
  } else {
    "NONE"
  }
  pipeline$write_canonical_tsv(qc, paths$qc_summary)
  reference_sha <- if (identical(case$annotation_status, "AVAILABLE")) {
    "ae202ea47fcb72eb926887bb4e52979f5b8650b29d4fe5ae499f20de8b841355"
  } else {
    NA_character_
  }
  configuration <- pipeline$build_configuration_snapshot(
    case$accession,
    annotation_reference_filename = if (identical(
      case$annotation_status, "NOT_APPLICABLE"
    )) {
      NA_character_
    } else {
      "gencode_v36_gene_table.tsv"
    },
    annotation_reference_sha256 = reference_sha,
    annotation_reference_release = if (identical(
      case$annotation_status, "NOT_APPLICABLE"
    )) {
      NA_character_
    } else {
      "36"
    }
  )
  pipeline$write_canonical_tsv(configuration, paths$configuration_snapshot)
  manifest <- pipeline$build_run_manifest_record(
    accession = case$accession,
    run_id = paste0("synthetic_", tolower(case$accession)),
    run_status = "SUCCESS",
    overall_qc_status = overall,
    action_required_code = action,
    pipeline_name = pipeline$PIPELINE_NAME,
    pipeline_version = pipeline$PIPELINE_VERSION,
    script_filename = script$filename,
    script_sha256 = script$sha256,
    run_started_at = as.POSIXct("2026-07-27 12:00:00", tz = "UTC"),
    run_completed_at = as.POSIXct("2026-07-27 12:01:00", tz = "UTC"),
    technology = case$technology,
    expression_scale = case$expression_scale,
    selected_source_type = case$source_type,
    selected_source_name = case$source_name,
    sample_count = case$samples,
    sample_mapping_status = "COMPLETE",
    feature_row_count = case$feature_rows,
    gene_row_count = case$gene_rows,
    annotation_reference_status = case$annotation_status,
    annotation_reference_id = if (identical(
      case$annotation_status, "NOT_APPLICABLE"
    )) {
      NA_character_
    } else {
      pipeline$ANNOTATION_REFERENCE_ID
    },
    annotation_reference_release = if (identical(
      case$annotation_status, "NOT_APPLICABLE"
    )) {
      NA_character_
    } else {
      "36"
    },
    gene_level_status = case$gene_status,
    qc_summary_path = file.path("08_manifest", basename(paths$qc_summary)),
    configuration_snapshot_path = file.path(
      "08_manifest", basename(paths$configuration_snapshot)
    ),
    artifact_inventory_path = file.path(
      "08_manifest", basename(paths$artifact_inventory)
    ),
    run_log_path = file.path(
      "07_logs", paste0(case$accession, "_run.log")
    )
  )
  pipeline$write_canonical_tsv(manifest, paths$run_manifest)
  matrix_metadata <- data.frame(
    relative_path = file.path(
      "03_expression",
      paste0(case$accession, "_feature_expression_matrix.tsv")
    ),
    rows = case$feature_rows, columns = case$samples,
    data_level = "feature", expression_scale = case$expression_scale,
    stringsAsFactors = FALSE
  )
  if (identical(case$gene_status, "GENERATED")) {
    matrix_metadata <- rbind(
      matrix_metadata,
      data.frame(
        relative_path = file.path(
          "03_expression",
          paste0(case$accession, "_gene_expression_matrix.tsv")
        ),
        rows = case$gene_rows, columns = case$samples,
        data_level = "gene", expression_scale = case$expression_scale,
        stringsAsFactors = FALSE
      )
    )
  }
  inventory <- pipeline$build_artifact_inventory(
    root, case$accession, "SUCCESS", paths$artifact_inventory,
    matrix_metadata
  )
  pipeline$write_canonical_tsv(inventory, paths$artifact_inventory)
  validated <- pipeline$validate_machine_record_schema(root, case$accession)
  list(
    root = root, paths = paths,
    manifest = validated$run_manifest,
    qc = validated$qc_summary,
    configuration = validated$configuration_snapshot,
    inventory = validated$artifact_inventory,
    expected_overall = case$expected_overall,
    expected_action = case$expected_action
  )
}

make_failure_project <- function(accession, reason, error = NULL) {
  root <- tempfile(paste0("current_machine_failure_", accession, "_"))
  retained <- paste0(root, "_retained")
  final <- paste0(root, "_final")
  for (directory in c("07_logs", "08_manifest")) {
    dir.create(file.path(root, directory), recursive = TRUE)
  }
  paths <- machine_paths(root, accession)
  script <- pipeline$capture_current_script(root)
  writeLines("status: RUNNING", file.path(root, "RUNNING"))
  writeLines(
    reason, file.path(root, "07_logs", paste0(accession, "_run.log"))
  )
  context <- new.env(parent = emptyenv())
  context$pipeline_name <- pipeline$PIPELINE_NAME
  context$pipeline_version <- pipeline$PIPELINE_VERSION
  context$script_filename <- script$filename
  context$script_sha256 <- script$sha256
  context$gse_id <- accession
  context$run_id <- paste0("synthetic_", accession)
  context$run_started_at <- as.POSIXct("2026-07-27 12:00:00", tz = "UTC")
  context$project_dir <- root
  context$final_project_dir <- final
  context$failed_dir <- retained
  context$preserve_failed_runs <- TRUE
  context$run_context <- new.env(parent = emptyenv())
  context$evidence_paths <- list(
    running = file.path(root, "RUNNING"),
    success = file.path(root, "SUCCESS"),
    failed = file.path(root, "FAILED"),
    run_manifest = paths$run_manifest,
    qc_summary = paths$qc_summary,
    configuration_snapshot = paths$configuration_snapshot,
    artifact_inventory = paths$artifact_inventory,
    final_session_info = paths$session_info
  )
  context$run_success <- FALSE
  context$failure_prepared <- FALSE
  context$failure_log_fn <- function() invisible(NULL)
  # Facts established before failure must survive finalization.
  context$technology <- "rnaseq"
  context$selected_source_type <- "ncbi_geo_uniform_counts"
  context$selected_source_name <- "NCBI GEO uniformly computed RNA-seq counts"
  context$expression_scale <- "rnaseq_raw_counts"
  context$sample_count <- 3L
  context$sample_mapping_status <- "COMPLETE"
  context$feature_row_count <- 20L
  context$gene_row_count <- NA_integer_
  context$annotation_reference_status <- "NOT_EVALUATED"
  context$annotation_reference_id <- NA_character_
  context$annotation_reference_release <- NA_character_
  context$gene_level_status <- "NOT_EVALUATED"

  retained_observed <- pipeline$prepare_failed_run(
    context, close_logging_fn = function() invisible(NULL)
  )
  expect_identical(retained_observed, retained, "Failed staging was not retained.")
  context$run_completed_at <- as.POSIXct("2026-07-27 12:01:00", tz = "UTC")
  owner_d_session <- pipeline$new_owner_d_session(
    paste0(accession, ":", context$run_id),
    pipeline$owner_d_execution_context(context),
    pipeline$owner_d_scientific_bindings(),
    pipeline$owner_d_reason_evidence_from_condition(
      error, paste0(accession, ":", context$run_id)
    ),
    pipeline$owner_d_operational_evidence(error)
  )
  classification <- pipeline$owner_d_failure_classification_projection(
    owner_d_session$directive$terminal_projection
  )
  pipeline$write_failure_machine_records(
    context, retained, classification, reason
  )
  validated <- pipeline$validate_machine_record_schema(retained, accession)
  expect_true(!dir.exists(final), "Failed project was published.")
  list(
    root = retained, original = root, final = final,
    paths = machine_paths(retained, accession),
    manifest = validated$run_manifest,
    qc = validated$qc_summary,
    configuration = validated$configuration_snapshot,
    inventory = validated$artifact_inventory,
    reason = reason
  )
}

success_projects <- list()
for (case in success_cases) {
  run_test(case$name, function() {
    project <- make_success_project(case)
    success_projects[[case$accession]] <<- project
    expect_identical(
      project$manifest$overall_qc_status, project$expected_overall,
      "Success overall-QC status changed."
    )
    expect_identical(
      project$manifest$action_required_code, project$expected_action,
      "Success action-required code changed."
    )
    expect_identical(
      colnames(project$manifest), pipeline$RUN_MANIFEST_COLUMNS,
      "Success manifest schema changed."
    )
  })
}

run_test(
  "available reference feature exclusions validate as success with review notes",
  function() {
    project <- success_projects[["GSE910004"]]
    expect_true(
      project$manifest$run_status == "SUCCESS" &&
        project$manifest$annotation_reference_status == "AVAILABLE" &&
        project$manifest$gene_level_status == "NOT_APPLICABLE" &&
        project$manifest$overall_qc_status == "PASS_WITH_NOTE" &&
        project$manifest$action_required_code == "REVIEW_NOTES",
      "Available-reference feature-only manifest semantics changed."
    )
    annotation_qc <- project$qc[
      project$qc$check_id == "ANNOTATION_REFERENCE", , drop = FALSE
    ]
    expect_true(
      nrow(annotation_qc) == 1L &&
        annotation_qc$status == "PASS_WITH_NOTE" &&
        annotation_qc$action_required_code == "REVIEW_NOTES" &&
        grepl("20 feature rows", annotation_qc$note, fixed = TRUE),
      "Annotation exclusions were not retained as a QC review note."
    )
    validated <- pipeline$validate_machine_record_schema(
      project$root, "GSE910004"
    )
    expect_identical(
      validated$run_manifest$action_required_code,
      "REVIEW_NOTES",
      "Validated manifest action did not derive from QC review notes."
    )
  }
)

run_test(
  "product-owned reference identity remains schema-v1 without download provenance",
  function() {
    project <- success_projects[["GSE910001"]]
    expect_true(
      project$manifest$annotation_reference_status == "AVAILABLE" &&
        project$manifest$annotation_reference_id ==
          "gencode-gene-table-v1" &&
        project$manifest$annotation_reference_release == "36",
      "Available annotation reference identity changed."
    )
    configuration_values <- stats::setNames(
      project$configuration$value, project$configuration$key
    )
    expect_identical(
      unname(configuration_values[["annotation_reference_filename"]]),
      "gencode_v36_gene_table.tsv",
      "Product-owned annotation reference filename changed."
    )
    expect_identical(
      unname(configuration_values[["annotation_reference_sha256"]]),
      "ae202ea47fcb72eb926887bb4e52979f5b8650b29d4fe5ae499f20de8b841355",
      "Product-owned annotation reference SHA-256 changed."
    )
    records <- list(
      project$manifest, project$qc,
      project$configuration, project$inventory
    )
    expect_true(
      all(vapply(
        records,
        function(record) all(record$schema_version == "1"),
        logical(1)
      )),
      "Reference identity change altered machine schema version."
    )
    serialized <- paste(
      unlist(records, use.names = FALSE), collapse = "\n"
    )
    prohibited <- c(
      "github.com/wzhoulab/annotation-reference-artifacts",
      "annotation-r110-v1",
      "releases/download/annotation-r110-v1",
      "ensembl110_",
      ".part",
      ".annotation_reference_install_",
      "/home/", "/tmp/"
    )
    for (pattern in prohibited) {
      expect_true(
        !grepl(pattern, serialized, fixed = TRUE),
        paste0(
          "Machine records leaked annotation installation provenance: ",
          pattern
        )
      )
    }
    validated <- pipeline$validate_machine_record_schema(
      project$root, "GSE910001"
    )
    expect_identical(
      colnames(validated$run_manifest), pipeline$RUN_MANIFEST_COLUMNS,
      "Automatic installation changed canonical manifest columns."
    )
  }
)

failure_cases <- list(
  list(
    accession = "GSE910011",
    reason = "Synthetic structured Review boundary.",
    error = "structured_review", status = "STOPPED_FOR_REVIEW",
    code = "SCIENTIFIC_REVIEW_REQUIRED"
  ),
  list(
    accession = "GSE910012",
    reason = "Could not resolve host during external access.",
    error = structure(
      list(message = "Could not resolve host during external access.", call = NULL),
      class = c("sop_geo_external_access_failure", "error", "condition")
    ),
    status = "FAILED", code = "EXTERNAL_ACCESS_FAILURE"
  ),
  list(
    accession = "GSE910013",
    reason = "Required package namespace is unavailable.",
    error = NULL,
    status = "FAILED", code = "ENVIRONMENT_FAILURE"
  ),
  list(
    accession = "GSE910014",
    reason = "Required output artifact validation failed.",
    error = NULL,
    status = "FAILED", code = "REQUIRED_OUTPUT_VALIDATION_FAILED"
  ),
  list(
    accession = "GSE910015",
    reason = "Synthetic arithmetic pipeline defect.",
    error = NULL,
    status = "FAILED", code = "PIPELINE_ERROR"
  )
)

failure_projects <- list()
for (case in failure_cases) {
  run_test(paste("failure machine record:", case$code), function() {
    case_error <- if (identical(case$error, "structured_review")) {
      pipeline$new_scientific_review_condition(case$reason)
    } else if (is.null(case$error)) {
      simpleError(case$reason)
    } else {
      case$error
    }
    project <- make_failure_project(case$accession, case$reason, case_error)
    failure_projects[[case$accession]] <<- project
    expect_identical(
      project$manifest$run_status, case$status,
      "Failure run-status vocabulary changed."
    )
    expect_identical(
      project$manifest$failure_reason_code, case$code,
      "Failure-reason vocabulary changed."
    )
    expect_identical(
      project$manifest$technology, "rnaseq",
      "Partial scientific technology fact was not retained."
    )
    expect_identical(
      project$manifest$selected_source_type, "ncbi_geo_uniform_counts",
      "Partial source fact was not retained."
    )
    readme <- paste(readLines(file.path(project$root, "README.md")), collapse = "\n")
    marker <- paste(readLines(file.path(project$root, "FAILED")), collapse = "\n")
    expect_true(
      grepl(case$reason, readme, fixed = TRUE) &&
        grepl(case$reason, marker, fixed = TRUE),
      "Actual failure reason was not persisted."
    )
  })
}

run_test("success and failure use one exact schema and controlled vocabularies", function() {
  manifests <- lapply(
    c(success_projects, failure_projects), `[[`, "manifest"
  )
  expect_true(
    all(vapply(
      manifests,
      function(x) identical(colnames(x), pipeline$RUN_MANIFEST_COLUMNS),
      logical(1)
    )),
    "Success/failure manifest schemas differ."
  )
  observed_status <- unique(vapply(
    manifests, function(x) x$run_status[[1L]], character(1)
  ))
  expect_true(
    all(observed_status %in% c("SUCCESS", "STOPPED_FOR_REVIEW", "FAILED")),
    "Run-status vocabulary changed."
  )
  expect_true(
    all(vapply(
      manifests,
      function(x) x$overall_qc_status[[1L]] %in%
        c("PASS", "PASS_WITH_NOTE", "REVIEW_REQUIRED", "FAIL"),
      logical(1)
    )),
    "Overall-QC vocabulary changed."
  )
})

run_test("configuration snapshot has exact fixed effective keys", function() {
  for (project in c(success_projects, failure_projects)) {
    expect_identical(
      project$configuration$key, pipeline$CONFIGURATION_SNAPSHOT_KEYS,
      "Configuration snapshot keys/order changed."
    )
  }
})

run_test("artifact inventory paths, SHA-256, self row and required rules validate", function() {
  for (project in c(success_projects, failure_projects)) {
    inventory <- project$inventory
    expect_identical(
      inventory$relative_path,
      sort(inventory$relative_path, method = "radix"),
      "Artifact inventory paths are not deterministic."
    )
    self <- inventory$relative_path == file.path(
      "08_manifest",
      paste0(project$manifest$accession, "_artifact_inventory.tsv")
    )
    expect_identical(sum(self), 1L, "Artifact inventory self row is not unique.")
    expect_true(is.na(inventory$sha256[self]), "Self row has a checksum.")
    expect_identical(
      inventory$validation_status[self], "SELF_NOT_CHECKSUMMED",
      "Self-row validation status changed."
    )
    for (i in which(!self)) {
      expect_identical(
        pipeline$sha256_file_machine(
          file.path(project$root, inventory$relative_path[[i]])
        ),
        inventory$sha256[[i]],
        "Persisted artifact SHA-256 is incorrect."
      )
    }
    required <- inventory[inventory$required == "TRUE", , drop = FALSE]
    expect_true(
      nrow(required) > 0L && all(required$exists == "TRUE"),
      "Required-artifact rules produced a missing file."
    )
  }
})

run_test("package versions and sessionInfo remain indexed supporting records", function() {
  for (project in success_projects) {
    accession <- project$manifest$accession
    relative <- project$inventory$relative_path
    expect_true(
      file.path(
        "08_manifest", paste0(accession, "_package_versions.tsv")
      ) %in% relative,
      "Package versions are not indexed."
    )
    expect_true(
      file.path(
        "08_manifest", paste0(accession, "_sessionInfo.txt")
      ) %in% relative,
      "sessionInfo is not indexed."
    )
  }
  for (project in failure_projects) {
    expect_true(
      file.exists(project$paths$session_info),
      "Failure sessionInfo is absent."
    )
  }
})

run_test("canonical records reject absolute paths and credential-like values", function() {
  for (project in c(success_projects, failure_projects)) {
    expect_true(
      all(vapply(
        list(
          project$manifest, project$qc,
          project$configuration, project$inventory
        ),
        pipeline$machine_values_are_safe, logical(1)
      )),
      "A canonical record contains an unsafe value."
    )
  }
  expect_true(
    !pipeline$machine_values_are_safe(data.frame(
      value = paste0("/", "tmp", "/outside"), stringsAsFactors = FALSE
    )),
    "Absolute path was accepted."
  )
  expect_true(
    !pipeline$machine_values_are_safe(data.frame(
      value = "token=synthetic-secret-value", stringsAsFactors = FALSE
    )),
    "Credential-like value was accepted."
  )
})

clone_project <- function(source) {
  destination <- tempfile("current_machine_clone_")
  dir.create(destination)
  directories <- list.dirs(source, recursive = TRUE, full.names = TRUE)
  relative_directories <- substring(directories, nchar(source) + 2L)
  for (relative in relative_directories[nzchar(relative_directories)]) {
    dir.create(file.path(destination, relative), recursive = TRUE)
  }
  files <- list.files(
    source, recursive = TRUE, full.names = TRUE, all.files = TRUE,
    include.dirs = FALSE, no.. = TRUE
  )
  relative_files <- substring(files, nchar(source) + 2L)
  copied <- file.copy(files, file.path(destination, relative_files))
  expect_true(all(copied), "Could not clone a machine-record fixture.")
  destination
}

run_test("validator rejects malformed or missing canonical records", function() {
  source <- success_projects[["GSE910001"]]$root
  accession <- "GSE910001"
  mutations <- list(
    missing_record = function(root) {
      unlink(machine_paths(root, accession)$configuration_snapshot)
    },
    wrong_columns = function(root) {
      path <- machine_paths(root, accession)$qc_summary
      value <- pipeline$read_canonical_tsv(path)
      value$unexpected <- "x"
      pipeline$write_canonical_tsv(value, path)
    },
    bad_status = function(root) {
      path <- machine_paths(root, accession)$run_manifest
      value <- pipeline$read_canonical_tsv(path)
      value$run_status <- "RUNNING"
      pipeline$write_canonical_tsv(value, path)
    },
    missing_evidence = function(root) {
      path <- machine_paths(root, accession)$qc_summary
      value <- pipeline$read_canonical_tsv(path)
      value$evidence_path[[2L]] <- "06_reports/missing.tsv"
      pipeline$write_canonical_tsv(value, path)
    },
    absolute_path = function(root) {
      path <- machine_paths(root, accession)$run_manifest
      value <- pipeline$read_canonical_tsv(path)
      value$run_log_path <- paste0("/", "tmp", "/outside.log")
      pipeline$write_canonical_tsv(value, path)
    },
    secret = function(root) {
      path <- machine_paths(root, accession)$configuration_snapshot
      value <- pipeline$read_canonical_tsv(path)
      value$value[[2L]] <- "token=synthetic-secret-value"
      pipeline$write_canonical_tsv(value, path)
    }
  )
  for (name in names(mutations)) {
    root <- clone_project(source)
    on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
    mutations[[name]](root)
    expect_error(
      function() pipeline$validate_machine_record_schema(root, accession),
      paste0("Validator accepted malformed case: ", name)
    )
  }
})

run_test("historical run script identity uses accepted historical evidence", function() {
  source <- success_projects[["GSE910001"]]$root
  accession <- "GSE910001"
  root <- clone_project(source)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  path <- machine_paths(root, accession)$run_manifest
  value <- pipeline$read_canonical_tsv(path)
  value$script_filename <- "SOP_GEO_001_v1.5.0.R"
  value$script_sha256 <-
    "463a32cd1c0671d23c8e1af6d499c5b51387243a8bb79f77b8f8eddc85645905"
  pipeline$write_canonical_tsv(value, path)
  validated <- pipeline$validate_machine_record_schema(root, accession)
  expect_identical(
    validated$run_manifest$script_filename, "SOP_GEO_001_v1.5.0.R",
    "Accepted historical script identity was not retained."
  )
  # An unrecorded historical identity is rejected.
  value$script_sha256 <- strrep("0", 64L)
  pipeline$write_canonical_tsv(value, path)
  expect_error(
    function() pipeline$validate_machine_record_schema(root, accession),
    "Validator accepted an unrecorded historical script identity."
  )
})

run_test("canonical TSV serialization is deterministic", function() {
  project <- success_projects[["GSE910001"]]
  records <- list(
    project$manifest, project$qc, project$configuration, project$inventory
  )
  for (record in records) {
    first <- tempfile("canonical_first_")
    second <- tempfile("canonical_second_")
    on.exit(unlink(c(first, second), force = TRUE), add = TRUE)
    pipeline$write_canonical_tsv(record, first)
    pipeline$write_canonical_tsv(record, second)
    expect_identical(
      readBin(first, "raw", n = file.info(first)$size),
      readBin(second, "raw", n = file.info(second)$size),
      "Repeated canonical serialization changed bytes."
    )
  }
  signature <- paste(c("GSM6205700", "GSM6205701"),
                     collapse = intToUtf8(28L))
  encoded <- pipeline$stage1_json_encode(list(mapping_signature = signature))
  decoded <- jsonlite::fromJSON(
    encoded, simplifyVector = FALSE
  )$mapping_signature
  expect_true(!any(charToRaw(encoded) == as.raw(28L)),
              "Schema-v1 JSON retained a literal U+001C byte.")
  expect_identical(
    charToRaw(decoded), charToRaw(signature),
    "Schema-v1 JSON control-character round-trip changed decoded bytes."
  )
})

run_test("each final project persists exactly one canonical record of each type", function() {
  for (project in c(success_projects, failure_projects)) {
    accession <- project$manifest$accession
    expected <- sort(c(
      paste0(accession, "_run_manifest.tsv"),
      paste0(accession, "_qc_summary.tsv"),
      paste0(accession, "_configuration_snapshot.tsv"),
      paste0(accession, "_artifact_inventory.tsv")
    ))
    observed <- sort(basename(list.files(
      file.path(project$root, "08_manifest"),
      pattern = paste0(
        "^", accession,
        "_(run_manifest|qc_summary|configuration_snapshot|artifact_inventory)\\.tsv$"
      )
    )))
    expect_identical(observed, expected, "Canonical final record set changed.")
  }
})

# ---------------------------------------------------------------------------
# Gene-level layout and multi-contributor joining. The production writers live
# inside the verified main() body; extract their definitions so the actual
# writer bytes are exercised without running a full pipeline.

writer_env <- new.env(parent = pipeline)
for (writer_expression in as.list(body(pipeline$main))) {
  if (is.call(writer_expression) && length(writer_expression) == 3L &&
      identical(writer_expression[[1L]], as.name("<-")) &&
      is.symbol(writer_expression[[2L]])) {
    writer_value <- tryCatch(
      eval(writer_expression[[3L]], envir = writer_env),
      error = function(error) NULL
    )
    if (is.function(writer_value)) {
      assign(
        as.character(writer_expression[[2L]]), writer_value,
        envir = writer_env
      )
    }
  }
}

make_gene_writer_annotation <- function() {
  data.frame(
    feature_row_id = c("f1", "f2", "f3"),
    original_feature_id = c("g1", "g1b", "g2"),
    feature_id_namespace = rep("ensembl_gene", 3L),
    source_gene_symbol = rep(NA_character_, 3L),
    source_ensembl_gene_id = c("ENSG1", "ENSG1", "ENSG2"),
    source_entrez_gene_id = c("1", "1", "2"),
    source_description = rep(NA_character_, 3L),
    official_gene_symbol = c("A", "A", "B"),
    official_symbol_authority = rep("HGNC", 3L),
    gene_symbol = c("A", "A", "B"),
    ensembl_gene_id = c("ENSG1", "ENSG1", "ENSG2"),
    entrez_gene_id = c("1", "1", "2"),
    gene_type = rep("protein_coding", 3L),
    description = rep(NA_character_, 3L),
    gene_key = c(
      "ensembl_gene:ENSG1", "ensembl_gene:ENSG1", "ensembl_gene:ENSG2"
    ),
    gene_key_namespace = rep("ensembl_gene", 3L),
    gene_key_value = c("ENSG1", "ENSG1", "ENSG2"),
    mapping_status = rep("reference_mapped", 3L),
    symbol_status = rep("source_missing_official_available", 3L),
    excel_date_like = rep(FALSE, 3L),
    annotation_source = rep("fixed_reference_snapshot", 3L),
    annotation_reference_id = rep("gencode-gene-table-v1", 3L),
    annotation_conflict_detail = rep(NA_character_, 3L),
    stringsAsFactors = FALSE
  )
}

run_test(
  "gene-level collapse joins contributing source IDs and writes the approved layout",
  function() {
    annotation <- make_gene_writer_annotation()
    expression <- matrix(
      c(1, 2, 3, 4, 5, 6), nrow = 3L,
      dimnames = list(c("f1", "f2", "f3"), c("S1", "S2"))
    )
    collapsed <- writer_env$collapse_expression(
      expression, annotation, "rnaseq", "rnaseq_raw_counts", "gene"
    )
    expect_identical(nrow(collapsed$expr), 2L, "gene group count changed")
    expect_identical(
      collapsed$annotation$source_gene_id, c("g1;g1b", "g2"),
      "contributing source IDs were not joined in source order"
    )
    expect_identical(
      unname(collapsed$expr["ensembl_gene:ENSG1", ]), c(3, 9),
      "raw-count duplicate collapse did not sum within the gene key"
    )
    out <- tempfile(fileext = ".tsv")
    writer_env$write_gene_expression(
      collapsed$expr, collapsed$annotation, out, c("S1", "S2")
    )
    header <- strsplit(readLines(out, n = 1L), "\t", fixed = TRUE)[[1L]]
    expect_identical(
      header,
      c(
        "source_gene_id", "official_gene_symbol", "entrez_gene_id",
        "ensembl_gene_id", "gene_type", "S1", "S2"
      ),
      "gene-level layout changed"
    )
    unlink(out)
  }
)

run_test(
  "feature-level writer preserves the exact original source feature IDs",
  function() {
    expression <- matrix(
      c(1, 2), nrow = 2L, dimnames = list(c("p1", "p1.1"), c("S1"))
    )
    out <- tempfile(fileext = ".tsv")
    # The second raw row repeats the original source ID; the make.unique row
    # key must not leak into the output source_feature_id column.
    writer_env$write_feature_expression(
      expression, out, c("S1"), source_feature_ids = c("p1", "p1")
    )
    lines <- readLines(out)
    header <- strsplit(lines[[1L]], "\t", fixed = TRUE)[[1L]]
    expect_identical(
      header, c("source_feature_id", "S1"),
      "feature-level layout changed"
    )
    first_column <- vapply(
      strsplit(lines[-1L], "\t", fixed = TRUE), `[[`, character(1), 1L
    )
    expect_identical(
      unname(first_column), c("p1", "p1"),
      "repeated original source feature ID was not preserved"
    )
    unlink(out)
  }
)

for (project in c(success_projects, failure_projects)) {
  unlink(project$root, recursive = TRUE, force = TRUE)
  if (!is.null(project$original)) {
    unlink(c(project$original, project$final), recursive = TRUE, force = TRUE)
  }
}

cat("\nCurrent machine-record summary\n")
cat("tests_passed=", tests_passed, "/", tests_run, "\n", sep = "")
if (tests_passed != tests_run) {
  cat("CURRENT_MACHINE_RECORD_TESTS_FAILED\n")
  quit(save = "no", status = 1L, runLast = FALSE)
}
cat("CURRENT_MACHINE_RECORD_TESTS_PASS\n")
