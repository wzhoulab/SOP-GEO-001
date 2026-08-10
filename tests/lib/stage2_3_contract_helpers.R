# Stage 2.3 scientific population/unit contract helpers. Test authority only.

stage2_3_fail <- function(...) stop(paste0(..., collapse = ""), call. = FALSE)

stage2_3_expect_true <- function(value, message) {
  if (!isTRUE(value)) stage2_3_fail(message)
  invisible(TRUE)
}

stage2_3_expect_identical <- function(actual, expected, message) {
  if (!identical(actual, expected)) {
    stage2_3_fail(
      message, "\nExpected: ", paste(capture.output(str(expected)), collapse = " "),
      "\nActual: ", paste(capture.output(str(actual)), collapse = " ")
    )
  }
  invisible(TRUE)
}

stage2_3_error <- function(fn) tryCatch({ fn(); NULL }, error = identity)

stage2_3_load_api <- function(engine_path = "SOP_GEO_001_v0.8.1.R") {
  api <- new.env(parent = baseenv())
  sys.source(engine_path, envir = api)
  api
}

stage2_3_membership <- function(api, gse_id, gsm) {
  header <- c(
    paste0("^SERIES = ", gse_id),
    paste0("!Series_sample_id = ", gsm)
  )
  api$validate_series_soft_membership_header(header[[1L]], header, gse_id)
}

stage2_3_metadata <- function(gsm, eligible, platform = "GPL24676",
                              processing = "aligned and quantified",
                              organism = "homo sapiens") {
  eligible <- gsm %in% eligible
  data.frame(
    geo_accession = gsm,
    platform_id = platform,
    title = ifelse(eligible, "RNA-seq expression", "eCLIP RNA binding"),
    library_strategy_ch1 = ifelse(eligible, "RNA-Seq", "OTHER"),
    library_source_ch1 = ifelse(eligible, "TRANSCRIPTOMIC", "OTHER"),
    library_selection_ch1 = ifelse(eligible, "cDNA", "OTHER"),
    data_processing = processing,
    organism_ch1 = organism,
    stringsAsFactors = FALSE
  )
}

stage2_3_population <- function(api, gse_id = "GSE923001", gsm = NULL,
                                eligible = NULL, metadata = NULL) {
  if (is.null(gsm)) gsm <- paste0("GSM", 923001:923013)
  if (is.null(eligible)) eligible <- gsm[seq_len(min(5L, length(gsm)))]
  if (is.null(metadata)) metadata <- stage2_3_metadata(gsm, eligible)
  membership <- stage2_3_membership(api, gse_id, gsm)
  api$derive_authoritative_population_facts(
    population_authority = "series_soft_membership", gse_id = gse_id,
    series_membership = membership, metadata = metadata
  )
}

stage2_3_pr01_population <- function(api, gse_id = "GSE923101",
                                     gsm = paste0("GSM", 923101:923103)) {
  api$derive_authoritative_population_facts(
    population_authority = "validated_pr01_mapped_roster", gse_id = gse_id,
    validated_mapped_roster = gsm
  )
}

stage2_3_expect_review <- function(api, fn, reason) {
  error <- stage2_3_error(fn)
  stage2_3_expect_true(inherits(error, "sop_geo_stage1_scientific_review"),
                       paste0("Expected scientific review for ", reason, "."))
  stage2_3_expect_identical(error$reason_code, reason,
                            paste0("Review reason changed for ", reason, "."))
  error
}

stage2_3_fact_comparison <- function(reference, mutation, label) {
  stage2_3_expect_true(!identical(reference, mutation),
                       paste0("Mutation was not detected: ", label, "."))
  invisible(TRUE)
}

