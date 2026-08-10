stage2_4_fail <- function(...) stop(paste0(...), call. = FALSE)

stage2_4_expect_true <- function(value, message) {
  if (!isTRUE(value)) stage2_4_fail(message)
  invisible(TRUE)
}

stage2_4_expect_identical <- function(observed, expected, message) {
  if (!identical(observed, expected)) {
    stage2_4_fail(
      message, "\nObserved: ", paste(capture.output(str(observed)), collapse = " "),
      "\nExpected: ", paste(capture.output(str(expected)), collapse = " ")
    )
  }
  invisible(TRUE)
}

stage2_4_load_api <- function(
    engine_path = "SOP_GEO_001_v0.8.1.R",
    runtime_root = normalizePath(".", mustWork = TRUE)) {
  old_runtime_root <- Sys.getenv("SOP_GEO_RUNTIME_ROOT", unset = NA_character_)
  on.exit({
    if (is.na(old_runtime_root)) {
      Sys.unsetenv("SOP_GEO_RUNTIME_ROOT")
    } else {
      Sys.setenv(SOP_GEO_RUNTIME_ROOT = old_runtime_root)
    }
  }, add = TRUE)
  Sys.setenv(SOP_GEO_RUNTIME_ROOT = runtime_root)
  api <- new.env(parent = baseenv())
  suppressMessages(sys.source(engine_path, envir = api))
  api
}

stage2_4_capture_condition <- function(fn) {
  tryCatch(fn(), error = identity)
}

stage2_4_extract_main_locals <- function(api, names) {
  expressions <- as.list(body(api$main))[-1L]
  target <- new.env(parent = environment(api$main))
  for (name in names) {
    if (exists(name, envir = api, inherits = FALSE)) {
      assign(name, get(name, envir = api, inherits = FALSE), envir = target)
      next
    }
    hits <- Filter(function(expr) {
      is.call(expr) && identical(expr[[1L]], as.name("<-")) &&
        identical(as.character(expr[[2L]]), name)
    }, expressions)
    if (length(hits) != 1L) {
      stage2_4_fail("Expected one main-local helper ", name, "; found ", length(hits), ".")
    }
    eval(hits[[1L]], envir = target)
  }
  target
}
