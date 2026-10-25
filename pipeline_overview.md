# E4Warning — Bird Habitat Suitability Pipeline

## Script overview

Run the scripts in this order (`scripts/`). HPC scripts have a `.slrm` file of the same step.

| Script | What it does | HPC |
|--------|-------------|-----|
| `00_config.R` / `00_config_hpc.R` | Shared settings, paths, `env_vars` table; sourced by all scripts (HPC version with `e4w/` paths) | No |
| `funcs.R` | Helper functions; sourced by `00_config.R` | No |
| `01_study_area.R` | Create `Europe.gpkg` from Natural Earth borders (run once) | No |
| `02_download_gbif.R` | Download GBIF occurrences for all Aves; requires GBIF credentials | No |
| `03a_build_exclusion_table.R` | Build `data/species_exclusion.rds`: flag hybrids and marine species. Run once locally before submitting 03b | No |
| `03b_prepare_occurrences.R` (+ `.slrm`) | Clip to study area, filter to `years_window`, spatially thin per species × month | Yes |
| `03c_finalise_exclusion_table.R` | Scan 03b output; add "too few records" flag to the exclusion table. Run after all 03b jobs | No |
| `04a_species_presence_months.R` | Months each species is present in Europe (`MigratorySpeciesDatabase.xlsx` + seasonal types of the global BirdLife file) | No |
| `04b_check_name_synonyms.R` | Fuzzy-match species 04a could not find in BirdLife / the database (synonym hints for `data/species_name_synonyms.csv`) | No |
| `05a_lulc_year.R` (+ `05a_lulc.slrm`) | Esri IO LULC land-cover shares per year; repairs files from the old 1/112° grid. `05a_lulc_year_fresh.R` (+ `05a_lulc_fresh.slrm`): same without the repair, for a run from scratch | Yes |
| `05b_era5_year.R` (+ `.slrm`) | ERA5-Land monthly temperature and precipitation | Yes |
| `05c_snow_year.R` (+ `.slrm`) | MODIS MOD10CM monthly snow cover | Yes |
| `05d_crop_ndvi_local.R` | Crop the older global NDVI files to the study extent and grid | No |
| `05e_ndvi_year.R` (+ `.slrm`) | MODIS MOD13A3 monthly NDVI via appeears | Yes |
| `05f_download_euhydro.R` | Download the EU-Hydro GeoPackage via the CLMS API (service key in your account) | No |
| `05g_check_downloads.R` (+ `.slrm`) | Check the files of 05a, 05b, 05c and 05e (missing, unreadable, wrong grid, …) | Yes / No |
| `05h_download_env.R` | Elevation (A), yearly NDVI mean/variation (D2), distance to water (E) and night lights (F) on the common 1/120° grid; runs after 05d/05e and 05f | No |
| `06_annotate_occurrences.R` (+ `06_annotate.slrm`) | Annotate each occurrence with the temporally nearest environmental layer | Yes |
| `07_sample_pseudoabsences.R` | Draw target-group background pseudo-absences; annotate with env | Yes |
| `08_build_prediction_layers.R` | Env rasters for three prediction sets: `avg`, `year_last_complete`, `year_running` | Yes |
| `09_fit_models.R` | Fit biomod2 ensemble (GAM, GBM, GLM, MAXNET, RF) per species × calendar month | Yes |
| `10a_clip_botw_to_europe.R` | Subset the global `BOTW_2025.gpkg` to the study species → `species/BOTW_2025_eu.gpkg` | No |
| `10b_check_range_coverage.R` | Diagnostic: % of records outside the BirdLife range per species, plus one map per species | No |
| `11_predict.R` | Project ensemble models onto the prediction layers; mask by BirdLife range + 500 km buffer; skip months absent from Europe | Yes |
| `12_evaluate.R` | Occurrence counts, model status, TSS/AUC/KAPPA metrics and map counts as CSVs and a diagnostic PDF | No |

Other files in `scripts/`: `install_hpc_packages.R`, `check_hpc_libs.R` (HPC container set-up), `presentation/` (figures for the slides), `v2/` (separate test pipeline). Superseded scripts are in `scripts_old/superseded_2026-10/`.

## Data flow

```
01 (study area) ------------------------------> Europe.gpkg
02 (GBIF download)
03a (exclusion table) -> 03b (prepare occurrences, HPC) -> 03c (finalise exclusion table)
04a (presence months) --------------------------> data/species_presence_months.rds
04b (name check)       [diagnostic -> species_name_synonyms.csv by hand]
05a-05e (land cover, ERA5, snow, NDVI, HPC) + 05f (EU-Hydro) -> 05g (check) -> 05h (static & derived layers)
       |                                                                  -> data/env/
       +--> 06 (annotate occurrences) --> 07 (pseudo-absences)
       +--> 08 (prediction layers)
                     09 (fit models) <------------ 06 + 07
10a (clip BOTW to study species) -------------> species/BOTW_2025_eu.gpkg
10b (range coverage check)  [diagnostic]
                     11 (predict) <--------------- 08 + 09 + 04a + 10a
                     12 (evaluate) <-------------- 03 + 09 + 11
```

## Environmental variables (19 core)

| # | Name | Temporal | Source | Script / section |
|---|------|----------|--------|---------------|
| 1 | `Temp` | monthly | ERA5-Land 2 m mean temperature | 05b |
| 2 | `Tmax` | monthly | not downloaded yet (absent from ERA5-Land monthly means; options: ERA5-Land daily statistics or E-OBS tx) | — |
| 3 | `Prec` | monthly | ERA5-Land total precipitation | 05b |
| 4 | `Snow` | monthly | MODIS MOD10CM snow cover | 05c |
| 5 | `NDVI` | monthly | MODIS MOD13A3 (older files cropped by 05d) | 05e |
| 6 | `NDVI_mean` | annual | mean NDVI of the valid months (computed) | 05h (D2) |
| 7 | `NDVI_var` | annual | seasonal NDVI variation (computed) | 05h (D2) |
| 8 | `LC_tree` | annual | Esri IO LULC tree share | 05a |
| 9 | `LC_crop` | annual | Esri IO LULC cropland share | 05a |
| 10 | `LC_grass` | annual | Esri IO LULC grassland/shrub share | 05a |
| 11 | `LC_built` | annual | Esri IO LULC built-up share | 05a |
| 12 | `LC_wetland` | annual | Esri IO LULC wetland share | 05a |
| 13 | `LC_bare` | annual | Esri IO LULC bare/rock share | 05a |
| 14 | `LC_water` | annual | Esri IO LULC open water share | 05a |
| 15 | `LC_heterogeneity` | annual | Shannon diversity of LC classes 8–14 (computed) | 05a (B2) |
| 16 | `CanopyH` | static | ETH global canopy height 2020 (Lang et al. 2023) | not set up (A2) |
| 17 | `Elev` | static | WorldClim 2.1 elevation | 05h (A) |
| 18 | `Dist_water` | static | EU-Hydro River Network Database v1.3 (CLMS API) | 05f + 05h (E) |
| 19 | `ALAN` | annual | VIIRS EOG VNL v2 annual night lights | 05h (F) |

## Credentials required

| Service | Credential | Used by |
|---------|-----------|---------|
| GBIF | `GBIF_USER`, `GBIF_PWD`, `GBIF_EMAIL` in `~/.Renviron` | `02_download_gbif.R` |
| Copernicus CDS (ERA5 Temp, Prec) | `ecmwfr_PAT` (CDS token) in `~/.Renviron`, see `05b_era5_year.R` header | `05b_era5_year.R` |
| NASA Earthdata (MODIS snow) | `~/.netrc` entry | `05c_snow_year.R` |
| NASA Earthdata (MODIS NDVI) | `APPEEARS_USER` in `~/.Renviron` | `05e_ndvi_year.R` |
| EU-Hydro (distance to water) | CLMS service key (`~/.clms/service_key.json` or `CLMS_SERVICE_KEY`) | `05f_download_euhydro.R`, then `05h_download_env.R` section E |
