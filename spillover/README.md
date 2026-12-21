# Where could the birds have carried it? Bird-borne WNV spread from a wetland

## Aim
A West Nile virus outbreak is detected among birds at a wetland. **How far could
the bird community of that wetland have carried the virus by the end of day 1,
day 2, day 3 …, and when does that reach a town?** For any wetland, any outbreak
date and any number of days (see `CLAUDE.md`):

- per species, a daily-distance **dispersal kernel** fitted to tracking data is
  applied to the wet cells of the wetland by grid convolution, and the bird
  chooses its next roost among the cells it can reach, weighted by **habitat
  suitability** for that month (the `hsm/` pipeline's maps);
- each species is carried for **its own** incubation and infectious window, so a
  species contributes only on the days it can actually transmit;
- the species are summed into a **community surface** per day, in two ways that
  are meant to be compared: every species counting equally (the potential reach)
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
| `spillover/data/abundance/` | weekly eBird abundance index per species, plus prevalence and competence (`All_Species_Merged.xlsx`) |
| `spillover/data/ramsar/` | Ramsar polygons (Ramsar Sites Information Service) |
| `spillover/data/ERProbaLLC2019Water/` | Copernicus/PROBA 100 m land cover 2019, aggregated to 1 km — defines the wet start cells |
| `spillover/data/ghsl/` | GHS-SMOD (degree of urbanisation) and GHS-POP, as downloaded by 02 |
| `spillover/data/hsm_maps/{set}/` | habitat suitability maps, `{Genus_species}_{MM}.tif`, copied from `hsm/results/maps/` |
| `spillover/data/grid_template_1km.tif` | the ~1 km grid as geometry only, written from a suitability map by `grid_template()`; 97 kB, so a script that needs the grid alone needs nothing else |
| `spillover/data/europe/Europe.gpkg` | land polygons, copied from `hsm/data/` |
| `spillover/results/` | everything the scripts write: `layers/`, `urban/`, `simulated/` and one folder per model run under `kernels/{region}/{run_hash}/` |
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
which sets the season) and `--weights=step1|ap|apc` (how the community is
weighted); the plain `YEAR` argument is the **land-cover** year, not the
outbreak date. `spillover/scripts/run_site.sh Donana 2020` runs the whole chain
for one site and writes one log per step.

Order: 01, 02 → 03 → 04 → 05, 06 → 07 → 08 → 09 → 10 → 11 → 12 → 13.

| | |
|---|---|
| 01–03 | the inputs: the (still simulated) epidemiology table, the downloads, and the wetland's wet starting cells |
| 04–06 | per species from the tracking data: step statistics, the day-1 surface, and the proof that convolution beats random starting points |
| 07 | the model proper: each species, day by day |
| 08–09 | what each species is worth in the community, and the community surface per day |
| 10–13 | when it reaches a town, the run summary, the four presentation figures, and the comparison of the weightings |

Each run writes into `results/kernels/{region}/{run_hash}/`, named after a hash
of every setting that changes a number, with `run_settings.csv` beside it. The
script table, the settings, the run folders and the decisions behind them are in
[`scripts/README.md`](scripts/README.md).

## Current state and points to keep in mind
- **The epidemiology is simulated.** `01_simulate_epi_table.R` writes placeholder
  incubation times and infectious periods. Nothing that depends on them is
  reportable until the real table arrives; every figure says so.
- **The surfaces are a reachability envelope, not a location.** The fitted
  kernels are excursion distances from the night roost, so a day surface says
  how far the virus *could* have been carried, not where the birds are
  (correction of 2026-12-16; `docs/how_it_works.md` §3).
- **Abundance makes a large difference and rests on an open question.** Of the 99
  species of the July Doñana run, 29 have both an abundance and a prevalence, and
  the weighted community is far more concentrated than the unweighted one.
  Whether the eBird index is comparable *between* species is unanswered
  (`docs/open_questions.md` 4.2), so step 2 is a comparison, not a result.
- **Competence is unusable as delivered.** `AUC_above_PFU6` is > 0 for 11 of the
  99 species and only one of those also has an abundance and a prevalence, so the
  `apc` weighting is a community of a single species (question 4.4).
- **Only species with a kernel from real tracking data are modelled** — there are
  no surrogate kernels, so a species without tracking data drops out.
- **No mosquitoes and no migration.** A bird surface is not a risk map, and
  migratory steps are filtered out by design.
- **Doñana is the development site**, and the only one configured; the other
  three report sites are not chosen yet (commented-out placeholders in `sites` in
  `00_settings.R`).
- **The current run folder holds a four-species test, not the full community.**
  The hashes changed on 2026-12-21 (paths left the hash), so everything from 04
  on was re-run — but 07 at the full 99 species has not been redone since. It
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
