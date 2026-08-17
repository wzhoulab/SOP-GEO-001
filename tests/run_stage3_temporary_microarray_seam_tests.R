#!/usr/bin/env Rscript

options(stringsAsFactors = FALSE, warn = 1)

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) != 1L) {
  stop("Could not resolve the Stage 3 seam test path.", call. = FALSE)
}
script_path <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(script_path), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root, TZ = "UTC")
source("tests/lib/stage2_5_contract_helpers.R", local = TRUE)

results <- list()
assertions <- 0L
current_case <- NA_character_
current_category <- NA_character_

assert_true <- function(value, message) {
  assertions <<- assertions + 1L
  if (!isTRUE(value)) stop(message, call. = FALSE)
  invisible(TRUE)
}

assert_identical <- function(actual, expected, message) {
  assertions <<- assertions + 1L
  if (!identical(actual, expected)) {
    stop(
      paste0(
        message, "\nExpected: ",
        paste(capture.output(str(expected)), collapse = " "),
        "\nActual: ", paste(capture.output(str(actual)), collapse = " ")
      ),
      call. = FALSE
    )
  }
  invisible(TRUE)
}

none_evidence <- function() list(
  observed_condition_classes = "NONE", observed_reason_codes = "NONE",
  observed_reasons = "NONE", observed_message = "NONE",
  rejection_observed = FALSE, target_matched = TRUE
)

sanitize_field <- function(value) {
  if (!length(value) || all(is.na(value)) || !any(nzchar(value))) return("NONE")
  gsub("[\t\r\n]+", " ", paste(as.character(value), collapse = " | "))
}

condition_evidence <- function(condition, target_matched) {
  reason_codes <- c(condition$reason_code, condition$reason_codes)
  reasons <- condition$reasons
  list(
    observed_condition_classes = sanitize_field(class(condition)),
    observed_reason_codes = sanitize_field(reason_codes),
    observed_reasons = sanitize_field(reasons),
    observed_message = sanitize_field(conditionMessage(condition)),
    rejection_observed = inherits(condition, "error"),
    target_matched = isTRUE(target_matched)
  )
}

validation_evidence <- function(validation, target_condition_id,
                                reason_pattern) {
  assert_true(!isTRUE(validation$valid),
              paste(target_condition_id, "was not rejected"))
  matched <- any(grepl(reason_pattern, validation$reasons, fixed = TRUE))
  assert_true(matched, paste(
    target_condition_id, "hit unrelated validation reasons:",
    paste(validation$reasons, collapse = " | ")
  ))
  list(
    observed_condition_classes = "NONE",
    observed_reason_codes = "NONE",
    observed_reasons = sanitize_field(validation$reasons),
    observed_message = "NONE",
    rejection_observed = TRUE,
    target_matched = TRUE
  )
}

run_case <- function(category, id, description, target_condition_id, fn) {
  current_case <<- id
  current_category <<- category
  before <- assertions
  evidence <- none_evidence()
  error <- tryCatch({
    observed <- fn()
    if (is.list(observed) &&
        all(names(none_evidence()) %in% names(observed))) {
      evidence <- observed
    }
    NULL
  }, error = identity)
  passed <- is.null(error)
  if (!passed) evidence <- condition_evidence(error, FALSE)
  results[[length(results) + 1L]] <<- data.frame(
    category = category,
    case_id = id,
    description = description,
    target_condition_id = target_condition_id,
    observed_condition_classes = evidence$observed_condition_classes,
    observed_reason_codes = evidence$observed_reason_codes,
    observed_reasons = evidence$observed_reasons,
    observed_message = evidence$observed_message,
    rejection_observed = evidence$rejection_observed,
    target_matched = evidence$target_matched,
    assertions = assertions - before,
    result = if (passed) "PASS" else "FAIL",
    stringsAsFactors = FALSE
  )
  cat(sprintf("[%s] %s %s\n", if (passed) "PASS" else "FAIL", id,
              description))
  invisible(passed)
}

expect_rejection <- function(fn, target_condition_id, pattern) {
  error <- tryCatch({ fn(); NULL }, error = identity)
  assert_true(inherits(error, "error"),
              paste("Expected rejection", target_condition_id))
  matched <- grepl(pattern, conditionMessage(error), fixed = TRUE)
  assert_true(matched, paste(
    "Wrong rejection for", target_condition_id, ":", conditionMessage(error)
  ))
  condition_evidence(error, matched)
}

source_root <- tempfile("sop_geo_stage3_seam_source_")
dir.create(source_root)
on.exit(unlink(source_root, recursive = TRUE, force = TRUE), add = TRUE)
source_previous <- setwd(source_root)
api <- new.env(parent = globalenv())
invisible(capture.output(capture.output(
  sys.source(file.path(repo_root, "SOP_GEO_001_v0.8.1.R"), envir = api),
  type = "message"
), type = "output"))
setwd(source_previous)

main_expressions <- as.list(body(api$main))[-1L]
selection_api <- new.env(parent = environment(api$main))
extract_local <- function(name) {
  if (exists(name, envir = api, inherits = FALSE)) {
    assign(name, get(name, envir = api, inherits = FALSE), envir = selection_api)
    return(invisible(NULL))
  }
  hits <- Filter(function(expr) {
    is.call(expr) && identical(expr[[1L]], as.name("<-")) &&
      identical(as.character(expr[[2L]]), name)
  }, main_expressions)
  if (length(hits) != 1L) {
    stop("Expected one current helper ", name, "; found ", length(hits), ".")
  }
  eval(hits[[1L]], envir = selection_api)
}
for (name in c(
  "%||%", "normalize_name", "find_column", "safe_character",
  "is_geo_expression_object", "geo_platform_id", "extract_geo_payload",
  "classify_geo_object_assay_eligibility", "choose_geo_object",
  "build_series_matrix_screening_source_decisions",
  "derive_route_source_evaluation_directive",
  "validate_route_source_evaluation_directive",
  "derive_route_source_resolution_fact",
  "validate_route_source_resolution_fact",
  "append_route_evaluation_history",
  "assemble_expression_scale_evidence_bundle", "derive_expression_scale_fact",
  "validate_matrix_integrity_fact", "derive_matrix_integrity_fact"
)) extract_local(name)

selection_api$is_geo_expression_object <- function(x) {
  is.list(x) && !is.null(x$payload)
}
selection_api$geo_platform_id <- function(x) x$payload$platform_id
selection_api$extract_geo_payload <- function(x) x$payload
selection_api$log_message <- function(...) invisible(NULL)
selection_api$classify_expression_scale <- function(
    expr, context_text = "", authoritative_text = "", source_type = "",
    technology = "unknown", candidate_specific_authoritative = FALSE) {
  integrity <- stage2_5_test_integrity_bundle(
    selection_api, expr, "TEST-stage3-seam-scale-owner"
  )
  evidence <- selection_api$assemble_expression_scale_evidence_bundle(
    scope_id = "TEST:stage3-seam-scale-owner", source_type = source_type,
    source_identity = integrity$integrity_fact$source_identity,
    technology = technology, context_text = context_text,
    authoritative_text = authoritative_text,
    candidate_specific_authoritative = candidate_specific_authoritative,
    sample_description_evidence = NULL, gsm_value_evidence = NULL
  )
  selection_api$derive_expression_scale_fact(integrity$integrity_fact, evidence)
}

# Materialize the exact accepted HEAD runtime in a temporary directory so the
# behavior-equivalence cases execute both implementations on the same objects.
accepted_root <- tempfile("sop_geo_stage3_accepted_runtime_")
dir.create(accepted_root)
on.exit(unlink(accepted_root, recursive = TRUE, force = TRUE), add = TRUE)
accepted_manifest <- system2(
  "git", c("show", "HEAD:software_tree_manifest.tsv"),
  stdout = TRUE, stderr = TRUE
)
if (!is.null(attr(accepted_manifest, "status")) &&
    attr(accepted_manifest, "status") != 0L) {
  stop("Could not read the accepted runtime manifest.", call. = FALSE)
}
accepted_paths <- strsplit(accepted_manifest[-1L], "\t", fixed = TRUE)
accepted_paths <- vapply(accepted_paths, `[[`, character(1), 1L)
accepted_paths <- c("software_tree_manifest.tsv", accepted_paths)
accepted_archive <- tempfile("sop_geo_stage3_accepted_runtime_", fileext = ".tar")
archive_status <- system2(
  "git",
  c("archive", "--format=tar", paste0("--output=", accepted_archive),
    "HEAD", accepted_paths),
  stdout = TRUE, stderr = TRUE
)
if (!is.null(attr(archive_status, "status")) &&
    attr(archive_status, "status") != 0L) {
  stop("Could not materialize the accepted runtime.", call. = FALSE)
}
untar_status <- system2(
  "tar", c("-xf", accepted_archive, "-C", accepted_root),
  stdout = TRUE, stderr = TRUE
)
if (!is.null(attr(untar_status, "status")) && attr(untar_status, "status") != 0L) {
  stop("Could not extract the accepted runtime.", call. = FALSE)
}

accepted_previous_root <- Sys.getenv("SOP_GEO_RUNTIME_ROOT")
Sys.setenv(SOP_GEO_RUNTIME_ROOT = accepted_root)
accepted_api <- new.env(parent = globalenv())
invisible(capture.output(capture.output(
  sys.source(file.path(accepted_root, "SOP_GEO_001_v0.8.1.R"),
             envir = accepted_api), type = "message"
), type = "output"))
Sys.setenv(SOP_GEO_RUNTIME_ROOT = accepted_previous_root)

accepted_expressions <- as.list(body(accepted_api$main))[-1L]
accepted_selection_api <- new.env(parent = environment(accepted_api$main))
extract_accepted_local <- function(name) {
  if (exists(name, envir = accepted_api, inherits = FALSE)) {
    assign(name, get(name, envir = accepted_api, inherits = FALSE),
           envir = accepted_selection_api)
    return(invisible(NULL))
  }
  hits <- Filter(function(expr) {
    is.call(expr) && identical(expr[[1L]], as.name("<-")) &&
      identical(as.character(expr[[2L]]), name)
  }, accepted_expressions)
  if (length(hits) != 1L) {
    stop("Expected one accepted helper ", name, "; found ", length(hits), ".")
  }
  eval(hits[[1L]], envir = accepted_selection_api)
}
for (name in c(
  "%||%", "normalize_name", "find_column", "safe_character",
  "is_geo_expression_object", "geo_platform_id", "extract_geo_payload",
  "classify_geo_object_assay_eligibility", "choose_geo_object",
  "assemble_expression_scale_evidence_bundle", "derive_expression_scale_fact",
  "validate_matrix_integrity_fact", "derive_matrix_integrity_fact"
)) extract_accepted_local(name)
accepted_selection_api$is_geo_expression_object <- function(x) {
  is.list(x) && !is.null(x$payload)
}
accepted_selection_api$geo_platform_id <- function(x) x$payload$platform_id
accepted_selection_api$extract_geo_payload <- function(x) x$payload
accepted_selection_api$log_message <- function(...) invisible(NULL)
accepted_selection_api$classify_expression_scale <- function(
    expr, context_text = "", authoritative_text = "", source_type = "",
    technology = "unknown", candidate_specific_authoritative = FALSE) {
  integrity <- stage2_5_test_integrity_bundle(
    accepted_selection_api, expr, "TEST-stage3-seam-accepted-scale-owner"
  )
  evidence <- accepted_selection_api$assemble_expression_scale_evidence_bundle(
    scope_id = "TEST:stage3-seam-accepted-scale-owner",
    source_type = source_type,
    source_identity = integrity$integrity_fact$source_identity,
    technology = technology, context_text = context_text,
    authoritative_text = authoritative_text,
    candidate_specific_authoritative = candidate_specific_authoritative,
    sample_description_evidence = NULL, gsm_value_evidence = NULL
  )
  accepted_selection_api$derive_expression_scale_fact(
    integrity$integrity_fact, evidence
  )
}

make_object <- function(platform_id, kind = c("expression", "unsupported",
                                               "unresolved")) {
  kind <- match.arg(kind)
  metadata <- switch(
    kind,
    expression = data.frame(
      type = rep("RNA", 3L), molecule_ch1 = rep("total RNA", 3L),
      description = rep("Gene expression data from synthetic cells", 3L),
      data_processing = rep(
        "Microarray Suite 5.0 global scaling of expression values", 3L
      ), stringsAsFactors = FALSE
    ),
    unsupported = data.frame(
      type = rep("genomic", 2L), molecule_ch1 = rep("genomic DNA", 2L),
      molecule_ch2 = rep("genomic DNA", 2L),
      description = rep("Differential methylation assay", 2L),
      data_processing = rep(
        "LOWESS normalized log2 Red signal/Green signal", 2L
      ), stringsAsFactors = FALSE
    ),
    unresolved = data.frame(
      type = c("sample", "sample"), description = c("treated", "control"),
      data_processing = c("normalized", "normalized"),
      stringsAsFactors = FALSE
    )
  )
  features <- if (identical(kind, "unsupported")) 9L else 4L
  samples <- if (identical(kind, "expression")) 3L else 2L
  expression <- matrix(
    seq_len(features * samples), nrow = features,
    dimnames = list(paste0("feature_", seq_len(features)),
                    paste0("GSM", seq_len(samples)))
  )
  list(payload = list(
    expr = expression, metadata = metadata,
    annotation = data.frame(feature_id = rownames(expression)),
    platform_id = platform_id, object_type = "ExpressionSet", assay_name = "exprs"
  ))
}

expression_object <- make_object("SYNTH_EXPR_ALPHA", "expression")
unsupported_object <- make_object("SYNTH_METH_BETA", "unsupported")
unresolved_object <- make_object("SYNTH_UNRESOLVED_DELTA", "unresolved")

observe_selection <- function(target_api, objects, standardized) {
  condition <- NULL
  value <- tryCatch(
    target_api$choose_geo_object(
      objects, standardized_counts_available = standardized
    ),
    error = function(error) {
      condition <<- error
      NULL
    }
  )
  list(
    rejected = inherits(condition, "error"),
    condition = condition,
    is_null = is.null(value),
    selected_identity = if (is.list(value) && is.list(value$payload)) {
      value$payload$platform_id
    } else {
      NA_character_
    }
  )
}

compare_to_accepted_head <- function(objects, standardized) {
  accepted <- observe_selection(accepted_selection_api, objects, standardized)
  current <- observe_selection(selection_api, objects, standardized)
  assert_identical(current$rejected, accepted$rejected,
                   "Current rejection boundary differs from accepted HEAD")
  assert_identical(current$is_null, accepted$is_null,
                   "Current NULL boundary differs from accepted HEAD")
  assert_identical(current$selected_identity, accepted$selected_identity,
                   "Current selected identity differs from accepted HEAD")
  if (accepted$rejected) {
    assert_identical(class(current$condition), class(accepted$condition),
                     "Current condition class differs from accepted HEAD")
    assert_identical(conditionMessage(current$condition),
                     conditionMessage(accepted$condition),
                     "Current condition message differs from accepted HEAD")
  }
  list(accepted = accepted, current = current)
}

capture_owner_c_inputs <- function(objects, standardized = FALSE) {
  captured <- new.env(parent = emptyenv())
  original <- get(
    "derive_route_source_evaluation_directive", envir = selection_api,
    inherits = TRUE
  )
  selection_api$derive_route_source_evaluation_directive <- function(...) {
    captured$args <- list(...)
    original(...)
  }
  on.exit(assign(
    "derive_route_source_evaluation_directive", original,
    envir = selection_api
  ), add = TRUE)
  value <- selection_api$choose_geo_object(
    objects, standardized_counts_available = standardized
  )
  list(value = value, args = captured$args)
}

fresh_complete_fixture <- function() {
  capture_owner_c_inputs(list(expression_object, unsupported_object), FALSE)
}

run_case("positive", "P-01", "single valid PR-01 object", "NONE", function() {
  selected <- selection_api$choose_geo_object(list(expression_object))
  assert_identical(selected$payload$platform_id, "SYNTH_EXPR_ALPHA",
                   "Single valid object changed")
  "NONE"
})

run_case("positive", "P-02", "multi unavailable selects unique admissible member",
         "NONE", function() {
  selected <- selection_api$choose_geo_object(
    list(expression_object, unsupported_object), FALSE
  )
  assert_identical(selected$payload$platform_id, "SYNTH_EXPR_ALPHA",
                   "Owner C selected the wrong member")
  assert_identical(
    attr(selected, "sop_geo_object_owner_c_fact")$selected_route, "PR-01",
    "Selection did not come from Owner C"
  )
  "NONE"
})

run_case("behavior_equivalence", "P-03",
         "multi available preserves accepted PR-02 priority", "NONE", function() {
  comparison <- compare_to_accepted_head(
    list(expression_object, unsupported_object), TRUE
  )
  assert_true(comparison$current$is_null,
              "Accepted multi-candidate PR-02 priority no longer returns NULL")
  "NONE"
})

run_case("behavior_equivalence", "P-03A",
         "multi unresolved available is NULL exactly as accepted HEAD", "NONE",
         function() {
  comparison <- compare_to_accepted_head(
    list(expression_object, unresolved_object), TRUE
  )
  assert_true(comparison$current$is_null,
              "Unresolved multi-candidate priority did not return NULL")
  "NONE"
})

run_case("behavior_equivalence", "P-03B",
         "all unsupported available is NULL exactly as accepted HEAD", "NONE",
         function() {
  second <- make_object("SYNTH_METH_GAMMA", "unsupported")
  comparison <- compare_to_accepted_head(
    list(unsupported_object, second), TRUE
  )
  assert_true(comparison$current$is_null,
              "All-unsupported multi-candidate priority did not return NULL")
  "NONE"
})

run_case("negative", "N-01", "multiple unresolved members stop for review",
         "UNRESOLVED_CANDIDATE_SET", function() {
  comparison <- compare_to_accepted_head(
    list(expression_object, unresolved_object), FALSE
  )
  matched <- grepl(
    "Multiple GEO platform matrices remained unresolved",
    conditionMessage(comparison$current$condition), fixed = TRUE
  )
  assert_true(matched, "Unresolved fixture hit an unrelated condition")
  condition_evidence(comparison$current$condition, matched)
})

run_case("negative", "N-02", "all unsupported candidates stop",
         "ALL_CANDIDATES_UNSUPPORTED", function() {
  second <- make_object("SYNTH_METH_GAMMA", "unsupported")
  comparison <- compare_to_accepted_head(
    list(unsupported_object, second), FALSE
  )
  matched <- grepl(
    "Multiple GEO platform matrices remained unresolved",
    conditionMessage(comparison$current$condition), fixed = TRUE
  )
  assert_true(matched, "Unsupported fixture hit an unrelated condition")
  condition_evidence(comparison$current$condition, matched)
})

run_case("structural", "S-01", "complete identities and one A binding each",
         "NONE", function() {
  fixture <- fresh_complete_fixture()
  owner_a <- fixture$args[[4L]]
  sources <- fixture$args[[7L]]
  expected <- c(
    "PR-01:series-matrix:SYNTH_EXPR_ALPHA",
    "PR-01:series-matrix:SYNTH_METH_BETA"
  )
  assert_true(setequal(sources$member_identity, expected),
              "Owner C did not receive the complete candidate set")
  assert_identical(length(owner_a), 2L, "Owner A binding cardinality changed")
  assert_true(all(table(vapply(owner_a, `[[`, character(1),
                               "candidate_identity")) == 1L),
              "A candidate has other than one Owner A binding")
  "NONE"
})

run_case("structural", "S-02", "one Owner B fact covers complete set", "NONE",
         function() {
  fixture <- fresh_complete_fixture()
  owner_b <- fixture$args[[5L]]
  sources <- fixture$args[[7L]]
  assert_identical(length(owner_b), 1L, "Expected one Owner B fact")
  fact <- owner_b[[1L]]$aggregate_consistency_fact
  assert_true(setequal(fact$member_assessment_identities,
                       sources$member_identity),
              "Owner B was not bound to the complete candidate set")
  "NONE"
})

run_case("positive", "P-04", "Owner C identity maps exactly to original object",
         "NONE", function() {
  selected <- selection_api$choose_geo_object(
    list(unsupported_object, expression_object), FALSE
  )
  fact <- attr(selected, "sop_geo_object_owner_c_fact")
  assert_identical(fact$selected_sources$source_name,
                   selected$payload$platform_id,
                   "Selected identity and object lookup diverged")
  assert_identical(selected$payload, expression_object$payload,
                   "Exact-identity lookup did not return the original payload")
  "NONE"
})

mutate_source_fixture <- function(mutator) {
  fixture <- fresh_complete_fixture()
  args <- fixture$args
  args[[7L]] <- mutator(args[[7L]])
  do.call(selection_api$derive_route_source_evaluation_directive, args)
}

run_case("negative", "N-03", "missing selected identity is rejected",
         "PR01_SOURCE_COVERAGE_MISSING", function() {
  expect_rejection(function() mutate_source_fixture(function(x) x[-1L, ]),
                   "PR01_SOURCE_COVERAGE_MISSING",
                   "exactly cover the complete Owner B candidate set")
})

run_case("negative", "N-04", "duplicate candidate identity is rejected",
         "PR01_CANDIDATE_IDENTITY_DUPLICATE", function() {
  expect_rejection(function() mutate_source_fixture(function(x) {
    x$candidate_identity[[2L]] <- x$candidate_identity[[1L]]
    x
  }), "PR01_CANDIDATE_IDENTITY_DUPLICATE",
  "PR-01 candidate identities are not unique")
})

run_case("negative", "N-05", "identity outside complete set is rejected",
         "PR01_SOURCE_IDENTITY_OUTSIDE_SET", function() {
  expect_rejection(function() mutate_source_fixture(function(x) {
    x$member_identity[[1L]] <- "PR-01:series-matrix:OUTSIDE"
    x
  }), "PR01_SOURCE_IDENTITY_OUTSIDE_SET",
  "exactly cover the complete Owner B candidate set")
})

run_case("negative", "N-06", "Owner B binding mismatch is rejected",
         "PR01_OWNER_B_BINDING_MISMATCH", function() {
  fixture <- fresh_complete_fixture(); args <- fixture$args
  args[[5L]][[1L]]$member_assessment_binding_ids <-
    args[[5L]][[1L]]$member_assessment_binding_ids[-1L]
  expect_rejection(
    function() do.call(selection_api$derive_route_source_evaluation_directive,
                       args),
    "PR01_OWNER_B_BINDING_MISMATCH",
    "Owner B has a missing or stale Owner A binding"
  )
})

run_case("negative", "N-06A",
         "swapped source candidate identities are rejected",
         "PR01_SOURCE_OWNER_A_IDENTITY_MISMATCH", function() {
  expect_rejection(function() mutate_source_fixture(function(x) {
    x$candidate_identity <- rev(x$candidate_identity)
    x
  }), "PR01_SOURCE_OWNER_A_IDENTITY_MISMATCH",
  "source candidate identities do not match their bound Owner A candidate identities")
})

run_case("negative", "N-07", "tampered Owner C directive is rejected",
         "OWNER_C_DIRECTIVE_TAMPERED", function() {
  fixture <- fresh_complete_fixture(); args <- fixture$args
  directive <- do.call(selection_api$derive_route_source_evaluation_directive,
                       args)
  directive$provisional_outcome <- "blocked"
  validation <- do.call(
    selection_api$validate_route_source_evaluation_directive,
    c(list(directive), args)
  )
  assert_true(!isTRUE(validation$valid), "Tampered directive was accepted")
  assert_true(length(validation$reasons) > 0L,
              "Tampered directive supplied no rejection reason")
  validation_evidence(
    validation, "OWNER_C_DIRECTIVE_TAMPERED",
    "Evaluation directive is not identical to the canonical derivation."
  )
})

run_case("negative", "N-08", "tampered Owner C fact is rejected",
         "OWNER_C_FACT_TAMPERED", function() {
  fixture <- fresh_complete_fixture(); args <- fixture$args
  directive <- do.call(selection_api$derive_route_source_evaluation_directive,
                       args)
  history <- selection_api$append_route_evaluation_history(args[[8L]], directive)
  fact_args <- args; fact_args[[8L]] <- history
  fact <- do.call(selection_api$derive_route_source_resolution_fact, fact_args)
  fact$selected_route <- NA_character_
  validation <- do.call(
    selection_api$validate_route_source_resolution_fact,
    c(list(fact), fact_args)
  )
  assert_true(!isTRUE(validation$valid), "Tampered fact was accepted")
  assert_true(length(validation$reasons) > 0L,
              "Tampered fact supplied no rejection reason")
  validation_evidence(
    validation, "OWNER_C_FACT_TAMPERED",
    "Route/source fact is not identical to the canonical derivation."
  )
})

valid_owner_c_fact_fixture <- function() {
  fixture <- fresh_complete_fixture(); args <- fixture$args
  directive <- do.call(selection_api$derive_route_source_evaluation_directive,
                       args)
  fact_args <- args
  fact_args[[8L]] <- selection_api$append_route_evaluation_history(
    args[[8L]], directive
  )
  list(
    args = fact_args,
    fact = do.call(selection_api$derive_route_source_resolution_fact, fact_args)
  )
}

expect_fact_mutation_rejected <- function(mutator, target_condition_id) {
  fixture <- valid_owner_c_fact_fixture()
  mutated <- mutator(fixture$fact)
  validation <- do.call(
    selection_api$validate_route_source_resolution_fact,
    c(list(mutated), fixture$args)
  )
  validation_evidence(
    validation, target_condition_id,
    "Route/source fact is not identical to the canonical derivation."
  )
}

run_case("negative", "N-09", "missing Owner C selected identity is rejected",
         "OWNER_C_SELECTED_IDENTITY_MISSING", function() {
  expect_fact_mutation_rejected(function(fact) {
    fact$selected_sources <- fact$selected_sources[0L, , drop = FALSE]
    fact
  }, "OWNER_C_SELECTED_IDENTITY_MISSING")
})

run_case("negative", "N-10", "duplicate Owner C selected identity is rejected",
         "OWNER_C_SELECTED_IDENTITY_DUPLICATE", function() {
  expect_fact_mutation_rejected(function(fact) {
    fact$selected_sources <- rbind(
      fact$selected_sources, fact$selected_sources[1L, , drop = FALSE]
    )
    fact
  }, "OWNER_C_SELECTED_IDENTITY_DUPLICATE")
})

run_case("negative", "N-11", "Owner C identity outside Owner B set is rejected",
         "OWNER_C_SELECTED_IDENTITY_OUTSIDE_OWNER_B", function() {
  expect_fact_mutation_rejected(function(fact) {
    fact$selected_sources$member_identity[[1L]] <-
      "PR-01:series-matrix:OUTSIDE"
    fact
  }, "OWNER_C_SELECTED_IDENTITY_OUTSIDE_OWNER_B")
})

run_case("behavior_equivalence", "P-05",
         "candidate order reversal preserves scientific outcome", "NONE", function() {
  forward <- selection_api$choose_geo_object(
    list(expression_object, unsupported_object), FALSE
  )
  reverse <- selection_api$choose_geo_object(
    list(unsupported_object, expression_object), FALSE
  )
  assert_identical(forward$payload, reverse$payload,
                   "Candidate order changed the selected payload")
  assert_identical(
    attr(forward, "sop_geo_object_owner_c_fact")$selected_sources,
    attr(reverse, "sop_geo_object_owner_c_fact")$selected_sources,
    "Candidate order changed the Owner C selection"
  )
  "NONE"
})

run_case("structural", "S-03", "report is a mechanical A/B/C projection",
         "NONE", function() {
  selected <- selection_api$choose_geo_object(
    list(expression_object, unsupported_object), FALSE
  )
  screening <- attr(selected, "sop_geo_object_screening")
  decisions <- selection_api$build_series_matrix_screening_source_decisions(
    screening, "SYNTH_EXPR_ALPHA", "ExpressionSet", "exprs",
    attr(selected, "sop_geo_object_owner_b_fact"),
    attr(selected, "sop_geo_object_owner_c_fact")
  )
  assert_identical(decisions$selected, c(TRUE, FALSE),
                   "Report projection changed Owner C selection")
  assert_identical(decisions$status,
                   c("accepted", "excluded_unsupported_assay"),
                   "Report projection reclassified Owner A facts")
  "NONE"
})

run_case("structural", "S-04", "adapter has no second selection authority",
         "NONE", function() {
  blob <- paste(deparse(body(selection_api$choose_geo_object)), collapse = "\n")
  directive_position <- regexpr(
    "if (identical(directive$action, \"EVALUATE_PR02\"))", blob,
    fixed = TRUE
  )[[1L]]
  after_directive <- substr(blob, directive_position, nchar(blob))
  assert_true(!grepl("admissible_member_sets[[1L]][[1L]]", blob, fixed = TRUE),
              "Adapter still selects directly from Owner B")
  assert_true(grepl("resolution_fact$selected_sources", blob, fixed = TRUE),
              "Adapter does not consume Owner C selected identity")
  assert_true(grepl("PR02_STANDARDIZED_COUNT_AVAILABILITY", blob, fixed = TRUE),
              "Availability is not represented as an observation")
  assert_true(directive_position > 0L,
              "Adapter does not mechanically consume Owner C priority action")
  assert_true(!grepl("standardized_counts_available", after_directive,
                     fixed = TRUE),
              "Adapter re-reads availability after Owner C directive")
  assert_true(!grepl("Sys.setlocale", blob, fixed = TRUE),
              "Adapter introduced locale authority")
  "NONE"
})

run_case("structural", "S-05", "Owner C remains side-effect free", "NONE",
         function() {
  blob <- paste(readLines("R/scientific_route_source_resolution.R",
                          warn = FALSE), collapse = "\n")
  forbidden <- c("file.exists(", "readLines(", "writeLines(", "download",
                 "log_message(", "<<-", "Sys.setlocale(")
  assert_true(!any(vapply(forbidden, grepl, logical(1), x = blob, fixed = TRUE)),
              "Owner C acquired an I/O, network, logging or global-write side effect")
  assert_true(!grepl("SUCCESS|STOPPED_FOR_REVIEW|FAILED", blob, perl = TRUE),
              "Owner C acquired terminal semantics")
  "NONE"
})

run_case("structural", "S-06",
         "clear-microarray discovery optimization is byte unchanged", "NONE",
         function() {
  current <- paste(readLines("SOP_GEO_001_v0.8.1.R", warn = FALSE),
                   collapse = "\n")
  baseline <- system2(
    "git", c("show", "HEAD:SOP_GEO_001_v0.8.1.R"),
    stdout = TRUE, stderr = TRUE
  )
  extract <- function(blob) {
    start <- regexpr("should_probe_ncbi_rnaseq_links <- function", blob,
                     fixed = TRUE)[[1L]]
    end_marker <- regexpr("skip_ncbi_link_probe <-", substr(blob, start, nchar(blob)),
                          fixed = TRUE)[[1L]]
    substr(blob, start, start + end_marker - 2L)
  }
  assert_true(attr(baseline, "status") %||% 0L == 0L,
              "Could not read accepted entrypoint")
  baseline <- paste(baseline, collapse = "\n")
  assert_identical(extract(current), extract(baseline),
                   "should_probe_ncbi_rnaseq_links changed")
  test_blob <- paste(readLines("tests/run_current_engineering_contract_tests.R",
                               warn = FALSE), collapse = "\n")
  baseline_test <- paste(system2(
    "git", c("show", "HEAD:tests/run_current_engineering_contract_tests.R"),
    stdout = TRUE, stderr = TRUE
  ), collapse = "\n")
  marker <- paste0(
    "run_test(\"clear-Microarray discovery decision is retained through ",
    "temporary local seam\""
  )
  extract_test <- function(blob) {
    start <- regexpr(marker, blob, fixed = TRUE)[[1L]]
    assert_true(start > 0L, "Accepted discovery contract marker is missing")
    remainder <- substr(blob, start, nchar(blob))
    next_test <- regexpr("\nrun_test(\"", substr(remainder, 2L,
                                                 nchar(remainder)),
                         fixed = TRUE)[[1L]]
    if (next_test < 0L) remainder else substr(remainder, 1L, next_test)
  }
  assert_identical(extract_test(test_blob), extract_test(baseline_test),
                   "Accepted discovery contract test block changed")
  "NONE"
})

rows <- do.call(rbind, results)
summary_rows <- data.frame(
  category = c("SUMMARY", "SUMMARY", "OVERALL"),
  case_id = c("CASES", "ASSERTIONS", "OVERALL"),
  description = c("Executed test cases", "Executed assertions", "Overall result"),
  target_condition_id = "NONE",
  observed_condition_classes = "NONE",
  observed_reason_codes = "NONE",
  observed_reasons = "NONE",
  observed_message = "NONE",
  rejection_observed = FALSE,
  target_matched = TRUE,
  assertions = c(nrow(rows), assertions, assertions),
  result = c(
    sprintf("%d/%d PASS", sum(rows$result == "PASS"), nrow(rows)),
    sprintf("%d PASS", assertions),
    if (all(rows$result == "PASS")) "PASS" else "FAIL"
  ),
  stringsAsFactors = FALSE
)
output <- rbind(rows, summary_rows)
write.table(
  output,
  "validation/stage3_temporary_microarray_seam_test_results.tsv",
  sep = "\t", quote = FALSE, row.names = FALSE, col.names = TRUE, eol = "\n",
  na = ""
)

cat("\nStage 3 temporary microarray seam summary\n")
cat(sprintf("cases=%d/%d\n", sum(rows$result == "PASS"), nrow(rows)))
cat(sprintf("assertions=%d\n", assertions))
cat("numeric_tolerance=NONE\n")
cat(sprintf("STATUS: %s\n", if (all(rows$result == "PASS")) "PASS" else "FAIL"))
quit(status = if (all(rows$result == "PASS")) 0L else 1L)
