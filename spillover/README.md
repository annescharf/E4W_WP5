# Where could the birds have carried it? Bird-borne WNV spread from a wetland

> **Being rebuilt (2026-12-23).** The scripts and documents this page describes
> were moved unchanged into [`archive/`](archive/README.md) to start again from
> a clean slate for a new, narrower aim. `scripts/` and `docs/` are empty but
> for `docs/kernels/`; nothing runs until the new chain is written, and this
> page is rewritten for the new aim once it is settled. Everything below
> describes the **archived** first build. See
> [`../collaboration/decision_log.md`](../collaboration/decision_log.md).

## Aim
A West Nile virus outbreak is detected among birds at a wetland. **How far could
the bird community of that wetland have carried the virus by the end of day 1,
day 2, day 3 …, and when does that reach a town?** For any wetland, any outbreak
date and any number of days (see `CLAUDE.md`):

- per species, a daily-distance **dispersal kernel** fitted to tracking data is
  applied to the wet cells of the wetland by grid convolution, and the bird
  chooses its next roost among the cells it can reach, weighted by **habitat
  suitability** for that month (the `hsm/` pipeline's maps);
- each species is carried for **its own** latent and infectious window, so a
  species contributes only on the days it can actually transmit, and by how much
  it can transmit on each of them;
- the species are summed into a **community surface** per day, in two ways that
  are meant to be compared: the epidemiology alone (the potential reach)
  and weighted by **abundance × prevalence** at the wetland (where the infectious
  birds are);
- the result is read as a map, as distance reached per day, and as the share of
  it that has arrived in urban and suburban areas.

## Folders

| Folder | Content |
|---|---|
| `spillover/scripts/` | the pipeline, one step per script, plus `run_site.sh` and the checks. Its [`README.md`](scripts/README.md) is the reference: every script, the settings, the run folders |
| `spillover/docs/` | the reasoning: what is decided, what is open, the kernel correspondence, the proposals, and the write-up for partners |
| `spillover/data/` | every input the chain reads — one level, one folder per source, and the folder that goes to Globus. [`data/README.md`](data/README.md) lists each with its size and origin |
| `spillover/data/kernels/Studies/{Genus_species}/` | fitted daily-distance kernels and the raw daily steps, 191 species (delivered 2026-12-17) |
| `spillover/data/abundance/` | weekly eBird abundance index per species, plus prevalence (`All_Species_Merged.xlsx`; its `AUC_above_PFU6` competence column is no longer read) |
| `spillover/data/estimated_WNV_infection_parameters/` | the delivered viraemia-curve estimates (1597 species) and `details_table.txt`, the whole epidemiology of the chain — read by 01 |
| `spillover/data/ramsar/` | Ramsar polygons (Ramsar Sites Information Service) |
| `spillover/data/ERProbaLLC2019Water/` | Copernicus/PROBA 100 m land cover 2019, aggregated to 1 km — defines the wet start cells |
| `spillover/data/ghsl/` | GHS-SMOD (degree of urbanisation) and GHS-POP, as downloaded by 02 |
| `spillover/data/hsm_maps/{set}/` | habitat suitability maps, `{Genus_species}_{MM}.tif`, copied from `hsm/results/maps/` |
| `spillover/data/grid_template_1km.tif` | the ~1 km grid as geometry only, written from a suitability map by `grid_template()`; 97 kB, so a script that needs the grid alone needs nothing else |
| `spillover/data/europe/Europe.gpkg` | land polygons, copied from `hsm/data/` |
| `spillover/results/` | everything the scripts write: `layers/`, `urban/`, `epidemiology/` (the table of 01), `wetness_shares/` (only if the parked Copernicus route is revived), `kernels/step_stats/{step_hash}/` (per species, region-independent), one folder per model RUN under `kernels/{site}/runs/{YYYY-MM-DD_HHMM}_{run_hash}/`, each with a `figures/` subfolder from 12, an index of them in `kernels/{site}/runs_index.csv`, and the check scripts' own folders under `checks/{site}/` (`simulated/` holds the retired placeholder epidemiology and is read by nothing) |
| `spillover/local/` | only on your own machine: logs, `kernels_test/` (two species, the shape of the delivery) |

The maps and `Europe.gpkg` are copies of HSM products, and the duplication is
deliberate: only `spillover/` then has to go to Globus, and a default run needs
nothing from the habitat suitability half of the repository (2026-12-21). The
one thing outside that rule is the Esri land-cover class shares, which stay in
`hsm/data/env/landcover_annual_classes/` and are read only by the comparison
options (`wet_source = "esri"`, `urban_source = "esri"`, `check_1`) — 02 used to
read them for a grid and takes it from `grid_template()` instead.

## Pipeline (`spillover/scripts/`)

All scripts are run from the top folder (`E4W/`), e.g.
`Rscript spillover/scripts/07_species_days.R 2020 --site=Donana`. Every script
takes `--site=NAME` (which wetland), `--date=YYYY-MM-DD` (when the outbreak is,
which sets the season) and `--weights=step1|ap` (how the community is weighted;
a third, `apc`, was removed on 2026-12-22); the plain `YEAR` argument is the **land-cover** year, not the
outbreak date. `spillover/scripts/run_site.sh Donana 2020` runs the whole chain
for one site and writes one log per step.

Order: 01, 02 → 03 → 04 → 05, 06 → 07 → 08 → 09 → 10 → 11 → 12 → 13.

| | |
|---|---|
| 01–03 | the inputs: the WNV infection parameters per species, the downloads, and the wetland's wet starting cells |
| 04–06 | per species from the tracking data: step statistics, the day-1 surface, and the proof that convolution beats random starting points |
| 07 | the model proper: each species, day by day |
| 08–09 | what each species is worth in the community, and the community surface per day |
| 10–13 | when it reaches a town, the run summary, the four presentation figures, and the comparison of the weightings |

**Each run writes into its own folder**, `results/kernels/{site}/runs/{YYYY-MM-DD_HHMM}_{run_hash}/`
— the moment it started plus a hash of every setting that changes a number, with
`run_settings.csv` and `run_log.csv` (which script wrote here, when, with which
arguments) beside the results, and every run of the site listed in
`runs_index.csv`. Running 07 twice is two folders, never a mix; `--run=ID`
continues an existing one. The check scripts are not runs and write under
`results/checks/{site}/{check}/{stamp}_{what}/`, one folder per invocation. The
script table, the settings, the run folders and the decisions behind them are in
[`scripts/README.md`](scripts/README.md).

## Current state and points to keep in mind
- **The epidemiology is real but uncalibrated** (since 2026-12-22).
  `03_epi_parameters.R` derives, per species, the probability *P* of reaching
  infectious viraemia, the latent period *L*, the infectious duration *D* and the
  mean infectious intensity *I*, from the imputed viraemia curves at 6 log₁₀
  PFU/mL in `data/estimated_WNV_infection_parameters/` — for 150 of the 191
  kernel species and all 99 of the July Doñana run. Each species contributes
  *W = P·I·f* on each day, *f* being the fraction of the day inside *L … L+D*.
  The curves are **uncalibrated**, so it is the ordering of species that is
  usable, not the absolute level; every figure says so. Host competence is the
  `P·I` inside that weight: the old `AUC_above_PFU6` column and the `apc`
  weighting it fed are gone (answered questions 4.4 and 4.5). The last simulated
  input in the chain is gone with them.
- **The surfaces are a reachability envelope, not a location.** The fitted
  kernels are excursion distances from the night roost, so a day surface says
  how far the virus *could* have been carried, not where the birds are
  (correction of 2026-12-16; `docs/how_it_works.md` §3).
- **Abundance makes a large difference and rests on an open question.** Of the 99
  species of the July Doñana run, 29 have both an abundance and a prevalence, and
  the weighted community is far more concentrated than the unweighted one.
  Whether the eBird index is comparable *between* species is unanswered
  (`docs/open_questions.md` 4.2), so step 2 is a comparison, not a result.
- **Only species with a kernel from real tracking data are modelled** — there are
  no surrogate kernels, so a species without tracking data drops out.
- **No mosquitoes and no migration.** A bird surface is not a risk map, and
  migratory steps are filtered out by design.
- **Doñana is the development site**, and the only one configured; the other
  three report sites are not chosen yet (commented-out placeholders in `sites` in
  `00_settings.R`).
- **No run folder exists for the current settings.** The newest one on disk
  (`kernels/Donana/rc3b151`) is a 74-species, 10-day run of the *simulated*
  epidemiology. The epidemiology overhaul of 2026-12-22 moved both hashes —
  `step_hash` is now `rfc291e` and `run_hash` `r00b900` — so 04 onwards has to be
  re-run before anything is quoted. 07 at the full 99 species is the expensive
  part: it
  took 57 minutes for 100 species at one site, so it is a long local run rather
  than an impossible one; Europe-wide across sites and months is HPC work
  (`docs/validation.md` §6, open question 6.5).
- **Software:** R with data.table, terra, sf, ggplot2, patchwork, tidyterra,
  readxl, digest.

## Where the decisions and the open questions live

[`collaboration/`](../collaboration/) (top level) holds `decision_log.md` — every
decision, newest first, with who decided and why — and `working_together.md`,
which says what each side must write down so that two people with two AI
assistants keep one record. What is still undecided is in
[`docs/open_questions.md`](docs/open_questions.md), each row saying what the code
assumes meanwhile. [`docs/README.md`](docs/README.md) says which document holds
what: the method, the measured numbers, the limitations, the questions.
