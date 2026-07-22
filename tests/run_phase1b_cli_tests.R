#!/usr/bin/env Rscript

# Phase 1B offline CLI and structural regression tests.
# This file never invokes the production runner with a valid GSE accession.

args_all <- commandArgs(trailingOnly = FALSE)
script_arg <- grep("^--file=", args_all, value = TRUE)
if (length(script_arg) != 1L) {
  stop("Could not resolve the Phase 1B test-script path.", call. = FALSE)
}
test_script <- normalizePath(
  sub("^--file=", "", script_arg), winslash = "/", mustWork = TRUE
)
repo_root <- normalizePath(
  file.path(dirname(test_script), ".."), winslash = "/", mustWork = TRUE
)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)

FROZEN_FILE <- "SOP_GEO_expression_pipeline_v0.4.15.R"
DERIVED_FILE <- "SOP_GEO_expression_pipeline_v0.5.0.R"
EXPECTED_FROZEN_LINES <- 5525L
EXPECTED_FROZEN_SHA256 <-
  "4471ff14c0621ad9e26f5c2f5e2ae50f10b812d06838d664f6acba1a6cd2fd0d"
EXPECTED_DERIVED_SHA256 <-
  "1b5355f5b47afc1606bc050a448ab01db91e51cf2151e91dde563b9c652bb05b"
EXPECTED_MAIN_LINES <- 5172L
EXPECTED_MAIN_SHA256 <-
  "5fa39b3aa5de08e7d0c70247a36f30ba98cbe22ce07ee35521edd8b878880833"
EXPECTED_VERSION <- "0.5.0"
EXPECTED_VERSION_OUTPUT <- "SOP-GEO-001 0.5.0\n"
EXPECTED_RELEASE_STATUS <- paste0(
  "# Status: Internal Stable Production Release only when obtained from the ",
  "PI-approved annotated v0.5.0 tag"
)
EXPECTED_CLI_USAGE <- paste0(
  "Usage: Rscript SOP_GEO_expression_pipeline_v0.5.0.R <GSE_ACCESSION>\n",
  "       Rscript SOP_GEO_expression_pipeline_v0.5.0.R --help\n",
  "       Rscript SOP_GEO_expression_pipeline_v0.5.0.R --version\n",
  "\n",
  "Arguments:\n",
  "  GSE_ACCESSION  One GEO Series accession matching GSE followed by digits.\n",
  "\n",
  "Options:\n",
  "  --help         Show this help and exit.\n",
  "  --version      Show the pipeline version and exit.\n"
)
EXPECTED_PROVENANCE <- "SOP-GEO-001_v0.5.0.R"

tests_run <- 0L
failures <- 0L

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
      message, "\nExpected: ", paste(capture.output(str(expected)), collapse = " "),
      "\nActual: ", paste(capture.output(str(actual)), collapse = " ")
    )
  }
  invisible(TRUE)
}

run_test <- function(description, test_function) {
  tests_run <<- tests_run + 1L
  cat("[TEST] ", description, "\n", sep = "")
  error <- tryCatch(
    {
      test_function()
      NULL
    },
    error = identity
  )
  if (is.null(error)) {
    cat("[PASS] ", description, "\n", sep = "")
  } else {
    failures <<- failures + 1L
    cat("  ERROR: ", conditionMessage(error), "\n", sep = "", file = stderr())
    cat("[FAIL] ", description, "\n", sep = "", file = stderr())
  }
  invisible(is.null(error))
}

sha256_file <- function(path) {
  output <- system2("sha256sum", c("--", shQuote(path)), stdout = TRUE)
  status <- attr(output, "status")
  if (!is.null(status) && status != 0L) fail("sha256sum failed for ", path)
  sub("[[:space:]].*$", "", output[[1L]])
}

sha256_text <- function(text) {
  path <- tempfile("sop_geo_main_", fileext = ".R")
  on.exit(unlink(path, force = TRUE), add = TRUE)
  con <- file(path, open = "wb")
  writeBin(charToRaw(enc2utf8(text)), con)
  close(con)
  sha256_file(path)
}

is_assignment_to <- function(expression, name) {
  is.call(expression) && length(expression) == 3L &&
    identical(expression[[1L]], as.name("<-")) &&
    identical(expression[[2L]], as.name(name))
}

top_assignment <- function(parsed, name) {
  indices <- which(vapply(parsed, is_assignment_to, logical(1), name = name))
  if (length(indices) != 1L) {
    fail("Expected exactly one top-level assignment to ", name,
         "; found ", length(indices), ".")
  }
  parsed[[indices]]
}

main_source_slice <- function(path) {
  parsed <- parse(file = path, keep.source = TRUE)
  indices <- which(vapply(parsed, is_assignment_to, logical(1), name = "main"))
  if (length(indices) != 1L) {
    fail("Expected exactly one top-level main assignment in ", path, ".")
  }
  reference <- attr(parsed, "srcref")[[indices]]
  if (reference[[5L]] != 1L || reference[[6L]] != 1L) {
    fail("main assignment must start and end at column 1 in ", path, ".")
  }
  lines <- readLines(path, warn = FALSE, encoding = "UTF-8")
  selected <- lines[seq.int(reference[[1L]], reference[[3L]])]
  list(
    text = paste0(paste(selected, collapse = "\n"), "\n"),
    first_line = reference[[1L]],
    last_line = reference[[3L]],
    line_count = length(selected)
  )
}

find_assignments_recursive <- function(expression, name) {
  hits <- list()
  visit <- function(x) {
    if (is_assignment_to(x, name)) {
      hits[[length(hits) + 1L]] <<- x
    }
    if (is.call(x) || is.expression(x) || is.pairlist(x)) {
      children <- as.list(x)
      for (i in seq_along(children)) {
        if (identical(children[[i]], quote(expr = ))) next
        visit(children[[i]])
      }
    }
    invisible(NULL)
  }
  visit(expression)
  hits
}

find_calls_recursive <- function(expression, name) {
  hits <- list()
  visit <- function(x) {
    if (is.call(x) && identical(x[[1L]], as.name(name))) {
      hits[[length(hits) + 1L]] <<- x
    }
    if (is.call(x) || is.expression(x) || is.pairlist(x)) {
      children <- as.list(x)
      for (i in seq_along(children)) {
        if (identical(children[[i]], quote(expr = ))) next
        visit(children[[i]])
      }
    }
    invisible(NULL)
  }
  visit(expression)
  hits
}

read_text_file <- function(path) {
  if (!file.exists(path) || file.info(path)$size == 0) return("")
  paste0(paste(readLines(path, warn = FALSE), collapse = "\n"), "\n")
}

git_show_text <- function(object_path) {
  output <- system2("git", c("show", shQuote(object_path)), stdout = TRUE)
  status <- attr(output, "status")
  if (!is.null(status) && status != 0L) fail("git show failed for ", object_path)
  paste0(paste(output, collapse = "\n"), "\n")
}

run_rscript <- function(script, trailing_args = character()) {
  work_dir <- tempfile("sop_geo_phase1b_work_")
  dir.create(work_dir)
  stdout_path <- tempfile("sop_geo_phase1b_stdout_")
  stderr_path <- tempfile("sop_geo_phase1b_stderr_")
  on.exit(unlink(work_dir, recursive = TRUE, force = TRUE), add = TRUE)
  on.exit(unlink(c(stdout_path, stderr_path), force = TRUE), add = TRUE)

  previous <- setwd(work_dir)
  on.exit(setwd(previous), add = TRUE)
  status <- suppressWarnings(system2(
    file.path(R.home("bin"), "Rscript"),
    c("--vanilla", shQuote(script), vapply(trailing_args, shQuote, character(1))),
    stdout = stdout_path,
    stderr = stderr_path
  ))
  setwd(previous)

  list(
    status = as.integer(status),
    stdout = read_text_file(stdout_path),
    stderr = read_text_file(stderr_path),
    work_files = list.files(
      work_dir, all.files = TRUE, no.. = TRUE, recursive = TRUE
    )
  )
}

make_harness <- function(lines) {
  path <- tempfile("sop_geo_phase1b_harness_", fileext = ".R")
  writeLines(lines, path, useBytes = TRUE)
  path
}

cat("SOP-GEO-001 Phase 1B offline CLI tests\n")
cat("Repository: ", repo_root, "\n\n", sep = "")

run_test("required Phase 1B files and local tools are available", function() {
  expect_true(file.exists(FROZEN_FILE), "Frozen script is missing.")
  expect_true(file.exists(DERIVED_FILE), "Derived release-content script is missing.")
  expect_true(file.exists("VERSION"), "VERSION file is missing.")
  for (command in c("Rscript", "sha256sum")) {
    expect_true(nzchar(Sys.which(command)), paste0("Required tool is missing: ", command))
  }
})

run_test("frozen v0.4.15 identity remains approved", function() {
  expect_identical(length(readLines(FROZEN_FILE, warn = FALSE)),
                   EXPECTED_FROZEN_LINES,
                   "Frozen line count changed.")
  expect_identical(sha256_file(FROZEN_FILE), EXPECTED_FROZEN_SHA256,
                   "Frozen SHA-256 changed.")
})

run_test("derived script parses with base R", function() {
  parsed <- parse(file = DERIVED_FILE, keep.source = FALSE)
  expect_true(length(parsed) > 0L, "Derived script parsed to no expressions.")
})

run_test("v0.5.0 filename, release-status text, version constant, output and provenance agree", function() {
  expect_identical(basename(DERIVED_FILE),
                   "SOP_GEO_expression_pipeline_v0.5.0.R",
                   "Derived filename is incorrect.")
  expect_identical(sha256_file(DERIVED_FILE), EXPECTED_DERIVED_SHA256,
                   "Derived release-content SHA-256 changed.")
  script_lines <- readLines(DERIVED_FILE, warn = FALSE, encoding = "UTF-8")
  expect_identical(sum(script_lines == EXPECTED_RELEASE_STATUS), 1L,
                   "Conditional release-status line is missing or duplicated.")
  forbidden_status <- c(
    "v0.5.0 candidate", "not merged", "not tagged", "not released",
    "v0.5.0 CANDIDATE"
  )
  script_text <- paste(script_lines, collapse = "\n")
  for (text in forbidden_status) {
    expect_true(!grepl(text, script_text, fixed = TRUE),
                paste0("Transient release-status text remains: ", text))
  }
  expect_identical(
    git_show_text("v0.5.0:VERSION"), paste0(EXPECTED_VERSION, "\n"),
    "The annotated v0.5.0 release VERSION must remain exactly 0.5.0."
  )
  parsed <- parse(file = DERIVED_FILE, keep.source = FALSE)
  version_assignment <- top_assignment(parsed, "PIPELINE_VERSION")
  expect_identical(version_assignment[[3L]], EXPECTED_VERSION,
                   "PIPELINE_VERSION is incorrect.")
  usage_assignment <- top_assignment(parsed, "CLI_USAGE")
  usage_output <- paste0(
    paste(eval(usage_assignment[[3L]], envir = baseenv()), collapse = "\n"),
    "\n"
  )
  expect_identical(usage_output, EXPECTED_CLI_USAGE,
                   "Embedded CLI usage is inconsistent.")
  pipeline_assignment <- top_assignment(parsed, "PIPELINE_NAME")
  provenance <- paste0(
    pipeline_assignment[[3L]], "_v", version_assignment[[3L]], ".R"
  )
  expect_identical(provenance, EXPECTED_PROVENANCE,
                   "Provenance script name is inconsistent.")
  release_script <- normalizePath(DERIVED_FILE, winslash = "/", mustWork = TRUE)
  version_result <- run_rscript(release_script, "--version")
  expect_identical(version_result$status, 0L, "--version exit status changed.")
  expect_identical(version_result$stdout, EXPECTED_VERSION_OUTPUT,
                   "--version output is inconsistent.")
  expect_identical(version_result$stderr, "", "--version wrote stderr.")
  expect_identical(version_result$work_files, character(),
                   "--version created files or directories.")
})

run_test("main source slice and golden SHA-256 are unchanged", function() {
  frozen_main <- main_source_slice(FROZEN_FILE)
  derived_main <- main_source_slice(DERIVED_FILE)
  expect_identical(frozen_main$line_count, EXPECTED_MAIN_LINES,
                   "Frozen main line count is unexpected.")
  expect_identical(derived_main$line_count, EXPECTED_MAIN_LINES,
                   "Derived main line count changed.")
  expect_identical(derived_main$text, frozen_main$text,
                   "Derived main source is not byte-identical to frozen main.")
  expect_identical(sha256_text(frozen_main$text), EXPECTED_MAIN_SHA256,
                   "Frozen main golden hash is unexpected.")
  expect_identical(sha256_text(derived_main$text), EXPECTED_MAIN_SHA256,
                   "Derived main golden hash changed.")
})

run_test("main AST is identical to the frozen main AST", function() {
  frozen <- parse(file = FROZEN_FILE, keep.source = FALSE)
  derived <- parse(file = DERIVED_FILE, keep.source = FALSE)
  expect_identical(top_assignment(derived, "main"), top_assignment(frozen, "main"),
                   "Derived main AST differs from frozen main AST.")
})

run_test("all 16 protected settings are unchanged", function() {
  protected <- c(
    "PIPELINE_NAME", "LAB_PROJECT_ROOT", "DATA_CATEGORY", "STOP_WHEN_UNCERTAIN",
    "KEEP_SOURCE_FILES", "CREATE_LOG2_VISUALIZATION_COPY", "LOG2_PSEUDOCOUNT",
    "MICROARRAY_GENE_COLLAPSE", "ANNOTATION_FALLBACK_BIOMART", "BIOMART_HOST",
    "MAX_SUPPLEMENTARY_CANDIDATES", "RUN_INTERNAL_CONTRACT_CHECKS",
    "REPLACE_EXISTING_PROJECT", "PRESERVE_FAILED_RUNS",
    "UPDATE_PIPELINE_PACKAGES", "MAINTENANCE_TEST_GSE"
  )
  frozen <- parse(file = FROZEN_FILE, keep.source = FALSE)
  derived <- parse(file = DERIVED_FILE, keep.source = FALSE)
  for (name in protected) {
    expect_identical(top_assignment(derived, name), top_assignment(frozen, name),
                     paste0("Protected setting changed: ", name))
  }
})

run_test("CLI validator AST matches the internal validator semantics", function() {
  frozen <- parse(file = FROZEN_FILE, keep.source = FALSE)
  derived <- parse(file = DERIVED_FILE, keep.source = FALSE)
  internal <- find_assignments_recursive(top_assignment(frozen, "main"),
                                         "validate_gse_id")
  expect_identical(length(internal), 1L,
                   "Expected one internal validate_gse_id definition.")
  cli <- top_assignment(derived, "validate_cli_gse_id")
  expect_identical(cli[[3L]], internal[[1L]][[3L]],
                   "CLI validator function body differs from internal validator.")
})

run_test("CLI entry AST has no network, package-install or directory operations", function() {
  derived <- parse(file = DERIVED_FILE, keep.source = FALSE)
  entry_expressions <- lapply(
    c("validate_cli_gse_id", "parse_cli_args", "cli_entry"),
    function(name) top_assignment(derived, name)[[3L]]
  )
  entry_text <- paste(
    unlist(lapply(entry_expressions, deparse), use.names = FALSE),
    collapse = "\n"
  )
  forbidden <- c(
    "GEOquery", "BiocManager", "install.packages", "dir.create",
    "download.file", "Lab_Project"
  )
  for (token in forbidden) {
    expect_true(!grepl(token, entry_text, fixed = TRUE),
                paste0("Forbidden CLI entry operation found: ", token))
  }
})

run_test("execute_pipeline preserves run_context and outer tryCatch AST", function() {
  frozen <- parse(file = FROZEN_FILE, keep.source = FALSE)
  derived <- parse(file = DERIVED_FILE, keep.source = FALSE)
  frozen_context <- top_assignment(frozen, "run_context")
  frozen_try <- frozen[[which(vapply(
    frozen,
    function(x) is.call(x) && identical(x[[1L]], as.name("tryCatch")),
    logical(1)
  ))]]
  execute <- top_assignment(derived, "execute_pipeline")
  execute_body <- execute[[3L]][[3L]]
  expect_identical(length(execute_body), 3L,
                   "execute_pipeline must contain exactly two body expressions.")
  expect_identical(execute_body[[2L]], frozen_context,
                   "run_context initialization changed in execute_pipeline.")
  expect_identical(execute_body[[3L]], frozen_try,
                   "Outer tryCatch/error handler changed in execute_pipeline.")
})

run_test("direct-execution guard explicitly binds execute_pipeline", function() {
  derived <- parse(file = DERIVED_FILE, keep.source = FALSE)
  cli_function <- top_assignment(derived, "cli_entry")[[3L]]
  expect_identical(cli_function[[2L]]$runner, as.name("execute_pipeline"),
                   "cli_entry default runner is not execute_pipeline.")
  top_if <- Filter(
    function(x) is.call(x) && identical(x[[1L]], as.name("if")),
    as.list(derived)
  )
  expect_identical(length(top_if), 1L,
                   "Expected exactly one top-level direct-execution guard.")
  expect_identical(top_if[[1L]][[2L]], quote(sys.nframe() == 0L),
                   "Direct-execution guard condition changed.")
  entry_calls <- find_calls_recursive(top_if[[1L]], "cli_entry")
  expect_identical(length(entry_calls), 1L,
                   "Guard must contain exactly one cli_entry call.")
  entry_call <- entry_calls[[1L]]
  runner_index <- which(names(as.list(entry_call)) == "runner")
  expect_identical(length(runner_index), 1L,
                   "Guard must name exactly one runner argument.")
  expect_identical(entry_call[[runner_index]], as.name("execute_pipeline"),
                   "Production guard runner is not execute_pipeline.")
})

derived_abs <- normalizePath(DERIVED_FILE, winslash = "/", mustWork = TRUE)
source_work <- tempfile("sop_geo_phase1b_source_")
dir.create(source_work)
on.exit(unlink(source_work, recursive = TRUE, force = TRUE), add = TRUE)
source_previous <- setwd(source_work)
source_env <- new.env(parent = globalenv())
source_messages <- character()
source_output <- capture.output(
  source_messages <- capture.output(
    sys.source(derived_abs, envir = source_env), type = "message"
  ),
  type = "output"
)
setwd(source_previous)

run_test("sourcing defines the API without CLI or filesystem side effects", function() {
  expect_identical(source_output, character(),
                   "Sourcing unexpectedly wrote standard output.")
  expect_identical(source_messages, character(),
                   "Sourcing unexpectedly wrote standard error/messages.")
  for (name in c(
    "validate_cli_gse_id", "parse_cli_args", "main", "execute_pipeline", "cli_entry"
  )) {
    expect_true(exists(name, envir = source_env, inherits = FALSE),
                paste0("Sourcing did not define ", name, "."))
  }
  expect_identical(
    list.files(source_work, all.files = TRUE, no.. = TRUE, recursive = TRUE),
    character(),
    "Sourcing created files or directories."
  )
})

run_test("fake runner validates and normalizes a legal GSE without main", function() {
  received <- NULL
  calls <- 0L
  fake_runner <- function(gse_id) {
    received <<- gse_id
    calls <<- calls + 1L
    invisible(NULL)
  }
  status <- source_env$cli_entry(c("  gSe31056  "), runner = fake_runner)
  expect_identical(status, 0L, "Valid fake-runner entry did not return status 0.")
  expect_identical(received, "GSE31056", "Valid GSE normalization changed.")
  expect_identical(calls, 1L, "Fake runner was not called exactly once.")
  expect_true(!dir.exists(file.path(source_work, "Lab_Project")),
              "Fake-runner test created Lab_Project.")
})

run_test("non-run CLI actions never call the injected runner", function() {
  calls <- 0L
  sentinel <- function(...) {
    calls <<- calls + 1L
    stop("NON_RUN_RUNNER_CALLED")
  }
  capture.output(source_env$cli_entry("--help", runner = sentinel))
  capture.output(source_env$cli_entry("--version", runner = sentinel))
  capture.output(
    capture.output(source_env$cli_entry(character(), runner = sentinel),
                   type = "message")
  )
  capture.output(
    capture.output(source_env$cli_entry("GSM31056", runner = sentinel),
                   type = "message")
  )
  expect_identical(calls, 0L, "A non-run CLI action called the runner.")
})

run_test("runner errors propagate through cli_entry", function() {
  condition <- tryCatch(
    source_env$cli_entry(
      "GSE31056", runner = function(...) stop("RUNNER_SENTINEL")
    ),
    error = identity
  )
  expect_true(inherits(condition, "error"), "Runner error was swallowed.")
  expect_identical(conditionMessage(condition), "RUNNER_SENTINEL",
                   "Runner error was rewritten by the CLI.")
})

run_test("execute_pipeline retains failed-run outer reporting behavior", function() {
  fixture <- tempfile("sop_geo_phase1b_failed_")
  dir.create(file.path(fixture, "09_manifest"), recursive = TRUE)
  on.exit(unlink(fixture, recursive = TRUE, force = TRUE), add = TRUE)
  failed_status <- file.path(fixture, "FAILED")
  failure_manifest <- file.path(
    fixture, "09_manifest", "GSE31056_failure_manifest.tsv"
  )
  writeLines("status: FAILED", failed_status)
  writeLines("field\tvalue", failure_manifest)

  original_main <- source_env$main
  on.exit(assign("main", original_main, envir = source_env), add = TRUE)
  assign(
    "main",
    function(gse_id, run_context = NULL) {
      run_context$failed_dir <- fixture
      stop("OUTER_HANDLER_SENTINEL")
    },
    envir = source_env
  )

  condition <- NULL
  messages <- capture.output(
    condition <- tryCatch(
      source_env$execute_pipeline("GSE31056"), error = identity
    ),
    type = "message"
  )
  expect_true(inherits(condition, "error"),
              "execute_pipeline failure did not propagate.")
  expect_identical(
    conditionMessage(condition),
    paste0(
      "SOP-GEO-001 failed. Review the FAILED record, failure manifest, ",
      "and run log if present."
    ),
    "Outer retained-run failure message changed."
  )
  expect_true(any(grepl("Failed run retained at:", messages, fixed = TRUE)),
              "Retained failed-run location was not reported.")
  expect_true(any(grepl("OUTER_HANDLER_SENTINEL", messages, fixed = TRUE)),
              "Original workflow error was not reported.")
  expect_true(any(grepl(
    "error_message: OUTER_HANDLER_SENTINEL",
    readLines(failed_status, warn = FALSE), fixed = TRUE
  )), "FAILED record did not receive the original error.")
  expect_true(any(grepl(
    "error_message\tOUTER_HANDLER_SENTINEL",
    readLines(failure_manifest, warn = FALSE), fixed = TRUE
  )), "Failure manifest did not receive the original error.")
})

help_result <- run_rscript(derived_abs, "--help")
run_test("--help exits 0 with exact usage and no side effects", function() {
  expect_identical(help_result$status, 0L, "--help exit status changed.")
  expect_identical(help_result$stdout, EXPECTED_CLI_USAGE,
                   "--help stdout changed.")
  expect_identical(help_result$stderr, "", "--help wrote stderr.")
  expect_identical(help_result$work_files, character(),
                   "--help created files or directories.")
})

version_result <- run_rscript(derived_abs, "--version")
run_test("--version exits 0 with exact identity and no side effects", function() {
  expect_identical(version_result$status, 0L, "--version exit status changed.")
  expect_identical(version_result$stdout, EXPECTED_VERSION_OUTPUT,
                   "--version stdout changed.")
  expect_identical(version_result$stderr, "", "--version wrote stderr.")
  expect_identical(version_result$work_files, character(),
                   "--version created files or directories.")
})

invalid_cases <- list(
  list(
    name = "missing argument", args = character(),
    message = "Exactly one GSE accession is required."
  ),
  list(
    name = "extra positional argument", args = c("GSE31056", "GSE31057"),
    message = "Exactly one argument is required; extra arguments are not allowed."
  ),
  list(
    name = "help with extra argument", args = c("--help", "GSE31056"),
    message = "Exactly one argument is required; extra arguments are not allowed."
  ),
  list(
    name = "version with extra argument", args = c("--version", "extra"),
    message = "Exactly one argument is required; extra arguments are not allowed."
  ),
  list(
    name = "unknown option", args = "--unknown",
    message = "Unknown option: --unknown"
  ),
  list(
    name = "GSM accession", args = "GSM31056",
    message = "Invalid GEO Series accession: GSM31056"
  ),
  list(
    name = "missing GSE digits", args = "GSE",
    message = "Invalid GEO Series accession: GSE"
  ),
  list(
    name = "malformed GSE accession", args = "GSE31X56",
    message = "Invalid GEO Series accession: GSE31X56"
  )
)

for (case in invalid_cases) {
  result <- run_rscript(derived_abs, case$args)
  local({
    case_local <- case
    result_local <- result
    run_test(
      paste0(case_local$name, " exits 2 without side effects"),
      function() {
        expected_stderr <- paste0(
          "ERROR: ", case_local$message, "\n",
          "Run with --help for usage.\n"
        )
        expect_identical(result_local$status, 2L,
                         paste0(case_local$name, " exit status changed."))
        expect_identical(result_local$stdout, "",
                         paste0(case_local$name, " wrote stdout."))
        expect_identical(result_local$stderr, expected_stderr,
                         paste0(case_local$name, " stderr changed."))
        expect_identical(result_local$work_files, character(),
                         paste0(case_local$name, " created files or directories."))
      }
    )
  })
}

source_harness <- make_harness(c(
  paste0("env <- new.env(parent = globalenv())"),
  paste0("sys.source(", deparse(derived_abs), ", envir = env)"),
  "stopifnot(exists('main', envir = env, inherits = FALSE))",
  "stopifnot(exists('cli_entry', envir = env, inherits = FALSE))",
  "cat('SOURCE_SAFE_OK\\n')"
))
on.exit(unlink(source_harness, force = TRUE), add = TRUE)

for (source_args in list("--help", "--version", "GSE31056", "GSM31056")) {
  source_result <- run_rscript(source_harness, source_args)
  local({
    args_local <- source_args
    result_local <- source_result
    run_test(
      paste0("source-safe guard ignores host argument ", args_local),
      function() {
        expect_identical(result_local$status, 0L,
                         "Sourced script terminated the host process.")
        expect_identical(result_local$stdout, "SOURCE_SAFE_OK\n",
                         "Sourced script consumed the host arguments.")
        expect_identical(result_local$stderr, "",
                         "Sourced script wrote stderr/messages.")
        expect_identical(result_local$work_files, character(),
                         "Sourced script created files or directories.")
      }
    )
  })
}

runner_error_harness <- make_harness(c(
  "env <- new.env(parent = globalenv())",
  paste0("sys.source(", deparse(derived_abs), ", envir = env)"),
  paste0(
    "env$cli_entry('GSE31056', runner = ",
    "function(...) stop('RUNNER_EXIT_SENTINEL'))"
  )
))
on.exit(unlink(runner_error_harness, force = TRUE), add = TRUE)
runner_error_result <- run_rscript(runner_error_harness)
run_test("runner error produces process exit status 1", function() {
  expect_identical(runner_error_result$status, 1L,
                   "Runner error did not produce exit status 1.")
  expect_true(grepl("RUNNER_EXIT_SENTINEL", runner_error_result$stderr, fixed = TRUE),
              "Runner sentinel was absent from stderr.")
  expect_true(!grepl("Run with --help", runner_error_result$stderr, fixed = TRUE),
              "Runner error was converted into a CLI usage error.")
  expect_identical(runner_error_result$work_files, character(),
                   "Runner error harness created files or directories.")
})

cat("\nTests run: ", tests_run, "; failures: ", failures, "\n", sep = "")
if (failures > 0L) quit(save = "no", status = 1L, runLast = FALSE)
cat("All Phase 1B offline CLI tests passed.\n")
