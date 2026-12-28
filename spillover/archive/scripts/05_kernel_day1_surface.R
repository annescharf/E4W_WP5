### E4Warning
### Spillover
### 05 - Day-1 ROOST surface per species from the wet parts of one Ramsar site
### Authors: Anne K Scharf
###
### Summary:
###   First day of the dispersal model, for one species at a time. 07 repeats this
###   for day 1..n, 09 combines the species into a community surface.
###
###   WHICH SURFACE THIS IS. The kernel built here is mixed with the measured
###   point mass at the origin (kernel_stay), so it is the ROOST kernel: what this
###   script maps is 07's day-1 ROOST surface, not the day's reach. 07's reported
###   surface is a second convolution out from this one with the excursion kernel,
###   and is wider. Confirmed identical to 07's roost_*_day1.tif (max difference
###   9.3e-10, float32 storage noise). The distinction matters because the reach is
###   the deliverable and the roost is only the state the chain carries forward.
###
###   Method (grid convolution; see README.md "Decisions" for why not random
###   starting points):
###     1. start surface S: the wet cells of the site (03), weighted by
###        `start_weight`, summing to 1
###     2. 2-D kernel K: the fitted daily-distance kernel turned into probability
###        mass per grid cell, isotropic (direction uniform),
###        g(r) = f(r) / (2 pi r) with f the distance density truncated at L_km,
###        integrated over each cell (00_kernel_functions.R). The window radius is
###        the tail cut-off set by `tail_rule` (00_settings.R); mass beyond it is
###        dropped and reported. Captions state the rule used (tail_rule_label()).
###     3. day-1 surface P = S * K  (FFT convolution)
###     4. weighted surface W = P x habitat suitability, renormalised to sum 1.
###        Cells without a suitability value (sea, outside the HSM domain) get 0,
###        so their mass is redistributed over the suitable cells.
###
###   Kernel parameters: posterior medians from the per-species
###   spillover/data/kernels/Studies/{Genus_species}/9_distance_fits/9_distance_fits_parameters.csv,
###   the family chosen by LOO from 9_distance_fits_loo_comparison.csv
###   (read_fits() in 00_kernel_functions.R), so no Stan object is needed.
###
###   Checks written to the stats CSV: the mass of K against the radial CDF (it must
###   lie between the inscribed and circumscribed circle of the window) and the mass
###   within the median distance (~0.5 only when stay = 0; with the roost-fidelity
###   mass mixed in, the point mass at the origin sits below the median, so the
###   share within the median is 0.5 + stay/2 - measured 0.891 for the mallard
###   (stay 0.79) and 0.679 for the black stork (stay 0.36)).
###
###   Settings (species, site, kernel choice, suitability maps): 00_settings.R
###
###   Input : spillover/results/layers/{region}/ramsar_wet*_{source}{year}[_cells.csv] (03)
###           spillover/data/hsm_maps/{hsm_set}/{Genus_species}_{MM}.tif
###             (0-1000; written by script 11 of the HSM pipeline, copied in here)
###           spillover/data/kernels/Studies/{Genus_species}/9_distance_fits/*.csv
###   Output (run folder, spillover/results/kernels/{region}/{run_hash}/, see 00_settings.R):
###           conv_day1_{species}_{fit}_hsm{set}_{MM}.tif
###             3 layers: p_kernel (kernel only), p_weighted (x suitability), suitability
###           conv_day1_stats_{fit}_hsm{set}_{MM}.csv
###           conv_day1_{fit}_hsm{set}_{MM}.png
###
### NOTE (2026-12-15): the kernel matrix is built for the cell size at the latitude of
###   the site, on the lon/lat grid (EPSG:4326). Before the Europe-wide run decide on
###   an equal-area grid or latitude bands - see README.md "Open points".
###
### HPC: No for one site and a few species. For many sites x hundreds of species ask
###   first; one species-day is seconds, but it multiplies.
###
### Run from the project folder (e4w), after 03 and 04:
###   Rscript spillover/scripts/05_kernel_day1_surface.R 2020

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
# tail_rule, use_roost_fidelity, step_dir, kernel_dir, hsm_dir, hsm_set, hsm_month, kern_dir, R_earth_km,
# out_dir, eu_file: 00_settings.R
# Which run folder this step writes into: see "ONE RUN = ONE FOLDER" in
# 00_settings.R. "new" = this step STARTS a run, so a fresh folder is created unless --run= or E4W_RUN_ID names one
run_role <- "new"
source(file.path("spillover", "scripts", "00_settings.R"))
source(file.path("spillover", "scripts", "00_kernel_functions.R"))

dir.create(kern_dir, recursive = TRUE, showWarnings = FALSE)


# ---- kernel parameters ------------------------------------------------------
st <- step_stats(fit_id = fit_id)                       # 04: tail cut-off and roost fidelity
# per-species fits of spillover/data/kernels, reduced to one row per species (fit_key and
# kernel_pick from 00_settings.R); a species without the fit is dropped with a warning
kern_tab <- read_fits(sp_list = species)
write_run_settings(dir = kern_dir, settings = run_settings, hash = run_hash,
                   extra = list(n_species = length(species),
                                species_hash = hash_of(sort(species))))

# what made this folder, in the folder itself (00_settings.R); after the settings
# are written, so runs_index.csv sees them
log_run_step("05_kernel_day1_surface.R")
if (!identical(sort(kern_tab$species), sort(species)))
  warning("no ", fit_key, " fit for: ",
          paste(setdiff(species, kern_tab$species), collapse = ", "))
species <- kern_tab$species
print(kern_tab[, .(species, kernel, parameters, delta_looic)])

# ---- start surface ----------------------------------------------------------
wet_r <- rast(file.path(out_dir, sprintf("ramsar_wet%s_%s.tif",
                                         wet_min_share_pct, wet_tag(yr))))
cells <- fread(file.path(out_dir, sprintf("ramsar_wet%s_%s_cells.csv",
                                          wet_min_share_pct, wet_tag(yr))))
cells <- select_site(cells = cells, id = site_id, pattern = site_pattern)
site_name <- cells$site[1]
cells[, w := if (start_weight == "wet_area") wet_km2 else 1]
cells[, w := w / sum(w)]

S_r <- rast(wet_r)
S_r[cells$cell] <- cells$w
S_r <- trim(S_r)                                 # bbox of the start cells
S <- as.matrix(S_r, wide = TRUE)
S[is.na(S)] <- 0
lat0 <- mean(cells$lat)
dy_km <- res(S_r)[2] * pi / 180 * R_earth_km
dx_km <- res(S_r)[1] * pi / 180 * R_earth_km * cos(lat0 * pi / 180)
cat(sprintf("start: %s, %d wet cells (weights: %s); cell %.3f x %.3f km at %.2f N\n",
            site_name, nrow(cells), start_weight, dx_km, dy_km, lat0))

# ---- convolution per species --------------------------------------------------
res_list <- lapply(seq_len(nrow(kern_tab)), function(i) {
  k <- kern_tab$kernel[i]
  p <- parse_pars(kern_tab$parameters[i])
  sp_tag <- gsub(" ", "_", kern_tab$species[i])
  sp <- kern_tab$species[i]
  radius_km <- kernel_radius(sp = sp, kernel = k, p = p, L = L_km, dx_km = dx_km, st = st)
  stay <- kernel_stay(sp = sp, st = st)

  t0 <- Sys.time()
  K <- kernel_matrix(kernel = k, p = p, L = L_km, radius_km = radius_km,
                     dx_km = dx_km, dy_km = dy_km, stay = stay)
  h_r <- (nrow(K) - 1) / 2
  h_c <- (ncol(K) - 1) / 2
  # checks of the kernel matrix (the window is a circle of radius_km):
  #   K_sum must match the exact mass within that radius, F_trunc(radius_km)
  #   mass within the median distance is ~0.5 only for stay = 0; with the
  #     roost-fidelity mass it is ~0.5 + stay/2 (see the header)
  # differences are cell discretisation at the circle edge, not an error.
  rr <- sqrt(outer((-h_r:h_r) * dy_km, rep(1, ncol(K)))^2 +
             outer(rep(1, nrow(K)), (-h_c:h_c) * dx_km)^2)
  med <- q_trunc(u = 0.5, kernel = k, p = p, L = L_km)
  # with roost fidelity K = (1 - stay) * K_move + stay * delta(0), so the exact
  # total is (1 - stay) * F_trunc(radius) + stay
  # Mass the tail cut-off throws away. It is NOT lost: the kernel is
  # renormalised by the convolution's own arithmetic, so a dropped long jump
  # reappears as probability near home. That makes it a number to report with
  # every run, not an internal detail (tail_rule,
  # spillover/docs/archive/decisions_due_full_kernel_set.md).
  mass_beyond <- (1 - stay) *
    (1 - F_trunc(r = radius_km, kernel = k, p = p, L = L_km))
  chk <- data.table(K_sum = sum(K),
                    K_sum_exact = (1 - stay) *
                      F_trunc(r = radius_km, kernel = k, p = p, L = L_km) + stay,
                    stay_share = stay,
                    mass_truncated = mass_beyond,
                    mass_within_median = sum(K[rr <= med]))

  P <- conv_fft(A = S, K = K)
  e <- ext(S_r)
  P_r <- rast(P, crs = crs(S_r),
              extent = ext(e$xmin - h_c * res(S_r)[1], e$xmax + h_c * res(S_r)[1],
                           e$ymin - h_r * res(S_r)[2], e$ymax + h_r * res(S_r)[2]))
  names(P_r) <- "p_kernel"

  hsm_file <- file.path(hsm_dir, hsm_set, sprintf("%s_%02d.tif", sp_tag, hsm_month))
  if (!file.exists(hsm_file)) stop("missing suitability map: ", hsm_file)
  suit <- extend(crop(rast(hsm_file), P_r, snap = "near"), P_r, snap = "near") / 1000
  suit <- resample(suit, P_r, method = "near")    # no-op if aligned; guards rounding
  names(suit) <- "suitability"

  wgt <- P_r * suit
  w_sum <- global(wgt, fun = "sum", na.rm = TRUE)[[1]]
  W_r <- wgt / w_sum
  names(W_r) <- "p_weighted"
  P_sum <- global(P_r, fun = "sum", na.rm = TRUE)[[1]]
  P_no_suit <- global(mask(P_r, suit, inverse = TRUE), fun = "sum", na.rm = TRUE)[[1]]

  P_r[P_r == 0] <- NA
  W_r[W_r == 0] <- NA
  writeRaster(c(P_r, W_r, suit),
              file.path(kern_dir, sprintf("conv_day1_%s_%s_hsm%s_%02d.tif",
                                              sp_tag, fit_id, hsm_set, hsm_month)),
              overwrite = TRUE)

  # Two sets of quantiles, because they answer different questions. q*_excursion is
  # the fitted EXCURSION kernel: how far a bird goes from its roost on a day it goes
  # out. q*_effective is the kernel actually convolved here, which mixes in the
  # measured chance of not moving the roost at all - for the mallard, stay = 0.79,
  # so its effective median is 0 km while the excursion median is 0.95 km. The map
  # shows the effective kernel, so its caption must quote the effective numbers.
  q <- q_trunc(u = c(0.5, 0.9, 0.99), kernel = k, p = p, L = L_km)
  q_eff <- vapply(c(0.5, 0.9, 0.99), function(u)
    if (u <= stay) 0 else q_trunc(u = (u - stay) / (1 - stay), kernel = k, p = p, L = L_km),
    numeric(1))
  # only the statistics are kept in memory: at the full species count holding
  # three rasters per species would not fit, and the figure re-reads the few
  # species it maps from the files written above
  list(stats = data.table(species = kern_tab$species[i], kernel = k,
                          second_kernel = kern_tab$second_kernel[i],
                          delta_looic_second = kern_tab$delta_looic_second[i],
                          parameters = kern_tab$parameters[i],
                          median_km_excursion = q[1], q90_km_excursion = q[2],
                          q99_km_excursion = q[3],
                          median_km_effective = q_eff[1], q90_km_effective = q_eff[2],
                          q99_km_effective = q_eff[3],
                          stay_share = stay,
                          kernel_radius_km = radius_km,
                          kernel_dim = paste(dim(K), collapse = "x"),
                          chk,
                          mass_in_window = P_sum,
                          mass_without_suitability = P_no_suit,
                          kernel_weighted_mean_suit = w_sum / P_sum,
                          seconds = round(as.numeric(difftime(Sys.time(), t0, units = "secs")), 1)))
})
stats <- rbindlist(lapply(res_list, `[[`, "stats"))
stats[, `:=`(start_site = site_name, n_start_cells = nrow(cells), start_weight = start_weight,
             tail_rule = tail_rule, run_hash = run_hash, run_id = run_id)]
cat(sprintf("\nrun %s -> %s\ntail: %s | mass truncated: median %.3g %%, max %.3g %% of the kernel\n",
            run_id, kern_dir, tail_rule_label(),
            100 * median(stats$mass_truncated), 100 * max(stats$mass_truncated)))
tie <- stats[!is.na(delta_looic_second) & delta_looic_second < 4]
if (nrow(tie))
  cat(sprintf("LOO cannot separate the two best families for %d of %d species: %s\n",
              nrow(tie), nrow(stats),
              paste(sprintf("%s (%s vs %s, %.1f)", tie$species, tie$kernel,
                            tie$second_kernel, tie$delta_looic_second), collapse = "; ")))
fwrite(stats, file.path(kern_dir, sprintf("conv_day1_stats_%s_hsm%s_%02d.csv",
                                              fit_id, hsm_set, hsm_month)))
print(stats)

# ---- plot ---------------------------------------------------------------------
land  <- vect(eu_file)
ram_r <- rast(file.path(out_dir, sprintf("ramsar_cover%s.tif", ramsar_min_cover_pct)))

map_panel <- function(r, win, title, subtitle, fill_name, option = "magma", log = TRUE) {
  wet_win <- as.polygons(crop(wet_r, win) > 0, dissolve = TRUE)
  ram_win <- as.polygons(crop(ram_r, win) > 0, dissolve = TRUE)
  ggplot() +
    geom_spatvector(data = crop(land, win), fill = "grey95", colour = "grey60") +
    geom_spatraster(data = if (log) log10(r) else r) +
    # probability panels share the fixed floor of 00_kernel_functions.R and are
    # labelled "1 in N cells"; suitability (log = FALSE) keeps a plain scale
    (if (log) scale_fill_prob(prob_lims(values(r, mat = FALSE)), name = fill_name,
                              option = option)
     else scale_fill_viridis_c(option = option, direction = -1, na.value = NA,
                               name = fill_name)) +
    geom_spatvector(data = ram_win, fill = NA, colour = "steelblue", linewidth = 0.4) +
    geom_spatvector(data = wet_win, fill = NA, colour = "cyan3", linewidth = 0.3) +
    coord_sf(xlim = c(xmin(win), xmax(win)), ylim = c(ymin(win), ymax(win)), expand = FALSE) +
    labs(title = title, subtitle = subtitle, x = NULL, y = NULL) +
    theme_minimal(base_size = 10) +
    theme(plot.title = element_text(face = "bold.italic"),
          plot.subtitle = element_text(size = 8))
}

# At the full species count a row of maps per species is neither readable nor
# cheap, so the figure maps the `map_species_max` species that reach farthest.
# ranked on the EFFECTIVE kernel, the one the maps show
map_i <- head(order(-stats$q99_km_effective), map_species_max)
if (nrow(stats) > map_species_max)
  cat(sprintf("figure: mapping the %d species with the largest 99%% distance of %d\n",
              map_species_max, nrow(stats)))

rows <- lapply(map_i, function(i) {
  s <- stats[i]
  r <- rast(file.path(kern_dir, sprintf("conv_day1_%s_%s_hsm%s_%02d.tif",
                                        gsub(" ", "_", s$species), fit_id, hsm_set, hsm_month)))
  x <- list(prob = r[["p_kernel"]], prob_w = r[["p_weighted"]], suit = r[["suitability"]])
  win <- ext(x$prob)
  p1 <- map_panel(x$prob, win, title = s$species,
                  subtitle = sprintf(paste0("roost kernel: %s (%s), stays put %.0f %% of nights\n",
                                            "this kernel: median %.1f km, 90%% %.1f km, 99%% %.0f km\n",
                                            "excursion alone: median %.1f km, 90%% %.1f km, 99%% %.0f km"),
                                     s$kernel, s$parameters, 100 * s$stay_share,
                                     s$median_km_effective, s$q90_km_effective, s$q99_km_effective,
                                     s$median_km_excursion, s$q90_km_excursion, s$q99_km_excursion),
                  fill_name = prob_fill_name(what = "this species"))
  p2 <- map_panel(x$suit, win, title = s$species,
                  subtitle = sprintf("habitat suitability, %s month %02d", hsm_set, hsm_month),
                  fill_name = "suitability", option = "viridis", log = FALSE)
  p3 <- map_panel(x$prob_w, win, title = s$species,
                  subtitle = sprintf("kernel x suitability (renormalised)\nkernel-weighted mean suitability %.2f",
                                     s$kernel_weighted_mean_suit),
                  fill_name = prob_fill_name(what = "this species"))
  p1 | p2 | p3
})
p <- wrap_plots(rows, ncol = 1) +
  plot_annotation(
    title = sprintf("Day-1 dispersal surface from the wet cells of %s (%s), grid convolution, weighted by habitat suitability (month %02d)",
                    site_name, wet_source_label(yr), hsm_month),
    subtitle = sprintf("Outbreak %s, so day 1 is %s | %s distance, migratory filter %s | %d start cells weighted by %s | cyan = start (wet) cells, blue = Ramsar",
                       outbreak_label(), format(day_date(1), "%d %B %Y"),
                       if (sl_var == "sl_median") "median daily" else "maximum daily",
                       ifelse(nsd_filter, "applied", "not applied"),
                       nrow(cells), gsub("_", " ", start_weight)))
png_file <- file.path(kern_dir, sprintf("conv_day1_%s_hsm%s_%02d.png", fit_id, hsm_set, hsm_month))
ggsave(png_file, p, width = 18, height = 4 * length(rows), dpi = 150, bg = "white")
cat("written:", png_file, "\n")
