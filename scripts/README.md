# README - `./scripts`

This folder contains all scripts needed to reproduce the workflow from input data preparation to output data creation. 

Instructions for running the workflow are included in the first section of this README. Additional instructions for configuration and requirements are included in the second section of this README. Instructions for data package upload to the data repository are included in the last section.

## 1. Running the workflow

> NOTE: These instructions assume that you are familiar with this workflow and have already configured all software, file paths and access tokens. If this is not the case, please check the second section of this README file

To run the complete best-candidate workflow, including checksums, metadata, and rendering the output README, launch the executable runner from any directory:

```sh
./scripts/run-workflow.sh
```

The runner downloads source data only when required files are missing. If valid source data are already present, the download step is skipped.

For modular, step by step approach, please see instructions below.

### Main best-candidate workflow

The equivalent individual commands to complete the workflow for the main best-candidate workflow (equivalent to pre-european or pre-clearing distributions), from the repository root, are:

```sh
# Download source data
Rscript scripts/source-00-state-and-territories.R
# prepare ATEM mosaic
bash scripts/workflow-01-ATEM-mosaic.sh
# prepara output data
Rscript scripts/workflow-02-ATEM-data.R
# update md5 sums
bash scripts/00_md5sum_checks.sh
# prepare output metadata
Rscript scripts/metadata-01-ATEM-best-candidate.R
# render output README
quarto render results/output1-mosaic-best-candidates/README.qmd
```

If valid source data is already present in `data/source-data`, skip the download command. 

The mosaic script uses temporary GDAL VRT wrappers to omit source color tables while preserving the original integer pixel values. The R processing script applies the shared EFG palette, including the project-specific T5.6 color, to the final raster.

### Extant EFG workflow

The equivalent individual commands to complete the workflow for the extant distribution of the best-candidate workflow, from the repository root, are:

```sh
# prepare ALUM overlay layer 
bash scripts/workflow-03-ATEM-layer.sh
# prepara output data
Rscript scripts/workflow-04-ATEM-ALUM.R
# update md5 sums
bash scripts/00_md5sum_checks.sh
# prepare output metadata
Rscript scripts/metadata-03-ATEM-ALUM-overlay.R
# render output README
quarto render results/output2-ATEM-extant/README.qmd
```

This workflow requires the outputs of the main workflow and access to the `ALUM-xref-target.tiff` file. See section below for configuration options.


## Dependencies, configuration and requirements

Both workflows have multiple requirements, dependencies and configuration options. Please check this section for general guidance. If you run into problems read carefully and consider these options before creating an issue or contacting the mantainers.

### Relative paths

The shell scripts resolve repository inputs and outputs relative to their own location, so they can be launched from any working directory. The R scripts use `here` paths; run those from the repository root.

### API token for zenodo downloads

The download script uses an API token stored as variable `ZENODO_TOKEN` in a local R configuration file that we name `.Renviron.local`. You can create this file by copying `.Renviron.required` to `.Renviron.local` and filling in the value for `ZENODO_TOKEN`. The repository-root `.Renviron.local` is ignored by Git. Do not commit the file. 

The R scripts will include a line to read this file explicitly:

`readRenviron(here::here(".Renviron.local"))`

### md5sums

The checksum script uses `md5sum` where available or macOS `md5` otherwise, and rewrites `data/metadata/data-checksums.txt` with hashes for files under `data/source-data` and the immediate output subdirectories under `results`. Run it after producing outputs and before the matching metadata script.

### GDAL libraries

The shell mosaicking script requires the newer GDAL command-line interface and its Python bindings. The scripts requires a GDAL CLI that supports `gdal raster edit --color-map` (GDAL 3.13 or later) and reports a clear error if the selected executable does not provide it.

You might run into errors if you have an older version of GDAL or if you have multiple versions in your path. Consider updating GDAL in your system or creating an environment with an updated version. If you have multiple versions in your path, you can declare a `GDAL_BIN` variable pointing at the appropriate version in one of your local environments.

Depending on local settings, you might want to activate a custom python environment using python, conda or another tool of your choice. Make sure the environment is activated before running the scripts.

**Using python venv**: In the project root you can create and activate the environment:

```sh
python3 -m venv .venv
source .venv/bin/activate
```

Make sure to upgrade the `pip` tool and install the packages required for the scripts

```sh
pip install --upgrade pip
pip install gdal libgdal
```

**Using Conda**: Create and activate its isolated Conda environment once:

```sh
conda create --name atem-gdal --channel conda-forge gdal
conda activate atem-gdal
gdal --version
```

**Using an environmental variable**: When running `workflow-02-ATEM-data.R` from an R session such as Positron, that session may find an older GDAL bundled with other libraries (e.g. GRASS) before the prefered GDAL path. If so, point `GDAL_BIN` at the intended executable for that R process, for example:

```r
Sys.setenv(GDAL_BIN = file.path(Sys.getenv("HOME"), "miniconda3/envs/atem-gdal/bin/gdal"))
```

The runner uses GDAL from the active Conda environment or `PATH`; if neither provides it, it looks for the named `atem-gdal` environment. To select a different installation, set `GDAL_BIN` to its executable path either in the `.Renviron` file or in the shell environment before running the workflow. 

### Access to ALUM overlay layer

The workflow for the extant distribution of the ecosystem functional groups needs an ALUM cross-reference raster generated outside this repository. Set its path in the shell environment or in `.Renviron` to include the optional extant workflow in the runner, e.g:

```sh
export ALUM_XREF_TIFF="/Users/elliotgould/Documents/GitHub/ALUM-XREF/results/output1-landuse-overlay/ALUM-xref-target.tiff"

./scripts/run-workflow.sh
```

Alternatively, set `ALUM_XREF_TIFF` for just the runner command, for instance:

```sh
ALUM_XREF_TIFF="/Users/elliotgould/Documents/GitHub/ALUM-XREF/results/output1-landuse-overlay/ALUM-xref-target.tiff" ./scripts/run-workflow.sh
```

When `ALUM_XREF_TIFF` is set, the runner executes the extant workflow, updates checksums and both metadata outputs, and renders both output READMEs. 

| Name | Where to define it | Used by |
| --- | --- | --- |
| `ZENODO_TOKEN` | Repository-root `.Renviron` as `ZENODO_TOKEN=...`, or in the environment that starts R | `source-01-state-and-territories.R`; required to download Zenodo data |
| `ALUM_XREF_TIFF` | Export in the shell, or assign inline before `bash scripts/workflow-03-ATEM-layer.sh`; use the path to the external raster | `workflow-03-ATEM-layer.sh`; required only for the optional extant workflow |

`.Renviron` is an R configuration file; the shell workflow does not read it, so define `ALUM_XREF_TIFF` in the shell as shown above.
