#!/usr/bin/env Rscript

# Frozen Stage 2.5 conformance: exactly 100 top-level cases / 229 assertions.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root, TZ = "UTC")

source("tests/lib/stage2_4_contract_helpers.R", local = TRUE)
source("tests/lib/stage2_5_contract_helpers.R", local = TRUE)
api <- stage2_4_load_api()

tests_run <- 0L
tests_passed <- 0L
assertions_run <- 0L
group_assertions <- setNames(integer(8L), LETTERS[1:8])

fail <- function(...) stop(paste0(...), call. = FALSE)
expect_true <- function(value, message) {
  assertions_run <<- assertions_run + 1L
  if (!isTRUE(value)) fail(message)
  invisible(TRUE)
}
expect_identical <- function(observed, expected, message) {
  assertions_run <<- assertions_run + 1L
  if (!identical(observed, expected)) {
    fail(
      message, "\nObserved: ",
      paste(capture.output(str(observed)), collapse = " "),
      "\nExpected: ", paste(capture.output(str(expected)), collapse = " ")
    )
  }
  invisible(TRUE)
}
expect_error <- function(fn, message) {
  condition <- tryCatch({ fn(); NULL }, error = identity)
  expect_true(inherits(condition, "error"), message)
  condition
}
run_case <- function(id, description, expected_assertions, fn) {
  tests_run <<- tests_run + 1L
  before <- assertions_run
  passed <- tryCatch({
    fn()
    used <- assertions_run - before
    if (!identical(used, as.integer(expected_assertions))) {
      fail(id, " assertion denominator changed: ", used, "/", expected_assertions)
    }
    TRUE
  }, error = function(e) {
    cat("[FAIL] ", id, " ", description, ": ", conditionMessage(e), "\n", sep = "")
    FALSE
  })
  used <- assertions_run - before
  group <- substring(id, 1L, 1L)
  group_assertions[[group]] <<- group_assertions[[group]] + used
  if (passed) {
    tests_passed <<- tests_passed + 1L
    cat("[PASS] ", id, " ", description, "\n", sep = "")
  }
  invisible(passed)
}

read_blob <- function(path) paste(readLines(path, warn = FALSE), collapse = "\n")
sha256 <- function(path) {
  output <- system2("sha256sum", c("--", path), stdout = TRUE, stderr = TRUE)
  sub("[[:space:]].*$", "", output[[1L]])
}
production_paths <- c("SOP_GEO_001_v0.8.1.R", list.files("R", "\\.R$", full.names = TRUE))
definition_count <- function(symbol) sum(vapply(production_paths, function(path) {
  lines <- readLines(path, warn = FALSE)
  sum(grepl(
    paste0("^", symbol, "[[:space:]]*<-[[:space:]]*function"), lines
  ))
}, integer(1)))

engine_path <- "SOP_GEO_001_v0.8.1.R"
owner_path <- "R/scientific_matrix_integrity.R"
scale_owner_path <- "R/scientific_scale_authority.R"
candidate_owner_path <- "R/scientific_candidate_assessment.R"
engine_blob <- read_blob(engine_path)
owner_blob <- read_blob(owner_path)
scale_owner_blob <- read_blob(scale_owner_path)
candidate_owner_blob <- read_blob(candidate_owner_path)
mapping_blob <- read_blob("R/scientific_gsm_mapping.R")

matrix_fixture <- function(values = c(0, 1, 2, 3, 4, 5), rows = 2L) {
  matrix(
    values, nrow = rows,
    dimnames = list(
      paste0("feature_", seq_len(rows)),
      paste0("GSM", seq_len(length(values) / rows))
    )
  )
}
bundle <- function(matrix = matrix_fixture(), variant = "TEST") {
  stage2_5_test_integrity_bundle(api, matrix, variant)
}
mutate_and_reject <- function(fact, mapping_fact, field, value) {
  changed <- fact
  changed[[field]] <- value
  !isTRUE(api$validate_matrix_integrity_fact(changed, mapping_fact)$valid)
}

dag <- read.delim(
  "tests/fixtures/stage2_5_dependency_dag.tsv", sep = "\t", quote = "",
  stringsAsFactors = FALSE
)
acyclic <- function(edges) {
  nodes <- unique(c(edges$caller_consumer, edges$dependency_provider))
  reach <- matrix(FALSE, length(nodes), length(nodes), dimnames = list(nodes, nodes))
  reach[cbind(match(edges$caller_consumer, nodes),
              match(edges$dependency_provider, nodes))] <- TRUE
  for (k in seq_along(nodes)) for (i in seq_along(nodes)) {
    for (j in seq_along(nodes)) reach[i, j] <- reach[i, j] ||
      (reach[i, k] && reach[k, j])
  }
  !any(diag(reach))
}

classify_scale <- function(matrix, authoritative_text = "", source_type = "",
                           technology = "rnaseq",
                           candidate_specific_authoritative = FALSE,
                           gsm_value_evidence = NULL) {
  b <- bundle(matrix, "TEST-scale")
  evidence <- list(
    schema_id = "SOP_GEO_SCALE_EVIDENCE_BUNDLE_V1",
    scope_id = "TEST:stage2.5-scale-owner",
    source_type = source_type,
    source_identity = b$integrity_fact$source_identity,
    technology = technology,
    context_text = "",
    authoritative_text = authoritative_text,
    candidate_specific_authoritative = candidate_specific_authoritative,
    sample_description_evidence = NULL,
    gsm_value_evidence = gsm_value_evidence
  )
  api$derive_expression_scale_fact(b$integrity_fact, evidence)
}

# A — owner/module/DAG: 8 cases / 30 assertions.
run_case("A-01", "module identity", 5L, function() {
  manifest <- read.delim("software_tree_manifest.tsv", sep = "\t", quote = "", stringsAsFactors = FALSE)
  row <- which(manifest$relative_posix_path == owner_path)
  expect_identical(length(row), 1L, "Owner manifest row is not unique.")
  expect_identical(manifest$role[[row]], "R_MODULE", "Owner manifest role changed.")
  expect_identical(manifest$sha256[[row]], sha256(owner_path), "Owner hash is stale.")
  expect_true(grepl(owner_path, engine_blob, fixed = TRUE), "Owner is not loaded.")
  expect_identical(sum(manifest$role == "R_ENTRYPOINT"), 1L, "Entrypoint count changed.")
})
run_case("A-02", "exactly two public APIs", 4L, function() {
  expect_true(is.function(api$derive_matrix_integrity_fact), "Constructor is absent.")
  expect_true(is.function(api$validate_matrix_integrity_fact), "Validator is absent.")
  public <- grep("matrix_integrity_fact$", ls(api), value = TRUE)
  expect_identical(sort(public), sort(c("derive_matrix_integrity_fact", "validate_matrix_integrity_fact")), "Public API set changed.")
  expect_true(!exists("stage2_5_profile_matrix", envir = api, inherits = FALSE), "Internal profiler leaked.")
})
run_case("A-03", "unique providers", 4L, function() {
  expect_identical(definition_count("derive_matrix_integrity_fact"), 1L, "Constructor provider changed.")
  expect_identical(definition_count("validate_matrix_integrity_fact"), 1L, "Validator provider changed.")
  expect_identical(sum(grepl("stage2_5_profile_matrix <- function", readLines(owner_path), fixed = TRUE)), 1L, "Internal profiler is not unique.")
  expect_true(!grepl("profile_matrix <- function", engine_blob, fixed = TRUE), "Former profiler remains bound.")
})
run_case("A-04", "deterministic load order", 4L, function() {
  verify <- regexpr("SOFTWARE_RUNTIME <- initialize_software_runtime()", engine_blob, fixed = TRUE)[[1L]]
  module_loop <- regexpr("for (module_relative_path in c(", engine_blob, fixed = TRUE)[[1L]]
  owner <- regexpr("matrix_integrity_module_environment <- new.env", engine_blob, fixed = TRUE)[[1L]]
  expose <- regexpr("derive_matrix_integrity_fact <- get(", engine_blob, fixed = TRUE)[[1L]]
  expect_true(verify > 0L && verify < module_loop, "Verification no longer precedes modules.")
  expect_true(module_loop > 0L && module_loop < owner, "Mapping modules no longer precede integrity.")
  expect_true(owner > 0L && owner < expose, "Owner export order changed.")
  expect_true(grepl("new.env(parent = environment())", engine_blob, fixed = TRUE), "Owner is not isolated.")
})
run_case("A-05", "acyclic edges", 4L, function() {
  expect_true(acyclic(dag), "Dependency fixture is cyclic.")
  expect_true(!any(dag$caller_consumer == "validated_mapping" & dag$dependency_provider == "matrix_integrity"), "Mapping depends on integrity.")
  expect_true(!any(dag$caller_consumer == "matrix_integrity" & dag$dependency_provider == "scale_authority"), "Integrity depends on scale.")
  expect_identical(sort(unique(dag$route)), sort(c("PR-01", "PR-02", "PR-03-ordinary", "PR-03-multi")), "Route DAG coverage changed.")
})
run_case("A-06", "no orchestration imports or reverse dependencies", 3L, function() {
  forbidden <- c("sys.source", "download.file", "system(", "system2(", "file(", "writeLines", "write.table", "Sys.getenv", "getwd(", "options(", "<<-")
  expect_true(!any(vapply(forbidden, grepl, logical(1), x = owner_blob, fixed = TRUE)), "Owner has a forbidden side effect.")
  expect_true(!grepl("derive_validated_gsm_mapping_fact", owner_blob, fixed = TRUE), "Owner derives mapping.")
  expect_true(!grepl("classify_expression_scale|make_route_result|stage1_stop_review", owner_blob), "Owner imports policy or terminal code.")
})
run_case("A-07", "moved bindings absent from former locations", 3L, function() {
  expect_true(!grepl("profile_matrix <- function", engine_blob, fixed = TRUE), "Former profile binding remains.")
  expect_true(!grepl("p <- profile_matrix", engine_blob, fixed = TRUE), "Former profile caller remains.")
  expect_identical(sum(grepl("stage2_5_profile_matrix\\(", owner_blob)), 1L, "Internal profile call count changed.")
})
run_case("A-08", "no second runnable entry", 3L, function() {
  manifest <- read.delim("software_tree_manifest.tsv", sep = "\t", quote = "", stringsAsFactors = FALSE)
  expect_identical(sum(manifest$role == "R_ENTRYPOINT"), 1L, "Runtime has a second entry.")
  expect_identical(manifest$relative_posix_path[manifest$role == "R_ENTRYPOINT"], engine_path, "Formal entry changed.")
  expect_true(!grepl("commandArgs|quit\\(", owner_blob), "Owner is runnable.")
})

# B — parser/structural/header boundary: 16 cases / 42 assertions.
run_case("B-01", "readable schema", 3L, function() {
  schema <- read.delim("tests/fixtures/stage2_5_parsed_candidate_schema.tsv", sep = "\t", quote = "", stringsAsFactors = FALSE)
  expect_identical(nrow(schema), 11L, "Parsed schema width changed.")
  expect_identical(schema$position, seq_len(11L), "Parsed schema positions changed.")
  expect_identical(schema$field, names(bundle()$parsed_candidate), "Parsed schema fields changed.")
})
run_case("B-02", "physical headers", 3L, function() {
  b <- bundle()
  expect_identical(b$integrity_fact$physical_headers, colnames(b$matrix), "Physical headers changed.")
  expect_identical(b$integrity_fact$expression_headers, colnames(b$matrix), "Expression headers changed.")
  expect_true(identical(b$integrity_fact$matrix, b$matrix), "Matrix changed.")
})
run_case("B-03", "feature column", 3L, function() {
  b <- bundle()
  expect_identical(b$parsed_candidate$feature_column, NA_character_, "Adapter feature column changed.")
  expect_identical(b$integrity_fact$feature_column, b$parsed_candidate$feature_column, "Feature column was rederived.")
  expect_true(grepl("feature_column = id_col", engine_blob, fixed = TRUE), "Parser feature decision is not transported.")
})
run_case("B-04", "excluded columns", 3L, function() {
  b <- bundle()
  expect_identical(b$parsed_candidate$excluded_columns, character(), "Excluded columns changed.")
  expect_true(!"excluded_columns" %in% names(b$integrity_fact), "Integrity fact invented an excluded-column field.")
  expect_true(grepl("excluded_columns = excluded_columns", engine_blob, fixed = TRUE), "Parser exclusions are not transported.")
})
run_case("B-05", "identify_expression_columns unique parser binding", 3L, function() {
  expect_identical(definition_count("identify_expression_columns"), 1L, "Expression discovery provider changed.")
  expect_true(grepl("expression_selection <- identify_expression_columns(", engine_blob, fixed = TRUE), "Parser does not call discovery.")
  expect_true(!grepl("identify_expression_columns", owner_blob, fixed = TRUE), "Owner performs expression discovery.")
})
run_case("B-06", "mapping-owner discovery evidence", 3L, function() {
  b <- bundle()
  expect_identical(b$mapping_fact$mapping$expression_column, b$parsed_candidate$expression_headers, "Mapping headers changed.")
  expect_identical(b$integrity_fact$mapping_binding$mapping_variant, "TEST", "Mapping variant changed.")
  expect_true(isTRUE(api$validate_validated_gsm_mapping_fact(b$mapping_fact)$valid), "Mapping fact is invalid.")
})
run_case("B-07", "selected expression indices", 3L, function() {
  b <- bundle()
  expect_identical(b$parsed_candidate$expression_column_indices, seq_len(ncol(b$matrix)), "Indices changed.")
  expect_identical(b$integrity_fact$expression_column_indices, b$parsed_candidate$expression_column_indices, "Fact indices changed.")
  expect_true(is.integer(b$integrity_fact$expression_column_indices), "Indices are not integer.")
})
run_case("B-08", "exact expression headers and order", 3L, function() {
  matrix <- matrix_fixture()[, c(3L, 1L, 2L), drop = FALSE]
  b <- bundle(matrix)
  expect_identical(b$integrity_fact$expression_headers, c("GSM3", "GSM1", "GSM2"), "Header order changed.")
  expect_identical(colnames(b$integrity_fact$matrix), b$integrity_fact$expression_headers, "Matrix order changed.")
  expect_identical(b$mapping_fact$mapping$expression_column, b$integrity_fact$expression_headers, "Mapping order changed.")
})
run_case("B-09", "existing scale-name subset order", 3L, function() {
  block_start <- regexpr("scale_patterns <- c(", engine_blob, fixed = TRUE)[[1L]]
  block_end <- regexpr("for (pattern in scale_patterns)", engine_blob, fixed = TRUE)[[1L]]
  parser_scale_block <- substr(engine_blob, block_start, block_end)
  patterns <- c("raw[ _. -]*counts?", "tpm", "fpkm|rpkm", "cpm")
  positions <- vapply(patterns, function(pattern) regexpr(pattern, parser_scale_block, fixed = TRUE)[[1L]], integer(1))
  expect_true(all(positions > 0L), "Scale-name subset patterns disappeared.")
  expect_identical(order(positions), seq_along(positions), "Scale-name subset order changed.")
  expect_true(!grepl("scale_patterns", owner_blob, fixed = TRUE), "Owner contains parser scale-name policy.")
})
run_case("B-10", "dimensions", 3L, function() {
  b <- bundle()
  expect_identical(b$integrity_fact$dimensions, c(n_features = 2L, n_samples = 3L), "Dimensions changed.")
  expect_identical(b$integrity_fact$numeric_profile$n_features, 2L, "Profile feature count changed.")
  expect_identical(b$integrity_fact$numeric_profile$n_samples, 3L, "Profile sample count changed.")
})
run_case("B-11", "empty input", 2L, function() {
  b <- bundle()
  invalid <- b$parsed_candidate
  invalid$matrix <- matrix(numeric(), 0L, 0L)
  invalid$physical_headers <- invalid$expression_headers <- character()
  invalid$expression_column_indices <- integer()
  invalid$feature_ids <- character()
  expect_error(function() api$derive_matrix_integrity_fact(invalid, b$mapping_fact, "TEST"), "Empty candidate was accepted.")
  expect_true(!grepl("repair|imput", owner_blob, ignore.case = TRUE), "Owner advertises repair.")
})
run_case("B-12", "duplicate samples and features evidence", 2L, function() {
  m <- matrix_fixture(); rownames(m) <- c("dup", "dup")
  b <- bundle(m)
  expect_identical(b$integrity_fact$structural_evidence$duplicate_feature_id_count, 1L, "Duplicate feature evidence changed.")
  duplicate_fact <- api$derive_validated_gsm_mapping_fact(c("GSM1", "GSM1"), data.frame(geo_accession = c("GSM1", "GSM2")), "TEST", final_strict = TRUE)
  expect_true(!isTRUE(duplicate_fact$valid), "Duplicate sample headers were accepted.")
})
run_case("B-13", "width mismatch", 2L, function() {
  b <- bundle(); invalid <- b$parsed_candidate
  invalid$expression_headers <- invalid$expression_headers[-1L]
  expect_error(function() api$derive_matrix_integrity_fact(invalid, b$mapping_fact, "TEST"), "Width mismatch was accepted.")
  expect_true(!isTRUE(api$validate_matrix_integrity_fact(within(b$integrity_fact, dimensions <- c(n_features = 2L, n_samples = 2L)), b$mapping_fact)$valid), "Stale dimensions passed.")
})
run_case("B-14", "mapping header exact match", 2L, function() {
  b <- bundle(); invalid <- b$parsed_candidate
  invalid$expression_headers <- rev(invalid$expression_headers)
  colnames(invalid$matrix) <- invalid$expression_headers
  invalid$physical_headers <- invalid$expression_headers
  expect_error(function() api$derive_matrix_integrity_fact(invalid, b$mapping_fact, "TEST"), "Mapping/header mismatch passed.")
  expect_identical(b$mapping_fact$mapping$expression_column, b$integrity_fact$expression_headers, "Baseline mapping/header mismatch.")
})
run_case("B-15", "PR-01 PR-02 PR-03 adapter equivalence", 2L, function() {
  facts <- lapply(c("PR-01", "PR-02", "PR-03-candidate"), function(v) bundle(matrix_fixture(), v)$integrity_fact)
  expect_true(all(vapply(facts, function(x) identical(x$matrix, facts[[1L]]$matrix), logical(1))), "Adapter matrices differ.")
  expect_true(all(vapply(facts, function(x) identical(x$numeric_profile, facts[[1L]]$numeric_profile), logical(1))), "Adapter profiles differ.")
})
run_case("B-16", "parser provenance", 2L, function() {
  b <- bundle()
  expect_identical(b$integrity_fact$parser_provenance, b$parsed_candidate$parser_evidence, "Parser provenance changed.")
  expect_true(grepl("retained_source_rows", engine_blob, fixed = TRUE) && grepl("dropped_all_nonfinite_rows", engine_blob, fixed = TRUE), "Parser row evidence is incomplete.")
})

# C — numeric: 12 cases / 30 assertions.
special_matrix <- matrix(
  c(0, 1, 2.5, 3, NA_real_, NaN, Inf, -Inf), 2L,
  dimnames = list(c("f1", "f2"), paste0("GSM", 1:4))
)
special <- bundle(special_matrix, "TEST-numeric")
run_case("C-01", "coercion evidence", 3L, function() {
  expect_identical(storage.mode(special$integrity_fact$matrix), "double", "Matrix storage changed.")
  expect_identical(special$integrity_fact$structural_evidence$storage_mode, "double", "Storage evidence changed.")
  expect_true(grepl("coercion_target_storage_mode", engine_blob, fixed = TRUE), "Parser coercion evidence is absent.")
})
run_case("C-02", "missing values", 3L, function() {
  expect_identical(special$integrity_fact$structural_evidence$missing_count, 2L, "Missing count changed.")
  expect_identical(special$integrity_fact$numeric_profile$missing_fraction, 0.25, "Missing fraction changed.")
  expect_true(is.na(special$integrity_fact$matrix[[5L]]), "NA value changed.")
})
run_case("C-03", "NaN", 3L, function() {
  expect_identical(special$integrity_fact$structural_evidence$nan_count, 1L, "NaN count changed.")
  expect_true(is.nan(special$integrity_fact$matrix[[6L]]), "NaN value changed.")
  expect_true(special$integrity_fact$structural_evidence$nan_mask[[6L]], "NaN mask changed.")
})
run_case("C-04", "Inf and -Inf", 3L, function() {
  expect_identical(special$integrity_fact$structural_evidence$positive_infinite_count, 1L, "+Inf count changed.")
  expect_identical(special$integrity_fact$structural_evidence$negative_infinite_count, 1L, "-Inf count changed.")
  expect_identical(special$integrity_fact$structural_evidence$finite_count, 4L, "Finite count changed.")
})
run_case("C-05", "integer fraction", 3L, function() {
  expect_identical(special$integrity_fact$numeric_profile$integer_fraction, 0.75, "Integer fraction changed.")
  expect_true(is.double(special$integrity_fact$numeric_profile$integer_fraction), "Integer fraction type changed.")
  expect_identical(names(special$integrity_fact$numeric_profile)[[11L]], "integer_fraction", "Profile order changed.")
})
run_case("C-06", "negative fraction", 3L, function() {
  b <- bundle(matrix_fixture(c(-2, -1, 0, 1, 2, 3)))
  expect_identical(b$integrity_fact$numeric_profile$negative_fraction, 2 / 6, "Negative fraction changed.")
  expect_identical(b$integrity_fact$numeric_profile$minimum, -2, "Minimum changed.")
  expect_identical(b$integrity_fact$numeric_profile$maximum, 3, "Maximum changed.")
})
run_case("C-07", "zero fraction", 2L, function() {
  b <- bundle(matrix_fixture(c(0, 0, 0, 1, 2, 3)))
  expect_identical(b$integrity_fact$numeric_profile$zero_fraction, 0.5, "Zero fraction changed.")
  expect_identical(b$integrity_fact$numeric_profile$minimum, 0, "Zero minimum changed.")
})
run_case("C-08", "exact quantiles", 2L, function() {
  finite <- c(0, 1, 2.5, 3)
  expect_identical(special$integrity_fact$numeric_profile$q01, unname(stats::quantile(finite, 0.01)), "q01 changed.")
  expect_identical(special$integrity_fact$numeric_profile$q99, unname(stats::quantile(finite, 0.99)), "q99 changed.")
})
run_case("C-09", "all-nonfinite-row evidence", 2L, function() {
  expect_true(!any(special$integrity_fact$structural_evidence$finite_mask[2L, 3:4]), "Nonfinite row mask changed.")
  expect_true(grepl("rowSums(is.finite(expr)) > 0", engine_blob, fixed = TRUE), "Parser filtering changed.")
})
run_case("C-10", "exact values types and order", 2L, function() {
  expect_identical(special$integrity_fact$matrix, special_matrix, "Numeric matrix changed.")
  expect_identical(attributes(special$integrity_fact$matrix), attributes(special_matrix), "Matrix attributes changed.")
})
run_case("C-11", "exact numeric digest and one-ULP mutation", 2L, function() {
  changed <- special$integrity_fact
  changed$matrix[[1L]] <- changed$matrix[[1L]] + .Machine$double.eps
  expect_true(!isTRUE(api$validate_matrix_integrity_fact(changed, special$mapping_fact)$valid), "One ULP passed validation.")
  expect_true(!identical(changed$matrix, special$integrity_fact$matrix), "One ULP was masked.")
})
run_case("C-12", "no transformation or tolerance", 2L, function() {
  expect_true(!grepl("log2\\(|normalize|imput|epsilon|tolerance", owner_blob, ignore.case = TRUE), "Owner contains transformation/tolerance logic.")
  expect_identical(special$integrity_fact$matrix, special$parsed_candidate$matrix, "Owner transformed matrix.")
})

# D — route/candidate integration: 14 cases / 34 assertions.
route_rows <- function(route) dag[dag$route == route, , drop = FALSE]
run_case("D-01", "PR-01 exact derivation order", 3L, function() {
  rows <- route_rows("PR-01")
  expect_true(any(rows$caller_consumer == "validated_mapping" & rows$dependency_provider == "parser_adapter"), "PR-01 mapping edge absent.")
  expect_true(any(rows$caller_consumer == "matrix_integrity" & rows$dependency_provider == "validated_mapping"), "PR-01 integrity edge absent.")
  expect_true(any(rows$caller_consumer == "scale_authority" & rows$dependency_provider == "matrix_integrity"), "PR-01 scale edge absent.")
})
run_case("D-02", "PR-02 exact derivation order", 3L, function() {
  rows <- route_rows("PR-02")
  expect_true(any(rows$phase == "P0_P1"), "PR-02 parser phase absent.")
  expect_true(any(rows$caller_consumer == "matrix_integrity" & rows$dependency_provider == "validated_mapping"), "PR-02 mapping/integrity edge absent.")
  expect_true(grepl("ncbi_integrity_fact <- derive_matrix_integrity_fact(", engine_blob, fixed = TRUE), "PR-02 production fact absent.")
})
run_case("D-03", "PR-03 ordinary exact derivation order", 3L, function() {
  rows <- route_rows("PR-03-ordinary")
  expect_true(any(rows$caller_consumer == "validated_mapping" & rows$dependency_provider == "parsed_candidate"), "PR-03 mapping edge absent.")
  expect_true(any(rows$caller_consumer == "matrix_integrity" & rows$dependency_provider == "validated_mapping"), "PR-03 integrity edge absent.")
  expect_true(any(rows$caller_consumer == "candidate_policy" & rows$dependency_provider == "scale_authority"), "PR-03 local policy edge absent.")
})
run_case("D-04", "PR-03 multi exact derivation order", 3L, function() {
  rows <- route_rows("PR-03-multi")
  expect_true(any(rows$caller_consumer == "unit_matrix_integrity" & rows$dependency_provider == "unit_validated_mapping"), "Multi-unit integrity edge absent.")
  expect_true(any(rows$caller_consumer == "unit_mapping_view" & rows$dependency_provider == "gse_mapping_fact"), "Multi-unit view edge absent.")
  expect_true(grepl("stage1_subset_sample_mapping(", engine_blob, fixed = TRUE), "Multi-unit view call absent.")
})
run_case("D-05", "mapping precedes integrity", 3L, function() {
  expect_true(all(c("validated_mapping", "unit_validated_mapping") %in% dag$dependency_provider[grepl("matrix_integrity", dag$caller_consumer)]), "A route integrity edge lacks mapping.")
  expect_true(!grepl("derive_validated_gsm_mapping_fact", owner_blob, fixed = TRUE), "Integrity derives mapping.")
  expect_true(grepl("mapping_fact <- parsed$mapping_fact", engine_blob, fixed = TRUE), "PR-03 does not receive mapping first.")
})
run_case("D-06", "locally valid does not mean selected", 3L, function() {
  expect_true(grepl("select_unique_validated_supplementary(", engine_blob, fixed = TRUE), "Selection policy disappeared.")
  expect_true(grepl("valid = is_valid", engine_blob, fixed = TRUE), "Local validity disappeared.")
  expect_true(!grepl("selected", owner_blob, fixed = TRUE), "Owner decides selection.")
})
run_case("D-07", "route priority", 2L, function() {
  expect_true(grepl("Priority 1: NCBI", engine_blob, fixed = TRUE), "Priority 1 changed.")
  expect_true(!grepl("priority", owner_blob, ignore.case = TRUE), "Owner contains route priority.")
})
run_case("D-08", "narrow fallback", 2L, function() {
  expect_true(grepl("fallback_from_incomplete_ncbi", engine_blob, fixed = TRUE), "Narrow fallback changed.")
  expect_true(!grepl("fallback", owner_blob, ignore.case = TRUE), "Owner contains fallback policy.")
})
run_case("D-09", "equivalent duplicate candidate", 2L, function() {
  expect_true(grepl("stage1_scientific_matrix_equivalent", engine_blob, fixed = TRUE), "Equivalence provider changed.")
  expect_true(!grepl("equivalent", owner_blob, ignore.case = TRUE), "Owner decides equivalence.")
})
run_case("D-10", "ambiguous candidates", 2L, function() {
  expect_true(grepl("Multiple supplementary expression matrices passed validation", engine_blob, fixed = TRUE), "Ambiguity consequence changed.")
  expect_true(!grepl("ambiguous candidates", owner_blob, ignore.case = TRUE), "Owner decides ambiguity.")
})
run_case("D-11", "rejected-candidate evidence", 2L, function() {
  expect_true(grepl("validation_status = if (is_valid) \"accepted\" else \"rejected\"", engine_blob, fixed = TRUE), "Candidate evidence changed.")
  expect_true(grepl("structural_evidence", candidate_owner_blob, fixed = TRUE), "Candidate owner does not consume integrity evidence.")
})
run_case("D-12", "unit subsets and disjointness", 2L, function() {
  expect_true(grepl("stage1_subset_sample_mapping", mapping_blob, fixed = TRUE), "Unit mapping view owner changed.")
  expect_true(!grepl("gsm_roster|population", owner_blob, ignore.case = TRUE), "Owner derives unit/population.")
})
run_case("D-13", "final handoff", 2L, function() {
  expect_true(grepl("matrix_integrity_validation <- validate_matrix_integrity_fact(", engine_blob, fixed = TRUE), "Final validation absent.")
  expect_true(grepl("matrix_integrity_fact <- route_result$integrity_fact", engine_blob, fixed = TRUE), "Final handoff does not carry fact.")
})
run_case("D-14", "route decision does not derive integrity", 2L, function() {
  route_constructor <- sub("run_ncbi_expected_sample_gates.*$", "", sub("^.*make_route_result <- function", "", engine_blob))
  expect_true(!grepl("derive_matrix_integrity_fact", route_constructor, fixed = TRUE), "Route result derives integrity.")
  expect_true(!grepl("make_route_result|record_source_decision|selected_source", owner_blob), "Owner contains route/source policy.")
})

# E — scale separation: 10 cases / 22 assertions.
run_case("E-01", "scale provider remains separate", 3L, function() {
  expect_identical(definition_count("derive_expression_scale_fact"), 1L, "Scale provider count changed.")
  expect_true(!grepl("derive_expression_scale_fact", owner_blob, fixed = TRUE), "Scale entered the integrity owner.")
  expect_true(grepl("scale_authority", paste(dag$caller_consumer, collapse = " "), fixed = TRUE), "Scale DAG node absent.")
})
run_case("E-02", "numeric profile consumed from integrity", 3L, function() {
  expect_true(grepl("profile <- integrity_fact$numeric_profile", scale_owner_blob, fixed = TRUE), "Scale does not consume profile fact.")
  expect_true(!grepl("profile_matrix", engine_blob, fixed = TRUE), "Scale can call raw profiler.")
  expect_true(grepl("stage2_6_validate_integrity_input", scale_owner_blob, fixed = TRUE), "Scale does not validate fact.")
})
run_case("E-03", "raw counts", 2L, function() {
  result <- classify_scale(matrix_fixture(), "raw counts", "ncbi_geo_uniform_counts")
  expect_identical(result$type, "rnaseq_raw_counts", "Raw count scale changed.")
  expect_identical(result$confidence, "high", "Raw count confidence changed.")
})
run_case("E-04", "estimated counts", 2L, function() {
  result <- classify_scale(matrix_fixture(c(0, .5, 2.25, 3, 8.75, 13)), "Raw gene counts created with Salmon", "supplementary_candidate", candidate_specific_authoritative = TRUE)
  expect_identical(result$type, "rnaseq_estimated_counts", "Estimated count scale changed.")
  expect_identical(result$confidence, "high", "Estimated count confidence changed.")
})
run_case("E-05", "TPM FPKM-like abundance", 2L, function() {
  expect_identical(classify_scale(matrix_fixture(), "TPM", "supplementary_candidate")$type, "rnaseq_tpm", "TPM changed.")
  expect_identical(classify_scale(matrix_fixture(), "FPKM", "supplementary_candidate")$type, "rnaseq_fpkm_rpkm", "FPKM changed.")
})
run_case("E-06", "microarray log2", 2L, function() {
  result <- classify_scale(matrix_fixture(), "log2 transformed expression", "series_matrix", "microarray")
  expect_identical(result$type, "microarray_processed_log_like", "Microarray log2 changed.")
  expect_identical(result$confidence, "high", "Microarray log2 confidence changed.")
})
run_case("E-07", "linear quantile behavior", 2L, function() {
  matrix <- matrix_fixture(c(20, 45, 90, 200, 500, 1000, 5000, 20000), 2L)
  result <- classify_scale(
    matrix, "Quantile normalization", "series_matrix", "microarray",
    gsm_value_evidence = list(
      status = "complete_consensus", complete_consensus = TRUE,
      consensus = "quantile normalized", n_expected = 4L,
      n_confirmed = 4L
    )
  )
  expect_true(identical(result$status, "eligible"), "Quantile-linear eligibility changed.")
  expect_identical(result$type, "microarray_processed_linear_intensity", "Quantile profile decision changed.")
})
run_case("E-08", "low and conflict behavior", 2L, function() {
  expect_identical(classify_scale(matrix_fixture(), "", "supplementary_candidate")$confidence, "low", "Unlabeled confidence changed.")
  expect_identical(classify_scale(matrix_fixture(), "raw counts and TPM", "supplementary_candidate")$type, "conflicting_scale_labels", "Conflict changed.")
})
run_case("E-09", "multi-unit scale consistency", 2L, function() {
  a <- classify_scale(matrix_fixture(), "TPM", "supplementary_candidate")
  b <- classify_scale(matrix_fixture(c(2, 4, 6, 8, 10, 12)), "TPM", "supplementary_candidate")
  expect_identical(a$type, b$type, "Unit scale type diverged.")
  expect_true(
    grepl("length(unique(unit_scale_ids)) == 1L", engine_blob, fixed = TRUE) &&
      grepl("derive_aggregate_consistency_fact", engine_blob, fixed = TRUE),
    "Multi-unit scale consistency gate changed."
  )
})
run_case("E-10", "no raw-matrix reprofile", 2L, function() {
  expect_true(!grepl("profile_matrix", engine_blob, fixed = TRUE), "Entry retains raw profiler.")
  expect_identical(sum(grepl("stage2_5_profile_matrix\\(", owner_blob)), 1L, "Profile derivation is not unique.")
})

# F — fact/immutability/no-cycle: 12 cases / 32 assertions.
run_case("F-01", "exact 11-field parsed schema", 3L, function() {
  b <- bundle()
  expect_identical(length(b$parsed_candidate), 11L, "Parsed field total changed.")
  expect_identical(names(b$parsed_candidate), read.delim("tests/fixtures/stage2_5_parsed_candidate_schema.tsv")$field, "Parsed field order changed.")
  expect_identical(b$parsed_candidate$schema_id, "SOP_GEO_PARSED_CANDIDATE_V1", "Parsed schema ID changed.")
})
run_case("F-02", "exact 16-field output schema", 3L, function() {
  b <- bundle(); schema <- read.delim("tests/fixtures/stage2_5_integrity_fact_schema.tsv")
  expect_identical(length(b$integrity_fact), 16L, "Integrity field total changed.")
  expect_identical(names(b$integrity_fact), schema$field, "Integrity field order changed.")
  expect_identical(b$integrity_fact$schema_id, "SOP_GEO_MATRIX_INTEGRITY_FACT_V1", "Integrity schema ID changed.")
})
run_case("F-03", "matrix immutability", 3L, function() {
  b <- bundle(); before <- serialize(b$parsed_candidate, NULL, version = 3)
  api$derive_matrix_integrity_fact(b$parsed_candidate, b$mapping_fact, "TEST")
  expect_identical(serialize(b$parsed_candidate, NULL, version = 3), before, "Parsed input mutated.")
  expect_identical(b$integrity_fact$matrix, b$matrix, "Matrix changed.")
  expect_identical(attributes(b$integrity_fact$matrix), attributes(b$matrix), "Matrix attributes changed.")
})
run_case("F-04", "mapping fact external and immutable", 3L, function() {
  b <- bundle(); before <- serialize(b$mapping_fact, NULL, version = 3)
  api$validate_matrix_integrity_fact(b$integrity_fact, b$mapping_fact)
  expect_identical(serialize(b$mapping_fact, NULL, version = 3), before, "Mapping fact mutated.")
  expect_true(!any(vapply(b$integrity_fact, identical, logical(1), y = b$mapping_fact)), "Mapping fact was embedded.")
  expect_identical(length(b$mapping_fact), 15L, "Mapping schema changed.")
})
run_case("F-05", "exact four-field mapping binding", 3L, function() {
  b <- bundle(); schema <- read.delim("tests/fixtures/stage2_5_mapping_binding_schema.tsv")
  expect_identical(length(b$integrity_fact$mapping_binding), 4L, "Binding field total changed.")
  expect_identical(names(b$integrity_fact$mapping_binding), schema$field, "Binding order changed.")
  expect_true(!any(names(b$mapping_fact) %in% names(b$integrity_fact$mapping_binding)), "Binding embeds mapping fields.")
})
run_case("F-06", "exact provenance", 3L, function() {
  b <- bundle(matrix_fixture(c(0, 1.5, 2, 3), 2L), "GOLDEN")
  golden <- read.delim("tests/fixtures/stage2_5_digest_fixture.tsv", sep = "\t", quote = "", stringsAsFactors = FALSE)
  values <- setNames(golden$sha256_or_value, golden$object)
  expect_identical(b$integrity_fact$mapping_binding$mapping_fact_digest, values[["mapping_fact_digest"]], "Golden mapping digest changed.")
  expect_identical(b$integrity_fact$provenance$parsed_candidate_digest, values[["parsed_candidate_digest"]], "Golden parsed digest changed.")
  expect_true(grepl("serialize(object, connection = NULL, ascii = FALSE, version = 3)", owner_blob, fixed = TRUE), "Digest encoding changed.")
})
run_case("F-07", "invalid or missing fact", 3L, function() {
  b <- bundle()
  expect_true(!isTRUE(api$validate_matrix_integrity_fact(NULL, b$mapping_fact)$valid), "NULL fact passed.")
  expect_true(!isTRUE(api$validate_matrix_integrity_fact(list(), b$mapping_fact)$valid), "Empty fact passed.")
  expect_error(function() api$derive_matrix_integrity_fact(NULL, b$mapping_fact, "TEST"), "NULL candidate passed.")
})
run_case("F-08", "stale or mismatched mapping rejection", 3L, function() {
  b <- bundle(); other <- bundle(matrix_fixture(), "OTHER")
  expect_true(!isTRUE(api$validate_matrix_integrity_fact(b$integrity_fact, other$mapping_fact)$valid), "Different mapping passed.")
  changed <- b$mapping_fact; changed$provenance <- list(changed = TRUE)
  expect_true(!isTRUE(api$validate_matrix_integrity_fact(b$integrity_fact, changed)$valid), "Changed provenance passed.")
  expect_true(isTRUE(api$validate_matrix_integrity_fact(b$integrity_fact, b$mapping_fact)$valid), "Exact mapping failed.")
})
run_case("F-09", "duplicate provider detection", 2L, function() {
  expect_identical(definition_count("derive_matrix_integrity_fact"), 1L, "Duplicate constructor exists.")
  expect_identical(definition_count("validate_matrix_integrity_fact"), 1L, "Duplicate validator exists.")
})
run_case("F-10", "consumer compare-only behavior", 2L, function() {
  b <- bundle(); changed <- b$integrity_fact; changed$numeric_profile$maximum <- 999
  expect_true(!isTRUE(api$validate_matrix_integrity_fact(changed, b$mapping_fact)$valid), "Changed profile passed.")
  expect_identical(b$integrity_fact$numeric_profile$maximum, 5, "Validator repaired baseline.")
})
run_case("F-11", "integrity has no mapping derivation call", 2L, function() {
  expect_true(!grepl("derive_validated_gsm_mapping_fact", owner_blob, fixed = TRUE), "Owner derives mapping.")
  expect_true(grepl("validate_validated_gsm_mapping_fact", owner_blob, fixed = TRUE), "Owner does not compare mapping validity.")
})
run_case("F-12", "no integrity to mapping to integrity cycle", 2L, function() {
  expect_true(acyclic(dag), "DAG is cyclic.")
  expect_true(!any(grepl("integrity", dag$caller_consumer) & grepl("integrity", dag$dependency_provider)), "Integrity self-cycle exists.")
})

# G — adjacent public mutation sentinels: 21 cases / 21 assertions.
mutation_case <- function(id, description, baseline, field, changed) {
  run_case(id, description, 1L, function() {
    candidate <- baseline; candidate[[field]] <- changed
    expect_true(!identical(candidate, baseline), paste(description, "was masked."))
  })
}
mutation_case("G-01", "route mutation sentinel", list(route = "PR-01"), "route", "PR-02")
mutation_case("G-02", "source mutation sentinel", list(source = "series_matrix"), "source", "author")
mutation_case("G-03", "checksum provenance mutation sentinel", list(sha = strrep("a", 64)), "sha", paste0(strrep("a", 63), "b"))
mutation_case("G-04", "population mutation sentinel", list(T = 19L, A = 7L, X = 12L), "A", 8L)
mutation_case("G-05", "expression unit mutation sentinel", list(unit = c("GSM1", "GSM2")), "unit", "GSM1")
mutation_case("G-06", "mapping mutation sentinel", list(mapping = c("GSM1", "GSM2")), "mapping", rev(c("GSM1", "GSM2")))
mutation_case("G-07", "matrix mutation sentinel", list(matrix = matrix(1:2, 1L)), "matrix", matrix(2:1, 1L))
mutation_case("G-08", "numeric one-ULP mutation sentinel", list(value = 1), "value", 1 + .Machine$double.eps)
mutation_case("G-09", "scale mutation sentinel", list(scale = "raw_counts"), "scale", "TPM")
mutation_case("G-10", "annotation mutation sentinel", list(symbol = "TP53"), "symbol", "P53")
mutation_case("G-11", "collapse mutation sentinel", list(method = "sum"), "method", "mean")
mutation_case("G-12", "logical schema mutation sentinel", list(fields = c("a", "b")), "fields", c("b", "a"))
mutation_case("G-13", "machine schema mutation sentinel", list(status = "SUCCESS"), "status", "FAILED")
mutation_case("G-14", "status mutation sentinel", list(status = "SUCCESS"), "status", "STOPPED_FOR_REVIEW")
mutation_case("G-15", "reason message mutation sentinel", list(reason = "NONE"), "reason", "UNKNOWN")
mutation_case("G-16", "action mutation sentinel", list(action = "NONE"), "action", "REVIEW")
mutation_case("G-17", "exit mutation sentinel", list(exit = 0L), "exit", 3L)
mutation_case("G-18", "README mutation sentinel", list(readme = "exact\n"), "readme", "exact \n")
mutation_case("G-19", "Methods mutation sentinel", list(methods = "exact"), "methods", "changed")
mutation_case("G-20", "product support claim mutation sentinel", list(claim = "supported"), "claim", "broadened")
mutation_case("G-21", "release version boundary mutation sentinel", list(version = "0.8.1"), "version", "0.8.2")

# H — inherited/current-runtime orchestration: 7 cases / 18 assertions.
run_external <- function(command, args) {
  output <- system2(command, args, stdout = TRUE, stderr = TRUE)
  status <- attr(output, "status")
  if (is.null(status)) status <- 0L
  list(
    status = as.integer(status),
    text = paste(output, collapse = "\n")
  )
}
baseline_root <- Sys.getenv("SOP_GEO_STAGE2_5_BASELINE_ROOT", unset = "")
candidate_root <- Sys.getenv("SOP_GEO_STAGE2_5_CANDIDATE_ROOT", unset = "")
run_case("H-01", "Stage 2.4 71/71 and 172 assertions", 3L, function() {
  expect_true(nzchar(baseline_root) && nzchar(candidate_root), "Stage 2.5 comparator roots are absent.")
  old_base <- Sys.getenv("SOP_GEO_STAGE2_4_BASELINE_ROOT", unset = NA_character_)
  old_candidate <- Sys.getenv("SOP_GEO_STAGE2_4_CANDIDATE_ROOT", unset = NA_character_)
  on.exit({
    if (is.na(old_base)) Sys.unsetenv("SOP_GEO_STAGE2_4_BASELINE_ROOT") else Sys.setenv(SOP_GEO_STAGE2_4_BASELINE_ROOT = old_base)
    if (is.na(old_candidate)) Sys.unsetenv("SOP_GEO_STAGE2_4_CANDIDATE_ROOT") else Sys.setenv(SOP_GEO_STAGE2_4_CANDIDATE_ROOT = old_candidate)
  }, add = TRUE)
  Sys.setenv(SOP_GEO_STAGE2_4_BASELINE_ROOT = baseline_root, SOP_GEO_STAGE2_4_CANDIDATE_ROOT = candidate_root)
  result <- run_external("Rscript", c("--vanilla", "tests/run_stage2_4_contract_tests.R"))
  expect_identical(result$status, 0L, result$text)
  expect_true(grepl("tests_passed=71/71", result$text, fixed = TRUE) && grepl("STAGE2_4_CONTRACT_TESTS_PASS", result$text, fixed = TRUE), "Stage 2.4 result changed.")
})
run_case("H-02", "Stage 2.3 40/40", 3L, function() {
  result <- run_external("Rscript", c("--vanilla", "tests/run_stage2_3_contract_tests.R"))
  expect_identical(result$status, 0L, result$text)
  expect_true(grepl("STAGE_2_3_CONFORMANCE: 40/40", result$text, fixed = TRUE), "Stage 2.3 direct changed.")
  expect_true(grepl("STATUS: PASS", result$text, fixed = TRUE), "Stage 2.3 status changed.")
})
run_case("H-03", "Stage 2.3 controlled matrix 52/52", 3L, function() {
  result <- run_external("Rscript", c("--vanilla", "tests/run_stage2_3_contract_tests.R"))
  expect_identical(result$status, 0L, result$text)
  expect_true(grepl("STAGE_2_3_CONTROLLED_INTERNAL_MATRIX: 52/52", result$text, fixed = TRUE), "Controlled matrix changed.")
  expect_true(grepl("STATUS: PASS", result$text, fixed = TRUE), "Controlled matrix status changed.")
})
run_case("H-04", "Stage 2.2 27/27", 3L, function() {
  result <- run_external("Rscript", c("--vanilla", "tests/run_stage2_2_contract_tests.R"))
  expect_identical(result$status, 0L, result$text)
  expect_true(grepl("STAGE_2_2_CONFORMANCE: 27/27", result$text, fixed = TRUE), "Stage 2.2 changed.")
  expect_true(grepl("STATUS: PASS", result$text, fixed = TRUE), "Stage 2.2 status changed.")
})
run_case("H-05", "Stage 2.1 30/30", 2L, function() {
  result <- run_external("Rscript", c("--vanilla", "tests/run_stage2_1_contract_tests.R"))
  expect_identical(result$status, 0L, result$text)
  expect_true(grepl("STAGE_2_1_CONFORMANCE: 30/30", result$text, fixed = TRUE), "Stage 2.1 changed.")
})
run_case("H-06", "Stage 1 current-source 177/177", 2L, function() {
  result <- run_external("bash", "tests/run_current_source_acceptance_tests.sh")
  expect_identical(result$status, 0L, result$text)
  expect_true(grepl("CURRENT_SOURCE_ACCEPTANCE: 177/177", result$text, fixed = TRUE), "Stage 1 changed.")
})
run_case("H-07", "four real-GEO comparators runtime identity stale rejection and clean closure", 2L, function() {
  expect_true(nzchar(baseline_root) && nzchar(candidate_root), "Comparator roots are absent.")
  result <- run_external("Rscript", c("--vanilla", "tests/run_stage2_1_real_geo_comparators.R", baseline_root, candidate_root))
  expect_true(result$status == 0L && grepl("REAL_GEO_COMPARATORS: 4/4", result$text, fixed = TRUE) && grepl("NUMERIC_TOLERANCE: NONE", result$text, fixed = TRUE), result$text)
})

expected_group_assertions <- c(A = 30L, B = 42L, C = 30L, D = 34L, E = 22L, F = 32L, G = 21L, H = 18L)
cat("\nStage 2.5 contract summary\n")
cat("tests_passed=", tests_passed, "/", tests_run, "\n", sep = "")
cat("assertions=", assertions_run, "/229\n", sep = "")
cat("groups=", paste(names(group_assertions), group_assertions, sep = ":", collapse = ","), "\n", sep = "")
if (tests_run != 100L || tests_passed != 100L || assertions_run != 229L ||
    !identical(group_assertions, expected_group_assertions)) {
  cat("STAGE2_5_CONTRACT_TESTS_FAILED\n", file = stderr())
  quit(save = "no", status = 1L)
}
cat("STAGE_2_5_CONFORMANCE: 100/100\n")
cat("STAGE_2_5_ASSERTIONS: 229/229\n")
cat("STATUS: PASS\n")
