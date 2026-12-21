# Spillover model: open questions

Revised 2026-12-15. One list for every open point, so nothing is decided
silently in the code. Each question says **who can answer it** and **what the
code does meanwhile**.

Companion documents: `decided_steps.md` (what is settled),
`kernel_questions.md` (the detailed list for the kernel developer),
`community_dispersal_approach.md` (how species are combined).

**Priority:** 🔴 blocks the model · 🟠 changes the results · ⚪ good to know.
**Status:** *open* — needs an answer · *assumed* — provisional answer in the
code · *waiting* — the answer is on its way.

---

## 1. The outbreak wetland and the starting points

| # | | Question | Who | Status / current code |
|---|---|---|---|---|
| 1.1 | 🟠 | Is "the wet part of a Ramsar site" the right source, or the whole Ramsar polygon? Birds roost in the wet parts but feed well beyond them. | project | *assumed*: wet cells only, ≥ 10 % wet share |
| 1.2 | 🟢 | Esri "flooded vegetation" misses the seasonal marshes of Doñana, so the wet cells end up on the coast and in the estuary — the wrong place to start. | project | **decided 2026-12-20**: `wet_source = "proba"` (CGLS 100 m epoch 2019, 1 km, Zenodo 11164943). Measured: Esri vs PROBA overlap only Jaccard 0.30; PROBA puts 138 cells inland in the marismas, 174 of its cells are seasonal-only. Trade-off accepted: a single 2019 epoch instead of an annual series (see `pipeline_steps.md`). CLMS route parked |
| 1.3 | ⚪ | Start weight per cell: wet area, equal, or bird abundance? | project | *assumed*: wet area |
| 1.4 | 🟠 | Which land-cover year defines the wet parts — the outbreak year or a fixed reference? | project | *settled by 1.2, but not by choice*: PROBA is a single epoch, so the wet parts are fixed at **2019** and no longer follow the outbreak year. The Esri rules (`wet_esri_rule`: single / mean / persistence over 2017–2023) stay in the code if a year-matched wetland is ever needed. Note `yr` is still not part of `run_hash` |
| 1.5 | 🟠 | Must the model also accept non-Ramsar wetlands, or any coordinates the user types? CLAUDE.md says any coordinates. | project | *open* |

## 2. Dispersal kernels

The full list is in `kernel_questions.md`, Nina's answers in
`kernel_questions_answer_Nina.md`, and what they do and do not settle in
`kernel_answers_audit.md`. The ones that block us:

| # | | Question | Who | Status / current code |
|---|---|---|---|---|
| 2.1 | 🔴 | Is `sl_` the net displacement from one day to the next, or the farthest point reached within the day? | kernel dev | **answered**: the farthest point from the night roost, *"shouldn't be used as it is"*. So 09/10 give a reachability envelope, not a location — to be renamed everywhere |
| 2.2 | 🟠 | Should the heavy tail be capped, and at what? The half-Cauchy of *C. nigra* draws impossible distances. | **us** | **provisional, revisit with the full kernel set** (user, 2026-12-17): cap at the largest observed non-migratory step per species (`tail_rule = "max_observed"`, 04 (was 04)): mallard 278 km/day, stork 661 km/day. Measured alternatives at 0.74 km cells — mallard: 99 % 12.9 km (37², 1.99 % of fitted mass dropped), 99.5 % 16.3 km (45², 1.25 %), 99.7 % 22.7 km (63², 0.61 %), 99.9 % 55.8 km (153², 0.06 %), max 278 km (753², 0 %); stork: 99 % 304 km (825², 1.28 %), 99.5 % 338 km (917², 1.15 %), 99.7 % 380 km (1029², 1.02 %), 99.9 % 434 km (1175², 0.89 %), max 661 km (1789², 0.59 %). The species differ in kind: the mallard max is a lone outlier 5× its 99.9 %, while the stork has a genuine heavy tail where the cut barely changes the mass dropped. Proposal on the table: empirical 99.9 % of observed steps (not of the fitted kernel — for a half-Cauchy that gives thousands of km), plus a reported per-species truncated-mass column, because truncated mass is **renormalised inward** and so turns rare long jumps into extra probability near home — the opposite of what a risk product should do. **Decide once the kernels for all species are in**, since the right rule depends on how many species look like the mallard and how many like the stork |
| 2.3 | 🟠 | The surfaces have no "stayed put" mass and drift out too fast. | kernel dev / **us** | **done**: 09 now chains the ROOST with a measured fidelity mass (mallard keeps its roost 79 % of days, stork 36 %) and applies the excursion kernel on top of it each day. The 50 m cut is deliberate and sub-cell, so harmless |
| 2.4 | 🟠 | Maximum daily distance or median? | kernel dev / project | **answered**: both are excursion distances from the roost (max and median of the day's positions), neither is displacement. Still using the maximum |
| 2.5 | 🟠 | Seasonal kernels? Outbreaks are late-summer; distances differ by season. | kernel dev | **answered**: not planned. One kernel for the year; only the suitability map varies by month. Report as a limitation |
| 2.6 | 🔴 | Species without tracking data: which surrogate kernel, and will the source be flagged? | project | **decided**: no surrogates. Only species with a kernel fitted from real tracking data are modelled; the rest drop out of the community. 09 and 10 drop them with a warning. A stated limitation of the deliverable |
| 2.7 | 🔴 | Observed net displacement after 2–5 days, to check our chaining. | **us** | **done ourselves**: not available from Nina, but computable from the roost coordinates `x_1, y_1`. Result in `kernel_answers_audit.md` §2 — our chain is too narrow on day 1 and spreads about twice as fast as reality |
| 2.8 | 🟠 | Are a few individuals dominating a fit? | kernel dev / **us** | **answered**: fits are blind to individual, age and sex. Measured: the top stork holds 16 % of steps and the top 5 hold 51 % (40 birds); the mallard is well spread. Needs a per-species reliability flag |
| 2.9 | 🟠 | Are the tracked populations transferable to Doñana? | kernel dev / **us** | **measured**: mallard 86 % central/eastern Europe, none from Iberia; stork spread over Europe, Asia and Iberia/NW Africa. Nina's assumption is that the scales transfer |
| 2.10 | ⚪ | Which kernel when ΔLOOIC is small, and posterior median or draws? | **us** | *open*: Nina *"not sure"* / *"depends what we want"*. `kernel_pick = "best"`, posterior medians |
| 2.11 | 🟠 | Does a lower GPS fix rate shorten the measured daily maximum, making species incomparable? | kernel dev | *open*: *"we didn't check this"* |

## 3. The multi-day chain

| # | | Question | Who | Status / current code |
|---|---|---|---|---|
| 3.1 | 🟠 | Daily steps independent and directions uniform? Real birds keep a heading and return to roosts. | kernel dev / project | **partly handled**: return-to-roost is now in the model (2.3); directional persistence is not. The modelled roost chain is 3–4× narrower than the observed displacement, reported as `ratio_q90` on every run of 09 |
| 3.2 | 🟠 | **Is habitat counted twice?** The fitted distances already come from birds moving through real landscapes; we then multiply by a suitability map every day. | project / kernel dev | **answered, closed**: Nina endorses it — the distance gives the circle, suitability narrows the direction |
| 3.3 | 🟠 | Is habitat suitability the right daily weight at all? It says where a species occurs, not where it lands after a flight. | project | *assumed*: used as the weight |
| 3.4 | 🟠 | Probability that lands on sea or outside the map is currently redistributed onto suitable cells by the renormalisation. Should it instead be treated as lost (birds that leave the system)? | project | *assumed*: redistribute |
| 3.11 | 🔴 | **eBird and the HSM disagree about which species are at the site.** Found in the 100-species test run: *Alopochen aegyptiaca* has a real eBird abundance in Doñana in mid-July, but its 2025 suitability map is range-masked and has **zero** valid cells there, so it cannot be dispersed at all. Which source decides presence? Options: trust eBird and treat a missing range as suitability 0 but still let the bird move (it is present, so the range mask is wrong); trust the HSM and drop the species (current behaviour, with a warning); or reconcile the two lists once, by hand, per site. The choice changes which species make up the community | project | *open*: 09 drops the species with a named warning. Count on the real data unknown until the kernels arrive — worth measuring then |
| 3.12 | 🟠 | **q90 cannot resolve high roost fidelity.** In the test run 08 of 99 species had a modelled q90 of exactly 0 km, because their roost-fidelity share (0.72–0.94) keeps 90 % of the mass inside the start cells. For those species the validation ratio is 0 and the check says nothing. Does the validation need a finer quantile, or a sub-cell measure, for high-fidelity species? | **us** | *open*: `ratio_q90` reported as-is; 13 excludes the zeros from the log plot and counts them as failures |
| 3.10 | 🔴 | **Should return-to-roost be modelled at all?** The chain currently carries the measured roost fidelity explicitly (the roost mostly stays put, the day's excursion radiates from it). The alternative is to ignore it and let the position move freely each day. Over five days the two differ a lot: with fidelity the surface stays anchored near the wetland, without it it diffuses outward steadily. For: it is what the tracking shows. Against: a viraemic bird may not behave like a healthy one, fidelity measured over a year may not hold in the weeks after an outbreak, and a precautionary risk product may want the wider answer | project / collaborators | *open*: asked of the collaborators in `pipeline_for_collaborators.md`; code has it ON (`use_roost_fidelity`) |
| 3.5 | ⚪ | Should birds be able to return to the outbreak wetland (site fidelity) rather than only diffuse away? | project | *open*: only implicit, through suitability |
| 3.6 | ⚪ | Suitability of the outbreak month for every day, or of the month each day falls in? | project | *assumed*: one month |
| 3.7 | ⚪ | How many days — 5, or until every species' infectious period is over? | project | *assumed*: 5 |
| 3.8 | 🟠 | Birds start at the centre of a start cell, not at a random point within it. That overstates how much probability stays in the start cell on day 1 (mallard: 0.27 against 0.21, about 25 % too high). Worth modelling the start position properly? | project | *assumed*: point start, documented in `00_kernel_functions.R` |
| 3.9 | 🟠 | On day 1 about a quarter of the probability lands on cells with no suitability value (sea, outside the map) and is redistributed; by day 5 it is 5–7 %. That is mostly the coastal start cells of 1.2. Does it change once Copernicus gives proper marsh start cells? | project | *reported* per day in the 09 stats (`share_without_suitability`) |

## 4. Combining the community

| # | | Question | Who | Status / current code |
|---|---|---|---|---|
| 4.1 | 🔴 | Which species count as "present" at the outbreak wetland: suitability above a threshold, `species_presence_months.csv`, or abundance > 0? | project | *open*: prototype uses the 2 test species |
| 4.2 | 🔴 | Is the weekly eBird abundance index comparable **between** species, or only within a species? If only within, the weighted sum of step 2 is not meaningful without a conversion. | abundance person | *open*: blocks step 2 |
| 4.3 | 🟠 | Prevalence: `global_ratio` or the regional value in `regions_ratios`? Which region code covers Spain? | abundance person | *open* |
| 4.4 | 🟠 | `AUC_above_PFU6` is > 0 for only 146 of 932 species, and 0 for mallard, black stork, house sparrow and blackbird — the sparrow is a known competent host. What does the column mean? | abundance person | *open*: superseded by the announced list? |
| 4.5 | 🔴 | Does the announced species list (competence, incubation time, days of infection) replace `AUC_above_PFU6`, and does it cover the same species? | project | *waiting* |
| 4.6 | 🟠 | Are incubation time and days of infection single numbers or ranges? A range can be run as a best/worst case. | project | *waiting* |
| 4.7 | 🟠 | Does day 1 count from infection or from detection of the outbreak? A bird infected before detection has fewer infectious days left. | project | *assumed*: all infected on day 0 at the wetland |
| 4.8 | ⚪ | Should birds that die of the infection, or stop moving while viraemic, be removed? | project | *open*: not modelled |
| 4.10 | 🔴 | **What should step 2 write — a normalised community probability, or absolute expected infectious birds?** Today 08 writes `com = Σ_s w_s·W_s / Σ_s w_s`, which sums to 1 and therefore erases magnitude (multiply every competence by 10 and the output is identical), comparability across days, sites and months, and any effect of the infectious window beyond changing the species mix; with every species still incubating on day 1 it divides by zero and crashes. The alternative is `C_n(cell) = Σ_s A_s·p_s·c_s·I_s(n)·W_s,n(cell)` in expected infectious birds per cell — additive, summable over a city polygon, comparable across days and sites, all-zero (correct) on day 1, and the normalised surface is recoverable from it as `C_n / sum(C_n)`, so writing `C_n` strictly dominates. It also allows `P(≥1 infectious bird) ≈ 1 − exp(−C)`, a risk map with a defensible meaning. Demands: abundance on the grid (4.2), prevalence (4.3, 4.4), units carried in the file, a missing species in the weights table becoming an error instead of a silent zero, and a decision on 3.4 — for a count of birds, mass that lands on the sea is gone, and renormalising it back invents birds | project | **deferred by the user, 2026-12-17: decide when the full kernel data set arrives.** Recommendation on record: write `C_n` and derive the normalised surface from it |
| 4.9 | ⚪ | Is the envelope map (highest single-species probability per cell) useful to the partners, or confusing? It is not a probability distribution and ignores how many birds there are. | project | *assumed*: produced alongside the main surface |

## 5. From bird surfaces to risk

Urban arrival: proposal in `urban_arrival_proposal.md`.

| # | | Question | Who | Status / current code |
|---|---|---|---|---|
| 5.1 | 🔴 | A bird only passes the virus on where there are competent mosquitoes. Should the destination be weighted by vector suitability or temperature? Without it this is a bird map, not a risk map. | project | *open*: not included |
| 5.2 | 🟠 | Should the output be weighted by human population, or by horses and poultry, to become the risk map the project promises? | project | *open* |
| 5.3 | 🟠 | What exactly is the deliverable: probability surfaces, distance reached per day, or worked examples for selected hotspots? | project | *open* |
| 5.4 | 🔴 | Urban areas: is the authoritative definition GHSL degree of urbanisation (GHS-SMOD, the EU DEGURBA standard, population-based) or our Esri built-area patches? | project | *open*: proxy proposed, to be calibrated |
| 5.5 | 🟠 | "The virus reaches a city" is not a date but a probability. Which level counts as reached (0.1 %, 1 %, 5 %), or should it be the expected number of infectious birds passing 1? | project | *open*: must be stated in every figure |
| 5.6 | 🔴 | The daily habitat weighting suppresses urban arrival by construction, since wetland birds have low suitability in cities. Do the suitability maps let the bridge species (house sparrow, blackbird, magpie) into towns? They are the ones that matter for spillover. | project (HSM) | *open*: invisible with the 2 test species |

## 6. Data and computing

| # | | Question | Who | Status / current code |
|---|---|---|---|---|
| 6.1 | 🔴 | One taxonomy across habitat maps, abundance tables and kernels. HSM has `species_name_synonyms.csv`; the abundance tables use eBird. Do they match? | project | *open* |
| 6.2 | 🟠 | Which habitat map set: `results/maps/2025`, or the running 10-year window? | project | *assumed*: 2025 |
| 6.3 | 🟠 | Suitability is stored 0–1000. Is it a probability, or a relative index that should not be multiplied with probabilities? | project (HSM) | *assumed*: ÷1000, used as a weight |
| 6.4 | 🟠 | Lat/lon or equal-area grid? Cells shrink towards the north, and the kernel assumes a constant cell size around the site. | project | *assumed*: lat/lon for the test; decide before the EU run |
| 6.5 | 🟠 | EU-wide, hundreds of species, many outbreak sites: run on the HPC? One species-day is seconds, but it multiplies. | project | *open*: ask before writing HPC scripts |
