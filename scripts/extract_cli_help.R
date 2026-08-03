#!/usr/bin/env Rscript

# Extract CLI_USAGE from a production engine without sourcing or executing it.

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) {
  stop("Usage: extract_cli_help.R ENGINE", call. = FALSE)
}

engine <- normalizePath(args[[1L]], winslash = "/", mustWork = TRUE)
expressions <- parse(engine, keep.source = FALSE)
is_cli_usage_assignment <- vapply(expressions, function(expression) {
  is.call(expression) &&
    length(expression) == 3L &&
    identical(expression[[1L]], as.name("<-")) &&
    identical(expression[[2L]], as.name("CLI_USAGE"))
}, logical(1))

if (sum(is_cli_usage_assignment) != 1L) {
  stop("Engine must contain exactly one top-level CLI_USAGE assignment.", call. = FALSE)
}

help <- eval(
  expressions[[which(is_cli_usage_assignment)]][[3L]],
  envir = new.env(parent = baseenv())
)
if (!is.character(help) || length(help) == 0L || anyNA(help)) {
  stop("CLI_USAGE must evaluate to a non-empty character vector.", call. = FALSE)
}
writeLines(help, con = stdout(), useBytes = TRUE)
