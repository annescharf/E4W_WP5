### E4Warning
### Spillover
### 13 - Does abundance change the picture? step 1 against the abundance-weighted
###       community
### Authors: Anne K Scharf
###
### Summary:
###   CLAUDE.md asks for the two approaches to be COMPARED, not only computed.
###   This script reads what 09 has written for each weighting of the same run
###   (step1, ap - whichever are there) and puts them side by side:
###     1. how far the community reaches per day (50 % / 90 % distance), one line
###        per weighting: does weighting by abundance move the virus further or
###        hold it closer to the wetland?
###     2. which species carry it, per weighting: the species mix is where the
###        weighting acts, and it is the most readable answer for the deliverable
###     3. the maps of the last day, and the ratio between them per cell: where
###        the abundance-weighted answer is higher or lower than step 1
###     4. if 10 has run for a weighting, the share of the community in urban
###        cells per day, one line per weighting
###
###   Nothing is recomputed here: it reads the tables and rasters of 09/10, so a
###   weighting that has not been run is simply left out of the comparison.
###
###   Input (run folder, .../community/ and .../urban/):
###           community_{w}_stats_{fit}_hsm{set}_{MM}.csv           (09)
###           community_{w}_contribution_{fit}_hsm{set}_{MM}.csv    (09)
###           community_{w}_{fit}_hsm{set}_{MM}_day{n}.tif          (09)
###           urban_arrival_{fit}_{src}_{w}.csv                     (10, optional)
###   Output: community_compare_{fit}_hsm{set}_{MM}.png / .csv
###
### HPC: No.
###
### Run from the project folder (e4w), after 09 has run for at least two weightings:
###   Rscript spillover/scripts/09_community_surface.R 2020 --weights=step1
###   Rscript spillover/scripts/09_community_surface.R 2020 --weights=ap
###   Rscript spillover/scripts/13_compare_weighting.R 2020

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
  library(terra)
  library(tidyterra)
})

args <- grep(pattern = "^--", x = commandArgs(trailingOnly = TRUE),
             value = TRUE, invert = TRUE)
yr <- if (length(args) >= 1) as.integer(args[1]) else 2020L

# Which run folder this step writes into: see "ONE RUN = ONE FOLDER" in
# 00_settings.R. "attach" = join the newest run with these settings (--run=ID to pick another)
run_role <- "attach"
run_needs <- c("community")   # the run must already hold this
source(file.path("spillover", "scripts", "00_settings.R"))
# one line in the run folder's run_log.csv: what made it, when, with which
# arguments (00_settings.R, "ONE RUN = ONE FOLDER")
log_run_step("13_compare_weighting.R")
source(file.path("spillover", "scripts", "00_kernel_functions.R"))

weightings <- c("step1", "ap")

stats_file <- function(w) file.path(com_dir, sprintf("community_%s_stats_%s_hsm%s_%02d.csv",
                                                     w, fit_id, hsm_set, hsm_month))
con_file   <- function(w) file.path(com_dir, sprintf("community_%s_contribution_%s_hsm%s_%02d.csv",
                                                     w, fit_id, hsm_set, hsm_month))
day_file   <- function(w, dd) file.path(com_dir, sprintf("community_%s_%s_hsm%s_%02d_day%d.tif",
                                                         w, fit_id, hsm_set, hsm_month, dd))
urb_file   <- function(w) file.path(arr_dir, sprintf("urban_arrival_%s_%s_%s.csv",
                                                     fit_id, urban_src_tag(), w))

have <- weightings[file.exists(vapply(weightings, stats_file, ""))]
if (length(have) < 2)
  stop("nothing to compare: 09 has run for ", if (!length(have)) "no weighting" else have,
       ".\n  Rscript spillover/scripts/09_community_surface.R ", yr, " --weights=ap")
cat("comparing:", paste(have, collapse = ", "), "\n")

#-------------------------------------------------------------------------------
# 1. reach per day

st <- rbindlist(lapply(have, function(w) fread(stats_file(w))[, weighting := w]),
                fill = TRUE)
weight_label_v <- vapply(have, weight_label, "")   # the labels, in the order of `have`
st[, w_f := factor(weighting, levels = have, labels = weight_label_v)]
cols <- setNames(c("grey45", "#257de0", "#f47230")[seq_along(have)], levels(st$w_f))

reach <- melt(st[, .(day, w_f, `50 %` = dist_q50_km, `90 %` = dist_q90_km)],
              id.vars = c("day", "w_f"), variable.name = "quantile", value.name = "km")
p_reach <- ggplot(reach[!is.na(km)], aes(x = day, y = km, colour = w_f, linetype = quantile)) +
  geom_line(linewidth = 0.8) + geom_point(size = 1.4) +
  scale_colour_manual(values = cols, name = NULL) +
  scale_linetype_manual(values = c("50 %" = "solid", "90 %" = "32"),
                        name = "within") +
  scale_x_continuous(breaks = sort(unique(reach$day))) +
  labs(title = "How far does the community reach?",
       subtitle = "Distance from the nearest wet cell of the outbreak wetland holding 50 % and 90 % of the surface.",
       x = "day after infection", y = NULL) +
  theme_minimal(base_size = 11) +
  theme(legend.position = "top", plot.title = element_text(face = "bold"),
        plot.subtitle = element_text(size = 9, colour = "grey30"))

#-------------------------------------------------------------------------------
# 2. which species carry it

con <- rbindlist(lapply(have, function(w) {
  d <- fread(con_file(w))
  m <- melt(d, id.vars = c("day", "band"), variable.name = "species", value.name = "p")
  m[, .(p = sum(p)), by = .(day, species)][, weighting := w]
}), fill = TRUE)
# mean daily share, as 08 and 11 do: the sum over days rewards a long infectious
# window rather than a species that matters
share <- con[, .(share = mean(p)), by = .(weighting, species)]
share[, share := share / sum(share), by = weighting]
# head(), not [1:12]: uniqueN(share$species) counts species over ALL weightings
# while the subscript indexes ONE of them, so a weighting with fewer species (ap
# keeps only those with an abundance and a prevalence) produced NA species, which
# then became blank factor levels and a blank row in the panel
top <- head(share[weighting == have[length(have)]][order(-share)]$species, 12)
share_pl <- share[species %in% top]
share_pl[, w_f := factor(weighting, levels = have, labels = weight_label_v)]
share_pl[, species := factor(species, levels = rev(top))]

p_share <- ggplot(share_pl, aes(x = 100 * share, y = species, fill = w_f)) +
  geom_col(position = position_dodge(width = 0.8), width = 0.75) +
  scale_fill_manual(values = cols, name = NULL) +
  scale_x_continuous(labels = function(v) paste0(v, " %"),
                     expand = expansion(mult = c(0, 0.05))) +
  labs(title = "Whose community is it?",
       subtitle = "Mean daily share of the community surface per species (the 12 largest under the last weighting).",
       x = NULL, y = NULL) +
  theme_minimal(base_size = 11) +
  theme(axis.text.y = element_text(face = "italic"), legend.position = "top",
        panel.grid.major.y = element_blank(), plot.title = element_text(face = "bold"),
        plot.subtitle = element_text(size = 9, colour = "grey30"))

#-------------------------------------------------------------------------------
# 3. the maps of the last day, and where they differ
#
# The ratio of two normalised surfaces is the honest comparison: both sum to 1,
# so a cell above 1 is a place the abundance-weighted community favours RELATIVE
# to step 1, not simply a place with more birds.

# The day to map is the one with the most infectious species, not the last one:
# by the last day a single long-windowed species is usually all that is left, and
# every weighting then draws the same surface, so the comparison shows nothing.
# Ties go to the later day, which is the more interesting one.
dd  <- st[!is.na(dist_q90_km), .(n = max(n_infectious_day)), by = day][
          order(-n, -day)]$day[1]
# without this the next line builds "..._dayNA.tif" and the script dies with a
# missing-file error instead of saying what is actually wrong
if (is.na(dd))
  stop("no day of this run has community statistics - every species is latent on ",
       "every day. Check the epidemiology table (01) and 09's stats file.")
rs  <- lapply(have, function(w) rast(day_file(w, dd)))
names(rs) <- have
win <- ext(trim(rs[[1]]))
land <- vect(eu_file)
allv <- unlist(lapply(rs, function(r) { v <- values(r, mat = FALSE); v[!is.na(v)] }))
lims <- prob_lims(allv)

map_one <- function(r, w) ggplot() +
  geom_spatvector(data = crop(land, win), fill = "grey95", colour = "grey70", linewidth = 0.2) +
  geom_spatraster(data = log10(crop(r, win)), maxcell = 3e5) +
  scale_fill_prob(lims, name = prob_fill_name(), option = "magma") +
  coord_sf(xlim = c(xmin(win), xmax(win)), ylim = c(ymin(win), ymax(win)), expand = FALSE) +
  labs(title = weight_label(w), x = NULL, y = NULL) +
  theme_minimal(base_size = 9) + theme(axis.text = element_text(size = 6))

maps <- Map(map_one, rs, have)

if (length(have) >= 2) {
  a <- rs[[have[1]]]; b <- rs[[have[length(have)]]]
  rat <- log10(b / a)
  names(rat) <- "log10 ratio"
  lim <- max(abs(values(rat, mat = FALSE)), na.rm = TRUE)
  # On a day carried by one species every weighting draws the same surface, and a
  # zero-width colour scale is an error rather than a flat panel. Say so instead.
  if (!is.finite(lim) || lim < 1e-6) {
    lim <- 1
    cat(sprintf("day %d: the two weightings give the same surface (one species carries it)\n", dd))
  }
  maps[[length(maps) + 1]] <- ggplot() +
    geom_spatvector(data = crop(land, win), fill = "grey95", colour = "grey70", linewidth = 0.2) +
    geom_spatraster(data = crop(rat, win), maxcell = 3e5) +
    scale_fill_gradient2(low = "#2c7bb6", mid = "grey92", high = "#d7191c", midpoint = 0,
                         limits = c(-lim, lim), na.value = "transparent",
                         name = sprintf("log10( %s / %s )", have[length(have)], have[1]),
                         labels = function(v) ifelse(abs(v) < 1e-9, "same",
                                              ifelse(v > 0, sprintf("%sx more", signif(10^v, 2)),
                                                     sprintf("%sx less", signif(10^-v, 2))))) +
    coord_sf(xlim = c(xmin(win), xmax(win)), ylim = c(ymin(win), ymax(win)), expand = FALSE) +
    labs(title = sprintf("where %s differs from %s", have[length(have)], have[1]),
         x = NULL, y = NULL) +
    theme_minimal(base_size = 9) + theme(axis.text = element_text(size = 6))
}
row_maps <- wrap_plots(maps, nrow = 1)

#-------------------------------------------------------------------------------
# 4. urban share per day, if 10 has run

urb <- rbindlist(lapply(have[file.exists(vapply(have, urb_file, ""))], function(w)
  fread(urb_file(w))[who == "community"][, weighting := w]), fill = TRUE)
p_urb <- if (nrow(urb)) {
  urb[, w_f := factor(weighting, levels = have, labels = weight_label_v)]
  ggplot(urb[!is.na(p_urban)], aes(x = day, y = 100 * p_urban, colour = w_f)) +
    geom_line(linewidth = 0.8) + geom_point(size = 1.4) +
    scale_colour_manual(values = cols, name = NULL) +
    scale_x_continuous(breaks = sort(unique(urb$day))) +
    labs(title = "How much of it is in town?",
         subtitle = sprintf("Share of the community surface in urban cells (%s).", urban_src_tag()),
         x = "day after infection", y = NULL) +
    theme_minimal(base_size = 11) +
    theme(legend.position = "top", plot.title = element_text(face = "bold"),
          plot.subtitle = element_text(size = 9, colour = "grey30"))
} else NULL

#-------------------------------------------------------------------------------
# the comparison table, which is what a reader of the report will quote

tab <- st[, .(weighting, day, n_species_day, n_infectious_day, total_weight,
              dist_q50_km, dist_q90_km, dist_q99_km, area90_km2, max_reach_km,
              env_top_species)]
if (nrow(urb)) tab <- merge(tab, urb[, .(weighting, day, p_urban, p_built_any)],
                            by = c("weighting", "day"), all.x = TRUE)
csv_file <- file.path(com_dir, sprintf("community_compare_%s_hsm%s_%02d.csv",
                                       fit_id, hsm_set, hsm_month))
fwrite(tab[order(day, weighting)], csv_file)
cat("written:", csv_file, "\n")
print(dcast(st, day ~ weighting, value.var = "dist_q90_km"))

#-------------------------------------------------------------------------------

rows <- c(list((p_reach | p_share)), if (!is.null(p_urb)) list(p_urb), list(row_maps))
p <- wrap_plots(rows, ncol = 1, heights = c(1, if (!is.null(p_urb)) 0.8, 1.1)) +
  plot_annotation(
    title = sprintf("Does abundance change the picture? %s, %s (%d species)",
                    region_name, outbreak_label(), max(st$n_species, na.rm = TRUE)),
    subtitle = paste0("Same run, same per-species day surfaces (07) - only the weights differ. ",
                      "Weights: 08. Maps: day ", dd, " (the day with the most infectious species), ",
                      "each surface normalised to sum 1.\n",
                      "Abundance is the weekly eBird index at the wetland (", abundance_stat,
                      " over the wet start cells), prevalence ", prevalence_source,
                      ". Both weightings already carry the epidemiology P x I x f ",
                      "(01, uncalibrated curves at 6 log10 PFU/mL), which is also where host ",
                      "competence now sits.\n",
                      "Whether the eBird index is comparable BETWEEN species is open question 4.2: ",
                      "if it is not, the step-2 ranking of species is not either."),
    theme = theme(plot.title = element_text(face = "bold", size = 15),
                  plot.subtitle = element_text(size = 10, colour = "grey30")))
png_file <- file.path(com_dir, sprintf("community_compare_%s_hsm%s_%02d.png",
                                       fit_id, hsm_set, hsm_month))
ggsave(png_file, p, width = 17, height = if (is.null(p_urb)) 13 else 17, dpi = 150, bg = "white")
cat("written:", png_file, "\n")
