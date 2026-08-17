# SOP-GEO-001 immutable aggregate-consistency scientific owner.
#
# This module is sourced into an isolated environment. Only derive and validate
# are exported. Candidate-local assessment, acquisition, route/source policy,
# reporting and lifecycle translation remain outside this boundary.

STAGE2_8_AGGREGATE_FIELDS <- c(
  "schema_id", "scope_identity", "scope_kind", "route",
  "member_assessment_identities", "equivalence_groups",
  "admissible_member_sets", "outcome", "evidence_completeness", "reasons",
  "scientific_evidence", "reason_member_identities",
  "upstream_fact_identities", "provenance"
)

STAGE2_8_PROVENANCE_FIELDS <- c(
  "schema_id", "digest_encoding", "input_digest", "decision_digest",
  "fact_payload_digest"
)

stage2_8_digest <- function(object) {
  raw <- serialize(object, connection = NULL, ascii = FALSE, version = 3)
  paste0(openssl::sha256(raw))
}

stage2_8_invalid <- function(reasons) {
  reasons <- unique(as.character(reasons))
  structure(
    list(message = paste(reasons, collapse = " | "), call = NULL,
         reasons = reasons),
    class = c("sop_geo_aggregate_consistency_invalidity", "error", "condition")
  )
}

stage2_8_abort <- function(...) stop(stage2_8_invalid(c(...)))

stage2_8_scalar_identity <- function(value) {
  is.character(value) && length(value) == 1L && !is.na(value) && nzchar(value)
}

stage2_8_input_bundle <- function(
    scope_identity, scope_kind, route, member_assessments,
    aggregate_evidence) {
  list(
    scope_identity = scope_identity,
    scope_kind = scope_kind,
    route = route,
    member_assessments = member_assessments,
    aggregate_evidence = aggregate_evidence
  )
}

stage2_8_member_ids <- function(member_assessments) {
  if (!length(member_assessments)) return(character())
  sort(names(member_assessments), method = "radix")
}

stage2_8_validate_inputs <- function(inputs) {
  reasons <- character()
  if (!stage2_8_scalar_identity(inputs$scope_identity)) {
    reasons <- c(reasons, "Aggregate scope identity is invalid.")
  }
  if (!stage2_8_scalar_identity(inputs$scope_kind) ||
      !inputs$scope_kind %in% c("candidate_set", "expression_unit", "gse")) {
    reasons <- c(reasons, "Aggregate scope kind is invalid.")
  }
  if (!stage2_8_scalar_identity(inputs$route) ||
      !inputs$route %in% c("PR-01", "PR-02", "PR-03")) {
    reasons <- c(reasons, "Aggregate route is invalid.")
  }
  assessments <- inputs$member_assessments
  if (!is.list(assessments)) {
    reasons <- c(reasons, "Member assessments must be a list.")
  } else if (length(assessments)) {
    ids <- names(assessments)
    if (is.null(ids) || anyNA(ids) || any(!nzchar(ids)) || anyDuplicated(ids)) {
      reasons <- c(reasons, "Member assessments require unique identities.")
    }
    required <- c(
      "schema_id", "candidate_identity", "context_identity", "route", "outcome",
      "evidence_completeness", "reasons", "upstream_fact_identities",
      "route_source_evidence_identity", "scientific_evidence", "provenance"
    )
    malformed <- vapply(assessments, function(assessment) {
      !is.list(assessment) || !identical(names(assessment), required) ||
        !identical(
          assessment$schema_id, "SOP_GEO_CANDIDATE_LOCAL_ASSESSMENT_V1"
        ) || !identical(assessment$route, inputs$route)
    }, logical(1))
    if (any(malformed)) {
      reasons <- c(reasons, "A member is not an exact Owner A assessment fact.")
    }
  }
  evidence <- inputs$aggregate_evidence
  if (!is.list(evidence) || !stage2_8_scalar_identity(evidence$mode)) {
    reasons <- c(reasons, "Aggregate evidence mode is invalid.")
  } else {
    allowed <- list(
      `PR-01` = "platform_candidate_set",
      `PR-02` = "singleton_candidate_set",
      `PR-03` = c("supplementary_candidate_set", "multi_unit_gse")
    )
    if (!evidence$mode %in% allowed[[inputs$route]]) {
      reasons <- c(reasons, "Aggregate evidence mode does not match route.")
    }
    if (identical(evidence$mode, "multi_unit_gse") &&
        !identical(inputs$scope_kind, "gse")) {
      reasons <- c(reasons, "Multi-unit aggregate evidence requires GSE scope.")
    }
    if (identical(evidence$mode, "supplementary_candidate_set") &&
        !inputs$scope_kind %in% c("candidate_set", "expression_unit")) {
      reasons <- c(reasons, "Supplementary aggregate evidence requires set or unit scope.")
    }
  }
  unique(reasons)
}

stage2_8_upstream_identities <- function(inputs) {
  ids <- stage2_8_member_ids(inputs$member_assessments)
  assessment_digests <- stats::setNames(vapply(
    ids, function(id) stage2_8_digest(inputs$member_assessments[[id]]),
    character(1)
  ), ids)
  list(
    candidate_local_assessment_digests = assessment_digests,
    aggregate_evidence_digest = stage2_8_digest(inputs$aggregate_evidence)
  )
}

stage2_8_decision <- function(
    outcome, completeness, groups = list(), admissible = list(),
    reasons = character(), scientific_evidence = list(),
    reason_members = character()) {
  list(
    equivalence_groups = groups,
    admissible_member_sets = admissible,
    outcome = outcome,
    evidence_completeness = completeness,
    reasons = as.character(reasons),
    scientific_evidence = scientific_evidence,
    reason_member_identities = as.character(reason_members)
  )
}

stage2_8_platform_decision <- function(inputs) {
  ids <- stage2_8_member_ids(inputs$member_assessments)
  evidence <- inputs$aggregate_evidence
  records <- evidence$platform_records
  if (!length(ids)) {
    return(stage2_8_decision(
      "not_available", "incomplete", reasons =
        "No assessable GEO expression platform candidate is available."
    ))
  }
  if (!is.data.frame(records) ||
      !all(c("member_identity", "platform_id", "status") %in% names(records)) ||
      nrow(records) != length(ids) || anyDuplicated(records$member_identity) ||
      !setequal(as.character(records$member_identity), ids)) {
    stage2_8_abort("Platform aggregate evidence does not bind every member once.")
  }
  records <- records[match(ids, records$member_identity), , drop = FALSE]
  statuses <- as.character(records$status)
  assessment_outcomes <- vapply(
    ids, function(id) as.character(inputs$member_assessments[[id]]$outcome),
    character(1)
  )
  if (!identical(statuses, unname(assessment_outcomes))) {
    stage2_8_abort("Platform status does not match the carried Owner A fact.")
  }
  groups <- lapply(ids, identity)
  if (length(ids) == 1L) {
    return(stage2_8_decision(
      "accepted", "complete", groups, list(ids[[1L]]),
      scientific_evidence = list(admissibility_basis = "legacy_singleton")
    ))
  }
  eligible <- ids[statuses == "eligible_expression"]
  unresolved <- ids[statuses == "unresolved"]
  unsupported <- ids[statuses == "explicitly_unsupported_nonexpression"]
  if (length(eligible) == 1L && !length(unresolved) &&
      length(unsupported) == length(ids) - 1L) {
    return(stage2_8_decision(
      "accepted", "complete", groups, list(eligible[[1L]]),
      scientific_evidence = list(admissibility_basis = "eligible_expression")
    ))
  }
  authorities <- unique(toupper(trimws(as.character(
    evidence$authoritative_metadata_platforms
  ))))
  authorities <- authorities[!is.na(authorities) & nzchar(authorities)]
  platforms <- toupper(as.character(records$platform_id))
  matches <- ids[platforms %in% authorities]
  if (length(authorities) == 1L && length(matches) == 1L) {
    return(stage2_8_decision(
      "accepted", "complete", groups, list(matches[[1L]]),
      scientific_evidence = list(admissibility_basis = "metadata_only")
    ))
  }
  if (length(unsupported) == length(ids)) {
    return(stage2_8_decision(
      "explicitly_unsupported_nonexpression", "incomplete", groups,
      reasons =
        "All assessable GEO platform matrices are explicitly unsupported non-expression assays.",
      reason_members = ids
    ))
  }
  stage2_8_decision(
    "unresolved", "incomplete", groups,
    reasons =
      "Multiple GEO platform matrices remained unresolved after platform-specific assay screening.",
    reason_members = ids
  )
}

stage2_8_singleton_decision <- function(inputs) {
  ids <- stage2_8_member_ids(inputs$member_assessments)
  if (!length(ids)) {
    return(stage2_8_decision(
      "not_available", "incomplete",
      reasons = "No singleton candidate is available."
    ))
  }
  if (length(ids) != 1L) {
    stage2_8_abort("Singleton aggregate scope contains multiple members.")
  }
  if (identical(inputs$member_assessments[[ids]]$outcome, "accepted")) {
    return(stage2_8_decision(
      "accepted", "complete", list(ids), list(ids)
    ))
  }
  stage2_8_decision(
    "validation_failed", "incomplete", list(ids),
    reasons = "The candidate-local assessment is not accepted.",
    reason_members = ids
  )
}

stage2_8_matrix_equivalent <- function(left, right, left_signature,
                                       right_signature) {
  if (!is.matrix(left) || !is.matrix(right) ||
      is.null(rownames(left)) || is.null(rownames(right)) ||
      is.null(colnames(left)) || is.null(colnames(right)) ||
      !setequal(rownames(left), rownames(right)) ||
      !setequal(colnames(left), colnames(right)) ||
      !identical(as.character(left_signature), as.character(right_signature))) {
    return(FALSE)
  }
  features <- sort(rownames(left), method = "radix")
  samples <- sort(colnames(left), method = "radix")
  identical(
    unname(left[features, samples, drop = FALSE]),
    unname(right[features, samples, drop = FALSE])
  )
}

stage2_8_supplementary_decision <- function(inputs) {
  ids <- stage2_8_member_ids(inputs$member_assessments)
  if (!length(ids)) {
    discovered <- inputs$aggregate_evidence$candidate_identities
    if (is.null(discovered)) discovered <- character()
    discovered <- as.character(discovered)
    if (length(discovered)) {
      return(stage2_8_decision(
        "validation_failed", "incomplete",
        reasons = "No candidate-local assessment is accepted.",
        reason_members = sort(discovered, method = "radix")
      ))
    }
    return(stage2_8_decision(
      "not_available", "incomplete",
      reasons = "No supplementary candidate is available."
    ))
  }
  accepted <- ids[vapply(ids, function(id) {
    identical(inputs$member_assessments[[id]]$outcome, "accepted")
  }, logical(1))]
  if (!length(accepted)) {
    return(stage2_8_decision(
      "validation_failed", "incomplete", lapply(ids, identity),
      reasons = "No candidate-local assessment is accepted.",
      reason_members = ids
    ))
  }
  evidence <- inputs$aggregate_evidence
  matrices <- evidence$matrices
  signatures <- evidence$report_signatures
  if (!is.list(matrices) || !is.list(signatures) ||
      !all(accepted %in% names(matrices)) ||
      !all(accepted %in% names(signatures))) {
    stage2_8_abort("Supplementary aggregate evidence is incomplete.")
  }
  if (length(accepted) == 1L) {
    return(stage2_8_decision(
      "accepted", "complete", list(accepted), list(accepted)
    ))
  }
  reference <- accepted[[1L]]
  equivalent <- vapply(accepted[-1L], function(id) {
    stage2_8_matrix_equivalent(
      matrices[[reference]], matrices[[id]],
      signatures[[reference]], signatures[[id]]
    )
  }, logical(1))
  if (length(equivalent) && all(equivalent)) {
    return(stage2_8_decision(
      "accepted", "complete", list(accepted), list(accepted)
    ))
  }
  stage2_8_decision(
    "ambiguous", "incomplete", lapply(accepted, identity),
    reasons = "Multiple validated candidates are scientifically non-equivalent.",
    reason_members = accepted
  )
}

stage2_8_multi_unit_decision <- function(inputs) {
  ids <- stage2_8_member_ids(inputs$member_assessments)
  evidence <- inputs$aggregate_evidence
  units <- evidence$unit_member_identities
  scale_ids <- evidence$unit_scale_ids
  if (!is.list(units) || !length(units) || is.null(names(units)) ||
      anyDuplicated(names(units)) || !is.character(scale_ids) ||
      is.null(names(scale_ids)) || !setequal(names(scale_ids), names(units))) {
    stage2_8_abort("Multi-unit structural evidence is malformed.")
  }
  groups <- lapply(units, function(members) sort(as.character(members), method = "radix"))
  unit_members <- unlist(groups, use.names = FALSE)
  if (!setequal(unit_members, ids) || anyDuplicated(unit_members)) {
    stage2_8_abort("Multi-unit membership does not bind every assessment once.")
  }
  accepted <- vapply(ids, function(id) {
    identical(inputs$member_assessments[[id]]$outcome, "accepted")
  }, logical(1))
  if (!all(accepted)) {
    return(stage2_8_decision(
      "validation_failed", "incomplete", unname(groups),
      reasons = "At least one expression unit lacks an accepted candidate-local assessment.",
      reason_members = ids[!accepted]
    ))
  }
  scale_ids <- scale_ids[names(units)]
  if (anyNA(scale_ids) || any(!nzchar(scale_ids)) ||
      length(unique(unname(scale_ids))) != 1L) {
    return(stage2_8_decision(
      "scale_unresolved", "incomplete", unname(groups),
      reasons = paste0(
        "All sources participating in the GSE-wide identity projection must ",
        "have one independently validated scale."
      ),
      reason_members = ids
    ))
  }
  roster <- as.character(evidence$authoritative_roster)
  unit_rosters <- evidence$unit_rosters
  mapping <- evidence$global_mapping
  if (!is.list(unit_rosters) || !setequal(names(unit_rosters), names(units)) ||
      !is.data.frame(mapping) ||
      !all(c("gsm", "identity_method") %in% names(mapping)) ||
      nrow(mapping) != length(roster) || anyNA(mapping$gsm) ||
      anyDuplicated(mapping$gsm) || !setequal(as.character(mapping$gsm), roster) ||
      !all(mapping$identity_method ==
        "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION")) {
    return(stage2_8_decision(
      "CANONICAL_GSM_BIJECTION_UNRESOLVED", "incomplete", unname(groups),
      reasons = paste0(
        "Selected per-unit sources do not establish one GSE-wide exact ",
        "boundary-affix bijection over the full in-scope roster."
      ),
      reason_members = ids
    ))
  }
  local <- evidence$local_mapping_gsm
  if (!is.list(local) || !setequal(names(local), names(units))) {
    stage2_8_abort("Per-unit mapping evidence is malformed.")
  }
  conflicting_units <- names(units)[vapply(names(units), function(unit) {
    unit_roster <- as.character(unit_rosters[[unit]])
    projection <- as.character(mapping$gsm[mapping$gsm %in% unit_roster])
    local_gsm <- as.character(local[[unit]])
    !identical(projection, local_gsm) || !setequal(projection, unit_roster)
  }, logical(1))]
  if (length(conflicting_units)) {
    return(stage2_8_decision(
      "CONFLICTING_CANONICAL_GSM_BIJECTIONS", "incomplete", unname(groups),
      reasons = paste0(
        "A per-unit identity result conflicts with the selected GSE-wide ",
        "boundary-affix bijection."
      ),
      reason_members = unlist(groups[conflicting_units], use.names = FALSE)
    ))
  }
  stage2_8_decision(
    "accepted", "complete", unname(groups), list(ids)
  )
}

stage2_8_decide <- function(inputs) {
  switch(
    inputs$aggregate_evidence$mode,
    platform_candidate_set = stage2_8_platform_decision(inputs),
    singleton_candidate_set = stage2_8_singleton_decision(inputs),
    supplementary_candidate_set = stage2_8_supplementary_decision(inputs),
    multi_unit_gse = stage2_8_multi_unit_decision(inputs),
    stage2_8_abort("Unknown aggregate-consistency evidence mode.")
  )
}

stage2_8_fact_payload <- function(fact) {
  fact[setdiff(STAGE2_8_AGGREGATE_FIELDS, "provenance")]
}

derive_aggregate_consistency_fact <- function(
    scope_identity, scope_kind, route, member_assessments,
    aggregate_evidence) {
  inputs <- stage2_8_input_bundle(
    scope_identity, scope_kind, route, member_assessments,
    aggregate_evidence
  )
  input_digest <- stage2_8_digest(inputs)
  reasons <- stage2_8_validate_inputs(inputs)
  if (length(reasons)) stop(stage2_8_invalid(reasons))
  decision <- stage2_8_decide(inputs)
  fact <- list(
    schema_id = "SOP_GEO_AGGREGATE_CONSISTENCY_V1",
    scope_identity = scope_identity,
    scope_kind = scope_kind,
    route = route,
    member_assessment_identities = stage2_8_member_ids(member_assessments),
    equivalence_groups = decision$equivalence_groups,
    admissible_member_sets = decision$admissible_member_sets,
    outcome = decision$outcome,
    evidence_completeness = decision$evidence_completeness,
    reasons = decision$reasons,
    scientific_evidence = decision$scientific_evidence,
    reason_member_identities = decision$reason_member_identities,
    upstream_fact_identities = stage2_8_upstream_identities(inputs),
    provenance = NULL
  )
  stopifnot(identical(names(fact), STAGE2_8_AGGREGATE_FIELDS))
  fact$provenance <- list(
    schema_id = "SOP_GEO_AGGREGATE_CONSISTENCY_PROVENANCE_V1",
    digest_encoding =
      "SHA-256(serialize(object,connection=NULL,ascii=FALSE,version=3))",
    input_digest = input_digest,
    decision_digest = stage2_8_digest(decision),
    fact_payload_digest = stage2_8_digest(stage2_8_fact_payload(fact))
  )
  stopifnot(identical(names(fact$provenance), STAGE2_8_PROVENANCE_FIELDS))
  if (!identical(input_digest, stage2_8_digest(inputs))) {
    stage2_8_abort("Aggregate-consistency construction mutated an input.")
  }
  fact
}

validate_aggregate_consistency_fact <- function(
    aggregate_consistency_fact, scope_identity, scope_kind, route,
    member_assessments, aggregate_evidence) {
  if (!is.list(aggregate_consistency_fact) ||
      !identical(names(aggregate_consistency_fact), STAGE2_8_AGGREGATE_FIELDS)) {
    return(list(
      valid = FALSE,
      reasons = "Aggregate-consistency schema or field order is invalid."
    ))
  }
  expected <- tryCatch(
    derive_aggregate_consistency_fact(
      scope_identity, scope_kind, route, member_assessments,
      aggregate_evidence
    ),
    error = identity
  )
  reasons <- character()
  if (inherits(expected, "error")) {
    reasons <- conditionMessage(expected)
  } else if (!identical(aggregate_consistency_fact, expected)) {
    reasons <- "Aggregate-consistency fact does not match its upstream facts."
  }
  list(valid = !length(reasons), reasons = as.character(reasons))
}
