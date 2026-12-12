# README - `./scripts`

Run commands from the repository root. The main pipeline downloads source data, mosaics it, then derives the best-candidate outputs:

```sh
Rscript scripts/source-01-state-and-territories.R
bash scripts/workflow-01-ATEM-mosaic.sh
Rscript --vanilla scripts/workflow-02-ATEM-data.R
```

The download script requires `ZENODO_TOKEN`. Set it in the repository-root `.Renviron` file (see the placeholder file in this repository) or in the process environment. Run the command to execute the downloads from the repository root without `--vanilla`, so R loads the project `.Renviron`. The `.Renviron` file is ignored by Git.

The first workflow requires GDAL, and the R scripts require their R packages. If source data is already present and valid, skip the download step.

## Optional extant EFG product

This branch uses the mosaic plus an ALUM cross-reference raster produced outside this repository. `workflow-03-ATEM-layer.sh` currently expects it at `$HOME/proyectos/EIW/ALUM-XREF/results/output1-landuse-overlay/ALUM-xref-target.tiff`.

```sh
bash scripts/workflow-03-ATEM-layer.sh
Rscript --vanilla scripts/workflow-04-ATEM-ALUM.R
```

## Checksums and metadata

After generating all desired outputs, refresh `data/metadata/data-checksums.txt` and write the metadata for each product:

```sh
bash scripts/00_md5sum_checks.sh
Rscript --vanilla scripts/metadata-01-ATEM-best-candidate.R
# Optional, if you ran the extant EFG workflow:
Rscript --vanilla scripts/metadata-03-ATEM-ALUM-overlay.R
```

The checksum helper appends entries, so run it once after generating outputs; remove or replace stale/duplicate entries before rerunning. It uses `md5sum`, which may need an equivalent command on macOS. The metadata scripts expect their product files and matching checksums to exist.

`source-01-state-and-territories.R` downloads data; it is not the similarly named processing stage. `workflow-02-ATEM-data.R` is the processing step for the mosaic product.
