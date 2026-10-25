# Habitat suitability of European birds by month

## Aim
Habitat suitability models for every bird species in Europe (see `CLAUDE.md`):
- based on the last 10 complete years of GBIF bird records
- every record is annotated with the environmental layer closest in time
- predictions for each month as:
  - an average month (e.g. an average January)
  - each month of the most recent complete year
  - each month of the running year for which data are available

## Folders

| Folder | Content |
|---|---|
| `scripts/` | Current pipeline, one step per script |
| `scripts_old/` | Scripts from 2023 (Murat Biricik), kept for reference |
| `gbif_ocurrence_data_per_species_all_eu/` | GBIF records, one `.rds` per species (2013–2022) |
| `global_MOD13A3.061__1km_monthly_NDVI_filtered/` | Monthly NDVI, MODIS MOD13A3 v061, 1 km, `YYYYMM01.tif` |
| `Europe.gpkg` | Study area polygon (**to be added**) |
| `data/` | Intermediate data (made by the scripts) |
| `results/` | Models, evaluation, maps (made by the scripts) |

## Pipeline (`scripts/`)

All scripts are run from the project folder, e.g. `Rscript scripts/02_download_gbif.R`; on the HPC from the parent of `e4w/` with the `.slrm` file of the step (see its header). The per-species steps can also be run for one species: `Rscript scripts/09_fit_models.R 5`. A step skips output that already exists (`overwrite` in `00_config.R`).

Order: 01 → 02 → 03a → 03b → 03c → 04a → 04b → 05a–05h → 06 → 07 → 08 → 09 → 10a → 10b → 11 → 12.
The script table, data flow, variables and credentials are in [`pipeline_overview.md`](pipeline_overview.md).

## Differences from the 2023 scripts (`scripts_old/`)
- **Records keep their year.** Records and pseudo-absences take environmental values from the month and year they belong to, instead of long-term averages.
- **Pseudo-absences have dates,** drawn from the years of the records of the same month.
- **Three prediction sets per month** (average month, most recent complete year, running year) instead of one.
- **The PCA is computed once on the model data,** and its transformation is applied to every set of prediction layers. The old scripts ran a new PCA on the rasters.
- **The year window follows today's date** instead of fixed years.
- **The species split after the download is included** (missing in the old scripts).
- **MAXNET replaces MAXENT,** so no Java/maxent.jar is needed. It is left out when a model has only one input variable, because it fails then.
- **Months without a model are recorded with the reason** (`model_status.csv`).

## Current state and points to keep in mind
- **Predictor:** only NDVI is set up so far. Further variables (climate, land cover, elevation, …) are added as rows of `env_vars` in `00_config.R` once their files are in the project folder.
- **Records:** the GBIF data in the folder cover 2013–2022. With the current window (2016–2025) only 2016–2022 is used until `02_download_gbif.R` is run again.
- **NDVI ends 2025-05:** predictions for 2025 exist for January–May only, and none yet for 2026.
- **Missing NDVI:** about 12 % of records and more pseudo-absences have no NDVI value (water, coast, cells removed by the MODIS quality filter, e.g. snow in winter). These points are dropped in 06. Because snow-covered areas lose mostly pseudo-absences, winter models can be biased there.
- **Test run:** all steps have been run on 2 species (*Accipiter nisus*, *Erithacus rubecula*) with a test polygon (Switzerland). The full run needs `Europe.gpkg` and a cluster.
- **Software:** R with biomod2 (tested with 4.3.4.7), dplyr, gbm, maxnet, randomForest, rgbif, sf, spThin, terra.
=======
# E4W_WP5
work in progress of all the scripts used in the calculation of habitat suitabiliy of birds at a european scale

