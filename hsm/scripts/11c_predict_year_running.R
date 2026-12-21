### E4Warning
### Habitat suitability of European birds by month
### 11c - Predictions: habitat suitability maps for each month of the running year with layers
### Authors: Kamran Safi, Anne K Scharf
### Based on scripts_old/09_E4W_array_GlobusData.R
###
### Summary:
###   Each month of the running year (year_running) for which 08 has made prediction
###   layers; the other months are skipped and made when 11c is run again after 08 has
###   added their layers (maps already made are skipped).
###   Projects the ensemble model of 09 of every species x month onto these layers and
###   sets pixels outside the BirdLife range + 200 km (10c) to NA. The code is in
###   11_predict_core.R (shared with 11a, 11b, 11c; its header describes the details).
###   Output: dir_maps/<set>/<species>_<MM>.tif (habitat suitability 0-1000, INT2U);
###   one log per species x month in dir_maps/logs/<set>/. Status of all three sets:
###   11d_check_predictions.R.
###   11a, 11b and 11c are independent and can run at the same time.
###
### HPC: Yes — one WHOLE NODE per SLURM array task (11c_predict_year_running.slrm): 32
###   slices, 16 species x months per node at a time. ~1 h per species x month with
###   all 5 algorithms (local test, extrapolated), ~5 h per slice (11b, measured); see the .slrm.
###
### Run: Rscript hsm/scripts/11c_predict_year_running.R                    # locally: all, 1 process
###      Rscript hsm/scripts/11c_predict_year_running.R 1 1 4              # locally: all, 4 processes
###      Rscript e4w/scripts/11c_predict_year_running.R i 32 16        # HPC: slice i of 32, 16 processes

# HPC jobs run from the parent of e4w/, local runs from the project folder
# (the config also loads funcs.R)
if (file.exists("e4w/scripts/00_config_hpc.R")) {
  dir_code <- "e4w/scripts"
  source(file.path(dir_code, "00_config_hpc.R"))
} else {
  dir_code <- "hsm/scripts"
  source(file.path(dir_code, "00_config.R"))
}

message("=== 11c_predict_year_running.R ===")
message("  HPC: Yes — one whole node per SLURM array task (11c_predict_year_running.slrm).")

pred_set <- year_running
source(file.path(dir_code, "11_predict_core.R"))

################################################################################
