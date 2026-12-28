### E4Warning
### Spillover
### 00 - Settings shared by all spillover scripts
### Authors: Anne K Scharf
###
### Summary:
###   Sourced at the top of every script in spillover/scripts/. Defines the region,
###   the selection parameters, the paths and small helpers, so all scripts use the
###   same values. See README.md for the order of the scripts.
###
###   Sections: SITES; OUTBREAK DATE; built patches (check_1, check_3); Ramsar and wet parts
###   (03); dispersal kernels and community (04-09); weekly abundance; how the
###   community is weighted, which includes the epidemiology of 01 (08, 09, 13);
###   urban areas (02, 10); paths; run identity (04-13); helpers.
###
###   WHEN the outbreak happens is the field `date` of the site (default
###   2025-07-15). The suitability set and month, the weekly abundance layer and
###   the dates in the captions all follow from it; --date=YYYY-MM-DD overrides it
###   for one run.
###
###   THE REPORT RUNS ON FOUR SITES, not on all of Europe. Each site is one entry
###   in `sites` below and is selected with --site=NAME on the command line, e.g.
###     Rscript spillover/scripts/07_species_days.R 2020 --site=SITE2
###   Everything else (region, output folder, start wetland, outbreak month) is
###   derived from that entry, so a site is added by writing one line, not by
###   editing settings in several places. spillover/scripts/run_site.sh runs the
###   whole chain for one site.
###
###   region: derived from the active site; it can also be set by hand to one of
###           - an extent c(xmin, xmax, ymin, ymax) in lon/lat (e.g. Doñana); inputs
###             are cropped to it
###           - ADM0_A3 code(s) of countries in spillover/data/europe/Europe.gpkg (e.g. "ESP",
###             c("ESP", "PRT")); inputs are cropped and masked to the country polygon(s)
###           - NULL for the whole study extent (Europe)
###   region_name: name of the output subfolder (and plot titles); for country codes
###           and NULL it can be left NULL (then the codes or "EU" are used).
###
### HPC: No — configuration file, not run directly.
###
### All scripts are run from the project folder (e4w).

#-------------------------------------------------------------------------------
# Sites
#
# The four sites of the report, one entry each. Fields:
#   ramsar_id  : Ramsar id of the wetland the outbreak starts in (column
#                `ramsarid` of the RSIS polygons). EXACT - prefer it to a name.
#   pattern    : alternative to ramsar_id, a regular expression on the site name.
#                At European scale a pattern can match several sites, so it is a
#                fallback, not the first choice.
#   date       : DATE OF THE OUTBREAK, "YYYY-MM-DD". Everything seasonal is
#                derived from it (see the Outbreak date section below), so the
#                season is set here once and nowhere else.
#   extent     : c(xmin, xmax, ymin, ymax) in lon/lat for the layers of 03 and
#                the check scripts.
#                NA = derive it from the Ramsar polygons plus `buffer_deg`
#                (site_extent() below, cached in spillover/results/layers/site_extents.csv).
#   buffer_deg : how far around the wetland the layers reach when extent is NA.
#
# The extent only has to contain the WETLAND and its surroundings, not the
# dispersal: the day surfaces grow out of it by themselves (the convolution
# extends the raster) and the suitability maps are read at their full extent.
#
# Doñana keeps the extent it was developed with, so the layers already built for
# it stay valid; new sites get theirs from the Ramsar polygons.
# Month and day names in captions follow the machine's LC_TIME, and this server
# runs a German locale - every figure of 07, 08, 09 and 10 read "15 Juli 2025" in
# an otherwise English report. Pinned here rather than in each script so that one
# line covers every step that formats a date. (2026-12-20, external review.)
invisible(Sys.setlocale(category = "LC_TIME", locale = "C"))

sites <- list(
  Donana = list(ramsar_id = 234L, pattern = "Do.ana", date = "2025-07-15",
                extent = c(-8.1647203579418353, -5.1434116331096202,
                            36.656818165928762,  38.133672340897654))
  # ---- the three remaining report sites: add one line each, then run
  #      spillover/scripts/run_site.sh NAME. Examples of the form (the ids are
  #      NOT filled in - look them up in the RSIS polygons, see list_ramsar()):
  # , SITE2 = list(ramsar_id = NA_integer_, date = "2025-07-15", extent = NA, buffer_deg = 1.0)
  # , SITE3 = list(ramsar_id = NA_integer_, date = "2025-07-15", extent = NA, buffer_deg = 1.0)
  # , SITE4 = list(ramsar_id = NA_integer_, date = "2025-07-15", extent = NA, buffer_deg = 1.0)
)

# Ramsar Sites Information Service polygons (features_published.zip, unzipped).
# Defined here and not in the Ramsar section below, because the site extents are
# derived from it while `sites` is being read.
ramsar_file <- file.path("spillover", "data", "ramsar", "features_published", "features_publishedPolygon.shp")

# The RSIS .dbf is ISO-8859-1 (see features_publishedPolygon.cst), so the names
# have to be converted before anything greps them - otherwise every accented
# site name raises "unable to translate ... to a wide string". 03 does the same.
read_ramsar <- function(file = ramsar_file) {
  v <- terra::vect(x = file)
  v$officialna <- iconv(x = v$officialna, from = "latin1", to = "UTF-8")
  v$country_en <- iconv(x = v$country_en, from = "latin1", to = "UTF-8")
  v
}

# The map extent of a site, when its `extent` is NA: the bounding box of its
# Ramsar polygons plus `buffer_deg` degrees. Reading the 145 MB RSIS shapefile
# takes a moment, so the result is cached per site in
# spillover/results/layers/site_extents.csv and only computed once. Delete that row
# (or the file) to recompute, e.g. after changing buffer_deg.
site_extent <- function(name, sites_def = sites,
                        cache = file.path("spillover", "results", "layers", "site_extents.csv")) {
  if (file.exists(cache)) {
    cc <- utils::read.csv(file = cache, stringsAsFactors = FALSE)
    hit <- cc[cc$site == name, ]
    if (nrow(hit) == 1)
      return(c(hit$xmin, hit$xmax, hit$ymin, hit$ymax))
  }
  sdef <- sites_def[[name]]
  buf  <- if (is.null(sdef$buffer_deg)) 1.0 else sdef$buffer_deg
  v    <- read_ramsar()
  sel  <- if (!is.null(sdef$ramsar_id) && !is.na(sdef$ramsar_id))
            v[v$ramsarid %in% sdef$ramsar_id, ] else
            v[grepl(sdef$pattern, v$officialna), ]
  if (!nrow(sel))
    stop("no Ramsar polygon for site '", name, "' - check ramsar_id / pattern (list_ramsar())")
  e <- terra::ext(sel)
  out <- c(e$xmin - buf, e$xmax + buf, e$ymin - buf, e$ymax + buf)
  dir.create(path = dirname(cache), recursive = TRUE, showWarnings = FALSE)
  row <- data.frame(site = name, xmin = out[1], xmax = out[2], ymin = out[3], ymax = out[4],
                    buffer_deg = buf, n_polygons = nrow(sel),
                    ramsar_name = paste(unique(sel$officialna), collapse = " | "))
  utils::write.csv(x = if (file.exists(cache))
                         rbind(utils::read.csv(file = cache, stringsAsFactors = FALSE), row) else row,
                   file = cache, row.names = FALSE)
  message("site '", name, "': extent derived from ", nrow(sel), " Ramsar polygon(s), buffer ",
          buf, " deg -> ", paste(round(out, 3), collapse = ", "))
  out
}

# Look up Ramsar ids by name, to fill in `sites`:
#   list_ramsar("Do.ana")          list_ramsar(country = "Spain")
list_ramsar <- function(pattern = NULL, country = NULL) {
  v <- read_ramsar()
  d <- as.data.frame(v)[, c("ramsarid", "officialna", "iso3", "country_en", "area_off")]
  if (!is.null(pattern)) d <- d[grepl(pattern, d$officialna, ignore.case = TRUE), ]
  if (!is.null(country)) d <- d[grepl(country, d$country_en, ignore.case = TRUE), ]
  d[order(-d$area_off), ]
}

# Which site this run is for: --site=NAME on the command line, otherwise this.
# NULL means "no site": then set region / region_name by hand below (country
# codes or NULL for all of Europe), which is how a Europe-wide run would go.
active_site <- "Donana"
.cli_site <- grep("^--site=", commandArgs(trailingOnly = TRUE), value = TRUE)
if (length(.cli_site)) active_site <- sub("^--site=", "", .cli_site[1])

if (!is.null(active_site)) {
  if (!active_site %in% names(sites))
    stop("unknown site '", active_site, "' - known: ", paste(names(sites), collapse = ", "),
         " (add it to `sites` in 00_settings.R)")
  .site       <- sites[[active_site]]
  region_name <- active_site
  site_id      <- if (is.null(.site$ramsar_id) || is.na(.site$ramsar_id)) NULL else .site$ramsar_id
  site_pattern <- .site$pattern
  if (is.null(site_id) && is.null(site_pattern))
    stop("site '", active_site, "' needs a ramsar_id or a pattern")
  region <- if (!is.null(.site$extent) && length(.site$extent) == 4 &&
                all(is.finite(.site$extent))) .site$extent else site_extent(active_site)
} else {
  region      <- NULL          # or "ESP", c("ESP", "PRT") - see the header
  region_name <- NULL
  site_id      <- NULL
  site_pattern <- "Do.ana"
}

#-------------------------------------------------------------------------------
# Outbreak date
#
# WHEN the outbreak happens, as one date. Everything seasonal is derived from it,
# so changing the date here changes the whole run and nothing has to be edited
# anywhere else:
#   hsm_year       the habitat suitability run to read      -> hsm_set
#   hsm_month      which monthly suitability map weights the dispersal (05-09)
#   abundance_week which weekly eBird layer 08 reads (abundance_file_any())
#   day_date(n)    the calendar date of day n, for figure captions
# The date comes from the active site (field `date` in `sites`), so different
# sites can have different outbreak dates; --date=YYYY-MM-DD overrides it for one
# run, as --site=NAME does for the site:
#   Rscript spillover/scripts/07_species_days.R 2020 --date=2025-08-01
# It is part of run_settings, so a run for another date lands in its own folder.
#
# NOT derived from it: the YEAR argument of 03 and the checks (the Esri land-cover year,
# which only covers 2017-2023) and the PROBA epoch of the wet layer. Those
# describe the landscape, not the season of the outbreak.
outbreak_date <- as.Date(if (!is.null(active_site) && !is.null(sites[[active_site]]$date))
                           sites[[active_site]]$date else "2025-07-15")
.cli_date <- grep("^--date=", commandArgs(trailingOnly = TRUE), value = TRUE)
if (length(.cli_date)) outbreak_date <- as.Date(sub("^--date=", "", .cli_date[1]))
if (is.na(outbreak_date))
  stop("outbreak date is not a date - use \"YYYY-MM-DD\" in `sites` or --date=YYYY-MM-DD")

# the calendar date of day n of the dispersal (day 0 = the outbreak)
day_date <- function(n) outbreak_date + n
# the outbreak in words, for figure captions
outbreak_label <- function() format(outbreak_date, "%d %B %Y")

#-------------------------------------------------------------------------------
# Built-up patches and their summary (check_1, check_3; not pipeline steps)

min_share_pct <- c(10, 25)      # percent; candidate cells: built share >= this (one output per value)
min_area_km2  <- 1              # km² of built area a patch must contain to be kept
directions    <- 8L             # 8 = queen (sides or corners), 4 = rook (sides only)

#-------------------------------------------------------------------------------
# Ramsar sites and their wet parts (03)

# ramsar_file: defined in the Sites section above (the site extents need it)
# a ~1 km cell belongs to a Ramsar site if at least this share of it lies inside
# the site (50 % ~ "cell centre inside")
ramsar_min_cover_pct <- 50

# Wet parts = Ramsar cells whose wet share (water + wetland) is >= wet_min_share_pct.
# The SOURCE below was decided (answered question 1.2); the thresholds here
# (wet_min_share_pct, ramsar_min_cover_pct, wet_land_only) are assistant defaults
# nobody confirmed - open question 7.7.
# These cells are the starting points of the dispersal simulation.
#   "esri"       : Esri IO LULC shares of HSM 05a, classes wet_esri_classes, year of
#                  the run. Only for testing: Esri "flooded vegetation" misses most
#                  seasonal marshes (e.g. Doñana).
#   "copernicus" : HRL Water and Wetness 2018 shares. PARKED: the CLMS route is
#                  not part of the pipeline any more (PROBA answers the same
#                  question and needs no portal). The download and processing
#                  scripts are kept in spillover/scripts/reserve/ (copernicus_*.R); this
#                  branch of 03 only works after they have been run again.
#   "proba"      : Copernicus Global Land Service Land Cover 100 m, collection 3,
#                  epoch 2019 (PROBA-V), aggregated to 1 km by ERGO and published
#                  on Zenodo (10.5281/zenodo.11164943, E4COV35). Seasonal and
#                  permanent water as two separate percentages - the only source
#                  here that sees SEASONAL water, which is what Esri misses.
#                  Processed to our grid by 03_ramsar_wetlands.R itself.
# DECIDED 2026-12-19 (evidence: check_4, spillover/results/layers/Donana/plots/
# compare_wet_sources.png): "proba". Esri and PROBA barely overlap at Donana
# (Jaccard 0.30): the Esri cells are the coastal/estuary ribbon, a third of them
# partly sea, while PROBA puts 138 cells INLAND in the marismas, where Esri sees
# 2 % water and 0.5 % wetland. 174 of PROBA's Ramsar cells are seasonal-only -
# the class Esri lacks. "esri" is kept for the comparison, not for the results.
wet_source           <- "proba"
# --wet=SOURCE on the command line overrides it, so the sources can be built and
# compared without editing this file (check_4_compare_wet_sources.R does exactly
# that, one run per source).
.cli_wet <- grep("^--wet=", commandArgs(trailingOnly = TRUE), value = TRUE)
if (length(.cli_wet)) wet_source <- sub("^--wet=", "", .cli_wet[1])
wet_esri_classes     <- c("wetland", "water")

# How the Esri years are combined (wet_source = "esri"). A single year is an
# arbitrary input: at Donana the wet cells of the Ramsar site range from 260
# (2021) to 361 (2018) over 2017-2023, i.e. +39 % for the year alone.
#   "single"      : the year given on the command line
#   "mean"        : mean share over wet_esri_years, then threshold (285 cells)
#   "persistence" : cell counts as wet when its share passes the threshold in at
#                   least wet_min_years of wet_esri_years - the typical rather
#                   than the exceptional wetland, and immune to one wet year
# The share written for a persistence layer is the MEDIAN share over the years
# the cell was wet, so the start weights (wet km2) stay meaningful.
wet_esri_rule        <- "persistence"
wet_esri_years       <- 2017:2023
wet_min_years        <- 5L

# PROBA / CGLS (wet_source = "proba"): which of the two percentage layers count
# as wet. Seasonal water alone is the marsh signal; with permanent water added
# the layer is comparable to the Esri "water + wetland" definition.
wet_proba_layers     <- c("seasonal", "permanent")
proba_raw_dir        <- file.path("spillover", "data", "ERProbaLLC2019Water")
wet_copernicus_layer <- "waw_wet_water"
wet_min_share_pct    <- 10
# keep only cells touching land (eu_file): Ramsar sites can include sea,
# and Esri "water" does not separate sea from inland water
wet_land_only        <- TRUE

#-------------------------------------------------------------------------------
# Dispersal kernels and community surfaces (04-09)

# Fitted daily-distance kernels: the real fits delivered on 2026-12-17.
#   spillover/data/kernels/Studies/{Genus_species}/7_migration/3_active_moves_cleaned.csv
#     raw daily steps, distances in KM, coordinates in lon/lat (04)
#   spillover/data/kernels/Studies/{Genus_species}/9_distance_fits/
#     9_distance_fits_parameters.csv      posterior summaries, one row per parameter
#     9_distance_fits_loo_comparison.csv  LOO ranking of the five kernel families
kernel_dir   <- file.path("spillover", "data", "kernels")

# --kernels=DIR puts another kernel folder of the same shape in its place, for
# one run. It exists for the SYNTHETIC set of check_12 (four invented species
# whose true kernel and true roost fidelity are known), so that 04, check_5,
# check_6 and check_7 can be run against a known answer:
#   Rscript spillover/scripts/04_kernel_step_stats.R --kernels=spillover/local/kernels_synthetic
# Such a set has no habitat suitability maps, so the default species list cannot
# require one (`kernel_require_hsm` below). It is also hashed into `kernel_set`
# and therefore into `step_hash`, so it writes into its own step folder and
# cannot overwrite the statistics of the delivered kernels.
.cli_kern <- grep("^--kernels=", commandArgs(trailingOnly = TRUE), value = TRUE)
kernel_alt <- length(.cli_kern) > 0
if (kernel_alt) {
  kernel_dir <- sub("^--kernels=", "", .cli_kern[1])
  if (!dir.exists(file.path(kernel_dir, "Studies")))
    stop("--kernels= names a folder with no Studies/ in it: ", kernel_dir)
}
kernel_require_hsm <- !kernel_alt

# Habitat suitability maps, as the HSM pipeline writes them (INT2U 0-1000):
# hsm_dir/{hsm_set}/{Genus_species}_{MM}.tif. hsm_grid() below makes 03 build its
# layers on exactly this grid.
# The spillover model reads its copy under spillover/data, NOT hsm/results: only
# spillover/ goes to Globus, so everything the chain needs has to be inside it
# (user, 2026-12-21). A new suitability run is copied into spillover/data/hsm_maps/{set}/.
hsm_dir      <- file.path("spillover", "data", "hsm_maps")
# set and month both come from the outbreak date, so the maps cannot be out of
# step with it. Set hsm_set by hand only to read a suitability run of another
# year than the outbreak (the 2025 run is the only one at the moment).
hsm_set      <- format(outbreak_date, "%Y")
hsm_month    <- as.integer(format(outbreak_date, "%m"))

# Species to run. Default: every species with a kernel fit that also has a
# habitat suitability map for hsm_month (99 of the 191 fitted species in July
# 2025) - a species without one cannot be weighted and would drop out of 05
# anyway. Species names come from the folder names under Studies (Genus_species),
# which are also the names of the suitability maps.
#   test run: species <- c("Anas platyrhynchos", "Ciconia nigra")
# Which species the analysis uses is NOT decided (open question 4.11): this
# function answers "those with a kernel fit and a suitability map for the month",
# and the weighting then narrows it further - abundance and prevalence for `ap`.
# Epidemiology could narrow it too: the estimated WNV infection parameters cover
# 142 of the 191 kernel species by name and 150 with the synonyms 01 applies,
# but all 99 of the July 2025 Donana run, so today it filters nothing. A run
# whose species it does not cover follows `epi_missing`. 08 records every
# species with a status, so another rule can be applied without re-running the
# chain.
kernel_species <- function(dir = kernel_dir, month = hsm_month, maps = hsm_dir,
                           set = hsm_set, require_hsm = TRUE) {
  tags <- list.dirs(path = file.path(dir, "Studies"), full.names = FALSE, recursive = FALSE)
  # both fit files, so a partial delivery is caught here and not inside read_fits
  tags <- tags[file.exists(file.path(dir, "Studies", tags, "9_distance_fits",
                                     "9_distance_fits_parameters.csv")) &
               file.exists(file.path(dir, "Studies", tags, "9_distance_fits",
                                     "9_distance_fits_loo_comparison.csv"))]
  if (require_hsm)
    tags <- tags[file.exists(file.path(maps, set, sprintf("%s_%02d.tif", tags, month)))]
  if (!length(tags))
    stop("no species with a kernel fit", if (require_hsm) " and a suitability map" else "",
         " in ", dir)
  sort(gsub("_", " ", tags))
}
# A clear message when the outbreak year has no suitability run of its own: the
# maps are the first thing that stops matching a date nobody has maps for.
if (!dir.exists(file.path(hsm_dir, hsm_set)))
  stop("no habitat suitability maps for ", hsm_set, " in ", hsm_dir,
       " (hsm_set follows the outbreak date ", format(outbreak_date),
       ") - available: ", paste(list.dirs(hsm_dir, full.names = FALSE, recursive = FALSE),
                                collapse = ", "),
       ". Set hsm_set by hand in 00_settings.R to use a run of another year.")
species      <- kernel_species(require_hsm = kernel_require_hsm)

#-------------------------------------------------------------------------------
# Weekly abundance (read by 08, which turns it into the weights 09 applies)
#
# eBird Status & Trends weekly layers, 52 per species and year, named after the
# FIRST DAY of their week: Weekly/.../{Genus_species}/weekly_index_{YYYY-MM-DD}.tif.
# THE YEAR OF THE OUTBREAK IS IGNORED here (user, 2026-12-20): only day and month
# decide the week, so any outbreak year can use the one epoch that is on disk
# (2023). 15 July -> the week beginning 12 July.
# NB the `competence` below is the name of the delivered eBird folder
# ("Competence Species"), and has nothing to do with host competence, which since
# 2026-12-22 is the P x I of the estimated WNV infection parameters (01).
abundance_dir   <- file.path("spillover", "data", "abundance")
abundance_epoch <- 2023L   # only the folder names; the week match ignores the year
abundance_sets  <- c(competence = file.path("Competence Species", "Weekly",
                                            sprintf("Geotiff_index_%d_aligned", 2023L)),
                     prevalence = file.path("Prevalenc Species", "Weekly",
                                            sprintf("ebird_index_average_reference_%d", 2023L)))

# The weekly layer whose week contains `date`: the latest week start on or before
# it, compared on MONTH AND DAY alone - the year of the outbreak and the year of
# the files play no part (user, 2026-12-20). "MM-DD" sorts in calendar order, so
# the comparison is a string comparison and no date arithmetic can reintroduce a
# year (29 February lands in the week that starts before it, as any other day
# does). A date before the first week start falls back to the last week, which is
# the one that runs over new year. Returns the date STRING the file names carry.
abundance_week <- function(date = outbreak_date, set = abundance_sets[["competence"]],
                           dir = abundance_dir) {
  sp <- list.dirs(path = file.path(dir, set), full.names = FALSE, recursive = FALSE)
  if (!length(sp)) stop("no species folders under ", file.path(dir, set))
  wk <- list.files(path = file.path(dir, set, sp[1]), pattern = "^weekly_index_.*\\.tif$")
  wk <- sort(sub("^weekly_index_(.*)\\.tif$", "\\1", wk))
  if (!length(wk)) stop("no weekly_index_*.tif in ", file.path(dir, set, sp[1]))
  md  <- substr(wk, 6, 10)                       # "MM-DD" of each week start
  wk  <- wk[order(md)]                           # calendar order, whatever the file year
  hit <- wk[sort(md) <= format(date, "%m-%d")]
  if (length(hit)) hit[length(hit)] else wk[length(wk)]
}

# the weekly layer of one species, or NA when that species has none
abundance_file <- function(sp, week = NULL, set = abundance_sets[["competence"]],
                           dir = abundance_dir) {
  if (is.null(week)) week <- abundance_week(set = set, dir = dir)
  f <- file.path(dir, set, gsub(" ", "_", sp), sprintf("weekly_index_%s.tif", week))
  ifelse(file.exists(f), f, NA_character_)
}

# The prevalence layers sit one level deeper: species whose records are positive
# or negative for WNV are in two folders, so the species folder has to be looked
# for in both. Only the eBird abundance index is read from them - a species
# missing from the competence set may still have a weekly layer here.
abundance_file_any <- function(sp, week = NULL) {
  f <- abundance_file(sp = sp, week = week, set = abundance_sets[["competence"]])
  if (!is.na(f)) return(f)
  wk <- if (is.null(week)) abundance_week(set = abundance_sets[["prevalence"]]) else week
  for (sub in c("Positive", "Negative")) {
    g <- file.path(abundance_dir, abundance_sets[["prevalence"]], sub,
                   gsub(" ", "_", sp), sprintf("weekly_index_%s.tif", wk))
    if (file.exists(g)) return(g)
  }
  NA_character_
}

#-------------------------------------------------------------------------------
# How the community is weighted (08, 09, 13)
#
# The two approaches CLAUDE.md asks to compare, as one setting:
#   "step1" abundance plays no part -> the potential reach of the community.
#           With use_epi every species still carries its daily epidemiological
#           contribution W = P x I x f (see epi_weights()) - that is
#           epidemiology, not abundance.
#   "ap"    abundance x prevalence x W
# The per-species day surfaces of 07 do not depend on this, so both read the
# same run folder and the weighting is only a tag in 09's file names - no new
# run_hash, and 07 is not re-run. --weights=NAME overrides it for one run.
#
# There used to be a third, "apc", which multiplied in `AUC_above_PFU6` from
# All_Species_Merged.xlsx as host competence. It is GONE (user, 2026-12-22): the
# estimated WNV infection parameters that arrived that day REPLACE that column:
# the provider's own "clarification" at the foot of details_table.txt says P
# "substitutes AUC above 6 PFU/ml ... now is a continuum and you will be able to
# play with more species". P and I together do the work competence did, so `apc`
# would have multiplied it in twice. The continuum is the point: the old column
# was > 0 for 11 of the 99 July species, and P is > 0 for all 99. The
# instruction that came with the real data is followed as written and the
# earlier assumption is not mixed into it. See the decision
# log, 2026-12-22, and answered question 4.4/4.5.
community_weights <- "step1"
.cli_w <- grep("^--weights=", commandArgs(trailingOnly = TRUE), value = TRUE)
if (length(.cli_w)) community_weights <- sub("^--weights=", "", .cli_w[1])
if (community_weights == "apc")
  stop("the `apc` weighting was removed on 2026-12-22: host competence is now ",
       "P x I of the estimated WNV infection parameters (01) and is already in ",
       "every weighting. Use step1 or ap.")
if (!community_weights %in% c("step1", "ap"))
  stop("community_weights must be step1 or ap, not '", community_weights, "'")

# A_s, the number of birds of a species at the outbreak wetland, from the weekly
# eBird index over the wet start cells:
#   "mean" the index of an average wet cell   (relative abundance at the site)
#   "sum"  the index summed over the distinct abundance cells the wetland covers
#          (closer to "how many birds are in the wetland", but it mixes the 3 km
#          eBird cells with the 1 km model grid)
# "mean" makes A_s an abundance DENSITY, so wetland size drops out of step 2:
# open question 7.4.
abundance_stat    <- "mean"
# v_s, the probability that a bird carries the virus, from All_Species_Merged.xlsx:
#   "global" global_ratio; "region" the entry of `prevalence_region` in regions_ratios
prevalence_source <- "global"
prevalence_region <- "10"        # only used by prevalence_source = "region"
# Host competence is NOT read from All_Species_Merged.xlsx any more. Its
# `AUC_above_PFU6` was the only number on hand while open question 4.4 was open
# (it is > 0 for 11 of the 99 species of the July Donana run and 0 for the house
# sparrow, a known competent host). Since 2026-12-22 competence comes from the
# estimated WNV infection parameters instead, as P(s) x I(s) - I being the AUC
# above the same 6 log10 PFU/mL threshold divided by the infectious duration -
# and it is part of the epidemiological weight of EVERY weighting, not of a
# separate one. The merged file is still read, for prevalence only.
merged_file       <- file.path(abundance_dir, "All_Species_Merged.xlsx")

# The tag every file of 09-12 carries, so the weightings cannot overwrite
# each other's rasters, statistics or figures.
weight_tag <- function(w = community_weights) w
# The weights table 08 writes and 09 reads (species, day, weight, ...).
weights_file <- function(w = community_weights, dir = com_dir)
  file.path(dir, sprintf("community_weights_%s_%s_hsm%s_%02d.csv", w, fit_id, hsm_set, hsm_month))

# WNV epidemiology per species: the latent period, the infectious duration, the
# probability of reaching infectious viraemia at all and how infectious the bird
# then is. REAL ESTIMATES since 2026-12-22, not placeholders: 01 derives this
# table from the delivered viraemia-curve parameters below, and the chain follows
# `details_table.txt` in that folder as written.
epi_source_dir  <- file.path("spillover", "data", "estimated_WNV_infection_parameters")
epi_source_file <- file.path(epi_source_dir, "WNV_uncalibrated_T6_dispersal_parameters.xlsx")
epi_file     <- file.path("spillover", "results", "epidemiology",
                          "wnv_epi_parameters_kernel_species.csv")
# A digest of the table's CONTENTS, so that a changed epidemiology forces a new
# run folder instead of mixing day surfaces built from two different ones - the
# move from the simulated placeholder to these estimates changes every run hash,
# which is the point. "none" when the file is absent, which only matters if
# use_epi is FALSE (read_epi stops otherwise).
epi_digest   <- if (file.exists(epi_file))
  paste0("e", substr(digest::digest(object = readLines(con = epi_file, warn = FALSE),
                                    algo = "xxhash32"), 1, 6)) else "none"

# use_epi = TRUE: each species is propagated for exactly as long as it can carry
# the virus, and weighted by its daily epidemiological contribution (07-12).
# FALSE: the old behaviour, n_days for everybody and every day weighted 1.
use_epi      <- TRUE
# Safety cap on the per-species day count, so one absurd epi row cannot start a
# 60-day run. A species whose window is longer is truncated, and 07 says so.
# 6 because the delivered parameters put the longest window (latent + infectious)
# at 4.42 days: "after 5 days, species can not be infectious anymore, and there
# is no need to model more than 5 days of dispersion" (details_table.txt). The
# cap is one day above that so it stays a guard rail and never silently binds.
n_days_max   <- 6L
# What a species with NO row in the epidemiology table is worth. The delivered
# table covers every species of the July 2025 Donana run, so nothing triggers
# this today; it decides what happens on a run whose species it does not cover.
#   "zero" the species is propagated for one day and contributes nothing
#   "one"  the old fallback: n_days days, fully infectious on each (DANGEROUS -
#          a bird with no evidence that it amplifies WNV becomes the most
#          infectious bird in the community)
# Default chosen by the assistant, nobody having decided it (2026-12-22):
# open question 7.6.
epi_missing  <- "zero"
if (!epi_missing %in% c("zero", "one"))
  stop("epi_missing must be 'zero' or 'one', not '", epi_missing, "'")

# Reads epi_file (written by 01). One row per species:
#   prob_exceedance      - P(s), probability of reaching infectious viraemia
#   infectious_from_day  - L(s), the latent period; nothing before this
#   infectious_to_day    - L(s) + D(s), the end of the infectious window
#   infectious_intensity - I(s), mean viraemia above the threshold while infectious
read_epi <- function(file = epi_file) {
  if (!file.exists(file)) stop("epidemiology table not found: ", file,
                               " - run 01_epi_parameters.R")
  e <- data.table::fread(file)
  need <- c("species", "prob_exceedance", "infectious_from_day", "infectious_to_day",
            "infectious_intensity")
  if (!all(need %in% names(e)))
    stop("epidemiology table needs the columns: ", paste(need, collapse = ", "),
         " (missing: ", paste(setdiff(need, names(e)), collapse = ", "),
         ") - the simulated placeholder of before 2026-12-22 does not have them")
  # A row that is PRESENT but says the species never becomes infectious
  # (infectious_to_day <= infectious_from_day) is data, not a defect: such a
  # species is kept, and the overlap formula in epi_weights() gives it weight 0
  # on every day, which is what its row says.
  #
  # It used to be dropped here. Being then absent from the table, it fell through
  # epi_weights()' "missing species" branch and came back as weight 1 on every day
  # for n_days - i.e. a bird the data says cannot transmit was modelled as
  # maximally infectious. No row in the simulated table triggers it, so nothing is
  # wrong today; it would have fired on the first real table carrying a
  # non-viraemic species. (Fixed 2026-12-20, external review.)
  #
  # A row whose parameters are NA is a species the delivered table does not
  # cover (01 writes it with NA rather than leaving it out, so the gap is
  # visible). It is dropped here and then handled by `epi_missing`.
  broken <- e[is.na(infectious_from_day) | is.na(infectious_to_day) |
                is.na(prob_exceedance) | is.na(infectious_intensity)]
  # a message, not a warning: 01 reports the gap against the run's species and
  # 07 warns if one of them is actually affected, so warning here would fire on
  # every script for species the run does not contain
  if (nrow(broken))
    message(nrow(broken), " of ", nrow(e), " species in the epidemiology table have no WNV ",
            "infection parameters and are dropped from it (epi_missing = '", epi_missing, "'): ",
            paste(utils::head(broken$species, 10), collapse = ", "),
            if (nrow(broken) > 10) ", ..." else "")
  e <- e[!is.na(infectious_from_day) & !is.na(infectious_to_day) &
           !is.na(prob_exceedance) & !is.na(infectious_intensity)]
  never <- e[infectious_to_day <= infectious_from_day]
  if (nrow(never))
    message(nrow(never), " species never become infectious in the epidemiology table ",
            "and carry weight 0 on every day: ",
            paste(utils::head(never$species, 10), collapse = ", "))
  unique(e[, ..need], by = "species")
}

# How many days a species has to be propagated: until its infectious window ends.
# Day dd covers the interval (dd-1, dd] after infection, so a window ending at
# 3.87 needs 4 days. With the delivered parameters this is 4 or 5 days for every
# covered species. A species the table does not cover follows `epi_missing`.
epi_days <- function(sp, epi = read_epi()) {
  i <- match(sp, epi$species)
  d <- pmin(ceiling(epi$infectious_to_day[i]), n_days_max)
  # a species that never becomes infectious is flown for one day and weighted 0,
  # rather than for however many days its (reversed) window happens to span
  d[!is.na(i) & epi$infectious_to_day[i] <= epi$infectious_from_day[i]] <- 1L
  d[is.na(d)] <- if (epi_missing == "zero") 1L else n_days
  stats::setNames(as.integer(pmax(d, 1L)), sp)
}

# The daily epidemiological contribution of a species, as `details_table.txt`
# prescribes it:
#
#     W(s,d) = P(s) * I(s) * f(s,d)
#     f(s,d) = max(0, min(d, L+D) - max(d-1, L))
#
# f is the fraction of day d the bird spends infectious: 0 while it is still
# latent, 1 in the middle of the window, a part day at each end - the window is
# NOT rounded to whole days. P is the probability that the bird reaches
# infectious viraemia at all and I how infectious it is on average while it
# does; together they are what used to be called host competence, and they are
# constant over the days. The bird still flies throughout (07 propagates it from
# day 1): the latent period is handled by the WEIGHT, not by holding the bird at
# the wetland, because a latent bird is travelling and becomes infectious
# wherever it has got to by then.
#
# Returns one row per species and day with
#   inf_fraction  f(s,d)
#   p_exceed      P(s)
#   intensity     I(s)
#   weight        W(s,d), which is what 07-13 multiply the surfaces by
epi_weights <- function(sp, days = NULL, epi = read_epi()) {
  if (is.null(days)) days <- epi_days(sp = sp, epi = epi)
  w <- data.table::rbindlist(lapply(seq_along(sp), function(i) {
    r  <- epi[species == sp[i]]
    dd <- seq_len(days[[i]])
    if (nrow(r) == 0) {
      # not in the table: `epi_missing` decides, and "one" is the old fallback
      f <- rep(if (epi_missing == "zero") 0 else 1, length(dd))
      p <- ifelse(epi_missing == "zero", 0, 1); it <- 1
    } else {
      f <- pmax(0, pmin(dd, r$infectious_to_day) - pmax(dd - 1, r$infectious_from_day))
      p <- r$prob_exceedance; it <- r$infectious_intensity
    }
    data.table::data.table(species = sp[i], day = dd,
                           inf_fraction = round(f, 6), p_exceed = p, intensity = it,
                           weight = round(p * it * f, 9))
  }))
  w[]
}

# Figures: how many species get their own row of day maps (07) or their own colour
# (09-12). Past a handful the panels are unreadable, so the rest are summarised.
map_species_max <- 6L
# weight of a starting cell: "wet_area" (wet km2 of the cell) or "equal"
start_weight <- "wet_area"
# which fit to use: "sl_max" = maximum daily distance, "sl_median" = median daily
# distance. These are also the column names in 3_active_moves_cleaned.csv.
sl_var       <- "sl_max"
# TRUE = NSD-GAM migratory filter applied, i.e. migratory steps removed
# (fit ids ..._filter_nsd_...; FALSE = ..._filter_none_...).
# The spillover model is about local movement, so this stays TRUE.
nsd_filter   <- TRUE

# The two names of a fit:
#   fit_key = how it is called in the delivered CSVs (column fit_id there)
#   fit_id  = the short tag that goes into our own output file names
fit_key      <- sprintf("3_active_moves_cleaned_filter_%s_%s",
                        if (nsd_filter) "nsd" else "none", sl_var)
fit_id       <- sprintf("nsd_%s_%s", nsd_filter, sl_var)
# "best" = lowest LOOIC, or one of exponential / gamma / weibull / hcauchy / lognormal
kernel_pick  <- "best"
# lower truncation of the fits (km): steps below 50 m were not fitted
L_km         <- 50 / 1000
# kernel window radius = this quantile of the daily distance; mass beyond is
# dropped (reported in the stats). Also caps the impossible tail of hcauchy.
kernel_quant <- 0.99

# Where to cut the fitted kernel's heavy tail. The half-Cauchy of Ciconia nigra
# draws thousands of km, which is impossible in a day, and the kernel developer
# had no rule for it (question 7), so the decision is ours:
#   "max_observed" : the largest observed non-migratory step of that species,
#                    from 04 - data-based, species-specific and reportable
#   "quantile"     : the kernel_quant distance of the fitted kernel
#   "quantile_obs" : the `tail_quant` quantile of the OBSERVED steps - data-based
#                    like max_observed but not hostage to one outlier. Measured at
#                    Donana: the mallard's largest step is 5x its 99.9 % (278 vs
#                    56 km, a 24x bigger kernel matrix for 0.06 % of the fitted
#                    mass), while the stork's heavy tail barely moves.
# STILL UNDECIDED (open_questions.md 2.2). Every caption prints tail_rule_label(),
# so whatever stands here is what the figures say. With the full set (99 run
# species, July 2025) the truncation distance is median 362 km / max 1209 km
# under quantile_obs, and median 631 km / max 1685 km under max_observed.
tail_rule <- "quantile_obs"
tail_quant <- 0.999     # only used by "quantile_obs"; 04 writes this column

# Roost fidelity. The fitted distances are EXCURSION distances from the night
# roost, not displacements, so the kernel always moves the bird; really a mallard
# keeps the same roost on most days (median roost move 40 m). With this on, the
# kernel is mixed with a point mass at the origin of size `stay_share` (per
# species, measured by 04), which stops the chain spreading about twice as fast
# as the tracking data does. See spillover/docs/kernels/audit.md.
use_roost_fidelity <- TRUE
# ONE GLOBAL VALUE for all 191 species, chosen for the raster (half a cell of
# 1/120 deg ~ 0.927 km). Swept on 2026-12-22 against the observed roost
# displacement at lags >= 2 (out of sample): the chain is insensitive between
# 0.25 and 1 km and 0.5 is where the modelled q90 matches the observed one best
# (median ratio 0.979; 1.305 at 0.1 km, 0.578 at 2 km), so the convenient value
# is also the calibrated one. It is a distance test only: no
# clustering, no roost identity, so a bird alternating between two roosts 2 km
# apart scores stay_share 0 although it only ever uses two. A threshold scaled to
# each species' own movement would be defensible and has not been tried.
# See spillover/docs/roosts.md.
# ONE global threshold for 191 species, and a pure distance test: open question 7.2.
stay_km <- 0.5          # a roost move below this counts as "stayed" (~half a cell)

# Which step habitat suitability weights, ONCE per day. The two-level chain of 07
# convolves twice a day (roost step, then the excursion out from that roost).
#   "roost" : suitability chooses the ROOST, the day's excursion is free (default -
#             roost choice is the habitat decision; the forager goes where it goes)
#   "reach" : the roost moves freely, suitability weights where the bird spends the day
#   "both"  : suitability on both steps - weights the same static map n+1 times over
#             n days; kept only as a sensitivity, not for results
# Either way the surface is masked to the cells where the HSM is defined, so mass
# that lands on sea or off the map is still dropped and reported.
#
# HOW it weights matters more than WHERE (changed 2026-12-20, external review).
# 07 normalises the weight within each origin's own kernel reach - the bird picks
# tonight's roost among the cells it could actually get to - so every origin keeps
# its own mass. The earlier global renormalisation made the chain a selection
# process that moved mass across the map toward good habitat and compounded with
# every day: on the run it replaced, the roost surface regressed on log(suitability)
# at slope +1.40 by day 5 and +1.93 by day 8 - measured in December 2026 on runs
# that were still 8+ days long under the simulated epidemiology; with the
# estimated parameters no species is propagated past day 5, so the numbers are
# evidence from a run that cannot be reproduced, not a current measurement.
# (An older version of this comment
# cited slope 1.28 at day 5 as the reason to reject "both"; measured on its own
# output the chosen setting was compounding harder than the option it rejected.)
# See the block comment above one_day() in 07_species_days.R.
# WHICH step suitability weights, and the reachable-set normalisation, are
# assistant choices (open question 7.3); THAT suitability is the daily weight is
# answered (3.3, 6.3).
suit_step <- "roost"

# Species are limited to those with a kernel fitted from real tracking data.
# There are no surrogate kernels from related species, body mass or guild means:
# a species without tracking data drops out of the community. Stated as a
# limitation of the deliverable (open question 2.6).

# number of days to simulate (07, 09) when use_epi is FALSE, and the fallback
# for a species missing from the epidemiology table when epi_missing = "one"
n_days       <- 5L
# cells below this probability are dropped after each day, to keep the grid finite
# (the cumulative effect over a 5-day chain has never been measured: question 7.9)
min_p        <- 1e-12

# (hsm_dir, hsm_set and hsm_month are set at the top of this section, because the
#  default species list is built from the suitability maps of that month)

# mean Earth radius (km), for planar cell sizes on the lon/lat grid
R_earth_km   <- 6371.0088

#-------------------------------------------------------------------------------
# Urban areas and urban arrival (02, 10)

# Where the urban layers must cover: the WHOLE dispersal surface, not just the
# outbreak wetland (the black stork reaches most of Iberia in 5 days).
# c(xmin, xmax, ymin, ymax); default = the full HSM study extent.
urban_extent <- c(-10, 31.5, 35, 71)

# what counts as urban:
#   "ghsl" : GHS-SMOD degree of urbanisation (EU/UN DEGURBA standard, from 02)
#            urban = class 30 (urban centre), suburban = 21-23 (urban cluster),
#            rural = 13 (rural cluster) and 12 (low density rural). Class 11
#            (very low density rural) and 10 (water) are left out, so "rural"
#            means settled countryside, not every cell outside a town.
#   "esri" : stand-in from the Esri built-up shares we already have (no download):
#            connected cells with built share >= urban_built_pct, kept as urban if
#            the patch holds >= urban_min_km2 of built area, as suburban if it
#            holds >= suburb_min_km2, and as rural below that (any built patch
#            that is too small to be a town). Kept for comparison with "ghsl",
#            which needs no stand-in rule.
# DECIDED 2026-12-20: "ghsl". 02 has run, so the DEGURBA classes are on disk and
# the stand-in is no longer needed for the results.
urban_source    <- "ghsl"
ghsl_epoch      <- 2020L
urban_smod      <- c(30)             # SMOD classes counted as urban
suburb_smod     <- c(21, 22, 23)     # SMOD classes counted as suburban
rural_smod      <- c(12, 13)         # SMOD classes counted as rural (settled
                                     # countryside; 11 very low density rural
                                     # and 10 water are not counted)
urban_built_pct <- 20                # Esri stand-in: cell is built-up from here
urban_min_km2   <- 20                # built area of a patch to count as a city
suburb_min_km2  <- 5                 # built area of a patch to count as a town

# levels of probability reported as "reached" (there is no single arrival date:
# the model gives a probability, so the level has to be named in every figure)
# The three levels, and the fact that SMOD 11 and 10 fall into none of the three
# class sets above (so the shares do not sum to 1), are ours: open question 7.8.
urban_levels <- c(0.001, 0.01, 0.05)

#-------------------------------------------------------------------------------
# Paths

# Inputs that come from the HSM pipeline but are kept inside spillover/ so that
# the Globus copy of spillover/ is self-contained (user, 2026-12-21):
eu_file     <- file.path("spillover", "data", "europe", "Europe.gpkg")     # land polygons

# The Esri annual class shares (HSM 05a output) are the ONE exception: they stay
# in the HSM folder and are NOT part of the spillover data set. Nothing in a
# default run reads them - only the comparison paths do: wet_source = "esri"
# (03), urban_source = "esri" (10), check_1 and the parked Copernicus script.
# 488 MB was being copied to Globus to give 02 a grid, which grid_template()
# now takes from a suitability map instead (user, 2026-12-21).
lc_dir      <- file.path("hsm", "data", "env", "landcover_annual_classes")
if (is.null(region_name))
  region_name <- if (is.null(region)) "EU" else if (is.numeric(region)) "extent" else paste(region, collapse = "_")
out_dir     <- file.path("spillover", "results", "layers", region_name)            # 03, check_1-3
plot_dir    <- file.path(out_dir, "plots")
clms_dir    <- file.path("spillover", "data", "clms", region_name)       # reserve/copernicus_download.R
wet_dir     <- file.path("spillover", "results", "wetness_shares", region_name)    # reserve/copernicus_wetness_1km.R
# The GHSL layers 02 downloads cover `urban_extent`, the whole European study
# window, so they are the SAME file for every site and belong in one shared
# folder. They used to live under the region name, which meant a second site
# could not find them and died in 10. run_site.sh does not run 02 at all: it is
# region-independent and runs once for every site. (2026-12-20.)
ghsl_dir    <- file.path("spillover", "results", "urban")                          # 02 (downloaded layers)
# The urban mask's file name, in ONE place, because 10 writes it and 12 reads it.
# The name has to carry the classification that built it (otherwise changing
# urban_smod silently reuses the old mask, since the geometry still matches), and
# the moment 10 added that to the name but 12 did not, fig 1 lost its town
# outlines without a word. Defined here so the two cannot drift apart again.
urban_src_tag <- function() {
  if (urban_source == "ghsl") sprintf("ghsl%d", ghsl_epoch) else sprintf("esri%d", yr)
}
urban_class_tag <- function()
  substr(hash_of(list(urban_source = urban_source, ghsl_epoch = ghsl_epoch,
                      urban_smod = urban_smod, suburb_smod = suburb_smod,
                      rural_smod = rural_smod, urban_built_pct = urban_built_pct,
                      urban_min_km2 = urban_min_km2, suburb_min_km2 = suburb_min_km2)), 2, 7)
urban_mask_file <- function(dir = urban_dir)
  file.path(dir, sprintf("urban_mask_%s_%s.tif", urban_src_tag(), urban_class_tag()))
# the urban mask, by contrast, is cut to the run's own grid, so it stays per site
urban_dir   <- file.path("spillover", "results", "urban", region_name)             # 10 (derived mask)

#-------------------------------------------------------------------------------
# Run identity (04-13)
#
# The problem this solves: a file name carrying only fit_id, suitability set and
# month says nothing about tail_rule, tail_quant, kernel_pick, suit_step,
# use_roost_fidelity, stay_km, L_km or min_p, all of which change the result. A
# rerun would overwrite the previous one, and since 09 and 10 only test that the
# per-species day rasters exist, a partial rerun could assemble a community
# surface out of two different models without a word.
#
# Every run writes into a folder named after a hash of the settings that
# change the result, next to a CSV listing them in full. Same settings -> same
# folder (a rerun is a true rerun); any difference -> a new folder, and nothing
# can be mixed. Two hashes, because the two outputs have different dependencies:
#   step_hash : what 04 reads (per species, region-independent)
#   run_hash  : everything the surfaces depend on, step_hash included
#
# `species` is deliberately NOT hashed: the per-species files are separate, so a
# longer or shorter species list reuses what is already computed. What it does
# change is the COMMUNITY sum of 09, so the species count and a hash of the list
# are written into the run settings and into 09's statistics instead.
# The leading "r" is not decoration: a bare hex hash like "008430" is read back
# from a CSV as the number 8430, so the run recorded in a statistics table would
# no longer match its own folder name.
hash_of <- function(x) paste0("r", substr(digest::digest(object = x, algo = "xxhash32"), 1, 6))

# The LAND-COVER year. The steps that take it as their first plain argument set it
# before sourcing this file; defining it here as well means every step hashes the
# same value, and a step that never parses an argument (01, 02, 04) agrees with the
# ones that do. Only a bare four-digit argument counts, so `Rscript 07 ... redraw`
# cannot turn it into NA.
if (!exists("yr") || length(yr) != 1 || is.na(yr)) {
  .plain <- grep(pattern = "^--", x = commandArgs(trailingOnly = TRUE),
                 value = TRUE, invert = TRUE)
  .plain <- .plain[grepl(pattern = "^[0-9]{4}$", x = .plain)]
  yr     <- if (length(.plain)) as.integer(.plain[1]) else 2020L
  rm(.plain)
}

# `n_days_max` belongs here, not only in run_settings: 04 writes the observed
# roost displacement for lags 1..n_days_max, and 07 chains up to n_days_max days,
# so a change of it changes 04's own output. Without it a step_stats folder built
# for 5 lags would be reused by a run that needs 10 and nothing would notice.
# WHAT the kernels are, not WHERE they are: a digest of the species the delivery
# contains. The path used to be hashed instead, so moving or renaming the folder
# orphaned every run built from it, while a genuinely different delivery at the
# same path changed nothing. (2026-12-21.)
kernel_set    <- if (dir.exists(file.path(kernel_dir, "Studies")))
  hash_of(sort(list.dirs(file.path(kernel_dir, "Studies"), full.names = FALSE,
                         recursive = FALSE))) else "none"
step_settings <- list(kernel_set = kernel_set, fit_key = fit_key, sl_var = sl_var,
                      nsd_filter = nsd_filter, n_days = n_days,
                      n_days_max = n_days_max, stay_km = stay_km,
                      tail_quant = tail_quant)
step_hash     <- hash_of(step_settings)

# Everything that changes a number in the run has to be in here, or two runs that
# differ share a folder and overwrite each other's rasters. Added 2026-12-20 after
# the external review found four such settings outside the hash: use_epi (decides
# how many days each species runs and whether any day is weighted 0), the epi
# table's own contents, yr (the land-cover year, which picks the wet and built
# layers whenever the Esri sources are in use), and the GHSL/Esri urban
# classification (10 caches its urban mask under a name that did not mention it,
# so changing the SMOD class sets silently reused the old mask).
run_settings  <- c(step_settings,
                   list(region = region, region_name = region_name,
                        site_pattern = site_pattern, site_id = site_id,
                        outbreak_date = format(outbreak_date),
                        yr = yr,
                        start_weight = start_weight,
                        wet_source = wet_source, wet_min_share_pct = wet_min_share_pct,
                        wet_esri_classes = wet_esri_classes,
                        wet_esri_rule = wet_esri_rule, wet_esri_years = wet_esri_years,
                        wet_min_years = wet_min_years, wet_proba_layers = wet_proba_layers,
                        wet_copernicus_layer = wet_copernicus_layer,
                        wet_land_only = wet_land_only,
                        ramsar_min_cover_pct = ramsar_min_cover_pct,
                        kernel_pick = kernel_pick, L_km = L_km,
                        kernel_quant = kernel_quant, tail_rule = tail_rule,
                        use_roost_fidelity = use_roost_fidelity,
                        suit_step = suit_step, min_p = min_p,
                        use_epi = use_epi, epi_table = epi_digest,
                        epi_missing = epi_missing,
                        urban_source = urban_source, ghsl_epoch = ghsl_epoch,
                        urban_smod = urban_smod, suburb_smod = suburb_smod,
                        rural_smod = rural_smod, urban_built_pct = urban_built_pct,
                        urban_min_km2 = urban_min_km2, suburb_min_km2 = suburb_min_km2,
                        hsm_set = hsm_set, hsm_month = hsm_month,
                        step_hash = step_hash))
run_hash      <- hash_of(run_settings)

# 04's tables are a CACHE, not a run: they are a deterministic function of the
# kernel delivery and the step settings, so the same step_hash always holds the
# same numbers and rewriting them changes nothing. check_9's case list lives
# here for the same reason. Everything that is a RESULT goes into a run folder
# or a check folder below.
step_dir    <- file.path("spillover", "results", "kernels", "step_stats", step_hash)  # 04

#-------------------------------------------------------------------------------
# ONE RUN = ONE FOLDER  (05-13), and checks are not runs (check_*)
#
# THE PROBLEM THIS SOLVES (user, 2026-12-23: "the way the results are saved is a
# mess ... now I have in one folder results of multiple runs and I can only
# assume that they come from a different run because of the timestamp").
# Until today the folder was named after `run_hash` alone, i.e. after the
# SETTINGS. Same settings meant the same folder, so a two-species test, a
# partial rerun, a redraw and the full 99-species run all wrote into one place
# and silently replaced each other's statistics tables and figures - and since
# `species` is deliberately not hashed, a test run could not even be told from a
# production one. `rc3b151` is the evidence: day-1 surfaces from 00:36, days/
# from 04:01, community from 10:32, figures from the day before.
#
# Now: a run folder is named after the MOMENT THE RUN STARTED and carries the
# settings hash in its name,
#
#   spillover/results/kernels/{site}/runs/{YYYY-MM-DD_HHMM}_{run_hash}[_subNsp][_label]/
#
# so the folders sort chronologically, two folders with the same hash are the
# same model, and a test run with --species= says so in its own name. What is
# inside is unchanged: days/, community/, urban/, figures/, run_settings.csv.
#
# WHICH FOLDER A SCRIPT USES. Each script declares a role before sourcing this
# file (`run_role <- "..."`), because only the script knows whether it starts a
# run or joins one:
#   "new"    07, and 05 when nothing else has started a run: CREATE a folder.
#   "attach" 06, 09-13: join the NEWEST run whose settings hash matches this
#            script's own, and say which one at the top of the output. A run
#            built with other settings is never joined - that is what the hash
#            was for, and it still holds.
#   "attach_or_new" 08: join one if there is one, otherwise start one - 08 reads
#            nothing that 07 writes, so it may be the first step of a run.
#   "check"  the check scripts: no run folder at all, see check_dir() below.
#   "none"   01-04, 14: run_dir and its subfolders are NOT DEFINED, so a script
#            that has no business writing into a run cannot do it by accident.
# Overrides, in this order, for every role but "none":
#   --run=ID          use exactly this folder (an id under runs/, or one of the
#                     old hash folders - so earlier results stay reachable)
#   E4W_RUN_ID        set by run_site.sh, so one driver call is one folder even
#                     though it starts ten R processes
#   --new-run         force a fresh folder even where the role would attach
#   --label=WORD      append a word of your own to a new folder's name
# Every script that writes into a run appends one line to run_log.csv there
# (when, which script, which arguments, how many species), so the folder says
# what made it instead of leaving you to read file timestamps.
if (!exists("run_role")) run_role <- "none"
if (!run_role %in% c("new", "attach", "attach_or_new", "check", "none"))
  stop("run_role must be new, attach, attach_or_new, check or none, not '", run_role, "'")

runs_root   <- file.path("spillover", "results", "kernels", region_name, "runs")
# where the folders of before 2026-12-23 are: directly under the site, named by
# the hash alone. Only read, never written to.
legacy_root <- file.path("spillover", "results", "kernels", region_name)
run_stamp   <- format(Sys.time(), "%Y-%m-%d_%H%M")

.arg_value <- function(flag, default = NULL) {
  a <- grep(sprintf("^%s=", flag), commandArgs(trailingOnly = TRUE), value = TRUE)
  if (length(a)) sub(sprintf("^%s=", flag), "", a[1]) else default
}
.arg_flag <- function(flag) flag %in% commandArgs(trailingOnly = TRUE)

# the settings hash recorded inside a folder ("" when it has no run_settings.csv)
run_dir_hash <- function(d) {
  f <- file.path(d, "run_settings.csv")
  if (!file.exists(f)) return("")
  tab <- try(utils::read.csv(f, colClasses = "character"), silent = TRUE)
  if (inherits(tab, "try-error") || !"setting" %in% names(tab)) return("")
  v <- tab$value[tab$setting == "hash"]
  if (length(v)) v[1] else ""
}

# one row per run folder on disk, newest first: the id, where it is, its settings
# hash, whether it was a --species= test, and what it contains. `list_runs()` is
# also what the index file and the "which runs do I have?" message are built from.
list_runs <- function(include_legacy = TRUE) {
  dirs <- if (dir.exists(runs_root))
    list.dirs(runs_root, full.names = TRUE, recursive = FALSE) else character(0)
  if (include_legacy && dir.exists(legacy_root)) {
    old <- list.dirs(legacy_root, full.names = TRUE, recursive = FALSE)
    dirs <- c(dirs, old[basename(old) != "runs" &
                        file.exists(file.path(old, "run_settings.csv"))])
  }
  if (!length(dirs)) return(data.frame())
  one <- function(d) {
    f <- file.path(d, "run_settings.csv")
    tab <- try(utils::read.csv(f, colClasses = "character"), silent = TRUE)
    get <- function(k) if (inherits(tab, "try-error") || !k %in% tab$setting) NA_character_
                       else tab$value[tab$setting == k][1]
    n_day <- length(list.files(file.path(d, "days"), pattern = "^conv_.*\\.tif$"))
    n_com <- length(list.files(file.path(d, "community"), pattern = "^community_.*\\.tif$"))
    data.frame(run_id = basename(d), path = d,
               hash = run_dir_hash(d), legacy = dirname(d) != runs_root,
               modified = format(file.info(d)$mtime, "%Y-%m-%d %H:%M"),
               site = get("region_name"), outbreak_date = get("outbreak_date"),
               n_species = get("n_species"), species_subset = get("species_subset"),
               day_rasters = n_day, community_rasters = n_com,
               stringsAsFactors = FALSE)
  }
  out <- do.call(rbind, lapply(dirs, one))
  out[order(out$modified, decreasing = TRUE), , drop = FALSE]
}

# the index file next to the runs, refreshed whenever a run is created or joined,
# so "which runs do I have, and which settings were they?" is one file and not a
# tour of the folders
write_runs_index <- function() {
  r <- list_runs()
  if (!nrow(r)) return(invisible(NULL))
  dir.create(legacy_root, recursive = TRUE, showWarnings = FALSE)
  utils::write.csv(r, file.path(legacy_root, "runs_index.csv"), row.names = FALSE)
  invisible(r)
}

.run_name <- function() {
  sub_tag <- if (length(grep("^--species=", commandArgs(trailingOnly = TRUE)))) {
    n <- length(strsplit(.arg_value("--species", ""), ",")[[1]])
    sprintf("_sub%dsp", n)
  } else ""
  lab <- .arg_value("--label", "")
  lab <- if (nzchar(lab)) paste0("_", gsub("[^A-Za-z0-9-]+", "-", lab)) else ""
  paste0(run_stamp, "_", run_hash, sub_tag, lab)
}

# `needs` names subfolders the run must actually contain, so 09 does not attach
# to a run that holds no day surfaces just because it is the newest one.
resolve_run <- function(role, needs = character(0)) {
  # --run= is an INSTRUCTION (a typo must fail loudly); E4W_RUN_ID is the
  # driver's PROPOSAL for the run it is doing - if that folder does not exist
  # yet and this step only joins runs, it falls through to the newest matching
  # one instead of failing (run_site.sh --from 11 did exactly that).
  asked <- .arg_value("--run", "")
  given <- if (nzchar(asked)) asked else Sys.getenv("E4W_RUN_ID", "")
  from_env <- !nzchar(asked) && nzchar(given)
  if (nzchar(given) && !.arg_flag("--new-run")) {
    d <- if (dir.exists(file.path(runs_root, given))) file.path(runs_root, given) else
         if (dir.exists(file.path(legacy_root, given))) file.path(legacy_root, given) else
         if (dir.exists(given)) given else file.path(runs_root, given)
    if (!dir.exists(d)) {
      if (from_env && role == "attach") {
        message("the run named by E4W_RUN_ID does not exist yet (", given,
                ") - joining the newest run with these settings instead")
        given <- ""
      } else if (role != "new" && role != "attach_or_new")
        stop("--run names a run that does not exist: ", given,
             "\n  known runs: ", paste(utils::head(list_runs()$run_id, 10), collapse = ", "))
      else dir.create(d, recursive = TRUE, showWarnings = FALSE)
    }
    if (nzchar(given)) return(d)
  }
  if (role == "new" || .arg_flag("--new-run")) {
    d <- file.path(runs_root, .run_name())
    dir.create(d, recursive = TRUE, showWarnings = FALSE)
    return(d)
  }
  # attach: the newest run with THIS script's settings that holds what is needed
  r <- list_runs()
  ok <- if (!nrow(r)) r else r[r$hash == run_hash, , drop = FALSE]
  if (nrow(ok) && length(needs))
    ok <- ok[vapply(ok$path, function(d)
               all(vapply(needs, function(n)
                     length(list.files(file.path(d, n))) > 0, TRUE)), TRUE), , drop = FALSE]
  if (!nrow(ok) && role == "attach_or_new") {
    # 08 is the case: it needs no output of 07, so it may legitimately be the
    # first step of a run instead of refusing to work
    d <- file.path(runs_root, .run_name())
    dir.create(d, recursive = TRUE, showWarnings = FALSE)
    return(d)
  }
  if (!nrow(ok))
    stop("no run folder to join: no run under ", runs_root, " has the settings of this script",
         if (length(needs)) paste0(" and a non-empty ", paste(needs, collapse = "/ ")) else "",
         " (hash ", run_hash, ").\n  Run 07 first, or name one with --run=ID.",
         if (nrow(list_runs())) paste0("\n  runs on disk: ",
             paste(utils::head(list_runs()$run_id, 10), collapse = ", ")) else "")
  ok$path[1]
}

if (run_role != "none") {
  run_needs <- if (exists("run_needs")) run_needs else character(0)
  run_dir   <- if (run_role == "check") NA_character_ else resolve_run(run_role, run_needs)
  if (run_role != "check") {
    run_id   <- basename(run_dir)
    kern_dir <- run_dir                                                       # 05, 06
    days_dir <- file.path(run_dir, "days")                                    # 07
    com_dir  <- file.path(run_dir, "community")                               # 08, 09, 13
    arr_dir  <- file.path(run_dir, "urban")                                   # 10
    fig_dir  <- file.path(run_dir, "figures")                                 # 12
  }
}

# One line per script that writes into a run: what made this folder, when, and
# with which arguments. Called by 05-13 right after the settings are sourced.
log_run_step <- function(script, dir = run_dir, note = "") {
  if (is.null(dir) || is.na(dir)) return(invisible(NULL))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  f <- file.path(dir, "run_log.csv")
  row <- data.frame(time = format(Sys.time(), "%Y-%m-%d %H:%M:%S"), script = script,
                    args = paste(commandArgs(trailingOnly = TRUE), collapse = " "),
                    run_hash = run_hash, weighting = community_weights,
                    n_species = if (exists("species")) length(species) else NA_integer_,
                    note = note, stringsAsFactors = FALSE)
  utils::write.csv(if (file.exists(f))
                     rbind(utils::read.csv(f, colClasses = "character"), row) else row,
                   f, row.names = FALSE)
  message("run folder: ", dir, "  (", if (file.exists(f)) nrow(utils::read.csv(f)) else 1,
          " step(s) logged in run_log.csv)")
  write_runs_index()
  invisible(f)
}

#-------------------------------------------------------------------------------
# Where a CHECK writes (check_*)
#
# A check is not a run: it explores one question, often with arguments of its own
# (a coordinate, a species, a sweep), and two invocations must not overwrite each
# other. Each invocation gets its own folder, named after the moment it ran plus
# whatever it varies, under
#   spillover/results/checks/{site}/{check}/{YYYY-MM-DD_HHMM}[_{what}]/
# `what` is the check's own tag (a coordinate for check_10, a species, ...).
# Checks that belong to the kernel set rather than to a site pass site = "kernels".
check_dir <- function(check, what = "", site = region_name, create = TRUE) {
  name <- paste0(run_stamp, if (nzchar(what)) paste0("_", what) else "")
  d <- file.path("spillover", "results", "checks", site, check, name)
  if (create) dir.create(d, recursive = TRUE, showWarnings = FALSE)
  d
}

# The newest folder of an earlier invocation of `check`, for a check that reads
# what another one wrote (check_11 --compare reads check_10's table). NA when
# there is none.
# `must_have` names a file the folder has to contain: the newest folder can be a
# run that is still going (another session, or a crashed one), and its table is
# not written until the end - so "newest" alone would point at a folder without
# the answer in it. With it, the newest FINISHED invocation is returned.
last_check_dir <- function(check, what = "", site = region_name, must_have = NULL) {
  root <- file.path("spillover", "results", "checks", site, check)
  if (!dir.exists(root)) return(NA_character_)
  d <- list.dirs(root, full.names = TRUE, recursive = FALSE)
  # endsWith and not grepl: a point tag like "p-63033_+369445" contains "+",
  # which as a regular expression matches nothing of the sort
  if (nzchar(what)) d <- d[endsWith(d, paste0("_", what))]
  if (length(d) && !is.null(must_have))
    d <- d[file.exists(file.path(d, must_have))]
  if (!length(d)) return(NA_character_)
  d[order(file.info(d)$mtime, decreasing = TRUE)][1]
}

# Write the settings behind a hash, so a run can always be read back. Called by
# every script that writes into one.
#
# It used to write only when the file was absent. 07 therefore wrote it first with
# the species list it STARTED from, and 09's and 10's calls were silent no-ops - so
# the Donana folder claimed n_species = 99 for a run that modelled 2, while 09's own
# stats table next to it carried the right number. The last writer now wins, because
# the later steps know more: they have seen which species actually produced a
# surface. (Fixed 2026-12-20, external review.)
# `keep` names settings that only ONE step knows and that the later writers must
# not drop. species_subset is written by 07 (it is the only step that parses
# --species=), so 09's and 10's calls were erasing it and a four-species test run
# ended up recorded as an ordinary run of four species. (Found 2026-12-21 while
# testing the abundance weighting.)
# Where the inputs were read from. Recorded in run_settings.csv but NOT hashed:
# the same data under another path is the same run.
path_settings <- function()
  list(path_kernels = kernel_dir, path_hsm_maps = hsm_dir,
       path_grid_template = grid_template_file, path_landcover = lc_dir,
       path_europe = eu_file, path_abundance = abundance_dir)

write_run_settings <- function(dir, settings, hash, extra = NULL,
                               keep = "species_subset") {
  dir.create(path = dir, recursive = TRUE, showWarnings = FALSE)
  f <- file.path(dir, "run_settings.csv")
  one <- function(v) if (is.null(v)) "NULL" else paste(format(v), collapse = " | ")
  if (length(keep) && file.exists(f)) {
    old <- utils::read.csv(f, colClasses = "character")
    old <- old[old$setting %in% setdiff(keep, names(extra)), , drop = FALSE]
    for (i in seq_len(nrow(old))) extra[[old$setting[i]]] <- old$value[i]
  }
  pth <- path_settings()
  tab <- data.frame(setting = c("hash", names(settings), names(extra), names(pth)),
                    value   = c(hash, vapply(settings, one, ""),
                                vapply(extra, one, ""), vapply(pth, one, "")),
                    row.names = NULL)
  utils::write.csv(x = tab, file = f, row.names = FALSE)
  invisible(tab)
}

#-------------------------------------------------------------------------------
# Helpers

# How the wet layer of 03 is named, i.e. which source and which years it is:
#   esri2020 | esrimean2017_2023 | esri5of7_2017_2023 | copernicus2018 | proba2019
# Everything that reads a wet layer builds its file name from this, so the three
# cannot be confused with each other.
wet_tag <- function(yr = NULL) {
  if (wet_source == "copernicus") return("copernicus2018")
  if (wet_source == "proba")      return("proba2019")
  y1 <- min(wet_esri_years); y2 <- max(wet_esri_years)
  switch(wet_esri_rule,
         single      = sprintf("esri%d", if (is.null(yr)) max(wet_esri_years) else yr),
         mean        = sprintf("esrimean%d_%d", y1, y2),
         persistence = sprintf("esri%dof%d_%d_%d", wet_min_years, length(wet_esri_years), y1, y2),
         stop("unknown wet_esri_rule '", wet_esri_rule, "'"))
}

# The wet layer in words, for figure captions - so a caption cannot claim a
# source the run did not use.
wet_source_label <- function(yr = NULL) {
  switch(wet_source,
         proba      = "PROBA/CGLS 2019, seasonal + permanent water",
         copernicus = "Copernicus HRL Water & Wetness 2018",
         esri       = switch(wet_esri_rule,
                single      = sprintf("Esri %d", if (is.null(yr)) max(wet_esri_years) else yr),
                mean        = sprintf("Esri, mean %d-%d", min(wet_esri_years), max(wet_esri_years)),
                persistence = sprintf("Esri, wet in %d of %d years %d-%d", wet_min_years,
                                      length(wet_esri_years), min(wet_esri_years), max(wet_esri_years))),
         wet_source)
}

# The ~1 km grid everything is built on, cut to the region: an EMPTY raster with
# the geometry of the habitat suitability maps (1/120 deg, EPSG:4326). 03 takes
# its template from here, so the starting cells line up with the suitability maps
# that weight them, without depending on a land-cover layer being built first.
# The ~1 km grid as GEOMETRY ONLY, for a script that needs the grid and nothing
# else (02). Taken from a suitability map and then cached in `grid_template_file`,
# a single-value INT1U raster of a few hundred kB, so the grid can be had without
# the 34 GB of maps. Delete the file to rebuild it.
grid_template_file <- file.path("spillover", "data", "grid_template_1km.tif")
grid_template <- function(ext = NULL, file = grid_template_file) {
  if (!file.exists(file)) {
    g <- hsm_grid(reg = NULL)
    terra::writeRaster(x = terra::init(g, 1), filename = file, datatype = "INT1U",
                       overwrite = TRUE,
                       gdal = c("COMPRESS=DEFLATE", "PREDICTOR=2", "TILED=YES"))
    message("grid template written from the suitability maps: ", file)
  }
  r <- terra::rast(x = file)
  if (!is.null(ext)) r <- terra::crop(x = r, y = terra::ext(ext))
  terra::rast(r)                                  # geometry only, no values
}

hsm_grid <- function(month = hsm_month, set = hsm_set, dir = hsm_dir, reg = region) {
  f <- list.files(path = file.path(dir, set), full.names = TRUE,
                  pattern = sprintf("_%02d\\.tif$", month))[1]
  if (is.na(f))
    stop("no suitability map for month ", month, " in ", file.path(dir, set))
  r <- terra::rast(x = f)
  if (!is.null(reg)) {
    v <- get_region()
    if (!terra::same.crs(x = v, y = r)) v <- terra::project(x = v, y = terra::crs(r))
    r <- terra::crop(x = r, y = v, snap = "out")
  }
  terra::rast(r)                                  # geometry only, no values
}

# region as SpatVector (extent rectangle or country polygons), or NULL for the whole extent
get_region <- function() {
  if (is.null(region)) return(NULL)
  if (is.numeric(region)) {
    if (length(region) != 4 || region[1] >= region[2] || region[3] >= region[4])
      stop("numeric region must be c(xmin, xmax, ymin, ymax)")
    return(terra::vect(x = terra::ext(region), crs = "EPSG:4326"))
  }
  v   <- terra::vect(x = eu_file)
  bad <- setdiff(region, v$ADM0_A3)
  if (length(bad) > 0)
    stop("region code(s) not in ", eu_file, " (column ADM0_A3): ", paste(bad, collapse = ", "))
  v[v$ADM0_A3 %in% region, ]
}

# crop and mask a raster to the region (no change if region is NULL)
clip_to_region <- function(r, reg) {
  if (is.null(reg)) return(r)
  if (!terra::same.crs(x = reg, y = r)) reg <- terra::project(x = reg, y = terra::crs(r))
  terra::mask(x = terra::crop(x = r, y = reg, snap = "out"), mask = reg)
}

# map layers in out_dir for one year, written by
#   03     : ramsar_cover{c}.tif and ramsar_wet{w}_{tag}.tif
#   check_1: built_{year}_share{s}_minarea{a}.tif
# Used by check_2 (maps) and check_3 (patch counts) only.
# data.frame: file, layer, kind, threshold, label (plot title), legend (legend title)
list_layers <- function(yr) {
  pat <- sprintf("^(built_%d_share[0-9.]+_minarea[0-9.]+|ramsar_cover[0-9.]+|ramsar_wet[0-9.]+_%s)\\.tif$",
                 yr, wet_tag(yr))
  files <- list.files(path = out_dir, pattern = pat, full.names = TRUE)
  if (length(files) == 0)
    stop("No layers found for ", yr, " in ", out_dir,
         " — run 03 (and check_1_built_patches.R for the built layers) first.")
  b    <- sub(pattern = "\\.tif$", replacement = "", x = basename(files))
  num  <- function(re) suppressWarnings(as.numeric(sub(pattern = re, replacement = "\\1", x = b)))
  kind <- ifelse(grepl("^built_", b), "built", ifelse(grepl("^ramsar_cover", b), "ramsar", "wet"))
  thr  <- ifelse(kind == "built", num(".*_share([0-9.]+)_.*"),
                 ifelse(kind == "ramsar", num("^ramsar_cover([0-9.]+)$"), num("^ramsar_wet([0-9.]+)_.*")))
  area <- num(".*_minarea([0-9.]+)$")
  src  <- sub(pattern = "^ramsar_wet[0-9.]+_", replacement = "", x = b)
  label <- ifelse(kind == "built",
                  sprintf("built %d: patches with >= %g km² built (cells >= %g %%)", yr, area, thr),
                  ifelse(kind == "ramsar",
                         sprintf("Ramsar sites: cells >= %g %% inside a site", thr),
                         sprintf("wet parts of Ramsar sites: cells >= %g %% wet (%s)", thr, src)))
  legend <- c(built = "built share (%)", ramsar = "Ramsar cover (%)", wet = "wet share (%)")[kind]
  data.frame(file = files, layer = b, kind = kind, threshold = thr, label = label,
             legend = unname(legend))
}
