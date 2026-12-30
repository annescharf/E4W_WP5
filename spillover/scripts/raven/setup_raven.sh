#!/usr/bin/env bash
###############################################################################
### The one-time set-up of the spillover run on Raven (MPCDF)
### Authors: Anne K Scharf
###
### Summary:
###   Makes the folder on Raven look like the folder here, so that NOT ONE
###   PATH in the pipeline has to change. Locally every script runs from E4W/
###   and reads spillover/data/...; on Raven it runs from the submit folder
###   (/u/<user>/) and reads spillover/data/... too - because this script
###   points spillover/data at the Globus copy with a symlink.
###
###   That is deliberately NOT the hsm/ pattern. hsm has a second settings file
###   (00_config_hpc.R) in which every path carries an "e4w/" prefix, and the
###   two files have to be kept in step by hand. Here there is one settings
###   file, used in both places, and the difference is a symlink.
###
### Run it on Raven, from the submit folder, after copying spillover/ there:
###   bash spillover/scripts/raven/setup_raven.sh
###
### What it does, all of it undoable:
###   1. spillover/data -> /nexus/posix0/MVPR-anenvi/E4Warning   (symlink)
###   2. makes spillover/messages/ for the Slurm logs
###   3. checks that the inputs 07 reads are actually visible
### It writes nothing into the Globus folder.
###############################################################################

set -u -o pipefail

DATA="${E4W_DATA:-/nexus/posix0/MVPR-anenvi/E4Warning}"

if [ ! -d spillover/scripts ]; then
  echo "run this from the folder that CONTAINS spillover/ (the submit folder)" >&2
  exit 1
fi
if [ ! -d "$DATA" ]; then
  echo "the data folder is not there: $DATA" >&2
  echo "if it has moved, run:  E4W_DATA=/the/new/path bash $0" >&2
  exit 1
fi

if [ -L spillover/data ]; then
  echo "spillover/data is already a link to $(readlink spillover/data)"
elif [ -d spillover/data ]; then
  echo "spillover/data is a REAL folder here - not touching it." >&2
  echo "move it aside first if you meant to use the Globus copy." >&2
  exit 1
else
  ln -s "$DATA" spillover/data
  echo "linked spillover/data -> $DATA"
fi

mkdir -p spillover/messages spillover/results

HSM_SET="${HSM_SET:-2023}"        # 00_settings.R's hsm_set; the maps are per set

echo
echo "what 07 needs, as it will see it:"
# THE LIST IS THE FILES, NOT THE FOLDERS (2026-12-29, audit). A folder that
# exists with the wrong vintage inside - hsm_maps without 2023 - passed the
# old check and would have failed the run, and results/urban was not checked
# at all, which is how the run of 2026-12-29 lost three tables and still
# reported success.
for f in spillover/data/kernels \
         spillover/data/hsm_maps/$HSM_SET \
         spillover/data/grid_template_1km.tif \
         spillover/results/start_pixels/start_pixels_chosen.csv \
         spillover/results/start_pixels/start_pixel_species.csv \
         spillover/results/epidemiology/wnv_epi_parameters_kernel_species.csv \
         spillover/results/species_names/species_names.csv \
         spillover/results/kernels/kernels_ranges.csv \
         spillover/results/urban/ghsl_smod_2020.tif \
         spillover/results/urban/ghsl_pop_2020.tif ; do
  if [ -e "$f" ]; then printf '  ok      %s\n' "$f"
  else                 printf '  MISSING %s\n' "$f"; fi
done
echo
echo "optional - the run goes on without them, with less in the output:"
for f in spillover/data/gazetteer/geonames_cities1000.csv ; do
  if [ -e "$f" ]; then printf '  ok      %s\n' "$f"
  else printf '  absent  %s\n' "$f"
       printf '          towns would be labelled by coordinates, not by name\n'
  fi
done
echo
echo "A MISSING line under results/ is not a data problem: 02-05 have to be run"
echo "once on Raven, or their results folders copied up with spillover/."
echo

# AND THE SAME QUESTION ASKED FROM INSIDE THE CONTAINER, which is the one that
# matters: apptainer mounts $HOME and the working directory and nothing else,
# so the symlink above is a dangling link in there unless --bind names the
# data folder. Checked outside only, this script said "ok" on 2026-12-29 while
# every one of 07's reads failed. 07_community.slrm passes the same --bind.
SIF=geospatial_latest_updated.sif
if [ -e "$SIF" ] && command -v apptainer >/dev/null 2>&1; then
  echo "and as the CONTAINER sees it (--bind $DATA):"
  if apptainer exec --cleanenv --bind "$PWD:$PWD" --bind "$DATA" "$SIF" \
       test -f spillover/data/kernels/Studies/Larus_ridibundus/9_distance_fits/9_distance_fits_parameters.csv
  then echo "  ok      spillover/data is readable inside the container"
  else echo "  BROKEN  spillover/data is NOT readable inside the container -"
       echo "          do not submit; the run would fail at the first species."
  fi
  echo
else
  echo "note: $SIF not found here, so the in-container check was skipped."
  echo "      module load apptainer/1.5.2 first, or copy the .sif to $(pwd)."
  echo
fi
echo "then:  sbatch --array=1 spillover/scripts/raven/07_community.slrm   # one site"
