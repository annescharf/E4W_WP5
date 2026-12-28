### E4Warning
### Spillover
### 09 - When does the WHOLE COMMUNITY carry the virus into a built-up area?
### Authors: Anne K Scharf
###
### Summary:
###   The same question as 08, asked of the community surfaces of
###   07_community_spread.R instead of one species' surfaces: how much of the
###   dispersing community sits in urban, suburban and rural cells on each day,
###   which towns it is, and how many people live there. Rebuilt from
###   archive/scripts/10_urban_arrival.R, which did both jobs in one script
###   against the first build's files.
###
###   MEASURED ON THE SURFACE THE MAPS DRAW: {variant}_prob_day{d}.tif, the
###   arrival probability (question 7.21, 2026-12-28). A figure that colours
###   one quantity and prints percentages of another is a trap, and this
###   script used to be one. The headline columns - share_*, mass_*,
###   exposure_people - and the patch bars all come from the prob surface, and
###   `measured_on` says so in every row.
###
###   THE ABSOLUTE SURFACES ARE STILL MEASURED, into the parallel `_abs`
###   columns ({variant}_abs_day{d}.tif), because a MASS in expected infectious
###   birds is only meaningful there, and because a day on which nobody is
###   infectious has an absolute surface (all zeros) and no normalised one at
###   all. `unit` is the unit of the headline columns, `unit_abs` of the `_abs`
###   family. An older results folder with no prob surface falls back to the
###   absolute measurement and says so in `measured_on`.
###
###   (This header described the opposite until 2026-12-28; the code had
###   already moved and an external review caught the two disagreeing.)
###
###   ONE VARIANT ONLY: kernel + habitat + viraemia + abundance, 07's fullest
###   chain (decision 2026-12-27, Anne Scharf). The other four of 07 are not
###   measured and not drawn. Here that DOES cost something, unlike in 08: the
###   weight is per species, so each variant is a different mixture of the same
###   birds and their shares genuinely differ - the species that reach a town are
###   not the species that are most infectious. Comparing variant 1 with variant
###   5 would show that, and no longer happens unless `--variant=` is used to
###   measure another one and the two output tables are read side by side.
###
###   UNIT, from 07: expected infectious birds, weighted by the eBird abundance
###   index at the pixel. mass_urban is "how much of THAT is in an urban cell",
###   share_urban the fraction of the day's surface that is.
###
###   THERE IS NO ARRIVAL DATE, and the share is NOT monotone: a species leaves
###   the sum when its viraemic window closes, so the community share can fall
###   back under a level it had crossed. The first-day table therefore carries
###   the last day above the level and a `sustained` flag beside the first.
###
###   TWO THINGS THE NUMBERS DO NOT SAY (as in 08): the habitat weighting
###   suppresses urban arrival by construction, because these are wetland birds;
###   and a bird in a city is not an outbreak - that needs a competent mosquito
###   and a susceptible host (question 5.2; 5.1 was answered and is in
###   the archive).
###
###   Input : spillover/results/community/{site}__{pixel}/run_settings.csv   (07,
###             one per site: which sites exist, and what they were run with)
###           spillover/results/community/community_stats.csv   (07, optional:
###             only for "how many species are infectious", a panel label)
###           spillover/results/community/{site}__{pixel}/
###             community_species_urban.csv  the per-species settlement shares,
###             drawn as the species row of the figure                    (07)
###             community_contribution.csv   species x distance band x day,
###             drawn as the stacked bars, one panel per day              (07)
###             {variant}_abs_day{d}.tif, {variant}_day{d}.tif  and
###             {variant}_prob_day{d}.tif - the last is what the maps draw (07)
###           spillover/results/community/{site}__{pixel}/community_species.csv (07)
###           spillover/results/urban/ghsl_smod_{epoch}.tif                 (01)
###           spillover/results/urban/ghsl_pop_{epoch}.tif                  (01, optional)
###           spillover/data/europe/Europe.gpkg                   (the map outline)
###   Output: into spillover/results/urban_arrival_community/  (its own folder
###           since 2026-12-28; 08 writes into results/urban_arrival_species/)
###             urban_arrival_community.csv    one row per site, variant, day
###             urban_first_day_community.csv  the levels, and whether they stay passed
###             urban_patches_community.csv    the towns holding the most, per day
###             {site}_community_urban.png
###
###   Options:
###     redraw                               the figures again from the tables
###                                          and the rasters on disk: nothing
###                                          measured, no table written
###                                          (2026-12-28). The town outlines
###                                          come from cache/*.gpkg, so a
###                                          redraw opens no GHSL layer
###     --sites=Donana                       only these sites
###     --variant=kernel_hsm_viremia_abund   the ONE variant measured and drawn
###                                          (default: that one, the fullest)
###     --no-figure                          the tables only
###
### HPC: No. It reads rasters that exist and sums them.
###
### Run from the project folder (E4W/), after 07 and after 01 has written the
### GHSL layers:
###   Rscript spillover/scripts/09_urban_arrival_community.R
###   Rscript spillover/scripts/09_urban_arrival_community.R --sites=Donana

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
  library(terra)
  library(tidyterra)
})

source(file.path("spillover", "scripts", "00_settings.R"))
source(file.path("spillover", "scripts", "00_kernel_functions.R"))
source(file.path("spillover", "scripts", "00_urban_functions.R"))

#-------------------------------------------------------------------------------
# Settings of this script

com_dir <- file.path("spillover", "results", "community")
# A FOLDER OF ITS OWN (Anne Scharf, 2026-12-28). 08 and 09 wrote into the same
# results/urban_arrival/, so a species figure and a community figure sat side
# by side under names that differ only by a suffix, and the two scripts' tables
# interleaved in one listing. They now have one folder each.
out_dir <- file.path("spillover", "results", "urban_arrival_community")
cache_dir <- file.path(out_dir, "cache")   # the cached town outlines, for redraw
# 07's per-species settlement table, drawn as the contribution curves
sp_urb_file <- file.path(com_dir, "community_species_urban.csv")
# 07's per-species, per-band, per-day contribution: the stacked bars
contrib_file <- file.path(com_dir, "community_contribution.csv")
eu_file <- file.path("spillover", "data", "europe", "Europe.gpkg")

# THE ONE VARIANT this script measures and draws: everything the model has
# (decision 2026-12-27). 07's other four surfaces are left on disk untouched;
# `vlab` keeps all five names so --variant= can still pick one of them.
head_variant <- "kernel_hsm_viremia_abund"
vlab <- c(kernel = "1 kernel", kernel_hsm = "2 + habitat",
          kernel_viremia = "3 + viraemia", kernel_hsm_viremia = "4 + both",
          kernel_hsm_viremia_abund = "5 + abundance")
# what a unit of each variant IS, for the tables and the bar chart
# WHAT THE HEADLINE COLUMNS ARE IN. Since 7.21 the un-suffixed columns are
# measured on the PROBABILITY surface, the one the maps draw, so they are not
# in `vunit` - that is the unit of the `_abs_` family beside them, and saying
# "expected infectious birds" over a probability measurement was the exact
# mix-up 7.21 closed in the other direction (corrected 2026-12-28, external
# review).
unit_prob <- "summed arrival probability over the cells (not a bird count)"
vunit <- c(kernel = "bird-equivalents", kernel_hsm = "bird-equivalents",
           kernel_viremia = "expected infectious bird-days",
           kernel_hsm_viremia = "expected infectious bird-days",
           kernel_hsm_viremia_abund = "expected infectious birds (abundance-weighted)")
n_patches <- 10L   # patches kept in the table
n_bars    <- 8L    # bars drawn in the figure

.args <- commandArgs(trailingOnly = TRUE)
.arg  <- function(name, default) {
  hit <- grep(sprintf("^--%s=", name), .args, value = TRUE)
  if (length(hit)) sub(sprintf("^--%s=", name), "", hit[length(hit)]) else default
}
# REDRAW: see 08 - the figures again from the tables and rasters on disk, with
# nothing measured and no table written (2026-12-28)
redraw       <- "redraw" %in% .args
only_sites   <- .arg("sites", NA_character_)
head_variant <- .arg("variant", head_variant)
make_fig     <- !"--no-figure" %in% .args
if (!is.na(only_sites)) only_sites <- trimws(strsplit(only_sites, ",")[[1]])
if (!head_variant %in% names(vlab))
  stop("--variant= must be one of: ", paste(names(vlab), collapse = ", "))

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
tag  <- function(x) gsub("[^A-Za-z0-9]+", "_", x)
# the same start tag 07 writes its folders with
stag <- function(lon, lat) sprintf("p%+06.0f_%+06.0f", lon * 10000, lat * 10000)

#-------------------------------------------------------------------------------
# What 07 produced

# THE SITES COME FROM THE FOLDERS, NOT FROM community_stats.csv. 07 rewrites
# that table on every run, so a run with --sites=Haringvliet leaves it holding
# Haringvliet alone while Donana's rasters sit on disk beside it, complete. Each
# site folder carries its OWN run_settings.csv, which 07 writes per site and
# never overwrites from elsewhere, so that is what a site is read from here; the
# statistics table is used only for `n_infectious`, which is a label on a panel,
# and a site missing from it is still measured.
run_files <- Sys.glob(file.path(com_dir, "*", "run_settings.csv"))
if (!length(run_files))
  stop("07_community_spread.R has not been run: no site folder under ", com_dir)
sites <- rbindlist(lapply(run_files, function(f)
  fread(f, colClasses = c(date = "character", week_from_05 = "character"))),
  fill = TRUE)
sites <- sites[, .(site, lon, lat, date, hsm_set, hsm_month, n_species,
                   n_dropped, max_tail_km)]
if (!is.na(only_sites[1])) {
  bad <- setdiff(only_sites, sites$site)
  if (length(bad)) stop("07 has no results for: ", paste(bad, collapse = ", "))
  sites <- sites[site %in% only_sites]
}
if (!nrow(sites)) stop("nothing to measure - --sites= left no site")
setorder(sites, site)

stats_file <- file.path(com_dir, "community_stats.csv")
st <- if (file.exists(stats_file))
  fread(stats_file, colClasses = c(date = "character", week_from_05 = "character")) else
  data.table(site = character(), variant = character(), day = integer(),
             n_infectious = integer())
# 07's per-species settlement table. Optional: a community folder written
# before 2026-12-28 has no such file, and the figure says so in that panel
# rather than failing (see species_curve()).
sp_urb <- if (file.exists(sp_urb_file)) fread(sp_urb_file) else NULL
ctrb   <- if (file.exists(contrib_file)) fread(contrib_file) else NULL
if (is.null(ctrb))
  message("  no community_contribution.csv - the per-day species bars are left ",
          "empty; run 07 again to write it")
if (is.null(sp_urb))
  message("  no community_species_urban.csv - the per-species curves are left ",
          "empty; run 07 again to write it")

cat("measuring the urban arrival of the community at ", nrow(sites), " site(s)\n", sep = "")

land <- if (file.exists(eu_file)) vect(eu_file) else NULL

site_dir <- function(cs) file.path(com_dir, sprintf("%s__%s", tag(cs$site),
                                                    stag(cs$lon, cs$lat)))
abs_file  <- function(cs, vr, d) file.path(site_dir(cs), sprintf("%s_abs_day%d.tif", vr, d))
norm_file <- function(cs, vr, d) file.path(site_dir(cs), sprintf("%s_day%d.tif", vr, d))
# the arrival-probability surface, 1 - prod_s (1 - q_s), written by 07 since
# 2026-12-28: what the MAP is drawn from
prob_file <- function(cs, vr, d) file.path(site_dir(cs), sprintf("%s_prob_day%d.tif", vr, d))

#-------------------------------------------------------------------------------
# One site

arr <- list(); patch <- list(); figs <- list()
for (k in seq_len(nrow(sites))) {
  cs <- sites[k]
  # which variants and which days this folder actually holds: the file names
  # are the record, so a site 07 ran with fewer days or an older variant list
  # is measured for what is there instead of being asked for files that are not
  have <- basename(Sys.glob(file.path(site_dir(cs), "*_abs_day*.tif")))
  if (!length(have)) {
    warning("no community surfaces on disk for ", cs$site, " - run 07 again")
    next
  }
  # the days of THIS variant, not of the folder: another variant may have been
  # written with more days by an older run
  mine <- grep(sprintf("^%s_abs_day\\d+\\.tif$", head_variant), have, value = TRUE)
  days <- sort(unique(as.integer(sub("^.*_abs_day(\\d+)\\.tif$", "\\1", mine))))
  vrs  <- intersect(head_variant, unique(sub("_abs_day\\d+\\.tif$", "", have)))
  if (!length(vrs)) {
    warning("07 wrote no ", head_variant, " surface for ", cs$site)
    next
  }
  files <- unlist(lapply(vrs, function(v) vapply(days, function(d) abs_file(cs, v, d), "")))
  # 07 already puts every surface of a site on ONE grid, so the window is simply
  # that grid; window_of() is still used, so a folder written before that change
  # (or a partial one) is handled rather than silently mis-measured
  win <- window_of(files)

  # the town outlines, cached per site and GHSL epoch so that `redraw` needs no
  # settlement context at all - see 08, which does the same
  outl_f <- file.path(cache_dir, sprintf("%s_outline_%s.gpkg", tag(cs$site), ghsl_epoch))
  ctx <- NULL; outline <- NULL
  if (redraw && file.exists(outl_f)) outline <- try(vect(outl_f), silent = TRUE)
  if (inherits(outline, "try-error")) outline <- NULL
  if (is.null(outline)) {
    if (redraw)
      message("  redraw: no cached outline for ", cs$site,
              " - building the settlement context once to make it")
    ctx <- urban_context(win = win, centre = c(cs$lon, cs$lat))
    cat(sprintf("\n=== %s: %d species, %d days, window %d x %d cells\n",
                cs$site, cs$n_species, length(days), nrow(ctx$mask), ncol(ctx$mask)))
    cat(sprintf("    urban %d cells (%.0f km²), suburban %d (%.0f km²), rural %d (%.0f km²)%s\n",
                sum(ctx$is_urban), sum(ctx$area_km2[ctx$is_urban]),
                sum(ctx$is_suburban), sum(ctx$area_km2[ctx$is_suburban]),
                sum(ctx$is_rural), sum(ctx$area_km2[ctx$is_rural]),
                if (is.null(ctx$pop)) "  (no population layer - exposure is NA)" else
                  sprintf(", %.1f million people in the window", sum(ctx$pop) / 1e6)))
    outline <- urban_outline(ctx = ctx)
    dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
    if (!is.null(outline) && length(outline))
      try(writeVector(outline, outl_f, overwrite = TRUE), silent = TRUE)
  } else {
    cat(sprintf("\n=== %s: %d species, %d days (redraw - nothing measured)\n",
                cs$site, cs$n_species, length(days)))
  }

  head_r <- vector("list", length(days))
  for (vr in vrs) for (d in days) {
    f <- abs_file(cs, vr, d)
    if (!file.exists(f)) next
    r_abs <- rast(f)
    if (redraw) {
      if (vr == head_variant) {
        fp <- prob_file(cs, vr, d); fn <- norm_file(cs, vr, d)
        head_r[[which(days == d)]] <-
          rast(if (file.exists(fp)) fp else if (file.exists(fn)) fn else f)
      }
      next
    }
    # WHICH SURFACE THE PERCENTAGES COME FROM (changed 2026-12-28, open
    # question 7.21, decided by Anne Scharf: the first of three options).
    # Until today the panel drew the arrival PROBABILITY and the percentage in
    # its own title was a share of the ABSOLUTE surface (expected infectious
    # birds). Both were labelled, but two quantities in one panel is a trap,
    # and nobody had chosen the combination. The shares are now measured on the
    # same surface the map colours; the absolute ones are kept beside them,
    # with an _abs suffix, because a share of an expected bird count is not an
    # unreasonable statistic - it is just not the one on the map.
    v     <- on_window(r = r_abs, ctx = ctx)
    fp0   <- prob_file(cs, vr, d)
    r_prb <- if (file.exists(fp0)) rast(fp0) else NULL
    v_prb <- if (is.null(r_prb)) NULL else on_window(r = r_prb, ctx = ctx)
    row_abs <- urban_row(v = v, ctx = ctx, r = r_abs)
    row_prb <- if (is.null(v_prb)) NULL else
      urban_row(v = v_prb, ctx = ctx, r = r_prb)
    # an older folder with no prob surface keeps the old behaviour rather than
    # losing the row: the absolute measurement is then also the headline one
    row_head <- if (is.null(row_prb)) copy(row_abs) else row_prb
    setnames(row_abs, paste0(names(row_abs), "_abs"))
    arr[[length(arr) + 1]] <- cbind(
      data.table(site = cs$site, variant = vr, day = d,
                 unit = if (is.null(row_prb)) unname(vunit[vr]) else unit_prob,
                 unit_abs = unname(vunit[vr]),
                 measured_on = if (is.null(row_prb)) "absolute" else "probability",
                 n_species = cs$n_species,
                 n_infectious = {
                   ni <- st[site == cs$site & day == d, n_infectious]
                   if (length(ni)) ni[1] else NA_integer_
                 }),
      row_head, row_abs)
    if (vr == head_variant) {
      # THE MAP IS THE ARRIVAL-PROBABILITY SURFACE (Anne Scharf, 2026-12-28).
      # It was the NORMALISED one, which is a share of that day's community and
      # not a chance of anything; 07 now writes 1 - prod_s (1 - q_s) beside it
      # and that is what gets coloured, on the same 0-1 scale as 06's maps.
      # An older folder without the file falls back to what it has, so a run
      # made before the change is still drawn rather than skipped.
      fp <- prob_file(cs, vr, d); fn <- norm_file(cs, vr, d)
      head_r[[which(days == d)]] <-
        rast(if (file.exists(fp)) fp else if (file.exists(fn)) fn else f)
      # THE SAME SURFACE AS THE THREE PANELS BESIDE IT (2026-12-28, external
      # review). This read the absolute window vector while share/mass/exposure
      # had moved to the probability one, so one bar chart in the row was a
      # different quantity from its neighbours, with only its unit label right.
      pr <- patch_rows(v = if (is.null(v_prb)) v else v_prb, ctx = ctx,
                       n = n_patches)
      if (!is.null(pr))
        patch[[length(patch) + 1]] <- cbind(
          data.table(site = cs$site, variant = vr, day = d,
                     unit = if (is.null(v_prb)) unname(vunit[vr]) else unit_prob,
                     measured_on = if (is.null(v_prb)) "absolute" else "probability"),
          pr)
    }
  }
  figs[[length(figs) + 1]] <- list(cs = cs, outline = outline, days = days,
                                   head_r = head_r)
  rm(ctx); gc(verbose = FALSE)
}

arr_file   <- file.path(out_dir, "urban_arrival_community.csv")
first_file <- file.path(out_dir, "urban_first_day_community.csv")
patch_file <- file.path(out_dir, "urban_patches_community.csv")

if (redraw) {
  if (!file.exists(arr_file))
    stop("redraw: nothing has been measured yet - run the script once without `redraw`")
  arr   <- fread(arr_file)
  patch <- if (file.exists(patch_file)) fread(patch_file) else data.table()
  first <- if (file.exists(first_file)) fread(first_file) else
    first_day_table(arr = arr, by = c("site", "variant"))
  cat("redraw: reading ", arr_file, " - nothing is measured\n", sep = "")
} else {

if (!length(arr)) stop("nothing could be measured - are 07's rasters on disk?")

arr <- rbindlist(arr)
setorder(arr, site, variant, day)
# this run's rows replace the rows with the same keys; the other sites stay
write_keyed(dt = arr, file = arr_file,
            keys = c("site", "variant"))

first <- first_day_table(arr = arr, by = c("site", "variant"))
write_keyed(dt = first, file = first_file,
            keys = c("site", "variant"))

patch <- if (length(patch)) rbindlist(patch) else
  data.table(site = character(), variant = character(), day = integer(),
             unit = character(), pid = integer(), mass = numeric(),
             dist_km = numeric(), km2 = numeric(), people = numeric(),
             lon = numeric(), lat = numeric())
write_keyed(dt = patch, file = patch_file,
            keys = c("site", "variant"))
}

#-------------------------------------------------------------------------------
# What it found

cat("\n--------------------------------------------------------------------\n")
cat("share of the community surface in URBAN cells (%), by variant and day\n")
print(dcast(arr, site + variant ~ day, value.var = "share_urban")[
  , lapply(.SD, function(x) if (is.numeric(x)) signif(100 * x, 3) else x)])
cat("\nfirst day the urban share passes each level (and whether it stays there):\n")
print(first[!is.na(first_day), .(site, variant, level, first_day, last_day, sustained)])
if (!nrow(first[!is.na(first_day)]))
  cat("  none of the levels is ever passed\n")
if (nrow(first[!is.na(first_day) & !sustained]))
  cat("NOTE: a level is crossed and then lost again - the community changes\n",
      "      membership from day to day, so this is not a monotone arrival.\n", sep = "")

#-------------------------------------------------------------------------------
# Figure: the maps of the headline variant, the share curves, the towns

if (make_fig) for (fg in figs) {
  cs <- fg$cs; days <- fg$days; outline <- fg$outline
  tryCatch({
    a <- arr[site == cs$site]
    win <- hdr_window(rl = Filter(Negate(is.null), fg$head_r), q = 0.99)
    if (is.null(win) && !is.null(outline)) win <- ext(outline)
    maps <- lapply(seq_along(days), function(j) {
      r <- fg$head_r[[j]]
      if (is.null(r)) return(NULL)
      ad <- a[variant == head_variant & day == days[j]]
      # a day on which no species carries a weight has an all-zero surface and
      # no share: the panel says so rather than printing "NA %"
      urban_panel(r = r,
                  title = sprintf("day %d%s\n%s", days[j],
                                  if (is.na(ad$n_infectious)) "" else
                                    sprintf(" · %d of %d species infectious",
                                            ad$n_infectious, ad$n_species),
                                  if (is.na(ad$share_urban)) "nobody is infectious yet" else
                                    sprintf("urban %.2f %% · built-up %.2f %%",
                                            100 * ad$share_urban, 100 * ad$share_built)),
                  lims = prob_lims_community, win = win, outline = outline,
                  land = land, centre = c(cs$lon, cs$lat), mark_start = (j == 1),
                  # the drawn surface is the arrival probability (2026-12-28),
                  # so the bar is a chance and its "1 in N" ticks mean what
                  # they say. The urban/built-up percentages in the panel
                  # TITLES are taken on THIS surface too (corrected
                  # 2026-12-28): they are shares of what is coloured, which is
                  # what a reader assumes. The expected-infectious-bird shares
                  # live in the _abs columns of the table and in no figure.
                  fill_name = prob_fill_name())
    })
    maps <- Filter(Negate(is.null), maps)

    # the one variant, one line per zone (decision 2026-12-27: this script
    # measures the fullest chain only)
    p_share <- zone_curve(
      arr = a, title = "Share of the community in each settlement zone",
      subtitle = sprintf("variant %s", head_variant),
      variant_labels = vlab[head_variant])

    am <- a[variant == head_variant]
    p_mass <- ggplot(melt(am, id.vars = "day",
                          measure.vars = c("mass_urban", "mass_suburban"),
                          variable.name = "zone", value.name = "mass")[
                            , zone := factor(zone, levels = c("mass_urban", "mass_suburban"),
                                             labels = c("urban", "suburban"))],
                     aes(x = day, y = mass, linetype = zone)) +
      geom_line(linewidth = 0.8, colour = "#1b64be") +
      geom_point(size = 1.6, colour = "#1b64be") +
      scale_x_continuous(breaks = days) +
      labs(title = "How much of the community is in town",
           subtitle = sprintf("variant %s, %s", head_variant,
                              if (nrow(am) && "measured_on" %in% names(arr) &&
                                  all(arr[variant == head_variant, measured_on] == "probability"))
                                unit_prob else vunit[[head_variant]]),
           x = "day post-infection", y = NULL, linetype = NULL) +
      theme_minimal(base_size = 11) +
      theme(panel.grid.minor = element_blank(), legend.position = "right",
            plot.title = element_text(face = "bold", size = 12),
            plot.subtitle = element_text(size = 9, colour = "grey30"))

    # WHO IS UNDER IT (2026-12-28, question 5.2, asked for by Anne
    # Scharf: "go with the figure").
    #
    # exposure = sum over cells of P(cell) x people(cell): the expected number
    # of people in cells the virus reached. It had been in the tables since the
    # rebuild and in no figure, which meant every statement about risk was an
    # area statement. It is the number that reorders the three sites - a small
    # probability over the Randstad outweighs a large one over empty marsh.
    #
    # NOT a number of infections, and not a number of people infected: it is a
    # probability-weighted head count, with the same uncalibrated level as the
    # surface it is summed from. The horses and poultry that arguably matter
    # more for WNV have no layer at all, which is the half of 5.2 still open.
    p_expo <- if (all(is.na(am$exposure_people)))
      ggplot() + theme_void() +
        labs(title = "How many people are under it",
             subtitle = "no population layer - run 01_download_layers.R")
    else ggplot(am, aes(x = day, y = exposure_people)) +
      geom_line(linewidth = 0.8, colour = "#b2182b") +
      geom_point(size = 1.6, colour = "#b2182b") +
      scale_x_continuous(breaks = days) +
      scale_y_continuous(labels = function(x) format(x, big.mark = " ", scientific = FALSE)) +
      labs(title = "How many people are under it",
           subtitle = paste("sum over cells of P(cell) x people(cell) - expected",
                            "people in reached cells, NOT infections"),
           x = "day post-infection", y = NULL) +
      theme_minimal(base_size = 11) +
      theme(panel.grid.minor = element_blank(),
            plot.title = element_text(face = "bold", size = 12),
            plot.subtitle = element_text(size = 9, colour = "grey30"))

    # WHICH SPECIES IS OVER A TOWN (2026-12-28). 07 measured each species' own
    # day surface while it had it in memory; this is that table for this site.
    # It is drawn whether or not it exists: a run of 07 made before the table
    # was added leaves the panel saying so rather than breaking the figure.
    p_species <- if (!is.null(sp_urb) && nrow(sp_urb[site == cs$site]))
      species_curve(
        arr = sp_urb[site == cs$site], measure = "share_urban", top_n = 6,
        community = a[variant == head_variant, .(day, share_urban)],
        title = "Which species puts the virus over a town",
        subtitle = paste("share of each species' OWN day surface in urban cells -",
                         "independent of how many other species are in the run"),
        y_label = NULL)
    else ggplot() + theme_void() +
      labs(title = "Which species puts the virus over a town",
           subtitle = paste("community_species_urban.csv is not in this site's",
                            "folder - run 07 again to write it"))

    # WHICH SPECIES CARRIES THE VIRUS HOW FAR, one panel per day
    # (2026-12-28). This is the figure archive/scripts/09_community_surface.R
    # drew and that was lost when that script became today's 07 and 09; 07 has
    # been writing the table it needs all along.
    p_contrib <- contribution_bars(
      contrib = if (is.null(ctrb)) NULL else ctrb[site == cs$site],
      top_n = 8,
      title = "Which species carries the virus how far?",
      subtitle = paste("share of that day's weighted community surface per",
                       "distance band from the start pixel - each day's bars",
                       "add to 100 %"))

    # the day the most of the community is in a built-up area, not the last day
    # of the window: by then most species have stopped being infectious and the
    # chart would say the towns hold almost nothing (see the share curve)
    # mass_built is 0, never NA, when nothing is in town (2026-12-27)
    dd <- if (any(am$mass_built > 0, na.rm = TRUE))
      am[which.max(mass_built), day] else max(days)
    p_patch <- patch_bars(
      pt = patch[site == cs$site & day == dd][seq_len(min(n_bars, .N))],
      title = sprintf("The built-up areas holding most, day %d", dd),
      subtitle = "one connected urban/suburban patch per bar - the day with the most in town",
      unit_label = {
        u <- patch[site == cs$site & day == dd & variant == head_variant, unit]
        if (length(u)) u[1] else unname(vunit[head_variant])
      })

    g <- wrap_plots(list(wrap_plots(maps, nrow = 1, guides = "collect"),
                         (p_share | p_mass | p_expo | p_patch),
                         p_species,
                         p_contrib),
                    ncol = 1, heights = c(1, 0.8, 0.75, 0.95)) +
      plot_annotation(
        title = sprintf("%s - how soon is the virus in a built-up area?", cs$site),
        subtitle = sprintf(paste0(
          "maps: variant %s, the whole community of one pixel at %.4f, %.4f (red ",
          "cross on day 1; the start pixel is the same on every day) - %d species in, ",
          "%d left out | %s | suitability set %s, month %02d\n",
          "THE MAPS ARE THE ARRIVAL PROBABILITY, 1 - prod over species of (1 - that ",
          "species' chance here), and since 2026-12-28 the middle row is measured on ",
          "THAT SAME SURFACE (question 7.21): one quantity per panel. The shares ",
          "of the absolute surface - expected infectious birds - are kept in the CSV ",
          "with an _abs suffix. Grey is sea, outside every range, or no surface at all\n",
          "the species row is each species measured on ITS OWN surface, so it does not ",
          "depend on how many other species the run holds; the bottom row is the ",
          "WEIGHTED community split by distance band, so each day's bars add to 100 %%\n",
          "zoomed to the box holding 99 %% of the surface; blue outlines = urban and ",
          "suburban (GHS-SMOD %d); the colour bar is 07's FIXED range, so these panels ",
          "and 07's are the same colours\n",
          "urban = SMOD 30 (urban centre), suburban = 21-23 (urban cluster), rural = 12-13. ",
          "Classes 10 (water) and 11 (very low density) are in no zone\n",
          "There is no arrival date, and the share is not monotone: a species leaves the sum ",
          "when its viraemic window closes. A bird in a town is not an outbreak: that also ",
          "needs mosquitoes."),
          head_variant, cs$lon, cs$lat, cs$n_species, cs$n_dropped, cs$date,
          cs$hsm_set, cs$hsm_month, ghsl_epoch),
        theme = theme(plot.title = element_text(face = "bold", size = 15),
                      plot.subtitle = element_text(size = 10)))
    f <- file.path(out_dir, sprintf("%s_community_urban.png", tag(cs$site)))
    ggsave(f, g, width = max(18.5, 3.4 * length(maps) + 2.4), height = 19,
           dpi = 150, bg = "white", limitsize = FALSE)
    message("  saved: ", f)
  }, error = function(e)
    warning("the figure for ", cs$site, " could not be drawn (",
            conditionMessage(e), ") - the tables are written"))
  gc(verbose = FALSE)
}

cat("\nwritten to ", out_dir, "\n", sep = "")
