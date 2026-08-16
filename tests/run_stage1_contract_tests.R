#!/usr/bin/env Rscript

# Frozen Stage 1 acceptance matrix. Synthetic fixtures only; no network.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root)

api <- new.env(parent = baseenv())
sys.source("SOP_GEO_001_v0.9.0.R", envir = api)
sys.source("tests/lib/stage1_contract_helpers.R", envir = api)
tests_run <- 0L
tests_passed <- 0L

fail <- function(...) stop(paste0(..., collapse = ""), call. = FALSE)
expect_true <- function(value, message) if (!isTRUE(value)) fail(message)
expect_identical <- function(actual, expected, message) {
  if (!identical(actual, expected)) {
    fail(message, "\nExpected: ", paste(capture.output(str(expected)), collapse = " "),
         "\nActual: ", paste(capture.output(str(actual)), collapse = " "))
  }
}
expect_error_code <- function(fn, code) {
  error <- tryCatch({ fn(); NULL }, error = identity)
  expect_true(inherits(error, "sop_geo_scientific_review_stop"),
              paste0("Expected scientific review for ", code, "."))
  expect_identical(error$reason_code, code, "Scientific reason code changed.")
}
run_test <- function(id, description, fn) {
  tests_run <<- tests_run + 1L
  passed <- tryCatch({ fn(); TRUE }, error = function(e) {
    cat("[FAIL] ", id, " ", description, ": ", conditionMessage(e), "\n", sep = "")
    FALSE
  })
  if (passed) {
    tests_passed <<- tests_passed + 1L
    cat("[PASS] ", id, " ", description, "\n", sep = "")
  }
}

gsm <- function(n, offset = 0L) sprintf("GSM%07d", seq_len(n) + offset)
matrix_fixture <- function(samples, values = NULL, features = c("ENSG1", "ENSG2")) {
  if (is.null(values)) values <- seq_len(length(features) * length(samples))
  matrix(values, nrow = length(features), dimnames = list(features, samples))
}
candidate <- function(id, samples, scale = "raw_counts", transform = "none",
                      features = c("ENSG1", "ENSG2"), values = NULL,
                      reference = "GRCh38/Ensembl110", processing = "same") {
  list(
    source_id = id, source_url = paste0("https://example.org/", id),
    member_path = id, file_sha256 = api$stage1_sha256_text(id),
    matrix = matrix_fixture(samples, values, features), scale_id = scale,
    transform_state = transform, feature_identity_type = "ensembl_gene_id",
    reference_identity = reference, processing_semantics = processing
  )
}
review <- function(code) api$new_stage1_review_condition(code, code)

run_test("S1-SYN-01", "single PR-01 unit and legacy view", function() {
  route <- api$stage1_route_decision("microarray", TRUE, FALSE, FALSE)
  expect_identical(route$route_id, "PR-01", "Microarray route changed.")
  expect_true(route$legacy_compatible, "Single complete PR-01 lost legacy view.")
})

run_test("S1-SYN-02", "single complete PR-02 unit", function() {
  samples <- gsm(3)
  route <- api$stage1_route_decision("rnaseq", FALSE, TRUE, TRUE)
  expect_identical(route$route_id, "PR-02", "Complete NCBI counts were not selected.")
  expect_true(all(matrix_fixture(samples) == round(matrix_fixture(samples))),
              "Integer fixture changed.")
})

run_test("S1-SYN-03", "PR-02 incomplete to complete PR-03", function() {
  route <- api$stage1_route_decision("rnaseq", FALSE, FALSE, TRUE,
                                     ncbi_status = "incomplete")
  expect_identical(route$route_id, "PR-03", "Complete author fallback was not selected.")
  expect_true(!route$mix_sources, "Fallback mixed NCBI and author columns.")
})

run_test("S1-SYN-04", "two platforms form two complete units", function() {
  samples <- gsm(4)
  units <- api$stage1_build_expression_units(
    "GSE900001", samples,
    data.frame(gsm = samples, platform_accession = rep(c("GPL1", "GPL2"), each = 2),
               experiment_id = rep(c("EXP1", "EXP2"), each = 2), stringsAsFactors = FALSE)
  )
  expect_identical(length(units), 2L, "Two platforms did not produce two units.")
  api$stage1_validate_partition(samples, lapply(units, `[[`, "gsm_roster"))
})

run_test("S1-SYN-05", "same GPL explicit experiments remain separate", function() {
  samples <- gsm(4)
  units <- api$stage1_build_expression_units(
    "GSE900002", samples,
    data.frame(gsm = samples, platform_accession = "GPL1",
               experiment_id = rep(c("EXP_A", "EXP_B"), each = 2), stringsAsFactors = FALSE)
  )
  expect_identical(length(units), 2L, "Same-GPL experiments were merged.")
  soft_metadata <- data.frame(
    geo_accession = samples, platform_id = "GPL1",
    organism_ch1 = "Homo sapiens",
    data_processing = rep(c("reference A; experiment A", "reference A; experiment B"), each = 2),
    stringsAsFactors = FALSE
  )
  soft_units <- api$stage1_partition_soft_metadata(
    "GSE900002", samples, soft_metadata
  )
  expect_identical(length(soft_units), 2L,
                   "Complete SOFT processing semantics did not preserve experiments.")
})

run_test("S1-SYN-06", "compatible GSM shards assemble by columns", function() {
  samples <- gsm(4)
  result <- api$stage1_resolve_unit_source(
    samples, list(candidate("a", samples[1:2]), candidate("b", samples[3:4],
      values = 5:8)))
  expect_identical(colnames(result$matrix), sort(samples), "Assembly column order changed.")
  expected <- cbind(matrix_fixture(samples[1:2]),
                    matrix_fixture(samples[3:4], 5:8))[, sort(samples)]
  storage.mode(expected) <- "numeric"
  expect_identical(unname(result$matrix[, sort(samples)]), unname(expected),
                   "Assembly values changed.")
})

run_test("S1-SYN-07", "equivalent complete duplicates deduplicate stably", function() {
  samples <- gsm(2)
  a <- candidate("z", samples)
  b <- candidate("a", samples)
  result <- api$stage1_resolve_unit_source(samples, list(a, b))
  expect_identical(result$canonical_source$source_id, "a", "Duplicate choice is not stable.")
  expect_identical(sort(result$duplicate_source_ids), c("a", "z"),
                   "Duplicate provenance is incomplete.")
})

run_test("S1-SYN-08", "direct GSM headers become canonical", function() {
  mapped <- api$stage1_map_sample_headers(c("case_gsm12", "GSM13"),
                                          data.frame(geo_accession = c("GSM12", "GSM13")))
  expect_identical(mapped$gsm, c("GSM12", "GSM13"), "Direct GSM mapping changed.")
  expect_true(all(mapped$identity_method == "direct_gsm_token"),
              "Direct mapping did not take priority.")
})

run_test("S1-SYN-09", "global strict metadata bijection is auditable", function() {
  metadata <- data.frame(geo_accession = gsm(3),
                         title = c("alpha: control", "beta: treated", "gamma: recovery"),
                         stringsAsFactors = FALSE)
  mapped <- api$stage1_map_sample_headers(c(" alpha ", "BETA", "gamma"), metadata)
  expect_identical(mapped$gsm, gsm(3), "Strict global bijection changed.")
  expect_true(length(unique(mapped$identity_field)) == 1L &&
                mapped$identity_field[[1L]] == "title",
              "Mapping mixed metadata fields.")
})

run_test("S1-SYN-10", "source bytes and row-column linkage are preserved", function() {
  root <- tempfile("stage1_source_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  input <- file.path(root, "input.tsv")
  writeBin(charToRaw("feature\talias_b\talias_a\nF2\t2\t1\nF1\t4\t3\n"), input)
  before <- api$sha256_file_machine(input)
  record <- api$stage1_preserve_source_file(input, file.path(root, "preserved"),
                                            "https://example.org/input.tsv")
  expect_identical(api$sha256_file_machine(record$preserved_path), before,
                   "Preserved source bytes changed.")
  expect_identical(record$byte_size, file.info(input)$size,
                   "Preserved source size changed.")
})

run_test("S1-SYN-11", "multi-unit schema and stable keys", function() {
  a <- api$stage1_unit_identity("GSE900003", c("GSM2", "gsm1"))
  b <- api$stage1_unit_identity("GSE900003", c("GSM1", "GSM2"))
  expect_identical(a, b, "Unit identity depends on order or case.")
  expect_true(grepl("^GSE900003__EU__[0-9a-f]{16}$", a$unit_id),
              "Stable unit ID format changed.")
  expect_identical(api$STAGE1_SCHEMA_ID, "sop-geo-001/expression-units/1",
                   "Schema identity changed.")
  root <- tempfile("stage1_multi_schema_")
  dir.create(file.path(root, "00_source"), recursive = TRUE)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  source <- file.path(root, "00_source", "counts.tsv")
  writeBin(charToRaw("feature\tGSM1\tGSM2\nENSG1\t1\t2\n"), source)
  common_annotation <- file.path(root, "annotation.tsv")
  common_provenance <- file.path(root, "provenance.tsv")
  writeLines("feature\tgene\nENSG1\tENSG1", common_annotation)
  writeLines("feature\tsource\nENSG1\tcounts.tsv", common_provenance)
  membership <- list(
    valid = TRUE,
    occurrences = api$make_gsm_occurrences(
      c("GSM1", "GSM2"), "Series_SOFT_header", "expected"
    )
  )
  metadata <- data.frame(
    geo_accession = c("GSM1", "GSM2"), platform_id = "GPL1",
    title = "RNA-seq expression", library_strategy_ch1 = "RNA-Seq",
    library_source_ch1 = "TRANSCRIPTOMIC",
    library_selection_ch1 = "cDNA", organism_ch1 = "Homo sapiens",
    experiment_id = c("EXP1", "EXP2"),
    data_processing = c("experiment 1", "experiment 2"),
    stringsAsFactors = FALSE
  )
  population_facts <- api$derive_authoritative_population_facts(
    "series_soft_membership", "GSE900003", membership, metadata
  )
  unit_bundle <- api$construct_authoritative_expression_unit_facts(
    population_facts, "GSE900003", metadata
  )
  units <- unit_bundle$units
  for (i in seq_along(units)) {
    role_root <- file.path(root, paste0("roles", i))
    dir.create(role_root)
    feature <- file.path(role_root, "feature.tsv")
    metadata <- file.path(role_root, "metadata.tsv")
    identity_map <- file.path(role_root, "identity.tsv")
    writeLines(paste0("feature_row_id\t", units[[i]]$gsm_roster,
                      "\nENSG1\t", i), feature)
    writeLines(paste0("geo_accession\n", units[[i]]$gsm_roster), metadata)
    writeLines(paste0("original_header\tgsm\n", units[[i]]$gsm_roster,
                      "\t", units[[i]]$gsm_roster), identity_map)
    units[[i]]$processing_semantics <- paste0("experiment ", i)
    units[[i]]$role_paths <- list(
      feature_level_matrix = feature, sample_metadata = metadata,
      sample_identity_map = identity_map, feature_annotation = common_annotation,
      provenance = common_provenance, gene_level_matrix = NA_character_
    )
    units[[i]]$organism <- "Homo sapiens"
    units[[i]]$taxid <- 9606L
    units[[i]]$route_id <- "PR-02"
    units[[i]]$source_id <- "ncbi_geo_uniform_counts"
    units[[i]]$source_display_name <-
      "NCBI GEO uniformly computed RNA-seq counts"
    units[[i]]$scale <- list(
      scale_id = "raw_counts", scale_label = "Raw counts",
      source_declared_wording = "raw counts", transform_state = "none"
    )
    units[[i]]$feature_identity_type <- "ensembl_gene_id"
    units[[i]]$reference_identity <- "GRCh38"
    units[[i]]$annotation_level <- "gene_level"
    units[[i]]$annotation_reference_status <- "AVAILABLE"
    units[[i]]$annotation_reference_id <-
      "ensembl-r110-gene-crosswalk-v1"
    units[[i]]$annotation_reference_release <- "110"
  }
  mapping <- data.frame(
    expression_column = c("GSM1", "GSM2"),
    geo_accession = c("GSM1", "GSM2"), match_field = "geo_accession",
    metadata_row = 1:2, stringsAsFactors = FALSE
  )
  mapping_fact <- api$new_validated_gsm_mapping_fact(
    mapping,
    data.frame(geo_accession = c("GSM1", "GSM2"), stringsAsFactors = FALSE),
    variant = "PR-02", authoritative_roster = c("GSM1", "GSM2")
  )
  population_snapshot <- unserialize(serialize(population_facts, NULL))
  unit_bundle_snapshot <- unserialize(serialize(unit_bundle, NULL))
  api$stage1_publish_multi_unit_contract(
    project_root = root, gse_id = "GSE900003", run_id = "synthetic",
    script_sha256 = api$stage1_sha256_text("script"),
    population_facts = population_facts,
    unit_bundle = unit_bundle,
    units = units, sample_mapping = mapping, mapping_fact = mapping_fact,
    organism = "Homo sapiens",
    taxid = 9606L, assay_class = "rnaseq", route_id = "PR-02",
    source_id = "ncbi_geo_uniform_counts",
    source_display_name = "NCBI GEO uniformly computed RNA-seq counts",
    selected_source_paths = source,
    scale = list(scale_id = "raw_counts", scale_label = "Raw counts",
                 source_declared_wording = "raw counts", transform_state = "none"),
    feature_identity_type = "ensembl_gene_id", reference_identity = "GRCh38",
    annotation_level = "gene_level",
    terminal_projection = list(
      terminal_status = "SUCCESS", exit_code = 0L,
      reason_codes = character(), success_marker = TRUE
    )
  )
  expect_identical(
    population_facts, population_snapshot,
    "Multi-unit publisher mutated authoritative population facts."
  )
  expect_identical(
    unit_bundle, unit_bundle_snapshot,
    "Multi-unit publisher mutated authoritative unit facts."
  )
  delivery <- file.path(root, "09_manifest", "delivery")
  gse_json <- paste(
    readLines(file.path(delivery, "gse_manifest.json")), collapse = "\n"
  )
  expect_true(grepl('"schema_id": "sop-geo-001/expression-units/1"', gse_json,
                    fixed = TRUE), "Multi-unit schema record was not serialized.")
  expect_true(length(list.files(file.path(root, "03_expression", "units"))) == 2L,
              "Multi-unit artifact directories were not materialized.")
  expect_true(!dir.exists(file.path(root, "units")) &&
                all(file.exists(file.path(
                  delivery,
                  c("run_status.json", "gse_manifest.json",
                    "gsm_manifest.tsv", "source_manifest.tsv")
                ))) &&
                !any(file.exists(file.path(
                  root,
                  c("run_status.json", "gse_manifest.json",
                    "gsm_manifest.tsv", "source_manifest.tsv")
                ))),
              "Multi-unit canonical output layout is not closed.")
})

run_test("S1-SYN-12", "species and precise scale/source labels", function() {
  expect_identical(api$stage1_species_support(9606L)$annotation_level,
                   "gene_level", "Human support changed.")
  expect_identical(api$stage1_species_support(10116L)$annotation_level,
                   "feature_level", "Rat was promoted.")
  expect_identical(api$stage1_scale_record("FPKM")$scale_label, "FPKM",
                   "FPKM label became generic.")
  expect_identical(api$stage1_ncbi_source_identity()$source_id,
                   "ncbi_geo_uniform_counts", "NCBI source ID changed.")
})

run_test("S1-SYN-13", "GSE-wide exact boundary-affix bijection", function() {
  metadata <- data.frame(
    geo_accession = c(
      "GSM5680684", "GSM5680685", "GSM6205700", "GSM6205701",
      "GSM6205702", "GSM6205703", "GSM6205704"
    ),
    title = c(
      "SS5-ctrl", "SS5-AS", "SS5-siCtrl", "SS5-siG3BP1",
      "SS5-siG3BP2", "SS5-Total", "SS5-SG"
    ),
    stringsAsFactors = FALSE
  )
  headers <- c(
    "SG", "SS5-ctrl TPM", "Total", "siG3BP1", "SS5-AS TPM",
    "siCtrl", "siG3BP2"
  )
  mapped <- api$stage1_map_sample_headers(
    headers, metadata, validated_scale_id = "tpm",
    source_scale_ids = c("tpm", "tpm")
  )
  expect_identical(
    mapped$gsm,
    c(
      "GSM6205704", "GSM5680684", "GSM6205703", "GSM6205701",
      "GSM5680685", "GSM6205700", "GSM6205702"
    ),
    "Boundary-affix mapping used row or column position."
  )
  expect_true(all(
    mapped$identity_method == "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION" &
      mapped$identity_field == "title" &
      mapped$literal_scale_suffix == " TPM" &
      mapped$literal_shared_prefix == "SS5-"
  ), "Frozen affix recipe was not recorded exactly.")
  expect_identical(
    mapped$projected_identity,
    c("sg", "ctrl", "total", "sig3bp1", "as", "sictrl", "sig3bp2"),
    "Projected string identities changed."
  )
  expect_true(is.data.frame(attr(mapped, "identity_projection_candidates")),
              "Projection candidate provenance is missing.")
})

run_test("S1-NEG-01", "unavailable PR-02 cannot select RNA-seq Series Matrix", function() {
  expect_error_code(function() api$stage1_route_decision(
    "rnaseq", TRUE, FALSE, FALSE, ncbi_status = "unavailable"),
    "NO_VALIDATED_EXPRESSION_SOURCE")
})

run_test("S1-NEG-02", "incomplete PR-02 cannot select RNA-seq Series Matrix", function() {
  error <- tryCatch(api$stage1_route_decision(
    "rnaseq", TRUE, FALSE, FALSE, ncbi_status = "incomplete"), error = identity)
  expect_identical(error$reason_code, "NO_VALIDATED_EXPRESSION_SOURCE", "Reason changed.")
  expect_identical(error$provenance_reason, "RNASEQ_SERIES_MATRIX_FORBIDDEN",
                   "PR-04 rejection provenance changed.")
})

run_test("S1-NEG-03", "non-equivalent complete author sources stop", function() {
  samples <- gsm(2)
  expect_error_code(function() api$stage1_resolve_unit_source(
    samples, list(candidate("a", samples), candidate("b", samples, values = 5:8))),
    "MULTIPLE_NONEQUIVALENT_COMPLETE_SOURCES")
})

run_test("S1-NEG-04", "non-equivalent complementary assemblies stop", function() {
  samples <- gsm(2)
  expect_error_code(function() api$stage1_resolve_unit_source(samples, list(
    candidate("a1", samples[1]), candidate("a2", samples[2]),
    candidate("b1", samples[1], values = c(8, 9)),
    candidate("b2", samples[2], values = c(10, 11)))),
    "MULTIPLE_NONEQUIVALENT_ASSEMBLIES")
})

run_test("S1-NEG-05", "counts and TPM shards cannot assemble", function() {
  samples <- gsm(2)
  expect_error_code(function() api$stage1_resolve_unit_source(samples, list(
    candidate("a", samples[1], scale = "raw_counts"),
    candidate("b", samples[2], scale = "tpm"))), "INCOMPATIBLE_SCALE")
})

run_test("S1-NEG-06", "feature/reference mismatch cannot assemble", function() {
  samples <- gsm(2)
  expect_error_code(function() api$stage1_resolve_unit_source(samples, list(
    candidate("a", samples[1]),
    candidate("b", samples[2], features = c("ENSG1", "ENSG3"),
              reference = "GRCh37/Ensembl75"))), "INCOMPATIBLE_FEATURE_REFERENCE")
})

run_test("S1-NEG-07", "overlapping GSM numeric conflict stops", function() {
  samples <- gsm(2)
  expect_error_code(function() api$stage1_resolve_unit_source(samples, list(
    candidate("a", samples), candidate("b", samples[1], values = c(9, 9)))),
    "OVERLAPPING_GSM_VALUE_CONFLICT")
})

run_test("S1-NEG-08", "unit union must cover A", function() {
  expect_error_code(function() api$stage1_validate_partition(gsm(3), list(gsm(2))),
                    "GSE_UNIT_UNION_INCOMPLETE")
})

run_test("S1-NEG-09", "fuzzy or substring mapping is forbidden", function() {
  metadata <- data.frame(geo_accession = gsm(2), title = c("alpha", "beta"))
  expect_error_code(function() api$stage1_map_sample_headers(
    c("alpha_extra", "beta"), metadata), "CANONICAL_GSM_BIJECTION_UNRESOLVED")
})

run_test("S1-NEG-10", "conflicting metadata-field bijections stop", function() {
  metadata <- data.frame(geo_accession = gsm(2), title = c("a", "b"),
                         description = c("b", "a"), stringsAsFactors = FALSE)
  expect_error_code(function() api$stage1_map_sample_headers(c("a", "b"), metadata),
                    "CONFLICTING_METADATA_FIELD_BIJECTIONS")
})

run_test("S1-NEG-11", "duplicate GSM or unmapped column stops", function() {
  metadata <- data.frame(geo_accession = gsm(2), title = c("a", "b"))
  expect_error_code(function() api$stage1_map_sample_headers(
    c("GSM0000001", "copy_GSM0000001", "unknown"), metadata),
    "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN")
})

run_test("S1-NEG-12", "partial unit cannot make GSE success", function() {
  status <- api$stage1_gse_terminal_status(gsm(4), list(
    list(gsm_roster = gsm(2), unit_completeness = "COMPLETE"),
    list(gsm_roster = gsm(2, 2), unit_completeness = "INCOMPLETE")))
  expect_identical(status$terminal_status, "STOPPED_FOR_REVIEW",
                   "Partial GSE became success.")
  expect_true(all(status$delivery_states == "RETAINED_NONFINAL"),
              "Partial artifacts were presented as final.")
})

run_test("S1-NEG-13", "checksum/decompression/serialization are technical failures", function() {
  for (gate in c("checksum", "decompression", "serialization")) {
    value <- api$stage1_terminal_mapping(gate)
    expect_identical(value, list(terminal_status = "FAILED", exit_code = 1L),
                     paste0(gate, " mapping changed."))
  }
})

run_test("S1-NEG-14", "CLI misuse remains exit two", function() {
  expect_identical(api$stage1_terminal_mapping("cli_misuse"),
                   list(terminal_status = "CLI misuse", exit_code = 2L),
                   "CLI mapping changed.")
})

run_test("S1-NEG-15", "spatial-only/no in-scope roster stops", function() {
  status <- api$stage1_gse_terminal_status(character(), list(), spatial_only = TRUE)
  expect_identical(status$terminal_status, "STOPPED_FOR_REVIEW",
                   "Spatial-only run became success.")
  expect_identical(status$evidence_state, "OUT_OF_SCOPE",
                   "Spatial evidence state changed.")
})

run_test("S1-NEG-16", "rat and zebrafish remain feature-level", function() {
  for (taxid in c(10116L, 7955L)) {
    support <- api$stage1_species_support(taxid)
    expect_true(!support$gene_level_supported &&
                  support$annotation_level == "feature_level",
                paste0("Taxid ", taxid, " was promoted."))
  }
})

run_test("S1-NEG-17", "per-sample or per-unit prefixes are forbidden", function() {
  metadata <- data.frame(
    geo_accession = gsm(2), title = c("LEFT-a", "RIGHT-b"),
    stringsAsFactors = FALSE
  )
  expect_error_code(function() api$stage1_map_sample_headers(
    c("a TPM", "b TPM"), metadata, validated_scale_id = "tpm",
    source_scale_ids = c("tpm", "tpm")
  ), "CANONICAL_GSM_BIJECTION_UNRESOLVED")
})

run_test("S1-NEG-18", "scale suffix requires independent confirmation and a terminal boundary", function() {
  metadata <- data.frame(
    geo_accession = gsm(2), title = c("SS5-a", "SS5-b"),
    stringsAsFactors = FALSE
  )
  expect_error_code(function() api$stage1_map_sample_headers(
    c("a TPM", "b TPM"), metadata
  ), "CANONICAL_GSM_BIJECTION_UNRESOLVED")
  expect_error_code(function() api$stage1_map_sample_headers(
    c("a TPM replicate", "b TPM replicate"), metadata,
    validated_scale_id = "tpm", source_scale_ids = c("tpm", "tpm")
  ), "CANONICAL_GSM_BIJECTION_UNRESOLVED")
})

run_test("S1-NEG-19", "affix projection collisions and unmapped identities stop", function() {
  metadata <- data.frame(
    geo_accession = gsm(2), title = c("SS5-a", "SS5-b"),
    stringsAsFactors = FALSE
  )
  expect_error_code(function() api$stage1_map_sample_headers(
    c("a TPM", "SS5-a TPM"), metadata, validated_scale_id = "tpm",
    source_scale_ids = c("tpm", "tpm")
  ), "CANONICAL_GSM_BIJECTION_UNRESOLVED")
})

run_test("S1-NEG-20", "conflicting valid affix recipes stop", function() {
  metadata <- data.frame(
    geo_accession = gsm(2), title = c("P-a", "P-b"),
    description = c("Q-b", "Q-a"), stringsAsFactors = FALSE
  )
  expect_error_code(function() api$stage1_map_sample_headers(
    c("a TPM", "b TPM"), metadata, validated_scale_id = "tpm",
    source_scale_ids = c("tpm", "tpm")
  ), "CONFLICTING_CANONICAL_GSM_BIJECTIONS")
})

cat("\nStage 1 contract summary\n")
cat("tests_passed=", tests_passed, "/", tests_run, "\n", sep = "")
if (tests_run != 33L || tests_passed != 33L) {
  cat("STAGE1_CONTRACT_TESTS_FAILED\n", file = stderr())
  quit(save = "no", status = 1L)
}
cat("STAGE1_CONTRACT_TESTS_PASS\n")
