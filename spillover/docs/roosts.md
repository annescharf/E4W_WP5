---
output:
  html_document: default
  word_document: default
---
# What a "roost" is in this model

Written 2026-12-22, in answer to four questions: how is a roost defined, how is
"the same roost" told from "a new roost", is the criterion species-specific, and
were nocturnal species inverted?

The short answers, before the detail:

| Question | Answer |
|:--|:--|
| How is a roost defined? | As the **median night position of a day cycle**. We do not define it: it arrives already computed, one row per day cycle, from the kernel developer. We never see a raw GPS fix. |
| Same roost or a new one? | By **distance alone**: consecutive day cycles whose median night positions are < `stay_km` = **500 m** apart count as "stayed". There is no clustering, no site identity, no revisitation logic — nothing in the model knows that a bird returned to a roost it used last week. |
| Species-specific? | **The criterion is not; the result is.** One 500 m threshold for all 191 species, chosen as half a grid cell. The resulting `stay_share` is measured per species (0.21–0.96). |
| Nocturnal species inverted? | **No.** Nothing in the chain treats a nocturnal species differently, and we never asked what was done upstream. Five species of the live Doñana run are nocturnal or crepuscular. This is an open question, not a settled choice — see §5. |

---

## 1. Where the definition comes from — not from us

The dispersal kernels were fitted by the kernel developer from the tracking data,
and what reaches this repository is already summarised. The input is
`spillover/data/kernels/Studies/{Genus_species}/7_migration/3_active_moves_cleaned.csv`:
**one row per day cycle per individual**, carrying

- `x_1`, `y_1` — the **median night position** of that day cycle. This is the
  roost, and the only roost the model has;
- `sl_max`, `sl_median` — the largest and the median distance from that position
  to any *daytime* position of the same cycle;
- `day_cycle_1`, `individual_local_identifier`, `migration_nsd`.

A **day cycle** runs from nautical dawn to the next nautical dawn. If the night
period is shorter than 10 hours, the night is taken as nadir ± 5 h. Each cycle is
split into a day part and a night part, and "the movement is calculated from the
median night position to day locations (for diurnal species)" — the kernel
developer's own wording, in [`kernels/answers_Nina.md`](kernels/answers_Nina.md)
§3. The parenthesis matters, and §5 below is about it.

So the model inherits a definition rather than making one. Two consequences
worth stating plainly:

- **A roost here is a daily summary statistic, not a place.** It is the median of
  the night fixes of one cycle. If a bird used two roosts in one night, `x_1, y_1`
  is a point between them that it may never have occupied.
- **`sl_max` is an excursion radius, not a displacement.** It measures how far the
  bird got from its roost during the day, not where it ended up. This is why the
  chain is built the way it is, and it is the correction of 2026-12-16 recorded
  in [`how_it_works.md`](how_it_works.md) §3 and
  [`kernels/audit.md`](kernels/audit.md).

## 2. Same roost or a new one: one distance, no identity

`04_kernel_step_stats.R` sorts each deployment (file + individual) by day cycle
and takes consecutive pairs that are **exactly one cycle apart** — a gap in a
track never becomes a step. For each pair it computes the great-circle distance
between the two median night positions, and calls it "stayed" when

```
distance < stay_km            stay_km = 0.5 km   (00_settings.R)
```

`stay_share` is the share of pairs that stayed. That is the whole criterion.

What it is **not**:

- not a clustering of positions into named roost sites;
- not a test of whether the bird returned to a roost it used before — a bird that
  alternates between two roosts 2 km apart has `stay_share` ≈ 0 and is treated as
  never keeping a roost, even though it only ever uses two;
- not sensitive to how long it stayed, only to whether consecutive cycles match.

**Where 500 m comes from, and whether it is right.** It was chosen for the
raster, not for the birds: the model grid is 1/120° ~ 0.927 km, so 500 m is the
scale below which a roost move cannot be represented at all. No entry in
`collaboration/decision_log.md` justifies it — it entered the code as an
unrecorded default, and the only stated reason was the inline comment
*"a roost move below this counts as 'stayed' (~half a cell)"*.

It was **tested on 2026-12-22, and it survives the test.** The observed
roost-to-roost displacement does not depend on `stay_km`, so there is an
objective criterion: recompute `stay_share` at each candidate threshold,
re-chain as `check_6` does, and compare the modelled q90 against the observed
one at lags >= 2 — out of sample, because `stay_share` is calibrated on lag 1.
Over the 99 July species, 470 species-lags, the verdict set held fixed:

| `stay_km` | mean `stay_share` | median model/observed q90 | within 2x | typical error (median abs log2 ratio) |
|--:|--:|--:|--:|--:|
| 0.10 km | 0.35 | 1.305 — too wide | 62 % | 0.779 |
| 0.25 km | 0.47 | 1.155 | 64 % | 0.728 |
| **0.50 km** | **0.56** | **0.979** | **63 %** | **0.699** |
| 1.00 km | 0.65 | 0.806 | 61 % | 0.737 |
| 2.00 km | 0.74 | 0.578 — too narrow | 53 % | 0.939 |

Two things follow. **The model is insensitive between about 0.25 and 1 km** —
the typical error is flat at 0.70–0.74 across that band, within the noise of the
comparison — and it degrades clearly outside it: at 100 m the chain comes out
30 % too wide, at 2 km 42 % too narrow. And **500 m happens to sit almost
exactly where the chain matches the data**: a finer sweep puts the perfectly
calibrated value near 0.47 km (ratio 1.039 at 0.45 km, 0.979 at 0.50 km), and
0.50 km also minimises the typical error over 0.35–0.70 km.

So the raster-convenience choice turns out to be the empirically right one, by
luck rather than by design, and it is now a measured default instead of an
asserted one. The sweep is `check_7_stay_km_sensitivity.R`, so it can be re-run
rather than taken on trust. The caveat: this criterion rests on the same roost positions as
the model itself, so a systematic error in the roost *definition* — §5 — would
not show up in it.

**What the number is used for.** `07_species_days.R` mixes the fitted kernel with
a point mass at the origin of exactly this size:

```
K_roost = (1 - stay_share) · K_excursion  +  stay_share · δ(0)
```

Without it the chain spreads about twice as fast as the tracking data does,
because an excursion kernel always moves the bird while a real mallard's roost
moves a median of 40 m in a day. `use_roost_fidelity` turns it off.

## 3. Species-specific, or across species?

Both, in different places, and it is worth being exact:

- **The 500 m threshold is global.** One value for all 191 species, from the
  grid, applied identically to a bittern and a vulture.
- **`stay_share` is per species**, measured by 04 from that species' own pairs.
  Over the 99 species of the July 2025 Doñana run it ranges from 0.15 to 0.98,
  median 0.56 — mallard 0.79, black stork 0.35.
- **The benchmark is per species too.** 04 also writes the observed
  roost-to-roost displacement quantiles at lags 1…`n_days_max`, and
  `check_6_roost_chain.R` tests the modelled chain against them.

The honest criticism of the global threshold is that 500 m means something
different for each species. For a little bittern with a 0.26 km median excursion
it is larger than a typical day's movement, so almost everything counts as
"stayed" (`stay_share` 0.91). For a short-eared owl with a 10.2 km q90 it is a
rounding error. A threshold scaled to each species' own movement — a fraction of
its median excursion, say — would be defensible and has not been tried; the
sweep in §2 varies one global number, not the rule itself.

## 4. How the roost is used in the chain

Two levels per day, which is the reason the roost matters at all:

1. **Roost step** — the roost moves by `K_roost` (mostly not at all), weighted by
   habitat suitability among the cells it can reach;
2. **Reach step** — from the new roost, the excursion kernel gives where the bird
   could have been *during* that day. This is the surface that is written.

So the roost is the thing that is chained from day to day; the excursion is
re-drawn each day and never accumulates. Chaining the excursion instead would be
wrong, because `sl_max` is not a displacement — the bird comes home.

Validation of exactly this, from `check_6_roost_chain.R` on the current
settings: out of sample (lags ≥ 2, 485 species-lags) the median model/observed
q90 ratio is **0.94**, with **64 %** of species-lags within a factor of two. Five
species are flagged `below_grid` — their observed q90 is 0.05–0.49 km, below one
cell, so the grid cannot resolve them either way and they are kept out of the
verdict.

## 5. Nocturnal species: no, and this is a real gap

**Nothing in this repository inverts day and night for any species.** There is no
diurnal/nocturnal flag anywhere in `spillover/`, no per-species switch, and no
branch in 04 or 07 that treats one group differently. Every species is processed
with the same assumption the delivered table embeds: that the **night** position
is the roost and the **day** positions are the excursion.

For a nocturnal bird that is the wrong way round. Its roost is where it spends the
*day*; at night it is out foraging. Applied to such a species the pipeline would:

- take `x_1, y_1` — the median of the *active* night positions — as the "roost",
  so the chained quantity is the centre of the night range rather than a roost;
- measure `sl_max` from that centre to the *daytime* positions, i.e. to where the
  bird actually roosts — which is an offset between two things, not an excursion
  radius;
- compute `stay_share` and the roost-displacement benchmark from the same
  swapped positions, so the validation in §4 would not catch the error: model and
  benchmark are built on the same wrong anchor.

**We do not know whether this happened.** The kernel developer's answer says the
calculation is "from the median night position to day locations *(for diurnal
species)*". That parenthesis can mean either "this is what we do, and it assumes
diurnality" or "this is what we do for diurnal species, and something else for
the others". **It was never followed up.** It is not in
[`kernels/questions.md`](kernels/questions.md), so it was never asked.

### Which species it bites on

Of the 191 species with a kernel, these are nocturnal or strongly crepuscular,
and five of them are in the 99-species July 2025 Doñana run:

| Species | In the July run | `stay_share` | median excursion | q90 excursion |
|:--|:--:|--:|--:|--:|
| *Asio flammeus* (short-eared owl) | yes | 0.66 | 1.53 km | 10.16 km |
| *Bubo bubo* (eagle owl) | yes | 0.70 | 1.35 km | 3.41 km |
| *Gallinago gallinago* (snipe) | yes | 0.74 | 0.37 km | 1.88 km |
| *Ixobrychus minutus* (little bittern) | yes | 0.91 | 0.26 km | 0.58 km |
| *Nycticorax nycticorax* (night heron) | yes | 0.74 | 0.61 km | 8.36 km |
| *Bubo virginianus*, *Calonectris diomedea*, *Puffinus puffinus*, *P. yelkouan*, *Strix varia* | no | — | — | — |

Against the other 94 species of the run — median `stay_share` 0.55, median
excursion 2.80 km, median q90 12.44 km — the five move less and stay put more.

**That difference is consistent with the swap, but it is not evidence of it.**
Eagle owls are territorial and sedentary, little bitterns skulk in a reedbed, and
snipe feed in the marsh they sleep in. Small movements are exactly what their
ecology predicts. With five species, confounded by genuine biology, the
comparison can only motivate the question — it cannot answer it.

### How much it would matter

Measured on the July Doñana community: the five hold **3.6 %** of the `step1`
weight and **2.4 %** of the `ap` weight. Four of them carry no `ap` weight at all
(no eBird abundance or no prevalence); the only nocturnal species that is a
material contributor to step 2 is **the night heron**, which is 8th of the 29
species that carry weight.

So this is not a result-changing error at Doñana today. It is a correctness
question that will matter more at a wetland where night herons, bitterns or
owls are abundant, and it should be settled before the deliverable claims the
kernels are species-appropriate.

### What should be asked

1. For which species was the night/day split applied as described, and was any
   species treated as nocturnal?
2. Is there a diurnality classification behind `3_active_moves_cleaned.csv`, or
   was one rule applied to all 191?
3. If one rule was applied to all: can the affected species be refitted with the
   periods swapped, or should they be dropped from the community and named as a
   limitation?

Recorded as open question **3.14** in [`open_questions.md`](open_questions.md).
Until it is answered the code does nothing special for them — they run with the
same assumption as every other species, which is stated here rather than hidden.

---

## Where each fact lives

| Fact | File |
|:--|:--|
| the roost definition, as given by the kernel developer | [`kernels/answers_Nina.md`](kernels/answers_Nina.md) §1–3 |
| what the answers do and do not settle | [`kernels/audit.md`](kernels/audit.md) |
| `stay_km`, `use_roost_fidelity` | `../scripts/00_settings.R` |
| `stay_share` and the displacement benchmark | `../scripts/04_kernel_step_stats.R` |
| the two-level roost/reach chain | `../scripts/07_species_days.R`, [`how_it_works.md`](how_it_works.md) §3 |
| the chain checked against observed displacement | `../scripts/check_6_roost_chain.R`, [`validation.md`](validation.md) |
