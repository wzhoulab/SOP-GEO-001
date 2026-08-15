#!/usr/bin/env Rscript

# Long-term current-product CLI, repository, acquisition and failure contracts.
# All external operations are injected local fakes. No real GEO or network call.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) != 1L) {
  stop("Could not resolve the current engineering test path.", call. = FALSE)
}
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root)
Sys.setenv(TZ = "UTC")
source("tests/lib/stage2_5_contract_helpers.R", local = TRUE)

CANDIDATE_NAME <- "SOP_GEO_001_v0.9.0.R"
CANDIDATE <- normalizePath(CANDIDATE_NAME, mustWork = TRUE)
EXPECTED_VERSION <- "0.9.0"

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

source_root <- tempfile("sop_geo_current_engineering_source_")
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
source_files <- list.files(
  source_root, recursive = TRUE, all.files = TRUE, no.. = TRUE
)
setwd(source_previous)

official_url <- paste0(
  "https://ftp.ncbi.nlm.nih.gov/geo/series/",
  "GSE900nnn/GSE900001/soft/GSE900001_family.soft.gz"
)
http_error <- function(status, url = official_url) {
  structure(
    list(
      message = paste0("HTTP ", status, " synthetic response."),
      call = NULL, status = as.integer(status), url = url
    ),
    class = c("sop_geo_http_error", "error", "condition")
  )
}
transport_error <- function(message, url = official_url) {
  structure(
    list(message = message, call = NULL, url = url),
    class = c("sop_geo_transport_error", "error", "condition")
  )
}
run_retry <- function(sequence) {
  calls <- 0L
  sleeps <- numeric()
  value <- api$retry_network_request(
    "series_soft", official_url,
    operation_fn = function(attempt) {
      calls <<- calls + 1L
      current <- sequence[[attempt]]
      if (inherits(current, "condition")) stop(current)
      current
    },
    sleep_fn = function(seconds) sleeps <<- c(sleeps, seconds)
  )
  list(value = value, calls = calls, sleeps = sleeps)
}

main_expressions <- as.list(body(api$main))[-1L]
reference_api <- new.env(parent = environment(api$main))
extract_reference_local <- function(name) {
  hits <- Filter(
    function(expr) {
      is.call(expr) && identical(expr[[1L]], as.name("<-")) &&
        identical(as.character(expr[[2L]]), name)
    },
    main_expressions
  )
  if (length(hits) != 1L) {
    fail(
      "Expected one current main-local reference helper ", name,
      "; found ", length(hits), "."
    )
  }
  eval(hits[[1L]], envir = reference_api)
}
for (name in c(
  "safe_character", "strip_ensembl_version", "is_valid_entrez_id",
  "annotation_reference_spec", "validate_annotation_snapshot_manifest",
  "build_annotation_reference_index", "load_annotation_snapshot",
  "inspect_annotation_reference_installation", "ensure_annotation_snapshot"
)) {
  extract_reference_local(name)
}
reference_api$run_id <- "synthetic_engineering_reference_install"
reference_api$log_message <- function(...) invisible(NULL)

selection_api <- new.env(parent = environment(api$main))
extract_selection_local <- function(name) {
  if (exists(name, envir = api, inherits = FALSE)) {
    assign(name, get(name, envir = api, inherits = FALSE), envir = selection_api)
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
    fail(
      "Expected one current main-local selection helper ", name,
      "; found ", length(hits), "."
    )
  }
  eval(hits[[1L]], envir = selection_api)
}
for (name in c(
  "%||%", "normalize_name", "find_column", "safe_character",
  "is_geo_expression_object", "geo_platform_id", "extract_geo_payload",
  "classify_geo_object_assay_eligibility", "choose_geo_object",
  "build_series_matrix_screening_source_decisions",
  "metadata_identity_field_columns", "audit_metadata_field_bijections",
  "project_metadata_title_prefix",
  "audit_metadata_title_prefix_bijection", "build_sample_mapping",
  "derive_validated_gsm_mapping_fact", "derive_matrix_integrity_fact",
  "validate_matrix_integrity_fact",
  "assemble_expression_scale_evidence_bundle",
  "derive_expression_scale_fact",
  "rank_supplementary_files", "bind_supplementary_candidate_evidence",
  "build_ncbi_rnaseq_data_from_local_files"
)) {
  extract_selection_local(name)
}
selection_api$is_geo_expression_object <- function(x) {
  is.list(x) && !is.null(x$payload)
}
selection_api$geo_platform_id <- function(x) x$payload$platform_id
selection_api$extract_geo_payload <- function(x) x$payload
selection_api$log_message <- function(...) invisible(NULL)
selection_api$classify_expression_scale <- function(
    expr, context_text = "", authoritative_text = "",
    source_type = "", technology = "unknown",
    candidate_specific_authoritative = FALSE) {
  integrity <- stage2_5_test_integrity_bundle(
    selection_api, expr, "TEST-engineering-scale-owner"
  )
  evidence <- selection_api$assemble_expression_scale_evidence_bundle(
    scope_id = "TEST:engineering-scale-owner",
    source_type = source_type,
    source_identity = integrity$integrity_fact$source_identity,
    technology = technology,
    context_text = context_text,
    authoritative_text = authoritative_text,
    candidate_specific_authoritative = candidate_specific_authoritative,
    sample_description_evidence = NULL,
    gsm_value_evidence = NULL
  )
  selection_api$derive_expression_scale_fact(
    integrity$integrity_fact, evidence
  )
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

with_controlled_checksum_path <- function(bin_dir, artifact_path, fn) {
  old_path <- Sys.getenv("PATH", unset = NA_character_)
  old_artifact <- Sys.getenv(
    "SOP_GEO_TEST_CHECKSUM_PATH", unset = NA_character_
  )
  on.exit({
    if (is.na(old_path)) Sys.unsetenv("PATH") else Sys.setenv(PATH = old_path)
    if (is.na(old_artifact)) {
      Sys.unsetenv("SOP_GEO_TEST_CHECKSUM_PATH")
    } else {
      Sys.setenv(SOP_GEO_TEST_CHECKSUM_PATH = old_artifact)
    }
  }, add = TRUE)
  Sys.setenv(
    PATH = bin_dir,
    SOP_GEO_TEST_CHECKSUM_PATH = artifact_path
  )
  fn()
}

write_checksum_shim <- function(
    bin_dir, backend, mode, digest = NULL, marker_path = NULL) {
  backend <- match.arg(backend, c("sha256sum", "shasum"))
  mode <- match.arg(
    mode, c("success", "failure", "empty", "invalid", "multiline")
  )
  dir.create(bin_dir, recursive = TRUE, showWarnings = FALSE)
  shim_path <- file.path(bin_dir, backend)
  argument_check <- if (identical(backend, "sha256sum")) {
    paste0(
      'if [ "$#" -ne 1 ] || [ "$1" != ',
      '"$SOP_GEO_TEST_CHECKSUM_PATH" ]; then exit 41; fi'
    )
  } else {
    paste0(
      'if [ "$#" -ne 3 ] || [ "$1" != "-a" ] || ',
      '[ "$2" != "256" ] || [ "$3" != ',
      '"$SOP_GEO_TEST_CHECKSUM_PATH" ]; then exit 42; fi'
    )
  }
  artifact_argument <- if (identical(backend, "sha256sum")) {
    '"$1"'
  } else {
    '"$3"'
  }
  marker_line <- if (!is.null(marker_path)) {
    sprintf("printf 'called\\n' > %s", shQuote(marker_path))
  } else {
    character()
  }
  result <- switch(
    mode,
    success = sprintf(
      "printf '%%s  %%s\\n' '%s' %s", digest, artifact_argument
    ),
    failure = c(
      "printf '%s\\n' 'synthetic checksum backend failure' >&2",
      "exit 23"
    ),
    empty = "exit 0",
    invalid = sprintf(
      "printf '%%s  %%s\\n' 'not-a-sha256' %s", artifact_argument
    ),
    multiline = c(
      sprintf(
        "printf '%%s  %%s\\n' '%s' %s",
        paste(rep("0", 64L), collapse = ""), artifact_argument
      ),
      sprintf(
        "printf '%%s  %%s\\n' '%s' %s",
        paste(rep("1", 64L), collapse = ""), artifact_argument
      )
    )
  )
  writeLines(
    c("#!/bin/sh", argument_check, marker_line, result), shim_path
  )
  Sys.chmod(shim_path, mode = "0755")
  shim_path
}

REFERENCE_CANONICAL <- api$ANNOTATION_REFERENCE_CANONICAL_FILES
REFERENCE_FIXTURE_ROOT <- file.path(
  "tests", "fixtures", "annotation_reference"
)
REFERENCE_FIXTURE_SOURCES <- c(
  file.path(
    REFERENCE_FIXTURE_ROOT,
    "ensembl110_human_gene_crosswalk_fixture.tsv"
  ),
  file.path(
    REFERENCE_FIXTURE_ROOT,
    "ensembl110_human_gene_crosswalk_fixture.manifest.tsv"
  ),
  file.path(
    REFERENCE_FIXTURE_ROOT,
    "ensembl110_mouse_gene_crosswalk_fixture.tsv"
  ),
  file.path(
    REFERENCE_FIXTURE_ROOT,
    "ensembl110_mouse_gene_crosswalk_fixture.manifest.tsv"
  )
)

read_reference_manifest <- function(path) {
  utils::read.delim(
    path, stringsAsFactors = FALSE, check.names = FALSE,
    quote = "", comment.char = "", colClasses = "character",
    na.strings = character()
  )
}

make_reference_fixture <- function(modifier = NULL, members = NULL) {
  source_root <- tempfile("engineering_reference_source_")
  dir.create(source_root)
  copied <- file.copy(
    REFERENCE_FIXTURE_SOURCES, file.path(source_root, REFERENCE_CANONICAL)
  )
  expect_true(all(copied), "Could not copy synthetic reference artifacts.")
  if (!is.null(modifier)) modifier(source_root)
  if (is.null(members)) members <- REFERENCE_CANONICAL
  bundle <- tempfile("engineering_reference_", fileext = ".tar.gz")
  previous <- setwd(source_root)
  on.exit(setwd(previous), add = TRUE)
  utils::tar(bundle, files = members, compression = "gzip", tar = "tar")
  manifests <- lapply(c("human", "mouse"), function(species) {
    path <- file.path(
      source_root,
      paste0("ensembl110_", species, "_gene_crosswalk.manifest.tsv")
    )
    table <- read_reference_manifest(path)
    value <- stats::setNames(table$value, table$field)
    list(
      snapshot_id = unname(value[["snapshot_id"]]),
      schema_version = unname(value[["schema_version"]]),
      ensembl_release = unname(value[["ensembl_release"]]),
      species = unname(value[["species"]]),
      dataset = unname(value[["dataset"]]),
      official_symbol_attribute =
        unname(value[["official_symbol_attribute"]]),
      expected_row_count = as.integer(value[["row_count"]]),
      expected_snapshot_sha256 = unname(value[["file_sha256"]]),
      expected_manifest_sha256 = sha256_path(path)
    )
  })
  names(manifests) <- c("human", "mouse")
  list(
    source_root = source_root,
    bundle = bundle,
    bundle_specs = manifests,
    canonical_sha256 = stats::setNames(
      vapply(
        file.path(source_root, REFERENCE_CANONICAL),
        sha256_path, character(1)
      ),
      REFERENCE_CANONICAL
    )
  )
}

write_minimal_ustar_fixture <- function(path, member, content) {
  write_field <- function(block, offset, width, value) {
    bytes <- charToRaw(value)
    if (length(bytes) > width) fail("Synthetic ustar field is too long.")
    block[seq.int(offset, length.out = length(bytes))] <- bytes
    block
  }
  payload <- charToRaw(content)
  header <- raw(512L)
  header <- write_field(header, 1L, 100L, member)
  header <- write_field(header, 101L, 8L, "0000644")
  header <- write_field(header, 109L, 8L, "0000000")
  header <- write_field(header, 117L, 8L, "0000000")
  header <- write_field(
    header, 125L, 12L, sprintf("%011o", length(payload))
  )
  header <- write_field(header, 137L, 12L, "00000000000")
  header[149:156] <- charToRaw("        ")
  header <- write_field(header, 157L, 1L, "0")
  header <- write_field(header, 258L, 6L, "ustar")
  header <- write_field(header, 264L, 2L, "00")
  checksum <- sum(as.integer(header))
  header <- write_field(header, 149L, 6L, sprintf("%06o", checksum))
  header[155L] <- as.raw(0L)
  header[156L] <- charToRaw(" ")
  padding <- raw((512L - length(payload) %% 512L) %% 512L)
  connection <- gzfile(path, open = "wb")
  on.exit(close(connection), add = TRUE)
  writeBin(c(header, payload, padding, raw(1024L)), connection)
  invisible(path)
}

reference_fixture_spec <- function(fixture, species, reference_root) {
  selected <- fixture$bundle_specs[[species]]
  stem <- paste0("ensembl110_", species, "_gene_crosswalk")
  c(selected, list(
    reference_id = api$ANNOTATION_REFERENCE_ID,
    archive_host = api$ANNOTATION_REFERENCE_HOST,
    snapshot_path = file.path(reference_root, paste0(stem, ".tsv")),
    manifest_path = file.path(
      reference_root, paste0(stem, ".manifest.tsv")
    ),
    bundle_specs = fixture$bundle_specs,
    canonical_sha256 = fixture$canonical_sha256
  ))
}

copy_bundle_downloader <- function(bundle_path, counter = NULL) {
  force(bundle_path)
  force(counter)
  function(url, destination, resource_role, ...) {
    if (!is.null(counter)) counter$calls <- counter$calls + 1L
    dir.create(dirname(destination), recursive = TRUE, showWarnings = FALSE)
    if (!file.copy(bundle_path, destination)) {
      fail("Synthetic reference bundle copy failed.")
    }
    destination
  }
}

run_test("current candidate parses and sources without side effects", function() {
  parsed_candidate <- parse(CANDIDATE)
  expect_true(
    length(parsed_candidate) > 0L,
    "Current candidate parsed to no expressions."
  )
  expect_identical(source_output, character(), "Sourcing wrote stdout.")
  expect_identical(source_messages, character(), "Sourcing wrote messages.")
  expect_identical(source_files, character(), "Sourcing created files/directories.")
  expect_identical(api$PIPELINE_VERSION, EXPECTED_VERSION, "Version constant changed.")
  expect_identical(
    api$CURRENT_SCRIPT_FILENAME, CANDIDATE_NAME,
    "Current script filename changed."
  )
  manifest <- read.delim(
    "software_tree_manifest.tsv", sep = "\t", header = TRUE,
    quote = "", comment.char = "", stringsAsFactors = FALSE,
    check.names = FALSE, colClasses = "character"
  )
  engine_rows <- which(manifest$relative_posix_path == CANDIDATE_NAME)
  expect_identical(
    length(engine_rows), 1L,
    "Software-tree manifest must contain exactly one current engine row."
  )
  expect_identical(
    manifest$role[[engine_rows[[1L]]]], "R_ENTRYPOINT",
    "Current engine manifest role changed."
  )
  manifest_hash <- manifest$sha256[[engine_rows[[1L]]]]
  expect_true(
    grepl("^[0-9a-f]{64}$", manifest_hash),
    "Current engine manifest SHA-256 is malformed."
  )
  expect_identical(
    sha256_path(CANDIDATE), manifest_hash,
    "Current engine bytes do not match the software-tree manifest."
  )
  current_line_count <- length(readLines(CANDIDATE, warn = FALSE))
  cat(
    "CURRENT_ENGINE_LINE_COUNT=", current_line_count, "\n",
    sep = ""
  )
  repository_version <- readLines("VERSION", warn = FALSE)
  expect_identical(
    repository_version, EXPECTED_VERSION,
    "VERSION does not match the current candidate."
  )
  expect_true(
    !grepl("-dev", api$PIPELINE_VERSION, fixed = TRUE),
    "Current candidate retains a development runtime suffix."
  )
  collect_paste0_calls <- function(node) {
    if (!is.call(node) && !is.expression(node) && !is.pairlist(node)) {
      return(list())
    }
    calls <- if (is.call(node) &&
      identical(node[[1L]], as.name("paste0"))) list(node) else list()
    for (i in seq_along(node)) {
      calls <- c(calls, collect_paste0_calls(node[[i]]))
    }
    calls
  }
  paste0_values <- vapply(
    collect_paste0_calls(body(api$main)),
    function(call) tryCatch(
      eval(call, envir = baseenv()),
      error = function(e) NA_character_
    ),
    character(1)
  )
  boundary_message <- paste0_values[
    !is.na(paste0_values) & startsWith(
      paste0_values,
      "No validated PR-02 or PR-03 expression source covers"
    )
  ]
  expect_identical(
    boundary_message,
    paste0(
      "No validated PR-02 or PR-03 expression source covers the complete ",
      "RNA-seq unit. GEO Series Matrix expression was rejected by Stage 1."
    ),
    "RNA-seq source-closure boundary message changed."
  )
  expect_true(
    grepl(
      "No validated PR-02 or PR-03 expression source",
      boundary_message, fixed = TRUE
    ),
    "RNA-seq source-closure message omitted the validated-route boundary."
  )
  expect_true(
    grepl(
      "complete RNA-seq unit",
      boundary_message, fixed = TRUE
    ),
    "RNA-seq source-closure message omitted per-unit completeness."
  )
  expect_true(
    grepl(
      "GEO Series Matrix expression was rejected by Stage 1",
      boundary_message, fixed = TRUE
    ),
    "RNA-seq source-closure message omitted PR-04 rejection."
  )
  expect_true(
    !grepl("fallback", boundary_message, ignore.case = TRUE),
    "RNA-seq source-closure message still presents Series Matrix as fallback."
  )
})

run_test("stage logger mirrors one unnumbered stage to the run log and stderr", function() {
  stage_api <- new.env(parent = environment(api$main))
  stage_assignments <- Filter(
    function(expr) {
      is.call(expr) && identical(expr[[1L]], as.name("<-")) &&
        identical(as.character(expr[[2L]]), "log_stage")
    },
    main_expressions
  )
  expect_identical(
    length(stage_assignments), 1L,
    "Expected exactly one main-local log_stage helper."
  )

  terminal_path <- tempfile("current_stage_stderr_")
  on.exit(unlink(terminal_path, force = TRUE), add = TRUE)
  terminal_connection <- file(terminal_path, open = "wt")
  terminal_open <- TRUE
  on.exit({
    if (isTRUE(terminal_open)) close(terminal_connection)
  }, add = TRUE)
  stage_api$console_stderr <- terminal_connection
  logged <- NULL
  stage_api$log_message <- function(level, ...) {
    logged <<- list(level = level, text = paste0(..., collapse = ""))
    invisible(NULL)
  }
  eval(stage_assignments[[1L]], envir = stage_api)

  stdout <- capture.output(
    returned <- stage_api$log_stage("Synthetic stage...")
  )
  close(terminal_connection)
  terminal_open <- FALSE
  expected <- "[STAGE] Synthetic stage..."
  expect_identical(stdout, character(), "Stage logger wrote stdout.")
  expect_identical(returned, expected, "Stage logger return value changed.")
  expect_identical(
    logged, list(level = "INFO", text = expected),
    "Stage logger did not write the exact stage line to the run log."
  )
  expect_identical(
    readLines(terminal_path, warn = FALSE), expected,
    "Stage logger did not write the exact stage line to original stderr."
  )
})

run_test("stage output is readable before a redirected delayed process exits", function() {
  probe_root <- tempfile("current_stage_temporal_")
  dir.create(probe_root)
  on.exit(unlink(probe_root, recursive = TRUE, force = TRUE), add = TRUE)

  probe_script <- file.path(probe_root, "progress_probe.R")
  writeLines(
    c(
      'engine_path <- Sys.getenv("SOP_GEO_PROGRESS_ENGINE")',
      'probe_log_path <- Sys.getenv("SOP_GEO_PROGRESS_LOG")',
      'running_path <- Sys.getenv("SOP_GEO_PROGRESS_RUNNING")',
      'api <- new.env(parent = globalenv())',
      'sys.source(engine_path, envir = api)',
      'expressions <- as.list(body(api$main))[-1L]',
      'stage_assignments <- Filter(function(expr) {',
      '  is.call(expr) && identical(expr[[1L]], as.name("<-")) &&',
      '    identical(as.character(expr[[2L]]), "log_stage")',
      '}, expressions)',
      'console_assignments <- Filter(function(expr) {',
      '  is.call(expr) && identical(expr[[1L]], as.name("<-")) &&',
      '    identical(as.character(expr[[2L]]), "console_stderr") &&',
      '    any(grepl("/dev/stderr", deparse(expr), fixed = TRUE))',
      '}, expressions)',
      'if (length(stage_assignments) != 1L || length(console_assignments) != 1L) {',
      '  stop("Could not resolve the production stage-output expressions.")',
      '}',
      'probe <- new.env(parent = environment(api$main))',
      'eval(console_assignments[[1L]], envir = probe)',
      'probe$log_con <- file(probe_log_path, open = "wt")',
      'output_sunk <- FALSE',
      'message_sunk <- FALSE',
      'cleanup <- function() {',
      '  if (isTRUE(message_sunk)) {',
      '    try(sink(type = "message"), silent = TRUE)',
      '    message_sunk <<- FALSE',
      '  }',
      '  if (isTRUE(output_sunk)) {',
      '    try(sink(type = "output"), silent = TRUE)',
      '    output_sunk <<- FALSE',
      '  }',
      '  try(close(probe$log_con), silent = TRUE)',
      '  try(close(probe$console_stderr), silent = TRUE)',
      '}',
      'on.exit(cleanup(), add = TRUE)',
      'sink(probe$log_con, type = "output", split = TRUE)',
      'output_sunk <- TRUE',
      'sink(probe$log_con, type = "message", append = TRUE)',
      'message_sunk <- TRUE',
      'probe$log_message <- function(level = "INFO", ...) {',
      '  message(sprintf("[PROBE] [%s] %s", level, paste0(..., collapse = "")))',
      '}',
      'eval(stage_assignments[[1L]], envir = probe)',
      'writeLines("running", running_path)',
      'on.exit(unlink(running_path, force = TRUE), add = TRUE)',
      'probe$log_stage("Controlled delayed operation started.")',
      'Sys.sleep(3)',
      'cleanup()',
      'unlink(running_path, force = TRUE)',
      'writeLines("[SUCCESS] controlled probe", con = stdout(), useBytes = TRUE)',
      'flush(stdout())'
    ),
    probe_script,
    useBytes = TRUE
  )

  runner_script <- file.path(probe_root, "run_probe.sh")
  writeLines(
    c(
      "#!/usr/bin/env bash",
      "set -u",
      'printf \'%s\\n\' "$$" > "$SOP_GEO_PROGRESS_WRAPPER_PID"',
      '"$@" &',
      "child_pid=$!",
      'printf \'%s\\n\' "$child_pid" > "$SOP_GEO_PROGRESS_PID"',
      "set +e",
      'wait "$child_pid"',
      "status=$?",
      'printf \'%s\\n\' "$status" > "$SOP_GEO_PROGRESS_STATUS"',
      'exit "$status"'
    ),
    runner_script,
    useBytes = TRUE
  )
  Sys.chmod(runner_script, mode = "0755")

  wait_until <- function(predicate, timeout_seconds, failure_message) {
    deadline <- Sys.time() + timeout_seconds
    while (!isTRUE(predicate()) && Sys.time() < deadline) Sys.sleep(0.05)
    expect_true(predicate(), failure_message)
  }
  read_if_present <- function(path) {
    if (!file.exists(path)) character() else readLines(path, warn = FALSE)
  }
  process_is_alive <- function(pid) {
    isTRUE(tryCatch(tools::pskill(pid, signal = 0L), error = function(e) FALSE))
  }
  stop_process <- function(pid) {
    if (!is.na(pid) && process_is_alive(pid)) {
      try(tools::pskill(pid, signal = 15L), silent = TRUE)
    }
    invisible(NULL)
  }

  run_temporal_case <- function(case_name, command, arguments, home_dir) {
    case_root <- file.path(probe_root, case_name)
    dir.create(case_root, recursive = TRUE)
    dir.create(home_dir, recursive = TRUE, showWarnings = FALSE)
    stdout_path <- file.path(case_root, "stdout.txt")
    stderr_path <- file.path(case_root, "stderr.txt")
    log_path <- file.path(case_root, "run.log")
    running_path <- file.path(case_root, "RUNNING")
    child_pid_path <- file.path(case_root, "child.pid")
    wrapper_pid_path <- file.path(case_root, "wrapper.pid")
    status_path <- file.path(case_root, "status.txt")
    child_pid <- NA_integer_
    wrapper_pid <- NA_integer_
    on.exit({
      stop_process(child_pid)
      stop_process(wrapper_pid)
    }, add = TRUE)

    environment_names <- c(
      "HOME", "SOP_GEO_PROGRESS_ENGINE", "SOP_GEO_PROGRESS_LOG",
      "SOP_GEO_PROGRESS_RUNNING", "SOP_GEO_PROGRESS_PID",
      "SOP_GEO_PROGRESS_WRAPPER_PID", "SOP_GEO_PROGRESS_STATUS"
    )
    old_environment <- Sys.getenv(environment_names, unset = NA_character_)
    on.exit({
      for (index in seq_along(environment_names)) {
        name <- environment_names[[index]]
        value <- old_environment[[index]]
        if (is.na(value)) {
          Sys.unsetenv(name)
        } else {
          do.call(Sys.setenv, setNames(list(value), name))
        }
      }
    }, add = TRUE)
    do.call(
      Sys.setenv,
      list(
        HOME = home_dir,
        SOP_GEO_PROGRESS_ENGINE = CANDIDATE,
        SOP_GEO_PROGRESS_LOG = log_path,
        SOP_GEO_PROGRESS_RUNNING = running_path,
        SOP_GEO_PROGRESS_PID = child_pid_path,
        SOP_GEO_PROGRESS_WRAPPER_PID = wrapper_pid_path,
        SOP_GEO_PROGRESS_STATUS = status_path
      )
    )

    start_status <- system2(
      runner_script,
      c(shQuote(command), vapply(arguments, shQuote, character(1))),
      stdout = stdout_path,
      stderr = stderr_path,
      wait = FALSE
    )
    expect_identical(start_status, 0L, paste0(case_name, " probe did not start."))
    wait_until(
      function() file.exists(child_pid_path) && file.exists(wrapper_pid_path),
      3,
      paste0(case_name, " probe did not publish process identifiers.")
    )
    child_pid <- as.integer(readLines(child_pid_path, warn = FALSE)[[1L]])
    wrapper_pid <- as.integer(readLines(wrapper_pid_path, warn = FALSE)[[1L]])
    stage_line <- "[STAGE] Controlled delayed operation started."
    wait_until(
      function() {
        file.exists(running_path) && stage_line %in% read_if_present(stderr_path)
      },
      3,
      paste0(case_name, " stage was not readable during the delayed operation.")
    )
    expect_true(
      process_is_alive(child_pid),
      paste0(case_name, " process exited before the stage observation.")
    )
    expect_true(
      !any(grepl("SUCCESS", read_if_present(stdout_path), fixed = TRUE)),
      paste0(case_name, " emitted SUCCESS before the delayed operation ended.")
    )
    expect_identical(
      read_if_present(stderr_path), stage_line,
      paste0(case_name, " stderr contained warnings or non-stage output.")
    )
    expect_true(
      !any(grepl("[STAGE]", read_if_present(stdout_path), fixed = TRUE)),
      paste0(case_name, " stage output polluted stdout.")
    )

    wait_until(
      function() file.exists(status_path),
      8,
      paste0(case_name, " probe did not finish.")
    )
    expect_identical(
      readLines(status_path, warn = FALSE), "0",
      paste0(case_name, " final exit status changed.")
    )
    expect_identical(
      read_if_present(stdout_path), "[SUCCESS] controlled probe",
      paste0(case_name, " final stdout contract changed.")
    )
    expect_identical(
      read_if_present(stderr_path), stage_line,
      paste0(case_name, " final stderr contract changed.")
    )
    expect_true(
      !file.exists(running_path),
      paste0(case_name, " delayed-operation sentinel was not cleaned.")
    )
    expect_identical(
      read_if_present(log_path),
      "[PROBE] [INFO] [STAGE] Controlled delayed operation started.",
      paste0(case_name, " run-log stage contract changed.")
    )
  }

  direct_home <- file.path(probe_root, "direct-home")
  run_temporal_case(
    "direct",
    file.path(R.home("bin"), "Rscript"),
    c("--vanilla", probe_script),
    direct_home
  )

  launcher_home <- file.path(probe_root, "launcher-home")
  installed_engine <- file.path(
    launcher_home, ".local", "share", "SOP-GEO-001", "releases", "0.9.0",
    CANDIDATE_NAME
  )
  dir.create(dirname(installed_engine), recursive = TRUE)
  expect_true(
    file.copy(probe_script, installed_engine),
    "Could not create the isolated launcher progress probe."
  )
  run_temporal_case(
    "launcher",
    file.path(repo_root, "bin", "SOP-GEO-001"),
    "GSE900001",
    launcher_home
  )
})

run_test("coarse stage call sites follow the real successful control flow", function() {
  candidate_lines <- readLines(CANDIDATE, warn = FALSE)
  stage_text <- c(
    dependencies = "Checking R dependencies and GEOquery capabilities...",
    source = "Discovering and validating expression sources...",
    mapping = "Verifying sample mapping...",
    annotation = "Resolving feature annotation...",
    scale = "Determining expression scale and gene-level applicability...",
    output = "Writing, validating, and publishing outputs..."
  )
  stage_lines <- vapply(stage_text, function(text) {
    hits <- grep(
      paste0('log_stage("', text, '")'),
      candidate_lines, fixed = TRUE
    )
    expect_identical(
      length(hits), 1L,
      paste0("Expected exactly one stage call for: ", text)
    )
    hits[[1L]]
  }, integer(1))
  expect_true(
    identical(unname(stage_lines), sort(unname(stage_lines))),
    "Stage calls are duplicated, inverted or out of control-flow order."
  )

  line_of <- function(text) {
    hits <- grep(text, candidate_lines, fixed = TRUE)
    expect_identical(
      length(hits), 1L,
      paste0("Expected one stage-boundary anchor: ", text)
    )
    hits[[1L]]
  }
  package_check_lines <- grep(
    "dependency_state <- bootstrap_dependencies_clean(",
    candidate_lines,
    fixed = TRUE
  )
  expect_true(
    length(package_check_lines) >= 1L &&
      all(stage_lines[["dependencies"]] < package_check_lines),
    "Dependency stage no longer precedes package availability checks."
  )
  expect_true(
    stage_lines[["source"]] <
      line_of("get_geo_series_objects(gse_id, dirs$source)"),
    "Source stage no longer precedes GEO source discovery."
  )
  expect_true(
    stage_lines[["mapping"]] > line_of(
      'if (anyDuplicated(colnames(expr))) stop("Expression matrix contains duplicate sample column names.")'
    ) &&
      stage_lines[["mapping"]] <
        line_of("sample_mapping <- sample_mapping_fact$mapping"),
    "Mapping stage is outside the final selected-matrix mapping boundary."
  )
  expect_true(
    stage_lines[["annotation"]] >
      line_of('failure_context$sample_mapping_status <- "COMPLETE"') &&
      stage_lines[["annotation"]] <
        line_of("annotation_result <- standardize_annotation("),
    "Annotation stage is not gated by a complete sample mapping."
  )
  scale_class_lines <- grep(
    "selected_scale_fact <- derive_expression_scale_fact(",
    candidate_lines, fixed = TRUE
  )
  expect_true(
    length(scale_class_lines) >= 1L &&
      stage_lines[["scale"]] >
        line_of("annotation_std <- annotation_resolution$annotation") &&
      all(stage_lines[["scale"]] < scale_class_lines),
    "Scale stage no longer follows annotation resolution."
  )
  expect_true(
    stage_lines[["output"]] >
      line_of('failure_context$gene_level_status <- gene_machine_status') &&
      stage_lines[["output"]] < line_of("primary_output_paths <- c("),
    "Output stage is outside the write/validate/publish boundary."
  )

  expect_true(
    !any(grepl(
      "\\[(STEP|STAGE) [0-9]+/[0-9]+\\]", candidate_lines,
      perl = TRUE
    )),
    "Production code contains a numbered progress fraction."
  )
  expect_identical(
    length(grep("log_stage\\(", candidate_lines)), 6L,
    "Production code contains an unexpected number of stage calls."
  )
})

run_test("fixed home output root and off-home analysis preflight are enforced", function() {
  home_directory <- normalizePath(
    path.expand("~"), winslash = "/", mustWork = TRUE
  )
  expect_identical(
    api$LAB_PROJECT_ROOT, file.path(path.expand("~"), "Lab_Project"),
    "LAB_PROJECT_ROOT is not fixed under the current user home."
  )

  off_home_root <- tempfile("current_cli_off_home_")
  dir.create(off_home_root)
  previous <- getwd()
  on.exit({
    setwd(previous)
    unlink(off_home_root, recursive = TRUE, force = TRUE)
  }, add = TRUE)
  setwd(off_home_root)
  off_home_directory <- normalizePath(
    getwd(), winslash = "/", mustWork = TRUE
  )
  expect_true(
    !identical(off_home_directory, home_directory),
    "Off-home CLI fixture unexpectedly resolved to the user home."
  )
  tree_before <- list.files(
    ".", all.files = TRUE, recursive = TRUE,
    include.dirs = TRUE, no.. = TRUE
  )
  runner_calls <- 0L
  diagnostic <- capture.output(
    status <- api$cli_entry(
      "GSE31056",
      runner = function(...) runner_calls <<- runner_calls + 1L
    ),
    type = "message"
  )
  tree_after <- list.files(
    ".", all.files = TRUE, recursive = TRUE,
    include.dirs = TRUE, no.. = TRUE
  )
  setwd(previous)

  expect_identical(status, 2L, "Off-home analysis status is not a CLI error.")
  expect_identical(runner_calls, 0L, "Off-home analysis invoked the runner.")
  expect_identical(
    tree_after, tree_before,
    "Off-home analysis changed the current-directory file tree."
  )
  expect_identical(
    tree_after, character(),
    "Off-home analysis created a lock, staging, retained failure or other file."
  )
  expect_true(
    !dir.exists(file.path(off_home_root, "Lab_Project")),
    "Off-home analysis created Lab_Project in the current directory."
  )
  expect_identical(
    diagnostic,
    c(
      "ERROR: SOP-GEO-001 analysis runs must be started from the home directory.",
      paste0("Current directory: ", off_home_directory),
      paste0("Required directory: ", home_directory),
      "Run 'cd ~' and retry."
    ),
    "Off-home analysis diagnostic changed."
  )
})

run_test("current CLI help/version and invalid argument statuses are stable", function() {
  help_output <- capture.output(help_status <- api$cli_entry(
    "--help", runner = function(...) fail("Help called the runner.")
  ))
  version_output <- capture.output(version_status <- api$cli_entry(
    "--version", runner = function(...) fail("Version called the runner.")
  ))
  expect_identical(help_status, 0L, "--help status changed.")
  required_help_lines <- c(
    "SOP-GEO-001",
    "Purpose:",
    paste0(
      "  Retrieve and organize processed bulk gene-expression data from one ",
      "NCBI GEO Series."
    ),
    paste0(
      "  Raw FASTQ/SRA download and downstream statistical analysis are ",
      "not included."
    ),
    "  SOP-GEO-001 GSEXXXXX",
    "Run one dataset:",
    "  Submit exactly one GSE accession per run.",
    "Run outcomes:",
    "  SUCCESS",
    "    A complete final project was published.",
    "    Open the path printed after \"Final project:\".",
    "      ~/Lab_Project/Public_GEO/<GSE_ACCESSION>/",
    "      1. Confirm that the project root contains SUCCESS.",
    "      2. Open README.md.",
    "      3. Read Overview and Per-unit facts.",
    "      4. Read Methods and Limitations.",
    "      5. Confirm Terminal status.",
    "      6. Follow Next action.",
    "  STOPPED_FOR_REVIEW",
    "    No final project was published.",
    "    Next step: SOP-GEO-001 --doctor",
    "  FAILED",
    "    If a retained run was reported, run SOP-GEO-001 --doctor.",
    "    Otherwise retain the terminal error and contact the maintainer."
  )
  for (line in required_help_lines) {
    expect_true(
      any(help_output == line),
      paste0("--help omitted approved runtime guidance: ", line)
    )
  }
  expect_true(
    !any(help_output == "Successful results:"),
    "--help retained a separate Successful results section."
  )
  success_index <- match("  SUCCESS", help_output)
  location_index <- match(
    "      ~/Lab_Project/Public_GEO/<GSE_ACCESSION>/", help_output
  )
  review_index <- match("  STOPPED_FOR_REVIEW", help_output)
  expect_true(
    success_index < location_index && location_index < review_index,
    "Successful-result location is not nested under the SUCCESS outcome."
  )
  expect_identical(version_status, 0L, "--version status changed.")
  expect_identical(
    version_output, paste("SOP-GEO-001", EXPECTED_VERSION),
    "--version identity changed."
  )
  for (static_option in c("--help", "--version")) {
    extra_diagnostic <- capture.output(
      extra_status <- api$cli_entry(
        c(static_option, "extra"),
        runner = function(...) fail("Invalid static-option input called runner.")
      ),
      type = "message"
    )
    expect_identical(
      extra_status, 2L,
      paste0("Nonexact ", static_option, " status changed.")
    )
    expect_identical(
      extra_diagnostic,
      c(
        "ERROR: Exactly one argument is required; extra arguments are not allowed.",
        "Run with --help for usage."
      ),
      paste0("Nonexact ", static_option, " diagnostic changed.")
    )
  }
  no_argument_diagnostic <- capture.output(
    no_argument_status <- api$cli_entry(
      character(), runner = function(...) fail("Invalid CLI called runner.")
    ),
    type = "message"
  )
  expect_identical(no_argument_status, 2L, "No-argument status changed.")
  expect_identical(
    no_argument_diagnostic,
    c(
      "ERROR: Exactly one GSE accession is required.",
      "Run with --help for usage."
    ),
    "No-argument usage diagnostic changed."
  )
  expect_true(
    !any(grepl("Next step:", no_argument_diagnostic, fixed = TRUE)),
    "Usage error displayed a Doctor hint."
  )
  invalid <- list(
    character(), c("GSE1", "extra"), "GSM31056",
    "GSE", "not-an-accession"
  )
  for (args in invalid) {
    status <- suppressWarnings(capture.output(
      value <- api$cli_entry(
        args, runner = function(...) fail("Invalid CLI called runner.")
      ),
      type = "message"
    ))
    expect_identical(
      value, 2L,
      paste0("Invalid CLI status changed for: ", paste(args, collapse = " "))
    )
    expect_true(length(status) > 0L, "Invalid CLI emitted no diagnostic.")
  }
})

run_test(
  "engine SHA-256 helper selects portable backends and normalizes output",
  function() {
    root <- tempfile("current_checksum_backends_")
    dir.create(root)
    on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
    artifact <- file.path(root, "artifact with spaces.txt")
    writeLines("portable checksum fixture", artifact, useBytes = TRUE)
    # SHA-256 of the exact UTF-8 bytes "portable checksum fixture\n".
    expected <-
      "a583af206ec9aaef88f36b9beffb4f51802b2cfff67c6e0dd41577a7d492fab4"

    sha256sum_bin <- file.path(root, "sha256sum-only")
    write_checksum_shim(
      sha256sum_bin, "sha256sum", "success", expected
    )
    sha256sum_result <- with_controlled_checksum_path(
      sha256sum_bin, artifact,
      function() api$sha256_file_machine(artifact)
    )
    expect_identical(
      sha256sum_result, expected,
      "sha256sum-only checksum or spaced-path handling changed."
    )

    shasum_bin <- file.path(root, "shasum-only")
    write_checksum_shim(
      shasum_bin, "shasum", "success", toupper(expected)
    )
    shasum_result <- with_controlled_checksum_path(
      shasum_bin, artifact,
      function() api$sha256_file_machine(artifact)
    )
    expect_identical(
      shasum_result, expected,
      "shasum-only checksum, -a 256 arguments or normalization changed."
    )

    both_bin <- file.path(root, "both-backends")
    sha256sum_marker <- file.path(root, "sha256sum.called")
    shasum_marker <- file.path(root, "shasum.called")
    write_checksum_shim(
      both_bin, "sha256sum", "success", expected, sha256sum_marker
    )
    write_checksum_shim(
      both_bin, "shasum", "success", paste(rep("f", 64L), collapse = ""),
      shasum_marker
    )
    preferred_result <- with_controlled_checksum_path(
      both_bin, artifact,
      function() api$sha256_file_machine(artifact)
    )
    expect_identical(
      preferred_result, expected,
      "sha256sum was not preferred when both checksum backends were present."
    )
    expect_identical(
      readLines(sha256sum_marker, warn = FALSE), "called",
      "Preferred sha256sum backend did not execute exactly once."
    )
    expect_true(
      !file.exists(shasum_marker),
      "Fallback shasum backend executed even though sha256sum was available."
    )
  }
)

run_test(
  "engine SHA-256 helper rejects unavailable or malformed backends",
  function() {
    root <- tempfile("current_checksum_failures_")
    dir.create(root)
    on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
    artifact <- file.path(root, "invalid backend artifact.txt")
    writeLines("checksum failure fixture", artifact)

    no_backend_bin <- file.path(root, "no-backend")
    dir.create(no_backend_bin)
    unavailable <- expect_error(
      function() with_controlled_checksum_path(
        no_backend_bin, artifact,
        function() api$sha256_file_machine(artifact)
      ),
      "Missing checksum backends did not stop."
    )
    unavailable_message <- conditionMessage(unavailable)
    expect_true(
      grepl("sha256sum", unavailable_message, fixed = TRUE) &&
        grepl("shasum", unavailable_message, fixed = TRUE),
      "Missing-backend error does not identify both supported commands."
    )

    expected_fragments <- c(
      failure = "failed", empty = "no checksum output",
      invalid = "non-canonical", multiline = "non-canonical"
    )
    for (backend in c("sha256sum", "shasum")) {
      for (mode in names(expected_fragments)) {
        bin_dir <- file.path(root, paste(backend, mode, sep = "-"))
        write_checksum_shim(bin_dir, backend, mode)
        error <- expect_error(
          function() with_controlled_checksum_path(
            bin_dir, artifact,
            function() api$sha256_file_machine(artifact)
          ),
          paste0(backend, " ", mode, " output did not stop.")
        )
        message <- tolower(conditionMessage(error))
        expect_true(
          grepl(backend, message, fixed = TRUE) &&
            grepl(expected_fragments[[mode]], message, fixed = TRUE),
          paste0(backend, " ", mode, " error is not diagnostic: ", message)
        )
      }
    }

    execution_bin <- file.path(root, "execution-exception")
    write_checksum_shim(
      execution_bin, "sha256sum", "success",
      "a583af206ec9aaef88f36b9beffb4f51802b2cfff67c6e0dd41577a7d492fab4"
    )
    system2_was_local <- exists("system2", envir = api, inherits = FALSE)
    original_system2 <- if (system2_was_local) {
      get("system2", envir = api, inherits = FALSE)
    } else {
      NULL
    }
    on.exit({
      if (system2_was_local) {
        assign("system2", original_system2, envir = api)
      } else if (exists("system2", envir = api, inherits = FALSE)) {
        rm(list = "system2", envir = api)
      }
    }, add = TRUE)
    assign(
      "system2",
      function(...) stop(
        "SYNTHETIC_SYSTEM2_EXECUTION_EXCEPTION", call. = FALSE
      ),
      envir = api
    )
    execution_error <- expect_error(
      function() with_controlled_checksum_path(
        execution_bin, artifact,
        function() api$sha256_file_machine(artifact)
      ),
      "A system2 execution exception did not stop checksum processing."
    )
    expect_true(
      grepl("sha256sum could not be executed", conditionMessage(execution_error),
            fixed = TRUE) &&
        grepl("SYNTHETIC_SYSTEM2_EXECUTION_EXCEPTION",
              conditionMessage(execution_error), fixed = TRUE),
      "system2 execution exception lost its backend or original diagnostic."
    )
  }
)

run_test("normalized valid accession consumes SUCCESS once and errors propagate", function() {
  home_directory <- normalizePath(
    path.expand("~"), winslash = "/", mustWork = TRUE
  )
  previous <- setwd(home_directory)
  on.exit(setwd(previous), add = TRUE)
  home_lab_project <- file.path(home_directory, "Lab_Project")
  home_lab_project_existed <- dir.exists(home_lab_project)

  received <- character()
  final_path <- tempfile("current_cli_success_final_")
  success_stdout <- capture.output(
    success_stderr <- capture.output(
      status <- api$cli_entry(
        "  gSe31056  ",
        runner = function(gse_id) {
          received <<- c(received, gse_id)
          list(project_dir = final_path, run_status = "SUCCESS")
        }
      ),
      type = "message"
    ),
    type = "output"
  )
  expect_identical(status, 0L, "Valid fake-runner status changed.")
  expect_identical(received, "GSE31056", "Valid accession normalization changed.")
  expect_identical(
    success_stdout,
    c(
      "[SUCCESS] SOP-GEO-001 completed successfully.",
      paste0("Final project: ", final_path)
    ),
    "SUCCESS final diagnostic changed."
  )
  expect_identical(success_stderr, character(), "SUCCESS wrote stderr.")

  error_calls <- 0L
  error_stdout <- capture.output(
    error_stderr <- capture.output(
      error <- tryCatch(
        api$cli_entry(
          "GSE31056",
          runner = function(gse_id) {
            error_calls <<- error_calls + 1L
            stop("FAKE_RUNNER_SENTINEL")
          }
        ),
        error = identity
      ),
      type = "message"
    ),
    type = "output"
  )
  expect_true(inherits(error, "error"), "Fake-runner error was swallowed.")
  expect_identical(error_calls, 1L, "Fake runner was invoked more than once.")
  expect_true(
    grepl("FAKE_RUNNER_SENTINEL", conditionMessage(error), fixed = TRUE),
    "Fake-runner error message changed."
  )
  expect_identical(error_stdout, character(), "Runner error wrote stdout.")
  expect_identical(error_stderr, character(), "Runner error wrote stderr.")
  expect_true(
    identical(dir.exists(home_lab_project), home_lab_project_existed),
    "Fake-runner error created Lab_Project."
  )
})

make_doctor_fixture <- function(
    root,
    accession = "GSE900401",
    run_id = "20260728T120000_pid401",
    manifest_accession = accession,
    manifest_run_id = run_id,
    create_manifest = TRUE,
    create_readme = TRUE,
    create_failed = TRUE,
    create_log = TRUE,
    create_inventory = TRUE,
    create_script = TRUE,
    technology = "rnaseq",
    expression_scale = "NOT_EVALUATED",
    selected_source_type = "ncbi_geo_uniform_counts",
    sample_count = NA_integer_,
    sample_mapping_status = "NOT_APPLICABLE",
    annotation_reference_status = "MISSING_REQUIRED",
    gene_level_status = "NOT_EVALUATED") {
  run_dir <- file.path(
    root, "Lab_Project", "Public_GEO", "_runs", "failed",
    paste0(accession, "_", run_id)
  )
  manifest_path <- file.path(
    run_dir, "09_manifest", paste0(accession, "_run_manifest.tsv")
  )
  log_path <- file.path(
    run_dir, "08_logs", paste0(accession, "_run.log")
  )
  inventory_path <- file.path(
    run_dir, "09_manifest", paste0(accession, "_artifact_inventory.tsv")
  )
  script_path <- file.path(run_dir, "04_scripts", CANDIDATE_NAME)
  dir.create(dirname(manifest_path), recursive = TRUE)
  dir.create(dirname(log_path), recursive = TRUE)
  dir.create(dirname(script_path), recursive = TRUE)

  actual_error <- "Required output artifact validation failed."
  classification <- list(
    run_status = "FAILED",
    failure_stage = "output_validation",
    failure_reason_code = "REQUIRED_OUTPUT_VALIDATION_FAILED",
    action_required_code = "CONTACT_MAINTAINER",
    note = "Required output validation did not complete."
  )
  script_sha <- paste(rep("a", 64L), collapse = "")
  manifest <- api$build_run_manifest_record(
    accession = manifest_accession,
    run_id = manifest_run_id,
    run_status = classification$run_status,
    overall_qc_status = "NOT_COMPLETED",
    action_required_code = classification$action_required_code,
    pipeline_name = api$PIPELINE_NAME,
    pipeline_version = EXPECTED_VERSION,
    script_filename = CANDIDATE_NAME,
    script_sha256 = script_sha,
    run_started_at = "2026-07-28T12:00:00Z",
    run_completed_at = "2026-07-28T12:01:00Z",
    technology = technology,
    expression_scale = expression_scale,
    selected_source_type = selected_source_type,
    sample_count = sample_count,
    sample_mapping_status = sample_mapping_status,
    annotation_reference_status = annotation_reference_status,
    gene_level_status = gene_level_status,
    failure_stage = classification$failure_stage,
    failure_reason_code = classification$failure_reason_code,
    qc_summary_path = file.path(
      "09_manifest", paste0(accession, "_qc_summary.tsv")
    ),
    configuration_snapshot_path = file.path(
      "09_manifest", paste0(accession, "_configuration_snapshot.tsv")
    ),
    artifact_inventory_path = file.path(
      "09_manifest", paste0(accession, "_artifact_inventory.tsv")
    ),
    run_log_path = file.path("08_logs", paste0(accession, "_run.log"))
  )
  if (create_manifest) {
    api$write_canonical_tsv(manifest, manifest_path)
  }
  if (create_log) writeLines("[ERROR] retained log", log_path)
  if (create_inventory) writeLines("artifact_id\trole", inventory_path)
  if (create_script) writeLines("# retained executable", script_path)
  if (create_failed) {
    writeLines(c(
      "status: FAILED",
      paste0("pipeline: SOP-GEO-001 v", EXPECTED_VERSION),
      paste0("gse_id: ", accession),
      paste0("run_id: ", run_id),
      "time: 2026-07-28 12:01:00 UTC",
      paste0(
        "failure_reason_code: ", classification$failure_reason_code
      ),
      paste0("error_message: ", actual_error)
    ), file.path(run_dir, "FAILED"))
  }
  readme <- api$build_failure_readme(
    gse_id = accession,
    pipeline_version = EXPECTED_VERSION,
    run_id = run_id,
    reason = actual_error,
    project_dir = run_dir,
    classification = classification,
    failed_stage = classification$failure_stage,
    run_status = classification$run_status,
    action_required_code = classification$action_required_code
  )
  if (create_readme) writeLines(readme, file.path(run_dir, "README.md"))
  list(
    run_dir = run_dir, readme = readme, actual_error = actual_error,
    manifest_path = manifest_path
  )
}

with_doctor_failed_root <- function(failed_root, fn) {
  original_doctor_run <- api$doctor_run
  on.exit(
    assign("doctor_run", original_doctor_run, envir = api),
    add = TRUE
  )
  api$doctor_run <- function(...) {
    original_doctor_run(failed_root = failed_root)
  }
  fn()
}

doctor_tree_snapshot <- function(root) {
  entries <- list.files(
    root, recursive = TRUE, all.files = TRUE, no.. = TRUE,
    full.names = TRUE, include.dirs = TRUE
  )
  files <- entries[!dir.exists(entries)]
  list(
    entries = substring(entries, nchar(root) + 2L),
    hashes = if (length(files)) {
      unname(vapply(files, api$sha256_file_machine, character(1)))
    } else {
      character()
    }
  )
}

run_test("doctor CLI is exclusive and extra arguments remain CLI errors", function() {
  root <- tempfile("current_doctor_cli_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  make_doctor_fixture(root)
  failed_root <- file.path(
    root, "Lab_Project", "Public_GEO", "_runs", "failed"
  )
  runner_calls <- 0L
  result <- with_doctor_failed_root(failed_root, function() {
    output <- capture.output(status <- api$cli_entry(
      "--doctor",
      runner = function(...) runner_calls <<- runner_calls + 1L
    ))
    list(status = status, output = output)
  })
  expect_identical(result$status, 0L, "Doctor did not return success.")
  expect_identical(runner_calls, 0L, "Doctor invoked the pipeline runner.")
  expect_true(
    any(result$output == "FAILURE REPORT") &&
      any(result$output == "TECHNICAL HANDOFF"),
    "Doctor omitted its retained-failure handoff structure."
  )
  diagnostic <- capture.output(
    extra_status <- api$cli_entry(
      c("--doctor", "GSE1"),
      runner = function(...) fail("Invalid doctor CLI invoked runner.")
    ),
    type = "message"
  )
  expect_identical(extra_status, 2L, "Doctor extra argument did not exit 2.")
  expect_true(length(diagnostic) > 0L, "Doctor CLI error emitted no message.")
})

run_test("doctor with no failed root exits one and creates nothing", function() {
  root <- tempfile("current_doctor_absent_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  failed_root <- file.path(
    root, "Lab_Project", "Public_GEO", "_runs", "failed"
  )
  before <- doctor_tree_snapshot(root)
  runner_calls <- 0L
  result <- with_doctor_failed_root(failed_root, function() {
    stdout <- capture.output(
      stderr <- capture.output(
        status <- api$cli_entry(
          "--doctor",
          runner = function(...) runner_calls <<- runner_calls + 1L
        ),
        type = "message"
      ),
      type = "output"
    )
    list(status = status, stdout = stdout, stderr = stderr)
  })
  expect_identical(result$status, 1L, "Missing failed root did not exit 1.")
  expect_identical(runner_calls, 0L, "Missing-root Doctor invoked the runner.")
  expect_identical(result$stderr, character(), "Missing-root Doctor wrote stderr.")
  expect_identical(
    doctor_tree_snapshot(root), before,
    "Doctor created a missing failed root or another file."
  )
  expect_true(
    any(result$stdout == "No retained failed run was found."),
    "Missing-root message changed."
  )
  expect_true(
    !any(grepl("Next step:", result$stdout, fixed = TRUE)),
    "Missing-root Doctor told the user to run Doctor again."
  )
})

run_test("doctor selects latest timestamp/PID and never falls back", function() {
  root <- tempfile("current_doctor_latest_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  older <- make_doctor_fixture(
    root, run_id = "20260728T130000_pid9"
  )
  newer <- make_doctor_fixture(
    root, run_id = "20260728T130000_pid10",
    manifest_run_id = "20260728T130000_pid999"
  )
  failed_root <- file.path(
    root, "Lab_Project", "Public_GEO", "_runs", "failed"
  )
  Sys.setFileTime(older$run_dir, Sys.time() + 3600)
  Sys.setFileTime(newer$run_dir, Sys.time() - 3600)
  output <- capture.output(
    status <- api$doctor_run(failed_root = failed_root)
  )
  result <- list(status = status, output = output)
  expect_identical(
    result$status, 1L, "Latest identity conflict did not exit 1."
  )
  expect_true(
    any(result$output == "Run: 20260728T130000_pid10"),
    "Doctor did not select the latest numeric PID."
  )
  expect_true(
    any(result$output ==
      "Canonical run manifest is missing, unreadable or inconsistent."),
    "Identity conflict was not reported."
  )
  expect_true(
    !any(result$output == "Run: 20260728T130000_pid9"),
    "Doctor fell back to an older retained run."
  )
})

run_test("doctor displays canonical failure handoff and is strictly read-only", function() {
  root <- tempfile("current_doctor_handoff_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  fixture <- make_doctor_fixture(root)
  failed_root <- file.path(
    root, "Lab_Project", "Public_GEO", "_runs", "failed"
  )
  before <- doctor_tree_snapshot(root)
  runner_calls <- 0L
  result <- with_doctor_failed_root(failed_root, function() {
    output <- capture.output(status <- api$cli_entry(
      "--doctor",
      runner = function(...) runner_calls <<- runner_calls + 1L
    ))
    list(status = status, output = output)
  })
  expect_identical(result$status, 0L, "Canonical handoff did not exit 0.")
  expect_identical(runner_calls, 0L, "Doctor invoked the pipeline runner.")
  expect_identical(
    doctor_tree_snapshot(root), before,
    "Doctor changed the retained fixture tree or file SHA."
  )
  doctor_functions <- sort(ls(api, pattern = "^doctor_"))
  expect_identical(
    doctor_functions,
    c("doctor_find_latest_failed_run", "doctor_run"),
    "Doctor retained a top-level helper framework."
  )
  report_start <- which(result$output == "FAILURE REPORT")
  handoff_start <- which(result$output == "TECHNICAL HANDOFF")
  displayed_readme <- result$output[(report_start + 2L):(handoff_start - 2L)]
  expect_identical(
    displayed_readme,
    c(
      "README.md is retained at the project root.",
      paste0(
        "Canonical status, reason and action below come from the run manifest, ",
        "not README prose."
      )
    ),
    "Doctor did not preserve the README/non-authority boundary."
  )
  required <- c(
    "Run status: FAILED",
    "Overall QC status: NOT_COMPLETED",
    "Failure stage: output_validation",
    "Failure code: REQUIRED_OUTPUT_VALIDATION_FAILED",
    "Action required code: CONTACT_MAINTAINER",
    paste0("Actual error: ", fixture$actual_error),
    "- Technology: rnaseq",
    "- Selected source: ncbi_geo_uniform_counts",
    "- Expression scale: Not reached before failure",
    "- Sample count: Not recorded",
    "- Sample mapping: Not applicable",
    "- Annotation reference: MISSING_REQUIRED",
    "- Gene-level output: Not reached before failure",
    paste0("- Pipeline version: ", EXPECTED_VERSION),
    paste0("- Script: ", CANDIDATE_NAME)
  )
  for (line in required) {
    expect_true(
      any(result$output == line),
      paste0("Doctor omitted canonical handoff line: ", line)
    )
  }
  support <- c(
    paste0("- 09_manifest/GSE900401_run_manifest.tsv"),
    paste0("- 08_logs/GSE900401_run.log"),
    paste0("- 09_manifest/GSE900401_artifact_inventory.tsv"),
    paste0("- 04_scripts/", CANDIDATE_NAME)
  )
  for (line in support) {
    expect_true(any(result$output == line), paste0("Missing support file: ", line))
  }
  expect_true(
    !any(grepl(root, result$output, fixed = TRUE)),
    "Doctor exposed an absolute fixture path."
  )
})

run_test("doctor tolerates absent README/FAILED and lists only existing support", function() {
  root <- tempfile("current_doctor_optional_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  make_doctor_fixture(
    root, create_readme = FALSE, create_failed = FALSE,
    create_log = FALSE, create_inventory = FALSE, create_script = FALSE
  )
  failed_root <- file.path(
    root, "Lab_Project", "Public_GEO", "_runs", "failed"
  )
  output <- capture.output(
    status <- api$doctor_run(failed_root = failed_root)
  )
  result <- list(status = status, output = output)
  expect_identical(result$status, 0L, "Valid manifest did not complete handoff.")
  expect_true(
    any(result$output ==
      "README.md was not retained for this failed run."),
    "Missing README was not displayed."
  )
  expect_true(
    any(result$output == "Actual error: Not recorded"),
    "Missing FAILED error did not display as not recorded."
  )
  expect_true(
    any(result$output ==
      "- 09_manifest/GSE900401_run_manifest.tsv"),
    "Existing manifest was not listed for support."
  )
  expect_true(
    !any(grepl("GSE900401_run.log$", result$output)),
    "Absent run log was listed for support."
  )
  expect_true(
    !any(grepl("artifact_inventory.tsv$", result$output)),
    "Absent artifact inventory was listed for support."
  )
  expect_true(
    !any(grepl(paste0("04_scripts/", CANDIDATE_NAME), result$output)),
    "Absent retained script was listed for support."
  )
})

run_test("fixed-home Doctor lookup is working-directory independent and read-only", function() {
  original_wd <- getwd()
  original_lab_project_root <- api$LAB_PROJECT_ROOT
  fake_home <- tempfile("current_doctor_fake_home_")
  launch_a <- tempfile("current_doctor_launch_a_")
  launch_b <- tempfile("current_doctor_launch_b_")
  missing_launch <- tempfile("current_doctor_missing_launch_")
  cleanup_roots <- c(fake_home, launch_a, launch_b, missing_launch)
  for (path in cleanup_roots) dir.create(path)
  on.exit({
    setwd(original_wd)
    api$LAB_PROJECT_ROOT <- original_lab_project_root
    for (path in cleanup_roots) {
      unlink(path, recursive = TRUE, force = TRUE)
    }
  }, add = TRUE)

  fake_home_normalized <- normalizePath(
    fake_home, winslash = "/", mustWork = TRUE
  )
  real_home_normalized <- normalizePath(
    path.expand("~"), winslash = "/", mustWork = TRUE
  )
  launch_directories <- vapply(
    c(launch_a, launch_b), normalizePath, character(1),
    winslash = "/", mustWork = TRUE
  )
  expect_true(
    length(unique(launch_directories)) == 2L,
    "Doctor launch directories are not independent."
  )
  expect_true(
    all(!startsWith(
      paste0(launch_directories, "/"),
      paste0(fake_home_normalized, "/")
    )),
    "Doctor launch directory is inside the fake home."
  )

  api$LAB_PROJECT_ROOT <- file.path(fake_home, "Lab_Project")
  make_doctor_fixture(
    fake_home, run_id = "20260728T140000_pid9"
  )
  latest <- make_doctor_fixture(
    fake_home, run_id = "20260728T140000_pid10"
  )
  fake_home_before <- doctor_tree_snapshot(fake_home)
  launch_before <- lapply(
    c(launch_a, launch_b), doctor_tree_snapshot
  )
  runner_calls <- 0L
  run_default_doctor <- function(start_directory) {
    previous <- setwd(start_directory)
    on.exit(setwd(previous), add = TRUE)
    output <- capture.output(status <- api$cli_entry(
      c("--doctor"),
      runner = function(...) runner_calls <<- runner_calls + 1L
    ))
    list(status = status, output = output)
  }

  first <- run_default_doctor(launch_a)
  second <- run_default_doctor(launch_b)
  expect_identical(first$status, 0L, "First off-home Doctor lookup did not return success.")
  expect_identical(second$status, 0L, "Second off-home Doctor lookup did not return success.")
  expect_identical(
    second$status, first$status,
    "Doctor status changed with the launch directory."
  )
  expect_identical(
    second$output, first$output,
    "Doctor output changed with the launch directory."
  )
  key_lines <- c(
    "Dataset: GSE900401",
    "Run: 20260728T140000_pid10",
    "FAILURE REPORT",
    "TECHNICAL HANDOFF",
    paste0("Actual error: ", latest$actual_error)
  )
  for (line in key_lines) {
    expect_true(
      any(first$output == line) && any(second$output == line),
      paste0("Working-directory-independent Doctor omitted: ", line)
    )
  }
  expect_identical(runner_calls, 0L, "Default Doctor invoked the pipeline runner.")
  expect_identical(
    doctor_tree_snapshot(fake_home), fake_home_before,
    "Default Doctor changed fake-home retained files or contents."
  )
  expect_identical(
    lapply(c(launch_a, launch_b), doctor_tree_snapshot), launch_before,
    "Default Doctor changed a launch-directory file tree."
  )
  for (path in c(launch_a, launch_b)) {
    expect_true(
      !dir.exists(file.path(path, "Lab_Project")),
      "Default Doctor created Lab_Project under a launch directory."
    )
  }
  for (absolute_path in c(fake_home_normalized, real_home_normalized)) {
    expect_true(
      !any(grepl(absolute_path, first$output, fixed = TRUE)) &&
        !any(grepl(absolute_path, second$output, fixed = TRUE)),
      "Default Doctor exposed a fake or real home absolute path."
    )
  }

  missing_project_root <- file.path(
    fake_home, "missing_project_root", "Lab_Project"
  )
  missing_failed_root <- file.path(
    missing_project_root, "Public_GEO", "_runs", "failed"
  )
  api$LAB_PROJECT_ROOT <- missing_project_root
  fake_home_before_missing <- doctor_tree_snapshot(fake_home)
  missing_launch_before <- doctor_tree_snapshot(missing_launch)
  missing_runner_calls_before <- runner_calls
  missing <- run_default_doctor(missing_launch)
  expected_missing_reason <- paste0(
    "No retained failed-run root exists under ",
    "~/Lab_Project/Public_GEO/_runs/failed."
  )
  expect_identical(missing$status, 1L, "Missing fixed-home Doctor root did not exit 1.")
  expect_identical(
    runner_calls, missing_runner_calls_before,
    "Missing-root Doctor invoked the pipeline runner."
  )
  expect_true(
    !dir.exists(missing_failed_root),
    "Missing fixed-home Doctor root was created."
  )
  expect_identical(
    doctor_tree_snapshot(fake_home), fake_home_before_missing,
    "Missing-root Doctor changed the fake-home file tree."
  )
  expect_identical(
    doctor_tree_snapshot(missing_launch), missing_launch_before,
    "Missing-root Doctor changed the launch-directory file tree."
  )
  expect_identical(
    missing$output,
    c(
      "SOP-GEO-001 Doctor",
      "",
      "No retained failed run was found.",
      paste0("Reason: ", expected_missing_reason)
    ),
    "Missing fixed-home Doctor diagnostic changed."
  )
  expect_identical(
    normalizePath(getwd(), winslash = "/", mustWork = TRUE),
    normalizePath(original_wd, winslash = "/", mustWork = TRUE),
    "Doctor tests did not restore the current working directory."
  )
})

run_test("snapshot text is LF-only and snapshot hygiene rejects risky content", function() {
  files <- list.files(
    ".", recursive = TRUE, all.files = TRUE, full.names = FALSE,
    include.dirs = FALSE, no.. = TRUE
  )
  files <- files[
    files != ".git" & !startsWith(files, ".git/") & file.exists(files)
  ]
  expect_true(length(files) > 0L, "No snapshot files were found.")
  prohibited_dirs <- paste0(
    "/", c(
      "lab_project", "geo_results", "data", "raw_data", "downloads",
      "results", "result", "output", "outputs", "cache", "tmp", "temp"
    ), "/"
  )
  prohibited_extensions <- c(
    "fastq", "fq", "bam", "cram", "sam", "sra", "cel", "idat",
    "h5", "hdf5", "h5ad", "loom", "rds", "rda", "mtx", "soft",
    "tar", "tgz", "zip", "gz", "bz2", "xz", "7z", "rar"
  )
  for (path in files) {
    raw <- readBin(path, "raw", n = file.info(path)$size)
    if (!any(raw == as.raw(0L))) {
      expect_true(
        !any(raw == as.raw(13L)),
        paste0("Snapshot text contains CR bytes: ", path)
      )
    }
    lower <- tolower(paste0("/", path, "/"))
    expect_true(
      !any(vapply(prohibited_dirs, grepl, logical(1), x = lower, fixed = TRUE)),
      paste0("Snapshot data/result directory detected: ", path)
    )
    extension <- tolower(tools::file_ext(path))
    expect_true(
      !extension %in% prohibited_extensions,
      paste0("Snapshot raw-data/archive extension detected: ", path)
    )
    if (file.info(path)$size > 1024^2L) {
      expect_true(
        !any(raw == as.raw(0L)),
        paste0("Snapshot binary exceeds 1 MiB: ", path)
      )
    }
  }
  grep_patterns <- c(
    paste0("BEGIN ", "(RSA |EC |OPENSSH )?PRIVATE KEY"),
    paste0("/", "home", "/[^/[:space:]]+/"),
    paste0("/", "Users", "/[^/[:space:]]+/"),
    "(password|passwd|api[_-]?key|access[_-]?token)[[:space:]]*="
  )
  # Accepted stage reports intentionally record exact local Git/evidence handoff
  # paths; they are evidence documents rather than delivered runtime snapshots.
  grep_files <- files[!grepl(
    paste0(
      "^(validation/stage[0-9_].*_report[.]md|",
      "tests/evidence/stage[0-9_]+/.*[.]md)$"
    ),
    files, perl = TRUE
  )]
  for (pattern in grep_patterns) {
    matches <- vapply(grep_files, function(path) {
      raw <- readBin(path, "raw", n = file.info(path)$size)
      if (any(raw == as.raw(0L))) return(FALSE)
      text <- readLines(path, warn = FALSE)
      any(grepl(pattern, text, perl = TRUE))
    }, logical(1))
    expect_true(
      !any(matches),
      paste0(
        "Risky snapshot content was found for pattern ", pattern, ": ",
        paste(grep_files[matches], collapse = ", ")
      )
    )
  }
})

run_test("successful required request does not retry", function() {
  result <- run_retry(list("ok"))
  expect_identical(result$value, "ok", "Successful request returned wrong value.")
  expect_identical(result$calls, 1L, "Successful request was retried.")
  expect_identical(result$sleeps, numeric(), "Successful request slept.")
})

run_test("HTTP 403/429/503, TLS, DNS and reset receive exactly one retry", function() {
  transient <- list(
    http_error(403L), http_error(429L), http_error(503L),
    transport_error("TLS unexpected EOF while reading response"),
    transport_error("Temporary failure in name resolution"),
    transport_error("Connection reset by peer")
  )
  for (condition in transient) {
    result <- run_retry(list(condition, "recovered"))
    expect_identical(result$value, "recovered", "Transient recovery changed.")
    expect_identical(result$calls, 2L, "Transient failure did not retry once.")
    expect_identical(result$sleeps, 3, "Transient retry delay changed.")
  }
})

run_test("partial-transfer transport failure retries once and recovers", function() {
  partial_transfer <- structure(
    list(
      message = paste0(
        "Transferred a partial file [ftp.ncbi.nlm.nih.gov]:\n",
        "end of response with 4754556 bytes missing"
      ),
      call = NULL,
      url = official_url
    ),
    class = c("httr2_failure", "curl_error", "error", "condition")
  )
  info <- api$network_condition_info(partial_transfer, official_url)
  expect_true(
    isTRUE(info$retryable),
    "Partial-transfer condition was not recognized as retryable."
  )

  calls <- 0L
  sleeps <- numeric()
  logs <- character()
  result <- api$retry_network_request(
    "series_matrix", official_url,
    operation_fn = function(attempt) {
      calls <<- calls + 1L
      if (attempt == 1L) stop(partial_transfer)
      "recovered"
    },
    sleep_fn = function(seconds) sleeps <<- c(sleeps, seconds),
    logger_fn = function(line) logs <<- c(logs, line)
  )
  expect_identical(result, "recovered", "Partial-transfer recovery changed.")
  expect_identical(calls, 2L, "Partial-transfer failure did not retry once.")
  expect_identical(sleeps, 3, "Partial-transfer retry delay changed.")
  expect_identical(
    sub(".*result=", "", logs), c("retrying", "success"),
    "Partial-transfer retry log sequence changed."
  )
})

run_test("exhausted transient failure becomes external-access failure", function() {
  calls <- 0L
  error <- tryCatch(
    api$retry_network_request(
      "series_soft", official_url,
      operation_fn = function(attempt) {
        calls <<- calls + 1L
        stop(http_error(503L))
      },
      sleep_fn = function(seconds) invisible(NULL)
    ),
    error = identity
  )
  expect_identical(calls, 2L, "Exhausted transient request count changed.")
  expect_true(
    inherits(error, "sop_geo_external_access_failure"),
    "Exhausted transient failure lost external-access class."
  )
})

run_test("404 and parsing/scientific errors are not retried", function() {
  absent_calls <- 0L
  absent <- tryCatch(
    api$retry_network_request(
      "series_soft", official_url,
      operation_fn = function(attempt) {
        absent_calls <<- absent_calls + 1L
        stop(http_error(404L))
      },
      sleep_fn = function(seconds) fail("404 attempted to sleep.")
    ),
    error = identity
  )
  expect_identical(absent_calls, 1L, "404 was retried.")
  expect_true(
    inherits(absent, "sop_geo_resource_absent"),
    "404 did not become resource absence."
  )
  parse_calls <- 0L
  parse_error <- tryCatch(
    api$retry_network_request(
      "series_soft", official_url,
      operation_fn = function(attempt) {
        parse_calls <<- parse_calls + 1L
        stop("synthetic scientific parser failure")
      },
      sleep_fn = function(seconds) fail("Parser error attempted to sleep.")
    ),
    error = identity
  )
  expect_identical(parse_calls, 1L, "Parser/scientific error was retried.")
  expect_true(
    grepl("synthetic scientific parser failure", conditionMessage(parse_error)),
    "Parser error message changed."
  )
})

run_test("unapproved host is rejected before performer invocation", function() {
  calls <- 0L
  error <- tryCatch(
    api$retry_network_request(
      "series_soft", "https://example.org/foreign",
      operation_fn = function(attempt) {
        calls <<- calls + 1L
        "unexpected"
      }
    ),
    error = identity
  )
  expect_identical(calls, 0L, "Unapproved-host performer was invoked.")
  expect_true(inherits(error, "error"), "Unapproved host was accepted.")
})

run_test("download reuses complete local files and atomically publishes one nonempty part", function() {
  root <- tempfile("current_download_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  destination <- file.path(root, "resource.tsv.gz")
  writeLines("local", destination)
  calls <- 0L
  reused <- api$download_network_file(
    official_url, destination, "synthetic_download",
    perform_fn = function(...) {
      calls <<- calls + 1L
      stop("Local reuse invoked performer.")
    }
  )
  expect_identical(reused, destination, "Local file was not reused.")
  expect_identical(calls, 0L, "Local reuse invoked performer.")

  unlink(destination)
  sleeps <- numeric()
  downloaded <- api$download_network_file(
    official_url, destination, "synthetic_download",
    sleep_fn = function(seconds) sleeps <<- c(sleeps, seconds),
    perform_fn = function(url, part_path, attempt) {
      calls <<- calls + 1L
      if (attempt == 1L) file.create(part_path) else writeLines("payload", part_path)
      200L
    }
  )
  expect_identical(downloaded, destination, "Download returned wrong path.")
  expect_true(file.info(destination)$size > 0L, "Published download is empty.")
  expect_true(!file.exists(paste0(destination, ".part")), "Part file remains.")
  expect_identical(sleeps, 3, "Zero-byte part did not receive one retry.")
})

run_test("failed download removes part and never publishes destination", function() {
  root <- tempfile("current_download_failure_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  destination <- file.path(root, "resource.tsv.gz")
  error <- tryCatch(
    api$download_network_file(
      official_url, destination, "synthetic_download",
      sleep_fn = function(seconds) invisible(NULL),
      perform_fn = function(url, part_path, attempt) {
        writeLines("partial", part_path)
        503L
      }
    ),
    error = identity
  )
  expect_true(
    inherits(error, "sop_geo_external_access_failure"),
    "Failed download lost external-access class."
  )
  expect_true(!file.exists(destination), "Failed download published destination.")
  expect_true(!file.exists(paste0(destination, ".part")), "Failed part remains.")
})

run_test(
  "annotation reference installation is atomic, bounded, strict and reusable",
  function() {
    fixtures <- list()
    parents <- character()
    remember_fixture <- function(fixture) {
      fixtures[[length(fixtures) + 1L]] <<- fixture
      fixture
    }
    remember_parent <- function(prefix) {
      parent <- tempfile(prefix)
      dir.create(parent)
      parents <<- c(parents, parent)
      parent
    }
    on.exit({
      for (fixture in fixtures) {
        unlink(c(fixture$source_root, fixture$bundle),
               recursive = TRUE, force = TRUE)
      }
      unlink(parents, recursive = TRUE, force = TRUE)
    }, add = TRUE)
    assert_clean_parent <- function(parent, reference_name = "annotation") {
      entries <- list.files(parent, all.files = TRUE, no.. = TRUE)
      expect_true(
        all(entries %in% reference_name),
        paste0(
          "Reference installation residue remained: ",
          paste(setdiff(entries, reference_name), collapse = ", ")
        )
      )
      expect_true(
        !any(grepl(
          "backup|archive|[.]part$|^[.]annotation_reference_install_",
          entries, ignore.case = TRUE, perl = TRUE
        )),
        "Reference installation retained backup/archive/part/temp state."
      )
    }

    production_human <- reference_api$annotation_reference_spec(
      "human", tempfile("production_human_reference_")
    )
    production_mouse <- reference_api$annotation_reference_spec(
      "mouse", tempfile("production_mouse_reference_")
    )
    expect_identical(
      c(
        production_human$expected_row_count,
        production_mouse$expected_row_count
      ),
      c(75739L, 57286L),
      "Pinned annotation row-count identity changed."
    )
    observed_pinned_sha <- as.character(c(
      production_human$expected_snapshot_sha256,
      production_human$expected_manifest_sha256,
      production_mouse$expected_snapshot_sha256,
      production_mouse$expected_manifest_sha256
    ))
    expected_pinned_sha <- c(
      "5b9de1572db5cfecedbee00295ab7736e2c313ce209a3b0d2ac2ae67017fc788",
      "7bf6abdf3287b4a409b640a965dc54acbeb23ba7db443a522221fdbfbfd05904",
      "b3b08ca0b51a66be658d4c93cd817426c50d3568eb0294914f1e41f5822d2d74",
      "80599d106e4e747d38bab5710a02dbd774222c795f8f774ab1c2ed076f51cf97"
    )
    expect_true(
      length(observed_pinned_sha) == 4L &&
        all(unname(observed_pinned_sha) == expected_pinned_sha),
      "Pinned annotation artifact SHA-256 identity changed."
    )
    release_asset_url <- paste0(
      "https://release-assets.githubusercontent.com/",
      "github-production-release-asset/1316741226/",
      "0137c141-eb49-46d0-9982-d71bcfed7111",
      "?signed=synthetic"
    )
    expect_true(
      api$approved_annotation_reference_bundle_url(
        api$ANNOTATION_REFERENCE_BUNDLE_URL
      ),
      "Canonical annotation bundle URL was rejected."
    )
    expect_true(
      api$approved_annotation_reference_bundle_url(release_asset_url),
      "Approved GitHub release-asset redirect was rejected."
    )
    rejected_bundle_urls <- c(
      sub("^https:", "http:", release_asset_url),
      sub(
        "release-assets[.]githubusercontent[.]com",
        "release-assets.githubusercontent.com.evil.example",
        release_asset_url
      ),
      paste0(
        "https://release-assets.githubusercontent.com/",
        "github-production-release-asset/999/",
        "0137c141-eb49-46d0-9982-d71bcfed7111"
      ),
      sub(
        "release-assets[.]githubusercontent[.]com",
        "raw.githubusercontent.com",
        release_asset_url
      ),
      paste0(
        "https://github.com/wzhoulab/other-repository/releases/download/",
        "annotation-r110-v1/ensembl110_gene_crosswalk_bundle_v1.tar.gz"
      ),
      paste0(release_asset_url, "#fragment"),
      paste0(
        "https://user@release-assets.githubusercontent.com/",
        "github-production-release-asset/1316741226/",
        "0137c141-eb49-46d0-9982-d71bcfed7111"
      )
    )
    expect_true(
      all(!vapply(
        rejected_bundle_urls,
        api$approved_annotation_reference_bundle_url,
        logical(1)
      )),
      "Unapproved annotation bundle URL or redirect was accepted."
    )

    valid <- remember_fixture(make_reference_fixture())
    valid_sha <- sha256_path(valid$bundle)
    redirect_parent <- remember_parent("engineering_reference_redirect_")
    redirect_root <- file.path(redirect_parent, "annotation")
    redirect_calls <- 0L
    redirect_downloader <- function(
        url, destination, resource_role, approved_url_fn, ...) {
      api$download_network_file(
        url, destination, resource_role,
        approved_url_fn = approved_url_fn,
        perform_fn = function(request_url, part_path, attempt) {
          redirect_calls <<- redirect_calls + 1L
          expect_identical(
            request_url, api$ANNOTATION_REFERENCE_BUNDLE_URL,
            "Annotation download did not request the canonical URL."
          )
          expect_true(
            approved_url_fn(release_asset_url),
            "Annotation download rejected its approved effective URL."
          )
          if (!file.copy(valid$bundle, part_path)) {
            fail("Redirect fixture copy failed.")
          }
          200L
        }
      )
    }
    redirect_result <- reference_api$ensure_annotation_snapshot(
      reference_fixture_spec(valid, "human", redirect_root),
      redirect_root,
      bundle_sha256 = valid_sha,
      downloader = redirect_downloader
    )
    expect_identical(
      redirect_result$status, "available",
      "Approved release-asset redirect installation failed."
    )
    expect_identical(
      redirect_calls, 1L,
      "Approved release-asset redirect request count changed."
    )
    assert_clean_parent(redirect_parent)

    missing_parent <- remember_parent("engineering_reference_missing_")
    missing_root <- file.path(missing_parent, "annotation")
    install_calls <- new.env(parent = emptyenv())
    install_calls$calls <- 0L
    installed <- reference_api$ensure_annotation_snapshot(
      reference_fixture_spec(valid, "human", missing_root),
      missing_root,
      bundle_sha256 = valid_sha,
      downloader = copy_bundle_downloader(valid$bundle, install_calls)
    )
    expect_identical(
      installed$status, "available",
      "Missing annotation reference did not install."
    )
    expect_identical(
      install_calls$calls, 1L,
      "Missing annotation reference download count changed."
    )
    expect_identical(
      sort(list.files(missing_root)), sort(REFERENCE_CANONICAL),
      "Installed reference file set changed."
    )
    fixed_time <- as.POSIXct("2001-01-01 00:00:00", tz = "UTC")
    installed_paths <- file.path(missing_root, REFERENCE_CANONICAL)
    Sys.setFileTime(installed_paths, fixed_time)
    hashes_before <- vapply(installed_paths, sha256_path, character(1))
    times_before <- file.info(installed_paths)$mtime
    reused <- reference_api$ensure_annotation_snapshot(
      reference_fixture_spec(valid, "human", missing_root),
      missing_root,
      bundle_sha256 = valid_sha,
      downloader = function(...) fail("Local valid reference downloaded again.")
    )
    expect_identical(reused$status, "available", "Local valid reference failed.")
    expect_identical(
      vapply(installed_paths, sha256_path, character(1)), hashes_before,
      "Local valid reference bytes changed."
    )
    expect_identical(
      file.info(installed_paths)$mtime, times_before,
      "Local valid reference files were rewritten."
    )
    assert_clean_parent(missing_parent)

    incomplete_parent <- remember_parent("engineering_reference_incomplete_")
    incomplete_root <- file.path(incomplete_parent, "annotation")
    dir.create(incomplete_root)
    file.copy(
      file.path(valid$source_root, REFERENCE_CANONICAL[[1L]]),
      file.path(incomplete_root, REFERENCE_CANONICAL[[1L]])
    )
    replaced_incomplete <- reference_api$ensure_annotation_snapshot(
      reference_fixture_spec(valid, "human", incomplete_root),
      incomplete_root,
      bundle_sha256 = valid_sha,
      downloader = copy_bundle_downloader(valid$bundle)
    )
    expect_identical(
      replaced_incomplete$status, "available",
      "Incomplete reference was not replaced."
    )
    expect_identical(
      sort(list.files(incomplete_root)), sort(REFERENCE_CANONICAL),
      "Incomplete reference replacement did not publish the canonical set."
    )
    assert_clean_parent(incomplete_parent)

    corrupt_parent <- remember_parent("engineering_reference_corrupt_")
    corrupt_root <- file.path(corrupt_parent, "annotation")
    reference_api$ensure_annotation_snapshot(
      reference_fixture_spec(valid, "human", corrupt_root),
      corrupt_root,
      bundle_sha256 = valid_sha,
      downloader = copy_bundle_downloader(valid$bundle)
    )
    cat(
      "\ncorrupt\n",
      file = file.path(corrupt_root, REFERENCE_CANONICAL[[1L]]),
      append = TRUE
    )
    replaced_corrupt <- reference_api$ensure_annotation_snapshot(
      reference_fixture_spec(valid, "human", corrupt_root),
      corrupt_root,
      bundle_sha256 = valid_sha,
      downloader = copy_bundle_downloader(valid$bundle)
    )
    expect_identical(
      replaced_corrupt$status, "available",
      "Corrupt reference was not replaced."
    )
    expect_identical(
      sha256_path(file.path(corrupt_root, REFERENCE_CANONICAL[[1L]])),
      valid$canonical_sha256[[REFERENCE_CANONICAL[[1L]]]],
      "Corrupt reference bytes survived replacement."
    )
    assert_clean_parent(corrupt_parent)

    partial_condition <- structure(
      list(
        message = paste0(
          "Transferred a partial file:\n",
          "end of response with 100 bytes missing"
        ),
        call = NULL, url = api$ANNOTATION_REFERENCE_BUNDLE_URL
      ),
      class = c("httr2_failure", "curl_error", "error", "condition")
    )
    retry_parent <- remember_parent("engineering_reference_retry_")
    retry_root <- file.path(retry_parent, "annotation")
    retry_calls <- 0L
    retry_sleeps <- numeric()
    retry_logs <- character()
    retry_downloader <- function(
        url, destination, resource_role, logger_fn, approved_url_fn, ...) {
      api$download_network_file(
        url, destination, resource_role,
        approved_url_fn = approved_url_fn,
        sleep_fn = function(seconds) {
          retry_sleeps <<- c(retry_sleeps, seconds)
        },
        logger_fn = function(line) retry_logs <<- c(retry_logs, line),
        perform_fn = function(request_url, part_path, attempt) {
          retry_calls <<- retry_calls + 1L
          if (attempt == 1L) stop(partial_condition)
          if (!file.copy(valid$bundle, part_path)) {
            fail("Retry fixture copy failed.")
          }
          200L
        }
      )
    }
    retry_result <- reference_api$ensure_annotation_snapshot(
      reference_fixture_spec(valid, "human", retry_root),
      retry_root,
      bundle_sha256 = valid_sha,
      downloader = retry_downloader
    )
    expect_identical(retry_result$status, "available", "Retry install failed.")
    expect_identical(retry_calls, 2L, "Partial transfer did not retry once.")
    expect_identical(retry_sleeps, 3, "Partial transfer wait changed.")
    expect_identical(
      sub(".*result=", "", retry_logs), c("retrying", "success"),
      "Annotation retry log sequence changed."
    )
    assert_clean_parent(retry_parent)

    exhausted_parent <- remember_parent("engineering_reference_exhausted_")
    exhausted_root <- file.path(exhausted_parent, "annotation")
    exhausted_calls <- 0L
    exhausted_downloader <- function(
        url, destination, resource_role, logger_fn, approved_url_fn, ...) {
      api$download_network_file(
        url, destination, resource_role,
        approved_url_fn = approved_url_fn,
        sleep_fn = function(seconds) invisible(NULL),
        logger_fn = function(line) invisible(NULL),
        perform_fn = function(request_url, part_path, attempt) {
          exhausted_calls <<- exhausted_calls + 1L
          stop(partial_condition)
        }
      )
    }
    exhausted <- expect_error(
      function() reference_api$ensure_annotation_snapshot(
        reference_fixture_spec(valid, "human", exhausted_root),
        exhausted_root,
        bundle_sha256 = valid_sha,
        downloader = exhausted_downloader
      ),
      "Exhausted annotation transport failure was accepted."
    )
    expect_true(
      inherits(exhausted, "sop_geo_external_access_failure"),
      "Exhausted annotation failure lost external-access class."
    )
    expect_identical(exhausted_calls, 2L, "Exhausted request count changed.")
    expect_true(
      !dir.exists(exhausted_root),
      "Exhausted annotation failure published a candidate."
    )
    assert_clean_parent(exhausted_parent, reference_name = character())

    rejection_cases <- list(
      wrong_bundle_sha = list(fixture = valid, sha = paste(rep("0", 64L), collapse = "")),
      missing_entry = {
        fixture <- remember_fixture(make_reference_fixture(
          members = REFERENCE_CANONICAL[-4L]
        ))
        list(fixture = fixture, sha = sha256_path(fixture$bundle))
      },
      extra_entry = {
        fixture <- remember_fixture(make_reference_fixture(
          modifier = function(root) writeLines(
            "extra", file.path(root, "extra.txt")
          ),
          members = c(REFERENCE_CANONICAL, "extra.txt")
        ))
        list(fixture = fixture, sha = sha256_path(fixture$bundle))
      },
      extracted_symlink = {
        fixture <- remember_fixture(make_reference_fixture(
          modifier = function(root) {
            target <- file.path(root, REFERENCE_CANONICAL[[2L]])
            link <- file.path(root, REFERENCE_CANONICAL[[4L]])
            unlink(link)
            if (!file.symlink(target, link)) fail("Could not create symlink fixture.")
          }
        ))
        list(fixture = fixture, sha = sha256_path(fixture$bundle))
      },
      invalid_mouse = {
        fixture <- remember_fixture(make_reference_fixture(
          modifier = function(root) {
            mouse_path <- file.path(root, REFERENCE_CANONICAL[[3L]])
            mouse <- utils::read.delim(
              mouse_path, stringsAsFactors = FALSE, check.names = FALSE
            )
            mouse$description <- NULL
            utils::write.table(
              mouse, mouse_path, sep = "\t", quote = FALSE,
              row.names = FALSE, col.names = TRUE, na = "", eol = "\n"
            )
            manifest_path <- file.path(root, REFERENCE_CANONICAL[[4L]])
            manifest <- read_reference_manifest(manifest_path)
            manifest$value[manifest$field == "file_sha256"] <-
              sha256_path(mouse_path)
            utils::write.table(
              manifest, manifest_path, sep = "\t", quote = FALSE,
              row.names = FALSE, col.names = TRUE, eol = "\n"
            )
          }
        ))
        list(fixture = fixture, sha = sha256_path(fixture$bundle))
      }
    )

    traversal <- remember_fixture(make_reference_fixture(
      modifier = function(root) writeLines(
        "escape", file.path(root, "escape.txt")
      ),
      members = c(REFERENCE_CANONICAL, "escape.txt")
    ))
    write_minimal_ustar_fixture(
      traversal$bundle, "../escape.txt", "escape\n"
    )
    rejection_cases$path_traversal <- list(
      fixture = traversal, sha = sha256_path(traversal$bundle)
    )

    for (case_name in names(rejection_cases)) {
      case <- rejection_cases[[case_name]]
      parent <- remember_parent(paste0("engineering_reference_", case_name, "_"))
      root <- file.path(parent, "annotation")
      error <- expect_error(
        function() reference_api$ensure_annotation_snapshot(
          reference_fixture_spec(case$fixture, "human", root),
          root,
          bundle_sha256 = case$sha,
          downloader = copy_bundle_downloader(case$fixture$bundle)
        ),
        paste0("Invalid bundle was accepted: ", case_name)
      )
      expect_true(
        !dir.exists(root),
        paste0("Invalid bundle published a candidate: ", case_name)
      )
      assert_clean_parent(parent, reference_name = character())
    }

    unsafe_parent <- remember_parent("engineering_reference_unsafe_")
    unsafe_root <- file.path(unsafe_parent, "annotation")
    dir.create(unsafe_root)
    unknown_path <- file.path(unsafe_root, "user_notes.txt")
    writeLines("must remain", unknown_path)
    unsafe_calls <- new.env(parent = emptyenv())
    unsafe_calls$calls <- 0L
    expect_error(
      function() reference_api$ensure_annotation_snapshot(
        reference_fixture_spec(valid, "human", unsafe_root),
        unsafe_root,
        bundle_sha256 = valid_sha,
        downloader = copy_bundle_downloader(valid$bundle, unsafe_calls)
      ),
      "Unsafe extra reference entry was overwritten."
    )
    expect_identical(
      unsafe_calls$calls, 0L,
      "Unsafe extra reference entry reached the downloader."
    )
    expect_true(file.exists(unknown_path), "Unsafe user file was deleted.")

    lock_parent <- remember_parent("engineering_reference_lock_")
    lock_root <- file.path(lock_parent, "annotation")
    lock_path <- file.path(
      lock_parent, ".SOP_GEO_annotation_reference_install.lock"
    )
    dir.create(lock_path)
    lock_calls <- new.env(parent = emptyenv())
    lock_calls$calls <- 0L
    expect_error(
      function() reference_api$ensure_annotation_snapshot(
        reference_fixture_spec(valid, "human", lock_root),
        lock_root,
        bundle_sha256 = valid_sha,
        downloader = copy_bundle_downloader(valid$bundle, lock_calls)
      ),
      "Existing annotation install lock was ignored."
    )
    expect_identical(
      lock_calls$calls, 0L,
      "Existing annotation install lock reached the downloader."
    )
    expect_true(dir.exists(lock_path), "Pre-existing install lock was deleted.")
  }
)

run_test("one Series SOFT header yields roster plus safe deduplicated inventory", function() {
  lines <- c(
    "^SERIES = GSE900001",
    "!Series_sample_id = GSM900001",
    "!Series_sample_id = GSM900002",
    paste0(
      "!Series_supplementary_file = ",
      "ftp://ftp.ncbi.nlm.nih.gov/geo/series/GSE900nnn/",
      "GSE900001/suppl/GSE900001_counts.tsv.gz"
    ),
    paste0(
      "!Series_supplementary_file = ",
      "ftp://ftp.ncbi.nlm.nih.gov/geo/series/GSE900nnn/",
      "GSE900001/suppl/GSE900001_counts.tsv.gz"
    ),
    "!Series_supplementary_file = https://example.org/foreign.tsv.gz",
    "!Series_supplementary_file = NONE",
    "^SAMPLE = GSM900001"
  )
  parsed <- api$parse_series_soft_header(lines, "GSE900001")
  expected <- api$extract_expected_gsm_set(parsed$membership)
  expect_identical(
    expected$canonical, c("GSM900001", "GSM900002"),
    "Series SOFT roster changed."
  )
  expect_identical(nrow(parsed$inventory), 1L, "Duplicate URL was not deduplicated.")
  expect_identical(
    parsed$audit$validation_status,
    c("accepted", "accepted_duplicate", "rejected", "ignored"),
    "Unsafe/duplicate URL audit changed."
  )
})

run_test("multi-platform screening is order-independent and preserves the source-decision contract", function() {
  make_object <- function(platform_id, metadata, features, samples) {
    expression <- matrix(
      seq_len(features * samples), nrow = features,
      dimnames = list(
        paste0("feature_", seq_len(features)),
        paste0("GSM", seq_len(samples))
      )
    )
    list(payload = list(
      expr = expression,
      metadata = metadata,
      annotation = data.frame(
        feature_id = rownames(expression), stringsAsFactors = FALSE
      ),
      platform_id = platform_id,
      object_type = "ExpressionSet",
      assay_name = "exprs"
    ))
  }
  expression_metadata <- data.frame(
    type = rep("RNA", 3L),
    molecule_ch1 = rep("total RNA", 3L),
    description = rep("Gene expression data from synthetic cells", 3L),
    data_processing = rep(
      "Microarray Suite 5.0 global scaling of expression values", 3L
    ),
    stringsAsFactors = FALSE
  )
  methylation_metadata <- data.frame(
    type = rep("genomic", 2L),
    molecule_ch1 = rep("genomic DNA", 2L),
    molecule_ch2 = rep("genomic DNA", 2L),
    description = rep("Differential methylation assay", 2L),
    data_processing = rep(
      "LOWESS normalized log2 Red signal/Green signal", 2L
    ),
    stringsAsFactors = FALSE
  )
  expression_object <- make_object(
    "SYNTH_EXPR_ALPHA", expression_metadata, 4L, 3L
  )
  methylation_object <- make_object(
    "SYNTH_METH_BETA", methylation_metadata, 9L, 2L
  )
  empty_root <- tempfile("selection_side_effect_")
  dir.create(empty_root)
  on.exit(unlink(empty_root, recursive = TRUE, force = TRUE), add = TRUE)
  before <- list.files(empty_root, all.files = TRUE, no.. = TRUE)

  forward <- selection_api$choose_geo_object(list(
    expression_object, methylation_object
  ))
  reverse <- selection_api$choose_geo_object(list(
    methylation_object, expression_object
  ))
  expect_identical(
    forward$payload$platform_id, "SYNTH_EXPR_ALPHA",
    "The unique expression object was not selected."
  )
  expect_identical(
    reverse$payload$platform_id, "SYNTH_EXPR_ALPHA",
    "Selection depended on platform order."
  )
  screening <- attr(forward, "sop_geo_object_screening", exact = TRUE)
  expect_identical(
    length(screening), 2L,
    "The screening audit did not retain both synthetic objects."
  )
  statuses <- stats::setNames(
    vapply(screening, `[[`, character(1), "status"),
    vapply(screening, `[[`, character(1), "platform_id")
  )
  expect_identical(
    unname(statuses[["SYNTH_EXPR_ALPHA"]]), "eligible_expression",
    "Synthetic RNA-expression evidence was not eligible."
  )
  hints <- stats::setNames(
    vapply(screening, `[[`, character(1), "technology_hint"),
    vapply(screening, `[[`, character(1), "platform_id")
  )
  expect_identical(
    unname(hints[["SYNTH_EXPR_ALPHA"]]), "microarray",
    "The screening attribute did not carry the Microarray technology hint."
  )
  expect_identical(
    unname(statuses[["SYNTH_METH_BETA"]]),
    "explicitly_unsupported_nonexpression",
    "Synthetic genomic methylation evidence was not excluded."
  )
  decisions <- selection_api$build_series_matrix_screening_source_decisions(
    screening,
    selected_platform_id = "SYNTH_EXPR_ALPHA",
    selected_object_type = "ExpressionSet",
    selected_assay_name = "exprs",
    aggregate_consistency_fact = attr(
      forward, "sop_geo_object_owner_b_fact", exact = TRUE
    ),
    route_source_resolution_fact = attr(
      forward, "sop_geo_object_owner_c_fact", exact = TRUE
    )
  )
  expect_identical(
    colnames(decisions),
    c(
      "priority", "source", "available", "attempted", "status",
      "selected", "detail"
    ),
    "Screening changed the existing source-decision input columns."
  )
  expect_identical(
    decisions$status,
    c("accepted", "excluded_unsupported_assay"),
    "Accepted/excluded source-decision statuses changed."
  )
  expect_identical(
    decisions$selected, c(TRUE, FALSE),
    "The excluded methylation platform entered expression identity."
  )
  expect_true(
    grepl("genomic-DNA", decisions$detail[[2L]], fixed = TRUE) &&
      grepl("methylation-assay", decisions$detail[[2L]], fixed = TRUE) &&
      !grepl(
        "invalid|empty|corrupt", decisions$detail[[2L]],
        ignore.case = TRUE
      ),
    "The exclusion detail did not preserve valid-but-unsupported semantics."
  )
  expect_true(
    grepl(
      "technology_hint=microarray", decisions$detail[[1L]], fixed = TRUE
    ),
    "The existing source-decision detail did not retain the technology hint."
  )

  second_expression <- make_object(
    "SYNTH_EXPR_GAMMA", expression_metadata[1:2, , drop = FALSE],
    2L, 2L
  )
  expect_error(
    function() selection_api$choose_geo_object(list(
      expression_object, second_expression
    )),
    "Two eligible expression objects were selected by size or order."
  )
  unresolved <- make_object(
    "SYNTH_UNRESOLVED_DELTA",
    data.frame(
      type = c("sample", "sample"),
      description = c("treated", "control"),
      data_processing = c("normalized", "normalized"),
      stringsAsFactors = FALSE
    ),
    3L, 2L
  )
  expect_error(
    function() selection_api$choose_geo_object(list(
      expression_object, unresolved
    )),
    "A class-valid unresolved object was silently filtered."
  )
  technology_unresolved <- make_object(
    "SYNTH_EXPR_UNRESOLVED",
    data.frame(
      type = c("RNA", "RNA"),
      molecule_ch1 = c("total RNA", "total RNA"),
      description = c("Gene expression data", "Gene expression data"),
      data_processing = c("Normalized values", "Normalized values"),
      stringsAsFactors = FALSE
    ),
    3L, 2L
  )
  unresolved_selection <- selection_api$choose_geo_object(list(
    technology_unresolved, methylation_object
  ))
  unresolved_hint <- attr(
    unresolved_selection, "sop_geo_object_eligibility", exact = TRUE
  )
  expect_true(
    identical(
      unresolved_selection$payload$platform_id,
      "SYNTH_EXPR_UNRESOLVED"
    ) &&
      identical(unresolved_hint$status, "eligible_expression") &&
      identical(unresolved_hint$technology_hint, "unresolved"),
    "Technology-unresolved expression evidence was silently upgraded."
  )
  expect_identical(
    list.files(empty_root, all.files = TRUE, no.. = TRUE), before,
    "Platform screening created a directory, report or other side effect."
  )
})

run_test("eligible-expression roster is order-stable and builds an exact count-ordered metadata subset", function() {
  make_fixture <- function(order = seq_len(7L)) {
    gsm <- sprintf("GSM92%04d", seq_len(7L))
    expression <- seq_len(4L)
    metadata <- data.frame(
      geo_accession = gsm,
      platform_id = ifelse(
        seq_along(gsm) %in% expression,
        "SYNTHETIC_TRANSCRIPT_PLATFORM", "SYNTHETIC_BINDING_PLATFORM"
      ),
      title = ifelse(
        seq_along(gsm) %in% expression,
        "RNA-seq expression sample", "HITS-CLIP RNA-binding sample"
      ),
      characteristics_ch1 = ifelse(
        seq_along(gsm) %in% expression,
        "assay: transcript expression", "assay: RNA interactome"
      ),
      library_strategy = ifelse(
        seq_along(gsm) %in% expression, "RNA-Seq", "OTHER"
      ),
      library_source = "TRANSCRIPTOMIC",
      library_selection = ifelse(
        seq_along(gsm) %in% expression, "cDNA", "other"
      ),
      data_processing = "Mixed Series context: RNA-seq plus HITS-CLIP",
      stringsAsFactors = FALSE, check.names = FALSE
    )
    metadata <- metadata[order, , drop = FALSE]
    full <- list(
      role = "expected", source = "Series_SOFT_header",
      occurrences = api$make_gsm_occurrences(
        gsm[order], "Series_SOFT_header", "expected"
      ),
      canonical = sort(gsm)
    )
    list(metadata = metadata, full = full, gsm = gsm)
  }

  forward_fixture <- make_fixture()
  reverse_fixture <- make_fixture(rev(seq_len(7L)))
  forward <- api$classify_series_soft_sample_assay_roster(
    forward_fixture$metadata, forward_fixture$full
  )
  reverse <- api$classify_series_soft_sample_assay_roster(
    reverse_fixture$metadata, reverse_fixture$full
  )
  forward_status <- stats::setNames(
    forward$audit$status, forward$audit$geo_accession
  )
  reverse_status <- stats::setNames(
    reverse$audit$status, reverse$audit$geo_accession
  )
  expect_identical(
    forward_status[sort(names(forward_status))],
    reverse_status[sort(names(reverse_status))],
    "GSM order changed assay-roster classification."
  )
  expect_identical(
    forward$full_series_roster$occurrences$canonical_gsm,
    forward_fixture$gsm,
    "The full Series roster was not retained."
  )
  expect_identical(
    forward$summary,
    list(
      full_series_samples = 7L,
      eligible_expression_samples = 4L,
      excluded_other_assay_samples = 3L,
      unresolved_samples = 0L
    ),
    "Eligible/excluded roster counts changed."
  )

  count_order <- rev(forward_fixture$gsm[1:4])
  ordered <- api$order_series_soft_metadata_for_count_columns(
    forward_fixture$metadata,
    forward$eligible_expression_roster,
    count_order
  )
  expect_identical(
    rownames(ordered), count_order,
    "Eligible metadata were not reordered by exact NCBI GSM headers."
  )
  expect_true(
    all(ordered$geo_accession == count_order) &&
      !any(forward_fixture$gsm[5:7] %in% ordered$geo_accession),
    "Excluded assay metadata entered the expression subset."
  )
  expect_error(
    function() api$order_series_soft_metadata_for_count_columns(
      forward_fixture$metadata,
      forward$eligible_expression_roster,
      c(count_order[-1L], forward_fixture$gsm[[5L]])
    ),
    "An excluded GSM replaced an eligible count column."
  )
  expect_error(
    function() api$order_series_soft_metadata_for_count_columns(
      forward_fixture$metadata,
      forward$eligible_expression_roster,
      count_order[-1L]
    ),
    "An incomplete eligible metadata subset was accepted."
  )

  roster_report <- api$build_series_soft_assay_roster_report(forward)
  gate_report <- api$build_expected_sample_coverage_report(
    api$audit_expected_sample_coverage(
      forward$eligible_expression_roster,
      api$extract_observed_gsm_set(
        forward_fixture$gsm[1:4], "synthetic_gate"
      ),
      "synthetic_gate"
    )
  )
  expect_identical(
    colnames(roster_report), colnames(gate_report),
    "Roster audit introduced a new coverage-report schema."
  )
  expect_identical(
    colnames(api$build_blocked_source_decision("synthetic", "detail")),
    c(
      "priority", "source", "available", "attempted", "status",
      "selected", "detail"
    ),
    "Eligible roster handling changed source-decision columns."
  )
  expect_true(
    all(c("series_soft_metadata", "expected_gsm") %in%
      names(formals(
        selection_api$build_ncbi_rnaseq_data_from_local_files
      ))),
    "NCBI object construction cannot receive the eligible metadata subset."
  )
})

run_test(
  "strict supplementary title projection and estimated-count contracts are order-independent",
  function() {
    metadata <- data.frame(
      geo_accession = c("GSM90001", "GSM90002", "GSM90003"),
      title = c(
        "sample_alpha: control",
        "sample_beta: treated",
        "sample_gamma: recovery"
      ),
      row.names = c("GSM90001", "GSM90002", "GSM90003"),
      stringsAsFactors = FALSE
    )
    forward <- selection_api$build_sample_mapping(
      c("sample_alpha", "sample_beta", "sample_gamma"), metadata
    )
    reverse <- selection_api$build_sample_mapping(
      c("sample_gamma", "sample_beta", "sample_alpha"), metadata
    )
    expect_identical(
      forward$geo_accession,
      rev(reverse$geo_accession),
      "Title-prefix mapping depended on sample order."
    )
    expect_true(
      all(
        forward$match_method ==
          "exact_metadata_title_prefix_bijection"
      ) &&
        identical(
          attr(forward, "metadata_projection_used"),
          "metadata_title_prefix_before_colon_space"
        ),
      "Title-prefix mapping was not recorded through the existing audit."
    )
    nonexact <- selection_api$build_sample_mapping(
      c("sample_alpha_extra", "sample_beta", "sample_gamma"), metadata
    )
    expect_true(
      anyNA(nonexact$metadata_row),
      "Substring-like title matching entered the strict projection route."
    )

    fractional <- matrix(
      c(0, 0.5, 2.25, 3, 8.75, 13),
      nrow = 2L
    )
    scale <- selection_api$classify_expression_scale(
      fractional,
      authoritative_text = paste(
        "Raw gene counts for all genes.",
        "Table created with Salmon."
      ),
      source_type = "supplementary_candidate",
      technology = "rnaseq",
      candidate_specific_authoritative = TRUE
    )
    expect_true(
      scale$type == "rnaseq_estimated_counts" &&
        scale$confidence == "high",
      "Structured fractional count estimates did not retain their scale."
    )
    unresolved <- selection_api$classify_expression_scale(
      fractional,
      authoritative_text = "Expression estimates created with RSEM.",
      source_type = "supplementary_candidate",
      technology = "rnaseq",
      candidate_specific_authoritative = TRUE
    )
    expect_identical(
      unresolved$confidence, "low",
      "Quantifier-only evidence bypassed the scale safe stop."
    )

    evidence <- selection_api$bind_supplementary_candidate_evidence(
      "synthetic_raw_gene_counts.txt.gz",
      c(
        "Raw gene counts: Raw gene counts for all genes. Table created with Salmon.",
        "Raw isoform counts: Transcript estimates created with RSEM."
      )
    )
    expect_true(
      evidence$candidate_specific &&
        !grepl("isoform", evidence$authoritative_text, ignore.case = TRUE),
      "Candidate-specific scale evidence leaked between file roles."
    )

    synthetic_selection_result <- function(identity, offset) {
      expression <- matrix(
        seq_len(20L) + offset, nrow = 10L,
        dimnames = list(paste0("g", seq_len(10L)), c("GSM1", "GSM2"))
      )
      assessment <- api$derive_candidate_local_assessment(
        identity, "PR-03:synthetic-selection", "PR-03",
        route_evidence = list(
          mode = "supplementary_minimum",
          dimensions = c(n_features = 10L, n_samples = 2L),
          finite_complete = TRUE, mapping_valid = TRUE,
          mapping_reasons = character(), scale_type = "rnaseq_tpm",
          scale_confidence = "high", coverage_required = FALSE,
          coverage_valid = TRUE, coverage_reason = ""
        )
      )
      list(
        valid = TRUE, parsed = list(expr = expression),
        report = data.frame(
          expression_scale = "rnaseq_tpm",
          metadata_mapping_status = "exact",
          metadata_mapping_field = "geo_accession",
          metadata_mapping_projection = "direct",
          stringsAsFactors = FALSE
        ),
        candidate_assessment = assessment,
        source_url = paste0("https://example.invalid/", identity)
      )
    }
    platform_z <- synthetic_selection_result("platform_z", 0L)
    platform_a <- synthetic_selection_result("platform_a", 100L)
    first <- api$select_unique_validated_supplementary(
      list(platform_z = platform_z, platform_a = platform_a),
      candidate_scores = c(platform_z = 20, platform_a = 35)
    )
    reversed <- api$select_unique_validated_supplementary(
      list(platform_a = platform_a, platform_z = platform_z),
      candidate_scores = c(platform_z = 20, platform_a = 35)
    )
    tied <- api$select_unique_validated_supplementary(
      list(platform_z = platform_z, platform_a = platform_a),
      candidate_scores = c(platform_z = 35, platform_a = 35)
    )
    expect_true(
      first$status == "ambiguous" && reversed$status == "ambiguous" &&
        tied$status == "ambiguous",
      paste0(
        "Filename score selected one scientifically unproven source or ",
        "candidate order changed ambiguity."
      )
    )
  }
)

run_test("clear-Microarray discovery decision is retained through temporary local seam", function() {
  # Temporary internal seam pending Stage 5 real-microarray acceptance review.
  # Only input -> boolean behavior is asserted; body, bytes and tokens are not.
  main_expressions <- as.list(body(api$main))[-1L]
  hits <- Filter(
    function(expr) {
      is.call(expr) && identical(expr[[1L]], as.name("<-")) &&
        identical(
          as.character(expr[[2L]]), "should_probe_ncbi_rnaseq_links"
        )
    },
    main_expressions
  )
  expect_identical(length(hits), 1L, "Current discovery decision seam is unavailable.")
  local_api <- new.env(parent = environment(api$main))
  eval(hits[[1L]], envir = local_api)
  clear <- list(
    technology = "microarray", confidence = "high", rnaseq_score = 0L,
    unsupported_assay_detected = FALSE
  )
  expect_true(
    !local_api$should_probe_ncbi_rnaseq_links(clear, 1L),
    "Clear single-matrix Microarray requested RNA-seq discovery."
  )
  expect_true(
    local_api$should_probe_ncbi_rnaseq_links(clear, 2L),
    "Multiple matrices bypassed required discovery."
  )
  expect_true(
    local_api$should_probe_ncbi_rnaseq_links(
      list(
        technology = "rnaseq", confidence = "high", rnaseq_score = 3L,
        unsupported_assay_detected = FALSE
      ),
      1L
    ),
    "RNA-seq study skipped required discovery."
  )
  expect_true(
    local_api$should_probe_ncbi_rnaseq_links(NULL, 0L),
    "Uncertain study skipped required discovery."
  )
})

run_test("accepted NCBI count and annotation source files remain nonempty in source directory", function() {
  root <- tempfile("current_ncbi_sources_")
  source_dir <- file.path(root, "00_source")
  dir.create(source_dir, recursive = TRUE)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  targets <- c(
    file.path(source_dir, "GSE900001_raw_counts_GRCh38.tsv.gz"),
    file.path(source_dir, "Human.GRCh38.p13.annot.tsv.gz")
  )
  urls <- c(
    paste0(
      "https://www.ncbi.nlm.nih.gov/geo/download/?format=file&",
      "type=rnaseq_counts&file=GSE900001_raw_counts_GRCh38.tsv.gz"
    ),
    paste0(
      "https://www.ncbi.nlm.nih.gov/geo/download/?format=file&",
      "type=rnaseq_counts&file=Human.GRCh38.p13.annot.tsv.gz"
    )
  )
  for (i in seq_along(targets)) {
    api$download_network_file(
      urls[[i]], targets[[i]], "ncbi_source",
      perform_fn = function(url, part_path, attempt) {
        writeLines(paste("retained", basename(part_path)), part_path)
        200L
      }
    )
  }
  expect_true(all(file.exists(targets)), "An accepted NCBI source file is absent.")
  expect_true(
    all(file.info(targets)$size > 0L),
    "An accepted NCBI source file is empty."
  )
  expect_true(
    all(dirname(targets) == source_dir),
    "Accepted NCBI source escaped 00_source."
  )
  expect_identical(
    list.files(source_dir, pattern = "\\.rds$", ignore.case = TRUE),
    character(),
    "A derived object replaced or accompanied retained source files."
  )
})

run_test(
  "failure unwind is registered before capture and retention is Owner-D-authorized",
  function() {
    candidate_lines <- trimws(readLines(CANDIDATE, warn = FALSE))
    context_line <- which(
      candidate_lines == "failure_context <- new.env(parent = emptyenv())"
    )
    capture_line <- which(
      candidate_lines ==
        "script_identity <- capture_current_script(project_dir)"
    )
    handler_line <- which(
      candidate_lines == "if (!isTRUE(failure_context$run_success)) {"
    )
    owner_d_line <- grep(
      "fact <- owner_d_complete_failure_protocol(run_context, e)",
      candidate_lines, fixed = TRUE
    )
    prepared_line <- grep(
      "retained <- prepare_failed_run(", candidate_lines, fixed = TRUE
    )
    expect_identical(
      length(context_line), 1L,
      "Expected one main failure_context initialization."
    )
    expect_identical(
      length(capture_line), 1L,
      "Expected one current-script capture in main."
    )
    expect_identical(
      length(handler_line), 1L,
      "Expected one main failure-unwind handler registration."
    )
    expect_identical(
      length(owner_d_line), 1L,
      "Expected one outer Owner D failure-protocol invocation."
    )
    expect_identical(
      length(prepared_line), 1L,
      "Expected one Owner-D-authorized failure disposition call site."
    )
    expect_true(
      context_line < handler_line && handler_line < capture_line,
      paste0(
        "Failure unwind is not registered before current-script capture: ",
        "context=", context_line, ", handler=", handler_line,
        ", capture=", capture_line, "."
      )
    )
    expect_true(
      capture_line < prepared_line && prepared_line < owner_d_line,
      "Owner D failure orchestration is not ordered after main capture."
    )
  }
)

run_test(
  "capture failure after RUNNING enters retained failure flow",
  function() {
    root <- tempfile("current_early_capture_failure_")
    accession <- "GSE900305"
    original_capture <- api$capture_current_script
    original_lab_root <- api$LAB_PROJECT_ROOT
    original_preserve <- api$PRESERVE_FAILED_RUNS
    original_replace <- api$REPLACE_EXISTING_PROJECT
    on.exit({
      assign("capture_current_script", original_capture, envir = api)
      assign("LAB_PROJECT_ROOT", original_lab_root, envir = api)
      assign("PRESERVE_FAILED_RUNS", original_preserve, envir = api)
      assign("REPLACE_EXISTING_PROJECT", original_replace, envir = api)
      unlink(root, recursive = TRUE, force = TRUE)
    }, add = TRUE)
    assign(
      "capture_current_script",
      function(project_root) {
        stop("SYNTHETIC_EARLY_SCRIPT_CAPTURE_FAILURE", call. = FALSE)
      },
      envir = api
    )
    assign("LAB_PROJECT_ROOT", root, envir = api)
    assign("PRESERVE_FAILED_RUNS", TRUE, envir = api)
    assign("REPLACE_EXISTING_PROJECT", FALSE, envir = api)

    messages <- capture.output(
      error <- tryCatch(
        api$execute_pipeline(accession), error = identity
      ),
      type = "message"
    )
    expect_true(
      inherits(error, "error"),
      "Synthetic early script-capture failure was swallowed."
    )
    expect_true(
      any(grepl(
        "SYNTHETIC_EARLY_SCRIPT_CAPTURE_FAILURE", messages, fixed = TRUE
      )),
      "Original early script-capture error was not reported."
    )

    admin_root <- file.path(root, "Public_GEO", "_runs")
    staging_root <- file.path(admin_root, "staging")
    failed_root <- file.path(admin_root, "failed")
    staging_runs <- list.dirs(
      staging_root, recursive = FALSE, full.names = TRUE
    )
    failed_runs <- list.dirs(
      failed_root, recursive = FALSE, full.names = TRUE
    )
    expect_identical(
      staging_runs, character(),
      "Early capture failure left an unmanaged staging directory."
    )
    expect_identical(
      length(failed_runs), 1L,
      "Early capture failure did not retain exactly one failed run."
    )
    retained <- failed_runs[[1L]]
    expect_true(
      !file.exists(file.path(retained, "RUNNING")),
      "Retained early failure still has a RUNNING marker."
    )
    expect_true(
      file.exists(file.path(retained, "FAILED")),
      "Retained early failure has no FAILED record."
    )
    expect_true(
      !dir.exists(file.path(root, "Public_GEO", accession)),
      "Early capture failure published a final project."
    )
    failed_record <- readLines(
      file.path(retained, "FAILED"), warn = FALSE
    )
    expect_true(
      any(grepl(
        "error_message: SYNTHETIC_EARLY_SCRIPT_CAPTURE_FAILURE",
        failed_record, fixed = TRUE
      )),
      "FAILED record did not preserve the original early error."
    )

    before_doctor <- doctor_tree_snapshot(retained)
    doctor_output <- capture.output(
      doctor_status <- api$doctor_run(failed_root = failed_root)
    )
    expect_identical(
      doctor_status, 1L,
      "Incomplete early failed run no longer has Doctor status 1."
    )
    expect_true(
      any(grepl(paste0("Dataset: ", accession), doctor_output, fixed = TRUE)) &&
        any(grepl("Retained failure:", doctor_output, fixed = TRUE)) &&
        any(grepl(
          "Actual error: SYNTHETIC_EARLY_SCRIPT_CAPTURE_FAILURE",
          doctor_output, fixed = TRUE
        )),
      "Doctor did not discover or diagnose the retained early failure."
    )
    expect_identical(
      doctor_tree_snapshot(retained), before_doctor,
      "Doctor mutated the retained early failed run."
    )
  }
)

make_failure_fixture <- function(accession = "GSE900301") {
  root <- tempfile("current_failure_staging_")
  failed <- paste0(root, "_failed")
  final <- paste0(root, "_final")
  for (directory in c("04_scripts", "08_logs", "09_manifest")) {
    dir.create(file.path(root, directory), recursive = TRUE)
  }
  script <- api$capture_current_script(root)
  paths <- list(
    running = file.path(root, "RUNNING"),
    success = file.path(root, "SUCCESS"),
    failed = file.path(root, "FAILED"),
    run_manifest = file.path(
      root, "09_manifest", paste0(accession, "_run_manifest.tsv")
    ),
    qc_summary = file.path(
      root, "09_manifest", paste0(accession, "_qc_summary.tsv")
    ),
    configuration_snapshot = file.path(
      root, "09_manifest", paste0(accession, "_configuration_snapshot.tsv")
    ),
    artifact_inventory = file.path(
      root, "09_manifest", paste0(accession, "_artifact_inventory.tsv")
    ),
    final_session_info = file.path(
      root, "09_manifest", paste0(accession, "_sessionInfo.txt")
    )
  )
  writeLines("status: RUNNING", paths$running)
  log_path <- file.path(root, "08_logs", paste0(accession, "_run.log"))
  context <- new.env(parent = emptyenv())
  context$pipeline_name <- api$PIPELINE_NAME
  context$pipeline_version <- api$PIPELINE_VERSION
  context$script_filename <- script$filename
  context$script_sha256 <- script$sha256
  context$gse_id <- accession
  context$run_id <- paste0("synthetic_", accession)
  context$run_started_at <- as.POSIXct("2026-07-27 12:00:00", tz = "UTC")
  context$project_dir <- root
  context$final_project_dir <- final
  context$failed_dir <- failed
  context$preserve_failed_runs <- TRUE
  context$run_context <- new.env(parent = emptyenv())
  context$evidence_paths <- paths
  context$run_success <- FALSE
  context$failure_prepared <- FALSE
  context$failure_log_fn <- function() invisible(NULL)
  context$technology <- "rnaseq"
  context$selected_source_type <- "ncbi_geo_uniform_counts"
  context$selected_source_name <- "NCBI GEO uniformly computed RNA-seq counts"
  context$expression_scale <- "rnaseq_raw_counts"
  context$sample_count <- 3L
  context$sample_mapping_status <- "COMPLETE"
  context$feature_row_count <- 20L
  context$gene_row_count <- NA_integer_
  context$annotation_reference_status <- "NOT_EVALUATED"
  context$annotation_reference_id <- NA_character_
  context$annotation_reference_release <- NA_character_
  context$gene_level_status <- "NOT_EVALUATED"
  list(
    root = root, failed = failed, final = final, paths = paths,
    context = context, log_path = log_path
  )
}

run_test(
  "direct namespace calls are covered by declared dependency contracts",
  function() {
    collect_calls <- function(node, operator) {
      found <- list()
      visit <- function(value) {
        if (!is.recursive(value)) return(invisible(NULL))
        if (is.call(value) && identical(value[[1L]], as.name(operator))) {
          found[[length(found) + 1L]] <<- value
        }
        for (index in seq_along(value)) visit(value[[index]])
        invisible(NULL)
      }
      visit(node)
      found
    }
    main_binding <- function(name, required = TRUE) {
      hits <- Filter(
        function(expr) {
          is.call(expr) && identical(expr[[1L]], as.name("<-")) &&
            identical(as.character(expr[[2L]]), name)
        },
        main_expressions
      )
      if (length(hits) == 0L && !required) return(character())
      expect_identical(
        length(hits), 1L,
        paste0("Expected exactly one main-local ", name, " declaration.")
      )
      eval(hits[[1L]][[3L]], envir = new.env(parent = baseenv()))
    }

    production_source <- parse(file = CANDIDATE, keep.source = FALSE)
    namespace_calls <- c(
      collect_calls(production_source, "::"),
      collect_calls(production_source, ":::")
    )
    direct_packages <- sort(unique(vapply(
      namespace_calls,
      function(call) as.character(call[[2L]]),
      character(1)
    )))
    base_and_recommended <- c(
      "base", "compiler", "datasets", "graphics", "grDevices", "grid",
      "methods", "parallel", "splines", "stats", "stats4", "tcltk",
      "tools", "utils"
    )
    dependency_authority <- utils::read.delim(
      file.path(repo_root, "dependency_manifest.tsv"), sep = "\t",
      quote = "", comment.char = "", stringsAsFactors = FALSE,
      check.names = FALSE, colClasses = "character"
    )
    mandatory <- dependency_authority$name[
      dependency_authority$dependency_class == "R_REQUIRED_RUNTIME"
    ]
    optional <- dependency_authority$name[
      dependency_authority$dependency_class == "R_BOOTSTRAP"
    ]
    uncovered <- setdiff(
      direct_packages, c(base_and_recommended, mandatory, optional)
    )
    expect_identical(
      uncovered, character(),
      paste0(
        "Direct namespace calls lack a dependency declaration: ",
        paste(uncovered, collapse = ", ")
      )
    )
    expect_true(
      "httr2" %in% mandatory,
      "Unconditional httr2 acquisition calls are not a mandatory dependency."
    )

    bootstrap_calls <- collect_calls(
      body(api$main), "bootstrap_dependencies_clean"
    )
    guarded_packages <- unique(unlist(lapply(bootstrap_calls, function(call) {
      arguments <- as.list(call[-1L])
      names(arguments) <- names(as.list(call))[-1L]
      if (identical(
        arguments[["bootstrap"]], as.name("bootstrap_packages")
      )) optional else character()
    })))
    expect_true(
      all(optional %in% guarded_packages),
      paste0(
        "Optional/bootstrap dependencies lack clean-bootstrap coverage: ",
        paste(setdiff(optional, guarded_packages), collapse = ", ")
      )
    )
  }
)

run_test(
  "fresh namespace probes avoid the loaded-old-installed-new bootstrap trap",
  function() {
    fixture_root <- tempfile("clean_bootstrap_fixture_process_")
    dir.create(fixture_root)
    on.exit(unlink(fixture_root, recursive = TRUE, force = TRUE), add = TRUE)
    harness_path <- file.path(fixture_root, "fixture_harness.R")
    stdout_path <- file.path(fixture_root, "stdout.txt")
    stderr_path <- file.path(fixture_root, "stderr.txt")
    fixture_harness <- function(engine_path, fixture_root) {
      fail <- function(...) stop(paste0(..., collapse = ""), call. = FALSE)
      check <- function(value, ...) if (!isTRUE(value)) fail(...)
      source_root <- file.path(fixture_root, "source")
      old_library <- file.path(fixture_root, "old-library")
      user_library <- file.path(fixture_root, "user-library")
      dir.create(source_root, recursive = TRUE)
      dir.create(old_library, recursive = TRUE)
      dir.create(user_library, recursive = TRUE)
      dependency_name <- "sopstaledep"
      consumer_name <- "sopfreshconsumer"
      write_package <- function(root, package, version, imports = NULL,
                                function_name, function_value) {
        package_root <- file.path(root, paste0(package, "-", version))
        dir.create(file.path(package_root, "R"), recursive = TRUE)
        description <- c(
          paste0("Package: ", package), "Type: Package",
          paste0("Title: Synthetic ", package),
          "Description: Offline clean-bootstrap namespace fixture.",
          paste0("Version: ", version),
          paste0(
            "Authors@R: person('SOP', 'Fixture', role = c('aut', 'cre'), ",
            "email = 'fixture@example.invalid')"
          ),
          "License: MIT", "Encoding: UTF-8"
        )
        if (!is.null(imports)) {
          description <- c(description, paste0("Imports: ", imports))
        }
        writeLines(description, file.path(package_root, "DESCRIPTION"))
        namespace <- paste0("export(", function_name, ")")
        if (!is.null(imports)) {
          namespace <- c(
            paste0("importFrom(", dependency_name, ",dependency_version)"),
            namespace
          )
        }
        writeLines(namespace, file.path(package_root, "NAMESPACE"))
        writeLines(
          paste0(function_name, " <- function() ", encodeString(
            function_value, quote = "\""
          )),
          file.path(package_root, "R", "fixture.R")
        )
        package_root
      }
      old_dependency <- write_package(
        source_root, dependency_name, "1.0.0",
        function_name = "dependency_version", function_value = "old-1.0.0"
      )
      new_dependency <- write_package(
        source_root, dependency_name, "2.0.0",
        function_name = "dependency_version", function_value = "new-2.0.0"
      )
      consumer <- write_package(
        source_root, consumer_name, "1.0.0",
        imports = paste0(dependency_name, " (>= 2.0.0)"),
        function_name = "consumer_version", function_value = "consumer-1.0.0"
      )
      r_command <- file.path(R.home("bin"), "R")
      rscript_command <- normalizePath(
        file.path(R.home("bin"), "Rscript"), mustWork = TRUE
      )
      install_package <- function(path, library, library_user = library,
                                  library_site = old_library) {
        output <- suppressWarnings(system2(
          r_command,
          c(
            "CMD", "INSTALL", "--no-multiarch", "--no-test-load",
            paste0("--library=", shQuote(library)), shQuote(path)
          ),
          stdout = TRUE, stderr = TRUE,
          env = c(
            paste0("R_LIBS_USER=", shQuote(library_user)),
            paste0("R_LIBS_SITE=", shQuote(library_site))
          )
        ))
        status <- attr(output, "status")
        if (is.null(status)) status <- 0L
        check(
          identical(as.integer(status), 0L),
          "Could not install fixture ", basename(path), ": ",
          paste(output, collapse = " | ")
        )
      }
      api <- new.env(parent = globalenv())
      sys.source(engine_path, envir = api)
      original_library_paths <- .libPaths()
      install_package(old_dependency, old_library)
      .libPaths(c(user_library, old_library, original_library_paths))
      old_namespace <- loadNamespace(dependency_name, lib.loc = old_library)
      check(
        identical(as.character(getNamespaceVersion(old_namespace)), "1.0.0"),
        "Synthetic old dependency did not load."
      )
      install_package(new_dependency, user_library)
      install_package(consumer, user_library)
      same_process_error <- tryCatch({
        loadNamespace(consumer_name)
        NULL
      }, error = identity)
      check(
        inherits(same_process_error, "error") &&
          grepl("1.0.0", conditionMessage(same_process_error), fixed = TRUE) &&
          grepl("2.0.0", conditionMessage(same_process_error), fixed = TRUE) &&
          grepl(
            dependency_name, conditionMessage(same_process_error), fixed = TRUE
          ),
        "Synthetic stale condition lacked version/package diagnostics."
      )
      child_expression <- paste0(
        ".libPaths(c(",
        paste(vapply(
          .libPaths(), encodeString, character(1), quote = "\""
        ), collapse = ","),
        ")); ns <- loadNamespace(",
        encodeString(consumer_name, quote = "\""),
        "); cat(as.character(getNamespaceVersion(ns)), '\\n')"
      )
      fresh_output <- suppressWarnings(system2(
        rscript_command, c("--vanilla", "-e", shQuote(child_expression)),
        stdout = TRUE, stderr = TRUE
      ))
      fresh_status <- attr(fresh_output, "status")
      if (is.null(fresh_status)) fresh_status <- 0L
      check(
        identical(as.integer(fresh_status), 0L) &&
          any(trimws(fresh_output) == "1.0.0"),
        "Independent fresh process did not load the new consumer: ",
        paste(fresh_output, collapse = " | ")
      )
      check(
        exists(
          "probe_dependency_namespaces_fresh", envir = api, inherits = FALSE
        ),
        "Production lacks a clean-process probe; RC-3 same-process condition=",
        paste(class(same_process_error), collapse = "/"), ": ",
        conditionMessage(same_process_error)
      )
      namespaces_before <- loadedNamespaces()
      probe <- api$probe_dependency_namespaces_fresh(
        c(dependency_name, consumer_name),
        engine_path = engine_path,
        rscript_path = rscript_command,
        library_paths = .libPaths()
      )
      check(
        identical(loadedNamespaces(), namespaces_before),
        "Fresh dependency probe polluted the production process."
      )
      check(
        is.data.frame(probe$records) && all(probe$records$available),
        "Fresh production probe did not validate the fixture."
      )
      dependency_row <- probe$records[
        probe$records$package == dependency_name, , drop = FALSE
      ]
      check(
        identical(dependency_row$loaded_version, "2.0.0"),
        "Fresh production probe selected the stale dependency version."
      )
      check(
        identical(
          normalizePath(dependency_row$loaded_path, mustWork = TRUE),
          normalizePath(file.path(user_library, dependency_name), mustWork = TRUE)
        ),
        "Fresh production probe ignored user-library precedence."
      )
      check(
        identical(probe$rscript_path, rscript_command),
        "Fresh production probe used a different Rscript."
      )
      expected_environment <- Sys.getenv(
        api$DEPENDENCY_ENVIRONMENT_KEYS,
        unset = NA_character_, names = TRUE
      )
      check(
        identical(
          unname(probe$environment[api$DEPENDENCY_ENVIRONMENT_KEYS]),
          unname(expected_environment[api$DEPENDENCY_ENVIRONMENT_KEYS])
        ),
        "Fresh production probe changed HOME or the R library environment."
      )

      missing_name <- "sopfixturepackagedoesnotexist"
      missing_probe <- api$probe_dependency_namespaces_fresh(
        missing_name,
        engine_path = engine_path,
        rscript_path = rscript_command,
        library_paths = .libPaths()
      )
      missing_row <- missing_probe$records[1L, , drop = FALSE]
      missing_error <- missing_probe$conditions[[1L]]
      check(
        identical(missing_row$available, FALSE) &&
          inherits(missing_error, "packageNotFoundError") &&
          identical(missing_row$condition_package, missing_name) &&
          identical(missing_row$condition_message, conditionMessage(missing_error)) &&
          grepl(missing_name, conditionMessage(missing_error), fixed = TRUE),
        "Fresh probe did not preserve the original namespace-load condition."
      )
      cat(
        "STALE_CONDITION_CLASS=",
        paste(class(same_process_error), collapse = "/"), "\n",
        "STALE_CONDITION_MESSAGE=", conditionMessage(same_process_error), "\n",
        "FRESH_PROBE_OK\n", sep = ""
      )
      invisible(TRUE)
    }
    writeLines(c(
      paste0(
        "fixture_harness <- ",
        paste(deparse(fixture_harness, width.cutoff = 120L), collapse = "\n")
      ),
      "args <- commandArgs(trailingOnly = TRUE)",
      "fixture_harness(args[[1L]], args[[2L]])"
    ), harness_path)
    output_status <- suppressWarnings(system2(
      normalizePath(file.path(R.home("bin"), "Rscript"), mustWork = TRUE),
      c(
        "--vanilla", shQuote(harness_path), shQuote(CANDIDATE),
        shQuote(file.path(fixture_root, "work"))
      ),
      stdout = stdout_path, stderr = stderr_path
    ))
    output <- paste(c(
      readLines(stdout_path, warn = FALSE),
      readLines(stderr_path, warn = FALSE)
    ), collapse = "\n")
    expect_identical(
      as.integer(output_status), 0L,
      paste0("Clean-bootstrap fixture process failed: ", output)
    )
    expect_true(
      grepl("FRESH_PROBE_OK", output, fixed = TRUE),
      "Clean-bootstrap fixture did not report a successful fresh probe."
    )
  }
)

run_test(
  "clean bootstrap orchestration validates fresh before acquisition",
  function() {
    expect_true(
      exists("bootstrap_dependencies_clean", envir = api, inherits = FALSE),
      "Production lacks clean-process dependency orchestration."
    )
    make_probe <- function(available, condition = NULL) {
      records <- data.frame(
        package = "httr2", available = available,
        condition_class = if (available) NA_character_ else
          paste(class(condition), collapse = "/"),
        condition_message = if (available) NA_character_ else
          conditionMessage(condition),
        condition_call = NA_character_, condition_package = "httr2",
        loaded_before = FALSE,
        loaded_version = if (available) "1.2.0" else NA_character_,
        loaded_path = if (available) "/synthetic/user/httr2" else NA_character_,
        disk_version = if (available) "1.2.0" else NA_character_,
        disk_path = if (available) "/synthetic/user/httr2" else NA_character_,
        stringsAsFactors = FALSE
      )
      list(
        records = records,
        conditions = list(if (available) NULL else condition),
        rscript_path = "/synthetic/Rscript",
        library_paths = "/synthetic/user",
        environment = c(
          HOME = "/synthetic/home", R_USER = NA_character_,
          R_LIBS_USER = "/synthetic/user", R_LIBS_SITE = NA_character_
        )
      )
    }
    missing_condition <- structure(
      list(
        message = "Synthetic httr2 namespace was unavailable.",
        call = quote(loadNamespace("httr2")), package = "httr2"
      ),
      class = c("packageNotFoundError", "error", "condition")
    )
    events <- character()
    probe_count <- 0L
    probe_fn <- function(...) {
      probe_count <<- probe_count + 1L
      events <<- c(events, paste0("probe", probe_count))
      if (probe_count == 1L) make_probe(FALSE, missing_condition) else
        make_probe(TRUE)
    }
    install_fn <- function(...) {
      events <<- c(events, "install")
      list(
        ok = TRUE, condition = NULL, status = 0L,
        stdout = character(), stderr = character(),
        rscript_path = "/synthetic/Rscript",
        library_paths = "/synthetic/user",
        environment = c(
          HOME = "/synthetic/home", R_USER = NA_character_,
          R_LIBS_USER = "/synthetic/user", R_LIBS_SITE = NA_character_
        )
      )
    }
    log_lines <- character()
    result <- api$bootstrap_dependencies_clean(
      cran = "httr2", bioc = character(), bootstrap = character(),
      engine_path = CANDIDATE,
      probe_fn = probe_fn, install_fn = install_fn,
      loaded_namespaces_fn = function() c("base", "utils"),
      logger_fn = function(level, ...) {
        log_lines <<- c(log_lines, paste(level, paste0(..., collapse = "")))
      }
    )
    expect_identical(
      events, c("probe1", "install", "probe2"),
      "Clean bootstrap did not use probe/install/fresh-validation order."
    )
    expect_true(
      isTRUE(result$installed) && all(result$final$records$available),
      "Clean bootstrap did not return a validated final dependency state."
    )
    expect_true(
      !any(grepl(
        "All required packages are available", log_lines, fixed = TRUE
      )),
      "Bootstrap helper logged dependency-complete before caller validation."
    )

    final_failure <- structure(
      list(
        message = paste0(
          "namespace 'xml2' 1.3.3 is already loaded, but >= 1.3.6 is required"
        ),
        call = quote(loadNamespace("rvest")), package = "rvest"
      ),
      class = c("simpleError", "error", "condition")
    )
    failed_probe_count <- 0L
    failure <- expect_error(
      function() api$bootstrap_dependencies_clean(
        cran = "httr2", bioc = character(), bootstrap = character(),
        engine_path = CANDIDATE,
        probe_fn = function(...) {
          failed_probe_count <<- failed_probe_count + 1L
          make_probe(FALSE, if (failed_probe_count == 1L) {
            missing_condition
          } else {
            final_failure
          })
        },
        install_fn = install_fn,
        loaded_namespaces_fn = function() c("base", "utils"),
        logger_fn = function(...) invisible(NULL)
      ),
      "Failed fresh-process validation did not stop bootstrap."
    )
    expect_true(
      inherits(failure, "sop_geo_dependency_failure") &&
        inherits(failure$cause, "simpleError"),
      "Fresh validation failure lost its original condition class."
    )
    expect_true(
      grepl(conditionMessage(final_failure), conditionMessage(failure), fixed = TRUE),
      "Fresh validation failure lost its original condition message."
    )

    installer_condition <- simpleError(
      "Synthetic clean-process package installation failure."
    )
    installer_failure <- expect_error(
      function() api$bootstrap_dependencies_clean(
        cran = "httr2", bioc = character(), bootstrap = character(),
        engine_path = CANDIDATE,
        probe_fn = function(...) make_probe(FALSE, missing_condition),
        install_fn = function(...) list(
          ok = FALSE, condition = installer_condition, status = 1L,
          stdout = character(), stderr = "synthetic installer stderr"
        ),
        loaded_namespaces_fn = function() c("base", "utils"),
        logger_fn = function(...) invisible(NULL)
      ),
      "A failed clean-process installer did not stop bootstrap."
    )
    expect_true(
      inherits(installer_failure, "sop_geo_dependency_failure") &&
        identical(installer_failure$cause, installer_condition) &&
        grepl(
          conditionMessage(installer_condition),
          conditionMessage(installer_failure), fixed = TRUE
        ),
      "Clean-process installation failure lost its original condition."
    )
    launch_condition <- simpleError("Synthetic Rscript launch failure.")
    launch_failure <- expect_error(
      function() api$run_dependency_worker(
        "probe",
        list(packages = "httr2", library_paths = .libPaths()),
        engine_path = CANDIDATE,
        system2_fn = function(...) stop(launch_condition)
      ),
      "An Rscript launch error escaped the technical dependency boundary."
    )
    expect_true(
      inherits(launch_failure, "sop_geo_dependency_failure") &&
        identical(launch_failure$cause, launch_condition) &&
        grepl(
          conditionMessage(launch_condition),
          conditionMessage(launch_failure), fixed = TRUE
        ),
      "Rscript launch failure lost its original condition."
    )
    classification <- api$classify_failure_record(
      conditionMessage(failure), error = failure
    )
    expect_identical(
      unname(classification[c(
        "run_status", "failure_stage", "failure_reason_code",
        "action_required_code"
      )]),
      list(
        "FAILED", "ENVIRONMENT_SETUP", "ENVIRONMENT_FAILURE",
        "RERUN_AFTER_ENVIRONMENT_FIX"
      ),
      "Failed fresh validation did not retain the technical failure contract."
    )
  }
)

run_test(
  "missing mandatory dependency bootstraps then retains a technical failure",
  function() {
    expect_true(
      exists("new_dependency_failure_condition", envir = api, inherits = FALSE),
      "Production API lacks a structured dependency failure condition."
    )

    original_condition <- structure(
      list(
        message = "there is no package called 'httr2'",
        call = quote(loadNamespace("httr2")), package = "httr2"
      ),
      class = c("packageNotFoundError", "error", "condition")
    )
    failure <- api$new_dependency_failure_condition(
      "Fresh-process dependency validation failed: package=httr2; ",
      "condition_class=packageNotFoundError/error/condition; ",
      "condition_message=there is no package called 'httr2'",
      packages = "httr2", cause = original_condition,
      diagnostics = list(package = "httr2", available = FALSE)
    )
    expect_true(
      inherits(failure, "sop_geo_dependency_failure"),
      "Failed dependency bootstrap did not preserve a technical condition."
    )
    expect_true(
      identical(failure$cause, original_condition) &&
        identical(failure$diagnostics$package, "httr2"),
      "Dependency failure did not retain the original namespace diagnostic."
    )

    classification <- api$classify_failure_record(
      conditionMessage(failure), error = failure
    )
    expect_identical(
      unname(classification[c(
        "run_status", "failure_stage", "failure_reason_code",
        "action_required_code"
      )]),
      list(
        "FAILED", "ENVIRONMENT_SETUP", "ENVIRONMENT_FAILURE",
        "RERUN_AFTER_ENVIRONMENT_FIX"
      ),
      "Missing httr2 was not classified as the existing technical failure."
    )

    fixture <- make_failure_fixture("GSE900304")
    on.exit(unlink(
      c(fixture$root, fixture$failed, fixture$final),
      recursive = TRUE, force = TRUE
    ), add = TRUE)
    writeLines(conditionMessage(failure), fixture$log_path)
    retained <- api$prepare_failed_run(
      fixture$context, close_logging_fn = function() invisible(NULL)
    )
    fixture$context$run_completed_at <- as.POSIXct(
      "2026-08-05 12:01:00", tz = "UTC"
    )
    api$write_failure_machine_records(
      fixture$context, retained, classification, conditionMessage(failure)
    )
    manifest <- api$validate_machine_record_schema(
      retained, fixture$context$gse_id
    )$run_manifest
    expect_identical(manifest$run_status, "FAILED", "Retained status changed.")
    expect_identical(
      manifest$failure_stage, "ENVIRONMENT_SETUP",
      "Retained dependency failure stage changed."
    )
    expect_identical(
      manifest$failure_reason_code, "ENVIRONMENT_FAILURE",
      "Retained dependency reason code changed."
    )
    expect_identical(
      manifest$action_required_code, "RERUN_AFTER_ENVIRONMENT_FIX",
      "Retained dependency action code changed."
    )
    expect_true(
      !identical(manifest$run_status, "STOPPED_FOR_REVIEW"),
      "Missing dependency was retained as a scientific review stop."
    )

    process_root <- tempfile("dependency_exit_contract_")
    dir.create(process_root)
    on.exit(unlink(process_root, recursive = TRUE, force = TRUE), add = TRUE)
    harness <- file.path(process_root, "dependency_exit.R")
    stdout_path <- file.path(process_root, "stdout.txt")
    stderr_path <- file.path(process_root, "stderr.txt")
    writeLines(c(
      "api <- new.env(parent = globalenv())",
      paste0(
        "sys.source(", encodeString(CANDIDATE, quote = "\""),
        ", envir = api)"
      ),
      "setwd(Sys.getenv('HOME'))",
      paste0(
        "dependency <- api$new_dependency_failure_condition(",
        "'Synthetic unavailable mandatory package.', packages = 'httr2')"
      ),
      paste0(
        "api$cli_entry('GSE900304', runner = function(...) ",
        "stop(dependency))"
      )
    ), harness)
    exit_status <- suppressWarnings(system2(
      file.path(R.home("bin"), "Rscript"),
      c("--vanilla", shQuote(harness)),
      stdout = stdout_path, stderr = stderr_path,
      env = paste0("HOME=", shQuote(process_root))
    ))
    expect_identical(
      as.integer(exit_status), 1L,
      "Technical dependency failure did not retain CLI exit status 1."
    )
    process_output <- paste(c(
      readLines(stdout_path, warn = FALSE),
      readLines(stderr_path, warn = FALSE)
    ), collapse = "\n")
    expect_true(
      !grepl("SCIENTIFIC_REVIEW", process_output, fixed = TRUE) &&
        !grepl("STOPPED_FOR_REVIEW", process_output, fixed = TRUE),
      "Technical dependency exit was presented as scientific review."
    )
  }
)

run_test(
  "acquisition capture rethrows dependency failures without flattening other classes",
  function() {
    expect_true(
      exists("capture_acquisition_result", envir = api, inherits = FALSE),
      "Production API lacks the acquisition dependency boundary."
    )
    package_error <- structure(
      list(
        message = "there is no package called 'httr2'",
        call = quote(loadNamespace("httr2")), package = "httr2"
      ),
      class = c("packageNotFoundError", "error", "condition")
    )
    propagated <- expect_error(
      function() api$capture_acquisition_result(function() stop(package_error)),
      "Acquisition swallowed a package namespace failure."
    )
    expect_true(
      inherits(propagated, "packageNotFoundError"),
      "Acquisition replaced the original package condition."
    )
    expect_identical(
      api$classify_failure_record(
        conditionMessage(propagated), error = propagated
      )$failure_reason_code,
      "ENVIRONMENT_FAILURE",
      "Acquisition package failure did not remain technical."
    )
    namespace_error <- simpleError(
      "Synthetic namespace initialization failure.",
      call = quote(loadNamespace("httr2"))
    )
    propagated_namespace <- expect_error(
      function() api$capture_acquisition_result(
        function() stop(namespace_error)
      ),
      "Acquisition swallowed a namespace load failure."
    )
    expect_identical(
      api$classify_failure_record(
        conditionMessage(propagated_namespace), error = propagated_namespace
      )$failure_reason_code,
      "ENVIRONMENT_FAILURE",
      "Namespace initialization failure did not remain technical."
    )

    external <- api$new_network_access_condition(
      "series_soft",
      list(
        resource_absent = FALSE, hostname = "ftp.ncbi.nlm.nih.gov",
        category = "timeout", http_status = NA_integer_, retryable = TRUE,
        url = official_url
      ),
      "Synthetic timeout."
    )
    captured_external <- api$capture_acquisition_result(
      function() stop(external)
    )
    expect_true(
      inherits(captured_external, "sop_geo_external_access_failure"),
      "Acquisition boundary changed external-access handling."
    )
    review <- api$new_scientific_review_condition(
      "Synthetic scientific uncertainty."
    )
    captured_review <- api$capture_acquisition_result(function() stop(review))
    expect_true(
      inherits(captured_review, "sop_geo_scientific_review_stop"),
      "Acquisition boundary changed scientific-review handling."
    )

    capture_calls <- list()
    visit <- function(node) {
      if (!is.recursive(node)) return(invisible(NULL))
      if (is.call(node) && identical(
        node[[1L]], as.name("capture_acquisition_result")
      )) {
        capture_calls[[length(capture_calls) + 1L]] <<- node
      }
      for (index in seq_along(node)) visit(node[[index]])
      invisible(NULL)
    }
    visit(body(api$main))
    wrapped_call_text <- vapply(
      capture_calls, function(call) paste(deparse(call), collapse = " "),
      character(1)
    )
    for (operation in c(
      "get_geo_series_objects", "download_network_file",
      "retry_network_request"
    )) {
      expect_true(
        any(grepl(operation, wrapped_call_text, fixed = TRUE)),
        paste0("Acquisition dependency boundary does not wrap ", operation, ".")
      )
    }
  }
)

run_test(
  paste0(
    "structured scientific-review results are explicit, persisted, and ",
    "nonfatal only after successful record finalization"
  ),
  function() {
    reason <- "Manual scientific review is required."
    review_error <- api$new_scientific_review_condition(reason)
    expect_true(
      inherits(review_error, "sop_geo_scientific_review_stop") &&
        inherits(review_error, "error") && inherits(review_error, "condition"),
      "Scientific Review condition classes changed."
    )
    expect_identical(
      conditionMessage(review_error), reason,
      "Scientific Review condition lost its reason."
    )
    classification <- api$classify_failure_record(
      reason, requested_status = NULL, error = review_error
    )
    expect_identical(
      unname(classification[c(
        "run_status", "failure_stage", "failure_reason_code",
        "action_required_code"
      )]),
      list(
        "STOPPED_FOR_REVIEW", "SCIENTIFIC_REVIEW",
        "SCIENTIFIC_REVIEW_REQUIRED", "MANUAL_SCIENTIFIC_REVIEW"
      ),
      "Structured Review classification changed."
    )
    expect_identical(
      api$classify_failure_record(
        reason, requested_status = NULL, error = simpleError(reason)
      )$run_status,
      "FAILED",
      "Review was inferred from ordinary error text."
    )

    original_main <- api$main
    original_writer <- api$write_failure_machine_records
    on.exit({
      assign("main", original_main, envir = api)
      assign("write_failure_machine_records", original_writer, envir = api)
    }, add = TRUE)

    success_calls <- 0L
    final_path <- tempfile("structured_success_final_")
    assign("main", function(gse_id, run_context) {
      success_calls <<- success_calls + 1L
      final_path
    }, envir = api)
    success <- api$execute_pipeline("GSE900501")
    expect_identical(success_calls, 1L, "Success main was not called once.")
    expect_identical(
      success,
      list(run_status = "SUCCESS", project_dir = final_path),
      "Success result is not the exact structured contract."
    )
    expect_true(!file.exists(final_path), "Success seam created failure records.")

    run_review_main <- function(fixture, counter) {
      function(gse_id, run_context) {
        counter$calls <- counter$calls + 1L
        fixture$context$run_context <- run_context
        api$prepare_failed_run(
          fixture$context, close_logging_fn = function() invisible(NULL)
        )
        stop(api$new_scientific_review_condition(reason))
      }
    }
    review_fixture <- make_failure_fixture("GSE900502")
    finalization_fixture <- make_failure_fixture("GSE900503")
    ordinary_fixture <- make_failure_fixture("GSE900504")
    cleanup <- c(
      review_fixture$root, review_fixture$failed, review_fixture$final,
      finalization_fixture$root, finalization_fixture$failed,
      finalization_fixture$final, ordinary_fixture$root,
      ordinary_fixture$failed, ordinary_fixture$final
    )
    on.exit(unlink(cleanup, recursive = TRUE, force = TRUE), add = TRUE)

    review_calls <- new.env(parent = emptyenv())
    review_calls$calls <- 0L
    assign("main", run_review_main(review_fixture, review_calls), envir = api)
    review <- api$execute_pipeline("GSE900502")
    expect_identical(review_calls$calls, 1L, "Review main was not called once.")
    expect_identical(
      review,
      list(
        run_status = "STOPPED_FOR_REVIEW",
        project_dir = review_fixture$failed
      ),
      "Review did not return the exact retained-project contract."
    )
    validated <- api$validate_machine_record_schema(
      review_fixture$failed, "GSE900502"
    )
    expect_identical(
      validated$run_manifest$run_status, "STOPPED_FOR_REVIEW",
      "Review manifest status changed."
    )
    expect_true(
      any(validated$qc_summary$status == "REVIEW_REQUIRED"),
      "Review QC omitted REVIEW_REQUIRED."
    )
    expect_identical(
      validated$run_manifest$action_required_code,
      "MANUAL_SCIENTIFIC_REVIEW",
      "Review action code changed."
    )
    expect_true(
      !dir.exists(review_fixture$final),
      "Structured Review published a final project."
    )

    finalization_calls <- new.env(parent = emptyenv())
    finalization_calls$calls <- 0L
    assign(
      "main", run_review_main(finalization_fixture, finalization_calls),
      envir = api
    )
    assign(
      "write_failure_machine_records",
      function(...) stop("SYNTHETIC_REVIEW_FINALIZATION_FAILURE"),
      envir = api
    )
    finalization_error <- tryCatch(
      api$execute_pipeline("GSE900503"), error = identity
    )
    expect_identical(
      finalization_calls$calls, 1L,
      "Finalization-failure main was not called once."
    )
    expect_true(
      inherits(finalization_error, "error"),
      "Review finalization failure returned as nonfatal Review."
    )

    assign("write_failure_machine_records", original_writer, envir = api)
    failure_calls <- 0L
    assign("main", function(gse_id, run_context) {
      failure_calls <<- failure_calls + 1L
      ordinary_fixture$context$run_context <- run_context
      api$prepare_failed_run(
        ordinary_fixture$context,
        close_logging_fn = function() invisible(NULL)
      )
      stop("SYNTHETIC_ORDINARY_RUNNER_FAILURE")
    }, envir = api)
    failure_messages <- capture.output(
      ordinary_error <- tryCatch(
        api$execute_pipeline("GSE900504"), error = identity
      ),
      type = "message"
    )
    expect_identical(failure_calls, 1L, "Ordinary-failure main was not called once.")
    expect_true(
      inherits(ordinary_error, "error") &&
        !inherits(ordinary_error, "sop_geo_scientific_review_stop"),
      "Ordinary runner failure was converted to Review."
    )
    expect_identical(
      failure_messages,
      c(
        paste0("[FATAL] Failed run retained at: ", ordinary_fixture$failed),
        "[FATAL] SYNTHETIC_ORDINARY_RUNNER_FAILURE",
        "Next step: run the same SOP-GEO-001 executable with --doctor."
      ),
      "Retained ordinary failure handoff changed."
    )
  }
)

run_test(
  "CLI consumes structured Review and rejects malformed runner results",
  function() {
    synthetic_home <- tempfile("current_cli_review_home_")
    dir.create(synthetic_home)
    on.exit(unlink(synthetic_home, recursive = TRUE, force = TRUE), add = TRUE)
    previous <- setwd(synthetic_home)
    on.exit(setwd(previous), add = TRUE)
    original_start_directory_check <- api$check_analysis_start_directory
    assign(
      "check_analysis_start_directory",
      function(current_directory = getwd(), home_directory = synthetic_home) {
        original_start_directory_check(current_directory, synthetic_home)
      },
      envir = api
    )
    on.exit(assign(
      "check_analysis_start_directory", original_start_directory_check,
      envir = api
    ), add = TRUE)
    invoke_cli <- function(args, runner) {
      value <- NULL
      cli_error <- NULL
      stdout_lines <- capture.output(
        stderr_lines <- capture.output(
          tryCatch(
            value <- api$cli_entry(args, runner = runner),
            error = function(e) cli_error <<- e
          ),
          type = "message"
        ),
        type = "output"
      )
      list(
        value = value, error = cli_error,
        stdout = stdout_lines, stderr = stderr_lines
      )
    }

    retained_dir <- tempfile("current_cli_review_retained_")
    dir.create(retained_dir)
    writeLines("retained evidence", file.path(retained_dir, "sentinel.txt"))
    on.exit(unlink(retained_dir, recursive = TRUE, force = TRUE), add = TRUE)
    retained_before <- doctor_tree_snapshot(retained_dir)
    review_calls <- 0L
    review <- invoke_cli("GSE31056", function(gse_id) {
      review_calls <<- review_calls + 1L
      list(project_dir = retained_dir, run_status = "STOPPED_FOR_REVIEW")
    })
    expect_identical(review_calls, 1L, "Review runner was not called once.")
    expect_identical(review$value, 3L, "Structured Review did not return 3L.")
    expect_identical(review$stdout, character(), "Review wrote stdout.")
    expect_identical(
      review$stderr,
      c(
        paste0(
          "[REVIEW REQUIRED] SOP-GEO-001 stopped safely for manual ",
          "scientific review."
        ),
        "No final project was published.",
        paste0("Retained run: ", retained_dir),
        paste0(
          "Next step: run the same SOP-GEO-001 executable with --doctor."
        )
      ),
      "Review final diagnostic changed."
    )
    expect_identical(
      doctor_tree_snapshot(retained_dir), retained_before,
      "Review CLI modified the retained project."
    )

    malformed <- list(
      null = NULL,
      non_list = "SUCCESS",
      unnamed = list("SUCCESS", retained_dir),
      missing = list(run_status = "SUCCESS"),
      duplicate = structure(
        list("SUCCESS", retained_dir),
        names = c("run_status", "run_status")
      ),
      extra = list(
        run_status = "SUCCESS", project_dir = retained_dir, extra = TRUE
      ),
      status_type = list(run_status = 0L, project_dir = retained_dir),
      status_length = list(
        run_status = c("SUCCESS", "SUCCESS"), project_dir = retained_dir
      ),
      status_na = list(run_status = NA_character_, project_dir = retained_dir),
      status_empty = list(run_status = "", project_dir = retained_dir),
      project_type = list(run_status = "SUCCESS", project_dir = 1L),
      project_length = list(
        run_status = "SUCCESS", project_dir = c(retained_dir, retained_dir)
      ),
      project_na = list(run_status = "SUCCESS", project_dir = NA_character_),
      project_empty = list(run_status = "SUCCESS", project_dir = ""),
      failed = list(run_status = "FAILED", project_dir = retained_dir),
      unknown = list(run_status = "OTHER", project_dir = retained_dir)
    )
    for (case_name in names(malformed)) {
      calls <- 0L
      case <- malformed[[case_name]]
      observed <- invoke_cli("GSE31056", function(gse_id) {
        calls <<- calls + 1L
        case
      })
      expect_identical(
        calls, 1L, paste0("Malformed runner call count changed: ", case_name)
      )
      expect_true(
        inherits(observed$error, "error") && grepl(
          "Internal CLI contract error:", conditionMessage(observed$error),
          fixed = TRUE
        ),
        paste0("Malformed result was not a contract error: ", case_name)
      )
      diagnostics <- c(observed$stdout, observed$stderr)
      expect_true(
        !any(grepl(
          "[SUCCESS]", diagnostics, fixed = TRUE
        )) && !any(grepl("[REVIEW REQUIRED]", diagnostics, fixed = TRUE)),
        paste0("Malformed result emitted a final diagnostic: ", case_name)
      )
      expect_true(
        !any(grepl("Next step:", diagnostics, fixed = TRUE)),
        paste0("Malformed result emitted a Doctor hint: ", case_name)
      )
    }
  }
)

run_test(
  "structured CLI statuses are process-accurate and success timing is final",
  function() {
    process_root <- tempfile("current_cli_process_")
    fake_home <- file.path(process_root, "home")
    dir.create(fake_home, recursive = TRUE)
    harness <- file.path(process_root, "cli_harness.R")
    on.exit(unlink(process_root, recursive = TRUE, force = TRUE), add = TRUE)
    writeLines(c(
      "args <- commandArgs(trailingOnly = TRUE)",
      "candidate <- normalizePath(args[[1L]], mustWork = TRUE)",
      "mode <- args[[2L]]",
      "api <- new.env(parent = globalenv())",
      "sys.source(candidate, envir = api)",
      "setwd(path.expand('~'))",
      "runner <- switch(mode,",
      "  success = function(gse_id) list(run_status = 'SUCCESS', project_dir = file.path(path.expand('~'), 'final')),",
      "  review = function(gse_id) list(run_status = 'STOPPED_FOR_REVIEW', project_dir = file.path(path.expand('~'), 'retained')),",
      "  failure = function(gse_id) stop('PROCESS_RUNNER_FAILURE'),",
      "  malformed = function(gse_id) NULL,",
      "  usage = function(gse_id) stop('USAGE_INVOKED_RUNNER')",
      ")",
      "cli_args <- if (identical(mode, 'usage')) character() else 'GSE31056'",
      "status <- api$cli_entry(cli_args, runner = runner)",
      "quit(save = 'no', status = status, runLast = FALSE)"
    ), harness)
    run_process <- function(mode) {
      output <- suppressWarnings(system2(
        file.path(R.home("bin"), "Rscript"),
        c("--vanilla", shQuote(harness), shQuote(CANDIDATE), shQuote(mode)),
        stdout = TRUE, stderr = TRUE,
        env = paste0("HOME=", fake_home)
      ))
      status <- attr(output, "status")
      list(status = if (is.null(status)) 0L else status, output = output)
    }
    processes <- lapply(
      c("success", "failure", "usage", "review", "malformed"), run_process
    )
    names(processes) <- c(
      "success", "failure", "usage", "review", "malformed"
    )
    expect_identical(
      vapply(processes, `[[`, integer(1), "status"),
      c(success = 0L, failure = 1L, usage = 2L, review = 3L, malformed = 1L),
      "Real Rscript exit statuses changed."
    )
    expect_true(
      any(grepl("PROCESS_RUNNER_FAILURE", processes$failure$output, fixed = TRUE)),
      "Process runner error was not preserved."
    )
    expect_true(
      !any(grepl("Next step:", processes$failure$output, fixed = TRUE)),
      "Unretained process failure displayed a Doctor hint."
    )
    expect_true(
      any(grepl(
        "Internal CLI contract error:", processes$malformed$output,
        fixed = TRUE
      )),
      "Malformed process result did not exit through a contract error."
    )
    expect_identical(
      list.files(fake_home, all.files = TRUE, no.. = TRUE), character(),
      "CLI process seams created files under the isolated HOME."
    )

    candidate_lines <- readLines(CANDIDATE, warn = FALSE)
    expect_true(
      !any(grepl(
        'log_message("INFO", "Workflow completed successfully.")',
        candidate_lines, fixed = TRUE
      )),
      "main still claims success before final validation/publication."
    )
    prepared <- grep(
      "Workflow outputs prepared; validating final artifacts.",
      candidate_lines, fixed = TRUE
    )
    inventory <- grep(
      "artifact_inventory <- build_artifact_inventory(",
      candidate_lines, fixed = TRUE
    )
    publication <- grep(
      "published <- isTRUE(file.rename(project_dir, final_project_dir))",
      candidate_lines, fixed = TRUE
    )
    expect_true(
      length(prepared) == 1L && length(inventory) == 1L &&
        length(publication) == 1L && prepared < inventory &&
        inventory < publication,
      "Prepared-output log no longer precedes final validation/publication."
    )
    expect_true(
      grepl(
        "[SUCCESS] SOP-GEO-001 completed successfully.",
        paste(deparse(body(api$cli_entry)), collapse = "\n"), fixed = TRUE
      ),
      "Final SUCCESS declaration is not owned by cli_entry()."
    )
  }
)

run_test("on-exit failure preparation closes logging once and retains only failed staging", function() {
  fixture <- make_failure_fixture()
  on.exit(unlink(
    c(fixture$root, fixture$failed, fixture$final),
    recursive = TRUE, force = TRUE
  ), add = TRUE)
  close_count <- 0L
  retained <- api$prepare_failed_run(
    fixture$context,
    close_logging_fn = function() close_count <<- close_count + 1L
  )
  expect_identical(close_count, 1L, "Failure preparation did not close logging once.")
  expect_identical(retained, fixture$failed, "Failed staging path changed.")
  expect_true(!dir.exists(fixture$root), "Original staging directory remains.")
  expect_true(dir.exists(fixture$failed), "Failed staging was not retained.")
  expect_true(!dir.exists(fixture$final), "Partial result was published.")
  expect_true(
    !file.exists(file.path(fixture$failed, "RUNNING")),
    "RUNNING marker remains after failure preparation."
  )
  expect_true(
    !file.exists(file.path(
      fixture$failed, "09_manifest",
      paste0(fixture$context$gse_id, "_run_manifest.tsv")
    )),
    "on.exit preparation wrote provisional canonical records."
  )
})

run_test("final failure records retain actual error in README, FAILED and log", function() {
  fixture <- make_failure_fixture("GSE900302")
  on.exit(unlink(
    c(fixture$root, fixture$failed, fixture$final),
    recursive = TRUE, force = TRUE
  ), add = TRUE)
  reason <- "synthetic HTTP 503 while downloading required counts"
  writeLines(reason, fixture$log_path)
  retained <- api$prepare_failed_run(
    fixture$context, close_logging_fn = function() invisible(NULL)
  )
  fixture$context$run_completed_at <- as.POSIXct(
    "2026-07-27 12:01:00", tz = "UTC"
  )
  error <- structure(
    list(message = reason, call = NULL),
    class = c("sop_geo_external_access_failure", "error", "condition")
  )
  classification <- api$classify_failure_record(reason, error = error)
  api$write_failure_machine_records(
    fixture$context, retained, classification, reason
  )
  accession <- fixture$context$gse_id
  manifest_dir <- file.path(retained, "09_manifest")
  canonical <- c(
    paste0(accession, "_run_manifest.tsv"),
    paste0(accession, "_qc_summary.tsv"),
    paste0(accession, "_configuration_snapshot.tsv"),
    paste0(accession, "_artifact_inventory.tsv")
  )
  expect_identical(
    sort(basename(list.files(manifest_dir, pattern = "\\.tsv$"))[
      basename(list.files(manifest_dir, pattern = "\\.tsv$")) %in% canonical
    ]),
    sort(canonical),
    "Final failure canonical record set is not exactly one of each."
  )
  readme <- paste(readLines(file.path(retained, "README.md")), collapse = "\n")
  marker <- paste(readLines(file.path(retained, "FAILED")), collapse = "\n")
  log <- paste(readLines(
    file.path(retained, "08_logs", paste0(accession, "_run.log"))
  ), collapse = "\n")
  expect_true(
    all(vapply(c(readme, marker, log), grepl, logical(1), pattern = reason, fixed = TRUE)),
    "Actual failure reason was not retained in README, FAILED and log."
  )
  expect_true(
    file.exists(file.path(
      retained, "09_manifest", paste0(accession, "_sessionInfo.txt")
    )),
    "Failure sessionInfo is absent."
  )
  expect_true(!dir.exists(fixture$final), "Failure finalizer published partial result.")
})

run_test("review, external, environment, output-validation and generic failures classify stably", function() {
  cases <- list(
    list(
      reason = "Manual scientific review is required.",
      requested = "STOPPED_FOR_REVIEW",
      status = "STOPPED_FOR_REVIEW",
      code = "SCIENTIFIC_REVIEW_REQUIRED"
    ),
    list(
      reason = "Could not resolve host during external access.",
      requested = NULL, status = "FAILED", code = "EXTERNAL_ACCESS_FAILURE"
    ),
    list(
      reason = "Required package namespace is unavailable.",
      requested = NULL, status = "FAILED", code = "ENVIRONMENT_FAILURE"
    ),
    list(
      reason = "Required output artifact validation failed.",
      requested = NULL, status = "FAILED",
      code = "REQUIRED_OUTPUT_VALIDATION_FAILED"
    ),
    list(
      reason = "Synthetic arithmetic defect.",
      requested = NULL, status = "FAILED", code = "PIPELINE_ERROR"
    )
  )
  for (case in cases) {
    result <- api$classify_failure_record(
      case$reason, requested_status = case$requested
    )
    expect_identical(result$run_status, case$status, "Failure run status changed.")
    expect_identical(
      result$failure_reason_code, case$code,
      paste0("Failure code changed for: ", case$reason)
    )
  }
})

run_test("authoritative external-count failure remains blocking", function() {
  roster <- sprintf("GSM%06d", seq_len(3L))
  parsed <- api$parse_series_soft_header(
    c(
      "^SERIES = GSE900001",
      paste0("!Series_sample_id = ", roster),
      "^SAMPLE = GSM000001"
    ),
    "GSE900001"
  )
  expected <- api$extract_expected_gsm_set(parsed$membership)
  error <- api$new_network_access_condition(
    "ncbi_geo_uniform_counts",
    list(
      resource_absent = FALSE, hostname = "ftp.ncbi.nlm.nih.gov",
      category = "http_503", http_status = 503L, retryable = TRUE,
      url = official_url
    ),
    "Synthetic authoritative external access failure."
  )
  result <- api$run_ncbi_expected_sample_gates(
    expected, official_url,
    read_header_fn = function(url) stop(error),
    retrieve_ncbi_fn = function() fail("Blocked route continued."),
    extract_payload_fn = identity
  )
  expect_identical(result$outcome, "blocked", "External count failure fell through.")
  expect_identical(
    result$status, "EXTERNAL_ACCESS_FAILURE",
    "External count failure status changed."
  )
})

run_test(
  "dependency policy repairs a loadable but functionally incompatible package set",
  function() {
    fixture_root <- tempfile("dependency_compatibility_fixture_")
    dir.create(fixture_root)
    on.exit(unlink(fixture_root, recursive = TRUE, force = TRUE), add = TRUE)
    harness_path <- file.path(fixture_root, "compatibility_harness.R")
    stdout_path <- file.path(fixture_root, "stdout.txt")
    stderr_path <- file.path(fixture_root, "stderr.txt")
    fixture_harness <- function(engine_path, fixture_root) {
      fail <- function(...) stop(paste0(..., collapse = ""), call. = FALSE)
      check <- function(value, ...) if (!isTRUE(value)) fail(...)
      source_root <- file.path(fixture_root, "source")
      system_library <- file.path(fixture_root, "system-library")
      user_library <- file.path(fixture_root, "user-library")
      dir.create(source_root, recursive = TRUE)
      dir.create(system_library, recursive = TRUE)
      dir.create(user_library, recursive = TRUE)
      write_package <- function(package, version, suffix, imports = NULL,
                                namespace, code) {
        root <- file.path(source_root, paste0(package, "-", suffix))
        dir.create(file.path(root, "R"), recursive = TRUE)
        description <- c(
          paste0("Package: ", package), "Type: Package",
          paste0("Title: Synthetic ", package),
          "Description: Offline dependency compatibility fixture.",
          paste0("Version: ", version),
          paste0(
            "Authors@R: person('SOP', 'Fixture', role = c('aut', 'cre'), ",
            "email = 'fixture@example.invalid')"
          ),
          "License: MIT", "Encoding: UTF-8"
        )
        if (!is.null(imports)) {
          description <- c(description, paste0("Imports: ", imports))
        }
        writeLines(description, file.path(root, "DESCRIPTION"))
        writeLines(namespace, file.path(root, "NAMESPACE"))
        writeLines(code, file.path(root, "R", "fixture.R"))
        root
      }
      old_vctrs <- write_package(
        "vctrs", "0.6.5", "old",
        namespace = "export(vec_is_vector)",
        code = "vec_is_vector <- function(x) TRUE"
      )
      new_vctrs <- write_package(
        "vctrs", "0.7.3", "new",
        namespace = "export(vec_is_vector)",
        code = paste0(
          "vec_is_vector <- function(x) stop(",
          "'vec_is_vector() is defunct.', call. = FALSE)"
        )
      )
      tibble_package <- write_package(
        "tibble", "3.3.1", "compatible",
        namespace = "export(as_tibble)",
        code = paste0(
          "as_tibble <- function(x) { class(x) <- unique(c(",
          "'tbl_df', 'tbl', class(x))); x }"
        )
      )
      old_dplyr <- write_package(
        "dplyr", "1.0.8", "old", imports = "vctrs",
        namespace = c("importFrom(vctrs,vec_is_vector)", "export(mutate)"),
        code = paste0(
          "mutate <- function(.data, accession) { tryCatch(",
          "vec_is_vector(.data), error = function(parent) stop(structure(",
          "list(message = conditionMessage(parent), ",
          "call = quote(dplyr::mutate(.data, accession = rownames(.data))), ",
          "parent = parent), class = c('dplyr:::mutate_error', ",
          "'rlang_error', 'error', 'condition')))); ",
          ".data$accession <- accession; .data }"
        )
      )
      compatible_dplyr <- write_package(
        "dplyr", "1.2.1", "compatible", imports = "vctrs",
        namespace = c("importFrom(vctrs,vec_is_vector)", "export(mutate)"),
        code = paste0(
          "mutate <- function(.data, accession) { ",
          ".data$accession <- accession; .data }"
        )
      )
      r_command <- normalizePath(file.path(R.home("bin"), "R"), mustWork = TRUE)
      rscript_command <- normalizePath(
        file.path(R.home("bin"), "Rscript"), mustWork = TRUE
      )
      install_package <- function(path, library, user = library,
                                  site = system_library) {
        output <- suppressWarnings(system2(
          r_command,
          c(
            "CMD", "INSTALL", "--no-multiarch", "--no-test-load",
            paste0("--library=", shQuote(library)), shQuote(path)
          ),
          stdout = TRUE, stderr = TRUE,
          env = c(
            paste0("R_LIBS_USER=", shQuote(user)),
            paste0("R_LIBS_SITE=", shQuote(site))
          )
        ))
        status <- attr(output, "status")
        if (is.null(status)) status <- 0L
        check(
          identical(as.integer(status), 0L),
          "Could not install fixture ", basename(path), ": ",
          paste(output, collapse = " | ")
        )
      }
      install_package(old_vctrs, system_library)
      install_package(tibble_package, system_library)
      install_package(old_dplyr, system_library)
      install_package(new_vctrs, user_library)
      library_paths <- c(user_library, system_library, .Library)
      api <- new.env(parent = globalenv())
      sys.source(engine_path, envir = api)

      manual_path <- file.path(fixture_root, "manual-smoke.R")
      manual_result <- file.path(fixture_root, "manual-smoke.rds")
      writeLines(c(
        "args <- commandArgs(trailingOnly = TRUE)",
        ".libPaths(strsplit(args[[1L]], .Platform$path.sep, fixed = TRUE)[[1L]])",
        "frame <- data.frame(value = 1:2, row.names = c('GSM1', 'GSM2'))",
        "result <- tryCatch(dplyr::mutate(frame, accession = rownames(frame)), error = identity)",
        "saveRDS(result, args[[2L]])"
      ), manual_path)
      manual_status <- system2(
        rscript_command,
        c(
          "--vanilla", shQuote(manual_path),
          shQuote(paste(library_paths, collapse = .Platform$path.sep)),
          shQuote(manual_result)
        ),
        stdout = TRUE, stderr = TRUE
      )
      check(is.null(attr(manual_status, "status")), "Manual smoke process failed.")
      original_error <- readRDS(manual_result)
      check(
        inherits(original_error, "dplyr:::mutate_error") &&
          grepl("vec_is_vector() is defunct", conditionMessage(original_error),
                fixed = TRUE),
        "Synthetic old-dplyr/new-vctrs failure was not reproduced."
      )
      required_api <- c(
        "dependency_compatibility_rules", "dependency_functional_checks",
        "run_dependency_functional_checks_fresh",
        "evaluate_dependency_compatibility",
        "build_dependency_installation_plan"
      )
      missing_api <- required_api[!vapply(
        required_api, exists, logical(1), envir = api, inherits = FALSE
      )]
      check(
        !length(missing_api),
        "Production lacks version/functional compatibility API(s): ",
        paste(missing_api, collapse = ", "), "; reproduced_condition=",
        paste(class(original_error), collapse = "/"), ": ",
        conditionMessage(original_error)
      )
      parent_before <- loadedNamespaces()
      probe <- api$probe_dependency_namespaces_fresh(
        c("dplyr", "vctrs", "tibble"),
        engine_path = engine_path, rscript_path = rscript_command,
        library_paths = library_paths
      )
      check(
        identical(parent_before, loadedNamespaces()) &&
          all(probe$records$available),
        "Namespace probe did not remain clean or packages were not loadable."
      )
      functional <- api$run_dependency_functional_checks_fresh(
        api$dependency_functional_checks(),
        engine_path = engine_path, rscript_path = rscript_command,
        library_paths = library_paths
      )
      check(
        !all(functional$records$passed) &&
          inherits(functional$conditions[[1L]], "dplyr:::mutate_error") &&
          identical(
            functional$records$condition_message[[1L]],
            conditionMessage(functional$conditions[[1L]])
          ),
        "Fresh functional validation accepted the incompatible package set."
      )
      missing_rows <- probe$records[rep(1L, 2L), , drop = FALSE]
      missing_rows$package <- c("httr2", "rvest")
      missing_rows$available <- FALSE
      missing_rows$condition_class <- "packageNotFoundError/error/condition"
      missing_rows$condition_message <- paste0(
        "there is no package called '", missing_rows$package, "'"
      )
      missing_rows$condition_package <- missing_rows$package
      missing_rows$loaded_version <- NA_character_
      missing_rows$loaded_path <- NA_character_
      missing_rows$disk_version <- NA_character_
      missing_rows$disk_path <- NA_character_
      combined_probe <- probe
      combined_probe$records <- rbind(probe$records, missing_rows)
      combined_probe$conditions <- c(
        probe$conditions,
        lapply(missing_rows$package, function(package) structure(
          list(
            message = paste0("there is no package called '", package, "'"),
            call = quote(loadNamespace(package)), package = package
          ),
          class = c("packageNotFoundError", "error", "condition")
        ))
      )
      compatibility <- api$evaluate_dependency_compatibility(
        combined_probe, api$dependency_compatibility_rules()
      )
      plan <- api$build_dependency_installation_plan(
        cran = c("dplyr", "vctrs", "tibble", "httr2", "rvest"),
        bioc = character(), bootstrap = character(),
        probe = combined_probe, compatibility = compatibility,
        functional = functional,
        functional_checks = api$dependency_functional_checks(),
        update = FALSE
      )
      check(
        all(c("dplyr", "httr2", "rvest") %in% plan$cran) &&
          !"sopunrelated" %in% plan$cran,
        "Repair plan did not include the bounded compatibility repair."
      )
      rules <- api$dependency_compatibility_rules()
      check(
        all(c("dplyr", "vctrs", "tibble") %in% rules$package) &&
          all(rules$source == "CRAN") &&
          all(nzchar(rules$minimum_version)) && all(nzchar(rules$reason)),
        "Compatibility rules lack source, version or rationale."
      )

      install_package(
        compatible_dplyr, user_library,
        user = user_library, site = system_library
      )
      final_probe <- api$probe_dependency_namespaces_fresh(
        c("dplyr", "vctrs", "tibble"),
        engine_path = engine_path, rscript_path = rscript_command,
        library_paths = library_paths
      )
      final_functional <- api$run_dependency_functional_checks_fresh(
        api$dependency_functional_checks(),
        engine_path = engine_path, rscript_path = rscript_command,
        library_paths = library_paths
      )
      final_compatibility <- api$evaluate_dependency_compatibility(
        final_probe, rules
      )
      check(
        all(final_compatibility$satisfied) &&
          all(final_functional$records$passed) &&
          identical(parent_before, loadedNamespaces()),
        "Same-run user-library repair did not pass fresh validation."
      )
      dplyr_row <- final_probe$records[
        final_probe$records$package == "dplyr", , drop = FALSE
      ]
      check(
        identical(dplyr_row$loaded_version, "1.2.1") &&
          identical(
            normalizePath(dplyr_row$loaded_path, mustWork = TRUE),
            normalizePath(file.path(user_library, "dplyr"), mustWork = TRUE)
          ),
        "Compatible dplyr was not selected from the user library."
      )
      check(
        identical(
          as.character(utils::packageVersion(
            "dplyr", lib.loc = system_library
          )),
          "1.0.8"
        ),
        "Compatibility repair modified the synthetic system library."
      )
      final_plan <- api$build_dependency_installation_plan(
        cran = c("dplyr", "vctrs", "tibble"), bioc = character(),
        bootstrap = character(), probe = final_probe,
        compatibility = final_compatibility,
        functional = final_functional,
        functional_checks = api$dependency_functional_checks(),
        update = FALSE
      )
      check(
        !length(final_plan$cran),
        "A known compatible package set was scheduled for reinstallation."
      )
      source_text <- paste(readLines(engine_path, warn = FALSE), collapse = "\n")
      check(
        !grepl("update.packages(", source_text, fixed = TRUE),
        "Production introduced unbounded package updates."
      )
      cat("PACKAGE_COMPATIBILITY_FIXTURE_OK\n")
      invisible(TRUE)
    }
    writeLines(c(
      paste0(
        "fixture_harness <- ",
        paste(deparse(fixture_harness, width.cutoff = 120L), collapse = "\n")
      ),
      "args <- commandArgs(trailingOnly = TRUE)",
      "fixture_harness(args[[1L]], args[[2L]])"
    ), harness_path)
    status <- suppressWarnings(system2(
      normalizePath(file.path(R.home("bin"), "Rscript"), mustWork = TRUE),
      c(
        "--vanilla", shQuote(harness_path), shQuote(CANDIDATE),
        shQuote(file.path(fixture_root, "work"))
      ),
      stdout = stdout_path, stderr = stderr_path
    ))
    output <- paste(c(
      readLines(stdout_path, warn = FALSE),
      readLines(stderr_path, warn = FALSE)
    ), collapse = "\n")
    expect_identical(
      as.integer(status), 0L,
      paste0("Dependency compatibility fixture failed: ", output)
    )
    expect_true(
      grepl("PACKAGE_COMPATIBILITY_FIXTURE_OK", output, fixed = TRUE),
      "Dependency compatibility fixture did not reach same-run GREEN."
    )
  }
)

run_test("dependency condition classification is total and preserves originals", function() {
  make_condition <- function(call = NULL, classes = c("error", "condition"),
                             parent = NULL, message = "Synthetic condition.") {
    structure(
      list(message = message, call = call, parent = parent),
      class = unique(c(classes, "error", "condition"))
    )
  }
  package_error <- structure(
    list(
      message = "there is no package called 'httr2'",
      call = quote(loadNamespace("httr2")), package = "httr2"
    ),
    class = c("packageNotFoundError", "error", "condition")
  )
  exact_dplyr <- make_condition(
    call = quote(dplyr::mutate(.data, accession = rownames(.data))),
    classes = c("dplyr:::mutate_error", "rlang_error"),
    message = "vec_is_vector() is defunct."
  )
  cases <- list(
    null = make_condition(NULL),
    symbol = make_condition(as.name("loadNamespace")),
    ordinary_call = make_condition(quote(loadNamespace("httr2"))),
    namespaced_call = make_condition(quote(dplyr::mutate(x, y = 1L))),
    language = make_condition(expression(loadNamespace("httr2"))),
    pairlist = make_condition(pairlist(loadNamespace, "httr2")),
    list = make_condition(list(as.name("loadNamespace"), "httr2")),
    malformed_call = make_condition(call("::")),
    rlang_parent = make_condition(
      quote(dplyr::mutate(x, y = 1L)), classes = "rlang_error",
      parent = package_error
    ),
    exact_dplyr = exact_dplyr
  )
  observed <- lapply(cases, function(condition) {
    tryCatch(api$is_dependency_failure_condition(condition), error = identity)
  })
  for (name in names(observed)) {
    expect_true(
      is.logical(observed[[name]]) && length(observed[[name]]) == 1L &&
        !is.na(observed[[name]]),
      paste0(
        "Dependency classifier was not total for ", name, ": ",
        if (inherits(observed[[name]], "condition")) {
          conditionMessage(observed[[name]])
        } else {
          paste(observed[[name]], collapse = ",")
        }
      )
    )
  }
  expect_true(
    isTRUE(observed$ordinary_call) && isTRUE(observed$rlang_parent) &&
      !isTRUE(observed$namespaced_call) && !isTRUE(observed$exact_dplyr),
    "Dependency classifier over- or under-classified call/parent conditions."
  )
  captured <- api$capture_acquisition_result(function() stop(exact_dplyr))
  expect_true(
    identical(captured, exact_dplyr),
    "Classifier replaced the original dplyr condition during acquisition."
  )
  expect_true(
    exists(
      "classify_failure_record_safely", envir = api, inherits = FALSE
    ),
    "Production lacks a fail-safe outer classification boundary."
  )
  classifier_error <- simpleError("Synthetic classifier implementation failure.")
  safe <- api$classify_failure_record_safely(
    conditionMessage(exact_dplyr), error = exact_dplyr,
    classifier_fn = function(...) stop(classifier_error)
  )
  expect_true(
    is.list(safe$classification) &&
      identical(safe$original_error, exact_dplyr) &&
      identical(safe$classifier_error, classifier_error) &&
      identical(safe$classification$failure_reason_code, "PIPELINE_ERROR"),
    "Fail-safe classification did not preserve the original condition."
  )

  fixture <- make_failure_fixture("GSE900305")
  writeLines(character(), fixture$log_path, useBytes = TRUE)
  on.exit(unlink(
    c(fixture$root, fixture$failed, fixture$final),
    recursive = TRUE, force = TRUE
  ), add = TRUE)
  original_main <- api$main
  original_classifier <- api$classify_failure_record
  on.exit(assign("main", original_main, envir = api), add = TRUE)
  on.exit(assign(
    "classify_failure_record", original_classifier, envir = api
  ), add = TRUE)
  assign(
    "main",
    function(gse_id, run_context) {
      run_context$failed_dir <- fixture$root
      run_context$failure_context <- fixture$context
      stop(exact_dplyr)
    },
    envir = api
  )
  assign(
    "classify_failure_record",
    function(...) stop(classifier_error),
    envir = api
  )
  retained_messages <- capture.output(
    retained_error <- tryCatch(
      api$execute_pipeline("GSE900305"), error = identity
    ),
    type = "message"
  )
  expect_true(
    inherits(retained_error, "error"),
    "Fail-safe outer handling swallowed the original pipeline failure."
  )
  retained_root <- fixture$context$project_dir
  retained_log <- readLines(file.path(
    retained_root, "08_logs", paste0(fixture$context$gse_id, "_run.log")
  ), warn = FALSE)
  original_line <- grep(
    "Actual error: vec_is_vector() is defunct.", retained_log, fixed = TRUE
  )
  expect_true(
    length(original_line) == 1L,
    "Retained log did not preserve the original condition exactly once."
  )
  failed_record <- readLines(
    fixture$context$evidence_paths$failed, warn = FALSE
  )
  expect_true(
    any(grepl(
      "error_message: vec_is_vector() is defunct.",
      failed_record, fixed = TRUE
    )) && any(grepl(
      paste0(
        "error_condition_class: dplyr:::mutate_error/rlang_error/",
        "error/condition"
      ),
      failed_record, fixed = TRUE
    )) && any(grepl(
      "error_condition_call: dplyr::mutate(.data, accession = rownames(.data))",
      failed_record, fixed = TRUE
    )),
    paste0(
      "Retained FAILED record did not preserve the original condition ",
      "class, call and message."
    )
  )
  retained_manifest <- api$validate_machine_record_schema(
    retained_root, fixture$context$gse_id
  )$run_manifest
  expect_identical(
    retained_manifest$failure_reason_code, "PIPELINE_ERROR",
    "Classifier fail-safe did not use the existing generic failure vocabulary."
  )
  expect_true(
    any(grepl(
      "Failed run retained", retained_messages, fixed = TRUE
    )),
    "Fail-safe retained failure omitted its user-facing location."
  )
  expect_true(
    !any(grepl(
      "Failure classifier diagnostic", retained_log, fixed = TRUE
    )),
    "A deprecated duplicate terminal classifier remained authoritative."
  )
  source_text <- paste(readLines(CANDIDATE, warn = FALSE), collapse = "\n")
  expect_true(
    !grepl("head[[1L]] %in%", source_text, fixed = TRUE),
    "Classifier still compares an arbitrary language object with %in%."
  )
})

run_test("outer failure handling invokes main once", function() {
  original_main <- api$main
  on.exit(assign("main", original_main, envir = api), add = TRUE)
  invocations <- 0L
  assign(
    "main",
    function(gse_id, run_context) {
      invocations <<- invocations + 1L
      stop("EXTERNAL_ACCESS_FAILURE: injected final acquisition failure")
    },
    envir = api
  )
  messages <- capture.output(
    error <- tryCatch(api$execute_pipeline("GSE900001"), error = identity),
    type = "message"
  )
  expect_true(inherits(error, "error"), "Outer wrapper swallowed the failure.")
  expect_identical(invocations, 1L, "Outer wrapper invoked main more than once.")
  expect_true(
    any(grepl("EXTERNAL_ACCESS_FAILURE", messages, fixed = TRUE)),
    "Outer failure message lost its classification."
  )
  expect_true(
    !any(grepl("Next step:", messages, fixed = TRUE)),
    "Failure without a retained run displayed a Doctor hint."
  )
})

cat("\nCurrent engineering summary\n")
cat("tests_passed=", tests_passed, "/", tests_run, "\n", sep = "")
if (tests_passed != tests_run) {
  cat("CURRENT_ENGINEERING_CONTRACT_TESTS_FAILED\n")
  quit(save = "no", status = 1L, runLast = FALSE)
}
cat("CURRENT_ENGINEERING_CONTRACT_TESTS_PASS\n")
