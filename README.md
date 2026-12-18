

<!-- README.md is generated from README.qmd. Please edit that file -->

# ATEM-best-candidates

The Australian Terrestrial Ecosystems Map represents the spatial
distribution of ecosystem functional groups in Australia based on
spatial and conceptual synthesis of state-level datasets
cross-referenced to level 3 of the IUCN Global Ecosystem Typology.

> \*Note: This `README.md` is dynamically generated from
> [`README.qmd`](README.qmd) by inspecting the `codemeta.json` file.

## Code repository

**Version:** 0.1.3<br> **Release Date:** 2026-12-17<br> **Code
License:** <https://spdx.org/licenses/MIT.html><br> **Workflow
Repository:**
<https://github.com/Ecosystem-Indicators-Workflows/ATEM-best-candidates>

Authors responsible for the code in this repository:

- **José R. Ferrer-Paris** (ORCID: 0000-0002-9554-3395) Centre for
  Ecosystem Science, UNSW Sydney; IUCN Commission on Ecosystem
  Management
- **Elliot Gould** (ORCID: 0000-0002-6585-538X) Centre for Ecosystem
  Science, UNSW Sydney
- **Abhimanyu Raj Singh** (ORCID: 0000-0002-2279-7060) Centre for
  Ecosystem Science, UNSW Sydney; QCIF

Contributors of input data and scientific oversight:

- **Mark G. Tozer** (ORCID: 0000-0002-7373-0077) Centre for Ecosystem
  Science, UNSW Sydney
- **David A. Keith** (ORCID: 0000-0002-7627-4150) Centre for Ecosystem
  Science, UNSW Sydney; IUCN Commission on Ecosystem Management

## Related datasets

The code in this repository produces the following data packages:

**Extant distribution of Ecosystem Functional Groups of the IUCN Global
Ecosystem Typology in Australia: 90m Best-Candidate Spatial Dataset**:
Synthesis of cross-referencing products representing the extant
distribution of best-candidates Ecosystem Functional Groups of the IUCN
Global Ecosystem Typology in Australia.
<https://spdx.org/licenses/CC-BY-4.0.html><br>
[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.24671587.svg)](https://doi.org/10.5281/zenodo.24671587)<br><br>
**Australian Terrestrial Ecosystem Map: distribution of Ecosystem
Funcional Groups of the IUCN Global Ecosystem Typology (90m
Best-Candidate Spatial Dataset)**: Synthesis of cross-referencing
products representing the pre-clearing distribution of best-candidates
Ecosystem Functional Groups of the IUCN Global Ecosystem Typology in
Australia. <https://spdx.org/licenses/CC-BY-4.0.html><br> DRAFT in
preparation<br><br>

Please see the corresponding data repositories for full metadata,
including full list of authors and contributors for each data product.

------------------------------------------------------------------------

# Repository File Structure

| Folder | Content | Notes |
|----|----|----|
| `.fair/`, `.github/`, `fair/` | FAIR assessment |  |
| `assets/`, `docs/` | Documentation files |  |
| `data/` | All input data for the repository belongs under `/data/`, which consists of several sub-directories | The `data/source-data` directory is reserved for third party and heavy datasets and is ignored by Git. See `/data/README.md` for details. |
| `docs-src/` | Source of documentation files |  |
| `references/` | Contains all references in `bibtex` format. | Core bibliographic references are recorded in `references/main.bib`, including commented sections for main references and for software references. Case-study specifc references are to be recorded in `references/additional.bib`, including sections for data sources and other case-study specific references. |
| `results/` | All workflow outputs are written to the `./results/` directory, with each key output dataset in its own subdirectory. These outputs are uploaded to \<zenodo.org\> as separate data packages. | The `./results/` directory is ignored by Git, except for `README.qmd` and `LICENSE` files. |
| `scripts/` |  |  |
| `.gitignore`, `.Renviron.required` | runtime variables and other configuration files |  |
| `CITATION.cff`, `codemeta.json`, `LICENSE`, `README.md`, `README.qmd` | Metadata and READMEs |  |
