#!/bin/bash

set -euo pipefail

# epsg_code <- "EPSG:9473" # Australian Albers

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

INPUT_DIR="$REPO_ROOT/data/source-data"
WORK_DIR="$REPO_ROOT/results/output1-mosaic-best-candidates"

mkdir -p "$WORK_DIR"

gdal pipeline ! read "$INPUT_DIR/id24034200/TASVEG-xref-target.tiff" ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write "$WORK_DIR/TASVEG-xref-target.tiff" --overwrite

gdal pipeline ! read "$INPUT_DIR/id24398849/NSWPCT-xref-target.tiff" ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write "$WORK_DIR/NSWPCT-xref-target.tiff" --overwrite

gdal pipeline ! read "$INPUT_DIR/id24462544/ntveg-xref-target.tiff" ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write "$WORK_DIR/NTVEG-xref-target.tiff" --overwrite

gdal pipeline ! read "$INPUT_DIR/id24603389/RCL-xref-target.tiff" ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write "$WORK_DIR/RCL-xref-target.tiff" --overwrite

gdal pipeline ! read "$INPUT_DIR/id24603461/PE-xref-target.tiff" ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write "$WORK_DIR/PE-xref-target.tiff" --overwrite

gdal pipeline ! read "$INPUT_DIR/id24660476/VIC_EVCveg-xref-target.tiff" ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write "$WORK_DIR/VIC_EVCveg-xref-target.tiff" --overwrite

gdal pipeline ! read "$INPUT_DIR/id25033822/ACT-xref-target.tiff" ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write "$WORK_DIR/ACT-xref-target.tiff" --overwrite

gdal raster mosaic --output-format COG --overwrite \
  "$WORK_DIR/RCL-xref-target.tiff" \
  "$INPUT_DIR/id24207311/DPIRD-xref-target.tiff" \
  "$WORK_DIR/VIC_EVCveg-xref-target.tiff" \
  "$WORK_DIR/NTVEG-xref-target.tiff" \
  "$WORK_DIR/NSWPCT-xref-target.tiff" \
  "$INPUT_DIR/id24522284/REDD-xref-target.tiff" \
  "$WORK_DIR/PE-xref-target.tiff" \
  "$WORK_DIR/ACT-xref-target.tiff" \
  "$WORK_DIR/TASVEG-xref-target.tiff" \
  "$WORK_DIR/ATEM-best-candidates-mosaic.tiff"

    #  \
    #  \
    #  \
    #  \
# gdal raster mosaic --output-format COG --creation-option BIGTIFF=YES *.tif mosaic.tif
