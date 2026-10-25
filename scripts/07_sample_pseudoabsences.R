### Eu4Warning
### Habitat suitability of European birds by month
### 07 - Sampling & annotating pseudo-absences (target-group background)
### Authors: Safi K.
### Based on scripts_old/09_E4W_array_GlobusData.R
###
### Summary:
###   For each species and calendar month, pseudo-absence (background) points
###   are drawn using the TARGET-GROUP BACKGROUND approach: instead of sampling
###   random locations within the study area, points are drawn from all GBIF
###   bird-observation coordinates (class Aves, all species except the focal one).
###   This corrects for spatial observer-access bias: areas visited often by
###   birdwatchers appear dense in any species' records; using the full bird-record
###   set as the background matches that detection bias in the pseudo-absences.
###   A one-off background pool (data/gbif_background.rds) is built from
###   dir_occ_raw the first time the script runs and reused thereafter.
###
###   Per species & calendar month:
###   - draw pa_factor_sample × n_occ background points from same-month bird
###     records (fall back to all months if the target month is too sparse)
###   - remove points closer than pa_min_dist_deg to any occurrence of that month
###   - thin: one point per grid cell of pa_thin_deg (~2 km)
###   - keep pa_factor_keep × n_occ points
###   - assign years drawn from the years of that month's occurrences
###   - annotate with the environment closest in time (as in 06)
###
### HPC: Yes — one job per species, as with the other per-species scripts.
###
### Run for all species:              Rscript scripts/07_sample_pseudoabsences.R
### Run for species number i (SLURM): Rscript scripts/07_sample_pseudoabsences.R i
###
### Key reference:
###   Phillips, S.J., Dudík, M., Elith, J., Graham, C.H., Lehmann, A.,
###   Leathwick, J. & Ferrier, S. (2009). Sample selection bias and
###   presence-only distribution models: implications for background and
###   pseudo-absence data. Ecological Applications, 19(1), 181–197.
###   doi:10.1890/07-2153.1

source("scripts/00_config.R")

message("=== 07_sample_pseudoabsences.R ===")
message("  Draws target-group background pseudo-absences from all GBIF bird records,")
message("  removes points near presences, thins to ~2 km, and annotates with env data.")
message("  Output: one .rds per species in dir_pa.")
message("  HPC: Yes — one SLURM array job per species.")

library(sf)

dir.create(dir_pa, recursive = TRUE, showWarnings = FALSE)

#-------------------------------------------------------------------------------

# Build (once) or load the all-bird background pool from dir_occ_raw.
# Stores x, y, year, month for all Aves records in years_window.
# This pool is the same for every focal species; the focal species' own
# records are excluded species-by-species inside the loop.

bg_file <- "data/gbif_background.rds"
dir.create("data", showWarnings = FALSE)

if (file.exists(bg_file) && !overwrite) {

  bg_all <- readRDS(bg_file)
  message("Loaded background pool: ", nrow(bg_all), " records from ", dir_occ_raw)

} else {

  message("Building all-bird background pool from ", dir_occ_raw, " ...")
  raw_files <- list.files(path = dir_occ_raw, pattern = "\\.rds$", full.names = TRUE)

  bg_list <- lapply(raw_files, function(f) {
    d <- readRDS(f)
    d <- d[!is.na(d$decimalLongitude) & !is.na(d$decimalLatitude) & d$year %in% years_window, ]
    if (nrow(d) == 0) return(NULL)
    data.frame(species = d$species,
               x       = d$decimalLongitude,
               y       = d$decimalLatitude,
               year    = d$year,
               month   = d$month)
  })

  bg_all <- do.call(rbind, bg_list[!vapply(bg_list, is.null, logical(1))])
  bg_all <- bg_all[!is.na(bg_all$x) & !is.na(bg_all$y), ]
  saveRDS(object = bg_all, file = bg_file)
  message("Background pool saved: ", nrow(bg_all), " records, ",
          length(unique(bg_all$species)), " species.")

}

#-------------------------------------------------------------------------------

files <- list.files(path = dir_occ_annot, pattern = "\\.rds$")

for (f in items_to_run(files)) {

  out_file <- file.path(dir_pa, f)
  if (file.exists(out_file) && !overwrite) next

  sp <- species_from_file(f)
  message(sp)

  Obs    <- readRDS(file.path(dir_occ_annot, f))
  # background for this species = all other birds (exclude focal species)
  bg_sp  <- bg_all[bg_all$species != sp, ]

  PA <- NULL

  for (mon in sort(unique(Obs$month))) {

    Obs_mon <- Obs[Obs$month == mon, ]
    n_occ   <- nrow(Obs_mon)

    set.seed(seed + mon)

    # draw from target-group background (same month as the occurrences)
    bg_mon <- bg_sp[bg_sp$month == mon, c("x", "y")]

    # fall back to all months if too few same-month background points
    if (nrow(bg_mon) < pa_factor_sample * n_occ) {
      bg_mon <- bg_sp[, c("x", "y")]
    }

    n_draw <- min(pa_factor_sample * n_occ, nrow(bg_mon))
    pts    <- bg_mon[sample(nrow(bg_mon), size = n_draw, replace = FALSE), ]

    # remove points too close to the records
    pts <- remove_close_pas(occ = Obs_mon, pa = pts, dist = pa_min_dist_deg)

    # thinning
    pts <- grid_thin(pts = pts, cell = pa_thin_deg)

    # keep pa_factor_keep times more than records
    if (nrow(pts) > pa_factor_keep * n_occ) {
      pts <- pts[sample(nrow(pts), pa_factor_keep * n_occ), ]
    }

    # time of the pseudo-absences: same distribution of years as the records
    pts$year  <- Obs_mon$year[sample(n_occ, nrow(pts), replace = TRUE)]
    pts$month <- mon

    PA <- rbind(PA, pts)
  }

  # annotate with the environment closest in time
  PA <- annotate_env(pts = PA, vars = env_vars)

  rownames(PA) <- NULL
  saveRDS(object = PA, file = out_file)
}

################################################################################
