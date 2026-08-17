# Stage 2.2 contract-test helpers. Test authority only; never production-loaded.

stage2_2_fail <- function(...) stop(paste0(..., collapse = ""), call. = FALSE)

stage2_2_expect_true <- function(value, message) {
  if (!isTRUE(value)) stage2_2_fail(message)
  invisible(TRUE)
}

stage2_2_expect_identical <- function(actual, expected, message) {
  if (!identical(actual, expected)) {
    stage2_2_fail(
      message, "\nExpected: ", paste(capture.output(str(expected)), collapse = " "),
      "\nActual: ", paste(capture.output(str(actual)), collapse = " ")
    )
  }
  invisible(TRUE)
}

stage2_2_error <- function(fn) tryCatch({ fn(); NULL }, error = identity)

stage2_2_load_api <- function(engine_path = "SOP_GEO_001_v0.8.1.R") {
  api <- new.env(parent = baseenv())
  sys.source(engine_path, envir = api)
  api
}

stage2_2_sha256_text <- function(api, value) {
  path <- tempfile("stage2_2_digest_")
  on.exit(unlink(path, force = TRUE), add = TRUE)
  writeChar(value, path, eos = NULL, useBytes = TRUE)
  api$sha256_file_machine(path)
}

stage2_2_binding_digest <- function(api, value) {
  canonical <- paste(c(
    typeof(value), paste(class(value), collapse = ","), length(value),
    paste(names(value), collapse = "\034"), paste(is.na(value), collapse = ","),
    paste(encodeString(as.character(value), quote = "\""), collapse = "\034")
  ), collapse = "\035")
  stage2_2_sha256_text(api, canonical)
}

stage2_2_machine_paths <- function(root, accession) {
  list(
    manifest = file.path(root, "09_manifest", paste0(accession, "_run_manifest.tsv")),
    qc = file.path(root, "09_manifest", paste0(accession, "_qc_summary.tsv")),
    configuration = file.path(
      root, "09_manifest", paste0(accession, "_configuration_snapshot.tsv")
    ),
    inventory = file.path(
      root, "09_manifest", paste0(accession, "_artifact_inventory.tsv")
    ),
    log = file.path(root, "08_logs", paste0(accession, "_run.log"))
  )
}

stage2_2_make_project <- function(api, accession = "GSE922001") {
  root <- tempfile("stage2_2_validator_")
  for (directory in c("04_scripts", "07_reports", "08_logs", "09_manifest")) {
    dir.create(file.path(root, directory), recursive = TRUE, showWarnings = FALSE)
  }
  paths <- stage2_2_machine_paths(root, accession)
  runtime <- api$capture_current_runtime(root)
  writeLines(c(
    paste0("# ", accession), "", "## Run Summary", "", "Run status: SUCCESS",
    "", "## Review Notes", "", "Synthetic Stage 2.2 validator fixture."
  ), file.path(root, "README.md"), useBytes = TRUE)
  writeLines("status: SUCCESS", file.path(root, "SUCCESS"), useBytes = TRUE)
  writeLines("synthetic log", paths$log, useBytes = TRUE)
  evidence_relative <- file.path("07_reports", paste0(accession, "_evidence.tsv"))
  writeLines("synthetic evidence", file.path(root, evidence_relative), useBytes = TRUE)

  qc <- api$build_qc_summary(
    status = rep("PASS", length(api$CORE_QC_CHECKS)),
    observed_value = rep("synthetic", length(api$CORE_QC_CHECKS)),
    action_required_code = rep("NONE", length(api$CORE_QC_CHECKS)),
    evidence_path = rep(evidence_relative, length(api$CORE_QC_CHECKS)),
    note = rep("Synthetic Stage 2.2 fixture.", length(api$CORE_QC_CHECKS))
  )
  api$write_canonical_tsv(qc, paths$qc)
  configuration <- api$build_configuration_snapshot(accession)
  api$write_canonical_tsv(configuration, paths$configuration)
  manifest <- api$build_run_manifest_record(
    accession = accession, run_id = "stage2_2_fixture", run_status = "SUCCESS",
    overall_qc_status = "PASS", action_required_code = "NONE",
    pipeline_name = api$PIPELINE_NAME, pipeline_version = api$PIPELINE_VERSION,
    script_filename = runtime$filename, script_sha256 = runtime$sha256,
    run_started_at = as.POSIXct("2026-08-09 12:00:00", tz = "UTC"),
    run_completed_at = as.POSIXct("2026-08-09 12:01:00", tz = "UTC"),
    technology = "rnaseq", expression_scale = "rnaseq_raw_counts",
    selected_source_type = "ncbi_geo_uniform_counts",
    selected_source_name = "NCBI GEO uniformly computed RNA-seq counts",
    sample_count = 2L, sample_mapping_status = "COMPLETE",
    feature_row_count = 3L, gene_row_count = NA_integer_,
    annotation_reference_status = "NOT_APPLICABLE",
    annotation_reference_id = NA_character_,
    annotation_reference_release = NA_character_,
    gene_level_status = "NOT_APPLICABLE",
    qc_summary_path = file.path("09_manifest", basename(paths$qc)),
    configuration_snapshot_path = file.path("09_manifest", basename(paths$configuration)),
    artifact_inventory_path = file.path("09_manifest", basename(paths$inventory)),
    run_log_path = file.path("08_logs", basename(paths$log))
  )
  api$write_canonical_tsv(manifest, paths$manifest)
  inventory <- api$build_artifact_inventory(
    root, accession, "SUCCESS", paths$inventory
  )
  api$write_canonical_tsv(inventory, paths$inventory)
  api$validate_machine_record_schema(root, accession)
  list(root = root, accession = accession, paths = paths)
}

stage2_2_clone_project <- function(source) {
  target <- tempfile("stage2_2_validator_clone_")
  dir.create(target)
  directories <- list.dirs(source, recursive = TRUE, full.names = TRUE)
  relative_directories <- substring(directories, nchar(source) + 2L)
  for (relative in relative_directories[nzchar(relative_directories)]) {
    dir.create(file.path(target, relative), recursive = TRUE)
  }
  files <- list.files(
    source, recursive = TRUE, full.names = TRUE, all.files = TRUE,
    include.dirs = FALSE, no.. = TRUE
  )
  relative_files <- substring(files, nchar(source) + 2L)
  copied <- file.copy(files, file.path(target, relative_files))
  stage2_2_expect_true(all(copied), "Could not clone Stage 2.2 validator fixture.")
  target
}

stage2_2_mutate_record <- function(api, path, fn) {
  record <- api$read_canonical_tsv(path)
  record <- fn(record)
  api$write_canonical_tsv(record, path)
}

stage2_2_validator_observation <- function(api, root, accession) {
  error <- stage2_2_error(function() api$validate_machine_record_schema(root, accession))
  if (is.null(error)) {
    return(list(result = "accept", class = NA_character_, message = NA_character_))
  }
  list(
    result = "reject", class = paste(class(error), collapse = "/"),
    message = conditionMessage(error)
  )
}

stage2_2_validator_matrix <- function(api) {
  base <- stage2_2_make_project(api)
  on.exit(unlink(base$root, recursive = TRUE, force = TRUE), add = TRUE)
  rows <- list()
  add <- function(id, expected, mutate, prepare = NULL) {
    root <- stage2_2_clone_project(base$root)
    on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
    paths <- stage2_2_machine_paths(root, base$accession)
    if (!is.null(prepare)) {
      prepare(root, paths)
      control <- stage2_2_validator_observation(api, root, base$accession)
      stage2_2_expect_identical(
        control$result, "accept",
        paste0("Prepared validator control was not accepted for ", id, ".")
      )
    }
    mutate(root, paths)
    observed <- stage2_2_validator_observation(api, root, base$accession)
    rows[[length(rows) + 1L]] <<- data.frame(
      id = id, expected = expected, observed = observed$result,
      condition_class = observed$class, diagnostic = observed$message,
      stringsAsFactors = FALSE
    )
  }
  add("missing_canonical", "reject", function(root, paths) unlink(paths$configuration))
  add("removed_column", "reject", function(root, paths) {
    stage2_2_mutate_record(api, paths$qc, function(x) x[, -ncol(x), drop = FALSE])
  })
  add("added_column", "reject", function(root, paths) {
    stage2_2_mutate_record(api, paths$qc, function(x) { x$extra <- "x"; x })
  })
  add("reordered_column", "reject", function(root, paths) {
    stage2_2_mutate_record(api, paths$qc, function(x) x[, rev(names(x)), drop = FALSE])
  })
  add("bad_run_status", "reject", function(root, paths) {
    stage2_2_mutate_record(api, paths$manifest, function(x) { x$run_status <- "RUNNING"; x })
  })
  add("bad_reason", "reject", function(root, paths) {
    stage2_2_mutate_record(api, paths$manifest, function(x) {
      x$failure_reason_code <- "OUT_OF_VOCABULARY_REASON"; x
    })
  }, prepare = function(root, paths) {
    stage2_2_mutate_record(api, paths$manifest, function(x) {
      x$run_status <- "FAILED"
      x$overall_qc_status <- "FAIL"
      x$action_required_code <- "CONTACT_MAINTAINER"
      x$failure_stage <- "PIPELINE_EXECUTION"
      x$failure_reason_code <- "PIPELINE_ERROR"
      x
    })
    stage2_2_mutate_record(api, paths$qc, function(x) {
      x$status[[1L]] <- "FAIL"
      x$action_required_code[[1L]] <- "CONTACT_MAINTAINER"
      x
    })
  })
  add("bad_action", "reject", function(root, paths) {
    stage2_2_mutate_record(api, paths$manifest, function(x) { x$action_required_code <- "OTHER"; x })
  })
  add("bad_qc_value", "reject", function(root, paths) {
    stage2_2_mutate_record(api, paths$qc, function(x) { x$status[[1L]] <- "OTHER"; x })
  })
  add("removed_qc_identity", "reject", function(root, paths) {
    stage2_2_mutate_record(api, paths$qc, function(x) x[-1L, , drop = FALSE])
  })
  add("duplicate_qc_identity", "reject", function(root, paths) {
    stage2_2_mutate_record(api, paths$qc, function(x) { x$check_id[[2L]] <- x$check_id[[1L]]; x })
  })
  add("reordered_qc_identity", "reject", function(root, paths) {
    stage2_2_mutate_record(api, paths$qc, function(x) x[rev(seq_len(nrow(x))), , drop = FALSE])
  })
  add("overall_qc_mismatch", "reject", function(root, paths) {
    stage2_2_mutate_record(api, paths$manifest, function(x) { x$overall_qc_status <- "FAIL"; x })
  })
  add("absolute_path", "reject", function(root, paths) {
    stage2_2_mutate_record(api, paths$manifest, function(x) { x$run_log_path <- "/tmp/outside"; x })
  })
  add("parent_path", "reject", function(root, paths) {
    stage2_2_mutate_record(api, paths$manifest, function(x) { x$run_log_path <- "../outside"; x })
  })
  add("missing_artifact", "reject", function(root, paths) {
    stage2_2_mutate_record(api, paths$inventory, function(x) {
      i <- which(grepl("_evidence.tsv$", x$relative_path))[[1L]]
      x$relative_path[[i]] <- "07_reports/missing.tsv"; x
    })
  })
  add("malformed_sha", "reject", function(root, paths) {
    stage2_2_mutate_record(api, paths$inventory, function(x) {
      i <- which(!is.na(x$sha256))[[1L]]; x$sha256[[i]] <- "BAD"; x
    })
  })
  add("entry_hash_mismatch", "reject", function(root, paths) {
    stage2_2_mutate_record(api, paths$inventory, function(x) {
      entry_name <- basename(engine_path)
      i <- which(basename(x$relative_path) == entry_name)[[1L]]
      if (is.na(i) || !length(i)) {
        stage2_2_fail("expected owner record entry_hash_mismatch is missing")
      }
      x$sha256[[i]] <- strrep("a", 64L); x
    })
  })
  add("duplicate_artifact_path", "reject", function(root, paths) {
    stage2_2_mutate_record(api, paths$inventory, function(x) {
      x$relative_path[[2L]] <- x$relative_path[[1L]]; x
    })
  })
  add("nonentry_same_length_tamper", "accept", function(root, paths) {
    value <- readBin(paths$log, "raw", n = file.info(paths$log)$size)
    value[[1L]] <- as.raw(bitwXor(as.integer(value[[1L]]), 1L))
    writeBin(value, paths$log, useBytes = TRUE)
  })
  add("readme_same_length_tamper", "accept", function(root, paths) {
    path <- file.path(root, "README.md")
    value <- readBin(path, "raw", n = file.info(path)$size)
    value[[1L]] <- as.raw(bitwXor(as.integer(value[[1L]]), 1L))
    writeBin(value, path, useBytes = TRUE)
  })
  add("repeat_serialization_control", "accept", function(root, paths) {
    record <- api$read_canonical_tsv(paths$manifest)
    first <- tempfile("stage2_2_first_"); second <- tempfile("stage2_2_second_")
    on.exit(unlink(c(first, second), force = TRUE), add = TRUE)
    api$write_canonical_tsv(record, first); api$write_canonical_tsv(record, second)
    stage2_2_expect_identical(
      readBin(first, "raw", n = file.info(first)$size),
      readBin(second, "raw", n = file.info(second)$size),
      "Canonical serialization is not deterministic."
    )
  })
  do.call(rbind, rows)
}
