### E4Warning
### Habitat suitability of European birds by month
### 06 - Annotating occurrences with the environment closest in time
### Authors: Anne K Scharf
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
###   (00_config.R, default 2) is not used.
###
###   How records on an empty (NA) cell get a value
###   ---------------------------------------------
###   Why: 09 drops every record with NA in any variable. Without filling, records
###   on the coast (land layers end at the coastline: beaches, harbours, mudflats,
###   lagoons) and winter records in the north (NDVI is NA under clouds) were lost,
###   e.g. 18.5 % of Calidris falcinellus and 22 % of Plectrophenax nivalis records.
###   For each record and variable, the value is taken from the first step that gives one:
###     1. The record's own cell in the layer closest in time.
###     2. Own cell empty: the mean of the valid cells among its 8 neighbours, on the
###        layer's own grid (~1 km away for the 1/120° layers, ~11 km for ERA5-Land
###        at 0.1°, ~5 km for snow at 0.05°). Fills coastal records. Skipped for
###        categorical variables (env_vars$categorical), where a mean makes no sense.
###     3. Still empty: steps 1-2 in the next-closest layer in time — for monthly
###        variables the SAME calendar month of another year, never a neighbouring
###        month — up to annot_max_year_gap years away, nearest first, earlier year
###        on ties. Fills cloud gaps in NDVI and snow.
###     4. Still empty: NA (records more than one cell from land, e.g. at sea, or
###        without data in any year, e.g. NDVI in the polar night). These records are
###        dropped at the model-fitting stage (09).
###   The column "<name>_date" holds the date of the layer the value finally came
###   from (NA if none), so step 3 can be traced. For each species and variable the
###   log prints the % still NA and how many values came from steps 2 and 3.
###   Tested on 40 species (299 k records, NDVI + elevation): NA fell from 3.7 % to
###   0.1 % (NDVI) and from 2.9 % to 0.04 % (elevation); 91 % of NDVI values come
###   from the record's own year, 9 % from 1 year away, 0.1 % from 2 years away.
###   Implemented in annotate_env() (funcs.R), so pseudo-absences (07b) are treated
###   the same way.
###
###   The script stops if a variable in env_vars has no files on disk at all, so that
###   all species, and presences (06) and pseudo-absences (07b), get the same variables.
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
###   (~524 species: the files in dir_occ_prep without the species marked exclusion = TRUE
###   in excl_file, data/species_exclusion.rds, so a species excluded after 03b ran is
###   skipped; submit in batches of at most 300 array tasks).
###
### Output: one .rds per species in dir_occ_annot (columns: x, y, year, month +
###   one column per variable + one _date column per time-dependent variable).
###
### Run for all species:              Rscript hsm/scripts/06_annotate_occurrences.R
### Run for species number i (SLURM): Rscript e4w/scripts/06_annotate_occurrences.R i

# HPC jobs run from the parent of e4w/, local runs from the project folder
if (file.exists("e4w/scripts/00_config_hpc.R")) {
  source("e4w/scripts/00_config_hpc.R")
} else {
  source("hsm/scripts/00_config.R")
}

message("=== 06_annotate_occurrences.R ===")
message("  Annotates each prepared occurrence with the environmental layer")
message("  closest in time (monthly, annual or static).")
message("  Output: one .rds per species in dir_occ_annot.")
message("  HPC: Yes — one SLURM array task per species (06_annotate.slrm).")

library(terra)

dir.create(dir_occ_annot, recursive = TRUE, showWarnings = FALSE)

files <- list.files(path = dir_occ_prep, pattern = "\\.rds$")
files <- drop_excluded(files = files)   # species excluded after 03b ran (e.g. new marine genera)
message("  ", length(files), " species (array indices 1-", length(files), ").")

n_failed <- 0L

for (f in items_to_run(files)) {

  out_file <- file.path(dir_occ_annot, f)
  if (file.exists(out_file) && !overwrite) next

  ok <- tryCatch({
    Obs <- readRDS(file.path(dir_occ_prep, f))
    # row numbers removed by na.omit() in 03b (up to ~250 000 per species): not needed
    attr(Obs, "na.action") <- NULL

    # species without usable records (excluded in 03b): no output file
    if (nrow(Obs) == 0) {
      message(species_from_file(f), ": no records, skipped")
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
