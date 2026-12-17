#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

SRC_PRE="$REPO_ROOT/results/output1-mosaic-best-candidates/ATEM-best-candidates-mosaic.tiff"
ALUM_XREF_TIFF="${ALUM_XREF_TIFF:?Set ALUM_XREF_TIFF to the path of the ALUM cross-reference raster}"
TGT_LUL="$REPO_ROOT/results/output2-ATEM-extant/ALUM-xref-target-ATEM.tiff"

if [[ ! -f "$SRC_PRE" ]]; then
  printf 'Required mosaic raster not found: %s\n' "$SRC_PRE" >&2
  exit 1
fi
if [[ ! -f "$ALUM_XREF_TIFF" ]]; then
  printf 'ALUM cross-reference raster not found: %s\n' "$ALUM_XREF_TIFF" >&2
  exit 1
fi

mkdir -p "$(dirname "$TGT_LUL")"

gdalinfo "$SRC_PRE" | grep -E "Size is|Pixel Size|NoData"
gdalinfo "$ALUM_XREF_TIFF" | grep -E "Size is|Pixel Size|NoData"

GRID="$(gdalinfo -json "$SRC_PRE" | python3 -c '
import json
import sys

info = json.load(sys.stdin)
x_origin, x_resolution, x_rotation, y_origin, y_rotation, y_resolution = info["geoTransform"]
if x_rotation != 0 or y_rotation != 0 or x_resolution <= 0 or y_resolution >= 0:
    raise SystemExit("Expected a north-up raster with positive x and negative y resolution")

width, height = info["size"]
xmin = x_origin
ymax = y_origin
xmax = xmin + width * x_resolution
ymin = ymax + height * y_resolution
print(xmin, ymin, xmax, ymax, width, height)
')"
read -r XMIN YMIN XMAX YMAX WIDTH HEIGHT <<< "$GRID"

gdalwarp \
  -t_srs "$(gdalsrsinfo -o wkt "$SRC_PRE")" \
  -te "$XMIN" "$YMIN" "$XMAX" "$YMAX" \
  -ts "$WIDTH" "$HEIGHT" \
  -r near \
  -dstnodata 255 \
  -overwrite \
  "$ALUM_XREF_TIFF" "$TGT_LUL"


#  gdalwarp \
#   -t_srs "$(gdalsrsinfo -o wkt $SRC_PRE)" \
#   -tr $(gdalinfo $SRC_PRE | awk -F'[(), ]+' '/Pixel Size/ {print $4,$5}') \
#   -te $(gdalinfo $SRC_PRE | awk '
#       /Upper Left/ {gsub(/[(),]/,""); xmin=$3; ymax=$4}
#       /Lower Right/ {gsub(/[(),]/,""); xmax=$3; ymin=$4}
#       END{print xmin,ymin,xmax,ymax}
#     ') \
#   -tap \
#   -r near \
#   -dstnodata 255 \
#   $SRC_PRE $TGT_PRE

# gdal raster reproject \
#   --like $SRC_PRE \
#   --resampling near \
#   --input $SCR_LUL \
#   --output $TGT_LUL

# gdal_calc.py \
#   -A $TGT_PRE \
#   -B $TGT_LUL \
#   --outfile=$TGT_COMB \
#   --calc="where(A==255,255,where(B==255,A,B))" \
#   --NoDataValue=255

# gdal raster calc \
#   -i "A=$TGT_PRE" \
#   -i "B=$TGT_LUL" \
#   -o "$TGT_COMB" \
#   --calc "A == 255 ? 255 : (B == 255 ? A : B)" \
#   --overwrite