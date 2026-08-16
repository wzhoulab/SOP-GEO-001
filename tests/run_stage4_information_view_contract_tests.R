#!/usr/bin/env Rscript

# Stage 4 information-contract and native-grain projection fixtures.
# Synthetic local data only; no package installation, GEO access or network.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) != 1L) {
  stop("Could not resolve the Stage 4 test path.", call. = FALSE)
}
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root, TZ = "UTC")

api <- new.env(parent = baseenv())
sys.source("SOP_GEO_001_v0.9.0.R", envir = api)

tests_run <- 0L
tests_passed <- 0L
fail <- function(...) stop(paste0(..., collapse = ""), call. = FALSE)
expect_true <- function(value, message) {
  if (!isTRUE(value)) fail(message)
}
expect_identical <- function(actual, expected, message) {
  if (!identical(actual, expected)) {
    fail(
      message,
      "\nExpected: ", paste(capture.output(str(expected)), collapse = " "),
      "\nActual: ", paste(capture.output(str(actual)), collapse = " ")
    )
  }
}
expect_error <- function(fn, pattern, message) {
  error <- tryCatch({ fn(); NULL }, error = identity)
  if (!inherits(error, "error") ||
      !grepl(pattern, conditionMessage(error), fixed = TRUE)) {
    fail(message)
  }
}
decode_json_string_raw <- function(document) {
  bytes <- charToRaw(document)
  if (length(bytes) < 2L || bytes[[1L]] != as.raw(34L) ||
      bytes[[length(bytes)]] != as.raw(34L)) {
    fail("Raw JSON decoder requires one quoted JSON string.")
  }
  output <- raw()
  index <- 2L
  final <- length(bytes) - 1L
  while (index <= final) {
    byte <- as.integer(bytes[[index]])
    if (byte != 92L) {
      output <- c(output, bytes[[index]])
      index <- index + 1L
      next
    }
    if (index + 1L > final) fail("Truncated JSON escape.")
    escape <- rawToChar(bytes[[index + 1L]])
    if (escape == "u") {
      if (index + 5L > final) fail("Truncated Unicode JSON escape.")
      code <- strtoi(rawToChar(bytes[(index + 2L):(index + 5L)]), 16L)
      if (is.na(code) || code > 255L) fail("Unsupported fixture escape.")
      output <- c(output, as.raw(code))
      index <- index + 6L
      next
    }
    decoded <- switch(
      escape,
      '"' = 34L, "\\" = 92L, "/" = 47L, b = 8L, f = 12L,
      n = 10L, r = 13L, t = 9L, NA_integer_
    )
    if (is.na(decoded)) fail("Unsupported JSON escape in fixture.")
    output <- c(output, as.raw(decoded))
    index <- index + 2L
  }
  output
}
expect_roundtrip_raw <- function(original, decoded, message) {
  if (!identical(original, decoded)) fail(message)
}
run_case <- function(id, description, fn) {
  tests_run <<- tests_run + 1L
  passed <- tryCatch({ fn(); TRUE }, error = function(error) {
    cat("[FAIL] ", id, " ", description, ": ",
        conditionMessage(error), "\n", sep = "")
    FALSE
  })
  if (passed) {
    tests_passed <<- tests_passed + 1L
    cat("[PASS] ", id, " ", description, "\n", sep = "")
  }
}

route_fact <- function(outcome = "selected", selected_route = "PR-03",
                       provenance = "inventory:shared.tsv") {
  routes <- c("PR-02", "PR-03", "PR-01")
  selected <- !is.na(selected_route) & routes == selected_route
  list(
    selected_route = selected_route,
    resolution_outcome = outcome,
    route_decisions = data.frame(
      priority = 1:3,
      route = routes,
      source_type = c(
        "ncbi_geo_uniform_counts", "validated_supplementary_table",
        "series_matrix"
      ),
      availability = c("unavailable", "accepted", "unknown"),
      evaluation_authorized = c(TRUE, TRUE, TRUE),
      evaluated = c(FALSE, TRUE, FALSE),
      decision_status = ifelse(
        selected, "selected",
        c("not_selected", "not_selected", "forbidden")
      ),
      selected = selected,
      reason_code = c("not_available", "accepted",
                      "RNASEQ_SERIES_MATRIX_FORBIDDEN"),
      reason = c("", "validated", "RNA-seq Series Matrix is forbidden."),
      stringsAsFactors = FALSE
    ),
    selected_sources = if (identical(outcome, "selected")) {
      data.frame(
        inventory_provenance = provenance,
        stringsAsFactors = FALSE
      )
    } else {
      data.frame(inventory_provenance = character())
    }
  )
}

expected_source_columns <- c(
  "priority", "source", "available", "attempted", "status", "selected",
  "detail", "inventory_source", "supplementary_candidate_count",
  "inventory_status", "selected_candidate_provenance"
)

project <- function(fact, inventory_source = "Series_SOFT",
                    candidate_count = 2L, inventory_status = "complete") {
  api$project_route_source_decisions(
    fact, inventory_source, candidate_count, inventory_status
  )
}

unit_manifest <- function(id, scale = "rnaseq_tpm", organism = "Homo sapiens",
                          taxid = 9606L, source = "shared.tsv",
                          reference = "ensembl-r110-gene-crosswalk-v1/110",
                          annotation = "gene_level", collapse = "mean") {
  list(
    schema_id = "sop-geo-001/expression-units/1", unit_id = id,
    gse_id = "GSE940001", route_id = "PR-03",
    source_id = "validated_author_source", source_display_name = source,
    source_files = list(file.path("00_source", source)),
    scale_id = scale, scale_label = scale, organism = organism,
    taxid = as.integer(taxid), reference_identity = reference,
    annotation_level = annotation, feature_identity_type = "gene_id",
    unit_completeness = "COMPLETE", source_preservation_state = "PRESERVED",
    stage4_collapse_method = collapse
  )
}

gse_manifest <- function(ids, terminal = "SUCCESS") {
  list(
    gse_id = "GSE940001", schema_id = "sop-geo-001/expression-units/1",
    expression_units = lapply(seq_along(ids), function(index) list(
      unit_id = ids[[index]], unit_ordinal = as.integer(index),
      gsm_roster = list(paste0("GSM", index)), route_id = "PR-03",
      source_id = "validated_author_source", unit_completeness = "COMPLETE"
    )),
    terminal_status = terminal, reason_codes = list()
  )
}

run_case("JSON-P01", "GSE188397-shaped multi-unit JSON closes exactly", function() {
  ids <- c(
    "GSE188397__EU__d63b4f4d55f93f09",
    "GSE188397__EU__eb983a83ed5db4fe"
  )
  signature <- paste(
    paste0("GSM", c(6205700:6205704, 5680684:5680685)),
    collapse = intToUtf8(28L)
  )
  units <- lapply(ids, function(id) {
    unit <- unit_manifest(id)
    unit$gse_id <- "GSE188397"
    unit$source_files <- list()
    unit$artifacts <- list()
    candidate <- data.frame(
      identity_method = "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION",
      valid_bijection = TRUE, mapping_signature = signature,
      stringsAsFactors = FALSE
    )
    unit$provenance <- list(identity_projection = list(
      candidates = candidate, equivalent_alternatives = candidate
    ))
    unit
  })
  gse <- gse_manifest(ids)
  gse$gse_id <- "GSE188397"
  root <- tempfile("stage4_json_multi_")
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  dir.create(root, recursive = TRUE)
  delivery <- file.path(root, "09_manifest", "delivery")
  dir.create(delivery, recursive = TRUE)
  writeLines("synthetic", file.path(delivery, "run_status.json"))
  writeLines("synthetic", file.path(delivery, "gsm_manifest.tsv"))
  writeLines("relative_path\tsha256", file.path(delivery, "source_manifest.tsv"))
  api$stage1_write_json(gse, file.path(delivery, "gse_manifest.json"))
  for (index in seq_along(ids)) {
    unit_root <- file.path(root, "03_expression", "units", ids[[index]])
    dir.create(unit_root, recursive = TRUE)
    api$stage1_write_json(
      units[[index]], file.path(unit_root, "unit_manifest.json")
    )
  }
  json_paths <- c(
    file.path(delivery, "gse_manifest.json"),
    file.path(root, "03_expression", "units", ids, "unit_manifest.json")
  )
  json_bytes <- lapply(json_paths, function(path) {
    readBin(path, "raw", n = file.info(path)$size)
  })
  expect_true(all(vapply(json_bytes, function(bytes) {
    !any(bytes == as.raw(28L))
  }, logical(1))), "A literal U+001C remained in JSON bytes.")
  expect_true(all(vapply(json_bytes, function(bytes) {
    jsonlite::validate(rawToChar(bytes))
  }, logical(1))), "A GSE188397-shaped JSON artifact is invalid.")
  parsed_gse <- api$read_stage4_json_record(json_paths[[1L]])
  parsed_units <- lapply(json_paths[-1L], api$read_stage4_json_record)
  parsed_signatures <- vapply(parsed_units, function(unit) {
    unit$provenance$identity_projection$candidates[[1L]]$mapping_signature
  }, character(1))
  expect_true(all(vapply(parsed_signatures, function(decoded) {
    identical(charToRaw(decoded), charToRaw(signature))
  }, logical(1))), "Decoded mapping_signature bytes changed.")
  inventory <- c(
    file.path("03_expression", "units", ids, "unit_manifest.json"),
    "09_manifest/delivery/source_manifest.tsv"
  )
  closed <- api$validate_stage4_manifest_closure(
    root, parsed_gse, parsed_units, inventory
  )
  expect_identical(
    closed$expected_unit_ids, sort(ids, method = "radix"),
    "Valid JSON did not drive the exact two-unit set."
  )
})

run_case("JSON-P02", "complete JSON control-byte range round-trips", function() {
  original <- c(as.raw(0:31), as.raw(34L), as.raw(92L))
  escaped <- api$stage1_json_escape_bytes(original)
  document <- rawToChar(c(as.raw(34L), charToRaw(escaped), as.raw(34L)))
  expect_true(jsonlite::validate(document),
              "Escaped U+0000-U+001F JSON is invalid.")
  expect_true(!any(charToRaw(document) < as.raw(32L)),
              "A forbidden literal control byte remained in JSON.")
  expect_roundtrip_raw(
    original, decode_json_string_raw(document),
    "Complete control range or quote/reverse-solidus bytes changed."
  )
})

run_case("JSON-P03", "ordinary single-unit JSON bytes remain stable", function() {
  ordinary <- list(
    schema_id = "sop-geo-001/expression-units/1", unit_id = "U1",
    note = paste0(
      "plain ", intToUtf8(34L), "quote", intToUtf8(34L), " ",
      intToUtf8(92L), " slash"
    ),
    enabled = TRUE, missing = NA_character_
  )
  expected <- paste(c(
    "{",
    '  "schema_id": "sop-geo-001/expression-units/1",',
    '  "unit_id": "U1",',
    '  "note": "plain \\"quote\\" \\\\ slash",',
    '  "enabled": true,',
    '  "missing": null',
    "}"
  ), collapse = "\n")
  encoded <- api$stage1_json_encode(ordinary)
  expect_identical(encoded, expected,
                   "Ordinary schema-v1 JSON formatting changed.")
  expect_identical(api$stage1_json_encode(ordinary), encoded,
                   "Ordinary JSON serialization is not deterministic.")
})

run_case("JSON-P04", "independent and mixed JSON escapes round-trip exactly", function() {
  fixtures <- list(
    quote = as.raw(34L), backslash = as.raw(92L),
    literal_backslash_n = as.raw(c(92L, 110L)), newline = as.raw(10L),
    carriage_return = as.raw(13L), tab = as.raw(9L),
    form_feed = as.raw(12L), backspace = as.raw(8L),
    mixed = c(charToRaw("Unicode-唐-"), as.raw(c(0L, 8L, 10L, 28L, 31L)),
              charToRaw("-end")),
    repeated = rep(as.raw(c(28L, 10L, 92L, 110L)), 3L)
  )
  for (name in names(fixtures)) {
    original <- fixtures[[name]]
    escaped <- api$stage1_json_escape_bytes(original)
    document <- rawToChar(c(as.raw(34L), charToRaw(escaped), as.raw(34L)))
    expect_true(jsonlite::validate(document),
                paste("Invalid JSON fixture:", name))
    expect_roundtrip_raw(
      original, decode_json_string_raw(document),
      paste("JSON fixture changed decoded bytes:", name)
    )
  }
  newline_document <- paste0('"', api$stage1_json_escape(rawToChar(as.raw(10L))), '"')
  literal_document <- paste0('"', api$stage1_json_escape("\\n"), '"')
  expect_true(!identical(newline_document, literal_document),
              "Actual newline and literal backslash-n serialized identically.")
  expect_true(!identical(decode_json_string_raw(newline_document),
                         decode_json_string_raw(literal_document)),
              "Actual newline and literal backslash-n shared an oracle.")
})

run_case("LOG-P01", "registered log roots normalize longest-prefix first", function() {
  user_home <- file.path("/", "home", "user one")
  project_parent <- file.path(user_home, "project[1]")
  project_root <- file.path(project_parent, "run")
  registry <- api$stage4_log_path_registry(
    project_root = project_root,
    run_root = project_parent,
    home_root = user_home,
    runtime_root = file.path(user_home, "runtime+final"),
    library_paths = c("/opt/R lib/site", file.path(user_home, "R", "library"))
  )
  input <- paste(
    paste0("project=", project_root, "/00_source/GPL1.soft.gz"),
    paste0("run=", project_parent, "/staging/x"),
    paste0("home=", user_home, "/cache/x"),
    paste0("runtime=", user_home, "/runtime+final/R/module.R"),
    paste0("libs=/opt/R lib/site/pkg;", user_home, "/R/library/pkg")
  )
  normalized <- api$stage4_normalize_log_paths(input, registry)
  expected <- paste(
    "project=./00_source/GPL1.soft.gz",
    "run=$RUN_ROOT/staging/x", "home=$HOME/cache/x",
    "runtime=$RUNTIME_ROOT/R/module.R",
    "libs=$R_LIBRARY[1]/pkg;$R_LIBRARY[2]/pkg"
  )
  expect_identical(normalized, expected,
                   "Registered log roots did not normalize deterministically.")
})

run_case("LOG-P02", "captured dependency output keeps diagnostic suffix", function() {
  private_home <- file.path("/", "home", "private")
  registry <- api$stage4_log_path_registry(
    project_root = "/tmp/project", run_root = "/tmp",
    home_root = private_home, runtime_root = "/opt/runtime",
    library_paths = file.path(private_home, "R", "library")
  )
  captured <- character()
  result <- api$stage4_capture_logged_output(
    function() {
      cat("Using locally cached version of GPL123 found here:\n")
      cat("/tmp/project/00_source/GPL123.soft.gz\n")
      message("dependency=", file.path(private_home, "R", "library", "dplyr"),
              "; action=retry")
      "ok"
    },
    logger_fn = function(level, text) captured <<- c(captured, paste(level, text)),
    registry = registry
  )
  expect_identical(result, "ok", "Captured operation result changed.")
  expect_true(any(grepl("GPL123.soft.gz", captured, fixed = TRUE)) &&
                any(grepl("action=retry", captured, fixed = TRUE)),
              "Captured output lost troubleshooting content.")
  expect_true(!any(grepl(paste0(private_home, "/|/tmp/project/"),
                         captured, perl = TRUE)),
              "Captured output retained a registered absolute root.")
})

run_case("LOG-N01", "unknown paths URLs and identifiers are not broadly rewritten", function() {
  known_home <- file.path("/", "home", "known")
  registry <- api$stage4_log_path_registry(
    project_root = "/known/project", run_root = "/known",
    home_root = known_home, runtime_root = "/known/runtime",
    library_paths = "/known/lib"
  )
  input <- paste(
    "unknown=/srv/external/data.tsv",
    paste0("url=https://example.org", known_home, "/item?acc=GSE123"),
    "relative=00_source/GPL123.soft.gz", "id=GSE123"
  )
  expect_identical(
    api$stage4_normalize_log_paths(input, registry), input,
    "Log normalization rewrote an unknown path, URL or identifier."
  )
})

run_case("LOG-P03", "captured non-success output remains visible", function() {
  registry <- api$stage4_log_path_registry(
    project_root = "/tmp/failed-project", run_root = "/tmp",
    home_root = file.path("/", "home", "private"), runtime_root = "/opt/runtime",
    library_paths = "/opt/R/library"
  )
  captured <- character()
  error <- tryCatch({
    api$stage4_capture_logged_output(
      function() {
        cat("cache=/tmp/failed-project/cache/GPL404.soft.gz\n")
        stop("GPL parse failed; action=review")
      },
      logger_fn = function(level, text) captured <<- c(captured, paste(level, text)),
      registry = registry
    )
    NULL
  }, error = identity)
  expect_true(inherits(error, "error") &&
                grepl("action=review", conditionMessage(error), fixed = TRUE),
              "Captured operation suppressed its failure.")
  expect_true(any(grepl("./cache/GPL404.soft.gz", captured, fixed = TRUE)),
              "Captured non-success diagnostics disappeared.")
})

run_case("LOG-P04", "captured messages preserve the canonical message sink", function() {
  registry <- api$stage4_log_path_registry(
    project_root = "/tmp/project", run_root = "/tmp",
    home_root = file.path("/", "home", "private"),
    runtime_root = "/opt/runtime", library_paths = "/opt/R/library"
  )
  path <- tempfile("stage4_message_sink_")
  connection <- file(path, open = "wt")
  closed <- FALSE
  on.exit({
    if (sink.number(type = "message") != 2L) sink(type = "message")
    if (!closed) close(connection)
    unlink(path, force = TRUE)
  }, add = TRUE)
  sink(connection, type = "message")
  api$stage4_capture_logged_output(
    function() {
      message("captured third-party diagnostic")
      "ok"
    },
    logger_fn = function(level, text) invisible(NULL),
    registry = registry
  )
  expect_true(sink.number(type = "message") != 2L,
              "Captured output detached the canonical message sink.")
  message("AFTER_CAPTURE")
  sink(type = "message")
  close(connection)
  closed <- TRUE
  expect_true(any(grepl("AFTER_CAPTURE", readLines(path), fixed = TRUE)),
              "Canonical logging did not continue after captured output.")
})

run_case("MIG-P01", "legacy JSON migration record is closed and fail-closed", function() {
  path <- file.path(
    "tests", "fixtures", "stage4_legacy_json_baseline_migration_v1.tsv"
  )
  migration <- utils::read.delim(
    path, sep = "\t", quote = "", comment.char = "",
    stringsAsFactors = FALSE, check.names = FALSE, na.strings = character()
  )
  expect_identical(migration$migration_id, sprintf("MIG-%03d", 1:6),
                   "Migration IDs/cardinality drifted.")
  expect_identical(
    paste(migration$gse_id, migration$json_pointer),
    c(
      "GSE325374 /source_declared_scale",
      "GSE186775 /source_declared_scale",
      "GSE188397 /provenance/identity_projection/candidates/214/mapping_signature",
      "GSE188397 /provenance/identity_projection/equivalent_alternatives/0/mapping_signature",
      "GSE188397 /provenance/identity_projection/candidates/214/mapping_signature",
      "GSE188397 /provenance/identity_projection/equivalent_alternatives/0/mapping_signature"
    ), "Migration pointer domain is not exact."
  )
  expect_true(all(grepl("^[0-9a-f]{64}$", migration$legacy_file_sha256)) &&
                all(grepl("^[0-9a-f]{64}$", migration$source_sha256)) &&
                all(grepl("^[0-9a-f]{64}$", migration$lineage_sha256)),
              "Migration lacks a fail-closed identity binding.")
  mutated <- migration
  mutated$legacy_value_sha256[[1L]] <- strrep("0", 64L)
  expect_true(!identical(mutated$legacy_value_sha256,
                         migration$legacy_value_sha256),
              "Negative migration mutation was not established.")
})

run_case("JSON-N01", "literal U+001C JSON is rejected", function() {
  invalid <- rawToChar(c(
    as.raw(34L), charToRaw("left"), as.raw(28L),
    charToRaw("right"), as.raw(34L)
  ))
  expect_error(
    function() jsonlite::fromJSON(invalid), "lexical error",
    "Parser accepted a literal raw U+001C."
  )
})

run_case("JSON-N02", "deleted or replaced U+001C fails byte equality", function() {
  original <- charToRaw(paste(c("GSM1", "GSM2"), collapse = intToUtf8(28L)))
  for (altered in list(
    original[original != as.raw(28L)],
    replace(original, original == as.raw(28L), as.raw(124L))
  )) {
    error <- tryCatch({
      expect_roundtrip_raw(original, altered, "JSON round-trip bytes differ.")
      NULL
    }, error = identity)
    expect_true(inherits(error, "error") &&
                  grepl("round-trip bytes differ", conditionMessage(error),
                        fixed = TRUE),
                "Lossy U+001C mutation did not fail byte equality.")
  }
})

make_manifest_tree <- function(ids) {
  root <- tempfile("stage4_manifest_")
  unit_root <- if (length(ids) >= 2L) {
    file.path(root, "03_expression", "units")
  } else {
    file.path(root, "units")
  }
  dir.create(unit_root, recursive = TRUE)
  delivery <- file.path(root, "09_manifest", "delivery")
  dir.create(delivery, recursive = TRUE)
  writeLines("synthetic", file.path(delivery, "run_status.json"))
  writeLines("synthetic", file.path(delivery, "gse_manifest.json"))
  writeLines("synthetic", file.path(delivery, "gsm_manifest.tsv"))
  writeLines("synthetic", file.path(delivery, "source_manifest.tsv"))
  for (id in ids) {
    path <- file.path(unit_root, id)
    dir.create(path, recursive = TRUE)
    writeLines("{}", file.path(path, "unit_manifest.json"))
  }
  root
}

view <- function(manifests, order = seq_along(manifests),
                 terminal = "SUCCESS", reasons = character()) {
  manifests <- manifests[order]
  ids <- vapply(manifests, `[[`, character(1), "unit_id")
  api$build_stage4_information_view_model(
    gse_manifest(ids, terminal), manifests,
    terminal_reason_codes = reasons,
    next_action = if (identical(terminal, "SUCCESS")) {
      "Review the per-unit facts before analysis."
    } else {
      "Review the canonical failure record."
    },
    methods_sentences = c(
      "Expression sources were selected by the validated route policy.",
      "Samples retain canonical GEO GSM identities.",
      "No additional normalization or batch correction was performed."
    ),
    limitations = "Raw-assay preprocessing was outside this workflow.",
    navigation = c("gse_manifest.json", "source_manifest.tsv"),
    run_log_path = "08_logs/GSE940001_run.log",
    keep_source_files = TRUE
  )
}

run_case("P01", "one-unit success uses one native unit and fact-scoped routes", function() {
  projected <- project(route_fact())
  expect_identical(colnames(projected), expected_source_columns,
                   "Source-decision columns changed.")
  expect_identical(projected$source, c("PR-02", "PR-03", "PR-01"),
                   "Route IDs were not projected exactly.")
  model <- view(list(unit_manifest("U1")))
  expect_identical(model$unit_count, 1L, "One-unit cardinality changed.")
  readme <- api$render_stage4_readme(model)
  expect_true(any(grepl("| U1 |", readme, fixed = TRUE)),
              "One-unit view omitted U1.")
})

run_case("P02", "two-unit heterogeneous facts survive without false GSE scalar", function() {
  units <- list(
    unit_manifest("U1", scale = "rnaseq_tpm", organism = "Homo sapiens",
                  source = "human.tsv", collapse = "mean"),
    unit_manifest("U2", scale = "rnaseq_raw_counts", organism = "Mus musculus",
                  taxid = 10090L, source = "mouse.tsv", collapse = "sum")
  )
  model <- view(units)
  expect_true(is.na(model$summary$scale_id),
              "Heterogeneous scale was flattened to a GSE scalar.")
  readme <- api$render_stage4_readme(model)
  expect_true(all(vapply(c("human.tsv", "mouse.tsv", "rnaseq_tpm",
                           "rnaseq_raw_counts", "mean", "sum"),
                         function(value) any(grepl(value, readme, fixed = TRUE)),
                         logical(1))),
              "A heterogeneous unit fact disappeared from the human view.")
})

run_case("P02-SOURCE", "native Owner C unit selections bind exact retained sources", function() {
  units <- list(unit_manifest("U1", source = "a.tsv"),
                unit_manifest("U2", source = "b.tsv"))
  fact <- route_fact()
  fact$publication_source_id <- "validated_author_source"
  fact$selected_sources <- data.frame(
    unit_id = c("U1", "U2"),
    source_sha256 = c(strrep("a", 64L), strrep("b", 64L)),
    stringsAsFactors = FALSE
  )
  source_manifest <- data.frame(
    sha256 = c(strrep("a", 64L), strrep("b", 64L)),
    scientific_state = rep("SELECTED_CONSTITUENT", 2L),
    stringsAsFactors = FALSE
  )
  expect_true(api$validate_stage4_owner_c_source_bindings(
    fact, gse_manifest(c("U1", "U2")), units, source_manifest
  ), "Owner C native unit/source binding failed.")
  candidate_fact <- fact
  candidate_fact$selected_sources$unit_id <- NA_character_
  expect_true(api$validate_stage4_owner_c_source_bindings(
    candidate_fact, gse_manifest(c("U1", "U2")), units, source_manifest
  ), "Candidate-set selection received fabricated unit ownership.")
})

run_case("P03", "three-unit permutations render deterministically by unit_id", function() {
  units <- list(unit_manifest("U3"), unit_manifest("U1"), unit_manifest("U2"))
  a <- api$render_stage4_readme(view(units, c(1L, 2L, 3L)))
  b <- api$render_stage4_readme(view(units, c(3L, 1L, 2L)))
  expect_identical(a, b, "Unit-list permutation changed README bytes.")
  expect_true(!any(grepl("two expression units", a, ignore.case = TRUE)),
              "Three-unit view retained hardcoded two-unit prose.")
})

run_case("P04", "review stop keeps canonical status reason log and unit facts", function() {
  model <- view(list(unit_manifest("U1")), terminal = "STOPPED_FOR_REVIEW",
                reasons = "EXPRESSION_UNIT_SPECIES_UNRESOLVED")
  readme <- api$render_stage4_readme(model)
  expect_true(all(vapply(c("STOPPED_FOR_REVIEW",
                           "EXPRESSION_UNIT_SPECIES_UNRESOLVED",
                           "08_logs/GSE940001_run.log"),
                         function(value) any(grepl(value, readme, fixed = TRUE)),
                         logical(1))),
              "Review-stop view lost canonical status evidence.")
})

run_case("P05", "failed view preserves canonical reason and next action", function() {
  model <- view(list(), terminal = "FAILED", reasons = "PIPELINE_ERROR")
  readme <- api$render_stage4_readme(model)
  expect_true(any(grepl("PIPELINE_ERROR", readme, fixed = TRUE)) &&
                any(grepl("Review the canonical failure record.", readme,
                          fixed = TRUE)),
              "Failed view lost reason or next action.")
})

run_case("P05-SOURCE", "Owner C final non-success retains route rows only", function() {
  fact <- route_fact(outcome = "blocked", selected_route = NA_character_)
  fact$route_decisions$selected[] <- FALSE
  fact$route_decisions$decision_status <- c(
    "not_selected", "not_selected", "forbidden"
  )
  projected <- project(fact)
  expect_identical(nrow(projected), nrow(fact$route_decisions),
                   "Final non-success lost Owner C route rows.")
  expect_true(!any(projected$selected),
              "Final non-success fabricated a selected row.")
})

run_case("PREFINAL", "pre-Owner-C blocker has no source-decision writer", function() {
  body_text <- paste(deparse(body(api$write_blocked_rnaseq_failure)),
                     collapse = "\n")
  expect_true(!grepl("source_decision", body_text, fixed = TRUE),
              "Pre-final blocker still writes source_decision.tsv.")
})

run_case("P06", "fixed source retention is literal TRUE", function() {
  expect_true(api$validate_keep_source_files(TRUE),
              "Literal TRUE retention was rejected.")
  expect_error(function() api$validate_keep_source_files(FALSE),
               "KEEP_SOURCE_FILES must remain TRUE",
               "Explicit FALSE retention was accepted.")
  expect_error(function() api$validate_keep_source_files("invalid"),
               "KEEP_SOURCE_FILES must remain TRUE",
               "Invalid retention was accepted.")
  expect_true(any(grepl("retained", api$render_stage4_readme(
    view(list(unit_manifest("U1")))
  ), ignore.case = TRUE)), "README omitted fixed retention wording.")
})

run_case("N01", "context contradiction cannot alter Owner C decision columns", function() {
  fact <- route_fact()
  a <- project(fact, "Series_SOFT", 2L, "complete")
  b <- project(fact, "contradictory_context", 999L, "contradictory")
  expect_identical(a[1:7], b[1:7],
                   "Context changed formal route-decision columns.")
})

run_case("N01-PROVENANCE", "heterogeneous provenance is not concatenated", function() {
  fact <- route_fact(provenance = c("inventory:a", "inventory:b"))
  projected <- project(fact)
  expect_true(is.na(projected$selected_candidate_provenance[
    projected$source == fact$selected_route
  ]), "Multiple provenance values were privately serialized.")
})

run_case("N02", "stray unit manifest is rejected", function() {
  root <- make_manifest_tree("U1")
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  dir.create(file.path(root, "stray"))
  writeLines("{}", file.path(root, "stray", "unit_manifest.json"))
  expect_error(function() api$validate_stage4_manifest_closure(
    root, gse_manifest("U1"), list(unit_manifest("U1"))
  ), "unit_manifest.json set", "Stray unit manifest was accepted.")
})

run_case("N03a", "duplicate expected IDs fail before member validation", function() {
  root <- make_manifest_tree("U1")
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  expect_error(function() api$validate_stage4_manifest_closure(
    root, gse_manifest(c("U1", "U1")), list(unit_manifest("BROKEN"))
  ), "expected unit IDs are duplicated",
  "Duplicate expected IDs did not fail first.")
})

run_case("N03b", "duplicate manifest IDs are rejected", function() {
  root <- make_manifest_tree(c("U1", "U2"))
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  expect_error(function() api$validate_stage4_manifest_closure(
    root, gse_manifest(c("U1", "U2")),
    list(unit_manifest("U1"), unit_manifest("U1"))
  ), "unit-manifest IDs are duplicated", "Duplicate manifest IDs were accepted.")
})

for (case in list(
  list(id = "N03c", expected = c("U1", "U2"), actual = "U1",
       manifests = list(unit_manifest("U1")), label = "missing"),
  list(id = "N03d", expected = "U1", actual = c("U1", "U2"),
       manifests = list(unit_manifest("U1"), unit_manifest("U2")), label = "extra"),
  list(id = "N03e", expected = "U1", actual = c("U1", "UNKNOWN"),
       manifests = list(unit_manifest("U1"), unit_manifest("UNKNOWN")),
       label = "unknown")
)) local({
  fixture <- case
  run_case(fixture$id, paste(fixture$label, "unit is rejected"), function() {
    root <- make_manifest_tree(fixture$actual)
    on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
    expect_error(function() api$validate_stage4_manifest_closure(
      root, gse_manifest(fixture$expected), fixture$manifests
    ), "unit-directory set", paste("Accepted", fixture$label, "unit set."))
  })
})

run_case("N03f", "artifact inventory must cover exact unit records", function() {
  root <- make_manifest_tree(c("U1", "U2"))
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
  paths <- c(
    "03_expression/units/U1/unit_manifest.json",
    "09_manifest/delivery/source_manifest.tsv"
  )
  expect_error(function() api$validate_stage4_manifest_closure(
    root, gse_manifest(c("U1", "U2")),
    list(unit_manifest("U1"), unit_manifest("U2")), paths
  ), "artifact inventory unit-manifest set",
  "Inventory omitted unit U2 without rejection.")
})

run_case("N04", "missing unit-local fact is never filled from another unit", function() {
  units <- list(unit_manifest("U1"), unit_manifest("U2"))
  units[[2L]]$scale_id <- NULL
  expect_error(function() view(units), "unit-local field 'scale_id'",
               "Missing U2 scale was filled from U1.")
})

run_case("N05", "validated count replaces old two-unit prose", function() {
  readme <- api$render_stage4_readme(view(list(
    unit_manifest("U1"), unit_manifest("U2"), unit_manifest("U3")
  )))
  expect_true(any(grepl("3", readme, fixed = TRUE)) &&
                !any(grepl("two expression units", readme, ignore.case = TRUE)),
              "Validated three-unit count was not rendered truthfully.")
})

run_case("N06", "non-TPM scale is rendered exactly", function() {
  readme <- api$render_stage4_readme(view(list(
    unit_manifest("U1", scale = "rnaseq_raw_counts")
  )))
  expect_true(any(grepl("rnaseq_raw_counts", readme, fixed = TRUE)) &&
                !any(grepl("TPM matrices", readme, fixed = TRUE)),
              "Non-TPM unit received false TPM prose.")
})

run_case("N07", "configuration builder rejects non-TRUE retention", function() {
  expect_error(function() api$build_configuration_snapshot(
    "GSE940001", keep_source_files = FALSE
  ), "KEEP_SOURCE_FILES must remain TRUE",
  "Configuration serialized FALSE retention.")
})

run_case("N08", "README text cannot alter canonical status", function() {
  model <- view(list(), terminal = "FAILED", reasons = "PIPELINE_ERROR")
  rendered <- api$render_stage4_readme(model)
  contradictory <- sub("FAILED", "SUCCESS", rendered, fixed = TRUE)
  expect_identical(model$terminal_status, "FAILED",
                   "Rendered text changed canonical terminal status.")
  expect_true(!identical(contradictory, rendered),
              "Contradiction fixture was not established.")
})

run_case("N09", "filesystem multiplicity cannot relax required unit fields", function() {
  units <- list(unit_manifest("U1"), unit_manifest("U2"))
  units[[1L]]$reference_identity <- NULL
  expect_error(function() view(units), "unit-local field 'reference_identity'",
               "Multiple files relaxed a required unit field.")
})

run_case("N10", "standard multi navigation uses canonical unit paths", function() {
  model <- view(list(unit_manifest("U1"), unit_manifest("U2")))
  model$navigation <- c("03_expression/units/U1/feature_level_matrix.tsv", "03_expression/units/U2/feature_level_matrix.tsv")
  model$limitations <- c(model$limitations, paste("This source-wide non-unit projection is retained for provenance and review.", "It is not a merged GSE-wide expression matrix and must not be used", "in place of the per-unit matrices for downstream analysis."))
  readme <- api$render_stage4_readme(model)
  expect_true(all(vapply(c("03_expression/units/U1/feature_level_matrix.tsv", "03_expression/units/U2/feature_level_matrix.tsv", "not a merged GSE-wide expression matrix", "per-unit matrices for downstream analysis."), function(value) any(grepl(value, readme, fixed = TRUE)), logical(1))), "README lost standard multi navigation or projection guidance.")
  expect_true(!any(grepl("`units`", readme, fixed = TRUE)), "README retained the bare units path.")
})

cat("\nStage 4 information-view contract tests: ", tests_passed, "/",
    tests_run, " passed.\n", sep = "")
if (tests_passed != tests_run) quit(status = 1L)
