---
output:
  html_document: default
  word_document: default
---
# Spillover model: open questions

Revised 2026-12-22. Only what is **still open**: no decision yet, or a decision
that is provisional, waiting on someone, or not yet implemented. Each row says
**what the code does meanwhile**, so nothing is decided silently in the code.

Settled questions keep their numbers and move to
[`answered_questions.md`](answered_questions.md) — fourteen of them so far
(1.2, 1.4, 2.1, 2.3–2.7, 3.2, 3.7, 4.4, 4.5, 4.10, 5.4). The record is never
deleted, and the rows below still refer to those numbers.

Companion documents: `collaboration/decision_log.md` (every decision, newest
first, with who decided and why), `how_it_works.md` (the method),
`validation.md` (what was measured), `limitations.md` (what it does not do),
`collaboration/working_together.md` (how the two sides keep one record — read it
before editing), `kernels/questions.md` (the detailed list for the kernel
developer), `archive/community_dispersal_approach.md` (how species are combined).

**Priority:** 🔴 blocks the model · 🟠 changes the results · ⚪ good to know.
**Status:** *open* — nobody has answered · *assumed* — the code does something
provisional · *waiting* — the answer is on its way · *partly handled* — in the
code, but not finished.

Rows are listed by priority within each part. A question is closed by moving it
to `answered_questions.md` with its number, never by deleting it.

**38 questions are open** (recounted 2026-12-22, when 4.4, 4.5 and 3.7 were
answered by the arrival of the estimated WNV infection parameters and 3.14 was
raised): 9 🔴, 23 🟠, 6 ⚪ — 19 with no answer at all, 14 where the code runs on a
provisional assumption, and 5 half handled, reported or waiting. The nine that block the model: 3.10 and
3.11 (what the chain should do), 3.14 (whether nocturnal species were inverted),
4.11, 4.1 and 4.2 (which species are in the
community, and what the weights mean), 5.1 and 5.6 (bird map or risk map), 6.1
(one taxonomy across the data sets — now four of them, the WNV parameter table
following a newer checklist than the kernel folders, which 01 bridges with
eight hand-listed genus synonyms).

---

## 1. The outbreak wetland and the starting points

| # | | Question | Status / what the code does meanwhile |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 1.1 | 🟠 | Is "the wet part of a Ramsar site" the right source, or the whole Ramsar polygon? Birds roost in the wet parts but feed well beyond them. | *assumed*: wet cells only, ≥ 10 % wet share |
| 1.5 | 🟠 | Must the model also accept non-Ramsar wetlands, or any coordinates the user types? CLAUDE.md says any coordinates. | *open* |
| 1.3 | ⚪ | Start weight per cell: wet area, equal, or bird abundance? | *assumed*: wet area |

## 2. Dispersal kernels

The full list is in `kernels/questions.md`, Nina's answers in
`kernels/answers_Nina.md`, and what they do and do not settle in
`kernels/audit.md`. The ones still open:

| # | | Question | Status / what the code does meanwhile |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 2.2 | 🟠 | Should the heavy tail be capped, and at what? The half-Cauchy of *C. nigra* draws impossible distances. | **provisional, revisit with the full kernel set**: the code cuts at the empirical 99.9 % of observed steps (`tail_rule = "quantile_obs"`, `tail_quant = 0.999`, 04) — changed from `max_observed` when the full set arrived, because one absurd step sets the kernel size under that rule. Over the 99 July species the truncation distance is median 362 km / max 1209 km under `quantile_obs` against median 631 km / max 1685 km under `max_observed`. The 2026-12-17 decision it replaced was: cap at the largest observed non-migratory step per species, mallard 278 km/day, stork 661 km/day. Measured alternatives at 0.74 km cells — mallard: 99 % 12.9 km (37², 1.99 % of fitted mass dropped), 99.5 % 16.3 km (45², 1.25 %), 99.7 % 22.7 km (63², 0.61 %), 99.9 % 55.8 km (153², 0.06 %), max 278 km (753², 0 %); stork: 99 % 304 km (825², 1.28 %), 99.5 % 338 km (917², 1.15 %), 99.7 % 380 km (1029², 1.02 %), 99.9 % 434 km (1175², 0.89 %), max 661 km (1789², 0.59 %). The species differ in kind: the mallard max is a lone outlier 5× its 99.9 %, while the stork has a genuine heavy tail where the cut barely changes the mass dropped. Proposal on the table: empirical 99.9 % of observed steps (not of the fitted kernel — for a half-Cauchy that gives thousands of km), plus a reported per-species truncated-mass column, because truncated mass is **renormalised inward** and so turns rare long jumps into extra probability near home — the opposite of what a risk product should do. **Decide once the kernels for all species are in**, since the right rule depends on how many species look like the mallard and how many like the stork |
| 2.8 | 🟠 | Are a few individuals dominating a fit? | **answered, but nothing done about it**: fits are blind to individual, age and sex. Measured: the top stork holds 16 % of steps and the top 5 hold 51 % (40 birds); the mallard is well spread. Still to do: a per-species reliability flag, so a fit carried by three birds is not read like one carried by forty |
| 2.9 | 🟠 | Are the tracked populations transferable to Doñana? | *assumed*, **measured**: mallard 86 % central/eastern Europe, none from Iberia; stork spread over Europe, Asia and Iberia/NW Africa. Nina's assumption is that the scales transfer; we use it and must report it as a limitation |
| 2.11 | 🟠 | Does a lower GPS fix rate shorten the measured daily maximum, making species incomparable? | *open*: *"we didn't check this"* |
| 2.10 | ⚪ | Which kernel when ΔLOOIC is small, and posterior median or draws? | *open*: Nina *"not sure"* / *"depends what we want"*. `kernel_pick = "best"`, posterior medians |

## 3. The multi-day chain

| # | | Question | Status / what the code does meanwhile |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 3.10 | 🔴 | **Should return-to-roost be modelled at all?** The chain currently carries the measured roost fidelity explicitly (the roost mostly stays put, the day's excursion radiates from it). The alternative is to ignore it and let the position move freely each day. Over five days the two differ a lot: with fidelity the surface stays anchored near the wetland, without it it diffuses outward steadily. For: it is what the tracking shows. Against: a viraemic bird may not behave like a healthy one, fidelity measured over a year may not hold in the weeks after an outbreak, and a precautionary risk product may want the wider answer | *open*: asked of the collaborators in `for_collaborators.md`; code has it ON (`use_roost_fidelity`) |
| 3.11 | 🔴 | **eBird and the HSM disagree about which species are at the site.** Found in the 100-species test run: *Alopochen aegyptiaca* has a real eBird abundance in Doñana in mid-July, but its 2025 suitability map is range-masked and has **zero** valid cells there, so it cannot be dispersed at all. Which source decides presence? Options: trust eBird and treat a missing range as suitability 0 but still let the bird move (it is present, so the range mask is wrong); trust the HSM and drop the species (current behaviour, with a warning); or reconcile the two lists once, by hand, per site. The choice changes which species make up the community | *open*: 07 drops the species with a named warning. Count on the real data unknown until the kernels arrive — worth measuring then |
| 3.1 | 🟠 | Daily steps independent and directions uniform? Real birds keep a heading and return to roosts. | **partly handled**: return-to-roost is now in the model (2.3); directional persistence is not. The modelled roost chain is 3–4× narrower than the observed displacement, reported as `ratio_q90` on every run of 07 |
| 3.3 | 🟠 | Is habitat suitability the right daily weight at all? It says where a species occurs, not where it lands after a flight. | *assumed*: used as the weight |
| 3.4 | 🟠 | Probability that lands on sea or outside the map is currently redistributed onto suitable cells by the renormalisation. Should it instead be treated as lost (birds that leave the system)? | *assumed*: redistribute |
| 3.8 | 🟠 | Birds start at the centre of a start cell, not at a random point within it. That overstates how much probability stays in the start cell on day 1 (mallard: 0.27 against 0.21, about 25 % too high). Worth modelling the start position properly? | *assumed*: point start, documented in `00_kernel_functions.R` |
| 3.9 | 🟠 | On day 1 about a quarter of the probability lands on cells with no suitability value (sea, outside the map) and is redistributed; by day 5 it is 5–7 %. That is mostly the coastal start cells of 1.2. Does it change once Copernicus gives proper marsh start cells? | *reported* per day in the 07 stats (`share_without_suitability`) |
| 3.12 | 🟠 | **q90 cannot resolve high roost fidelity.** In the test run eight to ten of the 99 species had a modelled q90 of exactly 0 km (`validation.md` §7 says ten, this row said eight; the run has been deleted, so the count cannot be settled until the check is re-run), because their roost-fidelity share (0.72–0.94) keeps 90 % of the mass inside the start cells. For those species the validation ratio is 0 and the check says nothing. Does the validation need a finer quantile, or a sub-cell measure, for high-fidelity species? | *open*: `ratio_q90` reported as-is; 13 excludes the zeros from the log plot and counts them as failures |
| 3.14 | 🔴 | **Were nocturnal species inverted, and should they be?** The delivered day-cycle table takes the **median night position** as the roost and measures the excursion from it to the *daytime* positions. For a nocturnal bird that is the wrong way round: its roost is where it spends the day, and at night it is foraging, so `x_1, y_1` would be the centre of the active range and `sl_max` an offset between two places rather than an excursion radius. The kernel developer's answer says the calculation is "from the median night position to day locations *(for diurnal species)*" — and that parenthesis was never followed up, so we do not know whether any species was treated as nocturnal. The validation would not catch it: model and benchmark are built on the same anchor. | *open, nobody has asked* (raised 2026-12-22): the code does **nothing** special for them — there is no diurnality flag anywhere in `spillover/`. Five species of the July Doñana run are nocturnal or crepuscular (*Asio flammeus*, *Bubo bubo*, *Gallinago gallinago*, *Ixobrychus minutus*, *Nycticorax nycticorax*); they move less and stay put more than the other 94 (median `stay_share` 0.74 vs 0.55), which is consistent with the swap but equally with their real ecology. They hold 3.6 % of the `step1` weight and 2.4 % of `ap`, and only the night heron carries any `ap` weight at all, so nothing at Doñana turns on it today. Full write-up in `roosts.md` §5 |
| 3.13 | 🟠 | **Should the chain stop at the last day on which somebody is infectious, or run to the last day any species is still being propagated?** The two can differ per weighting: a trailing day is empty when the only species still being propagated carry weight 0 under that weighting, and the number of days is then the same for every weighting while the number of *meaningful* days is not, so the last panel of a step-2 figure can be blank. | *assumed* (raised 2026-12-22): `n_days_run` stays the maximum over species of the infectious window, trailing empty days included. They are written as zero surfaces (a real answer: "no infectious bird anywhere"), carry `total_weight = 0` in the 09 stats, and are skipped when a figure picks its map window — 09, 10 and 12 all take the last day that *has* a surface. **Restated 2026-12-22 (second entry of the day):** the example this row was written with — Doñana running to day 10 with *Circus cyaneus* and *Falco columbarius* alone under `ap` — came from the simulated epidemiology. With the estimated parameters the run is 4 days for 84 of the 99 species and 5 for the other 15, so the question now concerns day 5, and **day 1 is empty under every weighting** because the shortest latent period is 1.57 days. Related to 3.7, now answered |
| 3.5 | ⚪ | Should birds be able to return to the outbreak wetland (site fidelity) rather than only diffuse away? | *open*: only implicit, through suitability |
| 3.6 | ⚪ | Suitability of the outbreak month for every day, or of the month each day falls in? | *assumed*: one month |

## 4. Combining the community

| # | | Question | Status / what the code does meanwhile |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 4.1 | 🔴 | Which species count as "present" at the outbreak wetland: suitability above a threshold, `species_presence_months.csv`, or abundance > 0? | *open, and the two answers differ a lot*: the run has 99 species (kernel fit + suitability map for the month); 74 have a weekly eBird layer, and the index is > 0 at the Doñana wet cells for 42 of them (25 have no layer, 17 have one that is zero there). Step 1 keeps all 99, step 2 keeps the 29 with abundance AND prevalence - so "who is in the community" currently depends on which weighting is run, not on a decision (6.1 is the other half of this) |
| 4.2 | 🔴 | Is the weekly eBird abundance index comparable **between** species, or only within a species? If only within, the weighted sum of step 2 is not meaningful without a conversion. | *open, and now load-bearing*: step 2 is implemented (08 and 09, 2026-12-21) and reads the index as if it were comparable between species. At Doñana in July three species hold 58 % of the weight, so the answer decides the species ranking of the whole step. Until it comes, step 2 is a comparison against step 1, not a result |
| 4.11 | 🔴 | **Should the analysis use only species that have all four — a dispersal kernel, a suitability map, an abundance and epidemiological data — or everything with a kernel and a map, with the missing pieces filled in or set aside?** The four data sets cover different species, so their intersection is far smaller than any one of them, and a community built on the intersection is both smaller and differently composed than one built on the kernels alone. It is the question behind 4.1 and 4.2: each of those asks what one missing piece should mean, this one asks for the rule. | *open, nobody has decided* (raised 2026-12-21, updated 2026-12-22): the code answers differently per weighting, which is not a decision but a side effect — `step1` keeps the 99 species with a kernel and a July suitability map, `ap` the 29 of those that also have an eBird abundance and a prevalence. Epidemiology could be a third filter — the estimated WNV infection parameters cover 150 of the 191 kernel species — but at Doñana in July it filters nobody: all 99 are covered. `epi_missing = "zero"` (assistant default) decides for a run where that is not true. 08 writes every species with a `status` saying which piece is missing, so whatever is decided can be applied without re-running the chain |
| 4.3 | 🟠 | Prevalence: `global_ratio` or the regional value in `regions_ratios`? Which region code covers Spain? | *assumed*: `prevalence_source = "global"` (08). The regional route is implemented (`prevalence_source = "region"`, `prevalence_region`, default "10") and needs only the right code. `global_ratio` is present for 46 of the 99 July species; the other 53 carry weight 0 and are named |
| 4.6 | 🟠 | Are incubation time and days of infection single numbers or ranges? A range can be run as a best/worst case. | *partly answered 2026-12-22*: the delivered table gives conditional **means** — one latent period, one infectious duration, one intensity per species — so the chain runs single numbers. The imputed curves behind them do have a spread (`prob_exceedance` is the only part of it that reaches us), so a best/worst case is still possible if the quantiles are delivered. Asked for |
| 4.7 | 🟠 | Does day 1 count from infection or from detection of the outbreak? A bird infected before detection has fewer infectious days left. | *assumed*: all infected on day 0 at the wetland |
| 4.8 | ⚪ | Should birds that die of the infection, or stop moving while viraemic, be removed? | *open*: not modelled |
| 4.9 | ⚪ | Is the envelope map (highest single-species probability per cell) useful to the partners, or confusing? It is not a probability distribution and ignores how many birds there are. | *assumed*: produced alongside the main surface |

## 5. From bird surfaces to risk

Urban arrival: proposal in `archive/urban_arrival_proposal.md`.

| # | | Question | Status / what the code does meanwhile |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 5.1 | 🔴 | A bird only passes the virus on where there are competent mosquitoes. Should the destination be weighted by vector suitability or temperature? Without it this is a bird map, not a risk map. | *open*: not included |
| 5.6 | 🔴 | The daily habitat weighting suppresses urban arrival by construction, since wetland birds have low suitability in cities. Do the suitability maps let the bridge species (house sparrow, blackbird, magpie) into towns? They are the ones that matter for spillover. | *open*: now measurable — the July run has 99 species, and 10 reports the urban share per day per weighting |
| 5.2 | 🟠 | Should the output be weighted by human population, or by horses and poultry, to become the risk map the project promises? | *open* |
| 5.3 | 🟠 | What exactly is the deliverable: probability surfaces, distance reached per day, or worked examples for selected hotspots? | *open* |
| 5.5 | 🟠 | "The virus reaches a city" is not a date but a probability. Which level counts as reached (0.1 %, 1 %, 5 %), or should it be the expected number of infectious birds passing 1? | *open*: must be stated in every figure |

## 6. Data and computing

| # | | Question | Status / what the code does meanwhile |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 6.1 | 🔴 | One taxonomy across habitat maps, abundance tables and kernels. HSM has `species_name_synonyms.csv`; the abundance tables use eBird. Do they match? | *open* |
| 6.2 | 🟠 | Which habitat map set: the 2025 maps, or the running 10-year window? | *assumed*: the set named by the outbreak year, `hsm_set <- format(outbreak_date, "%Y")`, so today `spillover/data/hsm_maps/2025/` (4705 maps). It is part of `run_hash`, so another set is another run folder |
| 6.3 | 🟠 | Suitability is stored 0–1000. Is it a probability, or a relative index that should not be multiplied with probabilities? | *assumed*: ÷1000, used as a weight |
| 6.4 | 🟠 | Lat/lon or equal-area grid? Cells shrink towards the north, and the kernel assumes a constant cell size around the site. | *assumed*: lat/lon for the test; decide before the EU run |
| 6.5 | 🟠 | EU-wide, hundreds of species, many outbreak sites: run on the HPC? One species-day is seconds, but it multiplies. | *open*: ask before writing HPC scripts |
