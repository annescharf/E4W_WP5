### E4Warning
### Spillover
### 00 - Dispersal-kernel functions shared by 05-13
### Authors: Anne K Scharf
###
### Summary:
###   The fitted daily-distance kernels of spillover/data/kernels are 1-D distributions of the
###   distance a bird moves in a day, truncated below at L km (steps under 50 m were
###   not fitted). This file turns them into what the dispersal model needs.
###
###   Parameterisation as in R (and as fitted in Stan): exponential rate = lambda,
###   gamma shape = alpha / rate = beta, weibull shape = alpha / scale = sigma,
###   half-Cauchy scale = sigma, lognormal meanlog = mu / sdlog = sigma.
###
###   read_fits                      : the delivered per-species fit CSVs -> one row per
###                                    species (kernel family, parameters, LOO)
###   kernel_d / kernel_p / kernel_q : density, CDF and quantile of the fitted kernel
###   f_trunc / F_trunc / q_trunc    : the same, truncated to distances > L
###   parse_pars                     : "mu=-0.017, sigma=1.25" -> named numeric vector
###   step_stats / kernel_radius /   : the per-species tail cut-off and roost-fidelity
###   kernel_stay                      mass measured by 04
###   kernel_matrix                  : the 2-D kernel K, i.e. the probability mass per
###                                    grid cell for a bird starting at the centre cell,
###                                    optionally mixed with a "stayed put" point mass
###   conv_fft                       : 2-D convolution of a surface with K (FFT)
###   conv_day                       : ONE day of the chain on a terra raster -
###                                    convolve, weight by suitability among the
###                                    reachable cells, renormalise, trim. Used by
###                                    07 and check_10, so both run the same step
###                                    (needs terra, which those scripts load)
###
###   THE ROOST IS MOVED WITH THE EXCURSION KERNEL, because that is the distribution
#   that was fitted - 04 measures the real roost-to-roost displacement and 07 does
#   not use it. check_6 calls this the weakest joint in the model; it is open
#   question 7.1, and the per-species `stay` threshold behind it is 7.2.
#
#   WHAT THE FITTED DISTANCE IS: the largest (or median) distance from the night
###   roost to a daytime position within one day cycle - an excursion radius, not a
###   net displacement (kernel developer, 2026-12-16). A bird that commutes 20 km to
###   feed and flies home is recorded as a 20 km step but has not moved. Chaining it
###   therefore gives a REACHABILITY ENVELOPE, not a location. The `stay` argument
###   compensates for part of this: with probability `stay` the bird keeps its roost,
###   so K becomes (1 - stay) * K + stay * delta(0). 04 measures `stay` per species
###   from the tracking data. See spillover/docs/kernels/audit.md.
###
###   kernel_matrix: direction is uniform, so the 2-D position density at distance r
###   is g(r) = f(r) / (2 pi r). The mass of a cell is the integral of g over it,
###   computed by sub-sampling the cell (finely near the centre, where g is steep,
###   coarsely far out). Cells whose centre lies beyond radius_km are set to 0, so the
###   window is a circle: a square window leaves visible square edges in the surfaces.
###   K therefore sums to slightly less than 1 (the mass within radius_km); 05 checks
###   this against the radial CDF and the callers report what is dropped.
###   dx_km / dy_km are the planar cell sizes, so K assumes a constant cell size
###   around the site (see README.md "Open points": projection).
###
###   conv_fft returns the full convolution, which is larger than the input surface by
###   (nrow(K)-1) x (ncol(K)-1): output row i corresponds to input row i - h_r with
###   h_r = (nrow(K)-1)/2, so the callers extend the raster extent by h_r rows and
###   h_c columns on every side. Verified: a point source stays exactly in its cell.
###
### HPC: No — function definitions, not run directly.
###
### Sourced after 00_settings.R by 05-13 and check_4, check_5, check_6.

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
kernel_q <- function(u, kernel, p) {
  switch(kernel,
    exponential = qexp(u, rate = p["lambda"]),
    gamma       = qgamma(u, shape = p["alpha"], rate = p["beta"]),
    weibull     = qweibull(u, shape = p["alpha"], scale = p["sigma"]),
    hcauchy     = qcauchy(u, location = 0, scale = p["sigma"]),
    lognormal   = qlnorm(u, meanlog = p["mu"], sdlog = p["sigma"]))
}
# truncated (r > L) distance density, CDF and quantile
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
parse_pars <- function(s) {
  kv <- strsplit(trimws(strsplit(s, ",")[[1]]), "=")
  setNames(as.numeric(sapply(kv, `[`, 2)), sapply(kv, `[`, 1))
}

# 2-D kernel matrix: probability mass per grid cell for a bird starting at the
# CENTRE of the centre cell (not at a uniformly random position within it). This
# overstates how much mass stays in the start cell: for the mallard kernel the
# centre cell holds 0.266 with a point start against 0.213 with a uniform start,
# i.e. day-1 self-retention is about 25 % too high. See
# spillover/docs/open_questions.md (3.x).
#
# ii is a row offset and is used as +y (north) below, while terra's row index
# increases southwards. This is harmless because K is exactly symmetric in rows
# and columns (isotropic kernel, symmetric offsets and sub-samples), so the
# convolution is the same either way - but an anisotropic kernel (wind,
# directional persistence) would have to flip the sign of ii.
kernel_matrix <- function(kernel, p, L, radius_km, dx_km, dy_km, stay = 0) {
  if (!is.finite(stay) || stay < 0 || stay >= 1)
    stop("stay must be a probability in [0, 1): ", stay)
  h_c <- ceiling(radius_km / dx_km)
  h_r <- ceiling(radius_km / dy_km)
  ii <- rep(-h_r:h_r, times = 2 * h_c + 1)      # row offsets (column-major)
  jj <- rep(-h_c:h_c, each = 2 * h_r + 1)       # col offsets
  ring <- pmax(abs(ii), abs(jj))
  mass <- numeric(length(ii))
  # sub-sampling per cell: fine near the centre (1/r singularity at r -> L)
  # The innermost cells carry 20-30 % of the mass and g(r) is steep there, so
  # they are integrated finely: at n = 100 the centre cell came out ~0.3 % high
  # and the matrix could sum to slightly MORE than 1 (measured against a
  # 200 x 200 reference). n = 200 costs nothing - the tier holds 25 cells.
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
  # roost fidelity: with probability `stay` the bird does not move its roost at
  # all, so scale the moving part and put that mass on the centre cell
  if (stay > 0) {
    mass <- mass * (1 - stay)
    mass[ii == 0 & jj == 0] <- mass[ii == 0 & jj == 0] + stay
  }
  matrix(mass, nrow = 2 * h_r + 1, ncol = 2 * h_c + 1)
}

# ---- the delivered kernel fits ---------------------------------------------------
# spillover/data/kernels/Studies/{Genus_species}/9_distance_fits/ holds two CSVs per species:
#   9_distance_fits_parameters.csv      one row per kernel family and parameter
#                                       (mean, median, sd, q5, q95, rhat, ess, n_divergent)
#   9_distance_fits_loo_comparison.csv  one row per kernel family (elpd_loo, looic,
#                                       delta_looic, rank)
# There is no project-wide summary file any more, so read_fits() collects the species
# it is given. It reduces the two tables to ONE ROW PER SPECIES: the posterior MEDIANS
# of the chosen family, collapsed into the "mu=..., sigma=..." string that parse_pars()
# and the figure captions expect, plus the LOO numbers and the worst convergence
# diagnostics of that fit. `fit` is the delivered fit id (fit_key of 00_settings.R,
# e.g. 3_active_moves_cleaned_filter_nsd_sl_max); `tag` is our own short file tag.
# A species without the requested fit is warned about and dropped, so the callers
# must check which species came back.
read_fits <- function(sp_list, fit = fit_key, dir = kernel_dir, pick = kernel_pick,
                      tag = fit_id) {
  out <- lapply(sp_list, function(sp) {
    d <- file.path(dir, "Studies", gsub(" ", "_", sp), "9_distance_fits")
    f_par <- file.path(d, "9_distance_fits_parameters.csv")
    f_loo <- file.path(d, "9_distance_fits_loo_comparison.csv")
    if (!file.exists(f_par) || !file.exists(f_loo)) {
      warning("no kernel fits for ", sp, " in ", d)
      return(NULL)
    }
    par <- data.table::fread(f_par)[fit_id == fit]
    loo <- data.table::fread(f_loo)[fit_id == fit]
    if (!nrow(par) || !nrow(loo)) {
      warning("no fit ", fit, " for ", sp)
      return(NULL)
    }
    # one row per kernel family: parameter string and diagnostics
    k <- par[, .(parameters = paste(sprintf("%s=%s", variable, median), collapse = ", "),
                 max_rhat   = max(rhat, na.rm = TRUE),
                 n_divergent = max(n_divergent, na.rm = TRUE)), by = kernel]
    k <- merge(k, loo[, .(kernel, elpd_loo, looic, delta_looic)], by = "kernel")
    # the runner-up and how far behind it is. For 9 of the 99 run species the
    # second family is within 4 LOOIC - the delivered file flags exactly those
    # with diag_diff "|elpd_diff| < 4" - and the choice moves the 99 % distance
    # by a factor of 2-4 (Turdus iliacus: 23 km hcauchy vs 5 km lognormal). The
    # pick stays "lowest LOOIC"; the margin is carried so a coin flip is visible
    # in the statistics instead of invisible in a default.
    ord <- k[order(looic)]
    runner <- if (nrow(ord) >= 2) ord[2] else NULL
    k <- if (pick == "best") k[which.min(looic)] else k[kernel == pick]
    if (nrow(k) != 1) {
      warning("no kernel '", pick, "' for ", sp, " / ", fit)
      return(NULL)
    }
    # The delivered medians are rounded to 4 decimals, which can round a scale
    # parameter to 0 (Crex_crex weibull sigma = 0). dweibull(scale = 0) is NaN
    # and would turn a whole kernel matrix into NaN without an error anywhere,
    # so a non-positive scale or shape is refused here rather than propagated.
    # `mu` is the lognormal MEANLOG and is negative for most species (the
    # mallard's is -0.071), so it is the one parameter exempt from the test.
    pv <- parse_pars(k$parameters)
    pos <- pv[setdiff(names(pv), "mu")]
    if (anyNA(pv) || (length(pos) && any(pos <= 0))) {
      warning("non-positive or unreadable parameter for ", sp, " / ", k$kernel,
              " (", k$parameters, ") - species dropped")
      return(NULL)
    }
    data.table::data.table(species = sp, fit_id = tag, fit_key = fit, k,
                           second_kernel     = if (is.null(runner)) NA_character_ else runner$kernel,
                           delta_looic_second = if (is.null(runner)) NA_real_ else runner$looic - k$looic)
  })
  out <- data.table::rbindlist(out)
  if (!nrow(out)) stop("no species had a kernel fit for ", fit, " in ", dir)
  out[]
}

# ---- per-species inputs from 04 ------------------------------------------------
# These read the settings tail_rule, kernel_quant, use_roost_fidelity and step_dir
# from 00_settings.R, which every caller sources first. Column lookups use $ and
# not data.table's [ ]: inside [ ] the name `species` resolves to the COLUMN, so
# `st[species == sp]` with a local variable called species silently matches
# everything (this has bitten 07 and 09 before).
step_stats <- function(fit_id) {
  f <- file.path(step_dir, sprintf("kernel_step_stats_%s.csv", fit_id))
  if (!file.exists(f))
    stop("run 04 first - missing ", f)
  data.table::fread(f)
}

# where to cut the fitted kernel's tail, for one species
kernel_radius <- function(sp, kernel, p, L, dx_km, st) {
  if (!tail_rule %in% c("max_observed", "quantile_obs", "quantile"))
    stop("unknown tail_rule '", tail_rule,
         "' - one of max_observed, quantile_obs, quantile (00_settings.R)")
  col <- switch(tail_rule,
                max_observed = "max_step_km",
                quantile_obs = sprintf("q%s_step_km", sub("^0\\.", "", format(tail_quant))),
                quantile     = NULL)
  r <- if (is.null(col)) {
    q_trunc(u = kernel_quant, kernel = kernel, p = p, L = L)   # quantile of the FIT
  } else {
    if (!col %in% names(st))
      stop("04 wrote no column ", col, " - rerun 04 after changing tail_quant")
    v <- st[[col]][st$species == sp]
    if (length(v) != 1 || !is.finite(v))
      stop("no ", col, " for ", sp, " in the 04 table - rerun 04")
    v
  }
  max(r, 3 * dx_km)
}

# How the tail was cut, in words, for figure captions and reports, so that a
# changed tail_rule cannot leave a figure claiming a rule it did not use.
tail_rule_label <- function() {
  switch(tail_rule,
         max_observed = "cut at the largest observed non-migratory step",
         quantile_obs = sprintf("cut at the %s %% quantile of the observed steps",
                                format(100 * tail_quant)),
         quantile     = sprintf("cut at the %s %% quantile of the fitted kernel",
                                format(100 * kernel_quant)),
         stop("unknown tail_rule '", tail_rule, "'"))
}

# the "kept its roost" probability for one species
kernel_stay <- function(sp, st) {
  if (!use_roost_fidelity) return(0)
  v <- st$stay_share[st$species == sp]
  if (length(v) != 1 || !is.finite(v))
    stop("no stay_share for ", sp, " in the 04 table - rerun 04")
  v
}

# full 2-D convolution via FFT; output row i <-> A row i - h_r (h_r = (nrow(K)-1)/2)
conv_fft <- function(A, K) {
  nr <- nrow(A) + nrow(K) - 1
  nc <- ncol(A) + ncol(K) - 1
  NR <- nextn(nr)
  NC <- nextn(nc)
  Ap <- matrix(0, NR, NC); Ap[seq_len(nrow(A)), seq_len(ncol(A))] <- A
  Kp <- matrix(0, NR, NC); Kp[seq_len(nrow(K)), seq_len(ncol(K))] <- K
  out <- Re(fft(fft(Ap) * fft(Kp), inverse = TRUE)) / (NR * NC)
  out <- out[seq_len(nr), seq_len(nc)]
  out[out < 1e-14] <- 0
  out
}

# ---- shared helpers used by 05-13 ---------------------------------------------------
# Start cells of ONE outbreak site. `site_pattern` is a regular expression on the
# site name, which at European scale silently merges sites whose names share a
# substring; `site_id` (a Ramsar id, 00_settings.R) is exact and should be used
# wherever more than one site could match.
select_site <- function(cells, id = NULL, pattern = NULL) {
  out <- if (!is.null(id)) cells[ramsarid %in% id] else cells[grepl(pattern, site)]
  if (!nrow(out))
    stop("no wet cells for site ",
         if (!is.null(id)) paste(id, collapse = ", ") else pattern,
         " - check site_id / site_pattern in 00_settings.R")
  s <- unique(out$site)
  if (length(s) > 1)
    warning("the site selection matches ", length(s), " sites (",
            paste(s, collapse = " | "), ") - set site_id to pick one by Ramsar id")
  out
}

# How the species are weighted in the community sum, in one sentence, for figure
# captions. There is one of these because there was not: 09, 10 and 11 all printed
# "each species counts equally" on figures of a run that weighted them by the
# infectiousness windows (use_epi has been TRUE by default since 2026-12-20, and
# the windows have been the estimated WNV parameters of 01 since 2026-12-22),
# while 11 printed the truth. Three figures of one run disagreeing
# about what they show is worse than any of them being hard to read, so the
# sentence now comes from one place and follows the setting.
# `wrap` is the line width in characters: a subtitle long enough to say this
# properly is long enough to run off the right edge of a panel, so the caller
# says how wide its panel is rather than silently losing the end of the sentence.
weight_sentence <- function(epi = use_epi, wrap = NULL, w = community_weights) {
  s <- if (epi)
    paste0("Each species carries its daily epidemiological contribution ",
           "P x I x f from the estimated WNV infection parameters (01): the ",
           "probability of reaching infectious viraemia, the mean viraemia above ",
           "the 6 log10 PFU/mL threshold, and the fraction of the day it is ",
           "infectious. The curves are imputed and uncalibrated. ")
  else
    paste0("Every species counts equally (no infectiousness weighting). ")
  s <- paste0(s, switch(w,
    step1 = paste0("Abundance and prevalence are NOT in the weights: ",
                   "this is the potential reach of the community, not how many infectious birds there are."),
    ap    = paste0("On top of that each species is weighted by its weekly eBird abundance index at the ",
                   "outbreak wetland and by its WNV prevalence (08). Host competence is not a separate ",
                   "term: it is the P x I above."),
    w))
  if (is.null(wrap)) s else paste(strwrap(x = s, width = wrap), collapse = "\n")
}

# The weighting in words, for figure titles and console messages. File names use
# weight_tag() instead, so the name of a file and the name on its face cannot drift.
weight_label <- function(w = community_weights)
  switch(w,
         step1 = "step 1: epidemiology only, no abundance",
         ap    = "step 2: abundance x prevalence",
         w)

# A colour per species (or per legend entry) for ANY number of them: a fixed
# palette is recycled by name only up to its length, beyond that hcl.colors.
species_palette <- function(x) {
  base <- c("#257de0", "#f47230", "#1a1a1a", "#2ca25f", "#8856a7", "#d95f0e")
  cols <- if (length(x) <= length(base)) base[seq_along(x)]
          else grDevices::hcl.colors(n = length(x), palette = "Dark 3")
  stats::setNames(cols, x)
}

# ---- the probability colour scale, in one place --------------------------------
# Every map of a probability surface in this pipeline (05, 06, 07, 09, 10, 12 and
# check_5) used to be drawn on a raw log10 scale: a legend reading -4, -6, -8,
# -10, -12 that the reader has to translate, with the colour range running down
# to the floor of the data (a 1-2 % quantile of the cell values). Two problems,
# both fixed here:
#   1. the labels. `label_one_in()` writes the same number as "1 in 100K", i.e.
#      the chance that the surface puts the bird (or the virus it carries) in
#      that one 1 km cell. Nothing about the data or the colours changes.
#   2. the range. A surface of this kind spans ten or more orders of magnitude,
#      almost all of it in a tail no one will ever act on, so a data-driven floor
#      spends most of the palette there and the informative part of the map comes
#      out as one flat mid-tone. The floor is therefore FIXED at `prob_floor_log10`
#      and everything rarer is squished onto the palest colour. Fixed, not
#      data-driven, is the point: two days, two species or two sites are only
#      comparable by colour if the colour means the same thing in both.
# Chosen 2026-12-21 (option D of spillover/docs/legend_options_demo.R).
# This is a DISPLAY setting: it is in this file and not in 00_settings.R because
# it changes no result and must not move run_hash.
prob_floor_log10 <- -7     # colours stop at 1 in 10 million per cell

# "chance the virus\nis in this 1 km cell" and its variants, so the wording of
# the legend title cannot drift between scripts either.
prob_fill_name <- function(what = "the virus", cell_km = 1, note = NULL) {
  unit <- if (isTRUE(all.equal(cell_km, 1))) "1 km cell" else sprintf("%.2f km cell", cell_km)
  paste0("chance ", what, "\nis in this ", unit, if (is.null(note)) "" else paste0("\n", note))
}

# log10 limits for the scale: the fixed floor and the data's own maximum.
# `floor_log10` is an argument because check_5 compares kernels drawn on grids of
# different cell sizes, where a fixed per-cell floor would mean a different thing
# in each row; it passes a window of decades below the peak instead.
# The guard: if the whole surface sits at or below the floor (a kernel so wide
# that no cell reaches 1 in 10 million), a fixed floor would paint it uniformly
# blank, so the scale falls back to three decades below that surface's maximum.
prob_lims <- function(v, floor_log10 = prob_floor_log10) {
  floor_log10 <- floor(floor_log10)   # whole decades, so the floor label is round
  v <- v[is.finite(v) & v > 0]
  if (!length(v)) return(c(floor_log10 - 1, floor_log10))
  top <- log10(max(v))
  if (top <= floor_log10 + 1) c(floor(top) - 3, top) else c(floor_log10, top)
}

# breaks: whole decades inside the range, plus the bottom of the range itself,
# which is the one break that needs the "or rarer" label. Whole decades and not
# pretty(): a half-decade step labels as "1 in 316B", and a break within a
# fraction of a decade of the floor labels identically to it. If the range is so
# narrow that fewer than two decades fall inside it, the two ends are the breaks.
prob_breaks <- function(lims) {
  b <- seq(from = ceiling(lims[1]), to = floor(lims[2]), by = 1)
  b <- b[b >= lims[1] + 0.3 & b <= lims[2]]
  if (length(b) > 6) b <- b[seq(length(b), 1, by = -ceiling(length(b) / 6))]
  if (length(b) < 2) b <- lims[2]
  sort(c(lims[1], b))
}

# "1 in 100K", "1 in 10M", "1 in 1B". Written from the exponent rather than with
# scales::label_number(scale_cut = ): the breaks are whole decades, and the short
# scale renders 1e9 as "1 000M". Past a thousand trillion no suffix helps, so
# those few labels fall back to a power of ten.
label_one_in <- function(x, floor_log10 = NULL) {
  e <- -x                                   # 1 in 10^e cells
  i <- pmin(floor(e / 3), 4)                # "", K, M, B, T
  mant <- 10^(e - 3 * i)
  lab <- paste0("1 in ", formatC(x = round(mant), format = "d", big.mark = " "),
                c("", "K", "M", "B", "T")[i + 1])
  huge <- e > 15
  lab[huge] <- paste0("1 in 10^", format(round(e[huge], 1), trim = TRUE))
  if (!is.null(floor_log10)) {
    at_floor <- x <= floor_log10 + 1e-9
    lab[at_floor] <- paste0(lab[at_floor], " or rarer")
  }
  lab
}

# the scale itself. `lims` comes from prob_lims(); the raster still carries
# log10(p), only the labels and the floor are this function's business.
scale_fill_prob <- function(lims, name = prob_fill_name(), option = "magma") {
  ggplot2::scale_fill_viridis_c(
    option = option, direction = -1, na.value = NA,
    limits = lims, oob = scales::squish, breaks = prob_breaks(lims),
    labels = function(x) label_one_in(x, floor_log10 = lims[1]), name = name)
}

# ---- one day of the chain: convolve, weight, normalise, trim ---------------------
# Lifted out of 07 on 2026-12-22 so that 07 and check_10 run the SAME day step:
# two implementations of the reachable-set normalisation below would be two
# models. `rs` is res(W) (the caller already has it) and `min_prob` the floor
# under which a cell is dropped; everything else is unchanged.
# Suitability enters as a CHOICE AMONG REACHABLE CELLS (decided 2026-12-20, after
# the external review). For an origin cell o the bird picks tonight's roost among
# the cells its own kernel can reach, each weighted by suitability:
#
#     R_n(d) = sum_o R_{n-1}(o) * K(d-o) w(d) / Z(o),   Z(o) = sum_d' K(d'-o) w(d')
#
# and because K is symmetric, Z is w convolved with K, read on the ORIGIN grid.
# Every origin therefore keeps exactly its own mass: the weighting decides where
# that bird goes, never how much bird there is.
#
# Do NOT go back to multiplying by w and renormalising GLOBALLY: that takes mass
# from a poor neighbourhood and hands it to well-suited cells anywhere on the map,
# every day. Measured that way (Donana r6751da), the roost surface regressed on
# log(suitability) gave slope +0.43 at day 2 and +1.93 at day 8 - by day 8 roughly
# kernel x suitability^2, which a reachability envelope must not do. (That run was
# 8+ days long under the simulated epidemiology; no current run reaches day 8, so
# the numbers are the evidence for the rule, not a measurement to repeat.)
conv_day <- function(W, K, hsm, rs, weight = TRUE, min_prob = min_p) {
  h_r <- (nrow(K) - 1) / 2
  h_c <- (ncol(K) - 1) / 2
  A <- as.matrix(W, wide = TRUE)
  A[is.na(A)] <- 0
  e <- ext(W)
  # The destination grid is the origin grid grown by the kernel half-width, which
  # is exactly what conv_fft returns (nrow(A) + nrow(K) - 1 = nrow(A) + 2*h_r).
  # Building it up front lets the suitability be read before the convolution, which
  # is what the normaliser Z needs.
  dest <- ext(e$xmin - h_c * rs[1], e$xmax + h_c * rs[1],
              e$ymin - h_r * rs[2], e$ymax + h_r * rs[2])
  dest_r <- rast(nrows = nrow(A) + 2 * h_r, ncols = ncol(A) + 2 * h_c,
                 extent = dest, crs = crs(W))
  suit <- extend(x = crop(x = hsm, y = dest_r, snap = "near"), y = dest_r, snap = "near")
  suit <- resample(x = suit, y = dest_r, method = "near") / 1000

  if (weight) {
    S <- as.matrix(suit, wide = TRUE)
    S[is.na(S)] <- 0                     # undefined suitability is not a roost option
    Zf <- conv_fft(A = S, K = K)         # w (*) K, on the grid grown a second time
    Z  <- Zf[(2 * h_r + 1):(2 * h_r + nrow(A)),
             (2 * h_c + 1):(2 * h_c + ncol(A)), drop = FALSE]   # read at the origins
    ok <- Z > 0
    # An origin with no suitable reachable cell has nowhere to roost. Its mass is
    # dropped and REPORTED rather than silently handed to the rest of the map.
    mass_unreachable <- if (sum(A) > 0) sum(A[!ok]) / sum(A) else NA_real_
    # mean suitability of what this species can actually reach, weighted by where
    # it currently is: the diagnostic that falls when the surface drifts over sea
    mean_reach_suit <- if (sum(A) > 0) sum(A * Z) / (sum(A) * sum(K)) else NA_real_
    A2 <- A
    A2[ok]  <- A[ok] / Z[ok]
    A2[!ok] <- 0
    P <- conv_fft(A = A2, K = K)
  } else {
    mass_unreachable <- NA_real_
    mean_reach_suit  <- NA_real_
    P <- conv_fft(A = A, K = K)
  }
  P_r <- rast(P, crs = crs(W), extent = dest)
  mass_in_window <- sum(P)
  # Mass landing where there is no suitability value at all (sea, off-map). With
  # weight = TRUE that is 0 by construction - such cells are never a roost option
  # and Z never counts them - so it is only informative on the unweighted step.
  mass_no_suit <- if (weight) NA_real_ else
    global(x = mask(x = P_r, mask = suit, inverse = TRUE), fun = "sum", na.rm = TRUE)[[1]]
  wgt  <- if (weight) P_r * suit else mask(x = P_r, mask = suit)
  wsum <- global(x = wgt, fun = "sum", na.rm = TRUE)[[1]]
  # No mass survives the suitability mask. This is not a numerical edge case: it
  # is a species whose HSM range polygon excludes the outbreak site, so every
  # cell it could reach has an undefined (NA) suitability. The species cannot be
  # dispersed from here and is dropped by the caller. (Seen with Alopochen
  # aegyptiaca at Donana, which eBird reports at the site while the 2025 HSM
  # range mask excludes SW Spain - see open question on species naming/ranges.)
  if (!is.finite(wsum) || wsum <= 0) return(NULL)
  Wn <- wgt / wsum
  Wn[Wn < min_prob] <- NA
  kept <- global(x = Wn, fun = "sum", na.rm = TRUE)[[1]]
  # every cell fell below min_p: nothing left to trim or to chain from
  if (!is.finite(kept) || kept <= 0) return(NULL)
  mass_below_min_p <- 1 - kept
  Wn <- trim(Wn)
  Wn <- Wn / global(x = Wn, fun = "sum", na.rm = TRUE)[[1]]
  list(W = Wn,
       mass_in_window = mass_in_window,
       mass_without_suitability = if (weight) NA_real_ else mass_no_suit / mass_in_window,
       mass_unreachable = mass_unreachable,
       mass_below_min_p = mass_below_min_p,
       mean_suit = global(x = Wn * crop(x = suit, y = Wn, snap = "near"),
                          fun = "sum", na.rm = TRUE)[[1]],
       mean_reachable_suit = mean_reach_suit)
}
