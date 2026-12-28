### E4Warning
### Spillover
### CHECK 5 - What the kernel chain looks like for four contrasting species:
###            small vs large daily step, rarely vs often changes roost
### Authors: Anne K Scharf
###
### NOT A PIPELINE STEP. Nothing downstream reads what it writes; it is run to
### look at the behaviour of the kernel machinery, not to produce a result. The
### pipeline is 01, 02 -> 03 -> 04 -> 05, 06 -> 07 -> 08 -> 09 -> 10 -> 11 -> 12
### -> 13 (README.md).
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
###   where one bird starting at one place could be on day 1..`--days` (5 by
###   default; step 3 instead runs each species for its own infectious window),
###   given only its kernel and its roost fidelity.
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
###   a kernel window of several hundred km (median 362, max 1209 over the 99
###   species of the July run, under quantile_obs), and five days of that on the
###   pipeline's 1/120 degree grid is
###   an array of ~10^8 cells. The cell size is therefore set per species, so
###   that the kernel window always spans `cells_per_radius` cells; the panel
###   captions and the CSV state the cell size used. For a short-ranging species
###   this lands near 1 km anyway (the mallard: window 74 km -> ~1.2 km cells),
###   so its panels are close to what 07 computes; for a wide-ranging one the
###   picture is the right shape at a coarser resolution. Set `--grid=0.9` to
###   force one cell size for all four, if the comparison matters more than the
###   wide species being computable.
###
###   TWO VERSIONS OF EVERY FIGURE. Each of the three steps is drawn twice:
###     - per case (`check_kernel_cases*.png`): every row on its own window and its
###       own colour scale, both set by that row's surface. The only way to SEE a
###       species whose surface is three orders of magnitude smaller than its
###       neighbour's - but the rows cannot be compared with one another. These
###       carry the 90 %, 95 % and 99 % circles, so the weight of the tail is
###       visible: a compact species has the three almost on top of each other.
###     - all cases on one scale (`check_kernel_cases*_same_scale.png`): one window
###       for every row - the 90 % distance of the widest case on its last day, so
###       the figure is zoomed into the 90 % rather than out to the 99 % - one CELL
###       SIZE, and one colour scale. The chain itself cannot run on a common grid
###       (a 1209 km kernel window on a 0.8 km grid is not computable), so the
###       finished surfaces are re-gridded for drawing: a row computed more finely
###       is summed into the common cells, a row computed more coarsely is drawn in
###       blocks of its own cell size. Nothing is interpolated, and a pixel means
###       the same thing in every row. Comparable by construction; the price is that
###       the compact cases are a few cells wide and the widest is visibly blocky.
###       Only the 90 % circle is drawn, the others being outside the window.
###
###   Because the start is a point and there is no suitability, the distances
###   below are NOT comparable with the q50/q90 of 07 (which measures from the
###   nearest cell of a whole wetland and is pulled in by the habitat weighting).
###   They are comparable BETWEEN the four species, which is the point.
###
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
###     - each species runs for ITS OWN number of days, the latent period plus the
###       infectious duration, instead of a flat n_days. With the delivered
###       parameters that is 4 days for 84 of the 99 run species and 5 for the
###       other 15; of these four cases, 4, 4, 4 and 5.
###     - each day carries its epidemiological weight
###       W(s,d) = P(s) x I(s) x f(s,d): f the fraction of the day inside the
###       infectious window (0 while the bird is still latent, a part day at each
###       end, 1 in the middle), P the probability of reaching infectious viraemia
###       at all and I how infectious the bird is while it does. P x I is what used
###       to be called host competence; it is constant over the days, so a day can
###       be fully infectious (f = 1) and still carry a weight well below 1.
###   The bird FLIES THROUGHOUT - the latent period is handled by the weight and
###   never by holding the bird back, because a latent bird is travelling and
###   becomes infectious wherever it has got to by then, not back at the wetland.
###
###   The weight does not change the SHAPE of a day's surface (for one species,
###   multiplying by a scalar and renormalising changes nothing); it changes how
###   much that day counts when species are summed into a community at 09. The
###   figure therefore draws WEIGHT x probability on one scale per row, so that a
###   latent day comes out blank - the bird is there, it just cannot pass the virus
###   on. The 90 % circle is still drawn on those days to show where it is. The
###   panel titles give f and W separately, because only f says "latent".
###
###   THE EPIDEMIOLOGY IS UNCALIBRATED. 01 reads the estimated WNV infection
###   parameters (imputed viraemia curves, threshold 6 log10 PFU/mL) and they are
###   load-bearing: they set both the run length and the weights. The ordering of
###   species is the usable part; the absolute level is not.
###
###   Input : spillover/results/kernels/step_stats/{step_hash}/
###             kernel_step_stats_{fit_id}.csv    (04: window radius, stay_share)
###           spillover/data/kernels/Studies/{Genus_species}/9_distance_fits/*.csv (fits)
###   Output: spillover/results/kernels/step_stats/{step_hash}/
###             check_kernel_cases_{fit_id}.csv          (all three steps, column `step`)
###             check_kernel_cases_{fit_id}.png          (step 1: kernel alone)
###             check_kernel_cases_habitat_{fit_id}.png  (step 2: + habitat)
###             check_kernel_cases_epi_{fit_id}.png      (step 3: + epidemiology)
###             check_kernel_cases_same_scale_{fit_id}.png
###             check_kernel_cases_habitat_same_scale_{fit_id}.png
###             check_kernel_cases_epi_same_scale_{fit_id}.png
###                                                      (the same three, all rows
###                                                       on one window and one scale)
###
### HPC: No. About a minute for four species, five days and the six figures.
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

# A check is not a run, and its report is not a cache: every invocation writes
# into its own folder under spillover/results/checks/kernels/{check}/{stamp}/
# (00_settings.R, check_dir()). What it READS - 04's tables - stays in
# step_dir, which is a cache of the kernel set and is meant to be rewritten.
run_role <- "check"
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
# the same-scale figures: how many decades below the WEAKEST row's peak the shared
# colour scale reaches. The rows differ by orders of magnitude in peak density, so
# the shared scale is anchored on the weakest peak rather than on a fixed number of
# decades below the strongest - otherwise the widest species is painted flat.
shared_decades  <- as.numeric(arg_val("shareddecades", 2))
# the same-scale figures are drawn on one window for every row: this many times the
# 90 % distance of the widest row on its last day ("zoom into the 90 %")
shared_zoom     <- as.numeric(arg_val("sharedzoom", 1.05))
# ... and on one CELL SIZE for every row: this many cells from the centre to the
# edge of that window, i.e. 2 x + 1 cells across every panel. The chain itself
# still runs at each species' own cell size (a 1209 km kernel window cannot be
# computed at 0.8 km cells), so the surfaces are re-gridded onto this common grid
# for drawing - see regrid_centred()
shared_cells    <- as.integer(arg_val("sharedcells", 120L))
# which surface to draw: "reach" (what 07 reports) or "roost" (what it chains)
surface         <- arg_val("surface", "reach")
if (!surface %in% c("reach", "roost"))
  stop("--surface must be 'reach' or 'roost'")

st <- step_stats(fit_id = fit_id)     # 04: window radius input and stay_share
cat(sprintf("04 table: %d species (%s)\n", nrow(st), step_dir))
# this invocation's own folder for the figures and the table (changed 2026-12-23:
# they used to overwrite the previous invocation's inside step_dir)
out_check <- check_dir(check = "kernel_cases", what = fit_id, site = "kernels")
cat("writing this check into:", out_check, "\n")

# ---- assertions on the kernel machinery ------------------------------------------
# Without these, the script would draw whatever kernel_matrix() and conv_fft()
# produced and say nothing: if conv_fft shifted the surface by a cell, or
# kernel_matrix returned a kernel twice too wide, it would still produce four tidy
# figures and a CSV. A check that cannot fail buys false confidence, which is
# worse than no check.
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
# check_9 writes the four cases down so that every exercise uses the same four
# (short / long max step, high / low roost fidelity - the same four corners this
# script used to pick for itself). If that file is there it wins over the
# selection below, unless --species= names the species outright or --ownpick is
# passed. Without it nothing changes: the choice is made here as before.
case_file <- file.path(step_dir, sprintf("case_species_%s.csv", fit_id))
if (is.na(sp_arg) && file.exists(case_file) && !("--ownpick" %in% args)) {
  cs <- data.table::fread(case_file)
  miss <- setdiff(cs$species, st$species)
  if (length(miss)) {
    warning("check_9's case species are not all in the 04 table (", paste(miss, collapse = ", "),
            ") - choosing here instead")
  } else {
    sp_arg <- paste(cs$species, collapse = ",")
    cat("the four cases come from ", case_file, " (check_9); --ownpick ignores it\n", sep = "")
  }
}
if (!is.na(sp_arg)) {
  chosen <- trimws(strsplit(sp_arg, ",")[[1]])
  miss <- setdiff(chosen, st$species)
  if (length(miss))
    stop("not in the 04 table: ", paste(miss, collapse = ", "),
         "\n  (04 only writes the species of `species` in 00_settings.R)")
  cases <- data.table(case = if (exists("cs", inherits = FALSE) &&
                                 identical(chosen, cs$species)) cs$case else
                               sprintf("case %d", seq_along(chosen)),
                      species = chosen)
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
# probability lies, measured from the origin (the single start point).
# 0.95 and 0.99 are carried as well as 0.90 because the per-row figures draw all
# three: the distance between the 90 % and the 99 % circle is the shape of the
# tail, which is what tells a heavy-tailed species from a compact one.
radial_q <- function(M, cell_km, q = c(0.5, 0.9, 0.95, 0.99)) {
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
# NOT a habitat model: nothing in it is estimated from anything and it has no
# relation to any species. The real maps enter the pipeline at 05 and 07.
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
                         # W(s,d) = P x I x f, what 09 multiplies the surface by
                         epi_weight = if (is.null(wts)) 1 else wts[day == dd, weight][1],
                         # f alone: the fraction of the day spent infectious. The
                         # two are NOT the same since 2026-12-22 - P x I (whether
                         # the bird becomes infectious at all, and how strongly)
                         # is inside the weight, so a fully infectious day can
                         # carry a weight of 0.5
                         inf_fraction = if (is.null(wts)) 1 else wts[day == dd, inf_fraction][1],
                         cell_km = cell_km, window_km = radius_km, stay_share = stay,
                         surface = surface,
                         p_origin = M[(nrow(M) + 1) / 2, (ncol(M) + 1) / 2],
                         q50_km = qd[1], q90_km = qd[2], q95_km = qd[3],
                         q99_km = qd[4],
                         n_cells = length(M),
                         roost_q90_km = radial_q(R, cell_km)[2],
                         reach_q90_km = radial_q(W, cell_km)[2]))
  }
  out
}

# ---- step 3: the epidemiology ----------------------------------------------------
# Each species runs for ITS OWN number of days - the latent period plus the
# infectious duration, ceiling(infectious_to_day), capped at n_days_max - instead
# of a flat n_days, and each day carries the weight of 00_settings.R's
# epi_weights(), which since 2026-12-22 is the delivered
#
#     W(s,d) = P(s) x I(s) x f(s,d)
#
# P = the probability the bird reaches infectious viraemia at all, I = how
# infectious it is on average while it does (together: host competence),
# f = the fraction of day d that falls inside the infectious window. The figure
# needs BOTH: the weight says how much the day counts in a community, f alone
# says whether the bird is latent or infectious, and f = 1 with W = 0.5 is an
# ordinary, fully infectious day of a species that infects half of its vectors.
#
# The bird FLIES THROUGHOUT. The latent period is handled by the weight, never by
# holding the bird back, because a latent bird is travelling and becomes
# infectious wherever it has got to by then, not back at the wetland. The weight
# changes the HEIGHT of a day, not its shape - it is how much that day counts when
# the species are summed into a community (09) - so the figure draws
# weight x probability on one scale per row and a latent day comes out blank.
epi_tab <- read_epi()
days_sp <- epi_days(sp = cases$species, epi = epi_tab)
wts_sp  <- epi_weights(sp = cases$species, days = days_sp, epi = epi_tab)
miss    <- setdiff(cases$species, epi_tab$species)
if (length(miss))
  warning(length(miss), " of the four cases have no WNV infection parameters; with ",
          "epi_missing = '", epi_missing, "' they are ",
          if (epi_missing == "zero") "flown for one day and weighted 0: "
          else paste0("flown for ", n_days, " days at full weight: "),
          paste(miss, collapse = ", "))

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

csv_file <- file.path(out_check, sprintf("check_kernel_cases_%s.csv", fit_id))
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

# ---- one grid for every row (the same-scale figures) ------------------------------
# The chain runs at a cell size set per species, because the kernel window spans
# three orders of magnitude between the cases and a wide-ranging species cannot be
# computed on the narrow one's grid. For the same-scale figures the finished
# surfaces are therefore re-gridded onto ONE grid - same window, same cell size -
# so that a pixel means the same thing in every row.
#
# Two directions, and neither invents anything:
#   - native FINER than the target: the probability of the native cells is SUMMED
#     into the target cell they fall in. Mass-conserving, and the loss of detail is
#     real (it is what a coarser map of the same surface looks like).
#   - native COARSER than the target: every target cell takes the DENSITY of the
#     native cell it falls in, so the row is drawn in blocks of its own cell size.
#     Nothing is interpolated: the blocks ARE the resolution the row was computed
#     at, now visible rather than hidden by a per-row cell size.
# Mass per target cell is what is returned in both cases, so the value drawn is
# "the chance this species is in this (common) cell".
regrid_centred <- function(M, cell_native, cell_target, win) {
  h_t <- ceiling(win / cell_target)
  n_t <- 2 * h_t + 1
  h_r <- (nrow(M) - 1) / 2
  h_c <- (ncol(M) - 1) / 2
  out <- matrix(0, nrow = n_t, ncol = n_t)
  if (cell_native <= cell_target) {
    ri <- round(rep(-h_r:h_r, times = ncol(M)) * cell_native / cell_target)
    ci <- round(rep(-h_c:h_c, each = nrow(M)) * cell_native / cell_target)
    keep <- abs(ri) <= h_t & abs(ci) <= h_t
    if (!any(keep)) return(out)
    idx <- (ri[keep] + h_t + 1) + (ci[keep] + h_t) * n_t
    agg <- rowsum(as.vector(M)[keep], group = idx, reorder = FALSE)
    out[as.integer(rownames(agg))] <- agg[, 1]
  } else {
    j  <- round((-h_t:h_t) * cell_target / cell_native)
    rr <- j + h_r + 1
    cc <- j + h_c + 1
    ok_r <- rr >= 1 & rr <= nrow(M)
    ok_c <- cc >= 1 & cc <= ncol(M)
    if (any(ok_r) && any(ok_c))
      out[ok_r, ok_c] <- M[rr[ok_r], cc[ok_c], drop = FALSE] *
                         (cell_target / cell_native)^2
  }
  out
}

# the quantile circles. On the per-row figures - where every row has its own
# window and its own colour scale - all three are drawn, because the gap between
# the 90 % and the 99 % circle IS the tail: a compact species has them almost on
# top of each other, a heavy-tailed one has the 99 % far outside the 90 %.
# On the same-scale figures only the 90 % is drawn: the window is the 90 %
# distance, so the other two are off the panel by construction.
circle_df <- function(rad) data.table(a = seq(0, 2 * pi, length.out = 181))[
  , .(x = rad * cos(a), y = rad * sin(a), p = NA_real_)]
circle_style <- data.table(
  q   = c("90 %", "95 %", "99 %"),
  col = c("q90_km", "q95_km", "q99_km"),
  lty = c("dashed", "dotted", "dotdash"),
  ink = c("grey20", "grey25", "grey35"))

# `shared = TRUE` draws the row on the window and the colour scale handed to it
# instead of its own, so that the four cases can be compared directly. Two things
# have to change for that to mean anything:
#   - the window is the same number of km in every row (`win_shared`);
#   - the surfaces are re-gridded onto ONE cell size (`cell_shared`), because the
#     chain runs each species at its own, and a pixel of a wide-ranging species
#     covers thousands of times the ground of a crow's. After the re-gridding the
#     colour means the same thing in every row: the chance of being in THAT cell.
#     `mats` holds the re-gridded, already weight-multiplied surfaces.
make_row <- function(runs, i, hab, stp, n_col,
                     shared = FALSE, win_shared = NA_real_, lims_shared = NULL,
                     cell_shared = NA_real_, mats = NULL) {
  r <- runs[[i]]
  sti <- stats[species == cases$species[i] & step == stp]
  nd  <- length(r)
  # Step 3 draws WEIGHT x probability, so a day the bird spends latent comes out
  # empty: it is flying and its surface exists, it simply cannot infect a mosquito
  # yet. The shape of a day is identical to step 2 - only its height changes -
  # which is the honest picture of what the weight does.
  wt  <- if (stp == 3L) sti[order(day)]$epi_weight else rep(1, nd)
  # f, the fraction of the day spent infectious - what says "latent" or not.
  # NOT the weight: that is P x I x f, so a fully infectious day of a species
  # that rarely reaches viraemia carries a small weight and is still not latent.
  fr  <- if (stp == 3L) sti[order(day)]$inf_fraction else rep(1, nd)
  # the row's own grid on the per-row figures, the common grid on the same-scale
  # ones (`mats` already carries the epidemiological weight)
  dfs <- if (shared) lapply(seq_len(nd), function(dd) to_df(mats[[dd]], cell_shared))
         else lapply(seq_len(nd), function(dd) to_df(r[[dd]]$M * wt[dd], r[[dd]]$cell_km))
  # The support of the surface is set by min_p = 1e-12 and is far wider than
  # anything one can see: drawn in full, the mallard's informative core is a dot
  # in the middle of an empty square. The window is therefore `zoom` times the
  # LAST day's 99 % distance (--zoom=0 draws the whole support instead).
  full <- max(abs(c(to_df(r[[nd]]$M, r[[nd]]$cell_km)$x,
                    to_df(r[[nd]]$M, r[[nd]]$cell_km)$y)))
  win  <- if (shared) win_shared else
          if (zoom > 0) min(full, zoom * sti[day == nd, q99_km]) else full
  allv <- unlist(lapply(dfs, function(d) d$p))
  # Some decades below the peak. A quantile of the CELL VALUES is useless here:
  # the surface is trimmed at min_p = 1e-12, so most cells sit in the far tail
  # and a 1 % quantile puts the whole visible structure into the top colour.
  # (a fixed per-cell floor, as the pipeline figures use, would mean a different
  #  thing in each row here, because the rows differ in cell size)
  lims <- if (shared) lims_shared else
          prob_lims(allv, floor_log10 = log10(max(allv)) - colour_decades)
  fill_name <- if (shared)
    prob_fill_name(what = "this species", cell_km = cell_shared,
                   note = "(one grid for every row)") else
    prob_fill_name(what = "this species", cell_km = r[[1]]$cell_km)
  circ <- if (shared) circle_style[q == "90 %"] else circle_style
  panels <- lapply(seq_len(nd), function(dd) {
    s <- sti[day == dd]
    ggplot(dfs[[dd]], aes(x = x, y = y, fill = log10(p))) +
      geom_raster() +
      scale_fill_prob(lims, name = fill_name) +
      # the quantile circles, so the rows can be compared by eye and not only by
      # reading the subtitles: everything inside the dashed one holds 90 % of the
      # probability, inside the dotted one 95 %, inside the dot-dashed one 99 %
      lapply(seq_len(nrow(circ)), function(z)
        geom_path(data = circle_df(s[[circ$col[z]]]),
                  colour = circ$ink[z], linetype = circ$lty[z], linewidth = 0.3)) +
      annotate("point", x = 0, y = 0, colour = "cyan3", size = 0.8) +
      coord_fixed(xlim = c(-win, win), ylim = c(-win, win), expand = FALSE) +
      labs(title = if (stp == 3L)
             sprintf("Day %d  ·  infectious %.0f %% of the day  ·  weight %.3f",
                     dd, 100 * fr[dd], wt[dd]) else
             sprintf("Day %d", dd),
           subtitle = if (stp == 3L && fr[dd] == 0)
             "latent - flying, cannot transmit yet" else
             if (shared)
             sprintf("50 %% %s  ·  90 %% %s", km_lab(s$q50_km), km_lab(s$q90_km)) else
             sprintf("50 %% %s  ·  90 %% %s\n95 %% %s  ·  99 %% %s",
                     km_lab(s$q50_km), km_lab(s$q90_km),
                     km_lab(s$q95_km), km_lab(s$q99_km)),
           x = if (dd == 1) "km from start" else NULL,
           y = if (dd == 1) "km from start" else NULL) +
      theme_minimal(base_size = 10) +
      theme(plot.title = element_text(face = "bold",
                                      colour = if (stp == 3L && fr[dd] == 0) "grey55" else "black"),
            plot.subtitle = element_text(size = 8, colour = "grey30"),
            axis.text = element_text(size = 6),
            panel.grid = element_blank(),
            panel.background = element_rect(fill = "grey97", colour = NA))
  })
  # last panel of the row: the habitat field alone, on that row's window and cell
  # size, so the day panels beside it can be read against the landscape that
  # shaped them. Same field in every row - only the extent and the sampling differ.
  if (hab) {
    # the common grid on the same-scale figures, so the field is drawn exactly as
    # the day panels beside it. Otherwise the row's own cell size, but never finer
    # than the panel can show: a row with 10 m cells over a 300 km window would be
    # 60 000^2 cells, none of which a 500-pixel panel could draw
    cell <- if (shared) cell_shared else max(r[[1]]$cell_km, 2 * win / 500)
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
            if (stp == 3L) sprintf("\n%d days (latent + infectious)", nd) else ""),
    rot = 90, gp = grid::gpar(fontsize = 9, fontface = "bold")))
  # when every row is on the same scale the legend is drawn ONCE for the whole
  # figure, so the guides travel up to make_fig instead of being collected here
  (lab | wrap_plots(panels, nrow = 1, guides = if (shared) "auto" else "collect")) +
    plot_layout(widths = c(0.05, 1))
}

make_fig <- function(runs, hab, stp, shared = FALSE) {
  n_col <- max(vapply(runs, length, integer(1))) + as.integer(hab)
  win_shared <- NA_real_; lims_shared <- NULL; cell_shared <- NA_real_; mats <- NULL
  if (shared) {
    # ONE window for every row: `shared_zoom` times the 90 % distance of the
    # widest row on its last day. The 90 % and not the 99 % because the four cases
    # span orders of magnitude - cutting at the 99 % of the widest one would leave
    # the compact species a single pixel.
    win_shared <- shared_zoom * max(vapply(seq_len(nrow(cases)), function(i) {
      sti <- stats[species == cases$species[i] & step == stp]
      sti[day == max(day), q90_km]
    }, numeric(1)))
    if (!is.finite(win_shared) || win_shared <= 0)
      stop("cannot set a shared window: the 90 % distance is 0 or NA for every case")
    # ONE cell size as well, `shared_cells` of them from the centre to the edge of
    # that window - never finer than the finest row was computed at, since
    # re-gridding cannot add detail that was never computed. Each row's surfaces
    # are re-gridded onto it (regrid_centred), so a pixel means the same thing
    # everywhere in the figure and the four cases can be compared pixel for pixel.
    cell_native <- vapply(seq_len(nrow(cases)), function(i) runs[[i]][[1]]$cell_km,
                          numeric(1))
    cell_shared <- max(min(cell_native), win_shared / shared_cells)
    mats <- lapply(seq_len(nrow(cases)), function(i) {
      rr  <- runs[[i]]
      sti <- stats[species == cases$species[i] & step == stp][order(day)]
      wt  <- if (stp == 3L) sti$epi_weight else rep(1, length(rr))
      lapply(seq_along(rr), function(dd)
        regrid_centred(M = rr[[dd]]$M * wt[dd], cell_native = rr[[dd]]$cell_km,
                       cell_target = cell_shared, win = win_shared))
    })
    cat(sprintf("  same-scale figure (step %d): window %.1f km, one cell of %.3f km for every row (%s)\n",
                stp, win_shared, cell_shared,
                paste(sprintf("%.3f", cell_native), collapse = " / ")))
    # ONE colour scale, read off those re-gridded surfaces. It is anchored on the
    # WEAKEST row's peak - `shared_decades` below it - and reaches up to the
    # strongest: a fixed number of decades below the strongest peak would paint the
    # widest species flat, the peaks themselves lying several decades apart.
    peaks <- vapply(mats, function(m) max(vapply(m, max, numeric(1))), numeric(1))
    peaks <- peaks[is.finite(peaks) & peaks > 0]
    if (!length(peaks)) stop("cannot set a shared colour scale: every surface is empty")
    lims_shared <- c(floor(log10(min(peaks))) - shared_decades, log10(max(peaks)))
  }
  rows <- lapply(seq_len(nrow(cases)), function(i)
    make_row(runs, i, hab, stp, n_col, shared = shared,
             win_shared = win_shared, lims_shared = lims_shared,
             cell_shared = if (shared) cell_shared else NA_real_,
             mats = if (shared) mats[[i]] else NULL))
  wrap_plots(rows, ncol = 1) +
    (if (shared) plot_layout(guides = "collect") else plot_layout()) +
    plot_annotation(
      title = paste0(switch(as.character(stp),
        "1" = sprintf("The kernel chain alone: where one bird could be on days 1-%d",
                      n_days_check),
        "2" = sprintf("Kernel x habitat suitability: where one bird could be on days 1-%d",
                      n_days_check),
        "3" = "Kernel x habitat x epidemiology: where one bird could be while it can transmit"),
        if (shared) " - all four cases on ONE scale" else ""),
      subtitle = paste0(
        "Single starting point (cyan), blank grid. ",
        if (shared) paste0(
          "EVERY ROW IS DRAWN ON THE SAME WINDOW (", km_lab(win_shared),
          " from the start, i.e. the 90 % distance of the widest case), THE SAME CELL SIZE (",
          km_lab(cell_shared), ") AND THE SAME COLOUR SCALE,\n",
          "so the four cases are comparable pixel for pixel; the price is that the compact cases occupy a few cells. The chain itself runs at a cell size set per species\n",
          "(a 1209 km kernel window cannot be computed on a 0.8 km grid), so the surfaces are re-gridded onto the common grid for drawing: a row computed more finely is\n",
          "summed into the common cells, a row computed more coarsely is drawn in blocks of its own cell size - nothing is interpolated. The per-case figures (same name\n",
          "without `_same_scale`) show each row on its own window, cell size and colour scale.\n") else "",
        if (hab) paste0(
          "The roost surface is multiplied by the habitat field (last panel) once a day, on the ",
          suit_step, " step, and renormalised - the same rule as 07.\n",
          "The habitat field is SYNTHETIC and identical for all four species: it stands in for 'the landscape is patchy at all scales and some of it is unusable', so that the effect of weighting can be seen.\n")
        else paste0(
          "NO habitat suitability: only the fitted daily-distance kernel and the measured roost fidelity.\n",
          "Each day the ROOST is convolved with the kernel mixed with the 'kept its roost' mass, then the day's excursion radiates from it (the surface drawn is the ",
          surface, ").\n"),
        if (stp == 3L) paste0(
          "Each species runs for ITS OWN latent + infectious window, and each day is drawn at WEIGHT x probability, W = P x I x f (01): a latent day is blank because the bird cannot transmit yet, not because it is not there.\n",
          "The panel titles give f, the fraction of the day inside the infectious window, and W separately - P x I (host competence) is constant over the days, so a fully infectious day can carry a weight well below 1.\n",
          "Epidemiology: estimated WNV infection parameters (01), from imputed and UNCALIBRATED viraemia curves at 6 log10 PFU/mL - the ordering of species is usable, the absolute level is not.\n") else "",
        "Kernel tail ", tail_rule_label(), "; fit ", fit_id, "."),
      caption = paste0(
        if (shared) paste0(
          "Every panel is DRAWN on one grid of ", km_lab(cell_shared),
          ". The chain was COMPUTED at a cell size per row (",
          paste(vapply(seq_len(nrow(cases)), function(i) km_lab(runs[[i]][[1]]$cell_km),
                       character(1)), collapse = ", "),
          ", in row order), set so the kernel window spans ", cells_per_radius,
          " cells, because five days\nof a 1000 km window on the 1 km pipeline grid is ~10^8 cells. A row coarser than ",
          km_lab(cell_shared), " is therefore drawn in blocks of the cell size it was computed at.\n") else
        paste0(
        "The cell size differs between rows: it is set so the kernel window spans ", cells_per_radius,
        " cells, because five days of a 1000 km window on the 1 km pipeline grid is ~10^8 cells.\n"),
        if (shared) sprintf("Every panel is clipped to %.2g x the LARGEST 90 %% distance of the last day (%s); the surfaces continue past the edge, down to min_p = %g.\n",
                            shared_zoom, km_lab(win_shared), min_p) else
        if (zoom > 0) sprintf("Each panel is clipped to %.2g x the last day's 99 %% distance; the surface continues past the edge, down to min_p = %g.\n", zoom, min_p) else "",
        if (shared) paste0(
          "Dashed circle = the 90 % distance (the 95 % and 99 % circles lie outside this window; they are drawn on the per-case figures).\n",
          "One colour scale for all rows: from the weakest row's peak minus ", shared_decades,
          " decades up to the strongest row's peak.\n") else paste0(
          "Dashed circle = the 90 % distance, dotted = 95 %, dot-dashed = 99 %; the gap between them is the weight of the tail.\n",
          "Colour covers about ", colour_decades,
          " orders of magnitude below each row's peak (rounded out to whole decades, so that the\nlegend reads in round numbers); paler than that is drawn in the palest colour, not blank.\n"),
        if (hab) paste0("The habitat field is NOT a habitat model and has no relation to any species: ",
                        hsm_octaves, " octaves of plane waves from ", hsm_lambda0_km, " km up, seed ",
                        hsm_seed, ". The real maps enter the pipeline at 05 and 07.\n") else "",
        "Distances are from the single start point and are NOT comparable with the q50/q90 of 07, which measures from a whole wetland.\n",
        "Run ", format(Sys.Date()), " · step stats ", step_hash),
      theme = theme(plot.title = element_text(face = "bold", size = 14),
                    plot.subtitle = element_text(size = 9, colour = "grey25"),
                    plot.caption = element_text(size = 8, colour = "grey40", hjust = 0)))
}

# Each step is drawn twice. Once per case - every row on its own window and its
# own colour scale, which is the only way to SEE a species whose surface is three
# orders of magnitude smaller than its neighbour's - and once with all four rows
# on one window and one colour scale, which is the only way to COMPARE them.
# Neither replaces the other, so both are written.
figs <- list(list(runs = runs_plain, hab = FALSE, stp = 1L, tag = "",         shared = FALSE),
             list(runs = runs_hsm,   hab = TRUE,  stp = 2L, tag = "_habitat", shared = FALSE),
             list(runs = runs_epi,   hab = TRUE,  stp = 3L, tag = "_epi",     shared = FALSE),
             list(runs = runs_plain, hab = FALSE, stp = 1L, tag = "_same_scale",          shared = TRUE),
             list(runs = runs_hsm,   hab = TRUE,  stp = 2L, tag = "_habitat_same_scale",  shared = TRUE),
             list(runs = runs_epi,   hab = TRUE,  stp = 3L, tag = "_epi_same_scale",      shared = TRUE))
# If NOT ONE of the four species is in the WNV table, every day of step 3 is
# weighted 0 (epi_missing = "zero") and every step-3 surface is identically
# zero: there is nothing to draw, and the colour scale - log10 of the values -
# fails on the empty range rather than on a blank panel. That is the synthetic
# kernel set of check_12, whose invented species have no epidemiology. Say so
# and leave the two step-3 figures out, instead of stopping after the first four
# have been written.
if (all(stats[step == 3L, epi_weight] %in% c(0, NA_real_))) {
  cat("\nnone of the cases has WNV infection parameters, so every step-3 surface is\n",
      "weighted 0: the two epidemiology figures are skipped (steps 1 and 2 are unaffected).\n",
      sep = "")
  figs <- Filter(function(f) f$stp != 3L, figs)
}

for (f in figs) {
  png_file <- file.path(out_check, sprintf("check_kernel_cases%s_%s.png", f$tag, fit_id))
  n_col <- max(vapply(f$runs, length, integer(1))) + as.integer(f$hab)
  ggsave(filename = png_file, plot = make_fig(f$runs, f$hab, f$stp, shared = f$shared),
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
                          infectious = sprintf("%3.0f %%", 100 * inf_fraction),
                          weight = round(epi_weight, 3),
                          q90_km = round(q90_km, 2))])
cat("\nfirst infectious day, and how far the surface has spread by then:\n")
print(stats[step == 3L & inf_fraction > 0,
            .(first_infectious_day = min(day),
              q90_km_then = round(q90_km[which.min(day)], 2),
              q90_km_last = round(q90_km[which.max(day)], 2)), by = .(case, species)])
