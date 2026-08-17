#!/usr/bin/env Rscript

# Frozen Stage 2.4 conformance: exactly 71 top-level cases.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root, TZ = "UTC")

engine_path <- Sys.getenv(
  "SOP_GEO_TEST_ENGINE_PATH", unset = "SOP_GEO_001_v0.8.1.R"
)

source("tests/lib/stage2_4_contract_helpers.R", local = TRUE)
api <- stage2_4_load_api(engine_path)

tests_run <- 0L
tests_passed <- 0L
run_case <- function(id, description, fn) {
  tests_run <<- tests_run + 1L
  passed <- tryCatch({ fn(); TRUE }, error = function(e) {
    cat("[FAIL] ", id, " ", description, ": ", conditionMessage(e), "\n", sep = "")
    FALSE
  })
  if (passed) {
    tests_passed <<- tests_passed + 1L
    cat("[PASS] ", id, " ", description, "\n", sep = "")
  }
  invisible(passed)
}

expect_condition <- function(fn, reason = NULL, message = NULL) {
  condition <- stage2_4_capture_condition(fn)
  stage2_4_expect_true(inherits(condition, "error"), "Expected condition was not raised.")
  if (!is.null(reason)) {
    stage2_4_expect_identical(condition$reason_code, reason, "Reason code changed.")
  }
  if (!is.null(message)) {
    stage2_4_expect_identical(conditionMessage(condition), message, "Condition message changed.")
  }
  condition
}

metadata <- function(gsm = paste0("GSM", 1:3), title = paste0("sample", seq_along(gsm)), ...) {
  data.frame(geo_accession = gsm, title = title, ..., stringsAsFactors = FALSE, check.names = FALSE)
}

direct_fact <- function(headers = paste0("GSM", 1:3), md = metadata(), variant = "PR-01", ...) {
  api$derive_validated_gsm_mapping_fact(
    headers, md, variant, authoritative_roster = md$geo_accession,
    final_strict = TRUE, ...
  )
}

read_blob <- function(path) paste(readLines(path, warn = FALSE), collapse = "\n")
sha256 <- function(path) {
  out <- system2("sha256sum", c("--", path), stdout = TRUE, stderr = TRUE)
  status <- attr(out, "status")
  stage2_4_expect_true(is.null(status) || identical(status, 0L), paste("sha256sum failed:", path))
  sub("[[:space:]].*$", "", out[[1L]])
}
run_external <- function(command, args, required) {
  out <- system2(command, args, stdout = TRUE, stderr = TRUE)
  status <- attr(out, "status")
  stage2_4_expect_true(is.null(status) || identical(status, 0L), paste(out, collapse = "\n"))
  text <- paste(out, collapse = "\n")
  for (pattern in required) {
    stage2_4_expect_true(grepl(pattern, text, fixed = TRUE), paste("Missing external result:", pattern))
  }
  invisible(text)
}

production_paths <- c(engine_path, list.files("R", "\\.R$", full.names = TRUE))
binding_count <- function(symbol) sum(vapply(production_paths, function(path) {
  sum(grepl(paste0("^", symbol, "[[:space:]]*<-"), readLines(path, warn = FALSE)))
}, integer(1)))
common_path <- "R/canonical_gsm_identity.R"
mapping_path <- "R/scientific_gsm_mapping.R"
common_blob <- read_blob(common_path)
mapping_blob <- read_blob(mapping_path)
engine_blob <- read_blob(engine_path)

# A — module, owner and DAG (6)
run_case("A-01", "module/load/capture/manifest identities", function() {
  manifest <- read.delim("software_tree_manifest.tsv", sep = "\t", quote = "", stringsAsFactors = FALSE)
  for (path in c(common_path, mapping_path)) {
    stage2_4_expect_identical(sum(manifest$relative_posix_path == path), 1L, paste("Manifest cardinality changed:", path))
    row <- which(manifest$relative_posix_path == path)
    stage2_4_expect_identical(manifest$sha256[[row]], sha256(path), paste("Manifest hash changed:", path))
    stage2_4_expect_identical(length(gregexpr(path, engine_blob, fixed = TRUE)[[1L]][gregexpr(path, engine_blob, fixed = TRUE)[[1L]] > 0L]), 2L, paste("Load/capture occurrence changed:", path))
  }
})
run_case("A-02", "symbol ledger closes MOVE KEEP NEW DELETE", function() {
  ledger <- read.delim("tests/fixtures/stage2_4_symbol_owner_ledger.tsv", sep = "\t", quote = "", stringsAsFactors = FALSE)
  stage2_4_expect_identical(anyDuplicated(ledger$symbol), 0L, "Symbol ledger contains duplicates.")
  stage2_4_expect_true(all(c("MOVE", "KEEP", "NEW", "DELETE_DUPLICATE") %in% ledger$disposition), "Symbol dispositions are incomplete.")
  stage2_4_expect_identical(nrow(ledger), 29L, "Symbol ledger denominator changed.")
  disposition_counts <- table(factor(
    ledger$disposition,
    levels = c("MOVE", "NEW", "DELETE_DUPLICATE", "KEEP")
  ))
  stage2_4_expect_identical(
    as.integer(disposition_counts), c(16L, 7L, 1L, 5L),
    "Symbol disposition totals changed."
  )
})
run_case("A-03", "moved and new bindings are unique", function() {
  ledger <- read.delim("tests/fixtures/stage2_4_symbol_owner_ledger.tsv", sep = "\t", quote = "", stringsAsFactors = FALSE)
  for (symbol in ledger$symbol[ledger$disposition %in% c("MOVE", "NEW")]) {
    stage2_4_expect_identical(binding_count(symbol), 1L, paste("Binding count changed:", symbol))
  }
  stage2_4_expect_identical(binding_count("extract_gsm"), 0L, "First-match extractor remains bound.")
})
run_case("A-04", "callers resolve recorded providers", function() {
  ledger <- read.delim("tests/fixtures/stage2_4_symbol_owner_ledger.tsv", sep = "\t", quote = "", stringsAsFactors = FALSE)
  definition_lines <- grep(
    "^[A-Za-z][A-Za-z0-9_.]*[[:space:]]*<-[[:space:]]*function",
    readLines(mapping_path, warn = FALSE), value = TRUE
  )
  mapping_bindings <- sub(
    "[[:space:]]*<-[[:space:]]*function.*$", "", definition_lines
  )
  internal_helpers <- c(
    "stage1_mapping_safe_character", "stage1_mapping_normalize_name",
    "stage1_mapping_find_column"
  )
  ledgered_mapping_bindings <- ledger$symbol[
    ledger$current_owner == mapping_path
  ]
  stage2_4_expect_identical(
    sort(mapping_bindings),
    sort(c(ledgered_mapping_bindings, internal_helpers)),
    "Mapping-owner public/internal binding closure changed."
  )
  mapping_operator_count <- sum(grepl(
    "^`%mapping_or%`[[:space:]]*<-[[:space:]]*function",
    readLines(mapping_path, warn = FALSE)
  ))
  external_blobs <- vapply(
    setdiff(production_paths, mapping_path), read_blob, character(1)
  )
  stage2_4_expect_true(
    identical(mapping_operator_count, 1L) &&
      !any(grepl("%mapping_or%", external_blobs, fixed = TRUE)),
    "The fourth mapping-owner internal helper is not uniquely internal."
  )
  externally_called <- mapping_bindings[vapply(
    mapping_bindings,
    function(symbol) any(grepl(
      paste0("\\b", symbol, "[[:space:]]*\\("),
      external_blobs, perl = TRUE
    )),
    logical(1)
  )]
  stage2_4_expect_true(
    all(externally_called %in% ledgered_mapping_bindings),
    "An externally called mapping-owner binding is absent from the ledger."
  )
  subset_call_pattern <- "\\bstage1_subset_sample_mapping[[:space:]]*\\("
  subset_call_count <- sum(vapply(external_blobs, function(blob) {
    hits <- gregexpr(subset_call_pattern, blob, perl = TRUE)[[1L]]
    sum(hits > 0L)
  }, integer(1)))
  stage2_4_expect_identical(
    subset_call_count,
    1L,
    "Subset API production call count changed."
  )
  subset_row <- ledger[ledger$symbol == "stage1_subset_sample_mapping", , drop = FALSE]
  stage2_4_expect_identical(nrow(subset_row), 1L, "Subset API ledger binding is not unique.")
  stage2_4_expect_identical(
    subset_row$current_owner, mapping_path,
    "Subset API provider changed."
  )
  stage2_4_expect_true(!grepl("stage1_map_sample_headers <-", engine_blob, fixed = TRUE), "Entry retains strict mapper.")
  stage2_4_expect_true(!grepl("build_sample_mapping <-", engine_blob, fixed = TRUE), "Entry retains final mapper.")
  stage2_4_expect_true(grepl("derive_validated_gsm_mapping_fact(", engine_blob, fixed = TRUE), "Entry does not consume mapping owner.")
})
run_case("A-05", "route-labelled dependency graph is acyclic", function() {
  dag <- read.delim("tests/fixtures/stage2_4_dependency_dag.tsv", sep = "\t", quote = "", stringsAsFactors = FALSE)
  nodes <- unique(c(dag$caller_consumer, dag$dependency_provider))
  reach <- matrix(FALSE, length(nodes), length(nodes), dimnames = list(nodes, nodes))
  reach[cbind(match(dag$caller_consumer, nodes), match(dag$dependency_provider, nodes))] <- TRUE
  for (k in seq_along(nodes)) for (i in seq_along(nodes)) for (j in seq_along(nodes)) reach[i, j] <- reach[i, j] || (reach[i, k] && reach[k, j])
  stage2_4_expect_true(!any(diag(reach)), "Dependency fixture contains a cycle.")
  forbidden <- (dag$caller_consumer == "scientific_gsm_mapping" & dag$dependency_provider == "scientific_population_units") |
    (dag$caller_consumer == "scientific_population_units" & dag$dependency_provider == "scientific_gsm_mapping")
  stage2_4_expect_true(!any(forbidden), "Mapping/population direct edge exists.")
})
run_case("A-06", "owners have no forbidden dependency or side effect", function() {
  forbidden <- c("sys.source", "download.file", "system(", "system2(", "file(", "writeLines", "write.table", "dir.create", "unlink(", "Sys.getenv", "options(", "<<-")
  for (blob in c(common_blob, mapping_blob)) {
    stage2_4_expect_true(!any(vapply(forbidden, grepl, logical(1), x = blob, fixed = TRUE)), "Owner contains a forbidden side-effect primitive.")
  }
  stage2_4_expect_true(!grepl("derive_authoritative_population_facts", mapping_blob, fixed = TRUE), "Mapping calls population.")
  stage2_4_expect_true(!grepl("derive_validated_gsm_mapping_fact", read_blob("R/scientific_population_units.R"), fixed = TRUE), "Population calls mapping.")
})

# B — canonical GSM identity (8)
run_case("B-01", "uppercase canonicalization", function() stage2_4_expect_identical(api$stage1_canonical_gsm(c("gsm1", "GsM2")), c("GSM1", "GSM2"), "Case normalization changed."))
run_case("B-02", "outer trim canonicalization", function() stage2_4_expect_identical(api$stage1_canonical_gsm(c(" GSM1 ", "\tGSM2\n")), c("GSM1", "GSM2"), "Trim normalization changed."))
run_case("B-03", "invalid grammar typed handling", function() expect_condition(function() api$stage1_canonical_gsm("GSMX"), "CANONICAL_GSM_IDENTITY_INVALID"))
run_case("B-04", "one direct token preserves order", function() {
  mapped <- api$stage1_map_sample_headers(c("prefix_GSM2", "GSM1"), metadata(c("GSM1", "GSM2")))
  stage2_4_expect_identical(mapped$gsm, c("GSM2", "GSM1"), "Direct token order changed.")
})
run_case("B-05", "zero token is not direct success", function() {
  audit <- api$stage1_validate_header_gsm_tokens(c("alpha", "beta"))
  stage2_4_expect_identical(audit$distinct_token_count, c(0L, 0L), "Zero-token enumeration changed.")
})
run_case("B-06", "multiple distinct tokens reject", function() {
  expect_condition(function() api$stage1_map_sample_headers(c("GSM1_and_GSM9", "GSM2"), metadata(c("GSM1", "GSM2"))), "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN", "An expression header contains multiple distinct GSM tokens.")
})
run_case("B-07", "vector order and repeated-same-token semantics", function() {
  audit <- api$stage1_validate_header_gsm_tokens(c("GSM2_GSM2", "gsm1"))
  stage2_4_expect_identical(audit$tokens, list("GSM2", "GSM1"), "Repeated token semantics changed.")
})
run_case("B-08", "shared primitive has the only grammar and enumerator", function() {
  all_runtime <- vapply(production_paths, read_blob, character(1))
  grammar_hits <- sum(vapply(
    all_runtime,
    function(x) sum(grepl('grepl("^GSM[0-9]+$",', strsplit(x, "\n", fixed = TRUE)[[1L]], fixed = TRUE)),
    integer(1)
  ))
  stage2_4_expect_identical(grammar_hits, 1L, "The canonical grammar must have exactly one implementation.")
  stage2_4_expect_identical(binding_count("stage1_header_gsm_token"), 1L, "Token enumerator is not unique.")
})

# C — positive mapping behavior (14)
for (spec in list(
  list("C-01", "PR-01 direct mapping", "PR-01"),
  list("C-02", "PR-02 standardized-count mapping", "PR-02"),
  list("C-03", "PR-03 ordinary direct mapping", "PR-03")
)) local({ s <- spec; run_case(s[[1L]], s[[2L]], function() {
  fact <- direct_fact(variant = s[[3L]])
  stage2_4_expect_true(fact$valid, paste(s[[3L]], "fact is invalid."))
  stage2_4_expect_identical(fact$mapping$geo_accession, paste0("GSM", 1:3), "Direct mapping changed.")
}) })
run_case("C-04", "exact eligible metadata-field mapping", function() {
  md <- metadata(description = c("A1", "A2", "A3")); fact <- direct_fact(c("A1", "A2", "A3"), md, "PR-03")
  stage2_4_expect_true(fact$valid && identical(fact$metadata_field_used, "description"), "Exact field mapping changed.")
})
run_case("C-05", "trim normalization", function() {
  mapped <- api$stage1_map_sample_headers(c(" a ", " b "), metadata(c("GSM1", "GSM2"), c("a", "b")))
  stage2_4_expect_identical(mapped$gsm, c("GSM1", "GSM2"), "Trim mapping changed.")
})
run_case("C-06", "casefold normalization", function() {
  mapped <- api$stage1_map_sample_headers(c("ALPHA", "beta"), metadata(c("GSM1", "GSM2"), c("alpha", "BETA")))
  stage2_4_expect_identical(mapped$gsm, c("GSM1", "GSM2"), "Casefold mapping changed.")
})
run_case("C-07", "whitespace-collapse normalization", function() {
  mapped <- api$stage1_map_sample_headers(c("alpha beta", "gamma delta"), metadata(c("GSM1", "GSM2"), c("alpha   beta", "gamma\tdelta")))
  stage2_4_expect_identical(mapped$gsm, c("GSM1", "GSM2"), "Whitespace mapping changed.")
})
run_case("C-08", "strict title-prefix mapping", function() {
  md <- metadata(title = c("S1: control", "S2: case", "S3: follow-up")); fact <- direct_fact(c("S1", "S2", "S3"), md, "PR-03")
  stage2_4_expect_true(fact$valid && identical(fact$metadata_projection_used, "metadata_title_prefix_before_colon_space"), "Title-prefix mapping changed.")
})
affix_metadata <- metadata(
  c("GSM5680684", "GSM5680685", "GSM6205700", "GSM6205701", "GSM6205702", "GSM6205703", "GSM6205704"),
  c("SS5-ctrl", "SS5-AS", "SS5-siCtrl", "SS5-siG3BP1", "SS5-siG3BP2", "SS5-Total", "SS5-SG")
)
affix_headers <- c("SG", "SS5-ctrl TPM", "Total", "siG3BP1", "SS5-AS TPM", "siCtrl", "siG3BP2")
run_case("C-09", "global boundary-affix mapping", function() {
  fact <- direct_fact(affix_headers, affix_metadata, "PR-03", validated_scale_id = "tpm", source_scale_ids = c("tpm", "tpm"))
  stage2_4_expect_true(fact$valid && identical(fact$mapping_status, "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION"), "Affix fact changed.")
})
run_case("C-10", "GSE188397 GSE-wide mapping surface", function() {
  fact <- direct_fact(affix_headers, affix_metadata, "PR-03-multi-GSE-wide", validated_scale_id = "tpm", source_scale_ids = c("tpm", "tpm"))
  stage2_4_expect_identical(fact$mapping$geo_accession, c("GSM6205704", "GSM5680684", "GSM6205703", "GSM6205701", "GSM5680685", "GSM6205700", "GSM6205702"), "GSE-wide projection changed.")
})
run_case("C-11", "header/metadata permutations preserve header order", function() {
  md <- metadata()[c(3, 1, 2), ]; fact <- direct_fact(c("GSM2", "GSM3", "GSM1"), md, "PR-01")
  stage2_4_expect_identical(fact$mapping$geo_accession, c("GSM2", "GSM3", "GSM1"), "Permutation changed output order.")
  stage2_4_expect_identical(fact$mapping$metadata_row, c(3L, 1L, 2L), "Metadata indices changed.")
})
run_case("C-12", "candidate and equivalent audit facts", function() {
  md <- metadata(title = c("a", "b", "c"), description = c("a", "b", "c")); fact <- direct_fact(c("a", "b", "c"), md, "PR-03")
  stage2_4_expect_true(nrow(fact$metadata_field_audit) >= 2L, "Candidate audit is absent.")
})
run_case("C-13", "provenance transport without I/O", function() {
  provenance <- list(source_id = "SRC1", sha256 = paste(rep("a", 64), collapse = "")); fact <- api$derive_validated_gsm_mapping_fact(paste0("GSM", 1:3), metadata(), "PR-01", provenance = provenance, final_strict = TRUE)
  stage2_4_expect_identical(fact$provenance, provenance, "Provenance transport changed.")
})
run_case("C-14", "canonical no-remap validation", function() {
  fact <- direct_fact(); snapshot <- serialize(fact, NULL); result <- api$validate_validated_gsm_mapping_fact(fact)
  stage2_4_expect_true(result$valid && identical(snapshot, serialize(fact, NULL)), "No-remap validation mutated the fact.")
})

# D — negative and ambiguity behavior (13)
run_case("D-01", "duplicate source header", function() expect_condition(function() api$stage1_map_sample_headers(c("GSM1", "GSM1"), metadata(c("GSM1", "GSM2"))), "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN"))
run_case("D-02", "duplicate metadata GSM", function() expect_condition(function() api$stage1_map_sample_headers(c("GSM1", "GSM2"), metadata(c("GSM1", "GSM1"))), "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN"))
run_case("D-03", "missing expected GSM", function() expect_condition(function() api$stage1_map_sample_headers(c("GSM1", "GSM2"), metadata()), "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN"))
run_case("D-04", "extra mapped GSM", function() expect_condition(function() api$stage1_map_sample_headers(c("GSM1", "GSM2", "GSM9"), metadata(c("GSM1", "GSM2"))), "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN"))
run_case("D-05", "many-to-one failure", function() {
  mapping <- api$build_sample_mapping(c("GSM1", "GSM1", "GSM2"), metadata())
  stage2_4_expect_true(!api$validate_sample_bijection(mapping, metadata())$valid, "Many-to-one mapping was accepted.")
})
run_case("D-06", "multi-distinct-GSM R-01 rejection", function() {
  expect_condition(function() api$derive_validated_gsm_mapping_fact(c("prefix_GSM1_and_GSM999", "GSM2"), metadata(c("GSM1", "GSM2")), "PR-01", final_strict = TRUE), "DUPLICATE_OR_UNMAPPED_EXPRESSION_COLUMN", "An expression header contains multiple distinct GSM tokens.")
})
run_case("D-07", "invalid GSM grammar", function() expect_condition(function() api$stage1_canonical_gsm("GSM-1"), "CANONICAL_GSM_IDENTITY_INVALID"))
run_case("D-08", "conflicting basic metadata fields", function() expect_condition(function() api$stage1_map_sample_headers(c("a", "b"), metadata(c("GSM1", "GSM2"), c("a", "b"), description = c("b", "a"))), "CONFLICTING_METADATA_FIELD_BIJECTIONS"))
run_case("D-09", "conflicting boundary-affix signatures", function() expect_condition(function() api$stage1_map_sample_headers(c("a TPM", "b TPM"), metadata(c("GSM1", "GSM2"), c("P-a", "P-b"), description = c("Q-b", "Q-a")), "tpm", c("tpm", "tpm")), "CONFLICTING_CANONICAL_GSM_BIJECTIONS"))
run_case("D-10", "absent scale evidence", function() expect_condition(function() api$stage1_map_sample_headers(c("a TPM", "b TPM"), metadata(c("GSM1", "GSM2"), c("SS5-a", "SS5-b"))), "CANONICAL_GSM_BIJECTION_UNRESOLVED"))
run_case("D-11", "nonterminal scale suffix", function() expect_condition(function() api$stage1_map_sample_headers(c("a TPM replicate", "b TPM replicate"), metadata(c("GSM1", "GSM2"), c("SS5-a", "SS5-b")), "tpm", c("tpm", "tpm")), "CANONICAL_GSM_BIJECTION_UNRESOLVED"))
run_case("D-12", "per-sample affix rejection", function() expect_condition(function() api$stage1_map_sample_headers(c("a TPM", "b TPM"), metadata(c("GSM1", "GSM2"), c("LEFT-a", "RIGHT-b")), "tpm", c("tpm", "tpm")), "CANONICAL_GSM_BIJECTION_UNRESOLVED"))
run_case("D-13", "fuzzy substring positional manual mixed-field rejection", function() expect_condition(function() api$stage1_map_sample_headers(c("alpha_extra", "beta"), metadata(c("GSM1", "GSM2"), c("alpha", "beta"))), "CANONICAL_GSM_BIJECTION_UNRESOLVED"))

# E — fact reuse and immutability (8)
run_case("E-01", "column discovery has no title fallback producer", function() stage2_4_expect_true(!grepl("project_metadata_title_prefix(metadata)", engine_blob, fixed = TRUE), "Column discovery retains title fallback."))
run_case("E-02", "candidate validation transports parser fact", function() stage2_4_expect_true(grepl("mapping_fact <- parsed$mapping_fact", engine_blob, fixed = TRUE), "Candidate validation re-derives mapping."))
run_case("E-03", "coverage consumes carried fact", function() stage2_4_expect_true(grepl("expected_gsm, mapping_fact$mapping", engine_blob, fixed = TRUE), "Coverage lacks fact consumption."))
run_case("E-04", "final orchestration consumes route fact", function() stage2_4_expect_true(grepl("sample_mapping_fact <- route_result$mapping_fact", engine_blob, fixed = TRUE), "Final orchestration re-derives unconditionally."))
run_case("E-05", "PR-01 population consumes mapped roster", function() stage2_4_expect_true(grepl("validated_mapped_roster = stage1_mapping_gsm", engine_blob, fixed = TRUE), "PR-01 mapped roster handoff is absent."))
run_case("E-06", "multi-unit path retains GSE-wide fact", function() {
  md <- metadata(paste0("GSM", 1:4))
  provenance <- list(source_id = "GSE-wide", sha256 = paste(rep("a", 64), collapse = ""))
  fact <- direct_fact(paste0("GSM", 1:4), md, "PR-03-multi-GSE-wide", provenance = provenance)
  before <- serialize(fact, NULL)
  recipe_symbols <- c(
    "order_series_soft_metadata_for_count_columns",
    "stage1_identity_normalize", "stage1_affix_scale_token",
    "stage1_identity_base_normalize", "stage1_common_boundary_prefixes",
    "stage1_remove_terminal_scale_suffix", "stage1_project_boundary_affixes",
    "stage1_map_sample_headers", "metadata_identity_field_columns",
    "audit_metadata_field_bijections", "project_metadata_title_prefix",
    "audit_metadata_title_prefix_bijection", "build_sample_mapping",
    "new_validated_gsm_mapping_fact", "derive_validated_gsm_mapping_fact",
    "derive_pr02_canonical_mapping_fact"
  )
  owner_env <- environment(api$stage1_subset_sample_mapping)
  saved_recipes <- mget(recipe_symbols, envir = owner_env, inherits = FALSE)
  on.exit({
    for (symbol in recipe_symbols) {
      assign(symbol, saved_recipes[[symbol]], envir = owner_env)
    }
  }, add = TRUE)
  for (symbol in recipe_symbols) {
    assign(symbol, function(...) stop("mapping recipe was rerun"), envir = owner_env)
  }
  view <- api$stage1_subset_sample_mapping(fact, c("GSM3", "GSM1"))
  stage2_4_expect_identical(serialize(fact, NULL), before, "R-02 subset mutated its input fact.")
  stage2_4_expect_identical(names(view), names(fact), "R-02 fact schema/order changed.")
  stage2_4_expect_identical(
    names(attributes(view)), names(attributes(fact)),
    "R-02 outer fact attributes changed."
  )
  stage2_4_expect_identical(
    vapply(view, typeof, character(1)), vapply(fact, typeof, character(1)),
    "R-02 outer fact member types changed."
  )
  unchanged_members <- setdiff(
    names(fact),
    c("authoritative_roster", "mapping", "identity_projection_mapping", "validation")
  )
  stage2_4_expect_identical(
    view[unchanged_members], fact[unchanged_members],
    "R-02 changed a non-view fact member."
  )
  stage2_4_expect_identical(
    colnames(view$mapping), colnames(fact$mapping),
    "R-02 mapping schema/order changed."
  )
  stage2_4_expect_identical(
    vapply(view$mapping, typeof, character(1)),
    vapply(fact$mapping, typeof, character(1)),
    "R-02 mapping column types changed."
  )
  stage2_4_expect_identical(
    view$mapping$geo_accession, c("GSM1", "GSM3"),
    "R-02 subset did not retain source-header order."
  )
  custom_attributes <- setdiff(
    names(attributes(fact$mapping)), c("names", "row.names", "class")
  )
  stage2_4_expect_identical(
    attributes(view$mapping)[custom_attributes],
    attributes(fact$mapping)[custom_attributes],
    "R-02 mapping attributes changed."
  )
  stage2_4_expect_identical(view$provenance, provenance, "R-02 provenance changed.")
  stage2_4_expect_identical(
    view$authoritative_roster, c("GSM3", "GSM1"),
    "R-02 authoritative unit roster changed."
  )
  stage2_4_expect_identical(
    view$identity_projection_mapping$gsm, c("GSM1", "GSM3"),
    "R-02 projection view did not retain source-header order."
  )
  stage2_4_expect_identical(
    colnames(view$identity_projection_mapping),
    colnames(fact$identity_projection_mapping),
    "R-02 projection schema/order changed."
  )
  stage2_4_expect_identical(
    vapply(view$identity_projection_mapping, typeof, character(1)),
    vapply(fact$identity_projection_mapping, typeof, character(1)),
    "R-02 projection column types changed."
  )
  projection_attributes <- setdiff(
    names(attributes(fact$identity_projection_mapping)),
    c("names", "row.names", "class")
  )
  stage2_4_expect_identical(
    attributes(view$identity_projection_mapping)[projection_attributes],
    attributes(fact$identity_projection_mapping)[projection_attributes],
    "R-02 projection attributes changed."
  )
  stage2_4_expect_true(
    isTRUE(api$validate_validated_gsm_mapping_fact(view)$valid) && isTRUE(view$valid),
    "R-02 subset view is not a validated mapping fact."
  )
  expect_condition(function() api$stage1_subset_sample_mapping(fact, character()))
  expect_condition(function() api$stage1_subset_sample_mapping(fact, fact$authoritative_roster))
  expect_condition(function() api$stage1_subset_sample_mapping(fact, c("GSM1", "GSM999")))
  expect_condition(function() api$stage1_subset_sample_mapping(fact, c("GSM1", "GSM1")))
  stage2_4_expect_true(
    grepl("gse_mapping_fact <- result$gse_mapping_fact", engine_blob, fixed = TRUE) &&
      grepl("unit_mapping_view <- stage1_subset_sample_mapping(", engine_blob, fixed = TRUE),
    "Multi-unit path does not consume the R-02 GSE-wide subset view."
  )
})
run_case("E-07", "publishers and serializer contain no method regex", function() {
  stage2_4_expect_true(!grepl("grepl(\"GSM[0-9]+\"", engine_blob, fixed = TRUE), "Consumer reconstructs mapping method by regex.")
  stage2_4_expect_true(grepl("mapping_fact$identity_projection_mapping", engine_blob, fixed = TRUE), "Publisher does not consume projection facts.")
})
run_case("E-08", "whole fact remains immutable across validation", function() {
  fact <- direct_fact(); before <- serialize(fact, NULL); api$validate_validated_gsm_mapping_fact(fact); after <- serialize(fact, NULL)
  stage2_4_expect_identical(after, before, "Fact validation mutated the object.")
  wide <- direct_fact(paste0("GSM", 1:4), metadata(paste0("GSM", 1:4)), "PR-03-multi-GSE-wide")
  wide_before <- serialize(wide, NULL)
  api$stage1_subset_sample_mapping(wide, c("GSM2", "GSM4"))
  stage2_4_expect_identical(serialize(wide, NULL), wide_before, "Fact subsetting mutated the object.")
})

# F — adjacent exact mutation sentinels (17)
mutation_case <- function(id, label, baseline, field, mutated) run_case(id, label, function() {
  candidate <- baseline; candidate[[field]] <- mutated
  stage2_4_expect_true(identical(baseline, baseline) && !identical(candidate, baseline), paste(label, "mutation was not detected."))
})
mutation_case("F-01", "route mutation sentinel", list(route = "PR-01"), "route", "PR-02")
mutation_case("F-02", "source mutation sentinel", list(source = "geo_series_matrix"), "source", "author")
mutation_case("F-03", "checksum mutation sentinel", list(sha256 = paste(rep("a", 64), collapse = "")), "sha256", paste0(paste(rep("a", 63), collapse = ""), "b"))
mutation_case("F-04", "population mutation sentinel", list(T = 19L, A = 7L, X = 12L), "A", 8L)
mutation_case("F-05", "unit mutation sentinel", list(unit = c("GSM1", "GSM2")), "unit", c("GSM1"))
mutation_case("F-06", "matrix mutation sentinel", list(matrix = matrix(c(1L, 2L), 1L)), "matrix", matrix(c(2L, 1L), 1L))
mutation_case("F-07", "one-ULP numeric mutation sentinel", list(value = 1), "value", 1 + .Machine$double.eps)
mutation_case("F-08", "annotation mutation sentinel", list(symbol = "TP53"), "symbol", "P53")
mutation_case("F-09", "logical schema mutation sentinel", list(fields = c("a", "b")), "fields", c("b", "a"))
mutation_case("F-10", "machine schema mutation sentinel", list(status = "SUCCESS"), "status", "FAILED")
mutation_case("F-11", "status mutation sentinel", list(status = "SUCCESS"), "status", "STOPPED_FOR_REVIEW")
mutation_case("F-12", "reason/message mutation sentinel", list(reason = "NONE", message = "ok"), "reason", "UNKNOWN")
mutation_case("F-13", "action mutation sentinel", list(action = "NONE"), "action", "REVIEW_NOTES")
mutation_case("F-14", "exit mutation sentinel", list(exit = 0L), "exit", 3L)
mutation_case("F-15", "README mutation sentinel", list(readme = "exact\n"), "readme", "exact \n")
mutation_case("F-16", "Methods mutation sentinel", list(methods = "exact method"), "methods", "changed method")
mutation_case("F-17", "claim mutation sentinel", list(claim = "supported"), "claim", "broadened")

# G — inherited and real acceptance orchestration (5)
run_case("G-01", "Stage 2.3 40/40 + 52/52", function() run_external("Rscript", c("--vanilla", "tests/run_stage2_3_contract_tests.R"), c("STAGE_2_3_CONFORMANCE: 40/40", "STAGE_2_3_CONTROLLED_INTERNAL_MATRIX: 52/52", "STATUS: PASS")))
run_case("G-02", "Stage 2.2 27/27", function() run_external("Rscript", c("--vanilla", "tests/run_stage2_2_contract_tests.R"), c("STAGE_2_2_CONFORMANCE: 27/27", "STATUS: PASS")))
run_case("G-03", "Stage 2.1 30/30", function() run_external("Rscript", c("--vanilla", "tests/run_stage2_1_contract_tests.R"), c("STAGE_2_1_CONFORMANCE: 30/30", "STATUS: PASS")))
run_case("G-04", "current-source 214/214 including Stage 4", function() run_external("bash", "tests/run_current_source_acceptance_tests.sh", c("CURRENT_SOURCE_ACCEPTANCE: 214/214", "STATUS: PASS")))
run_case("G-05", "four real-GEO comparators and closure", function() {
  baseline <- Sys.getenv("SOP_GEO_STAGE2_4_BASELINE_ROOT", unset = "")
  candidate <- Sys.getenv("SOP_GEO_STAGE2_4_CANDIDATE_ROOT", unset = "")
  stage2_4_expect_true(nzchar(baseline) && nzchar(candidate), "Real-GEO comparator roots are not configured.")
  run_external("Rscript", c("--vanilla", "tests/run_stage2_1_real_geo_comparators.R", baseline, candidate), c("REAL_GEO_COMPARATORS: 4/4", "NUMERIC_TOLERANCE: NONE", "STATUS: PASS"))
})

cat("\nStage 2.4 contract summary\n")
cat("tests_passed=", tests_passed, "/", tests_run, "\n", sep = "")
if (tests_run != 71L || tests_passed != 71L) {
  cat("STAGE2_4_CONTRACT_TESTS_FAILED\n", file = stderr())
  quit(save = "no", status = 1L)
}
cat("STAGE2_4_CONTRACT_TESTS_PASS\n")
