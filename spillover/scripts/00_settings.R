### E4Warning
### Spillover
### 00 - Settings: the paths and constants shared between scripts
### Authors: Anne K Scharf
###
### STRIPPED 2026-12-25. The first build's settings file was 1327 lines and 127
### objects: four report sites, region handling, run hashing, two weightings,
### Esri land cover, start weights, a dozen command-line switches. The model is
### being rebuilt for a narrower aim, so rather than carry all of that along and
### quietly inherit decisions nobody has taken again, this file was cut back to
### what the scripts that exist TODAY actually use, and will be grown again one
### entry at a time as each is needed. The full original is in the git history
### of `spillover/archive/scripts/00_settings.R` (it was moved to this path on
### 2026-12-25, so `git log --follow` reaches it).
###
### What was kept, and why: when this file was stripped, `01_download_layers.R`
### was the only script that sourced it (every script 01-09 does now), and `codetools::findGlobals` says it needs exactly five
### variables from it - ghsl_dir, ghsl_epoch, proba_raw_dir, ramsar_file and
### urban_extent - plus region_name (assigned conditionally in the original, so
### the automatic scan missed it) and the function grid_template(), which
### writes `data/grid_template_1km.tif`.
###
### WHAT IS DELIBERATELY NOT HERE, so nobody looks for it:
###   sites / active_site / outbreak_date   the aim is now one pixel at each of
###                                         3-4 places, typed in; the places are
###                                         question 1.7 and are NOT a
###                                         setting yet
###   region / get_region / run hashing /   belong to the first build's run
###   start_weight / site_id / --weights=   machinery, retired with it
###   wet_source / urban_source             the comparison switches; the Esri
###                                         land-cover route is not rebuilt
###   L_km / stay_km / min_p / tail_quant / the kernel constants. They live in
###   fit_key / prob_floor_log10            00_kernel_functions.R's arguments,
###                                         and the scripts that need them say
###                                         so locally. When a script needs them
###                                         shared, move them here - once.
###
### GROWN 2026-12-25, by the rule above ("one entry at a time as each is
### needed"): kernel_dir, epi_source_file, epi_file and n_days_max moved in when
### 03_epi_parameters.R came back out of the archive and 05 and 06 each needed
### them too; abundance_year and hsm_set became the two YEARS of the model, which
### are not the same year and now say so; epi_days() and epi_weights() came with
### 03, so that W(s,d) is computed in ONE place and not once per script.
###
### NEVER RUN: sourced by 01-09 (08 and 09 through 00_urban_functions.R). The
### two side_*.R scripts do NOT source it. See scripts/README.md
### for which scripts are the pipeline and in what order.

#-------------------------------------------------------------------------------
# where the input data sits
#
# Everything under spillover/data/ is either delivered by a person or fetched by
# 01; spillover/data/README.md says which, for every folder.

# Ramsar site polygons, fetched by 01 from the RSIS GeoServer.
ramsar_file <- file.path("spillover", "data", "ramsar", "features_published",
                         "features_publishedPolygon.shp")

# Copernicus/PROBA 100 m land cover 2019, the seasonal and permanent water
# shares, fetched by 01. (zenodo.org/records/11164943)
proba_raw_dir <- file.path("spillover", "data", "ERProbaLLC2019Water")

# The dispersal kernels, as delivered: {kernel_dir}/Studies/{Genus_species}/
kernel_dir <- file.path("spillover", "data", "kernels")

# The crosswalk of species names across the four deliveries, written by
# 02_species_names.R. Every script that has to name a species in more than one
# source reads it through name_as() below, so no script carries a synonym list.
names_file <- file.path("spillover", "results", "species_names", "species_names.csv")

# The estimated WNV infection parameters as delivered (03 reads this), and the
# per-species table 03 writes from them (05, 06 and 07 read that).
epi_source_file <- file.path("spillover", "data", "estimated_WNV_infection_parameters",
                             "WNV_uncalibrated_T6_dispersal_parameters.xlsx")
epi_file <- file.path("spillover", "results", "epidemiology",
                      "wnv_epi_parameters_kernel_species.csv")

# Habitat suitability maps, {set}/{Genus_species}_{MM}.tif on the ~1 km grid.
# A copy of hsm/results/maps/ - hsm/ itself is read-only.
hsm_dir <- file.path("spillover", "data", "hsm_maps")

# WHICH map supplies the GRID GEOMETRY, and nothing else. Any map will do: they
# all share one grid, and grid_template() reads only the geometry, never a
# value. In the first build these were derived from the outbreak date; that tied
# the grid to a site, which no longer exists. They are plain constants now, and
# are NOT the per-place dates of the new aim (question 1.7).
#
# CHANGED 2026-12-28 from "2025" to "2023", the day the 2023 set landed on disk
# (open question 6.2). 2023 is now THE set: Anne Scharf said the same evening
# that the 2025 results are no longer wanted, so there is nothing to compare and
# nothing to preserve. A rerun overwrites the 2025 surfaces in place, which is
# the intended outcome. The older set is still in spillover/data/hsm_maps/2025/
# and --hsm-set=2025 would still read it; nothing in the project asks for it.
hsm_set   <- "2023"
hsm_month <- 1L

#-------------------------------------------------------------------------------
# THE TWO YEARS OF THE MODEL, both 2023 since 2026-12-28
#
# A run is dated by a DAY (the detection), and the two spatial data sets it
# reads are vintages, not dates. They were different years until the 2023
# suitability set arrived on 2026-12-28; they are now the same year, and the
# same year as the default date (2023-08-30). They are still two settings,
# because either can be pointed at another vintage:
#
#   abundance_year  the epoch of the weekly eBird layers. It is part of the
#                   FOLDER NAMES (Geotiff_index_{year}_aligned,
#                   ebird_index_average_reference_{year}), so changing it points
#                   at a different delivery, and there is only one on disk today.
#                   The week is matched on MONTH AND DAY alone, so the year of
#                   the detection never has to equal this one.
#   hsm_set         the suitability maps, {hsm_dir}/{set}/{species}_{MM}.tif.
#                   "2023" since 2026-12-28, when that set was delivered and
#                   replaced the 2025 one. A set name rather than a year of
#                   observation (the maps are monthly, not dated), but this set
#                   MATCHES the abundance epoch, which is why it is the one
#                   used.
#
# They are settings and not constants because the answer to "which year is this
# result for?" is "2023 for the suitability, the abundance and the date, and
# here is which vintage each of the other layers has" - the PROBA water (2019)
# and the GHSL settlement and population (epoch 2020) are still off-year
# (questions 6.2 and 6.6).
# --abundance-year= is taken by 02 and 05, --hsm-set= by 05, 06 and 07, and each
# writes what it used into its output.
abundance_year <- 2023L

#-------------------------------------------------------------------------------
# the epidemiology (written by 03, read by 05, 06 and 07)
#
# THE PROVIDER'S CAP, and it is theirs, not ours. details_table.txt says: "You
# can use a maximum of 5 or 6 days post-infection, as any species go over 5 days
# considering the Latent period (L) + Infectious period (D). So, after 5 days,
# species can not be infectious anymore, and there is no need to model more than
# 5 days of dispersion from an amplifciaiton or outbreak focus."
#
# SIX, the upper of the two the txt allows (Anne Scharf, 2026-12-27, restoring
# the archived default after it had been tightened to 5 during the rebuild
# without an entry in the log). The longest window in the delivered table is
# 4.42 days (Sarkidiornis melanotos; 4.23 days, Mareca penelope, among the 191
# species that have a kernel), so the cap does not bind on these data at
# either value; 6 keeps it a guard rail that sits one day above the data rather
# than one that could cut a recalibrated table short. epi_days() warns when it
# ever does bind, so a truncation can never be silent.
n_days_max <- 6L

#-------------------------------------------------------------------------------
# where output goes

# 01 writes the cropped GHSL layers here (the raw zips go to data/ghsl/, a path
# 01 defines itself). 08 and 09 read these, through 00_urban_functions.R.
ghsl_dir <- file.path("spillover", "results", "urban")

# THE PLACE NAMES of the patch bars of 08 and 09 (Anne Scharf, 2026-12-29).
# GHS-SMOD and GHS-POP carry a class and a head count per cell and no name
# anywhere, so a built-up patch could only be labelled by its coordinates. 01
# writes this table from the GeoNames `cities1000` dump (CC BY 4.0, every
# populated place of at least 1000 inhabitants), cropped to urban_extent;
# place_of() in 00_urban_functions.R reads it. It is optional: without it the
# bars fall back to the coordinates, as they did before.
gazetteer_file <- file.path("spillover", "data", "gazetteer",
                            "geonames_cities1000.csv")

#-------------------------------------------------------------------------------
# the study area and the layers' vintage

# The whole modelled area, as xmin, xmax, ymin, ymax in degrees. 01 crops the
# downloaded layers to it. This is the extent of grid_template_1km.tif.
urban_extent <- c(-10, 31.5, 35, 71)

# Only a label: it names the area in 01's log messages. The first build set it
# from the active site, and fell back to "EU" when there was none; with the site
# machinery gone, "EU" is all that is left.
region_name <- "EU"

# GHS-SMOD and GHS-POP epoch (JRC release R2023A, named in 01 itself).
ghsl_epoch <- 2020L

#-------------------------------------------------------------------------------
# the 1 km grid
#
# The ~1 km grid (1/120 degree, EPSG:4326) as GEOMETRY ONLY, so a script that
# needs the grid needs nothing else. It is taken once from a suitability map and
# cached in grid_template_file - a single-value INT1U raster of about 100 kB -
# so the grid can be had without the 34 GB of maps. Delete the file to rebuild.

grid_template_file <- file.path("spillover", "data", "grid_template_1km.tif")

# SIMPLIFIED 2026-12-25: the original took a `reg` argument and cropped to the
# active region. grid_template() always called it with reg = NULL, so the whole
# region branch - and with it get_region(), the site table and the country-code
# handling - was dead weight and is gone.
hsm_grid <- function(month = hsm_month, set = hsm_set, dir = hsm_dir) {
  f <- list.files(path = file.path(dir, set), full.names = TRUE,
                  pattern = sprintf("_%02d\\.tif$", month))[1]
  if (is.na(f))
    stop("no suitability map for month ", month, " in ", file.path(dir, set))
  terra::rast(terra::rast(x = f))            # geometry only, no values
}

#-------------------------------------------------------------------------------
# the daily epidemiological weight
#
# W(s,d) = P(s) * I(s) * f(s,d),  f(s,d) = max(0, min(d, L+D) - max(d-1, L))
#
# as details_table.txt prescribes. f is the fraction of day d the bird spends
# infectious: 0 while it is still latent, 1 in the middle of the window, a part
# day at each end - the window is NOT rounded to whole days. P is the probability
# that the bird reaches infectious viraemia at all and I how infectious it is on
# average while it does; together they are what used to be called host
# competence, and they are constant over the days.
#
# The bird FLIES THROUGHOUT: the latent period is handled by the weight, not by
# holding the bird at the wetland, because a latent bird is travelling and
# becomes infectious wherever it has got to by then.
#
# This lives here, and not in a script, so that the formula exists ONCE. Both
# functions read 03's table (epi_file), never the delivered xlsx.

read_epi <- function(file = epi_file) {
  if (!file.exists(file))
    stop("the epidemiology table is missing: ", file,
         "\n  run: Rscript spillover/scripts/03_epi_parameters.R")
  data.table::fread(file)
}

# how many days a species is flown for: to the end of its window, capped
epi_days <- function(sp, epi = read_epi(), cap = n_days_max) {
  i <- match(sp, epi$species)
  # a cap that binds is a species cut short, and it is said out loud: the
  # delivered table reaches 4.42 days and never trips this, but a recalibrated
  # one could, and a quietly shortened window would look like an answer
  over <- which(!is.na(i) & ceiling(epi$infectious_to_day[i]) > cap)
  if (length(over))
    warning("n_days_max = ", cap, " cuts the viraemic window of ",
            length(over), " species short: ",
            paste(sprintf("%s (L + D = %.2f d)", sp[over],
                          epi$infectious_to_day[i][over]), collapse = ", "))
  d <- pmin(ceiling(epi$infectious_to_day[i]), cap)
  # a species that never becomes infectious is flown for one day and weighted 0,
  # rather than for however many days its (reversed) window happens to span
  d[!is.na(i) & epi$infectious_to_day[i] <= epi$infectious_from_day[i]] <- 1L
  d[is.na(d)] <- 1L
  stats::setNames(as.integer(pmax(d, 1L)), sp)
}

# one row per species and day: inf_fraction f, p_exceed P, intensity I, and the
# TWO weights a surface can be multiplied by.
#
#   weight       W(s,d)  = P(s) * I(s) * f(s,d)   expected infectious bird-days
#   weight_prob  Wp(s,d) = P(s) *        f(s,d)   a PROBABILITY, in [0, 1]
#
# WHY TWO (Anne Scharf, 2026-12-28). The maps are drawn as the chance the virus
# is in a cell, so the quantity they colour has to be a probability. W is not
# one: I(s) = AUC excess / D is a mean excess viraemia, a viral LOAD, so
# p_d(x) * W(s,d) is an intensity-weighted expectation and p_d(x) * W(s,d) can
# exceed 1 in principle. Dropping I leaves
#   p_d(x) * P(s) * f(s,d) = Pr(the bird is in cell x on day d AND is
#                               infectious on day d),
# which is EXACT - two independent facts about one bird, no Poisson step and no
# approximation - and lies in [0, 1] because p_d sums to 1 over the grid and
# P, f are both in [0, 1].
#
# I is NOT discarded: the bird-days surfaces are still built with W and still
# written, and the two differ by exactly the constant I(s) (0.62 .. 1.39 over
# the 150 species flown, median 1.01), so either can be had from the other.
# See the decision log, 2026-12-28, and the comparison in
# spillover/results/checks/option1_vs_option2/.
epi_weights <- function(sp, days = NULL, epi = read_epi()) {
  if (is.null(days)) days <- epi_days(sp = sp, epi = epi)
  data.table::rbindlist(lapply(seq_along(sp), function(i) {
    r  <- epi[species == sp[i]]
    dd <- seq_len(days[[i]])
    if (nrow(r) != 1 || is.na(r$prob_exceedance))
      stop("no WNV parameters for ", sp[i], " in ", epi_file,
           " - it cannot be modelled (03 reports which species are uncovered)")
    f <- pmax(0, pmin(dd, r$infectious_to_day) - pmax(dd - 1, r$infectious_from_day))
    data.table::data.table(species = sp[i], day = dd, inf_fraction = f,
                           p_exceed = r$prob_exceedance,
                           intensity = r$infectious_intensity,
                           latent_days = r$latent_period_days,
                           infectious_days = r$infectious_duration_days,
                           n_days = days[[i]],
                           weight = r$prob_exceedance * r$infectious_intensity * f,
                           weight_prob = r$prob_exceedance * f)
  }))
}

#-------------------------------------------------------------------------------
# species names across the four deliveries
#
# The four sources spell the same bird differently and not in the same way as
# each other (the maps file the gulls under the new names and the little bittern
# under the old one). 02_species_names.R resolves every name they use against
# the eBird 2024 taxonomy; these two functions are how a script asks it a
# question. NO SCRIPT SHOULD CARRY A SYNONYM LIST (decision 2026-12-26).
#
#   name_key(x)            any spelling -> the eBird species code, the key
#   name_as(x, "hsm")      any spelling -> the spelling THAT source uses, which
#                          is what a file path needs; NA if the source does not
#                          have the species at all

read_names <- function(file = names_file) {
  if (!file.exists(file))
    stop("the species-name crosswalk is missing: ", file,
         "\n  run: Rscript spillover/scripts/02_species_names.R")
  data.table::fread(file)
}

# long form: every spelling anyone uses -> code. A source cell can hold two
# names where eBird has since merged two of a delivery's species.
.name_long <- function(names_tab) {
  cols <- c("species_ebird_2024", grep("_name$", names(names_tab), value = TRUE))
  out <- data.table::rbindlist(lapply(cols, function(cl) {
    v <- names_tab[[cl]]
    keep <- !is.na(v) & nzchar(v)
    data.table::data.table(
      name = unlist(strsplit(v[keep], " | ", fixed = TRUE)),
      code = rep(names_tab$code[keep], lengths(strsplit(v[keep], " | ", fixed = TRUE))))
  }))
  unique(out)
}

name_key <- function(x, names_tab = read_names()) {
  lg <- .name_long(names_tab)
  stats::setNames(lg$code[match(x, lg$name)], x)
}

name_as <- function(x, source, names_tab = read_names()) {
  cl <- paste0(source, "_name")
  if (!cl %in% names(names_tab))
    stop("no such source in the crosswalk: ", source, " (have: ",
         paste(sub("_name$", "", grep("_name$", names(names_tab), value = TRUE)),
               collapse = ", "), ")")
  v <- names_tab[[cl]][match(name_key(x = x, names_tab = names_tab), names_tab$code)]
  v[!is.na(v) & !nzchar(v)] <- NA_character_
  two <- !is.na(v) & grepl(" | ", v, fixed = TRUE)
  if (any(two)) {
    # the delivery holds this species twice, under two names eBird has merged.
    # Taking the first silently would pick a file by alphabetical luck, and for
    # the maps the two copies are built on SPLIT records (hsm/docs/
    # improvements_next_run.md), so the choice changes the numbers.
    warning(sum(two), " species are in the ", source,
            " delivery under two names; the first is used: ",
            paste(sprintf("%s [%s]", x[two], v[two]), collapse = "; "))
    v[two] <- sub(" \\|.*$", "", v[two])
  }
  stats::setNames(v, x)
}

grid_template <- function(ext = NULL, file = grid_template_file) {
  if (!file.exists(file)) {
    g <- hsm_grid()
    terra::writeRaster(x = terra::init(g, 1), filename = file, datatype = "INT1U",
                       overwrite = TRUE,
                       gdal = c("COMPRESS=DEFLATE", "PREDICTOR=2", "TILED=YES"))
    message("grid template written from the suitability maps: ", file)
  }
  r <- terra::rast(x = file)
  if (!is.null(ext)) r <- terra::crop(x = r, y = terra::ext(ext))
  terra::rast(r)                             # geometry only, no values
}

#-------------------------------------------------------------------------------
# Writing a shared table without erasing the rest of it
#
# Every summary table in this project used to be written whole by `fwrite()`, so
# a run with --sites= or --species= left the table holding that subset while the
# figures of the other sites sat beside it, and nothing said so. The rows this
# run produced REPLACE the rows with the same keys and leave the others alone
# (2026-12-27). Deliberately re-running a case therefore updates it; running one
# case no longer erases the rest.
write_keyed <- function(dt, file, keys) {
  if (file.exists(file) && nrow(dt)) {
    old <- tryCatch(data.table::fread(file, colClasses = list(character = keys)),
                    error = function(e) NULL)
    # THE COLUMN SETS NEED NOT MATCH (fixed 2026-12-28). Until today the merge
    # below ran only when the old and new tables had identical column names,
    # and anything else fell through to a bare `message()` and a whole-file
    # overwrite - so adding ONE column silently deleted every other site's
    # rows. `abund_scale` was added to community_stats.csv on 2026-12-28 and
    # did exactly that: the Haringvliet run of 20:05 erased Doñana and Valle
    # Averto. `rbindlist(fill = TRUE)` below already handles differing columns,
    # so the guard was stricter than the code it protected. A column missing on
    # one side becomes NA for those rows, which is the truth about them.
    if (!is.null(old) && nrow(old) && all(keys %in% names(old))) {
      new_keys <- unique(dt[, ..keys])
      keep <- old[!new_keys, on = keys]
      only_old <- setdiff(names(old), names(dt))
      only_new <- setdiff(names(dt), names(old))
      if (length(only_old) || length(only_new))
        message("  merging ", basename(file), " across a column change",
                if (length(only_new)) paste0("; new: ", paste(only_new, collapse = ", ")),
                if (length(only_old)) paste0("; only in the rows already there: ",
                                             paste(only_old, collapse = ", ")))
      # TYPES MUST BE RECONCILED FIRST (fixed 2026-12-28). `fread` guesses, and
      # it reads a written date back as IDate - an integer. rbindlist then
      # coerces the new character "2023-08-30" to integer, warns, and writes NA:
      # between 2026-12-27 and today that silently emptied the `date` and
      # `week_from_05` columns of spread_stats.csv and community_stats.csv.
      # Where the two disagree, both sides become character, which every column
      # of these tables survives without loss.
      for (cn in intersect(names(keep), names(dt))) {
        if (!identical(class(keep[[cn]]), class(dt[[cn]]))) {
          data.table::set(keep, j = cn, value = as.character(keep[[cn]]))
          data.table::set(dt,   j = cn, value = as.character(dt[[cn]]))
        }
      }
      dt <- data.table::rbindlist(list(keep, dt), use.names = TRUE, fill = TRUE)
    } else if (!is.null(old) && nrow(old)) {
      # the only case left: the table on disk has no key column, so its rows
      # cannot be matched against this run's. Replacing is all that is possible.
      message("  ", basename(file), " has no ", paste(keys, collapse = "/"),
              " column - it is replaced, not merged")
    }
  }
  data.table::setorderv(dt, keys)
  data.table::fwrite(dt, file)
  invisible(dt)
}
