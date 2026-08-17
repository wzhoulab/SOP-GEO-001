# Frozen Stage 1 test-contract helpers.
#
# TEST_CONTRACT_HELPER — NOT_CURRENT_PRODUCTION_AUTHORITY
# This file is sourced only by tests/run_stage1_contract_tests.R after the
# verified production runtime has loaded. Production entrypoints never source
# tests/ and these helpers must not be promoted into the runtime call graph.

stage1_route_decision <- function(assay_class, series_matrix_available,
                                  ncbi_complete, supplementary_complete,
                                  ncbi_status = "unavailable") {
  assay_class <- tolower(trimws(as.character(assay_class)))
  if (identical(assay_class, "microarray")) {
    if (!isTRUE(series_matrix_available)) {
      stage1_stop_review(
        "NO_VALIDATED_EXPRESSION_SOURCE", "No validated PR-01 source is available."
      )
    }
    return(list(
      route_id = "PR-01", source_id = "geo_series_matrix",
      source_display_name = "GEO Series Matrix", legacy_compatible = TRUE,
      mix_sources = FALSE
    ))
  }
  if (!identical(assay_class, "rnaseq")) {
    stage1_stop_review(
      "ASSAY_CLASS_UNRESOLVED", "Expression assay class is not uniquely supported."
    )
  }
  if (isTRUE(ncbi_complete)) {
    return(list(
      route_id = "PR-02", source_id = STAGE1_NCBI_SOURCE_ID,
      source_display_name = STAGE1_NCBI_SOURCE_NAME,
      legacy_compatible = TRUE, mix_sources = FALSE
    ))
  }
  if (isTRUE(supplementary_complete)) {
    return(list(
      route_id = "PR-03", source_id = "validated_author_source",
      source_display_name = "Validated author expression source",
      legacy_compatible = TRUE, mix_sources = FALSE,
      fallback_from_ncbi = identical(ncbi_status, "incomplete")
    ))
  }
  stage1_stop_review(
    "NO_VALIDATED_EXPRESSION_SOURCE",
    "RNA-seq has no complete validated PR-02 or PR-03 source; Series Matrix expression is forbidden.",
    provenance_reason = if (isTRUE(series_matrix_available)) {
      "RNASEQ_SERIES_MATRIX_FORBIDDEN"
    } else {
      NA_character_
    }
  )
}

stage1_resolve_unit_source <- function(unit_roster, candidates) {
  roster <- sort(unique(stage1_canonical_gsm(unit_roster, "Unit roster")))
  if (!is.list(candidates) || !length(candidates)) {
    stage1_stop_review(
      "NO_VALIDATED_EXPRESSION_SOURCE", "No validated source candidate is available."
    )
  }
  for (i in seq_along(candidates)) {
    candidate <- candidates[[i]]
    if (!is.list(candidate) || !is.matrix(candidate$matrix) ||
        !nrow(candidate$matrix) || !ncol(candidate$matrix) ||
        is.null(rownames(candidate$matrix)) || is.null(colnames(candidate$matrix))) {
      stage1_stop_review(
        "SOURCE_CANDIDATE_INVALID", "A source candidate is not a feature-by-sample matrix."
      )
    }
    columns <- stage1_canonical_gsm(colnames(candidate$matrix), "Candidate columns")
    if (anyDuplicated(columns) || any(!columns %in% roster)) {
      stage1_stop_review(
        "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN",
        "A candidate contains duplicate, unmapped or foreign GSM columns."
      )
    }
    colnames(candidate$matrix) <- columns
    suppressWarnings(storage.mode(candidate$matrix) <- "numeric")
    if (any(!is.finite(candidate$matrix))) {
      stage1_stop_review(
        "SOURCE_CANDIDATE_INVALID", "A candidate contains non-finite expression values."
      )
    }
    candidates[[i]] <- candidate
  }

  complete <- which(vapply(candidates, function(candidate) {
    setequal(colnames(candidate$matrix), roster)
  }, logical(1)))
  if (length(complete) > 1L) {
    chosen_set <- candidates[complete]
    equivalent <- vapply(chosen_set[-1L], function(candidate) {
      stage1_scientific_matrix_equivalent(chosen_set[[1L]], candidate)
    }, logical(1))
    if (length(equivalent) && !all(equivalent)) {
      stage1_stop_review(
        "MULTIPLE_NONEQUIVALENT_COMPLETE_SOURCES",
        "Multiple scientifically non-equivalent complete sources are available."
      )
    }
  }

  check_overlap_conflicts <- function() {
    if (length(candidates) <= 1L) return(invisible(TRUE))
    for (i in seq_len(length(candidates) - 1L)) {
      for (j in seq.int(i + 1L, length(candidates))) {
        overlap <- intersect(colnames(candidates[[i]]$matrix),
                             colnames(candidates[[j]]$matrix))
        if (!length(overlap) ||
            !identical(sort(rownames(candidates[[i]]$matrix)),
                       sort(rownames(candidates[[j]]$matrix)))) next
        features <- sort(rownames(candidates[[i]]$matrix))
        left <- stage1_align_candidate_matrix(
          candidates[[i]], features, sort(overlap)
        )
        right <- stage1_align_candidate_matrix(
          candidates[[j]], features, sort(overlap)
        )
        if (!identical(unname(left), unname(right))) {
          stage1_stop_review(
            "OVERLAPPING_GSM_VALUE_CONFLICT",
            "Overlapping GSM values differ between candidate sources."
          )
        }
      }
    }
    invisible(TRUE)
  }

  if (length(complete)) {
    check_overlap_conflicts()
    chosen_set <- candidates[complete]
    keys <- vapply(chosen_set, stage1_candidate_key, character(1))
    chosen <- chosen_set[[order(keys)[[1L]]]]
    return(list(
      matrix = chosen$matrix[, roster, drop = FALSE],
      canonical_source = chosen,
      duplicate_source_ids = vapply(
        chosen_set, function(x) as.character(x$source_id), character(1)
      ),
      assembly = FALSE
    ))
  }

  candidate_count <- length(candidates)
  assemblies <- list()
  if (candidate_count <= 20L) {
    for (size in seq_len(candidate_count)) {
      combinations <- utils::combn(candidate_count, size, simplify = FALSE)
      for (indices in combinations) {
        subset <- candidates[indices]
        columns <- lapply(subset, function(x) colnames(x$matrix))
        combined <- unlist(columns, use.names = FALSE)
        if (anyDuplicated(combined) || !identical(sort(combined), roster)) next
        if (length(subset) > 1L && !all(vapply(subset[-1L], function(x) {
          stage1_candidate_compatible(subset[[1L]], x)
        }, logical(1)))) next
        key_order <- order(vapply(subset, stage1_candidate_key, character(1)))
        subset <- subset[key_order]
        feature_order <- rownames(subset[[1L]]$matrix)
        matrix <- do.call(cbind, lapply(subset, function(x) {
          stage1_align_candidate_matrix(x, feature_order, colnames(x$matrix))
        }))
        matrix <- matrix[, roster, drop = FALSE]
        assemblies[[length(assemblies) + 1L]] <- list(
          indices = indices, sources = subset, matrix = matrix
        )
      }
    }
  }
  if (!length(assemblies)) {
    check_overlap_conflicts()
    all_columns <- unlist(lapply(candidates, function(x) colnames(x$matrix)),
                          use.names = FALSE)
    if (setequal(unique(all_columns), roster)) {
      scales <- unique(vapply(candidates, function(x) {
        paste(x$scale_id, x$transform_state, sep = "/")
      }, character(1)))
      if (length(scales) > 1L) {
        stage1_stop_review(
          "INCOMPATIBLE_SCALE", "Candidate shards have incompatible scales or transforms."
        )
      }
      stage1_stop_review(
        "INCOMPATIBLE_FEATURE_REFERENCE",
        "Candidate shards have incompatible feature, reference or processing semantics."
      )
    }
    stage1_stop_review(
      "GSE_UNIT_UNION_INCOMPLETE", "Validated candidates do not cover the unit roster."
    )
  }
  signatures <- vapply(assemblies, function(x) {
    paste(c(dim(x$matrix), as.character(x$matrix)), collapse = "\034")
  }, character(1))
  if (length(unique(signatures)) > 1L) {
    stage1_stop_review(
      "MULTIPLE_NONEQUIVALENT_ASSEMBLIES",
      "Multiple scientifically non-equivalent complementary assemblies exist."
    )
  }
  check_overlap_conflicts()
  keys <- vapply(assemblies, function(x) {
    paste(vapply(x$sources, stage1_candidate_key, character(1)), collapse = "\035")
  }, character(1))
  chosen <- assemblies[[order(keys)[[1L]]]]
  list(
    matrix = chosen$matrix,
    canonical_source = chosen$sources[[1L]],
    duplicate_source_ids = vapply(
      chosen$sources, function(x) as.character(x$source_id), character(1)
    ),
    assembly = TRUE, constituent_sources = chosen$sources
  )
}

stage1_preserve_source_file <- function(path, destination_dir, url,
                                        archive_member_path = NA_character_,
                                        parent_archive_sha256 = NA_character_) {
  if (!file.exists(path) || dir.exists(path)) {
    stop("Source preservation requires an existing regular file.")
  }
  dir.create(destination_dir, recursive = TRUE, showWarnings = FALSE)
  destination <- file.path(destination_dir, basename(path))
  if (file.exists(destination)) {
    stop("Source preservation refuses to overwrite an existing file.")
  }
  if (!isTRUE(file.copy(path, destination, overwrite = FALSE, copy.mode = TRUE))) {
    stop("Source preservation copy failed.")
  }
  source_sha <- sha256_file_machine(path)
  if (!identical(sha256_file_machine(destination), source_sha)) {
    stop("Source preservation checksum mismatch.")
  }
  list(
    original_filename = basename(path), source_url = as.character(url),
    downloaded_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    byte_size = unname(file.info(path)$size), sha256 = source_sha,
    archive_member_path = archive_member_path,
    parent_archive_sha256 = parent_archive_sha256,
    preserved_path = destination
  )
}

stage1_scale_record <- function(source_wording, transform_state = "none") {
  wording <- trimws(as.character(source_wording))
  normalized <- tolower(wording)
  labels <- c(
    "raw counts" = "Raw counts", "estimated counts" = "Estimated counts",
    "tpm" = "TPM", "fpkm" = "FPKM", "rpkm" = "RPKM", "cpm" = "CPM",
    "vst" = "VST", "rlog" = "rlog",
    "processed signal/intensity" = "Processed signal/intensity"
  )
  keys <- names(labels)
  matched <- keys[vapply(keys, function(key) {
    grepl(key, normalized, fixed = TRUE)
  }, logical(1))]
  if (!length(matched)) {
    stage1_stop_review("SCALE_UNRESOLVED", "Expression scale cannot be determined safely.")
  }
  key <- matched[[1L]]
  list(
    scale_id = gsub("[^a-z0-9]+", "_", key),
    scale_label = unname(labels[[key]]),
    source_declared_wording = wording,
    transform_state = as.character(transform_state)
  )
}

stage1_ncbi_source_identity <- function() {
  list(source_id = STAGE1_NCBI_SOURCE_ID,
       source_display_name = STAGE1_NCBI_SOURCE_NAME)
}

stage1_terminal_mapping <- function(gate) {
  gate <- as.character(gate)
  if (gate %in% c(
    "checksum", "decompression", "serialization", "download", "dependency",
    "filesystem", "permission", "internal_invariant"
  )) return(list(terminal_status = "FAILED", exit_code = 1L))
  if (identical(gate, "cli_misuse")) {
    return(list(terminal_status = "CLI misuse", exit_code = 2L))
  }
  if (gate %in% c(
    "assay", "scope", "source", "scale", "identity", "membership",
    "completeness", "scientific_ambiguity"
  )) return(list(terminal_status = "STOPPED_FOR_REVIEW", exit_code = 3L))
  if (identical(gate, "complete")) {
    return(list(terminal_status = "SUCCESS", exit_code = 0L))
  }
  stop("Unknown Stage 1 terminal gate.")
}

stage1_gse_terminal_status <- function(authoritative_in_scope, units,
                                       spatial_only = FALSE) {
  if (!length(authoritative_in_scope)) {
    return(list(
      terminal_status = "STOPPED_FOR_REVIEW", exit_code = 3L,
      reason_codes = "NO_IN_SCOPE_EXPRESSION_GSM",
      evidence_state = if (isTRUE(spatial_only)) "OUT_OF_SCOPE" else "OUT_OF_SCOPE",
      delivery_states = rep("RETAINED_NONFINAL", length(units))
    ))
  }
  complete <- length(units) > 0L && all(vapply(units, function(unit) {
    identical(unit$unit_completeness, "COMPLETE")
  }, logical(1)))
  partition_valid <- tryCatch({
    stage1_validate_partition(
      authoritative_in_scope, lapply(units, `[[`, "gsm_roster")
    )
    TRUE
  }, error = function(e) FALSE)
  success <- complete && partition_valid
  list(
    terminal_status = if (success) "SUCCESS" else "STOPPED_FOR_REVIEW",
    exit_code = if (success) 0L else 3L,
    reason_codes = if (success) character() else "GSE_INCOMPLETE",
    evidence_state = NA_character_,
    delivery_states = rep(
      if (success) "FINAL" else "RETAINED_NONFINAL", length(units)
    )
  )
}
