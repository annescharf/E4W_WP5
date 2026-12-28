### E4Warning
### Spillover
### 11 - Cross-species summary of a finished run
### Authors: Anne K Scharf
###
### Summary:
###   07, 09 and 10 each draw at most `map_species_max` species, because a map
###   panel per species stops being readable past a handful. With a hundred
###   species that leaves most of the run unplotted. This script reads the three
###   result tables instead of the rasters and shows the WHOLE run in three
###   panels:
###
###     1. How far: the reach q90 per day across all species - median, the 25-75 %
###        and 10-90 % bands, and the widest-ranging species named.
###     2. The check: modelled roost chain / observed roost displacement (q90),
###        one point per species and day. 1.0 = the chain reproduces the tracking
###        data. Below 1 the chain is narrower than the birds, above 1 it is wider.
###        This is the panel that says whether a run is trustworthy, and it is the
###        one that a 6-species figure cannot show.
###     3. Where it ends up: probability in built-up area per day - the community
###        surface against the spread of the single species.
###
###   Panel 3 is skipped when 10 has not run (no urban table).
###
###   All three live in the run folder spillover/results/kernels/{region}/{run_hash}/
###   (00_settings.R), so the summary can only mix tables of the same run:
###   Input : days/conv_days_stats_{fit}_hsm{set}_{MM}.csv (07)
###           urban/urban_arrival_{fit}_{src}_{weights}.csv (10, optional)
###   Output: days/run_summary_{fit}_hsm{set}_{MM}_{weights}.png
###
### HPC: No - it reads three CSVs.
###
### Run from the project folder (e4w), after 07 (and 08-10 if you want panel 3):
###   Rscript spillover/scripts/11_run_summary.R 2020

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
})

# the year is the first plain argument (the LAND-COVER year, not the outbreak
# date - that is `date` in the site's entry); --site= and --date= are skipped
args <- grep(pattern = "^--", x = commandArgs(trailingOnly = TRUE),
             value = TRUE, invert = TRUE)
yr <- if (length(args) >= 1) as.integer(args[1]) else 2020L   # same default as 10

# Which run folder this step writes into: see "ONE RUN = ONE FOLDER" in
# 00_settings.R. "attach" = join the newest run with these settings (--run=ID to pick another)
run_role <- "attach"
run_needs <- c("days")   # the run must already hold this
source(file.path("spillover", "scripts", "00_settings.R"))
# one line in the run folder's run_log.csv: what made it, when, with which
# arguments (00_settings.R, "ONE RUN = ONE FOLDER")
log_run_step("11_run_summary.R")
source(file.path("spillover", "scripts", "00_kernel_functions.R"))

#-------------------------------------------------------------------------------
# 1. the per-species day statistics from 07

stats_file <- file.path(days_dir, sprintf("conv_days_stats_%s_hsm%s_%02d.csv",
                                          fit_id, hsm_set, hsm_month))
if (!file.exists(stats_file))
  stop("no statistics from 07: ", stats_file, " - run 07 first")
st <- fread(stats_file)
n_sp <- uniqueN(st$species)
# 07 stamps the site into the table, so this script does not have to re-read the start cells
site_name <- if ("start_site" %in% names(st)) st$start_site[1] else "the outbreak site"
cat("summarising", n_sp, "species over", max(st$day), "days\n")

#-------------------------------------------------------------------------------
# 2. panel 1 - how far, across all species

# A zero distance is a RESULT - a species that kept its roost inside the wetland -
# not a missing value, and it vanishes silently on a log axis. 07 and 12 floor it
# at half a cell and say so, and so does this panel.
km_floor <- 0.5
st_pl <- copy(st)[is.finite(dist_q90_km)]
st_pl[, km_plot := pmax(dist_q90_km, km_floor)]
n_floored <- uniqueN(st_pl[dist_q90_km < km_floor]$species)

qs <- st_pl[, .(q10 = quantile(x = km_plot, probs = 0.10, na.rm = TRUE),
                q25 = quantile(x = km_plot, probs = 0.25, na.rm = TRUE),
                q50 = quantile(x = km_plot, probs = 0.50, na.rm = TRUE),
                q75 = quantile(x = km_plot, probs = 0.75, na.rm = TRUE),
                q90 = quantile(x = km_plot, probs = 0.90, na.rm = TRUE),
                n_day = .N),
            by = day]

# The widest-ranging species on each species' OWN last day, not on the global one:
# with use_epi a species whose infectious window has closed is simply absent from
# the last day, so ranking there picks the longest window rather than the widest
# reach. At Donana it coloured and labelled the mallard at 2.9 km while the
# blackbird at 13.8 km stayed an unlabelled grey line - and the blue line then sat
# below the grey 10-90 % band, which reads as a contradiction.
last_day <- max(st_pl$day)
sp_last  <- st_pl[, .SD[day == max(day)], by = species]
wide_sp  <- head(x = sp_last[order(-dist_q90_km)]$species, n = map_species_max)
wide     <- st_pl[species %in% wide_sp]
sp_cols  <- species_palette(wide_sp)

p_far <- ggplot(qs, aes(x = day)) +
  geom_ribbon(aes(ymin = q10, ymax = q90), fill = "grey80", alpha = 0.6) +
  geom_ribbon(aes(ymin = q25, ymax = q75), fill = "grey60", alpha = 0.6) +
  geom_line(aes(y = q50), linewidth = 1, colour = "grey20") +
  geom_line(data = wide, aes(x = day, y = km_plot, colour = species),
            linewidth = 0.7) +
  # the widest species converge at the end, so plain labels overprint: repel them
  # vertically and keep them on the right. Labelled on each species' own last day,
  # so a species that stops early is still named.
  ggrepel::geom_text_repel(
    data = wide[, .SD[day == max(day)], by = species],
    aes(x = day, y = km_plot, label = species, colour = species),
    size = 2.9, fontface = "italic", show.legend = FALSE,
    direction = "y", hjust = 0, nudge_x = 0.12, segment.size = 0.25,
    segment.colour = "grey70", min.segment.length = 0, box.padding = 0.12) +
  scale_colour_manual(values = sp_cols, guide = "none") +
  scale_x_continuous(breaks = seq_len(last_day),
                     expand = expansion(mult = c(0.04, 0.28))) +
  scale_y_log10(labels = scales::label_comma(suffix = " km")) +
  labs(title = sprintf("How far could the birds have reached? (%d species)", n_sp),
       subtitle = paste0("Distance from the NEAREST WET CELL of the outbreak wetland containing 90 % of that species' reach surface.\n",
                         "Dark line = the median species, dark band = 25-75 %, light band = 10-90 %. Coloured = the widest-ranging species.\n",
                         if (n_floored > 0)
                           sprintf("Log scale, floored at %.1f km: %d species never leave the start cells on some day, and 0 km would vanish on a log axis.\n",
                                   km_floor, n_floored)
                         else "Log scale.\n",
                         sprintf("The bands are taken over the species still infectious that day (%s), so they are not one fixed sample.",
                                 paste(sprintf("day %d: %d", qs$day, qs$n_day), collapse = ", "))),
       x = "day", y = NULL)

#-------------------------------------------------------------------------------
# 3. panel 2 - the check against the tracking data
#   ratio = modelled roost chain / the same species' observed roost displacement.
#   Only the roost chain is comparable; the reach is wider by construction.

all_val <- st[is.finite(ratio_q90)]
# A ratio of exactly 0 means 90 % of the modelled roost mass never left the start
# cells - it happens when the measured "kept its roost" share is so high that the
# whole 90 % sits in the first cell, and the q90 statistic cannot resolve it. Those
# species cannot be drawn on a log axis (log10(0) is undefined) and would otherwise
# pile up on the axis floor as if they had a small positive ratio. They are counted
# as failures in the "within 2x" share, which is computed over every species, but
# left out of the cloud and reported separately.
val <- all_val[ratio_q90 > 0]
n_zero <- all_val[, .(n0 = sum(ratio_q90 == 0)), by = day]
p_val <- if (!nrow(val)) NULL else {
  med <- val[, .(ratio = median(x = ratio_q90, na.rm = TRUE)), by = day]
  share_ok <- all_val[, .(ok = mean(ratio_q90 >= 0.5 & ratio_q90 <= 2)), by = day]
  share_ok <- merge(share_ok, n_zero, by = "day")
  ggplot(val, aes(x = factor(day), y = ratio_q90)) +
    geom_hline(yintercept = 1, linewidth = 0.6, colour = "grey30") +
    geom_hline(yintercept = c(0.5, 2), linewidth = 0.4, linetype = "dashed",
               colour = "grey60") +
    geom_jitter(width = 0.18, height = 0, size = 1.3, alpha = 0.45,
                colour = "#2b6cb0") +
    geom_point(data = med, aes(x = factor(day), y = ratio), size = 3,
               shape = 21, fill = "white", colour = "grey15", stroke = 1) +
    # one label per day: the share within a factor of 2 (over every species), and
    # how many sit at exactly 0 and so cannot appear in the cloud. A label at
    # y = -Inf is clipped away by the log scale, so both go on the top line.
    geom_text(data = share_ok,
              aes(x = factor(day), y = Inf,
                  label = sprintf("%.0f %% within 2x%s", 100 * ok,
                                  ifelse(n0 > 0, sprintf("\n%d at 0, not shown", n0), ""))),
              vjust = 1.25, size = 2.9, colour = "grey30", lineheight = 0.95) +
    scale_y_log10(breaks = c(0.1, 0.25, 0.5, 1, 2, 4, 10)) +
    labs(title = "Does the chain reproduce the tracking data?",
         subtitle = paste0("One point per species and day: modelled roost chain / that species' observed ",
                           "roost displacement (q90).\n",
                           "1 = agreement, dashed = a factor of 2 either way. ",
                           "White dot = the median of the species shown. Log scale.\n",
                           "Species whose modelled q90 is exactly 0 (roost mass never leaves the start cells) ",
                           "cannot be put on a log axis; they are counted in the \"within 2x\" share and listed below the axis."),
         x = "day", y = "modelled / observed")
}

#-------------------------------------------------------------------------------
# 4. panel 3 - probability in built-up area (needs 10)

# the same name 10 writes with, from 00_settings.R, so the two cannot disagree
src_tag <- urban_src_tag()
urb_file <- file.path(arr_dir, sprintf("urban_arrival_%s_%s_%s.csv", fit_id, src_tag, weight_tag()))
p_urb <- if (!file.exists(urb_file)) {
  message("no urban table (10 has not run): ", urb_file, " - panel 3 skipped")
  NULL
} else {
  arr <- fread(urb_file)
  sp_arr  <- arr[who != "community"]
  # A day on which every species is still latent has NO weighted community, so
  # the community share is 0 by construction - not because the birds are out of
  # town. Day 1 is always such a day (the shortest latent period is 1.57 days).
  # Drawing a 0 % point there reads as an arrival on the first day the line
  # lifts, when the species surfaces already sit on built-up cells then - on the
  # two-species test run of December 2026 they held 1.3 % and 1.9 % of their
  # surface there on day 1. Those days are dropped here, as in 12.
  com_stats_file <- file.path(com_dir, sprintf("community_%s_stats_%s_hsm%s_%02d.csv",
                                               weight_tag(), fit_id, hsm_set, hsm_month))
  live_days <- if (file.exists(com_stats_file))
    fread(com_stats_file)[n_cells > 0 & !is.na(dist_q90_km)]$day else arr$day
  com_arr <- arr[who == "community" & day %in% live_days]
  dead    <- setdiff(arr[who == "community"]$day, live_days)
  ggplot(sp_arr, aes(x = day, y = p_built_any)) +
    geom_line(aes(group = who), colour = "grey75", linewidth = 0.4, alpha = 0.7) +
    geom_line(data = com_arr, aes(x = day, y = p_built_any), colour = "#b7791f",
              linewidth = 1.2) +
    geom_point(data = com_arr, aes(x = day, y = p_built_any), colour = "#b7791f",
               size = 2) +
    geom_text(data = com_arr[day == max(day)],
              aes(x = day, y = p_built_any, label = "community"),
              hjust = -0.1, size = 3, colour = "#b7791f") +
    scale_x_continuous(breaks = seq_len(max(arr$day)),
                       expand = expansion(mult = c(0.04, 0.22))) +
    scale_y_continuous(labels = scales::label_percent(accuracy = 0.1)) +
    labs(title = "How much of the probability sits in a built-up area?",
         subtitle = paste0("Grey = one line per species, orange = the weighted community surface.\n",
                           weight_sentence(wrap = 170), "\n",
                           if (length(dead))
                             sprintf("The community line starts on day %d: on day(s) %s every species is still latent, so there is no weighted community (the birds are already there, they just cannot transmit yet).\n",
                                     min(com_arr$day), paste(dead, collapse = ", "))
                           else "",
                           "This is probability mass, not birds and not an outbreak."),
         x = "day", y = NULL)
}

#-------------------------------------------------------------------------------
# 5. draw

panels <- Filter(f = Negate(is.null), x = list(p_far, p_val, p_urb))
panels <- lapply(panels, function(p)
  p + theme_minimal(base_size = 11) +
    theme(panel.grid.minor = element_blank(),
          plot.title = element_text(face = "bold", size = 12),
          plot.subtitle = element_text(size = 8.5, colour = "grey30")))

p <- wrap_plots(panels, ncol = 1) +
  plot_annotation(
    title = sprintf("Run summary: outbreak at %s on %s, %d species, day 1 to %d",
                    site_name, outbreak_label(), n_sp, last_day),
    subtitle = sprintf(paste0("Every species in the run, read from the result tables of 07 and 10 ",
                              "(the map figures draw at most %d).\n",
                              "Kernel fit %s, %s habitat suitability month %02d. ",
                              "The surfaces are a reachability envelope, not where a bird is."),
                       map_species_max, fit_id, hsm_set, hsm_month),
    theme = theme(plot.title = element_text(face = "bold", size = 15),
                  plot.subtitle = element_text(size = 10, colour = "grey30")))

png_file <- file.path(days_dir, sprintf("run_summary_%s_hsm%s_%02d_%s.png",
                                        fit_id, hsm_set, hsm_month, weight_tag()))
ggsave(png_file, p, width = 13, height = 4.6 * length(panels), dpi = 150,
       bg = "white")
cat("written:", png_file, "\n")
