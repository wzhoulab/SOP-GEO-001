# SOP-GEO-001 immutable final expression-scale authority.
#
# This module is sourced into an isolated environment. Only the exact derive
# and validate closures are exported by the entrypoint. Slice 2 establishes
# the immutable boundary and deterministic identity machinery; scientific
# decisions are populated in the next dependency-ordered slice.

STAGE2_6_EVIDENCE_FIELDS <- c(
  "schema_id", "scope_id", "source_type", "source_identity", "technology",
  "context_text", "authoritative_text", "candidate_specific_authoritative",
  "sample_description_evidence", "gsm_value_evidence"
)

STAGE2_6_SCALE_FACT_FIELDS <- c(
  "schema_id", "scope_id", "type", "confidence", "scale_id", "scale_label",
  "transform_state", "source_declared_wording", "evidence", "status",
  "numeric_profile_binding", "provenance"
)

STAGE2_6_BINDING_FIELDS <- c(
  "integrity_fact_digest", "numeric_profile_digest",
  "integrity_provenance_digest", "integrity_variant"
)

STAGE2_6_INTEGRITY_FIELDS <- c(
  "schema_id", "variant", "source_identity", "parser_provenance",
  "source_table_schema", "physical_headers", "feature_column",
  "expression_column_indices", "expression_headers", "feature_ids", "matrix",
  "dimensions", "structural_evidence", "numeric_profile", "mapping_binding",
  "provenance"
)

STAGE2_6_NUMERIC_PROFILE_FIELDS <- c(
  "n_features", "n_samples", "minimum", "q01", "median", "q99", "maximum",
  "missing_fraction", "zero_fraction", "negative_fraction", "integer_fraction"
)

STAGE2_6_INTEGRITY_PROVENANCE_FIELDS <- c(
  "schema_id", "digest_encoding", "parsed_candidate_digest",
  "source_identity_digest", "parser_provenance_digest", "matrix_digest",
  "structural_evidence_digest", "numeric_profile_digest",
  "mapping_binding_digest", "fact_payload_digest"
)

STAGE2_6_PROVENANCE_FIELDS <- c(
  "schema_id", "digest_encoding", "evidence_bundle_digest",
  "numeric_profile_binding_digest", "decision_digest", "fact_payload_digest"
)

stage2_6_scale_digest <- function(object) {
  raw <- serialize(object, connection = NULL, ascii = FALSE, version = 3)
  paste0(openssl::sha256(raw))
}

stage2_6_scale_invalid <- function(reasons) {
  reasons <- unique(as.character(reasons))
  structure(
    list(
      message = paste(reasons, collapse = " | "),
      call = NULL,
      reasons = reasons
    ),
    class = c("sop_geo_scale_authority_invalidity", "error", "condition")
  )
}

stage2_6_stop_scale_invalid <- function(...) {
  stop(stage2_6_scale_invalid(c(...)))
}

stage2_6_scalar_text_or_null <- function(value) {
  is.null(value) || (
    is.character(value) && length(value) == 1L && !is.na(value)
  )
}

stage2_6_validate_integrity_input <- function(integrity_fact) {
  reasons <- character()
  if (!is.list(integrity_fact) ||
      !identical(names(integrity_fact), STAGE2_6_INTEGRITY_FIELDS)) {
    return("Scale authority requires the exact 16-field integrity fact.")
  }
  if (!identical(
    integrity_fact$schema_id, "SOP_GEO_MATRIX_INTEGRITY_FACT_V1"
  )) {
    reasons <- c(reasons, "Integrity schema identifier is invalid.")
  }
  if (!is.character(integrity_fact$variant) ||
      length(integrity_fact$variant) != 1L ||
      is.na(integrity_fact$variant) || !nzchar(integrity_fact$variant)) {
    reasons <- c(reasons, "Integrity variant is invalid.")
  }
  if (!is.list(integrity_fact$numeric_profile) || !identical(
    names(integrity_fact$numeric_profile), STAGE2_6_NUMERIC_PROFILE_FIELDS
  )) {
    reasons <- c(reasons, "Integrity numeric-profile schema is invalid.")
  }
  provenance <- integrity_fact$provenance
  if (!is.list(provenance) || !identical(
    names(provenance), STAGE2_6_INTEGRITY_PROVENANCE_FIELDS
  )) {
    reasons <- c(reasons, "Integrity provenance schema is invalid.")
  } else {
    integrity_payload <- integrity_fact[
      STAGE2_6_INTEGRITY_FIELDS != "provenance"
    ]
    if (!identical(
      provenance$numeric_profile_digest,
      stage2_6_scale_digest(integrity_fact$numeric_profile)
    )) {
      reasons <- c(reasons, "Integrity numeric-profile digest is stale.")
    }
    if (!identical(
      provenance$fact_payload_digest,
      stage2_6_scale_digest(integrity_payload)
    )) {
      reasons <- c(reasons, "Integrity fact payload digest is stale.")
    }
  }
  unique(reasons)
}

stage2_6_validate_evidence_bundle <- function(
    evidence_bundle, integrity_fact) {
  reasons <- character()
  if (!is.list(evidence_bundle) || !identical(
    names(evidence_bundle), STAGE2_6_EVIDENCE_FIELDS
  )) {
    return("Scale evidence bundle schema or field order is invalid.")
  }
  if (!identical(
    evidence_bundle$schema_id, "SOP_GEO_SCALE_EVIDENCE_BUNDLE_V1"
  )) {
    reasons <- c(reasons, "Scale evidence schema identifier is invalid.")
  }
  if (!is.character(evidence_bundle$scope_id) ||
      length(evidence_bundle$scope_id) != 1L ||
      is.na(evidence_bundle$scope_id) || !nzchar(evidence_bundle$scope_id)) {
    reasons <- c(reasons, "Scale evidence scope is invalid.")
  }
  if (!stage2_6_scalar_text_or_null(evidence_bundle$source_type) ||
      !stage2_6_scalar_text_or_null(evidence_bundle$technology) ||
      !stage2_6_scalar_text_or_null(evidence_bundle$context_text) ||
      !stage2_6_scalar_text_or_null(evidence_bundle$authoritative_text)) {
    reasons <- c(reasons, "Scale evidence text boundary is invalid.")
  }
  if (!is.logical(evidence_bundle$candidate_specific_authoritative) ||
      length(evidence_bundle$candidate_specific_authoritative) != 1L ||
      is.na(evidence_bundle$candidate_specific_authoritative)) {
    reasons <- c(reasons, "Candidate-specific evidence flag is invalid.")
  }
  if (!identical(
    evidence_bundle$source_identity, integrity_fact$source_identity
  )) {
    reasons <- c(reasons, "Scale evidence source identity is stale.")
  }
  sample_evidence <- evidence_bundle$sample_description_evidence
  if (!is.null(sample_evidence) && (
      !is.data.frame(sample_evidence) ||
      !identical(
        names(sample_evidence), c("field", "text", "n_samples", "evidence")
      ) || !is.character(sample_evidence$field) ||
      !is.character(sample_evidence$text) ||
      !is.integer(sample_evidence$n_samples) ||
      !is.character(sample_evidence$evidence))) {
    reasons <- c(reasons, "Sample-description evidence is malformed.")
  }
  gsm_evidence <- evidence_bundle$gsm_value_evidence
  if (!is.null(gsm_evidence) && (
      !is.list(gsm_evidence) ||
      !identical(
        names(gsm_evidence),
        c(
          "status", "complete_consensus", "consensus",
          "n_expected", "n_confirmed"
        )
      ) || !is.character(gsm_evidence$status) ||
      length(gsm_evidence$status) != 1L || is.na(gsm_evidence$status) ||
      !is.logical(gsm_evidence$complete_consensus) ||
      length(gsm_evidence$complete_consensus) != 1L ||
      is.na(gsm_evidence$complete_consensus) ||
      !is.character(gsm_evidence$consensus) ||
      length(gsm_evidence$consensus) != 1L ||
      !is.integer(gsm_evidence$n_expected) ||
      length(gsm_evidence$n_expected) != 1L ||
      is.na(gsm_evidence$n_expected) || gsm_evidence$n_expected < 0L ||
      !is.integer(gsm_evidence$n_confirmed) ||
      length(gsm_evidence$n_confirmed) != 1L ||
      is.na(gsm_evidence$n_confirmed) || gsm_evidence$n_confirmed < 0L ||
      gsm_evidence$n_confirmed > gsm_evidence$n_expected)) {
    reasons <- c(reasons, "GSM VALUE evidence is malformed.")
  }
  unique(reasons)
}

stage2_6_numeric_profile_binding <- function(integrity_fact) {
  binding <- list(
    integrity_fact_digest = stage2_6_scale_digest(integrity_fact),
    numeric_profile_digest = stage2_6_scale_digest(
      integrity_fact$numeric_profile
    ),
    integrity_provenance_digest = stage2_6_scale_digest(
      integrity_fact$provenance
    ),
    integrity_variant = integrity_fact$variant
  )
  stopifnot(identical(names(binding), STAGE2_6_BINDING_FIELDS))
  binding
}

derive_expression_scale_fact <- function(integrity_fact, evidence_bundle) {
  reasons <- c(
    stage2_6_validate_integrity_input(integrity_fact),
    stage2_6_validate_evidence_bundle(evidence_bundle, integrity_fact)
  )
  reasons <- reasons[nzchar(reasons)]
  if (length(reasons)) stage2_6_stop_scale_invalid(reasons)
  stage2_6_numeric_profile_binding(integrity_fact)
  stage2_6_stop_scale_invalid(
    "Stage 2.6 scientific decisions are intentionally absent at Slice 2."
  )
}

validate_expression_scale_fact <- function(
    scale_fact, integrity_fact, evidence_bundle) {
  reasons <- c(
    stage2_6_validate_integrity_input(integrity_fact),
    stage2_6_validate_evidence_bundle(evidence_bundle, integrity_fact)
  )
  reasons <- reasons[nzchar(reasons)]
  if (!is.list(scale_fact) || !identical(
    names(scale_fact), STAGE2_6_SCALE_FACT_FIELDS
  )) {
    reasons <- c(reasons, "Scale fact schema or field order is invalid.")
  }
  list(valid = !length(reasons), reasons = unique(reasons))
}
