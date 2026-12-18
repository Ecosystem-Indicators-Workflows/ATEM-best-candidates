# README - `./scripts`

The shell scripts resolve repository inputs and outputs relative to their own location, so they can be launched from any working directory. The R scripts use `here` paths; run those from the repository root.

## Main best-candidate workflow

The shell mosaicking workflow requires the newer GDAL command-line interface and its Python bindings. Depending on local settings, you might want to activate a custom python environment using python, conda or another tool of your choice. See instructions at the end of this file. For later runs, just activate the environment again.

 To run the complete best-candidate workflow, including checksums, metadata, and rendering the output README, launch the executable runner from any directory:

```sh
./scripts/run-workflow.sh
```

The runner downloads source data only when required files are missing. The download script uses `ZENODO_TOKEN`; for that script, it does not use `--vanilla`, so R loads the repository-root `.Renviron`. If valid source data are already present, the download step is skipped.

The runner uses GDAL from the active Conda environment or `PATH`; if neither provides it, it looks for the named `atem-gdal` environment. To select a different installation, set `GDAL_BIN` to its executable path either in the `.Renviron` file or in the shell environment before running the workflow. `ALUM_XREF_TIFF`, pointing to the path of the ALUM cross-reference raster, is set in the shell environment or in `.Renviron`.

The equivalent individual commands, from the repository root, are:

```sh
Rscript scripts/source-01-state-and-territories.R
bash scripts/workflow-01-ATEM-mosaic.sh
Rscript --vanilla scripts/workflow-02-ATEM-data.R
bash scripts/00_md5sum_checks.sh
Rscript --vanilla scripts/metadata-01-ATEM-best-candidate.R
quarto render results/output1-mosaic-best-candidates/README.qmd
```

If valid source data is already present in `data/source-data`, skip the download command. The download script uses `ZENODO_TOKEN`; for that script, do not use `--vanilla`, so R loads the repository-root `.Renviron`.

The mosaic script uses temporary GDAL VRT wrappers to omit source color tables while preserving the original integer pixel values. The R processing script applies the shared EFG palette, including the project-specific T5.6 color, to the final raster.

When running `workflow-02-ATEM-data.R` from an R session such as Positron, that session may find an older GDAL bundled with GRASS before the Conda GDAL. If so, point `GDAL_BIN` at the Conda executable for that R process, for example:

```r
Sys.setenv(GDAL_BIN = file.path(Sys.getenv("HOME"), "miniconda3/envs/atem-gdal/bin/gdal"))
```

The script requires a GDAL CLI that supports `gdal raster edit --color-map` (GDAL 3.13 or later) and reports a clear error if the selected executable does not provide it.

## Extant EFG workflow

This workflow also needs an ALUM cross-reference raster generated outside this repository. Set its path in the shell environment or in `.Renviron` to include the optional extant workflow in the runner, e.g:

```sh
export ALUM_XREF_TIFF="/Users/elliotgould/Documents/GitHub/ALUM-XREF/results/output1-landuse-overlay/ALUM-xref-target.tiff"
./scripts/run-workflow.sh
```

When `ALUM_XREF_TIFF` is set, the runner executes the extant workflow, updates checksums and both metadata outputs, and renders both output READMEs. Alternatively, set `ALUM_XREF_TIFF` for just the runner command, for instance:

```sh
ALUM_XREF_TIFF="/Users/elliotgould/Documents/GitHub/ALUM-XREF/results/output1-landuse-overlay/ALUM-xref-target.tiff" ./scripts/run-workflow.sh
```

### Render the final output READMEs

```sh
quarto render results/output1-ATEM-best-candidates/README.qmd
quarto render results/output2-ATEM-extant/README.qmd
```

## External configuration and requirements

| Name | Where to define it | Used by |
| --- | --- | --- |
| `ZENODO_TOKEN` | Repository-root `.Renviron` as `ZENODO_TOKEN=...`, or in the environment that starts R | `source-01-state-and-territories.R`; required to download Zenodo data |
| `ALUM_XREF_TIFF` | Export in the shell, or assign inline before `bash scripts/workflow-03-ATEM-layer.sh`; use the path to the external raster | `workflow-03-ATEM-layer.sh`; required only for the optional extant workflow |

The repository-root `.Renviron` is ignored by Git. Create a `ZENODO_TOKEN` line in the file with your token and do not commit the file. `.Renviron` is an R configuration file; the shell workflow does not read it, so define `ALUM_XREF_TIFF` in the shell as shown above.

The shell workflows require GDAL tools on `PATH`. The checksum script uses `md5sum` where available or macOS `md5` otherwise, and rewrites `data/metadata/data-checksums.txt` with hashes for files under `data/source-data` and the immediate output subdirectories under `results`. Run it after producing outputs and before the matching metadata script.


## Python environments

### Using Conda

Create and activate its isolated Conda environment once:

```sh
conda create --name atem-gdal --channel conda-forge gdal
conda activate atem-gdal
gdal --version
```

### Using Python env



