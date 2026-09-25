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

stage2_6_text <- function(value) {
  if (is.null(value)) "" else as.character(value)
}

stage2_6_log2_pattern <- paste0(
  "(^|[^a-z0-9])log[[:space:]_-]*(base[[:space:]_-]*)?2([^a-z0-9]|$)|",
  "(^|[^a-z0-9])base[[:space:]_-]*2[[:space:]_-]*(log|logarithm)",
  "([^a-z0-9]|$)|",
  "(^|[^a-z0-9])logarithm[[:space:]_-]*(to[[:space:]_-]*)?",
  "base[[:space:]_-]*2([^a-z0-9]|$)"
)

stage2_6_quantile_pattern <- paste0(
  "(^|[^a-z0-9])quantile[[:space:]_.-]*normali[sz]",
  "(ation|ed|e|ing)?([^a-z0-9]|$)"
)

stage2_6_explicit_log_pattern <- paste0(
  stage2_6_log2_pattern, "|",
  "(^|[^a-z0-9])log[[:space:]_-]*transform(ed|ation)?([^a-z0-9]|$)|",
  "(^|[^a-z0-9])logarithm(ic|ically)?[[:space:]_-]*transform",
  "(ed|ation)?([^a-z0-9]|$)|",
  "(^|[^a-z0-9])log[[:space:]_-]*(base[[:space:]_-]*)?10",
  "([^a-z0-9]|$)|",
  "(^|[^a-z0-9])(natural[[:space:]_-]+log|ln[[:space:]_-]*transform)",
  "([^a-z0-9]|$)|",
  "(^|[^a-z0-9])(rma|gcrma|frma)([^a-z0-9]|$)|",
  "robust multi[- ]?array average"
)

# NanoString/nCounter assay identity. The identity alone never decides the
# scale; it only enables the normalized-count decision when the submitted
# value wording and the recorded source processing agree with it.
stage2_6_nanostring_pattern <- paste0(
  "nanostring|nano[[:space:]_-]*string|ncounter|nano[[:space:]_-]*counter"
)

# Submitted VALUE/scale wording for normalized count abundance. This matches
# the complete-sample wording used by the approved NanoString case
# ("Normalized gene counts") without treating a bare "counts" token as
# sufficient evidence.
stage2_6_normalized_counts_pattern <- paste0(
  "(^|[^a-z0-9])normali[sz]ed[[:space:]_.-]+",
  "(gene[[:space:]_.-]*|transcript[[:space:]_.-]*)?counts?([^a-z0-9]|$)|",
  "(^|[^a-z0-9])(gene[[:space:]_.-]*|transcript[[:space:]_.-]*)?counts?",
  "[[:space:]_.-]+normali[sz]ed([^a-z0-9]|$)"
)

# Explicit percentile/channel-scaling evidence for a linear microarray signal
# scale. A bare "percentile" mention or generic "normalized intensity" is not
# sufficient; the terms must occur as one percentile-scaling statement.
stage2_6_percentile_pattern <- paste0(
  "percentiles?[[:space:]_.-]*",
  "(normali[sz]ed|normali[sz]ation|scaled|scaling|signal|intensit|channel)"
)

stage2_6_label_conflict_decision <- function(
    context, authoritative, candidate_specific_authoritative) {
  patterns <- list(
    raw_counts = "raw[ _.-]*(gene[ _.-]*)?counts?|featurecounts|htseq",
    tpm = "(^|[^a-z])tpm([^a-z]|$)",
    fpkm_rpkm = "fpkm|rpkm",
    cpm = "(^|[^a-z])cpm([^a-z]|$)",
    vst = "vst|variance stabil",
    rlog = "rlog",
    processed_log = paste0(
      stage2_6_log2_pattern, "|log[- ]?transform|",
      "logarithm(ic|ically)?[- ]?transform|",
      "(^|[^a-z0-9])(rma|gcrma|frma)([^a-z0-9]|$)|",
      "robust multi[- ]?array average"
    )
  )
  context_hit <- vapply(patterns, grepl, logical(1), x = context)
  authoritative_hit <- vapply(patterns, grepl, logical(1), x = authoritative)
  declared <- names(which(context_hit | authoritative_hit))
  if (length(declared) > 1L) {
    return(list(result = list(
      type = "conflicting_scale_labels", confidence = "low",
      evidence = paste(
        "Conflicting scale labels detected:", paste(declared, collapse = ", ")
      ),
      path = "multiple_declared_labels"
    )))
  }
  explicit_count <- isTRUE(candidate_specific_authoritative) && grepl(
    paste0(
      "(^|[^a-z0-9])(raw|estimated)[ _.-]*",
      "(gene[ _.-]*|transcript[ _.-]*|isoform[ _.-]*)?counts?",
      "([^a-z0-9]|$)"
    ),
    authoritative, perl = TRUE
  )
  count_conflict <- grepl(
    paste0(
      "(^|[^a-z0-9])(tpm|fpkm|rpkm|cpm)([^a-z0-9]|$)|",
      "normalized[ _.-]*(abundance|expression)|",
      "log([ _.-]*2)?[ _.-]*(transform|scale)|",
      "fold[ _.-]*change|differential[ _.-]*(expression|statistic)|",
      "p[ _.-]*value|q[ _.-]*value|(^|[^a-z0-9])fdr([^a-z0-9]|$)"
    ),
    authoritative, perl = TRUE
  )
  if (explicit_count && count_conflict) {
    return(list(result = list(
      type = "conflicting_scale_labels", confidence = "low",
      evidence = paste0(
        "Candidate-specific count evidence conflicts with normalized, ",
        "transformed, abundance or differential-statistic evidence."
      ),
      path = "candidate_count_conflict"
    )))
  }
  list(
    result = NULL, context_hit = context_hit,
    authoritative_hit = authoritative_hit, explicit_count = explicit_count
  )
}

stage2_6_count_abundance_decision <- function(
    profile, context_hit, authoritative_hit, authoritative, source_type,
    technology, explicit_count, finite_count, cell_count,
    phase = c("uniform", "labeled")) {
  phase <- match.arg(phase)
  count_shape <- profile$integer_fraction >= 0.999 &&
    profile$negative_fraction == 0
  nonnegative <- profile$negative_fraction == 0
  complete_finite_nonnegative <- identical(finite_count, cell_count) &&
    profile$missing_fraction == 0 && nonnegative
  if (source_type == "ncbi_geo_uniform_counts" && count_shape) {
    return(list(
      type = "rnaseq_raw_counts", confidence = "high",
      evidence = c(
        "NCBI uniformly computed counts source",
        "Matrix is non-negative and integer-like"
      ),
      path = "ncbi_uniform_raw"
    ))
  }
  if (phase == "uniform") return(NULL)
  quantifier <- grepl(
    "(^|[^a-z0-9])(salmon|rsem|kallisto)([^a-z0-9]|$)",
    authoritative, perl = TRUE
  )
  if ((authoritative_hit["raw_counts"] ||
       context_hit["raw_counts"]) && count_shape) {
    return(list(
      type = "rnaseq_raw_counts",
      confidence = if (authoritative_hit["raw_counts"]) "high" else "medium",
      evidence = "Raw-count label agrees with a non-negative integer-like matrix",
      path = "labeled_raw"
    ))
  }
  if (technology == "rnaseq" && explicit_count && quantifier &&
      complete_finite_nonnegative && profile$integer_fraction < 0.999) {
    return(list(
      type = "rnaseq_estimated_counts", confidence = "high",
      evidence = c(
        "Candidate-specific metadata explicitly identifies count values",
        paste0(
          "Candidate-specific processing identifies transcript quantification ",
          "that can yield fractional count estimates"
        ),
        paste0(
          "Matrix is finite, non-negative and complete with integer fraction ",
          format(profile$integer_fraction, digits = 6)
        )
      ),
      path = "estimated_counts"
    ))
  }
  if ((authoritative_hit["tpm"] || context_hit["tpm"]) && nonnegative) {
    return(list(
      type = "rnaseq_tpm",
      confidence = if (authoritative_hit["tpm"]) "high" else "medium",
      evidence = "TPM label agrees with a non-negative matrix", path = "tpm"
    ))
  }
  if ((authoritative_hit["fpkm_rpkm"] ||
       context_hit["fpkm_rpkm"]) && nonnegative) {
    return(list(
      type = "rnaseq_fpkm_rpkm",
      confidence = if (authoritative_hit["fpkm_rpkm"]) "high" else "medium",
      evidence = "FPKM/RPKM label agrees with a non-negative matrix",
      path = "fpkm_rpkm"
    ))
  }
  if ((authoritative_hit["cpm"] || context_hit["cpm"]) && nonnegative) {
    return(list(
      type = "rnaseq_cpm",
      confidence = if (authoritative_hit["cpm"]) "high" else "medium",
      evidence = "CPM label agrees with a non-negative matrix", path = "cpm"
    ))
  }
  if (authoritative_hit["vst"] || context_hit["vst"]) {
    return(list(
      type = "rnaseq_vst",
      confidence = if (authoritative_hit["vst"]) "high" else "medium",
      evidence = "VST label detected; high confidence requires processing metadata",
      path = "vst"
    ))
  }
  if (authoritative_hit["rlog"] || context_hit["rlog"]) {
    return(list(
      type = "rnaseq_rlog",
      confidence = if (authoritative_hit["rlog"]) "high" else "medium",
      evidence = "rlog label detected; high confidence requires processing metadata",
      path = "rlog"
    ))
  }
  NULL
}

stage2_6_microarray_log_linear_decision <- function(
    profile, context_hit, authoritative_hit, authoritative, context,
    source_type, technology, phase = c("mas5", "residual")) {
  phase <- match.arg(phase)
  nonnegative <- profile$negative_fraction == 0
  processed_log_shape <- profile$q99 <= 50 && profile$maximum <= 100
  linear_shape <- nonnegative && profile$q99 > 100 && profile$maximum > 1000
  mas5_pattern <- paste0(
    "(^|[^[:alnum:]])mas[[:space:]_.-]*5([.]0)?([^[:alnum:]]|$)|",
    "microarray[[:space:]_.-]*suite[[:space:]_.-]*5([.]0)?"
  )
  explicit_log <- grepl(
    stage2_6_explicit_log_pattern, paste(authoritative, context)
  )
  if (technology == "microarray" && source_type == "series_matrix" &&
      grepl(mas5_pattern, authoritative) && linear_shape && !explicit_log) {
    return(list(
      type = "microarray_processed_linear_intensity", confidence = "high",
      evidence = c(
        "Authoritative processing metadata identifies MAS 5.0",
        paste0(
          "Microarray Series Matrix is non-negative with a high dynamic range ",
          "consistent with processed linear intensity"
        )
      ),
      path = "mas5_linear"
    ))
  }
  if (phase == "mas5") return(NULL)
  if ((authoritative_hit["processed_log"] ||
       context_hit["processed_log"]) && processed_log_shape) {
    return(list(
      type = "processed_log_like",
      confidence = if (authoritative_hit["processed_log"]) "high" else "medium",
      evidence = "Processed log-scale label agrees with the reported processing context",
      path = "processed_log"
    ))
  }
  if (profile$integer_fraction >= 0.999 && nonnegative &&
      profile$maximum > 50) {
    return(list(
      type = "count_like_unknown", confidence = "low",
      evidence = "Numeric profile alone is count-like but does not establish raw counts",
      path = "count_like_unknown"
    ))
  }
  if (nonnegative && profile$q99 <= 30 && profile$maximum <= 100) {
    return(list(
      type = "processed_log_like",
      confidence = if (technology == "microarray" &&
                       source_type == "series_matrix") "medium" else "low",
      evidence = "Numeric range is compatible with processed log-scale expression but is not definitive",
      path = "numeric_processed_log"
    ))
  }
  if (nonnegative) {
    return(list(
      type = "linear_abundance_unknown", confidence = "low",
      evidence = "Matrix is non-negative but its scale is not identifiable",
      path = "linear_unknown"
    ))
  }
  list(
    type = "transformed_unknown", confidence = "low",
    evidence = "Negative values indicate an unspecified transformed or centered scale",
    path = "transformed_unknown"
  )
}

stage2_6_quantile_linear_decision <- function(
    profile, authoritative, gsm_consensus, source_type, technology) {
  primary_quantile <- grepl(stage2_6_quantile_pattern, authoritative)
  gsm_quantile <- grepl(stage2_6_quantile_pattern, gsm_consensus)
  explicit_log <- grepl(
    stage2_6_explicit_log_pattern, paste(authoritative, gsm_consensus)
  )
  linear_shape <- profile$negative_fraction == 0 &&
    profile$q99 > 100 && profile$maximum > 1000
  supported <- technology == "microarray" && source_type == "series_matrix"
  status <- if (!supported) {
    "unsupported_context"
  } else if (!primary_quantile) {
    "primary_quantile_metadata_missing"
  } else if (!gsm_quantile) {
    "gsm_quantile_consensus_missing"
  } else if (explicit_log) {
    "explicit_log_conflict"
  } else if (!linear_shape) {
    "numeric_profile_mismatch"
  } else {
    "eligible"
  }
  list(
    eligible = identical(status, "eligible"), status = status,
    evidence = c(
      if (primary_quantile) {
        "Primary GEO processing metadata identifies quantile normalization"
      },
      if (gsm_quantile) {
        "Complete GSM VALUE-description consensus identifies quantile-normalized values"
      },
      if (linear_shape) {
        paste0(
          "Series Matrix is non-negative with q99 > 100 and maximum > 1000, ",
          "supporting processed linear intensity"
        )
      },
      if (explicit_log) {
        "Explicit log-transformation evidence conflicts with a linear-intensity decision"
      }
    )
  )
}

# Approved controlled scale: source-provided, non-log normalized NanoString/
# nCounter gene-count abundance. It requires explicit assay identity, recorded
# submitter normalization processing, submitted normalized-count value wording
# and a complete consistent GSM VALUE consensus; numeric shape is only a
# non-negativity/completeness consistency check. It never becomes raw RNA-seq
# counts or a microarray fluorescence intensity.
stage2_6_nanostring_normalized_decision <- function(
    profile, authoritative, gsm, source_type) {
  gsm_complete <- is.list(gsm) && isTRUE(gsm$complete_consensus)
  gsm_consensus <- if (gsm_complete) stage2_6_text(gsm$consensus) else ""
  supported <- identical(source_type, "series_matrix")
  identity <- grepl(stage2_6_nanostring_pattern, authoritative) ||
    grepl(stage2_6_nanostring_pattern, tolower(gsm_consensus))
  processing <- grepl("normali[sz]", authoritative)
  value_wording <- grepl(
    stage2_6_normalized_counts_pattern, tolower(gsm_consensus)
  )
  explicit_log <- grepl(
    stage2_6_explicit_log_pattern,
    paste(tolower(authoritative), tolower(gsm_consensus))
  )
  consistent_profile <- profile$missing_fraction == 0 &&
    profile$negative_fraction == 0
  status <- if (!supported) {
    "unsupported_context"
  } else if (!identity) {
    "nanostring_identity_missing"
  } else if (!gsm_complete) {
    "complete_gsm_evidence_missing"
  } else if (!value_wording) {
    "normalized_count_wording_missing"
  } else if (!processing) {
    "source_normalization_processing_missing"
  } else if (explicit_log) {
    "explicit_log_conflict"
  } else if (!consistent_profile) {
    "numeric_profile_mismatch"
  } else {
    "eligible"
  }
  list(
    eligible = identical(status, "eligible"), status = status,
    evidence = c(
      if (identity) {
        "Explicit NanoString/nCounter assay identity is recorded"
      },
      if (gsm_complete) {
        paste0(
          "Complete GSM VALUE-description consensus across ",
          gsm$n_confirmed, "/", gsm$n_expected, " samples: ", gsm_consensus
        )
      },
      if (value_wording) {
        "Submitted VALUE wording identifies normalized gene counts"
      },
      if (processing) {
        "Recorded source processing identifies a normalization step"
      },
      if (explicit_log) {
        "Explicit log-transformation evidence conflicts with the unlogged normalized-count scale"
      },
      if (!consistent_profile) {
        "Matrix is not a complete non-negative abundance table"
      }
    )
  )
}

# Approved controlled scale: source-provided microarray signal intensity
# normalized by percentile/channel scaling, retained on a supported linear
# intensity scale. Distinct from quantile normalization, raw intensity and
# log-transformed expression. Reuses the existing conservative linear-shape
# check; a bare percentile mention, generic normalized-intensity wording or
# the mere absence of "log" is not sufficient.
stage2_6_percentile_linear_decision <- function(
    profile, authoritative, gsm, source_type, technology) {
  gsm_complete <- is.list(gsm) && isTRUE(gsm$complete_consensus)
  gsm_consensus <- if (gsm_complete) stage2_6_text(gsm$consensus) else ""
  primary_percentile <- grepl(
    stage2_6_percentile_pattern, tolower(authoritative)
  )
  gsm_percentile <- grepl(
    stage2_6_percentile_pattern, tolower(gsm_consensus)
  )
  explicit_log <- grepl(
    stage2_6_explicit_log_pattern,
    paste(tolower(authoritative), tolower(gsm_consensus))
  )
  nonnegative <- profile$negative_fraction == 0
  linear_shape <- nonnegative && profile$q99 > 100 &&
    profile$maximum > 1000
  supported <- identical(technology, "microarray") &&
    identical(source_type, "series_matrix")
  status <- if (!supported) {
    "unsupported_context"
  } else if (!gsm_complete) {
    "complete_gsm_consensus_missing"
  } else if (!(primary_percentile || gsm_percentile)) {
    "percentile_scaling_evidence_missing"
  } else if (explicit_log) {
    "explicit_log_conflict"
  } else if (!linear_shape) {
    "numeric_profile_mismatch"
  } else {
    "eligible"
  }
  list(
    eligible = identical(status, "eligible"), status = status,
    evidence = c(
      if (primary_percentile) {
        "Primary GEO processing metadata identifies percentile/channel-scaled signal"
      },
      if (gsm_percentile) {
        "Complete GSM VALUE-description consensus identifies percentile-normalized signal intensity"
      },
      if (linear_shape) {
        paste0(
          "Series Matrix is non-negative with q99 > 100 and maximum > 1000, ",
          "supporting processed linear intensity"
        )
      },
      if (explicit_log) {
        "Explicit log-transformation evidence conflicts with a linear-intensity decision"
      }
    )
  )
}

stage2_6_controlled_projection <- function(type, source_wording, confidence) {
  mapping <- list(
    rnaseq_raw_counts = c("raw_counts", "Raw counts", "none"),
    rnaseq_estimated_counts = c("estimated_counts", "Estimated counts", "none"),
    rnaseq_tpm = c("tpm", "TPM", "none"),
    rnaseq_fpkm_rpkm = c("fpkm_or_rpkm", "FPKM/RPKM", "none"),
    rnaseq_fpkm = c("fpkm_or_rpkm", "FPKM/RPKM", "none"),
    rnaseq_rpkm = c("fpkm_or_rpkm", "FPKM/RPKM", "none"),
    rnaseq_cpm = c("cpm", "CPM", "none"),
    rnaseq_vst = c("vst", "VST", "variance_stabilizing_transform"),
    rnaseq_rlog = c("rlog", "rlog", "regularized_log"),
    microarray_processed_log_like = c(
      "processed_signal_intensity", "Processed signal/intensity",
      "log_transformed"
    ),
    microarray_processed_linear_intensity = c(
      "processed_signal_intensity", "Processed signal/intensity", "none"
    ),
    nanostring_normalized_counts = c(
      "nanostring_normalized_counts", "Normalized NanoString counts", "none"
    ),
    microarray_percentile_scaled_linear_intensity = c(
      "microarray_percentile_scaled_linear_intensity",
      "Percentile-scaled linear intensity", "none"
    ),
    processed_log_like = c(
      "processed_expression", "Processed expression", "log_transformed"
    )
  )
  selected <- if (identical(confidence, "low")) NULL else mapping[[type]]
  if (is.null(selected)) {
    return(list(
      scale_id = NA_character_, scale_label = NA_character_,
      transform_state = NA_character_,
      source_declared_wording = NA_character_
    ))
  }
  list(
    scale_id = selected[[1L]], scale_label = selected[[2L]],
    transform_state = selected[[3L]],
    source_declared_wording = as.character(source_wording)
  )
}

stage2_6_core_decision <- function(
    integrity_fact, evidence_bundle, authoritative_text) {
  profile <- integrity_fact$numeric_profile
  context <- tolower(stage2_6_text(evidence_bundle$context_text))
  authoritative <- tolower(stage2_6_text(authoritative_text))
  source_type <- tolower(stage2_6_text(evidence_bundle$source_type))
  technology <- tolower(stage2_6_text(evidence_bundle$technology))
  conflict <- stage2_6_label_conflict_decision(
    context, authoritative,
    evidence_bundle$candidate_specific_authoritative
  )
  if (!is.null(conflict$result)) return(conflict$result)
  result <- stage2_6_count_abundance_decision(
    profile, conflict$context_hit, conflict$authoritative_hit,
    authoritative, source_type, technology, conflict$explicit_count,
    integrity_fact$structural_evidence$finite_count,
    as.integer(prod(as.integer(integrity_fact$dimensions))), "uniform"
  )
  if (!is.null(result)) return(result)
  result <- stage2_6_microarray_log_linear_decision(
    profile, conflict$context_hit, conflict$authoritative_hit,
    authoritative, context, source_type, technology, "mas5"
  )
  if (!is.null(result)) return(result)
  result <- stage2_6_count_abundance_decision(
    profile, conflict$context_hit, conflict$authoritative_hit,
    authoritative, source_type, technology, conflict$explicit_count,
    integrity_fact$structural_evidence$finite_count,
    as.integer(prod(as.integer(integrity_fact$dimensions))), "labeled"
  )
  if (!is.null(result)) return(result)
  stage2_6_microarray_log_linear_decision(
    profile, conflict$context_hit, conflict$authoritative_hit,
    authoritative, context, source_type, technology, "residual"
  )
}

stage2_6_fact_payload <- function(fact) {
  fact[STAGE2_6_SCALE_FACT_FIELDS != "provenance"]
}

derive_expression_scale_fact <- function(integrity_fact, evidence_bundle) {
  integrity_before <- stage2_6_scale_digest(integrity_fact)
  evidence_before <- stage2_6_scale_digest(evidence_bundle)
  reasons <- c(
    stage2_6_validate_integrity_input(integrity_fact),
    stage2_6_validate_evidence_bundle(evidence_bundle, integrity_fact)
  )
  reasons <- reasons[nzchar(reasons)]
  if (length(reasons)) stage2_6_stop_scale_invalid(reasons)
  binding <- stage2_6_numeric_profile_binding(integrity_fact)

  authoritative <- stage2_6_text(evidence_bundle$authoritative_text)
  initial <- stage2_6_core_decision(
    integrity_fact, evidence_bundle, authoritative
  )
  decision <- initial
  sample_evidence <- evidence_bundle$sample_description_evidence
  if (!is.null(sample_evidence) && nrow(sample_evidence)) {
    authoritative <- paste(
      authoritative, paste(sample_evidence$text, collapse = " ")
    )
    decision <- stage2_6_core_decision(
      integrity_fact, evidence_bundle, authoritative
    )
    helped <- decision$type == "processed_log_like" &&
      decision$confidence == "high" &&
      !(initial$type == "processed_log_like" && initial$confidence == "high")
    if (isTRUE(helped)) {
      decision$evidence <- unique(c(
        decision$evidence, sample_evidence$evidence
      ))
      decision$path <- paste0(decision$path, "+sample_description")
    }
  }

  status <- NA_character_
  gsm <- evidence_bundle$gsm_value_evidence
  primary_quantile <- grepl(
    stage2_6_quantile_pattern, tolower(authoritative)
  )
  gsm_consensus <- if (!is.null(gsm) && isTRUE(gsm$complete_consensus)) {
    stage2_6_text(gsm$consensus)
  } else {
    ""
  }
  gsm_quantile <- grepl(
    stage2_6_quantile_pattern, tolower(gsm_consensus)
  )
  primary_percentile <- grepl(
    stage2_6_percentile_pattern, tolower(authoritative)
  )
  gsm_percentile <- grepl(
    stage2_6_percentile_pattern, tolower(gsm_consensus)
  )
  nanostring_assessment <- stage2_6_nanostring_normalized_decision(
    integrity_fact$numeric_profile, tolower(authoritative), gsm,
    tolower(stage2_6_text(evidence_bundle$source_type))
  )
  if (!is.null(gsm) && isTRUE(gsm$complete_consensus) &&
      grepl(stage2_6_log2_pattern, tolower(gsm_consensus))) {
    gsm_decision <- stage2_6_core_decision(
      integrity_fact, evidence_bundle,
      paste(authoritative, gsm_consensus, collapse = " ")
    )
    if (gsm_decision$type == "processed_log_like" &&
        gsm_decision$confidence == "high") {
      decision <- gsm_decision
      decision$evidence <- unique(c(
        decision$evidence,
        paste0(
          "Complete GSM VALUE-description consensus across ",
          gsm$n_confirmed, "/", gsm$n_expected, " samples: ", gsm_consensus
        )
      ))
      decision$path <- paste0(decision$path, "+gsm_log2")
    }
  } else if (isTRUE(nanostring_assessment$eligible)) {
    decision <- list(
      type = "nanostring_normalized_counts",
      confidence = "high",
      evidence = nanostring_assessment$evidence,
      path = "nanostring_normalized"
    )
    status <- nanostring_assessment$status
  } else if (
    nanostring_assessment$status %in% c(
      "complete_gsm_evidence_missing", "normalized_count_wording_missing",
      "explicit_log_conflict", "numeric_profile_mismatch"
    )
  ) {
    # An identified NanoString assay with incomplete or conflicting normalized
    # count evidence must not be published through a generic numeric-shape
    # label; it stops at low confidence instead.
    decision <- list(
      type = "microarray_linear_intensity_unknown",
      confidence = "low",
      evidence = c(
        paste0(
          "NanoString assay identity is recorded, but the submitted ",
          "normalized-count evidence is incomplete or conflicting"
        ),
        nanostring_assessment$evidence
      ),
      path = "nanostring_normalized_blocked"
    )
  } else if ((primary_quantile || gsm_quantile) &&
             tolower(stage2_6_text(
               evidence_bundle$technology
             )) == "microarray") {
    assessment <- stage2_6_quantile_linear_decision(
      integrity_fact$numeric_profile, tolower(authoritative),
      tolower(gsm_consensus),
      tolower(stage2_6_text(evidence_bundle$source_type)),
      tolower(stage2_6_text(evidence_bundle$technology))
    )
    status <- assessment$status
    if (isTRUE(assessment$eligible)) {
      decision <- list(
        type = "microarray_processed_linear_intensity",
        confidence = "high",
        evidence = unique(c(
          assessment$evidence,
          paste0(
            "Complete GSM VALUE-description consensus across ",
            gsm$n_confirmed, "/", gsm$n_expected, " samples: ", gsm_consensus
          )
        )),
        path = "quantile_linear"
      )
    }
  } else if ((primary_percentile || gsm_percentile) &&
             tolower(stage2_6_text(
               evidence_bundle$technology
             )) == "microarray") {
    percentile_assessment <- stage2_6_percentile_linear_decision(
      integrity_fact$numeric_profile, tolower(authoritative), gsm,
      tolower(stage2_6_text(evidence_bundle$source_type)),
      tolower(stage2_6_text(evidence_bundle$technology))
    )
    status <- percentile_assessment$status
    if (isTRUE(percentile_assessment$eligible)) {
      decision <- list(
        type = "microarray_percentile_scaled_linear_intensity",
        confidence = "high",
        evidence = unique(c(
          percentile_assessment$evidence,
          paste0(
            "Complete GSM VALUE-description consensus across ",
            gsm$n_confirmed, "/", gsm$n_expected, " samples: ", gsm_consensus
          )
        )),
        path = "percentile_linear"
      )
    } else if (
      percentile_assessment$status %in% c(
        "complete_gsm_consensus_missing", "explicit_log_conflict",
        "numeric_profile_mismatch"
      )
    ) {
      # Percentile-scaling evidence with missing or incompatible values must
      # not be silently relabeled through the numeric-shape fallback.
      decision <- list(
        type = "microarray_linear_intensity_unknown",
        confidence = "low",
        evidence = c(
          paste0(
            "Percentile-scaling evidence is recorded, but the complete GSM ",
            "consensus or the numeric profile is inconsistent"
          ),
          percentile_assessment$evidence
        ),
        path = "percentile_linear_blocked"
      )
    }
  }

  if (tolower(stage2_6_text(evidence_bundle$technology)) == "microarray" &&
      decision$type == "processed_log_like") {
    decision$type <- "microarray_processed_log_like"
    decision$path <- paste0(decision$path, "+microarray_type")
  }
  if (tolower(stage2_6_text(evidence_bundle$technology)) == "microarray" &&
      decision$type == "linear_abundance_unknown") {
    decision$type <- "microarray_linear_intensity_unknown"
    decision$path <- paste0(decision$path, "+microarray_type")
  }
  controlled <- stage2_6_controlled_projection(
    decision$type, authoritative, decision$confidence
  )
  decision_payload <- list(
    type = decision$type, confidence = decision$confidence,
    evidence = decision$evidence, status = status, path = decision$path
  )
  fact <- list(
    schema_id = "SOP_GEO_EXPRESSION_SCALE_FACT_V1",
    scope_id = evidence_bundle$scope_id,
    type = decision$type,
    confidence = decision$confidence,
    scale_id = controlled$scale_id,
    scale_label = controlled$scale_label,
    transform_state = controlled$transform_state,
    source_declared_wording = controlled$source_declared_wording,
    evidence = decision$evidence,
    status = status,
    numeric_profile_binding = binding,
    provenance = NULL
  )
  fact$provenance <- list(
    schema_id = "SOP_GEO_SCALE_AUTHORITY_PROVENANCE_V1",
    digest_encoding = paste0(
      "SHA-256(R serialize(object, connection=NULL, ascii=FALSE, version=3))"
    ),
    evidence_bundle_digest = evidence_before,
    numeric_profile_binding_digest = stage2_6_scale_digest(binding),
    decision_digest = stage2_6_scale_digest(decision_payload),
    fact_payload_digest = stage2_6_scale_digest(stage2_6_fact_payload(fact))
  )
  stopifnot(identical(names(fact$provenance), STAGE2_6_PROVENANCE_FIELDS))
  stopifnot(identical(names(fact), STAGE2_6_SCALE_FACT_FIELDS))
  if (!identical(integrity_before, stage2_6_scale_digest(integrity_fact)) ||
      !identical(evidence_before, stage2_6_scale_digest(evidence_bundle))) {
    stage2_6_stop_scale_invalid("Scale derivation mutated an input fact.")
  }
  fact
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
  } else {
    expected <- tryCatch(
      derive_expression_scale_fact(integrity_fact, evidence_bundle),
      error = identity
    )
    if (inherits(expected, "error")) {
      reasons <- c(reasons, conditionMessage(expected))
    } else if (!identical(scale_fact, expected)) {
      reasons <- c(reasons, "Scale fact is stale or mismatched.")
    }
    if (!is.list(scale_fact$numeric_profile_binding) || !identical(
      names(scale_fact$numeric_profile_binding), STAGE2_6_BINDING_FIELDS
    )) {
      reasons <- c(reasons, "Numeric-profile binding schema is invalid.")
    }
    if (!is.list(scale_fact$provenance) || !identical(
      names(scale_fact$provenance), STAGE2_6_PROVENANCE_FIELDS
    )) {
      reasons <- c(reasons, "Scale provenance schema is invalid.")
    }
  }
  list(valid = !length(reasons), reasons = unique(reasons))
}
