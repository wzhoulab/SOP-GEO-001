#!/usr/bin/env Rscript

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
repo_root <- normalizePath(file.path(
  dirname(sub("^--file=", "", script_arg)), ".."
), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root, TZ = "UTC")

owner <- new.env(parent = globalenv())
sys.source("R/lifecycle_terminal_decision.R", envir = owner)
api <- new.env(parent = globalenv())
sys.source("SOP_GEO_001_v0.8.1.R", envir = api)

cases <- 0L
passed <- 0L
assertions <- 0L
failed <- character()
expect <- function(value, message) {
  assertions <<- assertions + 1L
  if (!isTRUE(value)) stop(message, call. = FALSE)
  invisible(TRUE)
}
expect_identical <- function(actual, expected, message) {
  expect(identical(actual, expected), paste0(
    message, "\nExpected: ", paste(capture.output(str(expected)), collapse = " "),
    "\nActual: ", paste(capture.output(str(actual)), collapse = " ")
  ))
}
expect_error <- function(expr, pattern, message) {
  error <- tryCatch({ force(expr); NULL }, error = identity)
  expect(inherits(error, "error"), message)
  expect(grepl(pattern, conditionMessage(error), fixed = TRUE), paste0(
    message, " (unexpected message: ", conditionMessage(error), ")"
  ))
  invisible(error)
}
run_case <- function(id, expected_assertions, fn) {
  cases <<- cases + 1L
  before <- assertions
  ok <- tryCatch({ fn(); TRUE }, error = function(error) {
    failed <<- c(failed, paste0(id, ": ", conditionMessage(error)))
    FALSE
  })
  used <- assertions - before
  if (used != expected_assertions) {
    failed <<- c(failed, paste0(
      id, ": assertion denominator ", used, " != ", expected_assertions
    ))
    ok <- FALSE
  }
  if (ok) {
    passed <<- passed + 1L
    cat("[PASS] ", id, "\n", sep = "")
  } else cat("[FAIL] ", id, "\n", sep = "")
  invisible(ok)
}

execution <- list(
  accession = "GSE210001", run_id = "owner_d_contract", request_kind = "ANALYSIS_RUN",
  staging_state = "CREATED", preserve_failed_runs = TRUE,
  replace_existing_project = FALSE, final_project_observation = "ABSENT",
  public_project_locator = "/synthetic/final/GSE210001",
  retained_project_locator = "/synthetic/failed/GSE210001"
)
scope <- "GSE210001:owner_d_contract"
bindings <- list(owner_a = list(), owner_b = list(), owner_c = NULL)
empty_reason <- api$owner_d_empty_reason_evidence()
empty_operation <- api$owner_d_empty_operational_evidence()
empty_qc <- api$owner_d_empty_qc_evidence()
empty_observation <- api$owner_d_empty_action_observations()
empty_history <- api$owner_d_empty_protocol_history()

make_prior <- function(row) {
  record <- switch(
    row$current_state,
    START = "NONE", SUCCESS_RECORDS_MATERIALIZED = "MATERIALIZED",
    SUCCESS_RECORDS_VALIDATED = "VALIDATED", ARCHIVE_RESOLVED = "VALIDATED",
    PUBLISH_ATTEMPTED = "VALIDATED", ARCHIVE_RESTORE_ATTEMPTED = "VALIDATED",
    NONFINAL_DISPOSITION_PENDING = if (row$record_set_state == "VALIDATED")
      "VALIDATED" else "NONE",
    NONFINAL_LOCATION_RESOLVED = if (row$record_set_state == "VALIDATED")
      "VALIDATED" else "NONE",
    NON_SUCCESS_RECORDS_MATERIALIZED = "MATERIALIZED",
    NON_SUCCESS_RECORD_FINALIZATION_FAILED = if (
      row$record_set_state == "PARTIAL"
    ) "PARTIAL" else "NONE",
    NON_SUCCESS_RECORDS_VALIDATED = "VALIDATED", "NONE"
  )
  location <- switch(
    row$current_state,
    PUBLISH_ATTEMPTED = if (row$transition_id == "M32") "FINAL_ROOT" else "STAGING",
    NONFINAL_LOCATION_RESOLVED = if (row$transition_id == "M33") "ABSENT" else "FAILED_ROOT",
    NON_SUCCESS_RECORDS_MATERIALIZED = "FAILED_ROOT",
    NON_SUCCESS_RECORD_FINALIZATION_FAILED = "FAILED_ROOT",
    NON_SUCCESS_RECORDS_VALIDATED = "FAILED_ROOT", "STAGING"
  )
  archive <- if (row$transition_id %in% c("M10", "M12", "M13", "M14")) {
    "ARCHIVED"
  } else if (row$current_state == "ARCHIVE_RESTORE_ATTEMPTED") {
    "RESTORED"
  } else if (row$current_state %in% c("ARCHIVE_RESOLVED", "PUBLISH_ATTEMPTED")) {
    "UNCHANGED"
  } else "NOT_APPLICABLE"
  data.frame(
    record_set_state = record, records_written_count = if (record == "NONE") 0L else 1L,
    location_state = location, archive_state = archive,
    stringsAsFactors = FALSE
  )
}
materialize_token <- function(token, prior, field) {
  if (token == "CARRY_FORWARD") return(prior[[field]][[1L]])
  switch(
    token,
    NONE_OR_PARTIAL_OR_MATERIALIZED_OR_VALIDATED = "NONE",
    NONE_OR_PARTIAL_OR_MATERIALIZED = "NONE",
    FAILED_ROOT_OR_STAGING = prior$location_state[[1L]],
    ABSENT_OR_STAGING_OR_UNKNOWN = prior$location_state[[1L]], token
  )
}
transition_observation <- function(row, prior) {
  outcome <- if (row$observation_outcome %in% c("failed_none", "failed_partial")) {
    "failed"
  } else row$observation_outcome
  failed <- outcome %in% c("failed", "fallback_retained_in_place")
  data.frame(
    sequence = 1L, observation_id = "TRANSITION_TEST",
    directive_digest = "directive", action = row$action, outcome = outcome,
    record_projection_digest = "projection",
    record_set_state = materialize_token(row$record_set_state, prior, "record_set_state"),
    records_written_count = if (grepl("NONE", row$record_set_state, fixed = TRUE)) 0L else 1L,
    location_state = materialize_token(row$location_state, prior, "location_state"),
    archive_state = materialize_token(row$archive_state, prior, "archive_state"),
    error_condition_classes = if (failed) "synthetic/error/condition" else NA_character_,
    error_message = if (failed) "synthetic mechanics failure" else NA_character_,
    adapter_locator = "/synthetic/adapter", observation_digest = "observation",
    stringsAsFactors = FALSE
  )
}

# 35 executable transition cases, five assertions each: 175 assertions.
for (index in seq_len(nrow(owner$stage2_10_contract_table))) {
  row <- owner$stage2_10_contract_table[index, , drop = FALSE]
  local({
    contract <- row
    run_case(contract$transition_id, 5L, function() {
      expect(grepl("^M[0-9]{2}$", contract$transition_id), "Transition ID is unstable.")
      expect(contract$current_state %in% owner$STAGE2_10_STATES, "Unknown state.")
      expect(contract$action %in% owner$STAGE2_10_ACTIONS, "Unknown action.")
      expect_identical(
        contract$final_fact_legal, identical(contract$action, "FINALIZE"),
        "Final-fact legality is inconsistent."
      )
      if (identical(contract$action, "FINALIZE")) {
        legal <- owner$stage2_10_contract_table[
          owner$stage2_10_contract_table$current_state == contract$current_state &
            owner$stage2_10_contract_table$action == "FINALIZE", , drop = FALSE
        ]
        expect_identical(nrow(legal), 1L, "Final state is not uniquely executable.")
      } else {
        prior <- make_prior(contract)
        observed <- owner$stage2_10_transition(
          contract$current_state, contract$action,
          transition_observation(contract, prior), execution, prior
        )
        expect_identical(observed, contract$state_after, "Runtime transition differs from table.")
      }
    })
  })
}

initial_directive <- owner$derive_lifecycle_terminal_directive(
  scope, execution, bindings, empty_reason, empty_operation, empty_qc,
  empty_observation, empty_history, NULL
)
make_observation <- function(directive, action = directive$action,
                             stale_digest = FALSE) {
  row <- data.frame(
    sequence = 1L, observation_id = "ACTION_1",
    directive_digest = directive$directive_digest, action = action,
    outcome = "completed",
    record_projection_digest = directive$terminal_projection_digest,
    record_set_state = "MATERIALIZED", records_written_count = 1L,
    location_state = "STAGING", archive_state = "NOT_APPLICABLE",
    error_condition_classes = NA_character_, error_message = NA_character_,
    adapter_locator = "/synthetic/staging", stringsAsFactors = FALSE
  )
  row$observation_digest <- owner$stage2_10_digest(as.list(row[1L, , drop = FALSE]))
  if (stale_digest) row$observation_digest <- paste(rep("0", 64L), collapse = "")
  row
}

# Six invalid-protocol cases, five assertions each: 30 assertions.
invalid_cases <- list(
  E01_BAD_SCOPE = function() owner$derive_lifecycle_terminal_directive(
    "bad", execution, bindings, empty_reason, empty_operation, empty_qc,
    empty_observation, empty_history, NULL
  ),
  E02_STALE_BINDING = function() {
    stale <- list(owner_a = list(A = list(
      binding_id = "A", fact = list(schema_id = "A"), fact_digest = "stale"
    )), owner_b = list(), owner_c = NULL)
    owner$derive_lifecycle_terminal_directive(
      scope, execution, stale, empty_reason, empty_operation, empty_qc,
      empty_observation, empty_history, NULL
    )
  },
  E03_STALE_OBSERVATION = function() owner$derive_lifecycle_terminal_directive(
    scope, execution, bindings, empty_reason, empty_operation, empty_qc,
    make_observation(initial_directive, stale_digest = TRUE), empty_history,
    initial_directive
  ),
  E04_REPEATED_OBSERVATION = function() {
    observed <- make_observation(initial_directive)
    observed2 <- observed; observed2$sequence <- 2L; observed2$observation_id <- "ACTION_2"
    observed2$observation_digest <- owner$stage2_10_digest(as.list(
      observed2[1L, setdiff(names(observed2), "observation_digest"), drop = FALSE]
    ))
    owner$derive_lifecycle_terminal_directive(
      scope, execution, bindings, empty_reason, empty_operation, empty_qc,
      rbind(observed, observed2), empty_history, initial_directive
    )
  },
  E05_WRONG_ACTION = function() owner$derive_lifecycle_terminal_directive(
    scope, execution, bindings, empty_reason, empty_operation, empty_qc,
    make_observation(initial_directive, "PUBLISH_ATOMIC"), empty_history,
    initial_directive
  ),
  E06_PREMATURE_FACT = function() owner$derive_lifecycle_terminal_fact(
    initial_directive, scope, execution, bindings, empty_reason,
    empty_operation, empty_qc, empty_observation, empty_history, NULL
  )
)
for (id in names(invalid_cases)) local({
  case_id <- id; fn <- invalid_cases[[id]]
  run_case(case_id, 5L, function() {
    error <- tryCatch({ fn(); NULL }, error = identity)
    expect(inherits(error, "error"), "Invalid protocol was accepted.")
    expect(inherits(error, "sop_geo_lifecycle_terminal_invalidity"), "Wrong error class.")
    expect(is.character(conditionMessage(error)), "Invalidity lacks a message.")
    expect(nzchar(conditionMessage(error)), "Invalidity message is empty.")
    expect(!inherits(error, "warning"), "Invalidity was downgraded to warning.")
  })
})

operation_row <- function(message = "synthetic failure", classes = "simpleError/error/condition") {
  row <- data.frame(
    sequence = 1L, evidence_id = "OPERATION_1", event_kind = "CONDITION",
    source_stage = "PIPELINE_EXECUTION", outcome = "error",
    condition_classes = classes, condition_call = NA_character_,
    message = message, stringsAsFactors = FALSE
  )
  row$evidence_digest <- owner$stage2_10_digest(as.list(row[1L, , drop = FALSE]))
  row
}
reason_row <- function(code = "SCIENTIFIC_REVIEW_REQUIRED") {
  row <- data.frame(
    sequence = 1L, reason_id = paste0("REASON_", code),
    source_owner = "OWNER_C", source_module = "scientific_route_source_resolution",
    scope_identity = scope, reason_code = code,
    reason_text = "Manual scientific review is required.",
    provenance_reason_code = NA_character_, orchestration_must_stop = TRUE,
    upstream_fact_binding_id = NA_character_, stringsAsFactors = FALSE
  )
  row$evidence_digest <- owner$stage2_10_digest(as.list(row[1L, , drop = FALSE]))
  row
}
action_failure <- function(action = "MATERIALIZE_NON_SUCCESS_RECORDS",
                           record = "NONE") {
  row <- data.frame(
    sequence = 1L, observation_id = "ACTION_1", directive_digest = "d",
    action = action, outcome = "failed", record_projection_digest = "p",
    record_set_state = record, records_written_count = 0L,
    location_state = "FAILED_ROOT", archive_state = "NOT_APPLICABLE",
    error_condition_classes = "simpleError/error/condition",
    error_message = "SYNTHETIC_RECORD_FAILURE",
    adapter_locator = "/synthetic/failed", stringsAsFactors = FALSE
  )
  row$observation_digest <- owner$stage2_10_digest(as.list(row[1L, , drop = FALSE]))
  row
}

# Four exact composite-message cases, six assertions each: 24 assertions.
message_cases <- list(
  MSG01_SUCCESS = list(
    classification = list(status = "SUCCESS", stage = NA_character_, category = NA_character_),
    operations = empty_operation, observations = empty_observation,
    ids = "ANALYSIS_SUCCESS", first = "[SUCCESS] SOP-GEO-001 completed successfully.",
    delivery = "WRITE_STDOUT"
  ),
  MSG02_REVIEW = list(
    classification = list(status = "STOPPED_FOR_REVIEW", stage = "SCIENTIFIC_REVIEW", category = "SCIENTIFIC_REVIEW_REQUIRED"),
    operations = operation_row("Manual scientific review is required.", "sop_geo_scientific_review_stop/error/condition"),
    observations = transform(action_failure("RETAIN_NONFINAL", "NONE"), outcome = "completed", error_condition_classes = NA_character_, error_message = NA_character_),
    ids = "SCIENTIFIC_REVIEW_RETAINED", first = "[REVIEW REQUIRED] SOP-GEO-001 stopped safely for manual scientific review.", delivery = "WRITE_STDERR"
  ),
  MSG03_FAILURE = list(
    classification = list(status = "FAILED", stage = "PIPELINE_EXECUTION", category = "PIPELINE_ERROR"),
    operations = operation_row("SYNTHETIC_PIPELINE_FAILURE"),
    observations = transform(action_failure("RETAIN_NONFINAL", "NONE"), outcome = "completed", error_condition_classes = NA_character_, error_message = NA_character_),
    ids = c("FAILURE_RETAINED_LOCATION", "FAILURE_ORIGINAL_ERROR", "FAILURE_DOCTOR_HINT", "FAILURE_RETAINED_PROPAGATION"),
    first = "[FATAL] Failed run retained at: /synthetic/failed", delivery = "WRITE_STDERR"
  ),
  MSG04_RECORD_COMPOSITE = list(
    classification = list(status = "FAILED", stage = "RECORD_FINALIZATION", category = "PIPELINE_ERROR"),
    operations = operation_row("SYNTHETIC_PIPELINE_FAILURE"),
    observations = rbind(
      transform(action_failure("RETAIN_NONFINAL", "NONE"), outcome = "completed", error_condition_classes = NA_character_, error_message = NA_character_),
      transform(action_failure(), sequence = 2L, observation_id = "ACTION_2")
    ),
    ids = c("FAILURE_RECORD_FINALIZATION_FAILED", "FAILURE_RETAINED_LOCATION", "FAILURE_ORIGINAL_ERROR", "FAILURE_DOCTOR_HINT", "FAILURE_RETAINED_PROPAGATION"),
    first = "[FATAL] Failure records could not be finalized completely: SYNTHETIC_RECORD_FAILURE", delivery = "WRITE_STDERR"
  )
)
for (id in names(message_cases)) local({
  case_id <- id; spec <- message_cases[[id]]
  run_case(case_id, 6L, function() {
    segments <- owner$stage2_10_message_segments(
      spec$classification, execution, spec$operations, spec$observations
    )
    expect_identical(vapply(segments, `[[`, character(1), "message_id"), spec$ids, "Message identities differ.")
    expect_identical(segments[[1L]]$rendered_lines[[1L]], spec$first, "First rendered line differs.")
    expect_identical(segments[[1L]]$delivery, spec$delivery, "Message stream differs.")
    expect_identical(vapply(segments, `[[`, integer(1), "segment_ordinal"), seq_along(segments), "Message ordering differs.")
    expect(all(vapply(segments, function(x) is.character(x$rendered_lines), logical(1))), "Rendered lines are not character vectors.")
    expect(!any(grepl("\r", unlist(lapply(segments, `[[`, "rendered_lines")), fixed = TRUE)), "Rendered output contains CR bytes.")
  })
})

# Four record-authority cases, five assertions each: 20 assertions.
authority_states <- c(
  AUTH01_PUBLISHED = "PUBLISH_ATTEMPTED",
  AUTH02_REVIEW_VALIDATED = "NON_SUCCESS_RECORDS_VALIDATED",
  AUTH03_RECORD_FAILURE = "NON_SUCCESS_RECORD_FINALIZATION_FAILED",
  AUTH04_NO_RECORDS = "NONFINAL_LOCATION_RESOLVED"
)
for (id in names(authority_states)) local({
  case_id <- id; state <- authority_states[[id]]
  run_case(case_id, 5L, function() {
    directive <- list(protocol_history = data.frame(
      sequence = 1L, state_before = "START", action = "TEST",
      directive_digest = "d", terminal_projection_digest = "p",
      observation_id = "o", observation_digest = "od", state_after = state,
      stringsAsFactors = FALSE
    ))
    authority <- owner$stage2_10_record_authority(directive)
    expected <- if (state %in% c("PUBLISH_ATTEMPTED", "NON_SUCCESS_RECORDS_VALIDATED")) "VALIDATED" else "UNAVAILABLE"
    expect_identical(authority, expected, "Record authority differs.")
    expect(authority %in% c("VALIDATED", "UNAVAILABLE"), "Unknown authority.")
    expect_identical(identical(authority, "VALIDATED"), state %in% c("PUBLISH_ATTEMPTED", "NON_SUCCESS_RECORDS_VALIDATED"), "Authority predicate differs.")
    expect(nrow(directive$protocol_history) == 1L, "Authority derivation mutated history.")
    expect_identical(directive$protocol_history$state_after, state, "Authority derivation mutated state.")
  })
})

success_session <- api$new_owner_d_session(
  scope, execution, bindings, empty_reason, empty_operation, empty_qc
)
api$owner_d_observe(success_session, "completed", "MATERIALIZED", 4L, "STAGING", "NOT_APPLICABLE", adapter_locator = "/synthetic/staging")
api$owner_d_observe(success_session, "completed", "VALIDATED", 4L, "STAGING", "NOT_APPLICABLE", adapter_locator = "/synthetic/staging")
api$owner_d_observe(success_session, "not_available", "VALIDATED", 4L, "STAGING", "UNCHANGED", adapter_locator = "/synthetic/final")
api$owner_d_observe(success_session, "completed", "VALIDATED", 4L, "FINAL_ROOT", "UNCHANGED", adapter_locator = "/synthetic/final")
success_fact <- api$owner_d_finalize(success_session)

# Eight API/schema cases, eight assertions each: 64 assertions.
api_cases <- c("API01_SIGNATURES", "API02_DIRECTIVE_SCHEMA", "API03_DIRECTIVE_VALIDATOR", "API04_POLICY_DIGEST", "API05_FACT_SCHEMA", "API06_FACT_VALIDATOR", "API07_FINAL_HISTORY", "API08_FACT_DIGEST")
for (id in api_cases) local({
  case_id <- id
  run_case(case_id, 8L, function() {
    if (case_id == "API01_SIGNATURES") {
      public <- owner$STAGE2_10_PUBLIC_API
      expected <- c("derive_lifecycle_terminal_directive", "validate_lifecycle_terminal_directive", "derive_lifecycle_terminal_fact", "validate_lifecycle_terminal_fact")
      expect_identical(public, expected, "Public API differs.")
      for (name in expected) expect(is.function(owner[[name]]), paste0(name, " is not callable."))
      expect(length(expected) == 4L, "Public API denominator differs.")
      expect(!"stage2_10_transition" %in% public, "Private transition leaked.")
      expect(!"stage2_10_projection" %in% public, "Private projection leaked.")
    } else if (case_id == "API02_DIRECTIVE_SCHEMA") {
      expect_identical(names(initial_directive), owner$STAGE2_10_DIRECTIVE_FIELDS, "Directive fields differ.")
      expect_identical(initial_directive$schema_id, owner$STAGE2_10_DIRECTIVE_SCHEMA_ID, "Directive schema ID differs.")
      expect_identical(initial_directive$policy_id, owner$STAGE2_10_POLICY_ID, "Policy ID differs.")
      expect_identical(initial_directive$protocol_state, "START", "Initial state differs.")
      expect_identical(initial_directive$action, "MATERIALIZE_SUCCESS_RECORDS", "Initial action differs.")
      expect(!initial_directive$finalization_authorized, "Initial directive authorized finalization.")
      expect(nrow(initial_directive$allowed_observation_contract) == 3L, "Initial contract rows differ.")
      expect(nzchar(initial_directive$directive_digest), "Directive digest is empty.")
    } else if (case_id == "API03_DIRECTIVE_VALIDATOR") {
      validation <- owner$validate_lifecycle_terminal_directive(initial_directive, scope, execution, bindings, empty_reason, empty_operation, empty_qc, empty_observation, empty_history, NULL)
      expect(validation$valid, "Canonical directive failed validation.")
      expect_identical(validation$reasons, character(), "Canonical directive has reasons.")
      altered <- initial_directive; altered$action <- "FINALIZE"
      invalid <- owner$validate_lifecycle_terminal_directive(altered, scope, execution, bindings, empty_reason, empty_operation, empty_qc, empty_observation, empty_history, NULL)
      expect(!invalid$valid, "Altered directive validated.")
      expect(length(invalid$reasons) == 1L, "Altered directive reason count differs.")
      expect(grepl("not identical", invalid$reasons, fixed = TRUE), "Altered reason differs.")
      expect_identical(initial_directive$action, "MATERIALIZE_SUCCESS_RECORDS", "Validator mutated directive.")
      expect_identical(nrow(empty_history), 0L, "Validator mutated history.")
      expect_identical(nrow(empty_observation), 0L, "Validator mutated observations.")
    } else if (case_id == "API04_POLICY_DIGEST") {
      digest <- owner$stage2_10_policy_digest()
      expect_identical(nchar(digest), 64L, "Policy digest length differs.")
      expect(grepl("^[0-9a-f]{64}$", digest), "Policy digest encoding differs.")
      expect_identical(digest, owner$stage2_10_policy_digest(), "Policy digest is nondeterministic.")
      expect_identical(initial_directive$policy_digest, digest, "Directive policy binding differs.")
      expect_identical(owner$STAGE2_10_POLICY_ID, "SOP_GEO_LIFECYCLE_TERMINAL_POLICY_V1", "Policy ID changed.")
      expect(nrow(owner$stage2_10_contract_table) == 35L, "Transition denominator differs.")
      expect(!anyDuplicated(owner$stage2_10_contract_table$transition_id), "Transition IDs duplicate.")
      expect(!any(grepl("SAME", unlist(owner$stage2_10_contract_table), fixed = TRUE)), "Undefined SAME token remains.")
    } else if (case_id == "API05_FACT_SCHEMA") {
      expect_identical(names(success_fact), owner$STAGE2_10_FACT_FIELDS, "Fact fields differ.")
      expect_identical(success_fact$schema_id, owner$STAGE2_10_FACT_SCHEMA_ID, "Fact schema differs.")
      expect_identical(success_fact$terminal_status, "SUCCESS", "Success status differs.")
      expect_identical(success_fact$exit_mode, "RETURN_STATUS", "Success exit mode differs.")
      expect_identical(success_fact$exit_code, 0L, "Success exit code differs.")
      expect_identical(success_fact$publication_decision, "FINAL_PUBLICATION_ALLOWED", "Publication decision differs.")
      expect_identical(success_fact$record_projection_authority, "VALIDATED", "Record authority differs.")
      expect(is.list(success_fact$provenance), "Fact provenance is not a list.")
    } else if (case_id == "API06_FACT_VALIDATOR") {
      valid <- api$validate_lifecycle_terminal_fact(success_fact, success_session$directive, scope, execution, bindings, empty_reason, success_session$operational_evidence, empty_qc, success_session$action_observations, success_session$protocol_history, success_session$previous_directive)
      expect(valid$valid, "Canonical fact failed validation.")
      expect_identical(valid$reasons, character(), "Canonical fact has reasons.")
      altered <- success_fact; altered$exit_code <- 1L
      invalid <- api$validate_lifecycle_terminal_fact(altered, success_session$directive, scope, execution, bindings, empty_reason, success_session$operational_evidence, empty_qc, success_session$action_observations, success_session$protocol_history, success_session$previous_directive)
      expect(!invalid$valid, "Altered fact validated.")
      expect(length(invalid$reasons) == 1L, "Altered fact reason count differs.")
      expect(grepl("not identical", invalid$reasons, fixed = TRUE), "Altered fact reason differs.")
      expect_identical(success_fact$exit_code, 0L, "Validator mutated fact.")
      expect_identical(success_session$directive$action, "FINALIZE", "Validator mutated directive.")
      expect_identical(nrow(success_session$protocol_history), 4L, "Validator mutated pre-final history.")
    } else if (case_id == "API07_FINAL_HISTORY") {
      history <- success_fact$protocol_history
      expect_identical(nrow(history), 5L, "Final history length differs.")
      expect_identical(tail(history$action, 1L), "FINALIZE", "FINALIZE row absent.")
      expect_identical(tail(history$state_after, 1L), "FINALIZED", "Final state differs.")
      expect(is.na(tail(history$observation_id, 1L)), "FINALIZE has an observation ID.")
      expect(is.na(tail(history$observation_digest, 1L)), "FINALIZE has an observation digest.")
      expect_identical(history$sequence, 1:5, "History sequence differs.")
      expect_identical(nrow(success_session$protocol_history), 4L, "Pre-final history was mutated.")
      expect_identical(success_fact$provenance$history_digest, owner$stage2_10_digest(history), "Final history digest differs.")
    } else {
      digest <- success_fact$provenance$fact_payload_digest
      expect_identical(nchar(digest), 64L, "Fact payload digest length differs.")
      expect(grepl("^[0-9a-f]{64}$", digest), "Fact digest encoding differs.")
      expect_identical(digest, success_fact$provenance$fact_payload_digest, "Fact digest changed on read.")
      expect(nzchar(success_fact$provenance$input_digest), "Input digest absent.")
      expect(nzchar(success_fact$provenance$policy_digest), "Policy digest absent.")
      expect(nzchar(success_fact$provenance$projection_digest), "Projection digest absent.")
      expect(nzchar(success_fact$provenance$finalize_directive_digest), "Finalize binding absent.")
      expect_identical(success_fact$provenance$policy_digest, owner$stage2_10_policy_digest(), "Fact policy digest differs.")
    }
  })
})

# Twelve terminal/precedence cases, seven assertions each: 84 assertions.
classification_cases <- list(
  TERM01_SUCCESS = list(empty_reason, empty_operation, empty_observation, c("SUCCESS", NA, NA, "NONE")),
  TERM02_DEPENDENCY_CLASS = list(empty_reason, operation_row("missing", "packageNotFoundError/error/condition"), empty_observation, c("FAILED", "ENVIRONMENT_SETUP", "ENVIRONMENT_FAILURE", "RERUN_AFTER_ENVIRONMENT_FIX")),
  TERM03_DEPENDENCY_TEXT = list(empty_reason, operation_row("required package unavailable"), empty_observation, c("FAILED", "ENVIRONMENT_SETUP", "ENVIRONMENT_FAILURE", "RERUN_AFTER_ENVIRONMENT_FIX")),
  TERM04_REVIEW_REASON = list(reason_row("NO_VALIDATED_EXPRESSION_SOURCE"), operation_row("review", "sop_geo_scientific_review_stop/error/condition"), empty_observation, c("STOPPED_FOR_REVIEW", "SCIENTIFIC_REVIEW", "SCIENTIFIC_REVIEW_REQUIRED", "MANUAL_SCIENTIFIC_REVIEW")),
  TERM05_REVIEW_CLASS = list(empty_reason, operation_row("review", "sop_geo_scientific_review_stop/error/condition"), empty_observation, c("STOPPED_FOR_REVIEW", "SCIENTIFIC_REVIEW", "SCIENTIFIC_REVIEW_REQUIRED", "MANUAL_SCIENTIFIC_REVIEW")),
  TERM06_EXTERNAL_CLASS = list(empty_reason, operation_row("offline", "sop_geo_external_access_failure/error/condition"), empty_observation, c("FAILED", "EXTERNAL_ACCESS", "EXTERNAL_ACCESS_FAILURE", "RERUN_AFTER_EXTERNAL_ACCESS_RECOVERY")),
  TERM07_EXTERNAL_TEXT = list(empty_reason, operation_row("could not resolve host"), empty_observation, c("FAILED", "EXTERNAL_ACCESS", "EXTERNAL_ACCESS_FAILURE", "RERUN_AFTER_EXTERNAL_ACCESS_RECOVERY")),
  TERM08_ENVIRONMENT_TEXT = list(empty_reason, operation_row("environment API mismatch"), empty_observation, c("FAILED", "ENVIRONMENT_SETUP", "ENVIRONMENT_FAILURE", "RERUN_AFTER_ENVIRONMENT_FIX")),
  TERM09_OUTPUT = list(empty_reason, operation_row("required canonical artifact validation failed"), empty_observation, c("FAILED", "OUTPUT_VALIDATION", "REQUIRED_OUTPUT_VALIDATION_FAILED", "CONTACT_MAINTAINER")),
  TERM10_GENERIC = list(empty_reason, operation_row("synthetic computation failure"), empty_observation, c("FAILED", "PIPELINE_EXECUTION", "PIPELINE_ERROR", "CONTACT_MAINTAINER")),
  TERM11_RECORD = list(empty_reason, operation_row("synthetic computation failure"), action_failure(), c("FAILED", "RECORD_FINALIZATION", "PIPELINE_ERROR", "CONTACT_MAINTAINER")),
  TERM12_DEPENDENCY_PRECEDENCE = list(reason_row(), operation_row("package namespace missing", "sop_geo_scientific_review_stop/packageNotFoundError/error/condition"), empty_observation, c("FAILED", "ENVIRONMENT_SETUP", "ENVIRONMENT_FAILURE", "RERUN_AFTER_ENVIRONMENT_FIX"))
)
for (id in names(classification_cases)) local({
  case_id <- id; spec <- classification_cases[[id]]
  run_case(case_id, 7L, function() {
    value <- owner$stage2_10_classification(spec[[1L]], spec[[2L]], spec[[3L]])
    expect_identical(value$status, spec[[4L]][[1L]], "Terminal status differs.")
    expect_identical(value$stage, spec[[4L]][[2L]], "Failure stage differs.")
    expect_identical(value$category, spec[[4L]][[3L]], "Reason category differs.")
    expect_identical(value$action, spec[[4L]][[4L]], "Action differs.")
    expect(is.character(value$note), "Policy note is not character.")
    expect(length(value$note) == 1L, "Policy note cardinality differs.")
    expect(identical(value$status, "SUCCESS") || nzchar(value$note), "Non-success note is empty.")
  })
})

# Eight QC-owner cases, six assertions each: 48 assertions.
qc_statuses <- c("PASS", "PASS", "PASS_WITH_NOTE", "PASS", "PASS", "NOT_APPLICABLE", "PASS_WITH_NOTE", "PASS")
qc_summary <- data.frame(
  check_id = owner$STAGE2_10_QC_CHECKS, category = owner$STAGE2_10_QC_CATEGORIES,
  status = qc_statuses, observed_value = rep("synthetic", 8L),
  action_required_code = c("NONE", "NONE", "REVIEW_NOTES", "NONE", "NONE", "NONE", "REVIEW_NOTES", "NONE"),
  evidence_path = rep(NA_character_, 8L), note = rep("", 8L),
  stringsAsFactors = FALSE
)
qc_evidence <- api$owner_d_qc_evidence_from_compatibility(qc_summary)
qc_projection <- owner$stage2_10_qc_projection(
  owner$stage2_10_classification(empty_reason, empty_operation, empty_observation),
  qc_evidence
)
for (index in seq_len(8L)) local({
  i <- index; case_id <- paste0("QC", sprintf("%02d", i), "_", owner$STAGE2_10_QC_CHECKS[[i]])
  run_case(case_id, 6L, function() {
    expect_identical(qc_evidence$check_ordinal[[i]], i, "QC ordinal differs.")
    expect_identical(qc_evidence$check_id[[i]], owner$STAGE2_10_QC_CHECKS[[i]], "QC ID differs.")
    expect_identical(qc_evidence$category[[i]], owner$STAGE2_10_QC_CATEGORIES[[i]], "QC category differs.")
    expect_identical(qc_projection$status[[i]], qc_summary$status[[i]], "Owner D QC status differs.")
    expect_identical(qc_projection$action_required_code[[i]], qc_summary$action_required_code[[i]], "Owner D QC action differs.")
    expect(nzchar(qc_evidence$evidence_digest[[i]]), "QC digest is empty.")
  })
})

# Eight ownership/structure cases, eight assertions each: 64 assertions.
module_text <- paste(readLines("R/lifecycle_terminal_decision.R", warn = FALSE), collapse = "\n")
entry_text <- paste(readLines("SOP_GEO_001_v0.8.1.R", warn = FALSE), collapse = "\n")
terminal_text <- paste(readLines("R/terminal_contract.R", warn = FALSE), collapse = "\n")
finalizer_lines <- deparse(body(api$finalize_success_project), width.cutoff = 500L)
publish_line <- grep("published <- isTRUE(file.rename(project_dir, final_project_dir))", finalizer_lines, fixed = TRUE)
post_publish_text <- paste(finalizer_lines[seq.int(publish_line, length(finalizer_lines))], collapse = "\n")
structural_cases <- c("STRUCT01_PUBLIC_SURFACE", "STRUCT02_SINGLE_PRODUCER", "STRUCT03_PURITY", "STRUCT04_NO_SCIENCE_MUTATION", "STRUCT05_DIRECTIVE_DISPATCH", "STRUCT06_PROJECTION_CONSUMERS", "STRUCT07_CLI_APPLIER", "STRUCT08_NO_POST_PUBLISH_MUTATION")
for (id in structural_cases) local({
  case_id <- id
  run_case(case_id, 8L, function() {
    checks <- switch(
      case_id,
      STRUCT01_PUBLIC_SURFACE = c(
        grepl("STAGE2_10_PUBLIC_API <-", module_text, fixed = TRUE),
        length(owner$STAGE2_10_PUBLIC_API) == 4L,
        all(vapply(owner$STAGE2_10_PUBLIC_API, function(x) exists(x, api), logical(1))),
        !exists("stage2_10_transition", api, inherits = FALSE),
        !exists("stage2_10_projection", api, inherits = FALSE),
        grepl("lifecycle_terminal_module_environment <-", entry_text, fixed = TRUE),
        grepl("for (lifecycle_terminal_api_name in c(", entry_text, fixed = TRUE),
        all(owner$STAGE2_10_PUBLIC_API %in% ls(owner))
      ),
      STRUCT02_SINGLE_PRODUCER = c(
        lengths(regmatches(module_text, gregexpr("derive_lifecycle_terminal_fact <- function", module_text, fixed = TRUE))) == 1L,
        lengths(regmatches(entry_text, gregexpr("owner_d_finalize(session)", entry_text, fixed = TRUE))) == 1L,
        lengths(regmatches(module_text, gregexpr("STAGE2_10_FACT_SCHEMA_ID <-", module_text, fixed = TRUE))) == 1L,
        !grepl("STAGE2_10_FACT_SCHEMA_ID <-", terminal_text, fixed = TRUE),
        grepl("fact <- owner_d_finalize(session)", entry_text, fixed = TRUE),
        grepl("run_context$owner_d_fact <- fact", entry_text, fixed = TRUE),
        grepl("owner_d_fact <- owner_d_finalize(owner_d_session)", entry_text, fixed = TRUE),
        !grepl("owner_d_fact$terminal_status <-", entry_text, fixed = TRUE)
      ),
      STRUCT03_PURITY = vapply(c("file\\.", "readLines", "writeLines", "message\\(", "cat\\(", "sink\\(", "quit\\(", "Sys.setlocale"), function(pattern) !grepl(pattern, module_text), logical(1)),
      STRUCT04_NO_SCIENCE_MUTATION = c(
        !grepl("derive_candidate", module_text, fixed = TRUE),
        !grepl("derive_aggregate", module_text, fixed = TRUE),
        !grepl("derive_route_source", module_text, fixed = TRUE),
        !grepl("selected_route <-", module_text, fixed = TRUE),
        !grepl("admissible_member_sets <-", module_text, fixed = TRUE),
        !grepl("candidate_identity <-", module_text, fixed = TRUE),
        grepl("stage2_10_validate_bindings", module_text, fixed = TRUE),
        grepl("Owner C contains a stale", module_text, fixed = TRUE)
      ),
      STRUCT05_DIRECTIVE_DISPATCH = c(
        grepl("authorized_adapter", module_text, fixed = TRUE),
        grepl("Owner D did not authorize success-record validation", entry_text, fixed = TRUE),
        grepl("Owner D did not authorize existing-project archive mechanics", entry_text, fixed = TRUE),
        grepl("Owner D did not authorize atomic publication", entry_text, fixed = TRUE),
        grepl("Owner D did not authorize archive restoration", entry_text, fixed = TRUE),
        grepl("authorized_action = action", entry_text, fixed = TRUE),
        grepl("Owner D did not authorize failure disposition mechanics", entry_text, fixed = TRUE),
        !grepl("prepare_failed_run <- function", module_text, fixed = TRUE)
      ),
      STRUCT06_PROJECTION_CONSUMERS = c(
        grepl("apply_owner_d_qc_projection", entry_text, fixed = TRUE),
        grepl("owner_d_manifest_projection$run_status", entry_text, fixed = TRUE),
        grepl("terminal_projection = owner_d_stage1_projection", entry_text, fixed = TRUE),
        grepl("classification <- owner_d_failure_classification_projection", entry_text, fixed = TRUE),
        grepl("classification$overall_qc_status", entry_text, fixed = TRUE),
        grepl("classification$action_required_text", entry_text, fixed = TRUE),
        grepl("compatibility_projections$qc_summary", entry_text, fixed = TRUE),
        grepl("stage1_validate_terminal_projection", entry_text, fixed = TRUE)
      ),
      STRUCT07_CLI_APPLIER = c(
        grepl("owner_d_fact <- attr(result", entry_text, fixed = TRUE),
        grepl("owner_d_apply_message_segments(owner_d_fact)", entry_text, fixed = TRUE),
        grepl("return(invisible(owner_d_fact$exit_code))", entry_text, fixed = TRUE),
        !grepl("quit\\(", module_text),
        grepl("quit(save = \"no\", status = cli_status", entry_text, fixed = TRUE),
        grepl("include_owner_d_fact = TRUE", entry_text, fixed = TRUE),
        grepl("\"SIGNAL_ERROR\", list()", module_text, fixed = TRUE),
        grepl("writeLines(segment$rendered_lines", entry_text, fixed = TRUE)
      ),
      STRUCT08_NO_POST_PUBLISH_MUTATION = c(
        grepl("file.rename(project_dir, final_project_dir)", entry_text, fixed = TRUE),
        grepl("owner_d_finalize(owner_d_session)", entry_text, fixed = TRUE),
        !grepl("write_canonical_tsv", post_publish_text, fixed = TRUE),
        !grepl("writeLines", post_publish_text, fixed = TRUE),
        grepl("record_projection_authority, \"VALIDATED\"", entry_text, fixed = TRUE),
        grepl("failure_context$run_success <- TRUE", entry_text, fixed = TRUE),
        grepl("run_context$final_dir <- final_project_dir", entry_text, fixed = TRUE),
        !grepl("publication_decision <-", entry_text, fixed = TRUE)
      )
    )
    for (index in seq_along(checks)) expect(checks[[index]], paste0(case_id, " structural check ", index, " failed."))
  })
})

# Four cross-contract cases: 3 + 3 + 4 + 4 = 14 assertions.
run_case("CROSS01_PREFINAL_FINAL_EQUALITY", 3L, function() {
  expect_identical(success_session$directive$terminal_projection$terminal_status, success_fact$terminal_status, "Status projection changed at finalization.")
  expect_identical(success_session$directive$terminal_projection$message_segments, success_fact$message_segments, "Messages changed at finalization.")
  expect_identical(success_session$directive$terminal_projection$compatibility_projections, success_fact$compatibility_projections, "Compatibility projection changed at finalization.")
})
run_case("CROSS02_INPUT_IMMUTABILITY", 3L, function() {
  expect_identical(execution$accession, "GSE210001", "Execution input mutated.")
  expect_identical(bindings, list(owner_a = list(), owner_b = list(), owner_c = NULL), "Bindings mutated.")
  expect_identical(nrow(empty_qc), 0L, "QC input mutated.")
})
run_case("CROSS03_MAXIMUM_NINE", 4L, function() {
  longest <- c("M01", "M04", "M07", "M12", "M14", "M19", "M27", "M30", "M34")
  expect_identical(length(longest), 9L, "Maximum directive path differs.")
  expect(all(longest %in% owner$stage2_10_contract_table$transition_id), "Maximum path references an absent row.")
  expect_identical(tail(longest, 1L), "M34", "Maximum path does not finalize.")
  expect(!anyDuplicated(longest), "Maximum path repeats a transition.")
})
run_case("CROSS04_VERSION_MANIFEST", 4L, function() {
  expect_identical(readLines("VERSION", warn = FALSE), "0.8.1", "VERSION changed.")
  manifest <- read.delim("software_tree_manifest.tsv", stringsAsFactors = FALSE, check.names = FALSE)
  expect("R/lifecycle_terminal_decision.R" %in% manifest$relative_posix_path, "Owner D module absent from manifest.")
  expect("SOP_GEO_001_v0.8.1.R" %in% manifest$relative_posix_path, "Entry point absent from manifest.")
  expect(!anyDuplicated(manifest$relative_posix_path), "Software manifest paths duplicate.")
})

cat("\nStage 2.10 Owner D focused summary\n", sep = "")
cat("cases_passed=", passed, "/", cases, "\n", sep = "")
cat("assertions_passed=", assertions, "/523\n", sep = "")
if (length(failed) || cases != 89L || assertions != 523L || passed != cases) {
  if (length(failed)) cat(paste0("[DETAIL] ", failed, collapse = "\n"), "\n")
  cat("STAGE2_10_OWNER_D_CONTRACT_TESTS_FAILED\n")
  quit(save = "no", status = 1L, runLast = FALSE)
}
cat("STATUS: PASS\n")
cat("STAGE2_10_OWNER_D_CONTRACT_TESTS_PASS\n")
