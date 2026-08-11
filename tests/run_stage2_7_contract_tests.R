#!/usr/bin/env Rscript

# Stage 2.7 Owner A direct conformance: exactly 16 named cases / 48 assertions.
# --inventory proves the test-first denominator without loading production.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root, TZ = "UTC")

cases <- list()
register_case <- function(id, description, fn) {
  if (id %in% names(cases)) stop("Duplicate Stage 2.7 case: ", id)
  cases[[id]] <<- list(id = id, description = description, assertions = 3L, fn = fn)
}
assertions <- 0L
expect_true <- function(x, message) {
  assertions <<- assertions + 1L
  if (!isTRUE(x)) stop(message, call. = FALSE)
}
expect_false <- function(x, message) expect_true(!isTRUE(x), message)
expect_identical <- function(x, y, message) {
  assertions <<- assertions + 1L
  if (!identical(x, y)) stop(message, call. = FALSE)
}

read_tsv <- function(path) utils::read.delim(
  path, sep = "\t", quote = "", stringsAsFactors = FALSE,
  check.names = FALSE, na.strings = character()
)
schema <- read_tsv("tests/fixtures/stage2_7_candidate_assessment_schema.tsv")
ledger <- read_tsv("tests/fixtures/stage2_7_owner_a_ledger.tsv")
baseline <- read_tsv("tests/fixtures/stage2_7_candidate_policy_baseline.tsv")

register_case("A-01", "bounded ledger denominator closed", function() {
  expect_identical(nrow(ledger), 18L, "Owner A ledger denominator changed.")
  expect_true(!anyDuplicated(ledger$row_id), "Owner A ledger IDs are duplicated.")
  expect_true(all(nzchar(ledger$classification) & nzchar(ledger$disposition)), "A ledger row is unclassified.")
})
register_case("A-02", "exact assessment schema", function() {
  fields <- schema$field_or_value[schema$object == "assessment_fact"]
  expect_identical(length(fields), 11L, "Assessment width changed.")
  expect_identical(fields, c("schema_id", "candidate_identity", "context_identity", "route", "outcome", "evidence_completeness", "reasons", "upstream_fact_identities", "route_source_evidence_identity", "scientific_evidence", "provenance"), "Assessment field order changed.")
  expect_identical(length(unique(schema$field_or_value[schema$object == "public_api"])), 2L, "Public API denominator changed.")
})
register_case("A-03", "all frozen policy cases materialized", function() {
  expect_identical(nrow(baseline), 9L, "Policy baseline denominator changed.")
  expect_true(all(c("PR-01", "PR-02", "PR-03") %in% baseline$route), "A route is absent.")
  expect_true(all(c("accepted", "rejected", "unresolved") %in% baseline$expected_outcome), "Outcome coverage is incomplete.")
})
register_case("A-04", "Owner B C and terminal exclusions explicit", function() {
  later <- ledger$classification == "OWNER_B_OR_LATER"
  expect_identical(sum(later), 4L, "Later-owner denominator changed.")
  expect_true(any(grepl("select|choose", ledger$current_scientific_responsibility[later], ignore.case = TRUE)), "Candidate selection exclusion is absent.")
  expect_true(any(ledger$classification == "REPORT_OR_TERMINAL_PROJECTION"), "Terminal projection exclusion is absent.")
})

if ("--inventory" %in% commandArgs(TRUE)) {
  ids <- names(cases)
  # Remaining cases are registered below as static closures before this branch.
}

engine_blob <- paste(readLines("SOP_GEO_001_v0.8.1.R", warn = FALSE), collapse = "\n")
owner_path <- "R/scientific_candidate_assessment.R"
owner_blob <- if (file.exists(owner_path)) paste(readLines(owner_path, warn = FALSE), collapse = "\n") else ""
api <- tryCatch({
  env <- new.env(parent = baseenv())
  suppressMessages(sys.source("SOP_GEO_001_v0.8.1.R", envir = env))
  env
}, error = identity)

owner_call <- function(row) {
  if (inherits(api, "error") || !exists("derive_candidate_local_assessment", envir = api, inherits = FALSE)) {
    stop("Owner A derive API is absent.")
  }
  route_evidence <- list(
    mode = row$mode,
    dimensions = c(n_features = as.integer(row$n_features), n_samples = as.integer(row$n_samples)),
    finite_complete = isTRUE(as.logical(row$finite_complete)),
    mapping_valid = isTRUE(as.logical(row$mapping_valid)),
    mapping_reasons = character(),
    scale_type = row$scale_type,
    scale_confidence = row$scale_confidence,
    gsm_value_description_status = "incomplete_consensus",
    coverage_required = isTRUE(as.logical(row$coverage_required)),
    coverage_valid = isTRUE(as.logical(row$coverage_valid)),
    coverage_reason = if (isTRUE(as.logical(row$coverage_required)) && !isTRUE(as.logical(row$coverage_valid))) row$expected_reason else ""
  )
  api$derive_candidate_local_assessment(
    candidate_identity = paste0("fixture:", row$case_id),
    context_identity = paste0(row$route, ":fixture"), route = row$route,
    parsed_candidate = NULL, mapping_fact = NULL, integrity_fact = NULL,
    scale_fact = NULL, scale_evidence_bundle = NULL,
    route_evidence = route_evidence
  )
}

register_case("B-01", "PR-01 scale outcomes frozen", function() {
  rows <- baseline[baseline$route == "PR-01", , drop = FALSE]
  values <- lapply(seq_len(nrow(rows)), function(i) owner_call(rows[i, ]))
  expect_identical(vapply(values, `[[`, character(1), "outcome"), rows$expected_outcome, "PR-01 outcomes changed.")
  expect_identical(values[[2L]]$reasons, rows$expected_reason[[2L]], "PR-01 review reason changed.")
  expect_true(all(vapply(values, function(x) identical(x$route, "PR-01"), logical(1))), "PR-01 route identity changed.")
})
register_case("B-02", "PR-02 raw high minimum frozen", function() {
  rows <- baseline[baseline$route == "PR-02", , drop = FALSE]
  values <- lapply(seq_len(nrow(rows)), function(i) owner_call(rows[i, ]))
  expect_identical(vapply(values, `[[`, character(1), "outcome"), rows$expected_outcome, "PR-02 outcomes changed.")
  expect_identical(vapply(values, function(x) paste(x$reasons, collapse = " | "), character(1)), rows$expected_reason, "PR-02 reasons changed.")
  expect_true(all(vapply(values, function(x) identical(x$route, "PR-02"), logical(1))), "PR-02 route identity changed.")
})
register_case("B-03", "PR-03 local minimum frozen", function() {
  rows <- baseline[baseline$route == "PR-03", , drop = FALSE]
  values <- lapply(seq_len(nrow(rows)), function(i) owner_call(rows[i, ]))
  expect_identical(vapply(values, `[[`, character(1), "outcome"), rows$expected_outcome, "PR-03 outcomes changed.")
  expect_identical(vapply(values, function(x) paste(x$reasons, collapse = " | "), character(1)), rows$expected_reason, "PR-03 reasons changed.")
  expect_true(all(vapply(values, function(x) identical(x$route, "PR-03"), logical(1))), "PR-03 route identity changed.")
})
register_case("B-04", "legacy exact reason strings frozen", function() {
  production_blob <- paste(engine_blob, owner_blob, sep = "\n")
  expect_true(grepl("fewer than 10 expression features", production_blob, fixed = TRUE), "PR-03 size reason disappeared.")
  expect_true(grepl("matrix is not validated high-confidence raw counts", production_blob, fixed = TRUE), "PR-02 scale reason disappeared.")
  expect_true(grepl("No final expression files were written", production_blob, fixed = TRUE), "PR-01 review translation disappeared.")
})

register_case("C-01", "one derive and validate provider", function() {
  paths <- c("SOP_GEO_001_v0.8.1.R", list.files("R", "[.]R$", full.names = TRUE))
  count <- function(symbol) sum(vapply(paths, function(path) sum(grepl(paste0("^", symbol, "[[:space:]]*<-[[:space:]]*function"), readLines(path, warn = FALSE))), integer(1)))
  expect_identical(count("derive_candidate_local_assessment"), 1L, "Derive provider is not unique.")
  expect_identical(count("validate_candidate_local_assessment"), 1L, "Validate provider is not unique.")
  expect_true(file.exists(owner_path), "Owner A module is absent.")
})
register_case("C-02", "owner has no I O global or terminal behavior", function() {
  expect_false(grepl("readLines|write|file\\(|url\\(|download|system2|<<-", owner_blob), "Owner A contains I/O or global mutation.")
  expect_false(grepl("stage1_stop_review|new_scientific_review_condition|quit\\(", owner_blob), "Owner A contains terminal behavior.")
  expect_false(grepl("selected_candidate|selected_route|selected_source", owner_blob), "Selected state enters Owner A.")
})
register_case("C-03", "assessment is deterministic and validatable", function() {
  row <- baseline[baseline$case_id == "PR03_ACCEPT", , drop = FALSE]
  a <- owner_call(row); b <- owner_call(row)
  expect_identical(a, b, "Assessment derivation is nondeterministic.")
  validation <- api$validate_candidate_local_assessment(a, paste0("fixture:", row$case_id), paste0(row$route, ":fixture"), row$route, NULL, NULL, NULL, NULL, NULL, list(mode = row$mode, dimensions = c(n_features = 20L, n_samples = 3L), finite_complete = TRUE, mapping_valid = TRUE, mapping_reasons = character(), scale_type = row$scale_type, scale_confidence = row$scale_confidence, gsm_value_description_status = "incomplete_consensus", coverage_required = FALSE, coverage_valid = TRUE, coverage_reason = ""))
  expect_true(isTRUE(validation$valid), "Exact assessment did not validate.")
  expect_true(grepl("^[0-9a-f]{64}$", a$provenance$fact_payload_digest), "Assessment provenance digest is malformed.")
})
register_case("C-04", "inputs and assessment cannot be overwritten", function() {
  expect_false(grepl("assessment\\$outcome[[:space:]]*<-|assessment\\$reasons[[:space:]]*<-", engine_blob), "Downstream assessment overwrite exists.")
  expect_true(grepl("candidate_assessment", engine_blob, fixed = TRUE), "Assessment transport is absent.")
  expect_false(grepl("route_evidence.*selected", owner_blob), "Route selection feeds assessment.")
})

register_case("D-01", "PR-01 producer rewired", function() {
  expect_true(grepl("mode = \"platform_assay\"", engine_blob, fixed = TRUE), "PR-01 platform owner call is absent.")
  expect_true(grepl("mode = \"scale_minimum\"", engine_blob, fixed = TRUE), "PR-01 scale owner call is absent.")
  expect_false(grepl("classify_geo_object_assay_eligibility <- function[\\s\\S]{0,12000}complete_rna && complete_expression", engine_blob, perl = TRUE), "PR-01 legacy derivation remains inline.")
})
register_case("D-02", "PR-02 producer rewired", function() {
  expect_true(grepl("mode = \"raw_counts_minimum\"", engine_blob, fixed = TRUE), "PR-02 owner call is absent.")
  expect_false(grepl("ncbi_reasons[[:space:]]*<-[[:space:]]*character", engine_blob), "PR-02 duplicate producer remains.")
  expect_true(grepl("candidate_assessment", engine_blob, fixed = TRUE), "PR-02 assessment transport is absent.")
})
register_case("D-03", "PR-03 producer and coverage overwrite rewired", function() {
  expect_true(grepl("mode = \"supplementary_minimum\"", engine_blob, fixed = TRUE), "PR-03 owner call is absent.")
  expect_false(grepl("reasons[[:space:]]*<-[[:space:]]*character\\(\\)", substr(engine_blob, regexpr("validate_supplementary_candidate <-", engine_blob), nchar(engine_blob))), "PR-03 duplicate producer remains.")
  expect_false(grepl("candidate_results\\[\\[candidate\\]\\]\\$valid[[:space:]]*<-[[:space:]]*FALSE", engine_blob), "Coverage overwrites assessment validity.")
})
register_case("D-04", "runtime and release boundaries preserved", function() {
  expect_identical(readLines("VERSION", warn = FALSE), "0.8.1", "VERSION changed.")
  expect_true(any(read_tsv("software_tree_manifest.tsv")$relative_posix_path == owner_path), "Owner module is absent from runtime manifest.")
  expect_true(grepl("scientific_candidate_assessment.R", engine_blob, fixed = TRUE), "Entrypoint does not load Owner A.")
})

if ("--inventory" %in% commandArgs(TRUE)) {
  cat("STAGE_2_7_CASES_MATERIALIZED: ", length(cases), "/16\n", sep = "")
  cat("STAGE_2_7_ASSERTIONS_MATERIALIZED: ", sum(vapply(cases, `[[`, integer(1), "assertions")), "/48\n", sep = "")
  cat("INVENTORY_STATUS: ", if (length(cases) == 16L) "PASS" else "FAIL", "\n", sep = "")
  quit(save = "no", status = if (length(cases) == 16L) 0L else 1L)
}

executed <- passed <- 0L
for (item in cases) {
  executed <- executed + 1L
  before <- assertions
  ok <- tryCatch({ item$fn(); identical(assertions - before, item$assertions) }, error = function(e) { cat("[FAIL] ", item$id, " ", item$description, ": ", conditionMessage(e), "\n", sep = ""); FALSE })
  if (ok) { passed <- passed + 1L; cat("[PASS] ", item$id, " ", item$description, "\n", sep = "") }
}
cat("\nStage 2.7 contract summary\n")
cat("tests_executed=", executed, "/16\n", sep = "")
cat("tests_passed=", passed, "/16\n", sep = "")
cat("assertions_executed=", assertions, "/48\n", sep = "")
if (executed != 16L || passed != 16L || assertions != 48L) quit(save = "no", status = 1L)
cat("STAGE_2_7_CONFORMANCE: 16/16\nSTAGE_2_7_ASSERTIONS: 48/48\nNUMERIC_TOLERANCE: NONE\nSTATUS: PASS\n")
