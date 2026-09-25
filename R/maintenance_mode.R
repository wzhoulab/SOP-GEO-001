# SOP-GEO-001 maintainer-only maintenance-window mode.
#
# Installed-runtime maintenance only: no repository, Register or Git writes.
# The sole transferable output is one self-checking evidence archive.

MAINTENANCE_COVERAGE_COLUMNS <- c(
  "gse_id", "formal_artifact_id", "platform", "source_set", "route_set",
  "scale_set", "unit_count", "gene_capable_unit_count",
  "feature_only_unit_count", "terminal_status", "register_record_id"
)
MAINTENANCE_PACKAGE_COLUMNS <- c(
  "package", "source_repository_role", "version_before", "version_after",
  "action", "namespace_load_result"
)
MAINTENANCE_REVIEW_COLUMNS <- c(
  "gse_id", "project_path", "canonical_terminal", "reason",
  "evidence_reference"
)

maintenance_scalar <- function(value, field) {
  value <- as.character(value)
  if (length(value) != 1L || is.na(value)) stop("Maintenance fact requires one ", field, ".")
  value <- trimws(gsub("[\t\r\n]+", " ", enc2utf8(value)))
  if (!nzchar(value)) stop("Maintenance fact requires non-empty ", field, ".")
  value
}
maintenance_sorted_set <- function(values) {
  values <- trimws(as.character(unlist(values, use.names = FALSE)))
  values <- values[!is.na(values) & nzchar(values)]
  if (!length(values)) return(NA_character_)
  paste(sort(unique(values), method = "radix"), collapse = ";")
}
maintenance_artifact_for_version <- function(version) {
  paste0("ART-FORMAL-V", gsub("[^0-9]", "", maintenance_scalar(version, "version")))
}
maintenance_host_platform <- function(version, sysname = Sys.info()[["sysname"]],
                                      architecture = R.version$arch,
                                      formal = TRUE) {
  sysname <- tolower(maintenance_scalar(sysname, "system name"))
  architecture <- tolower(maintenance_scalar(architecture, "architecture"))
  mac_arm64 <- identical(sysname, "darwin") &&
    architecture %in% c("aarch64", "arm64")
  list(
    platform_id = if (formal) paste0("PLAT-FORMAL-V",
      gsub("[^0-9]", "", maintenance_scalar(version, "version")),
      if (mac_arm64) "-MAC" else "-WSL") else NA_character_,
    os_class = if (mac_arm64) "MACOS_NATIVE" else "WSL",
    architecture = if (mac_arm64) "arm64" else "x86_64",
    runtime_role = if (formal) "USER_INSTALL_USE" else "DEVELOPMENT_EVALUATION"
  )
}
maintenance_platform_for_version <- function(version) {
  maintenance_host_platform(version)$platform_id
}
maintenance_current_formal_artifact <- function() {
  if (identical(PIPELINE_VERSION, "1.5.0")) maintenance_artifact_for_version(PIPELINE_VERSION)
  else NA_character_
}

maintenance_read_coverage <- function(path) {
  if (!file.exists(path) || dir.exists(path)) stop("Coverage file is missing: ", path)
  value <- utils::read.delim(path, sep = "\t", header = TRUE, quote = "",
    comment.char = "", stringsAsFactors = FALSE, check.names = FALSE,
    colClasses = "character", fileEncoding = "UTF-8")
  if (!identical(colnames(value), MAINTENANCE_COVERAGE_COLUMNS)) stop("Coverage header is not canonical.")
  value
}
maintenance_validate_coverage <- function(coverage, source_root = NULL) {
  if (!is.data.frame(coverage) || !identical(colnames(coverage), MAINTENANCE_COVERAGE_COLUMNS))
    stop("Coverage schema is invalid.")
  if (!nrow(coverage)) return(invisible(TRUE))
  if (any(vapply(coverage, function(x) any(is.na(x)) || any(!nzchar(x)) ||
                           any(grepl("[\t\r\n]", x)), logical(1))))
    stop("Coverage contains empty or unsafe fields.")
  if (any(!grepl("^GSE[0-9]+$", coverage$gse_id)) ||
      any(!grepl("^ART-[A-Z0-9._-]+$", coverage$formal_artifact_id)) ||
      any(!grepl("^PLAT-[A-Z0-9._-]+$", coverage$platform)) ||
      any(!grepl("^EVD-[A-Z0-9._-]+$", coverage$register_record_id)))
    stop("Coverage contains an invalid identity.")
  numeric_fields <- c("unit_count", "gene_capable_unit_count", "feature_only_unit_count")
  for (field in numeric_fields)
    if (any(!grepl("^(0|[1-9][0-9]*)$", coverage[[field]])))
      stop("Coverage contains an invalid ", field, ".")
  counts <- as.integer(coverage$unit_count)
  gene <- as.integer(coverage$gene_capable_unit_count)
  feature <- as.integer(coverage$feature_only_unit_count)
  if (any(counts < 1L) || any(gene + feature != counts))
    stop("Coverage unit counts do not close.")
  if (any(coverage$terminal_status != "SUCCESS")) stop("Coverage is not SUCCESS-only.")
  keys <- paste(coverage$gse_id, coverage$formal_artifact_id, coverage$platform, sep = "\t")
  if (anyDuplicated(keys)) stop("Coverage has duplicate keys.")
  invisible(TRUE)
}
maintenance_fact_row <- function(fact) {
  as.data.frame(as.list(fact[MAINTENANCE_COVERAGE_COLUMNS]), stringsAsFactors = FALSE)
}
maintenance_merge_coverage <- function(coverage, facts, source_root = NULL) {
  maintenance_validate_coverage(coverage, source_root)
  facts <- Filter(function(x) identical(x$kind, "SUCCESS"), facts)
  if (!length(facts)) return(coverage)
  rows <- do.call(rbind, lapply(facts, maintenance_fact_row))
  key <- function(x) paste(x$gse_id, x$formal_artifact_id, x$platform, sep = "\t")
  existing <- key(coverage)
  for (i in seq_len(nrow(rows))) {
    k <- key(rows[i, , drop = FALSE]); at <- match(k, existing)
    if (!is.na(at)) {
      if (!all(vapply(MAINTENANCE_COVERAGE_COLUMNS, function(col)
        identical(as.character(coverage[[col]][[at]]), as.character(rows[[col]][[i]])),
        logical(1)))) stop("Conflicting repeated coverage fact: ", k)
    } else {
      coverage <- rbind(coverage, rows[i, , drop = FALSE]); existing <- c(existing, k)
    }
  }
  coverage <- coverage[order(coverage$gse_id, coverage$formal_artifact_id,
                             coverage$platform, method = "radix"), , drop = FALSE]
  rownames(coverage) <- NULL
  maintenance_validate_coverage(coverage, source_root)
  coverage
}

maintenance_dependency_targets <- function() {
  keep <- DEPENDENCY_MANIFEST$dependency_class %in% c("R_REQUIRED_RUNTIME", "R_BOOTSTRAP") &
    DEPENDENCY_MANIFEST$ecosystem %in% c("R/CRAN", "R/Bioconductor")
  DEPENDENCY_MANIFEST[keep, c("name", "ecosystem", "dependency_class"), drop = FALSE]
}
maintenance_write_tsv <- function(value, path, columns) {
  if (!is.data.frame(value) || !identical(colnames(value), columns))
    stop("Maintenance TSV schema is invalid: ", basename(path))
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  utils::write.table(value[, columns, drop = FALSE], path, sep = "\t", quote = FALSE,
    row.names = FALSE, col.names = TRUE, na = "", eol = "\n",
    fileEncoding = "UTF-8")
}
maintenance_package_rows <- function(package_state, targets) {
  packages <- unique(targets$name)
  records <- function(probe) if (is.list(probe) && is.data.frame(probe$records))
    probe$records else data.frame()
  before <- records(package_state$initial); after <- records(package_state$final)
  bi <- match(packages, before$package); ai <- match(packages, after$package)
  vb <- ifelse(is.na(bi), NA_character_, as.character(before$loaded_version[bi]))
  va <- ifelse(is.na(ai), NA_character_, as.character(after$loaded_version[ai]))
  available <- ifelse(is.na(ai), FALSE, as.logical(after$available[ai]))
  data.frame(
    package = packages,
    source_repository_role = vapply(packages, function(package) {
      row <- targets[targets$name == package, , drop = FALSE]
      paste(row$ecosystem[[1L]], row$dependency_class[[1L]], sep = "/")
    }, character(1)),
    version_before = vb, version_after = va,
    action = ifelse(is.na(vb) & !is.na(va), "installed",
      ifelse(!is.na(vb) & !is.na(va) & vb != va, "upgraded", "unchanged")),
    namespace_load_result = ifelse(available, "PASS", "FAIL"),
    stringsAsFactors = FALSE
  )[, MAINTENANCE_PACKAGE_COLUMNS, drop = FALSE]
}
maintenance_failed_package_rows <- function(targets, message) {
  data.frame(package = targets$name,
    source_repository_role = paste(targets$ecosystem, targets$dependency_class, sep = "/"),
    version_before = NA_character_, version_after = NA_character_,
    action = "FAILED",
    namespace_load_result = substr(gsub("[\t\r\n]+", " ", message), 1L, 240L),
    stringsAsFactors = FALSE)[, MAINTENANCE_PACKAGE_COLUMNS, drop = FALSE]
}
maintenance_post_upgrade_checks <- function(package_state) {
  packages <- maintenance_dependency_targets()$name
  validate_dependency_probe_result(package_state$final, packages)
  if (any(!package_state$final$records$available) ||
      any(is.na(package_state$final$records$loaded_version)))
    stop("Post-maintenance package namespace check failed.")
  if (!is.data.frame(package_state$final_functional$records) ||
      any(!package_state$final_functional$records$passed))
    stop("Post-maintenance functional dependency check failed.")
  version <- capture.output(cli_entry(c("--version")))
  if (!length(version) || !identical(version[[1L]], paste(PIPELINE_NAME, PIPELINE_VERSION)))
    stop("Post-maintenance CLI version smoke failed.")
  capture.output(cli_entry(c("--help"))); capture.output(doctor_run())
  list(package_load = "PASS", doctor = "PASS",
       impact = "package-dependency;runtime-functional-checks",
       compatibility = "PASS", version = version[[1L]])
}

maintenance_project_display_path <- function(project_root, public_root) {
  relative <- sub(paste0("^", normalizePath(public_root, winslash = "/", mustWork = TRUE), "/?"),
                  "", normalizePath(project_root, winslash = "/", mustWork = TRUE))
  file.path("~/Lab_Project/Public_GEO", relative)
}
# The accepted real-GEO coverage mapping lives with the product validation
# records. A coverage row records prior validation of a dataset under its own
# run conditions; it is not the identity of every later run of that accession.
# It is consulted only to confirm correspondence when a project has no
# project-local evidence binding of its own.
maintenance_canonical_coverage_row <- function(gse_id) {
  if (!nzchar(SOFTWARE_RUNTIME_ROOT)) return(NULL)
  path <- file.path(
    SOFTWARE_RUNTIME_ROOT, "validation", "validated_real_geo_coverage.tsv"
  )
  if (!file.exists(path) || dir.exists(path)) return(NULL)
  table <- tryCatch(read_canonical_tsv(path), error = function(error) NULL)
  if (is.null(table) ||
      !all(c("gse_id", "register_record_id", "formal_artifact_id", "platform") %in%
             colnames(table))) {
    return(NULL)
  }
  rows <- which(
    toupper(as.character(table$gse_id)) == toupper(as.character(gse_id))
  )
  if (length(rows) != 1L) return(NULL)
  row <- table[rows[[1L]], , drop = FALSE]
  value <- as.character(row$register_record_id[[1L]])
  if (length(value) != 1L || is.na(value) ||
      !grepl("^EVD-[A-Z0-9._-]+$", value)) {
    return(NULL)
  }
  row
}

# Correspondence is established only from the project's own recorded facts:
# the run version must be the coverage artifact's version, the observed
# platform must be the recorded qualified platform, and the recorded
# unit/source facts must equal the row's. Accession equality alone never
# attaches another run's evidence.
maintenance_coverage_correspondence <- function(gse_id, version, source, route, scale, gene) {
  row <- maintenance_canonical_coverage_row(gse_id)
  if (is.null(row)) return(NULL)
  matches <- function(field, value) {
    recorded <- as.character(row[[field]][[1L]])
    length(recorded) == 1L && !is.na(recorded) && nzchar(recorded) &&
      identical(recorded, value)
  }
  if (!matches("formal_artifact_id", maintenance_artifact_for_version(version))) return(NULL)
  if (!matches("platform", maintenance_platform_for_version(version))) return(NULL)
  if (!matches("source_set", maintenance_sorted_set(source))) return(NULL)
  if (!matches("route_set", maintenance_sorted_set(route))) return(NULL)
  if (!matches("scale_set", maintenance_sorted_set(scale))) return(NULL)
  if (!matches("unit_count", as.character(length(source)))) return(NULL)
  if (!matches("gene_capable_unit_count", as.character(sum(gene)))) return(NULL)
  if (!matches("feature_only_unit_count", as.character(sum(!gene)))) return(NULL)
  row
}

maintenance_register_identity_from_project <- function(project_root, gse_id) {
  roots <- c(file.path(project_root, "08_manifest"), file.path(project_root, "register"))
  paths <- unlist(lapply(roots, function(root) if (dir.exists(root))
    list.files(root, pattern = "[.]tsv$", recursive = TRUE, full.names = TRUE)
    else character()), use.names = FALSE)
  for (path in sort(unique(paths), method = "radix")) {
    table <- tryCatch(read_canonical_tsv(path), error = function(error) NULL)
    if (is.null(table) || !nrow(table)) next
    ids <- intersect(c("register_record_id", "evidence_id", "record_id"), colnames(table))
    datasets <- intersect(c("dataset_id", "gse_id", "accession"), colnames(table))
    for (id_col in ids) {
      rows <- rep(TRUE, nrow(table))
      if (length(datasets)) rows <- apply(table[, datasets, drop = FALSE], 1L, function(x)
        any(toupper(as.character(x)) == toupper(gse_id)))
      values <- as.character(table[[id_col]][rows])
      values <- values[grepl("^EVD-[A-Z0-9._-]+$", values)]
      if (length(values)) return(sort(unique(values), method = "radix")[[1L]])
    }
  }
  NULL
}
maintenance_project_record_paths <- function(project_root, gse_id, unit_ids,
                                             manifest_root = "08_manifest",
                                             annotation_root = "02_annotation",
                                             nested_units = length(unit_ids) >= 2L,
                                             existing_only = TRUE) {
  paths <- c(file.path(manifest_root, paste0(gse_id, "_run_manifest.tsv")),
    file.path(manifest_root, paste0(gse_id, "_qc_summary.tsv")),
    file.path(manifest_root, paste0(gse_id, "_configuration_snapshot.tsv")),
    file.path(manifest_root, paste0(gse_id, "_artifact_inventory.tsv")),
    file.path(manifest_root, "delivery", "gse_manifest.json"),
    file.path(manifest_root, "delivery", "run_status.json"),
    file.path(manifest_root, "delivery", "gsm_manifest.tsv"),
    file.path(manifest_root, "delivery", "source_manifest.tsv"))
  if (length(unit_ids) == 1L && !nested_units) {
    paths <- c(paths, file.path(annotation_root, "unit_manifest.json"))
  } else {
    for (unit_id in unit_ids)
      paths <- c(paths, file.path(annotation_root, unit_id, "unit_manifest.json"))
  }
  if (existing_only) paths[file.exists(file.path(project_root, paths))] else paths
}
maintenance_read_project_fact <- function(project_root, public_root = dirname(project_root)) {
  project_root <- normalizePath(project_root, winslash = "/", mustWork = TRUE)
  run_paths <- list.files(file.path(project_root, "08_manifest"),
    pattern = "_run_manifest[.]tsv$", full.names = TRUE)
  review <- function(gse, terminal, reason, evidence) list(
    kind = "STOPPED_FOR_REVIEW", gse_id = gse,
    project_path = maintenance_project_display_path(project_root, public_root),
    project_root = project_root, canonical_terminal = terminal,
    reason = reason, evidence = evidence)
  if (!length(run_paths)) {
    historical <- list.files(file.path(project_root, "09_manifest"),
      pattern = "_run_manifest[.]tsv$", full.names = TRUE)
    if (length(historical) == 1L) {
      gse <- basename(project_root)
      historical_run <- tryCatch(read_canonical_tsv(historical[[1L]]),
        error = function(error) NULL)
      historical_terminal <- if (is.data.frame(historical_run) && nrow(historical_run) == 1L &&
        "run_status" %in% colnames(historical_run) &&
        historical_run$run_status[[1L]] %in% c("SUCCESS", "FAILED", "STOPPED_FOR_REVIEW"))
        historical_run$run_status[[1L]] else "STOPPED_FOR_REVIEW"
      gse_manifest <- tryCatch(read_stage4_json_record(
        file.path(project_root, "09_manifest", "delivery", "gse_manifest.json")),
        error = function(error) NULL)
      ids <- tryCatch(stage4_expected_unit_ids(gse_manifest),
        error = function(error) character())
      result <- review(gse, historical_terminal, "historical_09_manifest_layout_requires_review",
                       "09_manifest")
      result$record_relative_paths <- maintenance_project_record_paths(
        project_root, gse, ids, "09_manifest", "units", nested_units = TRUE)
      return(result)
    }
  }
  if (length(run_paths) != 1L)
    return(review(basename(project_root), "STOPPED_FOR_REVIEW",
                  "canonical_run_manifest_missing_or_ambiguous", "08_manifest"))
  manifest <- tryCatch(read_canonical_tsv(run_paths[[1L]]), error = function(error) NULL)
  if (is.null(manifest) || nrow(manifest) != 1L)
    return(review(basename(project_root), "STOPPED_FOR_REVIEW",
                  "canonical_machine_records_invalid", "08_manifest"))
  gse <- as.character(manifest$accession[[1L]])
  terminal <- as.character(manifest$run_status[[1L]])
  if (!terminal %in% c("SUCCESS", "FAILED", "STOPPED_FOR_REVIEW"))
    return(review(gse, "STOPPED_FOR_REVIEW", "canonical_terminal_status_invalid", "08_manifest"))
  if (terminal != "SUCCESS") {
    reason <- manifest$failure_reason_code[[1L]]
    if (is.na(reason) || !nzchar(reason)) reason <- "terminal_not_success"
    return(list(kind = terminal, gse_id = gse,
      project_path = maintenance_project_display_path(project_root, public_root),
      project_root = project_root, canonical_terminal = terminal,
      reason = reason, evidence = sub(paste0("^", project_root, "/"), "", run_paths[[1L]])))
  }
  checked <- tryCatch(validate_machine_record_schema(project_root, gse),
    error = function(error) structure(list(error = error), class = "maintenance_error"))
  if (inherits(checked, "maintenance_error")) {
    reason <- if (grepl("does not match the verified runtime",
                        conditionMessage(checked$error), fixed = TRUE))
      "historical_runtime_identity_requires_review" else
      "canonical_machine_record_validation_failed"
    gse_manifest <- tryCatch(read_stage4_json_record(
      stage1_delivery_paths(project_root)$gse_manifest), error = function(error) NULL)
    ids <- tryCatch(stage4_expected_unit_ids(gse_manifest),
      error = function(error) character())
    result <- review(gse, terminal, reason, "08_manifest")
    result$record_relative_paths <- maintenance_project_record_paths(project_root, gse, ids)
    return(result)
  }
  gse_manifest <- tryCatch(read_stage4_json_record(stage1_delivery_paths(project_root)$gse_manifest),
    error = function(error) NULL)
  if (is.null(gse_manifest) || !identical(gse_manifest$terminal_status, "SUCCESS"))
    return(review(gse, terminal, "expression_unit_manifest_not_success", "08_manifest/delivery/gse_manifest.json"))
  ids <- tryCatch(stage4_expected_unit_ids(gse_manifest), error = function(error) character())
  if (!length(ids)) return(review(gse, terminal, "expression_unit_set_missing", "08_manifest/delivery/gse_manifest.json"))
  root <- stage1_delivery_paths()$unit_annotation_root
  unit_paths <- if (length(ids) >= 2L) file.path(project_root, root, ids, "unit_manifest.json")
                else file.path(project_root, root, "unit_manifest.json")
  units <- tryCatch(lapply(unit_paths, read_stage4_json_record), error = function(error) NULL)
  if (is.null(units)) return(review(gse, terminal, "unit_manifest_read_failed", "02_annotation"))
  closed <- tryCatch(validate_stage4_manifest_closure(project_root, gse_manifest, units,
    artifact_relative_paths = checked$artifact_inventory$relative_path), error = function(error) NULL)
  if (is.null(closed)) return(review(gse, terminal, "expression_unit_manifest_validation_failed", "02_annotation"))
  version <- as.character(manifest$pipeline_version[[1L]])
  if (!grepl("^[0-9]+[.][0-9]+[.][0-9]+$", version))
    return(review(gse, terminal, "pipeline_version_invalid", "08_manifest"))
  if (identical(version, PIPELINE_VERSION) && is.na(maintenance_current_formal_artifact())) {
    result <- review(gse, terminal, "development_runtime_not_formal", "08_manifest")
    result$record_relative_paths <- maintenance_project_record_paths(project_root, gse, ids)
    return(result)
  }
  gene <- vapply(units, function(unit) {
    artifact <- unit$artifacts$gene_expression_matrix
    !is.null(artifact) && length(artifact) == 1L && !is.na(artifact) && nzchar(as.character(artifact))
  }, logical(1))
  source <- vapply(units, function(unit) as.character(unit$source_id), character(1))
  route <- vapply(units, function(unit) as.character(unit$route_id), character(1))
  scale <- vapply(units, function(unit) as.character(unit$scale_id), character(1))
  register_id <- maintenance_register_identity_from_project(project_root, gse)
  if (is.null(register_id)) {
    corresponding <- maintenance_coverage_correspondence(
      gse, version, source, route, scale, gene
    )
    if (!is.null(corresponding))
      register_id <- as.character(corresponding$register_record_id[[1L]])
  }
  if (is.null(register_id)) {
    result <- review(gse, terminal, "canonical_register_identity_missing",
                     "project-local register/evidence records; no corresponding accepted coverage record")
    result$record_relative_paths <- maintenance_project_record_paths(project_root, gse, ids)
    return(result)
  }
  list(kind = "SUCCESS", gse_id = gse, project_root = project_root,
    project_path = maintenance_project_display_path(project_root, public_root),
    canonical_terminal = "SUCCESS",
    formal_artifact_id = maintenance_artifact_for_version(version),
    platform = maintenance_platform_for_version(version),
    source_set = maintenance_sorted_set(source), route_set = maintenance_sorted_set(route),
    scale_set = maintenance_sorted_set(scale), unit_count = as.character(length(units)),
    gene_capable_unit_count = as.character(sum(gene)), feature_only_unit_count = as.character(sum(!gene)),
    terminal_status = "SUCCESS", register_record_id = register_id, unit_ids = ids,
    record_relative_paths = maintenance_project_record_paths(project_root, gse, ids,
      existing_only = FALSE),
    evidence = sub(paste0("^", project_root, "/"), "", run_paths[[1L]]))
}
maintenance_copy_file <- function(source, destination, root) {
  relative <- sub(paste0("^", normalizePath(root, winslash = "/", mustWork = TRUE), "/"), "",
                  normalizePath(source, winslash = "/", mustWork = TRUE))
  target <- file.path(destination, relative)
  dir.create(dirname(target), recursive = TRUE, showWarnings = FALSE)
  if (!file.copy(source, target, overwrite = FALSE, copy.date = FALSE))
    stop("Could not copy canonical maintenance record: ", relative)
  relative
}
maintenance_write_records <- function(facts, stage_root, public_root) {
  files <- character()
  for (fact in facts) {
    if (!fact$kind %in% c("SUCCESS", "FAILED", "STOPPED_FOR_REVIEW") ||
        is.null(fact$project_root) || !dir.exists(fact$project_root)) next
    paths <- if (!is.null(fact$record_relative_paths)) fact$record_relative_paths else
      c(file.path("08_manifest", paste0(fact$gse_id, "_run_manifest.tsv")),
        file.path("08_manifest", paste0(fact$gse_id, "_qc_summary.tsv")))
    for (relative in paths) {
      source <- file.path(fact$project_root, relative)
      if (file.exists(source) && !dir.exists(source))
        files <- c(files, file.path("records", basename(fact$project_root),
          maintenance_copy_file(source,
            file.path(stage_root, "records", basename(fact$project_root)), fact$project_root)))
      else if (!is.null(fact$record_relative_paths))
        stop("Selected maintenance record disappeared before copying: ", relative)
    }
  }
  sort(unique(files), method = "radix")
}
maintenance_sha256 <- function(path) sha256_file_machine(path)
maintenance_bundle_files <- function(root) {
  files <- list.files(root, recursive = TRUE, full.names = TRUE, all.files = TRUE, no.. = TRUE)
  files <- files[file.exists(files) & !dir.exists(files)]
  root <- normalizePath(root, winslash = "/", mustWork = TRUE)
  relative <- substring(normalizePath(files, winslash = "/", mustWork = TRUE), nchar(root) + 2L)
  relative[order(relative, method = "radix")]
}
maintenance_write_manifest <- function(root, generated, checks, facts, candidates, record_files) {
  manifest <- list(
    schema_version = "sop-geo-001-maintenance-manifest-v1",
    maintenance_run_id = paste0("MAINT-", gsub("[^0-9TZ]", "", generated), "-",
      substr(maintenance_sha256(SOFTWARE_ENTRY_PATH), 1L, 12L)),
    generated_utc = generated, product = PIPELINE_NAME,
    installed_product_version = PIPELINE_VERSION,
    installed_runtime = list(filename = CURRENT_SCRIPT_FILENAME,
      sha256 = maintenance_sha256(SOFTWARE_ENTRY_PATH),
      software_tree_identity = SOFTWARE_TREE_IDENTITY,
      software_manifest_sha256 = maintenance_sha256(SOFTWARE_RUNTIME$manifest_path)),
    formal_artifact_id = maintenance_current_formal_artifact(),
    platform = maintenance_host_platform(PIPELINE_VERSION, formal =
      identical(PIPELINE_VERSION, "1.5.0")),
    r_environment = list(r_version = R.version.string,
      bioconductor_release = tryCatch(
        if (requireNamespace("BiocManager", quietly = TRUE)) as.character(BiocManager::version())
        else "not-installed", error = function(error) "unavailable")),
    scanned_root = "~/Lab_Project/Public_GEO", checks = checks,
    counts = list(
      success = sum(vapply(facts, function(x) identical(x$kind, "SUCCESS"), logical(1))),
      failed = sum(vapply(facts, function(x) identical(x$kind, "FAILED"), logical(1))),
      stopped_for_review = sum(vapply(facts, function(x) identical(x$kind, "STOPPED_FOR_REVIEW"), logical(1))),
      coverage_candidates = nrow(candidates),
      review_items = sum(vapply(facts, function(x) x$kind %in% c("FAILED", "STOPPED_FOR_REVIEW"), logical(1)))),
    record_files = record_files, bundle_files = list())
  stage1_write_json(manifest, file.path(root, "maintenance_manifest.json"))
}
maintenance_update_manifest_inventory <- function(root) {
  manifest_path <- file.path(root, "maintenance_manifest.json")
  manifest <- read_stage4_json_record(manifest_path)
  files <- maintenance_bundle_files(root)
  files <- files[!files %in% c("files.sha256", "maintenance_manifest.json")]
  manifest$bundle_files <- lapply(files, function(path) list(
    path = path, sha256 = maintenance_sha256(file.path(root, path))))
  stage1_write_json(manifest, manifest_path)
  files <- maintenance_bundle_files(root); files <- files[files != "files.sha256"]
  writeLines(vapply(files, function(path)
    paste(maintenance_sha256(file.path(root, path)), path), character(1)),
    file.path(root, "files.sha256"), useBytes = TRUE)
}
maintenance_tool_capability_preflight <- function(
    tar_bin = Sys.which("tar"), sha256sum_bin = Sys.which("sha256sum")) {
  if (!nzchar(tar_bin)) {
    stop(
      "GNU tar capability preflight failed: GNU tar is missing. Install the declared system dependency and retry.",
      call. = FALSE
    )
  }
  tar_version <- tryCatch(
    system2(tar_bin, "--version", stdout = TRUE, stderr = TRUE),
    error = function(error) structure(character(), error = error)
  )
  tar_status <- attr(tar_version, "status")
  if (inherits(tar_version, "error") ||
      (!is.null(tar_status) && as.integer(tar_status) != 0L) ||
      !any(grepl("GNU tar", tar_version, fixed = TRUE))) {
    stop(
      "GNU tar capability preflight failed: the available tar is not compatible with the evidence archive contract.",
      call. = FALSE
    )
  }
  if (!nzchar(sha256sum_bin)) {
    stop(
      "sha256sum capability preflight failed: sha256sum is missing. Install the declared system dependency and retry.",
      call. = FALSE
    )
  }
  sha_version <- tryCatch(
    system2(sha256sum_bin, "--version", stdout = TRUE, stderr = TRUE),
    error = function(error) structure(character(), error = error)
  )
  sha_status <- attr(sha_version, "status")
  if (inherits(sha_version, "error") ||
      (!is.null(sha_status) && as.integer(sha_status) != 0L) ||
      !any(grepl("sha256sum", sha_version, fixed = TRUE))) {
    stop(
      "sha256sum capability preflight failed: the available checksum tool is not compatible with the evidence contract.",
      call. = FALSE
    )
  }
  scratch <- tempfile("maintenance-tool-preflight-")
  dir.create(scratch, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(scratch, recursive = TRUE, force = TRUE), add = TRUE)
  payload <- file.path(scratch, "payload.txt")
  archive <- file.path(scratch, "probe.tar.gz")
  extract <- file.path(scratch, "extract")
  checksum <- file.path(scratch, "payload.sha256")
  writeLines("SOP-GEO-001 maintenance capability probe", payload, useBytes = TRUE)
  created <- system2(
    tar_bin, c("-czf", archive, "--directory", scratch, "payload.txt"),
    stdout = TRUE, stderr = TRUE
  )
  created_status <- attr(created, "status")
  if ((!is.null(created_status) && as.integer(created_status) != 0L) ||
      !file.exists(archive)) {
    stop("GNU tar capability preflight failed while creating a probe archive.", call. = FALSE)
  }
  dir.create(extract)
  extracted <- system2(
    tar_bin, c("-xzf", archive, "-C", extract), stdout = TRUE, stderr = TRUE
  )
  extracted_status <- attr(extracted, "status")
  extracted_payload <- file.path(extract, "payload.txt")
  if ((!is.null(extracted_status) && as.integer(extracted_status) != 0L) ||
      !file.exists(extracted_payload) ||
      !identical(readLines(extracted_payload, warn = FALSE), readLines(payload, warn = FALSE))) {
    stop("GNU tar capability preflight failed while extracting or rereading a probe archive.", call. = FALSE)
  }
  digest_output <- system2(
    sha256sum_bin, c("--", payload), stdout = TRUE, stderr = TRUE
  )
  digest_status <- attr(digest_output, "status")
  digest <- if (length(digest_output)) sub("[[:space:]].*$", "", digest_output[[1L]]) else ""
  if ((!is.null(digest_status) && as.integer(digest_status) != 0L) ||
      !grepl("^[0-9a-fA-F]{64}$", digest)) {
    stop("sha256sum capability preflight failed while generating a probe digest.", call. = FALSE)
  }
  writeLines(paste(digest, "payload.txt"), checksum, useBytes = TRUE)
  old <- setwd(scratch); on.exit(setwd(old), add = TRUE)
  verified <- system2(
    sha256sum_bin, c("-c", basename(checksum)), stdout = TRUE, stderr = TRUE
  )
  verified_status <- attr(verified, "status")
  if (!is.null(verified_status) && as.integer(verified_status) != 0L) {
    stop("sha256sum capability preflight failed while verifying a probe digest.", call. = FALSE)
  }
  list(tar = tar_bin, sha256sum = sha256sum_bin)
}

maintenance_validate_bundle_directory <- function(
    root, sha256sum_bin = Sys.which("sha256sum")) {
  manifest <- read_stage4_json_record(file.path(root, "maintenance_manifest.json"))
  checksum <- file.path(root, "files.sha256")
  if (!file.exists(checksum)) stop("Maintenance checksum inventory is missing.")
  expected <- vapply(manifest$bundle_files, function(item) as.character(item$path), character(1))
  actual <- maintenance_bundle_files(root)
  actual <- actual[!actual %in% c("files.sha256", "maintenance_manifest.json")]
  if (!identical(expected, actual)) stop("Maintenance manifest inventory is not closed.")
  if (!all(vapply(manifest$bundle_files, function(item)
      identical(as.character(item$sha256), maintenance_sha256(file.path(root, item$path))),
      logical(1)))) stop("Maintenance manifest inventory checksum failed.")
  old <- setwd(root); on.exit(setwd(old), add = TRUE)
  output <- system2(sha256sum_bin, c("-c", basename(checksum)), stdout = TRUE, stderr = TRUE)
  status <- attr(output, "status")
  if (!is.null(status) && status != 0L) stop("Maintenance checksums failed.")
  candidates <- maintenance_read_coverage(file.path(root, "coverage_candidates.tsv"))
  maintenance_validate_coverage(candidates)
  records <- as.character(unlist(manifest$record_files, use.names = FALSE))
  if (anyDuplicated(records) ||
      !all(vapply(records, is_relative_posix_path, logical(1))) ||
      !all(startsWith(records, "records/")) ||
      !all(records %in% actual))
    stop("Maintenance record reference is invalid or outside the bundle inventory.")
  missing <- records[!file.exists(file.path(root, records))]
  if (length(missing)) stop("Maintenance record reference is missing.")
  invisible(TRUE)
}
maintenance_create_bundle <- function(root, output, archive_name, tools = NULL) {
  tools <- tools %||% maintenance_tool_capability_preflight()
  maintenance_update_manifest_inventory(root)
  archive <- file.path(output, archive_name)
  temporary <- file.path(output, paste0(".", archive_name, ".tmp"))
  if (file.exists(archive) || file.exists(temporary)) stop("Maintenance archive already exists: ", archive_name)
  status_output <- system2(tools$tar, c("--sort=name", "--mtime=@0", "--owner=0", "--group=0",
    "--numeric-owner", "--format=ustar", "-czf", temporary, "--directory",
    dirname(root), basename(root)), stdout = TRUE, stderr = TRUE)
  status <- attr(status_output, "status")
  if (!is.null(status) && status != 0L) stop("Could not create maintenance archive.")
  extracted <- tempfile("maintenance-extract-"); dir.create(extracted)
  on.exit(unlink(extracted, recursive = TRUE, force = TRUE), add = TRUE)
  extract_output <- system2(tools$tar, c("-xzf", temporary, "-C", extracted,
    "--no-same-owner", "--no-same-permissions"), stdout = TRUE, stderr = TRUE)
  extract_status <- attr(extract_output, "status")
  if (!is.null(extract_status) && extract_status != 0L) stop("Maintenance archive extraction failed.")
  maintenance_validate_bundle_directory(
    file.path(extracted, basename(root)), tools$sha256sum
  )
  if (!file.rename(temporary, archive)) stop("Could not publish maintenance archive.")
  list(path = normalizePath(archive, winslash = "/", mustWork = TRUE),
       sha256 = maintenance_sha256(archive))
}

maintain_run <- function(
    public_root = file.path(path.expand("~"), "Lab_Project", "SOP_GEO_001_Maintenance"),
    package_backend = NULL, project_reader = maintenance_read_project_fact,
    timestamp_fn = function() format(Sys.time(), "%Y%m%dT%H%M%SZ", tz = "UTC"),
    public_geo_root = file.path(path.expand("~"), "Lab_Project", DATA_CATEGORY)) {
  if (!identical(normalizePath(SOFTWARE_RUNTIME_ROOT, winslash = "/", mustWork = TRUE),
                 normalizePath(dirname(SOFTWARE_ENTRY_PATH), winslash = "/", mustWork = TRUE)))
    stop("Verified runtime root is inconsistent.")
  if (!is.function(project_reader)) stop("Maintenance project reader is invalid.")
  public_root <- normalizePath(public_root, winslash = "/", mustWork = FALSE)
  dir.create(public_root, recursive = TRUE, showWarnings = FALSE)
  if (!dir.exists(public_root)) stop("Could not create maintenance output directory.")
  generated <- timestamp_fn()
  if (!grepl("^[0-9]{8}T[0-9]{6}Z$", generated)) stop("Maintenance timestamp is not canonical.")
  archive_name <- paste0("SOP-GEO-001_maintenance_", generated, "_v", PIPELINE_VERSION, ".tar.gz")
  tools <- tryCatch(
    maintenance_tool_capability_preflight(),
    error = function(error) {
      writeLines(paste0("ERROR: ", conditionMessage(error)), con = stderr())
      NULL
    }
  )
  if (is.null(tools)) return(invisible(1L))
  root <- tempfile("maintenance-bundle-", tmpdir = public_root); dir.create(root)
  on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)

  targets <- maintenance_dependency_targets()
  packages <- unique(targets$name)
  cran <- targets$name[targets$ecosystem == "R/CRAN"]
  bioc <- targets$name[targets$ecosystem == "R/Bioconductor" &
                        targets$dependency_class == "R_REQUIRED_RUNTIME"]
  bootstrap <- targets$name[targets$dependency_class == "R_BOOTSTRAP"]
  context <- dependency_library_context()
  compatibility <- dependency_compatibility_rules()
  functional <- dependency_functional_checks()
  package_state <- NULL; package_error <- NULL
  if (is.null(package_backend)) {
    package_state <- tryCatch({
      initial <- bootstrap_dependencies_clean(cran = cran, bioc = bioc, bootstrap = bootstrap,
        engine_path = SOFTWARE_ENTRY_PATH, update = FALSE, library_paths = context$library_paths,
        install_library = context$user_library, compatibility_rules = compatibility,
        functional_checks = functional, logger_fn = function(...) message(...))
      updated <- tryCatch(
        bootstrap_dependencies_clean(cran = cran, bioc = bioc, bootstrap = bootstrap,
          engine_path = SOFTWARE_ENTRY_PATH, update = TRUE, library_paths = context$library_paths,
          install_library = context$user_library, compatibility_rules = compatibility,
          functional_checks = functional, logger_fn = function(...) message(...)),
        error = function(error) {
          message("Maintenance package update retry: ", conditionMessage(error))
          bootstrap_dependencies_clean(cran = cran, bioc = bioc, bootstrap = bootstrap,
            engine_path = SOFTWARE_ENTRY_PATH, update = TRUE, library_paths = context$library_paths,
            install_library = context$user_library, compatibility_rules = compatibility,
            functional_checks = functional, logger_fn = function(...) message(...))
        })
      updated$initial <- initial$initial; updated
    }, error = function(error) { package_error <<- conditionMessage(error); NULL })
  } else {
    package_state <- tryCatch(package_backend$run(cran = cran, bioc = bioc, bootstrap = bootstrap,
      packages = packages, engine_path = SOFTWARE_ENTRY_PATH, library_paths = context$library_paths,
      install_library = context$user_library, compatibility_rules = compatibility,
      functional_checks = functional), error = function(error) {
        package_error <<- conditionMessage(error); NULL
      })
  }
  package_rows <- if (is.null(package_state))
    maintenance_failed_package_rows(targets, package_error %||% "package maintenance failed")
  else maintenance_package_rows(package_state, targets)
  maintenance_write_tsv(package_rows, file.path(root, "package_maintenance.tsv"),
                         MAINTENANCE_PACKAGE_COLUMNS)
  checks <- NULL
  if (!is.null(package_state)) checks <- tryCatch(maintenance_post_upgrade_checks(package_state),
    error = function(error) { package_error <<- conditionMessage(error); NULL })
  environment_pass <- !is.null(checks) && is.null(package_error)

  geo_root <- normalizePath(public_geo_root, winslash = "/", mustWork = FALSE)
  dir.create(geo_root, recursive = TRUE, showWarnings = FALSE)
  projects <- list.dirs(geo_root, recursive = FALSE, full.names = TRUE)
  projects <- projects[basename(projects) != "_runs"]
  facts <- if (length(projects)) lapply(projects, function(path) tryCatch(
    project_reader(path, public_root = geo_root),
    error = function(error) list(kind = "STOPPED_FOR_REVIEW", gse_id = basename(path),
      project_path = maintenance_project_display_path(path, geo_root), project_root = path,
      canonical_terminal = "STOPPED_FOR_REVIEW", reason = "maintenance_reader_error",
      evidence = conditionMessage(error)))) else list()
  success <- Filter(function(x) identical(x$kind, "SUCCESS"), facts)
  candidates <- if (length(success)) do.call(rbind, lapply(success, maintenance_fact_row))
    else data.frame(matrix(nrow = 0L, ncol = length(MAINTENANCE_COVERAGE_COLUMNS),
                           dimnames = list(NULL, MAINTENANCE_COVERAGE_COLUMNS)))
  maintenance_write_tsv(candidates, file.path(root, "coverage_candidates.tsv"),
                         MAINTENANCE_COVERAGE_COLUMNS)
  review_facts <- Filter(function(x) x$kind %in% c("FAILED", "STOPPED_FOR_REVIEW"), facts)
  review <- if (length(review_facts)) do.call(rbind, lapply(review_facts, function(x)
    data.frame(gse_id = x$gse_id, project_path = x$project_path,
      canonical_terminal = x$canonical_terminal, reason = x$reason, evidence_reference = x$evidence,
      stringsAsFactors = FALSE))) else data.frame(matrix(nrow = 0L,
      ncol = length(MAINTENANCE_REVIEW_COLUMNS),
      dimnames = list(NULL, MAINTENANCE_REVIEW_COLUMNS)))
  maintenance_write_tsv(review, file.path(root, "review_summary.tsv"), MAINTENANCE_REVIEW_COLUMNS)
  dir.create(file.path(root, "records"), recursive = TRUE, showWarnings = FALSE)
  record_files <- tryCatch(maintenance_write_records(facts, root, geo_root),
    error = function(error) { package_error <<- conditionMessage(error); NULL })
  if (is.null(record_files)) {
    writeLines(paste0("ERROR: maintenance evidence bundle was not created: ", package_error),
               con = stderr())
    return(invisible(1L))
  }
  check_record <- list(package_update = if (is.null(package_error)) "PASS" else "FAILED",
    archive_tools = "PASS",
    package_load = if (environment_pass) "PASS" else "FAILED",
    doctor = if (environment_pass) "PASS" else "NOT_RUN_OR_FAILED",
    impact_selected_tests = if (environment_pass) "PASS" else "NOT_RUN_OR_FAILED",
    error = if (is.null(package_error)) NULL else substr(package_error, 1L, 240L))
  maintenance_write_manifest(root, generated, check_record, facts, candidates, record_files)
  archive <- tryCatch(maintenance_create_bundle(root, public_root, archive_name, tools),
    error = function(error) { package_error <<- conditionMessage(error); NULL })
  if (is.null(archive)) {
    writeLines(paste0("ERROR: maintenance evidence bundle was not created: ", package_error),
               con = stderr())
    return(invisible(1L))
  }
  cat("SOP-GEO-001 maintenance window\n",
      "Package update: ", if (is.null(package_error)) "PASS" else "FAILED", "\n",
      "Environment checks: ", if (environment_pass) "PASS" else "FAILED", "\n",
      "Projects: SUCCESS=", sum(vapply(facts, function(x) identical(x$kind, "SUCCESS"), logical(1))),
      " FAILED=", sum(vapply(facts, function(x) identical(x$kind, "FAILED"), logical(1))),
      " STOPPED_FOR_REVIEW=", sum(vapply(facts, function(x) identical(x$kind, "STOPPED_FOR_REVIEW"), logical(1))),
      " candidates=", nrow(candidates), "\n", sep = "")
  if (!is.null(package_error)) cat("Review: ", package_error, "\n", sep = "")
  cat("Evidence bundle: ", archive$path, "\n",
      "Evidence bundle SHA-256: ", archive$sha256, "\n", sep = "")
  invisible(if (environment_pass) 0L else 1L)
}
