# E4Warning — install all R packages needed by HPC scripts
#
# Run this inside the Apptainer sandbox before re-packing the .sif
# (see using_apptainer.md for the full sandbox workflow):
#
#   apptainer build --sandbox foo/ geospatial_latest_updated.sif
#   apptainer shell --writable --fakeroot foo/
#     Rscript hsm/scripts/install_hpc_packages.R
#     exit
#   apptainer build geospatial_latest_updated.sif foo/
#   rm -rf foo/
#
# HPC scripts covered:
#   03b_prepare_occurrences.R   — clip, filter, thin occurrences
#   06_annotate_occurrences.R   — annotate with environment
#   07a_build_background_pool.R, 07b_sample_pseudoabsences.R  — target-group background PAs
#   08_build_prediction_layers.R — prediction rasters
#   09_fit_models.R             — biomod2 ensemble fitting
#   11a/11b/11c_predict_*.R   — project models onto maps (code: 11_predict_core.R)
#   (00_config.R and funcs.R are sourced by all of the above)

pkgs <- c(

  # -- spatial (sf, terra) -----------------------------------------------
  # used by: funcs.R, 03b, 06, 07b, 08, 11
  # likely already in rocker/geospatial; listed for completeness
  "sf",
  "terra",

  # -- data manipulation -------------------------------------------------
  # used by: 03b (distinct())
  "dplyr",

  # -- occurrence thinning -----------------------------------------------
  # used by: 03b
  # NOT in rocker/geospatial — must be installed
  "spThin",

  # -- species distribution modelling ------------------------------------
  # used by: 09, 11
  # NOT in rocker/geospatial — must be installed
  "biomod2",

  # -- biomod2 algorithm backends ----------------------------------------
  # biomod2 loads these internally when fitting; they must be present
  "mgcv",         # GAM  (usually in base R recommended packages)
  "gbm",          # GBM
  "maxnet",       # MAXNET (no Java needed, replaces MAXENT)
  "randomForest", # RF
  # GLM uses stats (base R) — no extra package needed

  # -- parallel fitting in biomod2 (nb.cpu > 1, used by 09) ----------------
  "doParallel",
  "foreach"

)

to_install <- pkgs[!pkgs %in% installed.packages()[, "Package"]]

if (length(to_install) == 0) {
  message("All packages already installed.")
} else {
  message("Installing: ", paste(to_install, collapse = ", "))
  install.packages(pkgs    = to_install,
                   lib     = "/usr/local/lib/R/site-library",
                   repos   = "https://cloud.r-project.org")
}

# verify
missing <- pkgs[!pkgs %in% installed.packages()[, "Package"]]
if (length(missing) > 0) {
  stop("The following packages failed to install: ", paste(missing, collapse = ", "))
} else {
  message("All packages verified.")
}
