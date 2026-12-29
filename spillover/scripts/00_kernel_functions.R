### E4Warning
### Spillover
### 00 - The kernel maths: distance families, the 2-D kernel matrix, the FFT
###      convolution, and the shared probability colour scale
### Authors: Anne K Scharf
###
### Sourced, never run. It defines functions and nothing else: no settings, no
### paths, no globals. Every function takes what it needs as a named argument,
### so this file can be sourced before 00_settings.R exists and cannot be bent
### by a later settings change.
###
### Carried over from the first build (archive/scripts/00_kernel_functions.R)
### with three changes, each marked at the line:
###   1. `stay = 1` is allowed - see WHAT CHANGED below;
###   2. the settings globals the old file reached for (tail_rule, tail_quant,
###      kernel_quant, min_p, prob_floor_log10, fit_key, kernel_dir, ...) are
###      arguments now;
###   3. select_site() and the weighting-comparison helpers are gone with the
###      wetland start and the second weighting.
###
### WHAT CHANGED 2026-12-28 (question 7.13, decided by Anne Scharf):
###   kernel_matrix() now renormalises the moving part to 1 BEFORE mixing in the
###   roost point mass, so the realised roost fidelity equals the fitted
###   `stay` instead of sitting above it. Every surface in results/ that was
###   written before this date was made with the old mixing and is NOT
###   comparable with a surface written after it. See the note at the mixing.
###
### WHAT CHANGED, and why it matters (decided 2026-12-23):
###   A bird that always returns to the same roost has stay_share = 1, and then
###   K_roost is a point mass: its roost never moves, so every day's reach map
###   is the same single excursion around the start cell. That is a perfectly
###   well defined chain and the cleanest check of the convolution there is.
###   The old code could not run it. kernel_matrix() refused stay >= 1, and the
###   chain recovered the excursion kernel as
###       K_move = (K_roost - stay * delta_0) / (1 - stay)
###   which divides by zero at stay = 1. Both are fixed here: the guard now
###   refuses only stay > 1, and the excursion kernel is built DIRECTLY with
###   stay = 0 (kernel_pair()) instead of being subtracted back out. Building it
###   twice costs one more matrix; for the widest species that is the more
###   expensive option, which is why the old code subtracted - but it is the
###   only one that is correct at stay = 1, and correctness wins.

suppressPackageStartupMessages({
  library(data.table)
  library(terra)
})

#-------------------------------------------------------------------------------
# the five distance families, as the fits deliver them

kernel_d <- function(x, kernel, p) {
  switch(kernel,
    exponential = dexp(x, rate = p["lambda"]),
    gamma       = dgamma(x, shape = p["alpha"], rate = p["beta"]),
    weibull     = dweibull(x, shape = p["alpha"], scale = p["sigma"]),
    hcauchy     = dcauchy(x, location = 0, scale = p["sigma"]),
    lognormal   = dlnorm(x, meanlog = p["mu"], sdlog = p["sigma"]),
    stop("unknown kernel family: ", kernel))
}
kernel_p <- function(x, kernel, p) {
  switch(kernel,
    exponential = pexp(x, rate = p["lambda"]),
    gamma       = pgamma(x, shape = p["alpha"], rate = p["beta"]),
    weibull     = pweibull(x, shape = p["alpha"], scale = p["sigma"]),
    hcauchy     = pcauchy(x, location = 0, scale = p["sigma"]),
    lognormal   = plnorm(x, meanlog = p["mu"], sdlog = p["sigma"]),
    stop("unknown kernel family: ", kernel))
}
kernel_q <- function(u, kernel, p) {
  switch(kernel,
    exponential = qexp(u, rate = p["lambda"]),
    gamma       = qgamma(u, shape = p["alpha"], rate = p["beta"]),
    weibull     = qweibull(u, shape = p["alpha"], scale = p["sigma"]),
    hcauchy     = qcauchy(u, location = 0, scale = p["sigma"]),
    lognormal   = qlnorm(u, meanlog = p["mu"], sdlog = p["sigma"]),
    stop("unknown kernel family: ", kernel))
}

# the fits are truncated below at L: steps under ~50 m were not fitted
f_trunc <- function(r, kernel, p, L) {
  ifelse(r > L, kernel_d(x = r, kernel = kernel, p = p) /
           (1 - kernel_p(x = L, kernel = kernel, p = p)), 0)
}
F_trunc <- function(r, kernel, p, L) {
  FL <- kernel_p(x = L, kernel = kernel, p = p)
  pmax(0, (kernel_p(x = r, kernel = kernel, p = p) - FL) / (1 - FL))
}
q_trunc <- function(u, kernel, p, L) {
  FL <- kernel_p(x = L, kernel = kernel, p = p)
  kernel_q(u = FL + u * (1 - FL), kernel = kernel, p = p)
}

# "mu=-0.017, sigma=1.25" -> c(mu = -0.017, sigma = 1.25)
parse_pars <- function(s) {
  kv <- strsplit(strsplit(s, ",\\s*")[[1]], "=")
  setNames(as.numeric(vapply(kv, `[`, "", 2)), trimws(vapply(kv, `[`, "", 1)))
}

#-------------------------------------------------------------------------------
# the 2-D kernel: probability mass per grid cell
#
# The fitted distribution is over DISTANCE. Spreading it uniformly over
# direction gives the 2-D density g(r) = f(r) / (2 pi r), which is integrated
# over each cell. Cells are integrated by sub-sampling, finely near the centre
# because g has a 1/r singularity as r -> L: at n = 100 the centre cell came out
# ~0.3 % high and the matrix could sum to slightly MORE than 1 (measured against
# a 200 x 200 reference). n = 200 costs nothing - that tier holds 25 cells.
#
# KNOWN BIAS, carried over: the bird sits at the CENTRE of the centre cell, not
# at a uniform point within it, which overstates how much probability stays in
# the start cell on day 1 (mallard 0.27 against 0.21). Harmless when the start
# is spread over hundreds of wet cells; load-bearing when the start is ONE
# pixel, which it now is. Open question 3.8.

kernel_matrix <- function(kernel, p, L, radius_km, dx_km, dy_km, stay = 0) {
  # CHANGED 2026-12-23: was `stay >= 1`. A point mass at the origin is the
  # honest kernel of a bird that never relocates its roost, not an error.
  if (!is.finite(stay) || stay < 0 || stay > 1)
    stop("stay must be a probability in [0, 1]: ", stay)
  # stay == 1 IS the point mass at the origin, exactly. Returning it as a 1 x 1
  # matrix rather than a full window of zeros is not only cheaper: convolving
  # with it leaves the surface and its extent untouched, which is what "the
  # roost never moves" means. A full window would grow the grid by the kernel
  # half-width and then trim it all back as below-min_p zeros.
  if (stay == 1) return(matrix(1, nrow = 1, ncol = 1))
  h_c <- ceiling(radius_km / dx_km)
  h_r <- ceiling(radius_km / dy_km)
  ii <- rep(-h_r:h_r, times = 2 * h_c + 1)      # row offsets (column-major)
  jj <- rep(-h_c:h_c, each = 2 * h_r + 1)       # col offsets
  ring <- pmax(abs(ii), abs(jj))
  mass <- numeric(length(ii))
  {
    tiers <- list(list(sel = ring <= 2, n = 200),
                  list(sel = ring > 2 & ring <= 15, n = 20),
                  list(sel = ring > 15, n = 4))
    for (tr in tiers) {
      idx <- which(tr$sel)
      if (!length(idx)) next
      u <- ((seq_len(tr$n)) - 0.5) / tr$n - 0.5
      sub <- expand.grid(a = u, b = u)
      chunks <- split(idx, ceiling(seq_along(idx) / max(1, floor(2e7 / nrow(sub)))))
      for (ch in chunks) {
        x <- outer(jj[ch] * dx_km, sub$a * dx_km, "+")
        y <- outer(ii[ch] * dy_km, sub$b * dy_km, "+")
        r <- sqrt(x^2 + y^2)
        g <- f_trunc(r = r, kernel = kernel, p = p, L = L) / (2 * pi * pmax(r, L))
        mass[ch] <- rowMeans(g) * dx_km * dy_km
      }
    }
    # circular window: drop cells whose centre lies beyond radius_km (a square
    # window leaves visible square edges in the surfaces)
    mass[sqrt((ii * dy_km)^2 + (jj * dx_km)^2) > radius_km] <- 0
  }
  # roost fidelity: with probability `stay` the bird does not move its roost at
  # all, so scale the moving part and put that mass on the centre cell
  if (stay > 0) {
    # CHANGED 2026-12-28, answering question 7.13 (Anne Scharf chose the
    # first of the four offered fixes): the moving part is renormalised to 1
    # BEFORE the point mass is mixed in, so the REALISED roost fidelity equals
    # the fitted `stay` exactly.
    #
    # What it was until today: `mass` is the fitted mass INSIDE the tail cut,
    # not 1. It was scaled by (1 - stay) and the point mass added at full
    # weight, so the per-day renormalisation handed the truncated tail to the
    # roost and the realised fidelity came out at
    #     stay / (stay + (1 - stay) * sum(mass))
    # which is ABOVE the fitted value, and most so for the heavy-tailed
    # species: the cut tail is 1.70 % for Larus michahellis, 0.86 % for
    # Ciconia nigra, 0.02 % for Turdus merula, and on a synthetic half-Cauchy
    # with 13 % of mass cut a fitted 0.400 came out as 0.529.
    #
    # The truncated tail is now redistributed among the birds that MOVED,
    # instead of being handed to the roost. The three other options (mix
    # before the cut; keep the old behaviour and argue it; do not truncate at
    # all) are recorded in the decision log of 2026-12-28.
    m_sum <- sum(mass)
    if (!is.finite(m_sum) || m_sum <= 0)
      stop("the truncated kernel holds no mass, so roost fidelity cannot be ",
           "mixed in: check radius_km and the fitted parameters")
    mass <- mass / m_sum * (1 - stay)
    mass[ii == 0 & jj == 0] <- mass[ii == 0 & jj == 0] + stay
  }
  matrix(mass, nrow = 2 * h_r + 1, ncol = 2 * h_c + 1)
}

# The two kernels of a day, built as a pair.
#   K_roost  the fitted excursion mixed with a point mass at the origin: where
#            the bird SLEEPS tomorrow. This is the one that carries state.
#   K_move   the plain excursion: where it could GET TO during the day. A
#            read-out - nothing is ever convolved from the surface it makes.
# CHANGED 2026-12-23: K_move is built directly with stay = 0 instead of being
# recovered as (K_roost - stay*delta_0)/(1 - stay), which is undefined at
# stay = 1. See the header.
# NOTE the two are NOT the same size when stay == 1: K_roost is then the 1 x 1
# point mass and K_move the full excursion window. Nothing requires them to
# match - they are convolved separately, on different surfaces.
kernel_pair <- function(kernel, p, L, radius_km, dx_km, dy_km, stay) {
  list(roost = kernel_matrix(kernel = kernel, p = p, L = L, radius_km = radius_km,
                             dx_km = dx_km, dy_km = dy_km, stay = stay),
       move  = kernel_matrix(kernel = kernel, p = p, L = L, radius_km = radius_km,
                             dx_km = dx_km, dy_km = dy_km, stay = 0))
}

# where to cut the fitted tail. "quantile_obs" (the default since the full
# kernel set arrived) cuts at an empirical quantile of the OBSERVED steps, so a
# single absurd draw from a half-Cauchy cannot set the window; "max_observed"
# cuts at the largest observed step; "quantile" cuts at a quantile of the FIT,
# which for a half-Cauchy is thousands of km. Never smaller than 3 cells.
# Truncated mass is renormalised INWARD - open question 2.2.
kernel_radius <- function(kernel, p, L, dx_km,
                          rule = c("quantile_obs", "max_observed", "quantile"),
                          obs_quantile_km = NA_real_, obs_max_km = NA_real_,
                          fit_quantile = 0.99) {
  rule <- match.arg(rule)
  r <- switch(rule,
    quantile_obs = obs_quantile_km,
    max_observed = obs_max_km,
    quantile     = q_trunc(u = fit_quantile, kernel = kernel, p = p, L = L))
  if (length(r) != 1 || !is.finite(r))
    stop("kernel_radius: no finite radius under rule '", rule, "'")
  max(r, 3 * dx_km)
}

#-------------------------------------------------------------------------------
# the convolution
#
# Zero-padded 2-D FFT product. Output row i corresponds to input row i - h_r,
# i.e. the result is the full convolution and is (nrow(A)+nrow(K)-1) tall: the
# grid GROWS by the kernel half-width on each side, every day. Verified on a
# point source: a single cell of mass 1 convolved with K reproduces K exactly.

conv_fft <- function(A, K) {
  nr <- nrow(A) + nrow(K) - 1
  nc <- ncol(A) + ncol(K) - 1
  NR <- nextn(nr)
  NC <- nextn(nc)
  Ap <- matrix(0, NR, NC); Ap[seq_len(nrow(A)), seq_len(ncol(A))] <- A
  Kp <- matrix(0, NR, NC); Kp[seq_len(nrow(K)), seq_len(ncol(K))] <- K
  out <- Re(fft(fft(Ap) * fft(Kp), inverse = TRUE)) / (NR * NC)
  # drop = FALSE matters: a 1 x 1 surface convolved with the 1 x 1 point-mass
  # kernel of a stay = 1 species would otherwise come back as a bare scalar and
  # the caller would build a raster with NULL dimensions. The old code could
  # not reach this case because it refused stay = 1.
  out <- out[seq_len(nr), seq_len(nc), drop = FALSE]
  out[out < 1e-14] <- 0     # FFT round-off, not probability
  out
}

# One day WITHOUT habitat: grow the grid by the kernel half-width, convolve,
# normalise to 1, drop cells below min_prob, trim, normalise again.
# This is the kernel alone. The habitat-weighted day is conv_day(), below.
conv_day_kernel <- function(W, K, min_prob = 1e-12) {
  rs   <- terra::res(W)
  h_r  <- (nrow(K) - 1) / 2
  h_c  <- (ncol(K) - 1) / 2
  e    <- terra::ext(W)
  dest <- terra::ext(e$xmin - h_c * rs[1], e$xmax + h_c * rs[1],
                     e$ymin - h_r * rs[2], e$ymax + h_r * rs[2])
  A <- terra::as.matrix(W, wide = TRUE); A[is.na(A)] <- 0
  P <- conv_fft(A = A, K = K)
  out <- terra::rast(nrows = nrow(P), ncols = ncol(P), extent = dest,
                     crs = terra::crs(W), vals = as.vector(t(P)))
  tot <- terra::global(out, "sum", na.rm = TRUE)[[1]]
  if (!is.finite(tot) || tot <= 0) return(NULL)
  mass_in_window <- tot
  out <- out / tot
  below <- terra::global(terra::ifel(out < min_prob, out, 0), "sum", na.rm = TRUE)[[1]]
  out[out < min_prob] <- NA
  out <- terra::trim(out)
  out <- out / terra::global(out, "sum", na.rm = TRUE)[[1]]
  # the kernel-alone chain touches no suitability map, so it has no off-map and
  # no no-suitability leak: its only loss is the numerical floor. The fields are
  # returned all the same, as NA, so the caller's mass accounting (open question
  # 7.11, added 2026-12-28) has the same shape for both chains.
  list(W = out, mass_in_window = mass_in_window, mass_below_min_p = below,
       mass_off_map = NA_real_, mass_no_suit = NA_real_,
       mass_redistributed_day = NA_real_,
       mass_kept_day = 1 - below)
}

# One day WITH the habitat. Carried over from the first build
# (archive/scripts/00_kernel_functions.R) on 2026-12-25, when the first script
# needed it again; the settings globals it reached for are arguments here, and
# the comment below is the one the rebuild plan asks to be kept verbatim.
#
# THE NORMALISATION IS THE WHOLE POINT (decided 2026-12-21). Suitability is a
# CHOICE AMONG THE CELLS THE BIRD CAN REACH, not a filter applied to the world:
#
#     P(x) = sum_y  W(y) * K(x - y) * s(x) / Z(y),   Z(y) = sum_x K(x - y) s(x)
#
# so each origin y spreads exactly its own mass over the suitable cells WITHIN
# ITS OWN REACH. Dividing by Z BEFORE the convolution (A2 = A / Z) is what makes
# that true. Renormalising the finished surface globally instead -
# (W (*) K) * s / sum - is NOT the same operation: it lets a far-away suitable
# cell drain mass from origins that could never have reached it, and the error
# is worst exactly when the start sits on few cells, which is the case the model
# now runs. Do not "simplify" this into a global divide.
#
#   hsm      the suitability map, 0-1000 as the HSM pipeline writes it
#   weight   TRUE: suitability chooses among reachable cells (the model).
#            FALSE: no weighting, but the surface is still MASKED by the map, so
#            the species' range and the coastline still shape it.
# Returns NULL when nothing survives - the caller drops that species.
conv_day <- function(W, K, hsm, min_prob = 1e-12, weight = TRUE) {
  rs  <- terra::res(W)
  h_r <- (nrow(K) - 1) / 2
  h_c <- (ncol(K) - 1) / 2
  A <- terra::as.matrix(W, wide = TRUE); A[is.na(A)] <- 0
  e <- terra::ext(W)
  # the destination grid is the origin grid grown by the kernel half-width, which
  # is exactly what conv_fft returns. Building it up front lets the suitability
  # be read BEFORE the convolution, which is what the normaliser Z needs.
  dest <- terra::ext(e$xmin - h_c * rs[1], e$xmax + h_c * rs[1],
                     e$ymin - h_r * rs[2], e$ymax + h_r * rs[2])
  dest_r <- terra::rast(nrows = nrow(A) + 2 * h_r, ncols = ncol(A) + 2 * h_c,
                        extent = dest, crs = terra::crs(W))
  suit <- terra::extend(x = terra::crop(x = hsm, y = dest_r, snap = "near"),
                        y = dest_r, snap = "near")
  suit <- terra::resample(x = suit, y = dest_r, method = "near") / 1000

  if (weight) {
    S <- terra::as.matrix(suit, wide = TRUE)
    S[is.na(S)] <- 0                     # undefined suitability is not a roost option
    Zf <- conv_fft(A = S, K = K)         # w (*) K, on the grid grown a second time
    Z  <- Zf[(2 * h_r + 1):(2 * h_r + nrow(A)),
             (2 * h_c + 1):(2 * h_c + ncol(A)), drop = FALSE]   # read at the origins
    ok <- Z > 0
    # An origin with no suitable reachable cell has nowhere to roost. Its mass is
    # dropped and REPORTED rather than silently handed to the rest of the map.
    mass_unreachable <- if (sum(A) > 0) sum(A[!ok]) / sum(A) else NA_real_
    mean_reach_suit  <- if (sum(A) > 0) sum(A * Z) / (sum(A) * sum(K)) else NA_real_
    A2 <- A
    A2[ok]  <- A[ok] / Z[ok]
    A2[!ok] <- 0
    P <- conv_fft(A = A2, K = K)
  } else {
    mass_unreachable <- NA_real_
    mean_reach_suit  <- NA_real_
    P <- conv_fft(A = A, K = K)
  }
  P_r <- terra::rast(P, crs = terra::crs(W), extent = dest)
  mass_in_window <- sum(P)

  # WHERE THE MASS THAT DOES NOT SURVIVE THE SUITABILITY STEP GOES
  # (added 2026-12-28, questions 7.11 and 7.14).
  # `suit` is NA for two quite different reasons and until today both were
  # absorbed silently by the wgt/wsum renormalisation below, which hands that
  # probability back to the cells that remain - inland:
  #   mass_off_map   the cell is beyond the EXTENT of the modelled area. The
  #                  suitability maps stop at lon -10 / 31.5 and lat 35 / 71.
  #                  Doñana sits at 36.90 N, ~210 km from the southern edge,
  #                  and what lies beyond that edge is MOROCCO, not sea. Anne
  #                  Scharf decided on 2026-12-28 that Europe is the scope and
  #                  Africa is out of it - so these birds are still pushed back
  #                  inland, but the size of it is now reported instead of
  #                  being invisible.
  #   mass_no_suit   the cell is inside the modelled area but the map has no
  #                  value there: sea, or outside this species' range mask.
  #                  Redistributing inland is the right thing here.
  tot_P <- sum(P)
  he    <- terra::ext(hsm)
  xs    <- terra::xFromCol(object = dest_r, col = seq_len(ncol(dest_r)))
  ys    <- terra::yFromRow(object = dest_r, row = seq_len(nrow(dest_r)))
  inside <- outer(X = ys >= he$ymin & ys <= he$ymax,
                  Y = xs >= he$xmin & xs <= he$xmax, FUN = "&")
  s_na  <- is.na(terra::as.matrix(suit, wide = TRUE))
  mass_off_map <- if (tot_P > 0) sum(P[!inside]) / tot_P else NA_real_
  mass_no_suit <- if (tot_P > 0) sum(P[inside & s_na]) / tot_P else NA_real_
  wgt  <- if (weight) P_r * suit else terra::mask(x = P_r, mask = suit)
  wsum <- terra::global(x = wgt, fun = "sum", na.rm = TRUE)[[1]]
  # No mass survives: a species whose range mask excludes everything it could
  # reach. Not a numerical edge case - the caller drops the species.
  if (!is.finite(wsum) || wsum <= 0) return(NULL)
  Wn <- wgt / wsum
  Wn[Wn < min_prob] <- NA
  kept <- terra::global(x = Wn, fun = "sum", na.rm = TRUE)[[1]]
  if (!is.finite(kept) || kept <= 0) return(NULL)
  Wn <- terra::trim(Wn)
  Wn <- Wn / terra::global(x = Wn, fun = "sum", na.rm = TRUE)[[1]]
  # The DAY's survival, as one number (2026-12-28, question 7.11).
  #
  # CORRECTED 2026-12-28, SAME DAY, after an external review: until this fix
  # the line below also multiplied by (1 - mass_off_map - mass_no_suit), which
  # made it report REDISTRIBUTED mass as lost. It is not lost. `wgt` is divided
  # by `wsum` a few lines up, so the surface handed to the next day sums to 1:
  # probability landing where the map has no value is given back to the
  # reachable suitable cells, which is the behaviour the block above describes
  # and the one Anne Scharf chose for the African edge. Measured on a test grid
  # with an NA block in reach: mass_no_suit 0.1166, old mass_kept_day 0.8834,
  # and sum(W) of the returned surface exactly 1.
  #
  # So there are only TWO genuine leaks, and both leave the distribution:
  # origins with nowhere suitable to go (their mass is dropped, not handed on)
  # and mass under the numerical floor. The suitability multiplication itself
  # is a re-weighting, never a leak. How much was MOVED is a real and useful
  # quantity, so it is still reported - as mass_redistributed_day, under a name
  # that cannot be read as loss.
  mass_kept_day <- (1 - (if (is.finite(mass_unreachable)) mass_unreachable else 0)) *
                   kept
  mass_redistributed_day <- (if (is.finite(mass_off_map)) mass_off_map else 0) +
                            (if (is.finite(mass_no_suit)) mass_no_suit else 0)
  list(W = Wn, mass_in_window = mass_in_window,
       mass_below_min_p = 1 - kept,
       mass_off_map = mass_off_map,
       mass_no_suit = mass_no_suit,
       mass_redistributed_day = mass_redistributed_day,
       mass_kept_day = mass_kept_day,
       mass_unreachable = mass_unreachable,
       mean_suit = terra::global(x = Wn * terra::crop(x = suit, y = Wn, snap = "near"),
                                 fun = "sum", na.rm = TRUE)[[1]],
       mean_reachable_suit = mean_reach_suit)
}

#-------------------------------------------------------------------------------
# the one probability colour scale
#
# A fixed floor at 1 in 10 million per cell, so two days, two species or two
# places are comparable by colour. A data-driven floor spent the palette on a
# tail nobody acts on (decided 2026-12-21). It lives here and NOT in the
# settings, so that changing how a map looks can never change a run hash.

prob_floor_log10 <- -7

# THE WORDING IS Anne Scharf's (2026-12-28): "probability of the virus arriving
# in this 1 km cell", not the "chance an infectious bird is in ..." this said
# before. The quantity has not changed - it is still p_d * P * f for one species
# and 1 - prod_s (1 - q_s) for a community - only what the bar calls it, and it
# is now the sentence the project aim itself uses.
#
# NAMED AND CAPITALISED since 2026-12-29 (Anne Scharf): "Probability of WNV
# arriving in this 1 km cell". The virus is called by its name rather than "the
# virus", because a figure can be looked at outside the document it belongs to,
# and the label begins with a capital like every other title in these figures.
# `1 km` keeps its space, as it has everywhere else in the project and in the
# deliverable text.
#
# `what` is still here because not every surface is the virus: the variants that
# carry NO viraemic weight (06 rows 1-2, 07 rows 1-2) say "the bird being" or
# "a bird of this community being", since nothing in them is about infection at
# all. Calling those the virus would be the one wrong thing this label could do.
#
# A NOTE ON "ARRIVING". The surfaces are per day, not cumulative (3.15, decided
# twice), so "arriving" means arriving ON that day - the panel titles carry the
# day. If it should say so on the bar itself, that is one word here.
prob_fill_name <- function(what = "WNV arriving", cell_km = 1, note = NULL) {
  paste0("Probability of ", what, "\nin this ", cell_km, " km cell",
         if (is.null(note)) "" else paste0("\n", note))
}

# THE FIXED LIMITS (Anne Scharf, 2026-12-27). The floor above made two maps
# share a BOTTOM; the top was still each figure's own maximum, so a panel of
# Donana and a panel of Haringvliet, or row 1 and row 3 of one figure, painted
# different numbers the same colour. Every day surface is now drawn on a fixed
# pair of limits, and anything outside is squished into the end colour by
# scale_fill_prob()'s oob = scales::squish. Figures made before this date were
# stretched to their own range and must NOT be compared with ones made after it.
#
# TWO PAIRS, not one (Anne Scharf, 2026-12-27): one surface per species and one
# summed over a community are not the same kind of picture, and a range wide
# enough for both leaves each of them flat. Fitted to what the written rasters
# actually hold:
#
#   06, one species    panel maxima  10^-5.28 .. 10^-0.48
#                      95 % of a panel's mass lies above 10^-8.39 .. 10^-4.41
#   07, the community  panel maxima  10^-1.34 .. 10^-0.68
#                      95 % of a panel's mass lies above 10^-5.93 .. 10^-3.89
#
# so the top is 1 for both - the whole probability in one cell, the ceiling no
# surface can pass - and the floor is set where 95 % of the mass of even the
# faintest panel of that script is still inside the palette. A community surface
# is spread over millions of cells and so never reaches as far down as a single
# species' day-5 viraemic surface does; giving it the deeper floor was what made
# 07's first two rows a flat sheet of pale yellow.
prob_lims_species   <- c(-8, 0)      # 06: 1 in 100M or rarer ... 1 in 1
prob_lims_community <- c(-6, 0)      # 07: 1 in 1M or rarer ... 1 in 1

# the older, data-driven version: still used by the side checks, where a single
# surface is being looked at on its own rather than against another
prob_lims <- function(v, floor_log10 = prob_floor_log10) {
  floor_log10 <- floor(floor_log10)   # whole decades, so the floor label is round
  v <- v[is.finite(v) & v > 0]
  if (!length(v)) return(c(floor_log10 - 1, floor_log10))
  top <- log10(max(v))
  if (top <= floor_log10 + 1) c(floor(top) - 3, top) else c(floor_log10, top)
}

# whole decades inside the range, plus the bottom of the range itself, which is
# the one break that needs the "or rarer" label
prob_breaks <- function(lims) {
  b <- seq(from = ceiling(lims[1]), to = floor(lims[2]), by = 1)
  b <- b[b >= lims[1] + 0.3 & b <= lims[2]]
  if (length(b) > 6) b <- b[seq(length(b), 1, by = -ceiling(length(b) / 6))]
  if (length(b) < 2) b <- lims[2]
  sort(c(lims[1], b))
}

# "1 in 100K", "1 in 10M". Written from the exponent rather than with
# scales::label_number(scale_cut =): the breaks are whole decades, and the short
# scale renders 1e9 as "1 000M".
label_one_in <- function(x, floor_log10 = NULL) {
  e    <- -x                                # 1 in 10^e cells
  i    <- pmin(floor(e / 3), 4)             # "", K, M, B, T
  mant <- 10^(e - 3 * i)
  lab  <- paste0("1 in ", formatC(x = round(mant), format = "d", big.mark = " "),
                 c("", "K", "M", "B", "T")[i + 1])
  huge <- e > 15
  lab[huge] <- paste0("1 in 10^", format(round(e[huge], 1), trim = TRUE))
  if (!is.null(floor_log10)) {
    at_floor <- x <= floor_log10 + 1e-9
    lab[at_floor] <- paste0(lab[at_floor], " or rarer")
  }
  lab
}

# `na_value` IS THE COLOUR OF EVERYTHING THAT IS NOT A PROBABILITY: sea, cells
# outside every species' range, and the cells that are exactly 0 - urban_panel()
# turns those into NA before drawing, so a day on which nobody is infectious is
# one flat panel of this colour.
#
# `grey95` EVERYWHERE SINCE 2026-12-29 (Anne Scharf). It was ggplot2's unstated
# default `grey50` until that day; the deliverable figures were given the
# lighter one first, and then it was made the default of the whole project -
# "make the change to NA values to grey90 for all plots, also the one from the
# other scripts", and then "NA should be grey95 everywhere" - so a pipeline
# panel and a deliverable panel paint an empty cell the same. Every script that
# draws a probability surface takes it from here (06, 07's plotter, 08 and 09
# through urban_panel(), 10 and the deliverable scripts); the one that cannot,
# because it draws with base graphics and not ggplot2, is side_check_bounds.R,
# which sets terra's `colNA` to the same colour by hand. FIGURES MADE BEFORE
# THIS DATE HAVE THE DARKER GREY and are redrawn rather than compared with.
#
# WHAT IT COSTS: the floor of the palette is a pale yellow, and grey95 is nearer
# to it than grey50 was, so "no surface at all" and "rarer than 1 in a million"
# are now a subtler distinction than they were. It was made anyway because the
# mid grey is nearly as dark as the deep end of the magma palette on paper, and
# a day on which nobody is infectious read as a day on which everybody is.
scale_fill_prob <- function(lims, name = prob_fill_name(), option = "magma",
                            na_value = "grey95") {
  ggplot2::scale_fill_viridis_c(
    option = option, direction = -1, limits = lims, oob = scales::squish,
    na.value = na_value,
    breaks = prob_breaks(lims),
    labels = function(b) label_one_in(x = b, floor_log10 = lims[1]),
    name = name)
}

#-------------------------------------------------------------------------------
# reading the delivered fits
#
# One row per species: the family with the lowest LOOIC, its posterior-median
# parameters as a string, and how far behind the runner-up is. For 9 of the 99
# species run in the first build the second family was within 4 LOOIC and the
# choice moved the 99 % distance by a factor of 2-4, so the margin is carried
# rather than hidden in a default.

read_fits <- function(species, kernel_dir, fit_key, pick = "best") {
  out <- lapply(species, function(sp) {
    d     <- file.path(kernel_dir, "Studies", gsub(" ", "_", sp), "9_distance_fits")
    f_par <- file.path(d, "9_distance_fits_parameters.csv")
    f_loo <- file.path(d, "9_distance_fits_loo_comparison.csv")
    if (!file.exists(f_par) || !file.exists(f_loo)) {
      warning("no kernel fits for ", sp, " in ", d); return(NULL)
    }
    par <- data.table::fread(f_par)[fit_id == fit_key]
    loo <- data.table::fread(f_loo)[fit_id == fit_key]
    if (!nrow(par) || !nrow(loo)) { warning("no fit ", fit_key, " for ", sp); return(NULL) }
    k <- par[, .(parameters  = paste(sprintf("%s=%s", variable, median), collapse = ", "),
                 max_rhat    = max(rhat, na.rm = TRUE),
                 n_divergent = max(n_divergent, na.rm = TRUE)), by = kernel]
    k <- merge(k, loo[, .(kernel, elpd_loo, looic, delta_looic)], by = "kernel")
    ord    <- k[order(looic)]
    runner <- if (nrow(ord) >= 2) ord[2] else NULL
    k <- if (pick == "best") k[which.min(looic)] else k[kernel == pick]
    if (nrow(k) != 1) { warning("no kernel '", pick, "' for ", sp); return(NULL) }
    # A delivered median rounded to 4 decimals can round a scale parameter to 0.
    # dweibull(scale = 0) is NaN and would turn a kernel matrix into NaN without
    # an error anywhere, so a non-positive scale is refused here. `mu` is the
    # lognormal MEANLOG and is negative for most species, so it is exempt.
    # THE CONVERGENCE DIAGNOSTICS ARE CARRIED AND WERE NEVER LOOKED AT
    # (2026-12-27). They are not a gate - that is the fitter's call, not this
    # chain's - but a species whose chosen fit did not converge must not be used
    # silently. Over the 191 delivered fits of the default key, one species has
    # max_rhat 1.59 and 13 have at least one divergent transition.
    if (is.finite(k$max_rhat) && k$max_rhat > 1.05)
      warning(sp, " / ", k$kernel, ": the chosen fit has max_rhat ",
              signif(k$max_rhat, 4), " (> 1.05) - it did not converge")
    if (is.finite(k$n_divergent) && k$n_divergent > 0)
      warning(sp, " / ", k$kernel, ": the chosen fit has ", k$n_divergent,
              " divergent transition(s)")
    pv  <- parse_pars(k$parameters)
    pos <- pv[setdiff(names(pv), "mu")]
    if (anyNA(pv) || (length(pos) && any(pos <= 0))) {
      warning("non-positive or unreadable parameter for ", sp, " / ", k$kernel,
              " (", k$parameters, ") - species dropped")
      return(NULL)
    }
    data.table::data.table(species = sp, fit_key = fit_key, k,
                           second_kernel      = if (is.null(runner)) NA_character_ else runner$kernel,
                           delta_looic_second = if (is.null(runner)) NA_real_ else runner$looic - k$looic)
  })
  out <- data.table::rbindlist(out)
  if (!nrow(out)) stop("no species had a kernel fit for ", fit_key, " in ", kernel_dir)
  out[]
}

#-------------------------------------------------------------------------------
# MEASURING A SURFACE
#
# Shared by 06 (one species) and 07 (the community), so that "90 % of the
# probability is within X km" means the same arithmetic in both. Two different
# questions, deliberately: dist_q* is how FAR (cells ordered by distance from
# the start), area_q* is how CONCENTRATED (cells ordered by probability, which
# is the smallest area holding that share and ignores where it is).
#
# `centre_xy` is the start pixel, and distances are great-circle, so these are
# true kilometres at any latitude - unlike the cell counts behind them.

stat_names_for <- function(qs)
  c(sprintf("dist_q%g_km", qs * 100), sprintf("area_q%g_km2", qs * 100),
    "max_dist_km", "n_cells", "area_total_km2")

spread_stats <- function(W, centre_xy, qs) {
  v <- terra::values(W, mat = FALSE)
  k <- which(is.finite(v) & v > 0)
  if (!length(k)) return(NULL)
  p  <- v[k] / sum(v[k])
  d  <- terra::distance(x = terra::xyFromCell(W, k), y = matrix(centre_xy, ncol = 2),
                        lonlat = TRUE, pairwise = FALSE)[, 1] / 1000
  o  <- order(d)                       # by distance: how far
  dq <- d[o][pmin(findInterval(qs, cumsum(p[o])) + 1L, length(o))]
  o2 <- order(p, decreasing = TRUE)    # by probability: how concentrated
  nc <- pmin(findInterval(qs, cumsum(p[o2])) + 1L, length(o2))
  ca <- terra::values(terra::cellSize(W, unit = "km"), mat = FALSE)[k]
  aq <- vapply(nc, function(n) sum(ca[o2][seq_len(n)]), numeric(1))
  # AREA, NOT CELLS, when two sites are compared (2026-12-28, open question
  # 6.4). The grid is lat/lon, so a cell is 0.93 km north-south everywhere but
  # 0.74 km east-west at Donana (36.9 N) and 0.57 km at Haringvliet (51.8 N) -
  # areas of 0.687 and 0.532 km2, a 23 % difference. `n_cells` is therefore NOT
  # comparable between the three sites and `area_total_km2` is; both are
  # returned so nobody has to recompute the one that is right.
  out <- as.list(c(dq, aq, max(d), length(k), sum(ca)))
  names(out) <- stat_names_for(qs)
  out
}

# A surface with no positive cell still gets a ROW, with empty measurements: on
# the days before a species is infectious W(s,d) is 0, so the viraemic variants'
# surfaces are all zeros. Dropping the row would silently shorten the table and
# make the columns of the remaining rows disagree.
na_stats <- function(qs)
  stats::setNames(as.list(rep(NA_real_, length(stat_names_for(qs)))), stat_names_for(qs))

# The cell size in km at a given latitude, for a lat-lon grid of resolution `rs`
# (degrees). East-west cells shrink towards the poles; north-south cells do not.
# One kernel matrix is built per species at the START pixel's latitude, so a
# surface reaching far north is drawn with cells that are a little wider than
# the real ones there - question 6.4, and the runs record it.
R_earth_km <- 6371.0088
cell_km <- function(rs, lat) {
  # unname first: a `lat` that still carries the name "y" (as it does straight
  # out of xyFromCell) would make the result's names "x.y" and "y", and every
  # ckm[["x"]] downstream would fail with "subscript out of bounds"
  rs <- unname(rs); lat <- unname(lat)
  c(x = rs[1] * pi / 180 * R_earth_km * cos(lat * pi / 180),
    y = rs[2] * pi / 180 * R_earth_km)
}

#-------------------------------------------------------------------------------
# CONTAINMENT REGIONS, and the windows drawn from them

hdr_polys <- function(r, qs) {
  if (ncell(r) > 2.5e5) r <- aggregate(x = r, fact = ceiling(sqrt(ncell(r) / 2.5e5)),
                                       fun = "sum", na.rm = TRUE)
  v  <- values(x = r, mat = FALSE)
  ok <- is.finite(v) & v > 0
  if (!any(ok)) return(vector("list", length(qs)))
  sv <- sort(v[ok], decreasing = TRUE)
  cs <- cumsum(sv) / sum(sv)
  lapply(qs, function(q) {
    i <- which(cs >= q)[1]
    if (is.na(i)) return(NULL)
    m <- r >= sv[i]; m[m < 1] <- NA
    pp <- tryCatch(as.polygons(x = m, dissolve = TRUE), error = function(e) NULL)
    if (is.null(pp) || !nrow(pp)) NULL else pp
  })
}

# Grow `w` until it has the shape of `like`, keeping its centre. The rows of a
# figure are given equal height, so a zoom window of a different shape would
# come out larger than the rows above it and look like a different kind of map.
fit_aspect <- function(w, like) {
  if (is.null(w)) return(NULL)
  r <- (ymax(like) - ymin(like)) / (xmax(like) - xmin(like))
  dx <- xmax(w) - xmin(w); dy <- ymax(w) - ymin(w)
  if (dy / dx < r) dy <- dx * r else dx <- dy / r
  cx <- (xmax(w) + xmin(w)) / 2; cy <- (ymax(w) + ymin(w)) / 2
  ext(cx - dx / 2, cx + dx / 2, cy - dy / 2, cy + dy / 2)
}

# The box around the smallest set of cells holding `q` of a surface - the window
# of the zoom row. The full window of the figure is set by the kernel-only
# variant, which throws a thin skin of probability out to the tail cut; at that
# zoom the structure of the habitat variant near the source is a few pixels
# wide. This answers "where is the virus, ignoring the rarest 1 %".
hdr_window <- function(rl, q) {
  rl <- Filter(Negate(is.null), rl)
  if (!length(rl)) return(NULL)
  w <- NULL
  for (r in rl) {
    pp <- hdr_polys(r, q)[[1]]
    if (is.null(pp)) next
    w <- if (is.null(w)) ext(pp) else union(w, ext(pp))
  }
  w
}
