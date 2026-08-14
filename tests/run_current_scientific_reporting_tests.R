#!/usr/bin/env Rscript

# Long-term current-product scientific and human-reporting contracts.
# Synthetic fixtures only: no network, package installation, or real GEO run.
# Historical release identity and checkpoint implementation checks do not
# belong in this suite.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) != 1L) {
  stop("Could not resolve the current scientific test path.", call. = FALSE)
}
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root)
Sys.setenv(TZ = "UTC")
source("tests/lib/stage2_5_contract_helpers.R", local = TRUE)

CANDIDATE <- normalizePath("SOP_GEO_001_v0.9.0.R", mustWork = TRUE)
FIXTURE_ROOT <- file.path("tests", "fixtures", "annotation_reference")
HUMAN_FIXTURE <- file.path(
  FIXTURE_ROOT, "ensembl110_human_gene_crosswalk_fixture.tsv"
)
HUMAN_MANIFEST <- file.path(
  FIXTURE_ROOT, "ensembl110_human_gene_crosswalk_fixture.manifest.tsv"
)
MOUSE_FIXTURE <- file.path(
  FIXTURE_ROOT, "ensembl110_mouse_gene_crosswalk_fixture.tsv"
)
MOUSE_MANIFEST <- file.path(
  FIXTURE_ROOT, "ensembl110_mouse_gene_crosswalk_fixture.manifest.tsv"
)

FEATURE_ANNOTATION_COLUMNS <- c(
  "feature_row_id", "original_feature_id", "feature_id_namespace",
  "source_gene_symbol", "source_ensembl_gene_id", "source_entrez_gene_id",
  "source_description", "official_gene_symbol", "official_symbol_authority",
  "gene_symbol", "ensembl_gene_id", "entrez_gene_id", "description",
  "gene_key", "gene_key_namespace", "gene_key_value", "mapping_status",
  "symbol_status", "excel_date_like", "annotation_source",
  "annotation_reference_id", "annotation_conflict_detail"
)
GENE_ANNOTATION_COLUMNS <- c(
  "gene_key", "gene_key_namespace", "gene_key_value",
  "official_gene_symbol", "gene_symbol", "ensembl_gene_id",
  "entrez_gene_id", "description", "mapping_status",
  "annotation_reference_id", "n_source_features"
)
FIELD_PROVENANCE_COLUMNS <- c(
  "record_type", "record_id", "field_name", "field_value", "source_kind",
  "source_locator", "source_column_or_attribute", "reference_id",
  "transformation", "resolution_status"
)

tests_run <- 0L
tests_passed <- 0L

fail <- function(...) stop(paste0(..., collapse = ""), call. = FALSE)
expect_true <- function(value, message) {
  if (!isTRUE(value)) fail(message)
  invisible(TRUE)
}
expect_identical <- function(actual, expected, message) {
  if (!identical(actual, expected)) {
    fail(
      message,
      "\nExpected: ", paste(capture.output(str(expected)), collapse = " "),
      "\nActual: ", paste(capture.output(str(actual)), collapse = " ")
    )
  }
  invisible(TRUE)
}
expect_error <- function(fn, message) {
  error <- tryCatch({
    fn()
    NULL
  }, error = identity)
  if (!inherits(error, "error")) fail(message)
  invisible(error)
}
run_test <- function(description, fn) {
  tests_run <<- tests_run + 1L
  passed <- tryCatch({
    fn()
    TRUE
  }, error = function(e) {
    cat("[FAIL] ", description, ": ", conditionMessage(e), "\n", sep = "")
    FALSE
  })
  if (passed) {
    tests_passed <<- tests_passed + 1L
    cat("[PASS] ", description, "\n", sep = "")
  }
  invisible(passed)
}

read_tsv_character <- function(path) {
  utils::read.delim(
    path, stringsAsFactors = FALSE, check.names = FALSE, quote = "",
    comment.char = "", colClasses = "character", na.strings = character()
  )
}
manifest_value <- function(manifest, field) {
  index <- which(manifest$field == field)
  expect_identical(length(index), 1L, paste0("Manifest field is not unique: ", field))
  manifest$value[[index]]
}
sha256_path <- function(path) {
  backend <- if (nzchar(Sys.which("sha256sum"))) {
    "sha256sum"
  } else if (nzchar(Sys.which("shasum"))) {
    "shasum"
  } else {
    fail("Neither sha256sum nor shasum is available.")
  }
  args <- if (identical(backend, "sha256sum")) {
    shQuote(path)
  } else {
    c("-a", "256", shQuote(path))
  }
  output <- system2(
    backend, args, stdout = TRUE, stderr = TRUE
  )
  status <- attr(output, "status")
  if (!is.null(status) && status != 0L) fail(backend, " failed: ", path)
  if (length(output) != 1L) fail(backend, " returned non-canonical output: ", path)
  digest <- strsplit(output[[1L]], "[[:space:]]+")[[1L]][[1L]]
  if (!grepl("^[0-9a-fA-F]{64}$", digest)) {
    fail(backend, " returned a non-canonical SHA-256 digest: ", path)
  }
  tolower(digest)
}
snapshot_spec <- function(manifest, manifest_path = NULL) {
  if (is.null(manifest_path)) {
    manifest_path <- if (identical(
      manifest_value(manifest, "species"), "human"
    )) HUMAN_MANIFEST else MOUSE_MANIFEST
  }
  list(
    snapshot_id = manifest_value(manifest, "snapshot_id"),
    schema_version = manifest_value(manifest, "schema_version"),
    archive_host = manifest_value(manifest, "archive_host"),
    ensembl_release = manifest_value(manifest, "ensembl_release"),
    species = manifest_value(manifest, "species"),
    dataset = manifest_value(manifest, "dataset"),
    official_symbol_attribute =
      manifest_value(manifest, "official_symbol_attribute"),
    expected_row_count = as.integer(manifest_value(manifest, "row_count")),
    expected_snapshot_sha256 = manifest_value(manifest, "file_sha256"),
    expected_manifest_sha256 = sha256_path(manifest_path)
  )
}

# Source the current candidate in isolation, then extract only current
# scientific/reporting helpers from main(). This is not a production API.
source_root <- tempfile("sop_geo_current_science_source_")
dir.create(source_root)
on.exit(unlink(source_root, recursive = TRUE, force = TRUE), add = TRUE)
source_previous <- setwd(source_root)
api <- new.env(parent = globalenv())
source_messages <- character()
source_output <- capture.output(
  source_messages <- capture.output(
    sys.source(CANDIDATE, envir = api), type = "message"
  ),
  type = "output"
)
setwd(source_previous)

main_expressions <- as.list(body(api$main))[-1L]
science <- new.env(parent = environment(api$main))
extract_local <- function(name) {
  if (exists(name, envir = api, inherits = FALSE)) {
    assign(name, get(name, envir = api, inherits = FALSE), envir = science)
    return(invisible(NULL))
  }
  hits <- Filter(
    function(expr) {
      is.call(expr) && identical(expr[[1L]], as.name("<-")) &&
        identical(as.character(expr[[2L]]), name)
    },
    main_expressions
  )
  if (length(hits) != 1L) {
    fail("Expected one current main-local helper ", name, "; found ", length(hits), ".")
  }
  eval(hits[[1L]], envir = science)
}
for (name in c(
  "%||%", "write_tsv", "normalize_name", "find_column", "safe_character",
  "is_geo_expression_object", "geo_platform_id",
  "strip_ensembl_version", "is_ensembl_gene", "is_valid_entrez_id",
  "unique_scalar", "get_url_query_parameter",
  "audit_ncbi_rnaseq_links",
  "derive_validated_gsm_mapping_fact", "derive_matrix_integrity_fact",
  "validate_matrix_integrity_fact", "geo_object_metadata_entries",
  "extract_geo_payload",
  "classify_geo_object_assay_eligibility", "classify_study",
  "choose_geo_object", "build_series_matrix_screening_source_decisions",
  "log2_metadata_pattern",
  "extract_complete_log2_description_consensus",
  "quantile_normalization_pattern",
  "rank_supplementary_files", "bind_supplementary_candidate_evidence",
  "metadata_identity_field_columns", "audit_metadata_field_bijections",
  "project_metadata_title_prefix",
  "audit_metadata_title_prefix_bijection",
  "build_sample_mapping", "validate_sample_bijection",
  "sanitize_output_sample_label", "build_output_sample_labels",
  "read_tabular_file", "identify_expression_columns",
  "parse_expression_table", "assemble_expression_scale_evidence_bundle",
  "derive_expression_scale_fact", "validate_expression_scale_fact",
  "validate_supplementary_candidate",
  "annotation_reference_spec", "validate_annotation_snapshot_manifest",
  "build_annotation_reference_index", "load_annotation_snapshot",
  "inspect_annotation_reference_installation", "ensure_annotation_snapshot",
  "is_excel_date_like_symbol", "classify_feature_id_namespace",
  "parse_affymetrix_gene_assignment", "standardize_annotation",
  "complete_selected_annotation_provenance",
  "resolve_annotation_fixed_reference", "choose_gene_key",
  "collapse_expression", "validate_expression_output",
  "write_feature_expression", "write_gene_expression",
  "build_methods_draft", "reporting_scalar_text",
  "reporting_nonnegative_count", "format_reporting_count",
  "human_readable_technology", "human_readable_expression_scale",
  "human_readable_selected_source", "build_review_notes",
  "build_run_summary", "build_primary_output_list",
  "build_detailed_records", "scope_and_limitations_report_lines",
  "write_scope_and_limitations_report", "build_applicable_limitations",
  "build_stage4_information_view_model", "render_stage4_readme",
  "project_route_source_decisions"
)) {
  extract_local(name)
}
science$MICROARRAY_GENE_COLLAPSE <- "max_mean"
science$ANNOTATION_REFERENCE_ID <- "ensembl-r110-gene-crosswalk-v1"
science$run_id <- "synthetic_scientific_reference_install"
science$log_message <- function(...) invisible(NULL)

production_classify_study <- science$classify_study

science$classify_expression_scale <- function(
    expr, context_text = "", authoritative_text = "",
    source_type = "", technology = "unknown",
    candidate_specific_authoritative = FALSE,
    sample_description_evidence = NULL,
    gsm_value_evidence = NULL) {
  integrity <- stage2_5_test_integrity_bundle(
    science, expr, "TEST-scientific-scale-owner"
  )
  evidence <- science$assemble_expression_scale_evidence_bundle(
    scope_id = "TEST:scientific-scale-owner",
    source_type = source_type,
    source_identity = integrity$integrity_fact$source_identity,
    technology = technology,
    context_text = context_text,
    authoritative_text = authoritative_text,
    candidate_specific_authoritative = candidate_specific_authoritative,
    sample_description_evidence = sample_description_evidence,
    gsm_value_evidence = gsm_value_evidence
  )
  science$derive_expression_scale_fact(integrity$integrity_fact, evidence)
}

science$assess_quantile_linear_microarray <- function(
    expr, authoritative_text = "", gsm_value_consensus = "",
    source_type = "", technology = "unknown") {
  fact <- science$classify_expression_scale(
    expr,
    authoritative_text = authoritative_text,
    source_type = source_type,
    technology = technology,
    gsm_value_evidence = list(
      status = "complete_consensus",
      complete_consensus = TRUE,
      consensus = gsm_value_consensus,
      n_expected = 1L,
      n_confirmed = 1L
    )
  )
  list(
    eligible = identical(fact$status, "eligible"),
    status = fact$status,
    explicit_log = grepl(
      "log[[:space:]_-]*(base[[:space:]_-]*)?2|log[[:space:]_-]*transform",
      paste(authoritative_text, gsm_value_consensus), ignore.case = TRUE
    )
  )
}

science$classify_study <- function(
    expression_object = NULL, supplementary_names = character(),
    ncbi_counts_available = FALSE, integrity_fact = NULL,
    validated_mapping_fact = NULL) {
  if (is.null(expression_object) ||
      (!is.null(integrity_fact) && !is.null(validated_mapping_fact))) {
    return(production_classify_study(
      expression_object, supplementary_names, ncbi_counts_available,
      integrity_fact, validated_mapping_fact
    ))
  }
  payload <- science$extract_geo_payload(expression_object)
  mapping_metadata <- if (
    is.data.frame(payload$metadata) &&
    "geo_accession" %in% colnames(payload$metadata)
  ) payload$metadata else NULL
  bundle <- stage2_5_test_integrity_bundle(
    science, payload$expr, "TEST-scientific-technology", mapping_metadata
  )
  object <- expression_object
  object$payload$expr <- bundle$matrix
  production_classify_study(
    object, supplementary_names, ncbi_counts_available,
    bundle$integrity_fact, bundle$mapping_fact
  )
}

human_manifest <- read_tsv_character(HUMAN_MANIFEST)
mouse_manifest <- read_tsv_character(MOUSE_MANIFEST)
load_human <- function() {
  science$load_annotation_snapshot(
    HUMAN_FIXTURE, HUMAN_MANIFEST, snapshot_spec(human_manifest)
  )
}
load_mouse <- function() {
  science$load_annotation_snapshot(
    MOUSE_FIXTURE, MOUSE_MANIFEST, snapshot_spec(mouse_manifest)
  )
}
standardize_source <- function(
    source, technology = "rnaseq",
    selected_source = "validated_supplementary_table") {
  science$standardize_annotation(
    source, rownames(source), technology, selected_source, "GPL_included"
  )
}
resolve_source <- function(
    standardized, snapshot, technology = "rnaseq", species = "human") {
  science$resolve_annotation_fixed_reference(
    standardized$annotation, standardized$provenance,
    snapshot, technology, species
  )
}

make_fixture_reference_bundle <- function() {
  source_root <- tempfile("scientific_reference_bundle_")
  dir.create(source_root)
  canonical <- api$ANNOTATION_REFERENCE_CANONICAL_FILES
  sources <- c(HUMAN_FIXTURE, HUMAN_MANIFEST, MOUSE_FIXTURE, MOUSE_MANIFEST)
  copied <- file.copy(sources, file.path(source_root, canonical))
  expect_true(all(copied), "Could not construct the synthetic reference bundle.")
  bundle_path <- tempfile(
    "scientific_reference_bundle_", fileext = ".tar.gz"
  )
  previous <- setwd(source_root)
  on.exit(setwd(previous), add = TRUE)
  utils::tar(
    bundle_path, files = canonical, compression = "gzip", tar = "tar"
  )
  list(root = source_root, bundle = bundle_path)
}

fixture_install_spec <- function(species, reference_root) {
  human <- snapshot_spec(human_manifest, HUMAN_MANIFEST)
  mouse <- snapshot_spec(mouse_manifest, MOUSE_MANIFEST)
  bundle_specs <- list(human = human, mouse = mouse)
  selected <- bundle_specs[[species]]
  stem <- paste0("ensembl110_", species, "_gene_crosswalk")
  c(selected, list(
    reference_id = science$ANNOTATION_REFERENCE_ID,
    archive_host = manifest_value(
      if (identical(species, "human")) human_manifest else mouse_manifest,
      "archive_host"
    ),
    snapshot_path = file.path(reference_root, paste0(stem, ".tsv")),
    manifest_path = file.path(
      reference_root, paste0(stem, ".manifest.tsv")
    ),
    bundle_specs = bundle_specs,
    canonical_sha256 = stats::setNames(
      c(
        sha256_path(HUMAN_FIXTURE), sha256_path(HUMAN_MANIFEST),
        sha256_path(MOUSE_FIXTURE), sha256_path(MOUSE_MANIFEST)
      ),
      api$ANNOTATION_REFERENCE_CANONICAL_FILES
    )
  ))
}

run_test(
  "fixed human/mouse snapshots validate manifest identity, checksum and schema",
  function() {
    human <- load_human()
    mouse <- load_mouse()
    expect_identical(human$status, "available", "Human snapshot is unavailable.")
    expect_identical(mouse$status, "available", "Mouse snapshot is unavailable.")
    expect_identical(nrow(human$data), 14L, "Human fixture row count changed.")
    expect_identical(nrow(mouse$data), 6L, "Mouse fixture row count changed.")
    expect_identical(
      human$manifest$file_sha256,
      manifest_value(human_manifest, "file_sha256"),
      "Human snapshot checksum identity changed."
    )
    expect_identical(
      mouse$manifest$file_sha256,
      manifest_value(mouse_manifest, "file_sha256"),
      "Mouse snapshot checksum identity changed."
    )
    expect_identical(
      human$spec$ensembl_release, "110",
      "Human snapshot release changed."
    )
    expect_identical(
      mouse$spec$ensembl_release, "110",
      "Mouse snapshot release changed."
    )
    expect_true(
      all(c(
        "ensembl_gene_id", "entrez_gene_id", "official_gene_symbol"
      ) %in% names(human$index)),
      "Human keyed lookup index is incomplete."
    )
    expect_true(
      all(human$data$official_symbol_authority == "HGNC") &&
        all(mouse$data$official_symbol_authority == "MGI"),
      "HGNC/MGI authority identity changed."
    )

    altered <- tempfile("corrupt_snapshot_", fileext = ".tsv")
    file.copy(HUMAN_FIXTURE, altered)
    on.exit(unlink(altered, force = TRUE), add = TRUE)
    write("corrupt", altered, append = TRUE)
    expect_error(
      function() science$load_annotation_snapshot(
        altered, HUMAN_MANIFEST, snapshot_spec(human_manifest)
      ),
      "Corrupt annotation snapshot was accepted."
    )
  }
)

run_test(
  "missing human/mouse references install while unknown and failed download stop safely",
  function() {
    fixture <- make_fixture_reference_bundle()
    on.exit(unlink(
      c(fixture$root, fixture$bundle), recursive = TRUE, force = TRUE
    ), add = TRUE)
    bundle_sha <- sha256_path(fixture$bundle)
    install_bundle <- function(url, destination, ...) {
      dir.create(dirname(destination), recursive = TRUE, showWarnings = FALSE)
      if (!file.copy(fixture$bundle, destination)) {
        fail("Synthetic approved reference bundle was not copied.")
      }
      destination
    }

    installed <- list()
    for (species in c("human", "mouse")) {
      parent <- tempfile(paste0("scientific_", species, "_reference_"))
      reference_root <- file.path(parent, "annotation")
      on.exit(unlink(parent, recursive = TRUE, force = TRUE), add = TRUE)
      spec <- fixture_install_spec(species, reference_root)
      installed[[species]] <- science$ensure_annotation_snapshot(
        required_spec = spec,
        reference_root = reference_root,
        bundle_sha256 = bundle_sha,
        downloader = install_bundle
      )
      expect_identical(
        installed[[species]]$status, "available",
        paste0("Missing ", species, " reference did not install.")
      )
    }

    human_source <- data.frame(
      original_feature_id = "ENSG00000141510",
      gene_symbol = "TP53",
      ensembl_gene_id = "ENSG00000141510",
      row.names = "human_tp53", stringsAsFactors = FALSE
    )
    human_resolved <- resolve_source(
      standardize_source(human_source), installed$human,
      species = "human"
    )
    expect_identical(
      human_resolved$annotation$gene_key,
      "ensembl_gene:ENSG00000141510",
      "Installed human reference did not produce a stable gene key."
    )

    mouse_source <- data.frame(
      original_feature_id = "ENSMUSG00000059552",
      gene_symbol = "Trp53",
      ensembl_gene_id = "ENSMUSG00000059552",
      row.names = "mouse_trp53", stringsAsFactors = FALSE
    )
    mouse_resolved <- resolve_source(
      standardize_source(mouse_source), installed$mouse,
      species = "mouse"
    )
    expect_identical(
      mouse_resolved$annotation$gene_key,
      "ensembl_gene:ENSMUSG00000059552",
      "Installed mouse reference did not produce a stable gene key."
    )
    notes <- science$build_review_notes(
      technology = "rnaseq", gene_level_generated = TRUE,
      gene_level_features_excluded = 0L,
      annotation_conflict_count = 0L,
      annotation_ambiguous_count = 0L,
      annotation_unmapped_count = 0L,
      gene_level_duplicate_groups = 0L,
      approved_annotation_reference_missing = FALSE
    )
    expect_true(
      !any(grepl("not available", notes$notes, fixed = TRUE)),
      "Available installed reference produced a missing-reference note."
    )

    downloader_calls <- 0L
    unknown_spec <- science$annotation_reference_spec(
      "unknown", tempfile("unknown_reference_")
    )
    if (!is.null(unknown_spec)) {
      downloader_calls <- downloader_calls + 1L
    }
    expect_identical(
      unknown_spec, NULL,
      "Unknown species unexpectedly received an annotation specification."
    )
    expect_identical(
      downloader_calls, 0L,
      "Unknown species reached the annotation downloader."
    )
    status_assignment <- Filter(
      function(expr) {
        is.call(expr) && identical(expr[[1L]], as.name("<-")) &&
          identical(
            as.character(expr[[2L]]), "annotation_machine_status"
          )
      },
      main_expressions
    )
    expect_identical(
      length(status_assignment), 1L,
      "Could not locate the final annotation machine-status assignment."
    )
    status_environment <- new.env(parent = science)
    status_environment$annotation_snapshot_status <- "missing"
    status_environment$annotation_snapshot_spec <- NULL
    eval(status_assignment[[1L]], envir = status_environment)
    expect_identical(
      status_environment$annotation_machine_status, "NOT_APPLICABLE",
      "Unknown species no longer retains NOT_APPLICABLE annotation status."
    )

    failed_parent <- tempfile("scientific_failed_reference_")
    failed_root <- file.path(failed_parent, "annotation")
    on.exit(unlink(failed_parent, recursive = TRUE, force = TRUE), add = TRUE)
    external_failure <- structure(
      list(message = "Synthetic external annotation access failure.", call = NULL),
      class = c("sop_geo_external_access_failure", "error", "condition")
    )
    error <- expect_error(
      function() science$ensure_annotation_snapshot(
        required_spec = fixture_install_spec("human", failed_root),
        reference_root = failed_root,
        bundle_sha256 = bundle_sha,
        downloader = function(...) stop(external_failure)
      ),
      "Failed annotation download degraded to a feature-only result."
    )
    expect_true(
      inherits(error, "sop_geo_external_access_failure"),
      "Annotation download failure lost its external-access class."
    )
    expect_true(
      !dir.exists(failed_root),
      "Failed annotation download published a reference root."
    )
  }
)

run_test(
  "source annotation is preserved and positional matching is prohibited",
  function() {
    source <- data.frame(
      original_feature_id = c("ENSG00000141510.7", "custom_feature"),
      gene_symbol = c("P53", "CUSTOM"),
      ensembl_gene_id = c("ENSG00000141510.7", NA_character_),
      gene_id = c("ENSG00000141510", "not_entrez"),
      description = c("source TP53 alias", "source custom"),
      stringsAsFactors = FALSE,
      row.names = c("f1", "f2")
    )
    standardized <- standardize_source(source)
    expect_identical(
      colnames(standardized$annotation), FEATURE_ANNOTATION_COLUMNS,
      "Feature annotation schema changed."
    )
    expect_identical(
      standardized$annotation$source_gene_symbol, c("P53", "CUSTOM"),
      "Source symbols were not preserved."
    )
    expect_identical(
      standardized$annotation$source_ensembl_gene_id,
      c("ENSG00000141510.7", NA_character_),
      "Source Ensembl evidence was not preserved."
    )
    expect_true(
      all(is.na(standardized$annotation$source_entrez_gene_id)),
      "Generic nonnumeric gene_id entered the Entrez field."
    )
    expect_identical(
      colnames(standardized$provenance), FIELD_PROVENANCE_COLUMNS,
      "Field provenance schema changed."
    )
    unmatched <- data.frame(
      gene_symbol = c("WRONG1", "WRONG2"),
      row.names = c("elsewhere1", "elsewhere2"),
      stringsAsFactors = FALSE
    )
    expect_error(
      function() science$standardize_annotation(
        unmatched, c("f1", "f2"), "rnaseq", "series_matrix", "GPL_included"
      ),
      "Equal-length unmatched annotation was accepted positionally."
    )
  }
)

run_test(
  "fixed-reference lookup resolves Ensembl, Entrez, aliases and Excel-date symbols",
  function() {
    source <- data.frame(
      original_feature_id = c(
        "ENSG00000141510", "ENSG00000146648", "ENSG90000000006"
      ),
      gene_symbol = c("TP53", "ERBB", "1-Mar"),
      ensembl_gene_id = c(
        "ENSG00000141510", "ENSG00000146648", "ENSG90000000006"
      ),
      stringsAsFactors = FALSE,
      row.names = c("tp53", "alias", "excel_date")
    )
    resolved <- resolve_source(standardize_source(source), load_human())
    expect_identical(
      resolved$annotation$gene_key,
      c(
        "ensembl_gene:ENSG00000141510",
        "ensembl_gene:ENSG00000146648",
        "ensembl_gene:ENSG90000000006"
      ),
      "Stable Ensembl keys changed."
    )
    expect_identical(
      resolved$annotation$official_gene_symbol,
      c("TP53", "EGFR", "SYNDATEMAR1"),
      "Official-symbol resolution changed."
    )
    expect_identical(
      resolved$annotation$excel_date_like, c(FALSE, FALSE, TRUE),
      "Excel-date-like symbol flags changed."
    )
    expect_identical(
      resolved$annotation$symbol_status,
      c(
        "source_equals_official", "source_differs_from_official",
        "suspected_excel_date"
      ),
      "Alias/Excel symbol statuses changed."
    )

    entrez_only <- data.frame(
      original_feature_id = "custom_entrez", entrez_gene_id = "990001",
      row.names = "entrez_only", stringsAsFactors = FALSE
    )
    mouse <- load_mouse()
    row <- which(mouse$data$fixture_case == "unique_entrez_lookup")
    mouse$data$ensembl_gene_id[row] <- NA_character_
    mouse$index <- science$build_annotation_reference_index(mouse$data)
    fallback <- resolve_source(
      standardize_source(entrez_only), mouse, species = "mouse"
    )
    expect_identical(
      fallback$annotation$gene_key, "entrez_gene:990001",
      "Unique Entrez fallback key changed."
    )
  }
)

run_test(
  "ambiguous/conflicting/unmapped evidence, species guard and missing snapshot stay safe",
  function() {
    source <- data.frame(
      original_feature_id = c(
        "probe_amb", "ENSG90000000003", "conflict", "multi_source"
      ),
      gene_symbol = c("SYNAMB", "SYNMULTI", "SYNCONFA", NA_character_),
      ensembl_gene_id = c(
        NA_character_, "ENSG90000000003", "ENSG90000000004", NA_character_
      ),
      entrez_gene_id = c(
        NA_character_, NA_character_, "900006", "7157;675"
      ),
      stringsAsFactors = FALSE,
      row.names = c("ambiguous", "multi", "conflict", "delimited")
    )
    resolved <- resolve_source(
      standardize_source(source, "microarray"), load_human(), "microarray"
    )
    expect_identical(
      resolved$annotation$mapping_status,
      c("ambiguous", "ambiguous", "conflict", "ambiguous"),
      "Ambiguity/conflict status changed."
    )
    expect_true(
      all(is.na(resolved$annotation$gene_key)),
      "Unsafe evidence produced a stable key."
    )
    expect_identical(
      resolved$annotation$source_entrez_gene_id[[4L]], "7157;675",
      "Delimited source evidence was not preserved."
    )

    mouse_source <- data.frame(
      original_feature_id = c("probe_gapdh", "ENSG00000141510"),
      gene_symbol = c("Gapdh", "TP53"),
      ensembl_gene_id = c(NA_character_, "ENSG00000141510"),
      row.names = c("mouse", "human"), stringsAsFactors = FALSE
    )
    mouse_resolved <- resolve_source(
      standardize_source(mouse_source, "microarray"),
      load_mouse(), "microarray", "mouse"
    )
    expect_identical(
      mouse_resolved$annotation$mapping_status,
      c("reference_mapped", "conflict"),
      "Mouse species guard changed."
    )

    standardized <- standardize_source(data.frame(
      original_feature_id = "ENSG00000141510",
      gene_symbol = "TP53", ensembl_gene_id = "ENSG00000141510",
      row.names = "missing", stringsAsFactors = FALSE
    ))
    missing <- resolve_source(
      standardized,
      list(
        status = "missing", data = NULL, manifest = NULL,
        spec = snapshot_spec(human_manifest)
      )
    )
    expect_identical(
      missing$annotation$mapping_status, "missing_snapshot",
      "Missing snapshot status changed."
    )
    expect_identical(
      missing$annotation$source_gene_symbol, "TP53",
      "Missing snapshot changed source annotation."
    )
    expect_true(
      is.na(missing$annotation$gene_key),
      "Missing snapshot produced a stable key."
    )
  }
)

make_resolved_duplicates <- function() {
  source <- data.frame(
    original_feature_id = c(
      "ENSG90000000006", "ENSG90000000007",
      "ENSG00000146648", "ENSG00000146648"
    ),
    gene_symbol = c("1-Mar", "1-Mar", "EGFR", "ERBB"),
    ensembl_gene_id = c(
      "ENSG90000000006", "ENSG90000000007",
      "ENSG00000146648", "ENSG00000146648"
    ),
    row.names = c("date_a", "date_b", "alias_a", "alias_b"),
    stringsAsFactors = FALSE
  )
  resolve_source(standardize_source(source), load_human())
}

run_test(
  "stable_gene_key_v1 collapse applies raw-count sum and abundance mean with provenance",
  function() {
    resolved <- make_resolved_duplicates()
    expression <- rbind(
      date_a = c(s1 = 1, s2 = 2),
      date_b = c(s1 = 3, s2 = 4),
      alias_a = c(s1 = 5, s2 = 6),
      alias_b = c(s1 = 7, s2 = 8)
    )
    raw <- science$collapse_expression(
      expression, resolved$annotation, "rnaseq", "rnaseq_raw_counts", "gene",
      field_provenance = resolved$provenance
    )
    expect_identical(nrow(raw$expr), 3L, "Stable-key raw collapse group count changed.")
    expect_identical(
      unname(raw$expr["ensembl_gene:ENSG00000146648", ]), c(12, 14),
      "RNA-seq duplicate-gene raw counts were not summed."
    )
    expect_true(
      all(
        raw$contributors$contribution_role[
          raw$contributors$feature_row_id %in% c("alias_a", "alias_b")
        ] == "sum_contributor"
      ),
      "Raw-count contributor provenance changed."
    )
    estimated_expression <- expression + 0.25
    estimated <- science$collapse_expression(
      estimated_expression, resolved$annotation, "rnaseq",
      "rnaseq_estimated_counts", "gene",
      field_provenance = resolved$provenance
    )
    expect_identical(
      unname(estimated$expr["ensembl_gene:ENSG00000146648", ]),
      c(12.5, 14.5),
      "Fractional estimated counts were rounded or not summed."
    )
    abundance <- science$collapse_expression(
      expression, resolved$annotation, "rnaseq", "rnaseq_tpm", "gene",
      field_provenance = resolved$provenance
    )
    expect_identical(
      unname(abundance$expr["ensembl_gene:ENSG00000146648", ]), c(6, 7),
      "Duplicate RNA-seq abundance was not averaged."
    )
    expect_true(
      "duplicate_abundance_mean" %in% abundance$report$collapse_method,
      "Abundance mean method was not reported."
    )
    expect_identical(
      colnames(raw$annotation), GENE_ANNOTATION_COLUMNS,
      "Gene annotation identifier contract changed."
    )
    expect_true(
      raw$annotation$n_source_features[
        raw$annotation$gene_key == "ensembl_gene:ENSG00000146648"
      ] == 2L,
      "Duplicate/excluded-feature reporting changed."
    )
  }
)

run_test(
  "Microarray max-mean, mean and none modes preserve values and contributors",
  function() {
    source <- data.frame(
      original_feature_id = c("probe_low", "probe_high"),
      gene_symbol = c("BRAF", "BRAF"),
      description = c("low probe", "high probe"),
      row.names = c("probe_low", "probe_high"),
      stringsAsFactors = FALSE
    )
    resolved <- resolve_source(
      standardize_source(source, "microarray"),
      load_human(), "microarray"
    )
    expression <- rbind(
      probe_low = c(s1 = 1, s2 = 1),
      probe_high = c(s1 = 10, s2 = 10)
    )
    old_mode <- science$MICROARRAY_GENE_COLLAPSE
    on.exit(science$MICROARRAY_GENE_COLLAPSE <- old_mode, add = TRUE)

    science$MICROARRAY_GENE_COLLAPSE <- "max_mean"
    maximum <- science$collapse_expression(
      expression, resolved$annotation, "microarray",
      "microarray_processed_log_like", "microarray_probe",
      field_provenance = resolved$provenance
    )
    expect_identical(
      maximum$report$selected_feature_row, "probe_high",
      "Max-mean selected the wrong probe."
    )
    expect_identical(
      maximum$annotation$description, "high probe",
      "Max-mean annotation did not follow the selected contributor."
    )

    science$MICROARRAY_GENE_COLLAPSE <- "mean"
    mean_result <- science$collapse_expression(
      expression, resolved$annotation, "microarray",
      "microarray_processed_log_like", "microarray_probe"
    )
    expect_identical(
      unname(mean_result$expr[1L, ]), c(5.5, 5.5),
      "Microarray mean mode changed."
    )
    expect_true(
      "microarray_probe_mean" %in% mean_result$report$collapse_method,
      "Microarray mean mode was not reported."
    )

    science$MICROARRAY_GENE_COLLAPSE <- "none"
    none_result <- science$collapse_expression(
      expression, resolved$annotation, "microarray",
      "microarray_processed_log_like", "microarray_probe"
    )
    expect_true(
      is.null(none_result$expr),
      "Microarray none mode unexpectedly generated a gene matrix."
    )
  }
)

make_expression_object <- function(
    expr, metadata, entries, platform_id = NA_character_) {
  list(
    payload = list(
      expr = expr, metadata = metadata,
      annotation = data.frame(
        feature_id = rownames(expr), stringsAsFactors = FALSE
      ),
      platform_id = platform_id
    ),
    entries = entries
  )
}

run_test(
  "platform-specific assay eligibility isolates one expression Matrix without hiding ambiguity",
  function() {
    science$extract_geo_payload <- function(x) x$payload
    science$geo_object_metadata_entries <- function(x) x$entries
    science$is_geo_expression_object <- function(x) {
      is.list(x) && !is.null(x$payload)
    }
    science$geo_platform_id <- function(x) x$payload$platform_id
    science$log_message <- function(...) invisible(NULL)
    mixed_series_entries <- data.frame(
      field = c(
        "experimentData.other.type",
        "experimentData.other.type",
        "experimentData.title"
      ),
      value = c(
        "Methylation profiling by genome tiling array",
        "Expression profiling by array",
        "Synthetic mixed-assay SuperSeries"
      ),
      stringsAsFactors = FALSE
    )
    expression_matrix <- matrix(
      c(2.25, 4.10, 6.35, 10.60, 15.75, 19.93), nrow = 2,
      dimnames = list(c("expr_f1", "expr_f2"), c("GSM1", "GSM2", "GSM3"))
    )
    expression_metadata <- data.frame(
      geo_accession = colnames(expression_matrix),
      type = "RNA",
      molecule_ch1 = "total RNA",
      description = "Gene expression data from synthetic cells",
      data_processing =
        "Microarray Suite version 5.0 (MAS 5.0) global scaling.",
      stringsAsFactors = FALSE
    )
    expression_object <- make_expression_object(
      expression_matrix, expression_metadata, mixed_series_entries,
      "PLATFORM_EXPR_A"
    )
    methylation_matrix <- matrix(
      c(-1.1, 0.1, 1.2, -0.8, 0.2, 0.9), nrow = 2,
      dimnames = list(c("meth_f1", "meth_f2"), c("GSM4", "GSM5", "GSM6"))
    )
    methylation_metadata <- data.frame(
      geo_accession = colnames(methylation_matrix),
      type = "genomic",
      molecule_ch1 = "genomic DNA",
      molecule_ch2 = "genomic DNA",
      description = "Differential methylation hybridization",
      data_processing =
        "LOWESS normalized log2 processed Red signal/Green signal.",
      stringsAsFactors = FALSE
    )
    methylation_object <- make_expression_object(
      methylation_matrix, methylation_metadata, mixed_series_entries,
      "PLATFORM_METH_B"
    )
    expression_status <-
      science$classify_geo_object_assay_eligibility(expression_object)
    methylation_status <-
      science$classify_geo_object_assay_eligibility(methylation_object)
    expect_identical(
      expression_status$status, "eligible_expression",
      "Complete platform-specific RNA/expression evidence was not eligible."
    )
    expect_identical(
      expression_status$technology_hint, "microarray",
      "The existing MAS5 expression case lost its Microarray technology hint."
    )
    expect_identical(
      methylation_status$status,
      "explicitly_unsupported_nonexpression",
      "Genomic-DNA methylation evidence was not excluded as unsupported."
    )

    selected_forward <- science$choose_geo_object(
      list(expression_object, methylation_object)
    )
    selected_reverse <- science$choose_geo_object(
      list(methylation_object, expression_object)
    )
    expect_identical(
      selected_forward$payload$platform_id, "PLATFORM_EXPR_A",
      "The unique expression platform was not selected."
    )
    expect_identical(
      selected_reverse$payload$platform_id, "PLATFORM_EXPR_A",
      "Platform selection changed with object order."
    )
    screening <- attr(
      selected_forward, "sop_geo_object_screening", exact = TRUE
    )
    expect_identical(
      sort(vapply(screening, `[[`, character(1), "status")),
      sort(c(
        "eligible_expression",
        "explicitly_unsupported_nonexpression"
      )),
      "The selected object did not retain the complete screening audit."
    )
    selected_class <- science$classify_study(selected_forward)
    expect_true(
      identical(selected_class$technology, "microarray") &&
        identical(selected_class$confidence, "high") &&
        !selected_class$unsupported_assay_detected,
      paste0(
        "Mixed SuperSeries types contaminated the selected platform's ",
        "technology classification."
      )
    )

    second_expression <- expression_object
    second_expression$payload$platform_id <- "PLATFORM_EXPR_C"
    second_expression$payload$expr <- rbind(
      expression_matrix, expr_f3 = c(3, 4, 5)
    )
    two_eligible_error <- expect_error(
      function() science$choose_geo_object(
        list(expression_object, second_expression)
      ),
      "Two eligible expression objects were not stopped."
    )
    expect_true(
      inherits(two_eligible_error, "sop_geo_scientific_review_stop"),
      "Two eligible expression objects did not require structured Review."
    )
    unresolved_object <- make_expression_object(
      expression_matrix,
      data.frame(
        geo_accession = colnames(expression_matrix),
        type = "sample",
        description = "Synthetic treated cells",
        data_processing = "Normalized values",
        stringsAsFactors = FALSE
      ),
      mixed_series_entries,
      "PLATFORM_UNRESOLVED_D"
    )
    expect_identical(
      science$classify_geo_object_assay_eligibility(
        unresolved_object
      )$status,
      "unresolved",
      "Incomplete assay evidence was not kept unresolved."
    )
    unresolved_error <- expect_error(
      function() science$choose_geo_object(
        list(expression_object, unresolved_object)
      ),
      "An unresolved object was silently discarded."
    )
    expect_true(
      inherits(unresolved_error, "sop_geo_scientific_review_stop"),
      "Eligible plus unresolved expression evidence did not require Review."
    )
    second_methylation <- methylation_object
    second_methylation$payload$platform_id <- "PLATFORM_METH_E"
    unsupported_error <- expect_error(
      function() science$choose_geo_object(
        list(methylation_object, second_methylation)
      ),
      "Multiple unsupported objects produced an expression selection."
    )
    expect_true(
      !inherits(unsupported_error, "sop_geo_scientific_review_stop"),
      "Explicitly unsupported non-expression objects were classified as Review."
    )
    selected_single <- science$choose_geo_object(list(expression_object))
    expect_identical(
      selected_single$payload,
      expression_object$payload,
      "The single-object payload was changed by platform screening."
    )
    expect_true(
      !is.null(attr(
        selected_single, "sop_geo_object_owner_b_fact", exact = TRUE
      )) &&
        !is.null(attr(
          selected_single, "sop_geo_object_owner_c_fact", exact = TRUE
        )),
      "The single-object route did not transport its validated Owner B/C facts."
    )
  }
)

run_test(
  "platform-specific expression technology hints require independent evidence classes",
  function() {
    neutral_entries <- data.frame(
      field = "experimentData.title",
      value = "Synthetic multi-assay study",
      stringsAsFactors = FALSE
    )
    expression <- matrix(
      c(3.2, 4.8, 6.4, 7.1, 8.3, 9.6), nrow = 2,
      dimnames = list(c("probe_a", "probe_b"), c("GSM1", "GSM2", "GSM3"))
    )
    array_metadata <- data.frame(
      geo_accession = colnames(expression),
      type = "RNA",
      molecule_ch1 = "total RNA",
      description = "Gene expression data from synthetic cells",
      platform_description =
        "Generic expression BeadChip with oligonucleotide probes",
      label_protocol_ch1 = "Complete labeling protocol",
      hyb_protocol = "Complete hybridization protocol",
      scan_protocol = "Complete scan protocol",
      data_processing = paste(
        "Expression intensity values underwent background correction",
        "and quantile normalization using BeadStudio."
      ),
      stringsAsFactors = FALSE
    )
    array_object <- make_expression_object(
      expression, array_metadata, neutral_entries, "SYNTH_ARRAY_PLATFORM"
    )
    array_status <-
      science$classify_geo_object_assay_eligibility(array_object)
    expect_true(
      identical(array_status$status, "eligible_expression") &&
        identical(array_status$technology_hint, "microarray") &&
        !array_status$technology_conflict &&
        grepl(
          "array_experimental_protocol", array_status$microarray_evidence,
          fixed = TRUE
        ) &&
        grepl(
          "array_expression_processing", array_status$microarray_evidence,
          fixed = TRUE
        ),
      "Independent generic array evidence did not produce a Microarray hint."
    )

    methylation <- make_expression_object(
      matrix(
        c(0.1, 0.8, 0.2, 0.9), nrow = 2,
        dimnames = list(c("site_a", "site_b"), c("GSM4", "GSM5"))
      ),
      data.frame(
        geo_accession = c("GSM4", "GSM5"),
        type = "genomic",
        molecule_ch1 = "genomic DNA",
        description = "Differential methylation assay",
        data_processing = "Methylation beta values were normalized.",
        stringsAsFactors = FALSE
      ),
      neutral_entries,
      "SYNTH_NONEXPRESSION_PLATFORM"
    )
    selected_array <- science$choose_geo_object(list(
      methylation, array_object
    ))
    array_class <- science$classify_study(selected_array)
    expect_true(
      identical(array_class$technology, "microarray") &&
        identical(array_class$confidence, "high") &&
        identical(array_class$platform_technology_hint, "microarray"),
      "The selected platform-specific Microarray hint was not propagated."
    )

    rnaseq_metadata <- data.frame(
      geo_accession = colnames(expression),
      type = "RNA",
      molecule_ch1 = "total RNA",
      description = "Gene expression measurements",
      library_strategy = "RNA-Seq",
      library_source = "TRANSCRIPTOMIC",
      data_processing =
        "RNA-Seq reads were aligned with STAR and summarized as gene counts.",
      stringsAsFactors = FALSE
    )
    rnaseq_object <- make_expression_object(
      expression, rnaseq_metadata, neutral_entries, "SYNTH_SEQ_PLATFORM"
    )
    rnaseq_status <-
      science$classify_geo_object_assay_eligibility(rnaseq_object)
    expect_true(
      identical(rnaseq_status$status, "eligible_expression") &&
        identical(rnaseq_status$technology_hint, "rnaseq") &&
        !rnaseq_status$technology_conflict,
      "Strong sequencing identity plus an independent corroborator was unresolved."
    )
    selected_rnaseq <- science$choose_geo_object(list(
      rnaseq_object, methylation
    ))
    rnaseq_class <- science$classify_study(selected_rnaseq)
    expect_true(
      identical(rnaseq_class$technology, "rnaseq") &&
        identical(rnaseq_class$confidence, "high") &&
        identical(rnaseq_class$platform_technology_hint, "rnaseq"),
      "The selected platform-specific RNA-seq hint was not propagated."
    )

    unresolved_object <- make_expression_object(
      expression,
      data.frame(
        geo_accession = colnames(expression),
        type = "RNA",
        molecule_ch1 = "total RNA",
        description = "Gene expression measurements",
        data_processing = "Normalized expression values",
        stringsAsFactors = FALSE
      ),
      neutral_entries,
      "SYNTH_TECH_UNRESOLVED"
    )
    unresolved_status <-
      science$classify_geo_object_assay_eligibility(unresolved_object)
    expect_identical(
      unresolved_status$technology_hint, "unresolved",
      "RNA/expression evidence was silently upgraded to a technology."
    )
    unresolved_selected <- science$choose_geo_object(list(
      unresolved_object, methylation
    ))
    unresolved_class <- science$classify_study(unresolved_selected)
    expect_true(
      identical(unresolved_class$technology, "unknown") &&
        identical(unresolved_class$confidence, "low"),
      "An unresolved platform technology bypassed the safe stop."
    )

    conflict_metadata <- array_metadata
    conflict_metadata$library_strategy <- "RNA-Seq"
    conflict_metadata$library_source <- "TRANSCRIPTOMIC"
    conflict_metadata$supplementary_file <- "synthetic_reads.fastq.gz"
    conflict_metadata$data_processing <- paste(
      array_metadata$data_processing,
      "RNA-Seq reads were aligned with STAR and summarized as gene counts."
    )
    conflict_object <- make_expression_object(
      expression, conflict_metadata, neutral_entries, "SYNTH_CONFLICT_PLATFORM"
    )
    conflict_status <-
      science$classify_geo_object_assay_eligibility(conflict_object)
    expect_true(
      identical(conflict_status$technology_hint, "unresolved") &&
        conflict_status$technology_conflict &&
        nzchar(conflict_status$microarray_evidence) &&
        nzchar(conflict_status$rnaseq_evidence),
      "Strong array/RNA-seq conflict was resolved by evidence scoring."
    )
    conflict_selected <- science$choose_geo_object(list(
      conflict_object, methylation
    ))
    conflict_class <- science$classify_study(conflict_selected)
    expect_true(
      identical(conflict_class$technology, "unknown") &&
        identical(conflict_class$confidence, "low") &&
        conflict_class$direct_assay_metadata_conflict,
      "A platform-specific technology conflict did not remain a safe stop."
    )
  }
)

run_test(
  "technology classifier separates structured assay evidence, narrative and unsupported assays",
  function() {
    science$extract_geo_payload <- function(x) x$payload
    science$geo_object_metadata_entries <- function(x) x$entries
    expression <- matrix(
      c(2.25, 4.10, 6.35, 10.60, 15.75, 19.93), nrow = 2,
      dimnames = list(c("f1", "f2"), c("GSM1", "GSM2", "GSM3"))
    )
    metadata <- data.frame(
      geo_accession = c("GSM1", "GSM2", "GSM3"),
      title = c("a", "b", "c"),
      type = "Expression profiling by array",
      stringsAsFactors = FALSE
    )
    direct <- make_expression_object(
      expression, metadata,
      data.frame(
        field = c("metadata.platform_id", "metadata.abstract"),
        value = c("GPL17586", "Compared with an external RNA-seq cohort."),
        stringsAsFactors = FALSE
      ),
      "GPL17586"
    )
    direct_result <- science$classify_study(direct)
    expect_true(
      direct_result$technology == "microarray" &&
        direct_result$confidence == "high" &&
        direct_result$rnaseq_narrative_mention &&
        !direct_result$rnaseq_narrative_used,
      "Narrative overrode structured Microarray assay evidence."
    )

    conflict_metadata <- metadata
    conflict_metadata$library_strategy <- "RNA-Seq"
    conflict <- science$classify_study(make_expression_object(
      expression, conflict_metadata,
      data.frame(
        field = "metadata.title", value = "Conflicting assay",
        stringsAsFactors = FALSE
      ),
      "GPL17586"
    ))
    expect_true(
      conflict$technology == "unknown" &&
        conflict$confidence == "low" &&
        conflict$direct_assay_metadata_conflict,
      "Direct Microarray/RNA-seq conflict was not stopped safely."
    )

    unsupported_metadata <- metadata
    unsupported_metadata$type <- "Methylation profiling by array"
    unsupported <- science$classify_study(make_expression_object(
      expression, unsupported_metadata,
      data.frame(
        field = "metadata.title", value = "DNA methylation study",
        stringsAsFactors = FALSE
      ),
      "GPL13534"
    ))
    expect_true(
      unsupported$unsupported_assay_detected &&
        unsupported$unsupported_direct_assay,
      "Unsupported direct assay was not detected for safe stopping."
    )

    count_expression <- matrix(
      c(0, 5, 20, 100, 500, 2000), nrow = 2,
      dimnames = list(c("g1", "g2"), c("GSM1", "GSM2", "GSM3"))
    )
    narrative_metadata <- metadata[c("geo_accession", "title")]
    rnaseq <- science$classify_study(
      make_expression_object(
        count_expression, narrative_metadata,
        data.frame(
          field = c("metadata.title", "metadata.abstract"),
          value = c("Transcriptome sequencing", "RNA-seq study"),
          stringsAsFactors = FALSE
        )
      ),
      supplementary_names = "GSE900001_raw_counts.tsv.gz"
    )
    expect_true(
      rnaseq$technology == "rnaseq" &&
        rnaseq$confidence == "high" &&
        rnaseq$rnaseq_narrative_used,
      "Corroborated RNA-seq narrative classification changed."
    )
  }
)

run_test(
  "scale classifier covers counts, abundance, log-like, MAS5, quantile consensus and safe low confidence",
  function() {
    values <- matrix(c(0, 1, 2, 3, 4, 5), nrow = 2)
    cases <- list(
      raw_counts = c("raw counts", "rnaseq_raw_counts"),
      TPM = c("TPM", "rnaseq_tpm"),
      FPKM = c("FPKM", "rnaseq_fpkm_rpkm"),
      RPKM = c("RPKM", "rnaseq_fpkm_rpkm"),
      CPM = c("CPM", "rnaseq_cpm"),
      log_like = c("log2 transformed expression", "processed_log_like")
    )
    for (case in cases) {
      result <- science$classify_expression_scale(
        values, authoritative_text = case[[1L]],
        source_type = "validated_supplementary_table",
        technology = "rnaseq"
      )
      expect_identical(
        result$type, case[[2L]],
        paste0("Scale type changed for ", case[[1L]], ".")
      )
      expect_identical(
        result$confidence, "high",
        paste0("Scale confidence changed for ", case[[1L]], ".")
      )
    }
    unlabeled <- science$classify_expression_scale(
      values, context_text = "matrix.tsv",
      source_type = "validated_supplementary_table", technology = "rnaseq"
    )
    expect_identical(
      unlabeled$confidence, "low",
      "Unlabeled integer matrix gained unsafe confidence."
    )

    fractional <- matrix(
      c(0, 0.25, 1.5, 3, 7.75, 20.125),
      nrow = 2L
    )
    fractional_original <- fractional
    estimated <- science$classify_expression_scale(
      fractional,
      authoritative_text = paste(
        "Raw gene counts for all Ensembl genes.",
        "Table created with Salmon transcript quantification."
      ),
      source_type = "supplementary_candidate",
      technology = "rnaseq",
      candidate_specific_authoritative = TRUE
    )
    expect_true(
      estimated$type == "rnaseq_estimated_counts" &&
        estimated$confidence == "high",
      "Explicit candidate-bound fractional count estimates were not accepted."
    )
    expect_identical(
      fractional, fractional_original,
      "Estimated-count classification rounded or transformed source values."
    )
    unbound <- science$classify_expression_scale(
      fractional,
      authoritative_text = paste(
        "Raw gene counts for all Ensembl genes.",
        "Table created with Salmon transcript quantification."
      ),
      source_type = "supplementary_candidate",
      technology = "rnaseq"
    )
    expect_identical(
      unbound$confidence, "low",
      "Unbound file/context evidence established estimated counts."
    )
    metric_unknown <- science$classify_expression_scale(
      fractional,
      context_text = "raw_gene_counts.tsv",
      authoritative_text = "Expression estimates were created with RSEM.",
      source_type = "supplementary_candidate",
      technology = "rnaseq",
      candidate_specific_authoritative = TRUE
    )
    expect_true(
      metric_unknown$confidence == "low" &&
        !metric_unknown$type %in% c(
          "rnaseq_raw_counts", "rnaseq_estimated_counts"
        ),
      "Quantifier background without a bound count metric was accepted."
    )
    conflicting_estimate <- science$classify_expression_scale(
      fractional,
      authoritative_text = paste(
        "Raw gene counts and TPM normalized abundance.",
        "Table created with Salmon."
      ),
      source_type = "supplementary_candidate",
      technology = "rnaseq",
      candidate_specific_authoritative = TRUE
    )
    expect_true(
      conflicting_estimate$type == "conflicting_scale_labels" &&
        conflicting_estimate$confidence == "low",
      "Count/TPM conflict did not preserve the scale safe stop."
    )

    linear <- matrix(c(20, 45, 90, 200, 500, 1000, 5000, 20000), nrow = 2)
    mas5 <- science$classify_expression_scale(
      linear,
      authoritative_text = "Normalized and scaled using MAS 5.0",
      source_type = "series_matrix", technology = "microarray"
    )
    expect_identical(
      mas5$type, "microarray_processed_linear_intensity",
      "MAS 5.0 linear scale changed."
    )
    one_sided <- science$assess_quantile_linear_microarray(
      linear, authoritative_text = "Quantile normalization was performed",
      gsm_value_consensus = "normalized expression",
      source_type = "series_matrix", technology = "microarray"
    )
    complete <- science$assess_quantile_linear_microarray(
      linear, authoritative_text = "Quantile normalization was performed",
      gsm_value_consensus = "quantile normalized",
      source_type = "series_matrix", technology = "microarray"
    )
    expect_true(
      !one_sided$eligible && complete$eligible,
      "Quantile normalization/GSM VALUE consensus gate changed."
    )
    expect_true(
      !complete$explicit_log,
      "Quantile normalization was reinterpreted as log transformation."
    )
  }
)

run_test(
  "complete sample description log2 consensus supplies narrow scale evidence",
  function() {
    expression <- matrix(
      c(-2.5, -1.2, -0.4, 0.3, 1.1, 2.4),
      nrow = 2L,
      dimnames = list(c("feature1", "feature2"), c("GSM1", "GSM2", "GSM3"))
    )
    complete <- data.frame(
      description.1 = rep("Normalized ratios", 3L),
      description.2 = c(
        "The ratios are log2 transformed.",
        " the  RATIOS are LOG2 transformed. ",
        "The ratios are\nlog2 transformed."
      ),
      check.names = FALSE,
      stringsAsFactors = FALSE
    )
    consensus <- science$extract_complete_log2_description_consensus(complete)
    expect_identical(
      consensus$field, "description.2",
      "The complete log2 description field was not selected narrowly."
    )
    expect_identical(
      consensus$n_samples, 3L,
      "Complete description consensus sample count changed."
    )
    scale <- science$classify_expression_scale(
      expression,
      source_type = "series_matrix",
      technology = "microarray",
      sample_description_evidence = consensus
    )
    expect_true(
      scale$type == "microarray_processed_log_like" &&
        scale$confidence == "high",
      "Complete sample-description log2 consensus did not establish scale."
    )
    expect_true(
      any(grepl(
        "Complete sample-description log2 consensus across 3/3 mapped samples",
        scale$evidence,
        fixed = TRUE
      )),
      "Complete sample-description consensus evidence was not recorded."
    )

    incomplete <- complete
    incomplete$description.2[[2L]] <- NA_character_
    incomplete_consensus <-
      science$extract_complete_log2_description_consensus(incomplete)
    expect_identical(
      nrow(incomplete_consensus), 0L,
      "Partial sample-description evidence formed a consensus."
    )
    incomplete_scale <- science$classify_expression_scale(
      expression,
      source_type = "series_matrix",
      technology = "microarray",
      sample_description_evidence = if (
        nrow(incomplete_consensus)
      ) incomplete_consensus else NULL
    )
    expect_true(
      incomplete_scale$type == "transformed_unknown" &&
        incomplete_scale$confidence == "low",
      "Incomplete description evidence changed the safe low-confidence result."
    )

    conflicting <- complete
    conflicting$description.2 <- c(
      "The ratios are log2 transformed.",
      "The ratios are log2 transformed.",
      "The ratios are log10 transformed."
    )
    expect_identical(
      nrow(science$extract_complete_log2_description_consensus(conflicting)),
      0L,
      "Conflicting descriptions were accepted by majority."
    )

    biological <- data.frame(
      description = rep("TPM2 knockdown breast tumor sample", 3L),
      stringsAsFactors = FALSE
    )
    expect_identical(
      nrow(science$extract_complete_log2_description_consensus(biological)),
      0L,
      "Non-scale biological descriptions produced log2 evidence."
    )
  }
)

run_test(
  "NCBI standardized-link audit and supplementary ranking preserve source eligibility",
  function() {
    genuine <- c(
      paste0(
        "https://www.ncbi.nlm.nih.gov/geo/download/?format=file&",
        "type=rnaseq_counts&file=GSE000000_raw_counts_GRCh38.tsv.gz"
      ),
      paste0(
        "https://www.ncbi.nlm.nih.gov/geo/download/?format=file&",
        "type=rnaseq_counts&file=Human.GRCh38.p13.annot.tsv.gz"
      )
    )
    accepted <- science$audit_ncbi_rnaseq_links(genuine)
    expect_true(accepted$available, "Genuine NCBI count pair was rejected.")
    author <- science$audit_ncbi_rnaseq_links(paste0(
      "https://www.ncbi.nlm.nih.gov/geo/download/?acc=GSE000000&",
      "format=file&type=supp&file=GSE000000_raw_counts_All_Samples.txt.gz"
    ))
    expect_true(
      !author$available,
      "Author file was treated as NCBI standardized data."
    )
    ambiguous <- science$audit_ncbi_rnaseq_links(c(
      genuine,
      sub("GSE000000", "GSE000000_duplicate", genuine[[1L]], fixed = TRUE)
    ))
    expect_identical(
      ambiguous$status, "ambiguous_pair_rejected",
      "Ambiguous NCBI count/annotation pairing was accepted."
    )

    file_names <- c(
      "GSE304579_raw_counts_All_Samples_SUGH.txt.gz",
      "sample.sam", "fastq_summary.txt",
      "Samples_normalized_expression.tsv", "SAM_counts.tsv"
    )
    ranked <- science$rank_supplementary_files(file_names, "rnaseq")
    author_row <- ranked[
      ranked$file_name == file_names[[1L]], , drop = FALSE
    ]
    expect_identical(
      author_row$score, 45L,
      "Eligible author raw-count matrix ranking changed."
    )
    raw_rows <- ranked[
      ranked$file_name %in% file_names[2:3], , drop = FALSE
    ]
    expect_true(
      all(raw_rows$raw_assay_penalty == -50L),
      "Raw-assay files escaped the ranking penalty."
    )
    ordinary <- ranked[
      ranked$file_name %in% file_names[4:5], , drop = FALSE
    ]
    expect_true(
      all(ordinary$raw_assay_penalty == 0L),
      "Samples/SAM word-boundary behavior changed."
    )
  }
)

run_test(
  "Affymetrix gene assignments retain strict unique/conflict/malformed handling",
  function() {
    assignments <- c(
      "NM_000546 // TP53 // tumor protein p53 // 17p13.1 // 7157",
      paste(
        "NM_000546 // TP53 // tumor protein p53 // 17p13.1 // 7157",
        "NM_001126112 // TP53 // tumor protein p53 // 17p13.1 // 7157",
        sep = " /// "
      ),
      paste(
        "NM_000546 // TP53 // tumor protein p53 // 17p13.1 // 7157",
        paste(
          "NM_018081 // WRAP53 // WD repeat containing antisense to TP53",
          "// 17p13.1 // 55135"
        ),
        sep = " /// "
      ),
      "---", "unstructured annotation text",
      "NM_000546 // --- // missing symbol // 17p13.1 // 7157"
    )
    audit <- science$parse_affymetrix_gene_assignment(
      assignments, paste0("feature", seq_along(assignments))
    )
    expect_identical(
      audit$parse_status,
      c(
        "unique_symbol", "unique_symbol", "multiple_symbols_excluded",
        "not_available", "malformed_assignment", "no_valid_symbol"
      ),
      "Strict Affymetrix assignment statuses changed."
    )
  }
)

run_test(
  "sample identity requires exact complete bijection and deterministic labels",
  function() {
    metadata <- data.frame(
      geo_accession = c("GSM1", "GSM2", "GSM3"),
      title = c("control", "control", NA_character_),
      description = c("A1", "A2", "A3"),
      row.names = c("GSM1", "GSM2", "GSM3"),
      stringsAsFactors = FALSE, check.names = FALSE
    )
    direct <- science$build_sample_mapping(c("GSM1", "GSM2", "GSM3"), metadata)
    expect_true(
      science$validate_sample_bijection(direct, metadata)$valid,
      "Complete GEO-accession bijection was rejected."
    )
    missing <- science$build_sample_mapping(c("GSM1", "GSM2"), metadata)
    expect_true(
      !science$validate_sample_bijection(missing, metadata)$valid,
      "Missing sample was accepted."
    )
    unexpected <- science$build_sample_mapping(
      c("GSM1", "GSM2", "GSM999"), metadata
    )
    expect_true(
      !science$validate_sample_bijection(unexpected, metadata)$valid,
      "Unexpected sample was accepted."
    )
    duplicate <- science$build_sample_mapping(c("GSM1", "GSM1", "GSM3"), metadata)
    expect_true(
      !science$validate_sample_bijection(duplicate, metadata)$valid,
      "Duplicate sample was accepted."
    )
    wrong_case <- science$build_sample_mapping(c("a1", "A2", "A3"), metadata)
    expect_true(
      !science$validate_sample_bijection(wrong_case, metadata)$valid,
      "Case-insensitive noncanonical sample identity was accepted."
    )
    noncanonical <- science$build_sample_mapping(c("A1", "A2", "A3"), metadata)
    expect_true(
      science$validate_sample_bijection(noncanonical, metadata)$valid,
      "Eligible noncanonical identity field was rejected."
    )
    expect_identical(
      attr(noncanonical, "metadata_field_used"), "description",
      "Wrong noncanonical identity field was selected."
    )
    labels <- science$build_output_sample_labels(direct)$labels
    expect_identical(
      labels, c("control [GSM1]", "control [GSM2]", "GSM3"),
      "Duplicate-title label disambiguation changed."
    )

    positional <- data.frame(
      geo_accession = c("GSM7", "GSM8", "GSM9"),
      title = c("one", "two", "three"),
      row.names = c("GSM7", "GSM8", "GSM9"),
      stringsAsFactors = FALSE
    )
    position_mapping <- science$build_sample_mapping(
      c("column1", "column2", "column3"), positional
    )
    expect_true(
      !science$validate_sample_bijection(position_mapping, positional)$valid,
      "Positional sample matching was accepted."
    )

    prefix_metadata <- data.frame(
      geo_accession = c("GSM11", "GSM12", "GSM13"),
      title = c("S01: control", "S02: case", "S03: follow-up"),
      row.names = c("GSM11", "GSM12", "GSM13"),
      stringsAsFactors = FALSE
    )
    prefix_mapping <- science$build_sample_mapping(
      c("S01", "S02", "S03"), prefix_metadata
    )
    expect_true(
      science$validate_sample_bijection(
        prefix_mapping, prefix_metadata
      )$valid &&
        identical(
          attr(prefix_mapping, "metadata_projection_used"),
          "metadata_title_prefix_before_colon_space"
        ),
      "Strict title-prefix bijection was not accepted or audited."
    )
    reordered_prefix <- science$build_sample_mapping(
      c("S03", "S01", "S02"), prefix_metadata
    )
    expect_identical(
      reordered_prefix$geo_accession,
      c("GSM13", "GSM11", "GSM12"),
      "Title-prefix mapping depended on expression-column order."
    )

    rejected_prefix_cases <- list(
      duplicate = transform(
        prefix_metadata,
        title = c("S01: control", "S01: case", "S03: follow-up")
      ),
      missing_delimiter = transform(
        prefix_metadata,
        title = c("S01: control", "S02 case", "S03: follow-up")
      ),
      empty_prefix = transform(
        prefix_metadata,
        title = c(": control", "S02: case", "S03: follow-up")
      ),
      empty_suffix = transform(
        prefix_metadata,
        title = c("S01: ", "S02: case", "S03: follow-up")
      )
    )
    for (case in rejected_prefix_cases) {
      rejected <- science$build_sample_mapping(
        c("S01", "S02", "S03"), case
      )
      expect_true(
        !science$validate_sample_bijection(rejected, case)$valid,
        "An invalid title-prefix projection passed."
      )
    }
    for (columns in list(
      c("S01", "S02"),
      c("S01", "S02", "S03", "unexpected")
    )) {
      rejected <- science$build_sample_mapping(columns, prefix_metadata)
      expect_true(
        !science$validate_sample_bijection(
          rejected, prefix_metadata
        )$valid,
        "Partial or unexpected title-prefix coverage passed."
      )
    }

    conflicting_identity <- prefix_metadata
    conflicting_identity$description <- c("S02", "S01", "S03")
    conflicting_mapping <- science$build_sample_mapping(
      c("S01", "S02", "S03"), conflicting_identity
    )
    expect_true(
      !science$validate_sample_bijection(
        conflicting_mapping, conflicting_identity
      )$valid &&
        identical(
          attr(conflicting_mapping, "metadata_field_mapping_status"),
          "conflicting_exact_identity_mappings_rejected"
        ),
      "Conflicting complete identity signatures did not stop."
    )

    large_metadata <- data.frame(
      geo_accession = sprintf("GSM%07d", seq_len(246L)),
      title = paste0(
        sprintf("S%03d", seq_len(246L)), ": synthetic descriptor"
      ),
      stringsAsFactors = FALSE
    )
    rownames(large_metadata) <- large_metadata$geo_accession
    large_columns <- sprintf("S%03d", seq_len(246L))
    complete_large <- science$build_sample_mapping(
      large_columns, large_metadata
    )
    incomplete_large <- science$build_sample_mapping(
      large_columns[seq_len(240L)], large_metadata
    )
    expect_true(
      science$validate_sample_bijection(
        complete_large, large_metadata
      )$valid &&
        !science$validate_sample_bijection(
          incomplete_large, large_metadata
        )$valid,
      "The 246-column complete/240-column incomplete title-prefix contract changed."
    )
  }
)

gsm34 <- sprintf("GSM%06d", seq_len(34L))
soft_lines <- function(roster = gsm34) {
  c(
    "^SERIES = GSE900001",
    paste0("!Series_sample_id = \"", roster, "\""),
    paste0(
      "!Series_supplementary_file = ",
      "ftp://ftp.ncbi.nlm.nih.gov/geo/series/GSE900nnn/",
      "GSE900001/suppl/GSE900001_counts.tsv.gz"
    ),
    "^SAMPLE = GSM999999"
  )
}

run_test(
  "Series SOFT occurrences produce one canonical authoritative roster and audit duplicates",
  function() {
    parsed <- api$parse_series_soft_header(soft_lines(), "GSE900001")
    expected <- api$extract_expected_gsm_set(parsed$membership)
    expect_true(parsed$membership$valid, parsed$membership$detail)
    expect_identical(
      expected$canonical, sort(gsm34),
      "Authoritative GSM canonical set changed."
    )
    expect_identical(
      nrow(expected$occurrences), 34L,
      "Expected GSM occurrences were lost."
    )
    duplicate <- api$parse_series_soft_header(
      soft_lines(c(gsm34, gsm34[[1L]])), "GSE900001"
    )
    expect_true(
      !duplicate$membership$valid,
      "Duplicate Series SOFT membership was accepted."
    )
    duplicate_expected <- list(
      role = "expected", source = "Series_SOFT_header",
      occurrences = api$make_gsm_occurrences(
        c(gsm34, gsm34[[1L]]), "Series_SOFT_header", "expected"
      ),
      canonical = sort(gsm34)
    )
    observed <- api$extract_observed_gsm_set(gsm34, "gate1")
    audit <- api$audit_expected_sample_coverage(
      duplicate_expected, observed, "gate1"
    )
    expect_true(!audit$valid, "Duplicate expected GSM occurrence was accepted.")
    expect_identical(
      audit$summary$n_duplicate_expected, 1L,
      "Duplicate expected GSM audit count changed."
    )
    expect_identical(
      nrow(parsed$inventory), 1L,
      "Series SOFT supplementary inventory changed."
    )
  }
)

payload_fixture <- function(samples, metadata = NULL) {
  if (is.null(metadata)) {
    metadata <- data.frame(
      title = paste0("sample", seq_along(samples)),
      row.names = samples, stringsAsFactors = FALSE
    )
  }
  list(
    expr = matrix(
      seq_len(20L * length(samples)), nrow = 20L,
      dimnames = list(paste0("gene", seq_len(20L)), samples)
    ),
    metadata = metadata,
    annotation = data.frame(
      feature_id = paste0("gene", seq_len(20L)),
      stringsAsFactors = FALSE
    ),
    platform_id = "GPL_SYNTHETIC",
    object_type = "synthetic",
    assay_name = "counts"
  )
}
run_gate <- function(header_samples, retrieved_samples = header_samples,
                     header_error = NULL) {
  parsed <- api$parse_series_soft_header(soft_lines(), "GSE900001")
  expected <- api$extract_expected_gsm_set(parsed$membership)
  retrieve_calls <- 0L
  result <- api$run_ncbi_expected_sample_gates(
    expected, "synthetic://raw_counts",
    read_header_fn = if (is.null(header_error)) {
      function(url) paste(c("GeneID", header_samples), collapse = "\t")
    } else {
      function(url) stop(header_error)
    },
    retrieve_ncbi_fn = function() {
      retrieve_calls <<- retrieve_calls + 1L
      list(payload = payload_fixture(retrieved_samples))
    },
    extract_payload_fn = function(x) x$payload
  )
  list(result = result, retrieve_calls = retrieve_calls, expected = expected)
}

run_test(
  "Gate 1/Gate 2 enforce authoritative 34-sample coverage and narrow 31/34 fallback",
  function() {
    complete <- run_gate(gsm34)
    expect_identical(
      complete$result$outcome, "available",
      "Complete Gate 1/Gate 2 coverage did not pass."
    )
    expect_identical(
      length(complete$result$coverage_audits), 2L,
      "Both expected-sample gates did not run."
    )
    incomplete <- run_gate(gsm34[1:31])
    expect_identical(
      incomplete$result$outcome, "rejected",
      "31/34 Gate 1 mismatch was not a narrow rejection."
    )
    expect_identical(
      incomplete$result$status,
      "rejected_incomplete_authoritative_coverage",
      "31/34 fallback status changed."
    )
    expect_identical(
      incomplete$retrieve_calls, 0L,
      "NCBI retrieval ran after incomplete Gate 1."
    )
    expect_identical(
      incomplete$result$coverage_audits[[1L]]$summary$missing_gsm,
      paste(gsm34[32:34], collapse = ";"),
      "31/34 missing GSM evidence changed."
    )
    gate2 <- run_gate(gsm34, gsm34[1:31])
    expect_identical(
      gate2$result$outcome, "blocked",
      "Cropped Gate 2 object was accepted."
    )
    expect_identical(
      gate2$result$status, "gate_sample_set_mismatch",
      "Gate 2 mismatch status changed."
    )
    expect_identical(gate2$retrieve_calls, 1L, "Gate 2 retrieval count changed.")
  }
)

run_test(
  "unexpected, duplicate and unparseable source IDs and noncoverage NCBI failures remain blocking",
  function() {
    invalid <- list(
      c(gsm34[-34L], "GSM999998"),
      c(gsm34, gsm34[[1L]]),
      c(gsm34[-34L], "sample34")
    )
    results <- lapply(invalid, function(samples) run_gate(samples)$result)
    expect_true(
      all(vapply(
        results, function(x) identical(x$outcome, "blocked"), logical(1)
      )),
      "Invalid observed GSM identifiers escaped blocking."
    )
    probe_failure <- run_gate(gsm34, header_error = "HEADER_PROBE_SENTINEL")
    expect_identical(
      probe_failure$result$outcome, "blocked",
      "NCBI header probe failure became fallback eligible."
    )
    expect_identical(
      probe_failure$result$status, "coverage_probe_failed",
      "NCBI probe failure status changed."
    )
    expect_identical(
      probe_failure$retrieve_calls, 0L,
      "Retrieval ran after probe failure."
    )
  }
)

mixed_assay_roster_fixture <- function(
    eligible_count = 5L, excluded_count = 8L,
    unresolved_index = integer(), all_expression = FALSE) {
  gsm <- sprintf("GSM91%04d", seq_len(eligible_count + excluded_count))
  eligible_index <- seq_len(eligible_count)
  excluded_index <- setdiff(seq_along(gsm), eligible_index)
  metadata <- data.frame(
    geo_accession = gsm,
    platform_id = ifelse(
      seq_along(gsm) %in% eligible_index,
      "GPL_SYNTHETIC_EXPRESSION", "GPL_SYNTHETIC_OTHER_ASSAY"
    ),
    title = ifelse(
      seq_along(gsm) %in% eligible_index,
      paste("RNA-seq expression sample", seq_along(gsm)),
      paste("HITS-CLIP RNA-binding sample", seq_along(gsm))
    ),
    characteristics_ch1 = ifelse(
      seq_along(gsm) %in% eligible_index,
      "assay: bulk transcript expression",
      "assay: HITS-CLIP RNA interactome"
    ),
    library_strategy = ifelse(
      seq_along(gsm) %in% eligible_index, "RNA-Seq", "OTHER"
    ),
    library_source = "TRANSCRIPTOMIC",
    library_selection = ifelse(
      seq_along(gsm) %in% eligible_index, "cDNA", "other"
    ),
    data_processing = paste(
      "Series context mentions both RNA-seq expression and HITS-CLIP."
    ),
    stringsAsFactors = FALSE, check.names = FALSE
  )
  if (isTRUE(all_expression)) {
    metadata$title <- paste("RNA-seq expression sample", seq_along(gsm))
    metadata$characteristics_ch1 <- "assay: bulk transcript expression"
    metadata$library_strategy <- "RNA-Seq"
    metadata$library_selection <- "cDNA"
  }
  if (length(unresolved_index)) {
    metadata$title[unresolved_index] <- "study sample"
    metadata$characteristics_ch1[unresolved_index] <- "tissue: synthetic"
    metadata$library_strategy[unresolved_index] <- "OTHER"
    metadata$library_selection[unresolved_index] <- "other"
  }
  rownames(metadata) <- gsm
  full <- list(
    role = "expected",
    source = "Series_SOFT_header",
    occurrences = api$make_gsm_occurrences(
      gsm, "Series_SOFT_header", "expected"
    ),
    canonical = sort(gsm)
  )
  list(
    metadata = metadata, full = full, gsm = gsm,
    eligible = gsm[eligible_index], excluded = gsm[excluded_index]
  )
}

run_roster_gate <- function(expected, header_samples,
                            retrieved_samples = header_samples) {
  api$run_ncbi_expected_sample_gates(
    expected, "synthetic://eligible_counts",
    read_header_fn = function(url) {
      paste(c("GeneID", header_samples), collapse = "\t")
    },
    retrieve_ncbi_fn = function() {
      list(payload = payload_fixture(retrieved_samples))
    },
    extract_payload_fn = function(x) x$payload
  )
}

run_test(
  "mixed-assay GSM metadata defines a complete eligible-expression roster for both NCBI gates",
  function() {
    fixture <- mixed_assay_roster_fixture()
    roster <- api$classify_series_soft_sample_assay_roster(
      fixture$metadata, fixture$full
    )
    expect_true(roster$valid, roster$detail)
    expect_identical(
      roster$summary,
      list(
        full_series_samples = 13L,
        eligible_expression_samples = 5L,
        excluded_other_assay_samples = 8L,
        unresolved_samples = 0L
      ),
      "Mixed-assay roster counts changed."
    )
    expect_identical(
      roster$eligible_expression_roster$occurrences$canonical_gsm,
      fixture$eligible,
      "Eligible bulk-expression GSMs changed."
    )
    expect_true(
      all(roster$audit$status[roster$audit$geo_accession %in%
        fixture$excluded] == "explicitly_out_of_scope_assay"),
      "Explicit HITS-CLIP assays were not excluded."
    )
    expect_true(
      all(!roster$audit$conflict),
      "Series-level mixed processing created a GSM-level conflict."
    )
    rip_metadata <- fixture$metadata
    rip_excluded <- rip_metadata$geo_accession %in% fixture$excluded
    rip_metadata$title[rip_excluded] <-
      "input control sample"
    rip_metadata$characteristics_ch1[rip_excluded] <- "assay: input control"
    rip_metadata$library_strategy[rip_excluded] <- "RIP-Seq"
    rip_roster <- api$classify_series_soft_sample_assay_roster(
      rip_metadata, fixture$full
    )
    expect_true(
      rip_roster$valid &&
        all(rip_roster$audit$status[
          rip_roster$audit$geo_accession %in% fixture$excluded
        ] == "explicitly_out_of_scope_assay"),
      "Structured RIP-Seq assay evidence was not excluded from bulk expression."
    )
    accepted <- run_roster_gate(
      roster$eligible_expression_roster, fixture$eligible
    )
    expect_identical(
      accepted$outcome, "available",
      "Complete eligible-expression NCBI coverage was rejected."
    )
    expect_true(
      all(vapply(
        accepted$coverage_audits,
        function(x) {
          identical(x$summary$n_expected, 5L) &&
            identical(x$summary$n_matched, 5L)
        },
        logical(1)
      )),
      "Gate 1/Gate 2 did not use the five-sample eligible roster."
    )

    missing <- run_roster_gate(
      roster$eligible_expression_roster, fixture$eligible[-5L]
    )
    expect_identical(
      missing$outcome, "rejected",
      "NCBI coverage missing an eligible GSM was accepted."
    )
    extra <- run_roster_gate(
      roster$eligible_expression_roster,
      c(fixture$eligible, fixture$excluded[[1L]])
    )
    expect_identical(
      extra$outcome, "blocked",
      "NCBI coverage containing an excluded GSM was accepted."
    )
    expect_identical(
      extra$coverage_audits[[1L]]$summary$n_unexpected, 1L,
      "Unexpected excluded GSM was not audited."
    )
  }
)

run_test(
  "unresolved GSMs, multiple expression cohorts and nonexact author identities retain safe stops",
  function() {
    unresolved_fixture <- mixed_assay_roster_fixture(
      unresolved_index = 7L
    )
    unresolved <- api$classify_series_soft_sample_assay_roster(
      unresolved_fixture$metadata, unresolved_fixture$full
    )
    expect_true(
      !unresolved$valid &&
        identical(unresolved$summary$unresolved_samples, 1L),
      "An unresolved GSM allowed the expected roster to shrink."
    )

    all_expression_fixture <- mixed_assay_roster_fixture(
      all_expression = TRUE
    )
    all_expression <- api$classify_series_soft_sample_assay_roster(
      all_expression_fixture$metadata, all_expression_fixture$full
    )
    expect_true(
      all_expression$valid &&
        identical(
          all_expression$summary$eligible_expression_samples, 13L
        ) &&
        identical(
          all_expression$eligible_expression_roster$occurrences$canonical_gsm,
          all_expression_fixture$gsm
        ),
      "Two eligible bulk-expression cohorts were silently narrowed."
    )
    partial <- run_roster_gate(
      all_expression$eligible_expression_roster,
      all_expression_fixture$gsm[1:5]
    )
    expect_identical(
      partial$outcome, "rejected",
      "One of two eligible expression cohorts was silently selected."
    )

    pure_fixture <- mixed_assay_roster_fixture(
      eligible_count = 6L, excluded_count = 0L, all_expression = TRUE
    )
    pure <- api$classify_series_soft_sample_assay_roster(
      pure_fixture$metadata, pure_fixture$full
    )
    expect_true(
      pure$valid &&
        identical(
          pure$eligible_expression_roster$occurrences$canonical_gsm,
          pure_fixture$full$occurrences$canonical_gsm
        ),
      "A pure RNA-seq Series no longer retains its full roster."
    )

    eligible_metadata <- api$subset_series_soft_metadata_by_roster(
      unresolved_fixture$metadata,
      api$classify_series_soft_sample_assay_roster(
        mixed_assay_roster_fixture()$metadata,
        mixed_assay_roster_fixture()$full
      )$eligible_expression_roster
    )
    internal_mapping <- science$build_sample_mapping(
      paste0("internal_author_name_", seq_len(nrow(eligible_metadata))),
      eligible_metadata
    )
    expect_true(
      !science$validate_sample_bijection(
        internal_mapping, eligible_metadata
      )$valid,
      "Nonexact author column identities were accepted."
    )
  }
)

write_supplementary_fixture <- function(path, sample_names) {
  table <- data.frame(
    gene_ID = seq_len(20L),
    Symbol = paste0("GENE", seq_len(20L)),
    description = paste0("synthetic gene ", seq_len(20L)),
    stringsAsFactors = FALSE, check.names = FALSE
  )
  for (i in seq_along(sample_names)) {
    table[[sample_names[[i]]]] <- as.integer(seq_len(20L) * 100L + i)
  }
  utils::write.table(
    table, path, sep = "\t", quote = FALSE, row.names = FALSE,
    col.names = TRUE, na = ""
  )
}

run_test(
  "independent author-table validation requires one valid candidate and complete Route 2 bijection",
  function() {
    metadata <- data.frame(
      geo_accession = gsm34,
      title = paste0("sample", seq_along(gsm34)),
      description = paste0("alias", seq_along(gsm34)),
      row.names = gsm34, stringsAsFactors = FALSE
    )
    root <- tempfile("current_supplementary_")
    dir.create(root)
    on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
    complete_path <- file.path(root, "GSE900001_raw_counts.tsv")
    incomplete_path <- file.path(root, "GSE900001_incomplete_counts.tsv")
    write_supplementary_fixture(complete_path, metadata$description)
    write_supplementary_fixture(incomplete_path, metadata$description[-34L])
    complete <- science$validate_supplementary_candidate(
      complete_path, metadata,
      authoritative_text = "Author table containing raw gene counts for every sample."
    )
    incomplete <- science$validate_supplementary_candidate(
      incomplete_path, metadata,
      authoritative_text = "Author table containing raw gene counts."
    )
    expect_true(complete$valid, "Complete author table was rejected.")
    expect_true(!incomplete$valid, "Incomplete author table was accepted.")
    mapping <- science$build_sample_mapping(
      colnames(complete$parsed$expr), metadata
    )
    expect_true(
      science$validate_sample_bijection(mapping, metadata)$valid,
      "Route 2 author-table sample bijection failed."
    )
    coverage <- api$audit_mapped_expected_sample_coverage(
      run_gate(gsm34)$expected, mapping, "route2_supplementary_matrix"
    )
    expect_true(coverage$valid, "Route 2 authoritative coverage failed.")

    unique_result <- api$select_unique_validated_supplementary(list(
      complete = complete, incomplete = incomplete
    ))
    multiple_result <- api$select_unique_validated_supplementary(list(
      complete_a = complete, complete_b = complete
    ))
    expect_identical(
      unique_result$status, "accepted",
      "Exactly one valid supplementary table was not accepted."
    )
    expect_true(
      multiple_result$status == "accepted" &&
        is.na(multiple_result$selected_candidate) &&
        identical(
          multiple_result$duplicate_candidates,
          c("complete_a", "complete_b")
        ),
      "Equivalent complete supplementary duplicates were not recorded stably."
    )
    scored_result <- api$select_unique_validated_supplementary(
      list(secondary = complete, primary = complete),
      candidate_scores = c(secondary = 99, primary = 1)
    )
    tied_result <- api$select_unique_validated_supplementary(
      list(first = complete, second = complete),
      candidate_scores = c(first = 35, second = 35)
    )
    expect_true(
      scored_result$status == "accepted" &&
        is.na(scored_result$selected_candidate) &&
        identical(
          sort(scored_result$all_valid_candidates),
          c("primary", "secondary")
        ),
      "Owner B admissible duplicates were not preserved for Owner C."
    )
    expect_true(
      tied_result$status == "accepted" &&
        is.na(tied_result$selected_candidate) &&
        identical(tied_result$duplicate_candidates, c("first", "second")),
      "Equivalent equal-ranked duplicates were not preserved for Owner C."
    )

    processing_entries <- c(
      paste(
        "Raw gene counts: Raw gene counts for all Ensembl genes.",
        "Table created with Salmon."
      ),
      paste(
        "Raw isoform counts: Raw transcript counts.",
        "Table created with RSEM."
      )
    )
    gene_evidence <- science$bind_supplementary_candidate_evidence(
      "study_raw_gene_counts.txt.gz", processing_entries
    )
    isoform_evidence <- science$bind_supplementary_candidate_evidence(
      "study_raw_isoform_counts.txt.gz", processing_entries
    )
    expect_true(
      gene_evidence$candidate_specific &&
        grepl("Salmon", gene_evidence$authoritative_text, fixed = TRUE) &&
        !grepl("isoform", gene_evidence$authoritative_text, ignore.case = TRUE),
      "Gene-count evidence was not bound narrowly to its candidate."
    )
    expect_true(
      isoform_evidence$candidate_specific &&
        grepl("RSEM", isoform_evidence$authoritative_text, fixed = TRUE) &&
        !grepl("Raw gene counts", isoform_evidence$authoritative_text, fixed = TRUE),
      "Candidate-specific metric evidence leaked across files."
    )
    tpm_evidence <- science$bind_supplementary_candidate_evidence(
      "study_TPMs.csv.gz",
      c(
        "Transcripts Per Million (TPM) were calculated.",
        "Raw gene counts: featureCounts output."
      )
    )
    expect_true(
      tpm_evidence$candidate_specific &&
        identical(tpm_evidence$role, "tpm_abundance") &&
        grepl("TPM", tpm_evidence$authoritative_text, fixed = TRUE) &&
        !grepl("featureCounts", tpm_evidence$authoritative_text, fixed = TRUE),
      "TPM file role was not bound narrowly to independent TPM processing evidence."
    )

    ranked_roles <- science$rank_supplementary_files(
      c(
        "study_raw_gene_counts.txt.gz",
        "study_raw_isoform_counts.txt.gz",
        "study_exon_counts.txt.gz",
        "study_intron_counts.txt.gz",
        "study_known_SJ_counts.txt.gz",
        "study_novel_SJ_counts.txt.gz"
      ),
      "rnaseq"
    )
    expect_identical(
      ranked_roles$file_name[[1L]],
      "study_raw_gene_counts.txt.gz",
      "Raw gene counts were not the unique highest-ranked candidate."
    )

    # The approved route contract is expressed over validated outcomes, not
    # callback/state/helper shape.
    select_by_priority <- function(ncbi, supplementary, series_matrix) {
      if (identical(ncbi$outcome, "available")) return("ncbi_geo_uniform_counts")
      if (identical(ncbi$outcome, "blocked")) stop("NCBI_BLOCKED")
      fallback <- identical(ncbi$status, "rejected_incomplete_authoritative_coverage")
      if (identical(supplementary$status, "accepted") &&
          (identical(ncbi$outcome, "unavailable") || fallback)) {
        return("validated_supplementary_table")
      }
      if (identical(supplementary$status, "ambiguous")) stop("MULTIPLE_VALID")
      if (isTRUE(series_matrix)) stop("RNASEQ_SERIES_MATRIX_FORBIDDEN")
      stop("NO_VALIDATED_EXPRESSION_SOURCE")
    }
    expect_identical(
      select_by_priority(
        ncbi = list(outcome = "available", status = "accepted"),
        supplementary = unique_result, series_matrix = TRUE
      ),
      "ncbi_geo_uniform_counts",
      "NCBI did not remain highest priority."
    )
    expect_identical(
      select_by_priority(
        ncbi = list(
          outcome = "rejected",
          status = "rejected_incomplete_authoritative_coverage"
        ),
        supplementary = unique_result, series_matrix = TRUE
      ),
      "validated_supplementary_table",
      "Narrow incomplete-NCBI fallback did not allow independent Route 2."
    )
    expect_error(
      function() select_by_priority(
        ncbi = list(outcome = "unavailable", status = "not_available"),
        supplementary = list(status = "validation_failed"),
        series_matrix = TRUE
      ),
      "Unavailable PR-02/03 still selected RNA-seq Series Matrix."
    )
    expect_error(
      function() select_by_priority(
        ncbi = list(
          outcome = "rejected",
          status = "rejected_incomplete_authoritative_coverage"
        ),
        supplementary = list(status = "validation_failed"),
        series_matrix = TRUE
      ),
      "Incomplete PR-02 with no PR-03 still selected RNA-seq Series Matrix."
    )
    expect_error(
      function() select_by_priority(
        list(outcome = "blocked", status = "coverage_probe_failed"),
        unique_result, TRUE
      ),
      "Blocking NCBI failure incorrectly fell through."
    )
  }
)

run_test(
  "Methods wording covers NCBI, author, Microarray and feature-level-only contexts",
  function() {
    contexts <- list(
      list(
        gse_id = "GSE900101", technology = "rnaseq",
        selected_source = "ncbi_geo_uniform_counts",
        selected_source_name = "NCBI GEO uniformly computed RNA-seq counts",
        expression_scale = "rnaseq_raw_counts",
        geoquery_version = "2.74.0", sample_mapping_complete = TRUE,
        annotation_reference_status = "available",
        annotation_reference_release = "110",
        gene_level_generated = TRUE,
        collapse_methods = c("single_feature", "rnaseq_duplicate_gene_sum"),
        required = c(
          "NCBI GEO uniformly computed RNA-seq counts",
          "raw counts were summed within stable gene identifiers"
        )
      ),
      list(
        gse_id = "GSE900102", technology = "rnaseq",
        selected_source = "validated_supplementary_table",
        selected_source_name = "author_counts.tsv.gz",
        expression_scale = "rnaseq_raw_counts",
        geoquery_version = "2.74.0", sample_mapping_complete = TRUE,
        annotation_reference_status = "available",
        annotation_reference_release = "110",
        gene_level_generated = TRUE, collapse_methods = "single_feature",
        required = c(
          "author-supplied raw gene-count matrix",
          "no duplicate-feature aggregation was required"
        )
      ),
      list(
        gse_id = "GSE900103", technology = "microarray",
        selected_source = "series_matrix", selected_source_name = "GPL900103",
        expression_scale = "microarray_processed_log_like",
        geoquery_version = "2.74.0", sample_mapping_complete = TRUE,
        annotation_reference_status = "available",
        annotation_reference_release = "110",
        gene_level_generated = TRUE,
        collapse_methods = c("single_feature", "microarray_max_mean_probe"),
        required = c(
          "processed GEO Series Matrix", "representative probe"
        )
      ),
      list(
        gse_id = "GSE900104", technology = "rnaseq",
        selected_source = "validated_supplementary_table",
        selected_source_name = "author_tpm.tsv.gz",
        expression_scale = "rnaseq_tpm",
        geoquery_version = "2.74.0", sample_mapping_complete = TRUE,
        annotation_reference_status = "missing",
        annotation_reference_release = "110",
        gene_level_generated = FALSE, collapse_methods = character(),
        required = c(
          "values were retained as TPM",
          "feature-level matrix was retained without gene-level aggregation"
        )
      )
    )
    for (context in contexts) {
      required <- context$required
      context$required <- NULL
      result <- do.call(science$build_methods_draft, context)
      text <- paste(result$readme_lines, collapse = "\n")
      expect_true(
        all(vapply(required, grepl, logical(1), x = text, fixed = TRUE)),
        paste0("Methods wording changed for ", context$gse_id, ".")
      )
      expect_true(
        grepl("Researcher-editable suggested wording", text, fixed = TRUE),
        "Suggested Methods disclaimer is missing."
      )
      expect_identical(result$sentence_count, 3L,
                       "Methods draft exceeded the frozen three-sentence limit.")
      expect_true(grepl("GEO GSM accession", text, fixed = TRUE) &&
                    grepl("No additional normalization or batch correction", text,
                          fixed = TRUE),
                  "Methods draft omitted GSM/unit identity or no-extra-processing claim.")
    }
  }
)

run_test(
  "Run Summary and Review Notes preserve fallback, annotation and gene-level facts",
  function() {
    fallback <- science$build_review_notes(
      technology = "rnaseq", gene_level_generated = TRUE,
      gene_level_features_excluded = 4L,
      annotation_conflict_count = 1L, annotation_ambiguous_count = 2L,
      annotation_unmapped_count = 1L, gene_level_duplicate_groups = 0L,
      collapse_methods = "single_feature",
      source_fallback_from_incomplete_ncbi = TRUE,
      approved_annotation_reference_missing = FALSE
    )
    fallback_text <- paste(fallback$readme_lines, collapse = "\n")
    expect_true(
      grepl(
        "complete authoritative GEO sample roster",
        fallback_text, fixed = TRUE
      ) &&
        identical(fallback$action_required, "Review notes below"),
      "Incomplete-NCBI author fallback Review Note changed."
    )
    missing <- science$build_review_notes(
      technology = "rnaseq", gene_level_generated = FALSE,
      gene_level_features_excluded = 20L,
      annotation_conflict_count = 0L, annotation_ambiguous_count = 0L,
      annotation_unmapped_count = 20L, gene_level_duplicate_groups = 0L,
      collapse_methods = character(),
      source_fallback_from_incomplete_ncbi = FALSE,
      approved_annotation_reference_missing = TRUE
    )
    expect_true(
      grepl(
        "approved fixed annotation reference",
        paste(missing$readme_lines, collapse = "\n"),
        ignore.case = TRUE
      ),
      "Missing-reference Review Note changed."
    )
    no_stable_key <- science$build_review_notes(
      technology = "microarray", gene_level_generated = FALSE,
      gene_level_features_excluded = 3L,
      annotation_conflict_count = 0L, annotation_ambiguous_count = 0L,
      annotation_unmapped_count = 3L, gene_level_duplicate_groups = 0L,
      collapse_methods = character(),
      source_fallback_from_incomplete_ncbi = FALSE,
      approved_annotation_reference_missing = FALSE
    )
    no_stable_key_text <- paste(
      no_stable_key$readme_lines, collapse = "\n"
    )
    expect_true(
      grepl(
        "No source features had an eligible stable gene key",
        no_stable_key_text, fixed = TRUE
      ) &&
        grepl(
          "feature-level outputs were retained",
          no_stable_key_text, fixed = TRUE
        ) &&
        identical(no_stable_key$action_required, "Review notes below"),
      "Available-reference feature-only Review Notes changed."
    )
    expect_true(
      !grepl(
        "reference was not available",
        no_stable_key_text, fixed = TRUE
      ),
      "Available-reference Review Notes incorrectly claim a missing reference."
    )
    no_stable_key_summary <- science$build_run_summary(
      pipeline_version = "0.6.6", run_id = "synthetic_no_stable_key",
      technology = "microarray", selected_source = "series_matrix",
      selected_source_name = "GPL900105",
      expression_scale = "microarray_processed_log_like",
      sample_mapping_complete = TRUE,
      feature_dimensions = c(3L, 3L), gene_dimensions = NULL,
      annotation_reference_status = "available",
      annotation_reference_release = "110",
      action_required = no_stable_key$action_required
    )
    expect_true(
      grepl(
        "Action required | Review notes below",
        paste(no_stable_key_summary$readme_lines, collapse = "\n"),
        fixed = TRUE
      ),
      "Available-reference feature-only action did not point to Review Notes."
    )
    summary <- science$build_run_summary(
      pipeline_version = "0.6.5", run_id = "synthetic",
      technology = "rnaseq", selected_source = "ncbi_geo_uniform_counts",
      selected_source_name = "NCBI GEO uniformly computed RNA-seq counts",
      expression_scale = "rnaseq_raw_counts",
      sample_mapping_complete = TRUE,
      feature_dimensions = c(20L, 3L), gene_dimensions = c(10L, 3L),
      annotation_reference_status = "available",
      annotation_reference_release = "110",
      action_required = FALSE
    )
    summary_text <- paste(summary$readme_lines, collapse = "\n")
    expect_true(
      all(vapply(
        c(
          "Feature-level matrix", "Gene-level matrix",
          "Annotation reference", "Action required"
        ),
        grepl, logical(1), x = summary_text, fixed = TRUE
      )),
      "Run Summary omitted a final fact."
    )
  }
)

run_test(
  "Primary Outputs, Detailed Records, headings and Applicable Limitations stay stable",
  function() {
    paths <- c(
      "Sample metadata" = "01_metadata/GSE900401_sample_metadata.tsv",
      "Sample mapping" = "01_metadata/GSE900401_sample_mapping.tsv",
      "Expression as downloaded" =
        "03_expression/GSE900401_expression_as_downloaded.tsv",
      "Feature annotation" =
        "02_annotation/GSE900401_feature_annotation.tsv",
      "Gene-level expression" =
        "03_expression/GSE900401_expression_gene_level.tsv",
      "Gene annotation" = "02_annotation/GSE900401_gene_annotation.tsv",
      "Visualization matrix" =
        "03_expression/GSE900401_expression_log2_for_visualization.tsv"
    )
    primary <- science$build_primary_output_list(paths)
    detailed <- science$build_detailed_records()
    limitations <- science$build_applicable_limitations(
      technology = "microarray", selected_source = "series_matrix",
      expression_scale = "microarray_processed_log_like",
      gene_level_generated = TRUE, gene_level_features_excluded = 2L,
      scope_report_relative_path =
        "07_reports/SOP_GEO_001_scope_and_limitations.md"
    )
    expect_identical(primary$paths, unname(paths), "Primary output order changed.")
    expect_identical(
      detailed$locations, c("07_reports/", "08_logs/", "09_manifest/"),
      "Detailed Records locations changed."
    )
    gse_manifest <- list(
      gse_id = "GSE900401",
      schema_id = "sop-geo-001/expression-units/1",
      expression_units = list(list(
        unit_id = "GSE900401__EU__0000000000000001",
        route_id = "PR-01", source_id = "geo_series_matrix"
      )),
      terminal_status = "SUCCESS"
    )
    unit_manifest <- list(
      schema_id = "sop-geo-001/expression-units/1",
      gse_id = "GSE900401",
      unit_id = "GSE900401__EU__0000000000000001",
      route_id = "PR-01", source_id = "geo_series_matrix",
      source_display_name = "GPL900401",
      scale_id = "microarray_processed_log_like",
      organism = "Homo sapiens", taxid = 9606L,
      reference_identity = "ensembl-r110-gene-crosswalk-v1/110",
      annotation_level = "gene_level",
      feature_identity_type = "probe_id",
      unit_completeness = "COMPLETE",
      stage4_collapse_method = "microarray_max_mean_probe"
    )
    methods <- science$build_methods_draft(
      "GSE900401", "microarray", "series_matrix", "GPL900401",
      "microarray_processed_log_like", "2.74.0", TRUE,
      "available", "110", TRUE, "microarray_max_mean_probe"
    )
    model <- science$build_stage4_information_view_model(
      gse_manifest, list(unit_manifest),
      next_action = "Review the per-unit facts.",
      methods_sentences = methods$sentences,
      limitations = limitations$limitations,
      navigation = c("gse_manifest.json", "source_manifest.tsv"),
      run_log_path = "08_logs/GSE900401_run.log",
      keep_source_files = TRUE
    )
    readme <- science$render_stage4_readme(model)
    expect_identical(
      unname(readme[grepl("^## ", readme)]),
      c(
        "## Overview", "## Per-unit facts", "## Methods",
        "## Limitations", "## Terminal status", "## Next action"
      ),
      "README heading order changed."
    )
    expect_true(
      identical(limitations$readme_lines[[1L]], "## Applicable Limitations") &&
        length(limitations$readme_lines) > 3L,
      "Applicable Limitations section disappeared."
    )
    estimated_methods <- science$build_methods_draft(
      "GSE900402", "rnaseq", "validated_supplementary_table",
      "synthetic_raw_gene_counts.tsv.gz", "rnaseq_estimated_counts",
      "2.74.0", TRUE, "available", "110", TRUE,
      "rnaseq_duplicate_gene_sum"
    )
    estimated_limitations <- science$build_applicable_limitations(
      technology = "rnaseq",
      selected_source = "validated_supplementary_table",
      expression_scale = "rnaseq_estimated_counts",
      gene_level_generated = TRUE,
      gene_level_features_excluded = 0L,
      scope_report_relative_path =
        "07_reports/SOP_GEO_001_scope_and_limitations.md"
    )
    estimated_text <- paste(
      c(
        estimated_methods$readme_lines,
        estimated_limitations$readme_lines
      ),
      collapse = "\n"
    )
    expect_true(
      all(vapply(
        c(
          "fractional estimated counts",
          "without rounding, log transformation or normalization",
          "estimated counts were summed"
        ),
        grepl, logical(1), x = estimated_text, fixed = TRUE
      )) &&
        identical(
          science$human_readable_expression_scale(
            "rnaseq_estimated_counts"
          ),
          "Estimated counts"
        ),
      "Estimated-count reporting did not preserve its scientific identity."
    )
  }
)

run_test(
  "feature/gene writers enforce the published identifier columns",
  function() {
    root <- tempfile("current_science_writer_")
    dir.create(root)
    on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
    feature <- rbind(f1 = c(s1 = 1, s2 = 2), f2 = c(s1 = 3, s2 = 4))
    feature_path <- file.path(root, "feature.tsv")
    science$write_feature_expression(feature, feature_path, c("sample1", "sample2"))
    expect_identical(
      strsplit(readLines(feature_path, n = 1L), "\t", fixed = TRUE)[[1L]],
      c("feature_row_id", "sample1", "sample2"),
      "Feature expression identifier schema changed."
    )
    gene_expression <- matrix(
      c(5, 6), nrow = 1L,
      dimnames = list("ensembl_gene:ENSG00000141510", c("s1", "s2"))
    )
    gene_annotation <- data.frame(
      gene_key = "ensembl_gene:ENSG00000141510",
      gene_key_namespace = "ensembl_gene",
      gene_key_value = "ENSG00000141510",
      official_gene_symbol = "TP53", gene_symbol = "TP53",
      ensembl_gene_id = "ENSG00000141510", entrez_gene_id = "7157",
      description = "tumor protein p53", mapping_status = "reference_mapped",
      annotation_reference_id = "ensembl-r110-fixture",
      n_source_features = 1L, stringsAsFactors = FALSE
    )
    gene_path <- file.path(root, "gene.tsv")
    science$write_gene_expression(
      gene_expression, gene_annotation, gene_path, c("sample1", "sample2")
    )
    expect_identical(
      strsplit(readLines(gene_path, n = 1L), "\t", fixed = TRUE)[[1L]][1:4],
      c(
        "official_gene_symbol", "entrez_gene_id",
        "ensembl_gene_id", "gene_key"
      ),
      "Gene-level identifier contract changed."
    )
  }
)

run_test(
  "Stage 4 source decision is the exact Owner C fact-scoped route projection",
  function() {
    fact <- list(
      selected_route = "PR-03",
      route_decisions = data.frame(
        priority = 1:3,
        route = c("PR-02", "PR-03", "PR-01"),
        source_type = c(
          "ncbi_geo_uniform_counts", "validated_supplementary_table",
          "series_matrix"
        ),
        availability = c("rejected", "accepted", "unknown"),
        evaluation_authorized = c(TRUE, TRUE, TRUE),
        evaluated = c(TRUE, TRUE, FALSE),
        decision_status = c("not_selected", "selected", "forbidden"),
        selected = c(FALSE, TRUE, FALSE),
        reason_code = c(
          "rejected_incomplete_authoritative_coverage", "accepted",
          "RNASEQ_SERIES_MATRIX_FORBIDDEN"
        ),
        reason = c("incomplete", "validated", "forbidden"),
        stringsAsFactors = FALSE
      ),
      selected_sources = data.frame(
        inventory_provenance = c("inventory:u1", "inventory:u2"),
        stringsAsFactors = FALSE
      )
    )
    a <- science$project_route_source_decisions(
      fact, "Series_SOFT", 2L, "complete"
    )
    b <- science$project_route_source_decisions(
      fact, "contradictory", 999L, "contradictory"
    )
    expect_identical(
      colnames(a),
      c(
        "priority", "source", "available", "attempted", "status",
        "selected", "detail", "inventory_source",
        "supplementary_candidate_count", "inventory_status",
        "selected_candidate_provenance"
      ),
      "Stage 4 changed the 11-column physical schema."
    )
    expect_identical(a[1:7], b[1:7],
                     "Context changed formal Owner C decision fields.")
    expect_identical(a$source, fact$route_decisions$route,
                     "Historical source column does not contain route IDs.")
    expect_true(is.na(a$selected_candidate_provenance[[2L]]),
                "Heterogeneous provenance was concatenated.")
  }
)

cat("\nCurrent scientific/reporting summary\n")
cat("tests_passed=", tests_passed, "/", tests_run, "\n", sep = "")
if (tests_passed != tests_run) {
  cat("CURRENT_SCIENTIFIC_REPORTING_TESTS_FAILED\n")
  quit(save = "no", status = 1L, runLast = FALSE)
}
cat("CURRENT_SCIENTIFIC_REPORTING_TESTS_PASS\n")
