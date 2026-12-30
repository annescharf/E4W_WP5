### E4Warning
### Spillover
### 09 - When does the WHOLE COMMUNITY carry the virus into an urban area?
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
###             community_contribution.csv   species x distance band x day,
###             drawn as the stacked bars, one panel per day              (07)
###             {variant}_abs_day{d}.tif, {variant}_day{d}.tif  and
###             {variant}_prob_day{d}.tif - the last is what the maps draw (07)
###           spillover/results/community/{site}__{pixel}/community_species.csv (07)
###           spillover/results/urban/ghsl_smod_{epoch}.tif                 (01)
###           spillover/results/urban/ghsl_pop_{epoch}.tif                  (01, optional)
###           spillover/data/gazetteer/geonames_cities1000.csv   (01, optional: the
###             NAMES of the urban/suburban patches; without it panel E falls back to
###             coordinates, which is what it printed until 2026-12-29)
###           spillover/data/europe/Europe.gpkg                   (the map outline)
###   Output: into spillover/results/urban_arrival_community/  (its own folder
###           since 2026-12-28; 08 writes into results/urban_arrival_species/)
###             urban_arrival_community.csv    one row per site, variant, day
###             urban_first_day_community.csv  the levels, and whether they stay passed
###             urban_patches_community.csv    the towns holding the most, per day
###               (with a `place` column since 2026-12-29)
###             {site}_community_urban.png     the whole sheet
###             panels/{site}_{letter}_{name}.png   every panel on its own, so a
###               talk or a paper can take one without cropping the sheet
###               (2026-12-29)
###
###   THE PANELS, by the letters they are referred to by:
###     A  the day maps: the arrival probability, one panel per day
###     B  the share of the day's whole surface by degree of urbanisation
###     C  the same sums undivided: how much is in town
###     D  the people under it: sum of P(cell) x people(cell)
###     E  the named urban and suburban patches holding most, on the worst day,
###        each bar in its own colour - the same colour outlines that town on A's
###        panel for that day (2026-12-29). The polygons come from the patch ids
###        of the settlement context and are cached in
###        cache/{site}_patches_{epoch}.gpkg, so a redraw opens no GHSL layer
###     F  which species carries the virus how far, per day and distance band
###   A seventh panel - "which species puts the virus over a town", the
###   per-species curves of community_species_urban.csv - was DROPPED on
###   2026-12-29 (Anne Scharf: not informative). species_curve() is still in
###   00_urban_functions.R and 07 still writes the table, so it can come back.
###   The VARIANT is named in no panel any more (same day): 09 measures one, and
###   every row of every CSV carries it.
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

# the command line, read before the settings below: some of them are options
.args <- commandArgs(trailingOnly = TRUE)
.arg  <- function(name, default) {
  hit <- grep(sprintf("^--%s=", name), .args, value = TRUE)
  if (length(hit)) sub(sprintf("^--%s=", name), "", hit[length(hit)]) else default
}

# WHERE IT READS AND WRITES (2026-12-29). 07 gained --out-dir= so that a
# cut-down trial run cannot overwrite a real site; 09 needs the same pair, or
# the trial's figures and rows land on top of the real ones here instead.
com_dir <- .arg("com-dir", file.path("spillover", "results", "community"))
# A FOLDER OF ITS OWN (Anne Scharf, 2026-12-28). 08 and 09 wrote into the same
# results/urban_arrival/, so a species figure and a community figure sat side
# by side under names that differ only by a suffix, and the two scripts' tables
# interleaved in one listing. They now have one folder each.
out_dir <- .arg("out-dir", file.path("spillover", "results", "urban_arrival_community"))
cache_dir <- file.path(out_dir, "cache")   # the cached town outlines, for redraw
# 07's per-species settlement table is NOT read any more: it fed the "which
# species puts the virus over a town" panel, dropped on 2026-12-29 (Anne
# Scharf: not informative). 07 still writes it, and species_curve() is still in
# 00_urban_functions.R, so the panel can come back without rebuilding anything.
# 07's per-species, per-band, per-day contribution: the stacked bars
contrib_file <- file.path(com_dir, "community_contribution.csv")
# THE TWO TABLES PANEL E's PROBABILITY NEEDS (question 7.23, 2026-12-29). 07
# writes them; a folder computed before it did simply has neither, and panel E
# falls back to the summed-probability bars it drew until today.
sp_patch_file <- file.path(com_dir, "community_species_patch.csv")
patches_file  <- file.path(com_dir, "community_patches.csv")
# 07's per-species, per-zone table. It stopped being read on 2026-12-29 with
# the per-species curves; it is read again the same day because PANEL C is now
# the class-level probability built from it (Anne Scharf). It has been written
# since 2026-12-28, so this needs no new run of 07 - unlike panel E.
sp_urban_file <- file.path(com_dir, "community_species_urban.csv")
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
ctrb   <- if (file.exists(contrib_file)) fread(contrib_file) else NULL
spp    <- if (file.exists(sp_patch_file)) fread(sp_patch_file) else NULL
suz    <- if (file.exists(sp_urban_file)) fread(sp_urban_file) else NULL
pkey   <- if (file.exists(patches_file)) fread(patches_file) else NULL
if (is.null(spp) || is.null(pkey))
  message("  no community_species_patch.csv / community_patches.csv - panel E ",
          "keeps the summed-probability bars; run 07 again to get the ",
          "town-level probability (question 7.23)")
if (is.null(ctrb))
  message("  no community_contribution.csv - the per-day species bars are left ",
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
  site_rows <- list()   # this site's measured rows, to find the day panel E speaks for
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
    site_rows[[length(site_rows) + 1]] <- length(arr) + 1L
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
      # NAMED, not just located (2026-12-29): name_patches() looks the peak
      # cell of each patch up in the GeoNames gazetteer 01 writes, so the bars
      # say "Sevilla (ES)" instead of "37.21 N, 6.03 W". The name is written
      # into the table, so a `redraw` keeps it without opening the gazetteer.
      pr <- name_patches(patch_rows(v = if (is.null(v_prb)) v else v_prb,
                                    ctx = ctx, n = n_patches))
      if (!is.null(pr))
        patch[[length(patch) + 1]] <- cbind(
          data.table(site = cs$site, variant = vr, day = d,
                     unit = if (is.null(v_prb)) unname(vunit[vr]) else unit_prob,
                     measured_on = if (is.null(v_prb)) "absolute" else "probability"),
          pr)
    }
  }
  # PANEL E's TOWNS, RESOLVED INTO THIS WINDOW (question 7.23, 2026-12-29).
  # Panel E no longer ranks the patches of `urban_patches_community.csv`: it
  # ranks the town-level probabilities built from 07's per-species sums, whose
  # `pid` belongs to 07's window and NOT to the one measured here. A pid is
  # window-specific, so the two cannot be joined by id - they are joined by the
  # patch's representative POINT, which is in 07's table. Without this the
  # numbers drawn on the map were one ranking and the bars another, and the
  # reader had no way to know.
  townprob_v <- NULL; tp_rows <- NULL
  tp_f <- file.path(cache_dir, sprintf("%s_townprob_%s.gpkg", tag(cs$site), ghsl_epoch))
  if (!is.null(ctx) && !is.null(spp) && !is.null(pkey)) {
    asite <- rbindlist(arr[unlist(site_rows)], fill = TRUE)
    dd0 <- if (nrow(asite) && any(asite$mass_built > 0, na.rm = TRUE))
      asite[which.max(mass_built), day] else max(days)
    tp_rows <- patch_probs(sp_patch = spp[site == cs$site],
                           patches = pkey[site == cs$site], day = dd0, n = n_bars)
    if (!is.null(tp_rows) && nrow(tp_rows)) {
      cl <- terra::cellFromXY(ctx$grid, cbind(tp_rows$lon, tp_rows$lat))
      tp_rows[, pid_here := ifelse(is.na(cl), NA_integer_, ctx$patch_id[cl])]
      pidh <- unique(tp_rows$pid_here[!is.na(tp_rows$pid_here)])
      if (length(pidh)) {
        townprob_v <- patch_polygons(ctx = ctx, pids = pidh)
        dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
        if (!is.null(townprob_v) && length(townprob_v))
          try(writeVector(townprob_v, tp_f, overwrite = TRUE), silent = TRUE)
      }
    }
  } else if (file.exists(tp_f)) {
    townprob_v <- try(vect(tp_f), silent = TRUE)
    if (inherits(townprob_v, "try-error")) townprob_v <- NULL
  }

  # THE TOWNS AS POLYGONS, so the bars of panel E can be marked on the map
  # (Anne Scharf, 2026-12-29). Every patch that reaches the table at any day of
  # this site is polygonised ONCE, while the context is still in memory, and
  # cached beside the outline - so a `redraw` draws them without opening a GHSL
  # layer, exactly as it does the outline.
  poly_f <- file.path(cache_dir, sprintf("%s_patches_%s.gpkg", tag(cs$site),
                                         ghsl_epoch))
  patches_v <- NULL
  mine_pid <- unique(unlist(lapply(patch, function(x)
    if (identical(x$site[1], cs$site)) x$pid else NULL)))
  if (!is.null(ctx) && length(mine_pid)) {
    patches_v <- patch_polygons(ctx = ctx, pids = mine_pid)
    dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
    if (!is.null(patches_v) && length(patches_v))
      try(writeVector(patches_v, poly_f, overwrite = TRUE), silent = TRUE)
  } else if (file.exists(poly_f)) {
    patches_v <- try(vect(poly_f), silent = TRUE)
    if (inherits(patches_v, "try-error")) patches_v <- NULL
  }

  figs[[length(figs) + 1]] <- list(cs = cs, outline = outline, days = days,
                                   head_r = head_r, patches = patches_v,
                                   townprob = townprob_v)
  rm(ctx); gc(verbose = FALSE)
}

arr_file   <- file.path(out_dir, "urban_arrival_community.csv")
first_file <- file.path(out_dir, "urban_first_day_community.csv")
patch_file <- file.path(out_dir, "urban_patches_community.csv")
# what panel E draws, as a table: one row per site, day and town
# (question 7.23, 2026-12-29). Written only when 07 has left the two tables it
# is built from; a folder without them has no such file and panel E falls back
# to the summed-probability bars.
tprob_file <- file.path(out_dir, "urban_town_probability.csv")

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
             lon = numeric(), lat = numeric(), place = character())
write_keyed(dt = patch, file = patch_file,
            keys = c("site", "variant"))

# THE TOWN-LEVEL PROBABILITY, EVERY DAY AND EVERY TOWN (question 7.23). The
# figure draws one day and the eight largest; the table keeps all of them, so
# the text can quote a day the figure does not show. `p_pop` is what the bars
# are - every bird of the community counted, as the maps count them - and
# `p_one` the conservative reading beside it, one infectious bird per species.
if (!is.null(spp) && !is.null(pkey)) {
  tp_all <- rbindlist(lapply(unique(arr$site), function(sx) {
    dys <- sort(unique(spp[site == sx, day]))
    rbindlist(lapply(dys, function(dx) {
      r <- patch_probs(sp_patch = spp[site == sx], patches = pkey[site == sx],
                       day = dx, n = .Machine$integer.max)
      if (is.null(r) || !nrow(r)) return(NULL)
      cbind(data.table(site = sx, day = dx, rank = seq_len(nrow(r))), r)
    }), fill = TRUE)
  }), fill = TRUE)
  if (nrow(tp_all))
    write_keyed(dt = tp_all[, .(site, day, rank, pid, place, p_pop, p_one,
                                n_species, dist_km, km2, people, lon, lat)],
                file = tprob_file, keys = "site")
}

# WHAT PANEL C DRAWS, as a table (2026-12-29): the chance an infectious bird is
# in a cell of each class, per site and day. Written whenever 07's per-species
# zone table is on disk, which is independent of the patch tables above.
if (!is.null(suz)) {
  zp_all <- rbindlist(lapply(unique(arr$site), function(sx) {
    z <- zone_probs(suz[site == sx])
    if (is.null(z) || !nrow(z)) return(NULL)
    cbind(data.table(site = sx), z)
  }), fill = TRUE)
  if (nrow(zp_all))
    write_keyed(dt = zp_all, file = file.path(out_dir, "urban_zone_probability.csv"),
                keys = "site")
}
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
    # SAY WHICH SITE HAS NOT BEEN MEASURED, instead of failing inside the panel
    # with "argument is of length zero" (2026-12-28). `redraw` draws from
    # urban_arrival_community.csv, and that table holds only the sites 09 has
    # actually measured - after the write_keyed defect of 2026-12-28 it held
    # one. Without this the figure dies several frames deep and the message
    # names neither the site nor the cure.
    if (!nrow(a))
      stop(if (redraw)
             paste0("redraw: no measured rows for ", cs$site, " in ", arr_file,
                    " - run 09 once for this site WITHOUT `redraw`")
           else paste0("nothing was measured at ", cs$site))
    win <- hdr_window(rl = Filter(Negate(is.null), fg$head_r), q = 0.99)
    if (is.null(win) && !is.null(outline)) win <- ext(outline)

    am <- a[variant == head_variant]
    # which surface the headline columns were measured on, for the axis titles
    on_prob <- nrow(am) && "measured_on" %in% names(am) &&
      all(am$measured_on == "probability")

    # THE DAY PANEL E SPEAKS FOR: the day the most of the community is in an
    # urban or suburban cell, not the last day of the window - by then most
    # species have stopped being infectious and the chart would say the towns
    # hold almost nothing (see the share curve). mass_built is 0, never NA,
    # when nothing is in town (2026-12-27).
    dd <- if (any(am$mass_built > 0, na.rm = TRUE))
      am[which.max(mass_built), day] else max(days)
    # the bars of that day, one colour each, and the same colours on the map of
    # that day (Anne Scharf, 2026-12-29): a reader should not have to match a
    # town name in a bar label against a shape in a 400 km window by eye.
    # WHICH TOWNS THE MAP MARKS: panel E's, in panel E's order. When the
    # town-level probability is available that is the ranking the bars use, so
    # it must be the ranking the numbers on the map use too (2026-12-29 - until
    # this, the map numbered the patches of the summed-probability table and
    # the bars ranked something else, which made `1` on the map and `1` in the
    # bars two different towns). Without those tables nothing changes: the old
    # patch rows rank the bars and mark the map, exactly as before.
    pp_dd <- if (!is.null(spp) && !is.null(pkey))
      patch_probs(sp_patch = spp[site == cs$site], patches = pkey[site == cs$site],
                  day = dd, n = n_bars) else NULL
    use_prob <- !is.null(pp_dd) && nrow(pp_dd) > 0
    pt_dd <- patch[site == cs$site & day == dd &
                     variant == head_variant][seq_len(min(n_bars, .N))]
    pt_dd <- pt_dd[!is.na(pid)]
    mk <- if (use_prob) pp_dd[, .(lon, lat)] else pt_dd[, .(lon, lat)]
    bar_cols <- patch_cols(nrow(mk))
    # the number written on the map is the bar's rank in panel E, so a reader
    # looks the town up by number instead of matching two similar greens
    # (Anne Scharf, 2026-12-29)
    hi_labs <- if (nrow(mk))
      data.frame(x = mk$lon, y = mk$lat,
                 label = as.character(seq_len(nrow(mk))), col = bar_cols) else NULL
    hi <- NULL
    polys <- if (use_prob) fg$townprob else fg$patches
    if (nrow(mk) && !is.null(polys) && length(polys)) {
      # the polygon each marked town sits in, found by POINT and not by id:
      # with the probability bars the ids come from 07's window (see above),
      # and even without them this is the same answer. A town whose polygon is
      # not in the cached layer keeps its bar and its number and has no outline.
      pv  <- terra::vect(as.matrix(mk[, .(lon, lat)]), type = "points",
                         crs = terra::crs(polys))
      rel <- terra::relate(pv, polys, "within")
      idx <- apply(rel, 1, function(z) if (any(z)) which(z)[1] else NA_integer_)
      ok  <- !is.na(idx)
      if (any(ok)) {
        hi <- polys[idx[ok], ]
        hi$col <- bar_cols[ok]
      }
    }

    maps <- lapply(seq_along(days), function(j) {
      r <- fg$head_r[[j]]
      if (is.null(r)) return(NULL)
      ad <- a[variant == head_variant & day == days[j]]
      # a day on which no species carries a weight has an all-zero surface and
      # no share: the panel says so rather than printing "NA %"
      urban_panel(r = r,
                  title = sprintf("Day %d%s\n%s", days[j],
                                  if (is.na(ad$n_infectious)) "" else
                                    sprintf(" · %d of %d species infectious",
                                            ad$n_infectious, ad$n_species),
                                  if (is.na(ad$share_urban)) "nobody is infectious yet" else
                                    sprintf("urban %.2f %% · urban + suburban %.2f %%",
                                            100 * ad$share_urban, 100 * ad$share_built)),
                  lims = prob_lims_community, win = win, outline = outline,
                  land = land, centre = c(cs$lon, cs$lat), mark_start = (j == 1),
                  # ONLY the day the bars are drawn for: marking every day
                  # would say the towns are the same every day, which is the
                  # one thing panel E does not claim
                  highlight = if (days[j] == dd) hi else NULL,
                  highlight_labs = if (days[j] == dd) hi_labs else NULL,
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

    # B. the one variant, one line per zone (decision 2026-12-27: this script
    # measures the fullest chain only). THE VARIANT IS NO LONGER NAMED in the
    # panel (2026-12-29, Anne Scharf): there is only one, and `variant` is a
    # word from the code, not from the question. It is in every row of the CSV.
    p_share <- zone_curve(
      arr = a, title = "Share of the community by degree of urbanisation",
      subtitle = "of the day's whole surface, class by class",
      show_variant = FALSE,
      y_label = "% of the day's surface")

    # PANEL C IS A PROBABILITY (Anne Scharf, 2026-12-29): the chance an
    # infectious bird is in a cell of each class, one line per class, the same
    # quantity panel E gives per town. It replaces the summed arrival
    # probability - "how much of the community is in town" - which was an
    # expected number of occupied cells under a name that read like a chance.
    # Those sums are untouched in urban_arrival_community.csv (mass_urban,
    # mass_suburban, mass_rural, mass_built). A folder with no per-species
    # table keeps the old panel.
    # ONE KEY FOR B AND C, BETWEEN THEM (Anne Scharf, 2026-12-29: "Panel B and
    # C can share the legend, but it needs to be clear"). The three classes
    # carry a colour as well as a dash now (zone_colours), so one key serves
    # both panels; it is panel B's, which ggplot puts at B's RIGHT edge - that
    # is, between the two - and C's copy is dropped here. patchwork's
    # guides = "collect" was tried first and is wrong: it floats the key to the
    # end of the whole row, past panel E, where it belongs to nothing.
    zp <- if (!is.null(suz)) zone_probs(suz[site == cs$site]) else NULL
    p_mass <- if (!is.null(zp) && nrow(zp)) zone_prob_curve(
      zp = zp,
      title = "The chance an infectious bird is in town",
      subtitle = paste("every bird of the community counted, as the maps count",
                       "them - the same quantity as panel E, by class"))
    # the fallback is zone_mass_curve() since 2026-12-29 - the same block of
    # ggplot used to stand here, in 08, in 10 and in the deliverable script,
    # under three different axis labels for one quantity
    else zone_mass_curve(
      arr = am, title = "How much of the community is in town",
      y_label = if (on_prob) NULL else sprintf("summed %s", vunit[[head_variant]]))
    p_mass <- p_mass + theme(legend.position = "none")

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
           subtitle = "sum of P(cell) x people(cell) - NOT infections",
           x = "day post-infection",
           # WHAT THE NUMBER IS (Anne Scharf, 2026-12-29: "what do the
           # numbers mean, is it number of people?"). It is a head count,
           # but an EXPECTED one: the surface summed is the chance at least
           # one infectious bird of the community is in that cell that day,
           # so sum(P x people) is the expected number of people who live in
           # a cell an infectious bird reaches. "probability-weighted" named
           # the arithmetic and not the quantity. Still NOT infections - the
           # subtitle says so - and the level is as uncalibrated as the
           # viraemia curves under it.
           # RENAMED AGAIN THE SAME DAY to "# of people exposed" (Anne
           # Scharf): the quantity is unchanged, and "expected" was reading as
           # a hedge on the head count rather than as the statistical word it
           # is. EXPOSED means living in a cell an infectious bird reaches -
           # not bitten, not infected; the subtitle and the legend carry that.
           y = "# of people exposed") +
      theme_minimal(base_size = 11) +
      theme(panel.grid.minor = element_blank(),
            plot.title = element_text(face = "bold", size = 12),
            plot.subtitle = element_text(size = 9, colour = "grey30"))

    # WHICH SPECIES CARRIES THE VIRUS HOW FAR, one panel per day
    # (2026-12-28). This is the figure archive/scripts/09_community_surface.R
    # drew and that was lost when that script became today's 07 and 09; 07 has
    # been writing the table it needs all along.
    p_contrib <- contribution_bars(
      contrib = if (is.null(ctrb)) NULL else ctrb[site == cs$site],
      top_n = 8,
      title = "Which species carries the virus how far?",
      subtitle = "each day's bars add to 100 %",
      x_label = "distance from the start pixel",
      y_label = "% of that day's community surface")

    # THE HEAD VARIANT'S ROWS ONLY (fixed 2026-12-29). The variant was left out
    # of this filter, so a patch table that still holds an older variant's rows
    # - urban_patches_community.csv keeps every variant ever measured - drew
    # THAT variant's patches under this variant's title, and without the place
    # names, which only the rows measured since today carry.
    # PANEL E IS A PROBABILITY WHEN 07 HAS WRITTEN THE TWO TABLES FOR IT
    # (question 7.23, 2026-12-29), and the summed-probability bars otherwise.
    # The two are different quantities with the same towns in them, so the
    # axis label and the subtitle both change with the panel - a bar that runs
    # to 3.56 and a bar that runs to 94 % must never be mistaken for each
    # other in two versions of the same figure.
    p_patch <- if (use_prob) patch_prob_bars(
      pp = pp_dd, cols = patch_cols(nrow(pp_dd)),
      title = sprintf("The chance an infectious bird is in a town, day %d", dd),
      subtitle = paste("every bird of the community counted, as the maps count",
                       "them (eBird index) - given the wetland community is infected"),
      x_label = "probability an infectious bird is in the town")
    else patch_bars(
      pt = pt_dd, cols = bar_cols,
      title = sprintf("The urban and suburban areas holding most, day %d", dd),
      subtitle = sprintf("each bar's colour outlines that town on the day %d map", dd),
      # NOT A CHANCE, AND IT CAN EXCEED 1 (Anne Scharf, 2026-12-29, asking
      # whether Rotterdam really had "over 3 % change that it arrives"). The
      # bar is sum over the patch's cells of P(cell): Rotterdam is 1413 cells
      # and its day-3 bar is 3.56, while the single most likely km2 in it
      # carries 0.0155. "summed arrival probability" was true and read as a
      # percentage. The patch-level chance that the virus is SOMEWHERE in the
      # town is a different quantity that nothing computes - question 7.23.
      unit_label = if (on_prob) "Σ probability over the town's cells" else
        unname(vunit[head_variant]))

    p_maps <- wrap_plots(maps, nrow = 1, guides = "collect")

    # THE BOTTOM ROW USES THE WHOLE WIDTH (Anne Scharf, 2026-12-29: "use the
    # space"). Stacked plainly, patchwork aligns the rows in one grid and holds
    # the maps' colour-bar column empty under them, squeezing the panels into
    # what is left. wrap_elements() makes the row one element with its own
    # layout, which fills the page width; the row stops aligning column-by-
    # column with the maps above, which it never needed to.
    g <- wrap_plots(list(p_maps,
                         wrap_elements(full = (p_share | p_mass | p_expo | p_patch)),
                         p_contrib),
                    ncol = 1, heights = c(1, 0.8, 0.95)) +
      plot_annotation(
        title = sprintf("%s - how soon is the virus in an urban or suburban area?",
                        cs$site),
        subtitle = sprintf(paste0(
          "maps: the whole community of one pixel at %.4f, %.4f (red ",
          "cross on day 1; the start pixel is the same on every day) - %d species in, ",
          "%d left out | %s | suitability set %s, month %02d\n",
          "THE MAPS ARE THE ARRIVAL PROBABILITY, 1 - prod over species of (1 - that ",
          "species' chance here), and since 2026-12-28 the middle row is measured on ",
          "THAT SAME SURFACE (question 7.21): one quantity per panel.\n",
          "The shares of the absolute surface - expected infectious birds - are kept ",
          "in the CSV with an _abs suffix. Grey is sea, outside every range, or no ",
          "surface at all\n",
          "the bottom row is the WEIGHTED community split by distance band, so each ",
          "day's bars add to 100 %%\n",
          "zoomed to the box holding 99 %% of the surface; blue outlines = urban and ",
          "suburban (GHS-SMOD %d); the colour bar is 07's FIXED range, so these panels ",
          "and 07's are the same colours\n",
          "the coloured outlines on ONE map are panel E's bars: each town in its own ",
          "colour, on the day the bars are drawn for. A town further out than the ",
          "zoomed box has a bar and no outline\n",
          "degree of urbanisation (GHS-SMOD, the EU/UN DEGURBA standard): urban = ",
          "SMOD 30 (urban centre), suburban = 21-23 (urban cluster), rural = 12-13. ",
          "Classes 10 (water) and 11 (very low density) are in no class\n",
          "There is no arrival date, and the share is not monotone: a species leaves the sum ",
          "when its viraemic window closes. A bird in a town is not an outbreak: that also ",
          "needs mosquitoes."),
          cs$lon, cs$lat, cs$n_species, cs$n_dropped, cs$date,
          cs$hsm_set, cs$hsm_month, ghsl_epoch),
        theme = theme(plot.title = element_text(face = "bold", size = 15),
                      plot.subtitle = element_text(size = 10)))
    f <- file.path(out_dir, sprintf("%s_community_urban.png", tag(cs$site)))
    ggsave(f, g, width = max(18.5, 3.4 * length(maps) + 2.4), height = 15.5,
           dpi = 150, bg = "white", limitsize = FALSE)
    message("  saved: ", f)

    # EVERY PANEL ALSO ON ITS OWN (Anne Scharf, 2026-12-29). The combined sheet
    # is for reading the whole story at once; a talk or a paper takes one panel
    # at a time, and cropping it out of a 19-inch PNG loses its resolution. The
    # letters are the ones the panels are referred to by: A the maps, B the
    # zone shares, C the amount in town, D the people under it, E the named
    # built-up patches, F who carries it how far.
    panel_dir <- file.path(out_dir, "panels")
    dir.create(panel_dir, recursive = TRUE, showWarnings = FALSE)
    one <- list(
      list(key = "A_maps",         p = p_maps,
           w = max(8, 3.4 * length(maps) + 1.6), h = 4.6),
      list(key = "B_zone_shares",  p = p_share,   w = 7.5, h = 5.0),
      list(key = "C_amount_in_town", p = p_mass,  w = 7.5, h = 5.0),
      list(key = "D_people_under_it", p = p_expo, w = 7.5, h = 5.0),
      list(key = "E_built_up_areas",  p = p_patch, w = 8.0, h = 5.0),
      list(key = "F_who_carries_it",  p = p_contrib,
           w = max(9, 2.4 * length(days) + 3), h = 6.0))
    for (o in one) {
      fp <- file.path(panel_dir, sprintf("%s_%s.png", tag(cs$site), o$key))
      ggsave(fp, o$p, width = o$w, height = o$h, dpi = 150, bg = "white",
             limitsize = FALSE)
    }
    message("  saved: ", length(one), " single panels in ", panel_dir)
  }, error = function(e)
    warning("the figure for ", cs$site, " could not be drawn (",
            conditionMessage(e), ") - the tables are written"))
  gc(verbose = FALSE)
}

cat("\nwritten to ", out_dir, "\n", sep = "")
