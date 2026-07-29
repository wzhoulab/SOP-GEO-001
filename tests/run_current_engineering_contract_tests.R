#!/usr/bin/env Rscript

# Long-term current-release CLI, repository, acquisition and failure contracts.
# All external operations are injected local fakes. No real GEO or network call.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) != 1L) {
  stop("Could not resolve the current engineering test path.", call. = FALSE)
}
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(TZ = "UTC")

CANDIDATE_NAME <- "SOP_GEO_001_v0.6.6-dev.R"
CANDIDATE <- normalizePath(CANDIDATE_NAME, mustWork = TRUE)
EXPECTED_VERSION <- "0.6.6-dev"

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

source_root <- tempfile("sop_geo_current_engineering_source_")
dir.create(source_root)
on.exit(unlink(source_root, recursive = TRUE, force = TRUE), add = TRUE)
source_previous <- setwd(source_root)
api <- new.env(parent = globalenv())
source_messages <- character()
source_output <- capture.output(
  source_messages <- capture.output(
    sys.source(CANDIDATE, envir = api), type = "message"
  ),
  type = "output"
)
source_files <- list.files(
  source_root, recursive = TRUE, all.files = TRUE, no.. = TRUE
)
setwd(source_previous)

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
    class = c("sop_geo_http_error", "error", "condition")
  )
}
transport_error <- function(message, url = official_url) {
  structure(
    list(message = message, call = NULL, url = url),
    class = c("sop_geo_transport_error", "error", "condition")
  )
}
run_retry <- function(sequence) {
  calls <- 0L
  sleeps <- numeric()
  value <- api$retry_network_request(
    "series_soft", official_url,
    operation_fn = function(attempt) {
      calls <<- calls + 1L
      current <- sequence[[attempt]]
      if (inherits(current, "condition")) stop(current)
      current
    },
    sleep_fn = function(seconds) sleeps <<- c(sleeps, seconds)
  )
  list(value = value, calls = calls, sleeps = sleeps)
}

run_test("current release parses and sources without side effects", function() {
  expect_true(length(parse(CANDIDATE)) > 0L, "Candidate parsed to no expressions.")
  expect_identical(source_output, character(), "Sourcing wrote stdout.")
  expect_identical(source_messages, character(), "Sourcing wrote messages.")
  expect_identical(source_files, character(), "Sourcing created files/directories.")
  expect_identical(api$PIPELINE_VERSION, EXPECTED_VERSION, "Version constant changed.")
  expect_identical(
    api$CURRENT_SCRIPT_FILENAME, CANDIDATE_NAME,
    "Current script filename changed."
  )
})

run_test("current CLI help/version and invalid argument statuses are stable", function() {
  help_output <- capture.output(help_status <- api$cli_entry(
    "--help", runner = function(...) fail("Help called the runner.")
  ))
  version_output <- capture.output(version_status <- api$cli_entry(
    "--version", runner = function(...) fail("Version called the runner.")
  ))
  expect_identical(help_status, 0L, "--help status changed.")
  expect_true(
    any(grepl(CANDIDATE_NAME, help_output, fixed = TRUE)),
    "--help omitted the current filename."
  )
  expect_identical(version_status, 0L, "--version status changed.")
  expect_identical(
    version_output, paste("SOP-GEO-001", EXPECTED_VERSION),
    "--version identity changed."
  )
  invalid <- list(
    character(), c("GSE1", "extra"), "GSM31056",
    "GSE", "not-an-accession"
  )
  for (args in invalid) {
    status <- suppressWarnings(capture.output(
      value <- api$cli_entry(
        args, runner = function(...) fail("Invalid CLI called runner.")
      ),
      type = "message"
    ))
    expect_identical(
      value, 2L,
      paste0("Invalid CLI status changed for: ", paste(args, collapse = " "))
    )
    expect_true(length(status) > 0L, "Invalid CLI emitted no diagnostic.")
  }
})

run_test("normalized valid accession reaches a fake runner once and errors propagate", function() {
  received <- character()
  status <- api$cli_entry(
    "  gSe31056  ",
    runner = function(gse_id) received <<- c(received, gse_id)
  )
  expect_identical(status, 0L, "Valid fake-runner status changed.")
  expect_identical(received, "GSE31056", "Valid accession normalization changed.")

  run_root <- tempfile("current_cli_error_")
  dir.create(run_root)
  on.exit(unlink(run_root, recursive = TRUE, force = TRUE), add = TRUE)
  previous <- setwd(run_root)
  error_calls <- 0L
  error <- tryCatch(
    api$cli_entry(
      "GSE31056",
      runner = function(gse_id) {
        error_calls <<- error_calls + 1L
        stop("FAKE_RUNNER_SENTINEL")
      }
    ),
    error = identity
  )
  setwd(previous)
  expect_true(inherits(error, "error"), "Fake-runner error was swallowed.")
  expect_identical(error_calls, 1L, "Fake runner was invoked more than once.")
  expect_true(
    grepl("FAKE_RUNNER_SENTINEL", conditionMessage(error), fixed = TRUE),
    "Fake-runner error message changed."
  )
  expect_true(
    !dir.exists(file.path(run_root, "Lab_Project")),
    "Fake-runner error created Lab_Project."
  )
})

make_doctor_fixture <- function(
    root,
    accession = "GSE900401",
    run_id = "20260728T120000_pid401",
    manifest_accession = accession,
    manifest_run_id = run_id,
    create_manifest = TRUE,
    create_readme = TRUE,
    create_failed = TRUE,
    create_log = TRUE,
    create_inventory = TRUE,
    create_script = TRUE,
    technology = "rnaseq",
    expression_scale = "NOT_EVALUATED",
    selected_source_type = "ncbi_uniform_counts",
    sample_count = NA_integer_,
    sample_mapping_status = "NOT_APPLICABLE",
    annotation_reference_status = "MISSING_REQUIRED",
    gene_level_status = "NOT_EVALUATED") {
  run_dir <- file.path(
    root, "Lab_Project", "Public_GEO", "_runs", "failed",
    paste0(accession, "_", run_id)
  )
  manifest_path <- file.path(
    run_dir, "09_manifest", paste0(accession, "_run_manifest.tsv")
  )
  log_path <- file.path(
    run_dir, "08_logs", paste0(accession, "_run.log")
  )
  inventory_path <- file.path(
    run_dir, "09_manifest", paste0(accession, "_artifact_inventory.tsv")
  )
  script_path <- file.path(run_dir, "04_scripts", CANDIDATE_NAME)
  dir.create(dirname(manifest_path), recursive = TRUE)
  dir.create(dirname(log_path), recursive = TRUE)
  dir.create(dirname(script_path), recursive = TRUE)

  actual_error <- "Required output artifact validation failed."
  classification <- list(
    run_status = "FAILED",
    failure_stage = "output_validation",
    failure_reason_code = "REQUIRED_OUTPUT_VALIDATION_FAILED",
    action_required_code = "CONTACT_MAINTAINER",
    note = "Required output validation did not complete."
  )
  script_sha <- paste(rep("a", 64L), collapse = "")
  manifest <- api$build_run_manifest_record(
    accession = manifest_accession,
    run_id = manifest_run_id,
    run_status = classification$run_status,
    overall_qc_status = "NOT_COMPLETED",
    action_required_code = classification$action_required_code,
    pipeline_name = api$PIPELINE_NAME,
    pipeline_version = EXPECTED_VERSION,
    script_filename = CANDIDATE_NAME,
    script_sha256 = script_sha,
    run_started_at = "2026-07-28T12:00:00Z",
    run_completed_at = "2026-07-28T12:01:00Z",
    technology = technology,
    expression_scale = expression_scale,
    selected_source_type = selected_source_type,
    sample_count = sample_count,
    sample_mapping_status = sample_mapping_status,
    annotation_reference_status = annotation_reference_status,
    gene_level_status = gene_level_status,
    failure_stage = classification$failure_stage,
    failure_reason_code = classification$failure_reason_code,
    qc_summary_path = file.path(
      "09_manifest", paste0(accession, "_qc_summary.tsv")
    ),
    configuration_snapshot_path = file.path(
      "09_manifest", paste0(accession, "_configuration_snapshot.tsv")
    ),
    artifact_inventory_path = file.path(
      "09_manifest", paste0(accession, "_artifact_inventory.tsv")
    ),
    run_log_path = file.path("08_logs", paste0(accession, "_run.log"))
  )
  if (create_manifest) {
    api$write_canonical_tsv(manifest, manifest_path)
  }
  if (create_log) writeLines("[ERROR] retained log", log_path)
  if (create_inventory) writeLines("artifact_id\trole", inventory_path)
  if (create_script) writeLines("# retained executable", script_path)
  if (create_failed) {
    writeLines(c(
      "status: FAILED",
      paste0("pipeline: SOP-GEO-001 v", EXPECTED_VERSION),
      paste0("gse_id: ", accession),
      paste0("run_id: ", run_id),
      "time: 2026-07-28 12:01:00 UTC",
      paste0(
        "failure_reason_code: ", classification$failure_reason_code
      ),
      paste0("error_message: ", actual_error)
    ), file.path(run_dir, "FAILED"))
  }
  readme <- api$build_failure_readme(
    gse_id = accession,
    pipeline_version = EXPECTED_VERSION,
    run_id = run_id,
    reason = actual_error,
    project_dir = run_dir,
    classification = classification,
    failed_stage = classification$failure_stage,
    run_status = classification$run_status,
    action_required_code = classification$action_required_code
  )
  if (create_readme) writeLines(readme, file.path(run_dir, "README.md"))
  list(
    run_dir = run_dir, readme = readme, actual_error = actual_error,
    manifest_path = manifest_path
  )
}

with_test_wd <- function(path, fn) {
  previous <- setwd(path)
  on.exit(setwd(previous), add = TRUE)
  fn()
}

doctor_tree_snapshot <- function(root) {
  entries <- list.files(
    root, recursive = TRUE, all.files = TRUE, no.. = TRUE,
    full.names = TRUE, include.dirs = TRUE
  )
  files <- entries[!dir.exists(entries)]
  list(
    entries = substring(entries, nchar(root) + 2L),
    hashes = if (length(files)) {
      unname(vapply(files, api$sha256_file_machine, character(1)))
    } else {
      character()
    }
  )
}

run_test("doctor CLI is exclusive and extra arguments remain CLI errors", function() {
  root <- tempfile("current_doctor_cli_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  make_doctor_fixture(root)
  runner_calls <- 0L
  result <- with_test_wd(root, function() {
    output <- capture.output(status <- api$cli_entry(
      "--doctor",
      runner = function(...) runner_calls <<- runner_calls + 1L
    ))
    list(status = status, output = output)
  })
  expect_identical(result$status, 0L, "Doctor did not return success.")
  expect_identical(runner_calls, 0L, "Doctor invoked the pipeline runner.")
  expect_true(
    any(result$output == "FAILURE REPORT") &&
      any(result$output == "TECHNICAL HANDOFF"),
    "Doctor omitted its retained-failure handoff structure."
  )
  diagnostic <- capture.output(
    extra_status <- api$cli_entry(
      c("--doctor", "GSE1"),
      runner = function(...) fail("Invalid doctor CLI invoked runner.")
    ),
    type = "message"
  )
  expect_identical(extra_status, 2L, "Doctor extra argument did not exit 2.")
  expect_true(length(diagnostic) > 0L, "Doctor CLI error emitted no message.")
})

run_test("doctor with no failed root exits one and creates nothing", function() {
  root <- tempfile("current_doctor_absent_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  before <- doctor_tree_snapshot(root)
  result <- with_test_wd(root, function() {
    output <- capture.output(status <- api$doctor_run())
    list(status = status, output = output)
  })
  expect_identical(result$status, 1L, "Missing failed root did not exit 1.")
  expect_identical(
    doctor_tree_snapshot(root), before,
    "Doctor created a missing failed root or another file."
  )
  expect_true(
    any(result$output == "No retained failed run was found."),
    "Missing-root message changed."
  )
})

run_test("doctor selects latest timestamp/PID and never falls back", function() {
  root <- tempfile("current_doctor_latest_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  older <- make_doctor_fixture(
    root, run_id = "20260728T130000_pid9"
  )
  newer <- make_doctor_fixture(
    root, run_id = "20260728T130000_pid10",
    manifest_run_id = "20260728T130000_pid999"
  )
  Sys.setFileTime(older$run_dir, Sys.time() + 3600)
  Sys.setFileTime(newer$run_dir, Sys.time() - 3600)
  result <- with_test_wd(root, function() {
    output <- capture.output(status <- api$doctor_run())
    list(status = status, output = output)
  })
  expect_identical(
    result$status, 1L, "Latest identity conflict did not exit 1."
  )
  expect_true(
    any(result$output == "Run: 20260728T130000_pid10"),
    "Doctor did not select the latest numeric PID."
  )
  expect_true(
    any(result$output ==
      "Canonical run manifest is missing, unreadable or inconsistent."),
    "Identity conflict was not reported."
  )
  expect_true(
    !any(result$output == "Run: 20260728T130000_pid9"),
    "Doctor fell back to an older retained run."
  )
})

run_test("doctor displays canonical failure handoff and is strictly read-only", function() {
  root <- tempfile("current_doctor_handoff_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  fixture <- make_doctor_fixture(root)
  before <- doctor_tree_snapshot(root)
  runner_calls <- 0L
  result <- with_test_wd(root, function() {
    output <- capture.output(status <- api$cli_entry(
      "--doctor",
      runner = function(...) runner_calls <<- runner_calls + 1L
    ))
    list(status = status, output = output)
  })
  expect_identical(result$status, 0L, "Canonical handoff did not exit 0.")
  expect_identical(runner_calls, 0L, "Doctor invoked the pipeline runner.")
  expect_identical(
    doctor_tree_snapshot(root), before,
    "Doctor changed the retained fixture tree or file SHA."
  )
  doctor_functions <- sort(ls(api, pattern = "^doctor_"))
  expect_identical(
    doctor_functions,
    c("doctor_find_latest_failed_run", "doctor_run"),
    "Doctor retained a top-level helper framework."
  )
  report_start <- which(result$output == "FAILURE REPORT")
  handoff_start <- which(result$output == "TECHNICAL HANDOFF")
  displayed_readme <- result$output[
    (report_start + 2L):(handoff_start - 2L)
  ]
  expect_identical(
    displayed_readme, fixture$readme,
    "Doctor did not print the retained failure README verbatim."
  )
  required <- c(
    "Run status: FAILED",
    "Overall QC status: NOT_COMPLETED",
    "Failure stage: output_validation",
    "Failure code: REQUIRED_OUTPUT_VALIDATION_FAILED",
    "Action required code: CONTACT_MAINTAINER",
    paste0("Actual error: ", fixture$actual_error),
    "- Technology: rnaseq",
    "- Selected source: ncbi_uniform_counts",
    "- Expression scale: Not reached before failure",
    "- Sample count: Not recorded",
    "- Sample mapping: Not applicable",
    "- Annotation reference: MISSING_REQUIRED",
    "- Gene-level output: Not reached before failure",
    paste0("- Pipeline version: ", EXPECTED_VERSION),
    paste0("- Script: ", CANDIDATE_NAME)
  )
  for (line in required) {
    expect_true(
      any(result$output == line),
      paste0("Doctor omitted canonical handoff line: ", line)
    )
  }
  support <- c(
    paste0("- 09_manifest/GSE900401_run_manifest.tsv"),
    paste0("- 08_logs/GSE900401_run.log"),
    paste0("- 09_manifest/GSE900401_artifact_inventory.tsv"),
    paste0("- 04_scripts/", CANDIDATE_NAME)
  )
  for (line in support) {
    expect_true(any(result$output == line), paste0("Missing support file: ", line))
  }
  expect_true(
    !any(grepl(root, result$output, fixed = TRUE)),
    "Doctor exposed an absolute fixture path."
  )
})

run_test("doctor tolerates absent README/FAILED and lists only existing support", function() {
  root <- tempfile("current_doctor_optional_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  make_doctor_fixture(
    root, create_readme = FALSE, create_failed = FALSE,
    create_log = FALSE, create_inventory = FALSE, create_script = FALSE
  )
  result <- with_test_wd(root, function() {
    output <- capture.output(status <- api$doctor_run())
    list(status = status, output = output)
  })
  expect_identical(result$status, 0L, "Valid manifest did not complete handoff.")
  expect_true(
    any(result$output ==
      "README.md was not retained for this failed run."),
    "Missing README was not displayed."
  )
  expect_true(
    any(result$output == "Actual error: Not recorded"),
    "Missing FAILED error did not display as not recorded."
  )
  expect_true(
    any(result$output ==
      "- 09_manifest/GSE900401_run_manifest.tsv"),
    "Existing manifest was not listed for support."
  )
  expect_true(
    !any(grepl("GSE900401_run.log$", result$output)),
    "Absent run log was listed for support."
  )
  expect_true(
    !any(grepl("artifact_inventory.tsv$", result$output)),
    "Absent artifact inventory was listed for support."
  )
  expect_true(
    !any(grepl(paste0("04_scripts/", CANDIDATE_NAME), result$output)),
    "Absent retained script was listed for support."
  )
})

run_test("tracked text is LF-only and repository hygiene rejects risky tracked content", function() {
  files <- system2("git", c("ls-files", "-z"), stdout = TRUE)
  # system2 strips NULs on some R builds; use one path per line as tracked
  # repository paths cannot contain newlines under this repository policy.
  files <- system2("git", "ls-files", stdout = TRUE)
  expect_true(length(files) > 0L, "No tracked files were found.")
  prohibited_dirs <- paste0(
    "/", c(
      "lab_project", "geo_results", "data", "raw_data", "downloads",
      "results", "result", "output", "outputs", "cache", "tmp", "temp"
    ), "/"
  )
  prohibited_extensions <- c(
    "fastq", "fq", "bam", "cram", "sam", "sra", "cel", "idat",
    "h5", "hdf5", "h5ad", "loom", "rds", "rda", "mtx", "soft",
    "tar", "tgz", "zip", "gz", "bz2", "xz", "7z", "rar"
  )
  for (path in files) {
    raw <- readBin(path, "raw", n = file.info(path)$size)
    if (!any(raw == as.raw(0L))) {
      expect_true(
        !any(raw == as.raw(13L)),
        paste0("Tracked text contains CR bytes: ", path)
      )
    }
    lower <- tolower(paste0("/", path, "/"))
    expect_true(
      !any(vapply(prohibited_dirs, grepl, logical(1), x = lower, fixed = TRUE)),
      paste0("Tracked data/result directory detected: ", path)
    )
    extension <- tolower(tools::file_ext(path))
    expect_true(
      !extension %in% prohibited_extensions,
      paste0("Tracked raw-data/archive extension detected: ", path)
    )
    if (file.info(path)$size > 1024^2L) {
      expect_true(
        !any(raw == as.raw(0L)),
        paste0("Tracked binary exceeds 1 MiB: ", path)
      )
    }
  }
  grep_patterns <- c(
    paste0("BEGIN ", "(RSA |EC |OPENSSH )?PRIVATE KEY"),
    paste0("/", "home", "/[^/[:space:]]+/"),
    paste0("/", "Users", "/[^/[:space:]]+/"),
    "(password|passwd|api[_-]?key|access[_-]?token)[[:space:]]*="
  )
  for (pattern in grep_patterns) {
    output <- suppressWarnings(system2(
      "git", c(
        "grep", "--cached", "-n", "-I", "-E", shQuote(pattern), "--", "."
      ),
      stdout = TRUE, stderr = TRUE
    ))
    status <- attr(output, "status")
    expect_true(
      is.null(status) || status == 1L,
      paste0("Repository hygiene scan failed or found risky content: ", pattern)
    )
    attributes(output) <- NULL
    expect_identical(output, character(), "Risky tracked content was found.")
  }
})

run_test("successful required request does not retry", function() {
  result <- run_retry(list("ok"))
  expect_identical(result$value, "ok", "Successful request returned wrong value.")
  expect_identical(result$calls, 1L, "Successful request was retried.")
  expect_identical(result$sleeps, numeric(), "Successful request slept.")
})

run_test("HTTP 403/429/503, TLS, DNS and reset receive exactly one retry", function() {
  transient <- list(
    http_error(403L), http_error(429L), http_error(503L),
    transport_error("TLS unexpected EOF while reading response"),
    transport_error("Temporary failure in name resolution"),
    transport_error("Connection reset by peer")
  )
  for (condition in transient) {
    result <- run_retry(list(condition, "recovered"))
    expect_identical(result$value, "recovered", "Transient recovery changed.")
    expect_identical(result$calls, 2L, "Transient failure did not retry once.")
    expect_identical(result$sleeps, 3, "Transient retry delay changed.")
  }
})

run_test("partial-transfer transport failure retries once and recovers", function() {
  partial_transfer <- structure(
    list(
      message = paste0(
        "Transferred a partial file [ftp.ncbi.nlm.nih.gov]:\n",
        "end of response with 4754556 bytes missing"
      ),
      call = NULL,
      url = official_url
    ),
    class = c("httr2_failure", "curl_error", "error", "condition")
  )
  info <- api$network_condition_info(partial_transfer, official_url)
  expect_true(
    isTRUE(info$retryable),
    "Partial-transfer condition was not recognized as retryable."
  )

  calls <- 0L
  sleeps <- numeric()
  logs <- character()
  result <- api$retry_network_request(
    "series_matrix", official_url,
    operation_fn = function(attempt) {
      calls <<- calls + 1L
      if (attempt == 1L) stop(partial_transfer)
      "recovered"
    },
    sleep_fn = function(seconds) sleeps <<- c(sleeps, seconds),
    logger_fn = function(line) logs <<- c(logs, line)
  )
  expect_identical(result, "recovered", "Partial-transfer recovery changed.")
  expect_identical(calls, 2L, "Partial-transfer failure did not retry once.")
  expect_identical(sleeps, 3, "Partial-transfer retry delay changed.")
  expect_identical(
    sub(".*result=", "", logs), c("retrying", "success"),
    "Partial-transfer retry log sequence changed."
  )
})

run_test("exhausted transient failure becomes external-access failure", function() {
  calls <- 0L
  error <- tryCatch(
    api$retry_network_request(
      "series_soft", official_url,
      operation_fn = function(attempt) {
        calls <<- calls + 1L
        stop(http_error(503L))
      },
      sleep_fn = function(seconds) invisible(NULL)
    ),
    error = identity
  )
  expect_identical(calls, 2L, "Exhausted transient request count changed.")
  expect_true(
    inherits(error, "sop_geo_external_access_failure"),
    "Exhausted transient failure lost external-access class."
  )
})

run_test("404 and parsing/scientific errors are not retried", function() {
  absent_calls <- 0L
  absent <- tryCatch(
    api$retry_network_request(
      "series_soft", official_url,
      operation_fn = function(attempt) {
        absent_calls <<- absent_calls + 1L
        stop(http_error(404L))
      },
      sleep_fn = function(seconds) fail("404 attempted to sleep.")
    ),
    error = identity
  )
  expect_identical(absent_calls, 1L, "404 was retried.")
  expect_true(
    inherits(absent, "sop_geo_resource_absent"),
    "404 did not become resource absence."
  )
  parse_calls <- 0L
  parse_error <- tryCatch(
    api$retry_network_request(
      "series_soft", official_url,
      operation_fn = function(attempt) {
        parse_calls <<- parse_calls + 1L
        stop("synthetic scientific parser failure")
      },
      sleep_fn = function(seconds) fail("Parser error attempted to sleep.")
    ),
    error = identity
  )
  expect_identical(parse_calls, 1L, "Parser/scientific error was retried.")
  expect_true(
    grepl("synthetic scientific parser failure", conditionMessage(parse_error)),
    "Parser error message changed."
  )
})

run_test("unapproved host is rejected before performer invocation", function() {
  calls <- 0L
  error <- tryCatch(
    api$retry_network_request(
      "series_soft", "https://example.org/foreign",
      operation_fn = function(attempt) {
        calls <<- calls + 1L
        "unexpected"
      }
    ),
    error = identity
  )
  expect_identical(calls, 0L, "Unapproved-host performer was invoked.")
  expect_true(inherits(error, "error"), "Unapproved host was accepted.")
})

run_test("download reuses complete local files and atomically publishes one nonempty part", function() {
  root <- tempfile("current_download_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  destination <- file.path(root, "resource.tsv.gz")
  writeLines("local", destination)
  calls <- 0L
  reused <- api$download_network_file(
    official_url, destination, "synthetic_download",
    perform_fn = function(...) {
      calls <<- calls + 1L
      stop("Local reuse invoked performer.")
    }
  )
  expect_identical(reused, destination, "Local file was not reused.")
  expect_identical(calls, 0L, "Local reuse invoked performer.")

  unlink(destination)
  sleeps <- numeric()
  downloaded <- api$download_network_file(
    official_url, destination, "synthetic_download",
    sleep_fn = function(seconds) sleeps <<- c(sleeps, seconds),
    perform_fn = function(url, part_path, attempt) {
      calls <<- calls + 1L
      if (attempt == 1L) file.create(part_path) else writeLines("payload", part_path)
      200L
    }
  )
  expect_identical(downloaded, destination, "Download returned wrong path.")
  expect_true(file.info(destination)$size > 0L, "Published download is empty.")
  expect_true(!file.exists(paste0(destination, ".part")), "Part file remains.")
  expect_identical(sleeps, 3, "Zero-byte part did not receive one retry.")
})

run_test("failed download removes part and never publishes destination", function() {
  root <- tempfile("current_download_failure_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  destination <- file.path(root, "resource.tsv.gz")
  error <- tryCatch(
    api$download_network_file(
      official_url, destination, "synthetic_download",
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
    "Failed download lost external-access class."
  )
  expect_true(!file.exists(destination), "Failed download published destination.")
  expect_true(!file.exists(paste0(destination, ".part")), "Failed part remains.")
})

run_test("one Series SOFT header yields roster plus safe deduplicated inventory", function() {
  lines <- c(
    "^SERIES = GSE900001",
    "!Series_sample_id = GSM900001",
    "!Series_sample_id = GSM900002",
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
  parsed <- api$parse_series_soft_header(lines, "GSE900001")
  expected <- api$extract_expected_gsm_set(parsed$membership)
  expect_identical(
    expected$canonical, c("GSM900001", "GSM900002"),
    "Series SOFT roster changed."
  )
  expect_identical(nrow(parsed$inventory), 1L, "Duplicate URL was not deduplicated.")
  expect_identical(
    parsed$audit$validation_status,
    c("accepted", "accepted_duplicate", "rejected", "ignored"),
    "Unsafe/duplicate URL audit changed."
  )
})

run_test("clear-Microarray discovery decision is retained through temporary local seam", function() {
  # Temporary internal seam pending Stage 5 real-microarray acceptance review.
  # Only input -> boolean behavior is asserted; body, bytes and tokens are not.
  main_expressions <- as.list(body(api$main))[-1L]
  hits <- Filter(
    function(expr) {
      is.call(expr) && identical(expr[[1L]], as.name("<-")) &&
        identical(
          as.character(expr[[2L]]), "should_probe_ncbi_rnaseq_links"
        )
    },
    main_expressions
  )
  expect_identical(length(hits), 1L, "Current discovery decision seam is unavailable.")
  local_api <- new.env(parent = environment(api$main))
  eval(hits[[1L]], envir = local_api)
  clear <- list(
    technology = "microarray", confidence = "high", rnaseq_score = 0L,
    unsupported_assay_detected = FALSE
  )
  expect_true(
    !local_api$should_probe_ncbi_rnaseq_links(clear, 1L),
    "Clear single-matrix Microarray requested RNA-seq discovery."
  )
  expect_true(
    local_api$should_probe_ncbi_rnaseq_links(clear, 2L),
    "Multiple matrices bypassed required discovery."
  )
  expect_true(
    local_api$should_probe_ncbi_rnaseq_links(
      list(
        technology = "rnaseq", confidence = "high", rnaseq_score = 3L,
        unsupported_assay_detected = FALSE
      ),
      1L
    ),
    "RNA-seq study skipped required discovery."
  )
  expect_true(
    local_api$should_probe_ncbi_rnaseq_links(NULL, 0L),
    "Uncertain study skipped required discovery."
  )
})

run_test("accepted NCBI count and annotation source files remain nonempty in source directory", function() {
  root <- tempfile("current_ncbi_sources_")
  source_dir <- file.path(root, "00_source")
  dir.create(source_dir, recursive = TRUE)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  targets <- c(
    file.path(source_dir, "GSE900001_raw_counts_GRCh38.tsv.gz"),
    file.path(source_dir, "Human.GRCh38.p13.annot.tsv.gz")
  )
  urls <- c(
    paste0(
      "https://www.ncbi.nlm.nih.gov/geo/download/?format=file&",
      "type=rnaseq_counts&file=GSE900001_raw_counts_GRCh38.tsv.gz"
    ),
    paste0(
      "https://www.ncbi.nlm.nih.gov/geo/download/?format=file&",
      "type=rnaseq_counts&file=Human.GRCh38.p13.annot.tsv.gz"
    )
  )
  for (i in seq_along(targets)) {
    api$download_network_file(
      urls[[i]], targets[[i]], "ncbi_source",
      perform_fn = function(url, part_path, attempt) {
        writeLines(paste("retained", basename(part_path)), part_path)
        200L
      }
    )
  }
  expect_true(all(file.exists(targets)), "An accepted NCBI source file is absent.")
  expect_true(
    all(file.info(targets)$size > 0L),
    "An accepted NCBI source file is empty."
  )
  expect_true(
    all(dirname(targets) == source_dir),
    "Accepted NCBI source escaped 00_source."
  )
  expect_identical(
    list.files(source_dir, pattern = "\\.rds$", ignore.case = TRUE),
    character(),
    "A derived object replaced or accompanied retained source files."
  )
})

make_failure_fixture <- function(accession = "GSE900301") {
  root <- tempfile("current_failure_staging_")
  failed <- paste0(root, "_failed")
  final <- paste0(root, "_final")
  for (directory in c("04_scripts", "08_logs", "09_manifest")) {
    dir.create(file.path(root, directory), recursive = TRUE)
  }
  script <- api$capture_current_script(root)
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
  writeLines("status: RUNNING", paths$running)
  log_path <- file.path(root, "08_logs", paste0(accession, "_run.log"))
  context <- new.env(parent = emptyenv())
  context$pipeline_name <- api$PIPELINE_NAME
  context$pipeline_version <- api$PIPELINE_VERSION
  context$script_filename <- script$filename
  context$script_sha256 <- script$sha256
  context$gse_id <- accession
  context$run_id <- paste0("synthetic_", accession)
  context$run_started_at <- as.POSIXct("2026-07-27 12:00:00", tz = "UTC")
  context$project_dir <- root
  context$final_project_dir <- final
  context$failed_dir <- failed
  context$preserve_failed_runs <- TRUE
  context$run_context <- new.env(parent = emptyenv())
  context$evidence_paths <- paths
  context$run_success <- FALSE
  context$failure_prepared <- FALSE
  context$failure_log_fn <- function() invisible(NULL)
  context$technology <- "rnaseq"
  context$selected_source_type <- "ncbi_uniform_counts"
  context$selected_source_name <- "GEOquery::getRNASeqData"
  context$expression_scale <- "rnaseq_raw_counts"
  context$sample_count <- 3L
  context$sample_mapping_status <- "COMPLETE"
  context$feature_row_count <- 20L
  context$gene_row_count <- NA_integer_
  context$annotation_reference_status <- "NOT_EVALUATED"
  context$annotation_reference_id <- NA_character_
  context$annotation_reference_release <- NA_character_
  context$gene_level_status <- "NOT_EVALUATED"
  list(
    root = root, failed = failed, final = final, paths = paths,
    context = context, log_path = log_path
  )
}

run_test("on-exit failure preparation closes logging once and retains only failed staging", function() {
  fixture <- make_failure_fixture()
  on.exit(unlink(
    c(fixture$root, fixture$failed, fixture$final),
    recursive = TRUE, force = TRUE
  ), add = TRUE)
  close_count <- 0L
  retained <- api$prepare_failed_run(
    fixture$context,
    close_logging_fn = function() close_count <<- close_count + 1L
  )
  expect_identical(close_count, 1L, "Failure preparation did not close logging once.")
  expect_identical(retained, fixture$failed, "Failed staging path changed.")
  expect_true(!dir.exists(fixture$root), "Original staging directory remains.")
  expect_true(dir.exists(fixture$failed), "Failed staging was not retained.")
  expect_true(!dir.exists(fixture$final), "Partial result was published.")
  expect_true(
    !file.exists(file.path(fixture$failed, "RUNNING")),
    "RUNNING marker remains after failure preparation."
  )
  expect_true(
    !file.exists(file.path(
      fixture$failed, "09_manifest",
      paste0(fixture$context$gse_id, "_run_manifest.tsv")
    )),
    "on.exit preparation wrote provisional canonical records."
  )
})

run_test("final failure records retain actual error in README, FAILED and log", function() {
  fixture <- make_failure_fixture("GSE900302")
  on.exit(unlink(
    c(fixture$root, fixture$failed, fixture$final),
    recursive = TRUE, force = TRUE
  ), add = TRUE)
  reason <- "synthetic HTTP 503 while downloading required counts"
  writeLines(reason, fixture$log_path)
  retained <- api$prepare_failed_run(
    fixture$context, close_logging_fn = function() invisible(NULL)
  )
  fixture$context$run_completed_at <- as.POSIXct(
    "2026-07-27 12:01:00", tz = "UTC"
  )
  error <- structure(
    list(message = reason, call = NULL),
    class = c("sop_geo_external_access_failure", "error", "condition")
  )
  classification <- api$classify_failure_record(reason, error = error)
  api$write_failure_machine_records(
    fixture$context, retained, classification, reason
  )
  accession <- fixture$context$gse_id
  manifest_dir <- file.path(retained, "09_manifest")
  canonical <- c(
    paste0(accession, "_run_manifest.tsv"),
    paste0(accession, "_qc_summary.tsv"),
    paste0(accession, "_configuration_snapshot.tsv"),
    paste0(accession, "_artifact_inventory.tsv")
  )
  expect_identical(
    sort(basename(list.files(manifest_dir, pattern = "\\.tsv$"))[
      basename(list.files(manifest_dir, pattern = "\\.tsv$")) %in% canonical
    ]),
    sort(canonical),
    "Final failure canonical record set is not exactly one of each."
  )
  readme <- paste(readLines(file.path(retained, "README.md")), collapse = "\n")
  marker <- paste(readLines(file.path(retained, "FAILED")), collapse = "\n")
  log <- paste(readLines(
    file.path(retained, "08_logs", paste0(accession, "_run.log"))
  ), collapse = "\n")
  expect_true(
    all(vapply(c(readme, marker, log), grepl, logical(1), pattern = reason, fixed = TRUE)),
    "Actual failure reason was not retained in README, FAILED and log."
  )
  expect_true(
    file.exists(file.path(
      retained, "09_manifest", paste0(accession, "_sessionInfo.txt")
    )),
    "Failure sessionInfo is absent."
  )
  expect_true(!dir.exists(fixture$final), "Failure finalizer published partial result.")
})

run_test("review, external, environment, output-validation and generic failures classify stably", function() {
  cases <- list(
    list(
      reason = "Manual scientific review is required.",
      requested = "STOPPED_FOR_REVIEW",
      status = "STOPPED_FOR_REVIEW",
      code = "SCIENTIFIC_REVIEW_REQUIRED"
    ),
    list(
      reason = "Could not resolve host during external access.",
      requested = NULL, status = "FAILED", code = "EXTERNAL_ACCESS_FAILURE"
    ),
    list(
      reason = "Required package namespace is unavailable.",
      requested = NULL, status = "FAILED", code = "ENVIRONMENT_FAILURE"
    ),
    list(
      reason = "Required output artifact validation failed.",
      requested = NULL, status = "FAILED",
      code = "REQUIRED_OUTPUT_VALIDATION_FAILED"
    ),
    list(
      reason = "Synthetic arithmetic defect.",
      requested = NULL, status = "FAILED", code = "PIPELINE_ERROR"
    )
  )
  for (case in cases) {
    result <- api$classify_failure_record(
      case$reason, requested_status = case$requested
    )
    expect_identical(result$run_status, case$status, "Failure run status changed.")
    expect_identical(
      result$failure_reason_code, case$code,
      paste0("Failure code changed for: ", case$reason)
    )
  }
})

run_test("authoritative external-count failure remains blocking", function() {
  roster <- sprintf("GSM%06d", seq_len(3L))
  parsed <- api$parse_series_soft_header(
    c(
      "^SERIES = GSE900001",
      paste0("!Series_sample_id = ", roster),
      "^SAMPLE = GSM000001"
    ),
    "GSE900001"
  )
  expected <- api$extract_expected_gsm_set(parsed$membership)
  error <- api$new_network_access_condition(
    "ncbi_uniform_counts",
    list(
      resource_absent = FALSE, hostname = "ftp.ncbi.nlm.nih.gov",
      category = "http_503", http_status = 503L, retryable = TRUE,
      url = official_url
    ),
    "Synthetic authoritative external access failure."
  )
  result <- api$run_ncbi_expected_sample_gates(
    expected, official_url,
    read_header_fn = function(url) stop(error),
    retrieve_ncbi_fn = function() fail("Blocked route continued."),
    extract_payload_fn = identity
  )
  expect_identical(result$outcome, "blocked", "External count failure fell through.")
  expect_identical(
    result$status, "EXTERNAL_ACCESS_FAILURE",
    "External count failure status changed."
  )
})

run_test("outer failure handling invokes main once", function() {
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
  expect_true(inherits(error, "error"), "Outer wrapper swallowed the failure.")
  expect_identical(invocations, 1L, "Outer wrapper invoked main more than once.")
  expect_true(
    any(grepl("EXTERNAL_ACCESS_FAILURE", messages, fixed = TRUE)),
    "Outer failure message lost its classification."
  )
})

cat("\nCurrent engineering summary\n")
cat("tests_passed=", tests_passed, "/", tests_run, "\n", sep = "")
if (tests_passed != tests_run) {
  cat("CURRENT_ENGINEERING_CONTRACT_TESTS_FAILED\n")
  quit(save = "no", status = 1L, runLast = FALSE)
}
cat("CURRENT_ENGINEERING_CONTRACT_TESTS_PASS\n")
