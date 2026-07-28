#!/usr/bin/env Rscript

# Temporary Stage 3.5B checkpoint suite.
# Retire or merge this suite in Stage 4.
# It must not permanently constrain production helper names.
# It performs no network request, package installation or real-GEO run.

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
candidate_lines <- readLines(candidate, warn = FALSE)
candidate_text <- paste(candidate_lines, collapse = "\n")
baseline_commit <- "852182356ccfc8835a46ab08347a91a6cb64cc68"
comparison_path <-
  "validation/v0.6.4_stage3_5b_scientific_function_comparison.tsv"

source_root <- tempfile("stage35b_source_")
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
expect_error <- function(fn, message) {
  error <- tryCatch({ fn(); NULL }, error = identity)
  if (is.null(error)) fail(message)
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

assignment_count <- function(name) {
  pattern <- paste0(
    "(?m)^[[:space:]]*", name, "[[:space:]]*<-"
  )
  matches <- gregexpr(pattern, candidate_text, perl = TRUE)[[1L]]
  if (length(matches) == 1L && identical(matches[[1L]], -1L)) {
    0L
  } else {
    length(matches)
  }
}

main_expressions <- as.list(body(api$main))[-1L]
reporting <- new.env(parent = environment(api$main))
extract_local <- function(name) {
  hits <- Filter(
    function(expr) {
      is.call(expr) && identical(expr[[1L]], as.name("<-")) &&
        identical(as.character(expr[[2L]]), name)
    },
    main_expressions
  )
  if (length(hits) != 1L) {
    fail(
      "Expected one direct main() assignment of ", name,
      "; found ", length(hits), "."
    )
  }
  eval(hits[[1L]], envir = reporting)
  invisible(reporting[[name]])
}
for (name in c(
  "build_primary_output_list", "build_detailed_records",
  "write_scope_and_limitations_report"
)) {
  extract_local(name)
}

extract_function_text <- function(lines, name) {
  start <- grep(
    paste0(
      "^[[:space:]]*", name, "[[:space:]]*<-[[:space:]]*function"
    ),
    lines
  )
  if (length(start) != 1L) {
    fail("Expected one textual function assignment for ", name, ".")
  }
  for (end in seq.int(start, length(lines))) {
    text <- paste0(paste(lines[start:end], collapse = "\n"), "\n")
    complete <- tryCatch(
      {
        parse(text = text)
        TRUE
      },
      error = function(e) FALSE
    )
    if (complete) {
      return(list(text = text, lines = end - start + 1L))
    }
  }
  fail("Could not extract complete function text for ", name, ".")
}

sha256_text <- function(text) {
  path <- tempfile("stage35b_sha256_")
  on.exit(unlink(path, force = TRUE))
  writeBin(charToRaw(text), path)
  output <- system2("sha256sum", path, stdout = TRUE, stderr = TRUE)
  status <- attr(output, "status")
  if (!is.null(status) && status != 0L) {
    fail("sha256sum failed for extracted function text.")
  }
  strsplit(output[[1L]], "[[:space:]]+")[[1L]][[1L]]
}

run_test("successful-run scalars are each derived once", function() {
  scalar_names <- c(
    "gene_level_generated", "sample_count", "feature_row_count",
    "gene_row_count", "feature_dimensions", "gene_dimensions",
    "approved_annotation_reference_missing",
    "annotation_reference_filename", "annotation_reference_sha256",
    "annotation_manifest_id", "annotation_manifest_release",
    "source_fallback_from_incomplete_ncbi"
  )
  counts <- vapply(scalar_names, assignment_count, integer(1))
  expect_identical(
    unname(counts), rep(1L, length(scalar_names)),
    "A final successful-run scalar is missing or derived more than once."
  )
  facts_start <- regexpr(
    "\ngene_level_generated <-", candidate_text, fixed = TRUE
  )[[1L]]
  section_start <- regexpr(
    "# SECTION 11. OUTPUTS", candidate_text, fixed = TRUE
  )[[1L]]
  expect_true(
    facts_start > 0L && section_start > facts_start,
    "The successful-run scalar block is not after gene collapse."
  )
  facts_block <- substr(candidate_text, facts_start, section_start - 1L)
  expect_true(
    !grepl("ncbi_result", facts_block, fixed = TRUE) &&
      grepl("fallback_from_incomplete_ncbi", facts_block, fixed = TRUE) &&
      grepl(
        'identical(selected_source, "validated_supplementary_table")',
        facts_block, fixed = TRUE
      ),
    "The final fallback fact reinterprets NCBI state or omits source confirmation."
  )
})

run_test("no generic final-facts framework was added", function() {
  forbidden <- c(
    "final_facts <-", "final_run_facts <-", "success_facts <-",
    "new_final_facts <- function", "validate_final_facts <- function",
    "final_facts_state", "final_facts_machine"
  )
  present <- forbidden[vapply(
    forbidden,
    function(value) grepl(value, candidate_text, fixed = TRUE),
    logical(1)
  )]
  expect_identical(
    present, character(),
    "A prohibited generic final-facts object or framework was added."
  )
})

run_test("primary paths preserve output order and README lines", function() {
  paths <- c(
    "Sample metadata" = "01_metadata/GSE900401_sample_metadata.tsv",
    "Sample mapping" = "01_metadata/GSE900401_sample_mapping.tsv",
    "Expression as downloaded" =
      "03_expression/GSE900401_expression_as_downloaded.tsv",
    "Feature annotation" =
      "02_annotation/GSE900401_feature_annotation.tsv",
    "Gene-level expression" =
      "03_expression/GSE900401_expression_gene_level.tsv",
    "Gene annotation" = "02_annotation/GSE900401_gene_annotation.tsv",
    "Visualization matrix" =
      "03_expression/GSE900401_expression_log2_for_visualization.tsv"
  )
  result <- reporting$build_primary_output_list(paths)
  expect_identical(
    result$paths, unname(paths),
    "Primary Outputs changed path values or order."
  )
  expect_identical(
    result$readme_lines,
    c(
      "## Primary Outputs", "",
      paste0("- ", names(paths), ": `", paths, "`")
    ),
    "Primary Outputs README lines changed."
  )
  expect_error(
    function() reporting$build_primary_output_list(unname(paths)),
    "Primary Outputs accepted an unnamed vector."
  )
  unsafe <- paths[1L]
  unsafe[[1L]] <- "../outside.tsv"
  expect_error(
    function() reporting$build_primary_output_list(unsafe),
    "Primary Outputs accepted an unsafe relative path."
  )
})

run_test("Detailed Records remains parameterless and text-identical", function() {
  expect_identical(
    names(formals(reporting$build_detailed_records)), NULL,
    "Detailed Records is not a parameterless formatter."
  )
  result <- reporting$build_detailed_records()
  expect_identical(
    result$locations, c("07_reports/", "08_logs/", "09_manifest/"),
    "Detailed Records locations changed."
  )
  expect_identical(
    result$readme_lines,
    c(
      "## Detailed Records",
      "",
      "| Location | Contents | Use |",
      "|---|---|---|",
      paste0(
        "| `", c("07_reports/", "08_logs/", "09_manifest/"), "` | ",
        c(
          "Detailed scientific decision evidence",
          "Execution history and technical messages",
          "Final run identity, provenance and file records"
        ),
        " | ",
        c(
          "Review source, scale, mapping and annotation decisions",
          "Troubleshoot the run",
          "Audit or reproduce the run"
        ),
        " |"
      ),
      "",
      paste0(
        "Complete package versions and session information are retained in ",
        "`09_manifest/`."
      )
    ),
    "Detailed Records README text changed."
  )
})

run_test("README builders do not repeat artifact existence validation", function() {
  primary_body <- paste(deparse(body(
    reporting$build_primary_output_list
  )), collapse = "\n")
  detailed_body <- paste(deparse(body(
    reporting$build_detailed_records
  )), collapse = "\n")
  writer_body <- paste(deparse(body(
    reporting$write_scope_and_limitations_report
  )), collapse = "\n")
  expect_true(
    !grepl("file.exists", primary_body, fixed = TRUE) &&
      !grepl("dir.exists", detailed_body, fixed = TRUE),
    "A README builder still repeats final artifact existence validation."
  )
  expect_true(
    grepl("file.exists", writer_body, fixed = TRUE),
    "The scope writer lost its own write-completion check."
  )
  expect_true(
    !grepl(
      "if (!file.exists(scope_report_path))", candidate_text, fixed = TRUE
    ),
    "The caller still repeats the scope-report existence check."
  )
})

run_test("18 high-risk scientific functions remain byte-identical", function() {
  comparison <- utils::read.delim(
    comparison_path, stringsAsFactors = FALSE, check.names = FALSE
  )
  expected_columns <- c(
    "function", "status", "stage3_5a_lines", "stage3_5b_lines",
    "stage3_5a_sha256", "stage3_5b_sha256"
  )
  expect_identical(
    colnames(comparison), expected_columns,
    "Scientific comparison columns are invalid."
  )
  expect_identical(
    nrow(comparison), 18L,
    "Scientific comparison does not contain 18 functions."
  )
  baseline_ref <- paste0(
    baseline_commit, ":SOP_GEO_001_v0.6.4-dev.R"
  )
  baseline_lines <- system2(
    "git", c("show", baseline_ref), stdout = TRUE, stderr = TRUE
  )
  status <- attr(baseline_lines, "status")
  if (!is.null(status) && status != 0L) {
    fail("Could not read the Stage 3.5A baseline candidate.")
  }
  observed <- lapply(comparison[["function"]], function(name) {
    baseline_function <- extract_function_text(baseline_lines, name)
    current_function <- extract_function_text(candidate_lines, name)
    data.frame(
      "function" = name,
      status = if (identical(
        baseline_function$text, current_function$text
      )) "IDENTICAL" else "NONIDENTICAL",
      stage3_5a_lines = baseline_function$lines,
      stage3_5b_lines = current_function$lines,
      stage3_5a_sha256 = sha256_text(baseline_function$text),
      stage3_5b_sha256 = sha256_text(current_function$text),
      check.names = FALSE,
      stringsAsFactors = FALSE
    )
  })
  observed <- do.call(rbind, observed)
  rownames(observed) <- NULL
  expect_identical(
    observed, comparison,
    "Scientific comparison record does not match extracted function bytes."
  )
  expect_true(
    all(comparison$status == "IDENTICAL"),
    "A high-risk scientific function changed."
  )
})

cat("\nStage 3.5B reporting summary\n")
cat("tests_passed=", tests_passed, "/", tests_run, "\n", sep = "")
if (tests_passed != tests_run) {
  cat("V064_STAGE35B_TESTS_FAILED\n")
  quit(save = "no", status = 1L, runLast = FALSE)
}
cat("V064_STAGE35B_TESTS_PASS\n")
