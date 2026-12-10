#!/usr/bin/env bash
## workflow-01-ATEM-mosaic.sh
## Purpose: mosaic the state and territory best candidate EFG rasters into one
## Australian raster (ATEM), in EPSG:9473 at 90 m.

## INPUTS (data/source-data/, from source-00-state-and-territories.R)
##   id24034200/TASVEG-xref-target.tiff
##   id24398849/NSWPCT-xref-target.tiff
##   id24462544/ntveg-xref-target.tiff
##   id24207311/DPIRD-xref-target.tiff   (WA, already EPSG:9473)
##   id24522284/REDD-xref-target.tiff    (QLD, already EPSG:9473)
##   $ACT_DIR/ACT-xref-target.tiff       (EPSG:7855)

## WHAT IT DOES
##   1. reprojects TAS, NSW, NT and ACT to EPSG:9473, 90 m, nearest neighbour
##   2. mosaics all rasters; where rasters overlap the one listed last wins,
##      so ACT is listed after NSW (ACT sits inside NSW)

## OUTPUTS (results/output1-mosaic-best-candidates/)
##   <STATE>-xref-target.tiff            reprojected rasters
##   ATEM-best-candidates-mosaic.tif     mosaic (COG)

## HOW TO RUN (from the repo root)
##   Ensure that the Zenodo token is set in $HOME/.Renviron, e.g.:
##   ZENODO_TOKEN=12345678-1234-1234-123 otherwise the script will fail
##   Run chmod +x scripts/workflow-01-ATEM-mosaic.sh to make it executable, then run:
##   bash scripts/workflow-01-ATEM-mosaic.sh
##   then: Rscript scripts/workflow-02-ATEM-data.R

# Paths and config
# epsg_code <- "EPSG:9473" # Australian Albers

ZENODO_TOKEN=$(sed -n 's/^ZENODO_TOKEN=//p' "$HOME/.Renviron")
export ZENODO_TOKEN
echo $ZENODO_TOKEN

INPUT_DIR=data/source-data/
ACT_DIR=$INPUT_DIR/idACT_CONCEPT_ID # TODO: id + ACT-XREF Zenodo concept id
WORK_DIR=results/preliminaries
WORK_DIR=results/output1-mosaic-best-candidates

mkdir -p $WORK_DIR

gdal pipeline ! read $INPUT_DIR/id24034200/TASVEG-xref-target.tiff ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write $WORK_DIR/TASVEG-xref-target.tiff --overwrite

gdal pipeline ! read $INPUT_DIR/id24398849/NSWPCT-xref-target.tiff ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write $WORK_DIR/NSWPCT-xref-target.tiff --overwrite

gdal pipeline ! read $INPUT_DIR/id24462544/ntveg-xref-target.tiff ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write $WORK_DIR/NTVEG-xref-target.tiff --overwrite

gdal pipeline ! read $ACT_DIR/ACT-xref-target.tiff ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write $WORK_DIR/ACT-xref-target.tiff --overwrite


# ACT after NSW: last listed wins where rasters overlap
gdal raster mosaic --output-format COG $WORK_DIR/NSWPCT-xref-target.tiff $INPUT_DIR/id24207311/DPIRD-xref-target.tiff $INPUT_DIR/id24522284/REDD-xref-target.tiff $WORK_DIR/NTVEG-xref-target.tiff $WORK_DIR/TASVEG-xref-target.tiff $WORK_DIR/ACT-xref-target.tiff $WORK_DIR/ATEM-best-candidates-mosaic.tif

# gdal raster mosaic --output-format COG --creation-option BIGTIFF=YES *.tif mosaic.tif
