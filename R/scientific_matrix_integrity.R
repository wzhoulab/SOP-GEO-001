# SOP-GEO-001 immutable matrix/header/numeric integrity owner.
#
# This module is sourced into an isolated environment by the production entry.
# Only derive_matrix_integrity_fact and validate_matrix_integrity_fact are
# exported. All helpers remain reachable only through those two closures.

STAGE2_5_PARSED_CANDIDATE_FIELDS <- c(
  "schema_id", "source_identity", "source_table_schema", "physical_headers",
  "feature_column", "excluded_columns", "expression_column_indices",
  "expression_headers", "feature_ids", "matrix", "parser_evidence"
)

STAGE2_5_INTEGRITY_FACT_FIELDS <- c(
  "schema_id", "variant", "source_identity", "parser_provenance",
  "source_table_schema", "physical_headers", "feature_column",
  "expression_column_indices", "expression_headers", "feature_ids", "matrix",
  "dimensions", "structural_evidence", "numeric_profile", "mapping_binding",
  "provenance"
)

STAGE2_5_MAPPING_BINDING_FIELDS <- c(
  "mapping_fact_digest", "mapping_variant",
  "mapping_expression_header_digest", "mapping_provenance_digest"
)

STAGE2_5_PROVENANCE_FIELDS <- c(
  "schema_id", "digest_encoding", "parsed_candidate_digest",
  "source_identity_digest", "parser_provenance_digest", "matrix_digest",
  "structural_evidence_digest", "numeric_profile_digest",
  "mapping_binding_digest", "fact_payload_digest"
)

stage2_5_integrity_digest <- function(object) {
  raw <- serialize(object, connection = NULL, ascii = FALSE, version = 3)
  paste0(openssl::sha256(raw))
}

stage2_5_integrity_invalid <- function(reasons) {
  reasons <- unique(as.character(reasons))
  structure(
    list(
      message = paste(reasons, collapse = " | "),
      call = NULL,
      reasons = reasons
    ),
    class = c(
      "sop_geo_matrix_integrity_invalidity", "error", "condition"
    )
  )
}

stage2_5_stop_integrity_invalid <- function(...) {
  stop(stage2_5_integrity_invalid(c(...)))
}

stage2_5_profile_matrix <- function(expr) {
  expr <- as.matrix(expr)
  suppressWarnings(storage.mode(expr) <- "numeric")
  finite <- as.numeric(expr[is.finite(expr)])
  if (!length(finite)) {
    stage2_5_stop_integrity_invalid(
      "Expression matrix has no finite numeric values."
    )
  }
  list(
    n_features = nrow(expr),
    n_samples = ncol(expr),
    minimum = min(finite),
    q01 = unname(stats::quantile(finite, 0.01)),
    median = stats::median(finite),
    q99 = unname(stats::quantile(finite, 0.99)),
    maximum = max(finite),
    missing_fraction = mean(is.na(expr)),
    zero_fraction = mean(expr == 0, na.rm = TRUE),
    negative_fraction = mean(expr < 0, na.rm = TRUE),
    integer_fraction = mean(abs(finite - round(finite)) < 1e-8)
  )
}

stage2_5_mapping_inputs <- function(mapping_fact) {
  validation <- validate_validated_gsm_mapping_fact(mapping_fact)
  if (!isTRUE(validation$valid) || !isTRUE(mapping_fact$valid)) {
    stage2_5_stop_integrity_invalid(
      "Matrix integrity requires one validated Stage 2.4 mapping fact."
    )
  }
  mapping_headers <- mapping_fact$mapping$expression_column
  if (!is.character(mapping_headers) || !length(mapping_headers) ||
      anyNA(mapping_headers)) {
    stage2_5_stop_integrity_invalid(
      "Validated mapping fact lacks exact expression headers."
    )
  }
  variant <- mapping_fact$variant
  if (!is.character(variant) || length(variant) != 1L || is.na(variant) ||
      !nzchar(variant)) {
    stage2_5_stop_integrity_invalid(
      "Validated mapping fact variant is malformed."
    )
  }
  list(
    headers = mapping_headers,
    variant = variant,
    provenance = mapping_fact$provenance
  )
}

stage2_5_mapping_binding <- function(mapping_fact) {
  inputs <- stage2_5_mapping_inputs(mapping_fact)
  binding <- list(
    mapping_fact_digest = stage2_5_integrity_digest(mapping_fact),
    mapping_variant = inputs$variant,
    mapping_expression_header_digest = stage2_5_integrity_digest(
      inputs$headers
    ),
    mapping_provenance_digest = stage2_5_integrity_digest(
      inputs$provenance
    )
  )
  stopifnot(identical(names(binding), STAGE2_5_MAPPING_BINDING_FIELDS))
  binding
}

stage2_5_validate_parsed_candidate <- function(parsed_candidate) {
  reasons <- character()
  if (!is.list(parsed_candidate) ||
      !identical(names(parsed_candidate), STAGE2_5_PARSED_CANDIDATE_FIELDS)) {
    return("Parsed candidate schema or field order is invalid.")
  }
  if (!identical(
    parsed_candidate$schema_id, "SOP_GEO_PARSED_CANDIDATE_V1"
  )) {
    reasons <- c(reasons, "Parsed candidate schema identifier is invalid.")
  }
  if (is.null(parsed_candidate$source_identity)) {
    reasons <- c(reasons, "Parsed candidate source identity is missing.")
  }
  if (is.null(parsed_candidate$source_table_schema)) {
    reasons <- c(reasons, "Parsed candidate source-table schema is missing.")
  }
  physical_headers <- parsed_candidate$physical_headers
  expression_headers <- parsed_candidate$expression_headers
  indices <- parsed_candidate$expression_column_indices
  matrix <- parsed_candidate$matrix
  feature_ids <- parsed_candidate$feature_ids
  if (!is.character(physical_headers) || anyNA(physical_headers)) {
    reasons <- c(reasons, "Physical headers are malformed.")
  }
  if (!is.character(parsed_candidate$feature_column) ||
      length(parsed_candidate$feature_column) != 1L) {
    reasons <- c(reasons, "Feature-column identity is malformed.")
  }
  if (!is.character(parsed_candidate$excluded_columns) ||
      anyNA(parsed_candidate$excluded_columns)) {
    reasons <- c(reasons, "Excluded-column evidence is malformed.")
  }
  if (!is.integer(indices) || !length(indices) || anyNA(indices) ||
      any(indices < 1L) || anyDuplicated(indices)) {
    reasons <- c(reasons, "Expression-column indices are malformed.")
  }
  if (!is.character(expression_headers) || !length(expression_headers) ||
      anyNA(expression_headers)) {
    reasons <- c(reasons, "Expression headers are malformed.")
  }
  if (is.integer(indices) && is.character(physical_headers) &&
      length(indices) && !anyNA(indices) &&
      all(indices >= 1L) && all(indices <= length(physical_headers)) &&
      !identical(physical_headers[indices], expression_headers)) {
    reasons <- c(
      reasons,
      "Expression indices do not select the recorded physical headers."
    )
  }
  if (!is.matrix(matrix) || !is.numeric(matrix)) {
    reasons <- c(reasons, "Parsed candidate matrix is not a numeric matrix.")
  } else {
    if (!identical(colnames(matrix), expression_headers)) {
      reasons <- c(reasons, "Matrix columns do not equal expression headers.")
    }
    if (!is.character(feature_ids) || length(feature_ids) != nrow(matrix) ||
        anyNA(feature_ids)) {
      reasons <- c(reasons, "Feature IDs are malformed.")
    } else if (!is.null(rownames(matrix)) &&
               !identical(rownames(matrix), feature_ids)) {
      reasons <- c(reasons, "Matrix rows do not equal feature IDs.")
    }
    if (length(expression_headers) != ncol(matrix)) {
      reasons <- c(reasons, "Expression-header width does not match matrix.")
    }
  }
  if (is.null(parsed_candidate$parser_evidence)) {
    reasons <- c(reasons, "Parser evidence is missing.")
  }
  unique(reasons)
}

stage2_5_structural_evidence <- function(parsed_candidate) {
  matrix <- parsed_candidate$matrix
  headers <- parsed_candidate$expression_headers
  features <- parsed_candidate$feature_ids
  list(
    matrix_class = class(matrix),
    storage_mode = storage.mode(matrix),
    dimensions = dim(matrix),
    dimnames = dimnames(matrix),
    matrix_attributes = attributes(matrix),
    empty_matrix = length(matrix) == 0L || !nrow(matrix) || !ncol(matrix),
    width_matches_headers = identical(ncol(matrix), length(headers)),
    height_matches_features = identical(nrow(matrix), length(features)),
    duplicate_expression_header_count = as.integer(anyDuplicated(headers) > 0L),
    duplicate_feature_id_count = as.integer(anyDuplicated(features) > 0L),
    missing_expression_header_count = sum(is.na(headers)),
    empty_expression_header_count = sum(!is.na(headers) & !nzchar(headers)),
    missing_feature_id_count = sum(is.na(features)),
    empty_feature_id_count = sum(!is.na(features) & !nzchar(features)),
    missing_mask = is.na(matrix),
    nan_mask = is.nan(matrix),
    finite_mask = is.finite(matrix),
    positive_infinite_mask = is.infinite(matrix) & matrix > 0,
    negative_infinite_mask = is.infinite(matrix) & matrix < 0,
    missing_count = sum(is.na(matrix)),
    nan_count = sum(is.nan(matrix)),
    finite_count = sum(is.finite(matrix)),
    positive_infinite_count = sum(is.infinite(matrix) & matrix > 0),
    negative_infinite_count = sum(is.infinite(matrix) & matrix < 0)
  )
}

stage2_5_fact_payload <- function(fact) {
  fact[setdiff(STAGE2_5_INTEGRITY_FACT_FIELDS, "provenance")]
}

derive_matrix_integrity_fact <- function(
    parsed_candidate, validated_mapping_fact, variant) {
  parsed_before <- stage2_5_integrity_digest(parsed_candidate)
  mapping_before <- stage2_5_integrity_digest(validated_mapping_fact)
  reasons <- stage2_5_validate_parsed_candidate(parsed_candidate)
  if (length(reasons)) stop(stage2_5_integrity_invalid(reasons))
  if (!is.character(variant) || length(variant) != 1L || is.na(variant) ||
      !nzchar(variant)) {
    stage2_5_stop_integrity_invalid("Integrity variant is malformed.")
  }
  mapping_inputs <- stage2_5_mapping_inputs(validated_mapping_fact)
  if (!identical(
    parsed_candidate$expression_headers, mapping_inputs$headers
  )) {
    stage2_5_stop_integrity_invalid(
      "Parsed expression headers do not equal mapping headers in order."
    )
  }
  structural <- stage2_5_structural_evidence(parsed_candidate)
  numeric_profile <- stage2_5_profile_matrix(parsed_candidate$matrix)
  binding <- stage2_5_mapping_binding(validated_mapping_fact)
  fact <- list(
    schema_id = "SOP_GEO_MATRIX_INTEGRITY_FACT_V1",
    variant = variant,
    source_identity = parsed_candidate$source_identity,
    parser_provenance = parsed_candidate$parser_evidence,
    source_table_schema = parsed_candidate$source_table_schema,
    physical_headers = parsed_candidate$physical_headers,
    feature_column = parsed_candidate$feature_column,
    expression_column_indices = parsed_candidate$expression_column_indices,
    expression_headers = parsed_candidate$expression_headers,
    feature_ids = parsed_candidate$feature_ids,
    matrix = parsed_candidate$matrix,
    dimensions = c(
      n_features = nrow(parsed_candidate$matrix),
      n_samples = ncol(parsed_candidate$matrix)
    ),
    structural_evidence = structural,
    numeric_profile = numeric_profile,
    mapping_binding = binding,
    provenance = NULL
  )
  stopifnot(identical(names(fact), STAGE2_5_INTEGRITY_FACT_FIELDS))
  fact$provenance <- list(
    schema_id = "SOP_GEO_MATRIX_INTEGRITY_PROVENANCE_V1",
    digest_encoding = paste0(
      "SHA-256(serialize(object,connection=NULL,ascii=FALSE,version=3))"
    ),
    parsed_candidate_digest = parsed_before,
    source_identity_digest = stage2_5_integrity_digest(
      parsed_candidate$source_identity
    ),
    parser_provenance_digest = stage2_5_integrity_digest(
      parsed_candidate$parser_evidence
    ),
    matrix_digest = stage2_5_integrity_digest(parsed_candidate$matrix),
    structural_evidence_digest = stage2_5_integrity_digest(structural),
    numeric_profile_digest = stage2_5_integrity_digest(numeric_profile),
    mapping_binding_digest = stage2_5_integrity_digest(binding),
    fact_payload_digest = stage2_5_integrity_digest(
      stage2_5_fact_payload(fact)
    )
  )
  stopifnot(identical(names(fact$provenance), STAGE2_5_PROVENANCE_FIELDS))
  if (!identical(parsed_before, stage2_5_integrity_digest(parsed_candidate)) ||
      !identical(
        mapping_before, stage2_5_integrity_digest(validated_mapping_fact)
      )) {
    stage2_5_stop_integrity_invalid(
      "Integrity construction mutated an input fact."
    )
  }
  fact
}

validate_matrix_integrity_fact <- function(
    integrity_fact, validated_mapping_fact) {
  reasons <- character()
  if (!is.list(integrity_fact) ||
      !identical(names(integrity_fact), STAGE2_5_INTEGRITY_FACT_FIELDS)) {
    return(list(
      valid = FALSE,
      reasons = "Integrity fact schema or field order is invalid."
    ))
  }
  if (!identical(
    integrity_fact$schema_id, "SOP_GEO_MATRIX_INTEGRITY_FACT_V1"
  )) {
    reasons <- c(reasons, "Integrity fact schema identifier is invalid.")
  }
  binding <- tryCatch(
    stage2_5_mapping_binding(validated_mapping_fact),
    error = identity
  )
  if (inherits(binding, "error")) {
    reasons <- c(reasons, conditionMessage(binding))
  } else if (!identical(integrity_fact$mapping_binding, binding)) {
    reasons <- c(reasons, "Integrity fact mapping binding is stale or mismatched.")
  }
  if (!is.list(integrity_fact$mapping_binding) ||
      !identical(
        names(integrity_fact$mapping_binding),
        STAGE2_5_MAPPING_BINDING_FIELDS
      )) {
    reasons <- c(reasons, "Mapping-binding schema or field order is invalid.")
  }
  if (!is.matrix(integrity_fact$matrix) ||
      !identical(colnames(integrity_fact$matrix),
                 integrity_fact$expression_headers) ||
      (!is.null(rownames(integrity_fact$matrix)) &&
       !identical(rownames(integrity_fact$matrix),
                  integrity_fact$feature_ids))) {
    reasons <- c(reasons, "Integrity matrix/header/feature structure is stale.")
  }
  expected_dimensions <- if (is.matrix(integrity_fact$matrix)) {
    c(
      n_features = nrow(integrity_fact$matrix),
      n_samples = ncol(integrity_fact$matrix)
    )
  } else {
    NULL
  }
  if (!identical(integrity_fact$dimensions, expected_dimensions)) {
    reasons <- c(reasons, "Integrity dimensions are stale.")
  }
  provenance <- integrity_fact$provenance
  if (!is.list(provenance) ||
      !identical(names(provenance), STAGE2_5_PROVENANCE_FIELDS)) {
    reasons <- c(reasons, "Integrity provenance schema is invalid.")
  } else {
    checks <- c(
      identical(
        provenance$source_identity_digest,
        stage2_5_integrity_digest(integrity_fact$source_identity)
      ),
      identical(
        provenance$parser_provenance_digest,
        stage2_5_integrity_digest(integrity_fact$parser_provenance)
      ),
      identical(
        provenance$matrix_digest,
        stage2_5_integrity_digest(integrity_fact$matrix)
      ),
      identical(
        provenance$structural_evidence_digest,
        stage2_5_integrity_digest(integrity_fact$structural_evidence)
      ),
      identical(
        provenance$numeric_profile_digest,
        stage2_5_integrity_digest(integrity_fact$numeric_profile)
      ),
      identical(
        provenance$mapping_binding_digest,
        stage2_5_integrity_digest(integrity_fact$mapping_binding)
      ),
      identical(
        provenance$fact_payload_digest,
        stage2_5_integrity_digest(stage2_5_fact_payload(integrity_fact))
      )
    )
    if (!all(checks)) {
      reasons <- c(reasons, "Integrity fact digest evidence is stale.")
    }
  }
  list(valid = !length(reasons), reasons = unique(reasons))
}
