# SOP-GEO-001 immutable candidate-local scientific assessment owner.
#
# This module is sourced into an isolated environment. Only derive and validate
# are exported. Acquisition, parsing, candidate-set comparison, route/source
# policy and lifecycle translation remain outside this boundary.

STAGE2_7_ASSESSMENT_FIELDS <- c(
  "schema_id", "candidate_identity", "context_identity", "route", "outcome",
  "evidence_completeness", "reasons", "upstream_fact_identities",
  "route_source_evidence_identity", "scientific_evidence", "provenance"
)

STAGE2_7_UPSTREAM_IDENTITY_FIELDS <- c(
  "parsed_candidate_digest", "mapping_fact_digest", "integrity_fact_digest",
  "scale_fact_digest", "scale_evidence_bundle_digest"
)

STAGE2_7_ROUTE_IDENTITY_FIELDS <- c(
  "mode", "source_identity_digest", "route_evidence_digest"
)

STAGE2_7_PROVENANCE_FIELDS <- c(
  "schema_id", "digest_encoding", "input_digest", "decision_digest",
  "fact_payload_digest"
)

stage2_7_digest <- function(object) {
  raw <- serialize(object, connection = NULL, ascii = FALSE, version = 3)
  paste0(openssl::sha256(raw))
}

stage2_7_invalid <- function(reasons) {
  reasons <- unique(as.character(reasons))
  structure(
    list(message = paste(reasons, collapse = " | "), call = NULL,
         reasons = reasons),
    class = c("sop_geo_candidate_assessment_invalidity", "error", "condition")
  )
}

stage2_7_abort <- function(...) stop(stage2_7_invalid(c(...)))

stage2_7_scalar_identity <- function(value) {
  is.character(value) && length(value) == 1L && !is.na(value) && nzchar(value)
}

stage2_7_input_bundle <- function(
    candidate_identity, context_identity, route, parsed_candidate,
    mapping_fact, integrity_fact, scale_fact, scale_evidence_bundle,
    route_evidence) {
  list(
    candidate_identity = candidate_identity,
    context_identity = context_identity,
    route = route,
    parsed_candidate = parsed_candidate,
    mapping_fact = mapping_fact,
    integrity_fact = integrity_fact,
    scale_fact = scale_fact,
    scale_evidence_bundle = scale_evidence_bundle,
    route_evidence = route_evidence
  )
}

stage2_7_validate_inputs <- function(inputs) {
  reasons <- character()
  if (!stage2_7_scalar_identity(inputs$candidate_identity)) {
    reasons <- c(reasons, "Candidate identity is invalid.")
  }
  if (!stage2_7_scalar_identity(inputs$context_identity)) {
    reasons <- c(reasons, "Candidate context identity is invalid.")
  }
  if (!is.character(inputs$route) || length(inputs$route) != 1L ||
      is.na(inputs$route) || !inputs$route %in% c("PR-01", "PR-02", "PR-03")) {
    reasons <- c(reasons, "Candidate route is invalid.")
  }
  evidence <- inputs$route_evidence
  if (!is.list(evidence) || !stage2_7_scalar_identity(evidence$mode %||% "")) {
    reasons <- c(reasons, "Route-local evidence mode is invalid.")
  } else {
    allowed <- list(
      `PR-01` = c("platform_assay", "scale_minimum"),
      `PR-02` = "raw_counts_minimum",
      `PR-03` = "supplementary_minimum"
    )
    if (inputs$route %in% names(allowed) &&
        !evidence$mode %in% allowed[[inputs$route]]) {
      reasons <- c(reasons, "Route-local evidence mode does not match route.")
    }
  }
  unique(reasons)
}

stage2_7_upstream_identities <- function(inputs) {
  digest_or_null <- function(value) if (is.null(value)) NULL else stage2_7_digest(value)
  identities <- list(
    parsed_candidate_digest = digest_or_null(inputs$parsed_candidate),
    mapping_fact_digest = digest_or_null(inputs$mapping_fact),
    integrity_fact_digest = digest_or_null(inputs$integrity_fact),
    scale_fact_digest = digest_or_null(inputs$scale_fact),
    scale_evidence_bundle_digest = digest_or_null(inputs$scale_evidence_bundle)
  )
  stopifnot(identical(names(identities), STAGE2_7_UPSTREAM_IDENTITY_FIELDS))
  identities
}

stage2_7_route_identity <- function(inputs) {
  source_identity <- if (is.list(inputs$integrity_fact)) {
    inputs$integrity_fact$source_identity
  } else {
    inputs$route_evidence$source_identity %||% NULL
  }
  identity <- list(
    mode = inputs$route_evidence$mode,
    source_identity_digest = if (is.null(source_identity)) NULL else
      stage2_7_digest(source_identity),
    route_evidence_digest = stage2_7_digest(inputs$route_evidence)
  )
  stopifnot(identical(names(identity), STAGE2_7_ROUTE_IDENTITY_FIELDS))
  identity
}

stage2_7_dimensions <- function(inputs) {
  if (is.list(inputs$integrity_fact) &&
      !is.null(inputs$integrity_fact$dimensions)) {
    return(inputs$integrity_fact$dimensions)
  }
  inputs$route_evidence$dimensions
}

stage2_7_finite_complete <- function(inputs) {
  if (is.list(inputs$integrity_fact) &&
      is.list(inputs$integrity_fact$structural_evidence) &&
      !is.null(inputs$integrity_fact$matrix)) {
    return(identical(
      inputs$integrity_fact$structural_evidence$finite_count,
      length(inputs$integrity_fact$matrix)
    ))
  }
  isTRUE(inputs$route_evidence$finite_complete)
}

stage2_7_mapping_decision <- function(inputs) {
  if (is.list(inputs$mapping_fact) && is.list(inputs$mapping_fact$validation)) {
    return(list(
      valid = isTRUE(inputs$mapping_fact$validation$valid),
      reasons = inputs$mapping_fact$validation$reasons %||% character()
    ))
  }
  list(
    valid = isTRUE(inputs$route_evidence$mapping_valid),
    reasons = inputs$route_evidence$mapping_reasons %||% character()
  )
}

stage2_7_scale_decision <- function(inputs) {
  if (is.list(inputs$scale_fact)) {
    return(list(type = inputs$scale_fact$type,
                confidence = inputs$scale_fact$confidence))
  }
  list(type = inputs$route_evidence$scale_type,
       confidence = inputs$route_evidence$scale_confidence)
}

stage2_7_platform_assay_decision <- function(evidence) {
  platform_id <- evidence$platform_id
  sample_count <- as.integer(evidence$sample_count)
  feature_count <- as.integer(evidence$feature_count)
  unresolved_projection <- function(detail) list(
    platform_id = platform_id, status = "unresolved",
    expression_evidence = evidence$expression_evidence %||% character(),
    unsupported_evidence = evidence$unsupported_evidence %||% character(),
    technology_hint = "unresolved",
    microarray_evidence = evidence$microarray_evidence %||% "",
    rnaseq_evidence = evidence$rnaseq_evidence %||% "",
    technology_conflict = isTRUE(evidence$technology_conflict),
    technology_detail = evidence$technology_detail %||%
      "Platform-specific expression technology remained unresolved.",
    sample_count = sample_count, feature_count = feature_count, detail = detail
  )
  if (stage2_7_scalar_identity(evidence$precondition_detail %||% "")) {
    projection <- unresolved_projection(evidence$precondition_detail)
    return(list(outcome = projection$status, completeness = "incomplete",
                reasons = projection$detail,
                scientific_evidence = list(legacy_projection = projection)))
  }
  if (isTRUE(evidence$complete_rna) && isTRUE(evidence$complete_expression) &&
      !isTRUE(evidence$expression_conflict)) {
    technology_hint <- if (isTRUE(evidence$technology_conflict)) "unresolved" else
      if (isTRUE(evidence$qualified_microarray)) "microarray" else
        if (isTRUE(evidence$qualified_rnaseq)) "rnaseq" else "unresolved"
    technology_detail <- if (isTRUE(evidence$technology_conflict)) {
      paste0(
        "Conflicting platform-specific expression technology evidence: ",
        "microarray={", evidence$microarray_evidence, "}; rnaseq={",
        evidence$rnaseq_evidence, "}.")
    } else if (identical(technology_hint, "microarray")) {
      paste0("Platform-specific expression technology hint=microarray; ",
             "evidence_classes=", evidence$microarray_evidence, ".")
    } else if (identical(technology_hint, "rnaseq")) {
      paste0("Platform-specific expression technology hint=rnaseq; ",
             "evidence_classes=", evidence$rnaseq_evidence, ".")
    } else {
      "Platform-specific expression technology remained unresolved."
    }
    detail <- paste(c(evidence$expression_evidence, technology_detail),
                    collapse = " ")
    projection <- list(
      platform_id = platform_id, status = "eligible_expression",
      expression_evidence = evidence$expression_evidence,
      unsupported_evidence = evidence$unsupported_evidence,
      technology_hint = technology_hint,
      microarray_evidence = evidence$microarray_evidence,
      rnaseq_evidence = evidence$rnaseq_evidence,
      technology_conflict = isTRUE(evidence$technology_conflict),
      technology_detail = technology_detail,
      sample_count = sample_count, feature_count = feature_count, detail = detail
    )
    return(list(outcome = projection$status, completeness = "complete",
                reasons = character(),
                scientific_evidence = list(legacy_projection = projection)))
  }
  if (isTRUE(evidence$complete_genomic) &&
      isTRUE(evidence$complete_unsupported) &&
      !isTRUE(evidence$unsupported_conflict)) {
    detail <- paste(c(
      evidence$unsupported_evidence,
      "The assay matrix is valid but outside the bulk-expression SOP."
    ), collapse = " ")
    projection <- list(
      platform_id = platform_id,
      status = "explicitly_unsupported_nonexpression",
      expression_evidence = evidence$expression_evidence,
      unsupported_evidence = evidence$unsupported_evidence,
      technology_hint = "unresolved", microarray_evidence = "",
      rnaseq_evidence = "", technology_conflict = FALSE,
      technology_detail =
        "Expression technology is not applicable to this unsupported assay.",
      sample_count = sample_count, feature_count = feature_count, detail = detail
    )
    return(list(outcome = projection$status, completeness = "complete",
                reasons = detail,
                scientific_evidence = list(legacy_projection = projection)))
  }
  detail <- paste0(
    "Platform-specific evidence did not establish one conflict-free ",
    "expression or explicitly unsupported non-expression identity."
  )
  projection <- unresolved_projection(detail)
  list(outcome = projection$status, completeness = "incomplete",
       reasons = detail,
       scientific_evidence = list(legacy_projection = projection))
}

stage2_7_scale_minimum_decision <- function(inputs) {
  scale <- stage2_7_scale_decision(inputs)
  if (!identical(scale$confidence, "low")) {
    return(list(outcome = "accepted", completeness = "complete",
                reasons = character(), scientific_evidence = list()))
  }
  status <- inputs$route_evidence$gsm_value_description_status %||% "not_requested"
  reason <- paste0(
    "Expression scale could not be classified with adequate confidence: ",
    scale$type, ". GSM VALUE-description fallback status: ", status,
    ". No final expression files were written."
  )
  list(outcome = "unresolved", completeness = "incomplete", reasons = reason,
       scientific_evidence = list(gsm_value_description_status = status))
}

stage2_7_raw_counts_decision <- function(inputs) {
  dimensions <- stage2_7_dimensions(inputs)
  scale <- stage2_7_scale_decision(inputs)
  mapping <- stage2_7_mapping_decision(inputs)
  reasons <- character()
  if (dimensions[["n_features"]] < 10L) reasons <- c(reasons, "fewer than 10 features")
  if (dimensions[["n_samples"]] < 2L) reasons <- c(reasons, "fewer than two samples")
  if (!stage2_7_finite_complete(inputs)) reasons <- c(reasons, "non-finite count values")
  if (!identical(scale$type, "rnaseq_raw_counts") ||
      !identical(scale$confidence, "high")) {
    reasons <- c(reasons, "matrix is not validated high-confidence raw counts")
  }
  if (!mapping$valid) reasons <- c(reasons, mapping$reasons)
  reasons <- unique(reasons)
  list(outcome = if (length(reasons)) "rejected" else "accepted",
       completeness = if (length(reasons)) "incomplete" else "complete",
       reasons = reasons,
       scientific_evidence = list(dimensions = dimensions,
                                  finite_complete = stage2_7_finite_complete(inputs)))
}

stage2_7_supplementary_decision <- function(inputs) {
  dimensions <- stage2_7_dimensions(inputs)
  scale <- stage2_7_scale_decision(inputs)
  mapping <- stage2_7_mapping_decision(inputs)
  reasons <- character()
  if (dimensions[["n_features"]] < 10L) {
    reasons <- c(reasons, "fewer than 10 expression features")
  }
  if (dimensions[["n_samples"]] < 2L) {
    reasons <- c(reasons, "fewer than two sample columns")
  }
  if (!stage2_7_finite_complete(inputs)) {
    reasons <- c(reasons, "non-finite or missing expression values")
  }
  if (!mapping$valid) reasons <- c(reasons, mapping$reasons)
  if (identical(scale$confidence, "low")) {
    reasons <- c(reasons, "expression scale has low confidence")
  }
  negative_fraction <- if (is.list(inputs$integrity_fact)) {
    inputs$integrity_fact$numeric_profile$negative_fraction
  } else {
    inputs$route_evidence$negative_fraction %||% 0
  }
  if (scale$type %in% c("rnaseq_tpm", "rnaseq_fpkm_rpkm", "rnaseq_cpm") &&
      negative_fraction > 0) {
    reasons <- c(reasons,
                 "negative values conflict with the declared abundance scale")
  }
  coverage_applied <- !length(reasons) &&
    isTRUE(inputs$route_evidence$coverage_required)
  if (coverage_applied && !isTRUE(inputs$route_evidence$coverage_valid)) {
    reasons <- c(reasons, inputs$route_evidence$coverage_reason)
  }
  reasons <- unique(reasons)
  list(
    outcome = if (length(reasons)) "rejected" else "accepted",
    completeness = if (length(reasons)) "incomplete" else "complete",
    reasons = reasons,
    scientific_evidence = list(
      dimensions = dimensions,
      finite_complete = stage2_7_finite_complete(inputs),
      coverage_applied = coverage_applied,
      coverage_valid = if (coverage_applied) {
        isTRUE(inputs$route_evidence$coverage_valid)
      } else NULL
    )
  )
}

stage2_7_decide <- function(inputs) {
  switch(
    inputs$route_evidence$mode,
    platform_assay = stage2_7_platform_assay_decision(inputs$route_evidence),
    scale_minimum = stage2_7_scale_minimum_decision(inputs),
    raw_counts_minimum = stage2_7_raw_counts_decision(inputs),
    supplementary_minimum = stage2_7_supplementary_decision(inputs),
    stage2_7_abort("Unknown candidate-local assessment mode.")
  )
}

stage2_7_fact_payload <- function(fact) {
  fact[setdiff(STAGE2_7_ASSESSMENT_FIELDS, "provenance")]
}

derive_candidate_local_assessment <- function(
    candidate_identity, context_identity, route, parsed_candidate = NULL,
    mapping_fact = NULL, integrity_fact = NULL, scale_fact = NULL,
    scale_evidence_bundle = NULL, route_evidence) {
  inputs <- stage2_7_input_bundle(
    candidate_identity, context_identity, route, parsed_candidate,
    mapping_fact, integrity_fact, scale_fact, scale_evidence_bundle,
    route_evidence
  )
  input_digest <- stage2_7_digest(inputs)
  reasons <- stage2_7_validate_inputs(inputs)
  if (length(reasons)) stop(stage2_7_invalid(reasons))
  decision <- stage2_7_decide(inputs)
  fact <- list(
    schema_id = "SOP_GEO_CANDIDATE_LOCAL_ASSESSMENT_V1",
    candidate_identity = candidate_identity,
    context_identity = context_identity,
    route = route,
    outcome = decision$outcome,
    evidence_completeness = decision$completeness,
    reasons = as.character(decision$reasons),
    upstream_fact_identities = stage2_7_upstream_identities(inputs),
    route_source_evidence_identity = stage2_7_route_identity(inputs),
    scientific_evidence = decision$scientific_evidence,
    provenance = NULL
  )
  stopifnot(identical(names(fact), STAGE2_7_ASSESSMENT_FIELDS))
  fact$provenance <- list(
    schema_id = "SOP_GEO_CANDIDATE_LOCAL_ASSESSMENT_PROVENANCE_V1",
    digest_encoding =
      "SHA-256(serialize(object,connection=NULL,ascii=FALSE,version=3))",
    input_digest = input_digest,
    decision_digest = stage2_7_digest(decision),
    fact_payload_digest = stage2_7_digest(stage2_7_fact_payload(fact))
  )
  stopifnot(identical(names(fact$provenance), STAGE2_7_PROVENANCE_FIELDS))
  if (!identical(input_digest, stage2_7_digest(inputs))) {
    stage2_7_abort("Candidate-local assessment construction mutated an input.")
  }
  fact
}

validate_candidate_local_assessment <- function(
    assessment, candidate_identity, context_identity, route,
    parsed_candidate = NULL, mapping_fact = NULL, integrity_fact = NULL,
    scale_fact = NULL, scale_evidence_bundle = NULL, route_evidence) {
  reasons <- character()
  if (!is.list(assessment) ||
      !identical(names(assessment), STAGE2_7_ASSESSMENT_FIELDS)) {
    return(list(valid = FALSE,
                reasons = "Candidate assessment schema or field order is invalid."))
  }
  expected <- tryCatch(
    derive_candidate_local_assessment(
      candidate_identity, context_identity, route, parsed_candidate,
      mapping_fact, integrity_fact, scale_fact, scale_evidence_bundle,
      route_evidence
    ),
    error = identity
  )
  if (inherits(expected, "error")) {
    reasons <- c(reasons, conditionMessage(expected))
  } else if (!identical(assessment, expected)) {
    reasons <- c(reasons,
                 "Candidate assessment does not match its upstream facts.")
  }
  list(valid = !length(reasons), reasons = unique(reasons))
}
