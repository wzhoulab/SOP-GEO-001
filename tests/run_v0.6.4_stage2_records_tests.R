#!/usr/bin/env Rscript

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) != 1L) {
  stop("Could not resolve this test script from --file.", call. = FALSE)
}
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
Sys.setenv(TZ = "UTC")
on.exit(setwd(old_wd), add = TRUE)

candidate <- normalizePath("SOP_GEO_001_v0.6.4-dev.R", mustWork = TRUE)
source_root <- tempfile("sop_geo_stage2_source_")
dir.create(source_root)
on.exit(unlink(source_root, recursive = TRUE, force = TRUE), add = TRUE)
source_wd <- setwd(source_root)
api <- new.env(parent = globalenv())
suppressMessages(sys.source(candidate, envir = api))
setwd(repo_root)

n_run <- 0L
n_pass <- 0L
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
run_test <- function(description, fn) {
  n_run <<- n_run + 1L
  outcome <- tryCatch({ fn(); TRUE }, error = function(e) {
    cat("[FAIL] ", description, ": ", conditionMessage(e), "\n", sep = "")
    FALSE
  })
  if (outcome) {
    n_pass <<- n_pass + 1L
    cat("[PASS] ", description, "\n", sep = "")
  }
  invisible(outcome)
}

make_failure_fixture <- function(accession = "GSE900301") {
  root <- tempfile("sop_geo_stage2_failure_")
  for (directory in c("04_scripts", "08_logs", "09_manifest")) {
    dir.create(file.path(root, directory), recursive = TRUE)
  }
  script_path <- file.path(root, "04_scripts", api$CURRENT_SCRIPT_FILENAME)
  file.copy(candidate, script_path, overwrite = TRUE)
  log_path <- file.path(root, "08_logs", paste0(accession, "_run.log"))
  writeLines("synthetic chronological log", log_path)
  paths <- list(
    running = file.path(root, "RUNNING"),
    success = file.path(root, "SUCCESS"),
    failed = file.path(root, "FAILED"),
    run_manifest = file.path(
      root, "09_manifest", paste0(accession, "_run_manifest.tsv")
    ),
    qc_summary = file.path(
      root, "09_manifest", paste0(accession, "_qc_summary.tsv")
    ),
    configuration_snapshot = file.path(
      root, "09_manifest", paste0(accession, "_configuration_snapshot.tsv")
    ),
    artifact_inventory = file.path(
      root, "09_manifest", paste0(accession, "_artifact_inventory.tsv")
    ),
    final_session_info = file.path(
      root, "09_manifest", paste0(accession, "_sessionInfo.txt")
    )
  )
  context <- new.env(parent = emptyenv())
  context$pipeline_name <- api$PIPELINE_NAME
  context$pipeline_version <- api$PIPELINE_VERSION
  context$script_filename <- api$CURRENT_SCRIPT_FILENAME
  context$script_sha256 <- api$sha256_file_machine(script_path)
  context$gse_id <- accession
  context$run_id <- "synthetic_run"
  context$run_started_at <- as.POSIXct(
    "2026-07-27 10:00:00", tz = "America/New_York"
  )
  context$run_completed_at <- as.POSIXct(
    "2026-07-27 10:05:00", tz = "America/New_York"
  )
  context$project_dir <- root
  context$evidence_paths <- paths
  context$technology <- "rnaseq"
  context$expression_scale <- "rnaseq_raw_counts"
  context$selected_source_type <- "ncbi_uniform_counts"
  context$selected_source_name <- "GEOquery::getRNASeqData"
  context$sample_count <- 3L
  context$sample_mapping_status <- "COMPLETE"
  context$feature_row_count <- 20L
  context$gene_row_count <- NA_integer_
  context$annotation_reference_status <- "NOT_EVALUATED"
  context$annotation_reference_id <- NA_character_
  context$annotation_reference_release <- NA_character_
  context$gene_level_status <- "NOT_EVALUATED"
  list(root = root, context = context, paths = paths, log_path = log_path)
}

run_test("failure records are written once and retain the actual error", function() {
  fixture <- make_failure_fixture()
  on.exit(unlink(fixture$root, recursive = TRUE, force = TRUE), add = TRUE)

  original_writer <- api$write_canonical_tsv
  write_counts <- new.env(parent = emptyenv())
  api$write_canonical_tsv <- function(data, path) {
    key <- basename(path)
    old <- if (exists(key, envir = write_counts, inherits = FALSE)) {
      get(key, envir = write_counts, inherits = FALSE)
    } else {
      0L
    }
    assign(key, old + 1L, envir = write_counts)
    original_writer(data, path)
  }
  on.exit(api$write_canonical_tsv <- original_writer, add = TRUE)

  original_sha <- api$sha256_file_machine
  sha_counts <- new.env(parent = emptyenv())
  api$sha256_file_machine <- function(path) {
    key <- normalizePath(path, winslash = "/", mustWork = TRUE)
    old <- if (exists(key, envir = sha_counts, inherits = FALSE)) {
      get(key, envir = sha_counts, inherits = FALSE)
    } else {
      0L
    }
    assign(key, old + 1L, envir = sha_counts)
    original_sha(path)
  }
  on.exit(api$sha256_file_machine <- original_sha, add = TRUE)

  error <- structure(
    list(message = "synthetic HTTP 503 while downloading required counts", call = NULL),
    class = c("sop_geo_external_access_failure", "error", "condition")
  )
  classification <- api$classify_failure_record(
    conditionMessage(error), error = error
  )
  api$write_failure_machine_records(
    fixture$context, fixture$root, classification, conditionMessage(error)
  )

  expected_names <- basename(unlist(fixture$paths[c(
    "run_manifest", "qc_summary", "configuration_snapshot",
    "artifact_inventory"
  )]))
  observed_counts <- vapply(
    expected_names,
    function(name) get(name, envir = write_counts, inherits = FALSE),
    integer(1)
  )
  expect_true(
    all(observed_counts == 1L),
    "A canonical failure record was written more than once."
  )
  hash_counts <- unlist(as.list(sha_counts), use.names = FALSE)
  expect_true(
    length(hash_counts) > 0L && all(hash_counts == 1L),
    "An artifact was SHA-256 hashed more than once during finalization."
  )

  manifest <- api$read_canonical_tsv(fixture$paths$run_manifest)
  expect_identical(manifest$run_status, "FAILED", "External run status changed.")
  expect_identical(
    manifest$failure_reason_code, "EXTERNAL_ACCESS_FAILURE",
    "External failure reason code changed."
  )
  expect_identical(
    manifest$technology, "rnaseq",
    "A scientific fact established before failure was not retained."
  )
  readme <- paste(readLines(file.path(fixture$root, "README.md")), collapse = "\n")
  marker <- paste(readLines(fixture$paths$failed), collapse = "\n")
  expect_true(
    grepl(conditionMessage(error), readme, fixed = TRUE) &&
      grepl(conditionMessage(error), marker, fixed = TRUE),
    "The actual error was not retained in README and FAILED."
  )
  expect_true(
    file.exists(fixture$paths$final_session_info),
    "Final failure sessionInfo was not written."
  )
})

run_test("STOPPED_FOR_REVIEW and generic failure retain stable semantics", function() {
  cases <- list(
    list(
      accession = "GSE900302",
      reason = "Manual scientific review is required for unresolved mapping.",
      requested = "STOPPED_FOR_REVIEW",
      status = "STOPPED_FOR_REVIEW",
      code = "SCIENTIFIC_REVIEW_REQUIRED"
    ),
    list(
      accession = "GSE900303",
      reason = "Synthetic unexpected parser defect.",
      requested = NULL,
      status = "FAILED",
      code = "PIPELINE_ERROR"
    )
  )
  for (case in cases) {
    fixture <- make_failure_fixture(case$accession)
    on.exit(unlink(fixture$root, recursive = TRUE, force = TRUE), add = TRUE)
    classification <- api$classify_failure_record(
      case$reason, requested_status = case$requested
    )
    api$write_failure_machine_records(
      fixture$context, fixture$root, classification, case$reason
    )
    manifest <- api$read_canonical_tsv(fixture$paths$run_manifest)
    expect_identical(manifest$run_status, case$status, "Failure status changed.")
    expect_identical(
      manifest$failure_reason_code, case$code,
      "Failure reason code changed."
    )
    readme <- paste(
      readLines(file.path(fixture$root, "README.md")), collapse = "\n"
    )
    expect_true(
      grepl(case$reason, readme, fixed = TRUE),
      "Failure README omitted the actual error/review reason."
    )
  }
})

run_test("on.exit failure preparation retains staging without writing final records", function() {
  accession <- "GSE900304"
  staging <- tempfile("sop_geo_stage2_staging_")
  failed <- paste0(staging, "_failed")
  dir.create(staging)
  dir.create(file.path(staging, "09_manifest"))
  writeLines("status: RUNNING", file.path(staging, "RUNNING"))
  context <- new.env(parent = emptyenv())
  context$project_dir <- staging
  context$failed_dir <- failed
  context$preserve_failed_runs <- TRUE
  context$run_success <- FALSE
  context$failure_prepared <- FALSE
  context$run_context <- new.env(parent = emptyenv())
  context$evidence_paths <- list(
    running = file.path(staging, "RUNNING"),
    success = file.path(staging, "SUCCESS"),
    run_manifest = file.path(
      staging, "09_manifest", paste0(accession, "_run_manifest.tsv")
    )
  )
  context$failure_log_fn <- function() invisible(NULL)
  close_count <- 0L
  retained <- api$prepare_failed_run(
    context, close_logging_fn = function() close_count <<- close_count + 1L
  )
  on.exit(unlink(retained, recursive = TRUE, force = TRUE), add = TRUE)
  expect_identical(close_count, 1L, "Logging was not closed exactly once.")
  expect_identical(
    normalizePath(retained, winslash = "/", mustWork = TRUE),
    normalizePath(failed, winslash = "/", mustWork = TRUE),
    "Failed staging was not retained at the expected path."
  )
  expect_true(
    !file.exists(context$evidence_paths$run_manifest),
    "on.exit preparation wrote a provisional run manifest."
  )
})

run_test("RNA-seq early provenance does not write final sessionInfo", function() {
  root <- tempfile("sop_geo_stage2_early_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  paths <- list(
    package_versions = file.path(root, "package.tsv"),
    geoquery_api_capabilities = file.path(root, "api.tsv"),
    rnaseq_advisory = file.path(root, "advisory.tsv")
  )
  writes <- character()
  api$write_rnaseq_early_provenance(
    provenance = list(
      package_versions = data.frame(x = "1"),
      api_capabilities = data.frame(x = "2"),
      advisory = data.frame(x = "3")
    ),
    evidence_paths = paths,
    write_tsv_fn = function(data, path) {
      writes <<- c(writes, path)
      utils::write.table(data, path, sep = "\t", row.names = FALSE, quote = FALSE)
    }
  )
  expect_identical(sort(writes), sort(unname(unlist(paths))),
                   "Early provenance wrote an unexpected file.")
  expect_true(
    !any(grepl("sessionInfo", list.files(root), fixed = TRUE)),
    "Early provenance wrote a final sessionInfo file."
  )
})

run_test("production no longer performs duplicate self-validation", function() {
  candidate_text <- paste(readLines(candidate, warn = FALSE), collapse = "\n")
  forbidden <- c(
    "canonical_tsv_matches_serialization <-",
    "validate_readme_machine_consistency <-",
    "finalize_failed_run <-"
  )
  expect_true(
    !any(vapply(forbidden, function(x) grepl(x, candidate_text, fixed = TRUE),
                logical(1))),
    "A superseded Stage 2 runtime helper remains in production."
  )
  matches <- gregexpr(
    "capture.output(utils::sessionInfo())",
    candidate_text,
    fixed = TRUE
  )[[1L]]
  session_info_count <- if (
    length(matches) == 1L && identical(matches[[1L]], -1L)
  ) {
    0L
  } else {
    length(matches)
  }
  expect_identical(
    session_info_count,
    2L,
    paste0(
      "Final sessionInfo should be written once per ",
      "success/failure finalizer only."
    )
  )
})

cat("\nStage 2 record/failure tests: ", n_pass, "/", n_run, " passed\n", sep = "")
if (n_pass != n_run) quit(save = "no", status = 1L, runLast = FALSE)
