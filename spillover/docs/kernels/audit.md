# Are the kernel decisions covered now?

> *Folder and script names in this exchange predate the layout of 2026-12-21:
> `scripts_spillover/` is `spillover/scripts/`, `docs_spillover/` is
> `spillover/docs/`, and the chain referred to as `07`–`10` is today's 06
> (per species, day by day), 07 (the community surface) and 08/09 (urban
> arrival). The text is left as it was written.*
>
> *(The script numbers in this banner were themselves one renumbering out of
> date until 2026-12-28.)*

Audit of [`answers_Nina.md`](answers_Nina.md) (written as
`kernel_questions_answer_Nina.md`, renamed 2026-12-21) against the decisions the pipeline
actually has to make. 2026-12-16.

**Short answer: no — but the gap has changed shape.** Nina settled most of the
*factual* questions (what the data mean, what we will be sent, which taxonomy).
What is left is almost entirely *decisions she explicitly handed back to us*,
plus one question nobody answered at all. And one answer — Q1/Q2 — says the
quantity we are chaining is not what we assumed it was.

---

## 1. The answer that changes the model

**Q1/Q2.** `sl_` is the **largest distance from the night roost to any daytime
position within one day cycle**; `sl_median` is the median of those distances.
`x_1, y_1` is the roost. Nina: *"there is no net displacement … these distances
are used to fit the two types of kernels, **they shouldn't be used as it is**."*

Our chain (07) treats the fitted distance as a **displacement**: it moves the
whole surface by one draw per day and repeats. What the kernel actually
describes is a **daily excursion radius from a roost** — a bird that commutes
20 km to a feeding site and flies home is recorded as a 20 km step but has not
moved at all.

So `scripts_spillover/09` and `10` do not compute "where the bird is on day *n*".
They compute something closer to **"how far the bird could have reached by day
*n*, if every day's excursion were in a new, independent direction and it never
went home"**. That is a defensible quantity for a worst-case spillover envelope —
it is what Nina means by *"worst case we just get the upper limit of the
movement capacity"* (Q5) — but it has to be **named** that way in every figure
and in the deliverable. It is not a displacement forecast.

## 2. We can now test the chain ourselves

Q18 asked for observed net displacement after 2–5 days; Nina does not have it.
But her answer to Q15 — *"you can access roost coordinates through the x_1 and
y_1 and do some approximation"* — means we can compute it from the raw tables.
I did: per individual, non-migratory day cycles only, the geodesic distance
between roosts *k* day cycles apart, requiring no missing days.

**Observed roost-to-roost displacement vs our chained surfaces (km)**

> **⚠ The model columns below are from the chain as it stood on 2026-12-16**, before
> the two-level roost/reach restructuring and before the 2026-12-17 fix that applies
> habitat suitability once per day instead of twice. The observed columns are
> unchanged (they are measurements, not model output). Current model figures, as
> reach q90 against the same observed q90: mallard 1.07 / 0.91 / 0.81 / 0.78 / 0.76
> of observed on days 1–5, black stork 0.44 / 0.40 / 0.40 / 0.40 / 0.41. The run
> that produced those wrote them to `conv_days_stats_*.csv`, a file of the
> archived build; the live chain writes `results/spread/spread_stats.csv` and
> does not carry `ratio_q90` (noted 2026-12-28).

| | day 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| **mallard** q90 model | 1.19 | 2.00 | 2.41 | 2.90 | 3.50 |
| mallard q90 **observed** | 2.08 | 2.60 | 2.93 | 3.10 | 3.19 |
| mallard q99 model | 5.93 | 7.48 | 8.65 | 9.50 | 10.43 |
| mallard q99 **observed** | 13.94 | 16.90 | 22.01 | 23.32 | 24.96 |
| **stork** q90 model | 25.20 | 68.97 | 100.37 | 128.05 | 155.60 |
| stork q90 **observed** | 94.65 | 178.06 | 247.24 | 303.76 | 364.83 |
| stork q99 model | 164.75 | 240.47 | 279.42 | 303.59 | 320.38 |
| stork q99 **observed** | 319.34 | 576.98 | 802.36 | 990.22 | 1173.36 |

(n = 15,050–19,877 mallard pairs, 6,725–8,040 stork pairs.)

Three things fall out, and they are not what I expected:

1. **The model is too narrow on day 1, not too wide** — mallard 1.19 vs 2.08 km
   at q90, stork 25 vs 95 km. The fitted kernels themselves are wider than this
   (raw non-migratory `sl_` q90: mallard 4.2 km, stork 88 km). The habitat
   suitability multiplication and the removal of mass that lands on sea are
   pulling the surface in by a factor of 2–3.5 on the very first day.
2. **The model spreads about twice as fast as reality.** q90 grows ×2.9 over
   five days in the model vs ×1.5 observed for the mallard, ×6.2 vs ×3.9 for the
   stork. That is the independence assumption (Q15): real birds return to the
   same roost, so displacement grows sub-linearly, while an independent-steps
   chain grows like a random walk. The two errors partly cancel — by day 5 the
   mallard q90 is about right (3.50 vs 3.19) for the wrong reasons.
3. **Ducks mostly do not move at all.** Observed median roost displacement is
   **40 m after one day and 110 m after five**. Our surface has no "stayed put"
   mass, so its median climbs to 740 m. This is question 8 in a sharper form:
   the missing mass is not the <50 m days that were filtered out, it is that an
   excursion kernel has no concept of coming home.

**Caveat on the stork row:** a q99 of 1,173 km after five "non-migratory" days
is not local movement. It is the residual migration Nina warns about in Q5, so
the stork benchmark is itself an upper bound. The mallard comparison is sound;
the stork one only tells us the direction of the error.

## 3. Also answerable from the data, without waiting

**Q14 (where were the birds tracked?)** — Nina did not know. From `x_1, y_1`:

- *Anas platyrhynchos*: 86 % of steps central/eastern Europe, 7 % western
  Europe, 7 % Asia, none in Iberia. 138 individuals, well spread (top 5 birds =
  15 % of steps).
- *Ciconia nigra*: 37 % central/eastern Europe, 24 % western Europe, 21 % Asia,
  18 % Iberia/NW Africa. 40 individuals, and **the top bird alone holds 16 % of
  the steps, the top 5 hold 51 %**.

So for the stork, Nina's answer to Q11 ("fitted blindly, no weighting per
individual") has teeth: half of that kernel is five birds. For the mallard it
does not matter. Worth a per-species reliability flag once the Q21 table
arrives with the individual counts.

---

## 4. Question by question

### Settled — the pipeline can be pinned

| Q | What is now fixed |
|---|---|
| 3 | day cycle = nautical dawn to nautical dawn; night = that period, or nadir ±5 h when shorter than 10 h; distances measured from the median night position. |
| 4 | Fits are in **km**; the raw `6_distances` and `7_migration` tables are in **m**. Our `L_km = 0.05` and the parameter parsing are right. |
| 5 | `nsd_TRUE` is the set to use, but it does **not** remove all migration. Frames the result as an upper limit of movement capacity. |
| 8 | The 50 m truncation is deliberate (drops dead/immobile birds) and is below our 1 km cell, so it costs us nothing *at this resolution*. |
| 10 | No seasonal kernels are planned. One kernel per species for the whole year; only the suitability map varies by month. |
| 11 | Fits ignore individual, age, sex, breeding status, and may rest on one bird. |
| 12 | Subsample is random; the right file is `fit_list.rds` (`…_fixed.rds` is a leftover). We read the summary CSV, so no code change. |
| 16 | **Multiplying by habitat suitability is endorsed** — distance gives the circle, suitability narrows the direction. Closes open question 3.x. |
| 20 | Taxonomy is **BirdLife**. She will run `rename_to_birdlife` on our species list. |
| 21 | **She will send the parameter table.** The Stan objects and the path-rewrite step are then not needed at all. |

### Handed back to us — still open decisions in the pipeline

| Q | Setting | Status |
|---|---|---|
| 6 | `kernel_pick` — which kernel when ΔLOOIC is small | *"I am not sure"*. Ours to decide; the Q21 table will carry LOOIC and LOO weights. |
| 7 | `kernel_quant` — where to cut the heavy tail | 🔴 *"I am not sure about this."* **Nobody owns this**, and it sets the whole stork footprint. |
| 9 | posterior median vs sampling draws | *"depends on what we want"*. Ours. |
| 15 | persistence / site fidelity between days | Being explored, nothing to share. We now have a first approximation (§2). |
| 17 | sea crossing | Unknown. Our surfaces still push 25–27 % of day-1 mass off sea back onto land. |
| 22 | quality thresholds for a failed fit | Not yet discussed with Fede or Guille. |

### Not answered at all

| Q | Why it matters |
|---|---|
| **19** | 🔴 **How do the hundreds of species without tracking data get a kernel?** Related species, body mass, guild averages? And will the source be flagged per species? This was skipped entirely, and it decides whether the EU-wide product is mostly measurement or mostly surrogate. Re-ask — probably to Fede or Guille rather than Nina. |
| 13 | Fix-rate effect on the measured daily maximum — *"we didn't check this"*. With hundreds of studies on different GPS schedules, species will not be comparable, and the direction of the bias is known (coarser fixes → shorter measured maximum). |
| 3b | Minimum number of fixes per day cycle (`sl_n_locs`) — not stated. Same concern. |

---

## 5. What I would change in the pipeline

1. **Rename the output.** `09`/`10` produce a *reachability envelope*, not a
   location probability. One line in each header, each figure caption and
   `decided_steps.md`. This is the honest consequence of Q1/Q2 and costs nothing.
2. **Decide the tail cut-off (Q7) ourselves**, since no one else will. A
   defensible rule: cap at the largest observed non-migratory `sl_` per species
   rather than at a fixed quantile — it is data-based, species-specific and
   reportable. Currently `kernel_quant = 0.99`.
3. **Add the "stayed home" mass.** The observed median roost displacement is
   40 m for the mallard. A simple fidelity parameter — the share of days a bird
   keeps its roost, which §2 can estimate per species — would fix both the
   inflated median and the too-fast growth, and is a one-line change in the
   convolution (mix the kernel with a point mass at the origin).
4. **Hold the chain to the observed benchmark.** The comparison in §2 should be
   a script and a figure, rerun whenever the kernel settings change. Right now
   it exists only in this document.

## 6. What to send back

- Our species list, for `rename_to_birdlife` (Q20).
- A reminder on **Q19** — it was missed, and it is the one that blocks scaling.
- The §2 table, as the check she could not provide (Q18); it is built from her
  own data and she may want it for the roost-fidelity work.
- Ask who owns **Q7** (tail cut-off) and **Q22** (fit quality) — Fede or Guille.


---

# Addendum: what happened when it was implemented (2026-12-16)

All of §5 is now in the code. Two things did not survive contact with the data,
and both are worth recording.

## The roost-fidelity fix, as proposed in §5, was wrong

Mixing the kernel with a "stayed put" point mass and chaining that made the
match **worse**, not better: the mallard went from roughly right at day 5
(3.50 km against 3.19 observed) to four times too narrow (0.74 km). The reason
is a structural mistake in the proposal. If the bird "stays" on a given day it
makes no excursion at all that day — but a bird that keeps its roost still flies
out to forage, and for virus transport that excursion is exactly what matters. A
bird that commutes 20 km and comes home has still spent the day where mosquitoes
could bite it, 20 km away.

**The chain now has two levels**, which is what the kernel developer's answer to
Q1/Q2 actually implies:

```
roost_n = normalise( (roost_(n-1)  *  K_roost) x suitability )
reach_n = normalise( (roost_n      *  K_move ) x suitability )
```

`K_roost` is the kernel mixed with the measured "kept its roost" mass, so the
roost relocates slowly; `K_move` is the plain excursion kernel, applied fresh
each day from wherever the roost is. The chain runs on the roost; the surface we
report is the reach. Chaining the excursion kernel directly — the old code — let
the roost itself random-walk at foraging speed, which is why the envelope was
outrunning the observed roost displacement by about a factor of two per day.

Measured roost fidelity: **mallard keeps its roost on 79 % of days, black stork
on 36 %**.

## The model is still narrower than the tracking data, and we now say so

With the two-level chain, 09 prints the comparison on every run:

| q90, km | day 1 | 3 | 5 |
|---|---|---|---|
| mallard modelled roost | 0.00 | 0.74 | 0.74 |
| mallard observed roost | 2.08 | 2.93 | 3.19 |
| mallard **reported reach** | 1.48 | 1.75 | 1.75 |
| stork modelled roost | 16.2 | 83.3 | 132.2 |
| stork observed roost | 94.7 | 247.2 | 364.8 |
| stork **reported reach** | 62.8 | 115.0 | 164.5 |

The modelled roost chain is still 3–4× narrower than the observed displacement.
Three reasons, none of which we should paper over:

- the daily suitability multiplication concentrates mass on good habitat near
  the wetland, and the renormalisation pulls back the 25–28 % of mass that lands
  on sea or off-map;
- the observed benchmark comes from birds tracked elsewhere — the mallard fit
  contains no Iberian birds at all — in landscapes where moving on is more
  attractive than in a marsh complex like Doñana;
- the "non-migratory" steps still hold some migration, which inflates the
  observed tail, visibly so for the stork.

The ratio **was** written to `conv_days_stats_*.csv` (`ratio_q90`) and drawn in
the figure on every run of the archived chain, so that it stayed visible rather
than being discovered later. The rebuilt chain does neither: no live script
computes `ratio_q90`, and the observed benchmark is not re-measured anywhere in
00-09 (noted 2026-12-28 — a gap, not a decision).
**The model is not tuned to close this gap**, because the benchmark is not clean
enough to tune against.

## What was implemented

| Change | Where |
|---|---|
| per-species step statistics, roost fidelity and the observed benchmark | new `04_kernel_step_stats.R` |
| tail cut at the largest observed non-migratory step (`tail_rule`) | `00_settings.R`, `kernel_radius()` |
| "kept its roost" point mass (`use_roost_fidelity`, `stay_km`) | `kernel_matrix(stay = )` |
| two-level roost/reach chain, benchmark columns and validation panel | `07_species_days.R` |
| same kernel in the random-point sampler, so 08 still measures sampling error only | `06_validate_convolution.R` |
| species limited to those with a fitted kernel, dropped with a warning | `09`, `10` |
| output renamed a reachability envelope throughout | `09`, figures, `decided_steps.md` |

Tail cut-offs now in use: **mallard 278 km/day, black stork 661 km/day** (their
largest observed non-migratory steps), replacing the 99 % quantile.
