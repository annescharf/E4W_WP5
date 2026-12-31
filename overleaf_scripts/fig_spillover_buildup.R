###############################################################################
### Deliverable D5.6 - the figures of the spillover build-up
###
### Anne K Scharf
###
###   NOT PART OF THE PIPELINE. This script computes nothing and measures
###   nothing: it redraws what 05-10 have already written, in the shape the
###   deliverable needs. The pipeline's own figures stay as they are; they are
###   diagnostic, carry their settings in the subtitle and are meant for us,
###   not for a reader.
###
###   ONLY SECTION 6 IS STILL A FIGURE OF THE DELIVERABLE (2026-12-29). The
###   write-up of the spillover half was rebuilt that day around the CASES of
###   11_species_show_case_spread.R - kernel, + habitat, + viraemia, and for a
###   community + abundance - shown species by species at one pixel and then
###   applied to the three sites. Sections 1-5 below draw the OLDER five-variant
###   build-up, three sites side by side; main_part2_spillover.tex no longer
###   includes any of their five files. Only `fig_sites.pdf` of section 6 is
###   still in it, as pics/spillover_sites.pdf.
###
###   THEY ARE KEPT, NOT DELETED, and they still run - `--only=species_maps`
###   and so on - because they read 06/07/09/10 and are the only side-by-side
###   view of the three sites we have. What changed is the DEFAULT: a plain run
###   now draws section 6 alone, so that nobody regenerates five figures that
###   no document includes. The old build-up is also still referenced by the
###   legacy single-document main.tex in the Overleaf folder, which was not
###   rewritten.
###
###   THE FIVE-VARIANT LIST OF SECTIONS 1-5 IS NOT THE DOCUMENT'S LIST ANY
###   MORE. 06 runs four variants per species and 07 five per community, and
###   that is what these sections draw:
###     1 kernel                   the movement kernel alone
###     2 + habitat                suitability chooses among the reachable cells
###     3 + viraemia               the daily epidemiological weight W(s,d)
###     4 + both                   habitat and viraemia together
###     5 + abundance              how many birds of each species are there
###                                (communities only - a single species has no
###                                 mixture for abundance to reweight)
###   The document's Table "The build-up" is 11's cumulative cases instead:
###   1 kernel, 2 + habitat, 3 + viraemia, 4 + abundance, plus the roost pair.
###   Variant 3 of 06 (viraemia without habitat) is in neither of 11's figures
###   nor in the document; it is still drawn here.
###
###   Input (all already on disk):
###     spillover/results/start_pixels/start_pixels_chosen.csv           (05)
###     spillover/results/spread/{site}__{tag}/{species}/*.tif           (06)
###     spillover/results/spread/spread_stats.csv                        (06)
###     spillover/results/community/{site}__{tag}/*.tif                  (07)
###     spillover/results/community/community_stats.csv                  (07)
###     spillover/results/community/{site}__{tag}/community_species.csv  (07)
###     spillover/results/urban_arrival_species/urban_arrival_species.csv   (09)
###     spillover/results/urban_arrival_community/urban_arrival_community.csv (10)
###     spillover/data/europe/Europe.gpkg
###     - sections 1-5 read the first eight; section 6 reads only the first
###       and the last
###
###   Output: overleaf/local/figures/out/spillover/
###     fig_sites.pdf                      where the three start pixels are.
###                                        THE ONLY ONE A PLAIN RUN WRITES, and
###                                        the only one the deliverable uses
###     and, when asked for by name with --only=, the superseded five:
###     fig_buildup_species_maps.png       4 variants x 3 sites, one species
###     fig_buildup_species_curves.pdf     what each layer does to the numbers
###     fig_buildup_community_maps.png     5 variants x 3 sites
###     fig_buildup_community_curves.pdf   the same, for the communities
###     fig_buildup_abundance_mixture.pdf  which species the weight sits on,
###                                        with and without abundance
###
###   THE PANELS OF ONE COLUMN SHARE A WINDOW, and the window is the box
###   holding 99 % of that column's KERNEL-ONLY surface on the drawn day. So
###   the shrinking that habitat causes is visible as shrinking, instead of
###   each panel being re-zoomed to its own spread. Columns do not share a
###   window - the three sites are at different latitudes and the species
###   differ in range - so every panel carries a scale bar.
###
###   NO FIGURE CARRIES ITS OWN TITLE. These go into a LaTeX document, where
###   the caption says what the figure is; a title inside the image would
###   repeat it in a different typeface. The pipeline's figures keep theirs,
###   because they are read on their own.
###
###   THE COLOURS ARE THE PIPELINE'S FIXED ONES (prob_lims_species for 06's
###   surfaces, prob_lims_community for 07's, 00_kernel_functions.R), so a
###   panel here and a panel of the pipeline figure are the same number in the
###   same colour, and the two kinds of figure can be shown together.
###
###   Run from the project folder (E4W/). A plain run needs 05 only:
###     Rscript overleaf_scripts/fig_spillover_buildup.R        # fig_sites.pdf
###   The superseded build-up figures need 06-10 and have to be named:
###     Rscript overleaf_scripts/fig_spillover_buildup.R --only=species_maps
###     Rscript overleaf_scripts/fig_spillover_buildup.R --only=all
###   Options:
###     --day=3        the day the maps are drawn for (curves use every day)
###     --species=Sturnus vulgaris   the species of the single-species maps
###     --only=species_maps,community_curves   just these figures; `all` is
###                    every figure, as a plain run did before 2026-12-29
###############################################################################

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
  library(terra)
  library(tidyterra)
})

source(file.path("spillover", "scripts", "00_settings.R"))
source(file.path("spillover", "scripts", "00_kernel_functions.R"))

#-------------------------------------------------------------------------------
# Settings

.args <- commandArgs(trailingOnly = TRUE)
.arg  <- function(name, default) {
  hit <- grep(sprintf("^--%s=", name), .args, value = TRUE)
  if (length(hit)) sub(sprintf("^--%s=", name), "", hit[length(hit)]) else default
}

day_map  <- as.integer(.arg("day", "3"))
sp_focus <- .arg("species", "Sturnus vulgaris")
# WHAT A PLAIN RUN DRAWS (changed 2026-12-29): the sites map alone. Sections
# 1-5 draw the superseded five-variant build-up, which no document includes any
# more (see the header), so they are opt-in: --only=species_maps, or --only=all
# for the behaviour a plain run had before.
only     <- strsplit(.arg("only", "sites"), ",")[[1]]
want     <- function(x) "all" %in% only || x %in% only

spread_dir <- file.path("spillover", "results", "spread")
comm_dir   <- file.path("spillover", "results", "community")
pix_dir    <- file.path("spillover", "results", "start_pixels")
ua_sp_file <- file.path("spillover", "results", "urban_arrival_species",
                        "urban_arrival_species.csv")
ua_cm_file <- file.path("spillover", "results", "urban_arrival_community",
                        "urban_arrival_community.csv")
eu_file    <- file.path("spillover", "data", "europe", "Europe.gpkg")
out_dir    <- file.path("overleaf", "local", "figures", "out", "spillover")
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

# the order the sites are shown in: north to south, so the reader moves down a
# map of Europe as they move right across the page
site_order <- c("Haringvliet", "Valle Averto", "Donana")
site_label <- c(Haringvliet = "Haringvliet (NL)", "Valle Averto" = "Valle Averto (IT)",
                Donana = "Do\u00f1ana (ES)")

# the five variants, in build-up order. `file` is the surface each is drawn
# from: 06 writes the viraemic variants as a probability in a _prob_ file and
# the plain ones as _reach_; 07 writes a _prob_ file for all five.
vlab <- c(kernel                   = "1\nkernel\nonly",
          kernel_hsm               = "2\n+ habitat",
          kernel_viremia           = "3\n+ viraemia",
          kernel_hsm_viremia       = "4\n+ habitat\n+ viraemia",
          kernel_hsm_viremia_abund = "5\n+ abundance")
vshort <- c(kernel = "kernel", kernel_hsm = "+ habitat",
            kernel_viremia = "+ viraemia", kernel_hsm_viremia = "+ both",
            kernel_hsm_viremia_abund = "+ abundance")
vcol <- c(kernel = "#4D4D4D", kernel_hsm = "#2166AC",
          kernel_viremia = "#D6604D", kernel_hsm_viremia = "#762A83",
          kernel_hsm_viremia_abund = "#1B7837")

# THE SAME two functions the pipeline names its folders with (06, 07). They are
# copied rather than sourced because they live inside those scripts; if either
# changes there, this one is orphaned, which is why the rasters are checked for
# existence below instead of an empty panel being drawn.
tag  <- function(s) gsub(" ", "_", s)
stag <- function(lon, lat) sprintf("p%+06.0f_%+06.0f", lon * 10000, lat * 10000)

chosen <- fread(file.path(pix_dir, "start_pixels_chosen.csv"))
# ONE ROW PER SITE, and say so if not (2026-12-28, external review). 05 can in
# principle write a second rule beside "shared week"; if it ever does, cs$lon
# becomes length 2, stag() returns a vector and the `if (file.exists(f))` in
# read_surface() errors on a length-2 condition. side_check_bounds.R already
# filters this way, so the two scripts now agree about what they are reading.
if ("rule" %in% names(chosen)) chosen <- chosen[rule == "shared week"]
if (anyDuplicated(chosen$site))
  stop("start_pixels_chosen.csv has more than one 'shared week' row for a site")
eu <- if (file.exists(eu_file)) vect(eu_file) else NULL

#-------------------------------------------------------------------------------
# One panel: a surface, log10, on the fixed scale, inside a given window

# WHAT THE COLOUR IS, and it is not one quantity (2026-12-28, external review).
# Rows 1-2 (kernel, kernel + habitat) colour p_d: the chance the BIRD is in the
# cell, no P and no f. Rows 3-5 colour p_d * P * f: the chance a bird is there
# AND infectious. The label used to assert the second over both rows, and the
# figure deliberately carries no panel titles, so nothing in the image said
# otherwise. One bar is kept - `guides = "collect"` needs the name to match
# across panels, and two bars for one colour scale would be worse - so the bar
# names both quantities and the rows are numbered to match the row labels.
fill_name_both <- paste0("probability per 1 km cell\n",
                         "rows 1-2: the bird is here\n",
                         "rows 3-5: an infectious bird is here")

panel <- function(r, title, lims, win, centre = NULL, strip = NULL,
                  fill_name = fill_name_both) {
  p <- ggplot()
  if (!is.null(r))
    p <- p + geom_spatraster(data = log10(ifel(r <= 0, NA, r)), maxcell = 2.5e5)
  p <- p + scale_fill_prob(lims = lims,
                           name = fill_name)
  if (!is.null(eu))
    p <- p + geom_spatvector(data = eu, fill = NA, colour = "grey40",
                             linewidth = 0.15)
  if (!is.null(centre))
    p <- p + annotate("point", x = centre[1], y = centre[2], shape = 3,
                      size = 1.5, colour = "red")
  p +
    ggspatial::annotation_scale(location = "bl", width_hint = 0.35,
                                style = "ticks", height = unit(0.09, "cm"),
                                text_cex = 0.45, line_width = 0.4,
                                text_col = "grey20", line_col = "grey20") +
    coord_sf(xlim = c(xmin(win), xmax(win)), ylim = c(ymin(win), ymax(win)),
             expand = FALSE) +
    labs(title = title, x = NULL, y = NULL) +
    theme_void(base_size = 11) +
    theme(plot.title = element_text(size = 10, hjust = 0.5,
                                    margin = margin(b = 2)),
          plot.background = element_rect(fill = NA, colour = "grey80",
                                         linewidth = 0.2),
          legend.title = element_text(size = 9.5),
          legend.text  = element_text(size = 8.5),
          legend.key.width  = unit(0.35, "cm"),
          legend.key.height = unit(0.7, "cm"))
}

# the row label, as a panel of its own: patchwork collects one shared colour bar
# only across a FLAT list of plots, so the rows cannot be built separately and
# stacked - the label has to be a cell of the same grid
row_label <- function(txt) {
  ggplot() +
    annotate("text", x = 0, y = 0.5, label = txt, hjust = 0, vjust = 0.5,
             size = 3.8, fontface = "bold") +
    scale_x_continuous(limits = c(0, 1)) +
    scale_y_continuous(limits = c(0, 1)) +
    theme_void()
}

# every surface a figure asks for must be on disk: an empty panel in a build-up
# figure reads as "nothing reached here", which is a statement about the model
read_surface <- function(f) {
  if (!file.exists(f)) stop("missing surface: ", f, call. = FALSE)
  rast(f)
}

# the box holding 99 % of a column's kernel-only surface, as a radius in km
# around the start pixel, turned into a lon/lat window
win_around <- function(lon, lat, r_km) {
  dlat <- r_km / 111.32
  dlon <- r_km / (111.32 * cos(lat * pi / 180))
  ext(lon - dlon, lon + dlon, lat - dlat, lat + dlat)
}

#-------------------------------------------------------------------------------
# 1. Single species: four variants x three sites
#
# SUPERSEDED 2026-12-29, opt-in (--only=species_maps): the document shows
#   11's cases, species by species, instead. Kept and still correct.

if (want("species_maps")) {
  st <- fread(file.path(spread_dir, "spread_stats.csv"))
  cells <- list()
  for (v in names(vlab)[1:4]) {
    cells[[length(cells) + 1]] <- row_label(vlab[[v]])
    for (s in site_order) {
      cs  <- chosen[site == s]
      dir <- file.path(spread_dir, sprintf("%s__%s", tag(s), stag(cs$lon, cs$lat)),
                       tag(sp_focus))
      # the window is the kernel-only 99 % box of THIS site, shared by the four
      # rows, so that habitat shrinking the surface shows up as shrinking
      r99 <- st[site == s & species == sp_focus & variant == "kernel" &
                  day == day_map, dist_q99_km]
      # STOP rather than fall back (2026-12-28, after an external review). A
      # silent `else 200` drew the column in a window that is not the 99 % box
      # the caption promises, and said nothing. It fires whenever
      # spread_stats.csv is missing this site - which it was for two of three
      # sites on 2026-12-28, after write_keyed() overwrote the table.
      if (!length(r99) || !is.finite(r99[1]))
        stop("no kernel dist_q99_km for ", s, " / ", sp_focus, " day ", day_map,
             " in spread_stats.csv - run 06 for this site before drawing")
      win <- win_around(lon = cs$lon, lat = cs$lat, r_km = r99[1] * 1.05)
      f   <- file.path(dir, sprintf("%s_%s_day%d.tif", v,
                                    if (grepl("viremia", v)) "prob" else "reach",
                                    day_map))
      ttl <- if (v == names(vlab)[1]) site_label[[s]] else ""
      cells[[length(cells) + 1]] <-
        panel(r = read_surface(f), title = ttl, lims = prob_lims_species,
              win = win, centre = c(cs$lon, cs$lat))
    }
  }
  g <- wrap_plots(cells, ncol = 4, widths = c(0.44, 1, 1, 1),
                  guides = "collect") 
  ggsave(file.path(out_dir, "fig_buildup_species_maps.png"), g,
         width = 12, height = 11.8, dpi = 200, bg = "white")
  message("wrote fig_buildup_species_maps.png")
}

#-------------------------------------------------------------------------------
# 2. Single species: the same build-up as numbers
#
# SUPERSEDED 2026-12-29, opt-in (--only=species_curves).
#
#    Three panels, because the three data sets do three different things:
#      a  how far   the radius holding 90 % of the day's surface
#      b  how much  the total probability mass of the day's surface, which for
#                   the viraemic variants is P(s) f(s,d) - the chance the bird
#                   is infectious at all that day
#      c  in town   the share of the day's surface on urban cells (09)

if (want("species_curves")) {
  st <- fread(file.path(spread_dir, "spread_stats.csv"))
  st[, site := factor(site, levels = site_order, labels = site_label[site_order])]
  st[, variant := factor(variant, levels = names(vlab)[1:4])]
  # VARIANTS 3 AND 4 LIE EXACTLY ON 1 AND 2 in the two geometric panels - they
  # are the same surface times one number a day - so a plain line hides the
  # pair it covers. The viraemic variants are drawn thin on top of the thick
  # ones they rescale, which shows the coincidence instead of concealing it.
  st[, thin := grepl("viremia", as.character(variant))]

  p_far <- ggplot(st[!is.na(dist_q90_km)],
                  aes(x = day, y = dist_q90_km, colour = variant,
                      linetype = species, group = paste(species, variant))) +
    geom_line(aes(linewidth = thin)) + geom_point(size = 1.2) +
    scale_linewidth_manual(values = c(`FALSE` = 1.5, `TRUE` = 0.5),
                           guide = "none") +
    facet_wrap(~ site, nrow = 1) +
    scale_y_log10() +
    scale_colour_manual(values = vcol, labels = vshort, name = "variant",
                        drop = FALSE) +
    labs(title = "How far", y = "90 % radius (km)",
         x = "day after infection", linetype = "species") +
    theme_bw(base_size = 11) +
    theme(legend.position = "right", strip.background = element_rect(fill = "grey92"))

  p_much <- ggplot(st[!is.na(epi_weight_prob)],
                   aes(x = day, y = epi_weight_prob, colour = variant,
                       linetype = species, group = paste(species, variant))) +
    geom_line(linewidth = 0.7) + geom_point(size = 1.2) +
    facet_wrap(~ site, nrow = 1) +
    scale_colour_manual(values = vcol, labels = vshort, name = "variant",
                        drop = FALSE) +
    labs(title = "How much", x = "day after infection",
         y = expression(P(s) %*% f(s, d))) +
    theme_bw(base_size = 11) +
    theme(legend.position = "none", strip.background = element_rect(fill = "grey92"))

  ps <- list(p_far, p_much)
  if (file.exists(ua_sp_file)) {
    ua <- fread(ua_sp_file)
    ua <- ua[site %in% site_order]
    ua[, site := factor(site, levels = site_order, labels = site_label[site_order])]
    ua[, variant := factor(variant, levels = names(vlab)[1:4])]
    ua[, thin := grepl("viremia", as.character(variant))]
    ps[[3]] <- ggplot(ua[!is.na(share_urban)],
                      aes(x = day, y = 100 * share_urban, colour = variant,
                          linetype = species, group = paste(species, variant))) +
      geom_line(aes(linewidth = thin)) + geom_point(size = 1.2) +
      scale_linewidth_manual(values = c(`FALSE` = 1.5, `TRUE` = 0.5),
                             guide = "none") +
      # FREE y here and nowhere else: the three sites differ by a factor of
      # ten in how much town there is near the pixel, and a shared axis makes
      # two of the three a flat line. The build-up is WITHIN a site
      facet_wrap(~ site, nrow = 1, scales = "free_y") +
      scale_colour_manual(values = vcol, labels = vshort, name = "variant",
                          drop = FALSE) +
      labs(title = "In town", x = "day after infection",
           y = "on urban cells (%)") +
      theme_bw(base_size = 11) +
      theme(legend.position = "none",
            strip.background = element_rect(fill = "grey92"))
  }
  # one legend for the three panels, on the first of them
  g <- wrap_plots(ps, ncol = 1) 
  # 8.5 in, not 11: the figure is set to \textwidth (about 6.3 in), so a wider
  # canvas is scaled down and the axis type with it
  ggsave(file.path(out_dir, "fig_buildup_species_curves.pdf"), g,
         width = 8.5, height = 2.8 * length(ps) + 0.3, device = cairo_pdf)
  message("wrote fig_buildup_species_curves.pdf")
}

#-------------------------------------------------------------------------------
# 3. The community: five variants x three sites
#
# SUPERSEDED 2026-12-29, opt-in (--only=community_maps): see the header.

if (want("community_maps")) {
  st <- fread(file.path(comm_dir, "community_stats.csv"))
  cells <- list()
  for (v in names(vlab)) {
    cells[[length(cells) + 1]] <- row_label(vlab[[v]])
    for (s in site_order) {
      cs  <- chosen[site == s]
      dir <- file.path(comm_dir, sprintf("%s__%s", tag(s), stag(cs$lon, cs$lat)))
      r99 <- st[site == s & variant == "kernel" & day == day_map, dist_q99_km]
      if (!length(r99) || !is.finite(r99[1]))
        stop("no kernel dist_q99_km for ", s, " day ", day_map, " in ",
             "community_stats.csv - run 07 for this site before drawing")
      win <- win_around(lon = cs$lon, lat = cs$lat, r_km = r99[1] * 1.05)
      f   <- file.path(dir, sprintf("%s_prob_day%d.tif", v, day_map))
      ns  <- st[site == s & variant == v & day == day_map]
      # the species count comes from the site's OWN community_species.csv, not
      # from the shared table: it is written by the run that made these rasters
      # and cannot go stale or vanish under a column change. It used to render
      # "NA species" into a deliverable figure when the shared table lost the
      # site (2026-12-28, external review).
      n_sp <- if (nrow(ns) && is.finite(ns$n_species[1])) ns$n_species[1] else {
        fsp <- file.path(dir, "community_species.csv")
        if (file.exists(fsp)) nrow(fread(fsp)) else
          stop("no species count for ", s, ": neither community_stats.csv",
               " nor ", fsp, " has one")
      }
      ttl <- if (v == names(vlab)[1])
        sprintf("%s\n%d species", site_label[[s]], n_sp) else ""
      cells[[length(cells) + 1]] <-
        panel(r = read_surface(f), title = ttl, lims = prob_lims_community,
              win = win, centre = c(cs$lon, cs$lat))
    }
  }
  g <- wrap_plots(cells, ncol = 4, widths = c(0.44, 1, 1, 1),
                  guides = "collect") 
  ggsave(file.path(out_dir, "fig_buildup_community_maps.png"), g,
         width = 12, height = 14.8, dpi = 200, bg = "white")
  message("wrote fig_buildup_community_maps.png")
}

#-------------------------------------------------------------------------------
# 4. The community, as numbers: how far, how many species, and how much in town
#
# SUPERSEDED 2026-12-29, opt-in (--only=community_curves): see the header.

if (want("community_curves")) {
  st <- fread(file.path(comm_dir, "community_stats.csv"))
  st[, site := factor(site, levels = site_order, labels = site_label[site_order])]
  st[, variant := factor(variant, levels = names(vlab))]

  p_far <- ggplot(st[!is.na(dist_q90_km)],
                  aes(x = day, y = dist_q90_km, colour = variant, group = variant)) +
    geom_line(linewidth = 0.7) + geom_point(size = 1.3) +
    facet_wrap(~ site, nrow = 1) +
    scale_colour_manual(values = vcol, labels = vshort, name = "variant",
                        drop = FALSE) +
    labs(title = "How far", y = "90 % radius (km)",
         x = "day after infection") +
    theme_bw(base_size = 11) +
    theme(legend.position = "right", strip.background = element_rect(fill = "grey92"))

  p_n <- ggplot(unique(st[, .(site, day, n_infectious, n_species)]),
                aes(x = day)) +
    geom_col(aes(y = n_infectious), fill = "#762A83", width = 0.6) +
    geom_hline(aes(yintercept = n_species), linetype = "dashed",
               colour = "grey35") +
    facet_wrap(~ site, nrow = 1) +
    labs(title = "How many species are infectious",
         y = "species infectious that day", x = "day after infection",
         caption = "dashed: the species flown at that pixel") +
    theme_bw(base_size = 11) +
    theme(strip.background = element_rect(fill = "grey92"))

  ps <- list(p_far, p_n)
  if (file.exists(ua_cm_file)) {
    ua <- fread(ua_cm_file)
    ua <- ua[site %in% site_order]
    ua[, site := factor(site, levels = site_order, labels = site_label[site_order])]
    # ALL FIVE levels here, unlike the single-species figure: a community does
    # have an abundance variant, and dropping the level silently paints it in
    # the scale's NA colour instead of leaving it out
    ua[, variant := factor(variant, levels = names(vlab))]
    ps[[3]] <- ggplot(ua[!is.na(share_urban)],
                      aes(x = day, y = 100 * share_urban, colour = variant,
                          group = variant)) +
      geom_line(linewidth = 0.7) + geom_point(size = 1.3) +
      # FREE y here and nowhere else: the three sites differ by a factor of
      # ten in how much town there is near the pixel, and a shared axis makes
      # two of the three a flat line. The build-up is WITHIN a site
      facet_wrap(~ site, nrow = 1, scales = "free_y") +
      scale_colour_manual(values = vcol, labels = vshort, name = "variant",
                          drop = FALSE) +
      labs(title = "In town", x = "day after infection",
           y = "on urban cells (%)") +
      theme_bw(base_size = 11) +
      theme(legend.position = "none",
            strip.background = element_rect(fill = "grey92"))
  }
  # one legend for the three panels, on the first of them
  g <- wrap_plots(ps, ncol = 1) 
  ggsave(file.path(out_dir, "fig_buildup_community_curves.pdf"), g,
         width = 8.5, height = 2.8 * length(ps) + 0.3, device = cairo_pdf)
  message("wrote fig_buildup_community_curves.pdf")
}

#-------------------------------------------------------------------------------
# 5. What abundance does: which species the weight sits on
#
# SUPERSEDED 2026-12-29, opt-in (--only=abundance_mixture): see the header.
#
#    Variant 4 weights every species by its viraemia alone; variant 5 multiplies
#    that by how many birds of it are at the pixel. This is the figure that says
#    whether that changes the answer, and it is where question 4.2 - is the
#    eBird index comparable between species - does its damage if it is wrong.

if (want("abundance_mixture")) {
  mix <- rbindlist(lapply(site_order, function(s) {
    cs <- chosen[site == s]
    f  <- file.path(comm_dir, sprintf("%s__%s", tag(s), stag(cs$lon, cs$lat)),
                    "community_species.csv")
    if (!file.exists(f)) return(NULL)
    d <- fread(f)
    d <- d[is.na(reason_out) | reason_out == ""]
    # the weight each species carries ON THE DAY THE MAPS ARE DRAWN FOR, taken
    # from the same helper the pipeline weights with, so this figure cannot
    # drift from what 07 computed. Variant 4 is NOT "every species alike" - P
    # and f differ by species, keyed on the KERNEL spelling, which is what the
    # epidemiology table is keyed on; `species_ebird_2024` is the label a
    # reader sees.
    #
    # `weight_prob` = P f, NOT `weight` = P I f (corrected 2026-12-28 after an
    # external review). The maps this panel sits beside are the _prob_
    # surfaces, which 07 builds from weight_prob (07:535); weighting the
    # mixture by P I f described the _abs_ expected-bird-days surface instead,
    # so the bars and the maps were two different mixtures under one caption.
    # That is the same confusion question 7.21 closed in 10.
    w <- epi_weights(sp = d$species)[day == day_map, .(species, W = weight_prob)]
    d <- merge(d, w, by = "species", all.x = TRUE)
    d[is.na(W), W := 0]
    d[, `:=`(site = s, w_vir = W, w_ab = W * abundance)]
    d[, .(site, species = species_ebird_2024, w_vir, w_ab)]
  }))
  mix[, `:=`(share_vir = w_vir / sum(w_vir), share_ab = w_ab / sum(w_ab)),
      by = site]
  long <- melt(mix, id.vars = c("site", "species"),
               measure.vars = c("share_vir", "share_ab"),
               variable.name = "weighting", value.name = "share")
  long[, weighting := factor(weighting, levels = c("share_vir", "share_ab"),
                             labels = c(sprintf("4 + both\n(viraemia only, day %d)", day_map),
                                        "5 + abundance"))]
  # the species worth naming: the ones that reach a tenth of the weight
  # somewhere. A lower bar names two dozen species and the legend stops being
  # readable, which defeats the figure
  keep <- long[share >= 0.10, unique(species)]
  long[, lab := ifelse(species %in% keep, species, "other species")]
  pl <- long[, .(share = sum(share)), by = .(site, weighting, lab)]
  pl[, site := factor(site, levels = site_order, labels = site_label[site_order])]
  pl[, lab := factor(lab, levels = c(sort(keep), "other species"))]

  g <- ggplot(pl, aes(x = weighting, y = 100 * share, fill = lab)) +
    geom_col(width = 0.65) +
    facet_wrap(~ site, nrow = 1) +
    scale_fill_viridis_d(option = "turbo", name = NULL, end = 0.9) +
    labs(x = NULL, y = "share of the community weight (%)") +
    theme_bw(base_size = 11) +
    theme(strip.background = element_rect(fill = "grey92"),
          axis.text.x = element_text(size = 9),
          legend.text = element_text(face = "italic", size = 9))
  ggsave(file.path(out_dir, "fig_buildup_abundance_mixture.pdf"), g,
         width = 8.5, height = 4.2, device = cairo_pdf)
  message("wrote fig_buildup_abundance_mixture.pdf")
}

#-------------------------------------------------------------------------------
# 6. Where the three start pixels are
#
# THE ONE FIGURE OF THIS SCRIPT THE DELIVERABLE STILL USES, and the only one a
# plain run writes (2026-12-29): pics/spillover_sites.pdf of main_part2_spillover.tex.
#
#    05 draws this too, but its version carries the settings in the subtitle and
#    spells the sites as the folders do. The pixel is 1 km and the dot is not:
#    the dot says which place, not which cell.

if (want("sites")) {
  # this is the one figure that cannot degrade without Europe.gpkg - it IS the
  # outline - so say so rather than failing inside crop() (2026-12-28)
  if (is.null(eu))
    stop("the sites map needs ", eu_file, " - run 01 to download it")
  cs <- copy(chosen)
  cs[, lab := sprintf("%s\n%d species at the pixel", site_label[site], n_species)]
  box <- ext(-11, 22, 34, 58)
  g <- ggplot() +
    geom_spatvector(data = crop(eu, box), fill = "grey85", colour = "grey55",
                    linewidth = 0.2) +
    geom_point(data = cs, aes(x = lon, y = lat), shape = 21, size = 4,
               fill = "#CA0020", colour = "grey20", stroke = 0.5) +
    ggrepel::geom_label_repel(data = cs, aes(x = lon, y = lat, label = lab),
                              size = 3.3, label.size = 0.2, box.padding = 1.1,
                              min.segment.length = 0, lineheight = 0.95) +
    coord_sf(xlim = c(xmin(box), xmax(box)), ylim = c(ymin(box), ymax(box)),
             expand = FALSE) +
    labs(x = NULL, y = NULL) +
    theme_bw(base_size = 11) +
    theme(panel.background = element_rect(fill = "#EAF2FA"),
          panel.grid = element_line(colour = "grey85", linewidth = 0.2))
  ggsave(file.path(out_dir, "fig_sites.pdf"), g, width = 6, height = 5.0,
         device = cairo_pdf)
  message("wrote fig_sites.pdf")
}
