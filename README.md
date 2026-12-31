# E4W – WP5: bird habitat suitability and West Nile virus spillover

The code behind **deliverable D5.6 of the E4Warning project** (Horizon Europe),
work package 5. Two pipelines feed the West Nile virus risk model:
[`hsm/`](hsm/README.md) (habitat suitability maps for European birds, mostly run
on an HPC) and [`spillover/`](spillover/README.md) (from one infected wetland
pixel, where the bird community can carry the virus day by day: dispersal
kernels × habitat suitability × viraemia). `overleaf/` is the deliverable text,
a local copy of the Overleaf project, and is not in git.
[`collaboration/`](collaboration/) is how the two people on this model, each
working with an AI assistant, keep one record of what was decided.

> # ⚠️ Work in progress — read this first
>
> **This repository is the working code behind E4Warning deliverable D5.6, and
> the model in it is still being built.** The deliverable is a snapshot of a
> model under active development, not a finished product, and this repository
> moves on after the snapshot was taken. Specifically:
>
> - **A number here belongs to the run that produced it.** Both pipelines are
>   re-run as decisions are made. A value in a figure, a table under `results/`
>   or a `.md` file is the output of one run under one set of settings, not a
>   settled result, and a later run can move it.
> - **The results are uncalibrated.** The viraemia curves behind every
>   probability are imputed and uncalibrated, so the **ordering** of species is
>   usable and the absolute level is not. No map here is a risk estimate for a
>   real place: it is a bird-movement probability, and an outbreak also needs
>   competent mosquitoes and susceptible hosts.
> - **Methodological choices are recorded, and some are still open.**
>   [`collaboration/decision_log.md`](collaboration/decision_log.md) holds every
>   decision with its date, who made it and why — including decisions against
>   something and defaults nobody confirmed.
>   [`spillover/docs/open_questions.md`](spillover/docs/open_questions.md) holds
>   what is **not** settled, each row saying what the code assumes meanwhile.
>   Read those two before quoting anything from here.
> - **Where a document and the code disagree, the code is right.** Prose can lag
>   a run; the scripts and the settings files are the definition of the model.
>
> State of this file: checked against the repository on 2026-12-31.

## If you came here from the deliverable

| Looking for | It is here |
|---|---|
| the figures of D5.6, and the code that drew each one | [`overleaf_scripts/`](overleaf_scripts/README.md) — one folder for the whole set, spillover and habitat suitability; its README says which script draws which figure and with which arguments |
| how a spillover figure was computed, step by step | [`spillover/scripts/README.md`](spillover/scripts/README.md) — the chain `01` … `11`, one row per script: what it reads, what it writes, what its arguments do |
| what the habitat suitability maps are | [`hsm/README.md`](hsm/README.md) |
| why something is modelled the way it is | [`collaboration/decision_log.md`](collaboration/decision_log.md), newest first |
| what is still undecided, and what the code does meanwhile | [`spillover/docs/open_questions.md`](spillover/docs/open_questions.md), with [`answered_questions.md`](spillover/docs/answered_questions.md) beside it |
| the limits of the model, in one list | "Current state and points to keep in mind" in [`spillover/README.md`](spillover/README.md) |
| where every input comes from, with its size and licence-bearing source | [`spillover/data/README.md`](spillover/data/README.md) |

**What you can re-run, and what you cannot.** The code is here in full; the
inputs and the outputs are not. `data/` and `results/` hold hundreds of
gigabytes and are kept on Globus, not in git (see the table below), and some
inputs are other people's to distribute: the fitted dispersal kernels come from
a project partner and the weekly abundance surfaces from eBird. The public
layers — settlement, population, place names, surface water — are downloaded by
`spillover/scripts/01_download_layers.R`, which records what it fetched.
`spillover/data/README.md` names the origin of every folder, so each input can
be obtained from its own source.

Licence: MIT (see [`LICENSE`](LICENSE)). If you want to use or reproduce a
result from the deliverable, please get in touch first — given the state above,
we can tell you which run a number came from and whether it still stands.

## Where things live

The folder name tells you where it is kept:

| Folder name | Kept in | Contents |
|---|---|---|
| `scripts/`, `docs/`, `reference/`, `collaboration/`, `overleaf_scripts/`, top-level files | git (this repository) | code and text |
| `data/`, `results/` | Globus | inputs and outputs, too large for git |
| `local/` | only on your own machine | old versions, logs, temporary and rebuildable files |

```
E4W/
├── README.md  CLAUDE.md  LICENSE  e4w.Rproj  .gitignore     git
├── hsm/
│   ├── scripts/  docs/  reference/  README.md  CLAUDE.md    git
│   ├── data/                                                Globus
│   ├── results/        maps/ (the suitability maps)         Globus
│   └── local/          OLD/, presentation/                  local
├── collaboration/      how the two sides keep one record:   git
│                       working_together.md, decision_log.md
├── spillover/
│   ├── README.md       what the spillover model is          git
│   ├── scripts/        the pipeline 01-11, and its own README.md  git
│   ├── docs/           open and answered questions, the show  git
│   │                   case, the synthetic-species notes
│   ├── archive/        the first build, untouched             git
│   ├── data/           one level, one folder per source;    Globus
│   │                   README.md lists them all with sizes
│   │   ├── kernels/            fitted dispersal kernels, 191 species
│   │   ├── abundance/          weekly eBird index and prevalence (its
│   │   │                        AUC_above_PFU6 competence is no longer read)
│   │   ├── estimated_WNV_infection_parameters/   the viraemia-curve estimates
│   │   │                        read by 03 - the whole epidemiology (170 kB)
│   │   ├── hsm_maps/2023/      suitability maps, copied from hsm/results/maps/
│   │   ├── ghsl/               urban layers, downloaded by 01
│   │   ├── gazetteer/         GeoNames place names, downloaded by 01
│   │   ├── ERProbaLLC2019Water/   wet share, defines the start cells
│   │   ├── ramsar/             wetland polygons (context only, read by nothing)
│   │   ├── europe/Europe.gpkg  land polygons, copied from hsm/data/
│   │   ├── sample_areas.gpkg  the three wetland polygons 05 starts inside
│   │   └── grid_template_1km.tif  the ~1 km grid, geometry only (97 kB)
│   ├── results/        species_names/, epidemiology/,       Globus
│   │                   kernels/, start_pixels/, spread/,
│   │                   community/, urban/, urban_arrival_species/,
│   │                   urban_arrival_community/, show_case/,
│   │                   checks/ - plus folders of superseded runs
│   │                   kept for comparison (*_old, *_test5, *_setA/B)
│   └── local/          logs/, kernels_test/,                 local
│                       kernels_synthetic/ (the eight invented species)
├── overleaf_scripts/   every script that draws a figure   git
│                       for the deliverable, from BOTH
│                       pipelines (2026-12-29). Run from
│                       E4W/, like everything else
└── overleaf/           NOT in git (.gitignore)             local
    ├── E4Warning_Horizon_Europe_Project_Deliverable_5_6/    local
    └── local/          tracked-changes PDF, main.tex backup local
        └── figures/out/spillover/   every figure the scripts
                        in overleaf_scripts/ draw for the text
```

**`spillover/` reads nothing from `hsm/`.** The two inputs it needs from the
habitat suitability side — the maps and `Europe.gpkg` — are kept as copies
inside `spillover/data/`, so the spillover
half can go to Globus and be worked on without the HSM half (decided
2026-12-21). When a new suitability run is produced, copy it to
`spillover/data/hsm_maps/{set}/` and point `hsm_set` in
`spillover/scripts/00_settings.R` at it; nothing else changes. The set in use is
**`2023`** (since 2026-12-28); the older `2025/` is still on disk and no longer
used by anything.


## Getting started from a fresh clone

1. Clone this repository.
2. Copy these folders from Globus into the same places: `spillover/data/`,
   `spillover/results/` — and, only if you work on the habitat suitability side,
   `hsm/data/` and `hsm/results/`.
3. Open `e4w.Rproj`. All scripts run from this top folder, for example
   `Rscript spillover/scripts/06_species_spread.R --sites=Donana`. The order of
   the chain, and what each step needs, is in
   [`spillover/scripts/README.md`](spillover/scripts/README.md).
4. Working with an AI assistant, or with a colleague who does: read
   [`collaboration/`](collaboration/) first — `working_together.md` says where the
   decisions live and how to hand work back and forth, `decision_log.md` is the
   record itself.
5. Nothing is committed or pushed by an assistant unless the person working
   with it says so explicitly (`CLAUDE.md`).
