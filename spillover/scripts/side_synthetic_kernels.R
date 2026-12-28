### E4Warning
### Spillover
### SIDE SCRIPT (not part of the pipeline, nothing downstream reads it)
### Synthetic kernel data: four invented species whose truth is known
### Authors: Anne K Scharf
###
### NOT a pipeline step and not a result. It writes INPUT: a fake copy of the
### delivered kernel folder, built from distributions we chose ourselves, so the
### convolution and the kernel machinery can be run against a known answer.
###
### WHY. A real species comes with its own sample size, its own tail and its own
### unknown truth, so a surprise in a figure can always be the data rather than
### the code. These four cannot surprise: what went in is written down in
### `synthetic_kernel_truth.csv` next to what came out.
###
### THE SIX CASES, as asked for on 2026-12-23 - the corners of
### (long / short max step) x (always / never returns to the same roost),
### plus a third pair that isolates the TAIL:
###
###   1. Synthavis longifidelis   long max step,  ALWAYS the same roost
###   2. Synthavis longivagans    long max step,  NEVER  the same roost
###   3. Synthavis brevifidelis   short max step, ALWAYS the same roost
###   4. Synthavis brevivagans    short max step, NEVER  the same roost
###   5. Synthavis caudafidelis   short max step but HEAVY TAIL, ALWAYS
###   6. Synthavis caudavagans    short max step but HEAVY TAIL, NEVER
###
### 5 and 6 have exactly the same median step as 3 and 4 and differ only in
### `sdlog`, so the pair-to-pair comparison isolates the tail and nothing else.
### Tail heaviness is a genuinely separate axis in the real data: the extreme
### MEDIANS come with tame tails, while the heaviest tails belong to
### short-median species (Crex crex: median 0.151 km but q99.9 280 km). It is
### also what the truncation rule throws away and renormalises INWARD, so it is
### the part of the kernel a risk product is most likely to get wrong.
###
### EVERY NUMBER IS A REAL EXTREME, measured over the 191 delivered species
### (non-migratory steps, sl_max, roost pairs one day apart in a deployment):
###
###   median step   0.145 km (Centropus grillii)  ...  147.2 km (Fulmarus glacialis)
###   q99.9 step    0.758 km (Tragopan satyra)    ...  1630 km  (Limosa haemastica)
###   stay_share    0.000    (Calonectris diomedea) ... 0.9933  (Tragopan satyra)
###   q99.9 / q50   2.1                           ...  1926     (Gallinago gallinago)
###
### The `sdlog` values are solved, not chosen: each is the one that makes its
### species hit its median and its tail target together. The long species is
### deliberately held at Fulmarus's own tail (sdlog 0.40, q99.9 507 km) rather
### than the global q99.9 maximum of 1630 km, which would need a 4407 x 4407
### kernel - twice the most expensive real species ever run (decided 2026-12-23).
###
### TWO OF THE SIX PAIRS ARE NOT BIRDS, ON PURPOSE. Step length and roost
### fidelity are strongly anti-correlated in the real data (Spearman -0.69):
### far-ranging birds relocate, sedentary ones do not. "Long step + always the
### same roost" and "short step + never the same roost" are therefore nearly
### empty corners in nature. The 2 x 2 crosses them anyway, because crossing
### anti-correlated factors is how their separate effects are isolated. This set
### is for understanding the machinery, not for representing nature.
###
### HOW EACH IS BUILT. `n_ind` individuals are each followed for `n_cycles`
### consecutive day cycles.
###
###   - EXCURSION distance. `sl_max` is drawn from a lognormal truncated below
###     at L_km (50 m, as the real fits are), with median `step_median_km`
###     (25 km long / 0.8 km short). That is the distribution the fits in this
###     folder describe, and it is what makes a species long- or short-stepped.
###     `sl_median` is drawn inside (L, sl_max) with a Beta(2, 3), so the median
###     daytime distance is always under the maximum one, as in the real tables.
###
###   - ROOST FIDELITY. "Always the same roost" = the roost coordinate never
###     changes, on any night, for any bird: the measured stay_share is 1
###     exactly. "Never the same roost" = the roost moves every night, by a
###     distance drawn from the same excursion kernel but conditioned on being
###     larger than stay_km (0.5 km): the measured stay_share is 0 exactly.
###     The conditioning is needed because "never returns to the same roost" is
###     a statement about PLACES and the model only knows DISTANCES - without
###     it a short-stepped bird would land inside the 0.5 km threshold on about
###     a third of its nights and measure as partly faithful.
###
###     AN ARTEFACT THIS CREATES, which must be carried into every plot legend
###     and caption that shows these species: for a bird whose whole excursion
###     kernel is sub-kilometre, "moves its roost more than 500 m every night"
###     asks for an extreme upper-tail slice of its own distribution. Only
###     about 1 % of Synthavis brevivagans's draws clear the threshold, so its
###     roost moves pile up just above 0.5 km - roughly one grid cell a night -
###     instead of being spread over the kernel. That is a property of the
###     0.5 km threshold, not a behaviour. The truth table reports it per
###     species as `p_move_above_stay_km`, so a legend can state it rather than
###     rediscover it. The heavy-tailed pair does not have the problem (about
###     31 % of their draws clear 0.5 km) and the long pair has it not at all.
###
###   - No step is migratory (`migration_nsd` is FALSE throughout), so the two
###     delivered filters (`filter_none`, `filter_nsd`) describe the same rows.
###
### WHAT stay_share = 1 MEANS, AND WHY THIS SCRIPT WRITES IT ANYWAY.
###   A bird that always returns to the same roost has K_roost = delta_0: the
###   roost surface never spreads, so roost_d = roost_0 for every d, and every
###   day's reach map is the same one excursion around the start. That is a
###   perfectly well defined chain and the cleanest possible test of the
###   convolution - the answer is known in closed form.
###   The ARCHIVED code could not run it. `kernel_matrix()` refuses stay >= 1,
###   and the chain recovers the excursion kernel algebraically as
###   K_move = (K_roost - stay*delta_0) / (1 - stay), which divides by zero at
###   stay = 1. That is a gap in the code, not in the data: K_move can simply be
###   built directly with stay = 0 instead of subtracted back out. The earlier
###   version of this script worked around it with a --maxstay=0.999 option and
###   a second output folder; that option is GONE and so is the second folder.
###   This script writes the honest value and the chain is expected to cope.
###
### THE FITS ARE NOT STAN FITS. The delivered CSVs are posterior summaries of
### five families fitted in Stan and ranked by LOO. Here each family is fitted
### to the generated distances by MAXIMUM LIKELIHOOD on the same truncated
### density the model uses, so a parameter means downstream exactly what it
### means here. The columns that carry a posterior (sd, mad, q5, q95) come from
### the normal approximation at the optimum, `rhat` is 1 and `n_divergent` 0 by
### construction, and `elpd_loo` is the maximised log-likelihood minus the
### number of parameters - an AIC/2 stand-in, NOT a LOO estimate. It ranks the
### families, which is all the pipeline uses it for. The true family is
### lognormal, so a correct pipeline picks lognormal for all four.
###
### WHAT IT IS NOT. Not a habitat model and not a species: there are no
### suitability maps, no abundance and no WNV parameters for these four. It
### tests the kernel half of the model and nothing else.
###
### SELF-CONTAINED ON PURPOSE. It sources nothing from the pipeline, so it runs
### before the pipeline exists and cannot be bent by a later settings change.
### The three constants below must stay equal to the ones in 00_settings.R when
### that file is written again; they are repeated here, not imported.
###
### Output (one folder, spillover/local/kernels_synthetic/):
###   Studies/{Genus_species}/7_migration/3_active_moves_cleaned.csv
###   Studies/{Genus_species}/9_distance_fits/9_distance_fits_parameters.csv
###   Studies/{Genus_species}/9_distance_fits/9_distance_fits_loo_comparison.csv
###   synthetic_kernel_truth.csv   what was drawn, next to what was recovered
###   README.md                    the same, in words, next to the data
###
### HPC: No. A few seconds.
###
### Run from the project folder (E4W/):
###   Rscript spillover/scripts/side_synthetic_kernels.R
###   Rscript spillover/scripts/side_synthetic_kernels.R --ind=30 --cycles=200 --seed=2

suppressPackageStartupMessages({
  library(data.table)
  library(terra)
})

args <- commandArgs(trailingOnly = TRUE)
arg_val <- function(flag, default) {
  a <- grep(sprintf("^--%s=", flag), args, value = TRUE)
  if (length(a)) sub(sprintf("^--%s=", flag), "", a[1]) else default
}

out_dir  <- arg_val("out", file.path("spillover", "local", "kernels_synthetic"))
n_ind    <- as.integer(arg_val("ind", 20L))       # individuals per species
n_cycles <- as.integer(arg_val("cycles", 150L))   # consecutive day cycles each
seed     <- as.integer(arg_val("seed", 1L))

# --- the three constants shared with the pipeline -----------------------------
# Repeated here rather than sourced, so this script stands alone. Keep equal to
# 00_settings.R / 00_kernel_functions.R when those are rebuilt.
L_km       <- 50 / 1000   # lower truncation of the fits: steps below 50 m were not fitted
stay_km    <- 0.5         # a roost move below this counts as "kept its roost"
R_earth_km <- 6371.0088

#-------------------------------------------------------------------------------
# the six cases
#
# `step_median_km` is the MEDIAN of the drawn excursion distances (the
# lognormal's exp(meanlog)); `step_sdlog` sets the tail; `fidelity` is the share
# of nights the roost does not move at all. Every value is a measured extreme of
# the 191 delivered species - see the header for the table it comes from.
#
#   147.2 km  largest per-species median step in the delivered data (Fulmarus glacialis)
#   0.145 km  smallest                                              (Centropus grillii)
#   sdlog 0.40   Fulmarus's own tail: q99.9 = 507 km. The global q99.9 maximum is
#                1630 km (Limosa haemastica), which would need a 4407 x 4407
#                kernel - twice the most expensive real species ever run - so the
#                long pair brackets the median extreme and not the tail extreme
#                (decided 2026-12-23).
#   sdlog 0.535  solved so that q99.9 = 0.758 km, the smallest per-species q99.9
#                in the data (Tragopan satyra). The whole kernel then fits inside
#                one 0.74 km grid cell: the bird cannot leave its start pixel.
#   sdlog 2.447  solved so that q99.9/q50 = 1926, the heaviest tail in the data
#                (Gallinago gallinago). On the short median that is q99.9 = 279 km
#                from a 145 m median step - the Crex crex shape.

# NOTE on the order: there is ONE set.seed() before the drawing loop, so the
# species share a random stream and are drawn in this order. New cases are
# APPENDED, never inserted, so that adding one does not silently redraw the
# species that came before it.
cases <- data.table(
  case      = c("long step, always the same roost",  "long step, never the same roost",
                "short step, always the same roost", "short step, never the same roost",
                "heavy tail, always the same roost", "heavy tail, never the same roost",
                "medium step, always the same roost", "medium step, never the same roost"),
  species   = c("Synthavis longifidelis", "Synthavis longivagans",
                "Synthavis brevifidelis", "Synthavis brevivagans",
                "Synthavis caudafidelis", "Synthavis caudavagans",
                "Synthavis mediofidelis", "Synthavis mediovagans"),
  # 3.243 km is the MEDIAN typical daily step of the 191 real species, and it
  # is 3.5 cells on the 0.927 km grid. The "short step" pair at 0.145 km is a
  # real but extreme case - only 32 of the 191 are under one cell - and the
  # grid cannot show it moving at all, so every distance it reports is 0.0 km.
  # This pair keeps the NARROW TAIL of the short pair and changes only the step
  # length, so the roost-fidelity contrast becomes visible on the maps.
  step_median_km = c(147.2, 147.2, 0.145, 0.145, 0.145, 0.145, 3.243, 3.243),
  step_sdlog     = c(0.400, 0.400, 0.535, 0.535, 2.447, 2.447, 0.535, 0.535),
  fidelity       = c(1, 0, 1, 0, 1, 0, 1, 0))

# where the fake birds live: scattered over western and central Europe, so the
# coordinates are plausible and the lon/lat distances the pipeline recomputes
# are the distances drawn here (generator and pipeline both work on the sphere)
lon_range <- c(-6, 16)
lat_range <- c(38, 54)

cat("synthetic kernel set ->", out_dir, "\n")
cat(sprintf("%d individuals x %d day cycles per species, seed %d, L = %.3f km, stay_km = %.2f km\n",
            n_ind, n_cycles, seed, L_km, stay_km))

#-------------------------------------------------------------------------------
# helpers

# the five families, as the model defines them (copied from
# 00_kernel_functions.R so a fitted parameter means the same thing there)
kernel_d <- function(x, kernel, p) {
  switch(kernel,
    exponential = dexp(x, rate = p["lambda"]),
    gamma       = dgamma(x, shape = p["alpha"], rate = p["beta"]),
    weibull     = dweibull(x, shape = p["alpha"], scale = p["sigma"]),
    hcauchy     = dcauchy(x, location = 0, scale = p["sigma"]),
    lognormal   = dlnorm(x, meanlog = p["mu"], sdlog = p["sigma"]))
}
kernel_p <- function(x, kernel, p) {
  switch(kernel,
    exponential = pexp(x, rate = p["lambda"]),
    gamma       = pgamma(x, shape = p["alpha"], rate = p["beta"]),
    weibull     = pweibull(x, shape = p["alpha"], scale = p["sigma"]),
    hcauchy     = pcauchy(x, location = 0, scale = p["sigma"]),
    lognormal   = plnorm(x, meanlog = p["mu"], sdlog = p["sigma"]))
}
# distance density truncated below at L
f_trunc <- function(r, kernel, p, L) {
  ifelse(r > L, kernel_d(x = r, kernel = kernel, p = p) /
           (1 - kernel_p(x = L, kernel = kernel, p = p)), 0)
}

# draw from a lognormal truncated BELOW at L (inverse CDF, so no rejection loop)
rlnorm_trunc <- function(n, meanlog, sdlog, L) {
  FL <- plnorm(q = L, meanlog = meanlog, sdlog = sdlog)
  qlnorm(p = FL + runif(n = n) * (1 - FL), meanlog = meanlog, sdlog = sdlog)
}

# destination of a great-circle move: start point, bearing (degrees), distance (km).
# terra has no destPoint() and geosphere is not a dependency of this project, so
# the spherical formula is written out here. Checked below against
# terra::distance(), which is what the pipeline uses to measure these points again.
dest_point <- function(lon, lat, bearing_deg, dist_km, R = R_earth_km) {
  d   <- dist_km / R
  b   <- bearing_deg * pi / 180
  la1 <- lat * pi / 180
  lo1 <- lon * pi / 180
  la2 <- asin(sin(la1) * cos(d) + cos(la1) * sin(d) * cos(b))
  lo2 <- lo1 + atan2(sin(b) * sin(d) * cos(la1), cos(d) - sin(la1) * sin(la2))
  data.table(lon = ((lo2 * 180 / pi) + 180) %% 360 - 180, lat = la2 * 180 / pi)
}

#-------------------------------------------------------------------------------
# the step tables

set.seed(seed)
# a rerun must not leave a species behind from an earlier set of cases
if (dir.exists(file.path(out_dir, "Studies")))
  unlink(file.path(out_dir, "Studies"), recursive = TRUE)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

day0  <- as.IDate("2024-04-01")      # any date; the fits do not use it
truth <- list()

for (i in seq_len(nrow(cases))) {
  cs     <- cases[i]
  sp_tag <- gsub(" ", "_", cs$species)
  mu     <- log(cs$step_median_km)   # lognormal meanlog -> median = step_median_km
  sg     <- cs$step_sdlog

  d <- rbindlist(lapply(seq_len(n_ind), function(k) {
    # ---- the roost track -----------------------------------------------------
    lon <- numeric(n_cycles); lat <- numeric(n_cycles)
    lon[1] <- runif(n = 1, min = lon_range[1], max = lon_range[2])
    lat[1] <- runif(n = 1, min = lat_range[1], max = lat_range[2])
    for (t in seq_len(n_cycles - 1)) {
      if (cs$fidelity >= 1) {
        # always the same roost: the coordinate is not touched
        lon[t + 1] <- lon[t]; lat[t + 1] <- lat[t]
      } else {
        # never the same roost: it moves like a daytime excursion (the
        # assumption the chain makes), but far enough to count as a changed
        # roost - conditioned on being greater than stay_km
        # The 1 % margin on stay_km is not cosmetic. For the short species only
        # ~1 % of the kernel clears 0.5 km, so the conditioned draws pile up
        # within a few metres of the threshold, and re-measuring them with
        # terra::distance() tips a couple back under it - the set then reports
        # stay_share = 7e-04 instead of the 0 it was built to have. Drawing
        # above 1.01 * stay_km puts the measurement safely on the right side
        # without moving the distribution anywhere it matters.
        dd <- rlnorm_trunc(n = 1, meanlog = mu, sdlog = sg,
                           L = max(L_km, stay_km * 1.01))
        p  <- dest_point(lon = lon[t], lat = lat[t],
                         bearing_deg = runif(n = 1, min = 0, max = 360),
                         dist_km = dd)
        lon[t + 1] <- p$lon; lat[t + 1] <- p$lat
      }
    }
    # ---- the excursions out of each roost ------------------------------------
    sl_max <- rlnorm_trunc(n = n_cycles, meanlog = mu, sdlog = sg, L = L_km)
    # the median daytime distance of the cycle: inside (L, sl_max)
    sl_med <- L_km + (sl_max - L_km) * rbeta(n = n_cycles, shape1 = 2, shape2 = 3)
    far <- dest_point(lon = lon, lat = lat,
                      bearing_deg = runif(n = n_cycles, min = 0, max = 360),
                      dist_km = sl_max)
    med <- dest_point(lon = lon, lat = lat,
                      bearing_deg = runif(n = n_cycles, min = 0, max = 360),
                      dist_km = sl_med)
    data.table(
      file = sprintf("synthetic_%s_ind%02d.rds", sp_tag, k),
      day_cycle_1 = day0 + seq_len(n_cycles) - 1L,
      individual_local_identifier = sprintf("%s-%03d", substr(sp_tag, 1, 4), k),
      x_1 = lon, y_1 = lat,
      day_cycle_2 = day0 + seq_len(n_cycles),
      x_2 = far$lon, y_2 = far$lat,
      sl_max = sl_max,
      x_2_med = med$lon, y_2_med = med$lat,
      sl_median = sl_med,
      migration_nsd = FALSE)
  }))

  # the generator against the measurement: the pipeline recomputes these
  # distances with terra::distance(), so a mistake in dest_point() would be a
  # silent bias in every case. Checked here rather than trusted.
  chk <- terra::distance(x = as.matrix(d[, .(x_1, y_1)]),
                         y = as.matrix(d[, .(x_2, y_2)]),
                         lonlat = TRUE, pairwise = TRUE) / 1000
  err <- max(abs(chk - d$sl_max) / d$sl_max)
  if (err > 0.01)
    stop("dest_point() and terra::distance() disagree by ", signif(100 * err, 3),
         " % for ", cs$species, " - the drawn distances are not the ones the pipeline measures")

  dir.create(file.path(out_dir, "Studies", sp_tag, "7_migration"),
             recursive = TRUE, showWarnings = FALSE)
  fwrite(d, file.path(out_dir, "Studies", sp_tag, "7_migration",
                      "3_active_moves_cleaned.csv"))

  # the roost displacement actually written (what the pipeline measures at
  # lag 1), as a check on the fidelity that was asked for
  dsp <- d[, {
    dd <- terra::distance(x = as.matrix(.SD[-.N, .(x_1, y_1)]),
                          y = as.matrix(.SD[-1, .(x_1, y_1)]),
                          lonlat = TRUE, pairwise = TRUE) / 1000
    dd[.SD$x_1[-.N] == .SD$x_1[-1] & .SD$y_1[-.N] == .SD$y_1[-1]] <- 0
    .(d1 = dd)
  }, by = file, .SDcols = c("x_1", "y_1")]

  truth[[i]] <- data.table(
    species = cs$species, case = cs$case,
    true_family = "lognormal",
    true_meanlog = mu, true_sdlog = sg, true_L_km = L_km,
    true_fidelity = cs$fidelity,
    # How much of this species' OWN excursion kernel clears the stay_km
    # threshold. For a low-fidelity species the roost move is drawn from that
    # kernel conditioned on clearing it, so a small value here means the roost
    # moves are squeezed into a narrow slice just above 0.5 km rather than
    # spread over the kernel - an artefact of the threshold that belongs in
    # every legend showing these species (see the header).
    p_move_above_stay_km = 1 - plnorm(q = max(L_km, stay_km), meanlog = mu, sdlog = sg),
    n_individuals = n_ind, n_cycles = n_cycles, n_steps = nrow(d),
    step_median_km = median(d$sl_max), step_q90_km = quantile(d$sl_max, 0.9),
    step_max_km = max(d$sl_max),
    written_stay_share = mean(dsp$d1 < stay_km),
    roost_q50_km = median(dsp$d1), roost_q90_km = quantile(dsp$d1, 0.9))

  cat(sprintf("%-24s %-36s %6d steps, median step %7.2f km, max %8.1f km, stays put %5.1f %% of nights\n",
              cs$species, cs$case, nrow(d), median(d$sl_max), max(d$sl_max),
              100 * truth[[i]]$written_stay_share))
}

#-------------------------------------------------------------------------------
# the fits: five families by maximum likelihood, for the four delivered fit ids
#
# The delivered fit id is 3_active_moves_cleaned_filter_{none|nsd}_{sl_max|sl_median}.
# No step here is migratory, so `none` and `nsd` are fitted to the same rows -
# as they would be for a real species that never migrates.

families <- list(
  exponential = list(par = "lambda",
                     start = function(x) c(lambda = 1 / mean(x))),
  gamma       = list(par = c("alpha", "beta"),
                     start = function(x) c(alpha = 1, beta = 1 / mean(x))),
  weibull     = list(par = c("alpha", "sigma"),
                     start = function(x) c(alpha = 1, sigma = mean(x))),
  hcauchy     = list(par = "sigma",
                     start = function(x) c(sigma = median(x))),
  lognormal   = list(par = c("mu", "sigma"),
                     start = function(x) c(mu = mean(log(x)), sigma = sd(log(x)))))

# negative truncated log-likelihood. All parameters are positive and fitted on
# the log scale, except the lognormal's meanlog, which is not.
nll <- function(theta, fam, x) {
  nm <- families[[fam]]$par
  p  <- setNames(ifelse(nm == "mu", theta, exp(theta)), nm)
  ll <- log(f_trunc(r = x, kernel = fam, p = p, L = L_km))
  if (!all(is.finite(ll))) return(1e10)
  -sum(ll)
}

fit_family <- function(fam, x) {
  nm  <- families[[fam]]$par
  st  <- families[[fam]]$start(x)
  th0 <- ifelse(nm == "mu", st, log(pmax(st, 1e-6)))
  o <- optim(par = th0, fn = nll, fam = fam, x = x,
             method = if (length(th0) == 1) "Brent" else "Nelder-Mead",
             lower = if (length(th0) == 1) th0 - 10 else -Inf,
             upper = if (length(th0) == 1) th0 + 10 else Inf,
             hessian = TRUE,
             control = list(reltol = 1e-12, maxit = 5000))
  est <- setNames(ifelse(nm == "mu", o$par, exp(o$par)), nm)
  # standard errors: normal approximation at the optimum, moved to the natural
  # scale by the delta method (d exp(t) / dt = exp(t))
  se_t <- tryCatch(sqrt(diag(solve(o$hessian))), error = function(e) rep(NA_real_, length(nm)))
  se   <- ifelse(nm == "mu", se_t, se_t * est)
  list(est = est, se = se, loglik = -o$value, k = length(nm),
       converged = o$convergence == 0)
}

# the fit the pipeline reads by default: NSD filter on, maximum daily distance
fit_key <- "3_active_moves_cleaned_filter_nsd_sl_max"

fits_par <- list()

for (i in seq_len(nrow(cases))) {
  sp_tag <- gsub(" ", "_", cases$species[i])
  d <- fread(file.path(out_dir, "Studies", sp_tag, "7_migration",
                       "3_active_moves_cleaned.csv"))
  par_rows <- list()
  loo_rows <- list()
  for (filt in c("none", "nsd")) {
    dd <- if (filt == "nsd") d[migration_nsd %in% FALSE] else d
    for (sl in c("sl_max", "sl_median")) {
      fid <- sprintf("3_active_moves_cleaned_filter_%s_%s", filt, sl)
      x   <- dd[[sl]]
      x   <- x[is.finite(x) & x > L_km]
      fs  <- lapply(names(families), fit_family, x = x)
      names(fs) <- names(families)
      for (fam in names(fs)) {
        f <- fs[[fam]]
        if (!f$converged) warning("MLE did not converge: ", cases$species[i], " / ", fam, " / ", fid)
        par_rows[[length(par_rows) + 1]] <- data.table(
          kernel = fam, fit_id = fid, variable = names(f$est),
          # the delivered file carries a posterior; here mean = median = the MLE
          # and the spread is the normal approximation at the optimum
          mean = round(f$est, 6), median = round(f$est, 6),
          sd = round(f$se, 6), mad = round(f$se, 6),
          q5 = round(f$est - 1.6449 * f$se, 6), q95 = round(f$est + 1.6449 * f$se, 6),
          rhat = 1, ess_bulk = NA_real_, ess_tail = NA_real_,
          n_divergent = 0L, max_rhat = 1)
      }
      # AIC/2 stand-in for elpd_loo, see the header: maximised log-likelihood
      # minus the number of parameters. It ranks the families; it is not LOO.
      el <- vapply(fs, function(f) f$loglik - f$k, numeric(1))
      lo <- data.table(fit_id = fid, kernel = names(el), elpd_loo = round(el, 4),
                       looic = round(-2 * el, 4))[order(-elpd_loo)]
      lo[, `:=`(rank = seq_len(.N),
                elpd_diff = round(elpd_loo - elpd_loo[1], 4),
                se_diff = NA_real_, p_worse = NA_real_,
                diag_diff = "", diag_elpd = "",
                se_elpd_loo = NA_real_, p_loo = NA_real_, se_p_loo = NA_real_,
                se_looic = NA_real_,
                comment = "synthetic: MLE and AIC/2, not Stan and not LOO",
                delta_looic = round(looic - looic[1], 4))]
      loo_rows[[length(loo_rows) + 1]] <-
        lo[, .(fit_id, kernel, rank, elpd_diff, se_diff, p_worse, diag_diff, diag_elpd,
               elpd_loo, se_elpd_loo, p_loo, se_p_loo, looic, se_looic, comment,
               delta_looic)]
    }
  }
  pr <- rbindlist(par_rows)
  lr <- rbindlist(loo_rows)
  dir.create(file.path(out_dir, "Studies", sp_tag, "9_distance_fits"),
             recursive = TRUE, showWarnings = FALSE)
  fwrite(pr, file.path(out_dir, "Studies", sp_tag, "9_distance_fits",
                       "9_distance_fits_parameters.csv"))
  fwrite(lr, file.path(out_dir, "Studies", sp_tag, "9_distance_fits",
                       "9_distance_fits_loo_comparison.csv"))
  fits_par[[i]] <- cbind(species = cases$species[i], pr)

  best <- lr[fit_id == fit_key][rank == 1]
  sel  <- pr[fit_id == fit_key & kernel == best$kernel]
  cat(sprintf("%-24s %s -> %-11s (%s)%s\n", cases$species[i], fit_key, best$kernel,
              paste(sprintf("%s=%s", sel$variable, sel$median), collapse = ", "),
              if (best$kernel == "lognormal") "" else "  <- NOT the family it was drawn from"))
}

#-------------------------------------------------------------------------------
# what was drawn, next to the data

truth <- rbindlist(truth)
# what the fit recovered for the fit the pipeline actually uses, so the truth
# table can be read against it without opening the fit files
rec <- rbindlist(fits_par)[fit_id == fit_key & kernel == "lognormal",
                           .(fitted_meanlog = median[variable == "mu"],
                             fitted_sdlog   = median[variable == "sigma"]), by = species]
truth <- merge(truth, rec, by = "species", sort = FALSE)
fwrite(truth, file.path(out_dir, "synthetic_kernel_truth.csv"))

writeLines(c(
  "# Synthetic kernel set",
  "",
  sprintf("Written by `spillover/scripts/side_synthetic_kernels.R` on %s.",
          format(Sys.Date())),
  "**Not data.** Four invented species whose daily-step distribution and roost",
  "fidelity are known, so the convolution can be run against a known answer.",
  "",
  "Every value is a measured extreme of the 191 delivered species.",
  "",
  "| species | case | median step | sdlog | q99.9 | roost fidelity |",
  "|---|---|---|---|---|---|",
  sprintf("| *%s* | %s | %.3f km | %.3f | %.1f km | %.3f |",
          truth$species, truth$case, exp(truth$true_meanlog), truth$true_sdlog,
          qlnorm(0.999, truth$true_meanlog, truth$true_sdlog), truth$true_fidelity),
  "",
  "The real extremes they bracket:",
  "",
  "| | real minimum | real maximum |",
  "|---|---|---|",
  "| median step | 0.145 km (*Centropus grillii*) | 147.2 km (*Fulmarus glacialis*) |",
  "| q99.9 step | 0.758 km (*Tragopan satyra*) | 1630 km (*Limosa haemastica*) |",
  "| q99.9 / median | 2.1 | 1926 (*Gallinago gallinago*) |",
  "| `stay_share` | 0.000 (*Calonectris diomedea*) | 0.9933 (*Tragopan satyra*) |",
  "",
  "The long pair stops at a 507 km tail (*Fulmarus*'s own) rather than the",
  "global maximum of 1630 km, which would need a 4407 x 4407 kernel - twice the",
  "most expensive real species ever run.",
  "",
  "**Two of the three pairs are not birds, on purpose.** Step length and roost",
  "fidelity are anti-correlated in the real data (Spearman -0.69), so",
  "\"long step + always the same roost\" and \"short step + never the same roost\"",
  "are nearly empty corners in nature. They are crossed anyway: that is how the",
  "two effects are separated. This set is for understanding the machinery, not",
  "for representing nature.",
  "",
  "**An artefact to put in the legend of any plot showing these species.** For a",
  "species whose whole kernel is sub-kilometre, \"moves its roost more than",
  "500 m every night\" asks for an extreme slice of its own distribution, so its",
  "roost moves pile up just above 0.5 km - about one grid cell a night - instead",
  "of spreading over the kernel. `p_move_above_stay_km` in",
  "`synthetic_kernel_truth.csv` says how severe this is per species:",
  "",
  paste0("| ", paste(truth$species, collapse = " | "), " |"),
  paste0("|", strrep("---|", nrow(truth))),
  paste0("| ", paste(sprintf("%.3f", truth$p_move_above_stay_km), collapse = " | "), " |"),
  "",
  "The folder has the shape of `spillover/data/kernels`, so a script that reads",
  "the delivered kernels reads this one with `--kernels=<this folder>`.",
  "",
  "`synthetic_kernel_truth.csv` gives the drawn parameters next to the",
  "recovered ones. The fits are maximum likelihood with an AIC/2 stand-in for",
  "`elpd_loo`, not Stan posteriors and not LOO; they exist to rank the five",
  "families, and the true family is lognormal in all four cases.",
  "",
  "**The two faithful species have `stay_share` = 1 exactly.** Their roost",
  "never moves, so the roost surface never spreads and every day's reach map is",
  "the same excursion around the start cell - the cleanest check of the",
  "convolution there is. Code that recovers the excursion kernel as",
  "`(K_roost - stay*delta_0) / (1 - stay)` divides by zero on them; it should",
  "build the excursion kernel directly with `stay = 0` instead.",
  "",
  "There are no suitability maps, abundances or WNV parameters for these",
  "species: this set tests the kernel half of the model and nothing else.",
  "",
  "Regenerate rather than edit - the folder is disposable:",
  "",
  "```",
  "Rscript spillover/scripts/side_synthetic_kernels.R",
  "```"),
  file.path(out_dir, "README.md"))

cat("\ntrue vs recovered (", fit_key, "):\n", sep = "")
print(truth[, .(species, true_meanlog = round(true_meanlog, 4),
                fitted_meanlog = round(fitted_meanlog, 4),
                true_sdlog, fitted_sdlog = round(fitted_sdlog, 4),
                true_fidelity, written_stay_share = round(written_stay_share, 4),
                roost_q90_km = round(roost_q90_km, 2),
                p_move_above_stay_km = round(p_move_above_stay_km, 3))])
cat("\nkernel window each species implies on a 0.74 km grid (tail cut at q99.9):\n")
for (i in seq_len(nrow(truth))) {
  q <- qlnorm(0.999, truth$true_meanlog[i], truth$true_sdlog[i])
  r <- max(3, ceiling(q / 0.74)); n <- 2 * r + 1
  cat(sprintf("  %-24s q99.9 %8.1f km -> %5d x %-5d cells (%6.2f M)\n",
              truth$species[i], q, n, n, n * n / 1e6))
}
cat("\nwritten to ", out_dir, "\n", sep = "")
