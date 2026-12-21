### E4Warning
### Habitat suitability of European birds by month
### 03c - Finalise species exclusion table
### Authors: Anne K Scharf
###
### Summary:
###   Scans all output files written by 03b and flags species whose prepared file
###   has zero rows (no calendar month cleared occ_min_month after thinning) as
###   "too few records" in data/species_exclusion.rds.
###   Run once locally after all 03b SLURM array jobs have finished.
###
### HPC: No — fast sequential scan of existing output files.
###
### Run: Rscript hsm/scripts/03c_finalise_exclusion_table.R

source("hsm/scripts/00_config.R")

message("=== 03c_finalise_exclusion_table.R ===")
message("  Scans 03b output and flags 'too few records' in data/species_exclusion.rds.")
message("  Run once locally after all 03b array jobs have finished.")
message("  HPC: No.")

excl_file <- "hsm/data/species_exclusion.rds"
if (!file.exists(excl_file)) stop("hsm/data/species_exclusion.rds not found — run 03a first.")
excl <- readRDS(excl_file)

files <- list.files(path = dir_occ_raw, pattern = "\\.rds$")

for (f in files[!excl$exclusion]) {
  out <- file.path(dir_occ_prep, f)
  if (file.exists(out) && nrow(readRDS(out)) == 0) {
    excl$exclusion[excl$file == f] <- TRUE
    excl$reason[excl$file == f]    <- "too few records"
  }
}

saveRDS(object = excl, file = excl_file)
message("Exclusion table finalised: ", sum(excl$exclusion), " of ", nrow(excl),
        " species excluded (", excl_file, ").")

################################################################################
