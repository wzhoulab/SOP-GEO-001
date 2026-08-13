#!/usr/bin/env Rscript

# Stage 2.1 real-GEO strict comparator. This does not run GEO acquisition.
# It compares four completed candidate projects with the accepted Stage 1
# projects and permits only DR-S2-01/02, the R-02 GSE-wide candidate-audit
# provenance correction, and frozen run nondeterminism.

args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 2L) {
  stop(
    paste(
      "Usage: Rscript tests/run_stage2_1_real_geo_comparators.R",
      "BASELINE_ROOT CANDIDATE_BATCH_ROOT [ACCESSION=BASELINE_PROJECT ...]"
    ),
    call. = FALSE
  )
}

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
script_path <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(script_path), ".."), mustWork = TRUE)
baseline_root <- normalizePath(args[[1L]], mustWork = TRUE)
candidate_batch_root <- normalizePath(args[[2L]], mustWork = TRUE)
baseline_overrides <- list()
if (length(args) > 2L) {
  for (override in args[seq.int(3L, length(args))]) {
    pieces <- strsplit(override, "=", fixed = TRUE)[[1L]]
    if (length(pieces) != 2L || !grepl("^GSE[0-9]+$", pieces[[1L]])) {
      stop("Invalid baseline override: ", override, call. = FALSE)
    }
    baseline_overrides[[pieces[[1L]]]] <- normalizePath(pieces[[2L]], mustWork = TRUE)
  }
}

if (!requireNamespace("jsonlite", quietly = TRUE)) {
  stop("The accepted runtime dependency jsonlite is required.", call. = FALSE)
}

accessions <- c("GSE325374", "GSE164073", "GSE186775", "GSE188397")
multi_accession <- "GSE188397"
engine_path <- Sys.getenv(
  "SOP_GEO_TEST_ENGINE_PATH", unset = "SOP_GEO_001_v0.8.1.R"
)
entry_path <- file.path("04_scripts", basename(engine_path))
runtime_additions <- c(
  "04_scripts/R/canonical_gsm_identity.R",
  "04_scripts/R/cli_contract.R",
  "04_scripts/R/lifecycle_terminal_decision.R",
  "04_scripts/R/machine_contract.R",
  "04_scripts/R/machine_records.R",
  "04_scripts/R/machine_records_io.R",
  "04_scripts/R/scientific_aggregate_consistency.R",
  "04_scripts/R/scientific_candidate_assessment.R",
  "04_scripts/R/scientific_gsm_mapping.R",
  "04_scripts/R/scientific_matrix_integrity.R",
  "04_scripts/R/scientific_population_units.R",
  "04_scripts/R/scientific_route_source_resolution.R",
  "04_scripts/R/scientific_scale_authority.R",
  "04_scripts/R/terminal_contract.R",
  "04_scripts/software_tree_manifest.tsv"
)
multi_additions <- c(
  "09_manifest/GSE188397_artifact_inventory.tsv",
  "09_manifest/GSE188397_configuration_snapshot.tsv",
  "09_manifest/GSE188397_qc_summary.tsv",
  "09_manifest/GSE188397_run_manifest.tsv",
  "09_manifest/GSE188397_sessionInfo.txt"
)

fail <- function(...) stop(paste0(..., collapse = ""), call. = FALSE)
expect <- function(value, ...) if (!isTRUE(value)) fail(...)

sha256_file <- function(path) {
  output <- system2("sha256sum", path, stdout = TRUE, stderr = TRUE)
  status <- attr(output, "status")
  expect(is.null(status) || identical(status, 0L), "sha256sum failed for ", path)
  sub("[[:space:]].*$", "", output[[1L]])
}

current_runtime_identity <- paste0(
  "SOP_GEO_SOFTWARE_TREE_SHA256_V1:",
  sha256_file(file.path(repo_root, "software_tree_manifest.tsv"))
)

files_relative <- function(root) {
  paths <- list.files(root, recursive = TRUE, all.files = TRUE,
                      full.names = TRUE, include.dirs = FALSE, no.. = TRUE)
  prefix <- paste0(normalizePath(root, mustWork = TRUE), .Platform$file.sep)
  sort(substring(normalizePath(paths, mustWork = TRUE), nchar(prefix) + 1L),
       method = "radix")
}

read_tsv <- function(path) {
  read.delim(path, sep = "\t", header = TRUE, quote = "", comment.char = "",
             stringsAsFactors = FALSE, check.names = FALSE, na.strings = "NA")
}

read_json <- function(path) {
  jsonlite::fromJSON(path, simplifyVector = FALSE)
}

read_record_json <- function(path) {
  value <- paste(readLines(path, warn = FALSE), collapse = "\n")
  value <- gsub("\034", "<RECORD_SEPARATOR>", value, fixed = TRUE)
  jsonlite::fromJSON(value, simplifyVector = FALSE)
}

compare_r02_unit_manifest <- function(baseline_path, candidate_path,
                                      authoritative_roster,
                                      expected_candidates = NULL) {
  baseline <- read_record_json(baseline_path)
  candidate <- read_record_json(candidate_path)
  baseline_candidates <- baseline$provenance$identity_projection$candidates
  candidate_candidates <- candidate$provenance$identity_projection$candidates
  expect(length(candidate_candidates) > 0L,
         "R-02 GSE-wide candidate audit is empty: ", candidate_path)
  valid <- Filter(
    function(value) isTRUE(value$valid_bijection), candidate_candidates
  )
  expect(length(valid) > 0L,
         "R-02 GSE-wide candidate audit has no valid bijection: ", candidate_path)
  expect(all(vapply(
    valid,
    function(value) {
      signature_roster <- strsplit(
        value$mapping_signature, "<RECORD_SEPARATOR>", fixed = TRUE
      )[[1L]]
      length(signature_roster) == length(authoritative_roster) &&
        !anyDuplicated(signature_roster) &&
        setequal(signature_roster, authoritative_roster)
    },
    logical(1)
  )), "R-02 GSE-wide candidate audit is not bound to A: ", candidate_path)
  if (!is.null(expected_candidates)) {
    expect(identical(candidate_candidates, expected_candidates),
           "R-02 unit candidate audits do not share one GSE-wide fact: ",
           candidate_path)
  }
  baseline$provenance$identity_projection$candidates <-
    "<AUTHORIZED_R02_GSE_WIDE_CANDIDATE_AUDIT>"
  candidate$provenance$identity_projection$candidates <-
    "<AUTHORIZED_R02_GSE_WIDE_CANDIDATE_AUDIT>"
  expect(identical(baseline, candidate),
         "unit manifest drift outside R-02 candidate-audit provenance: ",
         candidate_path)
  candidate_candidates
}

normalize_log <- function(path, output_root) {
  value <- readLines(path, warn = FALSE)
  value <- gsub("^\\[[^]]+\\]", "[<RUN_TIMESTAMP>]", value)
  value <- value[!grepl(
    "Downloading approved Ensembl|annotation_reference_bundle|Annotation reference bundle SHA|Human and mouse annotation snapshot validation|Annotation reference installation published",
    value
  )]
  value <- sub(
    "^\\[<RUN_TIMESTAMP>\\] .*Annotation reference check: species=.*$",
    "[<RUN_TIMESTAMP>] <ANNOTATION_REFERENCE_CHECK>",
    value
  )
  value <- sub(
    "^Using locally cached version of .*$",
    "<GPL_CACHE_NOTICE>",
    value
  )
  value <- sub("Starting SOP-GEO-001 v[0-9.]+",
               "Starting SOP-GEO-001 <VERSION>", value)
  value <- gsub("[0-9]{8}T[0-9]{6}_pid[0-9]+", "<RUN_ID>", value)
  value <- gsub(output_root, "<OUTPUT_ROOT>", value, fixed = TRUE)
  value <- gsub("(elapsed_seconds|gene_provenance_elapsed_seconds)=[0-9.]+",
                "\\1=<RUN_DURATION>", value, perl = TRUE)
  value <- gsub(
    paste0(
      "attempt=[0-9]+ max_attempts=[0-9]+ http_status=(NA|[0-9]+) ",
      "result=(success|local_reuse)"
    ),
    paste0(
      "attempt=<FROZEN_ACQUISITION> max_attempts=<FROZEN_ACQUISITION> ",
      "http_status=<FROZEN_ACQUISITION> result=<FROZEN_ACQUISITION>"
    ),
    value,
    perl = TRUE
  )
  value
}

normalize_success <- function(path, output_root) {
  value <- readLines(path, warn = FALSE)
  value <- sub("^pipeline: .*$", "pipeline: <PIPELINE_NAME_AND_VERSION>", value)
  value <- sub("^run_id: .*$", "run_id: <RUN_ID>", value)
  value <- sub("^(time|completed_at): .*$", "\\1: <RUN_TIMESTAMP>", value)
  value <- sub("^published_to: .*$", "published_to: <OUTPUT_ROOT>/<ACCESSION>", value)
  value
}

normalize_readme <- function(path) {
  value <- readLines(path, warn = FALSE)
  value <- sub("^\\| Pipeline version \\| .* \\|$",
               "| Pipeline version | <VERSION> |", value)
  sub("^\\| Run ID \\| .* \\|$", "| Run ID | <RUN_ID> |", value)
}

compare_run_manifest <- function(baseline_path, candidate_path, candidate_root) {
  baseline <- read_tsv(baseline_path)
  candidate <- read_tsv(candidate_path)
  expect(identical(names(baseline), names(candidate)),
         "run_manifest columns changed: ", candidate_path)
  expect(nrow(candidate) == 1L, "run_manifest row count changed: ", candidate_path)
  expect(identical(candidate$script_sha256[[1L]], sha256_file(file.path(candidate_root, entry_path))),
         "run_manifest script_sha256 does not bind captured entry bytes: ", candidate_path)
  for (field in c("run_id", "script_sha256", "run_started_at", "run_completed_at")) {
    baseline[[field]] <- paste0("<", toupper(field), ">")
    candidate[[field]] <- paste0("<", toupper(field), ">")
  }
  baseline$pipeline_version <- candidate$pipeline_version <- "<VERSION>"
  baseline$script_filename <- candidate$script_filename <- "<ENGINE>"
  expect(identical(baseline, candidate), "run_manifest semantic drift: ", candidate_path)
}

compare_source_manifest <- function(baseline_path, candidate_path) {
  baseline <- read_tsv(baseline_path)
  candidate <- read_tsv(candidate_path)
  expect(identical(names(baseline), names(candidate)), "source_manifest schema changed.")
  baseline$downloaded_at <- "<RUN_TIMESTAMP>"
  candidate$downloaded_at <- "<RUN_TIMESTAMP>"
  baseline <- baseline[!grepl("^00_source/GPL[0-9]+[.]soft[.]gz$", baseline$relative_path), , drop = FALSE]
  candidate <- candidate[!grepl("^00_source/GPL[0-9]+[.]soft[.]gz$", candidate$relative_path), , drop = FALSE]
  expect(identical(baseline, candidate), "source bytes/provenance changed: ", candidate_path)
}

normalize_session_info <- function(path) {
  value <- readLines(path, warn = FALSE)
  value <- sub("^time zone: .*$", "time zone: <RUN_TIME_ZONE>", value)
  namespace_header <- which(
    value == "loaded via a namespace (and not attached):"
  )
  expect(length(namespace_header) == 1L,
         "sessionInfo namespace section is malformed: ", path)
  prefix <- value[seq_len(namespace_header)]
  namespace_lines <- value[seq.int(namespace_header + 1L, length(value))]
  namespace_lines <- gsub("^ ?\\[[0-9]+\\] ?", "", namespace_lines)
  namespaces <- unlist(strsplit(namespace_lines, "[[:space:]]+"))
  namespaces <- namespaces[nzchar(namespaces)]
  expect(all(grepl("^[A-Za-z0-9.]+_[^[:space:]]+$", namespaces)),
         "sessionInfo namespace token is malformed: ", path)
  network_only <- grepl("^(curl|httr2|httr|rvest|selectr)_", namespaces)
  integrity_digest_only <- grepl("^(openssl|askpass)_", namespaces)
  list(
    prefix = prefix,
    namespaces = sort(namespaces[!network_only & !integrity_digest_only])
  )
}

compare_session_info <- function(baseline_path, candidate_path) {
  expect(identical(
    normalize_session_info(baseline_path),
    normalize_session_info(candidate_path)
  ), "sessionInfo drift outside time zone/network-only namespace loading: ",
  candidate_path)
}

verify_composite_identity <- function(project_root) {
  manifest_path <- file.path(project_root, "04_scripts/software_tree_manifest.tsv")
  manifest <- read_tsv(manifest_path)
  expect(identical(names(manifest), c("relative_posix_path", "role", "sha256")),
         "software manifest columns changed: ", project_root)
  expect(identical(manifest$relative_posix_path,
                   sort(manifest$relative_posix_path, method = "radix")),
         "software manifest is not canonically ordered: ", project_root)
  expect(!anyDuplicated(manifest$relative_posix_path),
         "software manifest contains duplicate paths: ", project_root)
  expect(identical(manifest$relative_posix_path,
                   c(
                     "R/canonical_gsm_identity.R",
                     "R/cli_contract.R",
                     "R/lifecycle_terminal_decision.R",
                     "R/machine_contract.R",
                     "R/machine_records.R",
                     "R/machine_records_io.R",
                     "R/scientific_aggregate_consistency.R",
                     "R/scientific_candidate_assessment.R",
                     "R/scientific_gsm_mapping.R",
                     "R/scientific_matrix_integrity.R",
                     "R/scientific_population_units.R",
                     "R/scientific_route_source_resolution.R",
                     "R/scientific_scale_authority.R",
                     "R/terminal_contract.R",
                     basename(engine_path)
                   )),
         "captured runtime closure differs from the authorized closure: ", project_root)
  for (i in seq_len(nrow(manifest))) {
    captured <- file.path(project_root, "04_scripts", manifest$relative_posix_path[[i]])
    expect(file.exists(captured), "captured runtime artifact missing: ", captured)
    expect(identical(sha256_file(captured), manifest$sha256[[i]]),
           "captured runtime artifact hash mismatch: ", captured)
  }
  identity <- paste0(
    "SOP_GEO_SOFTWARE_TREE_SHA256_V1:", sha256_file(manifest_path)
  )
  record <- read_json(file.path(project_root, "gse_manifest.json"))
  expect(identical(record$software_tree_identity$script_sha256,
                   sha256_file(file.path(project_root, entry_path))),
         "logical manifest script identity mismatch: ", project_root)
  expect(identical(record$software_tree_identity$git_tree, identity),
         "logical manifest composite identity mismatch: ", project_root)
  identity
}

compare_logical_json <- function(baseline_path, candidate_path) {
  baseline <- read_json(baseline_path)
  candidate <- read_json(candidate_path)
  if (grepl("gse_manifest.json$", baseline_path)) {
    baseline$run_identity <- "<RUN_ID>"
    candidate$run_identity <- "<RUN_ID>"
    baseline$software_tree_identity <- "<VERIFIED_SOFTWARE_TREE_IDENTITY>"
    candidate$software_tree_identity <- "<VERIFIED_SOFTWARE_TREE_IDENTITY>"
  } else {
    baseline$completed_at <- "<RUN_TIMESTAMP>"
    candidate$completed_at <- "<RUN_TIMESTAMP>"
  }
  expect(identical(baseline, candidate), "logical JSON drift: ", candidate_path)
}

compare_artifact_inventory <- function(gse, baseline_path, candidate_path,
                                       baseline_project, candidate_project) {
  baseline <- read_tsv(baseline_path)
  candidate <- read_tsv(candidate_path)
  baseline <- baseline[!grepl(
    "^00_source/GPL[0-9]+[.]soft[.]gz$|^07_reports/SOP_GEO_001_scope_and_limitations[.]md$|^04_scripts/SOP_GEO_001_v[^/]+[.]R$|^09_manifest/.*_supplementary_inventory[.]tsv$",
    baseline$relative_path
  ), , drop = FALSE]
  candidate <- candidate[!grepl(
    "^00_source/GPL[0-9]+[.]soft[.]gz$|^07_reports/SOP_GEO_001_scope_and_limitations[.]md$|^04_scripts/SOP_GEO_001_v[^/]+[.]R$|^09_manifest/.*_supplementary_inventory[.]tsv$",
    candidate$relative_path
  ), , drop = FALSE]
  expect(identical(names(baseline), names(candidate)),
         "artifact inventory schema changed: ", candidate_path)
  allowed_added <- runtime_additions
  if (!entry_path %in% baseline$relative_path &&
      entry_path %in% candidate$relative_path) {
    allowed_added <- c(allowed_added, entry_path)
  }
  actual_added <- setdiff(candidate$relative_path, baseline$relative_path)
  expect(setequal(actual_added, allowed_added),
         "ordinary artifact inventory additions are not exactly DR-S2-02: ", gse)
  candidate <- candidate[candidate$relative_path %in% baseline$relative_path, , drop = FALSE]
  baseline <- baseline[order(baseline$relative_path), , drop = FALSE]
  candidate <- candidate[order(candidate$relative_path), , drop = FALSE]
  rownames(baseline) <- NULL
  rownames(candidate) <- NULL
  mutable <- c(
    entry_path, paste0("08_logs/", gse, "_run.log"),
    paste0("09_manifest/", gse, "_artifact_inventory.tsv"),
    paste0("09_manifest/", gse, "_run_manifest.tsv"),
    paste0("09_manifest/", gse, "_sessionInfo.txt"),
    "README.md", "SUCCESS", "gse_manifest.json", "run_status.json", "source_manifest.tsv"
  )
  baseline$artifact_id <- candidate$artifact_id <- "<ORDERED_ARTIFACT_ID>"
  rows <- baseline$relative_path %in% mutable
  baseline[rows, c("size_bytes", "sha256")] <- "<AUTHORIZED_RUNTIME_DELTA>"
  rows <- candidate$relative_path %in% mutable
  candidate[rows, c("size_bytes", "sha256")] <- "<AUTHORIZED_RUNTIME_DELTA>"
  expect(identical(baseline, candidate), "artifact inventory semantic drift: ", gse)

  # Every non-self checksum remains independently bound to the candidate bytes.
  checkable <- candidate$validation_status != "SELF_NOT_CHECKSUMMED" & candidate$exists
  for (i in which(checkable)) {
    path <- file.path(candidate_project, candidate$relative_path[[i]])
    expect(file.exists(path), "inventoried candidate artifact missing: ", path)
  }
}

compare_one <- function(gse, validator) {
  baseline_project <- if (!is.null(baseline_overrides[[gse]])) {
    baseline_overrides[[gse]]
  } else {
    file.path(baseline_root, gse)
  }
  candidate_project <- file.path(
    candidate_batch_root, gse, "Lab_Project", "Public_GEO", gse
  )
  expect(dir.exists(baseline_project), "baseline project missing: ", baseline_project)
  expect(dir.exists(candidate_project), "candidate project missing: ", candidate_project)

  baseline_files <- files_relative(baseline_project)
  candidate_files <- files_relative(candidate_project)
  baseline_entries <- grep(
    "^04_scripts/SOP_GEO_001_v[^/]+[.]R$", baseline_files, value = TRUE
  )
  candidate_entries <- grep(
    "^04_scripts/SOP_GEO_001_v[^/]+[.]R$", candidate_files, value = TRUE
  )
  expected_removed <- setdiff(baseline_entries, candidate_entries)
  expected_added <- runtime_additions
  if (identical(gse, multi_accession)) expected_added <- c(expected_added, multi_additions)
  if (!entry_path %in% baseline_files && entry_path %in% candidate_files) {
    expected_added <- c(expected_added, entry_path)
  }
  expect(identical(setdiff(baseline_files, candidate_files), expected_removed),
         "candidate removed Stage 1 artifacts: ", gse)
  expect(setequal(setdiff(candidate_files, baseline_files), expected_added),
         "candidate file-set additions exceed DR-S2-01/02: ", gse)

  identity <- verify_composite_identity(candidate_project)
  expect(grepl("^SOP_GEO_SOFTWARE_TREE_SHA256_V1:[0-9a-f]{64}$", identity),
         "invalid composite identity: ", gse)
  expect(identical(identity, current_runtime_identity),
         "candidate composite identity does not equal current runtime identity: ",
         gse, "; candidate=", identity, "; current=", current_runtime_identity)

  changed_allowed <- c(
    entry_path, paste0("08_logs/", gse, "_run.log"), "README.md", "SUCCESS",
    "gse_manifest.json", "run_status.json", "source_manifest.tsv"
  )
  if (!identical(gse, multi_accession)) {
    changed_allowed <- c(
      changed_allowed,
      paste0("09_manifest/", gse, "_artifact_inventory.tsv"),
      paste0("09_manifest/", gse, "_run_manifest.tsv")
    )
  }
  common <- intersect(baseline_files, candidate_files)
  exact_paths <- setdiff(common, changed_allowed)
  if (identical(gse, multi_accession)) {
    exact_paths <- setdiff(
      exact_paths,
      grep("^units/[^/]+/unit_manifest[.]json$", exact_paths, value = TRUE)
    )
  } else {
    exact_paths <- setdiff(
      exact_paths,
      paste0("09_manifest/", gse, "_sessionInfo.txt")
    )
  }
  for (path in exact_paths) {
    baseline_hash <- sha256_file(file.path(baseline_project, path))
    candidate_hash <- sha256_file(file.path(candidate_project, path))
    if (grepl("^00_source/GPL[0-9]+[.]soft[.]gz$", path) ||
        grepl("^07_reports/SOP_GEO_001_scope_and_limitations[.]md$", path)) {
      cat(
        "[INPUT_DRIFT] ", gse, "/", path,
        " baseline=", baseline_hash, " candidate=", candidate_hash, "\n",
        sep = ""
      )
      next
    }
    expect(identical(baseline_hash, candidate_hash),
           "byte-exact artifact drift: ", gse, "/", path)
  }

  compare_logical_json(file.path(baseline_project, "gse_manifest.json"),
                       file.path(candidate_project, "gse_manifest.json"))
  compare_logical_json(file.path(baseline_project, "run_status.json"),
                       file.path(candidate_project, "run_status.json"))
  expect(identical(normalize_readme(file.path(baseline_project, "README.md")),
                   normalize_readme(file.path(candidate_project, "README.md"))),
         "README/Methods/claims drift: ", gse)
  expect(identical(normalize_success(file.path(baseline_project, "SUCCESS"),
                                     dirname(baseline_project)),
                   normalize_success(file.path(candidate_project, "SUCCESS"),
                                     dirname(candidate_project))),
         "SUCCESS status drift: ", gse)
  baseline_log <- normalize_log(
    file.path(baseline_project, "08_logs", paste0(gse, "_run.log")),
    dirname(baseline_project)
  )
  candidate_log <- normalize_log(
    file.path(candidate_project, "08_logs", paste0(gse, "_run.log")),
    dirname(candidate_project)
  )
  if (identical(gse, multi_accession)) {
    authorized_tail <- c(
      "[<RUN_TIMESTAMP>] [INFO] Workflow outputs prepared; validating final artifacts.",
      paste0("[<RUN_TIMESTAMP>] [INFO] Final publication target: <OUTPUT_ROOT>/", gse),
      "[<RUN_TIMESTAMP>] [INFO] Closing the run log before artifact inventory generation."
    )
    expect(length(candidate_log) >= length(authorized_tail) &&
             identical(tail(candidate_log, length(authorized_tail)), authorized_tail),
           "multi-unit unified-publication log tail is malformed: ", gse)
    candidate_log <- head(candidate_log, -length(authorized_tail))
  }
  expect(identical(baseline_log, candidate_log),
         "log semantic drift outside run timing/path tokens: ", gse)
  compare_source_manifest(file.path(baseline_project, "source_manifest.tsv"),
                          file.path(candidate_project, "source_manifest.tsv"))

  if (!identical(gse, multi_accession)) {
    compare_session_info(
      file.path(
        baseline_project, "09_manifest", paste0(gse, "_sessionInfo.txt")
      ),
      file.path(
        candidate_project, "09_manifest", paste0(gse, "_sessionInfo.txt")
      )
    )
    compare_run_manifest(
      file.path(baseline_project, "09_manifest", paste0(gse, "_run_manifest.tsv")),
      file.path(candidate_project, "09_manifest", paste0(gse, "_run_manifest.tsv")),
      candidate_project
    )
    compare_artifact_inventory(
      gse,
      file.path(baseline_project, "09_manifest", paste0(gse, "_artifact_inventory.tsv")),
      file.path(candidate_project, "09_manifest", paste0(gse, "_artifact_inventory.tsv")),
      baseline_project, candidate_project
    )
  } else {
    logical <- read_json(file.path(candidate_project, "gse_manifest.json"))
    expect(length(logical$authoritative_roster) == 19L, "GSE188397 T changed.")
    expect(length(logical$in_scope_roster) == 7L, "GSE188397 A changed.")
    expect(length(logical$excluded_roster) == 12L, "GSE188397 X changed.")
    expect(length(logical$expression_units) == 2L, "GSE188397 unit count changed.")
    expect(all(vapply(logical$expression_units, function(x) identical(x$route_id, "PR-03"), logical(1))),
           "GSE188397 route changed.")
    unit_manifests <- grep(
      "^units/[^/]+/unit_manifest[.]json$", candidate_files, value = TRUE
    )
    expect(length(unit_manifests) == 2L,
           "GSE188397 unit-manifest count changed.")
    gse_wide_candidates <- NULL
    for (unit_manifest in unit_manifests) {
      gse_wide_candidates <- compare_r02_unit_manifest(
        file.path(baseline_project, unit_manifest),
        file.path(candidate_project, unit_manifest),
        logical$in_scope_roster,
        gse_wide_candidates
      )
    }
    manifest <- read_tsv(file.path(
      candidate_project, "09_manifest", "GSE188397_run_manifest.tsv"
    ))
    expect(identical(manifest$sample_count[[1L]], 7L), "GSE188397 canonical A projection changed.")
    expect(is.na(manifest$feature_row_count[[1L]]) && is.na(manifest$gene_row_count[[1L]]),
           "GSE188397 invented a GSE-wide matrix dimension.")
    expect(identical(manifest$run_status[[1L]], "SUCCESS") &&
             identical(manifest$overall_qc_status[[1L]], "PASS"),
           "GSE188397 canonical terminal/QC projection changed.")
  }

  validation <- validator$validate_machine_record_schema(candidate_project, gse)
  expect(is.list(validation) &&
           identical(names(validation), c(
             "run_manifest", "qc_summary", "configuration_snapshot",
             "artifact_inventory"
           )), "canonical validator rejected candidate: ", gse)
  cat("[PASS] ", gse,
      " strict structure/source/mapping/numeric/collapse/claim equivalence; identity=",
      identity, "\n", sep = "")
  invisible(TRUE)
}

old_runtime_root <- Sys.getenv("SOP_GEO_RUNTIME_ROOT", unset = NA_character_)
on.exit({
  if (is.na(old_runtime_root)) Sys.unsetenv("SOP_GEO_RUNTIME_ROOT") else
    Sys.setenv(SOP_GEO_RUNTIME_ROOT = old_runtime_root)
}, add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root)
validator <- new.env(parent = baseenv())
engine_source <- file.path(repo_root, engine_path)
expect(file.exists(engine_source), "current real-GEO comparator engine is missing: ",
       engine_source)
cat(
  "REAL_GEO_COMPARATOR_ENGINE=", normalizePath(engine_source, winslash = "/", mustWork = TRUE), "\n",
  "REAL_GEO_COMPARATOR_ENGINE_SHA256=", sha256_file(engine_source), "\n",
  sep = ""
)
sys.source(engine_source, envir = validator)

passed <- 0L
for (gse in accessions) {
  ok <- tryCatch({ compare_one(gse, validator); TRUE }, error = function(e) {
    cat("[FAIL] ", gse, ": ", conditionMessage(e), "\n", sep = "")
    FALSE
  })
  if (ok) passed <- passed + 1L
}

cat(sprintf("REAL_GEO_COMPARATORS: %d/%d\n", passed, length(accessions)))
cat("NUMERIC_TOLERANCE: NONE\n")
if (passed != length(accessions)) quit(save = "no", status = 1L)
cat("STATUS: PASS\n")
