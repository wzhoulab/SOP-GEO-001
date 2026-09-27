#!/usr/bin/env Rscript
script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) != 1L) stop("Could not resolve maintenance test path.", call. = FALSE)
repo_root <- normalizePath(file.path(dirname(normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root, TZ = "UTC")
isolated_library <- tempfile("maintenance-r-library-")
dir.create(isolated_library)
declared_distribution <- .libPaths()[dir.exists(.libPaths())]
if (!length(declared_distribution)) stop("No declared R distribution library is available.")
Sys.setenv(
  SOP_GEO_ISOLATED_R_LIBRARY = isolated_library,
  SOP_GEO_ISOLATED_DISTRIBUTION_LIBRARY = declared_distribution[[1L]],
  R_LIBS_USER = isolated_library
)

version <- trimws(readLines("VERSION", warn = FALSE)[[1L]])
pipeline <- new.env(parent = globalenv())
sys.source(paste0("SOP_GEO_001_v", version, ".R"), pipeline)

fail <- function(...) stop(paste0(..., collapse = ""), call. = FALSE)
expect_true <- function(value, message) if (!isTRUE(value)) fail(message)
expect_identical <- function(actual, expected, message) if (!identical(actual, expected)) fail(message)
run_test <- function(description, fn) {
  tryCatch({ fn(); cat("[PASS] ", description, "\n", sep = "") },
    error = function(error) {
      cat("[FAIL] ", description, ": ", conditionMessage(error), "\n", sep = "")
      stop(error)
    })
}

run_test("maintenance platform facts distinguish native Mac arm64 from WSL x86_64", function() {
  mac <- pipeline$maintenance_host_platform("1.5.0", "Darwin", "aarch64")
  expect_identical(mac, list(platform_id = "PLAT-FORMAL-V150-MAC",
    os_class = "MACOS_NATIVE", architecture = "arm64",
    runtime_role = "USER_INSTALL_USE"), "Native Mac arm64 facts are not canonical.")
  wsl <- pipeline$maintenance_host_platform("1.5.0", "Linux", "x86_64")
  expect_identical(wsl, list(platform_id = "PLAT-FORMAL-V150-WSL",
    os_class = "WSL", architecture = "x86_64",
    runtime_role = "USER_INSTALL_USE"), "WSL x86_64 facts changed.")
  mac160 <- pipeline$maintenance_host_platform("1.6.0", "Darwin", "aarch64")
  expect_identical(mac160, list(platform_id = "PLAT-FORMAL-V160-MAC",
    os_class = "MACOS_NATIVE", architecture = "arm64",
    runtime_role = "USER_INSTALL_USE"), "Native Mac v1.6.0 facts are not canonical.")
  wsl160 <- pipeline$maintenance_host_platform("1.6.0", "Linux", "x86_64")
  expect_identical(wsl160, list(platform_id = "PLAT-FORMAL-V160-WSL",
    os_class = "WSL", architecture = "x86_64",
    runtime_role = "USER_INSTALL_USE"), "WSL v1.6.0 facts changed.")
})

run_test("product Formal source authority covers the maintained release lines", function() {
  expect_identical(pipeline$maintenance_current_formal_artifact(), "ART-FORMAL-V160",
                   "The current release source did not project its Formal artifact identity.")
  expect_true(all(c("1.5.0", "1.6.0") %in% pipeline$MAINTENANCE_FORMAL_RELEASE_VERSIONS),
              "A maintained release line was dropped from the Formal source authority.")
  expect_true(!pipeline$maintenance_formal_source("1.7.0"),
              "An unlisted version claimed Formal release source status.")
})

run_test("coverage schema, stable sets, unique key and count closure", function() {
  coverage <- pipeline$maintenance_read_coverage("validation/validated_real_geo_coverage.tsv")
  expect_identical(colnames(coverage), pipeline$MAINTENANCE_COVERAGE_COLUMNS, "Coverage columns changed.")
  pipeline$maintenance_validate_coverage(coverage)
  expect_true(!anyDuplicated(paste(coverage$gse_id, coverage$formal_artifact_id, coverage$platform, sep = "\t")),
              "Coverage key is duplicated.")
  expect_true(identical(pipeline$maintenance_sorted_set(c("PR-03", "PR-01", "PR-03")), "PR-01;PR-03"),
              "Set sorting is unstable.")
  expect_true(all(as.integer(coverage$unit_count) ==
    as.integer(coverage$gene_capable_unit_count) + as.integer(coverage$feature_only_unit_count)),
    "Coverage counts do not close.")
})

# Controlled full-reader fixtures for evidence attribution. These are local
# synthetic projects built through the existing record builders, not historical
# validation: they exist only to exercise the production maintenance reader.
historical_identities <- local({
  table <- utils::read.delim(
    "validation/historical_runtime_identity.tsv", sep = "\t",
    stringsAsFactors = FALSE, colClasses = "character"
  )
  stats::setNames(lapply(seq_len(nrow(table)), function(i) list(
    filename = table$entrypoint_filename[[i]],
    sha256 = table$entrypoint_sha256[[i]]
  )), table$product_version)
})

make_reader_project <- function(accession, version, source_id, route_id,
    scale_id, technology, expression_scale, local_evidence = NULL,
    run_id = paste0("synthetic_", tolower(accession))) {
  identity <- historical_identities[[version]]
  if (is.null(identity) && identical(version, pipeline$PIPELINE_VERSION)) {
    # The current release source is verified by the runtime tree itself; only
    # released historical versions resolve through the historical identity
    # record.
    filename <- paste0("SOP_GEO_001_v", version, ".R")
    path <- file.path(repo_root, filename)
    if (file.exists(path)) identity <- list(filename = filename,
      sha256 = pipeline$maintenance_sha256(path))
  }
  if (is.null(identity))
    stop("No verified runtime identity is available for version ", version, ".")
  root <- tempfile(paste0("maintenance-reader-", accession, "-", version, "-"))
  for (directory in sprintf("%02d_%s", 0:8, c(
    "source", "metadata", "annotation", "expression", "results", "figures",
    "reports", "logs", "manifest"
  ))) dir.create(file.path(root, directory), recursive = TRUE)
  writeLines("SUCCESS", file.path(root, "SUCCESS"), useBytes = TRUE)
  writeLines("synthetic fixture log",
             file.path(root, "07_logs", paste0(accession, "_run.log")),
             useBytes = TRUE)
  writeLines(paste0("# ", accession), file.path(root, "README.md"), useBytes = TRUE)
  paths <- list(
    run_manifest = file.path(root, "08_manifest", paste0(accession, "_run_manifest.tsv")),
    qc_summary = file.path(root, "08_manifest", paste0(accession, "_qc_summary.tsv")),
    configuration_snapshot = file.path(root, "08_manifest",
      paste0(accession, "_configuration_snapshot.tsv")),
    artifact_inventory = file.path(root, "08_manifest",
      paste0(accession, "_artifact_inventory.tsv")))
  source_relative <- "00_source/fixture_source.tsv"
  pipeline$stage1_write_tsv(
    data.frame(sample = c("GSM900001", "GSM900002"), stringsAsFactors = FALSE),
    file.path(root, source_relative))
  feature_relative <- file.path("03_expression",
    paste0(accession, "_feature_expression_matrix.tsv"))
  gene_relative <- file.path("03_expression",
    paste0(accession, "_gene_expression_matrix.tsv"))
  pipeline$stage1_write_tsv(data.frame(
    feature_row_id = c("f1", "f2"), GSM900001 = c(1L, 2L), GSM900002 = c(3L, 4L),
    check.names = FALSE), file.path(root, feature_relative))
  pipeline$stage1_write_tsv(data.frame(
    gene_key = "g1", GSM900001 = 1L, GSM900002 = 2L, check.names = FALSE),
    file.path(root, gene_relative))
  for (report in c("_data_type_report.tsv", "_source_decision.tsv",
                   "_sample_bijection_report.tsv"))
    writeLines("synthetic report",
               file.path(root, "06_reports", paste0(accession, report)),
               useBytes = TRUE)
  pipeline$stage1_write_gzip_tsv(data.frame(
    feature_row_id = "f1", gene_key = "g1", stringsAsFactors = FALSE),
    file.path(root, "02_annotation/resolved_annotation_mapping.tsv.gz"))
  pipeline$stage1_write_tsv(data.frame(
    gsm = c("GSM900001", "GSM900002"), stringsAsFactors = FALSE),
    file.path(root, "08_manifest/delivery/gsm_manifest.tsv"))
  pipeline$stage1_write_tsv(data.frame(
    original_filename = "fixture_source.tsv", relative_path = source_relative,
    byte_size = NA_integer_, sha256 = NA_character_, stringsAsFactors = FALSE),
    file.path(root, "08_manifest/delivery/source_manifest.tsv"))
  pipeline$stage1_write_json(list(
    gse_id = accession, schema_id = "sop-geo-001/expression-units/1",
    terminal_status = "SUCCESS", exit_code = 0L, reason_codes = list()),
    file.path(root, "08_manifest/delivery/run_status.json"))
  unit <- list(
    schema_id = "sop-geo-001/expression-units/1", unit_id = "unit_fixture",
    unit_digest_sha256 = paste(rep("a", 64), collapse = ""), unit_ordinal = 1L,
    gse_id = accession, organism = "Homo sapiens", taxid = 9606L,
    assay_class = technology, platform_accession = "GPL00000",
    processing_semantics = "synthetic fixture",
    experiment_membership_authority = "synthetic_fixture",
    gsm_roster = list("GSM900001", "GSM900002"), gsm_count = 2L,
    route_id = route_id, source_id = source_id,
    source_display_name = "Synthetic fixture source",
    source_instance_id = "source-unit_fixture",
    source_instance_digest_sha256 = paste(rep("b", 64), collapse = ""),
    source_type = "author_source", source_files = list(source_relative),
    scale_id = scale_id, scale_label = "synthetic scale",
    source_declared_scale = "synthetic", transform_state = "raw",
    feature_identity_type = "source_feature_id",
    reference_identity = "synthetic-reference/1", annotation_level = "gene_level",
    unit_completeness = "COMPLETE", source_preservation_state = "PRESERVED",
    artifacts = list(
      feature_expression_matrix = feature_relative,
      gene_expression_matrix = gene_relative,
      resolved_annotation_mapping = "02_annotation/resolved_annotation_mapping.tsv.gz"),
    stage4_collapse_method = "synthetic_sum", stage4_limitation = NA_character_)
  pipeline$stage1_write_json(unit, file.path(root, "02_annotation/unit_manifest.json"))
  pipeline$stage1_write_json(list(
    gse_id = accession, schema_id = "sop-geo-001/expression-units/1",
    authoritative_roster = list("GSM900001", "GSM900002"),
    in_scope_roster = list("GSM900001", "GSM900002"), excluded_roster = list(),
    expression_units = list(list(
      unit_id = "unit_fixture", unit_ordinal = 1L,
      gsm_roster = list("GSM900001", "GSM900002"), route_id = route_id,
      source_id = source_id, unit_completeness = "COMPLETE")),
    terminal_status = "SUCCESS", exit_code = 0L, reason_codes = list(),
    source_inventory = "08_manifest/delivery/source_manifest.tsv",
    provenance = list(
      gsm_manifest = "08_manifest/delivery/gsm_manifest.tsv",
      unit_manifest = "02_annotation/unit_manifest.json")),
    file.path(root, "08_manifest/delivery/gse_manifest.json"))
  qc <- pipeline$build_success_qc_summary(
    accession = accession, technology = technology,
    selected_source_type = "validated_author_source",
    expression_scale = expression_scale, sample_count = 2L,
    annotation_reference_status = "AVAILABLE", gene_level_status = "GENERATED",
    feature_row_count = 2L, gene_row_count = 1L)
  pipeline$write_canonical_tsv(qc, paths$qc_summary)
  overall <- pipeline$derive_overall_qc_status("SUCCESS", qc$status)
  actions <- unique(qc$action_required_code)
  action <- if ("MANUAL_SCIENTIFIC_REVIEW" %in% actions) {
    "MANUAL_SCIENTIFIC_REVIEW"
  } else if ("REVIEW_NOTES" %in% actions) {
    "REVIEW_NOTES"
  } else {
    "NONE"
  }
  pipeline$write_canonical_tsv(pipeline$build_configuration_snapshot(
    accession, annotation_reference_filename = "gencode_v36_gene_table.tsv",
    annotation_reference_sha256 =
      "ae202ea47fcb72eb926887bb4e52979f5b8650b29d4fe5ae499f20de8b841355",
    annotation_reference_release = "36"), paths$configuration_snapshot)
  pipeline$write_canonical_tsv(pipeline$build_run_manifest_record(
    accession = accession, run_id = run_id,
    run_status = "SUCCESS", overall_qc_status = overall,
    action_required_code = action, pipeline_name = pipeline$PIPELINE_NAME,
    pipeline_version = version, script_filename = identity$filename,
    script_sha256 = identity$sha256,
    run_started_at = as.POSIXct("2026-07-27 12:00:00", tz = "UTC"),
    run_completed_at = as.POSIXct("2026-07-27 12:01:00", tz = "UTC"),
    technology = technology, expression_scale = expression_scale,
    selected_source_type = "validated_author_source",
    selected_source_name = "Synthetic author source", sample_count = 2L,
    sample_mapping_status = "COMPLETE", feature_row_count = 2L,
    gene_row_count = 1L, annotation_reference_status = "AVAILABLE",
    annotation_reference_id = pipeline$ANNOTATION_REFERENCE_ID,
    annotation_reference_release = "36", gene_level_status = "GENERATED",
    qc_summary_path = file.path("08_manifest", basename(paths$qc_summary)),
    configuration_snapshot_path = file.path("08_manifest",
      basename(paths$configuration_snapshot)),
    artifact_inventory_path = file.path("08_manifest",
      basename(paths$artifact_inventory)),
    run_log_path = file.path("07_logs", paste0(accession, "_run.log"))),
    paths$run_manifest)
  if (!is.null(local_evidence))
    pipeline$write_canonical_tsv(local_evidence,
      file.path(root, "08_manifest", paste0(accession, "_evidence_link.tsv")))
  pipeline$write_canonical_tsv(pipeline$build_artifact_inventory(
    root, accession, "SUCCESS", paths$artifact_inventory,
    data.frame(relative_path = c(feature_relative, gene_relative),
      rows = c(2L, 1L), columns = c(2L, 2L),
      data_level = c("feature", "gene"),
      expression_scale = c(expression_scale, expression_scale),
      stringsAsFactors = FALSE)), paths$artifact_inventory)
  root
}

run_test("full reader attributes no coverage record without a project-local binding", function() {
  # Two controlled runs share the same GSE, version, source/route/scale
  # summaries and counts but have different run identities. The canonical
  # coverage row for the accession exists in the repository records; neither
  # run may receive its evidence, artifact or platform facts.
  settings <- list(
    "GSE186775", "1.4.0", "validated_author_source", "PR-03",
    "rnaseq_raw_counts", "rnaseq", "rnaseq_raw_counts")
  first <- do.call(make_reader_project, c(settings, list(run_id = "fixture_run_a")))
  second <- do.call(make_reader_project, c(settings, list(run_id = "fixture_run_b")))
  on.exit(unlink(c(first, second), recursive = TRUE), add = TRUE)
  for (root in list(first, second)) {
    fact <- pipeline$maintenance_read_project_fact(root)
    expect_identical(fact$kind, "STOPPED_FOR_REVIEW",
                     "A run without a project-local binding received accepted evidence.")
    expect_identical(fact$canonical_terminal, "SUCCESS",
                     "The original canonical terminal fact was lost.")
    expect_identical(fact$reason, "canonical_register_identity_missing",
                     "The missing-evidence reason changed.")
    expect_true(is.null(fact$register_record_id),
                "A coverage record was attributed without a project-local binding.")
    expect_true(is.null(fact$formal_artifact_id) && is.null(fact$platform),
                "Accepted artifact or platform facts were attached without a binding.")
  }
})

run_test("full reader resolves only an explicit project-local evidence binding", function() {
  # Controlled fixture, not historical validation: the project carries its own
  # evidence record while an unrelated accession-matching coverage row also
  # exists. Only the project-local binding may resolve.
  local_evidence <- data.frame(
    dataset_id = "GSE186775", register_record_id = "EVD-LOCAL-FIXTURE",
    stringsAsFactors = FALSE)
  root <- make_reader_project(
    "GSE186775", "1.4.0", "validated_author_source", "PR-03",
    "rnaseq_raw_counts", "rnaseq", "rnaseq_raw_counts",
    local_evidence = local_evidence)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  fact <- pipeline$maintenance_read_project_fact(root)
  expect_identical(fact$kind, "SUCCESS",
                   "Project-local evidence did not resolve.")
  expect_identical(fact$register_record_id, "EVD-LOCAL-FIXTURE",
                   "The project-local identity was not returned.")
  expect_identical(fact$formal_artifact_id, "ART-FORMAL-V140",
                   "The project-local binding changed the run artifact fact.")
  expect_identical(fact$platform,
                   pipeline$maintenance_platform_for_version("1.4.0"),
                   "The project-local binding changed the existing platform fact.")
})

run_test("current-version projects state the evidence limitation, not the version", function() {
  # A project produced by the current release source is not a development
  # runtime merely because its version equals PIPELINE_VERSION. Without a
  # project-local evidence binding it stops for that accurate evidence reason;
  # with one it resolves under the v1.6.0 release-target Formal projections.
  settings <- list("GSE990010", pipeline$PIPELINE_VERSION, "validated_author_source",
    "PR-03", "rnaseq_raw_counts", "rnaseq", "rnaseq_raw_counts")
  unbound <- do.call(make_reader_project, c(settings, list(run_id = "fixture_current_unbound")))
  on.exit(unlink(unbound, recursive = TRUE), add = TRUE)
  fact <- pipeline$maintenance_read_project_fact(unbound)
  expect_identical(fact$kind, "STOPPED_FOR_REVIEW",
                   "A current-version run without an evidence binding became coverage.")
  expect_identical(fact$canonical_terminal, "SUCCESS",
                   "The canonical terminal fact was lost.")
  expect_identical(fact$reason, "canonical_register_identity_missing",
                   "The current-version stop did not state the missing project-local evidence.")
  expect_true(!identical(fact$reason, "development_runtime_not_formal"),
              "A current-version run was rejected as a development runtime.")
  local_evidence <- data.frame(dataset_id = "GSE990010",
    register_record_id = "EVD-LOCAL-FIXTURE", stringsAsFactors = FALSE)
  bound <- do.call(make_reader_project, c(settings, list(
    local_evidence = local_evidence, run_id = "fixture_current_bound")))
  on.exit(unlink(bound, recursive = TRUE), add = TRUE)
  resolved <- pipeline$maintenance_read_project_fact(bound)
  expect_identical(resolved$kind, "SUCCESS",
                   "A current-version run with a project-local binding did not resolve.")
  expect_identical(resolved$formal_artifact_id, "ART-FORMAL-V160",
                   "The current-version release-target artifact fact changed.")
  expect_identical(resolved$platform,
                   pipeline$maintenance_platform_for_version(pipeline$PIPELINE_VERSION),
                   "The current-version release-target platform fact changed.")
})

run_test("coverage merge is idempotent and rejects conflicting facts", function() {
  empty <- data.frame(matrix(nrow = 0L, ncol = length(pipeline$MAINTENANCE_COVERAGE_COLUMNS),
    dimnames = list(NULL, pipeline$MAINTENANCE_COVERAGE_COLUMNS)))
  fact <- list(kind = "SUCCESS", gse_id = "GSE990001",
    formal_artifact_id = "ART-FORMAL-V140", platform = "PLAT-FORMAL-V140-WSL",
    source_set = "validated_author_source", route_set = "PR-03", scale_set = "TPM",
    unit_count = "2", gene_capable_unit_count = "1", feature_only_unit_count = "1",
    terminal_status = "SUCCESS", register_record_id = "EVD-S2-REAL-04")
  once <- pipeline$maintenance_merge_coverage(empty, list(fact))
  twice <- pipeline$maintenance_merge_coverage(once, list(fact))
  expect_identical(nrow(once), 1L, "Fact was not added.")
  expect_identical(once, twice, "Repeated fact changed coverage.")
  conflict <- fact; conflict$scale_set <- "counts"
  rejected <- tryCatch({ pipeline$maintenance_merge_coverage(once, list(conflict)); FALSE },
    error = function(error) TRUE)
  expect_true(rejected, "Conflicting repeated fact was not rejected.")
})

run_test("maintenance archive tools pass the real GNU tar and sha256sum capability probe", function() {
  tools <- pipeline$maintenance_tool_capability_preflight()
  expect_true(nzchar(tools$tar) && nzchar(tools$sha256sum),
              "Maintenance tool preflight did not return verified tool paths.")
})

run_test("maintenance archive tool failures are distinguished before package mutation", function() {
  missing <- tempfile("missing-maintenance-tool-")
  tar_error <- tryCatch(
    pipeline$maintenance_tool_capability_preflight(tar_bin = missing),
    error = identity
  )
  expect_true(inherits(tar_error, "error") && grepl("GNU tar", conditionMessage(tar_error), fixed = TRUE),
              "Missing GNU tar was not diagnosed.")
  fake_tar <- tempfile("incompatible-tar-")
  writeLines(c("#!/usr/bin/env bash", "exit 0"), fake_tar, useBytes = TRUE)
  Sys.chmod(fake_tar, "0755")
  incompatible <- tryCatch(
    pipeline$maintenance_tool_capability_preflight(tar_bin = fake_tar),
    error = identity
  )
  expect_true(inherits(incompatible, "error") && grepl("not compatible", conditionMessage(incompatible), fixed = TRUE),
              "Incompatible GNU tar was not diagnosed.")
  sha_error <- tryCatch(
    pipeline$maintenance_tool_capability_preflight(sha256sum_bin = missing),
    error = identity
  )
  expect_true(inherits(sha_error, "error") && grepl("sha256sum", conditionMessage(sha_error), fixed = TRUE),
              "Missing sha256sum was not diagnosed.")
  unlink(fake_tar, force = TRUE)
})

make_probe <- function(packages) {
  records <- data.frame(
    package = packages, available = TRUE,
    condition_class = NA_character_, condition_message = NA_character_,
    condition_call = NA_character_, condition_package = NA_character_,
    loaded_before = FALSE, loaded_version = rep("test", length(packages)),
    loaded_path = rep("/isolated", length(packages)),
    disk_version = rep("test", length(packages)), disk_path = rep("/isolated", length(packages)),
    stringsAsFactors = FALSE
  )
  list(records = records)
}
mock_backend <- list(run = function(cran, bioc, bootstrap, packages, ...) {
  state <- list(
    initial = make_probe(packages), final = make_probe(packages),
    final_functional = list(records = data.frame(passed = rep(TRUE, length(packages))))
  )
  state
})

make_fact <- function(kind, gse, project_root = NULL) {
  if (kind != "SUCCESS") return(list(kind = kind, gse_id = gse, project_root = project_root,
    project_path = paste0("~/Lab_Project/Public_GEO/", gse),
    canonical_terminal = kind, reason = "fixture_reason", evidence = "08_manifest"))
  list(kind = "SUCCESS", gse_id = gse, formal_artifact_id = "ART-FORMAL-V140",
    platform = "PLAT-FORMAL-V140-WSL", source_set = "series_matrix",
    route_set = "PR-01", scale_set = "microarray_processed_log_like",
    unit_count = "1", gene_capable_unit_count = "1", feature_only_unit_count = "0",
    terminal_status = "SUCCESS", register_record_id = "EVD-S2-REAL-01",
    project_root = project_root, project_path = paste0("~/Lab_Project/Public_GEO/", gse),
    canonical_terminal = "SUCCESS", record_relative_paths = c(
      file.path("08_manifest", paste0(gse, "_run_manifest.tsv")),
      "02_annotation/unit_manifest.json"))
}

run_test("installed-role collection creates one self-checked zero/three fixture bundle", function() {
  output <- tempfile("maintenance-output-"); geo <- tempfile("maintenance-geo-")
  dir.create(output); dir.create(geo)
  dir.create(file.path(geo, "GSE990001")); dir.create(file.path(geo, "GSE990002"))
  dir.create(file.path(geo, "GSE990003"))
  for (gse in c("GSE990001", "GSE990002", "GSE990003")) {
    path <- file.path(geo, gse, "08_manifest", paste0(gse, "_run_manifest.tsv"))
    dir.create(dirname(path)); writeLines(paste0("disk record for ", gse), path)
  }
  unit_path <- file.path(geo, "GSE990001", "02_annotation", "unit_manifest.json")
  dir.create(dirname(unit_path)); writeLines("disk unit record", unit_path)
  before <- pipeline$maintenance_sha256("validation/validated_real_geo_coverage.tsv")
  reader <- function(path, public_root) {
    switch(basename(path), GSE990001 = make_fact("SUCCESS", "GSE990001", path),
      GSE990002 = make_fact("FAILED", "GSE990002", path),
      GSE990003 = make_fact("STOPPED_FOR_REVIEW", "GSE990003", path))
  }
  status <- pipeline$maintain_run(public_root = output, public_geo_root = geo,
    package_backend = mock_backend, project_reader = reader,
    timestamp_fn = function() "20260820T010203Z")
  expect_identical(status, 0L, "Fixture maintenance did not pass.")
  archives <- list.files(output, pattern = "[.]tar[.]gz$", full.names = TRUE)
  expect_identical(length(archives), 1L, "Maintenance did not create one archive.")
  expect_true(identical(before, pipeline$maintenance_sha256("validation/validated_real_geo_coverage.tsv")),
              "Maintenance modified source coverage.")
  extracted <- tempfile("maintenance-check-"); dir.create(extracted)
  system2("tar", c("-xzf", archives[[1L]], "-C", extracted, "--no-same-owner", "--no-same-permissions"))
  roots <- list.dirs(extracted, recursive = FALSE, full.names = TRUE)
  expect_identical(length(roots), 1L, "Archive did not have one top-level directory.")
  members <- list.files(roots[[1L]], all.files = TRUE, no.. = TRUE)
  expect_true(all(c("maintenance_manifest.json", "coverage_candidates.tsv",
    "package_maintenance.tsv", "review_summary.tsv", "files.sha256", "records") %in% members),
    "Archive minimum member set is incomplete.")
  expect_true(dir.exists(file.path(roots[[1L]], "records")), "Archive records directory is missing.")
  manifest <- pipeline$read_stage4_json_record(file.path(roots[[1L]], "maintenance_manifest.json"))
  inventory_paths <- vapply(manifest$bundle_files, function(item) item$path, character(1))
  expect_true(!"maintenance_manifest.json" %in% inventory_paths,
              "Manifest contains an impossible self-referential digest.")
  for (item in manifest$bundle_files)
    expect_identical(item$sha256,
                     pipeline$maintenance_sha256(file.path(roots[[1L]], item$path)),
                     "Bundle inventory digest does not match its member.")
  mac_arm64 <- identical(tolower(Sys.info()[["sysname"]]), "darwin") &&
    tolower(R.version$arch) %in% c("aarch64", "arm64")
  expected_platform_id <- if (mac_arm64) "PLAT-FORMAL-V160-MAC" else "PLAT-FORMAL-V160-WSL"
  expect_identical(manifest$formal_artifact_id, "ART-FORMAL-V160",
                   "The maintenance manifest did not project the release-target Formal artifact.")
  expect_identical(manifest$platform$platform_id, expected_platform_id,
                   "The maintenance manifest did not project the release-target platform.")
  expect_identical(manifest$platform$runtime_role, "USER_INSTALL_USE",
                   "The maintenance manifest did not project the user-install runtime role.")
  expected_records <- c(
    "records/GSE990001/02_annotation/unit_manifest.json",
    "records/GSE990001/08_manifest/GSE990001_run_manifest.tsv",
    "records/GSE990002/08_manifest/GSE990002_run_manifest.tsv",
    "records/GSE990003/08_manifest/GSE990003_run_manifest.tsv")
  expect_identical(unlist(manifest$record_files, use.names = FALSE), expected_records,
    "Recorded paths do not identify each project's copied records.")
  for (record in expected_records)
    expect_true(file.exists(file.path(roots[[1L]], record)), "Copied disk record is missing.")
  for (record in expected_records) {
    source <- file.path(geo, sub("^records/", "", record))
    expect_identical(pipeline$maintenance_sha256(file.path(roots[[1L]], record)),
                     pipeline$maintenance_sha256(source),
                     "Copied record differs from its project source.")
  }
  candidates <- pipeline$maintenance_read_coverage(file.path(roots[[1L]], "coverage_candidates.tsv"))
  expect_identical(nrow(candidates), 1L, "SUCCESS fixture was not collected.")
  review <- utils::read.delim(file.path(roots[[1L]], "review_summary.tsv"),
    sep = "\t", header = TRUE, quote = "", comment.char = "", stringsAsFactors = FALSE)
  expect_identical(nrow(review), 2L, "FAILED/STOPPED fixtures were not isolated to review.")
  pipeline$maintenance_validate_bundle_directory(roots[[1L]])
  missing_record <- file.path(roots[[1L]], expected_records[[1L]])
  original_record <- readBin(missing_record, "raw", n = file.info(missing_record)$size)
  unlink(missing_record)
  expect_true(inherits(tryCatch(pipeline$maintenance_validate_bundle_directory(roots[[1L]]),
                               error = identity), "error"),
              "Missing copied record was accepted.")
  writeBin(original_record, missing_record)
  writeLines("altered", missing_record)
  expect_true(inherits(tryCatch(pipeline$maintenance_validate_bundle_directory(roots[[1L]]),
                               error = identity), "error"),
              "Altered copied record was accepted.")
  writeBin(original_record, missing_record)
  bad_manifest <- manifest
  bad_manifest$bundle_files[[1L]]$sha256 <- strrep("0", 64L)
  pipeline$stage1_write_json(bad_manifest, file.path(roots[[1L]], "maintenance_manifest.json"))
  checksum_path <- file.path(roots[[1L]], "files.sha256")
  checksum_lines <- readLines(checksum_path)
  manifest_line <- grep(" maintenance_manifest[.]json$", checksum_lines)
  checksum_lines[[manifest_line]] <- paste(
    pipeline$maintenance_sha256(file.path(roots[[1L]], "maintenance_manifest.json")),
    "maintenance_manifest.json")
  writeLines(checksum_lines, checksum_path, useBytes = TRUE)
  expect_true(inherits(tryCatch(pipeline$maintenance_validate_bundle_directory(roots[[1L]]),
                               error = identity), "error"),
              "False bundle inventory digest was accepted.")
  pipeline$stage1_write_json(manifest, file.path(roots[[1L]], "maintenance_manifest.json"))
  pipeline$maintenance_update_manifest_inventory(roots[[1L]])
  manifest$record_files <- "../outside-record.tsv"
  pipeline$stage1_write_json(manifest, file.path(roots[[1L]], "maintenance_manifest.json"))
  pipeline$maintenance_update_manifest_inventory(roots[[1L]])
  expect_true(inherits(tryCatch(pipeline$maintenance_validate_bundle_directory(roots[[1L]]),
                               error = identity), "error"),
              "Unsafe record reference was accepted after recomputing bundle checksums.")
  unlink(extracted, recursive = TRUE, force = TRUE)
})

run_test("record selection follows single- and multi-unit disk layouts", function() {
  project <- tempfile("maintenance-record-layout-"); dir.create(project)
  delivery <- file.path(project, "08_manifest", "delivery")
  dir.create(delivery, recursive = TRUE)
  for (name in c("gse_manifest.json", "run_status.json", "gsm_manifest.tsv", "source_manifest.tsv"))
    writeLines(name, file.path(delivery, name))
  one <- file.path(project, "02_annotation", "unit_manifest.json")
  dir.create(dirname(one)); writeLines("single", one)
  paths <- pipeline$maintenance_project_record_paths(project, "GSE990001", "unit-1")
  expect_true("02_annotation/unit_manifest.json" %in% paths,
              "Single-unit manifest was omitted.")
  expect_true(all(file.path("08_manifest", "delivery",
    c("gse_manifest.json", "run_status.json", "gsm_manifest.tsv", "source_manifest.tsv")) %in% paths),
    "Required delivery records were omitted.")
  unlink(file.path(project, "02_annotation"), recursive = TRUE)
  for (id in c("unit-1", "unit-2")) {
    path <- file.path(project, "02_annotation", id, "unit_manifest.json")
    dir.create(dirname(path), recursive = TRUE); writeLines(id, path)
  }
  paths <- pipeline$maintenance_project_record_paths(project, "GSE990001", c("unit-1", "unit-2"))
  expect_true(all(file.path("02_annotation", c("unit-1", "unit-2"),
                            "unit_manifest.json") %in% paths),
              "Multi-unit manifests were omitted.")
  unlink(project, recursive = TRUE)
})

run_test("historical 09_manifest project remains review with its unit record", function() {
  public <- tempfile("maintenance-historical-")
  project <- file.path(public, "GSE990004")
  manifest_dir <- file.path(project, "09_manifest")
  dir.create(manifest_dir, recursive = TRUE)
  writeLines(c("accession\trun_status", "GSE990004\tSUCCESS"),
    file.path(manifest_dir, "GSE990004_run_manifest.tsv"))
  pipeline$stage1_write_json(list(schema_id = "sop-geo-001/expression-units/1",
    expression_units = list(list(unit_id = "unit-1"))),
    file.path(manifest_dir, "delivery", "gse_manifest.json"))
  unit <- file.path(project, "units", "unit-1", "unit_manifest.json")
  dir.create(dirname(unit), recursive = TRUE); writeLines("disk unit record", unit)
  fact <- pipeline$maintenance_read_project_fact(project, public)
  expect_identical(fact$kind, "STOPPED_FOR_REVIEW", "Historical layout became coverage.")
  expect_identical(fact$canonical_terminal, "SUCCESS", "Historical terminal fact was lost.")
  expect_true("units/unit-1/unit_manifest.json" %in% fact$record_relative_paths,
              "Historical unit record was omitted from review evidence.")
  stage <- tempfile("maintenance-historical-stage-"); dir.create(stage)
  copied <- pipeline$maintenance_write_records(list(fact), stage, public)
  expect_true("records/GSE990004/units/unit-1/unit_manifest.json" %in% copied,
              "Historical unit record was not copied under its project.")
  unlink(c(public, stage), recursive = TRUE)
})

run_test("selected record disappearance stops publication", function() {
  output <- tempfile("maintenance-missing-output-")
  public <- tempfile("maintenance-missing-public-")
  project <- file.path(public, "GSE990005")
  dir.create(output); dir.create(project, recursive = TRUE)
  reader <- function(path, public_root) {
    fact <- make_fact("SUCCESS", "GSE990005", path)
    fact$record_relative_paths <- "08_manifest/GSE990005_run_manifest.tsv"
    fact
  }
  status <- pipeline$maintain_run(public_root = output, public_geo_root = public,
    package_backend = mock_backend, project_reader = reader,
    timestamp_fn = function() "20260820T010206Z")
  expect_identical(status, 1L, "Missing selected source record did not fail maintenance.")
  expect_identical(length(list.files(output, pattern = "[.]tar[.]gz$")), 0L,
                   "Missing selected source record produced an archive.")
  unlink(c(output, public), recursive = TRUE)
})

run_test("tool preflight stops maintenance before package mutation", function() {
  old_path <- Sys.getenv("PATH", unset = "")
  on.exit(Sys.setenv(PATH = old_path), add = TRUE)
  called <- FALSE
  backend <- list(run = function(...) {
    called <<- TRUE
    mock_backend$run(...)
  })
  output <- tempfile("maintenance-preflight-output-")
  geo <- tempfile("maintenance-preflight-geo-")
  dir.create(output); dir.create(geo)
  Sys.setenv(PATH = tempfile("empty-maintenance-path-"))
  status <- pipeline$maintain_run(
    public_root = output, public_geo_root = geo,
    package_backend = backend, timestamp_fn = function() "20260820T010205Z"
  )
  expect_identical(status, 1L, "Missing archive tools did not stop maintenance.")
  expect_true(!called, "Package mutation started before archive tool preflight.")
  expect_identical(length(list.files(output, pattern = "[.]tar[.]gz$")), 0L,
                   "Tool preflight failure left a final evidence archive.")
})

run_test("empty Public_GEO is a valid zero-candidate result", function() {
  output <- tempfile("maintenance-empty-"); geo <- tempfile("maintenance-empty-geo-")
  dir.create(output); dir.create(geo)
  status <- pipeline$maintain_run(public_root = output, public_geo_root = geo,
    package_backend = mock_backend, timestamp_fn = function() "20260820T010204Z")
  expect_identical(status, 0L, "Empty Public_GEO maintenance did not pass.")
  archive <- list.files(output, pattern = "[.]tar[.]gz$", full.names = TRUE)
  expect_identical(length(archive), 1L, "Empty scan did not create an archive.")
  extracted <- tempfile("maintenance-empty-check-"); dir.create(extracted)
  system2("tar", c("-xzf", archive, "-C", extracted, "--no-same-owner", "--no-same-permissions"))
  manifest <- pipeline$read_stage4_json_record(file.path(list.dirs(extracted, recursive = FALSE, full.names = TRUE)[[1L]], "maintenance_manifest.json"))
  expect_identical(as.integer(manifest$counts$coverage_candidates), 0L, "Empty scan claimed coverage.")
  unlink(extracted, recursive = TRUE, force = TRUE)
})

run_test("package target scope contains only declared runtime dependencies", function() {
  targets <- pipeline$maintenance_dependency_targets()
  expect_true(nrow(targets) > 0L, "No declared package targets.")
  expect_true(all(targets$name %in% pipeline$DEPENDENCY_MANIFEST$name), "Undeclared package selected.")
  expect_true(!any(targets$dependency_class %in% c("R_BASE", "TEST_ONLY")), "Non-runtime package selected.")
})

run_test("source-role --maintain provides installed-launcher guidance only", function() {
  previous <- Sys.getenv("SOP_GEO_RUNTIME_ROOT", unset = "")
  on.exit(Sys.setenv(SOP_GEO_RUNTIME_ROOT = previous), add = TRUE)
  Sys.unsetenv("SOP_GEO_RUNTIME_ROOT")
  output <- capture.output(status <- pipeline$cli_entry(c("--maintain")))
  expect_identical(as.integer(status), 2L, "Source-role maintenance was not rejected.")
  expect_true(any(grepl("installed launcher", output, fixed = TRUE)) ||
                any(grepl("installed launcher", capture.output(
                  pipeline$cli_entry(c("--maintain")), type = "message"), fixed = TRUE)),
              "Source-role maintenance guidance was not emitted.")
})

cat("Maintenance-mode contract: installed Home role, evidence bundle, coverage boundary and idempotency PASS\n")
cat("CURRENT_MAINTENANCE_MODE_TESTS_PASS\n")
