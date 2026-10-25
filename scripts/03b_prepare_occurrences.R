### E4Warning
### Habitat suitability of European birds by month
### 03b - Clip, filter and thin occurrences per species
### Authors:  Anne K Scharf, Murat Biricik
### Based on scripts_old/02_OccDataPreparation.R
###
### Summary:
###   Takes raw GBIF occurrence data (one .rds per species from 02) and produces a
###   cleaned, spatially thinned version ready for modelling.  Three steps per species:
###
###   1. Filter in time and space.  Keeps only records from the last 10 complete years
###      (years_window) that fall inside the European study area polygon.
###
###   2. Spatial thinning per calendar month.  For each of the 12 calendar months,
###      all years' records for that month are pooled and spThin enforces a minimum
###      distance of occ_thin_km between retained points — removing spatial clustering
###      caused by observation effort.  Records from different years of the same month
###      compete against each other, but the year column is preserved so that
###      environmental annotation in 06 can match each record to the correct time.
###
###   3. Size control.  Before thinning the pool is capped at occ_max_prethin records
###      (random subsample); after thinning at occ_max_postthin.  Months with fewer
###      than occ_min_month records after thinning are dropped entirely — that
###      species × month combination will not be modelled.
###
###   Output: one .rds per species in dir_occ_prep, with columns x, y, year, month.
###   Reads e4w/data/species_exclusion.rds (from 03a) and pre-filters to non-excluded
###   species only, so SLURM array indices map directly to processable species.
###   Run 03c afterwards to finalise the exclusion table with "too few records".
###
### HPC: Yes — one SLURM array job per species.
###
### HPC submission (from /u/ascharf/ — the PARENT of the e4w/ folder):
###   cd /u/ascharf
###   mkdir -p e4w/messages
###   sbatch e4w/scripts/03b_prepare_occurrences.slrm                     # species 1-300
###   sbatch --array=301-600  e4w/scripts/03b_prepare_occurrences.slrm
###   sbatch --array=601-900  e4w/scripts/03b_prepare_occurrences.slrm
###   sbatch --array=901-1132 e4w/scripts/03b_prepare_occurrences.slrm    # check the number:
###                                    # species not excluded in data/species_exclusion.rds
###
### ---- Files and folders needed on the HPC (under /u/ascharf/) ----------------
###   e4w/scripts/
###     00_config_hpc.R
###     funcs.R
###     03b_prepare_occurrences.R
###     03b_prepare_occurrences.slrm     <- SLURM submission script
###
###   e4w/data/
###     species_exclusion.rds            <- produced by 03a (run locally first)
###
###   e4w/Europe.gpkg                    <- study area polygon
###
###   e4w/gbif_occurrence_data_per_species_eu_2016_2025/   <- all per-species .rds files
###
###   e4w/geospatial_latest_updated.sif  <- Apptainer container
###   (or geospatial_latest_updated.sif in /u/ascharf/ if the slrm path points there)
### ---------------------------------------------------------------------------
###
### Key references:
###   Spatial thinning (why — reduces sampling-bias effects on SDM performance):
###     Boria, R.A., Olson, L.E., Goodman, S.M. & Anderson, R.P. (2014). Spatial
###       filtering to reduce sampling bias can improve the performance of ecological
###       niche models. Ecological Modelling, 275, 73–77.
###       doi:10.1016/j.ecolmodel.2013.12.012
###
###   spThin (how — the thinning algorithm):
###     Aiello-Lammens, M.E., Boria, R.A., Radosavljevic, A., Vilela, B. &
###       Anderson, R.P. (2015). spThin: an R package for spatial thinning of
###       species occurrence records for use in ecological niche models.
###       Ecography, 38(5), 541–545. doi:10.1111/ecog.01132
###
###   Thinning distance (occ_thin_km = 2 km ≈ 2× the 1 km modeling resolution):
###     Veloz, S.D. (2009). Spatially autocorrelated sampling falsely inflates
###       measures of accuracy for presence-only niche models. Journal of
###       Biogeography, 36(12), 2290–2299. doi:10.1111/j.1365-2699.2009.02174.x
###
###   Minimum records threshold (occ_min_month = 10):
###     Wisz, M.S., Hijmans, R.J., Li, J., Peterson, A.T., Graham, C.H. &
###       Guisan, A. (2008). Effects of sample size on the performance of species
###       distribution models. Diversity and Distributions, 14(5), 763–773.
###       doi:10.1111/j.1472-4642.2008.00482.x
###     Hernandez, P.A., Graham, C.H., Master, L.L. & Albert, D.L. (2006). The
###       effect of sample size and species characteristics on performance of
###       different species distribution modeling methods. Ecography, 29(5),
###       773–785. doi:10.1111/j.0906-7590.2006.04700.x
###
###   occ_max_prethin / occ_max_postthin: computational caps, no specific
###     literature basis.

source("e4w/scripts/00_config_hpc.R")

message("=== 03b_prepare_occurrences.R ===")
message("  Clips, filters and spatially thins occurrences per species and calendar month.")
message("  Output: one .rds per species in dir_occ_prep.")
message("  HPC: Yes — one SLURM array job per species.")

library(dplyr)
library(sf)
library(spThin)

dir.create(dir_occ_prep, recursive = TRUE, showWarnings = FALSE)

Eu    <- read_study_area()
files <- list.files(path = dir_occ_raw, pattern = "\\.rds$")

excl_file <- "e4w/data/species_exclusion.rds"
if (!file.exists(excl_file)) stop("e4w/data/species_exclusion.rds not found — run 03a locally first.")
excl <- readRDS(excl_file)

# pre-filter: keep only species not excluded by 03a (hybrids and marine)
# array indices then map directly to processable species, with no wasted job slots
# species not found in the exclusion table (NA from match) are treated as not excluded
excl_flag        <- excl$exclusion[match(files, excl$file)]
n_not_in_table   <- sum(is.na(excl_flag))
files            <- files[is.na(excl_flag) | !excl_flag]

if (n_not_in_table > 0)
  message("  WARNING: ", n_not_in_table, " species not found in exclusion table ",
          "(re-run 03a if the GBIF folder changed).")
message("  Processing ", length(files), " species (after removing ",
        sum(excl$exclusion, na.rm = TRUE), " excluded).")

#-------------------------------------------------------------------------------

for (f in items_to_run(files)) {

  out_file <- file.path(dir_occ_prep, f)
  if (file.exists(out_file) && !overwrite) next

  sp <- species_from_file(f)
  message(sp)

  # get all observations
  Obs <- readRDS(file.path(dir_occ_raw, f))

  # records of this species only (other species were accidentally added to some GBIF tables)
  Obs <- as.data.frame(Obs)
  Obs <- Obs[Obs$species %in% sp, c("decimalLongitude", "decimalLatitude", "year", "month")]
  colnames(Obs) <- c("x", "y", "year", "month")

  # remove NAs & duplicates
  Obs <- distinct(na.omit(Obs))

  # keep the last 10 complete years
  Obs <- Obs[Obs$year %in% years_window, ]

  # exclude occurrences outside the study area
  if (nrow(Obs) > 0) {
    inside <- lengths(st_intersects(x = st_as_sf(x = Obs, coords = c("x", "y"), crs = 4326), y = Eu)) > 0
    Obs    <- Obs[inside, ]
  }

  # per calendar month
  Obs_prep <- Obs[0, ]

  for (mon in 1:12) {

    Obs_mon <- Obs[Obs$month == mon, ]

    # exclude months with insufficient number of observations
    if (nrow(Obs_mon) <= occ_min_month) next

    # limit number of occurrences before thinning
    set.seed(seed + mon)
    if (nrow(Obs_mon) > occ_max_prethin) Obs_mon <- Obs_mon[sample(nrow(Obs_mon), occ_max_prethin), ]

    # spatial thinning; the row names of the thinned records are their positions in Obs_mon,
    # so the full records (incl. year) can be taken back
    thinned <- thin(loc.data                 = Obs_mon,
                    long.col                 = "x",
                    lat.col                  = "y",
                    spec.col                 = "month",           # use month column as species
                    thin.par                 = occ_thin_km,
                    reps                     = 1,
                    locs.thinned.list.return = TRUE,
                    write.files              = FALSE,
                    write.log.file           = FALSE,
                    verbose                  = FALSE)[[1]]

    keep <- as.integer(rownames(thinned))
    stopifnot(all(Obs_mon$x[keep] == thinned$Longitude), all(Obs_mon$y[keep] == thinned$Latitude))
    Obs_mon <- Obs_mon[keep, ]

    # limit number of occurrences after thinning
    set.seed(seed + mon)
    if (nrow(Obs_mon) > occ_max_postthin) Obs_mon <- Obs_mon[sample(nrow(Obs_mon), occ_max_postthin), ]

    if (nrow(Obs_mon) < occ_min_month) next

    Obs_prep <- rbind(Obs_prep, Obs_mon)
  }

  rownames(Obs_prep) <- NULL
  saveRDS(object = Obs_prep, file = out_file)
}

################################################################################
