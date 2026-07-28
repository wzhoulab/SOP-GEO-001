#!/usr/bin/env Rscript

# Stage 3.5A: non-scientific control-plane simplification.
# Synthetic/base-R checks only; no network, GEO access or package installation.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) != 1L) {
  stop("Could not resolve this test script from --file.", call. = FALSE)
}
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(TZ = "UTC")

candidate <- normalizePath("SOP_GEO_001_v0.6.4-dev.R", mustWork = TRUE)
source_root <- tempfile("stage35a_source_")
dir.create(source_root)
on.exit(unlink(source_root, recursive = TRUE, force = TRUE), add = TRUE)
setwd(source_root)
api <- new.env(parent = globalenv())
sys.source(candidate, envir = api)
setwd(repo_root)

candidate_text <- paste(readLines(candidate, warn = FALSE), collapse = "\n")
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
run_test <- function(description, fn) {
  tests_run <<- tests_run + 1L
  error <- tryCatch({ fn(); NULL }, error = identity)
  if (is.null(error)) {
    tests_passed <<- tests_passed + 1L
    cat("[PASS] ", description, "\n", sep = "")
  } else {
    cat("[FAIL] ", description, ": ", conditionMessage(error), "\n", sep = "")
  }
}

count_fixed <- function(needle) {
  matches <- gregexpr(needle, candidate_text, fixed = TRUE)[[1L]]
  if (length(matches) == 1L && identical(matches[[1L]], -1L)) 0L else length(matches)
}

has_assignment <- function(name) {
  pattern <- paste0(
    "(?m)^[[:space:]]*",
    name,
    "[[:space:]]*<-"
  )
  grepl(pattern, candidate_text, perl = TRUE)
}

run_test("GSM sets retain audit occurrences and one canonical set", function() {
  membership <- api$validate_series_soft_membership_header(
    "^SERIES = GSE900001",
    c(
      "^SERIES = GSE900001",
      "!Series_sample_id = GSM900001",
      "!Series_sample_id = GSM900002"
    ),
    "GSE900001"
  )
  expected <- api$extract_expected_gsm_set(membership)
  observed <- api$extract_observed_gsm_set(
    c("GSM900001", "GSM900002"), stage = "synthetic"
  )
  expect_identical(
    names(expected), c("occurrences", "canonical"),
    "Expected set retains unused wrapper fields."
  )
  expect_identical(
    names(observed), c("occurrences", "canonical"),
    "Observed set retains unused wrapper fields."
  )
  expect_true(!("roster" %in% names(membership)),
              "Membership retains a duplicate roster vector.")
  audit <- api$audit_expected_sample_coverage(expected, observed, "synthetic")
  expect_true(audit$valid, "Canonical set simplification changed coverage.")
})

run_test("Series SOFT and NCBI discovery each have one state object", function() {
  required <- c("series_soft <- list(", "ncbi_probe <- list(")
  missing <- required[!vapply(
    required, function(x) grepl(x, candidate_text, fixed = TRUE), logical(1)
  )]
  expect_identical(missing, character(), "A single discovery state is missing.")
  forbidden_assignment_names <- c(
    "series_soft_fetch_error",
    "series_soft_access_failed",
    "series_soft_header_result",
    "ncbi_counts_advisory_error",
    "ncbi_counts_probe_error",
    "ncbi_counts_probe_access_failure",
    "ncbi_counts_resource_absent",
    "ncbi_download_links",
    "ncbi_link_validation",
    "bioconductor_version",
    "package_versions_path",
    "geoquery_api_path"
  )
  parallel_state_remaining <- forbidden_assignment_names[vapply(
    forbidden_assignment_names, has_assignment, logical(1)
  )]
  expect_identical(
    parallel_state_remaining,
    character(),
    "Parallel discovery state remains."
  )
})

run_test("RNA-seq source priority is direct and fallback is derived once", function() {
  forbidden <- c(
    "dispatch_rnaseq_source_routes <-",
    "lower_route_state <- new.env",
    "blocked_failure <- function"
  )
  present <- forbidden[vapply(
    forbidden, function(x) grepl(x, candidate_text, fixed = TRUE), logical(1)
  )]
  expect_identical(present, character(), "A callback routing layer remains.")
  required <- c(
    'if (identical(ncbi_result$outcome, "blocked"))',
    'else if (identical(ncbi_result$outcome, "available"))',
    'route_result <- tryCatch(supplementary_route(), error = identity)',
    'route_result <- tryCatch(series_matrix_route(), error = identity)'
  )
  missing <- required[!vapply(
    required, function(x) grepl(x, candidate_text, fixed = TRUE), logical(1)
  )]
  expect_identical(missing, character(), "Direct priority control is incomplete.")
  expect_identical(
    count_fixed("  fallback_from_incomplete_ncbi <-\n"), 1L,
    "The narrow NCBI fallback fact is re-derived."
  )
})

run_test("One selected payload is assigned after technology routing", function() {
  required <- c(
    'route_result <- make_route_result(\n    "selected", "accepted"',
    "expr <- route_result$expr",
    "sample_metadata <- route_result$sample_metadata",
    "feature_annotation <- route_result$feature_annotation"
  )
  missing <- required[!vapply(
    required, function(x) grepl(x, candidate_text, fixed = TRUE), logical(1)
  )]
  expect_identical(missing, character(), "Shared selected-payload assignment is missing.")
  expect_identical(
    count_fixed("expr <- route_result$expr"), 1L,
    "Expression payload is assigned in more than one technology branch."
  )
})

run_test("RNA-seq provenance is three direct canonical writes", function() {
  required <- c(
    "write_tsv(package_versions, evidence_paths$package_versions)",
    paste0(
      "write_tsv(geoquery_api_report, ",
      "evidence_paths$geoquery_api_capabilities)"
    ),
    "write_tsv(rnaseq_advisory_report, evidence_paths$rnaseq_advisory)"
  )
  missing <- required[!vapply(
    required, function(x) grepl(x, candidate_text, fixed = TRUE), logical(1)
  )]
  expect_identical(missing, character(), "A canonical provenance write is missing.")
  expect_true(
    !grepl("write_rnaseq_early_provenance <-", candidate_text, fixed = TRUE),
    "A provenance-only wrapper remains."
  )
})

run_test("Routine dependency setup omits maintenance-only and dead work", function() {
  forbidden <- c(
    "bioconductor_version", "package_versions_path",
    "geoquery_api_path"
  )
  present <- forbidden[vapply(
    forbidden, has_assignment, logical(1)
  )]
  expect_identical(present, character(), "Dead dependency state remains.")
  maintenance_start <- regexpr(
    "if (isTRUE(UPDATE_PIPELINE_PACKAGES)) {", candidate_text, fixed = TRUE
  )[[1L]]
  snapshot_start <- regexpr(
    "package_versions_before_update <- get_package_versions(",
    candidate_text, fixed = TRUE
  )[[1L]]
  expect_true(
    maintenance_start > 0L && snapshot_start > maintenance_start,
    "Maintenance-only package snapshot is still computed for routine runs."
  )
})

cat("\nStage 3.5A control summary\n")
cat("tests_passed=", tests_passed, "/", tests_run, "\n", sep = "")
if (tests_passed != tests_run) {
  cat("V064_STAGE35A_TESTS_FAILED\n")
  quit(save = "no", status = 1L, runLast = FALSE)
}
cat("V064_STAGE35A_TESTS_PASS\n")
