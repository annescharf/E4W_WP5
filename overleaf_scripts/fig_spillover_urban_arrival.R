###############################################################################
### Deliverable D5.6 - the urban-arrival figures of the three sites
###
### Authors: Anne K Scharf
###
### Summary:
###   NOT PART OF THE PIPELINE, exactly as fig_spillover_buildup.R is not: this
###   script computes nothing and measures nothing. It redraws what
###   10_urban_arrival_community.R has already written, in the shape the
###   deliverable needs.
###
###   WHY IT EXISTS. Until 2026-12-29 the document included 10's own sheet
###   (`pics/Donana_community_urban.png`) as it comes out of the pipeline:
###   19 x 15.5 inches, six panels, its own bold title and a seven-line
###   subtitle of run settings and caveats. That figure is a diagnostic - it is
###   read on its own, by us - and in a LaTeX document it repeats the caption in
###   another typeface and arrives at \textwidth in unreadable type.
###
###   WHAT CHANGES, and nothing else:
###     - NO FIGURE CARRIES ITS OWN TITLE, and no panel carries a subtitle or a
###       settings line. The caption says what the figure is; the settings are
###       in the text and in 10's CSVs.
###     - THE SHEET IS SPLIT IN TWO (Anne Scharf, 2026-12-29), because six
###       panels do not fit one A4 width:
###         fig_urban_{site}.png      panels A-E: the day maps, the shares by
###                                   degree of urbanisation, the amount in
###                                   town, the people under it, the named
###                                   urban and suburban patches
###         fig_carriers_{site}.pdf   the carriers figure: which species carries
###                                   the virus how far, per day and distance
###                                   band
###       The A-E sheet keeps the letters 10 refers to its panels by, printed
###       in the figure, so a caption can name them. The carriers figure
###       carries NO letter (Anne Scharf, 2026-12-30): it stands alone.
###     - PANELS C AND E ARE PROBABILITIES since 2026-12-29 (Anne Scharf,
###       question 7.23), exactly as in 10 and by 10's own functions: C is the
###       chance an infectious bird is in a cell of each class, three separate
###       lines; E is the chance it is in each named town. A folder whose 07 is
###       older than that day has neither table and both panels fall back to
###       the summed-probability versions, as 10's do.
###     - the map panels are labelled `day d` and nothing else: the shares that
###       10 prints in each panel title are in panel B and in the text.
###     - NOT A DIFFERENCE ANY MORE: what is not a probability - sea, cells
###       outside every species' range and cells that are exactly 0 - is drawn
###       in `grey95`. This figure had it first, as `grey85`, because the mid
###       grey ggplot2 defaults to is nearly as dark as the deep end of the
###       magma palette on paper and an empty panel read as a full one; later
###       the same day Anne Scharf made it the default of the WHOLE
###       project, in scale_fill_prob(). So this script now simply takes the
###       pipeline's colour, and `--na-grey=` overrides it for one run.
###
###   EVERY NUMBER AND EVERY COLOUR IS 10's. The panels are drawn by the same
###   functions from the same files - urban_panel(), zone_curve(),
###   patch_bars(), contribution_bars() of 00_urban_functions.R, on
###   prob_lims_community of 00_kernel_functions.R - so a panel here and a
###   panel of 10's sheet are the same number in the same colour. The surface
###   drawn and measured is the ARRIVAL PROBABILITY, 1 - prod over species of
###   (1 - that species' chance in the cell), as question 7.21 requires.
###
###   IT OPENS NO GHSL LAYER. The town outlines and the patch polygons come
###   from the cache 10 writes beside its tables, which is what 10's own
###   `redraw` reads.
###
###   Input (all already on disk):
###     spillover/results/urban_arrival_community/urban_arrival_community.csv (10)
###     spillover/results/urban_arrival_community/urban_patches_community.csv (10)
###     spillover/results/urban_arrival_community/cache/{site}_outline_{epoch}.gpkg (10)
###     spillover/results/urban_arrival_community/cache/{site}_patches_{epoch}.gpkg (10)
###     spillover/results/urban_arrival_community/cache/{site}_townprob_{epoch}.gpkg (10)
###     spillover/results/community/community_species_urban.csv  (07, panel C)
###     spillover/results/community/community_species_patch.csv  (07, panel E)
###     spillover/results/community/community_patches.csv        (07, panel E)
###
###   --com-dir=, --ua-dir= and --out-dir= point all of that at a trial run
###   instead (2026-12-29).
###
###   IT ALSO DRAWS THE SHOW CASE (`--source=showcase`, Anne Scharf,
###   2026-12-29: "ideally the results of script 10 [now 11] can also be run with
###   fig_spillover_urban_arrival to only have to maintain one code"). 11's
###   urban half measures the same quantities with the same functions as 10, in
###   a folder of its own shape: its four community CASES take the place of
###   10's one variant, its tables are keyed by the start pixel as well as the
###   site, and its rasters and cache sit under the set folder. This script
###   knows that shape and nothing else changes - the panels, the colours, the
###   probability arithmetic and the labels are the ones above. So there is one
###   deliverable figure script for the community and for the show case, and a
###   presentation decision taken for one is taken for both.
###     --source=showcase --sc-dir=spillover/results/show_case_setA
###   The carriers figure does not exist for the show case (11 keeps no species
###   x distance band table), so only `fig_urban_*` is drawn and
###   `--only=carriers` is
###   refused.
###     Input, under --sc-dir=:
###       show_case_urban_arrival.csv, show_case_urban_patches.csv       (11)
###       show_case_species_urban.csv, show_case_species_patch.csv,
###         show_case_patches.csv                            (11, C and E)
###       {site}__{pixel}/run_settings.csv                               (11)
###       {site}__{pixel}/community/{case}_prob_day{d}.tif               (11)
###       cache/{site}_outline_{epoch}.gpkg,
###         cache/{site}__{case}_townprob_{epoch}.gpkg                   (11)
###     spillover/results/community/{site}__{tag}/run_settings.csv            (07)
###     spillover/results/community/{site}__{tag}/{variant}_prob_day{d}.tif   (07)
###     spillover/results/community/community_contribution.csv                (07)
###     spillover/data/europe/Europe.gpkg
###
###   Output: overleaf/local/figures/out/spillover/
###     fig_urban_{site}.png       panels A-E, one file per site
###     fig_carriers_{site}.pdf    the carriers figure (no panel letter), one
###                                file per site
###   The three sites are drawn in the same form, so the document can include
###   one, two or all three and compare them (2026-12-29).
###
###   Run from the project folder (E4W/), after 10:
###     Rscript overleaf_scripts/fig_spillover_urban_arrival.R
###   Options:
###     --sites=Donana,Haringvliet   only these sites (default: all 10 measured)
###     --pixel=p-63375_+368542      the show case only: which start pixel of
###                                  the set folder to draw (default: the
###                                  pixel of show_case_setup.csv)
###     --variant=kernel_hsm_viremia_abund   the variant drawn; must be one 10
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
# --pixel=: the show case only. Which start pixel of the set folder to draw;
# the default is the pixel of spillover/data/show_case_setup.csv (2026-12-30).
want_pixel   <- .arg("pixel", NA_character_)
only         <- strsplit(.arg("only", "all"), ",")[[1]]
# WHICH PIPELINE'S RESULTS (2026-12-29): 10's community folders, or 11's show
# case. The show case names its four cases exactly as 07 names its variants, so
# --variant= picks one in both worlds and the default is the fullest chain in
# both. Everything downstream of the loader is shared.
source_of    <- .arg("source", "community")
if (!source_of %in% c("community", "showcase"))
  stop("--source= is community or showcase, not ", source_of)
show_case    <- source_of == "showcase"
# THE PROJECT'S OWN VALUE since 2026-12-29 (scale_fill_prob(), 00_kernel_
# functions.R): named here rather than left implicit only so that --na-grey=
# can move it for one run. The land outlines are grey45 and the scale bar
# grey20, both legible over it.
na_grey      <- .arg("na-grey", "grey95")
want         <- function(x) "all" %in% only || x %in% only
if (!is.na(only_sites)) only_sites <- trimws(strsplit(only_sites, ",")[[1]])

# WHERE IT READS AND WRITES. The defaults are the pipeline's own folders;
# --com-dir=, --ua-dir= and --out-dir= point the script at a trial run of 07
# and 10 without touching them (2026-12-29).
com_dir  <- .arg("com-dir", file.path("spillover", "results", "community"))
ua_dir   <- .arg("ua-dir", file.path("spillover", "results", "urban_arrival_community"))
# THE SHOW CASE PUTS EVERYTHING IN ONE FOLDER (11): its tables, its cache and
# its {site}__{pixel}/ subfolder with the community rasters. --sc-dir= names
# it; with several sets on disk the default is the first set folder, which is
# named so a run of two sets never writes into one place.
sc_dir   <- .arg("sc-dir", {
  cand <- sort(Sys.glob(file.path("spillover", "results", "show_case*")))
  cand <- cand[file.exists(file.path(cand, "show_case_urban_arrival.csv"))]
  if (length(cand)) cand[1] else file.path("spillover", "results", "show_case")
})
if (show_case) { com_dir <- sc_dir; ua_dir <- sc_dir }
cache_dir <- file.path(ua_dir, "cache")
eu_file  <- file.path("spillover", "data", "europe", "Europe.gpkg")
out_dir  <- .arg("out-dir", file.path("overleaf", "local", "figures", "out", "spillover"))
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

arr_file   <- file.path(ua_dir, if (show_case) "show_case_urban_arrival.csv" else
                                "urban_arrival_community.csv")
patch_file <- file.path(ua_dir, if (show_case) "show_case_urban_patches.csv" else
                                "urban_patches_community.csv")
ctrb_file  <- file.path(com_dir, "community_contribution.csv")

n_bars <- 8L   # the same number of patch bars 10 draws

tag  <- function(x) gsub("[^A-Za-z0-9]+", "_", x)
stag <- function(lon, lat) sprintf("p%+06.0f_%+06.0f", lon * 10000, lat * 10000)

# the letter each panel is referred to by, printed in the figure so the caption
# can name it. 10's own sheet uses the same letters.
tag_theme <- theme(plot.tag = element_text(face = "bold", size = 13))

#-------------------------------------------------------------------------------
# What 10 and 07 left on disk

who <- if (show_case) "11_species_show_case_spread.R" else
  "10_urban_arrival_community.R"
# 11 CALLS THEM CASES, 10 CALLS THEM VARIANTS, and they are the same four
# strings. Renaming the column once here is what lets every line below this
# loader be shared between the two sources.
as_variant <- function(dt) {
  if (!is.null(dt) && "case" %in% names(dt) && !"variant" %in% names(dt))
    data.table::setnames(dt, "case", "variant")
  dt
}
if (!file.exists(arr_file))
  stop(who, " has not been run: no ", arr_file)
arr <- as_variant(fread(arr_file))
arr <- arr[variant == head_variant]
if (!nrow(arr))
  stop(who, " has no rows for ", head_variant, " - measured: ",
       paste(unique(as_variant(fread(arr_file))$variant), collapse = ", "))

patch <- if (file.exists(patch_file))
  as_variant(fread(patch_file))[variant == head_variant] else data.table()
# PANEL F IS A COMMUNITY-ONLY PANEL: it needs a species x distance band x day
# table, which only 07 writes. 11 has no such measurement, so the show case
# draws panels A-E and says so rather than drawing an empty frame.
ctrb  <- if (!show_case && file.exists(ctrb_file)) fread(ctrb_file) else NULL
if (show_case && want("carriers") && !"all" %in% only)
  stop("--only=carriers: the carriers figure does not exist for the show case ",
       "(11 keeps no species x distance band table)")

# the per-species tables panels C and E are built from. 07 writes one pair per
# community folder; 11 writes the same columns per CASE, so they are filtered
# by variant too wherever they are used (mine() below).
sp_urban_file <- file.path(com_dir, if (show_case) "show_case_species_urban.csv"
                                    else "community_species_urban.csv")
sp_patch_file <- file.path(com_dir, if (show_case) "show_case_species_patch.csv"
                                    else "community_species_patch.csv")
patches_file  <- file.path(com_dir, if (show_case) "show_case_patches.csv"
                                    else "community_patches.csv")
suz  <- if (file.exists(sp_urban_file)) as_variant(fread(sp_urban_file)) else NULL
spp  <- if (file.exists(sp_patch_file)) as_variant(fread(sp_patch_file)) else NULL
pkey <- if (file.exists(patches_file)) fread(patches_file) else NULL
# one site's rows of any of them: by site, by the drawn variant when the table
# carries one, and - the show case only - by the start pixel, because its
# tables are keyed by pixel and a set folder can hold more than one
mine <- function(dt, cs) {
  if (is.null(dt) || !nrow(dt)) return(NULL)
  x <- dt[site == cs$site]
  if ("variant" %in% names(x)) x <- x[variant == head_variant]
  if ("start_tag" %in% names(x) && !is.null(cs$start_tag))
    x <- x[start_tag == cs$start_tag]
  if (nrow(x)) x else NULL
}

# the sites come from the folders, as in 10: each carries the run_settings.csv
# that computed its rasters. 11's run_settings.csv names the pixel
# start_lon/start_lat and sits one level down in the set folder, so the two
# are read into the same four columns and everything below is shared.
run_files <- Sys.glob(file.path(com_dir, "*", "run_settings.csv"))
sites <- rbindlist(lapply(run_files, function(f) {
  r <- fread(f, colClasses = c(date = "character"))
  if (show_case)
    data.table(site = r$site[1], lon = r$start_lon[1], lat = r$start_lat[1],
               date = as.character(r$date[1]), hsm_month = r$hsm_month[1],
               n_species = length(strsplit(r$species[1], " \\| ")[[1]]),
               n_dropped = NA_integer_,
               start_tag = sprintf("p%+d_%+d", round(r$start_lon[1] * 1e4),
                                   round(r$start_lat[1] * 1e4)),
               folder = dirname(f))
  else r[, .(site, lon, lat, date = as.character(date), hsm_month, n_species,
             n_dropped, start_tag = NA_character_, folder = dirname(f))]
}), fill = TRUE)
sites <- sites[site %in% unique(arr$site)]
# THE SHOW CASE IS THE PIXEL OF show_case_setup.csv (Anne Scharf, 2026-12-30).
# 11 keeps one folder per start pixel, and a set folder accumulates them: on
# 2026-12-30 two Donana pixels sat side by side, the figure's name carries the
# SET and not the pixel, and the stale folder - a different species set, with
# invented abundances - was overwriting the deliverable's own figure. The
# setup file defines the show case, so its pixel is the one drawn and the rest
# are skipped with a message. --pixel= draws one of the others.
if (show_case) {
  setup_f <- file.path("spillover", "data", "show_case_setup.csv")
  if (!is.na(want_pixel)) {
    sites <- sites[start_tag == want_pixel]
    if (!nrow(sites)) stop("--pixel=", want_pixel, " is not a folder of ", com_dir)
  } else if (file.exists(setup_f)) {
    su <- fread(setup_f)
    su <- unique(su[, .(site, start_tag = sprintf("p%+d_%+d", round(lon * 1e4),
                                                  round(lat * 1e4)))])
    keep <- sites[su, on = .(site, start_tag), nomatch = NULL]
    if (nrow(keep)) {
      drop <- sites[!keep, on = .(site, start_tag)]
      if (nrow(drop))
        message("ignoring ", nrow(drop), " show-case folder(s) whose start pixel ",
                "is not in ", setup_f, ": ", paste(drop$start_tag, collapse = ", "),
                "  (--pixel= to draw one of them)")
      sites <- keep
    } else message("no show-case folder matches the pixel of ", setup_f,
                   " - drawing every folder found")
  }
}
if (!is.na(only_sites[1])) {
  bad <- setdiff(only_sites, sites$site)
  if (length(bad)) stop(who, " has no measured rows for: ",
                        paste(bad, collapse = ", "))
  sites <- sites[site %in% only_sites]
}
if (!nrow(sites)) stop("nothing to draw")
setorder(sites, site)

land <- if (file.exists(eu_file)) vect(eu_file) else NULL

#-------------------------------------------------------------------------------
# One site

for (k in seq_len(nrow(sites))) {
  cs <- sites[k]
  # the day rasters: 07 writes them in {site}__{pixel}/, 11 in
  # {site}__{pixel}/community/ - the file names are the same
  sdir <- if (show_case) file.path(cs$folder, "community") else
    file.path(com_dir, sprintf("%s__%s", tag(cs$site), stag(cs$lon, cs$lat)))
  # the figure's own name, so two sets or two pixels never overwrite each
  # other's deliverable (the lesson of the show-case figures, 2026-12-29)
  fig_tag <- if (show_case)
    sprintf("%s_%s_%s", tag(basename(sc_dir)), tag(cs$site), tag(head_variant)) else
    tag(cs$site)
  a <- mine(arr, cs)
  if (is.null(a)) { warning("no rows for ", cs$site); next }
  setorder(a, day)
  days <- sort(unique(a$day))
  cat(sprintf("%s: %d days, %s %s\n", cs$site, length(days),
              if (show_case) "case" else "variant", head_variant))

  ##-- F: which species carries the virus how far -----------------------------
  if (want("carriers") && !show_case) {
    p_contrib <- contribution_bars(
      contrib = if (is.null(ctrb)) NULL else ctrb[site == cs$site],
      top_n = 8, title = NULL, subtitle = NULL,
      x_label = "distance from the start pixel",
      y_label = "% of that day's community surface")
    # NO PANEL LETTER on this figure (Anne Scharf, 2026-12-30): it stands on
    # its own page as a figure of its own, so there is no neighbouring panel
    # for a letter to distinguish it from. The A-E sheet keeps its letters.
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
    warning("no probability surfaces on disk for ", cs$site, " in ", sdir,
            " - run ", if (show_case) "11" else "07", " again")
    next
  }
  win <- hdr_window(rl = Filter(Negate(is.null), head_r), q = 0.99)

  outl_f <- file.path(cache_dir, sprintf("%s_outline_%s.gpkg", tag(cs$site), ghsl_epoch))
  poly_f <- file.path(cache_dir, sprintf("%s_patches_%s.gpkg", tag(cs$site), ghsl_epoch))
  # the cache is 10's; without it this script would have to open a GHSL layer,
  # which is exactly what the split from the pipeline is meant to avoid
  outline <- if (file.exists(outl_f)) vect(outl_f) else NULL
  patches <- if (file.exists(poly_f)) vect(poly_f) else NULL
  # the polygons of panel E's towns, cached by 10 since 2026-12-29 - and by 11
  # since the same day, per CASE, because each case ranks its own towns
  tp_f    <- file.path(cache_dir, if (show_case)
    sprintf("%s__%s_townprob_%s.gpkg", tag(cs$site), head_variant, ghsl_epoch) else
    sprintf("%s_townprob_%s.gpkg", tag(cs$site), ghsl_epoch))
  townprob <- if (file.exists(tp_f)) vect(tp_f) else NULL
  if (is.null(outline))
    message("  no cached outline for ", cs$site, " - run ",
            if (show_case) "11" else "10",
            " once for this site so that it writes ", outl_f)
  if (is.null(win) && !is.null(outline)) win <- ext(outline)

  ##-- the day panel E speaks for: the same rule as 10 ------------------------
  dd <- if (any(a$mass_built > 0, na.rm = TRUE)) a[which.max(mass_built), day] else
    max(days)
  # PANEL E is the chance an infectious bird is in each town, when 07 has left
  # the two tables it is built from, and the summed bars when it has not - the
  # same fallback as 10 (question 7.23, 2026-12-29). The towns it ranks are the
  # towns the map numbers, matched by POINT and not by `pid`, because a patch
  # id belongs to the window it was made in and 07's window is not 10's.
  spp_i <- mine(spp, cs); pkey_i <- mine(pkey, cs)
  pp_dd <- if (!is.null(spp_i) && !is.null(pkey_i))
    patch_probs(sp_patch = spp_i, patches = pkey_i, day = dd, n = n_bars) else NULL
  use_prob <- !is.null(pp_dd) && nrow(pp_dd) > 0
  pt_i  <- mine(patch, cs)
  pt_dd <- if (!is.null(pt_i))
    pt_i[day == dd][seq_len(min(n_bars, .N))][!is.na(pid)] else data.table()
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
  # HOW MANY SPECIES ARE INFECTIOUS THAT DAY, under the day (Anne Scharf,
  # 2026-12-30). The maps are the one place a reader meets the community, and
  # the count is what explains their shape: the surface grows while species
  # join and collapses when their viraemic windows close, which is why day 5 is
  # paler than day 4 and not an error. 10 has printed it on its own sheet since
  # 2026-12-28 and the deliverable was dropping it with the rest of the title.
  #
  # The numbers are 10's own columns - nothing is recomputed here - and the
  # line is left out when the variant carries no viraemia, because then every
  # bird flies every day and "infectious" names nothing.
  n_inf_of <- function(d) {
    ad <- a[day == d]
    if (!grepl("viremia", head_variant) || !nrow(ad) ||
        !"n_infectious" %in% names(ad) ||
        is.na(ad$n_infectious[1]) || is.na(ad$n_species[1])) return(NULL)
    sprintf("%d of %d species infectious", ad$n_infectious[1], ad$n_species[1])
  }
  maps <- lapply(seq_along(days), function(j) {
    r <- head_r[[j]]
    if (is.null(r)) return(NULL)
    ni <- n_inf_of(days[j])
    p <- urban_panel(r = r,
                     title = if (is.null(ni)) sprintf("Day %d", days[j]) else
                       sprintf("Day %d\n%s", days[j], ni),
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
  suz_i <- mine(suz, cs)
  zp <- if (!is.null(suz_i)) zone_probs(suz_i) else NULL
  # THE AXIS SAYS WHOSE CHANCE IT IS. 07 knows the whole population and uses
  # the eBird index as an exponent; the show case gives every species one bird
  # except in its abundance case, where the abundances are INVENTED. The
  # arithmetic is identical - zone_probs() reads the `abundance` column either
  # way - so only the label changes, and the caption carries the rest.
  one_bird <- show_case && head_variant != "kernel_hsm_viremia_abund"
  p_mass <- if (!is.null(zp) && nrow(zp))
    zone_prob_curve(zp = zp, title = NULL, subtitle = NULL,
                    y_label = if (!grepl("viremia", head_variant))
                      "probability a bird is there" else if (one_bird)
                      "probability an infectious bird is there\n(one bird per species)" else
                      "probability an infectious bird is there",
                    fixed_scale = !one_bird) +
      labs(tag = "C") + tag_theme
  # the fallback is the shared zone_mass_curve() since 2026-12-29, so this
  # figure and the pipeline's cannot drift into two names for one quantity
  else zone_mass_curve(arr = a, title = NULL, subtitle = NULL) +
    labs(tag = "C") + tag_theme
  # ONE KEY FOR B AND C, BETWEEN THEM (Anne Scharf, 2026-12-29). The classes
  # carry a colour as well as a dash since today, so one key serves both; it is
  # panel B's, at B's right edge - between the two panels - and C's copy goes.
  # patchwork's guides = "collect" floats it past panel E instead, where it
  # belongs to nothing.
  p_mass <- p_mass + theme(legend.position = "none")

  p_expo <- if (all(is.na(a$exposure_people)))
    ggplot() + theme_void() + labs(tag = "D") + tag_theme
  else ggplot(a, aes(x = day, y = exposure_people)) +
    geom_line(linewidth = 0.8, colour = "#b2182b") +
    geom_point(size = 1.6, colour = "#b2182b") +
    scale_x_continuous(breaks = days) +
    scale_y_continuous(labels = function(x)
      format(x, big.mark = " ", scientific = FALSE)) +
    # "# of people exposed" (Anne Scharf, 2026-12-29, replacing "expected #
    # of people"): the expected number of people living in a cell that an
    # infectious bird reaches that day, sum of P x people. The quantity is
    # unchanged. EXPOSED is the short word for it - not bitten and not
    # infected - and this figure carries no subtitle, so the LaTeX legend is
    # where that has to be said.
    labs(x = "day post-infection", y = "# of people exposed",
         tag = "D") +
    theme_minimal(base_size = 11) +
    theme(panel.grid.minor = element_blank()) + tag_theme

  p_patch <- if (use_prob)
    patch_prob_bars(pp = pp_dd, cols = bar_cols, title = NULL, subtitle = NULL,
                    x_label = if (!grepl("viremia", head_variant))
                      "probability a bird is in the town" else if (one_bird)
                      "probability an infectious bird is in the town (one per species)"
                      else "probability an infectious bird is in the town",
                    fixed_scale = !one_bird) +
      labs(tag = "E") + tag_theme
  else patch_bars(pt = pt_dd, cols = bar_cols, title = NULL, subtitle = NULL,
                  # a sum over the patch's cells, not a chance: see
                  # 10 and question 7.23
                  unit_label = "Σ probability over the town's cells") +
    labs(tag = "E") + tag_theme

  # THE BOTTOM ROW USES THE WHOLE WIDTH (Anne Scharf, 2026-12-29: "use the
  # space"). Stacked plainly, patchwork aligns the two rows in one grid, so the
  # column the maps' colour bar sits in is held empty under it and B-E are
  # squeezed into what is left - an inch and a half of white down the right
  # edge of a figure that is already tight. wrap_elements() makes the row one
  # element with its own layout, which then fills the page width. The cost is
  # that the row no longer aligns column-by-column with the maps above it,
  # which it never needed to: four panels do not sit under five maps.
  g <- wrap_plots(list(wrap_plots(maps, nrow = 1, guides = "collect"),
                       wrap_elements(full = (p_share | p_mass | p_expo | p_patch))),
                  ncol = 1, heights = c(1, 0.82))
  f <- file.path(out_dir, sprintf("fig_urban_%s.png", fig_tag))
  # 300 dpi, not 220 (Anne Scharf, 2026-12-29): the deliverable is printed,
  # and a figure this wide is often zoomed into on screen.
  ggsave(f, g, width = max(17, 3.4 * length(maps) + 2.4), height = 8.6,
         dpi = 300, bg = "white", limitsize = FALSE)
  message("  saved: ", f, "  (panel E is day ", dd, ")")
  gc(verbose = FALSE)
}

cat("\nwritten to ", out_dir, "\n", sep = "")
