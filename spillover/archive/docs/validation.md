---
title: "Spillover model — what was measured"
author: "Anne K Scharf"
date: "2026-12-22"
output:
  html_document:
    df_print: paged
---

# What was measured

Every number that backs a choice in [`how_it_works.md`](how_it_works.md), and
every test run with what it exposed. Nothing here is method and nothing here is
a decision: the method is in `how_it_works.md`, the decisions in
[`collaboration/decision_log.md`](../../collaboration/decision_log.md).

**Read the date on each block.** Numbers produced before a correction are kept,
marked, and must not be quoted; they are here to show what changed.

---

## 1. Convolution against random sampling (script 06)

At Doñana, over 20 repeats, the share of probability mass that random starting
points put in the wrong place compared with the exact answer:

| points | mallard | black stork |
|:--|:--|:--|
| 100 | 76 % | 95 % |
| 1000 | 35 % | 69 % |

About 100 000 points are needed to come within a few per cent. The project
plan's 1000 points would have been mostly noise, and resampling adds fresh error
every day.

---

## 2. Which layer defines the wet parts (check_4, 2026-12-19/20)

On the Doñana Ramsar sites:

| layer | wet cells | wet km² |
|:--|:--|:--|
| `esri2020` (one year) | 429 | 162.8 |
| `esri5of7_2017_2023` (wet in ≥ 5 of 7 years) | 412 | 161.0 |
| **`proba2019`** (the default since 2026-12-20) | 301 | 149.3 |

Esri and PROBA overlap by only **Jaccard 0.30**. The 249 Esri-only cells are the
coastal and estuary ribbon — Esri water 42 %, a third of them partly sea by
PROBA's own sea mask. The 138 PROBA-only cells sit **inland in the marismas**,
where Esri sees 2 % water and 0.5 % wetland. 174 of PROBA's cells inside the
Ramsar sites are *seasonal-only*: exactly the class Esri lacks. The year choice
barely matters by comparison (`esri2020` vs `esri5of7`: Jaccard 0.94) — the
multi-year rules fixed the problem we could see, PROBA fixed the one that
mattered.

**Residual risk.** 2019 is a somewhat *dry* year in the Esri series: 277 wet
cells inside the Doñana Ramsar site against a 2017–2023 mean of 287 and a maximum
of 361 in 2018. The PROBA extent is therefore, if anything, conservative.

---

## 3. What the tracking data says (script 04)

**Roost fidelity**, the share of day cycles on which the roost moved < 500 m:
mallard **79 %**, black stork **36 %**.

**Tail cut-off alternatives**, at 0.74 km cells (kernel matrix side in
brackets):

| species | 99 % | 99.5 % | 99.7 % | 99.9 % | max |
|:--|:--|:--|:--|:--|:--|
| mallard | 12.9 km (37²) | 16.3 km (45²) | 22.7 km (63²) | 55.8 km (153²) | 278.1 km (753²) |
| black stork | 304 km (825²) | 338 km (917²) | 380 km (1029²) | 434 km (1175²) | 661 km (1789²) |

The two species differ in kind. The mallard's maximum is a lone outlier five
times its 99.9 %, costing a 24× bigger kernel matrix to retain 0.06 % of the
fitted mass; the stork has a genuine heavy tail, where the cut barely changes the
dropped mass (0.59 % at 661 km against 1.28 % at 304 km). A rule that behaves
differently per species — the empirical 99.9 % — is therefore better than any
fixed one. Open question 2.2.

**Fits are blind to individual, age and sex,** and are not evenly carried: the
top black stork holds 16 % of the steps and the top five hold 51 % of 40 birds;
the mallard is well spread (2.8).

**Transferability.** 86 % of the mallard tracking is central/eastern European and
none Iberian; the stork spreads over Europe, Asia and Iberia/NW Africa (2.9).

---

## 4. Habitat applied twice — the artefact that was removed (2026-12-17)

Weighting both convolutions of the two-level chain multiplied the surface by the
same static map n+1 times over n days. Regressed on the real output,
log(day 5 / day 1) rose with log(suitability) at **slope 1.28 (R² 0.78)**: a cell
at suitability 0.6 gained **4.2×** over one at 0.2 by day 5, for no biological
reason. Suitability now weights the roost step only.

---

## 5. The modelled chain against the observed displacement

The benchmark is the same species' observed roost-to-roost displacement, which 04
measures and `check_6_roost_chain.R` tests at every lag.

**After the 2026-12-17 fix, two species, days 1–5:** the modelled reach is
**1.07 → 0.76** of the observed displacement for the mallard and **0.44 → 0.41**
for the black stork. The mallard is defensible; the stork is not.

This is why the "worst-case envelope" label is not honest as it stands: a reach
must be at least as large as a net displacement. Three ways out are on the table
(relabel honestly; replace the roost kernel with the observed displacement
distribution 04 already measures; or build a deliberate envelope beside the
weighted expectation). **It needs deciding before the deliverable goes out**,
because the urban step's "the virus reaches town on day n" is biased *late* — the
unsafe direction.

---

> **Note on every day-1 community number in this section and below (added
> 2026-12-22):** under the estimated epidemiology the day-1 community surface is
> empty for every weighting, because the shortest latent period is 1.57 days.
> The day-1 community figures here come from runs whose species were infectious
> from day 1, and cannot be reproduced.

## 5b. How much `stay_km` matters (2026-12-22)

`stay_km` decides what counts as "the bird kept its roost" and therefore how much
point mass sits at the origin of `K_roost`, so it controls how fast the chain
spreads. It was set to 500 m for the raster (half a 1/120° cell) without a
recorded justification. Because the observed roost displacement does **not**
depend on it, it can be chosen by measurement instead: recompute `stay_share` at
each threshold, re-chain as §5 does, and score against the observed q90 at
lags ≥ 2. 99 July species, 470 species-lags, 10 000 draws, verdict set held
fixed at the current definition.

| `stay_km` | mean `stay_share` | median model/observed q90 | within 2× | median \|log₂ ratio\| |
|--:|--:|--:|--:|--:|
| 0.10 km | 0.35 | 1.305 | 62 % | 0.779 |
| 0.25 km | 0.47 | 1.155 | 64 % | 0.728 |
| **0.50 km** | **0.56** | **0.979** | **63 %** | **0.699** |
| 1.00 km | 0.65 | 0.806 | 61 % | 0.737 |
| 2.00 km | 0.74 | 0.578 | 53 % | 0.939 |

**The chain is insensitive between 0.25 and 1 km** (typical error flat at
0.70–0.74, within the noise) and degrades outside it — 30 % too wide at 100 m,
42 % too narrow at 2 km. A finer sweep over 0.35–0.70 km puts the perfectly
calibrated value near **0.47 km** and the minimum typical error at 0.50 km, so
the value already in use is the right one. It is a measured default now, not an
assumed one.

Two caveats. The criterion uses the same roost positions as the model, so an
error in the roost *definition* (`roosts.md` §5, nocturnal species) would not
show up here. And the sweep varies one global number; a per-species threshold
scaled to each species' own movement is a different rule and has not been tried.

Reproduce it with `Rscript spillover/scripts/check_7_stay_km_sensitivity.R`
(`--stay=` to sweep other thresholds, `--draws=` for more draws); it writes
`stay_km_sensitivity_{fit}.csv/.png` into its own folder,
`spillover/results/checks/kernels/stay_km_sensitivity/{stamp}_{fit}/` (next to
04's statistics until 2026-12-23). Method also in
`roosts.md` §2.

## 6. The full-size run on simulated kernels (100 species)

The point was never to learn about birds — every kernel in that set was invented
— but to run the chain at the size it will really have and see what breaks. It
broke in five places.

1. **A real bug in 04 that would have hit the real data.**
   `terra::distance(lonlat = TRUE, pairwise = TRUE)` returns `NaN`, not 0, for
   two *identical* coordinates, because of rounding in the `acos`. Identical
   roost coordinates on consecutive days are exactly what high roost fidelity
   looks like, so this would have crashed 04 on any real species that sleeps in
   the same place twice. Fixed by setting those distances to 0 explicitly and
   dropping any remaining `NA` with a warning. **The most valuable thing the
   simulated run produced**, and nothing to do with the data being simulated.
2. **The tail rule is not safe against a heavy-tailed fit.** An unbounded
   lognormal produced "non-migratory" steps of up to 9024 km; with
   `tail_rule = "max_observed"` the kernel radius follows the largest observed
   step, so the day step tried to build a ~24 000 × 24 000 matrix and the process
   had to be killed. Two responses, both kept: `tail_rule = "quantile_obs"` with
   `tail_quant = 0.999`, and a cap in the simulator (`max_daily_km <- 800`). A
   concrete demonstration of open question 2.2: one absurd step in one species is
   enough to make a run impossible, and `max_observed` offers no protection. The
   real kernels may well hold a GPS outlier that does the same.
3. **A hardcoded species count** in a figure caption ("Community surface of 10"),
   left over from a ten-species test, which would have mislabelled every figure
   from then on.
4. **A species can be present at the site and have no habitat there.** The run
   stopped at species 84 with `[trim] only cells with NA found`:
   `Alopochen_aegyptiaca_07.tif` has 2.2 million valid cells across Europe and
   **exactly zero in the Doñana window**, because the HSM is range-masked and the
   Egyptian goose's modelled range excludes SW Spain. eBird says the bird is
   there, the range mask says it is not — a disagreement between two real data
   sources, now open question 3.11. The day step drops such a species with a
   named warning instead of stopping.
5. **The figures do not scale.** At most `map_species_max` (6) species are
   mapped, which is right for maps but leaves a 100-species run 94 % invisible.
   `11_run_summary.R` was added: it reads the result *tables* rather than the
   rasters and shows every species in the run.

Three further figure faults surfaced only at 99 species and are fixed: a layout
that assumed exactly two mapped species and killed the run *after* the hour of
compute; every species being labelled rather than only the mapped ones; and
per-share tags drawn once per species instead of once. The day step also gained a
`redraw` argument, so a failed plot never again costs the whole computation.

### Confirmed numbers of that run

| | |
|:--|:--|
| species with step statistics | 100 |
| largest 99.9 % step | 719 km |
| median species' 99.9 % step | 136 km |
| largest single observed step | 799 km (the cap) |

At 0.74 km cells the median species needs a ~367 × 367 kernel and the widest a
~1940 × 1940 one — large, but well within what an FFT handles.

### What the full chain produced

**99 of 100 species, 5 days, 990 rasters**, then the community surface, the urban
step and the summary figure.

**Cost: 57 minutes for one site, one month, five days**, the slowest single
species (*Upupa epops*) 4 minutes on its own. This is the number that should
drive the HPC decision: Europe-wide means many sites × twelve months × this.

**How far the community gets** (distance holding 90 % of the reach surface):

| | day 1 | day 3 | day 5 |
|:--|:--|:--|:--|
| median species | 7.5 km | 10.0 km | 11.8 km |
| upper quartile | 14.2 km | 21.0 km | 30.6 km |
| widest species | 63.8 km | 113.4 km | 178.9 km |
| community surface | 9.3 km | 16.0 km | 24.8 km |

The spread across species is far wider than the growth over days — the argument
for keeping the community a weighted sum of species rather than one average
kernel.

**Built-up areas.** The community surface puts **2.6 % of its probability in
urban cells on day 1, rising to 3.8 % by day 5** (4.3 % including suburban), and
that one number hides enormous variation: *Psittacula krameri* reaches **42 %**
by day 5 and *Apus apus* 25 %, against a median species near 3 %. An argument for
reporting the per-species breakdown next to the community number, and visible
only because the run was done at full size.

**The envelope is one bird.** *Upupa epops* sets the envelope value in **72–79 %
of all cells on every day**. By construction the envelope tracks whichever
species has the widest kernel: useful as a bound, close to a single-species map,
and to be labelled that way.

**Mass lost off-map.** By day 5 the median species lost **9.7 %** of its
probability to cells with no suitability value, the worst 22 %, redistributed by
renormalising. **This predates the reachable-set normalisation** (the A/B of
2026-12-21): the weighted step no longer places mass on undefined cells at all,
and the current four-species run loses 2–8 % per day on the unweighted reach
surface only. The caution still stands — at a coastal or border site this needs
checking.

### The check against the tracking data, over all 99 species

| day | median ratio | within a factor of 2 |
|:--|:--|:--|
| 1 | 0.52 | 54 % |
| 3 | 0.68 | 59 % |
| 5 | 0.78 | 57 % |

The chain is consistently **narrower** than the birds, by about a factor of two
on day 1, closing to 0.78 by day 5, with only ~57 % of species within a factor of
two. **This says something about the code, not about birds** — every kernel in
that run was invented. The same table on the real kernels is the one that
matters, and it is the first thing to look at when they arrive.

One finding does carry over: **ten species had a modelled q90 of exactly zero**
(`open_questions.md` 3.12 says eight; the run that produced the number has been
deleted, so the discrepancy cannot be resolved and both figures should be read
as "eight to ten of the 99" until the check is re-run),
because their roost-fidelity share (0.72–0.94) keeps 90 % of the mass inside the
start cells. q90 cannot resolve anything below one cell, so the validation metric
is blind for high-fidelity species, and a finer quantile will be needed if the
real kernels have fidelity in that range (open question 3.12).

---

## 7. What abundance changes (2026-12-21, four test species)

> **Measured under the simulated epidemiology**, before the estimated WNV
> parameters replaced it on 2026-12-22. The run hash changed with them, so every
> day surface behind these distances was recomputed and the numbers have not been
> re-measured. The **direction** is what this section is for; do not quote the
> distances.

The abundance-weighted community is **far more concentrated** than the step-1
one: 90 % of it within **1.2 km** of the wetland on day 4, against **7.6 km**
under `step1`, because the far-ranging species that dominate the step-1 envelope
(here *Grus grus*) have little abundance at the site while *Fulica atra* and
*Anas platyrhynchos* do. Both halves belong in the deliverable: step 1 is where
the virus *could* go, step 2 where the birds that carry it actually are. (`step1`
is not "every species equal": it carries the epidemiological weight P × I × f —
only abundance and prevalence are left out.)

**Coverage, of the 99 species of the full July Doñana run:** 74 have a weekly
eBird layer, the index is > 0 at the wet start cells for 42, and 46 have a
`global_ratio` prevalence — **29 have both**, so `ap` weights 29 species
(question 4.2). Epidemiology no longer narrows the set at all: the estimated
parameters cover 150 of the 191 kernel species and **all 99** of this run.
Competence is inside the weight of both weightings since 2026-12-22, so the old
`AUC_above_PFU6` count (> 0 for 11 of the 99, one of them with abundance and
prevalence, which made `apc` a community of one) is history — see
`answered_questions.md` 4.4.

---

## 8. Superseded — Doñana, two species, June, 5 days (2026-12-15)

> **Do not quote.** Produced before the two-level roost/reach chain (2026-12-16)
> and the fix that applies suitability once per day (2026-12-17). Days 1–3 in
> particular are no longer what the code produces. Kept to show what changed;
> current numbers are always in the run folder's
> `days/conv_days_stats_*.csv` and `community/community_*_stats_*.csv`.

Mallard and black stork, each counting equally — which is what `step1` meant in
December 2026; since 2026-12-22 it carries the epidemiological weight *P·I·f*,
so species no longer count equally under it:

| Day | 50 % of the probability within | 90 % within | Area holding 90 % |
|:--|:--|:--|:--|
| 1 | 1 km | 9 km | 1 640 km² |
| 2 | 1 km | 31 km | 5 000 km² |
| 3 | 2 km | 62 km | 12 500 km² |
| 4 | 3 km | 84 km | 20 800 km² |
| 5 | 4 km | 101 km | 28 500 km² |

The split by distance was the point: within 1 km of the wetland the mallard
dominated (96 % of that band by day 5), while beyond 10 km it was essentially
only the black stork (96 % of the 10–50 km band).

---

## 9. Where the figures are

| Figure | What it shows |
|:--|:--|
| `{run}/days/conv_days_*.png` | day maps for the six widest species, the distance curves, the tracking check |
| `{run}/days/run_summary_*.png` | **every species in the run**: reach distribution, validation cloud, built-up share |
| `{run}/community/community_{tag}_*.png` | community surface and envelope per day, and which species carries the virus how far |
| `{run}/community/community_compare_*.png` | the weightings against each other |
| `{run}/urban/urban_arrival_*.png` | urban probability per day, per species, and the built-up patches holding the most |
| `{run}/figures/fig1_where`…`fig4_towns_*.png` | the four presentation figures of 12 — where, how fast, who carries it, which towns |

`{run}` is `spillover/results/kernels/{site}/runs/{YYYY-MM-DD_HHMM}_{run_hash}/`
(one folder per run since 2026-12-23; `runs_index.csv` beside them lists what is
on disk).

Outside the run folders, `check_5_kernel_cases.R` writes six figures and a CSV
per invocation into `spillover/results/checks/kernels/kernel_cases/{stamp}_{fit}/`
(until 2026-12-23 into `step_stats/{step_hash}/`, where each invocation
overwrote the one before): the
kernel chain for four contrasting species, with and without habitat and
epidemiology, each drawn once per case and once with all four cases on one
window, one cell size and one colour scale. It is a check, not a pipeline step.

---

## 10. The kernel machinery against a known answer (check_12, 2026-12-23)

Sections 1–9 test the model against data, where the truth is unknown. This one
tests it against data we generated, where it is. `check_12_synthetic_kernels.R`
writes four invented species — the corners of long / short daily step ×
high / low roost fidelity — with lognormal excursion distances (median 25 km and
0.8 km, `sdlog` 0.9, truncated at 50 m) and a roost that either never moves
(fidelity 1) or moves every night (fidelity 0). `--kernels=DIR` points 04,
check_5, check_6 and check_7 at the set.

**What was recovered** (`synthetic_kernel_truth.csv`, 20 birds × 150 day cycles
per species, fit `nsd_TRUE_sl_max`):

| case | true `meanlog` | fitted | true `sdlog` | fitted | asked fidelity | `stay_share` 04 measured |
|:--|--:|--:|--:|--:|--:|--:|
| long step, high fidelity | 3.219 | 3.245 | 0.90 | 0.911 | 1 | 1.000 |
| long step, low fidelity | 3.219 | 3.213 | 0.90 | 0.894 | 0 | 0.000 |
| short step, high fidelity | −0.223 | −0.232 | 0.90 | 0.908 | 1 | 1.000 |
| short step, low fidelity | −0.223 | −0.191 | 0.90 | 0.910 | 0 | 0.000 |

Lognormal — the family the distances were drawn from — wins the LOOIC ranking
for all four.

**What the chain does with them** (check_5, kernel alone, single start point,
the `--maxstay=0.999` variant so the high-fidelity cases can run; `kernel_radius()`
cuts their windows at 329, 418, 11 and 14 km under `quantile_obs`): the 90 %
distance of the two faithful species does not move over five days — 81 → 82 km
and 2.57 → 2.60 km — while the two unfaithful ones grow steadily, 115 → 203 km
and 3.9 → 6.9 km. Same kernels, opposite behaviour: that is `stay_share` doing
exactly what it is in the model for, measured instead of asserted.

**check_6 on the same set**: out-of-sample median ratio 0.88, all 10
species-lags within a factor of 2 (PASSED). The two high-fidelity species are
correctly flagged `below_grid` — their observed roost displacement is 0 km at
every lag, so there is nothing to resolve.

What it does not test: habitat, abundance, epidemiology or anything downstream
of 07 — invented species have no maps and no WNV parameters.
