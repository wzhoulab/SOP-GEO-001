#!/usr/bin/env Rscript
args <- commandArgs(trailingOnly = TRUE)
root <- if (length(args) == 2L && args[1L] == "--root") args[2L] else if (!length(args)) "." else stop("usage: generate_register_views.R [--root DIR]")
source(file.path(root, "scripts/register_lib.R"), local = TRUE)
paths <- register_generate(root)
cat("REGISTER_GENERATION_PASS\n")
cat(paste(paths, collapse = "\n"), "\n", sep = "")
