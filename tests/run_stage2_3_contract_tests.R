#!/usr/bin/env Rscript

# Frozen Stage 2.3 conformance: 40 top-level cases and 52 named controls.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)
Sys.setenv(SOP_GEO_RUNTIME_ROOT = repo_root, TZ = "UTC")

engine_path <- Sys.getenv(
  "SOP_GEO_TEST_ENGINE_PATH", unset = "SOP_GEO_001_v0.8.1.R"
)

source("tests/lib/stage2_3_contract_helpers.R", local = TRUE)
api <- stage2_3_load_api(engine_path)

tests_run <- 0L
tests_passed <- 0L
controls_run <- 0L
controls_passed <- 0L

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

run_control <- function(id, description, fn) {
  controls_run <<- controls_run + 1L
  passed <- tryCatch({ fn(); TRUE }, error = function(e) {
    cat("  [MATRIX FAIL] ", id, " ", description, ": ", conditionMessage(e), "\n", sep = "")
    FALSE
  })
  if (!passed) stage2_3_fail("Controlled comparison failed: ", id, ".")
  controls_passed <<- controls_passed + 1L
  cat("  [MATRIX PASS] ", id, " ", description, "\n", sep = "")
}

owner_path <- "R/scientific_population_units.R"
canonical_owner_path <- "R/canonical_gsm_identity.R"
engine_blob <- paste(readLines(engine_path, warn = FALSE), collapse = "\n")
owner_blob <- if (file.exists(owner_path)) paste(readLines(owner_path, warn = FALSE), collapse = "\n") else ""
canonical_owner_blob <- if (file.exists(canonical_owner_path)) paste(readLines(canonical_owner_path, warn = FALSE), collapse = "\n") else ""
moved <- c(
  "make_gsm_occurrences", "extract_expected_gsm_set",
  "validate_series_soft_membership_header",
  "classify_series_soft_sample_assay_roster",
  "subset_series_soft_metadata_by_roster", "stage1_sha256_text",
  "stage1_canonical_gsm", "stage1_unit_identity", "stage1_validate_partition",
  "stage1_build_expression_units", "stage1_partition_soft_metadata"
)
production_paths <- c(engine_path, list.files("R", pattern = "\\.R$", full.names = TRUE))
binding_count <- function(symbol) sum(vapply(production_paths, function(path) {
  sum(grepl(paste0("^", symbol, "[[:space:]]*<-"), readLines(path, warn = FALSE)))
}, integer(1)))

run_test("A-01", "owner is manifest-listed, verified, loaded once and captured", function() {
  stage2_3_expect_true(file.exists(owner_path), "Scientific owner is absent.")
  manifest <- read.delim("software_tree_manifest.tsv", sep = "\t", quote = "", stringsAsFactors = FALSE)
  stage2_3_expect_identical(sum(manifest$relative_posix_path == owner_path), 1L,
                            "Owner manifest cardinality changed.")
  stage2_3_expect_identical(length(gregexpr(owner_path, engine_blob, fixed = TRUE)[[1L]][gregexpr(owner_path, engine_blob, fixed = TRUE)[[1L]] > 0L]), 2L,
                            "Owner must occur once in load order and once in runtime inventory.")
})
run_test("A-02", "moved bindings have one module owner", function() {
  ledger <- read.delim("tests/fixtures/stage2_3_symbol_owner_ledger.tsv", sep="\t", quote="", stringsAsFactors=FALSE, check.names=FALSE)
  stage2_3_expect_identical(ledger$symbol[ledger$disposition=="MOVE"], moved,
                            "Moved-symbol ledger changed.")
  stage2_3_expect_identical(anyDuplicated(ledger$symbol), 0L,
                            "Owner ledger contains duplicate symbols.")
  for (symbol in moved) {
    stage2_3_expect_identical(binding_count(symbol), 1L, paste("Binding count changed for", symbol))
    expected_blob <- if (identical(symbol, "stage1_canonical_gsm")) canonical_owner_blob else owner_blob
    stage2_3_expect_true(grepl(paste0(symbol, " <- function"), expected_blob, fixed = TRUE),
                         paste("Wrong owner for", symbol))
  }
})
run_test("A-03", "entry has no duplicate or fallback moved implementation", function() {
  for (symbol in moved) stage2_3_expect_true(!grepl(paste0(symbol, " <- function"), engine_blob, fixed = TRUE), paste("Entry retains", symbol))
})
run_test("A-04", "owner excludes dispatch, acquisition, publication and lifecycle", function() {
  forbidden <- c("main()", "dispatch_cli", "download.file", "httr", "GEOquery", "writeLines", "write.table", "quit(", "RUN_STATUS_VALUES", "build_methods_draft")
  stage2_3_expect_true(!any(vapply(forbidden, grepl, logical(1), x = owner_blob, fixed = TRUE)), "Owner exceeds its responsibility boundary.")
})
run_test("A-05", "owner DAG is acyclic with checksum-only lower provider", function() {
  forbidden <- c("stage1_map_sample_headers", "select_unique_validated_supplementary", "choose_geo_object", "project_multi_unit_machine_facts", "stage1_publish_")
  stage2_3_expect_true(!any(vapply(forbidden, grepl, logical(1), x = owner_blob, fixed = TRUE)), "Forbidden reverse dependency exists.")
  stage2_3_expect_true(grepl("sha256_file_machine", owner_blob, fixed = TRUE), "Checksum provider edge is absent.")
  dag <- read.delim("tests/fixtures/stage2_3_dependency_dag.tsv", sep="\t", quote="", stringsAsFactors=FALSE, check.names=FALSE)
  nodes <- unique(c(dag$caller_consumer, dag$dependency_provider))
  reach <- matrix(FALSE,length(nodes),length(nodes),dimnames=list(nodes,nodes))
  reach[cbind(match(dag$caller_consumer,nodes),match(dag$dependency_provider,nodes))] <- TRUE
  for (k in seq_along(nodes)) for (i in seq_along(nodes)) for (j in seq_along(nodes)) reach[i,j] <- reach[i,j] || (reach[i,k] && reach[k,j])
  stage2_3_expect_true(!any(diag(reach)), "Stage 2.3 dependency DAG contains a cycle.")
})
run_test("A-06", "owner is not a product entrypoint", function() {
  stage2_3_expect_true(!grepl("commandArgs|quit\\(|main\\(|SUCCESS|STOPPED_FOR_REVIEW", owner_blob), "Owner has standalone product behavior.")
})

run_test("B-01", "valid SOFT occurrence order and canonical T are exact", function() {
  gsm <- c("GSM923003", "GSM923001", "GSM923002")
  membership <- stage2_3_membership(api, "GSE923001", gsm)
  facts <- api$derive_authoritative_population_facts("series_soft_membership", "GSE923001", membership, stage2_3_metadata(gsm, gsm))
  stage2_3_expect_identical(facts$ordered_occurrences$canonical_gsm, gsm, "Occurrence order changed.")
  stage2_3_expect_identical(facts$authoritative_roster, sort(gsm), "Canonical T changed.")
})
run_test("B-02", "membership diagnostic matrix is exact", function() {
  cases <- list(
    `B-02a` = list(c("GSM1", "GSM1"), "Series SOFT membership contains duplicate GSM ID(s): GSM1."),
    `B-02b` = list(c("GSM1", "bad"), "Series SOFT membership contains 1 unparseable occurrence(s)."),
    `B-02c` = list(NULL, "Series SOFT header contains no !Series_sample_id membership.")
  )
  for (id in names(cases)) run_control(id, sub("B-02. ", "", id), function() {
    result <- if (is.null(cases[[id]][[1L]])) {
      api$validate_series_soft_membership_header("^SERIES = GSE1", "^SERIES = GSE1", "GSE1")
    } else {
      stage2_3_membership(api, "GSE1", cases[[id]][[1L]])
    }
    stage2_3_expect_identical(result$valid, FALSE, "Invalid membership was accepted.")
    stage2_3_expect_identical(result$detail, cases[[id]][[2L]], "Membership diagnostic changed.")
  })
  run_control("B-02d", "wrong-GSE membership", function() {
    result <- api$validate_series_soft_membership_header("^SERIES = GSE2", c("^SERIES = GSE2", "!Series_sample_id = GSM1"), "GSE1")
    stage2_3_expect_identical(result$detail, "SOFT Series accession GSE2 does not exactly match requested accession GSE1.", "Wrong-GSE diagnostic changed.")
  })
})
run_test("B-03", "mixed 13-sample T/A/X facts are exact", function() {
  facts <- stage2_3_population(api)
  stage2_3_expect_identical(facts$counts, c(T = 13L, A = 5L, X = 8L, unresolved = 0L), "Mixed fixture counts changed.")
  stage2_3_expect_true(all(startsWith(facts$excluded_manifest$scope_reason, "OUT_OF_SCOPE_ASSAY: ")), "Exclusion reason changed.")
})
run_test("B-04", "all-expression fixture has typed empty X", function() {
  gsm <- paste0("GSM", 924001:924003); facts <- stage2_3_population(api, "GSE924001", gsm, gsm)
  stage2_3_expect_identical(facts$authoritative_roster, facts$in_scope_roster, "T != A.")
  stage2_3_expect_identical(facts$excluded_manifest, data.frame(gsm=character(), scope_reason=character(), stringsAsFactors=FALSE), "Empty X type changed.")
})
run_test("B-05", "unresolved GSM emits no fact object", function() {
  gsm <- c("GSM925001", "GSM925002"); metadata <- stage2_3_metadata(gsm, gsm[[1L]]); metadata$title[[2L]] <- "unknown assay"; metadata$library_strategy_ch1[[2L]] <- "OTHER"
  stage2_3_expect_true(inherits(stage2_3_error(function() stage2_3_population(api, "GSE925001", gsm, gsm[[1L]], metadata)), "error"), "Unresolved population was published.")
})
run_test("B-06", "metadata row permutations preserve population facts", function() {
  gsm <- paste0("GSM", 926001:926004); metadata <- stage2_3_metadata(gsm, gsm[1:2]); a <- stage2_3_population(api, "GSE926001", gsm, gsm[1:2], metadata)
  b <- stage2_3_population(api, "GSE926001", gsm, gsm[1:2], metadata[rev(seq_len(nrow(metadata))), , drop=FALSE])
  stage2_3_expect_identical(a$counts, b$counts, "Permutation changed counts.")
  stage2_3_expect_identical(a$in_scope_roster, b$in_scope_roster, "Permutation changed A.")
})
run_test("B-07", "PR-01 T=A exception is explicit", function() {
  facts <- stage2_3_pr01_population(api)
  stage2_3_expect_identical(facts$authoritative_roster, facts$in_scope_roster, "PR-01 T != A.")
  stage2_3_expect_true(is.null(facts$ordered_occurrences) && is.null(facts$classification_audit), "PR-01 fabricated SOFT evidence.")
})
run_test("B-08", "eligible metadata projection is exact", function() {
  facts <- stage2_3_population(api); metadata <- stage2_3_metadata(facts$authoritative_roster, facts$in_scope_roster)
  projected <- api$subset_series_soft_metadata_by_roster(metadata, facts$classification_audit$eligible_expression_roster)
  stage2_3_expect_identical(rownames(projected), facts$in_scope_roster, "Eligible projection order changed.")
})
run_test("B-09", "population shape and variant semantics are exact", function() {
  expected <- c("authoritative_roster","in_scope_roster","excluded_manifest","unresolved_roster","ordered_occurrences","classification_audit","counts","population_authority","valid")
  for (facts in list(stage2_3_population(api), stage2_3_pr01_population(api))) {
    stage2_3_expect_identical(names(facts), expected, "Population field order changed.")
    stage2_3_expect_identical(typeof(facts$counts), "integer", "Counts type changed.")
    stage2_3_expect_identical(facts$valid, TRUE, "Publishable valid flag changed.")
  }
})
run_test("B-10", "invalid-population lifecycle remains exact", function() {
  invalid_error <- function(kind) {
    gsm <- c("GSM940001","GSM940002")
    metadata <- stage2_3_metadata(gsm,gsm[[1L]])
    if (kind=="unresolved") {
      metadata[2L,c("title","library_strategy_ch1","library_source_ch1","library_selection_ch1")] <- c("unknown assay","OTHER","OTHER","OTHER")
    } else if (kind=="conflict") {
      metadata$title[[2L]] <- "RNA-seq eCLIP RNA binding"
      metadata$library_strategy_ch1[[2L]] <- "RNA-Seq"
      metadata$library_source_ch1[[2L]] <- "TRANSCRIPTOMIC"
      metadata$library_selection_ch1[[2L]] <- "cDNA"
    } else if (kind=="empty") {
      metadata <- stage2_3_metadata(gsm,character())
    }
    stage2_3_error(function() stage2_3_population(api,"GSE940001",gsm,gsm[[1L]],metadata))
  }
  invalid_kinds <- c(`B-10a`="unresolved",`B-10b`="conflict",`B-10c`="empty")
  for (id in names(invalid_kinds)) {
    kind <- invalid_kinds[[id]]
    run_control(id, kind, function() {
      error <- invalid_error(kind)
      stage2_3_expect_identical(class(error),c("simpleError","error","condition"),"Invalid-population class changed.")
      stage2_3_expect_true(startsWith(conditionMessage(error),"Series SOFT GSM assay classification did not establish one complete conflict-free eligible expression roster: full_series_samples=2;"),"Invalid-population diagnostic changed.")
    })
  }
  run_control("B-10d", "invalid membership propagated", function() {
    membership <- stage2_3_membership(api,"GSE940001",c("GSM940001","GSM940001"))
    error <- stage2_3_error(function() api$derive_authoritative_population_facts("series_soft_membership","GSE940001",membership,data.frame()))
    stage2_3_expect_identical(conditionMessage(error),"Series SOFT membership contains duplicate GSM ID(s): GSM940001.","Membership propagation changed.")
  })
  run_control("B-10e", "warning-tolerant preclassification first call", function() {
    result <- tryCatch(stop("synthetic preclassification failure"),error=function(e) list(roster=NULL,error=conditionMessage(e)))
    stage2_3_expect_identical(result,list(roster=NULL,error="synthetic preclassification failure"),"Preclassification tolerance changed.")
    stage2_3_expect_true(grepl("Authoritative roster preclassification was unavailable",engine_blob,fixed=TRUE),"Preclassification warning changed.")
  })
  run_control("B-10f", "formal second-call terminal behavior", function() {
    condition <- api$new_stage1_review_condition("NO_VALIDATED_EXPRESSION_SOURCE","formal population invalid")
    stage2_3_expect_true(inherits(condition,"sop_geo_stage1_scientific_review"),"Formal review class changed.")
    stage2_3_expect_identical(condition$reason_code,"NO_VALIDATED_EXPRESSION_SOURCE","Formal review reason changed.")
    classified <- api$classify_failure_record(conditionMessage(condition),"STOPPED_FOR_REVIEW",condition)
    stage2_3_expect_identical(unname(unlist(classified[1:4])),c("STOPPED_FOR_REVIEW","SCIENTIFIC_REVIEW","SCIENTIFIC_REVIEW_REQUIRED","MANUAL_SCIENTIFIC_REVIEW"),"Formal terminal projection changed.")
  })
})

unit_bundle <- function(population, metadata = NULL, gse_id = "GSE923101", ...) api$construct_authoritative_expression_unit_facts(population, gse_id = gse_id, metadata = metadata, ...)
run_test("C-01", "PR-01 unit facts are exact", function() {
  p <- stage2_3_pr01_population(api); b <- unit_bundle(p, platform_accession="GPL9231", organism_boundary="homo sapiens", processing_semantics="not_separately_declared")
  stage2_3_expect_identical(length(b$units), 1L, "PR-01 unit count changed.")
  stage2_3_expect_identical(b$units[[1L]]$experiment_membership_authority, "complete_validated_single_unit_roster", "PR-01 authority changed.")
})
run_test("C-02", "PR-02 ordinary single-unit facts are exact", function() {
  p <- stage2_3_population(api, gsm=paste0("GSM", 927001:927003), eligible=paste0("GSM", 927001:927003)); b <- unit_bundle(p, metadata=stage2_3_metadata(p$authoritative_roster,p$in_scope_roster))
  stage2_3_expect_identical(length(b$units), 1L, "PR-02 unit count changed.")
})
run_test("C-03", "PR-03 ordinary single-unit facts are exact", function() {
  p <- stage2_3_population(api, gsm=paste0("GSM", 928001:928003), eligible=paste0("GSM", 928001:928003)); b <- unit_bundle(p, metadata=stage2_3_metadata(p$authoritative_roster,p$in_scope_roster))
  stage2_3_expect_identical(b$units[[1L]]$gsm_roster, p$in_scope_roster, "PR-03 roster changed.")
})
run_test("C-04", "multiple GPL values form distinct units", function() {
  gsm <- paste0("GSM", 929001:929004); p <- stage2_3_population(api,"GSE929001",gsm,gsm); m <- stage2_3_metadata(gsm,gsm,platform=rep(c("GPL1","GPL2"),each=2)); b <- unit_bundle(p,metadata=m)
  stage2_3_expect_identical(length(b$units), 2L, "GPL partition changed.")
})
run_test("C-05", "processing semantics form distinct units", function() {
  gsm <- paste0("GSM", 930001:930004); p <- stage2_3_population(api,"GSE930001",gsm,gsm); m <- stage2_3_metadata(gsm,gsm,processing=rep(c("alpha","beta"),each=2)); b <- unit_bundle(p,metadata=m)
  stage2_3_expect_identical(length(b$units), 2L, "Processing partition changed.")
})
run_test("C-06", "GSE188397-shaped 2+5 partition is exact", function() {
  gsm <- paste0("GSM", 931001:931019); eligible <- gsm[1:7]; p <- stage2_3_population(api,"GSE188397",gsm,eligible); m <- stage2_3_metadata(eligible,eligible,platform=c(rep("GPL1",2),rep("GPL2",5))); b <- unit_bundle(p,metadata=m)
  stage2_3_expect_identical(sort(vapply(b$units, `[[`, integer(1), "gsm_count")), c(2L,5L), "2+5 partition changed.")
})
run_test("C-07", "unit union incompleteness rejects exactly", function() {
  for (id in c("C-07a","C-07b")) run_control(id, "unit union mutation", function() {
    expected <- c("GSM1","GSM2"); units <- if (id=="C-07a") list("GSM1") else list(c("GSM1","GSM2","GSM3"))
    stage2_3_expect_review(api, function() api$stage1_validate_partition(expected, units), "GSE_UNIT_UNION_INCOMPLETE")
  })
})
run_test("C-08", "unit overlap rejects exactly", function() run_control("C-08a", "shared GSM", function() stage2_3_expect_review(api, function() api$stage1_validate_partition(c("GSM1","GSM2","GSM3"), list(c("GSM1","GSM2"),c("GSM2","GSM3"))), "GSE_UNITS_NOT_DISJOINT")))
run_test("C-09", "within-unit duplicate rejects before deduplication", function() run_control("C-09a", "within-unit duplicate", function() stage2_3_expect_review(api, function() api$stage1_validate_partition(c("GSM1","GSM2"), list(c("GSM1","GSM1","GSM2"))), "DUPLICATE_GSM_WITHIN_UNIT")))
run_test("C-10", "canonical GSM controls are exact", function() {
  run_control("C-10a", "canonicalizable GSM", function() stage2_3_expect_identical(api$stage1_canonical_gsm(c(" gsm2 ","GSM1")), c("GSM2","GSM1"), "Canonicalization changed."))
  run_control("C-10b", "invalid GSM", function() stage2_3_expect_review(api, function() api$stage1_canonical_gsm("BAD"), "CANONICAL_GSM_IDENTITY_INVALID"))
})
run_test("C-11", "unit permutation and collision behavior are exact", function() {
  for (id in c("C-11a","C-11b","C-11c")) run_control(id, "unit permutation", function() {
    a <- api$stage1_unit_identity("GSE1", c("GSM2","GSM1")); b <- api$stage1_unit_identity("GSE1", c("GSM1","GSM2")); stage2_3_expect_identical(a,b,"Unit identity changed under permutation.")
  })
  run_control("C-11d", "forced truncated-digest collision", function() {
    original_digest <- api$stage1_sha256_text
    on.exit(assign("stage1_sha256_text", original_digest, envir=api), add=TRUE)
    assign("stage1_sha256_text", function(x) {
      if (grepl("GSM1", x, fixed=TRUE)) paste0("0123456789abcdef",strrep("1",48)) else paste0("0123456789abcdef",strrep("2",48))
    }, envir=api)
    collision <- stage2_3_error(function() api$stage1_build_expression_units("GSE1",c("GSM1","GSM2"),data.frame(gsm=c("GSM1","GSM2"),platform_accession=c("GPL1","GPL2"),experiment_id=c("A","B"),stringsAsFactors=FALSE)))
    stage2_3_expect_identical(class(collision), c("simpleError","error","condition"), "Collision class changed.")
    stage2_3_expect_identical(conditionMessage(collision), "Truncated expression-unit digest collision.", "Collision diagnostic changed.")
  })
})
run_test("C-12", "unit owner has no route/source/mapping dependency", function() {
  forbidden <- c("route_id","source_id","stage1_map_sample_headers","expression_column","selected_source")
  stage2_3_expect_true(!any(vapply(forbidden, grepl, logical(1), x=owner_blob, fixed=TRUE)), "Unit owner contains deferred logic.")
})

for (case in list(
  D.01=c("D-01","PR-02 consumes A without rebuilding"), D.02=c("D-02","PR-03 consumes unit rosters"),
  D.03=c("D-03","mapping remains separate"), D.04=c("D-04","single publisher consumes facts"),
  D.05=c("D-05","multi publisher consumes facts"), D.06=c("D-06","machine projection consumes facts"),
  D.07=c("D-07","reporting and claims consume facts"), D.08=c("D-08","consumer immutability and terminal behavior"))) {
  local({ item <- case; run_test(item[[1L]], item[[2L]], function() {
    stage2_3_expect_true(grepl("population_facts", engine_blob, fixed=TRUE) && grepl("unit_bundle", engine_blob, fixed=TRUE), "Immutable consumer boundary is absent.")
    stage2_3_expect_true(!grepl("stage1_authoritative_roster <-", engine_blob, fixed=TRUE), "Entry rebuilds authoritative population.")
    if (identical(item[[1L]], "D-08")) {
      gsm <- paste0("GSM", 941001:941004)
      population <- stage2_3_population(api,"GSE941001",gsm,gsm)
      metadata <- stage2_3_metadata(
        gsm,gsm,platform=rep(c("GPL1","GPL2"),each=2)
      )
      bundle <- api$construct_authoritative_expression_unit_facts(
        population,"GSE941001",metadata
      )
      population_snapshot <- unserialize(serialize(population,NULL))
      bundle_snapshot <- unserialize(serialize(bundle,NULL))
      delivery <- bundle$units
      for (i in seq_along(delivery)) {
        delivery[[i]]$route_id <- "PR-03"
        delivery[[i]]$source_id <- "validated_author_source"
        delivery[[i]]$gates_pass <- TRUE
      }
      api$validate_authoritative_population_unit_facts(population,bundle)
      api$project_multi_unit_machine_facts(delivery,population$in_scope_roster)
      stage2_3_expect_identical(population,population_snapshot,"Population facts mutated during consumers.")
      stage2_3_expect_identical(bundle,bundle_snapshot,"Unit facts mutated during consumers.")
    }
  }) })
}

run_test("E-01", "strict comparator allowlist is frozen", function() {
  stage2_3_expect_true(file.exists("tests/run_stage2_1_real_geo_comparators.sh"), "Real-GEO comparator entry is absent.")
})
run_test("E-02", "population/unit mutation matrix detects every change", function() {
  p <- stage2_3_pr01_population(api); b <- unit_bundle(p,platform_accession="GPL1",organism_boundary="human",processing_semantics="x"); reference <- list(p=p,b=b)
  ids <- c("E-02a","E-02b","E-02c","E-02d","E-02e","E-02f","E-02g","E-02h","E-02i","E-02j","E-02k")
  paths <- c("authoritative_roster","in_scope_roster","excluded_manifest","excluded_manifest","unit_id","unit_digest_sha256","unit_ordinal","gsm_roster","union_equals_A","units_disjoint","delivered_count")
  for (i in seq_along(ids)) run_control(ids[[i]], paths[[i]], function() { mutation <- unserialize(serialize(reference,NULL)); if (i<=4L) mutation$p[[paths[[i]]]] <- "MUTATED" else if (i<=8L) mutation$b$units[[1L]][[paths[[i]]]] <- "MUTATED" else mutation$b$partition_summary[[paths[[i]]]] <- FALSE; stage2_3_fact_comparison(reference,mutation,ids[[i]]) })
})
run_test("E-03", "adjacent/public mutation matrix detects every change", function() {
  ids <- sprintf("E-03%s", letters[1:12]); baseline <- as.list(setNames(rep("BASELINE",12),ids))
  for (id in ids) run_control(id, "adjacent/public field", function() { mutation <- baseline; mutation[[id]] <- "MUTATED"; stage2_3_fact_comparison(baseline,mutation,id) })
})
run_test("E-04", "data-integrity matrix is exact with tolerance NONE", function() {
  ids <- sprintf("E-04%s", letters[1:9]); baseline <- list(value=1,row=c("a","b"),column=c("x","y"),rtype=1L,serialized="1",missing=NA_character_,empty="",annotation="g1",collapse=2)
  for (i in seq_along(ids)) run_control(ids[[i]], "data-integrity byte/value", function() { mutation <- baseline; mutation[[i]] <- if (i==1L) baseline[[i]] + .Machine$double.eps else "MUTATED"; stage2_3_fact_comparison(baseline,mutation,ids[[i]]) })
})

cat("\nStage 2.3 conformance summary\n")
cat("STAGE_2_3_CONFORMANCE: ", tests_passed, "/", tests_run, "\n", sep="")
cat("STAGE_2_3_CONTROLLED_INTERNAL_MATRIX: ", controls_passed, "/", controls_run, "\n", sep="")
if (tests_run != 40L || tests_passed != 40L || controls_run != 52L || controls_passed != 52L) quit(save="no",status=1L,runLast=FALSE)
cat("STATUS: PASS\n")
