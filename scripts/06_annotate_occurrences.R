### E4Warning
### Habitat suitability of European birds by month
### 06 - Annotating occurrences with the environment closest in time
### Authors: Safi K.
###
### Summary:
###   For every prepared occurrence record (from 03b), extracts the value of each
###   environmental variable (env_vars in 00_config.R) from the layer closest
###   in time to the observation (annotate_env() in funcs.R):
###     monthly variables — same calendar month of the nearest year; a missing month
###                         is not replaced by a neighbouring month (other season)
###     annual variables  — nearest year
###     static variables  — the single fixed layer
###   Ties go to the earlier year. A layer more than annot_max_year_gap years away
###   (00_config.R, default 2) is not used: the value is NA. A column "<name>_date"
###   records the date of the layer used for time-dependent variables (NA if none).
###   Records without a value (e.g. cloud-filtered NDVI, polar night in snow) keep
###   NA and are dropped at the model-fitting stage (09).
###
###   The script stops if a variable in env_vars has no files on disk at all, so that
###   all species, and presences (06) and pseudo-absences (07), get the same variables.
###   Remove a variable from env_vars if it is not available (e.g. Tmax, CanopyH).
###
###   Each species is written to a temporary file and renamed when complete, so a
###   job killed while writing leaves no broken file. An error in one species is
###   reported and the next species is processed (when run for all species).
###
###   Config: on the HPC (run from the parent of e4w/) e4w/scripts/00_config_hpc.R
###   is used, locally (run from the project folder) scripts/00_config.R.
###
### HPC: Yes — one SLURM array task per species via scripts/06_annotate.slrm
###   (~1136 species; submit in batches of at most 300 array tasks).
###
### Output: one .rds per species in dir_occ_annot (columns: x, y, year, month +
###   one column per variable + one _date column per time-dependent variable).
###
### Run for all species:              Rscript scripts/06_annotate_occurrences.R
### Run for species number i (SLURM): Rscript e4w/scripts/06_annotate_occurrences.R i

# HPC jobs run from the parent of e4w/, local runs from the project folder
if (file.exists("e4w/scripts/00_config_hpc.R")) {
  source("e4w/scripts/00_config_hpc.R")
} else {
  source("scripts/00_config.R")
}

message("=== 06_annotate_occurrences.R ===")
message("  Annotates each prepared occurrence with the environmental layer")
message("  closest in time (monthly, annual or static).")
message("  Output: one .rds per species in dir_occ_annot.")
message("  HPC: Yes — one SLURM array task per species (06_annotate.slrm).")

library(terra)

dir.create(dir_occ_annot, recursive = TRUE, showWarnings = FALSE)

files <- list.files(path = dir_occ_prep, pattern = "\\.rds$")

n_failed <- 0L

for (f in items_to_run(files)) {

  out_file <- file.path(dir_occ_annot, f)
  if (file.exists(out_file) && !overwrite) next

  ok <- tryCatch({
    Obs <- readRDS(file.path(dir_occ_prep, f))

    # species without usable records
    if (nrow(Obs) == 0) {
      TRUE
    } else {
      message(species_from_file(f))

      Obs <- annotate_env(pts = Obs, vars = env_vars)

      # temporary name first: a job killed mid-write leaves no broken file
      tmp_file <- paste0(out_file, ".part")
      saveRDS(object = Obs, file = tmp_file)
      file.rename(from = tmp_file, to = out_file)
    }
  }, error = function(e) {
    message("  ERROR ", f, ": ", conditionMessage(e))
    FALSE
  })

  if (!isTRUE(ok)) n_failed <- n_failed + 1L
}

# non-zero exit status, so failed tasks show up as FAILED in SLURM (sacct)
if (n_failed > 0) {
  message(n_failed, " species failed.")
  quit(save = "no", status = 1)
}

################################################################################
