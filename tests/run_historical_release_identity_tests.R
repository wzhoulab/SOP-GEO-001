#!/usr/bin/env Rscript

# Non-default historical release identity gate.
# This test reads tagged blobs but never sources or executes production code.
# It uses only base R, Git and the system SHA-256 utility; it performs no
# network access, package installation, CLI replay or real GEO run.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) != 1L) {
  stop("Could not resolve the historical identity test path.", call. = FALSE)
}
test_script <- normalizePath(
  sub("^--file=", "", script_arg), winslash = "/", mustWork = TRUE
)
repo_root <- normalizePath(
  file.path(dirname(test_script), ".."), winslash = "/", mustWork = TRUE
)
old_wd <- setwd(repo_root)
on.exit(setwd(old_wd), add = TRUE)

MANIFEST <- "tests/fixtures/historical_release_identity.tsv"
EXPECTED_COLUMNS <- c(
  "version", "tag_name", "tag_object_sha", "peeled_commit_sha",
  "script_path", "line_count", "sha256"
)
EXPECTED_VERSIONS <- c(
  "v0.4.15", "v0.5.0", "v0.5.1",
  "v0.6.0", "v0.6.1", "v0.6.2", "v0.6.3", "v0.6.4", "v0.6.5",
  "v0.6.6", "v0.7.0", "v0.7.1", "v0.8.0"
)

fail <- function(...) {
  stop(paste0(..., collapse = ""), call. = FALSE)
}

command_output <- function(command, args, description) {
  output <- suppressWarnings(system2(
    command, args, stdout = TRUE, stderr = TRUE
  ))
  status <- attr(output, "status")
  if (!is.null(status) && status != 0L) {
    fail(
      description, " failed with status ", status, ": ",
      paste(output, collapse = "\n")
    )
  }
  unname(output)
}

git_output <- function(args, description) {
  command_output("git", args, description)
}

sha256_file <- function(path) {
  backend <- if (nzchar(Sys.which("sha256sum"))) {
    "sha256sum"
  } else if (nzchar(Sys.which("shasum"))) {
    "shasum"
  } else {
    fail("Neither sha256sum nor shasum is available.")
  }
  args <- if (identical(backend, "sha256sum")) {
    shQuote(path)
  } else {
    c("-a", "256", shQuote(path))
  }
  output <- command_output(
    backend, args, paste0(backend, " for ", path)
  )
  if (length(output) != 1L) {
    fail(backend, " returned an unexpected number of lines for ", path, ".")
  }
  digest <- sub("[[:space:]].*$", "", output[[1L]])
  if (!grepl("^[0-9a-fA-F]{64}$", digest)) {
    fail(backend, " returned a non-canonical SHA-256 digest for ", path, ".")
  }
  tolower(digest)
}

blob_line_count <- function(path) {
  connection <- file(path, open = "rb")
  on.exit(close(connection), add = TRUE)
  size <- file.info(path)$size
  bytes <- readBin(connection, what = "raw", n = size)
  as.integer(sum(bytes == as.raw(10L)))
}

if (!file.exists(MANIFEST)) {
  fail("Historical release identity manifest is missing: ", MANIFEST)
}

manifest <- read.delim(
  MANIFEST,
  stringsAsFactors = FALSE,
  check.names = FALSE,
  na.strings = character()
)

if (!identical(colnames(manifest), EXPECTED_COLUMNS)) {
  fail("Historical identity manifest columns do not match the fixed schema.")
}
if (nrow(manifest) != 13L) {
  fail("Historical identity manifest must contain exactly thirteen releases.")
}
if (!identical(manifest$version, EXPECTED_VERSIONS) ||
    !identical(manifest$tag_name, EXPECTED_VERSIONS)) {
  fail("Historical releases are missing, added or out of order.")
}
if (anyNA(manifest) ||
    any(!vapply(manifest, function(x) all(nzchar(as.character(x))), logical(1)))) {
  fail("Historical identity manifest contains a missing or empty value.")
}
if (anyDuplicated(manifest$version) || anyDuplicated(manifest$tag_name)) {
  fail("Historical identity manifest contains a duplicate release or tag.")
}
if (any(!grepl("^[0-9a-f]{40}$", manifest$tag_object_sha)) ||
    any(!grepl("^[0-9a-f]{40}$", manifest$peeled_commit_sha)) ||
    any(!grepl("^[0-9a-f]{64}$", manifest$sha256))) {
  fail("Historical identity manifest contains a malformed SHA.")
}
line_text <- as.character(manifest$line_count)
if (any(!grepl("^[1-9][0-9]*$", line_text))) {
  fail("Historical identity manifest contains an invalid line count.")
}
forbidden_scope <- paste(
  manifest$version, manifest$tag_name, manifest$script_path
)
if (any(grepl("dev|checkpoint", forbidden_scope, ignore.case = TRUE))) {
  fail("Historical identity manifest contains development/checkpoint scope.")
}

validate_release <- function(row) {
  tag_ref <- paste0("refs/tags/", row$tag_name)
  tag_type <- git_output(
    c("cat-file", "-t", tag_ref),
    paste0("tag type lookup for ", row$tag_name)
  )
  if (!identical(tag_type, "tag")) {
    fail(row$tag_name, " is not an annotated tag.")
  }

  tag_object <- git_output(
    c("rev-parse", tag_ref),
    paste0("tag object lookup for ", row$tag_name)
  )
  if (!identical(tag_object, row$tag_object_sha)) {
    fail(row$tag_name, " tag-object SHA does not match the manifest.")
  }

  peeled_commit <- git_output(
    c("rev-parse", paste0(tag_ref, "^{}")),
    paste0("peeled commit lookup for ", row$tag_name)
  )
  if (!identical(peeled_commit, row$peeled_commit_sha)) {
    fail(row$tag_name, " peeled commit SHA does not match the manifest.")
  }

  object_spec <- paste0(row$peeled_commit_sha, ":", row$script_path)
  object_type <- git_output(
    c("cat-file", "-t", object_spec),
    paste0("script object lookup for ", row$tag_name)
  )
  if (!identical(object_type, "blob")) {
    fail(row$tag_name, " formal script is not a Git blob.")
  }

  blob_path <- tempfile(
    paste0("sop_geo_", gsub("[^A-Za-z0-9]", "_", row$version), "_"),
    fileext = ".R"
  )
  error_path <- tempfile("sop_geo_git_blob_stderr_")
  on.exit(unlink(c(blob_path, error_path), force = TRUE), add = TRUE)
  status <- system2(
    "git", c("cat-file", "blob", object_spec),
    stdout = blob_path, stderr = error_path
  )
  if (!identical(status, 0L)) {
    detail <- if (file.exists(error_path)) {
      paste(readLines(error_path, warn = FALSE), collapse = "\n")
    } else {
      ""
    }
    fail(row$tag_name, " tagged script extraction failed: ", detail)
  }

  observed_sha <- sha256_file(blob_path)
  if (!identical(observed_sha, row$sha256)) {
    fail(row$tag_name, " tagged script SHA-256 does not match the manifest.")
  }
  observed_lines <- blob_line_count(blob_path)
  if (!identical(observed_lines, as.integer(row$line_count))) {
    fail(row$tag_name, " tagged script line count does not match the manifest.")
  }
  invisible(TRUE)
}

passed <- 0L
for (i in seq_len(nrow(manifest))) {
  row <- manifest[i, , drop = FALSE]
  error <- tryCatch({
    validate_release(row)
    NULL
  }, error = identity)
  if (is.null(error)) {
    passed <- passed + 1L
    cat("[PASS] ", row$version, " formal release identity\n", sep = "")
  } else {
    cat(
      "[FAIL] ", row$version, " formal release identity: ",
      conditionMessage(error), "\n", sep = "", file = stderr()
    )
  }
}

cat(
  "\nHistorical release identity tests: ",
  passed, "/", nrow(manifest), " passed\n", sep = ""
)
if (passed != nrow(manifest)) {
  cat("HISTORICAL_RELEASE_IDENTITY_TESTS_FAILED\n", file = stderr())
  quit(save = "no", status = 1L)
}
cat("HISTORICAL_RELEASE_IDENTITY_TESTS_PASS\n")
