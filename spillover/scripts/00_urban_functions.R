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
###     mass_outside_window  the share of the surface that fell OUTSIDE the
###                   measuring window, which the settlement layer bounds (see
###                   urban_context). Everything above is computed on what is
###                   left, so a day with 1 % outside has all its shares
###                   inflated by about 1 %.
###     exposure_people  sum over cells of surface x people in the cell. ITS UNIT
###                   FOLLOWS THE SURFACE: on a probability surface it reads
###                   "how many people live where the bird probably is", on a
###                   viraemia-weighted one it is people x expected infectious
###                   bird-days. It is NOT a number of infections: that needs a
###                   competent mosquito and a susceptible host (open question
###                   5.2; 5.1 was answered and is in the archive).
###     dist_nearest_urban_km  great-circle distance from the start pixel to the
###                   nearest URBAN cell the surface reaches AT ALL - any value
###                   above 0, with NO level applied. After one convolution that
###                   is essentially the nearest urban cell to the start pixel,
###                   so it barely moves from day to day. It is the one number
###                   here that ignores the "no arrival without a level" rule
###                   below, and it is in the tables, not in any figure.
###     the town table (patch_rows): one row per connected built-up patch, and
###                   `people`, `km2` and `dist_km` are summed over THE PART OF
###                   THE PATCH THE SURFACE REACHES, not over the whole town. A
###                   patch cut by the window edge is cut in these numbers too,
###                   and `pid` is window-specific - not comparable between runs.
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
#
# WHICH ONE THE TEXT USES (2026-12-28, question 5.5, decided by Anne
# Scharf): **0.001 is the headline** and 0.01 the stricter line. The runs
# nearly force it - across everything measured so far only 0.001 is ever
# crossed at Donana and Valle Averto; Haringvliet also crosses 0.01 every day
# and 0.05 exactly once (day 5, kernel_hsm); **0.10 is never reached
# anywhere**. The last two stay in the tables precisely as the evidence that
# they are not reached, so do not drop them to tidy up.
#
# THAT EVIDENCE IS STALE AND MUST BE REMEASURED (2026-12-28, external review,
# and again the same evening when hsm_set moved to the 2023 maps: every run
# quoted above read the superseded 2025 suitability set).
# Every figure in the paragraph above was gathered while share_urban was taken
# on the ABSOLUTE surface. Since 7.21, 08 and 09 take it on the probability
# surface, which saturates near the source where the absolute one does not, so
# the shares are expected to come out systematically HIGHER and the crossings
# above are a floor, not the answer. The DECISION (0.001 headline, 0.01
# beside it) does not depend on them and stands. The claim "0.10 is never
# reached anywhere" does, and must not be written up until a full three-site
# run has been measured on the new quantity. 08 and 09 also still threshold
# the same `urban_levels` against two different surfaces - 08 absolute, 09
# probability - which is its own thing to settle.
#
# That the levels are OURS at all is open question 7.8, which 5.5 did not
# close: these four numbers are still an assistant default from the first
# build, and the 0.10 was added during the rebuild without an entry.
urban_levels      <- c(0.001, 0.01, 0.05, 0.10)
urban_level_head  <- 0.001      # the one the text names
urban_level_strict <- 0.01      # the one quoted beside it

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
  # THE SETTLEMENT LAYER DECIDES THE WINDOW. terra::crop() returns the
  # INTERSECTION and says nothing, so a surface reaching past the GHSL extent
  # (= urban_extent, the modelled area) is measured on less than it asked for,
  # and every share is then divided by a truncated total. The clip is reported
  # here and the mass actually lost is reported per day by urban_row(), as
  # `mass_outside_window` (2026-12-27; the habitat chain cannot leave the map,
  # the kernel-only chain can).
  if (!is.null(win)) {
    got <- terra::ext(um)
    if (!isTRUE(all.equal(as.vector(got), as.vector(win), tolerance = 1e-9)))
      message(sprintf(paste0("  the window was cut to the settlement layer: ",
                             "asked %.2f %.2f %.2f %.2f, got %.2f %.2f %.2f %.2f"),
                      win$xmin, win$xmax, win$ymin, win$ymax,
                      got$xmin, got$xmax, got$ymin, got$ymax))
  }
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

  # TOWN PATCHES: URBAN CENTRES ONLY since 2026-12-28 (question 7.12,
  # decided by Anne Scharf).
  #
  # They used to be urban AND suburban together. Rural was already left out,
  # because including it merges every town in the window into one patch - but
  # suburban does the same thing at a larger scale: the top patch at
  # Haringvliet came out as the WHOLE RANDSTAD, 5.3 million people in a single
  # table row, and at Valle Averto as the Venice-Padova belt. As a row in a
  # table that tells a reader nothing. Patching on urban centres alone
  # separates Rotterdam from The Hague from Amsterdam, which is what a reader
  # recognises.
  #
  # This changes the TOWN TABLE only. The zone shares (urban_row) never used
  # the patches and are unchanged, and so is the outline drawn on the maps,
  # which is still urban + suburban - see urban_outline().
  pid <- terra::patches(x = terra::classify(x = um,
                                            rcl = cbind(c(1, 2, 3), c(1, NA, NA)),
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
  # the same guard the population layer gets: an off-grid surface would recycle
  # the logical indices in v[ctx$is_urban] and give a plausible wrong number
  if (!terra::compareGeom(x = x, y = ctx$grid, stopOnError = FALSE))
    stop("a day surface does not land on the settlement grid - it was not ",
         "written from grid_template()")
  v <- terra::values(x = x, mat = FALSE)
  v[!is.finite(v)] <- 0
  v
}

#-------------------------------------------------------------------------------
# The measurements

# one row for one day surface. `v` is what on_window() returned.
# `r`, when given, is the surface BEFORE on_window() cropped it: the share of
# its mass that fell outside the measuring window is reported rather than
# silently dropped (see urban_context).
urban_row <- function(v, ctx, r = NULL) {
  tot <- sum(v)
  out_w <- if (is.null(r)) NA_real_ else {
    tr <- terra::global(x = r, fun = "sum", na.rm = TRUE)[[1]]
    if (is.finite(tr) && tr > 0) max(0, (tr - tot) / tr) else NA_real_
  }
  m_u <- sum(v[ctx$is_urban]); m_s <- sum(v[ctx$is_suburban])
  m_r <- sum(v[ctx$is_rural])
  sh  <- function(m) if (tot > 0) m / tot else NA_real_
  vb  <- v[ctx$idx_built]
  near <- {
    hit <- ctx$is_urban[ctx$idx_built] & vb > 0
    if (any(hit)) min(ctx$d_built[hit]) else NA_real_
  }
  data.table::data.table(
    mass_total = tot, mass_outside_window = out_w,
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
# WHAT A BUILT-UP PATCH IS CALLED (Anne Scharf, 2026-12-29)
#
# The patch bars used to be labelled "37.21 N, 6.03 W", which is not a place a
# reader knows. GHS-SMOD and GHS-POP carry a class and a head count per cell and
# no name anywhere, so the names come from outside: the GeoNames cities1000
# gazetteer that 01 crops to the study extent (`gazetteer_file`, 00_settings.R).
#
# THE RULE: among the populated places within `radius_km` of the patch's peak
# cell, take the MOST POPULOUS, not the nearest. A peak cell in a suburb of
# Sevilla should say Sevilla, not the name of the suburb it happens to sit in.
# The nearest place is used only when every candidate has population 0 (GeoNames
# leaves the count at 0 for many small places). Nothing is found -> NA, and the
# bar falls back to its coordinates, as before.
#
# The radius is the patch's own size: a patch of A km² has an equivalent radius
# of sqrt(A/pi), and 5 km is added so that a one-cell patch beside a town is
# still named after the town.

read_gazetteer <- function(file = gazetteer_file) {
  if (!exists("gazetteer_file") || is.null(file) || !file.exists(file)) return(NULL)
  g <- tryCatch(data.table::fread(file = file, showProgress = FALSE),
                error = function(e) NULL)
  if (is.null(g) || !nrow(g) || !all(c("name", "lat", "lon") %in% names(g))) NULL else g
}

place_of <- function(lon, lat, radius_km = 10, gaz = read_gazetteer()) {
  n <- length(lon)
  if (is.null(gaz) || !n) return(rep(NA_character_, n))
  radius_km <- rep_len(radius_km, n)
  vapply(seq_len(n), function(i) {
    x0 <- lon[i]; y0 <- lat[i]; rr <- max(radius_km[i], 2)
    if (!is.finite(x0) || !is.finite(y0)) return(NA_character_)
    dlat <- rr / 111
    dlon <- rr / (111 * max(cos(y0 * pi / 180), 0.2))
    sub <- gaz[lat >= y0 - dlat & lat <= y0 + dlat &
                 lon >= x0 - dlon & lon <= x0 + dlon]
    if (!nrow(sub)) return(NA_character_)
    d <- as.vector(terra::distance(x = cbind(x0, y0),
                                   y = cbind(sub$lon, sub$lat),
                                   lonlat = TRUE)) / 1000
    sub <- sub[d <= rr]; d <- d[d <= rr]
    if (!nrow(sub)) return(NA_character_)
    pop <- if ("population" %in% names(sub)) sub$population else rep(0, nrow(sub))
    j <- if (any(pop > 0, na.rm = TRUE)) which.max(pop) else which.min(d)
    if ("country" %in% names(sub) && !is.na(sub$country[j]))
      sprintf("%s (%s)", sub$name[j], sub$country[j]) else sub$name[j]
  }, character(1))
}

# the patch table of patch_rows() with a `place` column added
name_patches <- function(pt, gaz = read_gazetteer()) {
  if (is.null(pt) || !nrow(pt)) return(pt)
  pt <- data.table::copy(pt)
  pt[, place := place_of(lon = lon, lat = lat,
                         radius_km = 5 + sqrt(pmax(km2, 1) / pi), gaz = gaz)]
  pt[]
}

# THE PATCHES AS POLYGONS, so the towns named in the bars can be drawn on the
# map (Anne Scharf, 2026-12-29). `ctx$patch_id` is one value per window cell -
# the connected urban centre the cell belongs to - so the polygons are simply
# that raster, kept where the id is one of the wanted ones and dissolved. The
# result carries `pid`, which is what joins it to the patch table.
patch_polygons <- function(ctx, pids) {
  pids <- unique(pids[is.finite(pids)])
  if (!length(pids)) return(NULL)
  r <- ctx$grid
  v <- ctx$patch_id
  v[!(v %in% pids)] <- NA
  terra::values(r) <- v
  p <- tryCatch(terra::as.polygons(x = r, dissolve = TRUE), error = function(e) NULL)
  if (is.null(p) || !nrow(p)) return(NULL)
  names(p) <- "pid"
  p
}

# ONE COLOUR PER BAR, and the same colour on the map. A qualitative palette, not
# a sequential one: the bars are places, not a quantity, and their ORDER already
# says which holds most.
#
# THEY MUST NOT BE COLOURS OF THE MAP ITSELF (Anne Scharf, 2026-12-29: "choose a
# set of colors that do not overlap with the probability scale of the maps").
# "Dark 3", the palette until today, is a general-purpose qualitative set and
# half of it - its reds, oranges and purples - is also the magma ramp, so a
# ringed town could be read as a value of the surface it sits on.
#
# These eight were CHOSEN BY MEASURING, not by eye: candidates were drawn from
# the cool half of the HCL wheel (hue 110-230, the greens, teals and cyans,
# which magma does not enter at all) at MIDDLE LIGHTNESS ONLY, and from those,
# eight were picked greedily to be as far apart from each other as possible in
# CIE Lab, subject to staying at least 25 units from every colour of the magma
# ramp, 26 from grey95 / grey45 / red / white / black (the NA fill, the
# coastline, the start cross) and 45 from #1b64be, the blue the urban outlines
# are drawn in. The set that came out is 30.3 apart internally, 33.3 from the
# nearest magma colour and 48.7 from the outline blue.
#
# WHY LIGHTNESS IS FENCED IN (Lab L 52-81). The first set this method produced
# included a dark green and a dark teal, and those two towns vanished where the
# surface is near its maximum, which is black - exactly the part of the map a
# reader is looking at. A patch outline has to be legible over the whole ramp,
# pale yellow to black, so none of these is dark and none is near-white. Light
# to dark carries no meaning here: the bar's POSITION says which patch holds
# most.
#
# Past eight, the colours are interpolated through the same set, which is a
# compromise - 09 and 10 draw at most `n_bars` = 8 bars, and patch_rows() keeps
# ten rows in the table for the record, not for the figure.
patch_palette <- c("#2DC000", "#3DC9FF", "#348B60", "#00DF90",
                   "#00E0DB", "#588A00", "#008A96", "#8FCB79")
patch_cols <- function(n, palette = patch_palette) {
  if (n < 1) return(character(0))
  if (n <= length(palette)) return(palette[seq_len(n)])
  grDevices::colorRampPalette(palette)(n)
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

# `fill_name` TITLES THE COLOUR BAR. A bar labelled "1 in 1M" with nothing
# saying what is 1 in a million was the state of every figure in this project
# until 2026-12-27; prob_fill_name() has existed for it all along.
# `highlight`: a SpatVector of patch polygons with a `col` column, drawn in that
# colour over the map. They are drawn one polygon at a time, with the colour as
# a CONSTANT and not as an aesthetic, so this adds no second colour scale to a
# panel that already has the probability fill.
#
# THE RING IS GONE (Anne Scharf, 2026-12-29: "In the map, highlighting the
# polygon is enough, remove the circle"). Each highlighted town also carried a
# ring on its peak cell, added that morning on the argument that an outline
# alone is invisible for a town a few cells across; with the patch colours now
# chosen to be nowhere near the map's palette, the outline carries it on its
# own, and two marks per town cluttered a panel that already has the start
# cross and the blue settlement outlines. `highlight_pts` is kept, unused by
# every caller, so the ring is one argument away if a very wide window needs
# it again.
urban_panel <- function(r, title, lims, win, outline = NULL, land = NULL,
                        centre = NULL, mark_start = FALSE,
                        fill_name = prob_fill_name(),
                        highlight = NULL, highlight_pts = NULL,
                        # x, y, label (and col): the rank of each highlighted
                        # patch, written on the map in a small white box, so a
                        # bar of panel E is found by its number and not by
                        # matching one green against another (2026-12-29)
                        highlight_labs = NULL,
                        # the colour of sea, out-of-range and exactly-zero
                        # cells; passed straight to scale_fill_prob(), and
                        # grey95 project-wide since 2026-12-29 (Anne Scharf) -
                        # the reasoning is in scale_fill_prob()
                        na_value = "grey95") {
  # CROP BEFORE DRAWING. geom_spatraster thins the WHOLE raster to `maxcell`
  # before coord_sf() zooms, so a zoomed panel of a 4-million-cell surface was
  # drawn at 4-5 km, not 1 km, and the near-source structure - the point of the
  # zoom - came out as blocks (fixed 2026-12-27).
  if (!is.null(win)) r <- terra::crop(x = r, y = win, snap = "out")
  p <- ggplot2::ggplot() +
    tidyterra::geom_spatraster(data = log10(terra::ifel(r <= 0, NA, r)),
                               maxcell = 5e5) +
    scale_fill_prob(lims = lims, name = fill_name, na_value = na_value)
  if (!is.null(land))
    p <- p + tidyterra::geom_spatvector(data = land, fill = NA, colour = "grey45",
                                        linewidth = 0.15)
  if (!is.null(outline))
    p <- p + tidyterra::geom_spatvector(data = outline, fill = NA,
                                        colour = "#1b64be", linewidth = 0.3)
  if (!is.null(highlight) && nrow(highlight))
    for (i in seq_len(nrow(highlight)))
      # 0.9, up from 0.7 the same day: the ring beside it is gone, so the
      # outline is now the only mark a highlighted town carries
      p <- p + tidyterra::geom_spatvector(data = highlight[i, ], fill = NA,
                                          colour = highlight$col[i],
                                          linewidth = 0.9)
  if (!is.null(highlight_labs) && nrow(highlight_labs))
    # a white box behind the number: the surface runs from pale yellow to
    # black, and bare text disappears into one end of it or the other.
    # THE NUMBER ITSELF IS BLACK (Anne Scharf, 2026-12-29). It was in the
    # patch's own colour, to tie it to its bar; but the colours are light by
    # construction - they have to read over the dark end of the ramp - and
    # light text in a small white box is the one place that backfires. The
    # outline beside it still carries the colour, and `col` is left in the
    # frame for a caller that wants it.
    p <- p + ggplot2::annotate(
      geom = "label", x = highlight_labs$x, y = highlight_labs$y,
      label = highlight_labs$label, colour = "black",
      # no `label.size`: this ggplot2 warns "Ignoring unknown parameters" for
      # it on an annotate() layer, and the box needs no border anyway
      # THE SIZE, twice decided (Anne Scharf, 2026-12-29): 2.5 was too small to
      # read on a 400 km window printed a page wide, 3.4 crowded the map and
      # hid the surface under the boxes, so 2.9 - and it is set HERE, in the
      # one panel function, so 09, 10 and the deliverable figure cannot drift
      # apart on it
      fill = "white", alpha = 0.85, size = 2.9, fontface = "bold",
      label.padding = ggplot2::unit(0.08, "lines"),
      label.r = ggplot2::unit(0.08, "lines"))
  if (!is.null(highlight_pts) && nrow(highlight_pts))
    # a white ring UNDER the coloured one: the surface runs from pale yellow to
    # black, and a single ring disappears into one end of it or the other
    p <- p +
      ggplot2::annotate(geom = "point", x = highlight_pts$x, y = highlight_pts$y,
                        shape = 21, size = 3.4, stroke = 1.1,
                        colour = "white", fill = NA, alpha = 0.9) +
      ggplot2::annotate(geom = "point", x = highlight_pts$x, y = highlight_pts$y,
                        shape = 21, size = 2.8, stroke = 1.2,
                        colour = highlight_pts$col, fill = NA)
  if (mark_start && !is.null(centre))
    p <- p + ggplot2::annotate(geom = "point", x = centre[1], y = centre[2],
                               shape = 3, size = 1.6, colour = "red")
  p +
    # pad_y keeps the bar off the panel's bottom edge: a wide, short window is
    # letterboxed inside a taller panel and the label was being clipped by it
    # (2026-12-27). The margin below does the same for the panel itself.
    ggspatial::annotation_scale(location = "bl", width_hint = 0.33, style = "ticks",
                                height = ggplot2::unit(0.12, "cm"), text_cex = 0.6,
                                line_width = 0.4, text_col = "grey20",
                                line_col = "grey20",
                                pad_x = ggplot2::unit(0.35, "cm"),
                                pad_y = ggplot2::unit(0.35, "cm")) +
    ggplot2::coord_sf(xlim = c(terra::xmin(win), terra::xmax(win)),
                      ylim = c(terra::ymin(win), terra::ymax(win)), expand = FALSE) +
    ggplot2::labs(title = title) +
    ggplot2::theme_void(base_size = 12) +
    ggplot2::theme(plot.title = ggplot2::element_text(size = 11, hjust = 0.5),
                   legend.text = ggplot2::element_text(size = 9.5),
                   legend.key.width = ggplot2::unit(0.4, "cm"),
                   legend.key.height = ggplot2::unit(0.7, "cm"),
                   legend.title = ggplot2::element_text(size = 9.5),
                   plot.margin = ggplot2::margin(2, 2, 6, 2))
}

# share of the surface in each zone, by day, one line per variant
# `show_variant = FALSE` drops the variant from the plot altogether - no colour
# legend and no variant in the line's identity (Anne Scharf, 2026-12-29): 09
# measures ONE variant, so a legend naming it was a legend with one entry and a
# label nobody outside the code reads. `y_label` names the y axis, which was
# NULL in every panel of 08 and 09 until that day.
# THE LINETYPES ARE THE PROJECT'S, NOT ggplot2's (Anne Scharf, 2026-12-29).
# Its default discrete set is solid, "22", "42" - two dash patterns differing
# only in dash length, so suburban and rural were one line at panel size. The
# suburban dash is "22", the SAME pattern the amount-in-town panel beside this
# one draws its suburban line with, so a reader carries one key across the two
# panels; rural is dotted, which cannot be mistaken for either.
#
# `caption` CAN BE TURNED OFF: NULL leaves it out, for the deliverable figures,
# where the explanation belongs in the LaTeX figure legend and would otherwise
# be printed twice in two typefaces (Anne Scharf, 2026-12-29). The pipeline's
# own figures are read on their own and keep it.
zone_linetypes <- c(urban = "solid", suburban = "22", rural = "dotted")
# AND A COLOUR EACH, so panels B and C can share ONE legend (Anne Scharf,
# 2026-12-29: "Panel B and C can share the legend, but it needs to be clear...
# each urban type gets also a colour and then it is clear"). The two panels
# drew three blue lines apiece and carried a legend apiece, which is the same
# key printed twice and still ambiguous at a glance.
#
# WHY A SEQUENTIAL RAMP AND NOT THREE SEPARATE HUES: the three classes are
# ORDERED - rural, suburban, urban is a gradient of built-up-ness, which is
# what DEGURBA measures - so a dark-to-light ramp of one hue says "more
# urban is darker" without a key. Blue, because the magma map ramp owns
# yellow-orange-black and panel D owns red; this is the project's own blue
# darkened and lightened.
#
# THE LINETYPES STAY. Colour and dash carry the same information twice, which
# is what keeps the panel readable in greyscale and to a colour-blind reader -
# the reason the dashes were chosen by hand in the first place.
zone_colours <- c(urban = "#08306b", suburban = "#2b7bba", rural = "#7fb9dd")
# both scales carry this name, so ggplot merges them into ONE key and
# patchwork can then collect that key across the two panels
zone_legend <- "degree of urbanisation"
zone_caption <- paste0(
  "grey lines: the share of the day's surface at which a town counts as reached ",
  "(0.1, 1, 5 and 10 %).\n",
  "There is no arrival date - only the first day the URBAN curve passes a line, ",
  "and whether it stays above it.")
zone_curve <- function(arr, levels = urban_levels, title, subtitle,
                       variant_labels = NULL, show_variant = TRUE,
                       y_label = NULL, caption = zone_caption,
                       linetypes = zone_linetypes) {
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
  # the level lines belong to the URBAN share - that is what first_day_table()
  # measures against them - so they are labelled as such rather than floating
  # across all three zones. They sit at the RIGHT edge: pinned to x = 1 they
  # landed on top of the y-axis labels (fixed 2026-12-27).
  xmax <- max(pl$day, na.rm = TRUE)
  p0 <- if (show_variant)
    ggplot2::ggplot(data = pl[!is.na(share)],
                    mapping = ggplot2::aes(x = day, y = 100 * share,
                                           colour = variant, linetype = zone))
  else
    ggplot2::ggplot(data = pl[!is.na(share)],
                    mapping = ggplot2::aes(x = day, y = 100 * share,
                                           linetype = zone, colour = zone))
  p0 +
    ggplot2::geom_hline(yintercept = 100 * levels, colour = "grey88", linewidth = 0.4) +
    ggplot2::annotate(geom = "text", x = xmax, y = 100 * levels,
                      label = paste0(100 * levels, " %"), hjust = 1.05, vjust = -0.4,
                      size = 2.9, colour = "grey45") +
    ggplot2::geom_line(linewidth = 0.8) +
    ggplot2::geom_point(size = 1.6) +
    ggplot2::scale_x_continuous(breaks = sort(unique(pl$day))) +
    ggplot2::scale_y_continuous(labels = function(v) paste0(v, " %")) +
    # see zone_linetypes above
    ggplot2::scale_linetype_manual(values = linetypes[zone_labels]) +
    # the colour is the zone's only when the variant is not using it
    (if (show_variant) NULL else
       ggplot2::scale_colour_manual(values = zone_colours[zone_labels])) +
    # `colour` is named only when there IS a colour aesthetic: passing the label
    # without it makes ggplot warn "Ignoring unknown labels" on every panel
    ggplot2::labs(title = title, subtitle = subtitle, x = "day post-infection",
                  y = y_label,
                  colour = if (show_variant) "variant" else zone_legend,
                  linetype = zone_legend,
                  # SAYS WHAT THE GREY LINES ARE (Anne Scharf, 2026-12-29: "I
                  # do not understand that line, what is 'reached' levels?").
                  # It used to say 'the "reached" levels', which names a
                  # convention of ours without explaining it. They are the four
                  # thresholds of `urban_levels`: the model gives a probability
                  # surface and so has no arrival date, and "the virus has
                  # reached a town" is only defined once a share is stated
                  # (0.1 % is the headline, question 5.5). first_day_table()
                  # reports the first day the URBAN curve passes each, which is
                  # why they are read against that curve and not the other two.
                  # The default is `zone_caption` above; NULL leaves it out.
                  caption = caption) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(panel.grid.minor = ggplot2::element_blank(),
                   legend.position = "right",
                   plot.title = ggplot2::element_text(face = "bold", size = 11),
                   plot.subtitle = ggplot2::element_text(size = 8.5, colour = "grey30"),
                   plot.caption = ggplot2::element_text(size = 7.5, colour = "grey45",
                                                        hjust = 0))
}

# WHICH SPECIES PUTS THE VIRUS IN TOWN, day by day (Anne Scharf, 2026-12-28,
# restoring the per-species curves of archive/scripts/10_urban_arrival.R).
#
# `arr` is 07's community_species_urban.csv for ONE site: one row per species
# and day. `measure` is the column to draw, `community` an optional data.table
# of the same shape for the community surface, drawn in black on top.
#
# Only the `top_n` species are coloured and labelled; the rest are grey lines
# with no legend entry. They are ranked on each species' OWN MAXIMUM over the
# days, never on the last day: a species whose viraemic window closed early is
# absent from the last day altogether, so ranking there picks the species with
# the longest window rather than the one that got closest to a town - the
# mistake the archived script recorded, where it coloured the mallard and left
# a blackbird four times higher in grey.
species_curve <- function(arr, measure = "share_urban", top_n = 6,
                          community = NULL, levels = urban_levels,
                          title, subtitle, y_label = NULL) {
  pl <- data.table::copy(arr)
  if (!measure %in% names(pl) || !nrow(pl))
    return(ggplot2::ggplot() + ggplot2::theme_void() +
             ggplot2::labs(title = title, subtitle = "no per-species table on disk"))
  pl[, y := get(measure)]
  pl <- pl[is.finite(y)]
  if (!nrow(pl))
    return(ggplot2::ggplot() + ggplot2::theme_void() +
             ggplot2::labs(title = title, subtitle = "no species reaches an urban or suburban cell"))
  lab_of <- if ("species_ebird_2024" %in% names(pl)) "species_ebird_2024" else "species"
  pl[, who := get(lab_of)]
  top <- head(pl[, .(top = max(y, na.rm = TRUE)), by = who][order(-top)]$who, top_n)
  pl[, shown := who %in% top]
  xmax <- max(pl$day, na.rm = TRUE)

  p <- ggplot2::ggplot(mapping = ggplot2::aes(x = day, y = 100 * y))
  if (!is.null(levels))
    p <- p +
      ggplot2::geom_hline(yintercept = 100 * levels, colour = "grey88", linewidth = 0.4) +
      ggplot2::annotate(geom = "text", x = xmax, y = 100 * levels,
                        label = paste0(100 * levels, " %"), hjust = 1.05,
                        vjust = -0.4, size = 2.7, colour = "grey45")
  p <- p +
    ggplot2::geom_line(data = pl[shown == FALSE],
                       mapping = ggplot2::aes(group = who),
                       colour = "grey85", linewidth = 0.3) +
    ggplot2::geom_line(data = pl[shown == TRUE],
                       mapping = ggplot2::aes(colour = who), linewidth = 0.8) +
    ggplot2::geom_point(data = pl[shown == TRUE],
                        mapping = ggplot2::aes(colour = who), size = 1.5)
  # the end labels are repelled vertically: species that finish at a similar
  # share overprint each other at the line's exact y
  lastd <- pl[shown == TRUE][, .SD[which.max(day)], by = who]
  p <- p + ggrepel::geom_text_repel(
    data = lastd, mapping = ggplot2::aes(label = who, colour = who),
    size = 3, show.legend = FALSE, direction = "y", hjust = 0, nudge_x = 0.12,
    segment.size = 0.25, segment.colour = "grey70", min.segment.length = 0,
    box.padding = 0.12, max.overlaps = Inf)
  if (!is.null(community) && nrow(community)) {
    cm <- data.table::copy(community)
    cm[, y := get(measure)]
    p <- p +
      ggplot2::geom_line(data = cm[is.finite(y)], linewidth = 1.1, colour = "grey15") +
      ggplot2::geom_point(data = cm[is.finite(y)], size = 1.9, colour = "grey15")
  }
  p +
    ggplot2::scale_x_continuous(breaks = sort(unique(pl$day)),
                                expand = ggplot2::expansion(mult = c(0.03, 0.3))) +
    ggplot2::scale_y_continuous(labels = function(v) paste0(v, " %")) +
    ggplot2::scale_colour_viridis_d(option = "turbo", begin = 0.08, end = 0.92,
                                    guide = "none") +
    ggplot2::labs(title = title, subtitle = subtitle, x = "day post-infection",
                  y = y_label,
                  # THE BLACK LINE IS NOT THE SAME QUANTITY as the coloured
                  # ones, and the caption says so (2026-12-28). A species line
                  # is its OWN surface, unweighted, so it exists from day 1 and
                  # does not depend on the run's composition; the community
                  # line is the weighted surface, so it starts when the first
                  # bird turns infectious and falls when the last stops. They
                  # share a panel because they answer the same question about
                  # the same places, not because they are on the same scale.
                  caption = paste0("one line per species, the ", top_n,
                                   " highest coloured and named\n",
                                   "black = the whole community, which is the ",
                                   "WEIGHTED surface: it starts later and falls ",
                                   "earlier than the unweighted species lines")) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(panel.grid.minor = ggplot2::element_blank(),
                   plot.title = ggplot2::element_text(face = "bold", size = 11),
                   plot.subtitle = ggplot2::element_text(size = 8.5, colour = "grey30"),
                   plot.caption = ggplot2::element_text(size = 7.5, colour = "grey45",
                                                        hjust = 0))
}

# WHICH SPECIES CARRIES THE VIRUS HOW FAR (Anne Scharf, 2026-12-28, restoring
# the per-day stacked bars of archive/scripts/09_community_surface.R - they went
# missing when that script was split into today's 07 and 09).
#
# `contrib` is 07's community_contribution.csv for ONE site: one row per
# species, day and distance band, with `share`, the band's share of that day's
# weighted community surface. One facet per day, one stack per band.
#
# The top `top_n` species by total mass are coloured and named; every other
# species is one grey block labelled with how many of them there are, so the
# bars still add to the day's whole and nothing is silently dropped.
# `y_label` and `x_label`: the axes were unlabelled until 2026-12-29
contribution_bars <- function(contrib, top_n = 8, title, subtitle,
                              y_label = NULL, x_label = NULL) {
  if (is.null(contrib) || !nrow(contrib))
    return(ggplot2::ggplot() + ggplot2::theme_void() +
             ggplot2::labs(title = title,
                           subtitle = "community_contribution.csv holds no row for this site"))
  d <- data.table::copy(contrib)
  lab_of <- if ("species_ebird_2024" %in% names(d)) "species_ebird_2024" else "species"
  d[, who := get(lab_of)]
  top <- head(d[, .(m = sum(mass, na.rm = TRUE)), by = who][order(-m)]$who, top_n)
  n_other <- data.table::uniqueN(d$who) - length(top)
  olab <- sprintf("other species (%d)", n_other)
  d[, who_f := data.table::fifelse(who %in% top, who, olab)]
  d <- d[, .(share = sum(share, na.rm = TRUE)), by = .(day, band, who_f)]
  # THE BANDS ARE ORDERED BY DISTANCE, not alphabetically: as characters
  # "10-50 km" sorts before "1-10 km", which would draw the axis out of order.
  # The order is taken from the leading number of each label, so this does not
  # need 07's `band_lab` to be repeated here and cannot drift from it.
  blev <- unique(d$band)
  blev <- blev[order(as.numeric(sub("^[^0-9]*([0-9.]+).*$", "\\1", blev)))]
  d[, band_f := factor(band, levels = blev)]
  # an ORDERED factor, not sprintf: facetting on the character vector sorts the
  # panels alphabetically, so past 9 days it reads Day 1, Day 10, Day 2
  d[, day_f := factor(day, levels = sort(unique(day)),
                      labels = sprintf("Day %d", sort(unique(day))))]
  lv   <- c(top, if (n_other > 0) olab)
  d[, who_f := factor(who_f, levels = lv)]
  cols <- stats::setNames(
    c(viridisLite::turbo(n = length(top), begin = 0.08, end = 0.92),
      if (n_other > 0) "grey75"), lv)
  ggplot2::ggplot(data = d[share > 0],
                  mapping = ggplot2::aes(x = band_f, y = 100 * share, fill = who_f)) +
    ggplot2::geom_col(width = 0.72) +
    ggplot2::facet_wrap(~ day_f, nrow = 1) +
    ggplot2::scale_fill_manual(values = cols, name = NULL) +
    ggplot2::scale_y_continuous(labels = function(v) paste0(v, " %"),
                                expand = ggplot2::expansion(mult = c(0, 0.08))) +
    ggplot2::labs(title = title, subtitle = subtitle, x = x_label, y = y_label) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(panel.grid.major.x = ggplot2::element_blank(),
                   panel.grid.minor = ggplot2::element_blank(),
                   axis.text.x = ggplot2::element_text(angle = 45, hjust = 1, size = 8),
                   legend.position = "top",
                   legend.text = ggplot2::element_text(face = "italic", size = 9),
                   plot.title = ggplot2::element_text(face = "bold", size = 11),
                   plot.subtitle = ggplot2::element_text(size = 8.5, colour = "grey30"))
}

# THE SAME QUESTION OF A WHOLE CLASS: "is an infectious bird in an urban cell
# ANYWHERE?" (Anne Scharf, 2026-12-29, choosing it over the summed arrival
# probability panel C drew until then)
#
# Built exactly like the town-level probability below, from 07's per-species
# table `community_species_urban.csv`, which has been written since 2026-12-28
# and needs no new run: `mass_urban` is one species' own (normalised) surface
# summed over the urban cells of the window, so (P x f) x mass is the chance
# that species has an infectious bird in SOME urban cell that day - its cells
# are mutually exclusive for one bird - and the eBird index A(s) enters as the
# exponent, as 07's maps count birds.
#
# THE THREE CLASSES ARE SEPARATE LINES (not urban + suburban as one): the
# gradient from rural to urban is the point of the figure, and the union hides
# it. The linetypes are panel B's, so the two panels share one key.
#
# WHAT TO WATCH: this saturates. Five species already put Haringvliet's day-3
# rural class at 100.0 % and urban at 95.7 %; with the full community all three
# classes will pin to the top on the peak days and the panel will separate only
# the early and late days. That is a true statement about a community of
# hundreds of birds a few km from the Randstad, but if it has to discriminate,
# the alternatives are a log axis on 1 - p, or drawing `p_one` (one infectious
# bird per species) beside it.
zone_probs <- function(su) {
  if (is.null(su) || !nrow(su)) return(NULL)
  need <- c("epi_weight_prob", "abundance", "mass_urban", "mass_suburban", "mass_rural")
  if (!all(need %in% names(su))) return(NULL)
  pz <- function(m, a) 1 - (1 - pmin(m, 1))^a      # one species, A(s) birds
  su[, .(urban    = 1 - prod(1 - pz(epi_weight_prob * mass_urban,    abundance)),
         suburban = 1 - prod(1 - pz(epi_weight_prob * mass_suburban, abundance)),
         rural    = 1 - prod(1 - pz(epi_weight_prob * mass_rural,    abundance)),
         n_species = .N), by = day][order(day)]
}

# `fixed_scale` IS NOT COSMETIC (2026-12-29). A community counted through its
# abundances saturates - five species put a class at 100 % - so its axis must
# be the whole 0-1 range or the panel flatters itself. A ONE-BIRD reading (08,
# and the show case's cases 1-3) is a few per cent by construction, and on a
# 0-1 axis it is a flat line on the floor that says "nothing happens" of a day
# when the bird has a 1-in-30 chance of being over a town. So the scale
# follows the quantity: fixed for a population, free for one bird. Whoever
# calls this says which, and never the data.
zone_prob_curve <- function(zp, title, subtitle, y_label = "probability",
                            fixed_scale = TRUE, linetypes = zone_linetypes) {
  if (is.null(zp) || !nrow(zp))
    return(ggplot2::ggplot() + ggplot2::theme_void() +
             ggplot2::labs(title = title,
                           subtitle = "no per-species table - run 07 again"))
  pl <- data.table::melt(zp, id.vars = "day",
                         measure.vars = zone_labels,
                         variable.name = "zone", value.name = "p")
  pl[, zone := factor(zone, levels = zone_labels)]
  ggplot2::ggplot(pl, ggplot2::aes(x = day, y = p, linetype = zone, colour = zone)) +
    ggplot2::geom_line(linewidth = 0.8) +
    ggplot2::geom_point(size = 1.6) +
    ggplot2::scale_linetype_manual(values = linetypes[zone_labels]) +
    ggplot2::scale_colour_manual(values = zone_colours[zone_labels]) +
    ggplot2::scale_x_continuous(breaks = sort(unique(pl$day))) +
    ggplot2::scale_y_continuous(limits = if (fixed_scale) c(0, 1) else c(0, NA),
                                labels = function(v) paste0(signif(100 * v, 3), " %")) +
    # THE SAME TWO SCALE NAMES AS PANEL B, so the keys merge and patchwork can
    # collect them into one legend for the pair (2026-12-29)
    ggplot2::labs(title = title, subtitle = subtitle, x = "day post-infection",
                  y = y_label, linetype = zone_legend, colour = zone_legend) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(panel.grid.minor = ggplot2::element_blank(),
                   legend.position = "right",
                   plot.title = ggplot2::element_text(face = "bold", size = 11),
                   plot.subtitle = ggplot2::element_text(size = 8.5, colour = "grey30"))
}

# THE SAME QUESTION OF ONE SPECIES, AND WHY IT NEEDS NO TABLE AT ALL
# (Anne Scharf, 2026-12-29: "also update panel C in 8")
#
# 08 measures ONE species, and the surface it measures is already that
# species' own probability surface: for the viraemic variants p_d x P(s) x
# f(s,d), for the others p_d alone. A bird is in exactly one cell, so summing
# that surface over the urban cells is NOT a sum of probabilities the way the
# community surface is - it is the chance that this bird is in SOME urban cell
# that day. `mass_urban` therefore already IS what 09 builds per species and
# calls `a_s`; 08 needs neither 07's per-species table nor an abundance.
#
# WHAT THIS IS AND IS NOT. It is `p_one` of patch_probs(): ONE infected bird,
# the bird the whole of 06 and 08 follows. 09's panel C counts every bird of
# the community through the eBird index A(s); this one cannot and must not -
# 08's chain starts from a single infected individual, and raising it to a
# population would be inventing the population that 08 deliberately leaves out.
# So the two panels C are the same quantity asked of a different flock, and
# their titles say which.
#
# THE GUARD. The masses are a probability only on a surface that sums to at
# most 1. A variant measured on the absolute surface (expected infectious
# bird-days) would give numbers above 1 under a probability axis, so anything
# over 1 returns NULL and the caller keeps the summed curve.
zone_probs_one <- function(arr) {
  if (is.null(arr) || !nrow(arr)) return(NULL)
  need <- c("day", "mass_urban", "mass_suburban", "mass_rural")
  if (!all(need %in% names(arr))) return(NULL)
  z <- arr[, .(urban = sum(mass_urban), suburban = sum(mass_suburban),
               rural = sum(mass_rural)), by = day][order(day)]
  m <- suppressWarnings(max(unlist(z[, zone_labels, with = FALSE]), na.rm = TRUE))
  if (!is.finite(m) || m > 1 + 1e-9) return(NULL)
  z
}

# THE CURVE THAT IS NOT A PROBABILITY, in one place (2026-12-29)
#
# The sum of a probability surface over a class's cells is the EXPECTED NUMBER
# OF CELLS of that class holding an infectious bird - exact, by linearity, and
# needing no independence assumption. It is what panel C drew everywhere until
# the per-species tables made the real probability available (question 7.23),
# and it is still what is drawn when a result folder predates them.
#
# It lived as four near-identical blocks of ggplot in 08, 09, 10 and the
# deliverable script, which is how the four of them came to carry three
# different axis labels for one quantity. One function, one label.
zone_mass_curve <- function(arr, title, subtitle = "the same sums undivided",
                            y_label = NULL, zones = c("urban", "suburban"),
                            linetypes = zone_linetypes) {
  mv <- paste0("mass_", zones)
  mv <- mv[mv %in% names(arr)]
  if (!length(mv)) return(ggplot2::ggplot() + ggplot2::theme_void())
  pl <- data.table::melt(data = arr, id.vars = "day", measure.vars = mv,
                         variable.name = "zone", value.name = "mass")
  pl[, zone := factor(x = zone, levels = mv, labels = sub("^mass_", "", mv))]
  ggplot2::ggplot(pl, ggplot2::aes(x = day, y = mass, linetype = zone,
                                   colour = zone)) +
    ggplot2::geom_line(linewidth = 0.8) +
    ggplot2::geom_point(size = 1.6) +
    # THE SAME KEY AS PANEL B: suburban is "22" and the same blue in both, so a
    # reader learns the key once and the two panels can share one legend
    ggplot2::scale_linetype_manual(values = linetypes[levels(pl$zone)]) +
    ggplot2::scale_colour_manual(values = zone_colours[levels(pl$zone)]) +
    ggplot2::scale_x_continuous(breaks = sort(unique(pl$day))) +
    ggplot2::labs(title = title, subtitle = subtitle, x = "day post-infection",
                  y = if (is.null(y_label))
                    "expected # of 1 km cells\nwith an infectious bird" else y_label,
                  linetype = zone_legend, colour = zone_legend) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(panel.grid.minor = ggplot2::element_blank(),
                   legend.position = "right",
                   plot.title = ggplot2::element_text(face = "bold", size = 11),
                   plot.subtitle = ggplot2::element_text(size = 8.5, colour = "grey30"))
}

# A TOWN-LEVEL PROBABILITY, AND WHY IT NEEDS ITS OWN TABLE (question 7.23,
# 2026-12-29)
#
# patch_bars() draws a SUM: the community surface added up over a town's cells,
# which leaves the 0-1 scale (Rotterdam, day 3: 3.56 over 1 413 cells) and was
# read as a percentage. The chance that the virus is SOMEWHERE in a town cannot
# be recovered from that sum - adding cells double-counts the species, and
# multiplying (1 - p) over cells assumes the cells are independent, which they
# are not: one bird is in exactly one cell.
#
# It has to be built PER SPECIES, which is why 07 writes
# `community_species_patch.csv`:
#
#   z_s    this species' own (normalised) surface summed over the patch. Its
#          cells ARE mutually exclusive for one bird, so this is a probability.
#   a_s  = P(s) x f(s,d) x z_s   the chance species s has an infectious bird
#          somewhere in that town that day.
#
# and the two readings of the community, which differ only in whether the
# eBird index is used as a bird count:
#
#   p_one = 1 - prod_s (1 - a_s)              one infectious bird per species
#   p_pop = 1 - prod_s (1 - (1 - (1-a_s)^A_s))  A_s birds each, as the MAPS
#                                               count them (07's `pow`)
#
# p_one is the bar and p_pop the diamond beside it, because A_s is a RELATIVE
# index and not a head count: used as an exponent it saturates - Haringvliet's
# Randstad patch is 6 % on the bar and 94 % on the diamond with five species -
# so a chart of p_pop alone would say "certain" for every town that matters and
# rank nothing. Drawing both puts the abundance assumption on the page instead
# of inside it.
patch_probs <- function(sp_patch, patches, day, n = 8L) {
  # `..day` would be data.table's up-one-frame operator and the argument is
  # called `day` like the column: take the subset with the argument renamed
  d0 <- day
  x <- sp_patch[day == d0]
  if (!nrow(x)) return(NULL)
  x <- data.table::copy(x)
  x[, a := pmin(epi_weight_prob * z, 1)]
  P <- x[, .(p_one = 1 - prod(1 - a),
             p_pop = 1 - prod(1 - (1 - (1 - a)^abundance)),
             n_species = .N), by = pid]
  P <- merge(P, patches, by = "pid", all.x = TRUE)
  # ordered by what is DRAWN, which is p_pop since 2026-12-29
  data.table::setorder(P, -p_pop)
  P[seq_len(min(n, .N))]
}

# the same bars as patch_bars(), on the probability of patch_probs()
patch_prob_bars <- function(pp, cols = NULL, title, subtitle, fixed_scale = TRUE,
                            x_label = "probability an infectious bird is in the town") {
  if (is.null(pp) || !nrow(pp))
    return(ggplot2::ggplot() + ggplot2::theme_void() +
             ggplot2::labs(title = title,
                           subtitle = "no species reaches an urban or suburban cell"))
  pp <- data.table::copy(pp)
  if (!"place" %in% names(pp)) pp[, place := NA_character_]
  pp[, where := data.table::fifelse(
    is.na(place) | place == "",
    sprintf("%.2f %s %.2f %s", abs(lon), ifelse(lon < 0, "W", "E"),
            abs(lat), ifelse(lat < 0, "S", "N")), as.character(place))]
  pp[, lab := sprintf("%d · %s\n%.0f km away%s", seq_len(.N), where, dist_km,
                      ifelse(is.na(people), "",
                             sprintf(", %s people",
                                     format(round(people), big.mark = " "))))]
  # THE BARS ARE p_pop (Anne Scharf, 2026-12-29: "lets just use the population
  # values (diamonds). but substitute the diamonds for bars ... it is a clearer
  # message"). Until that moment the bar was p_one and p_pop a diamond beside
  # it; two quantities in one panel asked the reader to hold both, and the one
  # the MAPS count is p_pop. p_one is still computed and still in the returned
  # table - it is the conservative reading, one infectious bird per species -
  # and it is what to fall back on if the saturation below becomes a problem.
  g0 <- if (!is.null(cols)) {
    pp[, col := cols[seq_len(.N)]]
    ggplot2::ggplot(pp, ggplot2::aes(x = stats::reorder(lab, p_pop), y = p_pop,
                                     fill = stats::reorder(lab, p_pop))) +
      ggplot2::geom_col(width = 0.7) +
      ggplot2::scale_fill_manual(values = stats::setNames(pp$col, pp$lab),
                                 guide = "none")
  } else
    ggplot2::ggplot(pp, ggplot2::aes(x = stats::reorder(lab, p_pop), y = p_pop)) +
      ggplot2::geom_col(fill = "#1b64be", width = 0.7)
  # THE VALUE AT THE END OF EACH BAR (Anne Scharf, 2026-12-29: "keep it 0-1,
  # but at the end of each bar add the % number so the values can be read").
  # The 0-1 axis is what makes two sites comparable - Haringvliet's top town is
  # 98 %, Doñana's 5.8 % - and it is exactly what makes the small site's bars
  # unreadable. The number restores the reading without giving up the scale.
  #
  # INSIDE A LONG BAR, OUTSIDE A SHORT ONE - and only on the FIXED axis. There
  # the range is 0-1 whatever the data, so a bar past 0.82 leaves no room for a
  # label beside it and the label goes inside, in white. On the free axis there
  # is no such ceiling: the top bar defines the range, so every label sits
  # outside and the panel simply carries 25 % of headroom for them. Putting the
  # top one inside there would be worse, not better - the bar colours are light
  # by construction, because they must read over the dark end of the map ramp,
  # and white on a light bar is unreadable (which is how the first version of
  # this clipped "0.33 %" to "0.3" at the panel edge).
  pp[, lab_p := data.table::fifelse(
    100 * p_pop >= 10, sprintf("%.0f %%", 100 * p_pop),
    data.table::fifelse(100 * p_pop >= 1, sprintf("%.1f %%", 100 * p_pop),
                        sprintf("%.2g %%", 100 * p_pop)))]
  inside <- fixed_scale & (pp$p_pop > 0.82)
  g0 <- g0 + ggplot2::geom_text(
    data = pp, ggplot2::aes(x = stats::reorder(lab, p_pop), y = p_pop,
                            label = lab_p),
    hjust = ifelse(inside, 1.12, -0.18),
    colour = ifelse(inside, "white", "grey20"), size = 2.9)

  g0 +
    ggplot2::coord_flip() +
    # the same rule as zone_prob_curve(): the whole 0-1 range for a population,
    # the data's own range for a one-bird reading
    ggplot2::scale_y_continuous(
      limits = if (fixed_scale) c(0, 1) else c(0, NA),
      breaks = if (fixed_scale) seq(0, 1, 0.25) else ggplot2::waiver(),
      labels = function(v) paste0(signif(100 * v, 3), " %"),
      # 0.35, not 0.25: the longest label is about a third of the top bar's own
      # length ("0.092 %"), and at 0.25 the "%" of the top one was clipped by
      # the panel edge
      expand = ggplot2::expansion(mult = c(0, if (fixed_scale) 0 else 0.35))) +
    ggplot2::labs(title = title, subtitle = subtitle, x = NULL, y = x_label) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(panel.grid.major.y = ggplot2::element_blank(),
                   panel.grid.minor = ggplot2::element_blank(),
                   axis.text.y = ggplot2::element_text(size = 8),
                   plot.title = ggplot2::element_text(face = "bold", size = 11),
                   plot.subtitle = ggplot2::element_text(size = 8.5, colour = "grey30"))
}

# the top patches of one day, as a bar chart
# `cols`: one colour per bar, in the table's own order, which is the colour the
# same patch is drawn in on the map (2026-12-29). NULL keeps the old single
# blue, which is what 08 still passes.
patch_bars <- function(pt, title, subtitle, unit_label, cols = NULL) {
  if (is.null(pt) || !nrow(pt))
    return(ggplot2::ggplot() + ggplot2::theme_void() +
             ggplot2::labs(title = title,
                           subtitle = "the surface never reaches an urban or suburban cell"))
  pt <- data.table::copy(pt)
  # THE NAME IF THERE IS ONE (2026-12-29). `place` comes from name_patches();
  # a table written before that, or a patch with no populated place within its
  # own radius, keeps the coordinates it always had.
  if (!"place" %in% names(pt)) pt[, place := NA_character_]
  pt[, where := data.table::fifelse(
    is.na(place) | place == "",
    sprintf("%.2f %s %.2f %s", abs(lon), ifelse(lon < 0, "W", "E"),
            abs(lat), ifelse(lat < 0, "S", "N")),
    as.character(place))]
  # NUMBERED, 1 = the patch holding most (Anne Scharf, 2026-12-29: "the colors
  # used in E cannot be told appart, it is difficult now to identify which is
  # which on the map"). Eight colours that all avoid the map's own palette are
  # necessarily eight shades of the same cool quarter of the wheel, so colour
  # alone could not carry the matching. The number does: the same one is drawn
  # on that town's outline on the map (patch_labels() -> urban_panel()).
  # Colour now groups rather than identifies, and the figure survives greyscale
  # printing and colour blindness, which it did not before.
  #
  # The rows arrive in mass order - patch_rows() sorts them - so the row index
  # IS the rank, and the bars are drawn in that order too.
  # two patches can take the same name (a town split by a gap in the mask):
  # the distance on the second line keeps the bars apart
  pt[, lab := sprintf("%d · %s\n%.0f km away%s", seq_len(.N), where, dist_km,
                      ifelse(is.na(people), "",
                             sprintf(", %s people",
                                     format(round(people), big.mark = " "))))]
  if (!is.null(cols)) {
    pt[, col := cols[seq_len(.N)]]
    g0 <- ggplot2::ggplot(
      data = pt,
      mapping = ggplot2::aes(x = stats::reorder(lab, mass), y = mass,
                             fill = stats::reorder(lab, mass))) +
      ggplot2::geom_col(width = 0.7) +
      ggplot2::scale_fill_manual(
        values = stats::setNames(pt$col, pt$lab), guide = "none")
  } else {
    g0 <- ggplot2::ggplot(
      data = pt,
      mapping = ggplot2::aes(x = stats::reorder(lab, mass), y = mass)) +
      ggplot2::geom_col(fill = "#1b64be", width = 0.7)
  }
  g0 +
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
