### E4Warning
### Spillover
### 05 - The start pixel of each sample area: the pixel and week where the most
###      species have all four data sets at once
### Authors: Anne K Scharf
###
### Summary:
###   The aim needs ONE pixel per place (CLAUDE.md), and the model may only use
###   species that have all four data sets: a fitted dispersal kernel, a habitat
###   suitability map, an abundance layer and WNV infection parameters. Which
###   species those are is not a property of the species alone - the suitability
###   map and the abundance layer are values AT A PLACE and IN A WEEK, and both
###   are NA or zero over most of Europe for most species. So "the pixel with the
###   most species" and "the week with the most species" are one question, and
###   this script answers it by counting, for every candidate pixel and every
###   week of the season, how many species have all four there and then.
###
###   It DECIDES NOTHING BY ITSELF: it writes the full count table, so a pixel
###   chosen on other grounds can be looked up in it. What it does choose - the
###   best pixel per site - is written out with the counts that justify it.
###
###   The three sample areas are the polygons of spillover/data/sample_areas.gpkg
###   (user, 2026-12-25): id 1 = Haringvliet (NL), 2 = Valle Averto (IT),
###   3 = Donana (ES).
###
###   WHAT "HAS DATA" MEANS PER SOURCE - the four are not the same kind of thing:
###     kernel     species level, not spatial and not seasonal: the species has
###                BOTH fit files in data/kernels/Studies/{sp}/9_distance_fits/,
###                which is the rule the chain selects on. ONE kernel is fitted
###                per species from all its steps, so a species with a fit has a
###                usable kernel in every week. Whether the TRACKING DATA behind
###                it covers the season is a different question; --kernel-months
###                adds it as an extra column (it is NOT part of the count).
###     viremia    species level, not seasonal: one set of parameters per species
###                in WNV_uncalibrated_T6_dispersal_parameters.xlsx. All weeks or
###                none.
###     hsm        the map of the week's month, hsm_maps/{set}/{sp}_{MM}.tif,
###                read AT THE PIXEL: > hsm_min and not NA. The maps are masked
###                to each species' range, so NA here means "this species is not
###                modelled at this pixel", which is exactly the gate wanted.
###     abundance  the weekly eBird index layer of that week, read AT THE PIXEL:
###                > abund_min and not NA. The layers are 3 km Equal Earth, so
###                the 1 km pixel centre is projected into them and the value of
###                the 3 km cell it falls in is taken - no resampling.
###
###   WHICH MONTH A WEEK BELONGS TO: the month its START date falls in, as in the
###   archived 14_data_coverage.R. A week that straddles the turn of a month
###   therefore uses the earlier month's suitability map.
###
###   NAMES. The four sources follow two checklists (question 6.1): the
###   kernel folders use the older names, the maps, the eBird layers and the WNV
###   table the newer ones (Larus ridibundus = Chroicocephalus ridibundus). The
###   Every name is resolved by the crosswalk 02_species_names.R writes, against
###   the eBird 2024 taxonomy, so the translation exists ONCE and no script
###   carries a synonym list of its own. The
###   `*_name` columns say which spelling each delivery uses, and
###   `species_ebird_2024` is the accepted name the row is keyed by.
###
###   THE CANDIDATE PIXELS are the 1 km cells whose CENTRE lies inside the
###   polygon and whose PROBA water share (seasonal + permanent, 2019) is at
###   least wet_min_share_pct - "one pixel of a wetland", the rule the archived
###   03_ramsar_wetlands.R used (user, 2026-12-25). The threshold itself is still
###   question 7.7b; --wet=0 turns the test off and counts every pixel of the
###   polygon.
###
###   THE CHOICE IS ONE SHARED WEEK (user, 2026-12-25): all three sites use the
###   SAME week, the one that maximises the species summed over the three, with
###   ties broken on the worst site (so a week does not win on one rich site) and
###   then on the date. Within that week each site takes its own best pixel.
###     On the data of 2026-12-25 the two criteria agree: over June-August both
###     give 2023-08-30, so the choice does not rest on which of them is used.
###   The best week for each site ON ITS OWN is still computed and written to
###   start_pixels_per_site_week.csv, and the difference - what the shared week
###   costs each site - is printed. It is a comparison, not the answer.
###
###   Input : spillover/data/sample_areas.gpkg
###           spillover/data/grid_template_1km.tif                   (grid_template())
###           spillover/data/ERProbaLLC2019Water/erprobavLLC2019pc{seas,perm}wat1km.tif
###           spillover/data/kernels/Studies/{Genus_species}/9_distance_fits/
###           spillover/data/kernels/Studies/{Genus_species}/7_migration/3_active_moves_cleaned.csv
###             (only with --kernel-months)
###           spillover/results/species_names/species_names.csv              (02)
###           spillover/results/epidemiology/wnv_epi_parameters_kernel_species.csv (03)
###           spillover/data/hsm_maps/{hsm_set}/{Genus_species}_{MM}.tif
###           spillover/data/abundance/{Competence,Prevalenc} Species/Weekly/...
###   Output: spillover/results/start_pixels/start_pixels_chosen.csv
###             one row per site: the pixel the rest of the chain starts from,
###             always the SHARED-week choice. The per-site-week alternative is
###             written beside it, for comparison only:
###           spillover/results/start_pixels/start_pixels_per_site_week.csv
###           spillover/results/start_pixels/start_pixel_species_by_site.csv
###             which species each site's pixel has, long form
###           spillover/results/start_pixels/start_pixel_species.csv
###             the species behind each chosen pixel, with their four values
###           spillover/results/start_pixels/start_pixel_counts.csv
###             the full count table: one row per site, pixel and week
###           spillover/results/start_pixels/start_pixel_weeks.csv
###             per site and week, the best pixel's count (the seasonal profile)
###           spillover/results/start_pixels/species_available.csv
###             the species universe, and why each one is in or out
###           spillover/results/start_pixels/start_pixels.png
###           spillover/results/start_pixels/start_pixels_overview.png  where the
###                   three sites are, on one map of Europe
###
###   Options (all optional):
###     --abundance-year=2023  the epoch of the weekly eBird layers (part of
###                            their folder names - a different year is a
###                            different delivery, and only 2023 is on disk)
###     --hsm-set=2023         which set of suitability maps ("the HSM year").
###                            2023 is the default since 2026-12-28; 2025 is the
###                            other set on disk
###     --months=6:8      the season. Default 1 June - 31 August (user,
###                       2026-12-25). NOTE that a week belongs to the season by
###                       its START date, so the winning week 2023-08-30 runs on
###                       into 5 September. The last week lying wholly inside
###                       August is 2023-08-23, and it is three species worse
###                       (119 against 123, measured 2026-12-27 from
###                       start_pixel_weeks.csv). May-October was measured too on
###                       an earlier species pool and put the optimum later
###                       still, i.e. the count is rising when this season ends
###     --wet=10          minimum PROBA water share in % of the cell; 0 = every
###                       pixel of the polygon
###     --hsm-min=0       suitability must be strictly greater than this
###     --abund-min=0     the abundance index must be strictly greater than this
###     --seed=1          the tie-break seed. When two pixels are still level
###                       after the species count and the water share, the
###                       winner is drawn AT RANDOM from this seed (2026-12-28,
###                       question 7.17 - it used to be the lowest cell
###                       number, a grid artefact). The seed and the number of
###                       pixels that were tied are columns of
###                       start_pixels_chosen.csv, so any published pixel can be
###                       reproduced and no tie passes unnoticed
###     --kernel-months   also read the raw step tables (710 MB) and report, per
###                       chosen pixel, how many of the counted species have
###                       non-migratory tracking data in that month. A REPORT
###                       ONLY: it never changes the count or the choice
###     --no-figure       write the tables, not the figure
###
### HPC: No. About two minutes: with the default --months=6:8 that is 3
###      suitability maps and 14 weekly layers for each of the species that get
###      that far, read at a few hundred points each.
###      --kernel-months adds about a minute for the step tables.
###
### Run from the project folder (E4W/):
###   Rscript spillover/scripts/05_start_pixels.R
###   Rscript spillover/scripts/05_start_pixels.R --wet=0 --months=5:10

suppressPackageStartupMessages({
  library(terra)
  library(data.table)
  library(ggplot2)
  library(tidyterra)
})

# proba_raw_dir, hsm_dir, hsm_set, grid_template(): 00_settings.R
source(file.path("spillover", "scripts", "00_settings.R"))

#-------------------------------------------------------------------------------
# Settings of this script
#
# The paths below are NOT in 00_settings.R, because only this script reads them:
# that file holds what SEVERAL scripts share (kernel_dir, epi_file, hsm_dir and
# the rest moved there as soon as 06 and 07 needed them too). Anything here that
# a second script comes to need moves across - not before, so the file does not
# fill up again with entries only one script uses.

# kernel_dir, epi_source_file, hsm_dir, hsm_set and abundance_year: 00_settings.R
kernel_studies  <- file.path(kernel_dir, "Studies")
sample_file     <- file.path("spillover", "data", "sample_areas.gpkg")
abundance_dir   <- file.path("spillover", "data", "abundance")
# THE TWO YEARS, and they are not the same year (see 00_settings.R): the eBird
# layers' epoch is part of their folder names, the suitability maps' set is part
# of theirs. --abundance-year= and --hsm-set= override them for one run, and both
# are written into the output so a result says which vintage it rests on.
abundance_sets  <- function(year = abundance_year)
  c(competence = file.path("Competence Species", "Weekly",
                           sprintf("Geotiff_index_%d_aligned", year)),
    prevalence = file.path("Prevalenc Species", "Weekly",
                           sprintf("ebird_index_average_reference_%d", year)))
out_dir         <- file.path("spillover", "results", "start_pixels")

# id -> name. The gpkg carries the id only; the names are the user's (2026-12-25)
site_names <- c("1" = "Haringvliet", "2" = "Valle Averto", "3" = "Donana")


.args <- commandArgs(trailingOnly = TRUE)
.arg  <- function(name, default) {
  hit <- grep(sprintf("^--%s=", name), .args, value = TRUE)
  if (length(hit)) sub(sprintf("^--%s=", name), "", hit[length(hit)]) else default
}

# the season, as months. "6:8" or "5,6,7"
season <- .arg("months", "6:8")
months <- sort(unique(as.integer(unlist(lapply(
  strsplit(season, ",", fixed = TRUE)[[1]],
  function(x) if (grepl(":", x, fixed = TRUE))
    do.call(seq, as.list(as.integer(strsplit(x, ":", fixed = TRUE)[[1]]))) else
      as.integer(x))))))
if (anyNA(months) || !length(months) || any(months < 1L | months > 12L))
  stop("--months= must be months 1-12, e.g. --months=6:8 (got '", season, "')")

# the wet test on the candidate pixels. Open question 7.7b: the 10 % is an
# assistant default from the first build that nobody has confirmed
wet_min_share_pct <- as.numeric(.arg("wet", "10"))
hsm_min           <- as.numeric(.arg("hsm-min", "0"))
abund_min         <- as.numeric(.arg("abund-min", "0"))
if (anyNA(c(wet_min_share_pct, hsm_min, abund_min)))
  stop("--wet=, --hsm-min= and --abund-min= must be numbers")
abundance_year <- as.integer(.arg("abundance-year", abundance_year))
hsm_set        <- .arg("hsm-set", hsm_set)
if (is.na(abundance_year)) stop("--abundance-year= must be a year, e.g. 2023")
ab_sets <- abundance_sets(abundance_year)
read_steps <- "--kernel-months" %in% .args
make_fig   <- !"--no-figure" %in% .args

# TIE-BREAK SEED (2026-12-28, question 7.17, decided by Anne Scharf: "if
# there is a tie, a random choice should be made"). pick() used to fall through
# to the LOWEST CELL NUMBER, which is a property of the grid and not of the
# place. It now draws uniformly among the pixels still tied, from this seed, so
# the run stays reproducible and the choice stops pretending to be a reason.
# The seed is written into start_pixels_chosen.csv, so a published pixel can
# always be reproduced; change it with --seed= to see how much the pixel moves.
tie_seed <- as.integer(.arg("seed", "1"))
if (is.na(tie_seed)) stop("--seed= must be an integer, e.g. --seed=1")

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

#-------------------------------------------------------------------------------
# The candidate pixels
#
# One row per site and pixel. The cell numbers are those of the FULL 1 km grid
# (grid_template()), not of a crop, so a pixel keeps its identity across scripts.

if (!file.exists(sample_file)) stop("sample areas not found: ", sample_file)
areas <- vect(sample_file)
if (!"id" %in% names(areas)) stop(sample_file, " has no `id` field")
if (!all(as.character(areas$id) %in% names(site_names)))
  stop("sample_areas.gpkg has ids this script has no name for: ",
       paste(setdiff(as.character(areas$id), names(site_names)), collapse = ", "),
       " - add them to `site_names`")
areas$site <- unname(site_names[as.character(areas$id)])

grid <- grid_template()
if (!same.crs(areas, grid)) areas <- project(areas, crs(grid))

# PROBA seasonal + permanent water share, 0-1. 128 is the no-data / sea flag
# (data/ERProbaLLC2019Water/README.md), and terra reads it as the VALUE 128, so
# it has to be removed by hand or the sea becomes the wettest place there is.
proba_f <- file.path(proba_raw_dir, c(seasonal  = "erprobavLLC2019pcseaswat1km.tif",
                                      permanent = "erprobavLLC2019pcpermwat1km.tif"))
if (!all(file.exists(proba_f)))
  stop("PROBA water layer(s) not found:\n  ",
       paste(proba_f[!file.exists(proba_f)], collapse = "\n  "),
       "\n  (01_download_layers.R fetches them into ", proba_raw_dir, ")")
proba <- rast(lapply(proba_f, rast))

cand <- rbindlist(lapply(seq_len(nrow(areas)), function(i) {
  a  <- areas[i]
  # cell CENTRE inside the polygon: touches = FALSE. A cell the boundary only
  # clips is not a pixel OF the site, and the start pixel must be unambiguous
  r  <- rasterize(a, crop(grid, ext(a), snap = "out"), field = 1, touches = FALSE)
  cl <- cells(r)
  if (!length(cl)) stop("no 1 km cell has its centre inside the polygon of ", a$site)
  xy <- xyFromCell(r, cl)
  w  <- as.matrix(terra::extract(proba, xy))
  w[w > 100] <- NA                                  # 128 = no data / sea
  # seasonal and permanent can overlap, so the sum is capped at 100 %, exactly
  # as the first build's ramsar-wetlands script did (spillover/archive/scripts/)
  ws <- pmin(rowSums(w, na.rm = TRUE), 100)
  ws[rowSums(!is.na(w)) == 0] <- NA_real_
  data.table(site = a$site, id = a$id,
             cell = cellFromXY(grid, xy), lon = xy[, 1], lat = xy[, 2],
             wet_share_pct = ws)
}))
cand[, wet := !is.na(wet_share_pct) & wet_share_pct >= wet_min_share_pct]

cat(sprintf("\ncandidate pixels (1 km cell centres inside the polygon)\n"))
print(cand[, .(pixels = .N, wet = sum(wet),
               wet_share_pct_median = round(median(wet_share_pct, na.rm = TRUE), 1)),
           by = .(id, site)][order(id)])
if (wet_min_share_pct > 0) {
  cat(sprintf("kept: water share >= %g %% of the cell (PROBA seasonal + permanent, 2019)\n",
              wet_min_share_pct))
  dry <- cand[, .(wet = sum(wet)), by = site][wet == 0]
  if (nrow(dry))
    stop("no pixel of ", paste(dry$site, collapse = ", "), " passes --wet=",
         wet_min_share_pct, " - lower it, or run with --wet=0")
  cand <- cand[wet == TRUE]
} else cat("the water test is off (--wet=0): every pixel of the polygon counts\n")
setorder(cand, id, cell)
cand[, pix := .I]                                   # row index into the matrices below

#-------------------------------------------------------------------------------
# The weeks of the season
#
# The week layers are named weekly_index_YYYY-MM-DD.tif, one epoch (2023). The
# YEAR plays no part: a week is identified by its start date, and the season is
# the months those start dates fall in.

week_dir <- file.path(abundance_dir, ab_sets[["competence"]])
if (!dir.exists(week_dir)) stop("no abundance folder: ", week_dir)
sp1  <- list.dirs(week_dir, full.names = FALSE, recursive = FALSE)
if (!length(sp1)) stop("no species folders under ", week_dir)
wk   <- sort(sub("^weekly_index_(.*)\\.tif$", "\\1",
                 list.files(file.path(week_dir, sp1[1]),
                            pattern = "^weekly_index_.*\\.tif$")))
if (!length(wk)) stop("no weekly_index_*.tif in ", file.path(week_dir, sp1[1]))
weeks <- data.table(week = wk, month = as.integer(substr(wk, 6, 7)))
weeks <- weeks[month %in% months]
if (!nrow(weeks)) stop("no weekly layer starts in month(s) ", season)
setorder(weeks, week)
weeks[, wk_i := .I]
cat(sprintf("%d weeks in months %s: %s ... %s\n",
            nrow(weeks), season, weeks$week[1], weeks$week[nrow(weeks)]))

#-------------------------------------------------------------------------------
# The species universe: a fitted kernel and WNV parameters
#
# Both are species-level, so they are settled before a single raster is opened.
# Everything that fails here can never be in any count, at any pixel or week.

if (!dir.exists(kernel_studies)) stop("no kernel folder: ", kernel_studies)
sp_tag <- list.dirs(kernel_studies, full.names = FALSE, recursive = FALSE)
if (!length(sp_tag)) stop("no species folders in ", kernel_studies)
sp <- data.table(sp_tag = sp_tag, species = gsub("_", " ", sp_tag))
# BOTH fit files, as the chain requires: the parameters alone would be looser
sp[, has_kernel := file.exists(file.path(kernel_studies, sp_tag, "9_distance_fits",
                                         "9_distance_fits_parameters.csv")) &
                   file.exists(file.path(kernel_studies, sp_tag, "9_distance_fits",
                                         "9_distance_fits_loo_comparison.csv"))]

# The WNV parameters, the synonym bridge and the viraemic window all come from
# 03_epi_parameters.R, which is the one place that reads the delivered xlsx and
# checks it. This script used to carry its own copy of the synonym list; it came
# out on 2026-12-25, when the epidemiology step was taken out of the archive,
# because two copies of a name list drift and a species would then be dropped
# for a spelling.
# the crosswalk is the only place a name is translated (02_species_names.R)
nm_tab <- read_names()
sp[, species_ebird_2024 := unname(nm_tab$species_ebird_2024[
     match(name_key(x = species, names_tab = nm_tab), nm_tab$code)])]
no_key <- sp[is.na(species_ebird_2024), species]
if (length(no_key))
  stop(length(no_key), " kernel species are not in the crosswalk - re-run ",
       "02_species_names.R.\n  ", paste(head(no_key, 5), collapse = ", "))

epi <- read_epi()                                   # 00_settings.R; stops if 03 has not run
sp <- merge(sp, epi[, .(sp_tag, epi_name = epi_species, name_match,
                        prob_exceedance, mean_excess_viremia = infectious_intensity,
                        infectious_duration_mean_cond = infectious_duration_days)],
            by = "sp_tag", all.x = TRUE, sort = FALSE)
miss <- sp[is.na(name_match), species]
if (length(miss))
  stop(length(miss), " species have a kernel folder but no row in ", epi_file,
       " - 03 was run against a different kernel delivery. Re-run ",
       "03_epi_parameters.R.\n  ", paste(head(miss, 5), collapse = ", "))
sp[, has_viremia := !is.na(prob_exceedance)]
setorder(sp, species)

cat(sprintf("\n%d species with a kernel folder: %d with both fit files, %d of those with WNV parameters",
            nrow(sp), sum(sp$has_kernel), sum(sp$has_kernel & sp$has_viremia)))
cat(sprintf(" (%d of them under another name)\n",
            sum(sp$has_kernel & sp$has_viremia & sp$species != sp$epi_name)))

use <- sp[has_kernel == TRUE & has_viremia == TRUE]
if (!nrow(use)) stop("no species has both a kernel fit and WNV parameters")

#-------------------------------------------------------------------------------
# Suitability and abundance at the candidate pixels
#
# Two matrices, species x pixel: `H[[m]]` the suitability of month m, `A[[w]]`
# the abundance index of week w. Each raster is opened once and read at every
# candidate pixel of all three sites together.
#
# The name each delivery uses comes from the crosswalk (02_species_names.R), so
# a species is never dropped for a name alone and no synonym list lives here.

hsm_file <- function(name, month) {
  f <- file.path(hsm_dir, hsm_set, sprintf("%s_%02d.tif", gsub(" ", "_", name), month))
  if (file.exists(f)) f else NA_character_
}
# The weekly layer of one species. THE TWO DELIVERIES NAME THEIR FILES
# DIFFERENTLY, which is why this needs the eBird code and not only the name:
#   competence  {tag}/weekly_index_{week}.tif
#   prevalence  {Positive|Negative}/{tag}/{code}_abundance_median_{week}_index_avg.tif
# Until 2026-12-26 this function looked for weekly_index_{week}.tif in the
# prevalence folders too. No such file exists there - 0 of its 42 432 rasters -
# so that whole 741-species delivery was silently unreachable, and every species
# that has only prevalence data counted as having no abundance. The pattern came
# from spillover/data/README.md, which asserted one naming for both; found by an
# external review on 2026-12-26 and fixed here, with the README.
abund_file <- function(name, week, code = NA_character_, group = NA_character_) {
  tag <- gsub(" ", "_", name)
  f <- file.path(abundance_dir, ab_sets[["competence"]], tag,
                 sprintf("weekly_index_%s.tif", week))
  if (file.exists(f)) return(f)
  if (!is.na(code)) for (sub in if (is.na(group)) c("Positive", "Negative")
                                else strsplit(group, " | ", fixed = TRUE)[[1]]) {
    g <- file.path(abundance_dir, ab_sets[["prevalence"]], sub, tag,
                   sprintf("%s_abundance_median_%s_index_avg.tif", code, week))
    if (file.exists(g)) return(g)
  }
  NA_character_
}
# The spelling each delivery uses, then a check that a file really is there in
# the season: the crosswalk says the delivery HAS the species, not that this
# month or week was delivered for it.
use[, hsm_name     := unname(name_as(x = species, source = "hsm",       names_tab = nm_tab))]
use[, abund_name   := unname(name_as(x = species, source = "abundance", names_tab = nm_tab))]
use[, abund_code   := unname(nm_tab$code[match(species_ebird_2024, nm_tab$species_ebird_2024)])]
use[, abund_group  := unname(nm_tab$prevalence_group[match(species_ebird_2024,
                                                    nm_tab$species_ebird_2024)])]
use[!is.na(hsm_name) &
    !vapply(seq_len(.N), function(i)
      any(!is.na(vapply(months, function(m) hsm_file(hsm_name[i], m), ""))), logical(1)),
    hsm_name := NA_character_]
use[!is.na(abund_name) &
    !vapply(seq_len(.N), function(i)
      any(!is.na(vapply(weeks$week, function(w)
        abund_file(abund_name[i], w, abund_code[i], abund_group[i]), ""))), logical(1)),
    abund_name := NA_character_]
cat(sprintf("%d of them have suitability maps in the season, %d have weekly abundance layers\n",
            sum(!is.na(use$hsm_name)), sum(!is.na(use$abund_name))))

use_sp <- use[!is.na(hsm_name) & !is.na(abund_name)]
if (!nrow(use_sp))
  stop("no species has all four sources as files - nothing to count")
cat(sprintf("%d species go into the count (all four sources exist as files; whether they\n",
            nrow(use_sp)))
cat("  have a value AT a pixel in a given week is what is counted below)\n\n")

xy  <- as.matrix(cand[, .(lon, lat)])
# the abundance layers are 3 km Equal Earth: project the pixel centres into them
# once, and take the value of the 3 km cell each centre falls in
a_crs <- crs(rast(abund_file(use_sp$abund_name[1], weeks$week[1],
                             use_sp$abund_code[1], use_sp$abund_group[1])))
xy_a  <- geom(project(vect(xy, crs = crs(grid)), a_crs))[, c("x", "y")]

read_at <- function(f, pts) {
  if (is.na(f)) return(rep(NA_real_, nrow(pts)))
  as.numeric(terra::extract(rast(f), pts)[, 1])
}

t0 <- Sys.time()
H <- lapply(months, function(m) {
  v <- vapply(use_sp$hsm_name, function(n) read_at(hsm_file(n, m), xy), numeric(nrow(cand)))
  matrix(v, nrow = nrow(use_sp), ncol = nrow(cand), byrow = TRUE)
})
names(H) <- as.character(months)
cat(sprintf("suitability read: %d species x %d months in %.0f s\n",
            nrow(use_sp), length(months), as.numeric(difftime(Sys.time(), t0, units = "secs"))))

t0 <- Sys.time()
A <- lapply(weeks$week, function(w) {
  v <- vapply(seq_len(nrow(use_sp)), function(i)
         read_at(abund_file(use_sp$abund_name[i], w, use_sp$abund_code[i],
                            use_sp$abund_group[i]), xy_a),
         numeric(nrow(cand)))
  matrix(v, nrow = nrow(use_sp), ncol = nrow(cand), byrow = TRUE)
})
names(A) <- weeks$week
cat(sprintf("abundance read: %d species x %d weeks in %.0f s\n",
            nrow(use_sp), nrow(weeks), as.numeric(difftime(Sys.time(), t0, units = "secs"))))

#-------------------------------------------------------------------------------
# The count: species with all four, per pixel and week
#
# ok[[w]] is species x pixel, TRUE where that species has all four in week w.
# The kernel and the WNV parameters are already true for every row of use_sp, so
# the test is the two spatial sources.

ok <- lapply(weeks$wk_i, function(i) {
  h <- H[[as.character(weeks$month[i])]]
  a <- A[[i]]
  !is.na(h) & h > hsm_min & !is.na(a) & a > abund_min
})
names(ok) <- weeks$week

counts <- rbindlist(lapply(weeks$wk_i, function(i)
  data.table(week = weeks$week[i], month = weeks$month[i], pix = cand$pix,
             n_species = colSums(ok[[i]]))))
counts <- merge(cand[, .(pix, site, id, cell, lon, lat, wet_share_pct)], counts, by = "pix")
setorder(counts, id, week, -n_species)
fwrite(counts, file.path(out_dir, "start_pixel_counts.csv"))

# the seasonal profile: per site and week, the best pixel's count
prof <- counts[, .(n_species = max(n_species)), by = .(id, site, week, month)]
setorder(prof, id, week)
fwrite(prof, file.path(out_dir, "start_pixel_weeks.csv"))

# THE SHARED WEEK: most species over the three sites together. Ties go to the
# week whose worst site is best, so a week cannot win on one rich site alone,
# and then to the earlier date, so the result is reproducible.
shared <- prof[, .(total = sum(n_species), worst = min(n_species),
                   sites = uniqueN(site)), by = week]
shared <- shared[sites == uniqueN(prof$site)]
setorder(shared, -total, -worst, week)
shared_week <- shared$week[1]
if (nrow(shared) > 1 && shared$total[2] == shared$total[1])
  cat(sprintf("note: %d weeks tie on the total (%d species); %s wins on the worst site, then the date\n",
              sum(shared$total == shared$total[1]), shared$total[1], shared_week))

# One pixel per site and rule. Ties: the wetter pixel, then AT RANDOM.
#
# TIES (changed 2026-12-28, question 7.17). `pick()` chooses over all weeks
# at once, so when two weeks give the same species count the winner is decided
# by the next rule in line: first the wetter pixel, and then - until today - the
# LOWEST CELL NUMBER, which is a property of the grid and not of the place.
# (Corrected 2026-12-28: this comment used to say the tie "bit at Haringvliet,
# which ties at 38 species". That was the row's wrong premise, fixed in the
# decision log and in 7.17 but not here. The Haringvliet tie is between WEEKS;
# the pixel tie is at DONANA, two adjacent cells, n_tied = 2.) Anne Scharf decided the remaining tie is
# to be broken AT RANDOM. It is drawn from `tie_seed` (--seed=, default 1) so
# the run is still reproducible, and `n_tied` below records how many pixels were
# tied at that last step, so a tie can never again pass unnoticed: `lost = own -
# shared` is 0 in a tie and gives no hint on its own.
pick <- function(d) {
  d <- d[n_species == max(n_species)]
  # with --wet=0 a candidate can have no water share at all (sea, no data); such
  # a pixel only wins a tie when nothing else is left
  w <- d[!is.na(wet_share_pct)]
  if (nrow(w)) d <- w[wet_share_pct == max(wet_share_pct)]
  out <- d[sample.int(n = nrow(d), size = 1L)]
  out[, `:=`(n_tied = nrow(d), tie_seed = tie_seed)]
  out[]
}
# the seed is set ONCE, here, so the two pick() sweeps below are one reproducible
# sequence of draws: re-running the script with the same --seed= gives the same
# pixels, and nothing else in the script consumes random numbers.
set.seed(tie_seed)
best_site   <- counts[, pick(.SD), by = .(id, site)][, rule := "per-site week"]
best_shared <- counts[week == shared_week][, pick(.SD), by = .(id, site)][
                      , rule := "shared week"]
# `chosen` is the answer: one pixel per site, all three in the shared week
chosen <- copy(best_shared)
chosen[, `:=`(n_candidate_pixels = nrow(cand[site == .BY$site]),
              n_species_pool     = nrow(use_sp),
              wet_min_share_pct  = wet_min_share_pct,
              hsm_min = hsm_min, abund_min = abund_min,
              hsm_set = hsm_set, abundance_year = abundance_year,
              season = season), by = site]
setcolorder(chosen, c("rule", "id", "site", "week", "month", "n_species",
                      "lon", "lat", "cell", "wet_share_pct",
                      "n_tied", "tie_seed"))
setorder(chosen, rule, id)

#-------------------------------------------------------------------------------
# The species behind each chosen pixel

species_rows <- rbindlist(lapply(seq_len(nrow(chosen)), function(k) {
  r <- chosen[k]
  i <- weeks[week == r$week, wk_i]
  j <- r$pix
  s <- which(ok[[i]][, j])
  if (!length(s)) return(NULL)
  data.table(rule = r$rule, site = r$site, week = r$week, month = r$month,
             lon = r$lon, lat = r$lat,
             species        = use_sp$species[s],
             hsm_name       = use_sp$hsm_name[s],
             abund_name     = use_sp$abund_name[s],
             species_ebird_2024 = use_sp$species_ebird_2024[s],
             epi_name       = use_sp$epi_name[s],
             suitability    = H[[as.character(r$month)]][s, j],
             abundance      = A[[i]][s, j],
             prob_exceedance = use_sp$prob_exceedance[s],
             infectious_intensity = use_sp$mean_excess_viremia[s],
             infectious_duration_days = use_sp$infectious_duration_mean_cond[s])
}))
setorder(species_rows, rule, site, -abundance)

#-------------------------------------------------------------------------------
# Does the tracking data behind the kernels cover that month? (--kernel-months)
#
# A REPORT, never a gate: one kernel is fitted per species from all its steps, so
# a species with a fit has a usable kernel in every week. What this says is
# whether the distances behind it were MEASURED in the month the outbreak is
# modelled in - the thing the archived 14_data_coverage.R made visible, and
# which a count of
# "species with a kernel" silently hides. Migratory steps are left out
# (decision 2026-12-15: migration is out of scope).

if (read_steps) {
  cat("\nreading the raw step tables (--kernel-months) ...\n")
  step_month <- rbindlist(lapply(unique(species_rows$species), function(s) {
    f <- file.path(kernel_studies, gsub(" ", "_", s), "7_migration",
                   "3_active_moves_cleaned.csv")
    if (!file.exists(f)) return(data.table(species = s, month = NA_integer_, n_steps = NA_integer_))
    d <- tryCatch(fread(f, showProgress = FALSE), error = function(e) NULL)
    # the delivered CSVs date a step by `day_cycle_1`, the first day of the step
    # (the stan .rds version of this table used t1_); the others are fallbacks
    tcol <- intersect(c("day_cycle_1", "t1_", "t1", "timestamp"), names(d))
    if (is.null(d) || !length(tcol))
      return(data.table(species = s, month = NA_integer_, n_steps = NA_integer_))
    m <- as.integer(substr(as.character(d[[tcol[1]]]), 6, 7))
    if ("migration_nsd" %in% names(d)) m <- m[!as.logical(d$migration_nsd)]
    data.table(species = s, month = m)[!is.na(month), .(n_steps = .N), by = .(species, month)]
  }), fill = TRUE)
  species_rows <- merge(species_rows, step_month, by.x = c("species", "month"),
                        by.y = c("species", "month"), all.x = TRUE, sort = FALSE)
  species_rows[is.na(n_steps), n_steps := 0L]
  setnames(species_rows, "n_steps", "kernel_steps_that_month")
  chosen <- merge(chosen,
                  species_rows[, .(n_species_with_steps_that_month =
                                     sum(kernel_steps_that_month > 0)),
                               by = .(rule, site)],
                  by = c("rule", "site"), all.x = TRUE, sort = FALSE)
  setorder(chosen, rule, id)
}

fwrite(chosen, file.path(out_dir, "start_pixels_chosen.csv"))
fwrite(best_site, file.path(out_dir, "start_pixels_per_site_week.csv"))
fwrite(species_rows, file.path(out_dir, "start_pixel_species.csv"))

# The same species, one row each, with the sites they are in and how many of
# them: the list to read, where start_pixel_species.csv is the list to join on.
# Only the chosen pixels and the chosen week, so "occurs" means "has all four
# data sets at that site's pixel in that week" - not a range map.
# One row per species, keyed by the eBird 2024 name (02_species_names.R) and
# carrying, beside it, the name EACH delivery uses - so this table answers both
# "which species is at which site" and "what do I have to type to open its
# files", without anyone matching names by hand. `kernels_name` is also the
# folder the run is filed under, and the spelling 06 wants in species_per_site.
by_site <- dcast(species_rows[, .(species_ebird_2024, site, present = 1L)],
                 species_ebird_2024 ~ site, value.var = "present", fill = 0L)
site_cols <- intersect(unname(site_names), names(by_site))
by_site[, n_sites := rowSums(.SD), .SDcols = site_cols]
by_site <- merge(by_site,
                 unique(species_rows[, .(species_ebird_2024, kernels_name = species,
                                         hsm_name, abundance_name = abund_name,
                                         viremia_name = epi_name, prob_exceedance,
                                         infectious_intensity,
                                         infectious_duration_days)]),
                 by = "species_ebird_2024", all.x = TRUE)
# does every delivery spell this bird the same way? the column saves a reader
# comparing four strings per row
by_site[, one_spelling := (kernels_name == hsm_name & kernels_name == abundance_name &
                           kernels_name == viremia_name & kernels_name == species_ebird_2024)]
setcolorder(by_site, c("species_ebird_2024", "n_sites", site_cols, "kernels_name",
                       "hsm_name", "abundance_name", "viremia_name", "one_spelling"))
setorder(by_site, -n_sites, species_ebird_2024)
fwrite(by_site, file.path(out_dir, "start_pixel_species_by_site.csv"))
cat(sprintf("\nspecies at 3 / 2 / 1 of the sites: %s (%d spelled differently by some delivery)\n",
            paste(sapply(3:1, function(k) sum(by_site$n_sites == k)), collapse = " / "),
            sum(!by_site$one_spelling)))
fwrite(sp[, .(species, sp_tag, species_ebird_2024, has_kernel, has_viremia, epi_name)],
       file.path(out_dir, "species_available.csv"))

#-------------------------------------------------------------------------------
# What it found

cat("\n--------------------------------------------------------------------\n")
cat(sprintf("THE CHOSEN PIXELS - shared week %s (pool: %d species with all four sources as files)\n",
            shared_week, nrow(use_sp)))
print(chosen[, c("rule", "site", "week", "n_species", "lon", "lat",
                 "wet_share_pct", "cell",
                 if ("n_species_with_steps_that_month" %in% names(chosen))
                   "n_species_with_steps_that_month"), with = FALSE])
cat(sprintf("\nshared week %s: %d species over the three sites (worst site %d)\n",
            shared_week, shared$total[1], shared$worst[1]))
lost <- merge(best_site[, .(site, own = n_species)],
              best_shared[, .(site, shared = n_species)], by = "site")
cat("for comparison only - the best week for each site on its own, and what the\n")
cat("shared week costs it (start_pixels_per_site_week.csv):\n")
print(lost[, .(site, own, shared, lost = own - shared)])
cat("\nwritten to ", out_dir, ":\n  ", paste(list.files(out_dir), collapse = "\n  "), "\n", sep = "")

#-------------------------------------------------------------------------------
# Figure: the season profile per site, and the candidate pixels of the chosen week

if (make_fig) {
  # the sites in the order of their id (1, 2, 3), not alphabetically
  lv <- unname(site_names[order(as.integer(names(site_names)))])
  prof <- copy(prof)[, site := factor(site, levels = lv)]
  p1 <- ggplot(prof, aes(as.Date(week), n_species, colour = site)) +
    geom_line(linewidth = 0.8) + geom_point(size = 1) +
    geom_vline(xintercept = as.Date(shared_week), linetype = 2, colour = "grey40") +
    labs(title = "Species with all four data sets at the best pixel of each site in each week",
         subtitle = sprintf("dashed: the best shared week (%s). Pool: %d species; pixels: water share >= %g %%",
                            shared_week, nrow(use_sp), wet_min_share_pct),
         x = "week (start date, 2023 layers)", y = "species", colour = "site") +
    theme_minimal(base_size = 11) + theme(legend.position = "bottom")

  mp <- counts[week == shared_week]
  mp <- copy(mp)[, site := factor(site, levels = lv)]
  # the POINT layer needs the factor too: a character `site` in a second layer
  # collapses the factor and the facets come back alphabetical, so the two
  # panels of this figure disagreed on the order of the sites (fixed 2026-12-27)
  bs <- copy(best_shared)[, site := factor(site, levels = lv)]
  p2 <- ggplot(mp, aes(lon, lat, fill = n_species)) +
    geom_tile() +
    geom_point(data = bs, aes(lon, lat), shape = 4, size = 3,
               stroke = 1.1, colour = "red", inherit.aes = FALSE) +
    facet_wrap(~ site, scales = "free") +
    scale_fill_viridis_c(option = "D") +
    coord_quickmap() +
    labs(title = sprintf("Candidate pixels in the shared week (%s)", shared_week),
         subtitle = "red cross: the chosen pixel", x = NULL, y = NULL,
         fill = "species") +
    theme_minimal(base_size = 11)

  f <- file.path(out_dir, "start_pixels.png")
  png(f, width = 2200, height = 2000, res = 200)
  gridExtra::grid.arrange(p1, p2, heights = c(1, 1.3))
  dev.off()
  message("  saved: ", f)

  #-----------------------------------------------------------------------------
  # Overview: the three start pixels on one map of Europe
  #
  # At this scale a 1 km pixel is far smaller than the dot that marks it, and
  # the sample-area polygons are invisible too - the map answers "where are
  # these three places", nothing else. The numbers beside each name are the
  # species counted at that pixel in the shared week.
  eu_file <- file.path("spillover", "data", "europe", "Europe.gpkg")
  if (!file.exists(eu_file)) {
    warning("no ", eu_file, " - the overview map is skipped")
  } else {
    eu  <- vect(eu_file)
    pts <- copy(best_shared)[, site := factor(site, levels = lv)]
    setorder(pts, site)
    pts[, label := sprintf("%s\n%d species", site, n_species)]
    # a frame around the three sites, with room for the labels; the sites span
    # Doñana to the Dutch coast, so the window is wider than it is tall
    pad_x <- 9; pad_y <- 6
    xl <- range(pts$lon) + c(-pad_x, pad_x)
    yl <- range(pts$lat) + c(-pad_y, pad_y)

    p3 <- ggplot() +
      geom_spatvector(data = eu, fill = "grey93", colour = "grey55", linewidth = 0.2) +
      geom_point(data = pts, aes(lon, lat, fill = site), shape = 21, size = 4.5,
                 stroke = 0.9, colour = "grey10") +
      ggrepel::geom_label_repel(
        data = pts, aes(lon, lat, label = label), size = 3.4, lineheight = 0.95,
        label.size = 0.25, fill = "white", alpha = 0.9, box.padding = 0.9,
        min.segment.length = 0, segment.colour = "grey30") +
      coord_sf(xlim = xl, ylim = yl, expand = FALSE, crs = 4326) +
      labs(title = "The three start pixels",
           subtitle = sprintf(paste("one 1 km pixel per site, in the week of %s.",
                                    "The dot is far larger than the pixel; the",
                                    "count beside each is how many species have",
                                    "all four data sets AT that pixel in that week."),
                              shared_week),
           x = NULL, y = NULL) +
      theme_minimal(base_size = 11) +
      theme(legend.position = "none",
            panel.background = element_rect(fill = "aliceblue", colour = NA),
            panel.grid = element_line(colour = "grey85", linewidth = 0.2))

    f2 <- file.path(out_dir, "start_pixels_overview.png")
    ggsave(filename = f2, plot = p3, width = 7.5, height = 7.5, dpi = 200)
    message("  saved: ", f2)
  }
}
