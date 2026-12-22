> **ARCHIVED, and superseded in part on 2026-12-22.** The weighted-mixture method
> is still what the model does; the epidemiology in it is not. This document
> defines `pi_s(n)` from an incubation time plus infectious days and `c_s` as
> `AUC_above_PFU6`, with an `apc` weighting. Since the estimated WNV infection
> parameters arrived, a species' daily contribution is `W_s(n) = P_s·I_s·f_s(n)`,
> competence is `P·I` inside that weight, `apc` is gone and only `step1` and `ap`
> remain. The live description is `../how_it_works.md` §5; the reasoning is in
> `collaboration/decision_log.md`, 2026-12-22. Left here as it was written.

# Combining species kernels into a community dispersal surface (proposal, 2026-12-15)

Question: an outbreak of WNV is detected at wetland X in week t. How far could
the bird community of X have carried the virus after day 1, 2, 3, ...?

## Proposal: weighted mixture of per-species surfaces

Scope: local movement only. Migration is a separate question (user, 2026-12-15),
so all kernels are the non-migratory ones (nsd_TRUE).

Run the convolution (07) per species, then add the surfaces with weights:

    C_n(cell) = sum over species s of  a_s,t * v_s * c_s * pi_s(n) * W_s,n(cell)

| Term | Meaning | Source (on hand) |
|---|---|---|
| W_s,n | day-n dispersal surface of species s from the wet cells of X, sum 1 (09: kernel, x suitability of the month, renormalise) | kernels (developer), HSM `results/maps/<set>/<sp>_<MM>.tif` |
| a_s,t | number (index) of birds of s at X in week t | `abundance/Competence Species/Weekly/Geotiff_index_2023_aligned` (667 species), yearly index |
| v_s | probability that a bird of s carries the virus | `abundance/All_Species_Merged.xlsx`: `global_ratio` / `regions_ratios` (prevalence) |
| c_s | competence: how well s infects mosquitoes | species list announced by the user (2026-12-15) |
| pi_s(n) | 1 while the bird is infectious on day n, else 0: incubation_s < n <= incubation_s + infectious_days_s | same species list (incubation time, days of infection) |

C_n is then the expected number (index) of infectious birds per cell on day n.
Normalised (C_n / sum C_n) it is "where the virus is on day n", and the same
statistics as in 09 apply: distance quantiles from X and area holding 50/90/99 %.

### Incubation and infectious period (list announced 2026-12-15)

The species list with competence, incubation time and days of infection replaces
the viraemia curves: pi_s(n) becomes an on/off window per species, so no
viraemia curve is needed.

IMPORTANT: the bird keeps flying during incubation. The dispersal surface
W_s,n is therefore propagated from day 1 for every species; only the weight
is 0 until the incubation is over. A species with 2 days incubation and 4
infectious days contributes nothing on days 1-2 and its day 3-6 surfaces
afterwards - which are wider than its day-1 surface. The incubation does not
hold the birds back, it shifts where they are when they become infectious.

Two surfaces are worth keeping apart, and both come out of the same run:
- **infectious birds on day n**: weight pi_s(n) as above - where the virus can
  be passed to mosquitoes now;
- **virus carried to day n** (pi = 1 from day 1, bird still alive/viraemic):
  where virus-carrying birds are at all, regardless of whether they can infect.
The first is the one for the risk model; the second is the upper envelope.

Per species the contribution is non-zero only for
n in (incubation_s, incubation_s + infectious_days_s], so most species switch
off after a few days: by day 5 the community surface may be carried by a few
long-lived-viraemia species only. Worth showing as a breakdown.

## Why a mixture of surfaces, not one combined kernel

- Suitability weighting and renormalisation are species-specific (and not
  linear), so species must be run separately and combined afterwards.
- The sum can be broken down into its parts: for each day and distance band,
  the share contributed by each species ("which species carries the virus far?").
  This is likely the most useful message for the deliverable.
- Cost is small: one FFT per species and day (seconds). Hundreds of species x
  5 days is minutes per outbreak, which fits the aim "enter coordinates and days".

## Two steps (as in CLAUDE.md)

1. Without abundance: a_s = 1 for each species present at X in that month
   (present = suitability above a threshold in the wet cells, or
   `HSM/data/species_presence_months.csv`). Output: potential reach of the community.
   Optionally also an envelope map: maximum over species of W_s,n, or "any species
   with p > threshold". This answers "could the virus have reached cell x at all".
2. With abundance (a_s,t), prevalence (v_s) and infectious period (pi_s(n)):
   expected intensity. Comparing 1 and 2 shows how much abundance and host
   competence change the picture.

## Points to settle

- Day 0 of the clock: is day 1 the first day after infection, or after the
  outbreak was detected? A bird infected some days before detection has fewer
  infectious days left. Simplest for now: all birds infected on day 0 at X.
  Alternative: average over an unknown infection date (shifts and flattens the
  surfaces).
- How the announced list relates to `abundance/All_Species_Merged.xlsx`
  (`global_ratio` prevalence, `AUC_above_PFU6`, `host_category_tresholdabove_PFU6`):
  does competence replace `AUC_above_PFU6`, and does the list cover the same
  species? (`AUC_above_PFU6` is > 0 for only 146 of 932 species there; mallard,
  black stork, house sparrow and blackbird are 0, which looks odd for the sparrow.)
- Are incubation time and days of infection single numbers per species, or
  ranges/distributions? A range can be run as a min/max scenario.
- Birds that die of the infection, or stop moving while viraemic, are not
  modelled; if the list has mortality, it can enter as a survival factor per day.
- Spreading the virus also needs mosquitoes at the destination (later: a vector
  suitability layer as an extra weight).
- Season: suitability map of the outbreak month/week. Migration is out of scope
  (user, 2026-12-15): the model is about local movement, so the kernels with the
  migratory steps removed (nsd_TRUE) are used throughout. A bird that leaves on
  migration is a separate question and is not covered by these surfaces.
- Species without kernels: surrogates (kernel question 17); flag their share.
- Species names: HSM, abundance and kernels must use one taxonomy (synonym table).

---

## What was implemented (2026-12-21)

The proposal above is now code. `08_species_weights.R` builds the weights,
`09_community_surface.R` applies them and `13_compare_weighting.R` compares the
weightings; `spillover/scripts/README.md` ("Abundance: the second approach") is
the reference, and `decided_steps.md` records the decisions. In short:

- `a_s,t` — the weekly eBird index of the week the outbreak falls in, read at the
  wet start cells and summarised to **one number per species**.
- `v_s` — `global_ratio` from `All_Species_Merged.xlsx` (regional values
  available via `prevalence_source = "region"`).
- `c_s` — `AUC_above_PFU6`, used only in the `apc` weighting: it is > 0 for 11 of
  the 99 July species, and only one of those also has an abundance and a
  prevalence, so `apc` weights a single species (question 4.4). The announced competence list
  has not arrived (4.5).
- `pi_s(n)` — the infectious window of the simulated epidemiology table (01),
  as the fraction of day *n* the bird spends infectious.
- Both surfaces of the "Two surfaces worth keeping apart" paragraph are written:
  `community_abs_{tag}` is `C_n` itself, `community_{tag}` is `C_n/sum(C_n)`.

Of the "points to settle" above, two are now measured rather than guessed: the
announced list still has not arrived, and `AUC_above_PFU6` leaves one species
standing. Species names (the last point) remain the limiting factor: 25 of the
99 species of the Doñana run have no weekly eBird folder at all, which is partly
taxonomy and partly coverage, and nothing reconciles the two lists yet (6.1).
