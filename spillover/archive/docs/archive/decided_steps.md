> **ARCHIVED.** Superseded by `../how_it_works.md` (the method) and
> `../for_collaborators.md` (the same model for partners); the stub
> `../decided_steps.md` says where each part went. Its three-weighting table
> (`step1`, `ap`, `apc`) is out of date: `apc` was removed on 2026-12-22 and host
> competence is part of both remaining weightings. Left here as it was written.

# Bird-borne spread of WNV from a wetland: the approach we settled on

E4W spillover component — short overview for collaborators, 2026-12-15.
Status: tested end to end on Doñana with two species; the method is fixed, the
inputs for the full run are not all in yet.

## The question

A WNV outbreak is detected at a wetland. **How far could the bird community of
that wetland have carried the virus after day 1, 2, 3 ...?**
The answer should be available for any wetland and any number of days.

## The five steps

**1. Where do the birds start?**
The outbreak wetland is a Ramsar site; the birds start in its *wet* parts, taken
at 1 km resolution. Each starting cell is weighted by how much water it holds.
For Doñana this gives 220 starting cells.

**2. How far does one species move in a day?**
From the fitted daily-distance kernels (tracking data, Bayesian fits). We use
the fits with migratory steps removed: **this model is about local movement;
migration is a separate question.**

**3. Where is that species after each day?**
The starting surface is spread over the 1 km grid with the kernel, multiplied by
that species' habitat suitability map for the month, and rescaled. The result of
day *n* is the input for day *n+1*.

**Decision: we spread the whole surface at once (a convolution), instead of
simulating random birds.** The original plan was 1000 random starting points per
day. That only approximates what the convolution computes exactly — and badly:
with 1000 points, 35 % (mallard) to 69 % (black stork) of the probability ends
up in the wrong place, and resampling adds fresh error every day. The
convolution has no sampling noise, no number of points to justify, and takes
seconds per species and day.

**4. Combine the species into a community.**
Each species' daily surface is added up with a weight:

> **abundance at the wetland × prevalence × competence × infectious on that day**

The infectious term is an on/off window per species: a bird counts from the end
of its incubation period until its infectious days are over. **Birds keep flying
during incubation**, so every species is propagated from day 1 and only its
weight is zero at first — infectiousness starts where the bird is by then, not
at the wetland.

Two outputs per day:
- **community surface** — where the virus most likely is;
- **envelope** — the highest value any single species reaches in a cell, i.e.
  "could *any* bird of this community have brought it here".

We keep the per-species contribution, so we can always say *which* species
carries the virus how far.

**5. Report.** Per day: the distance from the wetland within which 50 / 90 / 99 %
of the probability lies, the area that covers, and the species breakdown by
distance band.

## Where we are

| | Status |
|---|---|
| Wet parts of Ramsar sites as starting cells | done — PROBA/CGLS 2019 (decided 2026-12-20; Esri was the stand-in and put the cells on the coast, Jaccard 0.30 against PROBA). Trade-off: a single 2019 epoch instead of an annual series, in exchange for seeing the seasonal marshes at all |
| Per-species daily surfaces, day 1–n | done |
| Community surface, step 1 (every species counts equally) | done, prototype |
| Community surface, step 2 (abundance, prevalence, competence, infectious window) | code ready; waiting for the species list and a check on the abundance index |
| Scale-up: all species, Europe, on the HPC | not started |

## Doñana test, two species, June, 5 days

> **⚠ Superseded, 2026-12-17.** The table below was produced before two corrections:
> the two-level roost/reach chain (2026-12-16) and the fix that applies habitat
> suitability once per day instead of twice (2026-12-17). Days 1–3 in particular
> are no longer what the code produces. Current numbers are always in
> `data_spillover/kernels/{site}/days/conv_days_stats_*.csv` and
> `.../community/community_step1_stats_*.csv`; this table is kept only to show
> what changed. Do not quote it.

Mallard and black stork, each species counting equally (step 1):

| Day | 50 % of the probability within | 90 % within | Area holding 90 % |
|---|---|---|---|
| 1 | 1 km | 9 km | 1,640 km² |
| 2 | 1 km | 31 km | 5,000 km² |
| 3 | 2 km | 62 km | 12,500 km² |
| 4 | 3 km | 84 km | 20,800 km² |
| 5 | 4 km | 101 km | 28,500 km² |

The split by distance is the point: within 1 km of the wetland the mallard
dominates (96 % of that band by day 5), while beyond 10 km it is essentially
only the black stork (96 % of the 10–50 km band). By day 5 the stork holds 37 %
of the whole community surface beyond 10 km, and 23 % beyond 50 km. With a
hundred species this is the figure that answers "which birds take the virus out
of the wetland".

*These numbers are a methods test, not a result: two species, provisional
kernel choices, and starting cells that still sit partly on the coast rather
than in the marshes.*

## What this does not yet do

- **No mosquitoes.** A bird surface is not a risk map; where the virus can be
  passed on also depends on the vector.
- **No migration**, by design.
- **Only two species**, and only those with tracking data have real kernels.
- **Unresolved assumptions** are listed in `open_questions.md`, with who can
  answer each one. The ones that would change the results most:
  whether the fitted distance is the net daily displacement or the farthest
  excursion; whether the heavy tails need a cap; whether weighting by habitat
  each day double-counts habitat that is already in the kernels; and whether the
  abundance index is comparable between species.

## Documents and code

- `spillover/docs/decided_steps.md` — this overview
- `collaboration/decision_log.md` — every decision, newest first, with who and why
- `spillover/docs/open_questions.md` — what is still open, by priority
- `spillover/docs/answered_questions.md` — the questions that are settled, with how
- `collaboration/working_together.md` — how two people and two AI assistants keep
  one record; read it before editing anything
- `spillover/docs/kernel_questions.md` — questions for the kernel developer
- `spillover/docs/community_dispersal_approach.md` — the combination formula
- `spillover/scripts/` — `01`–`03` inputs, downloads and starting cells, `04`–`07` kernels
  and days, `08`–`09` the community, `10`–`13` towns, summary, figures and the
  weighting comparison; `README.md` has the run order and the settings.

---

## Correction, 2026-12-16 — what the surfaces actually are

The kernel developer has confirmed what the fitted distances mean, and it
changes the label on our main product.

`sl_` is the **largest distance from the night roost to a daytime position
within one day cycle** — a foraging excursion radius, not a net displacement.
A bird that flies 20 km to feed and comes home is recorded as a 20 km step but
has not moved. So the day-by-day surfaces are a **reachability envelope**: how
far the virus could have been carried by day *n*, not where the birds are. That
is the right quantity for a worst-case spillover footprint, and it is what the
figures now say.

The chain was rebuilt in two levels to match: the **roost** relocates slowly
(mallard keeps its roost on 79 % of days, black stork on 36 %, both measured
from the tracking data), and each day the bird makes a fresh **excursion** out
from wherever its roost is. The reported surface is the excursion reach.

Two other decisions were settled at the same time:

- **The heavy tail is now cut at the largest observed non-migratory step of the
  species** — 278 km/day for the mallard, 661 km/day for the black stork —
  instead of an arbitrary 99 % quantile. Nobody else had a rule for this.
- **Only species with a kernel fitted from real tracking data are modelled.**
  There are no surrogate kernels from related species or body mass; a species
  without tracking data drops out of the community. This is a real limitation
  of the deliverable and we state it as one.

Every run of 07 now prints the modelled chain against the observed
roost-to-roost displacement of the same species (04 measures it;
`check_6_roost_chain.R` tests it at every lag). The model is still 3–4×
narrower than that benchmark; the reasons are in
`spillover/docs/kernel_answers_audit.md`, and the model has deliberately **not** been tuned to
close the gap, because the benchmark is not clean enough to tune against.

## Abundance: the second approach (2026-12-21)

The plan was always two approaches — the community without abundance, then with
it — and both are now in the code as the **same run with different weights**
(`08_species_weights.R` writes them, `09` applies them, `13` compares them;
`--weights=step1|ap|apc`). Nothing in the dispersal is re-computed for the
second approach, so the comparison is clean: the per-species day surfaces of 07
are identical and only the weight of each species differs.

| weighting | weight of species *s* on day *n* | the question it answers |
|---|---|---|
| `step1` | infectious window only | could the community have carried it here — **potential reach** |
| `ap` | abundance × prevalence × infectious window | where are the **infectious birds** |
| `apc` | abundance × prevalence × competence × infectious window | the same, with host competence |

Three decisions were taken with it (user, 2026-12-21):

- **08 writes the absolute surface as well as the normalised one.** `C_n` =
  Σ_s A_s·p_s·c_s·I_s(n)·W_s,n is additive, can be summed over a city polygon and
  compared between days and sites; the normalised surface, which is what step 1
  means and what the later scripts read, is derived from it. The units are those
  of the weights — the eBird index, so an *index* of infectious birds per cell
  rather than a count.
- **Abundance enters as one number per species**, the weekly eBird index at the
  wet start cells of the wetland, not as a per-cell start weight. The alternative
  is more faithful and would mean re-running the whole of 07 for every species.
- **A species that cannot be weighted carries weight 0 and is named**, rather
  than being given a median stand-in.

What it shows at Doñana in July, with four test species: the abundance-weighted
community is **much more concentrated** than the step-1 one — 90 % of it within
1.2 km of the wetland on day 4 against 7.6 km — because the far-ranging species
that dominate the step-1 envelope (here *Grus grus*) have little or no abundance
there, while *Fulica atra* and *Anas platyrhynchos* do. That is the result the
deliverable should show both halves of: step 1 is where the virus *could* go,
step 2 is where the birds that carry it actually are.

Two things make step 2 provisional rather than a result. Whether the eBird index
is comparable **between** species is unanswered (open question 4.2) and the whole
species ranking rests on it; and the only competence number on hand,
`AUC_above_PFU6`, is > 0 for 11 of the 99 species of the July run and only one of
those also has an abundance and a prevalence, which is why
`apc` is kept separate from `ap` (4.4).
