### E4Warning
### Habitat suitability of European birds by month
### 07a - Build the target-group background pool for the pseudo-absences
### Authors: Anne K Scharf
### Based on scripts_old/09_E4W_array_GlobusData.R
###
### Summary:
###   Collects the coordinates of all GBIF bird records (class Aves, all species in
###   dir_occ_raw) in years_window into one table (species, x, y, year, month) and
###   saves it as bg_pool_file. 07b draws the target-group background
###   pseudo-absences of every species from this pool (see 07b for the approach).
###   The pool is the same for every species, so it is built once here, before the
###   07b array job: if every array task built it, hundreds of tasks would read all
###   raw files and write the same file at the same time.
###
###   The pool is cleaned like the presences in 03b, so that presences and
###   pseudo-absences come from the same area and the same kind of records:
###   - records without coordinates, year or month are dropped (~20 % of the raw
###     records have no month; they cannot be matched to a calendar month)
###   - exact duplicates (same species, x, y, year, month) are dropped, within and
###     across files (some GBIF tables also contain records of other species)
###   - only records inside the study area polygon (Europe.gpkg) are kept; without
###     this, points in e.g. North Africa or Turkey (inside the raster extent) would
###     get environmental values that no presence can have
###
###   Reads ~1230 files with ~39 million records (~30-60 min, mostly the study-area
###   test); the pool needs ~1-2 GB of memory.
###
### HPC: Optional — one single job (07a_build_background_pool.slrm), or run locally
###   and copy bg_pool_file to the HPC.
###
### ---- Files and folders needed on the HPC (under /u/ascharf/) ----------------
###   geospatial_latest_updated.sif        <- Apptainer container (R with sf, dplyr),
###                                           in /u/ascharf/ (the folder sbatch is run from)
###   e4w/scripts/
###     00_config_hpc.R                    <- paths, years_window, overwrite
###     funcs.R                            <- read_study_area()
###     07a_build_background_pool.R
###     07a_build_background_pool.slrm     <- SLURM submission script
###   e4w/data/Europe.gpkg                 <- study area polygon (eu_file)
###   e4w/data/gbif_occurrence_data_per_species_eu_2016_2025/
###                                        <- raw GBIF files, one .rds per species (dir_occ_raw,
###                                           from 02); ALL species, the excluded ones too:
###                                           every bird record counts as observer effort
###   e4w/messages/                        <- SLURM log folder (mkdir -p e4w/messages)
###
###   Written: e4w/data/gbif_background.rds (bg_pool_file), read by 07b.
### ---------------------------------------------------------------------------
###
### Run locally:  Rscript hsm/scripts/07a_build_background_pool.R
### Run on HPC:   sbatch e4w/scripts/07a_build_background_pool.slrm   (from the parent of e4w/)

# HPC jobs run from the parent of e4w/, local runs from the project folder
if (file.exists("e4w/scripts/00_config_hpc.R")) {
  source("e4w/scripts/00_config_hpc.R")
} else {
  source("hsm/scripts/00_config.R")
}

message("=== 07a_build_background_pool.R ===")
message("  Builds the all-bird background pool used by 07b.")
message("  Output: ", bg_pool_file)
message("  HPC: Optional — one single job.")

if (file.exists(bg_pool_file) && !overwrite) {
  message("Background pool exists, nothing to do (set overwrite = TRUE to rebuild): ", bg_pool_file)
} else {

  dir.create(dirname(bg_pool_file), recursive = TRUE, showWarnings = FALSE)

  message("Building all-bird background pool from ", dir_occ_raw, " ...")
  raw_files <- list.files(path = dir_occ_raw, pattern = "\\.rds$", full.names = TRUE)
  if (length(raw_files) == 0) stop("No .rds files in ", dir_occ_raw)

  Eu <- read_study_area()

  bg_list <- lapply(raw_files, function(f) {
    d <- readRDS(f)
    d <- data.frame(species = d$species,
                    x       = d$decimalLongitude,
                    y       = d$decimalLatitude,
                    year    = d$year,
                    month   = d$month)
    d <- d[!is.na(d$x) & !is.na(d$y) & !is.na(d$month) & d$year %in% years_window, ]
    d <- dplyr::distinct(d)
    if (nrow(d) == 0) return(NULL)

    # inside the study area (as in 03b); tested once per distinct location
    xy     <- unique(d[, c("x", "y")])
    inside <- lengths(sf::st_intersects(x = sf::st_as_sf(x = xy, coords = c("x", "y"), crs = 4326),
                                        y = Eu)) > 0
    xy_in  <- paste(xy$x[inside], xy$y[inside])
    d      <- d[paste(d$x, d$y) %in% xy_in, ]
    if (nrow(d) == 0) return(NULL)

    return(d)
  })

  bg_all <- do.call(rbind, bg_list[!vapply(bg_list, is.null, logical(1))])
  rm(bg_list)

  # records of the same species found in more than one file
  bg_all <- dplyr::distinct(bg_all)

  # temporary name first: a job killed mid-write leaves no broken file
  tmp_file <- paste0(bg_pool_file, ".part")
  saveRDS(object = bg_all, file = tmp_file)
  file.rename(from = tmp_file, to = bg_pool_file)

  message("Background pool saved: ", nrow(bg_all), " records, ",
          length(unique(bg_all$species)), " species.")
}

################################################################################
