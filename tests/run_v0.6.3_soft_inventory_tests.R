#!/usr/bin/env Rscript

# Offline synthetic tests for Series SOFT supplementary discovery and merge.
# No test calls production main(), GEO/NCBI, or a Bioconductor API.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) != 1L) {
  stop("Could not resolve this test script from --file.", call. = FALSE)
}
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)

CANDIDATE <- "SOP_GEO_001_v0.6.3-dev.R"
FORMAL_V062 <- "SOP_GEO_001_v0.6.2.R"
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

candidate_abs <- normalizePath(CANDIDATE, mustWork = TRUE)
source_root <- tempfile("sop_geo_soft_inventory_source_")
dir.create(source_root)
on.exit(unlink(source_root, recursive = TRUE, force = TRUE), add = TRUE)
source_wd <- setwd(source_root)
api <- new.env(parent = globalenv())
source_messages <- character()
source_output <- capture.output(
  source_messages <- capture.output(
    sys.source(candidate_abs, envir = api), type = "message"
  ),
  type = "output"
)
setwd(source_wd)

soft_fixture <- function(urls = character(), accession = "GSE900001",
                         roster = sprintf("GSM%06d", seq_len(34L))) {
  c(
    paste0("^SERIES = ", accession),
    paste0("!Series_geo_accession = ", accession),
    paste0("!Series_sample_id = ", roster),
    paste0("!Series_supplementary_file = ", urls),
    "^SAMPLE = GSM999999",
    "!Sample_supplementary_file = ignored_after_first_sample.txt"
  )
}

soft_url <- function(file_name = "author_counts.tsv.gz",
                     accession = "GSE900001", scheme = "ftp") {
  paste0(
    scheme, "://ftp.ncbi.nlm.nih.gov/geo/series/",
    api$geo_series_stub(accession), "/", accession, "/suppl/", file_name
  )
}

soft_result <- function(urls = character(), accession = "GSE900001") {
  api$parse_series_soft_supplementary_inventory(
    soft_fixture(urls, accession), accession
  )
}

directory_result <- function(file_names = character(),
                             accession = "GSE900001") {
  api$retrieve_directory_supplementary_inventory(
    accession, listing_fn = function(url) file_names
  )
}

main_expressions <- as.list(body(api$main))[-1L]
science_api <- new.env(parent = environment(api$main))
extract_main_local <- function(name, expressions = main_expressions,
                               target = science_api) {
  hits <- Filter(
    function(expr) {
      is.call(expr) && identical(expr[[1L]], as.name("<-")) &&
        identical(as.character(expr[[2L]]), name)
    },
    expressions
  )
  if (length(hits) != 1L) {
    fail("Expected one direct main() definition of ", name, ".")
  }
  eval(hits[[1L]], envir = target)
  invisible(target[[name]])
}
for (name in c(
  "%||%", "normalize_name", "find_column", "safe_character", "extract_gsm",
  "is_ensembl_gene", "strip_ensembl_version", "profile_matrix",
  "log2_metadata_pattern", "explicit_log_transformation_pattern",
  "classify_expression_scale", "read_tabular_file",
  "metadata_identity_field_columns", "audit_metadata_field_bijections",
  "build_sample_mapping", "validate_sample_bijection",
  "identify_expression_columns", "parse_expression_table",
  "validate_supplementary_candidate", "rank_supplementary_files"
)) {
  extract_main_local(name)
}

cat("SOP-GEO-001 v0.6.3 supplementary inventory tests\n")
cat("Network/GEO/package operations: disabled by suite design\n\n")

run_test("candidate sources without output, messages or package loading", function() {
  expect_identical(source_output, character(), "Sourcing wrote stdout.")
  expect_identical(source_messages, character(), "Sourcing wrote messages.")
  expect_true(!("package:GEOquery" %in% search()), "GEOquery was loaded.")
  required <- c(
    "parse_series_soft_supplementary_inventory",
    "retrieve_directory_supplementary_inventory",
    "merge_supplementary_inventories",
    "select_unique_validated_supplementary"
  )
  expect_true(
    all(vapply(required, exists, logical(1), envir = api, inherits = FALSE)),
    "A supplementary inventory helper is missing."
  )
})

run_test("SOFT and directory matching inventories are corroborated", function() {
  merged <- api$merge_supplementary_inventories(
    soft_result(soft_url()), directory_result("author_counts.tsv.gz")
  )
  expect_identical(merged$inventory_status, "corroborated",
                   "Matching inventories were not corroborated.")
  expect_identical(merged$inventory$provenance, "series_soft+directory",
                   "Corroborated provenance changed.")
})

run_test("SOFT inventory falls back when directory has zero rows", function() {
  merged <- api$merge_supplementary_inventories(
    soft_result(soft_url()), directory_result()
  )
  expect_identical(merged$inventory_status, "series_soft_fallback",
                   "Empty directory did not select SOFT fallback.")
  expect_identical(merged$inventory$file_name, "author_counts.tsv.gz",
                   "SOFT fallback lost its candidate.")
})

run_test("SOFT inventory falls back while preserving directory 403", function() {
  directory <- api$retrieve_directory_supplementary_inventory(
    "GSE900001",
    listing_fn = function(url) stop("HTTP 403 Forbidden")
  )
  merged <- api$merge_supplementary_inventories(
    soft_result(soft_url()), directory
  )
  expect_identical(directory$access_status, "http_403",
                   "Directory 403 evidence was not classified.")
  expect_identical(merged$inventory_status, "series_soft_fallback",
                   "Directory 403 did not permit SOFT fallback.")
})

run_test("directory-only inventory preserves existing behavior", function() {
  merged <- api$merge_supplementary_inventories(
    soft_result(), directory_result("author_counts.tsv.gz")
  )
  expect_identical(merged$inventory_status, "directory_only",
                   "Directory-only inventory status changed.")
  expect_identical(merged$inventory$provenance, "directory",
                   "Directory-only provenance changed.")
})

run_test("nonempty conflicting inventories block automatic selection", function() {
  merged <- api$merge_supplementary_inventories(
    soft_result(soft_url("author_counts.tsv.gz")),
    directory_result("different_counts.tsv.gz")
  )
  expect_identical(merged$inventory_status, "conflict",
                   "Conflicting inventories were not marked.")
  expect_true(merged$blocked, "Conflicting inventories did not block.")
})

run_test("unsafe Series SOFT URLs are rejected", function() {
  unsafe <- c(
    "https://example.org/geo/series/GSE900nnn/GSE900001/suppl/a.tsv.gz",
    soft_url("a.tsv.gz", accession = "GSE900002"),
    paste0(
      "https://ftp.ncbi.nlm.nih.gov/geo/series/GSE900nnn/",
      "GSE900001/suppl/../a.tsv.gz"
    ),
    paste0(soft_url(), "?token=not-allowed"),
    api$geo_supplementary_directory_url("GSE900001")
  )
  parsed <- soft_result(unsafe)
  expect_identical(nrow(parsed$inventory), 0L,
                   "An unsafe SOFT URL entered inventory.")
  expect_true(
    all(parsed$audit$parse_status == "rejected"),
    "An unsafe SOFT URL was not explicitly rejected."
  )
})

run_test("duplicate SOFT URLs are normalized and deterministically deduplicated",
         function() {
  parsed <- soft_result(c(
    paste0("  \"", soft_url(), "\"  "),
    soft_url(scheme = "https")
  ))
  expect_identical(nrow(parsed$inventory), 1L,
                   "Duplicate normalized URLs were not deduplicated.")
  expect_identical(
    parsed$inventory$url,
    soft_url(scheme = "https"),
    "FTP-to-HTTPS normalization changed the expected URL."
  )
  expect_true(
    any(parsed$audit$parse_status == "accepted_duplicate"),
    "Duplicate provenance was not audited."
  )
})

run_test("SOFT discovery cannot accept a failed matrix validation", function() {
  parsed <- soft_result(soft_url())
  expect_identical(nrow(parsed$inventory), 1L,
                   "Synthetic SOFT candidate was not discovered.")
  selection <- api$select_unique_validated_supplementary(list(
    author_counts.tsv.gz = list(
      valid = FALSE,
      report = data.frame(
        validation_status = "rejected",
        reason = "synthetic sample bijection failure"
      )
    )
  ))
  expect_identical(selection$status, "validation_failed",
                   "A SOFT-discovered invalid matrix was accepted.")
})

run_test("GSE186775 synthetic 34-sample author matrix passes route 2",
         function() {
  gsm <- sprintf("GSM%d", 5660822:5660855)
  aliases <- c(paste0("C", seq_len(17L)), paste0("N", seq_len(17L)))
  metadata <- data.frame(
    geo_accession = gsm, description = aliases,
    title = paste0("sample-", seq_along(gsm)),
    stringsAsFactors = FALSE, check.names = FALSE
  )
  rownames(metadata) <- gsm
  table <- data.frame(
    gene_ID = seq_len(20L),
    Symbol = paste0("GENE", seq_len(20L)),
    description = paste0("synthetic gene ", seq_len(20L)),
    stringsAsFactors = FALSE, check.names = FALSE
  )
  for (i in seq_along(aliases)) {
    table[[aliases[[i]]]] <- as.integer(seq_len(20L) * 100L + i)
  }
  fixture <- tempfile(
    "GSE186775_Raw_gene_count_with_symbol_", fileext = ".tsv"
  )
  on.exit(unlink(fixture, force = TRUE), add = TRUE)
  utils::write.table(
    table, fixture, sep = "\t", quote = FALSE, row.names = FALSE,
    col.names = TRUE, na = ""
  )
  validated <- science_api$validate_supplementary_candidate(
    fixture, metadata,
    authoritative_text =
      "Matrix table with raw gene counts for every gene and every sample."
  )
  expect_true(
    validated$valid,
    paste0("Synthetic GSE186775 matrix failed: ", validated$report$reason)
  )
  expect_identical(validated$report$n_samples, 34L,
                   "Synthetic route 2 did not retain 34 samples.")
  expect_identical(validated$report$expression_scale, "rnaseq_raw_counts",
                   "Synthetic route 2 scale changed.")
})

run_test("NCBI 31-of-34 rejection remains fallback-only", function() {
  gsm <- sprintf("GSM%d", 5660822:5660855)
  membership <- api$parse_series_soft_membership(
    soft_fixture(roster = gsm, accession = "GSE186775"), "GSE186775"
  )
  expected <- api$extract_expected_gsm_set(membership)
  retrievals <- 0L
  result <- api$run_ncbi_expected_sample_gates(
    expected, "synthetic://raw-counts",
    read_header_fn = function(url) {
      paste(c("GeneID", gsm[seq_len(31L)]), collapse = "\t")
    },
    retrieve_ncbi_fn = function() {
      retrievals <<- retrievals + 1L
      stop("retrieval must not occur")
    },
    extract_payload_fn = identity
  )
  expect_identical(
    result$status, "rejected_incomplete_authoritative_coverage",
    "31-of-34 NCBI status changed."
  )
  expect_identical(result$coverage_audits[[1L]]$summary$n_missing, 3L,
                   "31-of-34 rejection did not retain three missing samples.")
  expect_identical(retrievals, 0L,
                   "Incomplete NCBI header triggered matrix retrieval.")
})

run_test("v0.6.2 matrix-validation contracts remain byte-for-byte equivalent",
         function() {
  formal_text <- system2(
    "git", c("show", paste0("v0.6.2:", FORMAL_V062)),
    stdout = TRUE, stderr = TRUE
  )
  status <- attr(formal_text, "status")
  if (!is.null(status) && status != 0L) {
    fail("Could not read formal v0.6.2 candidate.")
  }
  formal_expressions <- parse(text = paste(formal_text, collapse = "\n"))
  formal_assignments <- Filter(
    function(x) is.call(x) && identical(x[[1L]], as.name("<-")),
    as.list(formal_expressions)
  )
  formal_container <- new.env(parent = baseenv())
  invisible(lapply(formal_assignments, eval, envir = formal_container))
  formal_main_expressions <- as.list(body(formal_container$main))[-1L]
  formal_api <- new.env(parent = environment(formal_container$main))
  protected <- c(
    "rank_supplementary_files", "identify_expression_columns",
    "parse_expression_table", "audit_metadata_field_bijections",
    "build_sample_mapping", "validate_sample_bijection",
    "validate_supplementary_candidate"
  )
  for (name in protected) {
    extract_main_local(
      name, expressions = formal_main_expressions, target = formal_api
    )
    expect_identical(
      body(science_api[[name]]), body(formal_api[[name]]),
      paste0("Approved v0.6.2 validation helper changed: ", name)
    )
  }
})

cat("\nTests run: ", tests_run, "\n", sep = "")
cat("Failures: ", failures, "\n", sep = "")
if (failures > 0L) quit(save = "no", status = 1L)
cat("Supplementary inventory synthetic tests passed.\n")
