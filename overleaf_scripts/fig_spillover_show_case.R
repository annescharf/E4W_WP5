### E4Warning
### Spillover - figures for the deliverable
### THE SHOW CASE, ALL SPECIES ON ONE SHEET: one figure per case, species down
### the page and days across it
### Authors: Anne K Scharf
###
### Summary:
###   `11_species_show_case_spread.R` writes ONE FILE PER SPECIES AND CASE,
###   because the cases are discussed one at a time on a slide. The deliverable
###   needs the other cut (Anne Scharf, 2026-12-29): *"a plot putting together
###   the plots of the different species when only including kernel, and then
###   when including kernel+hsm, and so on"* - the six species side by side,
###   once per case, so the reader sees what one data set does to all of them
###   at once.
###
###   It computes NOTHING. It reads the rasters 11 has already written and
###   redraws them with the pipeline's own colour scale
###   (`prob_lims_species`, `scale_fill_prob()`, `00_kernel_functions.R`), so a
###   panel here and a panel of 11's own sheet are the same number in the same
###   colour.
###
###   THREE FIGURES, one per case of 11, each species x day:
###     fig_showcase_kernel.png              the kernel alone
###     fig_showcase_kernel_hsm.png          + habitat suitability
###     fig_showcase_kernel_hsm_viremia.png  + P(s) x f(s,d)
###   and two more, the same grid for the ROOST chain (drawn by default since
###   2026-12-29, --no-roost skips them):
###     fig_showcase_roost_kernel.png, fig_showcase_roost_kernel_hsm.png
###   The roost pair answers a different question from the three above: a day
###   map is reach_d = roost_d (*) K_move, a read-out that nothing is ever
###   chained from, while roost_d = roost_{d-1} (*) K_roost is where the bird
###   SLEEPS and so where the next day starts. There is no viraemic roost
###   figure: the roost chain carries no epidemiological weight.
###   A setup file that marks species sets (the file held two of them for a
###   few hours on 2026-12-29) puts the set in the name - fig_showcase_setB_*
###   - because two sets are two different show cases and would otherwise
###   overwrite each other. The file holds one set of five, so the plain
###   names are what a run writes.
###
###   WHAT THE COLOUR IS, and it is not one quantity across the three files
###   (the rule of 2026-12-28): cases 1 and 2 colour p_d, the chance the BIRD
###   is in the cell; case 3 colours p_d x P(s) x f(s,d), the chance a bird is
###   there AND infectious that day. Each figure is one case, so each carries
###   the colour bar that belongs to it and the ambiguity of the build-up
###   figure's shared bar does not arise. The numeric range is the same in all
###   of them.
###
###   THE ROWS ARE ORDERED BY ROLE, not as the setup file lists them (Anne
###   Scharf, 2026-12-29): medium step, long step, heavy tail, and within each
###   class the faithful roost above the loose one, so the page reads from the
###   bird that stays to the bird that goes. The current set fills each of
###   four roles once. --order=file restores the setup file's order.
###
###   EVERY ROW HAS ITS OWN WINDOW by default (--window=species), the 99 %
###   box of that species' KERNEL surface on the last drawn day, 5 % wider.
###   The six species differ by a factor of 30 in daily step - *Pernis
###   apivorus* reaches 20 times as far as *Turdus merula* - so one window for
###   all of them draws the blackbird as a dot. The row is the SAME window in
###   all three files, so what habitat and viraemia take away is visible as
###   shrinking and fading, and every panel carries a scale bar.
###   --window=shared puts all species in one window when size is the point
###   being made.
###
###   THE ROW LABEL IS THE SPECIES AND ITS ROLE, and nothing else (Anne
###   Scharf, 2026-12-30): the name in italics over the movement type it was
###   picked for, "heavy tail, low fidelity". The radii that used to stand
###   under it - 99, 90 and 50 % of the day's mass, first day to last - are a
###   table's job, not a map label's, and they are now a figure of their own,
###   fig_showcase_radii.png, where a reader can see them grow instead of
###   reading two numbers per row. `--reach-labels` puts them back under the
###   name for a working copy; --quantiles= then still chooses which.
###
###   THE RADII FIGURE (fig_showcase_radii.png) is one panel per case, the
###   radius holding 50 % and 90 % of that day's surface against the day, one
###   line per species, on a logarithmic axis because the four span three
###   orders of magnitude. It says in one page what the maps say in five: who
###   spreads, how fast, and what habitat and viraemia do to that. The roost
###   panels measure the ROOST surface, the one the next day starts from.
###   In the viraemic case a day with P x f = 0 has no surface and no point.
###
###   NO FIGURE CARRIES A TITLE: these go into LaTeX, where the caption says
###   what the figure is (the rule of this folder).
###
###   Input (all already on disk, from a run of 11):
###     spillover/results/show_case_set{A|B}/{site}__{pixel}/{species}/{case}_{kind}_day{d}.tif
###       11 writes one folder per species set (2026-12-29); every
###       show_case* folder is searched and --set= picks among them
###       kind = "prob" for the viraemic case, "reach" otherwise - 11's rule,
###       and "roost" for the two roost figures
###     .../{site}__{pixel}/run_settings.csv
###       which set of species the folder holds, and the pixel
###     .../show_case_species_stats.csv   the one in THAT set's folder
###       dist_q99_km (the windows), epi_weight_prob (P x f per panel),
###       n_days_own
###     spillover/data/show_case_setup.csv    the role of each species
###     spillover/data/europe/Europe.gpkg     the coastline
###
###   Output: overleaf/local/figures/out/spillover/fig_showcase_{case}_winmax.png
###             the deliverable figures: the whole surface of each row
###           overleaf/local/figures/out/spillover/fig_showcase_{case}.png
###             the 99 % box, only with --window-q=99
###           overleaf/local/figures/out/spillover/fig_showcase_radii.png
###
###   Run from the project folder (E4W/), after 11:
###     Rscript overleaf_scripts/fig_spillover_show_case.R
###   Options:
###     --set=B            which run folder: the species set of 11's
###                        run_settings.csv. Default: the only folder there is,
###                        or the newest if there are several
###     --dir=...          that folder by path, instead of --set=
###     --days=1:5         the day columns. Default: every day 11 wrote
###     --window=species   one window per species row (default), or `shared`
###     --quantiles=max,99,90,50  what the row label reports, in this order:
###                        `max` is the FARTHEST CELL the surface reaches and
###                        the numbers are shares of the probability mass. 11
###                        measures 50, 90, 95 and 99 for the day surface, 50,
###                        90 and 99 for the roost one, and no maximum for the
###                        roost. `--quantiles=max,99` for two lines
###     --window-q=max     which box each row is drawn in, as a COMMA LIST:
###                        50, 90, 95, 99 or `max`. DEFAULT: max alone
###                        (2026-12-30), the figures the deliverable uses.
###                        `max` is the box holding that row's whole coloured
###                        surface, fitted to the shape of the cell, so the
###                        map fills the panel; a heavy tail is OUTSIDE the
###                        99 % box by construction and invisible there.
###                        --window-q=99 writes the tighter set instead,
###                        --window-q=99,max both in one run. A window other
###                        than 99 is in the file name
###                        (fig_showcase_kernel_winmax.png); 99 keeps the
###                        plain fig_showcase_kernel.png
###     --order=roles      the row order: `roles` (default - medium, long,
###                        heavy tail, the faithful roost of each pair above
###                        the loose one) or `file`, the setup file's order
###     --cumulative       add the "any day of the window" column (an upper
###                        bound: it treats the days as independent, 3.16)
###     --no-roost         skip the two roost figures (they are drawn by
###                        default; --roost is accepted and does nothing)
###     --reach-labels     put the reach numbers back under the species name
###                        (the pre-2026-12-30 label; --quantiles= chooses
###                        which lines). The deliverable figures do not use it
###     --no-radii         skip fig_showcase_radii.png
###     --dpi=200          the raster resolution of the png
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

# 11 WRITES ONE FOLDER PER SPECIES SET (2026-12-29): show_case_setA,
# show_case_setB, and the plain show_case for a run that took no set from the
# setup file. All of them are searched, and the stats table of a run is the
# one at the top of ITS folder.
show_dirs  <- Sys.glob(file.path("spillover", "results", "show_case*"))
show_dirs  <- show_dirs[dir.exists(show_dirs)]
setup_file <- file.path("spillover", "data", "show_case_setup.csv")
eu_file    <- file.path("spillover", "data", "europe", "Europe.gpkg")
out_dir    <- file.path("overleaf", "local", "figures", "out", "spillover")
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

set_arg    <- .arg("set", NA_character_)
dir_arg    <- .arg("dir", NA_character_)
days_arg   <- .arg("days", NA_character_)
win_mode   <- .arg("window", "species")
order_mode <- .arg("order", "roles")
# WHICH SHARES OF THE SURFACE the row label reports, biggest first. 11 measures
# 50, 90, 95 and 99 % of the day surface and 50, 90 and 99 % of the roost one
# `max` is a token of its own: the FARTHEST CELL the surface reaches
# (`max_dist_km`), which is the one number that shows a heavy tail. The 99 %
# radius of Gallinago gallinago is 45 km on its last day and its farthest cell
# is 744 km out; Turdus merula, a medium-step bird, reaches 36 and 107. The
# ratio of the two is the tail, and without this line no figure carried it
# (Anne Scharf, 2026-12-29).
q_tok      <- trimws(strsplit(.arg("quantiles", "max,99,90,50"), ",")[[1]])
show_max   <- "max" %in% tolower(q_tok)
quantiles  <- as.numeric(q_tok[tolower(q_tok) != "max"])
if (anyNA(quantiles) || any(quantiles <= 0 | quantiles >= 100))
  stop("--quantiles= is a comma-separated list of shares in %, and the word ",
       "`max` for the farthest cell, e.g. max,99,50")
if (!length(quantiles) && !show_max)
  stop("--quantiles= asks for nothing")

# WHICH BOX THE ROW IS DRAWN IN (Anne Scharf, 2026-12-29). The default is the
# 99 % box, and a heavy-tailed species then has its tail outside the panel by
# construction - Gallinago gallinago reaches 16 times further than the window
# it is drawn in. `--window-q=max` draws the whole surface instead, at the
# price that the bulk of a heavy-tailed row becomes a dot.
# A COMMA LIST, AND `max` ALONE BY DEFAULT (Anne Scharf, 2026-12-30: "for the
# deliverable only the winmax plots are needed"). The 99 % box cuts the heavy
# tail off by construction, which is the one thing these figures are for, so
# the tighter windows are now asked for rather than always made:
# --window-q=99 writes them, --window-q=99,max writes both sets in one run.
# A window other than 99 carries `_win{q}` in the file name; 99 keeps the plain
# name, so the two sets never overwrite each other.
win_qs     <- trimws(strsplit(tolower(.arg("window-q", "max")), ",")[[1]])
win_qs     <- win_qs[nzchar(win_qs)]
if (!length(win_qs) || !all(win_qs %in% c("50", "90", "95", "99", "max")))
  stop("--window-q= is a comma-separated list of 50, 90, 95, 99 and max")
win_qs     <- unique(win_qs)
# the window in force while a figure is drawn; set_window() below moves it
win_q      <- win_qs[1]
win_tag    <- ""
dpi        <- as.numeric(.arg("dpi", "200"))
draw_cum   <- "--cumulative" %in% .args
# THE ROOST FIGURES ARE DRAWN BY DEFAULT since Anne Scharf asked for them as
# deliverables (2026-12-29): "two plots showing the roosts just with kernel,
# and kernel+habitat for all species". `--roost` is kept as a no-op so older
# command lines still work, and `--no-roost` skips them.
draw_roost <- !"--no-roost" %in% .args
# THE LABEL IS THE SPECIES AND ITS ROLE (Anne Scharf, 2026-12-30). The reach
# numbers moved out of the map figures and into fig_showcase_radii.png, which
# draws the same quantity as a curve per species. --reach-labels is the old
# label, kept because it is useful while working on a run and costs one line.
label_reach <- "--reach-labels" %in% .args
want_radii  <- !"--no-radii" %in% .args
if (!win_mode %in% c("species", "shared"))
  stop("--window= is `species` or `shared`")
if (!order_mode %in% c("roles", "file"))
  stop("--order= is `roles` or `file`")

# the three cases of 11, in build-up order, with the surface each is drawn
# from: 11 writes the viraemic case as a probability in a _prob_ file and the
# other two as _reach_ (its own rule, repeated here because these are file
# names and not a computation)
cases <- list(
  kernel             = list(kind = "reach", viraemic = FALSE,
                            what = "the bird being", radius_fmt = "dist_q%g_km"),
  kernel_hsm         = list(kind = "reach", viraemic = FALSE,
                            what = "the bird being", radius_fmt = "dist_q%g_km"),
  kernel_hsm_viremia = list(kind = "prob",  viraemic = TRUE,
                            what = "WNV arriving",   radius_fmt = "dist_q%g_km"))
# the roost figures measure the ROOST surface, not the day surface: the row
# label of a roost figure must be the radius of what it draws
# THE ROOST BAR SAYS ROOST (Anne Scharf, 2026-12-30). It used to carry the day
# surface's wording, "the bird being in this cell", which is the other surface
# of the chain: this one is where the bird SLEEPS, the state the next day is
# built from, and the two are different numbers in the same colours.
roost_cases <- list(
  kernel     = list(kind = "roost", viraemic = FALSE,
                    what = "the bird's roost being",
                    radius_fmt = "roost_q%g_km"),
  kernel_hsm = list(kind = "roost", viraemic = FALSE,
                    what = "the bird's roost being",
                    radius_fmt = "roost_q%g_km"))

#-------------------------------------------------------------------------------
# WHICH RUN. One folder of 11, and it says in run_settings.csv which species
# set it holds - the two sets sit at different pixels and so in different
# folders (decision log, 2026-12-29).

run_dirs <- unlist(lapply(show_dirs, list.dirs, full.names = TRUE,
                          recursive = FALSE))
run_dirs <- run_dirs[file.exists(file.path(run_dirs, "run_settings.csv"))]
if (!length(run_dirs))
  stop("no run of 11 under spillover/results/show_case* - run ",
       "11_species_show_case_spread.R first")
runs <- rbindlist(lapply(run_dirs, function(d) {
  s <- fread(file.path(d, "run_settings.csv"), colClasses = "character")
  top <- dirname(d)
  # WHICH SET: what 11 recorded, and failing that what the folder is called.
  # A run made before 11 wrote `species_set` (or moved by hand into a
  # show_case_setX folder) has no column to read, and the folder name is then
  # the only statement of which set it is - which is exactly why the folders
  # carry the name.
  set_in <- if ("species_set" %in% names(s)) s$species_set[1] else ""
  if (is.na(set_in) || !nzchar(set_in))
    set_in <- sub("^show_case_set", "",
                  grep("^show_case_set", basename(top), value = TRUE))[1]
  data.table(dir = d, top = top,
             species_set = if (length(set_in) && !is.na(set_in)) set_in else "",
             site = s$site[1], written = s$written[1], date = s$date[1])
}), fill = TRUE)
setorder(runs, -written)
if (!is.na(dir_arg)) {
  run <- runs[dir == dir_arg]
  if (!nrow(run)) stop("not a run folder of 11: ", dir_arg)
} else if (!is.na(set_arg)) {
  run <- runs[species_set == set_arg]
  if (!nrow(run)) stop("no run of 11 for species set '", set_arg, "' (there is: ",
                       paste(sprintf("%s in %s", runs$species_set, basename(runs$dir)),
                             collapse = ", "), ")")
  run <- run[1]
} else {
  run <- runs[1]
  if (nrow(runs) > 1)
    message("several runs of 11 are on disk; taking the newest (",
            basename(run$dir), ", set ", run$species_set, "). --set= or --dir= ",
            "picks another")
}
run_dir <- run$dir
# what goes into the figure names: "setB_" when this run is one of the sets of
# the setup file, nothing when it is a run that named its species by hand
set_tag <- if (nzchar(run$species_set))
  sprintf("set%s_", gsub("[^A-Za-z0-9]+", "", run$species_set)) else ""
# the six tables live at the top of the set's own folder, so a run of set A and
# one of set B are read from different files and cannot be mixed
stats_file <- file.path(run$top, "show_case_species_stats.csv")
if (!file.exists(stats_file)) stop("no ", stats_file, " beside ", run_dir)
cat(sprintf("drawing %s: site %s, species set %s, detection %s\n",
            basename(run_dir), run$site, run$species_set, run$date))

#-------------------------------------------------------------------------------
# The species, in the order of the ROLES (below), with their role

st <- fread(stats_file)
st <- st[site == run$site & start_tag == sub("^.*__", "", basename(run_dir))]
if (!nrow(st)) stop("no rows for this run in ", stats_file)

setup <- if (file.exists(setup_file)) fread(setup_file) else data.table()
sp_run <- unique(st$species)
if (nrow(setup) && "species_set" %in% names(setup) && nzchar(run$species_set))
  setup <- setup[species_set == run$species_set]
sp <- if (nrow(setup) && all(sp_run %in% setup$species))
  setup[, .(species, role)][species %in% sp_run] else
  data.table(species = sort(sp_run), role = NA_character_)
sp[, ebird := st$species_ebird_2024[match(species, st$species)]]
# the folder 11 keyed by the kernel spelling, not by the label
sp[, tag := gsub(" ", "_", species)]

# THE ROW ORDER OF THE FIGURES (Anne Scharf, 2026-12-29), which is NOT the
# order of the setup file: the faithful roost of a movement class first and the
# loose one under it, and the classes from the shortest daily step to the
# heaviest tail. So a reader moving down the page moves from the bird that
# stays to the bird that goes, twice over, and the pair of each class is
# adjacent. The setup file keeps its own order - it is a record of the choice,
# not of how it is drawn - and --order=file uses that instead.
role_order <- c("medium step, high fidelity", "medium step, low fidelity",
                "long step, high fidelity",   "long step, low fidelity",
                "heavy tail, high fidelity",  "heavy tail, low fidelity")
if (order_mode == "roles" && !all(is.na(sp$role))) {
  sp[, .rank := match(trimws(tolower(role)), tolower(role_order))]
  # a role the list does not name keeps its place at the end rather than
  # silently vanishing or sorting to the front
  sp[is.na(.rank), .rank := length(role_order) + .I]
  setorder(sp, .rank)
  sp[, .rank := NULL]
}
cat(sprintf("%d species, top row first: %s\n", nrow(sp),
            paste(sp$species, collapse = ", ")))

# THE DAYS. 11 flies every species for the community's window (the longest of
# them), so the grid is rectangular; a species whose own viraemic window is
# shorter goes on flying in cases 1 and 2 and has weight 0 in case 3, which is
# exactly what the panel then shows.
days_all <- sort(unique(st$day))
days <- if (is.na(days_arg)) days_all else {
  d <- unlist(lapply(strsplit(days_arg, ",", fixed = TRUE)[[1]], function(x)
    if (grepl(":", x, fixed = TRUE))
      do.call(seq, as.list(as.integer(strsplit(x, ":", fixed = TRUE)[[1]]))) else
        as.integer(x)))
  sort(unique(d))
}
if (!all(days %in% days_all))
  stop("11 wrote days ", paste(days_all, collapse = ", "), " for this run; ",
       "--days= asks for ", paste(setdiff(days, days_all), collapse = ", "))

eu <- if (file.exists(eu_file)) vect(eu_file) else NULL
centre <- c(as.numeric(st$lon[1]), as.numeric(st$lat[1]))

#-------------------------------------------------------------------------------
# The windows: the 99 % box of the KERNEL surface on the last drawn day

# the same helper the other deliverable script uses: a radius in km around the
# start pixel as a lon/lat window
win_around <- function(lon, lat, r_km) {
  dlat <- r_km / 111.32
  dlon <- r_km / (111.32 * cos(lat * pi / 180))
  ext(lon - dlon, lon + dlon, lat - dlat, lat + dlat)
}
# WHICH BOX EVERY ROW IS DRAWN IN, for one of the windows asked for. It sets
# the three things the drawing reads - the windows, their half-widths and the
# file-name tag - so that one run can write the same figures in two windows.
set_window <- function(wq) {
  win_col <- if (wq == "max") "max_dist_km" else sprintf("dist_q%s_km", wq)
  if (!win_col %in% names(st))
    stop("the pipeline writes no ", win_col, " - --window-q= can only ask for ",
         "a column ", stats_file, " has")
  r <- vapply(sp$species, function(s) {
    v <- st[species == s & case == "kernel" & day == max(days), get(win_col)]
    # STOP rather than fall back to a number nobody chose: a window that is not
    # the box the caption promises, drawn without a word, is the bug the
    # build-up script was fixed for on 2026-12-28
    if (!length(v) || !is.finite(v[1]))
      stop("no kernel ", win_col, " for ", s, " on day ", max(days), " in ",
           stats_file)
    v[1] * 1.05
  }, 0.0)
  if (win_mode == "shared") r[] <- max(r)
  w <- lapply(r, function(x) win_around(centre[1], centre[2], x))
  names(w) <- sp$species
  win_q   <<- wq
  win_tag <<- if (wq == "99") "" else paste0("_win", wq)
  r99     <<- r
  wins    <<- w
  invisible(NULL)
}
r99  <- NULL
wins <- NULL

# A WINDOW THAT USES THE WHOLE CELL (Anne Scharf, 2026-12-30).
#
# `--window-q=max` promises the whole surface, and it used to be a box around
# the start pixel whose half-width came from the KERNEL case. A habitat-weighted
# surface is far smaller than that - the kernel surface of Calidris canutus runs
# from 21.8 W to 9.1 E, the same species with habitat from 9.5 W to 8.3 E,
# because the weighting takes the sea and the Sahara out - so those panels drew
# a small map in a large empty box. The window of a `max` figure is now the
# extent of the rasters that row actually draws, which is the surface itself and
# nothing else.
#
# AND IT IS FITTED TO THE SHAPE OF THE CELL: a window that is taller than the
# cell it is drawn in leaves white bands at the sides, which is the same waste
# in the other direction. The shorter side is padded until the box has the
# cell's own width-to-height ratio in kilometres (coord_sf draws a geographic
# box with that aspect), so the map fills the cell.
cell_ratio <- 2.05 / 1.95   # the panel widths and heights ggsave is given

fit_cell <- function(e, ratio = cell_ratio) {
  lat_c <- (ymin(e) + ymax(e)) / 2
  kx    <- 111.32 * cos(lat_c * pi / 180)
  w_km  <- (xmax(e) - xmin(e)) * kx
  h_km  <- (ymax(e) - ymin(e)) * 111.32
  if (!is.finite(w_km) || !is.finite(h_km) || w_km <= 0 || h_km <= 0) return(e)
  if (w_km / h_km < ratio) {
    cx <- (xmin(e) + xmax(e)) / 2
    d  <- (ratio * h_km / 2) / kx
    ext(cx - d, cx + d, ymin(e), ymax(e))
  } else {
    cy <- lat_c
    d  <- (w_km / ratio / 2) / 111.32
    ext(xmin(e), xmax(e), cy - d, cy + d)
  }
}

# the files one row of one case is made of, so that their union is the window
row_files <- function(i, cse, kind) {
  f <- file.path(run_dir, sp$tag[i], sprintf("%s_%s_day%d.tif", cse, kind, days))
  if (draw_cum) f <- c(f, cum_file(sp$tag[i], cse))
  f[file.exists(f)]
}

# AND IT HOLDS THE WHOLE VISIBLE SURFACE, AND NO MORE (Anne Scharf,
# 2026-12-30, twice: "the entire yellow surface needs to be seen", and then
# "just a bit of France needs to be shown, not all").
#
# Two cuts were wrong before this one. The raster's own extent keeps the
# habitat rows mostly empty: the surface of Calidris canutus with habitat has
# a few suitable cells at 1 in a trillion as far north as 49 N, and they
# stretch the box over all of France while the part of it a reader can see
# ends at the Pyrenees. Cropping at the colour scale's floor instead cuts the
# pale outer ring off the kernel rows, and that ring is the heavy tail.
#
# The cut is therefore TWO DECADES BELOW THE COLOUR FLOOR. Everything under
# the floor is painted one colour, so those two decades keep every cell that
# is visibly part of the surface, while 1 in a trillion - which is drawn in
# exactly the same colour as 1 in 100 million - no longer decides how far the
# map reaches. For Calidris canutus on day 4 the window goes from 17.8 x 14.1
# degrees of grid to 13.6 x 9.7 of surface with habitat, and from 30.8 x 24.7
# to 22.0 x 17.6 under the kernel alone; the three other species, whose
# surfaces fill their grids, lose a fraction of a degree.
win_floor <- 10^(prob_lims_species[1] - 2)

# NULL, not the whole grid, for a day with nothing in it: the non-infectious
# days of the viraemic case are all NA, and falling back to the raster's own
# extent there would hand the row the very box this is cutting down
seen_ext <- function(f) {
  r <- rast(f)
  m <- try(trim(ifel(r > win_floor, 1, NA)), silent = TRUE)
  if (inherits(m, "try-error") || !nrow(m) || !ncol(m)) NULL else ext(m)
}

row_window <- function(i, cse, kind) {
  if (win_q != "max") return(wins[[sp$species[i]]])
  f <- row_files(i, cse, kind)
  if (!length(f)) return(wins[[sp$species[i]]])
  es <- Filter(Negate(is.null), lapply(f, seen_ext))
  # every day empty: the stats window is the only thing left to draw in
  if (!length(es)) return(wins[[sp$species[i]]])
  fit_cell(Reduce(union, es))
}

#-------------------------------------------------------------------------------
# One panel, and the row label, in the form of this folder: no panel title but
# the day on the top row, a scale bar everywhere, the fixed colour scale

panel <- function(r, win, title = "", corner = NULL, fill_name) {
  p <- ggplot()
  if (!is.null(r))
    p <- p + geom_spatraster(data = log10(ifel(r <= 0, NA, r)), maxcell = 1.2e5)
  p <- p + scale_fill_prob(lims = prob_lims_species, name = fill_name)
  if (!is.null(eu))
    p <- p + geom_spatvector(data = eu, fill = NA, colour = "grey40",
                             linewidth = 0.15)
  p <- p + annotate("point", x = centre[1], y = centre[2], shape = 3,
                    size = 1.3, colour = "red", stroke = 0.6)
  # the daily weight of the viraemic case, inside the panel: it is a different
  # number in every cell of the grid, and a reader comparing two faded panels
  # has to know which of them the epidemiology faded
  if (!is.null(corner))
    p <- p + annotate("label", x = xmin(win), y = ymax(win), label = corner,
                      hjust = -0.04, vjust = 1.1, size = 2.1, colour = "grey15",
                      fill = "white", alpha = 0.7, label.size = 0,
                      label.padding = unit(0.08, "lines"))
  p +
    ggspatial::annotation_scale(location = "bl", width_hint = 0.35,
                                style = "ticks", height = unit(0.09, "cm"),
                                text_cex = 0.45, line_width = 0.4,
                                text_col = "grey20", line_col = "grey20") +
    coord_sf(xlim = c(xmin(win), xmax(win)), ylim = c(ymin(win), ymax(win)),
             expand = FALSE) +
    labs(title = title, x = NULL, y = NULL) +
    theme_void(base_size = 11) +
    # THE DAY TITLE NEEDS AIR (Anne Scharf, 2026-12-30): plot.background draws
    # the grey cell border around the whole plot, title included, so a title
    # with no margin above it sits on that border - and in the top row, on the
    # edge of the png. The margin is on the title and on the plot, because the
    # first spaces the title from the map and the second from the border.
    theme(plot.title = element_text(size = 10, hjust = 0.5,
                                    margin = margin(t = 5, b = 4)),
          plot.margin = margin(t = 4, r = 2, b = 2, l = 2),
          # NO GREY GRID (Anne Scharf, 2026-12-30): the cell borders drew a
          # table around maps that are already separated by their own white
          # space, and in print they read as part of the data
          plot.background = element_rect(fill = NA, colour = NA),
          legend.title = element_text(size = 9),
          legend.text  = element_text(size = 8.5),
          legend.key.width  = unit(0.35, "cm"),
          legend.key.height = unit(0.7, "cm"))
}

# HOW FAR THE SURFACE OF THIS ROW REACHES, from the first drawn day to the
# last: the great-circle radius from the start cell inside which a given share
# of that day's probability mass sits (`dist_q{50,90,95,99}_km`, measured by
# the pipeline itself), with the growth from the first day to the last in
# brackets. It used to be the half-width of the row's window, which is a
# property of the figure and not of the bird (Anne Scharf, 2026-12-29).
#
# THREE SHARES BY DEFAULT - 99, 90 and 50 % (Anne Scharf, 2026-12-29: "now do
# the same for the 90 % and the 50 %. once all are there I might only choose
# one or two"). They answer different questions and need not agree: 99 % is
# how far the rare long jump goes, 50 % is where the bulk of the bird-days
# are, and a heavy-tailed species has the two far apart. `--quantiles=` keeps
# whichever of them the figure should carry.
#
# IN THE VIRAEMIC FIGURE THE DAYS ARE THE INFECTIOUS ONES - first to last -
# because on a day with P x f = 0 there is no surface to measure a radius on
# (the pipeline writes no radius for it either). So the range in that figure
# is day 2 to day 4 where the other two say day 1 to day 5, and that is the
# point it makes: the virus travels for fewer days than the bird.
reach_block <- function(sp_name, cse, radius_fmt) {
  d <- st[species == sp_name & case == cse & day %in% days][order(day)]
  # WHOLE KILOMETRES, not two significant digits (2026-12-29): the growth in
  # brackets is computed from these same two numbers, and "180 -> 260 km
  # (+41 %)" invites the reader to divide them and get 44
  # A RADIUS UNDER HALF A CELL IS "<1", AND THEN THERE IS NO GROWTH FIGURE
  # (2026-12-29): on day 1 the 50 % radius of a faithful roost is a fraction of
  # a kilometre, and a percentage taken against it is 10^15 % - a true number
  # that says nothing but "it started inside the start cell". The grid cannot
  # resolve below 1 km, so neither does the label.
  km <- function(x) if (is.finite(x) && x < 0.5) "<1" else
    format(round(x), big.mark = " ", scientific = FALSE)
  cols <- sprintf(radius_fmt, quantiles)
  miss <- setdiff(cols, names(st))
  if (length(miss))
    stop("the pipeline writes no ", paste(miss, collapse = ", "), " - ",
         "--quantiles= can only ask for shares ", stats_file, " has")
  # THE FARTHEST CELL, above the shares: `max_dist_km`, the distance of the
  # outermost cell the surface still has probability in. It is the line that
  # shows a heavy tail, because the tail is by definition outside the 99 %
  # radius - and outside the window the row is drawn in, unless --window-q=max.
  # 11 measures no equivalent for the ROOST surface, so a roost figure simply
  # has no such line rather than a wrong one.
  #
  # IT SATURATES, and that is the model: the kernel is cut at the species'
  # 99.9 % daily step (`tail_cut_km`), so the farthest cell is near that cut
  # on day 1 already and hardly moves after it - "735 -> 747 km (+2 %)" for
  # Gallinago gallinago, whose 99 % radius goes from 28 to 50 km over the same
  # days. The line says how far the model lets one rare jump reach; the shares
  # under it are what grow with the days.
  max_col <- if (show_max && !grepl("roost", radius_fmt) &&
                 "max_dist_km" %in% names(st)) "max_dist_km" else NA_character_
  all_cols <- c(if (!is.na(max_col)) max_col, cols)
  labs     <- c(if (!is.na(max_col)) "max", sprintf("%g %%", quantiles))
  # the days are those the FIRST column has a value for; every share is NA on
  # the same days, since they are all measured on the same surface
  have <- d[is.finite(get(all_cols[1]))]
  if (!nrow(have)) return("no day with a surface")
  one <- nrow(have) == 1L
  head_line <- sprintf("day%s", if (one) sprintf(" %d", have$day[1]) else
    sprintf("s %d\u2013%d", have$day[1], have$day[nrow(have)]))
  lines <- vapply(seq_along(all_cols), function(i) {
    v <- have[[all_cols[i]]]
    a <- v[1]; b <- v[length(v)]
    if (one) sprintf("%s: %s km", labs[i], km(a))
    else if (!is.finite(a) || a < 0.5)
      sprintf("%s: %s \u2192 %s km", labs[i], km(a), km(b))
    else
      sprintf("%s: %s \u2192 %s km (%+.0f %%)", labs[i], km(a), km(b),
              100 * (b / a - 1))
  }, character(1))
  # THE HEADER IS SHORT ON PURPOSE: the label column is as narrow as the maps
  # allow, and a line longer than it is cut off at both ends by the png
  paste(c(sprintf("radius of the surface, %s", head_line), lines), collapse = "\n")
}

# the row label is a cell of the same grid: patchwork collects ONE colour bar
# only over a flat list of plots, so rows cannot be built and stacked
row_label <- function(name, role, reach = NULL) {
  has_role <- !is.na(role) && nzchar(role)
  # THE NAME IS ITALIC, as a species name is in the text, so the label of a
  # figure and the first column of a table read the same way. Italics cannot
  # be mixed into one annotate() call, which is why this is three of them and
  # not one string with newlines.
  ys <- if (is.null(reach)) c(0.57, 0.43, NA) else c(0.80, 0.68, 0.44)
  # CENTRED IN ITS OWN CELL, not pushed against the maps: right-aligned text
  # at x = 1 is drawn outside the cell and the png cuts it off at the left
  g <- ggplot() +
    annotate("text", x = 0.5, y = ys[1], label = name, fontface = "italic",
             hjust = 0.5, vjust = 0.5, size = 3.0, lineheight = 1.2)
  if (has_role)
    g <- g + annotate("text", x = 0.5, y = ys[2], label = role,
                      hjust = 0.5, vjust = 0.5, size = 2.6, lineheight = 1.2)
  if (!is.null(reach))
    g <- g + annotate("text", x = 0.5, y = ys[3], label = reach,
                      hjust = 0.5, vjust = 0.5, size = 2.5, lineheight = 1.2)
  g +
    scale_x_continuous(limits = c(0, 1)) +
    scale_y_continuous(limits = c(0, 1)) +
    theme_void()
}

read_surface <- function(f) {
  # an empty panel in a build-up figure reads as "nothing reached here", which
  # is a statement about the model: a missing file must stop the figure
  if (!file.exists(f)) stop("missing surface: ", f, call. = FALSE)
  rast(f)
}

#-------------------------------------------------------------------------------
# One figure per case

cum_file <- function(sp_tag, case)
  file.path(run_dir, sp_tag, sprintf("%s_cumulative_prob.tif", case))

draw_case <- function(cse, spec, prefix) {
  fill_name <- prob_fill_name(what = spec$what)
  cols <- c(as.character(days), if (draw_cum) "cum")
  cells <- list()
  for (i in seq_len(nrow(sp))) {
    win <- row_window(i, cse, spec$kind)
    cells[[length(cells) + 1]] <- row_label(
      name = if (!is.na(sp$ebird[i])) sp$ebird[i] else sp$species[i],
      role = sp$role[i],
      reach = if (label_reach)
        reach_block(sp_name = sp$species[i], cse = cse,
                    radius_fmt = spec$radius_fmt) else NULL)
    for (cl in cols) {
      top <- (i == 1)
      if (cl == "cum") {
        f <- cum_file(sp$tag[i], cse)
        cells[[length(cells) + 1]] <- panel(
          r = read_surface(f), win = win,
          title = if (top) "any day\n(upper bound)" else "",
          fill_name = fill_name)
      } else {
        d <- as.integer(cl)
        f <- file.path(run_dir, sp$tag[i],
                       sprintf("%s_%s_day%d.tif", cse, spec$kind, d))
        w <- st[species == sp$species[i] & case == cse & day == d, epi_weight_prob]
        cells[[length(cells) + 1]] <- panel(
          r = read_surface(f), win = win,
          title = if (top) sprintf("Day %d%s", d, if (draw_cum) "\n" else "") else "",
          corner = if (spec$viraemic && length(w) && is.finite(w[1]))
            sprintf("P\u00d7f = %.2f", w[1]) else NULL,
          fill_name = fill_name)
      }
    }
  }
  # the label column is wider than it looks it needs to be: it carries up to
  # four lines of "99 %: 200 -> 290 km (+45 %)", and text that does not fit is
  # not wrapped by ggplot, it is cut off at both ends
  # the label column was 1.3 wide for four lines of "99 %: 200 -> 290 km
  # (+45 %)"; the name and its role need half of that
  lab_w <- if (label_reach) 1.3 else 0.95
  g <- wrap_plots(cells, ncol = length(cols) + 1L,
                  widths = c(lab_w, rep(1, length(cols))), guides = "collect")
  # and a strip of white above the whole sheet, so the first row's titles are
  # not against the top edge of the png
  g <- g + plot_annotation(theme = theme(
    plot.margin = margin(t = 10, r = 4, b = 4, l = 4)))
  # THE SET IS IN THE FILE NAME (2026-12-29), for the same reason it is in
  # 11's folder name: the two sets are two different show cases, and without
  # it drawing set A silently overwrites the figures of set B.
  # A NON-DEFAULT WINDOW GOES IN THE NAME TOO: --window-q=max is a different
  # figure of the same case, and without the tag it would overwrite the 99 %
  # one - the mistake the species set in the name was added for.
  f_out <- file.path(out_dir, sprintf("fig_showcase_%s%s%s%s.png", set_tag,
                                      prefix, cse, win_tag))
  ggsave(f_out, g, width = 2.05 * length(cols) + if (label_reach) 3.6 else 2.7,
         height = 1.95 * nrow(sp) + 0.55, dpi = dpi, bg = "white", limitsize = FALSE)
  message("wrote ", basename(f_out))
}

for (wq in win_qs) {
  set_window(wq)
  for (cse in names(cases)) draw_case(cse, cases[[cse]], "")
  if (draw_roost)
    for (cse in names(roost_cases))
      draw_case(cse, roost_cases[[cse]], "roost_")
}

#-------------------------------------------------------------------------------
# HOW FAR THE SURFACE REACHES, AS A CURVE (Anne Scharf, 2026-12-30)
#
# The maps answer "where", one day per panel, and they answer it on five pages.
# This one figure answers "how far, and how fast" for every species and every
# case at once: the radius from the start pixel holding 50 % and 90 % of that
# day's surface, against the day.
#
# THE AXIS IS LOGARITHMIC because the set spans three orders of magnitude on
# one page - Gallinago gallinago holds half its probability inside 400 m on the
# same axis on which Calidris canutus holds 90 % of it at 82 km. On a linear
# axis the short-ranging species are a flat line on the floor, which is exactly
# the failure the per-species map windows exist to avoid.
#
# THE PANELS ARE THE CASES, in the order of the build-up, so that reading left
# to right is reading what each data set does to the reach: habitat narrows the
# bulk, viraemia removes the days rather than the kilometres (its curve is the
# habitat curve with the non-infectious days taken out, which is itself worth
# seeing), and the roost panels are the surface the next day starts from, which
# is tighter than the day surface by the species' fidelity.

radii_long <- function() {
  qs   <- c(50, 90)
  spec_of <- c(cases, if (draw_roost) setNames(roost_cases,
                                               paste0("roost_", names(roost_cases))))
  # THE PANEL HEADERS ARE THE CASES OF THE CHAPTER (Anne Scharf, 2026-12-30),
  # named as the text and Table "The build-up" name them, so that a reader can
  # go from a panel of this figure to the case it belongs to without a key.
  # The roost panels are the two roost cases, r1 and r2.
  labs <- c(kernel             = "case 1 (kernel)",
            kernel_hsm         = "case 2 (+ habitat)",
            kernel_hsm_viremia = "case 3 (+ viraemia)",
            roost_kernel       = "roost r1 (kernel)",
            roost_kernel_hsm   = "roost r2 (+ habitat)")
  out <- rbindlist(lapply(names(spec_of), function(key) {
    spec <- spec_of[[key]]
    cse  <- sub("^roost_", "", key)
    cols <- sprintf(spec$radius_fmt, qs)
    if (!all(cols %in% names(st))) return(NULL)
    d <- st[case == cse & species %in% sp$species,
            c("species", "day", cols), with = FALSE]
    if (!nrow(d)) return(NULL)
    d <- melt(d, id.vars = c("species", "day"), measure.vars = cols,
              variable.name = "q", value.name = "km")
    d[, q := factor(ifelse(grepl("q50", q), "50 %", "90 %"),
                    levels = c("50 %", "90 %"))]
    d[, panel := labs[[key]]]
    d
  }), fill = TRUE)
  if (!nrow(out)) return(out)
  # a day the species does not reach, and a 0 km median on the 1 km grid, are
  # both outside a logarithmic axis: the first is dropped, the second is drawn
  # at half a cell, which is what "still in the start cell" measures as
  out <- out[is.finite(km)]
  out[km < 0.5, km := 0.5]
  out[, panel := factor(panel, levels = labs[labs %in% unique(panel)])]
  out[, species := factor(species, levels = sp$species)]
  out[]
}

draw_radii <- function() {
  d <- radii_long()
  if (!nrow(d)) { message("no radii to draw"); return(invisible(NULL)) }
  # colour-blind-safe (Okabe-Ito), and the same species keeps its colour across
  # the panels, which is the whole point of drawing them side by side
  pal <- c("#0072B2", "#D55E00", "#009E73", "#CC79A7",
           "#E69F00", "#56B4E9", "#F0E442", "#000000")
  cols <- setNames(pal[seq_len(nlevels(d$species))], levels(d$species))
  brks <- c(0.5, 1, 2, 5, 10, 20, 50, 100, 200, 500, 1000)
  brks <- brks[brks >= min(d$km) / 1.5 & brks <= max(d$km) * 1.5]
  g <- ggplot(d, aes(x = day, y = km, colour = species, linetype = q)) +
    geom_line(linewidth = 0.55) +
    geom_point(size = 1.2) +
    facet_wrap(~ panel, nrow = 1) +
    scale_colour_manual(values = cols, name = NULL) +
    scale_linetype_manual(values = c("50 %" = "solid", "90 %" = "32"),
                          name = "share of the\nday's surface") +
    scale_x_continuous(breaks = sort(unique(d$day))) +
    scale_y_log10(breaks = brks,
                  labels = function(x) ifelse(x < 1, sub("^0", "", format(x)),
                                              format(x, big.mark = ",",
                                                     trim = TRUE))) +
    labs(x = "day after the detection",
         y = "radius from the start pixel (km)") +
    theme_bw(base_size = 9) +
    # NO GREY (Anne Scharf, 2026-12-30): no gridlines behind the curves and no
    # grey strip over them. What is left is the axes, the panel frame and the
    # data
    theme(legend.text = element_text(face = "italic"),
          legend.title = element_text(face = "plain", size = 8),
          legend.key.height = grid::unit(0.8, "lines"),
          panel.grid = element_blank(),
          strip.background = element_blank(),
          strip.text = element_text(size = 9))
  # the linetype key must not be italic: it is "50 %", not a species
  g <- g + guides(linetype = guide_legend(override.aes = list(colour = "grey25"),
                                          label.theme = element_text(size = 8, face = "plain")))
  f_out <- file.path(out_dir, sprintf("fig_showcase_radii%s.png", set_tag))
  ggsave(f_out, g, width = 2.5 * nlevels(d$panel) + 2.2, height = 3.5,
         dpi = dpi, bg = "white", limitsize = FALSE)
  message("wrote ", basename(f_out))
}

if (want_radii) draw_radii()

cat(sprintf("\n%s\n", strrep("-", 70)))
cat("the figures are in ", out_dir, "\n", sep = "")
for (wq in win_qs) {
  set_window(wq)
  cat("row windows (", if (wq == "max") "the whole surface" else
      paste0(wq, " % of it"), ", kernel surface on day ", max(days),
      ", +5 %)", if (nzchar(win_tag)) paste0(" -> *", win_tag, ".png") else
      " -> *.png", ":\n", sep = "")
  print(data.table(species = sp$species, half_width_km = round(r99, 1)))
}
