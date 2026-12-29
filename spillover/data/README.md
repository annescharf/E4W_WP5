# `spillover/data/` — every input the spillover chain reads

One level, one folder per source, nothing else: this is the folder that goes to
Globus. A default run reads nothing outside it — not even from `hsm/` (the one
exception is noted at the bottom). Paths are set in
`spillover/scripts/00_settings.R`; change them there, not in a script.

Sizes measured 2026-12-22.

| Folder | Size | What it is | Where it comes from | Read by |
|---|---|---|---|---|
| `kernels/` | 1.1 GB | fitted daily-distance kernels for **191 species**: `Studies/{Genus_species}/7_migration/3_active_moves_cleaned.csv` (the raw daily steps, km, lon/lat) and `Studies/{Genus_species}/9_distance_fits/*.csv` (fit parameters and LOO comparison, for maximum and median distance, with and without the NSD migration filter). Also `hsm_species_list_birdlife.csv` and `Plots/` | by Nina (WP5), delivered 2026-12-17; fitted from tracking data | 02 (the folder listing), 04, 05, 06 and 07 |
| `abundance/` | 277 GB | weekly and yearly eBird abundance index rasters (3 km, Equal Earth). **The two deliveries name their files differently** — a line here used to claim one pattern for both, and because of it 03 looked for files that do not exist and the whole prevalence delivery was unreachable (found and fixed 2026-12-26): competence is `Competence Species/Weekly/Geotiff_index_{year}_aligned/{Genus_species}/weekly_index_{YYYY-MM-DD}.tif` (667 species), prevalence is `Prevalenc Species/Weekly/ebird_index_average_reference_{year}/{Positive,Negative}/{Genus_species}/{ebird_code}_abundance_median_{YYYY-MM-DD}_index_avg.tif` (419 and 399 folders, 741 species, 75 of them in both groups) — note the **eBird species code**, which is why a path needs `species_names.csv`; the yearly siblings are `Competence Species/Yearly/index mean yearly abundance/` and `Prevalenc Species/Annual/{Positive,Negative}_ebird_yearly_geotiffs_Index/`, which nothing reads (the chain selects a week). **WHAT THESE RASTERS ARE (settled 2026-12-28, open question 4.2, from the data itself — no provider was asked): eBird Status & Trends weekly relative abundance, median, 3 km.** They are not normalised per species (mean over occupied cells 0.089 for *Ciconia nigra*, 42.2 for *Phoenicopterus roseus*); the yearly file is simply the mean of the 52 weekly ones (*Ciconia nigra* over Iberia: 0.06076 against 0.06019, r = 0.997), so "index" in the folder names is not a transformation; and `abundance_median_3km` is the literal `ebirdst` download pattern. The `ebirdst` manual defines the quantity as "the median expected value for a standard 2 km, 1 hour eBird Traveling Count by an expert eBird observer at the optimal time of day and for optimal weather conditions to observe the given species". So it is **comparable between species** — but as an expected *count seen on a checklist*, not a density, and with no correction for intrinsic detectability, so it over-weights conspicuous flocking birds. Two things still to ask the provider: why the Competence and Prevalence deliveries give *different* values for the same species and week (*Acrocephalus scirpaceus*: mean 0.0234 against 0.0130, over 385 shared species), and which of the two 05 should prefer. `All_Species_Merged.xlsx` holds WNV prevalence (`global_ratio`, regional ratios) and competence (`AUC_above_PFU6` — **no longer read**: competence comes from `estimated_WNV_infection_parameters/` since 2026-12-22, confirmed by Anne Scharf 2026-12-28. **The two sources conflict**: of 932 shared species the old table gives 786 a competence of exactly zero, and it would call 24 of the 26 species we fly at Doñana non-competent — see open question 4.3); `eBird_taxonomy_v2024.xlsx` is the name key, and since 2026-12-26 it is the backbone of the species-name crosswalk (`02_species_names.R`) | eBird Status & Trends, plus the project's own prevalence/competence compilation by Willy and team (WP?) | 02 (the folder listing, for the crosswalk) and 05 (the one weekly raster a run needs) |
| `estimated_WNV_infection_parameters/` | 170 kB | `WNV_uncalibrated_T6_dispersal_parameters.xlsx`: estimated WNV infection parameters for **1597 bird species**, from imputed viraemia curves at a threshold of 6 log₁₀ PFU/mL — probability of exceeding it (*P*), latent period (*L*), infectious duration (*D*), AUC above the threshold, and mean infectious intensity (*I* = AUC ÷ *D*). `details_table.txt` explains the columns and prescribes the daily weight *W = P·I·f*; it is the instruction 03 follows | by Alex (WP?) delivered 2026-12-22 | 02 and 03 |
| `hsm_maps/` | 68 GB on disk, **34 GB in use** | habitat suitability maps, `{set}/{Genus_species}_{MM}.tif` on the ~1 km grid; 4705 maps per set. **`2023` is the set the chain reads** (`hsm_set`): it arrived 2026-12-28, matches the abundance epoch, and replaced `2025` the same day. `2025/` is the older set, same species, months and grid, differing in value only (over a sample of twelve maps the mean suitability moves by up to 24 %, *Cyanopica cooki* February 474 against 548, and the range masks by a few hundred cells). **Nothing wants it any more** (Anne Scharf, 2026-12-28) — it is still on disk, read only if someone passes `--hsm-set=2025`, and can be deleted | copy of `hsm/results/maps/` — the output of the HSM pipeline by Anne (WP5) | 02 (the folder listing), 05, 06 and 07 |
| `ghsl/` | 1.0 GB | GHS-SMOD (degree of urbanisation) and GHS-POP, R2023A epoch 2020, as downloaded zips and their contents | JRC, downloaded by `01_download_layers.R`; delete the folder and 01 fetches it again | 01, which writes the cropped 1 km layers to `results/urban/`; 08 and 09 read those, through `00_urban_functions.R` |
| `gazetteer/` | 14 MB (2.9 MB of it the CSV, the rest the downloaded zip) | `geonames_cities1000.csv`: the 69 457 populated places of at least 1000 inhabitants inside `urban_extent`, with name, country, coordinates and population. It gives the built-up patches of 08 and 09 their **names** — GHS-SMOD and GHS-POP hold a class and a head count per cell and no name anywhere, so the bars used to be labelled by coordinates (added 2026-12-29, Anne Scharf). Optional: without it the bars fall back to coordinates | GeoNames `cities1000` dump, CC BY 4.0, https://download.geonames.org/export/dump/, cropped by `01_download_layers.R` | 08 and 09, through `place_of()` in `00_urban_functions.R` |
| `ERProbaLLC2019Water/` | 954 MB | Copernicus/PROBA 100 m land cover 2019 aggregated to 1 km — the wet share that defines a wetland's start cells. 05 reads the two 1 km rasters directly (`erprobavLLC2019pc{seas,perm}wat1km.tif`); the `wet_source` switch it used to sit behind no longer exists | Copernicus Global Land Service, created by Willy(WP?), on zenodo: https://zenodo.org/records/11164943 | 01 (downloads it) and 05 |
| `ramsar/` | 244 MB | Ramsar site polygons, `features_published/features_publishedPolygon.shp` — one of these is the outbreak wetland (7467 sites in the copy of 2026-12-15, which is not re-fetched); `features_centroid_published/` comes with them and nothing reads it | Ramsar Sites Information Service, downloaded by `01_download_layers.R` from the RSIS GeoServer (the "Boundaries" and "Centroids" exports on rsis.ramsar.org) | **nothing in the live chain**. 05 starts from `sample_areas.gpkg`; these are kept for context |
| `europe/` | 1.3 MB | `Europe.gpkg`, the land polygons: the study area and the land mask on every map | created in `E4W/hsm/scripts/01_study_area.R` | 05, 06, 07, 08, 09 — every script that draws a map |
| `grid_template_1km.tif` | 97 kB | the ~1 km grid (1/120°, EPSG:4326) as geometry only, so a script that needs the grid needs nothing else | written by `grid_template()` from a suitability map; delete it and it is rebuilt | 01, 05, 06, 07 and `00_urban_functions.R`, all through `grid_template()` |
| `show_case_setup.csv` | 2 kB | **what 10 reads**: the show case's species and its start pixel, one row per species — `species_set site lon lat cell week species role note`. For Doñana it holds **two alternative sets of six, each with its own pixel** (2026-12-29); 10 runs on one of them, `--species-set=A` (the default) or `=B`. **A**: one species per movement type of the synthetic design, cell 20403500 (−6.337500 / 36.854167), week 2023-07-26, the Ramsar pixel where all six pass the four-source test at once. **B**: *Gyps fulvus, Gelochelidon nilotica, Turdus merula, Circus aeruginosus, Pernis apivorus, Ardeola ralloides*, cell 20408481 (−6.329167 / 36.845833), week 2023-07-05, chosen by the five of them that are at Doñana. `role` and `note` are for the reader; `note` records that *C. canutus* stands in for *P. apivorus* in A, and that *P. apivorus* is kept in B although it is in 1 of the 1 658 polygon pixels. **Hand-maintained** — edit it to change the show case | written 2026-12-29 by `side_donana_show_case_pixel.R`, which also explains the choice, as does `../docs/show_case_donana.md` | 10 |
| `sample_areas.gpkg` | 106 kB | the three places the model starts from, as polygons: `1` Haringvliet (NL, 308 km²), `2` Valle Averto (IT, 110 km²), `3` Doñana (ES, 580 km²), EPSG:4326. 05 chooses one 1 km pixel inside each. **Provenance: drawn by hand in QGIS by Anne Scharf** (answered 2026-12-28, open question 1.7). Nothing else about how the three wetlands were chosen is written down | in the folder since 2026-12-25 | 05 (01 names it only in a message) |

**Total: about 349 GB** (2026-12-28), of which `abundance/` is 277 GB and
`hsm_maps/` 68 GB — but only 34 GB of that is in use, the `2023` set; deleting
the superseded `2025` set brings the total back to the 315 GB of 2026-12-22.
Everything else together is under 4 GB.

## If you are transferring this

- A run needs **one week** of the abundance rasters, not the folder: 05 reads
  `{Genus_species}/weekly_index_{date}.tif` for the week of the outbreak only.
  Ask for the species and week you need rather than the 277 GB, unless the
  outbreak date is still open.
- `hsm_maps/` needs only the `2023/` set, and within it only the months you run:
  the file name ends in `_MM`. `2025/` is superseded and should not travel.
- `ghsl/` need not travel at all — run `01_download_layers.R` at the other end,
  and the same goes for `gazetteer/` (an 11 MB download).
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
