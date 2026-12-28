### E4Warning
### Spillover
### 12 - Presentation figures of a finished run
### Authors: Anne K Scharf
###
### Summary:
###   05-10 each draw a working figure beside their own output: every day, every
###   panel, every diagnostic. Those are for checking a run. This script draws the
###   RESULT of a finished run, for a report, a slide or a collaborator, as four
###   standalone figures, each answering one question in the title:
###
###     fig 1  Where could the virus be?        map of the community surface on a
###                                             few chosen days, with the 50 % and
###                                             90 % containment outlines, the
###                                             towns and a scale bar
###     fig 2  How fast does it move out?       distance from the wetland per day,
###                                             community against the species, and
###                                             how many species are infectious
###     fig 3  Which species carries it how far? contribution per distance band and
###                                             the reach ranking on the last day
###     fig 4  When does it reach a town?       probability in urban / suburban
###                                             cells per day, the first day each
###                                             level is crossed, the towns that
###                                             hold the most probability, and how
###                                             many people live there
###
###   Nothing is computed here that 07-10 did not already compute: this script
###   reads the result tables and the community rasters of ONE run folder and
###   draws them. The only derived quantity is the containment outline of fig 1
###   (the smallest set of cells holding 50 % / 90 % of the day's probability),
###   which is the map form of the dist_q50 / dist_q90 columns of 09.
###
###   Every figure carries the same footer: what the surface is (a reachability
###   envelope, not a bird location), that the species weights carry the
###   estimated WNV infection parameters of 01 (imputed, uncalibrated curves),
###   and which community weighting the run used - step1 (epidemiology only) or
###   ap (abundance x prevalence on top, 08). A figure that leaves the project
###   must say so on its face.
###
###   Five things that were got wrong once and must stay right - each is a way a
###   correct number can still mislead a reader:
###     1. A DAY WITH NO INFECTIOUS SPECIES IS NOT A DAY WITH NO VIRUS. Until the
###        first species leaves the latent period the weighted community surface is all
###        zero. Those days are named in the caption, not drawn as a 0 % point,
###        or the figure reads as an arrival on the first live day when the birds
###        were already there and simply could not transmit.
###     2. THE COMMUNITY LINE MOVES WITH MEMBERSHIP. It falls when a wide-ranging
###        species' infectious window ends. fig 2 says so next to the line, and
###        puts the infectious count directly below it on a shared x axis.
###     3. ONE DEFINITION OF "REACHED" PER RUN. The levels in `urban_levels` are
###        read on p_urban, as 10 reads them, and the label says so. Reading them
###        on p_built_any made this script claim a crossing 10 says never happens.
###     4. THE QUANTILES ARE DISTANCES TO THE NEAREST WET CELL, not to a point:
###        the wetland is tens of km across, so "90 % within 3 km" is a collar.
###        Every caption that quotes one says what it is measured from.
###     5. 0 KM IS A RESULT, NOT A MISSING VALUE. A species whose 90 % never
###        leaves the start cells is exactly the high roost-fidelity case the
###        model is about; on a log axis it would silently vanish, so it is drawn
###        on a floor and counted in the caption, as 07 does.
###
###   Input (run folder spillover/results/kernels/{region}/{run_hash}/, 00_settings.R):
###           days/conv_days_stats_{fit}_hsm{set}_{MM}.csv                     (07)
###           community/community_{weights}_{fit}_hsm{set}_{MM}_day{n}.tif         (09)
###           community/community_{weights}_stats_{fit}_hsm{set}_{MM}.csv          (09)
###           community/community_{weights}_contribution_{fit}_hsm{set}_{MM}.csv   (09)
###           urban/urban_arrival_{fit}_{src}_{weights}.csv, urban_patches_...csv (10, optional)
###           spillover/results/urban/{region}/urban_mask_{src}_{classes}.tif     (10, optional)
###           spillover/results/layers/{region}/ramsar_wet*_{source}{year}_cells.csv (03)
###   Output: {run folder}/figures/fig{1-4}_*_{fit}_hsm{set}_{MM}_{weights}.png
###
###   Figures whose input is missing are skipped with a message, so the script
###   runs on a part-finished run (fig 4 needs 10, the rest need 07 and 09).
###
### HPC: No - it reads a handful of tables and the community rasters of one run.
###
### Run from the project folder (e4w), after 09 (and 10 for fig 4):
###   Rscript spillover/scripts/12_result_figures.R 2020
###   Rscript spillover/scripts/12_result_figures.R 2020 --days=2,3,4 --site=Donana
###   (--days= must name days the run actually has: 1-5 since 2026-12-22. Day 1 is
###    always empty and day 2 nearly so - every species is still latent then)
###   --named=N how many species to name in figure 3; --weights= which community

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
  library(terra)
  library(tidyterra)
})

# the year is the first plain argument (the LAND-COVER year, not the outbreak
# date - that is `date` in the site's entry); --site=, --date=, --days= are skipped
.args_all <- commandArgs(trailingOnly = TRUE)
args <- grep(pattern = "^--", x = .args_all, value = TRUE, invert = TRUE)
yr <- if (length(args) >= 1) as.integer(args[1]) else 2020L

arg_val <- function(name, default) {
  a <- grep(pattern = sprintf("^--%s=", name), x = .args_all, value = TRUE)
  if (!length(a)) return(default)
  sub(pattern = sprintf("^--%s=", name), replacement = "", x = a[1])
}

# month names on a figure must not follow the machine's locale: a figure made on
# a German-locale server would read "15 Juli 2025" and one made next door
# "15 July 2025", for the same run.
invisible(suppressWarnings(Sys.setlocale("LC_TIME", "C")))

# Which run folder this step writes into: see "ONE RUN = ONE FOLDER" in
# 00_settings.R. "attach" = join the newest run with these settings (--run=ID to pick another)
run_role <- "attach"
run_needs <- c("community")   # the run must already hold this
source(file.path("spillover", "scripts", "00_settings.R"))
# one line in the run folder's run_log.csv: what made it, when, with which
# arguments (00_settings.R, "ONE RUN = ONE FOLDER")
log_run_step("12_result_figures.R")
source(file.path("spillover", "scripts", "00_kernel_functions.R"))

# which days get a map in fig 1. Default: three days spread over the run, chosen
# among the days the community surface is not empty (with use_epi the first days
# are blank - every species is still latent, so the weighted sum is zero).
map_days_arg <- arg_val(name = "days", default = "")
# how many species are named in colour; the rest are pooled or drawn grey
n_named      <- as.integer(arg_val(name = "named", default = map_species_max))
if (is.na(n_named) || n_named < 1)
  stop("--named= must be a whole number of species >= 1")

fig_dir <- file.path(run_dir, "figures")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)

#-------------------------------------------------------------------------------
# 1. the result tables of this run

sp_file_stats <- file.path(days_dir, sprintf("conv_days_stats_%s_hsm%s_%02d.csv",
                                             fit_id, hsm_set, hsm_month))
wtag <- weight_tag()                             # which weighting this run was built with
com_file_stats <- file.path(com_dir, sprintf("community_%s_stats_%s_hsm%s_%02d.csv",
                                             wtag, fit_id, hsm_set, hsm_month))
con_file_stats <- file.path(com_dir, sprintf("community_%s_contribution_%s_hsm%s_%02d.csv",
                                             wtag, fit_id, hsm_set, hsm_month))
for (f in c(sp_file_stats, com_file_stats))
  if (!file.exists(f)) stop("missing ", f, " - run 07 and 09 first")

st  <- fread(sp_file_stats)                      # one row per species and day (07)
com <- fread(com_file_stats)                     # one row per day (09)
# the species that actually ran, not the 99 that 00_settings.R lists
run_species <- sort(unique(st$species))
n_sp        <- length(run_species)
n_days_run  <- max(com$day)
site_name   <- if ("start_site" %in% names(st)) st$start_site[1] else "the outbreak site"
cat(sprintf("run %s: %d species, %d days, site %s\n",
            run_id, n_sp, n_days_run, site_name))

com_file <- function(dd) file.path(com_dir, sprintf("community_%s_%s_hsm%s_%02d_day%d.tif",
                                                    wtag, fit_id, hsm_set, hsm_month, dd))
# the same tag 10 writes the urban files and the urban mask with, so the two
# scripts always look for the same files
src_tag <- urban_src_tag()

# the footer every figure carries
foot <- paste0(
  "What this is: a REACHABILITY envelope - how far the birds could have carried the virus, not where a bird is. ",
  "The fitted kernels are excursion distances from the night roost.\n",
  # one sentence, from 00_kernel_functions.R, so that 09, 10, 11 and 12 cannot
  # drift apart about how the species were weighted - which they had: three of
  # them printed "each species counts equally" on an epi-weighted run
  weight_sentence(), "\n",
  sprintf("Run %s - kernel fit %s, %s, habitat suitability %s month %02d, start cells %s. Day 1 = %s.",
          # the folder name, not the settings hash: a figure must say which run
          # it came from, and since 2026-12-23 that is a folder per run
          run_id, fit_id, tail_rule_label(), hsm_set, hsm_month, wet_source_label(yr),
          format(day_date(1), "%d %B %Y")))

theme_fig <- function(base = 12) {
  theme_minimal(base_size = base) +
    theme(panel.grid.minor = element_blank(),
          plot.title = element_text(face = "bold", size = base + 1),
          plot.subtitle = element_text(size = base - 2.5, colour = "grey30"))
}
anno <- function(title, subtitle) {
  plot_annotation(title = title, subtitle = subtitle, caption = foot,
                  theme = theme(plot.title = element_text(face = "bold", size = 17),
                                plot.subtitle = element_text(size = 11, colour = "grey25"),
                                plot.caption = element_text(size = 8.5, colour = "grey45",
                                                            hjust = 0, lineheight = 1.2)))
}

#-------------------------------------------------------------------------------
# 2. fig 1 - where could the virus be?

# The days the community surface is not empty. With use_epi, day 1..k is zero
# everywhere because every species is still latent (weight 0), and 09 writes
# an all-zero raster with NA statistics for those days.
live_days <- com[!is.na(dist_q90_km) & n_cells > 0]$day
map_days <- if (nzchar(map_days_arg)) {
  d <- sort(unique(as.integer(strsplit(x = map_days_arg, split = ",")[[1]])))
  if (anyNA(d)) stop("--days= must be whole numbers separated by commas: ", map_days_arg)
  bad <- setdiff(d, seq_len(n_days_run))
  if (length(bad)) stop("--days= asks for day(s) outside the run (1-", n_days_run, "): ",
                        paste(bad, collapse = ", "))
  d
} else if (length(live_days) >= 3) {
  unique(live_days[round(seq(from = 1, to = length(live_days), length.out = 3))])
} else live_days

p1 <- if (!length(map_days)) {
  message("no day with a non-empty community surface - fig 1 skipped")
  NULL
} else if (!length(intersect(map_days, live_days))) {
  # every requested day is still inside the latent period: there is no
  # surface to put a window, a colour scale or an outline on
  message("fig 1 skipped: on day(s) ", paste(map_days, collapse = ", "),
          " every species is still latent, so the community surface is empty.",
          if (length(live_days))
            paste0(" Days with a surface: ", paste(live_days, collapse = ", "), ".") else "")
  NULL
} else if (any(!file.exists(vapply(X = map_days, FUN = com_file, FUN.VALUE = "")))) {
  miss <- vapply(X = map_days, FUN = com_file, FUN.VALUE = "")
  message("missing community rasters - fig 1 skipped: ",
          paste(miss[!file.exists(miss)], collapse = ", "))
  NULL
} else {
  land  <- vect(eu_file)
  cells <- fread(file.path(out_dir, sprintf("ramsar_wet%s_%s_cells.csv",
                                            wet_min_share_pct, wet_tag(yr))))
  cells <- select_site(cells = cells, id = site_id, pattern = site_pattern)
  start_pts <- vect(as.matrix(cells[, .(lon, lat)]), crs = "EPSG:4326")
  # how big the start-cell set itself is: the quantiles of 07/09 are distances to
  # the NEAREST start cell, so "90 % within 3 km" means a 3 km collar around a
  # wetland of this size, not 3 km from a point
  site_span_km <- max(
    (max(cells$lon) - min(cells$lon)) * (pi / 180) * R_earth_km *
      cos(mean(cells$lat) * pi / 180),
    (max(cells$lat) - min(cells$lat)) * (pi / 180) * R_earth_km)

  # the towns, if 10 has built the mask; urban and suburban together, as 10 draws them
  mask_file <- urban_mask_file()
  urb_poly <- if (file.exists(mask_file))
    as.polygons(classify(rast(mask_file), cbind(c(1, 2, 3), c(1, 1, NA)), others = NA),
                dissolve = TRUE) else NULL

  # The smallest set of cells holding `q` of the day's probability (a highest-
  # density region). This is the map form of the dist_q50 / dist_q90 columns of
  # 09: those measure the same mass along a distance from the wetland, this one
  # keeps the shape. Cells are ranked by probability, not by distance, so the
  # outline follows the habitat and is not a circle.
  # `total` is the mass the share q is taken OF. When the raster passed in has
  # been cropped to the panel, the day's full sum must be passed as well, or the
  # outline silently becomes "50 % of what is on screen" instead of "50 % of the
  # day" - about 1-4 % out on this run, more on a tighter window.
  hdr_poly <- function(r, q, total = NULL) {
    v <- values(r, mat = FALSE)
    ok <- !is.na(v) & v > 0
    if (!any(ok)) return(NULL)
    s  <- sort(v[ok], decreasing = TRUE)
    tot <- if (is.null(total)) sum(s) else total
    cs <- cumsum(s) / tot
    i  <- which(cs >= q)[1]
    if (is.na(i)) return(NULL)        # the window does not hold q of the day
    thr <- s[i]
    m <- r >= thr
    m[m < 1] <- NA
    p <- as.polygons(m, dissolve = TRUE)
    if (!nrow(p)) NULL else p
  }

  # one window for every panel, so the days are comparable: the extent of the
  # last mapped day that HAS a surface, 99 % region, padded. A day on which every
  # species is still latent is an all-NA raster: trim() errors on it and
  # hdr_poly() returns NULL, so such a day must never set the window.
  win_day <- max(intersect(map_days, live_days))
  win_r   <- rast(com_file(win_day))
  win_p   <- hdr_poly(r = win_r, q = 0.99)
  win     <- if (is.null(win_p)) ext(trim(win_r)) else ext(win_p)
  pad     <- 0.08 * max(xmax(win) - xmin(win), ymax(win) - ymin(win))
  win     <- ext(xmin(win) - pad, xmax(win) + pad, ymin(win) - pad, ymax(win) + pad)
  win     <- intersect(win, ext(win_r))

  # How much of the day's probability the window actually holds. The surfaces
  # run far wider than any readable panel, so the figure must say what it cut:
  # without this the raster simply runs off the edge in full colour.
  mass_in <- vapply(intersect(map_days, live_days), function(dd) {
    r <- rast(com_file(dd))
    tot <- global(r, fun = "sum", na.rm = TRUE)[1, 1]
    sum(values(crop(r, win), mat = FALSE), na.rm = TRUE) / tot
  }, numeric(1))

  # shared colour scale over the mapped days only. The bottom of the scale is
  # fixed (prob_floor_log10, 00_kernel_functions.R), so only the top is read
  # from the data and the days stay comparable by colour.
  allv <- unlist(lapply(intersect(map_days, live_days), function(dd) {
    v <- values(crop(rast(com_file(dd)), win), mat = FALSE); v[!is.na(v) & v > 0]
  }))
  lims <- prob_lims(allv)

  # scale bar: a round number of km at the middle of the window, drawn in degrees
  lat_mid <- (ymin(win) + ymax(win)) / 2
  km_per_deg <- (pi / 180) * R_earth_km * cos(lat_mid * pi / 180)
  span_km <- (xmax(win) - xmin(win)) * km_per_deg
  bar_km  <- c(1, 2, 5, 10, 20, 50, 100, 200, 500)
  bar_km  <- bar_km[which.min(abs(bar_km - span_km / 4))]
  bar_deg <- bar_km / km_per_deg
  bar_x0  <- xmin(win) + 0.06 * (xmax(win) - xmin(win))
  bar_y   <- ymin(win) + 0.06 * (ymax(win) - ymin(win))

  map_one <- function(dd) {
    r_full <- rast(com_file(dd))
    tot <- global(r_full, fun = "sum", na.rm = TRUE)[1, 1]
    r <- crop(r_full, win)
    s <- com[day == dd]
    h50 <- if (is.finite(tot) && tot > 0) hdr_poly(r = r, q = 0.50, total = tot) else NULL
    h90 <- if (is.finite(tot) && tot > 0) hdr_poly(r = r, q = 0.90, total = tot) else NULL
    g <- ggplot() +
      geom_spatvector(data = crop(land, win), fill = "grey96", colour = "grey70",
                      linewidth = 0.2) +
      geom_spatraster(data = log10(r), maxcell = 4e5) +
      scale_fill_prob(lims)
    if (!is.null(urb_poly))
      g <- g + geom_spatvector(data = crop(urb_poly, win), fill = NA,
                               colour = "#1b64be", linewidth = 0.3)
    if (!is.null(h90))
      g <- g + geom_spatvector(data = h90, fill = NA, colour = "grey25",
                               linewidth = 0.4, linetype = "dashed")
    if (!is.null(h50))
      g <- g + geom_spatvector(data = h50, fill = NA, colour = "grey10", linewidth = 0.5)
    g +
      geom_spatvector(data = start_pts, colour = "cyan3", size = 0.15) +
      annotate("segment", x = bar_x0, xend = bar_x0 + bar_deg, y = bar_y, yend = bar_y,
               linewidth = 0.9, colour = "grey15") +
      annotate("text", x = bar_x0 + bar_deg / 2, y = bar_y, label = paste(bar_km, "km"),
               vjust = -0.6, size = 3, colour = "grey15") +
      coord_sf(xlim = c(xmin(win), xmax(win)), ylim = c(ymin(win), ymax(win)),
               expand = FALSE) +
      labs(title = sprintf("Day %d  ·  %s", dd, format(day_date(dd), "%d %B")),
           # a day before the first species turns infectious has no statistics:
           # say why instead of printing "within NA km"
           subtitle = if (is.na(s$dist_q90_km))
             sprintf("no species is infectious yet (%d still latent) - the weighted community surface is empty",
                     s$n_species_day) else
             sprintf("50 %% within %.0f km of the wetland edge, 90 %% within %.0f km  ·  %d of %d species infectious",
                     s$dist_q50_km, s$dist_q90_km, s$n_infectious_day, s$n_species_day),
           x = NULL, y = NULL) +
      theme_fig(11) +
      theme(axis.text = element_text(size = 6.5))
  }

  skipped <- setdiff(seq_len(n_days_run), union(live_days, map_days))
  wrap_plots(lapply(map_days, map_one), nrow = 1, guides = "collect") +
    anno(sprintf("Where could the virus be? Outbreak at %s on %s",
                 site_name, outbreak_label()),
         paste0(sprintf("Community surface of %d species. Solid outline = the smallest area holding 50 %% of the day's probability, dashed = 90 %%.\n", n_sp),
                sprintf("Distances are measured to the NEAREST WET CELL, not to a point: the wetland is itself about %.0f km across. The map is cut to the area shown, which holds %s of the probability; the surface reaches %.0f km on the last day.\n",
                        site_span_km,
                        paste(sprintf("%.1f %%", 100 * range(mass_in)), collapse = " to "),
                        max(com$max_reach_km, na.rm = TRUE)),
                sprintf("Cyan = the outbreak wetland, blue = towns (%s).",
                        if (urban_source == "ghsl") "GHS-SMOD urban centres and clusters" else
                          sprintf("Esri built patches >= %g km²", suburb_min_km2)),
                if (length(skipped))
                  sprintf("\nDay %s not shown: every species is still latent, so the weighted community surface is empty.",
                          paste(skipped, collapse = ", ")) else ""))
}

#-------------------------------------------------------------------------------
# 2b. the species named in colour, and their colours
#
# ONE set of named species and ONE palette for every figure of the set: a species
# must not be blue in fig 2 and orange in fig 3. The set is chosen by how much of
# the community surface the species carries (the contribution table of 09), which
# is the quantity the figures are about; without that table it falls back to the
# reach. Every other species is drawn grey or pooled into "other species".

con <- if (file.exists(con_file_stats)) {
  x <- melt(fread(con_file_stats), id.vars = c("day", "band"),
            variable.name = "species", value.name = "p", variable.factor = FALSE)
  x <- x[p > 0]
  if (nrow(x)) x else NULL
} else {
  message("no contribution table from 09: ", con_file_stats)
  NULL
}

# each species at the end of ITS own window, so a short infectious window is not
# read as a short reach
sp_last  <- st[, .SD[day == max(day)], by = species]
# mean over the days the species is actually in the community, not the sum:
# each day's shares add to 1 across species, so a species with a longer window
# (5 days against 4, under the estimated parameters) would otherwise out-score a
# shorter one by window length alone rather than by what it carries.
named_sp <- if (!is.null(con))
  head(x = con[, .(p = sum(p)), by = .(day, species)][, .(p = mean(p)), by = species
                ][order(-p)]$species, n = n_named) else
  head(x = sp_last[order(-dist_q90_km)]$species, n = n_named)
sp_cols  <- species_palette(named_sp)

#-------------------------------------------------------------------------------
# 3. fig 2 - how fast does it move out?

# community distance quantiles per day, long
com_long <- melt(com[, .(day, dist_q50_km, dist_q90_km, dist_q99_km)],
                 id.vars = "day", variable.name = "q", value.name = "km")
com_long[, q := factor(q, levels = c("dist_q50_km", "dist_q90_km", "dist_q99_km"),
                       labels = c("50 % of the probability", "90 %", "99 % (the front)"))]
com_long <- com_long[is.finite(km)]

# A distance of 0 km is a real result - 90 % of the mass never left the start
# cells - and it is exactly what the high roost-fidelity species do. log10(0) is
# undefined, so ggplot would drop those points silently and the species would
# vanish from its own figure. 07 solves this by drawing them on a floor and
# saying so in the caption; the same floor and the same sentence are used here.
km_floor <- 0.5
com_long[, km_plot := pmax(km, km_floor)]
st_pl <- copy(st)[is.finite(dist_q90_km)]
st_pl[, km_plot := pmax(dist_q90_km, km_floor)]
sp_last_pl <- copy(sp_last)[is.finite(dist_q90_km)]
sp_last_pl[, km_plot := pmax(dist_q90_km, km_floor)]
n_floored <- uniqueN(st_pl[dist_q90_km < km_floor]$species)

p_far <- ggplot() +
  geom_line(data = st_pl[!species %in% named_sp], aes(x = day, y = km_plot, group = species),
            colour = "grey82", linewidth = 0.35) +
  geom_line(data = st_pl[species %in% named_sp],
            aes(x = day, y = km_plot, colour = species), linewidth = 0.6, alpha = 0.85) +
  geom_line(data = com_long, aes(x = day, y = km_plot, linetype = q), linewidth = 1.1,
            colour = "grey10") +
  ggrepel::geom_text_repel(
    data = sp_last_pl[species %in% named_sp],
    aes(x = day, y = km_plot, label = species, colour = species),
    size = 3, fontface = "italic", show.legend = FALSE, direction = "y",
    hjust = 0, nudge_x = 0.12, segment.size = 0.25, segment.colour = "grey70",
    min.segment.length = 0, box.padding = 0.12) +
  scale_colour_manual(values = sp_cols, guide = "none") +
  scale_linetype_manual(values = c("dotted", "solid", "dashed"), name = "community surface") +
  scale_x_continuous(breaks = seq_len(n_days_run), expand = expansion(mult = c(0.03, 0.26))) +
  scale_y_log10(labels = scales::label_comma(suffix = " km")) +
  labs(title = "How far from the wetland?",
       subtitle = paste0(
         "Black = the community surface. Thin lines = one species each (its own 90 % distance), ",
         "coloured = the species that carry most of the community surface.\n",
         "READ THE BLACK LINE WITH THE PANEL BELOW: the community is the sum over the species that are\n",
         "INFECTIOUS that day, so it falls when a wide-ranging species' window ends - a change of membership,\nnot birds flying back. ",
         "Log scale. A species line stops at the end of its own infectious window.",
         if (n_floored) sprintf(" %d species never move 90 %% of their mass off the start cells; they are drawn on the %.1f km floor.",
                                n_floored, km_floor) else ""),
       x = "day", y = sprintf("distance to the nearest wet cell of %s", site_name)) +
  theme_fig() +
  theme(legend.position = "top")

# how many species are infectious on each day - the epidemiology layer made visible
p_inf <- if (!use_epi) NULL else
  ggplot(com, aes(x = day)) +
    geom_col(aes(y = n_species_day), fill = "grey85", width = 0.72) +
    geom_col(aes(y = n_infectious_day), fill = "#b7791f", width = 0.72) +
    # the number labels the ORANGE bar, so it is placed on the orange bar; at the
    # top of the grey one it reads as the total
    geom_text(aes(y = n_infectious_day, label = n_infectious_day), vjust = -0.4,
              size = 3.2, colour = "grey25") +
    scale_x_continuous(breaks = seq_len(n_days_run)) +
    scale_y_continuous(breaks = function(l) unique(floor(pretty(l))),
                       expand = expansion(mult = c(0, 0.14))) +
    labs(title = "How many species can pass the virus on?",
         subtitle = paste0("Orange = infectious (weight > 0), grey = still being carried but latent. ",
                           "A bird keeps flying while it is latent,\nso it becomes infectious where it has got to, not back at the wetland. ",
                           "Windows from the estimated WNV infection parameters (01); the curves are uncalibrated."),
         x = "day", y = "species") +
    theme_fig() +
    theme(panel.grid.major.x = element_blank())

# How well the modelled roost chain matched the tracking data, from the same
# table (07 writes ratio_q90 = modelled / observed roost displacement). A figure
# that states "90 % within N km" six times must also state how good that N is;
# the full picture is panel 2 of 11_run_summary.R.
val <- st[is.finite(ratio_q90)]
val_txt <- if (!nrow(val)) "The run carries no comparison with the tracking data (no ratio_q90 in the 07 table)." else
  sprintf(paste0("Check against the tracking data: on %.0f %% of species-days the modelled roost chain is within a factor\n",
                 "of 2 of that species' OBSERVED roost displacement (median ratio %.2f, 1.0 = agreement). ",
                 "The full comparison is panel 2 of the run summary (11)."),
          100 * mean(val$ratio_q90 >= 0.5 & val$ratio_q90 <= 2),
          median(val$ratio_q90))

p2 <- wrap_plots(Filter(Negate(is.null), list(p_far, p_inf)), ncol = 1,
                 heights = c(1, 0.62)) +
  anno(sprintf("How fast does it move out of %s?", site_name),
       paste0(sprintf("Every one of the %d species in the run, over %d days.\n", n_sp, n_days_run),
              val_txt))

#-------------------------------------------------------------------------------
# 4. fig 3 - which species carries it how far?

n_rank <- 0L     # species in the ranking panel; sets the height of fig 3
p3 <- if (is.null(con)) {
  message("no contribution table from 09 - fig 3 skipped")
  NULL
} else {
  {
    # the bands of 09, in order, keeping only the ones this run reached
    band_lab <- c("0-1 km", "1-10 km", "10-50 km", "50-100 km", "100-500 km", "> 500 km")
    band_lab <- band_lab[band_lab %in% unique(con$band)]
    # past a handful the stack is unreadable, so the small contributors are pooled
    top_sp <- intersect(named_sp, unique(con$species))
    n_other <- uniqueN(con$species) - length(top_sp)
    other_lab <- sprintf("other species (%d)", n_other)
    con[, sp_f := fifelse(species %in% top_sp, species, other_lab)]
    con_pl <- con[, .(p = sum(p)), by = .(day, band, sp_f)]
    con_pl[, band_f := factor(band, levels = band_lab)]
    con_pl[, sp_f := factor(sp_f, levels = c(top_sp, if (n_other > 0) other_lab))]
    cols <- c(sp_cols[top_sp],
              if (n_other > 0) stats::setNames("grey75", other_lab))

    # the same days as the maps of fig 1, so the two figures can be read together;
    # if those days carry no contribution, fall back to the days that do
    band_days <- intersect(map_days, unique(con_pl$day))
    if (!length(band_days)) band_days <- sort(unique(con_pl$day))
    # sprintf() inside facet_wrap() would make a character vector, which ggplot
    # orders alphabetically: "Day 10" would come before "Day 3" and fig 3 would
    # disagree with fig 1 about which panel is which day.
    con_pl[, day_f := factor(day, levels = sort(unique(day)),
                             labels = sprintf("Day %d", sort(unique(day))))]
    p_band <- ggplot(con_pl[day %in% band_days], aes(x = band_f, y = 100 * p, fill = sp_f)) +
      geom_col(width = 0.72) +
      facet_wrap(~ day_f, nrow = 1, drop = TRUE) +
      scale_fill_manual(values = cols, name = NULL) +
      scale_y_continuous(labels = function(v) paste0(v, " %"),
                         expand = expansion(mult = c(0, 0.08))) +
      labs(title = "Where in the landscape does each species put the virus?",
           subtitle = "Share of the community surface per distance band, measured to the nearest wet cell of the wetland (not to a point)",
           x = NULL, y = NULL) +
      theme_fig() +
      theme(panel.grid.major.x = element_blank(),
            axis.text.x = element_text(angle = 45, hjust = 1, size = 8),
            legend.position = "top", legend.text = element_text(face = "italic"),
            strip.text = element_text(face = "bold"))

    # the reach ranking: each species at the end of ITS window, so species with a
    # short infectious window are not penalised for stopping early
    rank_dt <- head(sp_last[order(-dist_q90_km)], 15)
    # with a handful of species the ranking panel must not get the same height
    # as with fifteen, or two lollipops are stretched over half a page
    n_rank <- nrow(rank_dt)
    rank_dt[, lab := sprintf("%s  (day %d)", species, day)]
    p_rank <- ggplot(rank_dt, aes(x = reorder(lab, dist_q90_km), y = dist_q90_km)) +
      geom_segment(aes(xend = reorder(lab, dist_q90_km), y = 0, yend = dist_q90_km),
                   colour = "grey75") +
      geom_point(aes(colour = species), size = 3, show.legend = FALSE) +
      scale_colour_manual(values = c(sp_cols,
                                     stats::setNames(rep("grey45", nrow(rank_dt)),
                                                     rank_dt$species))[rank_dt$species],
                          guide = "none") +
      coord_flip() +
      scale_y_continuous(labels = scales::label_comma(suffix = " km"),
                         expand = expansion(mult = c(0, 0.12))) +
      labs(title = if (n_rank == n_sp) "How far did each species get?" else
                   sprintf("The %d widest-ranging of the %d species", n_rank, n_sp),
           subtitle = if (use_epi)
             "90 % distance on that species' last modelled day - the end of its own infectious window where the epidemiology table has one, otherwise the run length" else
             "90 % distance on the last day of the run",
           x = NULL, y = NULL) +
      theme_fig() +
      theme(panel.grid.major.y = element_blank(),
            axis.text.y = element_text(size = 8.5, face = "italic"))

    wrap_plots(list(p_band, p_rank), ncol = 1,
               heights = c(1, max(0.3, min(1, 0.07 * n_rank)))) +
      anno("Which species carries the virus how far?",
           sprintf("%d species, each counted by its weight on the day - the footer says how the species were weighted in this run.", n_sp))
  }
}

#-------------------------------------------------------------------------------
# 5. fig 4 - when does it reach a town? (needs 10)

urb_file <- file.path(arr_dir, sprintf("urban_arrival_%s_%s_%s.csv", fit_id, src_tag, wtag))
pat_file <- file.path(arr_dir, sprintf("urban_patches_%s_%s_%s.csv", fit_id, src_tag, wtag))

n_pat <- 0L     # towns in the ranking panel; sets the height of fig 4
p4 <- if (!file.exists(urb_file)) {
  message("no urban table (10 has not run) - fig 4 skipped: ", urb_file)
  NULL
} else {
  arr <- fread(urb_file)
  # On a day when every species is still latent the community surface is
  # all-zero, so 10 writes p_urban = p_built_any = 0. That 0 means "there is no
  # weighted community yet", NOT "the birds are not in towns" - the species
  # themselves are already in built-up cells on day 1. Drawing it as a point at
  # 0 % reads as an arrival on the first live day, which would be wrong: the
  # birds were there all along and simply could not transmit. Those days are
  # dropped from the community line and named in the caption instead.
  arr[, live := day %in% live_days]
  com_arr <- arr[who == "community"]

  # The first day the community crosses each level in `urban_levels`. 10 defines
  # those levels on p_urban (SMOD 30, the urban CENTRE), and reports the same
  # first days from the same column - computing them from p_built_any here would
  # make two scripts of one run disagree about when a town was reached, and
  # would have claimed a 1 % crossing that 10 says never happens.
  # P(urban) is NOT monotone: when a species with a lot of urban probability
  # stops being infectious it leaves the community, and the share drops back
  # under a level it had already crossed. "Reached on day 3" alone reads as an
  # arrival that holds, so the last day above the level travels with the first
  # and the label says when it was lost again.
  cross <- rbindlist(lapply(urban_levels, function(lv) {
    d <- com_arr[is.finite(p_urban) & live & p_urban >= lv]$day
    data.table(level = lv,
               day      = if (length(d)) min(d) else NA_integer_,
               last_day = if (length(d)) max(d) else NA_integer_,
               held     = length(d) > 0 && max(d) == max(com_arr[live == TRUE]$day))
  }))

  # the two measures drawn are the two the crossings above are computed from:
  # p_built_any (urban + suburban, the line the "reached" levels refer to) and
  # p_urban alone. Plotting p_suburban instead would put the annotation on a
  # level no drawn line can cross.
  pl <- melt(arr, id.vars = c("day", "who", "live"),
             measure.vars = c("p_built_any", "p_urban"),
             variable.name = "zone", value.name = "p")
  pl[, zone := factor(zone, levels = c("p_built_any", "p_urban"),
                      labels = c("urban centre + cluster/suburb", "urban centre only"))]
  # the species lines are real on every day; only the community has dead days
  pl <- pl[who != "community" | live]

  p_arr <- ggplot() +
    geom_hline(data = cross[!is.na(day)], aes(yintercept = 100 * level),
               colour = "grey85", linewidth = 0.4) +
    # one grey line per species, for the SAME measure the levels are read on, so
    # the background is not two indistinguishable sets of lines (at ~99 species
    # that would be ~200 of them)
    geom_line(data = pl[who != "community" & zone == "urban centre only"],
              aes(x = day, y = 100 * p, group = who),
              colour = "grey85", linewidth = 0.3) +
    geom_line(data = pl[who == "community"],
              aes(x = day, y = 100 * p, linetype = zone),
              colour = "#b7791f", linewidth = 1.1) +
    geom_point(data = pl[who == "community"],
               aes(x = day, y = 100 * p), colour = "#b7791f", size = 1.8) +
    geom_text(data = cross[!is.na(day)],
              aes(x = day, y = 100 * level,
                  label = fifelse(held,
                                  sprintf("urban centre reaches %g %% on day %d", 100 * level, day),
                                  sprintf("urban centre reaches %g %% on day %d, back below it after day %d",
                                          100 * level, day, last_day))),
              hjust = -0.04, vjust = -0.6, size = 3, colour = "grey35") +
    scale_x_continuous(breaks = seq_len(n_days_run), expand = expansion(mult = c(0.03, 0.1))) +
    scale_y_continuous(labels = function(v) paste0(v, " %")) +
    scale_linetype_manual(values = c("solid", "dashed"), name = NULL) +
    labs(title = "How much of the probability sits in a town?",
         subtitle = paste0(
           "Orange = the community surface, grey = one line per species (urban centre only). ",
           "There is no arrival DATE: the model gives\na probability, so the level that counts as \"reached\" has to be stated. ",
           "The levels are read on the URBAN CENTRE line, as 10 does.\n",
           if (length(setdiff(seq_len(n_days_run), live_days)))
             sprintf("Day %s carry no community line: every species is still latent. The species are already in built-up cells on those days - they just cannot transmit yet.",
                     paste(setdiff(seq_len(n_days_run), live_days), collapse = ", ")) else ""),
         x = "day", y = NULL) +
    theme_fig() +
    theme(legend.position = "top")

  p_pat <- if (!file.exists(pat_file)) {
    message("no patch table from 10 - the town ranking is left out of fig 4")
    NULL
  } else {
    pat <- fread(pat_file)
    pat_day <- max(pat$day)
    pt  <- pat[day == pat_day][order(-p)][seq_len(min(10, .N))]
    n_pat <- nrow(pt)
    pt[, lab := sprintf("%.2f°%s %.2f°N  ·  %.0f km  ·  %s people",
                        abs(lon), ifelse(lon < 0, "W", "E"), lat, dist_km,
                        format(round(people, -2), big.mark = " ", scientific = FALSE))]
    ggplot(pt, aes(x = reorder(lab, p), y = 100 * p)) +
      geom_segment(aes(xend = reorder(lab, p), y = 0, yend = 100 * p), colour = "grey75") +
      geom_point(size = 3, colour = "#1b64be") +
      coord_flip() +
      scale_y_continuous(labels = function(v) paste0(v, " %"),
                         expand = expansion(mult = c(0, 0.18))) +
      labs(title = sprintf("Which towns hold the most probability on day %d?", pat_day),
           subtitle = sprintf(paste0("Share of the whole community surface per connected urban / suburban patch, with its distance from the wetland.\n",
                                     "On day %d the community is the %d species infectious that day, so this is %s map, not the whole run's."),
                              pat_day, com[day == pat_day]$n_infectious_day,
                              if (com[day == pat_day]$n_infectious_day == 1L) "that one species'" else "their"),
           x = NULL, y = NULL) +
      theme_fig() +
      theme(panel.grid.major.y = element_blank(),
            axis.text.y = element_text(size = 8))
  }

  # `dist_nearest_urban_km` of 10 is NOT a static geography: it is the nearest
  # URBAN CENTRE cell the surface of that row has actually reached on that day.
  # Quoting it as "the nearest town is N km away" contradicted the panel below,
  # which ranks urban AND suburban patches and so lists one at 0 km. The closest
  # the community gets is a statement about the run and is reported as such.
  # suppressWarnings: an empty vector is the real answer "the community never
  # reaches an urban centre", and the is.finite() test below handles the Inf
  near <- suppressWarnings(
    min(com_arr[live & is.finite(dist_nearest_urban_km)]$dist_nearest_urban_km))
  wrap_plots(Filter(Negate(is.null), list(p_arr, p_pat)), ncol = 1,
             heights = c(1, max(0.35, min(1, 0.1 * n_pat)))) +
    anno("When does the virus reach a town?",
         paste0(sprintf("Outbreak at %s on %s. %s\n", site_name, outbreak_label(),
                        if (is.finite(near))
                          sprintf("The closest URBAN CENTRE the community surface reaches is %.0f km from the wetland;\nthe panel below ranks urban AND SUBURBAN patches, so it can list one nearer.", near) else
                          "The community surface never reaches an urban centre."),
                "A bird in a town is not an outbreak: that also needs a competent mosquito and a susceptible host there.\n",
                "The daily habitat weighting suppresses urban arrival by construction - wetland birds score low in cities."))
}

#-------------------------------------------------------------------------------
# 6. write

figs <- list(
  list(p = p1, file = "fig1_where",    w = 6.2 * max(1, length(map_days)) + 2, h = 8.2),
  list(p = p2, file = "fig2_how_fast", w = 13,  h = if (use_epi) 13 else 8.5),
  list(p = p3, file = "fig3_who",      w = 15,  h = 7.5 + 0.38 * n_rank),
  list(p = p4, file = "fig4_towns",    w = 14,  h = 7.5 + 0.42 * n_pat))

written <- character(0)
for (f in figs) {
  if (is.null(f$p)) next
  # the weighting is in the name too: fig 1-4 of the step-1 community and of the
  # abundance-weighted one are different answers and must not overwrite each other
  png_file <- file.path(fig_dir, sprintf("%s_%s_hsm%s_%02d_%s.png", f$file, fit_id,
                                         hsm_set, hsm_month, wtag))
  ggsave(png_file, f$p, width = f$w, height = f$h, dpi = 150, bg = "white",
         limitsize = FALSE)
  written <- c(written, png_file)
  cat("written:", png_file, "\n")
}
if (!length(written)) stop("no figure could be drawn - run 07, 09 (and 10) first")
cat(sprintf("\n%d figure(s) in %s\n", length(written), fig_dir))

# refresh the index of runs now that this one has its rasters, so
# {site}/runs_index.csv is true without anyone running anything else
write_runs_index()
cat("this run: ", run_dir, "\n", sep = "")
