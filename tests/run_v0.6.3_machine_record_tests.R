#!/usr/bin/env Rscript

# SOP-GEO-001 schema-v1 canonical machine-record tests.
# Synthetic files only; no network, GEO access or package installation.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) != 1L) {
  stop("Could not resolve this test script.", call. = FALSE)
}
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
setwd(repo_root)
Sys.setenv(TZ = "UTC")

CANDIDATE_SCRIPT <- "SOP_GEO_001_v0.6.4-dev.R"
FORMAL_BASELINE <- "refs/tags/v0.6.2:SOP_GEO_001_v0.6.2.R"

pipeline <- new.env(parent = baseenv())
sys.source(CANDIDATE_SCRIPT, envir = pipeline)

tests_run <- 0L
tests_passed <- 0L

fail <- function(...) {
  stop(paste0(..., collapse = ""), call. = FALSE)
}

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
  outcome <- tryCatch({
    fn()
    TRUE
  }, error = function(e) {
    cat("[FAIL] ", description, ": ", conditionMessage(e), "\n", sep = "")
    FALSE
  })
  if (outcome) {
    tests_passed <<- tests_passed + 1L
    cat("[PASS] ", description, "\n", sep = "")
  }
  invisible(outcome)
}

machine_paths <- function(root, accession) {
  list(
    run_manifest = file.path(
      root, "09_manifest", paste0(accession, "_run_manifest.tsv")
    ),
    qc_summary = file.path(
      root, "09_manifest", paste0(accession, "_qc_summary.tsv")
    ),
    configuration_snapshot = file.path(
      root, "09_manifest",
      paste0(accession, "_configuration_snapshot.tsv")
    ),
    artifact_inventory = file.path(
      root, "09_manifest", paste0(accession, "_artifact_inventory.tsv")
    ),
    session_info = file.path(
      root, "09_manifest", paste0(accession, "_sessionInfo.txt")
    )
  )
}

source_display <- function(type, name, scale) {
  switch(
    type,
    ncbi_uniform_counts = "NCBI uniformly computed RNA-seq count matrix",
    validated_supplementary_table = paste0(
      if (identical(scale, "rnaseq_raw_counts")) {
        "Author-supplied raw gene-count matrix"
      } else {
        "Author-supplied expression matrix"
      },
      " (", name, ")"
    ),
    series_matrix = paste0("Processed GEO Series Matrix (", name, ")"),
    fail("Unsupported synthetic source.")
  )
}

technology_display <- function(value) {
  if (identical(value, "rnaseq")) "RNA-seq" else "Microarray"
}

scale_display <- function(value) {
  switch(
    value,
    rnaseq_raw_counts = "Raw counts",
    microarray_processed_log_like =
      "Processed microarray values on a log-like scale",
    processed_log_like = "Processed values on a log-like scale",
    "Deposited processed expression values"
  )
}

count_display <- function(value) {
  format(value, big.mark = ",", scientific = FALSE, trim = TRUE)
}

write_success_readme <- function(root, case, action_code) {
  gene_text <- if (identical(case$gene_status, "GENERATED")) {
    paste0(
      "Generated (", count_display(case$gene_rows), " features × ",
      count_display(case$samples), " samples)"
    )
  } else {
    "Not generated"
  }
  annotation_text <- if (identical(case$annotation_status, "AVAILABLE")) {
    "Ensembl release 110 fixed reference"
  } else {
    "No fixed annotation reference used"
  }
  action_text <- if (identical(
    action_code, "MANUAL_SCIENTIFIC_REVIEW"
  )) {
    paste0(
      "Provide the approved annotation reference and rerun if a ",
      "standardized gene-level matrix is required."
    )
  } else {
    pipeline$action_required_text(action_code)
  }
  lines <- c(
    paste0("# ", case$accession),
    "",
    "## Run Summary",
    "",
    "| Item | Result |",
    "|---|---|",
    paste0("| Pipeline version | ", pipeline$PIPELINE_VERSION, " |"),
    paste0("| Run ID | ", case$run_id, " |"),
    "| Run status | SUCCESS |",
    paste0("| Technology | ", technology_display(case$technology), " |"),
    paste0(
      "| Selected source | ",
      source_display(
        case$source_type, case$source_name, case$expression_scale
      ),
      " |"
    ),
    paste0("| Expression scale | ", scale_display(case$expression_scale), " |"),
    "| Sample mapping | Complete one-to-one match to GEO metadata |",
    paste0(
      "| Feature-level matrix | Generated (",
      count_display(case$feature_rows), " features × ",
      count_display(case$samples), " samples) |"
    ),
    paste0("| Gene-level matrix | ", gene_text, " |"),
    paste0("| Annotation reference | ", annotation_text, " |"),
    paste0("| Action required | ", action_text, " |"),
    "",
    "## Review Notes",
    "",
    if (identical(action_code, "NONE")) {
      "No review notes were generated for this run."
    } else {
      "- Synthetic fixture retains the applicable existing review fact."
    },
    "",
    "## Suggested Methods wording",
    "",
    "Synthetic fixture; the production wording contract is tested separately.",
    "",
    "## Primary Outputs",
    "",
    "- Synthetic fixture files only.",
    "",
    "## Detailed Records",
    "",
    "| Location | Contents | Use |",
    "|---|---|---|",
    "| `07_reports/` | Detailed scientific decision evidence | Review decisions |",
    "| `08_logs/` | Execution history and technical messages | Troubleshoot |",
    "| `09_manifest/` | Final run identity, provenance and file records | Audit |",
    "",
    "## Applicable Limitations",
    "",
    "- Synthetic machine-record fixture only."
  )
  writeLines(lines, file.path(root, "README.md"), useBytes = TRUE)
}

make_success_project <- function(case) {
  root <- tempfile(paste0("v063_", case$accession, "_"))
  for (directory in sprintf("%02d_%s", 0:9, c(
    "source", "metadata", "annotation", "expression", "scripts",
    "results", "figures", "reports", "logs", "manifest"
  ))) {
    dir.create(file.path(root, directory), recursive = TRUE)
  }
  paths <- machine_paths(root, case$accession)
  script <- pipeline$capture_current_script(root)
  writeLines("status: SUCCESS", file.path(root, "SUCCESS"), useBytes = TRUE)
  writeLines(
    "synthetic log",
    file.path(
      root, "08_logs", paste0(case$accession, "_run.log")
    ),
    useBytes = TRUE
  )
  required_evidence <- c(
    file.path(
      "07_reports", paste0(case$accession, "_data_type_report.tsv")
    ),
    file.path(
      "07_reports", paste0(case$accession, "_source_decision.tsv")
    ),
    file.path(
      "07_reports", paste0(case$accession, "_sample_bijection_report.tsv")
    ),
    file.path(
      "02_annotation", paste0(case$accession, "_feature_annotation.tsv")
    ),
    file.path(
      "03_expression",
      paste0(case$accession, "_expression_as_downloaded.tsv")
    )
  )
  if (identical(case$gene_status, "GENERATED")) {
    required_evidence <- c(
      required_evidence,
      file.path(
        "02_annotation", paste0(case$accession, "_gene_annotation.tsv")
      ),
      file.path(
        "03_expression",
        paste0(case$accession, "_expression_gene_level.tsv")
      )
    )
  }
  for (relative in required_evidence) {
    writeLines(
      "synthetic persisted artifact", file.path(root, relative),
      useBytes = TRUE
    )
  }
  pipeline$write_canonical_tsv(
    data.frame(
      package = c("GEOquery", "Biobase"),
      version = c("2.74.0", "2.66.0"),
      stringsAsFactors = FALSE
    ),
    file.path(
      root, "09_manifest",
      paste0(case$accession, "_package_versions.tsv")
    )
  )
  writeLines(
    "synthetic sessionInfo", paths$session_info, useBytes = TRUE
  )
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
    duplicate_group_count = case$duplicate_groups
  )
  overall <- pipeline$derive_overall_qc_status("SUCCESS", qc$status)
  action_code <- if (identical(
    case$annotation_status, "MISSING_REQUIRED"
  )) {
    "MANUAL_SCIENTIFIC_REVIEW"
  } else if (any(qc$status == "PASS_WITH_NOTE")) {
    "REVIEW_NOTES"
  } else {
    "NONE"
  }
  write_success_readme(root, case, action_code)
  pipeline$write_canonical_tsv(
    qc, paths$qc_summary
  )
  reference_sha <- if (identical(
    case$annotation_status, "AVAILABLE"
  )) {
    paste(rep("a", 64L), collapse = "")
  } else {
    NA_character_
  }
  pipeline$write_canonical_tsv(
    pipeline$build_configuration_snapshot(
      case$accession,
      annotation_reference_filename = if (identical(
        case$annotation_status, "NOT_APPLICABLE"
      )) {
        NA_character_
      } else {
        "ensembl110_human_gene_crosswalk.tsv"
      },
      annotation_reference_sha256 = reference_sha
    ),
    paths$configuration_snapshot
  )
  started <- as.POSIXct("2026-07-25 12:00:00", tz = "UTC")
  completed <- as.POSIXct("2026-07-25 12:01:00", tz = "UTC")
  manifest <- pipeline$build_run_manifest_record(
    accession = case$accession,
    run_id = case$run_id,
    run_status = "SUCCESS",
    overall_qc_status = overall,
    action_required_code = action_code,
    pipeline_name = pipeline$PIPELINE_NAME,
    pipeline_version = pipeline$PIPELINE_VERSION,
    script_filename = script$filename,
    script_sha256 = script$sha256,
    run_started_at = started,
    run_completed_at = completed,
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
      pipeline$ANNOTATION_REFERENCE_RELEASE
    },
    gene_level_status = case$gene_status,
    qc_summary_path = file.path(
      "09_manifest", basename(paths$qc_summary)
    ),
    configuration_snapshot_path = file.path(
      "09_manifest", basename(paths$configuration_snapshot)
    ),
    artifact_inventory_path = file.path(
      "09_manifest", basename(paths$artifact_inventory)
    ),
    run_log_path = file.path(
      "08_logs", paste0(case$accession, "_run.log")
    )
  )
  pipeline$write_canonical_tsv(manifest, paths$run_manifest)
  matrix_metadata <- data.frame(
    relative_path = file.path(
      "03_expression",
      paste0(case$accession, "_expression_as_downloaded.tsv")
    ),
    rows = case$feature_rows,
    columns = case$samples,
    data_level = "feature",
    expression_scale = case$expression_scale,
    stringsAsFactors = FALSE
  )
  if (identical(case$gene_status, "GENERATED")) {
    matrix_metadata <- rbind(
      matrix_metadata,
      data.frame(
        relative_path = file.path(
          "03_expression",
          paste0(case$accession, "_expression_gene_level.tsv")
        ),
        rows = case$gene_rows,
        columns = case$samples,
        data_level = "gene",
        expression_scale = case$expression_scale,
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
    root = root, paths = paths, manifest = validated$run_manifest,
    qc = validated$qc_summary, configuration = validated$configuration_snapshot,
    inventory = validated$artifact_inventory
  )
}

make_failure_project <- function(
    accession, reason, expected_status) {
  root <- tempfile(paste0("v063_", accession, "_"))
  retained <- paste0(root, "_retained")

  for (directory in c("04_scripts", "08_logs", "09_manifest")) {
    dir.create(file.path(root, directory), recursive = TRUE)
  }

  paths <- machine_paths(root, accession)
  script <- pipeline$capture_current_script(root)

  writeLines(
    "status: RUNNING",
    file.path(root, "RUNNING"),
    useBytes = TRUE
  )
  writeLines(
    "synthetic failure log",
    file.path(root, "08_logs", paste0(accession, "_run.log")),
    useBytes = TRUE
  )

  evidence_paths <- list(
    running = file.path(root, "RUNNING"),
    success = file.path(root, "SUCCESS"),
    failed = file.path(root, "FAILED"),
    run_manifest = paths$run_manifest,
    qc_summary = paths$qc_summary,
    configuration_snapshot = paths$configuration_snapshot,
    artifact_inventory = paths$artifact_inventory,
    final_session_info = paths$session_info
  )

  context <- new.env(parent = emptyenv())
  context$pipeline_name <- pipeline$PIPELINE_NAME
  context$pipeline_version <- pipeline$PIPELINE_VERSION
  context$script_filename <- script$filename
  context$script_sha256 <- script$sha256
  context$gse_id <- accession
  context$run_id <- paste0("synthetic_", tolower(expected_status))
  context$run_started_at <- as.POSIXct(
    "2026-07-25 12:00:00", tz = "UTC"
  )
  context$project_dir <- root
  context$final_project_dir <- paste0(root, "_final")
  context$failed_dir <- retained
  context$preserve_failed_runs <- TRUE
  context$run_context <- new.env(parent = emptyenv())
  context$evidence_paths <- evidence_paths
  context$run_success <- FALSE
  context$failure_prepared <- FALSE
  context$failure_log_fn <- function() invisible(NULL)

  result <- pipeline$prepare_failed_run(
    context,
    close_logging_fn = function() invisible(NULL)
  )

  expect_identical(
    result,
    retained,
    "Failure project was not retained."
  )

  context$run_completed_at <- as.POSIXct(
    "2026-07-25 12:01:00", tz = "UTC"
  )

  requested_status <- if (
    identical(expected_status, "STOPPED_FOR_REVIEW")
  ) {
    "STOPPED_FOR_REVIEW"
  } else {
    NULL
  }

  classification <- pipeline$classify_failure_record(
    reason,
    requested_status = requested_status
  )

  pipeline$write_failure_machine_records(
    context,
    retained,
    classification,
    reason
  )

  validated <- pipeline$validate_machine_record_schema(
    retained,
    accession
  )

  expect_identical(
    validated$run_manifest$run_status,
    expected_status,
    "Failure run status is incorrect."
  )

  list(
    root = retained,
    paths = machine_paths(retained, accession),
    manifest = validated$run_manifest,
    qc = validated$qc_summary,
    configuration = validated$configuration_snapshot,
    inventory = validated$artifact_inventory
  )
}

clone_project <- function(source) {
  destination <- tempfile("v063_clone_")
  dir.create(destination)
  directories <- list.dirs(source, recursive = TRUE, full.names = TRUE)
  relative_directories <- substring(
    directories, nchar(source) + 2L
  )
  relative_directories <- relative_directories[nzchar(relative_directories)]
  for (relative in relative_directories) {
    dir.create(file.path(destination, relative), recursive = TRUE)
  }
  files <- list.files(
    source, recursive = TRUE, full.names = TRUE, all.files = TRUE,
    include.dirs = FALSE, no.. = TRUE
  )
  relative_files <- substring(files, nchar(source) + 2L)
  copied <- file.copy(files, file.path(destination, relative_files))
  if (!all(copied)) fail("Could not clone a synthetic machine project.")
  destination
}

success_cases <- list(
  list(
    name = "NCBI RNA-seq raw counts plus sum",
    accession = "GSE900311", run_id = "synthetic_ncbi_sum",
    technology = "rnaseq", source_type = "ncbi_uniform_counts",
    source_name = "GEOquery::getRNASeqData",
    expression_scale = "rnaseq_raw_counts", samples = 3L,
    feature_rows = 20L, gene_rows = 10L,
    annotation_status = "AVAILABLE", gene_status = "GENERATED",
    source_fallback = FALSE, excluded = 2L, duplicate_groups = 3L,
    expected_overall = "PASS_WITH_NOTE",
    expected_action = "REVIEW_NOTES"
  ),
  list(
    name = "author raw counts without duplicate aggregation",
    accession = "GSE900312", run_id = "synthetic_author_counts",
    technology = "rnaseq",
    source_type = "validated_supplementary_table",
    source_name = "author_counts.tsv.gz",
    expression_scale = "rnaseq_raw_counts", samples = 4L,
    feature_rows = 24L, gene_rows = 20L,
    annotation_status = "AVAILABLE", gene_status = "GENERATED",
    source_fallback = TRUE, excluded = 4L, duplicate_groups = 0L,
    expected_overall = "PASS_WITH_NOTE",
    expected_action = "REVIEW_NOTES"
  ),
  list(
    name = "microarray max-mean",
    accession = "GSE900313", run_id = "synthetic_microarray",
    technology = "microarray", source_type = "series_matrix",
    source_name = "GPL900313",
    expression_scale = "microarray_processed_log_like", samples = 5L,
    feature_rows = 30L, gene_rows = 12L,
    annotation_status = "AVAILABLE", gene_status = "GENERATED",
    source_fallback = FALSE, excluded = 8L, duplicate_groups = 2L,
    expected_overall = "PASS_WITH_NOTE",
    expected_action = "REVIEW_NOTES"
  ),
  list(
    name = "legitimate feature-level-only",
    accession = "GSE900314", run_id = "synthetic_feature_only",
    technology = "rnaseq", source_type = "series_matrix",
    source_name = "GPL900314", expression_scale = "processed_log_like",
    samples = 3L, feature_rows = 18L, gene_rows = NA_integer_,
    annotation_status = "NOT_APPLICABLE", gene_status = "NOT_APPLICABLE",
    source_fallback = FALSE, excluded = 0L, duplicate_groups = 0L,
    expected_overall = "PASS", expected_action = "NONE"
  ),
  list(
    name = "missing fixed annotation reference",
    accession = "GSE900315", run_id = "synthetic_missing_reference",
    technology = "rnaseq", source_type = "ncbi_uniform_counts",
    source_name = "GEOquery::getRNASeqData",
    expression_scale = "rnaseq_raw_counts", samples = 3L,
    feature_rows = 20L, gene_rows = NA_integer_,
    annotation_status = "MISSING_REQUIRED",
    gene_status = "NOT_GENERATED_MISSING_REFERENCE",
    source_fallback = FALSE, excluded = 20L, duplicate_groups = 0L,
    expected_overall = "REVIEW_REQUIRED",
    expected_action = "MANUAL_SCIENTIFIC_REVIEW"
  )
)

success_projects <- list()
for (case in success_cases) {
  run_test(case$name, function() {
    project <- make_success_project(case)
    success_projects[[case$accession]] <<- project
    expect_identical(
      project$manifest$overall_qc_status, case$expected_overall,
      "Overall QC derivation is incorrect."
    )
    expect_identical(
      project$manifest$action_required_code, case$expected_action,
      "Success action-required code is incorrect."
    )
    expect_identical(
      colnames(project$manifest), pipeline$RUN_MANIFEST_COLUMNS,
      "Success manifest column order changed."
    )
    expect_identical(
      project$qc$check_id, pipeline$CORE_QC_CHECKS,
      "QC row order changed."
    )
    headings <- readLines(
      file.path(project$root, "README.md"), warn = FALSE
    )
    expect_identical(
      headings[grepl("^## ", headings)],
      c(
        "## Run Summary", "## Review Notes",
        "## Suggested Methods wording", "## Primary Outputs",
        "## Detailed Records", "## Applicable Limitations"
      ),
      "Synthetic success README structure changed."
    )
  })
}

failure_projects <- list()
failure_cases <- list(
  list(
    name = "STOPPED_FOR_REVIEW",
    accession = "GSE900316",
    reason = "Manual scientific review is required.",
    status = "STOPPED_FOR_REVIEW",
    overall = "REVIEW_REQUIRED",
    reason_code = "SCIENTIFIC_REVIEW_REQUIRED",
    action = "MANUAL_SCIENTIFIC_REVIEW"
  ),
  list(
    name = "external-access failure",
    accession = "GSE900317",
    reason = "Could not resolve host during external access.",
    status = "FAILED", overall = "FAIL",
    reason_code = "EXTERNAL_ACCESS_FAILURE",
    action = "RERUN_AFTER_EXTERNAL_ACCESS_RECOVERY"
  ),
  list(
    name = "generic pipeline failure",
    accession = "GSE900318",
    reason = "Synthetic arithmetic failure.",
    status = "FAILED", overall = "FAIL",
    reason_code = "PIPELINE_ERROR",
    action = "CONTACT_MAINTAINER"
  )
)

for (case in failure_cases) {
  run_test(case$name, function() {
    project <- make_failure_project(
      case$accession, case$reason, case$status
    )
    failure_projects[[case$accession]] <<- project
    expect_identical(
      project$manifest$overall_qc_status, case$overall,
      "Failure overall QC status is incorrect."
    )
    expect_identical(
      project$manifest$failure_reason_code, case$reason_code,
      "Failure reason code is incorrect."
    )
    expect_identical(
      project$manifest$action_required_code, case$action,
      "Failure action-required code is incorrect."
    )
    expect_identical(
      colnames(project$manifest), pipeline$RUN_MANIFEST_COLUMNS,
      "Failure manifest does not share the success schema."
    )
  })
}

run_test("success and failure manifests use one exact schema", function() {
  success <- success_projects[["GSE900311"]]$manifest
  stopped <- failure_projects[["GSE900316"]]$manifest
  failed <- failure_projects[["GSE900318"]]$manifest
  expect_identical(colnames(stopped), colnames(success), "Stopped schema differs.")
  expect_identical(colnames(failed), colnames(success), "Failed schema differs.")
})

run_test("artifact inventory paths and SHA-256 values are exact", function() {
  for (project in c(success_projects, failure_projects)) {
    inventory <- project$inventory
    expect_identical(
      inventory$relative_path,
      sort(inventory$relative_path, method = "radix"),
      "Artifact paths are not deterministically sorted."
    )
    self <- inventory$relative_path ==
      file.path(
        "09_manifest",
        paste0(project$manifest$accession, "_artifact_inventory.tsv")
      )
    expect_true(sum(self) == 1L, "Inventory self row is not unique.")
    expect_true(
      is.na(inventory$sha256[self]),
      "Inventory records a checksum for itself."
    )
    for (i in which(!self)) {
      expect_identical(
        pipeline$sha256_file_machine(
          file.path(project$root, inventory$relative_path[[i]])
        ),
        inventory$sha256[[i]],
        "Artifact SHA-256 cannot be recomputed."
      )
    }
  }
})

run_test("package versions and sessionInfo are retained and indexed", function() {
  for (project in success_projects) {
    paths <- project$inventory$relative_path
    accession <- project$manifest$accession
    expect_true(
      file.path(
        "09_manifest", paste0(accession, "_package_versions.tsv")
      ) %in% paths,
      "Package versions are not indexed."
    )
    expect_true(
      file.path(
        "09_manifest", paste0(accession, "_sessionInfo.txt")
      ) %in% paths,
      "sessionInfo is not indexed."
    )
  }
})

run_test("canonical records contain no absolute path or credential", function() {
  for (project in c(success_projects, failure_projects)) {
    records <- list(
      project$manifest, project$qc, project$configuration, project$inventory
    )
    expect_true(
      all(vapply(records, pipeline$machine_values_are_safe, logical(1))),
      "A canonical record contains an absolute path or credential."
    )
  }
})

run_test("forbidden v0.6.3 output families are absent", function() {
  for (project in c(success_projects, failure_projects)) {
    files <- basename(list.files(project$root, recursive = TRUE))
    expect_true(
      !any(grepl(
        "failure_manifest|file_checksums|warning_summary|structured[_-]?event",
        files, ignore.case = TRUE
      )),
      "A forbidden legacy or deferred record was generated."
    )
  }
  candidate_text <- paste(
    readLines(CANDIDATE_SCRIPT, warn = FALSE), collapse = "\n"
  )
  expect_true(
    !grepl("--doctor", candidate_text, fixed = TRUE),
    "A doctor/preflight CLI was added."
  )
})

run_test("configuration contains only fixed effective keys", function() {
  for (project in c(success_projects, failure_projects)) {
    expect_identical(
      project$configuration$key,
      pipeline$CONFIGURATION_SNAPSHOT_KEYS,
      "Configuration key order changed."
    )
    expect_true(
      !any(grepl(
        "root|token|password|credential|temporary",
        project$configuration$key, ignore.case = TRUE
      )),
      "Configuration contains a prohibited key."
    )
  }
})

run_test("validator rejects malformed schema, paths, secrets and status", function() {
  source <- success_projects[["GSE900311"]]$root
  accession <- "GSE900311"
  mutations <- list(
    missing_file = function(root) {
      unlink(machine_paths(root, accession)$configuration_snapshot)
    },
    wrong_columns = function(root) {
      path <- machine_paths(root, accession)$qc_summary
      value <- pipeline$read_canonical_tsv(path)
      value$unexpected <- "x"
      pipeline$write_canonical_tsv(value, path)
    },
    duplicate_check = function(root) {
      path <- machine_paths(root, accession)$qc_summary
      value <- pipeline$read_canonical_tsv(path)
      value$check_id[[2L]] <- value$check_id[[1L]]
      pipeline$write_canonical_tsv(value, path)
    },
    duplicate_configuration = function(root) {
      path <- machine_paths(root, accession)$configuration_snapshot
      value <- pipeline$read_canonical_tsv(path)
      value$key[[2L]] <- value$key[[1L]]
      pipeline$write_canonical_tsv(value, path)
    },
    duplicate_artifact = function(root) {
      path <- machine_paths(root, accession)$artifact_inventory
      value <- pipeline$read_canonical_tsv(path)
      value$artifact_id[[2L]] <- value$artifact_id[[1L]]
      pipeline$write_canonical_tsv(value, path)
    },
    bad_vocabulary = function(root) {
      path <- machine_paths(root, accession)$run_manifest
      value <- pipeline$read_canonical_tsv(path)
      value$run_status <- "RUNNING"
      pipeline$write_canonical_tsv(value, path)
    },
    absolute_path = function(root) {
      path <- machine_paths(root, accession)$run_manifest
      value <- pipeline$read_canonical_tsv(path)
      value$run_log_path <- "/tmp/run.log"
      pipeline$write_canonical_tsv(value, path)
    },
    secret = function(root) {
      path <- machine_paths(root, accession)$configuration_snapshot
      value <- pipeline$read_canonical_tsv(path)
      value$value[[2L]] <- "token=synthetic-secret"
      pipeline$write_canonical_tsv(value, path)
    },
    bad_sha256 = function(root) {
      path <- machine_paths(root, accession)$run_manifest
      value <- pipeline$read_canonical_tsv(path)
      value$script_sha256 <- "ABC"
      pipeline$write_canonical_tsv(value, path)
    },
    missing_evidence = function(root) {
      path <- machine_paths(root, accession)$qc_summary
      value <- pipeline$read_canonical_tsv(path)
      value$evidence_path[[2L]] <- "07_reports/missing.tsv"
      pipeline$write_canonical_tsv(value, path)
    },
    bad_overall = function(root) {
      path <- machine_paths(root, accession)$run_manifest
      value <- pipeline$read_canonical_tsv(path)
      value$overall_qc_status <- "PASS"
      pipeline$write_canonical_tsv(value, path)
    }
  )
  for (name in names(mutations)) {
    root <- clone_project(source)
    on.exit(unlink(root, recursive = TRUE), add = TRUE)
    mutations[[name]](root)
    expect_error(
      function() pipeline$validate_machine_record_schema(root, accession),
      paste0("Validator accepted malformed case: ", name)
    )
  }

  tampered <- clone_project(source)
  on.exit(unlink(tampered, recursive = TRUE), add = TRUE)

  target_relative <- file.path(
    "07_reports",
    paste0(accession, "_source_decision.tsv")
  )
  target_path <- file.path(tampered, target_relative)

  writeLines("changed after inventory", target_path)

  inventory <- pipeline$read_canonical_tsv(
    machine_paths(tampered, accession)$artifact_inventory
  )
  inventory_row <- which(
    inventory$relative_path == target_relative
  )

  expect_identical(
    length(inventory_row),
    1L,
    "Independent checksum oracle could not locate the tampered artifact."
  )
  expect_true(
    !identical(
      pipeline$sha256_file_machine(target_path),
      inventory$sha256[[inventory_row]]
    ),
    paste0(
      "Independent checksum oracle did not detect post-inventory ",
      "artifact tampering."
    )
  )
})

run_test("canonical serialization is deterministic", function() {
  project <- success_projects[["GSE900312"]]
  records <- list(
    project$manifest, project$qc, project$configuration, project$inventory
  )
  for (record in records) {
    first <- tempfile("v063_first_")
    second <- tempfile("v063_second_")
    on.exit(unlink(c(first, second), force = TRUE), add = TRUE)
    pipeline$write_canonical_tsv(record, first)
    pipeline$write_canonical_tsv(record, second)
    expect_identical(
      readBin(first, "raw", n = file.info(first)$size),
      readBin(second, "raw", n = file.info(second)$size),
      "Repeated canonical serialization changed bytes."
    )
  }
})

extract_assignment <- function(expressions, name) {
  hits <- Filter(
    function(x) {
      is.call(x) && identical(x[[1L]], as.name("<-")) &&
        identical(as.character(x[[2L]]), name)
    },
    as.list(expressions)
  )
  if (length(hits) != 1L) fail("Expected one assignment: ", name)
  hits[[1L]]
}

extract_main_local <- function(expressions, name) {
  container <- new.env(parent = baseenv())
  eval(extract_assignment(expressions, "main"), envir = container)
  body_expressions <- as.list(body(container$main))[-1L]
  hits <- Filter(
    function(x) {
      is.call(x) && identical(x[[1L]], as.name("<-")) &&
        identical(as.character(x[[2L]]), name)
    },
    body_expressions
  )
  if (length(hits) != 1L) fail("Expected one main-local assignment: ", name)
  hits[[1L]]
}

run_test("unchanged README human helpers remain identical to v0.6.2", function() {
  current <- parse(CANDIDATE_SCRIPT, keep.source = FALSE)
  formal_lines <- suppressWarnings(system2(
    "git", c("show", FORMAL_BASELINE), stdout = TRUE, stderr = TRUE
  ))
  if (!is.null(attr(formal_lines, "status"))) {
    fail("Could not read formal v0.6.2 executable.")
  }
  formal <- parse(text = paste(formal_lines, collapse = "\n"))
  # Stage 3.5B intentionally changes the Primary Outputs and Detailed Records
  # inputs while their exact rendered text remains protected by reporting tests.
  helpers <- c(
    "build_methods_draft", "build_review_notes", "build_run_summary",
    "scope_and_limitations_report_lines",
    "write_scope_and_limitations_report", "build_applicable_limitations"
  )
  for (name in helpers) {
    expect_identical(
      extract_main_local(current, name),
      extract_main_local(formal, name),
      paste0("README human helper changed unnecessarily: ", name)
    )
  }
})

run_test("scientific helper bodies are unchanged from v0.6.2", function() {
  current <- parse(CANDIDATE_SCRIPT, keep.source = FALSE)
  formal_lines <- suppressWarnings(system2(
    "git", c("show", FORMAL_BASELINE), stdout = TRUE, stderr = TRUE
  ))
  formal <- parse(text = paste(formal_lines, collapse = "\n"))
  helpers <- c(
    "classify_study", "classify_expression_scale",
    "build_sample_mapping", "validate_sample_bijection",
    "standardize_annotation", "resolve_annotation_fixed_reference",
    "choose_gene_key", "collapse_expression",
    "write_feature_expression", "write_gene_expression"
  )
  for (name in helpers) {
    expect_identical(
      extract_main_local(current, name),
      extract_main_local(formal, name),
      paste0("Scientific helper changed in schema-only release: ", name)
    )
  }
})

for (project in c(success_projects, failure_projects)) {
  unlink(project$root, recursive = TRUE)
}

cat("\nMachine-record schema summary\n")
cat("tests_passed=", tests_passed, "/", tests_run, "\n", sep = "")

if (tests_passed != tests_run) {
  cat("V063_MACHINE_RECORD_TESTS_FAILED\n")
  quit(save = "no", status = 1L, runLast = FALSE)
}

cat("V063_MACHINE_RECORD_TESTS_PASS\n")
