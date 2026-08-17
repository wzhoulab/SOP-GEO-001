stage2_1_runtime_field_names <- c(
  "run_id", "run_started_at", "run_completed_at", "completed_at",
  "pid", "process_id", "staging_path", "run_path", "log_timestamp"
)

stage2_1_scientific_field_names <- c(
  "numeric_values", "roster", "gsm_roster", "mapping", "route_id",
  "source_id", "scale_id", "annotation", "collapse", "run_status",
  "terminal_status", "exit_code", "schema_version", "methods", "claims"
)

stage2_1_composite_identity_valid <- function(value) {
  is.character(value) && length(value) == 1L && !is.na(value) &&
    grepl("^SOP_GEO_SOFTWARE_TREE_SHA256_V1:[0-9a-f]{64}$", value)
}

stage2_1_normalize_runtime_fields <- function(value, field = NULL) {
  if (!is.null(field) && field %in% stage2_1_runtime_field_names) {
    return("<AUTHORIZED_RUNTIME_NONDETERMINISM>")
  }
  if (is.list(value)) {
    result <- value
    for (name in names(result)) {
      result[[name]] <- stage2_1_normalize_runtime_fields(result[[name]], name)
    }
    return(result)
  }
  value
}

stage2_1_compare_values <- function(baseline, candidate,
                                    mode = c("ordinary", "multi_unit")) {
  mode <- match.arg(mode)
  baseline <- stage2_1_normalize_runtime_fields(baseline)
  candidate <- stage2_1_normalize_runtime_fields(candidate)

  identity_fields <- intersect(
    c("software_tree_identity"), intersect(names(baseline), names(candidate))
  )
  for (field in identity_fields) {
    if (!stage2_1_composite_identity_valid(candidate[[field]])) {
      return(list(equal = FALSE, reason = "INVALID_SOFTWARE_TREE_IDENTITY"))
    }
    baseline[[field]] <- "<VERIFIED_SOFTWARE_TREE_IDENTITY>"
    candidate[[field]] <- "<VERIFIED_SOFTWARE_TREE_IDENTITY>"
  }

  if (identical(mode, "multi_unit") && is.list(candidate)) {
    authorized <- c(
      "run_manifest.tsv", "qc_summary.tsv", "configuration_snapshot.tsv",
      "artifact_inventory.tsv", "software_tree_identity",
      "software_tree_manifest.tsv", "captured_runtime_artifacts"
    )
    additions <- setdiff(names(candidate), names(baseline))
    unauthorized <- setdiff(additions, authorized)
    if (length(unauthorized)) {
      return(list(
        equal = FALSE,
        reason = paste("UNAUTHORIZED_MULTI_UNIT_DELTA", paste(unauthorized, collapse = ","))
      ))
    }
    candidate[additions] <- NULL
  }

  if (!identical(baseline, candidate)) {
    shared_science <- intersect(
      stage2_1_scientific_field_names,
      intersect(names(baseline), names(candidate))
    )
    changed_science <- shared_science[vapply(
      shared_science,
      function(name) !identical(baseline[[name]], candidate[[name]]),
      logical(1)
    )]
    reason <- if (length(changed_science)) {
      paste("SCIENTIFIC_OR_CONTRACT_DRIFT", paste(changed_science, collapse = ","))
    } else {
      "UNAUTHORIZED_VALUE_DELTA"
    }
    return(list(equal = FALSE, reason = reason))
  }
  list(equal = TRUE, reason = "EXACT_OR_AUTHORIZED_DELTA")
}
