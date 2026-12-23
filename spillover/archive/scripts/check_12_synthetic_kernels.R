### E4Warning
### Spillover
### CHECK 12 - A SYNTHETIC kernel data set: four cases whose truth is known
###            (long / short daily step x high / low roost fidelity)
### Authors: Anne K Scharf
###
### NOT A PIPELINE STEP, and it writes no result. It writes INPUT: a complete,
### fake copy of the delivered kernel folder, built from distributions we chose
### ourselves, so that the kernel machinery can be run on data whose true answer
### is known. The pipeline is 01, 02 -> 03 -> 04 -> 05, 06 -> 07 -> 08 -> 09 ->
### 10 -> 11 -> 12 -> 13 (README.md).
###
### Summary:
###   Everything downstream of the kernels rests on two numbers per species: how
###   wide the fitted daily-distance kernel is, and `stay_share`, the measured
###   probability that the bird keeps its roost. check_5 shows what they do by
###   picking four contrasting REAL species, but a real species comes with its
###   own sample size, its own tail and its own unknown truth, so a surprise in
###   a figure can always be the data rather than the code.
###
###   This script removes that ambiguity. It generates the four corners of the
###   2 x 2 the user asked for -
###     1. long max step, HIGH roost fidelity   Synthavis longifidelis
###     2. long max step, LOW  roost fidelity   Synthavis longivagans
###     3. short max step, HIGH roost fidelity  Synthavis brevifidelis
###     4. short max step, LOW  roost fidelity  Synthavis brevivagans
###   - as a folder that looks exactly like spillover/data/kernels: one
###   Studies/{Genus_species}/7_migration/3_active_moves_cleaned.csv of raw daily
###   steps per species, and the two 9_distance_fits CSVs. 04, check_5, check_6
###   and check_7 then read it without knowing it is synthetic:
###
###     Rscript spillover/scripts/check_12_synthetic_kernels.R
###     Rscript spillover/scripts/04_kernel_step_stats.R  --kernels=spillover/local/kernels_synthetic
###     Rscript spillover/scripts/check_6_roost_chain.R   --kernels=spillover/local/kernels_synthetic
###
###   `--kernels=DIR` (00_settings.R) is the only change the pipeline needed. A
###   synthetic set has its own `kernel_set` hash and therefore its own
###   `step_hash`: it writes into its own step folder and cannot overwrite the
###   statistics of the real kernels.
###
###   HOW THE FOUR ARE BUILT. For each species, `n_ind` individuals are each
###   followed for `n_cycles` consecutive day cycles.
###     - EXCURSION distance. `sl_max` is drawn from a lognormal truncated below
###       at L_km (50 m, as the real fits are), with median `step_median_km`
###       (25 km long / 0.8 km short) and `step_sdlog`. That is the distribution
###       the fits in this folder describe, and it is what makes a species
###       long- or short-stepped. `sl_median` is drawn inside (L, sl_max) with a
###       Beta(2, 3), so the median daytime distance is always under the maximum
###       one, as in the real tables.
###     - ROOST FIDELITY. High = the roost coordinate NEVER changes: the bird
###       returns to the same roost on all `n_cycles` nights, so 04 measures
###       stay_share = 1 exactly. Low = the roost moves EVERY night, by a
###       distance drawn from the same excursion kernel but conditioned on being
###       larger than `stay_km` (00_settings.R, 0.5 km), so 04 measures
###       stay_share = 0 exactly. "Never returns to the same roost" is a
###       statement about places and the model only knows distances, so the
###       conditioning is how 0 % fidelity is written in the model's own
###       language - without it a short-stepped bird would land inside the
###       0.5 km threshold on a third of its nights and measure as partly
###       faithful (assistant default, 2026-12-23; see the decision log).
###     - No step is migratory (`migration_nsd` is FALSE throughout), so the two
###       delivered filters (`filter_none`, `filter_nsd`) give the same fit here.
###
###   WHAT stay_share = 1 MEANS DOWNSTREAM. `kernel_matrix()` refuses stay >= 1
###   (the kernel would be a point mass and the species could not move at all),
###   so case 1 and case 3 stop 07 and check_5 with that error unless the caller
###   caps the value. That is the honest behaviour of 100 % fidelity and it is
###   left in place here: this script writes the data, it does not weaken the
###   guard. `--maxstay=0.999` writes a roost move on a few nights instead, so
###   the same four cases can be pushed through the full chain.
###
###   THE FITS ARE NOT STAN FITS. The delivered CSVs are posterior summaries of
###   five families fitted in Stan and ranked by LOO. Here each family is fitted
###   to the generated distances by MAXIMUM LIKELIHOOD, using this project's own
###   `f_trunc()` so that a parameter means exactly what 00_kernel_functions.R
###   will take it to mean. The columns that carry a posterior (sd, mad, q5, q95)
###   come from the normal approximation at the optimum, `rhat` is 1 and
###   `n_divergent` 0 by construction, and `elpd_loo` is the maximised
###   log-likelihood minus the number of parameters - an AIC/2 stand-in, NOT a
###   LOO estimate. It ranks the families, which is all `read_fits()` uses it
###   for. The true family is lognormal, so a correct pipeline should pick
###   lognormal for all four; the CSV `synthetic_kernel_truth.csv` says what was
###   drawn, so the fit can be compared against it.
###
###   WHAT IT IS NOT. Not a habitat model and not a species: there are no
###   suitability maps, no abundance and no WNV parameters for these four, so 05
###   and 07-13 cannot run on them (`--kernels=` switches the species list to
###   "every species with a kernel fit", with no map required). It tests the
###   kernel half of the model - 04, check_5, check_6, check_7 - and nothing else.
###
###   Output (default spillover/local/kernels_synthetic/, --out= moves it):
###     Studies/{Genus_species}/7_migration/3_active_moves_cleaned.csv
###     Studies/{Genus_species}/9_distance_fits/9_distance_fits_parameters.csv
###     Studies/{Genus_species}/9_distance_fits/9_distance_fits_loo_comparison.csv
###     synthetic_kernel_truth.csv   what was drawn, per species
###     README.md                    the same, in words, next to the data
###
### HPC: No. A few seconds.
###
### Run from the project folder (e4w):
###   Rscript spillover/scripts/check_12_synthetic_kernels.R
###   Rscript spillover/scripts/check_12_synthetic_kernels.R --ind=30 --cycles=200 --seed=2
###   Rscript spillover/scripts/check_12_synthetic_kernels.R --maxstay=0.999

suppressPackageStartupMessages({
  library(data.table)
  library(terra)
})

# L_km, stay_km, R_earth_km, kernel_dir, ... : 00_settings.R
# f_trunc, kernel_d, kernel_p : 00_kernel_functions.R (the likelihood is the
# project's own truncated density, so a fitted parameter means downstream
# exactly what it means here)
source(file.path("spillover", "scripts", "00_settings.R"))
source(file.path("spillover", "scripts", "00_kernel_functions.R"))

args <- commandArgs(trailingOnly = TRUE)
arg_val <- function(flag, default) {
  a <- grep(sprintf("^--%s=", flag), args, value = TRUE)
  if (length(a)) sub(sprintf("^--%s=", flag), "", a[1]) else default
}

out_dir   <- arg_val("out", file.path("spillover", "local", "kernels_synthetic"))
n_ind     <- as.integer(arg_val("ind", 20L))        # individuals per species
n_cycles  <- as.integer(arg_val("cycles", 150L))    # consecutive day cycles each
seed      <- as.integer(arg_val("seed", 1L))
# the largest stay_share this script is allowed to write. 1 is the honest value
# for "returns to the same roost 100 % of the time"; a value below 1 (e.g.
# 0.999) moves the roost on a few nights so that kernel_matrix()'s stay < 1
# guard is not hit and the cases can be run through 07 / check_5.
max_stay  <- as.numeric(arg_val("maxstay", 1))
if (!is.finite(max_stay) || max_stay <= 0 || max_stay > 1)
  stop("--maxstay must be in (0, 1]")

# The four cases. `step_median_km` is the MEDIAN of the drawn excursion
# distances (the lognormal's exp(mu)); `fidelity` is the share of nights on
# which the roost does not move at all.
cases <- data.table(
  case      = c("long step, high roost fidelity",  "long step, low roost fidelity",
                "short step, high roost fidelity", "short step, low roost fidelity"),
  species   = c("Synthavis longifidelis", "Synthavis longivagans",
                "Synthavis brevifidelis", "Synthavis brevivagans"),
  step_median_km = c(25, 25, 0.8, 0.8),
  step_sdlog     = c(0.9, 0.9, 0.9, 0.9),
  fidelity       = c(1, 0, 1, 0))
cases[, fidelity := pmin(fidelity, max_stay)]
# A fidelity below 1 means at least one roost move per individual, so the
# highest value a track of n_cycles nights can express is 1 - 1/(n_cycles - 1).
# Asking for more silently gives that instead, which is why it is said here.
fid_max <- 1 - 1 / (n_cycles - 1)
if (any(cases$fidelity > fid_max & cases$fidelity < 1))
  cat(sprintf("NOTE: %d day cycles can express a fidelity of at most %.4f; the cases asking for\n      more will measure as that (raise --cycles for a finer value).\n",
              n_cycles, fid_max))

# where the fake birds live: scattered over western and central Europe, so the
# coordinates are plausible and the lon/lat distances 04 recomputes are the
# distances drawn here (the generator and 04 both work on the sphere)
lon_range <- c(-6, 16)
lat_range <- c(38, 54)

cat("synthetic kernel set ->", out_dir, "\n")
cat(sprintf("%d individuals x %d day cycles per species, seed %d, L = %.3f km, stay_km = %.2f km\n",
            n_ind, n_cycles, seed, L_km, stay_km))

#-------------------------------------------------------------------------------
# helpers

# draw from a lognormal truncated BELOW at L (inverse CDF, so no rejection loop)
rlnorm_trunc <- function(n, meanlog, sdlog, L) {
  FL <- plnorm(q = L, meanlog = meanlog, sdlog = sdlog)
  qlnorm(p = FL + runif(n = n) * (1 - FL), meanlog = meanlog, sdlog = sdlog)
}

# the same, conditioned on being larger than `lo` as well (the low-fidelity
# roost move: it must clear the stay_km threshold, see the header)
rlnorm_trunc_above <- function(n, meanlog, sdlog, lo) {
  rlnorm_trunc(n = n, meanlog = meanlog, sdlog = sdlog, L = lo)
}

# destination of a great-circle move: start point, bearing (degrees), distance (km).
# terra has no destPoint() and geosphere is not a dependency of this project, so
# the spherical formula is written out here. Checked below against
# terra::distance(), which is what 04 uses to measure these points again.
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
    # Which nights the bird keeps its roost. fidelity = 1 -> all of them. The
    # number of moves is FIXED rather than drawn (exactly (1 - fidelity) of the
    # nights, at least one whenever fidelity < 1), so that the stay_share 04
    # measures is the one that was asked for: with --maxstay=0.999 and a
    # coin flip per night, a bird can draw no move at all and come out at 1,
    # which is the value the whole option exists to avoid.
    keep <- rep(TRUE, n_cycles - 1)
    if (cs$fidelity < 1) {
      n_move <- max(1L, as.integer(round((1 - cs$fidelity) * (n_cycles - 1))))
      keep[sample.int(n = n_cycles - 1, size = n_move)] <- FALSE
    }
    for (t in seq_len(n_cycles - 1)) {
      if (keep[t]) {
        lon[t + 1] <- lon[t]; lat[t + 1] <- lat[t]
      } else {
        # the roost moves like a daytime excursion (the assumption 07 makes),
        # but far enough to count as a changed roost: > stay_km
        dd <- rlnorm_trunc_above(n = 1, meanlog = mu, sdlog = sg,
                                 lo = max(L_km, stay_km))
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

  # the generator against the measurement: 04 recomputes these distances with
  # terra::distance(), so a mistake in dest_point() would be a silent bias in
  # every case. Checked here rather than trusted.
  chk <- terra::distance(x = as.matrix(d[, .(x_1, y_1)]),
                         y = as.matrix(d[, .(x_2, y_2)]),
                         lonlat = TRUE, pairwise = TRUE) / 1000
  err <- max(abs(chk - d$sl_max) / d$sl_max)
  if (err > 0.01)
    stop("dest_point() and terra::distance() disagree by ", signif(100 * err, 3),
         " % for ", cs$species, " - the drawn distances are not the ones 04 will measure")

  dir.create(file.path(out_dir, "Studies", sp_tag, "7_migration"),
             recursive = TRUE, showWarnings = FALSE)
  fwrite(d, file.path(out_dir, "Studies", sp_tag, "7_migration",
                      "3_active_moves_cleaned.csv"))

  # the roost displacement that was actually written (what 04 will measure at
  # lag 1), as a check on the fidelity we asked for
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
    n_individuals = n_ind, n_cycles = n_cycles, n_steps = nrow(d),
    step_median_km = median(d$sl_max), step_q90_km = quantile(d$sl_max, 0.9),
    step_max_km = max(d$sl_max),
    written_stay_share = mean(dsp$d1 < stay_km),
    roost_q50_km = median(dsp$d1), roost_q90_km = quantile(dsp$d1, 0.9))

  cat(sprintf("%-24s %-32s %6d steps, median step %7.2f km, max %8.1f km, stays put %5.1f %% of nights\n",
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

# negative truncated log-likelihood, on the project's own f_trunc(). All
# parameters are positive and fitted on the log scale, except the lognormal's
# meanlog, which is not.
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

fits_par <- list()
fits_loo <- list()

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
  fits_loo[[i]] <- cbind(species = cases$species[i], lr)

  best <- lr[fit_id == fit_key][rank == 1]
  sel  <- pr[fit_id == fit_key & kernel == best$kernel]
  cat(sprintf("%-24s %s -> %-11s (%s)%s\n", cases$species[i], fit_key, best$kernel,
              paste(sprintf("%s=%s", sel$variable, sel$median), collapse = ", "),
              if (best$kernel == "lognormal") "" else "  <- NOT the family it was drawn from"))
}

#-------------------------------------------------------------------------------
# what was drawn, next to the data

truth <- rbindlist(truth)
# what the fit recovered for the fit the pipeline actually uses (fit_key), so
# the truth table can be read against it without opening the fit files
rec <- rbindlist(fits_par)[fit_id == fit_key & kernel == "lognormal",
                           .(fitted_meanlog = median[variable == "mu"],
                             fitted_sdlog   = median[variable == "sigma"]), by = species]
truth <- merge(truth, rec, by = "species", sort = FALSE)
fwrite(truth, file.path(out_dir, "synthetic_kernel_truth.csv"))

writeLines(c(
  "# Synthetic kernel set",
  "",
  sprintf("Written by `spillover/scripts/check_12_synthetic_kernels.R` on %s.",
          format(Sys.Date())),
  "**Not data.** Four invented species whose daily-step distribution and roost",
  "fidelity are known, so the kernel machinery can be run against a known answer:",
  "",
  "| species | case | true kernel | true roost fidelity |",
  "|---|---|---|---|",
  sprintf("| *%s* | %s | lognormal(meanlog = %.4f, sdlog = %.2f) truncated at %.3f km | %.3f |",
          truth$species, truth$case, truth$true_meanlog, truth$true_sdlog,
          truth$true_L_km, truth$true_fidelity),
  "",
  "The folder has the shape of `spillover/data/kernels`, so every script that",
  "reads the delivered kernels reads this one with `--kernels=<this folder>`:",
  "",
  "```",
  "Rscript spillover/scripts/04_kernel_step_stats.R --kernels=<this folder>",
  "Rscript spillover/scripts/check_6_roost_chain.R  --kernels=<this folder>",
  "```",
  "",
  "The fits are maximum likelihood with an AIC/2 stand-in for `elpd_loo`, not",
  "Stan posteriors and not LOO; `synthetic_kernel_truth.csv` gives the drawn",
  "parameters next to the recovered ones. There are no suitability maps,",
  "abundances or WNV parameters for these species, so 05 and 07-13 cannot run",
  "on them.",
  "",
  "Regenerate rather than edit: the file is disposable."),
  file.path(out_dir, "README.md"))

cat("\ntrue vs recovered (", fit_key, "):\n", sep = "")
print(truth[, .(species, true_meanlog = round(true_meanlog, 4),
                fitted_meanlog = round(fitted_meanlog, 4),
                true_sdlog, fitted_sdlog = round(fitted_sdlog, 4),
                true_fidelity, written_stay_share = round(written_stay_share, 4),
                roost_q90_km = round(roost_q90_km, 2))])
cat("\nwritten to ", out_dir, "\n", sep = "")
if (any(truth$true_fidelity >= 1))
  cat("NOTE: a stay_share of 1 is refused by kernel_matrix() (stay must be < 1), so the\n",
      "      high-fidelity cases stop 07 and check_5. --maxstay=0.999 writes a set that runs.\n", sep = "")
