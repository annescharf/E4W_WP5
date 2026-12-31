# The spillover run on Raven (MPCDF)

Everything needed to run **07** (and optionally **10**) of the spillover
pipeline on Raven, and nothing else. Written 2026-12-29 (Anne Scharf: *"we can
make a separate folder to run this on the raven: spillover … create a folder
raven within spillover/scripts, and put all scripts necessary for the hpc
there so there is a clear difference"*). The folder was called `raven/` until
2026-12-30; a copy already on Raven keeps the old name until it is replaced.

**Start with [`RUNBOOK.txt`](RUNBOOK.txt)** — the six steps from an empty
`anneks/` to the results on your own machine, every command copy-paste. The
files below are the detail behind those steps.

| file | what it is |
|:--|:--|
| `RUNBOOK.txt` | the ordered procedure: make the folders, send the scripts, link the data, check the container, submit, fetch, draw |
| `setup_raven.sh` | the one-time set-up on Raven: links `spillover/data` to the Globus copy, makes `spillover/messages/`, and lists what 07 can and cannot see |
| `07_community.slrm` | one array task per site, **one at a time** (`--array=1-3%1`), a whole node each, uncapped, `--par-species=24` |
| `check_packages.txt` | the login-node check that the container has what each step needs, and what to do if it does not |
| `transfer.txt` | the rsync variants the runbook leaves out: tables only, one site, only what the figures read |

## The MPCDF instructions these follow

`/srv/aiwork/mpcdf_hpc-main` is the house guide for Raven, and the job scripts
here follow it: `05_apptainer_for_R.md` for the `--cleanenv` + `--bind
$PWD:$PWD` pattern, `06_slurm_for_R.md` for sizing and for shared versus
exclusive nodes, `03_data_transfer.md` for rsync, `troubleshooting.md` when a
job behaves oddly. Read the relevant one before changing a `.slrm`.

## The idea: one pipeline, not two

`hsm/` solved the HPC paths with a **second settings file** (`00_config_hpc.R`)
in which every path carries an `e4w/` prefix. Two files that must be kept in
step by hand, and they do drift.

Here there is **one** `00_settings.R`, used in both places. Locally the scripts
run from `E4W/` and read `spillover/data/...`; on Raven they run from the
submit folder and read `spillover/data/...` too, because `setup_raven.sh`
makes `spillover/data` a **symlink** to `/nexus/posix0/MVPR-anenvi/E4Warning`.
Nothing in the pipeline knows the difference, and there is no second file to
forget.

So on Raven the submit folder looks like this:

```
/u/<user>/
├── geospatial_latest_updated.sif        the container (the same one hsm uses)
└── spillover/
    ├── data -> /nexus/posix0/MVPR-anenvi/E4Warning     (the symlink)
    ├── scripts/            copied up from E4W/spillover/scripts
    ├── results/            start_pixels, epidemiology, species_names … and the output
    └── messages/           the Slurm logs
```

## What to copy up

`spillover/scripts/` and the **results of 02–05**, which 07 reads and which are
small: `results/start_pixels/`, `results/epidemiology/`, `results/species_names/`.
Everything else 07 needs is in the Globus folder. Do **not** copy
`spillover/data` — that is the symlink's job — and do not copy `results/community`,
which is what the run produces.

**10 stays at home** (Anne Scharf, 2026-12-29), so `results/urban/` (the GHSL
layers 01 downloads) and `data/gazetteer/` never go up at all. Only 07 runs on
Raven; everything that measures or draws happens here, on the rasters that come
back.

## Running it

```bash
# once
bash spillover/scripts/HPC/setup_raven.sh

# one site first, to see what it costs
sbatch --array=1 spillover/scripts/HPC/07_community.slrm
sacct -j <jobid> -o JobID,Elapsed,TotalCPU,MaxRSS

# then the other two, one at a time (%1)
sbatch --array=2-3%1 spillover/scripts/HPC/07_community.slrm
```

There is no job script for 10: it measures and draws at home, in minutes, from
the day rasters this run produces (2026-12-29).

Array task *i* is row *i* of `results/start_pixels/start_pixels_chosen.csv`.
A task that runs out of time or memory can simply be resubmitted: `--skip-done`
passes over a site that already has its rows and its day rasters.

## What `--par-species=` does, and why the result does not change

07 computes one species at a time and folds each into shared accumulators. The
fold is a **sum**, a **product** and a **maximum** — all associative — and the
per-species tables (`contrib`, `community_species_urban.csv`,
`community_species_patch.csv`) depend on that species alone. So the species can
be computed in parallel while the fold stays serial in the parent, and the
answer is the same.

That was checked, not assumed: Haringvliet, 6 species, `--par-species=1`
against `--par-species=4` — all 24 rasters **bit-identical**, all five CSVs
equal (2026-12-29).

`--par-species` defaults to **1** everywhere, so nothing about a local run
changed.

## What to expect, and the numbers it is based on

Measured locally at Valle Averto, 43 species, uncapped (2026-12-29): the
species loop was **137 minutes**, the slowest single species **564 s**
(*Numenius arquata*, a 2 044 × 2 939 grid), and five species accounted for
2 100 of the 8 200 seconds. Running the species beside one another therefore
leaves a site bounded by its slowest species plus the fold — **15–30 minutes**
a site rather than 2¼ hours, with the three sites in parallel.

Do not expect that ratio on a small test. On six species at Haringvliet the
loop is 135 s of which one species is 86 s, so four workers can win at most
~1.6×, and on a loaded machine it measured 1.2×. The gain comes from having
**many** species, which is exactly the uncapped run.

`N_PROC=24` in the `.slrm` is a conservative start on 240 GB: each worker holds
one species' day surfaces (a few hundred MB uncapped) and the parent holds the
near-European accumulators (~160 MB a layer). If tasks die with *"ended without
result (out of memory?)"*, lower it.

## What this does not do

- **No figures.** 07 has drawn nothing since the figure moved to
  `08_plot_community.R`. On Raven the plotting packages are loaded only if they
  are in the container (changed 2026-12-29); 07 itself needs `data.table` and
  `terra`.
- **It does not run 02–05.** Those produce the kernels, the epidemiological
  weights and the start pixels, and they are quick at home.
- **It does not bring the results back.** What the figures need is
  `results/community/*.csv` and each site's `*_prob_day*.tif`; the rest can stay.
