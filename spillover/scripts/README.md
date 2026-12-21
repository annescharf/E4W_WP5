# Spillover scripts

Starting areas (wet parts of Ramsar sites) and target areas (built-up patches) on the
~1 km grid of the habitat suitability models (1/120°, EPSG:4326), and the dispersal
model that runs on them: how far the bird community of a wetland could have carried
West Nile virus after day 1, 2, 3 … See `../docs/decided_steps.md` for the
approach and `../docs/open_questions.md` for what is still open.

## When the outbreak happens

**One setting: the `date` field of the site in `00_settings.R`** (default
`"2025-07-15"`). Everything seasonal is derived from it, so the season is written
down once:

| derived | used by | at 2025-07-15 |
|---|---|---|
| `hsm_set` | which suitability run is read | `2025` |
| `hsm_month` | the monthly suitability map that weights every day | `7` |
| `abundance_week()` | the weekly eBird layer step 2 of 08 will read (`abundance_file()`) | `2023-07-12` (the layers are a 2023 epoch, matched by day of year) |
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

The `YEAR` argument of 02 and the check scripts is something else: the **land-cover** year of
the Esri layers (2017–2023 only), i.e. the state of the landscape, not the season
of the outbreak.

## The four report sites

The report covers **four wetlands, not all of Europe**. Each is one entry in
`sites` in `00_settings.R` — a Ramsar id, the outbreak date, and either a map
extent or `NA` to derive one from the Ramsar polygons plus a buffer. Pick the
site for a run with `--site=NAME`, which every script accepts:

```bash
Rscript spillover/scripts/07_species_days.R 2020 --site=Donana
spillover/scripts/run_site.sh Donana 2020 --layers     # whole chain, one site
spillover/scripts/run_site.sh Donana 2020 --from 09    # restart part way
```

`run_site.sh` runs 02 → 11 in order for one site (`--layers` builds the starting
cells with 02 and runs checks 1–3, needed once per site; without it the run
starts at 04 and reuses them) and writes one log per step to
`spillover/local/logs/`. It leaves out everything that is not per-site: 01 (the
epidemiology table), 03 (GHSL) and checks 4, 5 and 6. `--from 02` (or a check)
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
`Rscript spillover/scripts/02_ramsar_wetlands.R 2020`, and use paths relative to it.
**All settings are in `00_settings.R`** — the site table, the outbreak date and
the thresholds (02 and the checks) as well as species, kernel choice, number of days and
suitability maps (04–11) — so the
scripts agree with each other; only what is specific to one script (e.g. the numbers
of random points in 06) is set in that script. Doñana is the site the scripts are
developed on; the other three report sites run with `--site=NAME` once they are
in the table. A Europe-wide run (`active_site <- NULL`, `region <- NULL`) is
still possible but is not what the report needs, and belongs on the HPC.

| Script | What it does | Output (`spillover/results/…`) |
|---|---|---|
| `00_settings.R` | the site table, the outbreak date and every shared setting; helpers `list_ramsar()`, `site_extent()`, `abundance_week()`, `day_date()`, `read_epi()`, `epi_days()`, `epi_weights()` | – |
| `00_kernel_functions.R` | shared kernel functions (sourced by 05–11 and the checks): reading the fits, circular kernel window, site selection, palette | – |
| `01_simulate_epi_table.R` | WNV parameters per species (incubation, transmission, infectious period, infectious day window) — **simulated placeholders** until the real table arrives. Read by 07, 08 and 09 through `read_epi()`, so it decides how long each species runs and when it counts | `simulated/epidemiology/` |
| `02_ramsar_wetlands.R YEAR` | Ramsar sites on the ~1 km grid of the suitability maps (`hsm_grid()`), and their wet parts = **starting cells** (`wet_source`: `proba` by default, `esri`, `copernicus`; `--wet=` overrides) | `layers/{region}/ramsar_*` |
| `03_download_ghsl.R` | download GHS-SMOD (degree of urbanisation) and GHS-POP and put them on the ~1 km grid; no account needed. Region-independent: once for all sites | `urban/ghsl_*` |
| `04_kernel_step_stats.R` | per-species step statistics from the raw tracking data: tail cut-off, roost fidelity, and the observed roost-displacement benchmark | `kernels/step_stats/{step_hash}/` |
| `05_kernel_day1_surface.R YEAR` | day-1 ROOST surface per species from the wet cells of one Ramsar site (grid convolution), weighted by monthly habitat suitability. Reports distances twice: `*_excursion` (the fitted kernel) and `*_effective` (the kernel mixed with roost fidelity, i.e. what the map actually shows — 63 of 99 species have an effective median of 0 km) | `kernels/{region}/{run_hash}/conv_day1_*` |
| `06_validate_convolution.R YEAR` | figure for partners: 100 / 1000 random starting points vs. convolution, with error (TVD) over 20 runs for 100–100,000 points; a few species only (`cmp_n`), spanning the range of kernel widths | `kernels/{region}/{run_hash}/compare_points_convolution_*` |
| `07_species_days.R YEAR` | the reachability envelope per species, day by day, by repeated convolution (kernel → × suitability → renormalise). Each species runs for **its own** incubation + infectious window (`use_epi`), not a flat number of days | `kernels/{region}/{run_hash}/days/conv_*` |
| `08_community_surface.R YEAR` | community surface per day = sum of the per-species day surfaces **weighted by how infectious each species is that day** (0 while it incubates), plus envelope and per-species share by distance band | `kernels/{region}/{run_hash}/community/community_*` |
| `09_urban_arrival.R YEAR` | how much of the community is in urban / suburban / rural areas each day (GHS-SMOD classes 30 / 21–23 / 12–13), when it passes a stated level, which built-up areas first, population exposure | `kernels/{region}/{run_hash}/urban/`, mask in `urban/{region}/` |
| `10_run_summary.R YEAR` | the whole run in three panels (reach per day, the check against the tracking data, probability in built-up area), read from the result tables of 07/09 rather than the rasters | `kernels/{region}/{run_hash}/days/run_summary_*` |
| `11_result_figures.R YEAR` | the four presentation figures of a finished run, each standalone and captioned for a report or a slide: **fig 1** where the virus could be (map, with the 50 % / 90 % containment outlines, towns and a scale bar; `--days=` picks the days), **fig 2** how fast it moves out and how many species are infectious each day, **fig 3** which species carries it how far, **fig 4** when it reaches a town and which towns. Reads only result tables and the community rasters; a figure whose input is missing is skipped | `kernels/{region}/{run_hash}/figures/fig{1-4}_*` |
| `run_site.sh SITE [YEAR]` | runs the whole chain for one site (`--layers`, `--from NN`, `--date=`) | `spillover/local/logs/` (not under `results/`) |

**Order: 01 → 02, 03 → 04 → 05, 06 → 07 → 08 → 09 → 10 → 11.**

* **01** writes the epidemiology table. It is an input, not a stage of the model:
  re-run it only when the parameters change, but note that 07, 08 and 09 read it.
* **02** builds the starting cells, **03** downloads the urban layers. Both
  describe the landscape, both come before anything is modelled; 03 is
  region-independent and only has to run once for all four sites.
* **04** must run before 05, 06 and 07: it supplies the per-species tail cut-off
  and roost fidelity they need.
* **05** is a single day and **06** validates the convolution against random
  points; neither is needed by 07, so both can be skipped on a production run.
* **07** is the model proper (per species, per day), **08** combines the species
  into the community, **09** asks when it reaches a town, **10** summarises the
  whole run as a diagnostic, **11** draws the result for a report or a slide.
  10 and 11 both read tables only: 10 asks "is this run trustworthy?", 11 asks
  "what does this run say?" - keep them apart, a diagnostic panel on a slide and
  a presentation figure in a review are both the wrong way round.

`09` stops when the GHSL layers are missing; the built-area stand-in
(`urban_source` in `00_settings.R`) has to be chosen deliberately.

### Checks — not pipeline steps

Nothing downstream reads what these write. They describe the layers or justify a
setting, and are run when you want to look at something, not to produce a result.
The numbering says so: `check_N_*` instead of a step number.

| Script | What it is for | Output (`spillover/results/…`) |
|---|---|---|
| `check_1_built_patches.R YEAR` | built-up patches with ≥ 1 km² built area, from the Esri shares of HSM 05a. The urban side of the model uses GHS-SMOD (03/09) instead, so this is a description of the landscape | `layers/{region}/built_*` |
| `check_2_plot_layers.R YEAR` | one map per layer of 02 and check 1 | `layers/{region}/plots/` |
| `check_3_patch_summary.R YEAR` | number and size of patches per layer | `layers/{region}/patch*_{year}.csv` |
| `check_4_compare_wet_sources.R YEAR` | compares the wet-part definitions (Esri year, Esri persistence, PROBA) that 02 has written — the evidence behind `wet_source`. Needs 02 run once per source | `layers/{region}/compare_wet_sources*` |
| `check_5_kernel_cases.R` | the kernel chain, days 1–5, for four contrasting species: small vs large daily step, rarely vs often changes roost. Single point start, blank grid, so the two numbers that drive the spread (kernel window and `stay_share`) can be seen separately. Three figures, each adding one layer: **step 1** the kernel alone, **step 2** + a habitat field applied once a day as in 07, **step 3** + the epidemiology (own day count per species, days drawn at weight × probability, so incubating days are blank). Steps 2–3 end each row with a panel of the habitat field. The field is synthetic and identical for all four species — not a habitat model, and no relation to any species; the real maps enter at 05 and 07. The epidemiology is the simulated table of 01. Also **asserts** the kernel machinery against independent references: `conv_fft` vs a direct convolution, a delta kernel, the kernel's total mass vs the analytic truncated CDF, and the kernel matrix vs a Monte Carlo draw. It exits non-zero if any of them disagrees. Needs 04 | `kernels/step_stats/{step_hash}/check_kernel_cases*` |
| `check_6_roost_chain.R` | checks the **chained** roost kernel against the tracking data: Monte-Carlo-chains `K_roost = (1-stay)·K + stay·δ` for lags 1…`n_days_max` and compares its q90 against the roost displacement 04 measured at the same lag. Lag 1 is calibration (`stay_share` is fitted on it); lags ≥ 2 are out of sample. Exits non-zero if the out-of-sample median ratio leaves [0.5, 2.0]. Species whose observed q90 is under one grid cell are flagged `below_grid` and left out of the verdict. Needs 04 | `kernels/step_stats/{step_hash}/roost_chain_check_*` |

Checks 1–3 run with `run_site.sh … --layers`; checks 4, 5 and 6 are run by hand.

`spillover/scripts/reserve/` holds the two Copernicus CLMS scripts (`copernicus_download.R`, `copernicus_wetness_1km.R`).
They are out of the pipeline since 2026-12-20 — PROBA answers the same question
without the portal — and kept in case the HRL Water & Wetness layers are wanted
later.

## Where a run's output goes

Since 2026-12-19 every model run writes into its own folder:

```
spillover/results/kernels/step_stats/{step_hash}/     04  (per species, region-independent)
spillover/results/kernels/{region}/{run_hash}/        05, 06
                                   .../days/       07
                                   .../community/  08
                                   .../urban/      09   (03's layers stay in spillover/results/urban/)
```

`run_hash` is six characters of a hash over every setting that changes the
result (`run_settings` in `00_settings.R`), and each folder carries a
`run_settings.csv` listing them in full. Same settings → same folder, so a rerun
is a true rerun; change `tail_rule`, `suit_step`, `kernel_pick` or anything else
in that list and the output lands somewhere new instead of silently overwriting.
`step_hash` covers only what 04 depends on, so changing e.g. `suit_step` does
not force it to run again.

Both hashes changed on 2026-12-21, when the suitability normalisation changed
and `use_epi`, `n_days_max`, `yr`, the epidemiology table's digest and the GHSL
classes were added to the settings they cover: `step_hash` is now **r999941**
and `run_hash` **r565fb5** for the default Doñana settings. Folders from before
that date are orphaned — they are still on disk and still valid for the settings
that made them, but nothing in the current pipeline reads them. **Doñana has to
be re-run** (04 is done; 07 onwards at the full species count is HPC work).

The species list is **not** in the hash — per-species surfaces are reused when
the list grows or shrinks — so 08 writes `community_species.csv` and records
`n_species` / `species_hash` in its statistics, because the community sum is the
one output that depends on who is in it.

## Kernel data (`spillover/data/raw/kernels/`, delivered 2026-12-17)

The scripts read the real fits for 191 species, one folder per species under
`spillover/data/raw/kernels/Studies/{Genus_species}/`:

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
a test run. The only simulated input left is the epidemiological table
(`01_simulate_epi_table.R`), which 07, 08 and 09 read through `read_epi()` / `epi_days()`.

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

`proba2019` comes from `spillover/data/raw/ERProbaLLC2019Water/` — unzip the
Zenodo archive [10.5281/zenodo.11164943](https://doi.org/10.5281/zenodo.11164943)
there. It is Copernicus Global Land Service 100 m land cover, epoch 2019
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
of `run_hash`, so changing them produces a new run folder.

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
  07 reports `share_unreachable` and `mean_reachable_suit` per day so the
  normalisation can be audited; `mean_suit_of_surface` (formerly
  `mean_suit_where_defined`) is the surface's own mean suitability.

- **The roost kernel is borrowed, and checked rather than refitted (2026-12-21).**
  The fitted kernels are EXCURSION distances from the night roost, so the chain
  needs a roost-to-roost kernel, which is modelled as
  `K_roost = (1-stay)·K_excursion + stay·δ(0)` with `stay_share` from 04. It is
  not independently fitted. `check_6_roost_chain.R` tests it against the observed
  roost displacement at every lag: out of sample (lags ≥ 2) the median
  model/observed q90 ratio is 0.93, with 51 % of species-lags within a factor of
  2. The ~23 species that look persistently too narrow are high-fidelity birds
  whose observed q90 is 0.05–0.46 km, i.e. below one grid cell — they cannot be
  resolved on this grid rather than being mis-modelled. Refitting a true
  roost-to-roost kernel is the better answer and belongs in the kernel delivery;
  until then the check is the guard.

- **The probability colour scale (decided 2026-12-21).** Every map of a probability
  surface — 05, 06, 07, 08, 09, 11 and `check_5` — now reads its legend from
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
  layers, data plumbing) with who can answer it and what the code assumes meanwhile.
  `spillover/docs/kernel_questions.md` is the detailed list for the kernel developer;
  `spillover/docs/community_dispersal_approach.md` describes how species are combined.

- **Urban definition (decided 2026-12-20):** `urban_source <- "ghsl"`. 03 has run
  against the live JRC server (R2023A, epoch 2020), so 09 uses the EU/UN DEGURBA
  classes: urban = 30 (urban centre), suburban = 21–23 (urban cluster), rural =
  12–13 (low density rural and rural cluster; 11 very low density rural and 10
  water are left out). The Esri built-area stand-in stays in the code for
  comparison. Reasoning: `spillover/docs/urban_arrival_proposal.md`.
- **Copernicus CLMS (parked 2026-12-20):** the portal was down on 2026-12-15 and
  PROBA has since answered the same question better (see above), so the two CLMS scripts
  moved to `spillover/scripts/reserve/` and `wet_source <- "copernicus"` only
  works after they have been run again. They were never tested against real CLMS
  data (lines marked `CHECK`).
- Ramsar data: `ramsar/features_published/` (Ramsar Sites Information Service,
  `features_published.zip`).
