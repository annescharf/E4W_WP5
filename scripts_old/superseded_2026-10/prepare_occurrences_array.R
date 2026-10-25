# E4Warning — wrapper for 03b_prepare_occurrences.R
#
# Filenames starting with a digit fail on the MPCDF cluster, so this wrapper
# is what the SLURM script actually calls.  commandArgs(trailingOnly=TRUE) is
# inherited by the sourced script, so items_to_run() inside 03b correctly picks
# up the $SLURM_ARRAY_TASK_ID passed from prepare_occurrences_array.slrm.
#
# Do not run this script directly for local (non-HPC) use — run 03b instead.

source("./e4w/scripts/03b_prepare_occurrences.R")
