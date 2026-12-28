# The eight synthetic birds

IMPORTANT: **Each day stands alone.** Every map is *where the bird is that day*, not
   where it has been by then; nothing accumulates. Each panel sums to 1.

I created a set of synthetic data based on the real kernel data, to keep the numbers somewhat realistic. All of them were than run as always returning to the roost, or never returning to the roost. Given that the short step all happens within the starting 1km pixel, I decided to also use a median step, where visually it is easier to see what is happening.

| setting | an ordinary day | how much days vary (`sdlog`) |  longest day | what it looks like |
|:--|--:|--:|--:|:--|
| **short step** | 0.15 km | small (0.5) | 0.7 km | pottering about in the same field, every day |
| **medium step** | 3.3 km | small (0.5) | 20 km | a few kilometres a day — the ordinary bird |
| **long step** | 147 km | small (0.4) | 596 km | a long commute, reliably, every single day |
| **heavy tail** | 0.43 km | **enormous (2.4)** | 506 km | sits still almost always, then once in a while crosses a country |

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
---

# Short step species

## Synthavis brevifidelis — "the resident"

![chain_maps_Synthavis_brevifidelis](../results/checks/convolution_synthetic/origin_0_0/chain_maps_Synthavis_brevifidelis.png)

**In plain words.** Potters a few hundred metres around one bush and comes home
every night. Over five days **99 % of its probability never leaves the start
cell**. The rest is not negligible at the edge: each
of the four neighbouring cells holds **0.0024** (about 1 in 400), and only
beyond them does the probability fall away steeply.

**What the figure shows.** Nothing changes, and that is the point. The roost is
one cell on all five days; the reach is the same 29-cell blob every day. This is
the degenerate corner of the model, and it is the species that proves the chain
does not drift when it should not.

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
---

## Synthavis brevivagans — "the drifter"

![chain_maps_Synthavis_brevivagans](../results/checks/convolution_synthetic/origin_0_0/chain_maps_Synthavis_brevivagans.png)

**In plain words.** Moves as little as the resident, but each night sleeps
wherever it ended up. It creeps outward — after five days its 99 % radius is
still under a kilometre. 
**What the figure shows.** The roost is always a different one, but still falls
mostly within the 1km starting pixel. 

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

---

# Medium step species

## Synthavis mediofidelis — "the ordinary commuter"

![chain_maps_Synthavis_mediofidelis](../results/checks/convolution_synthetic/origin_0_0/chain_maps_Synthavis_mediofidelis.png)

**In plain words.** A few kilometres out and back each day, same roost every
night. Its map is **identical on all five days** — 6.5 km, over and over. The
plainest picture in the set of what roost fidelity does: real movement, no
spread.

**What the figure shows.** The clearest picture of the two-row logic in the whole
set. The roost row is a single black cell — black is the
high-probability end of this palette — on all five days; the reach row is a
disc about 17 km in radius, identical on all five days — and its **darkest part
is a narrow ring about 2 km out, not the centre**: the origin cell itself is
visibly lighter (3.9e-4 against 1.7e-2 at the peak, a 44-fold difference). See
"why the centre is pale" below. Daily movement without relocation: the bird covers
ground and returns, so the virus is carried out and brought back, day after day,
to the same pixel.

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

---

## Synthavis mediovagans — "the ordinary wanderer"

![chain_maps_Synthavis_mediovagans](../results/checks/convolution_synthetic/origin_0_0/chain_maps_Synthavis_mediovagans.png)

**In plain words.** The same few kilometres, but it sleeps where it lands. Its
map grows visibly every single day: 9.3 → 11.3 → 13.1 → 14.7 → 16.0 km, over
4 125 to 12 085 cells. Both birds move the
same amount; only one of them spreads anything, and here you can finally see it,
because the step is larger than the pixel.

**What the figure shows.** The roost blob
spreads from a point to 6.5 km (q90) by day 1 and to 14.7 km by day 5, and the
reach blob is always one excursion wider than the roost blob beneath it. The
surface covers 4 125 cells on day 1 and 12 085 on day 5 — roughly a tripling,
not a five-fold increase. The reason is that the reach of day d is the
**(d+1)-fold** convolution, not the d-fold one: the roost has been smeared d
times and the read-out adds one more. Going from day 1 to day 5 therefore goes
from 2 to 6 smears, a factor of 3 in area and √3 = 1.73 in radius — and the q90
duly goes 9.26 → 16.01 km, which is 1.73 ×. Compare the day-5 panel with *mediofidelis*' day-5 panel: same kernel,
same daily distance, and the only difference is whether the bird goes home.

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


---

# Heavy tail species

## Synthavis caudafidelis — "the occasional wanderer, home by dark"

![chain_maps_Synthavis_caudafidelis](../results/checks/convolution_synthetic/origin_0_0/chain_maps_Synthavis_caudafidelis.png)

**In plain words.** Almost always within half a kilometre, but once in a long
while makes a flight of hundreds of kilometres — and is still back at the same
roost. Its 90 % radius is a mere 5.9 km while its 99 % radius is **64.5 km**:
the bulk stays put and the tail runs away. The most useful species in the set,
because it is the one where a single summary number is most misleading.

**What the figure shows.** The difference between a *long step* and a *long
tail*. The typical day is 400 m — shorter than one grid cell — yet the reach
surface covers 348 061 cells and its q99 radius is 64 km, because one day in a
hundred this bird goes a very long way. The roost row looks blank: it is not,
all the probability is in the single cell at the cross, which is invisible in a
window hundreds of kilometres wide. That is what the sixth caption line says.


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


---

## Synthavis caudavagans — "the occasional wanderer that keeps going"

![chain_maps_Synthavis_caudavagans](../results/checks/convolution_synthetic/origin_0_0/chain_maps_Synthavis_caudavagans.png)

**In plain words.** The same rare long flights, but it never comes back. The
rare jumps compound: reach q90 goes 12.9 → 38.2 km over five days, and the 99 %
radius reaches 189.9 km. This is the shape most likely to matter for spillover —
unremarkable most days, and occasionally a long way from home for good.

**What the figure shows.** Epidemiologically the most interesting of the eight.
Half the nights the bird does not leave its pixel — hence the caption's 54 % —
but the rare long night compounds: the q99 reach radius goes from 100 km on day
1 to 190 km on day 5, and the surface grows from 1.1 to 1.5 million cells. Most
of the probability stays near home while a thin, far-flung film of it spreads
out. A median or even a q90 summary would miss this entirely; the long-distance
risk lives in the q99.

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



---

# Long step species

## Synthavis longifidelis — "the commuter"

![chain_maps_Synthavis_longifidelis](../results/checks/convolution_synthetic/origin_0_0/chain_maps_Synthavis_longifidelis.png)

**In plain words.** Covers 149 km on an ordinary day and returns to the same
roost each night. Every day's map is **identical** — 248.6 km, day 1 through day
5. It ranges hugely and spreads nothing new, which is the cleanest possible
demonstration that reach and spread are different things.

**What the figure shows.** An enormous doughnut, identical on all five days,
with an empty-looking roost row above it. Three different radii get called "the
size" of it, so to be precise: the pale **hole** in the middle is about 27 km
across, the **brightest ring** sits at about 110 km, and the **q50** is 148 km. The hole is real: a bird whose typical excursion is 149 km with a narrow spread is rarely
*near* its roost during the day. Note the scale bar: each panel is about 900 km
across, wider than Germany is tall.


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


---

## Synthavis longivagans — "the traveller"

![chain_maps_Synthavis_longivagans](../results/checks/convolution_synthetic/origin_0_0/chain_maps_Synthavis_longivagans.png)

**In plain words.** 147 km a day, never back. The fastest spreader by far:
355 km on day 1, 628 km by day 5, with a 99 % radius of 877 km. The upper bound
on what any bird in this framework can do.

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


