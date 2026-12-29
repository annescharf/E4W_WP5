---
output:
  html_document: default
  word_document: default
---
# Real species that behave like the eight synthetic birds

Written 2026-12-28. Companion to
[`synthetic_species.md`](synthetic_species.md), which describes the eight
invented *Synthavis* and says which single real species each **dial setting**
was copied from. This document does the matching the other way round and for
the **whole bird at once**: for each synthetic species, which of the real
tracked species is closest in all three kernel traits together?

Two pools are searched:

1. **all 191** species in the kernel delivery
   (`spillover/results/kernels/kernels_ranges.csv`);
2. the **53** of them that occur inside the **Ramsar polygon of Doñana**
   (Ramsar site 234, 1 116 km², `spillover/data/ramsar/`) — the species that
   could actually enter a Doñana community run.

**Section 3 is the practical answer**: two Doñana species for each of the six
movement types (long / medium step and heavy tail, each with a loose and a
faithful roost).

Nothing here is a decision and nothing in the chain changes. It is a reading of
tables that already exist.

**Suitability set: checked, and nothing in this document moves.** The pool was
found on the **2025** maps, hours before the 2023 set replaced them on
2026-12-28. Re-measured the same day: over the 1 658 Doñana Ramsar pixels, the
79 kernel species with a map there and the three months June–August — 235
species-months — **the set of pixels with suitability > 0 is identical in the
two map sets**, cell for cell. The four-source test is a presence test, so the
53 candidates are the same 53, and the classes and picks come from kernel
traits (`stay_share`, `step_q50`, `spread_q999_q50`), which never touch the
maps. What did change is the suitability *values* (mean |2023 − 2025| of 11 %
of the 2025 level at Doñana) — that moves the spread surfaces, not this
document.

---

## How "closest" was measured

Three traits, the same three dials the synthetic set turns, taken from the same
columns of the same summary table for real and synthetic species alike (both
are produced by `04_kernel_steps.R`, so they are measured by one piece of code):

| dial | column | transform |
|:--|:--|:--|
| how far on an ordinary day | `step_q50` | log₁₀ |
| how much days vary | `spread_q999_q50` (= `step_q999 / step_q50`) | log₁₀ |
| whether it sleeps in the same place | `stay_share` | as is |

Each trait is z-scored on the **191 real species** (mean / sd: log₁₀ step
0.539 / 0.617, log₁₀ spread 1.640 / 0.662, `stay_share` 0.518 / 0.250), and the
distance is the plain Euclidean distance in that 3-D space. The synthetic
targets are their **measured** values from
`kernels_synthetic_ranges.csv`, not the values they were asked for (which
differ for the heavy-tail pair — caveat 2 of `synthetic_species.md`).

A distance is in units of "one standard deviation of the real species pool", so
**below ~0.5 is a close twin, above ~1.5 means there is no such bird**.

---

## 1 — The nearest real species among all 191

Closest match per synthetic bird, with the three traits of the real species and
how far apart they are on each dial separately:

| synthetic | nearest real species | distance | step q50 (km) | spread | fidelity | ind. / steps | verdict |
|:--|:--|--:|--:|--:|--:|:--|:--|
| *S. brevifidelis* (short, faithful) | ***Tragopan satyra*** | **0.07** | 0.16 | 4.7 | 0.993 | 4 / 248 | a true twin |
| *S. brevivagans* (short, wandering) | *Melanitta fusca* | 2.21 | 1.30 | 6.3 | 0.393 | 4 / 151 | **no such bird** |
| *S. caudafidelis* (heavy tail, faithful) | ***Fulica atra*** | **0.55** | 0.22 | 481 | 0.951 | 1 / 164 | close |
| *S. caudavagans* (heavy tail, wandering) | *Pernis apivorus* | 1.81 | 2.15 | 258 | 0.291 | 77 / 15 171 | **weak** |
| *S. longifidelis* (long step, faithful) | *Sterna dougallii* | 1.36 | 32.3 | 3.3 | 0.795 | 2 / 175 | **weak** |
| *S. longivagans* (long step, wandering) | ***Fulmarus glacialis*** | **0.04** | 147.2 | 3.4 | 0.000 | 2 / 136 | a true twin |
| *S. mediofidelis* (medium, faithful) | ***Corvus splendens*** | **0.48** | 3.15 | 8.2 | 0.906 | 1 / 74 | close |
| *S. mediovagans* (medium, wandering) | ***Struthio camelus*** | **0.56** | 3.05 | 6.6 | 0.134 | 9 / 2 482 | close |

The five next-best matches of every synthetic species are in the CSV named at
the end.

### What this says

**Five of the eight are real birds.** *brevifidelis* is almost exactly
*Tragopan satyra* (0.07 — the same 0.16 km day, the same narrow spread, 0.993
fidelity against the synthetic 1.0), and *longivagans* is almost exactly
*Fulmarus glacialis* (0.04). That is not a surprise for those two: both were
the species the dial was read off in the first place, and the match confirms
that the drawn data reproduce them.

**Three of the eight do not exist, and they are the three the document already
calls unnatural.**

- *S. longifidelis* — 150 km a day and home to the same roost. The nearest real
  bird, *Sterna dougallii*, is five times slower (32 km) and the gap is almost
  all on the step dial. Nothing in the 191 both commutes that far and comes
  back.
- *S. brevivagans* — 150 m a day and a new roost every night. Everything that
  moves that little in the real data also stays put (`stay_share` around
  0.88–0.99); *Melanitta fusca* is the nearest, and it is both eight times
  faster and 0.39 faithful. Note this corner is partly an artefact of our own
  roost definition anyway (caveat in `synthetic_species.md`).
- *S. caudavagans* — the rare-long-flight bird that never returns. Real
  heavy-tailed species are *faithful*: the four species with the largest
  spread (*Gallinago gallinago* 1926, *Crex crex* 1851, *Ardea herodias* 727,
  *Numenius arquata* 596) sit at fidelity 0.74, 0.93, 0.66 and 0.72. *Pernis apivorus* comes nearest at
  1.81 and is nothing like it on the roost dial.

So the two dials are **not independent in nature**: in the real 191, a short
step goes with a faithful roost and a heavy tail goes with a faithful roost,
while fidelity near 0 is found only in far-ranging seabirds (*Calonectris
diomedea* 0.00, *Fulmarus glacialis* 0.00, *Uria aalge* 0.00, *Morus bassanus*
0.05). The synthetic set covers the corners of the square on purpose; the real
species fill only its diagonal. **Two of the three empty corners are the fast
spreaders** — which is reassuring for the deliverable: the runs that spread
most violently are the ones with no real counterpart.

### The archetype each dial was read off, for reference

These come from `synthetic_species.md` and are reproduced here because the
matching above either confirms or contradicts them:

| dial setting | archetype | confirmed as the whole-bird match? |
|:--|:--|:--|
| long step | *Fulmarus glacialis* | yes, for *longivagans* (rank 1) |
| heavy tail | *Gallinago gallinago* | nearly — rank 5 for *caudafidelis* |
| medium step | median of all 191 (3.243 km) | — |
| short step | *Centropus grillii* | rank 3 for *brevifidelis* |
| fidelity 0 | *Calonectris diomedea* | rank 4 for *longivagans* |
| fidelity 1 | *Tragopan satyra* | yes, for *brevifidelis* (rank 1) |

---

## 2 — The same, restricted to Doñana

### Which species are "in Doñana"

Every 1 km pixel whose centre lies inside the **Ramsar polygon** of Doñana
(**1 658 pixels**) was tested with the four-source rule of `05_start_pixels.R`:
a fitted kernel, WNV infection parameters, suitability > 0 and the weekly eBird
index > 0, over the 13 weeks of the season (June–August 2023). Of the 191
kernel species, 150 also have WNV parameters and 83 of those have both a
suitability map and a weekly abundance layer on disk for this season; those 83
are what the pixels were tested for.

> Note this is **not** the polygon the chain runs on. `05` starts from the
> hand-drawn `sample_areas.gpkg` (Doñana, 580 km²); the Ramsar site is roughly
> twice as large. The question asked for the Ramsar polygon, so that is what
> was used here.

- **53 species** have all four in at least one pixel and one week.
- **50** of them in the shared week 2023-08-30 (the three that drop out are
  *Cuculus canorus*, *Falco peregrinus* and *Pernis apivorus*).
- For comparison, the single chosen start pixel carries far fewer — this is the
  union over the whole site, which is the widest reading of "occurs there".

### The nearest Doñana species per synthetic bird

| synthetic | nearest in Doñana | distance | step q50 (km) | spread | fidelity | was the all-191 best |
|:--|:--|--:|--:|--:|--:|:--|
| *S. brevifidelis* | *Mareca strepera* | 2.11 | 0.63 | 56.8 | 0.801 | *Tragopan satyra* (0.07) |
| *S. brevivagans* | *Turdus merula* | 2.43 | 2.51 | 17.5 | 0.273 | *Melanitta fusca* (2.21) |
| *S. caudafidelis* | ***Fulica atra*** | **0.55** | 0.22 | 481 | 0.951 | *Fulica atra* (0.55) |
| *S. caudavagans* | *Pernis apivorus* | 1.81 | 2.15 | 258 | 0.291 | *Pernis apivorus* (1.81) |
| *S. longifidelis* | *Larus audouinii* | 1.60 | 29.7 | 4.1 | 0.721 | *Sterna dougallii* (1.36) |
| *S. longivagans* | *Gyps fulvus* | 1.96 | 20.2 | 14.8 | 0.234 | *Fulmarus glacialis* (0.04) |
| *S. mediofidelis* | *Corvus corone* | 1.55 | 1.56 | 40.3 | 0.855 | *Corvus splendens* (0.48) |
| *S. mediovagans* | *Turdus merula* | 1.37 | 2.51 | 17.5 | 0.273 | *Struthio camelus* (0.56) |

**Only two of the eight survive the restriction.** *Fulica atra* and *Pernis
apivorus* are the best match in both pools; everything else loses its twin,
because the Doñana pool is narrower than the full 191 on every dial:

| dial | the 191 | the 53 of Doñana |
|:--|:--|:--|
| ordinary day | 0.145 – 147.2 km | 0.221 – **29.7** km |
| spread | 2.1 – 1 926 | 4.1 – 1 926 |
| roost fidelity | **0.00** – 0.993 | **0.234** – 0.978 |

No Doñana species commutes anything like 150 km a day (the fastest, *Larus
audouinii*, is a fifth of that), and none abandons its roost completely (the
loosest, *Gyps fulvus*, still reuses it on a quarter of nights). The **heavy
tail is the one dial Doñana reaches in full**: *Gallinago gallinago*, the
most extreme of all 191 at a spread of 1 926, is in the pool.

### The three extremes that Doñana does have

Useful as the real stand-ins when a Doñana run needs a "fast", a "slow" and a
"tail" species rather than an invented one:

| role | species | step q50 | spread | fidelity | individuals / steps |
|:--|:--|--:|--:|--:|:--|
| the far-ranger | *Larus audouinii* | 29.7 km | 4.1 | 0.721 | 4 / 162 |
| the loosest roost | *Gyps fulvus* | 20.2 km | 14.8 | **0.234** | 582 / 389 167 |
| the heavy tail | *Gallinago gallinago* | 0.37 km | **1 926** | 0.738 | 10 / 910 |
| the stay-at-home | *Fulica atra* | 0.22 km | 481 | **0.951** | 1 / 164 |
| the faithful | *Columba livia* | 1.59 km | 141.7 | **0.978** | 17 / 1 497 |

### The whole Doñana pool

53 species, sorted by how far they go on an ordinary day:

| species | step q50 | step q90 | step max | spread | sdlog eq. | fidelity | ind. | steps |
|:--|--:|--:|--:|--:|--:|--:|--:|--:|
| *Larus audouinii* | 29.67 | 58.90 | 124.6 | 4.1 | 0.46 | 0.721 | 4 | 162 |
| *Thalasseus sandvicensis* | 21.83 | 68.13 | 759.2 | 23.8 | 1.03 | 0.492 | 34 | 3 521 |
| *Hydroprogne caspia* | 20.92 | 60.64 | 1 469.8 | 42.9 | 1.22 | 0.621 | 76 | 26 143 |
| *Gyps fulvus* | 20.19 | 70.46 | 522.2 | 14.8 | 0.87 | 0.234 | 582 | 389 167 |
| *Gelochelidon nilotica* | 18.62 | 32.20 | 1 400.4 | 47.2 | 1.25 | 0.640 | 10 | 4 909 |
| *Larus fuscus* | 15.81 | 57.01 | 1 246.8 | 29.4 | 1.09 | 0.481 | 407 | 213 801 |
| *Sterna hirundo* | 14.60 | 51.74 | 388.1 | 21.0 | 0.98 | 0.468 | 55 | 2 999 |
| *Larus michahellis* | 14.54 | 55.94 | 641.3 | 39.0 | 1.19 | 0.555 | 3 | 552 |
| *Larus melanocephalus* | 11.18 | 35.21 | 610.2 | 31.8 | 1.12 | 0.412 | 32 | 16 956 |
| *Milvus migrans* | 10.51 | 88.03 | 485.1 | 33.8 | 1.14 | 0.415 | 19 | 3 885 |
| *Larus ridibundus* | 9.42 | 27.69 | 752.6 | 31.3 | 1.11 | 0.524 | 41 | 14 475 |
| *Falco naumanni* | 8.26 | 40.89 | 1 048.1 | 87.6 | 1.45 | 0.529 | 132 | 25 642 |
| *Phalacrocorax carbo* | 7.42 | 32.31 | 36.6 | 4.9 | 0.52 | 0.381 | 1 | 25 |
| *Circaetus gallicus* | 5.87 | 29.24 | 388.3 | 64.7 | 1.35 | 0.324 | 9 | 1 202 |
| *Ciconia nigra* | 5.80 | 89.81 | 661.1 | 78.9 | 1.41 | 0.345 | 40 | 9 465 |
| *Circus pygargus* | 5.60 | 35.82 | 685.3 | 91.4 | 1.46 | 0.552 | 38 | 9 399 |
| *Plegadis falcinellus* | 5.01 | 11.48 | 451.5 | 72.2 | 1.38 | 0.728 | 23 | 15 523 |
| *Ciconia ciconia* | 4.91 | 64.58 | 678.0 | 90.7 | 1.46 | 0.451 | 802 | 270 838 |
| *Pandion haliaetus* | 4.02 | 37.37 | 1 039.5 | 145.8 | 1.61 | 0.608 | 92 | 24 118 |
| *Falco peregrinus* | 3.90 | 22.06 | 524.8 | 92.6 | 1.47 | 0.570 | 30 | 7 784 |
| *Circus aeruginosus* | 3.89 | 21.71 | 612.0 | 126.5 | 1.57 | 0.640 | 31 | 16 332 |
| *Calidris canutus* | 3.78 | 16.76 | 1 509.5 | 251.3 | 1.79 | 0.347 | 12 | 2 006 |
| *Ardea alba* | 3.56 | 16.74 | 824.7 | 60.1 | 1.33 | 0.701 | 12 | 4 310 |
| *Limosa lapponica* | 3.42 | 11.23 | 1 189.1 | 211.2 | 1.73 | 0.495 | 20 | 3 834 |
| *Pluvialis squatarola* | 3.34 | 10.36 | 957.9 | 143.5 | 1.61 | 0.589 | 18 | 3 029 |
| *Circus cyaneus* | 3.24 | 18.84 | 463.5 | 125.8 | 1.56 | 0.429 | 11 | 3 257 |
| *Numenius phaeopus* | 2.84 | 9.71 | 1 500.7 | 426.0 | 1.96 | 0.621 | 22 | 5 849 |
| *Milvus milvus* | 2.63 | 14.16 | 440.3 | 78.7 | 1.41 | 0.505 | 491 | 399 438 |
| *Limosa limosa* | 2.53 | 7.85 | 1 577.0 | 352.0 | 1.90 | 0.562 | 39 | 8 160 |
| *Turdus merula* | 2.51 | 9.35 | 44.9 | 17.5 | 0.93 | 0.273 | 14 | 1 567 |
| *Anser anser* | 2.47 | 9.82 | 752.2 | 83.3 | 1.43 | 0.636 | 57 | 28 223 |
| *Arenaria interpres* | 2.44 | 9.88 | 1 573.7 | 430.5 | 1.96 | 0.541 | 16 | 3 126 |
| *Pernis apivorus* | 2.15 | 195.64 | 1 098.8 | 257.9 | 1.80 | 0.291 | 77 | 15 171 |
| *Anas acuta* | 2.02 | 12.47 | 1 490.0 | 434.4 | 1.97 | 0.580 | 88 | 10 004 |
| *Streptopelia turtur* | 1.91 | 5.34 | 859.2 | 333.7 | 1.88 | 0.731 | 42 | 4 037 |
| *Columba livia* | 1.59 | 6.16 | 225.9 | 141.7 | 1.60 | 0.978 | 17 | 1 497 |
| *Ardeola ralloides* | 1.58 | 5.29 | 757.1 | 305.7 | 1.85 | 0.767 | 21 | 2 330 |
| *Corvus corone* | 1.56 | 4.49 | 177.7 | 40.3 | 1.20 | 0.855 | 93 | 42 553 |
| *Falco tinnunculus* | 1.55 | 4.09 | 281.1 | 109.1 | 1.52 | 0.867 | 49 | 9 884 |
| *Numenius arquata* | 1.44 | 7.07 | 1 684.8 | 595.7 | 2.07 | 0.723 | 47 | 16 383 |
| *Cuculus canorus* | 1.42 | 45.96 | 995.1 | 648.3 | 2.10 | 0.547 | 14 | 1 472 |
| *Himantopus himantopus* | 1.35 | 6.39 | 1 226.9 | 581.8 | 2.06 | 0.632 | 15 | 2 686 |
| *Vanellus vanellus* | 1.21 | 3.75 | 364.2 | 127.2 | 1.57 | 0.632 | 12 | 1 961 |
| *Ardea purpurea* | 1.19 | 5.22 | 1 327.7 | 549.3 | 2.04 | 0.682 | 47 | 8 740 |
| *Phoenicopterus roseus* | 1.19 | 6.68 | 658.9 | 120.7 | 1.55 | 0.579 | 45 | 35 836 |
| *Anas platyrhynchos* | 1.12 | 4.27 | 278.1 | 65.7 | 1.35 | 0.789 | 131 | 20 623 |
| *Coracias garrulus* | 1.02 | 9.63 | 704.8 | 547.6 | 2.04 | 0.640 | 22 | 2 077 |
| *Mareca strepera* | 0.63 | 3.86 | 74.4 | 56.8 | 1.31 | 0.801 | 10 | 1 048 |
| *Nycticorax nycticorax* | 0.61 | 8.36 | 448.7 | 586.8 | 2.06 | 0.744 | 11 | 1 009 |
| *Buteo buteo* | 0.60 | 1.47 | 149.1 | 98.9 | 1.49 | 0.871 | 22 | 11 325 |
| *Gallinago gallinago* | 0.37 | 1.88 | 770.6 | 1 926.0 | 2.45 | 0.738 | 10 | 910 |
| *Ixobrychus minutus* | 0.26 | 0.58 | 70.7 | 160.1 | 1.64 | 0.908 | 16 | 1 085 |
| *Fulica atra* | 0.22 | 0.82 | 109.3 | 481.0 | 2.00 | 0.951 | 1 | 164 |

---

## 3 — Two species per movement type for Doñana

The practical question: for a Doñana run, which **real** species play the six
roles of the synthetic design — long / medium step and heavy tail, each with a
loose and a faithful roost? Candidates are the 53 species of section 2.

**The rule.** Each species is put in one class, then the two with the **lowest**
and the two with the **highest** `stay_share` of that class are taken:

| class | definition | how many of the 53 |
|:--|:--|--:|
| heavy tail | `spread_q999_q50` ≥ 250 (the top ~28 %), whatever the step | 16 |
| long step | `step_q50` ≥ 10 km and not heavy-tailed | 10 |
| medium step | `step_q50` 2–5 km (the pool median is 2.8 km, the median of all 191 is 3.24 km) and not heavy-tailed | 11 |

The tail class is tested first, because a heavy tail is the trait that is
defined on the *rare* day and would otherwise be hidden by the ordinary one.
The remaining 16 species are slow and not tailed, and fill no role here.

### The six pairs

| role | pick 1 | pick 2 | fidelity | step q50 | spread | ind. / steps |
|:--|:--|:--|--:|--:|--:|:--|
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

### Where the pairs are honest and where they are not

- **long step, low fidelity** — the strongest cell in the table. *Gyps fulvus*
  is 582 individuals and 389 167 steps, the best-tracked species in the whole
  delivery, and at 0.234 it is also the loosest roost in Doñana. Take it.
- **heavy tail, low fidelity** — also genuine. *Pernis apivorus* has a q90 of
  **196 km** against a median day of 2.2 km, which is the heavy tail in one
  line, and 77 birds behind it.
- **long step, high fidelity** — **the weak cell.** This is the empty corner of
  section 1 (no real *S. longifidelis*) showing up again: no Doñana species
  both ranges far and is truly faithful. *Larus audouinii* is the most faithful
  long-stepper at 0.721, and it is **4 birds and 162 steps** — the thinnest
  kernel of the twelve. If the pair has to carry weight, use
  ***Hydroprogne caspia*** (0.621, 20.9 km, 76 birds / 26 143 steps) in its
  place and accept a mid fidelity.
- **medium step, high fidelity** — fine, but note the ceiling: 0.701 is as
  faithful as a medium-stepper in Doñana gets. ***Anser anser*** (0.636,
  2.5 km, 57 / 28 223) is a data-rich third if a better-tracked pair is wanted.
- **medium step, low fidelity** — *Turdus merula* at 0.273 is a real contrast
  to *Ardea alba*, and its spread of 17.5 is the cleanest "plain step, no tail"
  in the pool, but both picks are ~12 birds. ***Ciconia ciconia*** (0.451,
  4.9 km, 802 birds / 270 838 steps) is the data-rich alternative, at the cost
  of a less extreme fidelity.
- **heavy tail, high fidelity** — *Fulica atra* is **one tracked bird**. It is
  the most extreme cell of the six (0.951 with a spread of 481) and the least
  supported. ***Gallinago gallinago*** — the heaviest tail of all 191 species
  (spread **1 926**), fidelity 0.738, 10 birds / 910 steps — is the pick to
  prefer if the tail matters more than the fidelity extreme.

### The same twelve, as a plain list

| role | the two |
|:--|:--|
| long step, low fidelity | *Gyps fulvus*, *Larus melanocephalus* |
| long step, high fidelity | *Larus audouinii*, *Gelochelidon nilotica* — thin; consider *Hydroprogne caspia* |
| medium step, low fidelity | *Turdus merula*, *Circus cyaneus* — consider *Ciconia ciconia* |
| medium step, high fidelity | *Ardea alba*, *Circus aeruginosus* |
| heavy tail, low fidelity | *Pernis apivorus*, *Calidris canutus* |
| heavy tail, high fidelity | *Fulica atra*, *Ardeola ralloides* — thin; consider *Gallinago gallinago* |

Scaled to the synthetic set, Doñana's "long step" is 20–30 km a day and not
150, and its "low fidelity" is 0.23–0.41 and not 0. The contrasts in the table
are therefore real but **milder than the synthetic ones**: expect smaller
differences between the six maps than between the eight *Synthavis* maps.

---

## Things to know before quoting any of this

1. **This is a kernel-trait match, nothing more.** Two species at distance 0.07
   move alike; they need not share a habitat, a body mass, a diet or a WNV
   competence. *Struthio camelus* is the nearest thing to *S. mediovagans* and
   it cannot fly.
2. **Some matches rest on very little tracking.** *Fulica atra* is **one**
   individual and 164 steps, *Corvus splendens* one and 74,
   *Phalacrocorax carbo* one and 25. The `ind. / steps` columns are in every
   table for that reason, and a match on a one-bird kernel should not be leaned
   on.
3. **The distance weights the three dials equally**, because nothing says one
   matters more. That is a choice of this document, not a project decision; a
   different weighting moves the ranks of the weak matches (the twins at 0.04
   and 0.07 are robust to it).
4. **`stay_share` is the fitted fidelity**, which since 2026-12-28 (answered
   question 7.13) is also the realised fidelity of the kernel, so the dial and
   the model now agree exactly.
5. **"Occurs in Doñana" is the four-source test, not an occurrence record.** A
   species absent from this list may well be in the marismas; what the list
   says is that the model has a kernel, WNV parameters, a suitability map and a
   weekly abundance layer for it there.
6. **The Ramsar polygon is not the polygon the chain runs on** — see the note
   in section 2.
7. **The class thresholds of section 3 are this document's, not the
   project's.** Spread ≥ 250, step ≥ 10 km and the 2–5 km band were chosen to
   cut the 53 into readable groups; shifting them swaps the borderline species
   (*Ciconia ciconia* between the medium and the long class, *Calidris
   canutus* between medium and tail), not the extreme picks.

---

## Where the numbers come from

| what | where |
|:--|:--|
| real kernel traits, 191 species | `spillover/results/kernels/kernels_ranges.csv` (04) |
| synthetic kernel traits | `spillover/results/kernels/kernels_synthetic_ranges.csv` (`side_synthetic_kernels.R` → 04) |
| the Ramsar polygon | `spillover/data/ramsar/features_published/features_publishedPolygon.shp`, `ramsarid = 234` |
| the four-source test | the rule of `spillover/scripts/05_start_pixels.R`, re-run over every Ramsar pixel |
| suitability / abundance | `spillover/data/hsm_maps/2025/`, `spillover/data/abundance/…/2023` — the **2025** set, because that is what this test read on 2026-12-28, hours before the 2023 set landed and became the default (`hsm_set`). Re-running it today reads `2023/` and the suitability-dependent numbers will move |

The matching and the Doñana test were run on 2026-12-28 from throw-away scripts
(not in the repository). They read nothing but the files above and write
nothing into the chain; re-running them reproduces the tables in this document.
