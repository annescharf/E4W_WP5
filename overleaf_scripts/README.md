# `overleaf_scripts/` — every script that draws a figure for the deliverable

**One folder for the figures of D5.6, and nothing else** (moved here
2026-12-29, Anne Scharf: *"move the scripts used to do figures for the overleaf
to the overleaf_scripts folder"*). They came from two places and were easy to
miss there:

| was | now |
|:--|:--|
| `hsm/scripts/overleaf/hsm_fig_*.R` (7 files + this README) | `overleaf_scripts/` |
| `spillover/scripts/deliverable/fig_spillover_buildup.R` | `overleaf_scripts/` |

Two more were written here afterwards: `fig_spillover_urban_arrival.R` and
`fig_spillover_show_case.R` (both 2026-12-29).

Both source folders are now gone. Nothing else in the repository drew a
deliverable figure, so this folder is the whole set.

**What they have in common, and why they are not in the pipelines.** None of
them computes a result: they read what `hsm/` and `spillover/` have already
written and turn it into figures for `overleaf/`. They are iterated on while
the text is being written, which is a different rhythm from the chains, and
the chains must not have to be re-run because a caption changed.

**All of them are run from the top folder (`E4W/`)**, like every other script
here, and their paths are written from it:

```
Rscript overleaf_scripts/fig_spillover_buildup.R
Rscript overleaf_scripts/hsm_fig_shannon.R
```

The two halves — spillover (sections 1–3) and habitat suitability
(section 4) — are independent; each is described below.

**A figure's legend lives in the `\caption{}` of the Overleaf section file,
and nowhere else.** `figure_legends.md` held them beside these scripts from
2026-12-29 and was deleted on 2026-12-30: two copies drifted apart within a
day, and the `.tex` is the copy that is published (decision log, 2026-12-30).
What stands is the rule itself — **a figure and its legend change in the same
edit**, and an assistant **asks before rewriting a caption it did not write**.
Figures that differ only by site carry the full legend once, with the others
referring back to it.

---

## 1 — The spillover figures: `fig_spillover_buildup.R`

Reads `spillover/results/`, sources `spillover/scripts/00_settings.R` and
`00_kernel_functions.R` for the shared colour scale, and writes into
`overleaf/local/figures/out/spillover/`. It computes nothing and writes no table.

**A plain run now draws one figure, and it is the only one the deliverable
still uses** (changed 2026-12-29):

```
Rscript overleaf_scripts/fig_spillover_buildup.R        # fig_sites.pdf only
```

`fig_sites.pdf` is the map of the three start pixels, `pics/spillover_sites.pdf`
in `main_part2_spillover.tex`. A plain run needs 05 and `Europe.gpkg`, nothing
else.

**The five build-up figures are superseded but kept.** The spillover write-up
was rebuilt on 2026-12-29 around the *cases* of
`spillover/scripts/11_species_show_case_spread.R` — kernel, + habitat,
+ viraemia, and for a community + abundance — shown species by species at one
Doñana pixel and then applied to the three sites. `main_part2_spillover.tex`
includes none of these five any more:

| figure | drawn by | still used by |
|:--|:--|:--|
| `fig_buildup_species_maps.png` | `--only=species_maps` | the legacy single-document `main.tex` only |
| `fig_buildup_species_curves.pdf` | `--only=species_curves` | the same |
| `fig_buildup_community_maps.png` | `--only=community_maps` | the same |
| `fig_buildup_community_curves.pdf` | `--only=community_curves` | the same |
| `fig_buildup_abundance_mixture.pdf` | `--only=abundance_mixture` | the same |

They still run and are still correct — they are the only side-by-side view of
the three sites we have, and they read 06–10 — so nothing was deleted; only the
default changed, so that nobody regenerates five figures no current document
includes. `--only=all` restores the behaviour a plain run had before.

Two further things follow from that rewrite:

- the show-case figures come **straight from the pipeline** (`11`), not from
  this folder: not every deliverable figure is drawn here. The urban-arrival
  figure was in that position too — `pics/Donana_community_urban.png`, the
  pipeline sheet of `10` — until 2026-12-29, when section 2 below was written
  for it.
- the five superseded figures are **still from the 2025-suitability runs**
  (`spillover/docs/open_questions.md`, 7.15); the Doñana numbers quoted in the
  rewritten text are from the 2023 run of 2026-12-29.

---

## 2 — The urban arrival of the three sites: `fig_spillover_urban_arrival.R`

Written 2026-12-29, for the same reason the rest of this folder exists: the
document was showing `10_urban_arrival_community.R`'s **own sheet**, which is a
diagnostic — 19 × 15.5 inches, six panels, a bold title and seven lines of run
settings and caveats above them. In a LaTeX figure that title repeats the
caption in another typeface, and at `\textwidth` the type is unreadable.

This script computes nothing. It redraws 10's tables and 07's probability
rasters with 10's own functions (`urban_panel()`, `zone_curve()`,
`zone_probs()`/`zone_prob_curve()`, `patch_probs()`/`patch_prob_bars()`,
`contribution_bars()` of `spillover/scripts/00_urban_functions.R`, on
`prob_lims_community`), so **a panel here and a panel of 10's sheet are the
same number in the same colour**. What changes is only the presentation:

- **no title and no subtitle anywhere**, and the map panels say `day 3` and
  nothing else — the shares 10 prints in each map title are panel B's subject
  and are quoted in the text;
- **the sheet is split in two** (Anne Scharf, 2026-12-29), because six panels
  do not fit one A4 width. The panels keep the letters 10 refers to them by,
  and the letters are printed in the figure so a caption can name them;
- **the B–E row spans the whole width** (2026-12-29, *"use the space"*): it is
  wrapped in `wrap_elements()`, so patchwork stops reserving the maps'
  colour-bar column under it. The row no longer aligns column-by-column with
  the maps above, which it never needed to.

```
Rscript overleaf_scripts/fig_spillover_urban_arrival.R
```

| figure | panels | what they are |
|:--|:--|:--|
| `fig_urban_{site}.png` | A–E | A the day maps, each with how many species are infectious that day · B the shares by degree of urbanisation · **C the chance an infectious bird is in a cell of each class** · D the people under the surface · **E the chance an infectious bird is in each named town** of the peak day, each bar's colour and number marking that town on that day's map |
| `fig_carriers_{site}.pdf` | --- | which species carries the virus how far, per day and distance band. **No panel letter** (2026-12-30): it stands on its own page, so there is nothing for a letter to distinguish it from |

**All three sites are drawn in the same form** — Doñana, Haringvliet, Valle
Averto — so the document can include one, two or all three and compare them.

**Panels C and E are probabilities since 2026-12-29** (question 7.23), by 10's
own functions: C is the chance an infectious bird is in a cell of each class —
three lines, urban, suburban and rural — and E the chance it is in each named
town, `1 − ∏ₛ(1 − (1 − (1 − P(s)·f(s,d)·zₛ)^A(s)))`. Both are built from 07's
per-species sums (`community_species_urban.csv`, `community_species_patch.csv`,
`community_patches.csv`), so **a folder whose 07 predates that day has neither
table and both panels fall back** to what they drew before — the expected
number of 1 km cells holding an infectious bird, and bars that are a sum over a
town's cells. The fallback is the same shared function the pipeline uses, so
the two can no longer drift into different names for one quantity. The axis and
the caption change with the panel: a bar that runs to 3.56 and a bar that runs
to 94 % must never be mistaken for each other.

It needs **10 to have run** for the site: the day surfaces come from 07's
folder, every number from `urban_arrival_community.csv` and
`urban_patches_community.csv`, and the town outlines and patch polygons from
the cache 10 writes beside them (`urban_arrival_community/cache/`), including
`{site}_townprob_{epoch}.gpkg`, the polygons of panel E's towns. Like 10's
own `redraw`, it therefore **opens no GHSL layer**.

Options: `--sites=Donana,Haringvliet`, `--variant=` (any variant 10 has rows
for; the default is the full chain `kernel_hsm_viremia_abund`), `--only=urban`
or `--only=carriers`, `--com-dir=`/`--ua-dir=`/`--out-dir=` to point it at a
trial run.

### The same script draws the show case (`--source=showcase`)

Anne Scharf, 2026-12-29: *"ideally the results of script 10 [now 11] can also be run
with fig_spillover_urban_arrival to only have to maintain one code"*. 11's
urban half measures the same quantities with the same functions as 10, in a
folder of its own shape — its four community **cases** take the place of 10's
one variant, its tables are keyed by the start pixel as well as the site, and
its rasters and cache sit under the set folder. Only the loader knows that;
every panel, colour, label and probability below it is shared, so a
presentation decision taken for the community figure is taken for the show case
too.

```
Rscript overleaf_scripts/fig_spillover_urban_arrival.R --source=showcase
# a case other than the fullest one, or a folder other than the default:
Rscript overleaf_scripts/fig_spillover_urban_arrival.R --source=showcase \
  --variant=kernel_hsm_viremia --sc-dir=spillover/results/show_case
```

`--sc-dir=` defaults to the first `spillover/results/show_case*` folder that
has a `show_case_urban_arrival.csv`, which is `show_case/` itself; the stale
`show_case_setA/` and `_setB/` sort after it. **Within that folder only the
start pixel of `spillover/data/show_case_setup.csv` is drawn** (2026-12-30):
11 keeps one subfolder per pixel and a set folder accumulates them, the
figure's name carries the set and not the pixel, and on 2026-12-30 a stale
Doñana folder — an older species set, with invented abundances — was
overwriting the deliverable's own figure with a run the text does not
describe. The setup file is what defines the show case, so its pixel wins and
the others are skipped with a message; `--pixel=p-63375_+368542` draws one of
them instead. `--variant=` takes one of 11's
four cases — `kernel`, `kernel_hsm`, `kernel_hsm_viremia`,
`kernel_hsm_viremia_abund` — and defaults to the fullest chain. The figure is
`fig_urban_{folder}_{site}_{case}.png`, because two sets or two cases in one
`out/spillover/` would otherwise overwrite each other. **The carriers figure does not
exist for the show case** — it needs a species × distance band × day table,
which only 07 writes — so `--only=carriers` is refused and the sheet is A–E.
Cases 1–3 count **one bird per species**, so their C and E carry the data's own
range and say so on the axis; only case 4 counts a population, with abundances
that were invented.

---

## 3 — The show case, all species on one sheet: `fig_spillover_show_case.R`

Written 2026-12-29, Anne Scharf: *"a plot putting together the plots of the
different species when only including kernel, and then when including
kernel+hsm, and so on"*. `11_species_show_case_spread.R` writes **one file per
species and case**, because on a slide the cases are discussed one at a time;
the deliverable needs the other cut — the species **side by side, once per
case** — so the reader sees what one data set does to all of them at once.

It computes nothing: it reads the rasters 11 has already written and redraws
them on the pipeline's fixed scale (`prob_lims_species`), so a panel here and a
panel of 11's own sheet are the same number in the same colour.

```
Rscript overleaf_scripts/fig_spillover_show_case.R
```

| figure | grid | the surface |
|:--|:--|:--|
The file names below are the 99 % window; the deliverable set is the same
names with `_winmax`, which is what a plain run writes (see `--window-q=`).

| `fig_showcase_kernel.png` | 4 species × 4 days | the movement kernel alone — `p_d` |
| `fig_showcase_kernel_hsm.png` | the same | + habitat suitability — still `p_d` |
| `fig_showcase_kernel_hsm_viremia.png` | the same | + `P(s) × f(s,d)`, the chance an **infectious** bird is there; each panel carries its own `P×f` |
| `fig_showcase_roost_kernel.png` | the same | the **roost** chain, kernel alone — where the bird sleeps, i.e. where the next day starts from |
| `fig_showcase_roost_kernel_hsm.png` | the same | the roost chain with habitat suitability |
| `fig_showcase_radii.png` | 1 panel per case | **not a map**: the radius holding 50 % and 90 % of that day's surface against the day, one line per species, logarithmic axis (2026-12-30) |

The show case is **one set of four species** — *Ardea alba, Turdus merula,
Gallinago gallinago, Calidris canutus*, two movement classes × two roost
fidelities. *Calidris canutus* replaced *Pernis apivorus* on 2026-12-30, when
the abundances became the real eBird index and every species of the set had to
be present at the pixel (decision log). The figures of a set other than the
default carry `setA_` / `setB_` in the name.

The roost pair is drawn by default since Anne Scharf asked for it as a
deliverable (2026-12-29); `--no-roost` skips it. It is not a variant of the
first three but the other half of the chain: a day map is
`reach_d = roost_d (*) K_move`, a read-out nothing is chained from, while
`roost_d = roost_{d-1} (*) K_roost` is the state the next day starts from. Its
row labels give the radius of the **roost** surface (`roost_q*_km`), which is
the smaller of the two, and there is no viraemic roost figure because the
roost chain carries no epidemiological weight.

The rows are ordered **by role, not as the setup file lists them**: medium
step, long step, heavy tail, and within each class the faithful roost above the
loose one, so the pair of a class is adjacent and the page reads from the bird
that stays to the bird that goes (Anne Scharf, 2026-12-29). `--order=file`
restores the file's order.

Three things to know when reading them:

- **the colour is not the same quantity in all three** (the rule of
  2026-12-28): the first two colour "the bird is here", the third "an
  infectious bird is here". Each figure is one case and carries the bar that
  belongs to it, so unlike the build-up figure's shared bar there is nothing to
  misread. The numeric range is the same in all of them;
- **every row has its own window** (`--window=species`, the default): the 99 %
  box of that species' kernel surface on the last day, 5 % wider. The four
  differ by more than a factor of ten in how far they get — *Calidris canutus*
  ± 1,480 km against *Turdus merula* ± 108 km — so one window for all of
  them draws the snipe as a dot. The row is the **same** window in all three
  files, so what habitat and viraemia take away shows up as shrinking and
  fading; every panel has a scale bar. `--window=shared` puts all species in one window when
  size is the point. **`--window-q=` defaults to `max` alone** since 2026-12-30:
  the deliverable uses the `_winmax` figures, and the 99 % box cuts the heavy
  tail off by construction. `--window-q=99` writes the tighter set instead,
  `--window-q=99,max` both in one run. A `max` window is that row's **own**
  coloured surface — every cell the raster has a value for, trimmed of the
  empty corners of the square FFT grid and fitted to the shape of the panel, so
  the map fills the cell. The habitat-weighted rows used to be drawn in the
  kernel row's much larger box and were mostly white. A
  non-default window goes into the file name (`fig_showcase_kernel_winmax.png`),
  so the two versions sit side by side instead of overwriting each other.
  **`--window-q=` takes a comma list and defaults to `99,max`** since
  2026-12-30: one run writes every figure in both windows, because the
  deliverable uses `max` for the case maps and 99 % for the roost maps, and
  asking for them in two runs is how a set ends up half old and half new.
  `--window-q=max` draws one window only;
- **the row label is the species and its role, and nothing else** (Anne
  Scharf, 2026-12-30, for the deliverable): the name in italics over the
  movement type it was picked for. The reach numbers that used to stand under
  it — 99 %, 90 % and 50 % of the day's mass, first day to last, with the
  farthest cell above them — are now a figure of their own,
  `fig_showcase_radii.png`, where they are curves instead of two numbers per
  row. `--reach-labels` puts the old label back for a working copy, and
  `--quantiles=` then still chooses its lines; `--no-radii` skips the new
  figure. In the viraemic case those days are the species' **infectious** ones,
  because a day with `P×f = 0` has no surface to measure;
- **an empty panel is a statement**: in the viraemic figure, day 1 and the last
  day of most species are grey because `P×f = 0`, which the panel says in its
  corner. The bird is still flying there — the first two figures show it.

It needs **11 to have run**. 11 writes into
`spillover/results/show_case/{site}__{pixel}/`, and this script searches every
`show_case*` folder, taking the newest unless `--dir=` says otherwise. The
stale `show_case_setA/` and `show_case_setB/` of the two sets of six are still
there and are the reason `--set=` and the `set` in a figure's file name exist:
a setup file that marks sets writes one folder per set, and without the set in
the name drawing one would overwrite the other's figures. The rows are
labelled from the run's `run_settings.csv` and `show_case_setup.csv`, so the
figure follows the run it was drawn from. Other options: `--days=2:4`,
`--cumulative` (adds the "any day" column, an
upper bound — question 3.16), `--order=file`, `--quantiles=`,
`--window-q=`, `--no-roost`, `--dpi=`.

---

## 3b — The show case on one sheet, cases and measurement: `fig_spillover_show_case_joined.R`

Written 2026-12-30, Anne Scharf: *"create a script that joins these into one
for the overleaf"*, naming 11's four community files
(`{site}__community__case1_kernel.png` … `case4_kernel_hsm_viremia_abundance.png`)
and the deliverable's urban figure of the same show case — *"the maps should
all have the same zoom in level as the maps of
fig_urban_show_case_Donana_kernel_hsm_viremia_abund"*.

It computes nothing: it reads 11's rasters and tables and redraws them with
the same functions as `fig_spillover_urban_arrival.R` and the pipeline
(`urban_panel()`, `zone_curve()`, `zone_probs()`/`zone_prob_curve()`,
`patch_probs()`/`patch_prob_bars()`, on `prob_lims_community`), so a panel here
and a panel of 11's own sheets are the same number in the same colour.

```
Rscript overleaf_scripts/fig_spillover_show_case_joined.R
```

| panel | what it is |
|:--|:--|
| **A–D** | one row of day maps per case: kernel · + habitat · + viraemia · + abundance, the day named on the top row, the infectious count under the day wherever viraemia is in the chain |

**That is the whole sheet** (Anne Scharf, 2026-12-31). The maps carry the
coastline, the scale bar, the start cross and the surface — **no settlement
layer and no numbered towns**: the cases say what each data set does to where
the birds are, and the urban reading of the same run is the urban figure's
subject. Two flags put the rest back:

- `--with-measurement` adds the head case's four measurement panels under the
  rows, lettered **E–H**. They are the urban figure's B–E; one figure gets one
  run of letters, so **a caption must name them as they are printed**.
- `--with-urban` draws the settlement outline on the maps and numbers the
  towns of panel H on the head case's peak day.

Panel A of the urban figure is never repeated: it is row D.

**One window for all the maps**, and it is the urban figure's own: the box
around the smallest set of cells holding 99 % of the head case's surface over
all its days (`hdr_window()`), which is what
`fig_spillover_urban_arrival.R` passes to `coord_sf()`. 11 draws case 1 in a
wider window of its own and cases 2–4 in a shared one, so its four files
cannot be put side by side without a reader taking a re-zoom for a result.
The cost is stated rather than hidden: **the kernel row reaches far beyond
that box**, so row A shows its centre and not its extent — the radii figure of
`fig_spillover_show_case.R` is where the extent is read. `--win-case=` takes
the window from another case and `--win-q=max` draws the whole surface.

Like the urban figure it draws **the start pixel of
`spillover/data/show_case_setup.csv`** and skips the others with a message;
the pixel is in the file name, `fig_showcase_joined_{site}_{pixel}.png`.
Other options: `--dir=` (the set folder), `--pixel=`, `--sites=`, `--head=`
(which case E–H and the window come from), `--cases=` (the rows, in order),
`--days=2:4`, `--out-dir=`, `--dpi=`.

It needs **11 to have run**, and 11's cache beside its tables
(`cache/{site}_outline_{epoch}.gpkg`,
`cache/{site}__{case}_townprob_{epoch}.gpkg`), so like the other two it opens
no GHSL layer.

---

## 4 — The habitat suitability figures: `hsm_fig_*.R`

Not part of the modelling pipeline (`hsm/scripts/01`–`12`): these scripts only draw
figures for the deliverable text, which lives in `overleaf/`. They read the finished
products of the pipeline and never write into `hsm/` — which is why moving them out
of `hsm/scripts/overleaf/` on 2026-12-29 also ended the one exception to "this
project does not write inside `hsm/`".

**The example year is 2023** (Anne Scharf, 2026-12-28): the same models — fitted per
calendar month on the occurrence window 2016–2025 — projected onto the environmental
conditions of 2023, so that suitability, the eBird abundance epoch and the modelled
outbreak date of the spillover chain are one epoch. It is set in one place,
`map_year` in `hsm_fig_config.R`. The 2023 maps live in
`spillover/data/hsm_maps/2023/`; `hsm/results/maps/` holds the older 2025 set only,
and the config reads whichever of the two locations exists.

| Script | Reads | Writes (into `overleaf/local/figures/out/{year}/`) |
|:--|:--|:--|
| `hsm_fig_config.R` | — | nothing; sourced by the others (example year, map location, thresholds, palette settings) |
| `hsm_fig_thresholds.R` | the maps of the year, the GBIF `.rds` per species | `thresholds_species_month.csv` — τ_i(t) of equation (2), the 10th-percentile training-presence threshold, which moves with the projection year |
| `hsm_fig_stacks.R` | the maps of the year, `thresholds_species_month.csv` | `months/richness_5km_<mm>.tif`, `months/shannon_5km_<mm>.tif`, `stack_stats.csv` |
| `hsm_fig_richness.R` | `months/richness_5km_<mm>.tif` | `hsm_richness_jan_jun.png` (§3.2), `hsm_richness_12months.png`, `months/richness_5km_<mm>.png`. The colour scale runs 0 to the yearly maximum (184 species in 2023) and that value is the last tick, so the legend shows the real top of the range; it was cut at the 99.5 % quantile until 2026-12-30 |
| `hsm_fig_shannon.R` | `months/shannon_5km_<mm>.tif` | `shannon_calendar_<year>.png` (§3.2), `months/shannon_5km_<mm>.pdf` |
| `hsm_fig_species.R` | the twelve maps of each species in `species_shown` | per species, two twelve-panel figures — `hsm_species_<genus>_<year>.png` (one scale for all months) and `hsm_species_<genus>_<year>_per_month_scale.png` (each panel stretched to its own range, §4.7) — and `months/<Genus_species>_5km_<mm>.{tif,png}` |
| `hsm_fig_evaluation.R` | `hsm/results/evaluation/model_quality_months.csv`, `eval_single_models.csv`, `eval_ensembles.csv` (all written by `12_evaluate.R`) | `fig_model_quality.pdf`, `fig_algorithms.pdf`, in `out/` itself — these read the model fits, so they do not depend on the projection year |

Run from the top folder (`E4W/`), in this order:

```
Rscript overleaf_scripts/hsm_fig_thresholds.R   # ~25 min, 3 workers
Rscript overleaf_scripts/hsm_fig_stacks.R       # ~1 h, 3 workers; skips months already written
Rscript overleaf_scripts/hsm_fig_richness.R     # minutes
Rscript overleaf_scripts/hsm_fig_shannon.R      # seconds
Rscript overleaf_scripts/hsm_fig_species.R      # ~2 min
Rscript overleaf_scripts/hsm_fig_evaluation.R   # seconds
```

The two heavy steps keep what they compute (`thresholds_species_month.csv`, the
twelve pairs of 5 km GeoTIFFs), so redrawing afterwards costs seconds. Delete those
files to force a recomputation.

Besides the assembled figures, **every month is also written on its own**, as a 5 km
GeoTIFF and as an image, in `out/{year}/months/`, so the panels can be recombined
(asked for by Anne, 2026-12-28).

From `out/{year}/` the figures are copied into
`overleaf/E4Warning_Horizon_Europe_Project_Deliverable_5_6/pics/` and uploaded to
Overleaf by hand; `overleaf/README.md` lists what is pending upload.

Created 2026-12-28, when the habitat suitability sections of D5.6 were revised;
rebuilt the same day around the example year 2023; moved into `overleaf_scripts/`
on 2026-12-29 with the spillover figure script, and the `source()` of
`hsm_fig_config.R` repointed with them.
