# SOP-GEO-001 scientific population and expression-unit owner.
#
# Stage 2.3 Slice 2 establishes the verified, non-runnable owner boundary.
# Scientific bindings are migrated in the ordered slices that follow.

make_gsm_occurrences <- function(values, source, stage = source) {
  values <- as.character(values)
  canonical <- rep(NA_character_, length(values))
  parseable <- !is.na(values) & grepl("^GSM[0-9]+$", values)
  canonical[parseable] <- values[parseable]
  data.frame(
    source = rep(as.character(source), length(values)),
    stage = rep(as.character(stage), length(values)),
    position = seq_along(values),
    raw_value = values,
    canonical_gsm = canonical,
    parse_status = ifelse(parseable, "parsed", "unparseable"),
    stringsAsFactors = FALSE
  )
}

extract_expected_gsm_set <- function(series_membership) {
  if (!is.list(series_membership) || !isTRUE(series_membership$valid) ||
      !is.data.frame(series_membership$occurrences)) {
    stop("A valid authoritative Series SOFT membership audit is required.")
  }
  occurrences <- series_membership$occurrences
  list(
    occurrences = occurrences,
    canonical = sort(unique(occurrences$canonical_gsm[!is.na(
      occurrences$canonical_gsm
    )]))
  )
}

validate_series_soft_membership_header <- function(series_lines, header,
                                                   expected_series_accession) {
  if (!is.character(expected_series_accession) ||
      length(expected_series_accession) != 1L ||
      is.na(expected_series_accession) ||
      !grepl("^GSE[0-9]+$", expected_series_accession)) {
    stop("expected_series_accession must exactly match ^GSE[0-9]+$.")
  }

  if (length(series_lines) != 1L) {
    return(list(
      valid = FALSE, status = "coverage_probe_failed",
      detail = paste0("Expected exactly one ^SERIES record; found ",
                      length(series_lines), "."),
      series_accession = NA_character_,
      occurrences = make_gsm_occurrences(
        character(), "Series_SOFT_header", "expected"
      )
    ))
  }

  series_accession <- sub(
    "^\\^SERIES[[:space:]]*=[[:space:]]*\\\"?([^\\\"]+)\\\"?[[:space:]]*$",
    "\\1", series_lines[[1L]], perl = TRUE
  )
  if (!identical(series_accession, expected_series_accession)) {
    return(list(
      valid = FALSE, status = "coverage_probe_failed",
      detail = paste0("SOFT Series accession ", series_accession,
                      " does not exactly match requested accession ",
                      expected_series_accession, "."),
      series_accession = series_accession,
      occurrences = make_gsm_occurrences(
        character(), "Series_SOFT_header", "expected"
      )
    ))
  }

  membership_lines <- grep(
    "^!Series_sample_id[[:space:]]*=", header, value = TRUE
  )
  raw_membership <- sub(
    "^!Series_sample_id[[:space:]]*=[[:space:]]*", "", membership_lines
  )
  quoted <- grepl('^".*"$', raw_membership)
  raw_membership[quoted] <- substring(
    raw_membership[quoted], 2L, nchar(raw_membership[quoted]) - 1L
  )
  occurrences <- make_gsm_occurrences(
    raw_membership, "Series_SOFT_header", "expected"
  )
  unparseable <- sum(occurrences$parse_status == "unparseable")
  parsed_membership <- occurrences$canonical_gsm[
    !is.na(occurrences$canonical_gsm)
  ]
  membership_counts <- table(parsed_membership)
  duplicate_ids <- sort(names(membership_counts)[membership_counts > 1L])
  valid <- nrow(occurrences) > 0L && unparseable == 0L &&
    length(duplicate_ids) == 0L
  detail <- if (!nrow(occurrences)) {
    "Series SOFT header contains no !Series_sample_id membership."
  } else if (unparseable > 0L) {
    paste0("Series SOFT membership contains ", unparseable,
           " unparseable occurrence(s).")
  } else if (length(duplicate_ids)) {
    paste0("Series SOFT membership contains duplicate GSM ID(s): ",
           paste(duplicate_ids, collapse = ";"), ".")
  } else {
    "Authoritative Series SOFT membership is valid."
  }
  list(
    valid = valid,
    status = if (valid) "accepted" else "coverage_probe_failed",
    detail = detail,
    series_accession = series_accession,
    occurrences = occurrences
  )
}
