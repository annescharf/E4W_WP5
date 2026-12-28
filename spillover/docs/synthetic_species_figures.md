# The eight synthetic birds, and the figures they produced

**Self-contained.** Everything needed to read the figures is in this one
document: what the invented birds are and why they exist, what each figure
shows, and every word written on the figures repeated here as text. The figures
are wide and their captions are set at 7 pt, so on a screen or a printed page
they are mostly unreadable; the quoted blocks below are the same text at a size
that can be read.

Written 2026-12-24 (as `synthetic_species.md`, which remains as the short
lay-only version), extended 2026-12-25 with the *medium step* pair, merged with
the figure walkthrough 2026-12-26.

- Scripts: [`../scripts/side_synthetic_kernels.R`](../scripts/side_synthetic_kernels.R)
  draws the birds, [`../scripts/side_check_convolution.R`](../scripts/side_check_convolution.R)
  runs them through the model and makes these figures.
- Figures: `spillover/results/checks/convolution_synthetic/origin_0_0/`
- Run: 5 days, start at the origin (0, 0), 0.93 × 0.93 km cells, kernel only.
  **52 checks passed, 0 failed, 12 not resolvable on this grid.**

> `results/` is gitignored. The images below display when the folder is present
> on the machine; a clone without it will show broken links. Re-create them with
> `Rscript spillover/scripts/side_check_convolution.R`.

---

## Why invent birds at all

The model spreads a virus outward from one wetland pixel by repeatedly smearing
a probability map with a bird's **daily movement kernel** — one day's smear,
then another, for as many days as the bird stays infectious.

Before trusting that machinery on real species, we need to know it behaves
sensibly. Real birds are a poor test: each one mixes several traits at once, and
when a result looks odd you cannot tell which trait caused it. So we drew eight
birds whose traits we *chose*, turning two dials to their extremes and taking
every combination. If the model does something strange, we know exactly which
dial did it.

**None of these birds exist.** The genus *Synthavis* is made up. They are
deliberately a little unnatural — a real bird that flies 150 km a day does not
also return to the same bush every night — because the point is to isolate
causes, not to be realistic.

---

## The two dials

### Dial 1 — how far it goes in a day

Not one number but two, because "how far" has two independent meanings:

- **the typical day** (the median step). Is an ordinary day 100 metres or
  100 kilometres?
- **how much days vary** (the spread, `sdlog`). Are all days alike, or is one
  day in a hundred wildly longer than the rest?

These give **four** settings rather than two, and the last is the interesting
one:

The two columns are independent, and the table below crosses them. Read each
row as "an ordinary day is *this* long, and the rare day is *this many times*
longer" — the **variation** column never describes the distance beside it.

| setting | an ordinary day | how much days vary (`sdlog`) | longest of 3 000 bird-days ÷ ordinary day | longest day | what it looks like |
|:--|--:|:--|--:|--:|:--|
| **short step** | 0.15 km | small (0.5) | 5 × | 0.7 km | pottering about in the same field, every day |
| **medium step** | 3.3 km | small (0.5) | 6 × | 20 km | a few kilometres a day — the ordinary bird |
| **long step** | 147 km | small (0.4) | 4 × | 596 km | a long commute, reliably, every single day |
| **heavy tail** | 0.43 km | **enormous (2.4)** | **1172 ×** | 506 km | sits still almost always, then once in a while crosses a country |

*(Every column is measured on the drawn data of the `-vagans` member of each
pair — `step_q50` and `step_max` in
`spillover/results/kernels/kernels_synthetic_ranges.csv` — so the row is
internally consistent. The `-fidelis` twin differs only by the random draw:
1182 × instead of 1172 ×, an ordinary day of 0.40 km instead of 0.43.
"3 000 bird-days" is 20 individuals followed for 150 days each, not 3 000
consecutive days.)*

So the heavy-tailed bird's *ordinary* day really is 0.43 km — shorter than one
grid cell. What is enormous is the gap between that and its longest day, which
is about the same 500 km the long-stepper covers **every** day.

**Medium step is the typical real bird**, not a compromise: 3.243 km is the
median typical daily step across all 191 tracked species. It exists mainly
because the short-step pair is *too* small for the model to draw — see caveat 3
— and at 3.5 grid cells this pair is the one where the second dial can actually
be seen working.

The **heavy tail is not a long step**. Its ordinary day is about the same as the
short-stepper's — a few hundred metres. What differs is the rare day: its
longest observed day is **1172 times** its typical day, where the long-stepper's
is only 4 times. Both end up reaching roughly 500–600 km at the extreme, by
completely opposite routes: one goes far *every day*, the other goes far *almost
never*.

This matters for disease more than it might seem. To seed a new outbreak you
need **one** bird to make **one** long flight. A species can therefore be
dangerous while every summary number says it barely moves.

### Dial 2 — whether it sleeps in the same place

- **roost fidelity 1** — always home to the same roost. It may travel far during
  the day, but it is always back by nightfall, so it never *relocates*.
- **roost fidelity 0** — a new roost every night. Each day's travel starts from
  where the last one ended.

This is the dial that decides whether distance **accumulates**. A faithful bird
makes the same round trip over and over; a wandering one keeps going.

Both extremes are real. Of the 191 tracked species, *Calonectris diomedea* sits
at **0.00** and *Tragopan satyra* at **0.99**; the middling species is at 0.54.

---

## The eight at a glance

Reach radius = the radius around the start pixel holding that share of the
probability, on that day. "Reach" = where the bird could be *during* the day.

| species | nickname | case | typical day | sdlog | same roost? | reach q90 day 1 | reach q90 day 5 | cells day 5 |
|---|---|---|---|---|---|---|---|---|
| *S. brevifidelis* | the resident | short step, always the same roost | 0.15 km | 0.5 | yes | 0.00 km | 0.00 km | 29 |
| *S. brevivagans* | the drifter | short step, never the same roost | 0.15 km | 0.5 | no | 0.00 km | 0.00 km | 89 |
| *S. mediofidelis* | the ordinary commuter | medium step, always the same roost | 3.2 km | 0.5 | yes | 6.52 km | 6.52 km | 1 049 |
| *S. mediovagans* | the ordinary wanderer | medium step, never the same roost | 3.3 km | 0.5 | no | 9.26 km | 16.01 km | 12 085 |
| *S. caudafidelis* | the occasional wanderer, home by dark | heavy tail, always the same roost | 0.40 km | 2.4 | yes | 5.92 km | 5.92 km | 348 061 |
| *S. caudavagans* | the occasional wanderer that keeps going | heavy tail, never the same roost | 0.43 km | 2.4 | no | 12.93 km | 38.23 km | 1 516 805 |
| *S. longifidelis* | the commuter | long step, always the same roost | 149 km | 0.4 | yes | 248.62 km | 248.62 km | 819 120 |
| *S. longivagans* | the traveller | long step, never the same roost | 147 km | 0.4 | no | 355.05 km | 627.90 km | 8 436 289 |

Read the last three columns together and the second dial jumps out: **every
`-fidelis` is frozen, every `-vagans` grows.** That is not a coincidence or a
result, it is the definition — a bird that sleeps in the same place every night
repeats the same day forever. (It is also one of the closed-form checks: day 5
equals day 1 *exactly*, to the last bit.) The *cauda* pair adds the third
lesson: a small typical day with a heavy tail covers far more ground than its
median suggests.

---

## How they compare with real birds

The dials were set from measurements over all 191 tracked species, so the
extremes are real extremes rather than invented ones:

| the made-up bird | the real bird it is copied from | |
|:--|:--|:--|
| long step | *Fulmarus glacialis* | typical day 147.2 km, barely varies (spread 3.4) |
| heavy tail | *Gallinago gallinago* | typical day 0.37 km, but 1 day in 1000 exceeds 720 km — spread **1926**, the largest of all 191 |
| medium step | **the median of all 191** | typical day 3.243 km — half the tracked species are slower, half faster |
| short step | *Centropus grillii* | typical day 0.145 km, and even its rarest day only 1.2 km |
| fidelity 0 | *Calonectris diomedea* | never reuses a roost |
| fidelity 1 | *Tragopan satyra* | reuses it 99.3 % of nights |

Two cautions on that table. **"Spread" means two different things** in this
document: `sdlog` in the dial table above, and the ratio q999 ÷ q50 here, which
is what `04_kernel_steps.R` reports as `spread_q999_q50`. They are not
comparable numbers — *Fulmarus*' spread of 3.4 corresponds to an sdlog of 0.40,
and *Gallinago*'s 1926 to an sdlog of 2.45, which are the values the synthetic
birds were actually given. **And "copied from" is loose for the heavy-tail
row**: only the spread came from *Gallinago*. Its median was taken from
*Centropus grillii*, the same as the short pair. That the drawn median
(0.43 km) lands near *Gallinago*'s real 0.37 km is a coincidence of the
truncation described in caveat 2, not a design choice.

---

## How to read any of the eight map figures

Each figure is one species, ten panels.

| element | meaning |
|---|---|
| **columns** | day 1 … day 5. Each panel is that day on its own, **not** a running total. |
| **top row** | `ROOST — where it sleeps at the END of that day — the next day is built from this` |
| **bottom row** | `REACH — where it can be DURING that day — a read-out: nothing is built from this` |
| **colour legend** | `chance the bird is in this 1 km cell` — log scale, shared by both rows and all five days of that species, so the panels are comparable with each other. It is **not** shared between species. |
| **grey** | no data: probability below 1 in 10^12 per cell, dropped. Not land, not sea. |
| **red cross** | the detection pixel at the origin, drawn in the **day-1 column only** — once in the roost row and once in the reach row, so two crosses per figure. |
| **scale bar** | just below each panel, at the left. The windows differ enormously between species — about **7 km** across for *brevifidelis*, about **3 000 km** for *longivagans* — so the bar, not the panel size, tells you how big the picture is. |

Two rows because the fitted distance is an **excursion radius from the night
roost, not a displacement**: a bird that flies 15 km to feed and comes home is
recorded as a 15 km step but has not moved. So the roost row carries the state
from day to day, and the reach row is a daily read-out and a dead end.

Numbers on the figures are **rounded** for reading at a glance; the exact values
are in `chain_stats.csv` and `synthetic_kernel_truth.csv`.

### Why the centre is pale

In several figures the cell the bird started in is *lighter* than a ring around
it — faintly in *mediofidelis* (one pale cell inside a dark core), unmistakably
in *longifidelis* (a pale hole about 27 km across) and in the day-1 roost map of
*longivagans*. This is not an artefact and not a missing value.

The kernel gives a distribution over the **distance** flown, and that
probability is then shared out over all the cells at that distance. The number
of cells at distance r grows with r, so the probability *per cell* is the step
density divided by the circumference, and it peaks not at the median step but
at roughly `exp(meanlog − 2·sdlog²)`. For *mediofidelis* that is about 1.9 km,
which is exactly where its darkest ring sits. At r = 0 there is almost no area
and almost no step density, so the start cell is poor on both counts.

Put plainly: a bird that typically flies 3 km is *unlikely to be found exactly
where it took off*, and the more reliable its daily distance, the emptier the
middle. That is why the effect is dramatic for *longifidelis*, whose 149 km
commute barely varies, and invisible for the short-stepped species, whose whole
kernel is smaller than one cell.

### Rough edges in the figures themselves

Not errors in the model, but things a reader notices first:

- **The x-axis labels collide at every panel boundary**, rendering as
  `0.03°E0.03°W` or `15°E15°W`. Use the scale bar rather than the axis.
- **Grey has no swatch in the colour legend.** The legend shows only the
  continuous bar; that grey means "dropped, below 1 in 10^12" is said in the
  caption but not in the key.
- **The scale bar is drawn just below each panel**, not inside it.

---

## Synthavis brevifidelis — "the resident"

![chain_maps_Synthavis_brevifidelis](../results/checks/convolution_synthetic/origin_0_0/chain_maps_Synthavis_brevifidelis.png)

**In plain words.** Potters a few hundred metres around one bush and comes home
every night. Over five days **99 % of its probability never leaves the start
cell** — 0.990 of it, to be exact. The rest is not negligible at the edge: each
of the four neighbouring cells holds **0.0024** (about 1 in 400), and only
beyond them does the probability fall away steeply.
**The null case**: if the model ever shows this bird spreading anything,
something is broken.

**Top legend (title and subtitle), verbatim**

```
Synthavis brevifidelis
short step, always the same roost
median step 0.15 km, sdlog 0.5 (narrow tail); roost fidelity 1 - the same roost every night
lognormal kernel, tail cut 2.8 km, cell 0.93 x 0.93 km - the roost never moves, so every day's reach map is the same
```

**Bottom legend (caption), verbatim**

```
Red cross (DAY 1 PANEL ONLY) = the detection pixel at the ORIGIN (0, 0), where day 1 began.
On later days the bird no longer STARTS there: day d begins from day d-1's roost map (the panel above), which is why the cross is drawn on day 1 only. Distances in chain_stats.csv are all measured from it.
Synthetic species. Kernel only - no habitat and no land mask.
Grey is no data (below 1 in 10^12 per cell, dropped), not land or sea.
Each panel sums to 1: it is where the bird is THAT day, not where it has been by then.
Numbers above are rounded for quick reading and visual comparison; the exact values are in chain_stats.csv and synthetic_kernel_truth.csv.
```

**What the figure shows.** Nothing changes, and that is the point. The roost is
one cell on all five days; the reach is the same 29-cell blob every day. This is
the degenerate corner of the model, and it is the species that proves the chain
does not drift when it should not.

---

## Synthavis brevivagans — "the drifter"

![chain_maps_Synthavis_brevivagans](../results/checks/convolution_synthetic/origin_0_0/chain_maps_Synthavis_brevivagans.png)

**In plain words.** Moves as little as the resident, but each night sleeps
wherever it ended up. It creeps outward — after five days its 99 % radius is
still under a kilometre. Shows that *the slow accumulation works at all*, which
is easy to lose in rounding.

**Top legend (title and subtitle), verbatim**

```
Synthavis brevivagans
short step, never the same roost
median step 0.15 km, sdlog 0.5 (narrow tail); roost fidelity 0 - a new roost every night
lognormal kernel, tail cut 2.8 km, cell 0.93 x 0.93 km
```

**Bottom legend (caption), verbatim**

```
Red cross (DAY 1 PANEL ONLY) = the detection pixel at the ORIGIN (0, 0), where day 1 began.
On later days the bird no longer STARTS there: day d begins from day d-1's roost map (the panel above), which is why the cross is drawn on day 1 only. Distances in chain_stats.csv are all measured from it.
Synthetic species. Kernel only - no habitat and no land mask.
Grey is no data (below 1 in 10^12 per cell, dropped), not land or sea.
Each panel sums to 1: it is where the bird is THAT day, not where it has been by then.
This bird DOES change roost every night, but 99 % of those moves land in the SAME 1 km cell (median step 0.15 km against a 0.93 km cell), so the roost row hardly changes. The change is real and smaller than a pixel: the grid cannot show it.
Note: only 1 % of this species' own kernel clears the 0.5 km roost threshold, so its roost moves pile up just above it - about one grid cell a night. That is the threshold, not a behaviour.
Numbers above are rounded for quick reading and visual comparison; the exact values are in chain_stats.csv and synthetic_kernel_truth.csv.
```

> The last caption line is an artefact of our own definition, not a bird:
> "never the same roost" was imposed by requiring each roost move to clear
> 0.5 km, and only 1 % of this species' own kernel does. Its roost moves
> therefore pile up just above the threshold — about one grid cell a night.
> That is the threshold talking, not behaviour.

**What the figure shows.** *Statistically* almost identical to *brevifidelis* —
both report a reach q90 of 0.00 km on every day, and 94.5 % of the roost mass is
still in the start cell on day 5. *Visually* the two figures are not alike at
all: on the log colour scale this roost row is a blob some nine cells across on
day 1 that grows visibly every day, against *brevifidelis*' single unchanging
cell. The two figures also use different windows and different colour ranges
(top of the scale 1 in 10 here, 1 in 1 there), so they cannot be compared by eye
without reading both legends.

That gap between the statistics and the picture is the lesson. The creep is
real — 61 cells on day 1, 89 on day 5, and the surface keeps spreading — but all
of it happens **inside the start pixel's own neighbourhood**, so every
distance summary rounds to zero while the map looks busy. The *medio* pair was
added precisely so that the same contrast could be seen at a scale where the
numbers and the picture agree.

---

## Synthavis mediofidelis — "the ordinary commuter"

![chain_maps_Synthavis_mediofidelis](../results/checks/convolution_synthetic/origin_0_0/chain_maps_Synthavis_mediofidelis.png)

**In plain words.** A few kilometres out and back each day, same roost every
night. Its map is **identical on all five days** — 6.5 km, over and over. The
plainest picture in the set of what roost fidelity does: real movement, no
spread.

**Top legend (title and subtitle), verbatim**

```
Synthavis mediofidelis
medium step, always the same roost
median step 3.2 km, sdlog 0.5 (narrow tail); roost fidelity 1 - the same roost every night
lognormal kernel, tail cut 17 km, cell 0.93 x 0.93 km - the roost never moves, so every day's reach map is the same
```

**Bottom legend (caption), verbatim**

```
Red cross (DAY 1 PANEL ONLY) = the detection pixel at the ORIGIN (0, 0), where day 1 began.
On later days the bird no longer STARTS there: day d begins from day d-1's roost map (the panel above), which is why the cross is drawn on day 1 only. Distances in chain_stats.csv are all measured from it.
Synthetic species. Kernel only - no habitat and no land mask.
Grey is no data (below 1 in 10^12 per cell, dropped), not land or sea.
Each panel sums to 1: it is where the bird is THAT day, not where it has been by then.
Numbers above are rounded for quick reading and visual comparison; the exact values are in chain_stats.csv and synthetic_kernel_truth.csv.
```

**What the figure shows.** The clearest picture of the two-row logic in the whole
set. The roost row is a single black cell — black is the
high-probability end of this palette — on all five days; the reach row is a
disc about 17 km in radius, identical on all five days — and its **darkest part
is a narrow ring about 2 km out, not the centre**: the origin cell itself is
visibly lighter (3.9e-4 against 1.7e-2 at the peak, a 44-fold difference). See
"why the centre is pale" below. Daily movement without relocation: the bird covers
ground and returns, so the virus is carried out and brought back, day after day,
to the same pixel.

---

## Synthavis mediovagans — "the ordinary wanderer"

![chain_maps_Synthavis_mediovagans](../results/checks/convolution_synthetic/origin_0_0/chain_maps_Synthavis_mediovagans.png)

**In plain words.** The same few kilometres, but it sleeps where it lands. Its
map grows visibly every single day: 9.3 → 11.3 → 13.1 → 14.7 → 16.0 km, over
4 125 to 12 085 cells. **This is the pair to look at first.** Both birds move the
same amount; only one of them spreads anything, and here you can finally see it,
because the step is larger than the pixel.

**Top legend (title and subtitle), verbatim**

```
Synthavis mediovagans
medium step, never the same roost
median step 3.3 km, sdlog 0.5 (narrow tail); roost fidelity 0 - a new roost every night
lognormal kernel, tail cut 17 km, cell 0.93 x 0.93 km
```

**Bottom legend (caption), verbatim**

```
Red cross (DAY 1 PANEL ONLY) = the detection pixel at the ORIGIN (0, 0), where day 1 began.
On later days the bird no longer STARTS there: day d begins from day d-1's roost map (the panel above), which is why the cross is drawn on day 1 only. Distances in chain_stats.csv are all measured from it.
Synthetic species. Kernel only - no habitat and no land mask.
Grey is no data (below 1 in 10^12 per cell, dropped), not land or sea.
Each panel sums to 1: it is where the bird is THAT day, not where it has been by then.
Numbers above are rounded for quick reading and visual comparison; the exact values are in chain_stats.csv and synthetic_kernel_truth.csv.
```

**What the figure shows.** The random walk, visible at last. The roost blob
spreads from a point to 6.5 km (q90) by day 1 and to 14.7 km by day 5, and the
reach blob is always one excursion wider than the roost blob beneath it. The
surface covers 4 125 cells on day 1 and 12 085 on day 5 — roughly a tripling,
not a five-fold increase. The reason is that the reach of day d is the
**(d+1)-fold** convolution, not the d-fold one: the roost has been smeared d
times and the read-out adds one more. Going from day 1 to day 5 therefore goes
from 2 to 6 smears, a factor of 3 in area and √3 = 1.73 in radius — and the q90
duly goes 9.26 → 16.01 km, which is 1.73 ×. Compare the day-5 panel with *mediofidelis*' day-5 panel: same kernel,
same daily distance, and the only difference is whether the bird goes home.

---

## Synthavis caudafidelis — "the occasional wanderer, home by dark"

![chain_maps_Synthavis_caudafidelis](../results/checks/convolution_synthetic/origin_0_0/chain_maps_Synthavis_caudafidelis.png)

**In plain words.** Almost always within half a kilometre, but once in a long
while makes a flight of hundreds of kilometres — and is still back at the same
roost. Its 90 % radius is a mere 5.9 km while its 99 % radius is **64.5 km**:
the bulk stays put and the tail runs away. The most useful species in the set,
because it is the one where a single summary number is most misleading.

**Top legend (title and subtitle), verbatim**

```
Synthavis caudafidelis
heavy tail, always the same roost
median step 0.40 km, sdlog 2.4 (heavy tail); roost fidelity 1 - the same roost every night
lognormal kernel, tail cut 308 km, cell 0.93 x 0.93 km - the roost never moves, so every day's reach map is the same
```

**Bottom legend (caption), verbatim**

```
Red cross (DAY 1 PANEL ONLY) = the detection pixel at the ORIGIN (0, 0), where day 1 began.
On later days the bird no longer STARTS there: day d begins from day d-1's roost map (the panel above), which is why the cross is drawn on day 1 only. Distances in chain_stats.csv are all measured from it.
Synthetic species. Kernel only - no habitat and no land mask.
Grey is no data (below 1 in 10^12 per cell, dropped), not land or sea.
Each panel sums to 1: it is where the bird is THAT day, not where it has been by then.
ROOST row looks empty: it is not. The roost never moves, so ALL the probability sits in the single cell at the cross - too small to see at this scale.
Numbers above are rounded for quick reading and visual comparison; the exact values are in chain_stats.csv and synthetic_kernel_truth.csv.
```

**What the figure shows.** The difference between a *long step* and a *long
tail*. The typical day is 400 m — shorter than one grid cell — yet the reach
surface covers 348 061 cells and its q99 radius is 64 km, because one day in a
hundred this bird goes a very long way. The roost row looks blank: it is not,
all the probability is in the single cell at the cross, which is invisible in a
window hundreds of kilometres wide. That is what the sixth caption line says.

---

## Synthavis caudavagans — "the occasional wanderer that keeps going"

![chain_maps_Synthavis_caudavagans](../results/checks/convolution_synthetic/origin_0_0/chain_maps_Synthavis_caudavagans.png)

**In plain words.** The same rare long flights, but it never comes back. The
rare jumps compound: reach q90 goes 12.9 → 38.2 km over five days, and the 99 %
radius reaches 189.9 km. This is the shape most likely to matter for spillover —
unremarkable most days, and occasionally a long way from home for good.

**Top legend (title and subtitle), verbatim**

```
Synthavis caudavagans
heavy tail, never the same roost
median step 0.43 km, sdlog 2.4 (heavy tail); roost fidelity 0 - a new roost every night
lognormal kernel, tail cut 381 km, cell 0.93 x 0.93 km
```

**Bottom legend (caption), verbatim**

```
Red cross (DAY 1 PANEL ONLY) = the detection pixel at the ORIGIN (0, 0), where day 1 began.
On later days the bird no longer STARTS there: day d begins from day d-1's roost map (the panel above), which is why the cross is drawn on day 1 only. Distances in chain_stats.csv are all measured from it.
Synthetic species. Kernel only - no habitat and no land mask.
Grey is no data (below 1 in 10^12 per cell, dropped), not land or sea.
Each panel sums to 1: it is where the bird is THAT day, not where it has been by then.
This bird DOES change roost every night, but 54 % of those moves land in the SAME 1 km cell (median step 0.43 km against a 0.93 km cell), so the roost row hardly changes. The change is real and smaller than a pixel: the grid cannot show it.
Numbers above are rounded for quick reading and visual comparison; the exact values are in chain_stats.csv and synthetic_kernel_truth.csv.
```

**What the figure shows.** Epidemiologically the most interesting of the eight.
Half the nights the bird does not leave its pixel — hence the caption's 54 % —
but the rare long night compounds: the q99 reach radius goes from 100 km on day
1 to 190 km on day 5, and the surface grows from 1.1 to 1.5 million cells. Most
of the probability stays near home while a thin, far-flung film of it spreads
out. A median or even a q90 summary would miss this entirely; the long-distance
risk lives in the q99.

---

## Synthavis longifidelis — "the commuter"

![chain_maps_Synthavis_longifidelis](../results/checks/convolution_synthetic/origin_0_0/chain_maps_Synthavis_longifidelis.png)

**In plain words.** Covers 149 km on an ordinary day and returns to the same
roost each night. Every day's map is **identical** — 248.6 km, day 1 through day
5. It ranges hugely and spreads nothing new, which is the cleanest possible
demonstration that reach and spread are different things.

**Top legend (title and subtitle), verbatim**

```
Synthavis longifidelis
long step, always the same roost
median step 149 km, sdlog 0.4 (narrow tail); roost fidelity 1 - the same roost every night
lognormal kernel, tail cut 473 km, cell 0.93 x 0.93 km - the roost never moves, so every day's reach map is the same
```

**Bottom legend (caption), verbatim**

```
Red cross (DAY 1 PANEL ONLY) = the detection pixel at the ORIGIN (0, 0), where day 1 began.
On later days the bird no longer STARTS there: day d begins from day d-1's roost map (the panel above), which is why the cross is drawn on day 1 only. Distances in chain_stats.csv are all measured from it.
Synthetic species. Kernel only - no habitat and no land mask.
Grey is no data (below 1 in 10^12 per cell, dropped), not land or sea.
Each panel sums to 1: it is where the bird is THAT day, not where it has been by then.
ROOST row looks empty: it is not. The roost never moves, so ALL the probability sits in the single cell at the cross - too small to see at this scale.
Numbers above are rounded for quick reading and visual comparison; the exact values are in chain_stats.csv and synthetic_kernel_truth.csv.
```

**What the figure shows.** An enormous doughnut, identical on all five days,
with an empty-looking roost row above it. Three different radii get called "the
size" of it, so to be precise: the pale **hole** in the middle is about 27 km
across, the **brightest ring** sits at about 110 km, and the **q50** — the
radius enclosing half the probability, which is the number in `chain_stats.csv`
— is 148 km. The hole is real: a bird whose typical excursion is 149 km with a narrow spread is rarely
*near* its roost during the day. Note the scale bar: each panel is about 900 km
across, wider than Germany is tall.

---

## Synthavis longivagans — "the traveller"

![chain_maps_Synthavis_longivagans](../results/checks/convolution_synthetic/origin_0_0/chain_maps_Synthavis_longivagans.png)

**In plain words.** 147 km a day, never back. The fastest spreader by far:
355 km on day 1, 628 km by day 5, with a 99 % radius of 877 km. The upper bound
on what any bird in this framework can do.

**Top legend (title and subtitle), verbatim**

```
Synthavis longivagans
long step, never the same roost
median step 147 km, sdlog 0.4 (narrow tail); roost fidelity 0 - a new roost every night
lognormal kernel, tail cut 474 km, cell 0.93 x 0.93 km
```

**Bottom legend (caption), verbatim**

```
Red cross (DAY 1 PANEL ONLY) = the detection pixel at the ORIGIN (0, 0), where day 1 began.
On later days the bird no longer STARTS there: day d begins from day d-1's roost map (the panel above), which is why the cross is drawn on day 1 only. Distances in chain_stats.csv are all measured from it.
Synthetic species. Kernel only - no habitat and no land mask.
Grey is no data (below 1 in 10^12 per cell, dropped), not land or sea.
Each panel sums to 1: it is where the bird is THAT day, not where it has been by then.
Numbers above are rounded for quick reading and visual comparison; the exact values are in chain_stats.csv and synthetic_kernel_truth.csv.
```

**What the figure shows.** The upper bound of the whole set: 8.4 million cells
on day 5, a q99 reach radius of 877 km. The day-1 doughnut fills in as the days
pass, because after two or three relocations almost every combination of moves
can land almost anywhere inside the envelope. Both statements are about the
**roost row**; the reach row has no doughnut even on day 1, because it is the
roost of day 1 smeared once more, which fills the hole in.

One detail worth knowing, which is in the raster and **cannot be seen in the
figure**: in the day-1 roost map the origin cell is *empty* — the probability of
being back exactly where you started after one 147 km hop falls below the
1-in-10^12 floor and is dropped — and it reappears only from day 2. At this
window one cell is about a tenth of a pixel, so the picture could not show it
either way.

---

## chain_curves.png — all eight on one figure

![chain_curves](../results/checks/convolution_synthetic/origin_0_0/chain_curves.png)

One panel per species, four lines each, log y-axis, free y scale per panel (so
read the axis, not the slope's steepness, when comparing species).

**Title, verbatim**

```
How far from the start pixel, day by day
```

**Subtitle, verbatim**

```
8 synthetic species, kernel only, start at the origin (0, 0)
Synthavis brevifidelis: median step 0.15 km, sdlog 0.5 (narrow tail); roost fidelity 1 - the same roost every night
Synthavis brevivagans: median step 0.15 km, sdlog 0.5 (narrow tail); roost fidelity 0 - a new roost every night
Synthavis caudafidelis: median step 0.40 km, sdlog 2.4 (heavy tail); roost fidelity 1 - the same roost every night
Synthavis caudavagans: median step 0.43 km, sdlog 2.4 (heavy tail); roost fidelity 0 - a new roost every night
Synthavis longifidelis: median step 149 km, sdlog 0.4 (narrow tail); roost fidelity 1 - the same roost every night
Synthavis longivagans: median step 147 km, sdlog 0.4 (narrow tail); roost fidelity 0 - a new roost every night
Synthavis mediofidelis: median step 3.2 km, sdlog 0.5 (narrow tail); roost fidelity 1 - the same roost every night
Synthavis mediovagans: median step 3.3 km, sdlog 0.5 (narrow tail); roost fidelity 0 - a new roost every night
```

**Caption, verbatim**

```
Distances are radii around the start pixel holding that share of the probability.
0 km is a result, not a missing value: it is drawn at 0.1 km.
A flat roost line at the floor means no relocation this grid can measure: either the species never relocates (stay = 1), or it relocates every night by less than one cell (Synthavis brevivagans, stay = 0).
Numbers in the subtitle are rounded for quick reading and visual comparison; the exact values are in chain_stats.csv and synthetic_kernel_truth.csv.
```

The four lines are `roost q90 (where it sleeps)`, `reach q50`, `reach q90` and
`reach q99`. Read it as: **flat lines = fidelity 1**, **rising lines = fidelity
0**, and the gap between `reach q99` and `reach q50` is how heavy the tail is.

**`brevivagans` is the exception to that rule**, and the figure's third caption
line now says so. All four of its lines are flat although its fidelity is 0,
because every distance it travels is below one cell: three sit on the 0.1 km
floor and `reach q99` is pinned at 0.93 km, one cell, on all five days. It is
flat for the opposite reason to the `-fidelis` species — not because nothing
moves, but because the grid cannot measure what does. (Until 2026-12-26 that
caption line read "A flat roost line at the floor is a species that never
relocates (stay = 1)", which was false for exactly the species it most needed
to explain. The script now works the exception out from the data.)

In the `brevifidelis` panel all four lines lie exactly on top of each other at
the floor, so only one is visible; in `brevivagans`, three of the four do.

---

## What was checked, and what the figures therefore mean

The figures are only worth reading because the chain behind them was verified
against things that can be computed in closed form. From `chain_checks.csv`:

| check | result |
|---|---|
| `stay = 1`: day n reach == day 1 reach | 4 species, difference **0** |
| `stay = 0`: roost day d+1 == reach day d (K_roost *is* K_move) | 16 day-pairs, difference **0** |
| kernel mass == analytic `F_trunc(radius)` | 4 kernels, worst 6.2e-4 |
| convolution quantiles == Monte Carlo of the d-fold sum | 28 comparisons, relative differences **0.01 % to 6.4 %** (median 0.7 %), each inside its own distance-scaled tolerance; 12 more skipped as sub-cell |

**52 passed, 0 failed, 12 not resolvable.** A "not resolvable" is a comparison
whose Monte Carlo distance falls below one cell diagonal (1.31 km): comparing it
would test the grid, not the convolution, so it is reported rather than scored.
Seven of the twelve are medians and **five are q90s** (all of *brevivagans*,
whose every quantile is sub-cell).

---

## Things to know before quoting any of this

1. **The corners are unnatural on purpose.** Nothing both commutes 150 km daily
   and keeps one roost. Decided 2026-12-23: kept, because the aim is to isolate
   one cause at a time, and because fidelity exactly 1 and exactly 0 are the two
   cases the model can be checked against in closed form.
2. **The heavy-tail pair's stated median drifts, and the figures quote the
   drawn data rather than the fitted kernel.** Two separate points, both easy to
   get wrong.
   *The drift*: the pair was asked for the same median as the short pair
   (`meanlog = -1.931`, i.e. 0.145 km) but measures 0.40–0.43 km. The cause is
   the **lower truncation at L = 0.05 km**: with `sdlog = 2.447` a third of the
   lognormal's mass lies below 0.05 km (`plnorm(0.05, -1.931, 2.447) = 0.332`)
   and is cut away, which lifts the median of what remains to
   `qlnorm(0.666, -1.931, 2.447) = 0.41 km`. The short pair, drawn from the same
   `meanlog` with a narrow spread, loses almost nothing and stays at 0.147 km.
   *The provenance*: the "median step" and "sdlog" printed on every figure, and
   repeated in the tables here, are the **measured median of the drawn steps**
   and the **drawn sdlog** — not the parameters of the kernel that was actually
   convolved. For *caudafidelis* the fit recovered `meanlog = -2.229`,
   `sdlog = 2.621`, a kernel median of 0.108 km. The figures say 0.40 km and
   2.4. Both are honest numbers about different things, and the gap is widest
   exactly where the tail is heaviest (`fitted_meanlog` and `fitted_sdlog` are
   in `synthetic_kernel_truth.csv`).
3. **Below one grid cell the model cannot answer.** A 1 km cell cannot express
   a 150 m median, so the short species' distances come out as exactly 0.0 km
   and *brevivagans* still keeps 94.5 % of its probability in the start cell on
   day 5 — a slow decline from 98.9 % on day 1, not a fixed floor. That is the grid speaking, not the bird (archived open
   question 3.12). Sub-pixel change is invisible, not absent. Only 32 of the 191
   real species are this small; the **medium step** pair was added on 2026-12-25
   precisely so the roost dial could be seen above the pixel.
4. **Each day stands alone.** Every map is *where the bird is that day*, not
   where it has been by then; nothing accumulates (decided 2026-12-24). Each
   panel sums to 1.
5. **No habitat, no land, no coastline.** These runs are kernel-only, so
   probability sits on the sea wherever the kernel puts it.
6. **The most likely cell is almost always the starting cell — and that means
   nothing.** From the second night onwards, the single likeliest place to find
   *any* of the wandering birds is the pixel it started in. Not because it
   stayed: the start cell is simply the one place reachable by the most
   combinations of moves, since every journey out and back in any direction
   ends there. *Synthavis longivagans* shows it plainly — in the **roost** map
   after **one** night the start cell is empty and the likeliest spot is a ring
   **107 km** out, but from night two the start cell leads again. (In the reach
   map of day 1 the origin is already the brightest cell, because the reach is
   the roost smeared once more.)

   What actually separates the species is **how much** probability sits there:
   0.945 for *brevivagans*, which really is stuck, against 0.0000018 for
   *longivagans*, which is spread over millions of cells and whose start cell
   is merely the least unlikely one. Never read the brightest pixel as "where
   the bird is".
7. **The red cross is where day 1 began, not where each day begins.** From
   day 2 the bird's starting point is no longer a point but the previous day's
   whole roost map, so since 2026-12-25 the cross is drawn on the **day 1 panel
   only**. Distances in `chain_stats.csv` are still all measured from it.

---

## Where the files are

| what | where |
|:--|:--|
| the drawn data | `spillover/local/kernels_synthetic/` (same shape as the real `data/kernels/`) |
| what was asked for vs measured | `spillover/local/kernels_synthetic/synthetic_kernel_truth.csv` |
| per-species summary | `spillover/results/kernels/kernels_synthetic_ranges.csv` |
| the real 191 for comparison | `spillover/results/kernels/kernels_ranges.csv` |
| maps, per-day statistics and checks | `spillover/results/checks/convolution_synthetic/origin_0_0/` (`chain_maps_*.png`, `chain_curves.png`, `chain_stats.csv`, `chain_checks.csv`) |

None of these are in git: they are regenerated by
`side_synthetic_kernels.R`, then `04_kernel_steps.R`, then
`side_check_convolution.R`.
