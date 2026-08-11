#!/usr/bin/env Rscript

# Stage 2.8 Owner B direct conformance: exactly 18 named cases / 72 assertions.
# --inventory materializes the test-first denominator without requiring the
# production Owner B module.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root, TZ = "UTC")

cases <- list()
register_case <- function(id, description, fn) {
  if (id %in% names(cases)) stop("Duplicate Stage 2.8 case: ", id)
  cases[[id]] <<- list(id = id, description = description, assertions = 4L, fn = fn)
}
assertions <- 0L
expect_true <- function(x, message) {
  assertions <<- assertions + 1L
  if (!isTRUE(x)) stop(message, call. = FALSE)
}
expect_false <- function(x, message) expect_true(!isTRUE(x), message)
expect_identical <- function(x, y, message) {
  assertions <<- assertions + 1L
  if (!identical(x, y)) stop(message, call. = FALSE)
}

read_tsv <- function(path) utils::read.delim(
  path, sep = "\t", quote = "", stringsAsFactors = FALSE,
  check.names = FALSE, na.strings = character()
)
schema <- read_tsv("tests/fixtures/stage2_8_aggregate_consistency_schema.tsv")
ledger <- read_tsv("tests/fixtures/stage2_8_owner_b_ledger.tsv")
baseline <- read_tsv("tests/fixtures/stage2_8_aggregate_policy_baseline.tsv")

register_case("A-01", "bounded ledger denominator closed", function() {
  expect_identical(nrow(ledger), 26L, "Owner B ledger denominator changed.")
  expect_true(!anyDuplicated(ledger$row_id), "Owner B ledger IDs are duplicated.")
  expect_true(all(nzchar(ledger$classification)), "An Owner B ledger row is unclassified.")
  expect_true(all(nzchar(ledger$disposition)), "An Owner B ledger row lacks a disposition.")
})
register_case("A-02", "ledger classes and dispositions are bounded", function() {
  classes <- c(
    "OWNER_A_FACT_ADAPTER", "OWNER_B_SET_FORMATION",
    "OWNER_B_EQUIVALENCE_OR_COMPATIBILITY", "OWNER_B_UNIT_CONSISTENCY",
    "OWNER_B_MULTI_UNIT_OR_GSE_CONSISTENCY", "OWNER_B_DIRECT_CONSUMER",
    "DOWNSTREAM_AGGREGATE_RECOMPUTATION", "OWNER_C_SELECTION_OR_RESOLUTION",
    "REPORT_OR_TERMINAL_PROJECTION", "FALSE_POSITIVE_OR_NONEXECUTABLE"
  )
  dispositions <- c(
    "MOVE", "KEEP", "REWIRE", "DELETE_DUPLICATE",
    "MECHANICALLY_SEPARATE_OWNER_C", "COMPARE_ONLY"
  )
  expect_true(all(ledger$classification %in% classes), "Unknown ledger classification.")
  expect_true(all(ledger$disposition %in% dispositions), "Unknown ledger disposition.")
  expect_true(any(ledger$classification == "OWNER_C_SELECTION_OR_RESOLUTION"), "Owner C boundary is absent.")
  expect_true(sum(ledger$classification == "DOWNSTREAM_AGGREGATE_RECOMPUTATION") == 2L, "Recomputation denominator changed.")
})
register_case("A-03", "exact aggregate fact schema", function() {
  fields <- schema$field_or_value[schema$object == "aggregate_fact"]
  expect_identical(length(fields), 14L, "Aggregate fact width changed.")
  expect_identical(fields, c(
    "schema_id", "scope_identity", "scope_kind", "route",
    "member_assessment_identities", "equivalence_groups",
    "admissible_member_sets", "outcome", "evidence_completeness",
    "reasons", "scientific_evidence", "reason_member_identities",
    "upstream_fact_identities", "provenance"
  ), "Aggregate fact field order changed.")
  expect_identical(schema$field_or_value[schema$object == "public_api"], c(
    "derive_aggregate_consistency_fact", "validate_aggregate_consistency_fact"
  ), "Owner B public API changed.")
  expect_identical(sort(schema$field_or_value[schema$object == "scope_kind"]), sort(c(
    "candidate_set", "expression_unit", "gse"
  )), "Aggregate scope vocabulary changed.")
})
register_case("A-04", "all frozen aggregate cases materialized", function() {
  expect_identical(nrow(baseline), 18L, "Aggregate policy denominator changed.")
  expect_true(all(c("PR-01", "PR-02", "PR-03") %in% baseline$route), "A route is absent.")
  expect_true(all(schema$field_or_value[schema$object == "mode"] %in% baseline$mode), "A mode lacks characterization.")
  expect_true(all(c("accepted", "ambiguous", "scale_unresolved") %in% baseline$expected_outcome), "Outcome coverage is incomplete.")
})

fake_assessment <- function(identity, route, outcome = "accepted") {
  structure(list(
    schema_id = "SOP_GEO_CANDIDATE_LOCAL_ASSESSMENT_V1",
    candidate_identity = identity,
    context_identity = paste0(route, ":fixture"), route = route,
    outcome = outcome,
    evidence_completeness = if (identical(outcome, "accepted")) "complete" else "incomplete",
    reasons = if (identical(outcome, "accepted")) character() else "local rejection",
    upstream_fact_identities = list(parsed_candidate_digest = paste(rep("1", 64L), collapse = "")),
    route_source_evidence_identity = list(mode = "fixture"),
    scientific_evidence = list(),
    provenance = list(fact_payload_digest = paste(rep(substr(identity, 1L, 1L), 64L), collapse = ""))
  ), names = c(
    "schema_id", "candidate_identity", "context_identity", "route", "outcome",
    "evidence_completeness", "reasons", "upstream_fact_identities",
    "route_source_evidence_identity", "scientific_evidence", "provenance"
  ))
}

engine_blob <- paste(readLines("SOP_GEO_001_v0.8.1.R", warn = FALSE), collapse = "\n")
owner_path <- "R/scientific_aggregate_consistency.R"
owner_blob <- if (file.exists(owner_path)) paste(readLines(owner_path, warn = FALSE), collapse = "\n") else ""

platform_fact <- function(statuses, authoritative = character(), scope = "PR01:set") {
  ids <- if (length(statuses)) paste0("p", seq_along(statuses)) else character()
  assessments <- stats::setNames(lapply(seq_along(ids), function(i) {
    fake_assessment(ids[[i]], "PR-01", statuses[[i]])
  }), ids)
  records <- data.frame(
    member_identity = ids, platform_id = toupper(ids), status = statuses,
    stringsAsFactors = FALSE
  )
  api$derive_aggregate_consistency_fact(
    scope, "candidate_set", "PR-01", assessments,
    list(mode = "platform_candidate_set", platform_records = records,
         authoritative_metadata_platforms = authoritative)
  )
}

supplementary_fact <- function(outcomes, matrices, scope_kind = "candidate_set",
                               scope = "PR03:set") {
  ids <- names(outcomes)
  assessments <- stats::setNames(lapply(ids, function(id) {
    fake_assessment(id, "PR-03", outcomes[[id]])
  }), ids)
  signatures <- stats::setNames(lapply(ids, function(id) {
    c("rnaseq_tpm", "exact", "geo_accession", "direct")
  }), ids)
  api$derive_aggregate_consistency_fact(
    scope, scope_kind, "PR-03", assessments,
    list(mode = "supplementary_candidate_set", matrices = matrices,
         report_signatures = signatures)
  )
}

gse_fact <- function(scale_ids = c(U1 = "scale-a", U2 = "scale-a"),
                     global_gsm = c("GSM1", "GSM2"),
                     methods = rep("GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION", 2L),
                     local = list(U1 = "GSM1", U2 = "GSM2")) {
  assessments <- list(
    `U1:a` = fake_assessment("U1:a", "PR-03"),
    `U2:b` = fake_assessment("U2:b", "PR-03")
  )
  api$derive_aggregate_consistency_fact(
    "GSE:fixture", "gse", "PR-03", assessments,
    list(
      mode = "multi_unit_gse",
      unit_member_identities = list(U1 = "U1:a", U2 = "U2:b"),
      unit_scale_ids = scale_ids,
      authoritative_roster = c("GSM1", "GSM2"),
      unit_rosters = list(U1 = "GSM1", U2 = "GSM2"),
      global_mapping = data.frame(
        gsm = global_gsm, identity_method = methods,
        stringsAsFactors = FALSE
      ),
      local_mapping_gsm = local
    )
  )
}

register_case("B-01", "PR-01 empty and singleton sets frozen", function() {
  empty <- platform_fact(character())
  single <- platform_fact("eligible_expression")
  expect_identical(empty$outcome, "not_available", "Empty PR-01 outcome changed.")
  expect_identical(empty$reasons, baseline$expected_reason[baseline$case_id == "PR01_EMPTY"], "Empty PR-01 reason changed.")
  expect_identical(single$outcome, "accepted", "Singleton PR-01 outcome changed.")
  expect_identical(single$admissible_member_sets, list("p1"), "Singleton PR-01 admissibility changed.")
})
register_case("B-02", "PR-01 eligible and unsupported relation frozen", function() {
  fact <- platform_fact(c("eligible_expression", "explicitly_unsupported_nonexpression"))
  expect_identical(fact$outcome, "accepted", "PR-01 admissible outcome changed.")
  expect_identical(fact$admissible_member_sets, list("p1"), "PR-01 admissible member changed.")
  expect_identical(fact$equivalence_groups, list("p1", "p2"), "PR-01 grouping changed.")
  expect_identical(fact$evidence_completeness, "complete", "PR-01 completeness changed.")
})
register_case("B-03", "PR-01 metadata-only and unresolved meanings frozen", function() {
  metadata <- platform_fact(c("unresolved", "unresolved"), authoritative = "P2")
  unresolved <- platform_fact(c("eligible_expression", "unresolved"))
  expect_identical(metadata$outcome, "accepted", "Metadata-only admissibility changed.")
  expect_identical(metadata$admissible_member_sets, list("p2"), "Metadata-only member changed.")
  expect_identical(unresolved$outcome, "unresolved", "PR-01 unresolved outcome changed.")
  expect_true(grepl("Multiple GEO platform matrices remained unresolved", unresolved$reasons, fixed = TRUE), "PR-01 unresolved reason changed.")
})
register_case("B-04", "PR-01 all-unsupported and PR-02 singleton meanings frozen", function() {
  unsupported <- platform_fact(rep("explicitly_unsupported_nonexpression", 2L))
  accepted <- api$derive_aggregate_consistency_fact(
    "PR02:set", "candidate_set", "PR-02",
    list(ncbi = fake_assessment("ncbi", "PR-02")),
    list(mode = "singleton_candidate_set")
  )
  rejected <- api$derive_aggregate_consistency_fact(
    "PR02:set", "candidate_set", "PR-02",
    list(ncbi = fake_assessment("ncbi", "PR-02", "rejected")),
    list(mode = "singleton_candidate_set")
  )
  expect_identical(unsupported$outcome, "explicitly_unsupported_nonexpression", "All-unsupported outcome changed.")
  expect_identical(unsupported$admissible_member_sets, list(), "Unsupported candidates became admissible.")
  expect_identical(accepted$outcome, "accepted", "PR-02 accepted singleton changed.")
  expect_identical(rejected$outcome, "validation_failed", "PR-02 rejected singleton changed.")
})

base_matrix <- matrix(c(1, 2, 3, 4), nrow = 2L,
                      dimnames = list(c("g1", "g2"), c("GSM1", "GSM2")))
register_case("C-01", "PR-03 empty singleton and rejected sets frozen", function() {
  empty <- supplementary_fact(setNames(character(), character()), list())
  single <- supplementary_fact(c(a = "accepted"), list(a = base_matrix))
  rejected <- supplementary_fact(c(a = "rejected"), list(a = base_matrix))
  expect_identical(empty$outcome, "not_available", "Empty PR-03 outcome changed.")
  expect_identical(single$outcome, "accepted", "Singleton PR-03 outcome changed.")
  expect_identical(single$admissible_member_sets, list("a"), "Singleton PR-03 set changed.")
  expect_identical(rejected$outcome, "validation_failed", "Rejected PR-03 outcome changed.")
})
register_case("C-02", "PR-03 exact equivalent candidates remain jointly admissible", function() {
  reversed <- base_matrix[c("g2", "g1"), c("GSM2", "GSM1"), drop = FALSE]
  fact <- supplementary_fact(c(a = "accepted", b = "accepted"), list(a = base_matrix, b = reversed))
  expect_identical(fact$outcome, "accepted", "Equivalent PR-03 outcome changed.")
  expect_identical(fact$admissible_member_sets, list(c("a", "b")), "Equivalent admissible set changed.")
  expect_identical(fact$equivalence_groups, list(c("a", "b")), "Equivalent grouping changed.")
  expect_identical(fact$reasons, character(), "Equivalent candidates gained a reason.")
})
register_case("C-03", "PR-03 non-equivalent candidates remain ambiguous", function() {
  changed <- base_matrix; changed[[1L]] <- 99
  fact <- supplementary_fact(c(a = "accepted", b = "accepted"), list(a = base_matrix, b = changed))
  expect_identical(fact$outcome, "ambiguous", "Non-equivalent PR-03 outcome changed.")
  expect_identical(fact$admissible_member_sets, list(), "Ambiguous candidates became admissible.")
  expect_identical(fact$reason_member_identities, c("a", "b"), "Ambiguous member identities changed.")
  expect_identical(fact$reasons, "Multiple validated candidates are scientifically non-equivalent.", "Ambiguity reason changed.")
})
register_case("C-04", "aggregate fact is deterministic validatable and immutable", function() {
  fact <- supplementary_fact(c(a = "accepted"), list(a = base_matrix))
  again <- supplementary_fact(c(a = "accepted"), list(a = base_matrix))
  inputs <- list(a = fake_assessment("a", "PR-03"))
  evidence <- list(mode = "supplementary_candidate_set", matrices = list(a = base_matrix),
                   report_signatures = list(a = c("rnaseq_tpm", "exact", "geo_accession", "direct")))
  validation <- api$validate_aggregate_consistency_fact(fact, "PR03:set", "candidate_set", "PR-03", inputs, evidence)
  changed <- fact; changed$outcome <- "ambiguous"
  changed_validation <- api$validate_aggregate_consistency_fact(changed, "PR03:set", "candidate_set", "PR-03", inputs, evidence)
  expect_identical(fact, again, "Owner B derivation is nondeterministic.")
  expect_true(isTRUE(validation$valid), "Exact Owner B fact did not validate.")
  expect_false(isTRUE(changed_validation$valid), "Mutated Owner B fact validated.")
  expect_true(grepl("^[0-9a-f]{64}$", fact$provenance$fact_payload_digest), "Owner B provenance digest is malformed.")
})

register_case("D-01", "per-unit candidate-set fact retains one Owner B authority", function() {
  fact <- supplementary_fact(c(a = "accepted", b = "accepted"),
                             list(a = base_matrix, b = base_matrix),
                             scope_kind = "expression_unit", scope = "UNIT:1")
  expect_identical(fact$scope_kind, "expression_unit", "Unit scope changed.")
  expect_identical(fact$outcome, "accepted", "Unit admissibility changed.")
  expect_identical(fact$admissible_member_sets, list(c("a", "b")), "Unit admissible set changed.")
  expect_true(all(c("a", "b") %in% fact$member_assessment_identities), "Unit assessment identities are incomplete.")
})
register_case("D-02", "multi-unit GSE consistency acceptance frozen", function() {
  fact <- gse_fact()
  expect_identical(fact$outcome, "accepted", "GSE accepted outcome changed.")
  expect_identical(fact$evidence_completeness, "complete", "GSE completeness changed.")
  expect_identical(fact$admissible_member_sets, list(c("U1:a", "U2:b")), "GSE admissible members changed.")
  expect_identical(fact$reasons, character(), "Accepted GSE gained a reason.")
})
register_case("D-03", "multi-unit scale conflict frozen", function() {
  fact <- gse_fact(scale_ids = c(U1 = "scale-a", U2 = "scale-b"),
                   global_gsm = character(), methods = character())
  expect_identical(fact$outcome, "scale_unresolved", "Scale conflict outcome changed.")
  expect_identical(fact$reasons, baseline$expected_reason[baseline$case_id == "GSE_SCALE_CONFLICT"], "Scale conflict reason changed.")
  expect_identical(fact$reason_member_identities, c("U1:a", "U2:b"), "Scale conflict members changed.")
  expect_identical(fact$admissible_member_sets, list(), "Scale-conflicting GSE became admissible.")
})
register_case("D-04", "GSE-wide and local mapping conflicts frozen", function() {
  global <- gse_fact(global_gsm = "GSM1", methods = "GLOBAL_EXACT_BOUNDARY_AFFIX_BIJECTION")
  local <- gse_fact(local = list(U1 = "GSM2", U2 = "GSM2"))
  expect_identical(global$outcome, "CANONICAL_GSM_BIJECTION_UNRESOLVED", "Global mapping outcome changed.")
  expect_identical(global$reasons, baseline$expected_reason[baseline$case_id == "GSE_MAPPING_UNRESOLVED"], "Global mapping reason changed.")
  expect_identical(local$outcome, "CONFLICTING_CANONICAL_GSM_BIJECTIONS", "Local mapping conflict changed.")
  expect_identical(local$reasons, baseline$expected_reason[baseline$case_id == "GSE_LOCAL_CONFLICT"], "Local mapping reason changed.")
})

register_case("E-01", "one aggregate derive and validate provider with pure owner", function() {
  paths <- c("SOP_GEO_001_v0.8.1.R", list.files("R", "[.]R$", full.names = TRUE))
  count <- function(symbol) sum(vapply(paths, function(path) sum(grepl(
    paste0("^", symbol, "[[:space:]]*<-[[:space:]]*function"),
    readLines(path, warn = FALSE)
  )), integer(1)))
  expect_identical(count("derive_aggregate_consistency_fact"), 1L, "Owner B derive provider is not unique.")
  expect_identical(count("validate_aggregate_consistency_fact"), 1L, "Owner B validate provider is not unique.")
  expect_false(grepl("readLines|write|file\\(|url\\(|download|system2|<<-", owner_blob), "Owner B contains I/O or global mutation.")
  expect_false(grepl("stage1_stop_review|new_.*condition|quit\\(", owner_blob), "Owner B contains terminal behavior.")
})
register_case("E-02", "Owner A C and terminal boundaries structurally protected", function() {
  expect_false(
    grepl("derive_candidate_local_assessment|assessment\\$outcome[[:space:]]*<-", owner_blob) ||
      grepl("candidate_results, function\\(x\\).*x\\$valid", engine_blob),
    "Owner B rederives Owner A validity or mutates an Owner A fact."
  )
  expect_false(grepl("selected_candidate|selected_route|selected_source|priority|fallback", owner_blob), "Selected or policy state enters Owner B.")
  expect_true(
    grepl("derive_aggregate_consistency_fact", engine_blob, fixed = TRUE) &&
      !grepl("(^|\\n)[[:space:]]*equivalent <- function", engine_blob),
    "Entrypoint lacks Owner B or retains the old inline equivalence producer."
  )
  expect_false(
    grepl("aggregate_consistency_fact\\$outcome[[:space:]]*<-|aggregate_consistency_fact\\$reasons[[:space:]]*<-", engine_blob) ||
      grepl("!identical\\(unit_projection\\$gsm", engine_blob) ||
      grepl("nrow\\(global_projection\\)[[:space:]]*!=", engine_blob),
    "Downstream Owner B overwrite or aggregate recomputation exists."
  )
})

if ("--inventory" %in% commandArgs(TRUE)) {
  cat("STAGE_2_8_CASES_MATERIALIZED: ", length(cases), "/18\n", sep = "")
  cat("STAGE_2_8_ASSERTIONS_MATERIALIZED: ", sum(vapply(cases, `[[`, integer(1), "assertions")), "/72\n", sep = "")
  cat("INVENTORY_STATUS: ", if (length(cases) == 18L) "PASS" else "FAIL", "\n", sep = "")
  quit(save = "no", status = if (length(cases) == 18L) 0L else 1L)
}

api <- tryCatch({
  env <- new.env(parent = baseenv())
  suppressMessages(sys.source("SOP_GEO_001_v0.8.1.R", envir = env))
  env
}, error = identity)
if (inherits(api, "error") ||
    !exists("derive_aggregate_consistency_fact", envir = api, inherits = FALSE)) {
  cat("[FAIL] Owner B API load: ", if (inherits(api, "error")) conditionMessage(api) else "derive API is absent", "\n", sep = "")
  quit(save = "no", status = 1L)
}

executed <- passed <- 0L
for (item in cases) {
  executed <- executed + 1L
  before <- assertions
  ok <- tryCatch({
    item$fn()
    identical(assertions - before, item$assertions)
  }, error = function(e) {
    cat("[FAIL] ", item$id, " ", item$description, ": ", conditionMessage(e), "\n", sep = "")
    FALSE
  })
  if (ok) {
    passed <- passed + 1L
    cat("[PASS] ", item$id, " ", item$description, "\n", sep = "")
  }
}
cat("\nStage 2.8 contract summary\n")
cat("tests_executed=", executed, "/18\n", sep = "")
cat("tests_passed=", passed, "/18\n", sep = "")
cat("assertions_executed=", assertions, "/72\n", sep = "")
if (executed != 18L || passed != 18L || assertions != 72L) {
  quit(save = "no", status = 1L)
}
cat("STAGE_2_8_CONFORMANCE: 18/18\n")
cat("STAGE_2_8_ASSERTIONS: 72/72\n")
cat("NUMERIC_TOLERANCE: NONE\nSTATUS: PASS\n")
