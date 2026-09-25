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

run_test("canonical coverage mapping resolves genuine evidence only", function() {
  root <- tempfile("canonical-coverage-")
  dir.create(file.path(root, "validation"), recursive = TRUE)
  writeLines(c(
    paste(
      "gse_id", "formal_artifact_id", "platform", "source_set", "route_set",
      "scale_set", "unit_count", "gene_capable_unit_count",
      "feature_only_unit_count", "terminal_status", "register_record_id",
      sep = "\t"
    ),
    paste(
      "GSE990099", "ART-FORMAL-V130", "PLAT-FORMAL-V130-WSL",
      "validated_author_source", "PR-03", "tpm", "1", "1", "0", "SUCCESS",
      "EVD-S2-REAL-04",
      sep = "\t"
    )
  ), file.path(root, "validation", "validated_real_geo_coverage.tsv"))
  previous <- pipeline$SOFTWARE_RUNTIME_ROOT
  assign("SOFTWARE_RUNTIME_ROOT", root, envir = pipeline)
  on.exit(assign("SOFTWARE_RUNTIME_ROOT", previous, envir = pipeline), add = TRUE)
  expect_identical(
    pipeline$maintenance_canonical_coverage_identity("GSE990099"),
    "EVD-S2-REAL-04",
    "Genuine canonical coverage evidence was not resolved."
  )
  row <- pipeline$maintenance_canonical_coverage_row("GSE990099")
  expect_identical(
    as.character(row$formal_artifact_id[[1L]]), "ART-FORMAL-V130",
    "Canonical artifact identity was not returned."
  )
  expect_true(
    is.null(pipeline$maintenance_canonical_coverage_identity("GSE000000")),
    "An uncovered dataset must not receive a fabricated canonical identity."
  )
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
  expect_true(is.null(manifest$formal_artifact_id) && is.null(manifest$platform$platform_id),
              "Development bundle claimed a Formal artifact or platform ID.")
  expect_identical(manifest$platform$runtime_role, "DEVELOPMENT_EVALUATION",
                   "Development runtime role was not recorded.")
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
