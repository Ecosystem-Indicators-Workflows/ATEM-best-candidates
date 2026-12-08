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
##   then: bash scripts/workflow-01-ATEM-mosaic.sh

library(zen4R)
library(here)
library(httr)

# Paths and config
output_dir <- here::here("data/source-data")
token_var <- "ZENODO_TOKEN"

# this works, but all depositions need to have a valid draft
ids <- c(
  WA = "24207312",
  NSW = "24398850",
  TAS = "24034201",
  NT = "24462545",
  QLD = "24522285"
  # ACT = "" # TODO: ACT-XREF Zenodo record id
)

dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

# If files are public, this should work
## download_zenodo('https://doi.org/10.5281/zenodo.24398850', path = output_dir)

readRenviron("~/.Renviron")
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

# 1. Connect using your Personal Access Token
zenodo <- ZenodoManager$new(
  token = token,
  logger = "INFO"
)


# 2. Fetch your embargoed deposition (use your record ID or DOI)
# rec <- zenodo$getDepositions(
#   q = "doi:%2210.5281/zenodo.24398850",
#   exact = TRUE
# )

for (id in ids) {
  rec <- zenodo$getDepositionById(id)

  if (is.null(rec)) {
    warning("Could not fetch record: ", id)
    next
  }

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

    if (!file.exists(dest)) {
      resp <- GET(
        url = URLencode(dl_url),
        add_headers(Authorization = paste("Bearer", token)),
        write_disk(dest, overwrite = FALSE)
      )

      stop_for_status(resp)
      message("Downloaded: ", dest)
    } else {
      message("File found: ", dest)
    }
  }
}
