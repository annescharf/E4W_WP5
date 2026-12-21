#!/bin/bash
# E4Warning — copy the files needed for the presentation from Raven (HPC) to the project
# folder. Run on the machine with the project folder (not on the HPC):
#   bash /home/ascharf/Downloads/move2clustr/transfer_presentation_data.sh
# or copy single lines from this file into the terminal.
#
# Before: check the size of the maps on the HPC (in the folder that contains e4w/):
#   du -sh e4w/results/maps/2025 > e4w/messages/maps_2025_size.txt
#
# Outside the MPG network, add the MPCDF gateway to each rsync line:
#   rsync -ahvP -e "ssh -J anneks@gate1.mpcdf.mpg.de" ...
#
# rsync can be run again at any time: it only copies what is new or changed, and -P
# resumes interrupted files.

set -e

HPC=anneks@raven.mpcdf.mpg.de:/raven/u/anneks/e4w
PROJ=/home/ascharf/Downloads/move2clustr

cd "$PROJ"
mkdir -p results/maps data

# Needed: the maps of 2025 (11b) -> results/maps/2025/
rsync -ahvP "$HPC/results/maps/2025" results/maps/

# Needed: the exclusion table updated by 09b (replaces the local, older one)
rsync -ahvP "$HPC/data/species_exclusion.rds" data/

# Useful: model quality tables of 12 (csv, txt, pdf; without the many *_mMM.rds files)
rsync -ahvP --exclude='*.rds' "$HPC/results/evaluation" results/

# Useful: status of the predictions (11d)
rsync -ahvP "$HPC/results/predict_status.*" results/

# Range check of 10b (range_coverage.csv, range_coverage_no_range.txt, plots/): the HPC
# files replace the local ones of the same name (from a local test run of 10b); the
# local range_buffer_distances.csv/.rds (range_buffer_check.R) are kept, as rsync
# deletes nothing
rsync -ahvP "$HPC/results/range_check" results/
