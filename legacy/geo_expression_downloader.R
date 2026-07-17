#############################################################################
##  wzhoulab  --  GEO Expression Downloader & Integrator
##  ====================================================================
##
##  WHAT THIS SCRIPT DOES (big picture)
##  --------------------------------------------------------------------
##  GEO (Gene Expression Omnibus) is NCBI's public archive for expression
##  data. A study is stored as a "Series" with accession GSE#####.
##  Each Series bundles:
##    - a data matrix  (genes/probes in rows, samples in columns)
##    - sample metadata (patient info, treatment, etc.)
##    - a platform table (GPL#####) that maps each probe to a gene.
##
##  This script:
##    1. Downloads a GSE series from GEO (via the GEOquery package).
##    2. Reads the expression matrix + platform annotation.
##    3. Maps every probe to an official Gene Symbol AND an Ensembl ID
##       (using the GPL table; anything missing is filled from Ensembl
##       biomaRt, the live Ensembl database).
##    4. Collapses multiple probes targeting the same gene into one row.
##    5. Writes three CSV files you can open in Excel.
##
##  It works for both microarray (Illumina/Affy/Agilent) and RNA-seq
##  series that GEO stores as a series-matrix.
##
##  HOW TO USE
##    1. Edit the CONFIG block below (at minimum set `gse_id`).
##    2. In R / RStudio:    source("geo_expression_downloader.R")
##       Or from terminal:  Rscript geo_expression_downloader.R
##    3. Output files are written to `output_dir`:
##         <gse_id>_expression_raw.csv      gene x sample, RAW un-logged values
##                                          (ONLY when the GEO data are on a
##                                           linear / count scale -- see below)
##         <gse_id>_expression_log2.csv     gene x sample, log2-transformed
##                                          (always produced; this is the
##                                           analysis-ready file)
##         <gse_id>_sample_metadata.csv     sample information
##         <gse_id>_probe_annotation.csv    probe -> symbol/Ensembl mapping
##
##    After the CSVs are written, raw downloads (series-matrix .gz, GPL
##    .soft.gz) and intermediate files are removed automatically unless
##    `clean_up` is set to FALSE.
##
##    OUTPUT STRATEGY -- how many expression CSVs you get:
##    * If the GEO data are already log2-transformed (e.g. most microarray
##      datasets normalized with RMA):  ONLY _expression_log2.csv is written.
##      Re-applying log2 to already-logged data is meaningless, and writing
##      an identical "raw" file would be confusing.
##    * If the GEO data are on a linear scale (RNA-seq counts, CPM, TPM,
##      FPKM, or raw microarray intensities):  BOTH _expression_raw.csv and
##      _expression_log2.csv are written. The raw file preserves the original
##      scale (needed by DESeq2/edgeR for RNA-seq counts); the log2 file is
##      ready for limma, clustering, heatmaps, etc.
##    * You can tell which case happened by counting the expression CSVs:
##      one file = data were already log-scaled; two files = data were
##      un-logged and log2(x+1) was applied.
##    * When both files exist, they share identical rows (same genes,
##      symbols, Ensembl IDs and row order) -- only the numeric values differ.
##
##  NOTES
##    - First run auto-installs missing packages (GEOquery, biomaRt, limma)
##      via BiocManager. An internet connection is required.
##    - This script uses GEO's PROCESSED series-matrix (normalized by the
##      submitter). Truly raw supplementary files (IDAT / FASTQ / non-
##      normalized txt) have dataset-specific layouts and are not parsed
##      here; download them manually from the GEO accession page if needed.
##    - GSE37991 (the default) is an Illumina microarray (GPL6883), not
##      RNA-seq. The same script also works for RNA-seq GEO series.
#############################################################################


## ====================================================================
## SECTION 0  --  CONFIG  (the only part you normally need to edit)
## ====================================================================
## These four variables control the whole script. Change `gse_id` to
## reuse the script for any other GEO RNA-seq or microarray dataset.
## The `if (!exists(...))` guard lets you pre-set any of these before
## calling source() -- e.g. for batch processing multiple datasets.

if (!exists("gse_id"))         gse_id         <- "GSE31056"   # GEO Series accession, e.g. "GSE152975"
if (!exists("output_dir"))     output_dir     <- "geo_results" # output folder (created if missing)
if (!exists("collapse_by"))    collapse_by    <- "max_mean"    # how to merge multiple probes per gene:
                                #   "max_mean" = keep the probe with highest
                                #                 average expression
                                #   "average"  = average all probes of a gene
                                #   "none"     = keep every probe as its own row
if (!exists("log2_transform")) log2_transform <- TRUE          # when TRUE and the GEO data are on a linear
                                # scale (RNA-seq counts, raw intensities, CPM,
                                # TPM, FPKM), produce a log2(x+1) version in
                                # addition to the raw CSV.  If the data are
                                # already log2-transformed, the log2 CSV is
                                # written alone (no redundant raw file).
if (!exists("clean_up"))       clean_up       <- TRUE          # after all CSVs are written, delete the raw
                                # downloaded files (series-matrix .gz, GPL
                                # .soft.gz) and any leftover intermediate
                                # files, keeping only the final CSVs. Set to
                                # FALSE if you want to keep the raw downloads.


## ====================================================================
## SECTION 1  --  GLOBAL R OPTIONS & PACKAGE INSTALLATION
## ====================================================================
## R packages are not installed by default. This section makes sure the
## three packages we need are present, installing them on the fly if not.
##
##   GEOquery  -- talks to GEO and parses series-matrix files
##   biomaRt   -- queries the live Ensembl database for gene IDs
##   limma     -- (dependency) used for ExpressionSet object handling
##
## Bioconductor (Bio3.18+) packages are installed via BiocManager, not
## install.packages. The helper below handles both routes.

options(repos = c(CRAN = "https://cloud.r-project.org"))  # CRAN mirror
options(timeout = 1200)     # allow long downloads (GEO files can be big)
options(stringsAsFactors = FALSE)  # read text as text, not as factors

## --- helper: install a package only if it is not already installed ---
install_if_missing <- function(pkg, bioc = FALSE) {
  if (!requireNamespace(pkg, quietly = TRUE)) {   # not installed?
    message(">> Installing package: ", pkg)
    if (bioc) {
      ## Bioconductor packages need BiocManager first
      if (!requireNamespace("BiocManager", quietly = TRUE))
        install.packages("BiocManager")
      BiocManager::install(pkg, update = FALSE, ask = FALSE)
    } else {
      install.packages(pkg)
    }
  }
}

install_if_missing("GEOquery", bioc = TRUE)
install_if_missing("biomaRt",  bioc = TRUE)
install_if_missing("limma",    bioc = TRUE)

## Load the packages quietly (suppress the verbose startup banners)
suppressPackageStartupMessages({
  library(GEOquery)
  library(biomaRt)
})

## Create the output folder if it does not yet exist
dir.create(output_dir, showWarnings = FALSE, recursive = TRUE)


## ====================================================================
## SECTION 2  --  HELPER FUNCTIONS
## ====================================================================
## These small functions are used later. Defining them up front keeps the
## main workflow readable. Each is explained with a comment block.

## --------------------------------------------------------------------
## find_col()  --  find a column name that matches, ignoring
##                capitalisation and punctuation ("_", "-", spaces, dots)
## --------------------------------------------------------------------
## Different GEO platforms name their gene-symbol column differently:
## "Gene Symbol", "GeneSymbol", "GENE_SYMBOL", "Symbol", etc.
## This function lets us give a list of candidate names and find the
## real column even if the punctuation differs.
##
## Example: find_col(c("Gene Symbol","Symbol"), fdata)
##   -> returns "Symbol" if that column exists (case-insensitive match)
find_col <- function(candidates, df) {
  norm <- function(x) tolower(gsub("[_ .-]", "", x))   # e.g. "Gene_Symbol" -> "genesymbol"
  cn   <- norm(colnames(df))
  for (cc in candidates) {
    m <- match(norm(cc), cn)
    if (!is.na(m)) return(colnames(df)[m])
  }
  NA_character_   # no match found
}

## --------------------------------------------------------------------
## clean_symbol()  --  tidy up a vector of gene-symbol strings
## --------------------------------------------------------------------
## GEO annotation fields sometimes contain "EEF1A1 // EEF1A1P5" or
## "TP53;p53". We keep only the first symbol and turn placeholders
## like "---" or "" into R's NA (missing value).
clean_symbol <- function(x) {
  x <- as.character(x)
  x <- sub("//.*$", "", x)          # strip everything after " // "
  x <- sub(";.*$", "", x)           # strip everything after ";"
  x <- trimws(x)                    # remove leading/trailing spaces
  x[x %in% c("", "---", "NA", "N/A", "null")] <- NA
  x
}

## --------------------------------------------------------------------
## is_ensembl_id()  --  detect Ensembl gene IDs by their pattern
## --------------------------------------------------------------------
## Ensembl IDs look like: ENSG00000139618 (human), ENSMUSG0000001 (mouse).
## The regex ^ENS + up-to-4 letters + G + 6+ digits matches these.
is_ensembl_id <- function(x) grepl("^ENS[A-Z]{0,4}G[0-9]{6,}", x)

## --------------------------------------------------------------------
## parse_gene_assignment()  --  extract symbol + Entrez from the
##   Affymetrix "gene_assignment" field
## --------------------------------------------------------------------
## Affymetrix exon/gene arrays (e.g. HuEx-1_0-st, HuGene-1_0-st)
## store annotation in a complex "gene_assignment" column formatted as:
##
##   NM_001130045 // TTLL10 // description // 1p36.33 // 254173
##   /// NM_153254 // TTLL10 // description // 1p36.33 // 254173
##   /// ...
##
## Fields within each assignment are separated by " // " and multiple
## assignments by " /// ". We extract the gene symbol (field 2) and
## Entrez Gene ID (field 5) from the FIRST assignment only.
##
## Input:  a character vector (the gene_assignment column)
## Output: a data.frame with two columns: $symbol, $entrez
parse_gene_assignment <- function(x) {
  x <- as.character(x)
  n <- length(x)
  sym <- rep(NA_character_, n)
  ent <- rep(NA_character_, n)

  for (i in seq_len(n)) {
    v <- x[i]
    if (is.na(v) || v == "" || v == "---") next
    ## Take the first assignment (before " /// ")
    first <- strsplit(v, " /// ", fixed = TRUE)[[1]][1]
    ## Split by " // "
    parts <- strsplit(first, " // ", fixed = TRUE)[[1]]
    ## Trim whitespace
    parts <- trimws(parts)
    ## Symbol is field 2, Entrez ID is field 5
    if (length(parts) >= 2 && parts[2] != "" && parts[2] != "---")
      sym[i] <- parts[2]
    if (length(parts) >= 5 && parts[5] != "" && parts[5] != "---")
      ent[i] <- parts[5]
  }
  data.frame(symbol = sym, entrez = ent, stringsAsFactors = FALSE)
}

## --------------------------------------------------------------------
## is_unlogged()  --  guess whether the expression matrix is on a
##                    raw (linear) scale or already log2-transformed
## --------------------------------------------------------------------
## Microarray intensities and RNA-seq counts can reach tens of thousands.
## Once log2-transformed, values rarely exceed ~16-20.
## So: if the maximum value > 100, we assume the data are un-logged.
is_unlogged <- function(m) {
  suppressWarnings(max(m, na.rm = TRUE)) > 100
}

## --------------------------------------------------------------------
## detect_organism()  --  figure out which species the samples come from
## --------------------------------------------------------------------
## We need this to pick the right Ensembl biomaRt dataset
## (e.g. human -> hsapiens_gene_ensembl).
## First we look for an "organism" column in the sample metadata; if
## that is absent, we scan the "characteristics" free-text fields.
detect_organism <- function(pdata) {
  cols <- colnames(pdata)
  for (cc in cols[grepl("organism", cols, ignore.case = TRUE)]) {
    v <- unique(as.character(pdata[[cc]]))
    v <- v[!is.na(v) & v != ""]
    if (length(v)) return(v[1])
  }
  for (cc in cols[grepl("characteristics", cols, ignore.case = TRUE)]) {
    v <- paste(as.character(pdata[[cc]]), collapse = " ")
    if (grepl("homo sapiens|human",     v, ignore.case = TRUE)) return("Homo sapiens")
    if (grepl("mus musculus|mouse",     v, ignore.case = TRUE)) return("Mus musculus")
    if (grepl("rattus",                 v, ignore.case = TRUE)) return("Rattus norvegicus")
  }
  NA_character_
}

## --------------------------------------------------------------------
## mart_dataset_for()  --  map an organism name to the biomaRt dataset
## --------------------------------------------------------------------
## Ensembl biomaRt organises data by species "dataset" names. This
## function translates a human-readable organism name to the Ensembl
## code. Add more species here if you need them.
mart_dataset_for <- function(organism) {
  o <- tolower(organism)
  if (grepl("homo sapiens|human",        o)) return("hsapiens_gene_ensembl")
  if (grepl("mus musculus|mouse",        o)) return("mmusculus_gene_ensembl")
  if (grepl("rattus",                    o)) return("rnorvegicus_gene_ensembl")
  if (grepl("drosophila",                o)) return("dmelanogaster_gene_ensembl")
  if (grepl("danio rerio|zebrafish",     o)) return("drerio_gene_ensembl")
  if (grepl("caenorhabditis",            o)) return("celegans_gene_ensembl")
  if (grepl("saccharomyces",             o)) return("scerevisiae_gene_ensembl")
  if (grepl("sus scrofa|pig",            o)) return("sscrofa_gene_ensembl")
  if (grepl("bos taurus|cow|cattle",     o)) return("btaurus_gene_ensembl")
  if (grepl("gallus|chicken",            o)) return("ggallus_gene_ensembl")
  if (grepl("arabidopsis",               o)) return("athaliana_eg_gene")
  NA_character_
}

## --------------------------------------------------------------------
## connect_mart()  --  connect to Ensembl biomaRt, with retries
## --------------------------------------------------------------------
## biomaRt connects over the internet to ensembl.org. The connection
## sometimes drops, so we try a few times before giving up.
connect_mart <- function(dataset, tries = 3) {
  for (i in seq_len(tries)) {
    m <- tryCatch(useMart("ensembl", dataset = dataset), error = function(e) NULL)
    if (!is.null(m)) return(m)
    message("  biomaRt connection attempt ", i, " failed; retrying...")
    Sys.sleep(3)
  }
  NULL
}

## --------------------------------------------------------------------
## map_ids_biomart()  --  convert a vector of IDs to Ensembl + Symbol
## --------------------------------------------------------------------
## Given e.g. a list of Entrez Gene IDs, query Ensembl and return a
## small table:  input_id | ensembl_gene_id | external_gene_name
##
## `id_type` decides which biomaRt "filter" to use:
##   "entrez"  -> filter by Entrez Gene ID
##   "symbol"  -> filter by gene symbol
##   "ensembl" -> filter by Ensembl gene ID
map_ids_biomart <- function(ids, id_type, mart) {
  filter_name <- switch(id_type,
                        entrez  = "entrezgene_id",
                        symbol  = "external_gene_name",
                        ensembl = "ensembl_gene_id",
                        stop("bad id_type"))
  ids <- unique(ids)
  ids <- ids[!is.na(ids) & ids != ""]
  if (!length(ids))
    return(data.frame(input_id = character(), ensembl_gene_id = character(),
                      external_gene_name = character(), stringsAsFactors = FALSE))
  res <- tryCatch(
    getBM(attributes = c(filter_name, "ensembl_gene_id", "external_gene_name"),
          filters = filter_name, values = ids, mart = mart),
    error = function(e) {
      message("  biomaRt query failed: ", conditionMessage(e)); NULL
    }
  )
  if (is.null(res)) return(NULL)
  colnames(res)[1] <- "input_id"
  res
}

## --------------------------------------------------------------------
## collapse_probes()  --  merge multiple probes that target the same gene
## --------------------------------------------------------------------
## On microarrays, several probes can measure the same gene. To get one
## row per gene we collapse them:
##   "max_mean" = keep the probe whose average expression is highest
##                (a common choice; it retains the most "expressed" signal)
##   "average"  = take the mean of all probes for that gene
##   "none"     = do not collapse; keep every probe as its own row
##
## Input:  expr     = expression matrix (probes x samples)
##         gene_id  = gene identifier for each probe row
##         method   = one of the strings above
## Output: a list with $expr (collapsed matrix), $gene_id (one per row),
##         and $idx (which original rows were kept, for method="none").
collapse_probes <- function(expr, gene_id, method) {
  stopifnot(nrow(expr) == length(gene_id))
  keep <- which(!is.na(gene_id) & gene_id != "")
  expr <- expr[keep, , drop = FALSE]
  gene_id <- gene_id[keep]
  if (!length(keep)) return(list(expr = expr, gene_id = gene_id, idx = keep))
  if (method == "none") return(list(expr = expr, gene_id = gene_id, idx = keep))
  ug <- unique(gene_id)
  out <- matrix(NA_real_, length(ug), ncol(expr),
                dimnames = list(ug, colnames(expr)))
  for (i in seq_along(ug)) {
    sub <- expr[gene_id == ug[i], , drop = FALSE]
    if (method == "average") {
      out[i, ] <- colMeans(sub, na.rm = TRUE)
    } else if (method == "max_mean") {
      if (nrow(sub) == 1) out[i, ] <- as.numeric(sub)
      else out[i, ] <- as.numeric(sub[which.max(rowMeans(sub, na.rm = TRUE)), ])
    } else stop("Unknown collapse_by: ", method)
  }
  list(expr = out, gene_id = ug, idx = NULL)
}

## --------------------------------------------------------------------
## sample_colnames()  --  pick human-readable column names for the
##                        expression matrix
## --------------------------------------------------------------------
## By default the expression matrix columns are GSM accessions
## (e.g. "GSM931551"), which are opaque. GEO metadata usually has a
## "title" field with a description like "T1 OSCC" or "N1 non-OSCC".
##
## This function checks whether usable titles exist in the metadata:
##   - If titles exist, are non-empty, AND are unique -> use them as-is.
##   - If titles exist but some are duplicated, we disambiguate by
##     appending the GSM accession in brackets: "T1 OSCC (GSM931551)".
##   - If no title column exists or all titles are empty, we fall back
##     to the geo_accession column (or the original column names).
##
## Input:  pdata = the sample metadata data frame (from pData())
##         old_names = current column names of the expression matrix
## Output: a character vector of new column names (same length & order)
sample_colnames <- function(pdata, old_names) {
  ## Try the "title" column first
  title_col <- "title"
  if (title_col %in% colnames(pdata)) {
    titles <- as.character(pdata[[title_col]])
    titles[titles %in% c("", "NA")] <- NA
    if (any(!is.na(titles))) {           # at least some titles are usable
      titles[is.na(titles)] <- old_names[is.na(titles)]   # fill gaps with GSM
      if (anyDuplicated(titles)) {        # disambiguate duplicates
        titles <- paste0(titles, " (", old_names, ")")
      }
      return(titles)
    }
  }
  ## No usable titles -- fall back to geo_accession if available
  if ("geo_accession" %in% colnames(pdata))
    return(as.character(pdata$geo_accession))
  old_names                               # last resort: keep original names
}

## --------------------------------------------------------------------
## parse_supp_file()  --  read a GEO supplementary file (tab-delimited
##                        or CSV, optionally .gz-compressed) and extract
##                        an expression matrix + gene annotation
## --------------------------------------------------------------------
## When the GEO series-matrix is empty (common for RNA-seq datasets
## that only deposit raw counts as a supplementary file), this function
## reads the file, identifies which columns carry gene identifiers and
## gene symbols, and returns the numeric expression matrix.
##
## It handles the common supplementary-file layouts:
##   - Column 1 = Ensembl IDs (e.g. "ENSG00000223972.5")
##   - Column 2 = gene symbol  (e.g. "DDX11L1")
##   - Column 3+ = numeric sample columns
##
## Ensembl version suffixes (".5") are stripped so biomaRt can map them.
##
## Input:  file_path = path to a .txt / .txt.gz / .csv / .csv.gz file
## Output: a list with:
##   $expr         = numeric matrix (genes x samples)
##   $ensembl      = character vector (Ensembl IDs, version stripped)
##   $symbol       = character vector (gene symbols, may be NA)
##   $sample_names = character vector (column names from the file)
parse_supp_file <- function(file_path) {

  ## --- open the file (handle .gz compression) ---
  opener <- function(fp) {
    if (grepl("\\.gz$", fp)) gzfile(fp, "rt") else file(fp, "rt")
  }

  ## --- detect the delimiter from the first line ---
  con <- opener(file_path)
  first_line <- readLines(con, n = 1)
  close(con)
  if (grepl("\t", first_line))      sep <- "\t"
  else if (grepl(",", first_line))  sep <- ","
  else                              sep <- "\t"

  ## --- read the full file ---
  con <- opener(file_path)
  df  <- read.table(con, sep = sep, header = TRUE, quote = "",
                    stringsAsFactors = FALSE, check.names = FALSE,
                    comment.char = "", fill = TRUE)
  close(con)

  ## --- identify the gene-ID and gene-symbol columns ---
  ## Scan the first 5 columns. We check TWO things for each column:
  ##   1. Does its NAME look like a symbol column? ("Description", "Symbol",
  ##      "Gene", etc.)  If so, treat it as the symbol column.
  ##   2. Do the MAJORITY of its VALUES look like Ensembl IDs? (ENS...G...)
  ##      If so, treat it as the ID column.
  ## We require a MAJORITY match (>50%) for Ensembl detection because some
  ## gene-symbol columns contain a few Ensembl IDs for unnamed genes, which
  ## would falsely trigger a simple any() check.
  id_col  <- NA
  sym_col <- NA
  n_sc <- min(5, ncol(df))

  for (i in seq_len(n_sc)) {
    vals <- df[[i]]
    cn   <- tolower(gsub("[_ .-]", "", colnames(df)[i]))

    ## Check column name first (most reliable signal)
    if (cn %in% c("description","symbol","gene","genename",
                  "genesymbol","genenames","externalgenename",
                  "geneshortname")) {
      sym_col <- i
      next
    }

    ## Check if the majority of values look like Ensembl IDs
    ens_frac <- mean(grepl("^ENS[A-Z]{0,4}G[0-9]", vals), na.rm = TRUE)
    if (ens_frac > 0.5) {
      id_col <- i
      next
    }

    ## Check if all-numeric (Entrez Gene IDs)
    if (i == 1 && !any(is.na(suppressWarnings(as.numeric(vals)))))
      id_col <- i
  }
  if (is.na(id_col))  id_col <- 1
  ## sym_col was already searched in the main loop above; no second pass needed

  ## --- identify the numeric data columns (the actual samples) ---
  meta_cols  <- c(id_col, sym_col)[!is.na(c(id_col, sym_col))]
  data_cols  <- setdiff(seq_len(ncol(df)), meta_cols)
  numeric_ok <- sapply(data_cols, function(i)
    !any(is.na(suppressWarnings(as.numeric(df[[i]])))))
  data_cols  <- data_cols[numeric_ok]

  if (length(data_cols) == 0)
    stop("No numeric sample columns found in supplementary file.")

  ## --- build the expression matrix ---
  expr <- as.matrix(df[, data_cols, drop = FALSE])
  mode(expr) <- "numeric"
  rownames(expr) <- df[[id_col]]

  ## --- extract gene IDs (strip Ensembl version suffix ".5") ---
  gene_id <- as.character(df[[id_col]])
  gene_id <- sub("\\.[0-9]+$", "", gene_id)     # ENSG00000223972.5 -> ENSG00000223972

  ## --- extract gene symbols (if available) ---
  symbol <- if (!is.na(sym_col)) as.character(df[[sym_col]]) else NA_character_

  list(expr         = expr,
       ensembl      = gene_id,
       symbol       = symbol,
       sample_names = colnames(df)[data_cols])
}


## ====================================================================
## SECTION 3  --  DOWNLOAD THE GEO SERIES
## ====================================================================
## getGEO() is the workhorse: it downloads the series-matrix file from
## NCBI and parses it into an R object called an ExpressionSet.
##
## An ExpressionSet bundles three tables:
##   exprs()  -> expression matrix  (features x samples)
##   pData()  -> sample metadata    (samples x clinical fields)
##   fData()  -> feature annotation (probes x gene-annotation fields)
##
## getGPL = TRUE also downloads the platform (GPL) table, which is where
## the probe-to-gene annotation lives.
##
## If the Series uses several platforms, getGEO() returns a list of
## ExpressionSets (one per platform). We handle each in the loop below.
message("\n================ Downloading ", gse_id, " from GEO ================")
gse <- getGEO(gse_id, destdir = output_dir, getGPL = TRUE)
gse_list <- if (is.list(gse)) gse else list(gse)
message("Platforms in series: ", length(gse_list))


## ====================================================================
## SECTION 4  --  PROCESS EACH PLATFORM
## ====================================================================
## Most series use only one platform, so this loop usually runs once.
## For multi-platform series it outputs a separate file per platform
## (tagged _part1, _part2, ...).
for (k in seq_along(gse_list)) {

  ## --- 4a. Extract the three tables from the ExpressionSet ---
  eset  <- gse_list[[k]]
  expr0 <- exprs(eset)     # expression matrix (probes x samples)
  pdata <- pData(eset)     # sample metadata (clinical info)
  fdata <- fData(eset)     # feature/probe annotation from the GPL
  gpl   <- annotation(eset)
  tag   <- if (length(gse_list) > 1) paste0("_part", k) else ""

  ## Rename expression columns from GSM accessions to sample titles
  ## (e.g. "GSM931551" -> "T1 OSCC") when titles are available, so the
  ## output CSV is readable without cross-referencing the metadata file.
  orig_names <- colnames(expr0)
  new_names  <- sample_colnames(pdata, orig_names)
  colnames(expr0) <- new_names
  if (identical(new_names, orig_names)) {
    message("  Sample columns: no titles found, using geo_accession")
  } else {
    message("  Sample columns: using sample titles from metadata")
  }

  message("\n---------------- Platform ", gpl, ": ",
          nrow(expr0), " features x ", ncol(expr0), " samples ----------------")

  ## ----------------------------------------------------------------
  ## If the series matrix is empty, try to download and parse the
  ## supplementary file(s). This is common for RNA-seq datasets where
  ## the submitter deposits raw counts as a separate .txt.gz file and
  ## leaves the series-matrix expression section blank.
  ## ----------------------------------------------------------------
  supp_annotation <- NULL       # stays NULL if we use the series matrix

  if (nrow(expr0) == 0 || all(is.na(expr0))) {
    message("  Series matrix is empty -- trying supplementary file(s) ...")

    ## Download all supplementary files for this GSE
    supp <- getGEOSuppFiles(gse_id, baseDir = output_dir, makeDirectory = FALSE)
    supp_files <- rownames(supp)

    ## Pick the best candidate: prefer .txt / .csv files that look like
    ## an expression table (contain "count" or "expression" or "matrix"
    ## in the filename).  Fall back to the first file found.
    candidate <- NA
    for (f in supp_files) {
      fl <- tolower(basename(f))
      if (grepl("\\.(txt|csv)(\\.gz)?$", f) &&
          grepl("count|expression|matrix|tpm|fpkm|norm", fl)) {
        candidate <- f; break
      }
    }
    if (is.na(candidate)) {
      for (f in supp_files) {
        if (grepl("\\.(txt|csv)(\\.gz)?$", f)) { candidate <- f; break }
      }
    }
    if (is.na(candidate)) candidate <- supp_files[1]

    message("  Parsing supplementary file: ", basename(candidate))

    ## Parse the supplementary file (parse_supp_file handles .gz directly)
    si <- tryCatch(parse_supp_file(candidate), error = function(e) {
      message("  Failed to parse supplementary file: ", conditionMessage(e))
      NULL
    })

    if (is.null(si)) {
      message("  Could not parse supplementary file. Download the raw\n",
              "  files manually from the GEO accession page.")
      next
    }

    ## Use the parsed data as our expression matrix
    expr0 <- si$expr
    message("  Loaded from supplementary file: ",
            nrow(expr0), " genes x ", ncol(expr0), " samples")

    ## Try to rename columns to GEO sample titles. If the supp file's
    ## column names don't match any metadata field (common when the
    ## submitter uses custom names like "OSCC1_S4"), keep the original
    ## names so the user can cross-reference with the metadata CSV.
    orig_names <- colnames(expr0)
    title_names <- sample_colnames(pdata, orig_names)
    if (!identical(title_names, orig_names)) {
      colnames(expr0) <- title_names
      message("  Sample columns: using sample titles from metadata")
    } else {
      ## Try matching by position if the number of columns matches
      if (ncol(expr0) == nrow(pdata)) {
        colnames(expr0) <- as.character(pdata$title)
        message("  Sample columns: matched by position to metadata titles")
      } else {
        message("  Sample columns: keeping supplementary file names\n",
                "    (cross-reference with metadata CSV for sample info)")
      }
    }

    ## Build annotation directly from the supplementary file
    supp_annotation <- list(ensembl = si$ensembl, symbol = si$symbol)
  }

  ## --- 4b. Decide output scale: raw + log2, or log2 only ---
  ## GEO expression data come in two flavours:
  ##   (A) Un-logged (linear) scale  -- RNA-seq counts, CPM, TPM, FPKM, or
  ##       raw microarray fluorescence intensities.  Max values reach
  ##       hundreds or thousands.
  ##   (B) Already log2-transformed -- most microarray datasets normalised
  ##       with RMA or similar.  Max values rarely exceed ~16-20.
  ##
  ## Output strategy:
  ##   * Case (A) + log2_transform=TRUE  -> write BOTH raw and log2 CSVs.
  ##     The raw CSV preserves the original scale (needed by DESeq2/edgeR
  ##     for RNA-seq counts); the log2 CSV is for limma, clustering, etc.
  ##   * Case (B) + log2_transform=TRUE  -> write ONLY the log2 CSV.
  ##     The data are already log-scaled, so re-applying log2 would be
  ##     meaningless and a "raw" duplicate would be confusing.
  ##   * Case (A) + log2_transform=FALSE -> write ONLY the raw CSV.
  ##   * Case (B) + log2_transform=FALSE -> write ONLY the raw CSV (which
  ##     is actually already log-scaled, but the user opted out of log2).
  ##
  ## The flag `already_logged` is used later to decide whether to write
  ## the raw CSV file.
  expr_raw <- expr0
  already_logged <- !is_unlogged(expr_raw)

  if (already_logged) {
    ## --- data are already log2-transformed (case B) ---
    if (log2_transform) {
      expr_log2 <- expr_raw   # no transform needed; it's already log2
      message("  Values look already log-scaled -> only _expression_log2.csv will be written.")
    } else {
      expr_log2 <- NULL
      message("  Values look already log-scaled (log2_transform=FALSE) -> only one CSV will be written.")
    }
  } else {
    ## --- data are on a linear / count scale (case A) ---
    if (log2_transform) {
      expr_log2 <- expr_raw
      mn <- suppressWarnings(min(expr_log2, na.rm = TRUE))
      if (is.finite(mn) && mn < 0) expr_log2 <- expr_log2 - mn  # shift negatives before log
      expr_log2 <- log2(expr_log2 + 1)                          # +1 avoids log2(0) = -Inf
      message("  Values look un-logged -> raw CSV = original scale, log2 CSV = log2(x+1).")
    } else {
      expr_log2 <- NULL
      message("  log2_transform = FALSE -> only the raw CSV will be written.")
    }
  }

  ## --- 4c. Build the per-probe annotation table ---
  ## Two routes:
  ##   (A) Supplementary file route: we already have Ensembl IDs + symbols
  ##       from parse_supp_file(), so build annot directly.
  ##   (B) Series-matrix route: search the GPL (fdata) table for gene-ID
  ##       columns, then fall back to row names, then biomaRt.
  if (!is.null(supp_annotation)) {
    ## --- route A: annotation from supplementary file ---
    annot <- data.frame(
      probe_id = rownames(expr_raw),
      symbol   = supp_annotation$symbol,
      ensembl  = supp_annotation$ensembl,
      entrez   = NA_character_,
      stringsAsFactors = FALSE
    )
    annot$ensembl[annot$ensembl %in% c("", "NA", "---")] <- NA
    annot$symbol [annot$symbol  %in% c("", "NA", "---")] <- NA
  } else {
    ## --- route B: locate annotation columns in the GPL table ---
    ## Different platforms call the gene-symbol column different things.
    ## We search for the most common names (case/punctuation-insensitive).
    sym_col <- find_col(c("Gene Symbol","GENE_SYMBOL","GeneSymbol","SYMBOL",
                          "symbol","Gene symbol","ILMN_Gene","gene_symbol",
                          "GENE","Gene","external_gene_name","gene_name"), fdata)
    ens_col <- find_col(c("Ensembl","ENSEMBL","Ensembl_ID","ensembl_id",
                          "ENSG","Ensembl Gene ID","ENSEMBL_GENE_ID",
                          "ensembl_gene_id"), fdata)
    ent_col <- find_col(c("GeneID","Entrez Gene ID","ENTREZ_GENE_ID",
                          "Gene ID","LocusLink","entrezgene_id","entrezgene"), fdata)

    ## Affymetrix exon/gene arrays (e.g. GPL5175) store annotation in a
    ## complex "gene_assignment" field instead of simple columns. If we
    ## haven't found a symbol column yet, check for it and parse it.
    ga_col <- find_col(c("gene_assignment","geneassignment"), fdata)

    if (!is.na(ga_col) && is.na(sym_col)) {
      message("  Parsing Affymetrix gene_assignment field ...")
      ga <- parse_gene_assignment(fdata[[ga_col]])
      sym_col <- "gene_assignment"   # flag that we have symbols
      ga_symbol <- ga$symbol
      ga_entrez <- ga$entrez
    } else {
      ga_symbol <- NULL
      ga_entrez <- NULL
    }

    annot <- data.frame(
      probe_id = rownames(expr_raw),
      symbol   = if (!is.na(sym_col)) {
                   if (!is.null(ga_symbol)) ga_symbol
                   else clean_symbol(fdata[[sym_col]])
                 } else NA_character_,
      ensembl  = if (!is.na(ens_col)) as.character(fdata[[ens_col]]) else NA_character_,
      entrez   = if (!is.na(ent_col)) as.character(fdata[[ent_col]])
                 else if (!is.null(ga_entrez)) ga_entrez
                 else NA_character_,
      stringsAsFactors = FALSE
    )
    annot$ensembl[annot$ensembl %in% c("", "NA", "---")] <- NA
    annot$entrez [annot$entrez  %in% c("", "NA", "---", "0")] <- NA

    ## --- 4d. If the row names themselves are gene IDs, use them ---
    ## Some RNA-seq GEO series store Ensembl IDs (or gene symbols) directly
    ## as row names, with no annotation columns. Detect that case here.
    ## (row names are identical in expr_raw and expr_log2, so we use expr_raw)
    ## BUT: only do this if we haven't already found symbols (e.g. from
    ## gene_assignment parsing), so numeric probe IDs aren't mistaken for
    ## gene symbols.
    if (all(is.na(annot$ensembl)) && all(is_ensembl_id(rownames(expr_raw))))
      annot$ensembl <- rownames(expr_raw)
    if (all(is.na(annot$symbol)) &&
        !any(is_ensembl_id(rownames(expr_raw))) &&
        !any(grepl("_at$|^ILMN_|^[A-Z]{2}_|^TC", rownames(expr_raw))))
      annot$symbol <- rownames(expr_raw)
  }

  ## --- 4e. Fill missing Ensembl / Symbol via the Ensembl database ---
  ## Many platforms provide Symbol + Entrez but NOT Ensembl (e.g. the
  ## Illumina HumanRef-8 chip used in GSE37991). We query Ensembl
  ## biomaRt to convert whichever ID we have into the other two.
  ##
  ## Priority of which ID to use as the query key:
  ##   1. Entrez   (most stable, maps cleanly to Ensembl)
  ##   2. Symbol   (can be ambiguous, but usually fine)
  ##   3. Ensembl  (only if we already have it and need Symbol)
  need_ens <- any(is.na(annot$ensembl))
  need_sym <- any(is.na(annot$symbol))
  organism <- detect_organism(pdata)
  message("  Detected organism: ",
          ifelse(is.na(organism), "UNKNOWN", organism))

  if ((need_ens || need_sym) && !is.na(organism)) {
    ds <- mart_dataset_for(organism)
    if (!is.na(ds)) {
      message("  Connecting to Ensembl biomaRt (", ds, ") ...")
      mart <- connect_mart(ds)
      if (is.null(mart)) {
        message("  Could not connect to biomaRt -> continuing with GPL ",
                "annotation only (Ensembl may be partly missing).")
      } else {
        ## Pick the best available identifier to query with
        if (!all(is.na(annot$entrez))) { src <- "entrez";  srcv <- annot$entrez }
        else if (!all(is.na(annot$symbol))) { src <- "symbol"; srcv <- annot$symbol }
        else if (!all(is.na(annot$ensembl))) { src <- "ensembl"; srcv <- annot$ensembl }
        else src <- NA
        if (!is.na(src)) {
          message("  Mapping via ", src, " IDs ...")
          mp <- map_ids_biomart(srcv, src, mart)
          if (!is.null(mp)) {
            mp <- mp[!duplicated(mp$input_id), ]   # drop duplicate mappings
            src_col <- c(entrez = "entrez", symbol = "symbol",
                         ensembl = "ensembl")[src]
            m <- match(annot[[src_col]], mp$input_id)  # align rows
            ## Fill only the NAs, never overwrite existing annotation
            if (need_ens && src != "ensembl")
              annot$ensembl <- ifelse(is.na(annot$ensembl),
                                      mp$ensembl_gene_id[m], annot$ensembl)
            if (need_sym && src != "symbol")
              annot$symbol <- ifelse(is.na(annot$symbol),
                                     mp$external_gene_name[m], annot$symbol)
          }
        }
      }
    } else {
      message("  Organism not in biomaRt lookup -> skipping ID mapping.")
    }
  }

  ## --- 4f. Choose the key used to collapse probes -> genes ---
  ## We prefer Ensembl IDs (most precise, one per gene). If a probe has
  ## no Ensembl ID, fall back to its Symbol. If neither exists, use the
  ## probe ID itself (so the row is kept but not merged with anything).
  if (any(!is.na(annot$ensembl))) {
    key <- annot$ensembl
    key[is.na(key)] <- annot$symbol[is.na(key)]
  } else if (any(!is.na(annot$symbol))) {
    key <- annot$symbol
  } else {
    key <- rownames(expr_raw)
  }

  ## --- 4g. Collapse multiple probes per gene (on BOTH matrices) ---
  ## We collapse the raw and the log2 matrices independently using the
  ## same `key`. Because log2() is a monotonic transform, the probe
  ## chosen by "max_mean" is the same in both, and the gene order is
  ## identical -- so the two output CSVs line up row-for-row.
  cl_raw  <- collapse_probes(expr_raw, key, collapse_by)
  e_raw   <- cl_raw$expr
  g_final <- cl_raw$gene_id
  if (!is.null(expr_log2)) {
    cl_log <- collapse_probes(expr_log2, key, collapse_by)
    e_log  <- cl_log$expr
  }

  ## --- 4h. Carry the symbol/Ensembl labels through the collapse ---
  ## For "none" we just index; for collapsed methods we take the first
  ## non-NA value among the probes that were merged. These labels are
  ## identical for both the raw and log2 tables (same genes), so we
  ## compute them once and reuse.
  if (collapse_by == "none") {
    sym_final <- annot$symbol[cl_raw$idx]
    ens_final <- annot$ensembl[cl_raw$idx]
  } else {
    sym_final <- as.character(tapply(annot$symbol, key, function(x) {
      x <- x[!is.na(x) & x != ""]; if (length(x)) x[1] else NA
    })[g_final])
    ens_final <- as.character(tapply(annot$ensembl, key, function(x) {
      x <- x[!is.na(x) & x != ""]; if (length(x)) x[1] else NA
    })[g_final])
  }

  ## --- 4i. Assemble the final output tables (raw + log2) ---
  ## Both tables share the same Ensembl_ID / Gene_Symbol columns and the
  ## same row order; only the numeric sample columns differ.
  out_raw <- data.frame(Gene_Symbol = sym_final,
                        Ensembl_ID = ens_final,
                        e_raw, check.names = FALSE)
  rownames(out_raw) <- NULL

  ## Sort so that fully annotated genes appear first, unannotated last.
  ## Apply the same order to both tables so they stay aligned.
  ord <- order(is.na(out_raw$Gene_Symbol) & is.na(out_raw$Ensembl_ID))
  out_raw <- out_raw[ord, ]
  if (!is.null(expr_log2)) {
    out_log <- data.frame(Gene_Symbol = sym_final,
                          Ensembl_ID = ens_final,
                          e_log, check.names = FALSE)
    rownames(out_log) <- NULL
    out_log <- out_log[ord, ]
  }

  ## --- 4j. Write the output CSV files ---
  ## Expression CSVs: write the raw CSV ONLY when the data were on a
  ## linear/count scale (i.e. NOT already log-scaled).  When the GEO
  ## data are already log2-transformed, we skip the raw file to avoid
  ## producing a confusing duplicate.  The log2 CSV is always written
  ## (unless log2_transform=FALSE and the data were un-logged).
  ## Edge case: if the data are already log-scaled AND the user set
  ## log2_transform=FALSE, we still need one expression file, so we
  ## write the raw CSV (which happens to be log-scaled).
  raw_file  <- file.path(output_dir, paste0(gse_id, tag, "_expression_raw.csv"))
  log_file  <- file.path(output_dir, paste0(gse_id, tag, "_expression_log2.csv"))
  meta_file <- file.path(output_dir, paste0(gse_id, tag, "_sample_metadata.csv"))
  prob_file <- file.path(output_dir, paste0(gse_id, tag, "_probe_annotation.csv"))

  write_raw <- !already_logged || is.null(expr_log2)
  if (write_raw) {
    write.csv(out_raw, raw_file, row.names = FALSE)
  }
  if (!is.null(expr_log2)) write.csv(out_log, log_file, row.names = FALSE)
  write.csv(as.data.frame(pdata), meta_file, row.names = FALSE)
  write.csv(annot, prob_file, row.names = FALSE)

  ## --- 4k. Print a summary so you know what you got ---
  n_annot <- sum(!is.na(out_raw$Gene_Symbol) | !is.na(out_raw$Ensembl_ID))
  message("\n  DONE for ", gpl, ":")
  message("    rows (features/genes) : ", nrow(out_raw),
          "  (", n_annot, " annotated)")
  message("    samples               : ", ncol(e_raw))
  if (write_raw)
    message("    raw expression        : ", raw_file)
  if (!is.null(expr_log2))
    message("    log2 expression       : ", log_file)
  message("    sample metadata       : ", meta_file)
  message("    probe annotation      : ", prob_file)
}

message("\n================ All done. See folder: ", output_dir, " ================\n")


## ====================================================================
## SECTION 5  --  CLEAN UP RAW & INTERMEDIATE FILES
## ====================================================================
## By default (`clean_up = TRUE`) we delete the bulky raw downloads and
## any intermediate files, keeping ONLY the final CSVs you need:
##   <gse_id>_expression_raw.csv      (only if data were un-logged)
##   <gse_id>_expression_log2.csv     (always, when log2_transform=TRUE)
##   <gse_id>_sample_metadata.csv
##   <gse_id>_probe_annotation.csv
##
## Files removed:
##   - the GEO series-matrix .gz file   (e.g. GSE37991_series_matrix.txt.gz)
##   - the GPL platform .soft.gz file   (e.g. GPL6883.soft.gz)
##   - any .gz / .soft / .txt.gz left by GEOquery in the output folder
##
## Set `clean_up <- FALSE` in the CONFIG block if you want to keep these
## (e.g. to avoid re-downloading on a re-run, or to inspect the raw data).
if (clean_up) {
  message("================ Cleaning up raw & intermediate files ================\n")
  kept     <- 0
  removed  <- 0
  for (f in list.files(output_dir, full.names = TRUE)) {
    if (grepl("\\.csv$", f, ignore.case = TRUE)) {
      kept <- kept + 1               # always keep the final CSVs
    } else {
      file.remove(f)
      message("  removed: ", basename(f))
      removed <- removed + 1
    }
  }
  message("\n  Kept ", kept, " CSV file(s); removed ", removed, " raw/intermediate file(s).")
  message("  Final outputs in: ", normalizePath(output_dir), "\n")
}
