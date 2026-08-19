#!/usr/bin/env Rscript
args <- commandArgs(trailingOnly = TRUE)
root <- "."
write_report <- NA_character_
check_snapshot <- TRUE
current_contract <- TRUE
if (length(args)) {
  i <- 1L
  while (i <= length(args)) {
    if (args[i] == "--root") { root <- args[i + 1L]; i <- i + 2L; next }
    if (args[i] == "--write-report") { write_report <- args[i + 1L]; i <- i + 2L; next }
    if (args[i] == "--current") { current_contract <- TRUE; i <- i + 1L; next }
    if (args[i] == "--no-snapshot") { check_snapshot <- FALSE; i <- i + 1L; next }
    if (args[i] == "--historical-formal") { current_contract <- FALSE; i <- i + 1L; next }
    stop("unknown argument: ", args[i])
  }
}
source(file.path(root, "scripts/register_lib.R"), local = TRUE)
checks <- if (current_contract) {
  register_current_contract(root)
} else {
  register_validate(root, check_snapshot = check_snapshot, check_drift = TRUE,
                    formal_root = root)
}
report <- register_checks_with_overall(checks)
if (!is.na(write_report)) {
  if (check_snapshot) register_stop("VALIDATION_REPORT_PUBLICATION", "write-report requires --no-snapshot")
  register_publish_final_validation_report(root, write_report)
  report <- register_expected_final_report(root)
}
for (i in seq_len(nrow(report))) cat(report$check_id[i], report$status[i], report$detail[i], sep = "\t", fill = TRUE)
quit(status = if (register_validation_pass(checks)) 0L else 1L)
