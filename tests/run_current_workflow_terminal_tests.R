#!/usr/bin/env Rscript

# Workflow/terminal contract tests use public CLI and terminal-owner APIs.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
test_script <- normalizePath(sub("^--file=", "", script_arg), winslash = "/", mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), winslash = "/", mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
version <- trimws(readLines("VERSION", warn = FALSE)[[1L]])
entry <- paste0("SOP_GEO_001_v", version, ".R")
api <- new.env(parent = globalenv())
sys.source(entry, envir = api)

passed <- 0L
failed <- 0L
run_test <- function(name, fn) {
  result <- tryCatch({ fn(); TRUE }, error = function(error) {
    cat("[FAIL] ", name, ": ", conditionMessage(error), "\n", sep = "")
    FALSE
  })
  if (result) {
    passed <<- passed + 1L
    cat("[PASS] ", name, "\n", sep = "")
  } else failed <<- failed + 1L
}
expect <- function(value, message) if (!isTRUE(value)) stop(message, call. = FALSE)

run_test("CLI version is sourced from current VERSION", function() {
  output <- capture.output(status <- api$cli_entry(c("--version")))
  expect(identical(status, 0L), "--version did not return success")
  expect(identical(output, paste("SOP-GEO-001", version)),
         "CLI version output is not current-source derived")
})

run_test("CLI help remains a static terminal path", function() {
  output <- capture.output(status <- api$cli_entry(c("--help")))
  expect(identical(status, 0L), "--help did not return success")
  expect(length(output) > 10L && any(grepl("STOPPED_FOR_REVIEW", output, fixed = TRUE)),
         "help omitted terminal outcomes")
})

run_test("CLI misuse stops before pipeline execution", function() {
  parsed <- api$parse_cli_args(c("GSE1", "GSE2"))
  expect(identical(parsed$action, "error"), "multiple accessions were accepted")
  expect(identical(api$cli_entry(c("GSE1", "GSE2")), 2L),
         "CLI misuse exit code changed")
})

run_test("scientific review is an explicit STOPPED_FOR_REVIEW contract", function() {
  review <- api$new_stage1_review_condition("SCALE_UNRESOLVED", "synthetic")
  expect(inherits(review, "sop_geo_scientific_review_stop"),
         "review condition lost its terminal class")
  failure_context <- new.env(parent = emptyenv())
  failure_context$gse_id <- "GSE900001"
  failure_context$run_id <- "synthetic_GSE900001"
  failure_context$project_dir <- tempfile("workflow_terminal_staging_")
  failure_context$final_project_dir <- tempfile("workflow_terminal_final_")
  failure_context$failed_dir <- tempfile("workflow_terminal_failed_")
  failure_context$preserve_failed_runs <- TRUE
  failure_context$replace_existing_project <- FALSE
  dir.create(failure_context$project_dir, recursive = TRUE)
  owner_d_session <- api$new_owner_d_session(
    paste0(failure_context$gse_id, ":", failure_context$run_id),
    api$owner_d_execution_context(failure_context),
    api$owner_d_scientific_bindings(),
    api$owner_d_reason_evidence_from_condition(
      review, paste0(failure_context$gse_id, ":", failure_context$run_id)
    ),
    api$owner_d_operational_evidence(review)
  )
  classification <- api$owner_d_failure_classification_projection(
    owner_d_session$directive$terminal_projection
  )
  expect(identical(classification$run_status, "STOPPED_FOR_REVIEW"),
         "review condition was classified as a technical failure")
  expect(identical(classification$failure_reason_code, "SCIENTIFIC_REVIEW_REQUIRED"),
         "review reason code changed")
})

run_test("FAILED and review QC precedence remain distinct", function() {
  expect(identical(api$derive_overall_qc_status("SUCCESS", "PASS"), "PASS"),
         "successful QC changed")
  expect(identical(api$derive_overall_qc_status("SUCCESS", "REVIEW_REQUIRED"),
                   "REVIEW_REQUIRED"), "review QC changed")
  expect(identical(api$derive_overall_qc_status("FAILED", "PASS"), "FAIL"),
         "failed run was promoted to success")
})

cat("\nWorkflow/terminal summary\n")
cat("tests_passed=", passed, " tests_failed=", failed, "\n", sep = "")
if (failed) quit(save = "no", status = 1L)
cat("CURRENT_WORKFLOW_TERMINAL_TESTS_PASS\n")
