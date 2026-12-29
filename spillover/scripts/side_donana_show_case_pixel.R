### E4Warning
### Spillover
### side - WHICH SIX SPECIES, AND WHICH PIXEL: the show case of 10 at Donana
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
###   TWO SETS OF SIX SINCE 2026-12-29, written into the same file and marked
###   by the column `species_set`; 10 is run on one of them with
###   --species-set= (default A). Each set gets its OWN pixel and week, chosen
###   by the same rule (Anne Scharf, 2026-12-29).
###     A  "present at Donana": the recommended bird of each movement type,
###        with the fallback where it is absent. The set that was in the file
###        before a second one existed, and 10's default.
###     B  "the movement types, as named": Gyps fulvus, Gelochelidon nilotica,
###        Turdus merula, Circus aeruginosus, Pernis apivorus, Ardeola
###        ralloides (Anne Scharf, 2026-12-29), verbatim and with no fallback.
###        Pernis apivorus is kept although it is at one pixel of the polygon,
###        and is EXEMPT from the co-occurrence test, so B's pixel is chosen by
###        its other five. The show-case abundances are invented (10's case 4),
###        so the set says something about movement and fidelity, not about who
###        is at Donana; 07 is the script that measures a real community.
###
###   WHAT IT DOES, in two halves.
###
###   1. THE SPECIES. The six movement types of the synthetic design - long,
###      medium and heavy-tailed daily movement, each with a loose and a
###      faithful roost - are matched to real species in
###      docs/synthetic_species_real_equivalents_Donana.md. That document picks
###      two per type over the Donana RAMSAR polygon; this script re-measures
###      the same pool and checks whether the species of each set is actually
###      present together with the rest of its set at a single pixel.
###
###   2. THE PIXEL. Every 1 km cell whose centre lies inside the Ramsar polygon
###      of Donana (site 234) is tested with the four-source rule of
###      05_start_pixels.R - a fitted kernel, WNV infection parameters,
###      suitability > 0 and a weekly eBird index > 0 - for each week of
###      June-August. The cells where ALL REQUIRED species of the set pass at
###      once AND THAT HOLD SOME PROBA WATER are the candidates - the model is
###      about a wetland pixel, so a dry cell is no candidate however many
###      species are at it. Among them the most weeks wins, then the highest
###      water share, then the largest number of the full candidate pool. A
###      cell an earlier set already took is skipped, because 10 keys its
###      folder and its stat tables by site + pixel and the two sets would
###      overwrite each other.
###
###   WHY THE RAMSAR POLYGON AND NOT sample_areas.gpkg. The six species have to
###   be chosen from a pool, and the pool of
###   synthetic_species_real_equivalents_Donana.md is the Ramsar one (1 658
###   pixels, about twice the hand-drawn polygon). The pixel this script picks
###   is then CHECKED to lie inside the hand-drawn polygon as well, so the show
###   case sits inside the area the rest of the chain runs on. It does.
###
###   WHAT IT FOUND on 2026-12-29 (2023 suitability maps, 2023 eBird epoch):
###     - 53 of the 83 species with all four sources pass somewhere in the
###       polygon in June-August. That is the same 53 as the equivalents
###       document, so the pool is reproduced exactly.
###     - PERNIS APIVORUS, the recommended "heavy tail, low fidelity" bird, has
###       an abundance index > 0 in ONE pixel of the 1 658, in 6 pixel-weeks of
###       the 21 554. The honey buzzard is not at Donana in the breeding
###       season, and no pixel can hold it together with the other five.
###     - With CALIDRIS CANUTUS in its place - the next-lowest fidelity of the
###       heavy-tail class (0.347 against 0.291) and the second pick of that
###       cell in the equivalents document - all six of SET A co-occur in 21
###       pixels and 4 weeks, 2023-07-26 to 2023-08-16.
###     - Set A's winner is cell 20403500, -6.337500 / 36.854167, water share
###       100 %, all six in each of the four weeks, 39.2 of the 53 present on
###       average.
###     - Set B's five required species are commoner than set A's, so it has a
###       wider choice of cells; its winner is printed by the run and written
###       into the CSV beside set A's. Pernis apivorus is not at it.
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
###             BOTH sets, six rows each, column `species_set` A or B
###           spillover/results/checks/donana_show_case_pool.csv
###             the 53, with movement class, fidelity and how much of the
###             polygon each covers
###           spillover/results/checks/donana_show_case_pixels.csv
###             every set, pixel and week, how many of the six are there, how
###             many of the required ones, and which are missing
###
###   Options:
###     --months=6:8      the season
###     --hsm-set=2023    which set of suitability maps
###     --abundance-year=2023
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

# THE SIX ROLES, and TWO SETS OF SPECIES THAT FILL THEM (Anne Scharf,
# 2026-12-29). The CSV carries both, one block of six rows each, marked by the
# column `species_set`; 10 is run on one of them with --species-set=.
# The role order is the order the roles are discussed in.
#
#   SET A - "present at Donana". The recommended bird of each movement type of
#     docs/synthetic_species_real_equivalents_Donana.md, with `fallback` used
#     where the first choice is absent from the polygon. This is the set the
#     file held before a second one existed, and it is the DEFAULT of 10.
#
#   SET B - "the movement types, as named". The six Anne Scharf named on
#     2026-12-29, taken verbatim and with no fallbacks. PERNIS APIVORUS is in
#     it although it has an abundance index > 0 in one pixel of the 1 658 (it
#     is why set A falls back to Calidris canutus): it is kept for its movement
#     type and is EXEMPT from the co-occurrence test - `require_present =
#     FALSE` - so set B's pixel is chosen by its other five. This costs
#     nothing in 10, where the abundances of the show case are invented; it
#     would matter in 07, which is the script that measures a real community.
#
# `require_present` is what the pixel search demands: a species with FALSE is
# still flown, it just does not have to be at the pixel.
roles_order <- c("long step, low fidelity",   "long step, high fidelity",
                 "medium step, low fidelity", "medium step, high fidelity",
                 "heavy tail, low fidelity",  "heavy tail, high fidelity")
sets <- rbindlist(list(
  data.table(
    species_set     = "A",
    role            = roles_order,
    species         = c("Gyps fulvus",   "Hydroprogne caspia", "Turdus merula",
                        "Ardea alba",    "Pernis apivorus",    "Gallinago gallinago"),
    fallback        = c(NA_character_,   "Larus audouinii",    "Ciconia ciconia",
                        "Circus aeruginosus", "Calidris canutus", "Ardeola ralloides"),
    require_present = TRUE),
  data.table(
    species_set     = "B",
    role            = roles_order,
    species         = c("Gyps fulvus",       "Gelochelidon nilotica", "Turdus merula",
                        "Circus aeruginosus", "Pernis apivorus",      "Ardeola ralloides"),
    fallback        = NA_character_,
    require_present = c(TRUE, TRUE, TRUE, TRUE, FALSE, TRUE))))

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
season <- .arg("months", "6:8")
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
# Each set in turn: the six species, then the pixel where they are together.
# THE TWO SETS GET THEIR OWN PIXEL (Anne Scharf, 2026-12-29): the same rule is
# run once per set, and the winners may be different cells and different weeks.

taken <- integer(0)        # the cells the sets already picked, in set order

pick_set <- function(s_id) {
  chosen <- sets[species_set == s_id]
  chosen[, used := species]
  cat(sprintf("\n--- set %s ---\n", s_id))
  for (i in seq_len(nrow(chosen))) {
    px <- pool[species == chosen$species[i], pixels]
    if (!length(px)) px <- 0L
    cat(sprintf("  %-27s %-21s %5d pixels", chosen$role[i], chosen$species[i], px))
    # "present at a usable number of cells": one pixel out of 1 658 is an
    # absence, and a species that is in no cell the others are in cannot be in
    # a set that demands co-occurrence. The threshold is deliberately loose -
    # it only has to catch a non-occurrence
    if (px < 10L && !is.na(chosen$fallback[i])) {
      chosen$used[i] <- chosen$fallback[i]
      cat(sprintf("  -> too few: falling back to %s (%d pixels)",
                  chosen$fallback[i], pool[species == chosen$fallback[i], pixels]))
    } else if (px < 10L && !chosen$require_present[i]) {
      cat("  -> absent, kept for its movement type and exempt from the pixel test")
    }
    cat("\n")
  }
  six <- chosen$used
  idx <- match(six, sp$species)
  if (anyNA(idx)) stop("set ", s_id, ": these species are not in the pool at all: ",
                       paste(six[is.na(idx)], collapse = ", "))
  req <- which(chosen$require_present)       # who has to be AT the pixel

  per <- rbindlist(lapply(weeks, function(k) {
    m <- OK[[k]][, idx, drop = FALSE]
    data.table(species_set = s_id, week = k, cell = cand$cell,
               lon = cand$lon, lat = cand$lat,
               wet_share_pct = cand$wet_share_pct, in_sample_area = cand$in_sample_area,
               n_of_six = rowSums(m), n_of_required = rowSums(m[, req, drop = FALSE]),
               n_of_pool = rowSums(OK[[k]]),
               missing = apply(m, 1, function(q) paste(six[!q], collapse = "; ")))
  }))
  cat(sprintf("\nhow many of the %d required species are at a pixel in a week:\n",
              length(req)))
  print(per[, .(pixel_weeks = .N, pixels = uniqueN(cell)),
            by = n_of_required][order(-n_of_required)])

  full <- per[n_of_required == length(req)]
  if (!nrow(full)) stop("set ", s_id, ": no pixel of the polygon holds the required ",
                        "species in any week - widen the season, or change a species ",
                        "in `sets`")
  # THE START PIXEL IS A WETLAND PIXEL. The aim of the whole model is "one
  # pixel of a wetland with a monofocal detection", so a cell with no PROBA
  # water at all is not a candidate however many species are at it. Without
  # this, set B - whose five required species are common and widespread -
  # wins at a dry cell of the polygon with two more weeks.
  full <- full[!is.na(wet_share_pct) & wet_share_pct > 0]
  if (!nrow(full)) stop("set ", s_id, ": the required species are together only at ",
                        "cells with no PROBA water")
  # AND IT IS NOT A PIXEL ANOTHER SET ALREADY TOOK. The result folder and the
  # keys of the stat tables of 10 are site + pixel (decision log, 2026-12-21),
  # so two sets at one cell would overwrite each other's figures and rows.
  if (length(taken)) full <- full[!cell %in% taken]
  if (!nrow(full)) stop("set ", s_id, ": every candidate cell is already used by ",
                        "another set")
  best <- full[, .(weeks = .N, first_week = min(week), wet = wet_share_pct[1],
                   in_sample_area = in_sample_area[1], lon = lon[1], lat = lat[1],
                   n_pool = mean(n_of_pool)), by = cell]
  setorder(best, -weeks, -wet, -n_pool)
  cat(sprintf("\nall required together: %d pixel-weeks, %d pixels, weeks %s\n",
              nrow(full), uniqueN(full$cell),
              paste(sort(unique(full$week)), collapse = ", ")))
  print(head(best, 10))
  win <- best[1]
  cat(sprintf("\nset %s chosen: cell %d at %.6f / %.6f, water %g %%, %d weeks from %s%s\n",
              s_id, win$cell, win$lon, win$lat, win$wet, win$weeks, win$first_week,
              if (isTRUE(win$in_sample_area)) ", inside sample_areas.gpkg" else
                ", OUTSIDE sample_areas.gpkg"))
  if (!isTRUE(win$in_sample_area))
    warning("set ", s_id, ": the winning cell is not inside the hand-drawn Donana ",
            "polygon - the show case would then sit outside the area 06-09 run on")

  # the note column is for the reader of the CSV: why this bird and not the one
  # the roles table names, or why a bird that is not at the pixel is in the set
  px_used <- vapply(six, function(x) {
    p <- pool[species == x, pixels]; if (length(p)) as.integer(p) else 0L }, 0L)
  note <- rep("", nrow(chosen))
  note[chosen$used != chosen$species] <-
    paste0("replaces ", chosen$species[chosen$used != chosen$species],
           ", which is absent from the polygon")
  note[!chosen$require_present] <-
    sprintf("kept for its movement type and exempt from the pixel test: present in %d of %d polygon pixels",
            px_used[!chosen$require_present], nrow(cand))
  out <- data.table(species_set = s_id, site = "Donana",
                    lon = round(win$lon, 6), lat = round(win$lat, 6),
                    cell = win$cell, week = win$first_week,
                    species = six, role = chosen$role, note = note)
  list(out = out, per = per)
}

# in set order, A first: A keeps the cell it has had since 2026-12-29, and a
# later set steps aside from it, not the other way round
picked <- list()
for (s_id in sort(unique(sets$species_set))) {
  p <- pick_set(s_id)
  taken <- c(taken, p$out$cell[1])
  picked[[s_id]] <- p
}

#-------------------------------------------------------------------------------
# Write what 10 reads: BOTH sets, one block of six rows each

fwrite(rbindlist(lapply(picked, `[[`, "per")),
       file.path(check_dir, "donana_show_case_pixels.csv"))
out <- rbindlist(lapply(picked, `[[`, "out"))
if (do_write) {
  fwrite(out, setup_file)
  cat(sprintf("\nwritten: %s\n", setup_file))
} else {
  cat("\n--no-write: this is what would have gone into ", setup_file, "\n", sep = "")
}
print(out)
cat("\n10 runs on ONE set: Rscript spillover/scripts/10_species_show_case_spread.R",
    "--species-set=B\n")
