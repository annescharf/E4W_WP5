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
| 1.2 | 🟢 | Esri "flooded vegetation" misses the seasonal marshes of Doñana, so the wet cells end up on the coast and in the estuary — the wrong place to start. | **decided 2026-12-20**: `wet_source = "proba"` (CGLS 100 m epoch 2019, 1 km, Zenodo 11164943). Measured: Esri vs PROBA overlap only Jaccard 0.30; PROBA puts 138 cells inland in the marismas, 174 of its cells are seasonal-only. Trade-off accepted: a single 2019 epoch instead of an annual series (see `validation.md` §2). CLMS route parked |
| 1.4 | 🟠 | Which land-cover year defines the wet parts — the outbreak year or a fixed reference? | *settled by 1.2, but not by choice*: PROBA is a single epoch, so the wet parts are fixed at **2019** and no longer follow the outbreak year. The Esri rules (`wet_esri_rule`: single / mean / persistence over 2017–2023) stay in the code if a year-matched wetland is ever needed. Note `yr` is still not part of `run_hash` |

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

## 4. Combining the community

| # | | Question | How it was settled |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 4.4 | 🟢 | `AUC_above_PFU6` is > 0 for only 146 of 932 species, and 0 for mallard, black stork, house sparrow and blackbird — the sparrow is a known competent host. What does the column mean? | **closed 2026-12-22, by the data provider in writing**: the `details_table.txt` of the delivery adds, under "clarification", that the probability of exceeding the viraemia threshold *P* "substitutes AUC above 6 PFU/ml.....this was one of your questions.....now is a continuum and you will be able to play with more species." So the column was never explained; it was replaced. Measured: the old column is > 0 for 11 of the 99 July Doñana species, while *P* is > 0 for all 99 (0.23–0.65 over the 150 covered kernel species) — which is the "continuum" and the "more species". Host competence now comes from the estimated WNV infection parameters as *P · I* (probability of exceeding 6 log₁₀ PFU/mL × mean viraemia above it), which covers 150 of the 191 kernel species and all 99 of the July Doñana run. The `apc` weighting that existed to show the problem was removed with it. What the column meant was never explained |
| 4.5 | 🟢 | Does the announced species list (competence, incubation time, days of infection) replace `AUC_above_PFU6`, and does it cover the same species? | **answered 2026-12-22, yes**: `WNV_uncalibrated_T6_dispersal_parameters.xlsx`, 1597 species, with a `details_table.txt` prescribing *W(s,d) = P(s)·I(s)·f(s,d)*. It replaces `AUC_above_PFU6` outright — stated by the data provider in the "clarification" at the foot of `details_table.txt`, where *P* "substitutes AUC above 6 PFU/ml" — (user: no mixing of the old assumption into it) and covers more species than it: 150 of the 191 with a kernel, after 8 genus synonyms, against 146 of 932 with a non-zero `AUC_above_PFU6`. The curves are imputed and uncalibrated |
| 4.10 | 🟢 | **What should step 2 write — a normalised community probability, or absolute expected infectious birds?** Before this, 09 wrote only `com = Σ_s w_s·W_s / Σ_s w_s`, which sums to 1 and therefore erases magnitude, comparability across days, sites and months, and any effect of the infectious window beyond changing the species mix. | **decided with the user 2026-12-21, as recommended**: 09 writes BOTH - `community_abs_{tag}_…` is `C_n(cell) = Σ_s A_s·p_s·c_s·I_s(n)·W_s,n(cell)` (the wording of the day; since 2026-12-22 the competence `c_s` and the infectious term `I_s(n)` are one factor, the epidemiological weight `W_s(n) = P_s·I_s·f_s(n)`), additive, summable over a city polygon, comparable across days and sites, all-zero (correct) on a day when everybody is still latent; `community_{tag}_…` is `C_n / sum(C_n)` and is what 10-12 read. Units are those of the weights: the eBird index, so an INDEX of infectious birds per cell, not a count (4.2). A species missing from the weights table is still an error, and 08 writes a row with `status` for every species. Still open from the original demand: mass that lands on the sea is renormalised inward (3.4), which for a count of birds invents birds |

## 5. From bird surfaces to risk

| # | | Question | How it was settled |
|:--|:-:|:----------------------------------------------|:----------------------------------------------|
| 5.4 | 🟢 | Urban areas: is the authoritative definition GHSL degree of urbanisation (GHS-SMOD, the EU DEGURBA standard, population-based) or our Esri built-area patches? | **decided 2026-12-20**: GHS-SMOD, `urban_source <- "ghsl"` — urban = 30, suburban = 21–23, rural = 12–13. 02 has run against the live JRC server (R2023A, epoch 2020). The Esri built-patch stand-in stays in the code for comparison only. Reasoning in `archive/urban_arrival_proposal.md`, entry in `decision_log.md` |
