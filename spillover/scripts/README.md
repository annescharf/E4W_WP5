# `spillover/scripts/` — what to run, in what order, and what is not the pipeline

Every script runs **from the project folder** (`E4W/`), never from this one:

```sh
Rscript spillover/scripts/05_start_pixels.R
```

The number is the whole convention:

| prefix | meaning |
|:--|:--|
| `00_` | **sourced, never run.** Shared settings and functions. Running one does nothing useful |
| `01_`–`11_` | **the pipeline**, in that order. Not every step needs every earlier one — the "needs" column below is the truth (07 does not need 06, 04 does not need 03, and 01 is needed only by 05, 09, 10 and 11). **08 is a plotting step**: it draws what 07 has written, computes nothing, writes no table, and nothing reads it. **11 is the end of the line**: it is a show case, and nothing reads it |
| `side_` | **not the pipeline.** Nothing downstream reads their output; they can be run at any time, or never |

**Renumbered 2026-12-30** (Anne Scharf). The figure of 07 joined the sequence
where it is run, and what followed moved up by one. Older entries of the
decision log and of `answered_questions.md` use the old numbers:

| until 2026-12-30 | now |
|:--|:--|
| `plot_07_community.R` | `08_plot_community.R` |
| `08_urban_arrival_species.R` | `09_urban_arrival_species.R` |
| `09_urban_arrival_community.R` | `10_urban_arrival_community.R` |
| `10_species_show_case_spread.R` | `11_species_show_case_spread.R` |
| `raven/` | `HPC/` |

> **The suitability maps are the 2023 set** (`hsm_set <- "2023"` in
> `00_settings.R`, since 2026-12-28, when that set was delivered and the 2025
> one was dropped). Suitability, abundance and the default date are all 2023;
> the PROBA water layer (2019) and the GHSL settlement and population layers
> (epoch 2020) are the two that are not.
>
> **Every number quoted in this file, and everything now in `../results/`, was
> measured on the superseded 2025 maps.** They are kept as the last known
> values, not as results of the current model, and are owed a re-measurement by
> the three-site rerun (`docs/open_questions.md`, 7.15).


**On the HPC.** `spillover/scripts/HPC/` holds everything for the Raven run
of 07 (2026-12-29): `setup_raven.sh` (links `spillover/data` to the Globus copy
at `/nexus/posix0/MVPR-anenvi/E4Warning`, so **no path in the pipeline
changes** — unlike `hsm/`, which keeps a second settings file), one array task
per site in `07_community.slrm`, and a README with what to
copy up and what to expect. 07 gained `--par-species=N` for it: the species are
computed N at a time in forked workers while the fold stays serial, which is
exact because a sum, a product and a maximum are associative — checked at
Haringvliet with 6 species, `--par-species=1` against 4, all rasters
bit-identical and all five CSVs equal. It defaults to 1, so a local run is
unchanged. 07 also stopped requiring `ggplot2`, `patchwork` and `tidyterra`
(it draws nothing since the figure moved to `08_plot_community.R`): they are
loaded only if the container has them.

---

## The pipeline

| # | script | what it does | needs | writes |
|:--|:--|:--|:--|:--|
| 01 | `01_download_layers.R` | fetches the external layers (Ramsar, PROBA surface water, the GeoNames gazetteer, GHSL) into `data/`. **Run once**, and only if those folders are missing — it downloads about a gigabyte. `--skip=` takes `ramsar`, `proba`, `gazetteer`, `ghsl` | the internet | `data/ramsar/`, `data/ERProbaLLC2019Water/`, `data/gazetteer/geonames_cities1000.csv` (the place names of 10's patch bars, added 2026-12-29), `data/ghsl/`, and the cropped 1 km layers 09/10 actually read: `results/urban/ghsl_smod_{epoch}.tif`, `ghsl_pop_{epoch}.tif`, `download_log.txt` |
| 02 | `02_species_names.R` | resolves every species name the four deliveries use against the eBird 2024 taxonomy: one row per species, one column per delivery | `data/abundance/eBird_taxonomy_v2024.xlsx`, the four deliveries | `results/species_names/species_names.csv` (+ `_review`, `_unresolved`) |
| 03 | `03_epi_parameters.R` | checks the delivered WNV table and turns *L* and *D* into the viraemic window each species is flown for | 02, `data/estimated_WNV_infection_parameters/`, `data/kernels/Studies/` (the folder names are the species list) | `results/epidemiology/wnv_epi_parameters_kernel_species.csv` |
| 04 | `04_kernel_steps.R` | what the delivered tracking steps actually look like, per species: the quantiles the tail is cut at and the roost-fidelity share | `data/kernels/` (02, for the accepted names) | `results/kernels/kernels_ranges.csv` |
| 05 | `05_start_pixels.R` | picks **one 1 km start pixel per site** and the week: the pixel where the most species have all four data sets, in one week shared by the three sites. A tie is broken **at random** from `--seed=` (default 1), not by cell number (2026-12-28, question 7.17); `n_tied` and `tie_seed` are columns of `start_pixels_chosen.csv`, and the default seed reproduces the three published pixels | 02, 03, 04 is not needed; `data/sample_areas.gpkg`, water, maps, abundance | `results/start_pixels/` (the chosen pixels, the species at each, `start_pixels.png` and `start_pixels_overview.png` — the three sites on one map of Europe) |
| 06 | `06_species_spread.R` | the chain: from that pixel outwards, day by day, in four variants (kernel / + habitat / + viraemia / + both), for two species per site — one medium-stepping, one long-stepping | 02, 03, **04**, 05 | `results/spread/` (rasters per species, `spread_stats.csv`, `chain_checks.csv`, figures). Since 2026-12-28 it also writes `{variant}_cumulative_prob.tif` — `1 − ∏_d (1 − p_d·P·f)`, drawn as the figure's **cumulative row** (question 7.20) — and `spread_stats.csv` carries the mass accounting of 7.11: `mass_off_map`, `mass_no_suit`, `mass_kept_day` and the **compounded** `mass_kept_cum` |
| 07 | `07_community_spread.R` | the same chain for **every species at the pixel that passes the tail cap**, summed into one surface per day, in five variants — the fifth adds abundance. `--max-tail-km=500` is a machine limit and it is severe: 15 of 42 species dropped at Doñana, leaving 27; 16 of 43 at Valle Averto, leaving 27; 18 of 38 at Haringvliet, leaving 20 — every long-distance migrant among them, so a default run is a community of residents and short-distance movers. Needs more machine than 06: read its HPC note before running all three sites | 02, 03, **04**, 05 | `results/community/` (per site: the day surfaces, who was in and who was left out; `community_stats.csv`, `community_contribution.csv`, `community_species_urban.csv`, and since 2026-12-29 `community_species_patch.csv` and `community_patches.csv` — one species' surface summed over each named built-up patch, and the patch key (`pid`, `place`, distance, km², people, coordinates) — which are what 10's panel E builds its town-level probability from, so **a folder written before that day has no panel E probability and 10 falls back to the summed bars**. It also gained `--out-dir=`, because every table here is keyed by site: a `--max-species=` trial run into the default folder replaces that site's real rows.) **No figure since 2026-12-29** — that is `08_plot_community.R`, the row below. Since 2026-12-28 it also writes `envelope_{variant}_prob_day{d}.tif` — `max_s q_s`, the **lower Fréchet bound** that goes with the map's upper one (questions 7.18 and 4.9) — and `community_stats.csv` carries `prob_envelope_max` and `bound_ratio_q10/median/q90`. `--abund-scale=` (default 1) multiplies every abundance index, for variant 5's sensitivity run (question 7.19). |
| 08 | `08_plot_community.R` | **07's figure, and nothing else** (split out 2026-12-29, Anne Scharf: *"these should be separate things"*). One row per variant the run computed, the days across, plus variant 5 again zoomed to the box holding 99 % of it. Every number in the caption — pixel, date, suitability set and month, species in and out — is read from `community_stats.csv`, so a figure drawn today of last week's run says **last week's** settings. `--sites=`, `--variants=`, `--dpi=` | 07 | `results/community/{Site}_community.png` |
| 09 | `09_urban_arrival_species.R` | how much of **one species'** day surfaces sits in urban, suburban and rural cells, which towns, and how many people live there. Measures the fullest chain only (`kernel_hsm_viremia`; `--variant=` picks another). No arrival *date*: the first day each stated level is passed, and whether it stays passed | 06, and 01 for the GHSL layers and the gazetteer | `results/urban_arrival_species/urban_arrival_species.csv`, `urban_first_day_species.csv`, `urban_patches_species.csv` (with a `place` column since 2026-12-29), a figure per species and site, plus **every panel again on its own** in `panels/{site}__{species}_{letter}_{name}.png`: **A** the day maps · **B** the shares by degree of urbanisation · **C** **the chance THIS bird is in an urban, suburban or rural cell** (2026-12-29, Anne Scharf: "also update panel C in 8 [now 9]") — the same change 10's panel C had the same day, and it needs **no table and no new run**: the surface 09 measures is one bird's own probability surface, so its sum over a class already IS that chance (a bird is in one cell, so the cells of a class are mutually exclusive for it). It is the **one-bird** reading — 09 follows a single infected individual and must not invent a population for it — where 10's panel C counts a whole community through the eBird index, and the two titles say which. Its axis is the **data's own range**, not 0–1: a one-bird chance is a few per cent by construction (*Ciconia nigra* at Doñana: rural 3.7 %, urban 0.09 % on day 4) and on a 0–1 axis it is a flat line on the floor. A variant measured on the absolute surface keeps the old summed curve · **D** the named urban and suburban patches. Three changes of 2026-12-29 (Anne Scharf, the same as 11's): the patch bars print the **town's name** from the GeoNames gazetteer instead of its coordinates, the **y axes are labelled**, and the **variant is named in no panel**. Same defect fixed too: the patch bars did not filter on the variant. The **wording** changed the same day as well, in both scripts: the three classes together are the **degree of urbanisation** (the EU/UN DEGURBA standard GHS-SMOD is built to), not "settlement zones", and the urban + suburban union is **spelled out** rather than called "built-up" — the `share_built`/`mass_built` columns keep their names |
| 10 | `10_urban_arrival_community.R` | the same for **the community** surfaces of 07, for the fullest chain only (`kernel_hsm_viremia_abund`; `--variant=` picks another). Since 2026-12-28 the shares are measured on the **probability** surface the maps colour, with the absolute ones kept beside them under an `_abs` suffix and a `measured_on` column (question 7.21), and the figure carries a **population-exposure panel**, `Σ P(cell)×people(cell)` (question 5.2). Unlike in 09 the variants here really do differ — the weight is per species, so it changes which birds the sum is made of — so comparing two of them means two runs | 07, and 01 for the GHSL layers and the gazetteer | `results/urban_arrival_community/urban_arrival_community.csv`, `urban_first_day_community.csv`, `urban_patches_community.csv` (with a `place` column since 2026-12-29), `urban_town_probability.csv` (what panel E draws, **every** day and town, not just the drawn ones: `rank`, `place`, `p_pop` the bars, `p_one` the conservative one-bird-per-species reading, `n_species`, distance, km², people, coordinates) and `urban_zone_probability.csv` (what panel C draws, per site and day), both new on 2026-12-29 and both written only when 07 has left the table they are built from, a figure per site with **three** rows, plus **every panel again on its own** in `panels/{site}_{letter}_{name}.png`. The panels, by the letters they are referred to by: **A** the day maps · **B** the shares by degree of urbanisation · **C** **the chance an infectious bird is in a cell of each class, one line per class** (2026-12-29, Anne Scharf) — the same quantity as panel E, built from 07's `community_species_urban.csv`, which has been written since 2026-12-28, so this panel needs **no new run of 07**; it replaced "the same sums undivided", whose summed arrival probability is an expected number of occupied cells under a name that reads like a chance. Those sums are untouched in `urban_arrival_community.csv` (`mass_urban`, `mass_suburban`, `mass_rural`, `mass_built`), and a folder without the per-species table still draws them. **It saturates**: five species already put Haringvliet's day-3 rural class at 100.0 % · **D** the people under it · **E** **the chance an infectious bird is in each town** (question 7.23, 2026-12-29), `1 - Π_s (1 - (1 - (1 - P(s)·f(s,d)·z_s)^A_s))` over the species, with `z_s` one species' surface summed over the town's cells — a real probability because one bird's cells are mutually exclusive within a species. It replaced a **sum over the patch's cells**, which the day it was questioned turned out to be 3.56 for Rotterdam and was being read as a chance. The bars need 07's `community_species_patch.csv` and `community_patches.csv`, which **only a run of 07 from 2026-12-29 or later writes**; without them the old summed bars are drawn, with their own axis. The towns are **numbered 1-n and outlined in the bar's own colour on the map of the day the bars are for** (2026-12-29; cached in `cache/{site}_patches_{epoch}.gpkg` and, for the probability bars, `cache/{site}_townprob_{epoch}.gpkg`, so a redraw needs no GHSL layer). Map number *i* is bar *i*: the two are matched **by the town's point and not by `pid`**, because a patch id belongs to the window it was made in and 07's window is not 10's — until that was fixed, the same day, the map numbered one ranking and the bars another. The colours were replaced the same day by a set measured to stay clear of the map's magma ramp (`patch_palette`), the ring on each town was dropped for the outline alone, and the **number** does the identifying, because eight colours that all avoid the map's palette cannot be told apart · **F** which species carries it how far (07's `community_contribution.csv`). Three changes of 2026-12-29 (Anne Scharf): the per-species urban curves (07's `community_species_urban.csv`) are **dropped** — not informative, though `species_curve()` and the table both survive; the patch bars print the **town's name**, from the GeoNames gazetteer 01 now downloads, instead of its coordinates; and the **variant is named in no panel** (there is one, and every CSV row carries it). A fourth, a defect: the patch bars did not filter on the variant, so a table still holding an older variant's rows drew those |
| 11 | `11_species_show_case_spread.R` | **the show case** (Anne Scharf, 2026-12-29; written as `06a_` and renamed the same day, when the community half was added). 06's chain for a hand-picked list of at most six species at one pixel (four since 2026-12-30), with **every case as its own figure file** — three per species (kernel / + habitat / + habitat + viraemia), two roost figures (kernel / + habitat), and then those same species added into **the community they make, in four cases**, the fourth weighting each species by the **real weekly eBird index at the start pixel** (invented abundances until 2026-12-30). **The species and the pixel are read from `../data/show_case_setup.csv`** (2026-12-29), one row per species, for whichever site `--site=` names — not from the script, which used to carry them in its settings block, and not from 05, whose Doñana pixel is a different cell in a different week. For Doñana that file holds **one set of four, revised 2026-12-30** — *Ardea alba, Turdus merula, Gallinago gallinago, Calidris canutus* — at cell 20403500 (−6.3375 / 36.854167) in week 2023-07-26. *Pernis apivorus* held the fourth slot until the abundances became real: a species that is not at the pixel carries an index of 0 and then contributes nothing. It briefly held two alternative sets of six, A and B, marked by a `species_set` column and each with its own pixel; 11 still reads that column and `--species-set=` if one is put back, and then writes into `results/show_case_set{X}/` to keep the sets' keyed tables apart. `../docs/show_case_donana.md` says why and `side_donana_show_case_pixel.R` re-makes it. `--setup=`, `--species=`, `--lon=`/`--lat=` and `--date=` override it for one run, and a hand-given pixel turns 06's "is this species at the pixel?" test into a warning. The abundances are a setting too: `--abundance="Ciconia nigra=8"` or an edit to `species_abundance.csv` moves one bird without touching the others. It then measures **the urban arrival of each of the four community cases, with 10's own functions** (`00_urban_functions.R`; added 2026-12-29, "include the urban arrival like in script 9"): the settlement zones, the chance of an infectious bird in a town, the people under it and the named built-up patches (its C and E **are** 10's probabilities since 2026-12-29, Anne Scharf: *"make 10 [now 11] write the per-species sums"*. They are built from per-species zone and patch sums, which this script kept none of for half a day — so its C was an expected number of cells and its E a sum over a town's cells, and the show case and the community figures answered two different questions under the same letters. The urban block now measures each species' own surface in the **same** settlement context, writes it in 07's own columns — `show_case_species_urban.csv`, `show_case_species_patch.csv`, `show_case_patches.csv` — and hands it to 10's `zone_probs()` and `patch_probs()`, so nothing is re-implemented. **One reading differs from 10's and it is the honest one here**: cases 1–3 give every species abundance 1, so their panels are "one bird per species" and their axes take the data's own range; only case 4 uses an abundance as an exponent, and since 2026-12-30 that abundance is the real weekly eBird index at the pixel, which its subtitle prints species by species. The towns are numbered on the peak day's map as in 10, and their polygons are cached per case), on the arrival-probability surface as question 7.21 requires, one figure per case. 10's panel F ("which species carries it how far") is the one piece not here — it needs 07's species × distance-band table, which this script does not write. **Nothing downstream reads it**; 09 and 10 read 06 and 07 | 02, 03, **04**, 05, and **01** for the GHSL layers the urban half reads | `results/show_case/{site}__{pixel}/` — the pixel's own folder, not 06's, so 06 and 11 cannot overwrite each other (a setup file that marks sets writes into `results/show_case_set{X}/` instead, one top folder per set, 2026-12-29): rasters and the five PNGs per species, `community/` with the four cases' day surfaces, four `{site}__urban__{case}.png`, `species_abundance.csv`, `run_settings.csv`; and at the top `show_case_species_stats.csv`, `show_case_community_stats.csv`, `show_case_community_contribution.csv`, `show_case_urban_arrival.csv` (with `n_infectious` beside `n_species` since 2026-12-30, the count its day maps print), `show_case_urban_first_day.csv`, `show_case_urban_patches.csv`, and since 2026-12-29 the five that make panels C and E probabilities: `show_case_species_urban.csv`, `show_case_species_patch.csv`, `show_case_patches.csv`, `show_case_zone_probability.csv`, `show_case_town_probability.csv` |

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
Rscript spillover/scripts/08_plot_community.R     # ~1 minute a site, 07's figure
Rscript spillover/scripts/09_urban_arrival_species.R      # ~1 minute a species
Rscript spillover/scripts/10_urban_arrival_community.R    # ~30 seconds a site
```

09 and 10 read the settlement layers `01` writes into `results/urban/`. If that
folder is empty, `Rscript spillover/scripts/01_download_layers.R
--skip=ramsar,proba` builds them from the zips already in `data/ghsl/` without
downloading anything.

**`redraw` — 06, 09, 10 and 11 take it** (2026-12-28; 11 since 2026-12-29):
the figures again from the rasters and tables already on disk, computing and
measuring nothing and writing no table. Use it whenever only plotting code has
changed.

**07 does not: its figure is a separate script** (2026-12-29). Where you would
have written `07 … redraw`, run `08_plot_community.R`. 07 refuses `redraw` and
`--no-figure` with a message rather than ignoring them, because `redraw` used
to mean "draw, compute nothing" and silently accepting it would start hours of
convolution for someone who wanted a picture.

```sh
Rscript spillover/scripts/08_plot_community.R --sites=Donana   # was: 07 redraw
Rscript spillover/scripts/10_urban_arrival_community.R redraw --sites=Donana
```

What it is worth, measured on this machine:

| script | full | `redraw` / 08 |
|:--|--:|--:|
| 07, Doñana (27 species) | 25 min of convolution | **74 s** (now `08_plot_community.R`) |
| 10, one site | ~32 s | 13 s |
| 09, one species | 19 s | 17 s |

So it is 07 that the split exists for. In 09 and 10 the cost was never the measuring —
it is ggplot rendering the maps, which a redraw still has to do — and the switch
buys certainty rather than time: nothing is re-measured and no table is
rewritten. 07's redrawn figure was checked byte-for-byte against the full run's.

09 and 10 keep the one piece of drawing furniture that would otherwise cost a
settlement context — the town outlines — in `cache/*.gpkg` beside their figures,
named by GHSL epoch. A redraw therefore opens no GHSL layer at all; a cache miss
builds that one context and says so.

**A figure can only be drawn for a site that has been computed.**
`08_plot_community.R` needs that site's rows in `community_stats.csv` and its
day rasters; 10's redraw needs its rows in `urban_arrival_community.csv`. Both
say which site is missing and what to run (added 2026-12-28, after 10 failed
with "argument is of length zero" for a site whose rows had been lost).

### Computing one night, drawing the next morning

For the community chain, which is the expensive one
(2026-12-28, asked for by Anne Scharf):

```sh
# unattended, surviving a closed terminal - this is the one to use at night
nohup bash spillover/scripts/run_community_overnight.sh \
      > spillover/results/community/logs/night.out 2>&1 &
tail -f spillover/results/community/logs/night.out        # watch it

bash spillover/scripts/run_community_overnight.sh --max-tail-km=800  # or a cap
MIN_FREE_GB=40 bash spillover/scripts/run_community_overnight.sh     # stricter floor
```

It runs **07 once per site** with `--max-tail-km=Inf --skip-done`
and `--variants=kernel_hsm_viremia_abund` — the only variant wanted
(2026-12-29). `--variants=` is not just a filter on the output: the five
variants sit on two chains, and the fullest one needs the habitat chain alone,
so the kernel-only convolutions are never done. Measured on a 3-species test
site, one variant against five: **24 s against 39 s, 0.50 GB against 0.76 GB
peak, 24 rasters against 107**. Any argument given to the runner replaces both
defaults, so pass them together if you only mean to change one. It is
logging each to `results/community/logs/`, then **10 once** over the sites that
succeeded so that its tables and its cached outlines exist. **One command, the
sites in sequence, nothing to trigger by hand.**

Each site is a **separate `Rscript` process**, started only when the previous
one has ended. That is the point of the loop, not an accident of it: a site
that fails or is killed does not take the others with it, terra's temporary
rasters are cleaned when a process exits so peak temp disk is one site's worth
rather than three, and memory is released between sites.

**It stops itself before it fills the disk.** Before each site it checks the
free space and refuses to start another below `MIN_FREE_GB` (default 25). The
sites already finished stay valid, so freeing space and giving the same command
again finishes the job. It also prints each site's minutes and the free space
after it, and ends with a summary of what was computed, what failed and what it
would not start.

The next morning, as often as the plots need:

```sh
Rscript spillover/scripts/08_plot_community.R
Rscript spillover/scripts/10_urban_arrival_community.R redraw
```

Two things make that safe, both added 2026-12-28:

- **07 checkpoints per site.** `community_stats.csv`,
  `community_contribution.csv` and `community_species_urban.csv` are written as
  each site finishes, not after the last one. A crash in site 3 used to throw
  away sites 1 and 2 — which is what happened on 2026-12-28.
- **`--skip-done`** passes over a site that already has its rows and its
  rasters, so the same command can simply be given again after a crash.

**Before launching the uncapped run, read 07's HPC note.** Uncapped is about
40 % more species and they are the widest ones (radii to 1209 km), so the
accumulators sit near the full European grid; the run is bounded by time and
temp disk rather than memory, and this machine had 87 GB of disk and 9 GB of
RAM free when that was measured. Try one site first.

**Every map in 06-10 colours a probability** (2026-12-28): the chance that an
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
eight invented species span ranges no shared scale could hold. 09 and 10 draw their maps on the same two ranges — 09 on
`prob_lims_species`, 10 on `prob_lims_community` — so an urban panel and the
spread panel it came from carry the same colours. 07's day window is the longest
viraemic period among the species that survive its drops, under the provider's
cap `n_days_max` = 6 (2026-12-27; it does not bind on the delivered table, and
`epi_days()` warns if it ever does).

## Sourced, never run

| script | holds |
|:--|:--|
| `00_settings.R` | the paths and constants more than one script needs, the two vintages, both 2023 since 2026-12-28 (`abundance_year` = 2023, `hsm_set` = `"2023"`), `grid_template()`, the species-name helpers (`read_names()`, `name_key()`, `name_as()`) and the epidemiology helpers (`epi_days()`, `epi_weights()`, which returns both the bird-days weight `weight` and the probability weight `weight_prob`) |
| `00_kernel_functions.R` | the kernel maths: the distance families, `kernel_matrix()`, `kernel_pair()`, the FFT convolution, `conv_day()` (the habitat-weighted day) and the shared map scales |
| `00_urban_functions.R` | everything 09 and 10 share: the GHS-SMOD zones, `urban_levels` (and since 2026-12-28 `urban_level_head` = 0.001, the level the text names — question 5.5), `urban_context()` (mask, people, town patches and distances for one window), `urban_row()` (what a day surface is worth in each zone), `first_day_table()` and the figure pieces. Since 2026-12-29 it also holds the probability pieces panels C and E are built from — `zone_probs()` and `zone_prob_curve()` for a community, `zone_probs_one()` for 09's single bird, `patch_probs()` and `patch_prob_bars()` for the towns — plus `zone_mass_curve()`, the expected-cells curve those replaced, which 09, 10, 11 and the deliverable script had each carried as their own block of ggplot under three different axis labels for one quantity. The three classes carry a **colour** as well as a dash since 2026-12-29 (`zone_colours`, a dark-to-light blue ramp: the classes are ordered, so darker is more built-up), under one scale name, so panels B and C share a single key — it is B's, at B's right edge, and C's copy is dropped. `patch_prob_bars()` prints each bar's value at its end, inside the bar once it passes 0.82. `fixed_scale =` on the two probability panels is the one knob: the full 0–1 range where a POPULATION is counted (it saturates), the data's own range for a one-bird reading (a few per cent by construction). **Town patches are built on urban centres alone since 2026-12-28** (question 7.12): urban + suburban made the whole Randstad one table row. The zone shares and the map outlines are unchanged and still urban + suburban |

Two rules these files live by: a constant moves into `00_settings.R` when a
**second** script needs it, not before; and a formula exists in exactly one
place — `W(s,d)` is in `00_settings.R` and nowhere else.

## Side scripts

| script | what it is for |
|:--|:--|
| `side_synthetic_kernels.R` | invents eight species whose truth is known and writes them in the delivered shape, so the chain can be run on data whose answer can be computed by hand |
| `side_check_convolution.R` | runs the chain on those synthetic species and checks the closed-form identities. Needs `side_synthetic_kernels.R` first. The same identities run inside 06 on the real species, into `chain_checks.csv` |
| `side_donana_show_case_pixel.R` | picks **the species and the pixel of the Doñana show case — one set of four, revised 2026-12-30** (*Ardea alba, Turdus merula, Gallinago gallinago, Calidris canutus*; it briefly held two sets of six, then a set of five, and held *Pernis apivorus* in the fourth slot until 2026-12-30) — and writes them into `../data/show_case_setup.csv`, the file 11 reads. Runs the four-source test of 05 over all 1 658 1 km cells of the **Ramsar** polygon of Doñana for the 18 weeks of June–September (`--months=`), reproduces the 53-species pool of `../docs/synthetic_species_real_equivalents_Donana.md`, checks each species' role against that pool (and warns if one has moved class), and takes the cell where the required species co-occur in the most weeks. **All four are marked `require_present = TRUE` since 2026-12-30**, because 11 now reads a real abundance and a species that is absent would be carried through every table contributing nothing; 23 cells of the 1 658 meet that for all four, in 158 pixel-weeks. Candidates must hold PROBA water (the show case is a wetland pixel) **and lie inside `sample_areas.gpkg`**, the polygon 06–10 run on (assistant default, 2026-12-29; `--allow-outside` lifts it). `--no-write` reports without touching the csv. Also `results/checks/donana_show_case_pool.csv` and `donana_show_case_pixels.csv`. The reasoning is `../docs/show_case_donana.md` |
| `side_check_bounds.R` | draws 07's comonotone lower bound and independence estimate side by side with their ratio, from rasters 07 has already written: `--site=`, `--variant=`, `--days=`. Writes `results/checks/envelope_bounds/`, the figure the briefing in `../docs/question_species_dependence.md` embeds (question 7.18) |

None of the four is read by the pipeline (`side_donana_show_case_pixel.R` writes a file that 11 reads, but 11 reads the **file**, not the script, and the file is edited by hand). They exist so that a claim about the
chain can be tested where the right answer is known rather than argued about —
and, for `side_check_bounds.R`, so that the size of an assumption can be seen
rather than asserted. It draws its maps on **07's** scale and palette
(`prob_lims_community`, magma reversed), so a panel of it can be laid beside a
panel of 07 or 10; its ratio panel is deliberately another palette, because a
dimensionless 0–1 fraction is not a probability and should not be coloured like
one.

---

## The figures of D5.6: `overleaf_scripts/fig_spillover_buildup.R` (2026-12-28; moved and cut back 2026-12-29)

| script | what it is for |
|:--|:--|
| `overleaf_scripts/fig_spillover_buildup.R` | redraws what 05-10 have already written, in the shape the deliverable needs. Computes nothing, measures nothing, writes no table. **No longer in this folder**: it moved out of `deliverable/` to the top-level `overleaf_scripts/` on 2026-12-29, with every other figure script of the write-up, and `deliverable/` is gone |

It writes into `overleaf/local/figures/out/spillover/` (until 2026-12-30: `results/overleaf/`), from where the files are copied by hand into
the Overleaf project (`overleaf/README.md` outside this folder is the upload log).
**A plain run writes one file**, `fig_sites.pdf` — the map of the three start
pixels, and the only figure of this script the deliverable still uses. The five
build-up figures it also knows how to draw (`fig_buildup_species_maps.png`,
`fig_buildup_species_curves.pdf`, `fig_buildup_community_maps.png`,
`fig_buildup_community_curves.pdf`, `fig_buildup_abundance_mixture.pdf`) were
superseded on 2026-12-29, when the write-up was rebuilt around the cases of
`11_species_show_case_spread.R`; they are kept and still run, but only when asked
for by name: `--only=species_maps`, or `--only=all` for all six. `--day=` and
`--species=` pick what is drawn. The full account is in
`overleaf_scripts/README.md`.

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
there first and renamed for exactly that reason. **Since 2026-12-29 the
question is moot for this folder**: every deliverable-figure script, from both
pipelines, now sits in the top-level `overleaf_scripts/` (a name no ignore rule
matches), and `spillover/scripts/deliverable/` is gone with
`hsm/scripts/overleaf/`.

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

For the same reason **09 takes its work list from the folders**, not from
`spread_stats.csv` — one `run_settings.csv` per site, the species are its
subfolders, the days are the rasters in them. 10 already did this for 07.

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
