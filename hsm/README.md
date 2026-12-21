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
| `hsm/scripts/` | Current pipeline, one step per script |
| `hsm/data/` | Input data and intermediate data (made by the scripts), among them: |
| `hsm/data/gbif_occurrence_data_per_species_eu_2016_2025/` | GBIF records, one `.rds` per species (02) |
| `hsm/data/global_MOD13A3.061__1km_monthly_NDVI_filtered_eu/` | Monthly NDVI, MODIS MOD13A3 v061, 1 km, cropped to Europe, `YYYYMM01.tif` (05d, 05e) |
| `hsm/data/species/` | BirdLife range maps 2025 (`BOTW_2025.gpkg`; `BOTW_2025_eu.gpkg` from 10a) |
| `hsm/data/Europe.gpkg` | Study area polygon (01) |
| `hsm/local/OLD/` | Archive (only on your own machine): scripts from 2023 (Murat Biricik, `scripts_old/`), the old maps `keeper_HSM/`, the 2022 GBIF download; not used by the pipeline |
| `hsm/local/presentation/` | Output of the presentation scripts (`hsm/scripts/presentation/`) |
| `hsm/results/` | Models, evaluation, maps (made by the scripts) |

## Pipeline (`hsm/scripts/`)

All scripts are run from the top folder (`E4W/`), e.g. `Rscript hsm/scripts/02_download_gbif.R`; on the HPC from the parent of `e4w/` with the `.slrm` file of the step (see its header), where `e4w/` holds `scripts/`, `data/` and `results/` directly and `00_config_hpc.R` is used. The per-species steps can also be run for one species: `Rscript hsm/scripts/06_annotate_occurrences.R 5` (09 takes a slice of the species × months instead, see its header). A step skips output that already exists (`overwrite` in `00_config.R`).

Order: 01 → 02 → 03a → 03b → 03c → 04a → 04b → 05a–05i → 06 → 07a → 07b → 08 → 09 → 09b → 10a → 10b → 10c → 11a, 11b, 11c → 11d → 12.
The script table, data flow, variables and credentials are in [`docs/pipeline_overview.md`](docs/pipeline_overview.md).

## Differences from the 2023 scripts (`hsm/local/OLD/scripts_old/`)
- **Records keep their year.** Records and pseudo-absences take environmental values from the month and year they belong to, instead of long-term averages.
- **Pseudo-absences have dates,** drawn from the years of the records of the same month.
- **Three prediction sets per month** (average month, most recent complete year, running year) instead of one.
- **The year window is set by one number per run** (`year_running` in the configs; the 10 complete years follow from it) instead of years spread over the scripts.
- **The year window follows today's date** instead of fixed years.
- **The species split after the download is included** (missing in the old scripts).
- **MAXNET replaces MAXENT,** so no Java/maxent.jar is needed. It is left out when a model has only one input variable, because it fails then.
- **Months without a model are recorded with the reason** (`model_status.csv`).

## Current state and points to keep in mind
- **Predictor:** only NDVI is set up so far. Further variables (climate, land cover, elevation, …) are added as rows of `env_vars` in `00_config.R` once their files are in the project folder.
- **Records:** the GBIF data in the folder cover 2013–2022. With the current window (2016–2025) only 2016–2022 is used until `02_download_gbif.R` is run again.
- **NDVI ends 2025-05:** predictions for 2025 exist for January–May only, and none yet for 2026.
- **Missing NDVI:** about 12 % of records and more pseudo-absences have no NDVI value (water, coast, cells removed by the MODIS quality filter, e.g. snow in winter). These points are dropped in 06. Because snow-covered areas lose mostly pseudo-absences, winter models can be biased there.
- **Test run:** all steps have been run on 2 species (*Accipiter nisus*, *Erithacus rubecula*) with a test polygon (Switzerland). The full run needs `hsm/data/Europe.gpkg` and a cluster.
- **Software:** R with biomod2 (tested with 4.3.4.7), dplyr, gbm, maxnet, randomForest, rgbif, sf, spThin, terra.

