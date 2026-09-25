# SOP-GEO-001 scientific population and expression-unit owner.
#
# Stage 2.3 Slice 2 establishes the verified, non-runnable owner boundary.
# Scientific bindings are migrated in the ordered slices that follow.

make_gsm_occurrences <- function(values, source, stage = source) {
  parsed <- stage1_parse_canonical_gsm(values)
  canonical <- rep(NA_character_, length(parsed$canonical))
  canonical[parsed$valid] <- parsed$canonical[parsed$valid]
  data.frame(
    source = rep(as.character(source), length(parsed$raw)),
    stage = rep(as.character(stage), length(parsed$raw)),
    position = seq_along(parsed$raw),
    raw_value = parsed$raw,
    canonical_gsm = canonical,
    parse_status = ifelse(parsed$valid, "parsed", "unparseable"),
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
  parsed_gsm <- stage1_parse_canonical_gsm(gsm)
  full_order <- full_roster$occurrences$canonical_gsm
  full_order <- full_order[!is.na(full_order)]
  if (length(gsm) != length(full_order) || anyNA(gsm) ||
      any(!parsed_gsm$valid) || anyDuplicated(gsm) ||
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
  # Single-cell assays are outside the supported processed bulk-expression
  # scope (formal v1.5.0 engine supported-scope declaration and the accepted
  # contract rule that explicitly unsupported assay samples remain audited but
  # are not required in the expression matrix). Direct structured assay
  # metadata or direct assay text therefore marks an explicit out-of-scope
  # sample. Narrative-only single-cell wording that conflicts with structured
  # bulk evidence stays unresolved.
  single_cell_pattern <- paste0(
    "single[[:space:]_-]*cell|",
    "(^|[^a-z0-9])scrna([^a-z0-9]|$)"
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
    single_cell_source <- nzchar(library_source) &&
      grepl(single_cell_pattern, tolower(library_source), perl = TRUE)
    single_cell_text <- nzchar(direct_text) &&
      grepl(single_cell_pattern, direct_text, perl = TRUE)
    single_cell_out_of_scope <- single_cell_source || single_cell_text
    single_cell_term <- if (single_cell_source) {
      matched_term(tolower(library_source), single_cell_pattern)
    } else if (single_cell_text) {
      matched_term(direct_text, single_cell_pattern)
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
    single_cell_conflict <- single_cell_out_of_scope && structured_bulk
    conflict <- (direct_bulk && direct_out_of_scope) ||
      (strategy_rnaseq && direct_out_of_scope) || single_cell_conflict

    status <- if (
      structured_bulk && !conflict
    ) {
      "eligible_bulk_expression"
    } else if (
      single_cell_out_of_scope && !conflict
    ) {
      "explicitly_out_of_scope_assay"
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
      },
      if (single_cell_out_of_scope) {
        paste0("sample_out_of_scope_assay=", single_cell_term)
      }
    )
    detail <- if (identical(status, "eligible_bulk_expression")) {
      "Direct GSM metadata establish transcriptomic RNA-seq expression."
    } else if (identical(status, "explicitly_out_of_scope_assay")) {
      if (single_cell_out_of_scope) {
        paste0(
          "Direct GSM metadata establish a single-cell assay outside ",
          "bulk-expression abundance analysis."
        )
      } else {
        paste0(
          "Direct GSM metadata establish an assay outside bulk-expression ",
          "abundance analysis."
        )
      }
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
  # An all-excluded series is resolved out of scope, not unresolved: the same
  # distinction the per-sample audit already makes. It still cannot be accepted
  # as an expression roster, so the terminal stop authority is unchanged.
  status <- if (valid) {
    "accepted_eligible_expression_roster"
  } else if (!length(unresolved) && !length(eligible) && length(excluded)) {
    "no_eligible_expression_samples"
  } else {
    "unresolved_assay_roster"
  }
  excluded_evidence <- unique(vapply(
    audit$direct_evidence[audit$status == "explicitly_out_of_scope_assay"],
    function(text) {
      match <- regexpr("sample_out_of_scope_assay=[^|]+", text, perl = TRUE)
      if (match[[1L]] < 0L) {
        NA_character_
      } else {
        trimws(sub(
          "^sample_out_of_scope_assay=", "", regmatches(text, match)
        ))
      }
    }, character(1)
  ))
  excluded_evidence <- excluded_evidence[
    !is.na(excluded_evidence) & nzchar(excluded_evidence)
  ]
  detail <- paste0(
    "full_series_samples=", summary$full_series_samples,
    "; eligible_expression_samples=", summary$eligible_expression_samples,
    "; excluded_other_assay_samples=",
    summary$excluded_other_assay_samples,
    "; unresolved_samples=", summary$unresolved_samples,
    if (identical(status, "no_eligible_expression_samples")) {
      paste0(
        "; all samples are explicitly outside the supported ",
        "bulk-expression scope",
        if (length(excluded_evidence)) {
          paste0(
            " (excluded_assay_evidence=",
            paste(excluded_evidence, collapse = ";"), ")"
          )
        } else {
          ""
        }
      )
    } else {
      ""
    }
  )
  list(
    valid = valid,
    status = status,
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

# One error-message authority for an unacceptable Series SOFT assay roster.
# An all-excluded series is reported as an explicit out-of-scope stop; every
# other invalid roster keeps the conservative unresolved wording. The terminal
# reason code and route handling remain unchanged.
series_soft_assay_roster_error_message <- function(classification_result) {
  if (!is.list(classification_result) ||
      !is.character(classification_result$status) ||
      length(classification_result$status) != 1L ||
      is.na(classification_result$status) ||
      !is.character(classification_result$detail)) {
    stop("Series SOFT assay-roster error requires a classifier result.")
  }
  if (identical(
    classification_result$status, "no_eligible_expression_samples"
  )) {
    paste0(
      "Series SOFT GSM assay classification found no eligible ",
      "bulk-expression samples: ", classification_result$detail, "."
    )
  } else {
    paste0(
      "Series SOFT GSM assay classification did not establish one ",
      "complete conflict-free eligible expression roster: ",
      classification_result$detail, "."
    )
  }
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
    stop(series_soft_assay_roster_error_message(classification_result))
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
    stop(series_soft_assay_roster_error_message(classification_result))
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

stage1_sha256_text <- function(value) {
  value <- paste0(as.character(value), collapse = "")
  path <- tempfile("sop_geo_stage1_digest_")
  on.exit(unlink(path, force = TRUE), add = TRUE)
  connection <- file(path, open = "wb")
  on.exit(try(close(connection), silent = TRUE), add = TRUE)
  writeBin(charToRaw(enc2utf8(value)), connection)
  close(connection)
  sha256_file_machine(path)
}

stage1_unit_identity <- function(gse_id, gsm_roster) {
  gse_id <- toupper(trimws(as.character(gse_id)))
  if (length(gse_id) != 1L || is.na(gse_id) ||
      !grepl("^GSE[0-9]+$", gse_id)) {
    stop("Expression-unit GSE identity is invalid.")
  }
  gsm_roster <- sort(unique(stage1_canonical_gsm(gsm_roster)))
  digest <- stage1_sha256_text(paste(gsm_roster, collapse = "\n"))
  list(
    unit_id = paste0(gse_id, "__EU__", substring(digest, 1L, 16L)),
    unit_digest_sha256 = digest,
    gsm_roster = gsm_roster
  )
}


stage1_validate_partition <- function(authoritative_in_scope, unit_rosters) {
  authoritative_in_scope <- sort(unique(stage1_canonical_gsm(
    authoritative_in_scope, "Authoritative in-scope roster"
  )))
  if (!is.list(unit_rosters) || !length(unit_rosters)) {
    stage1_stop_review(
      "GSE_UNIT_UNION_INCOMPLETE", "No non-empty expression unit was produced."
    )
  }
  units <- lapply(unit_rosters, function(x) {
    values <- stage1_canonical_gsm(x, "Expression-unit roster")
    if (anyDuplicated(values)) {
      stage1_stop_review(
        "DUPLICATE_GSM_WITHIN_UNIT", "An expression unit contains duplicate GSMs."
      )
    }
    sort(values)
  })
  combined <- unlist(units, use.names = FALSE)
  if (anyDuplicated(combined)) {
    stage1_stop_review(
      "GSE_UNITS_NOT_DISJOINT", "A canonical GSM belongs to multiple expression units."
    )
  }
  if (!identical(sort(combined), authoritative_in_scope)) {
    stage1_stop_review(
      "GSE_UNIT_UNION_INCOMPLETE",
      "Expression-unit union does not equal the authoritative in-scope roster."
    )
  }
  invisible(TRUE)
}

stage1_build_expression_units <- function(gse_id, authoritative_in_scope,
                                          membership_records) {
  roster <- sort(unique(stage1_canonical_gsm(authoritative_in_scope)))
  required <- c("gsm", "platform_accession", "experiment_id")
  if (!is.data.frame(membership_records) ||
      !all(required %in% colnames(membership_records))) {
    stop("Expression-unit membership records lack required fields.")
  }
  records <- membership_records
  records$gsm <- stage1_canonical_gsm(records$gsm, "Membership GSM")
  if (anyDuplicated(records$gsm) || !setequal(records$gsm, roster)) {
    stage1_stop_review(
      "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
      "Membership evidence does not map every in-scope GSM exactly once."
    )
  }
  for (field in c("platform_accession", "experiment_id")) {
    records[[field]] <- trimws(as.character(records[[field]]))
    if (anyNA(records[[field]]) || any(!nzchar(records[[field]]))) {
      stage1_stop_review(
        "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
        "Unit membership requires complete platform and experiment authority."
      )
    }
  }
  grouping <- paste(records$platform_accession, records$experiment_id, sep = "\034")
  grouped <- split(records$gsm, grouping)
  units <- lapply(grouped, function(unit_gsm) {
    identity <- stage1_unit_identity(gse_id, unit_gsm)
    indices <- match(identity$gsm_roster, records$gsm)
    c(identity, list(
      platform_accession = unique(records$platform_accession[indices])[[1L]],
      experiment_membership_authority = "author_declared_experiment_id",
      experiment_id = unique(records$experiment_id[indices])[[1L]],
      gsm_count = length(identity$gsm_roster)
    ))
  })
  unit_ids <- vapply(units, `[[`, character(1), "unit_id")
  if (anyDuplicated(unit_ids)) {
    stop("Truncated expression-unit digest collision.")
  }
  units <- units[order(unit_ids)]
  for (i in seq_along(units)) units[[i]]$unit_ordinal <- as.integer(i)
  stage1_validate_partition(roster, lapply(units, `[[`, "gsm_roster"))
  units
}

stage1_partition_soft_metadata <- function(gse_id, authoritative_in_scope,
                                           metadata) {
  roster <- sort(unique(stage1_canonical_gsm(authoritative_in_scope)))
  if (!is.data.frame(metadata) || !nrow(metadata)) {
    stage1_stop_review(
      "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
      "Series SOFT sample metadata are unavailable for unit partitioning."
    )
  }
  normalized <- gsub("[^a-z0-9]", "", tolower(colnames(metadata)))
  accession_field <- which(normalized == "geoaccession")
  if (length(accession_field) != 1L) {
    stage1_stop_review(
      "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
      "Unit partitioning requires one Series SOFT geo_accession field."
    )
  }
  accession <- toupper(trimws(as.character(metadata[[accession_field]])))
  index <- match(roster, accession)
  if (anyNA(index) || anyDuplicated(index)) {
    stage1_stop_review(
      "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
      "Series SOFT metadata do not cover every in-scope GSM exactly once."
    )
  }
  selected <- metadata[index, , drop = FALSE]
  collapse_fields <- function(fields) {
    if (!length(fields)) return(rep(NA_character_, nrow(selected)))
    vapply(seq_len(nrow(selected)), function(i) {
      values <- trimws(as.character(unlist(
        selected[i, fields, drop = FALSE], use.names = FALSE
      )))
      values <- values[!is.na(values) & nzchar(values)]
      if (!length(values)) NA_character_ else
        paste(tolower(gsub("[[:space:]]+", " ", values)), collapse = " | ")
    }, character(1))
  }
  platform_fields <- which(normalized == "platformid")
  organism_fields <- which(grepl("^(organism|taxid)(ch[0-9]+)?[0-9]*$", normalized))
  if (length(platform_fields) != 1L || !length(organism_fields)) {
    stage1_stop_review(
      "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
      "Unit partitioning requires complete platform and organism metadata."
    )
  }
  platform <- toupper(trimws(as.character(selected[[platform_fields]])))
  organism <- collapse_fields(organism_fields)
  if (anyNA(platform) || any(!grepl("^GPL[0-9]+$", platform)) ||
      anyNA(organism)) {
    stage1_stop_review(
      "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
      "Platform or organism membership evidence is incomplete."
    )
  }
  explicit_fields <- which(grepl(
    "^(experimentid|experimentaccession|experimentidentifier|experimentname)[0-9]*$",
    normalized
  ))
  processing_fields <- which(grepl("^dataprocessing[0-9]*$", normalized))
  explicit <- collapse_fields(explicit_fields)
  processing <- collapse_fields(processing_fields)
  experiment <- if (length(explicit_fields) && !anyNA(explicit)) {
    paste0("AUTHOR_EXPERIMENT__", explicit)
  } else if (length(processing_fields) && !anyNA(processing)) {
    paste0("PROCESSING_SEMANTICS__", processing)
  } else {
    rep("COMPLETE_SINGLE_EXPERIMENT", length(roster))
  }
  records <- data.frame(
    gsm = roster, platform_accession = platform,
    experiment_id = paste(organism, experiment, sep = "\035"),
    stringsAsFactors = FALSE
  )
  units <- stage1_build_expression_units(gse_id, roster, records)
  for (i in seq_along(units)) {
    unit_rows <- match(units[[i]]$gsm_roster, roster)
    units[[i]]$experiment_membership_authority <- if (
      startsWith(experiment[unit_rows[[1L]]], "AUTHOR_EXPERIMENT__")
    ) {
      "author_declared_experiment_identifier"
    } else if (startsWith(
      experiment[unit_rows[[1L]]], "PROCESSING_SEMANTICS__"
    )) {
      "complete_author_declared_processing_semantics"
    } else {
      "complete_single_experiment_roster"
    }
    units[[i]]$processing_semantics <- unique(processing[unit_rows])[[1L]] %||%
      "not_separately_declared"
    units[[i]]$organism_boundary <- unique(organism[unit_rows])[[1L]]
  }
  units
}

construct_authoritative_expression_unit_facts <- function(
    population_facts, gse_id, metadata = NULL, platform_accession = NULL,
    organism_boundary = NULL, processing_semantics = NULL,
    experiment_id = NULL) {
  required_population_fields <- c(
    "authoritative_roster", "in_scope_roster", "excluded_manifest",
    "unresolved_roster", "ordered_occurrences", "classification_audit",
    "counts", "population_authority", "valid"
  )
  if (!is.list(population_facts) ||
      !identical(names(population_facts), required_population_fields) ||
      !isTRUE(population_facts$valid)) {
    stop("Unit construction requires one valid authoritative population object.")
  }
  gse_id <- toupper(trimws(as.character(gse_id)))
  if (length(gse_id) != 1L || is.na(gse_id) ||
      !grepl("^GSE[0-9]+$", gse_id)) {
    stop("Expression-unit GSE identity is invalid.")
  }

  roster <- population_facts$in_scope_roster
  if (identical(
    population_facts$population_authority, "series_soft_membership"
  )) {
    raw_units <- stage1_partition_soft_metadata(gse_id, roster, metadata)
    if (length(raw_units) == 1L) {
      if (!is.null(platform_accession)) {
        platform_accession <- toupper(trimws(as.character(platform_accession)))
        if (length(platform_accession) != 1L || is.na(platform_accession) ||
            !grepl("^GPL[0-9]+$", platform_accession)) {
          stage1_stop_review(
            "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
            "Validated single-unit platform evidence is invalid."
          )
        }
        raw_units[[1L]]$platform_accession <- platform_accession
      }
      if (!is.null(organism_boundary)) {
        organism_boundary <- trimws(as.character(organism_boundary))
        if (length(organism_boundary) != 1L || is.na(organism_boundary) ||
            !nzchar(organism_boundary)) {
          stage1_stop_review(
            "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
            "Validated single-unit organism evidence is invalid."
          )
        }
        raw_units[[1L]]$organism_boundary <- organism_boundary
      }
      if (!is.null(processing_semantics)) {
        processing_semantics <- as.character(processing_semantics)
        if (length(processing_semantics) != 1L ||
            is.na(processing_semantics)) {
          stage1_stop_review(
            "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
            "Validated single-unit processing evidence is invalid."
          )
        }
        raw_units[[1L]]$processing_semantics <- processing_semantics
      }
    }
  } else if (identical(
    population_facts$population_authority,
    "validated_pr01_mapped_roster"
  )) {
    platform_accession <- toupper(trimws(as.character(platform_accession)))
    organism_boundary <- trimws(as.character(organism_boundary))
    processing_semantics <- as.character(processing_semantics)
    experiment_id <- if (is.null(experiment_id)) {
      "COMPLETE_SINGLE_EXPERIMENT"
    } else {
      as.character(experiment_id)
    }
    if (length(platform_accession) != 1L || is.na(platform_accession) ||
        !grepl("^GPL[0-9]+$", platform_accession) ||
        length(organism_boundary) != 1L || is.na(organism_boundary) ||
        !nzchar(organism_boundary) ||
        length(processing_semantics) != 1L ||
        is.na(processing_semantics)) {
      stage1_stop_review(
        "EXPRESSION_UNIT_MEMBERSHIP_UNRESOLVED",
        "PR-01 unit construction requires validated platform, organism, and processing evidence."
      )
    }
    identity <- stage1_unit_identity(gse_id, roster)
    raw_units <- list(c(identity, list(
      platform_accession = platform_accession,
      experiment_membership_authority =
        "complete_validated_single_unit_roster",
      experiment_id = experiment_id,
      gsm_count = as.integer(length(identity$gsm_roster)),
      unit_ordinal = 1L,
      processing_semantics = processing_semantics,
      organism_boundary = organism_boundary
    )))
  } else {
    stop("Population authority is not a frozen Stage 2.3 variant.")
  }

  stage1_validate_partition(roster, lapply(raw_units, `[[`, "gsm_roster"))
  unit_ids <- vapply(raw_units, `[[`, character(1), "unit_id")
  digests <- vapply(raw_units, `[[`, character(1), "unit_digest_sha256")
  if (anyDuplicated(unit_ids)) stop("Truncated expression-unit digest collision.")
  if (anyDuplicated(digests)) stop("Expression-unit full digest is duplicated.")
  raw_units <- raw_units[order(unit_ids, method = "radix")]
  partition_summary <- list(
    union_equals_A = TRUE,
    units_disjoint = TRUE,
    delivered_count = as.integer(length(roster))
  )
  units <- lapply(seq_along(raw_units), function(i) {
    unit <- raw_units[[i]]
    authority <- if (length(raw_units) == 1L) {
      "complete_validated_single_unit_roster"
    } else {
      as.character(unit$experiment_membership_authority)
    }
    list(
      gse_id = gse_id,
      unit_id = as.character(unit$unit_id),
      unit_digest_sha256 = as.character(unit$unit_digest_sha256),
      unit_ordinal = as.integer(i),
      gsm_roster = as.character(unit$gsm_roster),
      gsm_count = as.integer(length(unit$gsm_roster)),
      platform_accession = as.character(unit$platform_accession),
      experiment_membership_authority = authority,
      experiment_id = as.character(unit$experiment_id),
      processing_semantics = as.character(unit$processing_semantics),
      organism_boundary = as.character(unit$organism_boundary),
      partition_summary = partition_summary
    )
  })
  list(
    gse_id = gse_id,
    population_authority = population_facts$population_authority,
    units = units,
    partition_summary = partition_summary
  )
}

validate_authoritative_population_unit_facts <- function(
    population_facts, unit_bundle) {
  population_names <- c(
    "authoritative_roster", "in_scope_roster", "excluded_manifest",
    "unresolved_roster", "ordered_occurrences", "classification_audit",
    "counts", "population_authority", "valid"
  )
  bundle_names <- c(
    "gse_id", "population_authority", "units", "partition_summary"
  )
  unit_names <- c(
    "gse_id", "unit_id", "unit_digest_sha256", "unit_ordinal",
    "gsm_roster", "gsm_count", "platform_accession",
    "experiment_membership_authority", "experiment_id",
    "processing_semantics", "organism_boundary", "partition_summary"
  )
  if (!is.list(population_facts) ||
      !identical(names(population_facts), population_names) ||
      !isTRUE(population_facts$valid) ||
      !is.list(unit_bundle) || !identical(names(unit_bundle), bundle_names) ||
      !identical(unit_bundle$population_authority,
                 population_facts$population_authority) ||
      !is.list(unit_bundle$units) || !length(unit_bundle$units) ||
      !all(vapply(unit_bundle$units, function(unit) {
        is.list(unit) && identical(names(unit), unit_names)
      }, logical(1)))) {
    stop("Authoritative population/unit fact shape is invalid.")
  }
  stage1_validate_partition(
    population_facts$in_scope_roster,
    lapply(unit_bundle$units, `[[`, "gsm_roster")
  )
  expected_counts <- c(
    T = as.integer(length(population_facts$authoritative_roster)),
    A = as.integer(length(population_facts$in_scope_roster)),
    X = as.integer(nrow(population_facts$excluded_manifest)),
    unresolved = as.integer(length(population_facts$unresolved_roster))
  )
  if (!identical(population_facts$counts, expected_counts) ||
      !identical(unit_bundle$partition_summary, list(
        union_equals_A = TRUE, units_disjoint = TRUE,
        delivered_count = as.integer(length(population_facts$in_scope_roster))
      ))) {
    stop("Authoritative population/unit fact invariant failed.")
  }
  invisible(TRUE)
}
