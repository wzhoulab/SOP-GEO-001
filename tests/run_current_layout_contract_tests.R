#!/usr/bin/env Rscript

# Compact Stage 2/3 layout fixtures. These fixtures are local and synthetic;
# they exercise the persisted layout, annotation projection, README renderer,
# inventory and expression-unit manifest closure without running GEO.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) != 1L) stop("Could not resolve layout test path.", call. = FALSE)
repo_root <- normalizePath(file.path(
  dirname(normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)), ".."
), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root, TZ = "UTC")

version <- trimws(readLines("VERSION", warn = FALSE)[[1L]])
pipeline <- new.env(parent = baseenv())
sys.source(paste0("SOP_GEO_001_v", version, ".R"), pipeline)

fail <- function(...) stop(paste0(..., collapse = ""), call. = FALSE)
expect_true <- function(value, message) if (!isTRUE(value)) fail(message)
expect_identical <- function(actual, expected, message) {
  if (!identical(actual, expected)) fail(message)
}
run_test <- function(description, fn) {
  tryCatch({
    fn()
    cat("[PASS] ", description, "\n", sep = "")
  }, error = function(error) {
    cat("[FAIL] ", description, ": ", conditionMessage(error), "\n", sep = "")
    stop(error)
  })
}

top_level <- sprintf("%02d_%s", 0:8, c(
  "source", "metadata", "annotation", "expression", "results", "figures",
  "reports", "logs", "manifest"
))

write_matrix <- function(path, row_ids, samples) {
  values <- matrix(
    seq_len(length(row_ids) * length(samples)), nrow = length(row_ids),
    ncol = length(samples), dimnames = list(row_ids, samples)
  )
  output <- data.frame(feature_row_id = row_ids, values, check.names = FALSE)
  pipeline$stage1_write_tsv(output, path)
  invisible(output)
}

write_gene_matrix <- function(path, gene_keys, samples) {
  values <- matrix(
    seq_len(length(gene_keys) * length(samples)), nrow = length(gene_keys),
    ncol = length(samples), dimnames = list(gene_keys, samples)
  )
  output <- data.frame(
    official_gene_symbol = paste0("SYM", seq_along(gene_keys)),
    entrez_gene_id = NA_character_, ensembl_gene_id = NA_character_,
    gene_key = gene_keys, values, check.names = FALSE
  )
  pipeline$stage1_write_tsv(output, path)
  invisible(output)
}

write_mapping <- function(path, feature_ids, gene_keys, statuses, collapsed) {
  annotation <- data.frame(
    feature_row_id = feature_ids,
    original_feature_id = feature_ids,
    gene_key = gene_keys,
    official_gene_symbol = ifelse(
      is.na(gene_keys), NA_character_, paste0("SYM", gene_keys)
    ),
    mapping_status = statuses,
    annotation_reference_id = "synthetic-reference",
    stringsAsFactors = FALSE
  )
  projection <- pipeline$stage1_resolved_annotation_mapping(annotation, collapsed)
  pipeline$stage1_write_gzip_tsv(projection, path)
  projection
}

write_common_records <- function(root, accession, source_files, gse_manifest) {
  dir.create(file.path(root, "00_source"), recursive = TRUE, showWarnings = FALSE)
  dir.create(file.path(root, "01_metadata"), recursive = TRUE, showWarnings = FALSE)
  dir.create(file.path(root, "02_annotation"), recursive = TRUE, showWarnings = FALSE)
  dir.create(file.path(root, "03_expression"), recursive = TRUE, showWarnings = FALSE)
  dir.create(file.path(root, "04_results"), recursive = TRUE, showWarnings = FALSE)
  dir.create(file.path(root, "05_figures"), recursive = TRUE, showWarnings = FALSE)
  dir.create(file.path(root, "06_reports"), recursive = TRUE, showWarnings = FALSE)
  dir.create(file.path(root, "07_logs"), recursive = TRUE, showWarnings = FALSE)
  dir.create(file.path(root, "08_manifest"), recursive = TRUE, showWarnings = FALSE)
  for (source in source_files) {
    pipeline$stage1_write_tsv(
      data.frame(source = source, stringsAsFactors = FALSE),
      file.path(root, source)
    )
  }
  pipeline$stage1_write_tsv(
    data.frame(gse_id = character(), gsm = character(), stringsAsFactors = FALSE),
    file.path(root, "08_manifest/delivery/gsm_manifest.tsv")
  )
  pipeline$stage1_write_tsv(
    data.frame(
      original_filename = basename(source_files),
      relative_path = source_files, byte_size = NA_integer_, sha256 = NA_character_,
      stringsAsFactors = FALSE
    ),
    file.path(root, "08_manifest/delivery/source_manifest.tsv")
  )
  pipeline$stage1_write_json(
    list(gse_id = accession, schema_id = "sop-geo-001/expression-units/1",
         terminal_status = "SUCCESS", exit_code = 0L, reason_codes = list()),
    file.path(root, "08_manifest/delivery/run_status.json")
  )
  pipeline$stage1_write_json(
    gse_manifest, file.path(root, "08_manifest/delivery/gse_manifest.json")
  )
  writeLines(c(paste0("# ", accession), "", "Synthetic layout fixture."),
             file.path(root, "README.md"), useBytes = TRUE)
  writeLines("SUCCESS", file.path(root, "SUCCESS"), useBytes = TRUE)
  writeLines("synthetic log", file.path(root, "07_logs", paste0(accession, "_run.log")),
             useBytes = TRUE)
}

unit_manifest <- function(accession, unit_id, ordinal, gsm, artifacts, source) {
  list(
    schema_id = "sop-geo-001/expression-units/1", unit_id = unit_id,
    unit_digest_sha256 = paste(rep("a", 64), collapse = ""),
    unit_ordinal = as.integer(ordinal), gse_id = accession,
    organism = "Homo sapiens", taxid = 9606L, assay_class = "rnaseq",
    platform_accession = paste0("GPL", ordinal),
    processing_semantics = "synthetic processed expression",
    experiment_membership_authority = "synthetic_fixture",
    gsm_roster = as.list(gsm), gsm_count = length(gsm), route_id = "PR-03",
    source_id = "validated_author_source",
    source_display_name = "Synthetic author table",
    source_instance_id = paste0("source-", unit_id),
    source_instance_digest_sha256 = paste(rep("b", 64), collapse = ""),
    source_type = "author_source", source_files = as.list(source),
    scale_id = "rnaseq_raw_counts", scale_label = "raw counts",
    source_declared_scale = "raw counts", transform_state = "raw",
    feature_identity_type = "source_feature_id",
    reference_identity = "synthetic-reference/1", annotation_level = "gene_level",
    unit_completeness = "COMPLETE", source_preservation_state = "PRESERVED",
    artifacts = artifacts, stage4_collapse_method = "synthetic_sum",
    stage4_limitation = NA_character_
  )
}

make_single_fixture <- function() {
  root <- tempfile("layout_single_")
  feature <- file.path(root, "03_expression/GSE186775_feature_expression_matrix.tsv")
  gene <- file.path(root, "03_expression/GSE186775_gene_expression_matrix.tsv")
  log2 <- file.path(root, "03_expression/GSE186775_log2_visualization_matrix.tsv")
  annotation <- file.path(root, "02_annotation/resolved_annotation_mapping.tsv.gz")
  write_matrix(feature, c("f1", "f2", "f3"), c("GSM1001", "GSM1002"))
  write_gene_matrix(gene, c("g1", "g2"), c("GSM1001", "GSM1002"))
  write_matrix(log2, c("g1", "g2"), c("GSM1001", "GSM1002"))
  pipeline$stage1_write_tsv(
    data.frame(gsm = c("GSM1001", "GSM1002"), stringsAsFactors = FALSE),
    file.path(root, "02_annotation/sample_identity_map.tsv")
  )
  pipeline$stage1_write_tsv(
    data.frame(relative_path = "00_source/single.tsv", stringsAsFactors = FALSE),
    file.path(root, "02_annotation/source_file_references.tsv")
  )
  collapsed <- list(contributors = data.frame(
    feature_row_id = c("f1", "f2", "f3"),
    contribution_role = c("selected_max_mean_probe", "not_selected_probe", "selected_single_feature"),
    stringsAsFactors = FALSE
  ))
  mapping <- write_mapping(
    annotation, c("f1", "f2", "f3"), c("g1", "g1", "g2"),
    rep("concordant", 3L), collapsed
  )
  artifacts <- list(
    feature_expression_matrix = "03_expression/GSE186775_feature_expression_matrix.tsv",
    gene_expression_matrix = "03_expression/GSE186775_gene_expression_matrix.tsv",
    log2_visualization_matrix = "03_expression/GSE186775_log2_visualization_matrix.tsv",
    sample_identity_map = "02_annotation/sample_identity_map.tsv",
    source_file_references = "02_annotation/source_file_references.tsv",
    resolved_annotation_mapping = "02_annotation/resolved_annotation_mapping.tsv.gz"
  )
  manifest <- unit_manifest(
    "GSE186775", "unit_single", 1L, c("GSM1001", "GSM1002"), artifacts,
    "00_source/single.tsv"
  )
  gse <- list(
    gse_id = "GSE186775", schema_id = "sop-geo-001/expression-units/1",
    authoritative_roster = as.list(c("GSM1001", "GSM1002")),
    in_scope_roster = as.list(c("GSM1001", "GSM1002")), excluded_roster = list(),
    expression_units = list(list(
      unit_id = "unit_single", unit_ordinal = 1L,
      gsm_roster = as.list(c("GSM1001", "GSM1002")), route_id = "PR-03",
      source_id = "validated_author_source", unit_completeness = "COMPLETE"
    )),
    terminal_status = "SUCCESS", exit_code = 0L, reason_codes = list(),
    source_inventory = "08_manifest/delivery/source_manifest.tsv",
    provenance = list(
      gsm_manifest = "08_manifest/delivery/gsm_manifest.tsv",
      unit_manifest = "02_annotation/unit_manifest.json"
    )
  )
  write_common_records(root, "GSE186775", "00_source/single.tsv", gse)
  pipeline$stage1_write_json(manifest, file.path(root, "02_annotation/unit_manifest.json"))
  inventory_path <- file.path(root, "08_manifest/GSE186775_artifact_inventory.tsv")
  inventory <- pipeline$build_artifact_inventory(
    root, "GSE186775", "SUCCESS", inventory_path,
    data.frame(
      relative_path = c(
        "03_expression/GSE186775_feature_expression_matrix.tsv",
        "03_expression/GSE186775_gene_expression_matrix.tsv",
        "03_expression/GSE186775_log2_visualization_matrix.tsv"
      ), rows = c(3L, 2L, 2L), columns = c(2L, 2L, 2L),
      data_level = c("feature", "gene", "gene"),
      expression_scale = c("rnaseq_raw_counts", "rnaseq_raw_counts", "log2_visualization_copy"),
      stringsAsFactors = FALSE
    )
  )
  pipeline$stage1_write_tsv(inventory, inventory_path)
  list(root = root, gse = gse, manifest = manifest, inventory = inventory, mapping = mapping)
}

make_multi_fixture <- function() {
  root <- tempfile("layout_multi_")
  units <- c("unit_gene", "unit_feature")
  source_files <- c("00_source/unit_gene.tsv", "00_source/unit_feature.tsv")
  artifacts <- list(
    list(
      feature_expression_matrix = "03_expression/unit_gene__feature_expression_matrix.tsv",
      gene_expression_matrix = "03_expression/unit_gene__gene_expression_matrix.tsv",
      log2_visualization_matrix = "03_expression/unit_gene__log2_visualization_matrix.tsv",
      sample_identity_map = "02_annotation/unit_gene/sample_identity_map.tsv",
      source_file_references = "02_annotation/unit_gene/source_file_references.tsv",
      resolved_annotation_mapping = "02_annotation/unit_gene/resolved_annotation_mapping.tsv.gz"
    ),
    list(
      feature_expression_matrix = "03_expression/unit_feature__feature_expression_matrix.tsv",
      log2_visualization_matrix = "03_expression/unit_feature__log2_visualization_matrix.tsv",
      sample_identity_map = "02_annotation/unit_feature/sample_identity_map.tsv",
      source_file_references = "02_annotation/unit_feature/source_file_references.tsv",
      resolved_annotation_mapping = "02_annotation/unit_feature/resolved_annotation_mapping.tsv.gz"
    )
  )
  for (i in seq_along(units)) {
    dir.create(file.path(root, "02_annotation", units[[i]]), recursive = TRUE)
    samples <- paste0("GSM", 2000 + (i - 1L) * 2L + 1:2)
    feature_path <- file.path(root, artifacts[[i]]$feature_expression_matrix)
    write_matrix(feature_path, c("f1", "f2"), samples)
    log2_path <- file.path(root, artifacts[[i]]$log2_visualization_matrix)
    write_matrix(log2_path, c("f1", "f2"), samples)
    pipeline$stage1_write_tsv(
      data.frame(gsm = samples, stringsAsFactors = FALSE),
      file.path(root, artifacts[[i]]$sample_identity_map)
    )
    pipeline$stage1_write_tsv(
      data.frame(relative_path = source_files[[i]], stringsAsFactors = FALSE),
      file.path(root, artifacts[[i]]$source_file_references)
    )
    mapping <- write_mapping(
      file.path(root, artifacts[[i]]$resolved_annotation_mapping),
      c("f1", "f2"), c("g1", "g2"), rep("concordant", 2L), NULL
    )
    if (i == 1L) write_gene_matrix(
      file.path(root, artifacts[[i]]$gene_expression_matrix), c("g1", "g2"), samples
    )
  }
  manifests <- list(
    unit_manifest("GSE990002", "unit_gene", 1L, c("GSM2001", "GSM2002"), artifacts[[1L]], source_files[[1L]]),
    unit_manifest("GSE990002", "unit_feature", 2L, c("GSM2003", "GSM2004"), artifacts[[2L]], source_files[[2L]])
  )
  gse <- list(
    gse_id = "GSE990002", schema_id = "sop-geo-001/expression-units/1",
    authoritative_roster = as.list(c("GSM2001", "GSM2002", "GSM2003", "GSM2004")),
    in_scope_roster = as.list(c("GSM2001", "GSM2002", "GSM2003", "GSM2004")),
    excluded_roster = list(), expression_units = list(
      list(unit_id = "unit_gene", unit_ordinal = 1L, gsm_roster = as.list(c("GSM2001", "GSM2002")), route_id = "PR-03", source_id = "validated_author_source", unit_completeness = "COMPLETE"),
      list(unit_id = "unit_feature", unit_ordinal = 2L, gsm_roster = as.list(c("GSM2003", "GSM2004")), route_id = "PR-03", source_id = "validated_author_source", unit_completeness = "COMPLETE")
    ),
    terminal_status = "SUCCESS", exit_code = 0L, reason_codes = list(),
    source_inventory = "08_manifest/delivery/source_manifest.tsv",
    provenance = list(
      gsm_manifest = "08_manifest/delivery/gsm_manifest.tsv",
      units_directory = "02_annotation"
    )
  )
  write_common_records(root, "GSE990002", source_files, gse)
  for (i in seq_along(manifests)) {
    pipeline$stage1_write_json(
      manifests[[i]], file.path(root, "02_annotation", units[[i]], "unit_manifest.json")
    )
  }
  inventory_path <- file.path(root, "08_manifest/GSE990002_artifact_inventory.tsv")
  matrix_paths <- c(
    "03_expression/unit_gene__feature_expression_matrix.tsv",
    "03_expression/unit_gene__gene_expression_matrix.tsv",
    "03_expression/unit_gene__log2_visualization_matrix.tsv",
    "03_expression/unit_feature__feature_expression_matrix.tsv",
    "03_expression/unit_feature__log2_visualization_matrix.tsv"
  )
  inventory <- pipeline$build_artifact_inventory(
    root, "GSE990002", "SUCCESS", inventory_path,
    data.frame(
      relative_path = matrix_paths, rows = c(2L, 2L, 2L, 2L, 2L),
      columns = rep(2L, 5L), data_level = c("feature", "gene", "gene", "feature", "feature"),
      expression_scale = c(rep("rnaseq_raw_counts", 2L), "log2_visualization_copy", "rnaseq_raw_counts", "log2_visualization_copy"),
      stringsAsFactors = FALSE
    )
  )
  pipeline$stage1_write_tsv(inventory, inventory_path)
  list(root = root, gse = gse, manifests = manifests, inventory = inventory)
}

run_test("verified runtime and clean dependency child use installed runtime", function() {
  captured <- pipeline$capture_current_runtime(tempdir())
  expect_identical(captured$filename, paste0("SOP_GEO_001_v", version, ".R"),
                   "Runtime capture changed the active entrypoint.")
  expect_true(
    !any(grepl("04_scripts", unlist(captured, use.names = FALSE), fixed = TRUE)),
    "Runtime capture still exposes an output runtime copy."
  )
  worker <- pipeline$run_dependency_worker(
    "probe", list(packages = character(), library_paths = character()),
    file.path(repo_root, paste0("SOP_GEO_001_v", version, ".R"))
  )
  expect_true(
    identical(worker$status, 0L) && isTRUE(worker$result$ok),
    "Clean dependency child did not run from the verified installed runtime."
  )
})

run_test("single-unit final layout and compressed mapping", function() {
  fixture <- make_single_fixture()
  on.exit(unlink(fixture$root, recursive = TRUE, force = TRUE), add = TRUE)
  closure <- pipeline$validate_stage4_manifest_closure(
    fixture$root, fixture$gse, list(fixture$manifest), fixture$inventory$relative_path
  )
  expect_identical(closure$expected_unit_ids, "unit_single", "Single unit closure changed.")
  expect_identical(
    colnames(fixture$mapping), c("feature_row_id", "source_feature_id", "gene_key", "gene_symbol", "mapping_status", "mapping_basis", "collapse_disposition", "reason_code"),
    "Resolved mapping field order changed."
  )
  observed <- utils::read.delim(
    gzfile(file.path(fixture$root, "02_annotation/resolved_annotation_mapping.tsv.gz")),
    stringsAsFactors = FALSE, check.names = FALSE
  )
  expect_identical(observed$feature_row_id, c("f1", "f2", "f3"), "Mapping does not cover feature rows once.")
  expect_identical(
    sort(observed$gene_key[observed$collapse_disposition == "contributed"]), c("g1", "g2"),
    "Contributed gene keys do not match the gene matrix."
  )
  gene_matrix <- utils::read.delim(
    file.path(fixture$root, "03_expression/GSE186775_gene_expression_matrix.tsv"),
    stringsAsFactors = FALSE, check.names = FALSE
  )
  expect_identical(
    gene_matrix$gene_key,
    sort(observed$gene_key[observed$collapse_disposition == "contributed"]),
    "Gene matrix rows do not match contributed mapping keys."
  )
  expected_basenames <- c(
    "GSE186775_feature_expression_matrix.tsv",
    "GSE186775_gene_expression_matrix.tsv",
    "GSE186775_log2_visualization_matrix.tsv"
  )
  observed_matrix_paths <- fixture$inventory$relative_path[
    fixture$inventory$data_level %in% c("feature", "gene", "NA")
  ]
  expect_identical(sort(basename(observed_matrix_paths)), sort(expected_basenames),
                   "Single-platform matrix basenames are not accession-prefixed.")
  expect_true(!any(file.exists(file.path(
    fixture$root, "03_expression",
    c("feature_expression_matrix.tsv", "gene_expression_matrix.tsv",
      "log2_visualization_matrix.tsv")
  ))), "Legacy unprefixed single-platform matrix was published.")
  expected_sha <- fixture$inventory$sha256[match(
    observed_matrix_paths, fixture$inventory$relative_path
  )]
  actual_sha <- vapply(
    observed_matrix_paths,
    function(path) pipeline$sha256_file_machine(file.path(fixture$root, path)),
    character(1)
  )
  expect_identical(unname(actual_sha), unname(expected_sha),
                   "Single-platform matrix checksums are not closed.")
  expect_true(!dir.exists(file.path(fixture$root, "units")) &&
                !dir.exists(file.path(fixture$root, "04_scripts")),
              "Legacy unit or runtime directory was persisted.")
  expect_true(
    !any(grepl("matrix|provenance|collapse|feature_annotation|gene_annotation|sample_metadata",
               list.files(file.path(fixture$root, "02_annotation"), recursive = TRUE))),
    "Single-unit annotation evidence contains an expression or deprecated sidecar."
  )
  expect_identical(sort(list.dirs(fixture$root, recursive = FALSE, full.names = FALSE)), top_level,
                   "Single-unit top-level numbering is not continuous.")
  view <- pipeline$build_stage4_information_view_model(
    fixture$gse, list(fixture$manifest), next_action = "Review outputs.",
    methods_sentences = "Synthetic fixture only.", navigation = fixture$manifest$artifacts
  )
  readme <- paste(pipeline$render_stage4_readme(view), collapse = "\n")
  expect_true(grepl("03_expression/GSE186775_gene_expression_matrix.tsv", readme, fixed = TRUE),
              "Single-unit README did not recommend the gene matrix.")
  expect_true(grepl("readable column headers may use GEO sample titles", readme,
                   fixed = TRUE),
              "README must distinguish readable headers from canonical GSM identity.")
  expect_true(!grepl("Columns are canonical GSM accessions", readme, fixed = TRUE) &&
                !grepl("Matrix columns are canonical GSMs", readme, fixed = TRUE),
              "README must not claim that every rendered matrix header is a GSM.")
})

run_test("multi-unit final layout, feature-only unit and README recommendations", function() {
  fixture <- make_multi_fixture()
  on.exit(unlink(fixture$root, recursive = TRUE, force = TRUE), add = TRUE)
  closure <- pipeline$validate_stage4_manifest_closure(
    fixture$root, fixture$gse, fixture$manifests, fixture$inventory$relative_path
  )
  expect_identical(closure$expected_unit_ids, c("unit_feature", "unit_gene"),
                   "Multi-unit closure did not use stable unit IDs.")
  expression_files <- list.files(file.path(fixture$root, "03_expression"))
  expect_true(
    all(grepl("^unit_(gene|feature)__", expression_files)) &&
      !any(grepl("combined|source_wide|GSE990002", expression_files)),
    "Multi-unit expression names include a projection or unstable prefix."
  )
  expect_true(
    !any(grepl("matrix|provenance|collapse|feature_annotation|gene_annotation|sample_metadata", list.files(
      file.path(fixture$root, "02_annotation"), recursive = TRUE
    ), ignore.case = TRUE)),
    "Annotation evidence contains an expression or deprecated sidecar."
  )
  expect_true(
    file.exists(file.path(fixture$root, "03_expression/unit_gene__gene_expression_matrix.tsv")) &&
      !file.exists(file.path(fixture$root, "03_expression/unit_feature__gene_expression_matrix.tsv")),
    "Feature-only unit received a gene placeholder."
  )
  expect_true(
    !dir.exists(file.path(fixture$root, "03_expression/units")) &&
      !dir.exists(file.path(fixture$root, "04_scripts")) &&
      !dir.exists(file.path(fixture$root, "units")),
    "Legacy multi-unit directories were persisted."
  )
  for (manifest in fixture$manifests) {
    unit_dir <- file.path(fixture$root, "02_annotation", manifest$unit_id)
    expect_true(file.exists(file.path(unit_dir, "resolved_annotation_mapping.tsv.gz")),
                "Unit mapping evidence is not directly under 02_annotation/<unit_id>.")
    artifact_paths <- unlist(manifest$artifacts, use.names = FALSE)
    expect_true(
      all(file.exists(file.path(fixture$root, artifact_paths))),
      "Unit manifest does not point to existing project-relative artifacts."
    )
  }
  view <- pipeline$build_stage4_information_view_model(
    fixture$gse, fixture$manifests, next_action = "Review each unit.",
    methods_sentences = "Synthetic fixture only.",
    limitations = "Expression units cannot be automatically combined into a GSE-wide matrix.",
    navigation = unlist(lapply(fixture$manifests, function(manifest) manifest$artifacts))
  )
  readme <- paste(pipeline$render_stage4_readme(view), collapse = "\n")
  expect_true(grepl("unit_gene", readme, fixed = TRUE) && grepl("unit_feature", readme, fixed = TRUE),
              "Multi-unit README omitted a unit.")
  expect_true(grepl("unit_gene__gene_expression_matrix.tsv", readme, fixed = TRUE) &&
                grepl("unit_feature__feature_expression_matrix.tsv", readme, fixed = TRUE),
              "Multi-unit README recommendations are not unit-local.")
  expect_true(grepl("cannot be automatically combined", readme, fixed = TRUE),
              "Multi-unit README omitted the no-merge guidance.")
})

run_test("Run README projects delivered scope, scale and check facts", function() {
  manifest <- unit_manifest(
    "GSE186775", "unit_single", 1L, c("GSM9001", "GSM9002"),
    list(
      feature_expression_matrix =
        "03_expression/GSE186775_feature_expression_matrix.tsv",
      gene_expression_matrix =
        "03_expression/GSE186775_gene_expression_matrix.tsv",
      sample_identity_map = "02_annotation/sample_identity_map.tsv"
    ),
    "00_source/single.tsv"
  )
  manifest$scale_id <- "rnaseq_tpm"
  manifest$scale_label <- "TPM"
  gse <- list(
    gse_id = "GSE186775", schema_id = "sop-geo-001/expression-units/1",
    authoritative_roster = as.list(c("GSM9001", "GSM9002", "GSM9003")),
    in_scope_roster = as.list(c("GSM9001", "GSM9002")),
    excluded_roster = as.list("GSM9003"),
    expression_units = list(list(
      unit_id = "unit_single", unit_ordinal = 1L,
      gsm_roster = as.list(c("GSM9001", "GSM9002")), route_id = "PR-03",
      source_id = "validated_author_source", unit_completeness = "COMPLETE"
    )),
    terminal_status = "SUCCESS", exit_code = 0L, reason_codes = list(),
    gse_completeness = list(
      state = "COMPLETE", authoritative_count = 3L, in_scope_count = 2L,
      excluded_count = 1L, delivered_count = 2L
    )
  )
  checks <- data.frame(
    check_id = c("RUN_COMPLETION", "SAMPLE_MAPPING"),
    status = c("PASS", "PASS"),
    note = c("Recorded check.", "Every expression sample mapped."),
    stringsAsFactors = FALSE
  )
  view <- pipeline$build_stage4_information_view_model(
    gse, list(manifest), next_action = "Review the Run summary.",
    methods_sentences = c("First sentence.", "Second sentence."),
    limitations = "TPM values were retained as deposited.",
    checks = checks,
    run_identity = list(
      run_id = "20260101T000000Z_pid1", run_date = "2026-01-01 00:00 UTC"
    )
  )
  readme <- paste(pipeline$render_stage4_readme(view), collapse = "\n")
  expected_headings <- c(
    "## 1. Run summary", "## 2. Methods draft", "## 3. Key outputs",
    "## 4. Next steps", "## 5. Inputs and task scope",
    "## 6. Processing and interpretation", "## 7. Checks and limitations"
  )
  expect_identical(
    unname(vapply(
      expected_headings,
      function(heading) grepl(heading, readme, fixed = TRUE),
      logical(1)
    )),
    rep(TRUE, length(expected_headings)),
    "Run README omitted an adopted section"
  )
  expect_true(
    grepl("2 of 2 in-scope samples delivered", readme, fixed = TRUE),
    "Run README omitted the delivered coverage"
  )
  expect_true(grepl("TPM (rnaseq_tpm)", readme, fixed = TRUE),
              "Run README omitted the labelled expression scale")
  expect_true(grepl("Recommended gene-level matrix", readme, fixed = TRUE) &&
                grepl("Start here", readme, fixed = TRUE),
              "Run README omitted the recommended matrix")
  expect_true(grepl("| Workflow completion | Passed |", readme, fixed = TRUE),
              "Run README omitted a performed check")
  expect_true(grepl("| Excluded before selection | 1 sample |", readme,
                    fixed = TRUE),
              "Run README omitted the excluded scope")

  stopped <- pipeline$build_stage4_information_view_model(
    list(
      gse_id = "GSE186775", schema_id = "sop-geo-001/expression-units/1",
      expression_units = list(), terminal_status = "STOPPED_FOR_REVIEW"
    ),
    list(),
    terminal_reason_codes = "SCIENTIFIC_REVIEW_REQUIRED",
    next_action = "Complete the requested scientific review before rerunning.",
    methods_sentences = character(),
    limitations = "Actual error: synthetic review stop.",
    terminal_context = list(
      failure_stage = "SCIENTIFIC_REVIEW",
      failure_reason_code = "SCIENTIFIC_REVIEW_REQUIRED",
      reason_text = "Synthetic review stop.",
      actual_error = "synthetic review stop"
    ),
    run_identity = list(run_id = "20260101T000000Z_pid2")
  )
  stopped_readme <- paste(
    pipeline$render_stage4_readme(stopped), collapse = "\n"
  )
  expect_true(grepl(
    "No Methods draft is provided because this run produced no accepted scientific result.",
    stopped_readme, fixed = TRUE
  ), "stopped Run README invented a Methods draft")
  expect_true(grepl("No key output table is provided", stopped_readme,
                    fixed = TRUE),
              "stopped Run README advertised a deliverable")
  expect_true(!grepl("Start here", stopped_readme, fixed = TRUE),
              "stopped Run README advertised a result path")
  expect_true(grepl("SOP-GEO-001 --doctor", stopped_readme, fixed = TRUE),
              "stopped Run README omitted the Doctor next action")
})

run_test("Stage 4 owner-C source binding validator is present and enforced", function() {
  expect_true(
    exists(
      "validate_stage4_owner_c_source_bindings",
      envir = pipeline, inherits = FALSE
    ) && is.function(pipeline$validate_stage4_owner_c_source_bindings),
    "Stage 4 owner-C source binding validator is missing from the loaded engine"
  )
  engine_lines <- readLines(
    paste0("SOP_GEO_001_v", version, ".R"), warn = FALSE
  )
  call_lines <- grep(
    "validate_stage4_owner_c_source_bindings\\(", engine_lines, value = TRUE
  )
  expect_true(
    length(call_lines) >= 2L,
    "the production owner-C source binding calls are missing from the engine"
  )
  fixture <- make_single_fixture()
  on.exit(unlink(fixture$root, recursive = TRUE, force = TRUE), add = TRUE)
  route_fact <- list(
    selected_sources = data.frame(
      unit_id = "unit_single", source_sha256 = NA_character_,
      stringsAsFactors = FALSE
    ),
    selected_route = "PR-03",
    publication_source_id = "validated_author_source"
  )
  source_manifest <- data.frame(
    sha256 = "b", scientific_state = "SELECTED_CONSTITUENT",
    stringsAsFactors = FALSE
  )
  expect_identical(
    pipeline$validate_stage4_owner_c_source_bindings(
      route_fact, fixture$gse, list(fixture$manifest), source_manifest
    ),
    TRUE,
    "a valid owner-C source binding was rejected"
  )

  bad_route <- route_fact
  bad_route$selected_route <- "PR-01"
  error <- tryCatch(
    pipeline$validate_stage4_owner_c_source_bindings(
      bad_route, fixture$gse, list(fixture$manifest), source_manifest
    ),
    error = identity
  )
  expect_true(
    inherits(error, "error") &&
      grepl("route/source facts disagree", conditionMessage(error),
            fixed = TRUE),
    "a route/source mismatch was not rejected"
  )

  bad_source <- route_fact
  bad_source$selected_sources$source_sha256 <- "c"
  error <- tryCatch(
    pipeline$validate_stage4_owner_c_source_bindings(
      bad_source, fixture$gse, list(fixture$manifest), source_manifest
    ),
    error = identity
  )
  expect_true(
    inherits(error, "error") &&
      grepl("does not match one retained source", conditionMessage(error),
            fixed = TRUE),
    "a selected source that is not a retained constituent was not rejected"
  )
})

cat("CURRENT_LAYOUT_CONTRACT_TESTS_PASS\n")
