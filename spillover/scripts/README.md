# `spillover/scripts/` — what to run, in what order, and what is not the pipeline

Every script runs **from the project folder** (`E4W/`), never from this one:

```sh
Rscript spillover/scripts/05_start_pixels.R
```

The number is the whole convention:

| prefix | meaning |
|:--|:--|
| `00_` | **sourced, never run.** Shared settings and functions. Running one does nothing useful |
| `01_`–`09_` | **the pipeline**, in that order. Not every step needs every earlier one — the "needs" column below is the truth (07 does not need 06, 04 does not need 03, and 01 is needed only by 05, 08 and 09) |
| `side_` | **not the pipeline.** Nothing downstream reads their output; they can be run at any time, or never |

---

## The pipeline

| # | script | what it does | needs | writes |
|:--|:--|:--|:--|:--|
| 01 | `01_download_layers.R` | fetches the external layers (Ramsar, PROBA surface water, GHSL) into `data/`. **Run once**, and only if those folders are missing — it downloads about a gigabyte | the internet | `data/ramsar/`, `data/ERProbaLLC2019Water/`, `data/ghsl/`, and the cropped 1 km layers 08/09 actually read: `results/urban/ghsl_smod_{epoch}.tif`, `ghsl_pop_{epoch}.tif`, `download_log.txt` |
| 02 | `02_species_names.R` | resolves every species name the four deliveries use against the eBird 2024 taxonomy: one row per species, one column per delivery | `data/abundance/eBird_taxonomy_v2024.xlsx`, the four deliveries | `results/species_names/species_names.csv` (+ `_review`, `_unresolved`) |
| 03 | `03_epi_parameters.R` | checks the delivered WNV table and turns *L* and *D* into the viraemic window each species is flown for | 02, `data/estimated_WNV_infection_parameters/`, `data/kernels/Studies/` (the folder names are the species list) | `results/epidemiology/wnv_epi_parameters_kernel_species.csv` |
| 04 | `04_kernel_steps.R` | what the delivered tracking steps actually look like, per species: the quantiles the tail is cut at and the roost-fidelity share | `data/kernels/` (02, for the accepted names) | `results/kernels/kernels_ranges.csv` |
| 05 | `05_start_pixels.R` | picks **one 1 km start pixel per site** and the week: the pixel where the most species have all four data sets, in one week shared by the three sites. A tie is broken **at random** from `--seed=` (default 1), not by cell number (2026-12-28, question 7.17); `n_tied` and `tie_seed` are columns of `start_pixels_chosen.csv`, and the default seed reproduces the three published pixels | 02, 03, 04 is not needed; `data/sample_areas.gpkg`, water, maps, abundance | `results/start_pixels/` (the chosen pixels, the species at each, `start_pixels.png` and `start_pixels_overview.png` — the three sites on one map of Europe) |
| 06 | `06_species_spread.R` | the chain: from that pixel outwards, day by day, in four variants (kernel / + habitat / + viraemia / + both), for two species per site — one medium-stepping, one long-stepping | 02, 03, **04**, 05 | `results/spread/` (rasters per species, `spread_stats.csv`, `chain_checks.csv`, figures). Since 2026-12-28 it also writes `{variant}_cumulative_prob.tif` — `1 − ∏_d (1 − p_d·P·f)`, drawn as the figure's **cumulative row** (question 7.20) — and `spread_stats.csv` carries the mass accounting of 7.11: `mass_off_map`, `mass_no_suit`, `mass_kept_day` and the **compounded** `mass_kept_cum` |
| 07 | `07_community_spread.R` | the same chain for **every species at the pixel that passes the tail cap**, summed into one surface per day, in five variants — the fifth adds abundance. `--max-tail-km=500` is a machine limit and it is severe: 15 of 42 species dropped at Doñana, leaving 27; 16 of 43 at Valle Averto, leaving 27; 18 of 38 at Haringvliet, leaving 20 — every long-distance migrant among them, so a default run is a community of residents and short-distance movers. Needs more machine than 06: read its HPC note before running all three sites | 02, 03, **04**, 05 | `results/community/` (per site: the day surfaces, who was in and who was left out; `community_stats.csv`, `community_contribution.csv`, `community_species_urban.csv`, a figure per site). Since 2026-12-28 it also writes `envelope_{variant}_prob_day{d}.tif` — `max_s q_s`, the **lower Fréchet bound** that goes with the map's upper one (questions 7.18 and 4.9) — and `community_stats.csv` carries `prob_envelope_max` and `bound_ratio_q10/median/q90`. `--abund-scale=` (default 1) multiplies every abundance index, for variant 5's sensitivity run (question 7.19). |
| 08 | `08_urban_arrival_species.R` | how much of **one species'** day surfaces sits in urban, suburban and rural cells, which towns, and how many people live there. Measures the fullest chain only (`kernel_hsm_viremia`; `--variant=` picks another). No arrival *date*: the first day each stated level is passed, and whether it stays passed | 06, and 01 for the GHSL layers | `results/urban_arrival_species/urban_arrival_species.csv`, `urban_first_day_species.csv`, `urban_patches_species.csv`, a figure per species and site |
| 09 | `09_urban_arrival_community.R` | the same for **the community** surfaces of 07, for the fullest chain only (`kernel_hsm_viremia_abund`; `--variant=` picks another). Since 2026-12-28 the shares are measured on the **probability** surface the maps colour, with the absolute ones kept beside them under an `_abs` suffix and a `measured_on` column (question 7.21), and the figure carries a **population-exposure panel**, `Σ P(cell)×people(cell)` (question 5.2). Unlike in 08 the variants here really do differ — the weight is per species, so it changes which birds the sum is made of — so comparing two of them means two runs | 07, and 01 for the GHSL layers | `results/urban_arrival_community/urban_arrival_community.csv`, `urban_first_day_community.csv`, `urban_patches_community.csv`, a figure per site with four rows: the day maps, the zone curves and town bars, the per-species urban curves (07's `community_species_urban.csv`) and the per-day stacked bars of species by distance band (07's `community_contribution.csv`) |

**04 is easy to forget and 06 stops without it** — it holds the tail cut and the
roost-fidelity share for every species. It used to be called
`summarise_real_kernels.R` and sat outside the numbering, which is exactly how
that dependency stayed invisible.

A full run from nothing, with `01` already done:

```sh
Rscript spillover/scripts/02_species_names.R      # seconds
Rscript spillover/scripts/03_epi_parameters.R     # seconds
Rscript spillover/scripts/04_kernel_steps.R       # ~1 minute
Rscript spillover/scripts/05_start_pixels.R       # ~35 seconds
Rscript spillover/scripts/06_species_spread.R     # ~35 minutes, ~500 MB of rasters
Rscript spillover/scripts/07_community_spread.R   # hours - read its HPC note first
Rscript spillover/scripts/08_urban_arrival_species.R      # ~1 minute a species
Rscript spillover/scripts/09_urban_arrival_community.R    # ~30 seconds a site
```

08 and 09 read the settlement layers `01` writes into `results/urban/`. If that
folder is empty, `Rscript spillover/scripts/01_download_layers.R
--skip=ramsar,proba` builds them from the zips already in `data/ghsl/` without
downloading anything.

**`redraw` — every one of 06, 07, 08 and 09 takes it** (2026-12-28): the
figures again from the rasters and tables already on disk, computing and
measuring nothing and writing no table. Use it whenever only plotting code has
changed.

```sh
Rscript spillover/scripts/07_community_spread.R redraw --sites=Donana
```

What it is worth, measured on this machine:

| script | full | `redraw` |
|:--|--:|--:|
| 07, Doñana (27 species) | 25 min of convolution | **74 s** |
| 09, one site | ~32 s | 13 s |
| 08, one species | 19 s | 17 s |

So it is 07 that it exists for. In 08 and 09 the cost was never the measuring —
it is ggplot rendering the maps, which a redraw still has to do — and the switch
buys certainty rather than time: nothing is re-measured and no table is
rewritten. 07's redrawn figure was checked byte-for-byte against the full run's.

08 and 09 keep the one piece of drawing furniture that would otherwise cost a
settlement context — the town outlines — in `cache/*.gpkg` beside their figures,
named by GHSL epoch. A redraw therefore opens no GHSL layer at all; a cache miss
builds that one context and says so.

**Every map in 06-09 colours a probability** (2026-12-28): the chance that an
infectious bird is in that 1 km cell **on that day**. For one species that is
`p_d(x) · P(s) · f(s,d)`, written by 06 as `{variant}_prob_day{d}.tif`; for a
community it is `1 − ∏_s (1 − q_s)`, written by 07 as the same file name. Both
are exact — no Poisson step — and the intensity `I(s)` is deliberately not in
either, because `I = AUC excess / D` is a viral load and cannot stand in a
probability. The bird-days and share surfaces the maps used to show are still
written (`_reach_` in 06, `_abs_` and the normalised file in 07) and are where
`I` lives. A per-day row can fade at its right-hand end as a species stops being
infectious; that is the epidemiology ending, not the virus retreating — and
since 2026-12-28 **06's figure carries a cumulative row beside it**,
`1 − ∏_d (1 − p_d·P·f)` from `{variant}_cumulative_prob.tif`, so the two
readings can be compared (question 7.20; whether the row stays is still
to be decided). The cumulative reading treats the days as independent, which
they are not — one bird, one trajectory — so it is an upper bound (3.16).

**07 writes both sides of the bracket** (2026-12-28, questions 7.18 and 4.9;
named correctly 2026-12-28 after a review — they are not both Fréchet bounds).
`{variant}_prob_day{d}.tif` is `1 − ∏_s (1 − q_s)`, the INDEPENDENCE ESTIMATE,
which is above the truth only if the species are positively dependent — the
Fréchet upper bound is `min(1, Σ_s q_s)`, deliberately not drawn because with 27
species it saturates at 1;
`envelope_{variant}_prob_day{d}.tif` is `max_s q_s`, the LOWER bound you get
if they move in lockstep. The gap is not small: at Doñana the lower side is
**0.445–0.465** of the upper on the fully weighted `kernel_hsm_viremia_abund`
chain, days 2–4, and `bound_ratio_q10/median/q90` in `community_stats.csv`
reports it per day. (A figure of 0.31 for the kernel+habitat chain was quoted
here until 2026-12-28; it is withdrawn — the run that produced it was
overwritten by the abundance run, which shared its filename, so nothing on disk
supports it. Re-measure with `--variant=kernel_hsm` before quoting it again.) On a log colour scale the two maps look alike, which is
why the number is reported rather than left to the picture.

**The map colours are fixed**, on two ranges (`00_kernel_functions.R`,
2026-12-27): `prob_lims_species` = 10⁻⁸ … 1 for every day surface 06 draws, and
`prob_lims_community` = 10⁻⁶ … 1 for 07's. Within a script two days, two species
and two sites can be compared by colour, and each figure carries **one** bar;
across the two scripts they cannot, because a community of some 27 species
reaches much higher than one bird does, and a range wide enough for both leaves
each of them flat. Figures made before that date
were stretched to their own maximum and have to be redrawn before they are shown
beside a new one. The **synthetic** figures are the one exception and are meant
to be: `side_check_convolution.R` stretches each to its own range, because the
eight invented species span ranges no shared scale could hold. 08 and 09 draw their maps on the same two ranges — 08 on
`prob_lims_species`, 09 on `prob_lims_community` — so an urban panel and the
spread panel it came from carry the same colours. 07's day window is the longest
viraemic period among the species that survive its drops, under the provider's
cap `n_days_max` = 6 (2026-12-27; it does not bind on the delivered table, and
`epi_days()` warns if it ever does).

## Sourced, never run

| script | holds |
|:--|:--|
| `00_settings.R` | the paths and constants more than one script needs, the two vintages (`abundance_year` = 2023, `hsm_set` = `"2023"` since 2026-12-28 — both 2023 now, and `--hsm-set=2025` reads the other set on disk), `grid_template()`, the species-name helpers (`read_names()`, `name_key()`, `name_as()`) and the epidemiology helpers (`epi_days()`, `epi_weights()`, which returns both the bird-days weight `weight` and the probability weight `weight_prob`) |
| `00_kernel_functions.R` | the kernel maths: the distance families, `kernel_matrix()`, `kernel_pair()`, the FFT convolution, `conv_day()` (the habitat-weighted day) and the shared map scales |
| `00_urban_functions.R` | everything 08 and 09 share: the GHS-SMOD zones, `urban_levels` (and since 2026-12-28 `urban_level_head` = 0.001, the level the text names — question 5.5), `urban_context()` (mask, people, town patches and distances for one window), `urban_row()` (what a day surface is worth in each zone), `first_day_table()` and the figure pieces. **Town patches are built on urban centres alone since 2026-12-28** (question 7.12): urban + suburban made the whole Randstad one table row. The zone shares and the map outlines are unchanged and still urban + suburban |

Two rules these files live by: a constant moves into `00_settings.R` when a
**second** script needs it, not before; and a formula exists in exactly one
place — `W(s,d)` is in `00_settings.R` and nowhere else.

## Side scripts

| script | what it is for |
|:--|:--|
| `side_synthetic_kernels.R` | invents eight species whose truth is known and writes them in the delivered shape, so the chain can be run on data whose answer can be computed by hand |
| `side_check_convolution.R` | runs the chain on those synthetic species and checks the closed-form identities. Needs `side_synthetic_kernels.R` first. The same identities run inside 06 on the real species, into `chain_checks.csv` |
| `side_check_bounds.R` | draws 07's comonotone lower bound and independence estimate side by side with their ratio, from rasters 07 has already written: `--site=`, `--variant=`, `--days=`. Writes `results/checks/envelope_bounds/`, the figure the briefing in `../docs/question_species_dependence.md` embeds (question 7.18) |

None of the three is read by the pipeline. They exist so that a claim about the
chain can be tested where the right answer is known rather than argued about —
and, for `side_check_bounds.R`, so that the size of an assumption can be seen
rather than asserted. It draws its maps on **07's** scale and palette
(`prob_lims_community`, magma reversed), so a panel of it can be laid beside a
panel of 07 or 09; its ratio panel is deliberately another palette, because a
dimensionless 0–1 fraction is not a probability and should not be coloured like
one.

---

## `deliverable/` — the figures of D5.6 (2026-12-28)

| script | what it is for |
|:--|:--|
| `deliverable/fig_spillover_buildup.R` | redraws what 06-09 have already written, in the shape the deliverable needs: the three sites side by side, one row per variant. Computes nothing, measures nothing, writes no table |

It writes six files into `results/overleaf/`, which are then copied by hand into
the Overleaf project (`overleaf/README.md` outside this folder is the upload log):
`fig_sites.pdf`, `fig_buildup_species_maps.png`, `fig_buildup_species_curves.pdf`,
`fig_buildup_community_maps.png`, `fig_buildup_community_curves.pdf` and
`fig_buildup_abundance_mixture.pdf`. `--day=`, `--species=` and `--only=` pick
what is drawn.

It differs from the pipeline's own figures in two ways that are the point of it:
**no figure carries a title**, because a LaTeX caption says what the figure is
and a title inside the image would repeat it in another typeface; and **the
panels of one column share a window**, the box holding 99 % of that column's
kernel-only surface, so that the narrowing habitat causes is visible as
narrowing instead of each panel being re-zoomed to its own spread. The colour
limits are the pipeline's fixed ones (`prob_lims_species`, `prob_lims_community`),
so a panel here and a panel of 06's or 07's figure are the same number in the
same colour.

**The folder is not called `overleaf`** (2026-12-28): `.gitignore` carries a bare
`overleaf` rule, which matches a directory of that name *anywhere*, so a script
under `spillover/scripts/overleaf/` could never be committed. It was written
there first and renamed for exactly that reason. `hsm/scripts/overleaf/` keeps
its name because all of `hsm/` is outside this repository's record anyway.

---

## The summary tables accumulate (2026-12-27)

`spread_stats.csv`, `chain_checks.csv`, `community_stats.csv`,
`community_contribution.csv` and the three tables of each of
`results/urban_arrival_species/` and `results/urban_arrival_community/`
used to be rewritten whole on every run, so a run with `--sites=` or
`--species=` left the table holding that subset while the figures of everything
else sat beside it. They now go through `write_keyed()` (`00_settings.R`): the
rows this run produced **replace the rows with the same keys and leave the rest
alone**. Re-running a case updates it; running one case no longer erases the
others.

**A column change no longer erases them either (fixed 2026-12-28).** Until that
day the merge ran only if the old and new column sets were identical, and
anything else fell through to a one-line `message()` and a whole-file
overwrite. Adding `abund_scale` to `community_stats.csv` during 2026-12-28 did
exactly that: the Haringvliet run erased Doñana and Valle Averto, and the table
on disk now holds one site of three. The merge now tolerates differing columns
— a column missing on one side is NA for those rows — and announces the change
instead of discarding the rows. **If you see `merging … across a column
change`, that is the new behaviour working.** Only a table with no key column
is still replaced.

### Columns added on 2026-12-28, after an external review

| table | column | what it is |
|:--|:--|:--|
| `spread_stats.csv` | `mass_redistributed_day` | the share of the day's probability that landed beyond the maps' extent or on a cell with no suitability value, and was handed back to the reachable suitable cells. **Moved, not lost** — the day's surface still sums to 1 |
| `spread_stats.csv` | `mass_redistributed_cum` | the share relocated **at least once** up to this day, `1 − ∏(1 − d)`. This is what the 60.5 %-by-day-5 figure at Doñana actually measured |
| `spread_stats.csv` | `mass_kept_day` / `mass_kept_cum` | **meaning changed.** They used to subtract the redistributed share and so reported it as loss. They now count only the two real leaks — origins with nowhere suitable to go, and the 1e-12 floor — and therefore sit at essentially 1. A value far below 1 is now worth investigating |
| `urban_arrival_community.csv` | `unit` / `unit_abs` | `unit` is the unit of the headline columns, which since 7.21 are measured on the **probability** surface; `unit_abs` belongs to the `_abs` family beside them. `unit` used to name the absolute unit over a probability measurement |
| `urban_patches_community.csv` | `measured_on` | which surface the patch rows were taken on. They were read off the absolute surface while the three panels beside them had moved to the probability one |
| `envelope_bounds_{site}__{variant}.csv` | `ratio_min`, `ratio_max` | the extremes of the bound ratio. The quantiles alone could not support the statement that was being made from them ("no cell within 10 %"), which is a claim about the maximum. **The variant is now in the filename too** — without it, a second run overwrote the first |

For the same reason **08 takes its work list from the folders**, not from
`spread_stats.csv` — one `run_settings.csv` per site, the species are its
subfolders, the days are the rasters in them. 09 already did this for 07.

One column was renamed with it: `week_from_03` → `week_from_05` in
`spread_stats.csv` and `run_settings.csv`. The week comes from 05; "03" was the
archived number of that step. An older `spread_stats.csv` on disk will not be
read by `06 redraw` until 06 has been run once to rewrite it.

---

## Numbering, and what it used to be

The numbers changed on **2026-12-26** (Anne Scharf), so that the pipeline reads
in run order and the side scripts are visibly not in it. Anything written
before that date — the decision log especially — uses the old names:

| before | now |
|:--|:--|
| `02_download_layers.R` | `01_download_layers.R` |
| `00_species_names.R` | `02_species_names.R` |
| `01_epi_parameters.R` | `03_epi_parameters.R` |
| `summarise_real_kernels.R` | `04_kernel_steps.R` |
| `03_start_pixels.R` | `05_start_pixels.R` |
| `04_species_spread.R` | `06_species_spread.R` |
| `make_synthetic_kernels.R` | `side_synthetic_kernels.R` |
| `check_1_convolution_synthetic.R` | `side_check_convolution.R` |

The old first build is in `spillover/archive/scripts/`, with its own README. Its
`check_1_built_patches.R` is a different script from today's
`side_check_convolution.R`; the names collided until this rename.

**Keep this file true in the same edit that changes a script's inputs, outputs
or number** — that is a rule of `E4W/CLAUDE.md`, and until 2026-12-26 it could
not be obeyed, because this file did not exist while four other documents linked
to it.
