## workflow-02-ATEM-data.R
## Purpose: best candidate EFG table for Australia (all states and territories)
## and the styled ATEM raster (colour table, QGIS style, attribute table).

## INPUTS
##   data/source-data/id*/*best-candidate.csv   one per state/territory
##     (TAS, WA, NSW, NT, QLD by position; ACT by file name)
##   results/output1-mosaic-best-candidates/ATEM-best-candidates-mosaic.tif
##     (from workflow-01-ATEM-mosaic.sh)
##   GRASS 8.5 (for fasterRaster), geco EFG pixel values and colours

## WHAT IT DOES
##   1. reads each best candidate table into one table (best_AUS) and prints
##      EFG counts per state and the support summary
##      ACT has no `eligible` column: "Modified or derived" units are not eligible
##   2. counts pixels per EFG in the mosaic
##   3. writes the EFG pixel lookup, colour table, QGIS style, styled raster
##      and value attribute table

## OUTPUTS (results/output1-mosaic-best-candidates/)
##   IUCN-GET-pixel-lookup.csv          EFGs, pixel value, count, colour
##   ATEM-best-candidates.tif           styled raster (INT1U)
##   ATEM-best-candidates.clr / .qml    colour table / QGIS style
##   ATEM-best-candidates.tif.vat.dbf   value attribute table

## HOW TO RUN (from the repo root)
##   Rscript scripts/workflow-02-ATEM-data.R

library(terra)
library(here)
library(geco)
library(dplyr)
library(readr)
library(tidyr)
library(ecoSynthesis)
library(fasterRaster)

grassDir <- "/Applications/GRASS-8.5.app/Contents/Resources" # Mac OS
faster(grassDir = grassDir) # extra args: cores = 8, memory = 20480

#| label: Custom functions and options
source(here::here("scripts", "functions.R"))

if (!dir.exists(out_dir)) {
  dir.create(out_dir, recursive = TRUE)
}

input_files <- list.files(gisdata_dir, recursive = TRUE, full.names = TRUE)
output_files <- c(
  "ATEM-best-candidates-table.csv",
  "ATEM-best-candidates-mosaic.tiff",
  "IUCN-GET-pixel-lookup.csv",
  "ATEM-best-candidates.clr",
  "ATEM-best-candidates.qml",
  "ATEM-best-candidates.tiff",
  "ATEM-best-candidates.tiff.vat.dbf"
)
output_files <- file.path(out_dir, output_files)
names(output_files) <- c(
  "best_tbl_file",
  "mosaic_tiff",
  "efg_lookup_table",
  "target_clr_table",
  "target_qml_style",
  "target_tiff",
  "target_vat"
)


best_tbls <- grep("best-candidate.csv", input_files, value = TRUE)


best_TAS <- read_csv(best_tbls[1]) |>
  transmute(
    state = "TAS",
    source_class = "Vegetation Communities",
    source_id = VEGCODE,
    source_desc = VEGCODE_D,
    eligible,
    target_id = EFG,
    target_desc = efg_name,
    round,
    total_interp,
    prop_memb,
    total_memb,
    supporting
  )


best_WA <- read_csv(best_tbls[2]) |>
  transmute(
    state = "WA",
    source_class = "System-Association",
    source_id = as.character(`System-Association Code`),
    source_desc = `Original Association Description`,
    eligible,
    target_id = EFG,
    target_desc = efg_name,
    round,
    total_interp,
    prop_memb,
    total_memb,
    supporting
  )

best_NSW <- read_csv(best_tbls[3]) |>
  transmute(
    state = "NSW",
    source_class = "Plant Community Type",
    source_id = as.character(PCTID),
    source_desc = PCTName,
    eligible,
    target_id = EFG,
    target_desc = efg_name,
    round,
    total_interp,
    prop_memb,
    total_memb,
    supporting
  )

best_NT <- read_csv(best_tbls[4]) |>
  transmute(
    state = "NT",
    source_class = "Map unit",
    source_id = as.character(MAPUNIT),
    source_desc = ENV_DESC,
    eligible,
    target_id = EFG,
    target_desc = efg_name,
    round,
    total_interp,
    prop_memb,
    total_memb,
    supporting
  )

best_QLD <- read_csv(best_tbls[5]) |>
  transmute(
    state = "QLD",
    source_class = "Regional Ecosystems",
    source_id = re_name,
    source_desc = SHORT_DESCRIPTION,
    eligible = mapped,
    target_id = EFG,
    target_desc = efg_name,
    round,
    total_interp,
    prop_memb,
    total_memb,
    supporting
  )


best_SA1 <- read_csv(best_tbls[6]) |>
  transmute(
    state = "SA",
    source_class = "Map units",
    source_id = as.character(rclNum),
    source_desc = clustLabel,
    eligible = on_map,
    target_id = EFG,
    target_desc = efg_name,
    round,
    total_interp,
    prop_memb,
    total_memb,
    supporting
  )


best_SA2 <- read_csv(best_tbls[7]) |>
  transmute(
    state = "SA",
    source_class = "Veg units",
    source_id = PE_VEG_ID,
    source_desc = PEVEG_DESCRIPTION,
    eligible = on_map,
    target_id = EFG,
    target_desc = efg_name,
    round,
    total_interp,
    prop_memb,
    total_memb,
    supporting
  )

best_VIC <- read_csv(best_tbls[8]) |>
  transmute(
    state = "VIC",
    source_class = "EVC",
    source_id = as.character(Zone),
    source_desc = EVCName,
    eligible,
    target_id = EFG,
    target_desc = efg_name,
    round,
    total_interp,
    prop_memb,
    total_memb,
    supporting
  )


best_ACT <- read_csv(best_tbls[9]) |>
  transmute(
    state = "ACT",
    source_class = "Vegetation community",
    source_id = umcID,
    source_desc = vegCommunity,
    eligible = class != "Modified or derived",
    target_id = EFG,
    target_desc = efg_name,
    round,
    total_interp,
    prop_memb,
    total_memb,
    supporting
  )

best_AUS <- bind_rows(
  best_NSW,
  best_NT,
  best_QLD,
  best_TAS,
  best_WA,
  best_SA1,
  best_SA2,
  best_VIC,
  best_ACT
)

write_csv(best_AUS, file = output_files["best_tbl_file"])

antropogenic <- IUCN_GET_LUT |> filter(biome_id %in% c("T7", "F3", "MT3", "M4"))


t5_6_info <- tibble(
  EFG = "T5.6",
  efg_name = "Semi-arid woodlands",
  efg_pixel_value = 35,
  efg_hex_code = "#EEB4B4",
  efg_rgb_code = "238,180,180"
) #rosybronw2

efg_info <- geco::geco_efg_data() |>
  dplyr::select(
    efg_code,
    efg_name,
    efg_pixel_value,
    efg_hex_code,
    efg_rgb_code
  ) |>
  dplyr::rename("EFG" = "efg_code") |>
  dplyr::bind_rows(t5_6_info) |>
  dplyr::arrange(efg_pixel_value)

efg_info |> dplyr::filter(EFG %in% antropogenic$efg_id)

exclude_pixels <- efg_info |>
  dplyr::filter(EFG %in% antropogenic$efg_id) |>
  pull(efg_pixel_value)

## fast from fasterRaster
mosaic_raster <- fast(output_files["mosaic_tiff"], rastOrVect = "rast")

mask_raster <- mosaic_raster %in% exclude_pixels

target_raster <- mask(mosaic_raster, mask_raster, maskvalue = 0)
target_raster <- as.int(target_raster)


pixel_counts <- freq(target_raster)
print(pixel_counts) # data.table object


# pixel_counts$Value <- as.numeric(as.character(pixel_counts$Value))

efg_lookup_tbl <- pixel_counts |>
  left_join(efg_info, by = c("value" = "efg_pixel_value"))


#' ## Step 4 Outputs

write_csv(efg_lookup_tbl, output_files["efg_lookup_table"], na = "")

#' Export colour file

clr_lines <- efg_lookup_tbl |>
  tidyr::separate(efg_rgb_code, into = c("R", "G", "B"), sep = ",") |>
  transmute(
    line = sprintf(
      "%d %s %s %s 255 %s %s",
      value,
      R,
      G,
      B,
      EFG,
      efg_name
    )
  ) |>
  pull(line)

writeLines(clr_lines, output_files["target_clr_table"])

### Export style file

qml_entries <- efg_lookup_tbl |>
  transmute(
    entry = sprintf(
      '        <paletteEntry value="%d" color="%s" alpha="255" label="%s %s"/>',
      value,
      efg_hex_code,
      EFG,
      efg_name
    )
  ) |>
  pull(entry)

writeLines(qml_lines(qml_entries), output_files["target_qml_style"])


raster_attributes <- efg_lookup_tbl |>
  transmute(
    id = value,
    label = paste(EFG, efg_name, sep = " ")
  )
levels(target_raster) <- as.data.frame(raster_attributes)


# rast_metadata <- c(
#   PROJECT = "Ecosystem Indicators Workflows",
#   TITLE = "Australian Terrestrial Ecosystem Map, best candidate EFG",
#   DESCRIPTION = "Mosaic of best candidate ecosystem functional group for Australia"
# )

# cat(sprintf(" metadata..."))
# metags(target_raster) <- rast_metadata

cat(sprintf(" write output..."))
writeRaster(
  target_raster,
  output_files["target_tiff"],
  datatype = "integer",
  overwrite = TRUE
)

gdal_bin <- Sys.getenv("GDAL_BIN", unset = "")
conda_gdal_bin <- file.path(Sys.getenv("CONDA_PREFIX"), "bin", "gdal")
if (!nzchar(gdal_bin) && nzchar(Sys.getenv("CONDA_PREFIX")) &&
    file.exists(conda_gdal_bin)) {
  gdal_bin <- conda_gdal_bin
}
if (!nzchar(gdal_bin)) {
  gdal_bin <- unname(Sys.which("gdal"))
}
if (!nzchar(gdal_bin)) {
  stop(
    "GDAL CLI not found. Set GDAL_BIN to the GDAL 3.13+ executable.",
    call. = FALSE
  )
}

gdal_edit_help <- system2(
  gdal_bin,
  args = c("raster", "edit", "--help"),
  stdout = TRUE,
  stderr = TRUE
)
if (!any(grepl("--color-map", gdal_edit_help, fixed = TRUE))) {
  stop(
    "The GDAL CLI found at `",
    gdal_bin,
    "` does not support `gdal raster edit --color-map`. ",
    "Set GDAL_BIN to the GDAL 3.13+ executable, such as ",
    "`$CONDA_PREFIX/bin/gdal`.",
    call. = FALSE
  )
}

color_table_status <- system2(
  gdal_bin,
  args = c(
    "raster",
    "edit",
    "--color-map",
    shQuote(unname(output_files["target_clr_table"])),
    shQuote(unname(output_files["target_tiff"]))
  )
)
if (!identical(color_table_status, 0L)) {
  stop("GDAL could not apply the color table to the output raster.")
}

### Export value attribute table AFTER creating the raster, otherwise it will be deleted

vat_data <- efg_lookup_tbl |>
  tidyr::separate(efg_rgb_code, into = c("Red", "Green", "Blue"), sep = ",") |>
  transmute(
    Value = value,
    Count = count,
    Class = paste(EFG, efg_name, sep = " "),
    Red,
    Green,
    Blue,
    Alpha = 255,
    Color = efg_hex_code
  ) |>
  as.data.frame()

library(foreign)
write.dbf(vat_data, file = output_files["target_vat"])

cat(sprintf(" Done!\n\n"))
