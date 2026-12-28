### E4Warning
### Spillover
### CHECK 10 - The KERNEL ALONE from ONE PIXEL, for the four case species, on the
###            real grid
### Authors: Anne K Scharf
###
### NOT A PIPELINE STEP. Nothing downstream reads what it writes. The pipeline is
### 01, 02 -> 03 -> 04 -> 05, 06 -> 07 -> 08 -> 09 -> 10 -> 11 -> 12 -> 13
### (README.md). This script exists to make the convolution understandable, not
### to produce a result.
###
### Until 2026-12-23 this was `check_10_point_vs_wetland.R`, which ran both start
### surfaces as two rows of one figure. The user asked for one script per start
### surface, so it is now
###   check_10_start_point.R    - this one: the start surface is ONE PIXEL
###   check_11_start_wetland.R  - the start surface is ONE WETLAND
### and everything the two must do identically lives in
### `00_start_chain_functions.R`, which both source. The two write into separate
### folders and can be run in either order; `check_11 --compare` puts the two
### side by side.
###
### Summary:
###   07 starts the chain from every wet cell of a site at once and weights every
###   day by habitat suitability, which is the model - and is also why it is hard
###   to see what the convolution does: the shape of the wetland, the kernel and
###   the habitat all enter the first day together. This script takes all of that
###   away and keeps one thing: ONE CELL, probability 1, the grid cell holding the
###   coordinate given with --start=lon,lat. What one bird's kernel does on the
###   real grid, and nothing else.
###
###   NO HABITAT SUITABILITY (user, 2026-12-23): no weighting, no mask, no land
###   mask - probability spreads over sea and outside the species' range exactly
###   as the fitted kernel says it should. These surfaces are therefore NOT the
###   model's and must not be read as a result. The point is that anything 07
###   adds on top can then be attributed to the habitat.
###
###   TWO FIGURES per species (user, 2026-12-23):
###
###   1. THE MAPS, `startpt_{species}_...png`. One row of days on a shared window
###      and a shared colour scale, every map carrying the smallest area holding
###      50 % (solid), 90 % (dashed) and 99 % (dotted) of that day's probability -
###      a highest-density region, ranked by probability, not by distance. Under
###      it the same days again, each ZOOMED to its own 90 % region, where the
###      50 % ring is still drawn: the shared window is what makes the days
###      comparable and is also what makes day 1 a dot in the middle of it.
###      Without a habitat the three rings are near-circles, and how far apart
###      they sit IS the weight of the kernel's tail: a species whose 99 % ring is
###      far outside its 50 % one carries its risk in rare long days.
###
###   2. WHERE EACH DAY STARTS FROM, `startpt_daystart_{species}_...png`. The
###      user's question, in their words: "if in day 1 the starting point is one
###      pixel, where is the starting point on day 2, and 3 and so on?" The answer
###      is the ROOST surface, and it is NOT the map of the day before:
###        roost_d = roost_(d-1) * K_roost   (where the bird sleeps that night)
###        reach_d = roost_d     * K_move    (where it can get to during day d)
###      and day d+1 starts from roost_d. The reach surface - the one figure 1
###      shows - is a read-out and a dead end; nothing is ever convolved from it.
###      It is one excursion wider than the roost surface it came from, so a chain
###      built on it would run a day too far every day. Figure 2 draws roost_0
###      (the single pixel), roost_1, roost_2 ... so the chain can be followed
###      cell by cell.
###
###   EVERYTHING ELSE IS 07's: the two-level chain with the measured "kept its
###   roost" mass, the tail cut-off, min_p, and each species' own number of days
###   from the epidemiology (01).
###
###   THE FOUR SPECIES are the ones check_9 wrote down (short / long max step,
###   high / low roost fidelity). This script does not choose them: if the file is
###   missing it stops and says to run check_9, so that every exercise is about
###   the same four species.
###
###   WHAT THE SURFACE IS: a reachability envelope, as in 07 - where the virus
###   could have been carried by a bird of this species, not where the bird is.
###   The fitted distance is an excursion radius from the night roost (kernel
###   developer, 2026-12-16). Day n is NOT cumulative.
###
###   WHAT IT IS NOT: not a community and not a result, and since 2026-12-23 not
###   even the model's dispersal - the habitat is out. One species per figure, no
###   abundance, no prevalence, no epidemiological weighting of the surface (the
###   day count comes from the epidemiology, the colour does not). For the
###   community see 09, for the four presentation figures 12.
###
###   Input : spillover/results/kernels/step_stats/{step_hash}/
###             case_species_{fit_id}.csv              (check_9 - the four species)
###             kernel_step_stats_{fit_id}.csv         (04)
###           spillover/data/kernels/Studies/{Genus_species}/9_distance_fits/*.csv
###           spillover/results/epidemiology/...       (01, through read_epi())
###           NO suitability map is read for the chain. One is still opened by
###           hsm_grid() for the GEOMETRY of the 1 km grid (extent, resolution,
###           crs) - no value of it enters any surface.
###   Output: spillover/results/kernels/{region}/{run_hash}/start_point/{point}/
###             startpt_{species}_{fit}_kernelonly_day{n}.tif      (reach)
###             startpt_{species}_{fit}_kernelonly_roost{n}.tif    (what day n+1 starts from)
###             startpt_{species}_{fit}_kernelonly_start.tif       (the single pixel)
###             startpt_stats_{fit}_kernelonly.csv
###             startpt_{species}_{fit}_kernelonly.png             (figure 1)
###             startpt_daystart_{species}_{fit}_kernelonly.png    (figure 2)
###             startpt_curves_{fit}_kernelonly.png
###             run_settings.csv
###           {point} is the start coordinate, e.g. p-63033_+369445. It is in the
###           path because before 2026-12-23 it was not, and two runs from
###           different coordinates overwrote each other's rasters and figures.
###
### HPC: No for four species at one site, but it is NOT cheap: the long-step case
###   has a kernel window of over 1000 km, and on the ~1 km grid that is a kernel
###   matrix of a few thousand cells square. Expect minutes per species and day,
###   as in 07. --species= one case first.
###
### Run from the project folder (e4w), after 01, 04 and check_9:
###   Rscript spillover/scripts/check_10_start_point.R 2020 --start=-6.3033,36.9445
###   Rscript spillover/scripts/check_10_start_point.R 2020 --start=-6.3033,36.9445 --species="Columba livia"
###   Rscript spillover/scripts/check_10_start_point.R 2020 --start=-6.3033,36.9445 --days=3
###   Rscript spillover/scripts/check_10_start_point.R 2020 redraw --start=-6.3033,36.9445
###     (redraw the figures from the rasters and the statistics already on disk)
###
### --start= is the whole point of the script and has no default: the coordinate
### is lon,lat in degrees (EPSG:4326).

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
  library(terra)
  library(tidyterra)
})

args_all <- commandArgs(trailingOnly = TRUE)
args <- grep(pattern = "^--", x = args_all, value = TRUE, invert = TRUE)
yr <- if (length(args) >= 1) as.integer(args[1]) else 2020L

# A check is not a run: it writes into its own folder under
# spillover/results/checks/, one per invocation (00_settings.R, check_dir()).
run_role <- "check"
source(file.path("spillover", "scripts", "00_settings.R"))
source(file.path("spillover", "scripts", "00_kernel_functions.R"))
source(file.path("spillover", "scripts", "00_start_chain_functions.R"))

arg_val <- function(name, default) {
  a <- grep(sprintf("^--%s=", name), args_all, value = TRUE)
  if (!length(a)) return(default)
  sub(sprintf("^--%s=", name), "", a[1])
}

start_xy <- chain_start_xy(arg_val("start", NA_character_),
                           file.path(out_dir, sprintf("water_patches%g_proba2019.csv",
                                                      wet_min_share_pct)))
days_arg <- suppressWarnings(as.integer(arg_val("days", NA)))
sp_arg   <- arg_val("species", NA_character_)
redraw   <- "redraw" %in% args

# One folder per INVOCATION, named by the moment it ran and the start point
# (see start_tag()), so two runs from the same point - or from two points -
# never overwrite each other and the folder says when it was made. This used to
# be run_dir/start_point/{point}/, inside a pipeline run it has nothing to do
# with (changed 2026-12-23, see the decision log).
# `redraw` must NOT open a new folder: check_dir() names one after the moment it
# runs, so a redraw would create an empty one and find nothing to redraw (which
# is what happened on 2026-12-23). It reuses the newest folder of this check for
# this start point instead, and says so.
cmp_dir <- if (redraw) {
  d <- last_check_dir(check = "start_point", what = start_tag(start_xy))
  if (is.na(d))
    stop("redraw: nothing has been computed for this start point yet - run the ",
         "script once without `redraw`")
  cat("redraw: reusing ", d, "\n", sep = "")
  d
} else check_dir(check = "start_point", what = start_tag(start_xy))

# ---- the four species, as check_9 wrote them down --------------------------------
case_file <- file.path(step_dir, sprintf("case_species_%s.csv", fit_id))
cs <- chain_cases(case_file = case_file, sp_arg = sp_arg,
                  start_arg = arg_val("start", NA_character_), start_xy = start_xy)
cases_all <- cs$all
cases     <- cs$use
cat("the case species (", case_file, "):\n", sep = "")
print(cases[, .(case, species, kernel, window_km = round(radius_km, 1),
                stay = round(stay_share, 3))], row.names = FALSE)

st <- step_stats(fit_id = fit_id)
# GEOMETRY ONLY: hsm_grid() opens a suitability map to take the 1 km grid's
# extent, resolution and crs from it, exactly as 03 does, so that the start cell
# is the cell a real run would use. No suitability VALUE is read in this script.
template <- hsm_grid()
rs       <- res(template)
start_cell <- cellFromXY(object = template, xy = matrix(start_xy, ncol = 2))
if (is.na(start_cell))
  stop("the start point is outside the region (", region_name, "): ",
       paste(round(as.vector(ext(template)), 3), collapse = ", "),
       "\n  use --site= to pick the site whose extent contains it")
start_centre <- xyFromCell(object = template, cell = start_cell)
cat(sprintf("\nstart point: %.5f, %.5f -> cell %d, centre %.5f, %.5f\n",
            start_xy[1], start_xy[2], start_cell, start_centre[1], start_centre[2]))

# the planar cell size at this latitude, as 07 computes it (lon/lat grid, one
# kernel matrix for the latitude of the site - README.md "Open points")
dy_km <- rs[2] * pi / 180 * R_earth_km
dx_km <- rs[1] * pi / 180 * R_earth_km * cos(start_centre[2] * pi / 180)
cat(sprintf("grid cell at this latitude: %.3f x %.3f km\n", dx_km, dy_km))

# ---- the start surface: ONE CELL -------------------------------------------------
W0 <- rast(template)
W0[start_cell] <- 1
start <- list(W = trim(W0),
              cells = data.table(cell = start_cell, lon = start_centre[1],
                                 lat = start_centre[2], w = 1),
              label = "one pixel", n_cells = 1L, area_km2 = NA_real_,
              patch = NA_integer_)
cat(sprintf("start surface: %s, 1 cell of %.3f x %.3f km\n", start$label, dx_km, dy_km))

write_run_settings(dir = cmp_dir, settings = run_settings, hash = run_hash,
                   extra = list(script = "check_10_start_point",
                                start_lon = start_xy[1], start_lat = start_xy[2],
                                start_cell = start_cell,
                                start_surface = "one pixel",
                                suitability = "none (kernel only)",
                                contours = paste(contour_qs, collapse = " | "),
                                zoom_share = zoom_q,
                                case_species = paste(cases$species, collapse = " | ")))

days_sp <- chain_days(cases = cases, days_arg = days_arg)
cat("days per species: ",
    paste(sprintf("%s %d", cases$species, days_sp[cases$species]), collapse = ", "),
    "\n", sep = "")

# ---- file names ------------------------------------------------------------------
# "kernelonly" where the file names used to carry hsm{set}_{MM}: these surfaces
# have no habitat in them, and the habitat-weighted files of earlier runs stay on
# disk under their own names rather than being overwritten by something else.
out_tag <- "kernelonly"
prefix  <- "startpt"
ras_file <- function(sp, kind, dd)
  file.path(cmp_dir, sprintf("%s_%s_%s_%s_%s.tif", prefix, gsub(" ", "_", sp),
                             fit_id, out_tag,
                             switch(kind, start = "start",
                                    roost = sprintf("roost%d", dd),
                                    reach = sprintf("day%d", dd))))
stats_file <- file.path(cmp_dir, sprintf("%s_stats_%s_%s.csv", prefix, fit_id, out_tag))

# ---- run the chain ---------------------------------------------------------------
if (redraw && file.exists(stats_file)) {
  stats <- fread(stats_file)
  cat("redraw only: reading ", stats_file, "\n", sep = "")
} else {
  stats <- run_chain(cases = cases, days_sp = days_sp, start = start,
                     template = template, rs = rs, dx_km = dx_km, dy_km = dy_km,
                     st = st, ras_file = ras_file, start_centre = start_centre,
                     measure_near = FALSE, mode_name = "point")
  if (!nrow(stats)) stop("no species could be dispersed from this point")
  stats[, `:=`(start_lon = start_xy[1], start_lat = start_xy[2],
               hsm = "none (kernel only)", run_hash = run_hash)]
  stats <- chain_merge_stats(stats = stats, stats_file = stats_file)
  fwrite(stats, stats_file)
  cat("\nwritten: ", stats_file, "\n", sep = "")
}

# ---- figures ---------------------------------------------------------------------
cfg <- list(mode = "point", prefix = prefix, out_tag = out_tag, cmp_dir = cmp_dir,
            script_name = "check_10_start_point.R",
            ras_file = ras_file, rs = rs,
            land = vect(eu_file),
            start = start, start_xy = start_xy,
            start_pt = vect(matrix(start_centre, ncol = 2), crs = "EPSG:4326"),
            start_cells_v = NULL,          # a single cell is the red marker already
            start_phrase = "ONE PIXEL",
            mode_label = "start: ONE PIXEL",
            start_subtitle = "probability 1 in that cell")

# One species must not take the others down with it: the maps of the long-step
# case are the ones that can exhaust the machine, and before 2026-12-23 that left
# the species after it undrawn as well. Its rasters and statistics are on disk
# either way, so `redraw` can try it again on its own.
for (sp in unique(stats$species)) tryCatch({
  sti <- stats[species == sp]
  if (!nrow(cases_all[species == sp])) {
    warning(sp, " is in the statistics table but not among the four cases of ",
            case_file, " - figures skipped")
    next
  }
  chain_maps_figure(cfg = cfg, sp = sp, sti = sti, cases_all = cases_all)
  chain_daystart_figure(cfg = cfg, sp = sp, sti = sti, cases_all = cases_all)
}, error = function(e)
  warning("the figures for ", sp, " could not be drawn (", conditionMessage(e),
          ") - its rasters and statistics are on disk; try `redraw` for it alone"))

chain_curves_figure(cfg = cfg, stats = stats)
cat("Done.\n")

################################################################################
