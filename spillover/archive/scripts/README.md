# Spillover scripts

Starting areas (wet parts of Ramsar sites) and target areas (built-up patches) on the
~1 km grid of the habitat suitability models (1/120°, EPSG:4326), and the dispersal
model that runs on them: how far the bird community of a wetland could have carried
West Nile virus after day 1, 2, 3 … See `../docs/how_it_works.md` for the
approach and `../docs/open_questions.md` for what is still open.

## When the outbreak happens

**One setting: the `date` field of the site in `00_settings.R`** (default
`"2025-07-15"`). Everything seasonal is derived from it, so the season is written
down once:

| derived | used by | at 2025-07-15 |
|---|---|---|
| `hsm_set` | which suitability run is read | `2025` |
| `hsm_month` | the monthly suitability map that weights every day | `7` |
| `abundance_week()` | the weekly eBird layer 08 reads (`abundance_file_any()`) | `2023-07-12` (the layers are a 2023 epoch, matched by day of year) |
| `day_date(n)`, `outbreak_label()` | the dates in the figure captions | day 5 = 20 Jul 2025 |

`--date=YYYY-MM-DD` overrides it for one run, as `--site=` does for the site, and
`run_site.sh` passes it on:

```bash
Rscript spillover/scripts/07_species_days.R 2020 --site=Donana --date=2025-08-01
spillover/scripts/run_site.sh Donana 2020 --date 2025-08-01
```

The date is part of `run_settings`, so another date writes into its own run
folder and cannot overwrite this one. Changing it means rerunning 05–11. It is not in
`step_hash`, so 04 writes to the same folder whatever the date — but 01 and the
default species list do depend on the MONTH, through `hsm_month`: `kernel_species()`
keeps the species that have a suitability map for it, and 01 writes `has_hsm_month`
from it. Changing the month to one in another season therefore changes which
species are in the run, and 01 has to be rerun with it.

The `YEAR` argument of 03 and the check scripts is something else: the **land-cover** year of
the Esri layers (2017–2023 only), i.e. the state of the landscape, not the season
of the outbreak.

## The four report sites

The report covers **four wetlands, not all of Europe** (decided 2026-12-19).
Only **Doñana is configured** so far; the other three are not chosen yet, and
their commented-out placeholders sit in `sites` in `00_settings.R` waiting for a
Ramsar id. Each site is one entry there — a Ramsar id, the outbreak date, and
either a map extent or `NA` to derive one from the Ramsar polygons plus a
buffer. Pick the
site for a run with `--site=NAME`, which every script accepts:

```bash
Rscript spillover/scripts/07_species_days.R 2020 --site=Donana
spillover/scripts/run_site.sh Donana 2020 --layers     # whole chain, one site
spillover/scripts/run_site.sh Donana 2020 --from 09    # restart part way
```

`run_site.sh` runs 03 → 13 in order for one site (`--layers` builds the starting
cells with 03 and runs checks 1–3, needed once per site; without it the run
starts at 04 and reuses them) and writes one log per step to
`spillover/local/logs/`. It leaves out everything that is not per-site: 01 (the
epidemiology table), 02 (the downloads) and checks 4, 5 and 6. Every step is timed: at the end of a run (also a failed one)
it prints a table of start, end, duration and exit status per step with a total,
writes it to `spillover/local/logs/{site}_timings_{run_id}.tsv` and appends the
rows to `spillover/local/logs/timings.tsv`, which keeps all runs as a guide to how
long the next one will take. The species count is not in it: check `n_species`
and `species_subset` in the run's `run_settings.csv` before comparing runs. `--from 03` (or a check)
turns `--layers` on by itself, so asking to start there cannot silently start at
04 instead.

**Adding the three remaining sites (SITE2, SITE3, SITE4):** find the Ramsar id,
then write one line.

```r
source("spillover/scripts/00_settings.R")
list_ramsar("Do.ana")              # by name (regular expression), or list_ramsar(country = "Spain")
```

```r
sites <- list(
  Donana = list(...),
  SITE2  = list(ramsar_id = NA_integer_, date = "2025-07-15", extent = NA, buffer_deg = 1.0)
)
```

With `extent = NA` the map extent is the bounding box of that site's Ramsar
polygons plus `buffer_deg`, computed once and cached in
`spillover/results/layers/site_extents.csv`.
The extent only has to contain the **wetland**, not the dispersal — the day
surfaces grow beyond it on their own and the suitability maps are read at full
extent. Doñana keeps the extent it was developed with, so its existing layers
and results stay valid.

All scripts are run from the top folder (`E4W`), e.g.
`Rscript spillover/scripts/03_ramsar_wetlands.R 2020`, and use paths relative to it.
**All settings are in `00_settings.R`** — the site table, the outbreak date and
the thresholds (03 and the checks) as well as species, kernel choice, number of days and
suitability maps (04–11) — so the
scripts agree with each other; only what is specific to one script (e.g. the numbers
of random points in 06) is set in that script. Doñana is the site the scripts are
developed on; the other three report sites run with `--site=NAME` once they are
in the table. A Europe-wide run (`active_site <- NULL`, `region <- NULL`) is
still possible but is not what the report needs, and belongs on the HPC.

| Script | What it does | Output (`spillover/results/…`) |
|---|---|---|
| `00_settings.R` | the site table, the outbreak date and every shared setting; helpers `list_ramsar()`, `site_extent()`, `abundance_week()`, `day_date()`, `read_epi()`, `epi_days()`, `epi_weights()` | – |
| `00_kernel_functions.R` | shared kernel functions (sourced by 05–13 and checks 4–10): reading the fits, circular kernel window, **`conv_day()`** — one day of the chain on a raster, the step 07 runs (check_10 has its own habitat-free version) — site selection, palette | – |
| `01_epi_parameters.R` | WNV infection parameters per species, from the **estimated viraemia curves** in `data/estimated_WNV_infection_parameters/`: probability of reaching infectious viraemia *P*, latent period *L*, infectious duration *D*, AUC above the 6 log₁₀ PFU/mL threshold and the mean infectious intensity *I*. Read by 07, 08, 09 and 10 through `read_epi()`, so it decides how long each species runs and what it contributes on each day | `epidemiology/` |
| `03_ramsar_wetlands.R YEAR` | Ramsar sites on the ~1 km grid of the suitability maps (`hsm_grid()`), and their wet parts = **starting cells** (`wet_source`: `proba` by default, `esri`, `copernicus`; `--wet=` overrides) | `layers/{region}/ramsar_*` |
| `02_download_layers.R` | download what the chain does not produce itself: the Ramsar site polygons and the PROBA surface-water layers 03 needs, and GHS-SMOD/GHS-POP for 10, the latter put on the ~1 km grid. No account needed; `--skip=ramsar,proba,ghsl` does part of it, and files already there are left alone. Region-independent: once for all sites, and **before 03** | `data/ramsar/`, `data/ERProbaLLC2019Water/*.tif`, `urban/ghsl_*` |
| `04_kernel_step_stats.R` | per-species step statistics from the raw tracking data: tail cut-off, roost fidelity, and the observed roost-displacement benchmark | `kernels/step_stats/{step_hash}/` |
| `05_kernel_day1_surface.R YEAR` | day-1 ROOST surface per species from the wet cells of one Ramsar site (grid convolution), weighted by monthly habitat suitability. Reports distances twice: `*_excursion` (the fitted kernel) and `*_effective` (the kernel mixed with roost fidelity, i.e. what the map actually shows — 63 of 99 species have an effective median of 0 km) | `kernels/{site}/runs/{run}/conv_day1_*` |
| `06_validate_convolution.R YEAR` | figure for partners: 100 / 1000 random starting points vs. convolution, with error (TVD) over 20 runs for 100–100,000 points; a few species only (`cmp_n`), spanning the range of kernel widths | `kernels/{site}/runs/{run}/compare_points_convolution_*` |
| `07_species_days.R YEAR` | the reachability envelope per species, day by day, by repeated convolution (kernel → × suitability → renormalise). Each species runs for **its own** latent + infectious window (`use_epi`), 4 or 5 days under the estimated parameters, not a flat number of days | `kernels/{site}/runs/{run}/days/conv_*` |
| `08_species_weights.R YEAR` | how much each species weighs in the community: weekly eBird **abundance** at the wetland × **prevalence** × the daily epidemiological contribution *W = P·I·f* (01). Writes one weights table per weighting (`step1`, `ap`) plus a per-species terms table and a figure | `kernels/{site}/runs/{run}/community/community_weights_*`, `community_weight_terms_*` |
| `09_community_surface.R YEAR` | community surface per day = sum of the per-species day surfaces **weighted by each species' daily epidemiological contribution** *P·I·f* (0 while it is still latent) and, with `--weights=ap`, by abundance and prevalence. Writes the **absolute** surface `C_n` (expected infectious birds per cell) and the normalised one, plus envelope and per-species share by distance band | `kernels/{site}/runs/{run}/community/community_{weighting}_*` |
| `10_urban_arrival.R YEAR` | how much of the community is in urban / suburban / rural areas each day (GHS-SMOD classes 30 / 21–23 / 12–13), when it passes a stated level, which built-up areas first, population exposure | `kernels/{site}/runs/{run}/urban/`, mask in `urban/{region}/` |
| `11_run_summary.R YEAR` | the whole run in three panels (reach per day, the check against the tracking data, probability in built-up area), read from the result tables of 07 and 10 rather than the rasters | `kernels/{site}/runs/{run}/days/run_summary_*` |
| `12_result_figures.R YEAR` | the four presentation figures of a finished run, each standalone and captioned for a report or a slide: **fig 1** where the virus could be (map, with the 50 % / 90 % containment outlines, towns and a scale bar; `--days=` picks the days), **fig 2** how fast it moves out and how many species are infectious each day, **fig 3** which species carries it how far, **fig 4** when it reaches a town and which towns. Reads only result tables and the community rasters; a figure whose input is missing is skipped | `kernels/{site}/runs/{run}/figures/fig{1-4}_*` |
| `13_compare_weighting.R YEAR` | the comparison CLAUDE.md asks for: step 1 against the abundance-weighted community of the **same** run — reach per day, species mix, the maps and where they differ, urban share. Reads only what 09 and 10 wrote | `kernels/{site}/runs/{run}/community/community_compare_*` |
| `14_data_coverage.R` | the data inventory behind open question 4.11: one row per species saying, month by month over the transmission season (`--months=5:10`), whether it has a **kernel** (a fit, plus raw non-migratory steps measured in that month), a **suitability map**, the **weekly eBird layers**, and the **WNV infection parameters** — and whether all four hold for the whole season (`overall = full`), for part of it (`partial`) or never (`none`). Decides nothing; it counts, so that 4.11 and 4.1 can be decided on numbers. Not per site and not in `run_site.sh`: it reads no run folder. The three kinds of coverage are not the same — hsm and abundance are genuinely monthly, viraemia is one estimate per species (`viremia_monthly = FALSE`, counted in every month), and the kernel fit is pooled over the year, so its months say when the **tracking data behind it** was collected, not when the kernel is usable. Applies 01's synonym list to all four sources, which `kernel_species()` does not (open question 6.1), and names the species that differ. `--universe=all` widens the table from the 191 kernel species to every species named in any source, `--no-steps` skips the 710 MB of step tables, `--no-figure` the heatmap. Needs 01 | `coverage/species_data_coverage_{set}_{months}.csv`, `..._months_...csv` (long), `....png` |
| `run_site.sh SITE [YEAR]` | runs the whole chain for one site (`--layers`, `--from NN`, `--date=`, `--weights=LIST`, default `step1,ap`) and times every step | `spillover/local/logs/` (not under `results/`): one log per step, `{site}_timings_{run_id}.tsv` for the run and `timings.tsv` with the rows of all runs |

**Order: 01, 02 → 03 → 04 → 05, 06 → 07 → 08 → 09 → 10 → 11 → 12 → 13.**
14 is outside that chain (nothing reads its output): it is the data inventory,
run when a data set is delivered or when 4.11 is discussed, and it needs only 01.

**Practical notes, measured on the 100-species run** (`docs/validation.md` §6):

* **07 is the expensive step** — 57 minutes for 100 species × 5 days at one site,
  the slowest single species 4 minutes. Everything after it is minutes.
* **`Rscript spillover/scripts/07_species_days.R YEAR redraw`** redraws the
  figures from the finished rasters, so a failed plot never costs the computation
  again.
* **At most `map_species_max` species are mapped** (6). That is right for maps,
  and it is why 11 exists: it reads the result tables and shows every species.
* **`tail_rule = "quantile_obs"` with `tail_quant`** is the safe choice against a
  heavy-tailed fit; `max_observed` lets one absurd step set the kernel size and a
  single GPS outlier can make a run impossible.

* **01** writes the epidemiology table. It is an input, not a stage of the model:
  re-run it only when the parameters change, but note that 07, 08, 09 and 10 read it.
* **02** downloads what the chain does not make itself — the Ramsar polygons,
  the PROBA water layers and the GHSL urban layers — so it comes before **03**,
  which picks the outbreak wetland out of the polygons and builds the starting
  cells from the water layers. Both describe the landscape, both come
  before anything is modelled; 02 is region-independent and only has to run once
  for all four sites, and skips whatever is already on disk.
* **04** must run before 05, 06 and 07: it supplies the per-species tail cut-off
  and roost fidelity they need.
* **05** is a single day and **06** validates the convolution against random
  points; neither is needed by 07, so both can be skipped on a production run.
* **07** is the model proper (per species, per day), **08** works out what each
  species is worth in the community, **09** combines the species into the
  community, **10** asks when it reaches a town, **11** summarises the whole run
  as a diagnostic, **12** draws the result for a report or a slide.
  11 and 12 both read tables only: 11 asks "is this run trustworthy?", 12 asks
  "what does this run say?" — keep them apart, a diagnostic panel on a slide and
  a presentation figure in a review are both the wrong way round. **13** is run
  last because it compares what 09 (and, if it ran, 10) wrote for two or more
  weightings.
* **09 to 12 are run once per weighting**, from the same per-species surfaces:
  `run_site.sh Donana 2020 --weights=step1,ap` runs each of them twice. Every
  file they write carries the weighting, so the runs cannot overwrite each other.

`10` stops when the GHSL layers are missing; the built-area stand-in
(`urban_source` in `00_settings.R`) has to be chosen deliberately.

### Checks — not pipeline steps

Nothing downstream reads what these write. They describe the layers or justify a
setting, and are run when you want to look at something, not to produce a result.
The numbering says so: `check_N_*` instead of a step number.

| Script | What it is for | Output (`spillover/results/…`) |
|---|---|---|
| `check_1_built_patches.R YEAR` | built-up patches with ≥ 1 km² built area, from the Esri shares of HSM 05a. The urban side of the model uses GHS-SMOD (02/10) instead, so this is a description of the landscape | `layers/{region}/built_*` |
| `check_2_plot_layers.R YEAR` | one map per layer of 03 and check 1 | `layers/{region}/plots/` |
| `check_3_patch_summary.R YEAR` | number and size of patches per layer | `layers/{region}/patch*_{year}.csv` |
| `check_4_compare_wet_sources.R YEAR` | compares the wet-part definitions (Esri year, Esri persistence, PROBA) that 03 has written — the evidence behind `wet_source`. Needs 03 run once per source | `layers/{region}/compare_wet_sources*` |
| `check_5_kernel_cases.R` | the kernel chain, days 1–5, for the four contrasting species of check_9 (its own pick with `--ownpick`, named with `--species=`): small vs large daily step, rarely vs often changes roost. Single point start, blank grid, so the two numbers that drive the spread (kernel window and `stay_share`) can be seen separately. Three steps, each adding one layer: **step 1** the kernel alone, **step 2** + a habitat field applied once a day as in 07, **step 3** + the epidemiology (own day count per species, days drawn at weight × probability, so latent days are blank; the panel titles give the infectious fraction of the day and the weight *W = P·I·f* separately). Steps 2–3 end each row with a panel of the habitat field. Each step is drawn **twice**, six figures in all: once **per case** (`check_kernel_cases*.png`), every row on its own window and colour scale — the only way to see a species whose surface is orders of magnitude smaller than its neighbour's, and carrying the 90 %, 95 % and 99 % circles, whose spacing is the weight of the tail; and once with **all cases on one scale** (`check_kernel_cases_same_scale_{fit}.png`, `..._habitat_same_scale_{fit}.png`, `..._epi_same_scale_{fit}.png`), where one window (the 90 % distance of the widest case on its last day, so the figure is zoomed into the 90 % rather than out to the 99 %), one **cell size** and one colour scale hold for every row. The chain itself cannot run on a common grid — a 1209 km kernel window is not computable at 0.8 km — so the finished surfaces are re-gridded for drawing: a row computed more finely is summed into the common cells, a row computed more coarsely is drawn in blocks of its own cell size, and nothing is interpolated. The second kind is comparable pixel for pixel, at the price of the compact cases being a few cells wide and the widest being visibly blocky; `--sharedzoom=`, `--sharedcells=` and `--shareddecades=` move its window, its grid and its colour range. The field is synthetic and identical for all four species — not a habitat model, and no relation to any species; the real maps enter at 05 and 07. The epidemiology is the estimated, uncalibrated table of 01, so each species runs for its own 4–5 day window. Also **asserts** the kernel machinery against independent references: `conv_fft` vs a direct convolution, a delta kernel, the kernel's total mass vs the analytic truncated CDF, and the kernel matrix vs a Monte Carlo draw. It exits non-zero if any of them disagrees. The CSV carries the radial quantiles of every case and day, `q95_km` among them. Needs 04 and 01 | `kernels/step_stats/{step_hash}/check_kernel_cases*.png`, `check_kernel_cases_{fit}.csv` |
| `check_6_roost_chain.R` | checks the **chained** roost kernel against the tracking data: Monte-Carlo-chains `K_roost = (1-stay)·K + stay·δ` for lags 1…`n_days_max` and compares its q90 against the roost displacement 04 measured at the same lag. Lag 1 is calibration (`stay_share` is fitted on it); lags ≥ 2 are out of sample. Exits non-zero if the out-of-sample median ratio leaves [0.5, 2.0]. Species whose observed q90 is under one grid cell are flagged `below_grid` and left out of the verdict. Needs 04 | `kernels/step_stats/{step_hash}/roost_chain_check_*` |
| `check_7_stay_km_sensitivity.R` | asks whether `stay_km` is the right value. The observed roost displacement does not depend on it, so it can be chosen by measurement: for each candidate threshold it recomputes `stay_share` from the raw lag-1 displacements, re-chains as check_6 does, and scores the modelled q90 against the observed one at lags >= 2. Does **not** assert - it is a sweep, not a pass/fail. The value in use is always included in the sweep. `--stay=` a comma-separated list of km, `--draws=`. Needs 04 | `kernels/step_stats/{step_hash}/stay_km_sensitivity_*` |

| `check_8_water_patches.R YEAR` | wetlands as **contiguous cells**: the wet rule of 03 (PROBA seasonal + permanent 2019, `wet_min_share_pct`, land only) applied to the region, then `terra::patches` with `directions`. **`--ramsar=none` by default** — any wetland counts, designated or not (open questions 1.1 / 1.5, answered 2026-12-23); `--ramsar=active` cuts the water to this run's Ramsar site (as 05–07 select their start cells) and `--ramsar=all` to every site in the region, each writing its own file name so the three cannot be confused. One row per patch — cells, area, wet area, centroid, wettest cell, site label, `touches_site_edge`, `on_region_edge`; `--minarea=` drops small patches. At Doñana: **402 patches** over the region (largest 570 cells / 390 km², the marismas), of which only 209 cells in 46 patches fall inside the Ramsar polygon | `layers/{region}/[ramsar_]water_patches{w}_proba2019.{tif,csv}`, `..._cells.csv`, `plots/` |
| `check_9_case_species.R` | the **four case species**, chosen once and written down: short / long max step (the kernel window under the current `tail_rule`, not the raw largest step) and high / low roost fidelity (`stay_share`). Eligible = enough steps and individuals, a kernel fit, a suitability map for `hsm_month`, and with `--start=lon,lat` a suitability actually **defined at that point** (without it case 1 was *Tetrao urogallus*, which cannot be dispersed from Doñana at all). Taken greedily in that order, so the four are always distinct. check_5 and check_10 read the file instead of choosing for themselves | `kernels/step_stats/{step_hash}/case_species_{fit}.csv` |
| `00_start_chain_functions.R` | *(not run)* everything the two start-surface checks must do **identically**: the kernel-only day `conv_day_kernel()` (convolve, normalise, drop below `min_p`, trim, normalise — `conv_day()` cannot be used because it masks with the suitability raster even at `weight = FALSE`), the quantiles and the containment contours, the chain `run_chain()`, and the three figure builders. Sourced by check_10 and check_11, which differ only in their start surface. Contours are **50 % solid, 90 % dashed, 99 % dotted** and the zoom cuts to **90 %** (user, 2026-12-23) | — |
| `check_10_start_point.R YEAR --start=lon,lat` | the **kernel alone from ONE PIXEL**, for the four species of check_9 on the real grid: the single cell holding the coordinate, probability 1. **No habitat suitability** (user, 2026-12-23) — no weighting, no suitability mask and therefore no land mask, so probability spreads over sea exactly as the fitted kernel says; that is the point, and it is why these surfaces are not the model's. Everything else is 07's (two-level chain, tail cut, the species' own day count from 01). **Two figures per species**: the maps, one row on a shared window with the three contours and a zoom row cutting each day to its own 90 % region; and **where each day starts from** (`*_daystart_*`), rebuilt on 2026-12-23 as **one column per day and three rows**: the roost surfaces roost₀ → roost₁ → roost₂ … (the chain, left to right), under each of them the reach surface that roost produces (`↓ K_move`, marked a dead end), and the roost surfaces again on **one shared zoom window** with the day's reach 90 % ring in cyan on top — which is the only place the two-step day is visible rather than asserted. It answers "if day 1 starts from one pixel, what does day 2 start from?" (the roost surface, *not* the day's map); written out, with the three start surfaces and worked numbers, in [`../docs/start_surfaces.md`](../docs/start_surfaces.md). `--species=`, `--days=`, `redraw` | `checks/{site}/start_point/{stamp}_{point}/` |
| `check_11_start_wetland.R YEAR --start=lon,lat` | the same chain and the same two figures **from ONE WETLAND**: every cell of the connected check_8 patch the coordinate falls in, weighted as 07 weights its start cells. `--ramsar=none\|active\|all` picks which check_8 layer to read and must match how check_8 was run; `--whole-site` uses 03's wet cells of the Ramsar site instead, which is what 07 actually convolves (at Doñana 209 cells in 46 disconnected patches — a different question, hence not the default). `--compare` prints, day by day, the 90 % distance against check_10's table for the same coordinate: the ratio is what spreading the start over X pixels buys, and it falls to 1 as the kernel outgrows the wetland | `checks/{site}/start_wetland/{stamp}_{point}/` |
| `check_12_synthetic_kernels.R` | writes a **synthetic kernel set**: four invented species whose true daily-step distribution and true roost fidelity are known — long / short max step × high / low roost fidelity (user, 2026-12-23) — in the shape of `data/kernels`, so the kernel half of the model can be run against a known answer. High fidelity = the roost coordinate never changes (04 measures `stay_share` = 1); low fidelity = the roost moves every night, by a distance drawn from the same excursion kernel conditioned on exceeding `stay_km`, so `stay_share` = 0 exactly. Distances are lognormal (median 25 km / 0.8 km, `sdlog` 0.9) truncated at `L_km`; the five families are refitted to the draws by **maximum likelihood** with an AIC/2 stand-in for `elpd_loo` — not Stan, not LOO — and `synthetic_kernel_truth.csv` puts drawn and recovered parameters side by side. A `stay_share` of 1 is refused by `kernel_matrix()` (`stay` must be < 1), so the high-fidelity cases stop 07 and check_5; `--maxstay=0.999` writes a set that runs the whole way through. `--out=`, `--ind=`, `--cycles=`, `--seed=`. Read by 04, check_5, check_6, check_7 through `--kernels=DIR` | `spillover/local/kernels_synthetic/` (not under `results/`) |

Checks 1–3 run with `run_site.sh … --layers`; checks 4 to 12 are run by hand.

`--kernels=DIR` (00_settings.R) puts another kernel folder of the same shape in
the place of the delivered one for one run — it exists for check_12's synthetic
set. Such a set has no suitability maps, so the species list stops requiring one
(`kernel_require_hsm`), and its folder names change `kernel_set` and therefore
`step_hash`, so it writes into its own step folder and cannot overwrite the
statistics of the real kernels. 05 and 07–13 still cannot run on it: there are no
suitability maps, abundances or WNV parameters for invented species. check_5's two
step-3 figures are skipped when no case has WNV parameters (every surface would be
weighted 0, and the log colour scale has no range to draw).

Checks 8–11 are a chain of their own: **check_8 → check_9 → check_10 and
check_11**, and the last two stop with the command to run if anything upstream
is missing. check_10 and check_11 are twins — one pixel and one wetland — split
out of the single `check_10_point_vs_wetland.R` on 2026-12-23 (user) so that each
start surface has its own script; everything they must do identically lives in
`00_start_chain_functions.R`, and they take the same `--start=lon,lat`, so
running both from one coordinate and then `check_11 … --compare` is the
point-versus-wetland comparison the old script drew as two rows.

`spillover/scripts/reserve/` holds three retired scripts, kept because the record
is never deleted and read by nothing: the two Copernicus CLMS scripts
(`copernicus_download.R`, `copernicus_wetness_1km.R`), out of the pipeline since
2026-12-20 because PROBA answers the same question without the portal, and
`01_simulate_epi_table.R`, the simulated epidemiology of before 2026-12-22. None
of the three carries a step number any more: the numbers they were written with
belong to live scripts since the renumbering of 2026-12-21. The simulator writes
into `results/simulated/epidemiology/` and no longer at `epi_file`, which is the
real table — running it used to overwrite the estimates and stop the pipeline.

## Where a run's output goes

**One run is one folder** (changed 2026-12-23, see the decision log). The folder
is named after the moment the run started and carries the settings hash:

```
spillover/results/kernels/step_stats/{step_hash}/            04, check_9 (a CACHE of the kernel set, meant to be rewritten)
spillover/results/kernels/{site}/runs/{stamp}_{run_hash}/    05, 06   stamp = YYYY-MM-DD_HHMM
                                    .../days/                07, 11
                                    .../community/           08, 09, 13
                                    .../urban/               10   (02's layers stay in spillover/results/urban/)
                                    .../figures/             12
                                    .../run_settings.csv     the settings behind the hash
                                    .../run_log.csv          which script wrote here, when, with which arguments
spillover/results/kernels/{site}/runs_index.csv              every run on disk, newest first
spillover/results/checks/{site}/{check}/{stamp}_{what}/      check_10, check_11 (a check is NOT a run)
spillover/results/checks/kernels/{check}/{stamp}_{fit}/      check_5, check_6, check_7
spillover/results/epidemiology/                              01  (one table for every site)
spillover/results/wetness_shares/{region}/                   reserve/copernicus_wetness_1km.R
```

Why it changed: the folder used to be named after `run_hash` ALONE, i.e. after
the settings, so *same settings* meant *same folder*. A two-species test, a
partial rerun, a redraw and the full 99-species run all wrote into one place and
replaced each other's statistics tables and figures, and since `species` is
deliberately not hashed a test could not be told from a production run
(user, 2026-12-23: *"now I have in one folder results of multiple runs and I can
only assume that they come from a different run because of the timestamp"*).
The hash still does its job — it is in the name, and a step never joins a run
built with other settings — but it no longer decides whether two runs share a
folder.

**A run folder's name** is `{YYYY-MM-DD_HHMM}_{run_hash}`, plus `_subNsp` when
`--species=` restricted the run and `_{label}` when `--label=` was given, e.g.
`2026-12-23_0940_r00b900_sub1sp_layouttest`. The folders sort chronologically,
and two folders whose hash matches are the same model.

**Which folder a script uses** is decided by the role it declares before
sourcing `00_settings.R` (`run_role`), because only the script knows whether it
starts a run or joins one:

| role | scripts | what it does |
|:--|:--|:--|
| `new` | 05, 07 | creates a folder; 07 run twice is two folders, never a mix |
| `attach` | 06, 09, 10, 11, 12, 13 | joins the NEWEST run whose settings hash matches, and that holds what it needs (`run_needs`: 09 and 11 need `days/`, 10, 12, 13 need `community/`) |
| `attach_or_new` | 08 | joins one if there is one, otherwise starts one — 08 reads nothing that 07 writes |
| `check` | the check scripts | no run folder at all: `check_dir()` gives each invocation its own folder under `results/checks/` |
| `none` | 01, 02, 03, 04, 14 | `run_dir` and its subfolders are **not defined**, so these cannot write into a run by accident |

Every step prints the folder it is using as its first line of output, and
appends a row to that folder's `run_log.csv` (time, script, arguments, species
count), so what a folder contains is written down rather than inferred from file
timestamps.

Overrides, in this order: `--run=ID` (an id under `runs/`, or one of the old
hash folders, so earlier results stay reachable) · `E4W_RUN_ID`, which
`run_site.sh` exports so that one driver call is one folder across its ten R
processes · `--new-run` to force a fresh folder where the role would join one ·
`--label=WORD` to name a new folder.

`runs_index.csv` next to the run folders lists every run on disk — id, settings
hash, site, outbreak date, species count, whether it was a `--species=` test,
how many day and community rasters it holds — including the pre-2026-12-23
folders named by hash alone, which are left exactly where they are.

`run_hash` is six characters of a hash over every setting that changes the
result (`run_settings` in `00_settings.R`), and each folder carries a
`run_settings.csv` listing them in full. Change `tail_rule`, `suit_step`,
`kernel_pick` or anything else in that list and no later step will join that
run by mistake. `step_hash` covers only what 04 depends on, so changing e.g.
`suit_step` does not force it to run again.

Both hashes changed twice on 2026-12-21: first when the suitability
normalisation changed and `use_epi`, `n_days_max`, `yr`, the epidemiology
table's digest and the GHSL classes entered the settings they cover, and again
when the inputs moved into `spillover/data/`. **Paths are no longer hashed**:
`kernel_dir` was replaced by `kernel_set`, a digest of the species the kernel
delivery contains, and `hsm_dir` left `run_settings` altogether — the same data
under another path is the same run, and the old scheme orphaned every run
whenever a folder was renamed while a genuinely different delivery at the same
path changed nothing. The paths are still written into `run_settings.csv`
(`path_kernels`, `path_hsm_maps`, `path_landcover`, `path_europe`,
`path_abundance`), they are simply not part of the identity.
For the default Doñana settings `step_hash` is now **rfc291e** and `run_hash`
**r00b900** (both moved on 2026-12-22 with the epidemiology: the table is hashed
by content, `epi_missing` is new, and `n_days_max` 14 → 6 is part of the step
hash). Folders from before are still on disk and still valid for the settings
that made them; `runs_index.csv` lists them beside the new ones, and `--run=` can
still point a step at one of them.
**Doñana has to be re-run**, 04 included (04 is cheap, about 30 seconds; 07
onwards at the full species count is the long part).

`run_settings.csv` is rewritten by every step that writes into the folder, the
last writer winning, because the later steps know how many species actually
produced a surface. `species_subset` is the exception: only 07 parses
`--species=`, so `write_run_settings(keep = "species_subset")` carries it
forward and a test run of four species stays marked as one (fixed 2026-12-21;
09 had been erasing it).

The species list is **not** in the hash — per-species surfaces are reused when
the list grows or shrinks — so 09 writes `community_species.csv` and records
`n_species` / `species_hash` in its statistics, because the community sum is the
one output that depends on who is in it.

## Where the inputs live

Everything the spillover chain reads is under `spillover/data/`, one level, one
folder per source — no `raw/` sublevel — so the Globus copy of `spillover/` is
flat and self-contained, and nothing in `hsm/` has to travel with it (user,
2026-12-21). `spillover/data/README.md` lists every folder with its size and
where it came from.

| Input | Folder | Read by |
|---|---|---|
| dispersal kernel fits (191 species) | `data/kernels/Studies/{Genus_species}/` | 01 (the folder names are the species list), 04, `read_fits()` |
| estimated WNV infection parameters (1597 species) + `details_table.txt` | `data/estimated_WNV_infection_parameters/` | 01 |
| weekly eBird abundance and WNV prevalence (`All_Species_Merged.xlsx`; its `AUC_above_PFU6` competence column is **no longer read**) | `data/abundance/` | 08 |
| Ramsar polygons (RSIS) | `data/ramsar/features_published/` | 03; downloaded by 02 |
| PROBA/CGLS water (Zenodo 11164943) | `data/ERProbaLLC2019Water/` | 03; downloaded by 02 |
| GHS-SMOD / GHS-POP, as downloaded | `data/ghsl/` | 02 downloads them, 10 uses the result |
| habitat suitability maps, `{set}/{Genus_species}_{MM}.tif` | `data/hsm_maps/` | 01 (the `has_hsm_*` columns), 03 (grid), 05, 07 |
| the ~1 km grid, geometry only | `data/grid_template_1km.tif` | 02; written from a suitability map by `grid_template()` on first use |
| Esri land-cover classes (HSM 05a output) | `hsm/data/env/landcover_annual_classes/` — **not** part of the spillover data set | only the comparison paths: `wet_source = "esri"` (03), `urban_source = "esri"` (10), `check_1`, and the parked Copernicus script |
| land polygons | `data/europe/Europe.gpkg` | 03 and every map |

`data/hsm_maps/` and `data/europe/Europe.gpkg` are copies of HSM products
(`hsm/results/maps/`, `hsm/data/Europe.gpkg`); when the HSM side produces a new
suitability run, copy it into `data/hsm_maps/{set}/` and nothing else changes.
The duplication is deliberate: the alternative is a Globus transfer carrying
both halves of the project.

The Esri class shares are the exception and stay in `hsm/`. They were copied in
on 2026-12-21 and taken out again the same day: 488 MB was travelling so that 02
could read a raster's *geometry*. `grid_template()` now takes that geometry from
a suitability map and caches it in `data/grid_template_1km.tif` (97 kB), which
was verified to be the same grid cell for cell — 02's outputs are unchanged.
Anything that genuinely needs the Esri classes (`wet_source = "esri"`,
`urban_source = "esri"`, `check_1`) reads them from `hsm/` and therefore needs
the HSM half of the repository; a default run does not.

## Kernel data (`spillover/data/kernels/`, delivered 2026-12-17)

The scripts read the real fits for 191 species, one folder per species under
`spillover/data/kernels/Studies/{Genus_species}/`:

| File | What the scripts take from it |
|---|---|
| `7_migration/3_active_moves_cleaned.csv` | raw daily steps (`sl_max`, `sl_median`, in **km**), roost coordinates `x_1`/`y_1` (lon/lat) and the migratory flag `migration_nsd` — 04 |
| `9_distance_fits/9_distance_fits_parameters.csv` | posterior medians per kernel family and parameter — `read_fits()` |
| `9_distance_fits/9_distance_fits_loo_comparison.csv` | `looic` / `delta_looic`, i.e. which family fits best — `read_fits()` |

A fit is named by `fit_key` in `00_settings.R`, e.g.
`3_active_moves_cleaned_filter_nsd_sl_max` = maximum daily distance with the
NSD-GAM migratory filter applied (`filter_none` = unfiltered). Our own output
files carry the short tag `fit_id` (`nsd_TRUE_sl_max`) instead.

By default `species` is every species that has both a fit and a habitat
suitability map for `hsm_month` (99 of the 191 for July 2025); set it by hand for
a test run. The epidemiology comes from `01_epi_parameters.R`, which 07, 08, 09
and 10 read through `read_epi()` / `epi_days()`. **Nothing in the chain is
simulated any more** (2026-12-22): the WNV infection parameters were the last
placeholder.

## Abundance: the second approach (added 2026-12-21)

CLAUDE.md asks for two approaches and a comparison: first the community without
abundance, then with it. Both are **the same run** — only the weights that 09
multiplies the per-species day surfaces with differ, so 07 is never re-run for
the second one. `community_weights` in `00_settings.R`, or `--weights=` on the
command line, picks which:

| tag | weight of species *s* on day *n* | what it answers |
|---|---|---|
| `step1` | *W<sub>s</sub>(n) = P<sub>s</sub>·I<sub>s</sub>·f<sub>s</sub>(n)*, the epidemiology alone | where could the community have carried it — the **potential reach** |
| `ap` | abundance × prevalence × *W<sub>s</sub>(n)* | where are the **infectious birds** |

There used to be a third, `apc`, which multiplied in `AUC_above_PFU6` as host
competence. It was **removed on 2026-12-22**: the estimated WNV infection
parameters give competence as *P·I*, *I* being the AUC above the same
6 log₁₀ PFU/mL threshold divided by the infectious duration, so `apc` would
have counted competence twice. Asking for it now stops the run with that
message.

`08_species_weights.R` writes the two weights tables and a terms table with
every species' abundance, prevalence, *P*, *I* and the reason it carries no
weight; `13_compare_weighting.R` puts the weightings side by side.

**What each term is, and what is uncertain about it**

- **Abundance `A_s`** — the weekly eBird index of the species at the outbreak
  wetland: the layer of the week the outbreak falls in (`abundance_week()`),
  read at the wet start cells of 03 and summarised with `abundance_stat`
  (`mean`, the index of an average wet cell; `sum` sums the distinct 3 km eBird
  cells the wetland covers). It is **one number per species**, not a layer
  (decided with the user, 2026-12-21): weighting the start cells by abundance
  cell by cell would be more faithful and would mean re-running 07 for every
  species, for a difference that is small beside the open questions below.
  Whether the index is comparable **between** species is open question 4.2, and
  the step-2 ranking of species stands or falls with it.
- **Prevalence `v_s`** — `global_ratio` from `All_Species_Merged.xlsx`
  (`prevalence_source = "region"` takes the entry of `prevalence_region` in
  `regions_ratios` instead). Present for 46 of the 99 July species.
- **The epidemiology `W_s(n) = P_s · I_s · f_s(n)`** — from
  `01_epi_parameters.R`. *P* is the share of imputed viraemia curves that exceed
  6 log₁₀ PFU/mL, *I* the mean viraemia above that threshold while the bird is
  infectious (AUC excess ÷ infectious duration), and *f* the fraction of day *n*
  that falls inside the window *L … L+D* — so a window that opens mid-day
  contributes a part day and nothing is rounded to whole days. Over the 150
  covered kernel species *P* runs 0.23–0.65, *L* 1.72–2.43 d, *D* 1.47–2.24 d
  and *I* 0.62–1.39. Because *L* is never below 1.7 d and *L+D* never above
  4.3 d, **no species is infectious on day 1 and none after day 5**. The curves
  are imputed and **uncalibrated**: the relative ordering of species is the
  usable part, not the absolute level. This replaces `AUC_above_PFU6`, which is
  no longer read (answered questions 4.4 and 4.5).

**A species that cannot be weighted carries weight 0 and is named.** 08 writes
a row for every species of the run with a `status` saying why (`no_abundance_layer`,
`no_prevalence`, `abundance_zero`), 09 still treats a species
missing from the table as an error, and the message says what the dropped ones
were worth in step 1. At Doñana in July: 74 of the 99 species have a weekly eBird layer, the index is
> 0 at the wet cells for 42 of them, 46 have a prevalence, and **29 have both**,
so `ap` is a community of 29. The 70 that drop
out of `ap` are 71 % of the species in the step-1 community and about 74 % of
its weight summed over the days, so the two approaches differ in who
is in them as much as in how they are weighted (questions 4.1, 6.1). The
epidemiology filters nobody at Doñana: all 99 species of the July run have WNV
infection parameters (one, *Ixobrychus minutus*, through the synonym
*Botaurus minutus*); `epi_missing` in `00_settings.R` says what a species
without them is worth, and the default is 0.

**Two surfaces per day, not one** (question 4.10, now in `answered_questions.md`, decided with the user
2026-12-21): 09 writes `community_abs_{tag}_…` — `C_n` itself, the expected
number of infectious birds per cell in the units of the weights, which is
additive, summable over a city and comparable between days and sites — and
`community_{tag}_…`, the same thing normalised to sum to 1, which is what 10, 11
and 12 read and what step 1 means. On a day when every species is still latent —
day 1, always, the shortest latent period being 1.57 days — the absolute surface
is zeros, which is the right answer.

**The weighting is not part of `run_hash`.** The per-species surfaces do not
depend on it, so all weightings share one run folder and every file of 09–12
carries the tag instead (`community_ap_…`, `urban_arrival_{fit}_{src}_ap.csv`,
`run_summary_…_ap.png`). The envelope is now `community_envelope_{tag}_…`, so
envelopes written before 2026-12-21 are orphans.

## Which layer defines the wet parts (decided 2026-12-19)

The wet parts of the Ramsar sites are the **starting cells** of the whole model,
so `wet_source` matters more than its name suggests. Measured at Doñana with
`check_4_compare_wet_sources.R`:

| layer | wet cells | wet km² |
|---|---|---|
| `esri2020` (one year) | 429 | 162.8 |
| `esri5of7_2017_2023` (wet in ≥ 5 of 7 years) | 412 | 161.0 |
| **`proba2019`** (the default) | 301 | 149.3 |

Esri and PROBA overlap by only **Jaccard 0.30**. The 249 Esri-only cells are the
coastal/estuary ribbon (Esri water 42 %, a third of them partly sea), the 138
PROBA-only cells sit **inland in the marismas**, where Esri sees 2 % water and
0.5 % wetland. 174 of PROBA's Ramsar cells are *seasonal-only* — the class Esri
lacks. So Esri's year choice was never the main problem (`esri5of7` vs
`esri2020`: Jaccard 0.94); the missing seasonal water was.

`proba2019` comes from `spillover/data/ERProbaLLC2019Water/`, which
`02_download_layers.R` fills from Zenodo
[10.5281/zenodo.11164943](https://doi.org/10.5281/zenodo.11164943) — it unpacks
the two 1 km percentage layers out of the 446 MB archive and deletes the rest. It is Copernicus Global Land Service 100 m land cover, epoch 2019
(PROBA-V), aggregated to 1 km by ERGO; percentages 0–100 with 128 = no data.
**The trade-off**: PROBA is a single epoch (2019) where Esri is an annual series,
so we gave up matching the wetland year to the outbreak year, the persistence
rule, and currency against the 2025 suitability maps — in exchange for start
cells in the marshes rather than on the shoreline. 2019 is a somewhat dry year in
the Esri series (277 wet cells at Doñana against a 2017–2023 mean of 287, max 361
in 2018), so the extent is on the conservative side. The Esri rules stay in the
code (`wet_source`, `wet_esri_rule`) and `check_4` re-measures the difference.

Layer names carry the rule — `esri2020`, `esrimean2017_2023`,
`esri5of7_2017_2023`, `proba2019`, `copernicus2018` — and `wet_tag()` builds
them everywhere, so two definitions cannot be mixed. The wet settings are part
of `run_hash`, so a run made with other wet settings is never joined by a later
step.

## Decisions

- **Dispersal by grid convolution, not random starting points (2026-12-15).**
  The project plan (CLAUDE.md) was to draw 1000 random starting points per
  wetland and day, apply the kernel to each and resample 1000 points from the
  result for the next day. On a fixed 1 km grid this Monte Carlo procedure only
  approximates a quantity that can be computed exactly: the start surface
  convolved with the 2-D kernel. 07 therefore builds the start surface from the
  wet cells of the site (weighted by wet area), turns the fitted distance kernel
  into a 2-D cell-mass matrix (isotropic, g(r) = f(r) / 2πr, truncated at 50 m),
  convolves (FFT) and weights by habitat suitability (see the next decision for
  how the weighting is normalised); day n+1 repeats this with the day-n surface
  as start. Reasons:
  1. *No sampling noise:* with 100 (or 1000) points, short-distance species
     (mallard, median ~1 km) leave many wet cells without a start, and the tails
     of long-distance species (black stork) are speckled.
  2. *No noise accumulation over days:* resampling 1000 points each day adds new
     error every day; the convolution carries the full distribution forward.
  3. *No arbitrary number of points to choose and justify;* the result is the
     limit that 100 / 1000 points approximate, and it is easy to explain.
  4. *Fast and reproducible:* one FFT per species and day (Doñana: < 5 s per
     species incl. the black-stork kernel of 839 x 1049 cells), no random seed.
  Comparison (06, Doñana, 20 runs): share of probability mass in the wrong place
  vs. the convolution - mallard 76 % (100 points), 35 % (1000), 4 % (100,000);
  black stork 95 %, 69 %, 18 %.
  Checks in 05: kernel mass vs. the radial CDF and mass within the median
  distance (~0.5) are written to the stats CSV.
  Caveats: the kernel matrix assumes a constant cell size (lat/lon grid, see
  projection point below); mass beyond the kernel window (here the 99 % distance)
  is dropped and reported.

- **Habitat suitability is a choice among REACHABLE cells, not a global
  reweighting (decided 2026-12-21).** The weighting used to be applied after the
  convolution and normalised over the whole surface: `R_n = normalise(conv(R_{n-1}, K) × w)`.
  That makes the day-n surface depend on suitability raised to roughly the n-th
  power — a cell twice as good as its neighbour is 2× more likely on day 1 and
  2^n times by day n — which is a statement about the landscape, not about the
  bird, and it moves mass between places the bird could never fly between in a day.
  The weight is now normalised inside each origin's own kernel reach:

  ```
  Z = w ⊛ K                       (the reachable suitability of each origin)
  R_n = normalise(conv(R_{n-1} / Z, K) × w)
  ```

  Every origin keeps exactly its own mass and spends it among the cells it can
  actually reach, so suitability steers where a bird roosts **tonight** and that
  preference does not compound. Measured on the Doñana run, the regression of
  log(surface day n / surface day 1) on log(suitability) for *Anas platyrhynchos*
  fell from +1.40 (day 5) and +1.93 (day 8) to −0.06 and −0.02. The surface still
  sits above the mean suitability of what it can reach — for *Anas* by a constant
  0.0077 from day 2 on, where the old scheme climbed from 0.265 to 0.402.

  **This changed the results.** Controlled A/B (same two species, same site, same
  settings, only `one_day()`'s normalisation differing — the old and new chains
  were run side by side into `AB_old` / `AB_new` folders): `p_urban` fell 13 % on
  day 3 rising to 51 % on day 8 (0.000642 → 0.000315), `p_built_any` 21 % to 44 %
  (0.0333 → 0.0187). The effect grows with the day, as a compounding term should.
  Do NOT compare run folders across this change to measure it: `r6751da` predates
  the normalisation *and* several settings additions, so the difference between
  the folders is not attributable to any one of them.
  Both A/B figures were measured on an eight-day run under the epidemiology of
  the time; with the estimated parameters nothing is propagated past day 5, so
  the day-8 columns cannot be reproduced — the direction is what they show.
  07 reports `share_unreachable` and `mean_reachable_suit` per day so the
  normalisation can be audited; `mean_suit_of_surface` (formerly
  `mean_suit_where_defined`) is the surface's own mean suitability.

- **The roost kernel is borrowed, and checked rather than refitted (2026-12-21).**
  The fitted kernels are EXCURSION distances from the night roost, so the chain
  needs a roost-to-roost kernel, which is modelled as
  `K_roost = (1-stay)·K_excursion + stay·δ(0)` with `stay_share` from 04. It is
  not independently fitted. `check_6_roost_chain.R` tests it against the observed
  roost displacement at every lag: out of sample (lags ≥ 2, 485 species-lags)
  the median model/observed q90 ratio is 0.94, with 64 % of species-lags within
  a factor of 2. The 5 species flagged `below_grid` are high-fidelity birds
  whose observed q90 is 0.05–0.49 km, i.e. below one grid cell — they cannot be
  resolved on this grid rather than being mis-modelled, and they are kept out of
  the verdict. (Re-measured 2026-12-22 over lags 1–6; the earlier 0.93 / 51 %
  were over lags 1–14, before `n_days_max` dropped to 6.) Refitting a true
  roost-to-roost kernel is the better answer and belongs in the kernel delivery;
  until then the check is the guard.

- **The probability colour scale (decided 2026-12-21).** Every map of a probability
  surface — 05, 06, 07, 09, 10, 12 and `check_5` — now reads its legend from
  `scale_fill_prob()` / `prob_lims()` / `label_one_in()` in `00_kernel_functions.R`,
  so the maps cannot drift apart. Two changes against the old raw `log10` legend
  (`-4 -6 -8 -10 -12`): the labels say what the number means ("1 in 100K", i.e. the
  chance the surface puts the bird or the virus in that one 1 km cell), and the
  bottom of the colour range is FIXED at `prob_floor_log10 = -7` (1 in 10 million
  per cell) instead of being read from a 1–2 % quantile of the cell values.
  The fixed floor matters twice: these surfaces span ten or more orders of
  magnitude, almost all of it in a tail no one will act on, so a data-driven floor
  spent most of the palette there and the informative part came out as one flat
  mid-tone; and a floor that moves with the data makes two days, two species or
  two sites incomparable by colour. Everything rarer than the floor is drawn in
  the palest colour (legend: "1 in 10M or rarer"), not blank. `prob_lims()` falls
  back to three decades below a surface's own maximum if the whole surface is
  below the floor; `check_5` passes its own floor (`colour_decades` below the
  peak) because its rows differ in cell size. This is a display setting: it lives
  in `00_kernel_functions.R`, not `00_settings.R`, and moves no hash. The four
  candidates are in `spillover/docs/legend_options_demo.R`; option D was chosen.

## Open points

- **Projection (decide later):** for the Doñana test the kernels run on the lat/lon
  grid (EPSG:4326, 1/120°) of the habitat suitability maps; distances use geodesic
  offsets, but cells shrink east–west with latitude (~0.69 km² at 37° N, ~0.45 km² at
  60° N). Fine for the test region; before the EU run decide whether to switch to an
  equal-area grid (e.g. EPSG:3035) or process in latitude bands. This matters because the kernel is
  applied as a convolution with one kernel matrix per site, which assumes a constant
  cell size around the site.
- **Open questions:** `spillover/docs/open_questions.md` collects every open point
  (wetland definition, kernels, multi-day assumptions, community weighting, risk
  layers, data plumbing) with what the code assumes meanwhile.
  `spillover/docs/kernels/questions.md` is the detailed list for the kernel developer;
  `spillover/docs/archive/community_dispersal_approach.md` describes how species are combined.

- **Urban definition (decided 2026-12-20):** `urban_source <- "ghsl"`. 02 has run
  against the live JRC server (R2023A, epoch 2020), so 10 uses the EU/UN DEGURBA
  classes: urban = 30 (urban centre), suburban = 21–23 (urban cluster), rural =
  12–13 (low density rural and rural cluster; 11 very low density rural and 10
  water are left out). The Esri built-area stand-in stays in the code for
  comparison. Reasoning: `spillover/docs/archive/urban_arrival_proposal.md`.
- **Copernicus CLMS (parked 2026-12-20):** the portal was down on 2026-12-15 and
  PROBA has since answered the same question better (see above), so the two CLMS scripts
  moved to `spillover/scripts/reserve/` and `wet_source <- "copernicus"` only
  works after they have been run again. They were never tested against real CLMS
  data (lines marked `CHECK`).
- Ramsar data: `ramsar/features_published/`, downloaded by 02 from the RSIS
  GeoServer. It is republished as sites are designated, so 02 never refreshes a
  copy that is already there: a re-run must not change the wetlands under the
  results.
