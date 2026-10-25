# Pipeline v2: monthly habitat suitability of European birds

Prepared 2026-10-17. **Not run yet**: it needs the environmental variables of
`environmental_variables_proposal.md`, which still have to be downloaded. Run every script from
the project folder (`e4w`); all settings are in `v00_config.R`.

## Steps

| Script | What it does | Needs |
|---|---|---|
| `v00_config.R` | Variables (`env_vars`), years, grid, model settings, quality criteria, folders | – |
| `v01_occurrences.R` | GBIF records → unique species × grid cell × year × month ("cell-years"); only binomial, non-marine species are modelled | GBIF `.rds` files |
| `v02a_ndvi_dhi.R` | Yearly NDVI productivity indices (cumulative NDVI, seasonal variation) from the monthly NDVI | monthly NDVI |
| `v02_env_layers.R` | Lists the files of every variable (`availability.csv`) and stops if one is missing. Brings each layer onto the grid, then makes the average-month layers and the mask. Re-run after new downloads: layers that exist are skipped | all variables |
| `v03_annotate.R` | Every recorded cell-year gets each variable from the layer **closest in time** (monthly: same year and month, else the closest month; annual: closest year); `lags.csv` reports how often another time had to be used | v01, v02 |
| `v04_fit_models.R` | Per species and calendar month: GBM + quadratic GLM against a target-group background, with spatial block cross-validation and a temporal hold-out | v03 |
| `v05_predict.R` | Maps from the saved models (no refitting) for the **average month**, each month of the **last complete year** and each month of the **running year** with data. Only missing or outdated maps are made | v04 |
| `v06_check.R` | Model table and quality classes, map checks, richness maps, observer-bias tests, agreement with the old `keeper_HSM` maps, report `check/model_check.md` | v05 |

Order: v01 → v02a → v02 → v03 → v04 → v05 → v06.

**Monthly update of the running year** (no refitting): download the new month, then run `v02` → `v05` → `v06`.
**Yearly re-run** (the window moves): re-download the GBIF records, then run everything. The year window follows today's date.

On the cluster, v04 and v05 take a species number. The numbers follow the order of
`species.csv` by size (largest first), e.g.
`sbatch --array=1-1000 scripts/run_array.slrm scripts/v2/v04_fit_models.R`.

## Before the first run

1. **Download the variables** and set `dir` and `file` of each row of `env_vars` in `v00_config.R`. The current names are placeholders following the proposal. Monthly variables need one file per month (`%Y`, `%m` in the pattern) and annual variables one file per year. A layer in another projection or resolution is projected or resampled automatically (`resample` column: `average` for finer data such as 10 m land-cover shares, `bilinear` for coarser climate).
2. **New GBIF records**: the files on hand end in 2022; the window is 2016–2025. Run `scripts/01_download_gbif.R` with your GBIF login, and point `dir_occ_raw` to the result.
3. **Space and time at 1 km** (`grid_res = 1/120`):
   - Fitting took 7.2 h on 5 cores in the 5 km test run (fitting time hardly depends on the grid).
   - Predictions have about 25× more cells. Expect about 12,000 maps at ≈ 11 MB each, ≈ 140 GB, plus ≈ 20–30 GB of layers. Only 186 GB are free here, so use the cluster or `grid_res = 1/24` (≈ 5 km).
   - This machine is shared with the desktop: keep `n_cores <= 5` (7 workers made it swap).

## Methods and why

- **Covariates closest in time** to each record (project aim). The average month uses the mean of that calendar month over the 10-year window; annual layers of a year not on hand come from the closest year.
- **Target-group background, drawn from all bird records** (species × cell-year) of that month (Phillips et al. 2009, doi:10.1890/07-2153.1). The background then carries the same observer effort as the presences. Each record counts, not just each visited cell, because in the test run British cell-years had only 2.3 species on average (Sweden 9.6); with one background point per visited cell, most species looked rare in Britain.
- **Covariate screening** per month on the background (|Spearman r| > 0.7 → the variable with the higher `priority` number is dropped, Dormann et al. 2013; variables without variation, e.g. snow in summer, are dropped).
- **Algorithms:** boosted regression trees (`gbm`) and a GLM with quadratic terms, clamped to the fitted range. The ensemble is weighted by cross-validated AUC − 0.5. MaxNet was too slow (25–30 s per fit, ≈ 50 h).
- **Evaluation on held-out data only:** 2° spatial blocks in 4 folds (Roberts et al. 2017, doi:10.1111/ecog.02881), and a temporal hold-out (fit on the earlier years, test on the last year with records). Scores are AUC and the continuous Boyce index (Hirzel et al. 2006).
- **Quality classes:**
  - *good*: Boyce ≥ 0.5, CV AUC ≥ 0.6, temporal AUC ≥ 0.6
  - *fair*: CV AUC ≥ 0.55, Boyce ≥ 0
  - *poor*: the rest

  The AUC floor is low on purpose: with a target-group background, a species recorded wherever people go cannot reach a high AUC (test run: blackbird and great tit AUC 0.61–0.65 with Boyce 0.99; Lobo et al. 2008).
- **Not modelled ≠ unsuitable:** a species-month with < 30 presence cell-years gets no map (NA). Richness is counted from good models only, and `v06` reports how many there are per month.

## Test run of 2026-10-16/17 (earlier version, open data, 5 km)

Before your clarification I ran an earlier version once. It used open covariates (E-OBS temperature and precipitation to September 2026, EarthEnv land cover, WorldClim elevation) at 5 km.

**Outputs:**
- data: `data/env_raw/` (8.9 GB)
- results: `results_v2/` (11 GB)
- the scripts used: `results_v2/scripts_used/`

**What it showed** (`results_v2/v04.log`):
- 4,235 species-months were modelled, 91 % of them good.
- Median scores on held-out data: CV AUC 0.83, Boyce 0.99, temporal AUC 0.87.
- Richness against record density: Spearman r 0.43 with the old maps, 0.23 with the new ones.
- The Britain artefact described above appeared in this run. It led to the change to a records-weighted background, which **has not been tested yet**.
- 2 species-months crashed when all presences lay in very few blocks; that case is now caught.
- A climate month can lack the last days in one country, so v02 only requires data on most of the days in each cell. This was the case in Iberia in September 2026, where the 2026 E-OBS file lacked 29–30 September.

## Known limits

- **NDVI is missing under snow and cloud** (MODIS quality filter), so winter records in the north lose their NDVI. These records are dropped, and `v06` reports the share lost per month (`lost_to_na`). If the share is large, fill winter NDVI gaps (e.g. with the snow layer) or leave NDVI out of the winter models.
- **Suitability (0–1000) is relative**: it is neither a probability of presence nor abundance.
- **Year-to-year differences only come from the time-varying layers** (climate, snow, NDVI, yearly land cover).
