#!/usr/bin/env Rscript

# SOP-GEO-001 v0.6.4 Stage 1 targeted zero-scientific-change tests.
# No network request, package installation, GEO access or production run occurs.

args_all <- commandArgs(trailingOnly = FALSE)
script_arg <- grep("^--file=", args_all, value = TRUE)
if (length(script_arg) != 1L) {
  stop("Could not resolve the Stage 1 test-script path.", call. = FALSE)
}
test_script <- normalizePath(
  sub("^--file=", "", script_arg), winslash = "/", mustWork = TRUE
)
repo_root <- normalizePath(
  file.path(dirname(test_script), ".."), winslash = "/", mustWork = TRUE
)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)

CANDIDATE <- "SOP_GEO_001_v0.6.4-dev.R"
CONTRACT <- file.path("docs", "annotation_contract_v1.md")
EXPECTED_VERSION <- "0.6.4-dev"
EXPECTED_FILENAME <- "SOP_GEO_001_v0.6.4-dev.R"
STAGE1_COMMIT <- "14e3fc3a4499d421099ef588feccc99fb9e383b5"
EXPECTED_STAGE1_LINES <- 11795L
EXPECTED_STAGE1_SHA256 <-
  "f8b356a683322aa6a06e42f416e9d0cc6c1bc92e68a90b7c62084bf01ac3a9e1"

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

run_count <- 0L
pass_count <- 0L
run_test <- function(description, fn) {
  run_count <<- run_count + 1L
  outcome <- tryCatch(
    {
      fn()
      TRUE
    },
    error = function(e) {
      cat("[FAIL] ", description, ": ", conditionMessage(e), "\n", sep = "")
      FALSE
    }
  )
  if (outcome) {
    pass_count <<- pass_count + 1L
    cat("[PASS] ", description, "\n", sep = "")
  }
  invisible(outcome)
}

read_text <- function(path) {
  paste(readLines(path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
}

sha256_file <- function(path) {
  output <- system2("sha256sum", c("--", shQuote(path)), stdout = TRUE)
  status <- attr(output, "status")
  if (!is.null(status) && status != 0L) fail("sha256sum failed for ", path)
  sub("[[:space:]].*$", "", output[[1L]])
}

candidate_abs <- normalizePath(CANDIDATE, winslash = "/", mustWork = TRUE)
source_root <- tempfile("sop_geo_v064_stage1_source_")
dir.create(source_root)
on.exit(unlink(source_root, recursive = TRUE, force = TRUE), add = TRUE)
source_previous <- setwd(source_root)
api <- new.env(parent = globalenv())
source_messages <- character()
source_output <- capture.output(
  source_messages <- capture.output(
    sys.source(candidate_abs, envir = api), type = "message"
  ),
  type = "output"
)
setwd(source_previous)

candidate_text <- read_text(CANDIDATE)
contract_text <- read_text(CONTRACT)

run_test("Stage 1 checkpoint identity remains immutable", function() {
  stage1_lines <- system2(
    "git", c("show", paste0(STAGE1_COMMIT, ":", CANDIDATE)),
    stdout = TRUE, stderr = TRUE
  )
  status <- attr(stage1_lines, "status")
  if (!is.null(status) && status != 0L) {
    fail("Could not read the Stage 1 checkpoint candidate.")
  }
  stage1_sha_output <- suppressWarnings(system(
    paste0("git show ", STAGE1_COMMIT, ":", CANDIDATE, " | sha256sum"),
    intern = TRUE
  ))
  stage1_sha <- sub("[[:space:]].*$", "", stage1_sha_output[[1L]])
  expect_identical(
    length(stage1_lines), EXPECTED_STAGE1_LINES,
    "Stage 1 checkpoint line count changed."
  )
  expect_identical(
    stage1_sha, EXPECTED_STAGE1_SHA256,
    "Stage 1 checkpoint SHA-256 changed."
  )
})

run_test("candidate parses and sources without side effects", function() {
  parsed <- parse(file = CANDIDATE, keep.source = FALSE)
  expect_true(length(parsed) > 0L, "Candidate parsed to no expressions.")
  expect_identical(source_output, character(), "Sourcing wrote stdout.")
  expect_identical(source_messages, character(), "Sourcing wrote messages.")
  expect_identical(
    list.files(source_root, all.files = TRUE, no.. = TRUE, recursive = TRUE),
    character(),
    "Sourcing created files or directories."
  )
})

run_test("development identity and CLI entry are internally consistent", function() {
  expect_identical(api$PIPELINE_VERSION, EXPECTED_VERSION,
                   "PIPELINE_VERSION is incorrect.")
  expect_identical(api$CURRENT_SCRIPT_FILENAME, EXPECTED_FILENAME,
                   "CURRENT_SCRIPT_FILENAME is incorrect.")
  expect_true(
    all(grepl(EXPECTED_FILENAME, api$CLI_USAGE, fixed = TRUE)[1:3]),
    "CLI usage does not name the development candidate."
  )
  version_output <- capture.output(status <- api$cli_entry(
    "--version", runner = function(...) fail("Non-run CLI called runner.")
  ))
  expect_identical(status, 0L, "--version status changed.")
  expect_identical(version_output, paste("SOP-GEO-001", EXPECTED_VERSION),
                   "--version output changed.")
  received <- NULL
  run_status <- api$cli_entry(
    "  gSe31056  ", runner = function(gse_id) received <<- gse_id
  )
  expect_identical(run_status, 0L, "Valid fake-runner entry failed.")
  expect_identical(received, "GSE31056", "GSE normalization changed.")
})

run_test("main reuses the single source-safe GSE validator and shared SHA helper", function() {
  expect_true(
    grepl("gse_id <- validate_cli_gse_id(gse_id)", candidate_text, fixed = TRUE),
    "main() does not reuse validate_cli_gse_id()."
  )
  expect_true(
    grepl("observed_sha256 <- sha256_file_machine(snapshot_path)",
          candidate_text, fixed = TRUE),
    "Annotation snapshot validation does not use the shared SHA helper."
  )
})

run_test("approved Stage 1 production-only mechanisms are absent", function() {
  forbidden <- c(
    "STOP_WHEN_UNCERTAIN", "RUN_INTERNAL_CONTRACT_CHECKS",
    "run_internal_contract_checks", "_NCBI_RNAseq_counts_object.rds",
    "detailed_run_facts", "annotation_manifest <- data.frame",
    "annotation_source_symbol_nonempty",
    "annotation_reference_snapshot_rows",
    "visualization_identifier_column",
    "validate_gse_id <- function", "escape_regex <- function",
    "geo_object_metadata_text <- function", "sha256_file <- function",
    "scheme <- tolower(fields[[2L]])"
  )
  present <- forbidden[vapply(
    forbidden, function(token) grepl(token, candidate_text, fixed = TRUE),
    logical(1)
  )]
  expect_identical(present, character(),
                   "A removed Stage 1 mechanism remains in production code.")
})

run_test("strict uncertainty is invariant and schema-v1 records fixed TRUE", function() {
  required_stop_fragments <- c(
    'study_class$technology == "unknown"',
    'study_class$confidence == "low"',
    'isTRUE(study_class$unsupported_assay_detected)',
    '!is.na(ncbi_counts_probe_error)',
    'identical(ncbi_link_validation$status, "ambiguous_pair_rejected")',
    'if (scale_class$confidence == "low")'
  )
  missing <- required_stop_fragments[!vapply(
    required_stop_fragments,
    function(fragment) grepl(fragment, candidate_text, fixed = TRUE),
    logical(1)
  )]
  expect_identical(missing, character(),
                   "A strict scientific stop fragment is missing.")
  snapshot <- api$build_configuration_snapshot("GSE900001")
  stop_row <- snapshot$key == "stop_when_uncertain"
  expect_identical(sum(stop_row), 1L,
                   "Configuration stop_when_uncertain key is not unique.")
  expect_identical(snapshot$value[stop_row], "TRUE",
                   "Configuration no longer records fixed strict stopping.")
  expect_identical(snapshot$value_type[stop_row], "boolean",
                   "Fixed strict-stop value type changed.")
  expect_identical(
    snapshot$description[stop_row],
    "Scientific uncertainty stops are an unconditional pipeline invariant.",
    "Strict-stop invariant description changed."
  )
})

run_test("NCBI raw-count and annotation source preservation remains", function() {
  required <- c(
    'resource_role = "ncbi_uniform_counts"',
    'resource_role = "ncbi_annotation"',
    'file.path(dirs$source, ncbi_download_filename(url))',
    'file.path(\n              dirs$source, ncbi_download_filename(annotation_url)\n            )',
    'build_ncbi_rnaseq_data_from_local_files(\n            raw_count_path, annotation_path'
  )
  missing <- required[!vapply(
    required,
    function(fragment) grepl(fragment, candidate_text, fixed = TRUE),
    logical(1)
  )]
  expect_identical(missing, character(),
                   "NCBI source-file preservation or local reuse changed.")
})

run_test("annotation contract delegates canonical state only to schema v1", function() {
  required <- c(
    "docs/machine_record_schema_v1.md` is the sole canonical",
    "deprecated v0.6.0-v0.6.2 rich success-manifest field",
    "09_manifest/<GSE>_run_manifest.tsv",
    "09_manifest/<GSE>_qc_summary.tsv",
    "09_manifest/<GSE>_configuration_snapshot.tsv",
    "09_manifest/<GSE>_artifact_inventory.tsv",
    "README and annotation reports/audits record detected",
    "artifact SHA-256 inventory collectively describe"
  )
  missing <- required[!vapply(
    required, function(fragment) grepl(fragment, contract_text, fixed = TRUE),
    logical(1)
  )]
  expect_identical(missing, character(),
                   "Annotation contract is missing schema-v1 alignment wording.")
  forbidden <- c(
    "The success manifest must contain unique field names for:",
    "The identifier contract is explicit in the manifest.",
    "README, manifest and annotation audit report"
  )
  present <- forbidden[vapply(
    forbidden, function(fragment) grepl(fragment, contract_text, fixed = TRUE),
    logical(1)
  )]
  expect_identical(present, character(),
                   "Deprecated rich-manifest wording remains.")
})

# Extract direct main-local helpers without invoking main().
main_expressions <- as.list(body(api$main))[-1L]
science <- new.env(parent = environment(api$main))
extract_local <- function(name) {
  hits <- Filter(
    function(expr) {
      is.call(expr) && identical(expr[[1L]], as.name("<-")) &&
        identical(as.character(expr[[2L]]), name)
    },
    main_expressions
  )
  if (length(hits) != 1L) {
    fail("Expected one direct main() assignment of ", name,
         "; found ", length(hits), ".")
  }
  eval(hits[[1L]], envir = science)
  invisible(science[[name]])
}

for (name in c(
  "%||%", "normalize_name", "find_column", "safe_character",
  "strip_ensembl_version", "is_ensembl_gene", "extract_gsm",
  "get_url_query_parameter", "audit_ncbi_rnaseq_links", "profile_matrix",
  "classify_study", "log2_metadata_pattern", "quantile_normalization_pattern",
  "explicit_log_transformation_pattern", "classify_expression_scale",
  "assess_quantile_linear_microarray", "normalize_gsm_value_description",
  "summarize_gsm_value_description_audit", "rank_supplementary_files",
  "metadata_identity_field_columns", "audit_metadata_field_bijections",
  "build_sample_mapping", "validate_sample_bijection",
  "sanitize_output_sample_label", "build_output_sample_labels",
  "parse_affymetrix_gene_assignment"
)) {
  extract_local(name)
}

run_test("moved NCBI-link and supplementary-ranking cases remain covered", function() {
  genuine <- c(
    paste0(
      "https://www.ncbi.nlm.nih.gov/geo/download/?format=file&",
      "type=rnaseq_counts&file=GSE000000_raw_counts_GRCh38.tsv.gz"
    ),
    paste0(
      "https://www.ncbi.nlm.nih.gov/geo/download/?format=file&",
      "type=rnaseq_counts&file=Human.GRCh38.p13.annot.tsv.gz"
    )
  )
  accepted <- science$audit_ncbi_rnaseq_links(genuine)
  expect_true(accepted$available, "Genuine NCBI count pair was rejected.")
  author <- science$audit_ncbi_rnaseq_links(paste0(
    "https://www.ncbi.nlm.nih.gov/geo/download/?acc=GSE000000&",
    "format=file&type=supp&file=GSE000000_raw_counts_All_Samples.txt.gz"
  ))
  expect_true(!author$available, "Author file was treated as NCBI standardized data.")
  ambiguous <- science$audit_ncbi_rnaseq_links(c(
    genuine,
    sub("GSE000000", "GSE000000_duplicate", genuine[[1L]], fixed = TRUE)
  ))
  expect_identical(ambiguous$status, "ambiguous_pair_rejected",
                   "Ambiguous NCBI pair was not rejected.")

  names <- c(
    "GSE304579_raw_counts_All_Samples_SUGH.txt.gz",
    "sample.sam", "fastq_summary.txt",
    "Samples_normalized_expression.tsv", "SAM_counts.tsv"
  )
  ranked <- science$rank_supplementary_files(names, "rnaseq")
  author_row <- ranked[ranked$file_name == names[[1L]], , drop = FALSE]
  expect_identical(author_row$score, 45L,
                   "Eligible author raw-count matrix ranking changed.")
  raw_rows <- ranked[ranked$file_name %in% names[2:3], , drop = FALSE]
  expect_true(all(raw_rows$raw_assay_penalty == -50L),
              "Raw-assay files escaped the ranking penalty.")
  ordinary <- ranked[ranked$file_name %in% names[4:5], , drop = FALSE]
  expect_true(all(ordinary$raw_assay_penalty == 0L),
              "Samples/SAM word boundary changed.")
})

run_test("moved sample-bijection and label cases remain covered", function() {
  metadata <- data.frame(
    geo_accession = c("GSM1", "GSM2", "GSM3"),
    title = c("control", "control", NA_character_),
    `batch:ch1` = c("PE1_S1", "PE1_S2", "OSCC2N_S13"),
    row.names = c("GSM1", "GSM2", "GSM3"),
    stringsAsFactors = FALSE, check.names = FALSE
  )
  canonical <- science$build_sample_mapping(c("GSM1", "GSM2", "GSM3"), metadata)
  expect_true(science$validate_sample_bijection(canonical, metadata)$valid,
              "Complete canonical sample bijection was rejected.")
  incomplete <- science$build_sample_mapping(c("GSM1", "GSM2"), metadata)
  expect_true(!science$validate_sample_bijection(incomplete, metadata)$valid,
              "Incomplete sample mapping was accepted.")
  fallback <- science$build_sample_mapping(
    c("PE1_S1", "PE1_S2", "OSCC2N_S13"), metadata
  )
  expect_true(science$validate_sample_bijection(fallback, metadata)$valid,
              "Complete metadata-field bijection was rejected.")
  expect_identical(attr(fallback, "metadata_field_used"), "batch:ch1",
                   "Fallback mapping used the wrong field.")
  labels <- science$build_output_sample_labels(canonical)$labels
  expect_identical(labels, c("control [GSM1]", "control [GSM2]", "GSM3"),
                   "Readable deterministic sample labels changed.")
})

run_test("moved scale and quantile cases remain covered", function() {
  abundance <- matrix(c(1, 2, 3, 4), nrow = 2)
  filename_only <- science$classify_expression_scale(
    abundance, context_text = "example_TPM.tsv", technology = "rnaseq"
  )
  metadata_tpm <- science$classify_expression_scale(
    abundance, authoritative_text = "values reported as TPM",
    technology = "rnaseq"
  )
  expect_true(filename_only$confidence != "high",
              "Filename-only TPM evidence became high confidence.")
  expect_identical(metadata_tpm$confidence, "high",
                   "Authoritative TPM evidence lost high confidence.")

  linear <- matrix(c(20, 45, 90, 200, 500, 1000, 5000, 20000), nrow = 2)
  mas5 <- science$classify_expression_scale(
    linear,
    authoritative_text = "Expression values were normalized and scaled using MAS 5.0",
    source_type = "series_matrix", technology = "microarray"
  )
  expect_identical(mas5$type, "microarray_processed_linear_intensity",
                   "Corroborated MAS5 linear intensity changed.")
  primary_only <- science$assess_quantile_linear_microarray(
    linear,
    authoritative_text = "Quantile normalization was performed",
    gsm_value_consensus = "normalized expression",
    source_type = "series_matrix", technology = "microarray"
  )
  expect_true(!primary_only$eligible,
              "One-sided quantile evidence was accepted.")
  complete <- science$assess_quantile_linear_microarray(
    linear,
    authoritative_text = "Quantile normalization was performed",
    gsm_value_consensus = "quantile normalized",
    source_type = "series_matrix", technology = "microarray"
  )
  expect_true(complete$eligible,
              "Complete guarded quantile-linear evidence was rejected.")

  centered <- matrix(c(-2, -1, 0, 1, 2, 3), nrow = 2)
  base2 <- science$classify_expression_scale(
    centered, authoritative_text = "Normalized values (log base2)",
    source_type = "series_matrix", technology = "microarray"
  )
  base10 <- science$classify_expression_scale(
    centered, authoritative_text = "Normalized values (log base10)",
    source_type = "series_matrix", technology = "microarray"
  )
  expect_true(base2$type == "processed_log_like" && base2$confidence == "high",
              "Explicit log-base-2 evidence was rejected.")
  expect_true(base10$type != "processed_log_like" || base10$confidence != "high",
              "Log-base-10 evidence was accepted as log2.")
})

run_test("moved strict Affymetrix assignment case remains covered", function() {
  assignments <- c(
    "NM_000546 // TP53 // tumor protein p53 // 17p13.1 // 7157",
    paste(
      "NM_000546 // TP53 // tumor protein p53 // 17p13.1 // 7157",
      "NM_001126112 // TP53 // tumor protein p53 // 17p13.1 // 7157",
      sep = " /// "
    ),
    paste(
      "NM_000546 // TP53 // tumor protein p53 // 17p13.1 // 7157",
      "NM_018081 // WRAP53 // WD repeat containing antisense to TP53 // 17p13.1 // 55135",
      sep = " /// "
    ),
    "---", "unstructured annotation text",
    "NM_000546 // --- // missing symbol // 17p13.1 // 7157"
  )
  audit <- science$parse_affymetrix_gene_assignment(
    assignments, paste0("feature", seq_along(assignments))
  )
  expect_identical(
    audit$parse_status,
    c(
      "unique_symbol", "unique_symbol", "multiple_symbols_excluded",
      "not_available", "malformed_assignment", "no_valid_symbol"
    ),
    "Strict gene_assignment statuses changed."
  )
})

run_test("moved direct-assay and narrative classification cases remain covered", function() {
  make_object <- function(expr, metadata, entries, platform_id = NA_character_) {
    list(
      payload = list(
        expr = expr, metadata = metadata,
        annotation = data.frame(feature_id = rownames(expr),
                                stringsAsFactors = FALSE),
        platform_id = platform_id
      ),
      entries = entries
    )
  }
  science$extract_geo_payload <- function(x) x$payload
  science$geo_object_metadata_entries <- function(x) x$entries

  microarray_expr <- matrix(
    c(2.25, 4.10, 6.35, 10.60, 15.75, 19.93), nrow = 2,
    dimnames = list(c("f1", "f2"), c("GSM1", "GSM2", "GSM3"))
  )
  base_metadata <- data.frame(
    geo_accession = c("GSM1", "GSM2", "GSM3"),
    title = c("a", "b", "c"), stringsAsFactors = FALSE
  )

  direct_metadata <- base_metadata
  direct_metadata$type <- "Expression profiling by array"
  direct <- make_object(
    microarray_expr, direct_metadata,
    data.frame(
      field = c("metadata.platform_id", "metadata.title", "metadata.abstract"),
      value = c(
        "GPL17586", "Affymetrix Human Transcriptome Array 2.0 study",
        "The current microarray cohort was compared with external TCGA RNA-seq datasets."
      ),
      stringsAsFactors = FALSE
    ),
    "GPL17586"
  )
  direct_class <- science$classify_study(direct)
  expect_true(
    direct_class$technology == "microarray" &&
      direct_class$confidence == "high" &&
      direct_class$rnaseq_narrative_mention &&
      !direct_class$rnaseq_narrative_used,
    "External RNA-seq narrative overrode direct microarray evidence."
  )

  narrative <- make_object(
    microarray_expr, base_metadata,
    data.frame(
      field = c("metadata.platform_id", "metadata.title", "metadata.abstract"),
      value = c(
        "GPL570", "Microarray expression profiling study",
        "Processed oligonucleotide array expression values"
      ),
      stringsAsFactors = FALSE
    ),
    "GPL570"
  )
  narrative_class <- science$classify_study(narrative)
  expect_true(
    narrative_class$technology == "microarray" &&
      narrative_class$confidence == "high" &&
      narrative_class$microarray_narrative_used,
    "Corroborated microarray narrative fallback changed."
  )

  conflict_metadata <- direct_metadata
  conflict_metadata$library_strategy <- "RNA-Seq"
  conflict <- make_object(
    microarray_expr, conflict_metadata,
    data.frame(field = "metadata.title", value = "Conflicting assay metadata",
               stringsAsFactors = FALSE),
    "GPL17586"
  )
  conflict_class <- science$classify_study(conflict)
  expect_true(
    conflict_class$technology == "unknown" &&
      conflict_class$confidence == "low" &&
      conflict_class$direct_assay_metadata_conflict,
    "Direct microarray/RNA-seq conflict was not rejected."
  )

  count_expr <- matrix(
    c(0, 5, 20, 100, 500, 2000), nrow = 2,
    dimnames = list(c("g1", "g2"), c("GSM1", "GSM2", "GSM3"))
  )
  rnaseq <- make_object(
    count_expr, base_metadata,
    data.frame(
      field = c("metadata.title", "metadata.abstract"),
      value = c("Transcriptome sequencing study",
                "RNA-seq analysis of the study cohort"),
      stringsAsFactors = FALSE
    )
  )
  rnaseq_class <- science$classify_study(
    rnaseq, supplementary_names = "GSE000000_raw_counts.txt.gz"
  )
  expect_true(
    rnaseq_class$technology == "rnaseq" &&
      rnaseq_class$confidence == "high" &&
      rnaseq_class$rnaseq_narrative_used,
    "Corroborated RNA-seq narrative classification changed."
  )
})

cat("\nStage 1 targeted summary\n")
cat("tests_passed=", pass_count, "/", run_count, "\n", sep = "")
if (pass_count != run_count) {
  cat("V064_STAGE1_TESTS_FAILED\n")
  quit(save = "no", status = 1L, runLast = FALSE)
}
cat("V064_STAGE1_TESTS_PASS\n")
