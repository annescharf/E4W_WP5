################################################################################
### Eu4Warning
### Habitat suitability of European birds by month - pipeline v2
### v00 - Settings shared by all steps
###
### Run every step from the project folder (e4w), e.g. Rscript scripts/v2/v02_env_layers.R
### Order: v01 -> v02 -> v03 -> v04 -> v05 -> v06 (see scripts/v2/README.md)

suppressPackageStartupMessages({
  library(data.table)
  library(terra)
})
.libPaths(c("~/R/library", .libPaths()))   # gbm is in the user library on kn-m-c003

#-------------------------------------------------------------------------------

# Input data

dir_occ_raw <- "gbif_ocurrence_data_per_species_all_eu"   # one .rds per species
eu_file     <- "Europe.gpkg"                              # study area

#-------------------------------------------------------------------------------

# Environmental variables (environmental_variables_proposal.md, core set)
#
# One row per variable. THE FOLDERS AND FILE NAMES ARE PLACEHOLDERS: set them to the files
# as they are saved after the download. v02 stops with a list of what is missing.
#   name      : name used in the models
#   dir       : folder with the raster files
#   temporal  : "monthly" (one file per month), "annual" (one file per year) or "static" (one file)
#   file      : monthly / annual: format() pattern of the file names (%Y = year, %m = month)
#               static: the file name
#   transform : "none" or "log1p" (e.g. precipitation)
#   resample  : how a layer is brought onto the grid if it is not on it already:
#               "bilinear" (continuous), "average" (finer data, e.g. 10 m shares), "near"
#   priority  : covariate screening keeps the variable with the lower number of a correlated pair
#
# Monthly layers must be the value of that month (e.g. mean temperature, % snow days).
# Annual land-cover layers are shares (0-100 %) of the grid cell.

env_vars <- rbindlist(list(
  list("tmean",    "env/ERA5L_1km/t2m",           "monthly", "t2m_%Y-%m.tif",            "none",  "bilinear",  1),
  list("prec",     "env/ERA5L_1km/tp",            "monthly", "tp_%Y-%m.tif",             "log1p", "bilinear",  2),
  list("snow",     "env/snow_cover",              "monthly", "snow_%Y-%m.tif",           "none",  "average",   3),
  list("ndvi",     "global_MOD13A3.061__1km_monthly_NDVI_filtered", "monthly", "%Y%m01.tif", "none", "bilinear", 4),
  list("ndvi_cum", "env/ndvi_dhi",                "annual",  "ndvi_cum_%Y.tif",          "none",  "bilinear",  8),
  list("ndvi_var", "env/ndvi_dhi",                "annual",  "ndvi_var_%Y.tif",          "none",  "bilinear",  9),
  list("lc_tree",  "env/landcover",               "annual",  "trees_%Y.tif",             "none",  "average",   5),
  list("lc_crop",  "env/landcover",               "annual",  "crops_%Y.tif",             "none",  "average",   6),
  list("lc_grass", "env/landcover",               "annual",  "rangeland_%Y.tif",         "none",  "average",  10),
  list("lc_built", "env/landcover",               "annual",  "built_%Y.tif",             "none",  "average",   7),
  list("lc_wet",   "env/landcover",               "annual",  "flooded_veg_%Y.tif",       "none",  "average",  11),
  list("lc_bare",  "env/landcover",               "annual",  "bare_%Y.tif",              "none",  "average",  13),
  list("canopy",   "env/canopy_height",           "static",  "canopy_height_2020.tif",   "none",  "average",  12),
  list("elev",     "env/DEM",                     "static",  "Elev.tif",                 "none",  "average",  14)
))
setnames(env_vars, c("name", "dir", "temporal", "file", "transform", "resample", "priority"))
# extras of the proposal, add as rows when downloaded, e.g.
#  list("conifer",  "env/HRL_DLT",      "static", "conifer_share.tif", "none", "average", 15)
#  list("rugged",   "env/DEM",          "static", "rugged.tif",        "none", "average", 16)
#  list("dist_wat", "env/surface_water","annual", "dist_water_%Y.tif", "log1p","bilinear",17)
#  list("nightl",   "env/black_marble", "annual", "nightlights_%Y.tif","log1p","average", 18)

#-------------------------------------------------------------------------------

# Time window (computed from today's date)

year_running       <- as.integer(format(Sys.Date(), "%Y"))
year_last_complete <- year_running - 1
years_window       <- (year_last_complete - 9):year_last_complete   # last 10 complete years

# Prediction sets
#   "avg"                 : average month over years_window (monthly layers: mean of that calendar
#                           month; annual layers: mean of the years; static as is)
#   year_last_complete    : each month of the most recent complete year
#   year_running          : each month of the running year for which ALL monthly layers exist
# Annual layers of a year that is not (yet) available are taken from the closest year.
pred_sets <- c("avg", as.character(year_last_complete), as.character(year_running))

#-------------------------------------------------------------------------------

# Grid: 30 arc-seconds (about 1 km), the resolution of the aim and of keeper_HSM.
# For a quick run on one machine use grid_res <- 1/24 (about 5 km).
grid_res <- 1 / 120
grid_ext <- c(-10, 31.5 + 1 / 12, 35, 71)

#-------------------------------------------------------------------------------

# Species: all birds except marine families
marine_families <- c("Alcidae", "Diomedeidae", "Fregatidae", "Hydrobatidae", "Oceanitidae",
                     "Phaethontidae", "Procellariidae", "Stercorariidae", "Sulidae")

# Records (v01)
occ_max_uncert_m <- 1000    # drop records with a coordinate uncertainty above this (unknown kept)

# Models (v04), per species and calendar month
mod_min_pres    <- 30       # at least this many presence cell-years with complete covariates
mod_max_pres    <- 3000     # random subsample above this
mod_n_bg        <- 20000    # target-group background points per calendar month
mod_cor_max     <- 0.7      # of two covariates with |Spearman r| above this the one with the
                            # higher priority number is dropped (Dormann et al. 2013)
mod_cv_block    <- 2        # spatial blocks of this size (degrees) ...
mod_cv_folds    <- 4        # ... randomly assigned to this many folds
mod_gbm_trees   <- 400
mod_gbm_depth   <- 3
mod_gbm_shrink  <- 0.1

# Quality of a model (held-out data, ensemble), see README:
#   good : Boyce >= q_boyce_min, CV AUC >= q_auc_min and temporal AUC >= q_auc_min
#   fair : CV AUC >= 0.55 and Boyce >= 0
#   poor : the rest
q_auc_min   <- 0.60
q_boyce_min <- 0.50

n_cores <- 5      # kn-m-c003 (32 GB, shared with the desktop): at most 5 workers
seed    <- 12345

#-------------------------------------------------------------------------------

# Output folders
dir_out   <- "results_v2b"
dir_occ   <- file.path(dir_out, "occ")       # v01 records on the grid
dir_env   <- file.path(dir_out, "env")       # v02 layers on the grid, per set and month
dir_annot <- file.path(dir_out, "annot")     # v03 covariates of records and background
dir_mod   <- file.path(dir_out, "models")    # v04 one .rds per species
dir_maps  <- file.path(dir_out, "maps")      # v05 maps/<set>/<Genus_species>_<MM>.tif
dir_check <- file.path(dir_out, "check")     # v06 tables, figures, report
for (d in c(dir_occ, dir_env, dir_annot, dir_mod, dir_maps, dir_check)) dir.create(d, recursive = TRUE, showWarnings = FALSE)

overwrite <- FALSE   # skip outputs that exist

#-------------------------------------------------------------------------------
# Helpers used by several steps

sp_file <- function (sp) gsub(pattern = "[^A-Za-z0-9]+", replacement = "_", x = sp)

grid_template <- function () {
  rast(xmin = grid_ext[1], xmax = grid_ext[2], ymin = grid_ext[3], ymax = grid_ext[4],
       resolution = grid_res, crs = "EPSG:4326")
}

# items for this run: all, or the ones given as numbers on the command line (SLURM array)
items_to_run <- function (items) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) == 0) return(items)
  i <- as.integer(args)
  items[i[!is.na(i) & i >= 1 & i <= length(items)]]
}

# Layers on the grid (written by v02):
#   <dir_env>/monthly/<var>_<YYYY-MM>.tif   every month of a monthly variable
#   <dir_env>/annual/<var>_<YYYY>.tif       every year of an annual variable
#   <dir_env>/static/<var>.tif
#   <dir_env>/avg/<var>_<MM>.tif            average calendar month (monthly variables)
#   <dir_env>/avg/<var>.tif                 mean over years_window (annual variables)
#   <dir_env>/mask.tif                      study area cells with all static and average layers

# years with an annual layer on the grid
annual_years <- function (var) {
  f <- list.files(file.path(dir_env, "annual"), pattern = paste0("^", var, "_[0-9]{4}\\.tif$"))
  as.integer(sub(pattern = ".*_([0-9]{4})\\.tif$", replacement = "\\1", x = f))
}

# layer file of a variable for a prediction set ("avg" or a year) and month;
# annual variables of a year: the closest year on hand
env_path <- function (var, set, month) {
  v <- env_vars[name == var]
  if (v$temporal == "static") return(file.path(dir_env, "static", paste0(var, ".tif")))
  if (set == "avg") {
    if (v$temporal == "annual") return(file.path(dir_env, "avg", paste0(var, ".tif")))
    return(file.path(dir_env, "avg", sprintf("%s_%02d.tif", var, month)))
  }
  if (v$temporal == "annual") {
    yrs <- annual_years(var)
    if (length(yrs) == 0) return(NA_character_)
    y <- yrs[which.min(abs(yrs - as.integer(set)))]
    return(file.path(dir_env, "annual", sprintf("%s_%d.tif", var, y)))
  }
  file.path(dir_env, "monthly", sprintf("%s_%s-%02d.tif", var, set, month))
}

# TRUE if all layers of a set and month exist
set_month_ready <- function (set, month) {
  f <- vapply(X = env_vars$name, FUN = env_path, FUN.VALUE = "", set = set, month = month)
  all(!is.na(f) & file.exists(f))
}

################################################################################
