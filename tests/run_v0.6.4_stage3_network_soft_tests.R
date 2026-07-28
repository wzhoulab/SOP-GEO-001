#!/usr/bin/env Rscript

# Stage 3 current-candidate tests: minimal network retry and one-pass Series SOFT.
# All network operations are injected fakes; no GEO/NCBI request is made.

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
source_root <- tempfile("stage3_source_")
dir.create(source_root)
on.exit(unlink(source_root, recursive = TRUE, force = TRUE), add = TRUE)
setwd(source_root)
api <- new.env(parent = globalenv())
sys.source(candidate, envir = api)
setwd(repo_root)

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

http_error <- function(status, url) {
  structure(
    list(
      message = paste0("HTTP ", status, " synthetic response."),
      call = NULL, status = as.integer(status), url = url
    ),
    class = c("sop_geo_http_error", "error", "condition")
  )
}
network_url <- paste0(
  "https://ftp.ncbi.nlm.nih.gov/geo/series/",
  "GSE900nnn/GSE900001/soft/GSE900001_family.soft.gz"
)

run_test("one required request succeeds without retry", function() {
  calls <- 0L
  sleeps <- numeric()
  value <- api$retry_network_request(
    "series_soft", network_url,
    operation_fn = function(attempt) {
      calls <<- calls + 1L
      "ok"
    },
    sleep_fn = function(seconds) sleeps <<- c(sleeps, seconds)
  )
  expect_identical(value, "ok", "Successful request returned the wrong value.")
  expect_identical(calls, 1L, "Successful request was repeated.")
  expect_identical(sleeps, numeric(), "Successful request slept.")
})

run_test("one transient failure receives one retry", function() {
  calls <- 0L
  sleeps <- numeric()
  value <- api$retry_network_request(
    "series_soft", network_url,
    operation_fn = function(attempt) {
      calls <<- calls + 1L
      if (attempt == 1L) stop(http_error(503L, network_url))
      "recovered"
    },
    sleep_fn = function(seconds) sleeps <<- c(sleeps, seconds)
  )
  expect_identical(value, "recovered", "Retry did not return the recovered value.")
  expect_identical(calls, 2L, "Transient failure did not use exactly two attempts.")
  expect_identical(sleeps, 3, "Retry did not use the single three-second delay.")
})

run_test("exhausted transient failure is external access failure", function() {
  calls <- 0L
  sleeps <- numeric()
  error <- tryCatch(
    api$retry_network_request(
      "series_soft", network_url,
      operation_fn = function(attempt) {
        calls <<- calls + 1L
        stop(http_error(503L, network_url))
      },
      sleep_fn = function(seconds) sleeps <<- c(sleeps, seconds)
    ),
    error = identity
  )
  expect_true(
    inherits(error, "sop_geo_external_access_failure"),
    "Exhausted transient failure used the wrong error class."
  )
  expect_identical(calls, 2L, "Exhausted failure used more than two attempts.")
  expect_identical(sleeps, 3, "Exhausted failure used the wrong delay.")
})

run_test("resource absence and parsing failure are not retried", function() {
  absent_calls <- 0L
  absent_sleeps <- numeric()
  absent <- tryCatch(
    api$retry_network_request(
      "series_soft", network_url,
      operation_fn = function(attempt) {
        absent_calls <<- absent_calls + 1L
        stop(http_error(404L, network_url))
      },
      sleep_fn = function(seconds) absent_sleeps <<-
        c(absent_sleeps, seconds)
    ),
    error = identity
  )
  expect_true(
    inherits(absent, "sop_geo_resource_absent"),
    "HTTP 404 was not recorded as resource absence."
  )
  expect_identical(absent_calls, 1L, "HTTP 404 was retried.")
  expect_identical(absent_sleeps, numeric(), "HTTP 404 slept.")

  parse_calls <- 0L
  parse_error <- tryCatch(
    api$retry_network_request(
      "series_soft", network_url,
      operation_fn = function(attempt) {
        parse_calls <<- parse_calls + 1L
        stop("synthetic parsing failure")
      },
      sleep_fn = function(seconds) fail("Parsing failure attempted to sleep.")
    ),
    error = identity
  )
  expect_identical(parse_calls, 1L, "Parsing failure was retried.")
  expect_true(
    grepl("synthetic parsing failure", conditionMessage(parse_error), fixed = TRUE),
    "Parsing failure message changed."
  )
})

run_test("download reuses local files and publishes one non-empty part", function() {
  root <- tempfile("stage3_download_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  destination <- file.path(root, "resource.tsv.gz")
  writeLines("local", destination)
  calls <- 0L
  reused <- api$download_network_file(
    network_url, destination, "synthetic_download",
    perform_fn = function(url, part_path, attempt) {
      calls <<- calls + 1L
      stop("performer should not be called for local reuse")
    }
  )
  expect_identical(reused, destination, "Local file was not reused.")
  expect_identical(calls, 0L, "Local reuse invoked the downloader.")

  unlink(destination)
  sleeps <- numeric()
  downloaded <- api$download_network_file(
    network_url, destination, "synthetic_download",
    sleep_fn = function(seconds) sleeps <<- c(sleeps, seconds),
    perform_fn = function(url, part_path, attempt) {
      calls <<- calls + 1L
      if (attempt == 1L) {
        file.create(part_path)
      } else {
        writeLines("payload", part_path)
      }
      200L
    }
  )
  expect_identical(downloaded, destination, "Download returned the wrong path.")
  expect_true(file.exists(destination), "Downloaded file was not published.")
  expect_true(file.info(destination)$size > 0, "Published download is empty.")
  expect_true(!file.exists(paste0(destination, ".part")), "Part file remains.")
  expect_identical(sleeps, 3, "Zero-byte retry used the wrong delay.")
})

run_test("failed download removes its part file", function() {
  root <- tempfile("stage3_download_failure_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  destination <- file.path(root, "resource.tsv.gz")
  error <- tryCatch(
    api$download_network_file(
      network_url, destination, "synthetic_download",
      sleep_fn = function(seconds) invisible(NULL),
      perform_fn = function(url, part_path, attempt) {
        writeLines("partial", part_path)
        503L
      }
    ),
    error = identity
  )
  expect_true(
    inherits(error, "sop_geo_external_access_failure"),
    "Failed download used the wrong error class."
  )
  expect_true(!file.exists(destination), "Failed download published a destination.")
  expect_true(!file.exists(paste0(destination, ".part")), "Failed part remains.")
})

soft_lines <- c(
  "^SERIES = GSE900001",
  "!Series_sample_id = GSM900001",
  "!Series_sample_id = GSM900002",
  "!Series_sample_id = GSM900003",
  paste0(
    "!Series_supplementary_file = ",
    "ftp://ftp.ncbi.nlm.nih.gov/geo/series/GSE900nnn/",
    "GSE900001/suppl/GSE900001_counts.tsv.gz"
  ),
  paste0(
    "!Series_supplementary_file = ",
    "ftp://ftp.ncbi.nlm.nih.gov/geo/series/GSE900nnn/",
    "GSE900001/suppl/GSE900001_counts.tsv.gz"
  ),
  "!Series_supplementary_file = https://example.org/foreign.tsv.gz",
  "!Series_supplementary_file = NONE",
  "^SAMPLE = GSM900001"
)

run_test("one Series SOFT header yields roster and supplementary inventory", function() {
  parsed <- api$parse_series_soft_header(soft_lines, "GSE900001")
  expect_true(parsed$membership$valid, "SOFT membership was rejected.")
  expected_set <- api$extract_expected_gsm_set(parsed$membership)
  expect_identical(
    expected_set$canonical,
    c("GSM900001", "GSM900002", "GSM900003"),
    "SOFT canonical roster changed."
  )
  expect_identical(nrow(parsed$inventory), 1L, "SOFT URL deduplication failed.")
  expect_identical(
    parsed$inventory$file_name,
    "GSE900001_counts.tsv.gz",
    "SOFT inventory filename changed."
  )
  expect_identical(
    parsed$audit$validation_status,
    c("accepted", "accepted_duplicate", "rejected", "ignored"),
    "SOFT URL audit statuses changed."
  )
  report <- api$build_series_soft_inventory_report(
    parsed, "GSE900001_counts.tsv.gz"
  )
  expect_identical(sum(report$selected), 1L, "Selected candidate is not unique.")
  expect_true(
    all(report$inventory_source == "Series_SOFT"),
    "Inventory report names a non-SOFT source."
  )

  path <- tempfile("stage3_soft_", fileext = ".soft")
  on.exit(unlink(path), add = TRUE)
  writeLines(soft_lines, path)
  reread <- api$read_series_soft_header(path, "GSE900001")
  expect_identical(
    api$extract_expected_gsm_set(reread$membership)$canonical,
    expected_set$canonical,
    "One-pass SOFT reader changed the canonical roster."
  )
  expect_identical(
    reread$inventory$url,
    parsed$inventory$url,
    "One-pass SOFT reader changed the inventory."
  )
  mismatch <- tryCatch(
    api$parse_series_soft_header(soft_lines, "GSE900002"),
    error = identity
  )
  expect_true(
    inherits(mismatch, "error"),
    "Mismatched Series accession was accepted."
  )
})

# Extract the actual main-local on-demand probe rule without invoking main().
main_expressions <- as.list(body(api$main))[-1L]
probe_hits <- Filter(
  function(expr) {
    is.call(expr) && identical(expr[[1L]], as.name("<-")) &&
      identical(as.character(expr[[2L]]), "should_probe_ncbi_rnaseq_links")
  },
  main_expressions
)
if (length(probe_hits) != 1L) {
  fail("Expected one main-local should_probe_ncbi_rnaseq_links helper.")
}
main_local <- new.env(parent = environment(api$main))
eval(probe_hits[[1L]], envir = main_local)

run_test("RNA-seq link probing is skipped only for a clear microarray", function() {
  clear_microarray <- list(
    technology = "microarray", confidence = "high", rnaseq_score = 0L,
    unsupported_assay_detected = FALSE
  )
  expect_true(
    !main_local$should_probe_ncbi_rnaseq_links(clear_microarray, 1L),
    "Clear single-matrix microarray still probes the RNA-seq page."
  )
  expect_true(
    main_local$should_probe_ncbi_rnaseq_links(clear_microarray, 2L),
    "Multiple matrices incorrectly bypass the RNA-seq discovery path."
  )
  expect_true(
    main_local$should_probe_ncbi_rnaseq_links(
      list(
        technology = "rnaseq", confidence = "high", rnaseq_score = 3L,
        unsupported_assay_detected = FALSE
      ),
      1L
    ),
    "RNA-seq classification skipped the RNA-seq page."
  )
  expect_true(
    main_local$should_probe_ncbi_rnaseq_links(NULL, 0L),
    "Unresolved technology skipped the RNA-seq page."
  )
})

run_test("production contains no directory corroboration or three-attempt retry", function() {
  text <- paste(readLines(candidate, warn = FALSE), collapse = "\n")
  forbidden <- c(
    "with_bounded_network_retry <-", "max_attempts = 3L",
    "retrieve_directory_supplementary_inventory <-",
    "merge_supplementary_inventories <-",
    "build_supplementary_inventory_evidence <-",
    'resource_role = "supplementary_directory"',
    ".attempt-"
  )
  present <- forbidden[vapply(
    forbidden, function(value) grepl(value, text, fixed = TRUE), logical(1)
  )]
  expect_identical(
    present, character(),
    "Production retains a removed network/SOFT framework token."
  )
  required <- c(
    "retry_network_request <-", "max_attempts=2",
    "read_series_soft_header <-", "parse_series_soft_header <-",
    "build_series_soft_inventory_report <-",
    'paste0(destination, ".part")',
    "not_probed_confirmed_microarray",
    "not_requested_confirmed_microarray",
    "Skipping full-Series SOFT and RNA-seq service discovery",
    '"series_soft_unavailable"',
    "Refusing to select a lower-priority source without the authoritative"
  )
  missing <- required[!vapply(
    required, function(value) grepl(value, text, fixed = TRUE), logical(1)
  )]
  expect_identical(
    missing, character(),
    "Production is missing a required minimal Stage 3 behavior."
  )
})

cat("\nStage 3 network/SOFT summary\n")
cat("tests_passed=", tests_passed, "/", tests_run, "\n", sep = "")
if (tests_passed != tests_run) {
  cat("V064_STAGE3_TESTS_FAILED\n")
  quit(save = "no", status = 1L, runLast = FALSE)
}
cat("V064_STAGE3_TESTS_PASS\n")
