#!/usr/bin/env Rscript
args <- commandArgs(trailingOnly = TRUE)
root <- "."
write_report <- NA_character_
if (length(args)) {
  i <- 1L
  while (i <= length(args)) {
    if (args[i] == "--root") { root <- args[i + 1L]; i <- i + 2L; next }
    if (args[i] == "--write-report") { write_report <- args[i + 1L]; i <- i + 2L; next }
    stop("unknown argument: ", args[i])
  }
}
root <- normalizePath(root, mustWork = TRUE)
source(file.path(root, "scripts/register_lib.R"), local = TRUE)

copy_test_root <- function(source_root) {
  target <- tempfile("stage3b-register-fixture-")
  dir.create(target, recursive = TRUE)
  fixed <- c(
    "README.md", "docs/README.md", "docs/software_tree_identity_v1.md",
    "docs/local_cli_guide.md", "docs/installation_contract_v1.md", "tests/README.md",
    "VERSION", "SOP_GEO_001_v1.0.0.R", "software_tree_manifest.tsv",
    "validation/v1.0.0_stage8_6_six_domain_rc_audit.md",
    "validation/v1.0.0_stage8_7_formal_release_identity.md",
    "scripts/register_lib.R", "scripts/validate_register.R",
    "scripts/create_register_snapshot.R"
  )
  register_files <- list.files(file.path(source_root, "register"), recursive = TRUE,
                               full.names = FALSE, all.files = TRUE, no.. = TRUE)
  paths <- c(fixed, file.path("register", register_files))
  for (rel in paths) {
    src <- file.path(source_root, rel)
    dst <- file.path(target, rel)
    dir.create(dirname(dst), recursive = TRUE, showWarnings = FALSE)
    if (!file.copy(src, dst, overwrite = FALSE, copy.mode = TRUE)) stop("copy failed: ", rel)
  }
  target
}

mutate_tsv <- function(test_root, rel, fun) {
  path <- file.path(test_root, rel)
  x <- register_read_tsv(path)
  register_write_tsv(fun(x), path)
}

replace_raw <- function(test_root, rel, fun) {
  path <- file.path(test_root, rel)
  bytes <- register_read_raw(path)
  con <- file(path, open = "wb")
  on.exit(close(con), add = TRUE)
  writeBin(fun(bytes), con)
}

run_validator <- function(test_root) {
  output <- suppressWarnings(system2(
    "Rscript",
    c("--vanilla", file.path(test_root, "scripts/validate_register.R"), "--root", test_root),
    stdout = TRUE, stderr = TRUE
  ))
  status <- attr(output, "status")
  if (is.null(status)) status <- 0L
  parts <- strsplit(output, "\t", fixed = TRUE)
  parsed <- parts[vapply(parts, length, integer(1L)) >= 2L]
  failed <- unique(vapply(parsed, function(x) if (x[2L] == "FAIL") x[1L] else NA_character_,
                          character(1L)))
  list(status = as.integer(status), output = output,
       failed = sort(failed[!is.na(failed) & failed != "OVERALL"], method = "radix"))
}

run_creator <- function(test_root) {
  output <- suppressWarnings(system2(
    "Rscript",
    c("--vanilla", file.path(test_root, "scripts/create_register_snapshot.R"), "--root", test_root),
    stdout = TRUE, stderr = TRUE
  ))
  status <- attr(output, "status")
  if (is.null(status)) status <- 0L
  matches <- regmatches(output, gregexpr("REGISTER_ERROR\\[[A-Z0-9_]+\\]", output))
  codes <- unique(sub("\\]$", "", sub("^REGISTER_ERROR\\[", "",
    unlist(matches, use.names = FALSE))))
  list(status = as.integer(status), output = output,
       failed = sort(codes[nzchar(codes)], method = "radix"))
}

sync_manifest_report_binding <- function(test_root) {
  report_path <- file.path(test_root, "register/validation/register_validation.tsv")
  report_bytes <- register_read_raw(report_path)
  manifest_rel <- file.path("register/snapshots", register_snapshot_id(test_root), "snapshot_manifest.tsv")
  mutate_tsv(test_root, manifest_rel, function(x) {
    x$validation_report_sha256 <- register_sha256_raw(report_bytes)
    x$validation_report_size_bytes <- as.character(length(report_bytes))
    x
  })
}

case <- function(id, target, mutate, exclusive = FALSE, forbidden = character()) {
  list(id = id, target = target, mutate = mutate, exclusive = exclusive, forbidden = forbidden)
}

negative_cases <- list(
  case("NEG_MISSING_DENOMINATOR_CELL", "DENOMINATOR_29", function(r) {
    mutate_tsv(r, "register/records/capabilities.tsv", function(x) x[x$capability_id != "CAP-TERM-001", , drop = FALSE])
  }),
  case("NEG_DUPLICATE_OWNER", "DUPLICATE_OWNER", function(r) {
    mutate_tsv(r, "register/records/authority_refs.tsv", function(x) { x$canonical_fact_key[2L] <- x$canonical_fact_key[1L]; x })
  }),
  case("NEG_DUPLICATE_ID", "DUPLICATE_ID", function(r) {
    mutate_tsv(r, "register/records/evidence.tsv", function(x) { x$evidence_id[2L] <- x$evidence_id[1L]; x })
  }),
  case("NEG_DUPLICATE_CELL", "DUPLICATE_CELL", function(r) {
    mutate_tsv(r, "register/records/capabilities.tsv", function(x) { x$cell_key[2L] <- x$cell_key[1L]; x })
  }),
  case("NEG_DUPLICATE_EXCLUSION_AXIS", "DUPLICATE_EXCLUSION_AXIS", function(r) {
    mutate_tsv(r, "register/records/exclusions.tsv", function(x) { x$axis_key[2L] <- x$axis_key[1L]; x })
  }),
  case("NEG_INVALID_REFERENCE", "REFERENCES", function(r) {
    mutate_tsv(r, "register/records/capabilities.tsv", function(x) { x$science_authority_id[1L] <- "AUTH-UNKNOWN"; x })
  }),
  case("NEG_ILLEGAL_STATUS_COMBINATION", "ILLEGAL_STATUS_COMBINATION", function(r) {
    mutate_tsv(r, "register/records/capabilities.tsv", function(x) { x$support_disposition[x$capability_id == "CAP-SRC-006"] <- "SUPPORTED"; x })
  }),
  case("NEG_CLAIM_OVERREACH", "CLAIM_INTERSECTION", function(r) {
    mutate_tsv(r, "register/records/claims.tsv", function(x) { x$claim_state[x$claim_id == "CLM-S2-LINUX"] <- "ALLOWED"; x })
  }),
  case("NEG_READY_CLAIM", "V1_READY_PROHIBITED", function(r) {
    mutate_tsv(r, "register/records/claims.tsv", function(x) {
      x$statement[x$claim_id == "CLM-DEV-V100-READINESS"] <- "READY_FOR_V1_0"
      x
    })
  }),
  case("NEG_CURRENT_CANDIDATE_COMMIT", "CURRENT_CANDIDATE_BINDING", function(r) {
    mutate_tsv(r, "register/records/artifact_refs.tsv", function(x) {
      x$git_commit[x$artifact_id == "ART-DEV-V100-PRERC"] <- strrep("0", 40L); x
    })
  }),
  case("NEG_CURRENT_RUNTIME_IDENTITY", "CURRENT_CANDIDATE_BINDING", function(r) {
    mutate_tsv(r, "register/records/artifact_refs.tsv", function(x) {
      x$runtime_manifest_sha256[x$artifact_id == "ART-DEV-V100-PRERC"] <- strrep("1", 64L); x
    })
  }),
  case("NEG_CURRENT_ARCHIVE_IDENTITY", "CURRENT_CANDIDATE_BINDING", function(r) {
    mutate_tsv(r, "register/records/artifact_refs.tsv", function(x) {
      x$file_sha256[x$artifact_id == "ART-DEV-V100-WSL-ARCHIVE"] <- strrep("2", 64L); x
    })
  }),
  case("NEG_CURRENT_RC_AUDIT_REPORT", "CURRENT_CANDIDATE_BINDING", function(r) {
    mutate_tsv(r, "register/records/artifact_refs.tsv", function(x) {
      x$file_sha256[x$artifact_id == "ART-DOC-V100-RC-AUDIT"] <- strrep("3", 64L); x
    })
  }),
  case("NEG_DEV_CANDIDATE_FALSE_ACCEPTANCE", "CURRENT_CANDIDATE_BINDING", function(r) {
    mutate_tsv(r, "register/records/relations.tsv", function(x) {
      row <- data.frame(
        relation_id = "REL-ART-FORGED-V100-ACCEPTANCE",
        relation_type = "ARTIFACT_ACCEPTED_BY_AUTHORITY",
        from_id = "ART-DEV-V100-PRERC",
        to_id = "AUTH-STAGE3-SEAM-ACCEPTANCE", required = "YES",
        stringsAsFactors = FALSE
      )
      x <- rbind(x, row)
      x[order(x$relation_id, method = "radix"), , drop = FALSE]
    })
  }),
  case("NEG_CURRENT_CANDIDATE_FALLBACK_STAGE2", "CURRENT_CANDIDATE_BINDING", function(r) {
    mutate_tsv(r, "register/control/register_control.tsv", function(x) {
      x$candidate_artifact_id <- "ART-STAGE2-10"; x
    })
  }),
  case("NEG_CURRENT_CANDIDATE_OLD_AUTHORITY", "CURRENT_CANDIDATE_BINDING", function(r) {
    mutate_tsv(r, "register/records/relations.tsv", function(x) {
      x$to_id[x$relation_id == "REL-ART-AUTH-V100-001"] <- "AUTH-PI-V090-BOOTSTRAP"; x
    })
  }),
  case("NEG_CURRENT_REGISTER_OLD_PROVENANCE", "CURRENT_CANDIDATE_BINDING", function(r) {
    mutate_tsv(r, "register/control/register_control.tsv", function(x) {
      x$register_revision_id <- "S3R-REV-20260812-06"
      x$review_cutoff <- "2026-08-12"
      x$pi_decision_id <- "AUTH-PI-V090-BOOTSTRAP"
      x
    })
  }),
  case("NEG_SEAM_ACCEPTANCE_AUTHORITY_POINTS_TO_REPORT", "SEAM_ACCEPTANCE_AUTHORITY_BINDING", function(r) {
    mutate_tsv(r, "register/records/authority_refs.tsv", function(x) {
      x$artifact_id[x$authority_id == "AUTH-STAGE3-SEAM-ACCEPTANCE"] <- "ART-DOC-STAGE3-SEAM"; x
    })
  }),
  case("NEG_CANDIDATE_ACCEPTED_BY_UNRELATED_ACCEPTED_AUTHORITY", "STAGE3_ACCEPTED_CHECKPOINT_INVARIANT", function(r) {
    mutate_tsv(r, "register/records/relations.tsv", function(x) {
      x$to_id[x$relation_id == "REL-ART-AUTH-001"] <- "AUTH-PI-STAGE3B"; x
    })
  }),
  case("NEG_EVIDENCE_ACCEPTED_BY_UNRELATED_ACCEPTED_AUTHORITY", "SEAM_EVIDENCE_ACCEPTANCE_BINDING", function(r) {
    mutate_tsv(r, "register/records/relations.tsv", function(x) {
      x$to_id[x$relation_id == "REL-EVD-AUTH-S3-001"] <- "AUTH-PI-STAGE3B"; x
    })
  }),
  case("NEG_REAL_EVIDENCE_USES_PI_DECISION_AS_ORACLE", "SEAM_EVIDENCE_ORACLE_BINDING", function(r) {
    mutate_tsv(r, "register/records/evidence.tsv", function(x) {
      x$oracle_authority_id[x$evidence_id == "EVD-S3-REAL-EXACT"] <- "AUTH-STAGE3-SEAM-ACCEPTANCE"; x
    })
  }),
  case("NEG_SEAM_EVIDENCE_USES_PI_DECISION_AS_ORACLE", "SEAM_EVIDENCE_ORACLE_BINDING", function(r) {
    mutate_tsv(r, "register/records/evidence.tsv", function(x) {
      x$oracle_authority_id[x$evidence_id == "EVD-S3-SEAM-TARGETED"] <- "AUTH-STAGE3-SEAM-ACCEPTANCE"; x
    })
  }),
  case("NEG_GAP001_DEFERRED", "GAP_001_RECONCILIATION", function(r) {
    mutate_tsv(r, "register/records/gaps.tsv", function(x) {
      i <- x$gap_id == "GAP-001"
      x$gap_state[i] <- "DEFERRED"
      x$disposition[i] <- "DEFERRED_FOR_SEPARATE_AUTHORIZATION_AFTER_STAGE_3B"
      x
    })
  }),
  case("NEG_GAP001_BLOCKS_STAGE3", "GAP_001_RECONCILIATION", function(r) {
    mutate_tsv(r, "register/records/gaps.tsv", function(x) {
      x$stage3_impact[x$gap_id == "GAP-001"] <- "BLOCKS_STAGE3_OVERALL"; x
    })
  }),
  case("NEG_GAP001_DELETED", "GAP_001_RECONCILIATION", function(r) {
    mutate_tsv(r, "register/records/gaps.tsv", function(x) x[x$gap_id != "GAP-001", , drop = FALSE])
  }),
  case("NEG_SEAM_EVIDENCE_OLD_ARTIFACT", "GAP_001_RECONCILIATION", function(r) {
    mutate_tsv(r, "register/records/evidence.tsv", function(x) {
      x$artifact_id[x$evidence_id == "EVD-S3-SEAM-TARGETED"] <- "ART-STAGE2-10"; x
    })
  }),
  case("NEG_CURRENT_CLAIM_OLD_ARTIFACT", "CURRENT_CLAIM_ARTIFACT_BINDING", function(r) {
    mutate_tsv(r, "register/records/claims.tsv", function(x) {
      x$artifact_id[x$claim_id == "CLM-DEV-V100-READINESS"] <- "ART-STAGE3-SEAM-ACCEPTED"; x
    })
  }),
  case("NEG_FROZEN_PRIOR_SNAPSHOT_MUTATION", "PRIOR_SNAPSHOT_IMMUTABILITY", function(r) {
    control <- register_read_tsv(file.path(r, "register/control/register_control.tsv"))
    id <- strsplit(control$frozen_prior_snapshot_ids[[1L]], ";", fixed = TRUE)[[1L]][1L]
    rel <- file.path("register/snapshots", id, "snapshot_manifest.tsv")
    mutate_tsv(r, rel, function(x) { x$pi_acceptance_state[1L] <- "ACCEPTED"; x })
  }),
  case("NEG_PLATFORM_CROSS_ARTIFACT", "PLATFORM_ARTIFACT_BINDING", function(r) {
    mutate_tsv(r, "register/records/platform_qualification.tsv", function(x) {
      x$artifact_id[x$platform_id == "PLAT-FORMAL-MAC"] <- "ART-FORMAL-V080"; x
    })
  }),
  case("NEG_PLATFORM_CROSS_OS", "PLATFORM_OS_BINDING", function(r) {
    mutate_tsv(r, "register/records/platform_qualification.tsv", function(x) {
      x$os_class[x$platform_id == "PLAT-FORMAL-MAC"] <- "WSL"; x
    })
  }),
  case("NEG_PLATFORM_CROSS_ARCHITECTURE", "PLATFORM_ARCHITECTURE_BINDING", function(r) {
    mutate_tsv(r, "register/records/platform_qualification.tsv", function(x) {
      x$architecture[x$platform_id == "PLAT-FORMAL-MAC"] <- "x86_64"; x
    })
  }),
  case("NEG_PLATFORM_CROSS_RUNTIME_ROLE", "PLATFORM_RUNTIME_ROLE_BINDING", function(r) {
    mutate_tsv(r, "register/records/platform_qualification.tsv", function(x) {
      x$runtime_role[x$platform_id == "PLAT-FORMAL-MAC"] <- "CURRENT_SOURCE_SCIENCE"; x
    })
  }),
  case("NEG_INHERITED_EQUIVALENCE_RELATION", "INHERITED_EQUIVALENCE_ARTIFACT_ONLY", function(r) {
    mutate_tsv(r, "register/records/relations.tsv", function(x) x[x$relation_id != "REL-EQUIV-001", , drop = FALSE])
  }),
  case("NEG_REQUIRED_RELATION", "CAPABILITY_EVIDENCE_CARDINALITY", function(r) {
    mutate_tsv(r, "register/records/relations.tsv", function(x) x[x$relation_id != "REL-CAP-EVD-001", , drop = FALSE])
  }),
  case("NEG_ORPHAN_REQUIRED_RECORD", "EVIDENCE_PARTICIPATION", function(r) {
    mutate_tsv(r, "register/records/evidence.tsv", function(x) {
      orphan <- x[x$evidence_id == "EVD-S2-CURRENT-SOURCE", , drop = FALSE]
      orphan$evidence_id <- "EVD-ZZZ-ORPHAN"
      rbind(x, orphan)
    })
  }),
  case("NEG_OWNER_EDGE_A_B", "OWNER_EDGE_A_B_REQUIRED", function(r) {
    mutate_tsv(r, "register/records/relations.tsv", function(x) x[x$relation_id != "REL-OWNER-001", , drop = FALSE])
  }),
  case("NEG_OWNER_EDGE_B_C", "OWNER_EDGE_B_C_REQUIRED", function(r) {
    mutate_tsv(r, "register/records/relations.tsv", function(x) x[x$relation_id != "REL-OWNER-002", , drop = FALSE])
  }),
  case("NEG_OWNER_EDGE_C_D", "OWNER_EDGE_C_D_REQUIRED", function(r) {
    mutate_tsv(r, "register/records/relations.tsv", function(x) x[x$relation_id != "REL-OWNER-003", , drop = FALSE])
  }),
  case("NEG_CURRENT_VIEW_DRIFT", "GENERATED_CURRENT_DRIFT", function(r) {
    path <- file.path(r, "README.md")
    lines <- readLines(path, warn = FALSE, encoding = "UTF-8")
    i <- grep("^Canonical current facts:", lines)[1L]
    lines[i] <- paste(lines[i], "DRIFT")
    register_write_lines(lines, path)
  }),
  case("NEG_CANONICAL_CONTENT_DRIFT", "GENERATED_CURRENT_DRIFT", function(r) {
    mutate_tsv(r, "register/records/authority_refs.tsv", function(x) {
      x$locator[x$authority_id == "AUTH-CLI"] <- "R/cli_contract.R exact changed locator"; x
    })
  }),
  case("NEG_RAW_NUL", "RAW_NUL", function(r) {
    replace_raw(r, "register/records/exclusions.tsv", function(x) c(x[-length(x)], as.raw(0L), x[length(x)]))
  }),
  case("NEG_RAW_CR", "RAW_CR", function(r) {
    replace_raw(r, "register/records/exclusions.tsv", function(x) c(x[-length(x)], as.raw(13L), x[length(x)]))
  }),
  case("NEG_RAW_C0_CONTROL", "RAW_C0_CONTROL", function(r) {
    replace_raw(r, "register/records/exclusions.tsv", function(x) c(x[-length(x)], as.raw(1L), x[length(x)]))
  }),
  case("NEG_RAW_DEL", "RAW_DEL", function(r) {
    replace_raw(r, "register/records/exclusions.tsv", function(x) c(x[-length(x)], as.raw(127L), x[length(x)]))
  }),
  case("NEG_RAW_INVALID_UTF8", "RAW_UTF8", function(r) {
    replace_raw(r, "register/records/exclusions.tsv", function(x) c(x[-length(x)], as.raw(c(195L, 40L)), x[length(x)]))
  }),
  case("NEG_RAW_UTF8_BOM", "RAW_BOM", function(r) {
    replace_raw(r, "register/records/exclusions.tsv", function(x) c(as.raw(c(239L, 187L, 191L)), x))
  }),
  case("NEG_STALE_FOREIGN_COMPLETE_REPORT", "VALIDATION_REPORT_EXPECTED_BYTES", function(r) {
    snapshot_dirs <- list.dirs(file.path(r, "register/snapshots"), recursive = FALSE, full.names = TRUE)
    current <- file.path(r, "register/snapshots", register_snapshot_id(r))
    prior <- sort(setdiff(snapshot_dirs, current), method = "radix")
    prior_manifest <- register_read_tsv(file.path(tail(prior, 1L), "snapshot_manifest.tsv"))
    mutate_tsv(r, "register/validation/register_validation.tsv", function(x) {
      i <- x$check_id == "CANONICAL_CONTENT_HASH"
      x$detail[i] <- paste("content_hash", prior_manifest$canonical_content_hash[[1L]],
                           "snapshot_id", prior_manifest$snapshot_id[[1L]])
      x
    })
    sync_manifest_report_binding(r)
  }, forbidden = "VALIDATION_REPORT_MANIFEST_DIGEST_BINDING"),
  case("NEG_VALIDATION_REPORT_MISSING_FUNCTIONAL_ROW", "VALIDATION_REPORT_FUNCTIONAL_SET", function(r) {
    mutate_tsv(r, "register/validation/register_validation.tsv", function(x) {
      x[x$check_id != "RAW_BOM", , drop = FALSE]
    })
    sync_manifest_report_binding(r)
  }),
  case("NEG_VALIDATION_REPORT_EXTRA_FAIL_ROW", "VALIDATION_REPORT_UNEXPECTED_ROWS", function(r) {
    mutate_tsv(r, "register/validation/register_validation.tsv", function(x) {
      extra <- data.frame(check_id = "FOREIGN_FUNCTIONAL_CHECK", status = "FAIL",
                          detail = "syntactically legal unexpected failure", stringsAsFactors = FALSE)
      overall <- x[x$check_id == "OVERALL", , drop = FALSE]
      rbind(x[x$check_id != "OVERALL", , drop = FALSE], extra, overall)
    })
    sync_manifest_report_binding(r)
  }),
  case("NEG_VALIDATION_REPORT_OVERALL_DUPLICATE", "VALIDATION_REPORT_OVERALL_CARDINALITY", function(r) {
    mutate_tsv(r, "register/validation/register_validation.tsv", function(x) {
      rbind(x, x[x$check_id == "OVERALL", , drop = FALSE])
    })
    sync_manifest_report_binding(r)
  }),
  case("NEG_VALIDATION_REPORT_OVERALL_MISSING", "VALIDATION_REPORT_OVERALL_CARDINALITY", function(r) {
    mutate_tsv(r, "register/validation/register_validation.tsv", function(x) {
      x[x$check_id != "OVERALL", , drop = FALSE]
    })
    sync_manifest_report_binding(r)
  })
)

manifest_replacements <- function(manifest) {
  accepted <- strsplit(manifest$accepted_evidence_ids[[1L]], ";", fixed = TRUE)[[1L]]
  list(
    snapshot_id = paste0("S3R-", manifest$snapshot_date[[1L]], "-000000000000"),
    snapshot_date = "20260813",
    snapshot_status = "PENDING_PI_REVIEW",
    register_revision_id = "S3R-REV-20260812-99",
    schema_version = "9.9.9",
    formal_product_artifact_id = "ART-FORMAL-V080",
    candidate_artifact_id = "ART-FORMAL-V081",
    review_cutoff = "2026-08-10",
    accepted_evidence_ids = paste(head(accepted, -1L), collapse = ";"),
    canonical_member_count = as.character(as.integer(manifest$canonical_member_count[[1L]]) + 1L),
    canonical_content_hash = strrep("0", 64L),
    member_digest_path = sub("canonical_member_digests.tsv$", "alternate_member_digests.tsv",
                             manifest$member_digest_path[[1L]]),
    member_digest_sha256 = strrep("1", 64L),
    member_digest_size_bytes = as.character(as.integer(manifest$member_digest_size_bytes[[1L]]) + 1L),
    generator_id = "GEN-REGISTER-999",
    generator_version = "9.9.9",
    validator_id = "VAL-REGISTER-999",
    validator_version = "9.9.9",
    validation_result = "FAIL",
    validation_report_path = "register/validation/alternate_validation.tsv",
    validation_report_sha256 = strrep("2", 64L),
    validation_report_size_bytes = as.character(as.integer(manifest$validation_report_size_bytes[[1L]]) + 1L),
    pi_decision_id = "AUTH-PI-STAGE3A",
    pi_acceptance_state = "ACCEPTED"
  )
}

new_snapshot_id <- register_snapshot_id(root)
new_manifest_path <- file.path(root, "register/snapshots", new_snapshot_id, "snapshot_manifest.tsv")
if (!file.exists(new_manifest_path)) stop("final proposed snapshot missing: ", new_snapshot_id)
manifest <- register_read_tsv(new_manifest_path)
replacements <- manifest_replacements(manifest)
if (!identical(names(replacements), names(manifest))) stop("manifest mutation table does not cover every field exactly")
field_codes <- register_snapshot_field_codes(names(manifest))
for (field in names(manifest)) {
  negative_cases[[length(negative_cases) + 1L]] <- case(
    paste0("NEG_SNAPSHOT_FIELD_", toupper(gsub("[^A-Za-z0-9]+", "_", field))),
    field_codes[[field]],
    local({
      selected <- field
      replacement <- replacements[[field]]
      function(r) {
        path <- file.path(r, "register/snapshots", register_snapshot_id(r), "snapshot_manifest.tsv")
        mutate_tsv(r, sub(paste0("^", r, "/"), "", path), function(x) {
          x[[selected]][1L] <- replacement
          x
        })
      }
    }),
    exclusive = FALSE
  )
}

rows <- list()
add_result <- function(category, test_id, target, exit_status, failures,
                       assertions_passed, assertions_total, result, detail) {
  rows[[length(rows) + 1L]] <<- data.frame(
    category = category, test_id = test_id, target_failure_code = target,
    validator_exit_status = as.character(exit_status),
    failure_codes = if (length(failures)) paste(failures, collapse = ";") else "NONE",
    assertions_passed = as.character(assertions_passed),
    assertions_total = as.character(assertions_total), result = result,
    detail = gsub("[\t\r\n]+", " ", detail), stringsAsFactors = FALSE
  )
}

positive_cli <- run_validator(root)
positive_assertions <- c(positive_cli$status == 0L, length(positive_cli$failed) == 0L)
add_result("positive_test_cases", "POSITIVE_FULL_VALIDATION", "NONE",
           positive_cli$status, positive_cli$failed, sum(positive_assertions), length(positive_assertions),
           if (all(positive_assertions)) "PASS" else "FAIL", "real validator CLI accepts the final Register")

canonical <- register_load(root)
control <- canonical$register_control[1L, ]
candidate <- canonical$artifact_refs[
  canonical$artifact_refs$artifact_id == control$candidate_artifact_id, , drop = FALSE]
stage3 <- canonical$artifact_refs[
  canonical$artifact_refs$artifact_id == "ART-STAGE3-SEAM-ACCEPTED", , drop = FALSE]
gap1 <- canonical$gaps[canonical$gaps$gap_id == "GAP-001", , drop = FALSE]
acceptance <- canonical$authority_refs[
  canonical$authority_refs$authority_id == "AUTH-STAGE3-SEAM-ACCEPTANCE", , drop = FALSE]
report_oracle <- canonical$authority_refs[
  canonical$authority_refs$authority_id == "AUTH-STAGE3-SEAM-REPORT-EVIDENCE", , drop = FALSE]
stage3_evidence <- canonical$evidence[
  canonical$evidence$artifact_id == "ART-STAGE3-SEAM-ACCEPTED", , drop = FALSE]
binding_assertions <- c(
  control$candidate_artifact_id == "ART-DEV-V100-PRERC",
  control$formal_product_artifact_id == "ART-FORMAL-V100",
  control$register_revision_id == "S3R-REV-20260817-10",
  control$review_cutoff == "2026-08-17",
  control$schema_version == "1.2.3",
  control$generator_version == "1.7.0",
  control$validator_version == "1.9.0",
  control$candidate_state == "RELEASE_PUBLISHED_AND_VERIFIED",
  control$pi_decision_id == "AUTH-PI-V100-FORMAL-RELEASE",
  canonical$authority_refs$canonical_fact_key[canonical$authority_refs$authority_id ==
    "AUTH-PI-V100-FORMAL-RELEASE"] == "V100_FORMAL_RELEASE_AUTHORIZATION_AND_ACCEPTANCE",
  canonical$authority_refs$artifact_id[canonical$authority_refs$authority_id ==
    "AUTH-PI-V100-FORMAL-RELEASE"] == "ART-PI-DECISION-20260817-V100-FORMAL-RELEASE",
  candidate$git_commit == "ef68dad98993ab58ccdba126f48a59656f15f2d2",
  candidate$git_tree == "656490e4428966b356869b1924cf4f85281d553e",
  candidate$runtime_manifest_sha256 == "639501046d55644f9df2e86e0a606a517993e1dadf4806a564703c82bb734266",
  canonical$artifact_refs$file_sha256[canonical$artifact_refs$artifact_id ==
    "ART-DEV-V100-WSL-ARCHIVE"] == "670495ac8137c1b2e44f9b994023565ba9de6951f262af07fb4f337dda6a614c",
  canonical$artifact_refs$size_bytes[canonical$artifact_refs$artifact_id ==
    "ART-DEV-V100-WSL-ARCHIVE"] == "227079",
  canonical$platform_qualification$qualification_state[canonical$platform_qualification$platform_id ==
    "PLAT-DEV-V100-WSL-USE"] == "QUALIFIED_WITH_SCOPE",
  canonical$gaps$v1_blocking[canonical$gaps$gap_id == "GAP-009"] == "NO",
  canonical$gaps$gap_state[canonical$gaps$gap_id == "GAP-012"] == "RESOLVED",
  canonical$gaps$v1_blocking[canonical$gaps$gap_id == "GAP-012"] == "NO",
  canonical$evidence$validity_state[canonical$evidence$evidence_id ==
    "EVD-DEV-V100-RC-AUDIT"] == "ACCEPTED",
  canonical$artifact_refs$file_sha256[canonical$artifact_refs$artifact_id ==
    "ART-DOC-V100-RC-AUDIT"] == "ca25e914f1626a61399b7ae660a6a2897abcf91f4db882b7f304883119031bb2",
  canonical$artifact_refs$file_sha256[canonical$artifact_refs$artifact_id ==
    "ART-FORMAL-V100"] == "670495ac8137c1b2e44f9b994023565ba9de6951f262af07fb4f337dda6a614c",
  canonical$artifact_refs$file_sha256[canonical$artifact_refs$artifact_id ==
    "ART-DOC-V100-FORMAL-RELEASE"] == "96770ebfc653d0a322f54461c1b65aaaa5f9063adcc503c314222eebaf9081c2",
  canonical$platform_qualification$qualification_state[canonical$platform_qualification$platform_id ==
    "PLAT-FORMAL-V100-WSL"] == "QUALIFIED_WITH_SCOPE",
  canonical$gaps$v1_blocking[canonical$gaps$gap_id %in% c("GAP-002", "GAP-003", "GAP-004")] ==
    c("NO", "NO", "NO"),
  stage3$git_commit == "557de72976b27443a1ca1247cf471b5c9db63118",
  stage3$git_tree == "fe3c89e0990d46f2eb5fd78895f92f13d2d23991",
  stage3$runtime_manifest_sha256 == "49d3bcc2e60a1933cb477e9bb3b6c8904e162a34674cbcfb54a63e7544ae3f2b",
  gap1$gap_state == "RESOLVED",
  gap1$stage3_impact == "RESOLVED_FOR_STAGE3_OVERALL",
  acceptance$artifact_id == "ART-PI-DECISION-20260812-STAGE3",
  acceptance$authority_kind == "PI_DECISION",
  report_oracle$artifact_id == "ART-DOC-STAGE3-SEAM",
  report_oracle$authority_kind == "ACCEPTED_REPORT",
  stage3_evidence$oracle_authority_id[stage3_evidence$evidence_id == "EVD-S3-REAL-EXACT"] ==
    "AUTH-STAGE1-SCIENCE",
  all(stage3_evidence$oracle_authority_id[stage3_evidence$evidence_id != "EVD-S3-REAL-EXACT"] ==
        "AUTH-STAGE3-SEAM-REPORT-EVIDENCE"),
  length(register_relation_targets(canonical, "CURRENT_CANDIDATE_CLAIM",
                                   control$candidate_artifact_id)) == 1L,
  canonical$evidence$validity_state[canonical$evidence$evidence_id ==
    "EVD-DEV-V100-CURRENT-SOURCE"] == "PENDING_REVIEW",
  sum(canonical$relations$relation_type == "ARTIFACT_ACCEPTED_BY_AUTHORITY" &
       canonical$relations$from_id == control$candidate_artifact_id &
       canonical$relations$to_id == "AUTH-PI-V100-FORMAL-RELEASE") == 1L
)
add_result("positive_test_cases", "POSITIVE_STAGE3_RECONCILIATION_BINDINGS", "NONE", 0L,
           character(), sum(binding_assertions), length(binding_assertions),
           if (all(binding_assertions)) "PASS" else "FAIL",
           "v1.0.0 formal product, exact release readback, promoted candidate, and accepted Stage 3 checkpoint bindings are exact")

expected_report_a <- register_expected_final_report_bytes(root)
expected_report_b <- register_expected_final_report_bytes(root)
actual_report <- register_read_raw(file.path(root, "register/validation/register_validation.tsv"))
report_assertions <- c(identical(expected_report_a, expected_report_b),
                       identical(expected_report_a, actual_report))
add_result("positive_test_cases", "POSITIVE_FINAL_REPORT_DETERMINISTIC_BYTE_EXACT", "NONE", 0L,
           character(), sum(report_assertions), length(report_assertions),
           if (all(report_assertions)) "PASS" else "FAIL",
           "two independent deterministic renders equal the formally published report bytes")

positive_checks <- register_validate(root, check_snapshot = TRUE, check_drift = TRUE)
functional_total <- nrow(positive_checks)
functional_passed <- sum(positive_checks$status == "PASS")
add_result("validator_functional_checks", "FUNCTIONAL_CHECKS", "NONE", 0L,
           positive_checks$check_id[positive_checks$status == "FAIL"], functional_passed,
           functional_total, if (functional_passed == functional_total) "PASS" else "FAIL",
           "OVERALL summary is excluded from the functional-check denominator")

generated_paths <- c(names(register_generated_lines(root)), names(register_block_locations()))
before <- vapply(file.path(root, generated_paths), register_sha256_file, character(1L))
register_generate(root)
middle <- vapply(file.path(root, generated_paths), register_sha256_file, character(1L))
register_generate(root)
after <- vapply(file.path(root, generated_paths), register_sha256_file, character(1L))
generation_assertions <- c(identical(before, middle), identical(middle, after))
add_result("positive_test_cases", "POSITIVE_GENERATION_TWICE_BYTE_IDENTICAL", "NONE", 0L,
           character(), sum(generation_assertions), length(generation_assertions),
           if (all(generation_assertions)) "PASS" else "FAIL",
           "current generated bytes are stable before, between, and after two generations")

snapshot_reproducible <- register_snapshot_candidate_reproducible(root)
add_result("positive_test_cases", "POSITIVE_SNAPSHOT_BUILD_TWICE_BYTE_IDENTICAL", "NONE", 0L,
           character(), as.integer(snapshot_reproducible), 1L,
           if (snapshot_reproducible) "PASS" else "FAIL",
           "two independent temporary candidate builds are byte-identical")

snapshot_checks <- register_verify_snapshot(root, file.path(root, "register/snapshots", new_snapshot_id))
snapshot_ok <- register_validation_pass(snapshot_checks)
add_result("positive_test_cases", "POSITIVE_FINAL_SNAPSHOT_READ_ONLY_VERIFY", "NONE", 0L,
           snapshot_checks$check_id[snapshot_checks$status == "FAIL"], sum(snapshot_checks$status == "PASS"),
           nrow(snapshot_checks), if (snapshot_ok) "PASS" else "FAIL",
           "read-only verifier reproduces every final manifest field and bound validation report")

creator_fixture <- copy_test_root(root)
creator_assertions <- logical()
creator_outcome <- tryCatch({
  fresh <- run_validator(creator_fixture)
  creator_assertions <- c(creator_assertions, fresh$status == 0L, length(fresh$failed) == 0L)
  creator_target <- file.path(creator_fixture, "register/snapshots", register_snapshot_id(creator_fixture))
  holding <- tempfile("creator-positive-existing-snapshot-", tmpdir = creator_fixture)
  moved <- file.rename(creator_target, holding)
  created <- run_creator(creator_fixture)
  post <- run_validator(creator_fixture)
  creator_assertions <- c(creator_assertions, moved, created$status == 0L,
                          file.exists(creator_target), post$status == 0L, length(post$failed) == 0L)
  list(exit = created$status, failed = created$failed, error = NULL)
}, error = function(e) list(exit = 255L, failed = character(), error = conditionMessage(e)))
creator_assertions <- c(creator_assertions, is.null(creator_outcome$error))
add_result("positive_test_cases", "POSITIVE_CREATOR_SEMANTIC_GATE", "NONE", creator_outcome$exit,
           creator_outcome$failed, sum(creator_assertions), length(creator_assertions),
           if (length(creator_assertions) && all(creator_assertions)) "PASS" else "FAIL",
           if (is.null(creator_outcome$error)) "creator republishes only an exact semantically valid report/snapshot in a fixture" else
             paste("HARNESS_ERROR", creator_outcome$error))
unlink(creator_fixture, recursive = TRUE, force = TRUE)

for (test in negative_cases) {
  fixture <- copy_test_root(root)
  assertions <- logical()
  outcome <- tryCatch({
    fresh <- run_validator(fixture)
    assertions <- c(assertions, fresh$status == 0L, length(fresh$failed) == 0L)
    test$mutate(fixture)
    mutated <- run_validator(fixture)
    assertions <- c(assertions, mutated$status != 0L, test$target %in% mutated$failed)
    if (isTRUE(test$exclusive)) assertions <- c(assertions, identical(mutated$failed, test$target))
    if (length(test$forbidden)) assertions <- c(assertions, !any(test$forbidden %in% mutated$failed))
    list(exit = mutated$status, failed = mutated$failed, error = NULL)
  }, error = function(e) list(exit = 255L, failed = character(), error = conditionMessage(e)))
  harness_ok <- is.null(outcome$error)
  assertions <- c(assertions, harness_ok)
  detail <- if (harness_ok) "fresh positive-valid copy; nonzero exit; target code observed" else
    paste("HARNESS_ERROR", outcome$error)
  add_result("negative_fixtures", test$id, test$target, outcome$exit, outcome$failed,
             sum(assertions), length(assertions), if (length(assertions) && all(assertions)) "PASS" else "FAIL", detail)
  unlink(fixture, recursive = TRUE, force = TRUE)
}

forged_fixture <- copy_test_root(root)
forged_assertions <- logical()
forged_outcome <- tryCatch({
  fresh <- run_validator(forged_fixture)
  forged_assertions <- c(forged_assertions, fresh$status == 0L, length(fresh$failed) == 0L)
  forged_target <- file.path(forged_fixture, "register/snapshots", register_snapshot_id(forged_fixture))
  holding <- tempfile("creator-forged-existing-snapshot-", tmpdir = forged_fixture)
  moved <- file.rename(forged_target, holding)
  forged <- data.frame(
    check_id = c("SNAPSHOT_REPRODUCIBLE", "OVERALL"),
    status = c("PASS", "PASS"),
    detail = c("forged two-line report", "functional_checks_passed=1 functional_checks_total=1"),
    stringsAsFactors = FALSE
  )
  register_write_tsv(forged, file.path(forged_fixture, "register/validation/register_validation.tsv"))
  created <- run_creator(forged_fixture)
  forged_assertions <- c(forged_assertions, moved, created$status != 0L,
                         "VALIDATION_REPORT_FUNCTIONAL_SET" %in% created$failed,
                         !file.exists(forged_target))
  list(exit = created$status, failed = created$failed, error = NULL)
}, error = function(e) list(exit = 255L, failed = character(), error = conditionMessage(e)))
forged_assertions <- c(forged_assertions, is.null(forged_outcome$error))
add_result("negative_fixtures", "NEG_CREATOR_FORGED_TWO_LINE_PASS",
           "VALIDATION_REPORT_FUNCTIONAL_SET", forged_outcome$exit, forged_outcome$failed,
           sum(forged_assertions), length(forged_assertions),
           if (length(forged_assertions) && all(forged_assertions)) "PASS" else "FAIL",
           if (is.null(forged_outcome$error)) "creator rejects incomplete PASS report before target publication" else
             paste("HARNESS_ERROR", forged_outcome$error))
unlink(forged_fixture, recursive = TRUE, force = TRUE)

result_rows <- do.call(rbind, rows)
positive_rows <- result_rows$category == "positive_test_cases"
negative_rows <- result_rows$category == "negative_fixtures"
assertions_passed <- sum(as.integer(result_rows$assertions_passed))
assertions_total <- sum(as.integer(result_rows$assertions_total))
summaries <- rbind(
  data.frame(category = "summary", test_id = "POSITIVE_TEST_CASES_SUMMARY", target_failure_code = "NONE",
             validator_exit_status = "NA", failure_codes = "NONE",
             assertions_passed = as.character(sum(result_rows$result[positive_rows] == "PASS")),
             assertions_total = as.character(sum(positive_rows)),
             result = if (all(result_rows$result[positive_rows] == "PASS")) "PASS" else "FAIL",
             detail = "positive test case denominator", stringsAsFactors = FALSE),
  data.frame(category = "summary", test_id = "NEGATIVE_FIXTURES_SUMMARY", target_failure_code = "NONE",
             validator_exit_status = "NA", failure_codes = "NONE",
             assertions_passed = as.character(sum(result_rows$result[negative_rows] == "PASS")),
             assertions_total = as.character(sum(negative_rows)),
             result = if (all(result_rows$result[negative_rows] == "PASS")) "PASS" else "FAIL",
             detail = "negative fixture denominator", stringsAsFactors = FALSE),
  data.frame(category = "assertions", test_id = "ASSERTIONS_SUMMARY", target_failure_code = "NONE",
             validator_exit_status = "NA", failure_codes = "NONE",
             assertions_passed = as.character(assertions_passed), assertions_total = as.character(assertions_total),
             result = if (assertions_passed == assertions_total) "PASS" else "FAIL",
             detail = "all harness assertions", stringsAsFactors = FALSE)
)
pre_overall <- rbind(result_rows, summaries)
overall <- all(pre_overall$result == "PASS")
overall_row <- data.frame(
  category = "summary", test_id = "OVERALL", target_failure_code = "NONE",
  validator_exit_status = "NA", failure_codes = "NONE",
  assertions_passed = as.character(assertions_passed), assertions_total = as.character(assertions_total),
  result = if (overall) "PASS" else "FAIL",
  detail = sprintf("functional_checks=%d positive_cases=%d negative_fixtures=%d assertions=%d",
                   functional_total, sum(positive_rows), sum(negative_rows), assertions_total),
  stringsAsFactors = FALSE
)
report <- rbind(pre_overall, overall_row)
if (!is.na(write_report)) register_write_tsv(report, file.path(root, write_report))
for (i in seq_len(nrow(report))) cat(paste(report[i, ], collapse = "\t"), "\n", sep = "")
quit(status = if (overall) 0L else 1L)
