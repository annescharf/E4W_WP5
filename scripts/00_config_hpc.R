### E4Warning
### Habitat suitability of European birds by month
### 00 - Settings shared by all steps  [HPC VERSION]
### Authors: Murat Biricik, Anne K Scharf
###
### Summary:
###   HPC variant of 00_config.R.  Identical in every way except that all
###   project-relative paths are prefixed with "e4w/" so that scripts can be
###   run with the working directory set to the PARENT of the project folder
###   (e.g. /u/ascharf/) rather than to the project root itself.
###
###   Use this file on MPCDF / Raven when submitting jobs from /u/ascharf/:
###     sbatch e4w/scripts/03b_prepare_occurrences.slrm
###   (and update wrapper scripts to source("e4w/scripts/00_config_hpc.R")).
###
###   The local version (00_config.R) is used when working inside /srv/aiwork/e4w/
###   (or /u/ascharf/e4w/ after copying) with the project root as working directory.
###
### HPC: No — this is a configuration file, not run directly.

# All HPC scripts are submitted from the PARENT of the e4w/ folder.
# Every script that sources this file must start with:
#   source("e4w/scripts/00_config_hpc.R")

#-------------------------------------------------------------------------------

# Input data

# one .rds file per species, as downloaded from GBIF (02_download_gbif.R)
# After running 02, update this to the new folder printed at the end of that script.
dir_occ_raw <- "e4w/data/gbif_occurrence_data_per_species_eu_2016_2025"

# study area polygon
eu_file <- "e4w/data/Europe.gpkg"

# species exclusion table (hybrid / marine from 03a, "too few records" from 03c);
# 06 and 07b skip the excluded species
excl_file <- "e4w/data/species_exclusion.rds"

# months in which each species is present in Europe (04a); 09 and 11 skip the others
presence_months_file <- "e4w/data/species_presence_months.rds"

# BirdLife range polygons, layer name "all_species"
#   botw_global_file: the global file as received from BirdLife (used by 04a, 04b, 10a, 10b)
#   botw_eu_file    : subset to the study species, produced by 10a (used by 10b, 11)
botw_global_file <- "e4w/data/species/BOTW_2025.gpkg"
botw_eu_file     <- "e4w/data/species/BOTW_2025_eu.gpkg"

# GBIF -> BirdLife name table (04b), used by 10a, 10b and 11; 10b caches the names it
# looks up online (Global Names Verifier) in syn_cache_file
syn_file       <- "e4w/data/species_name_synonyms.csv"
syn_cache_file <- "e4w/data/synonym_cache.rds"

#-------------------------------------------------------------------------------

# Environmental variables

# One row per variable. Add a row when a new data set is in the project folder.
#   name     : variable name used in the models
#   dir      : folder with the raster files (prefixed with e4w/ for HPC)
#   temporal : "monthly" (one file per month), "annual" (one file per year) or "static" (one file)
#   file     : for "monthly" & "annual" a format() pattern of the file names, e.g. "%Y_%m.tif"
#              for "static" the file name
#   categorical : TRUE for class data (e.g. soil type); not averaged over years
#
# Files are created by scripts/05i_process_env.R (sections A, B2, D2, E, F; raw files
# from 05f and 05h_download_env.R) and 05a-05e.
# Only variables whose files are actually on disk are used (layer_files() in funcs.R checks).
# ERA5 and snow require credentials run in the user's account (see CLAUDE.md).

env_vars <- data.frame(
  name        = c(
    # monthly climate (ERA5-Land, 05b_era5_year.R); Tmax is not available
    # (not in ERA5-Land monthly means, see 05b header) — add it here once downloaded
    "Temp", "Prec",
    # monthly snow cover (MODIS MOD10CM, section C2)
    "Snow",
    # monthly NDVI (on the HPC: data/env/global_MOD13A3.061__1km_monthly_NDVI_filtered_eu/,
    # cropped to Europe by 05d; new months added by 05e)
    "NDVI",
    # yearly NDVI indices: mean of valid months, max - min (computed from NDVI, section D2)
    "NDVI_mean", "NDVI_var",
    # yearly land-cover shares (Esri IO LULC 10 m → 1 km, section B)
    "LC_tree", "LC_crop", "LC_grass", "LC_built", "LC_wetland", "LC_bare", "LC_water",
    # yearly land-cover heterogeneity (Shannon diversity of 7 LC classes, section B2)
    "LC_heterogeneity",
    # static layers (section A)
    "Elev",
    # static distance to nearest water body (EU-Hydro vector, section E)
    "Dist_water",
    # artificial light at night: static mean of the available VIIRS EOG VNL annual
    # composites in years_window (section F; years correlate r = 0.97-0.99 in Europe)
    "ALAN"
  ),
  dir         = c(
    "e4w/data/env/era5",      "e4w/data/env/era5",
    "e4w/data/env/snow",
    "e4w/data/env/global_MOD13A3.061__1km_monthly_NDVI_filtered_eu",
    "e4w/data/env/ndvi_mean", "e4w/data/env/ndvi_variation",
    "e4w/data/env/land_cover_annual", "e4w/data/env/land_cover_annual",
    "e4w/data/env/land_cover_annual", "e4w/data/env/land_cover_annual",
    "e4w/data/env/land_cover_annual", "e4w/data/env/land_cover_annual",
    "e4w/data/env/land_cover_annual",
    "e4w/data/env/land_cover_heterogeneity",
    "e4w/data/env/elevation",
    "e4w/data/env/dist_water",
    "e4w/data/env/alan"
  ),
  temporal    = c(
    "monthly", "monthly",
    "monthly",
    "monthly",
    "annual", "annual",
    "annual", "annual", "annual", "annual", "annual", "annual", "annual",
    "annual",
    "static",
    "static",
    "static"
  ),
  file        = c(
    "temp_%Y_%m.tif", "prec_%Y_%m.tif",
    "snow_%Y_%m.tif",
    "%Y%m01.tif",
    "%Y.tif", "%Y.tif",
    "trees_%Y.tif", "crops_%Y.tif", "grass_shrub_%Y.tif",
    "built_%Y.tif", "wetland_%Y.tif", "bare_%Y.tif", "water_%Y.tif",
    "%Y.tif",
    "elevation.tif",
    "dist_water.tif",
    "alan_mean.tif"
  ),
  categorical = rep(FALSE, 17),
  stringsAsFactors = FALSE
)

#-------------------------------------------------------------------------------

# Time window — set by hand for each yearly run, not from today's date: a run that
# goes past 1 January would otherwise switch years half way (e.g. 11b would make maps
# of the "last complete year" from the incomplete layers of the new year)

year_running       <- 2026L                                  # current running year
year_last_complete <- year_running - 1                       # most recent complete year
years_window       <- (year_last_complete - 9):year_last_complete  # last 10 complete years
if (year_running != as.integer(format(Sys.Date(), "%Y")))
  message("NOTE: year_running is ", year_running, " (00_config), today is ", Sys.Date(),
          " — for a new yearly run, update year_running.")

#-------------------------------------------------------------------------------

# Occurrence preparation (03a–03c)

occ_min_month     <- 10     # min records per month — below this model quality drops sharply (Wisz et al. 2008)
occ_max_prethin   <- 4000   # subsample before thinning — computational cap, no literature basis
occ_thin_km       <- 2      # thinning distance ≈ 2× the 1 km modeling resolution (Boria et al. 2014; Veloz 2009)
occ_max_postthin  <- 2500   # subsample after thinning — computational cap, no literature basis

# Annotation (06, 07b)

annot_max_year_gap <- 2     # max. years between a record and its layer: monthly variables use the
                            # same calendar month of the nearest year, annual ones the nearest year;
                            # further away -> NA (2 covers land cover 2017-2023 for records 2016-2025)

# Pseudo-absences (07b) — target-group background,
# see docs/decisions/methods_review_07b_09.md

pa_n_background   <- 20000  # background points per species & month, the same number for every
                            # species: the background must sample all environments of the study
                            # area (Barbet-Massin et al. 2012: ~10,000; Valavi et al. 2022: 50,000)
pa_thin_km        <- 2      # one background point per grid cell of this size (km, on EPSG:3035;
                            # same distance as occ_thin_km for the presences)

# Prediction layers (08)

layer_agg_factor  <- 1      # 1 = native resolution (1 km); e.g. 5 = 5 km

# Range masks (10c) for the maps (11): pixels farther than mask_buffer_km from the
# species' BirdLife range (presence = extant, origin = native or introduced) are NA

mask_buffer_km    <- 200    # buffer around the range (km, geodesic); why 200 km (data and
                            # literature): docs/decisions/range_buffer_choice.md.
                            # 10c redoes masks made with another buffer, 11 stops if
                            # the masks do not match
mask_res_deg      <- 0.05   # resolution of the masks (EPSG:4326; ~5 km); the 200 km buffer
                            # does not need the detail of the 1 km maps

# Models (09) — see docs/decisions/methods_review_07b_09.md

mod_min_presences <- 10                    # minimum presences with complete environmental data
mod_algos         <- c("GAM", "GBM", "GLM", "MAXNET", "RFd")  # RFd = random forest with the
                                           # background down-sampled in each tree (Valavi et al. 2021)
mod_block_km      <- 100                   # size of the spatial blocks (km, EPSG:3035) used for the
                                           # test data and the cross-validation folds (Roberts et al. 2017)
mod_test_perc     <- 0.2                   # share of blocks kept back as independent test data
mod_cv_folds      <- 5                     # cross-validation folds (blocks assigned at random)
mod_pca_var       <- 0.95                  # PCA: keep the components explaining this share of variance
mod_metrics       <- c("BOYCE", "AUCroc", "TSS")  # evaluation metrics; BOYCE = continuous Boyce index,
                                           # the recommended measure for presence-only data (Leroy et al. 2018)
mod_ens_metric    <- "BOYCE"               # algorithms are selected and weighted in the ensemble by
mod_ens_min       <- 0.5                   # their mean cross-validation value of mod_ens_metric; only
                                           # algorithms with a mean >= mod_ens_min are used (project
                                           # choice: Boyce > 0 = better than random, 1 = perfect)

seed <- 12345

# Model quality classes (12): ensemble Boyce index and AUC on the independent test blocks
# of 09; a class needs both values. Boyce: -1 to 1, > 0 better than random (Hirzel et al.
# 2006); its cut-offs are a project convention (0.5 as in mod_ens_min; no published
# standard). AUC: the usual classes (0.6 fail / 0.7 poor / 0.8 fair / 0.9 good), used only
# as a minimum because AUC against background is not comparable between species (Lobo et
# al. 2008). See the header of 12_evaluate.R.
quality_classes <- data.frame(class     = c("good", "fair", "poor"),
                              boyce_min = c(0.7,    0.5,    0),      # Boyce >= (poor: > 0)
                              auc_min   = c(0.8,    0.7,    0.6))    # AUC >=
                                           # below "poor": "unreliable"
quality_few_pres <- 50                     # months with fewer presences are flagged "few data"

#-------------------------------------------------------------------------------

# Output folders

dir_occ_prep  <- "e4w/data/occ_prepared"        # 03b
dir_occ_annot <- "e4w/data/occ_annotated"       # 06
dir_pa        <- "e4w/data/pseudoabsences"      # 07b
bg_pool_file  <- "e4w/data/gbif_background.rds" # 07a: all-bird background pool, read by 07b
dir_layers    <- "e4w/data/prediction_layers"   # 08
dir_models    <- "e4w/results/models"           # 09
dir_eval      <- "e4w/results/evaluation"       # 09, 12
dir_maps      <- "e4w/results/maps"             # 11
dir_range_check <- "e4w/results/range_check"  # 10b
dir_range_masks <- "e4w/data/range_masks"     # 10c

# skip species / months whose output already exists
overwrite <- FALSE

#-------------------------------------------------------------------------------

source("e4w/scripts/funcs.R")

################################################################################
