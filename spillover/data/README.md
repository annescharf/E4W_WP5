# `spillover/data/` — every input the spillover chain reads

One level, one folder per source, nothing else: this is the folder that goes to
Globus. A default run reads nothing outside it — not even from `hsm/` (the one
exception is noted at the bottom). Paths are set in
`spillover/scripts/00_settings.R`; change them there, not in a script.

Sizes measured 2026-12-22.

| Folder | Size | What it is | Where it comes from | Read by |
|---|---|---|---|---|
| `kernels/` | 1.1 GB | fitted daily-distance kernels for **191 species**: `Studies/{Genus_species}/7_migration/3_active_moves_cleaned.csv` (the raw daily steps, km, lon/lat) and `Studies/{Genus_species}/9_distance_fits/*.csv` (fit parameters and LOO comparison, for maximum and median distance, with and without the NSD migration filter). Also `hsm_species_list_birdlife.csv` and `Plots/` | by Nina (WP5), delivered 2026-12-17; fitted from tracking data | 02 (the folder listing), 04, 05, 06 and 07 |
| `abundance/` | 277 GB | weekly and yearly eBird abundance index rasters (3 km, Equal Earth). **The two deliveries name their files differently** — a line here used to claim one pattern for both, and because of it 03 looked for files that do not exist and the whole prevalence delivery was unreachable (found and fixed 2026-12-26): competence is `Competence Species/Weekly/Geotiff_index_{year}_aligned/{Genus_species}/weekly_index_{YYYY-MM-DD}.tif` (667 species), prevalence is `Prevalenc Species/Weekly/ebird_index_average_reference_{year}/{Positive,Negative}/{Genus_species}/{ebird_code}_abundance_median_{YYYY-MM-DD}_index_avg.tif` (419 and 399 folders, 741 species, 75 of them in both groups) — note the **eBird species code**, which is why a path needs `species_names.csv`; the yearly siblings are `Competence Species/Yearly/index mean yearly abundance/` and `Prevalenc Species/Annual/{Positive,Negative}_ebird_yearly_geotiffs_Index/`, which nothing reads (the chain selects a week). `All_Species_Merged.xlsx` holds WNV prevalence (`global_ratio`, regional ratios) and competence (`AUC_above_PFU6` — **no longer read**: competence comes from `estimated_WNV_infection_parameters/` since 2026-12-22); `eBird_taxonomy_v2024.xlsx` is the name key, and since 2026-12-26 it is the backbone of the species-name crosswalk (`02_species_names.R`) | eBird Status & Trends, plus the project's own prevalence/competence compilation by Willy and team (WP?) | 02 (the folder listing, for the crosswalk) and 05 (the one weekly raster a run needs) |
| `estimated_WNV_infection_parameters/` | 170 kB | `WNV_uncalibrated_T6_dispersal_parameters.xlsx`: estimated WNV infection parameters for **1597 bird species**, from imputed viraemia curves at a threshold of 6 log₁₀ PFU/mL — probability of exceeding it (*P*), latent period (*L*), infectious duration (*D*), AUC above the threshold, and mean infectious intensity (*I* = AUC ÷ *D*). `details_table.txt` explains the columns and prescribes the daily weight *W = P·I·f*; it is the instruction 03 follows | by Alex (WP?) delivered 2026-12-22 | 02 and 03 |
| `hsm_maps/` | 34 GB | habitat suitability maps, `{set}/{Genus_species}_{MM}.tif` on the ~1 km grid; 4705 maps in set `2025` | copy of `hsm/results/maps/` — the output of the HSM pipeline by Anne (WP5) | 02 (the folder listing), 05, 06 and 07 |
| `ghsl/` | 1.0 GB | GHS-SMOD (degree of urbanisation) and GHS-POP, R2023A epoch 2020, as downloaded zips and their contents | JRC, downloaded by `01_download_layers.R`; delete the folder and 01 fetches it again | 01, which writes the cropped 1 km layers to `results/urban/`; 08 and 09 read those, through `00_urban_functions.R` |
| `ERProbaLLC2019Water/` | 954 MB | Copernicus/PROBA 100 m land cover 2019 aggregated to 1 km — the wet share that defines a wetland's start cells. 05 reads the two 1 km rasters directly (`erprobavLLC2019pc{seas,perm}wat1km.tif`); the `wet_source` switch it used to sit behind no longer exists | Copernicus Global Land Service, created by Willy(WP?), on zenodo: https://zenodo.org/records/11164943 | 01 (downloads it) and 05 |
| `ramsar/` | 244 MB | Ramsar site polygons, `features_published/features_publishedPolygon.shp` — one of these is the outbreak wetland (7467 sites in the copy of 2026-12-15, which is not re-fetched); `features_centroid_published/` comes with them and nothing reads it | Ramsar Sites Information Service, downloaded by `01_download_layers.R` from the RSIS GeoServer (the "Boundaries" and "Centroids" exports on rsis.ramsar.org) | **nothing in the live chain**. 05 starts from `sample_areas.gpkg`; these are kept for context |
| `europe/` | 1.3 MB | `Europe.gpkg`, the land polygons: the study area and the land mask on every map | created in `E4W/hsm/scripts/01_study_area.R` | 05, 06, 07, 08, 09 — every script that draws a map |
| `grid_template_1km.tif` | 97 kB | the ~1 km grid (1/120°, EPSG:4326) as geometry only, so a script that needs the grid needs nothing else | written by `grid_template()` from a suitability map; delete it and it is rebuilt | 01, 05, 06, 07 and `00_urban_functions.R`, all through `grid_template()` |
| `sample_areas.gpkg` | 106 kB | the three places the model starts from, as polygons: `1` Haringvliet (NL, 308 km²), `2` Valle Averto (IT, 110 km²), `3` Doñana (ES, 580 km²), EPSG:4326. 05 chooses one 1 km pixel inside each. **Provenance not recorded** — who drew them, and from what, is not written down anywhere; ask before relying on the boundaries | in the folder since 2026-12-25 | 05 (01 names it only in a message) |

**Total: about 315 GB**, of which `abundance/` is 277 GB and `hsm_maps/` 34 GB.
Everything else together is under 4 GB.

## If you are transferring this

- A run needs **one week** of the abundance rasters, not the folder: 05 reads
  `{Genus_species}/weekly_index_{date}.tif` for the week of the outbreak only.
  Ask for the species and week you need rather than the 277 GB, unless the
  outbreak date is still open.
- `hsm_maps/{set}/` needs only the months you run: the file name ends in `_MM`.
- `ghsl/` need not travel at all — run `01_download_layers.R` at the other end.
- `grid_template_1km.tif` is the cheapest way to hand someone the grid.

## What is deliberately *not* here

The Esri annual land-cover class shares stay in
`hsm/data/env/landcover_annual_classes/` (488 MB). No default run touches them:
**nothing in the live chain reads them.** The comparison switches they belonged
to — `wet_source = "esri"`, `urban_source = "esri"` and `check_1` — were not
rebuilt; `00_settings.R:30-32` records their deliberate absence. The grid they
were once read for comes from `grid_template()` (2026-12-21). Corrected
2026-12-28: until today this paragraph attributed them to a script 03 and a
script 10 that do not exist.

## Outputs

Nothing here is written by the pipeline. Everything the scripts produce goes to
`spillover/results/` (also Globus), and `spillover/local/` holds what is only
on your own machine.
