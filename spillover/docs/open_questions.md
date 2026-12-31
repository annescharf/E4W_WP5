# Spillover model: open questions

**What is still open.** Rebuilt 2026-12-23, when the model was started again
from a clean slate for the single-pixel aim.

**The settled rows moved out on 2026-12-28**, to
[`answered_questions.md`](answered_questions.md) — 41 of them, with their
numbers and their measurements. They had grown to two thirds of this file and
were burying the rows that still need work. Nothing was deleted, but **twelve
rows were shortened in the move** (two of them, 7.15 and 7.20, are still in this
file): the header here claimed otherwise until an external review measured it
the same day, and the full pre-move text of all twelve is now in the appendix of
`answered_questions.md`. **If a number is quoted in the code, in
the scripts' README or in the decision log and is not here, it is there.**

**Numbers are carried over from the first build** so that nothing loses its
identity: the first build's full text is in
[`../archive/docs/open_questions.md`](../archive/docs/open_questions.md) and its
settled rows in
[`../archive/docs/answered_questions.md`](../archive/docs/answered_questions.md).
A reused number carries a letter (7.4b, 7.7b) so nothing takes a dead question's
identity, and **rows are in the order they were opened, not sorted by number**.

A question is closed by marking the row ✅, saying who answered it and when, and
**moving it whole** to `answered_questions.md` — never by deleting it, never by
shortening it, and never without recording any residue under "Loose ends" below.
Where the code does something provisional, the row says what. The status column
is headed differently in different sections; it always means the same thing.

**The suitability maps are the 2023 set** since 2026-12-28 (`hsm_set`, question
6.2), and the 2025 set is dropped (6.8). **Every measurement quoted in this
file was taken on the 2025 maps**, because the set changed after they were
made; each stands as the last known value until the three-site rerun (7.15)
replaces it. Where a number would plainly move with the maps, read it as an
order of magnitude, not a result. **Measured 2026-12-28, for the species
lists:** over the three sites' polygons the set of pixels with suitability > 0
is **identical** in the two sets at Doñana (235 species-months) and
Haringvliet (223), and differs at **Valle Averto** in 162 species-months and
338 cells — so who passes the four-source test is unchanged at two sites and
may move at the third. The suitability *values* change everywhere (mean
|2023 − 2025| of 11–17 % of the 2025 level), which is what moves the
surfaces.

**Priority:** 🔴 blocks the model · 🟠 changes the results · ⚪ good to know.

**On 2026-12-28 Anne Scharf answered every row that was waiting on a person**,
so **nothing below is waiting on a decision from her**: each is waiting on work,
on data, on hardware, or on a collaborator outside the project. One answered
question still needs outside input and has a briefing of its own —
[`question_species_dependence.md`](question_species_dependence.md), on 7.18.
Five of that day's answers changed numbers, so **nothing in `../results/`
written before 2026-12-28 is comparable with anything written after it** — see
7.15.

Companion documents: [`answered_questions.md`](answered_questions.md) (the
settled rows), [`rebuild_plan.md`](rebuild_plan.md) (the plan of 2026-12-23,
**superseded** — `../scripts/README.md` is what exists),
[`../../collaboration/decision_log.md`](../../collaboration/decision_log.md)
(every decision, newest first), [`kernels/`](kernels/) (the correspondence with
the kernel developer).

---

## 2. Dispersal kernels

Unchanged by the new aim — these are properties of the delivered kernels.

| # | | Question | Status |
|:--|:-:|:--|:--|
| 2.2 | 🟠 | Where to cut the heavy tail? | **ready to decide**, nothing is waiting: the code cuts at the empirical 99.9 % of observed steps (`tail_rule = "quantile_obs"`). *Changed in form on 2026-12-28 by 7.13*: the truncated mass is still renormalised, but now among the **moving** part of the kernel rather than being handed to the roost. The cut tail is 1.70 % for *Larus michahellis*, 0.86 % for *Ciconia nigra*, 0.02 % for *Turdus merula* |
| 2.8 | 🟠 | Are a few individuals dominating a fit? | answered, nothing done: the top black stork holds 14 % of steps, the top 5 hold 51 %. No per-species reliability flag at run time |
| 2.9 | 🟠 | Are the tracked populations transferable? | proposed for closing as a limitation: no Iberian mallard tracking exists |
| 2.11 | 🟠 | Does a lower GPS fix rate shorten the measured daily maximum? | proposed for closing as a limitation, or asked of the kernel developer |
| 2.10 | ⚪ | Which kernel when ΔLOOIC is small; medians or draws? | `kernel_pick = "best"`, posterior medians |

## 3. The chain

| # | | Question | Status / what the code does meanwhile |
|:--|:-:|:--|:--|
| 3.11 | 🔴 | **eBird and the suitability maps disagree about which species are present.** A species can have a real abundance at the site and a range-masked suitability map with no valid cells there. | *open*, and sharper at one pixel than over a wetland. Narrowed but not answered by the four-way filter — see 4.12 — and by 4.1, which makes suitability the binding test |
| 3.12 | 🟠 | q90 cannot resolve species whose probability never leaves the start cell. | **run 2026-12-28 on the six demo pairs and it did not bite**: `spread_stats.csv` has a finite `dist_q90_km` for every pair and day, the smallest being *Sturnus vulgaris* at 14.1 km on day 1. It still would for a species whose `stay_share` is near 1 and whose kernel is under a cell, which none of the three demo species is — so the row stays open as a guard, not as a known defect |
| 3.14 | 🔴 | **Were nocturnal species inverted, and should they be?** For a nocturnal bird the delivered day cycle takes the wrong anchor, so `sl_max` is an offset between two places rather than an excursion radius. | **decided 2026-12-23: they should be inverted. Not possible in our code** — the anchor is computed upstream, in the delivered table, and no per-species diurnality source exists in `spillover/`. **Still open, and narrowed by Anne Scharf on 2026-12-28 to one task: check whether any species at the three sample pixels is nocturnal**, so the size of the problem is known rather than assumed. The code does nothing special for them |

## 4. The community

| # | | Question | Status / what the code does meanwhile |
|:--|:-:|:--|:--|
| 4.6 | 🟠 | Are the latent period and infectious duration single numbers or ranges? | the delivered table gives conditional means only, so no best/worst case is possible without asking for quantiles again |

## 5. From bird surfaces to risk

| # | | Question | Status |
|:--|:-:|:--|:--|
| 5.6 | 🔴 | Does the daily habitat weighting suppress urban arrival by construction? Wetland birds score low in cities, and the bridge species are the ones that matter. | **Measured at all three sites and for every variant (2026-12-27 and again 2026-12-28; rows in `urban_arrival_*.csv`). The answer is: it depends on the species, and it is not one-way.** On day 3, habitat takes *Ciconia nigra* to **0.23** of its kernel-only urban share at Doñana and **0.28** at Valle Averto, but takes *Larus fuscus* to **1.33** at Haringvliet and *Sturnus vulgaris* to **1.55** at Doñana. For whole communities habitat **raises** the urban share at Haringvliet (2.69 → 3.17 % on day 1) and lowers it at Doñana and Valle Averto. So the suppression is a property of the **species**, not of the weighting. **It stays open for one reason only: the bridge species that matter most — house sparrow and magpie — have no fitted kernel and are in none of these communities, so nothing here measures the case that counts.** (Reproducing the ratios needs `--variant=kernel` and `--variant=kernel_hsm` runs read side by side.) |

## 6. Data and computing

| # | | Question | Status |
|:--|:-:|:--|:--|
| 6.7 | 🟠 | **What machine is there, and is `--max-tail-km=500` negotiable at all?** 07's cap exists because a 1200 km tail is a 2900 × 2900 kernel per species per day on this machine. | **half answered 2026-12-28.** Anne Scharf settled the *intent* — the cap is for local work only, the final run goes to an **HPC with no cap**, and "the script should be done in a way that the heavy calcs are done on the HPC and then plotting can be done locally". So 7.10 is a temporary state, not a modelling choice. **What is still open is the hardware itself**: nobody has said how much memory is available, which is what sizes the uncapped run. The `redraw` switch in 06–10 is the first half of the compute/plot split the instruction asks for; the rest is unbuilt. **Further on 2026-12-29**: 07's figure is now its own script (`08_plot_community.R`) and 07 cannot draw at all, so for the community chain the split the instruction asks for exists as two files rather than a switch — the heavy half can go to an HPC and the drawing stay local without either knowing about the other. Downgraded from 🔴 |

## 7. Assumptions nobody was asked about

Carried over from the first build; each is an assistant default that changes a
number. **On 2026-12-28 Anne Scharf was asked about all of them and answered
every one** — the fourteen that are settled are in `answered_questions.md`, and
these are what the answers left open. The count has grown since: **six** on
2026-12-28, then 7.22 and 7.23, both opened on 2026-12-29 by looking at what
the scripts print and draw rather than at what they compute. **7.23 was
answered the same day it was opened** and has moved to
`answered_questions.md`, leaving three loose ends at the end of this file; the
rows below are the seven that are still open. Full text and measurements of the
first build's versions are in the archive.

| # | | Assumption | Status under the new aim |
|:--|:-:|:--|:--|
| 7.5 | ⚪ | Prevalence and the probability of viraemia are multiplied into the same weight, from different sampling frames. | **void since the rebuild**: there is no such product any more. The weight is `P·I·f` and prevalence is deliberately not in it. Kept as a row because putting prevalence back would bring the mismatch back with it — and 4.3 now records that the two competence sources disagree |
| 7.8 | ⚪ | The urban classes do not cover the map (classes 11 and 10 are in none), and the **four** "reached" levels are ours. | unchanged. `urban_levels <- c(0.001, 0.01, 0.05, 0.10)` in `00_urban_functions.R`. 5.5 chose which of them the text uses; **that they are ours at all is this row**, and it is still open |
| 7.9 | ⚪ | Numerical floors: cells below 1e-12 dropped and the surface renormalised each day, FFT floored at 1e-14. | unchanged as a rule, but **no longer unmeasured**: since 2026-12-28 the floor's share is in `mass_below_min_p` and the compounded total in `mass_kept_cum` (7.11). It turns out to be the smallest of the leaks by far — 1e-8 a day for *Ciconia nigra* at Doñana |
| 7.10 | 🟠 | **The community is capped by machine, not by biology**: `--max-tail-km=500` drops every species whose 99.9 % daily step exceeds it, which is every long-distance migrant — exactly the birds that would carry WNV furthest. | **measured at all three sites 2026-12-28** — Doñana **15 of 42** dropped (27 flown), Valle Averto **16 of 43** (27), Haringvliet **18 of 38** (20), every one of the 49 drops the tail cap and nothing else. **Answered in intent by Anne Scharf the same day: the cap is for local calculations only and the final run goes to an HPC without it**, so a default community figure is of residents and short-distance movers *for now*. Downgraded from 🔴. It stays open until that run exists (7.15) and until the hardware is known (6.7) |
| 7.15 | 🔴 | **The three community runs were not comparable, and nothing on disk said so.** `run_settings.csv` does not record `--max-species`, so a truncated community cannot be told from a full one. | *opened 2026-12-28; the comparability half was fixed the same morning* by running all three sites in full at the same settings. **Re-escalated to 🔴 the same evening**: five number-changing decisions landed on 2026-12-28 (7.13, 7.12, 7.21, 7.18, 7.11/7.14), so **nothing in `../results/` written before that date is comparable with anything written after it**, and Anne Scharf has said a full run is still to be done. The recording gap also stands: `run_settings.csv` still does not carry `max_species`. **The rerun is now tooled for** (2026-12-29): 07 checkpoints per site and takes `--skip-done`, and `scripts/run_community_overnight.sh` runs the three sites uncapped one at a time and then 10, so a crash costs one site and not the night. **A third reason, the same evening**: `hsm_set` became `"2023"` when that suitability set was delivered, so every surface in `../results/` was computed from the 2025 maps and the rerun is now the only way to have 2023 results at all |
| 7.20 | 🟠 | **A per-day map fades as a species stops being infectious, and reads as the virus retreating.** *Ciconia nigra*'s window ends at 4.07 d, and its day-5 panel peaks at 6.2e−5 against day 4's 1.6e−3, with 5 961 cells above 1 in 1M against 30 632. | **half answered by Anne Scharf, 2026-12-28: add the cumulative row to the figures, then decide whether to keep it.** So the fade stays — it is the price of a quantity that needs no independence-across-days assumption (3.15, 3.16) — and both readings become visible. The panel titles already carry `P × f` so the fade can be read off the weight, and 06's cumulative rasters already exist. **Open until the row has been looked at and kept or dropped** |
| 7.22 | 🟠 | **`mass_in_window_reach` is two different quantities under one name, and the console summary of 06 and 11 prints them in one column.** For `kernel` it is the share of the kernel's mass that stayed inside the FFT window - a real diagnostic, ~1.00. For `kernel_hsm` it is `sum(P)` taken BEFORE the suitability multiplication and the renormalisation, on a surface already divided by the reachable-set normaliser Z(y) <= 1, so it is inflated by 1/Z and routinely exceeds 1: *Sturnus vulgaris* at Donana reads **4.46** in `spread_stats.csv` and 4.34 in `show_case_species_stats.csv`, where a probability mass cannot pass 1. Nothing downstream uses it, so no result is wrong; but it is printed at the end of every run of 06 and 11 under a name that invites being read as lost mass. | *opened 2026-12-29 (assistant), found while auditing 11 after the two sessions crossed in it.* **Pre-existing and shared**: the value comes from `conv_day()` in `00_kernel_functions.R` and both scripts report it the same way, so this is not collision damage and was deliberately NOT fixed in 11 alone - a one-script fix would make the two tables disagree while leaving the misleading name in both. The honest accounting added on 2026-12-28 (`mass_kept_day`, `mass_redistributed_day`, question 7.11) is what the summary should print instead. **Needs a decision**: rename it to what it is (`sum_before_suitability`?), make the habitat branch report the comparable post-normalisation quantity, or drop it from the printed summary and keep it as a raw diagnostic in the CSV |

---

## Loose ends of answered questions


- **From 7.23 (2026-12-29).** The town-level and class-level probabilities
  **saturate**. Five species already put Haringvliet's day-3 rural class at
  100.0 %, suburban at 97.9 % and urban at 95.7 %, and the Randstad town at
  94 %; with the full community all three classes will pin to the top on the
  peak days and panel C will separate only the early and late ones. True of a
  community of hundreds of birds 12 km from the Randstad, and useless as a
  discriminator. Nothing is decided about it. If it has to discriminate, the
  candidates are a log axis on 1 − p, or drawing `p_one` (one infectious bird
  per species, the conservative reading, already in
  `urban_town_probability.csv`) beside it. **Whether it even matters is not
  known until 07 has been re-run with the full community** — every number above
  is from a five-species trial.
- **From 7.23 (2026-12-29).** The same built-up patch is named **Rotterdam** by
  `patch_rows()` (from its peak-probability cell) and **The Hague** by 07's new
  `community_patches.csv` (from its most populous cell). One Randstad polygon,
  two names, in two tables of the same folder, and panel E and the old patch
  table now disagree on the figure. Nobody has chosen the rule.
- **From 7.23 (2026-12-29).** 11's urban half draws **neither** new quantity:
  it measures only the finished community surface, and both probabilities need
  per-species zone and patch sums. Its panel C was renamed to `expected # of
  1 km cells with an infectious bird` and its panel E keeps the summed bars. So
  the show case and the community figures answer two different questions under
  the same panel letters.
  **Closed the same day** (Anne Scharf, 2026-12-29, decision log): 11 now keeps
  the per-species zone and patch sums, in 07's own columns, and its C and E are
  10's probabilities drawn by 10's own functions. The row above is left as it
  was written. Two residues of the closure, smaller again: 11's cases 1–3 count
  **one bird per species** where 10 counts a population, so their panels carry
  the data's own axis range and 10's carry 0–1 — the same quantity on two
  scales, and only the axis says so; and the figure legend for the show case
  says the abundance case's level rests on **invented** abundances, which no
  axis can say. **That residue is gone since 2026-12-30** (Anne Scharf,
  decision log): 11 reads the real weekly eBird index at the start pixel, so
  the level rests on the same input as 07's. What replaced it is a caveat the
  axis equally cannot say — the index is relative and, at this pixel, below 1
  for all four species, which is why case 4 sits two orders of magnitude below
  case 3.
- **From 7.23 (2026-12-29).** 09's panel C became the same probability for ONE
  bird (no table needed: the surface it measures is that bird's own). 09's
  question is therefore now the one-bird reading of 10's, and nothing has
  decided whether the deliverable should ever show the two side by side.
Each of these left behind a smaller question that outlived it, and this is the
only place those are collected, so that closing a row never quietly closes its
residue too. **Most of the rows they came from are answered and live in
[`answered_questions.md`](answered_questions.md); the last two are still open
and are in this file** — a residue can belong to a row that is itself
unfinished, and sending a reader to the wrong file for it is how it gets lost
(the preamble said all of them were answered until 2026-12-28, when an external
review found 7.20 listed here and open four lines further up). None of them
blocks anything.

| from | what is left | who it is waiting on |
|:--|:--|:--|
| **4.2** | the Competence and Prevalence abundance deliveries give *different* values for the same species and week (*Acrocephalus scirpaceus*: mean 0.0234 against 0.0130, over 385 shared species), and nothing says which 05 should prefer | the abundance provider |
| **4.3** | whether the viraemia delivery **supersedes** `All_Species_Merged.xlsx` or answers a different question. They conflict: the old table gives 786 of 932 shared species a competence of exactly zero, and would call 24 of the 26 species we fly at Doñana non-competent | the viraemia provider |
| **5.2** | the livestock half: `exposure = Σ P(cell) × people(cell)` is now a figure, but **no horse or poultry layer exists**, and for WNV those are arguably the exposure that matters | a data source |
| **6.1** | the 13 curated name entries in the taxonomy crosswalk are assistant judgements, checked against nothing published; the maps also ship seven species under two names each | a reviewer |
| **7.12** | **naming** the town patches. Splitting them on urban centres is done; putting a name on each needs a settlement-names layer (GHS-UCDB) we do not hold | a small download, if wanted |
| **7.20** *(row still open, in this file)* | whether the cumulative figure row, now added, **stays**. It is listed in section 7 above as well, because the decision itself is still open | Anne Scharf, after looking at it |
| **7.11** | the loss/redistribution columns exist for the single-species chain only: `community_stats.csv` still carries none of them, so for the **community** chain neither the genuine loss nor the redistributed share is reported. Flagged in bold in 7.11's own row and missed when the residues were collected | whoever next edits 07 |
| **6.2 / 6.6** ✅ *closed 2026-12-28, kept here as the record* | the answer rests on a suitability set **that does not exist yet**: `hsm_set = "2025"` is the only one on disk, and 6.6's "yes, it may be called a 2023 run" holds *only* with the 2023 set. Until it lands, every result is a 2025-suitability run and must not be labelled 2023. — **The set landed on 2026-12-28** (4705 maps in `spillover/data/hsm_maps/2023/`, same species, months and grid as the 2025 set) and `hsm_set <- "2023"` became the default the same day. What is left of this residue is not a question but an action: **every result on disk predates the change and is still a 2025-suitability run**, so it must be recomputed — that is part of 7.15, the owed three-site rerun, which Anne Scharf is doing by hand. The 2025 results are not kept (see 6.8) | nobody; done |
| **7.18** | the shared-latent-field alternative (Option D) is still uncosted — and, per the 2026-12-28 review, the claim that *no* data could estimate the dependence is too strong: `data/kernels` holds daily co-movement for 191 species and nobody has looked | a half-day check, if wanted |
| **7.19** | variant 5's level cannot be calibrated without birds per km², which the abundance delivery does not give. The same shape of gap as 5.2 | a data source |

## What is still open, in one list

**🔴 blocking**

- **3.11** — eBird and the suitability maps disagree about who is present.
- **3.14** — check whether any species at the three pixels is nocturnal.
- **7.15** — the full three-site rerun, owed because five decisions of
  2026-12-28 changed numbers. **Now also owed because of the 2026-12-28
  corrections** (`mass_kept_day`, and `write_keyed` having overwritten two of
  the three sites out of `community_stats.csv`): the run was interrupted by a
  crash and the shared community tables currently hold one site. **And a third
  reason since 2026-12-28 evening**: the default suitability set is now the
  2023 one (6.2), so every surface on disk was computed from the 2025 maps and
  none of them is the run the deliverable describes.

**🟠 changes the results**

- **2.2, 2.8, 2.9, 2.11** — properties of the delivered kernels; 2.9 and 2.11
  are proposed for closing as limitations.
- **3.12** — a guard, not a known defect.
- **4.6** — no quantiles on the latent period and infectious duration.
- **5.6** — answered for these three sites, open for the bridge species that
  have no kernel at all. *(Marked 🔴 in its own row above; listed here under 🟠.
  The row's status is the one to trust.)*
- **6.7** — what hardware exists, and the compute/plot split for the HPC.
- **7.10** — the tail cap, until the uncapped run exists.
- **7.20** — whether the cumulative row stays in the figures.

**⚪ good to know**

- **2.10, 7.5, 7.8, 7.9** — recorded defaults.
