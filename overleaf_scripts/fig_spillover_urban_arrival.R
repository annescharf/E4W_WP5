###############################################################################
### Deliverable D5.6 - the urban-arrival figures of the three sites
###
### Authors: Anne K Scharf
###
### Summary:
###   NOT PART OF THE PIPELINE, exactly as fig_spillover_buildup.R is not: this
###   script computes nothing and measures nothing. It redraws what
###   09_urban_arrival_community.R has already written, in the shape the
###   deliverable needs.
###
###   WHY IT EXISTS. Until 2026-12-29 the document included 09's own sheet
###   (`pics/Donana_community_urban.png`) as it comes out of the pipeline:
###   19 x 15.5 inches, six panels, its own bold title and a seven-line
###   subtitle of run settings and caveats. That figure is a diagnostic - it is
###   read on its own, by us - and in a LaTeX document it repeats the caption in
###   another typeface and arrives at \textwidth in unreadable type.
###
###   WHAT CHANGES, and nothing else:
###     - NO FIGURE CARRIES ITS OWN TITLE, and no panel carries a subtitle or a
###       settings line. The caption says what the figure is; the settings are
###       in the text and in 09's CSVs.
###     - THE SHEET IS SPLIT IN TWO (Anne Scharf, 2026-12-29), because six
###       panels do not fit one A4 width:
###         fig_urban_{site}.png      panels A-E: the day maps, the shares by
###                                   degree of urbanisation, the amount in
###                                   town, the people under it, the named
###                                   urban and suburban patches
###         fig_carriers_{site}.pdf   panel F alone: which species carries the
###                                   virus how far, per day and distance band
###       The panels keep the letters 09 refers to them by, printed in the
###       figure, so a caption can name them.
###     - PANELS C AND E ARE PROBABILITIES since 2026-12-29 (Anne Scharf,
###       question 7.23), exactly as in 09 and by 09's own functions: C is the
###       chance an infectious bird is in a cell of each class, three separate
###       lines; E is the chance it is in each named town. A folder whose 07 is
###       older than that day has neither table and both panels fall back to
###       the summed-probability versions, as 09's do.
###     - the map panels are labelled `day d` and nothing else: the shares that
###       09 prints in each panel title are in panel B and in the text.
###     - NOT A DIFFERENCE ANY MORE: what is not a probability - sea, cells
###       outside every species' range and cells that are exactly 0 - is drawn
###       in `grey95`. This figure had it first, as `grey85`, because the mid
###       grey ggplot2 defaults to is nearly as dark as the deep end of the
###       magma palette on paper and an empty panel read as a full one; later
###       the same day Anne Scharf made it the default of the WHOLE
###       project, in scale_fill_prob(). So this script now simply takes the
###       pipeline's colour, and `--na-grey=` overrides it for one run.
###
###   EVERY NUMBER AND EVERY COLOUR IS 09's. The panels are drawn by the same
###   functions from the same files - urban_panel(), zone_curve(),
###   patch_bars(), contribution_bars() of 00_urban_functions.R, on
###   prob_lims_community of 00_kernel_functions.R - so a panel here and a
###   panel of 09's sheet are the same number in the same colour. The surface
###   drawn and measured is the ARRIVAL PROBABILITY, 1 - prod over species of
###   (1 - that species' chance in the cell), as question 7.21 requires.
###
###   IT OPENS NO GHSL LAYER. The town outlines and the patch polygons come
###   from the cache 09 writes beside its tables, which is what 09's own
###   `redraw` reads.
###
###   Input (all already on disk):
###     spillover/results/urban_arrival_community/urban_arrival_community.csv (09)
###     spillover/results/urban_arrival_community/urban_patches_community.csv (09)
###     spillover/results/urban_arrival_community/cache/{site}_outline_{epoch}.gpkg (09)
###     spillover/results/urban_arrival_community/cache/{site}_patches_{epoch}.gpkg (09)
###     spillover/results/urban_arrival_community/cache/{site}_townprob_{epoch}.gpkg (09)
###     spillover/results/community/community_species_urban.csv  (07, panel C)
###     spillover/results/community/community_species_patch.csv  (07, panel E)
###     spillover/results/community/community_patches.csv        (07, panel E)
###
###   --com-dir=, --ua-dir= and --out-dir= point all of that at a trial run
###   instead (2026-12-29).
###     spillover/results/community/{site}__{tag}/run_settings.csv            (07)
###     spillover/results/community/{site}__{tag}/{variant}_prob_day{d}.tif   (07)
###     spillover/results/community/community_contribution.csv                (07)
###     spillover/data/europe/Europe.gpkg
###
###   Output: spillover/results/overleaf/
###     fig_urban_{site}.png       panels A-E, one file per site
###     fig_carriers_{site}.pdf    panel F, one file per site
###   The three sites are drawn in the same form, so the document can include
###   one, two or all three and compare them (2026-12-29).
###
###   Run from the project folder (E4W/), after 09:
###     Rscript overleaf_scripts/fig_spillover_urban_arrival.R
###   Options:
###     --sites=Donana,Haringvliet   only these sites (default: all 09 measured)
###     --variant=kernel_hsm_viremia_abund   the variant drawn; must be one 09
###                                  has rows for (default: the fullest chain)
###     --only=urban|carriers        just one of the two figures
###     --na-grey=grey95             the colour of sea, out-of-range and
###                                  exactly-zero cells; the default is the
###                                  project's own, from scale_fill_prob()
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
source(file.path("spillover", "scripts", "00_urban_functions.R"))

#-------------------------------------------------------------------------------
# Settings

.args <- commandArgs(trailingOnly = TRUE)
.arg  <- function(name, default) {
  hit <- grep(sprintf("^--%s=", name), .args, value = TRUE)
  if (length(hit)) sub(sprintf("^--%s=", name), "", hit[length(hit)]) else default
}

head_variant <- .arg("variant", "kernel_hsm_viremia_abund")
only_sites   <- .arg("sites", NA_character_)
only         <- strsplit(.arg("only", "all"), ",")[[1]]
# THE PROJECT'S OWN VALUE since 2026-12-29 (scale_fill_prob(), 00_kernel_
# functions.R): named here rather than left implicit only so that --na-grey=
# can move it for one run. The land outlines are grey45 and the scale bar
# grey20, both legible over it.
na_grey      <- .arg("na-grey", "grey95")
want         <- function(x) "all" %in% only || x %in% only
if (!is.na(only_sites)) only_sites <- trimws(strsplit(only_sites, ",")[[1]])

# WHERE IT READS AND WRITES. The defaults are the pipeline's own folders;
# --com-dir=, --ua-dir= and --out-dir= point the script at a trial run of 07
# and 09 without touching them (2026-12-29).
com_dir  <- .arg("com-dir", file.path("spillover", "results", "community"))
ua_dir   <- .arg("ua-dir", file.path("spillover", "results", "urban_arrival_community"))
cache_dir <- file.path(ua_dir, "cache")
eu_file  <- file.path("spillover", "data", "europe", "Europe.gpkg")
out_dir  <- .arg("out-dir", file.path("spillover", "results", "overleaf"))
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

arr_file   <- file.path(ua_dir, "urban_arrival_community.csv")
patch_file <- file.path(ua_dir, "urban_patches_community.csv")
ctrb_file  <- file.path(com_dir, "community_contribution.csv")

n_bars <- 8L   # the same number of patch bars 09 draws

tag  <- function(x) gsub("[^A-Za-z0-9]+", "_", x)
stag <- function(lon, lat) sprintf("p%+06.0f_%+06.0f", lon * 10000, lat * 10000)

# the letter each panel is referred to by, printed in the figure so the caption
# can name it. 09's own sheet uses the same letters.
tag_theme <- theme(plot.tag = element_text(face = "bold", size = 13))

#-------------------------------------------------------------------------------
# What 09 and 07 left on disk

if (!file.exists(arr_file))
  stop("09_urban_arrival_community.R has not been run: no ", arr_file)
arr <- fread(arr_file)
arr <- arr[variant == head_variant]
if (!nrow(arr))
  stop("09 has no rows for variant ", head_variant, " - measured variants: ",
       paste(unique(fread(arr_file)$variant), collapse = ", "))

patch <- if (file.exists(patch_file)) fread(patch_file)[variant == head_variant] else
  data.table()
ctrb  <- if (file.exists(ctrb_file)) fread(ctrb_file) else NULL
# 07's per-species zone table, which panel C's probability is built from
sp_urban_file <- file.path(com_dir, "community_species_urban.csv")
suz <- if (file.exists(sp_urban_file)) fread(sp_urban_file) else NULL
# and the two tables panel E's town-level probability is built from
sp_patch_file <- file.path(com_dir, "community_species_patch.csv")
patches_file  <- file.path(com_dir, "community_patches.csv")
spp  <- if (file.exists(sp_patch_file)) fread(sp_patch_file) else NULL
pkey <- if (file.exists(patches_file)) fread(patches_file) else NULL

# the sites come from the folders, as in 09: each carries the run_settings.csv
# that computed its rasters
run_files <- Sys.glob(file.path(com_dir, "*", "run_settings.csv"))
sites <- rbindlist(lapply(run_files, function(f)
  fread(f, colClasses = c(date = "character", week_from_05 = "character"))),
  fill = TRUE)[, .(site, lon, lat, date, hsm_month, n_species, n_dropped)]
sites <- sites[site %in% unique(arr$site)]
if (!is.na(only_sites[1])) {
  bad <- setdiff(only_sites, sites$site)
  if (length(bad)) stop("09 has no measured rows for: ", paste(bad, collapse = ", "))
  sites <- sites[site %in% only_sites]
}
if (!nrow(sites)) stop("nothing to draw")
setorder(sites, site)

land <- if (file.exists(eu_file)) vect(eu_file) else NULL

#-------------------------------------------------------------------------------
# One site

for (k in seq_len(nrow(sites))) {
  cs <- sites[k]
  sdir <- file.path(com_dir, sprintf("%s__%s", tag(cs$site), stag(cs$lon, cs$lat)))
  a <- arr[site == cs$site]
  setorder(a, day)
  days <- sort(unique(a$day))
  cat(sprintf("%s: %d days, variant %s\n", cs$site, length(days), head_variant))

  ##-- F: which species carries the virus how far -----------------------------
  if (want("carriers")) {
    p_contrib <- contribution_bars(
      contrib = if (is.null(ctrb)) NULL else ctrb[site == cs$site],
      top_n = 8, title = NULL, subtitle = NULL,
      x_label = "distance from the start pixel",
      y_label = "% of that day's community surface") +
      labs(tag = "F") + tag_theme
    f <- file.path(out_dir, sprintf("fig_carriers_%s.pdf", tag(cs$site)))
    ggsave(f, p_contrib, width = max(9, 2.4 * length(days) + 3), height = 5.6,
           device = cairo_pdf, bg = "white", limitsize = FALSE)
    message("  saved: ", f)
  }
  if (!want("urban")) next

  ##-- the rasters and the cached town geometry -------------------------------
  prob_f <- vapply(days, function(d)
    file.path(sdir, sprintf("%s_prob_day%d.tif", head_variant, d)), "")
  head_r <- lapply(prob_f, function(f) if (file.exists(f)) rast(f) else NULL)
  if (!length(Filter(Negate(is.null), head_r))) {
    warning("no probability surfaces on disk for ", cs$site, " - run 07 again")
    next
  }
  win <- hdr_window(rl = Filter(Negate(is.null), head_r), q = 0.99)

  outl_f <- file.path(cache_dir, sprintf("%s_outline_%s.gpkg", tag(cs$site), ghsl_epoch))
  poly_f <- file.path(cache_dir, sprintf("%s_patches_%s.gpkg", tag(cs$site), ghsl_epoch))
  # the cache is 09's; without it this script would have to open a GHSL layer,
  # which is exactly what the split from the pipeline is meant to avoid
  outline <- if (file.exists(outl_f)) vect(outl_f) else NULL
  patches <- if (file.exists(poly_f)) vect(poly_f) else NULL
  # the polygons of panel E's towns, cached by 09 since 2026-12-29
  tp_f    <- file.path(cache_dir, sprintf("%s_townprob_%s.gpkg", tag(cs$site), ghsl_epoch))
  townprob <- if (file.exists(tp_f)) vect(tp_f) else NULL
  if (is.null(outline))
    message("  no cached outline for ", cs$site,
            " - run 09 once for this site so that it writes ", outl_f)
  if (is.null(win) && !is.null(outline)) win <- ext(outline)

  ##-- the day panel E speaks for: the same rule as 09 ------------------------
  dd <- if (any(a$mass_built > 0, na.rm = TRUE)) a[which.max(mass_built), day] else
    max(days)
  # PANEL E is the chance an infectious bird is in each town, when 07 has left
  # the two tables it is built from, and the summed bars when it has not - the
  # same fallback as 09 (question 7.23, 2026-12-29). The towns it ranks are the
  # towns the map numbers, matched by POINT and not by `pid`, because a patch
  # id belongs to the window it was made in and 07's window is not 09's.
  pp_dd <- if (!is.null(spp) && !is.null(pkey))
    patch_probs(sp_patch = spp[site == cs$site], patches = pkey[site == cs$site],
                day = dd, n = n_bars) else NULL
  use_prob <- !is.null(pp_dd) && nrow(pp_dd) > 0
  pt_dd <- if (nrow(patch))
    patch[site == cs$site & day == dd][seq_len(min(n_bars, .N))][!is.na(pid)] else
    data.table()
  mk <- if (use_prob) pp_dd[, .(lon, lat)] else
    if (nrow(pt_dd)) pt_dd[, .(lon, lat)] else data.table()
  bar_cols <- patch_cols(nrow(mk))
  # the number on the map is the bar's rank in panel E
  hi_labs <- if (nrow(mk))
    data.frame(x = mk$lon, y = mk$lat,
               label = as.character(seq_len(nrow(mk))), col = bar_cols) else NULL
  hi <- NULL
  polys <- if (use_prob) townprob else patches
  if (nrow(mk) && !is.null(polys) && length(polys)) {
    pv  <- terra::vect(as.matrix(mk[, .(lon, lat)]), type = "points",
                       crs = terra::crs(polys))
    rel <- terra::relate(pv, polys, "within")
    idx <- apply(rel, 1, function(z) if (any(z)) which(z)[1] else NA_integer_)
    ok  <- !is.na(idx)
    if (any(ok)) { hi <- polys[idx[ok], ]; hi$col <- bar_cols[ok] }
  }

  ##-- A: the day maps --------------------------------------------------------
  maps <- lapply(seq_along(days), function(j) {
    r <- head_r[[j]]
    if (is.null(r)) return(NULL)
    p <- urban_panel(r = r, title = sprintf("Day %d", days[j]),
                     lims = prob_lims_community, win = win, outline = outline,
                     land = land, centre = c(cs$lon, cs$lat), mark_start = (j == 1),
                     highlight = if (days[j] == dd) hi else NULL,
                     highlight_labs = if (days[j] == dd) hi_labs else NULL,
                     fill_name = prob_fill_name(), na_value = na_grey)
    # the row's letter goes on its first panel: patchwork tags every plot of a
    # nested layout otherwise, and five tags on one row of maps says nothing
    if (j == 1) p <- p + labs(tag = "A") + tag_theme
    p
  })
  maps <- Filter(Negate(is.null), maps)

  ##-- B, C, D, E -------------------------------------------------------------
  # NO CAPTION IN THE FIGURE (Anne Scharf, 2026-12-29): what the grey lines
  # are belongs in the LaTeX figure legend, not printed inside the panel in a
  # second typeface. zone_caption (00_urban_functions.R) is the sentence to
  # paste into that legend, and the pipeline's own panel B still carries it.
  p_share <- zone_curve(arr = a, title = NULL, subtitle = NULL,
                        show_variant = FALSE, caption = NULL,
                        y_label = "% of the day's surface") +
    labs(tag = "B") + tag_theme

  # PANEL C: the chance an infectious bird is in a cell of each class, from
  # 07's per-species zone table - the same quantity as panel E, by class
  # (Anne Scharf, 2026-12-29). Without that table the old summed-probability
  # lines are drawn instead.
  zp <- if (!is.null(suz)) zone_probs(suz[site == cs$site]) else NULL
  p_mass <- if (!is.null(zp) && nrow(zp))
    zone_prob_curve(zp = zp, title = NULL, subtitle = NULL) + labs(tag = "C") + tag_theme
  else ggplot(melt(a, id.vars = "day",
                        measure.vars = c("mass_urban", "mass_suburban"),
                        variable.name = "zone", value.name = "mass")[
                          , zone := factor(zone,
                                           levels = c("mass_urban", "mass_suburban"),
                                           labels = c("urban", "suburban"))],
                   aes(x = day, y = mass, linetype = zone)) +
    geom_line(linewidth = 0.8, colour = "#1b64be") +
    geom_point(size = 1.6, colour = "#1b64be") +
    # the same key as panel B: suburban is "22" in both
    scale_linetype_manual(values = zone_linetypes[c("urban", "suburban")]) +
    scale_x_continuous(breaks = days) +
    labs(x = "day post-infection", y = "summed arrival probability",
         linetype = NULL, tag = "C") +
    theme_minimal(base_size = 11) +
    theme(panel.grid.minor = element_blank(), legend.position = "right") +
    tag_theme

  p_expo <- if (all(is.na(a$exposure_people)))
    ggplot() + theme_void() + labs(tag = "D") + tag_theme
  else ggplot(a, aes(x = day, y = exposure_people)) +
    geom_line(linewidth = 0.8, colour = "#b2182b") +
    geom_point(size = 1.6, colour = "#b2182b") +
    scale_x_continuous(breaks = days) +
    scale_y_continuous(labels = function(x)
      format(x, big.mark = " ", scientific = FALSE)) +
    # an EXPECTED head count: the expected number of people living in a
    # cell that an infectious bird reaches that day (sum of P x people).
    # Not infections; the LaTeX legend has to say so, since this figure
    # carries no subtitle.
    labs(x = "day post-infection", y = "expected # of people",
         tag = "D") +
    theme_minimal(base_size = 11) +
    theme(panel.grid.minor = element_blank()) + tag_theme

  p_patch <- if (use_prob)
    patch_prob_bars(pp = pp_dd, cols = bar_cols, title = NULL, subtitle = NULL) +
      labs(tag = "E") + tag_theme
  else patch_bars(pt = pt_dd, cols = bar_cols, title = NULL, subtitle = NULL,
                  # a sum over the patch's cells, not a chance: see
                  # 09 and question 7.23
                  unit_label = "Σ probability over the town's cells") +
    labs(tag = "E") + tag_theme

  g <- wrap_plots(list(wrap_plots(maps, nrow = 1, guides = "collect"),
                       (p_share | p_mass | p_expo | p_patch)),
                  ncol = 1, heights = c(1, 0.82))
  f <- file.path(out_dir, sprintf("fig_urban_%s.png", tag(cs$site)))
  # 300 dpi, not 220 (Anne Scharf, 2026-12-29): the deliverable is printed,
  # and a figure this wide is often zoomed into on screen.
  ggsave(f, g, width = max(17, 3.4 * length(maps) + 2.4), height = 8.6,
         dpi = 300, bg = "white", limitsize = FALSE)
  message("  saved: ", f, "  (panel E is day ", dd, ")")
  gc(verbose = FALSE)
}

cat("\nwritten to ", out_dir, "\n", sep = "")
