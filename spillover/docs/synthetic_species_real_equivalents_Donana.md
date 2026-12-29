# Two species per movement type for Doñana

Written 2026-12-28. Twelve real species for the six movement types of the
synthetic design — long step, medium step and heavy tail, each with a loose and
a faithful roost. The long version, which also matches each invented
*Synthavis* bird against the full species delivery, is
[`synthetic_species_real_equivalents.md`](synthetic_species_real_equivalents.md);
the invented birds themselves are described in
[`synthetic_species.md`](synthetic_species.md).

**Suitability set: checked, and the twelve species are unaffected.** This
document was built on the **2025** maps, hours before the 2023 set replaced
them on 2026-12-28. Re-measured the same day over all 1 658 Ramsar pixels, the
79 kernel species with a map there and June–August: **the pixels with
suitability > 0 are identical in the two sets**, so the four-source test — a
presence test — returns the same 53 candidates. The values differ (by 11 % of
the 2025 level on average), which moves the spread surfaces but not the pool,
and the kernel and fidelity numbers come from the tracking data and never
touched the maps.

## Where the candidates come from

Every 1 km pixel whose centre lies inside the **Ramsar polygon of Doñana**
(Ramsar site 234, 1 116 km², 1 658 pixels) was tested with the four-source rule
of `05_start_pixels.R` — a fitted dispersal kernel, WNV infection parameters,
suitability > 0 and a weekly eBird abundance index > 0 — over the 13 weeks of
June–August 2023. **53 species** pass in at least one pixel and one week, and
those 53 are the candidates below. (This is the Ramsar polygon, which is about
twice the hand-drawn Doñana polygon the chain actually runs on.)

The three movement traits all come from
`spillover/results/kernels/kernels_ranges.csv`, written by `04_kernel_steps.R`
from the tracking data of the **191** species in the kernel delivery:

| column here | in the table | what it means |
|:--|:--|:--|
| **step q50** | `step_q50` | how far the bird goes on an **ordinary** day, in km |
| **spread** | `spread_q999_q50` = `step_q999 / step_q50` | how much days vary: the 1-in-1000 day divided by the ordinary one. A heavy tail is a large value here, not a large step |
| **fidelity** | `stay_share` | the share of nights spent at the same roost. 1 = always home, 0 = a new roost every night. This is the dial that decides whether distance **accumulates** over days |
| **ind. / steps** | `n_ind`, `n_steps` | how many tracked birds and daily steps the kernel was fitted from — the weight the row can carry |

**The rule.** Each of the 53 is put in one class, and the two with the
**lowest** and the two with the **highest** fidelity of that class are taken:

| class | definition | how many of the 53 |
|:--|:--|--:|
| heavy tail | spread ≥ 250 (the top ~28 %), whatever the step | 16 |
| long step | step q50 ≥ 10 km and not heavy-tailed | 10 |
| medium step | step q50 2–5 km (the median of the 53 is 2.8 km, of all 191 species 3.24 km) and not heavy-tailed | 11 |

The tail class is tested first, because a heavy tail is defined on the *rare*
day and would otherwise be hidden by the ordinary one. The remaining 16 species
are slow and not tailed, and fill no role here.

## The six pairs

| role | pick 1 | pick 2 | fidelity | step q50 | spread | ind. / steps |
|:--|:--|:--|--:|--:|--:|--:|
| **long step, low fidelity** | ***Gyps fulvus*** | | **0.234** | 20.2 km | 14.8 | 582 / 389 167 |
| | | ***Larus melanocephalus*** | 0.412 | 11.2 km | 31.8 | 32 / 16 956 |
| **long step, high fidelity** | ***Larus audouinii*** | | 0.721 | 29.7 km | 4.1 | **4 / 162** |
| | | ***Gelochelidon nilotica*** | 0.640 | 18.6 km | 47.2 | 10 / 4 909 |
| **medium step, low fidelity** | ***Turdus merula*** | | **0.273** | 2.5 km | 17.5 | 14 / 1 567 |
| | | ***Circus cyaneus*** | 0.429 | 3.2 km | 125.8 | 11 / 3 257 |
| **medium step, high fidelity** | ***Ardea alba*** | | 0.701 | 3.6 km | 60.1 | 12 / 4 310 |
| | | ***Circus aeruginosus*** | 0.640 | 3.9 km | 126.5 | 31 / 16 332 |
| **heavy tail, low fidelity** | ***Pernis apivorus*** | | **0.291** | 2.2 km | 257.9 | 77 / 15 171 |
| | | ***Calidris canutus*** | 0.347 | 3.8 km | 251.3 | 12 / 2 006 |
| **heavy tail, high fidelity** | ***Fulica atra*** | | **0.951** | 0.2 km | 481.0 | **1 / 164** |
| | | ***Ardeola ralloides*** | 0.767 | 1.6 km | 305.7 | 21 / 2 330 |

All six roles are filled — but two of them only in name, and one pick in each of
those two rests on a very thin kernel.

## Where the pairs are honest and where they are not

- **long step, low fidelity** — the strongest cell in the table. *Gyps fulvus*
  is 582 individuals and 389 167 steps, the best-tracked species in the whole
  delivery, and at 0.234 it is also the loosest roost of the 53. Take it.
- **heavy tail, low fidelity** — also genuine. *Pernis apivorus* has a 90 %
  step of **196 km** against a median day of 2.2 km, which is the heavy tail in
  one line, and 77 birds behind it.
- **long step, high fidelity** — **the weak cell.** No Doñana species both
  ranges far and is truly faithful, and that is not a gap in Doñana: across all
  191 tracked species there is no bird that commutes far and keeps one roost,
  which is why the synthetic set had to invent one. *Larus audouinii* is the
  most faithful long-stepper here at 0.721, and it is **4 birds and 162
  steps** — the thinnest kernel of the twelve. If the pair has to carry weight,
  use ***Hydroprogne caspia*** (0.621, 20.9 km, 76 birds / 26 143 steps) in its
  place and accept a mid fidelity.
- **medium step, high fidelity** — fine, but note the ceiling: 0.701 is as
  faithful as a medium-stepper in Doñana gets. ***Anser anser*** (0.636,
  2.5 km, 57 / 28 223) is a data-rich third if a better-tracked pair is wanted.
- **medium step, low fidelity** — *Turdus merula* at 0.273 is a real contrast
  to *Ardea alba*, and its spread of 17.5 is the cleanest "plain step, no tail"
  among the 53, but both picks rest on ~12 birds. ***Ciconia ciconia*** (0.451,
  4.9 km, 802 birds / 270 838 steps) is the data-rich alternative, at the cost
  of a less extreme fidelity.
- **heavy tail, high fidelity** — *Fulica atra* is **one tracked bird**. It is
  the most extreme cell of the six (fidelity 0.951 with a spread of 481) and
  the least supported. ***Gallinago gallinago*** — the heaviest tail of all 191
  species (spread **1 926**), fidelity 0.738, 10 birds / 910 steps — is the
  pick to prefer if the tail matters more than the fidelity extreme.

## The same twelve, as a plain list

| role | the two |
|:--|:--|
| long step, low fidelity | *Gyps fulvus*, *Larus melanocephalus* |
| long step, high fidelity | *Larus audouinii*, *Gelochelidon nilotica* — thin; consider *Hydroprogne caspia* |
| medium step, low fidelity | *Turdus merula*, *Circus cyaneus* — consider *Ciconia ciconia* |
| medium step, high fidelity | *Ardea alba*, *Circus aeruginosus* |
| heavy tail, low fidelity | *Pernis apivorus*, *Calidris canutus* |
| heavy tail, high fidelity | *Fulica atra*, *Ardeola ralloides* — thin; consider *Gallinago gallinago* |

## Two things to know before using them

1. **The contrasts are milder than the synthetic ones.** The invented birds
   were built on the extremes of all 191 species: a 147 km day against a 0.15 km
   day, fidelity exactly 1 against exactly 0. Doñana's "long step" is 20–30 km a
   day, and its "low fidelity" bottoms out at 0.23. Expect smaller differences
   between these six maps than between the eight *Synthavis* maps.
2. **The class thresholds are this document's choice**, not a project decision.
   Spread ≥ 250, step ≥ 10 km and the 2–5 km band were picked to cut the 53
   into readable groups; moving them swaps the borderline species
   (*Ciconia ciconia* between medium and long, *Calidris canutus* between
   medium and tail), not the extreme picks of each cell.

## What was actually taken from this table (added 2026-12-29)

Anne Scharf asked for **one** species per type, not two, and for a single pixel
where all six occur together. The choice, the measurements behind it and the
one substitution it forced are in
[`show_case_donana.md`](show_case_donana.md); the machine-readable result, which
`10_species_show_case_spread.R` reads, is
[`../data/show_case_setup.csv`](../data/show_case_setup.csv).

In short: *Gyps fulvus*, *Hydroprogne caspia* (over the 4-bird
*Larus audouinii*, as this document recommends), *Turdus merula*, *Ardea alba*,
**Calidris canutus** and *Gallinago gallinago* (over the 1-bird *Fulica atra*,
as this document recommends). ***Pernis apivorus* could not be used**: over the
1 658 Ramsar pixels and the 13 weeks of June–August its eBird index is above
zero in **one single pixel**, so no cell holds it together with the other five,
and *Calidris canutus* — the second pick of that cell here — took its place.
The six co-occur in 21 pixels and 4 weeks; cell 20403500, −6.337500 /
36.854167, is the one used.
