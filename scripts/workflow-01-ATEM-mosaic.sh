#!/bin/bash

set -euo pipefail

# epsg_code <- "EPSG:9473" # Australian Albers

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

INPUT_DIR="$REPO_ROOT/data/source-data"
WORK_DIR="$REPO_ROOT/results/output1-mosaic-best-candidates"
MOSAIC_INPUTS=(
  "$WORK_DIR/RCL-xref-target.tiff"
  "$INPUT_DIR/id24207311/DPIRD-xref-target.tiff"
  "$WORK_DIR/VIC_EVCveg-xref-target.tiff"
  "$WORK_DIR/NTVEG-xref-target.tiff"
  "$WORK_DIR/NSWPCT-xref-target.tiff"
  "$INPUT_DIR/id24522284/REDD-xref-target.tiff"
  "$WORK_DIR/PE-xref-target.tiff"
  "$WORK_DIR/ACT-xref-target.tiff"
  "$WORK_DIR/TASVEG-xref-target.tiff"
)

mkdir -p "$WORK_DIR"

gdal pipeline ! read "$INPUT_DIR/id24034200/TASVEG-xref-target.tiff" ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write "$WORK_DIR/TASVEG-xref-target.tiff" --overwrite

gdal pipeline ! read "$INPUT_DIR/id24398849/NSWPCT-xref-target.tiff" ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write "$WORK_DIR/NSWPCT-xref-target.tiff" --overwrite

gdal pipeline ! read "$INPUT_DIR/id24462544/ntveg-xref-target.tiff" ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write "$WORK_DIR/NTVEG-xref-target.tiff" --overwrite

gdal pipeline ! read "$INPUT_DIR/id24603389/RCL-xref-target.tiff" ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write "$WORK_DIR/RCL-xref-target.tiff" --overwrite

gdal pipeline ! read "$INPUT_DIR/id24603461/PE-xref-target.tiff" ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write "$WORK_DIR/PE-xref-target.tiff" --overwrite

gdal pipeline ! read "$INPUT_DIR/id24660476/VIC_EVCveg-xref-target.tiff" ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write "$WORK_DIR/VIC_EVCveg-xref-target.tiff" --overwrite

gdal pipeline ! read "$INPUT_DIR/id25033822/ACT-xref-target.tiff" ! reproject --dst-crs EPSG:9473 --resampling nearest --resolution 90,90 ! write "$WORK_DIR/ACT-xref-target.tiff" --overwrite

VRT_DIR="$(mktemp -d "$WORK_DIR/.mosaic-inputs.XXXXXX")"
trap 'rm -rf "$VRT_DIR"' EXIT

python - "$VRT_DIR" "${MOSAIC_INPUTS[@]}" <<'PY'
import sys
from pathlib import Path
from xml.etree import ElementTree

from osgeo import gdal

gdal.UseExceptions()

vrt_dir = Path(sys.argv[1])
vrt_paths = []
for index, source_path in enumerate(sys.argv[2:]):
    vrt_path = vrt_dir / f"input-{index}.vrt"
    dataset = gdal.Translate(str(vrt_path), source_path, format="VRT")
    if dataset is None:
        raise RuntimeError(f"Could not create VRT for {source_path}")
    dataset = None

    tree = ElementTree.parse(vrt_path)
    parents = {child: parent for parent in tree.iter() for child in parent}
    for color_table in tree.findall(".//ColorTable"):
        parents[color_table].remove(color_table)
    for color_interp in tree.findall(".//ColorInterp"):
        if color_interp.text == "Palette":
            color_interp.text = "Undefined"
    tree.write(vrt_path, encoding="UTF-8", xml_declaration=True)

    check = gdal.Open(str(vrt_path))
    if check is None or check.GetRasterBand(1).GetColorTable() is not None:
        raise RuntimeError(f"Could not remove color table from {source_path}")
    check = None
    vrt_paths.append(vrt_path)

(vrt_dir / "input-list.txt").write_text(
    "".join(f"{path}\n" for path in vrt_paths),
    encoding="utf-8",
)
PY

MOSAIC_VRTS=()
while IFS= read -r vrt_path; do
  MOSAIC_VRTS+=("$vrt_path")
done < "$VRT_DIR/input-list.txt"

gdal raster mosaic --output-format COG --overwrite \
  "${MOSAIC_VRTS[@]}" \
  "$WORK_DIR/ATEM-best-candidates-mosaic.tiff"

    #  \
    #  \
    #  \
    #  \
# gdal raster mosaic --output-format COG --creation-option BIGTIFF=YES *.tiff mosaic.tiff
