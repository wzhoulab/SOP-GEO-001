register_canonical_paths <- function() {
  sort(c(
    "register/control/register_control.tsv",
    "register/schema/record_fields.tsv",
    "register/schema/vocabulary.tsv",
    "register/records/artifact_refs.tsv",
    "register/records/authority_refs.tsv",
    "register/records/capabilities.tsv",
    "register/records/claims.tsv",
    "register/records/evidence.tsv",
    "register/records/exclusions.tsv",
    "register/records/gaps.tsv",
    "register/records/platform_qualification.tsv",
    "register/records/relations.tsv"
  ), method = "radix")
}

register_read_raw <- function(path) {
  size <- file.info(path)$size
  if (is.na(size)) stop("cannot stat file: ", path)
  readBin(path, what = "raw", n = size)
}

register_raw_contract <- function(path) {
  bytes <- register_read_raw(path)
  ints <- as.integer(bytes)
  bom <- length(ints) >= 3L && identical(ints[1:3], c(239L, 187L, 191L))
  nul <- any(ints == 0L)
  cr <- any(ints == 13L)
  c0 <- any(ints %in% c(1:8, 11:12, 14:31))
  del <- any(ints == 127L)
  final_lf <- length(ints) > 0L && ints[length(ints)] == 10L
  text <- tryCatch(rawToChar(bytes), error = function(e) NA_character_)
  utf8 <- !is.na(text) && !is.na(iconv(text, from = "UTF-8", to = "UTF-8", sub = NA_character_))
  list(utf8 = utf8, bom = bom, nul = nul, cr = cr, c0 = c0, del = del, final_lf = final_lf)
}

register_read_tsv <- function(path) {
  read.delim(path, sep = "\t", header = TRUE, quote = "", comment.char = "",
             stringsAsFactors = FALSE, check.names = FALSE, na.strings = NULL,
             fileEncoding = "UTF-8")
}

register_write_lines <- function(lines, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  con <- file(path, open = "wb")
  on.exit(close(con), add = TRUE)
  writeChar(paste0(paste(lines, collapse = "\n"), "\n"), con, eos = NULL,
            useBytes = TRUE)
}

register_write_tsv <- function(x, path) {
  lines <- c(paste(names(x), collapse = "\t"),
             if (nrow(x)) apply(x, 1L, function(row) paste(row, collapse = "\t")) else character())
  register_write_lines(lines, path)
}

register_sha256_file <- function(path) {
  if (nzchar(Sys.which("sha256sum"))) {
    out <- system2("sha256sum", path, stdout = TRUE, stderr = TRUE)
  } else if (nzchar(Sys.which("shasum"))) {
    out <- system2("shasum", c("-a", "256", path), stdout = TRUE, stderr = TRUE)
  } else {
    stop("no SHA-256 backend available (sha256sum or shasum required)")
  }
  status <- attr(out, "status")
  if (is.null(status)) status <- 0L
  if (status != 0L) stop(paste(out, collapse = "\n"))
  strsplit(out[[1L]], "[[:space:]]+")[[1L]][1L]
}

register_sha256_lines <- function(lines) {
  path <- tempfile("register-sha256-")
  on.exit(unlink(path), add = TRUE)
  register_write_lines(lines, path)
  register_sha256_file(path)
}

register_member_digest <- function(root) {
  paths <- register_canonical_paths()
  full <- file.path(root, paths)
  if (!all(file.exists(full))) stop("canonical member missing")
  data.frame(
    relative_path = paths,
    sha256 = vapply(full, register_sha256_file, character(1L)),
    size_bytes = as.character(file.info(full)$size),
    stringsAsFactors = FALSE
  )
}

register_digest_lines <- function(root) {
  x <- register_member_digest(root)
  c("relative_path\tsha256\tsize_bytes",
    paste(x$relative_path, x$sha256, x$size_bytes, sep = "\t"))
}

register_content_hash <- function(root) register_sha256_lines(register_digest_lines(root))

register_prior_snapshot_inventory_lines <- function(root, snapshot_ids) {
  ids <- sort(unique(snapshot_ids[nzchar(snapshot_ids)]), method = "radix")
  paths <- unlist(lapply(ids, function(id) file.path(
    "register/snapshots", id, c("canonical_member_digests.tsv", "snapshot_manifest.tsv")
  )), use.names = FALSE)
  paths <- sort(paths, method = "radix")
  full <- file.path(root, paths)
  if (!length(paths) || !all(file.exists(full)) || any(file.info(full)$isdir)) {
    stop("frozen prior snapshot member missing")
  }
  c("relative_path\tsha256\tsize_bytes",
    paste(paths, vapply(full, register_sha256_file, character(1L)),
          as.character(file.info(full)$size), sep = "\t"))
}

register_load <- function(root) {
  out <- list()
  for (path in register_canonical_paths()) {
    key <- sub("\\.tsv$", "", basename(path))
    out[[key]] <- register_read_tsv(file.path(root, path))
  }
  out
}

register_review_date <- function(root) {
  control <- register_read_tsv(file.path(root, "register/control/register_control.tsv"))
  cutoff <- control$review_cutoff[[1L]]
  if (!grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", cutoff)) stop("invalid canonical review_cutoff")
  gsub("-", "", cutoff, fixed = TRUE)
}

register_snapshot_id <- function(root) {
  paste0("S3R-", register_review_date(root), "-", substr(register_content_hash(root), 1L, 12L))
}

register_add_check <- function(checks, id, ok, detail) {
  detail <- gsub("[\t\r\n]+", " ", as.character(detail))
  rbind(checks, data.frame(check_id = id, status = if (isTRUE(ok)) "PASS" else "FAIL",
                           detail = detail, stringsAsFactors = FALSE))
}

register_empty_checks <- function() {
  data.frame(check_id = character(), status = character(), detail = character(),
             stringsAsFactors = FALSE)
}

register_functional_check_catalog <- function() {
  c(
    "CANONICAL_MEMBERS_PRESENT", "RAW_UTF8", "RAW_BOM", "RAW_CR", "RAW_NUL",
    "RAW_C0_CONTROL", "RAW_DEL", "FINAL_LF", "TSV_PARSE", "HEADERS", "SORT_ORDER",
    "REQUIRED_FIELDS", "VOCABULARY", "DUPLICATE_ID", "ID_FORMAT", "DUPLICATE_OWNER",
    "DUPLICATE_CELL", "DUPLICATE_EXCLUSION_AXIS", "DENOMINATOR_29", "EXCLUSIONS_7",
    "REFERENCES", "ILLEGAL_STATUS_COMBINATION", "CAPABILITY_MINIMALITY", "EVIDENCE_BINDING",
    "INHERITED_EQUIVALENCE_ARTIFACT_ONLY", "PLATFORM_ARTIFACT_BINDING",
    "PLATFORM_OS_BINDING", "PLATFORM_ARCHITECTURE_BINDING", "PLATFORM_RUNTIME_ROLE_BINDING",
    "PLATFORM_STATE_BINDING", "CAPABILITY_AUTHORITY_CARDINALITY",
    "CAPABILITY_EVIDENCE_CARDINALITY", "EXCLUSION_CONTRACT", "PLATFORM_EVIDENCE_CARDINALITY",
    "GAP_CONTRACT", "CLAIM_PARTICIPATION", "EVIDENCE_PARTICIPATION", "REQUIRED_RELATIONS",
    "OWNER_DAG", "OWNER_EDGE_A_B_REQUIRED", "OWNER_EDGE_B_C_REQUIRED", "OWNER_EDGE_C_D_REQUIRED",
    "CLAIM_INTERSECTION", "CURRENT_CANDIDATE_BINDING", "STAGE3_ACCEPTED_CHECKPOINT_INVARIANT",
    "CURRENT_CLAIM_ARTIFACT_BINDING",
    "SEAM_ACCEPTANCE_AUTHORITY_BINDING", "SEAM_EVIDENCE_ACCEPTANCE_BINDING",
    "SEAM_EVIDENCE_ORACLE_BINDING", "GAP_001_RECONCILIATION", "PRIOR_SNAPSHOT_IMMUTABILITY",
    "V1_READY_PROHIBITED", "CANONICAL_CONTENT_HASH",
    "GENERATED_CURRENT_DRIFT", "SNAPSHOT_REPRODUCIBLE"
  )
}

register_stop <- function(code, detail) {
  stop(sprintf("REGISTER_ERROR[%s] %s", code, detail), call. = FALSE)
}

register_render_tsv_bytes <- function(x) {
  path <- tempfile("register-render-")
  on.exit(unlink(path), add = TRUE)
  register_write_tsv(x, path)
  register_read_raw(path)
}

register_sha256_raw <- function(bytes) {
  path <- tempfile("register-raw-sha256-")
  on.exit(unlink(path), add = TRUE)
  con <- file(path, open = "wb")
  writeBin(bytes, con)
  close(con)
  register_sha256_file(path)
}

register_read_tsv_bytes <- function(bytes) {
  text <- rawToChar(bytes)
  read.delim(text = text, sep = "\t", header = TRUE, quote = "", comment.char = "",
             stringsAsFactors = FALSE, check.names = FALSE, na.strings = NULL,
             fileEncoding = "UTF-8")
}

register_relation_targets <- function(data, relation_type, from_id) {
  rel <- data$relations
  rel$to_id[rel$relation_type == relation_type & rel$from_id == from_id & rel$required == "YES"]
}

register_has_owner_cycle <- function(rel) {
  edges <- rel[rel$relation_type == "OWNER_DEPENDS_ON", c("from_id", "to_id"), drop = FALSE]
  nodes <- unique(c(edges$from_id, edges$to_id))
  if (!length(nodes)) return(FALSE)
  state <- setNames(rep(0L, length(nodes)), nodes)
  visit <- function(node) {
    if (state[[node]] == 1L) return(TRUE)
    if (state[[node]] == 2L) return(FALSE)
    state[[node]] <<- 1L
    for (next_node in edges$to_id[edges$from_id == node]) if (visit(next_node)) return(TRUE)
    state[[node]] <<- 2L
    FALSE
  }
  any(vapply(nodes, visit, logical(1L)))
}

register_expected_headers <- function(data) {
  fields <- data$record_fields
  split_fields <- split(fields, fields$record_type)
  lapply(split_fields, function(x) x$field_name[order(as.integer(x$field_order))])
}

register_owner_edge_present <- function(rel, consumer, provider) {
  sum(rel$relation_type == "OWNER_DEPENDS_ON" & rel$from_id == consumer &
      rel$to_id == provider & rel$required == "YES") == 1L
}

register_platform_axis_checks <- function(data) {
  result <- list(artifact = TRUE, os = TRUE, architecture = TRUE, runtime_role = TRUE,
                 state = TRUE, inherited = TRUE)
  for (i in seq_len(nrow(data$platform_qualification))) {
    platform <- data$platform_qualification[i, ]
    ev <- data$evidence[data$evidence$evidence_id == platform$evidence_id, , drop = FALSE]
    if (nrow(ev) != 1L) {
      result$artifact <- result$os <- result$architecture <- result$runtime_role <- result$state <- FALSE
      next
    }
    if (ev$artifact_id != platform$artifact_id) result$artifact <- FALSE
    if (ev$os_class != platform$os_class) result$os <- FALSE
    if (ev$architecture != platform$architecture) result$architecture <- FALSE
    if (ev$runtime_role != platform$runtime_role) result$runtime_role <- FALSE
    if (ev$environment_ref != platform$platform_id) result$state <- FALSE
    if (platform$qualification_state == "PENDING_REVIEW") {
      if (ev$validity_state != "PENDING_REVIEW" || ev$result_state != "PASS") result$state <- FALSE
    } else if (ev$validity_state != "ACCEPTED") result$state <- FALSE
    positive <- platform$qualification_state %in% c("QUALIFIED", "QUALIFIED_WITH_SCOPE",
                                                     "QUALIFIED_FOR_FORMAL_ARTIFACT_ONLY")
    if (positive && (platform$architecture == "UNSPECIFIED" || ev$result_state != "PASS")) result$state <- FALSE
    if (platform$qualification_state == "NOT_RUN" && ev$evidence_state != "NOT_RUN") result$state <- FALSE
    if (platform$qualification_state == "OUT_OF_SCOPE" && ev$evidence_state != "OUT_OF_SCOPE") result$state <- FALSE
    if (platform$qualification_state == "BLOCKED_BY_ARTIFACT_IDENTITY" && ev$evidence_state != "EVIDENCE_GAP") result$state <- FALSE
  }

  inherited_rows <- data$evidence$evidence_state == "INHERITED_BY_VERIFIED_EQUIVALENCE"
  equivalence <- data$relations[data$relations$relation_type ==
    "VERIFIED_EQUIVALENCE_ARTIFACT_ONLY" & data$relations$required == "YES", , drop = FALSE]
  for (i in which(inherited_rows)) {
    target <- data$evidence[i, ]
    source <- data$evidence[
      data$evidence$artifact_id == target$inherited_from_artifact_id &
      data$evidence$os_class == target$os_class &
      data$evidence$architecture == target$architecture &
      data$evidence$runtime_role == target$runtime_role &
      data$evidence$validity_state == "ACCEPTED" &
      data$evidence$result_state == "PASS" &
      data$evidence$evidence_state == "DIRECT_CURRENT_VERSION_RUN", , drop = FALSE]
    relation_ok <- sum(equivalence$from_id == target$inherited_from_artifact_id &
                       equivalence$to_id == target$artifact_id) == 1L
    if (target$inherited_from_artifact_id == "NA" || nrow(source) < 1L || !relation_ok) result$inherited <- FALSE
  }
  result
}

register_participation_checks <- function(data) {
  rel <- data$relations[data$relations$required == "YES", , drop = FALSE]
  cap_authority <- all(data$capabilities$science_authority_id %in% data$authority_refs$authority_id &
                       data$capabilities$product_owner_id %in% data$authority_refs$authority_id)
  cap_evidence <- all(vapply(data$capabilities$capability_id, function(id) {
    sum(rel$relation_type == "SUPPORTED_BY_EVIDENCE" & rel$from_id == id) == 1L
  }, logical(1L)))
  exclusion <- all(nzchar(data$exclusions$reason_code) & data$exclusions$reason_code != "NA" &
                   data$exclusions$authority_id %in% data$authority_refs$authority_id)
  platform <- all(vapply(data$platform_qualification$platform_id, function(id) {
    row <- data$platform_qualification[data$platform_qualification$platform_id == id, , drop = FALSE]
    nrow(row) == 1L && sum(data$evidence$evidence_id == row$evidence_id) == 1L
  }, logical(1L)))
  gap <- all(data$gaps$authority_id %in% data$authority_refs$authority_id &
             nzchar(data$gaps$stage3_impact) & data$gaps$stage3_impact != "NA" &
             data$gaps$v1_blocking %in% c("YES", "NO"))

  claim <- TRUE
  for (i in seq_len(nrow(data$claims))) {
    id <- data$claims$claim_id[i]
    counts <- c(
      capability = sum(rel$relation_type == "CLAIM_REQUIRES_CAPABILITY" & rel$from_id == id),
      evidence = sum(rel$relation_type == "CLAIM_REQUIRES_EVIDENCE" & rel$from_id == id),
      platform = sum(rel$relation_type == "CLAIM_REQUIRES_PLATFORM" & rel$from_id == id),
      blocked_gap = sum(rel$relation_type == "CLAIM_BLOCKED_BY_GAP" & rel$from_id == id),
      reports_gap = sum(rel$relation_type == "CLAIM_REPORTS_GAP" & rel$from_id == id)
    )
    kind <- data$claims$claim_kind[i]
    if (kind == "POSITIVE_SUPPORT" && !(counts["capability"] >= 1L && counts["evidence"] >= 1L &&
                                          counts["platform"] >= 1L)) claim <- FALSE
    if (kind == "NEGATIVE_BOUNDARY" && !(counts["evidence"] >= 1L && counts["platform"] >= 1L)) claim <- FALSE
    if (kind == "READINESS") {
      required_gaps <- sort(data$gaps$gap_id[data$gaps$v1_blocking == "YES" & data$gaps$gap_state != "RESOLVED"])
      actual_gaps <- sort(register_relation_targets(data, "CLAIM_REPORTS_GAP", id))
      if (!identical(actual_gaps, required_gaps)) claim <- FALSE
    }
  }
  participating_evidence <- unique(c(
    data$platform_qualification$evidence_id,
    rel$to_id[rel$relation_type %in% c("SUPPORTED_BY_EVIDENCE", "CLAIM_REQUIRES_EVIDENCE",
                                       "GAP_EVIDENCED_BY")]
  ))
  evidence <- all(data$evidence$evidence_id %in% participating_evidence)
  required_relations <- all(data$relations$required == "YES") && !anyDuplicated(
    paste(data$relations$relation_type, data$relations$from_id, data$relations$to_id, sep = "\t")) &&
    cap_evidence && claim &&
    register_owner_edge_present(rel, "AUTH-OWNER-B", "AUTH-OWNER-A") &&
    register_owner_edge_present(rel, "AUTH-OWNER-C", "AUTH-OWNER-B") &&
    register_owner_edge_present(rel, "AUTH-OWNER-D", "AUTH-OWNER-C")
  list(cap_authority = cap_authority, cap_evidence = cap_evidence, exclusion = exclusion,
       platform = platform, gap = gap, claim = claim, evidence = evidence,
       required_relations = required_relations)
}

register_claim_intersection <- function(data) {
  ok <- TRUE
  for (i in seq_len(nrow(data$claims))) {
    claim <- data$claims[i, ]
    cap_ids <- register_relation_targets(data, "CLAIM_REQUIRES_CAPABILITY", claim$claim_id)
    ev_ids <- register_relation_targets(data, "CLAIM_REQUIRES_EVIDENCE", claim$claim_id)
    platform_ids <- register_relation_targets(data, "CLAIM_REQUIRES_PLATFORM", claim$claim_id)
    blocker_ids <- register_relation_targets(data, "CLAIM_BLOCKED_BY_GAP", claim$claim_id)
    caps <- data$capabilities[match(cap_ids, data$capabilities$capability_id), , drop = FALSE]
    evs <- data$evidence[match(ev_ids, data$evidence$evidence_id), , drop = FALSE]
    platforms <- data$platform_qualification[match(platform_ids, data$platform_qualification$platform_id), , drop = FALSE]
    gaps <- data$gaps[match(blocker_ids, data$gaps$gap_id), , drop = FALSE]
    cap_pass <- length(cap_ids) > 0L && isTRUE(all(caps$support_disposition %in%
      c("SUPPORTED", "SUPPORTED_CONDITIONAL", "SUPPORTED_FOR_FORMAL_ARTIFACT_ONLY")))
    ev_pass <- length(ev_ids) > 0L && isTRUE(all(evs$validity_state == "ACCEPTED" &
      evs$result_state == "PASS" & evs$artifact_id == claim$artifact_id))
    platform_pass <- length(platform_ids) > 0L && isTRUE(all(platforms$qualification_state %in%
      c("QUALIFIED", "QUALIFIED_WITH_SCOPE", "QUALIFIED_FOR_FORMAL_ARTIFACT_ONLY") &
      platforms$artifact_id == claim$artifact_id & platforms$architecture != "UNSPECIFIED"))
    no_blocker <- length(blocker_ids) == 0L || isTRUE(all(gaps$gap_state == "RESOLVED"))
    intersection <- cap_pass && ev_pass && platform_pass && no_blocker
    if (claim$claim_kind == "POSITIVE_SUPPORT" &&
        claim$claim_state %in% c("ALLOWED", "ALLOWED_WITH_QUALIFIER") && !intersection) ok <- FALSE
    if (claim$claim_kind == "POSITIVE_SUPPORT" && claim$claim_state == "WITHHELD" && intersection) ok <- FALSE
  }
  ok
}

register_formal_record_contract <- function(data, formal_root) {
  control <- data$register_control[1L, , drop = FALSE]
  candidate <- data$artifact_refs[
    data$artifact_refs$artifact_id == control$candidate_artifact_id, , drop = FALSE]
  formal <- data$artifact_refs[
    data$artifact_refs$artifact_id == control$formal_product_artifact_id, , drop = FALSE]
  pi_authority <- data$authority_refs[
    data$authority_refs$authority_id == control$pi_decision_id, , drop = FALSE]
  decision <- if (nrow(pi_authority) == 1L) data$artifact_refs[
    data$artifact_refs$artifact_id == pi_authority$artifact_id, , drop = FALSE] else
    data$artifact_refs[FALSE, , drop = FALSE]
  entrypoint <- file.path(formal_root, "SOP_GEO_001_v1.0.0.R")
  candidate_ok <- nrow(candidate) == 1L && nrow(decision) == 1L &&
    candidate$artifact_kind == "DEVELOPMENT_CANDIDATE" && candidate$role == "CANDIDATE" &&
    control$register_revision_id == "S3R-REV-20260817-10" &&
    control$review_cutoff == "2026-08-17" &&
    control$pi_decision_id == "AUTH-PI-V100-FORMAL-RELEASE" &&
    control$candidate_state == "RELEASE_PUBLISHED_AND_VERIFIED" &&
    candidate$artifact_id == "ART-DEV-V100-PRERC" && candidate$version == "1.0.0" &&
    candidate$git_commit == "ef68dad98993ab58ccdba126f48a59656f15f2d2" &&
    candidate$git_tree == "656490e4428966b356869b1924cf4f85281d553e" &&
    candidate$runtime_manifest_sha256 == "639501046d55644f9df2e86e0a606a517993e1dadf4806a564703c82bb734266" &&
    candidate$reference == "SOP_GEO_001_v1.0.0.R" && file.exists(entrypoint) &&
    candidate$file_sha256 == register_sha256_file(entrypoint) &&
    candidate$size_bytes == as.character(file.info(entrypoint)$size) &&
    candidate$version == trimws(readLines(file.path(formal_root, "VERSION"), warn = FALSE)[1L]) &&
    candidate$runtime_manifest_sha256 == register_sha256_file(file.path(formal_root, "software_tree_manifest.tsv")) &&
    pi_authority$authority_kind == "PI_DECISION" && pi_authority$authority_status == "AUTHORIZED" &&
    pi_authority$canonical_fact_key == "V100_FORMAL_RELEASE_AUTHORIZATION_AND_ACCEPTANCE" &&
    pi_authority$artifact_id == "ART-PI-DECISION-20260817-V100-FORMAL-RELEASE" &&
    decision$artifact_kind == "PI_DECISION" && decision$role == "DECISION"
  accepted_by <- data$relations[
    data$relations$relation_type == "ARTIFACT_ACCEPTED_BY_AUTHORITY" &
      data$relations$from_id == control$candidate_artifact_id & data$relations$required == "YES", , drop = FALSE]
  authorized_by <- data$relations[
    data$relations$relation_type == "ARTIFACT_AUTHORIZED_BY_AUTHORITY" &
      data$relations$from_id == control$candidate_artifact_id & data$relations$required == "YES", , drop = FALSE]
  descends <- data$relations[
    data$relations$relation_type == "DEVELOPMENT_DESCENDS_FROM" &
      data$relations$from_id == control$candidate_artifact_id & data$relations$required == "YES", , drop = FALSE]
  candidate_ok <- candidate_ok && nrow(accepted_by) == 1L &&
    accepted_by$to_id[[1L]] == "AUTH-PI-V100-FORMAL-RELEASE" &&
    nrow(authorized_by) == 1L && authorized_by$to_id[[1L]] == "AUTH-PI-V100-RC-AUDIT" &&
    nrow(descends) == 1L &&
    descends$to_id[[1L]] == "ART-STAGE3-SEAM-ACCEPTED"

  archive <- data$artifact_refs[
    data$artifact_refs$artifact_id == "ART-DEV-V100-WSL-ARCHIVE", , drop = FALSE]
  archive_authorized <- data$relations[
    data$relations$relation_type == "ARTIFACT_AUTHORIZED_BY_AUTHORITY" &
      data$relations$from_id == "ART-DEV-V100-WSL-ARCHIVE" &
      data$relations$required == "YES", , drop = FALSE]
  archive_equivalence <- data$relations[
    data$relations$relation_type == "VERIFIED_EQUIVALENCE" &
      data$relations$from_id == control$candidate_artifact_id &
      data$relations$to_id == "ART-DEV-V100-WSL-ARCHIVE" &
      data$relations$required == "YES", , drop = FALSE]
  archive_ok <- nrow(archive) == 1L && archive$artifact_kind == "DEVELOPMENT_CANDIDATE" &&
    archive$version == "1.0.0" &&
    archive$git_commit == "ef68dad98993ab58ccdba126f48a59656f15f2d2" &&
    archive$git_tree == "656490e4428966b356869b1924cf4f85281d553e" &&
    archive$runtime_manifest_sha256 == "639501046d55644f9df2e86e0a606a517993e1dadf4806a564703c82bb734266" &&
    archive$file_sha256 == "670495ac8137c1b2e44f9b994023565ba9de6951f262af07fb4f337dda6a614c" &&
    archive$size_bytes == "227079" && archive$reference == "SOP-GEO-001-v1.0.0.tar.gz" &&
    archive$role == "CANDIDATE" && nrow(archive_authorized) == 1L &&
    archive_authorized$to_id[[1L]] == "AUTH-PI-V100-WSL-SCOPE" &&
    nrow(archive_equivalence) == 1L
  candidate_ok <- candidate_ok && archive_ok

  audit_report <- data$artifact_refs[
    data$artifact_refs$artifact_id == "ART-DOC-V100-RC-AUDIT", , drop = FALSE]
  audit_pi <- data$authority_refs[
    data$authority_refs$authority_id == "AUTH-PI-V100-RC-AUDIT", , drop = FALSE]
  audit_report_authority <- data$authority_refs[
    data$authority_refs$authority_id == "AUTH-V100-RC-AUDIT-REPORT", , drop = FALSE]
  audit_evidence <- data$evidence[
    data$evidence$evidence_id == "EVD-DEV-V100-RC-AUDIT", , drop = FALSE]
  audit_evidence_auth <- data$relations[
    data$relations$relation_type == "EVIDENCE_ACCEPTED_BY_AUTHORITY" &
      data$relations$from_id == "EVD-DEV-V100-RC-AUDIT" &
      data$relations$required == "YES", , drop = FALSE]
  audit_ok <- nrow(audit_report) == 1L &&
    audit_report$artifact_kind == "AUTHORITY_DOCUMENT" && audit_report$role == "AUTHORITY" &&
    audit_report$version == "1.0.0" &&
    audit_report$git_commit == "ef68dad98993ab58ccdba126f48a59656f15f2d2" &&
    audit_report$git_tree == "656490e4428966b356869b1924cf4f85281d553e" &&
    audit_report$runtime_manifest_sha256 == "639501046d55644f9df2e86e0a606a517993e1dadf4806a564703c82bb734266" &&
    audit_report$file_sha256 == register_sha256_file(file.path(formal_root, "validation/v1.0.0_stage8_6_six_domain_rc_audit.md")) &&
    audit_report$size_bytes == as.character(file.info(file.path(formal_root, "validation/v1.0.0_stage8_6_six_domain_rc_audit.md"))$size) &&
    audit_report$reference == "validation/v1.0.0_stage8_6_six_domain_rc_audit.md" &&
    nrow(audit_pi) == 1L && audit_pi$authority_kind == "PI_DECISION" &&
    audit_pi$authority_status == "AUTHORIZED" &&
    audit_pi$canonical_fact_key == "V100_WSL_SIX_DOMAIN_RC_AUDIT_AUTHORIZATION" &&
    audit_pi$artifact_id == "ART-PI-DECISION-20260817-V100-RC-AUDIT" &&
    nrow(audit_report_authority) == 1L &&
    audit_report_authority$authority_kind == "ACCEPTED_REPORT" &&
    audit_report_authority$authority_status == "ACCEPTED" &&
    audit_report_authority$artifact_id == "ART-DOC-V100-RC-AUDIT" &&
    nrow(audit_evidence) == 1L && audit_evidence$artifact_id == "ART-DOC-V100-RC-AUDIT" &&
    audit_evidence$validity_state == "ACCEPTED" && audit_evidence$result_state == "PASS" &&
    audit_evidence$os_class == "WSL" && audit_evidence$architecture == "x86_64" &&
    nrow(audit_evidence_auth) == 1L &&
    audit_evidence_auth$to_id[[1L]] == "AUTH-PI-V100-RC-AUDIT"
  candidate_ok <- candidate_ok && audit_ok

  formal_report <- data$artifact_refs[
    data$artifact_refs$artifact_id == "ART-DOC-V100-FORMAL-RELEASE", , drop = FALSE]
  formal_artifact <- data$artifact_refs[
    data$artifact_refs$artifact_id == "ART-FORMAL-V100", , drop = FALSE]
  formal_report_authority <- data$authority_refs[
    data$authority_refs$authority_id == "AUTH-V100-FORMAL-RELEASE-REPORT", , drop = FALSE]
  formal_acceptance <- data$relations[
    data$relations$relation_type == "ARTIFACT_ACCEPTED_BY_AUTHORITY" &
      data$relations$from_id == "ART-FORMAL-V100" &
      data$relations$to_id == "AUTH-PI-V100-FORMAL-RELEASE" &
      data$relations$required == "YES", , drop = FALSE]
  formal_equivalence <- data$relations[
    data$relations$relation_type == "VERIFIED_EQUIVALENCE_ARTIFACT_ONLY" &
      data$relations$from_id == "ART-DEV-V100-WSL-ARCHIVE" &
      data$relations$to_id == "ART-FORMAL-V100" &
      data$relations$required == "YES", , drop = FALSE]
  formal_release_evidence <- data$evidence[
    data$evidence$evidence_id == "EVD-FORMAL-V100-RELEASE-IDENTITY", , drop = FALSE]
  formal_wsl_evidence <- data$evidence[
    data$evidence$evidence_id == "EVD-FORMAL-V100-WSL-USE", , drop = FALSE]
  formal_platform <- data$platform_qualification[
    data$platform_qualification$platform_id == "PLAT-FORMAL-V100-WSL", , drop = FALSE]
  formal_report_path <- file.path(formal_root, "validation/v1.0.0_stage8_7_formal_release_identity.md")
  formal_report_lines <- if (file.exists(formal_report_path))
    readLines(formal_report_path, warn = FALSE, encoding = "UTF-8") else character()
  formal_ok <- nrow(formal) == 1L && formal$artifact_kind == "FORMAL_RELEASE" &&
    formal$version == "1.0.0" && formal$role == "FORMAL_PRODUCT" &&
    formal$git_commit == "ef68dad98993ab58ccdba126f48a59656f15f2d2" &&
    formal$git_tree == "656490e4428966b356869b1924cf4f85281d553e" &&
    formal$runtime_manifest_sha256 == "639501046d55644f9df2e86e0a606a517993e1dadf4806a564703c82bb734266" &&
    formal$file_sha256 == "670495ac8137c1b2e44f9b994023565ba9de6951f262af07fb4f337dda6a614c" &&
    formal$size_bytes == "227079" &&
    grepl("releases/download/v1.0.0/SOP-GEO-001-v1.0.0.tar.gz", formal$reference, fixed = TRUE) &&
    grepl("checksum_asset=SOP-GEO-001-v1.0.0.tar.gz.sha256", formal$reference, fixed = TRUE) &&
    nrow(formal_report) == 1L && formal_report$artifact_kind == "AUTHORITY_DOCUMENT" &&
    formal_report$role == "AUTHORITY" && formal_report$reference == "validation/v1.0.0_stage8_7_formal_release_identity.md" &&
    formal_report$file_sha256 == register_sha256_file(formal_report_path) &&
    formal_report$size_bytes == as.character(file.info(formal_report_path)$size) &&
    nrow(formal_report_authority) == 1L &&
    formal_report_authority$authority_kind == "ACCEPTED_REPORT" &&
    formal_report_authority$authority_status == "ACCEPTED" &&
    formal_report_authority$artifact_id == "ART-DOC-V100-FORMAL-RELEASE" &&
    nrow(formal_acceptance) == 1L && nrow(formal_equivalence) == 1L &&
    nrow(formal_release_evidence) == 1L &&
    formal_release_evidence$artifact_id == "ART-FORMAL-V100" &&
    formal_release_evidence$validity_state == "ACCEPTED" &&
    formal_release_evidence$result_state == "PASS" &&
    nrow(formal_wsl_evidence) == 1L && formal_wsl_evidence$artifact_id == "ART-FORMAL-V100" &&
    formal_wsl_evidence$inherited_from_artifact_id == "ART-DEV-V100-WSL-ARCHIVE" &&
    formal_wsl_evidence$evidence_state == "INHERITED_BY_VERIFIED_EQUIVALENCE" &&
    formal_wsl_evidence$validity_state == "ACCEPTED" &&
    nrow(formal_platform) == 1L && formal_platform$artifact_id == "ART-FORMAL-V100" &&
    formal_platform$qualification_state == "QUALIFIED_WITH_SCOPE" &&
    formal_platform$evidence_id == "EVD-FORMAL-V100-WSL-USE" &&
    all(vapply(c(
      "Tag object SHA-256: `ddb32e13e6c62a7b95ed499b18908029049809ab`",
      "Tag peeled commit/tree: `ef68dad98993ab58ccdba126f48a59656f15f2d2` / `656490e4428966b356869b1924cf4f85281d553e`",
      "GitHub Release ID: `371803328`",
      "GAP-012`: resolved by exact tag, Release, archive, checksum, and remote readback identity"
    ), function(x) any(grepl(x, formal_report_lines, fixed = TRUE)), logical(1L)))
  candidate_ok <- candidate_ok && formal_ok

  stage3 <- data$artifact_refs[
    data$artifact_refs$artifact_id == "ART-STAGE3-SEAM-ACCEPTED", , drop = FALSE]
  stage3_accepted_by <- data$relations[
    data$relations$relation_type == "ARTIFACT_ACCEPTED_BY_AUTHORITY" &
      data$relations$from_id == "ART-STAGE3-SEAM-ACCEPTED" &
      data$relations$required == "YES", , drop = FALSE]
  stage3_ok <- nrow(stage3) == 1L && stage3$artifact_kind == "DEVELOPMENT_CANDIDATE" &&
    stage3$version == "0.8.1" &&
    stage3$git_commit == "557de72976b27443a1ca1247cf471b5c9db63118" &&
    stage3$git_tree == "fe3c89e0990d46f2eb5fd78895f92f13d2d23991" &&
    stage3$runtime_manifest_sha256 == "49d3bcc2e60a1933cb477e9bb3b6c8904e162a34674cbcfb54a63e7544ae3f2b" &&
    stage3$file_sha256 == "3df4e4ecbfb44497b2af61bd04baea4496df1d4e22980feaa4ce0b3aa0639d47" &&
    stage3$size_bytes == "1932195" &&
    stage3$reference == "../SOP-GEO-001_stage3_seam_remediation_accepted.bundle" &&
    nrow(stage3_accepted_by) == 1L &&
    stage3_accepted_by$to_id[[1L]] == "AUTH-STAGE3-SEAM-ACCEPTANCE"

  seam_acceptance <- data$authority_refs[
    data$authority_refs$authority_id == "AUTH-STAGE3-SEAM-ACCEPTANCE", , drop = FALSE]
  seam_decision <- if (nrow(seam_acceptance) == 1L) data$artifact_refs[
    data$artifact_refs$artifact_id == seam_acceptance$artifact_id, , drop = FALSE] else
    data$artifact_refs[FALSE, , drop = FALSE]
  acceptance_authority_ok <- nrow(seam_acceptance) == 1L && nrow(seam_decision) == 1L &&
    seam_acceptance$authority_kind == "PI_DECISION" &&
    seam_acceptance$authority_status == "ACCEPTED" &&
    seam_acceptance$canonical_fact_key == "TEMPORARY_MICROARRAY_SEAM_ACCEPTANCE" &&
    seam_decision$artifact_kind == "PI_DECISION" && seam_decision$role == "DECISION" &&
    seam_acceptance$artifact_id == "ART-PI-DECISION-20260812-STAGE3"

  current_rel <- data$relations[
    data$relations$relation_type == "CURRENT_CANDIDATE_CLAIM" &
      data$relations$required == "YES", , drop = FALSE]
  current_claims <- data$claims[match(current_rel$to_id, data$claims$claim_id), , drop = FALSE]
  open_v1_ids <- sort(data$gaps$gap_id[
    data$gaps$v1_blocking == "YES" & data$gaps$gap_state != "RESOLVED"], method = "radix")
  claim_ok <- nrow(current_rel) == 1L && !anyNA(current_claims$claim_id) &&
    all(current_rel$from_id == control$candidate_artifact_id) &&
    all(current_claims$artifact_id == control$candidate_artifact_id) &&
    current_claims$claim_id[[1L]] == "CLM-DEV-V100-READINESS" &&
    current_claims$claim_kind[[1L]] == "READINESS" &&
    current_claims$claim_state[[1L]] == "ALLOWED_WITH_QUALIFIER" &&
    identical(sort(register_relation_targets(data, "CLAIM_REPORTS_GAP",
      "CLM-DEV-V100-READINESS"), method = "radix"), open_v1_ids) &&
    !any(data$claims$artifact_id == control$candidate_artifact_id &
         data$claims$claim_kind == "POSITIVE_SUPPORT")

  gap <- data$gaps[data$gaps$gap_id == "GAP-001", , drop = FALSE]
  gap_evidence_ids <- register_relation_targets(data, "GAP_EVIDENCED_BY", "GAP-001")
  gap_evidence <- data$evidence[match(gap_evidence_ids, data$evidence$evidence_id), , drop = FALSE]
  gap_ok <- nrow(gap) == 1L && gap$gap_code == "TEMPORARY_MICROARRAY_DISCOVERY_SEAM" &&
    gap$classification == "MIXED_RESPONSIBILITY" &&
    gap$contradiction_code == "OWNER_AUTHORITY_CONTRADICTION" &&
    gap$gap_state == "RESOLVED" && gap$stage3_impact == "RESOLVED_FOR_STAGE3_OVERALL" &&
    gap$disposition == "RESOLVED_BY_ACCEPTED_STAGE3_SEAM_REMEDIATION" &&
    gap$authority_id == "AUTH-PI-STAGE3-RECONCILIATION" && length(gap_evidence_ids) == 1L &&
    nrow(gap_evidence) == 1L && gap_evidence$artifact_id == "ART-STAGE3-SEAM-ACCEPTED" &&
    gap_evidence$validity_state == "ACCEPTED" && gap_evidence$result_state == "PASS"

  current_evidence <- data$evidence[data$evidence$artifact_id == "ART-STAGE3-SEAM-ACCEPTED", , drop = FALSE]
  required_scopes <- c(
    "STAGE3_SEAM_ACCEPTED_LINUX_GNU_BUILDER",
    "STAGE3_SEAM_ACCEPTED_MACOS_ARM64_CURRENT_SOURCE",
    "STAGE3_SEAM_ACCEPTED_NATIVE_LINUX_USER_USE",
    "NATIVE_WINDOWS_RUNTIME_BOUNDARY_STAGE3_ACCEPTED",
    "OWNER_A_16_48_B_18_72_C_50_200_D_89_523_CURRENT_48_SCIENTIFIC_25",
    "FROZEN_REAL_GEO_COMPARATOR_4_OF_4_EXACT_NUMERIC_TOLERANCE_NONE",
    "TARGETED_SEAM_25_OF_25_CASES_75_OF_75_ASSERTIONS_EXACT_MEMBER_BINDING"
  )
  evidence_auth <- data$relations[
    data$relations$relation_type == "EVIDENCE_ACCEPTED_BY_AUTHORITY" &
      data$relations$required == "YES", , drop = FALSE]
  direct_current <- current_evidence[current_evidence$result_state == "PASS", , drop = FALSE]
  evidence_acceptance_ok <- nrow(current_evidence) == 7L &&
    setequal(current_evidence$scope_key, required_scopes) && nrow(direct_current) == 3L &&
    all(direct_current$os_class == "WSL" & direct_current$architecture == "x86_64" &
        direct_current$runtime_role == "CURRENT_SOURCE_SCIENCE" &
        direct_current$validity_state == "ACCEPTED") &&
    all(vapply(current_evidence$evidence_id, function(id) {
    rows <- evidence_auth[evidence_auth$from_id == id, , drop = FALSE]
    nrow(rows) == 1L && identical(rows$to_id[[1L]], "AUTH-STAGE3-SEAM-ACCEPTANCE")
  }, logical(1L)))

  report_authority <- data$authority_refs[
    data$authority_refs$authority_id == "AUTH-STAGE3-SEAM-REPORT-EVIDENCE", , drop = FALSE]
  report_artifact <- if (nrow(report_authority) == 1L) data$artifact_refs[
    data$artifact_refs$artifact_id == report_authority$artifact_id, , drop = FALSE] else
    data$artifact_refs[FALSE, , drop = FALSE]
  non_real_ids <- c("EVD-S3-BUILDER-NOT-RUN", "EVD-S3-LINUX-NOT-RUN",
    "EVD-S3-MAC-NOT-RUN", "EVD-S3-OWNER-CLOSURE", "EVD-S3-SEAM-TARGETED",
    "EVD-S3-WINDOWS-OOS")
  non_real <- current_evidence[match(non_real_ids, current_evidence$evidence_id), , drop = FALSE]
  real <- current_evidence[current_evidence$evidence_id == "EVD-S3-REAL-EXACT", , drop = FALSE]
  oracle_ok <- nrow(report_authority) == 1L && nrow(report_artifact) == 1L &&
    report_authority$authority_kind == "ACCEPTED_REPORT" &&
    report_authority$authority_status == "ACCEPTED" &&
    report_authority$canonical_fact_key == "TEMPORARY_MICROARRAY_SEAM_VALIDATION_EVIDENCE" &&
    report_authority$artifact_id == "ART-DOC-STAGE3-SEAM" &&
    report_artifact$artifact_kind == "AUTHORITY_DOCUMENT" && report_artifact$role == "AUTHORITY" &&
    nrow(non_real) == 6L && !anyNA(non_real$evidence_id) &&
    all(non_real$oracle_authority_id == "AUTH-STAGE3-SEAM-REPORT-EVIDENCE") &&
    nrow(real) == 1L && real$oracle_authority_id == "AUTH-STAGE1-SCIENCE"

  dev_evidence <- data$evidence[data$evidence$evidence_id ==
    "EVD-DEV-V100-CURRENT-SOURCE", , drop = FALSE]
  dev_platform <- data$platform_qualification[data$platform_qualification$platform_id ==
    "PLAT-DEV-V100-WSL", , drop = FALSE]
  candidate_ok <- candidate_ok && nrow(dev_evidence) == 1L && nrow(dev_platform) == 1L &&
    dev_evidence$artifact_id == control$candidate_artifact_id &&
    dev_evidence$validity_state == "PENDING_REVIEW" &&
    dev_evidence$result_state == "PASS" && dev_evidence$os_class == "WSL" &&
    dev_evidence$architecture == "x86_64" &&
    dev_evidence$runtime_role == "CURRENT_SOURCE_SCIENCE" &&
    dev_platform$artifact_id == control$candidate_artifact_id &&
    dev_platform$qualification_state == "PENDING_REVIEW" &&
    dev_platform$evidence_id == dev_evidence$evidence_id

  prior_ids <- strsplit(control$frozen_prior_snapshot_ids, ";", fixed = TRUE)[[1L]]
  prior_ok <- length(prior_ids) == 5L && !anyDuplicated(prior_ids) &&
    identical(prior_ids, sort(prior_ids, method = "radix"))
  prior_hash <- tryCatch(register_sha256_lines(
    register_prior_snapshot_inventory_lines(root, prior_ids)), error = function(e) NA_character_)
  prior_ok <- prior_ok && !is.na(prior_hash) &&
    identical(prior_hash, control$prior_snapshot_inventory_sha256)
  list(candidate = candidate_ok, stage3 = stage3_ok, claims = claim_ok,
       acceptance_authority = acceptance_authority_ok,
       evidence_acceptance = evidence_acceptance_ok,
       evidence_oracle = oracle_ok, gap = gap_ok, prior = prior_ok)
}

register_current_identity_contract <- function(data, root) {
  control <- data$register_control[1L, , drop = FALSE]
  formal <- data$artifact_refs[
    data$artifact_refs$artifact_id == "ART-FORMAL-V100", , drop = FALSE]
  version_path <- file.path(root, "VERSION")
  version_lines <- if (file.exists(version_path)) {
    readLines(version_path, warn = FALSE, encoding = "UTF-8")
  } else character()
  current_version_ok <- length(version_lines) == 1L &&
    grepl("^[0-9]+\\.[0-9]+\\.[0-9]+$", version_lines[[1L]])
  current_entry_name <- if (current_version_ok) {
    paste0("SOP_GEO_001_v", version_lines[[1L]], ".R")
  } else ""
  current_entry_path <- file.path(root, current_entry_name)
  manifest_path <- file.path(root, "software_tree_manifest.tsv")
  manifest <- tryCatch(register_read_tsv(manifest_path), error = function(e) NULL)
  manifest_ok <- is.data.frame(manifest) &&
    identical(names(manifest), c("relative_posix_path", "role", "sha256")) &&
    nrow(manifest) > 0L && sum(manifest$role == "R_ENTRYPOINT") == 1L &&
    identical(manifest$relative_posix_path[manifest$role == "R_ENTRYPOINT"], current_entry_name) &&
    file.exists(current_entry_path) &&
    identical(manifest$sha256[manifest$relative_posix_path == current_entry_name],
              register_sha256_file(current_entry_path))
  current_manifest_sha <- if (file.exists(manifest_path)) {
    register_sha256_file(manifest_path)
  } else NA_character_
  formal_identity_ok <- nrow(formal) == 1L &&
    formal$artifact_kind == "FORMAL_RELEASE" && formal$version == "1.0.0" &&
    formal$git_commit == "ef68dad98993ab58ccdba126f48a59656f15f2d2" &&
    formal$git_tree == "656490e4428966b356869b1924cf4f85281d553e" &&
    formal$runtime_manifest_sha256 == "639501046d55644f9df2e86e0a606a517993e1dadf4806a564703c82bb734266" &&
    formal$file_sha256 == "670495ac8137c1b2e44f9b994023565ba9de6951f262af07fb4f337dda6a614c"
  separation_ok <- isTRUE(manifest_ok) && isTRUE(formal_identity_ok) &&
    !identical(current_version_ok && version_lines[[1L]] == "1.0.0", TRUE) &&
    !identical(current_manifest_sha, formal$runtime_manifest_sha256) &&
    !identical(current_entry_name, "SOP_GEO_001_v1.0.0.R")
  projection <- file.path(root, "register/generated/runtime_identity.tsv")
  historical_projection_ok <- if (file.exists(projection)) {
    projected <- tryCatch(register_read_tsv(projection), error = function(e) NULL)
    is.data.frame(projected) && nrow(projected) > 0L &&
      all(projected$artifact_id == "ART-FORMAL-V100") &&
      all(projected$runtime_manifest_sha256 == formal$runtime_manifest_sha256)
  } else FALSE
  list(
    schema = current_version_ok && manifest_ok,
    separation = separation_ok,
    formal_history = formal_identity_ok && historical_projection_ok
  )
}

register_current_generated_drift <- function(root) {
  generated <- register_generated_lines(root)
  paths <- setdiff(names(generated), "register/generated/runtime_identity.tsv")
  all(vapply(paths, function(path) {
    expected <- paste0(paste(generated[[path]], collapse = "\n"), "\n")
    actual_path <- file.path(root, path)
    file.exists(actual_path) && identical(rawToChar(register_read_raw(actual_path)), expected)
  }, logical(1L)))
}

register_current_snapshot_contract <- function(root) {
  snapshot_id <- register_snapshot_id(root)
  snapshot_dir <- file.path(root, "register/snapshots", snapshot_id)
  digest_path <- file.path(snapshot_dir, "canonical_member_digests.tsv")
  manifest_path <- file.path(snapshot_dir, "snapshot_manifest.tsv")
  if (!file.exists(digest_path) || !file.exists(manifest_path)) return(FALSE)
  expected_digest <- paste0(paste(register_digest_lines(root), collapse = "\n"), "\n")
  actual_digest <- rawToChar(register_read_raw(digest_path))
  manifest <- tryCatch(register_read_tsv(manifest_path), error = function(e) NULL)
  is.data.frame(manifest) && nrow(manifest) == 1L &&
    identical(actual_digest, expected_digest) &&
    identical(as.character(manifest$snapshot_id[[1L]]), snapshot_id) &&
    identical(as.character(manifest$canonical_content_hash[[1L]]), register_content_hash(root))
}

register_current_contract <- function(root = ".") {
  result <- register_empty_checks()
  all_checks <- tryCatch(
    register_validate(root, check_snapshot = FALSE, check_drift = FALSE,
                      include_reproducibility = FALSE),
    error = function(e) e
  )
  if (inherits(all_checks, "error")) {
    return(register_add_check(result, "CURRENT_REGISTER_CORE", FALSE,
                              conditionMessage(all_checks)))
  }
  core_ids <- c(
    "CANONICAL_MEMBERS_PRESENT", "RAW_UTF8", "RAW_BOM", "RAW_CR", "RAW_NUL",
    "RAW_C0_CONTROL", "RAW_DEL", "FINAL_LF", "TSV_PARSE", "HEADERS", "SORT_ORDER",
    "REQUIRED_FIELDS", "VOCABULARY", "DUPLICATE_ID", "ID_FORMAT", "DUPLICATE_OWNER",
    "DUPLICATE_CELL", "DUPLICATE_EXCLUSION_AXIS", "DENOMINATOR_29", "EXCLUSIONS_7",
    "REFERENCES", "ILLEGAL_STATUS_COMBINATION", "CAPABILITY_MINIMALITY", "EVIDENCE_BINDING",
    "INHERITED_EQUIVALENCE_ARTIFACT_ONLY", "PLATFORM_ARTIFACT_BINDING", "PLATFORM_OS_BINDING",
    "PLATFORM_ARCHITECTURE_BINDING", "PLATFORM_RUNTIME_ROLE_BINDING", "PLATFORM_STATE_BINDING",
    "CAPABILITY_AUTHORITY_CARDINALITY", "CAPABILITY_EVIDENCE_CARDINALITY", "EXCLUSION_CONTRACT",
    "PLATFORM_EVIDENCE_CARDINALITY", "GAP_CONTRACT", "CLAIM_PARTICIPATION", "EVIDENCE_PARTICIPATION",
    "REQUIRED_RELATIONS", "OWNER_DAG", "OWNER_EDGE_A_B_REQUIRED", "OWNER_EDGE_B_C_REQUIRED",
    "OWNER_EDGE_C_D_REQUIRED", "CLAIM_INTERSECTION", "V1_READY_PROHIBITED", "CANONICAL_CONTENT_HASH"
  )
  for (id in core_ids) {
    row <- all_checks[all_checks$check_id == id, , drop = FALSE]
    result <- register_add_check(result, id, nrow(row) == 1L && row$status == "PASS",
                                 if (nrow(row) == 1L) row$detail else "core Register check was not produced")
  }
  data <- register_load(root)
  identity <- register_current_identity_contract(data, root)
  result <- register_add_check(result, "CURRENT_SOURCE_IDENTITY", identity$schema,
                               "VERSION and root runtime manifest agree on the current entrypoint")
  result <- register_add_check(result, "FORMAL_HISTORY_SEPARATION", identity$separation,
                               "current root identity is not the frozen formal v1.0.0 identity")
  result <- register_add_check(result, "FORMAL_PROJECTION_PRESERVED", identity$formal_history,
                               "formal Register artifact and historical runtime projection remain exact")
  generated_ok <- tryCatch(register_current_generated_drift(root), error = function(e) FALSE)
  result <- register_add_check(result, "CURRENT_GENERATED_DRIFT", generated_ok,
                               "current Register projections are deterministic and drift-free")
  snapshot_ok <- tryCatch(register_current_snapshot_contract(root), error = function(e) FALSE)
  result <- register_add_check(result, "CURRENT_SNAPSHOT_DRIFT", snapshot_ok,
                               "current canonical Register snapshot reproduces canonical members")
  deterministic <- tryCatch({
    first <- register_generated_lines(root)
    second <- register_generated_lines(root)
    identical(first, second)
  }, error = function(e) FALSE)
  result <- register_add_check(result, "CURRENT_DETERMINISTIC_GENERATION", deterministic,
                               "two current Register projections are byte-identical")
  result
}

register_snapshot_candidate_reproducible <- function(root) {
  isTRUE(register_prove_snapshot_reproducible(root)$ok)
}

register_validate <- function(root = ".", check_snapshot = TRUE, check_drift = TRUE,
                              snapshot_dir = NULL, include_reproducibility = TRUE,
                              formal_root = NULL) {
  checks <- register_empty_checks()
  paths <- register_canonical_paths()
  full <- file.path(root, paths)
  exists <- file.exists(full)
  checks <- register_add_check(checks, "CANONICAL_MEMBERS_PRESENT", all(exists),
                               sprintf("%d/%d canonical members present", sum(exists), length(paths)))
  if (!all(exists)) return(checks)

  raw <- lapply(full, register_raw_contract)
  raw_value <- function(field, wanted) all(vapply(raw, function(x) identical(x[[field]], wanted), logical(1L)))
  checks <- register_add_check(checks, "RAW_UTF8", raw_value("utf8", TRUE), "canonical bytes are valid UTF-8")
  checks <- register_add_check(checks, "RAW_BOM", raw_value("bom", FALSE), "UTF-8 BOM absent")
  checks <- register_add_check(checks, "RAW_CR", raw_value("cr", FALSE), "CR absent")
  checks <- register_add_check(checks, "RAW_NUL", raw_value("nul", FALSE), "NUL absent")
  checks <- register_add_check(checks, "RAW_C0_CONTROL", raw_value("c0", FALSE),
                               "C0 controls other than TAB and LF absent")
  checks <- register_add_check(checks, "RAW_DEL", raw_value("del", FALSE), "DEL absent")
  checks <- register_add_check(checks, "FINAL_LF", raw_value("final_lf", TRUE), "all canonical files end in LF")
  if (!all(checks$status == "PASS")) {
    return(register_add_check(checks, "TSV_PARSE", FALSE, "raw-byte contract failed before TSV parsing"))
  }

  data <- tryCatch(register_load(root), error = function(e) e)
  if (inherits(data, "error")) return(register_add_check(checks, "TSV_PARSE", FALSE, conditionMessage(data)))
  checks <- register_add_check(checks, "TSV_PARSE", TRUE, "all canonical TSV files parsed")
  expected <- register_expected_headers(data)
  header_ok <- all(vapply(names(expected), function(type) {
    !is.null(data[[type]]) && identical(names(data[[type]]), expected[[type]])
  }, logical(1L)))
  checks <- register_add_check(checks, "HEADERS", header_ok, "headers match schema field order")

  record_types <- c("artifact_refs", "authority_refs", "capabilities", "claims", "evidence",
                    "exclusions", "gaps", "platform_qualification", "relations")
  sort_ok <- all(vapply(record_types, function(type) {
    key <- data[[type]][[1L]]
    identical(key, sort(key, method = "radix"))
  }, logical(1L)))
  sort_ok <- sort_ok && identical(order(data$record_fields$record_type,
    as.integer(data$record_fields$field_order), method = "radix"), seq_len(nrow(data$record_fields)))
  sort_ok <- sort_ok && identical(order(data$vocabulary$vocabulary_id,
    data$vocabulary$value, method = "radix"), seq_len(nrow(data$vocabulary)))
  checks <- register_add_check(checks, "SORT_ORDER", sort_ok, "canonical records use deterministic order")

  required_ok <- TRUE
  vocabulary_ok <- TRUE
  for (i in seq_len(nrow(data$record_fields))) {
    spec <- data$record_fields[i, ]
    if (is.null(data[[spec$record_type]])) next
    values <- data[[spec$record_type]][[spec$field_name]]
    if (spec$required == "YES" && any(!nzchar(values) | values == "NA")) required_ok <- FALSE
    if (spec$vocabulary_id != "NA") {
      allowed <- data$vocabulary$value[data$vocabulary$vocabulary_id == spec$vocabulary_id]
      if (any(!values %in% allowed)) vocabulary_ok <- FALSE
    }
  }
  checks <- register_add_check(checks, "REQUIRED_FIELDS", required_ok, "required values are present")
  checks <- register_add_check(checks, "VOCABULARY", vocabulary_ok, "controlled values are known")

  known_by_type <- lapply(record_types, function(type) data[[type]][[1L]])
  names(known_by_type) <- record_types
  ids <- unlist(known_by_type, use.names = FALSE)
  checks <- register_add_check(checks, "DUPLICATE_ID", !anyDuplicated(ids),
                               sprintf("%d globally unique IDs", length(unique(ids))))
  checks <- register_add_check(checks, "ID_FORMAT", all(grepl("^[A-Z][A-Z0-9.-]+$", ids)),
                               "stable uppercase ID syntax")
  checks <- register_add_check(checks, "DUPLICATE_OWNER",
                               !anyDuplicated(data$authority_refs$canonical_fact_key),
                               "canonical fact keys are unique")
  checks <- register_add_check(checks, "DUPLICATE_CELL", !anyDuplicated(data$capabilities$cell_key),
                               "capability cell keys are unique")
  checks <- register_add_check(checks, "DUPLICATE_EXCLUSION_AXIS", !anyDuplicated(data$exclusions$axis_key),
                               "exclusion axis keys are unique")

  expected_caps <- c(sprintf("CAP-DEL-%03d", 1:6), sprintf("CAP-ID-%03d", 1:4),
                     sprintf("CAP-OPS-%03d", 1:9), sprintf("CAP-OUT-%03d", 1:3),
                     sprintf("CAP-SRC-%03d", 1:6), "CAP-TERM-001")
  denominator_ok <- nrow(data$capabilities) == 29L &&
    setequal(data$capabilities$capability_id, expected_caps)
  checks <- register_add_check(checks, "DENOMINATOR_29", denominator_ok,
                               sprintf("%d rows and %d unique frozen IDs", nrow(data$capabilities),
                                       length(unique(data$capabilities$capability_id))))
  expected_exclusions <- sprintf("EXC-%03d", 1:7)
  exclusions_ok <- nrow(data$exclusions) == 7L &&
    setequal(data$exclusions$exclusion_id, expected_exclusions)
  checks <- register_add_check(checks, "EXCLUSIONS_7", exclusions_ok, "7 frozen exclusion IDs")

  all_known <- unique(ids)
  reference_ok <- TRUE
  for (i in seq_len(nrow(data$record_fields))) {
    spec <- data$record_fields[i, ]
    if (spec$reference_type == "NA" || is.null(data[[spec$record_type]])) next
    values <- data[[spec$record_type]][[spec$field_name]]
    values <- values[values != "NA"]
    allowed <- if (spec$reference_type == "ANY_ID") all_known else known_by_type[[spec$reference_type]]
    if (any(!values %in% allowed)) reference_ok <- FALSE
  }
  endpoint_types <- list(
    ARTIFACT_ACCEPTED_BY_AUTHORITY = c("artifact_refs", "authority_refs"),
    ARTIFACT_AUTHORIZED_BY_AUTHORITY = c("artifact_refs", "authority_refs"),
    DEVELOPMENT_DESCENDS_FROM = c("artifact_refs", "artifact_refs"),
    SUPPORTED_BY_EVIDENCE = c("capabilities", "evidence"),
    QUALIFIED_ON_PLATFORM = c("capabilities", "platform_qualification"),
    AFFECTED_BY_GAP = c("capabilities", "gaps"),
    CLAIM_REQUIRES_CAPABILITY = c("claims", "capabilities"),
    CLAIM_REQUIRES_EVIDENCE = c("claims", "evidence"),
    CLAIM_REQUIRES_PLATFORM = c("claims", "platform_qualification"),
    CLAIM_BLOCKED_BY_GAP = c("claims", "gaps"),
    CLAIM_REPORTS_GAP = c("claims", "gaps"),
    CURRENT_CANDIDATE_CLAIM = c("artifact_refs", "claims"),
    EVIDENCE_ACCEPTED_BY_AUTHORITY = c("evidence", "authority_refs"),
    VERIFIED_EQUIVALENCE = c("artifact_refs", "artifact_refs"),
    VERIFIED_EQUIVALENCE_ARTIFACT_ONLY = c("artifact_refs", "artifact_refs"),
    GAP_EVIDENCED_BY = c("gaps", "evidence"),
    OWNER_DEPENDS_ON = c("authority_refs", "authority_refs"),
    REFERENCES_AUTHORITY = c("capabilities", "authority_refs")
  )
  id_types <- setNames(rep(record_types, vapply(known_by_type, length, integer(1L))), ids)
  type_for <- function(id) {
    value <- unique(unname(id_types[names(id_types) == id]))
    if (length(value) == 1L) value else NA_character_
  }
  for (i in seq_len(nrow(data$relations))) {
    relation <- data$relations[i, ]
    expected_types <- endpoint_types[[relation$relation_type]]
    from_type <- type_for(relation$from_id)
    to_type <- type_for(relation$to_id)
    if (is.null(expected_types) || is.na(from_type) || is.na(to_type) ||
        from_type != expected_types[1L] || to_type != expected_types[2L]) reference_ok <- FALSE
  }
  checks <- register_add_check(checks, "REFERENCES", reference_ok,
                               "references resolve to exact legal endpoint types")

  capability_combo <- with(data$capabilities,
    (applicability_state == "FORBIDDEN_BY_CONTRACT" & support_disposition %in% c("UNSUPPORTED", "NOT_APPLICABLE")) |
    (applicability_state == "MAINTAINER_ONLY" & support_disposition == "SUPPORTED_FOR_FORMAL_ARTIFACT_ONLY") |
    (applicability_state == "CONDITIONAL_IN_SCOPE" & support_disposition %in% c("SUPPORTED_CONDITIONAL", "PARTIAL", "UNSUPPORTED")) |
    (applicability_state == "IN_SCOPE" & support_disposition %in% c("SUPPORTED", "SUPPORTED_CONDITIONAL", "PARTIAL")) |
    (applicability_state == "OUT_OF_SCOPE" & support_disposition == "NOT_APPLICABLE"))
  evidence_combo <- with(data$evidence,
    (evidence_state %in% c("DIRECT_CURRENT_VERSION_RUN", "INHERITED_BY_VERIFIED_EQUIVALENCE", "SYNTHETIC_ONLY") & result_state == "PASS") |
    (evidence_state %in% c("EVIDENCE_GAP", "NOT_RUN") & result_state == "NOT_RUN") |
    (evidence_state == "OUT_OF_SCOPE" & result_state == "NOT_APPLICABLE"))
  checks <- register_add_check(checks, "ILLEGAL_STATUS_COMBINATION",
                               all(capability_combo) && all(evidence_combo),
                               "capability and evidence dimensions remain separate")
  capability_minimal <- identical(names(data$capabilities), expected$capabilities) &&
    all(grepl("^[A-Z0-9_]+$", data$capabilities$cell_key)) &&
    !any(grepl("GSE[0-9]|PASS|FAIL|WSL|LINUX|MACOS|GAP-",
               apply(data$capabilities, 1L, paste, collapse = " ")))
  checks <- register_add_check(checks, "CAPABILITY_MINIMALITY", capability_minimal,
                               "capability rows do not copy evidence platform gap or claim prose")

  accepted <- data$evidence$validity_state == "ACCEPTED"
  evidence_binding <- all(nzchar(data$evidence$artifact_id[accepted])) &&
    all(nzchar(data$evidence$oracle_authority_id[accepted])) &&
    all(nzchar(data$evidence$scope_key[accepted])) &&
    all(nzchar(data$evidence$os_class[accepted])) &&
    all(nzchar(data$evidence$architecture[accepted])) &&
    all(nzchar(data$evidence$runtime_role[accepted]))
  checks <- register_add_check(checks, "EVIDENCE_BINDING", evidence_binding,
                               "accepted evidence binds artifact oracle scope and four platform axes")
  platform_axes <- register_platform_axis_checks(data)
  checks <- register_add_check(checks, "INHERITED_EQUIVALENCE_ARTIFACT_ONLY", platform_axes$inherited,
                               "inherited evidence changes artifact only through typed equivalence")
  checks <- register_add_check(checks, "PLATFORM_ARTIFACT_BINDING", platform_axes$artifact,
                               "platform artifact equals evidence artifact")
  checks <- register_add_check(checks, "PLATFORM_OS_BINDING", platform_axes$os,
                               "platform OS class equals evidence OS class")
  checks <- register_add_check(checks, "PLATFORM_ARCHITECTURE_BINDING", platform_axes$architecture,
                               "platform architecture equals evidence architecture")
  checks <- register_add_check(checks, "PLATFORM_RUNTIME_ROLE_BINDING", platform_axes$runtime_role,
                               "platform runtime role equals evidence runtime role")
  checks <- register_add_check(checks, "PLATFORM_STATE_BINDING", platform_axes$state,
                               "qualification state binds accepted evidence semantics")

  participation <- register_participation_checks(data)
  checks <- register_add_check(checks, "CAPABILITY_AUTHORITY_CARDINALITY", participation$cap_authority,
                               "each capability has exactly one valid science authority and product owner field")
  checks <- register_add_check(checks, "CAPABILITY_EVIDENCE_CARDINALITY", participation$cap_evidence,
                               "each capability has exactly one required evidence relation")
  checks <- register_add_check(checks, "EXCLUSION_CONTRACT", participation$exclusion,
                               "each exclusion has reason and authority")
  checks <- register_add_check(checks, "PLATFORM_EVIDENCE_CARDINALITY", participation$platform,
                               "each platform qualification binds exactly one evidence record")
  checks <- register_add_check(checks, "GAP_CONTRACT", participation$gap,
                               "each gap binds authority Stage 3 impact and v1 impact")
  checks <- register_add_check(checks, "CLAIM_PARTICIPATION", participation$claim,
                               "each claim satisfies its kind-specific relation contract")
  checks <- register_add_check(checks, "EVIDENCE_PARTICIPATION", participation$evidence,
                               "every evidence record participates in a required consumer relation")
  checks <- register_add_check(checks, "REQUIRED_RELATIONS", participation$required_relations,
                               "all required relation and participation contracts are present")
  checks <- register_add_check(checks, "OWNER_DAG", !register_has_owner_cycle(data$relations),
                               "Owner dependency graph is acyclic")
  checks <- register_add_check(checks, "OWNER_EDGE_A_B_REQUIRED",
                               register_owner_edge_present(data$relations, "AUTH-OWNER-B", "AUTH-OWNER-A"),
                               "Owner B requires Owner A")
  checks <- register_add_check(checks, "OWNER_EDGE_B_C_REQUIRED",
                               register_owner_edge_present(data$relations, "AUTH-OWNER-C", "AUTH-OWNER-B"),
                               "Owner C requires Owner B")
  checks <- register_add_check(checks, "OWNER_EDGE_C_D_REQUIRED",
                               register_owner_edge_present(data$relations, "AUTH-OWNER-D", "AUTH-OWNER-C"),
                               "Owner D requires Owner C")

  checks <- register_add_check(checks, "CLAIM_INTERSECTION", register_claim_intersection(data),
                               "claims equal capability evidence platform and blocking-gap intersection")
  if (!is.null(formal_root)) {
    reconciliation <- register_formal_record_contract(data, formal_root)
    checks <- register_add_check(checks, "CURRENT_CANDIDATE_BINDING", reconciliation$candidate,
                                 "historical candidate and formal product bind exact tagged source, archive and evidence identities")
    checks <- register_add_check(checks, "STAGE3_ACCEPTED_CHECKPOINT_INVARIANT", reconciliation$stage3,
                                 "accepted Stage 3 artifact identity and PI acceptance relation remain exact")
    checks <- register_add_check(checks, "CURRENT_CLAIM_ARTIFACT_BINDING", reconciliation$claims,
                                 "historical claim relation set binds only the control-selected candidate")
    checks <- register_add_check(checks, "SEAM_ACCEPTANCE_AUTHORITY_BINDING",
                                 reconciliation$acceptance_authority,
                                 "seam acceptance authority is the exact accepted PI decision artifact")
    checks <- register_add_check(checks, "SEAM_EVIDENCE_ACCEPTANCE_BINDING",
                                 reconciliation$evidence_acceptance,
                                 "historical evidence records are accepted only by the seam PI authority")
    checks <- register_add_check(checks, "SEAM_EVIDENCE_ORACLE_BINDING",
                                 reconciliation$evidence_oracle,
                                 "historical evidence uses the exact report authority")
    checks <- register_add_check(checks, "GAP_001_RECONCILIATION", reconciliation$gap,
                                 "GAP-001 retains history and binds accepted remediation evidence and authority")
    checks <- register_add_check(checks, "PRIOR_SNAPSHOT_IMMUTABILITY", reconciliation$prior,
                                 "frozen prior snapshot directories match the canonical inventory hash")
  }
  open_v1 <- data$gaps$v1_blocking == "YES" & data$gaps$gap_state != "RESOLVED"
  bad_ready <- any(grepl("(?<!NOT_)READY_FOR_V1_0", data$claims$statement, perl = TRUE) &
                     data$claims$claim_state %in% c("ALLOWED", "ALLOWED_WITH_QUALIFIER"))
  checks <- register_add_check(checks, "V1_READY_PROHIBITED", !bad_ready,
                               sprintf("%d unresolved v1-blocking gaps and no READY claim", sum(open_v1)))
  content_hash <- tryCatch(register_content_hash(root), error = function(e) NA_character_)
  snapshot_id <- if (is.na(content_hash)) NA_character_ else register_snapshot_id(root)
  checks <- register_add_check(checks, "CANONICAL_CONTENT_HASH",
                               !is.na(content_hash) && grepl("^[0-9a-f]{64}$", content_hash),
                               paste("content_hash", content_hash, "snapshot_id", snapshot_id))

  if (check_drift) {
    drift <- tryCatch(register_check_generated_and_drift(root), error = function(e) conditionMessage(e))
    drift_ok <- is.list(drift) && isTRUE(drift$ok)
    checks <- register_add_check(checks, "GENERATED_CURRENT_DRIFT", drift_ok,
      if (drift_ok) sprintf("%d generated/current targets byte-exact", drift$count) else as.character(drift))
  }
  reproducible <- NULL
  if (include_reproducibility) {
    reproducible <- tryCatch(register_prove_snapshot_reproducible(root), error = function(e) {
      list(ok = FALSE, detail = conditionMessage(e))
    })
    checks <- register_add_check(checks, "SNAPSHOT_REPRODUCIBLE", isTRUE(reproducible$ok),
      if (isTRUE(reproducible$ok)) reproducible$detail else paste("reproducibility proof failed", reproducible$detail))
  }

  if (check_snapshot) {
    if (is.null(snapshot_dir)) snapshot_dir <- file.path(root, "register/snapshots", register_snapshot_id(root))
    checks <- rbind(checks, register_verify_snapshot(root, snapshot_dir, reproducible))
  }
  checks
}

register_validation_pass <- function(checks) nrow(checks) > 0L && all(checks$status == "PASS")

register_checks_with_overall <- function(checks) {
  summary <- data.frame(check_id = "OVERALL", status = if (register_validation_pass(checks)) "PASS" else "FAIL",
                        detail = sprintf("functional_checks_passed=%d functional_checks_total=%d",
                                         sum(checks$status == "PASS"), nrow(checks)),
                        stringsAsFactors = FALSE)
  rbind(checks, summary)
}

register_validation_report <- function(functional_checks) {
  catalog <- register_functional_check_catalog()
  if (!identical(functional_checks$check_id, catalog) || anyDuplicated(functional_checks$check_id)) {
    register_stop("VALIDATION_REPORT_FUNCTIONAL_SET", "functional checks do not match the unique catalog")
  }
  register_checks_with_overall(functional_checks)
}

register_base_functional_checks <- function(root = ".") {
  checks <- register_validate(root, check_snapshot = FALSE, check_drift = TRUE,
                              include_reproducibility = FALSE)
  expected <- head(register_functional_check_catalog(), -1L)
  if (!identical(checks$check_id, expected)) {
    register_stop("VALIDATION_REPORT_FUNCTIONAL_SET", "base functional checks are incomplete or out of order")
  }
  checks
}

register_candidate_final_report <- function(root = ".", reproducible = TRUE) {
  base <- register_base_functional_checks(root)
  detail <- if (isTRUE(reproducible))
    "two independent temporary final snapshot builds are byte-identical and pass read-only semantic verification" else
    "temporary final snapshot reproducibility or semantic verification failed"
  checks <- register_add_check(base, "SNAPSHOT_REPRODUCIBLE", isTRUE(reproducible), detail)
  register_validation_report(checks)
}

register_expected_final_report <- function(root = ".") {
  proof <- register_prove_snapshot_reproducible(root)
  register_candidate_final_report(root, isTRUE(proof$ok))
}

register_expected_final_report_bytes <- function(root = ".") {
  register_render_tsv_bytes(register_expected_final_report(root))
}

register_publish_final_validation_report <- function(root = ".",
  relative_path = "register/validation/register_validation.tsv") {
  report <- register_expected_final_report(root)
  if (!all(report$status == "PASS")) {
    register_stop("VALIDATION_REPORT_REQUIRED_PASS", "deterministic final report contains a failure")
  }
  target <- file.path(root, relative_path)
  dir.create(dirname(target), recursive = TRUE, showWarnings = FALSE)
  stage <- tempfile(".register-validation-", tmpdir = dirname(target))
  on.exit(if (file.exists(stage)) unlink(stage), add = TRUE)
  register_write_tsv(report, stage)
  if (!file.rename(stage, target)) register_stop("VALIDATION_REPORT_PUBLICATION", "atomic report publication failed")
  invisible(report)
}

register_formal_runtime_manifest <- function(root) {
  data <- register_load(root)
  formal <- data$artifact_refs[data$artifact_refs$artifact_id == "ART-FORMAL-V100", , drop = FALSE]
  if (nrow(formal) != 1L) stop("formal v1.0.0 artifact record is missing")
  object <- paste0(formal$git_commit, ":software_tree_manifest.tsv")
  lines <- suppressWarnings(system2("git", c("-C", root, "cat-file", "blob", object), stdout = TRUE, stderr = TRUE))
  status <- attr(lines, "status")
  if (!is.null(status) && status != 0L) lines <- character()
  if (!length(lines)) {
    projection_path <- file.path(root, "register/generated/runtime_identity.tsv")
    if (!file.exists(projection_path)) stop("formal v1.0.0 software manifest cannot be read")
    projection <- register_read_tsv(projection_path)
    if (!is.data.frame(projection) || !nrow(projection) ||
        any(projection$artifact_id != "ART-FORMAL-V100")) {
      stop("formal v1.0.0 runtime projection is invalid")
    }
    return(data.frame(
      relative_posix_path = projection$relative_posix_path,
      role = projection$role, sha256 = projection$sha256,
      stringsAsFactors = FALSE
    ))
  }
  path <- tempfile("formal-runtime-manifest-")
  on.exit(unlink(path), add = TRUE)
  register_write_lines(lines, path)
  if (!identical(register_sha256_file(path), formal$runtime_manifest_sha256)) {
    stop("formal v1.0.0 software manifest hash does not match Register")
  }
  register_read_tsv(path)
}

register_generated_lines <- function(root) {
  data <- register_load(root)
  control <- data$register_control[1L, ]
  snapshot_id <- register_snapshot_id(root)
  formal_id <- control$formal_product_artifact_id
  caps <- data$capabilities
  capability_support <- c(
    "snapshot_id\tregister_revision_id\tcapability_id\tdomain\tapplicability_state\tsupport_disposition",
    paste(snapshot_id, control$register_revision_id, caps$capability_id, caps$domain,
          caps$applicability_state, caps$support_disposition, sep = "\t")
  )
  allowed <- data$claims[data$claims$claim_state %in% c("ALLOWED", "ALLOWED_WITH_QUALIFIER"), , drop = FALSE]
  allowed_claims <- c(
    "# Register-derived allowed claims", "",
    paste0("Register revision: `", control$register_revision_id, "`"),
    paste0("Proposed snapshot: `", snapshot_id, "`"),
    paste0("Formal product: `", formal_id, "` (`", control$formal_product_state, "`)"),
    paste0("Promoted source candidate: `", control$candidate_artifact_id, "`"),
    "Formal Register closure state: `RELEASE_PUBLISHED_AND_VERIFIED`", "",
    "These are deterministic projections. Formal product claims are bound to the exact published artifact; older Stage 2 and pre-RC claim IDs remain historical facts.", "",
    vapply(seq_len(nrow(allowed)), function(i) paste0("- `", allowed$claim_id[i], "` (`",
      allowed$claim_state[i], "`, `", allowed$artifact_id[i], "`): ", allowed$statement[i]), character(1L))
  )
  runtime <- register_formal_runtime_manifest(root)
  runtime_identity <- c(
    "artifact_id\truntime_manifest_sha256\trelative_posix_path\trole\tsha256",
    paste(formal_id, data$artifact_refs$runtime_manifest_sha256[
            match(formal_id, data$artifact_refs$artifact_id)],
          runtime$relative_posix_path, runtime$role, runtime$sha256, sep = "\t")
  )
  s2 <- data$artifact_refs[grepl("^ART-DOC-S2-", data$artifact_refs$artifact_id), , drop = FALSE]
  s2 <- s2[order(s2$artifact_id, method = "radix"), , drop = FALSE]
  accepted_index <- c(
    "# Historical accepted Stage 2 evidence foundation", "",
    paste0("Register revision: `", control$register_revision_id, "`; proposed snapshot: `", snapshot_id, "`."), "",
    "The PI decision establishes Stage 2.1-2.10 as COMPLETE / PASS / ACCEPTED historical foundations. They do not define the current candidate artifact identity. Report-local earlier pending wording is time-scoped.", "",
    vapply(seq_len(nrow(s2)), function(i) {
      label <- sub("ART-DOC-S2-", "Stage 2.", s2$artifact_id[i], fixed = TRUE)
      paste0("- `", label, "` — [`", s2$artifact_id[i], "`](../../", s2$reference[i], ")")
    }, character(1L))
  )
  list(
    "register/generated/capability_support.tsv" = capability_support,
    "register/generated/allowed_claims.md" = allowed_claims,
    "register/generated/runtime_identity.tsv" = runtime_identity,
    "register/generated/accepted_stage2_evidence.md" = accepted_index
  )
}

register_block <- function(id, body) c(paste0("<!-- REGISTER:", id, ":BEGIN -->"), body,
                                        paste0("<!-- REGISTER:", id, ":END -->"))

register_expected_blocks <- function(root) {
  data <- register_load(root)
  control <- data$register_control[1L, ]
  snapshot_id <- register_snapshot_id(root)
  runtime <- register_formal_runtime_manifest(root)
  formal_id <- control$formal_product_artifact_id
  formal <- data$artifact_refs[data$artifact_refs$artifact_id == formal_id, , drop = FALSE]
  candidate <- data$artifact_refs[data$artifact_refs$artifact_id == control$candidate_artifact_id, , drop = FALSE]
  gap1 <- data$gaps[data$gaps$gap_id == "GAP-001", , drop = FALSE]
  remaining_v1 <- data$gaps$gap_id[data$gaps$v1_blocking == "YES" & data$gaps$gap_state != "RESOLVED"]
  counts <- table(data$capabilities$support_disposition)
  state <- function(id) data$platform_qualification$qualification_state[
    match(id, data$platform_qualification$platform_id)]
  list(
    ROOT_CURRENT_STATUS = register_block("ROOT_CURRENT_STATUS", c(
      paste0("Canonical current facts: Register revision `", control$register_revision_id,
             "`, proposed snapshot `", snapshot_id, "` (`PENDING_PI_REVIEW`)."), "",
      paste0("- Formal product `", formal_id, "`: v", formal$version, ", `", control$formal_product_state, "`, source commit `", formal$git_commit,
             "`, tree `", formal$git_tree, "`."),
      paste0("- Promoted source candidate `", control$candidate_artifact_id, "`: v",
             candidate$version, ", `", control$candidate_state, "`, commit `", candidate$git_commit,
             "`, tree `", candidate$git_tree, "`."),
      "- Accepted Stage 3 checkpoint `ART-STAGE3-SEAM-ACCEPTED` remains immutable and is the exact ancestor of this development line.",
      "- Formal v0.8.1 remains a historical artifact; the exact `v1.0.0` candidate/archive is promoted to the formal release identity through verified equivalence.",
      "- Six-domain RC audit, annotated tag, GitHub Release, exact assets, and remote readback are PASS for the exact WSL x86_64 formal product.",
      "- Formal release support is WSL x86_64 only; native Linux and macOS arm64 remain post-v1 deferred qualification work.",
      "- The current production entrypoint is derived from `VERSION` and the root manifest; it is a development-source identity and is not `ART-FORMAL-V100`. Register tooling is outside the runtime closure."
    )),
    ROOT_PLATFORM = register_block("ROOT_PLATFORM", c(
      paste0("Formal v0.8.1 WSL x86_64 user use is `", state("PLAT-FORMAL-WSL"), "`; formal native macOS arm64 user use is `", state("PLAT-FORMAL-MAC"), "` only under its exact historical artifact lineage."), "",
      paste0("Formal v1.0.0 support is limited to WSL x86_64: `PLAT-FORMAL-V100-WSL` is `", state("PLAT-FORMAL-V100-WSL"), "` for Ubuntu 24.04.1 WSL2 x86_64. Ordinary native Linux and macOS arm64 are `POST_V1_DEFERRED` qualification work, not failures or incompatibilities. No platform status is inherited from historical macOS, WSL, or static Darwin tests; accepted Stage 3 evidence remains bound only to `ART-STAGE3-SEAM-ACCEPTED`.")
    )),
    ROOT_SCIENCE = register_block("ROOT_SCIENCE", c(
      paste0("The canonical denominator is 29/29 unique capability cells plus 7/7 excluded axes (`AUTH-STAGE1-SCIENCE`). Current dispositions are ", paste(paste0(names(counts), "=", as.integer(counts)), collapse = ", "), "."), "",
      paste0("The Register records applicability and support only; Stage 1 owns scientific definitions and the Owner A→B→C→D DAG owns runtime decisions. `GAP-001` retains `MIXED_RESPONSIBILITY` / `OWNER_AUTHORITY_CONTRADICTION` history and is now `", gap1$gap_state, "` with `", gap1$stage3_impact, "`. Formal v1.0.0 closure has no remaining v1 blockers; post-v1 platform work remains explicitly deferred.")
    )),
    ROOT_EVIDENCE = register_block("ROOT_EVIDENCE", c(
      "Accepted WSL evidence remains bound to exact Stage 3 artifact `ART-STAGE3-SEAM-ACCEPTED`: `EVD-S3-SEAM-TARGETED`, `EVD-S3-OWNER-CLOSURE`, and `EVD-S3-REAL-EXACT`. It is not silently rebound to the v1.0.0 candidate.", "",
      paste0("`EVD-FORMAL-V100-RELEASE-IDENTITY` records the exact annotated tag, GitHub Release, archive, checksum assets, and remote readback for `", formal_id, "`; `EVD-FORMAL-V100-WSL-USE` inherits only the exact candidate/archive WSL qualification through artifact-only verified equivalence. The Stage 8.6 audit remains accepted evidence, and `GAP-009` is an accepted nonblocking limitation while `GAP-012` is resolved by the formal identity closure.")
    )),
    DOCS_EVIDENCE_INDEX = register_block("DOCS_EVIDENCE_INDEX", c(
      paste0("The deterministic historical Stage 2 evidence projection is [`register/generated/accepted_stage2_evidence.md`](../register/generated/accepted_stage2_evidence.md), bound to proposed snapshot `", snapshot_id, "`."), "",
      paste0("It covers accepted Stage 2.1 through Stage 2.10 as historical foundation. Formal `", formal_id, "` is the published v1.0.0 identity; source, archive, WSL qualification, and six-domain RC evidence remain bound through exact artifact relations. Accepted Stage 3 evidence remains artifact-specific.")
    )),
    SOFTWARE_IDENTITY = register_block("SOFTWARE_IDENTITY", c(
      "The sole canonical runtime member list is the repository-root [`software_tree_manifest.tsv`](../software_tree_manifest.tsv). This document does not duplicate its rows.", "",
      paste0("For exact formal product `", formal_id, "`, the historical tagged manifest has ", nrow(runtime), " runtime components and SHA-256 `", formal$runtime_manifest_sha256, "`. The deterministic non-authoritative projection is [`register/generated/runtime_identity.tsv`](../register/generated/runtime_identity.tsv), bound to proposed snapshot `", snapshot_id, "`. The current root manifest is checked separately and never substitutes for this formal object."), "",
      "Register tools, generated views, validation output, snapshots, docs, and tests are outside `SOP_GEO_SOFTWARE_TREE_SHA256_V1`."
    )),
    CLI_CURRENT_STATUS = register_block("CLI_CURRENT_STATUS", c(
      paste0("This guide distinguishes historical formal product `ART-FORMAL-V081` (v0.8.1) from published formal product `", formal_id, "` (v1.0.0)."), "",
      paste0("The formal product is `", control$formal_product_state, "` and the promoted source candidate is `", control$candidate_artifact_id, "`. The six-domain RC audit, annotated tag, GitHub Release, exact assets, and remote readback are complete for the WSL x86_64 scope; native Linux and macOS arm64 remain post-v1 deferred. Current facts are bound to Register snapshot `", snapshot_id, "` (`PENDING_PI_REVIEW`).")
    )),
    CLI_PLATFORM = register_block("CLI_PLATFORM", c(
      paste0("Formal v0.8.1 and accepted Stage 3 qualifications remain artifact-specific. Formal v1.0.0 support is limited to WSL x86_64, with exact qualification recorded in `PLAT-FORMAL-V100-WSL`."), "",
      "Ordinary native Linux and macOS arm64 are `POST_V1_DEFERRED` qualification work, not failures or incompatibilities. Historical v0.8.1 macOS arm64 qualification is not inherited by v1.0.0; native Windows, bundled R, automatic update/upgrade/rollback, and private-GitHub authentication remain outside the contract."
    )),
    INSTALL_CURRENT_STATUS = register_block("INSTALL_CURRENT_STATUS", c(
      paste0("This contract is interpreted through Register revision `", control$register_revision_id,
             "` and snapshot `", snapshot_id, "` (`PENDING_PI_REVIEW`). Formal `", formal_id, "` is `",
             control$formal_product_state, "`; `", control$candidate_artifact_id, "` is the promoted source candidate retained for provenance."), "",
      "Installation lifecycle capability (`CAP-OPS-004` through `CAP-OPS-006`) is conditional and platform claims require exact artifact, OS, architecture, runtime role, and accepted evidence."
    )),
    INSTALL_PLATFORM = register_block("INSTALL_PLATFORM", c(
      "For formal `ART-FORMAL-V081`, WSL x86_64 and native macOS arm64 user installation/use are qualified only under their exact evidence records. The macOS lineage uses artifact-only verified equivalence and preserves exact OS, architecture, and runtime role. The formal Linux/GNU builder record is maintainer-only and formal-artifact-only.", "",
      paste0("For formal product `", formal_id, "`, exact artifact relation `ART-DEV-V100-WSL-ARCHIVE` → `", formal_id, "` records WSL x86_64 user installation/use on Ubuntu 24.04.1 WSL2 x86_64. Ordinary native Linux and macOS arm64 are `POST_V1_DEFERRED` qualification work, not failures or incompatibilities; the formal v0.8.1 macOS qualification remains artifact-specific. Native Windows, bundled R, automatic update/upgrade/rollback, and private-GitHub authentication remain outside the contract.")
    )),
    TESTS_CURRENT_STATUS = register_block("TESTS_CURRENT_STATUS", c(
      paste0("The formal product is `", formal_id, "` (`", control$formal_product_state,
             "`), with promoted source candidate `", control$candidate_artifact_id, "`, bound to Register revision `", control$register_revision_id, "` and snapshot `", snapshot_id, "` (`PENDING_PI_REVIEW`)."), "",
      "The exact v1.0.0 archive has WSL x86_64 qualification on Ubuntu 24.04.1 WSL2 x86_64; the six-domain RC audit and formal identity readback are PASS. Ordinary native Linux and macOS arm64 are `POST_V1_DEFERRED` qualification work, not failures or incompatibilities. GAP-012 is resolved by the exact tag/Release/archive/checksum closure. Accepted Stage 3 seam evidence and historical v0.8.1 macOS qualification remain bound to their exact artifacts."
    )),
    TESTS_STAGE2_INDEX = register_block("TESTS_STAGE2_INDEX", c(
      "Accepted Stage 2 checkpoints are 2.1 (30/30), 2.2 (27/27), 2.3 (40/40 plus 52/52 controlled), 2.4 (71/71; 172 assertions), 2.5 (100/100; 229 assertions), 2.6 (78/78; 228 assertions), 2.7 Owner A (16/16; 48 assertions), 2.8 Owner B (18/18; 72 assertions), 2.9 Owner C (50/50; 200 assertions), and 2.10 Owner D (89/89; 523 assertions).", "",
      "The deterministic accepted-report link projection is [`register/generated/accepted_stage2_evidence.md`](../register/generated/accepted_stage2_evidence.md). Stage 1 scientific acceptance remains 177/177 with 4/4 exact real-GEO comparators and numeric tolerance NONE."
    ))
  )
}

register_block_locations <- function() {
  list(
    "README.md" = c("ROOT_CURRENT_STATUS", "ROOT_PLATFORM", "ROOT_SCIENCE", "ROOT_EVIDENCE"),
    "docs/README.md" = "DOCS_EVIDENCE_INDEX",
    "docs/software_tree_identity_v1.md" = "SOFTWARE_IDENTITY",
    "docs/local_cli_guide.md" = c("CLI_CURRENT_STATUS", "CLI_PLATFORM"),
    "docs/installation_contract_v1.md" = c("INSTALL_CURRENT_STATUS", "INSTALL_PLATFORM")
  )
}

register_replace_block <- function(lines, id, replacement) {
  begin <- paste0("<!-- REGISTER:", id, ":BEGIN -->")
  end <- paste0("<!-- REGISTER:", id, ":END -->")
  first <- which(lines == begin)
  last <- which(lines == end)
  if (length(first) != 1L || length(last) != 1L || first >= last) stop("invalid generated block: ", id)
  c(if (first > 1L) lines[seq_len(first - 1L)] else character(), replacement,
    if (last < length(lines)) lines[(last + 1L):length(lines)] else character())
}

register_generate <- function(root = ".") {
  generated <- register_generated_lines(root)
  for (path in names(generated)) register_write_lines(generated[[path]], file.path(root, path))
  blocks <- register_expected_blocks(root)
  for (path in names(register_block_locations())) {
    full <- file.path(root, path)
    lines <- readLines(full, warn = FALSE, encoding = "UTF-8")
    for (id in register_block_locations()[[path]]) lines <- register_replace_block(lines, id, blocks[[id]])
    register_write_lines(lines, full)
  }
  invisible(c(names(generated), names(register_block_locations())))
}

register_check_generated_and_drift <- function(root = ".") {
  generated <- register_generated_lines(root)
  bad <- character()
  for (path in names(generated)) {
    expected <- paste0(paste(generated[[path]], collapse = "\n"), "\n")
    full <- file.path(root, path)
    actual <- if (file.exists(full)) rawToChar(register_read_raw(full)) else ""
    if (!identical(actual, expected)) bad <- c(bad, path)
  }
  blocks <- register_expected_blocks(root)
  for (path in names(register_block_locations())) {
    lines <- readLines(file.path(root, path), warn = FALSE, encoding = "UTF-8")
    for (id in register_block_locations()[[path]]) {
      begin <- which(lines == paste0("<!-- REGISTER:", id, ":BEGIN -->"))
      end <- which(lines == paste0("<!-- REGISTER:", id, ":END -->"))
      valid <- length(begin) == 1L && length(end) == 1L && begin < end &&
        identical(lines[begin:end], blocks[[id]])
      if (!valid) bad <- c(bad, paste0(path, "#", id))
    }
  }
  if (length(bad)) stop("drift: ", paste(bad, collapse = ", "))
  list(ok = TRUE, count = length(generated) + sum(vapply(register_block_locations(), length, integer(1L))))
}

register_accepted_evidence_ids <- function(root) {
  evidence <- register_read_tsv(file.path(root, "register/records/evidence.tsv"))
  paste(sort(unique(evidence$evidence_id[evidence$validity_state == "ACCEPTED"]), method = "radix"),
        collapse = ";")
}

register_report_contract_checks <- function(root, report_bytes, expected_bytes = NULL) {
  checks <- register_empty_checks()
  report <- tryCatch(register_read_tsv_bytes(report_bytes), error = function(e) e)
  parsed <- !inherits(report, "error")
  checks <- register_add_check(checks, "VALIDATION_REPORT_PARSE", parsed,
    if (parsed) "validation report parsed" else conditionMessage(report))
  if (!parsed) return(checks)

  header_ok <- identical(names(report), c("check_id", "status", "detail"))
  checks <- register_add_check(checks, "VALIDATION_REPORT_HEADER", header_ok,
                               "validation report has the exact three-column header")
  if (!header_ok) return(checks)

  catalog <- register_functional_check_catalog()
  functional <- report[report$check_id != "OVERALL", , drop = FALSE]
  overall <- report[report$check_id == "OVERALL", , drop = FALSE]
  functional_set <- identical(functional$check_id, catalog)
  checks <- register_add_check(checks, "VALIDATION_REPORT_FUNCTIONAL_SET", functional_set,
                               "functional row IDs exactly match the unique catalog in stable order")
  allowed_ids <- c(catalog, "OVERALL")
  unexpected <- any(!report$check_id %in% allowed_ids) || anyDuplicated(functional$check_id)
  checks <- register_add_check(checks, "VALIDATION_REPORT_UNEXPECTED_ROWS", !unexpected,
                               "no unexpected or duplicate functional rows")
  checks <- register_add_check(checks, "VALIDATION_REPORT_OVERALL_CARDINALITY", nrow(overall) == 1L,
                               "OVERALL occurs exactly once")
  checks <- register_add_check(checks, "VALIDATION_REPORT_REPRODUCIBLE_CARDINALITY",
    sum(report$check_id == "SNAPSHOT_REPRODUCIBLE") == 1L,
    "SNAPSHOT_REPRODUCIBLE occurs exactly once")
  required_pass <- functional_set && all(functional$status == "PASS")
  checks <- register_add_check(checks, "VALIDATION_REPORT_ALL_REQUIRED_PASS", required_pass,
                               "all required functional rows are PASS")

  overall_ok <- FALSE
  if (nrow(overall) == 1L && functional_set) {
    expected_status <- if (all(functional$status == "PASS")) "PASS" else "FAIL"
    expected_detail <- sprintf("functional_checks_passed=%d functional_checks_total=%d",
                               sum(functional$status == "PASS"), nrow(functional))
    overall_ok <- identical(overall$status[[1L]], expected_status) &&
      identical(overall$detail[[1L]], expected_detail)
  }
  checks <- register_add_check(checks, "VALIDATION_REPORT_OVERALL_DERIVATION", overall_ok,
                               "OVERALL status and denominator are derived from functional rows")

  if (is.null(expected_bytes)) {
    expected_bytes <- register_render_tsv_bytes(register_candidate_final_report(root, reproducible = TRUE))
  }
  expected <- tryCatch(register_read_tsv_bytes(expected_bytes), error = function(e) e)
  identity_ok <- FALSE
  if (!inherits(expected, "error")) {
    actual_identity <- report[report$check_id == "CANONICAL_CONTENT_HASH", , drop = FALSE]
    expected_identity <- expected[expected$check_id == "CANONICAL_CONTENT_HASH", , drop = FALSE]
    identity_ok <- nrow(actual_identity) == 1L && nrow(expected_identity) == 1L &&
      identical(actual_identity, expected_identity)
  }
  checks <- register_add_check(checks, "VALIDATION_REPORT_IDENTITY_BINDING", identity_ok,
                               "report canonical hash and snapshot ID derive from current canonical bytes")
  checks <- register_add_check(checks, "VALIDATION_REPORT_EXPECTED_BYTES",
                               identical(report_bytes, expected_bytes),
                               "report bytes exactly equal the deterministic render from raw current inputs")
  checks
}

register_report_contract_pass <- function(checks) {
  required <- c(
    "VALIDATION_REPORT_PARSE", "VALIDATION_REPORT_HEADER", "VALIDATION_REPORT_FUNCTIONAL_SET",
    "VALIDATION_REPORT_UNEXPECTED_ROWS", "VALIDATION_REPORT_OVERALL_CARDINALITY",
    "VALIDATION_REPORT_REPRODUCIBLE_CARDINALITY", "VALIDATION_REPORT_ALL_REQUIRED_PASS",
    "VALIDATION_REPORT_OVERALL_DERIVATION", "VALIDATION_REPORT_IDENTITY_BINDING",
    "VALIDATION_REPORT_EXPECTED_BYTES"
  )
  identical(checks$check_id, required) && all(checks$status == "PASS")
}

register_assert_report_contract <- function(checks) {
  if (register_report_contract_pass(checks)) return(invisible(TRUE))
  priority <- c(
    "VALIDATION_REPORT_PARSE", "VALIDATION_REPORT_HEADER", "VALIDATION_REPORT_FUNCTIONAL_SET",
    "VALIDATION_REPORT_UNEXPECTED_ROWS", "VALIDATION_REPORT_OVERALL_CARDINALITY",
    "VALIDATION_REPORT_REPRODUCIBLE_CARDINALITY", "VALIDATION_REPORT_ALL_REQUIRED_PASS",
    "VALIDATION_REPORT_OVERALL_DERIVATION", "VALIDATION_REPORT_IDENTITY_BINDING",
    "VALIDATION_REPORT_EXPECTED_BYTES"
  )
  failed <- checks$check_id[checks$status == "FAIL"]
  code <- priority[priority %in% failed][1L]
  register_stop(code, checks$detail[match(code, checks$check_id)])
}

register_current_validation_report_pass <- function(root, report_bytes) {
  report <- tryCatch(register_read_tsv_bytes(report_bytes), error = function(e) NULL)
  current <- tryCatch(register_current_contract(root), error = function(e) NULL)
  if (!is.data.frame(report) || !is.data.frame(current) ||
      !identical(names(report), c("check_id", "status", "detail"))) return(FALSE)
  functional <- report[report$check_id != "OVERALL", , drop = FALSE]
  overall <- report[report$check_id == "OVERALL", , drop = FALSE]
  identical(functional$check_id, current$check_id) &&
    nrow(overall) == 1L && all(functional$status == "PASS") &&
    identical(overall$status[[1L]], "PASS")
}

register_snapshot_manifest <- function(root,
  validation_report = "register/validation/register_validation.tsv",
  validation_report_bytes) {
  data <- register_load(root)
  control <- data$register_control[1L, ]
  snapshot_id <- register_snapshot_id(root)
  digest_lines <- register_digest_lines(root)
  digest_size <- nchar(paste0(paste(digest_lines, collapse = "\n"), "\n"), type = "bytes")
  current_report <- tryCatch(register_read_tsv_bytes(validation_report_bytes), error = function(e) NULL)
  current_report_shape <- is.data.frame(current_report) &&
    "CURRENT_SOURCE_IDENTITY" %in% current_report$check_id &&
    !"SNAPSHOT_REPRODUCIBLE" %in% current_report$check_id
  validation_result <- if (current_report_shape) {
    if (register_current_validation_report_pass(root, validation_report_bytes)) "PASS" else "FAIL"
  } else {
    report_checks <- register_report_contract_checks(root, validation_report_bytes)
    if (register_report_contract_pass(report_checks)) "PASS" else "FAIL"
  }
  data.frame(
    snapshot_id = snapshot_id,
    snapshot_date = register_review_date(root),
    snapshot_status = "PROPOSED_FOR_PI_REVIEW",
    register_revision_id = control$register_revision_id,
    schema_version = control$schema_version,
    formal_product_artifact_id = control$formal_product_artifact_id,
    candidate_artifact_id = control$candidate_artifact_id,
    review_cutoff = control$review_cutoff,
    accepted_evidence_ids = register_accepted_evidence_ids(root),
    canonical_member_count = as.character(length(register_canonical_paths())),
    canonical_content_hash = register_content_hash(root),
    member_digest_path = paste0("register/snapshots/", snapshot_id, "/canonical_member_digests.tsv"),
    member_digest_sha256 = register_sha256_lines(digest_lines),
    member_digest_size_bytes = as.character(digest_size),
    generator_id = control$generator_id,
    generator_version = control$generator_version,
    validator_id = control$validator_id,
    validator_version = control$validator_version,
    validation_result = validation_result,
    validation_report_path = validation_report,
    validation_report_sha256 = register_sha256_raw(validation_report_bytes),
    validation_report_size_bytes = as.character(length(validation_report_bytes)),
    pi_decision_id = control$pi_decision_id,
    pi_acceptance_state = "PENDING_PI_REVIEW",
    stringsAsFactors = FALSE
  )
}

register_build_candidate_snapshot <- function(root, target,
  validation_report = "register/validation/register_validation.tsv",
  validation_report_bytes = register_render_tsv_bytes(register_candidate_final_report(root, TRUE))) {
  if (file.exists(target)) register_stop("SNAPSHOT_TARGET_EXISTS", "candidate target exists")
  dir.create(target, recursive = TRUE, showWarnings = FALSE)
  register_write_lines(register_digest_lines(root), file.path(target, "canonical_member_digests.tsv"))
  register_write_tsv(register_snapshot_manifest(root, validation_report, validation_report_bytes),
                     file.path(target, "snapshot_manifest.tsv"))
  invisible(target)
}

register_snapshot_field_codes <- function(fields) {
  setNames(paste0("SNAPSHOT_FIELD_", toupper(gsub("[^A-Za-z0-9]+", "_", fields))), fields)
}

register_verify_snapshot_core <- function(root, snapshot_dir, report_bytes, expected_report_bytes = NULL) {
  checks <- register_empty_checks()
  digest_path <- file.path(snapshot_dir, "canonical_member_digests.tsv")
  manifest_path <- file.path(snapshot_dir, "snapshot_manifest.tsv")
  present <- file.exists(digest_path) && file.exists(manifest_path)
  checks <- register_add_check(checks, "SNAPSHOT_FILES_PRESENT", present,
                               "snapshot contains digest table and manifest")
  if (!present) return(checks)
  expected_digest <- paste0(paste(register_digest_lines(root), collapse = "\n"), "\n")
  actual_digest <- rawToChar(register_read_raw(digest_path))
  checks <- register_add_check(checks, "SNAPSHOT_MEMBER_DIGEST_BYTES",
                               identical(actual_digest, expected_digest),
                               "member digest table exactly reproduces canonical bytes")
  manifest <- tryCatch(register_read_tsv(manifest_path), error = function(e) e)
  if (inherits(manifest, "error")) {
    return(register_add_check(checks, "SNAPSHOT_MANIFEST_PARSE", FALSE, conditionMessage(manifest)))
  }
  checks <- register_add_check(checks, "SNAPSHOT_MANIFEST_PARSE", TRUE, "snapshot manifest parsed")
  report_checks <- register_report_contract_checks(root, report_bytes, expected_report_bytes)
  checks <- rbind(checks, report_checks)
  expected <- register_snapshot_manifest(root, "register/validation/register_validation.tsv",
    if (is.null(expected_report_bytes)) report_bytes else expected_report_bytes)
  header_ok <- identical(names(manifest), names(expected))
  row_ok <- nrow(manifest) == 1L
  report_path_expected <- "register/validation/register_validation.tsv"
  report_path_ok <- header_ok && row_ok &&
    identical(as.character(manifest$validation_report_path[[1L]]), report_path_expected)
  checks <- register_add_check(checks, "VALIDATION_REPORT_MANIFEST_PATH_BINDING", report_path_ok,
                               "manifest uses the exact canonical validation report path")
  report_digest_ok <- header_ok && row_ok &&
    identical(as.character(manifest$validation_report_sha256[[1L]]), register_sha256_raw(report_bytes)) &&
    identical(as.character(manifest$validation_report_size_bytes[[1L]]), as.character(length(report_bytes)))
  checks <- register_add_check(checks, "VALIDATION_REPORT_MANIFEST_DIGEST_BINDING", report_digest_ok,
                               "manifest digest and size bind the actual validation report bytes")
  checks <- register_add_check(checks, "SNAPSHOT_MANIFEST_HEADER", header_ok,
                               sprintf("%d expected manifest fields", ncol(expected)))
  checks <- register_add_check(checks, "SNAPSHOT_MANIFEST_ROW_COUNT", row_ok, "exactly one manifest row")
  codes <- register_snapshot_field_codes(names(expected))
  for (field in names(expected)) {
    value_ok <- header_ok && row_ok && identical(as.character(manifest[[field]][1L]),
                                                 as.character(expected[[field]][1L]))
    checks <- register_add_check(checks, codes[[field]], value_ok,
                                 paste(field, "exactly reproduces deterministic source"))
  }
  checks
}

register_prove_snapshot_reproducible <- function(root = ".") {
  base <- register_base_functional_checks(root)
  if (!register_validation_pass(base)) {
    return(list(ok = FALSE, detail = "base functional checks are not all PASS"))
  }
  report_bytes <- register_render_tsv_bytes(register_candidate_final_report(root, reproducible = TRUE))
  first <- tempfile("register-snapshot-build-a-")
  second <- tempfile("register-snapshot-build-b-")
  on.exit(unlink(c(first, second), recursive = TRUE, force = TRUE), add = TRUE)
  register_build_candidate_snapshot(root, first, validation_report_bytes = report_bytes)
  register_build_candidate_snapshot(root, second, validation_report_bytes = report_bytes)
  files <- c("canonical_member_digests.tsv", "snapshot_manifest.tsv")
  byte_identical <- all(vapply(files, function(name) {
    identical(register_read_raw(file.path(first, name)), register_read_raw(file.path(second, name)))
  }, logical(1L)))
  first_checks <- register_verify_snapshot_core(root, first, report_bytes, report_bytes)
  second_checks <- register_verify_snapshot_core(root, second, report_bytes, report_bytes)
  verified <- register_validation_pass(first_checks) && register_validation_pass(second_checks)
  list(ok = byte_identical && verified,
       detail = if (byte_identical && verified)
         "two independent temporary final snapshot builds are byte-identical and pass read-only semantic verification" else
         "temporary final snapshot byte identity or semantic verification failed")
}

register_verify_snapshot <- function(root, snapshot_dir, reproducibility_proof = NULL) {
  checks <- register_empty_checks()
  report_path <- file.path(root, "register/validation/register_validation.tsv")
  report_present <- file.exists(report_path) && isTRUE(file.info(report_path)$isdir == FALSE)
  checks <- register_add_check(checks, "VALIDATION_REPORT_PRESENT", report_present,
                               "canonical final validation report exists as a regular file")
  if (!report_present) return(checks)
  actual_report_bytes <- register_read_raw(report_path)
  proof <- reproducibility_proof
  if (is.null(proof)) {
    proof <- tryCatch(register_prove_snapshot_reproducible(root), error = function(e) {
      list(ok = FALSE, detail = conditionMessage(e))
    })
  }
  checks <- register_add_check(checks, "VALIDATION_REPORT_REPROOF", isTRUE(proof$ok),
    if (isTRUE(proof$ok)) proof$detail else paste("independent report reproving failed", proof$detail))
  expected_report_bytes <- tryCatch(
    register_render_tsv_bytes(register_candidate_final_report(root, isTRUE(proof$ok))),
    error = function(e) raw())
  core <- register_verify_snapshot_core(root, snapshot_dir, actual_report_bytes, expected_report_bytes)
  rbind(checks, core)
}

register_create_snapshot <- function(root = ".",
                                     validation_report = "register/validation/register_validation.tsv") {
  snapshot_id <- register_snapshot_id(root)
  target <- file.path(root, "register/snapshots", snapshot_id)
  if (file.exists(target)) register_stop("SNAPSHOT_TARGET_EXISTS", paste("frozen snapshot already exists", snapshot_id))
  report_path <- file.path(root, validation_report)
  if (!file.exists(report_path)) register_stop("VALIDATION_REPORT_PRESENT", "validation report missing")
  if (!identical(validation_report, "register/validation/register_validation.tsv")) {
    register_stop("VALIDATION_REPORT_MANIFEST_PATH_BINDING", "validation report path is not canonical")
  }
  report_bytes <- register_read_raw(report_path)
  expected_report_bytes <- register_expected_final_report_bytes(root)
  report_checks <- register_report_contract_checks(root, report_bytes, expected_report_bytes)
  register_assert_report_contract(report_checks)
  stage_parent <- file.path(root, "register/snapshots")
  stage <- tempfile(paste0(".snapshot-finalize-", snapshot_id, "-"), tmpdir = stage_parent)
  on.exit(if (file.exists(stage)) unlink(stage, recursive = TRUE, force = TRUE), add = TRUE)
  dir.create(stage, recursive = TRUE, showWarnings = FALSE)
  register_write_lines(register_digest_lines(root), file.path(stage, "canonical_member_digests.tsv"))
  register_write_tsv(register_snapshot_manifest(root, validation_report, report_bytes),
                     file.path(stage, "snapshot_manifest.tsv"))
  staged_checks <- register_verify_snapshot_core(root, stage, report_bytes, expected_report_bytes)
  if (!register_validation_pass(staged_checks)) {
    failed <- staged_checks$check_id[staged_checks$status == "FAIL"]
    register_stop(failed[[1L]], "staged final snapshot semantic verification failed")
  }
  if (!file.rename(stage, target)) register_stop("SNAPSHOT_PUBLICATION", "atomic snapshot publication failed")
  snapshot_id
}
