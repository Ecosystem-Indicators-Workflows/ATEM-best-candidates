library(zen4R)
library(here)
library(httr)
library(dplyr)
library(readr)
output_dir <- here::here("data/source-data")
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

# If files are public, this should work
## download_zenodo('https://doi.org/10.5281/zenodo.24398850', path = output_dir)

readRenviron("~/.Renviron")
token_var <- "ZENODO_TOKEN"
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
linkinfo <- recinfo <- tibble()
for (id in ids) {
  rec <- zenodo$getDepositionById(id)

  if (is.null(rec)) {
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
write_csv(
  recinfo,
  here::here("data", "metadata", "zenodo-record-information.csv")
)
write_csv(
  linkinfo,
  here::here("data", "metadata", "zenodo-links-information.csv")
)
