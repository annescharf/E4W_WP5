### E4Warning
### Spillover
### 08 - Community dispersal surface per day (infectiousness weighted, no abundance yet)
### Authors: Anne K Scharf
###
### Summary:
###   Combines the per-species day surfaces of 07 into one surface for the whole
###   bird community of the outbreak wetland:
###     C_n = normalise( sum over species of w_s,n * W_s,n )
###   Step 1 (this script by default): w_s,n = 1, every species present counts
###   equally -> the potential reach of the community.
###   Step 2: w_s,n = abundance x prevalence x competence x "infectious on day n"
###   (see docs_spillover/community_dispersal_approach.md). The weights are read
###   from `weights_file` (CSV: species, day, weight), so step 2 only needs that
###   table; nothing else in the script changes. The abundance and prevalence
###   layers for it are weekly: 00_settings.R picks the week from the outbreak
###   date (abundance_week(), abundance_file()), so the season of the weights and
###   the season of the suitability maps cannot drift apart.
###
###   Note for step 2: birds keep flying during incubation, so every species is
###   propagated from day 1 by 07 and only its weight is 0 until the incubation is
###   over - infectiousness then starts where the bird is by then, not at the wetland.
###
###   Outputs per day:
###     - community surface: where the virus most likely is (sums to 1)
###     - envelope: the highest single-species probability per cell, i.e. could ANY
###       species have carried it there. Not a probability distribution (does not
###       sum to 1) and it ignores how many birds there are.
###     - the share each species contributes per distance band from the wetland
###       ("which species carries the virus how far")
###
###   Settings (species, site, n_days, suitability maps): 00_settings.R;
###   the distance bands and the weights file are set below.
###
###   Input : conv_{species}_{fit}_*_day{n}.tif in the days/ folder of the run (07)
###           spillover/results/layers/{region}/ramsar_wet*_cells.csv (02)
###   Output (run folder, spillover/results/kernels/{region}/{run_hash}/community/):
###           community_step1_{fit}_hsm{set}_{MM}_day{n}.tif
###           community_envelope_{fit}_hsm{set}_{MM}_day{n}.tif
###           community_step1_stats_{fit}_hsm{set}_{MM}.csv, ..._contribution_...csv,
###           community_step1_{fit}.png
###
### HPC: No for a few species. For hundreds of species the species are read one day
###   at a time, but the common grid grows with the widest-ranging species - ask first.
###
### Run from the project folder (e4w), after 07:
###   Rscript spillover/scripts/08_community_surface.R 2020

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

# species, site_pattern, sl_var, nsd_filter, n_days, hsm_set, hsm_month,
# days_dir, com_dir, out_dir, eu_file: 00_settings.R
source(file.path("spillover", "scripts", "00_settings.R"))
source(file.path("spillover", "scripts", "00_kernel_functions.R"))   # select_site(), species_palette()

#-------------------------------------------------------------------------------
# Settings of this script

weights_file <- NULL        # step 2: CSV with species, day, weight; NULL = all 1
dist_breaks  <- c(0, 1, 10, 50, 100, 500, Inf)   # km, for the contribution bars


# Only species that 07 actually modelled, i.e. those with a kernel fitted from
# real tracking data. Species without tracking data have no surrogate kernel and
# drop out of the community (open question 2.6).
# How many days each species needs - with use_epi that is its own infectious
# window, so a species that only needs 3 days must not be dropped for lacking a
# day-5 surface it was never meant to have.
epi     <- if (use_epi) read_epi() else NULL
days_sp <- if (use_epi) epi_days(sp = species, epi = epi) else
                        stats::setNames(rep(n_days, length(species)), species)
has_days <- vapply(species, function(sp) all(file.exists(
  file.path(days_dir, sprintf("conv_%s_%s_hsm%s_%02d_day%d.tif",
                              gsub(" ", "_", sp), fit_id, hsm_set, hsm_month,
                              seq_len(days_sp[[sp]]))))), logical(1))
if (any(!has_days))
  warning("no day surfaces (run 07): ", paste(species[!has_days], collapse = ", "))
species <- species[has_days]
if (!length(species)) stop("no species has day surfaces - run 07 first")
dir.create(com_dir, recursive = TRUE, showWarnings = FALSE)
# the community sum is the one output that depends on WHICH species are in it,
# and the species list is deliberately not part of run_hash (the per-species
# surfaces are reused), so the list is recorded here instead
write_run_settings(dir = run_dir, settings = run_settings, hash = run_hash,
                   extra = list(n_species = length(species),
                                species_hash = hash_of(sort(species))))
fwrite(data.table(run_hash = run_hash, species = sort(species)),
       file.path(com_dir, "community_species.csv"))
cat(sprintf("run %s: community of %d species (list in %s)\n",
            run_hash, length(species), file.path(com_dir, "community_species.csv")))

# ---- days per species and weights ---------------------------------------------------
# use_epi: each species runs for its own number of days (until its infectious
# window closes) and its weight on day dd is the fraction of that day it spends
# infectious - 0 while it is still incubating. The bird has still been flown from
# day 1 by 07, so when it does become infectious it is wherever it has got to.
if (use_epi) {
  days_sp <- days_sp[species]                      # species may have been dropped above
  wt      <- epi_weights(sp = species, days = days_sp, epi = epi)
  cat(sprintf("epidemiology: %d-%d days per species; community runs to day %d\n",
              min(days_sp), max(days_sp), max(days_sp)))
} else {
  days_sp <- days_sp[species]
  wt      <- CJ(species = species, day = seq_len(n_days))[, weight := 1]
}
n_days_run <- max(days_sp)
if (!is.null(weights_file)) {
  w_in <- fread(weights_file)
  if (!all(c("species", "day", "weight") %in% names(w_in)))
    stop(weights_file, " needs the columns species, day, weight")
  wt <- merge(wt[, .(species, day)], w_in, by = c("species", "day"), all.x = TRUE)  # file wins over epi
  # A species missing from the table is an error, not weight 0: with BirdLife /
  # eBird / HSM naming differences a silent 0 would delete a species from the
  # epidemic without a word. A weight of 0 has to be written down deliberately.
  if (anyNA(wt$weight))
    stop("no weight in ", weights_file, " for: ",
         paste(unique(wt[is.na(weight)]$species), collapse = ", "))
}

# ---- start cells and common grid -----------------------------------------------------
cells <- fread(file.path(out_dir, sprintf("ramsar_wet%s_%s_cells.csv",
                                          wet_min_share_pct, wet_tag(yr))))
cells <- select_site(cells = cells, id = site_id, pattern = site_pattern)
site_name <- cells$site[1]

day_file <- function(sp, dd) file.path(days_dir, sprintf("conv_%s_%s_hsm%s_%02d_day%d.tif",
                                                         gsub(" ", "_", sp), fit_id,
                                                         hsm_set, hsm_month, dd))
need <- unlist(lapply(species, function(sp)
  vapply(seq_len(days_sp[[sp]]), function(d) day_file(sp, d), "")))
if (any(!file.exists(need)))
  stop("run 07 first (with the same use_epi setting); missing: ",
       paste(need[!file.exists(need)], collapse = ", "))

# common grid = union of every species extent on every day (an early day can stick
# out of the last one; cropping it away would renormalise a truncated surface)
ee <- Reduce(union, lapply(need, function(f) ext(rast(f))))
tmpl <- rast(need[1])
grid <- rast(extent = ee, resolution = res(tmpl), crs = crs(tmpl))
cat(sprintf("common grid: %d x %d cells\n", nrow(grid), ncol(grid)))

# distance (km) from the nearest start cell, once
d_r <- rast(grid)
# drop start cells that fall outside the common grid before indexing: cellFromXY
# returns NA for those, and assigning into NA positions is a silent no-op at best.
# 07 and 09 both guard this already.
start_cell <- cellFromXY(object = d_r, xy = as.matrix(cells[, .(lon, lat)]))
if (anyNA(start_cell))
  warning(sum(is.na(start_cell)), " of ", length(start_cell),
          " start cells fall outside the common grid and are ignored")
d_r[start_cell[!is.na(start_cell)]] <- 1
d_km <- distance(d_r) / 1000
names(d_km) <- "dist_km"
d_v <- values(d_km, mat = FALSE)
band_lab <- c("0-1 km", "1-10 km", "10-50 km", "50-100 km", "100-500 km", "> 500 km")
if (length(band_lab) != length(dist_breaks) - 1) stop("dist_breaks and band_lab do not match")
band <- cut(d_v, breaks = dist_breaks, labels = band_lab, right = TRUE, include.lowest = TRUE)
area_v <- values(cellSize(grid, unit = "km"), mat = FALSE)

# a species raster on the common grid, NA -> 0. The grid covers every day of every
# species, so nothing is cropped away; the checks make sure of it.
on_grid <- function(r) {
  x <- extend(crop(r, grid, snap = "near"), grid, snap = "near")
  if (ncell(x) != ncell(grid)) stop("species raster does not align with the common grid")
  v <- values(x, mat = FALSE)
  v[is.na(v)] <- 0
  if (abs(sum(v) - 1) > 1e-6) stop("surface does not sum to 1 on the common grid (sum ", sum(v), ")")
  v
}

# ---- combine per day ------------------------------------------------------------------
contrib <- list(); stats <- list(); com_list <- list(); env_list <- list()
for (dd in seq_len(n_days_run)) {
  # Only the species that are still being propagated on day dd: with use_epi a
  # species whose infectious window closed on day 4 has no day-5 surface, and it
  # has stopped mattering for the virus, so it leaves the community that day.
  sp_d <- species[days_sp[species] >= dd]
  # weights in the order of `sp_d`. NB: inside wt[...] the name `species` would
  # resolve to the column, not to the vector, so index the columns explicitly here
  # (wt is sorted by CJ / merge, the species vector is not).
  wt_d <- wt[wt$day == dd, ]
  w <- wt_d$weight[match(sp_d, wt_d$species)]
  if (anyNA(w)) stop("no weight for: ", paste(sp_d[is.na(w)], collapse = ", "))

  # One species at a time. Holding the whole cells x species matrix cost about
  # 6 GB at the full species count, and the envelope's "which species is on top"
  # was a second pass over it; both are accumulated here in one sweep instead.
  nc  <- ncell(grid)
  tot <- numeric(nc)                 # weighted sum       -> community surface
  env <- numeric(nc)                 # species-wise max   -> potential reach
  env_who <- integer(nc)             # which species holds that maximum
  band_p <- vector("list", length(sp_d))
  for (i in seq_along(sp_d)) {
    v <- on_grid(rast(day_file(sp_d[i], dd)))
    tot <- tot + w[i] * v
    hit <- v > env
    env[hit] <- v[hit]
    env_who[hit] <- i
    band_p[[i]] <- data.table(day = dd, species = sp_d[i], band = band,
                              p = w[i] * v)[, .(p = sum(p)), by = .(day, species, band)]
    rm(v)
  }
  s_tot <- sum(tot)
  # Every species may be weight 0 on a given day - on day 1 of step 2 all of them
  # are, because nobody is past incubation yet. That is a real answer ("no
  # infectious bird anywhere"), not an error, so it must not divide by zero.
  all_zero <- s_tot <= 0
  if (all_zero) {
    warning("day ", dd, ": every weight is 0 - the community surface is empty")
    com <- tot                      # all zeros
  } else {
    com <- tot / s_tot
  }
  com_r <- setValues(rast(grid), ifelse(com > 0, com, NA)); names(com_r) <- sprintf("day%d", dd)
  env_r <- setValues(rast(grid), ifelse(env > 0, env, NA)); names(env_r) <- sprintf("day%d", dd)
  writeRaster(com_r, file.path(com_dir, sprintf("community_step1_%s_hsm%s_%02d_day%d.tif", fit_id, hsm_set, hsm_month, dd)),
              overwrite = TRUE)
  writeRaster(env_r, file.path(com_dir, sprintf("community_envelope_%s_hsm%s_%02d_day%d.tif", fit_id, hsm_set, hsm_month, dd)),
              overwrite = TRUE)
  com_list[[dd]] <- com_r; env_list[[dd]] <- env_r

  # contribution per species and distance band (accumulated above, now normalised)
  contrib[[dd]] <- rbindlist(band_p)
  contrib[[dd]][, p := if (all_zero) 0 else p / s_tot]

  # Spread statistics of the community surface. On a day when nobody is
  # infectious yet the surface is empty by design (day 1 always is, with use_epi:
  # every species is still incubating), so the quantiles are NA rather than an
  # error - the birds have flown, they just cannot infect anything yet.
  ok <- which(com > 0)
  if (length(ok) == 0) {
    dq <- rep(NA_real_, 3); aq <- rep(NA_real_, 3)
  } else {
    o <- order(d_v[ok]); cm <- cumsum(com[ok][o])
    dq <- sapply(c(0.5, 0.9, 0.99), function(q) d_v[ok][o][which(cm >= q)[1]])
    o2 <- order(com[ok], decreasing = TRUE); cm2 <- cumsum(com[ok][o2])
    aq <- sapply(c(0.5, 0.9, 0.99), function(q) sum(area_v[ok][o2][seq_len(which(cm2 >= q)[1])]))
  }
  who_tab <- tabulate(env_who[env > 0], nbins = length(sp_d))
  env_top <- sp_d[which.max(who_tab)]
  env_share <- max(who_tab) / sum(env > 0)
  # total_weight is the one number that makes the day-to-day series readable.
  # Every day's community surface is renormalised to sum to 1, so p_urban, the
  # distance quantiles and the band shares are all CONDITIONAL on at least one
  # infectious bird existing. Without the weight itself, a reader cannot tell a
  # line that fell because the birds moved from one that fell because half the
  # community stopped being infectious. It was computed and thrown away.
  stats[[dd]] <- data.table(day = dd, n_species_day = length(sp_d),
                            n_infectious_day = sum(w > 0), mean_weight = mean(w),
                            total_weight = s_tot,
                            env_top_species = env_top, env_top_share = env_share,
                            dist_q50_km = dq[1], dist_q90_km = dq[2],
                            dist_q99_km = dq[3], area50_km2 = aq[1], area90_km2 = aq[2],
                            area99_km2 = aq[3], n_cells = length(ok),
                            max_reach_km = if (length(ok)) max(d_v[ok]) else NA_real_)
}
stats <- rbindlist(stats)
stats[, `:=`(run_hash = run_hash, n_species = length(species),
             species_hash = hash_of(sort(species)))]
contrib <- rbindlist(contrib)[!is.na(band)]
fwrite(stats, file.path(com_dir, sprintf("community_step1_stats_%s_hsm%s_%02d.csv", fit_id, hsm_set, hsm_month)))
fwrite(dcast(contrib, day + band ~ species, value.var = "p", fill = 0),
       file.path(com_dir, sprintf("community_step1_contribution_%s_hsm%s_%02d.csv", fit_id, hsm_set, hsm_month)))
print(stats)
print(dcast(contrib[, .(p = sum(p)), by = .(day, species)], day ~ species, value.var = "p"))

# ---- figure ---------------------------------------------------------------------------------
land <- vect(eu_file)
start_pts <- vect(as.matrix(cells[, .(lon, lat)]), crs = "EPSG:4326")
win <- ext(trim(com_list[[n_days_run]]))
allv <- unlist(lapply(com_list, function(r) { v <- values(r, mat = FALSE); v[!is.na(v)] }))
lims <- prob_lims(allv)        # fixed floor, see 00_kernel_functions.R

envv <- unlist(lapply(env_list, function(r) { v <- values(r, mat = FALSE); v[!is.na(v)] }))
lims_env <- prob_lims(envv)

map_day <- function(r, dd, lim, fill_name, title, subtitle, option = "magma") {
  ggplot() +
    geom_spatvector(data = crop(land, win), fill = "grey95", colour = "grey70", linewidth = 0.2) +
    geom_spatraster(data = log10(crop(r, win)), maxcell = 4e5) +
    scale_fill_prob(lim, name = fill_name, option = option) +
    geom_spatvector(data = start_pts, colour = "cyan3", size = 0.1) +
    coord_sf(xlim = c(xmin(win), xmax(win)), ylim = c(ymin(win), ymax(win)), expand = FALSE) +
    labs(title = title, subtitle = subtitle, x = NULL, y = NULL) +
    theme_minimal(base_size = 10) +
    theme(plot.title = element_text(face = "bold"),
          plot.subtitle = element_text(size = 8, colour = "grey30"),
          axis.text = element_text(size = 6))
}

maps <- lapply(seq_len(n_days_run), function(dd) {
  s <- stats[day == dd]
  map_day(com_list[[dd]], dd, lims, prob_fill_name(),
          sprintf("Day %d  ·  %s", dd, format(day_date(dd), "%d %b")),
          # a day on which every species is still incubating has no weighted
          # community and therefore no distance: say so instead of "NA km"
          if (is.na(s$dist_q90_km))
            "every species still incubating - no weighted community yet"
          else
            sprintf("50 %% within %.0f km, 90 %% within %.0f km of the nearest wet cell",
                    s$dist_q50_km, s$dist_q90_km))
})

# envelope: highest per-species probability in the cell (each species surface sums
# to 1), i.e. "could ANY species of the community have reached this cell".
# NB the surfaces being compared spread over very different areas, so away from
# the wetland the maximum is the widest-ranging species almost by construction;
# env_top_species below mostly confirms that, it does not discover it.
maps_env <- lapply(seq_len(n_days_run), function(dd) {
  s <- stats[day == dd]
  map_day(env_list[[dd]], dd, lims_env,
          prob_fill_name(what = "any one species", note = "(the highest of them)"),
          sprintf("Day %d  ·  %s", dd, format(day_date(dd), "%d %b")),
          sprintf("%s sets the value in %.0f %% of cells", s$env_top_species, 100 * s$env_top_share),
          option = "viridis")
})

# Past a handful of species the legend and the stack are unreadable, so the
# smaller contributors are pooled into one "other species" band.
# by MEAN daily share, not the sum over days: a species with a long infectious
# window out-scores a short-windowed one on the sum by window length alone, which
# picks the species that lasted rather than the species that mattered. 11 does the
# same; the two figures disagreed about who the top species were.
top_sp <- contrib[, .(p = sum(p)), by = .(day, species)][, .(p = mean(p)), by = species
                  ][order(-p)]$species
top_sp <- head(top_sp, map_species_max)
contrib[, sp_f := fifelse(species %in% top_sp, species,
                          sprintf("other species (%d)", uniqueN(contrib$species) - length(top_sp)))]
other_lab <- setdiff(unique(contrib$sp_f), top_sp)
contrib_pl <- contrib[, .(p = sum(p)), by = .(day, band, sp_f)]
sp_cols <- c(species_palette(top_sp), stats::setNames("grey75", other_lab))
contrib_pl[, band_f := factor(band, levels = band_lab)]
contrib_pl[, sp_f := factor(sp_f, levels = c(top_sp, other_lab))]
# an ORDERED factor, not sprintf: facetting on the character vector sorts the
# panels alphabetically, so past 9 days it reads Day 1, Day 10, Day 11, Day 2.
# n_days_max is 14, so this is reachable.
contrib_pl[, day_f := factor(day, levels = sort(unique(day)),
                             labels = sprintf("Day %d", sort(unique(day))))]
p_contrib <- ggplot(contrib_pl[p > 0], aes(x = band_f, y = 100 * p, fill = sp_f)) +
  geom_col(width = 0.72) +
  facet_wrap(~ day_f, nrow = 1) +
  scale_fill_manual(values = sp_cols, name = NULL) +
  scale_y_continuous(labels = function(v) paste0(v, " %"), expand = expansion(mult = c(0, 0.08))) +
  labs(title = "Which species carries the virus how far?",
       subtitle = paste0("Share of the community surface per distance band, measured from the nearest wet cell of the outbreak wetland.\n",
                         weight_sentence(wrap = 150)),
       x = NULL, y = NULL) +
  theme_minimal(base_size = 11) +
  theme(panel.grid.major.x = element_blank(), panel.grid.minor = element_blank(),
        axis.text.x = element_text(angle = 45, hjust = 1, size = 8),
        legend.position = "top", legend.text = element_text(face = "italic"),
        strip.text = element_text(face = "bold"),
        plot.title = element_text(face = "bold", size = 12),
        plot.subtitle = element_text(size = 9, colour = "grey30"))

row_lab <- function(txt) wrap_elements(grid::textGrob(txt, rot = 90,
                                                      gp = grid::gpar(fontsize = 10, fontface = "bold")))
row_com <- (row_lab("Community surface\n(where is the virus?)") |
              wrap_plots(maps, nrow = 1, guides = "collect")) + plot_layout(widths = c(0.035, 1))
row_env <- (row_lab("Envelope\n(could it have got here?)") |
              wrap_plots(maps_env, nrow = 1, guides = "collect")) + plot_layout(widths = c(0.035, 1))

p <- wrap_plots(list(row_com, row_env, p_contrib), ncol = 1, heights = c(1, 1, 0.8)) +
  plot_annotation(
    title = sprintf("Community dispersal after a WNV outbreak at %s on %s - step 1 (%d species)",
                    site_name, outbreak_label(), length(species)),
    subtitle = sprintf(paste0("%s\n",
                              "Per species: daily-distance kernel (local movement) x habitat suitability (%s month %02d), the roost chosen among the cells it could reach that night.\n",
                              "Cyan = outbreak wetland (%s). Colour scale shared across days.\n",
                              "Top row: the weighted community surface. Middle row: envelope = the highest single-species probability per cell, ",
                              "so a cell is bright if ANY species could have carried the virus there."),
                       weight_sentence(wrap = 170), hsm_set, hsm_month, wet_source_label(yr)),
    theme = theme(plot.title = element_text(face = "bold", size = 15),
                  plot.subtitle = element_text(size = 10, colour = "grey30")))
png_file <- file.path(com_dir, sprintf("community_step1_%s_hsm%s_%02d.png", fit_id, hsm_set, hsm_month))
ggsave(png_file, p, width = 20, height = 15, dpi = 150, bg = "white")
cat("written:", png_file, "\n")
