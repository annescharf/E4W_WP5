# E4W – WP5: bird habitat suitability and West Nile virus spillover

Two pipelines feed the West Nile virus risk model: [`hsm/`](hsm/README.md) (habitat suitability maps, mostly run on
the HPC) and [`spillover/`](spillover/README.md) (from an outbreak wetland, where the bird community can carry the virus
day by day: dispersal kernels × habitat suitability). `overleaf/` is the deliverable text (a copy of the Overleaf project).
[`collaboration/`](collaboration/) is how the two of us, and our two AI assistants, keep one record of what was decided.

## Where things live

The folder name tells you where it is kept:

| Folder name | Kept in | Contents |
|---|---|---|
| `scripts/`, `docs/`, `reference/`, `collaboration/`, top-level files | git (this repository) | code and text |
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
│   ├── scripts/        the pipeline, and its own README.md  git
│   │   └── reserve/    retired and parked scripts, kept as record
│   ├── docs/           decisions, open questions, proposals   git
│   ├── data/           one level, one folder per source;    Globus
│   │                   README.md lists them all with sizes
│   │   ├── kernels/            fitted dispersal kernels, 191 species
│   │   ├── abundance/          weekly eBird index and prevalence (its
│   │   │                        AUC_above_PFU6 competence is no longer read)
│   │   ├── estimated_WNV_infection_parameters/   the viraemia-curve estimates
│   │   │                        read by 01 - the whole epidemiology (170 kB)
│   │   ├── hsm_maps/{set}/     suitability maps, copied from hsm/results/maps/
│   │   ├── ghsl/               urban layers, downloaded by 02
│   │   ├── ERProbaLLC2019Water/   wet share, defines the start cells
│   │   ├── ramsar/             wetland polygons
│   │   ├── europe/Europe.gpkg  land polygons, copied from hsm/data/
│   │   └── grid_template_1km.tif  the ~1 km grid, geometry only (97 kB)
│   ├── results/        kernels/, layers/, urban/,           Globus
│   │                   epidemiology/, wetness_shares/,
│   │                   simulated/ (retired)
│   └── local/          logs/, kernels_test/                 local
└── overleaf/           NOT in git (.gitignore)             local
    ├── E4Warning_Horizon_Europe_Project_Deliverable_5_6/    local
    └── local/          tracked-changes PDF, main.tex backup local
```

**`spillover/` reads nothing from `hsm/`.** The three inputs it needs from the
habitat suitability side — the maps, the Esri land-cover classes and
`Europe.gpkg` — are kept as copies inside `spillover/data/`, so the spillover
half can go to Globus and be worked on without the HSM half (decided
2026-12-21). When a new suitability run is produced, copy it to
`spillover/data/hsm_maps/{set}/`; nothing else changes.


## Getting started from a fresh clone

1. Clone this repository.
2. Copy these folders from Globus into the same places: `spillover/data/`,
   `spillover/results/` — and, only if you work on the habitat suitability side,
   `hsm/data/` and `hsm/results/`.
3. Open `e4w.Rproj`. All scripts run from this top folder, for example
   `Rscript spillover/scripts/07_species_days.R 2020 --site=Donana`, or the whole
   spillover chain for one site with `spillover/scripts/run_site.sh Donana 2020`.
4. Working with an AI assistant, or with a colleague who does: read
   [`collaboration/`](collaboration/) first — `working_together.md` says where the
   decisions live and how to hand work back and forth, `decision_log.md` is the
   record itself.
