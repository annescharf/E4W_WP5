# The Doñana show case: four species at one pixel

Written 2026-12-29; the set settled the same day, after two sets of six and
then a set of five were tried, and was **revised on 2026-12-30**, when the
show case moved from invented abundances to the real eBird index and
*Pernis apivorus* had to give its slot to *Calidris canutus* (the sections
*What came before* and *The 2026-12-30 revision* keep both records). **What this
document decides is in a file, not in prose:**
[`../data/show_case_setup.csv`](../data/show_case_setup.csv), which
`11_species_show_case_spread.R` reads. This page says where the rows come
from. The script that produced them, and that reproduces every number below,
is [`../scripts/side_donana_show_case_pixel.R`](../scripts/side_donana_show_case_pixel.R).

```
site    lon        lat        cell      week        species              role
Donana  -6.3375    36.854167  20403500  2023-07-26  Ardea alba           medium step, high fidelity
Donana  -6.3375    36.854167  20403500  2023-07-26  Turdus merula        medium step, low fidelity
Donana  -6.3375    36.854167  20403500  2023-07-26  Gallinago gallinago  heavy tail, high fidelity
Donana  -6.3375    36.854167  20403500  2023-07-26  Calidris canutus     heavy tail, low fidelity
```

Measured on the **2023** suitability set and the **2023** eBird epoch, over
June–September. 11 runs on the file as it stands:

```sh
Rscript spillover/scripts/11_species_show_case_spread.R
```

## The four, species by species

The three traits are `kernels_ranges.csv`, written by 04 from the tracking
data, over **non-migratory steps only**: **fidelity** = `stay_share`,
**step** = `step_q50`, **spread** = `step_q999 / step_q50`.

| role | species | fidelity | step q50 | spread | ind. / steps | fitted kernel |
|:--|:--|--:|--:|--:|--:|:--|
| medium step, high fidelity | *Ardea alba* | 0.701 | 3.6 km | 60 | 12 / 4 310 | lognormal |
| medium step, low fidelity | *Turdus merula* | 0.273 | 2.5 km | 17 | 14 / 1 567 | gamma |
| heavy tail, high fidelity | *Gallinago gallinago* | 0.738 | 0.4 km | **1 926** | 10 / 910 | half-Cauchy |
| heavy tail, low fidelity | *Calidris canutus* | 0.347 | 3.8 km | 251 | 12 / 2 006 | half-Cauchy |

Each of the four roles is filled once: two movement classes × two roost
fidelities, a 2 × 2.

Two things follow from the list and are deliberate:

- **there is no long-step species.** *Gyps fulvus*, *Hydroprogne caspia* and
  *Gelochelidon nilotica* were in the earlier sets and are not here, so what
  the figures contrast is **tail weight**, not daily distance. The widest
  surface of the four is *C. canutus*'s, and it is wide because of its tail,
  not because it commutes;
- **the heavy-tail pair is thinly tracked.** *C. canutus* rests on 12 birds
  and 2 006 non-migratory steps, and *G. gallinago*
  on 10 birds and 910 non-migratory steps, so its q99.9 — the basis of its
  spread of 1 926, the most extreme of the 191 tracked species — is
  effectively its single largest recorded step. *Ardeola ralloides* (spread
  306, 21 birds) was in the set as the better-supported heavy tail until
  Anne Scharf dropped it on 2026-12-29, when the set went from five species
  to four; it shared *G. gallinago*'s role.

**A heavy tail is a shape, not a distance.** On the last day of the
kernel-only case these species are compact in the bulk and enormous in the
extreme, which is why a panel drawn in the 99 % box can look tame:

| species | q50 | q90 | q99 | farthest cell |
|:--|--:|--:|--:|--:|
| *Calidris canutus* | 14.6 km | 82 km | 464 km | **1 412 km** |
| *Gallinago gallinago* | 0.9 km | 4.7 km | 45 km | **744 km** |
| *Ardea alba* (medium) | 6.8 km | 25 km | 71 km | 320 km |
| *Turdus merula* (medium) | 8.0 km | 20 km | 34 km | 103 km |

The deliverable figures therefore print the **farthest cell** beside the
99/90/50 % radii, and `--window-q=max` draws the whole surface
(`overleaf_scripts/fig_spillover_show_case.R`).

## Superseded: *Pernis apivorus* is not at Doñana, and was kept anyway

**Superseded on 2026-12-30** — it was dropped for *Calidris canutus* when
the abundances became real; see *The 2026-12-30 revision* below. The
section stays as the record of why it was in the set at all.

Re-measured over the **Ramsar polygon of Doñana** (site 234, 1 658 pixels of
1 km) for the 13 weeks of June–August, its weekly eBird index is **> 0 in one
single pixel**, 6 of 21 554 pixel-weeks. The honey buzzard is not at Doñana in
the breeding season, so no cell can hold it together with the rest.

It is kept (Anne Scharf, 2026-12-29) because the show case is a statement
about movement and fidelity, and it is the cleanest "heavy tail, loose roost"
bird in the pool — fidelity 0.291, spread 258, on 77 birds and 15 171 steps,
far more tracking than any stand-in. It is **exempt from the co-occurrence
test** (`require_present = FALSE`), so the pixel is chosen by the other three,
and the `note` column of the setup file says so. This costs nothing here,
where the abundances of the show case are invented anyway (11's community
case 4); it would matter in 07, which is the script that measures a real
community. 11 still warns on every run that *P. apivorus* is not in 05's
species list for the pixel, which is the same fact from the other side.

The other three are common in the polygon — 1 042 to 1 175 pixels each.

## Superseded: the first pixel, cell 20328783

**Superseded on 2026-12-30** — the show case runs at cell **20403500**, chosen
when *Calidris canutus* came in; see *The 2026-12-30 revision* below. The
section stays as the record of how the first pixel was found; the rules it
describes still apply.

Every 1 km cell whose centre is inside the Ramsar polygon was put through the
four-source rule of `05_start_pixels.R` — a fitted kernel, WNV infection
parameters, suitability > 0 and a weekly eBird index > 0 — for each of the 13
weeks. **53** of the 83 species with all four sources pass somewhere in the
polygon, the same 53 as the equivalents document.

The three required species are together in **453 pixels and 2 282
pixel-weeks**. Of those, the candidates are the cells that **hold PROBA
water** (the model is about a wetland pixel) **and lie inside
`sample_areas.gpkg`**, the hand-drawn Doñana polygon the rest of the chain
runs on: 169 pixel-weeks in 37 cells, in 7 weeks from 2023-07-19. Dropping
*A. ralloides* widened the choice and did **not** move the winner. Among them,
the most weeks wins, then the highest water share, then the largest number of
the 53:

| | |
|:--|:--|
| cell | **20328783** of the 1 km grid (`grid_template()`) |
| centre | **−6.479167 / 36.979167** (WGS 84) |
| PROBA water share | **100 %** (seasonal + permanent, 2019) |
| the three required present | in **7 weeks**, 2023-07-19 to 2023-08-30 |
| *Pernis apivorus* | not there, and not required to be |
| of the 53 candidates | 27.3 present on average over those weeks |
| inside `sample_areas.gpkg` | **yes** — one of the 732 Ramsar pixels that are also in the hand-drawn polygon |

Four other cells tie on seven weeks (20368638, 20358679, 20363656, 20368636,
all around −6.35 / 36.92) and are drier, 13–74 % water; they hold more of the
pool (31.4 against 27.3), which is the third tie-break and does not reach.
The full table is in `results/checks/donana_show_case_pixels.csv`.

**Inside the hand-drawn polygon is now a requirement, not a check** (assistant
default, 2026-12-29). Both sets of six happened to win at a cell inside it, so
nothing ever tested it; the set wins on weeks and water at 20224223,
which is in the Ramsar polygon but **not** in the hand-drawn one. The show
case is compared with 06–10 throughout and those run on `sample_areas.gpkg`,
so a show case outside it would be a different place drawn on the same page.
`--allow-outside` restores the old behaviour.

## Two things this does not do

1. **It does not move 05's start pixel.** The chain (06–10) still starts
   Doñana at cell 20373634, −6.2208 / 36.9042, in week 2023-08-30. That pixel
   is **outside** the Ramsar polygon — it is in the hand-drawn polygon only —
   and its week (2023-08-30) is not the show case's (2023-07-26). The show case is deliberately a
   place of its own: 11 writes into `results/show_case/{site}__{pixel}/`,
   nothing downstream reads it, and no figure of 06–10 changes.
2. **It is a show case, not a measurement.** The species are hand-picked to
   differ in movement. Community case 4 weights them with the real eBird index
   at the pixel, but four chosen species are not a community. `07_community_spread.R` is the script that measures a real
   community, from 05's whole species list and the real eBird index.

## Why the Ramsar polygon and not `sample_areas.gpkg`

The species were chosen from a pool, and the pool of
[`synthetic_species_real_equivalents_Donana.md`](synthetic_species_real_equivalents_Donana.md)
is the Ramsar one (1 658 pixels, about twice the hand-drawn polygon). Keeping
the same polygon keeps the two documents comparable — the 53 are literally the
same 53. The **pixel** is then required to lie inside the hand-drawn polygon
as well, as above.

## What came before: the two sets of six (2026-12-29, superseded the same day)

The show case began as the six movement types of the synthetic design — long,
medium and heavy-tailed daily movement, each with a loose and a faithful roost
— matched to real species by the equivalents document. Two sets filled those
six roles and each had its own pixel; the setup file carried both, marked by a
`species_set` column, and 11 took `--species-set=`. They are recorded here
because the set of four is a mix of them and the reasoning still applies.

| role | set A — "present at Doñana" | set B — "the movement types, as named" |
|:--|:--|:--|
| long step, low fidelity | *Gyps fulvus* | *Gyps fulvus* |
| long step, high fidelity | *Hydroprogne caspia* | *Gelochelidon nilotica* |
| medium step, low fidelity | *Turdus merula* | *Turdus merula* |
| medium step, high fidelity | *Ardea alba* | *Circus aeruginosus* |
| heavy tail, low fidelity | *Calidris canutus* (stand-in) | *Pernis apivorus*, exempt |
| heavy tail, high fidelity | *Gallinago gallinago* | *Ardeola ralloides* |
| pixel | 20403500, −6.337500 / 36.854167, week 2023-07-26 | 20408481, −6.329167 / 36.845833, week 2023-07-05 |

*Calidris canutus* was in set A as the stand-in for *P. apivorus*: fidelity
0.347, the next-lowest of the heavy-tail class, spread 251, and the
equivalents document's second pick for that cell. Two other candidates were
measured and were worse — *Cuculus canorus* (fidelity 0.547) never completes
the set anywhere, and *Anas acuta* (0.580) completes it in 3 weeks instead
of 4. The current set drops the stand-in and keeps the real bird, exempt.

*Ardeola ralloides* came from set B and was in the set of five of
2026-12-29; it is the better-tracked heavy tail of the pool (spread 306 on 21
birds against *G. gallinago*'s 1 926 on 10) and is worth remembering if the
most extreme bird ever looks too thin to carry a row.

Of the other species that are gone: *H. caspia* and *G. nilotica* are long-steppers
(20.9 and 18.6 km a day), *C. aeruginosus* is a medium-stepper whose spread of
127 half-belongs to the tail class, and *G. fulvus* is the loosest roost and
the best-tracked species of the whole delivery (582 birds, 389 167 steps) —
worth remembering if a long-step row is ever wanted back.

The result folders of those runs are `results/show_case_setA/` and
`results/show_case_setB/`; nothing reads them any more.

## The 2026-12-30 revision: real abundances, and a new fourth bird

Anne Scharf, 2026-12-30: *"for the show case abundances, instead of inventing
them, use the real ones."* `11_species_show_case_spread.R` now reads the weekly
eBird relative index of the run's week at the start pixel, the same delivery 07
weights a real community with. Three things followed from that one change.

**Every species of the set must be at the pixel.** A real index can be zero,
and a species with `A(s) = 0` contributes nothing to
`1 - prod_s (1 - q_s)^{A(s)}` while still filling a row in every table and a
row in every figure. `require_present` is therefore `TRUE` for all four.

***Pernis apivorus* could not stay.** Measured over all 52 weeks of 2023 and
all 1 658 cells of the polygon: the honey buzzard has an index above zero in
**one** cell, in six weeks (2023-06-28 to 2023-08-02), and never in a cell
where the other three also are. The best any week of the year does for the old
set is three of four. It is not a data gap — the species does not use the marsh
in the breeding season — so no pixel and no week could have saved it. The
alternatives put to Anne Scharf were to keep it with a real `A(s) = 0`, or
*Arenaria interpres* (fidelity 0.54, on the wrong side of the 0.5 the figures
label "low fidelity"); she chose *Calidris canutus*, fidelity 0.35, median step
3.8 km, spread 251, 12 individuals and 2 006 steps, present in 224 cells of the
polygon.

**The search widened and the pixel moved.** June–September instead of
June–August (*"the pixel can be chosen outside of may-october. it is just a
show case"*, 2026-12-30; the transmission season is kept all the same).
Twenty-three cells now pass the four-source test for all four species, in 158
pixel-weeks; the chosen cell, 20403500 at −6.3375 / 36.854167, 100 % PROBA
water and inside `sample_areas.gpkg`, passes in nine weeks from 2023-07-26.
The real indices there are *Ardea alba* 0.179, *Calidris canutus* 0.0113,
*Gallinago gallinago* 0.0047, *Turdus merula* 0.0034.

**The chain is four days, not five.** With the buzzard gone the longest
viraemic window of the set is 3.90 days (*Turdus merula*), so `ceiling(L+D)`
is 4 for every species and the day-5 column of every show-case figure is gone.

**And case 4 now sits far below case 3.** Every index is below one bird per
checklist, and an exponent below one in `1 - (1 - q)^A` shrinks a
contribution; the community peak cell falls from 0.184 to 0.0023 on day 3.
That is what weighting a probability by a relative index does at a pixel where
the four species are individually uncommon, and it is reported in the
deliverable rather than smoothed over.

## The documents that still name *Pernis apivorus*

The sections above marked **superseded** keep it on purpose. Outside this file,
[`synthetic_species_real_equivalents_Donana.md`](synthetic_species_real_equivalents_Donana.md)
names both birds for the "heavy tail, low fidelity" role and needs no change.

## How to change it

Edit [`../data/show_case_setup.csv`](../data/show_case_setup.csv) — it is the
record, and 11 reads it on every run. To re-derive it instead (the script
always rewrites the whole file):

```sh
Rscript spillover/scripts/side_donana_show_case_pixel.R            # rewrites the csv
Rscript spillover/scripts/side_donana_show_case_pixel.R --no-write # reports only
Rscript spillover/scripts/side_donana_show_case_pixel.R --allow-outside
```

The species are the `species_set_tbl` table at the top of that script;
`require_present = FALSE` is what exempts a species from the pixel test. For
one run without touching the file, 11 still takes `--species=`,
`--lon=`/`--lat=`, `--date=` and `--setup=`. A setup file that marks sets with
a `species_set` column still works: 11 takes `--species-set=` and writes into
`results/show_case_set{X}/`.
