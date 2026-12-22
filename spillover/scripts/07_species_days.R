### E4Warning
### Spillover
### 07 - Reachability envelope per species, day by day, by convolution
### Authors: Anne K Scharf
###
### Summary:
###   WHAT THIS PRODUCES: the fitted kernels are EXCURSION distances from the night
###   roost, not net displacements (kernel developer, 2026-12-16: "they shouldn't be
###   used as it is"). Chaining them gives how far a bird could have REACHED by day
###   n, not where it is - a worst-case envelope. Do not label the output a
###   location probability. See spillover/docs/kernels/audit.md.
###
###   Repeats the step of 05 for several days, per species:
###     W0 = start surface (the wet cells of the site, weighted by start_weight)
###     roost_n = normalise( (roost_(n-1) * K_roost) x suitability )   n = 1..nd
###     reach_n = normalise(  roost_n      * K_move                 )
###   nd is the species' OWN number of days (epi_days(): the ceiling of L+D, so 4
###   or 5 with the delivered parameters), or n_days when use_epi is FALSE.
###   K_roost is the kernel mixed with the measured "kept its roost" mass, K_move
###   the plain excursion kernel. The chain runs on the roost; the reported
###   surface is the reach. Chaining the excursion kernel directly would make the
###   roost random-walk at foraging speed.
###   Suitability enters ONCE per day, on the step named by `suit_step`
###   (default "roost": habitat picks the roost, the day's excursion is free).
###   Weighting both steps multiplied the surface by the same static map n+1 times
###   over n days and compounded - see 00_settings.R.
###   K is the 2-D kernel matrix of 00_kernel_functions.R (see 05 and README.md
###   "Decisions"). The grid grows each day and is trimmed to the cells above min_p.
###
###   Assumptions of the chain (all listed in spillover/docs/open_questions.md):
###     - each day is an independent step, direction uniform
###     - the same kernel and the same month of habitat suitability every day
###     - mass beyond the kernel window is dropped each day; where the window is
###       cut is the setting `tail_rule` (00_settings.R), because the fitted
###       half-Cauchy draws distances impossible in a day. The figure caption
###       states the rule actually used (tail_rule_label()).
###     - cells without suitability (sea, outside the HSM domain, e.g. North Africa)
###       are dropped on BOTH steps, so renormalising redistributes that mass over
###       the cells where the HSM is defined (reported per day)
###     - the kernel is mixed with a "kept its roost" point mass measured per
###       species by 04 (use_roost_fidelity); without it the chain spreads about
###       twice as fast as the observed roost-to-roost displacement
###
###   Spread per day: the distance from the nearest start cell within which
###   50 / 90 / 99 % of the probability lies, and the area of the smallest set of
###   cells holding 50 / 90 / 99 % of it.
###
###   Settings (species, site, kernel choice, the epidemiology and n_days,
###   suitability maps): 00_settings.R
###
###   Input : spillover/results/layers/{region}/ramsar_wet*_{source}{year}[_cells.csv] (03)
###           spillover/data/hsm_maps/{hsm_set}/{Genus_species}_{MM}.tif
###             (0-1000; written by script 11 of the HSM pipeline, copied in here)
###           spillover/data/kernels/Studies/{Genus_species}/9_distance_fits/*.csv
###           spillover/results/kernels/step_stats/{step_hash}/kernel_step_stats_{fit}.csv (04)
###           spillover/results/kernels/step_stats/{step_hash}/roost_displacement_{fit}.csv (04)
###   Output (run folder, spillover/results/kernels/{region}/{run_hash}/days/):
###           conv_{species}_{fit}_hsm{set}_{MM}_day{n}.tif
###             (the reach: where the bird could have been on day n - the headline product)
###           roost_{species}_..._day{n}.tif
###             (the roost chain, comparable with the observed roost displacement)
###           conv_days_stats_{fit}_hsm{set}_{MM}.csv
###           conv_days_{fit}_hsm{set}_{MM}.png
###
### NOTE (2026-12-15): lon/lat grid, one kernel matrix for the latitude of the site;
###   see README.md "Open points" (projection).
###
### HPC: No for one site (Doñana, 99 species, 4-5 days: about an hour; a few
###   species take a minute). Ask first for many sites at the full species count.
###
### Run from the project folder (e4w), after 01 (the epidemiology table, which
### read_epi() needs while use_epi is TRUE), 03 and 04:
###   Rscript spillover/scripts/07_species_days.R 2020
###   Rscript spillover/scripts/07_species_days.R 2020 --species="Anas platyrhynchos"
###
###   To redraw the figure from an earlier run without recomputing the surfaces
###   (they are on disk, and at the full species count they cost about an hour):
###   Rscript spillover/scripts/07_species_days.R 2020 redraw

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
  library(terra)
  library(tidyterra)
})

# the year is the first plain argument (the LAND-COVER year, not the outbreak
# date - that is `date` in the site's entry); --site= and --date= are skipped
args <- grep(pattern = "^--", x = commandArgs(trailingOnly = TRUE),
             value = TRUE, invert = TRUE)
yr <- if (length(args) >= 1) as.integer(args[1]) else 2020L

# species, site_pattern, start_weight, sl_var, nsd_filter, kernel_pick, L_km,
# tail_rule, use_roost_fidelity, stay_km, step_dir, n_days, min_p, kernel_dir, hsm_dir, hsm_set, hsm_month, days_dir,
# R_earth_km, out_dir, eu_file: 00_settings.R
source(file.path("spillover", "scripts", "00_settings.R"))
source(file.path("spillover", "scripts", "00_kernel_functions.R"))

dir.create(days_dir, recursive = TRUE, showWarnings = FALSE)

# --species=A,B restricts the run to the named species. For testing and quick
# checks only - the full community is the default. A restricted run writes its
# own (smaller) n_species/species_hash into run_settings.csv and marks itself
# with species_subset, so a test run cannot be mistaken for a full one.
sp_arg <- grep(pattern = "^--species=", x = commandArgs(trailingOnly = TRUE), value = TRUE)
if (length(sp_arg)) {
  want <- trimws(strsplit(x = sub(pattern = "^--species=", replacement = "", x = sp_arg[1]),
                          split = ",")[[1]])
  bad  <- setdiff(want, species)
  if (length(bad))
    stop("--species= names species with no kernel fit or no suitability map: ",
         paste(bad, collapse = ", "))
  species <- want
  cat("--species= restricts this run to ", length(species), " species\n", sep = "")
}

write_run_settings(dir = run_dir, settings = run_settings, hash = run_hash,
                   extra = list(n_species = length(species),
                                species_hash = hash_of(sort(species)),
                                species_subset = length(sp_arg) > 0))

# ---- kernels and start surface ---------------------------------------------------------
st <- step_stats(fit_id = fit_id)                       # 04: tail cut-off and roost fidelity
# Only species with a kernel fitted from real tracking data are modelled. There
# are no surrogate kernels from related species, body mass or guild means, so a
# species without tracking data simply drops out of the community. This is a
# stated limitation of the deliverable (open question 2.6), not an oversight.
kern_tab <- read_fits(sp_list = species)[, .(species, kernel, parameters,
                                             second_kernel, delta_looic_second)]
# 04 must also have step statistics for the species (tail cut-off, roost fidelity)
no_steps <- setdiff(kern_tab$species, st$species)
if (length(no_steps)) {
  warning("no 04 step statistics for: ", paste(no_steps, collapse = ", "),
          " - dropped from the community")
  kern_tab <- kern_tab[!species %in% no_steps]
}
if (!nrow(kern_tab)) stop("none of the requested species has a kernel")
species <- kern_tab$species            # the modelled set, for everything below
cat("species with a kernel: ", paste(species, collapse = ", "), "\n", sep = "")

# ---- how long each species is propagated, and when it is infectious ---------------
# With use_epi each species runs until its own infectious window closes, instead
# of a flat n_days for everybody: a bird whose window shuts after 4 days must not
# be flown for 5, and one still infectious on day 5 must not be cut off at 4.
# (Under the estimated parameters of 01 that is 4 days for 84 of the 99 July
# Doñana species and 5 for the other 15; the simulated placeholder it replaced
# spread them over 3 to 10 days.) The bird flies throughout - the LATENT period
# is handled by the WEIGHT (0 while it cannot transmit), not by delaying its
# movement, because a latent bird is travelling and becomes infectious wherever
# it has got to by then.
if (use_epi) {
  epi     <- read_epi()
  days_sp <- epi_days(sp = species, epi = epi)
  wt_sp   <- epi_weights(sp = species, days = days_sp, epi = epi)
  miss    <- setdiff(species, epi$species)
  if (length(miss))
    warning(length(miss), " species have no WNV infection parameters; with epi_missing = '",
            epi_missing, "' they are ",
            if (epi_missing == "zero") "flown for one day and contribute nothing: "
            else paste0("flown for ", n_days, " days at full weight: "),
            paste(miss, collapse = ", "))
  # the species whose window the cap actually CUT, not those that merely need
  # exactly n_days_max days: epi_days() has already applied pmin(), so testing
  # days_sp >= n_days_max would cry truncation whenever the two coincide
  cut     <- intersect(species,
                       epi$species[ceiling(epi$infectious_to_day) > n_days_max])
  if (length(cut))
    warning("infectious window truncated at n_days_max = ", n_days_max, " days for: ",
            paste(cut, collapse = ", "))
  cat(sprintf("epidemiology: %d-%d days per species (median %d), %d species\n",
              min(days_sp), max(days_sp), as.integer(stats::median(days_sp)), length(days_sp)))
} else {
  days_sp <- stats::setNames(rep(n_days, length(species)), species)
  wt_sp   <- data.table(species = rep(species, each = n_days),
                        day = rep(seq_len(n_days), times = length(species)),
                        inf_fraction = 1, p_exceed = 1, intensity = 1, weight = 1)
}

wet_r <- rast(file.path(out_dir, sprintf("ramsar_wet%s_%s.tif",
                                         wet_min_share_pct, wet_tag(yr))))
cells <- fread(file.path(out_dir, sprintf("ramsar_wet%s_%s_cells.csv",
                                          wet_min_share_pct, wet_tag(yr))))
cells <- select_site(cells = cells, id = site_id, pattern = site_pattern)
site_name <- cells$site[1]
cells[, w := if (start_weight == "wet_area") wet_km2 else 1]
cells[, w := w / sum(w)]
W0 <- rast(wet_r)
W0[cells$cell] <- cells$w
W0 <- trim(W0)
rs <- res(W0)
lat0 <- mean(cells$lat)
dy_km <- rs[2] * pi / 180 * R_earth_km
dx_km <- rs[1] * pi / 180 * R_earth_km * cos(lat0 * pi / 180)
start_pts <- vect(as.matrix(cells[, .(lon, lat)]), crs = "EPSG:4326")

# ---- one day: convolve, weight, normalise, trim ------------------------------------------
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
one_day <- function(W, K, hsm, weight = TRUE) {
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
  Wn[Wn < min_p] <- NA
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

# Distance (km) to the nearest start cell. The start cells never move, so this
# surface depends only on the GRID. On a lon/lat raster terra::distance costs
# 1.2 s at 1000 cells square, 13 s at 2000 and 44 s at 3000, super-linearly, so
# rebuilding it per species, per day, for both the reach and the roost is hours at
# the full species count. Cached on the grid's geometry: the day grid grows, so a
# new one is computed when it does and reused for the second call of the same day.
.dist_cache <- new.env(parent = emptyenv())
dist_to_start <- function(W) {
  key <- paste(c(as.vector(ext(W)), res(W), dim(W)[1:2]), collapse = "_")
  hit <- .dist_cache[[key]]
  if (!is.null(hit)) return(hit)
  s_r <- rast(W)
  s_cells <- cellFromXY(object = s_r, xy = crds(start_pts))
  if (all(is.na(s_cells))) stop("no start cell on the day's grid - cannot measure distance")
  s_r[s_cells[!is.na(s_cells)]] <- 1
  out <- values(distance(s_r), mat = FALSE) / 1000
  # one grid per species-day is kept at most; the cache is cleared per species so
  # it cannot grow across a 99-species run
  .dist_cache[[key]] <- out
  out
}

spread_stats <- function(W) {
  v <- values(W, mat = FALSE)
  ok <- which(!is.na(v) & v > 0)
  d <- dist_to_start(W)[ok]
  o <- order(d)
  cm <- cumsum(v[ok][o])
  dq <- sapply(c(0.5, 0.9, 0.99), function(q) d[o][which(cm >= q)[1]])
  # area of the highest-probability cells holding q of the mass
  ca <- cellSize(W, unit = "km")[ok][[1]]
  o2 <- order(v[ok], decreasing = TRUE)
  cm2 <- cumsum(v[ok][o2])
  aq <- sapply(c(0.5, 0.9, 0.99), function(q) sum(ca[o2][seq_len(which(cm2 >= q)[1])]))
  data.table(dist_q50_km = dq[1], dist_q90_km = dq[2], dist_q99_km = dq[3],
             area50_km2 = aq[1], area90_km2 = aq[2], area99_km2 = aq[3],
             n_cells = length(ok))
}

# ---- run --------------------------------------------------------------------------------------
# The day surfaces cost about an hour at the full species count, and they are all
# on disk. If the statistics table from an earlier run is there and `redraw` was
# passed, skip the computation and go straight to the figure - a failed plot must
# not cost the whole run again.
stats_file <- file.path(days_dir, sprintf("conv_days_stats_%s_hsm%s_%02d.csv",
                                          fit_id, hsm_set, hsm_month))
redraw <- "redraw" %in% args && file.exists(stats_file)
if (redraw) {
  stats <- fread(stats_file)
  species <- unique(stats$species)   # only the species that actually produced days
  cat("redraw only: reading", stats_file, "-", length(species), "species\n")
} else {
# Which species can be dispersed from HERE at all. A species whose HSM range mask
# excludes the outbreak site has no defined suitability on any start cell, so the
# very first weighted day returns NULL and it is dropped. That happens for 25 of
# the 99 species at Donana (all four Branta, all three Gavia, Tetrao urogallus,
# Haliaeetus albicilla ...) - mostly correct ecology. Checked up front and WRITTEN
# DOWN, so a run that models 74 species cannot report itself as 99, and no kernel
# matrix is built for a species that cannot fly from here.
has_suit <- vapply(kern_tab$species, function(sp) {
  f <- file.path(hsm_dir, hsm_set, sprintf("%s_%02d.tif", gsub(" ", "_", sp), hsm_month))
  if (!file.exists(f)) return(FALSE)
  any(is.finite(terra::extract(x = rast(f), y = start_pts)[, 2]))
}, logical(1))
if (any(!has_suit)) {
  dropped <- kern_tab$species[!has_suit]
  warning(length(dropped), " species have no defined habitat suitability on any start cell ",
          "and cannot be dispersed from this site: ", paste(dropped, collapse = ", "))
  fwrite(data.table(run_hash = run_hash, species = dropped,
                    reason = "no defined suitability on any start cell"),
         file.path(run_dir, sprintf("species_dropped_%s_hsm%s_%02d.csv",
                                    fit_id, hsm_set, hsm_month)))
  cat(sprintf("dropped %d of %d species (no suitability at the site); list in %s\n",
              length(dropped), nrow(kern_tab), run_dir))
  kern_tab <- kern_tab[has_suit]
  species  <- kern_tab$species
  if (!nrow(kern_tab)) stop("no species can be dispersed from this site")
}

res_list <- lapply(seq_len(nrow(kern_tab)), function(i) {
  sp <- kern_tab$species[i]
  sp_tag <- gsub(" ", "_", sp)
  k <- kern_tab$kernel[i]
  p <- parse_pars(kern_tab$parameters[i])
  hsm <- rast(file.path(hsm_dir, hsm_set, sprintf("%s_%02d.tif", sp_tag, hsm_month)))
  radius_km <- kernel_radius(sp = sp, kernel = k, p = p, L = L_km, dx_km = dx_km, st = st)
  stay <- kernel_stay(sp = sp, st = st)
  # Two levels, because the fitted distance is an excursion from a roost and not a
  # displacement. K_roost moves the ROOST, and mostly does not (the measured
  # `stay` share); K_move is the bird's daily excursion out from wherever its
  # roost is. The chain runs on the roost; the reported surface is the reach.
  # Chaining the excursion kernel directly would make the roost itself random-walk
  # at foraging speed, and the envelope then outruns the observed roost
  # displacement by a factor of 2 per day.
  K_roost <- kernel_matrix(kernel = k, p = p, L = L_km, radius_km = radius_km,
                           dx_km = dx_km, dy_km = dy_km, stay = stay)
  # K_move is the same kernel WITHOUT the point mass, and kernel_matrix mixes that
  # in linearly: K_roost = (1 - stay) * K_move + stay * delta_0. Recovering it
  # algebraically is exact (checked against a rebuilt kernel: max difference
  # 2.2e-16) and saves a second full kernel build per species - 13.5 s at a 900 km
  # window, roughly 10-15 minutes across the community, per site, per run.
  K_move <- K_roost
  if (stay > 0) {
    ctr_r <- (nrow(K_move) + 1) / 2
    ctr_c <- (ncol(K_move) + 1) / 2
    K_move[ctr_r, ctr_c] <- K_move[ctr_r, ctr_c] - stay
    K_move <- pmax(K_move, 0) / (1 - stay)
  }
  nd <- days_sp[[sp]]            # this species' own infectious window with use_epi
  R <- W0
  st_d <- vector("list", nd)
  for (dd in seq_len(nd)) {
    t0 <- Sys.time()
    o <- one_day(W = R, K = K_roost, hsm = hsm,     # where the bird roosts on day dd
                 weight = suit_step %in% c("roost", "both"))
    # NULL = no mass survived the suitability mask (the species' HSM range does
    # not cover what it can reach from here). Drop the species instead of
    # stopping the run: one such species must not cost the other 99.
    if (is.null(o)) {
      warning("no suitable cells for ", sp, " on day ", dd,
              " (HSM range does not cover the site) - species dropped")
      return(NULL)
    }
    R <- o$W
    names(R) <- sprintf("roost_day%d", dd)
    e <- one_day(W = R, K = K_move, hsm = hsm,      # where it could have been that day
                 weight = suit_step %in% c("reach", "both"))
    if (is.null(e)) {
      warning("no suitable cells for ", sp, " on day ", dd,
              " (reach step) - species dropped")
      return(NULL)
    }
    W <- e$W
    names(W) <- sprintf("day%d", dd)
    writeRaster(W, file.path(days_dir, sprintf("conv_%s_%s_hsm%s_%02d_day%d.tif",
                                                   sp_tag, fit_id, hsm_set, hsm_month, dd)),
                overwrite = TRUE)
    writeRaster(R, file.path(days_dir, sprintf("roost_%s_%s_hsm%s_%02d_day%d.tif",
                                                   sp_tag, fit_id, hsm_set, hsm_month, dd)),
                overwrite = TRUE)
    rst <- spread_stats(R)
    st_d[[dd]] <- data.table(species = sp, kernel = k, day = dd, n_days_species = nd,
                             epi_weight   = wt_sp[species == sp & day == dd, weight][1],
                             inf_fraction = wt_sp[species == sp & day == dd, inf_fraction][1],
                           spread_stats(W),
                           roost_q50_km = rst$dist_q50_km,
                           roost_q90_km = rst$dist_q90_km,
                           roost_q99_km = rst$dist_q99_km,
                           tail_cut_km = radius_km, stay_share = stay,
                           suit_step = suit_step,
                           # these describe the REACH surface, the one written above;
                           # the roost step's own loss is kept alongside it.
                           # `share_without_suitability` is NA on a weighted step:
                           # under the reachable-set normalisation no mass is ever
                           # placed on an undefined cell, so there is none to lose.
                           # `*_unreachable` is the quantity that replaces it.
                           mass_in_kernel_window = e$mass_in_window,
                           share_without_suitability = e$mass_without_suitability,
                           share_unreachable = e$mass_unreachable,
                           share_below_min_p = e$mass_below_min_p,
                           mean_suit_of_surface = e$mean_suit,
                           mean_reachable_suit = e$mean_reachable_suit,
                           roost_share_without_suitability = o$mass_without_suitability,
                           roost_share_unreachable = o$mass_unreachable,
                           roost_mean_suit_of_surface = o$mean_suit,
                           roost_mean_reachable_suit = o$mean_reachable_suit,
                           grid = paste(dim(W)[1:2], collapse = "x"),
                           seconds = round(as.numeric(difftime(Sys.time(), t0, units = "secs")), 1))
    cat(sprintf("%s day %d: q50 %.1f km, q90 %.1f km, q99 %.1f km, grid %s (%.0f s)\n",
                sp, dd, st_d[[dd]]$dist_q50_km, st_d[[dd]]$dist_q90_km, st_d[[dd]]$dist_q99_km,
                st_d[[dd]]$grid, st_d[[dd]]$seconds))
    # the day surfaces are on disk; keeping them all in memory for the figure cost
    # about 39 GB at the full species count, so the figure re-reads what it maps
    rm(W, o, e); gc(verbose = FALSE)
  }
  # the next species has its own grids, so nothing here is reusable
  rm(list = ls(envir = .dist_cache), envir = .dist_cache)
  rbindlist(st_d)
})
stats <- rbindlist(res_list)
stats[, `:=`(start_site = site_name, hsm = sprintf("%s_%02d", hsm_set, hsm_month),
             tail_rule = tail_rule, run_hash = run_hash)]
# per-species kernel identity: which family, how close the runner-up was, and how
# much fitted mass the tail cut-off throws away (it is renormalised inward, so it
# has to travel with the results - see spillover/docs/archive/decisions_due_full_kernel_set.md)
# `kernel` is left out on purpose: the per-day statistics already carry it, and
# merging a second column of the same name would give kernel.x / kernel.y
kinfo <- kern_tab[, .(species, second_kernel, delta_looic_second)]
kinfo[, mass_truncated := vapply(seq_len(nrow(kern_tab)), function(i) {
  pp   <- parse_pars(kern_tab$parameters[i])
  sp_i <- kern_tab$species[i]
  kf   <- kern_tab$kernel[i]
  rk   <- kernel_radius(sp = sp_i, kernel = kf, p = pp, L = L_km,
                        dx_km = dx_km, st = st)
  (1 - kernel_stay(sp = sp_i, st = st)) *
    (1 - F_trunc(r = rk, kernel = kf, p = pp, L = L_km))
}, numeric(1))]
stats <- merge(stats, kinfo, by = "species", all.x = TRUE, sort = FALSE)

# ---- hold the chain against the tracking data -----------------------------------
# The modelled envelope is compared with the OBSERVED roost-to-roost displacement
# of the same species (04). They are not the same quantity - the model starts
# from a whole wetland and the observation from one bird's own roost, and the
# "non-migratory" steps still contain some migration - so this is an
# order-of-magnitude check, not a fit. It is the only check we have (the kernel
# developer could not supply one; question 18).
obs <- fread(file.path(step_dir, sprintf("roost_displacement_%s.csv", fit_id)))
stats <- merge(stats, obs[, .(species, day = lag_days, obs_q50_km, obs_q90_km, obs_q99_km)],
               by = c("species", "day"), all.x = TRUE, sort = FALSE)
# like for like: the modelled ROOST chain against the observed roost displacement.
# The reach surface is wider than both by construction - it is where the bird could
# have been during the day, not where it sleeps.
stats[, ratio_q90 := roost_q90_km / obs_q90_km]
cat("\nroost chain vs observed roost displacement, and the reach it gives (q90, km):\n")
print(stats[, .(species, day, roost_q90 = round(roost_q90_km, 2),
                observed_q90 = round(obs_q90_km, 2), ratio = round(ratio_q90, 2),
                reach_q90 = round(dist_q90_km, 2))])

fwrite(stats, stats_file)
print(stats[, .(species, day, dist_q50_km, dist_q90_km, dist_q99_km,
                area50_km2, area90_km2, area99_km2, grid, seconds)])
}   # end of the compute branch (see `redraw` above)

# ---- figure ---------------------------------------------------------------------------------------
land  <- vect(eu_file)

# The last day ANY species reached. Everything below has to use this and not
# n_days: with use_epi species run for different numbers of days, so a title, an
# axis or a label fixed at n_days describes a run that did not happen.
day_max <- max(stats$day)

# At the full species count a row of maps per species is neither readable nor
# cheap, so the figure maps the `map_species_max` species that spread farthest by
# the last day and names the rest only in the distance curve.
last_day <- stats[stats[, .I[which.max(day)], by = species]$V1]
rank_sp  <- last_day[order(-dist_q90_km)]$species
map_sp   <- head(rank_sp, map_species_max)
if (length(species) > map_species_max)
  cat(sprintf("figure: mapping the %d species with the widest spread on their last day, of %d\n",
              map_species_max, length(species)))
sp_cols <- species_palette(map_sp)

day_r <- function(sp, dd) rast(file.path(days_dir, sprintf("conv_%s_%s_hsm%s_%02d_day%d.tif",
                                                           gsub(" ", "_", sp), fit_id,
                                                           hsm_set, hsm_month, dd)))

map_rows <- lapply(map_sp, function(sp) {
  i <- match(sp, kern_tab$species)
  nd <- days_sp[[sp]]
  dl <- lapply(seq_len(nd), function(dd) day_r(sp, dd))
  win <- ext(dl[[nd]])
  allv <- unlist(lapply(dl, function(r) { v <- values(r, mat = FALSE); v[!is.na(v) & v > 0] }))
  lims <- prob_lims(allv)   # fixed floor, see 00_kernel_functions.R
  sti <- stats[species == sp]
  panels <- lapply(seq_len(nd), function(dd) {
    s <- sti[day == dd]
    ggplot() +
      geom_spatvector(data = crop(land, win), fill = "grey95", colour = "grey70", linewidth = 0.2) +
      geom_spatraster(data = log10(dl[[dd]]), maxcell = 4e5) +
      scale_fill_prob(lims, name = prob_fill_name(what = "this species")) +
      geom_spatvector(data = start_pts, colour = "cyan3", size = 0.1) +
      coord_sf(xlim = c(xmin(win), xmax(win)), ylim = c(ymin(win), ymax(win)), expand = FALSE) +
      labs(title = sprintf("Day %d  ·  %s%s", dd, format(day_date(dd), "%d %b"),
                           if (use_epi) sprintf("  ·  infectious %.0f %% of the day, epi weight %.3f",
                                                100 * s$inf_fraction, s$epi_weight) else ""),
           subtitle = sprintf("50 %% within %.0f km, 90 %% within %.0f km", s$dist_q50_km, s$dist_q90_km),
           x = NULL, y = NULL) +
      theme_minimal(base_size = 10) +
      theme(plot.title = element_text(face = "bold"),
            plot.subtitle = element_text(size = 8, colour = "grey30"),
            axis.text = element_text(size = 6))
  })
  lab <- wrap_elements(grid::textGrob(sprintf("%s\n%s kernel", sp, kern_tab$kernel[i]), rot = 90,
                                      gp = grid::gpar(fontsize = 11, fontface = "bold.italic")))
  (lab | wrap_plots(panels, nrow = 1, guides = "collect")) + plot_layout(widths = c(0.04, 1))
})

dl_long <- melt(stats, id.vars = c("species", "day"),
                measure.vars = c("dist_q50_km", "dist_q90_km", "dist_q99_km"),
                variable.name = "q", value.name = "km")
dl_long[, km_plot := pmax(km, 0.5)]   # 0 km = inside a start cell; drawn at 0.5 km
dl_long[, q := factor(q, levels = c("dist_q50_km", "dist_q90_km", "dist_q99_km"),
                      labels = c("50 %", "90 %", "99 %"))]
dl_long[, mapped := species %in% map_sp]
p_dist <- ggplot(mapping = aes(x = day, y = km_plot, linetype = q)) +
  geom_line(data = dl_long[mapped == FALSE], aes(group = interaction(species, q)),
            colour = "grey80", linewidth = 0.3) +
  geom_line(data = dl_long[mapped == TRUE], aes(colour = species), linewidth = 0.8) +
  geom_point(data = dl_long[mapped == TRUE], size = 2.6, colour = "white") +
  geom_point(data = dl_long[mapped == TRUE], aes(colour = species), size = 2) +
  # One tag per share, not one per species (six mapped species drew 18 on top of
  # each other), placed on that species' OWN last day.
  geom_text(data = dl_long[species == map_sp[1]][day == max(day)],
            aes(label = q),
            hjust = -0.25, size = 3.2, show.legend = FALSE) +
  scale_x_continuous(breaks = seq_len(day_max), expand = expansion(mult = c(0.03, 0.12))) +
  scale_y_log10(labels = scales::label_comma(suffix = " km"), breaks = c(0.5, 1, 10, 100, 1000)) +
  scale_colour_manual(values = sp_cols) +
  scale_linetype_manual(values = c("50 %" = "solid", "90 %" = "dashed", "99 %" = "dotted")) +
  labs(title = "How far from the start cells? (share of probability within distance)",
       caption = "Distances of 0 km (probability still inside the start cells) are drawn at 0.5 km.",
       x = "day", y = "distance from nearest start cell (log scale)",
       colour = NULL, linetype = "share of probability") +
  theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(), legend.position = "top",
        legend.text = element_text(face = "italic"),
        plot.title = element_text(face = "bold", size = 12))

val <- melt(stats, id.vars = c("species", "day"),
            measure.vars = c("dist_q90_km", "roost_q90_km", "obs_q90_km"),
            variable.name = "src", value.name = "km")
val[, src := factor(src, levels = c("dist_q90_km", "roost_q90_km", "obs_q90_km"),
                    labels = c("reach (reported)", "modelled roost", "observed roost move"))]
# Only the mapped species are drawn in colour and labelled; the rest stay grey
# background lines, as in p_dist. Colouring all 99 piled up the italic names and
# left every unmapped species with an NA colour.
val[, mapped := species %in% map_sp]
p_val <- ggplot(mapping = aes(x = day, y = km, colour = species, linetype = src)) +
  geom_line(data = val[mapped == FALSE], aes(group = interaction(species, src)),
            colour = "grey85", linewidth = 0.25) +
  geom_line(data = val[mapped == TRUE], linewidth = 0.8) +
  geom_point(data = val[mapped == TRUE], size = 2.4, colour = "white") +
  geom_point(data = val[mapped == TRUE], size = 1.8) +
  scale_x_continuous(breaks = seq_len(day_max), expand = expansion(mult = c(0.04, 0.2))) +
  scale_y_log10(labels = scales::label_comma(suffix = " km")) +
  scale_colour_manual(values = sp_cols, guide = "none") +
  scale_linetype_manual(values = c("reach (reported)" = "solid",
                                   "modelled roost" = "dotdash",
                                   "observed roost move" = "dashed"), name = NULL) +
  ggrepel::geom_text_repel(
    data = val[src == "reach (reported)" & mapped == TRUE][, .SD[day == max(day)], by = species],
    aes(label = species), size = 3, fontface = "italic", show.legend = FALSE,
    direction = "y", hjust = 0, nudge_x = 0.1, segment.size = 0.25,
    segment.colour = "grey70", min.segment.length = 0, box.padding = 0.12) +
  labs(title = "Check against the tracking data: 90 % distance per day",
       subtitle = paste0("Dot-dash = the modelled roost chain, dashed = the same species' observed roost displacement (04): these two are comparable.\n",
                         "Solid = the reported reach, which is wider by construction. The model starts from a whole wetland and \"non-migratory\" still holds some migration."),
       x = "day", y = NULL) +
  theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(), legend.position = "top",
        plot.title = element_text(face = "bold", size = 12),
        plot.subtitle = element_text(size = 9, colour = "grey30"))

# one height per panel: one row per mapped species plus the two curve panels
p <- wrap_plots(c(map_rows, list(p_dist | p_val)), ncol = 1,
                heights = c(rep(1, length(map_rows)), 0.9)) +
  plot_annotation(
    title = sprintf("How far could a bird have REACHED by day 1 to %d from the wet parts of %s? Outbreak %s",
                    day_max, site_name, outbreak_label()),
    subtitle = sprintf(paste0("Each day: spread with the daily excursion kernel (%s daily distance, migratory steps %s), ",
                              "mixed with the measured chance of keeping the roost, %s,\n",
                              "weighted by %s habitat suitability (month %02d) and renormalised. The kernel is an excursion radius from the roost, ",
                              "not a displacement, so this is a reachability envelope - an upper bound - not where the bird is.\n",
                              "Cyan = start cells (%s). Each species runs for its own infectious window (%d-%d days); map extent = that species' last day.\n",
                              "Colour scale shared within species."),
                       if (sl_var == "sl_median") "median" else "maximum",
                       if (nsd_filter) "removed" else "kept", tail_rule_label(),
                       hsm_set, hsm_month, wet_source_label(yr), min(stats$n_days_species), day_max),
    theme = theme(plot.title = element_text(face = "bold", size = 15),
                  plot.subtitle = element_text(size = 10, colour = "grey30")))
png_file <- file.path(days_dir, sprintf("conv_days_%s_hsm%s_%02d.png", fit_id, hsm_set, hsm_month))
# the height grows with the number of mapped species, so the rows of maps keep
# the same size whether one or six species are drawn
ggsave(png_file, p, width = 20, height = 4.5 * length(map_rows) + 4.5,
       dpi = 150, bg = "white")
cat("written:", png_file, "\n")
