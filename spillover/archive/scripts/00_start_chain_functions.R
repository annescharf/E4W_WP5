### E4Warning
### Spillover
### SHARED FUNCTIONS for the two "what does the KERNEL ALONE do to a start
### surface?" checks:
###   check_10_start_point.R    - the start surface is ONE PIXEL
###   check_11_start_wetland.R  - the start surface is ONE WETLAND (a contiguous
###                               patch of check_8), or, with --whole-site, every
###                               wet cell of the Ramsar site, which is what 07
###                               actually convolves
### Authors: Anne K Scharf
###
### NOT A PIPELINE STEP, and nothing downstream reads any of it.
###
### Why a shared file: until 2026-12-23 both start surfaces were two rows of one
### figure in `check_10_point_vs_wetland.R`. The user asked for one script per
### start surface (2026-12-23). Two scripts that each carried their own copy of
### the chain, the statistics and the figures would drift apart within a week and
### the comparison - which is the whole point of the exercise - would quietly
### stop being a comparison. So everything that must be IDENTICAL between the two
### lives here, and each script only says what its start surface is.
###
### What is identical, and therefore here: the kernel-only day (no habitat), the
### containment contours and the quantiles behind them, the maps, the zoom row,
### the per-day start figure and the curves.
###
### NO HABITAT SUITABILITY anywhere in this file (user, 2026-12-23). The chain is
### the kernel and nothing else - no suitability weighting, no suitability mask,
### and therefore no land mask either: probability spreads over sea and outside
### the species' range exactly as the fitted kernel says it should. These
### surfaces are NOT the model's and must not be read as a result; 07's own are
### narrower and follow the coast. The point is that anything 07 adds on top can
### then be attributed to the habitat.
###
### Sourced after 00_settings.R and 00_kernel_functions.R, whose objects it uses
### (min_p, L_km, R_earth_km, kernel_radius(), kernel_stay(), kernel_matrix(),
### conv_fft(), prob_lims(), scale_fill_prob(), prob_fill_name(), day_date(),
### tail_rule_label(), eu_file).

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
  library(terra)
  library(tidyterra)
})

#-------------------------------------------------------------------------------
# 1. the shares that are drawn and measured
#-------------------------------------------------------------------------------
# The three containment contours on every map, and the share the zoom row cuts
# to (user, 2026-12-23: "plots with the 50%, 90% and 99% contours, and also
# zoomed in to the 90% (also showing the 50%)"). Until that day the middle
# contour was 95 %; 90 % replaces it so that the ring on the map, the window of
# the zoom row and the `dist_q90_km` column are all the same number.
contour_qs  <- c(0.5, 0.9, 0.99)
contour_lty <- c("solid", "dashed", "dotted")   # 50 solid, 90 dashed, 99 dotted
contour_lwd <- c(0.45, 0.35, 0.3)
zoom_q      <- 0.9
# The surface is drawn SEMI-TRANSPARENT (user, 2026-12-23: "make the kernels a
# bit transparent so the country border can still be seen"). Without a habitat
# these surfaces cover whole countries, and an opaque fill hides the coast and
# the borders, which are the only landmarks a panel has. The land outline is
# also drawn again ON TOP of the raster, thin and grey, so that it survives even
# where the fill is dark.
raster_alpha <- 0.72
# measured for every day and kept in the table, whether drawn or not: 95 % is
# still there so that runs made before 2026-12-23 stay comparable with later ones
stat_qs <- c(0.5, 0.9, 0.95, 0.99)

#-------------------------------------------------------------------------------
# 2. one day of the chain, WITHOUT the habitat
#-------------------------------------------------------------------------------
# conv_day() of 00_kernel_functions.R cannot do this: with weight = FALSE it
# still MASKS the result with the suitability raster (`mask(P_r, suit)`), so the
# species' range polygon and the coastline would still shape the surface and the
# mass that fell outside them would still be renormalised inward. "Kernel only"
# therefore needs its own step, and this is it - the same four operations as
# conv_day minus everything suitability does:
#   convolve on the grid grown by the kernel half-width (conv_fft, as 07),
#   normalise to 1, drop cells below min_p, trim, normalise again.
# Probability that lands on sea or off the map is KEPT, which is the whole point;
# what the kernel window cuts off is reported as mass_in_window, as in 07.
conv_day_kernel <- function(W, K, rs, min_prob = min_p) {
  h_r <- (nrow(K) - 1) / 2
  h_c <- (ncol(K) - 1) / 2
  A <- as.matrix(W, wide = TRUE)
  A[is.na(A)] <- 0
  e <- ext(W)
  dest <- ext(e$xmin - h_c * rs[1], e$xmax + h_c * rs[1],
              e$ymin - h_r * rs[2], e$ymax + h_r * rs[2])
  P <- conv_fft(A = A, K = K)
  mass_in_window <- sum(P)
  P_r <- rast(P, crs = crs(W), extent = dest)
  wsum <- global(x = P_r, fun = "sum", na.rm = TRUE)[[1]]
  if (!is.finite(wsum) || wsum <= 0) return(NULL)
  Wn <- P_r / wsum
  Wn[Wn < min_prob] <- NA
  kept <- global(x = Wn, fun = "sum", na.rm = TRUE)[[1]]
  if (!is.finite(kept) || kept <= 0) return(NULL)
  Wn <- trim(Wn)
  Wn <- Wn / global(x = Wn, fun = "sum", na.rm = TRUE)[[1]]
  list(W = Wn, mass_in_window = mass_in_window, mass_below_min_p = 1 - kept)
}

#-------------------------------------------------------------------------------
# 3. how far the probability has got
#-------------------------------------------------------------------------------
# Distances are measured from the single coordinate given with --start=, in BOTH
# scripts, so that the point run and the wetland run answer the same question:
# 07 measures from the nearest start cell, which for a wetland start would be a
# different reference and would flatter it. The distance to the nearest cell of
# the start surface is carried alongside (`near_q*`) for the wetland run.
.dist_cache <- new.env(parent = emptyenv())
dist_to <- function(W, pts, key_prefix) {
  key <- paste(c(key_prefix, as.vector(ext(W)), res(W), dim(W)[1:2]), collapse = "_")
  hit <- .dist_cache[[key]]
  if (!is.null(hit)) return(hit)
  s_r <- rast(W)
  cl  <- cellFromXY(object = s_r, xy = pts)
  cl  <- cl[!is.na(cl)]
  if (!length(cl)) stop("no reference cell on the day's grid - cannot measure distance")
  s_r[cl] <- 1
  out <- values(distance(s_r), mat = FALSE) / 1000
  .dist_cache[[key]] <- out
  out
}
dist_cache_clear <- function()
  rm(list = ls(envir = .dist_cache), envir = .dist_cache)

# Two different quantities, and they must not be confused:
#   dist_q*  - the radius holding that share, cells ranked by DISTANCE
#   area*    - the smallest AREA holding that share, cells ranked by PROBABILITY
# The contours on the maps are the second (a highest-density region, as fig 1 of
# 12 draws it); the subtitles quote the first, because "90 % within 12 km" is
# what can be said in words.
spread_stats <- function(W, pts_point, pts_start = NULL) {
  v  <- values(W, mat = FALSE)
  ok <- which(!is.na(v) & v > 0)
  q  <- function(d) {
    o  <- order(d)
    cm <- cumsum(v[ok][o])
    vapply(stat_qs, function(qq) d[o][which(cm >= qq)[1]], numeric(1))
  }
  dq <- q(dist_to(W, pts_point, "point")[ok])
  dn <- if (is.null(pts_start)) rep(NA_real_, length(stat_qs)) else
    q(dist_to(W, pts_start, "start")[ok])
  ca  <- cellSize(W, unit = "km")[ok][[1]]
  o2  <- order(v[ok], decreasing = TRUE)
  cm2 <- cumsum(v[ok][o2])
  aq  <- vapply(stat_qs, function(qq)
    sum(ca[o2][seq_len(which(cm2 >= qq)[1])]), numeric(1))
  data.table(dist_q50_km = dq[1], dist_q90_km = dq[2], dist_q95_km = dq[3],
             dist_q99_km = dq[4],
             near_q50_km = dn[1], near_q90_km = dn[2], near_q95_km = dn[3],
             near_q99_km = dn[4],
             area50_km2 = aq[1], area90_km2 = aq[2], area95_km2 = aq[3],
             area99_km2 = aq[4], n_cells = length(ok))
}

# distances span four orders of magnitude between the cases, so the label
# carries its own precision: a compact species must not read "0 km" on every panel
km_lab <- function(x)
  if (!is.finite(x)) "NA" else
    # a high-fidelity species keeps half its mass in the cell it started in, and
    # "50 % within 0 m" reads like a missing number rather than a result
    if (x <= 0) "the start cell" else
    if (x < 1) sprintf("%.0f m", 1000 * x) else
      if (x < 10) sprintf("%.1f km", x) else sprintf("%.0f km", x)

#-------------------------------------------------------------------------------
# 4. the containment contours
#-------------------------------------------------------------------------------
# The smallest area holding `q` of the day's probability - the map form of the
# table's area* columns. `total` is the mass the share is taken of: it must be
# the whole day's sum even when the panel shows a window, or "50 %" silently
# becomes 50 % of what is on screen (12 makes the same point).
hdr_polys <- function(r, qs, total = NULL) {
  # The long-step cases run to grids of 11 million cells, where polygonising
  # three rings per panel off the full raster is what kills the figure (the
  # 2026-12-23 run died there with no error, mid-species). Summing cells into
  # coarser ones keeps the MASS exact - only the ring becomes blockier, and at a
  # panel nine centimetres wide holding 350 km that is invisible. The coarsening
  # and the sort happen ONCE per day, not once per ring.
  if (ncell(r) > 2.5e5) {
    fac <- ceiling(sqrt(ncell(r) / 2.5e5))
    r <- aggregate(r, fact = fac, fun = "sum", na.rm = TRUE)
  }
  v  <- values(r, mat = FALSE)
  ok <- !is.na(v) & v > 0
  if (!any(ok)) return(vector("list", length(qs)))
  sv  <- sort(v[ok], decreasing = TRUE)
  tot <- if (is.null(total)) sum(sv) else total
  cs  <- cumsum(sv) / tot
  out <- lapply(qs, function(q) {
    i <- which(cs >= q)[1]
    if (is.na(i)) return(NULL)          # the raster does not hold q of the day
    m <- r >= sv[i]
    m[m < 1] <- NA
    pp <- as.polygons(m, dissolve = TRUE)
    if (!nrow(pp)) NULL else pp
  })
  rm(v, ok, sv, cs, r); gc(verbose = FALSE)
  out
}

#-------------------------------------------------------------------------------
# 5. the chain itself
#-------------------------------------------------------------------------------
# One species at a time, from ONE start surface, for that species' own number of
# days. The two-level day is 07's and is the reason this script exists in the
# form it does:
#
#   roost_d = roost_{d-1} * K_roost     <- where the bird SLEEPS on night d
#   reach_d = roost_d     * K_move      <- where it can GET TO during day d
#
# and the next day starts from roost_d, NOT from reach_d. The reach surface is a
# read-out: it is what the maps show, and it is a dead end - nothing is ever
# convolved from it. That is exactly the question the per-day start figure
# answers (user, 2026-12-23: "if in day 1 the starting point is one pixel, where
# is the starting point on day 2, and 3 and so on?"), and it is why BOTH
# surfaces are written to disk.
#
# `ras_file(sp, kind, dd)` is supplied by the calling script; kind is one of
# "start" (the day-0 surface), "roost" or "reach".
run_chain <- function(cases, days_sp, start, template, rs, dx_km, dy_km, st,
                      ras_file, start_centre, measure_near = FALSE,
                      mode_name = "point") {
  pts_point <- matrix(start_centre, ncol = 2)
  pts_start <- as.matrix(start$cells[, .(lon, lat)])
  rbindlist(lapply(seq_len(nrow(cases)), function(i) {
    sp     <- cases$species[i]
    k      <- cases$kernel[i]
    p      <- parse_pars(cases$parameters[i])
    # No suitability map is opened, and no species is skipped for not having
    # one: without the habitat every species with a kernel can be dispersed
    # from anywhere, including the species 07 drops for an undefined range here
    # (user, 2026-12-23). check_9 still picks its four under the rules of a real
    # run, so the four are the four of every other exercise.
    radius_km <- kernel_radius(sp = sp, kernel = k, p = p, L = L_km,
                               dx_km = dx_km, st = st)
    stay    <- kernel_stay(sp = sp, st = st)
    K_roost <- kernel_matrix(kernel = k, p = p, L = L_km, radius_km = radius_km,
                             dx_km = dx_km, dy_km = dy_km, stay = stay)
    # K_move is K_roost without the point mass, recovered algebraically - exactly
    # as 07 does it, and for the same reason (a second kernel build of a 1000 km
    # window costs more than the whole figure)
    K_move <- K_roost
    if (stay > 0) {
      ctr_r <- (nrow(K_move) + 1) / 2
      ctr_c <- (ncol(K_move) + 1) / 2
      K_move[ctr_r, ctr_c] <- K_move[ctr_r, ctr_c] - stay
      K_move <- pmax(K_move, 0) / (1 - stay)
    }
    nd <- days_sp[[sp]]
    cat(sprintf("\n%s: window %.1f km, kernel %d x %d cells, stay %.3f, %d days\n",
                sp, radius_km, nrow(K_roost), ncol(K_roost), stay, nd))

    # day 0: the start surface itself, written like any other day because it is
    # the only thing that differs between the two scripts
    writeRaster(start$W, ras_file(sp, "start", 0), overwrite = TRUE)
    R   <- start$W
    out <- vector("list", nd)
    for (dd in seq_len(nd)) {
      t0 <- Sys.time()
      o <- conv_day_kernel(W = R, K = K_roost, rs = rs)
      if (is.null(o)) {
        warning("nothing left above min_p for ", sp, " on day ", dd,
                " - the rest of this species is dropped")
        return(rbindlist(out[seq_len(dd - 1)]))
      }
      R <- o$W
      names(R) <- sprintf("roost_day%d", dd)
      # the roost surface IS the next day's start, so it is kept
      writeRaster(R, ras_file(sp, "roost", dd), overwrite = TRUE)
      e <- conv_day_kernel(W = R, K = K_move, rs = rs)
      if (is.null(e)) {
        warning("nothing left above min_p for ", sp, " on day ", dd,
                " (reach step) - the rest of this species is dropped")
        return(rbindlist(out[seq_len(dd - 1)]))
      }
      W <- e$W
      names(W) <- sprintf("day%d", dd)
      writeRaster(W, ras_file(sp, "reach", dd), overwrite = TRUE)
      rst <- spread_stats(R, pts_point, if (measure_near) pts_start else NULL)
      out[[dd]] <- data.table(
        species = sp, case = cases$case[i], kernel = k, start = mode_name, day = dd,
        n_days_species = nd,
        spread_stats(W, pts_point, if (measure_near) pts_start else NULL),
        roost_q50_km = rst$dist_q50_km, roost_q90_km = rst$dist_q90_km,
        roost_q95_km = rst$dist_q95_km, roost_q99_km = rst$dist_q99_km,
        roost_area50_km2 = rst$area50_km2, roost_area90_km2 = rst$area90_km2,
        roost_cells = rst$n_cells,
        tail_cut_km = radius_km, stay_share = stay,
        # the habitat is out of these scripts (2026-12-23): the column stays,
        # with the value that says so, rather than disappearing from the table
        suitability = "none (kernel only)",
        start_cells = start$n_cells, start_area_km2 = start$area_km2,
        start_patch = start$patch,
        mass_in_kernel_window = e$mass_in_window,
        share_below_min_p = e$mass_below_min_p,
        grid = paste(dim(W)[1:2], collapse = "x"),
        seconds = round(as.numeric(difftime(Sys.time(), t0, units = "secs")), 1))
      cat(sprintf("  day %d: reach 50 %% %7.1f km, 90 %% %7.1f km, 99 %% %7.1f km | roost 90 %% %7.1f km | grid %s (%.0f s)\n",
                  dd, out[[dd]]$dist_q50_km, out[[dd]]$dist_q90_km,
                  out[[dd]]$dist_q99_km, out[[dd]]$roost_q90_km,
                  out[[dd]]$grid, out[[dd]]$seconds))
      rm(W, o, e); gc(verbose = FALSE)
    }
    dist_cache_clear()
    rbindlist(out)
  }))
}

#-------------------------------------------------------------------------------
# 6. one map panel
#-------------------------------------------------------------------------------
# cfg carries what every panel of a run needs and never changes within it:
#   land, start_pt (the red marker), start_cells_v (cyan, NULL for a point start),
#   lims (the colour scale), rs
# `cell_poly`: the outline of the cells that carry the surface, drawn on top.
# A start surface of ONE cell is two pixels wide on a 50 km window, so without
# an outline the "start" panel looks empty and broken (user, 2026-12-23: "I do
# not understand the plots"). The outline makes it a visible square.
# `ring`: one more outline, in another colour - used to put the day's REACH
# 90 % region on top of the ROOST surface it came from, which is the only place
# in the figure where "one excursion wider" is actually visible (2026-12-23).
chain_panel <- function(cfg, r, win_use, title, subtitle, polys = NULL,
                        zoom = FALSE, draw_raster = TRUE, cell_poly = NULL,
                        lims = NULL, ring = NULL, ring_colour = "cyan2") {
  if (is.null(lims)) lims <- cfg$lims
  g <- ggplot() +
    geom_spatvector(data = crop(cfg$land, win_use), fill = "grey95",
                    colour = "grey70", linewidth = 0.2)
  # A start surface of ONE cell with probability 1 is both invisible at this
  # extent and the top of the colour scale: it is drawn as the red marker alone
  # and the panel says what it is.
  if (!is.null(r) && draw_raster)
    g <- g + geom_spatraster(data = log10(r), maxcell = 4e5, alpha = raster_alpha) +
      scale_fill_prob(lims, name = prob_fill_name(what = "this species")) +
      geom_spatvector(data = crop(cfg$land, win_use), fill = NA, colour = "grey35",
                      linewidth = 0.18)
  if (!is.null(cell_poly))
    g <- g + geom_spatvector(data = cell_poly, fill = "grey20", colour = "black",
                             linewidth = 0.5)
  if (!is.null(polys))
    for (j in seq_along(contour_qs)) {
      pg <- polys[[j]]
      if (!is.null(pg))
        g <- g + geom_spatvector(data = pg, fill = NA, colour = "white",
                                 linewidth = contour_lwd[j], linetype = contour_lty[j])
    }
  if (!is.null(ring))
    g <- g + geom_spatvector(data = ring, fill = NA, colour = ring_colour,
                             linewidth = 0.5, linetype = "dashed")
  if (!is.null(cfg$start_cells_v))
    g <- g + geom_spatvector(data = cfg$start_cells_v, colour = "cyan3", size = 0.15)
  g +
    geom_spatvector(data = cfg$start_pt, colour = "red", size = 1.1) +
    coord_sf(xlim = c(xmin(win_use), xmax(win_use)),
             ylim = c(ymin(win_use), ymax(win_use)), expand = FALSE) +
    labs(title = title, subtitle = subtitle, x = NULL, y = NULL) +
    theme_minimal(base_size = 10) +
    theme(plot.title = element_text(face = if (zoom) "plain" else "bold"),
          plot.subtitle = element_text(size = 8,
                                       colour = if (zoom) "grey10" else "grey30"),
          axis.text = element_text(size = 6),
          panel.grid = element_blank())
}

# a row of panels with its own label down the left
chain_row <- function(panels, label) {
  lab <- wrap_elements(grid::textGrob(label, rot = 90,
                                      gp = grid::gpar(fontsize = 10, fontface = "bold")))
  # the colour scale is the same in every row, so the legend travels up to the
  # figure and is drawn once (guides = "auto" here, "collect" at the top)
  (lab | wrap_plots(panels, nrow = 1, guides = "auto")) +
    plot_layout(widths = c(0.05, 1))
}

# the outline of the cells a surface occupies, for a start surface too small to
# see (one 1 km cell on a 50 km window). NULL when there is nothing to draw.
cell_outline <- function(r) {
  if (is.null(r)) return(NULL)
  v <- try(as.polygons(ifel(!is.na(r), 1, NA), dissolve = TRUE), silent = TRUE)
  if (inherits(v, "try-error") || !nrow(v)) NULL else v
}

# the window of a day's own zoom: its `zoom_q` region, padded, never smaller
# than a few cells (a species that mostly stays put has a 90 % region of one cell)
zoom_window <- function(r, rs, q = zoom_q) {
  zr <- hdr_polys(r = r, qs = q,
                  total = global(r, fun = "sum", na.rm = TRUE)[[1]])[[1]]
  w   <- if (is.null(zr)) ext(trim(r)) else ext(zr)
  pad <- max(0.08 * max(xmax(w) - xmin(w), ymax(w) - ymin(w)), 2 * max(rs))
  ext(xmin(w) - pad, xmax(w) + pad, ymin(w) - pad, ymax(w) + pad)
}

#-------------------------------------------------------------------------------
# 7. the two figures of a species
#-------------------------------------------------------------------------------
# What the subtitle of the whole figure says about what this is and is not. Both
# scripts say the same thing, because it is true of both.
chain_caveat <- function()
  paste0(
    "NO HABITAT SUITABILITY, and therefore no land mask: this is what the dispersal kernel alone does to the start surface, so that whatever 07 adds can be attributed to the habitat.\n",
    "It is NOT the model's surface - 07's is narrower and follows the coast - and probability sitting on the sea here means only that the kernel put it there.\n",
    "Day n is where a bird could BE on that day, not where it has been up to then: the chain carries the history, the panel does not. The surface is a reachability\n",
    "envelope - the fitted distance is an excursion radius from the night roost, not a displacement - so it is an upper bound on where the virus could have got to.\n")

# ---- 7a. the maps: one row on a shared window, one row zoomed to 90 % ---------
chain_maps_figure <- function(cfg, sp, sti, cases_all) {
  nd <- max(sti$day)
  rd <- lapply(0:nd, function(dd) {          # the REACH surface of each day
    f <- cfg$ras_file(sp, if (dd == 0) "start" else "reach", dd)
    if (file.exists(f)) rast(f) else NULL
  })
  if (is.null(rd[[length(rd)]])) return(invisible(NULL))
  # one window and one colour scale for every row, so the rows ARE the
  # comparison. Day 0 is left out of the scale - a start surface of one cell has
  # probability 1 in it and would own the whole palette.
  win  <- ext(rd[[length(rd)]])
  allv <- unlist(lapply(rd[-1], function(r) {
    v <- values(r, mat = FALSE); v[!is.na(v) & v > 0] }))
  cfg$lims <- prob_lims(allv)
  # the contours of a day, computed ONCE on the full surface and reused by the
  # shared-window row and the zoom row, so the two rows cannot disagree
  polys <- lapply(0:nd, function(dd)
    if (dd == 0 || is.null(rd[[dd + 1]])) NULL else
      hdr_polys(r = rd[[dd + 1]], qs = contour_qs,
                total = global(rd[[dd + 1]], fun = "sum", na.rm = TRUE)[[1]]))

  day_title <- function(dd) if (dd == 0) "Day 0 - the start" else
    sprintf("Day %d  \u00b7  %s", dd, format(day_date(dd), "%d %b"))
  day_sub <- function(dd) {
    if (dd == 0) return(cfg$start_subtitle)
    s <- sti[day == dd]
    # on two lines: on one it runs past the panel and collides with the next
    # day's subtitle
    sprintf("50 %% within %s  \u00b7  90 %% within %s\n99 %% within %s",
            km_lab(s$dist_q50_km), km_lab(s$dist_q90_km), km_lab(s$dist_q99_km))
  }

  row_fixed <- chain_row(lapply(0:nd, function(dd)
    chain_panel(cfg, rd[[dd + 1]], win, day_title(dd), day_sub(dd),
                polys = polys[[dd + 1]],
                draw_raster = !(dd == 0 && cfg$mode == "point"))),
    cfg$mode_label)

  # The row above shares one window across all days, which is what makes the
  # days comparable and is also what makes day 1 a dot in the middle of it. The
  # zoom row gives every day its own window, cut to its 90 % region, so the shape
  # of the early days can be seen at all (user, 2026-12-23). The 50 % contour is
  # inside that window by construction, the 99 % one is outside it.
  row_zoom <- chain_row(lapply(0:nd, function(dd) {
    r <- rd[[dd + 1]]
    if (dd == 0 || is.null(r))
      return(chain_panel(cfg, r, win, day_title(dd), day_sub(dd),
                         draw_raster = !(dd == 0 && cfg$mode == "point")))
    chain_panel(cfg, r, zoom_window(r, cfg$rs), day_title(dd),
                sprintf("zoom: the 90 %% region\n50 %% within %s",
                        km_lab(sti[day == dd]$dist_q50_km)),
                polys = polys[[dd + 1]], zoom = TRUE)
  }), "ZOOM to the 90 % region\n(each day its own window)")

  ci <- cases_all[species == sp]
  p <- wrap_plots(list(row_fixed, row_zoom), ncol = 1) +
    plot_layout(guides = "collect") +
    plot_annotation(
      title = sprintf("%s (%s) - the KERNEL ALONE, from %s",
                      sp, ci$case, cfg$start_phrase),
      subtitle = paste0(
        sprintf("Start point %.4f, %.4f (red). %s kernel, window %s, measured chance of keeping the roost %.0f %%. Start surface: %s.\n",
                cfg$start_xy[1], cfg$start_xy[2], ci$kernel,
                if (ci$radius_km < 10) sprintf("%.1f km", ci$radius_km) else
                  sprintf("%.0f km", ci$radius_km),
                100 * ci$stay_share, cfg$start$label),
        chain_caveat(),
        "White outlines = the smallest area holding 50 % (solid), 90 % (dashed) and 99 % (dotted) of that day's probability - ranked by probability, not by distance.\n",
        "The top row shares one window and one colour scale across all days; the ZOOM row below cuts each day to its own 90 % region, where the 50 % ring is still drawn.\n",
        "Kernel tail ", tail_rule_label(),
        "; the two-level day (roost kernel, then the day's excursion) and the day count per species are 07's."),
      caption = paste0(cfg$script_name, " \u00b7 ", format(Sys.Date()),
                       " \u00b7 settings ", run_hash, " \u00b7 ", cfg$cmp_dir),
      theme = theme(plot.title = element_text(face = "bold.italic", size = 14),
                    plot.subtitle = element_text(size = 9, colour = "grey25"),
                    plot.caption = element_text(size = 7, colour = "grey50", hjust = 0)))
  f <- file.path(cfg$cmp_dir, sprintf("%s_%s_%s_%s.png", cfg$prefix,
                                      gsub(" ", "_", sp), fit_id, cfg$out_tag))
  ggsave(f, p, width = 3.4 * (nd + 1) + 1.2, height = 9.6, dpi = 150,
         bg = "white", limitsize = FALSE)
  cat("written: ", f, "\n", sep = "")
  rm(rd, polys, p); gc(verbose = FALSE)
  invisible(f)
}

# ---- 7b. where each day STARTS from ------------------------------------------
# The question this answers, in the user's words (2026-12-23): "if in day 1 the
# starting point is one pixel, where is the starting point on day 2, and 3 and
# so on?"
#
# The answer is the ROOST surface, and it is not the map of the day before. Day
# d starts from roost_{d-1}: day 1 from the start surface (roost_0), day 2 from
# the roost surface at the end of day 1, and so on. The day's REACH surface - the
# one the maps above show - is never convolved from. It is wider than the roost
# surface it came from, by exactly one excursion, and a chain built on it would
# grow a day's travel too fast every day.
#
# One panel per day, plus a last one for the roost surface at the end of the
# window ("would start day n+1"), all on one window and one colour scale.
chain_daystart_figure <- function(cfg, sp, sti, cases_all) {
  nd <- max(sti$day)
  # column d = the pair of day d: the roost it sleeps at, and the reach that
  # roost produces. Column 0 is the start surface, which has no reach yet.
  roost <- c(list(if (file.exists(cfg$ras_file(sp, "start", 0)))
                    rast(cfg$ras_file(sp, "start", 0)) else NULL),
             lapply(seq_len(nd), function(dd) {
               f <- cfg$ras_file(sp, "roost", dd); if (file.exists(f)) rast(f) else NULL }))
  reach <- c(list(NULL),
             lapply(seq_len(nd), function(dd) {
               f <- cfg$ras_file(sp, "reach", dd); if (file.exists(f)) rast(f) else NULL }))
  if (all(vapply(roost[-1], is.null, logical(1)))) return(invisible(NULL))

  # ONE window for the two map rows: the widest surface there is, which is the
  # last reach (a reach is always wider than the roost that made it).
  last <- if (!is.null(reach[[length(reach)]])) reach[[length(reach)]] else roost[[length(roost)]]
  win  <- ext(last)
  # ONE zoom window for the bottom row - the 90 % region of the LAST roost
  # surface. Each panel with its own window (as before) made every day look
  # identical; shared, the row shows the roost creeping outward, which is the
  # whole question this figure answers.
  # wide enough for the last day's REACH ring too, which is drawn on the last
  # roost panel - otherwise the cyan ring is cut off by the window
  zwin <- zoom_window(if (!is.null(reach[[length(reach)]])) reach[[length(reach)]]
                      else roost[[length(roost)]], cfg$rs)
  # The colour floor is 1 in 100 000 here, not the usual 1 in 10 million: the
  # pale halo of the rarer decades is most of the picture and none of the
  # probability, and it drowned the part the subtitles talk about (user,
  # 2026-12-23). Below the floor everything is one colour, labelled "or rarer".
  allv <- unlist(lapply(c(roost[-1], reach[-1]), function(r) {
    if (is.null(r)) return(numeric(0))
    v <- values(r, mat = FALSE); v[!is.na(v) & v > 0] }))
  cfg$lims <- prob_lims(allv, floor_log10 = -5)

  polys_of <- function(r) if (is.null(r)) NULL else
    hdr_polys(r = r, qs = contour_qs, total = global(r, fun = "sum", na.rm = TRUE)[[1]])
  pr <- lapply(roost, polys_of)
  pe <- lapply(reach, polys_of)
  start_cells <- cell_outline(roost[[1]])
  km <- function(x) km_lab(x)
  idx <- seq_along(roost)                 # 1 = day 0, i = day i-1

  # ---- row A: the chain itself, roost to roost ------------------------------
  rowA <- lapply(idx, function(i) {
    d <- i - 1
    ttl <- if (d == 0) "roost 0  \u00b7  the start" else sprintf("roost %d", d)
    sub <- if (d == 0)
      paste0(cfg$start_subtitle, "\nday 1 is convolved from this",
             if (cfg$mode == "point") "\n(one 1 km cell - too small to see here,\nit is the black square in the zoom row)" else "")
    else {
      sti_d <- sti[day == d]
      paste0(sprintf("where it sleeps at the end of day %d\n50 %% within %s  \u00b7  90 %% within %s",
                     d, km(sti_d$roost_q50_km), km(sti_d$roost_q90_km)),
             if (d < nd) sprintf("\n\u25b6 day %d is convolved from this", d + 1)
             else "\n(the window ends here)")
    }
    chain_panel(cfg, roost[[i]], win, ttl, sub, polys = pr[[i]],
                draw_raster = !(d == 0 && cfg$mode == "point"),
                cell_poly = if (d == 0) start_cells else NULL)
  })

  # ---- row B: what each roost produces, and why it is a dead end ------------
  rowB <- lapply(idx, function(i) {
    d <- i - 1
    if (d == 0 || is.null(reach[[i]]))
      return(wrap_elements(grid::textGrob(
        paste0("no reach on day 0:\nthe bird has not\nflown yet"),
        gp = grid::gpar(fontsize = 9, col = "grey45"))))
    sti_d <- sti[day == d]
    # the title is kept SHORT: at four columns a longer one runs into its
    # neighbour's (seen on the first rebuild, 2026-12-23)
    chain_panel(cfg, reach[[i]], win,
                sprintf("\u2193 K_move  \u2192  reach %d", d),
                sprintf("the map of day %d (the other figure)\n90 %% within %s, against %s for the roost above\nDEAD END - nothing is convolved from it",
                        d, km(sti_d$dist_q90_km), km(sti_d$roost_q90_km)),
                polys = pe[[i]])
  })

  # ---- row C: the same roost surfaces, one shared zoom ----------------------
  rowC <- lapply(idx, function(i) {
    d <- i - 1
    # the reach 90 % ring of the SAME day, on top of the roost that produced it:
    # at this window both fit, so the excursion the day adds is visible as the
    # gap between the white dashed ring (roost 90 %) and the cyan one
    reach_ring <- if (d == 0 || is.null(pe[[i]])) NULL else pe[[i]][[2]]
    chain_panel(cfg, roost[[i]], zwin,
                if (d == 0) "roost 0" else sprintf("roost %d", d),
                if (d == 0) "the start surface" else
                  sprintf("white: roost 50 %% (solid), 90 %% (dashed)\ncyan: the 90 %% of reach %d, from this roost",
                          d),
                polys = pr[[i]], zoom = TRUE,
                draw_raster = !(d == 0 && cfg$mode == "point"),
                cell_poly = if (d == 0) start_cells else NULL,
                ring = reach_ring)
  })

  rows <- list(
    chain_row(rowA, "THE CHAIN\nroost\u2080 \u2192 roost\u2081 \u2192 roost\u2082 \u2026"),
    chain_row(rowB, "WHAT EACH ROOST\nPRODUCES (a dead end)"),
    chain_row(rowC, sprintf("THE SAME ROOSTS,\nZOOMED (one window,\n%s across)",
                            km(1 * (xmax(zwin) - xmin(zwin)) * pi / 180 * R_earth_km *
                                 cos(mean(c(ymin(zwin), ymax(zwin))) * pi / 180)))))

  ci <- cases_all[species == sp]
  p <- wrap_plots(rows, ncol = 1) + plot_layout(guides = "collect") +
    plot_annotation(
      title = sprintf("%s (%s) - where each day STARTS from, beginning at %s",
                      sp, ci$case, cfg$start_phrase),
      subtitle = paste0(
        "READ IT AS A COLUMN PER DAY. Top row: the roost surface, which is what the next day is convolved from - that is the chain, and it runs left to right.\n",
        "Middle row: what that roost produces during the day, the surface the OTHER figure maps. It is one excursion wider, and nothing is ever convolved from it -\n",
        "chaining it would run a day too far every day. Bottom row: the top row again on one zoomed window, where the roost's slow creep outwards is visible.\n",
        "   roost_d = roost_(d-1) * K_roost      reach_d = roost_d * K_move\n",
        chain_caveat(),
        sprintf("Start point %.4f, %.4f (red). %s kernel, window %s, measured chance of keeping the roost %.0f %% - the mass that stays put each night, which is why the\nroost surface spreads so much more slowly than the reach surface. White outlines: smallest area holding 50 %% (solid), 90 %% (dashed), 99 %% (dotted).",
                cfg$start_xy[1], cfg$start_xy[2], ci$kernel,
                if (ci$radius_km < 10) sprintf("%.1f km", ci$radius_km) else
                  sprintf("%.0f km", ci$radius_km), 100 * ci$stay_share)),
      caption = paste0(cfg$script_name, " \u00b7 ", format(Sys.Date()),
                       " \u00b7 settings ", run_hash, " \u00b7 ", cfg$cmp_dir),
      theme = theme(plot.title = element_text(face = "bold.italic", size = 14),
                    plot.subtitle = element_text(size = 9, colour = "grey25"),
                    plot.caption = element_text(size = 7, colour = "grey50", hjust = 0)))
  f <- file.path(cfg$cmp_dir, sprintf("%s_daystart_%s_%s_%s.png", cfg$prefix,
                                      gsub(" ", "_", sp), fit_id, cfg$out_tag))
  ggsave(f, p, width = 3.4 * length(idx) + 1.2, height = 13.5, dpi = 150,
         bg = "white", limitsize = FALSE)
  cat("written: ", f, "\n", sep = "")
  rm(roost, reach, pr, pe, p); gc(verbose = FALSE)
  invisible(f)
}

# ---- 7c. the four species on one figure: how far, per day --------------------
chain_curves_figure <- function(cfg, stats) {
  cur <- melt(stats, id.vars = c("species", "case", "day"),
              measure.vars = c("dist_q50_km", "dist_q90_km", "dist_q99_km",
                               "roost_q90_km"),
              variable.name = "q", value.name = "km")
  cur[, q := factor(q, levels = c("dist_q50_km", "dist_q90_km", "dist_q99_km",
                                  "roost_q90_km"),
                    labels = c("reach 50 %", "reach 90 %", "reach 99 %",
                               "roost 90 % (what the next day starts from)"))]
  cur[, km_plot := pmax(km, 0.5)]
  p <- ggplot(cur, aes(x = day, y = km_plot, colour = q, linetype = q)) +
    geom_line(linewidth = 0.8) +
    geom_point(size = 1.8) +
    facet_wrap(~ paste0(case, "\n", species), nrow = 1, scales = "free_y") +
    scale_x_continuous(breaks = seq_len(max(cur$day))) +
    scale_y_log10(labels = scales::label_comma(suffix = " km")) +
    scale_colour_manual(values = stats::setNames(
      c("#fdae61", "#d95f0e", "#7f2704", "#257de0"), levels(cur$q)), name = NULL) +
    scale_linetype_manual(values = stats::setNames(
      c("solid", "solid", "solid", "dashed"), levels(cur$q)), name = NULL) +
    labs(title = sprintf("How far the KERNEL ALONE carries the probability, per day, from %s",
                         cfg$start_phrase),
         subtitle = paste0(
           sprintf("No habitat suitability and no land mask - the kernel only. Distances are measured from the start point (%.4f, %.4f), so every curve answers the same question.\n",
                   cfg$start_xy[1], cfg$start_xy[2]),
           "The three solid curves are the three contours drawn on the maps. The dashed one is the ROOST surface, which is what the next day starts from and therefore\n",
           "what carries the chain; it sits below the reach curve by about one day's excursion. Distances of 0 km (the probability is still in the start cell) are drawn at 0.5 km.\n",
           "Each species runs for its own latent + infectious window (01)."),
         x = "day", y = "distance from the start point (log scale)",
         caption = paste0(cfg$script_name, " \u00b7 ", format(Sys.Date()),
                          " \u00b7 settings ", run_hash, " \u00b7 ", cfg$cmp_dir)) +
    theme_minimal(base_size = 11) +
    theme(panel.grid.minor = element_blank(), legend.position = "top",
          strip.text = element_text(face = "bold", size = 9),
          plot.title = element_text(face = "bold", size = 13),
          plot.subtitle = element_text(size = 9, colour = "grey30"),
          plot.caption = element_text(size = 7, colour = "grey50", hjust = 0))
  f <- file.path(cfg$cmp_dir, sprintf("%s_curves_%s_%s.png", cfg$prefix,
                                      fit_id, cfg$out_tag))
  ggsave(f, p, width = 4.2 * length(unique(stats$species)) + 1, height = 6.5,
         dpi = 150, bg = "white", limitsize = FALSE)
  cat("written: ", f, "\n", sep = "")
  invisible(f)
}

#-------------------------------------------------------------------------------
# 8. the pieces both scripts need before they can start
#-------------------------------------------------------------------------------
# --start=lon,lat, the four case species of check_9, the day count, and the
# merge rule for the statistics table. All of it is identical in the two
# scripts, and none of it is about which start surface is used.

chain_start_xy <- function(arg, where) {
  if (is.na(arg))
    stop("--start=lon,lat is required: these scripts are about a specific starting point.\n",
         "  The wettest cell of every wetland is listed in ", where, " (check_8).")
  xy <- as.numeric(trimws(strsplit(arg, ",")[[1]]))
  if (length(xy) != 2 || anyNA(xy))
    stop("--start= must be lon,lat in degrees (EPSG:4326); got: ", arg)
  xy
}

# The start point goes into the OUTPUT FOLDER NAME. Before 2026-12-23 it did
# not, and two runs from different coordinates silently overwrote each other's
# rasters and figures - which is exactly what run_hash prevents everywhere else
# in the pipeline, and it happened in practice that day between two sessions.
start_tag <- function(xy) sprintf("p%s_%s",
                                  gsub("[.]", "", sprintf("%+.4f", xy[1])),
                                  gsub("[.]", "", sprintf("%+.4f", xy[2])))

chain_cases <- function(case_file, sp_arg, start_arg, start_xy) {
  if (!file.exists(case_file))
    stop("the four case species have not been chosen yet - run:\n",
         "  Rscript spillover/scripts/check_9_case_species.R --start=", start_arg, "\n",
         "  (these scripts do not choose them, so that every exercise uses the same four)")
  all <- fread(case_file)
  use <- copy(all)
  if (!is.na(sp_arg)) {
    want <- trimws(strsplit(sp_arg, ",")[[1]])
    bad  <- setdiff(want, use$species)
    if (length(bad))
      stop("--species= names species that are not among the four cases (",
           paste(use$species, collapse = ", "), "): ", paste(bad, collapse = ", "))
    use <- use[species %in% want]
  }
  if (!is.na(all$start_lon[1]) &&
      (!isTRUE(all.equal(all$start_lon[1], start_xy[1])) ||
       !isTRUE(all.equal(all$start_lat[1], start_xy[2]))))
    warning("check_9 chose these four for the start point (", all$start_lon[1], ", ",
            all$start_lat[1], "), and this run starts at (", start_xy[1], ", ",
            start_xy[2], "). A species may have no defined suitability here.")
  list(all = all, use = use)
}

# the species' own latent + infectious window (01), as in 07, unless --days= says
# otherwise
chain_days <- function(cases, days_arg) {
  if (!is.na(days_arg)) {
    cat("--days=", days_arg, ": the epidemiology does not set the day count in this run\n")
    return(stats::setNames(rep(days_arg, nrow(cases)), cases$species))
  }
  if (use_epi) return(epi_days(sp = cases$species, epi = read_epi()))
  stats::setNames(rep(n_days, nrow(cases)), cases$species)
}

# A run restricted with --species= must not erase the species already computed:
# their rasters stay on disk and the figures would then be drawn for a table that
# no longer mentions them. The folder is per start point since 2026-12-23, so a
# table from another coordinate cannot turn up here any more.
chain_merge_stats <- function(stats, stats_file) {
  if (file.exists(stats_file)) {
    old <- fread(stats_file)
    if ("species" %in% names(old)) {
      keep <- old[!species %in% unique(stats$species)]
      if (nrow(keep)) {
        cat(sprintf("keeping %d rows of %d earlier species from the same start point\n",
                    nrow(keep), length(unique(keep$species))))
        stats <- rbind(keep, stats, fill = TRUE)
      }
    }
  }
  setorder(stats, species, day)
  stats
}

################################################################################
