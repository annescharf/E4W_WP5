### E4Warning
### Spillover
### CHECK 11 - The KERNEL ALONE from ONE WETLAND, for the four case species, on
###            the real grid
### Authors: Anne K Scharf
###
### NOT A PIPELINE STEP. Nothing downstream reads what it writes. The pipeline is
### 01, 02 -> 03 -> 04 -> 05, 06 -> 07 -> 08 -> 09 -> 10 -> 11 -> 12 -> 13
### (README.md). The number here is a CHECK number and has nothing to do with
### step 11 of the pipeline.
###
### The twin of check_10_start_point.R. Until 2026-12-23 the two were one script,
### `check_10_point_vs_wetland.R`, which ran both start surfaces as two rows of
### one figure; the user asked for one script per start surface. Everything the
### two must do identically lives in `00_start_chain_functions.R`, which both
### source, so the two cannot drift apart. They write into separate folders and
### can be run in either order.
###
### Summary:
###   The same chain as check_10, with the START SURFACE as the only difference:
###   not one pixel but ONE WETLAND - every cell of the CONTIGUOUS WATER PATCH
###   that the given coordinate falls in (check_8), weighted exactly as 07 weights
###   its start cells (`start_weight`, by wet area). Since 2026-12-23 that patch
###   need not lie in a Ramsar site (open questions 1.1 / 1.5: "Ramsar is just an
###   orientation, any wetland can be selected"); `--ramsar=` says which check_8
###   layer to read and must match how check_8 was run.
###
###   --whole-site uses the model's own start surface instead: every wet cell of
###   the outbreak Ramsar site (03 + select_site), connected or not, which is what
###   07 actually convolves. At Donana that is 209 cells in 46 disconnected
###   patches - a different question from "one wetland", which is why it is not
###   the default.
###
###   Running this and check_10 from the SAME coordinate answers "what does
###   spreading the start over X pixels change?": the wetland start is the point
###   start blurred by the shape of the wetland, and the difference shrinks as the
###   kernel outgrows the wetland. `--compare` prints that difference, day by day,
###   from the two statistics tables.
###
###   NO HABITAT SUITABILITY (user, 2026-12-23): no weighting, no mask, no land
###   mask. These surfaces are NOT the model's and must not be read as a result;
###   the point is that anything 07 adds on top can be attributed to the habitat.
###
###   TWO FIGURES per species, as in check_10 (user, 2026-12-23):
###
###   1. THE MAPS, `startwet_{species}_...png`. One row of days on a shared window
###      and colour scale, every map carrying the smallest area holding 50 %
###      (solid), 90 % (dashed) and 99 % (dotted) of that day's probability; under
###      it the same days ZOOMED each to its own 90 % region, 50 % ring included.
###      The start cells of the wetland are drawn in cyan on every panel, so the
###      shape that is being blurred stays visible.
###
###   2. WHERE EACH DAY STARTS FROM, `startwet_daystart_{species}_...png`. "If in
###      day 1 the starting point is one pixel, where is the starting point on day
###      2, and 3 and so on?" (user, 2026-12-23) - here: if day 1 starts from the
###      whole wetland, what does day 2 start from? The answer is the ROOST
###      surface and NOT the map of the day before:
###        roost_d = roost_(d-1) * K_roost   (where the bird sleeps that night)
###        reach_d = roost_d     * K_move    (where it can get to during day d)
###      and day d+1 starts from roost_d. The reach surface is a read-out and a
###      dead end; it is one excursion wider than the roost surface it came from,
###      so a chain built on it would run a day too far every day.
###
###   THE FOUR SPECIES are check_9's, as in every other exercise; this script does
###   not choose them.
###
###   Input : spillover/results/layers/{region}/water_patches{w}_proba2019.tif
###             and _cells.csv                         (check_8 - the wetlands)
###           spillover/results/layers/{region}/ramsar_wet{w}_{tag}_cells.csv
###                                                    (03, only for --whole-site)
###           spillover/results/kernels/step_stats/{step_hash}/
###             case_species_{fit_id}.csv              (check_9)
###             kernel_step_stats_{fit_id}.csv         (04)
###           spillover/data/kernels/Studies/{Genus_species}/9_distance_fits/*.csv
###           spillover/results/epidemiology/...       (01, through read_epi())
###           NO suitability map is read for the chain; hsm_grid() opens one for
###           the GEOMETRY of the 1 km grid only.
###   Output: spillover/results/kernels/{region}/{run_hash}/start_wetland/{point}/
###             startwet_{species}_{fit}_kernelonly_day{n}.tif      (reach)
###             startwet_{species}_{fit}_kernelonly_roost{n}.tif    (what day n+1 starts from)
###             startwet_{species}_{fit}_kernelonly_start.tif       (the wetland)
###             startwet_stats_{fit}_kernelonly.csv
###             startwet_{species}_{fit}_kernelonly.png             (figure 1)
###             startwet_daystart_{species}_{fit}_kernelonly.png    (figure 2)
###             startwet_curves_{fit}_kernelonly.png
###             run_settings.csv
###           {point} is the start coordinate, as in check_10.
###
### HPC: No for four species at one site, but it is NOT cheap - see check_10.
###
### Run from the project folder (e4w), after 01, 04, check_8 and check_9:
###   Rscript spillover/scripts/check_11_start_wetland.R 2020 --start=-6.3033,36.9445
###   Rscript spillover/scripts/check_11_start_wetland.R 2020 --start=-6.3033,36.9445 --species="Columba livia"
###   Rscript spillover/scripts/check_11_start_wetland.R 2020 --start=-6.3033,36.9445 --whole-site
###   Rscript spillover/scripts/check_11_start_wetland.R 2020 --start=-6.3033,36.9445 redraw --compare
###
### --start= has no default: lon,lat in degrees (EPSG:4326). It must fall in a wet
### cell, or it belongs to no wetland - the patch table lists the wettest cell of
### every patch, which is where to take one from.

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
days_arg   <- suppressWarnings(as.integer(arg_val("days", NA)))
sp_arg     <- arg_val("species", NA_character_)
redraw     <- "redraw" %in% args
whole_site <- "--whole-site" %in% args_all
do_compare <- "--compare" %in% args_all

# one folder per invocation (00_settings.R, check_dir()), not a corner of a
# pipeline run - changed 2026-12-23
# `redraw` must NOT open a new folder: check_dir() names one after the moment it
# runs, so a redraw would create an empty one and find nothing to redraw (which
# is what happened on 2026-12-23). It reuses the newest folder of this check for
# this start point instead, and says so.
cmp_dir <- if (redraw) {
  d <- last_check_dir(check = "start_wetland", what = start_tag(start_xy))
  if (is.na(d))
    stop("redraw: nothing has been computed for this start point yet - run the ",
         "script once without `redraw`")
  cat("redraw: reusing ", d, "\n", sep = "")
  d
} else check_dir(check = "start_wetland", what = start_tag(start_xy))
dir.create(cmp_dir, recursive = TRUE, showWarnings = FALSE)

# ---- the four species, as check_9 wrote them down --------------------------------
case_file <- file.path(step_dir, sprintf("case_species_%s.csv", fit_id))
cs <- chain_cases(case_file = case_file, sp_arg = sp_arg,
                  start_arg = arg_val("start", NA_character_), start_xy = start_xy)
cases_all <- cs$all
cases     <- cs$use
cat("the case species (", case_file, "):\n", sep = "")
print(cases[, .(case, species, kernel, window_km = round(radius_km, 1),
                stay = round(stay_share, 3))], row.names = FALSE)

st       <- step_stats(fit_id = fit_id)
template <- hsm_grid()                 # GEOMETRY ONLY, as in check_10
rs       <- res(template)
start_cell <- cellFromXY(object = template, xy = matrix(start_xy, ncol = 2))
if (is.na(start_cell))
  stop("the start point is outside the region (", region_name, "): ",
       paste(round(as.vector(ext(template)), 3), collapse = ", "))
start_centre <- xyFromCell(object = template, cell = start_cell)
cat(sprintf("\nstart point: %.5f, %.5f -> cell %d, centre %.5f, %.5f\n",
            start_xy[1], start_xy[2], start_cell, start_centre[1], start_centre[2]))
dy_km <- rs[2] * pi / 180 * R_earth_km
dx_km <- rs[1] * pi / 180 * R_earth_km * cos(start_centre[2] * pi / 180)
cat(sprintf("grid cell at this latitude: %.3f x %.3f km\n", dx_km, dy_km))

# ---- the start surface: the WETLAND the point sits in ----------------------------
# WHICH check_8 layer: since 2026-12-23 (open questions 1.1 / 1.5) check_8 writes
# `water_patches*` by default - any contiguous wet area, designated or not - and
# `ramsar_water_patches*` only when it is asked to cut the water to a Ramsar
# site. `--ramsar=` must say the same thing here as it did there.
patch_which <- arg_val("ramsar", "none")
if (!patch_which %in% c("none", "active", "all"))
  stop("--ramsar= must be none (any wetland, the default), active or all - ",
       "the same value check_8 was run with")
patch_base <- sprintf("%swater_patches%g_proba2019%s",
                      if (patch_which == "none") "" else "ramsar_",
                      wet_min_share_pct,
                      if (patch_which == "all") "_allsites" else "")
patch_file       <- file.path(out_dir, paste0(patch_base, ".tif"))
patch_cells_file <- file.path(out_dir, paste0(patch_base, "_cells.csv"))
site_cells_file  <- file.path(out_dir, sprintf("ramsar_wet%s_%s_cells.csv",
                                               wet_min_share_pct, wet_tag(yr)))

# both surfaces are built the way 07 builds its start: the weight of a cell is
# its wet area (start_weight), normalised to 1 over the surface
from_cells <- function(dt, label, patch = NA_integer_) {
  dt <- copy(dt)
  dt[, w := if (start_weight == "wet_area") wet_km2 else 1]
  dt[, w := w / sum(w)]
  W <- rast(template)
  W[dt$cell] <- dt$w
  list(W = trim(W), cells = dt[, .(cell, lon, lat, w)], label = label,
       n_cells = nrow(dt), area_km2 = sum(dt$cell_km2), patch = patch)
}

if (whole_site) {
  if (!file.exists(site_cells_file))
    stop("03's start cells are missing: ", site_cells_file, "\n  run:\n",
         "  Rscript spillover/scripts/03_ramsar_wetlands.R ", yr)
  sc <- select_site(cells = fread(site_cells_file), id = site_id,
                    pattern = site_pattern)
  start <- from_cells(sc, sprintf("whole Ramsar site: %s (%d wet cells, as 07)",
                                  sc$site[1], nrow(sc)))
  start_phrase <- "THE WHOLE RAMSAR SITE"
  mode_label   <- sprintf("start: WHOLE RAMSAR SITE\n(%d wet cells, as 07)", start$n_cells)
} else {
  if (!file.exists(patch_file) || !file.exists(patch_cells_file))
    stop("the contiguous wetlands have not been built - run:\n",
         "  Rscript spillover/scripts/check_8_water_patches.R ", yr,
         if (patch_which != "none") paste0(" --ramsar=", patch_which) else "",
         "\n  (missing ", patch_file, ")")
  pid <- rast(patch_file)[start_cell][, 1]
  if (is.na(pid))
    stop("the start point is not a wet cell, so it belongs to no wetland patch.\n",
         "  Pick one from ", patch_cells_file, ", or the wettest cell of a patch in\n",
         "  ", file.path(out_dir, paste0(patch_base, ".csv")),
         if (patch_which != "none")
           "\n  (--ramsar= is set, so only water inside the Ramsar polygon has a patch)"
         else "",
         "\n  Or run check_10_start_point.R, which needs no wetland.")
  pc <- fread(patch_cells_file)[patch == pid]
  start <- from_cells(pc, sprintf("wetland patch %d (%d connected cells)", pid, nrow(pc)),
                      patch = pid)
  start_phrase <- "ONE WETLAND"
  mode_label   <- sprintf("start: ONE WETLAND\n(%d connected cells)", start$n_cells)
}
cat(sprintf("start surface: %s, %d cell(s), %.0f km2\n", start$label,
            start$n_cells, start$area_km2))

write_run_settings(dir = cmp_dir, settings = run_settings, hash = run_hash,
                   extra = list(script = "check_11_start_wetland",
                                start_lon = start_xy[1], start_lat = start_xy[2],
                                start_cell = start_cell,
                                start_surface = if (whole_site) "whole ramsar site" else "one wetland patch",
                                wetland_patch = start$patch,
                                start_cells = start$n_cells,
                                ramsar = patch_which,
                                suitability = "none (kernel only)",
                                contours = paste(contour_qs, collapse = " | "),
                                zoom_share = zoom_q,
                                case_species = paste(cases$species, collapse = " | ")))

days_sp <- chain_days(cases = cases, days_arg = days_arg)
cat("days per species: ",
    paste(sprintf("%s %d", cases$species, days_sp[cases$species]), collapse = ", "),
    "\n", sep = "")

# ---- file names ------------------------------------------------------------------
out_tag <- "kernelonly"
prefix  <- if (whole_site) "startsite" else "startwet"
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
                     # the distance to the NEAREST start cell is meaningful here
                     # and is carried alongside the distance to the start point
                     measure_near = TRUE,
                     mode_name = if (whole_site) "site" else "wetland")
  if (!nrow(stats)) stop("no species could be dispersed from this wetland")
  stats[, `:=`(start_lon = start_xy[1], start_lat = start_xy[2],
               hsm = "none (kernel only)", run_hash = run_hash)]
  stats <- chain_merge_stats(stats = stats, stats_file = stats_file)
  fwrite(stats, stats_file)
  cat("\nwritten: ", stats_file, "\n", sep = "")
}

# ---- figures ---------------------------------------------------------------------
cfg <- list(mode = if (whole_site) "site" else "wetland",
            prefix = prefix, out_tag = out_tag, cmp_dir = cmp_dir,
            script_name = "check_11_start_wetland.R",
            ras_file = ras_file, rs = rs,
            land = vect(eu_file),
            start = start, start_xy = start_xy,
            start_pt = vect(matrix(start_centre, ncol = 2), crs = "EPSG:4326"),
            # the start cells in cyan, so the shape being blurred stays visible
            start_cells_v = vect(as.matrix(start$cells[, .(lon, lat)]),
                                 crs = "EPSG:4326"),
            start_phrase = start_phrase,
            mode_label = mode_label,
            start_subtitle = sprintf("%d cells, weighted by %s", start$n_cells,
                                     if (start_weight == "wet_area") "wet area" else "equally"))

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

# ---- what the wetland start changes, against the single pixel --------------------
# Read-only: it prints the comparison the two scripts were split out of, from
# check_10's table for the SAME start point. Nothing is recomputed and nothing is
# written - if check_10 has not been run from this point, it says so.
if (do_compare) {
  # the NEWEST check_10 folder for this same start point (00_settings.R,
  # last_check_dir()); before 2026-12-23 there was only one, inside the run folder
  pt_stats <- sprintf("startpt_stats_%s_%s.csv", fit_id, out_tag)
  pt_dir   <- last_check_dir(check = "start_point", what = start_tag(start_xy),
                             must_have = pt_stats)
  pt_file  <- if (is.na(pt_dir)) "" else file.path(pt_dir, pt_stats)
  if (!nzchar(pt_file) || !file.exists(pt_file)) {
    message("--compare: check_10 has not been run from this point yet",
            if (nzchar(pt_file)) paste0(" (", pt_file, " is missing)") else "",
            " - run:\n  Rscript spillover/scripts/check_10_start_point.R ",
            yr, " --start=", paste(start_xy, collapse = ","))
  } else {
    pt  <- fread(pt_file)[, .(species, case, day, point = dist_q90_km)]
    cmp <- merge(pt, stats[, .(species, case, day, wetland = dist_q90_km)],
                 by = c("species", "case", "day"))
    cmp[, ratio := round(wetland / point, 3)]
    cat("\n90 % distance from the start point (km), and the ratio to the single pixel\n")
    print(cmp[order(case, day)], row.names = FALSE)
    cat("\nA ratio near 1 means the wetland's shape no longer matters: the kernel has\n",
        "outgrown it. A large ratio on day 1 is the wetland's own size.\n", sep = "")
  }
}
cat("Done.\n")

################################################################################
