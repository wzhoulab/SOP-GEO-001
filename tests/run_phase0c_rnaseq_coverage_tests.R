#!/usr/bin/env Rscript

# Phase 0C offline RNA-seq expected-sample coverage and failure-control tests.
# No test calls production main(), GEO/NCBI, or any Bioconductor API.

args_all <- commandArgs(trailingOnly = FALSE)
script_arg <- grep("^--file=", args_all, value = TRUE)
if (length(script_arg) != 1L) stop("Could not resolve test path.", call. = FALSE)
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)

RELEASE <- "SOP_GEO_expression_pipeline_v0.5.1.R"
FORMAL <- "SOP_GEO_expression_pipeline_v0.5.0.R"
FROZEN <- "SOP_GEO_expression_pipeline_v0.4.15.R"
RELEASE_VERSION <- "0.5.1"
RELEASE_LINES <- 7204L
RELEASE_SHA <- "a8f05b92e7c947b687821253d5241133901c805e03d971b0e4a95829cff96de7"
DEVELOPMENT_CANDIDATE_SHA <-
  "07382a6978e7a5722593198d92bbb7ecbf4614136f0bc95b68bb00b6053bfd2b"
RELEASE_TAG <- "v0.5.1"
RELEASE_TAG_OBJECT <- "8777ed42e5403aa69fdea8b6182f1b3e0737fddd"
RELEASE_PEELED_COMMIT <- "598e2ce854e500c28741dc86d9eb1cf0a38af131"
RELEASE_TAG_MESSAGE <-
  "SOP-GEO-001 v0.5.1 Internal Stable Production Release"
FORMAL_SHA <- "1b5355f5b47afc1606bc050a448ab01db91e51cf2151e91dde563b9c652bb05b"
FROZEN_SHA <- "4471ff14c0621ad9e26f5c2f5e2ae50f10b812d06838d664f6acba1a6cd2fd0d"

tests_run <- 0L
failures <- 0L
callback_totals <- c(retrieve = 0L, accept = 0L, supplementary = 0L,
                     series_matrix = 0L, blocked = 0L)
retained_run_manifest_snapshot <- NULL
retained_failure_manifest_snapshot <- NULL

fail <- function(...) stop(paste0(..., collapse = ""), call. = FALSE)
expect_true <- function(value, message) {
  if (!isTRUE(value)) fail(message)
  invisible(TRUE)
}
expect_identical <- function(actual, expected, message) {
  if (!identical(actual, expected)) {
    fail(message, "\nExpected: ", paste(capture.output(str(expected)), collapse = " "),
         "\nActual: ", paste(capture.output(str(actual)), collapse = " "))
  }
  invisible(TRUE)
}
expect_error <- function(expr, pattern, message) {
  condition <- tryCatch(force(expr), error = identity)
  if (!inherits(condition, "error") ||
      !grepl(pattern, conditionMessage(condition), fixed = TRUE)) {
    fail(message)
  }
  invisible(condition)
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

sha256_file <- function(path) {
  output <- system2("sha256sum", c("--", shQuote(path)), stdout = TRUE)
  status <- attr(output, "status")
  if (!is.null(status) && status != 0L) fail("sha256sum failed for ", path)
  sub("[[:space:]].*$", "", output[[1L]])
}
sha256_text <- function(text) {
  path <- tempfile("sop_geo_v051_identity_", fileext = ".R")
  on.exit(unlink(path, force = TRUE), add = TRUE)
  connection <- file(path, open = "wb")
  writeBin(charToRaw(enc2utf8(text)), connection)
  close(connection)
  sha256_file(path)
}
git_command <- function(args, allow_failure = FALSE) {
  output <- suppressWarnings(system2(
    "git", vapply(args, shQuote, character(1)), stdout = TRUE, stderr = TRUE
  ))
  status <- attr(output, "status")
  if (is.null(status)) status <- 0L
  if (!allow_failure && status != 0L) {
    fail("git command failed: git ", paste(args, collapse = " "),
         "\n", paste(output, collapse = "\n"))
  }
  list(status = as.integer(status), output = output)
}
read_text_file <- function(path) {
  if (!file.exists(path) || file.info(path)$size == 0) return("")
  paste0(paste(readLines(path, warn = FALSE), collapse = "\n"), "\n")
}
run_release_cli <- function(argument) {
  work_dir <- tempfile("sop_geo_v051_cli_work_")
  stdout_path <- tempfile("sop_geo_v051_cli_stdout_")
  stderr_path <- tempfile("sop_geo_v051_cli_stderr_")
  dir.create(work_dir)
  on.exit(unlink(work_dir, recursive = TRUE, force = TRUE), add = TRUE)
  on.exit(unlink(c(stdout_path, stderr_path), force = TRUE), add = TRUE)
  previous <- setwd(work_dir)
  on.exit(setwd(previous), add = TRUE)
  status <- suppressWarnings(system2(
    file.path(R.home("bin"), "Rscript"),
    c("--vanilla", shQuote(release_abs), shQuote(argument)),
    stdout = stdout_path, stderr = stderr_path
  ))
  setwd(previous)
  list(
    status = as.integer(status), stdout = read_text_file(stdout_path),
    stderr = read_text_file(stderr_path),
    work_files = list.files(
      work_dir, all.files = TRUE, no.. = TRUE, recursive = TRUE
    )
  )
}
write_tsv_base <- function(x, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  utils::write.table(x, path, sep = "\t", quote = FALSE, row.names = FALSE,
                     col.names = TRUE, na = "")
}

release_abs <- normalizePath(RELEASE, mustWork = TRUE)
source_work <- tempfile("sop_geo_phase0c_source_")
dir.create(source_work)
on.exit(unlink(source_work, recursive = TRUE, force = TRUE), add = TRUE)
source_previous <- setwd(source_work)
api <- new.env(parent = globalenv())
source_messages <- character()
source_output <- capture.output(
  source_messages <- capture.output(
    sys.source(release_abs, envir = api), type = "message"
  ), type = "output"
)
setwd(source_previous)

gsm34 <- sprintf("GSM%06d", seq_len(34L))
gse186775_gsm <- sprintf("GSM%d", 5660822:5660855)
gse186775_aliases_by_roster <- as.vector(rbind(
  paste0("C", seq_len(17L)), paste0("N", seq_len(17L))
))
gse186775_expression_columns <- c(
  paste0("C", seq_len(17L)), paste0("N", seq_len(17L))
)
soft_fixture <- function(roster = gsm34, gse = "GSE900001",
                         post_sample_membership = character(),
                         extra_series = character()) {
  c(
    paste0("^SERIES = ", gse),
    extra_series,
    paste0("!Series_sample_id = \"", roster, "\""),
    "^SAMPLE = GSM999999",
    paste0("!Series_sample_id = \"", post_sample_membership, "\"")
  )
}
expected_fixture <- function(roster = gsm34) {
  parsed <- api$parse_series_soft_membership(
    soft_fixture(roster = roster), "GSE900001"
  )
  api$extract_expected_gsm_set(parsed)
}
payload_fixture <- function(samples, metadata = NULL) {
  expr <- matrix(seq_len(20L * length(samples)), nrow = 20L,
                 dimnames = list(paste0("gene", seq_len(20L)), samples))
  if (is.null(metadata)) {
    metadata <- data.frame(title = paste0("sample", seq_along(samples)),
                           stringsAsFactors = FALSE)
    rownames(metadata) <- samples
  }
  list(
    expr = expr, metadata = metadata,
    annotation = data.frame(feature_id = rownames(expr), stringsAsFactors = FALSE),
    platform_id = "GPL_SYNTHETIC", object_type = "synthetic",
    assay_name = "counts"
  )
}
run_gate <- function(expected = expected_fixture(), header_samples = gsm34,
                     retrieved_samples = header_samples, counters = NULL,
                     header_error = NULL, metadata = NULL) {
  if (is.null(counters)) counters <- new.env(parent = emptyenv())
  if (is.null(counters$retrieve)) counters$retrieve <- 0L
  read_header <- if (is.null(header_error)) {
    function(url) paste(c("GeneID", header_samples), collapse = "\t")
  } else {
    function(url) stop(header_error)
  }
  api$run_ncbi_expected_sample_gates(
    expected, "synthetic://raw_counts",
    read_header_fn = read_header,
    retrieve_ncbi_fn = function() {
      counters$retrieve <- counters$retrieve + 1L
      list(payload = payload_fixture(retrieved_samples, metadata = metadata))
    },
    extract_payload_fn = function(x) x$payload
  )
}

main_expressions <- as.list(body(api$main))[-1L]
science_api <- new.env(parent = environment(api$main))
extract_main_local <- function(name) {
  hits <- Filter(
    function(expr) {
      is.call(expr) && identical(expr[[1L]], as.name("<-")) &&
        identical(as.character(expr[[2L]]), name)
    },
    main_expressions
  )
  if (length(hits) != 1L) {
    fail("Expected exactly one direct main() definition of ", name,
         "; found ", length(hits), ".")
  }
  eval(hits[[1L]], envir = science_api)
}
for (name in c(
  "%||%", "normalize_name", "find_column", "safe_character", "extract_gsm",
  "is_ensembl_gene", "strip_ensembl_version", "profile_matrix",
  "log2_metadata_pattern", "explicit_log_transformation_pattern",
  "classify_expression_scale", "read_tabular_file",
  "metadata_identity_field_columns", "audit_metadata_field_bijections",
  "build_sample_mapping", "validate_sample_bijection",
  "identify_expression_columns", "parse_expression_table",
  "validate_supplementary_candidate"
)) {
  extract_main_local(name)
}

cat("SOP-GEO-001 Phase 0C offline RNA-seq coverage tests\n")
cat("Repository: ", repo_root, "\n\n", sep = "")

run_test("release sources without output, messages, files or package loading", function() {
  expect_identical(source_output, character(), "Sourcing wrote stdout.")
  expect_identical(source_messages, character(), "Sourcing wrote messages.")
  expect_identical(list.files(source_work, all.files = TRUE, no.. = TRUE),
                   character(), "Sourcing created files.")
  required <- c(
    "parse_series_soft_membership", "extract_expected_gsm_set",
    "extract_observed_gsm_set", "audit_expected_sample_coverage",
    "audit_mapped_expected_sample_coverage",
    "build_expected_sample_coverage_report",
    "run_ncbi_expected_sample_gates", "dispatch_rnaseq_source_routes",
    "read_series_soft_sample_metadata",
    "select_unique_validated_supplementary",
    "write_blocked_rnaseq_failure", "write_rnaseq_early_provenance",
    "write_initial_run_manifest", "finalize_failed_run"
  )
  expect_true(all(vapply(required, exists, logical(1), envir = api,
                         inherits = FALSE)), "A required top-level helper is missing.")
  expect_true(!("package:GEOquery" %in% search()), "GEOquery was loaded.")
  expect_true(!("package:Biobase" %in% search()), "Biobase was loaded.")
})

run_test("historical v0.5.1 filename, version fields and source-safe CLI agree", function() {
  expect_true(file.exists(RELEASE), "The v0.5.1 release script is missing.")
  expect_true(!file.exists("SOP_GEO_expression_pipeline_v0.5.1-dev.R"),
              "The development candidate remains as a second entry point.")
  release_lines <- readLines(RELEASE, warn = FALSE)
  expect_identical(length(release_lines), RELEASE_LINES,
                   "The v0.5.1 release line count changed.")
  expect_identical(sha256_file(RELEASE), RELEASE_SHA,
                   "The v0.5.1 release SHA-256 changed.")
  expect_true(nzchar(DEVELOPMENT_CANDIDATE_SHA),
              "The development candidate SHA-256 record is missing.")
  expect_identical(api$PIPELINE_VERSION, RELEASE_VERSION,
                   "Historical v0.5.1 PIPELINE_VERSION changed.")
  expect_identical(
    paste0(api$PIPELINE_NAME, "_v", api$PIPELINE_VERSION, ".R"),
    "SOP-GEO-001_v0.5.1.R", "Self-archive filename identity changed."
  )
  expected_status <- paste0(
    "# Status: Internal Stable Production Release only when obtained from ",
    "the PI-approved annotated v0.5.1 tag"
  )
  expect_identical(sum(release_lines == expected_status), 1L,
                   "The conditional release-status header changed.")
  promotion_replacements <- list(
    c("# Version: 0.5.1", "# Version: 0.5.1-dev"),
    c(expected_status,
      paste0("# Status: Development candidate derived from the PI-approved ",
             "annotated v0.5.0 release")),
    c("#   1. Run: Rscript SOP_GEO_expression_pipeline_v0.5.1.R GSE31056",
      "#   1. Run: Rscript SOP_GEO_expression_pipeline_v0.5.1-dev.R GSE31056"),
    c("# COMMAND-LINE ENTRY -- v0.5.1",
      "# COMMAND-LINE ENTRY -- v0.5.1-dev"),
    c('PIPELINE_VERSION <- "0.5.1"',
      'PIPELINE_VERSION <- "0.5.1-dev"'),
    c('  "Usage: Rscript SOP_GEO_expression_pipeline_v0.5.1.R <GSE_ACCESSION>",',
      '  "Usage: Rscript SOP_GEO_expression_pipeline_v0.5.1-dev.R <GSE_ACCESSION>",'),
    c('  "       Rscript SOP_GEO_expression_pipeline_v0.5.1.R --help",',
      '  "       Rscript SOP_GEO_expression_pipeline_v0.5.1-dev.R --help",'),
    c('  "       Rscript SOP_GEO_expression_pipeline_v0.5.1.R --version",',
      '  "       Rscript SOP_GEO_expression_pipeline_v0.5.1-dev.R --version",')
  )
  reconstructed_candidate <- release_lines
  for (replacement in promotion_replacements) {
    hit <- which(reconstructed_candidate == replacement[[1L]])
    expect_identical(length(hit), 1L,
                     paste0("Promotion identity line count changed: ",
                            replacement[[1L]]))
    reconstructed_candidate[[hit]] <- replacement[[2L]]
  }
  expect_identical(
    sha256_text(paste0(paste(reconstructed_candidate, collapse = "\n"), "\n")),
    DEVELOPMENT_CANDIDATE_SHA,
    "Reversing the eight release-identity lines does not recover the candidate."
  )
  calls <- 0L
  runner <- function(...) {
    calls <<- calls + 1L
    stop("CLI_RUNNER_CALLED")
  }
  version_output <- capture.output(status_version <- api$cli_entry(
    "--version", runner = runner
  ))
  help_output <- capture.output(status_help <- api$cli_entry(
    "--help", runner = runner
  ))
  invalid_messages <- capture.output(
    status_invalid <- api$cli_entry("GSEbad", runner = runner), type = "message"
  )
  expect_identical(status_version, 0L, "Release --version status changed.")
  expect_identical(version_output, "SOP-GEO-001 0.5.1",
                   "Release --version identity changed.")
  expect_true(any(grepl("SOP_GEO_expression_pipeline_v0.5.1.R", help_output,
                        fixed = TRUE)), "Release help names the wrong script.")
  expect_identical(status_help, 0L, "Release --help status changed.")
  expect_identical(status_invalid, 2L, "Release invalid-argument status changed.")
  expect_identical(calls, 0L, "A non-run release CLI action called the runner.")
  process_help <- run_release_cli("--help")
  process_version <- run_release_cli("--version")
  expect_identical(process_help$status, 0L, "Rscript --help status changed.")
  expect_identical(
    process_help$stdout, paste0(paste(api$CLI_USAGE, collapse = "\n"), "\n"),
    "Rscript --help output changed."
  )
  expect_identical(process_help$stderr, "", "Rscript --help wrote stderr.")
  expect_identical(process_help$work_files, character(),
                   "Rscript --help created files or directories.")
  expect_identical(process_version$status, 0L,
                   "Rscript --version status changed.")
  expect_identical(process_version$stdout, "SOP-GEO-001 0.5.1\n",
                   "Rscript --version output changed.")
  expect_identical(process_version$stderr, "",
                   "Rscript --version wrote stderr.")
  expect_identical(process_version$work_files, character(),
                   "Rscript --version created files or directories.")
  invisible(invalid_messages)
})

run_test("v0.5.1 tag-tree governance documents are version-consistent", function() {
  core_documents <- c(
    "AGENTS.md", "CHANGELOG.md", "README.md", "docs/project_context.md",
    "docs/scientific_contracts.md", "tests/README.md"
  )
  read_tagged_text <- function(path) {
    output <- git_command(c(
      "show", paste0(RELEASE_TAG, ":", path)
    ))$output
    paste0(paste(output, collapse = "\n"), "\n")
  }
  document_text <- vapply(
    core_documents, read_tagged_text, character(1)
  )
  expect_true(all(grepl("0.5.1", document_text, fixed = TRUE)),
              "A tagged release governance document does not name v0.5.1.")
  expect_true(all(!grepl("0.5.1-dev", document_text, fixed = TRUE)),
              "A tagged release governance document retains development identity.")
  cli_documents <- c("README.md", "docs/project_context.md", "tests/README.md")
  expect_true(all(vapply(
    cli_documents,
    function(path) grepl(
      "SOP_GEO_expression_pipeline_v0.5.1.R",
      read_tagged_text(path),
      fixed = TRUE
    ),
    logical(1)
  )), "A tagged CLI governance document names the wrong release file.")
})

run_test("annotated v0.5.1 tag object, commit and script identity remain pinned", function() {
  tag_object <- git_command(c(
    "rev-parse", paste0("refs/tags/", RELEASE_TAG)
  ))$output
  expect_identical(
    tag_object, RELEASE_TAG_OBJECT,
    "The annotated v0.5.1 tag object changed."
  )
  tag_type <- git_command(c("cat-file", "-t", RELEASE_TAG_OBJECT))$output
  expect_identical(tag_type, "tag", "v0.5.1 is not an annotated tag.")
  tag_commit <- git_command(c(
    "rev-parse", paste0(RELEASE_TAG, "^{}")
  ))$output
  expect_identical(
    tag_commit, RELEASE_PEELED_COMMIT,
    "The v0.5.1 peeled commit changed."
  )
  payload <- git_command(c("cat-file", "-p", paste0("refs/tags/", RELEASE_TAG)))$output
  separator <- match("", payload)
  expect_true(!is.na(separator), "Annotated tag payload has no message separator.")
  message <- paste(payload[seq.int(separator + 1L, length(payload))], collapse = "\n")
  expect_identical(message, RELEASE_TAG_MESSAGE,
                   "Annotated v0.5.1 tag message changed.")
  tag_blob <- git_command(c("rev-parse", paste0(RELEASE_TAG, ":", RELEASE)))$output
  worktree_blob <- git_command(c("hash-object", RELEASE))$output
  expect_identical(tag_blob, worktree_blob,
                   "Tagged release script differs from the tested worktree.")
  tagged_script_path <- tempfile(
    "sop_geo_v051_tag_tree_", fileext = ".R"
  )
  on.exit(unlink(tagged_script_path, force = TRUE), add = TRUE)
  show_status <- suppressWarnings(system2(
    "git", c("show", shQuote(paste0(RELEASE_TAG, ":", RELEASE))),
    stdout = tagged_script_path
  ))
  expect_identical(
    as.integer(show_status), 0L,
    "Could not read the v0.5.1 tag-tree script."
  )
  expect_identical(
    length(readLines(tagged_script_path, warn = FALSE)), RELEASE_LINES,
    "The v0.5.1 tag-tree script line count changed."
  )
  expect_identical(
    sha256_file(tagged_script_path), RELEASE_SHA,
    "The v0.5.1 tag-tree script SHA-256 changed."
  )
  tagged_version <- git_command(c("show", paste0(RELEASE_TAG, ":VERSION")))$output
  expect_identical(tagged_version, RELEASE_VERSION,
                   "Tagged VERSION does not match v0.5.1.")
})

run_test("formal and frozen identities remain unchanged", function() {
  expect_identical(sha256_file(FORMAL), FORMAL_SHA, "Formal v0.5.0 changed.")
  expect_identical(sha256_file(FROZEN), FROZEN_SHA, "Frozen v0.4.15 changed.")
})

run_test("SOFT parser accepts one exact Series and ignores post-SAMPLE membership", function() {
  lines <- soft_fixture(post_sample_membership = "GSM777777")
  result <- api$parse_series_soft_membership(lines, "GSE900001")
  expect_true(result$valid, result$detail)
  expect_identical(result$roster, gsm34, "Authoritative roster changed.")
  streamed <- api$read_series_soft_membership(
    "synthetic.soft", "GSE900001",
    connection_factory_fn = function(path) textConnection(lines),
    read_lines_fn = readLines, chunk_size = 2L
  )
  expect_identical(streamed$roster, gsm34,
                   "Streaming SOFT reader changed the authoritative roster.")
})

run_test("SOFT parser rejects empty, duplicate, unparseable and wrong-Series rosters", function() {
  empty <- api$parse_series_soft_membership(
    c("^SERIES = GSE900001", "^SAMPLE = GSM1"), "GSE900001"
  )
  duplicate <- api$parse_series_soft_membership(
    soft_fixture(roster = c(gsm34, gsm34[[1L]])), "GSE900001"
  )
  unparseable <- api$parse_series_soft_membership(
    soft_fixture(roster = c(gsm34[-34L], "sample34")), "GSE900001"
  )
  wrong <- api$parse_series_soft_membership(
    soft_fixture(gse = "GSE900002"), "GSE900001"
  )
  multiple <- api$parse_series_soft_membership(
    soft_fixture(extra_series = "^SERIES = GSE900001"), "GSE900001"
  )
  expect_true(all(!vapply(list(empty, duplicate, unparseable, wrong, multiple),
                          `[[`, logical(1), "valid")),
              "An invalid SOFT roster was accepted.")
  failure_report <- api$build_expected_sample_coverage_report(
    api$build_series_membership_failure_audit(unparseable)
  )
  offending <- failure_report[
    failure_report$category == "unparseable_expected" &
      !is.na(failure_report$category), , drop = FALSE
  ]
  expect_identical(offending$raw_value, "sample34",
                   "Invalid Series membership occurrence was not retained.")
})

run_test("multiple GSEMatrix metadata layouts are cross-check only", function() {
  metadata_a <- data.frame(title = paste0("a", seq_len(17L)),
                           stringsAsFactors = FALSE)
  rownames(metadata_a) <- gsm34[1:17]
  metadata_b <- data.frame(
    unrelated = seq_len(17L), geo_accession = gsm34[18:34],
    stringsAsFactors = FALSE
  )
  result <- api$extract_gsematrix_gsm_set(list(metadata_a, metadata_b))
  expect_identical(result$canonical, sort(gsm34),
                   "Cross-check union did not cover both metadata layouts.")
  expected <- expected_fixture()
  matrix31 <- api$extract_gsematrix_gsm_set(list(
    data.frame(geo_accession = gsm34[1:31], stringsAsFactors = FALSE)
  ))
  expect_identical(length(expected$canonical), 34L,
                   "SOFT expected roster was replaced by GSEMatrix metadata.")
  expect_identical(length(matrix31$canonical), 31L,
                   "Synthetic GSEMatrix cross-check size is wrong.")
  unexpected <- api$extract_gsematrix_gsm_set(list(
    data.frame(geo_accession = c(gsm34, "GSM999998"), stringsAsFactors = FALSE)
  ))
  report <- api$build_gsematrix_roster_crosscheck_report(expected, unexpected)
  expect_true(any(report$unexpected_in_crosscheck == "GSM999998", na.rm = TRUE),
              "Unexpected GSEMatrix GSM was not recorded as cross-check evidence.")
  expect_identical(expected$canonical, sort(gsm34),
                   "Cross-check unexpectedly changed authoritative membership.")
})

run_test("strict standardized header accepts only GeneID-position plus GSM columns", function() {
  good <- api$parse_ncbi_standardized_count_header(
    paste(c("GeneID", gsm34), collapse = "\t")
  )
  annotation <- api$parse_ncbi_standardized_count_header(
    paste(c("GeneID", "gene_symbol", gsm34), collapse = "\t")
  )
  consecutive <- api$parse_ncbi_standardized_count_header(
    paste0("GeneID\t", gsm34[[1L]], "\t\t", gsm34[[2L]])
  )
  trailing <- api$parse_ncbi_standardized_count_header(
    paste0("GeneID\t", paste(gsm34, collapse = "\t"), "\t")
  )
  duplicate <- api$parse_ncbi_standardized_count_header(
    paste(c("GeneID", gsm34, gsm34[[1L]]), collapse = "\t")
  )
  empty_gene_id <- api$parse_ncbi_standardized_count_header(
    paste(c("", gsm34), collapse = "\t")
  )
  expect_true(good$valid, good$detail)
  expect_identical(good$gene_id_column, "GeneID", "Gene-ID header not preserved.")
  expect_true(all(!vapply(list(
    annotation, consecutive, trailing, duplicate, empty_gene_id
  ),
                          `[[`, logical(1), "valid")),
              "A forbidden post-gene-ID header field was accepted.")
  expect_identical(consecutive$observed$occurrences$raw_value[[2L]], "",
                   "Consecutive tab did not preserve the empty occurrence.")
  expect_identical(tail(trailing$observed$occurrences$raw_value, 1L), "",
                   "Trailing tab did not preserve the empty occurrence.")
})

run_test("34 expected and 34 observed pass independent coverage", function() {
  result <- run_gate()
  expect_identical(result$outcome, "available", "Complete coverage did not pass.")
  expect_identical(length(result$coverage_audits), 2L, "Both gates were not run.")
  expect_true(all(vapply(result$coverage_audits, `[[`, logical(1), "valid")),
              "One complete coverage gate was invalid.")
})

run_test("34 expected and 31 observed fail Gate 1 with exact missing GSMs", function() {
  counters <- new.env(parent = emptyenv()); counters$retrieve <- 0L
  result <- run_gate(header_samples = gsm34[1:31], counters = counters)
  expect_identical(result$outcome, "rejected",
                   "Coverage-only Gate 1 rejection did not remain fallback eligible.")
  expect_identical(result$status,
                   "rejected_incomplete_authoritative_coverage",
                   "Gate 1 mismatch status changed.")
  expect_identical(counters$retrieve, 0L, "Retrieval ran after Gate 1 failure.")
  summary <- result$coverage_audits[[1L]]$summary
  expect_identical(summary$n_expected, 34L, "Expected occurrence count changed.")
  expect_identical(summary$n_observed, 31L, "Observed occurrence count changed.")
  expect_identical(summary$missing_gsm, paste(gsm34[32:34], collapse = ";"),
                   "Missing GSM list is not exact and stable.")
  report <- api$build_expected_sample_coverage_report(
    result$coverage_audits[[1L]]
  )
  missing_rows <- report[
    !is.na(report$category) & report$category == "missing_from_source",
    , drop = FALSE
  ]
  expect_identical(missing_rows$canonical_gsm, gsm34[32:34],
                   "Rejected Gate 1 evidence omitted the missing GSM occurrences.")
})

run_test("unexpected, duplicate and unparseable observed GSMs fail", function() {
  cases <- list(
    c(gsm34[-34L], "GSM999998"),
    c(gsm34, gsm34[[1L]]),
    c(gsm34[-34L], "sample34")
  )
  results <- lapply(cases, function(x) run_gate(header_samples = x))
  expect_true(all(vapply(results, function(x) identical(x$outcome, "blocked"),
                         logical(1))), "An invalid observed header passed.")
})

run_test("duplicate and unparseable expected occurrences fail audit", function() {
  expected_duplicate <- list(
    role = "expected", source = "synthetic",
    occurrences = api$make_gsm_occurrences(
      c(gsm34, gsm34[[1L]]), "synthetic", "expected"
    ), canonical = sort(gsm34)
  )
  expected_bad <- list(
    role = "expected", source = "synthetic",
    occurrences = api$make_gsm_occurrences(
      c(gsm34[-34L], "bad"), "synthetic", "expected"
    ), canonical = sort(gsm34[-34L])
  )
  observed <- api$extract_observed_gsm_set(gsm34, "gate1")
  audit_duplicate <- api$audit_expected_sample_coverage(
    expected_duplicate, observed, "gate1"
  )
  audit_bad <- api$audit_expected_sample_coverage(expected_bad, observed, "gate1")
  expect_true(!audit_duplicate$valid && !audit_bad$valid,
              "Invalid expected membership passed coverage.")
  expect_identical(audit_duplicate$summary$n_duplicate_expected, 1L,
                   "Duplicate expected unique-ID count changed.")
  expect_identical(audit_bad$summary$n_unparseable_expected, 1L,
                   "Unparseable expected occurrence count changed.")
})

run_test("same set in different order passes with deterministic report", function() {
  expected <- expected_fixture()
  observed <- api$extract_observed_gsm_set(rev(gsm34), "gate1")
  audit <- api$audit_expected_sample_coverage(expected, observed, "gate1")
  report_a <- api$build_expected_sample_coverage_report(audit)
  report_b <- api$build_expected_sample_coverage_report(audit)
  expect_true(audit$valid, "Order-only difference failed coverage.")
  expect_identical(audit$matched, sort(gsm34), "Matched mapping is not stable.")
  expect_identical(report_a, report_b, "Coverage report is not deterministic.")
})

run_test("summary counts use occurrence, unique-set and unique-duplicate definitions", function() {
  expected <- list(
    role = "expected", source = "synthetic",
    occurrences = api$make_gsm_occurrences(
      c("GSM1", "GSM1", "GSM2", "bad"), "synthetic", "expected"
    ), canonical = c("GSM1", "GSM2")
  )
  observed <- api$extract_observed_gsm_set(
    c("GSM1", "GSM3", "GSM3", "oops"), "gate1"
  )
  summary <- api$audit_expected_sample_coverage(expected, observed, "gate1")$summary
  expected_values <- list(
    n_expected = 4L, n_observed = 4L, n_matched = 1L, n_missing = 1L,
    n_unexpected = 1L, n_duplicate_expected = 1L,
    n_duplicate_observed = 1L, n_unparseable_expected = 1L,
    n_unparseable_observed = 1L, missing_gsm = "GSM2",
    unexpected_gsm = "GSM3", duplicate_expected_gsm = "GSM1",
    duplicate_observed_gsm = "GSM3"
  )
  for (name in names(expected_values)) {
    expect_identical(summary[[name]], expected_values[[name]],
                     paste0("Summary field changed: ", name))
  }
})

run_test("31/34 Gate 1 rejection skips retrieval and continues to route 2", function() {
  counters <- new.env(parent = emptyenv())
  counters$retrieve <- counters$accept <- counters$supplementary <-
    counters$series_matrix <- counters$blocked <- 0L
  result <- run_gate(header_samples = gsm34[1:31], counters = counters)
  dispatched <- api$dispatch_rnaseq_source_routes(
    result,
    accept_ncbi_fn = function(x) { counters$accept <- counters$accept + 1L; x },
    supplementary_route_fn = function() {
      counters$supplementary <- counters$supplementary + 1L
      api$make_route_result(
        "selected", "accepted", selected = TRUE,
        source = "validated_supplementary_table"
      )
    },
    series_matrix_route_fn = function() {
      counters$series_matrix <- counters$series_matrix + 1L
      api$make_route_result("selected", "unexpected", selected = TRUE)
    },
    blocked_failure_fn = function(x) counters$blocked <- counters$blocked + 1L
  )
  expect_identical(dispatched$outcome, "selected",
                   "Fallback route did not return the selected author matrix.")
  expect_identical(dispatched$source, "validated_supplementary_table",
                   "Fallback selected the wrong source.")
  observed <- unlist(as.list(counters), use.names = TRUE)
  expected_counts <- c(retrieve = 0L, accept = 0L, supplementary = 1L,
                       series_matrix = 0L, blocked = 0L)
  expect_identical(observed[names(expected_counts)], expected_counts,
                   "Gate 1 callback counters are wrong.")
  callback_totals <<- callback_totals + expected_counts
})

run_test("complete Series SOFT metadata independently validates the unique 34-column author matrix", function() {
  expected_occurrences <- api$make_gsm_occurrences(
    gse186775_gsm, "Series_SOFT_header", "expected"
  )
  expected <- list(
    role = "expected", source = "Series_SOFT_header",
    occurrences = expected_occurrences,
    canonical = sort(gse186775_gsm)
  )
  soft_objects <- setNames(lapply(seq_along(gse186775_gsm), function(i) {
    list(
      geo_accession = gse186775_gsm[[i]],
      title = paste0("patient-", ceiling(i / 2), if (i %% 2L) " tumor" else " NAT"),
      source_name_ch1 = "Oral cavity",
      description = gse186775_aliases_by_roster[[i]]
    )
  }), gse186775_gsm)
  metadata_result <- api$read_series_soft_sample_metadata(
    "synthetic_GSE186775.soft.gz", expected,
    get_geo_fn = function(filename) soft_objects,
    gsm_list_fn = function(x) x,
    meta_fn = function(x) x
  )
  metadata <- metadata_result$metadata
  expect_identical(nrow(metadata), 34L,
                   "Complete Series SOFT metadata did not retain 34 samples.")
  expect_true(metadata_result$coverage_audit$valid,
              "Series SOFT metadata coverage did not pass.")
  expect_identical(metadata$description, gse186775_aliases_by_roster,
                   "Series SOFT author aliases changed.")

  fixture_root <- tempfile("sop_geo_phase0c_GSE186775_author_")
  dir.create(fixture_root)
  on.exit(unlink(fixture_root, recursive = TRUE, force = TRUE), add = TRUE)
  write_author_fixture <- function(path, expression_columns) {
    table <- data.frame(
      gene_ID = seq_len(20L),
      Symbol = paste0("GENE", seq_len(20L)),
      description = paste0("synthetic gene ", seq_len(20L)),
      stringsAsFactors = FALSE, check.names = FALSE
    )
    for (i in seq_along(expression_columns)) {
      table[[expression_columns[[i]]]] <-
        as.integer(seq_len(20L) * 100L + i)
    }
    write_tsv_base(table, path)
  }
  complete_path <- file.path(
    fixture_root, "GSE186775_Raw_gene_count_with_symbol.txt"
  )
  write_author_fixture(complete_path, gse186775_expression_columns)
  complete <- science_api$validate_supplementary_candidate(
    complete_path, metadata,
    authoritative_text = paste(
      "Supplementary_files_format_and_content:",
      "Matrix table with raw gene counts for every gene and every sample."
    )
  )
  expect_true(complete$valid,
              paste0("Complete author fixture was rejected: ", complete$report$reason))
  expect_identical(complete$report$n_samples, 34L,
                   "Validated author fixture did not retain 34 columns.")
  expect_identical(complete$report$expression_scale, "rnaseq_raw_counts",
                   "Author fixture scale was not raw counts.")
  expect_identical(complete$report$scale_confidence, "high",
                   "Author fixture raw-count evidence was not high confidence.")
  unlabeled_scale <- science_api$classify_expression_scale(
    complete$parsed$expr, context_text = "unlabeled_matrix.tsv",
    authoritative_text = "", source_type = "supplementary_candidate",
    technology = "rnaseq"
  )
  expect_identical(unlabeled_scale$confidence, "low",
                   "An unlabeled integer matrix gained unsupported scale confidence.")
  mapping <- science_api$build_sample_mapping(
    colnames(complete$parsed$expr), metadata
  )
  expect_true(science_api$validate_sample_bijection(mapping, metadata)$valid,
              "Author expression and Series SOFT metadata are not bijective.")
  expect_identical(attr(mapping, "metadata_field_used"), "description",
                   "Author aliases were not mapped through SOFT description.")
  coverage <- api$audit_mapped_expected_sample_coverage(
    expected, mapping, "route2_supplementary_matrix"
  )
  expect_true(coverage$valid, "Complete author coverage audit failed.")
  expect_identical(
    unname(unlist(coverage$summary[c(
      "n_expected", "n_observed", "n_matched", "n_missing",
      "n_unexpected", "n_duplicate_observed", "n_unparseable_observed"
    )])),
    c(34L, 34L, 34L, 0L, 0L, 0L, 0L),
    "Complete author coverage counts changed."
  )

  incomplete_path <- file.path(
    fixture_root, "GSE186775_incomplete_Raw_gene_count.txt"
  )
  write_author_fixture(
    incomplete_path, gse186775_expression_columns[-34L]
  )
  incomplete <- science_api$validate_supplementary_candidate(
    incomplete_path, metadata,
    authoritative_text = "Matrix table with raw gene counts for every sample."
  )
  expect_true(!incomplete$valid,
              "An incomplete 33-column author matrix was accepted.")
  incomplete_mapping_audit <- api$audit_mapped_expected_sample_coverage(
    expected, mapping[-34L, , drop = FALSE],
    "route2_supplementary_matrix"
  )
  expect_identical(incomplete_mapping_audit$summary$n_missing, 1L,
                   "Incomplete author coverage did not record one missing GSM.")
  expect_identical(incomplete_mapping_audit$summary$missing_gsm,
                   gse186775_gsm[[34L]],
                   "Incomplete author coverage recorded the wrong missing GSM.")

  ambiguous_metadata <- metadata
  ambiguous_metadata$description[[34L]] <- ambiguous_metadata$description[[33L]]
  ambiguous_identity <- science_api$validate_supplementary_candidate(
    complete_path, ambiguous_metadata,
    authoritative_text = "Matrix table with raw gene counts for every sample."
  )
  expect_true(!ambiguous_identity$valid,
              "Ambiguous Series SOFT description identities were accepted.")

  accepted_selection <- api$select_unique_validated_supplementary(list(
    complete = complete, incomplete = incomplete
  ))
  ambiguous_selection <- api$select_unique_validated_supplementary(list(
    complete_a = complete, complete_b = complete
  ))
  rejected_selection <- api$select_unique_validated_supplementary(list(
    incomplete = incomplete, ambiguous_identity = ambiguous_identity
  ))
  expect_identical(accepted_selection$status, "accepted",
                   "One unique valid author matrix was not selected.")
  expect_identical(accepted_selection$selected_candidate, "complete",
                   "The wrong unique author matrix was selected.")
  expect_identical(ambiguous_selection$status, "ambiguous",
                   "Multiple valid author matrices were auto-selected.")
  expect_identical(rejected_selection$status, "validation_failed",
                   "All-invalid author matrices did not remain rejected.")
})

run_test("coverage probe failure blocks every downstream callback", function() {
  counters <- new.env(parent = emptyenv())
  counters$retrieve <- counters$accept <- counters$supplementary <-
    counters$series_matrix <- counters$blocked <- 0L
  result <- run_gate(counters = counters, header_error = "HEADER_PROBE_SENTINEL")
  api$dispatch_rnaseq_source_routes(
    result,
    accept_ncbi_fn = function(x) { counters$accept <- counters$accept + 1L; x },
    supplementary_route_fn = function() {
      counters$supplementary <- counters$supplementary + 1L; NULL
    },
    series_matrix_route_fn = function() {
      counters$series_matrix <- counters$series_matrix + 1L; NULL
    },
    blocked_failure_fn = function(x) counters$blocked <- counters$blocked + 1L
  )
  expect_identical(result$status, "coverage_probe_failed",
                   "Probe failure status changed.")
  expected_counts <- c(retrieve = 0L, accept = 0L, supplementary = 0L,
                       series_matrix = 0L, blocked = 1L)
  observed <- unlist(as.list(counters), use.names = TRUE)
  expect_identical(observed[names(expected_counts)], expected_counts,
                   "Probe-failure callback counters are wrong.")
  callback_totals <<- callback_totals + expected_counts
})

run_test("Gate 2 cropped 31/31 object fails against independent 34 roster", function() {
  counters <- new.env(parent = emptyenv())
  counters$retrieve <- counters$accept <- counters$supplementary <-
    counters$series_matrix <- counters$blocked <- 0L
  result <- run_gate(retrieved_samples = gsm34[1:31], counters = counters)
  api$dispatch_rnaseq_source_routes(
    result,
    accept_ncbi_fn = function(x) { counters$accept <- counters$accept + 1L; x },
    supplementary_route_fn = function() {
      counters$supplementary <- counters$supplementary + 1L; NULL
    },
    series_matrix_route_fn = function() {
      counters$series_matrix <- counters$series_matrix + 1L; NULL
    },
    blocked_failure_fn = function(x) counters$blocked <- counters$blocked + 1L
  )
  expect_identical(result$outcome, "blocked", "Cropped object was accepted.")
  expect_identical(result$status, "gate_sample_set_mismatch",
                   "Gate 1/Gate 2 mismatch status changed.")
  expected_counts <- c(retrieve = 1L, accept = 0L, supplementary = 0L,
                       series_matrix = 0L, blocked = 1L)
  observed <- unlist(as.list(counters), use.names = TRUE)
  expect_identical(observed[names(expected_counts)], expected_counts,
                   "Gate 2 callback counters are wrong.")
  expect_identical(result$ncbi_payload$metadata,
                   payload_fixture(gsm34[1:31])$metadata,
                   "Synthetic cropped colData was not internally self-consistent.")
  callback_totals <<- callback_totals + expected_counts
})

run_test("successful gates retain ncbi_payload metadata and block lower routes", function() {
  counters <- new.env(parent = emptyenv())
  counters$retrieve <- counters$accept <- counters$supplementary <-
    counters$series_matrix <- counters$blocked <- 0L
  ncbi_metadata <- data.frame(title = paste0("ncbi", seq_along(gsm34)),
                              stringsAsFactors = FALSE)
  rownames(ncbi_metadata) <- gsm34
  result <- run_gate(counters = counters, metadata = ncbi_metadata)
  selected <- api$dispatch_rnaseq_source_routes(
    result,
    accept_ncbi_fn = function(x) {
      counters$accept <- counters$accept + 1L
      api$make_route_result(
        "selected", "accepted", selected = TRUE,
        sample_metadata = x$ncbi_payload$metadata
      )
    },
    supplementary_route_fn = function() {
      counters$supplementary <- counters$supplementary + 1L; NULL
    },
    series_matrix_route_fn = function() {
      counters$series_matrix <- counters$series_matrix + 1L; NULL
    },
    blocked_failure_fn = function(x) counters$blocked <- counters$blocked + 1L
  )
  expect_true(identical(selected$sample_metadata, ncbi_metadata),
              "Final NCBI metadata was replaced by independent roster metadata.")
  expected_counts <- c(retrieve = 1L, accept = 1L, supplementary = 0L,
                       series_matrix = 0L, blocked = 0L)
  observed <- unlist(as.list(counters), use.names = TRUE)
  expect_identical(observed[names(expected_counts)], expected_counts,
                   "Successful-route callback counters are wrong.")
  callback_totals <<- callback_totals + expected_counts
})

run_test("canonical initial run manifest records running identity", function() {
  root <- tempfile("sop_geo_phase0c_initial_manifest_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  manifest_path <- file.path(root, "GSE900001_run_manifest.tsv")
  started_at <- as.POSIXct("2026-07-21 00:00:00", tz = "UTC")
  written <- api$write_initial_run_manifest(
    "SOP-GEO-001", "0.5.1", "GSE900001", "synthetic_run",
    started_at, "/synthetic/staging/GSE900001_synthetic_run",
    "/synthetic/final/GSE900001", manifest_path,
    write_tsv_fn = write_tsv_base
  )
  observed <- utils::read.delim(
    manifest_path, stringsAsFactors = FALSE, check.names = FALSE,
    colClasses = "character"
  )
  expected_fields <- c(
    "pipeline_name", "pipeline_version", "gse_id", "run_id",
    "run_started_at", "run_completed_at", "run_status",
    "execution_staging_directory", "intended_final_directory"
  )
  expect_identical(colnames(observed), c("field", "value"),
                   "Initial run manifest schema changed.")
  expect_identical(observed$field, expected_fields,
                   "Initial run manifest fields changed.")
  expect_identical(observed, written,
                   "Initial run manifest write changed its values.")
  expect_identical(observed$value[observed$field == "run_status"], "RUNNING",
                   "Initial run status is not RUNNING.")
  expect_identical(
    observed$value[observed$field == "run_completed_at"], "Not completed",
    "Initial completion state is not provisional."
  )
})

run_test("retained failure executes production coordination from empty staging", function() {
  root <- tempfile("sop_geo_phase0c_retained_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  staging_root <- file.path(root, "staging")
  failed_root <- file.path(root, "failed")
  dir.create(staging_root)
  dir.create(failed_root)
  expect_identical(list.files(staging_root), character(),
                   "Synthetic staging root was not empty.")
  retained_counters <- new.env(parent = emptyenv())
  retained_counters$retrieve <- retained_counters$supplementary <-
    retained_counters$series_matrix <- retained_counters$blocked <-
    retained_counters$close <- 0L
  original_main <- api$main
  on.exit(assign("main", original_main, envir = api), add = TRUE)
  assign("main", function(gse_id, run_context = NULL) {
    run_id <- "synthetic_run"
    run_started_at <- as.POSIXct("2026-07-21 00:00:00", tz = "UTC")
    project_dir <- file.path(staging_root, paste0(gse_id, "_", run_id))
    failed_dir <- file.path(failed_root, paste0(gse_id, "_", run_id))
    final_project_dir <- file.path(root, "final", gse_id)
    reports <- file.path(project_dir, "07_reports")
    manifest <- file.path(project_dir, "09_manifest")
    dir.create(reports, recursive = TRUE)
    dir.create(manifest, recursive = TRUE)
    paths <- list(
      running = file.path(project_dir, "RUNNING"),
      success = file.path(project_dir, "SUCCESS"),
      failed = file.path(project_dir, "FAILED"),
      file_checksums = file.path(manifest, paste0(gse_id, "_file_checksums.tsv")),
      failure_manifest = file.path(manifest, paste0(gse_id, "_failure_manifest.tsv")),
      run_manifest = file.path(manifest, paste0(gse_id, "_run_manifest.tsv")),
      package_versions = file.path(manifest, paste0(gse_id, "_package_versions.tsv")),
      geoquery_api_capabilities = file.path(manifest, paste0(gse_id, "_GEOquery_API_capabilities.tsv")),
      rnaseq_advisory = file.path(manifest, paste0(gse_id, "_RNAseq_advisory.tsv")),
      early_session_info = file.path(manifest, paste0(gse_id, "_early_sessionInfo.txt")),
      ncbi_expected_sample_coverage = file.path(reports, paste0(gse_id, "_NCBI_expected_sample_coverage.tsv")),
      source_decision = file.path(reports, paste0(gse_id, "_source_decision.tsv"))
    )
    writeLines("status: RUNNING", paths$running)
    api$write_initial_run_manifest(
      "SOP-GEO-001", "0.5.1", gse_id, run_id, run_started_at,
      normalizePath(project_dir, winslash = "/", mustWork = FALSE),
      normalizePath(final_project_dir, winslash = "/", mustWork = FALSE),
      paths$run_manifest, write_tsv_fn = write_tsv_base
    )
    context <- new.env(parent = emptyenv())
    context$pipeline_name <- "SOP-GEO-001"
    context$pipeline_version <- "0.5.1"
    context$gse_id <- gse_id
    context$run_id <- run_id
    context$run_started_at <- run_started_at
    context$project_dir <- project_dir
    context$final_project_dir <- final_project_dir
    context$failed_dir <- failed_dir
    context$preserve_failed_runs <- TRUE
    context$run_context <- run_context
    context$evidence_paths <- paths
    context$run_success <- FALSE
    context$failure_finalized <- FALSE
    context$failure_log_fn <- function() invisible(NULL)
    if (!is.null(run_context)) {
      run_context$work_dir <- project_dir
      run_context$failed_dir <- NULL
    }
    close_fn <- function() {
      retained_counters$close <- retained_counters$close + 1L
      invisible(TRUE)
    }
    on.exit(api$finalize_failed_run(
      context, close_fn,
      now_fn = function() as.POSIXct("2026-07-21 01:00:00", tz = "UTC")
    ), add = TRUE)
    api$write_rnaseq_early_provenance(
      list(
        package_versions = data.frame(package = "synthetic", version = "1"),
        api_capabilities = data.frame(api = "getGEOfile", available = TRUE),
        advisory = data.frame(field = "advisory", value = "FALSE"),
        early_session_info = "synthetic sessionInfo"
      ), paths, write_tsv_base,
      function(x, path) writeLines(x, path, useBytes = TRUE)
    )
    gate <- run_gate(
      counters = retained_counters, header_error = "SYNTHETIC_PROBE_FAILURE"
    )
    routed <- api$dispatch_rnaseq_source_routes(
      gate,
      accept_ncbi_fn = function(x) fail("NCBI accept callback ran"),
      supplementary_route_fn = function() {
        retained_counters$supplementary <- retained_counters$supplementary + 1L
      },
      series_matrix_route_fn = function() {
        retained_counters$series_matrix <- retained_counters$series_matrix + 1L
      },
      blocked_failure_fn = function(x) {
        retained_counters$blocked <- retained_counters$blocked + 1L
        api$write_blocked_rnaseq_failure(
          x$status, x$detail, paths, x$coverage_audits, write_tsv_base,
          ncbi_available = TRUE, ncbi_attempted = TRUE,
          supplementary_available = TRUE, series_matrix_available = TRUE
        )
      }
    )
    stop(routed$detail)
  }, envir = api)

  condition <- tryCatch(api$execute_pipeline("GSE900001"), error = identity)
  expect_true(inherits(condition, "error"), "Synthetic failure did not propagate.")
  failed_dir <- file.path(failed_root, "GSE900001_synthetic_run")
  expect_true(dir.exists(failed_dir), "Staging was not moved to failed archive.")
  expect_identical(list.files(staging_root), character(),
                   "Staging contains a retained run after finalization.")
  expect_true(!file.exists(file.path(root, "final", "GSE900001")),
              "A final project was created for a failed synthetic run.")
  required <- c(
    "FAILED", "09_manifest/GSE900001_failure_manifest.tsv",
    "09_manifest/GSE900001_run_manifest.tsv",
    "09_manifest/GSE900001_package_versions.tsv",
    "09_manifest/GSE900001_GEOquery_API_capabilities.tsv",
    "09_manifest/GSE900001_RNAseq_advisory.tsv",
    "09_manifest/GSE900001_early_sessionInfo.txt",
    "07_reports/GSE900001_NCBI_expected_sample_coverage.tsv",
    "07_reports/GSE900001_source_decision.tsv"
  )
  expect_true(all(file.exists(file.path(failed_dir, required))),
              "Retained failure evidence is incomplete.")
  expect_true(!file.exists(file.path(failed_dir, "RUNNING")),
              "Retained failure still contains RUNNING.")
  expect_true(!file.exists(file.path(failed_dir, "SUCCESS")),
              "Retained failure contains SUCCESS.")
  decisions <- utils::read.delim(
    file.path(failed_dir, "07_reports/GSE900001_source_decision.tsv"),
    stringsAsFactors = FALSE, check.names = FALSE
  )
  expect_identical(nrow(decisions), 3L, "Blocked decision does not have three rows.")
  expect_identical(decisions$status,
                   c("coverage_probe_failed",
                     "blocked_by_higher_priority_failure",
                     "blocked_by_higher_priority_failure"),
                   "Blocked decision statuses changed.")
  expect_identical(decisions$attempted, c(TRUE, FALSE, FALSE),
                   "Blocked-route attempted flags changed.")
  failed_lines <- readLines(file.path(failed_dir, "FAILED"), warn = FALSE)
  failure_manifest_lines <- readLines(
    file.path(failed_dir, "09_manifest/GSE900001_failure_manifest.tsv"),
    warn = FALSE
  )
  expect_true(any(grepl("error_message:", failed_lines, fixed = TRUE)),
              "FAILED lacks original error record.")
  expect_true(any(grepl("error_message\t", failure_manifest_lines)),
              "Failure manifest lacks original error record.")
  run_manifest <- utils::read.delim(
    file.path(failed_dir, "09_manifest/GSE900001_run_manifest.tsv"),
    stringsAsFactors = FALSE, check.names = FALSE, colClasses = "character"
  )
  failure_manifest <- utils::read.delim(
    file.path(failed_dir, "09_manifest/GSE900001_failure_manifest.tsv"),
    stringsAsFactors = FALSE, check.names = FALSE, colClasses = "character"
  )
  manifest_value <- function(x, field) {
    rows <- which(x$field == field)
    expect_identical(length(rows), 1L,
                     paste0("Manifest field count is not one: ", field))
    x$value[[rows]]
  }
  expect_identical(colnames(run_manifest), c("field", "value"),
                   "Canonical run manifest is not field/value schema.")
  expect_identical(manifest_value(run_manifest, "run_status"), "FAILED",
                   "Provisional run manifest was not corrected.")
  expect_identical(
    manifest_value(run_manifest, "run_completed_at"), "Not completed",
    "Failed run manifest records a completion time."
  )
  expect_identical(manifest_value(run_manifest, "pipeline_version"),
                   "0.5.1", "Run-manifest pipeline version changed.")
  expect_identical(manifest_value(run_manifest, "gse_id"), "GSE900001",
                   "Run-manifest GSE identity changed.")
  expect_identical(manifest_value(run_manifest, "run_id"), "synthetic_run",
                   "Run-manifest run ID changed.")
  expect_identical(manifest_value(failure_manifest, "status"), "FAILED",
                   "Failure manifest status changed.")
  expect_identical(
    manifest_value(failure_manifest, "retained_failure_directory"),
    normalizePath(failed_dir, winslash = "/", mustWork = FALSE),
    "Failure manifest retained path changed."
  )
  expect_identical(manifest_value(failure_manifest, "error_message"),
                   "SYNTHETIC_PROBE_FAILURE",
                   "Failure manifest original error changed.")
  retained_run_manifest_snapshot <<- run_manifest
  retained_failure_manifest_snapshot <<- failure_manifest
  expected_counts <- c(retrieve = 0L, supplementary = 0L,
                       series_matrix = 0L, blocked = 1L, close = 1L)
  observed <- unlist(as.list(retained_counters), use.names = TRUE)
  expect_identical(observed[names(expected_counts)], expected_counts,
                   "Retained-failure callback counters are wrong.")
  callback_totals[c("retrieve", "supplementary", "series_matrix", "blocked")] <<-
    callback_totals[c("retrieve", "supplementary", "series_matrix", "blocked")] +
    expected_counts[c("retrieve", "supplementary", "series_matrix", "blocked")]
})

is_assignment_to <- function(expression, name) {
  is.call(expression) && length(expression) == 3L &&
    identical(expression[[1L]], as.name("<-")) &&
    identical(expression[[2L]], as.name(name))
}
top_assignment <- function(parsed, name) {
  hits <- which(vapply(parsed, is_assignment_to, logical(1), name = name))
  if (length(hits) != 1L) fail("Expected one top assignment to ", name, ".")
  parsed[[hits]]
}
find_assignments_recursive <- function(expression, name) {
  hits <- list()
  visit <- function(x) {
    if (is_assignment_to(x, name)) hits[[length(hits) + 1L]] <<- x
    if (is.call(x) || is.expression(x) || is.pairlist(x)) {
      children <- as.list(x)
      for (i in seq_along(children)) {
        if (!identical(children[[i]], quote(expr = ))) visit(children[[i]])
      }
    }
  }
  visit(expression)
  hits
}
is_superassignment_to <- function(expression, name) {
  is.call(expression) && length(expression) == 3L &&
    identical(expression[[1L]], as.name("<<-")) &&
    identical(expression[[2L]], as.name(name))
}
find_superassignments_recursive <- function(expression, name) {
  hits <- list()
  visit <- function(x) {
    if (is_superassignment_to(x, name)) hits[[length(hits) + 1L]] <<- x
    if (is.call(x) || is.expression(x) || is.pairlist(x)) {
      children <- as.list(x)
      for (i in seq_along(children)) {
        if (!identical(children[[i]], quote(expr = ))) visit(children[[i]])
      }
    }
  }
  visit(expression)
  hits
}

run_test("unauthorized scientific helper ASTs remain identical to formal v0.5.0", function() {
  formal <- parse(file = FORMAL, keep.source = FALSE)
  release <- parse(file = RELEASE, keep.source = FALSE)
  formal_main <- top_assignment(formal, "main")
  release_main <- top_assignment(release, "main")
  protected <- c(
    "profile_matrix", "classify_study",
    "assess_quantile_linear_microarray", "extract_gsm_value_description",
    "rank_supplementary_files", "read_tabular_file",
    "audit_metadata_field_bijections",
    "build_sample_mapping", "validate_sample_bijection",
    "build_output_sample_labels", "parse_affymetrix_gene_assignment",
    "identify_expression_columns", "parse_expression_table",
    "download_supplementary_file", "validate_supplementary_candidate",
    "standardize_annotation", "fill_annotation_biomart", "choose_gene_key",
    "infer_feature_type", "collapse_expression", "write_expression",
    "create_log2_copy"
  )
  for (name in protected) {
    formal_hit <- find_assignments_recursive(formal_main, name)
    release_hit <- find_assignments_recursive(release_main, name)
    expect_identical(length(formal_hit), 1L,
                     paste0("Formal helper count changed: ", name))
    expect_identical(release_hit, formal_hit,
                     paste0("Unauthorized helper changed: ", name))
  }
})

run_test("production control plane has structured routes and one success state", function() {
  release <- parse(file = RELEASE, keep.source = FALSE)
  release_main <- top_assignment(release, "main")
  for (name in c(
    "accept_ncbi_route", "supplementary_route", "series_matrix_route"
  )) {
    callback <- find_assignments_recursive(release_main, name)
    expect_identical(length(callback), 1L,
                     paste0("Route callback count changed: ", name))
    expect_identical(find_assignments_recursive(callback[[1L]], "expr"), list(),
                     paste0(name, " assigns expr through closure state."))
    expect_identical(
      find_assignments_recursive(callback[[1L]], "sample_metadata"), list(),
      paste0(name, " assigns sample_metadata through closure state.")
    )
  }
  supplementary_callback <- find_assignments_recursive(
    release_main, "supplementary_route"
  )[[1L]]
  expect_identical(
    length(find_superassignments_recursive(
      supplementary_callback, "supplementary_metadata_field_audit_path"
    )),
    1L,
    "Route-2 metadata-field audit path is not published to final provenance."
  )
  lines <- readLines(RELEASE, warn = FALSE, encoding = "UTF-8")
  expect_identical(sum(grepl("^[[:space:]]*run_success[[:space:]]*<-", lines)),
                   0L, "A second run_success state source exists.")
  expect_identical(sum(grepl(
    "failure_context\\$run_success[[:space:]]*<-[[:space:]]*FALSE", lines
  )), 1L, "failure_context run_success is not initialized exactly once.")
  expect_identical(sum(grepl(
    "failure_context\\$run_success[[:space:]]*<-[[:space:]]*TRUE", lines
  )), 1L, "failure_context run_success is not completed exactly once.")
  expect_true(any(grepl(
    'gse_id, amount = "full", destdir = dirs$source', lines, fixed = TRUE
  )), "Production getGEOfile call does not request full Series SOFT.")
  initial_writer <- grep("^write_initial_run_manifest\\($", lines)
  success_writer <- grep(
    "^write_tsv\\(manifest, evidence_paths\\$run_manifest\\)$", lines
  )
  publication <- grep(
    "^published <- isTRUE\\(file.rename\\(project_dir, final_project_dir\\)\\)$",
    lines
  )
  expect_identical(length(initial_writer), 1L,
                   "Production initial run-manifest writer count changed.")
  expect_identical(length(success_writer), 1L,
                   "Production success run-manifest writer count changed.")
  expect_identical(length(publication), 1L,
                   "Atomic publication statement count changed.")
  expect_true(initial_writer < success_writer && success_writer < publication,
              "Canonical run-manifest lifecycle order changed.")
  success_manifest <- find_assignments_recursive(release_main, "manifest")
  expect_identical(length(success_manifest), 1L,
                   "Production success manifest assignment count changed.")
  success_manifest_text <- paste(deparse(success_manifest[[1L]]), collapse = " ")
  expect_true(grepl('"run_status"', success_manifest_text, fixed = TRUE) &&
                grepl('"SUCCESS"', success_manifest_text, fixed = TRUE),
              "Production success manifest no longer records SUCCESS.")
})

cat("\nCallback totals across blocking/selection tests:\n")
for (name in names(callback_totals)) {
  cat("  ", name, "=", callback_totals[[name]], "\n", sep = "")
}
cat("\nRetained-failure canonical run manifest snapshot:\n")
utils::write.table(
  retained_run_manifest_snapshot, file = stdout(), sep = "\t", quote = FALSE,
  row.names = FALSE, col.names = TRUE, na = ""
)
cat("\nRetained-failure independent failure manifest snapshot:\n")
utils::write.table(
  retained_failure_manifest_snapshot, file = stdout(), sep = "\t",
  quote = FALSE, row.names = FALSE, col.names = TRUE, na = ""
)
cat("\nTests run: ", tests_run, "; failures: ", failures, "\n", sep = "")
if (failures > 0L) quit(save = "no", status = 1L, runLast = FALSE)
cat("All Phase 0C offline RNA-seq coverage tests passed.\n")
