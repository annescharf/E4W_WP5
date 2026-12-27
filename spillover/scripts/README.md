# `spillover/scripts/` — what to run, in what order, and what is not the pipeline

Every script runs **from the project folder** (`E4W/`), never from this one:

```sh
Rscript spillover/scripts/05_start_pixels.R
```

The number is the whole convention:

| prefix | meaning |
|:--|:--|
| `00_` | **sourced, never run.** Shared settings and functions. Running one does nothing useful |
| `01_`–`09_` | **the pipeline**, in that order. Each needs the ones before it |
| `side_` | **not the pipeline.** Nothing downstream reads their output; they can be run at any time, or never |

---

## The pipeline

| # | script | what it does | needs | writes |
|:--|:--|:--|:--|:--|
| 01 | `01_download_layers.R` | fetches the external layers (Ramsar, PROBA surface water, GHSL) into `data/`. **Run once**, and only if those folders are missing — it downloads about a gigabyte | the internet | `data/ramsar/`, `data/ERProbaLLC2019Water/`, `data/ghsl/` |
| 02 | `02_species_names.R` | resolves every species name the four deliveries use against the eBird 2024 taxonomy: one row per species, one column per delivery | `data/abundance/eBird_taxonomy_v2024.xlsx`, the four deliveries | `results/species_names/species_names.csv` (+ `_review`, `_unresolved`) |
| 03 | `03_epi_parameters.R` | checks the delivered WNV table and turns *L* and *D* into the viraemic window each species is flown for | 02, `data/estimated_WNV_infection_parameters/` | `results/epidemiology/wnv_epi_parameters_kernel_species.csv` |
| 04 | `04_kernel_steps.R` | what the delivered tracking steps actually look like, per species: the quantiles the tail is cut at and the roost-fidelity share | `data/kernels/` (02, for the accepted names) | `results/kernels/kernels_ranges.csv` |
| 05 | `05_start_pixels.R` | picks **one 1 km start pixel per site** and the week: the pixel where the most species have all four data sets, in one week shared by the three sites | 02, 03, 04 is not needed; `data/sample_areas.gpkg`, water, maps, abundance | `results/start_pixels/` (the chosen pixels, the species at each, `start_pixels.png` and `start_pixels_overview.png` — the three sites on one map of Europe) |
| 06 | `06_species_spread.R` | the chain: from that pixel outwards, day by day, in four variants (kernel / + habitat / + viraemia / + both), for two species per site — one medium-stepping, one long-stepping | 02, 03, **04**, 05 | `results/spread/` (rasters per species, `spread_stats.csv`, `chain_checks.csv`, figures) |
| 07 | `07_community_spread.R` | the same chain for **every species at the pixel**, summed into one surface per day, in five variants — the fifth adds abundance. Needs more machine than 06: read its HPC note before running all three sites | 02, 03, **04**, 05 | `results/community/` (per site: the day surfaces, who was in and who was left out; `community_stats.csv`, `community_contribution.csv`, a figure per site) |
| 08 | `08_urban_arrival_species.R` | how much of **one species'** day surfaces sits in urban, suburban and rural cells, which towns, and how many people live there. Measures the fullest chain only (`kernel_hsm_viremia`; `--variant=` picks another). No arrival *date*: the first day each stated level is passed, and whether it stays passed | 06, and 01 for the GHSL layers | `results/urban_arrival/urban_arrival_species.csv`, `urban_first_day_species.csv`, `urban_patches_species.csv`, a figure per species and site |
| 09 | `09_urban_arrival_community.R` | the same for **the community** surfaces of 07, for the fullest chain only (`kernel_hsm_viremia_abund`; `--variant=` picks another). Unlike in 08 the variants here really do differ — the weight is per species, so it changes which birds the sum is made of — so comparing two of them means two runs | 07, and 01 for the GHSL layers | `results/urban_arrival/urban_arrival_community.csv`, `urban_first_day_community.csv`, `urban_patches_community.csv`, a figure per site |

**04 is easy to forget and 06 stops without it** — it holds the tail cut and the
roost-fidelity share for every species. It used to be called
`summarise_real_kernels.R` and sat outside the numbering, which is exactly how
that dependency stayed invisible.

A full run from nothing, with `01` already done:

```sh
Rscript spillover/scripts/02_species_names.R      # seconds
Rscript spillover/scripts/03_epi_parameters.R     # seconds
Rscript spillover/scripts/04_kernel_steps.R       # ~1 minute
Rscript spillover/scripts/05_start_pixels.R       # ~35 seconds
Rscript spillover/scripts/06_species_spread.R     # ~35 minutes, ~500 MB of rasters
Rscript spillover/scripts/07_community_spread.R   # hours - read its HPC note first
Rscript spillover/scripts/08_urban_arrival_species.R      # ~1 minute a species
Rscript spillover/scripts/09_urban_arrival_community.R    # ~2 minutes a site
```

08 and 09 read the settlement layers `01` writes into `results/urban/`. If that
folder is empty, `Rscript spillover/scripts/01_download_layers.R
--skip=ramsar,proba` builds them from the zips already in `data/ghsl/` without
downloading anything.

`06 redraw` rebuilds the figures from the rasters on disk without recomputing
the chain. 07 has no such switch: redrawing it means running the site again.

**The map colours are fixed**, on two ranges (`00_kernel_functions.R`,
2026-12-27): `prob_lims_species` = 10⁻⁸ … 1 for every day surface 06 draws, and
`prob_lims_community` = 10⁻⁶ … 1 for 07's. Within a script two days, two species
and two sites can be compared by colour, and each figure carries **one** bar;
across the two scripts they cannot, because a community sum spread over millions
of cells does not reach as far down as one species' faintest day, and a range
wide enough for both leaves each of them flat. Figures made before that date
were stretched to their own maximum and have to be redrawn before they are shown
beside a new one. 08 and 09 draw their maps on the same two ranges — 08 on
`prob_lims_species`, 09 on `prob_lims_community` — so an urban panel and the
spread panel it came from carry the same colours. 07's day window is the longest
viraemic period among the species that survive its drops, under the provider's
cap `n_days_max` = 6 (2026-12-27; it does not bind on the delivered table, and
`epi_days()` warns if it ever does).

## Sourced, never run

| script | holds |
|:--|:--|
| `00_settings.R` | the paths and constants more than one script needs, the two vintages (`abundance_year`, `hsm_set`), `grid_template()`, the species-name helpers (`read_names()`, `name_key()`, `name_as()`) and the epidemiology helpers (`epi_days()`, `epi_weights()`) |
| `00_kernel_functions.R` | the kernel maths: the distance families, `kernel_matrix()`, `kernel_pair()`, the FFT convolution, `conv_day()` (the habitat-weighted day) and the shared map scales |
| `00_urban_functions.R` | everything 08 and 09 share: the GHS-SMOD zones, `urban_levels`, `urban_context()` (mask, people, town patches and distances for one window), `urban_row()` (what a day surface is worth in each zone), `first_day_table()` and the figure pieces |

Two rules these files live by: a constant moves into `00_settings.R` when a
**second** script needs it, not before; and a formula exists in exactly one
place — `W(s,d)` is in `00_settings.R` and nowhere else.

## Side scripts

| script | what it is for |
|:--|:--|
| `side_synthetic_kernels.R` | invents four species whose truth is known and writes them in the delivered shape, so the chain can be run on data whose answer can be computed by hand |
| `side_check_convolution.R` | runs the chain on those synthetic species and checks the closed-form identities. Needs `side_synthetic_kernels.R` first. The same identities run inside 06 on the real species, into `chain_checks.csv` |

Neither is read by the pipeline. They exist so that a claim about the chain can
be tested where the right answer is known rather than argued about.

---

## Numbering, and what it used to be

The numbers changed on **2026-12-26** (Anne Scharf), so that the pipeline reads
in run order and the side scripts are visibly not in it. Anything written
before that date — the decision log especially — uses the old names:

| before | now |
|:--|:--|
| `02_download_layers.R` | `01_download_layers.R` |
| `00_species_names.R` | `02_species_names.R` |
| `01_epi_parameters.R` | `03_epi_parameters.R` |
| `summarise_real_kernels.R` | `04_kernel_steps.R` |
| `03_start_pixels.R` | `05_start_pixels.R` |
| `04_species_spread.R` | `06_species_spread.R` |
| `make_synthetic_kernels.R` | `side_synthetic_kernels.R` |
| `check_1_convolution_synthetic.R` | `side_check_convolution.R` |

The old first build is in `spillover/archive/scripts/`, with its own README. Its
`check_1_built_patches.R` is a different script from today's
`side_check_convolution.R`; the names collided until this rename.

**Keep this file true in the same edit that changes a script's inputs, outputs
or number** — that is a rule of `E4W/CLAUDE.md`, and until 2026-12-26 it could
not be obeyed, because this file did not exist while four other documents linked
to it.
