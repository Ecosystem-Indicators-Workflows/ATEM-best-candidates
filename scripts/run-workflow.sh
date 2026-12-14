#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CALLER_DIR="$PWD"

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  cat <<'USAGE'
Run the ATEM best-candidate workflow from any working directory:
  scripts/run-workflow.sh

Set ALUM_XREF_TIFF to also run the optional extant EFG workflow.
Source data are downloaded only when required inputs are missing.
USAGE
  exit 0
fi

if [[ "$#" -gt 0 ]]; then
  printf 'Unexpected argument: %s\nUse --help for usage.\n' "$1" >&2
  exit 2
fi

cd "$REPO_ROOT"

if [[ -n "${GDAL_BIN:-}" ]]; then
  if [[ "$GDAL_BIN" != */* ]]; then
    GDAL_BIN="$(command -v "$GDAL_BIN" || true)"
  fi
elif [[ -n "${CONDA_PREFIX:-}" && -x "$CONDA_PREFIX/bin/gdal" ]]; then
  GDAL_BIN="$CONDA_PREFIX/bin/gdal"
elif command -v gdal >/dev/null 2>&1; then
  GDAL_BIN="$(command -v gdal)"
elif command -v conda >/dev/null 2>&1; then
  if GDAL_ENV_PREFIX="$(
    conda run --no-capture-output -n atem-gdal \
      python -c 'import sys; print(sys.prefix)' 2>/dev/null
  )" && [[ -x "$GDAL_ENV_PREFIX/bin/gdal" ]]; then
    GDAL_BIN="$GDAL_ENV_PREFIX/bin/gdal"
  fi
fi

if [[ -z "${GDAL_BIN:-}" || ! -x "$GDAL_BIN" ]]; then
  printf 'GDAL CLI not found. Activate the atem-gdal Conda environment or set GDAL_BIN to its executable.\n' >&2
  exit 1
fi

export GDAL_BIN
PATH="$(dirname "$GDAL_BIN"):$PATH"
export PATH

require_command() {
  if ! command -v "$1" >/dev/null 2>&1; then
    printf 'Required command not found on PATH: %s\n' "$1" >&2
    exit 1
  fi
}

require_command Rscript
require_command gdal
require_command python3
require_command quarto

if ! GDAL_EDIT_HELP="$("$GDAL_BIN" raster edit --help 2>&1)"; then
  printf 'Could not inspect the GDAL raster edit command. Activate the atem-gdal environment.\n' >&2
  exit 1
fi
if [[ "$GDAL_EDIT_HELP" != *"--color-map"* ]]; then
  printf 'GDAL must support `gdal raster edit --color-map` (GDAL 3.13 or later).\n' >&2
  exit 1
fi
if ! python3 -c 'from osgeo import gdal' >/dev/null 2>&1; then
  printf 'The Python bindings for GDAL are unavailable to python3. Activate the atem-gdal environment.\n' >&2
  exit 1
fi

if [[ -n "${ALUM_XREF_TIFF:-}" ]]; then
  if [[ "$ALUM_XREF_TIFF" != /* ]]; then
    ALUM_XREF_TIFF="$CALLER_DIR/$ALUM_XREF_TIFF"
    export ALUM_XREF_TIFF
  fi
  if [[ ! -f "$ALUM_XREF_TIFF" ]]; then
    printf 'ALUM cross-reference raster not found: %s\n' "$ALUM_XREF_TIFF" >&2
    exit 1
  fi
  require_command gdalinfo
  require_command gdalwarp
  require_command gdalsrsinfo
fi

source_data_complete() {
  local source_dir="$REPO_ROOT/data/source-data"
  local path
  local best_candidate_count
  local required_rasters=(
    "id24034200/TASVEG-xref-target.tiff"
    "id24398849/NSWPCT-xref-target.tiff"
    "id24462544/ntveg-xref-target.tiff"
    "id24603389/RCL-xref-target.tiff"
    "id24603461/PE-xref-target.tiff"
    "id24660476/VIC_EVCveg-xref-target.tiff"
    "id25033822/ACT-xref-target.tiff"
    "id24207311/DPIRD-xref-target.tiff"
    "id24522284/REDD-xref-target.tiff"
  )

  [[ -d "$source_dir" ]] || return 1
  for path in "${required_rasters[@]}"; do
    [[ -f "$source_dir/$path" ]] || return 1
  done

  best_candidate_count="$(
    find "$source_dir" -type f -name '*-best-candidate.csv' -print |
      awk 'END { print NR + 0 }'
  )"
  (( best_candidate_count >= 9 ))
}

if source_data_complete; then
  printf 'Using existing source data in data/source-data.\n'
else
  printf 'Required source data are missing; downloading source data.\n'
  Rscript scripts/source-01-state-and-territories.R
  if ! source_data_complete; then
    printf 'Source-data download finished, but required workflow inputs are still missing.\n' >&2
    exit 1
  fi
fi

printf '\nRunning the best-candidate workflow.\n'
bash scripts/workflow-01-ATEM-mosaic.sh
Rscript --vanilla scripts/workflow-02-ATEM-data.R

if [[ -n "${ALUM_XREF_TIFF:-}" ]]; then
  printf '\nRunning the optional extant EFG workflow.\n'
  bash scripts/workflow-03-ATEM-layer.sh
  Rscript --vanilla scripts/workflow-04-ATEM-ALUM.R
fi

printf '\nUpdating checksums and metadata.\n'
bash scripts/00_md5sum_checks.sh
Rscript --vanilla scripts/metadata-01-ATEM-best-candidate.R
if [[ -n "${ALUM_XREF_TIFF:-}" ]]; then
  Rscript --vanilla scripts/metadata-03-ATEM-ALUM-overlay.R
fi

printf '\nRendering output documentation.\n'
quarto render results/output1-mosaic-best-candidates/README.qmd
if [[ -n "${ALUM_XREF_TIFF:-}" ]]; then
  quarto render results/output2-ATEM-extant/README.qmd
fi

printf '\nATEM workflow completed successfully.\n'
