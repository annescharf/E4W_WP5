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

**Every figure in `spillover/results/overleaf/` has a written legend**, in
[`figure_legends.md`](figure_legends.md) beside these scripts (2026-12-29).
It is the text that goes into `\caption{}` in Overleaf. **A figure and its
legend change in the same edit** — whoever changes what a figure shows updates
the legend. Anne Scharf edits that file too, and an assistant **asks before
rewriting a legend it did not write**. Figures that differ only by site share
one legend.

---

## 1 — The spillover figures: `fig_spillover_buildup.R`

Reads `spillover/results/`, sources `spillover/scripts/00_settings.R` and
`00_kernel_functions.R` for the shared colour scale, and writes into
`spillover/results/overleaf/`. It computes nothing and writes no table.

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
`spillover/scripts/10_species_show_case_spread.R` — kernel, + habitat,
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
the three sites we have, and they read 06–09 — so nothing was deleted; only the
default changed, so that nobody regenerates five figures no current document
includes. `--only=all` restores the behaviour a plain run had before.

Two further things follow from that rewrite:

- the show-case figures come **straight from the pipeline** (`10`), not from
  this folder: not every deliverable figure is drawn here. The urban-arrival
  figure was in that position too — `pics/Donana_community_urban.png`, the
  pipeline sheet of `09` — until 2026-12-29, when section 2 below was written
  for it.
- the five superseded figures are **still from the 2025-suitability runs**
  (`spillover/docs/open_questions.md`, 7.15); the Doñana numbers quoted in the
  rewritten text are from the 2023 run of 2026-12-29.

---

## 2 — The urban arrival of the three sites: `fig_spillover_urban_arrival.R`

Written 2026-12-29, for the same reason the rest of this folder exists: the
document was showing `09_urban_arrival_community.R`'s **own sheet**, which is a
diagnostic — 19 × 15.5 inches, six panels, a bold title and seven lines of run
settings and caveats above them. In a LaTeX figure that title repeats the
caption in another typeface, and at `\textwidth` the type is unreadable.

This script computes nothing. It redraws 09's tables and 07's probability
rasters with 09's own functions (`urban_panel()`, `zone_curve()`,
`patch_bars()`, `contribution_bars()` of `spillover/scripts/00_urban_functions.R`,
on `prob_lims_community`), so **a panel here and a panel of 09's sheet are the
same number in the same colour**. What changes is only the presentation:

- **no title and no subtitle anywhere**, and the map panels say `day 3` and
  nothing else — the shares 09 prints in each map title are panel B's subject
  and are quoted in the text;
- **the sheet is split in two** (Anne Scharf, 2026-12-29), because six panels
  do not fit one A4 width. The panels keep the letters 09 refers to them by,
  and the letters are printed in the figure so a caption can name them.

```
Rscript overleaf_scripts/fig_spillover_urban_arrival.R
```

| figure | panels | what they are |
|:--|:--|:--|
| `fig_urban_{site}.png` | A–E | A the day maps · B the shares by degree of urbanisation · C the same sums undivided · D the people under the surface · E the named urban and suburban patches of the peak day, each bar's colour ringing that town on that day's map |
| `fig_carriers_{site}.pdf` | F | which species carries the virus how far, per day and distance band |

**All three sites are drawn in the same form** — Doñana, Haringvliet, Valle
Averto — so the document can include one, two or all three and compare them.

It needs **09 to have run** for the site: the day surfaces come from 07's
folder, every number from `urban_arrival_community.csv` and
`urban_patches_community.csv`, and the town outlines and patch polygons from
the cache 09 writes beside them (`urban_arrival_community/cache/`). Like 09's
own `redraw`, it therefore **opens no GHSL layer**.

Options: `--sites=Donana,Haringvliet`, `--variant=` (any variant 09 has rows
for; the default is the full chain `kernel_hsm_viremia_abund`), `--only=urban`
or `--only=carriers`.

---

## 3 — The show case, all species on one sheet: `fig_spillover_show_case.R`

Written 2026-12-29, Anne Scharf: *"a plot putting together the plots of the
different species when only including kernel, and then when including
kernel+hsm, and so on"*. `10_species_show_case_spread.R` writes **one file per
species and case**, because on a slide the cases are discussed one at a time;
the deliverable needs the other cut — the six species **side by side, once per
case** — so the reader sees what one data set does to all of them at once.

It computes nothing: it reads the rasters 10 has already written and redraws
them on the pipeline's fixed scale (`prob_lims_species`), so a panel here and a
panel of 10's own sheet are the same number in the same colour.

```
Rscript overleaf_scripts/fig_spillover_show_case.R
```

| figure | grid | the surface |
|:--|:--|:--|
| `fig_showcase_set{A|B}_kernel.png` | 6 species × 5 days | the movement kernel alone — `p_d` |
| `fig_showcase_set{A|B}_kernel_hsm.png` | the same | + habitat suitability — still `p_d` |
| `fig_showcase_set{A|B}_kernel_hsm_viremia.png` | the same | + `P(s) × f(s,d)`, the chance an **infectious** bird is there; each panel carries its own `P×f` |
| `fig_showcase_set{A|B}_roost_{case}.png` | with `--roost` | the roost chain, where the next day starts from |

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
  box of that species' kernel surface on the last day, 5 % wider. The six
  differ by a factor of 20 in how far they get — *Pernis apivorus* ± 570 km
  against *Ardeola ralloides* ± 30 km — so one window for all of them draws the
  squacco heron as a dot. The row is the **same** window in all three files, so
  what habitat and viraemia take away shows up as shrinking and fading; every
  panel has a scale bar. `--window=shared` puts all species in one window when
  size is the point;
- **the numbers under each species are how far its surface reaches**, not how
  big the window is (changed 2026-12-29): the radius from the start cell
  holding 99 %, 90 % and 50 % of the day's probability mass, on the first and
  the last day drawn, with the growth between the two in brackets.
  `--quantiles=99` or `--quantiles=99,50` keeps fewer lines. In the viraemic figure those are the species' **infectious** days —
  "days 2–4" against "days 1–5" in the other two — because a day with
  `P×f = 0` has no surface to measure. The roost figures print the radius of
  the roost surface;
- **an empty panel is a statement**: in the viraemic figure, day 1 and the last
  day of most species are grey because `P×f = 0`, which the panel says in its
  corner. The bird is still flying there — the first two figures show it.

It needs **10 to have run**. 10 writes one folder per species set —
`spillover/results/show_case_setA/`, `show_case_setB/`, and the plain
`show_case/` for a run that named its species by hand — and this script
searches all of them, taking the newest unless `--set=B` or `--dir=` says
otherwise. **The set is in the figure's file name** for the same reason it is
in the folder's: without it, drawing one set silently overwrites the other's
figures. The rows are labelled from the run's `run_settings.csv` and
`show_case_setup.csv`, so the figure follows whichever set it was drawn from;
a folder moved by hand is recognised by its name when the run predates 10
recording the set. Other options: `--days=2:4`, `--cumulative` (adds the "any day" column, an
upper bound — question 3.16), `--order=file`, `--quantiles=`, `--dpi=`.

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
| `hsm_fig_richness.R` | `months/richness_5km_<mm>.tif` | `hsm_richness_jan_jun.png` (§3.2), `hsm_richness_12months.png`, `months/richness_5km_<mm>.png` |
| `hsm_fig_shannon.R` | `months/shannon_5km_<mm>.tif` | `shannon_calendar_<year>.pdf` (§3.2), `months/shannon_5km_<mm>.pdf` |
| `hsm_fig_species.R` | the twelve maps of one species | `hsm_species_ciconia_<year>.png` (§4.7), `months/Ciconia_ciconia_5km_<mm>.{tif,png}` |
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
