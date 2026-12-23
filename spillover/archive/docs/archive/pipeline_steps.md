---
title: "Spillover pipeline — what each step does, what was decided, what is still open"
author: "Anne K Scharf"
date: "2026-12-17"
output:
  html_document:
    df_print: paged
---

> **ARCHIVED.** Split up on 2026-12-21 into `../how_it_works.md`,
> `../validation.md` and `../limitations.md`; the stub `../pipeline_steps.md`
> says where each part went. Beyond that split, its epidemiology is superseded
> (2026-12-22): `01_simulate_epi_table.R` is retired to
> `spillover/scripts/reserve/`, `epi_file` is now
> `spillover/results/epidemiology/…` written by `01_epi_parameters.R`, and
> `--weights=step1|ap|apc` is now `step1|ap`. Left here as it was written.


# Spillover pipeline: the steps

How far could the bird community of a wetland have carried West Nile virus after
day 1, 2, 3 …, and when does it reach a town? This document walks through the
pipeline in the order it runs, and at every step names **the choices that have
been made** and **the choices still open for you to decide**.

Scripts are in `spillover/scripts/`, run from the project folder, with all shared
settings in `00_settings.R`. Open questions are tracked in
`spillover/docs/open_questions.md`; the numbering here points at it. Every
decision, who made it and why, is in `collaboration/decision_log.md`, newest
first.

---

## The core idea: convolution instead of random starting points

The project plan was a Monte Carlo procedure: draw 1,000 random starting points
in the wetland, apply the dispersal kernel to each, keep where they land, resample
1,000 points from that, repeat for the next day.

We do the same thing **exactly** instead of approximately.

A dispersal kernel says: a bird that starts at point *x* is at distance *r* from
it at the end of the day, with probability density *f(r)*, in a uniformly random
direction. If the starting location is not a single point but a probability
surface *S* — "the bird is somewhere in the wet part of this wetland, more likely
where there is more water" — then the probability surface at the end of the day is
the **convolution** *S* ⊛ *K*, where *K* is the kernel written as a 2-D mass per
grid cell. That is not an approximation of the Monte Carlo result: it is the
quantity the Monte Carlo result estimates. Drawing points and counting where they
land is a noisy way of computing an integral we can compute directly.

Per species and per day the pipeline therefore does:

```
surface_day_n  =  normalise( ( surface_day_(n-1)  ⊛  K )  ×  habitat suitability )
```

and the convolution itself is done by FFT, which costs one transform per day
rather than one simulation per bird.

**Why this is better than random sampling**

1. **No sampling noise.** Measured in script 06 at Doñana, over 20 repeats: the
   share of probability mass that random points put in the wrong place, compared
   with the exact answer, is 76 % with 100 points and 35 % with 1,000 points for
   the mallard; for the black stork 95 % and 69 %. You need about 100,000 points
   to get within a few per cent. The plan's 1,000 points would have been mostly
   noise.
2. **The noise does not accumulate.** Resampling 1,000 points at the start of
   every day adds fresh error every day, and those errors compound over the five
   days we care about. The convolution carries the entire distribution forward
   with no loss.
3. **Nothing arbitrary to justify.** There is no number of points to choose, no
   seed, no "we used 1,000 because it looked stable". The result is reproducible
   to the last digit.
4. **It is faster.** One FFT per species per day — seconds — against a simulation
   that would need ~100,000 points per species per day to be comparably accurate.
5. **Rare long-distance events are represented properly.** This matters most for
   WNV. A species with a heavy-tailed kernel has a small probability of a very
   long flight; with 1,000 points that tail is a handful of speckles that appear
   or vanish between runs, and the long-distance introductions — exactly the
   events that spread the virus to new regions — become a matter of luck. The
   convolution carries the full tail every day.

**What it costs.** The kernel matrix assumes cells of constant size around the
site, which is true near one wetland on a lat/lon grid but not across Europe (see
the projection point below). Probability beyond the kernel window is dropped each
day and reported.

---

## Steps 00 and 01 — Settings and the epidemiology table

| | |
|---|---|
| `00_settings.R` | every shared setting |
| `00_kernel_functions.R` | kernel maths, reading the fits, shared helpers |
| `01_simulate_epi_table.R` | placeholder WNV parameters for every species with a kernel |

**Decided.** All settings live in one file so the scripts cannot disagree with
each other. Since 2026-12-19 the kernels come from the real delivery,
`Data_kernels/` (191 species); the simulated 100-species kernel set and the
script that made it were deleted. The only simulated input left is the
epidemiological table in `spillover/results/simulated/epidemiology/`
(`epi_file`), kept in its own folder so it cannot be confused with real data.

**Open.** The real competence / viraemia table, to replace `epi_file`. The code
that turns a table into weights exists: `epi_weights()` reads day *n* as the
interval `(n-1, n]` and returns the fraction of it the bird is infectious, 07
propagates each species for as long as its window lasts, and 08 multiplies that
fraction into the species weights. A real table drops into the same columns —
what is simulated is the numbers, not the machinery.

---

## The four sites

**Decided 2026-12-19.** The report is computed for **four wetlands**, not for all
of Europe: Doñana plus three more still to be chosen. Each is one entry in
`sites` in `00_settings.R` (Ramsar id, outbreak month, map extent or `NA` to
derive it from the Ramsar polygons), selected per run with `--site=NAME`;
`spillover/scripts/run_site.sh` runs the chain for one site. Doñana is the site
the scripts are developed on and keeps its original extent, so its results stay
comparable. A Europe-wide run stays possible (`active_site <- NULL`) but is not
part of the report.

---

## Step 03 — Where the birds start

| | |
|---|---|
| `03_ramsar_wetlands.R` | Ramsar sites on the grid of the suitability maps; their wet parts are the **starting cells**. The first step of the pipeline |
| `check_1_built_patches.R` | built-up patches ≥ 1 km² from Esri land-cover shares — a check, not a step (where the people are comes from GHS-SMOD, 02/10) |
| `check_2_plot_layers.R`, `check_3_patch_summary.R` | maps and counts for checking |
| `check_4_compare_wet_sources.R` | the evidence behind `wet_source` |
| `reserve/copernicus_download.R`, `reserve/copernicus_wetness_1km.R` | parked, see below |

**Decided.** The outbreak starts in the *wet part* of a Ramsar site, not the whole
site — a Ramsar polygon includes a lot of dry land and often sea. A cell counts as
wet at ≥ 10 % wet share, and starting probability is proportional to wet area
within the cell rather than spread equally. Cells not touching land are dropped,
because Ramsar sites can extend over the sea and the Esri "water" class does not
distinguish sea from inland water.

**Open (1.2, 3.8).** Birds currently start at the centre of a start cell rather
than at a random point inside it, which overstates how much probability is still
in the start cell on day 1 (measured: 0.27 against 0.21 for the mallard, about
25 % too high). Worth modelling properly, or worth documenting as a known bias.

### The wet parts come from PROBA/CGLS (decided 2026-12-19/20)

The wet parts were a stand-in for as long as the CLMS portal was down (since
2026-12-15): `wet_source <- "esri"`, the Esri "flooded vegetation" and "water"
classes. The stand-in's weakness turned out to be real and measurable, and the
replacement is not the CLMS layer we were waiting for.

`check_4_compare_wet_sources.R` compares the candidates on the Donana Ramsar
sites:

| layer | wet cells | wet km2 |
|---|---|---|
| `esri2020` (one year) | 429 | 162.8 |
| `esri5of7_2017_2023` (wet in >= 5 of 7 years) | 412 | 161.0 |
| **`proba2019`** (now the default) | 301 | 149.3 |

Esri and PROBA overlap by only **Jaccard 0.30**. The 249 Esri-only cells are the
coastal and estuary ribbon - Esri water 42 %, and a third of them partly sea by
PROBA's own sea mask. The 138 PROBA-only cells sit **inland in the marismas**,
where Esri sees 2 % water and 0.5 % wetland. 174 of PROBA's cells inside the
Ramsar sites are *seasonal-only*: exactly the class Esri lacks. The year choice,
by contrast, barely matters (`esri2020` vs `esri5of7`: Jaccard 0.94) - so the
multi-year rules fixed the problem we could see, and PROBA fixed the one that
mattered.

`proba2019` is Copernicus Global Land Service 100 m land cover, epoch 2019
(PROBA-V), aggregated to 1 km by ERGO and published on Zenodo
([10.5281/zenodo.11164943](https://doi.org/10.5281/zenodo.11164943), the
consortium's covariate E4COV35). It arrives as percentages 0-100 with 128 as the
no-data / sea flag, already on our 1/120 degree grid. Unzip it into
`spillover/data/ERProbaLLC2019Water/`.

**The trade-off, stated plainly.** PROBA is a *single epoch* (2019) where Esri is
an *annual* series (2017-2023). We therefore gave up:

* the ability to match the wetland year to the outbreak year;
* any interannual information - the persistence rule ("wet in 5 of 7 years") is
  not available for PROBA, and neither is a dry-year / wet-year contrast;
* currency: the start cells are now fixed at 2019 while the suitability maps are
  2025.

and we gained the only thing that actually decides where the model starts: cells
in the marshes instead of on the shoreline. The judgement is that starting the
birds in the wrong place is a structural error, while a six-year-old snapshot of
a marsh is a bias in extent - the Guadalquivir marismas do not move between
years, they only grow and shrink.

The residual risk is worth naming: 2019 is a somewhat *dry* year in the Esri
series (277 wet cells inside the Donana Ramsar site against a 2017-2023 mean of
287 and a maximum of 361 in 2018), so the PROBA extent is, if anything, on the
conservative side. If a later run needs a wetter or a year-matched wetland, the
Esri rules are still in the code (`wet_source`, `wet_esri_rule`) and
`check_4_compare_wet_sources.R` re-measures the difference.

The CLMS HRL Water & Wetness route is therefore **off the critical path**. Its
two scripts stay in `spillover/scripts/reserve/`, written but never run against
the live service; if the portal returns, `wet_source <- "copernicus"` still works
and check_4 will measure it against PROBA.

---

## Step 04 — What the tracking data actually says

`04_kernel_step_stats.R` — reads the raw daily-step tables and derives three
things the fitted kernels alone cannot give.

**The single most important thing to know about these kernels.** The fitted
distance `sl_` is **not** a net displacement. It is the largest distance from the
night roost to any daytime position within one day cycle — an excursion radius.
The kernel developer was explicit (2026-12-16): *"there is no net displacement …
they shouldn't be used as it is."* Chaining it therefore tells you how far a bird
could have **reached**, not where it **is**. Every output of this pipeline is a
reachability surface and must be labelled as one.

04 derives:

1. **The tail cut-off** per species. The fitted half-Cauchy of the black stork
   draws distances of thousands of km, which no bird covers in a day; the fit has
   to be truncated somewhere and the kernel developer had no rule for it.
2. **Roost fidelity** — the share of day cycles on which the bird kept its roost
   (moved it < 500 m). Measured: the mallard keeps its roost on 79 % of days, the
   black stork on 36 %.
3. **The observed roost-to-roost displacement** after 1…n days, which is the only
   independent benchmark we have for the modelled chain. The kernel developer
   could not supply it; it is computable from the roost coordinates.

**Decided.** The benchmark is computed by us and reported on every run.

**Open (2.2) — the tail cut-off, deferred by you to when the full kernel set
arrives.** Currently the largest observed non-migratory step per species. Measured
alternatives at Doñana:

| species | 99 % | 99.5 % | 99.7 % | 99.9 % | max |
|---|---|---|---|---|---|
| mallard | 12.9 km (37²) | 16.3 km (45²) | 22.7 km (63²) | 55.8 km (153²) | 278.1 km (753²) |
| black stork | 304 km (825²) | 338 km (917²) | 380 km (1029²) | 434 km (1175²) | 661 km (1789²) |

The two species differ in kind: the mallard's maximum is a lone outlier five times
its 99.9 %, costing a 24× bigger kernel matrix to retain 0.06 % of the fitted
mass; the stork has a genuine heavy tail where the cut barely changes the dropped
mass (0.59 % at 661 km against 1.28 % at 304 km). A rule that behaves differently
per species — the empirical 99.9 % — is therefore better than any single fixed
one. **The caveat to carry into that decision:** truncated mass is renormalised
*inward*, so cutting the tail does not discard long-distance birds, it converts
them into extra probability near home — the opposite of what a risk product
should do. The proposal on record is the empirical 99.9 % plus a reported
truncated-mass column per species per day.

---

## Steps 05 and 06 — One day, and the proof that convolution beats sampling

| | |
|---|---|
| `05_kernel_day1_surface.R` | the day-1 surface per species, with mass checks |
| `06_validate_convolution.R` | the figure that justifies the method to partners |

**Decided.** The kernel is isotropic — direction is uniform — because the fits
give distance only. It is built as cell masses by sub-sampling each cell, so the
matrix matches the analytic distribution (checked to 2 × 10⁻⁴), and it is
truncated below at 50 m.

**Open (3.1).** Real birds keep a heading and return to roosts; the model has
return-to-roost but no directional persistence.

---

## Step 07 — Day by day

`07_species_days.R` — the heart of the pipeline.

**Decided: the two-level roost/reach chain.** Because the fitted distance is an
excursion and not a displacement, chaining it directly makes the *roost* itself
random-walk at foraging speed, which spread the surface about twice as fast as
real birds move. The chain therefore runs on the roost and reports the reach:

```
roost_n  =  normalise( ( roost_(n-1) ⊛ K_roost ) × suitability )
reach_n  =  normalise(   roost_n     ⊛ K_move )
```

`K_roost` is the kernel mixed with the measured "kept its roost" mass; `K_move` is
the plain excursion kernel. A single-level version was tried first and made the
fit four times *worse*: a bird that keeps its roost still forages out, and that
excursion is what carries the virus.

**Decided today: habitat suitability is applied once per day, not twice.** The
two-level chain convolves twice a day, and weighting both steps multiplied the
surface by the same static map n+1 times over n days. Regressed on the real
output, log(day 5 / day 1) rose with log(suitability) at slope 1.28 (R² 0.78) — a
cell at suitability 0.6 gained 4.2× over one at 0.2 by day 5 for no biological
reason. Suitability now weights the **roost step** only (`suit_step <- "roost"`):
roost choice is the habitat decision a bird makes, while a foraging bird crosses
poor habitat freely — and for virus transport it is the crossing that matters.

**Decided: species without tracking data drop out.** No surrogate kernels from
related species, body mass or guild means. This is a stated limitation of the
deliverable, not an oversight (your decision, 2026-12-16).

**Open (3.3) — should habitat suitability be the daily weight at all?** It says
where a species *occurs*, not where it *lands* after a flight. The kernel
developer endorses the current use (distance gives the circle, suitability narrows
the direction), but the alternative — `suit_step <- "reach"`, or no weighting at
all with suitability used only to describe the envelope — is one word away in the
settings.

**Open (3.4) — probability that lands on the sea.** About a quarter of the day-1
mass lands on cells with no suitability value (sea, or outside the map) and is
currently redistributed over the remaining cells by the renormalisation. The
alternative is to treat it as lost: those birds left the system. It matters now
that 09 writes the absolute surface `C_n`, where renormalising invents birds.

**Open (3.6, 3.7).** One suitability month for all days, and five days — both
assumed, neither decided.

**Open — the honesty of the label.** The output is currently called an upper bound
/ worst-case envelope. It is not one: a reach must be at least as large as the net
displacement, and after today's fix the modelled reach is **1.07 → 0.76** of the
observed displacement for the mallard and **0.44 → 0.41** for the stork across
days 1–5. The mallard is now defensible; the stork is not. Three ways out, in
`open_questions.md`: relabel honestly; replace the roost kernel with the observed
displacement distribution that 04 already measures; or build a deliberate
envelope alongside the weighted expectation. **This one needs deciding before the
deliverable goes out,** because script 10's "the virus reaches town on day n" is
biased *late* — the unsafe direction.

---

## Steps 08, 09 and 13 — The community

`09_community_surface.R` — combines the per-species surfaces into one, with the
weights of `08_species_weights.R`; `13_compare_weighting.R` sets the weightings
against each other.

**Decided: two products per day.** The *community surface* (species averaged) and
the *envelope* (the highest single-species probability per cell — "could **any**
species have carried it here?"). Plus a per-species, per-distance-band
contribution table answering "which species carries it how far".

**Both steps are running** (2026-12-21). They are the same run with different
weights, so nothing in the dispersal is recomputed for the second one:
08 builds the weights tables, `--weights=step1|ap|apc` picks which one 09-12
use, and 13 compares them.

| weighting | weight of species *s* on day *n* |
|---|---|
| `step1` | infectious window only — every species counts equally |
| `ap` | weekly eBird abundance at the wetland × prevalence × infectious window |
| `apc` | the same × competence (`AUC_above_PFU6`) |

**Settled (4.10) — step 2 writes both surfaces.** `community_abs_{tag}_…` is

```
C_n(cell) = Σ_species  abundance × prevalence × competence × infectious_window(n) × surface
```

in **expected infectious birds per cell** — additive, summable over a city
polygon, comparable across days and sites, correctly all-zero on a day when
everyone is still incubating — and `community_{tag}_…` is `C_n / sum(C_n)`, which
is what 10-12 read. The units are those of the weights: the eBird index, so an
*index* of infectious birds rather than a count, until 4.2 is answered.

**What it changes, at Doñana in July (four test species):** the abundance-weighted
community is far more concentrated — 90 % of it within 1.2 km of the wetland on
day 4, against 7.6 km with every species equal — because the far-ranging species
that dominate the step-1 envelope have little abundance there. Of the 99 species
of the full July run, 29 have both an abundance and a prevalence, and **one** has
a competence above zero, so `apc` is a community of a single species.

**Open (4.1, 4.2, 4.3, 4.5, 4.6, 4.7).** Which species count as present at the
wetland; whether the eBird abundance index is comparable *between* species (if
not, the weighted sum is not meaningful without a conversion — step 2 now assumes
it is, so this decides its species ranking);
which prevalence figure and which region code covers Spain; whether the announced
parameter table replaces `AUC_above_PFU6`; whether incubation and infectious
duration are single numbers or ranges; and whether day 1 counts from infection or
from detection of the outbreak.

---

## Steps 02 and 10 — When does it reach a town?

| | |
|---|---|
| `02_download_layers.R` | GHS-SMOD (degree of urbanisation) and GHS-POP, open data, no account |
| `10_urban_arrival.R` | urban and suburban share per day, first day a level is passed, which towns, population exposed |

**Decided: there is no arrival date, only a rising probability.** 5.5 % of the
community probability is already on built cells on day 1, because the wetland has
a town 1 km away. Any statement of the form "the virus reaches the city on day n"
must name the probability level that counts as "reached"; the pipeline reports
0.1 %, 1 % and 5 %.

**Decided: GHS-SMOD is the authority** — urban = class 30 (urban centre),
suburban = 21–23 (urban cluster). It is the EU/UN DEGURBA standard and is
population-based, which is what a public-health deliverable should use. A plain
built-share threshold makes every hamlet urban.

**Done 2026-12-20.** 02 has run against the live JRC server — GHSL release
R2023A, epoch 2020 — so the DEGURBA classes are on disk and `urban_source <-
"ghsl"` is what 10 uses. The Esri built-patch stand-in (built patches ≥ 20 km²
urban, ≥ 5 km² suburban) stays in the code for comparison only.

**Open (5.5, 5.6).** Which probability level is the headline, and whether the
suitability maps let the bridge species into towns at all — the daily habitat
weighting suppresses urban arrival by construction.

---

## The test run on simulated data

The point of the simulated set is not to learn anything about birds — every
kernel in it is invented — but to run the chain at the size it will really have
(100 species instead of 2) and see what breaks. It broke in five places, which
is five more than a two-species test would have found.

### What the full-size run exposed

**1. A real bug in 04 that would have hit the real data.**
`terra::distance(lonlat = TRUE, pairwise = TRUE)` returns `NaN` — not 0 — for two
*identical* coordinates, because of rounding in the `acos`. Identical roost
coordinates on consecutive days are not an edge case: they are exactly what high
roost fidelity looks like, so this would have crashed 04 on any real species
that sleeps in the same place twice. Fixed by setting those distances to 0
explicitly and dropping any remaining `NA` with a warning. **This is the most
valuable thing the simulated run produced**, and it had nothing to do with the
simulation being simulated.

**2. The tail rule is not safe against a heavy-tailed fit.**
The simulator drew step lengths from an unbounded lognormal, which duly produced
"non-migratory" daily steps of up to 9,024 km. With `tail_rule = "max_observed"`
the kernel radius follows the largest observed step, so 07 tried to build a
~24,000 × 24,000 matrix and the process had to be killed. Two responses, both
kept: a third tail rule, `tail_rule = "quantile_obs"` with `tail_quant = 0.999`,
and a cap in the simulator itself (`max_daily_km <- 800`, by rejection sampling)
so the test data stays in the range a bird could actually fly.

This matters beyond the simulation. It is a concrete demonstration of the
argument in **open question 2.2**: one absurd step in one species is enough to
make the run impossible, and `max_observed` offers no protection. The real
kernels may well contain a GPS outlier that does the same thing.

**3. A hardcoded species count.** The figure in `10_urban_arrival.R` said
"Community surface of 10" regardless of how many species ran — a literal left
over from the ten-species test, which would have mislabelled every figure from
here on. Now `length(species)`.

**4. A species can be present at the site and have no habitat there.**
The run stopped at species 84 with `Error: [trim] only cells with NA found`.
`Alopochen_aegyptiaca_07.tif` has 2.2 million valid cells across Europe and
**exactly zero in the Doñana window**: the HSM is range-masked and the Egyptian
goose's modelled range excludes SW Spain. Every cell it could reach has an
undefined suitability, so the mask takes all the mass.

This is a **disagreement between two real data sources**, not a quirk of the
simulation. The 100 species were chosen as having a real eBird abundance in
Doñana in mid-July *and* all twelve suitability maps. eBird says the bird is at
the site; the 2025 HSM range mask says it is not. One of them is wrong, and the
same conflict will appear with the real kernels — see the species-naming and
range question below. 07 now drops such a species with a named warning instead
of stopping, so one species cannot cost the other 99.

**5. The figures do not scale.** 07, 09 and 10 each draw at most
`map_species_max` species (6), which is right for maps — a hundred map panels is
not a figure — but it means a 100-species run is 94 % invisible. Added
`11_run_summary.R`, which reads the *result tables* rather than the rasters and
shows every species in the run: the spread of reach distances per day as median
and quantile bands, the check against the tracking data as one point per species
and day, and the probability in built-up area as one line per species against the
community surface.

### Confirmed numbers

After the 800 km cap, `04_kernel_step_stats.R` ran clean over all 100 species:

| | |
|---|---|
| species with step statistics | 100 |
| largest 99.9 % step | 719 km |
| median species' 99.9 % step | 136 km |
| largest single observed step | 799 km (the cap) |

At 0.74 km cells, the median species therefore needs a ~367 × 367 kernel and the
widest a ~1,940 × 1,940 one — large but well within what an FFT handles.

### What the full chain produced

The whole chain ran: **99 of 100 species, 5 days, 990 rasters**, then the
community surface, the urban step and the summary figure. One species
(*Alopochen aegyptiaca*) was dropped for the reason given below.

**Cost.** 57 minutes of compute for one site, one month, five days — the slowest
single species (*Upupa epops*) took 4 minutes on its own. This replaces the
"minutes" that the table below used to claim, and it is the number that should
drive the HPC decision: Europe-wide means many sites × twelve months × this.

**How far the community gets** (distance holding 90 % of the reach surface):

| | day 1 | day 3 | day 5 |
|---|---|---|---|
| median species | 7.5 km | 10.0 km | 11.8 km |
| upper quartile | 14.2 km | 21.0 km | 30.6 km |
| widest species | 63.8 km | 113.4 km | 178.9 km |
| community surface | 9.3 km | 16.0 km | 24.8 km |

The spread across species is far wider than the growth over days — which is the
argument for keeping the community a weighted sum of species rather than one
average kernel.

**Built-up areas.** The community surface puts **2.6 % of its probability in
urban cells on day 1, rising to 3.8 % by day 5** (4.3 % including suburban). The
community figure hides enormous variation between species: *Psittacula krameri*
reaches **42 %** by day 5 and *Apus apus* 25 %, against a median species near
3 %. If the deliverable reports one community number, it will be dominated by
species that are not especially urban while the urban specialists are averaged
away. **This is an argument for reporting the per-species breakdown next to the
community number**, and it is only visible because the run was done at full size.

**The envelope is one bird.** *Upupa epops* sets the envelope value in **72–79 %
of all cells on every day**. The envelope answers "could ANY species have carried
it here", so by construction it tracks whichever species has the widest kernel —
useful as a bound, but it is close to a single-species map and should be labelled
that way.

**Mass lost off-map.** By day 5 the median species loses **9.7 %** of its
probability to cells with no suitability value (sea, or outside the HSM domain),
the worst 22 %. That mass is redistributed by renormalising. It is acceptable at
Doñana; at a coastal or border site it would need checking.

### The check against the tracking data

The ratio of the modelled roost chain to the same species' observed roost
displacement, over all 99 species:

| day | median ratio | within a factor of 2 |
|---|---|---|
| 1 | 0.52 | 54 % |
| 3 | 0.68 | 59 % |
| 5 | 0.78 | 57 % |

The chain is consistently **narrower** than the birds, by about a factor of two
on day 1, closing to 0.78 by day 5. Only about 57 % of species land within a
factor of two.

**This number is about the code, not about birds.** Every kernel here is
invented, so what it demonstrates is that the comparison runs end to end over a
hundred species and produces a usable distribution. The same table on the real
kernels is the one that matters, and it is the first thing to look at when they
arrive.

One finding does carry over: **ten species have a modelled q90 of exactly zero**,
because their simulated roost-fidelity share is so high (0.72–0.94) that 90 % of
the roost mass never leaves the start cells. The q90 statistic cannot resolve
anything below one cell, so the validation metric is blind for high-fidelity
species. If the real kernels have fidelity shares in that range, **q90 is the
wrong statistic for those species** and a finer quantile will be needed.

### Figures

| Figure | What it shows |
|---|---|
| `…/{run}/days/conv_days_nsd_TRUE_sl_max_hsm2025_07.png` | day maps for the six widest species, plus the distance curves and the tracking check |
| `…/{run}/days/run_summary_nsd_TRUE_sl_max_hsm2025_07.png` | **all 99 species**: reach distribution, the validation cloud, built-up share |
| `…/{run}/community/community_step1_nsd_TRUE_sl_max_hsm2025_07.png` | community surface and envelope per day, and which species carries the virus how far |
| `…/{run}/urban/urban_arrival_nsd_TRUE_sl_max_ghsl2020.png` | urban probability per day, per species, and the built-up patches holding the most |

(`…` is the run folder, `spillover/results/kernels/Donana/{run_hash}/`.)

Three further figure bugs surfaced only at 99 species and are fixed: a layout
that assumed exactly two mapped species and killed the run *after* the hour of
compute; every species being labelled rather than only the mapped ones, which
buried the curve panels under a hundred overlapping names; and the per-share tags
being drawn once per species instead of once. 07 also gained a `redraw`
argument, so a failed plot never again costs the whole computation:

```
Rscript spillover/scripts/07_species_days.R 2020 redraw
```

---

## Still open across the whole pipeline

| | What | Blocks |
|---|---|---|
| **Projection** | the kernel is built for the site's latitude; the Doñana day-5 surface already reaches 48° N, where cells are ~20 % narrower than assumed | the Europe-wide run |
| **Compute** | 100 species × 5 days at one site is hours, not minutes (measured, see the test run above); Europe-wide across sites and months is firmly an HPC job | the Europe-wide run; needs your go-ahead before any HPC script is written |
| **Storage** | ~4,000 rasters and 10–20 GB per outbreak site | the Europe-wide run |
| **Species naming** | which taxonomy is authoritative; four species have suitability maps under two names and are currently double-counted | matching the abundance and prevalence tables in 08 |
| **Kernel transferability** | 86 % of the mallard tracking is central/eastern Europe and none is Iberian | a stated limitation, at minimum |
