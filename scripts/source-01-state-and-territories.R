library(zen4R)
library(here)
library(httr)
library(dplyr)
library(readr)
output_dir <- here::here("data/source-data")
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

# If files are public, this should work
## download_zenodo('https://doi.org/10.5281/zenodo.24398850', path = output_dir)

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
record_info_path <- here::here("data", "metadata", "zenodo-record-information.csv")
previous_recinfo <- if (file.exists(record_info_path)) {
  read_csv(record_info_path, show_col_types = FALSE)
} else {
  tibble(id = character(), version = character())
}

file_matches_metadata <- function(path, expected_size, expected_checksum) {
  if (!file.exists(path)) {
    return(FALSE)
  }

  actual_size <- file.info(path)$size
  if (!is.na(expected_size) && actual_size != expected_size) {
    return(FALSE)
  }

  if (!is.null(expected_checksum) && nzchar(expected_checksum)) {
    expected_checksum <- sub(
      "^md5:",
      "",
      expected_checksum,
      ignore.case = TRUE
    )
    actual_checksum <- unname(tools::md5sum(path))
    if (!identical(tolower(actual_checksum), tolower(expected_checksum))) {
      return(FALSE)
    }
  }

  TRUE
}

download_zenodo_file <- function(url, dest, expected_size, expected_checksum) {
  tmp <- tempfile(
    pattern = paste0(".", basename(dest), "-"),
    tmpdir = dirname(dest)
  )
  on.exit(unlink(tmp), add = TRUE)

  resp <- GET(
    url = URLencode(url),
    add_headers(Authorization = paste("Bearer", token)),
    write_disk(tmp, overwrite = TRUE)
  )
  stop_for_status(resp)

  if (!file_matches_metadata(tmp, expected_size, expected_checksum)) {
    stop(
      "Downloaded file failed size or checksum validation: ",
      dest,
      call. = FALSE
    )
  }

  if (file.exists(dest) && !file.remove(dest)) {
    stop("Could not replace the incomplete file: ", dest, call. = FALSE)
  }
  if (!file.rename(tmp, dest)) {
    stop("Could not move the validated download into place: ", dest, call. = FALSE)
  }

  resp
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
