### E4Warning
### Spillover - figures for the deliverable
### THE SHOW CASE, ALL SPECIES ON ONE SHEET: one figure per case, species down
### the page and days across it
### Authors: Anne K Scharf
###
### Summary:
###   `10_species_show_case_spread.R` writes ONE FILE PER SPECIES AND CASE,
###   because the cases are discussed one at a time on a slide. The deliverable
###   needs the other cut (Anne Scharf, 2026-12-29): *"a plot putting together
###   the plots of the different species when only including kernel, and then
###   when including kernel+hsm, and so on"* - the six species side by side,
###   once per case, so the reader sees what one data set does to all of them
###   at once.
###
###   It computes NOTHING. It reads the rasters 10 has already written and
###   redraws them with the pipeline's own colour scale
###   (`prob_lims_species`, `scale_fill_prob()`, `00_kernel_functions.R`), so a
###   panel here and a panel of 10's own sheet are the same number in the same
###   colour.
###
###   THREE FIGURES, one per case of 10, each species x day:
###     fig_showcase_set{A|B}_kernel.png              the kernel alone
###     fig_showcase_set{A|B}_kernel_hsm.png          + habitat suitability
###     fig_showcase_set{A|B}_kernel_hsm_viremia.png  + P(s) x f(s,d)
###   and with --roost two more, the same grid for the roost chain:
###     fig_showcase_set{A|B}_roost_kernel.png, ..._roost_kernel_hsm.png
###   The set is in the name because the two sets are two different show
###   cases: without it, drawing one overwrites the other's figures.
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
###   class the faithful roost above the loose one, so the pair of a class is
###   adjacent and the page reads from the bird that stays to the bird that
###   goes. --order=file restores the setup file's order.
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
###   THE NUMBERS UNDER EACH SPECIES ARE HOW FAR ITS SURFACE REACHES, first
###   drawn day to last: the radius from the start cell holding 99, 90 and
###   50 % of that day's probability mass (`dist_q*_km`, measured by the
###   pipeline, great-circle), with the growth from the one to the other in
###   brackets. --quantiles= keeps only the shares wanted; the three are there
###   because they answer different questions - 99 % is how far the rare long
###   jump goes, 50 % where the bulk of the bird-days are.
###   In the viraemic figure the days are the INFECTIOUS ones, first to last -
###   a day with P x f = 0 has no surface to measure - so that figure says
###   "days 2-4" where the other two say "days 1-5" (Anne Scharf, 2026-12-29).
###   The roost figures print the radius of the ROOST surface instead.
###
###   NO FIGURE CARRIES A TITLE: these go into LaTeX, where the caption says
###   what the figure is (the rule of this folder).
###
###   Input (all already on disk, from a run of 10):
###     spillover/results/show_case_set{A|B}/{site}__{pixel}/{species}/{case}_{kind}_day{d}.tif
###       10 writes one folder per species set (2026-12-29); every
###       show_case* folder is searched and --set= picks among them
###       kind = "prob" for the viraemic case, "reach" otherwise - 10's rule,
###       and "roost" for the two roost figures
###     .../{site}__{pixel}/run_settings.csv
###       which set of species the folder holds, and the pixel
###     .../show_case_species_stats.csv   the one in THAT set's folder
###       dist_q99_km (the windows), epi_weight_prob (P x f per panel),
###       n_days_own
###     spillover/data/show_case_setup.csv    the role of each species
###     spillover/data/europe/Europe.gpkg     the coastline
###
###   Output: spillover/results/overleaf/fig_showcase_set{A|B}_{case}.png
###
###   Run from the project folder (E4W/), after 10:
###     Rscript overleaf_scripts/fig_spillover_show_case.R
###   Options:
###     --set=B            which run folder: the species set of 10's
###                        run_settings.csv. Default: the only folder there is,
###                        or the newest if there are several
###     --dir=...          that folder by path, instead of --set=
###     --days=1:5         the day columns. Default: every day 10 wrote
###     --window=species   one window per species row (default), or `shared`
###     --quantiles=99,90,50  which shares of the surface the row label gives
###                        the radius of, biggest first. 10 measures 50, 90,
###                        95 and 99 for the day surface, 50, 90 and 99 for
###                        the roost one. `--quantiles=99` for one line
###     --order=roles      the row order: `roles` (default - medium, long,
###                        heavy tail, the faithful roost of each pair above
###                        the loose one) or `file`, the setup file's order
###     --cumulative       add the "any day of the window" column (an upper
###                        bound: it treats the days as independent, 3.16)
###     --roost            also draw the two roost figures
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

# 10 WRITES ONE FOLDER PER SPECIES SET (2026-12-29): show_case_setA,
# show_case_setB, and the plain show_case for a run that took no set from the
# setup file. All of them are searched, and the stats table of a run is the
# one at the top of ITS folder.
show_dirs  <- Sys.glob(file.path("spillover", "results", "show_case*"))
show_dirs  <- show_dirs[dir.exists(show_dirs)]
setup_file <- file.path("spillover", "data", "show_case_setup.csv")
eu_file    <- file.path("spillover", "data", "europe", "Europe.gpkg")
out_dir    <- file.path("spillover", "results", "overleaf")
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

set_arg    <- .arg("set", NA_character_)
dir_arg    <- .arg("dir", NA_character_)
days_arg   <- .arg("days", NA_character_)
win_mode   <- .arg("window", "species")
order_mode <- .arg("order", "roles")
# WHICH SHARES OF THE SURFACE the row label reports, biggest first. 10 measures
# 50, 90, 95 and 99 % of the day surface and 50, 90 and 99 % of the roost one
quantiles  <- as.numeric(strsplit(.arg("quantiles", "99,90,50"), ",")[[1]])
if (!length(quantiles) || anyNA(quantiles) || any(quantiles <= 0 | quantiles >= 100))
  stop("--quantiles= is a comma-separated list of shares in %, e.g. 99,50")
dpi        <- as.numeric(.arg("dpi", "200"))
draw_cum   <- "--cumulative" %in% .args
draw_roost <- "--roost" %in% .args
if (!win_mode %in% c("species", "shared"))
  stop("--window= is `species` or `shared`")
if (!order_mode %in% c("roles", "file"))
  stop("--order= is `roles` or `file`")

# the three cases of 10, in build-up order, with the surface each is drawn
# from: 10 writes the viraemic case as a probability in a _prob_ file and the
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
roost_cases <- list(
  kernel     = list(kind = "roost", viraemic = FALSE, what = "the bird being",
                    radius_fmt = "roost_q%g_km"),
  kernel_hsm = list(kind = "roost", viraemic = FALSE, what = "the bird being",
                    radius_fmt = "roost_q%g_km"))

#-------------------------------------------------------------------------------
# WHICH RUN. One folder of 10, and it says in run_settings.csv which species
# set it holds - the two sets sit at different pixels and so in different
# folders (decision log, 2026-12-29).

run_dirs <- unlist(lapply(show_dirs, list.dirs, full.names = TRUE,
                          recursive = FALSE))
run_dirs <- run_dirs[file.exists(file.path(run_dirs, "run_settings.csv"))]
if (!length(run_dirs))
  stop("no run of 10 under spillover/results/show_case* - run ",
       "10_species_show_case_spread.R first")
runs <- rbindlist(lapply(run_dirs, function(d) {
  s <- fread(file.path(d, "run_settings.csv"), colClasses = "character")
  top <- dirname(d)
  # WHICH SET: what 10 recorded, and failing that what the folder is called.
  # A run made before 10 wrote `species_set` (or moved by hand into a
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
  if (!nrow(run)) stop("not a run folder of 10: ", dir_arg)
} else if (!is.na(set_arg)) {
  run <- runs[species_set == set_arg]
  if (!nrow(run)) stop("no run of 10 for species set '", set_arg, "' (there is: ",
                       paste(sprintf("%s in %s", runs$species_set, basename(runs$dir)),
                             collapse = ", "), ")")
  run <- run[1]
} else {
  run <- runs[1]
  if (nrow(runs) > 1)
    message("several runs of 10 are on disk; taking the newest (",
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
# the folder 10 keyed by the kernel spelling, not by the label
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

# THE DAYS. 10 flies every species for the community's window (the longest of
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
  stop("10 wrote days ", paste(days_all, collapse = ", "), " for this run; ",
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
r99 <- vapply(sp$species, function(s) {
  v <- st[species == s & case == "kernel" & day == max(days), dist_q99_km]
  # STOP rather than fall back to a number nobody chose: a window that is not
  # the 99 % box the caption promises, drawn without a word, is the bug the
  # build-up script was fixed for on 2026-12-28
  if (!length(v) || !is.finite(v[1]))
    stop("no kernel dist_q99_km for ", s, " on day ", max(days), " in ",
         stats_file)
  v[1] * 1.05
}, 0.0)
if (win_mode == "shared") r99[] <- max(r99)
wins <- lapply(r99, function(r) win_around(centre[1], centre[2], r))
names(wins) <- sp$species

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
    theme(plot.title = element_text(size = 10, hjust = 0.5,
                                    margin = margin(b = 2)),
          plot.background = element_rect(fill = NA, colour = "grey80",
                                         linewidth = 0.2),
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
  km <- function(x) format(round(x), big.mark = " ", scientific = FALSE)
  cols <- sprintf(radius_fmt, quantiles)
  miss <- setdiff(cols, names(st))
  if (length(miss))
    stop("the pipeline writes no ", paste(miss, collapse = ", "), " - ",
         "--quantiles= can only ask for shares ", stats_file, " has")
  # the days are those the FIRST share has a value for; every share is NA on
  # the same days, since they are all measured on the same surface
  have <- d[is.finite(get(cols[1]))]
  if (!nrow(have)) return("no day with a surface")
  one <- nrow(have) == 1L
  head_line <- sprintf("day%s", if (one) sprintf(" %d", have$day[1]) else
    sprintf("s %d\u2013%d", have$day[1], have$day[nrow(have)]))
  lines <- vapply(seq_along(quantiles), function(i) {
    v <- have[[cols[i]]]
    a <- v[1]; b <- v[length(v)]
    if (one) sprintf("%g %%: %s km", quantiles[i], km(a)) else
      sprintf("%g %%: %s \u2192 %s km (%+.0f %%)", quantiles[i], km(a), km(b),
              100 * (b / a - 1))
  }, character(1))
  # THE HEADER IS SHORT ON PURPOSE: the label column is as narrow as the maps
  # allow, and a line longer than it is cut off at both ends by the png
  paste(c(sprintf("radius of the surface, %s", head_line), lines), collapse = "\n")
}

# the row label is a cell of the same grid: patchwork collects ONE colour bar
# only over a flat list of plots, so rows cannot be built and stacked
row_label <- function(name, role, reach) {
  txt <- paste0(name,
                if (!is.na(role) && nzchar(role)) paste0("\n", role) else "",
                "\n", reach)
  # CENTRED IN ITS OWN CELL, not pushed against the maps: right-aligned text
  # at x = 1 is drawn outside the cell and the png cuts it off at the left
  ggplot() +
    annotate("text", x = 0.5, y = 0.5, label = txt, hjust = 0.5, vjust = 0.5,
             size = 2.7, lineheight = 1.2) +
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
    win <- wins[[sp$species[i]]]
    cells[[length(cells) + 1]] <- row_label(
      name = if (!is.na(sp$ebird[i])) sp$ebird[i] else sp$species[i],
      role = sp$role[i],
      reach = reach_block(sp_name = sp$species[i], cse = cse,
                          radius_fmt = spec$radius_fmt))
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
  g <- wrap_plots(cells, ncol = length(cols) + 1L,
                  widths = c(1.3, rep(1, length(cols))), guides = "collect")
  # THE SET IS IN THE FILE NAME (2026-12-29), for the same reason it is in
  # 10's folder name: the two sets are two different show cases, and without
  # it drawing set A silently overwrites the figures of set B.
  f_out <- file.path(out_dir, sprintf("fig_showcase_%s%s%s.png", set_tag,
                                      prefix, cse))
  ggsave(f_out, g, width = 2.05 * length(cols) + 3.6,
         height = 1.95 * nrow(sp) + 0.3, dpi = dpi, bg = "white", limitsize = FALSE)
  message("wrote ", basename(f_out))
}

for (cse in names(cases)) draw_case(cse, cases[[cse]], "")
if (draw_roost)
  for (cse in names(roost_cases))
    draw_case(cse, roost_cases[[cse]], "roost_")

cat(sprintf("\n%s\n", strrep("-", 70)))
cat("the figures are in ", out_dir, "\n", sep = "")
cat("row windows (99 % of the kernel surface on day ", max(days), ", +5 %):\n", sep = "")
print(data.table(species = sp$species, half_width_km = round(r99, 1)))
