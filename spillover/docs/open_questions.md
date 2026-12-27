# Spillover model: open questions

Rebuilt 2026-12-23, when the model was started again from a clean slate for the
single-pixel aim. **Numbers are carried over from the first build** so that
nothing loses its identity: the full text of every row below, with all its
measurements, is in
[`../archive/docs/open_questions.md`](../archive/docs/open_questions.md), and
the settled ones are in
[`../archive/docs/answered_questions.md`](../archive/docs/answered_questions.md).
This file holds only what is **still open under the new aim**, in short form,
plus the rows the new aim creates.

A question is closed by changing its status and saying who answered it, never by
deleting the row. Where the code does something provisional, the row says what.

**Priority:** 🔴 blocks the model · 🟠 changes the results · ⚪ good to know.
**✅ means answered**: the row stays, with who answered it and when.

Companion documents: [`rebuild_plan.md`](rebuild_plan.md) (what the new chain is
meant to be), `../../collaboration/decision_log.md` (every decision, newest
first), [`kernels/`](kernels/) (the correspondence with the kernel developer).

---

## 0. Closed *by* the new aim

These were open on the morning of 2026-12-23 and the new aim settles them. They
are listed so nobody reopens them from the archive.

| # | Was | Settled by the aim as |
|:--|:--|:--|
| 1.3 | start weight per cell: wet area, equal, or abundance? | **moot** — one pixel, weight 1 |
| 1.5 | must the model accept non-Ramsar wetlands, or any coordinates? | **yes, any coordinates**: the start is a typed pixel at each of 3–4 places. The Ramsar machinery leaves the pipeline |
| 4.11 | only species with all four data sets, or everything with a kernel and a map? | **all four**, as `CLAUDE.md` now states. Was decided 2026-12-23 and never implemented; it is now the premise |
| 7.7 | what makes a cell a start cell (10 % wet, 50 % Ramsar cover, land only) | **moot** — the pixel is chosen, not derived |
| 7.4 | abundance as the mean or the sum over the start cells | **moot as posed** — one pixel has no aggregate. It returns in a new form as 7.4b below |

## 1. The detection pixel

| # | | Question | Status / what the code does meanwhile |
|:--|:-:|:--|:--|
| 1.6 | ✅ | **Does the wet-cell layer survive in any form?** The pixel is "one pixel of a wetland", but its coordinates are supplied directly. | **answered by Anne Scharf, 2026-12-25: it survives as a filter and nothing else.** `05_start_pixels.R` keeps only candidate cells with PROBA seasonal + permanent water ≥ `wet_min_share_pct`; the layer never enters a surface. `--wet=0` turns the test off. The threshold itself is 7.7b below |
| 1.7 | ✅ | **Which 3–4 places, and at which coordinates and dates?** | **answered 2026-12-25**, by the three polygons of `data/sample_areas.gpkg` and by `03`: Haringvliet 4.095833, 51.804167 · Valle Averto 12.137500, 45.270833 · Doñana −6.220833, 36.904167, all in the week of **2023-08-30**, chosen as the one week maximising the species with all four data sets over the three sites. The pixel each site gets is the best in that week. See the decision log |

## 2. Dispersal kernels

Unchanged by the new aim — these are properties of the delivered kernels.

| # | | Question | Status |
|:--|:-:|:--|:--|
| 2.2 | 🟠 | Where to cut the heavy tail? | **ready to decide**, nothing is waiting: the code cuts at the empirical 99.9 % of observed steps (`tail_rule = "quantile_obs"`). Truncated mass is renormalised **inward**, turning rare long jumps into extra probability near home |
| 2.8 | 🟠 | Are a few individuals dominating a fit? | answered, nothing done: the top black stork holds 16 % of steps, the top 5 hold 51 %. No per-species reliability flag at run time |
| 2.9 | 🟠 | Are the tracked populations transferable? | proposed for closing as a limitation: no Iberian mallard tracking exists |
| 2.11 | 🟠 | Does a lower GPS fix rate shorten the measured daily maximum? | proposed for closing as a limitation, or asked of the kernel developer |
| 2.10 | ⚪ | Which kernel when ΔLOOIC is small; medians or draws? | `kernel_pick = "best"`, posterior medians |

## 3. The chain

| # | | Question | Status / what the code does meanwhile |
|:--|:-:|:--|:--|
| 3.15 | ✅ | **Is the day-n surface "where the virus is on day n" or "where it has arrived by day n"?** The aim says *probability of virus arriving*, which reads as cumulative; the archived model propagates a per-day surface and every figure and caveat is written for it. A cumulative layer is `1 − ∏(1 − P_d)` and costs one raster per day. It also decides whether P(urban) is monotone, and therefore how "the virus reached a town" is phrased. | **answered by Anne Scharf, 2026-12-24: "where the virus IS on day n".** Each day stands on its own, nothing is accumulated, and the surface is renormalised each day (twice: once after the convolution, once after the `min_p` trim). The cumulative layer is **not** built and P(urban) is **not** monotone. Unblocks `06`, `08`, `09`, `11`. See the decision log. **Reopened in part 2026-12-25**: `06_species_spread.R` writes a cumulative layer *as an extra* beside the per-day surfaces, which this row said not to build. Nothing reads it and no statistic comes from it — Anne Scharf decides whether it stays |
| 3.16 | 🟠 | **The cumulative layer treats the days as independent.** `1 − ∏(1 − p_d)` is the chance a cell was reached on any day only if the days are independent draws; they are not — one bird, one trajectory — so it is an **upper bound**, tight while the per-day values are small. For the viraemic variant the sum `Σ p_d·W(s,d)` is not a probability at all but expected infectious bird-days. | *open, new 2026-12-25*. It only matters if 3.15 is reopened and the layer is kept. The script's header and `run_settings.csv` carry the caveat |
| 3.8 | 🔴 | **The bird starts at the exact centre of the start pixel**, not at a random point in it, which overstates how much probability stays put on day 1 (mallard 0.27 against 0.21, ~25 % too high; 0.894 for *Tetrax tetrax*, 0.983 for *Columba livia*). | **reopened and promoted 2026-12-23, deferred.** It was 🟠 and acceptable when the bias was spread over 209 wet cells; with a single pixel the whole result grows out of that one cell. Options: sub-sample the start uniformly within the pixel (the machinery exists in `kernel_matrix()`), state it as a known bias, or measure both first |
| 3.11 | 🔴 | **eBird and the suitability maps disagree about which species are present.** A species can have a real abundance at the site and a range-masked suitability map with no valid cells there. | *open*, and sharper at one pixel than over a wetland. Narrowed but not answered by the four-way filter — see 4.12 |
| 3.1 | 🟠 | Directional persistence: directions are drawn uniformly, so the envelope is circular. | measurable here without new data: `3_active_moves_cleaned.csv` carries the roost coordinates, so turning angles can be computed for all 191 species. One script |
| 3.12 | 🟠 | q90 cannot resolve species whose probability never leaves the start cell. | needs redoing on a current run; with a one-pixel start it will affect more species, not fewer |
| 3.13 | 🟠 | Does the chain stop at the last infectious day, or run to the last day anything is propagated? | *assumed*: the maximum over species, trailing empty days written as zero surfaces. No species is infectious on day 1 (shortest latent period 1.57 d) and none past day 5 |
| 3.14 | 🔴 | **Were nocturnal species inverted, and should they be?** For a nocturnal bird the delivered day cycle takes the wrong anchor, so `sl_max` is an offset between two places rather than an excursion radius. | **decided 2026-12-23: they should be inverted. Not possible in our code** — the anchor is computed upstream, in the delivered table, and no per-species diurnality source exists in `spillover/`. The code does nothing special for them |
| 3.5 | ⚪ | Should birds be able to return to the detection pixel (site fidelity)? | *open*: only implicit, through suitability |
| 3.6 | ⚪ | Suitability of the outbreak month, or of the month each day falls in? | all but moot: a run is 4–5 days. Check it when the other places' dates are set |

## 4. The community

| # | | Question | Status / what the code does meanwhile |
|:--|:-:|:--|:--|
| 4.12 | ✅ | **Is the four-way filter tested globally or at the detection pixel?** "Has abundance" and "has habitat" can mean the species has the data anywhere, or has a finite suitability and a non-zero abundance index **at that pixel**. The premise — the birds *of that pixel's community* get infected — argues for the pixel; comparability across the 3–4 places argues for the global test, which keeps one species set everywhere. | **answered by Anne Scharf, 2026-12-25: AT THE PIXEL.** `05_start_pixels.R` requires a suitability *value* > 0 and an abundance index > 0 at that cell in that week, not a file that exists somewhere. The price is paid knowingly: the species set differs between the three places (59 distinct species, only 23 at all three), so cross-site comparison is of **places**, not of one fixed community |
| 4.1 | 🔴 | Which species count as "present": suitability above a threshold, a presence table, or abundance > 0? | *open*, and 4.12 is now the live form of it: the filter decides which species have *data*, this decides which are *there* |
| 4.2 | 🔴 | Is the weekly eBird index comparable **between** species, or only within one? | *open, and load-bearing*: the single weighting reads it as if comparable. At Doñana three species held 58 % of the weight. With one weighting there is no longer a step-1 comparison to fall back on, so this matters more than it did |
| 4.3 | 🟠 | Global or regional WNV prevalence, and which region code is Spain? | *assumed*: `prevalence_source = "global"`. The regional route is implemented and its default code was never verified |
| 4.6 | 🟠 | Are the latent period and infectious duration single numbers or ranges? | the delivered table gives conditional means only, so no best/worst case is possible without asking for quantiles again |
| 4.9 | ⚪ | Is the envelope map (highest single-species probability per cell) useful or confusing? | *assumed*: produced alongside the main surface. More useful under the new aim, which contrasts species before combining them |
| 7.4b | 🟠 | **Abundance is a 3 km eBird cell read at a 1 km pixel.** The old mean-vs-sum question dissolved with the wetland, but the scale mismatch did not — it sharpened: A_s is now one eBird cell's index, not a wetland aggregate. | *open*, new form of 7.4. Alternative: average over an n-km neighbourhood of the pixel |

## 5. From bird surfaces to risk

| # | | Question | Status |
|:--|:-:|:--|:--|
| 5.6 | 🔴 | Does the daily habitat weighting suppress urban arrival by construction? Wetland birds score low in cities, and the bridge species are the ones that matter. | **measured 2026-12-27, first run of 08 and 09: it depends on the species, and the answer is not one-way.** Share of a day's surface on urban cells, habitat over kernel alone: *Ciconia nigra* 0.24 (Doñana) and 0.29 (Valle Averto) — three quarters of its urban share gone — but *Sturnus vulgaris* 1.55 (Doñana) and *Larus fuscus* 1.29 (Haringvliet), where habitat **raises** it; the two communities land at 0.92 (Doñana) and 1.51 (Haringvliet). Stays open: one week, one suitability set, six species, and it says nothing about the bridge species that have no kernel at all. Since 2026-12-27 08 and 09 measure the fullest chain only, so the ratio above is NOT recomputed on a normal run: reproducing it means `--variant=kernel` and `--variant=kernel_hsm` runs read side by side |
| 5.5 | 🟠 | Which probability level counts as "reached" (0.1 %, 1 %, 5 %)? | the code reports all three; the text must name one. **Narrowed 2026-12-24** by 3.15: the surface stays per-day, so "reached" keeps its per-day meaning — on day n, not by day n. Which of the three levels is still open |
| 5.3 | 🟠 | What exactly is the deliverable? | narrowed by the new aim to worked examples at 3–4 places, but which figures become the deliverable is still a choice |
| 5.2 | 🟠 | Weight the output by human population, or by horses and poultry? | half computed already: `exposure = Σ P(cell) × people(cell)` is in the tables and in no figure. No livestock layer exists |

## 6. Data and computing

| # | | Question | Status |
|:--|:-:|:--|:--|
| 6.1 | ✅ | **One taxonomy across kernels, maps, abundance and viraemia.** They do not match: the kernel folders follow the older checklist, the other three the newer one. Four species — *Larus ridibundus*, *L. melanocephalus*, *L. genei*, *L. audouinii* — were dropped from every run by their spelling alone. | **answered 2026-12-26**: `02_species_names.R` resolves all 2032 names the four deliveries use against the eBird 2024 taxonomy and writes `species_names.csv`, one row per species keyed by the eBird species code; every script reads it through `name_as()` and none keeps a synonym list. 42 rows rest on something other than an exact match and are listed for checking in `species_names_review.csv`. What is left of the question: the 13 curated entries are assistant judgements, and the maps ship seven species under two names each (recorded in `hsm/docs/improvements_next_run.md`). Superseded text: **largely settled 2026-12-25, as a side effect of building `03`**: the eight-entry synonym list lives in `03_epi_parameters.R` and nowhere else, and `03` applies it to all four sources, trying the kernel spelling first and the synonym second, recording which matched (`hsm_name`, `abund_name`, `epi_name`). Three of the 59 species at the chosen pixels need it, and *Ixobrychus minutus* needs **different** spellings for its map and its abundance layer. What is still open: the list is ours and hand-made, and nothing checks it against a published checklist |
| 6.4 | 🟠 | Lat/lon or equal-area grid? Cells shrink northwards and one kernel matrix is built per run at the start latitude. | per-place this is fine, since each run builds its own matrix at its own pixel; comparing areas **between** the 3–4 places still needs an answer |
| 6.2 | ⚪ | Which habitat map set? | `hsm_set = "2025"`, the only set on disk. Since 2026-12-26 it is a settable option (`--hsm-set=`) and no longer follows any outbreak year — it is a set name, not a year of observation |
| 6.5 | 🟠 | **Three vintages, none of them the detection year.** Water is PROBA 2019, abundance is the eBird 2023 epoch, suitability is set "2025", and the modelled date is 2023-08-30 — matched to the abundance only because the week is matched on month and day, with the year ignored. | *open, new 2026-12-26*. The code no longer hides it: `abundance_year` and `hsm_set` are settings, the date is `--date=`, and all three are written into `run_settings.csv` and every row of `spread_stats.csv`. What is open is whether a result may be called "a 2023 run" at all |

## 7. Assumptions nobody was asked about

Carried over from the first build; each is an assistant default that changes a
number. Full text and measurements in the archive.

| # | | Assumption | Status under the new aim |
|:--|:-:|:--|:--|
| 7.1 | 🟠 | **The roost moves like a daytime excursion** — a relocating roost is drawn from the fitted excursion kernel, because that is what was fitted. The real roost-to-roost displacement is measured by `04` and not used. | unchanged, and still "the weakest joint in the model". A one-pixel start arguably makes the validation against observed displacement *cleaner*, since the model and the benchmark now share an anchor |
| 7.2 | 🟠 | One global `stay_km = 0.5` decides what "kept its roost" means for all 191 species. | the value is calibrated (swept 2026-12-22), the rule is not: a bird alternating between two roosts 2 km apart scores 0 |
| 7.3 | 🟠 | Suitability weights the **roost** step only, normalised inside each origin's reach. | unchanged. `"reach"` has never been run as a result setting |
| 7.5 | 🟠 | Prevalence and the probability of viraemia are multiplied into the same weight, from different sampling frames. | unchanged, and with one weighting there is no second product to compare it against |
| 7.6 | 🟠 | A species with no infection parameters is flown one day and contributes nothing. | becomes dead code under a hard four-way filter — keep it as a guard that stops rather than a policy |
| 7.8 | ⚪ | The urban classes do not cover the map (classes 11 and 10 are in none), and the three "reached" levels are ours. | unchanged |
| 7.7b | 🟠 | **What makes a cell eligible to be the start pixel**: ≥ 10 % PROBA water (`wet_min_share_pct`) and the cell **centre** inside the sample-area polygon. 7.7 was closed as moot by the one-pixel aim; the aim brought it back in a smaller form, because the pixel is now chosen from the candidates this rule leaves. | *open, revived 2026-12-25*. It bites: 46 of 186 cells pass at Valle Averto, 46 of 579 at Haringvliet, 208 of 844 at Doñana. `--wet=` changes it; with `--wet=0` the winners are still wet cells, because ties break on the water share |
| 7.9 | ⚪ | Numerical floors: cells below 1e-12 dropped and the surface renormalised each day, FFT floored at 1e-14. | unchanged, and the cumulative effect over a chain has still never been measured. It pushes the same way as the tail truncation — inward |
