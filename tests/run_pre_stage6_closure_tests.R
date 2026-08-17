#!/usr/bin/env Rscript

# Focused pre-Stage-6 authority and dependency closure characterization.
# This harness is intentionally static: it never runs the GEO entrypoint,
# installs packages, invokes the builder or accesses the network.

args <- commandArgs(trailingOnly = TRUE)
repo_root <- if (length(args)) normalizePath(args[[1]], mustWork = TRUE) else
  normalizePath(".", mustWork = TRUE)

expect <- function(condition, message) {
  if (!isTRUE(condition)) stop(message, call. = FALSE)
}

read_tsv <- function(path) {
  expect(file.exists(path) && !dir.exists(path), paste("missing:", path))
  utils::read.delim(
    path, sep = "\t", header = TRUE, quote = "", comment.char = "",
    check.names = FALSE, stringsAsFactors = FALSE, colClasses = "character",
    fileEncoding = "UTF-8"
  )
}

safe_path <- function(value) {
  is.character(value) && length(value) == 1L && !is.na(value) &&
    nzchar(value) && !grepl("[\\\\\t\r\n]", value) &&
    !grepl("^/|//|(^|/)\\.{1,2}(/|$)", value)
}

software_path <- file.path(repo_root, "software_tree_manifest.tsv")
dependency_path <- file.path(repo_root, "dependency_manifest.tsv")
release_path <- file.path(repo_root, "packaging", "release_inventory.tsv")
software <- read_tsv(software_path)
dependency <- read_tsv(dependency_path)
release <- read_tsv(release_path)

expect(identical(
  names(software), c("relative_posix_path", "role", "sha256")
), "software-tree schema drifted")
expect(identical(
  names(dependency), c(
    "dependency_id", "name", "ecosystem", "dependency_class",
    "consumer_ids", "consumer_condition", "version_policy",
    "missing_behavior", "installer_responsibility",
    "doctor_responsibility", "platform_scope", "justification"
  )
), "dependency-manifest schema drifted")
expect(identical(
  names(release), c(
    "stable_id", "member_class", "source_authority", "source_reference",
    "bundle_path", "install_disposition", "installed_relative_path",
    "mode", "required"
  )
), "release-inventory schema drifted")
expect(all(vapply(software$relative_posix_path, safe_path, logical(1))),
       "software-tree contains unsafe paths")
expect(all(grepl("^[0-9a-f]{64}$", software$sha256)),
       "software-tree contains invalid digests")
expect(!anyDuplicated(software$relative_posix_path),
       "software-tree contains duplicate paths")
expect(identical(
  order(software$relative_posix_path, software$role, method = "radix"),
  seq_len(nrow(software))
), "software-tree is not canonically ordered")
expect(sum(software$role == "R_ENTRYPOINT") == 1L,
       "software-tree entrypoint cardinality is not one")
expect(any(software$relative_posix_path == "dependency_manifest.tsv" &
          software$role == "R_RUNTIME_RESOURCE"),
       "dependency manifest is not a software-tree runtime resource")

dependency_classes <- c(
  "R_BASE", "R_RECOMMENDED", "R_REQUIRED_RUNTIME", "R_BOOTSTRAP",
  "R_OPTIONAL_ROUTE", "SYSTEM_RUNTIME", "SYSTEM_INSTALL",
  "SYSTEM_UNINSTALL", "SYSTEM_BUILD", "TEST_ONLY",
  "DOCUMENTATION_MAINTENANCE_ONLY"
)
expect(all(dependency$dependency_class %in% dependency_classes),
       "dependency manifest contains an unsupported class")
expect(!anyDuplicated(dependency$dependency_id),
       "dependency manifest contains duplicate stable IDs")
expect(identical(
  order(dependency$dependency_id, method = "radix"), seq_len(nrow(dependency))
), "dependency manifest is not canonically ordered")
expect(all(dependency$consumer_ids != ""),
       "dependency manifest contains an empty consumer authority")
expect(!any(grepl("[0-9]+:[0-9]+", dependency$consumer_ids)),
       "dependency manifest incorrectly embeds path:line evidence")

expect(!anyDuplicated(release$stable_id), "release inventory stable IDs collide")
expect(all(release$required == "TRUE"), "release inventory has an optional required row")
expect(sum(release$stable_id == "runtime_tree") == 1L,
       "release inventory runtime expansion cardinality is not one")
expect(all(release$mode %in% c("0644", "0755")),
       "release inventory contains an unsupported mode")
expect(all(release$source_authority %in% c(
  "repository", "software_tree_manifest", "builder"
)), "release inventory contains an unsupported source authority")

runtime_files <- software[software$role %in% c("R_ENTRYPOINT", "R_MODULE"), , drop = FALSE]
runtime_root <- repo_root

namespace_hits <- function(line) {
  hits <- character()
  line <- gsub("(['\"])(?:\\\\.|(?!\\1).)*\\1", "", line,
               perl = TRUE)
  pattern <- "([A-Za-z][A-Za-z0-9.]*)::(:)?[A-Za-z][A-Za-z0-9._]*"
  starts <- gregexpr(pattern, line, perl = TRUE)[[1L]]
  if (starts[[1L]] > 0L) {
    matched <- regmatches(line, list(starts))[[1L]]
    hits <- c(hits, sub("::.*$", "", matched))
  }
  hits
}

constant_call_hits <- function(line, function_name) {
  argument <- if (function_name %in% c("library", "require")) {
    "(?:['\"]([^'\"]+)['\"]|([A-Za-z][A-Za-z0-9.]*))"
  } else {
    "['\"]([^'\"]+)['\"]"
  }
  pattern <- paste0(
    function_name,
    "[[:space:]]*\\([[:space:]]*", argument
  )
  match <- regexec(pattern, line, perl = TRUE)
  value <- regmatches(line, match)[[1L]]
  if (length(value) < 2L) return(character())
  candidates <- value[-1L]
  candidates <- candidates[nzchar(candidates)]
  if (length(candidates)) candidates[[1L]] else character()
}

scan_runtime <- function(path) {
  lines <- readLines(path, warn = FALSE, encoding = "UTF-8")
  records <- list()
  unresolved_dynamic <- list()
  add <- function(name, form, condition, line_number) {
    records[[length(records) + 1L]] <<- data.frame(
      name = name, form = form, condition = condition,
      evidence = paste0(path, ":", line_number), stringsAsFactors = FALSE
    )
  }
  add_unresolved <- function(form, line_number) {
    unresolved_dynamic[[length(unresolved_dynamic) + 1L]] <<- data.frame(
      form = form, evidence = paste0(path, ":", line_number),
      stringsAsFactors = FALSE
    )
  }
  for (line_number in seq_along(lines)) {
    line <- lines[[line_number]]
    for (name in namespace_hits(line)) {
      add(name, if (grepl(paste0(name, ":::"), line, fixed = TRUE)) ":::" else "::",
          "static", line_number)
    }
    for (name in constant_call_hits(line, "library")) {
      add(name, "library()", "static", line_number)
    }
    for (name in constant_call_hits(line, "require")) {
      add(name, "require()", "static", line_number)
    }
    for (name in constant_call_hits(line, "requireNamespace")) {
      add(name, "requireNamespace()", "static", line_number)
    }
    for (name in constant_call_hits(line, "loadNamespace")) {
      add(name, "loadNamespace()", "static", line_number)
    }
    for (name in constant_call_hits(line, "getExportedValue")) {
      add(name, "getExportedValue()", "static", line_number)
    }
    for (name in constant_call_hits(line, "asNamespace")) {
      add(name, "asNamespace()", "static", line_number)
    }
    if (grepl("loadNamespace\\((package|bootstrap\\[\\[1L\\]\\])\\)", line,
              perl = TRUE) ||
        grepl("getExportedValue\\(bootstrap\\[\\[1L\\]\\]", line,
              perl = TRUE)) {
      add("BiocManager", "controlled-dynamic", "manifest-controlled", line_number)
    }
    if (grepl('"vctrs"', line, fixed = TRUE)) {
      add("vctrs", "controlled-dynamic", "manifest-controlled", line_number)
    }
    for (function_name in c(
      "library", "require", "requireNamespace", "loadNamespace",
      "getExportedValue", "asNamespace"
    )) {
      has_call <- grepl(
        paste0("\\b", function_name, "[[:space:]]*\\("), line, perl = TRUE
      )
      has_constant_name <- length(constant_call_hits(line, function_name)) > 0L
      controlled <-
        (function_name == "loadNamespace" && grepl(
          "loadNamespace[[:space:]]*\\([[:space:]]*(package|bootstrap\\[\\[1L\\]\\])[[:space:]]*\\)",
          line, perl = TRUE
        )) ||
        (function_name == "getExportedValue" && grepl(
          "getExportedValue[[:space:]]*\\([[:space:]]*bootstrap\\[\\[1L\\]\\]",
          line, perl = TRUE
        ))
      if (has_call && !has_constant_name && !controlled) {
        add_unresolved(paste0(function_name, "()"), line_number)
      }
    }
  }
  unresolved <- if (length(unresolved_dynamic)) {
    do.call(rbind, unresolved_dynamic)
  } else {
    data.frame(form = character(), evidence = character(), stringsAsFactors = FALSE)
  }
  if (!length(records)) {
    result <- data.frame(
      name = character(), form = character(), condition = character(),
      evidence = character(), stringsAsFactors = FALSE
    )
  } else {
    result <- do.call(rbind, records)
  }
  attr(result, "unresolved_dynamic") <- unresolved
  result
}

scans <- lapply(runtime_files$relative_posix_path, function(relative_path) {
  scan_runtime(file.path(runtime_root, relative_path))
})
names(scans) <- runtime_files$relative_posix_path
evidence <- if (length(scans)) do.call(rbind, scans) else data.frame()
unresolved_dynamic <- lapply(scans, attr, which = "unresolved_dynamic")
unresolved_dynamic <- unresolved_dynamic[vapply(
  unresolved_dynamic, nrow, integer(1L)
) > 0L]
unresolved_dynamic <- if (length(unresolved_dynamic)) {
  do.call(rbind, unresolved_dynamic)
} else {
  data.frame(form = character(), evidence = character(), stringsAsFactors = FALSE)
}
expect(!nrow(unresolved_dynamic), paste(
  "unresolved dynamic dependency call(s):",
  paste(unresolved_dynamic$evidence, collapse = ", ")
))
declared <- dependency$name[grepl("^R/", dependency$ecosystem)]
used <- unique(evidence$name)
used_but_undeclared <- setdiff(used, declared)
expect(!length(used_but_undeclared), paste(
  "used-but-undeclared dependency(s):", paste(used_but_undeclared, collapse = ", ")
))

required <- dependency$name[dependency$dependency_class == "R_REQUIRED_RUNTIME"]
missing_required <- setdiff(required, used)
expect(!length(missing_required), paste(
  "required-but-unconsumed dependency(s):", paste(missing_required, collapse = ", ")
))
implicit_used <- dependency$name[
  dependency$dependency_class == "R_BASE" &
    dependency$consumer_ids == "all_r_runtime_members"
]
declared_but_unused <- setdiff(declared, unique(c(used, implicit_used)))
expect(!length(declared_but_unused), paste(
  "declared-but-unused dependency(s):", paste(declared_but_unused, collapse = ", ")
))
expect(all(c("base", "methods", "stats", "utils") %in% declared),
       "R base distribution authority is incomplete")
expect(all(c("openssl", "jsonlite") %in% required),
       "openssl/jsonlite are not required runtime classifications")
optional_route_status <- if (any(dependency$dependency_class == "R_OPTIONAL_ROUTE")) {
  "APPLICABLE"
} else {
  "NOT_APPLICABLE"
}
expect(identical(optional_route_status, "NOT_APPLICABLE"),
       "optional-route closure is not frozen as NOT_APPLICABLE")

openssl_evidence <- evidence[evidence$name == "openssl", , drop = FALSE]
expect(nrow(openssl_evidence) == 8L,
       paste("expected eight openssl consumers, observed", nrow(openssl_evidence)))
expect(all(openssl_evidence$form %in% c("::", "getExportedValue()", "controlled-dynamic")),
       "openssl consumer form is not namespaced or controlled dynamic")
expect(any(evidence$name == "jsonlite" & evidence$form == "requireNamespace()"),
       "jsonlite requireNamespace consumer was not scanned")
cat("dependency_evidence_rows=", nrow(evidence), "\n", sep = "")
cat("openssl_consumer_rows=", nrow(openssl_evidence), "\n", sep = "")
cat("declared_but_unused=", length(declared_but_unused), "\n", sep = "")
cat("optional_route=", optional_route_status, "\n", sep = "")

fixture_scan <- function(lines) {
  fixture <- tempfile(fileext = ".R")
  on.exit(unlink(fixture), add = TRUE)
  writeLines(lines, fixture, useBytes = TRUE)
  scan_runtime(fixture)
}
undeclared_fixture <- fixture_scan("badpkg::fn()")
expect("badpkg" %in% setdiff(unique(undeclared_fixture$name), declared),
       "negative undeclared dependency fixture did not fail closed")
dynamic_fixture <- fixture_scan("loadNamespace(package_name)")
dynamic_unresolved <- attr(dynamic_fixture, "unresolved_dynamic")
expect(nrow(dynamic_unresolved) == 1L &&
         dynamic_unresolved$form[[1L]] == "loadNamespace()",
       "unresolved dynamic package fixture was not rejected")
cat("negative_dependency_fixtures=PASS\n")
cat("PRE_STAGE6_CLOSURE_TESTS_PASS\n")
