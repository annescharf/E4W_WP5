# The eight synthetic birds, in plain words

Written 2026-12-24, extended 2026-12-25 with the *medium step* pair. Companion to
[`../scripts/side_synthetic_kernels.R`](../scripts/side_synthetic_kernels.R),
which draws them, and
[`../scripts/side_check_convolution.R`](../scripts/side_check_convolution.R),
which runs them through the model.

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
one. The two columns are independent: read each row as "an ordinary day is
*this* long, and the rare day is *this many times* longer". The **variation**
column never describes the distance beside it.

| setting | an ordinary day | how much days vary (`sdlog`) | longest of 3 000 bird-days ÷ ordinary day | longest day | what it looks like |
|:--|--:|:--|--:|--:|:--|
| **short step** | 0.15 km | small (0.5) | 5 × | 0.7 km | pottering about in the same field, every day |
| **medium step** | 3.3 km | small (0.5) | 6 × | 20 km | a few kilometres a day — the ordinary bird |
| **long step** | 147 km | small (0.4) | 4 × | 596 km | a long commute, reliably, every single day |
| **heavy tail** | 0.43 km | **enormous (2.4)** | **1172 ×** | 506 km | sits still almost always, then once in a while crosses a country |

*(Every column is measured on the drawn data of the `-vagans` member of each
pair: `step_q50` and `step_max` in
`spillover/results/kernels/kernels_synthetic_ranges.csv`. The `-fidelis` twin
differs only by the random draw — 1182 × instead of 1172 ×. "3 000 bird-days"
is 20 individuals followed for 150 days each.)*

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

## The eight

| name | typical day | variation | same roost? | day 1 reach (q90) | day 5 reach (q90) |
|:--|--:|:--|:--|--:|--:|
| *Synthavis brevifidelis* | 0.15 km | small | yes | 0.0 km | 0.0 km |
| *Synthavis brevivagans* | 0.15 km | small | no | 0.0 km | 0.0 km |
| *Synthavis mediofidelis* | 3.24 km | small | yes | 6.5 km | 6.5 km |
| *Synthavis mediovagans* | 3.28 km | small | no | 9.3 km | 16.0 km |
| *Synthavis caudafidelis* | 0.40 km | **huge** | yes | 5.9 km | 5.9 km |
| *Synthavis caudavagans* | 0.43 km | **huge** | no | 12.9 km | 38.2 km |
| *Synthavis longifidelis* | 149 km | small | yes | 248.6 km | 248.6 km |
| *Synthavis longivagans* | 147 km | small | no | 355.1 km | 627.9 km |

*(q90 = the radius containing 90 % of the probability. "reach" = where the bird
could be during the day.)*

Read the last two columns together and the second dial jumps out: **every
`-fidelis` is frozen, every `-vagans` grows.** That is not a coincidence or a
result, it is the definition — a bird that sleeps in the same place every night
repeats the same day forever.

---

## One at a time

### *Synthavis brevifidelis* — "the resident"
Potters a few hundred metres around one bush and comes home every night. Over
five days **99 % of its probability never leaves the start cell** — 0.990 of it.
Each of the four neighbouring cells holds 0.0024, about 1 in 400; only beyond
them does it fall away steeply. **The null case**:
if the model ever shows this bird spreading anything, something is broken.

### *Synthavis brevivagans* — "the drifter"
Moves as little, but each night sleeps wherever it ended up. It creeps outward —
after five days its 99 % radius is still under a kilometre. Shows that *the slow
accumulation works at all*, which is easy to lose in rounding.

> One caveat, which is an artefact of our own definition, not a bird: "never the
> same roost" was imposed by requiring each roost move to clear 0.5 km, and only
> 1 % of this species' own kernel does. Its roost moves therefore pile up just
> above the threshold — about one grid cell a night. That is the threshold
> talking, not behaviour.

### *Synthavis mediofidelis* — "the ordinary commuter"
A few kilometres out and back each day, same roost every night. Its map is
**identical on all five days** — 6.5 km, over and over. The plainest picture in
the set of what roost fidelity does: real movement, no spread.

### *Synthavis mediovagans* — "the ordinary wanderer"
The same few kilometres, but it sleeps where it lands. Its map grows visibly
every single day: 9.3 → 11.3 → 13.1 → 14.7 → 16.0 km, over 4125 to 12 085
cells. **This is the pair to look at first.** Both birds move the same amount;
only one of them spreads anything, and here you can finally see it, because the
step is larger than the pixel.

### *Synthavis caudafidelis* — "the occasional wanderer, home by dark"
Almost always within half a kilometre, but once in a long while makes a flight
of hundreds of kilometres — and is still back at the same roost. Its 90 %
radius is a mere 5.9 km while its 99 % radius is **64.5 km**: the bulk stays put
and the tail runs away. The most useful species in the set, because it is the
one where a single summary number is most misleading.

### *Synthavis caudavagans* — "the occasional wanderer that keeps going"
The same rare long flights, but it never comes back. The rare jumps compound:
reach q90 goes 12.9 → 38.2 km over five days, and the 99 % radius reaches
189.9 km. This is the shape most likely to matter for spillover — unremarkable
most days, and occasionally a long way from home for good.

### *Synthavis longifidelis* — "the commuter"
Covers 149 km on an ordinary day and returns to the same roost each night. Every
day's map is **identical** — 248.6 km, day 1 through day 5. It ranges hugely and
spreads nothing new, which is the cleanest possible demonstration that reach and
spread are different things.

### *Synthavis longivagans* — "the traveller"
147 km a day, never back. The fastest spreader by far: 355 km on day 1, 628 km
by day 5, with a 99 % radius of 877 km. The upper bound on what any bird in this
framework can do.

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

---

## Things to know before quoting any of this

1. **The corners are unnatural on purpose.** Nothing both commutes 150 km daily
   and keeps one roost. Decided 2026-12-23: kept, because the aim is to isolate
   one cause at a time.
2. **The heavy-tail pair's stated median drifts.** They were drawn with the same
   median as the short pair (`meanlog = -1.931`, 0.145 km) but measure
   0.40–0.43 km. The cause is the **lower truncation at L = 0.05 km**: with
   `sdlog = 2.447` a third of the mass falls below 0.05 km and is cut away,
   lifting the median of what remains to about 0.41 km. The short pair, drawn
   from the same `meanlog` with a narrow spread, loses almost nothing. Read
   their medians as measured, not as set — and note that these are the medians
   of the *drawn data*, not of the fitted kernel that is actually convolved
   (for *caudafidelis* the fit recovered a median of 0.108 km with sdlog 2.62).
3. **Below one grid cell the model cannot answer.** A 1 km cell cannot express
   a 150 m median, so the short species' distances come out as exactly 0.0 km
   and *brevivagans* still keeps 94.5 % of its probability in the start cell on
   day 5 — down from 98.9 % on day 1, a slow decline rather than a fixed floor. That is the grid speaking, not the bird (archived open
   question 3.12). Only 32 of the 191 real species are this small; the
   **medium step** pair was added on 2026-12-25 precisely so the roost dial
   could be seen above the pixel.
4. **Each day stands alone.** Every map is *where the bird is that day*, not
   where it has been by then; nothing accumulates (decided 2026-12-24).
5. **No habitat, no land, no coastline.** These runs are kernel-only, so
   probability sits on the sea wherever the kernel puts it.
6. **The most likely cell is almost always the starting cell — and that means
   nothing.** From the second night onwards, the single likeliest place to find
   *any* of the wandering birds is the pixel it started in. Not because it
   stayed: the start cell is simply the one place reachable by the most
   combinations of moves, since every journey out and back in any direction
   ends there. *Synthavis longivagans* shows it plainly — in the **roost** map
   after **one** night the start cell is empty and the likeliest spot is a ring
   **107 km** out, but from night two the start cell leads again.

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
| maps and checks | `spillover/results/checks/convolution_synthetic/origin_0_0/` |

None of these are in git: they are regenerated by
`side_synthetic_kernels.R`, then `04_kernel_steps.R`, then
`side_check_convolution.R`.
