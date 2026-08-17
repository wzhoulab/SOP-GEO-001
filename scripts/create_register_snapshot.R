#!/usr/bin/env Rscript
args <- commandArgs(trailingOnly = TRUE)
root <- "."
report <- "register/validation/register_validation.tsv"
if (length(args)) {
  i <- 1L
  while (i <= length(args)) {
    if (args[i] == "--root") { root <- args[i + 1L]; i <- i + 2L; next }
    if (args[i] == "--validation-report") { report <- args[i + 1L]; i <- i + 2L; next }
    stop("unknown argument: ", args[i])
  }
}
source(file.path(root, "scripts/register_lib.R"), local = TRUE)
id <- register_create_snapshot(root, report)
cat("REGISTER_SNAPSHOT_CREATED\t", id, "\n", sep = "")
