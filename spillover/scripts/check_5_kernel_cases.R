### E4Warning
### Spillover
### CHECK 5 - What the kernel chain looks like for four contrasting species:
###            small vs large daily step, rarely vs often changes roost
### Authors: Anne K Scharf
###
### NOT A PIPELINE STEP. Nothing downstream reads what it writes; it is run to
### look at the behaviour of the kernel machinery, not to produce a result. The
### pipeline is 01 -> 02, 03 -> 04 -> 05, 06 -> 07 -> 08 -> 09 -> 10 -> 11
### (README.md).
###
### Summary:
###   Two numbers decide how a species spreads in 07, and they do so in opposite
###   ways: the width of the fitted daily-distance kernel (how far it can go at
###   all) and `stay_share`, the measured probability that the bird keeps its
###   roost (how much of that width it actually uses). The day surfaces of 07
###   mix both effects with the shape of the wetland and with habitat
###   suitability, so it is hard to see from them which number is doing what.
###
###   This check removes everything else. It runs the SAME two-level daily chain
###   as 07 -
###       roost_n = roost_(n-1) * K_roost      K_roost = (1-stay) K + stay d(0)
###       reach_n = roost_n     * K_move       K_move  = K
###   - but from a SINGLE POINT, on a blank grid, with NO habitat suitability.
###   What is drawn is therefore the kernel surface itself: the probability of
###   where one bird starting at one place could be on day 1..5, given only its
###   kernel and its roost fidelity.
###
###   Four species, picked from the 04 table (or named with --species=):
###     1. SMALL step   - smallest kernel window radius
###     2. LARGE step   - largest kernel window radius
###     3. STAYS        - highest stay_share (rarely changes roost)
###     4. MOVES        - lowest stay_share (often changes roost)
###   Only species with at least `min_steps` used steps and `min_inds`
###   individuals are eligible, so a case is never illustrated with a species
###   that rests on one bird and a handful of days (open question: 5 of the 99
###   run species have a single tracked individual).
###
###   WHAT IT IS NOT. The grid cell is NOT 1 km here. A wide-ranging species has
###   a kernel window of several hundred km (median 370, max 1209 under
###   quantile_obs), and five days of that on the pipeline's 1/120 degree grid is
###   an array of ~10^8 cells. The cell size is therefore set per species, so
###   that the kernel window always spans `cells_per_radius` cells; the panel
###   captions and the CSV state the cell size used. For a short-ranging species
###   this lands near 1 km anyway (the mallard: window 56 km -> ~0.9 km cells),
###   so its panels are close to what 07 computes; for a wide-ranging one the
###   picture is the right shape at a coarser resolution. Set `--grid=0.9` to
###   force one cell size for all four, if the comparison matters more than the
###   wide species being computable.
###
###   Because the start is a point and there is no suitability, the distances
###   below are NOT comparable with the q50/q90 of 07 (which measures from the
###   nearest cell of a whole wetland and is pulled in by the habitat weighting).
###   They are comparable BETWEEN the four species, which is the point.
###
###   Input : spillover/results/kernels/step_stats/{step_hash}/
###             kernel_step_stats_{fit_id}.csv    (04: window radius, stay_share)
###           spillover/data/raw/kernels/Studies/{Genus_species}/9_distance_fits/*.csv (fits)
###   STEP 2 - the same four cases, with habitat suitability. The second figure
###   repeats the four rows with the roost surface multiplied by a suitability
###   field once a day, on the `suit_step` step, exactly as 07 does, and ends
###   each row with a panel of that field alone, so the day maps beside it can be
###   read against the landscape that shaped them.
###
###   The field is SYNTHETIC and is the SAME for all four species. It is defined
###   analytically in km around the origin, so a row's cell size changes only how
###   finely it is sampled, never what it is. That is deliberate: with each
###   species' own HSM map the rows would differ for two reasons at once and the
###   comparison between the cases - which is the whole point of this check -
###   would be lost. It is a sum of plane waves over `hsm_octaves` octaves, so
###   there is structure at every scale (the four species span two orders of
###   magnitude of range, and a single-scale field would be noise to one of them
###   and a constant to another), with the lowest `hsm_zero_share` of it set to 0
###   for unusable land.
###
###   IT IS NOT A HABITAT MODEL. Nothing in it is estimated from anything and it
###   has no relation to any species. It stands in for "the landscape is patchy
###   at all scales and some of it is unusable", so that the EFFECT of the daily
###   weighting can be seen on its own. The real maps enter at 05 and 07.
###
###   STEP 3 - the same four cases, with the epidemiology on top of step 2. Two
###   things change, both from the table of 01 through epi_days() / epi_weights()
###   of 00_settings.R:
###     - each species runs for ITS OWN number of days, incubation plus infectious
###       period, instead of a flat n_days. Of these four: 5, 5, 6 and 8 days.
###     - each day carries the fraction of it the bird spends infectious: 0 while
###       incubating, a fraction on the two boundary days, 1 in the middle.
###   The bird FLIES THROUGHOUT - incubation is handled by the weight and never by
###   holding the bird back, because an incubating bird is travelling and becomes
###   infectious wherever it has got to by then, not back at the wetland.
###
###   The weight does not change the SHAPE of a day's surface (for one species,
###   multiplying by a scalar and renormalising changes nothing); it changes how
###   much that day counts when species are summed into a community at 08. The
###   figure therefore draws WEIGHT x probability on one scale per row, so that an
###   incubating day comes out blank - the bird is there, it just cannot pass the
###   virus on. The 90 % circle is still drawn on those days to show where it is.
###
###   THE EPIDEMIOLOGY IS SIMULATED. 01 writes placeholder incubation times and
###   infectious periods, not literature values, and they are now load-bearing:
###   they set both the run length and the weights. Nothing that depends on them
###   is reportable until they are replaced.
###
###   Output: spillover/results/kernels/step_stats/{step_hash}/
###             check_kernel_cases_{fit_id}.csv          (all three steps, column `step`)
###             check_kernel_cases_{fit_id}.png          (step 1: kernel alone)
###             check_kernel_cases_habitat_{fit_id}.png  (step 2: + habitat)
###             check_kernel_cases_epi_{fit_id}.png      (step 3: + epidemiology)
###
### HPC: No. Seconds to a couple of minutes for four species and five days.
###
### Run from the project folder (e4w), after 04:
###   Rscript spillover/scripts/check_5_kernel_cases.R
###   Rscript spillover/scripts/check_5_kernel_cases.R --species="Anas platyrhynchos,Ciconia nigra,Corvus corone,Turdus merula"
###   Rscript spillover/scripts/check_5_kernel_cases.R --days=5 --grid=0.9

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
})

source(file.path("spillover", "scripts", "00_settings.R"))
source(file.path("spillover", "scripts", "00_kernel_functions.R"))

args <- commandArgs(trailingOnly = TRUE)
arg_val <- function(name, default) {
  a <- grep(sprintf("^--%s=", name), args, value = TRUE)
  if (!length(a)) return(default)
  sub(sprintf("^--%s=", name), "", a[1])
}

# ---- settings of the check -------------------------------------------------------
n_days_check    <- as.integer(arg_val("days", 5L))
# how many cells the kernel window radius spans; sets the cell size per species.
# 60 gives a 121 x 121 kernel matrix and a day-5 grid of about 600 x 600 cells.
cells_per_radius <- as.integer(arg_val("cells", 60L))
# force one cell size (km) for every species instead of the adaptive one
grid_km_fixed   <- suppressWarnings(as.numeric(arg_val("grid", NA)))
# a species is only eligible to illustrate a case if its numbers rest on enough data
min_steps       <- as.integer(arg_val("minsteps", 500L))
min_inds        <- as.integer(arg_val("minind", 3L))
# ---- the synthetic habitat field (step 2) ----------------------------------------
# The field is the SAME for all four species, by construction: it is defined in km
# around the origin, so a row's cell size changes only how finely it is sampled.
hsm_seed        <- as.integer(arg_val("hsmseed", 7L))
hsm_octaves     <- as.integer(arg_val("octaves", 11L))   # 2 km ... ~2000 km
hsm_lambda0_km  <- as.numeric(arg_val("lambda0", 2))     # shortest wavelength
hsm_beta        <- as.numeric(arg_val("beta", 0))        # amplitude ~ wavelength^beta;
                                                         # 0 = equal power per octave, so
                                                         # every scale has visible structure
hsm_contrast    <- as.numeric(arg_val("contrast", 1.6))  # how sharp the patches are
hsm_zero_share  <- as.numeric(arg_val("zeroshare", 0.25))# share of unusable cells
# the start cell is a wetland, i.e. habitat the species uses: the field is shifted
# to put a cell of this suitability quantile at the origin
hsm_start_q     <- as.numeric(arg_val("startq", 0.9))
# panel window = this many times the last day's 99 % distance (0 = whole support)
zoom            <- as.numeric(arg_val("zoom", 1.3))
# how many orders of magnitude below the peak the colour scale covers
colour_decades  <- as.numeric(arg_val("decades", 6))
# which surface to draw: "reach" (what 07 reports) or "roost" (what it chains)
surface         <- arg_val("surface", "reach")
if (!surface %in% c("reach", "roost"))
  stop("--surface must be 'reach' or 'roost'")

st <- step_stats(fit_id = fit_id)     # 04: window radius input and stay_share
cat(sprintf("04 table: %d species (%s)\n", nrow(st), step_dir))

# ---- assertions on the kernel machinery ------------------------------------------
# Added 2026-12-20 after an external review pointed out that this script, for all
# its 600 lines of kernel exercise, contained no assertion at all: it drew whatever
# kernel_matrix() and conv_fft() produced and said nothing. If conv_fft shifted the
# surface by a cell, or kernel_matrix returned a kernel twice too wide, it would
# have produced four tidy figures and a CSV. A check that cannot fail buys false
# confidence, which is worse than no check.
#
# These compare against INDEPENDENT references - a direct convolution and a Monte
# Carlo draw of the same fitted kernel - not against the pipeline's own output, so
# they test that the answer is right and not merely that it is reproducible. They
# cost about a second.
cat("\nchecking the kernel machinery against independent references\n")
local({
  set.seed(42)
  # 1. conv_fft against a direct quadruple-loop convolution
  A <- matrix(runif(20), nrow = 5)
  K <- matrix(runif(9), nrow = 3)
  P <- conv_fft(A = A, K = K)
  D <- matrix(0, nrow = nrow(A) + nrow(K) - 1, ncol = ncol(A) + ncol(K) - 1)
  for (i in seq_len(nrow(A))) for (j in seq_len(ncol(A)))
    for (a in seq_len(nrow(K))) for (b in seq_len(ncol(K)))
      D[i + a - 1, j + b - 1] <- D[i + a - 1, j + b - 1] + A[i, j] * K[a, b]
  err <- max(abs(P - D))
  if (!is.finite(err) || err > 1e-10)
    stop("conv_fft does not match a direct convolution (max difference ", err, ")")
  cat(sprintf("  conv_fft vs direct convolution: max difference %.2e  OK\n", err))

  # 2. a point source must stay in its own cell under a delta kernel
  A2 <- matrix(0, nrow = 7, ncol = 7); A2[4, 4] <- 1
  K2 <- matrix(0, nrow = 3, ncol = 3); K2[2, 2] <- 1
  P2 <- conv_fft(A = A2, K = K2)
  if (!identical(as.integer(which(P2 == max(P2), arr.ind = TRUE)[1, ]), c(5L, 5L)))
    stop("conv_fft shifts a point source: a delta kernel moved it off centre")
  cat("  delta kernel leaves a point source in place: OK\n")

  # 3. kernel_matrix total against the analytic mass inside the window
  sp <- st$species[which.max(st$n_steps_used)]       # the best-sampled species
  f  <- suppressWarnings(read_fits(sp_list = sp))
  k  <- f$kernel[1]; p <- parse_pars(f$parameters[1])
  s  <- st$stay_share[st$species == sp]
  R  <- kernel_radius(sp = sp, kernel = k, p = p, L = L_km, dx_km = 1, st = st)
  dx <- R / 40; dy <- R / 40
  K3 <- kernel_matrix(kernel = k, p = p, L = L_km, radius_km = R,
                      dx_km = dx, dy_km = dy, stay = s)
  want <- (1 - s) * F_trunc(r = R, kernel = k, p = p, L = L_km) + s
  rel  <- abs(sum(K3) - want) / want
  if (!is.finite(rel) || rel > 1e-3)
    stop("kernel_matrix total ", sum(K3), " does not match the analytic in-window mass ",
         want, " (relative error ", rel, ")")
  cat(sprintf("  kernel_matrix total vs analytic mass (%s): relative error %.2e  OK\n",
              sp, rel))

  # 4. kernel_matrix against a Monte Carlo draw of the same fitted kernel
  n <- 4e5
  moved <- runif(n) >= s
  rr <- numeric(n)
  rr[moved] <- pmin(q_trunc(u = runif(sum(moved)), kernel = k, p = p, L = L_km), R)
  th <- runif(n, 0, 2 * pi)
  ci <- round(rr * cos(th) / dx); ri <- round(rr * sin(th) / dy)
  h_r <- (nrow(K3) - 1) / 2; h_c <- (ncol(K3) - 1) / 2
  keep <- abs(ri) <= h_r & abs(ci) <= h_c
  mc <- matrix(0, nrow = nrow(K3), ncol = ncol(K3))
  tb <- table((ri[keep] + h_r + 1) + (ci[keep] + h_c) * nrow(K3))
  mc[as.integer(names(tb))] <- as.numeric(tb) / n
  tvd <- 0.5 * sum(abs(mc - K3))
  if (!is.finite(tvd) || tvd > 0.02)
    stop("kernel_matrix disagrees with a Monte Carlo draw of the same kernel (TVD ", tvd, ")")
  cat(sprintf("  kernel_matrix vs Monte Carlo (%s, %.0e draws): TVD %.4f  OK\n", sp, n, tvd))
})
cat("kernel machinery OK\n\n")

# ---- pick the four cases ---------------------------------------------------------
sp_arg <- arg_val("species", NA_character_)
if (!is.na(sp_arg)) {
  chosen <- trimws(strsplit(sp_arg, ",")[[1]])
  miss <- setdiff(chosen, st$species)
  if (length(miss))
    stop("not in the 04 table: ", paste(miss, collapse = ", "),
         "\n  (04 only writes the species of `species` in 00_settings.R)")
  cases <- data.table(case = sprintf("case %d", seq_along(chosen)), species = chosen)
} else {
  # the window radius is what the chain actually uses, not max_step_km itself:
  # it is `tail_rule` applied to the observed steps, so it is the honest measure
  # of "how far can this species go in a day" under the current settings.
  elig <- st[n_steps_used >= min_steps & n_individuals >= min_inds]
  if (nrow(elig) < 4)
    stop("only ", nrow(elig), " species in the 04 table pass the sample-size filter",
         " (n_steps_used >= ", min_steps, ", n_individuals >= ", min_inds, ").\n",
         "  04 writes one row per species in `species` (00_settings.R), so run 04",
         " for the full species set first, or name four species with --species=.")
  fits0 <- read_fits(sp_list = elig$species)
  elig <- elig[species %in% fits0$species]
  elig[, radius_km := vapply(seq_len(.N), function(i) {
    k <- fits0[species == elig$species[i]]
    kernel_radius(sp = elig$species[i], kernel = k$kernel, p = parse_pars(k$parameters),
                  L = L_km, dx_km = 1, st = st)
  }, numeric(1))]
  # greedy, in this order, so that no species illustrates two cases: the first
  # case that claims a species keeps it and the next case takes its runner-up.
  want <- list(
    list(case = "1. small daily step",  by = "radius_km",  dec = FALSE),
    list(case = "2. large daily step",  by = "radius_km",  dec = TRUE),
    list(case = "3. rarely moves roost", by = "stay_share", dec = TRUE),
    list(case = "4. often moves roost",  by = "stay_share", dec = FALSE))
  taken <- character(0)
  cases <- rbindlist(lapply(want, function(w) {
    pool <- elig[!species %in% taken]
    pool <- pool[order(get(w$by), decreasing = w$dec)]
    taken <<- c(taken, pool$species[1])
    data.table(case = w$case, species = pool$species[1])
  }))
}

fits <- read_fits(sp_list = cases$species)
cases <- merge(cases, fits[, .(species, kernel, parameters)], by = "species", sort = FALSE)
cases <- merge(cases, st[, .(species, max_step_km, stay_share, n_steps_used, n_individuals)],
               by = "species", sort = FALSE)
setorder(cases, case)
cat("\nthe four cases:\n")
print(cases[, .(case, species, kernel, max_step_km = round(max_step_km, 1),
                stay_share = round(stay_share, 3), n_steps_used, n_individuals)])

# ---- the chain, on a blank grid, from one point ----------------------------------
# Everything here is a plain matrix with an ODD number of rows and columns and the
# origin in the centre cell. conv_fft() returns nrow(A) + nrow(K) - 1, odd + odd - 1
# is odd again, and both the surface and the kernel are symmetric, so the result
# stays centred on the origin and no coordinate bookkeeping is needed.
trim_sym <- function(M, thresh) {
  h_r <- (nrow(M) - 1) / 2
  h_c <- (ncol(M) - 1) / 2
  keep <- which(M >= thresh, arr.ind = TRUE)
  if (!nrow(keep)) return(M)
  r <- max(abs(keep[, "row"] - (h_r + 1)))
  c <- max(abs(keep[, "col"] - (h_c + 1)))
  M[(h_r + 1 - r):(h_r + 1 + r), (h_c + 1 - c):(h_c + 1 + c), drop = FALSE]
}

# radial statistics of a centred surface: the distance within which q of the
# probability lies, measured from the origin (the single start point)
radial_q <- function(M, cell_km, q = c(0.5, 0.9, 0.99)) {
  h_r <- (nrow(M) - 1) / 2
  h_c <- (ncol(M) - 1) / 2
  d <- sqrt((rep(-h_r:h_r, times = ncol(M)) * cell_km)^2 +
            (rep(-h_c:h_c, each = nrow(M)) * cell_km)^2)
  v <- as.vector(M)
  o <- order(d)
  cm <- cumsum(v[o]) / sum(v)
  vapply(q, function(qq) d[o][which(cm >= qq)[1]], numeric(1))
}

# ---- the synthetic habitat suitability field -------------------------------------
# One field, defined ANALYTICALLY in km around the origin, so it is the same
# physical landscape for all four species: a row's cell size only changes how
# finely that landscape is sampled, never what it is. That is the point of using
# a synthetic map rather than the real per-species HSM maps - any difference
# between the rows stays attributable to the kernel and the roost fidelity.
#
# It is a sum of plane waves over `hsm_octaves` octaves of wavelength, amplitude
# falling with wavenumber (a pink, 1/f-ish field), three random directions per
# octave. Structure therefore exists at EVERY scale, which matters here because
# the four species span two orders of magnitude of range: a single-scale field
# would be noise to one of them and a constant to another.
#
# NOT a habitat model. It has no relation to any species, and nothing about the
# numbers below is estimated from anything. It stands in for "the landscape is
# patchy at all scales, and some of it is unusable", so that the EFFECT of
# weighting can be seen. The real maps enter the pipeline at 05 and 07.
set.seed(hsm_seed)
.hsm_lam <- hsm_lambda0_km * 2^(seq_len(hsm_octaves) - 1)      # wavelengths, km
.hsm_amp <- .hsm_lam^hsm_beta                                   # pink amplitudes
.hsm_amp <- .hsm_amp / sum(.hsm_amp)
.hsm_dir <- lapply(seq_len(hsm_octaves), function(o) runif(3, 0, pi))
.hsm_pha <- lapply(seq_len(hsm_octaves), function(o) runif(3, 0, 2 * pi))

# The raw field, before any scaling; x and y in km. `min_lambda` drops the octaves
# a grid of that cell size cannot resolve: without it a 20 km cell samples the
# 2 km octave at every 10th wave and the map is speckle, not landscape. The
# retained amplitudes are renormalised, so a coarser map shows the same patches
# at the same contrast, with the detail it cannot hold left out - which is what a
# coarser habitat map is.
z_raw <- function(x, y, min_lambda = 0) {
  use <- which(.hsm_lam >= min_lambda)
  if (!length(use)) stop("cell size resolves no octave of the habitat field")
  amp <- .hsm_amp[use] / sum(.hsm_amp[use])
  z <- numeric(length(x))
  for (n in seq_along(use)) {
    o <- use[n]
    for (j in 1:3) {
      th <- .hsm_dir[[o]][j]
      z <- z + (amp[n] / 3) *
        sin(2 * pi * (x * cos(th) + y * sin(th)) / .hsm_lam[o] + .hsm_pha[[o]][j])
    }
  }
  z
}

# The scaling to [0, 1] and the "unusable" cut-off are derived ONCE, from a
# reference sample spanning the whole field, and then held fixed. Deriving them
# per panel (from whatever window was passed) would rescale the same landscape
# differently in every row, which is exactly what this field exists to avoid.
.hsm_ref <- cbind(runif(2e5, -max(.hsm_lam), max(.hsm_lam)),
                  runif(2e5, -max(.hsm_lam), max(.hsm_lam)))
# one (sd, zero threshold) pair per band limit, so that "unusable on X % of cells"
# is true in every row and not only in the one the constants came from
.hsm_cache <- new.env(parent = emptyenv())
hsm_const <- function(min_lambda) {
  key <- format(min_lambda)
  if (!is.null(.hsm_cache[[key]])) return(.hsm_cache[[key]])
  zr <- z_raw(.hsm_ref[, 1], .hsm_ref[, 2], min_lambda = min_lambda)
  sd <- stats::sd(zr)
  v  <- list(sd = sd, thr = unname(stats::quantile(
    stats::plogis(hsm_contrast * zr / sd), hsm_zero_share)))
  .hsm_cache[[key]] <- v
  v
}
.hsm_full <- hsm_const(0)
.hsm_sr   <- stats::plogis(hsm_contrast * z_raw(.hsm_ref[, 1], .hsm_ref[, 2]) / .hsm_full$sd)

# Where the bird starts. A single point dropped on an arbitrary cell of a patchy
# field lands in poor habitat as often as in good, and then the weighting does
# not show what habitat does to the spread - it shows the surface fleeing a bad
# start, which inflated the day-5 q90 by up to a factor of 20 in testing. The
# model's start is a WETLAND, i.e. habitat the species uses, so the field is
# translated to put a well-suited cell at the origin.
.hsm_off <- local({
  cand <- .hsm_ref[.hsm_sr >= stats::quantile(.hsm_sr, hsm_start_q), , drop = FALSE]
  if (!nrow(cand)) stop("no candidate start cell - lower hsm_start_q")
  cand[1, ]
})
cat(sprintf("\nhabitat field: %d octaves %g-%g km, %.0f %% unusable, suitability at the start %.2f\n",
            hsm_octaves, min(.hsm_lam), max(.hsm_lam), 100 * hsm_zero_share,
            stats::plogis(hsm_contrast * z_raw(.hsm_off[1], .hsm_off[2]) / .hsm_full$sd)))

# suitability on a centred grid of n_r x n_c cells of size cell_km, in [0, 1]
suit_field <- function(n_r, n_c, cell_km) {
  h_r <- (n_r - 1) / 2
  h_c <- (n_c - 1) / 2
  x <- rep(-h_c:h_c, each = n_r) * cell_km + .hsm_off[1]
  y <- rep(-h_r:h_r, times = n_c) * cell_km + .hsm_off[2]
  cn <- hsm_const(4 * cell_km)              # drop what this grid cannot resolve
  s <- stats::plogis(hsm_contrast * z_raw(x, y, min_lambda = 4 * cell_km) / cn$sd)
  # the unusable part of the landscape (sea, outside the range): a hard zero, as
  # in 07, where cells with no suitability value drop out and their mass is
  # redistributed over the rest
  s[s < cn$thr] <- 0
  matrix(s, nrow = n_r, ncol = n_c)
}

run_one <- function(i, habitat = FALSE, step = 1L, days = n_days_check, wts = NULL) {
  sp <- cases$species[i]
  k  <- cases$kernel[i]
  p  <- parse_pars(cases$parameters[i])
  # the window radius under the current tail_rule, in km (grid-independent: the
  # dx_km argument only sets kernel_radius's floor of 3 cells)
  radius_km <- kernel_radius(sp = sp, kernel = k, p = p, L = L_km, dx_km = 1, st = st)
  cell_km <- if (is.finite(grid_km_fixed)) grid_km_fixed else radius_km / cells_per_radius
  stay <- kernel_stay(sp = sp, st = st)
  K_roost <- kernel_matrix(kernel = k, p = p, L = L_km, radius_km = radius_km,
                           dx_km = cell_km, dy_km = cell_km, stay = stay)
  K_move  <- kernel_matrix(kernel = k, p = p, L = L_km, radius_km = radius_km,
                           dx_km = cell_km, dy_km = cell_km, stay = 0)
  cat(sprintf("  %-28s window %8.1f km  cell %7.3f km  kernel %d x %d  stay %.3f\n",
              sp, radius_km, cell_km, nrow(K_roost), ncol(K_roost), stay))
  R <- matrix(1, 1, 1)                       # the single starting point
  out <- vector("list", days)
  for (dd in seq_len(days)) {
    R <- conv_fft(A = R, K = K_roost)        # where it roosts on day dd
    R <- R / sum(R)
    # Suitability enters ONCE per day, on the step named by `suit_step` - the
    # same rule as 07, and for the same reason: weighting both steps multiplies
    # the surface by the same static map n+1 times over n days and compounds.
    if (habitat && suit_step %in% c("roost", "both"))
      R <- R * suit_field(nrow(R), ncol(R), cell_km)
    if (sum(R) <= 0)
      stop("no suitable cell left for ", sp, " on day ", dd,
           " - lower hsm_zero_share")
    R <- R / sum(R)
    R <- trim_sym(R, min_p)
    R <- R / sum(R)
    W <- conv_fft(A = R, K = K_move)         # where it could have been that day
    if (habitat && suit_step %in% c("reach", "both"))
      W <- W * suit_field(nrow(W), ncol(W), cell_km)
    W <- W / sum(W)
    W <- trim_sym(W, min_p)
    W <- W / sum(W)
    M <- if (surface == "reach") W else R
    qd <- radial_q(M, cell_km)
    out[[dd]] <- list(
      day = dd, M = M, cell_km = cell_km,
      stats = data.table(case = cases$case[i], species = sp, kernel = k, day = dd,
                         step = step, habitat = habitat,
                         n_days_species = days,
                         epi_weight = if (is.null(wts)) 1 else wts[day == dd, weight][1],
                         cell_km = cell_km, window_km = radius_km, stay_share = stay,
                         surface = surface,
                         p_origin = M[(nrow(M) + 1) / 2, (ncol(M) + 1) / 2],
                         q50_km = qd[1], q90_km = qd[2], q99_km = qd[3],
                         n_cells = length(M),
                         roost_q90_km = radial_q(R, cell_km)[2],
                         reach_q90_km = radial_q(W, cell_km)[2]))
  }
  out
}

# ---- step 3: the epidemiology ----------------------------------------------------
# Each species runs for ITS OWN number of days - incubation plus infectious period,
# ceiling(infectious_to_day), capped at n_days_max - instead of a flat n_days, and
# each day carries the weight of 00_settings.R's epi_weights(): the fraction of that
# day the bird spends infectious. 0 while it is still incubating, a fraction on the
# two boundary days, 1 in the middle.
#
# The bird FLIES THROUGHOUT. Incubation is handled by the weight, never by holding
# the bird back, because an incubating bird is travelling and becomes infectious
# wherever it has got to by then, not back at the wetland. So the SHAPE of a day's
# surface is untouched by the weighting; what the weight changes is how much that
# day counts when the species are summed into a community (08). For one species on
# its own, multiplying by a scalar and renormalising would change nothing, so the
# figure draws weight x probability on one scale per row: an incubating day is then
# blank - the bird is there, it just cannot pass the virus on.
epi_tab <- read_epi()
days_sp <- epi_days(sp = cases$species, epi = epi_tab)
wts_sp  <- epi_weights(sp = cases$species, days = days_sp, epi = epi_tab)
miss    <- setdiff(cases$species, epi_tab$species)
if (length(miss))
  warning(length(miss), " of the four cases are not in the epidemiology table and ",
          "fall back to ", n_days, " days at weight 1: ", paste(miss, collapse = ", "))

cat("\nrunning the chain - step 1, kernel alone:\n")
runs_plain <- lapply(seq_len(nrow(cases)), run_one, habitat = FALSE, step = 1L)
cat("\nrunning the chain - step 2, kernel x habitat suitability:\n")
runs_hsm   <- lapply(seq_len(nrow(cases)), run_one, habitat = TRUE, step = 2L)
cat("\nrunning the chain - step 3, + epidemiology (own day count and weight):\n")
runs_epi   <- lapply(seq_len(nrow(cases)), function(i)
  run_one(i, habitat = TRUE, step = 3L, days = days_sp[[cases$species[i]]],
          wts = wts_sp[species == cases$species[i]]))
stats <- rbindlist(lapply(c(runs_plain, runs_hsm, runs_epi),
                         function(r) rbindlist(lapply(r, `[[`, "stats"))))

csv_file <- file.path(step_dir, sprintf("check_kernel_cases_%s.csv", fit_id))
fwrite(stats, csv_file)
cat("\nwritten: ", csv_file, "\n", sep = "")
print(stats[, .(case, species, day, cell_km = round(cell_km, 3),
                q50_km = round(q50_km, 2), q90_km = round(q90_km, 2),
                p_origin = signif(p_origin, 3))])

# ---- the figure ------------------------------------------------------------------
# distances span four orders of magnitude between the cases (a crow's hundreds of
# metres against a vulture's hundreds of km), so the labels carry their own unit
km_lab <- function(x) if (!is.finite(x)) "NA" else if (x < 1) sprintf("%.0f m", 1000 * x) else
  if (x < 10) sprintf("%.1f km", x) else sprintf("%.0f km", x)

cases_radius <- stats[match(cases$species, species), window_km]

# One row per case, one panel per day. Within a row every day is drawn on the
# extent of the LAST day, so the growth of the surface is visible; the colour
# scale is shared within a row (the probability per cell falls by orders of
# magnitude as the surface spreads, so one scale across rows would black out
# the wide species).
to_df <- function(M, cell_km, drop_zero = TRUE) {
  h_r <- (nrow(M) - 1) / 2
  h_c <- (ncol(M) - 1) / 2
  d <- data.table(x = rep(-h_c:h_c, each = nrow(M)) * cell_km,
                  y = rep(-h_r:h_r, times = ncol(M)) * cell_km,
                  p = as.vector(M))
  # probability surfaces: a zero cell is empty and is left unpainted. The habitat
  # field: a zero cell is UNUSABLE land and has to be drawn, not left blank.
  if (drop_zero) d[p > 0] else d
}

make_row <- function(runs, i, hab, stp, n_col) {
  r <- runs[[i]]
  sti <- stats[species == cases$species[i] & step == stp]
  nd  <- length(r)
  # Step 3 draws WEIGHT x probability, so a day the bird spends incubating comes
  # out empty: it is flying and its surface exists, it simply cannot infect a
  # mosquito yet. The shape of a day is identical to step 2 - only its height
  # changes - which is the honest picture of what the weight does.
  wt  <- if (stp == 3L) sti[order(day)]$epi_weight else rep(1, nd)
  dfs <- lapply(seq_len(nd), function(dd) to_df(r[[dd]]$M * wt[dd], r[[dd]]$cell_km))
  # The support of the surface is set by min_p = 1e-12 and is far wider than
  # anything one can see: drawn in full, the mallard's informative core is a dot
  # in the middle of an empty square. The window is therefore `zoom` times the
  # LAST day's 99 % distance (--zoom=0 draws the whole support instead).
  full <- max(abs(c(to_df(r[[nd]]$M, r[[nd]]$cell_km)$x,
                    to_df(r[[nd]]$M, r[[nd]]$cell_km)$y)))
  win  <- if (zoom > 0) min(full, zoom * sti[day == nd, q99_km]) else full
  allv <- unlist(lapply(dfs, function(d) d$p))
  # Some decades below the peak. A quantile of the CELL VALUES is useless here:
  # the surface is trimmed at min_p = 1e-12, so most cells sit in the far tail
  # and a 1 % quantile puts the whole visible structure into the top colour.
  # (a fixed per-cell floor, as the pipeline figures use, would mean a different
  #  thing in each row here, because the rows differ in cell size)
  lims <- prob_lims(allv, floor_log10 = log10(max(allv)) - colour_decades)
  panels <- lapply(seq_len(nd), function(dd) {
    s <- sti[day == dd]
    ggplot(dfs[[dd]], aes(x = x, y = y, fill = log10(p))) +
      geom_raster() +
      scale_fill_prob(lims, name = prob_fill_name(what = "this species",
                                                 cell_km = r[[1]]$cell_km)) +
      # the 90 % circle, so the rows can be compared by eye and not only by
      # reading the subtitles: everything inside it holds 90 % of the probability
      geom_path(data = data.table(a = seq(0, 2 * pi, length.out = 181))[
                  , .(x = s$q90_km * cos(a), y = s$q90_km * sin(a), p = NA_real_)],
                colour = "grey20", linetype = "dashed", linewidth = 0.3) +
      annotate("point", x = 0, y = 0, colour = "cyan3", size = 0.8) +
      coord_fixed(xlim = c(-win, win), ylim = c(-win, win), expand = FALSE) +
      labs(title = if (stp == 3L)
             sprintf("Day %d  ·  infectious %.0f %%", dd, 100 * wt[dd]) else
             sprintf("Day %d", dd),
           subtitle = if (stp == 3L && wt[dd] == 0)
             "incubating - flying, cannot transmit" else
             sprintf("50 %% within %s, 90 %% within %s",
                     km_lab(s$q50_km), km_lab(s$q90_km)),
           x = if (dd == 1) "km from start" else NULL,
           y = if (dd == 1) "km from start" else NULL) +
      theme_minimal(base_size = 10) +
      theme(plot.title = element_text(face = "bold",
                                      colour = if (stp == 3L && wt[dd] == 0) "grey55" else "black"),
            plot.subtitle = element_text(size = 8, colour = "grey30"),
            axis.text = element_text(size = 6),
            panel.grid = element_blank(),
            panel.background = element_rect(fill = "grey97", colour = NA))
  })
  # last panel of the row: the habitat field alone, on that row's window and cell
  # size, so the day panels beside it can be read against the landscape that
  # shaped them. Same field in every row - only the extent and the sampling differ.
  if (hab) {
    cell <- r[[1]]$cell_km
    n <- 2 * ceiling(win / cell) + 1
    hd <- to_df(suit_field(n, n, cell), cell, drop_zero = FALSE)
    panels <- c(panels, list(
      ggplot(hd, aes(x = x, y = y, fill = p)) +
        # geom_tile, not geom_raster: the cell centres come from floating-point
        # arithmetic and raster drops rows it thinks are unevenly spaced, which
        # left white stripes across the panel
        geom_tile(width = cell, height = cell) +
        scale_fill_viridis_c(option = "viridis", limits = c(0, 1), na.value = NA,
                             name = "habitat\nsuitability",
                             # the scale is the same in every row: show it once
                             guide = if (i == nrow(cases)) "colourbar" else "none") +
        annotate("point", x = 0, y = 0, colour = "cyan3", size = 0.8) +
        coord_fixed(xlim = c(-win, win), ylim = c(-win, win), expand = FALSE) +
        labs(title = "Habitat suitability",
             subtitle = sprintf("0 = unusable (%.0f %%)", 100 * hsm_zero_share),
             x = NULL, y = NULL) +
        theme_minimal(base_size = 10) +
        theme(plot.title = element_text(face = "bold"),
              plot.subtitle = element_text(size = 8, colour = "grey30"),
              axis.text = element_text(size = 6),
              panel.grid = element_blank(),
              panel.background = element_rect(fill = "grey97", colour = NA))))
  }
  # rows are ragged in step 3 (each species runs for its own number of days), so
  # the short ones are padded to keep the day columns aligned across the figure
  if (length(panels) < n_col)
    panels <- c(panels[seq_len(nd)],
                rep(list(patchwork::plot_spacer()), n_col - length(panels)),
                if (hab) panels[length(panels)] else NULL)
  lab <- wrap_elements(grid::textGrob(
    sprintf("%s\n%s\nwindow %s  ·  stays %.0f %%%s",
            cases$case[i], cases$species[i], km_lab(cases_radius[i]),
            100 * cases$stay_share[i],
            if (stp == 3L) sprintf("\n%d days (incubation + infectious)", nd) else ""),
    rot = 90, gp = grid::gpar(fontsize = 9, fontface = "bold")))
  (lab | wrap_plots(panels, nrow = 1, guides = "collect")) + plot_layout(widths = c(0.05, 1))
}

make_fig <- function(runs, hab, stp) {
  n_col <- max(vapply(runs, length, integer(1))) + as.integer(hab)
  rows <- lapply(seq_len(nrow(cases)), function(i) make_row(runs, i, hab, stp, n_col))
  wrap_plots(rows, ncol = 1) +
    plot_annotation(
      title = switch(as.character(stp),
        "1" = sprintf("The kernel chain alone: where one bird could be on days 1-%d",
                      n_days_check),
        "2" = sprintf("Kernel x habitat suitability: where one bird could be on days 1-%d",
                      n_days_check),
        "3" = "Kernel x habitat x epidemiology: where one bird could be while it can transmit"),
      subtitle = paste0(
        "Single starting point (cyan), blank grid. ",
        if (hab) paste0(
          "The roost surface is multiplied by the habitat field (last panel) once a day, on the ",
          suit_step, " step, and renormalised - the same rule as 07.\n",
          "The habitat field is SYNTHETIC and identical for all four species: it stands in for 'the landscape is patchy at all scales and some of it is unusable', so that the effect of weighting can be seen.\n")
        else paste0(
          "NO habitat suitability: only the fitted daily-distance kernel and the measured roost fidelity.\n",
          "Each day the ROOST is convolved with the kernel mixed with the 'kept its roost' mass, then the day's excursion radiates from it (the surface drawn is the ",
          surface, ").\n"),
        if (stp == 3L) paste0(
          "Each species runs for ITS OWN incubation + infectious window, and each day is drawn at WEIGHT x probability: an incubating day is blank because the bird cannot transmit, not because it is not there.\n",
          "THE EPIDEMIOLOGY IS SIMULATED (01) - placeholder incubation times and infectious periods, not literature values. Nothing that depends on them is reportable.\n") else "",
        "Kernel tail ", tail_rule_label(), "; fit ", fit_id, "."),
      caption = paste0(
        "The cell size differs between rows: it is set so the kernel window spans ", cells_per_radius,
        " cells, because five days of a 1000 km window on the 1 km pipeline grid is ~10^8 cells.\n",
        if (zoom > 0) sprintf("Each panel is clipped to %.2g x the last day's 99 %% distance; the surface continues past the edge, down to min_p = %g.\n", zoom, min_p) else "",
        "Dashed circle = the 90 % distance. Colour covers about ", colour_decades,
        " orders of magnitude below each row's peak (rounded out to whole decades, so that the\nlegend reads in round numbers); paler than that is drawn in the palest colour, not blank.\n",
        if (hab) paste0("The habitat field is NOT a habitat model and has no relation to any species: ",
                        hsm_octaves, " octaves of plane waves from ", hsm_lambda0_km, " km up, seed ",
                        hsm_seed, ". The real maps enter the pipeline at 05 and 07.\n") else "",
        "Distances are from the single start point and are NOT comparable with the q50/q90 of 07, which measures from a whole wetland.\n",
        "Run ", format(Sys.Date()), " · step stats ", step_hash),
      theme = theme(plot.title = element_text(face = "bold", size = 14),
                    plot.subtitle = element_text(size = 9, colour = "grey25"),
                    plot.caption = element_text(size = 8, colour = "grey40", hjust = 0)))
}

figs <- list(list(runs = runs_plain, hab = FALSE, stp = 1L, tag = ""),
             list(runs = runs_hsm,   hab = TRUE,  stp = 2L, tag = "_habitat"),
             list(runs = runs_epi,   hab = TRUE,  stp = 3L, tag = "_epi"))
for (f in figs) {
  png_file <- file.path(step_dir, sprintf("check_kernel_cases%s_%s.png", f$tag, fit_id))
  n_col <- max(vapply(f$runs, length, integer(1))) + as.integer(f$hab)
  ggsave(filename = png_file, plot = make_fig(f$runs, f$hab, f$stp),
         width = 2.6 * n_col + 1.2, height = 3.2 * nrow(cases) + 1.8,
         dpi = 200, bg = "white", limitsize = FALSE)
  cat("written: ", png_file, "\n", sep = "")
}

# what the habitat weighting did to the spread, per species and day
cmp <- dcast(stats[step <= 2L], case + species + day ~ habitat,
             value.var = c("q50_km", "q90_km"))
setnames(cmp, c("q50_km_FALSE", "q50_km_TRUE", "q90_km_FALSE", "q90_km_TRUE"),
         c("q50_kernel", "q50_habitat", "q90_kernel", "q90_habitat"))
cmp[, ratio_q90 := q90_habitat / q90_kernel]
cat("\neffect of the habitat weighting (q90, km):\n")
print(cmp[, .(case, day, q90_kernel = round(q90_kernel, 2),
              q90_habitat = round(q90_habitat, 2), ratio = round(ratio_q90, 3))])

# step 3: how far the bird has got by the time it can transmit at all
cat("\nepidemiology - the days that actually count:\n")
print(stats[step == 3L, .(case, species, day, n_days_species,
                          infectious = sprintf("%3.0f %%", 100 * epi_weight),
                          q90_km = round(q90_km, 2))])
cat("\nfirst infectious day, and how far the surface has spread by then:\n")
print(stats[step == 3L & epi_weight > 0,
            .(first_infectious_day = min(day),
              q90_km_then = round(q90_km[which.min(day)], 2),
              q90_km_last = round(q90_km[which.max(day)], 2)), by = .(case, species)])
