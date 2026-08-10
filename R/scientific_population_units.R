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

classify_series_soft_sample_assay_roster <- function(metadata, full_roster) {
  if (!is.data.frame(metadata) || !nrow(metadata)) {
    stop("Series SOFT assay-roster classification requires sample metadata.")
  }
  if (!is.list(full_roster) || !is.data.frame(full_roster$occurrences) ||
      !length(full_roster$canonical)) {
    stop("Series SOFT assay-roster classification requires a full GSM roster.")
  }

  normalize_field <- function(x) {
    gsub("[^a-z0-9]", "", tolower(as.character(x)))
  }
  clean_value <- function(x) {
    x <- trimws(as.character(x))
    x[is.na(x) | x %in% c("", "---", "NA", "N/A", "null", "NULL")] <-
      NA_character_
    x
  }
  field_names <- colnames(metadata)
  normalized_fields <- normalize_field(field_names)
  find_fields <- function(pattern) {
    field_names[grepl(pattern, normalized_fields, perl = TRUE)]
  }
  collapse_row <- function(i, fields) {
    if (!length(fields)) return("")
    values <- clean_value(unlist(
      metadata[i, fields, drop = FALSE], use.names = FALSE
    ))
    paste(values[!is.na(values)], collapse = " | ")
  }
  exact_row_value <- function(i, fields) {
    values <- clean_value(unlist(
      metadata[i, fields, drop = FALSE], use.names = FALSE
    ))
    values <- unique(tolower(values[!is.na(values)]))
    if (length(values) == 1L) values[[1L]] else ""
  }

  accession_fields <- field_names[normalized_fields == "geoaccession"]
  if (length(accession_fields) != 1L) {
    stop("Series SOFT assay-roster metadata requires one geo_accession field.")
  }
  gsm <- toupper(clean_value(metadata[[accession_fields[[1L]]]]))
  full_order <- full_roster$occurrences$canonical_gsm
  full_order <- full_order[!is.na(full_order)]
  if (length(gsm) != length(full_order) || anyNA(gsm) ||
      any(!grepl("^GSM[0-9]+$", gsm)) || anyDuplicated(gsm) ||
      !identical(gsm, full_order)) {
    stop(
      "Series SOFT assay-roster metadata does not exactly match the full roster."
    )
  }

  platform_fields <- find_fields("^platformid$")
  title_fields <- find_fields("^(title|sampletitle)$")
  description_fields <- find_fields("^description[0-9]*$")
  characteristics_fields <- find_fields("^characteristics(ch[0-9]+)?[0-9]*$")
  type_fields <- find_fields("^type(ch[0-9]+)?[0-9]*$")
  molecule_fields <- find_fields("^molecule(ch[0-9]+)?[0-9]*$")
  library_strategy_fields <- find_fields(
    "^librarystrategy(ch[0-9]+)?[0-9]*$"
  )
  library_source_fields <- find_fields(
    "^librarysource(ch[0-9]+)?[0-9]*$"
  )
  library_selection_fields <- find_fields(
    "^libraryselection(ch[0-9]+)?[0-9]*$"
  )
  direct_fields <- unique(c(
    title_fields, description_fields, characteristics_fields,
    type_fields, molecule_fields
  ))

  bulk_expression_pattern <- paste0(
    "(^|[^a-z0-9])rna[[:space:]_-]*seq([^a-z0-9]|$)|",
    "expression[[:space:]_-]*profiling[[:space:]_-]*by[[:space:]_-]*",
    "high[[:space:]_-]*throughput[[:space:]_-]*sequencing|",
    "transcriptome[[:space:]_-]*sequencing|",
    "sequencing[[:space:]_-]*based[[:space:]_-]*expression"
  )
  out_of_scope_pattern <- paste0(
    "hits[[:space:]_-]*clip|clip[[:space:]_-]*seq|",
    "(^|[^a-z])(eclip|iclip)([^a-z]|$)|par[[:space:]_-]*clip|",
    "(^|[^a-z])rip[[:space:]_-]*seq([^a-z]|$)|",
    "rna[[:space:]_-]*binding|rna[[:space:]_-]*interactome|",
    "differential[[:space:]_-]*binding|",
    "chip[[:space:]_-]*seq|chromatin[[:space:]_-]*immunoprecipitation|",
    "atac[[:space:]_-]*seq|chromatin[[:space:]_-]*accessibility|",
    "methylation|bisulfite|cpg[[:space:]_-]*(array|profil|probe)"
  )

  rows <- lapply(seq_len(nrow(metadata)), function(i) {
    direct_text <- tolower(collapse_row(i, direct_fields))
    strategy <- exact_row_value(i, library_strategy_fields)
    library_source <- exact_row_value(i, library_source_fields)
    library_selection <- exact_row_value(i, library_selection_fields)
    platform_id <- collapse_row(i, platform_fields)
    direct_bulk <- nzchar(direct_text) &&
      grepl(bulk_expression_pattern, direct_text, perl = TRUE)
    out_of_scope_text <- paste(direct_text, strategy)
    direct_out_of_scope <- nzchar(out_of_scope_text) &&
      grepl(out_of_scope_pattern, out_of_scope_text, perl = TRUE)
    matched_term <- function(text, pattern) {
      match <- regexpr(pattern, text, perl = TRUE)
      if (match[[1L]] < 0L) "" else trimws(regmatches(text, match))
    }
    bulk_term <- if (direct_bulk) {
      matched_term(direct_text, bulk_expression_pattern)
    } else {
      ""
    }
    out_of_scope_term <- if (direct_out_of_scope) {
      matched_term(out_of_scope_text, out_of_scope_pattern)
    } else {
      ""
    }
    strategy_rnaseq <- identical(
      gsub("[^a-z0-9]", "", strategy), "rnaseq"
    )
    transcriptomic_source <- identical(
      gsub("[^a-z0-9]", "", library_source), "transcriptomic"
    )
    cdna_selection <- identical(
      gsub("[^a-z0-9]", "", library_selection), "cdna"
    )
    structured_bulk <- strategy_rnaseq && transcriptomic_source &&
      (cdna_selection || direct_bulk)
    conflict <- (direct_bulk && direct_out_of_scope) ||
      (strategy_rnaseq && direct_out_of_scope)

    status <- if (
      structured_bulk && !conflict
    ) {
      "eligible_bulk_expression"
    } else if (
      direct_out_of_scope && !direct_bulk && !strategy_rnaseq && !conflict
    ) {
      "explicitly_out_of_scope_assay"
    } else {
      "unresolved"
    }
    evidence <- c(
      if (nzchar(strategy)) paste0("library_strategy=", strategy),
      if (nzchar(library_source)) {
        paste0("library_source=", library_source)
      },
      if (nzchar(library_selection)) {
        paste0("library_selection=", library_selection)
      },
      if (direct_bulk) {
        paste0("sample_expression_assay=", bulk_term)
      },
      if (direct_out_of_scope) {
        paste0("sample_out_of_scope_assay=", out_of_scope_term)
      }
    )
    detail <- if (identical(status, "eligible_bulk_expression")) {
      "Direct GSM metadata establish transcriptomic RNA-seq expression."
    } else if (identical(status, "explicitly_out_of_scope_assay")) {
      paste0(
        "Direct GSM metadata establish an assay outside bulk-expression ",
        "abundance analysis."
      )
    } else if (conflict) {
      "Direct GSM assay evidence is conflicting."
    } else {
      "Direct GSM metadata do not establish one supported assay identity."
    }
    data.frame(
      geo_accession = gsm[[i]],
      platform_id = if (nzchar(platform_id)) platform_id else NA_character_,
      status = status,
      direct_evidence = paste(evidence, collapse = " | "),
      conflict = conflict,
      detail = detail,
      stringsAsFactors = FALSE
    )
  })
  audit <- do.call(rbind, rows)
  rownames(audit) <- NULL

  eligible <- audit$geo_accession[
    audit$status == "eligible_bulk_expression"
  ]
  excluded <- audit$geo_accession[
    audit$status == "explicitly_out_of_scope_assay"
  ]
  unresolved <- audit$geo_accession[audit$status == "unresolved"]
  make_roster <- function(values, source, stage) {
    occurrences <- make_gsm_occurrences(values, source, stage)
    list(
      occurrences = occurrences,
      canonical = sort(unique(occurrences$canonical_gsm[
        !is.na(occurrences$canonical_gsm)
      ]))
    )
  }
  valid <- nrow(audit) == length(full_order) &&
    length(eligible) >= 1L && !length(unresolved) &&
    length(eligible) + length(excluded) == length(full_order)
  summary <- list(
    full_series_samples = as.integer(length(full_order)),
    eligible_expression_samples = as.integer(length(eligible)),
    excluded_other_assay_samples = as.integer(length(excluded)),
    unresolved_samples = as.integer(length(unresolved))
  )
  detail <- paste0(
    "full_series_samples=", summary$full_series_samples,
    "; eligible_expression_samples=", summary$eligible_expression_samples,
    "; excluded_other_assay_samples=",
    summary$excluded_other_assay_samples,
    "; unresolved_samples=", summary$unresolved_samples
  )
  list(
    valid = valid,
    status = if (valid) {
      "accepted_eligible_expression_roster"
    } else {
      "unresolved_assay_roster"
    },
    detail = detail,
    summary = summary,
    audit = audit,
    full_series_roster = full_roster,
    eligible_expression_roster = make_roster(
      eligible, "Series_SOFT_eligible_expression", "expected"
    ),
    excluded_other_assay_roster = make_roster(
      excluded, "Series_SOFT_excluded_other_assay", "excluded"
    ),
    unresolved_roster = make_roster(
      unresolved, "Series_SOFT_unresolved_assay", "unresolved"
    )
  )
}

subset_series_soft_metadata_by_roster <- function(metadata, roster) {
  if (!is.data.frame(metadata) || !nrow(metadata) ||
      !is.list(roster) || !is.data.frame(roster$occurrences)) {
    stop("Eligible Series SOFT metadata subset inputs are invalid.")
  }
  normalized <- gsub("[^a-z0-9]", "", tolower(colnames(metadata)))
  accession_field <- which(normalized == "geoaccession")
  if (length(accession_field) != 1L) {
    stop("Eligible Series SOFT metadata requires one geo_accession field.")
  }
  accession <- toupper(trimws(as.character(metadata[[accession_field]])))
  expected <- roster$occurrences$canonical_gsm
  expected <- expected[!is.na(expected)]
  if (!length(expected) || anyDuplicated(expected) || anyNA(accession) ||
      anyDuplicated(accession)) {
    stop("Eligible Series SOFT metadata contains an invalid GSM identity.")
  }
  index <- match(expected, accession)
  if (anyNA(index)) {
    stop("Eligible Series SOFT metadata is missing one or more expected GSMs.")
  }
  out <- metadata[index, , drop = FALSE]
  observed <- toupper(trimws(as.character(out[[accession_field]])))
  if (!identical(observed, expected)) {
    stop("Eligible Series SOFT metadata could not be ordered by GSM identity.")
  }
  rownames(out) <- expected
  out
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

derive_authoritative_population_facts <- function(
    population_authority, gse_id, series_membership = NULL, metadata = NULL,
    classification_result = NULL, validated_mapped_roster = NULL) {
  authorities <- c(
    "series_soft_membership", "validated_pr01_mapped_roster"
  )
  if (!is.character(population_authority) ||
      length(population_authority) != 1L || is.na(population_authority) ||
      !population_authority %in% authorities) {
    stop("Population authority must be one frozen Stage 2.3 variant.")
  }
  gse_id <- toupper(trimws(as.character(gse_id)))
  if (length(gse_id) != 1L || is.na(gse_id) ||
      !grepl("^GSE[0-9]+$", gse_id)) {
    stop("Authoritative population GSE identity is invalid.")
  }

  empty_excluded <- data.frame(
    gsm = character(), scope_reason = character(),
    stringsAsFactors = FALSE
  )
  if (identical(population_authority, "validated_pr01_mapped_roster")) {
    roster <- sort(unique(stage1_canonical_gsm(
      validated_mapped_roster, "Validated PR-01 mapped roster"
    )), method = "radix")
    return(list(
      authoritative_roster = roster,
      in_scope_roster = roster,
      excluded_manifest = empty_excluded,
      unresolved_roster = character(),
      ordered_occurrences = NULL,
      classification_audit = NULL,
      counts = c(
        T = as.integer(length(roster)), A = as.integer(length(roster)),
        X = 0L, unresolved = 0L
      ),
      population_authority = population_authority,
      valid = TRUE
    ))
  }

  if (!is.list(series_membership) || !isTRUE(series_membership$valid)) {
    detail <- if (is.list(series_membership) &&
                  is.character(series_membership$detail) &&
                  length(series_membership$detail) == 1L) {
      series_membership$detail
    } else {
      "A valid authoritative Series SOFT membership audit is required."
    }
    stop(detail)
  }
  full_roster <- extract_expected_gsm_set(series_membership)
  if (is.null(classification_result)) {
    if (!is.data.frame(metadata) || !nrow(metadata)) {
      stop("Series SOFT assay-roster classification requires sample metadata.")
    }
    normalized <- gsub("[^a-z0-9]", "", tolower(colnames(metadata)))
    accession_field <- which(normalized == "geoaccession")
    if (length(accession_field) == 1L) {
      accession <- toupper(trimws(as.character(metadata[[accession_field]])))
      expected <- full_roster$occurrences$canonical_gsm
      expected <- expected[!is.na(expected)]
      index <- match(expected, accession)
      if (!anyNA(index) && !anyDuplicated(index) &&
          length(index) == nrow(metadata)) {
        metadata <- metadata[index, , drop = FALSE]
      }
    }
    classification_result <- classify_series_soft_sample_assay_roster(
      metadata, full_roster
    )
  }
  if (!is.list(classification_result) ||
      !is.data.frame(classification_result$audit)) {
    stop("Series SOFT GSM assay classification result is invalid.")
  }
  if (!isTRUE(classification_result$valid)) {
    stop(paste0(
      "Series SOFT GSM assay classification did not establish one ",
      "complete conflict-free eligible expression roster: ",
      classification_result$detail, "."
    ))
  }

  authoritative <- sort(unique(full_roster$canonical), method = "radix")
  in_scope <- sort(unique(
    classification_result$eligible_expression_roster$canonical
  ), method = "radix")
  unresolved <- sort(unique(
    classification_result$unresolved_roster$canonical
  ), method = "radix")
  audit <- classification_result$audit
  excluded_rows <- audit$status == "explicitly_out_of_scope_assay"
  excluded <- data.frame(
    gsm = as.character(audit$geo_accession[excluded_rows]),
    scope_reason = if (any(excluded_rows)) {
      paste0("OUT_OF_SCOPE_ASSAY: ", audit$direct_evidence[excluded_rows])
    } else {
      character()
    },
    stringsAsFactors = FALSE
  )
  if (nrow(excluded)) {
    excluded <- excluded[order(excluded$gsm, method = "radix"), , drop = FALSE]
    rownames(excluded) <- NULL
  }
  if (!length(in_scope) || length(unresolved) ||
      !identical(authoritative, sort(unique(c(
        in_scope, excluded$gsm
      )), method = "radix")) || length(intersect(in_scope, excluded$gsm))) {
    stop(paste0(
      "Series SOFT GSM assay classification did not establish one ",
      "complete conflict-free eligible expression roster: ",
      classification_result$detail, "."
    ))
  }
  list(
    authoritative_roster = authoritative,
    in_scope_roster = in_scope,
    excluded_manifest = excluded,
    unresolved_roster = character(),
    ordered_occurrences = full_roster$occurrences,
    classification_audit = classification_result,
    counts = c(
      T = as.integer(length(authoritative)),
      A = as.integer(length(in_scope)),
      X = as.integer(nrow(excluded)), unresolved = 0L
    ),
    population_authority = population_authority,
    valid = TRUE
  )
}
