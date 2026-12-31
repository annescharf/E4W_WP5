# Where could the birds have carried it? Bird-borne WNV spread from a wetland

> Rewritten 2026-12-27 for the rebuilt chain. The page it replaces described the
> **first build**, which is in [`archive/`](archive/README.md) unchanged and is
> still the place to look for any script of that build (`10_urban_arrival.R` to
> `14_data_coverage.R` carry numbers this build reuses), for `run_site.sh`,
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

Order: **01 → 02 → 03 → 04 → 05 → 06 → 07 → 08 → 09 → 10 → 11**, with 01 run once (it
downloads about a gigabyte), 04 needed by 06 and 07, and 09/10 reading the
rasters 06 and 07 leave on disk. `00_*.R` files are sourced and never run;
`side_*.R` are checks that nothing downstream reads.

| | |
|---|---|
| 01–04 | the inputs: the downloaded layers, the name crosswalk, the viraemic window per species, and what the tracking steps look like |
| 05 | one 1 km **start pixel** per site, and the week the three sites share |
| 06 | the chain for **two species per site**, day by day, in four variants |
| 07 | the same chain for **the community of the pixel**, in five variants |
| 08 | **the figure of 07**, and nothing else: it computes nothing |
| 09, 10 | **urban arrival**: how much of a day's surface is in town, which towns, how many people |
| 11 | **the show case**: a handful of species at one pixel; nothing downstream reads it |

Options are per script and are listed in each header;
[`scripts/README.md`](scripts/README.md) is the reference — every script, what
it needs, what it writes, and what is deliberately not the pipeline. Common
ones: `--sites=`, `--species=`, `--date=`, `--hsm-set=`, `--no-figure`.

Output goes to `results/{species_names,epidemiology,kernels,start_pixels,spread,community,urban_arrival_species,urban_arrival_community,urban,checks}/`.
09 and 10 had one shared `urban_arrival/` until 2026-12-28 and now have a folder each.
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
| `spillover/results/` | everything the scripts write (see the pipeline table above). What is there now was computed on the **2023** suitability maps: 06 on 2026-12-28, 07 on 2026-12-29. Folders ending `_old`, `_test5` or `_setA`/`_setB` are superseded runs kept for comparison |
| `spillover/local/` | only on your own machine: logs, `kernels_test/` (two species, the shape of the delivery), `kernels_synthetic/` (the eight invented species of `side_synthetic_kernels.R`) |
| `spillover/archive/` | the first build, untouched |

The maps and `Europe.gpkg` are copies of HSM products, and the duplication is
deliberate: only `spillover/` then has to go to Globus, and a default run reads
**nothing** from `hsm/` (2026-12-21).

## Current state and points to keep in mind

- **Three sites, one week.** Doñana, Haringvliet and Valle Averto, each one 1 km
  pixel, in the week of 2023-08-30 (05 chose it). 06 has run for two species at
  each. 07 has run **all three in full and with no tail cap** (2026-12-29,
  `--max-tail-km=Inf`): Doñana 42 species, Valle Averto 43, Haringvliet 38,
  **none dropped**. That run computed the fullest chain only
  (`kernel_hsm_viremia_abund`), so the four other variants are not on disk for
  the community; 06's four variants are.
- **The epidemiology is real but uncalibrated.** `W = P·I·f` per species per
  day, from the imputed viraemia curves at 6 log₁₀ PFU/mL. The curves are
  uncalibrated, so the **ordering** of species is usable and the absolute level
  is not. Prevalence is deliberately not in the weight.
- **The surfaces are a reachability envelope, not a location.** The fitted
  kernels are excursion distances from the night roost.
- **The tail cap is a local-work switch, and the run on disk does not use it.**
  `--max-tail-km=` drops every species whose 99.9 % step exceeds it — at 500 km
  that was 15 of 42 at Doñana, 16 of 43 at Valle Averto, 18 of 38 at
  Haringvliet, a community of residents and short-distance movers. Anne Scharf
  settled on 2026-12-28 that the cap is for local work only and the real run has
  none (questions 7.10 and 6.7); the default in `07_community_spread.R` is still
  500 km, so **a community run without `--max-tail-km=Inf` is capped and must be
  read as one**. `run_community_overnight.sh` and the Raven job both pass `Inf`.
- **The community map is a range, not a number** (2026-12-28, question 7.18;
  wording corrected the same day after an external review). `1 − ∏_s (1 − q_s)`
  assumes the species move independently of one another — they share the start
  pixel, the suitability map and the day's weather — so it is the
  **independence estimate**, not a bound: the Fréchet upper bound on a union is
  `min(1, Σ_s q_s)`, which with 38-43 species saturates at 1 over most reached
  cells and brackets nothing, so it is deliberately not used. 07 writes the
  genuine **comonotone lower bound** `max_s q_s` beside it. At Doñana the lower
  side is about **0.4-0.6** of the upper on the mapped
  `kernel_hsm_viremia_abund` chain on days 2-4 (median 0.57, 0.39, 0.40), so the
  dependence assumption moves the answer by about a factor of two. It is not one
  number: Valle Averto sits at 0.65-0.67 on those days, and at every site the
  last day is the highest (Doñana 0.73, Haringvliet 0.76, Valle Averto 0.90),
  when few species are still infectious and the sum is nearly one species wide.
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
