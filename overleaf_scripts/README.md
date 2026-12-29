# `overleaf_scripts/` — every script that draws a figure for the deliverable

**One folder for the figures of D5.6, and nothing else** (moved here
2026-12-29, Anne Scharf: *"move the scripts used to do figures for the overleaf
to the overleaf_scripts folder"*). They came from two places and were easy to
miss there:

| was | now |
|:--|:--|
| `hsm/scripts/overleaf/hsm_fig_*.R` (7 files + this README) | `overleaf_scripts/` |
| `spillover/scripts/deliverable/fig_spillover_buildup.R` | `overleaf_scripts/` |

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

The two halves are independent; each is described below.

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

- the one real figure the rewritten part shows, `pics/Donana_community_urban.png`,
  comes **straight from the pipeline** (`09_urban_arrival_community.R`), not
  from this folder, and so will the show-case figures (`10`). Not every
  deliverable figure is drawn here any more.
- the five superseded figures are **still from the 2025-suitability runs**
  (`spillover/docs/open_questions.md`, 7.15); the Doñana numbers quoted in the
  rewritten text are from the 2023 run of 2026-12-29.

---

## 2 — The habitat suitability figures: `hsm_fig_*.R`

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
