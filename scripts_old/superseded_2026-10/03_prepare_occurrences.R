### Eu4Warning
### Habitat suitability of European birds by month
### 03 - Preparation of occurrence data
### Authors: Safi K.
### Based on scripts_old/02_OccDataPreparation.R
###
### Summary:
###   Builds and saves data/species_exclusion.rds: a table of every species file
###   in dir_occ_raw flagged as excluded (TRUE/FALSE) with a reason:
###     "hybrid"          — GBIF hybrid taxa (file name contains _x_)
###     "marine"          — pelagic seabirds with no land habitat (genus list below)
###     "too few records" — no calendar month clears occ_min_month after thinning
###   Excluded species are skipped; all others are clipped to the study area,
###   filtered to years_window, and thinned per calendar month (spThin).
###   Records of all years of a calendar month are thinned together so the
###   year column is preserved for environment annotation in 07.
###   The "too few records" flag is set after the loop by inspecting output files;
###   when running as a SLURM array job, run once sequentially afterwards to
###   complete the exclusion table.
###
### HPC: Yes — one SLURM array job per species.
###
### Run for all species:              Rscript scripts/03_prepare_occurrences.R
### Run for species number i (SLURM): Rscript scripts/03_prepare_occurrences.R i
###
### Key reference:
###   Aiello-Lammens, M.E., Boria, R.A., Radosavljevic, A., Vilela, B. &
###     Anderson, R.P. (2015). spThin: an R package for spatial thinning of
###     species occurrence records for use in ecological niche models.
###     Ecography, 38(5), 541–545. doi:10.1111/ecog.01132

source("scripts/00_config.R")

message("=== 03_prepare_occurrences.R ===")
message("  Builds species_exclusion.rds (hybrids, marine, too few records),")
message("  then clips and spatially thins occurrences per species and month.")
message("  Output: one .rds per species in dir_occ_prep + data/species_exclusion.rds.")
message("  HPC: Yes — one SLURM array job per species.")

library(dplyr)
library(sf)
library(spThin)

dir.create(dir_occ_prep, recursive = TRUE, showWarnings = FALSE)

# study area
Eu <- read_study_area()

# species files
files <- list.files(path = dir_occ_raw, pattern = "\\.rds$")

#-------------------------------------------------------------------------------

# Species exclusion table

# Genera of truly pelagic seabirds: their records in Europe are at sea, so
# terrestrial habitat-suitability models are not meaningful for them.
marine_genera <- c(
  # Diomedeidae — albatrosses
  "Diomedea", "Thalassarche", "Phoebastria", "Phoebetria",
  # Procellariidae — fulmars, petrels, shearwaters
  "Fulmarus", "Daption", "Pterodroma", "Puffinus", "Ardenna", "Calonectris", "Bulweria",
  # Hydrobatidae / Oceanitidae — storm petrels
  "Hydrobates", "Oceanodroma", "Oceanites", "Pelagodroma", "Fregetta",
  # Phaethontidae — tropicbirds
  "Phaethon",
  # Fregatidae — frigatebirds
  "Fregata",
  # Sulidae — gannets and boobies
  "Morus", "Sula"
)

excl_file <- "data/species_exclusion.rds"
dir.create("data", showWarnings = FALSE)

excl <- data.frame(
  file      = files,
  species   = species_from_file(files),
  exclusion = FALSE,
  reason    = NA_character_,
  stringsAsFactors = FALSE
)

# hybrids: GBIF writes hybrid names as "Genus sp1 x Genus sp2"; after sp_file() → _x_
is_hybrid <- grepl(pattern = "_x_", x = files, fixed = TRUE)
excl$exclusion[is_hybrid] <- TRUE
excl$reason[is_hybrid]    <- "hybrid"

# marine: genus (first word of the file name) matches a known pelagic genus
genera    <- sub(pattern = "_.*$", replacement = "", x = files)
is_marine <- genera %in% marine_genera & !excl$exclusion
excl$exclusion[is_marine] <- TRUE
excl$reason[is_marine]    <- "marine"

message(sum(is_hybrid), " hybrid(s) and ", sum(is_marine),
        " marine species flagged for exclusion.")

saveRDS(object = excl, file = excl_file)

#-------------------------------------------------------------------------------

for (f in items_to_run(files)) {

  # skip hybrids and marine species
  if (excl$exclusion[excl$file == f]) {
    message(species_from_file(f), " — excluded: ", excl$reason[excl$file == f])
    next
  }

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

    # limit number of occurrences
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

    # limit number of occurrences
    set.seed(seed + mon)
    if (nrow(Obs_mon) > occ_max_postthin) Obs_mon <- Obs_mon[sample(nrow(Obs_mon), occ_max_postthin), ]

    # check
    if (nrow(Obs_mon) < occ_min_month) next

    Obs_prep <- rbind(Obs_prep, Obs_mon)
  }

  rownames(Obs_prep) <- NULL
  saveRDS(object = Obs_prep, file = out_file)
}

#-------------------------------------------------------------------------------

# "Too few records": scan all output files and flag species whose prepared file
# is empty (no month cleared occ_min_month after thinning).
# Safe in sequential mode; when using SLURM, re-run without an array index after
# all jobs finish to complete the exclusion table.

is_array_job <- length(commandArgs(trailingOnly = TRUE)) > 0

if (!is_array_job) {
  for (f in files[!excl$exclusion]) {
    out <- file.path(dir_occ_prep, f)
    if (file.exists(out) && nrow(readRDS(out)) == 0) {
      excl$exclusion[excl$file == f] <- TRUE
      excl$reason[excl$file == f]    <- "too few records"
    }
  }
  saveRDS(object = excl, file = excl_file)
  message("Exclusion table updated: ", sum(excl$exclusion), " of ", nrow(excl),
          " species excluded (", excl_file, ").")
}

################################################################################
