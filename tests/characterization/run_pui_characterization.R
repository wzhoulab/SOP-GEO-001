#!/usr/bin/env Rscript

# Phase 1 per-unit scientific fact isolation characterization runner.
# This file is test-only. It sources the current production engine, builds
# deterministic offline fixtures, and evaluates the exact production
# multi-unit processing loop by extracting that expression from main().
# It does not modify production files.

options(stringsAsFactors = FALSE, warn = 1)

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), "..", ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(TZ = "UTC")

reference_root <- Sys.getenv(
  "SOP_GEO_ANNOTATION_REFERENCE_ROOT",
  unset = file.path(
    path.expand("~"), "Lab_Project", "Reference_Data", "annotation"
  )
)
fixture_root <- file.path(repo_root, "tests", "characterization", "fixtures")
evidence_root <- file.path(
  "/tmp",
  paste0(
    "SOP_GEO_Phase1_evidence_",
    format(Sys.time(), "%Y%m%dT%H%M%S"), "_pid", Sys.getpid()
  )
)
dir.create(evidence_root, recursive = TRUE, showWarnings = FALSE)

cat("EVIDENCE_ROOT=", evidence_root, "\n", sep = "")

api <- new.env(parent = baseenv())
suppressMessages(sys.source("SOP_GEO_001_v0.9.0.R", envir = api))

`%||%` <- function(x, y) if (is.null(x) || !length(x) || all(is.na(x))) y else x

main_exprs_for_helpers <- as.list(body(api$main))[-1L]
main_helpers <- new.env(parent = api)
main_helpers$file_test <- utils::file_test
for (expr in main_exprs_for_helpers) {
  is_function_assignment <- is.call(expr) &&
    identical(expr[[1L]], as.name("<-")) &&
    is.symbol(expr[[2L]]) &&
    is.call(expr[[3L]]) &&
    identical(expr[[3L]][[1L]], as.name("function"))
  if (isTRUE(is_function_assignment)) {
    try(eval(expr, envir = main_helpers), silent = TRUE)
  }
}

sha256 <- function(path) {
  output <- system2("sha256sum", c("--", path), stdout = TRUE, stderr = TRUE)
  sub("[[:space:]].*$", "", output[[1L]])
}

read_tsv <- function(path) {
  utils::read.delim(
    path, sep = "\t", header = TRUE, quote = "", comment.char = "",
    stringsAsFactors = FALSE, check.names = FALSE
  )
}

write_tsv_evidence <- function(x, name) {
  path <- file.path(evidence_root, name)
  utils::write.table(
    x, file = path, sep = "\t", quote = FALSE, row.names = FALSE,
    col.names = TRUE, na = ""
  )
  path
}

digest_object <- function(object) {
  paste0(openssl::sha256(serialize(object, connection = NULL, ascii = FALSE, version = 3)))
}

digest_matrix_values <- function(mat) {
  mat <- as.matrix(mat)
  digest_object(list(
    dim = dim(mat),
    rows = rownames(mat),
    columns = colnames(mat),
    values = unname(as.vector(mat))
  ))
}

make_metadata <- function(
    gsms, platform, organism, experiment = "", strategy = "RNA-Seq",
    source = "TRANSCRIPTOMIC", selection = "cDNA",
    taxid = NA_character_) {
  out <- data.frame(
    geo_accession = gsms,
    platform_id = platform,
    title = "RNA-seq expression",
    library_strategy_ch1 = strategy,
    library_source_ch1 = source,
    library_selection_ch1 = selection,
    data_processing = experiment,
    organism_ch1 = organism,
    stringsAsFactors = FALSE
  )
  if (!is.na(taxid)) out$taxid_ch1 <- taxid
  out
}

membership_from_gsm <- function(api, gse_id, gsms) {
  header <- c(
    paste0("^SERIES = ", gse_id),
    paste0("!Series_sample_id = ", gsms)
  )
  api$validate_series_soft_membership_header(
    paste0("^SERIES = ", gse_id), header, gse_id
  )
}

build_authoritative_units <- function(api, gse_id, gsms, metadata) {
  membership <- membership_from_gsm(api, gse_id, gsms)
  population <- api$derive_authoritative_population_facts(
    population_authority = "series_soft_membership",
    gse_id = gse_id,
    series_membership = membership,
    metadata = metadata
  )
  bundle <- api$construct_authoritative_expression_unit_facts(
    population, gse_id, metadata
  )
  list(population = population, bundle = bundle, membership = membership)
}

validate_candidate_for_unit <- function(
    api, candidate_path, unit_metadata, unit_id, authoritative_text = "Transcripts per million (TPM)") {
  main_helpers$validate_supplementary_candidate(
    path = candidate_path,
    metadata = unit_metadata,
    authoritative_text = authoritative_text,
    candidate_specific_authoritative = TRUE,
    candidate_evidence_detail = "fixed synthetic fixture",
    scale_scope_id = paste0("PR-03:expression-unit:", unit_id, ":", basename(candidate_path))
  )
}

global_mapping_fact_for_units <- function(api, gse_id, all_metadata, all_gsms, unit_count) {
  api$derive_validated_gsm_mapping_fact(
    headers = all_gsms,
    metadata = all_metadata,
    variant = "PR-03-multi-GSE-wide",
    authoritative_roster = all_gsms,
    validated_scale_id = "tpm",
    source_scale_ids = rep("tpm", length(all_gsms)),
    final_strict = TRUE
  )
}

metadata_organism_text <- function(metadata) {
  organism_cols <- grep("organism", colnames(metadata), ignore.case = TRUE, value = TRUE)
  if (!length(organism_cols)) return("")
  tolower(paste(metadata[, organism_cols, drop = FALSE], collapse = " "))
}

annotation_species_from_metadata <- function(metadata) {
  text <- metadata_organism_text(metadata)
  if (grepl("homo sapiens|human", text)) return("human")
  if (grepl("mus musculus|mouse", text)) return("mouse")
  NA_character_
}

prepare_annotation_state <- function(
    api, first_result, first_metadata, reference_root,
    technology = "rnaseq", selected_source = "validated_supplementary_table",
    geo_gpl_annotation_mode = "SeriesMatrix_unavailable") {
  first_expr <- first_result$parsed$expr
  standardized <- main_helpers$standardize_annotation(
    first_result$parsed$annotation, rownames(first_expr), technology,
    selected_source, geo_gpl_annotation_mode
  )
  species <- annotation_species_from_metadata(first_metadata)
  spec <- main_helpers$annotation_reference_spec(species, reference_root)
  snapshot <- if (is.null(spec)) {
    list(
      status = "missing", data = NULL, manifest = NULL, spec = NULL,
      detail = "Human or mouse species could not be established."
    )
  } else {
    inspection <- main_helpers$inspect_annotation_reference_installation(
      reference_root, spec
    )
    if (identical(inspection$status, "local_valid")) {
      inspection$loaded_snapshot
    } else {
      list(
        status = "missing", data = NULL, manifest = NULL, spec = spec,
        detail = paste0("Annotation reference not available: ", inspection$status)
      )
    }
  }
  resolution <- main_helpers$resolve_annotation_fixed_reference(
    standardized$annotation, standardized$provenance, snapshot,
    technology, species
  )
  annotation_std <- resolution$annotation
  annotation_provenance <- resolution$provenance
  snapshot_status <- resolution$snapshot_status
  machine_status <- if (identical(snapshot_status, "available")) {
    "AVAILABLE"
  } else if (!is.null(spec)) {
    "MISSING_REQUIRED"
  } else {
    "NOT_APPLICABLE"
  }
  manifest_id <- if (identical(machine_status, "NOT_APPLICABLE")) {
    NA_character_
  } else {
    api$ANNOTATION_REFERENCE_ID
  }
  manifest_release <- if (identical(machine_status, "NOT_APPLICABLE")) {
    NA_character_
  } else {
    api$ANNOTATION_REFERENCE_RELEASE
  }
  feature_type <- main_helpers$infer_feature_type(annotation_std, technology)
  collapsed <- main_helpers$collapse_expression(
    first_expr, annotation_std, technology,
    first_result$scale_fact$type, feature_type,
    field_provenance = annotation_provenance
  )
  list(
    annotation_species = species,
    annotation_snapshot = snapshot,
    annotation_std = annotation_std,
    annotation_field_provenance = annotation_provenance,
    annotation_snapshot_status = snapshot_status,
    annotation_machine_status = machine_status,
    annotation_manifest_id = manifest_id,
    annotation_manifest_release = manifest_release,
    feature_type = feature_type,
    collapsed = collapsed
  )
}

extract_multi_unit_for_loop <- function(api) {
  main_exprs <- as.list(body(api$main))[-1L]
  is_if <- vapply(main_exprs, function(e) {
    is.call(e) && identical(e[[1L]], as.name("if"))
  }, logical(1))
  if_exprs <- main_exprs[is_if]
  cond_texts <- vapply(if_exprs, function(e) {
    paste(deparse(e[[2L]], width.cutoff = 500L), collapse = " ")
  }, character(1))
  target <- which(grepl("length(stage1_multi_unit_payload) > 1L", cond_texts, fixed = TRUE))
  if (length(target) != 1L) stop("Could not locate the production multi-unit loop.")
  true_branch <- if_exprs[[target]][[3L]]
  true_exprs <- as.list(true_branch)[-1L]
  is_for <- vapply(true_exprs, function(e) {
    is.call(e) && identical(e[[1L]], as.name("for"))
  }, logical(1))
  for_hits <- which(is_for)
  if (length(for_hits) < 1L) stop("Could not locate the production per-unit for loop.")
  loop_index <- for_hits[[1L]]
  prelude <- if (loop_index > 1L) true_exprs[seq_len(loop_index - 1L)] else list()
  is_function_assignment <- vapply(prelude, function(e) {
    is.call(e) && identical(e[[1L]], as.name("<-")) &&
      is.symbol(e[[2L]]) && is.call(e[[3L]]) &&
      identical(e[[3L]][[1L]], as.name("function"))
  }, logical(1))
  list(loop = true_exprs[[loop_index]], prelude = prelude[is_function_assignment])
}

multi_unit_for_loop <- extract_multi_unit_for_loop(api)

make_payload <- function(api, unit, unit_metadata, result, candidate_path,
                         global_mapping_fact, source_name) {
  result$source_path <- candidate_path
  result$gse_mapping_fact <- global_mapping_fact
  result$identity_projection_mapping <- global_mapping_fact$identity_projection_mapping
  result$identity_projection_candidates <- global_mapping_fact$identity_projection_candidates
  result$identity_equivalent_alternatives <- global_mapping_fact$identity_equivalent_alternatives
  c(unit, list(
    metadata = unit_metadata, result = result, source_name = source_name,
    route_id = "PR-03", source_id = "validated_author_source"
  ))
}

run_loop <- function(api, gse_id, payloads, annotation_state,
                     geo_gpl_annotation_mode = "SeriesMatrix_unavailable") {
  temp_root <- tempfile("sop_geo_characterization_loop_")
  dir.create(temp_root, recursive = TRUE, showWarnings = FALSE)
  loop_env <- new.env(parent = main_helpers)
  assign("stage1_multi_unit_payload", payloads, envir = loop_env)
  assign("resolved_units", vector("list", length(payloads)), envir = loop_env)
  assign("combined_mappings", vector("list", length(payloads)), envir = loop_env)
  assign("selected_unit_sources", character(), envir = loop_env)
  assign("stage1_unit_temp_root", temp_root, envir = loop_env)
  assign("gse_id", gse_id, envir = loop_env)
  assign("geo_gpl_annotation_mode", geo_gpl_annotation_mode, envir = loop_env)
  assign("annotation_std", annotation_state$annotation_std, envir = loop_env)
  assign("annotation_field_provenance", annotation_state$annotation_field_provenance, envir = loop_env)
  assign("collapsed", annotation_state$collapsed, envir = loop_env)
  assign("feature_type", annotation_state$feature_type, envir = loop_env)
  assign("annotation_snapshot", annotation_state$annotation_snapshot, envir = loop_env)
  assign("annotation_species", annotation_state$annotation_species, envir = loop_env)
  assign("annotation_snapshot_status", annotation_state$annotation_snapshot_status, envir = loop_env)
  assign("annotation_machine_status", annotation_state$annotation_machine_status, envir = loop_env)
  assign("annotation_manifest_id", annotation_state$annotation_manifest_id, envir = loop_env)
  assign("annotation_manifest_release", annotation_state$annotation_manifest_release, envir = loop_env)
  for (expr in multi_unit_for_loop$prelude) eval(expr, envir = loop_env)
  eval(multi_unit_for_loop$loop, envir = loop_env)
  list(
    resolved_units = get("resolved_units", envir = loop_env, inherits = FALSE),
    combined_mappings = get("combined_mappings", envir = loop_env, inherits = FALSE),
    selected_unit_sources = get("selected_unit_sources", envir = loop_env, inherits = FALSE),
    artifact_root = temp_root
  )
}

unit_fact_bundle <- function(api, unit) {
  ann <- read_tsv(unit$role_paths$feature_annotation)
  scale_fact <- unit$result$scale_fact
  expr <- unit$result$parsed$expr
  gene_expr <- NULL
  if (!is.na(unit$role_paths$gene_level_matrix) &&
      file.exists(unit$role_paths$gene_level_matrix)) {
    gene_df <- read_tsv(unit$role_paths$gene_level_matrix)
    gene_fixed <- c(
      "official_gene_symbol", "entrez_gene_id", "ensembl_gene_id", "gene_key"
    )
    sample_cols <- setdiff(colnames(gene_df), gene_fixed)
    gene_expr <- as.matrix(gene_df[, sample_cols, drop = FALSE])
    suppressWarnings(storage.mode(gene_expr) <- "numeric")
    rownames(gene_expr) <- gene_df$gene_key
  }
  mapping_status <- as.character(ann$mapping_status %||% character(nrow(ann)))
  mapping_table <- table(mapping_status, useNA = "no")
  list(
    unit_id = unit$unit_id,
    unit_ordinal = unit$unit_ordinal,
    gsm_roster = unit$gsm_roster,
    platform_accession = unit$platform_accession,
    feature_identity_type = unit$feature_identity_type,
    reference_identity = unit$reference_identity,
    annotation_level = unit$annotation_level,
    annotation_reference_status = unit$annotation_reference_status,
    annotation_reference_id = unit$annotation_reference_id,
    annotation_reference_release = unit$annotation_reference_release,
    gene_level_status = unit$gene_level_status,
    scale_id = scale_fact$scale_id,
    scale_type = scale_fact$type,
    source_id = unit$source_id,
    source_display_name = unit$source_display_name,
    input_feature_count = as.integer(nrow(expr)),
    mapped_feature_count = as.integer(sum(mapping_status %in% c("concordant", "reference_mapped"))),
    unmapped_feature_count = as.integer(sum(mapping_status %in% c("unmapped", "missing_snapshot"))),
    mapping_statuses = paste(names(mapping_table), as.integer(mapping_table), sep = "=", collapse = "|"),
    gene_key_digest = digest_object(sort(as.character(ann$gene_key[!is.na(ann$gene_key)]))),
    pre_collapse_row_count = as.integer(nrow(expr)),
    post_collapse_row_count = if (!is.null(gene_expr)) as.integer(nrow(gene_expr)) else NA_integer_,
    collapse_status = if (is.null(gene_expr)) "NOT_GENERATED" else "GENERATED",
    matrix_digest = digest_matrix_values(expr),
    gene_matrix_digest = if (!is.null(gene_expr)) digest_matrix_values(gene_expr) else NA_character_,
    source_path = unit$selected_source_paths,
    source_name = unit$source_name
  )
}

fixture_specs <- list()
fixture_specs[["PUI-F01"]] <- list(
  gse_id = "GSE900101",
  units = list(
    list(name = "H1", gsms = c("GSM9001011", "GSM9001012"), platform = "GPL100001", organism = "Homo sapiens", taxid = "9606", experiment = "reference A", file = "human_a_TPM.tsv"),
    list(name = "H2", gsms = c("GSM9001013", "GSM9001014"), platform = "GPL100002", organism = "Homo sapiens", taxid = "9606", experiment = "reference B", file = "human_b_TPM.tsv")
  )
)
fixture_specs[["PUI-F02"]] <- list(
  gse_id = "GSE900102",
  units = list(
    list(name = "H", gsms = c("GSM9001021", "GSM9001022"), platform = "GPL100003", organism = "Homo sapiens", taxid = "9606", experiment = "human reference", file = "human_mix_TPM.tsv"),
    list(name = "M", gsms = c("GSM9001023", "GSM9001024"), platform = "GPL100004", organism = "Mus musculus", taxid = "10090", experiment = "mouse reference", file = "mouse_mix_TPM.tsv")
  )
)
fixture_specs[["PUI-F03"]] <- list(
  gse_id = "GSE900101",
  units = list(
    list(name = "H1", gsms = c("GSM9001011", "GSM9001012"), platform = "GPL100001", organism = "Homo sapiens", taxid = "9606", experiment = "reference A", file = "human_a_TPM.tsv"),
    list(name = "H2", gsms = c("GSM9001013", "GSM9001014"), platform = "GPL100002", organism = "Homo sapiens", taxid = "9606", experiment = "reference B", file = "human_b_TPM.tsv")
  )
)
fixture_specs[["PUI-F04"]] <- list(
  gse_id = "GSE900103",
  units = list(
    list(name = "U1", gsms = c("GSM9001031", "GSM9001032"), platform = "GPL100011", organism = "Homo sapiens", taxid = "9606", experiment = "reference 1", file = "human_d_TPM.tsv"),
    list(name = "U2", gsms = c("GSM9001033", "GSM9001034"), platform = "GPL100012", organism = "Homo sapiens", taxid = "9606", experiment = "reference 2", file = "human_e_TPM.tsv"),
    list(name = "U3", gsms = c("GSM9001035", "GSM9001036"), platform = "GPL100013", organism = "Homo sapiens", taxid = "9606", experiment = "reference 3", file = "human_c_TPM.tsv")
  )
)
fixture_specs[["PUI-F05A"]] <- list(
  gse_id = "GSE900104",
  units = list(
    list(name = "safe_human", gsms = c("GSM9001041", "GSM9001042"), platform = "GPL100006", organism = "Homo sapiens", taxid = "9606", experiment = "safe human reference", file = "human_safe_TPM.tsv"),
    list(name = "unsafe_rat", gsms = c("GSM9001043", "GSM9001044"), platform = "GPL100007", organism = "Rattus norvegicus", taxid = "10116", experiment = "unsupported organism", file = "rat_TPM.tsv")
  )
)
fixture_specs[["PUI-F05B"]] <- list(
  gse_id = "GSE900105",
  units = list(
    list(name = "safe_human", gsms = c("GSM9001051", "GSM9001052"), platform = "GPL100008", organism = "Homo sapiens", taxid = "9606", experiment = "safe human reference", file = "human_safe_b_TPM.tsv"),
    list(name = "unknown_organism", gsms = c("GSM9001053", "GSM9001054"), platform = "GPL100009", organism = "Unknown organism", experiment = "identity unknown", file = "unknown_TPM.tsv")
  )
)

run_fixture <- function(spec, payload_order = NULL, annotation_first_name = NULL) {
  gse_id <- spec$gse_id
  unit_specs <- spec$units
  if (is.null(payload_order)) payload_order <- seq_along(unit_specs)
  unit_specs <- unit_specs[payload_order]
  all_gsms <- unlist(lapply(unit_specs, `[[`, "gsms"), use.names = FALSE)
  all_metadata <- do.call(rbind, lapply(unit_specs, function(us) {
    make_metadata(us$gsms, us$platform, us$organism, us$experiment)
  }))
  rownames(all_metadata) <- NULL
  auth <- build_authoritative_units(api, gse_id, all_gsms, all_metadata)
  scientific_units <- auth$bundle$units
  if (length(scientific_units) != length(unit_specs)) {
    stop("Unexpected scientific unit count for ", gse_id)
  }

  # Reorder scientific units to the requested payload order by matching GSM sets.
  payload_roster_signatures <- vapply(unit_specs, function(us) {
    paste(sort(us$gsms), collapse = "\n")
  }, character(1))
  sci_roster_signatures <- vapply(scientific_units, function(u) {
    paste(sort(u$gsm_roster), collapse = "\n")
  }, character(1))
  sci_order <- match(payload_roster_signatures, sci_roster_signatures)
  if (anyNA(sci_order) || anyDuplicated(sci_order)) stop("Scientific unit roster mismatch.")
  scientific_units <- scientific_units[sci_order]

  all_metadata <- do.call(rbind, lapply(unit_specs, function(us) {
    make_metadata(us$gsms, us$platform, us$organism, us$experiment)
  }))
  rownames(all_metadata) <- NULL
  global_mapping <- global_mapping_fact_for_units(api, gse_id, all_metadata, all_gsms, length(unit_specs))

  payloads <- lapply(seq_along(unit_specs), function(i) {
    us <- unit_specs[[i]]
    sci_unit <- scientific_units[[i]]
    unit_metadata <- all_metadata[match(sci_unit$gsm_roster, all_metadata$geo_accession), , drop = FALSE]
    candidate_path <- file.path(fixture_root, us$file)
    if (!file.exists(candidate_path)) stop("Missing fixture: ", candidate_path)
    result <- validate_candidate_for_unit(
      api, candidate_path, unit_metadata, sci_unit$unit_id
    )
    if (!isTRUE(result$valid)) {
      stop("Candidate validation failed for ", us$name, ": ", result$report$reason[[1L]])
    }
    payload <- make_payload(
      api, sci_unit, unit_metadata, result, candidate_path,
      global_mapping, us$file
    )
    payload$unit_ordinal <- as.integer(i)
    payload
  })

  first_name <- if (is.null(annotation_first_name)) unit_specs[[1L]]$name else annotation_first_name
  first_index <- match(first_name, vapply(unit_specs, `[[`, character(1), "name"))
  if (is.na(first_index)) stop("Unknown annotation-first unit: ", first_name)
  first_metadata <- all_metadata[
    match(unit_specs[[first_index]]$gsms, all_metadata$geo_accession), , drop = FALSE
  ]
  annotation_state <- prepare_annotation_state(
    api, payloads[[first_index]]$result, first_metadata, reference_root
  )
  loop_result <- run_loop(api, gse_id, payloads, annotation_state)
  facts <- lapply(loop_result$resolved_units, function(unit) unit_fact_bundle(api, unit))
  names(facts) <- vapply(facts, `[[`, character(1), "unit_id")
  list(
    gse_id = gse_id,
    unit_names = vapply(unit_specs, `[[`, character(1), "name"),
    first_annotation_unit = first_name,
    annotation_state = annotation_state,
    annotation_snapshot_sha256 = if (
      identical(annotation_state$annotation_snapshot_status, "available") &&
      is.list(annotation_state$annotation_snapshot$manifest)
    ) {
      annotation_state$annotation_snapshot$manifest$file_sha256
    } else {
      NA_character_
    },
    facts = facts,
    loop_result = loop_result,
    scientific_units = scientific_units,
    population = auth$population,
    bundle = auth$bundle,
    all_metadata = all_metadata,
    global_mapping = global_mapping
  )
}

terminal_projection_for <- function(api, run) {
  units <- run$loop_result$resolved_units
  roster <- run$population$in_scope_roster
  if (!all(vapply(units, function(unit) isTRUE(unit$safe), logical(1)))) {
    stage1_terminal <- list(
      terminal_status = "STOPPED_FOR_REVIEW",
      exit_code = 3L,
      reason_codes = "EXPRESSION_UNIT_SPECIES_UNRESOLVED",
      success_marker = FALSE
    )
    projection <- list(
      terminal_status = "STOPPED_FOR_REVIEW",
      action_required_code = "MANUAL_SCIENTIFIC_REVIEW",
      publication_decision = "SUPPRESSED",
      overall_qc_status = "REVIEW_REQUIRED",
      compatibility_projections = list(
        stage1_terminal = stage1_terminal,
        run_manifest_terminal = data.frame(
          run_status = "STOPPED_FOR_REVIEW",
          overall_qc_status = "REVIEW_REQUIRED",
          action_required_code = "MANUAL_SCIENTIFIC_REVIEW",
          failure_stage = "SCIENTIFIC_REVIEW",
          failure_reason_code = "EXPRESSION_UNIT_SPECIES_UNRESOLVED",
          stringsAsFactors = FALSE
        )
      )
    )
    return(list(
      multi_facts = NULL, qc = NULL, session = NULL,
      projection = projection
    ))
  }
  multi_facts <- api$project_multi_unit_machine_facts(units, roster)
  qc <- api$build_success_qc_summary(
    accession = run$gse_id,
    technology = multi_facts$technology,
    selected_source_type = multi_facts$selected_source_type,
    expression_scale = multi_facts$expression_scale,
    sample_count = multi_facts$sample_count,
    annotation_reference_status = multi_facts$annotation_reference_status,
    gene_level_status = multi_facts$gene_level_status,
    feature_row_count = multi_facts$feature_row_count,
    gene_row_count = multi_facts$gene_row_count
  )
  project_dir <- file.path(evidence_root, paste0(run$gse_id, "_staging"))
  final_dir <- file.path(evidence_root, paste0(run$gse_id, "_final"))
  dir.create(project_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(final_dir, recursive = TRUE, showWarnings = FALSE)
  fc <- new.env(parent = emptyenv())
  fc$gse_id <- run$gse_id
  fc$run_id <- "characterization"
  fc$project_dir <- project_dir
  fc$final_project_dir <- final_dir
  fc$failed_dir <- file.path(evidence_root, paste0(run$gse_id, "_failed"))
  fc$preserve_failed_runs <- TRUE
  fc$replace_existing_project <- FALSE
  session <- api$start_owner_d_success_session(
    fc, qc, owner_a = NULL, owner_b = NULL, owner_c = NULL
  )
  list(
    multi_facts = multi_facts,
    qc = qc,
    session = session,
    projection = session$directive$terminal_projection
  )
}

publish_characterization_project <- function(api, run) {
  gse_id <- run$gse_id
  project_root <- file.path(evidence_root, paste0("published_", gse_id))
  dir.create(file.path(project_root, "00_source"), recursive = TRUE, showWarnings = FALSE)
  units <- run$loop_result$resolved_units
  source_files <- unique(vapply(units, function(u) {
    as.character(u$selected_source_paths)
  }, character(1)))
  copied <- file.copy(
    source_files, file.path(project_root, "00_source"),
    overwrite = TRUE, copy.mode = TRUE
  )
  if (any(!copied)) stop("Could not copy synthetic source fixtures.")
  copied_paths <- file.path(
    project_root, "00_source", basename(source_files)
  )
  units <- lapply(units, function(unit) {
    unit$selected_source_paths <- copied_paths[
      match(basename(unit$selected_source_paths), basename(source_files))
    ]
    unit
  })
  bundle <- run$bundle
  bundle$units <- run$scientific_units
  terminal <- terminal_projection_for(api, run)
  stage1_projection <- terminal$projection$
    compatibility_projections$stage1_terminal
  if (!identical(stage1_projection$terminal_status, "SUCCESS")) {
    retained_units <- lapply(units, function(unit) list(
      unit_id = unit$unit_id,
      unit_ordinal = unit$unit_ordinal,
      gsm_roster = unit$gsm_roster,
      route_id = unit$route_id,
      source_id = unit$source_id,
      unit_completeness = "RETAINED_NONFINAL"
    ))
    api$stage1_write_non_success_contract(
      project_root = project_root,
      gse_id = gse_id,
      run_id = "characterization",
      terminal_status = "STOPPED_FOR_REVIEW",
      exit_code = 3L,
      reason_codes = "EXPRESSION_UNIT_SPECIES_UNRESOLVED",
      script_sha256 = api$stage1_sha256_text("characterization-script"),
      retained_units = retained_units
    )
    unlink(file.path(project_root, "SUCCESS"), force = TRUE)
    return(list(
      project_root = project_root,
      terminal = terminal,
      stage1_projection = stage1_projection
    ))
  }
  organism <- if (identical(run$annotation_state$annotation_species, "human")) {
    "Homo sapiens"
  } else if (identical(run$annotation_state$annotation_species, "mouse")) {
    "Mus musculus"
  } else {
    "other"
  }
  taxid <- if (identical(run$annotation_state$annotation_species, "human")) {
    9606L
  } else if (identical(run$annotation_state$annotation_species, "mouse")) {
    10090L
  } else {
    0L
  }
  api$stage1_publish_multi_unit_contract(
    project_root = project_root,
    gse_id = gse_id,
    run_id = "characterization",
    script_sha256 = api$stage1_sha256_text("characterization-script"),
    population_facts = run$population,
    unit_bundle = bundle,
    units = units,
    sample_mapping = run$global_mapping$mapping,
    mapping_fact = run$global_mapping,
    organism = organism,
    taxid = as.integer(taxid),
    assay_class = "rnaseq",
    route_id = "PR-03",
    source_id = "validated_author_source",
    source_display_name = "Validated author expression source",
    selected_source_paths = copied_paths,
    scale = units[[1L]]$scale,
    feature_identity_type = "unit_specific",
    reference_identity = "unit_specific",
    annotation_level = "unit_specific",
    terminal_projection = stage1_projection,
    reference_snapshot_identity = run$annotation_snapshot_sha256
  )
  writeLines(
    paste0("status: SUCCESS\npipeline: ", api$PIPELINE_NAME,
           " v", api$PIPELINE_VERSION),
    file.path(project_root, "SUCCESS"),
    useBytes = TRUE
  )
  list(
    project_root = project_root,
    terminal = terminal,
    stage1_projection = stage1_projection
  )
}

format_facts <- function(facts) {
  fields <- c(
    "unit_id", "unit_ordinal", "gsm_roster", "platform_accession",
    "feature_identity_type", "reference_identity", "annotation_level",
    "annotation_reference_status", "annotation_reference_id",
    "annotation_reference_release", "gene_level_status", "scale_id",
    "scale_type", "source_id", "source_display_name",
    "input_feature_count", "mapped_feature_count", "unmapped_feature_count",
    "mapping_statuses", "gene_key_digest", "pre_collapse_row_count",
    "post_collapse_row_count", "collapse_status", "matrix_digest",
    "gene_matrix_digest", "source_name"
  )
  do.call(rbind, lapply(facts, function(f) {
    vals <- lapply(fields, function(field) {
      value <- f[[field]]
      if (is.null(value)) NA_character_ else paste(as.character(value), collapse = ";")
    })
    df <- as.data.frame(vals, stringsAsFactors = FALSE)
    colnames(df) <- fields
    df
  }))
}

cat("\n[PUI-F01] same-species distinct snapshot/platform/collapse\n")
f01 <- run_fixture(fixture_specs[["PUI-F01"]])
f01_facts <- format_facts(f01$facts)
print(f01_facts[, c("unit_id", "reference_identity", "annotation_reference_id", "gene_level_status", "post_collapse_row_count", "source_name")], row.names = FALSE)
write_tsv_evidence(f01_facts, "PUI-F01_facts.tsv")

cat("\n[PUI-F02] mixed human/mouse\n")
f02 <- run_fixture(fixture_specs[["PUI-F02"]])
f02_facts <- format_facts(f02$facts)
print(f02_facts[, c("unit_id", "reference_identity", "annotation_reference_id", "gene_level_status", "mapping_statuses", "source_name")], row.names = FALSE)
write_tsv_evidence(f02_facts, "PUI-F02_facts.tsv")

f02_rev <- run_fixture(
  fixture_specs[["PUI-F02"]], payload_order = c(2L, 1L),
  annotation_first_name = "M"
)
write_tsv_evidence(
  format_facts(f02_rev$facts), "PUI-F02_order_reversed_facts.tsv"
)
cat("PUI-F02 reversed first annotation unit:", f02_rev$first_annotation_unit, "\n")

cat("\n[PUI-F03] two-unit order invariance\n")
f03_ab <- run_fixture(fixture_specs[["PUI-F03"]], payload_order = c(1L, 2L))
f03_ba <- run_fixture(fixture_specs[["PUI-F03"]], payload_order = c(2L, 1L))
write_tsv_evidence(format_facts(f03_ab$facts), "PUI-F03_order_AB_facts.tsv")
write_tsv_evidence(format_facts(f03_ba$facts), "PUI-F03_order_BA_facts.tsv")
cat("AB first annotation unit:", f03_ab$first_annotation_unit, "\n")
cat("BA first annotation unit:", f03_ba$first_annotation_unit, "\n")

cat("\n[PUI-F04] three-unit cyclic orders\n")
f04_1 <- run_fixture(fixture_specs[["PUI-F04"]], payload_order = c(1L, 2L, 3L))
f04_2 <- run_fixture(fixture_specs[["PUI-F04"]], payload_order = c(2L, 3L, 1L))
f04_3 <- run_fixture(fixture_specs[["PUI-F04"]], payload_order = c(3L, 1L, 2L))
write_tsv_evidence(format_facts(f04_1$facts), "PUI-F04_order_123_facts.tsv")
write_tsv_evidence(format_facts(f04_2$facts), "PUI-F04_order_231_facts.tsv")
write_tsv_evidence(format_facts(f04_3$facts), "PUI-F04_order_312_facts.tsv")

cat("\n[PUI-F05A] safe human first, unsafe rat second\n")
f05a <- run_fixture(fixture_specs[["PUI-F05A"]], payload_order = c(1L, 2L), annotation_first_name = "safe_human")
f05a_facts <- format_facts(f05a$facts)
print(f05a_facts[, c("unit_id", "reference_identity", "annotation_reference_id", "annotation_reference_status", "gene_level_status", "mapping_statuses", "source_name")], row.names = FALSE)
write_tsv_evidence(f05a_facts, "PUI-F05A_facts.tsv")

f05a_rev <- run_fixture(
  fixture_specs[["PUI-F05A"]], payload_order = c(2L, 1L),
  annotation_first_name = "unsafe_rat"
)
write_tsv_evidence(
  format_facts(f05a_rev$facts), "PUI-F05A_order_reversed_facts.tsv"
)
cat("PUI-F05A reversed first annotation unit:", f05a_rev$first_annotation_unit, "\n")

cat("\n[PUI-F05B] safe human first, unknown organism second\n")
f05b <- run_fixture(fixture_specs[["PUI-F05B"]], payload_order = c(1L, 2L), annotation_first_name = "safe_human")
f05b_facts <- format_facts(f05b$facts)
print(f05b_facts[, c("unit_id", "reference_identity", "annotation_reference_id", "annotation_reference_status", "gene_level_status", "mapping_statuses", "source_name")], row.names = FALSE)
write_tsv_evidence(f05b_facts, "PUI-F05B_facts.tsv")

terminal_evidence <- function(run) {
  term <- terminal_projection_for(api, run)
  projection <- term$projection
  data.frame(
    gse_id = run$gse_id,
    terminal_status = projection$terminal_status,
    action_required_code = projection$action_required_code,
    publication_decision = projection$publication_decision,
    success_marker = projection$compatibility_projections$stage1_terminal$success_marker,
    overall_qc_status = projection$overall_qc_status,
    annotation_species_used = run$annotation_state$annotation_species,
    snapshot_status_used = run$annotation_state$annotation_snapshot_status,
    stringsAsFactors = FALSE
  )
}

for (run in list(f02, f05a, f05b)) {
  term <- terminal_evidence(run)
  pub <- publish_characterization_project(api, run)
  write_tsv_evidence(
    term, paste0("terminal_", run$gse_id, ".tsv")
  )
  cat(
    "\n[Terminal/publication] ", run$gse_id,
    " terminal_status=", term$terminal_status,
    "; success_marker=", term$success_marker,
    "; publication=", term$publication_decision,
    "; species_used=", term$annotation_species_used,
    "; snapshot_used=", term$snapshot_status_used,
    "; project_root=", pub$project_root,
    "\n", sep = ""
  )
}

assert_gate <- function(value, message) {
  if (!isTRUE(value)) stop(message, call. = FALSE)
}

assert_gate(
  all(vapply(f02$loop_result$resolved_units, function(unit) {
    identical(unit$gene_level_status, "GENERATED") &&
      identical(unit$annotation_reference_status, "AVAILABLE")
  }, logical(1))),
  "PUI-RP02 expected human and mouse units to be independently generated."
)
assert_gate(
  length(unique(vapply(
    f02$loop_result$resolved_units,
    function(unit) unit$reference_snapshot_identity,
    character(1)
  ))) == 2L,
  "PUI-RP02 expected distinct human and mouse reference snapshot identities."
)
f02_rev_facts <- format_facts(f02_rev$facts)
f02_facts_aligned <- f02_facts[order(f02_facts$unit_id), , drop = FALSE]
f02_rev_facts_aligned <- f02_rev_facts[order(f02_rev_facts$unit_id), , drop = FALSE]
scientific_fields <- setdiff(
  names(f02_facts_aligned), c("unit_ordinal", "source_path")
)
assert_gate(
  identical(
    f02_facts_aligned[, scientific_fields, drop = FALSE],
    f02_rev_facts_aligned[, scientific_fields, drop = FALSE]
  ),
  "PUI-RP02 expected human/mouse facts to be invariant under unit order."
)
assert_gate(
  identical(
    f05a_facts$gene_level_status[[match(
      "human_safe_TPM.tsv", f05a_facts$source_name
    )]], "GENERATED"
  ),
  "PUI-RP04 expected the human unit to remain gene-level."
)
assert_gate(
  identical(
    f05a_facts$reference_identity[[match(
      "rat_TPM.tsv", f05a_facts$source_name
    )]], "source_feature_identity"
  ),
  "PUI-RP04 expected the rat unit to avoid borrowed reference identity."
)
assert_gate(
  identical(
    f05a_facts$annotation_reference_status[[match(
      "rat_TPM.tsv", f05a_facts$source_name
    )]], "NOT_APPLICABLE"
  ),
  "PUI-RP04 expected rat annotation status to be NOT_APPLICABLE."
)
assert_gate(
  identical(
    f05b_facts$gene_level_status[[match(
      "unknown_TPM.tsv", f05b_facts$source_name
    )]], "NOT_APPLICABLE"
  ),
  "PUI-RN01 expected unknown unit to avoid gene-level output."
)
assert_gate(
  !file.exists(file.path(
    publish_characterization_project(api, f05b)$project_root, "SUCCESS"
  )),
  "PUI-RN01 expected no physical success marker for unsafe unit."
)

cat("\nCharacterization evidence written to: ", evidence_root, "\n", sep = "")
