# SOP-GEO-001 non-scientific CLI request contract.
# Loaded only by the verified formal R entrypoint; this file has no dispatch.

validate_cli_gse_id <- function(x) {
  if (!is.character(x) || length(x) != 1L || is.na(x)) {
    stop("gse_id must be one character value, for example 'GSE31056'.")
  }
  x <- toupper(trimws(x))
  if (!grepl("^GSE[0-9]+$", x)) {
    stop("Invalid GEO Series accession: ", x)
  }
  x
}

parse_cli_args <- function(args) {
  if (!is.character(args)) {
    stop("Internal CLI error: args must be a character vector.")
  }

  if (length(args) == 1L && identical(args[[1L]], "--help")) {
    return(list(action = "help", status = 0L))
  }
  if (length(args) == 1L && identical(args[[1L]], "--version")) {
    return(list(action = "version", status = 0L))
  }
  if (length(args) == 1L && identical(args[[1L]], "--doctor")) {
    return(list(action = "doctor", status = 0L))
  }
  if (length(args) == 1L && identical(args[[1L]], "--maintain")) {
    return(list(action = "maintain", status = 0L))
  }
  if (length(args) == 0L) {
    return(list(
      action = "error", status = 2L,
      message = "Exactly one GSE accession is required."
    ))
  }
  if (length(args) != 1L) {
    return(list(
      action = "error", status = 2L,
      message = "Exactly one argument is required; extra arguments are not allowed."
    ))
  }
  if (startsWith(args[[1L]], "-")) {
    return(list(
      action = "error", status = 2L,
      message = paste0("Unknown option: ", args[[1L]])
    ))
  }

  validation <- tryCatch(
    list(gse_id = validate_cli_gse_id(args[[1L]]), error = NULL),
    error = function(e) list(gse_id = NULL, error = conditionMessage(e))
  )
  if (!is.null(validation$error)) {
    return(list(
      action = "error", status = 2L, message = validation$error
    ))
  }

  list(action = "run", status = 0L, gse_id = validation$gse_id)
}

check_analysis_start_directory <- function(
    current_directory = getwd(),
    home_directory = path.expand("~")) {

  current_directory <- normalizePath(
    current_directory, winslash = "/", mustWork = TRUE
  )
  home_directory <- normalizePath(
    home_directory, winslash = "/", mustWork = TRUE
  )

  list(
    allowed = identical(current_directory, home_directory),
    current_directory = current_directory,
    home_directory = home_directory
  )
}
