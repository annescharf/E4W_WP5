---
title: "How the spillover model works"
author: "Anne K Scharf"
date: "2026-12-22"
output:
  html_document:
    df_print: paged
---

# How the spillover model works

**The method, and only the method.** What the model computes, and why it is built
this way. The numbers that back the choices are in
[`validation.md`](validation.md); what it does *not* do is in
[`limitations.md`](limitations.md); what is still undecided is in
[`open_questions.md`](open_questions.md); who decided what, and when, is in
[`collaboration/decision_log.md`](../../collaboration/decision_log.md); how to
run it is in [`spillover/scripts/README.md`](../scripts/README.md). The same
model for partners who do not read code is in
[`for_collaborators.md`](for_collaborators.md).

---

## The question

A West Nile virus outbreak is detected among birds at a wetland. **How far could
the bird community of that wetland have carried the virus by the end of day 1,
day 2, day 3 …, and when does that reach a town?** For any wetland, any outbreak
date and any number of days.

---

## 1. Convolution instead of random starting points

The project plan was Monte Carlo: draw 1000 random starting points in the
wetland, apply the dispersal kernel to each, keep where they land, resample 1000
points, repeat for the next day. We compute the same quantity **exactly**
instead of approximately.

A dispersal kernel says that a bird starting at point *x* is at distance *r* from
it at the end of the day with density *f(r)*, in a uniformly random direction. If
the start is not a point but a probability surface *S* — "somewhere in the wet
part of this wetland, more likely where there is more water" — then the surface
at the end of the day is the **convolution** *S* ⊛ *K*, with *K* the kernel as a
2-D mass per grid cell. That is not an approximation of the Monte Carlo result:
it is the integral the Monte Carlo result estimates.

Why it is the better instrument: no sampling noise, and no noise accumulating
from one day to the next; nothing arbitrary to justify (no number of points, no
seed), so the result is reproducible to the last digit; one FFT per species per
day instead of ~100 000 draws; and **rare long flights are carried properly**,
which matters most here — with 1000 points a heavy tail is a few speckles that
appear or vanish between runs, and long-distance introductions are exactly the
events that spread the virus. The cost is that the kernel matrix assumes cells of
constant size around the site, and that probability beyond the kernel window is
dropped each day and reported. The measured error of the sampling alternative is
in `validation.md`.

---

## 2. Where the birds start

> The day-by-day version of this — what day 2 and day 3 are convolved from, and
> how the three start surfaces (07's wet cells, one pixel, one wetland) differ —
> is [`start_surfaces.md`](start_surfaces.md).

The outbreak wetland is a Ramsar site, and the birds start in its **wet parts**
on the ~1 km grid, not in the whole polygon: a Ramsar site holds a lot of dry
land and often sea. A cell counts as wet at **≥ 10 % wet share**, start
probability is proportional to wet area within the cell rather than equal across
cells, and cells not touching land are dropped, because Ramsar sites extend over
the sea.

The wet share comes from **PROBA/CGLS** 100 m land cover, epoch 2019, aggregated
to 1 km (Zenodo 10.5281/zenodo.11164943), decided 2026-12-20 after the Esri
land-cover stand-in was shown to put the start cells on the coast rather than in
the marismas. The trade-off accepted with it: a single 2019 epoch instead of an
annual series, so the wetland cannot be matched to the outbreak year and no
interannual information is available. The evidence and the residual risk are in
`validation.md`; the Esri and CLMS routes remain in the code for comparison
(`wet_source`).

---

## 3. What the fitted kernels mean

**The single most important thing about these kernels.** The fitted distance
`sl_` is **not** a net displacement. It is the largest distance from the night
roost to any daytime position within one day cycle — an excursion radius. The
kernel developer was explicit (2026-12-16): *"there is no net displacement …
they shouldn't be used as it is."* Chaining it therefore says how far a bird
could have **reached**, not where it **is**, and every output of this pipeline is
a reachability surface and is labelled as one.

Three things are derived from the raw daily-step tables, because the fits alone
cannot give them:

1. **A tail cut-off per species.** The fitted half-Cauchy of the black stork
   draws thousands of km, which no bird flies in a day. The code cuts at the
   **empirical 99.9 % of the observed steps** per species
   (`tail_rule = "quantile_obs"`, `tail_quant = 0.999`); the alternative,
   `max_observed`, lets a single outlier set the kernel size. Still open (2.2),
   and the caveat to carry into that
   decision is that truncated mass is renormalised **inward**, so cutting the
   tail does not discard long-distance birds, it converts them into extra
   probability near home — the opposite of what a risk product should do.
2. **Roost fidelity**, the share of day cycles on which the bird kept its roost
   (moved it < 500 m).
3. **The observed roost-to-roost displacement** after 1…n days — the only
   independent benchmark for the modelled chain, computed by us because the
   kernel developer could not supply it.

The kernel is **isotropic**: the fits give distance only, so direction is
uniform. It is built as cell masses by sub-sampling each cell, so the matrix
matches the analytic distribution, and is truncated below at 50 m (sub-cell, so
harmless).

---

## 4. One day of the chain

Because the fitted distance is an excursion and not a displacement, chaining it
directly would make the *roost itself* random-walk at foraging speed. The chain
therefore runs on the roost and reports the reach:

```
roost_n  =  normalise( ( roost_(n-1) ⊛ K_roost ) × suitability )
reach_n  =  normalise(   roost_n     ⊛ K_move )
```

Which surface each day is convolved from — `roost_(n-1)`, never the previous
day's map — is written out with worked numbers in
[`start_surfaces.md`](start_surfaces.md).

`K_roost` is the excursion kernel mixed with the measured "kept its roost" mass,
`K_roost = (1 − stay)·K_excursion + stay·δ(0)`; `K_move` is the plain excursion
kernel. A single-level version was tried first and fitted four times *worse*: a
bird that keeps its roost still forages out, and that excursion is what carries
the virus.

**Habitat suitability is applied once per day, to the roost step only**
(`suit_step <- "roost"`). The two-level chain convolves twice a day, and
weighting both steps multiplied the surface by the same static map n+1 times over
n days — a measurable artefact (`validation.md`). Roost choice is the habitat
decision a bird makes; a foraging bird crosses poor habitat freely, and for virus
transport it is the crossing that matters.

Suitability is **normalised within each origin's kernel reach** (`Z = w ⊛ K`), so
it steers the direction a bird lands in rather than comparing a cell against the
whole map.

**What happens to mass that falls on sea or off the map** differs between the two
steps, and the run reports both. On the weighted roost step the reachable-set
normalisation never places mass on a cell with undefined suitability, so there is
nothing to lose there; what it can lose is an origin with *no* suitable reachable
cell at all, whose mass is dropped and reported as `share_unreachable` (zero in
the current Doñana run). On the unweighted reach step mass does land on undefined
cells — 2–8 % per species per day at Doñana — and the final normalisation spreads
it over the rest. Whether that should instead count as birds lost to the system
is open (3.4), and it matters now that the community step writes an absolute
surface, where renormalising invents birds.

**Species without tracking data drop out.** No surrogate kernels from related
species, body mass or guild means: a stated limitation of the deliverable, not an
oversight (decided 2026-12-16).

---

## 5. From one species to the community

Each species' daily surface enters a weighted sum. The weight of species *s* on
day *n*:

```
w_s,n = abundance_s × prevalence_s × W_s(n)
W_s(n) = P_s × I_s × f_s(n)
f_s(n) = max(0, min(n, L_s + D_s) − max(n − 1, L_s))
```

**W is the epidemiology, and it is the same in every weighting** (since
2026-12-22). It comes from the estimated WNV infection parameters, turned into
one row per species by `01_epi_parameters.R`:

- **P_s**, the probability that a bird of that species reaches infectious
  viraemia at all (0.23–0.65 over the 150 kernel species the table covers;
  0.26–0.65 over the 99 of the Doñana run);
- **I_s**, how infectious it is on average while it does — the viraemia above the
  6 log₁₀ PFU/mL threshold, divided by the days it stays above it (0.62–1.39
  over the same 150 species, 0.74–1.39 over the Doñana run).
  *P* and *I* together do the work **host competence** used to do, and are part
  of every weighting rather than a weighting of its own; *P* in particular is
  what the provider named as the substitute for `AUC_above_PFU6`;
- **f_s(n)**, the fraction of day *n* that falls inside the infectious window
  [L_s, L_s + D_s], L the latent period (1.72–2.43 days) and D the infectious
  duration (1.47–2.24 days), both over those 150 species. The window is not rounded to whole days, so the
  first and last day of it count as part days.

There is **no incubation/transmission split** any more: the source gives one
latent period. Because L is at least 1.57 days in the delivered table, **nobody
is infectious on day 1** and the day-1 community surface is empty under every
weighting. **Birds keep flying while they are latent**, so every species is
propagated from day 1 and only its weight is zero at first — infectiousness
starts where the bird is by then, not at the wetland. A species runs for
`ceiling(L + D)` days, 4 days for 84 of the 99 Doñana species and 5 for the other
15 (`n_days_max` = 6 is a guard rail that no delivered window reaches).

**The curves behind P, I, L and D are imputed and uncalibrated.** The ordering of
species is the usable part; the absolute level is not.

The project plan asked for two approaches, the community without abundance and
with it. Both exist as **the same run with different weights**, so nothing in the
dispersal is recomputed for the second and the comparison is clean:

| weighting | weight of species *s* on day *n* | the question it answers |
|:--|:--|:--|
| `step1` | the epidemiology alone, `W_s(n)` | could the community have carried it here — **potential reach** |
| `ap` | abundance × prevalence × `W_s(n)` | where are the **infectious birds** |

There was a third, `apc`, which multiplied in `AUC_above_PFU6` as host
competence. It was **removed on 2026-12-22**, because the estimated parameters
replace that column: the provider's own clarification at the foot of
`details_table.txt` says *P* "substitutes AUC above 6 PFU/ml … now is a
continuum and you will be able to play with more species". Keeping `apc` would
have counted competence twice. The "continuum" is the point of it: the old
column was > 0 for 11 of the 99 July species, so `apc` was a community of one
bird, while *P* is > 0 for all 99. `community_weights = "apc"` now stops with
an error.

Abundance enters as **one number per species** — the weekly eBird index over the
wetland's wet start cells — not as a per-cell start weight; the per-cell
alternative is more faithful and would mean re-running the dispersal for every
species. A species that cannot be weighted carries **weight 0 and is named**,
with a `status` saying which piece is missing, rather than being given a median
stand-in.

**Two surfaces are written per day**, plus the envelope:

- `community_abs_{tag}` = `C_n(cell) = Σ_s w_s,n · W_s,n(cell)` — additive,
  summable over a city polygon, comparable across days and sites, and correctly
  all-zero on a day when everybody is still latent (day 1, always). Units are those of the
  weights: the eBird index, so an **index** of infectious birds per cell rather
  than a count, until question 4.2 is answered.
- `community_{tag}` = `C_n / sum(C_n)` — the normalised surface, which is what the
  urban, summary and figure steps read.
- the **envelope**, the highest single-species probability per cell: "could *any*
  species have carried it here?" It is not a probability distribution and tends
  to track whichever species has the widest kernel.

The per-species contribution per distance band is kept, so the model can always
answer *which* species carries the virus how far.

---

## 6. Reaching the towns

**There is no arrival date, only a rising probability.** At Doñana a few per cent
of the community probability sits on built cells as soon as there is a community
at all, because the wetland has a town 1 km away — on the runs of December 2026
it was 5.5 % on the first day with a non-empty surface. (Day 1 itself is empty
under the present epidemiology: nobody is out of the latent period yet.) Any statement of the form "the virus reaches the city on day n" must
name the probability level that counts as reached; the pipeline reports 0.1 %,
1 % and 5 %, and which one is the headline is open (5.5).

**GHS-SMOD is the authority** (decided 2026-12-20): urban = class 30 (urban
centre), suburban = 21–23 (urban cluster), rural = 12–13. It is the EU/UN DEGURBA
standard and population-based, which is what a public-health deliverable should
use; a plain built-share threshold makes every hamlet urban. The Esri built-patch
stand-in stays in the code for comparison only.

---

## 7. What a run is, and what it writes

Every setting that changes a number goes into a hash: `step_hash` for what the
per-species step statistics depend on, `run_hash` for everything else. **A run
writes into a folder of its own**,
`results/kernels/{site}/runs/{YYYY-MM-DD_HHMM}_{run_hash}/`, with
`run_settings.csv` beside the results and `run_log.csv` saying which script
wrote there, when and with which arguments. The hash in the name is what keeps
two settings from being mixed in one result — a later step only ever joins a run
whose hash matches its own — and the timestamp is what keeps two RUNS of the
same settings apart, which naming the folder after the hash alone did not
(changed 2026-12-23). `runs_index.csv` lists every run of the site. Paths are recorded there but deliberately **not** hashed — renaming a
folder must not orphan a run. The epidemiology is hashed by **content**
(`epi_digest`), so replacing the table — as the move from the simulated
placeholder to the estimated parameters did on 2026-12-22 — forces a new run
folder instead of mixing two epidemiologies in one result.

Per day the model reports the distance from the wetland within which 50 / 90 /
99 % of the probability lies, the area that covers, the species breakdown by
distance band, the share of mass that fell on cells without suitability, and the
modelled chain against the observed roost-to-roost displacement of the same
species.

The scripts, their order, their arguments and their outputs are in
[`spillover/scripts/README.md`](../scripts/README.md).
