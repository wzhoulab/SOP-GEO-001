#!/usr/bin/env Rscript

# Frozen Stage 2.6 direct conformance: exactly 78 named cases / 228 assertions.
# --inventory registers and proves the complete denominator without loading the
# Stage 2.6 production owner. This is the Slice-1 implementation-independent
# materialization proof required by the reimplementation addendum.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root, TZ = "UTC")

source("tests/lib/stage2_4_contract_helpers.R", local = TRUE)
source("tests/lib/stage2_5_contract_helpers.R", local = TRUE)
source("tests/lib/stage2_6_contract_helpers.R", local = TRUE)

case_registry <- list()
register_case <- function(id, description, expected_assertions, fn) {
  if (id %in% names(case_registry)) stop("Duplicate Stage 2.6 case: ", id)
  case_registry[[id]] <<- list(
    id = id, description = description,
    expected_assertions = as.integer(expected_assertions), fn = fn
  )
  invisible(NULL)
}

expect_true <- function(value, message) {
  assertions_run <<- assertions_run + 1L
  if (!isTRUE(value)) stop(message, call. = FALSE)
  invisible(TRUE)
}
expect_false <- function(value, message) expect_true(!isTRUE(value), message)
expect_identical <- function(observed, expected, message) {
  assertions_run <<- assertions_run + 1L
  if (!identical(observed, expected)) {
    stop(
      message, "\nObserved: ",
      paste(capture.output(str(observed)), collapse = " "),
      "\nExpected: ", paste(capture.output(str(expected)), collapse = " "),
      call. = FALSE
    )
  }
  invisible(TRUE)
}
expect_error <- function(fn, message) {
  condition <- stage2_6_capture_condition(fn)
  expect_true(inherits(condition, "error"), message)
  condition
}

fixture <- function(...) stage2_6_owner_fixture(api, ...)
validate_fixture <- function(value) {
  api$validate_expression_scale_fact(
    value$scale_fact, value$integrity_fact, value$evidence_bundle
  )
}
controlled_fields <- c(
  "scale_id", "scale_label", "source_declared_wording", "transform_state"
)

# A — owner/loader: 4 cases / 12 assertions.
register_case("A-01", "unique derive binding", 3L, function() {
  expect_true(is.function(api$derive_expression_scale_fact), "Derive API is absent.")
  expect_identical(definition_count("derive_expression_scale_fact"), 1L, "Derive provider is not unique.")
  expect_identical(formals(api$derive_expression_scale_fact) |> names(), c("integrity_fact", "evidence_bundle"), "Derive signature changed.")
})
register_case("A-02", "unique validate binding", 3L, function() {
  expect_true(is.function(api$validate_expression_scale_fact), "Validate API is absent.")
  expect_identical(definition_count("validate_expression_scale_fact"), 1L, "Validate provider is not unique.")
  expect_identical(formals(api$validate_expression_scale_fact) |> names(), c("scale_fact", "integrity_fact", "evidence_bundle"), "Validate signature changed.")
})
register_case("A-03", "deterministic module load", 3L, function() {
  manifest <- stage2_6_read_fixture("software_tree_manifest.tsv")
  row <- which(manifest$relative_posix_path == owner_path)
  expect_identical(length(row), 1L, "Owner manifest row is absent or duplicated.")
  expect_identical(manifest$sha256[[row]], sha256(owner_path), "Owner manifest identity is stale.")
  expect_true(grepl("scientific_scale_authority.R", engine_blob, fixed = TRUE), "Entrypoint does not load the owner.")
})
register_case("A-04", "no second public API", 3L, function() {
  bindings <- grep("expression_scale_fact$", ls(api), value = TRUE)
  expect_identical(sort(bindings), sort(c("derive_expression_scale_fact", "validate_expression_scale_fact")), "Public scale API set changed.")
  expect_false(exists("build_expression_scale_evidence", envir = api, inherits = FALSE), "Evidence builder leaked publicly.")
  expect_false(grepl("commandArgs|quit\\(", owner_blob), "Owner is independently runnable.")
})

# B — dependency DAG: 4 cases / 10 assertions.
register_case("B-01", "integrity precedes scale", 3L, function() {
  expect_true(stage2_6_acyclic(dag), "Frozen route DAG is cyclic.")
  expect_true(any(dag$caller_consumer == "scale_authority" & dag$dependency_provider == "matrix_integrity"), "Integrity-to-scale edge is absent.")
  expect_true(all(c("PR-01", "PR-02", "PR-03-ordinary", "PR-03-multi") %in% dag$route), "Route DAG coverage is incomplete.")
})
register_case("B-02", "no reverse integrity edge", 3L, function() {
  expect_false(any(dag$caller_consumer == "matrix_integrity" & grepl("scale", dag$dependency_provider)), "Scale feeds integrity.")
  expect_false(grepl("derive_matrix_integrity_fact|stage2_5_profile_matrix", owner_blob), "Owner derives or profiles integrity.")
  expect_false(grepl("derive_validated_gsm_mapping_fact", owner_blob, fixed = TRUE), "Owner derives mapping.")
})
register_case("B-03", "no orchestration import", 2L, function() {
  expect_false(grepl("make_route_result|record_source_decision|stage1_stop_review", owner_blob), "Owner imports orchestration/terminal policy.")
  expect_false(grepl("main\\s*\\(|source_decision_rows|selected_source", owner_blob), "Owner imports lifecycle state.")
})
register_case("B-04", "no route selector import", 2L, function() {
  expect_false(grepl("select_unique_validated_supplementary|prepare_lower_routes|accept_ncbi_route|supplementary_route", owner_blob), "Owner imports route selection.")
  expect_false(grepl("fallback|priority", owner_blob, ignore.case = TRUE), "Owner contains fallback/priority policy.")
})

# C — schemas: 4 cases / 14 assertions.
register_case("C-01", "exact ten-field evidence bundle", 4L, function() {
  value <- fixture()
  expected <- schema$object == "evidence_bundle"
  expect_identical(length(value$evidence_bundle), 10L, "Evidence bundle width changed.")
  expect_identical(names(value$evidence_bundle), schema$field_or_value[expected], "Evidence bundle order changed.")
  expect_identical(value$evidence_bundle$schema_id, "SOP_GEO_SCALE_EVIDENCE_BUNDLE_V1", "Evidence schema ID changed.")
  expect_true(isTRUE(value$evidence_bundle$candidate_specific_authoritative %in% c(TRUE, FALSE)), "Candidate flag type changed.")
})
register_case("C-02", "exact twelve-field scale fact", 4L, function() {
  value <- fixture(authoritative_text = "TPM")
  expected <- schema$object == "scale_fact"
  expect_identical(length(value$scale_fact), 12L, "Scale fact width changed.")
  expect_identical(names(value$scale_fact), schema$field_or_value[expected], "Scale fact order changed.")
  expect_identical(value$scale_fact$schema_id, "SOP_GEO_EXPRESSION_SCALE_FACT_V1", "Scale schema ID changed.")
  expect_true(isTRUE(validate_fixture(value)$valid), "Exact scale fact does not validate.")
})
register_case("C-03", "exact controlled four-field projection", 3L, function() {
  value <- fixture(authoritative_text = "TPM")$scale_fact
  expect_identical(names(value)[match(controlled_fields, names(value))], controlled_fields, "Controlled projection order changed.")
  expect_identical(unname(unlist(value[controlled_fields])), c("tpm", "TPM", "TPM", "none"), "Controlled projection changed.")
  expect_identical(length(value$numeric_profile_binding), 4L, "Binding width changed.")
})
register_case("C-04", "exact types order and nullability", 3L, function() {
  value <- fixture(profile = "negative_small")$scale_fact
  expect_true(is.character(value$type) && length(value$type) == 1L, "Scale type is not scalar character.")
  expect_true(all(vapply(value[controlled_fields], function(x) is.character(x) && length(x) == 1L, logical(1))), "Controlled absence type changed.")
  expect_true(all(vapply(value[controlled_fields], is.na, logical(1))), "Low-result controlled absence changed.")
})

# D — counts: 6 cases / 18 assertions.
register_case("D-01", "NCBI raw high", 3L, function() {
  value <- fixture(source_type = "ncbi_geo_uniform_counts", authoritative_text = "NCBI uniformly computed counts")$scale_fact
  expect_identical(value$type, "rnaseq_raw_counts", "NCBI raw type changed.")
  expect_identical(value$confidence, "high", "NCBI raw confidence changed.")
  expect_identical(value$scale_id, "raw_counts", "NCBI controlled scale changed.")
})
register_case("D-02", "labeled raw compatible", 3L, function() {
  value <- fixture(authoritative_text = "raw gene counts", candidate_specific_authoritative = TRUE)$scale_fact
  expect_identical(value$type, "rnaseq_raw_counts", "Labeled raw type changed.")
  expect_identical(value$confidence, "high", "Labeled raw confidence changed.")
  expect_identical(value$transform_state, "none", "Raw transform changed.")
})
register_case("D-03", "raw shape conflict", 3L, function() {
  value <- fixture(profile = "negative_small", authoritative_text = "raw gene counts", candidate_specific_authoritative = TRUE)$scale_fact
  expect_identical(value$type, "transformed_unknown", "Raw-shape conflict outcome changed.")
  expect_identical(value$confidence, "low", "Raw-shape conflict confidence changed.")
  expect_true(is.na(value$scale_id), "Raw-shape conflict gained a controlled scale.")
})
register_case("D-04", "strict estimated fractional", 3L, function() {
  value <- fixture(profile = "fractional_small", authoritative_text = "raw gene counts created with Salmon", candidate_specific_authoritative = TRUE)$scale_fact
  expect_identical(value$type, "rnaseq_estimated_counts", "Estimated-count type changed.")
  expect_identical(value$confidence, "high", "Estimated-count confidence changed.")
  expect_identical(value$scale_id, "estimated_counts", "Estimated-count projection changed.")
})
register_case("D-05", "quantifier-only rejected", 3L, function() {
  value <- fixture(profile = "fractional_small", authoritative_text = "Salmon quantification")$scale_fact
  expect_false(identical(value$type, "rnaseq_estimated_counts"), "Quantifier name established estimated counts.")
  expect_identical(value$confidence, "low", "Quantifier-only confidence changed.")
  expect_true(is.na(value$scale_id), "Quantifier-only result gained a controlled scale.")
})
register_case("D-06", "estimated-normalized conflict", 3L, function() {
  value <- fixture(profile = "fractional_small", authoritative_text = "raw gene counts created with Salmon; normalized abundance", candidate_specific_authoritative = TRUE)$scale_fact
  expect_identical(value$type, "conflicting_scale_labels", "Estimated-normalized conflict changed.")
  expect_identical(value$confidence, "low", "Estimated-normalized confidence changed.")
  expect_true(is.na(value$scale_id), "Conflict gained a controlled scale.")
})

# E — abundance: 5 cases / 15 assertions.
for (entry in list(
  c("E-01", "TPM", "rnaseq_tpm", "tpm"),
  c("E-02", "FPKM", "rnaseq_fpkm_rpkm", "fpkm_or_rpkm"),
  c("E-03", "RPKM", "rnaseq_fpkm_rpkm", "fpkm_or_rpkm"),
  c("E-04", "CPM", "rnaseq_cpm", "cpm")
)) local({
  item <- entry
  register_case(item[[1L]], item[[2L]], 3L, function() {
    value <- fixture(profile = "fractional_small", authoritative_text = item[[2L]], candidate_specific_authoritative = TRUE)$scale_fact
    expect_identical(value$type, item[[3L]], paste(item[[2L]], "type changed."))
    expect_identical(value$confidence, "high", paste(item[[2L]], "confidence changed."))
    expect_identical(value$scale_id, item[[4L]], paste(item[[2L]], "projection changed."))
  })
})
register_case("E-05", "negative abundance conflict", 3L, function() {
  value <- fixture(profile = "negative_small", authoritative_text = "TPM", candidate_specific_authoritative = TRUE)$scale_fact
  expect_false(identical(value$type, "rnaseq_tpm"), "Negative TPM was accepted.")
  expect_identical(value$confidence, "low", "Negative abundance confidence changed.")
  expect_true(is.na(value$scale_id), "Negative abundance gained a controlled scale.")
})

# F — log/transformed: 4 cases / 12 assertions.
register_case("F-01", "processed log2", 3L, function() {
  value <- fixture(source_type = "series_matrix", technology = "microarray", authoritative_text = "log2 transformed expression")$scale_fact
  expect_identical(value$type, "microarray_processed_log_like", "Microarray log type changed.")
  expect_identical(value$confidence, "high", "Microarray log confidence changed.")
  expect_identical(value$transform_state, "log_transformed", "Log transform projection changed.")
})
register_case("F-02", "complete sample-description log2", 3L, function() {
  consensus <- data.frame(field = "description", text = "log2 transformed", n_samples = 3L, evidence = "complete consensus", stringsAsFactors = FALSE)
  value <- fixture(source_type = "series_matrix", technology = "microarray", sample_description_evidence = consensus)$scale_fact
  expect_identical(value$type, "microarray_processed_log_like", "Sample-description reclassification changed.")
  expect_identical(value$confidence, "high", "Sample-description confidence changed.")
  expect_true(any(grepl("complete consensus", value$evidence, fixed = TRUE)), "Sample-description evidence order is absent.")
})
register_case("F-03", "incomplete consensus ignored", 3L, function() {
  value <- fixture(source_type = "series_matrix", technology = "microarray", sample_description_evidence = NULL)$scale_fact
  expect_false(identical(value$confidence, "high"), "Absent consensus promoted confidence.")
  expect_false(any(grepl("sample-description", value$evidence, ignore.case = TRUE)), "Absent consensus created evidence.")
  expect_identical(value$scale_id, "processed_signal_intensity", "Absent consensus changed the numeric-compatible projection.")
})
register_case("F-04", "VST and rlog preserved", 3L, function() {
  vst <- fixture(profile = "negative_small", authoritative_text = "VST")$scale_fact
  rlog <- fixture(profile = "negative_small", authoritative_text = "rlog")$scale_fact
  expect_identical(vst$type, "rnaseq_vst", "VST changed.")
  expect_identical(rlog$type, "rnaseq_rlog", "rlog changed.")
  expect_identical(c(vst$transform_state, rlog$transform_state), c("variance_stabilizing_transform", "regularized_log"), "Transformed projections changed.")
})

# G — linear/quantile: 5 cases / 16 assertions.
register_case("G-01", "MAS5 linear", 3L, function() {
  value <- fixture(profile = "linear_large", source_type = "series_matrix", technology = "microarray", authoritative_text = "MAS 5.0 processed intensity")$scale_fact
  expect_identical(value$type, "microarray_processed_linear_intensity", "MAS5 type changed.")
  expect_identical(value$confidence, "high", "MAS5 confidence changed.")
  expect_identical(value$transform_state, "none", "MAS5 transform changed.")
})
register_case("G-02", "complete quantile eligible", 4L, function() {
  gsm <- list(status = "complete_consensus", complete_consensus = TRUE, consensus = "quantile normalized", n_expected = 4L, n_confirmed = 4L)
  value <- fixture(profile = "linear_large", source_type = "series_matrix", technology = "microarray", authoritative_text = "Quantile normalization", gsm_value_evidence = gsm)$scale_fact
  expect_identical(value$status, "eligible", "Quantile eligibility changed.")
  expect_identical(value$type, "microarray_processed_linear_intensity", "Quantile final type changed.")
  expect_identical(value$confidence, "high", "Quantile confidence changed.")
  expect_true(any(grepl("quantile", value$evidence, ignore.case = TRUE)), "Quantile evidence is absent.")
})
register_case("G-03", "primary metadata missing", 3L, function() {
  gsm <- list(status = "complete_consensus", complete_consensus = TRUE, consensus = "quantile normalized", n_expected = 4L, n_confirmed = 4L)
  value <- fixture(profile = "linear_large", source_type = "series_matrix", technology = "microarray", gsm_value_evidence = gsm)$scale_fact
  expect_identical(value$status, "primary_quantile_metadata_missing", "Primary-metadata status changed.")
  expect_identical(value$confidence, "low", "Primary-metadata result was promoted.")
  expect_true(is.na(value$scale_id), "Primary-metadata failure gained a controlled scale.")
})
register_case("G-04", "GSM consensus missing", 3L, function() {
  value <- fixture(profile = "linear_large", source_type = "series_matrix", technology = "microarray", authoritative_text = "Quantile normalization")$scale_fact
  expect_identical(value$status, "gsm_quantile_consensus_missing", "GSM-missing status changed.")
  expect_identical(value$confidence, "low", "GSM-missing result was promoted.")
  expect_true(is.na(value$scale_id), "GSM-missing result gained a controlled scale.")
})
register_case("G-05", "explicit-log and numeric mismatch", 3L, function() {
  gsm <- list(status = "complete_consensus", complete_consensus = TRUE, consensus = "quantile normalized", n_expected = 3L, n_confirmed = 3L)
  conflict <- fixture(profile = "linear_large", source_type = "series_matrix", technology = "microarray", authoritative_text = "Quantile normalization; log2 transformed", gsm_value_evidence = gsm)$scale_fact
  mismatch <- fixture(profile = "negative_small", source_type = "series_matrix", technology = "microarray", authoritative_text = "Quantile normalization", gsm_value_evidence = gsm)$scale_fact
  expect_identical(conflict$status, "explicit_log_conflict", "Explicit-log conflict changed.")
  expect_identical(mismatch$status, "numeric_profile_mismatch", "Numeric mismatch changed.")
  expect_true(all(c(conflict$confidence, mismatch$confidence) == "low"), "Ineligible quantile result was promoted.")
})

# H — low/conflict: 6 cases / 18 assertions.
register_case("H-01", "multiple labels", 3L, function() {
  value <- fixture(authoritative_text = "TPM and raw counts", candidate_specific_authoritative = TRUE)$scale_fact
  expect_identical(value$type, "conflicting_scale_labels", "Multiple-label outcome changed.")
  expect_identical(value$confidence, "low", "Multiple-label confidence changed.")
  expect_true(isTRUE(validate_fixture(within(fixture(authoritative_text = "TPM and raw counts", candidate_specific_authoritative = TRUE), scale_fact <- value))$valid), "Conflict fact is invalid.")
})
register_case("H-02", "count-normalized conflict", 3L, function() {
  value <- fixture(profile = "fractional_small", authoritative_text = "estimated gene counts with RSEM and normalized expression", candidate_specific_authoritative = TRUE)$scale_fact
  expect_identical(value$type, "conflicting_scale_labels", "Count-normalized conflict changed.")
  expect_identical(value$confidence, "low", "Count-normalized confidence changed.")
  expect_true(is.na(value$scale_id), "Conflict gained controlled projection.")
})
register_case("H-03", "count-like unknown", 3L, function() {
  value <- fixture(profile = "integer_large")$scale_fact
  expect_identical(value$type, "count_like_unknown", "Count-like unknown changed.")
  expect_identical(value$confidence, "low", "Count-like confidence changed.")
  expect_true(is.na(value$scale_id), "Count-like unknown gained controlled projection.")
})
register_case("H-04", "linear unknown", 3L, function() {
  value <- fixture(profile = "linear_fractional_large", source_type = "series_matrix", technology = "microarray")$scale_fact
  expect_identical(value$type, "microarray_linear_intensity_unknown", "Linear unknown changed.")
  expect_identical(value$confidence, "low", "Linear unknown confidence changed.")
  expect_true(is.na(value$scale_id), "Linear unknown gained controlled projection.")
})
register_case("H-05", "transformed unknown", 3L, function() {
  value <- fixture(profile = "negative_small")$scale_fact
  expect_identical(value$type, "transformed_unknown", "Transformed unknown changed.")
  expect_identical(value$confidence, "low", "Transformed unknown confidence changed.")
  expect_true(is.na(value$scale_id), "Transformed unknown gained controlled projection.")
})
register_case("H-06", "low remains low", 3L, function() {
  value <- fixture(profile = "integer_large")
  expect_identical(value$scale_fact$confidence, "low", "Low confidence changed.")
  expect_true(isTRUE(validate_fixture(value)$valid), "Valid low fact was rejected.")
  expect_false(any(c("high", "medium") == value$scale_fact$confidence), "Low fact was promoted.")
})

# I — early-ID separation: 4 cases / 12 assertions.
register_case("I-01", "one exact early ID", 3L, function() {
  expect_true(grepl("sum(scale_hits) == 1L", engine_blob, fixed = TRUE), "Exact early-ID gate changed.")
  expect_true(grepl("independent_scale_id", engine_blob, fixed = TRUE), "Early-ID evidence disappeared.")
  expect_false(grepl("independent_scale_id", owner_blob, fixed = TRUE), "Early mapping ID entered owner.")
})
register_case("I-02", "ambiguous early ID absent", 3L, function() {
  expect_true(grepl("sum(scale_hits) == 1L", engine_blob, fixed = TRUE), "Ambiguous early-ID rule changed.")
  expect_true(grepl("independent_scale_id <- NA_character_", engine_blob, fixed = TRUE), "Early-ID absence changed.")
  expect_false(grepl("scale_hits", owner_blob, fixed = TRUE), "Owner reconstructs early IDs.")
})
register_case("I-03", "mapping-affix use only", 3L, function() {
  expect_true(grepl("validated_scale_id = independent_scale_id", engine_blob, fixed = TRUE), "Early ID no longer feeds mapping.")
  expect_true(grepl("stage1_affix_scale_token", mapping_blob, fixed = TRUE), "Mapping affix owner changed.")
  expect_false(grepl("affix|boundary_suffix", owner_blob, ignore.case = TRUE), "Final scale owner contains mapping-affix policy.")
})
register_case("I-04", "final fact cannot remap", 3L, function() {
  value <- fixture(authoritative_text = "TPM")
  expect_false("mapping_fact" %in% names(value$scale_fact), "Scale fact embeds mapping.")
  expect_false(grepl("mapping", paste(names(value$scale_fact), collapse = " ")), "Scale schema gained mapping fields.")
  expect_false(grepl("derive_validated_gsm_mapping_fact|stage1_map_sample_headers", owner_blob), "Owner can remap.")
})

# J — numeric ownership: 4 cases / 12 assertions.
register_case("J-01", "exact profile binding", 3L, function() {
  value <- fixture(authoritative_text = "TPM")
  expected <- schema$field_or_value[schema$object == "numeric_profile_binding"]
  expect_identical(names(value$scale_fact$numeric_profile_binding), expected, "Binding schema changed.")
  expect_identical(value$scale_fact$numeric_profile_binding$integrity_variant, value$integrity_fact$variant, "Integrity variant binding changed.")
  expect_true(all(nchar(unlist(value$scale_fact$numeric_profile_binding[1:3])) == 64L), "Binding digests are malformed.")
})
register_case("J-02", "no raw-profiler call", 3L, function() {
  expect_false(grepl("stage2_5_profile_matrix|profile_matrix\\s*\\(", owner_blob), "Owner profiles raw matrix.")
  expect_false(grepl("quantile\\s*\\(|median\\s*\\(|rowSums\\s*\\(", owner_blob), "Owner computes a numeric profile.")
  expect_true(grepl("numeric_profile", owner_blob, fixed = TRUE), "Owner does not consume integrity profile.")
})
register_case("J-03", "stale integrity rejected", 3L, function() {
  value <- fixture(authoritative_text = "TPM")
  stale <- value$integrity_fact; stale$numeric_profile$maximum <- stale$numeric_profile$maximum + 1
  expect_false(isTRUE(api$validate_expression_scale_fact(value$scale_fact, stale, value$evidence_bundle)$valid), "Stale integrity passed.")
  expect_error(function() api$derive_expression_scale_fact(stale, value$evidence_bundle), "Malformed integrity derived a fact.")
  expect_true(isTRUE(validate_fixture(value)$valid), "Exact integrity failed.")
})
register_case("J-04", "exact matrix unchanged", 3L, function() {
  integrity <- stage2_6_integrity_bundle(api)
  before <- serialize(integrity$integrity_fact, NULL, version = 3)
  api$derive_expression_scale_fact(integrity$integrity_fact, stage2_6_evidence_bundle(source_identity = integrity$integrity_fact$source_identity, authoritative_text = "TPM"))
  expect_identical(serialize(integrity$integrity_fact, NULL, version = 3), before, "Owner mutated integrity input.")
  expect_identical(integrity$integrity_fact$matrix, integrity$matrix, "Owner changed matrix.")
  expect_false("matrix" %in% names(fixture()$scale_fact), "Scale fact embeds matrix.")
})

# K — route order: 5 cases / 15 assertions.
for (entry in list(
  c("K-01", "PR-01", "selected_scale_fact"),
  c("K-02", "PR-02", "ncbi_scale_fact"),
  c("K-03", "PR-03-ordinary", "candidate_scale_fact"),
  c("K-04", "PR-03-multi", "unit_scale_fact")
)) local({
  item <- entry
  register_case(item[[1L]], paste(item[[2L]], "order"), 3L, function() {
    rows <- dag[dag$route == item[[2L]], , drop = FALSE]
    expect_true(any(grepl("integrity", rows$dependency_provider) & grepl("scale", rows$caller_consumer)), paste(item[[2L]], "integrity-to-scale edge absent."))
    expect_true(any(grepl("policy", rows$caller_consumer) & grepl("scale", rows$dependency_provider)), paste(item[[2L]], "scale-to-policy edge absent."))
    expect_true(grepl(item[[3L]], engine_blob, fixed = TRUE), paste(item[[2L]], "production fact transport absent."))
  })
})
register_case("K-05", "metadata-only has no scale fact", 3L, function() {
  route <- route_ledger[route_ledger$class == "route" & route_ledger$id == "metadata_only", ]
  expect_identical(route$baseline_value, "no_integrity", "Metadata-only integrity boundary changed.")
  expect_identical(route$required_consequence_or_identity, "no_scale_fact", "Metadata-only scale boundary changed.")
  expect_false(any(grepl(
    "metadata_only.*derive_expression_scale_fact",
    readLines(engine_path, warn = FALSE)
  )), "Metadata-only path derives scale.")
})

# L — candidate policy: 4 cases / 12 assertions.
register_case("L-01", "accepted fact consumed", 3L, function() {
  expect_true(grepl("candidate_scale_fact", engine_blob, fixed = TRUE), "Candidate does not carry scale fact.")
  expect_true(grepl("validate_expression_scale_fact", engine_blob, fixed = TRUE), "Candidate fact is not validated.")
  expect_false(grepl("validation_status", owner_blob, fixed = TRUE), "Owner decides candidate acceptance.")
})
register_case("L-02", "low rejected locally", 3L, function() {
  value <- fixture(profile = "integer_large")$scale_fact
  expect_identical(value$confidence, "low", "Low fact changed.")
  expect_true(grepl("scale_fact\\$confidence == \"low\"", engine_blob), "Candidate low minimum is absent.")
  expect_false(grepl("rejected", owner_blob, fixed = TRUE), "Owner rejects candidates.")
})
register_case("L-03", "equivalent candidates compared downstream", 3L, function() {
  expect_true(grepl("stage1_scientific_matrix_equivalent", engine_blob, fixed = TRUE), "Equivalent-candidate comparison disappeared.")
  expect_false(grepl("equivalent", owner_blob, ignore.case = TRUE), "Owner compares candidates.")
  expect_true(any(migration$symbol_or_region == "candidate_result_minimum" & migration$disposition == "COMPARE_ONLY"), "Candidate compare-only ledger changed.")
})
register_case("L-04", "ambiguous route blocks outside owner", 3L, function() {
  expect_true(grepl("Multiple supplementary expression matrices passed validation", engine_blob, fixed = TRUE), "Ambiguity consequence changed.")
  expect_false(grepl("ambiguous", owner_blob, ignore.case = TRUE), "Owner decides ambiguity.")
  expect_true(grepl("select_unique_validated_supplementary", engine_blob, fixed = TRUE), "Route selector disappeared.")
})

# M — multi-unit: 4 cases / 12 assertions.
register_case("M-01", "per-unit fact cardinality", 3L, function() {
  expect_true(grepl("unit_scale_fact", engine_blob, fixed = TRUE), "Per-unit scale fact is absent.")
  expect_true(grepl("lapply|vapply|for \\(", engine_blob), "Per-unit orchestration disappeared.")
  expect_false(grepl("unit_scale_fact", owner_blob, fixed = TRUE), "Owner owns unit cardinality.")
})
register_case("M-02", "equal scales consistent", 3L, function() {
  a <- fixture(authoritative_text = "TPM", scope_id = "unit:A")$scale_fact
  b <- fixture(authoritative_text = "TPM", scope_id = "unit:B")$scale_fact
  expect_identical(a$scale_id, b$scale_id, "Equal unit scales diverged.")
  expect_identical(c(a$scope_id, b$scope_id), c("unit:A", "unit:B"), "Unit scopes collapsed.")
  expect_true(
    grepl("length\\(unique\\(unit_scale_ids\\)\\) == 1L", engine_blob) &&
      grepl("derive_aggregate_consistency_fact", engine_blob, fixed = TRUE),
    "Multi-unit consistency gate changed."
  )
})
register_case("M-03", "unequal scales unchanged", 3L, function() {
  a <- fixture(authoritative_text = "TPM", scope_id = "unit:A")$scale_fact
  b <- fixture(authoritative_text = "raw counts", scope_id = "unit:B", candidate_specific_authoritative = TRUE)$scale_fact
  expect_false(identical(a$scale_id, b$scale_id), "Unequal scales were coerced.")
  expect_identical(c(a$scale_id, b$scale_id), c("tpm", "raw_counts"), "Unit facts changed.")
  expect_false(grepl("coerce|harmonize", owner_blob, ignore.case = TRUE), "Owner harmonizes unit scales.")
})
register_case("M-04", "no unit/population rewrite", 3L, function() {
  expect_false(grepl("population|gsm_roster|expression_unit", owner_blob, ignore.case = TRUE), "Owner rewrites population/unit facts.")
  expect_identical(sha256("R/scientific_population_units.R"), "59c31ee50cca03e58e2c9c9e1a82e9a322357c4e7eb057fdbe1311a5904024c0", "Population owner changed.")
  expect_identical(sha256("R/canonical_gsm_identity.R"), "753fc2c07f912dfe25abd0ab72aa1bbc8c8d97919552126fb868a9e8dbe7a832", "Canonical identity owner changed.")
})

# N — provenance/immutability: 5 cases / 18 assertions.
register_case("N-01", "deterministic provenance digest", 4L, function() {
  a <- fixture(authoritative_text = "TPM")$scale_fact
  b <- fixture(authoritative_text = "TPM")$scale_fact
  expect_identical(a$provenance, b$provenance, "Provenance is nondeterministic.")
  expect_identical(a$numeric_profile_binding, b$numeric_profile_binding, "Binding is nondeterministic.")
  expect_true(all(nchar(unlist(a$numeric_profile_binding[1:3])) == 64L), "Binding digests are malformed.")
  expect_true(grepl("serialize(object, connection = NULL, ascii = FALSE, version = 3)", owner_blob, fixed = TRUE), "Digest encoding changed.")
})
register_case("N-02", "integrity input immutable", 4L, function() {
  value <- stage2_6_integrity_bundle(api)
  before_fact <- serialize(value$integrity_fact, NULL, version = 3)
  before_mapping <- serialize(value$mapping_fact, NULL, version = 3)
  result <- api$derive_expression_scale_fact(value$integrity_fact, stage2_6_evidence_bundle(source_identity = value$integrity_fact$source_identity, authoritative_text = "TPM"))
  expect_identical(serialize(value$integrity_fact, NULL, version = 3), before_fact, "Integrity input mutated.")
  expect_identical(serialize(value$mapping_fact, NULL, version = 3), before_mapping, "Mapping input mutated.")
  expect_false(any(names(value$integrity_fact) %in% names(result$numeric_profile_binding)), "Binding embeds integrity fields.")
  expect_true(is.list(result$provenance), "Provenance type changed.")
})
register_case("N-03", "evidence bundle immutable", 3L, function() {
  integrity <- stage2_6_integrity_bundle(api)
  evidence <- stage2_6_evidence_bundle(source_identity = integrity$integrity_fact$source_identity, authoritative_text = "TPM")
  before <- serialize(evidence, NULL, version = 3)
  fact <- api$derive_expression_scale_fact(integrity$integrity_fact, evidence)
  expect_identical(serialize(evidence, NULL, version = 3), before, "Evidence input mutated.")
  expect_identical(fact$scope_id, evidence$scope_id, "Scope changed.")
  expect_true(isTRUE(api$validate_expression_scale_fact(fact, integrity$integrity_fact, evidence)$valid), "Exact evidence binding failed.")
})
register_case("N-04", "mutation rejected", 4L, function() {
  value <- fixture(authoritative_text = "TPM")
  evidence_rejections <- vapply(seq_along(value$evidence_bundle), function(i) {
    changed <- value$evidence_bundle; changed[[i]] <- list(mutated = i)
    !isTRUE(api$validate_expression_scale_fact(value$scale_fact, value$integrity_fact, changed)$valid)
  }, logical(1))
  fact_rejections <- vapply(seq_along(value$scale_fact), function(i) {
    changed <- value$scale_fact; changed[[i]] <- list(mutated = i)
    !isTRUE(api$validate_expression_scale_fact(changed, value$integrity_fact, value$evidence_bundle)$valid)
  }, logical(1))
  binding_rejections <- vapply(seq_along(value$scale_fact$numeric_profile_binding), function(i) {
    changed <- value$scale_fact; changed$numeric_profile_binding[[i]] <- paste0("mutated-", i)
    !isTRUE(api$validate_expression_scale_fact(changed, value$integrity_fact, value$evidence_bundle)$valid)
  }, logical(1))
  changed_evidence_order <- value$evidence_bundle[rev(seq_along(value$evidence_bundle))]
  changed_fact_order <- value$scale_fact[rev(seq_along(value$scale_fact))]
  changed_binding_order <- value$scale_fact
  changed_binding_order$numeric_profile_binding <-
    changed_binding_order$numeric_profile_binding[rev(seq_along(changed_binding_order$numeric_profile_binding))]
  evidence_rejections <- c(evidence_rejections, !isTRUE(api$validate_expression_scale_fact(value$scale_fact, value$integrity_fact, changed_evidence_order)$valid))
  fact_rejections <- c(fact_rejections, !isTRUE(api$validate_expression_scale_fact(changed_fact_order, value$integrity_fact, value$evidence_bundle)$valid))
  binding_rejections <- c(binding_rejections, !isTRUE(api$validate_expression_scale_fact(changed_binding_order, value$integrity_fact, value$evidence_bundle)$valid))
  expect_true(all(evidence_rejections), "An evidence-field mutation passed.")
  expect_true(all(fact_rejections), "A scale-fact mutation passed.")
  expect_true(all(binding_rejections), "A binding-field mutation passed.")
  expect_true(isTRUE(validate_fixture(value)$valid), "Exact baseline failed after mutation tests.")
})
register_case("N-05", "stale binding rejected", 3L, function() {
  value <- fixture(authoritative_text = "TPM")
  changed_scope <- value$evidence_bundle; changed_scope$scope_id <- "scope:stale"
  changed_source <- value$evidence_bundle; changed_source$source_identity <- list(candidate = "stale")
  changed_integrity <- value$integrity_fact; changed_integrity$provenance <- list(stale = TRUE)
  expect_false(isTRUE(api$validate_expression_scale_fact(value$scale_fact, value$integrity_fact, changed_scope)$valid), "Stale scope passed.")
  expect_false(isTRUE(api$validate_expression_scale_fact(value$scale_fact, value$integrity_fact, changed_source)$valid), "Stale source passed.")
  expect_false(isTRUE(api$validate_expression_scale_fact(value$scale_fact, changed_integrity, value$evidence_bundle)$valid), "Stale integrity provenance passed.")
})

# O — consumers: 4 cases / 10 assertions.
register_case("O-01", "reports compare/consume only", 3L, function() {
  expect_true(grepl("scale_fact", engine_blob, fixed = TRUE), "Reports do not receive scale fact.")
  expect_false(any(vapply(c("R/machine_records.R", "R/machine_records_io.R"), function(path) grepl("derive_expression_scale_fact", read_blob(path), fixed = TRUE), logical(1))), "Machine consumer derives scale.")
  expect_false(grepl("build_methods_draft[\\s\\S]*derive_expression_scale_fact", engine_blob, perl = TRUE), "Methods derives scale.")
})
register_case("O-02", "serialization exact", 3L, function() {
  expect_identical(sha256("R/machine_records.R"), "9b233d775cb5b15cff1b8e6830708eaeb22a38c4758941b6289ed39cc94f2465", "Machine record owner changed.")
  expect_identical(sha256("R/machine_records_io.R"), "f5f2a7158dbfceb5cc7781d5c3159cceae49340b405149ddde03131336351178", "Machine I/O owner changed.")
  expect_true(grepl(
    "expression_scale = [[:alnum:]_]*scale_fact\\$type",
    engine_blob
  ), "Scale serialization no longer consumes final type.")
})
register_case("O-03", "terminal translation outside owner", 2L, function() {
  expect_true(grepl(
    "derive_lifecycle_terminal_fact", engine_blob, fixed = TRUE
  ), "Owner D terminal translation is not wired outside the scale owner.")
  expect_false(grepl("stage1_stop_review|terminal_contract|public_status|exit_code|action_code", owner_blob, ignore.case = TRUE), "Owner contains terminal translation.")
})
register_case("O-04", "visualization copy outside owner", 2L, function() {
  expect_true(grepl("create_log2_copy", engine_blob, fixed = TRUE), "Visualization copy disappeared.")
  expect_false(grepl("log2\\s*\\(", owner_blob), "Owner transforms a visualization matrix.")
})

# P — unchanged product: 4 cases / 10 assertions.
register_case("P-01", "route/source unchanged", 3L, function() {
  expect_true(grepl("Priority 1: NCBI", engine_blob, fixed = TRUE), "Route priority changed.")
  expect_true(grepl("fallback_from_incomplete_ncbi", engine_blob, fixed = TRUE), "Narrow fallback changed.")
  expect_false(grepl("priority|fallback|selected_source", owner_blob, ignore.case = TRUE), "Owner contains route/source policy.")
})
register_case("P-02", "annotation/collapse unchanged", 3L, function() {
  expect_true(grepl("collapse_expression", engine_blob, fixed = TRUE), "Collapse consumer disappeared.")
  expect_false(grepl("annotation|collapse_expression|stable_gene", owner_blob, ignore.case = TRUE), "Owner contains annotation/collapse behavior.")
  expect_identical(sha256("R/scientific_gsm_mapping.R"), "a712c5eaa984c194feae55abb6c71534120a1ec2f439a6bfdea97a76e3a12e3a", "Mapping owner changed.")
})
register_case("P-03", "schemas status claims unchanged", 2L, function() {
  expect_identical(sha256("R/machine_contract.R"), "3edd1196bdf273c53a7c3b1cf2abeea4c775ec02d475e7fd026a54c9fe996c31", "Machine schema owner changed.")
  expect_identical(sha256("R/cli_contract.R"), "d5c64a3e02547ae270374108b650e2767290ac6fafdf59734650a087fa8cd075", "CLI contract changed.")
})
register_case("P-04", "VERSION/release boundary unchanged", 2L, function() {
  expect_identical(readLines("VERSION", warn = FALSE), "1.0.0", "VERSION changed.")
  expect_identical(sha256("VERSION"), "9d8c94f1ad3ea96b1e2ac4914fda4cb93c76b4a3e0d8cc6dd8976d6c0b227d15", "VERSION bytes changed.")
})

# Q — inherited commands: 2 cases / 4 assertions.
register_case("Q-01", "all inherited direct denominators", 2L, function() {
  inherited <- route_ledger[route_ledger$class == "inherited", ]
  expect_identical(inherited$baseline_value[match(c("stage2_5", "stage2_4", "stage2_3_conformance", "stage2_3_controlled", "stage2_2", "stage2_1", "stage1_current_source"), inherited$id)], c("100/100", "71/71", "40/40", "52/52", "27/27", "30/30", "177/177"), "Inherited denominator ledger changed.")
  expect_true(all(file.exists(c("tests/run_stage2_5_contract_tests.R", "tests/run_stage2_4_contract_tests.R", "tests/run_stage2_3_contract_tests.R", "tests/run_stage2_2_contract_tests.R", "tests/run_stage2_1_contract_tests.R", "tests/run_current_source_acceptance_tests.sh"))), "An inherited runner is absent.")
})
register_case("Q-02", "current-runtime log identities", 2L, function() {
  manifest <- stage2_6_read_fixture("software_tree_manifest.tsv")
  expect_identical(sum(manifest$role == "R_ENTRYPOINT"), 1L, "Entrypoint denominator changed.")
  expect_identical(sum(manifest$role == "R_MODULE"), 14L, "Post-Stage 2.10 runtime module denominator changed.")
})

# R — real GEO: 4 cases / 8 assertions.
for (entry in list(
  c("R-01", "GSE325374", "PR-01:T=A=20"),
  c("R-02", "GSE164073", "PR-02:T=A=18"),
  c("R-03", "GSE186775", "PR-03-ordinary:T=A=34:33394x34"),
  c("R-04", "GSE188397", "PR-03-multi:T=19:A=7:X=12:units=5+2")
)) local({
  item <- entry
  register_case(item[[1L]], item[[2L]], 2L, function() {
    row <- route_ledger[route_ledger$class == "real_geo" & route_ledger$id == item[[2L]], ]
    expect_identical(row$baseline_value, item[[3L]], paste(item[[2L]], "route surface changed."))
    expect_true(grepl("^baseline_manifest:[0-9a-f]{64}$", row$required_consequence_or_identity), paste(item[[2L]], "baseline identity is malformed."))
  })
})

# The inventory proof occurs only after all 78 closures have been registered,
# and before the engine or the intentionally absent Stage 2.6 owner is loaded.
group_expected_cases <- c(A=4L,B=4L,C=4L,D=6L,E=5L,F=4L,G=5L,H=6L,I=4L,J=4L,K=5L,L=4L,M=4L,N=5L,O=4L,P=4L,Q=2L,R=4L)
group_expected_assertions <- c(A=12L,B=10L,C=14L,D=18L,E=15L,F=12L,G=16L,H=18L,I=12L,J=12L,K=15L,L=12L,M=12L,N=18L,O=10L,P=10L,Q=4L,R=8L)
case_ids <- names(case_registry)
case_assertions <- vapply(case_registry, `[[`, integer(1), "expected_assertions")
group_ids <- substring(case_ids, 1L, 1L)
inventory_cases <- table(factor(group_ids, levels = names(group_expected_cases)))
inventory_assertions <- tapply(case_assertions, factor(group_ids, levels = names(group_expected_assertions)), sum)
inventory_ok <- identical(as.integer(inventory_cases), unname(group_expected_cases)) &&
  identical(as.integer(inventory_assertions), unname(group_expected_assertions)) &&
  identical(length(case_registry), 78L) && identical(sum(case_assertions), 228L) &&
  !anyDuplicated(case_ids)

if ("--inventory" %in% commandArgs(TRUE)) {
  cat("STAGE_2_6_INVENTORY_MODE: IMPLEMENTATION_INDEPENDENT\n")
  for (item in case_registry) {
    cat(item$id, "\t", item$expected_assertions, "\t", item$description, "\n", sep = "")
  }
  cat("CASES_ARITHMETIC: 4+4+4+6+5+4+5+6+4+4+5+4+4+5+4+4+2+4=78\n")
  cat("ASSERTIONS_ARITHMETIC: 12+10+14+18+15+12+16+18+12+12+15+12+12+18+10+10+4+8=228\n")
  cat("STAGE_2_6_CASES_MATERIALIZED: ", length(case_registry), "/78\n", sep = "")
  cat("STAGE_2_6_ASSERTIONS_MATERIALIZED: ", sum(case_assertions), "/228\n", sep = "")
  cat("INVENTORY_STATUS: ", if (inventory_ok) "PASS" else "FAIL", "\n", sep = "")
  quit(save = "no", status = if (inventory_ok) 0L else 1L)
}

read_blob <- function(path) paste(readLines(path, warn = FALSE), collapse = "\n")
sha256 <- function(path) {
  output <- system2("sha256sum", c("--", path), stdout = TRUE, stderr = TRUE)
  sub("[[:space:]].*$", "", output[[1L]])
}
owner_path <- "R/scientific_scale_authority.R"
engine_path <- "SOP_GEO_001_v1.0.0.R"
engine_blob <- read_blob(engine_path)
owner_blob <- if (file.exists(owner_path)) read_blob(owner_path) else ""
mapping_blob <- read_blob("R/scientific_gsm_mapping.R")
production_paths <- c(engine_path, list.files("R", "\\.R$", full.names = TRUE))
definition_count <- function(symbol) sum(vapply(production_paths, function(path) {
  sum(grepl(paste0("^", symbol, "[[:space:]]*<-[[:space:]]*function"), readLines(path, warn = FALSE)))
}, integer(1)))
schema <- stage2_6_read_fixture("tests/fixtures/stage2_6_contract_schema.tsv")
dag <- stage2_6_read_fixture("tests/fixtures/stage2_6_dependency_dag.tsv")
baseline_scale <- stage2_6_read_fixture("tests/fixtures/stage2_6_scale_baseline.tsv")
migration <- stage2_6_read_fixture("tests/fixtures/stage2_6_provider_call_region_ledger.tsv")
route_ledger <- stage2_6_read_fixture("tests/fixtures/stage2_6_route_state_real_geo_ledger.tsv")
api <- stage2_4_load_api(engine_path)

tests_run <- 0L
tests_passed <- 0L
assertions_run <- 0L
group_assertions <- setNames(integer(18L), LETTERS[1:18])
run_case <- function(item) {
  tests_run <<- tests_run + 1L
  before <- assertions_run
  passed <- tryCatch({
    item$fn()
    used <- assertions_run - before
    if (!identical(used, item$expected_assertions)) {
      stop(item$id, " assertion denominator changed: ", used, "/", item$expected_assertions, call. = FALSE)
    }
    TRUE
  }, error = function(e) {
    cat("[FAIL] ", item$id, " ", item$description, ": ", conditionMessage(e), "\n", sep = "")
    FALSE
  })
  used <- assertions_run - before
  group <- substring(item$id, 1L, 1L)
  group_assertions[[group]] <<- group_assertions[[group]] + used
  if (passed) {
    tests_passed <<- tests_passed + 1L
    cat("[PASS] ", item$id, " ", item$description, "\n", sep = "")
  }
  invisible(passed)
}
invisible(lapply(case_registry, run_case))

cat("\nStage 2.6 contract summary\n")
cat("tests_executed=", tests_run, "/78\n", sep = "")
cat("tests_passed=", tests_passed, "/78\n", sep = "")
cat("assertions_executed=", assertions_run, "/228\n", sep = "")
cat("registered_assertions=", sum(case_assertions), "/228\n", sep = "")
cat("groups_executed=", paste(names(group_assertions), group_assertions, sep = ":", collapse = ","), "\n", sep = "")
if (tests_run != 78L || tests_passed != 78L || assertions_run != 228L ||
    !identical(group_assertions, group_expected_assertions) || !inventory_ok) {
  cat("STAGE_2_6_DIRECT_RESULT: RED\n")
  cat("STAGE2_6_CONTRACT_TESTS_FAILED\n", file = stderr())
  quit(save = "no", status = 1L)
}
cat("STAGE_2_6_CONFORMANCE: 78/78\n")
cat("STAGE_2_6_ASSERTIONS: 228/228\n")
cat("NUMERIC_TOLERANCE: NONE\n")
cat("STATUS: PASS\n")
