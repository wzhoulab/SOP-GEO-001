stage2_6_matrix_fixture <- function(profile = "integer_small") {
  values <- switch(
    profile,
    integer_small = c(0, 1, 2, 3, 4, 5),
    integer_large = c(0, 1, 60, 100, 250, 500),
    fractional_small = c(0, 0.5, 2.25, 3, 8.75, 13),
    negative_small = c(-3, -1, 0, 1.5, 4, 9),
    linear_large = c(20, 45, 90, 200, 500, 1000, 5000, 20000),
    linear_fractional_large = c(20.5, 45, 90, 200, 500, 1000, 5000, 20000),
    stop("Unknown Stage 2.6 matrix profile: ", profile, call. = FALSE)
  )
  rows <- 2L
  matrix(
    values, nrow = rows,
    dimnames = list(
      paste0("feature_", seq_len(rows)),
      paste0("GSM", seq_len(length(values) / rows))
    )
  )
}

stage2_6_integrity_bundle <- function(
    api, profile = "integer_small", variant = "STAGE2_6_TEST") {
  stage2_5_test_integrity_bundle(
    api, stage2_6_matrix_fixture(profile), variant
  )
}

stage2_6_evidence_bundle <- function(
    scope_id = "scope:test", source_type = "supplementary_candidate",
    source_identity = list(candidate = "stage2_6_fixture"),
    technology = "rnaseq", context_text = "", authoritative_text = "",
    candidate_specific_authoritative = FALSE,
    sample_description_evidence = NULL, gsm_value_evidence = NULL) {
  list(
    schema_id = "SOP_GEO_SCALE_EVIDENCE_BUNDLE_V1",
    scope_id = scope_id,
    source_type = source_type,
    source_identity = source_identity,
    technology = technology,
    context_text = context_text,
    authoritative_text = authoritative_text,
    candidate_specific_authoritative = candidate_specific_authoritative,
    sample_description_evidence = sample_description_evidence,
    gsm_value_evidence = gsm_value_evidence
  )
}

stage2_6_owner_fixture <- function(
    api, profile = "integer_small", scope_id = "scope:test",
    source_type = "supplementary_candidate", technology = "rnaseq",
    context_text = "", authoritative_text = "",
    candidate_specific_authoritative = FALSE,
    sample_description_evidence = NULL, gsm_value_evidence = NULL,
    variant = "STAGE2_6_TEST") {
  integrity <- stage2_6_integrity_bundle(api, profile, variant)
  evidence <- stage2_6_evidence_bundle(
    scope_id = scope_id,
    source_type = source_type,
    source_identity = list(candidate = scope_id, variant = variant),
    technology = technology,
    context_text = context_text,
    authoritative_text = authoritative_text,
    candidate_specific_authoritative = candidate_specific_authoritative,
    sample_description_evidence = sample_description_evidence,
    gsm_value_evidence = gsm_value_evidence
  )
  fact <- api$derive_expression_scale_fact(
    integrity$integrity_fact, evidence
  )
  list(
    matrix = integrity$matrix,
    mapping_fact = integrity$mapping_fact,
    integrity_fact = integrity$integrity_fact,
    parsed_candidate = integrity$parsed_candidate,
    evidence_bundle = evidence,
    scale_fact = fact
  )
}

stage2_6_serialized_digest <- function(object) {
  raw <- serialize(object, connection = NULL, ascii = FALSE, version = 3)
  temporary <- tempfile("stage2_6_digest_")
  on.exit(unlink(temporary, force = TRUE), add = TRUE)
  connection <- file(temporary, open = "wb")
  writeBin(raw, connection)
  close(connection)
  output <- system2("sha256sum", c("--", temporary), stdout = TRUE)
  sub("[[:space:]].*$", "", output[[1L]])
}

stage2_6_read_fixture <- function(path) {
  utils::read.delim(
    path, sep = "\t", quote = "", stringsAsFactors = FALSE,
    check.names = FALSE, na.strings = character()
  )
}

stage2_6_acyclic <- function(edges) {
  nodes <- unique(c(edges$caller_consumer, edges$dependency_provider))
  reach <- matrix(FALSE, length(nodes), length(nodes), dimnames = list(nodes, nodes))
  reach[cbind(
    match(edges$caller_consumer, nodes),
    match(edges$dependency_provider, nodes)
  )] <- TRUE
  for (k in seq_along(nodes)) for (i in seq_along(nodes)) {
    for (j in seq_along(nodes)) {
      reach[i, j] <- reach[i, j] || (reach[i, k] && reach[k, j])
    }
  }
  !any(diag(reach))
}

stage2_6_capture_condition <- function(fn) {
  tryCatch({ fn(); NULL }, error = identity)
}
