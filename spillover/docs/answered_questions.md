# Spillover model: answered questions

**The questions that are settled.** They were moved here from
[`open_questions.md`](open_questions.md) on 2026-12-28, when 36 of the 53 rows
in that file carried ✅ and the open ones had become hard to find among them.

**Nothing was deleted. Twelve rows WERE shortened, and their full pre-move text
is in the appendix at the end of this file** (corrected 2026-12-28, the same
day, after an external review measured it: this header claimed otherwise, and
the claim was wrong by between 57 and 944 characters a row). Every row below
keeps its number for ever: a reused number carries a letter
(7.4b, 7.7b) so that nothing takes a dead question's identity. A question is
closed by changing its status and saying who answered it — never by deleting the
row, and never by moving it out of the record.

**Measurements in the rows below predate the 2023 suitability set** (delivered
2026-12-28; see 6.2, 6.6 and 6.8). They were taken on the 2025 maps and are
left exactly as they were written: a row is the record of what was known when
the question was answered, not a live reading. The answers themselves do not
change — only the numbers inside them would move on a rerun.

**How the two files relate.** `open_questions.md` holds what is still open;
this file holds what is not. If a number is quoted anywhere in the code, the
scripts' READMEs or the decision log and you cannot find it in one file, it is
in the other. The answers themselves are recorded one per decision, with who
decided and when, in
[`../../collaboration/decision_log.md`](../../collaboration/decision_log.md).

**Some answered rows left a residue**, a smaller question that outlived the one
it came from. Those are listed under "Loose ends" at the end of
`open_questions.md` and point back here; the row itself stays answered.

**Not to be confused with the first build's file.** The model was restarted from
a clean slate on 2026-12-23. The questions settled *before* that are in
[`../archive/docs/answered_questions.md`](../archive/docs/answered_questions.md),
and the first build's open list in
[`../archive/docs/open_questions.md`](../archive/docs/open_questions.md). This
file is the rebuild's.

**Priority marks are kept as they were** when the row was answered: 🔴 blocked
the model · 🟠 changed the results · ⚪ good to know. **✅ means answered.**

---

## 0. Closed *by* the new aim

These were open on the morning of 2026-12-23 and the new aim settled them
without anyone having to decide. They are listed so nobody reopens them from the
archive. They have no status column: the aim is the answer.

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
| 1.6 | ✅ | **Does the wet-cell layer survive in any form?** The pixel is "one pixel of a wetland", but its coordinates are supplied directly. | **answered by Anne Scharf, 2026-12-25: it survives as a filter and nothing else.** `05_start_pixels.R` keeps only candidate cells with PROBA seasonal + permanent water ≥ `wet_min_share_pct`; the layer never enters a surface. `--wet=0` turns the test off. The threshold itself was 7.7b, closed 2026-12-28 |
| 1.7 | ✅ | **Which 3–4 places, and at which coordinates and dates?** | **answered 2026-12-25**, by the three polygons of `data/sample_areas.gpkg` and by `05`: Haringvliet 4.095833, 51.804167 · Valle Averto 12.137500, 45.270833 · Doñana −6.220833, 36.904167, all in the week of **2023-08-30**, chosen as the one week maximising the species with all four data sets over the three sites. **The provenance half, reopened 2026-12-28, is now closed the same day: Anne Scharf drew the three polygons by hand in QGIS.** The tie-break half moved to 7.17 and is also answered |

## 3. The chain

| # | | Question | Status / what the code does meanwhile |
|:--|:-:|:--|:--|
| 3.15 | ✅ | **Is the day-n surface "where the virus is on day n" or "where it has arrived by day n"?** | **answered by Anne Scharf, 2026-12-24: "where the virus IS on day n".** Each day stands on its own, nothing is accumulated, and the surface is renormalised each day. **Re-posed and answered the same way on 2026-12-28** (the comparison is in `../results/checks/option1_vs_option2/`), and **confirmed not to be reopened** — see 3.16. 06 still writes cumulative rasters as an extra; from 2026-12-28 they get a figure row for inspection (7.20) |
| 3.16 | ✅ | **The cumulative layer treats the days as independent.** `1 − ∏(1 − p_d)` is the chance a cell was reached on any day only if the days are independent draws; they are not — one bird, one trajectory — so it is an **upper bound**. For the viraemic variant the sum `Σ p_d·W(s,d)` is not a probability at all but expected infectious bird-days. | **answered by Anne Scharf, 2026-12-28: "3.15 will not be reopened."** So this stays a caveat on a layer that is not the model's answer, and it is the reason the cumulative reading was rejected a second time. The script's header and `run_settings.csv` carry it. The bird-days half is why the MAPS leave the intensity out (7.20) |
| 3.8 | ✅ | **The bird starts at the exact centre of the start pixel**, not at a random point in it, which overstates how much probability stays put on day 1 (mallard 0.27 against 0.21, ~25 % too high; 0.894 for *Tetrax tetrax*, 0.983 for *Columba livia*). | **answered by Anne Scharf, 2026-12-28: keep it simple, the bird starts at the exact centre.** Sub-sampling the start uniformly within the pixel (the machinery exists in `kernel_matrix()`) was offered and not taken. It is a known bias and is stated as one; with a single start pixel the whole result grows out of that cell |
| 3.1 | ✅ | Directional persistence: directions are drawn uniformly, so the envelope is circular. | **answered by Anne Scharf, 2026-12-28: no direction, keep it simple** — "the species are recorded in one place and the kernel is applied to another, so the direction does not make much sense". It was measurable here without new data (`3_active_moves_cleaned.csv` carries the roost coordinates, so turning angles are computable for all 191 species) and will not be measured. A circular envelope in late August, when real movement is southward, is a stated limitation |
| 3.13 | ✅ | Does the chain stop at the last infectious day, or run to the last day anything is propagated? | **answered by Anne Scharf, 2026-12-28: the assumption the code made is correct.** The maximum over species, trailing empty days written as zero surfaces. No species is infectious on day 1 (shortest latent period among the 150 species that are flown: **1.72 d**, *Circus aeruginosus*; 1.57 d over the whole 1597-species delivery, which is not the set the chain uses) and none past day 5 (longest window 4.23 d, *Mareca penelope*). See also 7.16 |
| 3.5 | ✅ | Should birds be able to return to the detection pixel (site fidelity)? | **answered by Anne Scharf, 2026-12-28: yes, they should be able to return.** It stays implicit, through suitability; no explicit site-fidelity term pulls them back |
| 3.6 | ✅ | Suitability of the outbreak month, or of the month each day falls in? | **answered by Anne Scharf, 2026-12-28: the outbreak month, keep it simple.** A run is 4–5 days, so the difference is immaterial today. Noted for revisiting if run lengths grow |

## 4. The community

| # | | Question | Status / what the code does meanwhile |
|:--|:-:|:--|:--|
| 4.12 | ✅ | **Is the four-way filter tested globally or at the detection pixel?** | **answered by Anne Scharf, 2026-12-25: AT THE PIXEL.** `05_start_pixels.R` requires a suitability *value* > 0 and an abundance index > 0 at that cell in that week, not a file that exists somewhere. It is **also** a file-existence filter: a species whose map or weekly raster is missing for the chosen month or week is dropped before any value is read. The price is paid knowingly: the species set differs between the three places (60 distinct species, only 23 at all three; 17 at two, 20 at one), so cross-site comparison is of **places**, not of one fixed community |
| 4.1 | ✅ | Which species count as "present": suitability above a threshold, a presence table, or abundance > 0? | **answered by Anne Scharf, 2026-12-28: ideally both, and it does not matter much** — "if the HSM is blank it will get removed anyway, so it does not really matter if there is abundance in there". So the four-way filter of 4.12 is the operative rule and **suitability is the binding one of the two**. 3.11 keeps the residue of this |
| 4.2 | ✅ | Is the weekly eBird index comparable **between** species, or only within one? | **answered 2026-12-28, from the data itself** after Anne Scharf asked whether the provider was needed. They are **eBird Status & Trends weekly relative abundance, 3 km, median**: not normalised per species (mean over occupied cells 0.089 for *Ciconia nigra*, 42.2 for *Phoenicopterus roseus*); the yearly file is the mean of the 52 weekly ones (0.06076 against 0.06019, r = 0.997); `abundance_median_3km` is the literal `ebirdst` download pattern. The manual defines it as "the median expected value for a standard 2 km, 1 hour eBird Traveling Count by an expert eBird observer at the optimal time of day". So it is on a common scale and the single weighting is legitimate. **The caveat that replaces the question:** the scale is *expected count seen*, not density, and it is not corrected for intrinsic detectability — it over-weights conspicuous flocking birds, and Doñana's day-3 dominator at **67.9 %** is *Phoenicopterus roseus*, the most conspicuous bird present. **One thing stays open:** 05 reads two deliveries (Competence first, Prevalence as fallback) and they disagree for species in both (*Acrocephalus scirpaceus*: mean 0.0234 against 0.0130, over 385 shared species). One question for the provider, not blocking |
| 4.3 | ✅ | Global or regional WNV prevalence, and which region code is Spain? | **void since the rebuild, and closed 2026-12-28.** No script reads a prevalence *value* into the weight; `prevalence_source` exists nowhere; the weight is `W = P·I·f` from the viraemia delivery alone. Anne Scharf confirmed on 2026-12-28 that `WNV_uncalibrated_T6_dispersal_parameters.xlsx` **is the table to use** and `All_Species_Merged.xlsx` stays unread. The assistant checked whether the two conflict: **they do.** Of 932 shared species the old table gives **786 a competence of exactly zero** and flags 142 competent, while the new one gives everyone a continuous P (median **0.40** among the old table's non-competent). For our communities the old table would call **24 of 26 species non-competent at Doñana, 18 of 19 at Haringvliet, 23 of 24 at Valle Averto**. They agree at the top but rank weakly (Spearman 0.43). The word "prevalence" survives only as the name of an eBird abundance delivery (`Prevalence Species/`) |
| 4.9 | ✅ | Is the envelope map (highest single-species probability per cell) useful or confusing? | **answered 2026-12-28, by looking at it: USEFUL, as the lower Fréchet bound** — see 7.18, which this row now serves. It was **not** usable for that before: 07 wrote it for the `kernel` and `hsm` chains only, and on the per-species share scale rather than the q scale, so comparing it with a prob surface gave nonsense (`envelope_hsm_day3` sums to 4.125, `kernel_hsm_day3` to 1). 07 now writes `envelope_{variant}_prob_day{d}.tif` per variant, on the same grid and scale as the map. Figure: `../results/checks/envelope_bounds/`. **One line added 2026-12-28, same day:** the envelope is useful and is a genuine Fréchet **lower** bound; it is the *upper* side of the pair that was misnamed (see 7.18) |
| 7.4b | ✅ | **Abundance is a 3 km eBird cell read at a 1 km pixel.** The old mean-vs-sum question dissolved with the wetland, but the scale mismatch did not: A_s is one eBird cell's index, not a wetland aggregate. | **answered by Anne Scharf, 2026-12-28: use the value of the cell that overlaps the pixel.** Averaging over an n-km neighbourhood is noted as a possible future improvement and is not done |

## 5. From bird surfaces to risk

| # | | Question | Status |
|:--|:-:|:--|:--|
| 5.5 | ✅ | Which probability level counts as "reached" (0.1 %, 1 %, 5 %, 10 %)? | **answered by Anne Scharf, 2026-12-28: 0.1 % is the headline, 1 % the stricter line, and 5 % and 10 % stay in the tables.** The runs nearly force it: only 0.1 % is ever crossed at Doñana and Valle Averto; Haringvliet also crosses 1 % every day and 5 % exactly once (day 5, `kernel_hsm`); **10 % is never reached anywhere**, so keeping those two levels is the evidence that they are not reached. The per-day meaning stands (3.15). That the levels are ours at all is 7.8 |
| 5.3 | ✅ | What exactly is the deliverable? | **answered by Anne Scharf, 2026-12-28: handled separately** — "the deliverable is handled separately and figures will be done to fit the text". `../scripts/deliverable/` is where that lives; the pipeline's own figures stay diagnostic |
| 5.2 | ✅ | Weight the output by human population, or by horses and poultry? | **answered by Anne Scharf, 2026-12-28: make the figure.** `exposure = Σ P(cell) × people(cell)` was already in the tables and in no figure; it now gets one. It turns "it reached 300 km²" into "it reached 1.2 million people" and reorders the sites. **The livestock half stays open**: no horse or poultry layer exists, and for WNV those are arguably the exposure that matters |

## 6. Data and computing

| # | | Question | Status |
|:--|:-:|:--|:--|
| 6.1 | ✅ | **One taxonomy across kernels, maps, abundance and viraemia.** Four species — *Larus ridibundus*, *L. melanocephalus*, *L. genei*, *L. audouinii* — were dropped from every run by their spelling alone. | **answered 2026-12-26**: `02_species_names.R` resolves all 2032 names against the eBird 2024 taxonomy and writes `species_names.csv`; every script reads it through `name_as()` and none keeps a synonym list. 42 rows rest on something other than an exact match and are listed in `species_names_review.csv`. What is left: the 13 curated entries are assistant judgements, and the maps ship seven species under two names each (`hsm/docs/improvements_next_run.md`) |
| 6.4 | ✅ | Lat/lon or equal-area grid? Cells shrink northwards and one kernel matrix is built per run at the start latitude. | **answered by Anne Scharf, 2026-12-28: keep the lat/lon grid, and compare sites by area, never by cell count.** A cell is 0.93 km north–south everywhere but 0.74 km east–west at Doñana (36.9 °N) and 0.57 km at Haringvliet (51.8 °N) — areas 0.687 and 0.532 km², a **23 % difference**. Distances and kernels are unaffected (each run builds its matrix at its own latitude) and the town-table areas already use `cellSize()`. What is not comparable between sites is anything counted in cells |
| 6.2 | ✅ | Which habitat map set? | **answered by Anne Scharf, 2026-12-28: the 2023 set, which is being computed now and matches the abundance epoch.** Until it lands, `hsm_set = "2025"` is the only set on disk. It is a settable option (`--hsm-set=`) and follows no outbreak year — it is a set name, not a year of observation. **Landed 2026-12-28**: `spillover/data/hsm_maps/2023/` holds all 4705 maps, same species, months and grid as `2025/`, and `hsm_set <- "2023"` is the default in `00_settings.R` from that day. `2025/` stays on disk and is reachable with `--hsm-set=2025`. Every result computed before that day is a 2025-suitability run |
| 6.6 | ✅ | **Three vintages, none of them the detection year.** Water is PROBA 2019, abundance is the eBird 2023 epoch, suitability is set "2025", and the modelled date is 2023-08-30. | **answered by Anne Scharf, 2026-12-28, together with 6.2: yes, it may be called a 2023 run.** With the 2023 suitability set, suitability, abundance and the date are all 2023. What stays off-year is the **PROBA water layer (2019)**, which only decides which cells are *eligible* to be the start pixel and never enters a surface, and the **GHSL settlement and population layers (epoch 2020)**. Both are stated wherever the claim is made. The code already records all of it: `abundance_year`, `hsm_set` and `--date=` go into `run_settings.csv`, and the date, week and suitability set into every row of `spread_stats.csv`. *Renumbered 6.5 → 6.6 on 2026-12-28, because 6.5 was already used by the archived HPC question.* **The condition was met the same day**: the 2023 set is on disk and is the default, so a run made from 2026-12-28 on may be called a 2023 run — with the PROBA water (2019) and the GHSL layers (epoch 2020) named beside it, as before. A run made before that day may not |
| 6.8 | ✅ | **The output path does not say which suitability set made it.** Since 2026-12-28 there are two sets on disk and `hsm_set` is a setting, but 06 and 07 write to `results/spread/{site}__{tag}/` and `results/community/{site}__{tag}/`, which carry the site and the start pixel only — so a 2023 rerun overwrites the 2025 surfaces in place and the two can never sit side by side. The set is recorded, in `run_settings.csv` and in the `hsm_set` column of the statistics tables, but a `.tif` on its own cannot be traced. | **answered by Anne Scharf, 2026-12-28, the evening it was asked: there is nothing to keep side by side — "I am not interested in 2025 anymore, I just need the results for 2023".** So overwriting the 2025 surfaces is the intended outcome, not a trap, and the path layout stays as it is. The set is still recorded in `run_settings.csv` and in the `hsm_set` column of the statistics tables, which is enough when only one set is ever used. *Opened and closed the same day, by the assistant and by Anne Scharf; it had stood 🟠 with "the code does nothing meanwhile"* |

## 7. Assumptions nobody was asked about

Carried over from the first build; each was an assistant default that changes a
number, and nobody had ever been asked about it. **On 2026-12-28 Anne Scharf was
asked about all of them and answered every one.** Fourteen are settled here; the
six still open are in `open_questions.md`. Full text and measurements of the
first build's versions are in the archive.

| # | | Assumption | Status under the new aim |
|:--|:-:|:--|:--|
| 7.1 | ✅ | **The roost moves like a daytime excursion** — a relocating roost is drawn from the fitted excursion kernel, because that is what was fitted. The real roost-to-roost displacement is measured by `04` and not used. | **answered by Anne Scharf, 2026-12-28: leave it as it is**, the first of three options. It is not a data problem — 04 measures roost displacement from a median of **2123 day-pairs per species** (368 000 for *Milvus milvus*). The two distributions differ most in the middle (*Larus fuscus*: median step 15.8 km, median roost displacement 0.60 km), but that gap is mostly the roost not moving at all, which `stay_share` already handles; in the upper tail the median ratio `roost_q90/step_q90` over all 191 species is **0.81**, so the excursion kernel is about 20 % too wide for a roost move. Fitting kernels to the roost displacements directly was offered and not taken. Still "the weakest joint in the model", now knowingly |
| 7.2 | ✅ | One global `stay_km = 0.5` decides what "kept its roost" means for all 191 species. | **answered by Anne Scharf, 2026-12-28: "given that the 0.5 km fits, it is ok to use it for everybody in this pipeline."** The value was calibrated by a sweep (2026-12-22); the rule is now chosen too. A bird alternating between two roosts 2 km apart still scores 0, and a species whose whole home range is 300 m still scores near 1. Scaling the threshold to each species' own step distribution was offered and not taken |
| 7.3 | ✅ | Suitability weights **both steps of the day** — the roost relocation and the daytime read-out — normalised inside each origin's reach. | **answered 2026-12-27, Anne Scharf**: the reach surface means "where the bird could have been during that day", so that position is habitat-selected and the read-out must be weighted. Measured at Doñana, day-5 urban share against the kernel-only chain: roost only 0.75, both 0.23 (*Ciconia nigra*); roost only 1.33, both 1.56 (*Sturnus vulgaris*) |
| 7.6 | ✅ | A species with no infection parameters is flown one day and contributes nothing. | **answered by the code, recorded 2026-12-27**: 05 gates on all four data sets, so a species without parameters never reaches 06 or 07, and 07 treats a missing weight as an **error** rather than a policy |
| 7.7b | ✅ | **What makes a cell eligible to be the start pixel**: ≥ 10 % PROBA water (`wet_min_share_pct`) and the cell **centre** inside the sample-area polygon. | **CLOSED by Anne Scharf, 2026-12-28.** Both numbers are the assistant's, and the rule was measured insensitive: with `--wet=0` the winning pixels do not change, because ties break on water share anyway. (It does bite on the candidate *pool*: 46 of 186 cells pass at Valle Averto, 46 of 579 at Haringvliet, 208 of 844 at Doñana.) |
| 7.11 | ✅ | **Every day's surface is renormalised after the window cut and the `min_p` floor**, so each day is conditional on the bird not having left the modelled map and not having fallen under 1e-12. **One of four rows about the same inward renormalisation** — 2.2, 7.9, 7.11 and 7.14 — and nobody had ever asked for the total, which is the number that matters. | **answered and built 2026-12-28, Anne Scharf: report the compounded total.** `conv_day()` now returns the day's survival and 06 compounds it into **`mass_kept_cum`**. Measured at once on *Ciconia nigra* at Doñana, kernel + habitat: about **11 % of the probability is lost per day, and by day 5 the chain accounts for only 60.5 % of the original**. The leak is almost all `mass_no_suit` (8–11 % a day: sea, or outside the range mask, inside the modelled area); `mass_off_map` is 0.27 % a day, the numerical floor 1e-8, `mass_unreachable` exactly 0. The row's one earlier measurement — 1.23 % of day 5 outside the settlement layer — was a different and far smaller quantity. **Still to do:** `community_stats.csv` carries none of these columns, so for the community chain the loss is still not reported. **CORRECTED 2026-12-28, same day, by an external review** (decision log, top entry): the measurement above is of REDISTRIBUTION, not loss. `conv_day()` divides by `wsum`, so the surface handed on sums to 1 and the mass landing where the map has no value is given back to the reachable suitable cells — reproduced on a test grid: `mass_no_suit` 0.1166, old `mass_kept_day` 0.8834, `sum(W)` exactly 1. So "11 % a day" and "60.5 % by day 5" are the share **relocated at least once**, now written as `mass_redistributed_cum`; `mass_kept_day` is `(1 - mass_unreachable) * kept` and the genuine loss is the 1e-12 floor, of order 1e-6 |
| 7.13 | ✅ | **Roost fidelity is mixed into an unnormalised kernel**, so the realised fidelity is slightly above the fitted `stay_share`. | **answered by Anne Scharf, 2026-12-28: the first of four options — normalise the moving part, then mix.** `kernel_matrix()` now rescales the moving part to 1 before adding the point mass, so realised fidelity equals the fitted value exactly and the cut tail goes to the birds that **moved**. Verified: `sum(K)` is exactly 1 for any `stay > 0`. The error removed was 1.70 % of the kernel for *Larus michahellis*, 0.86 % for *Ciconia nigra*, 0.02 % for *Turdus merula*; on a synthetic half-Cauchy with 13 % cut, a fitted 0.400 had been coming out as 0.529. **Changes every number: see 7.15** |
| 7.14 | ✅ | **Suitability outside the suitability map's extent is treated as 0**, not as unknown, and the day surface is renormalised over what is left — so a bird reaching the edge of the modelled area is redistributed inland rather than leaving. | **answered by Anne Scharf, 2026-12-28: "we model Europe, Africa is out of scope."** The birds are still pushed back inland. What the answer did not assume, and the assistant raised: the maps stop at **latitude 35 °N, and what lies beyond is Morocco, not sea** — Doñana is 36.90 °N, about 210 km away, and a 458 km tail reaches it on day 1, in late August, heading south. So the loss is now **measured**: `conv_day()` splits it into `mass_off_map` (beyond the maps' extent, 0.27 % a day at Doñana) and `mass_no_suit` (inside it but no value — sea or out of range, 8–11 % a day). It is no longer absorbed silently by `wgt/wsum`. **One line added 2026-12-28, same day:** the decision is unchanged, but neither share is a *loss* — both are redistributed, the day's surface still sums to 1, and they are summed into `mass_redistributed_day` (external review; decision log, top entry) |
| 7.12 | ✅ | **A "town" is an 8-connected patch of urban + suburban cells**, so a conurbation is one row: the top patch at Haringvliet is the whole Randstad, 5.3 million people, and at Valle Averto the Venice–Padova belt. | **answered by Anne Scharf, 2026-12-28: take the assistant's proposal.** Town patches are built on **urban centres alone**; the zone shares never used the patches and are unchanged, and the outline on the maps is still urban + suburban. This separates Rotterdam from The Hague from Amsterdam. **Naming the patches was left open** — it needs a settlement-names layer we do not hold. `people`, `km2` and `dist_km` still count only the part of a patch the surface reaches |
| 7.16 | ✅ | **Every species in a community run is flown for the COMMUNITY's longest viraemic window, not its own.** In the two unweighted variants a bird whose infectiousness ended on day 2 still contributes to day 5. | **answered by Anne Scharf, 2026-12-28: five days for every variant.** The first answer was six for the unweighted variants — "without viraemia we know nothing about the duration" — and it was settled at five so the panels line up and the variants differ only in what they are weighted by. **No code change**: the run length is derived (the longest window among the species that survive the tail cap, under the provider's cap of 6) and comes out as 5 at all three sites. Left derived rather than pinned |
| 7.17 | ✅ | **The chosen Haringvliet pixel is partly a grid artefact.** When two weeks tie on species count, `05_start_pixels.R` falls through to the wetter pixel and then to the **lowest cell number**. | **answered by Anne Scharf, 2026-12-28: break the tie at random.** `pick()` now draws with `sample.int()` from `--seed=` (default 1), and `start_pixels_chosen.csv` gains `n_tied` and `tie_seed`. **The row's premise was wrong and is corrected**: the Haringvliet tie is between *weeks*; at the pixel level `n_tied` is 1 there and at Valle Averto, and **the pixel tie is at Doñana**, between two adjacent cells. With the default seed the three pixels are **unchanged**, so nothing downstream is invalidated by this change; with `--seed=7` Doñana moves about 2 km |
| 7.18 | ✅ | **The community arrival probability assumes the species are independent of one another.** `1 − ∏_s (1 − q_s)` treats "species A has an infectious bird here" and "species B does" as independent events. They share the start pixel, the suitability map and the day's weather. | **answered by Anne Scharf, 2026-12-28: the third of four options — report BOTH Fréchet bounds.** The product is the upper bound; the envelope `max_s q_s` the lower (4.9). **The row's old claim that the product is "tight while the q_s are small, which on the runs so far they are" was wrong**: the mapped variants peak at 0.75 and 1.0 at Doñana, and over all reached cells the lower bound is **0.31 of the upper** (10–90 % 0.23–0.43) on every day, with **no cell** inside 10 %. On a log colour scale the two maps look alike, which is why the number is reported and not left to the picture. 07 writes `envelope_{variant}_prob_day{d}.tif` and `bound_ratio_*` columns. The shared-latent-field alternative is still uncosted. **CORRECTED 2026-12-28, same day, by an external review** (decision log, top entry), in two places. (a) These are **not** the Fréchet bounds: `max_s q_s` is the Fréchet lower bound, but the Fréchet upper bound is `min(1, sum_s q_s)` and the independence product lies strictly inside it — two mutually exclusive species at q = 0.4 give a union of 0.8 against the product's 0.64. The product bounds the truth from above only under positive dependence, which is argued but not established. The pair is now named **the comonotone lower bound and the independence estimate**; the decision to report both stands. (b) The **0.31 ratio and the "no cell within 10 %" have no artifact behind them** — the kernel + habitat CSV was overwritten by the abundance run sharing its filename, and the ratio's maximum was never recorded. What survives is 0.445–0.465 at Doñana on `kernel_hsm_viremia_abund`, days 2–4 |
| 7.19 | ✅ | **Variant 5 treats the eBird abundance index `A(s)` as a head count.** `(1 − q_s)^A(s)` is the chance that none of `A(s)` independent birds is infectious and here, but `A(s)` is a *relative* index, so the exponent has no units. | **answered by Anne Scharf, 2026-12-28: the first of four options — keep the power form, state the caveat, add a sensitivity run.** `--abund-scale=` (default 1) multiplies every `A(s)`, so 0.5 / 1 / 2 shows how far the level moves for a factor of four in assumed density; it is recorded in `run_settings.csv` and `community_stats.csv`. 4.2 now says exactly what `A(s)` is, which sharpens rather than softens this: it is an expected **count on a checklist**. Calibrating it needs birds per km², which the delivery does not give |
| 7.21 | ✅ | **09 draws one surface and measures another.** The maps are the arrival probability `1 − ∏_s (1 − q_s)`; the urban percentages in the same panel's title, and every row of `urban_arrival_community.csv`, are shares of the **absolute** surface (expected infectious birds). | **answered by Anne Scharf, 2026-12-28: the first of three options — measure the surface the map colours.** The shares now come from the probability surface; the absolute ones are kept beside them with an `_abs` suffix, and a `measured_on` column says which is which. A folder with no prob surface falls back to the absolute one rather than losing the row. 08 needs no change: there the two surfaces differ by the constant `I(s)`, which a share cancels |

---

## Appendix — the full pre-move text of the twelve rows that were shortened

When the 41 answered rows were moved out of `open_questions.md` on 2026-12-28,
the headers of both files said that nothing had been shortened. An external
review the same day measured otherwise: **twelve rows lost text in the move**,
between 57 and 944 characters each, and for several of them the material was
load-bearing — 6.1's `Superseded text:` block, 7.3's record that the row itself
had been wrong, the corrections noted on 7.10 and 7.14.

The rows were **not** restored by re-weaving the sentences, because that would
have meant an assistant rewriting a record of decisions. Instead each row is
reproduced here exactly as it stood in commit `733cf2b`, the last state before
the split. Where the live row and this one disagree, **this one is the record**
of what was asked and answered, and the live row is the current summary.

The three rows whose *answers* were corrected later the same day (7.11, 7.14,
7.18, 4.9) are annotated in place in the tables above; they are a different
matter from the shortening and are not repeated here.

**3.15** — now answered, in the tables above.

```text
| 3.15 | ✅ | **Is the day-n surface "where the virus is on day n" or "where it has arrived by day n"?** The aim says *probability of virus arriving*, which reads as cumulative; the archived model propagates a per-day surface and every figure and caveat is written for it. A cumulative layer is `1 − ∏(1 − P_d)` and costs one raster per day. It also decides whether P(urban) is monotone, and therefore how "the virus reached a town" is phrased. | **answered by Anne Scharf, 2026-12-24: "where the virus IS on day n".** Each day stands on its own, nothing is accumulated, and the surface is renormalised each day (twice: once after the convolution, once after the `min_p` trim). The cumulative layer is **not** built and P(urban) is **not** monotone. Unblocks `06`, `08` and `09`. See the decision log. **Reopened in part 2026-12-25**: `06_species_spread.R` writes a cumulative layer *as an extra* beside the per-day surfaces, which this row said not to build. Nothing reads it and no statistic comes from it — Anne Scharf decides whether it stays. **Re-posed and answered the same way on 2026-12-28**, when the maps were changed to colour a probability (section 7.20): the per-day and cumulative readings were drawn side by side for *Ciconia nigra* at Doñana — the comparison is kept in `../results/checks/option1_vs_option2/` — and the per-day one was chosen again, because it needs no independence-across-days assumption. The cumulative rasters are still written and still read by nothing |
```

**6.1** — now still open, in `open_questions.md`.

```text
| 6.1 | ✅ | **One taxonomy across kernels, maps, abundance and viraemia.** They do not match: the kernel folders follow the older checklist, the other three the newer one. Four species — *Larus ridibundus*, *L. melanocephalus*, *L. genei*, *L. audouinii* — were dropped from every run by their spelling alone. | **answered 2026-12-26**: `02_species_names.R` resolves all 2032 names the four deliveries use against the eBird 2024 taxonomy and writes `species_names.csv`, one row per species keyed by the eBird species code; every script reads it through `name_as()` and none keeps a synonym list. 42 rows rest on something other than an exact match and are listed for checking in `species_names_review.csv`. What is left of the question: the 13 curated entries are assistant judgements, and the maps ship seven species under two names each (recorded in `hsm/docs/improvements_next_run.md`). Superseded text: **largely settled 2026-12-25, as a side effect of building `03`**: the eight-entry synonym list lives in `03_epi_parameters.R` and nowhere else, and `03` applies it to all four sources, trying the kernel spelling first and the synonym second, recording which matched (`hsm_name`, `abund_name`, `epi_name`). Three of the 59 species at the chosen pixels need it, and *Ixobrychus minutus* needs **different** spellings for its map and its abundance layer. What is still open: the list is ours and hand-made, and nothing checks it against a published checklist |
```

**4.12** — now answered, in the tables above.

```text
| 4.12 | ✅ | **Is the four-way filter tested globally or at the detection pixel?** "Has abundance" and "has habitat" can mean the species has the data anywhere, or has a finite suitability and a non-zero abundance index **at that pixel**. The premise — the birds *of that pixel's community* get infected — argues for the pixel; comparability across the 3–4 places argues for the global test, which keeps one species set everywhere. | **answered by Anne Scharf, 2026-12-25: AT THE PIXEL.** `05_start_pixels.R` requires a suitability *value* > 0 and an abundance index > 0 at that cell in that week, not a file that exists somewhere. It is **also** a file-existence filter, which this row did not say until 2026-12-28: a species whose map or weekly abundance raster is missing for the chosen month or week is dropped before any value is read. The price is paid knowingly: the species set differs between the three places (60 distinct species, only 23 at all three; 17 at two, 20 at one), so cross-site comparison is of **places**, not of one fixed community |
```

**7.3** — now answered, in the tables above.

```text
| 7.3 | ✅ | Suitability weights **both steps of the day** — the roost relocation and the daytime read-out — normalised inside each origin's reach. (Until 2026-12-27 this row said "the roost step only", which was the archived build's `suit_step = "roost"`; the rebuild dropped the setting and has always run both. The row was wrong, not the code.) | **answered 2026-12-27, Anne Scharf**: the reach surface means "where the bird could have been during that day", so that position is habitat-selected and the read-out must be weighted. Measured at Doñana, day-5 urban share against the kernel-only chain: roost only 0.75, both 0.23 (*Ciconia nigra*); roost only 1.33, both 1.56 (*Sturnus vulgaris*). The read-out application does nearly all the work, because its kernel is wide (458 km tail) while the roost kernel re-weights among near-identical neighbours. See the decision of 2026-12-27 |
```

**7.15** — now still open, in `open_questions.md`.

```text
| 7.15 | 🟠 | **The three community runs were not comparable, and nothing on disk said so.** Doñana had run 27 of 42 species, Haringvliet 4 of 38 (a `--max-species=4` trial), Valle Averto never. `run_settings.csv` does not record `--max-species`, so a truncated community cannot be told from a full one, while `community_stats.csv`, `community_contribution.csv`, `community_species_urban.csv` and `urban_arrival_community.csv` are keyed by site and read side by side. | *opened 2026-12-28, from the external review; **largely answered the same day** by taking the second of the three offered fixes.* All three sites were run in full at the same settings — no `--max-species`, the default 500 km cap — so what is on disk **is** comparable and the figures' species counts can be trusted against each other. Downgraded from 🔴 for that reason. What stays open is the recording: `run_settings.csv` still does not carry `max_species`, so a future capped run would be indistinguishable from these. The other two fixes (record it, or refuse to write the shared tables for a capped run) are still unbuilt |
```

**1.7** — now answered, in the tables above.

```text
| 1.7 | 🟠 | **Which 3–4 places, and at which coordinates and dates?** | **answered 2026-12-25**, by the three polygons of `data/sample_areas.gpkg` and by `05`: Haringvliet 4.095833, 51.804167 · Valle Averto 12.137500, 45.270833 · Doñana −6.220833, 36.904167, all in the week of **2023-08-30**, chosen as the one week maximising the species with all four data sets over the three sites. The pixel each site gets is the best in that week. See the decision log. **Reopened in part 2026-12-28**: the coordinates and the week are settled and reproducible, but the three polygons they are chosen inside have **no recorded provenance** — who drew `sample_areas.gpkg`, from what, and why these three wetlands is written down nowhere, and no entry in the decision log chooses them. The pixels are also sensitive to a tie-break (7.17). What is open is the provenance, not the pixels |
```

**7.10** — now still open, in `open_questions.md`.

```text
| 7.10 | 🔴 | **The community is capped by machine, not by biology**: `--max-tail-km=500` drops every species whose 99.9 % daily step exceeds it, which is every long-distance migrant — exactly the birds that would carry WNV furthest. | *opened 2026-12-27, from the external review.* It is severe, and **measured at all three sites on 2026-12-28**, when each was run in full at the default cap: Doñana **15 of 42** dropped (27 flown), Valle Averto **16 of 43** (27), Haringvliet **18 of 38** (20). Every one of those 49 drops is the tail cap and nothing else — checked against `community_species_dropped.csv` at all three. So a default community figure is of **residents and short-distance movers**, with every long-distance migrant absent. The code does it silently beyond a line in `run_settings.csv`; `scripts/README.md` and `spillover/README.md` say so. Raising it needs a bigger machine — see 6.7. *Numbers corrected 2026-12-28: the row said "15 of 35, 18 of 22", which took a trial cap for the tail cap; Valle Averto had never been run at all* |
```

**7.6** — now answered, in the tables above.

```text
| 7.6 | ✅ | A species with no infection parameters is flown one day and contributes nothing. | **answered by the code, recorded 2026-12-27**: it became exactly what the row asked for. 05 gates on all four data sets, so a species without parameters never reaches 06 or 07, and 07 treats a missing weight as an **error** rather than a policy. The guard stops; it does not quietly fly anything |
```

**3.16** — now answered, in the tables above.

```text
| 3.16 | 🟠 | **The cumulative layer treats the days as independent.** `1 − ∏(1 − p_d)` is the chance a cell was reached on any day only if the days are independent draws; they are not — one bird, one trajectory — so it is an **upper bound**, tight while the per-day values are small. For the viraemic variant the sum `Σ p_d·W(s,d)` is not a probability at all but expected infectious bird-days. | *open, new 2026-12-25*. It only matters if 3.15 is reopened and the layer is kept. The script's header and `run_settings.csv` carry the caveat. *2026-12-28: this independence cost is exactly why the cumulative reading was rejected a second time (3.15), and the bird-days half of the row is now the reason the MAPS leave the intensity out — see 7.20 and the decision log* |
```

**7.21** — now answered, in the tables above.

```text
| 7.21 | 🟠 | **09 draws one surface and measures another.** The maps are the arrival probability `1 − ∏_s (1 − q_s)`; the urban/built-up percentages in the same panel's title, and every row of `urban_arrival_community.csv`, are shares of the **absolute** surface (expected infectious birds), as the script's header has always prescribed. Two quantities, one panel. | *opened 2026-12-28, an assistant default.* It was kept that way deliberately — a share of a probability surface is a share of an expected reached-cell count, which is not obviously the better statistic — and the bar and the titles now each say which surface they come from. But nobody chose it. 08 has no such split: there the two surfaces differ by the constant `I(s)`, which a share cancels, so its percentages are identical either way |
```

**7.7b** — now answered, in the tables above.

```text
| 7.7b | 🟠 | **What makes a cell eligible to be the start pixel**: ≥ 10 % PROBA water (`wet_min_share_pct`) and the cell **centre** inside the sample-area polygon. 7.7 was closed as moot by the one-pixel aim; the aim brought it back in a smaller form, because the pixel is now chosen from the candidates this rule leaves. | *open, revived 2026-12-25*. It bites: 46 of 186 cells pass at Valle Averto, 46 of 579 at Haringvliet, 208 of 844 at Doñana. `--wet=` changes it; with `--wet=0` the winners are still wet cells, because ties break on the water share |
```

**7.20** — now still open, in `open_questions.md`.

```text
| 7.20 | 🟠 | **A per-day map fades as a species stops being infectious, and reads as the virus retreating.** The maps colour the chance on day *d*, so the last column of a row can be fainter than the first: *Ciconia nigra*'s window ends at 4.07 d, and its day-5 panel peaks at 6.2e−5 against day 4's 1.6e−3, with 5 961 cells above 1 in 1M against 30 632. | *opened 2026-12-28, with the choice of the per-day reading over the cumulative one.* Deliberate, and the price of a quantity that needs no independence-across-days assumption. The panel titles carry `P × f` so the fade can be read off the weight, and 06's cumulative rasters are still written for anyone who wants the other reading. Whether the figures should carry a cumulative row **as well** was left open |
```
