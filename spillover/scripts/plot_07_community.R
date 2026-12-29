###############################################################################
### plot_07 - THE COMMUNITY FIGURE of 07, and nothing else
### Authors: Anne K Scharf
###
### Summary:
###   The per-site figure that 07_community_spread.R used to draw itself: one
###   row per variant, the days across, plus variant 5 again zoomed to the box
###   holding 99 % of it.
###
###   SPLIT OUT OF 07 ON 2026-12-29 (Anne Scharf: "take out the plots produced
###   by 07 into an extra script so avoid any mixing up. these should be
###   separate things"). 07 now computes and writes rasters and tables; this
###   script reads them and draws. Nothing here computes a surface, opens a
###   suitability map or touches a kernel, and nothing here writes a table -
###   it writes .png files and nothing else. 07's `redraw` switch is gone with
###   the split: redrawing IS this script.
###
###   WHY THE SEPARATION IS WORTH A FILE. The community run is hours and the
###   figure is seconds, and the two were in one script with a switch between
###   them, so a wrong switch either paid for the chain again or quietly drew
###   nothing. They also fail for different reasons and are edited by different
###   people on different days: plotting is iterated on, the chain is not.
###
###   IT DESCRIBES THE RUN, NOT TODAY'S SETTINGS. Every number in the caption -
###   the pixel, the date, the suitability set and month, how many species were
###   in and how many were left out - is read from `community_stats.csv`, which
###   07 wrote beside the rasters. So a figure drawn today of a run from last
###   week says last week's settings, even if 00_settings.R has moved since.
###   The one thing not read from there is the colour scale, which is fixed in
###   00_kernel_functions.R and deliberately the same in every figure.
###
###   Input:  spillover/results/community/community_stats.csv
###           spillover/results/community/{Site}__{pixel}/{variant}_prob_day{d}.tif
###           spillover/data/europe/Europe.gpkg   (the land outline)
###   Output: spillover/results/community/{Site}_community.png
###
###   Options:
###     --sites=Donana,Haringvliet   only these sites. Default: every site that
###                                  has rows in community_stats.csv
###     --variants=kernel_hsm_viremia_abund
###                                  only these variant rows. Default: every
###                                  variant the run computed, in the canonical
###                                  order. A variant that 07 did not compute
###                                  is simply not there to draw, and is named
###                                  as missing rather than left silent
###     --dpi=150                    raster resolution of the .png
###
###   HPC: no. Seconds a site, and it draws - it needs a graphics device, not a
###   cluster.
###
### Run from the project folder (E4W/), after 07:
###   Rscript spillover/scripts/plot_07_community.R
###   Rscript spillover/scripts/plot_07_community.R --sites=Donana
###   Rscript spillover/scripts/plot_07_community.R --variants=kernel_hsm_viremia_abund
###############################################################################

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
  library(terra)
  library(tidyterra)
})

# prob_lims_community, scale_fill_prob(), prob_fill_name(), hdr_window() and
# fit_aspect() - the shared drawing furniture, so that 06, 07 and this script
# cannot drift apart in their colours.
source(file.path("spillover", "scripts", "00_settings.R"))
source(file.path("spillover", "scripts", "00_kernel_functions.R"))

out_dir     <- file.path("spillover", "results", "community")
stats_file  <- file.path(out_dir, "community_stats.csv")
eu_file     <- file.path("spillover", "data", "europe", "Europe.gpkg")

.args <- commandArgs(trailingOnly = TRUE)
.arg  <- function(name, default) {
  hit <- grep(sprintf("^--%s=", name), .args, value = TRUE)
  if (length(hit)) sub(sprintf("^--%s=", name), "", hit[length(hit)]) else default
}
only_sites <- .arg("sites", NA_character_)
only_vars  <- .arg("variants", NA_character_)
dpi        <- as.numeric(.arg("dpi", "150"))
if (!is.na(only_sites)) only_sites <- trimws(strsplit(only_sites, ",")[[1]])
if (!is.na(only_vars))  only_vars  <- trimws(strsplit(only_vars,  ",")[[1]])

# THE CANONICAL ORDER AND THE TWO FLAGS, the same table as 07's. Only the rows
# a run actually produced are drawn; the order is this one, never the order the
# rows happen to sit in the table.
variants_all <- data.table(
  variant = c("kernel", "kernel_hsm", "kernel_viremia", "kernel_hsm_viremia",
              "kernel_hsm_viremia_abund"),
  use_epi = c(FALSE,    FALSE,        TRUE,             TRUE,  TRUE))
vlab <- c(kernel = "1 kernel", kernel_hsm = "2 + habitat",
          kernel_viremia = "3 + viraemia", kernel_hsm_viremia = "4 + both",
          kernel_hsm_viremia_abund = "5 + abundance")

tag  <- function(x) gsub("[^A-Za-z0-9]+", "_", x)
stag <- function(lon, lat) sprintf("p%+06.0f_%+06.0f", lon * 10000, lat * 10000)

#-------------------------------------------------------------------------------
# what 07 left behind

if (!file.exists(stats_file))
  stop("nothing to draw: ", stats_file, " does not exist.\n",
       "  Run 07_community_spread.R first - this script only draws.")
st <- fread(stats_file, colClasses = c(date = "character", week_from_05 = "character"))
if (!is.na(only_sites[1])) {
  miss <- setdiff(only_sites, unique(st$site))
  if (length(miss))
    stop("no rows for: ", paste(miss, collapse = ", "), " in ", stats_file,
         "\n  computed sites are: ", paste(unique(st$site), collapse = ", "))
  st <- st[site %in% only_sites]
}
if (!nrow(st)) stop("no rows to draw in ", stats_file)

eu <- if (file.exists(eu_file)) vect(eu_file) else NULL
if (is.null(eu)) message("no ", eu_file, " - the maps are drawn without the land outline")

cat(sprintf("drawing %d site(s) from %s\n", uniqueN(st$site), stats_file))

#-------------------------------------------------------------------------------
# the furniture
#
# ONE FIXED colour scale over everything this script draws
# (prob_lims_community, 2026-12-27). It is NOT 06's range: a community sum is
# spread over millions of cells and never reaches as far down as one species'
# faintest day, so it gets a shallower floor. Only the WINDOW comes from the
# data.

common <- function(rl) {
  rl <- Filter(Negate(is.null), rl)
  if (!length(rl)) return(NULL)
  win <- ext(rl[[1]]); for (r in rl) win <- union(win, ext(r))
  list(win = win, lims = prob_lims_community)
}

panel <- function(r, title, lims, win, mark_start = FALSE, centre = NULL,
                  bar_name) {
  # log10 of the surface, not the surface: prob_lims() returns limits in log10
  # space (it is a scale of "1 in 10^k cells"), so a raw raster paints every
  # cell at the top of the scale and the map comes out solid black.
  p <- ggplot() +
    geom_spatraster(data = log10(ifel(r <= 0, NA, r)), maxcell = 2.5e5) +
    scale_fill_prob(lims = lims, name = bar_name)
  if (!is.null(eu))
    p <- p + geom_spatvector(data = eu, fill = NA, colour = "grey45", linewidth = 0.15)
  if (mark_start && !is.null(centre))
    p <- p + annotate("point", x = centre[1], y = centre[2], shape = 3,
                      size = 1.6, colour = "red")
  p + ggspatial::annotation_scale(location = "bl", width_hint = 0.33,
                                  style = "ticks", height = unit(0.1, "cm"),
                                  text_cex = 0.45, line_width = 0.4,
                                  text_col = "grey20", line_col = "grey20") +
    coord_sf(xlim = c(xmin(win), xmax(win)), ylim = c(ymin(win), ymax(win)),
             expand = FALSE) +
    labs(title = title, x = NULL, y = NULL) +
    theme_void(base_size = 12) +
    theme(plot.title = element_text(size = 11.5, hjust = 0.5),
          legend.title = element_text(size = 11),
          legend.text = element_text(size = 10),
          legend.key.width = unit(0.4, "cm"),
          legend.key.height = unit(0.75, "cm"))
}

#-------------------------------------------------------------------------------
# one figure per site

for (s in unique(st$site)) {
  sst  <- st[site == s]
  cs0  <- sst[1]                       # the run's own settings, not today's
  site_dir <- file.path(out_dir, sprintf("%s__%s", tag(s), stag(cs0$lon, cs0$lat)))
  if (!dir.exists(site_dir)) {
    warning("no raster folder for ", s, " (", site_dir, ") - skipped")
    next
  }
  nd <- max(sst$day)

  # the variants this run produced, in the canonical order
  have <- variants_all[variant %in% unique(sst$variant)]
  if (!is.na(only_vars[1])) {
    miss <- setdiff(only_vars, have$variant)
    if (length(miss))
      message("  ", s, ": not computed by this run, so not drawn: ",
              paste(miss, collapse = ", "))
    have <- have[variant %in% only_vars]
  }
  if (!nrow(have)) { warning("no variants to draw for ", s); next }

  # THE BAR IS NAMED FOR THE ROWS THAT ARE DRAWN (2026-12-29): rows without a
  # viraemic weight answer "where could any bird of this community be", the
  # weighted ones "where could the virus be", and a figure may hold either or
  # both.
  bar_name <- paste0(
    if (any(!have$use_epi))
      paste0(if (any(have$use_epi)) "unweighted rows: " else "",
             prob_fill_name(what = "a bird of this community being"),
             if (any(have$use_epi)) "\n" else "") else "",
    if (any(have$use_epi))
      paste0(if (any(!have$use_epi)) "viraemic rows: " else "",
             prob_fill_name()) else "")

  # A day on which nobody is infectious has an all-zero file, written on the
  # same grid; log10() turns those zeros into NA, so the panel comes out as an
  # empty map exactly the size of its neighbours - the honest picture of
  # "nobody is infectious yet" (2026-12-27), and better than a hole.
  day_r <- lapply(have$variant, function(vr)
    lapply(seq_len(nd), function(d) {
      f <- file.path(site_dir, sprintf("%s_prob_day%d.tif", vr, d))
      if (file.exists(f)) rast(f) else NULL
    }))
  names(day_r) <- have$variant
  cm <- common(unlist(day_r, recursive = FALSE))
  if (is.null(cm)) {
    warning("no _prob_ rasters in ", site_dir, " - nothing drawn for ", s)
    next
  }

  # the zoom row is variant 5's, and exists only when variant 5 is drawn
  zoom_win <- if (is.null(day_r$kernel_hsm_viremia_abund)) NULL else
    fit_aspect(hdr_window(day_r$kernel_hsm_viremia_abund, 0.99), cm$win)

  row_of <- function(vr, win, lab) {
    rl <- day_r[[vr]]
    if (!length(Filter(Negate(is.null), rl)) || is.null(win)) return(NULL)
    ps <- lapply(seq_len(nd), function(d) {
      if (is.null(rl[[d]])) return(NULL)
      n_i <- sst[day == d, n_infectious[1]]
      panel(rl[[d]], paste0(if (d == 1) paste0(lab, " - ") else "",
                            sprintf("Day %d", d),
                            if (vr %in% have[use_epi == TRUE, variant])
                              sprintf("\n%d of %d species infectious",
                                      n_i, sst$n_species[1]) else ""),
            cm$lims, win, mark_start = (d == 1), centre = c(cs0$lon, cs0$lat),
            bar_name = bar_name)
    })
    ps <- Filter(Negate(is.null), ps)
    if (!length(ps)) return(NULL)
    wrap_plots(ps, nrow = 1)
  }

  rows <- lapply(have$variant, function(vr) row_of(vr, cm$win, vlab[[vr]]))
  names(rows) <- have$variant
  if (!is.null(zoom_win))
    rows[["zoom"]] <- row_of("kernel_hsm_viremia_abund", zoom_win,
                             "+ abundance,\nzoomed to the 99 %")
  rows <- Filter(Negate(is.null), rows)
  if (!length(rows)) { warning("nothing drawable for ", s); next }

  g <- wrap_plots(rows, ncol = 1, guides = "collect") +
    plot_annotation(
      title = sprintf("%s - the whole community of the start pixel, day by day", s),
      # THE CAPTION DESCRIBES THE ROWS THAT ARE THERE (2026-12-29) and the run
      # that made them: a figure that counts rows nobody can see, or quotes a
      # setting the run did not use, is worse than no caption.
      subtitle = sprintf(paste0(
        "%d species at one pixel (%.4f, %.4f), %s | suitability set %s, month %02d",
        " | %d species left out (see community_species_dropped.csv)\n",
        "%s\n",
        "each cell is 1 - prod over species of (1 - chance that species has an infectious ",
        "bird here): a PROBABILITY, not a share of the day, so every row shares ONE bar\n",
        "exact if the species are independent of one another; the intensity I is left out ",
        "of it (a viral load is not a count) and lives in the _abs_ rasters instead\n",
        "that bar is FIXED and is this script's own: every site's community figure carries ",
        "the same colours, but 06's single-species figures run on a different range\n",
        "%sEvery panel of a site is on ",
        "the same grid: an empty map means nobody is infectious that day, not no data."),
        cs0$n_species, cs0$lon, cs0$lat, cs0$date, cs0$hsm_set, cs0$hsm_month,
        cs0$n_dropped,
        sprintf("every species flies all %d days%s", nd,
                if (any(!have$use_epi) && any(have$use_epi))
                  "; the unweighted rows weight them all alike, the viraemic rows drop a species as its viraemic weight falls to 0"
                else if (any(have$use_epi))
                  "; a species leaves a row as its viraemic weight falls to 0"
                else "; every species is weighted alike here - no viraemic weight is applied"),
        if ("kernel_hsm_viremia_abund" %in% have$variant)
          "the last row is the one above it again, in the box holding 99 % of it. " else ""),
      theme = theme(plot.title = element_text(face = "bold", size = 15),
                    plot.subtitle = element_text(size = 10.5)))

  f <- file.path(out_dir, sprintf("%s_community.png", tag(s)))
  ggsave(f, g, width = 3.1 * nd + 1.4, height = 3.2 * length(rows) + 1.4,
         dpi = dpi, limitsize = FALSE)
  message("  saved: ", f)
}

cat("done - figures only; no table was written and nothing was computed\n")
