#!/usr/bin/env Rscript

# Materialize only the declared direct R dependencies and their installed
# Depends/Imports/LinkingTo closure into a task-scoped library. No package
# installation, repository write, or network operation is performed here.

args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 3L || length(args) > 4L) {
  stop(paste(
    "Usage: materialize_declared_r_library.R ARTIFACT_ROOT SOURCE_LIBRARY",
    "TARGET_LIBRARY [DISTRIBUTION_LIBRARY]"
  ), call. = FALSE)
}
artifact_root <- normalizePath(args[[1L]], mustWork = TRUE)
source_library <- normalizePath(args[[2L]], mustWork = TRUE)
target_library <- normalizePath(args[[3L]], mustWork = FALSE)
distribution_library <- if (length(args) == 4L) {
  normalizePath(args[[4L]], mustWork = FALSE)
} else {
  NULL
}

read_tsv <- function(path) {
  utils::read.delim(
    path, sep = "\t", header = TRUE, quote = "", comment.char = "",
    stringsAsFactors = FALSE, check.names = FALSE, colClasses = "character",
    fileEncoding = "UTF-8"
  )
}

manifest_path <- file.path(artifact_root, "engine", "dependency_manifest.tsv")
if (!file.exists(manifest_path) || dir.exists(manifest_path)) {
  stop("artifact dependency manifest is missing", call. = FALSE)
}
manifest <- read_tsv(manifest_path)
direct <- manifest$name[
  grepl("^R/", manifest$ecosystem) &
    manifest$dependency_class %in% c("R_REQUIRED_RUNTIME", "R_BOOTSTRAP")
]
direct <- unique(direct[!direct %in% c("base", "methods", "stats", "utils")])
if (!length(direct)) stop("no declared non-base R dependencies", call. = FALSE)

base_packages <- c("base", "compiler", "datasets", "graphics", "grDevices",
                   "grid", "methods", "parallel", "splines", "stats",
                   "stats4", "tcltk", "tools", "utils")
package_names <- function(description_path) {
  fields <- tryCatch(
    read.dcf(description_path, fields = c("Depends", "Imports", "LinkingTo")),
    error = function(e) NULL
  )
  if (is.null(fields)) return(character())
  text <- paste(na.omit(unlist(fields, use.names = FALSE)), collapse = ",")
  matches <- gregexpr("[A-Za-z][A-Za-z0-9.]*", text, perl = TRUE)[[1L]]
  if (matches[[1L]] < 0L) return(character())
  values <- regmatches(text, list(matches))[[1L]]
  unique(setdiff(values[!is.na(values)], c("R", base_packages)))
}

find_package <- function(package) {
  source_path <- file.path(source_library, package)
  if (dir.exists(source_path)) return(source_path)
  r_home_path <- file.path(R.home("library"), package)
  if (dir.exists(r_home_path)) return(r_home_path)
  NA_character_
}

queue <- direct
seen <- character()
source_paths <- character()
while (length(queue)) {
  package <- queue[[1L]]
  queue <- queue[-1L]
  if (package %in% seen || package %in% base_packages) next
  source_path <- find_package(package)
  if (is.na(source_path)) {
    stop("declared dependency closure is not materializable from local libraries: ", package,
         call. = FALSE)
  }
  seen <- c(seen, package)
  source_paths <- c(source_paths, source_path)
  queue <- c(queue, setdiff(package_names(file.path(source_path, "DESCRIPTION")), seen))
}

copy_package <- function(source_path, target_library, package) {
  target <- file.path(target_library, package)
  dir.create(target, recursive = TRUE, showWarnings = FALSE)
  entries <- list.files(
    source_path, all.files = TRUE, no.. = TRUE, full.names = TRUE
  )
  if (!length(entries) || !all(file.copy(
    entries, target, recursive = TRUE, copy.date = TRUE
  ))) {
    stop("could not materialize package: ", package, call. = FALSE)
  }
}

dir.create(target_library, recursive = TRUE, showWarnings = FALSE)
if (!dir.exists(target_library)) stop("could not create isolated library", call. = FALSE)
for (index in seq_along(seen)) {
  copy_package(source_paths[[index]], target_library, seen[[index]])
}

distribution_count <- 0L
if (!is.null(distribution_library)) {
  dir.create(distribution_library, recursive = TRUE, showWarnings = FALSE)
  distribution_paths <- list.dirs(
    R.home("library"), full.names = TRUE, recursive = FALSE
  )
  priorities <- vapply(distribution_paths, function(path) {
    description <- tryCatch(
      read.dcf(file.path(path, "DESCRIPTION"), fields = "Priority"),
      error = function(e) NULL
    )
    if (is.null(description) || !length(description[[1L]])) {
      NA_character_
    } else {
      as.character(description[[1L]])
    }
  }, character(1))
  distribution_paths <- distribution_paths[priorities %in% c("base", "recommended")]
  for (path in distribution_paths) {
    copy_package(path, distribution_library, basename(path))
  }
  distribution_count <- length(distribution_paths)
}

write.table(
  data.frame(package = seen, source_path = source_paths, stringsAsFactors = FALSE),
  file = file.path(target_library, "DECLARED_CLOSURE.tsv"), sep = "\t",
  quote = FALSE, row.names = FALSE, na = ""
)
cat("declared_direct_r_packages=", length(direct), "\n", sep = "")
cat("materialized_dependency_closure=", length(seen), "\n", sep = "")
cat("materialized_r_distribution_packages=", distribution_count, "\n", sep = "")
cat("isolated_library=", target_library, "\n", sep = "")
