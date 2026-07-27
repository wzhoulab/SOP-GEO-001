#!/usr/bin/env Rscript

# Offline tests for bounded GEO/NCBI acquisition. Network operations are
# injected fakes; production main() and every real URL remain uncalled.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) != 1L) {
  stop("Could not resolve this test script from --file.", call. = FALSE)
}
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)

tests_run <- 0L
failures <- 0L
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
  cat("[TEST] ", description, "\n", sep = "")
  error <- tryCatch({ fn(); NULL }, error = identity)
  if (is.null(error)) {
    cat("[PASS] ", description, "\n", sep = "")
  } else {
    failures <<- failures + 1L
    cat("  ERROR: ", conditionMessage(error), "\n", sep = "", file = stderr())
    cat("[FAIL] ", description, "\n", sep = "", file = stderr())
  }
}

candidate <- normalizePath(
  "SOP_GEO_001_v0.6.4-dev.R", mustWork = TRUE
)
source_root <- tempfile("sop_geo_retry_source_")
dir.create(source_root)
on.exit(unlink(source_root, recursive = TRUE, force = TRUE), add = TRUE)
source_wd <- setwd(source_root)
api <- new.env(parent = globalenv())
source_messages <- character()
source_output <- capture.output(
  source_messages <- capture.output(
    sys.source(candidate, envir = api), type = "message"
  ),
  type = "output"
)
setwd(source_wd)

official_url <- paste0(
  "https://ftp.ncbi.nlm.nih.gov/geo/series/",
  "GSE900nnn/GSE900001/soft/GSE900001_family.soft.gz"
)

http_error <- function(status, url = official_url) {
  structure(
    list(
      message = paste0("HTTP ", status, " synthetic response."),
      call = NULL, status = as.integer(status), url = url
    ),
    class = c(
      paste0("sop_geo_http_", status), "error", "condition"
    )
  )
}
transport_error <- function(message, url = official_url) {
  structure(
    list(message = message, call = NULL, url = url),
    class = c("sop_geo_transport_error", "error", "condition")
  )
}
run_retry <- function(sequence, logs = NULL) {
  calls <- 0L
  sleeps <- numeric()
  value <- api$with_bounded_network_retry(
    resource_role = "series_soft",
    url = official_url,
    operation_fn = function(attempt) {
      calls <<- calls + 1L
      current <- sequence[[attempt]]
      if (inherits(current, "condition")) stop(current)
      current
    },
    sleep_fn = function(seconds) sleeps <<- c(sleeps, seconds),
    logger_fn = if (is.null(logs)) NULL else
      function(line) logs$lines <- c(logs$lines, line)
  )
  list(value = value, calls = calls, sleeps = sleeps)
}

soft_inventory_result <- function(accession = "GSE186775") {
  file_name <- "GSE186775_Raw_gene_count_with_symbol.txt.gz"
  url <- paste0(
    "https://ftp.ncbi.nlm.nih.gov/geo/series/GSE186nnn/",
    accession, "/suppl/", file_name
  )
  api$parse_series_soft_supplementary_inventory(
    c(
      paste0("^SERIES = ", accession),
      paste0("!Series_geo_accession = ", accession),
      paste0("!Series_supplementary_file = ", url),
      "^SAMPLE = GSM5660822"
    ),
    accession
  )
}

cat("SOP-GEO-001 current-candidate bounded network retry tests\n")
cat("Network/GEO/package operations: disabled by injected design\n\n")

run_test("candidate sources without side effects", function() {
  expect_identical(source_output, character(), "Sourcing wrote stdout.")
  expect_identical(source_messages, character(), "Sourcing wrote messages.")
  expect_true(
    all(vapply(
      c(
        "with_bounded_network_retry", "download_network_file",
        "classify_network_condition"
      ),
      exists, logical(1), envir = api, inherits = FALSE
    )),
    "One or more bounded-acquisition helpers are missing."
  )
})

run_test("first HTTP 403 retries once and succeeds", function() {
  result <- run_retry(list(http_error(403L), "ok"))
  expect_identical(result$value, "ok", "403 recovery returned wrong value.")
  expect_identical(result$calls, 2L, "403 recovery used wrong attempt count.")
  expect_identical(result$sleeps, 2, "403 recovery used wrong backoff.")
})

run_test("first TLS unexpected EOF retries once and succeeds", function() {
  result <- run_retry(list(
    transport_error("TLS unexpected EOF while reading response"), "ok"
  ))
  expect_identical(result$value, "ok", "TLS recovery returned wrong value.")
  expect_identical(result$calls, 2L, "TLS recovery used wrong attempt count.")
})

run_test("two timeout failures use all three fresh calls", function() {
  call_tokens <- character()
  sleeps <- numeric()
  result <- api$with_bounded_network_retry(
    "series_soft", official_url,
    operation_fn = function(attempt) {
      call_tokens <<- c(call_tokens, paste0("request-", attempt))
      if (attempt < 3L) {
        stop(transport_error("Operation timed out"))
      }
      "ok"
    },
    sleep_fn = function(seconds) sleeps <<- c(sleeps, seconds)
  )
  expect_identical(result, "ok", "Third timeout attempt did not succeed.")
  expect_identical(
    call_tokens, c("request-1", "request-2", "request-3"),
    "Retry attempts did not invoke three distinct operations."
  )
  expect_identical(sleeps, c(2, 5), "Default backoff contract changed.")
})

run_test("three HTTP 403 responses exhaust as external access failure",
         function() {
  calls <- 0L
  error <- tryCatch(
    api$with_bounded_network_retry(
      "series_soft", official_url,
      operation_fn = function(attempt) {
        calls <<- calls + 1L
        stop(http_error(403L))
      },
      sleep_fn = function(seconds) invisible(NULL)
    ),
    error = identity
  )
  expect_identical(calls, 3L, "403 exhaustion did not use three attempts.")
  expect_true(
    inherits(error, "sop_geo_external_access_failure"),
    "403 exhaustion lost EXTERNAL_ACCESS_FAILURE class."
  )
  expect_identical(error$category, "http_403",
                   "403 exhaustion category changed.")
})

run_test("HTTP 429 and HTTP 503 are retryable", function() {
  for (status in c(429L, 503L)) {
    result <- run_retry(list(http_error(status), "ok"))
    expect_identical(result$calls, 2L,
                     paste0("HTTP ", status, " was not retried once."))
  }
})

run_test("all approved transient HTTP statuses are retryable", function() {
  for (status in c(403L, 408L, 429L, 500L, 502L, 503L, 504L)) {
    info <- api$classify_network_condition(http_error(status), official_url)
    expect_true(
      isTRUE(info$network_failure) && isTRUE(info$retryable),
      paste0("HTTP ", status, " lost retryable transport classification.")
    )
  }
})

run_test("reset and temporary DNS failures are retryable", function() {
  conditions <- list(
    transport_error("Connection reset by peer"),
    transport_error("Temporary failure in name resolution")
  )
  expected <- c("connection_reset", "temporary_dns_failure")
  observed <- vapply(
    conditions,
    function(error) {
      info <- api$classify_network_condition(error, official_url)
      expect_true(info$retryable, "Transient transport error was not retryable.")
      info$category
    },
    character(1)
  )
  expect_identical(observed, expected,
                   "Transient transport categories changed.")
})

run_test("HTTP 404 is not retried and is resource absence", function() {
  calls <- 0L
  error <- tryCatch(
    api$with_bounded_network_retry(
      "series_soft", official_url,
      operation_fn = function(attempt) {
        calls <<- calls + 1L
        stop(http_error(404L))
      },
      sleep_fn = function(seconds) fail("404 must not sleep.")
    ),
    error = identity
  )
  expect_identical(calls, 1L, "HTTP 404 was retried.")
  expect_true(inherits(error, "sop_geo_resource_absent"),
              "HTTP 404 was not classified as resource absence.")
})

run_test("HTTP 400/401 are not retried and HTTP 410 is absence", function() {
  for (status in c(400L, 401L, 410L)) {
    calls <- 0L
    error <- tryCatch(
      api$with_bounded_network_retry(
        "series_soft", official_url,
        operation_fn = function(attempt) {
          calls <<- calls + 1L
          stop(http_error(status))
        },
        sleep_fn = function(seconds) fail("Non-retryable HTTP status slept.")
      ),
      error = identity
    )
    expect_identical(calls, 1L,
                     paste0("HTTP ", status, " was retried."))
    if (status == 410L) {
      expect_true(inherits(error, "sop_geo_resource_absent"),
                  "HTTP 410 was not resource absence.")
    } else {
      expect_true(inherits(error, "sop_geo_external_access_failure"),
                  paste0("HTTP ", status, " lost access-failure class."))
    }
  }
})

run_test("malformed content is outside retry", function() {
  calls <- 0L
  error <- tryCatch(
    api$with_bounded_network_retry(
      "series_soft", official_url,
      operation_fn = function(attempt) {
        calls <<- calls + 1L
        stop("Malformed SOFT content after successful transfer.")
      },
      sleep_fn = function(seconds) fail("Malformed content must not sleep.")
    ),
    error = identity
  )
  expect_identical(calls, 1L, "Malformed content was retried.")
  expect_true(
    !inherits(error, "sop_geo_external_access_failure"),
    "Malformed content was converted to external access failure."
  )
})

run_test("scientific validation failure is outside retry", function() {
  calls <- 0L
  error <- tryCatch(
    api$with_bounded_network_retry(
      "series_soft", official_url,
      operation_fn = function(attempt) {
        calls <<- calls + 1L
        stop("Scientific sample mapping validation failed after timeout note.")
      },
      sleep_fn = function(seconds) fail("Scientific failure must not sleep.")
    ),
    error = identity
  )
  expect_identical(calls, 1L, "Scientific validation was retried.")
  expect_true(
    grepl("Scientific sample mapping", conditionMessage(error), fixed = TRUE),
    "Scientific validation error was masked."
  )
})

run_test("attempt-specific partial files are removed before retry", function() {
  root <- tempfile("sop_geo_retry_partial_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  destination <- file.path(root, "resource.soft.gz")
  observed_parts <- character()
  result <- api$download_network_file(
    official_url, destination, "series_soft",
    sleep_fn = function(seconds) invisible(NULL),
    perform_fn = function(url, part_path, attempt) {
      observed_parts <<- c(observed_parts, basename(part_path))
      writeBin(charToRaw(paste0("attempt-", attempt)), part_path)
      if (attempt == 1L) stop(http_error(403L))
      200L
    }
  )
  expect_identical(result, destination, "Download returned wrong destination.")
  expect_identical(
    observed_parts,
    c("resource.soft.gz.attempt-1.part",
      "resource.soft.gz.attempt-2.part"),
    "Attempt-specific partial paths changed."
  )
  expect_true(file.exists(destination), "Successful destination is missing.")
  expect_true(
    !any(file.exists(paste0(destination, ".attempt-", 1:3, ".part"))),
    "An attempt partial file survived."
  )
})

run_test("zero-byte transport result retries and cleans each partial",
         function() {
  root <- tempfile("sop_geo_retry_zero_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  destination <- file.path(root, "resource.soft.gz")
  calls <- 0L
  error <- tryCatch(
    api$download_network_file(
      official_url, destination, "series_soft",
      sleep_fn = function(seconds) invisible(NULL),
      perform_fn = function(url, part_path, attempt) {
        calls <<- calls + 1L
        file.create(part_path)
        200L
      }
    ),
    error = identity
  )
  expect_identical(calls, 3L, "Zero-byte result did not exhaust three attempts.")
  expect_true(inherits(error, "sop_geo_external_access_failure"),
              "Zero-byte exhaustion lost external access class.")
  expect_identical(error$category, "zero_byte_transport",
                   "Zero-byte category changed.")
  expect_true(!file.exists(destination),
              "Zero-byte result published a destination.")
  expect_true(
    !any(file.exists(paste0(destination, ".attempt-", 1:3, ".part"))),
    "A zero-byte partial survived."
  )
})

run_test("a successful local SOFT is reused without another request",
         function() {
  root <- tempfile("sop_geo_retry_reuse_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  destination <- file.path(root, "GSE900001.soft.gz")
  calls <- 0L
  performer <- function(url, part_path, attempt) {
    calls <<- calls + 1L
    writeBin(charToRaw("complete local SOFT"), part_path)
    200L
  }
  first <- api$download_network_file(
    official_url, destination, "series_soft",
    sleep_fn = function(seconds) invisible(NULL), perform_fn = performer
  )
  second <- api$download_network_file(
    official_url, destination, "series_soft",
    sleep_fn = function(seconds) invisible(NULL), perform_fn = performer
  )
  expect_identical(first, second, "Local SOFT reuse changed its path.")
  expect_identical(calls, 1L, "Local SOFT reuse made another request.")
})

run_test("attempt and final outcomes are auditable in log lines", function() {
  logs <- new.env(parent = emptyenv())
  logs$lines <- character()
  result <- run_retry(list(http_error(403L), "ok"), logs = logs)
  expect_identical(result$value, "ok", "Logged recovery did not succeed.")
  expect_true(
    length(logs$lines) == 2L &&
      grepl("attempt=1", logs$lines[[1L]], fixed = TRUE) &&
      grepl("http_status=403", logs$lines[[1L]], fixed = TRUE) &&
      grepl("final=retrying", logs$lines[[1L]], fixed = TRUE) &&
      grepl("attempt=2", logs$lines[[2L]], fixed = TRUE) &&
      grepl("final=success", logs$lines[[2L]], fixed = TRUE),
    "Retry log omitted an attempt or final result."
  )
})

run_test("exhausted failure emits one final failure log line", function() {
  logs <- character()
  error <- tryCatch(
    api$with_bounded_network_retry(
      "series_soft", official_url,
      operation_fn = function(attempt) stop(http_error(403L)),
      sleep_fn = function(seconds) invisible(NULL),
      logger_fn = function(line) logs <<- c(logs, line)
    ),
    error = identity
  )
  expect_true(inherits(error, "sop_geo_external_access_failure"),
              "Exhausted logged request did not fail externally.")
  expect_identical(length(logs), 3L,
                   "Exhausted request did not log every attempt.")
  expect_true(
    grepl("attempt=3", logs[[3L]], fixed = TRUE) &&
      grepl("final=failure", logs[[3L]], fixed = TRUE),
    "Final exhausted attempt was not logged as failure."
  )
})

run_test("unapproved hosts are rejected before invocation", function() {
  calls <- 0L
  error <- tryCatch(
    api$with_bounded_network_retry(
      "series_soft", "https://example.org/geo/resource",
      operation_fn = function(attempt) {
        calls <<- calls + 1L
        "unexpected"
      }
    ),
    error = identity
  )
  expect_identical(calls, 0L, "Unapproved-host operation was invoked.")
  expect_true(inherits(error, "error"), "Unapproved host was not rejected.")
})

run_test("GSE186775 31-of-34 scientific rejection is unchanged", function() {
  roster <- paste0("GSM", 5660822:5660855)
  missing <- c("GSM5660832", "GSM5660847", "GSM5660853")
  membership <- api$parse_series_soft_membership(
    c(
      "^SERIES = GSE186775",
      paste0("!Series_sample_id = ", roster),
      "^SAMPLE = GSM5660822"
    ),
    "GSE186775"
  )
  expected <- api$extract_expected_gsm_set(membership)
  retrievals <- 0L
  result <- api$run_ncbi_expected_sample_gates(
    expected, official_url,
    read_header_fn = function(url) {
      paste(c("GeneID", setdiff(roster, missing)), collapse = "\t")
    },
    retrieve_ncbi_fn = function() {
      retrievals <<- retrievals + 1L
      stop("Incomplete counts must not be retrieved.")
    },
    extract_payload_fn = identity
  )
  expect_identical(
    result$status, "rejected_incomplete_authoritative_coverage",
    "GSE186775 coverage status changed."
  )
  expect_identical(retrievals, 0L,
                   "31-of-34 rejection invoked full matrix retrieval.")
  observed_missing <- strsplit(
    result$coverage_audits[[1L]]$summary$missing_gsm, ";",
    fixed = TRUE
  )[[1L]]
  expect_identical(sort(observed_missing), sort(missing),
                   "GSE186775 missing-sample identity changed.")
})

run_test("Series SOFT fallback preserves directory access failure",
         function() {
  directory <- api$retrieve_directory_supplementary_inventory(
    "GSE186775",
    listing_fn = function(url) {
      info <- list(
        resource_absent = FALSE, hostname = "ftp.ncbi.nlm.nih.gov",
        category = "http_403", http_status = 403L, retryable = TRUE,
        url = url
      )
      stop(api$new_network_failure_condition(
        "supplementary_directory", info, "HTTP 403 synthetic response."
      ))
    }
  )
  merged <- api$merge_supplementary_inventories(
    soft_inventory_result(), directory
  )
  expect_identical(directory$access_status, "connection_failed",
                   "Directory access failure classification changed.")
  expect_identical(merged$inventory_status, "series_soft_fallback",
                   "Series SOFT fallback contract changed.")
  expect_identical(
    merged$inventory$file_name,
    "GSE186775_Raw_gene_count_with_symbol.txt.gz",
    "Series SOFT fallback lost the author count file."
  )
})

run_test("two failed inventories remain indeterminate, not absent", function() {
  soft <- soft_inventory_result()
  soft$inventory <- api$empty_supplementary_inventory()
  soft$status <- "access_failed"
  directory <- api$retrieve_directory_supplementary_inventory(
    "GSE186775",
    listing_fn = function(url) {
      info <- list(
        resource_absent = FALSE, hostname = "ftp.ncbi.nlm.nih.gov",
        category = "timeout", http_status = NA_integer_, retryable = TRUE,
        url = url
      )
      stop(api$new_network_failure_condition(
        "supplementary_directory", info, "Synthetic timeout."
      ))
    }
  )
  merged <- api$merge_supplementary_inventories(soft, directory)
  expect_identical(
    merged$inventory_status, "indeterminate_access_failure",
    "Dual access failure was converted to resource absence."
  )
  expect_true(merged$blocked, "Indeterminate inventory did not block routing.")
})

run_test("external count acquisition remains a blocked route", function() {
  roster <- sprintf("GSM%06d", seq_len(3L))
  membership <- api$parse_series_soft_membership(
    c(
      "^SERIES = GSE900001",
      paste0("!Series_sample_id = ", roster),
      "^SAMPLE = GSM000001"
    ),
    "GSE900001"
  )
  expected <- api$extract_expected_gsm_set(membership)
  info <- list(
    resource_absent = FALSE, hostname = "ftp.ncbi.nlm.nih.gov",
    category = "http_403", http_status = 403L, retryable = TRUE,
    url = official_url
  )
  result <- api$run_ncbi_expected_sample_gates(
    expected, official_url,
    read_header_fn = function(url) {
      stop(api$new_network_failure_condition(
        "ncbi_uniform_counts", info, "Three HTTP 403 attempts exhausted."
      ))
    },
    retrieve_ncbi_fn = function() fail("Blocked route continued."),
    extract_payload_fn = identity
  )
  expect_identical(result$outcome, "blocked",
                   "External failure did not block the NCBI route.")
  expect_identical(result$status, "EXTERNAL_ACCESS_FAILURE",
                   "External route failure lost its final classification.")
})

run_test("pipeline failure wrapper invokes main only once", function() {
  original_main <- api$main
  on.exit(assign("main", original_main, envir = api), add = TRUE)
  invocations <- 0L
  assign(
    "main",
    function(gse_id, run_context) {
      invocations <<- invocations + 1L
      stop("EXTERNAL_ACCESS_FAILURE: injected final acquisition failure")
    },
    envir = api
  )
  messages <- capture.output(
    error <- tryCatch(api$execute_pipeline("GSE900001"), error = identity),
    type = "message"
  )
  expect_true(inherits(error, "error"),
              "Pipeline wrapper swallowed the final failure.")
  expect_identical(invocations, 1L,
                   "Pipeline wrapper retried the complete invocation.")
  expect_true(
    any(grepl("EXTERNAL_ACCESS_FAILURE", messages, fixed = TRUE)),
    "Existing failure wrapper did not receive the final external error."
  )
})

cat("\nTests run: ", tests_run, "\n", sep = "")
cat("Failures: ", failures, "\n", sep = "")
if (failures > 0L) quit(save = "no", status = 1L)
cat("Bounded network acquisition tests passed.\n")
