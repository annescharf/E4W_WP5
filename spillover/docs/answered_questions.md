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

---

## 1. The outbreak wetland and the starting points

| # | | Question | How it was settled |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 1.2 | 🟢 | Esri "flooded vegetation" misses the seasonal marshes of Doñana, so the wet cells end up on the coast and in the estuary — the wrong place to start. | **decided 2026-12-20**: `wet_source = "proba"` (CGLS 100 m epoch 2019, 1 km, Zenodo 11164943). Measured: Esri vs PROBA overlap only Jaccard 0.30; PROBA puts 138 cells inland in the marismas, 174 of its cells are seasonal-only. Trade-off accepted: a single 2019 epoch instead of an annual series (see `pipeline_steps.md`). CLMS route parked |
| 1.4 | 🟠 | Which land-cover year defines the wet parts — the outbreak year or a fixed reference? | *settled by 1.2, but not by choice*: PROBA is a single epoch, so the wet parts are fixed at **2019** and no longer follow the outbreak year. The Esri rules (`wet_esri_rule`: single / mean / persistence over 2017–2023) stay in the code if a year-matched wetland is ever needed. Note `yr` is still not part of `run_hash` |

## 2. Dispersal kernels

| # | | Question | How it was settled |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 2.1 | 🔴 | Is `sl_` the net displacement from one day to the next, or the farthest point reached within the day? | **answered**: the farthest point from the night roost, *"shouldn't be used as it is"*. So 09/10 give a reachability envelope, not a location — to be renamed everywhere |
| 2.3 | 🟠 | The surfaces have no "stayed put" mass and drift out too fast. | **done**: 09 now chains the ROOST with a measured fidelity mass (mallard keeps its roost 79 % of days, stork 36 %) and applies the excursion kernel on top of it each day. The 50 m cut is deliberate and sub-cell, so harmless |
| 2.4 | 🟠 | Maximum daily distance or median? | **answered**: both are excursion distances from the roost (max and median of the day's positions), neither is displacement. Still using the maximum |
| 2.5 | 🟠 | Seasonal kernels? Outbreaks are late-summer; distances differ by season. | **answered**: not planned. One kernel for the year; only the suitability map varies by month. Report as a limitation |
| 2.6 | 🔴 | Species without tracking data: which surrogate kernel, and will the source be flagged? | **decided**: no surrogates. Only species with a kernel fitted from real tracking data are modelled; the rest drop out of the community. 09 and 10 drop them with a warning. A stated limitation of the deliverable |
| 2.7 | 🔴 | Observed net displacement after 2–5 days, to check our chaining. | **done ourselves**: not available from Nina, but computable from the roost coordinates `x_1, y_1`. Result in `kernels/audit.md` §2 — our chain is too narrow on day 1 and spreads about twice as fast as reality |

## 3. The multi-day chain

| # | | Question | How it was settled |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 3.2 | 🟠 | **Is habitat counted twice?** The fitted distances already come from birds moving through real landscapes; we then multiply by a suitability map every day. | **answered, closed**: Nina endorses it — the distance gives the circle, suitability narrows the direction |

## 4. Combining the community

| # | | Question | How it was settled |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 4.10 | 🟢 | **What should step 2 write — a normalised community probability, or absolute expected infectious birds?** Before this, 09 wrote only `com = Σ_s w_s·W_s / Σ_s w_s`, which sums to 1 and therefore erases magnitude, comparability across days, sites and months, and any effect of the infectious window beyond changing the species mix. | **decided with the user 2026-12-21, as recommended**: 09 writes BOTH - `community_abs_{tag}_…` is `C_n(cell) = Σ_s A_s·p_s·c_s·I_s(n)·W_s,n(cell)`, additive, summable over a city polygon, comparable across days and sites, all-zero (correct) on a day when everybody is still incubating; `community_{tag}_…` is `C_n / sum(C_n)` and is what 10-12 read. Units are those of the weights: the eBird index, so an INDEX of infectious birds per cell, not a count (4.2). A species missing from the weights table is still an error, and 08 writes a row with `status` for every species. Still open from the original demand: mass that lands on the sea is renormalised inward (3.4), which for a count of birds invents birds |

## 5. From bird surfaces to risk

| # | | Question | How it was settled |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 5.4 | 🟢 | Urban areas: is the authoritative definition GHSL degree of urbanisation (GHS-SMOD, the EU DEGURBA standard, population-based) or our Esri built-area patches? | **decided 2026-12-20**: GHS-SMOD, `urban_source <- "ghsl"` — urban = 30, suburban = 21–23, rural = 12–13. 02 has run against the live JRC server (R2023A, epoch 2020). The Esri built-patch stand-in stays in the code for comparison only. Reasoning in `archive/urban_arrival_proposal.md`, entry in `decision_log.md` |
