### E4Warning
### Spillover
### 00 - Urban functions: the built-up mask, and how a day surface is measured
###      against it
### Authors: Anne K Scharf
###
### Summary:
###   Everything 08 (one species) and 09 (the community) share, so that "how much
###   of the surface is in town" is defined ONCE and the two scripts cannot drift
###   apart. It holds no chain and no epidemiology: it turns a day surface and a
###   settlement layer into numbers and into the pieces of a figure.
###
###   THE MASK. GHS-SMOD, the EU/UN degree of urbanisation (DEGURBA), as
###   01_download_layers.R resampled it onto the 1 km grid:
###     1 urban      SMOD 30         urban centre
###     2 suburban   SMOD 21, 22, 23 urban cluster (suburban, semi-dense, dense)
###     3 rural      SMOD 12, 13     low-density rural, rural cluster
###     NA           SMOD 10 water and 11 very low density rural
###   Classes 10 and 11 are deliberately left out rather than folded into
###   "rural": most of the window is one or the other, and a share of the surface
###   that lands "in class 11" says nothing about settlement.
###
###   WHAT IS MEASURED, per day surface:
###     share_*       the fraction of THAT surface sitting on cells of a zone.
###                   Unit-free, and the only number two variants may be
###                   compared on.
###     mass_*        the same sum, unscaled, in whatever unit the surface
###                   carries (a probability for the kernel variants, expected
###                   infectious bird-days once the viraemic weight is on,
###                   infectious birds once abundance is too).
###     exposure_people  sum over cells of surface x people in the cell. For a
###                   probability surface this is "how many people live where
###                   the bird probably is"; it is NOT a number of infections,
###                   and it needs a competent mosquito and a susceptible host
###                   to become one (open questions 5.1, 5.2).
###     dist_nearest_urban_km  great-circle distance from the start pixel to the
###                   nearest URBAN cell the surface actually reaches.
###
###   THERE IS NO ARRIVAL DATE. The model gives a probability surface, so "the
###   virus has reached a city" is only defined against a stated level:
###   `urban_levels` below, and first_day_table() reports the first day each is
###   passed AND whether it stays passed - a community changes membership from
###   day to day, so the share is not monotone.
###
### Input : spillover/results/urban/ghsl_smod_{epoch}.tif   (01)
###         spillover/results/urban/ghsl_pop_{epoch}.tif    (01, optional)
### Output: none. Sourced by 08 and 09, after 00_settings.R and
###         00_kernel_functions.R.
###
### NEVER RUN.

#-------------------------------------------------------------------------------
# Constants
#
# They live HERE and not in 00_settings.R by that file's own rule: it holds what
# the scripts share, and nothing outside the urban step needs a SMOD class. If a
# third script ever does, move them.

urban_smod   <- 30L                  # urban centre
suburb_smod  <- c(21L, 22L, 23L)     # urban cluster
rural_smod   <- c(12L, 13L)          # rural grid cell / rural cluster
zone_labels  <- c("urban", "suburban", "rural")

# The levels "reached a town" is read against. They are a reporting choice, not
# a result: 0.1 % of one bird's probability in an urban cell is a different
# statement from 10 % of it, and the figure draws all of them.
urban_levels <- c(0.001, 0.01, 0.05, 0.10)

# 8-connected patches: two towns touching only at a corner are one town.
urban_dirs <- 8

ghsl_smod_file <- function(epoch = ghsl_epoch)
  file.path(ghsl_dir, sprintf("ghsl_smod_%d.tif", epoch))
ghsl_pop_file <- function(epoch = ghsl_epoch)
  file.path(ghsl_dir, sprintf("ghsl_pop_%d.tif", epoch))

#-------------------------------------------------------------------------------
# The window, and everything that depends only on it
#
# A day surface of 06 or 07 is trimmed to its own cells, so the days and the
# variants of one site do not share an extent. Each script therefore builds ONE
# window per site - the union of every surface it is going to measure - and asks
# for the context once: the mask, the people, the town patches and the distances
# are then the same for every panel, and a cell means the same cell in all of
# them.

# the union of the extents of a list of raster files (missing files ignored)
window_of <- function(files) {
  files <- files[file.exists(files)]
  if (!length(files)) return(NULL)
  w <- NULL
  for (f in files) {
    e <- terra::ext(terra::rast(x = f))
    w <- if (is.null(w)) e else terra::union(w, e)
  }
  w
}

# 1 urban, 2 suburban, 3 rural, NA otherwise, on the 1 km grid
urban_mask <- function(win = NULL, epoch = ghsl_epoch) {
  f <- ghsl_smod_file(epoch = epoch)
  if (!file.exists(f))
    stop("the settlement layer is missing: ", f,
         "\n  run: Rscript spillover/scripts/01_download_layers.R --skip=ramsar,proba")
  s <- terra::rast(x = f)
  if (!is.null(win)) s <- terra::crop(x = s, y = win, snap = "out")
  m <- terra::classify(x = s,
                       rcl = rbind(cbind(urban_smod, 1),
                                   cbind(suburb_smod, 2),
                                   cbind(rural_smod, 3)),
                       others = NA)
  names(m) <- "urban_class"
  m
}

# Everything a day surface is measured against, built once per site.
#   `win`    the window, as an extent
#   `centre` c(lon, lat) of the start pixel, for the distances
urban_context <- function(win, centre, epoch = ghsl_epoch) {
  um <- urban_mask(win = win, epoch = epoch)
  v  <- terra::values(x = um, mat = FALSE)
  is_urb <- !is.na(v) & v == 1
  is_sub <- !is.na(v) & v == 2
  is_rur <- !is.na(v) & v == 3
  built  <- is_urb | is_sub

  # people per cell. Cropped AND checked: a population layer that landed on a
  # different cell count would recycle silently in sum(surface * pop) and give a
  # plausible, wrong number of people.
  pf <- ghsl_pop_file(epoch = epoch)
  pop_v <- NULL
  if (file.exists(pf)) {
    pr <- terra::crop(x = terra::rast(x = pf), y = um, snap = "near")
    pr <- terra::extend(x = pr, y = um)
    if (!terra::compareGeom(x = pr, y = um, stopOnError = FALSE))
      stop("the population layer does not land on the settlement grid after ",
           "cropping - rebuild both with 01_download_layers.R")
    pop_v <- terra::values(x = pr, mat = FALSE)
    pop_v[!is.finite(pop_v)] <- 0
  }

  # town patches: urban and suburban TOGETHER, rural left out on purpose -
  # including it would merge every town in the window into one patch
  pid <- terra::patches(x = terra::classify(x = um, rcl = cbind(c(1, 2, 3), c(1, 1, NA)),
                                            others = NA),
                        directions = urban_dirs)
  pid_v <- terra::values(x = pid, mat = FALSE)

  # distances only where they are needed. The windows run to millions of cells
  # and a full distance raster is the slowest thing in the step; the only cells
  # whose distance is ever reported are the built-up ones.
  idx_built <- which(built)
  d_built <- if (length(idx_built))
    terra::distance(x = terra::xyFromCell(object = um, cell = idx_built),
                    y = matrix(centre, ncol = 2), lonlat = TRUE,
                    pairwise = FALSE)[, 1] / 1000 else numeric(0)

  list(mask = um, grid = terra::rast(um), win = win, centre = centre,
       is_urban = is_urb, is_suburban = is_sub, is_rural = is_rur, built = built,
       idx_built = idx_built, d_built = d_built,
       pop = pop_v, patch_id = pid_v,
       area_km2 = terra::values(x = terra::cellSize(x = um, unit = "km"), mat = FALSE))
}

# a day surface, as a value vector on the context's grid: cells the surface does
# not cover are 0, which is their true value - no bird could be there that day
on_window <- function(r, ctx) {
  x <- terra::extend(x = terra::crop(x = r, y = ctx$grid, snap = "near"),
                     y = ctx$grid, snap = "near")
  v <- terra::values(x = x, mat = FALSE)
  v[!is.finite(v)] <- 0
  v
}

#-------------------------------------------------------------------------------
# The measurements

# one row for one day surface. `v` is what on_window() returned.
urban_row <- function(v, ctx) {
  tot <- sum(v)
  m_u <- sum(v[ctx$is_urban]); m_s <- sum(v[ctx$is_suburban])
  m_r <- sum(v[ctx$is_rural])
  sh  <- function(m) if (tot > 0) m / tot else NA_real_
  vb  <- v[ctx$idx_built]
  near <- {
    hit <- ctx$is_urban[ctx$idx_built] & vb > 0
    if (any(hit)) min(ctx$d_built[hit]) else NA_real_
  }
  data.table::data.table(
    mass_total = tot,
    mass_urban = m_u, mass_suburban = m_s, mass_rural = m_r,
    mass_built = m_u + m_s,
    share_urban = sh(m_u), share_suburban = sh(m_s), share_rural = sh(m_r),
    share_built = sh(m_u + m_s),
    exposure_people = if (is.null(ctx$pop)) NA_real_ else sum(v * ctx$pop),
    dist_nearest_urban_km = near,
    max_dist_built_km = if (any(vb > 0)) max(ctx$d_built[vb > 0]) else NA_real_)
}

# The first day each level is passed, and whether it STAYS passed. The share is
# not monotone: a species leaves the community when its viraemic window closes
# and the community share can fall back below a level it had crossed, so "it
# reached a town on day 3" needs the last day above the level beside it.
first_day_table <- function(arr, by, levels = urban_levels, measure = "share_urban") {
  keys <- unique(arr[, ..by])
  data.table::rbindlist(lapply(seq_len(nrow(keys)), function(k) {
    sub <- merge(arr, keys[k], by = by)
    data.table::rbindlist(lapply(levels, function(L) {
      d <- sub[!is.na(get(measure)) & get(measure) >= L, day]
      cbind(keys[k], data.table::data.table(
        level = L,
        first_day  = if (length(d)) min(d) else NA_integer_,
        last_day   = if (length(d)) max(d) else NA_integer_,
        days_above = length(d),
        sustained  = length(d) > 0 &&
                       identical(sort(d), seq(min(d), max(d))) &&
                       max(d) == max(sub$day)))
    }))
  }))
}

# the built-up patches holding the most of a surface, with where they are, how
# far from the start pixel and how many people live in them
patch_rows <- function(v, ctx, n = 10L) {
  ok <- which(!is.na(ctx$patch_id) & v > 0)
  if (!length(ok)) return(NULL)
  dmap <- stats::setNames(ctx$d_built, ctx$idx_built)
  dt <- data.table::data.table(
    pid = ctx$patch_id[ok], m = v[ok],
    d = unname(dmap[as.character(ok)]),
    pop = if (is.null(ctx$pop)) NA_real_ else ctx$pop[ok],
    km2 = ctx$area_km2[ok], cell = ok)
  top <- dt[, .(mass = sum(m), dist_km = min(d, na.rm = TRUE), km2 = sum(km2),
                people = if (all(is.na(pop))) NA_real_ else sum(pop, na.rm = TRUE),
                cell = cell[which.max(m)]), by = pid][order(-mass)][
                  seq_len(min(n, .N))]
  xy <- terra::xyFromCell(object = ctx$grid, cell = top$cell)
  cbind(top[, .(pid, mass, dist_km, km2, people)],
        data.table::data.table(lon = xy[, 1], lat = xy[, 2]))
}

#-------------------------------------------------------------------------------
# Figure pieces
#
# The maps are drawn exactly as 06 and 07 draw them - same log10 surface, same
# FIXED colour range - with the towns outlined on top, so a panel here can be
# laid beside a panel there.

# urban + suburban as an outline, for the maps
urban_outline <- function(ctx) {
  b <- terra::classify(x = ctx$mask, rcl = cbind(c(1, 2, 3), c(1, 1, NA)),
                       others = NA)
  p <- tryCatch(terra::as.polygons(x = b, dissolve = TRUE), error = function(e) NULL)
  if (is.null(p) || !nrow(p)) NULL else p
}

urban_panel <- function(r, title, lims, win, outline = NULL, land = NULL,
                        centre = NULL, mark_start = FALSE) {
  p <- ggplot2::ggplot() +
    tidyterra::geom_spatraster(data = log10(terra::ifel(r <= 0, NA, r)),
                               maxcell = 2.5e5) +
    scale_fill_prob(lims = lims, name = NULL)
  if (!is.null(land))
    p <- p + tidyterra::geom_spatvector(data = land, fill = NA, colour = "grey45",
                                        linewidth = 0.15)
  if (!is.null(outline))
    p <- p + tidyterra::geom_spatvector(data = outline, fill = NA,
                                        colour = "#1b64be", linewidth = 0.3)
  if (mark_start && !is.null(centre))
    p <- p + ggplot2::annotate(geom = "point", x = centre[1], y = centre[2],
                               shape = 3, size = 1.6, colour = "red")
  p +
    ggspatial::annotation_scale(location = "bl", width_hint = 0.33, style = "ticks",
                                height = ggplot2::unit(0.12, "cm"), text_cex = 0.6,
                                line_width = 0.4, text_col = "grey20",
                                line_col = "grey20") +
    ggplot2::coord_sf(xlim = c(terra::xmin(win), terra::xmax(win)),
                      ylim = c(terra::ymin(win), terra::ymax(win)), expand = FALSE) +
    ggplot2::labs(title = title) +
    ggplot2::theme_void(base_size = 12) +
    ggplot2::theme(plot.title = ggplot2::element_text(size = 11, hjust = 0.5),
                   legend.text = ggplot2::element_text(size = 9.5),
                   legend.key.width = ggplot2::unit(0.4, "cm"),
                   legend.key.height = ggplot2::unit(0.7, "cm"))
}

# share of the surface in each zone, by day, one line per variant
zone_curve <- function(arr, levels = urban_levels, title, subtitle,
                       variant_labels = NULL) {
  pl <- data.table::melt(
    data = arr, id.vars = c("variant", "day"),
    measure.vars = c("share_urban", "share_suburban", "share_rural"),
    variable.name = "zone", value.name = "share")
  pl[, zone := factor(x = zone,
                      levels = c("share_urban", "share_suburban", "share_rural"),
                      labels = zone_labels)]
  if (!is.null(variant_labels))
    pl[, variant := factor(x = variant, levels = names(variant_labels),
                           labels = unname(variant_labels))]
  ggplot2::ggplot(data = pl[!is.na(share)],
                  mapping = ggplot2::aes(x = day, y = 100 * share,
                                         colour = variant, linetype = zone)) +
    ggplot2::geom_hline(yintercept = 100 * levels, colour = "grey88", linewidth = 0.4) +
    ggplot2::annotate(geom = "text", x = 1, y = 100 * levels,
                      label = paste0(100 * levels, " %"), hjust = -0.1, vjust = -0.4,
                      size = 2.9, colour = "grey45") +
    ggplot2::geom_line(linewidth = 0.8) +
    ggplot2::geom_point(size = 1.6) +
    ggplot2::scale_x_continuous(breaks = sort(unique(pl$day))) +
    ggplot2::scale_y_continuous(labels = function(v) paste0(v, " %")) +
    ggplot2::labs(title = title, subtitle = subtitle, x = "day post-infection",
                  y = NULL, colour = NULL, linetype = NULL) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(panel.grid.minor = ggplot2::element_blank(),
                   legend.position = "right",
                   plot.title = ggplot2::element_text(face = "bold", size = 11),
                   plot.subtitle = ggplot2::element_text(size = 8.5, colour = "grey30"))
}

# the top patches of one day, as a bar chart
patch_bars <- function(pt, title, subtitle, unit_label) {
  if (is.null(pt) || !nrow(pt))
    return(ggplot2::ggplot() + ggplot2::theme_void() +
             ggplot2::labs(title = title,
                           subtitle = "the surface never reaches a built-up cell"))
  pt <- data.table::copy(pt)
  pt[, lab := sprintf("%.2f %s %.2f %s\n%.0f km away%s",
                      abs(lon), ifelse(lon < 0, "W", "E"),
                      abs(lat), ifelse(lat < 0, "S", "N"), dist_km,
                      ifelse(is.na(people), "",
                             sprintf(", %s people",
                                     format(round(people), big.mark = " "))))]
  ggplot2::ggplot(data = pt,
                  mapping = ggplot2::aes(x = stats::reorder(lab, mass), y = mass)) +
    ggplot2::geom_col(fill = "#1b64be", width = 0.7) +
    ggplot2::coord_flip() +
    ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = c(0, 0.12))) +
    ggplot2::labs(title = title, subtitle = subtitle, x = NULL, y = unit_label) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(panel.grid.major.y = ggplot2::element_blank(),
                   panel.grid.minor = ggplot2::element_blank(),
                   axis.text.y = ggplot2::element_text(size = 8),
                   plot.title = ggplot2::element_text(face = "bold", size = 11),
                   plot.subtitle = ggplot2::element_text(size = 8.5, colour = "grey30"))
}
