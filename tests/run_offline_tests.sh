#!/usr/bin/env bash

# Phase 1A offline regression checks for the frozen v0.4.15 baseline.
# This runner parses the frozen R file but never sources or executes it.

set -uo pipefail

readonly FROZEN_FILE="SOP_GEO_expression_pipeline_v0.4.15.R"
readonly EXPECTED_LINES="5525"
readonly EXPECTED_SHA256="4471ff14c0621ad9e26f5c2f5e2ae50f10b812d06838d664f6acba1a6cd2fd0d"
readonly EXPECTED_COMMIT="d83e1891ecf536838e4a5d07f584ecf64921272f"
readonly EXPECTED_TAG_OBJECT="2674257769a5cc001e79a5bef6b3f0b4d3525a6c"
readonly EXPECTED_FROZEN_BLOB="d30cfe0d6aecf02a7d06a6d02f3bff07ba5de4bb"
readonly VERSION_TAG="v0.4.15"
readonly MANIFEST="validation/v0.4.15.sha256"
readonly MAX_BINARY_BYTES="1048576"

failures=0
tests_run=0

error() {
  printf '  ERROR: %s\n' "$*" >&2
}

run_test() {
  local description=$1
  local test_function=$2

  tests_run=$((tests_run + 1))
  printf '[TEST] %s\n' "$description"
  if "$test_function"; then
    printf '[PASS] %s\n' "$description"
  else
    printf '[FAIL] %s\n' "$description" >&2
    failures=$((failures + 1))
  fi
}

repository_files() {
  git ls-files --cached --others --exclude-standard -z
}

tracked_files() {
  git ls-files -z
}

is_text_file() {
  local path=$1

  [[ ! -s $path ]] || LC_ALL=C grep -Iq . -- "$path"
}

is_index_blob_text() {
  local blob_size=$2
  local inspect_program
  local path=$1

  if (( blob_size == 0 )); then
    return 0
  fi

  inspect_program='inspect_blob <- function(expected) { input <- file("stdin", open = "rb"); on.exit(close(input)); block_size <- 65536L; total_read <- 0; found_nul <- FALSE; repeat { block <- tryCatch(readBin(input, what = "raw", n = block_size), error = function(e) e); if (inherits(block, "error")) { message("could not read index blob: ", conditionMessage(block)); return(2L) }; bytes_read <- length(block); if (bytes_read == 0L) break; total_read <- total_read + bytes_read; if (any(block == as.raw(0L))) found_nul <- TRUE }; if (total_read != expected) { message("index blob size mismatch: read ", total_read, " bytes; expected ", expected); return(2L) }; if (found_nul) 1L else 0L }; args <- commandArgs(trailingOnly = TRUE); quit(status = inspect_blob(as.double(args[[1L]])))'
  git cat-file blob ":$path" | Rscript --vanilla -e "$inspect_program" "$blob_size"
}

test_prerequisites() {
  local missing=0
  local command_name

  for command_name in git sha256sum wc find grep Rscript; do
    if ! command -v "$command_name" >/dev/null 2>&1; then
      error "required command is unavailable: $command_name"
      missing=1
    fi
  done

  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    error "the test runner is not inside a Git work tree"
    missing=1
  fi

  return "$missing"
}

test_frozen_identity() {
  local actual_lines
  local actual_sha256
  local status=0

  if [[ ! -f $FROZEN_FILE ]]; then
    error "missing frozen baseline at repository root: $FROZEN_FILE"
    return 1
  fi

  if [[ $(git ls-files -- "$FROZEN_FILE") != "$FROZEN_FILE" ]]; then
    error "frozen baseline is not tracked at its approved path: $FROZEN_FILE"
    status=1
  fi

  actual_lines=$(wc -l < "$FROZEN_FILE") || {
    error "could not count lines in $FROZEN_FILE"
    return 1
  }
  if [[ $actual_lines != "$EXPECTED_LINES" ]]; then
    error "$FROZEN_FILE has $actual_lines lines; expected $EXPECTED_LINES"
    status=1
  fi

  actual_sha256=$(sha256sum -- "$FROZEN_FILE") || {
    error "could not calculate SHA-256 for $FROZEN_FILE"
    return 1
  }
  actual_sha256=${actual_sha256%% *}
  if [[ $actual_sha256 != "$EXPECTED_SHA256" ]]; then
    error "$FROZEN_FILE SHA-256 is $actual_sha256; expected $EXPECTED_SHA256"
    status=1
  fi

  return "$status"
}

test_checksum_manifest() {
  local expected_line="$EXPECTED_SHA256  $FROZEN_FILE"
  local manifest_line
  local manifest_lines
  local status=0

  if [[ ! -f $MANIFEST ]]; then
    error "missing checksum manifest: $MANIFEST"
    return 1
  fi

  manifest_lines=$(wc -l < "$MANIFEST") || {
    error "could not count lines in $MANIFEST"
    return 1
  }
  if [[ $manifest_lines != 1 ]]; then
    error "$MANIFEST must contain exactly one line; found $manifest_lines"
    status=1
  fi

  IFS= read -r manifest_line < "$MANIFEST" || true
  if [[ $manifest_line != "$expected_line" ]]; then
    error "$MANIFEST does not contain the approved hash and filename"
    status=1
  fi

  if ! sha256sum --check --strict -- "$MANIFEST" >/dev/null; then
    error "sha256sum verification failed for $MANIFEST"
    status=1
  fi

  return "$status"
}

test_frozen_uniqueness() {
  local path
  local path_sha256
  local -a named_copies=()
  local -a content_copies=()

  while IFS= read -r -d '' path; do
    named_copies+=("${path#./}")
  done < <(
    find . \
      -path './.git' -prune -o \
      -path './.agents' -prune -o \
      -path './.codex' -prune -o \
      -type f -name "$FROZEN_FILE" -print0
  )

  if (( ${#named_copies[@]} != 1 )) || [[ ${named_copies[0]:-} != "$FROZEN_FILE" ]]; then
    error "expected exactly one working-tree file named $FROZEN_FILE at the repository root"
    if (( ${#named_copies[@]} > 0 )); then
      printf '  Found: %s\n' "${named_copies[@]}" >&2
    fi
    return 1
  fi

  while IFS= read -r -d '' path; do
    [[ -f $path ]] || continue
    path_sha256=$(sha256sum -- "$path") || {
      error "could not calculate SHA-256 for tracked file: $path"
      return 1
    }
    path_sha256=${path_sha256%% *}
    if [[ $path_sha256 == "$EXPECTED_SHA256" ]]; then
      content_copies+=("$path")
    fi
  done < <(repository_files)

  if (( ${#content_copies[@]} != 1 )) || [[ ${content_copies[0]:-} != "$FROZEN_FILE" ]]; then
    error "approved frozen content must occur exactly once among repository files"
    if (( ${#content_copies[@]} > 0 )); then
      printf '  Found: %s\n' "${content_copies[@]}" >&2
    fi
    return 1
  fi

  return 0
}

test_base_r_parse() {
  local parse_program

  parse_program='args <- commandArgs(trailingOnly = TRUE); tryCatch({parse(file = args[[1L]], keep.source = FALSE); cat("  Parsed with base R parse(): ", args[[1L]], "\n", sep = "")}, error = function(e) {message("  ERROR: base R parse() failed: ", conditionMessage(e)); quit(status = 1L)})'

  if ! Rscript --vanilla -e "$parse_program" "$FROZEN_FILE"; then
    error "syntax parsing failed; the frozen script was not sourced or executed"
    return 1
  fi

  return 0
}

test_release_provenance() {
  local actual_lines
  local actual_sha256
  local commit_type
  local frozen_blob
  local head_blob
  local index_blob
  local tag_commit
  local tag_object
  local tag_payload
  local tag_type
  local status=0

  if ! git show-ref --verify --quiet "refs/tags/$VERSION_TAG"; then
    error "tag refs/tags/$VERSION_TAG is missing"
    return 1
  fi

  tag_object=$(git rev-parse "refs/tags/$VERSION_TAG") || return 1
  tag_type=$(git cat-file -t "$tag_object") || return 1
  tag_commit=$(git rev-parse "refs/tags/$VERSION_TAG^{commit}") || return 1
  tag_payload=$(git cat-file -p "$tag_object") || return 1

  if [[ $tag_object != "$EXPECTED_TAG_OBJECT" ]]; then
    error "$VERSION_TAG object is $tag_object; expected $EXPECTED_TAG_OBJECT"
    status=1
  fi
  if [[ $tag_type != tag ]]; then
    error "$VERSION_TAG is a lightweight tag; an annotated tag is required"
    status=1
  fi
  if [[ $tag_commit != "$EXPECTED_COMMIT" ]]; then
    error "$VERSION_TAG resolves to $tag_commit; expected frozen commit $EXPECTED_COMMIT"
    status=1
  fi
  if [[ $(grep -c "^object $EXPECTED_COMMIT$" <<< "$tag_payload") != 1 ]]; then
    error "$VERSION_TAG payload does not declare the frozen commit object"
    status=1
  fi
  if [[ $(grep -c '^type commit$' <<< "$tag_payload") != 1 ]]; then
    error "$VERSION_TAG payload does not declare type commit"
    status=1
  fi
  if [[ $(grep -c "^tag $VERSION_TAG$" <<< "$tag_payload") != 1 ]]; then
    error "$VERSION_TAG payload does not declare tag $VERSION_TAG"
    status=1
  fi

  commit_type=$(git cat-file -t "$EXPECTED_COMMIT") || {
    error "frozen commit object is unavailable: $EXPECTED_COMMIT"
    return 1
  }
  if [[ $commit_type != commit ]] || ! git cat-file -e "$EXPECTED_COMMIT^{commit}"; then
    error "frozen commit is not a valid commit object: $EXPECTED_COMMIT"
    status=1
  fi

  frozen_blob=$(git rev-parse "$EXPECTED_COMMIT:$FROZEN_FILE") || return 1
  head_blob=$(git rev-parse "HEAD:$FROZEN_FILE") || return 1
  index_blob=$(git rev-parse ":$FROZEN_FILE") || return 1
  if [[ $frozen_blob != "$EXPECTED_FROZEN_BLOB" ]]; then
    error "frozen commit blob is $frozen_blob; expected $EXPECTED_FROZEN_BLOB"
    status=1
  fi
  if [[ $head_blob != "$frozen_blob" ]]; then
    error "HEAD blob $head_blob differs from frozen commit blob $frozen_blob"
    status=1
  fi
  if [[ $index_blob != "$frozen_blob" ]]; then
    error "index blob $index_blob differs from frozen commit blob $frozen_blob"
    status=1
  fi

  actual_lines=$(wc -l < "$FROZEN_FILE") || return 1
  if [[ $actual_lines != "$EXPECTED_LINES" ]]; then
    error "$FROZEN_FILE has $actual_lines lines; expected $EXPECTED_LINES"
    status=1
  fi
  actual_sha256=$(sha256sum -- "$FROZEN_FILE") || return 1
  actual_sha256=${actual_sha256%% *}
  if [[ $actual_sha256 != "$EXPECTED_SHA256" ]]; then
    error "$FROZEN_FILE SHA-256 is $actual_sha256; expected $EXPECTED_SHA256"
    status=1
  fi

  if ! git merge-base --is-ancestor "$EXPECTED_COMMIT" HEAD; then
    error "frozen commit $EXPECTED_COMMIT is not an ancestor of HEAD"
    status=1
  fi

  return "$status"
}

test_lf_policy() {
  local attributes
  local path
  local status=0

  while IFS= read -r -d '' path; do
    [[ -f $path ]] || continue
    if ! is_text_file "$path"; then
      continue
    fi

    if LC_ALL=C grep -q $'\r' -- "$path"; then
      error "text file contains a CR byte instead of LF-only line endings: $path"
      status=1
    fi

    # A .gitattributes file defines policy for paths below it, not for itself.
    # Its bytes are still checked above, while its own attribute coverage is
    # necessarily supplied (if at all) by a parent policy file.
    if [[ ${path##*/} == .gitattributes ]]; then
      continue
    fi

    attributes=$(git check-attr text eol -- "$path") || {
      error "could not inspect Git attributes for text file: $path"
      status=1
      continue
    }
    if ! grep -Eq ': text: (set|auto)$' <<< "$attributes"; then
      error "text file is not covered by a Git text policy: $path"
      status=1
    fi
    if ! grep -Eq ': eol: lf$' <<< "$attributes"; then
      error "text file is not covered by eol=lf: $path"
      status=1
    fi
  done < <(repository_files)

  return "$status"
}

test_tracked_repository_hygiene() {
  local basename
  local blob_size
  local credential_pattern
  local grep_status
  local index_blob_status
  local local_path_pattern
  local lower_path
  local matches
  local path
  local status=0
  local token_pattern

  while IFS= read -r -d '' path; do
    lower_path=${path,,}
    basename=${lower_path##*/}

    case "/$lower_path/" in
      */lab_project/*|*/geo_results/*|*/data/*|*/raw_data/*|*/downloads/*|*/results/*|*/result/*|*/output/*|*/outputs/*|*/cache/*|*/tmp/*|*/temp/*)
        error "tracked path is inside a prohibited data or result directory: $path"
        status=1
        ;;
    esac

    case "$basename" in
      .env|.env.*|.netrc|credentials|credentials.*|secrets|secrets.*|id_rsa|id_dsa|id_ecdsa|id_ed25519|*.pem|*.key|*.p12|*.pfx)
        error "tracked path looks like a credential or private-key file: $path"
        status=1
        ;;
    esac

    case "$lower_path" in
      *.fastq|*.fq|*.bam|*.cram|*.sam|*.sra|*.cel|*.idat|*.h5|*.hdf5|*.h5ad|*.loom|*.rds|*.rda|*.mtx|*.soft|*.tar|*.tgz|*.tar.gz|*.zip|*.gz|*.bz2|*.xz|*.7z|*.rar)
        error "tracked path has a prohibited GEO/raw-data/archive extension: $path"
        status=1
        ;;
    esac

    if [[ $lower_path =~ (gse|gsm|gpl)[0-9]+.*\.(csv|tsv|txt)$ ]]; then
      error "tracked path looks like a real GEO accession data export: $path"
      status=1
    fi
    if [[ $lower_path != tests/fixtures/* && $lower_path =~ (expression|series_matrix|count_matrix|normalized_data).*(\.csv|\.tsv|\.txt|\.mtx)$ ]]; then
      error "tracked path looks like a non-fixture expression/result matrix: $path"
      status=1
    fi

    blob_size=$(git cat-file -s ":$path") || {
      error "could not inspect tracked blob size: $path"
      status=1
      continue
    }
    if (( blob_size > MAX_BINARY_BYTES )); then
      if is_index_blob_text "$path" "$blob_size"; then
        :
      else
        index_blob_status=$?
        if (( index_blob_status == 1 )); then
          error "tracked binary exceeds $MAX_BINARY_BYTES bytes: $path ($blob_size bytes)"
          status=1
        else
          error "could not inspect tracked blob content: $path"
          status=1
        fi
      fi
    fi
  done < <(tracked_files)

  credential_pattern='BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY|AK''IA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9_]{20,}'
  if matches=$(git grep --cached -n -I -E "$credential_pattern" -- .); then
    error "tracked text contains a credential-like signature"
    printf '  %s\n' "$matches" >&2
    status=1
  else
    grep_status=$?
    if (( grep_status > 1 )); then
      error "credential-signature scan failed with status $grep_status"
      status=1
    fi
  fi

  local_path_pattern='/''home/[^/[:space:]]+/|/''Users/[^/[:space:]]+/|[A-Za-z]:[\\/](Users|Documents and Settings)[\\/]'
  if matches=$(git grep --cached -n -I -E "$local_path_pattern" -- .); then
    error "tracked text contains an unexpected machine-local absolute path"
    printf '  %s\n' "$matches" >&2
    status=1
  else
    grep_status=$?
    if (( grep_status > 1 )); then
      error "machine-local path scan failed with status $grep_status"
      status=1
    fi
  fi

  token_pattern='(password|passwd|api[_-]?key|access[_-]?token)[[:space:]]*=[[:space:]]*[^[:space:]"'"'"'<>]{8,}'
  if matches=$(git grep --cached -n -I -i -E "$token_pattern" -- .); then
    error "tracked text contains a credential assignment"
    printf '  %s\n' "$matches" >&2
    status=1
  else
    grep_status=$?
    if (( grep_status > 1 )); then
      error "credential-assignment scan failed with status $grep_status"
      status=1
    fi
  fi

  return "$status"
}

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || {
  error "could not resolve the test runner directory"
  exit 1
}
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel 2>/dev/null) || {
  error "could not resolve the repository root"
  exit 1
}
cd "$repo_root" || {
  error "could not enter repository root: $repo_root"
  exit 1
}

printf 'SOP-GEO-001 Phase 1A offline tests\n'
printf 'Repository: %s\n\n' "$repo_root"

run_test "required local tools are available" test_prerequisites
if (( failures > 0 )); then
  printf '\nOffline test prerequisites failed; remaining tests were not run.\n' >&2
  exit 1
fi

run_test "frozen filename, line count, and SHA-256" test_frozen_identity
run_test "validation/v0.4.15.sha256 manifest" test_checksum_manifest
run_test "frozen filename and approved content are unique" test_frozen_uniqueness
run_test "base R parse() syntax check without source or execution" test_base_r_parse
run_test "annotated v0.4.15 tag object and frozen commit provenance remain pinned" test_release_provenance
run_test "repository text files use the LF Git-attribute policy" test_lf_policy
run_test "tracked repository excludes data, results, credentials, large binaries, and local paths" test_tracked_repository_hygiene

printf '\nTests run: %d; failures: %d\n' "$tests_run" "$failures"
if (( failures > 0 )); then
  exit 1
fi

printf 'All Phase 1A offline tests passed.\n'
