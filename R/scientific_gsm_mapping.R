# SOP-GEO-001 validated GSM mapping owner.
#
# Deterministic over explicit in-memory inputs. This module owns mapping
# recipes, bijection validation and immutable mapping facts; it performs no
# acquisition, publication, filesystem, network or terminal translation.

`%mapping_or%` <- function(x, y) if (is.null(x)) y else x

stage1_mapping_safe_character <- function(x) {
  x <- as.character(x)
  x[!nzchar(trimws(x))] <- NA_character_
  x
}

stage1_mapping_normalize_name <- function(x) {
  gsub("[^a-z0-9]", "", tolower(trimws(as.character(x))))
}

stage1_mapping_find_column <- function(data, candidates) {
  if (is.null(data) || !ncol(data)) return(NA_character_)
  normalized <- stage1_mapping_normalize_name(colnames(data))
  wanted <- stage1_mapping_normalize_name(candidates)
  hit <- match(wanted, normalized, nomatch = 0L)
  hit <- hit[hit > 0L]
  if (length(hit)) colnames(data)[hit[[1L]]] else NA_character_
}

order_series_soft_metadata_for_count_columns <- function(
    metadata, expected_roster, count_columns) {
  expected <- if (is.list(expected_roster) && !is.null(expected_roster$occurrences)) {
    expected_roster$occurrences$canonical_gsm
  } else {
    stage1_canonical_gsm(expected_roster, "Eligible expression roster")
  }
  expected <- expected[!is.na(expected)]
  normalized_metadata <- gsub("[^a-z0-9]", "", tolower(colnames(metadata)))
  accession_field <- which(normalized_metadata == "geoaccession")
  if (length(accession_field) != 1L) stop("Eligible metadata require one geo_accession field.")
  metadata_accession <- stage1_canonical_gsm(metadata[[accession_field]], "Eligible metadata GSM")
  metadata_index <- match(expected, metadata_accession)
  if (anyNA(metadata_index) || anyDuplicated(metadata_index)) stop("Eligible metadata do not match the expression roster.")
  metadata <- metadata[metadata_index, , drop = FALSE]
  count_columns <- toupper(trimws(as.character(count_columns)))
  parsed_count_columns <- stage1_parse_canonical_gsm(count_columns)
  if (!length(count_columns) || anyNA(count_columns) ||
      any(!parsed_count_columns$valid) ||
      anyDuplicated(count_columns)) {
    stop("NCBI count columns do not contain unique canonical GSM accessions.")
  }
  if (!setequal(count_columns, expected) ||
      length(count_columns) != length(expected)) {
    stop("NCBI count columns do not exactly match the eligible expression roster.")
  }
  normalized <- gsub("[^a-z0-9]", "", tolower(colnames(metadata)))
  accession_field <- which(normalized == "geoaccession")
  accession <- toupper(trimws(as.character(metadata[[accession_field]])))
  index <- match(count_columns, accession)
  if (anyNA(index) || anyDuplicated(index)) {
    stop("NCBI count columns do not map one-to-one to eligible metadata.")
  }
  out <- metadata[index, , drop = FALSE]
  if (!identical(
    toupper(trimws(as.character(out[[accession_field]]))), count_columns
  )) {
    stop("Eligible metadata ordering does not match NCBI count columns.")
  }
  rownames(out) <- count_columns
  out
}

stage1_identity_normalize <- function(value, recipe) {
  value <- trimws(as.character(value))
  if (recipe %in% c("casefold", "whitespace_casefold", "title_prefix")) {
    value <- tolower(value)
  }
  if (recipe %in% c("whitespace_casefold", "title_prefix")) {
    value <- gsub("[[:space:]]+", " ", value, perl = TRUE)
  }
  if (identical(recipe, "title_prefix")) {
    has_delimiter <- grepl(": ", value, fixed = TRUE)
    value[has_delimiter] <- sub(": .*$", "", value[has_delimiter])
  }
  value
}

stage1_affix_scale_token <- function(scale_id) {
  scale_id <- tolower(trimws(as.character(scale_id)))
  tokens <- c(
    tpm = "TPM", cpm = "CPM", vst = "VST", rlog = "rlog",
    fpkm = "FPKM", rpkm = "RPKM", raw_counts = "counts",
    estimated_counts = "counts"
  )
  if (length(scale_id) != 1L || is.na(scale_id) || !scale_id %in% names(tokens)) {
    return(NA_character_)
  }
  unname(tokens[[scale_id]])
}

stage1_identity_base_normalize <- function(value, casefold = TRUE) {
  value <- trimws(as.character(value))
  value <- gsub("[[:space:]]+", " ", value, perl = TRUE)
  if (isTRUE(casefold)) value <- tolower(value)
  value
}

stage1_common_boundary_prefixes <- function(values) {
  display_values <- stage1_identity_base_normalize(values, casefold = FALSE)
  normalized_values <- stage1_identity_base_normalize(values, casefold = TRUE)
  if (!length(normalized_values) || anyNA(normalized_values) ||
      any(!nzchar(normalized_values))) {
    return(data.frame(
      normalized_prefix = character(), literal_prefix = character(),
      stringsAsFactors = FALSE
    ))
  }
  maximum <- min(nchar(normalized_values, type = "chars"))
  common_length <- 0L
  if (maximum > 0L) {
    for (position in seq_len(maximum)) {
      pieces <- substr(normalized_values, 1L, position)
      if (length(unique(pieces)) != 1L) break
      common_length <- position
    }
  }
  if (!common_length) {
    return(data.frame(
      normalized_prefix = character(), literal_prefix = character(),
      stringsAsFactors = FALSE
    ))
  }
  common <- substr(normalized_values[[1L]], 1L, common_length)
  positions <- which(vapply(seq_len(nchar(common, type = "chars")), function(i) {
    grepl("[-_:[:space:]]$", substr(common, 1L, i), perl = TRUE)
  }, logical(1)))
  if (!length(positions)) {
    return(data.frame(
      normalized_prefix = character(), literal_prefix = character(),
      stringsAsFactors = FALSE
    ))
  }
  data.frame(
    normalized_prefix = vapply(
      positions, function(i) substr(common, 1L, i), character(1)
    ),
    literal_prefix = vapply(
      positions,
      function(i) substr(display_values[[1L]], 1L, i), character(1)
    ),
    stringsAsFactors = FALSE
  )
}

stage1_remove_terminal_scale_suffix <- function(values, scale_token) {
  normalized <- stage1_identity_base_normalize(values, casefold = TRUE)
  token <- stage1_identity_base_normalize(scale_token, casefold = TRUE)
  suffix <- paste0(" ", token)
  has_suffix <- endsWith(normalized, suffix)
  normalized[has_suffix] <- substr(
    normalized[has_suffix], 1L,
    nchar(normalized[has_suffix], type = "chars") -
      nchar(suffix, type = "chars")
  )
  stage1_identity_base_normalize(normalized, casefold = TRUE)
}

stage1_project_boundary_affixes <- function(headers, metadata_values,
                                             scale_token, normalized_prefix) {
  header_base <- stage1_identity_base_normalize(headers, casefold = TRUE)
  metadata_base <- stage1_identity_base_normalize(
    metadata_values, casefold = TRUE
  )
  header_suffix_projected <- stage1_remove_terminal_scale_suffix(
    header_base, scale_token
  )
  remove_prefix_once <- function(values) {
    present <- startsWith(values, normalized_prefix)
    values[present] <- substr(
      values[present], nchar(normalized_prefix, type = "chars") + 1L,
      nchar(values[present], type = "chars")
    )
    stage1_identity_base_normalize(values, casefold = TRUE)
  }
  list(
    header_base = header_base,
    header_after_scale_suffix = header_suffix_projected,
    header_projected = remove_prefix_once(header_suffix_projected),
    metadata_base = metadata_base,
    metadata_projected = remove_prefix_once(metadata_base)
  )
}

stage1_map_sample_headers <- function(headers, metadata,
                                      validated_scale_id = NA_character_,
                                      source_scale_ids = validated_scale_id) {
  headers <- as.character(headers)
  if (!length(headers) || anyNA(headers) || !is.data.frame(metadata) ||
      !nrow(metadata)) {
    stage1_stop_review(
      "CANONICAL_GSM_BIJECTION_UNRESOLVED", "Sample identity inputs are incomplete."
    )
  }
  accession_fields <- which(
    gsub("[^a-z0-9]", "", tolower(colnames(metadata))) == "geoaccession"
  )
  if (length(accession_fields) != 1L) {
    stage1_stop_review(
      "CANONICAL_GSM_BIJECTION_UNRESOLVED", "Metadata requires one GEO accession field."
    )
  }
  roster <- stage1_canonical_gsm(metadata[[accession_fields]], "Metadata GSM")
  if (anyDuplicated(roster)) {
    stage1_stop_review(
      "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN", "Metadata GSM identity is duplicated."
    )
  }
  tokens <- stage1_header_gsm_token(headers)
  if (any(lengths(tokens) > 1L)) {
    stage1_stop_review(
      "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN",
      "An expression header contains multiple distinct GSM tokens."
    )
  }
  direct <- lengths(tokens) == 1L
  mapped <- rep(NA_character_, length(headers))
  mapped[direct] <- vapply(tokens[direct], `[[`, character(1), 1L)
  if (any(!mapped[direct] %in% roster) || anyDuplicated(mapped[direct])) {
    stage1_stop_review(
      "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN",
      "Direct GSM columns are duplicated or outside the authoritative roster."
    )
  }
  identity_method <- ifelse(direct, "direct_gsm_token", NA_character_)
  identity_field <- rep(NA_character_, length(headers))
  recipe_used <- rep(NA_character_, length(headers))
  original_metadata_value <- rep(NA_character_, length(headers))
  base_normalized_header <- rep(NA_character_, length(headers))
  scale_suffix_projected_header <- rep(NA_character_, length(headers))
  base_normalized_metadata <- rep(NA_character_, length(headers))
  projected_metadata_identity <- rep(NA_character_, length(headers))
  projected_identity <- rep(NA_character_, length(headers))
  literal_scale_suffix <- rep(NA_character_, length(headers))
  literal_shared_prefix <- rep(NA_character_, length(headers))
  candidate_audit <- list()
  remaining_columns <- which(!direct)
  if (length(remaining_columns)) {
    remaining_rows <- which(!roster %in% mapped[direct])
    fields <- setdiff(seq_along(metadata), accession_fields)
    recipes <- c("trim", "casefold", "whitespace_casefold", "title_prefix")
    candidates <- list()
    candidate_details <- list()
    for (field in fields) for (recipe in recipes) {
      field_values <- stage1_identity_normalize(metadata[[field]][remaining_rows], recipe)
      column_values <- stage1_identity_normalize(headers[remaining_columns], recipe)
      key <- paste(colnames(metadata)[[field]], recipe, sep = "\034")
      valid <- !(anyNA(field_values) || any(!nzchar(field_values)) ||
        anyDuplicated(field_values) || anyDuplicated(column_values))
      index <- if (valid) match(column_values, field_values) else integer()
      valid <- valid && !anyNA(index) &&
        length(unique(index)) == length(remaining_rows) &&
        length(index) == length(remaining_rows)
      candidate_audit[[length(candidate_audit) + 1L]] <- data.frame(
        identity_method = "global_strict_metadata_bijection",
        metadata_field = colnames(metadata)[[field]], recipe = recipe,
        scale_id = NA_character_, literal_scale_suffix = NA_character_,
        literal_shared_prefix = NA_character_, valid_bijection = valid,
        mapping_signature = if (valid) {
          paste(roster[remaining_rows][index], collapse = "\034")
        } else {
          NA_character_
        },
        transformation_count = match(recipe, recipes) - 1L,
        stringsAsFactors = FALSE
      )
      if (valid) {
        candidates[[key]] <- roster[remaining_rows][index]
        candidate_details[[key]] <- list(
          method = "global_strict_metadata_bijection",
          field = colnames(metadata)[[field]], recipe = recipe,
          metadata_values = as.character(metadata[[field]][remaining_rows]),
          metadata_projected = field_values, header_base = column_values,
          header_suffix_projected = column_values,
          header_projected = column_values, index = index,
          scale_id = NA_character_, scale_suffix = NA_character_,
          shared_prefix = NA_character_, transformation_count =
            match(recipe, recipes) - 1L
        )
      }
    }

    normalized_scale_ids <- tolower(trimws(as.character(source_scale_ids)))
    normalized_validated_scale <- tolower(trimws(as.character(validated_scale_id)))
    scale_token <- stage1_affix_scale_token(normalized_validated_scale)
    affix_scale_valid <- length(normalized_validated_scale) == 1L &&
      !is.na(normalized_validated_scale) && nzchar(normalized_validated_scale) &&
      !is.na(scale_token) && length(normalized_scale_ids) >= 1L &&
      !anyNA(normalized_scale_ids) && all(nzchar(normalized_scale_ids)) &&
      length(unique(normalized_scale_ids)) == 1L &&
      identical(unique(normalized_scale_ids), normalized_validated_scale)
    if (affix_scale_valid) for (field in fields) {
      metadata_values <- as.character(metadata[[field]][remaining_rows])
      prefixes <- stage1_common_boundary_prefixes(metadata_values)
      if (!nrow(prefixes)) next
      for (prefix_index in seq_len(nrow(prefixes))) {
        projected <- stage1_project_boundary_affixes(
          headers[remaining_columns], metadata_values, scale_token,
          prefixes$normalized_prefix[[prefix_index]]
        )
        valid <- !(anyNA(projected$metadata_projected) ||
          anyNA(projected$header_projected) ||
          any(!nzchar(projected$metadata_projected)) ||
          any(!nzchar(projected$header_projected)) ||
          anyDuplicated(projected$metadata_projected) ||
          anyDuplicated(projected$header_projected))
        index <- if (valid) {
          match(projected$header_projected, projected$metadata_projected)
        } else {
          integer()
        }
        valid <- valid && !anyNA(index) &&
          length(index) == length(remaining_rows) &&
          length(unique(index)) == length(remaining_rows)
        key <- paste(
          colnames(metadata)[[field]],
          "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION",
          prefixes$normalized_prefix[[prefix_index]], sep = "\034"
        )
        candidate_audit[[length(candidate_audit) + 1L]] <- data.frame(
          identity_method = "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION",
          metadata_field = colnames(metadata)[[field]],
          recipe = "trim+whitespace_collapse+casefold+boundary_affixes",
          scale_id = normalized_validated_scale,
          literal_scale_suffix = paste0(" ", scale_token),
          literal_shared_prefix = prefixes$literal_prefix[[prefix_index]],
          valid_bijection = valid,
          mapping_signature = if (valid) {
            paste(roster[remaining_rows][index], collapse = "\034")
          } else {
            NA_character_
          },
          transformation_count = 2L,
          stringsAsFactors = FALSE
        )
        if (valid) {
          candidates[[key]] <- roster[remaining_rows][index]
          candidate_details[[key]] <- list(
            method = "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION",
            field = colnames(metadata)[[field]],
            recipe = "trim+whitespace_collapse+casefold+boundary_affixes",
            metadata_values = metadata_values,
            metadata_projected = projected$metadata_projected,
            header_base = projected$header_base,
            header_suffix_projected = projected$header_after_scale_suffix,
            header_projected = projected$header_projected, index = index,
            scale_id = normalized_validated_scale,
            scale_suffix = paste0(" ", scale_token),
            shared_prefix = prefixes$literal_prefix[[prefix_index]],
            transformation_count = 2L
          )
        }
      }
    }
    if (!length(candidates)) {
      code <- if (any(direct)) {
        "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN"
      } else {
        "CANONICAL_GSM_BIJECTION_UNRESOLVED"
      }
      stage1_stop_review(code, "No global strict metadata-field bijection exists.")
    }
    mapping_signatures <- vapply(candidates, paste, collapse = "\034", character(1))
    if (length(unique(mapping_signatures)) > 1L) {
      candidate_methods <- vapply(
        candidate_details, `[[`, character(1), "method"
      )
      stage1_stop_review(
        if (any(candidate_methods == "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION")) {
          "CONFLICTING_CANONICAL_GSM_BIJECTIONS"
        } else {
          "CONFLICTING_METADATA_FIELD_BIJECTIONS"
        },
        "Multiple valid metadata fields imply conflicting GSM mappings."
      )
    }
    candidate_order <- order(
      vapply(candidate_details, `[[`, numeric(1), "transformation_count"),
      names(candidate_details)
    )
    selected_key <- names(candidate_details)[candidate_order][[1L]]
    selected <- candidate_details[[selected_key]]
    mapped[remaining_columns] <- candidates[[selected_key]]
    identity_method[remaining_columns] <- selected$method
    identity_field[remaining_columns] <- selected$field
    recipe_used[remaining_columns] <- selected$recipe
    original_metadata_value[remaining_columns] <-
      selected$metadata_values[selected$index]
    base_normalized_header[remaining_columns] <- selected$header_base
    scale_suffix_projected_header[remaining_columns] <-
      selected$header_suffix_projected
    base_normalized_metadata[remaining_columns] <-
      stage1_identity_base_normalize(
        selected$metadata_values[selected$index], casefold = TRUE
      )
    projected_metadata_identity[remaining_columns] <-
      selected$metadata_projected[selected$index]
    projected_identity[remaining_columns] <- selected$header_projected
    literal_scale_suffix[remaining_columns] <- selected$scale_suffix
    literal_shared_prefix[remaining_columns] <- selected$shared_prefix
  }
  if (anyNA(mapped) || anyDuplicated(mapped) || !setequal(mapped, roster)) {
    stage1_stop_review(
      "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN",
      "Canonical GSM mapping is not a complete bijection."
    )
  }
  result <- data.frame(
    original_header = headers, gsm = mapped,
    identity_method = identity_method, identity_field = identity_field,
    normalization_recipe = recipe_used,
    original_metadata_value = original_metadata_value,
    base_normalized_header = base_normalized_header,
    scale_suffix_projected_header = scale_suffix_projected_header,
    base_normalized_metadata = base_normalized_metadata,
    projected_metadata_identity = projected_metadata_identity,
    projected_identity = projected_identity,
    validated_scale_id = ifelse(
      identity_method == "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION",
      tolower(trimws(as.character(validated_scale_id))), NA_character_
    ),
    literal_scale_suffix = literal_scale_suffix,
    literal_shared_prefix = literal_shared_prefix,
    stringsAsFactors = FALSE
  )
  candidate_table <- if (length(candidate_audit)) {
    do.call(rbind, candidate_audit)
  } else {
    data.frame()
  }
  rownames(candidate_table) <- NULL
  attr(result, "identity_projection_candidates") <- candidate_table
  valid_candidates <- candidate_table[candidate_table$valid_bijection, , drop = FALSE]
  attr(result, "identity_equivalent_alternatives") <- valid_candidates
  result
}

metadata_identity_field_columns <- function(metadata) {
  if (is.null(metadata) || !ncol(metadata)) return(character())
  normalized <- stage1_mapping_normalize_name(colnames(metadata))
  eligible <- grepl(
    paste0(
      "^(batch|sample|source|run|experiment|library|sequencing)",
      "(name|id|accession)?(ch[0-9]+)?$"
    ),
    normalized, perl = TRUE
  ) | normalized %in% "description"
  canonical <- normalized %in% c(
    "geoaccession", "gsm", "title", "sampletitle"
  )
  colnames(metadata)[eligible & !canonical]
}

audit_metadata_field_bijections <- function(expr_names, metadata) {
  candidate_fields <- metadata_identity_field_columns(metadata)
  if (!length(candidate_fields)) {
    return(data.frame(
      identity_method = character(), projection = character(),
      metadata_field = character(), metadata_rows = integer(),
      complete_values = logical(), unique_values = logical(),
      exact_expression_matches = integer(), complete_exact_bijection = logical(),
      mapping_signature = character(), conflict = logical(),
      decision = character(),
      stringsAsFactors = FALSE
    ))
  }

  rows <- lapply(candidate_fields, function(field) {
    values <- stage1_mapping_safe_character(metadata[[field]])
    complete_values <- length(values) == nrow(metadata) && !anyNA(values)
    unique_values <- complete_values && !anyDuplicated(values)
    expression_match_counts <- if (complete_values) {
      vapply(values, function(value) sum(expr_names == value), integer(1))
    } else {
      integer()
    }
    expression_indices <- if (complete_values) match(values, expr_names) else integer()
    complete_bijection <- unique_values &&
      length(expr_names) == nrow(metadata) &&
      !anyDuplicated(expr_names) &&
      length(expression_indices) == nrow(metadata) &&
      !anyNA(expression_indices) &&
      all(expression_match_counts == 1L) &&
      !anyDuplicated(expression_indices)
    data.frame(
      identity_method = "exact_metadata_field_bijection",
      projection = "none",
      metadata_field = field,
      metadata_rows = nrow(metadata),
      complete_values = complete_values,
      unique_values = unique_values,
      exact_expression_matches = if (complete_values) {
        sum(expression_match_counts == 1L)
      } else {
        0L
      },
      complete_exact_bijection = complete_bijection,
      mapping_signature = if (complete_bijection) {
        paste(expression_indices, collapse = ",")
      } else {
        NA_character_
      },
      conflict = FALSE,
      decision = if (complete_bijection) "eligible" else "rejected",
      stringsAsFactors = FALSE
    )
  })
  do.call(rbind, rows)
}

project_metadata_title_prefix <- function(metadata) {
  title_col <- stage1_mapping_find_column(
    metadata, c("title", "sample_title", "sampletitle")
  )
  if (is.na(title_col)) {
    return(list(
      available = FALSE, title_field = NA_character_,
      values = character(), reason = "title field unavailable"
    ))
  }
  titles <- stage1_mapping_safe_character(metadata[[title_col]])
  complete <- length(titles) == nrow(metadata) && !anyNA(titles)
  pieces <- if (complete) {
    strsplit(titles, ": ", fixed = TRUE)
  } else {
    list()
  }
  exact_delimiter <- complete &&
    length(pieces) == nrow(metadata) &&
    all(lengths(pieces) == 2L)
  prefixes <- if (exact_delimiter) {
    vapply(pieces, `[[`, character(1), 1L)
  } else {
    character()
  }
  suffixes <- if (exact_delimiter) {
    vapply(pieces, `[[`, character(1), 2L)
  } else {
    character()
  }
  nonempty <- exact_delimiter &&
    all(nzchar(trimws(prefixes))) &&
    all(nzchar(trimws(suffixes)))
  list(
    available = isTRUE(nonempty),
    title_field = title_col,
    values = if (isTRUE(nonempty)) prefixes else character(),
    reason = if (!complete) {
      "title values are incomplete"
    } else if (!exact_delimiter) {
      "each title must contain exactly one literal ': ' delimiter"
    } else if (!nonempty) {
      "title prefix and suffix must both be non-empty"
    } else {
      "strict title-prefix projection available"
    }
  )
}

audit_metadata_title_prefix_bijection <- function(expr_names, metadata) {
  projection <- project_metadata_title_prefix(metadata)
  if (is.na(projection$title_field)) {
    return(audit_metadata_field_bijections(expr_names, metadata)[0, ])
  }
  values <- projection$values
  complete_values <- isTRUE(projection$available) &&
    length(values) == nrow(metadata)
  unique_values <- complete_values && !anyDuplicated(values)
  expression_match_counts <- if (complete_values) {
    vapply(values, function(value) sum(expr_names == value), integer(1))
  } else {
    integer()
  }
  expression_indices <- if (complete_values) {
    match(values, expr_names)
  } else {
    integer()
  }
  complete_bijection <- unique_values &&
    length(expr_names) == nrow(metadata) &&
    !anyDuplicated(expr_names) &&
    length(expression_indices) == nrow(metadata) &&
    !anyNA(expression_indices) &&
    all(expression_match_counts == 1L) &&
    !anyDuplicated(expression_indices)
  data.frame(
    identity_method = "exact_metadata_title_prefix_bijection",
    projection = "metadata_title_prefix_before_colon_space",
    metadata_field = projection$title_field,
    metadata_rows = nrow(metadata),
    complete_values = complete_values,
    unique_values = unique_values,
    exact_expression_matches = if (complete_values) {
      sum(expression_match_counts == 1L)
    } else {
      0L
    },
    complete_exact_bijection = complete_bijection,
    mapping_signature = if (complete_bijection) {
      paste(expression_indices, collapse = ",")
    } else {
      NA_character_
    },
    conflict = FALSE,
    decision = if (complete_bijection) {
      "eligible"
    } else {
      paste0("rejected: ", projection$reason)
    },
    stringsAsFactors = FALSE
  )
}

build_sample_mapping <- function(expr_names, metadata,
                                 validated_scale_id = NA_character_,
                                 source_scale_ids = validated_scale_id) {
  if (is.null(metadata) || !nrow(metadata)) {
    out <- data.frame(
      expression_column = expr_names,
      geo_accession = NA_character_,
      sample_title = NA_character_,
      match_method = "metadata_unavailable",
      match_field = NA_character_,
      metadata_row = NA_integer_,
      stringsAsFactors = FALSE
    )
    attr(out, "metadata_field_audit") <- data.frame()
    attr(out, "metadata_field_mapping_status") <- "metadata_unavailable"
    attr(out, "metadata_field_used") <- NA_character_
    attr(out, "metadata_projection_used") <- NA_character_
    attr(out, "identity_projection_candidates") <- data.frame()
    attr(out, "identity_equivalent_alternatives") <- data.frame()
    attr(out, "identity_projection_mapping") <- data.frame()
    return(out)
  }

  gsm_col <- stage1_mapping_find_column(metadata, c("geo_accession", "geoaccession", "gsm"))
  title_col <- stage1_mapping_find_column(metadata, c("title", "sample_title", "sampletitle"))
  metadata_rownames <- stage1_mapping_safe_character(rownames(metadata))
  informative_rownames <- !identical(
    metadata_rownames, as.character(seq_len(nrow(metadata)))
  )
  gsm <- if (!is.na(gsm_col)) toupper(stage1_mapping_safe_character(metadata[[gsm_col]])) else toupper(rownames(metadata))
  parsed_gsm <- stage1_parse_canonical_gsm(gsm)
  valid_gsm <- parsed_gsm$valid
  gsm[valid_gsm] <- parsed_gsm$canonical[valid_gsm]
  gsm[!valid_gsm] <- NA_character_
  title <- if (!is.na(title_col)) stage1_mapping_safe_character(metadata[[title_col]]) else rep(NA_character_, nrow(metadata))
  if (is.null(gsm)) gsm <- rep(NA_character_, nrow(metadata))

  out <- data.frame(
    expression_column = expr_names,
    geo_accession = NA_character_,
    sample_title = NA_character_,
    match_method = "unmatched",
    match_field = NA_character_,
    metadata_row = NA_integer_,
    stringsAsFactors = FALSE
  )

  token_audit <- stage1_validate_header_gsm_tokens(expr_names)
  ambiguous_headers <- expr_names[token_audit$ambiguous]

  for (i in seq_along(expr_names)) {
    nm <- expr_names[i]
    tokens <- token_audit$tokens[[i]]
    if (length(tokens) > 1L) {
      out$match_method[i] <- "ambiguous"
      next
    }
    extracted <- if (length(tokens) == 1L) tokens[[1L]] else NA_character_
    hits <- integer()
    method <- NA_character_
    field <- NA_character_

    if (!is.na(extracted)) {
      hits <- which(gsm == extracted)
      method <- "GSM_in_column_name"
      field <- "geo_accession"
    }
    if (!length(hits)) {
      hits <- which(stage1_mapping_normalize_name(gsm) == stage1_mapping_normalize_name(nm))
      method <- "exact_GSM"
      field <- "geo_accession"
    }
    if (!length(hits) && informative_rownames) {
      hits <- which(stage1_mapping_normalize_name(metadata_rownames) == stage1_mapping_normalize_name(nm))
      method <- "exact_metadata_rowname"
      field <- "rownames(metadata)"
    }
    if (!length(hits) && any(!is.na(title))) {
      hits <- which(stage1_mapping_normalize_name(title) == stage1_mapping_normalize_name(nm))
      method <- "exact_title"
      field <- title_col %mapping_or% "title"
    }

    if (length(hits) == 1L) {
      out$geo_accession[i] <- gsm[hits]
      out$sample_title[i] <- title[hits]
      out$match_method[i] <- method
      out$match_field[i] <- field
      out$metadata_row[i] <- hits
    } else if (length(hits) > 1L) {
      out$match_method[i] <- "ambiguous"
    }
  }

  canonical_complete <- nrow(out) == nrow(metadata) &&
    !anyNA(out$metadata_row) && !anyDuplicated(out$metadata_row) &&
    setequal(out$metadata_row, seq_len(nrow(metadata)))
  field_audit <- audit_metadata_field_bijections(expr_names, metadata)
  prefix_audit <- audit_metadata_title_prefix_bijection(expr_names, metadata)
  mapping_audit <- rbind(field_audit, prefix_audit)
  eligible <- which(mapping_audit$complete_exact_bijection)
  eligible_signatures <- unique(mapping_audit$mapping_signature[eligible])
  canonical_signature <- if (canonical_complete) {
    paste(match(seq_len(nrow(metadata)), out$metadata_row), collapse = ",")
  } else {
    NA_character_
  }

  if (canonical_complete &&
      (!length(eligible_signatures) ||
       all(eligible_signatures == canonical_signature))) {
    if (length(eligible)) {
      mapping_audit$decision[eligible] <- "eligible_equivalent_to_canonical"
    }
    mapping_status <- "canonical_mapping_complete"
    field_used <- NA_character_
    projection_used <- NA_character_
  } else if (canonical_complete) {
    mapping_audit$conflict[eligible] <- TRUE
    mapping_audit$decision[eligible] <-
      "conflicting_complete_bijection_rejected"
    out$geo_accession <- NA_character_
    out$sample_title <- NA_character_
    out$match_method <- "identity_conflict"
    out$match_field <- NA_character_
    out$metadata_row <- NA_integer_
    mapping_status <- "conflicting_complete_identity_mappings_rejected"
    field_used <- NA_character_
    projection_used <- NA_character_
  } else if (length(eligible) && length(eligible_signatures) == 1L) {
    chosen <- eligible[1]
    chosen_field <- mapping_audit$metadata_field[chosen]
    chosen_method <- mapping_audit$identity_method[chosen]
    chosen_projection <- mapping_audit$projection[chosen]
    values <- if (
      identical(
        chosen_projection,
        "metadata_title_prefix_before_colon_space"
      )
    ) {
      project_metadata_title_prefix(metadata)$values
    } else {
      stage1_mapping_safe_character(metadata[[chosen_field]])
    }
    expression_indices <- match(values, expr_names)

    # Discard every partial canonical match. The fallback result comes from one
    # field only, which prevents mixed-identity mappings from passing validation.
    out$geo_accession <- NA_character_
    out$sample_title <- NA_character_
    out$match_method <- "unmatched"
    out$match_field <- NA_character_
    out$metadata_row <- NA_integer_
    out$geo_accession[expression_indices] <- gsm
    out$sample_title[expression_indices] <- title
    out$match_method[expression_indices] <- chosen_method
    out$match_field[expression_indices] <- chosen_field
    out$metadata_row[expression_indices] <- seq_len(nrow(metadata))
    mapping_audit$decision[eligible] <- "eligible_equivalent"
    mapping_audit$decision[chosen] <- "accepted"
    mapping_status <- if (length(eligible) == 1L) {
      chosen_method
    } else {
      "exact_identity_bijection_equivalent_methods"
    }
    field_used <- chosen_field
    projection_used <- if (identical(chosen_projection, "none")) {
      NA_character_
    } else {
      chosen_projection
    }
  } else {
    if (length(eligible)) {
      mapping_audit$conflict[eligible] <- TRUE
      mapping_audit$decision[eligible] <-
        "conflicting_complete_bijection_rejected"
      mapping_status <- "conflicting_exact_identity_mappings_rejected"
    } else {
      mapping_status <- "no_exact_identity_bijection"
    }
    field_used <- NA_character_
    projection_used <- NA_character_
  }

  scale_ids <- tolower(trimws(as.character(source_scale_ids)))
  validated_scale <- tolower(trimws(as.character(validated_scale_id)))
  affix_scale_valid <- length(validated_scale) == 1L &&
    !is.na(validated_scale) && nzchar(validated_scale) &&
    !is.na(stage1_affix_scale_token(validated_scale)) &&
    length(scale_ids) >= 1L && !anyNA(scale_ids) && all(nzchar(scale_ids)) &&
    length(unique(scale_ids)) == 1L &&
    identical(unique(scale_ids), validated_scale)
  projection_candidates <- data.frame()
  equivalent_alternatives <- data.frame()
  projection_mapping <- data.frame()
  if (affix_scale_valid && !is.na(gsm_col)) {
    authoritative_fields <- unique(c(
      gsm_col, title_col, metadata_identity_field_columns(metadata)
    ))
    authoritative_fields <- authoritative_fields[
      !is.na(authoritative_fields) & nzchar(authoritative_fields)
    ]
    affix_metadata <- metadata[, authoritative_fields, drop = FALSE]
    affix_result <- tryCatch(
      stage1_map_sample_headers(
        expr_names, affix_metadata,
        validated_scale_id = validated_scale,
        source_scale_ids = scale_ids
      ),
      sop_geo_scientific_review_stop = identity
    )
    if (inherits(affix_result, "sop_geo_scientific_review_stop")) {
      if (identical(
        affix_result$reason_code,
        "CONFLICTING_CANONICAL_GSM_BIJECTIONS"
      )) {
        stop(affix_result)
      }
    } else {
      projection_candidates <- attr(
        affix_result, "identity_projection_candidates"
      ) %mapping_or% data.frame()
      equivalent_alternatives <- attr(
        affix_result, "identity_equivalent_alternatives"
      ) %mapping_or% data.frame()
      uses_affix <- any(
        affix_result$identity_method ==
          "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION"
      )
      affix_complete <- nrow(affix_result) == nrow(metadata) &&
        !anyNA(affix_result$gsm) && !anyDuplicated(affix_result$gsm) &&
        setequal(affix_result$gsm, gsm)
      if (uses_affix && affix_complete) {
        metadata_rows <- match(affix_result$gsm, gsm)
        out$geo_accession <- affix_result$gsm
        out$sample_title <- title[metadata_rows]
        out$match_method <- affix_result$identity_method
        out$match_field <- affix_result$identity_field
        out$metadata_row <- metadata_rows
        mapping_status <- "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION"
        field_used <- unique(affix_result$identity_field[
          affix_result$identity_method ==
            "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION"
        ])[[1L]]
        projection_used <- "global_exact_boundary_affix_bijection"
        projection_mapping <- affix_result
      }
    }
  }
  if (length(ambiguous_headers)) {
    ambiguous_rows <- which(expr_names %in% ambiguous_headers)
    out$geo_accession[ambiguous_rows] <- NA_character_
    out$sample_title[ambiguous_rows] <- NA_character_
    out$match_method[ambiguous_rows] <- "ambiguous"
    out$match_field[ambiguous_rows] <- NA_character_
    out$metadata_row[ambiguous_rows] <- NA_integer_
    mapping_status <- "ambiguous_gsm_identity_rejected"
  }
  attr(out, "metadata_field_audit") <- mapping_audit
  attr(out, "metadata_field_mapping_status") <- mapping_status
  attr(out, "metadata_field_used") <- field_used
  attr(out, "metadata_projection_used") <- projection_used
  attr(out, "identity_projection_candidates") <- projection_candidates
  attr(out, "identity_equivalent_alternatives") <- equivalent_alternatives
  attr(out, "identity_projection_mapping") <- projection_mapping
  out
}

validate_sample_bijection <- function(mapping, metadata, context = "expression matrix") {
  reasons <- character()
  if (is.null(metadata) || !nrow(metadata)) {
    return(list(valid = FALSE, reasons = "sample metadata are unavailable"))
  }
  if (nrow(mapping) != nrow(metadata)) {
    reasons <- c(
      reasons,
      paste0(
        nrow(mapping), " expression columns versus ", nrow(metadata),
        " metadata rows"
      )
    )
  }
  if (any(is.na(mapping$metadata_row))) {
    reasons <- c(reasons, "one or more expression columns are unmatched or ambiguous")
  }
  mapped_rows <- mapping$metadata_row[!is.na(mapping$metadata_row)]
  if (anyDuplicated(mapped_rows)) {
    reasons <- c(reasons, "multiple expression columns map to the same metadata row")
  }
  missing_rows <- setdiff(seq_len(nrow(metadata)), mapped_rows)
  if (length(missing_rows)) {
    reasons <- c(
      reasons,
      paste0(length(missing_rows), " metadata row(s) have no expression column")
    )
  }
  if (!length(reasons) && !setequal(mapped_rows, seq_len(nrow(metadata)))) {
    reasons <- c(reasons, "mapped metadata rows do not form a complete set")
  }
  list(
    valid = !length(reasons),
    reasons = unique(reasons),
    context = context,
    n_expression_columns = nrow(mapping),
    n_metadata_rows = nrow(metadata),
    n_matched = length(mapped_rows),
    n_unique_metadata_rows = length(unique(mapped_rows)),
    n_missing_metadata_rows = length(missing_rows)
  )
}

stage1_subset_sample_mapping <- function(
    mapping_fact, authoritative_unit_roster) {
  fact_validation <- validate_validated_gsm_mapping_fact(mapping_fact)
  if (!isTRUE(fact_validation$valid) || !isTRUE(mapping_fact$valid)) {
    stop("Mapping subset requires an already validated GSE-wide mapping fact.")
  }
  mapping <- mapping_fact$mapping
  fact_roster <- mapping_fact$authoritative_roster
  requested_roster <- authoritative_unit_roster
  if (!is.character(fact_roster) || anyNA(fact_roster) ||
      any(!nzchar(fact_roster)) || anyDuplicated(fact_roster) ||
      !is.character(mapping$geo_accession) ||
      !identical(nrow(mapping), length(fact_roster)) ||
      anyNA(mapping$geo_accession) || anyDuplicated(mapping$geo_accession) ||
      !setequal(mapping$geo_accession, fact_roster)) {
    stop("GSE-wide mapping fact roster is not structurally complete.")
  }
  if (!is.character(requested_roster) || !length(requested_roster) ||
      anyNA(requested_roster) || any(!nzchar(requested_roster)) ||
      anyDuplicated(requested_roster) ||
      length(requested_roster) >= length(fact_roster) ||
      !all(requested_roster %in% fact_roster)) {
    stop("Authoritative unit roster must be a strict legal subset of the GSE-wide fact roster.")
  }
  keep <- mapping$geo_accession %in% requested_roster
  if (sum(keep) != length(requested_roster)) {
    stop("Authoritative unit roster does not select exactly one existing mapping row per GSM.")
  }
  subset_mapping <- mapping[keep, , drop = FALSE]
  custom_attributes <- setdiff(
    names(attributes(mapping)), c("names", "row.names", "class")
  )
  for (attribute in custom_attributes) {
    attr(subset_mapping, attribute) <- attr(mapping, attribute, exact = TRUE)
  }
  projection <- mapping_fact$identity_projection_mapping
  if (!is.data.frame(projection) || nrow(projection) != nrow(mapping)) {
    stop("GSE-wide mapping fact identity projection is not row-aligned.")
  }
  out <- mapping_fact
  out$authoritative_roster <- requested_roster
  out$mapping <- subset_mapping
  out$identity_projection_mapping <- projection[keep, , drop = FALSE]
  out$validation$n_expression_columns <- as.integer(sum(keep))
  out$validation$n_metadata_rows <- as.integer(sum(keep))
  out$validation$n_matched <- as.integer(sum(keep))
  out$validation$n_unique_metadata_rows <- as.integer(sum(keep))
  out$validation$n_missing_metadata_rows <- 0L
  out
}

STAGE1_MAPPING_FACT_FIELDS <- c(
  "variant", "authoritative_roster", "mapping", "mapping_status",
  "metadata_field_used", "metadata_projection_used",
  "metadata_field_audit", "identity_projection_mapping",
  "identity_projection_candidates", "identity_equivalent_alternatives",
  "validation", "unmatched_headers", "ambiguous_headers",
  "provenance", "valid"
)

new_validated_gsm_mapping_fact <- function(mapping, metadata, variant,
                                             authoritative_roster = NULL,
                                             provenance = list(), context = variant) {
  validation <- validate_sample_bijection(mapping, metadata, context)
  roster <- if (is.null(authoritative_roster)) {
    mapped_values <- mapping$geo_accession[!is.na(mapping$geo_accession)]
    if (length(mapped_values)) {
      stage1_canonical_gsm(mapped_values, "Mapped GSM roster")
    } else {
      character()
    }
  } else {
    stage1_canonical_gsm(authoritative_roster, "Authoritative mapping roster")
  }
  mapped <- mapping$geo_accession[!is.na(mapping$geo_accession)]
  complete_roster <- length(mapped) == length(roster) && !anyDuplicated(mapped) && setequal(mapped, roster)
  token_audit <- stage1_validate_header_gsm_tokens(mapping$expression_column)
  ambiguous_headers <- mapping$expression_column[token_audit$ambiguous]
  unmatched_headers <- mapping$expression_column[
    is.na(mapping$metadata_row) & !mapping$expression_column %in% ambiguous_headers
  ]
  projection_mapping <- attr(
    mapping, "identity_projection_mapping"
  ) %mapping_or% data.frame()
  if (!is.data.frame(projection_mapping) || !nrow(projection_mapping)) {
    tokens <- stage1_header_gsm_token(mapping$expression_column)
    direct <- lengths(tokens) == 1L & !is.na(mapping$geo_accession) &
      vapply(seq_along(tokens), function(i) {
        length(tokens[[i]]) == 1L &&
          identical(tokens[[i]][[1L]], mapping$geo_accession[[i]])
      }, logical(1))
    projection_mapping <- data.frame(
      original_header = as.character(mapping$expression_column),
      gsm = as.character(mapping$geo_accession),
      identity_method = ifelse(
        direct, "direct_gsm_token", "global_strict_metadata_bijection"
      ),
      identity_field = as.character(mapping$match_field),
      stringsAsFactors = FALSE
    )
  }
  fact <- list(
    variant = as.character(variant),
    authoritative_roster = roster,
    mapping = mapping,
    mapping_status = attr(mapping, "metadata_field_mapping_status") %mapping_or% if (validation$valid) "canonical_mapping_complete" else "invalid",
    metadata_field_used = attr(mapping, "metadata_field_used") %mapping_or% NA_character_,
    metadata_projection_used = attr(mapping, "metadata_projection_used") %mapping_or% NA_character_,
    metadata_field_audit = attr(mapping, "metadata_field_audit") %mapping_or% data.frame(),
    identity_projection_mapping = projection_mapping,
    identity_projection_candidates = attr(mapping, "identity_projection_candidates") %mapping_or% data.frame(),
    identity_equivalent_alternatives = attr(mapping, "identity_equivalent_alternatives") %mapping_or% data.frame(),
    validation = validation,
    unmatched_headers = unmatched_headers,
    ambiguous_headers = ambiguous_headers,
    provenance = provenance,
    valid = isTRUE(validation$valid) && isTRUE(complete_roster)
  )
  stopifnot(identical(names(fact), STAGE1_MAPPING_FACT_FIELDS))
  fact
}

derive_validated_gsm_mapping_fact <- function(headers, metadata, variant,
                                               authoritative_roster = NULL,
                                               validated_scale_id = NA_character_,
                                               source_scale_ids = validated_scale_id,
                                               provenance = list(),
                                               final_strict = FALSE) {
  token_audit <- stage1_validate_header_gsm_tokens(headers)
  if (isTRUE(final_strict) && any(token_audit$ambiguous)) {
    stage1_stop_review(
      "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN",
      "An expression header contains multiple distinct GSM tokens."
    )
  }
  mapping <- build_sample_mapping(headers, metadata, validated_scale_id, source_scale_ids)
  new_validated_gsm_mapping_fact(mapping, metadata, variant, authoritative_roster, provenance, variant)
}

validate_validated_gsm_mapping_fact <- function(fact) {
  reasons <- character()
  if (!is.list(fact) || !identical(names(fact), STAGE1_MAPPING_FACT_FIELDS)) reasons <- c(reasons, "mapping fact schema is invalid")
  if (!length(reasons)) {
    if (!is.data.frame(fact$mapping)) reasons <- c(reasons, "mapping member is not a data frame")
    if (!is.list(fact$validation) || !is.logical(fact$valid) || length(fact$valid) != 1L) reasons <- c(reasons, "mapping fact validity fields are invalid")
    if (length(fact$ambiguous_headers) && isTRUE(fact$valid)) reasons <- c(reasons, "ambiguous mapping fact is marked valid")
  }
  list(valid = !length(reasons), reasons = unique(reasons))
}

derive_pr02_canonical_mapping_fact <- function(metadata, authoritative_roster, count_columns, provenance = list()) {
  ordered <- order_series_soft_metadata_for_count_columns(metadata, authoritative_roster, count_columns)
  derive_validated_gsm_mapping_fact(count_columns, ordered, "PR-02", count_columns, provenance = provenance, final_strict = TRUE)
}
