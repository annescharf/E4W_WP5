# E4W – WP5: bird habitat suitability and West Nile virus spillover

Two pipelines feed the West Nile virus risk model: [`hsm/`](hsm/README.md) (habitat suitability maps, mostly run on
the HPC) and [`spillover/`](spillover/README.md) (from an outbreak wetland, where the bird community can carry the virus
day by day: dispersal kernels × habitat suitability). `overleaf/` is the deliverable text (a copy of the Overleaf project).
[`collaboration/`](collaboration/) is how the two of us, and our two AI assistants, keep one record of what was decided.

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
│   ├── scripts/        the pipeline 01-09, and its own README.md  git
│   ├── docs/           open questions, the rebuild plan, notes  git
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
│   │   ├── ERProbaLLC2019Water/   wet share, defines the start cells
│   │   ├── ramsar/             wetland polygons (context only, read by nothing)
│   │   ├── europe/Europe.gpkg  land polygons, copied from hsm/data/
│   │   ├── sample_areas.gpkg  the three wetland polygons 05 starts inside
│   │   └── grid_template_1km.tif  the ~1 km grid, geometry only (97 kB)
│   ├── results/        species_names/, epidemiology/,       Globus
│   │                   kernels/, start_pixels/, spread/,
│   │                   community/, urban/, urban_arrival_species/,
│   │                   urban_arrival_community/, checks/
│   └── local/          logs/, kernels_test/,                 local
│                       kernels_synthetic/ (the eight invented species)
├── overleaf_scripts/   every script that draws a figure   git
│                       for the deliverable, from BOTH
│                       pipelines (2026-12-29). Run from
│                       E4W/, like everything else
└── overleaf/           NOT in git (.gitignore)             local
    ├── E4Warning_Horizon_Europe_Project_Deliverable_5_6/    local
    └── local/          tracked-changes PDF, main.tex backup local
```

**`spillover/` reads nothing from `hsm/`.** The three inputs it needs from the
habitat suitability side — the maps, the Esri land-cover classes and
`Europe.gpkg` — are kept as copies inside `spillover/data/`, so the spillover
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
