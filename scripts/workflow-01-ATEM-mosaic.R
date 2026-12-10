## workflow-01-ATEM-mosaic.R
## Purpose: reproject state and territory best-candidate rasters and mosaic
## them into one Australian raster (ATEM), in EPSG:9473 at 90 m.
## 
## INPUTS
##   data/source-data/id*/*xref-target.tiff   one per state/territory
##     (TAS, WA, NSW, NT, QLD by position; ACT by file name)
##   GRASS 8.5 (for fasterRaster), geco EFG pixel values and colours
##
## WHAT IT DOES
##   1. reprojects each state/territory raster to EPSG:9473
##   2. mosaics them into one raster, with later rasters taking priority
##      where cells overlap (NSW, WA, QLD, NT, TAS; ACT is not included)
##   3. writes the mosaic to results/output1-mosaic-best-candidates/ATEM-best-candidates-mosaic.tif
##      as a Cloud Optimized GeoTIFF (COG) with INT1U pixel type and no-data value 255.
##
## OUTPUTS (results/output1-mosaic-best-candidates/)
##   ATEM-best-candidates-mosaic.tif           mosaic of best candidate EFG rasters
##
## REQUIREMENTS
##   GRASS 8.5 (for fasterRaster), geco EFG pixel values and colours
##   Running this script requires the best candidate EFG rasters to be downloaded first: 
##   Rscript scripts/source-00-state-and-territories.R.
## HOW TO RUN (from the repo root)
##   Rscript scripts/workflow-01-ATEM-mosaic.R

library(terra)
library(here)

main <- function() {
  input_dir <- here::here("data", "source-data")
  output_dir <- here::here("results", "output1-mosaic-best-candidates")
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

  source_files <- c(
    tas = file.path(input_dir, "id24034200", "TASVEG-xref-target.tiff"),
    nsw = file.path(input_dir, "id24398849", "NSWPCT-xref-target.tiff"),
    nt = file.path(input_dir, "id24462544", "ntveg-xref-target.tiff"),
    wa = file.path(input_dir, "id24207311", "DPIRD-xref-target.tiff"),
    qld = file.path(input_dir, "id24522284", "REDD-xref-target.tiff")#,
    # act = file.path(input_dir, "idACT_CONCEPT_ID", "ACT-xref-target.tiff")
  )

  missing_files <- source_files[!file.exists(source_files)]
  if (length(missing_files) > 0) {
    stop(
      "Required input raster(s) not found:\n",
      paste(missing_files, collapse = "\n"),
      call. = FALSE
    )
  }

  projected_files <- c(
    tas = file.path(output_dir, "TASVEG-xref-target.tiff"),
    nsw = file.path(output_dir, "NSWPCT-xref-target.tiff"),
    nt = file.path(output_dir, "NTVEG-xref-target.tiff")#,
    # act = file.path(output_dir, "ACT-xref-target.tiff")
  )

  for (state in names(projected_files)) {
    raster <- terra::rast(source_files[[state]])
    projected <- terra::project(
      raster,
      "EPSG:9473",
      method = "near",
      res = 90
    )
    terra::writeRaster(
      projected,
      projected_files[[state]],
      overwrite = TRUE
    )
  }

  # Keep this order: later rasters take priority where cells overlap.
  mosaic_files <- c(
    projected_files[["nsw"]],
    source_files[["wa"]],
    source_files[["qld"]],
    projected_files[["nt"]],
    projected_files[["tas"]]#,
    # projected_files[["act"]]
  )
  mosaic_rasters <- lapply(mosaic_files, terra::rast)

  temporary_mosaic <- tempfile(
    pattern = "ATEM-best-candidates-mosaic-",
    tmpdir = output_dir,
    fileext = ".tif"
  )
  on.exit(unlink(temporary_mosaic), add = TRUE)

  mosaic <- do.call(
    terra::mosaic,
    c(
      mosaic_rasters,
      list(
        fun = "last",
        resample = TRUE,
        method = "near",
        filename = temporary_mosaic,
        overwrite = TRUE
      )
    )
  )

  terra::writeRaster(
    mosaic,
    file.path(output_dir, "ATEM-best-candidates-mosaic.tif"),
    filetype = "COG",
    overwrite = TRUE
  )
}

main()
