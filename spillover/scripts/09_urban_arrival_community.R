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
###   MEASURED ON THE ABSOLUTE SURFACES ({variant}_abs_day{d}.tif), not on the
###   normalised ones. The share of a zone is the same either way - the
###   normalised surface is the absolute one divided by its own total - but the
###   MASS is only meaningful on the absolute one, and a day on which nobody is
###   infectious has an absolute surface (all zeros) and no normalised one at
###   all. The maps still draw the normalised surfaces, because that is what
###   07's fixed colour bar is calibrated on.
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
###   and a susceptible host (open questions 5.1, 5.2).
###
###   Input : spillover/results/community/{site}__{pixel}/run_settings.csv   (07,
###             one per site: which sites exist, and what they were run with)
###           spillover/results/community/community_stats.csv   (07, optional:
###             only for "how many species are infectious", a panel label)
###           spillover/results/community/{site}__{pixel}/
###             {variant}_abs_day{d}.tif  and  {variant}_day{d}.tif         (07)
###           spillover/results/community/{site}__{pixel}/community_species.csv (07)
###           spillover/results/urban/ghsl_smod_{epoch}.tif                 (01)
###           spillover/results/urban/ghsl_pop_{epoch}.tif                  (01, optional)
###           spillover/data/europe/Europe.gpkg                   (the map outline)
###   Output: into spillover/results/urban_arrival/
###             urban_arrival_community.csv    one row per site, variant, day
###             urban_first_day_community.csv  the levels, and whether they stay passed
###             urban_patches_community.csv    the towns holding the most, per day
###             {site}_community_urban.png
###
###   Options:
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
out_dir <- file.path("spillover", "results", "urban_arrival")
eu_file <- file.path("spillover", "data", "europe", "Europe.gpkg")

# THE ONE VARIANT this script measures and draws: everything the model has
# (decision 2026-12-27). 07's other four surfaces are left on disk untouched;
# `vlab` keeps all five names so --variant= can still pick one of them.
head_variant <- "kernel_hsm_viremia_abund"
vlab <- c(kernel = "1 kernel", kernel_hsm = "2 + habitat",
          kernel_viremia = "3 + viraemia", kernel_hsm_viremia = "4 + both",
          kernel_hsm_viremia_abund = "5 + abundance")
# what a unit of each variant IS, for the tables and the bar chart
vunit <- c(kernel = "bird-equivalents", kernel_hsm = "bird-equivalents",
           kernel_viremia = "expected infectious bird-days",
           kernel_hsm_viremia = "expected infectious bird-days",
           kernel_hsm_viremia_abund = "expected infectious birds (abundance-weighted)")
n_patches <- 10L

.args <- commandArgs(trailingOnly = TRUE)
.arg  <- function(name, default) {
  hit <- grep(sprintf("^--%s=", name), .args, value = TRUE)
  if (length(hit)) sub(sprintf("^--%s=", name), "", hit[length(hit)]) else default
}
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
cat("measuring the urban arrival of the community at ", nrow(sites), " site(s)\n", sep = "")

land <- if (file.exists(eu_file)) vect(eu_file) else NULL

site_dir <- function(cs) file.path(com_dir, sprintf("%s__%s", tag(cs$site),
                                                    stag(cs$lon, cs$lat)))
abs_file  <- function(cs, vr, d) file.path(site_dir(cs), sprintf("%s_abs_day%d.tif", vr, d))
norm_file <- function(cs, vr, d) file.path(site_dir(cs), sprintf("%s_day%d.tif", vr, d))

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
  ctx <- urban_context(win = win, centre = c(cs$lon, cs$lat))
  cat(sprintf("\n=== %s: %d species, %d days, window %d x %d cells\n",
              cs$site, cs$n_species, length(days), nrow(ctx$mask), ncol(ctx$mask)))
  cat(sprintf("    urban %d cells (%.0f km²), suburban %d (%.0f km²), rural %d (%.0f km²)%s\n",
              sum(ctx$is_urban), sum(ctx$area_km2[ctx$is_urban]),
              sum(ctx$is_suburban), sum(ctx$area_km2[ctx$is_suburban]),
              sum(ctx$is_rural), sum(ctx$area_km2[ctx$is_rural]),
              if (is.null(ctx$pop)) "  (no population layer - exposure is NA)" else
                sprintf(", %.1f million people in the window", sum(ctx$pop) / 1e6)))

  head_r <- vector("list", length(days))
  for (vr in vrs) for (d in days) {
    f <- abs_file(cs, vr, d)
    if (!file.exists(f)) next
    v <- on_window(r = rast(f), ctx = ctx)
    arr[[length(arr) + 1]] <- cbind(
      data.table(site = cs$site, variant = vr, day = d, unit = unname(vunit[vr]),
                 n_species = cs$n_species,
                 n_infectious = {
                   ni <- st[site == cs$site & day == d, n_infectious]
                   if (length(ni)) ni[1] else NA_integer_
                 }),
      urban_row(v = v, ctx = ctx))
    if (vr == head_variant) {
      # the MAP is the normalised surface - that is what 07's fixed colour bar
      # is calibrated on - and the all-zero absolute one when a day has no
      # normalised surface because nobody was infectious yet
      fn <- norm_file(cs, vr, d)
      head_r[[which(days == d)]] <- rast(if (file.exists(fn)) fn else f)
      pr <- patch_rows(v = v, ctx = ctx, n = n_patches)
      if (!is.null(pr))
        patch[[length(patch) + 1]] <- cbind(
          data.table(site = cs$site, variant = vr, day = d,
                     unit = unname(vunit[vr])), pr)
    }
  }
  figs[[length(figs) + 1]] <- list(cs = cs, ctx = ctx, days = days, head_r = head_r)
  gc(verbose = FALSE)
}
if (!length(arr)) stop("nothing could be measured - are 07's rasters on disk?")

arr <- rbindlist(arr)
setorder(arr, site, variant, day)
fwrite(arr, file.path(out_dir, "urban_arrival_community.csv"))

first <- first_day_table(arr = arr, by = c("site", "variant"))
fwrite(first, file.path(out_dir, "urban_first_day_community.csv"))

patch <- if (length(patch)) rbindlist(patch) else
  data.table(site = character(), variant = character(), day = integer(),
             unit = character(), pid = integer(), mass = numeric(),
             dist_km = numeric(), km2 = numeric(), people = numeric(),
             lon = numeric(), lat = numeric())
fwrite(patch, file.path(out_dir, "urban_patches_community.csv"))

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
  cs <- fg$cs; ctx <- fg$ctx; days <- fg$days
  tryCatch({
    a <- arr[site == cs$site]
    outline <- urban_outline(ctx = ctx)
    win <- hdr_window(rl = Filter(Negate(is.null), fg$head_r), q = 0.99)
    if (is.null(win)) win <- ctx$win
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
                  land = land, centre = c(cs$lon, cs$lat), mark_start = (j == 1))
    })
    maps <- Filter(Negate(is.null), maps)

    # the one variant, one line per zone (decision 2026-12-27: this script
    # measures the fullest chain only)
    p_share <- zone_curve(
      arr = a, title = "Share of the community in built-up cells",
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
           subtitle = sprintf("variant %s, in %s", head_variant, vunit[[head_variant]]),
           x = "day post-infection", y = NULL, linetype = NULL) +
      theme_minimal(base_size = 11) +
      theme(panel.grid.minor = element_blank(), legend.position = "right",
            plot.title = element_text(face = "bold", size = 12),
            plot.subtitle = element_text(size = 9, colour = "grey30"))

    # the day the most of the community is in a built-up area, not the last day
    # of the window: by then most species have stopped being infectious and the
    # chart would say the towns hold almost nothing (see the share curve)
    dd <- am[!is.na(mass_built)][which.max(mass_built), day]
    if (!length(dd)) dd <- max(days)
    p_patch <- patch_bars(
      pt = patch[site == cs$site & day == dd][seq_len(min(8, .N))],
      title = sprintf("The built-up areas holding most, day %d", dd),
      subtitle = "one connected urban/suburban patch per bar - the day with the most in town",
      unit_label = unname(vunit[head_variant]))

    g <- wrap_plots(list(wrap_plots(maps, nrow = 1, guides = "collect"),
                         (p_share | p_mass | p_patch)),
                    ncol = 1, heights = c(1, 0.8)) +
      plot_annotation(
        title = sprintf("%s - how soon is the virus in a built-up area?", cs$site),
        subtitle = sprintf(paste0(
          "maps: variant %s, the whole community of one pixel at %.4f, %.4f (red cross, ",
          "day 1) - %d species in, %d left out | %s | suitability set %s, month %02d\n",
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
    ggsave(f, g, width = max(16, 3.4 * length(maps) + 2.4), height = 10.5,
           dpi = 150, bg = "white", limitsize = FALSE)
    message("  saved: ", f)
  }, error = function(e)
    warning("the figure for ", cs$site, " could not be drawn (",
            conditionMessage(e), ") - the tables are written"))
  gc(verbose = FALSE)
}

cat("\nwritten to ", out_dir, "\n", sep = "")
