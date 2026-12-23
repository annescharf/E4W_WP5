---
output:
  html_document: default
  word_document: default
---
# Spillover model: answered questions

The rows that left [`open_questions.md`](open_questions.md) once they were
settled. They keep their original numbers, because the code, the decision log
and the other documents refer to them by number, and because a question that
was answered once is the cheapest way to see why the model is built as it is.

Nothing is deleted here either. If one of these is reopened, move it back and
add an entry to `collaboration/decision_log.md` saying why.

The last column is the wording the question was closed with; who decided, and
when, is in `collaboration/decision_log.md`.

**2026-12-23, second pass**: 3.9 was closed by reassessment rather than by an
answer — both of its halves had been settled elsewhere (1.2 and 3.4). The
reassessment that found it is in `open_questions.md`, part 7's introduction and
the header, and in the decision log of that day.

**2026-12-23**: nine rows arrived at once — 1.1, 3.3, 3.4, 3.10, 4.7, 4.8, 5.1,
6.3 and 6.5 — when the user went through the open list in one pass. Two of them
close by scope rather than by method: 4.8 (sick birds are not modelled) and 5.1
(no vector or temperature weighting, so the deliverable is a bird map, not a risk
map). Both have to be stated as limitations, not forgotten as settled.

---

## 1. The outbreak wetland and the starting points

| # | | Question | How it was settled |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 1.2 | 🟢 | Esri "flooded vegetation" misses the seasonal marshes of Doñana, so the wet cells end up on the coast and in the estuary — the wrong place to start. | **decided 2026-12-20**: `wet_source = "proba"` (CGLS 100 m epoch 2019, 1 km, Zenodo 11164943). Measured: Esri vs PROBA overlap only Jaccard 0.30; PROBA puts 138 cells inland in the marismas, 174 of its cells are seasonal-only. Trade-off accepted: a single 2019 epoch instead of an annual series (see `validation.md` §2). CLMS route parked |
| 1.4 | 🟠 | Which land-cover year defines the wet parts — the outbreak year or a fixed reference? | *settled by 1.2, but not by choice*: PROBA is a single epoch, so the wet parts are fixed at **2019** and no longer follow the outbreak year. The Esri rules (`wet_esri_rule`: single / mean / persistence over 2017–2023) stay in the code if a year-matched wetland is ever needed. Note `yr` is still not part of `run_hash` |
| 1.1 | 🟢 | Is "the wet part of a Ramsar site" the right source, or the whole Ramsar polygon? Birds roost in the wet parts but feed well beyond them. | **answered 2026-12-23**: neither — *"Ramsar is just an orientation, any wetland can be selected"*. The start is the **wet cells**, not the polygon, and the polygon is not what selects them (1.5 carries the consequence). The wet rule itself (PROBA water share ≥ `wet_min_share_pct`) stands. The feeding-beyond-the-wetland half is answered by the chain and not by the start: the day's excursion kernel takes the bird out of the wet cells on day 1 |

## 2. Dispersal kernels

| # | | Question | How it was settled |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 2.1 | 🔴 | Is `sl_` the net displacement from one day to the next, or the farthest point reached within the day? | **answered**: the farthest point from the night roost, *"shouldn't be used as it is"*. So 09/10 give a reachability envelope, not a location — to be renamed everywhere |
| 2.3 | 🟠 | The surfaces have no "stayed put" mass and drift out too fast. | **done**: 07 now chains the ROOST with a measured fidelity mass (mallard keeps its roost 79 % of days, stork 36 %) and applies the excursion kernel on top of it each day. The 50 m cut is deliberate and sub-cell, so harmless |
| 2.4 | 🟠 | Maximum daily distance or median? | **answered**: both are excursion distances from the roost (max and median of the day's positions), neither is displacement. Still using the maximum |
| 2.5 | 🟠 | Seasonal kernels? Outbreaks are late-summer; distances differ by season. | **answered**: not planned. One kernel for the year; only the suitability map varies by month. Report as a limitation |
| 2.6 | 🔴 | Species without tracking data: which surrogate kernel, and will the source be flagged? | **decided**: no surrogates. Only species with a kernel fitted from real tracking data are modelled; the rest drop out of the community. 07 and 09 drop them with a warning. A stated limitation of the deliverable |
| 2.7 | 🔴 | Observed net displacement after 2–5 days, to check our chaining. | **done ourselves**: not available from Nina, but computable from the roost coordinates `x_1, y_1`. Result in `kernels/audit.md` §2 — our chain is too narrow on day 1 and spreads about twice as fast as reality |

## 3. The multi-day chain

| # | | Question | How it was settled |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 3.2 | 🟠 | **Is habitat counted twice?** The fitted distances already come from birds moving through real landscapes; we then multiply by a suitability map every day. | **answered, closed**: Nina endorses it — the distance gives the circle, suitability narrows the direction |
| 3.7 | 🟢 | How many days — 5, or until every species' infectious period is over? | *answered by the data 2026-12-22*: the two coincide. Each species runs until its own window `L … L+D` closes (`use_epi`), and in the delivered parameters the longest is 4.42 days, so no species runs past day 5 — which is also what `details_table.txt` says. `n_days_max` is 6, one day above the data, as a guard rail |
| 3.9 | 🟢 | On day 1 about a quarter of the probability lands on cells with no suitability value (sea, outside the map) and is redistributed; by day 5 it is 5–7 %. That is mostly the coastal start cells of 1.2. Does it change once Copernicus gives proper marsh start cells? | **closed 2026-12-23, by the answers to 1.2 and 3.4, not by a new decision**: the question had two halves and both are settled elsewhere. The Copernicus half is void — the CLMS route was parked on 2026-12-20 and `wet_source = "proba"` already puts the start cells inland in the marismas, so there is no pending change of start cells to wait for. What to *do* about the redistributed mass is answered 3.4: redistribute, and record the cost. The number itself is not lost: 07 writes `share_without_suitability` and `share_unreachable` per day on every run, and `limitations.md` carries the sentence. Reopen it only if a run shows the share rising rather than falling with the day |
| 3.3 | 🟢 | Is habitat suitability the right daily weight at all? It says where a species occurs, not where it lands after a flight. | **answered 2026-12-23**: yes — *"we assume HSM does represent a likeliness of where an individual will be or go"*. So the suitability map is the daily weight, as the code already applies it: once a day, on the roost step, as a choice among the cells the kernel can reach. With 6.3 (it is a probability) this fixes what the weighting means |
| 3.4 | 🟢 | Probability that lands on sea or outside the map is currently redistributed onto suitable cells by the renormalisation. Should it instead be treated as lost (birds that leave the system)? | **decided 2026-12-23**: redistribute, as the code does. The cost is recorded rather than hidden: for the absolute surface of 09 it invents birds (4.10), and the share redistributed is written per day by 07 (`share_unreachable`, `share_without_suitability`). Mass beyond the kernel window is renormalised inward in the same way (2.2) |
| 3.10 | 🟢 | **Should return-to-roost be modelled at all?** The chain carries the measured roost fidelity explicitly; the alternative is to ignore it and let the position move freely each day, which spreads about twice as fast. | **decided 2026-12-23**: yes, the roost is modelled. `use_roost_fidelity` stays ON and the two-level chain (roost kernel `(1-stay)·K + stay·δ`, then the day's excursion from it) is the model, not an option. Accepted with it: the surfaces stay anchored near the wetland, and the wider precautionary answer is deliberately not taken. The fidelity share is measured per species by 04 and checked out of sample by check_6 |

## 4. Combining the community

| # | | Question | How it was settled |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 4.4 | 🟢 | `AUC_above_PFU6` is > 0 for only 146 of 932 species, and 0 for mallard, black stork, house sparrow and blackbird — the sparrow is a known competent host. What does the column mean? | **closed 2026-12-22, by the data provider in writing**: the `details_table.txt` of the delivery adds, under "clarification", that the probability of exceeding the viraemia threshold *P* "substitutes AUC above 6 PFU/ml.....this was one of your questions.....now is a continuum and you will be able to play with more species." So the column was never explained; it was replaced. Measured: the old column is > 0 for 11 of the 99 July Doñana species, while *P* is > 0 for all 99 (0.23–0.65 over the 150 covered kernel species) — which is the "continuum" and the "more species". Host competence now comes from the estimated WNV infection parameters as *P · I* (probability of exceeding 6 log₁₀ PFU/mL × mean viraemia above it), which covers 150 of the 191 kernel species and all 99 of the July Doñana run. The `apc` weighting that existed to show the problem was removed with it. What the column meant was never explained |
| 4.5 | 🟢 | Does the announced species list (competence, incubation time, days of infection) replace `AUC_above_PFU6`, and does it cover the same species? | **answered 2026-12-22, yes**: `WNV_uncalibrated_T6_dispersal_parameters.xlsx`, 1597 species, with a `details_table.txt` prescribing *W(s,d) = P(s)·I(s)·f(s,d)*. It replaces `AUC_above_PFU6` outright — stated by the data provider in the "clarification" at the foot of `details_table.txt`, where *P* "substitutes AUC above 6 PFU/ml" — (user: no mixing of the old assumption into it) and covers more species than it: 150 of the 191 with a kernel, after 8 genus synonyms, against 146 of 932 with a non-zero `AUC_above_PFU6`. The curves are imputed and uncalibrated |
| 4.10 | 🟢 | **What should step 2 write — a normalised community probability, or absolute expected infectious birds?** Before this, 09 wrote only `com = Σ_s w_s·W_s / Σ_s w_s`, which sums to 1 and therefore erases magnitude, comparability across days, sites and months, and any effect of the infectious window beyond changing the species mix. | **decided with the user 2026-12-21, as recommended**: 09 writes BOTH - `community_abs_{tag}_…` is `C_n(cell) = Σ_s A_s·p_s·c_s·I_s(n)·W_s,n(cell)` (the wording of the day; since 2026-12-22 the competence `c_s` and the infectious term `I_s(n)` are one factor, the epidemiological weight `W_s(n) = P_s·I_s·f_s(n)`), additive, summable over a city polygon, comparable across days and sites, all-zero (correct) on a day when everybody is still latent; `community_{tag}_…` is `C_n / sum(C_n)` and is what 10-12 read. Units are those of the weights: the eBird index, so an INDEX of infectious birds per cell, not a count (4.2). A species missing from the weights table is still an error, and 08 writes a row with `status` for every species. Still open from the original demand: mass that lands on the sea is renormalised inward (3.4), which for a count of birds invents birds |
| 4.7 | 🟢 | Does day 1 count from infection or from detection of the outbreak? A bird infected before detection has fewer infectious days left. | **confirmed 2026-12-23**: the assumption is correct — every bird is infected on day 0 at the wetland, and day 1 is the first day after infection. The latent period of 01 then decides when it can transmit, and it flies throughout |
| 4.8 | 🟢 | Should birds that die of the infection, or stop moving while viraemic, be removed? | **out of scope 2026-12-23**: not modelled. Every infected bird keeps moving for its whole infectious window. A limitation to state, not a gap to fill |

## 5. From bird surfaces to risk

| # | | Question | How it was settled |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 5.4 | 🟢 | Urban areas: is the authoritative definition GHSL degree of urbanisation (GHS-SMOD, the EU DEGURBA standard, population-based) or our Esri built-area patches? | **decided 2026-12-20**: GHS-SMOD, `urban_source <- "ghsl"` — urban = 30, suburban = 21–23, rural = 12–13. 02 has run against the live JRC server (R2023A, epoch 2020). The Esri built-patch stand-in stays in the code for comparison only. Reasoning in `archive/urban_arrival_proposal.md`, entry in `decision_log.md` |
| 5.1 | 🟢 | A bird only passes the virus on where there are competent mosquitoes. Should the destination be weighted by vector suitability or temperature? Without it this is a bird map, not a risk map. | **out of scope 2026-12-23**: no vector or temperature weighting. The deliverable is therefore explicitly a **bird map** — where the virus could be carried — and not a risk map, and every figure and the report must say so |

## 6. Data, grids and scale

| # | | Question | How it was settled |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 6.3 | 🟢 | Suitability is stored 0–1000. Is it a probability, or a relative index that should not be multiplied with probabilities? | **answered 2026-12-23**: it is a probability. The code's ÷1000 and its use as a weight are therefore right, and multiplying it with the kernel's probability mass is legitimate (3.3 is the other half of this) |
| 6.5 | 🟢 | EU-wide, hundreds of species, many outbreak sites: run on the HPC? One species-day is seconds, but it multiplies. | **decided 2026-12-23**: no Europe-wide run for this deliverable — *"we are just going to show 3 or 4 very specific sites"*. So no HPC scripts are written, and the four-site chain (`run_site.sh`) is the whole production route. A Europe-wide run stays possible in the code (`active_site <- NULL`) but is not planned |
