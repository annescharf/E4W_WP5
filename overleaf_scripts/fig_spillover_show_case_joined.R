###############################################################################
### Deliverable D5.7 - the show case on ONE sheet: the four community cases
### and the measurement panels under them
###
###   Anne Scharf, 2026-12-30: "create a script that joins these into one for
###   the overleaf", naming 11's four community files
###
###       {site}__community__case1_kernel.png
###       {site}__community__case2_kernel_hsm.png
###       {site}__community__case3_kernel_hsm_viremia.png
###       {site}__community__case4_kernel_hsm_viremia_abundance.png
###
###   and the deliverable's urban figure of the same show case
###   (fig_urban_show_case_{site}_{case}.png), with
###
###       "the maps should all have the same zoom in level as the maps of
###        fig_urban_show_case_Donana_kernel_hsm_viremia_abund"
###
###   THIS SCRIPT COMPUTES NOTHING. Like the rest of overleaf_scripts/, it
###   reads what 11 has already written and redraws it with the pipeline's own
###   functions (urban_panel(), zone_curve(), zone_probs()/zone_prob_curve(),
###   patch_probs()/patch_prob_bars() of spillover/scripts/00_urban_functions.R,
###   on prob_lims_community), so a panel here and a panel of 11's own sheets
###   are the same number in the same colour. What changes is the presentation:
###   no title, no settings lines, one window, one page.
###
###   THE SHEET IS THE FOUR CASE ROWS, AND NOTHING ELSE (Anne Scharf,
###   2026-12-31):
###     A  case 1, kernel alone .......... the day maps
###     B  case 2, + habitat suitability . the day maps
###     C  case 3, + viraemia ............ the day maps
###     D  case 4, + abundance ........... the day maps
###   The maps carry the coastline, the scale bar, the start cross and the
###   surface - NO SETTLEMENT LAYER and no numbered towns. The cases say what
###   each data set does to where the birds are; the urban reading of the same
###   run is the urban figure's subject, and an outline around every town in
###   the window is the part of it that does not belong here.
###
###   --with-measurement adds the four measurement panels of the head case
###   under the rows, lettered E-H (they are the urban figure's B-E; one
###   figure gets one run of letters, so a caption must name them as printed):
###     E  the share of each day's surface on urban / suburban / rural cells
###     F  the probability that an infectious bird is in a cell of each class
###     G  the people under the surface
###     H  the towns of the peak day
###   --with-urban puts the settlement outline back on the maps, and the
###   numbered towns of panel H on the head case's peak day. Panel A of the
###   urban figure is never repeated here: it is row D.
###
###   ONE WINDOW FOR ALL TWENTY MAPS (Anne Scharf, 2026-12-30). 11 draws case 1
###   in a wider window of its own and cases 2-4 in a shared one, so its four
###   files cannot be put side by side without a reader taking a re-zoom for a
###   result. Here every row is drawn in the SAME window, and it is the window
###   the urban figure uses: the box around the smallest set of cells holding
###   `--win-q` (0.99) of the head case's surface, over all its days
###   (hdr_window(), 00_kernel_functions.R), which is exactly what
###   fig_spillover_urban_arrival.R passes to coord_sf(). The cost is stated
###   rather than hidden: the kernel row (case 1) reaches far beyond that box,
###   so what row A shows is its centre and not its extent - the radii figure
###   of fig_spillover_show_case.R is where the extent is read. --win-case=
###   and --win-q=max draw the whole of it instead.
###
###   WHICH RUN. 11 writes one folder per start pixel, and a set folder can
###   hold several. The default is the folder whose start pixel is the one in
###   spillover/data/show_case_setup.csv - i.e. the pixel of the CURRENT show
###   case, the four species of that file - so a stale folder beside it is
###   ignored rather than drawn. --pixel= names another one.
###
###   Input (under --dir=, default the first spillover/results/show_case*
###   folder that has show_case_urban_arrival.csv):
###     {site}__{pixel}/run_settings.csv
###     {site}__{pixel}/community/{case}_prob_day{d}.tif
###     show_case_urban_arrival.csv, show_case_urban_patches.csv
###     show_case_species_urban.csv, show_case_species_patch.csv,
###     show_case_patches.csv
###     cache/{site}_outline_{epoch}.gpkg,
###     cache/{site}__{case}_townprob_{epoch}.gpkg
###     spillover/data/europe/Europe.gpkg
###     spillover/data/show_case_setup.csv   (which pixel is the current one)
###
###   Output: overleaf/local/figures/out/spillover/
###     fig_showcase_joined_{site}_{pixel}.png
###
###   Run from the project folder (E4W/), after 11:
###     Rscript overleaf_scripts/fig_spillover_show_case_joined.R
###   Options:
###     --dir=            the set folder (default: the first show_case* with
###                       show_case_urban_arrival.csv)
###     --pixel=          the start tag, e.g. p-63375_+368542 (default: the
###                       pixel of show_case_setup.csv)
###     --sites=          only these sites (default: every one in the folder)
###     --head=           the case the measurement panels and the window come
###                       from (default kernel_hsm_viremia_abund)
###     --cases=          the rows, in order (default: the four 11 writes)
###     --win-case=       take the window from this case instead of --head=
###     --win-q=0.99      the share of the surface the window has to hold;
###                       --win-q=max draws the whole surface
###     --with-measurement  add panels E-H under the rows
###     --with-urban        draw the settlement outline on the maps, and the
###                       numbered towns on the head case's peak day
###     --days=2:4        only these days
###     --out-dir=, --dpi=300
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

sc_dir <- .arg("dir", {
  cand <- sort(Sys.glob(file.path("spillover", "results", "show_case*")))
  cand <- cand[file.exists(file.path(cand, "show_case_urban_arrival.csv"))]
  if (length(cand)) cand[1] else file.path("spillover", "results", "show_case")
})
head_case  <- .arg("head", "kernel_hsm_viremia_abund")
win_case   <- .arg("win-case", head_case)
win_q      <- .arg("win-q", "0.99")
want_pixel <- .arg("pixel", NA_character_)
only_sites <- .arg("sites", NA_character_)
if (!is.na(only_sites)) only_sites <- trimws(strsplit(only_sites, ",")[[1]])
cases <- trimws(strsplit(.arg("cases", paste(
  "kernel", "kernel_hsm", "kernel_hsm_viremia", "kernel_hsm_viremia_abund",
  sep = ",")), ",")[[1]])
only_days <- .arg("days", NA_character_)
# THE SHEET IS THE MAPS ALONE (Anne Scharf, 2026-12-31): the four case rows,
# without the measurement panels under them and without the settlement layer
# on the maps. The cases are a statement about where the birds are and what
# each data set does to that surface; the urban reading of the same run is the
# urban figure's job, and a blue outline over every town in the window is
# exactly the part of it that does not belong here. Both are one flag away.
with_meas  <- "--with-measurement" %in% .args
with_urban <- "--with-urban" %in% .args
out_dir   <- .arg("out-dir", file.path("overleaf", "local", "figures", "out", "spillover"))
dpi       <- as.numeric(.arg("dpi", "300"))
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

cache_dir <- file.path(sc_dir, "cache")
eu_file   <- file.path("spillover", "data", "europe", "Europe.gpkg")
setup_f   <- file.path("spillover", "data", "show_case_setup.csv")
n_bars    <- 8L   # the same number of town bars 10, 11 and the urban figure draw

tag  <- function(x) gsub("[^A-Za-z0-9]+", "_", x)
stag <- function(lon, lat) sprintf("p%+06.0f_%+06.0f", lon * 10000, lat * 10000)
tag_theme <- theme(plot.tag = element_text(face = "bold", size = 13))

# what each row is, for its label. The strings are the figure's, not the
# pipeline's: 11 names the cases, this names what each one ADDS to the one
# above, which is the point of putting them on one sheet.
case_label <- c(
  kernel                   = "case 1\nmovement kernel",
  kernel_hsm               = "case 2\n+ habitat suitability",
  kernel_hsm_viremia       = "case 3\n+ viraemia",
  kernel_hsm_viremia_abund = "case 4\n+ abundance")

#-------------------------------------------------------------------------------
# What 11 left on disk

arr_file <- file.path(sc_dir, "show_case_urban_arrival.csv")
if (!file.exists(arr_file))
  stop("11_species_show_case_spread.R has not been run: no ", arr_file)

as_variant <- function(dt) {   # 11 calls them cases, 10 calls them variants
  if (!is.null(dt) && "case" %in% names(dt) && !"variant" %in% names(dt))
    data.table::setnames(dt, "case", "variant")
  dt
}
rd <- function(f) if (file.exists(f)) as_variant(fread(f)) else NULL

arr   <- rd(arr_file)
patch <- rd(file.path(sc_dir, "show_case_urban_patches.csv"))
suz   <- rd(file.path(sc_dir, "show_case_species_urban.csv"))
spp   <- rd(file.path(sc_dir, "show_case_species_patch.csv"))
pkey  <- if (file.exists(file.path(sc_dir, "show_case_patches.csv")))
  fread(file.path(sc_dir, "show_case_patches.csv")) else NULL
land  <- if (file.exists(eu_file)) vect(eu_file) else NULL

# THE PIXEL OF THE CURRENT SHOW CASE. The setup file is what defines the show
# case - its four species and the pixel they are flown from - so the folder
# that matches it is the one to draw, whatever else is lying in the set folder
# from an earlier set (2026-12-30).
setup <- if (file.exists(setup_f)) fread(setup_f) else NULL
setup_tags <- if (!is.null(setup) && nrow(setup))
  unique(setup[, .(site, start_tag = stag(lon, lat))]) else NULL

run_files <- Sys.glob(file.path(sc_dir, "*", "run_settings.csv"))
if (!length(run_files))
  stop("no run_settings.csv under ", sc_dir, " - run 11 first")
sites <- rbindlist(lapply(run_files, function(f) {
  r <- fread(f, colClasses = c(date = "character"))
  data.table(site = r$site[1], lon = r$start_lon[1], lat = r$start_lat[1],
             start_tag = stag(r$start_lon[1], r$start_lat[1]),
             written = r$written[1], folder = dirname(f))
}), fill = TRUE)

if (!is.na(want_pixel)) {
  sites <- sites[start_tag == want_pixel]
  if (!nrow(sites)) stop("--pixel=", want_pixel, " is not a folder of ", sc_dir)
} else if (!is.null(setup_tags)) {
  keep <- sites[setup_tags, on = .(site, start_tag), nomatch = NULL]
  if (nrow(keep)) {
    dropped <- sites[!keep, on = .(site, start_tag)]
    if (nrow(dropped))
      message("ignoring ", nrow(dropped), " folder(s) whose start pixel is not ",
              "in ", setup_f, ": ", paste(dropped$start_tag, collapse = ", "),
              "  (--pixel= to draw one of them)")
    sites <- keep
  } else {
    message("no folder matches the pixel of ", setup_f,
            " - drawing every folder found")
  }
}
if (!is.na(only_sites[1])) sites <- sites[site %in% only_sites]
if (!nrow(sites)) stop("no show-case run to draw in ", sc_dir)

# one run's rows of a table: by site, by the start pixel (a set folder can hold
# more than one) and, where the table carries one, by the case
# `vrt`, not `variant`: inside dt[...] an argument named like a column is the
# COLUMN, so `variant == variant` is true of every row and the four cases come
# back as one (caught on the first run of this script, 2026-12-30).
mine <- function(dt, cs, vrt = NULL) {
  if (is.null(dt) || !nrow(dt)) return(NULL)
  stag_i <- cs$start_tag
  x <- dt[site == cs$site]
  if ("start_tag" %in% names(x)) x <- x[start_tag == stag_i]
  if (!is.null(vrt) && "variant" %in% names(x)) x <- x[variant == vrt]
  if (nrow(x)) x else NULL
}

#-------------------------------------------------------------------------------
# One run

for (k in seq_len(nrow(sites))) {
  cs   <- sites[k]
  sdir <- file.path(cs$folder, "community")
  a_head <- mine(arr, cs, head_case)
  if (is.null(a_head)) { warning("no ", head_case, " rows for ", cs$site); next }
  setorder(a_head, day)

  days_of <- function(case) {
    ff <- Sys.glob(file.path(sdir, sprintf("%s_prob_day*.tif", case)))
    sort(as.integer(sub(".*_prob_day([0-9]+)\\.tif$", "\\1", ff)))
  }
  days <- days_of(head_case)
  if (!is.na(only_days)) {
    sel  <- eval(parse(text = only_days))
    days <- days[days %in% sel]
  }
  if (!length(days)) { warning("no day rasters for ", cs$site); next }

  read_day <- function(case, d) {
    f <- file.path(sdir, sprintf("%s_prob_day%d.tif", case, d))
    if (file.exists(f)) rast(f) else NULL
  }

  ##-- THE ONE WINDOW --------------------------------------------------------
  # the urban figure's own rule and the urban figure's own value: the box
  # around the smallest set of cells holding win_q of the surface, over all
  # the days drawn. Every row below is drawn in it.
  win <- if (identical(win_q, "max")) {
    e <- NULL
    for (d in days) { r <- read_day(win_case, d); if (!is.null(r))
      e <- if (is.null(e)) ext(r) else union(e, ext(r)) }
    e
  } else {
    rl <- Filter(Negate(is.null), lapply(days, function(d) read_day(win_case, d)))
    if (length(rl)) hdr_window(rl = rl, q = as.numeric(win_q)) else NULL
  }
  outl_f  <- file.path(cache_dir, sprintf("%s_outline_%s.gpkg", tag(cs$site), ghsl_epoch))
  # read whatever the cache holds: the settlement outline is the fallback
  # window even when it is not drawn
  outline_any <- if (file.exists(outl_f)) vect(outl_f) else NULL
  outline <- if (with_urban) outline_any else NULL
  if (is.null(win) && !is.null(outline_any)) win <- ext(outline_any)
  if (is.null(win)) { warning("no window for ", cs$site); next }
  cat(sprintf("%s %s: %d days, window %.0f x %.0f km (%s of %s)\n",
              cs$site, cs$start_tag, length(days),
              (xmax(win) - xmin(win)) * 111.32 *
                cos(mean(c(ymin(win), ymax(win))) * pi / 180),
              (ymax(win) - ymin(win)) * 110.57, win_q, win_case))

  ##-- the towns of the head case's peak day ---------------------------------
  # the same day and the same rule as the urban figure, so a number on the map
  # of row D and a bar of panel H are the same town
  dd <- if (any(a_head$mass_built > 0, na.rm = TRUE))
    a_head[which.max(mass_built), day] else max(days)
  # the towns are read only where something draws them: the numbered patches
  # on the head case's map (--with-urban) or the bars of panel H
  # (--with-measurement)
  tp_f <- file.path(cache_dir, sprintf("%s__%s_townprob_%s.gpkg",
                                       tag(cs$site), head_case, ghsl_epoch))
  townprob <- if ((with_urban || with_meas) && file.exists(tp_f)) vect(tp_f) else NULL
  spp_i  <- if (with_urban || with_meas) mine(spp, cs, head_case) else NULL
  pkey_i <- mine(pkey, cs)
  pp_dd  <- if (!is.null(spp_i) && !is.null(pkey_i))
    patch_probs(sp_patch = spp_i, patches = pkey_i, day = dd, n = n_bars) else NULL
  use_prob <- !is.null(pp_dd) && nrow(pp_dd) > 0
  pt_i  <- mine(patch, cs, head_case)
  pt_dd <- if (!is.null(pt_i))
    pt_i[day == dd][seq_len(min(n_bars, .N))][!is.na(pid)] else data.table()
  mk <- if (use_prob) pp_dd[, .(lon, lat)] else
    if (nrow(pt_dd)) pt_dd[, .(lon, lat)] else data.table()
  bar_cols <- patch_cols(nrow(mk))
  hi_labs <- if (nrow(mk))
    data.frame(x = mk$lon, y = mk$lat,
               label = as.character(seq_len(nrow(mk))), col = bar_cols) else NULL
  hi <- NULL
  polys <- if (use_prob) townprob else NULL
  if (nrow(mk) && !is.null(polys) && length(polys)) {
    pv  <- terra::vect(as.matrix(mk[, .(lon, lat)]), type = "points",
                       crs = terra::crs(polys))
    rel <- terra::relate(pv, polys, "within")
    idx <- apply(rel, 1, function(z) if (any(z)) which(z)[1] else NA_integer_)
    ok  <- !is.na(idx)
    if (any(ok)) { hi <- polys[idx[ok], ]; hi$col <- bar_cols[ok] }
  }

  ##-- A-D: one row of day maps per case -------------------------------------
  # HOW MANY SPECIES ARE INFECTIOUS THAT DAY goes under the day, as in the
  # urban figure, and only where it names something: in cases 1 and 2 every
  # bird flies every day.
  n_inf_of <- function(case, d) {
    ad <- mine(arr, cs, case)
    ad <- if (is.null(ad)) NULL else ad[day == d]
    if (!grepl("viremia", case) || is.null(ad) || !nrow(ad) ||
        !"n_infectious" %in% names(ad) ||
        is.na(ad$n_infectious[1]) || is.na(ad$n_species[1])) return(NULL)
    sprintf("%d of %d species infectious", ad$n_infectious[1], ad$n_species[1])
  }

  # the row's label, in its own narrow first column. Centred in the cell:
  # right-aligned text at x = 1 is drawn outside it and the png cuts it off.
  row_label <- function(txt) ggplot() +
    annotate("text", x = 0.5, y = 0.5, label = txt, hjust = 0.5, vjust = 0.5,
             size = 3.1, lineheight = 1.25) +
    scale_x_continuous(limits = c(0, 1)) +
    scale_y_continuous(limits = c(0, 1)) + theme_void()

  have <- cases[vapply(cases, function(cse) length(days_of(cse)) > 0, TRUE)]
  if (!length(have)) { warning("no case rasters for ", cs$site); next }
  letters_row <- LETTERS[seq_along(have)]

  cells <- list()
  for (i in seq_along(have)) {
    cse <- have[i]
    cells[[length(cells) + 1]] <- row_label(
      if (cse %in% names(case_label)) case_label[[cse]] else cse)
    for (j in seq_along(days)) {
      d <- days[j]
      r <- read_day(cse, d)
      if (is.null(r)) { cells[[length(cells) + 1]] <- ggplot() + theme_void(); next }
      ni <- n_inf_of(cse, d)
      # THE DAY IS NAMED ON THE TOP ROW ONLY: five columns, four rows, one
      # meaning per column - repeating "Day 3" four times costs a line of
      # height each time. The infectious count is per row and stays.
      ttl <- paste(c(if (i == 1) sprintf("Day %d", d), ni), collapse = "\n")
      p <- urban_panel(r = r, title = if (nzchar(ttl)) ttl else NULL,
                       lims = prob_lims_community, win = win, outline = outline,
                       land = land, centre = c(cs$lon, cs$lat),
                       mark_start = (j == 1),
                       # the towns are the head case's, so they are drawn on
                       # the head case's row and on its peak day only
                       highlight = if (with_urban && cse == head_case && d == dd)
                         hi else NULL,
                       highlight_labs = if (with_urban && cse == head_case && d == dd)
                         hi_labs else NULL,
                       fill_name = prob_fill_name())
      if (j == 1) p <- p + labs(tag = letters_row[i]) + tag_theme
      cells[[length(cells) + 1]] <- p
    }
  }
  maps <- wrap_plots(cells, ncol = length(days) + 1L,
                     widths = c(0.42, rep(1, length(days))),
                     guides = "collect")

  ##-- E-H: the measurement panels of the head case --------------------------
  # the urban figure's B-E, by the same functions with the same labels and the
  # same fallbacks (00_urban_functions.R), so the two figures cannot drift
  a <- a_head
  one_bird <- head_case != "kernel_hsm_viremia_abund"   # cases 1-3 fly one bird
  lets <- LETTERS[length(have) + seq_len(4)]
  if (with_meas) {

  p_share <- zone_curve(arr = a, title = NULL, subtitle = NULL,
                        show_variant = FALSE, caption = NULL,
                        y_label = "% of the day's surface") +
    labs(tag = lets[1]) + tag_theme

  suz_i <- mine(suz, cs, head_case)
  zp <- if (!is.null(suz_i)) zone_probs(suz_i) else NULL
  p_mass <- if (!is.null(zp) && nrow(zp))
    zone_prob_curve(zp = zp, title = NULL, subtitle = NULL,
                    y_label = if (!grepl("viremia", head_case))
                      "probability a bird is there" else if (one_bird)
                      "probability an infectious bird is there\n(one bird per species)" else
                      "probability an infectious bird is there",
                    fixed_scale = !one_bird) + labs(tag = lets[2]) + tag_theme
  else zone_mass_curve(arr = a, title = NULL, subtitle = NULL) +
    labs(tag = lets[2]) + tag_theme
  # ONE KEY FOR THE TWO CURVE PANELS, at the first one's right edge, as in the
  # urban figure: collected, it floats past the bars and belongs to nothing
  p_mass <- p_mass + theme(legend.position = "none")

  p_expo <- if (all(is.na(a$exposure_people)))
    ggplot() + theme_void() + labs(tag = lets[3]) + tag_theme
  else ggplot(a, aes(x = day, y = exposure_people)) +
    geom_line(linewidth = 0.8, colour = "#b2182b") +
    geom_point(size = 1.6, colour = "#b2182b") +
    scale_x_continuous(breaks = days) +
    scale_y_continuous(labels = function(x)
      format(x, big.mark = " ", scientific = FALSE)) +
    labs(x = "day post-infection", y = "# of people exposed", tag = lets[3]) +
    theme_minimal(base_size = 11) +
    theme(panel.grid.minor = element_blank()) + tag_theme

  p_patch <- if (use_prob)
    patch_prob_bars(pp = pp_dd, cols = bar_cols, title = NULL, subtitle = NULL,
                    x_label = if (!grepl("viremia", head_case))
                      "probability a bird is in the town" else if (one_bird)
                      "probability an infectious bird is in the town (one per species)"
                      else "probability an infectious bird is in the town",
                    fixed_scale = !one_bird) + labs(tag = lets[4]) + tag_theme
  else patch_bars(pt = pt_dd, cols = bar_cols, title = NULL, subtitle = NULL,
                  unit_label = "Σ probability over the town's cells") +
    labs(tag = lets[4]) + tag_theme

  }   # if (with_meas)

  ##-- the sheet -------------------------------------------------------------
  # THE BOTTOM ROW USES THE WHOLE WIDTH (as in the urban figure, 2026-12-29):
  # wrap_elements() gives it its own layout, so patchwork stops holding the
  # maps' colour-bar column empty underneath it.
  g <- if (!with_meas) maps else
    wrap_plots(list(maps,
                       wrap_elements(full = ((p_share | p_mass | p_expo | p_patch) +
                         # the town panel gets the wider share: its bars carry a
                         # name and a distance on the left and the longest axis
                         # title in the sheet underneath, which an equal quarter
                         # of the page cuts off at the right edge
                         plot_layout(widths = c(1, 1, 1, 1.6))))),
               ncol = 1, heights = c(length(have), 0.95))

  f <- file.path(out_dir, sprintf("fig_showcase_joined_%s_%s.png",
                                  tag(cs$site), tag(cs$start_tag)))
  ggsave(f, g,
         # wide enough for panel H's axis title, which is the longest line in
         # the sheet and is cut off by a narrower page
         width  = max(17, 3.3 * length(days) + 4.0),
         height = 3.0 * length(have) + if (with_meas) 3.4 else 0.6,
         dpi = dpi, bg = "white", limitsize = FALSE)
  message("  saved: ", f,
          if (with_meas) paste0("  (panels ", paste(lets, collapse = ""),
                                " are case ", head_case, ", day ", dd,
                                " for the towns)") else "  (the case rows alone)")
  gc(verbose = FALSE)
}

cat("\nwritten to ", out_dir, "\n", sep = "")
