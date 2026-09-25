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

with_temp_home <- function(fn) {
  home <- tempfile("workflow_terminal_home_")
  dir.create(home, recursive = TRUE)
  old_home <- Sys.getenv("HOME", unset = NA_character_)
  old_wd <- getwd()
  Sys.setenv(HOME = home)
  setwd(home)
  on.exit({
    setwd(old_wd)
    if (is.na(old_home)) Sys.unsetenv("HOME") else Sys.setenv(HOME = old_home)
  }, add = TRUE)
  fn(home)
}

run_cli_confirmation <- function(home, input_lines, marker) {
  engine_path <- normalizePath(
    paste0("SOP_GEO_001_v", version, ".R"), mustWork = TRUE
  )
  script <- tempfile("workflow_terminal_cli_", fileext = ".R")
  writeLines(c(
    "runtime <- new.env(parent = globalenv())",
    "sys.source(Sys.getenv('SOP_GEO_TEST_ENGINE'), envir = runtime)",
    "setwd(Sys.getenv('HOME'))",
    "runner <- function(gse_id, include_owner_d_fact = FALSE) {",
    "  writeLines(gse_id, Sys.getenv('SOP_GEO_TEST_MARKER'))",
    "  list(run_status = 'SUCCESS', project_dir = '/synthetic/result')",
    "}",
    "status <- runtime$cli_entry(commandArgs(trailingOnly = TRUE), runner = runner)",
    "quit(save = 'no', status = as.integer(status), runLast = FALSE)"
  ), script)
  input <- tempfile("workflow_terminal_input_")
  if (is.null(input_lines)) {
    file.create(input)
  } else {
    writeLines(input_lines, input)
  }
  output <- suppressWarnings(system2(
    file.path(R.home("bin"), "Rscript"),
    c("--vanilla", script, "GSE900123"),
    stdin = input, stdout = TRUE, stderr = TRUE,
    env = c(
      paste0("HOME=", home),
      paste0("SOP_GEO_RUNTIME_ROOT=", repo_root),
      paste0("SOP_GEO_TEST_ENGINE=", engine_path),
      paste0("SOP_GEO_TEST_MARKER=", marker)
    )
  ))
  status <- attr(output, "status")
  if (is.null(status)) status <- 0L
  unlink(c(script, input))
  list(
    status = as.integer(status), output = output, called = file.exists(marker)
  )
}

run_test("information commands work from Home and refuse other directories", function() {
  with_temp_home(function(home) {
    output <- capture.output(status <- api$cli_entry(c("--version")))
    expect(identical(status, 0L), "--version did not return success from Home")
    expect(identical(output, paste("SOP-GEO-001", version)),
           "CLI version output is not current-source derived")
    output <- capture.output(status <- api$cli_entry(c("--help")))
    expect(identical(status, 0L), "--help did not return success from Home")
    expect(length(output) > 10L &&
             any(grepl("STOPPED_FOR_REVIEW", output, fixed = TRUE)),
           "help omitted terminal outcomes")
  })
  setwd(repo_root)
  version_error <- capture.output(
    status <- api$cli_entry(c("--version")), type = "message"
  )
  expect(identical(status, 2L), "non-Home --version did not return 2")
  expect(any(grepl("cd ~", version_error, fixed = TRUE)),
         "non-Home --version omitted the location instruction")
  doctor_error <- capture.output(
    status <- api$cli_entry(c("--doctor")), type = "message"
  )
  expect(identical(status, 2L), "non-Home --doctor did not return 2")
  expect(any(grepl("cd ~", doctor_error, fixed = TRUE)),
         "non-Home --doctor omitted the location instruction")
})

run_test("formal execution requires one explicit Proceed", function() {
  home <- tempfile("workflow_terminal_home_")
  dir.create(home, recursive = TRUE)
  proceed_marker <- tempfile("workflow_terminal_proceed_")
  result <- run_cli_confirmation(home, "p\n", proceed_marker)
  expect(identical(result$status, 0L), "explicit Proceed did not run")
  expect(result$called, "explicit Proceed did not reach the runner")
  expect(any(grepl("Proceed [P] / Quit [Q]", result$output, fixed = TRUE)),
         "confirmation prompt was not shown")

  quit_marker <- tempfile("workflow_terminal_quit_")
  result <- run_cli_confirmation(home, "Quit\n", quit_marker)
  expect(identical(result$status, 130L), "Quit did not cancel with 130")
  expect(!file.exists(quit_marker), "Quit still reached the runner")

  invalid_marker <- tempfile("workflow_terminal_invalid_")
  result <- run_cli_confirmation(home, c("maybe", "Proceed"), invalid_marker)
  expect(identical(result$status, 0L), "recoverable invalid input did not proceed")
  expect(result$called, "recoverable invalid input did not reach the runner")
  expect(any(grepl("Please answer P or Proceed", result$output, fixed = TRUE)),
         "invalid confirmation input was not explained")

  empty_marker <- tempfile("workflow_terminal_empty_")
  result <- run_cli_confirmation(home, c("", "Q"), empty_marker)
  expect(identical(result$status, 130L), "empty input authorized execution")
  expect(!file.exists(empty_marker), "empty input reached the runner")

  eof_marker <- tempfile("workflow_terminal_eof_")
  result <- run_cli_confirmation(home, NULL, eof_marker)
  expect(identical(result$status, 130L), "EOF did not refuse execution")
  expect(!file.exists(eof_marker), "EOF reached the runner")
  expect(any(grepl("No confirmation was received", result$output, fixed = TRUE)),
         "EOF did not report the missing confirmation")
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
  segments <- owner_d_session$directive$terminal_projection$
    compatibility_projections$cli_terminal$message_segments
  rendered <- unlist(lapply(segments, function(segment) {
    segment$rendered_lines
  }), use.names = FALSE)
  expect(any(grepl("[FAIL] SOP-GEO-001 stopped during", rendered,
                   fixed = TRUE)),
         "review display omitted the [FAIL] stop marker")
  expect(any(grepl("STOPPED_FOR_REVIEW", rendered, fixed = TRUE)),
         "review display omitted the scientific state")
  expect(any(grepl("Reason:", rendered, fixed = TRUE)),
         "review display omitted the recorded reason")
  expect(any(grepl("Evidence:", rendered, fixed = TRUE)),
         "review display omitted the retained evidence location")
  expect(any(grepl("SOP-GEO-001 --doctor", rendered, fixed = TRUE)),
         "review display omitted the Doctor next action")
})

run_test("FAILED and review QC precedence remain distinct", function() {
  expect(identical(api$derive_overall_qc_status("SUCCESS", "PASS"), "PASS"),
         "successful QC changed")
  expect(identical(api$derive_overall_qc_status("SUCCESS", "REVIEW_REQUIRED"),
                   "REVIEW_REQUIRED"), "review QC changed")
  expect(identical(api$derive_overall_qc_status("FAILED", "PASS"), "FAIL"),
         "failed run was promoted to success")
})

run_test("Methods draft reports only actual processing facts", function() {
  draft <- api$build_methods_draft(
    gse_id = "GSE900123", technology = "rnaseq",
    selected_source = "ncbi_geo_uniform_counts",
    selected_source_name = "GSE900123_raw_counts_GRCh38.p13_NCBI.tsv.gz",
    expression_scale = "rnaseq_raw_counts", geoquery_version = "2.80.0",
    sample_mapping_complete = TRUE, annotation_reference_status = "available",
    annotation_reference_release = "36", gene_level_generated = TRUE,
    collapse_methods = "rnaseq_duplicate_gene_sum"
  )
  expect(identical(draft$sentence_count, 2L),
         "raw-count Methods is not the ordinary two sentences")
  text <- paste(draft$sentences, collapse = " ")
  expect(grepl("NCBI GEO uniformly computed RNA-seq counts", text, fixed = TRUE),
         "Methods omitted the actual source")
  expect(grepl("retained as raw counts", text, fixed = TRUE),
         "Methods omitted the actual scale")
  expect(grepl("GENCODE v36 gene table", text, fixed = TRUE),
         "Methods omitted the actual reference release")
  expect(grepl("summed within stable gene identifiers", text, fixed = TRUE),
         "Methods omitted the actual aggregation")
  expect(!grepl("No additional normalization", text, fixed = TRUE),
         "raw-count Methods added an unnecessary qualification sentence")

  processed <- api$build_methods_draft(
    gse_id = "GSE900124", technology = "microarray",
    selected_source = "series_matrix",
    selected_source_name = "GSE900124_series_matrix.txt.gz",
    expression_scale = "microarray_processed_log_like",
    geoquery_version = "2.80.0", sample_mapping_complete = TRUE,
    annotation_reference_status = "not_applicable",
    annotation_reference_release = "not_applicable",
    gene_level_generated = FALSE
  )
  expect(identical(processed$sentence_count, 3L),
         "processed-scale Methods lost its required qualification")
  expect(grepl(
    "no additional normalization",
    tolower(paste(processed$sentences, collapse = " ")), fixed = TRUE
  ), "processed-scale Methods omitted the qualification")
})

run_test("Methods and limitations describe the two approved scales truthfully", function() {
  nanostring <- api$build_methods_draft(
    gse_id = "GSE900125", technology = "microarray",
    selected_source = "series_matrix",
    selected_source_name = "GSE900125_series_matrix.txt.gz",
    expression_scale = "nanostring_normalized_counts",
    geoquery_version = "2.80.0", sample_mapping_complete = TRUE,
    annotation_reference_status = "available",
    annotation_reference_release = "36", gene_level_generated = TRUE,
    collapse_methods = "single_feature"
  )
  expect(identical(nanostring$sentence_count, 2L),
         "NanoString Methods is not the ordinary two sentences")
  text <- paste(nanostring$sentences, collapse = " ")
  expect(grepl("NanoString nCounter", text, fixed = TRUE),
         "NanoString Methods omitted the actual assay")
  expect(!grepl("microarray", text, ignore.case = TRUE),
         "NanoString Methods was described as a microarray measurement")
  expect(grepl("submitted normalized gene counts", text, fixed = TRUE) &&
           grepl("without rounding", text, fixed = TRUE),
         "NanoString Methods omitted the submitted normalized-count facts")

  percentile <- api$build_methods_draft(
    gse_id = "GSE900126", technology = "microarray",
    selected_source = "series_matrix",
    selected_source_name = "GSE900126_series_matrix.txt.gz",
    expression_scale = "microarray_percentile_scaled_linear_intensity",
    geoquery_version = "2.80.0", sample_mapping_complete = TRUE,
    annotation_reference_status = "available",
    annotation_reference_release = "M25", gene_level_generated = TRUE,
    collapse_methods = "microarray_max_mean_probe"
  )
  text <- paste(percentile$sentences, collapse = " ")
  expect(grepl("percentile-scaled linear signal intensities", text,
               fixed = TRUE),
         "percentile Methods omitted the actual scale")
  expect(grepl("without log transformation or quantile normalization", text,
               fixed = TRUE),
         "percentile Methods omitted the scale distinction")

  limits <- api$build_applicable_limitations(
    technology = "microarray", selected_source = "series_matrix",
    expression_scale = "nanostring_normalized_counts",
    gene_level_generated = TRUE, gene_level_features_excluded = 0L,
    scope_report_relative_path = "06_reports/scope.md"
  )
  expect(any(grepl("NanoString", limits$limitations, fixed = TRUE)) &&
           !any(grepl("microarray values", limits$limitations,
                      fixed = TRUE)),
         "NanoString limitations misdescribed the assay")
  limits <- api$build_applicable_limitations(
    technology = "microarray", selected_source = "series_matrix",
    expression_scale = "microarray_percentile_scaled_linear_intensity",
    gene_level_generated = TRUE, gene_level_features_excluded = 0L,
    scope_report_relative_path = "06_reports/scope.md"
  )
  expect(any(grepl("percentile-scaled linear microarray signal",
                   limits$limitations, fixed = TRUE)),
         "percentile limitations omitted the actual scale")
})

run_test("stage and progress lines reach the console and the logger", function() {
  console_path <- tempfile("workflow_terminal_console_")
  connection <- file(console_path, open = "wt")
  logged <- character()
  line <- api$emit_terminal_line(
    "Processed GSM metadata files: 2/6", connection,
    function(value) logged <<- c(logged, value)
  )
  close(connection)
  expect(identical(line, "Processed GSM metadata files: 2/6"),
         "terminal line was not returned")
  expect(identical(
    readLines(console_path, warn = FALSE),
    "Processed GSM metadata files: 2/6"
  ), "terminal line was not written to the console connection")
  expect(identical(logged, "Processed GSM metadata files: 2/6"),
         "terminal line was not passed to the logger")
})

run_test("challenge HTML responses are diagnosed at the acquisition boundary", function() {
  challenge <- tempfile("workflow_terminal_challenge_", fileext = ".soft")
  writeLines(c(
    "<!doctype html><html lang=\"en\"><head>",
    "<title>Checking your browser - reCAPTCHA</title>",
    "<base href=\"https://www.google.com/recaptcha/challengepage/\">",
    "<script>window['ppConfig'] = {productName: 'RecaptchaChallengePageUi'}</script>"
  ), challenge)
  expect(api$network_response_is_challenge_html(challenge) &&
           api$network_response_is_unexpected_html(challenge),
         "challenge HTML was not detected")
  soft <- tempfile("workflow_terminal_soft_", fileext = ".soft")
  writeLines(c("^SAMPLE = GSM9000001", "!Sample_title = example"), soft)
  expect(!api$network_response_is_challenge_html(soft) &&
           !api$network_response_is_unexpected_html(soft),
         "SOFT metadata was misread as HTML")
  gzip_file <- tempfile("workflow_terminal_counts_", fileext = ".gz")
  writeBin(as.raw(c(0x1f, 0x8b, 0x08, 0x00, 0x00, 0x00, 0x00, 0x00)),
           gzip_file)
  expect(!api$network_response_is_challenge_html(gzip_file) &&
           !api$network_response_is_unexpected_html(gzip_file),
         "binary gzip was misread as HTML")

  generic_html <- tempfile("workflow_terminal_html_", fileext = ".html")
  writeLines(c(
    "<!doctype html><html lang=\"en\"><head>",
    "<title>NCBI - Page not found</title></head>",
    "<body><h1>Page not found</h1></body></html>"
  ), generic_html)
  expect(!api$network_response_is_challenge_html(generic_html),
         "ordinary HTML was labeled as a challenge page")
  expect(api$network_response_is_unexpected_html(generic_html),
         "ordinary HTML was not treated as an unexpected response")

  condition <- tryCatch(
    api$inspect_network_response_content(
      challenge, "gsm_metadata", "https://example.invalid/gsm"
    ),
    error = identity
  )
  expect(inherits(condition, "sop_geo_challenge_html_response") &&
           inherits(condition, "sop_geo_external_access_failure"),
         "challenge condition lost its external-access class")
  expect(grepl("HTML bot-challenge page", conditionMessage(condition),
               fixed = TRUE),
         "challenge condition did not report the actual acquisition condition")

  condition <- tryCatch(
    api$inspect_network_response_content(
      generic_html, "gsm_metadata", "https://example.invalid/gsm"
    ),
    error = identity
  )
  expect(inherits(condition, "sop_geo_unexpected_html_response") &&
           inherits(condition, "sop_geo_external_access_failure"),
         "ordinary HTML lost its external-access class")
  expect(grepl("unexpected HTML page", conditionMessage(condition),
               fixed = TRUE) &&
           !grepl("bot-challenge", conditionMessage(condition), fixed = TRUE),
         "ordinary HTML was described as a bot challenge")

  # A retained challenge file is diagnosed without any new request, so
  # persisted challenge bytes are never silently reused as source data.
  destination <- tempfile("workflow_terminal_download_", fileext = ".soft")
  file.copy(challenge, destination)
  url <- paste0(
    "https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi",
    "?targ=self&acc=GSM9000001&form=text"
  )
  called <- 0L
  condition <- tryCatch(
    api$download_network_file(
      url, destination, resource_role = "gsm_metadata",
      perform_fn = function(request_url, part_path, attempt) {
        called <<- called + 1L
        writeLines("unexpected", part_path)
        200L
      }
    ),
    error = identity
  )
  expect(identical(called, 0L),
         "a retained challenge file triggered a new network request")
  expect(inherits(condition, "sop_geo_challenge_html_response"),
         "retained challenge bytes were silently reused")

  # A fresh transport response is inspected before the caller receives a path.
  fresh <- tempfile("workflow_terminal_fresh_", fileext = ".soft")
  condition <- tryCatch(
    api$download_network_file(
      url, fresh, resource_role = "gsm_metadata",
      perform_fn = function(request_url, part_path, attempt) {
        writeLines(c(
          "<!doctype html><html>",
          "<title>Checking your browser - reCAPTCHA</title>"
        ), part_path)
        200L
      }
    ),
    error = identity
  )
  expect(inherits(condition, "sop_geo_challenge_html_response"),
         "a fresh challenge response was not diagnosed")
  expect(file.exists(fresh),
         "challenge response bytes were not retained as evidence")

  generic_fresh <- tempfile(
    "workflow_terminal_fresh_html_", fileext = ".html"
  )
  condition <- tryCatch(
    api$download_network_file(
      url, generic_fresh, resource_role = "gsm_metadata",
      perform_fn = function(request_url, part_path, attempt) {
        writeLines(c(
          "<!doctype html><html>",
          "<title>NCBI - error</title>"
        ), part_path)
        200L
      }
    ),
    error = identity
  )
  expect(inherits(condition, "sop_geo_unexpected_html_response") &&
           grepl("unexpected HTML page", conditionMessage(condition),
                 fixed = TRUE),
         "a fresh ordinary HTML response was not diagnosed as unexpected HTML")
  expect(file.exists(generic_fresh),
         "unexpected HTML response bytes were not retained as evidence")
})

run_test("assay-roster report and stop message distinguish out-of-scope series", function() {
  accessions <- c("GSM9000001", "GSM9000002")
  metadata <- data.frame(
    geo_accession = accessions,
    title = c("first sample", "second sample"),
    library_strategy = c("RNA-Seq", "RNA-Seq"),
    library_source = rep("transcriptomic single cell", 2L),
    library_selection = rep("cDNA", 2L),
    stringsAsFactors = FALSE
  )
  occurrences <- api$make_gsm_occurrences(
    accessions, "Series_SOFT_full", "full"
  )
  roster <- list(
    occurrences = occurrences,
    canonical = sort(unique(occurrences$canonical_gsm))
  )
  result <- api$classify_series_soft_sample_assay_roster(metadata, roster)
  report <- api$build_series_soft_assay_roster_report(result)
  summary <- report[report$record_type == "roster_summary", , drop = FALSE]
  expect(nrow(summary) == 1L &&
           identical(summary$status[[1L]], "no_eligible_expression_samples"),
         "assay roster report did not carry the out-of-scope status")
  expect(all(report$status[report$record_type == "assay_roster"] ==
               "explicitly_out_of_scope_assay"),
         "per-sample report status does not mark the out-of-scope samples")
  message <- api$series_soft_assay_roster_error_message(result)
  expect(grepl("found no eligible bulk-expression samples", message,
               fixed = TRUE),
         "engine stop message is not an explicit out-of-scope explanation")
  expect(grepl("excluded_assay_evidence=single cell", message, fixed = TRUE),
         "engine stop message omitted the exclusion evidence")
})

cat("\nWorkflow/terminal summary\n")
cat("tests_passed=", passed, " tests_failed=", failed, "\n", sep = "")
if (failed) quit(save = "no", status = 1L)
cat("CURRENT_WORKFLOW_TERMINAL_TESTS_PASS\n")
