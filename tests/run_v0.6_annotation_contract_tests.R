#!/usr/bin/env Rscript

# SOP-GEO-001 v0.6 annotation contract baseline.
#
# This suite is deliberately independent from the historical/global runners.
# It performs no network access, package installation, GEO access or production
# annotation lookup. Legacy behavior is loaded from the immutable v0.5.1 tag
# tree in memory. Local helpers below are test assertions/oracles only.

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) != 1L) {
  stop("Could not resolve this test script from --file.", call. = FALSE)
}
test_script <- normalizePath(sub("^--file=", "", script_arg), mustWork = TRUE)
repo_root <- normalizePath(file.path(dirname(test_script), ".."), mustWork = TRUE)
setwd(repo_root)

EXPECTED_TAG_OBJECT <- "8777ed42e5403aa69fdea8b6182f1b3e0737fddd"
EXPECTED_PEELED_COMMIT <- "598e2ce854e500c28741dc86d9eb1cf0a38af131"
EXPECTED_SCRIPT <- "SOP_GEO_expression_pipeline_v0.5.1.R"
EXPECTED_SCRIPT_LINES <- 7204L
EXPECTED_SCRIPT_SHA256 <-
  "a8f05b92e7c947b687821253d5241133901c805e03d971b0e4a95829cff96de7"
EXPECTED_V060_TAG_OBJECT <- "dd391a6dfb0c454bc1d6a4087ea5bd54dcb32a7e"
EXPECTED_V060_PEELED_COMMIT <- "7a6c54494f1ac52ec597de7c9e79e1018a476b88"
EXPECTED_V060_TREE <- "0e8b09e5e12ae1af6bfdf83b83d1e36986c19a44"
EXPECTED_V060_HISTORICAL_SCRIPT <-
  "SOP_GEO_expression_pipeline_v0.6.0.R"
EXPECTED_V060_HISTORICAL_LINES <- 9030L
EXPECTED_V060_HISTORICAL_SHA256 <-
  "e9d9884e31a872a25bb878d063c6032ddfe1c9393dd32f78d474dc6a8d4bbea6"
V061_FUNCTIONAL_BASELINE <-
  "0cdfcfd8d352d884d4deb3038ef50f612bd3321a"
V061_DEVELOPMENT_SCRIPT <- "SOP_GEO_001_v0.6.1-dev.R"
EXPECTED_V061_TAG_OBJECT <-
  "5af8a0fb273afe0dc918a1959cad4bf492d19a93"
EXPECTED_V061_PEELED_COMMIT <-
  "a88e0cd257ff00e3285adea01d37364a5f3a5899"
EXPECTED_V061_TREE <-
  "3b2fe62ca23d5b8bc06e84eb0c23795349676640"
V061_FORMAL_SCRIPT <- "SOP_GEO_001_v0.6.1.R"
EXPECTED_V061_SCRIPT_LINES <- 9257L
EXPECTED_V061_SCRIPT_SHA256 <-
  "20f038d4964300e5a9d858f974bbf7fc8e60a855f943f54e45af940f173a482a"
V062_FUNCTIONAL_BASELINE <-
  "7b4f666941032220aba6b21f1106128e61bcc4ec"
EXPECTED_V062_FUNCTIONAL_TREE <-
  "f17f69686689bd9f92e4da973e284bbd7fa118aa"
V062_DEVELOPMENT_SCRIPT <- "SOP_GEO_001_v0.6.2-dev.R"
EXPECTED_V062_DEVELOPMENT_LINES <- 9748L
EXPECTED_V062_DEVELOPMENT_SHA256 <-
  "00d6c38d76770c9a87b7c2c5a38e527a46610881a4890c7ac4904094dc0afd40"
EXPECTED_V062_TAG_OBJECT <-
  "a6f9a18d9ed8bec32af56c516e26cc46f59b1a3e"
EXPECTED_V062_PEELED_COMMIT <-
  "c2749bfffa93e40a7ee654e05ef1d0d56bf5464e"
EXPECTED_V062_TREE <-
  "b8f32044fb969e1ad0a7b65b334761d089c1f583"
V062_FORMAL_SCRIPT <- "SOP_GEO_001_v0.6.2.R"
EXPECTED_V062_FORMAL_LINES <- 9748L
EXPECTED_V062_FORMAL_SHA256 <-
  "76faf2206d619fef40c40014f734eef44e96352410ee3c6418c546c967310c3f"
V063_FUNCTIONAL_BASELINE <-
  "3d0eb370d5251ce30a66000086fcefb5be4abb6f"
EXPECTED_V063_FUNCTIONAL_TREE <-
  "d0b4ef7f4f6aedd1251b2401340dddc6b3e0d310"
V063_DEVELOPMENT_SCRIPT <- paste0("SOP_GEO_001_v0.6.3", "-dev.R")
EXPECTED_V063_DEVELOPMENT_LINES <- 12809L
EXPECTED_V063_DEVELOPMENT_SHA256 <-
  "0bb3b4747c69dc35754550893349a31adb3922670f48df30cf0af7feefc1c9e3"
CANDIDATE_SCRIPT <- "SOP_GEO_001_v0.6.3.R"
SNAPSHOT_CHECKSUM_MANIFEST <-
  "validation/ensembl110_annotation_snapshot_artifacts.sha256"
EXPECTED_SNAPSHOT_CHECKSUMS <- c(
  paste0(
    "5b9de1572db5cfecedbee00295ab7736e2c313ce209a3b0d2ac2ae67017fc788",
    "  ensembl110_human_gene_crosswalk.tsv"
  ),
  paste0(
    "7bf6abdf3287b4a409b640a965dc54acbeb23ba7db443a522221fdbfbfd05904",
    "  ensembl110_human_gene_crosswalk.manifest.tsv"
  ),
  paste0(
    "b3b08ca0b51a66be658d4c93cd817426c50d3568eb0294914f1e41f5822d2d74",
    "  ensembl110_mouse_gene_crosswalk.tsv"
  ),
  paste0(
    "80599d106e4e747d38bab5710a02dbd774222c795f8f774ab1c2ed076f51cf97",
    "  ensembl110_mouse_gene_crosswalk.manifest.tsv"
  )
)

CONTRACT_PATH <- "docs/annotation_contract_v1.md"
FIXTURE_ROOT <- "tests/fixtures/annotation_reference"
HUMAN_FIXTURE <- file.path(
  FIXTURE_ROOT, "ensembl110_human_gene_crosswalk_fixture.tsv"
)
MOUSE_FIXTURE <- file.path(
  FIXTURE_ROOT, "ensembl110_mouse_gene_crosswalk_fixture.tsv"
)
HUMAN_MANIFEST <- file.path(
  FIXTURE_ROOT, "ensembl110_human_gene_crosswalk_fixture.manifest.tsv"
)
MOUSE_MANIFEST <- file.path(
  FIXTURE_ROOT, "ensembl110_mouse_gene_crosswalk_fixture.manifest.tsv"
)

EXPECTED_FIXTURE_COLUMNS <- c(
  "fixture_case", "ensembl_gene_id", "official_gene_symbol",
  "official_symbol_authority", "entrezgene_id", "description",
  "test_source_symbol"
)
EXPECTED_MANIFEST_COLUMNS <- c("field", "value")
EXPECTED_MANIFEST_FIELDS <- c(
  "snapshot_id", "schema_version", "archive_host", "ensembl_release",
  "species", "dataset", "official_symbol_attribute", "row_count",
  "file_sha256"
)
EXPECTED_FEATURE_ANNOTATION_COLUMNS <- c(
  "feature_row_id", "original_feature_id", "feature_id_namespace",
  "source_gene_symbol", "source_ensembl_gene_id", "source_entrez_gene_id",
  "source_description", "official_gene_symbol", "official_symbol_authority",
  "gene_symbol", "ensembl_gene_id", "entrez_gene_id", "description",
  "gene_key", "gene_key_namespace", "gene_key_value", "mapping_status",
  "symbol_status", "excel_date_like", "annotation_source",
  "annotation_reference_id", "annotation_conflict_detail"
)
EXPECTED_GENE_ANNOTATION_COLUMNS <- c(
  "gene_key", "gene_key_namespace", "gene_key_value",
  "official_gene_symbol", "gene_symbol", "ensembl_gene_id",
  "entrez_gene_id", "description", "mapping_status",
  "annotation_reference_id", "n_source_features"
)
EXPECTED_FIELD_PROVENANCE_COLUMNS <- c(
  "record_type", "record_id", "field_name", "field_value", "source_kind",
  "source_locator", "source_column_or_attribute", "reference_id",
  "transformation", "resolution_status"
)

fixture_tests_run <- 0L
fixture_contract_passes <- 0L
expected_failure_tests_run <- 0L
expected_v051_failures_detected <- 0L
v060_behavior_tests_run <- 0L
v060_behavior_passes <- 0L
unexpected_test_failures <- 0L

fail <- function(...) {
  stop(paste0(..., collapse = ""), call. = FALSE)
}

expect_true <- function(value, message) {
  if (!isTRUE(value)) fail(message)
  invisible(TRUE)
}

expect_identical <- function(actual, expected, message) {
  if (!identical(actual, expected)) {
    fail(
      message,
      "\nExpected: ", paste(capture.output(str(expected)), collapse = " "),
      "\nActual: ", paste(capture.output(str(actual)), collapse = " ")
    )
  }
  invisible(TRUE)
}

run_fixture_contract_test <- function(description, fn) {
  fixture_tests_run <<- fixture_tests_run + 1L
  outcome <- tryCatch(
    {
      fn()
      TRUE
    },
    error = function(e) {
      cat("[FAIL] ", description, ": ", conditionMessage(e), "\n", sep = "")
      FALSE
    }
  )
  if (outcome) {
    fixture_contract_passes <<- fixture_contract_passes + 1L
    cat("[PASS] ", description, "\n", sep = "")
  } else {
    unexpected_test_failures <<- unexpected_test_failures + 1L
  }
  invisible(outcome)
}

run_expected_contract_failure <- function(description, fn) {
  expected_failure_tests_run <<- expected_failure_tests_run + 1L
  outcome <- tryCatch(
    isTRUE(fn()),
    error = function(e) {
      cat(
        "[UNEXPECTED_TEST_FAILURE] ", description, ": ",
        conditionMessage(e), "\n", sep = ""
      )
      NA
    }
  )
  if (isTRUE(outcome)) {
    expected_v051_failures_detected <<-
      expected_v051_failures_detected + 1L
    cat("[EXPECTED_CONTRACT_FAILURE] ", description, "\n", sep = "")
  } else {
    unexpected_test_failures <<- unexpected_test_failures + 1L
    if (!is.na(outcome)) {
      cat(
        "[UNEXPECTED_TEST_FAILURE] Expected legacy defect was not detected: ",
        description, "\n", sep = ""
      )
    }
  }
  invisible(outcome)
}

run_v060_behavior_test <- function(description, fn) {
  v060_behavior_tests_run <<- v060_behavior_tests_run + 1L
  outcome <- tryCatch(
    {
      fn()
      TRUE
    },
    error = function(e) {
      cat(
        "[FAIL] v0.6 behavior: ", description, ": ",
        conditionMessage(e), "\n", sep = ""
      )
      FALSE
    }
  )
  if (outcome) {
    v060_behavior_passes <<- v060_behavior_passes + 1L
    cat("[PASS] v0.6 behavior: ", description, "\n", sep = "")
  } else {
    unexpected_test_failures <<- unexpected_test_failures + 1L
  }
  invisible(outcome)
}

git_output <- function(args) {
  output <- suppressWarnings(system2("git", args, stdout = TRUE, stderr = TRUE))
  status <- attr(output, "status")
  if (!is.null(status) && status != 0L) {
    fail(
      "git command failed: git ", paste(args, collapse = " "),
      "\n", paste(output, collapse = "\n")
    )
  }
  output
}

sha256_file <- function(path) {
  output <- suppressWarnings(
    system2("sha256sum", path, stdout = TRUE, stderr = TRUE)
  )
  status <- attr(output, "status")
  if (!is.null(status) && status != 0L) {
    fail("sha256sum failed for ", path, ": ", paste(output, collapse = "\n"))
  }
  strsplit(output[[1L]], "[[:space:]]+")[[1L]][[1L]]
}

manifest_value <- function(manifest, field) {
  hits <- which(manifest$field == field)
  expect_identical(
    length(hits), 1L, paste0("Manifest field count is not one: ", field)
  )
  manifest$value[[hits]]
}

read_fixture <- function(path) {
  utils::read.delim(
    path,
    stringsAsFactors = FALSE,
    check.names = FALSE,
    quote = "",
    comment.char = "",
    colClasses = "character",
    na.strings = character()
  )
}

read_manifest <- function(path) {
  utils::read.delim(
    path,
    stringsAsFactors = FALSE,
    check.names = FALSE,
    quote = "",
    comment.char = "",
    colClasses = "character",
    na.strings = character()
  )
}

cat("SOP-GEO-001 v0.6 annotation contract baseline tests\n")
cat("Repository: ", repo_root, "\n", sep = "")
cat("Network/GEO/package operations: disabled by suite design\n\n")

release_lines <- git_output(c("show", paste0("v0.5.1:", EXPECTED_SCRIPT)))
release_text <- paste0(paste(release_lines, collapse = "\n"), "\n")
release_sha_output <- suppressWarnings(
  system(
    paste0(
      "git show v0.5.1:", EXPECTED_SCRIPT,
      " | sha256sum"
    ),
    intern = TRUE
  )
)
release_sha <- strsplit(
  release_sha_output[[1L]], "[[:space:]]+"
)[[1L]][[1L]]

human_fixture <- read_fixture(HUMAN_FIXTURE)
mouse_fixture <- read_fixture(MOUSE_FIXTURE)
human_manifest <- read_manifest(HUMAN_MANIFEST)
mouse_manifest <- read_manifest(MOUSE_MANIFEST)
contract_lines <- readLines(CONTRACT_PATH, warn = FALSE)
contract_text <- paste(contract_lines, collapse = "\n")

# ---------------------------------------------------------------------------
# F1. Fixture and contract self-checks
# ---------------------------------------------------------------------------

run_fixture_contract_test("v0.5.1 release identity gate", function() {
  expect_identical(
    git_output(c("rev-parse", "refs/tags/v0.5.1"))[[1L]],
    EXPECTED_TAG_OBJECT,
    "Annotated tag object changed."
  )
  expect_identical(
    git_output(c("cat-file", "-t", EXPECTED_TAG_OBJECT))[[1L]],
    "tag",
    "v0.5.1 is not an annotated tag object."
  )
  expect_identical(
    git_output(c("rev-parse", "v0.5.1^{}"))[[1L]],
    EXPECTED_PEELED_COMMIT,
    "v0.5.1 peeled commit changed."
  )
  expect_identical(
    length(release_lines), EXPECTED_SCRIPT_LINES,
    "v0.5.1 script line count changed."
  )
  expect_identical(
    release_sha, EXPECTED_SCRIPT_SHA256,
    "v0.5.1 script SHA-256 changed."
  )
})

run_fixture_contract_test("historical v0.6.0 tag identity is exact", function() {
  expect_identical(
    git_output(c("rev-parse", "refs/tags/v0.6.0^{tag}"))[[1L]],
    EXPECTED_V060_TAG_OBJECT,
    "Historical v0.6.0 annotated tag object changed."
  )
  expect_identical(
    git_output(c("rev-parse", "refs/tags/v0.6.0^{}"))[[1L]],
    EXPECTED_V060_PEELED_COMMIT,
    "Historical v0.6.0 peeled commit changed."
  )
  expect_identical(
    git_output(c("rev-parse", "refs/tags/v0.6.0^{tree}"))[[1L]],
    EXPECTED_V060_TREE,
    "Historical v0.6.0 tree changed."
  )
  historical_lines <- git_output(c(
    "show",
    paste0(
      "refs/tags/v0.6.0:", EXPECTED_V060_HISTORICAL_SCRIPT
    )
  ))
  historical_sha_output <- suppressWarnings(system(
    paste0(
      "git show refs/tags/v0.6.0:", EXPECTED_V060_HISTORICAL_SCRIPT,
      " | sha256sum"
    ),
    intern = TRUE
  ))
  historical_sha <- strsplit(
    historical_sha_output[[1L]], "[[:space:]]+"
  )[[1L]][[1L]]
  expect_identical(
    length(historical_lines), EXPECTED_V060_HISTORICAL_LINES,
    "Historical v0.6.0 script line count changed."
  )
  expect_identical(
    historical_sha, EXPECTED_V060_HISTORICAL_SHA256,
    "Historical v0.6.0 script SHA-256 changed."
  )
})

run_fixture_contract_test("historical v0.6.1 tag identity is exact", function() {
  expect_identical(
    git_output(c("rev-parse", "refs/tags/v0.6.1"))[[1L]],
    EXPECTED_V061_TAG_OBJECT,
    "Historical v0.6.1 annotated tag object changed."
  )
  expect_identical(
    git_output(c("cat-file", "-t", "refs/tags/v0.6.1"))[[1L]],
    "tag",
    "Historical v0.6.1 tag is not annotated."
  )
  expect_identical(
    git_output(c("rev-parse", "refs/tags/v0.6.1^{}"))[[1L]],
    EXPECTED_V061_PEELED_COMMIT,
    "Historical v0.6.1 peeled commit changed."
  )
  expect_identical(
    git_output(c("rev-parse", "refs/tags/v0.6.1^{}^{tree}"))[[1L]],
    EXPECTED_V061_TREE,
    "Historical v0.6.1 tree changed."
  )
  historical_lines <- git_output(c(
    "show", paste0("refs/tags/v0.6.1:", V061_FORMAL_SCRIPT)
  ))
  historical_sha_output <- suppressWarnings(system(
    paste0(
      "git show refs/tags/v0.6.1:", V061_FORMAL_SCRIPT,
      " | sha256sum"
    ),
    intern = TRUE
  ))
  historical_sha <- strsplit(
    historical_sha_output[[1L]], "[[:space:]]+"
  )[[1L]][[1L]]
  expect_identical(
    length(historical_lines), EXPECTED_V061_SCRIPT_LINES,
    "Historical v0.6.1 script line count changed."
  )
  expect_identical(
    historical_sha, EXPECTED_V061_SCRIPT_SHA256,
    "Historical v0.6.1 script SHA-256 changed."
  )
})

run_fixture_contract_test("historical v0.6.2 tag identity is exact", function() {
  expect_identical(
    git_output(c("rev-parse", "refs/tags/v0.6.2"))[[1L]],
    EXPECTED_V062_TAG_OBJECT,
    "Historical v0.6.2 annotated tag object changed."
  )
  expect_identical(
    git_output(c("cat-file", "-t", "refs/tags/v0.6.2"))[[1L]],
    "tag",
    "Historical v0.6.2 tag is not annotated."
  )
  expect_identical(
    git_output(c("rev-parse", "refs/tags/v0.6.2^{}"))[[1L]],
    EXPECTED_V062_PEELED_COMMIT,
    "Historical v0.6.2 peeled commit changed."
  )
  expect_identical(
    git_output(c("rev-parse", "refs/tags/v0.6.2^{tree}"))[[1L]],
    EXPECTED_V062_TREE,
    "Historical v0.6.2 tree changed."
  )
  historical_lines <- git_output(c(
    "show", paste0("refs/tags/v0.6.2:", V062_FORMAL_SCRIPT)
  ))
  historical_sha_output <- suppressWarnings(system(
    paste0(
      "git show refs/tags/v0.6.2:", V062_FORMAL_SCRIPT,
      " | sha256sum"
    ),
    intern = TRUE
  ))
  historical_sha <- strsplit(
    historical_sha_output[[1L]], "[[:space:]]+"
  )[[1L]][[1L]]
  expect_identical(
    length(historical_lines), EXPECTED_V062_FORMAL_LINES,
    "Historical v0.6.2 script line count changed."
  )
  expect_identical(
    historical_sha, EXPECTED_V062_FORMAL_SHA256,
    "Historical v0.6.2 script SHA-256 changed."
  )
})

run_fixture_contract_test("v0.6.3 formal identity is exact", function() {
  expect_true(file.exists(CANDIDATE_SCRIPT), "v0.6.3 formal script is missing.")
  expect_identical(
    Sys.glob("SOP_GEO_001_v*.R"),
    CANDIDATE_SCRIPT,
    "The formal SOP script is not the unique current entry point."
  )
  expect_true(
    !file.exists(V063_DEVELOPMENT_SCRIPT),
    "The v0.6.3 development script remains as a second current entry point."
  )
  expect_true(
    !file.exists(V062_DEVELOPMENT_SCRIPT),
    "The v0.6.2 development script remains as a second current entry point."
  )
  expect_true(
    !file.exists(V062_FORMAL_SCRIPT),
    "The v0.6.2 formal script remains as a second current entry point."
  )
  expect_true(
    !file.exists("SOP_GEO_001_v0.6.1.R"),
    "The v0.6.1 formal script remains as a second current entry point."
  )
  expect_true(
    !file.exists("SOP_GEO_expression_pipeline_v0.6.0.R"),
    "The superseded v0.6.0 production filename remains in the working tree."
  )
  expect_true(
    !file.exists("SOP_GEO_001_v0.6.0.R"),
    "The renamed v0.6.0 script remains as a second entry point."
  )
  lines <- readLines(CANDIDATE_SCRIPT, warn = FALSE)
  expect_identical(
    sum(lines == "# Version: 0.6.3"), 1L,
    "v0.6.3 formal header identity is missing or duplicated."
  )
  expect_identical(
    sum(lines == paste0(
      "# Status: Internal Stable Production Release only when obtained from ",
      "the PI-approved annotated v0.6.3 tag"
    )),
    1L,
    "v0.6.3 formal release status is missing or duplicated."
  )
  expect_identical(
    sum(lines == 'PIPELINE_VERSION <- "0.6.3"'), 1L,
    "v0.6.3 PIPELINE_VERSION is missing or duplicated."
  )
  expect_identical(
    sum(lines == 'CURRENT_SCRIPT_FILENAME <- "SOP_GEO_001_v0.6.3.R"'),
    1L,
    "v0.6.3 current-script filename is missing or duplicated."
  )
  expected_usage <- c(
    '  "Usage: Rscript SOP_GEO_001_v0.6.3.R <GSE_ACCESSION>",',
    '  "       Rscript SOP_GEO_001_v0.6.3.R --help",',
    '  "       Rscript SOP_GEO_001_v0.6.3.R --version",'
  )
  expect_true(
    all(vapply(expected_usage, function(value) sum(lines == value) == 1L,
               logical(1))),
    "v0.6.3 CLI usage identity is incomplete or duplicated."
  )
  expect_identical(
    sum(lines == "#   1. Run: Rscript SOP_GEO_001_v0.6.3.R GSE31056"),
    1L,
    "v0.6.3 routine-use filename is missing or duplicated."
  )
  expect_identical(
    paste(readLines("VERSION", warn = FALSE), collapse = "\n"),
    "0.6.3",
    "Repository VERSION is not v0.6.3."
  )
  expect_identical(
    readLines(SNAPSHOT_CHECKSUM_MANIFEST, warn = FALSE),
    EXPECTED_SNAPSHOT_CHECKSUMS,
    "Ensembl 110 deployment artifact checksums changed."
  )
})

run_fixture_contract_test(
  "v0.6.3 promotion changes only approved identity lines",
  function() {
    expect_identical(
      git_output(c("rev-parse", V063_FUNCTIONAL_BASELINE))[[1L]],
      V063_FUNCTIONAL_BASELINE,
      "Approved v0.6.3 development baseline commit changed."
    )
    expect_identical(
      git_output(c(
        "rev-parse", paste0(V063_FUNCTIONAL_BASELINE, "^{tree}")
      ))[[1L]],
      EXPECTED_V063_FUNCTIONAL_TREE,
      "Approved v0.6.3 development baseline tree changed."
    )
    development_lines <- git_output(c(
      "show",
      paste0(V063_FUNCTIONAL_BASELINE, ":", V063_DEVELOPMENT_SCRIPT)
    ))
    expect_identical(
      length(development_lines), EXPECTED_V063_DEVELOPMENT_LINES,
      "Approved v0.6.3 development line count changed."
    )
    development_sha_output <- suppressWarnings(system(
      paste0(
        "git show ", V063_FUNCTIONAL_BASELINE, ":",
        V063_DEVELOPMENT_SCRIPT, " | sha256sum"
      ),
      intern = TRUE
    ))
    development_sha <- strsplit(
      development_sha_output[[1L]], "[[:space:]]+"
    )[[1L]][[1L]]
    expect_identical(
      development_sha, EXPECTED_V063_DEVELOPMENT_SHA256,
      "Approved v0.6.3 development SHA-256 changed."
    )

    development_version <- paste0("0.6.3", "-dev")
    approved_from <- c(
      paste0("# Version: ", development_version),
      paste0(
        "# Status: Internal Development Candidate; ",
        "not a stable production release"
      ),
      paste0(
        "#   1. Run: Rscript ", V063_DEVELOPMENT_SCRIPT, " GSE31056"
      ),
      paste0("# COMMAND-LINE ENTRY -- v", development_version),
      paste0('PIPELINE_VERSION <- "', development_version, '"'),
      paste0(
        'CURRENT_SCRIPT_FILENAME <- "', V063_DEVELOPMENT_SCRIPT, '"'
      ),
      paste0(
        '  "Usage: Rscript ', V063_DEVELOPMENT_SCRIPT,
        ' <GSE_ACCESSION>",'
      ),
      paste0(
        '  "       Rscript ', V063_DEVELOPMENT_SCRIPT, ' --help",'
      ),
      paste0(
        '  "       Rscript ', V063_DEVELOPMENT_SCRIPT, ' --version",'
      )
    )
    approved_to <- c(
      "# Version: 0.6.3",
      paste0(
        "# Status: Internal Stable Production Release only when obtained from ",
        "the PI-approved annotated v0.6.3 tag"
      ),
      "#   1. Run: Rscript SOP_GEO_001_v0.6.3.R GSE31056",
      "# COMMAND-LINE ENTRY -- v0.6.3",
      'PIPELINE_VERSION <- "0.6.3"',
      'CURRENT_SCRIPT_FILENAME <- "SOP_GEO_001_v0.6.3.R"',
      '  "Usage: Rscript SOP_GEO_001_v0.6.3.R <GSE_ACCESSION>",',
      '  "       Rscript SOP_GEO_001_v0.6.3.R --help",',
      '  "       Rscript SOP_GEO_001_v0.6.3.R --version",'
    )
    expected_formal_lines <- development_lines
    for (i in seq_along(approved_from)) {
      positions <- which(expected_formal_lines == approved_from[[i]])
      expect_identical(
        length(positions), 1L,
        paste0("Approved v0.6.3 identity line count changed: ", i)
      )
      expected_formal_lines[[positions]] <- approved_to[[i]]
    }
    expect_identical(
      readLines(CANDIDATE_SCRIPT, warn = FALSE),
      expected_formal_lines,
      "Formal v0.6.3 executable differs beyond approved identity replacements."
    )
  }
)

run_fixture_contract_test(
  "historical v0.6.2 promotion changed only approved identity lines",
  function() {
    expect_identical(
      git_output(c("rev-parse", V062_FUNCTIONAL_BASELINE))[[1L]],
      V062_FUNCTIONAL_BASELINE,
      "Approved v0.6.2 functional baseline commit changed."
    )
    expect_identical(
      git_output(c(
        "rev-parse", paste0(V062_FUNCTIONAL_BASELINE, "^{tree}")
      ))[[1L]],
      EXPECTED_V062_FUNCTIONAL_TREE,
      "Approved v0.6.2 functional baseline tree changed."
    )
    development_lines <- git_output(c(
      "show",
      paste0(V062_FUNCTIONAL_BASELINE, ":", V062_DEVELOPMENT_SCRIPT)
    ))
    expect_identical(
      length(development_lines), EXPECTED_V062_DEVELOPMENT_LINES,
      "Approved v0.6.2 development line count changed."
    )
    development_sha_output <- suppressWarnings(system(
      paste0(
        "git show ", V062_FUNCTIONAL_BASELINE, ":",
        V062_DEVELOPMENT_SCRIPT, " | sha256sum"
      ),
      intern = TRUE
    ))
    development_sha <- strsplit(
      development_sha_output[[1L]], "[[:space:]]+"
    )[[1L]][[1L]]
    expect_identical(
      development_sha, EXPECTED_V062_DEVELOPMENT_SHA256,
      "Approved v0.6.2 development SHA-256 changed."
    )
    approved_from <- c(
      "# Version: 0.6.2-dev",
      paste0(
        "# Status: Internal Development Candidate; ",
        "not a stable production release"
      ),
      "#   1. Run: Rscript SOP_GEO_001_v0.6.2-dev.R GSE31056",
      "# COMMAND-LINE ENTRY -- v0.6.2-dev",
      'PIPELINE_VERSION <- "0.6.2-dev"',
      '  "Usage: Rscript SOP_GEO_001_v0.6.2-dev.R <GSE_ACCESSION>",',
      '  "       Rscript SOP_GEO_001_v0.6.2-dev.R --help",',
      '  "       Rscript SOP_GEO_001_v0.6.2-dev.R --version",'
    )
    approved_to <- c(
      "# Version: 0.6.2",
      paste0(
        "# Status: Internal Stable Production Release only when obtained from ",
        "the PI-approved annotated v0.6.2 tag"
      ),
      "#   1. Run: Rscript SOP_GEO_001_v0.6.2.R GSE31056",
      "# COMMAND-LINE ENTRY -- v0.6.2",
      'PIPELINE_VERSION <- "0.6.2"',
      '  "Usage: Rscript SOP_GEO_001_v0.6.2.R <GSE_ACCESSION>",',
      '  "       Rscript SOP_GEO_001_v0.6.2.R --help",',
      '  "       Rscript SOP_GEO_001_v0.6.2.R --version",'
    )
    expected_formal_lines <- development_lines
    for (i in seq_along(approved_from)) {
      positions <- which(expected_formal_lines == approved_from[[i]])
      expect_identical(
        length(positions), 1L,
        paste0("Approved v0.6.2 development identity line count changed: ", i)
      )
      expected_formal_lines[[positions]] <- approved_to[[i]]
    }
    expect_identical(
      git_output(c(
        "show", paste0("refs/tags/v0.6.2:", V062_FORMAL_SCRIPT)
      )),
      expected_formal_lines,
      "Formal v0.6.2 executable differs beyond approved identity replacements."
    )
  }
)

run_fixture_contract_test(
  "historical v0.6.1 promotion changed only approved identity lines",
  function() {
    development_lines <- git_output(c(
      "show",
      paste0(V061_FUNCTIONAL_BASELINE, ":", V061_DEVELOPMENT_SCRIPT)
    ))
    approved_from <- c(
      "# Version: 0.6.1-dev",
      paste0(
        "# Status: Internal Development Candidate; ",
        "not a stable production release"
      ),
      "#   1. Run: Rscript SOP_GEO_001_v0.6.1-dev.R GSE31056",
      "# COMMAND-LINE ENTRY -- v0.6.1-dev",
      'PIPELINE_VERSION <- "0.6.1-dev"',
      '  "Usage: Rscript SOP_GEO_001_v0.6.1-dev.R <GSE_ACCESSION>",',
      '  "       Rscript SOP_GEO_001_v0.6.1-dev.R --help",',
      '  "       Rscript SOP_GEO_001_v0.6.1-dev.R --version",'
    )
    approved_to <- c(
      "# Version: 0.6.1",
      paste0(
        "# Status: Internal Stable Production Release only when obtained from ",
        "the PI-approved annotated v0.6.1 tag"
      ),
      "#   1. Run: Rscript SOP_GEO_001_v0.6.1.R GSE31056",
      "# COMMAND-LINE ENTRY -- v0.6.1",
      'PIPELINE_VERSION <- "0.6.1"',
      '  "Usage: Rscript SOP_GEO_001_v0.6.1.R <GSE_ACCESSION>",',
      '  "       Rscript SOP_GEO_001_v0.6.1.R --help",',
      '  "       Rscript SOP_GEO_001_v0.6.1.R --version",'
    )
    expected_formal_lines <- development_lines
    for (i in seq_along(approved_from)) {
      positions <- which(expected_formal_lines == approved_from[[i]])
      expect_identical(
        length(positions), 1L,
        paste0("Approved development identity line count changed: ", i)
      )
      expected_formal_lines[[positions]] <- approved_to[[i]]
    }
    expect_identical(
      git_output(c(
        "show", paste0("refs/tags/v0.6.1:", V061_FORMAL_SCRIPT)
      )),
      expected_formal_lines,
      "Formal v0.6.1 executable differs beyond approved identity replacements."
    )
  }
)

run_fixture_contract_test("human fixture schema is exact", function() {
  expect_identical(
    colnames(human_fixture), EXPECTED_FIXTURE_COLUMNS,
    "Human fixture columns changed."
  )
})

run_fixture_contract_test("mouse fixture schema is exact", function() {
  expect_identical(
    colnames(mouse_fixture), EXPECTED_FIXTURE_COLUMNS,
    "Mouse fixture columns changed."
  )
})

run_fixture_contract_test("fixture manifest schemas are exact", function() {
  for (manifest in list(human_manifest, mouse_manifest)) {
    expect_identical(
      colnames(manifest), EXPECTED_MANIFEST_COLUMNS,
      "Fixture manifest columns changed."
    )
    expect_identical(
      manifest$field, EXPECTED_MANIFEST_FIELDS,
      "Fixture manifest fields changed."
    )
    expect_true(!anyDuplicated(manifest$field), "Manifest fields are duplicated.")
  }
})

run_fixture_contract_test("manifest row counts match fixtures", function() {
  expect_identical(
    as.integer(manifest_value(human_manifest, "row_count")),
    nrow(human_fixture),
    "Human fixture row count does not match its manifest."
  )
  expect_identical(
    as.integer(manifest_value(mouse_manifest, "row_count")),
    nrow(mouse_fixture),
    "Mouse fixture row count does not match its manifest."
  )
})

run_fixture_contract_test("fixture SHA-256 values independently verify", function() {
  expect_identical(
    sha256_file(HUMAN_FIXTURE),
    manifest_value(human_manifest, "file_sha256"),
    "Human fixture SHA-256 does not verify."
  )
  expect_identical(
    sha256_file(MOUSE_FIXTURE),
    manifest_value(mouse_manifest, "file_sha256"),
    "Mouse fixture SHA-256 does not verify."
  )
})

run_fixture_contract_test("Entrez fixture IDs remain character scalars", function() {
  expect_true(
    is.character(human_fixture$entrezgene_id),
    "Human Entrez IDs were not read as character."
  )
  expect_true(
    is.character(mouse_fixture$entrezgene_id),
    "Mouse Entrez IDs were not read as character."
  )
  expect_true(
    all(grepl("^[0-9]+$", human_fixture$entrezgene_id)),
    "Human fixture contains a non-scalar or non-numeric Entrez ID."
  )
  expect_true(
    all(grepl("^[0-9]+$", mouse_fixture$entrezgene_id)),
    "Mouse fixture contains a non-scalar or non-numeric Entrez ID."
  )
})

run_fixture_contract_test("official symbol authorities are HGNC and MGI", function() {
  expect_identical(
    unique(human_fixture$official_symbol_authority), "HGNC",
    "Human fixture authority is not HGNC."
  )
  expect_identical(
    unique(mouse_fixture$official_symbol_authority), "MGI",
    "Mouse fixture authority is not MGI."
  )
  expect_identical(
    manifest_value(human_manifest, "official_symbol_attribute"),
    "hgnc_symbol",
    "Human manifest does not pin hgnc_symbol."
  )
  expect_identical(
    manifest_value(mouse_manifest, "official_symbol_attribute"),
    "mgi_symbol",
    "Mouse manifest does not pin mgi_symbol."
  )
  expect_identical(
    manifest_value(human_manifest, "archive_host"),
    "https://jul2023.archive.ensembl.org",
    "Human manifest does not pin the Ensembl 110 archive host."
  )
  expect_identical(
    manifest_value(mouse_manifest, "archive_host"),
    "https://jul2023.archive.ensembl.org",
    "Mouse manifest does not pin the Ensembl 110 archive host."
  )
})

run_fixture_contract_test("human fixture covers every approved synthetic case", function() {
  required_cases <- c(
    "known_tp53", "known_brca2", "alternative_source_symbol",
    "unique_symbol_lookup", "ambiguous_symbol_a", "ambiguous_symbol_b",
    "ensembl_multi_entrez_a", "ensembl_multi_entrez_b",
    "conflict_entity_a", "conflict_entity_b",
    "date_like_1_mar_a", "date_like_1_mar_b",
    "date_like_2_mar_a", "date_like_2_mar_b"
  )
  expect_identical(
    sort(human_fixture$fixture_case), sort(required_cases),
    "Human fixture case coverage changed."
  )
  expect_identical(
    sum(human_fixture$test_source_symbol == "1-Mar"), 2L,
    "Human fixture does not contain two 1-Mar stable entities."
  )
  expect_identical(
    sum(human_fixture$test_source_symbol == "2-Mar"), 2L,
    "Human fixture does not contain two 2-Mar stable entities."
  )
  multi <- human_fixture[
    human_fixture$fixture_case %in%
      c("ensembl_multi_entrez_a", "ensembl_multi_entrez_b"),
  ]
  expect_identical(
    length(unique(multi$ensembl_gene_id)), 1L,
    "Human multi-Entrez case no longer shares one Ensembl ID."
  )
  expect_identical(
    length(unique(multi$entrezgene_id)), 2L,
    "Human multi-Entrez case no longer has two Entrez candidates."
  )
})

run_fixture_contract_test(
  "mouse fixture covers approved cases and rejects a human species ID",
  function() {
    required_cases <- c(
      "known_trp53", "known_gapdh", "unique_entrez_lookup",
      "unique_symbol_lookup", "ambiguous_symbol_a", "ambiguous_symbol_b"
    )
    expect_identical(
      sort(mouse_fixture$fixture_case), sort(required_cases),
      "Mouse fixture case coverage changed."
    )
    expect_true(
      all(grepl("^ENSMUSG[0-9]+$", mouse_fixture$ensembl_gene_id)),
      "Mouse fixture contains a non-mouse Ensembl namespace."
    )
    human_test_id <- human_fixture$ensembl_gene_id[
      human_fixture$fixture_case == "known_tp53"
    ]
    expect_identical(
      length(human_test_id), 1L,
      "Human species-mismatch test ID is unavailable."
    )
    expect_true(
      !(human_test_id %in% mouse_fixture$ensembl_gene_id),
      "Human Ensembl ID incorrectly resolves in the mouse fixture."
    )
  }
)

run_fixture_contract_test("contract contains no floating reference wording", function() {
  forbidden <- grepl(
    "\\b(current|latest)\\b", contract_text,
    ignore.case = TRUE, perl = TRUE
  )
  expect_true(
    !forbidden,
    "Contract contains a floating current/latest reference."
  )
})

run_fixture_contract_test("contract pins Ensembl 110 and stable_gene_key_v1", function() {
  required <- c(
    "ensembl_release: 110",
    "hsapiens_gene_ensembl",
    "hgnc_symbol",
    "mmusculus_gene_ensembl",
    "mgi_symbol",
    "stable_gene_key_v1",
    "ensembl-r110-gene-crosswalk-v1"
  )
  missing <- required[!vapply(
    required, function(value) grepl(value, contract_text, fixed = TRUE),
    logical(1)
  )]
  expect_identical(
    missing, character(), "Contract is missing fixed reference/key tokens."
  )
})

run_fixture_contract_test("gene expression first four columns are exact", function() {
  schema <- paste(
    c(
      "official_gene_symbol",
      "entrez_gene_id",
      "ensembl_gene_id",
      "gene_key",
      "<sample columns...>"
    ),
    collapse = "\n"
  )
  expect_true(
    grepl(schema, contract_text, fixed = TRUE),
    "Gene-level expression schema does not contain the exact first four columns."
  )
})

# ---------------------------------------------------------------------------
# Load immutable v0.5.1 helpers from the tag tree in memory.
# ---------------------------------------------------------------------------

release_expressions <- parse(text = release_text, keep.source = FALSE)
top_assignment <- function(expressions, name) {
  hits <- Filter(
    function(x) {
      is.call(x) && identical(x[[1L]], as.name("<-")) &&
        identical(as.character(x[[2L]]), name)
    },
    as.list(expressions)
  )
  if (length(hits) != 1L) {
    fail("Expected one top-level assignment of ", name, "; found ", length(hits))
  }
  hits[[1L]]
}

legacy_container <- new.env(parent = baseenv())
eval(top_assignment(release_expressions, "main"), envir = legacy_container)
legacy_main_expressions <- as.list(body(legacy_container$main))[-1L]
legacy_env <- new.env(parent = environment(legacy_container$main))

extract_legacy_local <- function(name) {
  hits <- Filter(
    function(x) {
      is.call(x) && identical(x[[1L]], as.name("<-")) &&
        identical(as.character(x[[2L]]), name)
    },
    legacy_main_expressions
  )
  if (length(hits) != 1L) {
    fail(
      "Expected one direct v0.5.1 main() definition of ", name,
      "; found ", length(hits)
    )
  }
  eval(hits[[1L]], envir = legacy_env)
}

for (name in c(
  "normalize_name", "find_column", "safe_character",
  "strip_ensembl_version", "is_ensembl_gene",
  "parse_affymetrix_gene_assignment", "standardize_annotation",
  "choose_gene_key", "collapse_expression"
)) {
  extract_legacy_local(name)
}
legacy_env$MICROARRAY_GENE_COLLAPSE <- "max_mean"

# TEST-ONLY ORACLE: construct only the seven-column legacy annotation shape.
# This helper is not a resolver, stable-key implementation or production API.
legacy_annotation <- function(
    feature_rows, symbols, ensembl = NA_character_, entrez = NA_character_,
    descriptions = NA_character_) {
  n <- length(feature_rows)
  recycle <- function(x) {
    if (length(x) == 1L) rep(x, n) else x
  }
  data.frame(
    feature_row_id = feature_rows,
    original_feature_id = feature_rows,
    gene_symbol = recycle(symbols),
    ensembl_gene_id = recycle(ensembl),
    entrez_gene_id = recycle(entrez),
    description = recycle(descriptions),
    annotation_source = rep("synthetic_source", n),
    stringsAsFactors = FALSE,
    row.names = feature_rows
  )
}

legacy_rnaseq_collapse <- function(annotation, values = NULL) {
  n <- nrow(annotation)
  if (is.null(values)) values <- seq_len(n)
  expression <- cbind(sample_a = values, sample_b = values + 1)
  rownames(expression) <- annotation$feature_row_id
  legacy_env$collapse_expression(
    expression, annotation, "rnaseq", "rnaseq_raw_counts", "gene"
  )
}

# ---------------------------------------------------------------------------
# F2. v0.5.1 behavior calibration.
#
# TRUE means that the approved v0.6 contract violation was detected. These are
# expected calibration findings, not unhandled test errors.
# ---------------------------------------------------------------------------

run_expected_contract_failure(
  "same symbol plus different stable IDs is merged by the old symbol key",
  function() {
    annotation <- legacy_annotation(
      c("f1", "f2"), c("SHARED", "SHARED"),
      c("ENSG90000000001", "ENSG90000000002"), c("900001", "900002")
    )
    collapsed <- legacy_rnaseq_collapse(annotation, c(3, 7))
    nrow(collapsed$expr) == 1L &&
      identical(rownames(collapsed$expr), "SHARED") &&
      identical(unname(collapsed$expr[1L, ]), c(10, 12))
  }
)

run_expected_contract_failure(
  "two stable IDs carrying 1-Mar are merged by the old symbol key",
  function() {
    rows <- human_fixture[human_fixture$test_source_symbol == "1-Mar", ]
    annotation <- legacy_annotation(
      paste0("mar1_", seq_len(nrow(rows))),
      rows$test_source_symbol, rows$ensembl_gene_id, rows$entrezgene_id
    )
    collapsed <- legacy_rnaseq_collapse(annotation)
    nrow(rows) == 2L && nrow(collapsed$expr) == 1L &&
      identical(rownames(collapsed$expr), "1-Mar")
  }
)

run_expected_contract_failure(
  "two stable IDs carrying 2-Mar are merged by the old symbol key",
  function() {
    rows <- human_fixture[human_fixture$test_source_symbol == "2-Mar", ]
    annotation <- legacy_annotation(
      paste0("mar2_", seq_len(nrow(rows))),
      rows$test_source_symbol, rows$ensembl_gene_id, rows$entrezgene_id
    )
    collapsed <- legacy_rnaseq_collapse(annotation)
    nrow(rows) == 2L && nrow(collapsed$expr) == 1L &&
      identical(rownames(collapsed$expr), "2-Mar")
  }
)

run_expected_contract_failure(
  "same stable ID plus different aliases is split by the old symbol key",
  function() {
    annotation <- legacy_annotation(
      c("alias1", "alias2"), c("EGFR", "ERBB"),
      c("ENSG00000146648", "ENSG00000146648"), c("1956", "1956")
    )
    collapsed <- legacy_rnaseq_collapse(annotation)
    nrow(collapsed$expr) == 2L &&
      setequal(rownames(collapsed$expr), c("EGFR", "ERBB"))
  }
)

run_expected_contract_failure(
  "generic gene_id containing Ensembl values can populate legacy Entrez",
  function() {
    source_annotation <- data.frame(
      gene_id = c("ENSG00000141510", "ENSG00000139618"),
      gene_symbol = c("TP53", "BRCA2"),
      stringsAsFactors = FALSE,
      row.names = c("f1", "f2")
    )
    result <- legacy_env$standardize_annotation(
      source_annotation, c("f1", "f2"), "rnaseq",
      "series_matrix", "GPL_included"
    )$annotation
    identical(
      result$entrez_gene_id,
      c("ENSG00000141510", "ENSG00000139618")
    )
  }
)

run_expected_contract_failure(
  "semicolon multi-Entrez is accepted in a legacy scalar field",
  function() {
    source_annotation <- data.frame(
      original_feature_id = "f1",
      gene_symbol = "TP53",
      ensembl_gene_id = "ENSG00000141510",
      entrez_gene_id = "7157;900001",
      stringsAsFactors = FALSE,
      row.names = "f1"
    )
    result <- legacy_env$standardize_annotation(
      source_annotation, "f1", "rnaseq",
      "validated_supplementary_table", "GPL_included"
    )$annotation
    identical(result$entrez_gene_id, "7157;900001")
  }
)

run_expected_contract_failure(
  "row-level annotation_source cannot represent field-level provenance",
  function() {
    source_annotation <- data.frame(
      gene_symbol = "TP53",
      ensembl_gene_id = "ENSG00000141510",
      description = "source description",
      stringsAsFactors = FALSE,
      row.names = "f1"
    )
    result <- legacy_env$standardize_annotation(
      source_annotation, "f1", "rnaseq",
      "validated_supplementary_table", "GPL_included"
    )$annotation
    identical(
      colnames(result),
      c(
        "feature_row_id", "original_feature_id", "gene_symbol",
        "ensembl_gene_id", "entrez_gene_id", "description",
        "annotation_source"
      )
    ) &&
      !any(grepl("provenance", colnames(result), fixed = TRUE))
  }
)

run_expected_contract_failure(
  "equal-row-count unmatched annotation is accepted positionally",
  function() {
    source_annotation <- data.frame(
      gene_symbol = c("WRONG_FOR_F1", "WRONG_FOR_F2"),
      stringsAsFactors = FALSE,
      row.names = c("unmatched_a", "unmatched_b")
    )
    result <- legacy_env$standardize_annotation(
      source_annotation, c("f1", "f2"), "rnaseq",
      "series_matrix", "GPL_included"
    )$annotation
    identical(result$feature_row_id, c("f1", "f2")) &&
      identical(result$gene_symbol, c("WRONG_FOR_F1", "WRONG_FOR_F2"))
  }
)

run_expected_contract_failure(
  "Microarray max-mean expression and first-row annotation contributors differ",
  function() {
    annotation <- legacy_annotation(
      c("probe_low", "probe_high"), c("GENE1", "GENE1"),
      ensembl = c(NA_character_, NA_character_),
      entrez = c("100", "100"),
      descriptions = c("first probe annotation", "selected probe annotation")
    )
    expression <- rbind(
      probe_low = c(sample_a = 1, sample_b = 1),
      probe_high = c(sample_a = 10, sample_b = 10)
    )
    collapsed <- legacy_env$collapse_expression(
      expression, annotation, "microarray",
      "microarray_processed_log_like", "microarray_probe"
    )
    identical(collapsed$report$source_feature_rows, "probe_high") &&
      identical(collapsed$annotation$original_feature_id, "probe_low") &&
      identical(collapsed$annotation$description, "first probe annotation")
  }
)

run_expected_contract_failure(
  "source symbol-only annotation becomes an old gene key without reference",
  function() {
    annotation <- legacy_annotation(
      "symbol_only", "ONLYSYM",
      ensembl = NA_character_, entrez = NA_character_
    )
    identical(legacy_env$choose_gene_key(annotation), "ONLYSYM")
  }
)

run_expected_contract_failure(
  "legacy gene output identity is a symbol rather than a stable machine key",
  function() {
    annotation <- legacy_annotation(
      "f1", "TP53", "ENSG00000141510", "7157"
    )
    collapsed <- legacy_rnaseq_collapse(annotation)
    source_declares_symbol_identifier <- grepl(
      'identifier_column = "gene_symbol"', release_text, fixed = TRUE
    )
    identical(collapsed$annotation$gene_key, "TP53") &&
      identical(rownames(collapsed$expr), "TP53") &&
      source_declares_symbol_identifier
  }
)

run_expected_contract_failure(
  "Excel-date source symbol is not explicitly flagged by v0.5.1",
  function() {
    source_annotation <- data.frame(
      gene_symbol = "1-Mar",
      ensembl_gene_id = "ENSG90000000006",
      stringsAsFactors = FALSE,
      row.names = "f1"
    )
    result <- legacy_env$standardize_annotation(
      source_annotation, "f1", "rnaseq",
      "validated_supplementary_table", "GPL_included"
    )$annotation
    identical(result$gene_symbol, "1-Mar") &&
      !("excel_date_like" %in% colnames(result)) &&
      !("symbol_status" %in% colnames(result))
  }
)

# ---------------------------------------------------------------------------
# F3. v0.6 direct behavior tests.
#
# These tests exercise only the annotation functions introduced by Phase B2.
# They use the committed synthetic fixtures and temporary writer targets.
# ---------------------------------------------------------------------------

candidate_setup_error <- NULL
candidate_ready <- tryCatch(
  {
    if (!file.exists(CANDIDATE_SCRIPT)) {
      fail("Missing v0.6 candidate script: ", CANDIDATE_SCRIPT)
    }
    candidate_lines <- readLines(CANDIDATE_SCRIPT, warn = FALSE)
    candidate_text <- paste0(paste(candidate_lines, collapse = "\n"), "\n")
    candidate_expressions <- parse(text = candidate_text, keep.source = FALSE)
    candidate_container <- new.env(parent = baseenv())
    top_level_assignments <- Filter(
      function(x) {
        is.call(x) && identical(x[[1L]], as.name("<-"))
      },
      as.list(candidate_expressions)
    )
    invisible(lapply(
      top_level_assignments, eval, envir = candidate_container
    ))
    candidate_main_expressions <-
      as.list(body(candidate_container$main))[-1L]
    extract_literal_manifest_fields <- function(name) {
      hits <- Filter(
        function(x) {
          is.call(x) && identical(x[[1L]], as.name("<-")) &&
            identical(as.character(x[[2L]]), name) &&
            is.call(x[[3L]]) &&
            identical(x[[3L]][[1L]], as.name("data.frame"))
        },
        candidate_main_expressions
      )
      if (length(hits) != 1L) {
        fail("Expected one literal data.frame assignment for ", name, ".")
      }
      arguments <- as.list(hits[[1L]][[3L]])[-1L]
      argument_names <- names(hits[[1L]][[3L]])[-1L]
      field_index <- which(argument_names == "field")
      if (length(field_index) != 1L) {
        fail("Expected one literal field vector for ", name, ".")
      }
      eval(arguments[[field_index]], envir = baseenv())
    }
    candidate_manifest_fields <- c(
      extract_literal_manifest_fields("manifest"),
      extract_literal_manifest_fields("annotation_manifest")
    )
    candidate_env <- new.env(parent = environment(candidate_container$main))
    extract_candidate_local <- function(name) {
      hits <- Filter(
        function(x) {
          is.call(x) && identical(x[[1L]], as.name("<-")) &&
            identical(as.character(x[[2L]]), name)
        },
        candidate_main_expressions
      )
      if (length(hits) != 1L) {
        fail(
          "Expected one direct v0.6 main() definition of ", name,
          "; found ", length(hits)
        )
      }
      eval(hits[[1L]], envir = candidate_env)
    }
    for (name in c(
      "write_tsv", "normalize_name", "find_column", "safe_character",
      "strip_ensembl_version", "is_ensembl_gene", "sha256_file",
      "is_valid_entrez_id", "unique_scalar",
      "annotation_reference_spec", "validate_annotation_snapshot_manifest",
      "build_annotation_reference_index", "load_annotation_snapshot",
      "is_excel_date_like_symbol",
      "classify_feature_id_namespace", "parse_affymetrix_gene_assignment",
      "standardize_annotation", "complete_selected_annotation_provenance",
      "resolve_annotation_fixed_reference",
      "choose_gene_key", "collapse_expression",
      "build_methods_draft",
      "reporting_scalar_text", "reporting_nonnegative_count",
      "format_reporting_count", "human_readable_technology",
      "human_readable_expression_scale", "human_readable_selected_source",
      "build_review_notes", "build_run_summary",
      "build_primary_output_list", "build_detailed_records",
      "scope_and_limitations_report_lines",
      "write_scope_and_limitations_report",
      "build_applicable_limitations",
      "validate_expression_output", "write_feature_expression",
      "write_gene_expression"
    )) {
      extract_candidate_local(name)
    }
    eval(
      top_assignment(candidate_expressions, "build_failure_readme"),
      envir = candidate_env
    )
    eval(
      top_assignment(candidate_expressions, "finalize_failed_run"),
      envir = candidate_env
    )
    candidate_env$MICROARRAY_GENE_COLLAPSE <- "max_mean"
    candidate_env$ANNOTATION_REFERENCE_ID <-
      "ensembl-r110-gene-crosswalk-v1"
    TRUE
  },
  error = function(e) {
    candidate_setup_error <<- conditionMessage(e)
    FALSE
  }
)

require_candidate <- function() {
  if (!isTRUE(candidate_ready)) {
    fail("v0.6 candidate API setup failed: ", candidate_setup_error)
  }
}

v061_reporting_contract_error <- NULL
v061_reporting_contract <- tryCatch(
  {
    formal_lines <- git_output(c(
      "show", paste0("refs/tags/v0.6.1:", V061_FORMAL_SCRIPT)
    ))
    formal_expressions <- parse(
      text = paste(formal_lines, collapse = "\n"),
      keep.source = FALSE
    )
    formal_container <- new.env(parent = baseenv())
    eval(
      top_assignment(formal_expressions, "main"),
      envir = formal_container
    )
    formal_main_expressions <-
      as.list(body(formal_container$main))[-1L]
    formal_local_env <- new.env(parent = environment(formal_container$main))
    methods_hits <- Filter(
      function(x) {
        is.call(x) && identical(x[[1L]], as.name("<-")) &&
          identical(as.character(x[[2L]]), "build_methods_draft")
      },
      formal_main_expressions
    )
    if (length(methods_hits) != 1L) {
      stop("Expected one formal v0.6.1 Methods helper.")
    }
    eval(methods_hits[[1L]], envir = formal_local_env)
    literal_manifest_fields <- function(name) {
      hits <- Filter(
        function(x) {
          is.call(x) && identical(x[[1L]], as.name("<-")) &&
            identical(as.character(x[[2L]]), name) &&
            is.call(x[[3L]]) &&
            identical(x[[3L]][[1L]], as.name("data.frame"))
        },
        formal_main_expressions
      )
      if (length(hits) != 1L) {
        stop("Expected one formal literal manifest assignment: ", name)
      }
      arguments <- as.list(hits[[1L]][[3L]])[-1L]
      argument_names <- names(hits[[1L]][[3L]])[-1L]
      field_index <- which(argument_names == "field")
      if (length(field_index) != 1L) {
        stop("Expected one formal manifest field vector: ", name)
      }
      eval(arguments[[field_index]], envir = baseenv())
    }
    list(
      methods = formal_local_env$build_methods_draft,
      manifest_fields = c(
        literal_manifest_fields("manifest"),
        literal_manifest_fields("annotation_manifest")
      )
    )
  },
  error = function(e) {
    v061_reporting_contract_error <<- conditionMessage(e)
    NULL
  }
)

require_v061_reporting_contract <- function() {
  if (is.null(v061_reporting_contract)) {
    fail(
      "Could not load formal v0.6.1 reporting contract: ",
      v061_reporting_contract_error
    )
  }
}

fixture_expected_spec <- function(manifest) {
  list(
    snapshot_id = manifest_value(manifest, "snapshot_id"),
    schema_version = manifest_value(manifest, "schema_version"),
    archive_host = manifest_value(manifest, "archive_host"),
    ensembl_release = manifest_value(manifest, "ensembl_release"),
    species = manifest_value(manifest, "species"),
    dataset = manifest_value(manifest, "dataset"),
    official_symbol_attribute =
      manifest_value(manifest, "official_symbol_attribute")
  )
}

load_human_fixture_snapshot <- function() {
  candidate_env$load_annotation_snapshot(
    HUMAN_FIXTURE, HUMAN_MANIFEST, fixture_expected_spec(human_manifest)
  )
}

load_mouse_fixture_snapshot <- function() {
  candidate_env$load_annotation_snapshot(
    MOUSE_FIXTURE, MOUSE_MANIFEST, fixture_expected_spec(mouse_manifest)
  )
}

standardize_candidate_source <- function(
    rows, technology = "rnaseq",
    selected_source = "validated_supplementary_table") {
  feature_ids <- rownames(rows)
  candidate_env$standardize_annotation(
    rows, feature_ids, technology, selected_source, "GPL_included"
  )
}

resolve_candidate_source <- function(
    standardized, snapshot, technology = "rnaseq", species = "human") {
  candidate_env$resolve_annotation_fixed_reference(
    standardized$annotation,
    standardized$provenance,
    snapshot,
    technology,
    species
  )
}

run_v060_behavior_test(
  "immutable snapshot loader validates human and mouse fixtures",
  function() {
    require_candidate()
    human <- load_human_fixture_snapshot()
    mouse <- load_mouse_fixture_snapshot()
    expect_identical(human$status, "available", "Human snapshot unavailable.")
    expect_identical(mouse$status, "available", "Mouse snapshot unavailable.")
    expect_identical(nrow(human$data), 14L, "Human snapshot row count changed.")
    expect_identical(nrow(mouse$data), 6L, "Mouse snapshot row count changed.")
    expect_true(
      is.character(human$data$entrezgene_id),
      "Human snapshot Entrez IDs are not character."
    )
    expect_true(
      is.character(mouse$data$entrezgene_id),
      "Mouse snapshot Entrez IDs are not character."
    )
    expect_identical(
      human$index$schema_version,
      "annotation_reference_index_v1",
      "Human keyed reference index is unavailable."
    )
    expect_true(
      all(c(
        "ensembl_gene_id", "entrez_gene_id", "official_gene_symbol"
      ) %in% names(human$index)),
      "Human keyed reference summaries are incomplete."
    )
  }
)

run_v060_behavior_test(
  "snapshot loader rejects hash corruption and reports a missing snapshot",
  function() {
    require_candidate()
    altered <- tempfile("sop_geo_annotation_snapshot_", fileext = ".tsv")
    file.copy(HUMAN_FIXTURE, altered)
    on.exit(unlink(altered, force = TRUE), add = TRUE)
    write("corrupt", file = altered, append = TRUE)
    corrupted <- tryCatch(
      {
        candidate_env$load_annotation_snapshot(
          altered, HUMAN_MANIFEST, fixture_expected_spec(human_manifest)
        )
        NULL
      },
      error = identity
    )
    expect_true(inherits(corrupted, "error"), "Corrupt snapshot was accepted.")
    missing <- candidate_env$load_annotation_snapshot(
      tempfile("missing_snapshot_"),
      tempfile("missing_manifest_"),
      fixture_expected_spec(human_manifest)
    )
    expect_identical(
      missing$status, "missing", "Missing snapshot status is not explicit."
    )
  }
)

run_v060_behavior_test(
  "candidate pins the offline reference and required manifest contract",
  function() {
    require_candidate()
    expect_true(
      grepl("# Version: 0.6.3", candidate_text, fixed = TRUE) &&
        grepl(
          'PIPELINE_VERSION <- "0.6.3"',
          candidate_text, fixed = TRUE
        ) &&
        identical(
          paste(readLines("VERSION", warn = FALSE), collapse = "\n"),
          "0.6.3"
        ) &&
        !file.exists(V063_DEVELOPMENT_SCRIPT) &&
        !file.exists(V062_DEVELOPMENT_SCRIPT) &&
        !file.exists(V062_FORMAL_SCRIPT) &&
        !file.exists("SOP_GEO_001_v0.6.1.R") &&
        !file.exists("SOP_GEO_001_v0.6.1-dev.R") &&
        !file.exists("SOP_GEO_001_v0.6.0.R") &&
        !file.exists("SOP_GEO_expression_pipeline_v0.6.0.R"),
      "Candidate filename target, header and PIPELINE_VERSION do not agree."
    )
    forbidden_live_calls <- c(
      "biomaRt::", "useEnsembl(", "getBM("
    )
    expect_true(
      !any(vapply(
        forbidden_live_calls,
        function(value) grepl(value, candidate_text, fixed = TRUE),
        logical(1)
      )),
      "Candidate contains a live annotation call."
    )
    required_manifest_fields <- c(
      "annotation_schema_version", "annotation_reference_mode",
      "annotation_reference_id", "annotation_reference_release",
      "annotation_reference_species", "annotation_reference_dataset",
      "annotation_reference_host", "annotation_reference_attributes",
      "annotation_reference_snapshot_file",
      "annotation_reference_snapshot_sha256",
      "annotation_reference_snapshot_rows", "annotation_reference_status",
      "annotation_source_symbol_nonempty",
      "annotation_official_symbol_nonempty",
      "annotation_ensembl_nonempty", "annotation_entrez_nonempty",
      "annotation_all_three_nonempty",
      "annotation_excel_date_like_count",
      "annotation_excel_date_resolved_count",
      "annotation_excel_date_unresolved_count",
      "annotation_conflict_count", "annotation_ambiguous_count",
      "annotation_unmapped_count", "gene_key_contract_version",
      "gene_key_namespace_counts", "gene_level_features_eligible",
      "gene_level_features_excluded", "gene_level_exclusion_reasons",
      "gene_level_duplicate_groups", "gene_level_identifier",
      "methods_draft_status", "methods_draft_sentence_count",
      "methods_draft_basis", "methods_draft_readme_section",
      "annotation_field_provenance_file",
      "visualization_output_status", "visualization_input_level",
      "visualization_identifier_column", "visualization_output_file"
    )
    expect_true(
      !anyDuplicated(candidate_manifest_fields),
      "Candidate manifest fields are not unique."
    )
    expect_true(
      all(required_manifest_fields %in% candidate_manifest_fields),
      "Candidate is missing a required annotation manifest field."
    )
    expect_true(
      grepl(
        'ANNOTATION_REFERENCE_RELEASE <- "110"',
        candidate_text, fixed = TRUE
      ),
      "Candidate does not pin Ensembl release 110."
    )
    expect_true(
      grepl(
        "script_identity <- capture_current_script(project_dir)",
        candidate_text, fixed = TRUE
      ),
      "Successful provenance does not retain the actual script filename."
    )
  }
)

expect_methods_context <- function(
    context, expected_source_wording, expected_technology_wording,
    expected_scale_wording, expected_collapse_wording,
    expect_ensembl, expect_gene_level) {
  require_candidate()
  require_v061_reporting_contract()
  first <- do.call(candidate_env$build_methods_draft, context)
  second <- do.call(candidate_env$build_methods_draft, context)
  formal <- do.call(v061_reporting_contract$methods, context)
  expect_identical(
    first, second, "Methods draft is not deterministic for identical inputs."
  )
  expect_identical(
    first, formal,
    "v0.6.2 changed the approved v0.6.1 Methods wording contract."
  )
  expect_true(
    first$sentence_count >= 1L && first$sentence_count <= 3L,
    "Methods draft sentence count is outside 1-3."
  )
  expect_identical(
    first$sentence_count, length(first$sentences),
    "Methods draft sentence count does not match its sentence vector."
  )
  methods_text <- paste(first$readme_lines, collapse = "\n")
  expect_true(
    grepl(context$gse_id, methods_text, fixed = TRUE),
    "Methods draft accession does not match its provenance."
  )
  expect_true(
    grepl(expected_source_wording, methods_text, fixed = TRUE),
    "Methods draft source does not match its provenance."
  )
  expect_true(
    grepl(context$selected_source_name, methods_text, fixed = TRUE),
    "Methods draft selected source name does not match its provenance."
  )
  expect_true(
    grepl(expected_scale_wording, methods_text, fixed = TRUE),
    "Methods draft natural-language scale wording is inaccurate."
  )
  expect_true(
    !grepl(context$expression_scale, methods_text, fixed = TRUE),
    "Methods draft exposes an internal expression-scale enum."
  )
  expect_true(
    grepl(expected_technology_wording, methods_text, fixed = TRUE),
    "Methods draft technology does not match its provenance."
  )
  expect_true(
    grepl(
      paste0("GEOquery version ", context$geoquery_version),
      methods_text, fixed = TRUE
    ),
    "Methods draft GEOquery version does not match its provenance."
  )
  expect_true(
    grepl(
      "map one-to-one to GEO sample metadata",
      methods_text, fixed = TRUE
    ),
    "Methods draft does not record the confirmed sample mapping."
  )
  raw_processing_claims <- c(
    "read alignment", "featureCounts", "normalization",
    "raw-read preprocessing", "raw read preprocessing"
  )
  expect_true(
    !any(vapply(
      raw_processing_claims,
      function(value) grepl(value, methods_text, fixed = TRUE),
      logical(1)
    )),
    "Methods draft invents raw-read processing or normalization."
  )
  if (isTRUE(expect_gene_level)) {
    expect_true(
      grepl("a gene-level matrix was generated", methods_text, fixed = TRUE) &&
        grepl(expected_collapse_wording, methods_text, fixed = TRUE),
      "Methods draft gene-level or collapse wording is inaccurate."
    )
    expect_true(
      !grepl(
        "retained without gene-level aggregation",
        methods_text, fixed = TRUE
      ),
      "Gene-level Methods draft claims feature-level-only output."
    )
  } else {
    expect_true(
      grepl(
        "feature-level matrix was retained without gene-level aggregation",
        methods_text, fixed = TRUE
      ),
      "Feature-level-only Methods draft claims gene-level output."
    )
    expect_true(
      !grepl("a gene-level matrix was generated", methods_text, fixed = TRUE) &&
        !grepl("summed within stable gene identifiers", methods_text, fixed = TRUE) &&
        !grepl("averaged within stable gene identifiers", methods_text, fixed = TRUE) &&
        !grepl("representative probe", methods_text, fixed = TRUE),
      "Feature-level-only Methods draft invents aggregation."
    )
  }
  expect_identical(
    grepl("Ensembl release 110", methods_text, fixed = TRUE),
    isTRUE(expect_ensembl),
    "Methods draft Ensembl release wording does not match actual reference use."
  )
  forbidden <- c(
    "SOP-GEO-001", "SOP_GEO_001_v", "internal laboratory pipeline",
    "private repository", "Git commit", "Git tag", "Git tree", "run ID",
    "staging", "lock", "archive", "checksum", "internal QC gate",
    "contract-test", "package-maintenance", "route 1", "route 2", "route 3"
  )
  methods_text_lower <- tolower(methods_text)
  expect_true(
    !any(vapply(
      forbidden,
      function(value) grepl(tolower(value), methods_text_lower, fixed = TRUE),
      logical(1)
    )),
    "Methods draft exposes forbidden internal content."
  )
  expect_true(
    !any(vapply(
      c(
        paste0("/", "home", "/"),
        paste0("/", "tmp", "/"),
        "[A-Za-z]:[/\\\\]"
      ),
      function(value) grepl(value, methods_text),
      logical(1)
    )),
    "Methods draft exposes an absolute path."
  )
  expect_true(
    grepl(
      "Researcher-editable suggested wording",
      methods_text, fixed = TRUE
    ) &&
      grepl(
        "not an automatically publishable statement",
        methods_text, fixed = TRUE
      ),
    "Methods draft does not identify itself as researcher-editable wording."
  )

  manifest <- data.frame(
    field = c(
      "methods_draft_status", "methods_draft_sentence_count",
      "methods_draft_basis", "methods_draft_readme_section"
    ),
    value = c(
      first$status, as.character(first$sentence_count),
      first$basis, first$readme_section
    ),
    stringsAsFactors = FALSE
  )
  expect_identical(
    manifest_value(manifest, "methods_draft_status"),
    "generated",
    "Methods manifest status is inconsistent with the README section."
  )
  expect_identical(
    manifest_value(manifest, "methods_draft_sentence_count"),
    as.character(length(first$sentences)),
    "Methods manifest sentence count is inconsistent with the README section."
  )
  expect_true(
    grepl(
      paste0(
        "## ",
        manifest_value(manifest, "methods_draft_readme_section")
      ),
      methods_text, fixed = TRUE
    ),
    "Methods manifest README section does not identify the generated section."
  )
  expected_basis <- c(
    "selected_source", "technology", "scale", "sample_mapping"
  )
  if (isTRUE(expect_gene_level)) {
    expected_basis <- c(expected_basis, "annotation", "collapse")
  }
  expect_identical(
    manifest_value(manifest, "methods_draft_basis"),
    paste(expected_basis, collapse = "|"),
    "Methods manifest basis does not match the generated wording."
  )
  invisible(TRUE)
}

run_v060_behavior_test(
  "Methods draft: NCBI raw counts with gene-level sum",
  function() {
    expect_methods_context(
      list(
        gse_id = "GSE900101", technology = "rnaseq",
        selected_source = "ncbi_uniform_counts",
        selected_source_name = "GEOquery::getRNASeqData",
        expression_scale = "rnaseq_raw_counts",
        geoquery_version = "2.72.0", sample_mapping_complete = TRUE,
        annotation_reference_status = "available",
        annotation_reference_release = "110",
        gene_level_generated = TRUE,
        collapse_methods = c(
          "single_feature", "rnaseq_duplicate_gene_sum"
        )
      ),
      "the NCBI uniformly computed RNA-seq count matrix",
      "RNA-seq",
      "values were retained as raw counts",
      "raw counts were summed within stable gene identifiers",
      expect_ensembl = TRUE, expect_gene_level = TRUE
    )
  }
)

run_v060_behavior_test(
  "Methods draft: author raw counts without duplicate aggregation",
  function() {
    expect_methods_context(
      list(
        gse_id = "GSE900102", technology = "rnaseq",
        selected_source = "validated_supplementary_table",
        selected_source_name = "GSE900102_author_counts.tsv.gz",
        expression_scale = "rnaseq_raw_counts",
        geoquery_version = "2.72.0", sample_mapping_complete = TRUE,
        annotation_reference_status = "available",
        annotation_reference_release = "110",
        gene_level_generated = TRUE,
        collapse_methods = "single_feature"
      ),
      "the author-supplied raw gene-count matrix",
      "RNA-seq",
      "values were retained as raw counts",
      "no duplicate-feature aggregation was required",
      expect_ensembl = TRUE, expect_gene_level = TRUE
    )
  }
)

run_v060_behavior_test(
  "Methods draft: microarray Series Matrix with max-mean collapse",
  function() {
    expect_methods_context(
      list(
        gse_id = "GSE900103", technology = "microarray",
        selected_source = "series_matrix",
        selected_source_name = "GPL900103",
        expression_scale = "microarray_processed_log_like",
        geoquery_version = "2.72.0", sample_mapping_complete = TRUE,
        annotation_reference_status = "available",
        annotation_reference_release = "110",
        gene_level_generated = TRUE,
        collapse_methods = c(
          "single_feature", "microarray_max_mean_probe"
        )
      ),
      "the processed GEO Series Matrix",
      "microarray",
      "the deposited values were used on their processed log-like scale",
      paste0(
        "a representative probe was selected for each stable gene identifier ",
        "by highest mean expression"
      ),
      expect_ensembl = TRUE, expect_gene_level = TRUE
    )
  }
)

run_v060_behavior_test(
  "Methods draft: feature-level-only output",
  function() {
    expect_methods_context(
      list(
        gse_id = "GSE900104", technology = "rnaseq",
        selected_source = "series_matrix",
        selected_source_name = "GPL900104",
        expression_scale = "processed_log_like",
        geoquery_version = "2.72.0", sample_mapping_complete = TRUE,
        annotation_reference_status = "missing",
        annotation_reference_release = "110",
        gene_level_generated = FALSE,
        collapse_methods = character()
      ),
      "the processed GEO Series Matrix",
      "RNA-seq",
      "the deposited values were used on their processed log-like scale",
      "",
      expect_ensembl = FALSE, expect_gene_level = FALSE
    )
  }
)

make_reporting_project <- function(gse_id, gene_level, visualization) {
  root <- tempfile("v062_reporting_")
  for (directory in c(
    "01_metadata", "02_annotation", "03_expression",
    "07_reports", "08_logs", "09_manifest"
  )) {
    dir.create(file.path(root, directory), recursive = TRUE)
  }
  required <- c(
    file.path("01_metadata", paste0(gse_id, "_sample_metadata.tsv")),
    file.path("01_metadata", paste0(gse_id, "_sample_mapping.tsv")),
    file.path("02_annotation", paste0(gse_id, "_feature_annotation.tsv")),
    file.path(
      "03_expression", paste0(gse_id, "_expression_as_downloaded.tsv")
    )
  )
  if (isTRUE(gene_level)) {
    required <- c(
      required,
      file.path(
        "03_expression", paste0(gse_id, "_expression_gene_level.tsv")
      ),
      file.path("02_annotation", paste0(gse_id, "_gene_annotation.tsv"))
    )
  }
  visualization_path <- file.path(
    "03_expression", paste0(gse_id, "_visualization.tsv")
  )
  if (isTRUE(visualization)) {
    required <- c(required, visualization_path)
  }
  for (path in required) {
    writeLines("synthetic reporting fixture", file.path(root, path))
  }
  writeLines(
    c(
      "field\tvalue",
      "expression_scale\trnaseq_raw_counts",
      "annotation_unmapped_count\t7"
    ),
    file.path(root, "07_reports", paste0(gse_id, "_data_type_report.tsv"))
  )
  writeLines(
    c("field\tvalue", "run_status\tSUCCESS"),
    file.path(root, "09_manifest", paste0(gse_id, "_run_manifest.tsv"))
  )
  list(
    root = root,
    visualization_path = visualization_path
  )
}

render_reporting_fixture <- function(
    project, gse_id, technology, selected_source, selected_source_name,
    expression_scale, gene_level, collapse_methods,
    excluded = 0L, conflict = 0L, ambiguous = 0L, unmapped = 0L,
    duplicate_groups = 0L, source_fallback = FALSE,
    visualization = FALSE, annotation_status = "available",
    approved_annotation_reference_missing = FALSE) {
  require_candidate()
  review <- candidate_env$build_review_notes(
    technology = technology,
    gene_level_generated = gene_level,
    gene_level_features_excluded = excluded,
    annotation_conflict_count = conflict,
    annotation_ambiguous_count = ambiguous,
    annotation_unmapped_count = unmapped,
    gene_level_duplicate_groups = duplicate_groups,
    collapse_methods = collapse_methods,
    source_fallback_from_incomplete_ncbi = source_fallback,
    approved_annotation_reference_missing =
      approved_annotation_reference_missing
  )
  summary <- candidate_env$build_run_summary(
    pipeline_version = "0.6.2",
    run_id = "synthetic_run",
    technology = technology,
    selected_source = selected_source,
    selected_source_name = selected_source_name,
    expression_scale = expression_scale,
    sample_mapping_complete = TRUE,
    feature_dimensions = c(20L, 3L),
    gene_dimensions = if (isTRUE(gene_level)) c(10L, 3L) else NULL,
    annotation_reference_status = annotation_status,
    annotation_reference_release = "110",
    action_required = review$action_required
  )
  methods_context <- list(
    gse_id = gse_id,
    technology = technology,
    selected_source = selected_source,
    selected_source_name = selected_source_name,
    expression_scale = expression_scale,
    geoquery_version = "2.74.0",
    sample_mapping_complete = TRUE,
    annotation_reference_status = annotation_status,
    annotation_reference_release = "110",
    gene_level_generated = gene_level,
    collapse_methods = collapse_methods
  )
  methods <- do.call(candidate_env$build_methods_draft, methods_context)
  scope_relative <- file.path(
    "07_reports", "SOP_GEO_001_scope_and_limitations.md"
  )
  candidate_env$write_scope_and_limitations_report(
    "0.6.2", file.path(project$root, scope_relative)
  )
  primary <- candidate_env$build_primary_output_list(
    project_dir = project$root,
    gse_id = gse_id,
    gene_level_generated = gene_level,
    visualization_output_status = if (isTRUE(visualization)) {
      "generated"
    } else {
      "not_generated"
    },
    visualization_output_file = project$visualization_path
  )
  details <- candidate_env$build_detailed_records(project$root)
  limitations <- candidate_env$build_applicable_limitations(
    technology = technology,
    selected_source = selected_source,
    expression_scale = expression_scale,
    gene_level_generated = gene_level,
    gene_level_features_excluded = excluded,
    scope_report_relative_path = scope_relative
  )
  readme <- c(
    paste0("# ", gse_id), "",
    summary$readme_lines, "",
    review$readme_lines, "",
    methods$readme_lines, "",
    primary$readme_lines, "",
    details$readme_lines, "",
    limitations$readme_lines
  )
  list(
    readme = readme,
    text = paste(readme, collapse = "\n"),
    summary = summary,
    review = review,
    methods = methods,
    methods_context = methods_context,
    primary = primary,
    details = details,
    limitations = limitations,
    scope_path = file.path(project$root, scope_relative)
  )
}

expect_success_reporting_structure <- function(result, project_root) {
  expected_headings <- c(
    "## Run Summary", "## Review Notes",
    "## Suggested Methods wording", "## Primary Outputs",
    "## Detailed Records", "## Applicable Limitations"
  )
  expect_identical(
    result$readme[grepl("^## ", result$readme)],
    expected_headings,
    "Success README headings or order changed."
  )
  expect_true(
    result$summary$row_count <= 12L,
    "Run Summary exceeds 12 rows."
  )
  expect_true(
    !any(vapply(
      c(
        "rnaseq_raw_counts", "microarray_processed_log_like",
        "not_requested", "not_evaluated", "Ready for downstream analysis"
      ),
      function(value) grepl(value, result$text, fixed = TRUE),
      logical(1)
    )),
    "Success README exposes an internal enum or unsupported readiness claim."
  )
  expect_true(
    !grepl("Affymetrix", result$text, fixed = TRUE) &&
      !grepl("Quantile-linear", result$text, fixed = TRUE) &&
      !grepl("RNA-seq link", result$text, fixed = TRUE),
    "Success README exposes irrelevant technology-specific audit fields."
  )
  expect_true(
    all(vapply(
      result$primary$paths,
      function(path) file.exists(file.path(project_root, path)),
      logical(1)
    )),
    "Primary Outputs contains a nonexistent path."
  )
  expect_identical(
    result$details$locations,
    c("07_reports/", "08_logs/", "09_manifest/"),
    "Detailed Records does not navigate the actual standard directories."
  )
  expect_true(
    file.exists(result$scope_path),
    "The complete scope-and-limitations report was not generated."
  )
  scope_text <- paste(readLines(result$scope_path, warn = FALSE), collapse = "\n")
  expect_true(
    grepl(
      "Generated by pipeline version: 0.6.2",
      scope_text, fixed = TRUE
    ),
    "Scope-and-limitations report omits its pipeline version."
  )
  gse_id <- sub("^# ", "", result$readme[[1L]])
  authoritative <- paste(
    readLines(
      file.path(
        project_root, "07_reports",
        paste0(gse_id, "_data_type_report.tsv")
      ),
      warn = FALSE
    ),
    collapse = "\n"
  )
  expect_true(
    grepl("rnaseq_raw_counts", authoritative, fixed = TRUE) &&
      !grepl("rnaseq_raw_counts", result$text, fixed = TRUE),
    "A detail removed from README is not retained in an authority record."
  )
  invisible(TRUE)
}

run_v060_behavior_test(
  "reporting: NCBI raw counts with duplicate sum",
  function() {
    project <- make_reporting_project("GSE900201", TRUE, TRUE)
    on.exit(unlink(project$root, recursive = TRUE), add = TRUE)
    result <- render_reporting_fixture(
      project, "GSE900201", "rnaseq", "ncbi_uniform_counts",
      "GEOquery::getRNASeqData", "rnaseq_raw_counts", TRUE,
      c("single_feature", "rnaseq_duplicate_gene_sum"),
      excluded = 7L, ambiguous = 2L, unmapped = 5L,
      duplicate_groups = 3L, visualization = TRUE
    )
    expect_success_reporting_structure(result, project$root)
    expect_true(
      grepl(
        "NCBI uniformly computed RNA-seq count matrix",
        result$text, fixed = TRUE
      ) &&
        grepl("Raw counts", result$text, fixed = TRUE),
      "NCBI Run Summary wording is inaccurate."
    )
    expect_true(
      grepl(
        "3 duplicate stable-gene groups were summed",
        result$text, fixed = TRUE
      ),
      "NCBI duplicate-sum Review Note is inaccurate."
    )
    require_v061_reporting_contract()
    expect_identical(
      result$methods,
      do.call(v061_reporting_contract$methods, result$methods_context),
      "NCBI Methods wording changed from v0.6.1."
    )
  }
)

run_v060_behavior_test(
  "reporting: author raw counts without duplicate aggregation",
  function() {
    project <- make_reporting_project("GSE900202", TRUE, FALSE)
    on.exit(unlink(project$root, recursive = TRUE), add = TRUE)
    result <- render_reporting_fixture(
      project, "GSE900202", "rnaseq",
      "validated_supplementary_table", "author_counts.tsv.gz",
      "rnaseq_raw_counts", TRUE, "single_feature",
      excluded = 4L, unmapped = 4L, source_fallback = TRUE
    )
    expect_success_reporting_structure(result, project$root)
    expect_true(
      grepl(
        "Author-supplied raw gene-count matrix (author_counts.tsv.gz)",
        result$text, fixed = TRUE
      ),
      "Author-source Run Summary wording is inaccurate."
    )
    expect_true(
      grepl(
        "did not cover the complete authoritative GEO sample roster",
        result$text, fixed = TRUE
      ),
      "Actual source fallback is missing from Review Notes."
    )
    expect_true(
      !grepl("duplicate stable-gene groups", result$text, fixed = TRUE) &&
        grepl(
          "no duplicate-feature aggregation was required",
          paste(result$methods$sentences, collapse = " "),
          fixed = TRUE
        ),
      "Author no-duplicate wording is inaccurate."
    )
  }
)

run_v060_behavior_test(
  "reporting: microarray Series Matrix with max-mean",
  function() {
    project <- make_reporting_project("GSE900203", TRUE, FALSE)
    on.exit(unlink(project$root, recursive = TRUE), add = TRUE)
    result <- render_reporting_fixture(
      project, "GSE900203", "microarray", "series_matrix",
      "GPL900203", "microarray_processed_log_like", TRUE,
      c("single_feature", "microarray_max_mean_probe"),
      excluded = 9L, ambiguous = 2L, unmapped = 7L,
      duplicate_groups = 5L
    )
    expect_success_reporting_structure(result, project$root)
    expect_true(
      grepl(
        "Processed microarray values on a log-like scale",
        result$text, fixed = TRUE
      ) &&
        grepl(
          "probe with the highest mean expression was selected",
          result$text, fixed = TRUE
        ),
      "Microarray summary or max-mean Review Note is inaccurate."
    )
  }
)

run_v060_behavior_test(
  "reporting: legitimate feature-level-only success has no missing-reference action",
  function() {
    project <- make_reporting_project("GSE900204", FALSE, FALSE)
    on.exit(unlink(project$root, recursive = TRUE), add = TRUE)
    result <- render_reporting_fixture(
      project, "GSE900204", "rnaseq", "series_matrix",
      "GPL900204", "processed_log_like", FALSE, character(),
      annotation_status = "missing",
      approved_annotation_reference_missing = FALSE
    )
    expect_success_reporting_structure(result, project$root)
    expect_true(
      grepl("Gene-level matrix | Not generated", result$text, fixed = TRUE) &&
        grepl(
          "No review notes were generated for this run.",
          result$text, fixed = TRUE
        ) &&
        grepl("| Action required | None |", result$text, fixed = TRUE) &&
        !grepl(
          "Provide the approved annotation reference",
          result$text, fixed = TRUE
        ),
      "Feature-level-only summary or empty Review Notes wording is wrong."
    )
    expect_true(
      !any(grepl("gene_level", result$primary$paths, fixed = TRUE)) &&
        grepl(
          "retained without gene-level aggregation",
          paste(result$methods$sentences, collapse = " "),
          fixed = TRUE
        ),
      "Feature-level-only README claims a gene-level output."
    )
  }
)

run_v060_behavior_test(
  "reporting: missing approved reference explains feature-level-only output",
  function() {
    project <- make_reporting_project("GSE900205", FALSE, TRUE)
    on.exit(unlink(project$root, recursive = TRUE), add = TRUE)
    result <- render_reporting_fixture(
      project, "GSE900205", "rnaseq", "ncbi_uniform_counts",
      "GEOquery::getRNASeqData", "rnaseq_raw_counts", FALSE, character(),
      excluded = 20L, unmapped = 20L, visualization = TRUE,
      annotation_status = "missing",
      approved_annotation_reference_missing = TRUE
    )
    expect_success_reporting_structure(result, project$root)
    expect_identical(
      result$review$note_count, 2L,
      "Missing approved reference did not produce exactly two Review Notes."
    )
    expect_identical(
      result$review$action_required,
      paste0(
        "Provide the approved annotation reference and rerun if a ",
        "standardized gene-level matrix is required."
      ),
      "Missing approved reference action is inaccurate."
    )
    expect_true(
      grepl(
        "The approved fixed annotation reference was not available for this run.",
        result$text, fixed = TRUE
      ) &&
        grepl(
          paste0(
            "A gene-level matrix was therefore not generated; feature-level ",
            "outputs were retained."
          ),
          result$text, fixed = TRUE
        ),
      "Missing approved reference Review Notes are inaccurate."
    )
    expect_true(
      !grepl(
        "annotation conflict|scientific failure|data quality",
        result$text, ignore.case = TRUE
      ),
      "Missing approved reference wording invents a prohibited classification."
    )
  }
)

run_v060_behavior_test(
  "reporting: available reference and generated gene matrix require no action",
  function() {
    project <- make_reporting_project("GSE900206", TRUE, FALSE)
    on.exit(unlink(project$root, recursive = TRUE), add = TRUE)
    result <- render_reporting_fixture(
      project, "GSE900206", "rnaseq", "ncbi_uniform_counts",
      "GEOquery::getRNASeqData", "rnaseq_raw_counts", TRUE,
      "single_feature", annotation_status = "available",
      approved_annotation_reference_missing = FALSE
    )
    expect_success_reporting_structure(result, project$root)
    expect_identical(
      result$review$action_required, "None",
      "Available reference with generated gene output requires action."
    )
    expect_identical(
      result$review$note_count, 0L,
      "Available reference with generated gene output invented Review Notes."
    )
    expect_true(
      grepl("| Action required | None |", result$text, fixed = TRUE) &&
        grepl(
          "No review notes were generated for this run.",
          result$text, fixed = TRUE
        ),
      "Available-reference no-action reporting is inaccurate."
    )
  }
)

run_v060_behavior_test(
  "reporting: success with applicable review notes is deterministic",
  function() {
    args <- list(
      technology = "rnaseq", gene_level_generated = TRUE,
      gene_level_features_excluded = 2L,
      annotation_conflict_count = 0L,
      annotation_ambiguous_count = 1L,
      annotation_unmapped_count = 1L,
      gene_level_duplicate_groups = 0L,
      collapse_methods = "single_feature",
      source_fallback_from_incomplete_ncbi = FALSE
    )
    first <- do.call(candidate_env$build_review_notes, args)
    second <- do.call(candidate_env$build_review_notes, args)
    expect_identical(first, second, "Review Notes are not deterministic.")
    expect_identical(
      first$action_required, "Review notes below",
      "Applicable Review Notes did not set the expected action."
    )
    expect_identical(
      first$note_count, 1L,
      "Review Notes included zero or non-applicable facts."
    )
  }
)

run_v060_behavior_test(
  "reporting: retained review-stop README is human-readable",
  function() {
    root <- tempfile("v062_failure_readme_")
    on.exit(unlink(root, recursive = TRUE), add = TRUE)
    for (directory in c("07_reports", "08_logs", "09_manifest")) {
      dir.create(file.path(root, directory), recursive = TRUE)
    }
    writeLines(
      "synthetic log",
      file.path(root, "08_logs", "GSE900205_run.log")
    )
    writeLines(
      "field\tvalue",
      file.path(root, "09_manifest", "GSE900205_run_manifest.tsv")
    )
    writeLines(
      "record_type\tschema_version\tcheck_id",
      file.path(root, "09_manifest", "GSE900205_qc_summary.tsv")
    )
    writeLines("status: FAILED", file.path(root, "FAILED"))
    first <- candidate_env$build_failure_readme(
      "GSE900205", "0.6.2", "synthetic_failure",
      "Manual scientific review is required.", root
    )
    second <- candidate_env$build_failure_readme(
      "GSE900205", "0.6.2", "synthetic_failure",
      "Manual scientific review is required.", root
    )
    expect_identical(first, second, "Failure README is not deterministic.")
    expect_identical(
      first[grepl("^## ", first)],
      c(
        "## Run Summary", "## What Happened",
        "## Recommended Next Step", "## Detailed Records"
      ),
      "Failure README headings or order changed."
    )
    text <- paste(first, collapse = "\n")
    expect_true(
      grepl("Run status | STOPPED_FOR_REVIEW", text, fixed = TRUE) &&
        grepl("scientific-review boundary", text, fixed = TRUE) &&
        grepl(
          "09_manifest/GSE900205_qc_summary.tsv",
          text, fixed = TRUE
      ),
      "Review-stop README omits status, reason or canonical evidence."
    )
  }
)

run_v060_behavior_test(
  "reporting adopts the canonical machine-record schema without doctor",
  function() {
    require_candidate()
    expect_identical(
      candidate_container$RUN_MANIFEST_COLUMNS,
      c(
        "record_type", "schema_version", "accession", "run_id",
        "run_status", "overall_qc_status", "action_required_code",
        "pipeline_name", "pipeline_version", "script_filename",
        "script_sha256", "run_started_at", "run_completed_at",
        "technology", "expression_scale", "selected_source_type",
        "selected_source_name", "sample_count", "sample_mapping_status",
        "feature_row_count", "gene_row_count",
        "annotation_reference_status", "annotation_reference_id",
        "annotation_reference_release", "gene_level_status",
        "failure_stage", "failure_reason_code", "readme_path",
        "qc_summary_path", "configuration_snapshot_path",
        "artifact_inventory_path", "run_log_path"
      ),
      "v0.6.3 run-manifest columns do not match schema v1."
    )
    expect_true(
      grepl("_qc_summary.tsv", candidate_text, fixed = TRUE) &&
        grepl("_configuration_snapshot.tsv", candidate_text, fixed = TRUE) &&
        grepl("_artifact_inventory.tsv", candidate_text, fixed = TRUE) &&
        !grepl("--doctor", candidate_text, fixed = TRUE),
      "v0.6.3 canonical files or doctor prohibition is incorrect."
    )
  }
)

run_v060_behavior_test(
  "source standardization preserves fields and enforces exact schema",
  function() {
    require_candidate()
    source <- data.frame(
      original_feature_id = c("ENSG00000141510.7", "custom_feature"),
      gene_symbol = c("P53", "CUSTOM"),
      ensembl_gene_id = c("ENSG00000141510.7", NA_character_),
      gene_id = c("ENSG00000141510", "not_entrez"),
      description = c("source TP53 alias", "source custom"),
      stringsAsFactors = FALSE,
      row.names = c("f1", "f2")
    )
    standardized <- standardize_candidate_source(source)
    annotation <- standardized$annotation
    expect_identical(
      colnames(annotation), EXPECTED_FEATURE_ANNOTATION_COLUMNS,
      "Feature annotation columns changed."
    )
    expect_identical(
      annotation$source_gene_symbol, c("P53", "CUSTOM"),
      "Source symbols were not preserved."
    )
    expect_identical(
      annotation$source_ensembl_gene_id,
      c("ENSG00000141510.7", NA_character_),
      "Source Ensembl values were not preserved."
    )
    expect_true(
      all(is.na(annotation$source_entrez_gene_id)),
      "Generic nonnumeric gene_id values entered source Entrez."
    )
    expect_identical(
      colnames(standardized$provenance), EXPECTED_FIELD_PROVENANCE_COLUMNS,
      "Source provenance schema changed."
    )
  }
)

run_v060_behavior_test(
  "equal-length unmatched source annotation stops instead of positional use",
  function() {
    require_candidate()
    source <- data.frame(
      gene_symbol = c("WRONG1", "WRONG2"),
      stringsAsFactors = FALSE,
      row.names = c("unmatched1", "unmatched2")
    )
    error <- tryCatch(
      {
        candidate_env$standardize_annotation(
          source, c("f1", "f2"), "rnaseq",
          "series_matrix", "GPL_included"
        )
        NULL
      },
      error = identity
    )
    expect_true(
      inherits(error, "error"),
      "Equal-length unmatched annotation was accepted positionally."
    )
  }
)

run_v060_behavior_test(
  "human resolver handles stable IDs, aliases and Excel-date flags",
  function() {
    require_candidate()
    snapshot <- load_human_fixture_snapshot()
    source <- data.frame(
      original_feature_id = c(
        "ENSG00000141510", "ENSG00000146648", "ENSG90000000006"
      ),
      gene_symbol = c("TP53", "ERBB", "1-Mar"),
      ensembl_gene_id = c(
        "ENSG00000141510", "ENSG00000146648", "ENSG90000000006"
      ),
      stringsAsFactors = FALSE,
      row.names = c("tp53", "alias", "date")
    )
    resolved <- resolve_candidate_source(
      standardize_candidate_source(source), snapshot
    )
    annotation <- resolved$annotation
    expect_identical(
      annotation$gene_key,
      c(
        "ensembl_gene:ENSG00000141510",
        "ensembl_gene:ENSG00000146648",
        "ensembl_gene:ENSG90000000006"
      ),
      "Human stable keys are incorrect."
    )
    expect_identical(
      annotation$official_gene_symbol, c("TP53", "EGFR", "SYNDATEMAR1"),
      "Human official symbols are incorrect."
    )
    expect_identical(
      annotation$source_gene_symbol, c("TP53", "ERBB", "1-Mar"),
      "Human source symbols changed."
    )
    expect_identical(
      annotation$excel_date_like, c(FALSE, FALSE, TRUE),
      "Excel-date flags are incorrect."
    )
    expect_identical(
      annotation$symbol_status,
      c(
        "source_equals_official",
        "source_differs_from_official",
        "suspected_excel_date"
      ),
      "Human symbol statuses are incorrect."
    )
  }
)

run_v060_behavior_test(
  "resolver excludes ambiguous, multi-Entrez and conflicting evidence",
  function() {
    require_candidate()
    snapshot <- load_human_fixture_snapshot()
    source <- data.frame(
      original_feature_id = c(
        "probe_amb", "ENSG90000000003", "conflict", "multi_source"
      ),
      gene_symbol = c("SYNAMB", "SYNMULTI", "SYNCONFA", NA_character_),
      ensembl_gene_id = c(
        NA_character_, "ENSG90000000003", "ENSG90000000004",
        NA_character_
      ),
      entrez_gene_id = c(
        NA_character_, NA_character_, "900006", "7157;675"
      ),
      stringsAsFactors = FALSE,
      row.names = c(
        "ambiguous_symbol", "multi_entrez", "conflict_pair",
        "multi_source"
      )
    )
    resolution <- resolve_candidate_source(
      standardize_candidate_source(source, "microarray"),
      snapshot,
      "microarray"
    )
    resolved <- resolution$annotation
    expect_identical(
      resolved$mapping_status,
      c("ambiguous", "ambiguous", "conflict", "ambiguous"),
      "Ambiguity/conflict statuses are incorrect."
    )
    expect_true(
      all(is.na(resolved$gene_key)),
      "Ambiguous/conflicting rows received stable keys."
    )
    expect_true(
      all(is.na(resolved$entrez_gene_id)),
      "Ambiguous/conflicting rows received scalar Entrez IDs."
    )
    expect_identical(
      resolved$source_entrez_gene_id[4L], "7157;675",
      "Delimited source Entrez evidence was not preserved."
    )
    expect_true(
      grepl(
        "entrez_gene:675|entrez_gene:7157",
        resolved$annotation_conflict_detail[4L],
        fixed = TRUE
      ),
      "Delimited source candidates are not deterministically audited."
    )
    ambiguous_candidates <- resolution$provenance[
      resolution$provenance$record_id == "ambiguous_symbol" &
        resolution$provenance$resolution_status == "ambiguous",
    ]
    expect_true(
      nrow(ambiguous_candidates) > 1L,
      "Ambiguous reference candidates are absent from field provenance."
    )
  }
)

run_v060_behavior_test(
  "symbol-only Microarray and mouse species rules use fixed reference",
  function() {
    require_candidate()
    human_snapshot <- load_human_fixture_snapshot()
    mouse_snapshot <- load_mouse_fixture_snapshot()
    human_source <- data.frame(
      original_feature_id = c("probe_braf", "probe_alias"),
      gene_symbol = c("BRAF", "ERBB"),
      stringsAsFactors = FALSE,
      row.names = c("probe_braf", "probe_alias")
    )
    human_resolved <- resolve_candidate_source(
      standardize_candidate_source(human_source, "microarray"),
      human_snapshot,
      "microarray"
    )$annotation
    expect_identical(
      human_resolved$mapping_status,
      c("reference_mapped", "unmapped"),
      "Symbol-only Microarray eligibility is incorrect."
    )
    expect_identical(
      human_resolved$gene_key,
      c("ensembl_gene:ENSG00000157764", NA_character_),
      "Symbol-only Microarray keys are incorrect."
    )
    expect_true(
      is.na(human_resolved$annotation_conflict_detail[2L]),
      "Unmapped symbol incorrectly received conflict detail."
    )
    mouse_source <- data.frame(
      original_feature_id = c("probe_gapdh", "ENSG00000141510"),
      gene_symbol = c("Gapdh", "TP53"),
      ensembl_gene_id = c(NA_character_, "ENSG00000141510"),
      stringsAsFactors = FALSE,
      row.names = c("probe_gapdh", "human_id")
    )
    mouse_resolved <- resolve_candidate_source(
      standardize_candidate_source(mouse_source, "microarray"),
      mouse_snapshot,
      "microarray",
      "mouse"
    )$annotation
    expect_identical(
      mouse_resolved$gene_key,
      c("ensembl_gene:ENSMUSG00000057666", NA_character_),
      "Mouse symbol resolution or species guard is incorrect."
    )
    expect_identical(
      mouse_resolved$mapping_status,
      c("reference_mapped", "conflict"),
      "Mouse species mismatch is not a conflict."
    )
  }
)

run_v060_behavior_test(
  "missing snapshot preserves source annotation and suppresses stable keys",
  function() {
    require_candidate()
    source <- data.frame(
      original_feature_id = "ENSG00000141510",
      gene_symbol = "TP53",
      ensembl_gene_id = "ENSG00000141510",
      stringsAsFactors = FALSE,
      row.names = "f1"
    )
    standardized <- standardize_candidate_source(source)
    missing <- list(
      status = "missing",
      data = NULL,
      manifest = NULL,
      spec = fixture_expected_spec(human_manifest)
    )
    resolved <- resolve_candidate_source(standardized, missing)$annotation
    expect_identical(
      resolved$source_gene_symbol, "TP53",
      "Missing snapshot changed source annotation."
    )
    expect_identical(
      resolved$mapping_status, "missing_snapshot",
      "Missing snapshot mapping status is incorrect."
    )
    expect_true(is.na(resolved$gene_key), "Missing snapshot produced a key.")
  }
)

run_v060_behavior_test(
  "unique scalar Entrez fallback creates an Entrez namespaced key",
  function() {
    require_candidate()
    snapshot <- load_mouse_fixture_snapshot()
    fallback_row <- which(
      snapshot$data$fixture_case == "unique_entrez_lookup"
    )
    expect_identical(
      length(fallback_row), 1L,
      "Entrez fallback fixture row is unavailable."
    )
    snapshot$data$ensembl_gene_id[fallback_row] <- NA_character_
    snapshot$index <- candidate_env$build_annotation_reference_index(
      snapshot$data
    )
    source <- data.frame(
      original_feature_id = "custom_entrez_feature",
      entrez_gene_id = "990001",
      stringsAsFactors = FALSE,
      row.names = "entrez_only"
    )
    resolved <- resolve_candidate_source(
      standardize_candidate_source(source),
      snapshot,
      species = "mouse"
    )$annotation
    expect_identical(
      resolved$gene_key, "entrez_gene:990001",
      "Unique Entrez fallback did not create the approved key."
    )
    expect_identical(
      resolved$gene_key_namespace, "entrez_gene",
      "Entrez fallback namespace is incorrect."
    )
  }
)

run_v060_behavior_test(
  "stable-key RNA-seq collapse separates shared symbols and merges aliases",
  function() {
    require_candidate()
    snapshot <- load_human_fixture_snapshot()
    source <- data.frame(
      original_feature_id = c(
        "ENSG90000000006", "ENSG90000000007",
        "ENSG00000146648", "ENSG00000146648"
      ),
      gene_symbol = c("1-Mar", "1-Mar", "EGFR", "ERBB"),
      ensembl_gene_id = c(
        "ENSG90000000006", "ENSG90000000007",
        "ENSG00000146648", "ENSG00000146648"
      ),
      stringsAsFactors = FALSE,
      row.names = c("date_a", "date_b", "alias_a", "alias_b")
    )
    resolved <- resolve_candidate_source(
      standardize_candidate_source(source), snapshot
    )
    expression <- rbind(
      date_a = c(s1 = 1, s2 = 2),
      date_b = c(s1 = 3, s2 = 4),
      alias_a = c(s1 = 5, s2 = 6),
      alias_b = c(s1 = 7, s2 = 8)
    )
    collapsed <- candidate_env$collapse_expression(
      expression, resolved$annotation, "rnaseq", "rnaseq_raw_counts", "gene"
    )
    expect_identical(
      nrow(collapsed$expr), 3L,
      "Stable-key collapse produced the wrong group count."
    )
    expect_true(
      all(c(
        "ensembl_gene:ENSG90000000006",
        "ensembl_gene:ENSG90000000007",
        "ensembl_gene:ENSG00000146648"
      ) %in% rownames(collapsed$expr)),
      "Stable-key collapse lost or merged distinct entities."
    )
    expect_identical(
      unname(
        collapsed$expr["ensembl_gene:ENSG00000146648", ]
      ),
      c(12, 14),
      "Aliases sharing one stable key were not summed."
    )
    expect_identical(
      colnames(collapsed$annotation), EXPECTED_GENE_ANNOTATION_COLUMNS,
      "Gene annotation schema changed."
    )
  }
)

run_v060_behavior_test(
  "Microarray max-mean gene annotation follows the selected contributor",
  function() {
    require_candidate()
    snapshot <- load_human_fixture_snapshot()
    source <- data.frame(
      original_feature_id = c("probe_low", "probe_high"),
      gene_symbol = c("BRAF", "BRAF"),
      description = c("low probe", "high probe"),
      stringsAsFactors = FALSE,
      row.names = c("probe_low", "probe_high")
    )
    resolved <- resolve_candidate_source(
      standardize_candidate_source(source, "microarray"),
      snapshot,
      "microarray"
    )
    expression <- rbind(
      probe_low = c(s1 = 1, s2 = 1),
      probe_high = c(s1 = 10, s2 = 10)
    )
    collapsed <- candidate_env$collapse_expression(
      expression, resolved$annotation, "microarray",
      "microarray_processed_log_like", "microarray_probe",
      field_provenance = resolved$provenance
    )
    expect_identical(
      collapsed$report$selected_feature_row, "probe_high",
      "Max-mean report selected the wrong probe."
    )
    expect_identical(
      collapsed$annotation$description, "high probe",
      "Gene annotation did not follow the selected max-mean probe."
    )
    expect_identical(
      collapsed$contributors$contribution_role,
      c("not_selected_probe", "selected_max_mean_probe"),
      "Max-mean contributor roles are incorrect."
    )
    description_provenance <- collapsed$provenance[
      collapsed$provenance$field_name == "description",
      , drop = FALSE
    ]
    expect_identical(
      description_provenance$field_value, "high probe",
      "Gene description provenance did not follow the selected probe."
    )
    expect_identical(
      description_provenance$source_kind, "author_table",
      "Selected probe description lost source provenance."
    )
    expect_identical(
      description_provenance$transformation,
      "representative_feature_selection",
      "Selected probe provenance lacks representative-selection lineage."
    )
    tied_expression <- rbind(
      probe_low = c(s1 = 5, s2 = 5),
      probe_high = c(s1 = 5, s2 = 5)
    )
    tied <- candidate_env$collapse_expression(
      tied_expression, resolved$annotation, "microarray",
      "microarray_processed_log_like", "microarray_probe"
    )
    expect_identical(
      tied$report$selected_feature_row, "probe_high",
      "Max-mean tie did not use lexical feature_row_id order."
    )
  }
)

run_v060_behavior_test(
  "gene provenance joins multiple contributors without duplication",
  function() {
    require_candidate()
    source <- data.frame(
      original_feature_id = c(
        "ENSG00000141510", "ENSG00000141510",
        "ENSG00000139618", "ENSG00000139618"
      ),
      gene_symbol = c("TP53", "P53", "BRCA2", "BRCC2"),
      ensembl_gene_id = c(
        "ENSG00000141510", "ENSG00000141510",
        "ENSG00000139618", "ENSG00000139618"
      ),
      description = c(
        "TP53 source lineage", "TP53 source lineage",
        "BRCA2 source lineage", "BRCA2 source lineage"
      ),
      stringsAsFactors = FALSE,
      row.names = c("tp53_a", "tp53_b", "brca2_a", "brca2_b")
    )
    resolved <- resolve_candidate_source(
      standardize_candidate_source(source),
      load_human_fixture_snapshot()
    )
    expression <- rbind(
      tp53_a = c(s1 = 1, s2 = 2),
      tp53_b = c(s1 = 3, s2 = 4),
      brca2_a = c(s1 = 5, s2 = 6),
      brca2_b = c(s1 = 7, s2 = 8)
    )
    collapsed <- candidate_env$collapse_expression(
      expression, resolved$annotation, "rnaseq",
      "rnaseq_raw_counts", "gene",
      field_provenance = resolved$provenance
    )
    expect_identical(
      nrow(collapsed$expr), 2L,
      "Four features did not collapse to two stable genes."
    )
    expect_identical(
      colnames(collapsed$contributors),
      c("gene_key", "feature_row_id", "contribution_role"),
      "Contributor-map schema is incorrect."
    )
    expect_identical(
      collapsed$contributors$feature_row_id,
      rownames(expression),
      "Contributor map changed feature order."
    )
    expect_true(
      all(collapsed$contributors$contribution_role == "sum_contributor"),
      "RNA-seq contributors lack sum roles."
    )
    provenance_key <- paste(
      collapsed$provenance$record_id,
      collapsed$provenance$field_name,
      sep = "\035"
    )
    expect_true(
      !anyDuplicated(provenance_key),
      "Gene selected provenance is duplicated by gene and field."
    )
    expected_rows <- sum(vapply(
      collapsed$annotation,
      function(values) {
        values <- as.character(values)
        sum(!is.na(values) & nzchar(values))
      },
      integer(1)
    ))
    expect_identical(
      nrow(collapsed$provenance), expected_rows,
      "Gene provenance inflated beyond one selected row per populated field."
    )
    description_provenance <- collapsed$provenance[
      collapsed$provenance$field_name == "description",
      , drop = FALSE
    ]
    expect_identical(
      sort(description_provenance$field_value),
      sort(c("TP53 source lineage", "BRCA2 source lineage")),
      "Joined description lineage is incorrect."
    )
    expect_true(
      all(description_provenance$source_kind == "author_table"),
      "Joined source description provenance was not retained."
    )
    collapse_text <- paste(
      deparse(candidate_env$collapse_expression), collapse = "\n"
    )
    expect_true(
      !grepl(
        "for (i in seq_len(nrow(gene_ann)))",
        collapse_text, fixed = TRUE
      ) &&
        !grepl(
          "field_provenance$record_id %in% contributor_ids",
          collapse_text, fixed = TRUE
        ),
      "Gene provenance retains a per-gene full-table filter."
    )
  }
)

run_v060_behavior_test(
  "field provenance is exact and records reference-selected values",
  function() {
    require_candidate()
    source <- data.frame(
      original_feature_id = "ENSG00000141510",
      gene_symbol = "P53",
      ensembl_gene_id = "ENSG00000141510",
      stringsAsFactors = FALSE,
      row.names = "f1"
    )
    resolved <- resolve_candidate_source(
      standardize_candidate_source(source), load_human_fixture_snapshot()
    )
    expect_identical(
      colnames(resolved$provenance), EXPECTED_FIELD_PROVENANCE_COLUMNS,
      "Field provenance columns changed."
    )
    official <- resolved$provenance[
      resolved$provenance$record_id == "f1" &
        resolved$provenance$field_name == "official_gene_symbol" &
        resolved$provenance$resolution_status == "selected",
    ]
    expect_identical(nrow(official), 1L, "Official-symbol provenance missing.")
    expect_identical(
      official$source_kind, "reference_snapshot",
      "Official symbol is not reference-provenanced."
    )
    expect_identical(
      official$source_column_or_attribute, "hgnc_symbol",
      "Official symbol attribute provenance is incorrect."
    )
    annotation <- resolved$annotation
    for (field in colnames(annotation)) {
      value <- as.character(annotation[[field]][1L])
      if (is.na(value) || !nzchar(value)) next
      selected_count <- sum(
        resolved$provenance$record_id == "f1" &
          resolved$provenance$field_name == field &
          resolved$provenance$resolution_status == "selected"
      )
      expect_identical(
        selected_count, 1L,
        paste0("Selected provenance count is not one for ", field, ".")
      )
    }
  }
)

run_v060_behavior_test(
  "missing official symbol omits authority and selected authority provenance",
  function() {
    require_candidate()
    snapshot <- load_human_fixture_snapshot()
    row <- which(snapshot$data$fixture_case == "known_tp53")
    expect_identical(length(row), 1L, "TP53 fixture row is unavailable.")
    snapshot$data$official_gene_symbol[row] <- NA_character_
    snapshot$index <- candidate_env$build_annotation_reference_index(
      snapshot$data
    )
    source <- data.frame(
      original_feature_id = "ENSG00000141510",
      ensembl_gene_id = "ENSG00000141510",
      stringsAsFactors = FALSE,
      row.names = "missing_symbol"
    )
    resolved <- resolve_candidate_source(
      standardize_candidate_source(source), snapshot
    )
    expect_true(
      is.na(resolved$annotation$official_gene_symbol),
      "Missing reference official symbol was populated."
    )
    expect_true(
      is.na(resolved$annotation$official_symbol_authority),
      "Authority was retained without an official symbol."
    )
    selected_authority <- resolved$provenance[
      resolved$provenance$record_id == "missing_symbol" &
        resolved$provenance$field_name == "official_symbol_authority" &
        resolved$provenance$resolution_status == "selected",
    ]
    expect_identical(
      nrow(selected_authority), 0L,
      "Selected authority provenance exists without an official symbol."
    )
  }
)

run_v060_behavior_test(
  "present fixed-reference symbols use HGNC and MGI authorities",
  function() {
    require_candidate()
    cases <- list(
      list(
        id = "ENSG00000141510", symbol = "TP53", authority = "HGNC",
        species = "human", snapshot = load_human_fixture_snapshot(),
        attribute = "hgnc_symbol"
      ),
      list(
        id = "ENSMUSG00000059552", symbol = "Trp53", authority = "MGI",
        species = "mouse", snapshot = load_mouse_fixture_snapshot(),
        attribute = "mgi_symbol"
      )
    )
    for (case in cases) {
      source <- data.frame(
        original_feature_id = case$id,
        ensembl_gene_id = case$id,
        stringsAsFactors = FALSE,
        row.names = paste0(case$species, "_official_symbol")
      )
      resolved <- resolve_candidate_source(
        standardize_candidate_source(source),
        case$snapshot,
        species = case$species
      )
      expect_identical(
        resolved$annotation$official_gene_symbol, case$symbol,
        paste0(case$species, " official symbol is incorrect.")
      )
      expect_identical(
        resolved$annotation$official_symbol_authority, case$authority,
        paste0(case$species, " official symbol authority is incorrect.")
      )
      selected_authority <- resolved$provenance[
        resolved$provenance$field_name == "official_symbol_authority" &
          resolved$provenance$resolution_status == "selected",
      ]
      expect_identical(
        nrow(selected_authority), 1L,
        paste0(case$species, " authority provenance count is incorrect.")
      )
      expect_identical(
        selected_authority$field_value, case$authority,
        paste0(case$species, " authority provenance value is incorrect.")
      )
      expect_identical(
        selected_authority$source_column_or_attribute, case$attribute,
        paste0(case$species, " authority provenance attribute is incorrect.")
      )
    }
  }
)

run_v060_behavior_test(
  "resolver uses keyed summaries and vectorized field provenance",
  function() {
    require_candidate()
    resolver_text <- paste(
      deparse(candidate_env$resolve_annotation_fixed_reference),
      collapse = "\n"
    )
    provenance_text <- paste(
      deparse(candidate_env$complete_selected_annotation_provenance),
      collapse = "\n"
    )
    expect_true(
      !grepl("which(reference$", resolver_text, fixed = TRUE) &&
        !grepl(
          "for (i in seq_len(nrow(annotation_df)))",
          resolver_text, fixed = TRUE
        ),
      "Resolver still performs a per-feature full reference scan."
    )
    expect_true(
      !grepl(
        "for (i in seq_len(nrow(annotation)))",
        provenance_text, fixed = TRUE
      ),
      "Field provenance still performs a feature-by-field scan."
    )
    n <- 2000L
    source <- data.frame(
      original_feature_id = rep("ENSG00000141510", n),
      gene_symbol = rep("TP53", n),
      ensembl_gene_id = rep("ENSG00000141510", n),
      stringsAsFactors = FALSE,
      row.names = paste0("indexed_", seq_len(n))
    )
    elapsed <- system.time({
      resolved <- resolve_candidate_source(
        standardize_candidate_source(source),
        load_human_fixture_snapshot()
      )
    })[["elapsed"]]
    expect_identical(
      unique(resolved$annotation$gene_key),
      "ensembl_gene:ENSG00000141510",
      "Indexed resolver changed stable-key output."
    )
    expect_true(
      elapsed < 10,
      paste0("Indexed synthetic resolution exceeded 10 seconds: ", elapsed)
    )
  }
)

run_v060_behavior_test(
  "feature and gene expression writers enforce approved schemas",
  function() {
    require_candidate()
    root <- tempfile("sop_geo_v060_writer_")
    dir.create(root)
    on.exit(unlink(root, recursive = TRUE, force = TRUE), add = TRUE)
    feature_expression <- rbind(
      f1 = c(s1 = 1, s2 = 2),
      f2 = c(s1 = 3, s2 = 4)
    )
    feature_path <- file.path(root, "feature.tsv")
    candidate_env$write_feature_expression(
      feature_expression, feature_path, c("sample_1", "sample_2")
    )
    feature_header <- strsplit(
      readLines(feature_path, n = 1L), "\t", fixed = TRUE
    )[[1L]]
    expect_identical(
      feature_header, c("feature_row_id", "sample_1", "sample_2"),
      "Feature expression schema is incorrect."
    )
    gene_expression <- matrix(
      c(5, 6), nrow = 1L,
      dimnames = list("ensembl_gene:ENSG00000141510", c("s1", "s2"))
    )
    gene_annotation <- data.frame(
      gene_key = "ensembl_gene:ENSG00000141510",
      gene_key_namespace = "ensembl_gene",
      gene_key_value = "ENSG00000141510",
      official_gene_symbol = "TP53",
      gene_symbol = "TP53",
      ensembl_gene_id = "ENSG00000141510",
      entrez_gene_id = "7157",
      description = "tumor protein p53",
      mapping_status = "reference_mapped",
      annotation_reference_id =
        "ensembl-r110-human-gene-crosswalk-fixture-v1",
      n_source_features = 1L,
      stringsAsFactors = FALSE
    )
    gene_path <- file.path(root, "gene.tsv")
    candidate_env$write_gene_expression(
      gene_expression, gene_annotation, gene_path, c("sample_1", "sample_2")
    )
    gene_header <- strsplit(
      readLines(gene_path, n = 1L), "\t", fixed = TRUE
    )[[1L]]
    expect_identical(
      gene_header,
      c(
        "official_gene_symbol", "entrez_gene_id", "ensembl_gene_id",
        "gene_key", "sample_1", "sample_2"
      ),
      "Gene expression schema is incorrect."
    )
  }
)

cat("\nContract baseline summary\n")
cat(
  "fixture_contract_passes=", fixture_contract_passes, "/",
  fixture_tests_run, "\n", sep = ""
)
cat(
  "expected_v0.5.1_contract_failures_detected=",
  expected_v051_failures_detected, "/", expected_failure_tests_run,
  "\n", sep = ""
)
cat(
  "v0.6_behavior_passes=", v060_behavior_passes, "/",
  v060_behavior_tests_run, "\n", sep = ""
)
cat(
  "unexpected_test_failures=", unexpected_test_failures, "\n", sep = ""
)

success <-
  fixture_contract_passes == fixture_tests_run &&
  fixture_tests_run == 19L &&
  expected_v051_failures_detected == expected_failure_tests_run &&
  expected_failure_tests_run == 12L &&
  v060_behavior_passes == v060_behavior_tests_run &&
  v060_behavior_tests_run == 31L &&
  unexpected_test_failures == 0L

if (!success) {
  cat("PHASE_B1_CONTRACT_TESTS_FAILED\n")
  quit(save = "no", status = 1L, runLast = FALSE)
}

cat("PHASE_B1_CONTRACT_TESTS_PASS\n")
