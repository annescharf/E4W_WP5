### E4Warning
### Spillover
### 06 - Random starting points vs. grid convolution: how big is the sampling error?
### Authors: Anne K Scharf
###
### Summary:
###   Figure for the project partners, and the evidence behind the decision in
###   README.md to spread the whole surface at once (the method 05 and 07 use)
###   instead of simulating random birds, as originally planned in CLAUDE.md.
###
###   Random-point version: n simulated birds start in the wet cells of the site
###   (cell drawn with probability = its start weight, bird placed at the cell
###   centre, as in the convolution) and each takes ONE day-1 step: distance drawn
###   from the fitted kernel (truncated at L_km), direction uniform. Destinations
###   are counted per ~1 km cell, weighted by habitat suitability and renormalised.
###   Kernel, grid, cell size and suitability are those of 05, so the only
###   difference to the convolution is sampling noise.
###
###   Error measure: total variation distance to the convolution surface,
###     TVD = 0.5 * sum(|p_points - p_convolution|)
###   i.e. the share of probability mass that sits in the wrong place
###   (0 = identical, 1 = no overlap). n_rep replicates per number of points.
###
###   Settings (species, site, kernel choice, suitability maps): 00_settings.R;
###   the numbers of points and replicates are set below.
###
###   This is a demonstration figure, not a production step: it runs on a FEW
###   species (cmp_n below), chosen to span the range of kernel widths, because
###   the point every reader needs - sampling noise versus an exact surface - is
###   made with three species and would cost 20 x 4 point surfaces per species at
###   the full count.
###
###   Input : conv_day1_*.tif of the run folder (05)
###           spillover/results/layers/{region}/ramsar_wet*_cells.csv (03)
###           spillover/data/kernels/Studies/{Genus_species}/9_distance_fits/*.csv
###   Output (run folder, spillover/results/kernels/{region}/{run_hash}/):
###           compare_points_convolution_{fit}.csv and .png
###
### HPC: No — runs locally (Doñana, 3 species: a few minutes; it scales with
###      cmp_n and with the kernel window of the species picked).
###
### Run from the project folder (e4w), after 05:
###   Rscript spillover/scripts/06_validate_convolution.R 2020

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
# hsm_set, hsm_month, kernel_dir, kern_dir, R_earth_km: 00_settings.R
# Which run folder this step writes into: see "ONE RUN = ONE FOLDER" in
# 00_settings.R. "attach" = join the newest run with these settings (--run=ID to pick another)
run_role <- "attach"
source(file.path("spillover", "scripts", "00_settings.R"))
# one line in the run folder's run_log.csv: what made it, when, with which
# arguments (00_settings.R, "ONE RUN = ONE FOLDER")
log_run_step("06_validate_convolution.R")
source(file.path("spillover", "scripts", "00_kernel_functions.R"))

#-------------------------------------------------------------------------------
# Settings of this script

n_points     <- c(100, 1000, 10000, 100000)   # TVD curve
n_maps       <- c(100, 1000)                  # shown as maps
n_rep        <- 20
seed         <- 1L
# how many species the comparison runs on, and which: the narrowest, the median
# and the widest by fitted 99 % distance, so the figure spans the range instead
# of showing three lookalikes. Set cmp_species by hand to override.
cmp_n          <- 3L
cmp_species    <- NULL
# map half-width (km) around the site, per species; everything else uses
# zoom_default_km. NA would mean the species' own full grid, which at the
# current tail cut-off can be over 1000 km across - keep it finite.
zoom_km        <- c("Ciconia nigra" = 150)
zoom_default_km <- 150

# ---- kernels and start cells ----------------------------------------------------
st <- step_stats(fit_id = fit_id)                       # 04: tail cut-off and roost fidelity
kern_tab <- read_fits(sp_list = species)[, .(species, kernel, parameters)]

# pick the few species this figure runs on (see cmp_n above)
if (is.null(cmp_species)) {
  q99 <- vapply(seq_len(nrow(kern_tab)), function(i)
    q_trunc(u = 0.99, kernel = kern_tab$kernel[i],
            p = parse_pars(kern_tab$parameters[i]), L = L_km), numeric(1))
  ord <- order(q99)
  idx <- unique(round(seq(from = 1, to = length(ord),
                          length.out = min(cmp_n, length(ord)))))
  cmp_species <- kern_tab$species[ord[idx]]
}
miss <- setdiff(cmp_species, kern_tab$species)
if (length(miss)) stop("no kernel for: ", paste(miss, collapse = ", "))
kern_tab <- kern_tab[species %in% cmp_species]   # `species` here is the COLUMN
species <- kern_tab$species
cat("comparison species: ", paste(species, collapse = ", "), "\n", sep = "")

cells <- fread(file.path(out_dir, sprintf("ramsar_wet%s_%s_cells.csv",
                                          wet_min_share_pct, wet_tag(yr))))
cells <- select_site(cells = cells, id = site_id, pattern = site_pattern)
site_name <- cells$site[1]
cells[, w := if (start_weight == "wet_area") wet_km2 else 1]
cells[, w := w / sum(w)]
wet_r <- rast(file.path(out_dir, sprintf("ramsar_wet%s_%s.tif",
                                         wet_min_share_pct, wet_tag(yr))))
rs <- res(wet_r)
lat0 <- mean(cells$lat)
dy_km <- rs[2] * pi / 180 * R_earth_km
dx_km <- rs[1] * pi / 180 * R_earth_km * cos(lat0 * pi / 180)

# ---- random-point surface -------------------------------------------------------
# The points must be drawn under exactly the same kernel the convolution uses,
# or the comparison measures the difference between two models instead of the
# sampling error: same tail cut-off, and the same chance of not moving at all.
point_surface <- function(n, kernel, p, suit_v, grid, radius_km, stay) {
  s <- sample.int(n = nrow(cells), size = n, replace = TRUE, prob = cells$w)
  d <- q_trunc(u = runif(n = n), kernel = kernel, p = p, L = L_km)
  d[d > radius_km] <- radius_km                  # same window as the convolution
  d[runif(n = n) < stay] <- 0                    # kept its roost
  th <- runif(n = n, min = 0, max = 2 * pi)
  x <- cells$lon[s] + d * sin(th) * rs[1] / dx_km
  y <- cells$lat[s] + d * cos(th) * rs[2] / dy_km
  cid <- cellFromXY(object = grid, xy = cbind(x, y))
  cnt <- tabulate(cid[!is.na(cid)], nbins = ncell(grid))
  w <- cnt * suit_v
  w[is.na(w)] <- 0
  if (sum(w) == 0) return(w)
  w / sum(w)
}

set.seed(seed)
out <- lapply(seq_len(nrow(kern_tab)), function(i) {
  sp <- kern_tab$species[i]
  k <- kern_tab$kernel[i]
  p <- parse_pars(kern_tab$parameters[i])
  f05 <- file.path(kern_dir, sprintf("conv_day1_%s_%s_hsm%s_%02d.tif",
                                         gsub(" ", "_", sp), fit_id, hsm_set, hsm_month))
  if (!file.exists(f05)) stop("run 05 first: ", f05)
  radius_km <- kernel_radius(sp = sp, kernel = k, p = p, L = L_km, dx_km = dx_km, st = st)
  stay <- kernel_stay(sp = sp, st = st)
  r07 <- rast(f05)
  conv_v <- values(r07[["p_weighted"]], mat = FALSE)
  conv_v[is.na(conv_v)] <- 0
  suit_v <- values(r07[["suitability"]], mat = FALSE)
  grid <- rast(r07[[1]])

  tvd <- rbindlist(lapply(n_points, function(n) {
    rbindlist(lapply(seq_len(n_rep), function(rp) {
      pv <- point_surface(n = n, kernel = k, p = p, suit_v = suit_v, grid = grid, radius_km = radius_km, stay = stay)
      data.table(species = sp, n_points = n, rep = rp,
                 tvd = 0.5 * sum(abs(pv - conv_v)),
                 cells_hit = sum(pv > 0))
    }))
  }))
  maps <- lapply(n_maps, function(n) {
    setValues(grid, {v <- point_surface(n = n, kernel = k, p = p, suit_v = suit_v, grid = grid, radius_km = radius_km, stay = stay); v[v == 0] <- NA; v})
  })
  names(maps) <- paste0("n", n_maps)
  list(tvd = tvd, maps = maps, conv = r07[["p_weighted"]],
       n_cells_conv = sum(conv_v > 0), kernel = k, pars = kern_tab$parameters[i])
})
tvd <- rbindlist(lapply(out, `[[`, "tvd"))
tvd_sum <- tvd[, .(tvd_mean = mean(tvd), tvd_sd = sd(tvd), tvd_min = min(tvd),
                   tvd_max = max(tvd), cells_hit_mean = mean(cells_hit)),
               by = .(species, n_points)]
fwrite(tvd_sum, file.path(kern_dir, sprintf("compare_points_convolution_%s.csv", fit_id)))
print(tvd_sum)

# ---- figure -----------------------------------------------------------------------
land  <- vect(eu_file)
ram_r <- rast(file.path(out_dir, sprintf("ramsar_cover%s.tif", ramsar_min_cover_pct)))
site_ext <- ext(min(cells$lon), max(cells$lon), min(cells$lat), max(cells$lat))

map_panel <- function(r, win, title, subtitle, lims) {
  ram_win <- as.polygons(crop(ram_r, win) > 0, dissolve = TRUE)
  ggplot() +
    geom_spatvector(data = crop(land, win), fill = "grey95", colour = "grey70") +
    geom_spatraster(data = log10(crop(r, win))) +
    scale_fill_prob(lims, name = prob_fill_name(what = "this species")) +
    geom_spatvector(data = ram_win, fill = NA, colour = "steelblue", linewidth = 0.4) +
    coord_sf(xlim = c(xmin(win), xmax(win)), ylim = c(ymin(win), ymax(win)), expand = FALSE) +
    labs(title = title, subtitle = subtitle, x = NULL, y = NULL) +
    theme_minimal(base_size = 11) +
    theme(plot.title = element_text(face = "bold", size = 12),
          plot.subtitle = element_text(size = 9, colour = "grey30"),
          axis.text = element_text(size = 7))
}

rows <- lapply(seq_along(out), function(i) {
  x <- out[[i]]
  sp <- kern_tab$species[i]
  hw <- if (sp %in% names(zoom_km)) zoom_km[[sp]] else zoom_default_km
  win <- if (is.finite(hw)) {
    ext(mean(cells$lon) - hw * rs[1] / dx_km, mean(cells$lon) + hw * rs[1] / dx_km,
        mean(cells$lat) - hw * rs[2] / dy_km, mean(cells$lat) + hw * rs[2] / dy_km)
  } else ext(x$conv)
  cv <- values(crop(x$conv, win), mat = FALSE)
  lims <- prob_lims(cv)   # fixed floor, see 00_kernel_functions.R
  ts <- tvd_sum[species == sp]
  panels <- lapply(n_maps, function(n) {
    map_panel(x$maps[[paste0("n", n)]], win,
              title = sprintf("%s random starting points", format(n, big.mark = ",")),
              subtitle = sprintf("mass in the wrong place: %.0f %% (± %.0f)",
                                 100 * ts[n_points == n, tvd_mean], 100 * ts[n_points == n, tvd_sd]),
              lims = lims)
  })
  panels[[length(panels) + 1]] <- map_panel(x$conv, win, title = "Grid convolution",
                                            subtitle = "the REFERENCE: no sampling noise\n(its own error is not measured here)",
                                            lims = lims)
  row <- wrap_plots(panels, nrow = 1, guides = "collect")
  lab <- wrap_elements(grid::textGrob(
    sprintf("%s\n%s kernel\n(%s)", sp, x$kernel, x$pars),
    rot = 90, gp = grid::gpar(fontsize = 11, fontface = "bold.italic")))
  (lab | row) + plot_layout(widths = c(0.05, 1))
})

sp_cols <- species_palette(species)
p_tvd <- ggplot(tvd_sum, aes(x = n_points, y = 100 * tvd_mean, colour = species)) +
  geom_hline(yintercept = 0, colour = "grey40", linewidth = 0.4) +
  geom_linerange(aes(ymin = 100 * tvd_min, ymax = 100 * tvd_max), linewidth = 0.8) +
  geom_line(linewidth = 0.8) +
  geom_point(size = 2.6, colour = "white") + geom_point(size = 2) +
  geom_text(data = tvd_sum[n_points == max(n_points)],
            aes(label = species), hjust = -0.1, fontface = "italic", size = 3.6, show.legend = FALSE) +
  # 0 % BY CONSTRUCTION, because the convolution is what everything is measured
  # against. Writing it as a result invited the reading "the convolution is
  # correct", which this figure cannot show - it is tested in check_5 against a
  # direct convolution and a Monte Carlo draw of the same kernel.
  annotate("text", x = min(n_points), y = 1.5,
           label = "grid convolution = 0 % by definition (it is the reference)",
           hjust = 0, vjust = 0, size = 3.4, colour = "grey30") +
  scale_x_log10(breaks = n_points, labels = scales::label_comma(),
                expand = expansion(mult = c(0.05, 0.45))) +
  scale_y_continuous(limits = c(0, 100), breaks = seq(0, 100, 20),
                     labels = function(v) paste0(v, " %")) +
  scale_colour_manual(values = sp_cols, guide = "none") +
  labs(title = "Error of random starting points relative to the convolution",
       subtitle = sprintf("Share of probability mass in the wrong place (total variation distance), mean and range of %d runs",
                          n_rep),
       x = "number of random starting points (log scale)", y = NULL) +
  theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(),
        plot.title = element_text(face = "bold", size = 12),
        plot.subtitle = element_text(size = 9, colour = "grey30"))

p <- wrap_plots(c(rows, list(p_tvd)), ncol = 1,
                heights = c(rep(1, length(rows)), 0.75)) +
  plot_annotation(
    title = sprintf("Day-1 dispersal from the wet parts of %s: random starting points vs. grid convolution", site_name),
    subtitle = sprintf(paste0("Outbreak %s. Each random point = one bird taking one day-1 step from a wet cell (weighted by wet area); ",
                              "destinations weighted by %s habitat suitability (month %02d).\n",
                              "Same kernels (%s daily distance, migratory steps %s), grid and suitability in all panels. ",
                              "Blue outline = Ramsar sites. Wet cells: %s."),
                       outbreak_label(), hsm_set, hsm_month,
                       if (sl_var == "sl_median") "median" else "maximum",
                       if (nsd_filter) "removed" else "kept", wet_source_label(yr)),
    theme = theme(plot.title = element_text(face = "bold", size = 15),
                  plot.subtitle = element_text(size = 10, colour = "grey30")))
png_file <- file.path(kern_dir, sprintf("compare_points_convolution_%s.png", fit_id))
ggsave(png_file, p, width = 16, height = 6 * length(rows) + 4, dpi = 150, bg = "white")
cat("written:", png_file, "\n")
