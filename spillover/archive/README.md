# `spillover/archive/` — the first build of the spillover model

**Archived 2026-12-23 (Anne Scharf).** Everything that was in
`spillover/scripts/` and `spillover/docs/` up to that date was moved here
unchanged, to start the model again from a clean slate for a new, narrower aim.
Nothing was deleted: this folder *is* the record, and the rebuild is expected to
reuse large parts of it — whole scripts in some cases, single functions in
others.

Three things were deliberately **not** archived and are still live:

| Still live | Why |
|---|---|
| `spillover/docs/kernels/` | the correspondence with the kernel developer (Nina). What was asked and answered is true whatever the aim; annotate, never rewrite. |
| `spillover/data/` and its `README.md` | the inputs themselves, unchanged. |
| `collaboration/`, `spillover/README.md`, the top-level `README.md` | the shared record and the orientation texts; rewritten for the new aim rather than restarted. |

`hsm/` was not touched and must not be: it may be read, never modified.

---

## What is in here

### `scripts/` — the pipeline as it stood

Numbered chain `01, 02 → 03 → 04 → 05, 06 → 07 → 08 → 09 → 10 → 11 → 12 → 13`,
plus `14`, driven by `run_site.sh`. `scripts/README.md` is the full description:
arguments, run folders, hashing, the four report sites, how long each step takes.

| Script | What it does |
|---|---|
| ~~`00_settings.R`~~ | **moved back into `spillover/scripts/` on 2026-12-25** — it holds `grid_template()`, which writes `data/grid_template_1km.tif`, and the paths `02` needs. No longer here |
| `00_kernel_functions.R` | the dispersal-kernel functions shared by 05–13, incl. the common probability colour scale |
| `00_start_chain_functions.R` | shared code for the "what does the kernel alone do to a start surface" checks (10, 11) |
| ~~`01_epi_parameters.R`~~ | **moved back into `spillover/scripts/` on 2026-12-25** — the one place that checks the delivered WNV table, holds the synonym list and writes the per-species window; `03` and `04` read it. Reduced on the way: the `has_hsm_*` columns (03 supersedes them) and the `epi_missing` fallback are gone. No longer here |
| ~~`02_download_layers.R`~~ | **moved back into `spillover/scripts/` on 2026-12-25** — it is the only script that obtains anything in `spillover/data/` (Ramsar, PROBA surface water, GHSL). No longer here |
| `03_ramsar_wetlands.R` | Ramsar sites and their wet parts on the ~1 km grid: the starting cells |
| `04_kernel_step_stats.R` | per-species step statistics from the raw tracking data (incl. `stay_share`) |
| `05_kernel_day1_surface.R` | day-1 roost surface per species from the wet parts of one site |
| `06_validate_convolution.R` | random starting points vs. grid convolution: the size of the sampling error |
| `07_species_days.R` | the reachability envelope per species, day by day, by convolution |
| `08_species_weights.R` | each species' weight in the community: abundance × prevalence × competence |
| `09_community_surface.R` | the community dispersal surface per day, `C_n` |
| `10_urban_arrival.R` | when the virus reaches urban areas (GHS-SMOD) |
| `11_run_summary.R` | cross-species summary of a finished run |
| `12_result_figures.R` | presentation figures of a finished run |
| `13_compare_weighting.R` | step 1 against the abundance-weighted result |
| `14_data_coverage.R` | which species have which data, month by month |
| `check_1` … `check_12` | the checks: built patches, layer plots, patch sizes, wet-source comparison, kernel cases, roost chain, `stay_km` sensitivity, water patches, the four case species, kernel-alone from one pixel and from one wetland, synthetic kernels with a known truth |
| `reserve/` | parked, never retired into the chain: the simulated epidemiology table (replaced by real estimates 2026-12-22) and the two Copernicus CLMS scripts (parked 2026-12-20) |

### `results/` — the outputs of the first build

Moved in on 2026-12-23, after the scripts and docs (8.8 GB, not in git, on
Globus): `kernels/ layers/ urban/ epidemiology/ wetness_shares/ coverage/
checks/ simulated/`. Everything in it was produced by `archive/scripts/` and can
be rebuilt from `spillover/data/`; a run is identified by the `run_hash` in its
`run_settings.csv`, so nothing here is overwritten by the new chain, which
writes to a fresh `spillover/results/`.

### `docs/` — the method and the reasoning

| Document | What it holds |
|---|---|
| `how_it_works.md` | the method: what the model computes and why |
| `start_surfaces.md` | where each day starts from, and what each later day is convolved from |
| `roosts.md` | what a "roost" is, how "stayed" is decided, the nocturnal-species gap |
| `validation.md` | what was measured: test runs, comparisons, check results — the numbers behind the decisions |
| `limitations.md` | what the model does not do, decided and accepted |
| `open_questions.md` | what was undecided on 2026-12-23, and what the code assumed meanwhile |
| `answered_questions.md` | the settled questions, keeping their numbers |
| `for_collaborators.md` | the model for partners who do not read code |
| `pipeline_steps.md`, `decided_steps.md` | stubs pointing at what replaced them |
| `hsm_species_list*.csv`, `legend_options*` | the species list used, and the colour-legend trial |
| `archive/` | the older archive, kept nested: proposals since decided (`community_dispersal_approach.md`, `urban_arrival_proposal.md`, `decisions_due_full_kernel_set.md`) and the originals of the documents reorganised on 2026-12-21 |
| `*.html` | rendered copies, not in git before the move |

---

## Reading this before rebuilding

The rebuild starts from what was learned here, not from zero. Four things in
particular are settled and should not be re-derived (the reasoning is in
`collaboration/decision_log.md`, the numbers in `docs/validation.md`):

1. **Dispersal is a grid convolution**, not 1000 random starting points — the
   same quantity without sampling noise (2026-12-15; `06` measures the gap).
2. **Suitability is a choice among reachable cells**,
   `R_n = normalise(conv(R_{n-1}/Z, K) × w)` with `Z = w ⊛ K`, so it does not
   compound to suitability^n (2026-12-21).
3. **The surfaces are a reachability envelope**, not where the birds are:
   `sl_` is the farthest point reached from the night roost in a day
   (Nina, 2026-12-16) — hence the two-level roost + excursion chain.
4. **Only species with a kernel fitted from real tracking data** are modelled;
   no surrogates (2026-12-15).

Whatever the new aim turns out to need, `00_settings.R`, `00_kernel_functions.R`
and `01_epi_parameters.R` are the most reusable pieces, and `docs/validation.md`
is the one document whose numbers would have to be measured again from scratch.

*Nothing in this folder is edited. If something here is superseded, the new
document says so; the archive stays as it was written.*
