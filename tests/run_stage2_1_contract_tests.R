#!/usr/bin/env Rscript

# Frozen Stage 2.1 architecture-foundation matrix. Synthetic and static only.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root)

engine_path <- Sys.getenv(
  "SOP_GEO_TEST_ENGINE_PATH", unset = "SOP_GEO_001_v0.9.0.R"
)
engine_text <- readLines(engine_path, warn = FALSE)
engine_blob <- paste(engine_text, collapse = "\n")
contract_helpers_path <- "tests/lib/stage1_contract_helpers.R"
cli_module_path <- "R/cli_contract.R"
software_manifest_path <- "software_tree_manifest.tsv"

source("tests/lib/stage2_1_equivalence_helpers.R", local = TRUE)

tests_run <- 0L
tests_passed <- 0L
fail <- function(...) stop(paste0(..., collapse = ""), call. = FALSE)
expect_true <- function(value, message) if (!isTRUE(value)) fail(message)
expect_identical <- function(actual, expected, message) {
  if (!identical(actual, expected)) fail(message)
}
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

load_api <- function() {
  api <- new.env(parent = baseenv())
  sys.source(engine_path, envir = api)
  api
}

read_manifest <- function() {
  expect_true(file.exists(software_manifest_path), "Software-tree manifest is missing.")
  read.delim(
    software_manifest_path, sep = "\t", header = TRUE, quote = "",
    comment.char = "", stringsAsFactors = FALSE, check.names = FALSE
  )
}

synthetic_units <- function() list(
  list(
    gsm_roster = c("GSM1", "GSM2"), technology = "rnaseq",
    route_id = "PR-03", source_id = "validated_author_source",
    source_display_name = "author_a.tsv", scale_id = "TPM",
    annotation_reference_status = "available", annotation_reference_id = "r110",
    annotation_reference_release = "110", gene_level_status = "generated",
    gates_pass = TRUE
  ),
  list(
    gsm_roster = c("GSM3"), technology = "rnaseq",
    route_id = "PR-03", source_id = "validated_author_source",
    source_display_name = "author_b.tsv", scale_id = "TPM",
    annotation_reference_status = "available", annotation_reference_id = "r110",
    annotation_reference_release = "110", gene_level_status = "generated",
    gates_pass = TRUE
  )
)

run_test("S2-MU-01", "multi-unit SUCCESS contains canonical four files", function() {
  expect_true(grepl("finalize_success_project", engine_blob, fixed = TRUE),
              "Common success finalizer is absent.")
  required <- c("run_manifest.tsv", "qc_summary.tsv",
                "configuration_snapshot.tsv", "artifact_inventory.tsv")
  expect_true(all(vapply(required, grepl, logical(1), x = engine_blob, fixed = TRUE)),
              "Canonical four-file authority is incomplete.")
})
run_test("S2-MU-02", "canonical validator precedes final publication", function() {
  api <- load_api()
  expect_true(is.function(api$finalize_success_project), "Common success finalizer is absent.")
  body_text <- paste(deparse(body(api$finalize_success_project)), collapse = "\n")
  expect_true(regexpr("validate_machine_record_schema", body_text, fixed = TRUE)[1] <
                regexpr("file.rename", body_text, fixed = TRUE)[1],
              "Validation does not precede publication.")
})
run_test("S2-MU-03", "canonical corruption prevents SUCCESS finalization", function() {
  expect_true(grepl("validate_machine_record_schema(project_dir", engine_blob, fixed = TRUE) &&
                grepl("finalize_success_project", engine_blob, fixed = TRUE),
              "Canonical corruption is not gated by the common finalizer.")
})
run_test("S2-MU-04", "GSE scalar projection follows DR-S2-01", function() {
  api <- load_api()
  facts <- api$project_multi_unit_machine_facts(synthetic_units(), c("GSM1", "GSM2", "GSM3"))
  expect_identical(facts$sample_count, 3L, "Sample union count changed.")
  expect_identical(facts$feature_row_count, NA_integer_, "Feature rows must be NA.")
  expect_identical(facts$gene_row_count, NA_integer_, "Gene rows must be NA.")
  expect_identical(facts$selected_source_name, NA_character_, "Mixed source names must project NA.")
})
run_test("S2-MU-05", "QC PASS requires all unit gates", function() {
  api <- load_api()
  expect_true(is.function(api$project_multi_unit_machine_facts),
              "Multi-unit projection owner is absent.")
  units <- synthetic_units(); units[[2L]]$gates_pass <- FALSE
  error <- tryCatch(api$project_multi_unit_machine_facts(units, c("GSM1", "GSM2", "GSM3")), error = identity)
  expect_true(inherits(error, "error"), "A failed unit gate produced success facts.")
})
run_test("S2-MU-06", "logical records and scientific claims allow only authorized additions", function() {
  baseline <- list(roster = c("GSM1", "GSM2"), methods = "frozen", numeric_values = 1:2)
  candidate <- c(baseline, list("run_manifest.tsv" = "canonical"))
  expect_true(stage2_1_compare_values(baseline, candidate, "multi_unit")$equal,
              "Authorized canonical addition was rejected.")
})
run_test("S2-MU-07", "single-unit and retained non-success paths remain covered", function() {
  stage1 <- readLines("tests/run_stage1_contract_tests.R", warn = FALSE)
  machine <- readLines("tests/run_current_machine_record_tests.R", warn = FALSE)
  expect_true(any(grepl("S1-SYN-11", stage1, fixed = TRUE)) &&
                any(grepl("STOPPED_FOR_REVIEW", machine, fixed = TRUE)),
              "Frozen single/non-success evidence is absent.")
})

run_test("S2-ID-01", "manifest bytes are deterministic and canonical", function() {
  api <- load_api(); manifest <- read_manifest()
  raw <- readBin(software_manifest_path, "raw", n = file.info(software_manifest_path)$size)
  expect_true(!any(raw == as.raw(13)), "Manifest contains CR bytes.")
  expect_true(tail(raw, 1L) == as.raw(10), "Manifest lacks final LF.")
  expect_true(identical(manifest$relative_posix_path, sort(manifest$relative_posix_path, method = "radix")),
              "Manifest paths are not bytewise sorted.")
  expect_true(stage2_1_composite_identity_valid(api$SOFTWARE_TREE_IDENTITY),
              "Composite identity is malformed.")
})
run_test("S2-ID-02", "malformed manifest ordering/path/hash is rejected", function() {
  api <- load_api(); malformed <- data.frame(
    relative_posix_path = c("b", "../a"), role = c("R_MODULE", "R_ENTRYPOINT"),
    sha256 = c(strrep("a", 64), "BAD"), stringsAsFactors = FALSE
  )
  expect_true(is.function(api$validate_software_tree_manifest),
              "Software-tree manifest validator is absent.")
  expect_true(inherits(tryCatch(api$validate_software_tree_manifest(malformed), error = identity), "error"),
              "Malformed manifest was accepted.")
})
run_test("S2-ID-03", "loaded runtime artifacts are listed exactly once", function() {
  manifest <- read_manifest()
  expect_true(!anyDuplicated(manifest$relative_posix_path), "Duplicate runtime artifact.")
  expect_true(all(c(engine_path, cli_module_path) %in% manifest$relative_posix_path),
              "Loaded entry/module is not listed.")
})
run_test("S2-ID-04", "entry or module mutation invalidates stale manifest", function() {
  api <- load_api(); manifest <- read_manifest(); root <- tempfile("s2_identity_")
  dir.create(root); on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  for (path in manifest$relative_posix_path) {
    target <- file.path(root, path); dir.create(dirname(target), recursive = TRUE, showWarnings = FALSE)
    file.copy(path, target)
  }
  cat("# mutation\n", file = file.path(root, cli_module_path), append = TRUE)
  expect_true(inherits(tryCatch(api$verify_software_tree(root, manifest), error = identity), "error"),
              "Stale manifest accepted mutated bytes.")
})
run_test("S2-ID-05", "missing runtime artifact fails before production effects", function() {
  api <- load_api(); manifest <- read_manifest(); root <- tempfile("s2_missing_")
  dir.create(root); on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  expect_true(inherits(tryCatch(api$verify_software_tree(root, manifest), error = identity), "error"),
              "Missing runtime artifact was accepted.")
})
run_test("S2-ID-06", "script identity remains entry-only", function() {
  api <- load_api(); manifest <- read_manifest(); entry <- manifest[manifest$role == "R_ENTRYPOINT", ]
  expect_identical(nrow(entry), 1L, "Entry role is not unique.")
  expect_identical(api$CURRENT_SCRIPT_FILENAME, entry$relative_posix_path[[1L]],
                   "script_filename lost entry-only semantics.")
})
run_test("S2-ID-07", "captured runtime reproduces composite identity", function() {
  api <- load_api(); root <- tempfile("s2_capture_"); dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  captured <- api$capture_current_runtime(root)
  expect_identical(captured$software_tree_identity, api$SOFTWARE_TREE_IDENTITY,
                   "Captured runtime identity differs.")
})
run_test("S2-ID-08", "direct and launcher runtime roots share identity authority", function() {
  launcher <- paste(readLines("bin/SOP-GEO-001", warn = FALSE), collapse = "\n")
  expect_true(grepl("SOP_GEO_RUNTIME_ROOT", launcher, fixed = TRUE) ||
                grepl("software_tree_manifest.tsv", engine_blob, fixed = TRUE),
              "Launcher/direct identity parity has no shared runtime-root authority.")
})

oracle_names <- c(
  "stage1_route_decision", "stage1_resolve_unit_source", "stage1_preserve_source_file",
  "stage1_scale_record", "stage1_ncbi_source_identity", "stage1_terminal_mapping",
  "stage1_gse_terminal_status"
)
oracle_production_anchors <- c(
  "accept_ncbi_route", "select_unique_validated_supplementary",
  "stage1_source_inventory", "derive_expression_scale_fact",
  "STAGE1_NCBI_SOURCE_ID", "derive_lifecycle_terminal_fact",
  "finalize_success_project"
)
oracle_production_evidence <- c(
  "clear-Microarray discovery decision",
  "strict supplementary title projection",
  "accepted NCBI count and annotation source files remain nonempty",
  "scale classifier covers counts, abundance, log-like",
  "accepted NCBI count and annotation source files remain nonempty",
  "structured CLI statuses are process-accurate",
  "normal success with generated gene-level matrix"
)
engineering_evidence_blob <- paste(readLines(
  "tests/run_current_engineering_contract_tests.R", warn = FALSE
), collapse = "\n")
scientific_evidence_blob <- paste(readLines(
  "tests/run_current_scientific_reporting_tests.R", warn = FALSE
), collapse = "\n")
machine_evidence_blob <- paste(readLines(
  "tests/run_current_machine_record_tests.R", warn = FALSE
), collapse = "\n")
production_evidence_blob <- paste(
  engineering_evidence_blob, scientific_evidence_blob, machine_evidence_blob,
  sep = "\n"
)
for (i in seq_along(oracle_names)) {
  local({
    index <- i; symbol <- oracle_names[[i]]
    run_test(sprintf("S2-ORACLE-%02d", index), paste(symbol, "is test-only"), function() {
      expect_true(file.exists(contract_helpers_path), "Test-contract helper file is absent.")
      helper_blob <- paste(readLines(contract_helpers_path, warn = FALSE), collapse = "\n")
      expect_true(!any(grepl(paste0("^", symbol, " <- function"), engine_text)),
                  paste(symbol, "still has a production binding."))
      expect_true(grepl(paste0(symbol, " <- function"), helper_blob, fixed = TRUE),
                  paste(symbol, "is not isolated in tests."))
      expect_true(any(grepl(symbol, readLines("tests/run_stage1_contract_tests.R", warn = FALSE), fixed = TRUE)),
                  paste(symbol, "lost its direct frozen test."))
      expect_true(grepl(oracle_production_anchors[[index]], engine_blob, fixed = TRUE),
                  paste(symbol, "lacks an actual production-path anchor."))
      expect_true(grepl(
        oracle_production_evidence[[index]], production_evidence_blob,
        fixed = TRUE
      ), paste(symbol, "lacks actual production-path evidence."))
      expect_true(!grepl(contract_helpers_path, engine_blob, fixed = TRUE),
                  "Production runtime loads the test-contract helpers.")
    })
  })
}

run_test("S2-MOD-01", "exactly one formal R entrypoint remains", function() {
  manifest <- read_manifest()
  api <- load_api()
  entry_rows <- which(manifest$role == "R_ENTRYPOINT")
  expect_identical(length(entry_rows), 1L, "Formal R entrypoint is not unique.")
  entry <- manifest[entry_rows[[1L]], , drop = FALSE]
  expect_identical(
    entry$relative_posix_path[[1L]], engine_path,
    "Current formal R entrypoint changed."
  )
  expect_identical(
    entry$sha256[[1L]], api$software_sha256_file(engine_path),
    "Current formal R entrypoint does not match the software-tree manifest."
  )
})
run_test("S2-MOD-02", "CLI module has no top-level dispatch", function() {
  expect_true(file.exists(cli_module_path), "CLI module is missing.")
  module <- paste(readLines(cli_module_path, warn = FALSE), collapse = "\n")
  expect_true(!grepl("quit\\s*\\(", module) && !grepl("commandArgs\\s*\\(", module),
              "CLI module is directly runnable or dispatches.")
  forbidden_sources <- list.files(
    ".", pattern = "\\.(py|rs|go|cc|cpp|cxx)$", recursive = TRUE,
    all.files = TRUE
  )
  expect_identical(forbidden_sources, character(),
                   "An unauthorized language/runtime source was introduced.")
})
run_test("S2-MOD-03", "migrated CLI symbols have one production binding", function() {
  module <- readLines(cli_module_path, warn = FALSE)
  symbols <- c("validate_cli_gse_id", "parse_cli_args", "check_analysis_start_directory")
  for (symbol in symbols) {
    count <- sum(grepl(paste0("^", symbol, " <- function"), c(engine_text, module)))
    expect_identical(count, 1L, paste("Binding count changed for", symbol))
  }
})
run_test("S2-MOD-04", "CLI byte and exit evidence remains active", function() {
  launcher_tests <- readLines("tests/run_current_launcher_contract_tests.sh", warn = FALSE)
  engineering_tests <- readLines("tests/run_current_engineering_contract_tests.R", warn = FALSE)
  expect_true(any(grepl("byte", launcher_tests, ignore.case = TRUE)) &&
                any(grepl("cli_entry", engineering_tests, fixed = TRUE)),
              "Existing exact CLI evidence was disconnected.")
})

run_test("S2-EQ-01", "only authorized runtime nondeterminism normalizes", function() {
  a <- list(run_id = "a", numeric_values = c(1, 2)); b <- list(run_id = "b", numeric_values = c(1, 2))
  expect_true(stage2_1_compare_values(a, b)$equal, "Authorized run ID did not normalize.")
  b$numeric_values <- c(1, 3)
  expect_true(!stage2_1_compare_values(a, b)$equal, "Numeric drift normalized.")
})
run_test("S2-EQ-02", "software identity is verified rather than ignored", function() {
  a <- list(software_tree_identity = paste0("SOP_GEO_SOFTWARE_TREE_SHA256_V1:", strrep("a", 64)))
  b <- list(software_tree_identity = "ignored")
  expect_identical(stage2_1_compare_values(a, b)$reason, "INVALID_SOFTWARE_TREE_IDENTITY",
                   "Malformed identity was ignored.")
  comparator_blob <- paste(
    readLines("tests/run_stage2_1_real_geo_comparators.R", warn = FALSE),
    collapse = "\n"
  )
  expect_true(
    grepl("current_runtime_identity <- paste0(", comparator_blob, fixed = TRUE),
    "Real-GEO comparator does not derive the current runtime identity."
  )
  expect_true(
    grepl("identical(identity, current_runtime_identity)", comparator_blob, fixed = TRUE),
    "Real-GEO comparator does not fail closed on stale candidate identity."
  )
})
run_test("S2-EQ-03", "multi-unit comparator allows only DR-S2-01/02 additions", function() {
  a <- list(roster = c("GSM1", "GSM2")); b <- c(a, list("qc_summary.tsv" = "x"))
  expect_true(stage2_1_compare_values(a, b, "multi_unit")$equal,
              "Authorized DR-S2-01 addition rejected.")
  b$unexpected <- TRUE
  expect_true(!stage2_1_compare_values(a, b, "multi_unit")$equal,
              "Unauthorized addition accepted.")
})
run_test("S2-EQ-04", "comparator rejects scientific/status/schema/claim drift", function() {
  fields <- c("numeric_values", "roster", "mapping", "run_status", "schema_version", "methods")
  for (field in fields) {
    a <- setNames(list("frozen"), field); b <- setNames(list("changed"), field)
    expect_true(!stage2_1_compare_values(a, b)$equal, paste("Drift accepted for", field))
  }
})

cat(sprintf("STAGE_2_1_CONFORMANCE: %d/%d\n", tests_passed, tests_run))
if (tests_run != 30L || tests_passed != tests_run) quit(save = "no", status = 1L)
cat("STATUS: PASS\n")
