### E4Warning
### Spillover
### SIDE SCRIPT (not part of the pipeline, nothing downstream reads it)
### The convolution chain from ONE PIXEL, 5 days, on the SYNTHETIC kernels whose
### truth is known: the closed-form identities the chain must satisfy, checked
### where the right answer can be written down. 06 runs the same identities on
### the real species. Needs side_synthetic_kernels.R first.
### Authors: Anne K Scharf
###
### NOT a pipeline step. It is how the convolution is understood and checked
### before any real species, any habitat and any epidemiology are involved.
### Rebuilt from the archived `check_10_start_point.R` (one pixel, kernel only)
### for the six synthetic species of `side_synthetic_kernels.R`.
###
### WHAT IT DOES, per species, for 5 days:
###
###   roost_d = roost_(d-1) (*) K_roost     where the bird SLEEPS at the end of
###                                         day d. THIS is what day d+1 starts
###                                         from.
###   reach_d = roost_d     (*) K_move      the MAP of day d - a read-out, and
###                                         a dead end. Nothing is ever
###                                         convolved from it.
###
### The two kernels come from one fit: K_roost is the fitted excursion mixed
### with a point mass `stay` at the origin, K_move the plain excursion.
###
### WHY THE CHAIN HAS TWO LEVELS. The fitted distance is an excursion radius
### from the night roost, not a displacement - a bird that flies 15 km to feed
### and comes home is recorded as a 15 km step but has not moved (kernel
### developer, 2026-12-16). Chaining the reach would treat every commute as a
### relocation, start each day one excursion too far out, and make the roost
### random-walk at foraging speed.
###
### KERNEL ONLY. There is no habitat suitability here and therefore no land
### mask: these six species have no suitability maps, and the point is to see
### what the KERNEL does. Probability sits on the sea if that is where the
### kernel puts it. The habitat-weighted day belongs with the pipeline.
###
### WHY THE SYNTHETIC SPECIES AND NOT REAL ONES. The truth is known. Each of
### the six was drawn from a lognormal whose median, tail and roost fidelity
### were chosen to be a measured extreme of the 191 delivered species
### (`04_kernel_steps.R`), so a surprise in a figure is the code, never
### the data. Two cases are exact in closed form and are the real check:
###
###   stay = 1  (longifidelis, brevifidelis, caudafidelis)
###             the roost NEVER moves, so roost_d = roost_0 = the start pixel
###             for every d, and every day's reach map is the SAME single
###             excursion around that pixel. Day 5 must equal day 1 exactly.
###   stay = 0  (longivagans, brevivagans, caudavagans)
###             the roost moves every night, so roost_d is the d-fold
###             convolution of the excursion kernel with itself. Its spread
###             must grow as sqrt(d) - a random walk - not as d.
###
### Both are asserted at the end of the run, not left to the eye.
###
### AN ARTEFACT TO READ THE SHORT PAIR WITH. For a species whose whole kernel
### is sub-kilometre, "never the same roost" was written by conditioning its
### roost move on clearing the 0.5 km threshold, which only 1 % of its own
### kernel does. Its roost moves therefore pile up just above 0.5 km - about
### one grid cell a night - rather than spreading over the kernel. That is the
### threshold, not a behaviour; it is in every figure caption this script
### writes, from `p_move_above_stay_km` in the truth table.
###
### Inputs
###   spillover/local/kernels_synthetic/            (side_synthetic_kernels.R)
###   spillover/results/kernels/kernels_synthetic_ranges.csv
###                                                 (04_kernel_steps.R)
###   spillover/data/grid_template_1km.tif          geometry only - the ~1 km
###                                                 lat/lon grid and nothing else
###
### Outputs, into spillover/results/checks/convolution_synthetic/{start tag}/
###   chain_{species}_roost{d}.tif   what day d+1 starts from
###   chain_{species}_reach{d}.tif   the map of day d
###   chain_stats.csv                per species per day
###   chain_maps_{species}.png       roost row and reach row, days 1..5
###   chain_curves.png               spread against day, all six species
###   chain_checks.csv               the closed-form assertions and their result
###
### HPC: No. Minutes. The long pair dominates: a ~475 km window is a 1283 x 1283
### kernel and a surface of a few million cells.
###
### Run from the project folder (E4W/):
###   Rscript spillover/scripts/side_check_convolution.R
###   Rscript spillover/scripts/side_check_convolution.R --days=3 --species="Synthavis brevivagans"
###   Rscript spillover/scripts/side_check_convolution.R --start=-6.3033,36.9445

suppressPackageStartupMessages({
  library(data.table)
  library(terra)
  library(ggplot2)
  library(patchwork)
})

source(file.path("spillover", "scripts", "00_kernel_functions.R"))

args <- commandArgs(trailingOnly = TRUE)
arg_val <- function(flag, default) {
  a <- grep(sprintf("^--%s=", flag), args, value = TRUE)
  if (length(a)) sub(sprintf("^--%s=", flag), "", a[1]) else default
}

kernel_dir <- arg_val("kernels", file.path("spillover", "local", "kernels_synthetic"))
stats_file <- arg_val("stats", file.path("spillover", "results", "kernels",
                                         sprintf("%s_ranges.csv", basename(kernel_dir))))
truth_file <- file.path(kernel_dir, "synthetic_kernel_truth.csv")
grid_file  <- file.path("spillover", "data", "grid_template_1km.tif")
n_days     <- as.integer(arg_val("days", 5L))
sp_arg     <- arg_val("species", NA_character_)
start_arg  <- arg_val("start", "0,0")   # THE ORIGIN, not a real place. This is a
                                        # conceptual check of the convolution, so
                                        # it should not look like a result for
                                        # Donana. At the equator the cell is also
                                        # square (dx == dy), so nothing in the
                                        # picture is a latitude artefact.
                                        # Pass --start=lon,lat for a real pixel.
# --- constants shared with the pipeline; keep equal to 00_settings.R ----------
L_km       <- 50 / 1000     # lower truncation of the fits
min_p      <- 1e-12         # cells below this are dropped and the surface renormalised
tail_rule  <- "quantile_obs"  # cut the tail at an observed quantile, not a fitted one
R_earth_km <- 6371.0088
fit_key    <- "3_active_moves_cleaned_filter_nsd_sl_max"

stopifnot(dir.exists(kernel_dir))
if (!file.exists(stats_file))
  stop("no step statistics at ", stats_file,
       "\n  run: Rscript spillover/scripts/04_kernel_steps.R --kernels=", kernel_dir)

#-------------------------------------------------------------------------------
# the grid, and the one pixel the chain starts from

start_xy <- as.numeric(strsplit(start_arg, ",")[[1]])
if (length(start_xy) != 2 || anyNA(start_xy)) stop("--start must be lon,lat")
start_tag <- if (all(start_xy == 0)) "origin_0_0" else
  sprintf("p%+d_%+d", round(start_xy[1] * 1e4), round(start_xy[2] * 1e4))

# The CELL SIZE comes from the project grid; the POSITION does not. A drawn
# species has no home, so the start cell is centred exactly on the requested
# point rather than snapped to a template cell. That is also what lets the
# check run at 0,0, which lies outside the European template's extent.
template     <- rast(grid_file)        # GEOMETRY ONLY - no values are read
rs           <- res(template)
start_centre <- start_xy
# cell size in km at this latitude. The kernel matrix is built once per species
# for THIS cell size and used over the whole surface; on a lat/lon grid cells
# narrow towards the north, so a surface reaching far north is convolved at a
# slightly wrong scale (open question 6.4).
dy_km <- rs[2] * pi / 180 * R_earth_km
dx_km <- rs[1] * pi / 180 * R_earth_km * cos(start_centre[2] * pi / 180)

out_dir <- file.path("spillover", "results", "checks", "convolution_synthetic", start_tag)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

cat("start pixel  ", if (all(start_xy == 0)) "0, 0 (the origin, not a real place)"
                     else sprintf("%.4f, %.4f", start_centre[1], start_centre[2]),
    sprintf("  (cell %.3f x %.3f km)\n", dx_km, dy_km))
cat("days         ", n_days, "\n")
cat("out          ", out_dir, "\n\n")

#-------------------------------------------------------------------------------
# the species: the fitted kernel, the observed tail cut, the roost fidelity

st <- fread(stats_file)
species <- sort(st$species)
if (!is.na(sp_arg)) {
  species <- intersect(species, trimws(strsplit(sp_arg, ",")[[1]]))
  if (!length(species)) stop("no species left after --species=")
}
fits  <- read_fits(species = species, kernel_dir = kernel_dir, fit_key = fit_key)
truth <- if (file.exists(truth_file)) fread(truth_file) else NULL

cases <- merge(fits[, .(species, kernel, parameters)],
               st[, .(species, obs_q999 = step_q999, obs_max = step_max,
                      stay = stay_share)],
               by = "species")
if (!is.null(truth))
  cases <- merge(cases, truth[, .(species, case, p_move_above_stay_km,
                                  true_sdlog, step_median_km)],
                 by = "species", all.x = TRUE)
setorder(cases, species)

cases[, radius_km := vapply(seq_len(.N), function(i)
  kernel_radius(kernel = kernel[i], p = parse_pars(parameters[i]), L = L_km,
                dx_km = dx_km, rule = tail_rule,
                obs_quantile_km = obs_q999[i], obs_max_km = obs_max[i]),
  numeric(1))]
cases[, window_cells := 2 * ceiling(radius_km / dx_km) + 1]

# What makes each species different, in words and numbers. Without this two
# species carry the same caption: "lognormal, roost fidelity 1" is equally true
# of the short and of the heavy-tailed faithful species, which behave nothing
# alike - one never leaves its cell, the other reaches 467 km.
tail_word <- function(s) data.table::fifelse(s < 0.8, "narrow tail",
               data.table::fifelse(s < 1.6, "moderate tail", "heavy tail"))
# Distances in the captions are ROUNDED, to be read and compared at a glance -
# "0.15 km" and "149 km", not "0.1471902" and "149.1833047". The precision is
# not lost, it is just not on the picture: every exact value is in
# chain_stats.csv and synthetic_kernel_truth.csv. Significant figures rather
# than a fixed number of decimals, so the same call suits 0.1 km and 600 km.
km_lab <- function(x) vapply(x, function(v) {
  if (!is.finite(v)) return(NA_character_)
  if (v >= 10) sprintf("%.0f", v) else if (v >= 1) sprintf("%.1f", v) else sprintf("%.2f", v)
}, character(1))
if (!is.null(truth)) {
  cases[, desc := sprintf("median step %s km, sdlog %.1f (%s); roost fidelity %.0f - %s",
                          km_lab(step_median_km),
                          true_sdlog, tail_word(true_sdlog), stay,
                          data.table::fifelse(stay >= 1, "the same roost every night",
                                              "a new roost every night"))]
} else {
  cases[, desc := sprintf("%s kernel, roost fidelity %.3f", kernel, stay)]
}

cat("what will be run:\n")
print(cases[, .(species, kernel, stay = round(stay, 4),
                radius_km = round(radius_km, 1), window_cells)], row.names = FALSE)
cat("\n")

#-------------------------------------------------------------------------------
# measuring a surface
#
# dist_q*  the radius around the START PIXEL holding that share of the
#          probability - cells ranked by DISTANCE. "How far could it be?"
# area_q*  the SMALLEST area holding that share - cells ranked by PROBABILITY,
#          i.e. a highest-density region. "How concentrated is it?"
# The two answer different questions and are not interchangeable: a surface can
# reach far (big dist_q90) while sitting in a few cells (small area90).

stat_qs <- c(0.5, 0.9, 0.95, 0.99)

spread_stats <- function(W, centre_xy) {
  v <- values(W, mat = FALSE)
  k <- which(is.finite(v) & v > 0)
  if (!length(k)) return(NULL)
  p  <- v[k] / sum(v[k])
  xy <- xyFromCell(W, k)
  d  <- terra::distance(x = xy, y = matrix(centre_xy, ncol = 2),
                        lonlat = TRUE, pairwise = FALSE)[, 1] / 1000
  o  <- order(d)                       # by distance: how far
  dq <- d[o][findInterval(stat_qs, cumsum(p[o])) + 1L]
  o2 <- order(p, decreasing = TRUE)    # by probability: how concentrated
  nc <- findInterval(stat_qs, cumsum(p[o2])) + 1L
  cs <- cellSize(W, unit = "km")
  ca <- values(cs, mat = FALSE)[k]
  aq <- vapply(nc, function(n) sum(ca[o2][seq_len(min(n, length(o2)))]), numeric(1))
  out <- as.list(c(dq, aq, length(k)))
  names(out) <- c(sprintf("dist_q%g_km", stat_qs * 100),
                  sprintf("area_q%g_km2", stat_qs * 100), "n_cells")
  out
}

#-------------------------------------------------------------------------------
# the chain

W0 <- rast(xmin = start_xy[1] - rs[1] / 2, xmax = start_xy[1] + rs[1] / 2,
           ymin = start_xy[2] - rs[2] / 2, ymax = start_xy[2] + rs[2] / 2,
           nrows = 1, ncols = 1, crs = crs(template))
values(W0) <- 1                        # roost_0: one cell, all the mass

stats <- list()
for (i in seq_len(nrow(cases))) {
  cs <- cases[i]
  sp <- cs$species
  tg <- gsub(" ", "_", sp)
  p  <- parse_pars(cs$parameters)
  cat(sprintf("%-24s %s  stay %.3f  window %d cells (%.0f km)\n",
              sp, cs$kernel, cs$stay, cs$window_cells, cs$radius_km))

  K <- kernel_pair(kernel = cs$kernel, p = p, L = L_km, radius_km = cs$radius_km,
                   dx_km = dx_km, dy_km = dy_km, stay = cs$stay)
  # The share of roost moves that do not leave the start cell: the centre cell
  # of K_roost is, by construction, the probability that one night's relocation
  # lands in the same pixel it started in. For a species whose median step is
  # under a cell this is almost 1, and the roost row then looks static even
  # though the bird relocates every single night - the grid cannot show it.
  cases[i, roost_same_cell := if (cs$stay >= 1) 1 else
          K$roost[(nrow(K$roost) + 1) / 2, (ncol(K$roost) + 1) / 2]]

  R <- W0                                   # roost_0: the one pixel, mass 1
  for (dd in seq_len(n_days)) {
    t0 <- Sys.time()
    ro <- conv_day_kernel(W = R, K = K$roost, min_prob = min_p)
    if (is.null(ro)) { warning("roost surface vanished: ", sp, " day ", dd); break }
    R  <- ro$W; names(R) <- sprintf("roost_day%d", dd)
    re <- conv_day_kernel(W = R, K = K$move, min_prob = min_p)
    if (is.null(re)) { warning("reach surface vanished: ", sp, " day ", dd); break }
    Wd <- re$W; names(Wd) <- sprintf("day%d", dd)

    writeRaster(R,  file.path(out_dir, sprintf("chain_%s_roost%d.tif", tg, dd)),
                overwrite = TRUE)
    writeRaster(Wd, file.path(out_dir, sprintf("chain_%s_reach%d.tif", tg, dd)),
                overwrite = TRUE)

    sr <- spread_stats(R,  start_centre)
    sx <- spread_stats(Wd, start_centre)
    stats[[length(stats) + 1]] <- data.table(
      species = sp, case = if (is.null(cs$case)) NA_character_ else cs$case,
      kernel = cs$kernel, day = dd, stay_share = cs$stay,
      radius_km = cs$radius_km,
      as.data.table(sx),
      roost_q50_km = sr$dist_q50_km, roost_q90_km = sr$dist_q90_km,
      roost_q99_km = sr$dist_q99_km, roost_cells = sr$n_cells,
      mass_in_window_roost = ro$mass_in_window,
      mass_in_window_reach = re$mass_in_window,
      mass_below_min_p = ro$mass_below_min_p + re$mass_below_min_p,
      p_move_above_stay_km = if (is.null(cs$p_move_above_stay_km)) NA_real_
                             else cs$p_move_above_stay_km,
      seconds = round(as.numeric(difftime(Sys.time(), t0, units = "secs")), 1))
    cat(sprintf("   day %d  reach q90 %8.2f km  roost q90 %8.2f km  cells %9d  %5.1f s\n",
                dd, sx$dist_q90_km, sr$dist_q90_km, sx$n_cells,
                stats[[length(stats)]]$seconds))
  }
  rm(K); gc(verbose = FALSE)
}

stats <- rbindlist(stats, fill = TRUE)
fwrite(stats, file.path(out_dir, "chain_stats.csv"))

#-------------------------------------------------------------------------------
# the closed-form checks - the reason for using synthetic species at all

chk <- list()

# 1. stay == 1: the roost never moves, so every day's reach map is identical.
for (sp in cases[stay >= 1, species]) {
  tg <- gsub(" ", "_", sp)
  f1 <- file.path(out_dir, sprintf("chain_%s_reach1.tif", tg))
  fn <- file.path(out_dir, sprintf("chain_%s_reach%d.tif", tg, n_days))
  if (!file.exists(f1) || !file.exists(fn)) next
  a <- rast(f1); b <- rast(fn)
  same_ext <- identical(as.vector(ext(a)), as.vector(ext(b)))
  dmax <- if (same_ext) max(abs(values(a) - values(b)), na.rm = TRUE) else NA_real_
  chk[[length(chk) + 1]] <- data.table(
    check = "stay=1: day n reach == day 1 reach", species = sp,
    value = dmax, tolerance = 1e-12,
    passed = isTRUE(same_ext && dmax <= 1e-12))
}

# 2. stay == 0: the roost after d days is the d-fold self-convolution of the
#    excursion kernel. Checked against an INDEPENDENT Monte Carlo of the same
#    quantity - draw d steps (distance from the truncated fit, uniform
#    direction), add them as vectors, and compare the distance quantiles. This
#    is the convolution-versus-random-points comparison in its cleanest form,
#    and unlike a "spread grows as sqrt(d)" rule it holds for any tail.
#
#    Both sides are measured in the PLANAR lattice metric the convolution
#    actually works in (cell offsets x dx_km, dy_km), not on the sphere, so the
#    check isolates the convolution from the map projection.
mc_n <- 200000L
planar_q <- function(r, qs = c(0.5, 0.9)) {
  v <- values(r, mat = FALSE); k <- which(is.finite(v) & v > 0)
  p <- v[k] / sum(v[k])
  rc <- rowColFromCell(r, k)
  c0 <- cellFromXY(r, matrix(start_centre, ncol = 2))
  if (is.na(c0)) return(NULL)
  r0 <- rowColFromCell(r, c0)
  d  <- sqrt(((rc[, 2] - r0[, 2]) * dx_km)^2 + ((rc[, 1] - r0[, 1]) * dy_km)^2)
  o  <- order(d)
  d[o][findInterval(qs, cumsum(p[o])) + 1L]
}
for (sp in cases[stay <= 0, species]) {
  cs <- cases[species == sp]; p <- parse_pars(cs$parameters)
  tg <- gsub(" ", "_", sp)
  set.seed(1)
  # one Monte Carlo track set, reused for every day by accumulating the steps
  ax <- numeric(mc_n); ay <- numeric(mc_n)
  for (dd in seq_len(n_days)) {
    f <- file.path(out_dir, sprintf("chain_%s_roost%d.tif", tg, dd))
    # the same truncated distribution the kernel matrix integrates, cut at the
    # same radius, so the two describe the same bird
    u  <- runif(mc_n)
    rr <- q_trunc(u = u * F_trunc(cs$radius_km, cs$kernel, p, L_km),
                  kernel = cs$kernel, p = p, L = L_km)
    th <- runif(mc_n, 0, 2 * pi)
    ax <- ax + rr * cos(th); ay <- ay + rr * sin(th)
    if (!file.exists(f)) next
    qs  <- c(0.5, 0.9)
    mc  <- quantile(sqrt(ax^2 + ay^2), qs)
    cv  <- planar_q(rast(f), qs = qs)
    if (is.null(cv)) next
    # A quantile below a few cells cannot be resolved on this grid: the
    # convolution can only answer in multiples of a cell, so comparing it with
    # a continuous Monte Carlo compares DISCRETISATION, not correctness. The
    # short species' median step is 145 m against a 741 m cell, so its q50 is
    # exactly 0 - a true statement about the grid, and a meaningless test.
    # A grid cannot answer more precisely than its own cells. Distances on it
    # are quantised in steps of about one cell, so a quantile at q km carries an
    # unavoidable discretisation error of roughly half a cell: 15 % at 4 km on a
    # 0.93 km cell, and nothing at all at 500 km. A flat 5 % therefore asks the
    # short distances for a precision the grid cannot give, and would record a
    # discretisation artefact as a convolution error. The tolerance is whichever
    # is larger: 5 %, or half a cell at that distance. Under one cell the
    # convolution can only answer 0 and there is nothing to compare at all
    # (archived open question 3.12).
    cell_km <- sqrt(dx_km^2 + dy_km^2)
    for (j in seq_along(qs)) {
      resolvable <- mc[j] >= cell_km
      tol <- max(0.05, 0.5 * cell_km / mc[j])
      rel <- abs(cv[j] - mc[j]) / mc[j]
      chk[[length(chk) + 1]] <- data.table(
        check = sprintf("stay=0 day %d, q%g: convolution == Monte Carlo of the %d-fold sum",
                        dd, qs[j] * 100, dd),
        species = sp, value = rel, tolerance = tol,
        passed = if (resolvable) rel <= tol else NA,
        note = sprintf("conv %.3f km, MC %.3f km%s", cv[j], mc[j],
                       if (resolvable)
                         sprintf("  [tolerance %.1f %%: half a cell at this distance]", 100 * tol)
                       else
                         sprintf("  [under one cell (%.2f km): the grid can only answer 0]", cell_km)))
    }
  }
}

# 3. the kernel matrix must hold the mass the fitted distribution puts inside
#    the window - the discretisation itself, independent of any chain
for (i in seq_len(nrow(cases))) {
  cs <- cases[i]; p <- parse_pars(cs$parameters)
  if (cs$stay >= 1) next            # a point mass has no window to check
  K  <- kernel_matrix(kernel = cs$kernel, p = p, L = L_km, radius_km = cs$radius_km,
                      dx_km = dx_km, dy_km = dy_km, stay = 0)
  an <- F_trunc(cs$radius_km, cs$kernel, p, L_km)
  chk[[length(chk) + 1]] <- data.table(
    check = "kernel mass == analytic F_trunc(radius)", species = cs$species,
    value = abs(sum(K) - an), tolerance = 1e-3,
    passed = abs(sum(K) - an) <= 1e-3)
  rm(K)
}

# 4. stay == 0: K_roost IS K_move, so the two levels of the day collapse and
#    day d+1's roost must be day d's reach, cell for cell. An exact identity,
#    and the sharpest test there is of the day indexing - an off-by-one in the
#    chain would break it and nothing else here would notice.
for (sp in cases[stay <= 0, species]) {
  tg <- gsub(" ", "_", sp)
  for (dd in seq_len(n_days - 1)) {
    fa <- file.path(out_dir, sprintf("chain_%s_reach%d.tif", tg, dd))
    fb <- file.path(out_dir, sprintf("chain_%s_roost%d.tif", tg, dd + 1))
    if (!file.exists(fa) || !file.exists(fb)) next
    a <- rast(fa); b <- rast(fb)
    same <- identical(as.vector(ext(a)), as.vector(ext(b)))
    dmax <- if (same) max(abs(values(a) - values(b)), na.rm = TRUE) else NA_real_
    chk[[length(chk) + 1]] <- data.table(
      check = sprintf("stay=0: roost day %d == reach day %d (K_roost is K_move)", dd + 1, dd),
      species = sp, value = dmax, tolerance = 1e-15,
      passed = isTRUE(same && dmax <= 1e-15))
  }
}

chk <- rbindlist(chk, fill = TRUE)
fwrite(chk, file.path(out_dir, "chain_checks.csv"))
cat("\nCLOSED-FORM CHECKS\n")
print(chk[, .(check, species, value = signif(value, 4), passed)], row.names = FALSE)
if (nrow(chk) && "note" %in% names(chk)) {
  cat("\n")
  print(chk[!is.na(note), .(species, check = substr(check, 1, 20), note)], row.names = FALSE)
}
n_fail <- sum(chk$passed %in% FALSE)
n_skip <- sum(is.na(chk$passed))
cat(sprintf("\n%d passed, %d failed, %d not resolvable on this grid\n",
            sum(chk$passed %in% TRUE), n_fail, n_skip))
if (n_fail) warning(n_fail, " closed-form check(s) FAILED - see chain_checks.csv")

#-------------------------------------------------------------------------------
# figures

caption_artefact <- function(pm) {
  if (is.na(pm) || pm > 0.2) return(NULL)
  sprintf(paste("Note: only %.0f %% of this species' own kernel clears the 0.5 km roost threshold,",
                "so its roost moves pile up just above it - about one grid cell a night.",
                "That is the threshold, not a behaviour."), 100 * pm)
}

for (i in seq_len(nrow(cases))) {
  cs <- cases[i]; sp <- cs$species; tg <- gsub(" ", "_", sp)
  fs_r <- file.path(out_dir, sprintf("chain_%s_roost%d.tif", tg, seq_len(n_days)))
  fs_x <- file.path(out_dir, sprintf("chain_%s_reach%d.tif", tg, seq_len(n_days)))
  ok_r <- file.exists(fs_r); ok_x <- file.exists(fs_x)
  if (!any(ok_r) && !any(ok_x)) next
  rl_r <- lapply(fs_r[ok_r], rast); rl_x <- lapply(fs_x[ok_x], rast)
  # ONE window and ONE colour scale across BOTH rows, so the two rows and the
  # five days are comparable by eye instead of each being stretched to its own
  # maximum. Computed over every panel before any of them is drawn.
  all_r <- c(rl_r, rl_x)
  win   <- Reduce(union, lapply(all_r, ext))
  lims  <- prob_lims(unlist(lapply(all_r, function(r) values(r, mat = FALSE))))
  # Drawn with tidyterra, which downsamples: the long species has millions of
  # cells and a data.frame of them would be slower than the convolution itself.
  stack_of <- function(rl, days) {
    st <- rast(lapply(rl, function(r) {
      e <- log10(extend(r, win)); e[e < lims[1]] <- lims[1]; e }))
    names(st) <- paste("day", days); st
  }
  # A scale bar, because the panels of different species are drawn at wildly
  # different extents - about 7 km across for the short species, about 3000 km
  # for the long wandering one - and degrees of longitude mean nothing to the
  # eye. It lets the eight figures be compared for SIZE, which the axis labels
  # alone do not allow.
  # CORRECTED 2026-12-26: this comment used to say "3 km ... 900 km". 3 km was
  # the short species' kernel RADIUS, not its window, and 900 km is the window
  # of longifidelis, whose roost never moves - not of longivagans, which after
  # five nights of relocating is three times wider.
  panel <- function(st, ylab, show_x = TRUE) {
  # The cross marks where DAY 1 began. It is drawn on the day-1 panel only:
  # on later days the bird does not start there - it starts from the previous
  # day's whole roost map - and a cross on every panel invited exactly that
  # misreading. Giving the point the facet variable confines it to one panel.
  cross <- data.frame(x = start_centre[1], y = start_centre[2],
                      lyr = factor(names(st)[1], levels = names(st)))
  ggplot() +
    tidyterra::geom_spatraster(data = st, maxcell = 3e5) +
    geom_point(data = cross, aes(x = x, y = y),
               colour = "red", shape = 3, size = 1.4, stroke = 0.6) +
    ggspatial::annotation_scale(location = "bl", width_hint = 0.33,
                                style = "ticks", height = unit(0.12, "cm"),
                                text_cex = 0.5, line_width = 0.4,
                                pad_x = unit(0.12, "cm"), pad_y = unit(0.12, "cm"),
                                text_col = "grey20", line_col = "grey20") +
    facet_wrap(~ lyr, ncol = n_days) +
    scale_fill_prob(lims = lims, name = prob_fill_name(what = "the bird being", cell_km = 1)) +
    labs(x = NULL, y = ylab) +
    theme_minimal(base_size = 9) +
    theme(axis.title.y = element_text(size = 8, face = "bold", lineheight = 1.15,
                                      colour = "grey20"),
          strip.text = element_text(size = 8),
          axis.text.x = if (show_x) element_text() else element_blank(),
          legend.key.height = unit(1.1, "cm"))
  }

  # The species' own numbers go in the subtitle: the title alone cannot tell
  # two species apart (open question for the reader, not for the model).
  sub <- paste0(if (is.na(cs$case)) "" else paste0(cs$case, "\n"), cs$desc,
                sprintf("\n%s kernel, tail cut %s km, cell %s x %s km",
                        cs$kernel, km_lab(cs$radius_km), km_lab(dx_km), km_lab(dy_km)),
                if (cs$stay >= 1) " - the roost never moves, so every day's reach map is the same" else "")
  cap <- paste(c(
    if (all(start_xy == 0))
      "Red cross (DAY 1 PANEL ONLY) = the detection pixel at the ORIGIN (0, 0), where day 1 began."
    else sprintf("Red cross (DAY 1 PANEL ONLY) = the detection pixel at %.4f, %.4f, where day 1 began.",
                 start_centre[1], start_centre[2]),
    # the cross is a fixed reference on every panel, not that day's start: from
    # day 2 the bird's starting point is no longer a point but the previous
    # day's whole roost map, drawn in the panel above
    "On later days the bird no longer STARTS there: day d begins from day d-1's roost map (the panel above), which is why the cross is drawn on day 1 only. Distances in chain_stats.csv are all measured from it.",
    "Synthetic species. Kernel only - no habitat and no land mask.",
    "Grey is no data (below 1 in 10^12 per cell, dropped), not land or sea.",
    "Each panel sums to 1: it is where the bird is THAT day, not where it has been by then.",
    # A roost of one cell inside a 900 km window disappears once the figure is
    # downsampled, so the top row reads as empty when it is in fact completely
    # certain. Say so, rather than let the reader take grey for missing.
    # only when the single roost cell really is too small to see: with a narrow
    # window (the short species) it is plainly visible and the note would lie
    if (cs$stay >= 1 && cs$window_cells > 50)
      "ROOST row looks empty: it is not. The roost never moves, so ALL the probability sits in the single cell at the cross - too small to see at this scale."
    else NULL,
    # the roost-threshold artefact is about roost MOVES, so it says nothing
    # about a species whose roost never moves at all
    # a bird that moves every night but never far enough to change pixel
    if (cs$stay < 1 && isTRUE(cs$roost_same_cell > 0.5))
      sprintf(paste("This bird DOES change roost every night, but %.0f %% of those moves land in the SAME 1 km cell",
                    "(median step %s km against a %s km cell), so the roost row hardly changes.",
                    "The change is real and smaller than a pixel: the grid cannot show it."),
              100 * cs$roost_same_cell, km_lab(cs$step_median_km), km_lab(dx_km))
    else NULL,
    if (cs$stay < 1) caption_artefact(cs$p_move_above_stay_km) else NULL,
    "Numbers above are rounded for quick reading and visual comparison; the exact values are in chain_stats.csv and synthetic_kernel_truth.csv."),
    collapse = "\n")

  g <- (panel(stack_of(rl_r, seq_len(n_days)[ok_r]),
              "ROOST\nwhere it sleeps at the END of that day\nthe next day is built from this",
              show_x = FALSE) /
        panel(stack_of(rl_x, seq_len(n_days)[ok_x]),
              "REACH\nwhere it can be DURING that day\na read-out: nothing is built from this")) +
    patchwork::plot_layout(guides = "collect") +
    patchwork::plot_annotation(
      title = sp, subtitle = sub, caption = cap,
      theme = theme(plot.caption  = element_text(hjust = 0, size = 7, colour = "grey30"),
                    plot.subtitle = element_text(size = 8, colour = "grey20", lineheight = 1.2)))
  ggsave(file.path(out_dir, sprintf("chain_maps_%s.png", tg)), g,
         width = 2.6 * n_days + 3.4, height = 7.6, dpi = 150, limitsize = FALSE)
  rm(rl_r, rl_x, all_r); gc(verbose = FALSE)
}

# spread against day, every species on one figure. Log y, and 0 km drawn at a
# floor, because 0 km is a RESULT (the whole surface is in the start cell), not
# a missing value.
km_floor <- 0.1
lab_map <- setNames(sprintf("%s\n%s", cases$species,
                            if (!is.null(cases$case)) cases$case else cases$desc),
                    cases$species)
cur <- melt(stats, id.vars = c("species", "day"),
            measure.vars = c("dist_q50_km", "dist_q90_km", "dist_q99_km", "roost_q90_km"),
            variable.name = "what", value.name = "km")
cur[, what := factor(what,
      levels = c("roost_q90_km", "dist_q50_km", "dist_q90_km", "dist_q99_km"),
      labels = c("roost q90 (where it sleeps)", "reach q50", "reach q90", "reach q99"))]
cur[, km_plot := pmax(km, km_floor)]

# A flat roost line at the floor has TWO causes, and the caption used to name
# only one of them. stay = 1 is the obvious one. The other is a species that
# relocates every night but never by a whole cell: brevivagans has stay = 0 and
# a roost line as flat as any faithful species, because every distance it
# travels rounds to nothing on this grid. Saying "a flat line means stay = 1"
# was therefore false for exactly the species the figure was meant to explain.
# CORRECTED 2026-12-26. Worked out from the data rather than hard-coded, so it
# stays true if the species, the kernels or the cell size change.
flat_roost <- stats[, .(flat = max(roost_q90_km, na.rm = TRUE) <= km_floor),
                    by = species]
sub_cell_flat <- merge(flat_roost[flat == TRUE], cases[stay < 1, .(species)],
                       by = "species")$species
flat_roost_note <- paste0(
  "A flat roost line at the floor means no relocation this grid can measure: ",
  "either the species never relocates (stay = 1)",
  if (length(sub_cell_flat))
    sprintf(", or it relocates every night by less than one cell (%s, stay = 0)",
            paste(sub_cell_flat, collapse = ", "))
  else "",
  ".\n")
gc2 <- ggplot(cur, aes(x = day, y = km_plot, colour = what)) +
  geom_line(linewidth = 0.6) + geom_point(size = 1.2) +
  facet_wrap(~ species, scales = "free_y",
             labeller = labeller(species = lab_map)) +
  scale_y_log10() + scale_colour_viridis_d(option = "turbo", end = 0.85, name = NULL) +
  labs(title = "How far from the start pixel, day by day",
       subtitle = paste0(nrow(cases), " synthetic species, kernel only, start ",
                         if (all(start_xy == 0)) "at the origin (0, 0)"
                         else sprintf("%.4f, %.4f", start_centre[1], start_centre[2]),
                         "\n", paste(sprintf("%s: %s", cases$species, cases$desc),
                                     collapse = "\n")),
       caption = paste0("Distances are radii around the start pixel holding that share of the probability.\n",
                        "0 km is a result, not a missing value: it is drawn at ", km_floor, " km.\n",
                        flat_roost_note,
                        "Numbers in the subtitle are rounded for quick reading and visual comparison; the exact values are in chain_stats.csv and synthetic_kernel_truth.csv."),
       x = "day", y = "km (log scale)") +
  theme_minimal(base_size = 9) +
  theme(plot.caption = element_text(hjust = 0, size = 7, colour = "grey30"))
ggsave(file.path(out_dir, "chain_curves.png"), gc2,
       width = 11, height = 7, dpi = 150)

cat("\nwritten to ", out_dir, "\n", sep = "")
