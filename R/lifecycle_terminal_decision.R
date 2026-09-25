# SOP-GEO-001 immutable lifecycle/terminal decision owner.
#
# This module is pure. It performs no I/O, logging, process termination,
# publication, cache access, or scientific derivation. The only public API is
# STAGE2_10_PUBLIC_API; all other bindings are private implementation details.

STAGE2_10_PUBLIC_API <- c(
  "derive_lifecycle_terminal_directive",
  "validate_lifecycle_terminal_directive",
  "derive_lifecycle_terminal_fact",
  "validate_lifecycle_terminal_fact"
)
STAGE2_10_POLICY_ID <- "SOP_GEO_LIFECYCLE_TERMINAL_POLICY_V1"
STAGE2_10_DIRECTIVE_SCHEMA_ID <- "SOP_GEO_LIFECYCLE_TERMINAL_DIRECTIVE_V1"
STAGE2_10_FACT_SCHEMA_ID <- "SOP_GEO_LIFECYCLE_TERMINAL_FACT_V1"

STAGE2_10_ACTIONS <- c(
  "MATERIALIZE_SUCCESS_RECORDS", "VALIDATE_SUCCESS_RECORDS",
  "ARCHIVE_EXISTING", "PUBLISH_ATOMIC", "RESTORE_ARCHIVED",
  "RETAIN_NONFINAL", "DISCARD_NONFINAL",
  "MATERIALIZE_NON_SUCCESS_RECORDS", "VALIDATE_NON_SUCCESS_RECORDS",
  "FINALIZE"
)
STAGE2_10_STATES <- c(
  "START", "SUCCESS_RECORDS_MATERIALIZED",
  "SUCCESS_RECORDS_VALIDATED", "ARCHIVE_RESOLVED",
  "PUBLISH_ATTEMPTED", "ARCHIVE_RESTORE_ATTEMPTED",
  "NONFINAL_DISPOSITION_PENDING", "NONFINAL_LOCATION_RESOLVED",
  "NON_SUCCESS_RECORDS_MATERIALIZED",
  "NON_SUCCESS_RECORD_FINALIZATION_FAILED",
  "NON_SUCCESS_RECORDS_VALIDATED", "FINALIZED"
)
STAGE2_10_OBSERVATION_FIELDS <- c(
  "sequence", "observation_id", "directive_digest", "action", "outcome",
  "record_projection_digest", "record_set_state", "records_written_count",
  "location_state", "archive_state", "error_condition_classes",
  "error_message", "adapter_locator", "observation_digest"
)
STAGE2_10_HISTORY_FIELDS <- c(
  "sequence", "state_before", "action", "directive_digest",
  "terminal_projection_digest", "observation_id", "observation_digest",
  "state_after"
)
STAGE2_10_REASON_FIELDS <- c(
  "sequence", "reason_id", "source_owner", "source_module",
  "scope_identity", "reason_code", "reason_text",
  "provenance_reason_code", "orchestration_must_stop",
  "upstream_fact_binding_id", "evidence_digest"
)
STAGE2_10_OPERATION_FIELDS <- c(
  "sequence", "evidence_id", "event_kind", "source_stage", "outcome",
  "condition_classes", "condition_call", "message", "evidence_digest"
)
STAGE2_10_QC_FIELDS <- c(
  "check_ordinal", "check_id", "category", "observation_code",
  "observed_value", "modifier_codes", "modifier_count",
  "evidence_binding_id", "evidence_role", "evidence_digest"
)
STAGE2_10_DIRECTIVE_FIELDS <- c(
  "schema_id", "policy_id", "scope_identity", "protocol_state",
  "directive_sequence", "action", "authorized_adapter",
  "finalization_authorized", "provisional_terminal_class",
  "terminal_projection", "terminal_projection_digest",
  "allowed_observation_contract", "consumed_scientific_reason_ids",
  "consumed_operational_evidence_ids", "consumed_qc_evidence_ids",
  "consumed_action_observation_ids", "upstream_bindings",
  "protocol_history", "input_digest", "history_digest", "policy_digest",
  "directive_payload_digest", "directive_digest"
)
STAGE2_10_FACT_FIELDS <- c(
  "schema_id", "policy_id", "scope_identity", "execution_context",
  "terminal_status", "normalized_public_reason_codes", "scientific_reasons",
  "failure_stage", "action_required_code", "action_required_text",
  "overall_qc_status", "message_segments", "exit_mode", "exit_code",
  "publication_decision", "record_projection_authority",
  "compatibility_projections", "protocol_history", "upstream_bindings",
  "provenance"
)
STAGE2_10_EXECUTION_FIELDS <- c(
  "accession", "run_id", "request_kind", "staging_state",
  "preserve_failed_runs", "replace_existing_project",
  "final_project_observation", "public_project_locator",
  "retained_project_locator"
)
STAGE2_10_QC_CHECKS <- c(
  "RUN_COMPLETION", "TECHNOLOGY_CLASSIFICATION", "SOURCE_SELECTION",
  "EXPRESSION_SCALE_CLASSIFICATION", "SAMPLE_MAPPING",
  "ANNOTATION_REFERENCE", "GENE_LEVEL_OUTPUT",
  "REQUIRED_OUTPUT_VALIDATION"
)
STAGE2_10_QC_CATEGORIES <- c(
  "run", "technology", "source", "scale", "sample_mapping", "annotation",
  "gene_level", "output_validation"
)

stage2_10_digest <- function(object) {
  paste0(openssl::sha256(serialize(
    object, connection = NULL, ascii = FALSE, version = 3
  )))
}

stage2_10_empty_history <- function() {
  data.frame(
    sequence = integer(), state_before = character(), action = character(),
    directive_digest = character(), terminal_projection_digest = character(),
    observation_id = character(), observation_digest = character(),
    state_after = character(), stringsAsFactors = FALSE
  )
}

stage2_10_contract_table <- local({
  row <- function(id, state, precondition, action, outcome, record_set,
                  location, archive, state_after, next_action, fact_legal) {
    data.frame(
      transition_id = id, current_state = state,
      precondition_class = precondition, action = action,
      observation_outcome = outcome, record_set_state = record_set,
      location_state = location, archive_state = archive,
      state_after = state_after, next_action = next_action,
      final_fact_legal = fact_legal, stringsAsFactors = FALSE
    )
  }
  result <- do.call(rbind, list(
    row("M01", "START", "SUCCESS", "MATERIALIZE_SUCCESS_RECORDS", "completed", "MATERIALIZED", "STAGING", "NOT_APPLICABLE", "SUCCESS_RECORDS_MATERIALIZED", "VALIDATE_SUCCESS_RECORDS", FALSE),
    row("M02", "START", "SUCCESS", "MATERIALIZE_SUCCESS_RECORDS", "failed_none", "NONE", "STAGING", "NOT_APPLICABLE", "NONFINAL_DISPOSITION_PENDING", "CONTEXT_DISPOSITION", FALSE),
    row("M03", "START", "SUCCESS", "MATERIALIZE_SUCCESS_RECORDS", "failed_partial", "PARTIAL", "STAGING", "NOT_APPLICABLE", "NONFINAL_DISPOSITION_PENDING", "CONTEXT_DISPOSITION", FALSE),
    row("M04", "SUCCESS_RECORDS_MATERIALIZED", "RECORDS_COMPLETE", "VALIDATE_SUCCESS_RECORDS", "completed", "VALIDATED", "STAGING", "NOT_APPLICABLE", "SUCCESS_RECORDS_VALIDATED", "ARCHIVE_EXISTING", FALSE),
    row("M05", "SUCCESS_RECORDS_MATERIALIZED", "RECORDS_COMPLETE", "VALIDATE_SUCCESS_RECORDS", "failed", "MATERIALIZED", "STAGING", "NOT_APPLICABLE", "NONFINAL_DISPOSITION_PENDING", "CONTEXT_DISPOSITION", FALSE),
    row("M06", "SUCCESS_RECORDS_VALIDATED", "FINAL_ABSENT", "ARCHIVE_EXISTING", "not_available", "VALIDATED", "STAGING", "UNCHANGED", "ARCHIVE_RESOLVED", "PUBLISH_ATOMIC", FALSE),
    row("M07", "SUCCESS_RECORDS_VALIDATED", "FINAL_PRESENT", "ARCHIVE_EXISTING", "completed", "VALIDATED", "STAGING", "ARCHIVED", "ARCHIVE_RESOLVED", "PUBLISH_ATOMIC", FALSE),
    row("M08", "SUCCESS_RECORDS_VALIDATED", "FINAL_PRESENT", "ARCHIVE_EXISTING", "failed", "VALIDATED", "STAGING", "UNCHANGED", "NONFINAL_DISPOSITION_PENDING", "CONTEXT_DISPOSITION", FALSE),
    row("M09", "ARCHIVE_RESOLVED", "ARCHIVE_UNCHANGED", "PUBLISH_ATOMIC", "completed", "VALIDATED", "FINAL_ROOT", "UNCHANGED", "PUBLISH_ATTEMPTED", "FINALIZE", FALSE),
    row("M10", "ARCHIVE_RESOLVED", "ARCHIVE_ARCHIVED", "PUBLISH_ATOMIC", "completed", "VALIDATED", "FINAL_ROOT", "ARCHIVED", "PUBLISH_ATTEMPTED", "FINALIZE", FALSE),
    row("M11", "ARCHIVE_RESOLVED", "ARCHIVE_UNCHANGED", "PUBLISH_ATOMIC", "failed", "VALIDATED", "STAGING", "UNCHANGED", "NONFINAL_DISPOSITION_PENDING", "CONTEXT_DISPOSITION", FALSE),
    row("M12", "ARCHIVE_RESOLVED", "ARCHIVE_ARCHIVED", "PUBLISH_ATOMIC", "failed", "VALIDATED", "STAGING", "ARCHIVED", "PUBLISH_ATTEMPTED", "RESTORE_ARCHIVED", FALSE),
    row("M13", "PUBLISH_ATTEMPTED", "FAILED_PUBLISH_ARCHIVED", "RESTORE_ARCHIVED", "completed", "VALIDATED", "STAGING", "RESTORED", "ARCHIVE_RESTORE_ATTEMPTED", "CONTEXT_DISPOSITION", FALSE),
    row("M14", "PUBLISH_ATTEMPTED", "FAILED_PUBLISH_ARCHIVED", "RESTORE_ARCHIVED", "failed", "VALIDATED", "STAGING", "RESTORE_FAILED", "ARCHIVE_RESTORE_ATTEMPTED", "CONTEXT_DISPOSITION", FALSE),
    row("M15", "NONFINAL_DISPOSITION_PENDING", "PRESERVE", "RETAIN_NONFINAL", "completed", "CARRY_FORWARD", "FAILED_ROOT", "CARRY_FORWARD", "NONFINAL_LOCATION_RESOLVED", "RETAINED_OR_FINALIZE", FALSE),
    row("M16", "NONFINAL_DISPOSITION_PENDING", "PRESERVE", "RETAIN_NONFINAL", "fallback_retained_in_place", "CARRY_FORWARD", "STAGING", "CARRY_FORWARD", "NONFINAL_LOCATION_RESOLVED", "RETAINED_OR_FINALIZE", FALSE),
    row("M17", "NONFINAL_DISPOSITION_PENDING", "PRESERVE_ABSENT", "RETAIN_NONFINAL", "not_available", "NONE", "ABSENT", "CARRY_FORWARD", "NONFINAL_LOCATION_RESOLVED", "FINALIZE", FALSE),
    row("M18", "NONFINAL_DISPOSITION_PENDING", "PRESERVE", "RETAIN_NONFINAL", "failed", "CARRY_FORWARD", "UNKNOWN", "CARRY_FORWARD", "NONFINAL_LOCATION_RESOLVED", "FINALIZE", FALSE),
    row("M19", "ARCHIVE_RESTORE_ATTEMPTED", "PRESERVE", "RETAIN_NONFINAL", "completed", "VALIDATED", "FAILED_ROOT", "CARRY_FORWARD", "NONFINAL_LOCATION_RESOLVED", "MATERIALIZE_NON_SUCCESS_RECORDS", FALSE),
    row("M20", "ARCHIVE_RESTORE_ATTEMPTED", "PRESERVE", "RETAIN_NONFINAL", "fallback_retained_in_place", "VALIDATED", "STAGING", "CARRY_FORWARD", "NONFINAL_LOCATION_RESOLVED", "MATERIALIZE_NON_SUCCESS_RECORDS", FALSE),
    row("M21", "ARCHIVE_RESTORE_ATTEMPTED", "PRESERVE_ABSENT", "RETAIN_NONFINAL", "not_available", "NONE", "ABSENT", "CARRY_FORWARD", "NONFINAL_LOCATION_RESOLVED", "FINALIZE", FALSE),
    row("M22", "ARCHIVE_RESTORE_ATTEMPTED", "PRESERVE", "RETAIN_NONFINAL", "failed", "CARRY_FORWARD", "UNKNOWN", "CARRY_FORWARD", "NONFINAL_LOCATION_RESOLVED", "FINALIZE", FALSE),
    row("M23", "NONFINAL_DISPOSITION_PENDING", "DISCARD", "DISCARD_NONFINAL", "completed", "NONE", "ABSENT", "CARRY_FORWARD", "NONFINAL_LOCATION_RESOLVED", "FINALIZE", FALSE),
    row("M24", "NONFINAL_DISPOSITION_PENDING", "DISCARD", "DISCARD_NONFINAL", "failed", "CARRY_FORWARD", "STAGING", "CARRY_FORWARD", "NONFINAL_LOCATION_RESOLVED", "FINALIZE", FALSE),
    row("M25", "ARCHIVE_RESTORE_ATTEMPTED", "DISCARD", "DISCARD_NONFINAL", "completed", "NONE", "ABSENT", "CARRY_FORWARD", "NONFINAL_LOCATION_RESOLVED", "FINALIZE", FALSE),
    row("M26", "ARCHIVE_RESTORE_ATTEMPTED", "DISCARD", "DISCARD_NONFINAL", "failed", "VALIDATED", "STAGING", "CARRY_FORWARD", "NONFINAL_LOCATION_RESOLVED", "FINALIZE", FALSE),
    row("M27", "NONFINAL_LOCATION_RESOLVED", "RETAINED", "MATERIALIZE_NON_SUCCESS_RECORDS", "completed", "MATERIALIZED", "FAILED_ROOT_OR_STAGING", "CARRY_FORWARD", "NON_SUCCESS_RECORDS_MATERIALIZED", "VALIDATE_NON_SUCCESS_RECORDS", FALSE),
    row("M28", "NONFINAL_LOCATION_RESOLVED", "RETAINED", "MATERIALIZE_NON_SUCCESS_RECORDS", "failed_none", "NONE", "FAILED_ROOT_OR_STAGING", "CARRY_FORWARD", "NON_SUCCESS_RECORD_FINALIZATION_FAILED", "FINALIZE", FALSE),
    row("M29", "NONFINAL_LOCATION_RESOLVED", "RETAINED", "MATERIALIZE_NON_SUCCESS_RECORDS", "failed_partial", "PARTIAL", "FAILED_ROOT_OR_STAGING", "CARRY_FORWARD", "NON_SUCCESS_RECORD_FINALIZATION_FAILED", "FINALIZE", FALSE),
    row("M30", "NON_SUCCESS_RECORDS_MATERIALIZED", "RECORDS_COMPLETE", "VALIDATE_NON_SUCCESS_RECORDS", "completed", "VALIDATED", "FAILED_ROOT_OR_STAGING", "CARRY_FORWARD", "NON_SUCCESS_RECORDS_VALIDATED", "FINALIZE", FALSE),
    row("M31", "NON_SUCCESS_RECORDS_MATERIALIZED", "RECORDS_COMPLETE", "VALIDATE_NON_SUCCESS_RECORDS", "failed", "MATERIALIZED", "FAILED_ROOT_OR_STAGING", "CARRY_FORWARD", "NON_SUCCESS_RECORD_FINALIZATION_FAILED", "FINALIZE", FALSE),
    row("M32", "PUBLISH_ATTEMPTED", "PUBLISH_COMPLETED", "FINALIZE", "NONE", "VALIDATED", "FINAL_ROOT", "CARRY_FORWARD", "FINALIZED", "NONE", TRUE),
    row("M33", "NONFINAL_LOCATION_RESOLVED", "NO_AUTHORITATIVE_RECORDS", "FINALIZE", "NONE", "NONE_OR_PARTIAL_OR_MATERIALIZED_OR_VALIDATED", "ABSENT_OR_STAGING_OR_UNKNOWN", "CARRY_FORWARD", "FINALIZED", "NONE", TRUE),
    row("M34", "NON_SUCCESS_RECORDS_VALIDATED", "RECORDS_VALIDATED", "FINALIZE", "NONE", "VALIDATED", "FAILED_ROOT_OR_STAGING", "CARRY_FORWARD", "FINALIZED", "NONE", TRUE),
    row("M35", "NON_SUCCESS_RECORD_FINALIZATION_FAILED", "RECORD_FINALIZATION_FAILED", "FINALIZE", "NONE", "NONE_OR_PARTIAL_OR_MATERIALIZED", "FAILED_ROOT_OR_STAGING", "CARRY_FORWARD", "FINALIZED", "NONE", TRUE)
  ))
  rownames(result) <- NULL
  result
})

stage2_10_invalid <- function(...) {
  structure(
    list(message = paste0(..., collapse = ""), call = NULL),
    class = c("sop_geo_lifecycle_terminal_invalidity", "error", "condition")
  )
}
stage2_10_abort <- function(...) stop(stage2_10_invalid(...))

stage2_10_scalar <- function(x, allow_na = FALSE) {
  is.character(x) && length(x) == 1L &&
    ((allow_na && is.na(x)) || (!is.na(x) && nzchar(x)))
}

stage2_10_row_digest <- function(row, fields) {
  stage2_10_digest(as.list(row[1L, fields, drop = FALSE]))
}

stage2_10_validate_table <- function(x, fields, digest_field, name) {
  if (!is.data.frame(x) || !identical(names(x), fields)) {
    stage2_10_abort(name, " does not have the exact schema.")
  }
  if (!nrow(x)) return(invisible(TRUE))
  if ("sequence" %in% fields &&
      !identical(x$sequence, seq_len(nrow(x)))) {
    stage2_10_abort(name, " sequence is not contiguous.")
  }
  payload_fields <- setdiff(fields, digest_field)
  expected <- vapply(seq_len(nrow(x)), function(i) {
    stage2_10_row_digest(x[i, , drop = FALSE], payload_fields)
  }, character(1))
  if (!identical(expected, x[[digest_field]])) {
    stage2_10_abort(name, " contains a stale or invalid digest.")
  }
  invisible(TRUE)
}

stage2_10_validate_evidence_values <- function(
    scientific_reason_evidence, operational_evidence, qc_evidence,
    action_observations) {
  if (nrow(scientific_reason_evidence) && (
      any(!scientific_reason_evidence$source_owner %in% c(
        "OWNER_A", "OWNER_B", "OWNER_C", "OTHER_SCIENTIFIC_OWNER"
      )) || any(!scientific_reason_evidence$orchestration_must_stop) ||
      anyNA(scientific_reason_evidence$reason_id) ||
      anyDuplicated(scientific_reason_evidence$reason_id))) {
    stage2_10_abort("Scientific-reason evidence contains an invalid value.")
  }
  if (nrow(operational_evidence) && (
      any(!operational_evidence$event_kind %in% c("CONDITION", "OBSERVATION")) ||
      any(!operational_evidence$outcome %in% c("ok", "error")) ||
      anyNA(operational_evidence$evidence_id) ||
      anyDuplicated(operational_evidence$evidence_id))) {
    stage2_10_abort("Operational evidence contains an invalid value.")
  }
  if (nrow(qc_evidence) && (
      !identical(qc_evidence$check_ordinal, seq_len(nrow(qc_evidence))) ||
      any(!qc_evidence$check_id %in% STAGE2_10_QC_CHECKS) ||
      any(!qc_evidence$category %in% STAGE2_10_QC_CATEGORIES) ||
      anyDuplicated(qc_evidence$check_id) ||
      any(qc_evidence$modifier_count != lengths(qc_evidence$modifier_codes)))) {
    stage2_10_abort("QC evidence contains an invalid value.")
  }
  if (nrow(action_observations)) {
    if (any(!action_observations$action %in% setdiff(
      STAGE2_10_ACTIONS, "FINALIZE"
    )) || any(!action_observations$outcome %in% c(
      "completed", "failed", "not_available", "fallback_retained_in_place"
    )) || any(!action_observations$record_set_state %in% c(
      "NONE", "PARTIAL", "MATERIALIZED", "VALIDATED", "NOT_APPLICABLE"
    )) || any(!action_observations$location_state %in% c(
      "STAGING", "FINAL_ROOT", "FAILED_ROOT", "ABSENT", "UNKNOWN",
      "NOT_APPLICABLE"
    )) || any(!action_observations$archive_state %in% c(
      "NOT_APPLICABLE", "UNCHANGED", "ARCHIVED", "RESTORED", "RESTORE_FAILED"
    ))) {
      stage2_10_abort("Action observations contain an invalid vocabulary value.")
    }
    failed <- action_observations$outcome %in% c(
      "failed", "fallback_retained_in_place"
    )
    if (any(failed & (
        is.na(action_observations$error_condition_classes) |
        !nzchar(action_observations$error_condition_classes) |
        is.na(action_observations$error_message) |
        !nzchar(action_observations$error_message))) ||
        any(!failed & (
          !is.na(action_observations$error_condition_classes) |
          !is.na(action_observations$error_message)))) {
      stage2_10_abort("Action-observation error fields violate the outcome contract.")
    }
    counts <- action_observations$records_written_count
    if (any(!is.na(counts) & (counts < 0L | counts != as.integer(counts)))) {
      stage2_10_abort("Action observations contain an invalid record count.")
    }
    locators <- action_observations$adapter_locator
    if (any(!is.na(locators) & (!nzchar(locators) |
        grepl("[\r\n\t]", locators)))) {
      stage2_10_abort("Action observations contain an invalid adapter locator.")
    }
  }
  invisible(TRUE)
}

stage2_10_validate_execution <- function(x, scope_identity) {
  if (!is.list(x) || !identical(names(x), STAGE2_10_EXECUTION_FIELDS)) {
    stage2_10_abort("Execution context does not have the exact schema.")
  }
  if (!stage2_10_scalar(x$accession) ||
      !grepl("^GSE[0-9]+$", x$accession) ||
      !identical(x$accession, toupper(x$accession)) ||
      !stage2_10_scalar(x$run_id) ||
      !identical(scope_identity, paste0(x$accession, ":", x$run_id)) ||
      !identical(x$request_kind, "ANALYSIS_RUN") ||
      !x$staging_state %in% c("NOT_CREATED", "CREATED") ||
      !is.logical(x$preserve_failed_runs) || length(x$preserve_failed_runs) != 1L ||
      is.na(x$preserve_failed_runs) ||
      !is.logical(x$replace_existing_project) ||
      length(x$replace_existing_project) != 1L || is.na(x$replace_existing_project) ||
      !x$final_project_observation %in% c("ABSENT", "PRESENT", "UNKNOWN") ||
      !stage2_10_scalar(x$public_project_locator) ||
      !stage2_10_scalar(x$retained_project_locator, allow_na = TRUE)) {
    stage2_10_abort("Execution context contains an invalid value.")
  }
  invisible(TRUE)
}

stage2_10_validate_bindings <- function(x) {
  if (!is.list(x) || !identical(names(x), c("owner_a", "owner_b", "owner_c")) ||
      !is.list(x$owner_a) || !is.list(x$owner_b) ||
      !(is.null(x$owner_c) || is.list(x$owner_c))) {
    stage2_10_abort("Scientific bindings do not have the exact schema.")
  }
  validate_entries <- function(entries, fields, label) {
    if (!length(entries)) return(invisible(TRUE))
    ids <- names(entries)
    if (is.null(ids) || anyNA(ids) || any(!nzchar(ids)) || anyDuplicated(ids) ||
        !identical(ids, sort(ids, method = "radix"))) {
      stage2_10_abort(label, " binding identities are invalid or unordered.")
    }
    for (id in ids) {
      entry <- entries[[id]]
      if (!is.list(entry) || !identical(names(entry), fields) ||
          !identical(entry$binding_id, id) || !is.list(entry$fact) ||
          !identical(entry$fact_digest, stage2_10_digest(entry$fact))) {
        stage2_10_abort(label, " binding is stale or malformed.")
      }
    }
    invisible(TRUE)
  }
  validate_entries(x$owner_a, c("binding_id", "fact", "fact_digest"), "Owner A")
  validate_entries(
    x$owner_b,
    c("binding_id", "fact", "member_owner_a_binding_ids", "fact_digest"),
    "Owner B"
  )
  for (entry in x$owner_b) {
    if (!is.character(entry$member_owner_a_binding_ids) ||
        any(!entry$member_owner_a_binding_ids %in% names(x$owner_a))) {
      stage2_10_abort("Owner B contains a stale Owner A binding.")
    }
  }
  if (!is.null(x$owner_c)) {
    cfields <- c(
      "binding_id", "fact", "owner_a_binding_ids", "owner_b_binding_ids",
      "fact_digest"
    )
    if (!identical(names(x$owner_c), cfields) ||
        !is.list(x$owner_c$fact) ||
        !identical(x$owner_c$fact_digest, stage2_10_digest(x$owner_c$fact)) ||
        any(!x$owner_c$owner_a_binding_ids %in% names(x$owner_a)) ||
        any(!x$owner_c$owner_b_binding_ids %in% names(x$owner_b))) {
      stage2_10_abort("Owner C contains a stale or malformed upstream binding.")
    }
  }
  invisible(TRUE)
}

stage2_10_validate_inputs <- function(
    scope_identity, execution_context, scientific_bindings,
    scientific_reason_evidence, operational_evidence, qc_evidence,
    action_observations, protocol_history, previous_directive) {
  if (!stage2_10_scalar(scope_identity) ||
      !grepl("^GSE[0-9]+:[^[:space:]]+$", scope_identity)) {
    stage2_10_abort("Scope identity is invalid.")
  }
  stage2_10_validate_execution(execution_context, scope_identity)
  stage2_10_validate_bindings(scientific_bindings)
  stage2_10_validate_table(
    scientific_reason_evidence, STAGE2_10_REASON_FIELDS,
    "evidence_digest", "Scientific-reason evidence"
  )
  stage2_10_validate_table(
    operational_evidence, STAGE2_10_OPERATION_FIELDS,
    "evidence_digest", "Operational evidence"
  )
  stage2_10_validate_table(
    qc_evidence, STAGE2_10_QC_FIELDS, "evidence_digest", "QC evidence"
  )
  stage2_10_validate_table(
    action_observations, STAGE2_10_OBSERVATION_FIELDS,
    "observation_digest", "Action observations"
  )
  stage2_10_validate_evidence_values(
    scientific_reason_evidence, operational_evidence, qc_evidence,
    action_observations
  )
  if (!is.data.frame(protocol_history) ||
      !identical(names(protocol_history), STAGE2_10_HISTORY_FIELDS)) {
    stage2_10_abort("Protocol history does not have the exact schema.")
  }
  if (nrow(protocol_history)) {
    if (!identical(protocol_history$sequence, seq_len(nrow(protocol_history))) ||
        any(!protocol_history$state_before %in% STAGE2_10_STATES) ||
        any(!protocol_history$state_after %in% STAGE2_10_STATES) ||
        any(!protocol_history$action %in% STAGE2_10_ACTIONS) ||
        any(protocol_history$state_after == "FINALIZED")) {
      stage2_10_abort("Protocol history is invalid or already finalized.")
    }
  }
  if (!is.null(previous_directive)) {
    if (!is.list(previous_directive) ||
        !identical(names(previous_directive), STAGE2_10_DIRECTIVE_FIELDS) ||
        !identical(previous_directive$directive_digest,
                   stage2_10_digest(previous_directive[1:22]))) {
      stage2_10_abort("Previous directive is malformed or stale.")
    }
  }
  invisible(TRUE)
}

stage2_10_action_adapter <- function(action) {
  switch(
    action,
    MATERIALIZE_SUCCESS_RECORDS = "materialize_success_records_adapter",
    VALIDATE_SUCCESS_RECORDS = "validate_success_records_adapter",
    ARCHIVE_EXISTING = "archive_existing_adapter",
    PUBLISH_ATOMIC = "publish_atomic_adapter",
    RESTORE_ARCHIVED = "restore_archived_adapter",
    RETAIN_NONFINAL = "retain_nonfinal_adapter",
    DISCARD_NONFINAL = "discard_nonfinal_adapter",
    MATERIALIZE_NON_SUCCESS_RECORDS = "materialize_non_success_records_adapter",
    VALIDATE_NON_SUCCESS_RECORDS = "validate_non_success_records_adapter",
    FINALIZE = NA_character_
  )
}

stage2_10_action_text <- function(code) {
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
    stage2_10_abort("Unknown action-required code.")
  )
}

stage2_10_latest_error <- function(operational_evidence) {
  rows <- operational_evidence[operational_evidence$outcome == "error", , drop = FALSE]
  if (!nrow(rows)) return(NULL)
  rows[nrow(rows), , drop = FALSE]
}

stage2_10_original_error <- function(operational_evidence) {
  rows <- operational_evidence[operational_evidence$outcome == "error", , drop = FALSE]
  if (!nrow(rows)) return(NULL)
  mechanics_actions <- c(
    "MATERIALIZE_SUCCESS_RECORDS", "VALIDATE_SUCCESS_RECORDS",
    "ARCHIVE_EXISTING_FINAL", "ATOMIC_PUBLISH", "RESTORE_ARCHIVE",
    "RETAIN_NONFINAL", "DISCARD_NONFINAL",
    "MATERIALIZE_NON_SUCCESS_RECORDS", "VALIDATE_NON_SUCCESS_RECORDS"
  )
  original <- rows[!rows$source_stage %in% mechanics_actions, , drop = FALSE]
  if (nrow(original)) original[1L, , drop = FALSE] else rows[1L, , drop = FALSE]
}

stage2_10_classification <- function(scientific_reason_evidence,
                                     operational_evidence,
                                     action_observations) {
  record_failure <- nrow(action_observations) && any(
    action_observations$action %in% c(
      "MATERIALIZE_NON_SUCCESS_RECORDS", "VALIDATE_NON_SUCCESS_RECORDS"
    ) & action_observations$outcome == "failed"
  )
  error <- stage2_10_original_error(operational_evidence)
  reason <- if (is.null(error)) "" else error$message[[1L]]
  classes <- if (is.null(error)) "" else error$condition_classes[[1L]]
  dependency <- grepl(
    "sop_geo_dependency_failure|packageNotFoundError|namespaceNotFoundError",
    classes
  ) || grepl(
    "package.*unavailable|package.*install|namespace|dependency|library.*not found|api.*unavailable",
    reason, ignore.case = TRUE
  )
  review <- !dependency && (
    nrow(scientific_reason_evidence) > 0L ||
      grepl("sop_geo_scientific_review_stop", classes, fixed = TRUE)
  )
  external <- !dependency && (
    grepl("sop_geo_external_access_failure|sop_geo_resource_absent|httr2_failure|curl_error", classes) ||
      grepl("could not resolve host|timed? out|connection|cannot open.*url|failed to download|external access|http[^[:alnum:]]*[45][0-9][0-9]|network", reason, ignore.case = TRUE)
  )
  output_validation <- grepl(
    "canonical .*invalid|required canonical|artifact .*validation|required output|readme .*does not match|serialization is not deterministic",
    reason, ignore.case = TRUE
  )
  if (record_failure) return(list(
    status = "FAILED", stage = "RECORD_FINALIZATION",
    category = "PIPELINE_ERROR", action = "CONTACT_MAINTAINER",
    note = "Failure records could not be finalized completely."
  ))
  if (dependency) return(list(
    status = "FAILED", stage = "ENVIRONMENT_SETUP",
    category = "ENVIRONMENT_FAILURE", action = "RERUN_AFTER_ENVIRONMENT_FIX",
    note = paste0("The run failed during environment setup. Review package and session records, correct the environment and rerun.")
  ))
  if (review) return(list(
    status = "STOPPED_FOR_REVIEW", stage = "SCIENTIFIC_REVIEW",
    category = "SCIENTIFIC_REVIEW_REQUIRED", action = "MANUAL_SCIENTIFIC_REVIEW",
    note = paste0("The run stopped at an existing scientific-review boundary. Review the detailed reports and run log.")
  ))
  if (external) return(list(
    status = "FAILED", stage = "EXTERNAL_ACCESS",
    category = "EXTERNAL_ACCESS_FAILURE",
    action = "RERUN_AFTER_EXTERNAL_ACCESS_RECOVERY",
    note = paste0("The run failed because required external access was unavailable. Review the run log and rerun after access recovers.")
  ))
  if (grepl("package|namespace|dependency|library|environment|api", reason,
            ignore.case = TRUE)) return(list(
    status = "FAILED", stage = "ENVIRONMENT_SETUP",
    category = "ENVIRONMENT_FAILURE", action = "RERUN_AFTER_ENVIRONMENT_FIX",
    note = paste0("The run failed during environment setup. Review package and session records, correct the environment and rerun.")
  ))
  if (output_validation) return(list(
    status = "FAILED", stage = "OUTPUT_VALIDATION",
    category = "REQUIRED_OUTPUT_VALIDATION_FAILED",
    action = "CONTACT_MAINTAINER",
    note = paste0("The run failed final required-output validation. Review the retained records and contact the SOP maintainer.")
  ))
  if (!is.null(error)) return(list(
    status = "FAILED", stage = "PIPELINE_EXECUTION",
    category = "PIPELINE_ERROR", action = "CONTACT_MAINTAINER",
    note = paste0("The run failed during pipeline execution. Review the run log and contact the SOP maintainer.")
  ))
  list(status = "SUCCESS", stage = NA_character_, category = NA_character_,
       action = "NONE", note = "")
}

stage2_10_message_segment <- function(ordinal, id, delivery, parameters,
                                      rendered_lines) {
  list(
    segment_ordinal = as.integer(ordinal), message_id = id,
    delivery = delivery, parameters = parameters,
    rendered_lines = enc2utf8(as.character(rendered_lines))
  )
}

stage2_10_retained_locator <- function(execution_context, action_observations) {
  rows <- action_observations[
    action_observations$action == "RETAIN_NONFINAL" &
      action_observations$outcome %in% c("completed", "fallback_retained_in_place"),
    , drop = FALSE
  ]
  if (nrow(rows)) return(tail(rows$adapter_locator, 1L))
  execution_context$retained_project_locator
}

stage2_10_message_segments <- function(classification, execution_context,
                                       operational_evidence,
                                       action_observations) {
  status <- classification$status
  if (identical(status, "SUCCESS")) return(list(stage2_10_message_segment(
    1L, "ANALYSIS_SUCCESS", "WRITE_STDOUT",
    list(public_project_locator = execution_context$public_project_locator),
    c(
      "[SUCCESS] SOP-GEO-001 completed successfully.",
      paste0("Final project: ", execution_context$public_project_locator)
    )
  )))
  error <- stage2_10_original_error(operational_evidence)
  original <- if (is.null(error)) "unknown condition" else error$message[[1L]]
  retained <- stage2_10_retained_locator(execution_context, action_observations)
  retained_ok <- stage2_10_scalar(retained, allow_na = TRUE) && !is.na(retained)
  record_failure <- identical(classification$stage, "RECORD_FINALIZATION")
  if (identical(status, "STOPPED_FOR_REVIEW") && retained_ok) {
    return(list(stage2_10_message_segment(
      1L, "SCIENTIFIC_REVIEW_RETAINED", "WRITE_STDERR",
      list(retained_project_locator = retained),
      c(
        paste0("[FAIL] SOP-GEO-001 stopped during ", classification$stage, "."),
        "Status: STOPPED_FOR_REVIEW",
        paste0("Reason: ", original),
        "No final project was published.",
        paste0("Evidence: ", retained),
        "For more information, run from Home:",
        "  cd ~",
        "  SOP-GEO-001 --doctor"
      )
    )))
  }
  result <- list()
  ordinal <- 1L
  if (record_failure) {
    failures <- action_observations[
      action_observations$action %in% c(
        "MATERIALIZE_NON_SUCCESS_RECORDS", "VALIDATE_NON_SUCCESS_RECORDS"
      ) & action_observations$outcome == "failed", , drop = FALSE
    ]
    secondary <- tail(failures$error_message, 1L)
    result[[length(result) + 1L]] <- stage2_10_message_segment(
      ordinal, "FAILURE_RECORD_FINALIZATION_FAILED", "WRITE_STDERR",
      list(secondary_error = secondary),
      paste0("[FATAL] Failure records could not be finalized completely: ", secondary)
    )
    ordinal <- ordinal + 1L
  }
  result[[length(result) + 1L]] <- stage2_10_message_segment(
    ordinal, "FAILURE_ORIGINAL_ERROR", "WRITE_STDERR",
    list(original_error = original),
    paste0("[FAIL] SOP-GEO-001 stopped during ", classification$stage, ".")
  )
  ordinal <- ordinal + 1L
  result[[length(result) + 1L]] <- stage2_10_message_segment(
    ordinal, "FAILURE_REASON", "WRITE_STDERR",
    list(original_error = original), paste0("Reason: ", original)
  )
  ordinal <- ordinal + 1L
  if (retained_ok) {
    result[[length(result) + 1L]] <- stage2_10_message_segment(
      ordinal, "FAILURE_RETAINED_LOCATION", "WRITE_STDERR",
      list(retained_project_locator = retained),
      paste0("Evidence: ", retained)
    )
    ordinal <- ordinal + 1L
    result[[length(result) + 1L]] <- stage2_10_message_segment(
      ordinal, "FAILURE_DOCTOR_HINT", "WRITE_STDERR", list(),
      c(
        "For more information, run from Home:",
        "  cd ~",
        "  SOP-GEO-001 --doctor"
      )
    )
    ordinal <- ordinal + 1L
    result[[length(result) + 1L]] <- stage2_10_message_segment(
      ordinal, "FAILURE_RETAINED_PROPAGATION", "SIGNAL_ERROR", list(),
      paste0(
        "SOP-GEO-001 stopped during ", classification$stage,
        "; see the reason and evidence above."
      )
    )
  } else {
    result[[length(result) + 1L]] <- stage2_10_message_segment(
      ordinal, "FAILURE_UNRETAINED_NOTE", "WRITE_STDERR", list(),
      paste0(
        "No failed-run records were retained; Doctor has no retained ",
        "record to explain this stop."
      )
    )
    ordinal <- ordinal + 1L
    result[[length(result) + 1L]] <- stage2_10_message_segment(
      ordinal, "FAILURE_UNRETAINED_PROPAGATION", "SIGNAL_ERROR", list(),
      paste0("SOP-GEO-001 stopped before a failed run could be retained; ",
             "review the failure message above.")
    )
  }
  result
}

stage2_10_qc_projection <- function(classification, qc_evidence) {
  status <- rep(if (identical(classification$status, "SUCCESS")) "PASS" else
                  "NOT_EVALUATED", 8L)
  if (!identical(classification$status, "SUCCESS")) {
    status[[1L]] <- if (identical(
      classification$status, "STOPPED_FOR_REVIEW"
    )) "REVIEW_REQUIRED" else "FAIL"
  }
  actions <- rep("NONE", 8L)
  actions[[1L]] <- classification$action
  observed <- rep(NA_character_, 8L)
  observed[[1L]] <- classification$status
  note <- rep(if (identical(classification$status, "SUCCESS")) "" else
                "The run stopped before this check was completed.", 8L)
  note[[1L]] <- classification$note
  if (nrow(qc_evidence)) {
    fallback <- which(qc_evidence$observation_code == "NARROW_FALLBACK_ACTIVATED")
    missing <- which(qc_evidence$observation_code %in% c(
      "ANNOTATION_REFERENCE_MISSING_REQUIRED",
      "GENE_LEVEL_NOT_GENERATED_MISSING_REFERENCE"
    ))
    if (length(fallback)) {
      status[[3L]] <- "PASS_WITH_NOTE"; actions[[3L]] <- "REVIEW_NOTES"
    }
    if (any(qc_evidence$observation_code == "ANNOTATION_EXCLUDED_FEATURES")) {
      status[[6L]] <- "PASS_WITH_NOTE"; actions[[6L]] <- "REVIEW_NOTES"
    }
    if (any(qc_evidence$observation_code == "GENE_LEVEL_DUPLICATE_GROUPS")) {
      status[[7L]] <- "PASS_WITH_NOTE"; actions[[7L]] <- "REVIEW_NOTES"
    }
    if (any(qc_evidence$observation_code == "ANNOTATION_REFERENCE_NOT_APPLICABLE")) {
      status[[6L]] <- "NOT_APPLICABLE"
    }
    if (any(qc_evidence$observation_code == "GENE_LEVEL_NOT_APPLICABLE")) {
      status[[7L]] <- "NOT_APPLICABLE"
    }
    if (length(missing)) {
      status[c(6L, 7L)] <- "REVIEW_REQUIRED"
      actions[c(6L, 7L)] <- "MANUAL_SCIENTIFIC_REVIEW"
    }
  }
  data.frame(
    record_type = rep("qc_summary", 8L), schema_version = rep("1", 8L),
    check_id = STAGE2_10_QC_CHECKS, category = STAGE2_10_QC_CATEGORIES,
    status = status, observed_value = observed,
    action_required_code = actions, evidence_path = rep(NA_character_, 8L),
    note = note, stringsAsFactors = FALSE
  )
}

stage2_10_overall_qc <- function(status) {
  if (any(status == "FAIL")) return("FAIL")
  if (any(status == "REVIEW_REQUIRED")) return("REVIEW_REQUIRED")
  if (any(status == "PASS_WITH_NOTE")) return("PASS_WITH_NOTE")
  applicable <- status[!status %in% c("NOT_APPLICABLE", "NOT_EVALUATED")]
  if (length(applicable) && all(applicable == "PASS") &&
      !any(status == "NOT_EVALUATED")) return("PASS")
  "NOT_COMPLETED"
}

stage2_10_projection <- function(
    execution_context, scientific_reason_evidence, operational_evidence,
    qc_evidence, action_observations) {
  classification <- stage2_10_classification(
    scientific_reason_evidence, operational_evidence, action_observations
  )
  qc <- stage2_10_qc_projection(classification, qc_evidence)
  action <- if (identical(classification$status, "SUCCESS")) {
    qc_actions <- unique(qc$action_required_code)
    if ("MANUAL_SCIENTIFIC_REVIEW" %in% qc_actions) {
      "MANUAL_SCIENTIFIC_REVIEW"
    } else if ("REVIEW_NOTES" %in% qc_actions) "REVIEW_NOTES" else "NONE"
  } else classification$action
  science_codes <- scientific_reason_evidence$reason_code
  science_codes <- science_codes[!is.na(science_codes) & nzchar(science_codes)]
  public_codes <- unique(c(
    science_codes,
    if (!is.na(classification$category)) classification$category else character()
  ))
  segments <- stage2_10_message_segments(
    classification, execution_context, operational_evidence, action_observations
  )
  exit_mode <- if (classification$status %in% c("SUCCESS", "STOPPED_FOR_REVIEW")) {
    "RETURN_STATUS"
  } else "PROPAGATE_ERROR"
  exit_code <- switch(classification$status, SUCCESS = 0L,
                      STOPPED_FOR_REVIEW = 3L, FAILED = 1L)
  publication <- if (identical(classification$status, "SUCCESS")) {
    "FINAL_PUBLICATION_ALLOWED"
  } else "SUPPRESSED"
  overall <- stage2_10_overall_qc(qc$status)
  compatibility <- list(
    qc_summary = qc,
    run_manifest_terminal = data.frame(
      run_status = classification$status, overall_qc_status = overall,
      action_required_code = action, failure_stage = classification$stage,
      failure_reason_code = classification$category,
      stringsAsFactors = FALSE
    ),
    stage1_terminal = list(
      terminal_status = classification$status, exit_code = exit_code,
      reason_codes = public_codes,
      success_marker = identical(classification$status, "SUCCESS")
    ),
    readme_terminal = list(
      run_status = classification$status, failure_stage = classification$stage,
      failure_reason_code = classification$category,
      reason_text = if (nrow(scientific_reason_evidence)) {
        paste(scientific_reason_evidence$reason_text, collapse = " | ")
      } else {
        error <- stage2_10_latest_error(operational_evidence)
        if (is.null(error)) "" else error$message[[1L]]
      },
      action_required_text = stage2_10_action_text(action)
    ),
    cli_terminal = list(
      message_segments = segments, exit_mode = exit_mode, exit_code = exit_code
    )
  )
  payload <- list(
    terminal_status = classification$status,
    normalized_public_reason_codes = public_codes,
    scientific_reasons = scientific_reason_evidence,
    failure_stage = classification$stage,
    action_required_code = action,
    action_required_text = stage2_10_action_text(action),
    overall_qc_status = overall, message_segments = segments,
    exit_mode = exit_mode, exit_code = exit_code,
    publication_decision = publication,
    compatibility_projections = compatibility
  )
  c(payload, list(projection_digest = stage2_10_digest(payload)))
}

stage2_10_last_observation <- function(action_observations, directive) {
  rows <- action_observations[
    action_observations$directive_digest == directive$directive_digest,
    , drop = FALSE
  ]
  if (nrow(rows) != 1L) {
    stage2_10_abort("A non-final directive requires exactly one observation.")
  }
  if (!identical(rows$action[[1L]], directive$action)) {
    stage2_10_abort("Action observation is bound to the wrong action.")
  }
  rows
}

stage2_10_initial_mechanics_state <- function(execution_context) {
  list(
    record_set_state = "NONE",
    records_written_count = 0L,
    location_state = if (identical(
      execution_context$staging_state, "CREATED"
    )) "STAGING" else "ABSENT",
    archive_state = "NOT_APPLICABLE"
  )
}

stage2_10_token_matches <- function(token, value, prior, field) {
  if (identical(token, "CARRY_FORWARD")) return(identical(value, prior[[field]]))
  choices <- switch(
    token,
    NONE_OR_PARTIAL_OR_MATERIALIZED_OR_VALIDATED =
      c("NONE", "PARTIAL", "MATERIALIZED", "VALIDATED"),
    NONE_OR_PARTIAL_OR_MATERIALIZED = c("NONE", "PARTIAL", "MATERIALIZED"),
    FAILED_ROOT_OR_STAGING = c("FAILED_ROOT", "STAGING"),
    ABSENT_OR_STAGING_OR_UNKNOWN = c("ABSENT", "STAGING", "UNKNOWN"),
    token
  )
  value %in% choices
}

stage2_10_normalized_outcome <- function(observation) {
  outcome <- observation$outcome[[1L]]
  if (!identical(outcome, "failed") ||
      !observation$action[[1L]] %in% c(
        "MATERIALIZE_SUCCESS_RECORDS", "MATERIALIZE_NON_SUCCESS_RECORDS"
      )) return(outcome)
  switch(
    observation$record_set_state[[1L]],
    NONE = "failed_none", PARTIAL = "failed_partial", outcome
  )
}

stage2_10_transition <- function(state, action, observation,
                                 execution_context, previous_observation = NULL) {
  prior <- if (is.null(previous_observation)) {
    stage2_10_initial_mechanics_state(execution_context)
  } else list(
    record_set_state = previous_observation$record_set_state[[1L]],
    records_written_count = previous_observation$records_written_count[[1L]],
    location_state = previous_observation$location_state[[1L]],
    archive_state = previous_observation$archive_state[[1L]]
  )
  candidates <- stage2_10_contract_table[
    stage2_10_contract_table$current_state == state &
      stage2_10_contract_table$action == action &
      stage2_10_contract_table$observation_outcome ==
        stage2_10_normalized_outcome(observation), , drop = FALSE
  ]
  matches <- if (!nrow(candidates)) logical() else vapply(
    seq_len(nrow(candidates)), function(index) {
      row <- candidates[index, , drop = FALSE]
      stage2_10_token_matches(
        row$record_set_state[[1L]], observation$record_set_state[[1L]],
        prior, "record_set_state"
      ) && stage2_10_token_matches(
        row$location_state[[1L]], observation$location_state[[1L]],
        prior, "location_state"
      ) && stage2_10_token_matches(
        row$archive_state[[1L]], observation$archive_state[[1L]],
        prior, "archive_state"
      )
    }, logical(1)
  )
  candidates <- candidates[matches, , drop = FALSE]
  if (nrow(candidates) != 1L) {
    stage2_10_abort("Action observation does not match a legal transition.")
  }
  candidates$state_after[[1L]]
}

stage2_10_append_previous <- function(protocol_history, previous_directive,
                                      action_observations, execution_context) {
  if (is.null(previous_directive)) {
    if (nrow(protocol_history)) {
      stage2_10_abort("Initial directive requires empty protocol history.")
    }
    return(list(history = protocol_history, observation = NULL,
                state = NULL))
  }
  if (identical(previous_directive$action, "FINALIZE")) {
    stage2_10_abort("No directive may follow FINALIZE.")
  }
  if (!identical(protocol_history, previous_directive$protocol_history)) {
    stage2_10_abort("Protocol history does not match the previous directive.")
  }
  observation <- stage2_10_last_observation(action_observations, previous_directive)
  if (!identical(observation$record_projection_digest[[1L]],
                 previous_directive$terminal_projection_digest)) {
    stage2_10_abort("Observation is bound to a different terminal projection.")
  }
  before <- previous_directive$protocol_state
  after <- stage2_10_transition(
    before, previous_directive$action, observation, execution_context,
    if (nrow(action_observations) > 1L) {
      action_observations[nrow(action_observations) - 1L, , drop = FALSE]
    } else NULL
  )
  entry <- data.frame(
    sequence = as.integer(nrow(protocol_history) + 1L),
    state_before = before, action = previous_directive$action,
    directive_digest = previous_directive$directive_digest,
    terminal_projection_digest = previous_directive$terminal_projection_digest,
    observation_id = observation$observation_id,
    observation_digest = observation$observation_digest,
    state_after = after, stringsAsFactors = FALSE
  )
  list(history = rbind(protocol_history, entry), observation = observation,
       state = after)
}

stage2_10_next_action <- function(state, previous_observation,
                                  execution_context) {
  if (is.null(state)) return(NULL)
  switch(
    state,
    SUCCESS_RECORDS_MATERIALIZED = "VALIDATE_SUCCESS_RECORDS",
    SUCCESS_RECORDS_VALIDATED = "ARCHIVE_EXISTING",
    ARCHIVE_RESOLVED = "PUBLISH_ATOMIC",
    PUBLISH_ATTEMPTED = if (identical(
      previous_observation$outcome[[1L]], "completed"
    )) "FINALIZE" else "RESTORE_ARCHIVED",
    ARCHIVE_RESTORE_ATTEMPTED = if (isTRUE(
      execution_context$preserve_failed_runs
    )) "RETAIN_NONFINAL" else "DISCARD_NONFINAL",
    NONFINAL_DISPOSITION_PENDING = if (isTRUE(
      execution_context$preserve_failed_runs
    )) "RETAIN_NONFINAL" else "DISCARD_NONFINAL",
    NONFINAL_LOCATION_RESOLVED = if (
      !is.null(previous_observation) &&
        previous_observation$action[[1L]] == "RETAIN_NONFINAL" &&
        previous_observation$outcome[[1L]] %in%
          c("completed", "fallback_retained_in_place")
    ) "MATERIALIZE_NON_SUCCESS_RECORDS" else "FINALIZE",
    NON_SUCCESS_RECORDS_MATERIALIZED = "VALIDATE_NON_SUCCESS_RECORDS",
    NON_SUCCESS_RECORD_FINALIZATION_FAILED = "FINALIZE",
    NON_SUCCESS_RECORDS_VALIDATED = "FINALIZE",
    stage2_10_abort("Protocol state has no legal next action.")
  )
}

stage2_10_policy_digest <- function() {
  stage2_10_digest(list(
    policy_id = STAGE2_10_POLICY_ID,
    directive_schema_id = STAGE2_10_DIRECTIVE_SCHEMA_ID,
    fact_schema_id = STAGE2_10_FACT_SCHEMA_ID,
    states = STAGE2_10_STATES, actions = STAGE2_10_ACTIONS,
    transition_contract = stage2_10_contract_table,
    terminal_status = c("SUCCESS", "STOPPED_FOR_REVIEW", "FAILED"),
    precedence = c(
      "DEPENDENCY", "SCIENTIFIC_REVIEW", "EXTERNAL_ACCESS",
      "ENVIRONMENT_SETUP", "OUTPUT_VALIDATION", "PIPELINE_EXECUTION"
    ),
    digest = "SHA-256(serialize(object,NULL,ascii=FALSE,version=3))"
  ))
}

stage2_10_input_object <- function(
    scope_identity, execution_context, scientific_bindings,
    scientific_reason_evidence, operational_evidence, qc_evidence,
    action_observations, protocol_history, previous_directive) {
  list(
    scope_identity = scope_identity, execution_context = execution_context,
    scientific_bindings = scientific_bindings,
    scientific_reason_evidence = scientific_reason_evidence,
    operational_evidence = operational_evidence, qc_evidence = qc_evidence,
    action_observations = action_observations,
    protocol_history = protocol_history,
    previous_directive = previous_directive
  )
}

derive_lifecycle_terminal_directive <- function(
    scope_identity, execution_context, scientific_bindings,
    scientific_reason_evidence, operational_evidence, qc_evidence,
    action_observations, protocol_history, previous_directive) {
  stage2_10_validate_inputs(
    scope_identity, execution_context, scientific_bindings,
    scientific_reason_evidence, operational_evidence, qc_evidence,
    action_observations, protocol_history, previous_directive
  )
  advanced <- stage2_10_append_previous(
    protocol_history, previous_directive, action_observations,
    execution_context
  )
  projection <- stage2_10_projection(
    execution_context, scientific_reason_evidence, operational_evidence,
    qc_evidence, action_observations
  )
  if (is.null(previous_directive)) {
    state <- if (identical(projection$terminal_status, "SUCCESS")) {
      "START"
    } else "NONFINAL_DISPOSITION_PENDING"
    action <- if (identical(state, "START")) {
      "MATERIALIZE_SUCCESS_RECORDS"
    } else if (isTRUE(execution_context$preserve_failed_runs)) {
      "RETAIN_NONFINAL"
    } else "DISCARD_NONFINAL"
  } else {
    state <- advanced$state
    action <- stage2_10_next_action(
      state, advanced$observation, execution_context
    )
  }
  allowed <- stage2_10_contract_table[
    stage2_10_contract_table$current_state == state &
      stage2_10_contract_table$action == action, , drop = FALSE
  ]
  if (!nrow(allowed)) stage2_10_abort("No executable transition exists.")
  inputs <- stage2_10_input_object(
    scope_identity, execution_context, scientific_bindings,
    scientific_reason_evidence, operational_evidence, qc_evidence,
    action_observations, protocol_history, previous_directive
  )
  bindings <- list(
    owner_a = stats::setNames(vapply(scientific_bindings$owner_a, function(x) {
      x$fact_digest
    }, character(1)), names(scientific_bindings$owner_a)),
    owner_b = stats::setNames(vapply(scientific_bindings$owner_b, function(x) {
      x$fact_digest
    }, character(1)), names(scientific_bindings$owner_b)),
    owner_c = if (is.null(scientific_bindings$owner_c)) NA_character_ else
      scientific_bindings$owner_c$fact_digest
  )
  payload <- list(
    schema_id = STAGE2_10_DIRECTIVE_SCHEMA_ID,
    policy_id = STAGE2_10_POLICY_ID, scope_identity = scope_identity,
    protocol_state = state,
    directive_sequence = as.integer(nrow(advanced$history) + 1L),
    action = action, authorized_adapter = stage2_10_action_adapter(action),
    finalization_authorized = identical(action, "FINALIZE"),
    provisional_terminal_class = switch(
      projection$terminal_status, SUCCESS = "SUCCESS_CANDIDATE",
      STOPPED_FOR_REVIEW = "REVIEW_CANDIDATE", FAILED = "FAILURE_CANDIDATE"
    ),
    terminal_projection = projection,
    terminal_projection_digest = projection$projection_digest,
    allowed_observation_contract = allowed,
    consumed_scientific_reason_ids = scientific_reason_evidence$reason_id,
    consumed_operational_evidence_ids = operational_evidence$evidence_id,
    consumed_qc_evidence_ids = qc_evidence$evidence_binding_id,
    consumed_action_observation_ids = action_observations$observation_id,
    upstream_bindings = bindings, protocol_history = advanced$history,
    input_digest = stage2_10_digest(inputs),
    history_digest = stage2_10_digest(advanced$history),
    policy_digest = stage2_10_policy_digest()
  )
  with_payload <- c(payload, list(
    directive_payload_digest = stage2_10_digest(payload)
  ))
  directive <- c(with_payload, list(
    directive_digest = stage2_10_digest(with_payload)
  ))
  stopifnot(identical(names(directive), STAGE2_10_DIRECTIVE_FIELDS))
  directive
}

validate_lifecycle_terminal_directive <- function(
    directive, scope_identity, execution_context, scientific_bindings,
    scientific_reason_evidence, operational_evidence, qc_evidence,
    action_observations, protocol_history, previous_directive) {
  expected <- tryCatch(
    derive_lifecycle_terminal_directive(
      scope_identity, execution_context, scientific_bindings,
      scientific_reason_evidence, operational_evidence, qc_evidence,
      action_observations, protocol_history, previous_directive
    ), error = identity
  )
  if (inherits(expected, "error")) {
    return(list(valid = FALSE, reasons = conditionMessage(expected)))
  }
  valid <- identical(directive, expected)
  list(valid = valid, reasons = if (valid) character() else
    "Directive is not identical to the canonical Owner D derivation.")
}

stage2_10_record_authority <- function(finalize_directive) {
  history <- finalize_directive$protocol_history
  if (!nrow(history)) return("UNAVAILABLE")
  last <- tail(history, 1L)
  if (last$state_after %in% c(
    "PUBLISH_ATTEMPTED", "NON_SUCCESS_RECORDS_VALIDATED"
  )) "VALIDATED" else "UNAVAILABLE"
}

derive_lifecycle_terminal_fact <- function(
    finalize_directive, scope_identity, execution_context, scientific_bindings,
    scientific_reason_evidence, operational_evidence, qc_evidence,
    action_observations, protocol_history, previous_directive) {
  if (!is.list(finalize_directive) ||
      !identical(names(finalize_directive), STAGE2_10_DIRECTIVE_FIELDS) ||
      !identical(finalize_directive$action, "FINALIZE") ||
      !isTRUE(finalize_directive$finalization_authorized)) {
    stage2_10_abort("Final fact requires a validated FINALIZE directive.")
  }
  if (!identical(protocol_history, finalize_directive$protocol_history)) {
    stage2_10_abort("Final fact requires the directive's complete pre-final history.")
  }
  final_contract <- stage2_10_contract_table[
    stage2_10_contract_table$current_state ==
      finalize_directive$protocol_state &
      stage2_10_contract_table$action == "FINALIZE" &
      stage2_10_contract_table$final_fact_legal, , drop = FALSE
  ]
  if (nrow(final_contract) != 1L) {
    stage2_10_abort("FINALIZE does not match one legal terminal transition.")
  }
  input_history <- if (is.null(previous_directive)) {
    stage2_10_empty_history()
  } else previous_directive$protocol_history
  validation <- validate_lifecycle_terminal_directive(
    finalize_directive, scope_identity, execution_context, scientific_bindings,
    scientific_reason_evidence, operational_evidence, qc_evidence,
    action_observations, input_history, previous_directive
  )
  if (!isTRUE(validation$valid)) {
    stage2_10_abort("FINALIZE directive is not identical to canonical derivation.")
  }
  final_row <- data.frame(
    sequence = as.integer(nrow(protocol_history) + 1L),
    state_before = finalize_directive$protocol_state, action = "FINALIZE",
    directive_digest = finalize_directive$directive_digest,
    terminal_projection_digest = finalize_directive$terminal_projection_digest,
    observation_id = NA_character_, observation_digest = NA_character_,
    state_after = "FINALIZED", stringsAsFactors = FALSE
  )
  final_history <- rbind(protocol_history, final_row)
  projection <- finalize_directive$terminal_projection
  authority <- stage2_10_record_authority(finalize_directive)
  provenance_without_digest <- list(
    policy_digest = finalize_directive$policy_digest,
    input_digest = finalize_directive$input_digest,
    history_digest = stage2_10_digest(final_history),
    finalize_directive_digest = finalize_directive$directive_digest,
    owner_a_fact_digests = finalize_directive$upstream_bindings$owner_a,
    owner_b_fact_digests = finalize_directive$upstream_bindings$owner_b,
    owner_c_fact_digest = finalize_directive$upstream_bindings$owner_c,
    scientific_reason_evidence_digests = scientific_reason_evidence$evidence_digest,
    operational_evidence_digests = operational_evidence$evidence_digest,
    qc_evidence_digests = qc_evidence$evidence_digest,
    action_observation_digests = action_observations$observation_digest,
    projection_digest = projection$projection_digest
  )
  payload <- list(
    schema_id = STAGE2_10_FACT_SCHEMA_ID, policy_id = STAGE2_10_POLICY_ID,
    scope_identity = scope_identity, execution_context = execution_context,
    terminal_status = projection$terminal_status,
    normalized_public_reason_codes = projection$normalized_public_reason_codes,
    scientific_reasons = projection$scientific_reasons,
    failure_stage = projection$failure_stage,
    action_required_code = projection$action_required_code,
    action_required_text = projection$action_required_text,
    overall_qc_status = projection$overall_qc_status,
    message_segments = projection$message_segments,
    exit_mode = projection$exit_mode, exit_code = projection$exit_code,
    publication_decision = projection$publication_decision,
    record_projection_authority = authority,
    compatibility_projections = projection$compatibility_projections,
    protocol_history = final_history,
    upstream_bindings = finalize_directive$upstream_bindings
  )
  provenance <- c(provenance_without_digest, list(
    fact_payload_digest = stage2_10_digest(c(
      payload, list(provenance = provenance_without_digest)
    ))
  ))
  fact <- c(payload, list(provenance = provenance))
  stopifnot(identical(names(fact), STAGE2_10_FACT_FIELDS))
  fact
}

validate_lifecycle_terminal_fact <- function(
    fact, finalize_directive, scope_identity, execution_context,
    scientific_bindings, scientific_reason_evidence, operational_evidence,
    qc_evidence, action_observations, protocol_history, previous_directive) {
  expected <- tryCatch(
    derive_lifecycle_terminal_fact(
      finalize_directive, scope_identity, execution_context,
      scientific_bindings, scientific_reason_evidence, operational_evidence,
      qc_evidence, action_observations, protocol_history, previous_directive
    ), error = identity
  )
  if (inherits(expected, "error")) {
    return(list(valid = FALSE, reasons = conditionMessage(expected)))
  }
  valid <- identical(fact, expected)
  list(valid = valid, reasons = if (valid) character() else
    "Final fact is not identical to the canonical Owner D derivation.")
}
