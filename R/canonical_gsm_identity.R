# SOP-GEO-001 lower common canonical-GSM identity primitive.
#
# This owner is deliberately stateless and route-agnostic.  It canonicalizes
# complete GSM values and enumerates every GSM token in a source header; it does
# not select routes, sources, populations, units, scales or mapping recipes.

stage1_parse_canonical_gsm <- function(values) {
  raw <- as.character(values)
  canonical <- toupper(trimws(raw))
  valid <- !is.na(canonical) & grepl("^GSM[0-9]+$", canonical)
  list(raw = raw, canonical = canonical, valid = valid)
}

stage1_canonical_gsm <- function(values, field = "GSM roster") {
  parsed <- stage1_parse_canonical_gsm(values)
  if (!length(parsed$canonical) || any(!parsed$valid)) {
    stage1_stop_review(
      "CANONICAL_GSM_IDENTITY_INVALID", field,
      " must contain only canonical GSM accessions."
    )
  }
  parsed$canonical
}

stage1_header_gsm_token <- function(header) {
  header <- toupper(as.character(header))
  matches <- gregexpr("GSM[0-9]+", header, perl = TRUE)
  lapply(seq_along(header), function(i) {
    values <- regmatches(header[[i]], matches[i])[[1L]]
    unique(values[values != ""])
  })
}

stage1_validate_header_gsm_tokens <- function(header) {
  tokens <- stage1_header_gsm_token(header)
  ambiguous <- lengths(tokens) > 1L
  list(
    tokens = tokens,
    distinct_token_count = as.integer(lengths(tokens)),
    ambiguous = ambiguous,
    valid = !any(ambiguous)
  )
}
