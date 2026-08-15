#!/usr/bin/env Rscript

# Frozen Stage 2.2 contract-substrate conformance: exactly 27 independent cases.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root, TZ = "UTC")

source("tests/lib/stage2_2_contract_helpers.R", local = TRUE)

args <- commandArgs(TRUE)
baseline_mode <- identical(args, "--baseline-validator-matrix")
engine_path <- Sys.getenv(
  "SOP_GEO_TEST_ENGINE_PATH", unset = "SOP_GEO_001_v0.9.0.R"
)
api <- stage2_2_load_api(engine_path)

validate_matrix <- function(matrix) {
  for (i in seq_len(nrow(matrix))) {
    stage2_2_expect_identical(
      matrix$observed[[i]], matrix$expected[[i]],
      paste0("Validator matrix mismatch for ", matrix$id[[i]], ": ",
             matrix$diagnostic[[i]])
    )
  }
  matrix
}

if (baseline_mode) {
  matrix <- validate_matrix(stage2_2_validator_matrix(api))
  for (i in seq_len(nrow(matrix))) {
    cat(paste(
      matrix$id[[i]], matrix$expected[[i]], matrix$observed[[i]],
      ifelse(is.na(matrix$condition_class[[i]]), "NA", matrix$condition_class[[i]]),
      ifelse(is.na(matrix$diagnostic[[i]]), "NA", matrix$diagnostic[[i]]),
      sep = "\t"
    ), "\n", sep = "")
  }
  cat("BASELINE_VALIDATOR_MATRIX: ", nrow(matrix), "/", nrow(matrix), " PASS\n", sep = "")
  quit(save = "no", status = 0L, runLast = FALSE)
}

tests_run <- 0L
tests_passed <- 0L
run_test <- function(id, description, fn) {
  tests_run <<- tests_run + 1L
  passed <- tryCatch({ fn(); TRUE }, error = function(e) {
    cat("[FAIL] ", id, " ", description, ": ", conditionMessage(e), "\n", sep = "")
    FALSE
  })
  if (passed) {
    tests_passed <<- tests_passed + 1L
    cat("[PASS] ", id, " ", description, "\n", sep = "")
  }
}

module_paths <- c(
  machine_contract = "R/machine_contract.R",
  terminal_contract = "R/terminal_contract.R",
  lifecycle_terminal_decision = "R/lifecycle_terminal_decision.R",
  machine_records = "R/machine_records.R",
  machine_records_io = "R/machine_records_io.R"
)
engine_lines <- readLines(engine_path, warn = FALSE)
engine_blob <- paste(engine_lines, collapse = "\n")
read_blob <- function(path) paste(readLines(path, warn = FALSE), collapse = "\n")
binding_count <- function(symbol) {
  paths <- c(engine_path, module_paths, "R/cli_contract.R")
  sum(vapply(paths[file.exists(paths)], function(path) {
    sum(grepl(paste0("^", symbol, "[[:space:]]*<-"), readLines(path, warn = FALSE)))
  }, integer(1)))
}

a_symbols <- c(
  "MACHINE_RECORD_SCHEMA_VERSION", "CURRENT_SCRIPT_FILENAME",
  "RUN_MANIFEST_COLUMNS", "QC_SUMMARY_COLUMNS", "CONFIGURATION_SNAPSHOT_COLUMNS",
  "ARTIFACT_INVENTORY_COLUMNS", "CORE_QC_CHECKS", "CORE_QC_CATEGORIES",
  "CONFIGURATION_SNAPSHOT_KEYS", "RUN_STATUS_VALUES",
  "OVERALL_QC_STATUS_VALUES", "ACTION_REQUIRED_VALUES", "QC_STATUS_VALUES",
  "ARTIFACT_ROLE_VALUES"
)
b_symbols <- c(
  "condition_call_details", "condition_diagnostic_fields",
  "is_dependency_failure_condition", "new_stage1_review_condition",
  "stage1_stop_review", "derive_overall_qc_status",
  "new_scientific_review_condition", "pipeline_failure_classification",
  "classify_failure_record", "classify_failure_record_safely",
  "action_required_text"
)
c1_symbols <- c(
  "machine_scalar", "machine_optional_scalar", "format_machine_timestamp",
  "is_relative_posix_path", "machine_values_are_safe", "build_qc_summary",
  "build_failure_qc_summary", "build_run_manifest_record",
  "artifact_role_for_path", "artifact_data_level_for_path",
  "artifact_description_for_path", "artifact_is_required"
)
c2_symbols <- c(
  "write_canonical_tsv", "read_canonical_tsv", "sha256_file_machine",
  "build_artifact_inventory", "validate_machine_record_schema"
)

run_test("A-01", "immutable binding values match the frozen baseline", function() {
  expected <- read.delim(
    "tests/fixtures/stage2_2_a_binding_baseline.tsv", sep = "\t", quote = "",
    stringsAsFactors = FALSE, check.names = FALSE
  )
  stage2_2_expect_identical(expected$symbol, a_symbols, "A binding set/order changed.")
  for (i in seq_len(nrow(expected))) {
    value <- get(expected$symbol[[i]], api, inherits = FALSE)
    stage2_2_expect_identical(typeof(value), expected$type[[i]], "A type changed.")
    stage2_2_expect_identical(paste(class(value), collapse = ","), expected$class[[i]], "A class changed.")
    stage2_2_expect_identical(length(value), as.integer(expected$length[[i]]), "A length changed.")
    stage2_2_expect_identical(sum(is.na(value)), as.integer(expected$missing_count[[i]]), "A missingness changed.")
    stage2_2_expect_identical(
      stage2_2_binding_digest(api, value), expected$canonical_sha256[[i]],
      paste("A value/order digest changed for", expected$symbol[[i]])
    )
  }
})

run_test("A-02", "immutable owner is side-effect-free", function() {
  stage2_2_expect_true(file.exists(module_paths[["machine_contract"]]), "machine_contract module is absent.")
  blob <- read_blob(module_paths[["machine_contract"]])
  forbidden <- c("Sys.getenv", "path.expand", "getwd(", "file.", "system(", "system2(",
                 "Sys.time", "runif(", "library(", "require(", "download")
  stage2_2_expect_true(!any(vapply(forbidden, grepl, logical(1), x = blob, fixed = TRUE)),
                       "machine_contract performs a forbidden evaluation/effect.")
  isolated <- new.env(parent = baseenv()); sys.source(module_paths[["machine_contract"]], isolated)
  stage2_2_expect_identical(
    sort(ls(isolated)), sort(setdiff(a_symbols, "CURRENT_SCRIPT_FILENAME")),
    "machine_contract exports changed."
  )
})

run_test("A-03", "every immutable binding has one production owner", function() {
  ledger <- read.delim(
    "tests/fixtures/stage2_2_symbol_owner_ledger.tsv", sep = "\t", quote = "",
    stringsAsFactors = FALSE, check.names = FALSE
  )
  required_columns <- c(
    "symbol_or_binding", "baseline_owner", "final_owner", "disposition",
    "responsibility_class", "production_callers", "forbidden_dependencies",
    "baseline_semantics_digest_or_fixture"
  )
  stage2_2_expect_identical(names(ledger), required_columns, "Owner-ledger schema changed.")
  stage2_2_expect_identical(anyDuplicated(ledger$symbol_or_binding), 0L,
                            "Owner ledger contains a duplicate item.")
  expected_moves <- c(a_symbols, b_symbols, c1_symbols, c2_symbols)
  stage2_2_expect_identical(
    sort(ledger$symbol_or_binding[ledger$disposition == "MOVE"]), sort(expected_moves),
    "Owner-ledger MOVE set changed."
  )
  for (symbol in a_symbols) {
    stage2_2_expect_identical(binding_count(symbol), 1L, paste("Binding count changed for", symbol))
    owner_text <- if (identical(symbol, "CURRENT_SCRIPT_FILENAME")) {
      engine_lines
    } else {
      readLines(module_paths[["machine_contract"]], warn = FALSE)
    }
    stage2_2_expect_true(any(grepl(paste0("^", symbol, "[[:space:]]*<-"), owner_text)),
                         paste("Wrong owner for", symbol))
  }
})

run_test("A-04", "excluded constants remain outside immutable owner", function() {
  blob <- read_blob(module_paths[["machine_contract"]])
  excluded <- c("PIPELINE_NAME", "CLI_USAGE", "LAB_PROJECT_ROOT",
                "ANNOTATION_REFERENCE_ROOT", "SOFTWARE_TREE_MANIFEST_FILENAME",
                "DEPENDENCY_WORKER_SCHEMA", "STAGE1_SCHEMA_ID")
  stage2_2_expect_true(!any(vapply(excluded, grepl, logical(1), x = blob, fixed = TRUE)),
                       "Excluded constant entered machine_contract.")
  stage2_2_expect_true(all(vapply(excluded, grepl, logical(1), x = engine_blob, fixed = TRUE)),
                       "An excluded constant left the entry owner.")
})

run_test("A-05", "runtime manifest and verified load order are exact", function() {
  manifest <- read.delim("software_tree_manifest.tsv", sep = "\t", quote = "",
                         stringsAsFactors = FALSE, check.names = FALSE)
  expected <- c("R/canonical_gsm_identity.R", "R/cli_contract.R", "R/lifecycle_terminal_decision.R", "R/machine_contract.R", "R/machine_records.R",
                "R/machine_records_io.R", "R/scientific_aggregate_consistency.R",
                "R/scientific_candidate_assessment.R",
                "R/scientific_gsm_mapping.R", "R/scientific_matrix_integrity.R", "R/scientific_population_units.R",
                "R/scientific_route_source_resolution.R",
                "R/scientific_scale_authority.R",
                "R/terminal_contract.R",
                basename(engine_path), "dependency_manifest.tsv")
  stage2_2_expect_identical(manifest$relative_posix_path, expected, "Runtime manifest set/order changed.")
  load_order <- c("R/machine_contract.R", "R/terminal_contract.R",
                  "R/machine_records.R", "R/machine_records_io.R",
                  "R/canonical_gsm_identity.R", "R/scientific_population_units.R",
                  "R/scientific_gsm_mapping.R", "R/cli_contract.R",
                  "R/scientific_matrix_integrity.R",
                  "R/scientific_scale_authority.R",
                  "R/scientific_candidate_assessment.R",
                  "R/scientific_aggregate_consistency.R",
                  "R/scientific_route_source_resolution.R",
                  "R/lifecycle_terminal_decision.R")
  positions <- vapply(load_order, function(path) regexpr(path, engine_blob, fixed = TRUE)[[1L]], integer(1))
  stage2_2_expect_true(all(positions > 0L) && identical(order(positions), seq_along(positions)),
                       "Verified module load order changed.")
  verification_position <- regexpr(
    "SOFTWARE_RUNTIME <- initialize_software_runtime()", engine_blob, fixed = TRUE
  )[[1L]]
  load_position <- regexpr("for (module_relative_path in c(", engine_blob, fixed = TRUE)[[1L]]
  stage2_2_expect_true(verification_position > 0L && verification_position < load_position,
                       "A module can load before software-tree verification.")
})

run_test("A-06", "delivery identity and formal entry remain unchanged", function() {
  manifest <- read.delim("software_tree_manifest.tsv", sep = "\t", quote = "",
                         stringsAsFactors = FALSE, check.names = FALSE)
  entry_rows <- which(manifest$role == "R_ENTRYPOINT")
  stage2_2_expect_identical(length(entry_rows), 1L, "Formal entry is not unique.")
  entry <- manifest[entry_rows[[1L]], , drop = FALSE]
  stage2_2_expect_identical(
    entry$relative_posix_path[[1L]], engine_path,
    "Current formal entrypoint changed."
  )
  stage2_2_expect_identical(
    entry$sha256[[1L]], api$software_sha256_file(engine_path),
    "Current formal entrypoint hash is not manifest-bound."
  )
})

run_test("A-07", "HOME and annotation evaluation remain entry-owned", function() {
  blob <- read_blob(module_paths[["machine_contract"]])
  stage2_2_expect_true(!grepl("HOME|Sys.getenv|ANNOTATION_REFERENCE_ROOT", blob),
                       "Immutable owner captures environment state.")
  stage2_2_expect_true(grepl("LAB_PROJECT_ROOT <- file.path(path.expand", engine_blob, fixed = TRUE) &&
                       grepl("ANNOTATION_REFERENCE_ROOT <- Sys.getenv", engine_blob, fixed = TRUE),
                       "Accepted environment evaluation moved or changed.")
})

classification_fields <- c("run_status", "failure_stage", "failure_reason_code", "action_required_code", "note")
classification <- function(reason, requested = NULL, error = NULL) {
  api$classify_failure_record(reason, requested_status = requested, error = error)
}

run_test("B-01", "terminal classification fixtures remain exact", function() {
  cases <- list(
    review = list("review", "STOPPED_FOR_REVIEW", NULL,
                  c("STOPPED_FOR_REVIEW", "SCIENTIFIC_REVIEW", "SCIENTIFIC_REVIEW_REQUIRED", "MANUAL_SCIENTIFIC_REVIEW")),
    external = list("Could not resolve host", NULL, NULL,
                    c("FAILED", "EXTERNAL_ACCESS", "EXTERNAL_ACCESS_FAILURE", "RERUN_AFTER_EXTERNAL_ACCESS_RECOVERY")),
    environment = list("Required package namespace unavailable", NULL, NULL,
                       c("FAILED", "ENVIRONMENT_SETUP", "ENVIRONMENT_FAILURE", "RERUN_AFTER_ENVIRONMENT_FIX")),
    output = list("Required output validation failed", NULL, NULL,
                  c("FAILED", "OUTPUT_VALIDATION", "REQUIRED_OUTPUT_VALIDATION_FAILED", "CONTACT_MAINTAINER")),
    generic = list("Synthetic arithmetic defect", NULL, NULL,
                   c("FAILED", "PIPELINE_EXECUTION", "PIPELINE_ERROR", "CONTACT_MAINTAINER"))
  )
  for (case in cases) {
    observed <- classification(case[[1L]], case[[2L]], case[[3L]])
    stage2_2_expect_identical(unname(unlist(observed[1:4])), case[[4L]], "Classification fields changed.")
    stage2_2_expect_identical(names(observed), classification_fields, "Classification shape changed.")
  }
})

run_test("B-02", "dependency and review precedence remain exact", function() {
  dependency_review <- structure(
    list(message = "review", call = quote(loadNamespace("missing")), reason_code = "REVIEW"),
    class = c("sop_geo_stage1_scientific_review", "sop_geo_scientific_review_stop",
              "packageNotFoundError", "error", "condition")
  )
  observed <- classification("review", "STOPPED_FOR_REVIEW", dependency_review)
  stage2_2_expect_identical(observed$failure_stage, "ENVIRONMENT_SETUP", "Dependency precedence changed.")
  stage2_2_expect_identical(
    api$derive_overall_qc_status("SUCCESS", c("PASS", "PASS_WITH_NOTE")),
    "PASS_WITH_NOTE", "Overall-QC precedence changed."
  )
})

run_test("B-03", "classifier fail-safe remains exact", function() {
  original <- simpleError("original")
  classifier_error <- simpleError("classifier failed")
  observed <- api$classify_failure_record_safely(
    "original", error = original, classifier_fn = function(...) stop(classifier_error)
  )
  stage2_2_expect_identical(observed$classification, api$pipeline_failure_classification(),
                            "Classifier fallback changed.")
  stage2_2_expect_identical(observed$original_error, original, "Original condition was not retained.")
  stage2_2_expect_identical(observed$classifier_error, classifier_error, "Classifier diagnostic changed.")
  noncallable <- api$classify_failure_record_safely("original", classifier_fn = NULL)
  stage2_2_expect_identical(noncallable$classification, api$pipeline_failure_classification(),
                            "Non-callable classifier fallback changed.")
  returned_condition <- api$classify_failure_record_safely(
    "original", classifier_fn = function(...) simpleError("returned malformed condition")
  )
  stage2_2_expect_identical(
    returned_condition$classification, api$pipeline_failure_classification(),
    "Returned malformed condition fallback changed."
  )
})

run_test("B-04", "product exit namespace remains exact", function() {
  stage2_2_expect_identical(api$parse_cli_args("--help")$status, 0L, "Help status changed.")
  stage2_2_expect_identical(api$parse_cli_args(character())$status, 2L, "CLI-error status changed.")
  body_blob <- paste(deparse(body(api$cli_entry)), collapse = "\n")
  stage2_2_expect_true(grepl("invisible(0L)", body_blob, fixed = TRUE) &&
                       grepl("invisible(2L)", body_blob, fixed = TRUE) &&
                       grepl("invisible(3L)", body_blob, fixed = TRUE),
                       "CLI exit mapping changed.")
})

run_test("B-05", "launcher-only exits and passthrough evidence remain exact", function() {
  launcher <- readLines("tests/run_current_launcher_contract_tests.sh", warn = FALSE)
  stage2_2_expect_true(any(grepl("engine exit 0 is preserved", launcher, fixed = TRUE)) &&
                       any(grepl("engine exit 3 is preserved", launcher, fixed = TRUE)) &&
                       any(grepl("exit 126", launcher, fixed = TRUE)) &&
                       any(grepl("exit 127", launcher, fixed = TRUE)),
                       "Launcher exit evidence changed.")
})

run_test("B-06", "review constructors remain distinct and exact", function() {
  stage1 <- api$new_stage1_review_condition("UNIT_REVIEW", "detail", provenance_reason = "source")
  compatibility <- api$new_scientific_review_condition("detail")
  stage2_2_expect_true(!identical(api$new_stage1_review_condition, api$new_scientific_review_condition),
                       "Review constructors were merged or aliased.")
  stage2_2_expect_identical(stage1$reason_code, "UNIT_REVIEW", "Stage 1 reason code changed.")
  stage2_2_expect_identical(stage1$provenance_reason, "source", "Stage 1 provenance changed.")
  stage2_2_expect_true(inherits(stage1, "sop_geo_stage1_scientific_review") &&
                       !inherits(compatibility, "sop_geo_stage1_scientific_review") &&
                       inherits(compatibility, "sop_geo_scientific_review_stop"),
                       "Review constructor classes changed.")
})

run_test("B-07", "recognized raw-message families remain exact", function() {
  expected <- c(
    "HTTP 503" = "EXTERNAL_ACCESS", "network connection" = "EXTERNAL_ACCESS",
    "package install unavailable" = "ENVIRONMENT_SETUP",
    "canonical record invalid" = "OUTPUT_VALIDATION",
    "other defect" = "PIPELINE_EXECUTION"
  )
  observed <- vapply(names(expected), function(reason) classification(reason)$failure_stage, character(1))
  stage2_2_expect_identical(unname(observed), unname(expected), "Raw-message classification changed.")
})

run_test("B-08", "CLI byte and stream evidence remains active", function() {
  launcher <- readLines("tests/run_current_launcher_contract_tests.sh", warn = FALSE)
  engineering <- readLines("tests/run_current_engineering_contract_tests.R", warn = FALSE)
  stage2_2_expect_true(any(grepl("stdout and stderr are byte-transparent", launcher, fixed = TRUE)) &&
                       any(grepl("structured CLI statuses are process-accurate", engineering, fixed = TRUE)),
                       "Raw CLI byte/stream evidence was disconnected.")
  help <- capture.output(status <- api$cli_entry("--help"))
  stage2_2_expect_identical(status, 0L, "Direct help exit changed.")
  stage2_2_expect_identical(help, api$CLI_USAGE, "Direct help bytes/lines changed.")
})

run_test("B-09", "terminal symbols have one unique owner", function() {
  for (symbol in b_symbols) {
    stage2_2_expect_identical(binding_count(symbol), 1L, paste("Binding count changed for", symbol))
    stage2_2_expect_true(any(grepl(paste0("^", symbol, "[[:space:]]*<-"),
                                      readLines(module_paths[["terminal_contract"]], warn = FALSE))),
                         paste("Wrong terminal owner for", symbol))
  }
})

run_test("B-10", "status reason and action projections retain current wording", function() {
  stage2_2_expect_identical(api$action_required_text("NONE"), "None", "NONE text changed.")
  stage2_2_expect_identical(
    api$action_required_text("MANUAL_SCIENTIFIC_REVIEW"),
    "Complete the requested scientific review before rerunning.",
    "Scientific-review action text changed."
  )
  evidence <- paste(readLines("tests/run_current_machine_record_tests.R", warn = FALSE), collapse = "\n")
  stage2_2_expect_true(grepl("Actual failure reason was not persisted", evidence, fixed = TRUE),
                       "Human/machine reason propagation evidence was disconnected.")
})

run_test("C-01", "canonical TSV bytes remain deterministic and exact", function() {
  value <- data.frame(a = c("x", NA_character_, ""), b = c(1L, 2L, 3L),
                      c = c(TRUE, FALSE, TRUE), stringsAsFactors = FALSE)
  first <- tempfile("stage2_2_tsv_first_"); second <- tempfile("stage2_2_tsv_second_")
  on.exit(unlink(c(first, second), force = TRUE), add = TRUE)
  api$write_canonical_tsv(value, first); api$write_canonical_tsv(value, second)
  a <- readBin(first, "raw", n = file.info(first)$size)
  b <- readBin(second, "raw", n = file.info(second)$size)
  stage2_2_expect_identical(a, b, "Canonical TSV serialization is not deterministic.")
  stage2_2_expect_true(tail(a, 1L) == as.raw(10L) && grepl("\nNA\t", rawToChar(a), fixed = TRUE),
                       "Canonical TSV LF/NA behavior changed.")
})

run_test("C-02", "Stage 1 logical TSV remains separate", function() {
  stage2_2_expect_identical(binding_count("stage1_write_tsv"), 1L, "Stage 1 TSV owner changed.")
  stage2_2_expect_true(grepl("stage1_write_tsv <- function", engine_blob, fixed = TRUE) &&
                       !grepl("stage1_write_tsv", read_blob(module_paths[["machine_records_io"]]), fixed = TRUE),
                       "Stage 1 TSV entered machine-record I/O.")
})

run_test("C-03", "Stage 1 JSON remains separate", function() {
  symbols <- c("stage1_json_escape", "stage1_json_encode", "stage1_write_json")
  for (symbol in symbols) stage2_2_expect_identical(binding_count(symbol), 1L, paste("JSON owner changed for", symbol))
  stage2_2_expect_true(!any(vapply(symbols, grepl, logical(1),
                                      x = read_blob(module_paths[["machine_records_io"]]), fixed = TRUE)),
                       "Stage 1 JSON entered machine-record I/O.")
  stage2_2_expect_identical(api$stage1_json_encode(list(a = NULL, b = 1)),
                            "{\n  \"a\": null,\n  \"b\": 1\n}", "Stage 1 JSON bytes changed.")
})

run_test("C-04", "canonical record schemas and bytes remain exact", function() {
  project <- stage2_2_make_project(api); on.exit(unlink(project$root, recursive = TRUE, force = TRUE), add = TRUE)
  records <- api$validate_machine_record_schema(project$root, project$accession)
  stage2_2_expect_identical(names(records), c("run_manifest", "qc_summary", "configuration_snapshot", "artifact_inventory"),
                            "Canonical record set changed.")
  stage2_2_expect_identical(colnames(records$run_manifest), api$RUN_MANIFEST_COLUMNS, "Manifest columns changed.")
  stage2_2_expect_identical(colnames(records$qc_summary), api$QC_SUMMARY_COLUMNS, "QC columns changed.")
  stage2_2_expect_identical(colnames(records$configuration_snapshot), api$CONFIGURATION_SNAPSHOT_COLUMNS,
                            "Configuration columns changed.")
  stage2_2_expect_identical(colnames(records$artifact_inventory), api$ARTIFACT_INVENTORY_COLUMNS,
                            "Inventory columns changed.")
})

run_test("C-05", "accepted direct-validator result remains exact", function() {
  project <- stage2_2_make_project(api); on.exit(unlink(project$root, recursive = TRUE, force = TRUE), add = TRUE)
  observed <- api$validate_machine_record_schema(project$root, project$accession)
  stage2_2_expect_identical(observed$run_manifest$run_status, "SUCCESS", "Validator success result changed.")
  stage2_2_expect_identical(observed$run_manifest$overall_qc_status, "PASS", "Validator QC result changed.")
})

run_test("C-06", "controlled validator matrix preserves enforcement boundaries", function() {
  matrix <- validate_matrix(stage2_2_validator_matrix(api))
  frozen <- read.delim("tests/fixtures/stage2_2_validator_baseline.tsv", sep = "\t", quote = "",
                       stringsAsFactors = FALSE, check.names = FALSE, na.strings = "NA")
  stage2_2_expect_identical(matrix$id, frozen$id, "Validator matrix IDs changed.")
  stage2_2_expect_identical(matrix$expected, frozen$expected, "Validator expected results changed.")
  stage2_2_expect_identical(matrix$observed, frozen$observed, "Validator accept/reject behavior changed.")
  stage2_2_expect_identical(matrix$condition_class, frozen$condition_class, "Validator condition classes changed.")
  stage2_2_expect_identical(matrix$diagnostic, frozen$diagnostic, "Validator diagnostics changed.")
  for (i in seq_len(nrow(matrix))) {
    cat("  [C-06] ", matrix$id[[i]], " => ", matrix$observed[[i]],
        if (!is.na(matrix$diagnostic[[i]])) paste0(" | ", matrix$diagnostic[[i]]) else "", "\n", sep = "")
  }
})

run_test("C-07", "machine modules have no scientific-owner dependency", function() {
  blob <- paste(vapply(module_paths, read_blob, character(1)), collapse = "\n")
  forbidden <- c("stage1_build_expression_units", "stage1_map_sample_headers", "classify_expression_scale",
                 "choose_geo_object", "select_unique_validated_supplementary", "standardize_annotation",
                 "collapse_expression", "build_methods_draft", "build_run_summary")
  stage2_2_expect_true(!any(vapply(forbidden, grepl, logical(1), x = blob, fixed = TRUE)),
                       "A machine module depends on a scientific/reporting owner.")
  dag <- read.delim(
    "tests/fixtures/stage2_2_dependency_dag.tsv", sep = "\t", quote = "",
    stringsAsFactors = FALSE, check.names = FALSE
  )
  nodes <- unique(c(dag$caller_consumer, dag$dependency_provider))
  reach <- matrix(FALSE, length(nodes), length(nodes), dimnames = list(nodes, nodes))
  reach[cbind(match(dag$caller_consumer, nodes), match(dag$dependency_provider, nodes))] <- TRUE
  for (k in seq_along(nodes)) {
    for (i in seq_along(nodes)) {
      for (j in seq_along(nodes)) reach[i, j] <- reach[i, j] || (reach[i, k] && reach[k, j])
    }
  }
  stage2_2_expect_true(!any(diag(reach)), "Frozen caller-to-provider graph contains a cycle.")
  forbidden_edges <- data.frame(
    caller = c("machine_contract", "terminal_contract", "machine_records", "machine_records_io"),
    provider = c("terminal_contract", "machine_records", "machine_records_io", "formal_entry")
  )
  observed_edges <- paste(dag$caller_consumer, dag$dependency_provider, sep = "->")
  stage2_2_expect_true(!any(paste(forbidden_edges$caller, forbidden_edges$provider, sep = "->") %in% observed_edges),
                       "Frozen DAG contains a forbidden reverse edge.")
})

run_test("C-08", "module effects remain within the frozen boundary", function() {
  pure <- paste(vapply(module_paths[c(
    "machine_contract", "terminal_contract", "lifecycle_terminal_decision",
    "machine_records"
  )],
                       read_blob, character(1)), collapse = "\n")
  forbidden_pure <- c("Sys.getenv", "path.expand", "file.exists", "dir.create", "writeLines",
                      "read.delim", "system2", "download.file(", "library(", "require(")
  stage2_2_expect_true(!any(vapply(forbidden_pure, grepl, logical(1), x = pure, fixed = TRUE)),
                       "A pure module performs a forbidden effect.")
  io <- read_blob(module_paths[["machine_records_io"]])
  forbidden_io <- c("download.file", "httr2", "install.packages", "file.rename", "unlink(",
                    "build_methods_draft", "build_failure_readme", "verify_software_tree")
  stage2_2_expect_true(!any(vapply(forbidden_io, grepl, logical(1), x = io, fixed = TRUE)),
                       "Machine-record I/O exceeds its effect boundary.")
})

run_test("C-09", "bootstrap and project checksum owners remain distinct", function() {
  stage2_2_expect_identical(binding_count("software_sha256_file"), 1L, "Bootstrap hash owner changed.")
  stage2_2_expect_identical(binding_count("sha256_file_machine"), 1L, "Project hash owner changed.")
  stage2_2_expect_true(grepl("software_sha256_file <- function", engine_blob, fixed = TRUE) &&
                       grepl("sha256_file_machine <- function", read_blob(module_paths[["machine_records_io"]]), fixed = TRUE),
                       "Checksum ownership is not distinct.")
})

run_test("C-10", "three TSV protocols retain unique owners", function() {
  for (symbol in c("write_canonical_tsv", "stage1_write_tsv", "write_tsv")) {
    stage2_2_expect_identical(binding_count(symbol), 1L, paste("TSV binding count changed for", symbol))
  }
  io <- read_blob(module_paths[["machine_records_io"]])
  stage2_2_expect_true(grepl("na = \"NA\"", io, fixed = TRUE) &&
                       grepl("na = \"\"", engine_blob, fixed = TRUE),
                       "TSV missing-value contracts were consolidated.")
})

cat("\nStage 2.2 conformance summary\n")
cat("STAGE_2_2_CONFORMANCE: ", tests_passed, "/", tests_run, "\n", sep = "")
if (tests_run != 27L || tests_passed != tests_run) {
  quit(save = "no", status = 1L, runLast = FALSE)
}
cat("STATUS: PASS\n")
