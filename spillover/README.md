# Where could the birds have carried it? Bird-borne WNV spread from a wetland

> Rewritten 2026-12-27 for the rebuilt chain. The page it replaces described the
> **first build**, which is in [`archive/`](archive/README.md) unchanged and is
> still the place to look for anything numbered 10 and up, for `run_site.sh`,
> for the run-hash folders and for the documents the handbook used to point at.

## Aim

A West Nile virus outbreak is detected among birds at a wetland, in **one 1 km
pixel**. Birds of that pixel's community get infected and carry the virus
outwards. **How likely is it to be in each surrounding pixel on each day of the
viraemic window, and how much of that has arrived in a town?**

- per species, a daily-distance **dispersal kernel** fitted to tracking data is
  applied by grid convolution, twice a day: `roost_d = roost_{d-1} ⊛ K_roost`,
  which carries the state, and `reach_d = roost_d ⊛ K_move`, a read-out of where
  the bird could have been during that day;
- **habitat suitability** for that month (the `hsm/` pipeline's maps, the
  **2023** set since 2026-12-28) chooses among the cells the bird can reach, at
  **both** steps — decided 2026-12-27, and the largest single lever on every
  urban number;
- each species is carried for **its own** latent and infectious window, and
  contributes `W(s,d) = P(s)·I(s)·f(s,d)` on each day it can transmit;
- the species are summed into a **community surface** per day, in five variants
  that add one data set at a time, the last weighting by **abundance** at the
  pixel;
- the result is read as a map, as distance reached per day, and as the share of
  the surface sitting in urban, suburban and rural cells, with the towns and the
  people in them named.

Every map colours the **same quantity**: the chance that an infectious bird is
in that 1 km cell **on that day** (2026-12-28). For one species that is
`p_d · P · f`; for a community, `1 − ∏_s (1 − q_s)`. Both are exact; the
intensity `I` is deliberately left out, because a viral load cannot stand in a
probability, and it is kept in the bird-days surfaces beside them.

There is **no arrival date**. The model gives a probability surface, so "the
virus has reached a town" is only defined against a stated level, and nothing
here is monotone in the day — a species leaves when its viraemic window closes,
so a day-5 map can be fainter than a day-2 one.

## Pipeline (`spillover/scripts/`)

Every script runs **from the project folder** (`E4W/`), never from inside
`scripts/`:

```sh
Rscript spillover/scripts/06_species_spread.R --sites=Donana
```

Order: **01 → 02 → 03 → 04 → 05 → 06 → 07 → 08 → 09**, with 01 run once (it
downloads about a gigabyte), 04 needed by 06 and 07, and 08/09 reading the
rasters 06 and 07 leave on disk. `00_*.R` files are sourced and never run;
`side_*.R` are checks that nothing downstream reads.

| | |
|---|---|
| 01–04 | the inputs: the downloaded layers, the name crosswalk, the viraemic window per species, and what the tracking steps look like |
| 05 | one 1 km **start pixel** per site, and the week the three sites share |
| 06 | the chain for **two species per site**, day by day, in four variants |
| 07 | the same chain for **the community of the pixel**, in five variants |
| 08, 09 | **urban arrival**: how much of a day's surface is in town, which towns, how many people |

Options are per script and are listed in each header;
[`scripts/README.md`](scripts/README.md) is the reference — every script, what
it needs, what it writes, and what is deliberately not the pipeline. Common
ones: `--sites=`, `--species=`, `--date=`, `--hsm-set=`, `--no-figure`.

Output goes to `results/{species_names,epidemiology,kernels,start_pixels,spread,community,urban_arrival_species,urban_arrival_community,urban,checks}/`.
08 and 09 had one shared `urban_arrival/` until 2026-12-28 and now have a folder each.
There are **no run folders and no run hashes** in this build; each script writes
`run_settings.csv` beside its results saying what that folder was made with.

## Folders

| Folder | Content |
|---|---|
| `spillover/scripts/` | the pipeline, one step per script, plus the sourced `00_*` files and the `side_*` checks. [`README.md`](scripts/README.md) is the reference |
| `spillover/docs/` | `open_questions.md` (what is undecided, and what the code assumes meanwhile) and `answered_questions.md` (what is decided — the rows move there when answered, 2026-12-28), `question_species_dependence.md` (a briefing on question 7.18 for people outside the project), `rebuild_plan.md`, the synthetic-species documents, `kernels/` |
| `spillover/data/` | every input the chain reads — one folder per source, and the folder that goes to Globus. [`data/README.md`](data/README.md) lists each with its size, origin and reader |
| `spillover/data/kernels/Studies/{Genus_species}/` | fitted daily-distance kernels and the raw daily steps, 191 species (delivered 2026-12-17) |
| `spillover/data/abundance/` | weekly eBird abundance index per species (`All_Species_Merged.xlsx` holds prevalence; its `AUC_above_PFU6` column is no longer read, and prevalence is **not** in the weight) |
| `spillover/data/estimated_WNV_infection_parameters/` | the delivered viraemia-curve estimates (1597 species) and `details_table.txt`, the whole epidemiology of the chain — read by **03** |
| `spillover/data/ghsl/` | GHS-SMOD (degree of urbanisation) and GHS-POP zips, downloaded by **01**, which also writes the cropped 1 km layers to `results/urban/` |
| `spillover/data/ERProbaLLC2019Water/` | Copernicus/PROBA 100 m land cover 2019, aggregated to 1 km — defines the eligible start cells, read by **05** |
| `spillover/data/ramsar/` | Ramsar polygons. Context only: **no script in the live chain reads them** |
| `spillover/data/hsm_maps/{set}/` | habitat suitability maps, `{Genus_species}_{MM}.tif`, copied from `hsm/results/maps/`. The set in use is **`2023`** (`hsm_set`), 4705 maps; the older `2025/` is still on disk but no longer used |
| `spillover/data/sample_areas.gpkg` | the three wetlands 05 chooses a pixel inside |
| `spillover/data/grid_template_1km.tif` | the ~1 km grid as geometry only (`grid_template()`), 97 kB |
| `spillover/data/europe/Europe.gpkg` | land polygons, copied from `hsm/data/` |
| `spillover/results/` | everything the scripts write (see the pipeline table above). **What is there now was computed on the superseded 2025 suitability maps** and is replaced by the rerun (`docs/open_questions.md`, 7.15) |
| `spillover/local/` | only on your own machine: logs, `kernels_test/` (two species, the shape of the delivery), `kernels_synthetic/` (the eight invented species of `side_synthetic_kernels.R`) |
| `spillover/archive/` | the first build, untouched |

The maps and `Europe.gpkg` are copies of HSM products, and the duplication is
deliberate: only `spillover/` then has to go to Globus, and a default run reads
**nothing** from `hsm/` (2026-12-21).

## Current state and points to keep in mind

- **Three sites, one week.** Doñana, Haringvliet and Valle Averto, each one 1 km
  pixel, in the week of 2023-08-30 (05 chose it). 06 has run for two species at
  each. 07 has run **all three in full** at the default 500 km tail cap
  (2026-12-28): Doñana 27 species of 42, Valle Averto 27 of 43, Haringvliet 20
  of 38. Every species left out was dropped by that cap alone, so the three are
  comparable with each other and each is a community of residents and
  short-distance movers — see question 7.10.
- **The epidemiology is real but uncalibrated.** `W = P·I·f` per species per
  day, from the imputed viraemia curves at 6 log₁₀ PFU/mL. The curves are
  uncalibrated, so the **ordering** of species is usable and the absolute level
  is not. Prevalence is deliberately not in the weight.
- **The surfaces are a reachability envelope, not a location.** The fitted
  kernels are excursion distances from the night roost.
- **The community is capped, for now.** `--max-tail-km=500` drops every species
  whose 99.9 % step exceeds it — 15 of 42 at Doñana, 16 of 43 at Valle Averto,
  18 of 38 at Haringvliet. A community run under the
  default cap is a community of residents and short-distance movers, and must be
  read as one. **Anne Scharf settled on 2026-12-28 that the cap is for local
  work only and the final run goes to an HPC with no cap** (open questions 7.10
  and 6.7), so this is a temporary state and not a modelling choice.
- **The community map is a range, not a number** (2026-12-28, question 7.18;
  wording corrected the same day after an external review). `1 − ∏_s (1 − q_s)`
  assumes the species move independently of one another — they share the start
  pixel, the suitability map and the day's weather — so it is the
  **independence estimate**, not a bound: the Fréchet upper bound on a union is
  `min(1, Σ_s q_s)`, which with 27 species saturates at 1 over most reached
  cells and brackets nothing, so it is deliberately not used. 07 writes the
  genuine **comonotone lower bound** `max_s q_s` beside it. At Doñana the lower
  side is about **0.45** of the upper on the mapped
  `kernel_hsm_viremia_abund` chain (days 2–4), so the dependence assumption
  moves the answer by about a factor of two.
- **About 40 % of the probability has been MOVED by day 5 — and almost none of
  it lost** (2026-12-28, question 7.11; corrected the same day after an external
  review). Mass landing where the suitability map has no value, or beyond the
  maps' extent, is handed back to the reachable suitable cells: the day's
  surface still sums to 1. `mass_redistributed_cum` in `spread_stats.csv` is the
  share relocated at least once — about 40 % by day 5 for *Ciconia nigra* at
  Doñana — and `mass_kept_cum` is what is genuinely left, which is ~1, the only
  leaks being origins with nowhere suitable to go and the 1e-12 floor.
- **Europe is the scope; birds reaching the edge are pushed back inland**
  (2026-12-28, question 7.14). The maps stop at latitude 35 °N, and what
  lies south of that line is Morocco, not sea — Doñana sits 210 km from it. The
  size of that redistribution is now reported as `mass_off_map` (0.27 % a day at
  Doñana) rather than absorbed silently.
- **Only species with a kernel from real tracking data are modelled.** No
  surrogate kernels, so a species without tracking data drops out — including
  most of the bridge species that would matter for spillover into a city.
- **No mosquitoes and no migration.** A bird surface is not a risk map, and
  migratory steps are filtered out by design.
- **A bird in a town is not an outbreak.** That needs a competent mosquito and a
  susceptible host there — 5.2, answered and now in
  `docs/answered_questions.md`, with its livestock-layer residue under "Loose
  ends" in `docs/open_questions.md`.
- **Software:** R with data.table, terra, sf, ggplot2, patchwork, tidyterra,
  ggspatial, ggrepel, readxl.

## Where the decisions and the open questions live

[`collaboration/`](../collaboration/) (top level) holds `decision_log.md` — every
decision, newest first, with who decided and why — and `working_together.md`,
which says what each side must write down so that two people with two AI
assistants keep one record. What is still undecided is in
[`docs/open_questions.md`](docs/open_questions.md) and, once settled,
[`docs/answered_questions.md`](docs/answered_questions.md), each row saying what the code
assumes meanwhile.
