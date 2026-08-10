stage2_5_test_integrity_bundle <- function(
    api, expr, variant = "TEST", metadata = NULL) {
  matrix <- expr
  if (!is.matrix(matrix)) matrix <- as.matrix(matrix)
  if (is.null(colnames(matrix))) {
    colnames(matrix) <- paste0("GSM", seq_len(ncol(matrix)))
  }
  if (is.null(rownames(matrix))) {
    rownames(matrix) <- paste0("feature_", seq_len(nrow(matrix)))
  }
  if (is.null(metadata)) {
    metadata <- data.frame(
      geo_accession = paste0("GSM", seq_len(ncol(matrix))),
      title = colnames(matrix),
      stringsAsFactors = FALSE,
      check.names = FALSE
    )
  }
  mapping_fact <- api$derive_validated_gsm_mapping_fact(
    colnames(matrix), metadata, variant,
    authoritative_roster = metadata$geo_accession,
    final_strict = TRUE
  )
  parsed_candidate <- list(
    schema_id = "SOP_GEO_PARSED_CANDIDATE_V1",
    source_identity = list(test_fixture = variant),
    source_table_schema = list(adapter = "test-explicit-matrix"),
    physical_headers = colnames(matrix),
    feature_column = NA_character_,
    excluded_columns = character(),
    expression_column_indices = seq_len(ncol(matrix)),
    expression_headers = colnames(matrix),
    feature_ids = rownames(matrix),
    matrix = matrix,
    parser_evidence = list(
      adapter = "test-explicit-matrix",
      expression_discovery = "not_rerun"
    )
  )
  integrity_fact <- api$derive_matrix_integrity_fact(
    parsed_candidate, mapping_fact, variant
  )
  list(
    matrix = matrix,
    mapping_fact = mapping_fact,
    integrity_fact = integrity_fact,
    parsed_candidate = parsed_candidate
  )
}
