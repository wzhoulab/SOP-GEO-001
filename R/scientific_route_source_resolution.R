# SOP-GEO-001 immutable route/source-resolution scientific owner.
#
# This module is sourced into an isolated environment. The four public
# bindings are the phased pure decision provider/validator and the final pure
# fact provider/validator. Only derive_route_source_resolution_fact produces
# the final scientific fact. Acquisition, payload materialization, reporting and
# lifecycle/terminal translation remain outside this boundary.

STAGE2_9_POLICY_ID <- "SOP_GEO_ROUTE_SOURCE_POLICY_V1"
STAGE2_9_DIRECTIVE_FIELDS <- c(
  "schema_id", "policy_id", "scope_identity", "phase",
  "directive_sequence", "action", "authorized_route",
  "finalization_authorized", "provisional_outcome", "reason_codes",
  "consumed_observation_ids", "owner_a_fact_identities",
  "owner_b_fact_identities", "input_digest", "policy_digest",
  "directive_digest"
)
STAGE2_9_FACT_FIELDS <- c(
  "schema_id", "policy_id", "scope_identity", "technology",
  "resolution_outcome", "resolution_reason_codes", "selected_route",
  "selected_source_type", "publication_source_id", "route_decisions",
  "selected_sources", "fallback", "evaluation_history",
  "upstream_bindings", "provenance"
)
STAGE2_9_OWNER_A_CONTEXT_FIELDS <- c(
  "binding_id", "candidate_identity", "context_identity", "route",
  "assessment_fact", "parsed_candidate", "mapping_fact", "integrity_fact",
  "scale_fact", "scale_evidence_bundle", "route_evidence"
)
STAGE2_9_OWNER_B_CONTEXT_FIELDS <- c(
  "binding_id", "scope_identity", "scope_kind", "route",
  "aggregate_consistency_fact", "member_assessment_binding_ids",
  "aggregate_evidence"
)
STAGE2_9_ROUTE_OBSERVATION_FIELDS <- c(
  "observation_id", "route", "evidence_stage", "evidence_outcome",
  "status_code", "detail", "evidence_digest"
)
STAGE2_9_SOURCE_IDENTITY_FIELDS <- c(
  "selection_scope_id", "unit_ordinal", "unit_id", "member_identity",
  "candidate_identity", "source_url", "archive_member_path",
  "source_sha256", "inventory_provenance"
)
STAGE2_9_HISTORY_FIELDS <- c(
  "sequence", "phase", "action", "authorized_route",
  "finalization_authorized", "directive_digest", "input_digest",
  "policy_digest"
)
STAGE2_9_ROUTE_DECISION_FIELDS <- c(
  "priority", "route", "source_type", "availability",
  "evaluation_authorized", "evaluated", "decision_status", "selected",
  "reason_code", "reason"
)
STAGE2_9_SELECTED_SOURCE_FIELDS <- c(
  "selection_ordinal", "selection_scope_id", "unit_id",
  "owner_b_binding_id", "member_identity", "source_type", "source_name",
  "source_url", "archive_member_path", "source_sha256",
  "inventory_provenance", "representative_key", "publication_source_label"
)

stage2_9_digest <- function(object) {
  raw <- serialize(object, connection = NULL, ascii = FALSE, version = 3)
  paste0(openssl::sha256(raw))
}

stage2_9_invalid <- function(reasons) {
  reasons <- unique(as.character(reasons))
  structure(
    list(message = paste(reasons, collapse = " | "), call = NULL,
         reasons = reasons),
    class = c("sop_geo_route_source_resolution_invalidity", "error",
              "condition")
  )
}

stage2_9_abort <- function(...) stop(stage2_9_invalid(c(...)))

stage2_9_scalar_identity <- function(value) {
  is.character(value) && length(value) == 1L && !is.na(value) && nzchar(value)
}

stage2_9_empty_character <- function() character()

stage2_9_empty_route_observations <- function() {
  data.frame(
    observation_id = character(), route = character(),
    evidence_stage = character(), evidence_outcome = character(),
    status_code = character(), detail = character(),
    evidence_digest = character(), stringsAsFactors = FALSE
  )
}

stage2_9_empty_source_identity_records <- function() {
  data.frame(
    selection_scope_id = character(), unit_ordinal = integer(),
    unit_id = character(), member_identity = character(),
    candidate_identity = character(), source_url = character(),
    archive_member_path = character(), source_sha256 = character(),
    inventory_provenance = character(), stringsAsFactors = FALSE
  )
}

stage2_9_empty_history <- function() {
  data.frame(
    sequence = integer(), phase = character(), action = character(),
    authorized_route = character(), finalization_authorized = logical(),
    directive_digest = character(), input_digest = character(),
    policy_digest = character(), stringsAsFactors = FALSE
  )
}

stage2_9_empty_selected_sources <- function() {
  data.frame(
    selection_ordinal = integer(), selection_scope_id = character(),
    unit_id = character(), owner_b_binding_id = character(),
    member_identity = character(), source_type = character(),
    source_name = character(), source_url = character(),
    archive_member_path = character(), source_sha256 = character(),
    inventory_provenance = character(), representative_key = character(),
    publication_source_label = character(), stringsAsFactors = FALSE
  )
}

stage2_9_empty_route_decisions <- function() {
  data.frame(
    priority = integer(), route = character(), source_type = character(),
    availability = character(), evaluation_authorized = logical(),
    evaluated = logical(), decision_status = character(), selected = logical(),
    reason_code = character(), reason = character(), stringsAsFactors = FALSE
  )
}

stage2_9_policy_digest <- function() {
  stage2_9_digest(list(
    policy_id = STAGE2_9_POLICY_ID,
    phases = c("INITIAL", "POST_PR02", "POST_PR03"),
    actions = c("EVALUATE_PR02", "EVALUATE_PR03", "FINALIZE"),
    rnaseq_priority = c("PR-02", "PR-03", "PR-01"),
    microarray_priority = "PR-01",
    narrow_fallback_status = "rejected_incomplete_authoritative_coverage",
    representative_separator_hex = "1C",
    digest_encoding =
      "SHA-256(serialize(object,connection=NULL,ascii=FALSE,version=3))"
  ))
}

stage2_9_observation_payload <- function(row) {
  as.list(row[1L, STAGE2_9_ROUTE_OBSERVATION_FIELDS[1:6], drop = FALSE])
}

stage2_9_validate_observations <- function(route_observations) {
  reasons <- character()
  if (!is.data.frame(route_observations) ||
      !identical(names(route_observations), STAGE2_9_ROUTE_OBSERVATION_FIELDS)) {
    return("Route observations do not have the exact upstream schema.")
  }
  if (!nrow(route_observations)) return(reasons)
  character_fields <- setdiff(
    STAGE2_9_ROUTE_OBSERVATION_FIELDS, character()
  )
  if (any(vapply(route_observations[character_fields],
                 function(x) !is.character(x), logical(1)))) {
    reasons <- c(reasons, "Route-observation columns have invalid types.")
  }
  if (anyNA(route_observations$observation_id) ||
      any(!nzchar(route_observations$observation_id)) ||
      anyDuplicated(route_observations$observation_id)) {
    reasons <- c(reasons, "Route observation identities are not unique.")
  }
  if (any(!route_observations$route %in% c("PR-01", "PR-02", "PR-03"))) {
    reasons <- c(reasons, "Route observation has an invalid route.")
  }
  if (any(!route_observations$evidence_stage %in%
          c("PROBE", "ACQUISITION", "VALIDATION"))) {
    reasons <- c(reasons, "Route observation has an invalid evidence stage.")
  }
  if (any(!route_observations$evidence_outcome %in%
          c("available", "unavailable", "accepted", "rejected", "blocked",
            "ambiguous"))) {
    reasons <- c(reasons, "Route observation has an invalid evidence outcome.")
  }
  expected <- vapply(seq_len(nrow(route_observations)), function(index) {
    stage2_9_digest(stage2_9_observation_payload(
      route_observations[index, , drop = FALSE]
    ))
  }, character(1))
  if (!identical(expected, route_observations$evidence_digest)) {
    reasons <- c(reasons, "Route observation digest is stale or invalid.")
  }
  unique(reasons)
}

stage2_9_validate_source_records <- function(records) {
  reasons <- character()
  if (!is.data.frame(records) ||
      !identical(names(records), STAGE2_9_SOURCE_IDENTITY_FIELDS)) {
    return("Source identity records do not have the exact schema.")
  }
  if (!is.integer(records$unit_ordinal)) {
    reasons <- c(reasons, "Source unit ordinals must be integers.")
  }
  character_fields <- setdiff(STAGE2_9_SOURCE_IDENTITY_FIELDS, "unit_ordinal")
  if (any(vapply(records[character_fields], function(x) !is.character(x),
                 logical(1)))) {
    reasons <- c(reasons, "Source identity columns have invalid types.")
  }
  if (nrow(records)) {
    key <- paste(records$selection_scope_id, records$member_identity, sep = "\034")
    if (anyNA(key) || any(!nzchar(records$selection_scope_id)) ||
        any(!nzchar(records$member_identity)) || anyDuplicated(key)) {
      reasons <- c(reasons, "Source identities do not bind each member once.")
    }
    if (anyNA(records$unit_ordinal) || any(records$unit_ordinal < 1L)) {
      reasons <- c(reasons, "Source unit ordinals are invalid.")
    }
  }
  unique(reasons)
}

stage2_9_validate_history <- function(history) {
  reasons <- character()
  if (!is.data.frame(history) ||
      !identical(names(history), STAGE2_9_HISTORY_FIELDS)) {
    return("Evaluation history does not have the exact schema.")
  }
  if (!is.integer(history$sequence) || !is.character(history$phase) ||
      !is.character(history$action) ||
      !is.character(history$authorized_route) ||
      !is.logical(history$finalization_authorized) ||
      !is.character(history$directive_digest) ||
      !is.character(history$input_digest) ||
      !is.character(history$policy_digest)) {
    reasons <- c(reasons, "Evaluation-history columns have invalid types.")
  }
  if (nrow(history)) {
    if (!identical(history$sequence, seq_len(nrow(history)))) {
      reasons <- c(reasons, "Evaluation history sequence is not contiguous.")
    }
    if (any(!history$phase %in% c("INITIAL", "POST_PR02", "POST_PR03")) ||
        any(!history$action %in%
            c("EVALUATE_PR02", "EVALUATE_PR03", "FINALIZE"))) {
      reasons <- c(reasons, "Evaluation history has an invalid phase or action.")
    }
    if (any(history$action == "FINALIZE" &
            !history$finalization_authorized) ||
        any(history$action != "FINALIZE" &
            history$finalization_authorized)) {
      reasons <- c(reasons, "Evaluation history finalization flag is invalid.")
    }
    if (any(history$policy_digest != stage2_9_policy_digest())) {
      reasons <- c(reasons, "Evaluation history policy digest is invalid.")
    }
  }
  unique(reasons)
}

stage2_9_validate_ordering_context <- function(ordering_context) {
  expected <- c(
    "collation_engine", "lc_collate", "order_method", "na_last",
    "decreasing", "separator_hex"
  )
  if (!is.list(ordering_context) || !identical(names(ordering_context), expected)) {
    return("Ordering context does not have the exact schema.")
  }
  reasons <- character()
  if (!identical(ordering_context$collation_engine, "R_order") ||
      !stage2_9_scalar_identity(ordering_context$lc_collate) ||
      !identical(ordering_context$order_method, "auto") ||
      !identical(ordering_context$na_last, TRUE) ||
      !identical(ordering_context$decreasing, FALSE) ||
      !identical(ordering_context$separator_hex, "1C")) {
    reasons <- c(reasons, "Ordering context does not preserve current behavior.")
  }
  reasons
}

stage2_9_validate_owner_contexts <- function(owner_a_contexts,
                                             owner_b_contexts) {
  reasons <- character()
  if (!is.list(owner_a_contexts)) {
    reasons <- c(reasons, "Owner A contexts must be a list.")
  } else if (length(owner_a_contexts)) {
    ids <- names(owner_a_contexts)
    if (is.null(ids) || anyNA(ids) || any(!nzchar(ids)) || anyDuplicated(ids)) {
      reasons <- c(reasons, "Owner A context identities are invalid.")
    }
    malformed <- vapply(seq_along(owner_a_contexts), function(index) {
      context <- owner_a_contexts[[index]]
      !is.list(context) ||
        !identical(names(context), STAGE2_9_OWNER_A_CONTEXT_FIELDS) ||
        !identical(context$binding_id, ids[[index]]) ||
        !is.list(context$assessment_fact) ||
        !identical(context$assessment_fact$schema_id,
                   "SOP_GEO_CANDIDATE_LOCAL_ASSESSMENT_V1") ||
        !identical(context$candidate_identity,
                   context$assessment_fact$candidate_identity) ||
        !identical(context$context_identity,
                   context$assessment_fact$context_identity) ||
        !identical(context$route, context$assessment_fact$route)
    }, logical(1))
    if (any(malformed)) {
      reasons <- c(reasons, "An Owner A context or fact binding is malformed.")
    }
  }
  if (!is.list(owner_b_contexts)) {
    reasons <- c(reasons, "Owner B contexts must be a list.")
  } else if (length(owner_b_contexts)) {
    ids_b <- names(owner_b_contexts)
    if (is.null(ids_b) || anyNA(ids_b) || any(!nzchar(ids_b)) ||
        anyDuplicated(ids_b)) {
      reasons <- c(reasons, "Owner B context identities are invalid.")
    }
    malformed_b <- vapply(seq_along(owner_b_contexts), function(index) {
      context <- owner_b_contexts[[index]]
      !is.list(context) ||
        !identical(names(context), STAGE2_9_OWNER_B_CONTEXT_FIELDS) ||
        !identical(context$binding_id, ids_b[[index]]) ||
        !is.list(context$aggregate_consistency_fact) ||
        !identical(context$aggregate_consistency_fact$schema_id,
                   "SOP_GEO_AGGREGATE_CONSISTENCY_V1") ||
        !identical(context$scope_identity,
                   context$aggregate_consistency_fact$scope_identity) ||
        !identical(context$scope_kind,
                   context$aggregate_consistency_fact$scope_kind) ||
        !identical(context$route,
                   context$aggregate_consistency_fact$route) ||
        !is.character(context$member_assessment_binding_ids)
    }, logical(1))
    if (any(malformed_b)) {
      reasons <- c(reasons, "An Owner B context or fact binding is malformed.")
    }
    if (is.list(owner_a_contexts) && length(owner_a_contexts) &&
        !any(malformed_b)) {
      for (context in owner_b_contexts) {
        fact <- context$aggregate_consistency_fact
        member_ids <- fact$member_assessment_identities
        bindings <- context$member_assessment_binding_ids
        if (is.null(names(bindings)) ||
            !identical(names(bindings), member_ids) ||
            any(!bindings %in% names(owner_a_contexts))) {
          reasons <- c(reasons, "Owner B has a missing or stale Owner A binding.")
          next
        }
        expected <- vapply(bindings, function(binding) {
          stage2_9_digest(owner_a_contexts[[binding]]$assessment_fact)
        }, character(1))
        recorded <- fact$upstream_fact_identities[[
          "candidate_local_assessment_digests"
        ]]
        if (!identical(unname(expected), unname(recorded)) ||
            !identical(names(expected), names(recorded))) {
          reasons <- c(reasons, "Owner B references a replaced Owner A fact.")
        }
      }
    }
  }
  unique(reasons)
}

stage2_9_validate_pr01_candidate_set <- function(inputs) {
  if (!identical(inputs$technology, "microarray")) return(character())
  contexts <- inputs$owner_b_contexts[vapply(
    inputs$owner_b_contexts,
    function(context) identical(context$route, "PR-01") &&
      identical(context$scope_kind, "candidate_set"),
    logical(1)
  )]
  if (!length(contexts)) return(character())
  if (length(contexts) != 1L) {
    return("PR-01 candidate selection requires exactly one Owner B candidate-set fact.")
  }
  context <- contexts[[1L]]
  member_ids <- context$aggregate_consistency_fact$member_assessment_identities
  bindings <- context$member_assessment_binding_ids
  owner_a_ids <- names(inputs$owner_a_contexts)[vapply(
    inputs$owner_a_contexts,
    function(owner_a) identical(owner_a$route, "PR-01"),
    logical(1)
  )]
  records <- inputs$source_identity_records[
    inputs$source_identity_records$selection_scope_id == context$scope_identity,
    , drop = FALSE
  ]
  reasons <- character()
  if (is.null(names(bindings)) ||
      !identical(names(bindings), member_ids) ||
      !setequal(unname(bindings), owner_a_ids) ||
      length(bindings) != length(owner_a_ids)) {
    reasons <- c(
      reasons,
      "PR-01 Owner A bindings do not exactly cover the complete candidate set."
    )
  }
  if (nrow(records) != length(member_ids) ||
      !setequal(records$member_identity, member_ids)) {
    reasons <- c(
      reasons,
      "PR-01 source identities do not exactly cover the complete Owner B candidate set."
    )
  }
  if (identical(inputs$scope_identity, "PR-01:series-matrix-selection") &&
      nrow(records) == length(member_ids) &&
      setequal(records$member_identity, member_ids) &&
      !is.null(names(bindings)) && identical(names(bindings), member_ids) &&
      all(unname(bindings) %in% names(inputs$owner_a_contexts))) {
    record_indices <- match(member_ids, records$member_identity)
    expected_candidate_ids <- vapply(member_ids, function(member_id) {
      binding_id <- bindings[[member_id]]
      inputs$owner_a_contexts[[binding_id]]$candidate_identity
    }, character(1))
    observed_candidate_ids <- records$candidate_identity[record_indices]
    if (!identical(unname(observed_candidate_ids),
                   unname(expected_candidate_ids))) {
      reasons <- c(
        reasons,
        paste(
          "PR-01 source candidate identities do not match their bound",
          "Owner A candidate identities."
        )
      )
    }
  }
  if (nrow(records) &&
      (anyNA(records$candidate_identity) ||
       any(!nzchar(records$candidate_identity)) ||
       anyDuplicated(records$candidate_identity))) {
    reasons <- c(reasons, "PR-01 candidate identities are not unique.")
  }
  unique(reasons)
}

stage2_9_input_bundle <- function(
    scope_identity, technology, phase, owner_a_contexts, owner_b_contexts,
    route_observations, source_identity_records, evaluation_history,
    ordering_context) {
  list(
    scope_identity = scope_identity, technology = technology, phase = phase,
    owner_a_contexts = owner_a_contexts, owner_b_contexts = owner_b_contexts,
    route_observations = route_observations,
    source_identity_records = source_identity_records,
    evaluation_history = evaluation_history,
    ordering_context = ordering_context
  )
}

stage2_9_validate_inputs <- function(inputs) {
  reasons <- character()
  if (!stage2_9_scalar_identity(inputs$scope_identity)) {
    reasons <- c(reasons, "Resolution scope identity is invalid.")
  }
  if (!identical(inputs$technology, "microarray") &&
      !identical(inputs$technology, "rnaseq")) {
    reasons <- c(reasons, "Resolution technology is invalid.")
  }
  if (!stage2_9_scalar_identity(inputs$phase) ||
      !inputs$phase %in% c("INITIAL", "POST_PR02", "POST_PR03")) {
    reasons <- c(reasons, "Resolution phase is invalid.")
  }
  reasons <- c(
    reasons,
    stage2_9_validate_owner_contexts(
      inputs$owner_a_contexts, inputs$owner_b_contexts
    ),
    stage2_9_validate_pr01_candidate_set(inputs),
    stage2_9_validate_observations(inputs$route_observations),
    stage2_9_validate_source_records(inputs$source_identity_records),
    stage2_9_validate_history(inputs$evaluation_history),
    stage2_9_validate_ordering_context(inputs$ordering_context)
  )
  unique(reasons)
}

stage2_9_owner_identities <- function(inputs) {
  a_ids <- if (length(inputs$owner_a_contexts)) {
    sort(names(inputs$owner_a_contexts), method = "radix")
  } else character()
  b_ids <- if (length(inputs$owner_b_contexts)) {
    sort(names(inputs$owner_b_contexts), method = "radix")
  } else character()
  list(
    owner_a = stats::setNames(vapply(a_ids, function(id) {
      stage2_9_digest(inputs$owner_a_contexts[[id]]$assessment_fact)
    }, character(1)), a_ids),
    owner_b = stats::setNames(vapply(b_ids, function(id) {
      stage2_9_digest(inputs$owner_b_contexts[[id]]$aggregate_consistency_fact)
    }, character(1)), b_ids)
  )
}

stage2_9_latest_observation <- function(inputs, route) {
  rows <- inputs$route_observations[
    inputs$route_observations$route == route, , drop = FALSE
  ]
  if (!nrow(rows)) return(NULL)
  rows[nrow(rows), , drop = FALSE]
}

stage2_9_has_action <- function(inputs, action) {
  nrow(inputs$evaluation_history) &&
    any(inputs$evaluation_history$action == action)
}

stage2_9_pr01_context <- function(inputs) {
  contexts <- stage2_9_source_contexts(inputs, "PR-01")
  if (length(contexts) == 1L) contexts[[1L]] else NULL
}

stage2_9_pr01_standardized_count_priority <- function(inputs) {
  context <- stage2_9_pr01_context(inputs)
  if (is.null(context) ||
      length(context$aggregate_consistency_fact$member_assessment_identities) <=
        1L) {
    return(FALSE)
  }
  observation <- stage2_9_latest_observation(inputs, "PR-02")
  !is.null(observation) &&
    identical(observation$evidence_outcome[[1L]], "available")
}

stage2_9_pr01_selection_available <- function(inputs) {
  context <- stage2_9_pr01_context(inputs)
  !is.null(context) &&
    identical(context$aggregate_consistency_fact$outcome, "accepted") &&
    !stage2_9_pr01_standardized_count_priority(inputs)
}

stage2_9_decide_directive <- function(inputs) {
  if (identical(inputs$technology, "microarray")) {
    if (stage2_9_pr01_standardized_count_priority(inputs)) {
      return(list(
        action = "EVALUATE_PR02", authorized_route = "PR-02",
        outcome = "pending", reasons = character()
      ))
    }
    selected <- stage2_9_pr01_selection_available(inputs)
    return(list(
      action = "FINALIZE", authorized_route = NA_character_,
      outcome = if (selected) "selected" else "blocked",
      reasons = if (selected) character() else
        "NO_VALIDATED_EXPRESSION_SOURCE"
    ))
  }
  pr02 <- stage2_9_latest_observation(inputs, "PR-02")
  if (identical(inputs$phase, "INITIAL")) {
    unavailable <- !is.null(pr02) &&
      identical(pr02$evidence_outcome[[1L]], "unavailable")
    if (unavailable) {
      return(list(
        action = "EVALUATE_PR03", authorized_route = "PR-03",
        outcome = "pending", reasons = as.character(pr02$status_code[[1L]])
      ))
    }
    return(list(
      action = "EVALUATE_PR02", authorized_route = "PR-02",
      outcome = "pending", reasons = character()
    ))
  }
  if (identical(inputs$phase, "POST_PR02")) {
    if (is.null(pr02) || !stage2_9_has_action(inputs, "EVALUATE_PR02")) {
      stage2_9_abort("POST_PR02 requires an authorized PR-02 evaluation and observation.")
    }
    if (identical(pr02$evidence_outcome[[1L]], "accepted")) {
      return(list(
        action = "FINALIZE", authorized_route = NA_character_,
        outcome = "selected", reasons = character()
      ))
    }
    narrow <- identical(pr02$evidence_outcome[[1L]], "rejected") &&
      identical(pr02$status_code[[1L]],
                "rejected_incomplete_authoritative_coverage")
    if (narrow) {
      return(list(
        action = "EVALUATE_PR03", authorized_route = "PR-03",
        outcome = "pending",
        reasons = "rejected_incomplete_authoritative_coverage"
      ))
    }
    return(list(
      action = "FINALIZE", authorized_route = NA_character_,
      outcome = "blocked", reasons = as.character(pr02$status_code[[1L]])
    ))
  }
  if (!stage2_9_has_action(inputs, "EVALUATE_PR03")) {
    stage2_9_abort("POST_PR03 requires an authorized PR-03 evaluation.")
  }
  list(
    action = "FINALIZE", authorized_route = NA_character_,
    outcome = if (length(inputs$owner_b_contexts)) "selected" else "blocked",
    reasons = character()
  )
}

derive_route_source_evaluation_directive <- function(
    scope_identity, technology, phase, owner_a_contexts, owner_b_contexts,
    route_observations, source_identity_records, evaluation_history,
    ordering_context) {
  inputs <- stage2_9_input_bundle(
    scope_identity, technology, phase, owner_a_contexts, owner_b_contexts,
    route_observations, source_identity_records, evaluation_history,
    ordering_context
  )
  reasons <- stage2_9_validate_inputs(inputs)
  if (is.data.frame(evaluation_history) && nrow(evaluation_history) &&
      any(evaluation_history$action == "FINALIZE")) {
    reasons <- c(reasons, "No directive may follow finalization.")
  }
  if (length(reasons)) stage2_9_abort(reasons)
  decision <- stage2_9_decide_directive(inputs)
  identities <- stage2_9_owner_identities(inputs)
  input_digest <- stage2_9_digest(inputs)
  payload <- list(
    schema_id = "SOP_GEO_ROUTE_SOURCE_EVALUATION_DIRECTIVE_V1",
    policy_id = STAGE2_9_POLICY_ID,
    scope_identity = scope_identity,
    phase = phase,
    directive_sequence = as.integer(nrow(evaluation_history) + 1L),
    action = decision$action,
    authorized_route = decision$authorized_route,
    finalization_authorized = identical(decision$action, "FINALIZE"),
    provisional_outcome = decision$outcome,
    reason_codes = as.character(decision$reasons),
    consumed_observation_ids = as.character(route_observations$observation_id),
    owner_a_fact_identities = identities$owner_a,
    owner_b_fact_identities = identities$owner_b,
    input_digest = input_digest,
    policy_digest = stage2_9_policy_digest()
  )
  directive <- c(payload, list(directive_digest = stage2_9_digest(payload)))
  stopifnot(identical(names(directive), STAGE2_9_DIRECTIVE_FIELDS))
  directive
}

validate_route_source_evaluation_directive <- function(
    evaluation_directive, scope_identity, technology, phase,
    owner_a_contexts, owner_b_contexts, route_observations,
    source_identity_records, evaluation_history, ordering_context) {
  expected <- tryCatch(
    derive_route_source_evaluation_directive(
      scope_identity, technology, phase, owner_a_contexts, owner_b_contexts,
      route_observations, source_identity_records, evaluation_history,
      ordering_context
    ),
    error = identity
  )
  if (inherits(expected, "error")) {
    return(list(valid = FALSE, reasons = conditionMessage(expected)))
  }
  valid <- identical(evaluation_directive, expected)
  list(
    valid = valid,
    reasons = if (valid) character() else
      "Evaluation directive is not identical to the canonical derivation."
  )
}

stage2_9_context_admissible_members <- function(context) {
  fact <- context$aggregate_consistency_fact
  if (!identical(fact$outcome, "accepted")) return(character())
  unique(unlist(fact$admissible_member_sets, use.names = FALSE))
}

stage2_9_source_contexts <- function(inputs, route) {
  contexts <- inputs$owner_b_contexts[vapply(
    inputs$owner_b_contexts,
    function(context) identical(context$route, route) &&
      context$scope_kind %in% c("candidate_set", "expression_unit"),
    logical(1)
  )]
  contexts
}

stage2_9_optional_key_value <- function(value, fallback = "") {
  if (!length(value) || all(is.na(value))) fallback else as.character(value[[1L]])
}

stage2_9_representative_key <- function(record) {
  paste(
    stage2_9_optional_key_value(record$source_url, ""),
    stage2_9_optional_key_value(
      record$archive_member_path,
      stage2_9_optional_key_value(record$candidate_identity, "")
    ),
    stage2_9_optional_key_value(record$source_sha256, ""),
    sep = "\034"
  )
}

stage2_9_select_sources <- function(inputs, route) {
  contexts <- stage2_9_source_contexts(inputs, route)
  if (!length(contexts)) return(stage2_9_empty_selected_sources())
  rows <- vector("list", length(contexts))
  for (index in seq_along(contexts)) {
    context <- contexts[[index]]
    admissible <- stage2_9_context_admissible_members(context)
    candidates <- inputs$source_identity_records[
      inputs$source_identity_records$selection_scope_id ==
        context$scope_identity &
        inputs$source_identity_records$member_identity %in% admissible,
      , drop = FALSE
    ]
    if (nrow(candidates) != length(admissible) ||
        !setequal(candidates$member_identity, admissible)) {
      stage2_9_abort(
        "Source identity records do not contain every admissible member exactly once."
      )
    }
    keys <- vapply(seq_len(nrow(candidates)), function(row_index) {
      stage2_9_representative_key(candidates[row_index, , drop = FALSE])
    }, character(1))
    chosen_index <- order(keys)[[1L]]
    chosen <- candidates[chosen_index, , drop = FALSE]
    source_type <- switch(
      route, `PR-01` = "series_matrix",
      `PR-02` = "ncbi_geo_uniform_counts",
      `PR-03` = "validated_supplementary_table"
    )
    source_name <- if (identical(route, "PR-02")) {
      "NCBI GEO uniformly computed RNA-seq counts"
    } else {
      chosen$candidate_identity[[1L]]
    }
    publication_label <- if (identical(route, "PR-01")) {
      "GEO Series Matrix"
    } else if (identical(route, "PR-02")) {
      "NCBI GEO uniformly computed RNA-seq counts"
    } else {
      source_name
    }
    rows[[index]] <- data.frame(
      selection_ordinal = as.integer(index),
      selection_scope_id = chosen$selection_scope_id,
      unit_id = chosen$unit_id,
      owner_b_binding_id = context$binding_id,
      member_identity = chosen$member_identity,
      source_type = source_type,
      source_name = source_name,
      source_url = chosen$source_url,
      archive_member_path = chosen$archive_member_path,
      source_sha256 = chosen$source_sha256,
      inventory_provenance = chosen$inventory_provenance,
      representative_key = keys[[chosen_index]],
      publication_source_label = publication_label,
      stringsAsFactors = FALSE
    )
  }
  selected <- do.call(rbind, rows)
  rownames(selected) <- NULL
  selected
}

stage2_9_route_priority <- function(technology) {
  if (identical(technology, "microarray")) "PR-01" else
    c("PR-02", "PR-03", "PR-01")
}

stage2_9_route_source_type <- function(route) {
  switch(
    route, `PR-01` = "series_matrix", `PR-02` = "ncbi_geo_uniform_counts",
    `PR-03` = "validated_supplementary_table"
  )
}

stage2_9_route_decisions <- function(inputs, selected_route,
                                     resolution_reason_codes) {
  routes <- stage2_9_route_priority(inputs$technology)
  rows <- lapply(seq_along(routes), function(index) {
    route <- routes[[index]]
    observation <- stage2_9_latest_observation(inputs, route)
    action <- if (identical(route, "PR-02")) "EVALUATE_PR02" else
      if (identical(route, "PR-03")) "EVALUATE_PR03" else NA_character_
    authorized <- identical(route, "PR-01") ||
      (!is.na(action) && stage2_9_has_action(inputs, action))
    evaluated <- !is.null(observation) &&
      observation$evidence_stage[[1L]] != "PROBE"
    available <- if (is.null(observation)) "unknown" else
      as.character(observation$evidence_outcome[[1L]])
    status <- if (identical(route, selected_route)) "selected" else if (
      identical(inputs$technology, "rnaseq") && identical(route, "PR-01")
    ) "forbidden" else if (!authorized) "not_attempted" else if (!evaluated) {
      "not_evaluated"
    } else "not_selected"
    reason_code <- if (!is.null(observation)) {
      as.character(observation$status_code[[1L]])
    } else if (identical(status, "forbidden")) {
      "RNASEQ_SERIES_MATRIX_FORBIDDEN"
    } else if (identical(status, "not_attempted")) {
      "NOT_ATTEMPTED_BY_OWNER_C"
    } else if (length(resolution_reason_codes)) {
      resolution_reason_codes[[1L]]
    } else ""
    reason <- if (!is.null(observation)) {
      as.character(observation$detail[[1L]])
    } else if (identical(status, "forbidden")) {
      "RNA-seq Series Matrix expression is forbidden; metadata remains supporting evidence only."
    } else ""
    data.frame(
      priority = as.integer(index), route = route,
      source_type = stage2_9_route_source_type(route),
      availability = available, evaluation_authorized = authorized,
      evaluated = evaluated, decision_status = status,
      selected = identical(route, selected_route), reason_code = reason_code,
      reason = reason, stringsAsFactors = FALSE
    )
  })
  result <- do.call(rbind, rows)
  rownames(result) <- NULL
  result
}

stage2_9_resolution <- function(inputs) {
  if (!nrow(inputs$evaluation_history) ||
      !identical(tail(inputs$evaluation_history$action, 1L), "FINALIZE")) {
    stage2_9_abort("Final resolution requires a validated FINALIZE directive.")
  }
  selected_route <- NA_character_
  reason_codes <- character()
  selected_sources <- stage2_9_empty_selected_sources()
  if (identical(inputs$technology, "microarray")) {
    if (stage2_9_pr01_selection_available(inputs)) {
      selected_sources <- stage2_9_select_sources(inputs, "PR-01")
    }
    if (nrow(selected_sources)) selected_route <- "PR-01"
  } else {
    pr02 <- stage2_9_latest_observation(inputs, "PR-02")
    if (!is.null(pr02) &&
        identical(pr02$evidence_outcome[[1L]], "accepted")) {
      selected_sources <- stage2_9_select_sources(inputs, "PR-02")
      if (nrow(selected_sources)) selected_route <- "PR-02"
    } else if (stage2_9_has_action(inputs, "EVALUATE_PR03")) {
      selected_sources <- stage2_9_select_sources(inputs, "PR-03")
      if (nrow(selected_sources)) selected_route <- "PR-03"
    }
    if (is.na(selected_route)) {
      reason_codes <- "NO_VALIDATED_EXPRESSION_SOURCE"
      if (!is.null(pr02) &&
          identical(pr02$status_code[[1L]], "EXTERNAL_ACCESS_FAILURE")) {
        reason_codes <- c(reason_codes, "PR02_BLOCKED_BY_UPSTREAM_EVIDENCE")
      }
      pr01 <- stage2_9_latest_observation(inputs, "PR-01")
      if (!is.null(pr01) || any(vapply(
        inputs$source_identity_records$member_identity,
        function(value) grepl("PR-01", value, fixed = TRUE), logical(1)
      ))) {
        reason_codes <- c(reason_codes, "RNASEQ_SERIES_MATRIX_FORBIDDEN")
      }
    }
  }
  outcome <- if (is.na(selected_route)) "blocked" else "selected"
  source_type <- if (is.na(selected_route)) NA_character_ else
    stage2_9_route_source_type(selected_route)
  publication_id <- if (is.na(selected_route)) NA_character_ else switch(
    selected_route, `PR-01` = "geo_series_matrix",
    `PR-02` = "ncbi_geo_uniform_counts",
    `PR-03` = "validated_author_source"
  )
  pr02 <- stage2_9_latest_observation(inputs, "PR-02")
  narrow <- !is.null(pr02) &&
    identical(pr02$evidence_outcome[[1L]], "rejected") &&
    identical(pr02$status_code[[1L]],
              "rejected_incomplete_authoritative_coverage")
  list(
    resolution_outcome = outcome,
    resolution_reason_codes = unique(reason_codes),
    selected_route = selected_route,
    selected_source_type = source_type,
    publication_source_id = publication_id,
    selected_sources = selected_sources,
    fallback = list(
      eligible = isTRUE(narrow),
      activated = isTRUE(narrow) && identical(selected_route, "PR-03"),
      basis_observation_id = if (isTRUE(narrow)) {
        pr02$observation_id[[1L]]
      } else NA_character_,
      basis_status_code = if (isTRUE(narrow)) {
        pr02$status_code[[1L]]
      } else NA_character_
    )
  )
}

derive_route_source_resolution_fact <- function(
    scope_identity, technology, phase, owner_a_contexts, owner_b_contexts,
    route_observations, source_identity_records, evaluation_history,
    ordering_context) {
  inputs <- stage2_9_input_bundle(
    scope_identity, technology, phase, owner_a_contexts, owner_b_contexts,
    route_observations, source_identity_records, evaluation_history,
    ordering_context
  )
  reasons <- stage2_9_validate_inputs(inputs)
  if (length(reasons)) stage2_9_abort(reasons)
  resolution <- stage2_9_resolution(inputs)
  identities <- stage2_9_owner_identities(inputs)
  upstream_bindings <- list(
    owner_a_fact_identities = identities$owner_a,
    owner_b_fact_identities = identities$owner_b,
    route_observations_digest = stage2_9_digest(route_observations),
    source_identity_records_digest = stage2_9_digest(source_identity_records),
    evaluation_history_digest = stage2_9_digest(evaluation_history),
    ordering_context_digest = stage2_9_digest(ordering_context)
  )
  input_digest <- stage2_9_digest(inputs)
  policy_digest <- stage2_9_policy_digest()
  route_decisions <- stage2_9_route_decisions(
    inputs, resolution$selected_route, resolution$resolution_reason_codes
  )
  decision_digest <- stage2_9_digest(list(
    outcome = resolution$resolution_outcome,
    reasons = resolution$resolution_reason_codes,
    selected_route = resolution$selected_route,
    selected_sources = resolution$selected_sources,
    fallback = resolution$fallback,
    route_decisions = route_decisions
  ))
  payload <- list(
    schema_id = "SOP_GEO_ROUTE_SOURCE_RESOLUTION_V1",
    policy_id = STAGE2_9_POLICY_ID,
    scope_identity = scope_identity,
    technology = technology,
    resolution_outcome = resolution$resolution_outcome,
    resolution_reason_codes = resolution$resolution_reason_codes,
    selected_route = resolution$selected_route,
    selected_source_type = resolution$selected_source_type,
    publication_source_id = resolution$publication_source_id,
    route_decisions = route_decisions,
    selected_sources = resolution$selected_sources,
    fallback = resolution$fallback,
    evaluation_history = evaluation_history,
    upstream_bindings = upstream_bindings
  )
  provenance_payload <- list(
    digest_encoding =
      "SHA-256(serialize(object,connection=NULL,ascii=FALSE,version=3))",
    input_digest = input_digest, policy_digest = policy_digest,
    decision_digest = decision_digest
  )
  provenance <- c(
    provenance_payload,
    list(fact_payload_digest = stage2_9_digest(payload))
  )
  fact <- c(payload, list(provenance = provenance))
  stopifnot(identical(names(fact), STAGE2_9_FACT_FIELDS))
  fact
}

validate_route_source_resolution_fact <- function(
    route_source_resolution_fact, scope_identity, technology, phase,
    owner_a_contexts, owner_b_contexts, route_observations,
    source_identity_records, evaluation_history, ordering_context) {
  expected <- tryCatch(
    derive_route_source_resolution_fact(
      scope_identity, technology, phase, owner_a_contexts, owner_b_contexts,
      route_observations, source_identity_records, evaluation_history,
      ordering_context
    ),
    error = identity
  )
  if (inherits(expected, "error")) {
    return(list(valid = FALSE, reasons = conditionMessage(expected)))
  }
  valid <- identical(route_source_resolution_fact, expected)
  list(
    valid = valid,
    reasons = if (valid) character() else
      "Route/source fact is not identical to the canonical derivation."
  )
}
