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
      provenance_reason = as.character(provenance_reason)[[1L]]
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
