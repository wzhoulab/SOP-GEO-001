# SOP-GEO-001 terminal condition/status/reason/action contract.
# Loaded only by the verified formal R entrypoint; this file has no dispatch.

condition_call_details <- function(error) {
  unknown <- list(
    known = FALSE, function_name = NA_character_,
    namespace = NA_character_, call_text = NA_character_,
    call_type = NA_character_
  )
  scalar_token <- function(value) {
    if (is.symbol(value)) {
      value <- as.character(value)
    }
    if (is.character(value) && length(value) == 1L &&
        !is.na(value) && nzchar(value)) {
      return(value)
    }
    NA_character_
  }
  tryCatch({
    if (!inherits(error, "condition")) return(unknown)
    raw_call <- tryCatch(conditionCall(error), error = function(e) NULL)
    if (is.null(raw_call)) return(unknown)
    details <- unknown
    details$call_type <- typeof(raw_call)
    details$call_text <- tryCatch(
      paste(deparse(raw_call), collapse = " "),
      error = function(e) NA_character_
    )
    if (is.symbol(raw_call)) {
      details$function_name <- scalar_token(raw_call)
      details$known <- !is.na(details$function_name)
      return(details)
    }
    if (!is.call(raw_call) || length(raw_call) < 1L) return(details)
    head <- raw_call[[1L]]
    if (is.symbol(head)) {
      details$function_name <- scalar_token(head)
      details$known <- !is.na(details$function_name)
      return(details)
    }
    if (!is.call(head) || length(head) < 3L) return(details)
    operator <- scalar_token(head[[1L]])
    if (!identical(operator, "::") && !identical(operator, ":::")) {
      return(details)
    }
    namespace <- scalar_token(head[[2L]])
    function_name <- scalar_token(head[[3L]])
    if (is.na(namespace) || is.na(function_name)) return(details)
    details$namespace <- namespace
    details$function_name <- function_name
    details$known <- TRUE
    details
  }, error = function(e) unknown)
}

condition_diagnostic_fields <- function(error) {
  unknown <- list(
    condition_class = "unknown", condition_call = "unknown",
    condition_message = "unknown condition"
  )
  tryCatch({
    if (!inherits(error, "condition")) return(unknown)
    classes <- as.character(class(error))
    classes <- classes[!is.na(classes) & nzchar(classes)]
    details <- condition_call_details(error)
    call_text <- details$call_text
    if (!is.character(call_text) || length(call_text) != 1L ||
        is.na(call_text) || !nzchar(call_text)) {
      call_text <- "unknown"
    }
    message <- tryCatch(
      conditionMessage(error), error = function(e) "unknown condition"
    )
    if (!is.character(message) || length(message) != 1L ||
        is.na(message) || !nzchar(message)) {
      message <- "unknown condition"
    }
    list(
      condition_class = if (length(classes)) {
        paste(classes, collapse = "/")
      } else {
        "unknown"
      },
      condition_call = call_text,
      condition_message = message
    )
  }, error = function(e) unknown)
}

is_dependency_failure_condition <- function(error, .depth = 0L) {
  tryCatch({
    if (!inherits(error, "condition") || length(.depth) != 1L ||
        is.na(.depth) || .depth > 8L) {
      return(FALSE)
    }
    if (inherits(error, c(
      "sop_geo_dependency_failure", "packageNotFoundError",
      "namespaceNotFoundError"
    ))) {
      return(TRUE)
    }
    details <- condition_call_details(error)
    dependency_functions <- c(
      "loadNamespace", "requireNamespace", "library"
    )
    direct <- isTRUE(details$known) &&
      is.character(details$function_name) &&
      length(details$function_name) == 1L &&
      !is.na(details$function_name) &&
      details$function_name %in% dependency_functions
    if (isTRUE(direct)) return(TRUE)
    parent <- tryCatch(error$parent, error = function(e) NULL)
    if (inherits(parent, "condition") && !identical(parent, error)) {
      return(isTRUE(is_dependency_failure_condition(parent, .depth + 1L)))
    }
    FALSE
  }, error = function(e) FALSE)
}

new_stage1_review_condition <- function(reason_code, ..., provenance_reason = NA_character_) {
  reason_code <- as.character(reason_code)
  if (length(reason_code) != 1L || is.na(reason_code) ||
      !grepl("^[A-Z][A-Z0-9_]+$", reason_code)) {
    stop("Stage 1 scientific reason code is invalid.")
  }
  structure(
    list(
      message = paste0(..., collapse = ""), call = NULL,
      reason_code = reason_code,
      provenance_reason = as.character(provenance_reason)[[1L]],
      source_owner = "OTHER_SCIENTIFIC_OWNER",
      source_module = "stage1_scientific_workflow",
      orchestration_must_stop = TRUE
    ),
    class = c(
      "sop_geo_stage1_scientific_review", "sop_geo_scientific_review_stop",
      "error", "condition"
    )
  )
}

stage1_stop_review <- function(reason_code, ..., provenance_reason = NA_character_) {
  stop(new_stage1_review_condition(
    reason_code, ..., provenance_reason = provenance_reason
  ))
}

derive_overall_qc_status <- function(run_status, qc_status) {
  run_status <- as.character(run_status)
  if (length(run_status) != 1L) {
    stop("Machine record requires one run status value.")
  }
  if (is.na(run_status)) {
    stop("Machine record requires a non-missing run status value.")
  }
  run_status <- trimws(gsub("[\t\r\n]+", " ", enc2utf8(run_status)))
  if (!nzchar(run_status)) {
    stop("Machine record requires a non-empty run status value.")
  }
  qc_status <- as.character(qc_status)
  if (identical(run_status, "FAILED") || any(qc_status == "FAIL")) {
    return("FAIL")
  }
  if (any(qc_status == "REVIEW_REQUIRED")) return("REVIEW_REQUIRED")
  if (any(qc_status == "PASS_WITH_NOTE")) return("PASS_WITH_NOTE")
  applicable <- qc_status[!qc_status %in% c(
    "NOT_APPLICABLE", "NOT_EVALUATED"
  )]
  if (length(applicable) && all(applicable == "PASS") &&
      !any(qc_status == "NOT_EVALUATED")) {
    return("PASS")
  }
  "NOT_COMPLETED"
}

new_scientific_review_condition <- function(...) {
  structure(
    list(message = paste0(..., collapse = ""), call = NULL),
    class = c("sop_geo_scientific_review_stop", "error", "condition")
  )
}

pipeline_failure_classification <- function() {
  list(
    run_status = "FAILED", failure_stage = "PIPELINE_EXECUTION",
    failure_reason_code = "PIPELINE_ERROR",
    action_required_code = "CONTACT_MAINTAINER",
    note = paste0(
      "The run failed during pipeline execution. Review the run log and ",
      "contact the SOP maintainer."
    )
  )
}

classify_failure_record <- function(reason, requested_status = NULL,
                                    error = NULL) {
  reason <- as.character(reason)
  if (length(reason) != 1L) {
    stop("Machine record requires one failure reason value.")
  }
  if (is.na(reason)) {
    stop("Machine record requires a non-missing failure reason value.")
  }
  reason <- trimws(gsub("[\t\r\n]+", " ", enc2utf8(reason)))
  if (!nzchar(reason)) {
    stop("Machine record requires a non-empty failure reason value.")
  }
  requested_status <- if (is.null(requested_status)) {
    NA_character_
  } else {
    requested_status <- as.character(requested_status)
    if (length(requested_status) != 1L) {
      stop("Machine record requires one requested failure status value.")
    }
    if (is.na(requested_status)) {
      stop("Machine record requires a non-missing requested failure status value.")
    }
    requested_status <- trimws(gsub(
      "[\t\r\n]+", " ", enc2utf8(requested_status)
    ))
    if (!nzchar(requested_status)) {
      stop("Machine record requires a non-empty requested failure status value.")
    }
    requested_status
  }
  dependency_condition <- !is.null(error) &&
    is_dependency_failure_condition(error)
  review <- !dependency_condition && (
    inherits(error, "sop_geo_scientific_review_stop") ||
      identical(requested_status, "STOPPED_FOR_REVIEW")
  )
  external_condition <- !is.null(error) && inherits(
    error,
    c(
      "sop_geo_external_access_failure", "sop_geo_resource_absent",
      "httr2_failure", "curl_error"
    )
  )
  external <- !dependency_condition && (external_condition || grepl(
    paste(
      c(
        "could not resolve host", "timed? out", "connection",
        "cannot open.*url", "failed to download", "external access",
        "http[^[:alnum:]]*[45][0-9][0-9]", "network"
      ),
      collapse = "|"
    ),
    reason, ignore.case = TRUE
  ))
  environment <- dependency_condition || grepl(
    paste(
      c(
        "package.*unavailable", "package.*install", "namespace",
        "dependency", "library.*not found", "api.*unavailable"
      ),
      collapse = "|"
    ),
    reason, ignore.case = TRUE
  )
  output_validation <- grepl(
    paste(
      c(
        "canonical .*invalid", "required canonical", "artifact .*validation",
        "required output", "readme .*does not match",
        "serialization is not deterministic"
      ),
      collapse = "|"
    ),
    reason, ignore.case = TRUE
  )
  if (review) {
    return(list(
      run_status = "STOPPED_FOR_REVIEW",
      failure_stage = "SCIENTIFIC_REVIEW",
      failure_reason_code = "SCIENTIFIC_REVIEW_REQUIRED",
      action_required_code = "MANUAL_SCIENTIFIC_REVIEW",
      note = paste0(
        "The run stopped at an existing scientific-review boundary. ",
        "Review the detailed reports and run log."
      )
    ))
  }
  if (external) {
    return(list(
      run_status = "FAILED", failure_stage = "EXTERNAL_ACCESS",
      failure_reason_code = "EXTERNAL_ACCESS_FAILURE",
      action_required_code = "RERUN_AFTER_EXTERNAL_ACCESS_RECOVERY",
      note = paste0(
        "The run failed because required external access was unavailable. ",
        "Review the run log and rerun after access recovers."
      )
    ))
  }
  if (environment) {
    return(list(
      run_status = "FAILED", failure_stage = "ENVIRONMENT_SETUP",
      failure_reason_code = "ENVIRONMENT_FAILURE",
      action_required_code = "RERUN_AFTER_ENVIRONMENT_FIX",
      note = paste0(
        "The run failed during environment setup. Review package and session ",
        "records, correct the environment and rerun."
      )
    ))
  }
  if (output_validation) {
    return(list(
      run_status = "FAILED", failure_stage = "OUTPUT_VALIDATION",
      failure_reason_code = "REQUIRED_OUTPUT_VALIDATION_FAILED",
      action_required_code = "CONTACT_MAINTAINER",
      note = paste0(
        "The run failed final required-output validation. Review the retained ",
        "records and contact the SOP maintainer."
      )
    ))
  }
  pipeline_failure_classification()
}

classify_failure_record_safely <- function(
    reason, requested_status = NULL, error = NULL,
    classifier_fn = classify_failure_record) {
  if (!is.function(classifier_fn)) {
    classifier_error <- simpleError("Failure classifier is not callable.")
    return(list(
      classification = pipeline_failure_classification(),
      original_error = error, classifier_error = classifier_error
    ))
  }
  result <- tryCatch(
    classifier_fn(
      reason, requested_status = requested_status, error = error
    ),
    error = identity
  )
  if (inherits(result, "condition")) {
    return(list(
      classification = pipeline_failure_classification(),
      original_error = error, classifier_error = result
    ))
  }
  list(
    classification = result,
    original_error = error, classifier_error = NULL
  )
}

action_required_text <- function(code) {
  code <- as.character(code)
  if (length(code) != 1L) {
    stop("Machine record requires one action-required code value.")
  }
  if (is.na(code)) {
    stop("Machine record requires a non-missing action-required code value.")
  }
  code <- trimws(gsub("[\t\r\n]+", " ", enc2utf8(code)))
  if (!nzchar(code)) {
    stop("Machine record requires a non-empty action-required code value.")
  }
  switch(
    code,
    NONE = "None",
    REVIEW_NOTES = "Review notes below",
    RERUN_AFTER_ENVIRONMENT_FIX =
      "Correct the recorded environment problem and rerun.",
    RERUN_AFTER_EXTERNAL_ACCESS_RECOVERY =
      "Rerun after required external access has recovered.",
    MANUAL_SCIENTIFIC_REVIEW =
      "Complete the requested scientific review before rerunning.",
    CONTACT_MAINTAINER =
      "Review the retained evidence and contact the SOP maintainer.",
    stop("Unknown action-required code.")
  )
}

# Owner D orchestration helpers. These helpers are mechanics/representation
# adapters only: all status, transition, precedence, action, message, exit and
# publication decisions are returned by the pure lifecycle owner.
owner_d_digest <- function(object) {
  paste0(openssl::sha256(serialize(
    object, connection = NULL, ascii = FALSE, version = 3
  )))
}

owner_d_empty_reason_evidence <- function() {
  data.frame(
    sequence = integer(), reason_id = character(), source_owner = character(),
    source_module = character(), scope_identity = character(),
    reason_code = character(), reason_text = character(),
    provenance_reason_code = character(), orchestration_must_stop = logical(),
    upstream_fact_binding_id = character(), evidence_digest = character(),
    stringsAsFactors = FALSE
  )
}

owner_d_empty_operational_evidence <- function() {
  data.frame(
    sequence = integer(), evidence_id = character(), event_kind = character(),
    source_stage = character(), outcome = character(),
    condition_classes = character(), condition_call = character(),
    message = character(), evidence_digest = character(),
    stringsAsFactors = FALSE
  )
}

owner_d_empty_qc_evidence <- function() {
  result <- data.frame(
    check_ordinal = integer(), check_id = character(), category = character(),
    observation_code = character(), observed_value = character(),
    modifier_count = integer(), evidence_binding_id = character(),
    evidence_role = character(), evidence_digest = character(),
    stringsAsFactors = FALSE
  )
  result$modifier_codes <- I(vector("list", 0L))
  result[, c(
    "check_ordinal", "check_id", "category", "observation_code",
    "observed_value", "modifier_codes", "modifier_count",
    "evidence_binding_id", "evidence_role", "evidence_digest"
  ), drop = FALSE]
}

owner_d_empty_action_observations <- function() {
  data.frame(
    sequence = integer(), observation_id = character(),
    directive_digest = character(), action = character(), outcome = character(),
    record_projection_digest = character(), record_set_state = character(),
    records_written_count = integer(), location_state = character(),
    archive_state = character(), error_condition_classes = character(),
    error_message = character(), adapter_locator = character(),
    observation_digest = character(), stringsAsFactors = FALSE
  )
}

owner_d_empty_protocol_history <- function() {
  data.frame(
    sequence = integer(), state_before = character(), action = character(),
    directive_digest = character(), terminal_projection_digest = character(),
    observation_id = character(), observation_digest = character(),
    state_after = character(), stringsAsFactors = FALSE
  )
}

owner_d_scientific_bindings <- function(owner_a = NULL, owner_b = NULL,
                                        owner_c = NULL) {
  bind_many <- function(facts, prefix, kind) {
    if (is.null(facts)) return(list())
    if (!is.list(facts) || !is.null(facts$schema_id)) facts <- list(facts)
    facts <- facts[vapply(facts, is.list, logical(1))]
    if (!length(facts)) return(list())
    ids <- paste0(prefix, seq_along(facts))
    result <- stats::setNames(lapply(seq_along(facts), function(index) {
      fact <- facts[[index]]
      if (identical(kind, "A")) {
        list(binding_id = ids[[index]], fact = fact,
             fact_digest = owner_d_digest(fact))
      } else {
        list(binding_id = ids[[index]], fact = fact,
             member_owner_a_binding_ids = character(),
             fact_digest = owner_d_digest(fact))
      }
    }), ids)
    result
  }
  a <- bind_many(owner_a, "OWNER_A_", "A")
  b <- bind_many(owner_b, "OWNER_B_", "B")
  c <- if (is.list(owner_c) && !is.null(owner_c$schema_id)) list(
    binding_id = "OWNER_C_1", fact = owner_c,
    owner_a_binding_ids = names(a), owner_b_binding_ids = names(b),
    fact_digest = owner_d_digest(owner_c)
  ) else NULL
  list(owner_a = a, owner_b = b, owner_c = c)
}

owner_d_qc_evidence_from_compatibility <- function(qc_summary) {
  if (!is.data.frame(qc_summary) || !nrow(qc_summary)) {
    return(owner_d_empty_qc_evidence())
  }
  code_for <- function(check_id, status) {
    if (identical(check_id, "RUN_COMPLETION")) return("WORKFLOW_COMPLETED")
    if (identical(check_id, "TECHNOLOGY_CLASSIFICATION")) {
      return("TECHNOLOGY_CLASSIFIED")
    }
    if (identical(check_id, "SOURCE_SELECTION")) {
      return(if (identical(status, "PASS_WITH_NOTE")) {
        "NARROW_FALLBACK_ACTIVATED"
      } else "SOURCE_SELECTED")
    }
    if (identical(check_id, "EXPRESSION_SCALE_CLASSIFICATION")) {
      return("SCALE_CLASSIFIED")
    }
    if (identical(check_id, "SAMPLE_MAPPING")) {
      return("SAMPLE_MAPPING_VALIDATED")
    }
    if (identical(check_id, "ANNOTATION_REFERENCE")) {
      return(switch(
        status, REVIEW_REQUIRED = "ANNOTATION_REFERENCE_MISSING_REQUIRED",
        NOT_APPLICABLE = "ANNOTATION_REFERENCE_NOT_APPLICABLE",
        PASS_WITH_NOTE = "ANNOTATION_EXCLUDED_FEATURES",
        "ANNOTATION_REFERENCE_AVAILABLE"
      ))
    }
    if (identical(check_id, "GENE_LEVEL_OUTPUT")) {
      return(switch(
        status,
        REVIEW_REQUIRED = "GENE_LEVEL_NOT_GENERATED_MISSING_REFERENCE",
        NOT_APPLICABLE = "GENE_LEVEL_NOT_APPLICABLE",
        PASS_WITH_NOTE = "GENE_LEVEL_DUPLICATE_GROUPS",
        "GENE_LEVEL_GENERATED"
      ))
    }
    "REQUIRED_OUTPUT_SET_PRESENT"
  }
  result <- data.frame(
    check_ordinal = as.integer(seq_len(nrow(qc_summary))),
    check_id = as.character(qc_summary$check_id),
    category = as.character(qc_summary$category),
    observation_code = vapply(
      seq_len(nrow(qc_summary)), function(index) {
        code_for(qc_summary$check_id[[index]], qc_summary$status[[index]])
      }, character(1)
    ),
    observed_value = as.character(qc_summary$observed_value),
    modifier_count = integer(nrow(qc_summary)),
    evidence_binding_id = paste0("QC_EVIDENCE_", seq_len(nrow(qc_summary))),
    evidence_role = rep("scientific_or_operational_observation", nrow(qc_summary)),
    stringsAsFactors = FALSE
  )
  result$modifier_codes <- I(replicate(
    nrow(result), character(), simplify = FALSE
  ))
  result <- result[, c(
    "check_ordinal", "check_id", "category", "observation_code",
    "observed_value", "modifier_codes", "modifier_count",
    "evidence_binding_id", "evidence_role"
  ), drop = FALSE]
  result$evidence_digest <- vapply(seq_len(nrow(result)), function(index) {
    owner_d_digest(as.list(result[index, , drop = FALSE]))
  }, character(1))
  result
}

start_owner_d_success_session <- function(
    failure_context, qc_summary, owner_a = NULL, owner_b = NULL,
    owner_c = NULL) {
  context <- owner_d_execution_context(failure_context)
  session <- new_owner_d_session(
    paste0(context$accession, ":", context$run_id), context,
    owner_d_scientific_bindings(owner_a, owner_b, owner_c),
    qc_evidence = owner_d_qc_evidence_from_compatibility(qc_summary)
  )
  if (!identical(session$directive$action, "MATERIALIZE_SUCCESS_RECORDS")) {
    stop("Owner D did not authorize success-record materialization.")
  }
  failure_context$owner_d_session <- session
  session
}

owner_d_reason_evidence_from_condition <- function(error, scope_identity) {
  if (!inherits(error, "sop_geo_scientific_review_stop")) {
    return(owner_d_empty_reason_evidence())
  }
  reason_code <- if (!is.null(error$reason_code)) {
    as.character(error$reason_code)[[1L]]
  } else {
    "SCIENTIFIC_REVIEW_REQUIRED"
  }
  row <- data.frame(
    sequence = 1L, reason_id = paste0("REASON_", reason_code),
    source_owner = if (!is.null(error$source_owner)) {
      as.character(error$source_owner)[[1L]]
    } else "OTHER_SCIENTIFIC_OWNER",
    source_module = if (!is.null(error$source_module)) {
      as.character(error$source_module)[[1L]]
    } else "stage1_scientific_workflow",
    scope_identity = scope_identity, reason_code = reason_code,
    reason_text = gsub("[\t\r\n]+", " ", conditionMessage(error)),
    provenance_reason_code = if (!is.null(error$provenance_reason)) {
      as.character(error$provenance_reason)[[1L]]
    } else NA_character_,
    orchestration_must_stop = TRUE,
    upstream_fact_binding_id = NA_character_, stringsAsFactors = FALSE
  )
  row$evidence_digest <- owner_d_digest(as.list(row[1L, , drop = FALSE]))
  row
}

owner_d_operational_evidence <- function(error = NULL, source_stage = "PIPELINE_EXECUTION") {
  if (is.null(error)) return(owner_d_empty_operational_evidence())
  details <- condition_diagnostic_fields(error)
  row <- data.frame(
    sequence = 1L, evidence_id = "OPERATION_1", event_kind = "CONDITION",
    source_stage = source_stage, outcome = "error",
    condition_classes = details$condition_class,
    condition_call = details$condition_call,
    message = gsub("[\t\r\n]+", " ", details$condition_message),
    stringsAsFactors = FALSE
  )
  row$evidence_digest <- owner_d_digest(as.list(row[1L, , drop = FALSE]))
  row
}

owner_d_append_operational_failure <- function(evidence, observation) {
  if (!identical(observation$outcome[[1L]], "failed")) return(evidence)
  row <- data.frame(
    sequence = as.integer(nrow(evidence) + 1L),
    evidence_id = paste0("OPERATION_", nrow(evidence) + 1L),
    event_kind = "CONDITION", source_stage = observation$action[[1L]],
    outcome = "error",
    condition_classes = observation$error_condition_classes[[1L]],
    condition_call = NA_character_, message = observation$error_message[[1L]],
    stringsAsFactors = FALSE
  )
  row$evidence_digest <- owner_d_digest(as.list(row[1L, , drop = FALSE]))
  rbind(evidence, row)
}

new_owner_d_session <- function(
    scope_identity, execution_context, scientific_bindings,
    scientific_reason_evidence = owner_d_empty_reason_evidence(),
    operational_evidence = owner_d_empty_operational_evidence(),
    qc_evidence = owner_d_empty_qc_evidence()) {
  session <- new.env(parent = emptyenv())
  session$scope_identity <- scope_identity
  session$execution_context <- execution_context
  session$scientific_bindings <- scientific_bindings
  session$scientific_reason_evidence <- scientific_reason_evidence
  session$operational_evidence <- operational_evidence
  session$qc_evidence <- qc_evidence
  session$action_observations <- owner_d_empty_action_observations()
  session$protocol_history <- owner_d_empty_protocol_history()
  session$directive <- NULL
  session$previous_directive <- NULL
  session$fact <- NULL
  owner_d_issue_directive(session)
  session
}

owner_d_issue_directive <- function(session) {
  prior <- session$directive
  directive <- derive_lifecycle_terminal_directive(
    session$scope_identity, session$execution_context,
    session$scientific_bindings, session$scientific_reason_evidence,
    session$operational_evidence, session$qc_evidence,
    session$action_observations, session$protocol_history, prior
  )
  validation <- validate_lifecycle_terminal_directive(
    directive, session$scope_identity, session$execution_context,
    session$scientific_bindings, session$scientific_reason_evidence,
    session$operational_evidence, session$qc_evidence,
    session$action_observations, session$protocol_history, prior
  )
  if (!isTRUE(validation$valid)) stop("Owner D directive validation failed.")
  session$previous_directive <- prior
  session$directive <- directive
  session$protocol_history <- directive$protocol_history
  invisible(directive)
}

owner_d_observe <- function(
    session, outcome, record_set_state = "NOT_APPLICABLE",
    records_written_count = NA_integer_, location_state = "NOT_APPLICABLE",
    archive_state = "NOT_APPLICABLE", error_condition_classes = NA_character_,
    error_message = NA_character_, adapter_locator = NA_character_) {
  directive <- session$directive
  if (is.null(directive) || identical(directive$action, "FINALIZE")) {
    stop("Owner D observation requires one non-final directive.")
  }
  row <- data.frame(
    sequence = as.integer(nrow(session$action_observations) + 1L),
    observation_id = paste0("ACTION_", nrow(session$action_observations) + 1L),
    directive_digest = directive$directive_digest, action = directive$action,
    outcome = outcome,
    record_projection_digest = directive$terminal_projection_digest,
    record_set_state = record_set_state,
    records_written_count = as.integer(records_written_count),
    location_state = location_state, archive_state = archive_state,
    error_condition_classes = error_condition_classes,
    error_message = error_message, adapter_locator = adapter_locator,
    stringsAsFactors = FALSE
  )
  row$observation_digest <- owner_d_digest(as.list(row[1L, , drop = FALSE]))
  session$action_observations <- rbind(session$action_observations, row)
  session$operational_evidence <- owner_d_append_operational_failure(
    session$operational_evidence, row
  )
  owner_d_issue_directive(session)
}

owner_d_finalize <- function(session) {
  if (!identical(session$directive$action, "FINALIZE")) {
    stop("Owner D session is not authorized to finalize.")
  }
  fact <- derive_lifecycle_terminal_fact(
    session$directive, session$scope_identity, session$execution_context,
    session$scientific_bindings, session$scientific_reason_evidence,
    session$operational_evidence, session$qc_evidence,
    session$action_observations, session$protocol_history,
    session$previous_directive
  )
  validation <- validate_lifecycle_terminal_fact(
    fact, session$directive, session$scope_identity,
    session$execution_context, session$scientific_bindings,
    session$scientific_reason_evidence, session$operational_evidence,
    session$qc_evidence, session$action_observations,
    session$protocol_history, session$previous_directive
  )
  if (!isTRUE(validation$valid)) stop("Owner D final fact validation failed.")
  session$fact <- fact
  fact
}
