## source-00-state-and-territories.R
## Purpose: download each state and territory XREF output (best candidate EFG
## raster and table) from Zenodo, as inputs for the ATEM mosaic.

## INPUTS
##   Zenodo depositions listed in `ids` (record id per state/territory):
##     WA, NSW, TAS, NT, QLD, ACT (embargoed drafts are fine)
##   ZENODO_TOKEN in ~/.Renviron, with access to those depositions

## WHAT IT DOES
##   For each record id: lists its files and downloads them into a folder
##   named after the record's concept id; files already there are skipped

## OUTPUTS (data/source-data/, not tracked by git)
##   id<concept id>/<STATE>-xref-target.tiff   best candidate EFG raster
##   id<concept id>/*best-candidate.csv        best candidate EFG table
##   id<concept id>/...                        other files of the record

## HOW TO RUN
##   Rscript scripts/source-00-state-and-territories.R

# Libraries
library(zen4R)
library(here)
library(httr)
library(dplyr)
library(readr)

# load local functions
source(here::here("scripts","functions.R"))

# env variables
token_var <- "ZENODO_TOKEN"

local_env_file <- here::here(".Renviron.local")
if (file.exists(local_env_file)) {
  readRenviron(local_env_file)
} else {
  stop(sprintf("File %s not found", local_env_file),
    call. = FALSE)
}

# Paths and config

output_dir <- here::here("data/source-data")
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

# If files are public, this should work
## download_zenodo('https://doi.org/10.5281/zenodo.24398850', path = output_dir)

token <- Sys.getenv(token_var)
if (!nzchar(token)) {
  stop(
    sprintf(
      "Missing API token: environment variable `%1$s` is not set.\nAdd `%1$s=\"...\"` to ~/.Renviron and restart R.",
      token_var
    ),
    call. = FALSE
  )
}

token_var <- "ZENODO_TOKEN"
token <- Sys.getenv(token_var)
if (!nzchar(token)) {
  stop(
    sprintf(
      "Missing API token: environment variable `%1$s` is not set.\nSet it in the repository's .Renviron or in the process environment before running this script from the repository root.",
      token_var
    ),
    call. = FALSE
  )
}

# 1. Connect using your Personal Access Token
zenodo <- ZenodoManager$new(
  token = token,
  logger = "INFO"
)

# 2. Fetch your embargoed deposition (use your record ID or DOI)

# this works, but all depositions need to have a valid draft
ids <- c(
  WA = "24207312",
  NSW = "24398850",
  TAS = "24034201",
  NT = "24462545",
  QLD = "24522285",
  SA1 = "24603462",
  SA2 = "24603390",
  VIC = "24660477",
  ACT = "25033823"
)

# While checking the list of ids, let's create tables with record and links information

linkinfo <- recinfo <- tibble()
record_info_path <- here::here("data", "metadata", "zenodo-record-information.csv")
previous_recinfo <- if (file.exists(record_info_path)) {
  read_csv(record_info_path, show_col_types = FALSE)
} else {
  tibble(id = character(), version = character())
}


for (id in ids) {
  rec <- zenodo$getDepositionById(id)

  if (inherits(rec, "ZenodoException") && rec$status == 404) {
    rec <- zenodo$getDepositionByConceptId(id)
  }

  if (is.null(rec) || inherits(rec, "ZenodoException")) {
    if (inherits(rec, "ZenodoException")) {
      warning(
        sprintf(
          "Could not fetch record %s (HTTP %s): %s",
          id,
          rec$status,
          rec$message
        ),
        call. = FALSE
      )
      next
    }

    warning("Could not fetch record: ", id)
    next
  }

  recinfo <- bind_rows(
    recinfo,
    tibble(
      concept_id = rec$getConceptId(),
      id = rec$getId(),
      published = rec$is_published,
      draft = rec$is_draft,
      created = rec$created,
      updated = rec$updated,
      title = rec$metadata$title,
      version = rec$metadata$version
    )
  )
  previous_record <- previous_recinfo |>
    filter(as.character(id) == as.character(rec$getId()))
  current_version <- as.character(rec$metadata$version)
  version_matches <- nrow(previous_record) == 1L &&
    !is.na(previous_record$version[[1]]) &&
    identical(as.character(previous_record$version[[1]]), current_version)
  version_mismatch <- !version_matches
  if (version_mismatch) {
    message(
      "Zenodo version changed or is not recorded for concept ",
      rec$getId(),
      "; downloading its files."
    )
  }

  rlinks <- bind_rows(lapply(rec$metadata$related_identifiers, function(x) {
    as.data.frame(x)
  }))
  rlinks$id <- rec$getId()
  linkinfo <- bind_rows(
    linkinfo,
    rlinks
  )

  # 3. Check available files on the record
  rec$listFiles(pretty = TRUE)

  # 4. Download all files (or specify a subset with the `files` argument)

  # rec$downloadFiles(path = output_dir) # does not work with embargoed files

  download_dir <- here(output_dir, sprintf("id%s", rec$getConceptId()))
  dir.create(download_dir, recursive = TRUE, showWarnings = FALSE)

  for (f in rec$files) {
    # Published records store the download URL in f$links$content or f$links$self
    dl_url <- f$links$content %||% f$links$download %||% f$download
    fname <- f$key %||% f$filename
    dest <- file.path(download_dir, basename(fname))
    expected_size <- suppressWarnings(as.numeric(f$filesize))
    if (length(expected_size) != 1L || is.na(expected_size)) {
      expected_size <- NA_real_
    }
    expected_checksum <- f$checksum
    if (is.null(expected_checksum) || is.na(expected_checksum) ||
        !nzchar(expected_checksum)) {
      expected_checksum <- NULL
    }

    if (!version_mismatch &&
        file_matches_metadata(dest, expected_size, expected_checksum)) {
      message("File found and validated: ", dest)
    } else {
      if (file.exists(dest)) {
        message("Existing file is stale, incomplete, or invalid; downloading again: ", dest)
      }
      download_zenodo_file(dl_url, dest, expected_size, expected_checksum)
      message("Downloaded: ", dest)
    }
  }
}
write_csv(
  recinfo,
  record_info_path
)
write_csv(
  linkinfo,
  here::here("data", "metadata", "zenodo-links-information.csv")
)

