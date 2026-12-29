# The Doñana show case: two sets of six species, each at its own pixel

Written 2026-12-29; the second set added the same day. **What this document
decides is in a file, not in prose:**
[`../data/show_case_setup.csv`](../data/show_case_setup.csv), which
`10_species_show_case_spread.R` reads. This page says where the rows come
from. The script that produced them, and that reproduces every number below,
is [`../scripts/side_donana_show_case_pixel.R`](../scripts/side_donana_show_case_pixel.R).

```
species_set  site    lon       lat        cell      week        species                role
A            Donana  -6.337500 36.854167  20403500  2023-07-26  Gyps fulvus            long step, low fidelity
A            Donana  -6.337500 36.854167  20403500  2023-07-26  Hydroprogne caspia     long step, high fidelity
A            Donana  -6.337500 36.854167  20403500  2023-07-26  Turdus merula          medium step, low fidelity
A            Donana  -6.337500 36.854167  20403500  2023-07-26  Ardea alba             medium step, high fidelity
A            Donana  -6.337500 36.854167  20403500  2023-07-26  Calidris canutus       heavy tail, low fidelity
A            Donana  -6.337500 36.854167  20403500  2023-07-26  Gallinago gallinago    heavy tail, high fidelity
B            Donana  -6.329167 36.845833  20408481  2023-07-05  Gyps fulvus            long step, low fidelity
B            Donana  -6.329167 36.845833  20408481  2023-07-05  Gelochelidon nilotica  long step, high fidelity
B            Donana  -6.329167 36.845833  20408481  2023-07-05  Turdus merula          medium step, low fidelity
B            Donana  -6.329167 36.845833  20408481  2023-07-05  Circus aeruginosus     medium step, high fidelity
B            Donana  -6.329167 36.845833  20408481  2023-07-05  Pernis apivorus        heavy tail, low fidelity
B            Donana  -6.329167 36.845833  20408481  2023-07-05  Ardeola ralloides      heavy tail, high fidelity
```

Measured on the **2023** suitability set and the **2023** eBird epoch, over
June–August.

## Two sets, one run on one of them

The file carries **two alternatives** (Anne Scharf, 2026-12-29) and 10 runs on
exactly one of them:

```sh
Rscript spillover/scripts/10_species_show_case_spread.R                  # set A, the default
Rscript spillover/scripts/10_species_show_case_spread.R --species-set=B
```

| | **set A — "present at Doñana"** | **set B — "the movement types, as named"** |
|:--|:--|:--|
| what it is | the recommended bird of each movement type, with a fallback where it is absent from the polygon | the six Anne Scharf named on 2026-12-29, verbatim, no fallback |
| heavy tail, low fidelity | *Calidris canutus* (stand-in) | *Pernis apivorus*, **kept although it is not at Doñana** |
| pixel | 20403500, −6.337500 / 36.854167 | 20408481, −6.329167 / 36.845833 (1 km away) |
| week | 2023-07-26 | 2023-07-05 |

**The two sets have their own pixel** (Anne Scharf, 2026-12-29) and the script
makes sure the two cells differ: 10 keys its result folder and the rows of its
stat tables by site + pixel, so one cell for both sets would mean one set
overwriting the other's figures and rows.

**Set B's pixel is chosen by its other five species.** *P. apivorus* is in it
for its movement type, not because it is there — see the section below — so it
is exempt from the co-occurrence test, and the `note` column of the file says
so. This costs nothing here, where the abundances of the show case are
invented anyway (10's community case 4); it would matter in 07, which is the
script that measures a real community. 10 still warns on every run of set B
that *P. apivorus* is not in 05's species list for the pixel, which is the
same fact seen from the other side.

Set B's five required species are commoner than set A's six, so B has a wide
choice — 286 cells in up to 9 weeks, of which **60 hold water**. Only wet
cells are candidates (the model is about a wetland pixel); among those,
20408481 is 100 % water, has all five in **7 weeks** from 2023-07-05, and
holds 37–41 of the 53-species pool.

## Set A, species by species: one per movement type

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

**Set B keeps *P. apivorus* anyway** (Anne Scharf, 2026-12-29), because the
show case is a statement about movement and fidelity and the honey buzzard is
the cleanest "heavy tail, loose roost" bird in the pool: fidelity 0.291,
spread 258, on 77 birds and 15 171 steps, which is far more tracking than
*C. canutus*'s 12 and 2 006. What set B shows is what a bird of that kind
would do at Doñana, not that it is there. In set B the absence is handled by
exempting it from the pixel test instead of by replacing it.

## Set B, species by species

The same three traits from `kernels_ranges.csv`; *Gyps fulvus* and
*Turdus merula* are shared with set A and are in the table above.

| role | species | fidelity | step q50 | spread | ind. / steps | what it adds against set A |
|:--|:--|--:|--:|--:|--:|:--|
| long step, high fidelity | *Gelochelidon nilotica* | 0.640 | 18.6 km | 47 | 10 / 4 909 | about the same step and spread as *H. caspia* on fewer birds, but present in 866 polygon pixels |
| medium step, high fidelity | *Circus aeruginosus* | 0.640 | 3.9 km | 127 | 31 / 16 332 | *Ardea alba*'s cell on three times the birds; its spread of 127 half-belongs to the tail class, which is the price |
| heavy tail, low fidelity | *Pernis apivorus* | 0.291 | 2.2 km | 258 | 77 / 15 171 | the type as such — not at Doñana, exempt from the pixel test |
| heavy tail, high fidelity | *Ardeola ralloides* | 0.767 | 1.6 km | 306 | 21 / 2 330 | more faithful than *Gallinago gallinago* (0.738) on twice the birds, with a tail of 306 instead of 1 926 — a heavy tail that is not an outlier |

## Set A's pixel: cell 20403500

Every 1 km cell whose centre is inside the Ramsar polygon was put through the
four-source rule of `05_start_pixels.R` — a fitted kernel, WNV infection
parameters, suitability > 0 and a weekly eBird index > 0 — for each of the 13
weeks. The run reproduces the equivalents document's pool exactly: **53** of
the 83 species with all four sources as files pass somewhere in the polygon.

With set A's six, **all six are present together in 21 pixels and 4 weeks**
(2023-07-26, 08-02, 08-09, 08-16), 84 pixel-weeks. **11 of the 21 hold
water** and are the candidates — the other 10 are dry and the wetland filter
drops them, which does not change the winner. Among the 11, on the most weeks, then the
highest water share, then the largest number of the 53:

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

## Set B's pixel: cell 20408481

| | |
|:--|:--|
| cell | **20408481** of the 1 km grid, 1 km south-east of set A's |
| centre | **−6.329167 / 36.845833** (WGS 84) |
| PROBA water share | **100 %** |
| the five required present | in **7 weeks**, 2023-07-05 to 2023-08-16 |
| *Pernis apivorus* | not there, and not required to be |
| of the 53 candidates | 37–41 over those weeks |
| inside `sample_areas.gpkg` | **yes** |

It is in the southern of the two blocks above, so it is the same wetland as
set A's cell and the two runs are comparable: what differs between them is the
six birds, not the place. The cell that wins on weeks alone (20403504, 9
weeks) is dry and therefore not a candidate, and 20403500 — set A's — is the
best wet cell of the 60 but is taken.

## Two things this does not do

1. **It does not move 05's start pixel.** (Neither set does.) The chain (06–09) still starts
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
record, and 10 reads it on every run; a set is a block of rows with the same
`species_set`, and a third one is six more rows and a `--species-set=` away.
To re-derive both sets instead (the script always rewrites the whole file):

```sh
Rscript spillover/scripts/side_donana_show_case_pixel.R            # rewrites the csv
Rscript spillover/scripts/side_donana_show_case_pixel.R --no-write # reports only
```

For one run without touching the file, 10 still takes `--species-set=`,
`--species=`, `--lon=`/`--lat=`, `--date=` and `--setup=`. To add or change a
set in the script, the two blocks are the `sets` table at the top of
`side_donana_show_case_pixel.R`; `require_present = FALSE` is what exempts a
species from the pixel test.
