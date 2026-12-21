# E4W – WP5: bird habitat suitability and West Nile virus spillover

Two pipelines feed the West Nile virus risk model: `hsm/` (habitat suitability maps, mostly run on
the HPC) and `spillover/` (from an outbreak wetland, where the bird community can carry the virus
day by day: dispersal kernels × habitat suitability). `overleaf/` is the deliverable text (a copy of the Overleaf project).

## Where things live

The folder name tells you where it is kept:

| Folder name | Kept in | Contents |
|---|---|---|
| `scripts/`, `docs/`, `reference/`, top-level files | git (this repository) | code and text |
| `data/`, `results/` | Globus | inputs and outputs, too large for git |
| `local/` | only on your own machine | old versions, logs, temporary and rebuildable files |

```
E4W/
├── README.md  CLAUDE.md  LICENSE  e4w.Rproj  .gitignore     git
├── hsm/
│   ├── scripts/  docs/  reference/  README.md  CLAUDE.md    git
│   ├── data/                                                Globus
│   ├── results/                                             Globus
│   └── local/          OLD/, presentation/                  local
├── spillover/
│   ├── scripts/  docs/                                      git
│   ├── data/raw/       kernels/, abundance/, ramsar/,       Globus
│   │                   ghsl/, ERProbaLLC2019Water/
│   ├── results/        kernels/, layers/, urban/,           Globus
│   │                   wetness_shares/, simulated/
│   └── local/          logs/, kernels_test/                 local
└── overleaf/
    ├── E4Warning_Horizon_Europe_Project_Deliverable_5_6/    git
    └── local/          tracked-changes PDF, main.tex backup local
```

## Getting started from a fresh clone

1. Clone this repository.
2. Copy these folders from Globus into the same places: `hsm/data/`, `hsm/results/`,
   `spillover/data/`, `spillover/results/`.
3. Open `e4w.Rproj`. All scripts run from this top folder, for example
   `Rscript spillover/scripts/07_species_days.R 2020 --site=Donana`.
