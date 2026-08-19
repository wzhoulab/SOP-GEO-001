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

run_test("stale matrix/header identity is rejected before scale interpretation", function() {
  invalid <- parsed
  invalid$expression_headers[[1L]] <- "GSMX"
  error <- tryCatch({ owner$derive_matrix_integrity_fact(invalid, mapping_fact, "PR-02"); NULL },
                    error = identity)
  expect(inherits(error, "sop_geo_matrix_integrity_invalidity"),
         "stale matrix/header identity was accepted")
})

cat("\nScientific contract summary\n")
cat("tests_passed=", passed, " tests_failed=", failed, "\n", sep = "")
if (failed) quit(save = "no", status = 1L)
cat("CURRENT_SCIENTIFIC_CONTRACT_TESTS_PASS\n")
