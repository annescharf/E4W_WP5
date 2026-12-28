---
output:
  html_document: default
  word_document: default
---
# Where each day starts from

Written 2026-12-23, from the question asked twice: *"if in day 1 the starting
point is one pixel, where is the starting point on day 2, and 3 and so on?"* and
*"explain me where you start from on day 2, and day 3 the kernels when starting
on day 1 from 1 pixel. give me the same explanation for the wetland approach
(check_11)."*

**One job for this file**: the day-0 start surface, and what every later day is
convolved from. *Why* the chain is built this way is
[`how_it_works.md`](how_it_works.md) §3 and §4; what a roost is and how "stayed"
is decided is [`roosts.md`](roosts.md); what is still undecided about the start
is [`open_questions.md`](open_questions.md) 1.5, 1.3 and 7.7.

---

## 1. Two surfaces a day, and only one of them is chained

Each species has two kernels, built once per run:

| | what it is |
|:--|:--|
| `K_roost` | the fitted excursion kernel mixed with a point mass at the origin: `(1 − stay)·K + stay·δ₀`. `stay` is the measured chance that the bird keeps last night's roost (04, per species; *Tetrax tetrax* 0.791) |
| `K_move` | the plain excursion kernel — `K_roost` with that point mass taken back out, recovered algebraically rather than built a second time |

The day then has two steps:

```
roost_d = roost_(d-1) ⊛ K_roost     ← where it sleeps at the end of day d
                                      THIS is what day d+1 is convolved from
reach_d = roost_d     ⊛ K_move      ← the map of day d, and a dead end
```

So **day 1 starts from `roost₀` (the start surface), day 2 from `roost₁`, day 3
from `roost₂`** — never from the previous day's map. The reach surface is a
read-out: nothing is ever convolved from it.

**Why.** The fitted distance is an excursion radius from the night roost, not a
displacement — a bird that flies 15 km to feed and comes home is recorded as a
15 km step but has not moved. Chaining the reach would treat every commute as a
relocation, start each day one excursion too far out, and make the roost itself
random-walk at foraging speed. In 07 a single-level version was tried first and
fitted four times worse (`how_it_works.md` §4).

One step, in full: convolve on a grid grown by the kernel half-width →
normalise to 1 → drop cells below `min_p` (1e-12) → trim → normalise again.
In **07** the roost step is additionally weighted by the habitat suitability map
and masked to the cells where it is defined (`suit_step = "roost"`). In
**check_10 / check_11** there is no suitability and therefore no land mask at
all: those surfaces are the kernel alone, and probability sits on the sea if
that is where the kernel puts it.

---

## 2. Day 0: the three start surfaces

Only `roost₀` differs between the three. From day 1 on the machinery above is
identical.

| | start surface `roost₀` | how a cell is weighted |
|:--|:--|:--|
| **07** (the model) | the **wet cells of the outbreak Ramsar site** on the 1 km grid — at Doñana 209 cells, in 46 disconnected patches | by its wet area (`start_weight = "wet_area"`), normalised to sum to 1 |
| **check_10** | **one pixel**: the single cell holding the `--start=lon,lat` coordinate | probability 1 in that cell |
| **check_11** | **one wetland**: every cell of the connected check_8 water patch the coordinate falls in (at the point below, patch 400 — 15 cells, 10 km²). `--whole-site` uses 03's Ramsar wet cells instead, which is what 07 convolves | by wet area, normalised to sum to 1 — the same rule as 07 |

A cell counts as wet at ≥ 10 % wet share, from PROBA/CGLS 2019, and cells not
touching land are dropped (`how_it_works.md` §2; the thresholds themselves are
open question 7.7). That a wetland is **any contiguous wet area**, Ramsar or
not, was decided on 2026-12-23; 03 and 07 still start from Ramsar wet cells, and
that gap is open question 1.5.

---

## 3. What day 2 and day 3 actually start from

Measured 2026-12-23 at Doñana, start (−6.3033, 36.9445), *Tetrax tetrax*
(lognormal kernel, window 15 km, roost fidelity 0.791), **kernel only — no
habitat**, so these are not the model's surfaces.

**From one pixel** (check_10):

| day | starts from | that surface holds 90 % within | the day's map (reach) holds 90 % within |
|:--|:--|:--|:--|
| 1 | `roost₀`, one cell, p = 1 | — | 1.7 km |
| 2 | `roost₁` | 741 m | 1.9 km |
| 3 | `roost₂` | 928 m | 2.0 km |
| — | `roost₃` (the window ends) | 1.2 km | — |

**From the wetland** (check_11, patch 400, 15 cells):

| day | starts from | 90 % within | the day's map (reach) |
|:--|:--|:--|:--|
| 1 | `roost₀`, the 15 patch cells | — (the patch itself) | 3.6 km |
| 2 | `roost₁` | 3.5 km | 3.6 km |
| 3 | `roost₂` | 3.5 km | 3.8 km |

Two things to read out of this:

- **The roost creeps, the reach jumps.** 79 % of the mass stays put every night,
  so the roost surface grows slowly (741 m → 928 m → 1.2 km), while every day's
  map is one excursion wider than the roost that produced it (1.7 km against
  741 m on day 1). That gap is the day's foraging, and it does not accumulate —
  which is exactly what chaining the reach would make it do.
- **A wetland start is its own size for a long while.** The first days are
  dominated by the patch, not by the kernel: 3.5 km is mostly just covering the
  10 km² of water. The ratio of the wetland run to the one-pixel run falls
  2.04 → 1.92 → 1.89 over the three days, and it approaches 1 only when the
  kernel outgrows the wetland — slowly for a species like this one, within a day
  for a wide-ranging bird. `check_11 --compare` prints that ratio.

For orientation, the same species in **07** (with habitat, started from the 209
Doñana wet cells, one-species test run of 2026-12-23): roost 90 % 0.74 / 0.74 /
0.74 / 0.93 km on days 1–4, reach 90 % 0.93 / 0.93 / 1.19 / 1.19 km. Narrower
than the kernel-only runs above, because the suitability map pulls the roost
back onto the marshes.

---

## 4. Where to see it, and what is on disk

Per species, each day writes three kinds of raster:

| file | what it is |
|:--|:--|
| `*_start.tif` (checks) / the start surface of 07 | `roost₀` |
| `*_roost{d}.tif` / `roost_{species}_…_day{d}.tif` (07) | `roost_d` — **what day d+1 starts from** |
| `*_day{d}.tif` / `conv_{species}_…_day{d}.tif` (07) | `reach_d` — the map of day d |

The figure `*_daystart_{species}_…png` of check_10 and check_11 draws exactly
this, as **one column per day and three rows** (rebuilt 2026-12-23 because the
first version was not understandable):

1. **the chain** — `roost₀ → roost₁ → roost₂ …` on one shared window;
2. **what each roost produces** — `reach_d` directly under the `roost_d` that
   made it, marked a dead end;
3. **the same roosts, zoomed** — one shared zoom window, with that day's reach
   90 % ring in cyan on top of the roost, which is the one place where "one
   excursion wider" is visible rather than asserted.

---

## 5. What this file does not settle

| | |
|:--|:--|
| 1.5 | a run still starts from the Ramsar wet cells, although a wetland is now any contiguous wet area |
| 1.3 | the start weight is wet area; equal weight or bird abundance were never decided against |
| 7.7 | the 10 % wet share, the 50 % Ramsar cover and "land only" are assistant defaults |
| 3.8 | the bird starts at the **centre** of its start cell, not at a random point in it, which overstates day-1 self-retention (0.894 of the mass in the centre cell for *Tetrax tetrax*) |
| 7.1 | the roost is moved with the **excursion** kernel, because that is the distribution that was fitted; the measured roost-to-roost displacement exists (04) and is not used |
