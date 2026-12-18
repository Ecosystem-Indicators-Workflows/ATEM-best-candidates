library(terra)
library(here)
library(geco)
library(dplyr)
library(readr)
library(tidyr)
library(ecoSynthesis)
library(foreign)
# library(fasterRaster)

# grassDir <- "/Applications/GRASS-8.5.app/Contents/Resources" # Mac OS
# faster(grassDir = grassDir)

#| label: Custom functions and options
source(here::here("scripts", "functions.R"))

gisdata_dir <- here::here("data/source-data")
out_dir <- here::here("results/output1-mosaic-best-candidates")
if (!dir.exists(out_dir)) {
  dir.create(out_dir, recursive = TRUE)
}

# input_files <- list.files(gisdata_dir, recursive = TRUE, full.names = TRUE)
# output_files <- c(
#   "ATEM-best-candidates-table.csv",
#   "ATEM-best-candidates-mosaic.tiff",
#   "IUCN-GET-pixel-lookup.csv",
#   "ATEM-best-candidates.clr",
#   "ATEM-best-candidates.qml",
#   "ATEM-best-candidates.tiff",
#   "ATEM-best-candidates.tiff.vat.dbf"
# )
# output_files <- file.path(out_dir, output_files)
# names(output_files) <- c(
#   "best_tbl_file",
#   "mosaic_tiff",
#   "efg_lookup_table",
#   "target_clr_table",
#   "target_qml_style",
#   "target_tiff",
#   "target_vat"
# )

out_dir <- here::here("results/output2-ATEM-extant")
if (!dir.exists(out_dir)) {
  dir.create(out_dir, recursive = TRUE)
}
gisdata1_dir <- here::here(
  "~/proyectos/EIW/ALUM-XREF/results/output1-landuse-overlay"
)
gisdata2_dir <- here::here("results/output1-mosaic-best-candidates")

input_files <- c(
  alum_tif = file.path(out_dir, "ALUM-xref-target-ATEM.tiff"),
  mosaic_tif = file.path(gisdata2_dir, "ATEM-best-candidates-mosaic.tiff")
)


output_files <- c(
  "IUCN-GET-pixel-lookup.csv",
  "ATEM-extant-EFG-target.clr",
  "ATEM-extant-EFG-target.qml",
  "ATEM-extant-EFG-target.tiff",
  "ATEM-extant-EFG-target.tiff.vat.dbf",
  "ATEM-extant-EFG-target-membmat-complete.csv"
)
output_files <- file.path(out_dir, output_files)
names(output_files) <- c(
  "efg_lookup_table",
  "target_clr_table",
  "target_qml_style",
  "target_tiff",
  "target_vat",
  "gea_memb_table"
)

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

## fast from fasterRaster
#  mosaic_raster <- fast(input_files["mosaic_tiff"])

A <- rast(input_files["mosaic_tif"])
B <- rast(input_files["alum_tif"])

Bp <- resample(B, A, method = "near")

out <- cover(Bp, A)

# keep only A extent/data footprint
# out <- mask(out, A)

pixel_counts <- freq(out)
print(pixel_counts)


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


ctab <- efg_info |>
  filter(EFG %in% efg_lookup_tbl$EFG) |>
  transmute(value = efg_pixel_value, color = efg_hex_code)
coltab(out) <- ctab

raster_attributes <- efg_lookup_tbl |>
  transmute(
    id = value,
    label = paste(EFG, efg_name, sep = " ")
  )
levels(out) <- as.data.frame(raster_attributes)


rast_metadata <- c(
  PROJECT = "Ecosystem Indicators Workflows",
  TITLE = "Australian Terrestrial Ecosystem Map, best candidate EFG",
  DESCRIPTION = "Mosaic of best candidate ecosystem functional group for Australia"
)

cat(sprintf(" metadata..."))
metags(out) <- rast_metadata

cat(sprintf(" write output..."))
writeRaster(
  out,
  output_files["target_tiff"],
  datatype = "INT1U",
  overwrite = TRUE
)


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

write.dbf(vat_data, file = output_files["target_vat"])


##
gea_membership_table <-
  efg_lookup_tbl |>
  transmute(
    crossref_date = format(Sys.time(), "%Y-%m-%d"),
    crossref_by = "Mark G. Tozer and David A. Keith",
    GET_vsn = "2.1",
    Source_ID = NA,
    data_id_code = NA,
    layer_id = NA,
    layer_name = basename(output_files["target_tiff"]),
    in_class_field_name = efg_name,
    in_class_value = value,
    in_class_description = "",
    in_class_description_detail = "",
    `0` = 0,
    EFG,
    val = 1
  ) |>
  pivot_wider(
    names_from = EFG,
    values_from = val,
    values_fill = 0
  ) |>
      mutate(
    `T5.1` = ifelse(`T5.6` == 1, yes = 0.51, no = `T5.1`),
    `T5.3` = ifelse(`T5.6` == 1, yes = 0.49, no = `T5.3`),
    `T5.6` = ifelse(`T5.6` == 1, yes = 0, no = `T5.6`)
  )


write_csv(gea_membership_table, output_files["gea_memb_table"], na = "")

cat(sprintf(" Done!\n\n"))
