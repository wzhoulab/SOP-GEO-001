#!/usr/bin/env Rscript

# Long-term scientific contract tests.  These tests use the stable scientific
# owner modules directly; they do not inspect main() or another test source.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) != 1L) stop("Could not resolve scientific test path.", call. = FALSE)
test_script <- normalizePath(sub("^--file=", "", script_arg), winslash = "/", mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), winslash = "/", mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(TZ = "UTC")

owner <- new.env(parent = globalenv())
for (path in c(
  "R/terminal_contract.R", "R/canonical_gsm_identity.R",
  "R/machine_records_io.R",
  "R/scientific_population_units.R", "R/scientific_gsm_mapping.R",
  "R/scientific_matrix_integrity.R", "R/scientific_scale_authority.R"
)) sys.source(path, envir = owner)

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
expect_equal <- function(actual, expected, message) {
  if (!identical(actual, expected)) stop(message, call. = FALSE)
}

gsm <- c("GSM1", "GSM2", "GSM3")
metadata <- data.frame(
  geo_accession = gsm,
  title = c("control", "treated", "recovery"),
  stringsAsFactors = FALSE
)

run_test("canonical GSM mapping is exact and complete", function() {
  fact <- owner$derive_validated_gsm_mapping_fact(
    c("GSM2", "GSM1", "GSM3"), metadata, "PR-02", gsm,
    final_strict = TRUE
  )
  expect(isTRUE(fact$valid), "valid GSM mapping was rejected")
  expect_equal(fact$mapping$geo_accession, c("GSM2", "GSM1", "GSM3"),
               "mapping order changed")
  expect(isTRUE(owner$validate_validated_gsm_mapping_fact(fact)$valid),
         "mapping owner did not validate its own fact")
})

run_test("ambiguous GSM identity remains a scientific review stop", function() {
  error <- tryCatch({
    owner$derive_validated_gsm_mapping_fact(
      c("sample_GSM1_GSM2", "GSM3", "GSM2"), metadata, "PR-02", gsm,
      final_strict = TRUE
    )
    NULL
  }, error = identity)
  expect(inherits(error, "sop_geo_scientific_review_stop"),
         "ambiguous GSM identity did not stop for review")
})

run_test("expression-unit partition preserves disjoint multi-unit meaning", function() {
  records <- data.frame(
    gsm = gsm, platform_accession = c("GPL1", "GPL1", "GPL2"),
    experiment_id = c("EXP1", "EXP1", "EXP2"), stringsAsFactors = FALSE
  )
  units <- owner$stage1_build_expression_units("GSE900001", gsm, records)
  expect_equal(length(units), 2L, "multi-unit partition count changed")
  owner$stage1_validate_partition(gsm, lapply(units, `[[`, "gsm_roster"))
})

run_test("validated PR-01 population builds a single authoritative unit", function() {
  population <- owner$derive_authoritative_population_facts(
    "validated_pr01_mapped_roster", "GSE900002",
    validated_mapped_roster = c("GSM11", "GSM12")
  )
  bundle <- owner$construct_authoritative_expression_unit_facts(
    population, "GSE900002", platform_accession = "GPL11",
    organism_boundary = "Homo sapiens", processing_semantics = "processed",
    experiment_id = "EXP11"
  )
  owner$validate_authoritative_population_unit_facts(population, bundle)
  expect_equal(length(bundle$units), 1L, "single-unit population changed")
})

mapping_fact <- owner$derive_validated_gsm_mapping_fact(
  c("GSM1", "GSM2"), metadata[1:2, , drop = FALSE], "PR-02", gsm[1:2],
  final_strict = TRUE
)
expression <- matrix(c(1, 2, 4, 8), nrow = 2L, dimnames = list(
  c("ENSG1", "ENSG2"), c("GSM1", "GSM2")
))
parsed <- list(
  schema_id = "SOP_GEO_PARSED_CANDIDATE_V1",
  source_identity = "synthetic://counts",
  source_table_schema = "feature-plus-GSM",
  physical_headers = c("feature", "GSM1", "GSM2"),
  feature_column = "feature",
  excluded_columns = character(),
  expression_column_indices = as.integer(c(2, 3)),
  expression_headers = c("GSM1", "GSM2"),
  feature_ids = c("ENSG1", "ENSG2"),
  matrix = expression,
  parser_evidence = "synthetic parser boundary"
)
integrity <- owner$derive_matrix_integrity_fact(parsed, mapping_fact, "PR-02")

run_test("matrix integrity binds headers, dimensions and mapping provenance", function() {
  expect(isTRUE(owner$validate_matrix_integrity_fact(integrity, mapping_fact)$valid),
         "matrix integrity fact did not validate")
  expect_equal(integrity$dimensions, c(n_features = 2L, n_samples = 2L),
               "matrix dimensions changed")
  expect_equal(colnames(integrity$matrix), integrity$expression_headers,
               "matrix headers lost identity")
})

scale_evidence <- list(
  schema_id = "SOP_GEO_SCALE_EVIDENCE_BUNDLE_V1",
  scope_id = "SYNTHETIC:scale",
  source_type = "ncbi_geo_uniform_counts",
  source_identity = integrity$source_identity,
  technology = "rnaseq",
  context_text = "NCBI uniformly computed raw counts",
  authoritative_text = "NCBI uniformly computed counts",
  candidate_specific_authoritative = TRUE,
  sample_description_evidence = NULL,
  gsm_value_evidence = NULL
)

run_test("expression scale owner distinguishes authoritative raw counts", function() {
  fact <- owner$derive_expression_scale_fact(integrity, scale_evidence)
  expect_equal(fact$type, "rnaseq_raw_counts", "raw-count scale classification changed")
  expect_equal(fact$scale_id, "raw_counts", "raw-count controlled projection changed")
  expect_equal(fact$confidence, "high", "raw-count confidence changed")
  expect(isTRUE(owner$validate_expression_scale_fact(fact, integrity, scale_evidence)$valid),
         "scale fact did not validate")
})

build_approved_scale_integrity <- function(values) {
  expression <- matrix(values, nrow = 2L, dimnames = list(
    c("F1", "F2"), c("GSM1", "GSM2")
  ))
  parsed <- list(
    schema_id = "SOP_GEO_PARSED_CANDIDATE_V1",
    source_identity = "synthetic://approved-scale",
    source_table_schema = "feature-plus-GSM",
    physical_headers = c("feature", "GSM1", "GSM2"),
    feature_column = "feature",
    excluded_columns = character(),
    expression_column_indices = as.integer(c(2, 3)),
    expression_headers = c("GSM1", "GSM2"),
    feature_ids = c("F1", "F2"),
    matrix = expression,
    parser_evidence = "synthetic parser boundary"
  )
  owner$derive_matrix_integrity_fact(parsed, mapping_fact, "PR-01")
}

approved_scale_evidence <- function(
    integrity, authoritative, consensus, complete = TRUE) {
  list(
    schema_id = "SOP_GEO_SCALE_EVIDENCE_BUNDLE_V1",
    scope_id = "SYNTHETIC:approved-scale",
    source_type = "series_matrix",
    source_identity = integrity$source_identity,
    technology = "microarray",
    context_text = "",
    authoritative_text = authoritative,
    candidate_specific_authoritative = FALSE,
    sample_description_evidence = NULL,
    gsm_value_evidence = list(
      status = if (complete) "complete_consensus" else "incomplete_retrieval",
      complete_consensus = complete,
      consensus = consensus,
      n_expected = 2L,
      n_confirmed = if (complete) 2L else 0L
    )
  )
}

run_test("approved NanoString normalized counts scale is projected and validated", function() {
  integrity <- build_approved_scale_integrity(
    c(41.15, 14769.96, 1.21, 156.14)
  )
  evidence <- approved_scale_evidence(
    integrity,
    paste0(
      "Series overall design: Using the Nanostring nCounter assay. ",
      "Nanostring raw data was normalized to housekeeping genes."
    ),
    "Normalized gene counts"
  )
  fact <- owner$derive_expression_scale_fact(integrity, evidence)
  expect_equal(fact$type, "nanostring_normalized_counts",
               "NanoString normalized-count scale changed")
  expect_equal(fact$scale_id, "nanostring_normalized_counts",
               "NanoString controlled scale id changed")
  expect_equal(fact$scale_label, "Normalized NanoString counts",
               "NanoString scale label changed")
  expect_equal(fact$transform_state, "none",
               "NanoString transform state changed")
  expect_equal(fact$confidence, "high", "NanoString confidence changed")
  expect(isTRUE(owner$validate_expression_scale_fact(
    fact, integrity, evidence
  )$valid), "NanoString scale fact did not validate")
})

run_test("NanoString normalized counts reject weak or conflicting evidence", function() {
  integrity <- build_approved_scale_integrity(
    c(41.15, 14769.96, 1.21, 156.14)
  )
  logged <- approved_scale_evidence(
    integrity,
    paste0(
      "Nanostring nCounter assay. Data were log2 transformed after ",
      "normalization."
    ),
    "Normalized gene counts"
  )
  fact <- owner$derive_expression_scale_fact(integrity, logged)
  expect(!identical(fact$type, "nanostring_normalized_counts") &&
           is.na(fact$scale_id),
         "log-transformed values were labeled normalized NanoString counts")
  incomplete <- approved_scale_evidence(
    integrity, "Nanostring nCounter assay. Raw data were normalized.",
    NA_character_, complete = FALSE
  )
  fact <- owner$derive_expression_scale_fact(integrity, incomplete)
  expect(!identical(fact$type, "nanostring_normalized_counts") &&
           is.na(fact$scale_id) && identical(fact$confidence, "low"),
         "incomplete GSM evidence was labeled normalized NanoString counts")
  weak <- approved_scale_evidence(
    integrity, "Nanostring nCounter assay. Raw data were normalized.",
    "Processed signal intensity"
  )
  fact <- owner$derive_expression_scale_fact(integrity, weak)
  expect(!identical(fact$type, "nanostring_normalized_counts") &&
           is.na(fact$scale_id) && identical(fact$confidence, "low"),
         "missing normalized-count wording still produced a controlled scale")
  raw_label <- build_approved_scale_integrity(c(1, 2, 4, 8))
  raw_evidence <- approved_scale_evidence(
    raw_label, "Nanostring nCounter assay. Raw gene counts.", "Raw gene counts"
  )
  fact <- owner$derive_expression_scale_fact(raw_label, raw_evidence)
  expect(!identical(fact$type, "nanostring_normalized_counts"),
         "raw gene counts were labeled normalized NanoString counts")
})

run_test("approved percentile-scaled linear intensity scale is projected and validated", function() {
  integrity <- build_approved_scale_integrity(
    c(58.22, 5184.27, 235661.72, 455708.47)
  )
  evidence <- approved_scale_evidence(
    integrity,
    paste0(
      "Processed Signal intensities. The raw data were normalized using ",
      "ArrayTrack software."
    ),
    "Percentile normalized signal intensity"
  )
  fact <- owner$derive_expression_scale_fact(integrity, evidence)
  expect_equal(fact$type, "microarray_percentile_scaled_linear_intensity",
               "percentile scaled linear scale changed")
  expect_equal(fact$scale_id, "microarray_percentile_scaled_linear_intensity",
               "percentile controlled scale id changed")
  expect_equal(fact$scale_label, "Percentile-scaled linear intensity",
               "percentile scale label changed")
  expect_equal(fact$confidence, "high", "percentile confidence changed")
  expect(isTRUE(owner$validate_expression_scale_fact(
    fact, integrity, evidence
  )$valid), "percentile scale fact did not validate")
})

run_test("percentile scaling is not quantile normalization or a numeric guess", function() {
  integrity <- build_approved_scale_integrity(
    c(58.22, 5184.27, 235661.72, 455708.47)
  )
  quantile_consensus <- approved_scale_evidence(
    integrity,
    "Processed Signal intensities normalized using ArrayTrack software.",
    "Quantile normalized signal intensity"
  )
  fact <- owner$derive_expression_scale_fact(integrity, quantile_consensus)
  expect(!identical(
    fact$type, "microarray_percentile_scaled_linear_intensity"
  ) && is.na(fact$scale_id),
  "quantile wording was treated as percentile scaling")
  log_profile <- build_approved_scale_integrity(c(1.2, 3.4, 5.6, 8.9))
  percentile_log <- approved_scale_evidence(
    log_profile,
    "Processed Signal intensities normalized using ArrayTrack software.",
    "Percentile normalized signal intensity"
  )
  fact <- owner$derive_expression_scale_fact(log_profile, percentile_log)
  expect(!identical(
    fact$type, "microarray_percentile_scaled_linear_intensity"
  ) && is.na(fact$scale_id),
  "incompatible numeric profile was labeled percentile-scaled linear intensity")
  generic <- approved_scale_evidence(
    integrity,
    "Processed Signal intensities. The raw data were normalized.",
    "Normalized signal intensity"
  )
  fact <- owner$derive_expression_scale_fact(integrity, generic)
  expect(!identical(
    fact$type, "microarray_percentile_scaled_linear_intensity"
  ), "generic normalized intensity was treated as percentile scaling")
})

run_test("stale matrix/header identity is rejected before scale interpretation", function() {
  invalid <- parsed
  invalid$expression_headers[[1L]] <- "GSMX"
  error <- tryCatch({ owner$derive_matrix_integrity_fact(invalid, mapping_fact, "PR-02"); NULL },
                    error = identity)
  expect(inherits(error, "sop_geo_matrix_integrity_invalidity"),
         "stale matrix/header identity was accepted")
})

series_roster <- function(accessions) {
  occurrences <- owner$make_gsm_occurrences(
    accessions, "Series_SOFT_full", "full"
  )
  list(
    occurrences = occurrences,
    canonical = sort(unique(occurrences$canonical_gsm))
  )
}

run_test("single-cell metadata is an explicit out-of-scope sample, not unresolved", function() {
  accessions <- c("GSM6112209", "GSM6112210", "GSM6112211")
  metadata <- data.frame(
    geo_accession = accessions,
    title = c(
      "P70-NASH w/o cirrhosis-B-SITTA3", "P70-NASH w/o cirrhosis-B-SITTA8",
      "P70-NASH w/o cirrhosis-B-SITTA9"
    ),
    library_strategy = rep("RNA-Seq", 3L),
    library_source = rep("transcriptomic single cell", 3L),
    library_selection = rep("cDNA", 3L),
    stringsAsFactors = FALSE
  )
  result <- owner$classify_series_soft_sample_assay_roster(
    metadata, series_roster(accessions)
  )
  expect_equal(result$status, "no_eligible_expression_samples",
               "all single-cell roster status is not explicit")
  expect_equal(result$summary$unresolved_samples, 0L,
               "single-cell samples remained unresolved")
  expect_equal(result$summary$eligible_expression_samples, 0L,
               "single-cell samples became eligible")
  expect_equal(result$summary$excluded_other_assay_samples, 3L,
               "single-cell samples were not excluded")
  expect(all(result$audit$status == "explicitly_out_of_scope_assay"),
         "single-cell samples were not classified as out of scope")
  expect(all(grepl("sample_out_of_scope_assay=single cell",
                   result$audit$direct_evidence, fixed = TRUE)),
         "single-cell evidence was not recorded")
  expect(grepl("excluded_assay_evidence=single cell", result$detail,
               fixed = TRUE),
         "all-out-of-scope roster detail omitted the exclusion evidence")
  expect(!isTRUE(result$valid), "an all-out-of-scope roster was accepted")
  message <- owner$series_soft_assay_roster_error_message(result)
  expect(grepl("found no eligible bulk-expression samples", message,
               fixed = TRUE),
         "all-out-of-scope error message is not explicit")
  expect(grepl("explicitly outside the supported bulk-expression scope",
               message, fixed = TRUE),
         "all-out-of-scope error message omitted the scope explanation")
  expect(!grepl("conflict-free eligible expression roster", message,
                fixed = TRUE),
         "all-out-of-scope error message kept the generic unresolved wording")
})

run_test("mixed bulk and single-cell series narrow to the eligible bulk roster", function() {
  accessions <- c("GSM9000001", "GSM9000002")
  metadata <- data.frame(
    geo_accession = accessions,
    title = c("bulk control", "single-cell pilot"),
    library_strategy = c("RNA-Seq", "RNA-Seq"),
    library_source = c("transcriptomic", "transcriptomic single cell"),
    library_selection = c("cDNA", "cDNA"),
    stringsAsFactors = FALSE
  )
  result <- owner$classify_series_soft_sample_assay_roster(
    metadata, series_roster(accessions)
  )
  expect(isTRUE(result$valid), "mixed series roster was rejected")
  expect_equal(result$status, "accepted_eligible_expression_roster",
               "mixed series roster status changed")
  expect_equal(result$summary$eligible_expression_samples, 1L,
               "bulk sample was not eligible")
  expect_equal(result$summary$excluded_other_assay_samples, 1L,
               "single-cell sample was not excluded")
  expect_equal(result$summary$unresolved_samples, 0L,
               "mixed series retained an unresolved sample")
  expect(result$audit$status[[1L]] == "eligible_bulk_expression" &&
           result$audit$status[[2L]] == "explicitly_out_of_scope_assay",
         "mixed series sample statuses changed")
})

run_test("conflicting single-cell and structured bulk evidence stays unresolved", function() {
  metadata <- data.frame(
    geo_accession = "GSM9000003",
    title = "scRNA-seq pilot",
    library_strategy = "RNA-Seq",
    library_source = "transcriptomic",
    library_selection = "cDNA",
    stringsAsFactors = FALSE
  )
  result <- owner$classify_series_soft_sample_assay_roster(
    metadata, series_roster("GSM9000003")
  )
  expect_equal(result$audit$status, "unresolved",
               "conflicting single-cell evidence was resolved")
  expect(isTRUE(result$audit$conflict),
         "conflicting single-cell evidence was not marked as a conflict")
})

cat("\nScientific contract summary\n")
cat("tests_passed=", passed, " tests_failed=", failed, "\n", sep = "")
if (failed) quit(save = "no", status = 1L)
cat("CURRENT_SCIENTIFIC_CONTRACT_TESTS_PASS\n")
