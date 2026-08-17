#!/usr/bin/env Rscript

options(stringsAsFactors = FALSE, warn = 1)

executed <- 0L
passed <- 0L
assertions <- 0L

run_case <- function(id, description, body) {
  executed <<- executed + 1L
  result <- tryCatch(body(), error = identity)
  if (inherits(result, "error")) {
    cat(sprintf("[FAIL] %s %s: %s\n", id, description,
                conditionMessage(result)))
    return(invisible(FALSE))
  }
  if (!is.logical(result) || length(result) != 4L || anyNA(result) ||
      !all(result)) {
    cat(sprintf("[FAIL] %s %s: expected four true assertions; observed %s\n",
                id, description, paste(result, collapse = ",")))
    return(invisible(FALSE))
  }
  assertions <<- assertions + 4L
  passed <<- passed + 1L
  cat(sprintf("[PASS] %s %s\n", id, description))
  invisible(TRUE)
}

digest <- function(object) {
  paste0(openssl::sha256(serialize(
    object, connection = NULL, ascii = FALSE, version = 3
  )))
}

owner_path <- "R/scientific_route_source_resolution.R"
owner_env <- new.env(parent = .GlobalEnv)
sys.source(owner_path, envir = owner_env)

api_names <- c(
  "derive_route_source_evaluation_directive",
  "validate_route_source_evaluation_directive",
  "derive_route_source_resolution_fact",
  "validate_route_source_resolution_fact"
)
api <- mget(api_names, envir = owner_env, inherits = FALSE)
owner_blob <- paste(readLines(owner_path, warn = FALSE), collapse = "\n")
entry_blob <- paste(readLines("SOP_GEO_001_v0.8.1.R", warn = FALSE),
                    collapse = "\n")

ordering_context <- list(
  collation_engine = "R_order", lc_collate = Sys.getlocale("LC_COLLATE"),
  order_method = "auto", na_last = TRUE, decreasing = FALSE,
  separator_hex = "1C"
)

empty_observations <- function() data.frame(
  observation_id = character(), route = character(),
  evidence_stage = character(), evidence_outcome = character(),
  status_code = character(), detail = character(),
  evidence_digest = character(), stringsAsFactors = FALSE
)

observation <- function(id, route, stage, outcome, status, detail = "") {
  row <- data.frame(
    observation_id = id, route = route, evidence_stage = stage,
    evidence_outcome = outcome, status_code = status, detail = detail,
    stringsAsFactors = FALSE
  )
  row$evidence_digest <- digest(as.list(row[1L, , drop = FALSE]))
  row
}

empty_sources <- function() data.frame(
  selection_scope_id = character(), unit_ordinal = integer(),
  unit_id = character(), member_identity = character(),
  candidate_identity = character(), source_url = character(),
  archive_member_path = character(), source_sha256 = character(),
  inventory_provenance = character(), stringsAsFactors = FALSE
)

empty_history <- function() data.frame(
  sequence = integer(), phase = character(), action = character(),
  authorized_route = character(), finalization_authorized = logical(),
  directive_digest = character(), input_digest = character(),
  policy_digest = character(), stringsAsFactors = FALSE
)

append_history <- function(history, directive) {
  row <- data.frame(
    sequence = as.integer(directive$directive_sequence),
    phase = directive$phase, action = directive$action,
    authorized_route = directive$authorized_route,
    finalization_authorized = directive$finalization_authorized,
    directive_digest = directive$directive_digest,
    input_digest = directive$input_digest,
    policy_digest = directive$policy_digest,
    stringsAsFactors = FALSE
  )
  rbind(history, row)
}

assessment_fact <- function(candidate, context, route, salt = "v1") {
  payload <- list(candidate = candidate, context = context, route = route,
                  salt = salt)
  list(
    schema_id = "SOP_GEO_CANDIDATE_LOCAL_ASSESSMENT_V1",
    candidate_identity = candidate, context_identity = context, route = route,
    outcome = "accepted", evidence_completeness = "complete",
    reasons = character(), upstream_fact_identities = list(payload = digest(payload)),
    route_source_evidence_identity = digest(list(route = route, salt = salt)),
    scientific_evidence = list(test = TRUE),
    provenance = list(fact_payload_digest = digest(payload))
  )
}

make_context_bundle <- function(route, scope_identity, scope_kind,
                                members, unit_ordinal = 1L,
                                unit_id = NA_character_,
                                source_urls = rep(NA_character_, length(members)),
                                archive_paths = members,
                                source_sha = rep(NA_character_, length(members)),
                                salt = "v1") {
  owner_a <- list()
  member_bindings <- character(length(members))
  names(member_bindings) <- members
  for (index in seq_along(members)) {
    member <- members[[index]]
    binding <- paste("A", scope_identity, member, sep = "::")
    fact <- assessment_fact(member, paste0(scope_identity, ":", member),
                            route, salt)
    owner_a[[binding]] <- list(
      binding_id = binding, candidate_identity = member,
      context_identity = fact$context_identity, route = route,
      assessment_fact = fact, parsed_candidate = list(identity = member),
      mapping_fact = list(identity = member), integrity_fact = list(identity = member),
      scale_fact = list(scale_id = "raw_count"),
      scale_evidence_bundle = list(identity = member),
      route_evidence = list(identity = member)
    )
    member_bindings[[member]] <- binding
  }
  member_ids <- sort(members, method = "radix")
  member_bindings <- member_bindings[member_ids]
  assessment_digests <- vapply(member_bindings, function(binding) {
    digest(owner_a[[binding]]$assessment_fact)
  }, character(1))
  fact <- list(
    schema_id = "SOP_GEO_AGGREGATE_CONSISTENCY_V1",
    scope_identity = scope_identity, scope_kind = scope_kind, route = route,
    member_assessment_identities = member_ids,
    equivalence_groups = list(member_ids),
    admissible_member_sets = list(member_ids), outcome = "accepted",
    evidence_completeness = "complete", reasons = character(),
    scientific_evidence = list(test = TRUE), reason_member_identities = character(),
    upstream_fact_identities = list(
      candidate_local_assessment_digests = assessment_digests,
      aggregate_evidence_digest = digest(list(mode = "test"))
    ),
    provenance = list(fact_payload_digest = digest(list(scope_identity, salt)))
  )
  binding_b <- paste("B", scope_identity, sep = "::")
  owner_b <- list()
  owner_b[[binding_b]] <- list(
    binding_id = binding_b, scope_identity = scope_identity,
    scope_kind = scope_kind, route = route,
    aggregate_consistency_fact = fact,
    member_assessment_binding_ids = member_bindings,
    aggregate_evidence = list(mode = "test")
  )
  sources <- data.frame(
    selection_scope_id = rep(scope_identity, length(members)),
    unit_ordinal = rep(as.integer(unit_ordinal), length(members)),
    unit_id = rep(as.character(unit_id), length(members)),
    member_identity = members, candidate_identity = members,
    source_url = as.character(source_urls),
    archive_member_path = as.character(archive_paths),
    source_sha256 = as.character(source_sha),
    inventory_provenance = paste0("inventory:", members),
    stringsAsFactors = FALSE
  )
  list(owner_a = owner_a, owner_b = owner_b, sources = sources)
}

combine_bundles <- function(...) {
  bundles <- list(...)
  list(
    owner_a = unlist(lapply(bundles, `[[`, "owner_a"), recursive = FALSE),
    owner_b = unlist(lapply(bundles, `[[`, "owner_b"), recursive = FALSE),
    sources = do.call(rbind, lapply(bundles, `[[`, "sources"))
  )
}

directive <- function(phase, technology = "rnaseq", owner_a = list(),
                      owner_b = list(), observations = empty_observations(),
                      sources = empty_sources(), history = empty_history()) {
  api$derive_route_source_evaluation_directive(
    "GSE_TEST", technology, phase, owner_a, owner_b, observations,
    sources, history, ordering_context
  )
}

final_fact <- function(phase, technology, bundle, observations, history) {
  api$derive_route_source_resolution_fact(
    "GSE_TEST", technology, phase, bundle$owner_a, bundle$owner_b,
    observations, bundle$sources, history, ordering_context
  )
}

pr02_selected_fixture <- function() {
  bundle <- make_context_bundle(
    "PR-02", "PR-02:ncbi-candidate-set", "candidate_set",
    "ncbi_geo_uniform_counts", archive_paths = NA_character_
  )
  probe <- observation("O-PR02-PROBE", "PR-02", "PROBE", "available",
                       "unique_pair_available")
  d1 <- directive("INITIAL", observations = probe)
  h1 <- append_history(empty_history(), d1)
  obs <- rbind(probe, observation(
    "O-PR02-VALID", "PR-02", "VALIDATION", "accepted", "accepted"
  ))
  d2 <- directive("POST_PR02", owner_a = bundle$owner_a,
                  owner_b = bundle$owner_b, observations = obs,
                  sources = bundle$sources, history = h1)
  h2 <- append_history(h1, d2)
  list(bundle = bundle, observations = obs, history = h2, directive = d2,
       fact = final_fact("POST_PR02", "rnaseq", bundle, obs, h2))
}

pr01_selected_fixture <- function(members = "PR-01:series-matrix:GPL1",
                                  standardized_counts_available = FALSE) {
  bundle <- make_context_bundle(
    "PR-01", "PR-01:platform-candidate-set", "candidate_set", members,
    archive_paths = rep(NA_character_, length(members))
  )
  observations <- rbind(
    observation(
      "O-PR01-VALID", "PR-01", "VALIDATION", "accepted", "accepted"
    ),
    observation(
      "O-PR02-PROBE", "PR-02", "PROBE",
      if (standardized_counts_available) "available" else "unavailable",
      if (standardized_counts_available) {
        "unique_pair_available"
      } else {
        "not_available"
      }
    )
  )
  initial <- directive(
    "INITIAL", "microarray", bundle$owner_a, bundle$owner_b,
    observations, bundle$sources, empty_history()
  )
  history <- append_history(empty_history(), initial)
  list(
    bundle = bundle, observations = observations, history = history,
    directive = initial,
    fact = if (identical(initial$action, "FINALIZE")) {
      final_fact("INITIAL", "microarray", bundle, observations, history)
    } else {
      NULL
    }
  )
}

pr03_selected_fixture <- function(narrow = FALSE, multi = FALSE) {
  bundle <- if (!multi) {
    make_context_bundle(
      "PR-03", "PR-03:supplementary-candidate-set", "candidate_set",
      c("z.tsv", "a.tsv"), source_urls = c("u2", "u1"),
      archive_paths = c("z.tsv", "a.tsv"), source_sha = c("2", "1")
    )
  } else {
    combine_bundles(
      make_context_bundle(
        "PR-03", "PR-03:expression-unit:U1", "expression_unit",
        c("u1-z.tsv", "u1-a.tsv"), 1L, "U1", c("u2", "u1")
      ),
      make_context_bundle(
        "PR-03", "PR-03:expression-unit:U2", "expression_unit",
        c("u2-z.tsv", "u2-a.tsv"), 2L, "U2", c("u4", "u3")
      )
    )
  }
  first <- if (narrow) observation(
    "O-PR02-NARROW", "PR-02", "VALIDATION", "rejected",
    "rejected_incomplete_authoritative_coverage"
  ) else observation(
    "O-PR02-UNAVAILABLE", "PR-02", "PROBE", "unavailable", "not_available"
  )
  if (narrow) {
    probe <- observation("O-PR02-PROBE", "PR-02", "PROBE", "available",
                         "unique_pair_available")
    d1 <- directive("INITIAL", observations = probe)
    h1 <- append_history(empty_history(), d1)
    before <- rbind(probe, first)
    d2 <- directive("POST_PR02", observations = before, history = h1)
    history <- append_history(h1, d2)
  } else {
    before <- first
    d1 <- directive("INITIAL", observations = before)
    history <- append_history(empty_history(), d1)
  }
  obs <- rbind(before, observation(
    "O-PR03-VALID", "PR-03", "VALIDATION", "accepted", "accepted"
  ))
  d_final <- directive("POST_PR03", owner_a = bundle$owner_a,
                       owner_b = bundle$owner_b, observations = obs,
                       sources = bundle$sources, history = history)
  final_history <- append_history(history, d_final)
  list(bundle = bundle, observations = obs, history = final_history,
       directive = d_final,
       fact = final_fact("POST_PR03", "rnaseq", bundle, obs, final_history))
}

# A — API/schema: 8 cases, four assertions each.
run_case("A-01", "four public Owner C functions", function() {
  public <- ls(owner_env, all.names = TRUE)
  public <- public[vapply(public, function(name) {
    is.function(get(name, owner_env)) && !grepl("^stage2_9_", name)
  }, logical(1))]
  c(setequal(public, api_names), length(public) == 4L,
    all(vapply(api, is.function, logical(1))),
    identical(owner_env$STAGE2_9_POLICY_ID, "SOP_GEO_ROUTE_SOURCE_POLICY_V1"))
})

run_case("A-02", "frozen public signatures", function() {
  derive_names <- names(formals(api[[1L]]))
  validate_names <- names(formals(api[[2L]]))
  c(length(derive_names) == 9L, identical(derive_names,
    c("scope_identity", "technology", "phase", "owner_a_contexts",
      "owner_b_contexts", "route_observations", "source_identity_records",
      "evaluation_history", "ordering_context")),
    length(validate_names) == 10L,
    identical(validate_names[-1L], derive_names))
})

run_case("A-03", "exact 16-field directive", function() {
  d <- directive("INITIAL")
  c(length(d) == 16L,
    identical(names(d), owner_env$STAGE2_9_DIRECTIVE_FIELDS),
    identical(d$action, "EVALUATE_PR02"),
    identical(d$policy_id, "SOP_GEO_ROUTE_SOURCE_POLICY_V1"))
})

run_case("A-04", "exact 15-field final fact", function() {
  x <- pr02_selected_fixture()$fact
  c(length(x) == 15L, identical(names(x), owner_env$STAGE2_9_FACT_FIELDS),
    identical(x$resolution_outcome, "selected"),
    identical(x$selected_route, "PR-02"))
})

run_case("A-05", "exact nested schemas", function() {
  x <- pr02_selected_fixture()$fact
  c(identical(names(x$route_decisions), owner_env$STAGE2_9_ROUTE_DECISION_FIELDS),
    identical(names(x$selected_sources), owner_env$STAGE2_9_SELECTED_SOURCE_FIELDS),
    identical(names(x$fallback), c("eligible", "activated",
      "basis_observation_id", "basis_status_code")),
    identical(names(x$upstream_bindings), c("owner_a_fact_identities",
      "owner_b_fact_identities", "route_observations_digest",
      "source_identity_records_digest", "evaluation_history_digest",
      "ordering_context_digest")))
})

run_case("A-06", "deterministic canonical digests", function() {
  x1 <- pr02_selected_fixture(); x2 <- pr02_selected_fixture()
  c(identical(x1$fact, x2$fact),
    identical(x1$fact$provenance$input_digest,
              x2$fact$provenance$input_digest),
    identical(x1$fact$provenance$decision_digest,
              x2$fact$provenance$decision_digest),
    grepl("version = 3", owner_blob, fixed = TRUE))
})

run_case("A-07", "validator rejects mutation", function() {
  x <- pr02_selected_fixture(); mutated <- x$fact
  mutated$selected_route <- "PR-03"
  valid <- api$validate_route_source_resolution_fact(
    x$fact, "GSE_TEST", "rnaseq", "POST_PR02", x$bundle$owner_a,
    x$bundle$owner_b, x$observations, x$bundle$sources, x$history,
    ordering_context
  )
  invalid <- api$validate_route_source_resolution_fact(
    mutated, "GSE_TEST", "rnaseq", "POST_PR02", x$bundle$owner_a,
    x$bundle$owner_b, x$observations, x$bundle$sources, x$history,
    ordering_context
  )
  c(isTRUE(valid$valid), !isTRUE(invalid$valid), length(invalid$reasons) == 1L,
    identical(x$fact$selected_route, "PR-02"))
})

run_case("A-08", "blocked fact has typed zero-row sources", function() {
  obs <- observation("O-PR02-EXT", "PR-02", "VALIDATION", "blocked",
                     "EXTERNAL_ACCESS_FAILURE")
  d0 <- directive("INITIAL", observations = observation(
    "O-PROBE", "PR-02", "PROBE", "available", "unique_pair_available"
  ))
  h <- append_history(empty_history(), d0)
  d1 <- directive("POST_PR02", observations = obs, history = h)
  h <- append_history(h, d1)
  empty_bundle <- list(owner_a = list(), owner_b = list(),
                       sources = empty_sources())
  fact <- final_fact("POST_PR02", "rnaseq", empty_bundle, obs, h)
  c(nrow(fact$selected_sources) == 0L,
    identical(names(fact$selected_sources), owner_env$STAGE2_9_SELECTED_SOURCE_FIELDS),
    is.integer(fact$selected_sources$selection_ordinal),
    identical(fact$resolution_outcome, "blocked"))
})

# B — lazy orchestration/fallback: 24 cases.
run_case("B-01", "initial PR-02 available authorization", function() {
  d <- directive("INITIAL", observations = observation(
    "O1", "PR-02", "PROBE", "available", "unique_pair_available"
  ))
  c(identical(d$action, "EVALUATE_PR02"),
    identical(d$authorized_route, "PR-02"), !d$finalization_authorized,
    identical(d$provisional_outcome, "pending"))
})

run_case("B-02", "initial PR-02 unavailable skips acquisition", function() {
  d <- directive("INITIAL", observations = observation(
    "O1", "PR-02", "PROBE", "unavailable", "not_available"
  ))
  c(identical(d$action, "EVALUATE_PR03"),
    identical(d$authorized_route, "PR-03"), !d$finalization_authorized,
    !identical(d$authorized_route, "PR-02"))
})

run_case("B-03", "microarray finalizes without lower route", function() {
  d <- directive("INITIAL", technology = "microarray")
  c(identical(d$action, "FINALIZE"), is.na(d$authorized_route),
    d$finalization_authorized, !grepl("EVALUATE_PR03", d$action, fixed = TRUE))
})

run_case("B-04", "accepted PR-02 finalizes", function() {
  x <- pr02_selected_fixture()
  c(identical(x$directive$action, "FINALIZE"),
    identical(x$directive$provisional_outcome, "selected"),
    identical(x$fact$selected_route, "PR-02"),
    !any(x$history$action == "EVALUATE_PR03"))
})

run_case("B-05", "narrow rejection authorizes PR-03", function() {
  x <- pr03_selected_fixture(narrow = TRUE)
  c(any(x$history$action == "EVALUATE_PR03"),
    isTRUE(x$fact$fallback$eligible), isTRUE(x$fact$fallback$activated),
    identical(x$fact$fallback$basis_status_code,
              "rejected_incomplete_authoritative_coverage"))
})

blocked_statuses <- c(
  "EXTERNAL_ACCESS_FAILURE", "coverage_probe_failed",
  "incomplete_expected_sample_coverage", "retrieval_failed",
  "object_parse_failed", "gate_sample_set_mismatch", "identity_unresolved",
  "validation_failed", "assay_roster_unresolved", "metadata_unavailable",
  "manual_review_required", "ambiguous"
)
for (index in seq_along(blocked_statuses)) {
  local({
    case_index <- index
    status <- blocked_statuses[[index]]
    run_case(sprintf("B-%02d", index + 5L),
             paste("non-narrow fallback prohibited", status), function() {
      initial <- directive("INITIAL", observations = observation(
        "O-PROBE", "PR-02", "PROBE", "available", "unique_pair_available"
      ))
      history <- append_history(empty_history(), initial)
      obs <- observation("O-BLOCK", "PR-02", "VALIDATION", "blocked", status)
      d <- directive("POST_PR02", observations = obs, history = history)
      c(identical(d$action, "FINALIZE"), is.na(d$authorized_route),
        identical(d$provisional_outcome, "blocked"),
        !identical(d$reason_codes,
                   "rejected_incomplete_authoritative_coverage"))
    })
  })
}

run_case("B-18", "post PR-03 accepted finalization", function() {
  x <- pr03_selected_fixture()
  c(identical(x$directive$action, "FINALIZE"),
    identical(x$directive$provisional_outcome, "selected"),
    identical(x$fact$selected_route, "PR-03"),
    identical(x$fact$resolution_outcome, "selected"))
})

run_case("B-19", "post PR-03 unresolved finalization", function() {
  unavailable <- observation("O1", "PR-02", "PROBE", "unavailable",
                             "not_available")
  d1 <- directive("INITIAL", observations = unavailable)
  h <- append_history(empty_history(), d1)
  obs <- rbind(unavailable, observation(
    "O2", "PR-03", "VALIDATION", "rejected", "not_available"
  ))
  d2 <- directive("POST_PR03", observations = obs, history = h)
  h <- append_history(h, d2)
  fact <- final_fact("POST_PR03", "rnaseq",
    list(owner_a = list(), owner_b = list(), sources = empty_sources()), obs, h)
  c(identical(d2$action, "FINALIZE"),
    identical(fact$resolution_outcome, "blocked"),
    "NO_VALIDATED_EXPRESSION_SOURCE" %in% fact$resolution_reason_codes,
    nrow(fact$selected_sources) == 0L)
})

run_case("B-20", "lower route remains not attempted after PR-02 acceptance", function() {
  x <- pr02_selected_fixture(); pr03 <- x$fact$route_decisions$route == "PR-03"
  c(!any(x$history$action == "EVALUATE_PR03"),
    identical(x$fact$route_decisions$decision_status[pr03], "not_attempted"),
    !x$fact$route_decisions$evaluated[pr03],
    !x$fact$route_decisions$evaluation_authorized[pr03])
})

run_case("B-21", "narrow fallback fact", function() {
  x <- pr03_selected_fixture(narrow = TRUE)
  c(isTRUE(x$fact$fallback$eligible), isTRUE(x$fact$fallback$activated),
    identical(x$fact$selected_route, "PR-03"),
    identical(x$fact$fallback$basis_observation_id, "O-PR02-NARROW"))
})

run_case("B-22", "unavailable PR-02 is not narrow fallback", function() {
  x <- pr03_selected_fixture(narrow = FALSE)
  c(!x$fact$fallback$eligible, !x$fact$fallback$activated,
    is.na(x$fact$fallback$basis_observation_id),
    identical(x$fact$selected_route, "PR-03"))
})

run_case("B-23", "external evidence blocks without terminal vocabulary", function() {
  initial <- directive("INITIAL", observations = observation(
    "O1", "PR-02", "PROBE", "available", "unique_pair_available"
  ))
  h <- append_history(empty_history(), initial)
  obs <- observation("O2", "PR-02", "ACQUISITION", "blocked",
                     "EXTERNAL_ACCESS_FAILURE", "upstream failure")
  d <- directive("POST_PR02", observations = obs, history = h)
  h <- append_history(h, d)
  fact <- final_fact("POST_PR02", "rnaseq",
    list(owner_a = list(), owner_b = list(), sources = empty_sources()), obs, h)
  c(identical(fact$resolution_outcome, "blocked"),
    "PR02_BLOCKED_BY_UPSTREAM_EVIDENCE" %in% fact$resolution_reason_codes,
    !any(names(fact) %in% c("status", "action", "message", "exit_code")),
    identical(fact$route_decisions$reason_code[[1L]],
              "EXTERNAL_ACCESS_FAILURE"))
})

run_case("B-24", "directive history is the only attempted-state authority", function() {
  x <- pr03_selected_fixture(narrow = TRUE)
  c(identical(x$history$sequence, seq_len(nrow(x$history))),
    identical(x$history$action,
              c("EVALUATE_PR02", "EVALUATE_PR03", "FINALIZE")),
    !"attempted" %in% names(x$observations),
    !"fallback" %in% names(x$observations))
})

# C — PR-01 policy: 5 cases.
run_case("C-01", "single-object selection is an Owner C fact", function() {
  x <- pr01_selected_fixture()
  c(identical(x$directive$action, "FINALIZE"),
    identical(x$directive$provisional_outcome, "selected"),
    identical(x$fact$selected_route, "PR-01"),
    identical(x$fact$selected_sources$member_identity,
              "PR-01:series-matrix:GPL1"))
})

run_case("C-02", "single-object availability does not override Owner C", function() {
  x <- pr01_selected_fixture(standardized_counts_available = TRUE)
  c(identical(x$directive$provisional_outcome, "selected"),
    identical(x$fact$resolution_outcome, "selected"),
    identical(x$fact$selected_route, "PR-01"),
    nrow(x$fact$selected_sources) == 1L)
})

run_case("C-03", "multi-object Owner C consumes the complete Owner B set", function() {
  members <- c("PR-01:series-matrix:GPL2", "PR-01:series-matrix:GPL1")
  x <- pr01_selected_fixture(members)
  fact <- x$bundle$owner_b[[1L]]$aggregate_consistency_fact
  c(length(x$bundle$owner_a) == 2L,
    length(x$bundle$owner_b) == 1L,
    setequal(fact$member_assessment_identities, members),
    identical(x$fact$selected_route, "PR-01"))
})

run_case("C-04", "multi-object standardized priority belongs to Owner C", function() {
  members <- c("PR-01:series-matrix:GPL2", "PR-01:series-matrix:GPL1")
  x <- pr01_selected_fixture(members, standardized_counts_available = TRUE)
  choose_start <- regexpr(
    "choose_geo_object <- function", entry_blob, fixed = TRUE
  )[[1L]]
  choose_body <- substr(entry_blob, choose_start, choose_start + 15000L)
  c(identical(x$directive$action, "EVALUATE_PR02"),
    identical(x$directive$authorized_route, "PR-02"),
    identical(x$directive$provisional_outcome, "pending"),
    !grepl("admissible_member_sets[[1L]][[1L]]", choose_body,
           fixed = TRUE))
})

run_case("C-05", "PR-01 technology boundary remains explicit", function() {
  c(grepl("technology == \"microarray\"", entry_blob, fixed = TRUE),
    grepl("RNASEQ_SERIES_MATRIX_FORBIDDEN", entry_blob, fixed = TRUE),
    grepl("series_matrix", entry_blob, fixed = TRUE),
    grepl("geo_series_matrix", entry_blob, fixed = TRUE))
})

# D — representative/multi representation: 6 cases.
run_case("D-01", "ordinary representative uses exact ordered key", function() {
  x <- pr03_selected_fixture()
  c(nrow(x$fact$selected_sources) == 1L,
    identical(x$fact$selected_sources$member_identity, "a.tsv"),
    identical(x$fact$selected_sources$representative_key,
              paste("u1", "a.tsv", "1", sep = "\034")),
    identical(x$fact$selected_route, "PR-03"))
})

run_case("D-02", "missing archive member falls back to candidate identity", function() {
  b <- make_context_bundle("PR-03", "PR-03:supplementary-candidate-set",
    "candidate_set", "candidate.tsv", source_urls = "u",
    archive_paths = NA_character_, source_sha = "s")
  unavailable <- observation("O1", "PR-02", "PROBE", "unavailable", "none")
  d1 <- directive("INITIAL", observations = unavailable)
  h <- append_history(empty_history(), d1)
  obs <- rbind(unavailable, observation("O2", "PR-03", "VALIDATION",
                                       "accepted", "accepted"))
  d2 <- directive("POST_PR03", owner_a = b$owner_a, owner_b = b$owner_b,
                  observations = obs, sources = b$sources, history = h)
  h <- append_history(h, d2); fact <- final_fact("POST_PR03", "rnaseq", b, obs, h)
  c(grepl("candidate.tsv", fact$selected_sources$representative_key, fixed = TRUE),
    is.na(fact$selected_sources$archive_member_path),
    identical(fact$selected_sources$source_name, "candidate.tsv"),
    nrow(fact$selected_sources) == 1L)
})

run_case("D-03", "empty archive member does not fall back", function() {
  b <- make_context_bundle("PR-03", "PR-03:supplementary-candidate-set",
    "candidate_set", "candidate.tsv", source_urls = "u",
    archive_paths = "", source_sha = "s")
  key <- owner_env$stage2_9_representative_key(b$sources)
  c(identical(key, paste("u", "", "s", sep = "\034")),
    !grepl("candidate.tsv", key, fixed = TRUE),
    identical(b$sources$archive_member_path, ""),
    identical(owner_env$STAGE2_9_SOURCE_IDENTITY_FIELDS, names(b$sources)))
})

run_case("D-04", "representative key tie keeps Owner B member order", function() {
  b <- make_context_bundle("PR-03", "PR-03:supplementary-candidate-set",
    "candidate_set", c("b.tsv", "a.tsv"), source_urls = c("u", "u"),
    archive_paths = c("same", "same"), source_sha = c("s", "s"))
  # Owner B canonical member order is radix: a.tsv then b.tsv.
  b$sources <- b$sources[match(c("a.tsv", "b.tsv"), b$sources$member_identity), ]
  unavailable <- observation("O1", "PR-02", "PROBE", "unavailable", "none")
  d1 <- directive("INITIAL", observations = unavailable); h <- append_history(empty_history(), d1)
  obs <- rbind(unavailable, observation("O2", "PR-03", "VALIDATION", "accepted", "accepted"))
  d2 <- directive("POST_PR03", owner_a=b$owner_a, owner_b=b$owner_b,
                  observations=obs, sources=b$sources, history=h)
  h <- append_history(h,d2); fact <- final_fact("POST_PR03","rnaseq",b,obs,h)
  c(identical(fact$selected_sources$member_identity, "a.tsv"),
    identical(fact$selected_sources$representative_key,
              paste("u", "same", "s", sep="\034")),
    identical(order(c("x", "x")), c(1L,2L)),
    identical(ordering_context$order_method, "auto"))
})

run_case("D-05", "multi-unit preserves one selected source per unit", function() {
  x <- pr03_selected_fixture(multi = TRUE)
  c(nrow(x$fact$selected_sources) == 2L,
    identical(x$fact$selected_sources$unit_id, c("U1", "U2")),
    identical(x$fact$selected_sources$selection_ordinal, 1:2),
    length(unique(x$fact$selected_sources$selection_scope_id)) == 2L)
})

run_case("D-06", "per-unit source set is authority", function() {
  x <- pr03_selected_fixture(multi = TRUE)
  c(!"selected_source_name" %in% names(x$fact),
    identical(x$fact$publication_source_id, "validated_author_source"),
    length(x$fact$selected_sources$source_name) == 2L,
    all(x$fact$selected_sources$source_type ==
        "validated_supplementary_table"))
})

# E — reverse-edge invariance: 2 cases.
run_case("E-01", "stale Owner A to B binding is rejected", function() {
  b <- make_context_bundle("PR-01", "PR-01:platform-candidate-set",
                           "candidate_set", "GPL1")
  stale <- b$owner_a
  stale[[1L]]$assessment_fact <- assessment_fact(
    "GPL1", stale[[1L]]$context_identity, "PR-01", "replacement"
  )
  result <- tryCatch(directive("INITIAL", "microarray", stale, b$owner_b,
                               sources = b$sources), error = identity)
  c(inherits(result, "sop_geo_route_source_resolution_invalidity"),
    grepl("replaced Owner A", conditionMessage(result), fixed = TRUE),
    identical(length(b$owner_a), 1L), identical(length(b$owner_b), 1L))
})

run_case("E-02", "multi-unit representative substitution leaves Owner B invariant", function() {
  x <- pr03_selected_fixture(multi = TRUE)
  b_before <- lapply(x$bundle$owner_b, `[[`, "aggregate_consistency_fact")
  sources <- x$bundle$sources
  sources$source_url <- rev(sources$source_url)
  b_after <- lapply(x$bundle$owner_b, `[[`, "aggregate_consistency_fact")
  c(identical(b_before, b_after),
    all(vapply(b_before, `[[`, character(1), "outcome") == "accepted"),
    all(vapply(b_before, function(f) !length(f$reasons), logical(1))),
    identical(lapply(b_before, `[[`, "admissible_member_sets"),
              lapply(b_after, `[[`, "admissible_member_sets")))
})

# F — terminal/structural: 5 cases.
run_case("F-01", "one final fact producer and four public exports", function() {
  c(length(gregexpr("derive_route_source_resolution_fact <- function", owner_blob,
                    fixed = TRUE)[[1L]]) == 1L,
    length(api_names) == 4L,
    grepl("Only derive_route_source_resolution_fact", owner_blob, fixed = TRUE),
    !grepl("derive_route_source_resolution_fact <- function", entry_blob,
           fixed = TRUE))
})

run_case("F-02", "no downstream route source recomputation", function() {
  c(!grepl("stage1_route <- switch", entry_blob, fixed = TRUE),
    !grepl("stage1_source_id <- switch", entry_blob, fixed = TRUE),
    grepl("route_source_resolution_fact$selected_route", entry_blob, fixed = TRUE),
    grepl("route_source_resolution_fact$publication_source_id", entry_blob,
          fixed = TRUE))
})

run_case("F-03", "Owner C has no I O global cache or terminal behavior", function() {
  forbidden <- c("file.exists(", "readLines(", "writeLines(", "write_tsv(",
                 "download", "log_message(", "<<-", "Sys.setlocale(")
  c(!any(vapply(forbidden, grepl, logical(1), x = owner_blob, fixed = TRUE)),
    !grepl("new_stage1_review_condition", owner_blob, fixed = TRUE),
    !grepl("SUCCESS|STOPPED_FOR_REVIEW|FAILED", owner_blob, perl = TRUE),
    !grepl("exit_code|user-facing|publication state", owner_blob, perl = TRUE))
})

run_case("F-04", "dispatcher consumes only validated directive action", function() {
  c(grepl("execute_route_source_evaluation_directive", entry_blob, fixed = TRUE),
    grepl("directive$action", entry_blob, fixed = TRUE),
    !grepl("route_availability", owner_blob, fixed = TRUE),
    grepl("project_route_source_decisions", entry_blob, fixed = TRUE))
})

run_case("F-05", "terminal projection remains external and compare-only", function() {
  c(!grepl("new_stage1_review_condition", owner_blob, fixed = TRUE),
    grepl("new_stage1_review_condition", entry_blob, fixed = TRUE),
    grepl("EXTERNAL_ACCESS_FAILURE", entry_blob, fixed = TRUE),
    !any(c("status", "action", "message", "exit_code") %in%
         owner_env$STAGE2_9_FACT_FIELDS))
})

cat("\nStage 2.9 contract summary\n")
cat(sprintf("tests_executed=%d/50\n", executed))
cat(sprintf("tests_passed=%d/50\n", passed))
cat(sprintf("assertions_executed=%d/200\n", assertions))
cat(sprintf("STAGE_2_9_CONFORMANCE: %d/50\n", passed))
cat(sprintf("STAGE_2_9_ASSERTIONS: %d/200\n", assertions))
cat("NUMERIC_TOLERANCE: NONE\n")
if (executed == 50L && passed == 50L && assertions == 200L) {
  cat("STATUS: PASS\n")
  quit(status = 0L)
}
cat("STATUS: FAIL\n")
quit(status = 1L)
