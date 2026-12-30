### E4Warning
### Spillover
### side - WHICH SPECIES, AND WHICH PIXEL: the show case of 10 at Donana
### Authors: Anne K Scharf
###
### Summary:
###   10_species_show_case_spread.R needs a list of species and a cell to
###   disperse from (Anne Scharf, 2026-12-29). This script produces both, and
###   writes them into the file 10 reads:
###     spillover/data/show_case_setup.csv
###
###   It is a SIDE script and not a numbered step: nothing in the chain reads
###   its output except that one hand-maintained CSV, and the CSV is meant to be
###   edited by hand afterwards. Run it to reproduce or revise the choice, not
###   as part of a run.
###
###   ONE SET OF FOUR SINCE 2026-12-29 (Anne Scharf): Ardea alba, Turdus
###   merula, Gallinago gallinago and Pernis apivorus - a mix of what the two
###   sets of six held, first as five and then without Ardeola ralloides,
###   which doubled Gallinago gallinago's role. The file holds that one block of rows and has no
###   `species_set` column any more, and 10 needs no --species-set=.
###   PERNIS APIVORUS is kept although it is at one pixel of the 1 658, and is
###   EXEMPT from the co-occurrence test (`require_present = FALSE`), so the
###   pixel is chosen by the other three. That costs nothing in 10, where the
###   show-case abundances are invented; it would matter in 07, which is the
###   script that measures a real community.
###   THE SET HAS NO LONG-STEP SPECIES: two medium-step birds and two
###   heavy-tailed ones, one of each roost fidelity, so the figures contrast
###   tail weight rather than daily distance and each of the four roles is
###   filled once.
###
###   WHAT IT DOES, in two halves.
###
###   1. THE SPECIES. They are named, not searched for: the four Anne Scharf
###      settled on. What this script does with them is measure the pool they
###      come from - the movement class and roost fidelity of every species
###      with all four data sources over the Donana RAMSAR polygon, as in
###      docs/synthetic_species_real_equivalents_Donana.md - report the role
###      each of them falls in, and check that they are present together
###      at a single pixel.
###
###   2. THE PIXEL. Every 1 km cell whose centre lies inside the Ramsar polygon
###      of Donana (site 234) is tested with the four-source rule of
###      05_start_pixels.R - a fitted kernel, WNV infection parameters,
###      suitability > 0 and a weekly eBird index > 0 - for each week of
###      June-August. The cells where ALL REQUIRED species of the set pass at
###      once AND THAT HOLD SOME PROBA WATER are the candidates - the model is
###      about a wetland pixel, so a dry cell is no candidate however many
###      species are at it. Among them the most weeks wins, then the highest
###      water share, then the largest number of the full candidate pool.
###
###   WHY THE RAMSAR POLYGON AND NOT sample_areas.gpkg. The species were chosen
###   from a pool, and the pool of
###   synthetic_species_real_equivalents_Donana.md is the Ramsar one (1 658
###   pixels, about twice the hand-drawn polygon). The pixel this script picks
###   is then REQUIRED to lie inside the hand-drawn polygon as well, so the show
###   case sits inside the area the rest of the chain runs on (assistant
###   default, 2026-12-29: it used to be only a warning, and the set that
###   replaced the two sets of six is the first whose best cell by weeks and
###   water lies outside).
###
###   WHAT IT FOUND on 2026-12-29 (2023 suitability maps, 2023 eBird epoch):
###     - 53 of the 83 species with all four sources pass somewhere in the
###       polygon in June-August. That is the same 53 as the equivalents
###       document, so the pool is reproduced exactly.
###     - PERNIS APIVORUS has an abundance index > 0 in ONE pixel of the 1 658,
###       in 6 pixel-weeks of the 21 554. The honey buzzard is not at Donana in
###       the breeding season, which is why it is exempt from the test rather
###       than able to pass it; it is in the set for its movement type.
###     - The other three are common in the polygon - 1 042 to 1 175 pixels
###       each - so the pixel is chosen among many.
###     - The winner is printed by the run and written into the CSV.
###
###   WHAT IT DOES NOT DO: it does not choose the week 10 runs on beyond writing
###   the first of the four into the CSV, and it does not touch 05's own start
###   pixels. 05 still chooses the pixel the REST of the chain uses (06-09), and
###   that pixel is a different one - it lies outside the Ramsar polygon
###   altogether. The show case is deliberately its own place: see
###   docs/show_case_donana.md.
###
###   Input : spillover/data/ramsar/features_published/features_publishedPolygon.shp
###           spillover/data/sample_areas.gpkg               (the containment check)
###           spillover/data/grid_template_1km.tif                (grid_template())
###           spillover/data/ERProbaLLC2019Water/erprobavLLC2019pc{seas,perm}wat1km.tif
###           spillover/data/kernels/Studies/{Genus_species}/9_distance_fits/
###           spillover/data/hsm_maps/{hsm_set}/{Genus_species}_{MM}.tif
###           spillover/data/abundance/{Competence,Prevalenc} Species/Weekly/...
###           spillover/results/species_names/species_names.csv              (02)
###           spillover/results/epidemiology/wnv_epi_parameters_kernel_species.csv (03)
###           spillover/results/kernels/kernels_ranges.csv                   (04)
###   Output: spillover/data/show_case_setup.csv       what 10 reads (unless
###             --no-write: then it only reports what it would have written).
###             One row per species: site, lon, lat, cell, week, species, role
###           spillover/results/checks/donana_show_case_pool.csv
###             the 53, with movement class, fidelity and how much of the
###             polygon each covers
###           spillover/results/checks/donana_show_case_pixels.csv
###             every pixel and week, how many of the four are there, how
###             many of the required ones, and which are missing
###
###   Options:
###     --months=6:8      the season
###     --hsm-set=2023    which set of suitability maps
###     --abundance-year=2023
###     --allow-outside   let the pixel lie outside sample_areas.gpkg (by
###                       default only cells inside the hand-drawn Donana
###                       polygon are candidates)
###     --no-write        report only; do not touch show_case_setup.csv
###
### HPC: No. About five minutes: 83 species x 3 suitability maps and 13 weekly
###      layers, read at 1 658 points each.
###
### Run from the project folder (E4W/), after 02, 03 and 04:
###   Rscript spillover/scripts/side_donana_show_case_pixel.R

suppressPackageStartupMessages({
  library(terra)
  library(data.table)
})

# hsm_dir, hsm_set, abundance_year, kernel_dir, proba_raw_dir, grid_template(),
# read_names(), read_epi(), name_key(), name_as(): 00_settings.R
source(file.path("spillover", "scripts", "00_settings.R"))

#-------------------------------------------------------------------------------
# Settings of this script

ramsar_file   <- file.path("spillover", "data", "ramsar", "features_published",
                           "features_publishedPolygon.shp")
ramsar_id     <- 234L                              # Donana, 111 646 ha
sample_file   <- file.path("spillover", "data", "sample_areas.gpkg")
abundance_dir <- file.path("spillover", "data", "abundance")
ranges_file   <- file.path("spillover", "results", "kernels", "kernels_ranges.csv")
setup_file    <- file.path("spillover", "data", "show_case_setup.csv")
check_dir     <- file.path("spillover", "results", "checks")

# THE FIVE SPECIES OF THE SHOW CASE (Anne Scharf, 2026-12-29), replacing the
# two sets of six that were tried earlier the same day. They are named here,
# not searched for; the script measures them and finds their pixel.
#
#   `role` is the movement class and the roost fidelity, as the pool below
#   measures them: class from the daily-step statistics of 04
#   (`spread_q999_q50` >= 250 is a heavy tail, otherwise the median step
#   decides), fidelity from `stay_share` - above 0.5 faithful, below it loose.
#   The roles are not invented here: the run CHECKS each of them against the
#   pool and says so if a species has moved class.
#
#   THERE IS NO LONG-STEP SPECIES in the set: it is two medium-step birds,
#   one of each roost fidelity, and two heavy-tailed ones, likewise. So the
#   figures contrast the WEIGHT OF THE TAIL against an ordinary day, not the
#   length of an ordinary day. Ardeola ralloides was a fifth species until
#   2026-12-29 and shared the role "heavy tail, high fidelity" with Gallinago
#   gallinago (spread 306 against 1 926); Anne Scharf dropped it, so each role
#   is now filled once.
#
# `require_present` is what the pixel search demands: a species with FALSE is
# still flown, it just does not have to be at the pixel. PERNIS APIVORUS is
# the one: it has an abundance index > 0 in a single pixel of the 1 658, so no
# cell can hold it together with the rest, and it is kept for its movement
# type. The show-case abundances of 10 are invented, so this costs nothing
# there; 07 is the script that measures a real community.
# CHANGED 2026-12-30 (Anne Scharf): the show case now uses the REAL eBird
# index, so every species of the set has to be AT the pixel - an invented
# abundance could be given to a bird that is not there, a real one cannot.
# PERNIS APIVORUS WAS DROPPED for that reason: it has an index above zero in 1
# of the 1 658 polygon cells, in six weeks of 2023, and never in a cell where
# the other three are, so no pixel of Donana holds all four in any week of the
# year. Calidris canutus takes the "heavy tail, low fidelity" slot: fidelity
# 0.35 against the buzzard's 0.29, spread 251 against 258, median step 3.8 km,
# 12 tracked individuals, and it is present in 224 of the polygon's cells.
species_set_tbl <- data.table(
  species         = c("Ardea alba", "Turdus merula",
                      "Gallinago gallinago", "Calidris canutus"),
  role            = c("medium step, high fidelity", "medium step, low fidelity",
                      "heavy tail, high fidelity",  "heavy tail, low fidelity"),
  require_present = c(TRUE, TRUE, TRUE, TRUE))

# the class thresholds of the equivalents document, repeated here only to
# report the pool - they decide nothing in this script
tail_spread_min <- 250
long_step_min   <- 10
med_step_range  <- c(2, 5)

.args <- commandArgs(trailingOnly = TRUE)
.arg  <- function(name, default) {
  hit <- grep(sprintf("^--%s=", name), .args, value = TRUE)
  if (length(hit)) sub(sprintf("^--%s=", name), "", hit[length(hit)]) else default
}
# June-September since 2026-12-30: the knot is a passage migrant and the week
# in which all four are together is in the second half of the summer. Anne
# Scharf allowed any week of the year for the show case ("it is just a show
# case"); the season is kept to the transmission season because a WNV outbreak
# in a winter week would be odd for no gain. --months=1:12 widens it.
season <- .arg("months", "6:9")
months <- sort(unique(as.integer(unlist(lapply(
  strsplit(season, ",", fixed = TRUE)[[1]],
  function(x) if (grepl(":", x, fixed = TRUE))
    do.call(seq, as.list(as.integer(strsplit(x, ":", fixed = TRUE)[[1]]))) else
      as.integer(x))))))
hsm_set        <- .arg("hsm-set", hsm_set)
abundance_year <- as.integer(.arg("abundance-year", abundance_year))
do_write       <- !"--no-write" %in% .args

# the two abundance deliveries, named exactly as 05_start_pixels.R names them
ab_sets <- c(competence = file.path("Competence Species", "Weekly",
                                    sprintf("Geotiff_index_%d_aligned", abundance_year)),
             prevalence = file.path("Prevalenc Species", "Weekly",
                                    sprintf("ebird_index_average_reference_%d", abundance_year)))
dir.create(check_dir, recursive = TRUE, showWarnings = FALSE)

#-------------------------------------------------------------------------------
# The candidate pixels: the Ramsar polygon of Donana on the 1 km grid

grid <- grid_template()
if (!file.exists(ramsar_file)) stop("Ramsar polygons not found: ", ramsar_file)
ram <- vect(ramsar_file)
don <- ram[as.integer(ram$ramsarid) == ramsar_id, ]
if (!nrow(don)) stop("no Ramsar polygon with ramsarid ", ramsar_id)
don <- project(don, crs(grid))
r   <- rasterize(don, crop(grid, ext(don), snap = "out"), field = 1, touches = FALSE)
cl  <- cells(r); xy <- xyFromCell(r, cl)
cand <- data.table(cell = cellFromXY(grid, xy), lon = xy[, 1], lat = xy[, 2])

# PROBA seasonal + permanent water share, 0-100 %. 128 is the no-data / sea flag
proba <- rast(lapply(file.path(proba_raw_dir,
  c("erprobavLLC2019pcseaswat1km.tif", "erprobavLLC2019pcpermwat1km.tif")), rast))
w <- as.matrix(terra::extract(proba, xy)); w[w > 100] <- NA
cand[, wet_share_pct := pmin(rowSums(w, na.rm = TRUE), 100)]
cand[rowSums(!is.na(w)) == 0, wet_share_pct := NA_real_]

# is the cell also inside the hand-drawn polygon the chain runs on?
areas <- vect(sample_file)
cand[, in_sample_area := as.logical(rowSums(relate(
  project(vect(as.matrix(.SD), crs = crs(grid)), crs(areas)), areas, "within")) > 0),
  .SDcols = c("lon", "lat")]
cat(sprintf("%d 1 km cells have their centre in the Donana Ramsar polygon (%d of them\n",
            nrow(cand), sum(cand$in_sample_area)))
cat("  also inside the hand-drawn polygon of sample_areas.gpkg)\n")

#-------------------------------------------------------------------------------
# The species universe: a kernel fit and WNV parameters, then files in season

nm  <- read_names()
epi <- read_epi()
kernel_studies <- file.path(kernel_dir, "Studies")
sp_tag <- list.dirs(kernel_studies, full.names = FALSE, recursive = FALSE)
sp <- data.table(sp_tag = sp_tag, species = gsub("_", " ", sp_tag))
sp <- sp[file.exists(file.path(kernel_studies, sp_tag, "9_distance_fits",
                               "9_distance_fits_parameters.csv")) &
         file.exists(file.path(kernel_studies, sp_tag, "9_distance_fits",
                               "9_distance_fits_loo_comparison.csv"))]
sp <- merge(sp, epi[, .(sp_tag, prob_exceedance)], by = "sp_tag", all.x = TRUE)
sp <- sp[!is.na(prob_exceedance)]
sp[, hsm_name   := unname(name_as(x = species, source = "hsm",       names_tab = nm))]
sp[, abund_name := unname(name_as(x = species, source = "abundance", names_tab = nm))]
sp[, code  := unname(nm$code[match(name_key(x = species, names_tab = nm), nm$code)])]
sp[, group := unname(nm$prevalence_group[match(code, nm$code)])]

wk_dir <- file.path(abundance_dir, ab_sets[["competence"]])
if (!dir.exists(wk_dir)) stop("no abundance folder: ", wk_dir)
sp1 <- list.dirs(wk_dir, full.names = FALSE, recursive = FALSE)[1]
weeks <- sort(sub("^weekly_index_(.*)\\.tif$", "\\1",
                  list.files(file.path(wk_dir, sp1), pattern = "^weekly_index_.*\\.tif$")))
weeks <- weeks[as.integer(substr(weeks, 6, 7)) %in% months]
if (!length(weeks)) stop("no weekly layer starts in month(s) ", season)

# the file of one species, exactly as 05_start_pixels.R resolves it: the two
# deliveries name their rasters differently, so the eBird code is needed too
hsm_file <- function(name, month) {
  f <- file.path(hsm_dir, hsm_set, sprintf("%s_%02d.tif", gsub(" ", "_", name), month))
  if (file.exists(f)) f else NA_character_
}
abund_file <- function(name, week, code = NA_character_, group = NA_character_) {
  if (is.na(name)) return(NA_character_)
  tg <- gsub(" ", "_", name)
  f  <- file.path(abundance_dir, ab_sets[["competence"]], tg,
                  sprintf("weekly_index_%s.tif", week))
  if (file.exists(f)) return(f)
  if (!is.na(code)) for (s in if (is.na(group) || group == "") c("Positive", "Negative")
                              else strsplit(group, " | ", fixed = TRUE)[[1]]) {
    g <- file.path(abundance_dir, ab_sets[["prevalence"]], s, tg,
                   sprintf("%s_abundance_median_%s_index_avg.tif", code, week))
    if (file.exists(g)) return(g)
  }
  NA_character_
}
sp <- sp[!is.na(hsm_name) & !is.na(abund_name)]
sp <- sp[vapply(seq_len(.N), function(i)
           any(!is.na(vapply(months, function(m) hsm_file(hsm_name[i], m), ""))), logical(1))]
sp <- sp[vapply(seq_len(.N), function(i)
           any(!is.na(vapply(weeks, function(k)
             abund_file(abund_name[i], k, code[i], group[i]), ""))), logical(1))]
setorder(sp, species)
cat(sprintf("%d species have all four sources as files; %d weeks %s ... %s\n",
            nrow(sp), length(weeks), weeks[1], weeks[length(weeks)]))

#-------------------------------------------------------------------------------
# The four-source test at every pixel and week

xyv   <- as.matrix(cand[, .(lon, lat)])
a_crs <- crs(rast(abund_file(sp$abund_name[1], weeks[1], sp$code[1], sp$group[1])))
xy_a  <- geom(project(vect(xyv, crs = crs(grid)), a_crs))[, c("x", "y")]
read_at <- function(f, pts) if (is.na(f)) rep(NA_real_, nrow(pts)) else
  as.numeric(terra::extract(rast(f), pts)[, 1])

H <- lapply(months, function(m)
  vapply(sp$hsm_name, function(n) read_at(hsm_file(n, m), xyv), numeric(nrow(cand))))
names(H) <- as.character(months)
A <- lapply(weeks, function(k)
  vapply(seq_len(nrow(sp)), function(i)
    read_at(abund_file(sp$abund_name[i], k, sp$code[i], sp$group[i]), xy_a),
    numeric(nrow(cand))))
names(A) <- weeks
# OK[[week]] is pixel x species: TRUE where that species has all four there
OK <- lapply(weeks, function(k) {
  m <- as.character(as.integer(substr(k, 6, 7)))
  (!is.na(H[[m]]) & H[[m]] > 0) & (!is.na(A[[k]]) & A[[k]] > 0)
})
names(OK) <- weeks

#-------------------------------------------------------------------------------
# The pool: who passes anywhere, and in which movement class

pool <- data.table(
  species     = sp$species,
  pixel_weeks = vapply(seq_len(nrow(sp)),
                       function(i) sum(vapply(weeks, function(k) sum(OK[[k]][, i]), 0L)), 0L),
  pixels      = vapply(seq_len(nrow(sp)),
                       function(i) sum(Reduce(`|`, lapply(weeks, function(k) OK[[k]][, i]))), 0L))
pool <- pool[pixel_weeks > 0]
kr <- fread(ranges_file)
pool <- merge(pool, kr[, .(species, n_ind, n_steps, step_q50,
                           spread = spread_q999_q50, fidelity = stay_share)],
              by = "species", all.x = TRUE)
pool[, class := fifelse(spread >= tail_spread_min, "heavy tail",
             fifelse(step_q50 >= long_step_min, "long step",
             fifelse(step_q50 >= med_step_range[1] & step_q50 <= med_step_range[2],
                     "medium step", "other")))]
setorder(pool, class, -fidelity)
fwrite(pool, file.path(check_dir, "donana_show_case_pool.csv"))
cat(sprintf("%d species pass somewhere in the polygon in months %s\n", nrow(pool), season))

#-------------------------------------------------------------------------------
# The species of the set, then the pixel where they are together

chosen <- copy(species_set_tbl)
cat("\nthe species of the show case, against the pool:\n")
for (i in seq_len(nrow(chosen))) {
  pr <- pool[species == chosen$species[i]]
  px <- if (nrow(pr)) pr$pixels else 0L
  cat(sprintf("  %-27s %-21s %5d pixels", chosen$role[i], chosen$species[i], px))
  if (nrow(pr))
    cat(sprintf("  | %s, median step %.2f km, spread %.0f, fidelity %.2f",
                pr$class, pr$step_q50, pr$spread, pr$fidelity))
  # THE ROLE IS CHECKED, NOT TRUSTED: the labels are written by hand in the
  # table above and go on the figures, so a species that has moved class since
  # they were written must say so rather than carry a wrong label quietly
  if (nrow(pr)) {
    want_class <- sub(",.*$", "", chosen$role[i])
    want_fid   <- if (grepl("high fidelity", chosen$role[i])) "high" else "low"
    has_fid    <- if (isTRUE(pr$fidelity >= 0.5)) "high" else "low"
    if (!identical(pr$class, want_class) || !identical(has_fid, want_fid))
      warning(chosen$species[i], " is labelled '", chosen$role[i],
              "' but the pool makes it '", pr$class, ", ", has_fid,
              " fidelity' - fix the role in `species_set_tbl` or the label is wrong")
  }
  # "present at a usable number of cells": one pixel out of 1 658 is an
  # absence. The threshold is deliberately loose - it only has to catch a
  # non-occurrence
  if (px < 10L && !chosen$require_present[i])
    cat("  -> absent, kept for its movement type and exempt from the pixel test")
  else if (px < 10L)
    stop(chosen$species[i], " is required at the pixel but is in ", px,
         " pixels of the polygon - give it require_present = FALSE, or swap it")
  cat("\n")
}
picked_sp <- chosen$species
idx  <- match(picked_sp, sp$species)
if (anyNA(idx)) stop("these species are not in the pool at all: ",
                     paste(picked_sp[is.na(idx)], collapse = ", "))
req <- which(chosen$require_present)       # who has to be AT the pixel

per <- rbindlist(lapply(weeks, function(k) {
  m <- OK[[k]][, idx, drop = FALSE]
  data.table(week = k, cell = cand$cell, lon = cand$lon, lat = cand$lat,
             wet_share_pct = cand$wet_share_pct, in_sample_area = cand$in_sample_area,
             n_of_set = rowSums(m), n_of_required = rowSums(m[, req, drop = FALSE]),
             n_of_pool = rowSums(OK[[k]]),
             missing = apply(m, 1, function(q) paste(picked_sp[!q], collapse = "; ")))
}))
cat(sprintf("\nhow many of the %d required species are at a pixel in a week:\n",
            length(req)))
print(per[, .(pixel_weeks = .N, pixels = uniqueN(cell)),
          by = n_of_required][order(-n_of_required)])

full <- per[n_of_required == length(req)]
if (!nrow(full)) stop("no pixel of the polygon holds the required species in any ",
                      "week - widen the season, or change a species in ",
                      "`species_set_tbl`")
# THE START PIXEL IS A WETLAND PIXEL. The aim of the whole model is "one pixel
# of a wetland with a monofocal detection", so a cell with no PROBA water at
# all is not a candidate however many species are at it.
full <- full[!is.na(wet_share_pct) & wet_share_pct > 0]
if (!nrow(full)) stop("the required species are together only at cells with no ",
                      "PROBA water")
# AND IT IS INSIDE THE HAND-DRAWN DONANA POLYGON (assistant default,
# 2026-12-29). This used to be a warning: both sets of six happened to win at
# a cell inside sample_areas.gpkg, so nothing ever tested it, and the set of
# set wins at 20224223, which is in the Ramsar polygon but not in the
# hand-drawn one. The show case is compared with 06-09 throughout, and those
# run on sample_areas.gpkg, so a show case outside it would be a different
# place drawn on the same page. Overrule with --allow-outside if the Ramsar
# polygon is the area wanted.
if (!"--allow-outside" %in% .args) {
  inside <- full[isTRUE(in_sample_area) | in_sample_area %in% TRUE]
  if (!nrow(inside))
    stop("every candidate cell is outside sample_areas.gpkg - run with ",
         "--allow-outside to take the best of them anyway")
  if (nrow(inside) < nrow(full))
    cat(sprintf("%d of the %d candidate pixel-weeks are inside sample_areas.gpkg; ",
                nrow(inside), nrow(full)),
        "the others are dropped (--allow-outside keeps them)\n", sep = "")
  full <- inside
}
best <- full[, .(weeks = .N, first_week = min(week), wet = wet_share_pct[1],
                 in_sample_area = in_sample_area[1], lon = lon[1], lat = lat[1],
                 n_pool = mean(n_of_pool)), by = cell]
setorder(best, -weeks, -wet, -n_pool)
cat(sprintf("\nall required together: %d pixel-weeks, %d pixels, weeks %s\n",
            nrow(full), uniqueN(full$cell),
            paste(sort(unique(full$week)), collapse = ", ")))
print(head(best, 10))
win <- best[1]
cat(sprintf("\nchosen: cell %d at %.6f / %.6f, water %g %%, %d weeks from %s%s\n",
            win$cell, win$lon, win$lat, win$wet, win$weeks, win$first_week,
            if (isTRUE(win$in_sample_area)) ", inside sample_areas.gpkg" else
              ", OUTSIDE sample_areas.gpkg"))
if (!isTRUE(win$in_sample_area))
  warning("the winning cell is not inside the hand-drawn Donana polygon - the ",
          "show case would then sit outside the area 06-09 run on")

# the note column is for the reader of the CSV: why a bird that is not at the
# pixel is in the set
px_used <- vapply(picked_sp, function(x) {
  q <- pool[species == x, pixels]; if (length(q)) as.integer(q) else 0L }, 0L)
note <- rep("", nrow(chosen))
note[!chosen$require_present] <-
  sprintf("kept for its movement type and exempt from the pixel test: present in %d of %d polygon pixels",
          px_used[!chosen$require_present], nrow(cand))
out <- data.table(site = "Donana", lon = round(win$lon, 6), lat = round(win$lat, 6),
                  cell = win$cell, week = win$first_week,
                  species = picked_sp, role = chosen$role, note = note)

#-------------------------------------------------------------------------------
# Write what 10 reads: one block of rows, no species_set column

fwrite(per, file.path(check_dir, "donana_show_case_pixels.csv"))
if (do_write) {
  fwrite(out, setup_file)
  cat(sprintf("\nwritten: %s\n", setup_file))
} else {
  cat("\n--no-write: this is what would have gone into ", setup_file, "\n", sep = "")
}
print(out)
cat("\n10 reads it as it stands: Rscript spillover/scripts/10_species_show_case_spread.R\n")
