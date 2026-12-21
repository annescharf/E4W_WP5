### E4Warning
### Habitat suitability of European birds by month
### 07b - Sampling & annotating pseudo-absences (target-group background)
### Authors: Anne K Scharf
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
###   The background pool (bg_pool_file) is built once by 07a (records inside the
###   study area, without duplicates); this script stops if it does not exist.
###
###   Per species & calendar month:
###   - draw 2 × pa_n_background points from the same-month bird records of all
###     other species (fall back to all months if the month has too few records)
###   - thin: one point per grid cell of pa_thin_km (km on the equal-area LAEA Europe
###     projection, EPSG:3035), the same distance as the thinning of the presences (03b);
###     if fewer than pa_n_background remain, draw more (up to 10 × pa_n_background)
###   - keep pa_n_background points (fewer only if fewer are left after thinning)
###   - assign years drawn from the years of that month's occurrences
###   - annotate with the environment closest in time (as in 06)
###
###   Why a fixed, large number for every species (pa_n_background, default 20,000):
###   in presence-background models the background is a sample of the environments
###   available in the study area, not a set of "probable absences". It has to be large
###   enough to represent all environments of Europe, also for species with few records
###   (Barbet-Massin et al. 2012; Valavi et al. 2022). Presences and background get the
###   same total weight in 09 (biomod2 prevalence = 0.5), so the ratio does not matter.
###   For the same reason, background points close to the records are NOT removed: the
###   background includes the places the species uses, and with a target-group
###   background removing them would remove background exactly in the well-surveyed
###   places where the species occurs, partly undoing the bias correction.
###   See docs/decisions/methods_review_07b_09.md.
###
###   Alternative not used (for now): eBird complete checklists instead of GBIF.
###   GBIF records are presence-only: a missing record does not mean the species was
###   absent, so absences are approximated by the background drawn here, and observer
###   effort is only accounted for indirectly (through the target group). Many European
###   bird records in GBIF come from eBird, whose observers can report "complete
###   checklists" (all species they detected and identified). From those, non-detections
###   can be inferred as absences, and the effort of each checklist (duration, distance,
###   number of observers, time of day) can be included in the model. Using complete
###   checklists with effort covariates improved species distribution models more than
###   any other data-processing step (Johnston et al. 2021, Divers. Distrib. 27: 1265-1277).
###   Costs: the eBird Basic Dataset is requested from eBird under its own terms, records
###   from other sources (observation.org, national schemes, ...) would be dropped, so
###   coverage may be thinner in some countries, and 03b, 07 and 09 would change to a
###   presence-absence (encounter-rate) model. Decision 2026-10-26: stay with GBIF data.
###
###   Each species is written to a temporary file and renamed when complete, so a
###   job killed while writing leaves no broken file. An error in one species is
###   reported and the next species is processed (when run for all species).
###
###   Config: on the HPC (run from the parent of e4w/) e4w/scripts/00_config_hpc.R
###   is used, locally (run from the project folder) scripts/00_config.R.
###
### HPC: Yes — one SLURM array task per species via scripts/07b_sample_pseudoabsences.slrm
###   (one task per file in dir_occ_annot; submit in batches of at most 300 array tasks).
###   Each task loads the whole background pool (~1-2 GB in memory).
###
### Output: one .rds per species in dir_pa (columns: x, y, year, month + one column
###   per variable + one _date column per time-dependent variable, as in 06).
###
### Species: the files in dir_occ_annot (from 06) minus the species marked
###   exclusion = TRUE in excl_file (data/species_exclusion.rds, 03a/03c), so a
###   species excluded after 03b/06 ran (e.g. new marine genera) is skipped. The
###   SLURM array index is the position in this list (printed at the start).
###
### ---- Files and folders needed on the HPC (under /u/ascharf/) ----------------
###   geospatial_latest_updated.sif        <- Apptainer container (R with sf, terra),
###                                           in /u/ascharf/ (the folder sbatch is run from)
###   e4w/scripts/
###     00_config_hpc.R                    <- paths, env_vars, pa_* settings, overwrite
###     funcs.R                            <- drop_excluded(), grid_thin(), annotate_env()
###     07b_sample_pseudoabsences.R
###     07b_sample_pseudoabsences.slrm     <- SLURM submission script
###   e4w/data/
###     species_exclusion.rds              <- from 03a + 03c (excl_file)
###     gbif_background.rds                <- from 07a (bg_pool_file)
###     occ_annotated/                     <- from 06, one .rds per species (dir_occ_annot)
###     env/                               <- the same layers 06 used (env_vars in 00_config_hpc.R);
###                                           the script stops if a folder has no files:
###       era5/                            temp_YYYY_MM.tif, prec_YYYY_MM.tif   (05b)
###       snow/                            snow_YYYY_MM.tif                      (05c)
###       global_MOD13A3.061__1km_monthly_NDVI_filtered_eu/  YYYYMM01.tif    (05d/05e)
###       ndvi_mean/, ndvi_variation/      YYYY.tif                              (05i)
###       land_cover_annual/               trees_/crops_/grass_shrub_/built_/wetland_/
###                                        bare_/water_YYYY.tif                  (05a)
###       land_cover_heterogeneity/        YYYY.tif                              (05i)
###       elevation/elevation.tif, dist_water/dist_water.tif, alan/alan_mean.tif (05i)
###   e4w/messages/                        <- SLURM log folder (mkdir -p e4w/messages)
###
###   Written: e4w/data/pseudoabsences/<species>.rds (dir_pa), read by 09.
### ---------------------------------------------------------------------------
###
### Run for all species:              Rscript hsm/scripts/07b_sample_pseudoabsences.R
### Run for species number i (SLURM): Rscript e4w/scripts/07b_sample_pseudoabsences.R i
###
### Key references:
###   Barbet-Massin, M., Jiguet, F., Albert, C.H. & Thuiller, W. (2012). Selecting
###   pseudo-absences for species distribution models: how, where and how many?
###   Methods in Ecology and Evolution, 3, 327–338. doi:10.1111/j.2041-210X.2011.00172.x
###   Johnston, A. et al. (2021). Analytical guidelines to increase the value of community
###   science data: an example using eBird data to estimate species distributions.
###   Diversity and Distributions, 27, 1265–1277. doi:10.1111/ddi.13271
###   Valavi, R., Guillera-Arroita, G., Lahoz-Monfort, J.J. & Elith, J. (2022). Predictive
###   performance of presence-only species distribution models: a benchmark study with
###   reproducible code. Ecological Monographs, 92, e01486. doi:10.1002/ecm.1486
###   Phillips, S.J., Dudík, M., Elith, J., Graham, C.H., Lehmann, A.,
###   Leathwick, J. & Ferrier, S. (2009). Sample selection bias and
###   presence-only distribution models: implications for background and
###   pseudo-absence data. Ecological Applications, 19(1), 181–197.
###   doi:10.1890/07-2153.1

# HPC jobs run from the parent of e4w/, local runs from the project folder
if (file.exists("e4w/scripts/00_config_hpc.R")) {
  source("e4w/scripts/00_config_hpc.R")
} else {
  source("hsm/scripts/00_config.R")
}

message("=== 07b_sample_pseudoabsences.R ===")
message("  Draws target-group background pseudo-absences from all GBIF bird records,")
message("  thins to 2 km, keeps pa_n_background per month, and annotates with env data.")
message("  Output: one .rds per species in dir_pa.")
message("  HPC: Yes — one SLURM array task per species (07b_sample_pseudoabsences.slrm).")

library(sf)

dir.create(dir_pa, recursive = TRUE, showWarnings = FALSE)

files <- list.files(path = dir_occ_annot, pattern = "\\.rds$")
files <- drop_excluded(files = files)   # species excluded after 06 ran
message("  ", length(files), " species (array indices 1-", length(files), ").")
todo  <- items_to_run(files)
todo  <- todo[overwrite | !file.exists(file.path(dir_pa, todo))]

if (length(todo) == 0) {
  message("Nothing to do (output exists or index outside the species list).")
  quit(save = "no", status = 0)
}

#-------------------------------------------------------------------------------

# Background pool from 07a (x, y, year, month of all Aves records in years_window).
# The focal species' own records are excluded species-by-species inside the loop.

if (!file.exists(bg_pool_file))
  stop("Background pool ", bg_pool_file, " not found — run 07a_build_background_pool.R first.")

bg_all <- readRDS(bg_pool_file)
message("Loaded background pool: ", nrow(bg_all), " records from ", bg_pool_file)

#-------------------------------------------------------------------------------

n_failed <- 0L

for (f in todo) {

  out_file <- file.path(dir_pa, f)

  ok <- tryCatch({

    sp <- species_from_file(f)
    message(sp)

    Obs <- readRDS(file.path(dir_occ_annot, f))

    # species without usable records
    if (nrow(Obs) == 0) {
      TRUE
    } else {

      # background for this species = all other birds (exclude focal species)
      bg_sp <- bg_all[bg_all$species != sp, ]

      PA <- NULL

      for (mon in sort(unique(Obs$month))) {

        Obs_mon <- Obs[Obs$month == mon, ]
        n_occ   <- nrow(Obs_mon)

        set.seed(seed + mon)

        # draw from target-group background (same month as the occurrences)
        bg_mon <- bg_sp[bg_sp$month == mon, c("x", "y")]

        # fall back to all months if too few same-month background points
        if (nrow(bg_mon) < pa_n_background) {
          message("  month ", mon, ": only ", nrow(bg_mon), " background records, using all months")
          bg_mon <- bg_sp[, c("x", "y")]
        }

        # draw twice the target number and thin (one point per pa_thin_km cell); thinning
        # removes many points in well-surveyed areas, so draw again (up to 5 rounds) until
        # the target is reached or the records of the month are used up
        idx <- sample(nrow(bg_mon))   # random order of all records of the month
        pts <- bg_mon[0, ]
        for (round in 1:5) {
          used <- min(round * 2 * pa_n_background, length(idx))
          pts  <- grid_thin(pts = bg_mon[idx[seq_len(used)], ], cell_km = pa_thin_km)
          if (nrow(pts) >= pa_n_background || used == length(idx)) break
        }

        if (nrow(pts) < pa_n_background) {
          message("  month ", mon, ": ", nrow(pts), " background points after thinning (target ",
                  pa_n_background, ")")
        }
        pts <- pts[seq_len(min(nrow(pts), pa_n_background)), ]

        # time of the pseudo-absences: same distribution of years as the records
        pts$year  <- Obs_mon$year[sample(n_occ, nrow(pts), replace = TRUE)]
        pts$month <- mon

        PA <- rbind(PA, pts)
      }

      # annotate with the environment closest in time
      PA <- annotate_env(pts = PA, vars = env_vars)

      rownames(PA) <- NULL

      # temporary name first: a job killed mid-write leaves no broken file
      tmp_file <- paste0(out_file, ".part")
      saveRDS(object = PA, file = tmp_file)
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
