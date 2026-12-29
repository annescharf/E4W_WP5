# The Doñana show case: six species and one pixel

Written 2026-12-29. **What this document decides is in a file, not in prose:**
[`../data/show_case_setup.csv`](../data/show_case_setup.csv), which
`10_species_show_case_spread.R` reads. This page says where the rows come
from. The script that produced them, and that reproduces every number below,
is [`../scripts/side_donana_show_case_pixel.R`](../scripts/side_donana_show_case_pixel.R).

```
site    lon       lat        cell      week        species              role
Donana  -6.337500 36.854167  20403500  2023-07-26  Gyps fulvus          long step, low fidelity
Donana  -6.337500 36.854167  20403500  2023-07-26  Hydroprogne caspia   long step, high fidelity
Donana  -6.337500 36.854167  20403500  2023-07-26  Turdus merula        medium step, low fidelity
Donana  -6.337500 36.854167  20403500  2023-07-26  Ardea alba           medium step, high fidelity
Donana  -6.337500 36.854167  20403500  2023-07-26  Calidris canutus     heavy tail, low fidelity
Donana  -6.337500 36.854167  20403500  2023-07-26  Gallinago gallinago  heavy tail, high fidelity
```

Measured on the **2023** suitability set and the **2023** eBird epoch, over
June–August.

## The species: one per movement type

The design is the six movement types of the synthetic birds — long, medium and
heavy-tailed daily movement, each with a loose and a faithful roost.
[`synthetic_species_real_equivalents_Donana.md`](synthetic_species_real_equivalents_Donana.md)
matches **two** real species to each; this is **one** per type, the one
recommended here. The three traits are `kernels_ranges.csv`, written by 04 from
the tracking data: **fidelity** = `stay_share`, **step** = `step_q50`,
**spread** = `step_q999 / step_q50`.

| role | species | fidelity | step q50 | spread | ind. / steps | why this one and not the pair's other |
|:--|:--|--:|--:|--:|--:|:--|
| long step, low fidelity | *Gyps fulvus* | 0.234 | 20.2 km | 15 | 582 / 389 167 | the strongest cell of the table: the loosest roost of the pool **and** the best-tracked species of the whole delivery |
| long step, high fidelity | *Hydroprogne caspia* | 0.621 | 20.9 km | 43 | 76 / 26 143 | *Larus audouinii* is more faithful (0.721) but rests on **4 birds and 162 steps**, the thinnest kernel of the twelve. The equivalents document names *H. caspia* as the substitute "if the pair has to carry weight". It does: it is one sixth of the show case |
| medium step, low fidelity | *Turdus merula* | 0.273 | 2.5 km | 17 | 14 / 1 567 | its spread of 17 is the cleanest "plain step, no tail" of the pool, which is what the medium class is *for*; *Circus cyaneus* (spread 126) blurs the line to the tail class. *Ciconia ciconia* is far better tracked (802 birds) but far less extreme (0.451) |
| medium step, high fidelity | *Ardea alba* | 0.701 | 3.6 km | 60 | 12 / 4 310 | the most faithful medium-stepper available. *Circus aeruginosus* has three times the birds but a spread of 127, so it half-belongs to the tail class |
| heavy tail, low fidelity | *Calidris canutus* | 0.347 | 3.8 km | 251 | 12 / 2 006 | **not the first recommendation** — see below |
| heavy tail, high fidelity | *Gallinago gallinago* | 0.738 | 0.4 km | **1 926** | 10 / 910 | the heaviest tail of all 191 tracked species. *Fulica atra* is the more extreme cell (0.951 with spread 481) and is **one tracked bird** |

## *Pernis apivorus* is not at Doñana, and that is why *Calidris canutus* is here

The recommended "heavy tail, low fidelity" bird was ***Pernis apivorus***
(fidelity 0.291, spread 258, 77 birds): a genuine heavy tail, a 90 % step of
196 km against an ordinary day of 2.2 km.

Re-measured over the **Ramsar polygon of Doñana** (site 234, 1 658 pixels of
1 km) for the 13 weeks of June–August, its weekly eBird index is **> 0 in one
single pixel**, 6 of 21 554 pixel-weeks. The honey buzzard is not at Doñana in
the breeding season. With it in the list, the best any pixel reaches is **five
of six**, in 30 pixels — the other five are fine, the widest-spread of them
covering 1 175 pixels.

***Calidris canutus*** takes its place: fidelity **0.347**, the next-lowest of
the heavy-tail class after *P. apivorus* and well under the class median of
about 0.63, spread 251, and it is the equivalents document's own second pick
for that cell. Two alternatives were measured and are worse:
*Cuculus canorus* (fidelity 0.547) **never** completes the set anywhere, and
*Anas acuta* (0.580) completes it in 3 weeks instead of 4 and is no longer
"low" fidelity for its class.

The substitution is recorded in the `note` column of the setup file, and
`side_donana_show_case_pixel.R` carries *P. apivorus* as the first choice with
*C. canutus* as its `fallback`, so a later delivery that does put honey
buzzards at Doñana would pick it up again.

## The pixel: cell 20403500

Every 1 km cell whose centre is inside the Ramsar polygon was put through the
four-source rule of `05_start_pixels.R` — a fitted kernel, WNV infection
parameters, suitability > 0 and a weekly eBird index > 0 — for each of the 13
weeks. The run reproduces the equivalents document's pool exactly: **53** of
the 83 species with all four sources as files pass somewhere in the polygon.

With the six above, **all six are present together in 21 pixels and 4 weeks**
(2023-07-26, 08-02, 08-09, 08-16), 84 pixel-weeks. The winner, on the most
weeks, then the highest water share, then the largest number of the 53:

| | |
|:--|:--|
| cell | **20403500** of the 1 km grid (`grid_template()`) |
| centre | **−6.337500 / 36.854167** (WGS 84) |
| PROBA water share | **100 %** (seasonal + permanent, 2019) |
| all six present | in **each** of the four weeks |
| of the 53 candidates | 39.2 present on average over those weeks |
| inside `sample_areas.gpkg` | **yes** — it is one of the 732 Ramsar pixels that are also in the hand-drawn Doñana polygon |

The 21 pixels form two blocks a few km apart (36.836–36.855 N and
36.862–36.879 N, all between −6.31 and −6.34). Within a block the counts are
identical, because the eBird layers are 3 km and one of their cells covers
nine of ours; eight of the 21 have a 100 % water share. So the *block* is the
result and the single cell inside it is a tie-break, which is why the full
table is kept in `results/checks/donana_show_case_pixels.csv`.

## Two things this does not do

1. **It does not move 05's start pixel.** The chain (06–09) still starts
   Doñana at cell 20373634, −6.2208 / 36.9042, in week 2023-08-30. That pixel
   is **outside** the Ramsar polygon — it is in the hand-drawn polygon only —
   and its week is outside the four weeks above. The show case is deliberately
   a place of its own: 10 writes into `results/show_case/{site}__{pixel}/`,
   nothing downstream reads it, and no figure of 06–09 changes.
2. **It is a show case, not a measurement.** The species are hand-picked to
   differ in movement, and the abundances 10 gives them for community case 4
   are invented. `07_community_spread.R` is the script that measures a real
   community, from 05's whole species list and the real eBird index.

## Why the Ramsar polygon and not `sample_areas.gpkg`

The six species have to be picked from a pool, and the pool of the equivalents
document is the Ramsar one (1 658 pixels, about twice the hand-drawn polygon).
Keeping the same polygon keeps the two documents comparable — the 53 are
literally the same 53. The pixel is then *checked* to lie inside the hand-drawn
polygon as well, and it does, so the show case still sits inside the area the
rest of the chain runs on.

## How to change it

Edit [`../data/show_case_setup.csv`](../data/show_case_setup.csv) — it is the
record, and 10 reads it on every run. To re-derive it instead:

```sh
Rscript spillover/scripts/side_donana_show_case_pixel.R            # rewrites the csv
Rscript spillover/scripts/side_donana_show_case_pixel.R --no-write # reports only
```

For one run without touching the file, 10 still takes
`--species=`, `--lon=`/`--lat=`, `--date=` and `--setup=`.
