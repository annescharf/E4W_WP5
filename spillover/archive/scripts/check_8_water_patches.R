### E4Warning
### Spillover
### CHECK 8 - Wetlands as CONTIGUOUS CELLS: the wet parts of the Ramsar sites,
###           grouped into connected patches
### Authors: Anne K Scharf
###
### NOT A PIPELINE STEP. Nothing downstream reads what it writes. The pipeline is
### 01, 02 -> 03 -> 04 -> 05, 06 -> 07 -> 08 -> 09 -> 10 -> 11 -> 12 -> 13
### (README.md). check_10 reads this raster when it is asked to start from a whole
### wetland, and that is the only script that touches it.
###
### Summary:
###   03 asks "which cells INSIDE a Ramsar polygon are wet?" and stops there: its
###   output is a scatter of wet cells carrying a Ramsar id, and two wet cells of
###   the same site may be 40 km apart with dry land between them. This script asks
###   the other question - "which of those wet cells hang TOGETHER?" - on exactly
###   the same cells:
###
###     wet share = PROBA seasonal + permanent water (2019), 0-1 on the ~1 km grid
###     a cell is WET if that share >= wet_min_share_pct (00_settings.R, 10 %)
###     only cells touching land (wet_land_only), as in 03
###     ONLY CELLS INSIDE THE RAMSAR POLYGON OF THE OUTBREAK SITE: cover >=
###     ramsar_min_cover_pct (03's ramsar_cover{c}.tif) AND the site of this run,
###     picked by `site_id` / `site_pattern` as 05-07 pick their start cells - so
###     the wetlands grouped here and the cells the model starts from are one and
###     the same set. `--sites=all` widens it to every Ramsar site in the region
###     a WETLAND is a connected group of those cells (terra::patches, `directions`
###     from 00_settings.R: 8 = queen, a corner touch still connects)
###
###   So a wetland here is a physical object on the grid - a marisma, a lagoon, an
###   arm of an estuary - with an area, a centre and an identity, and it is always
###   part of the designated site this run is about. Water outside that polygon is
###   NOT a wetland for this script (decided 2026-12-22, narrowed to the outbreak
###   site the same day): the model starts inside one Ramsar site, so grouping
###   water it would never start from only invited a start point the pipeline
###   cannot reproduce. At Donana the site is two polygons of one id plus its
###   neighbours, so a patch can still carry more than one Ramsar id with
###   --sites=all, where it bridges two adjacent sites.
###
###   WHY IT EXISTS: check_10 compares starting the dispersal from ONE pixel with
###   starting it from a WHOLE wetland, and "the whole wetland" has to be a
###   defensible set of pixels. Taking every wet cell of a Ramsar site would start
###   the chain from cells that are not connected to the one the question is about;
###   the connected patch containing the start pixel is the honest answer to "the
###   wetland this pixel belongs to".
###
###   WHAT IT IS NOT: connectivity here is 8-neighbour adjacency ON THE GRID and
###   nothing else. Two marshes separated by one dry kilometre are two patches,
###   however obviously they are one wetland to a bird. The SITE BOUNDARY cuts a
###   patch as surely as dry land does: water that continues past the edge of the
###   Ramsar polygon stops at it, so a patch's area is the designated part of the
###   wetland, not the whole of it (`touches_site_edge` says when a patch has a wet
###   neighbour just outside the site). The region boundary cuts patches too:
###   `on_region_edge = TRUE`, and the area is then a lower bound.
###
###   Settings (region, wet_*, directions): 00_settings.R. The wet rule is read
###   from there and not restated, so this script and 03 cannot drift apart.
###
###   Input : spillover/data/ERProbaLLC2019Water/erprobavLLC2019pc{seas,perm}wat1km.tif
###             (downloaded by 02)
###           spillover/data/hsm_maps/{hsm_set}/*_{MM}.tif  (the grid only, hsm_grid())
###           spillover/data/europe/Europe.gpkg             (wet_land_only)
###           spillover/results/layers/{region}/ramsar_cover{c}.tif and
###             ramsar_site_id.tif                          (03 - REQUIRED: they are
###             the Ramsar mask and the site of each cell)
###   Output: spillover/results/layers/{region}/
###             ramsar_water_patches{w}_{tag}.tif  patch id per wet cell (INT4U)
###                                              (..._allsites.* with --sites=all)
###             ramsar_water_patches{w}_{tag}.csv  one row per patch: cells, area,
###                                              wet area, centroid, the wettest
###                                              cell, site, edge flags
###             ramsar_water_patches{w}_{tag}_cells.csv one row per wet cell (cell,
###                                              lon, lat, patch, wet share, areas)
###             plots/ramsar_water_patches{w}_{tag}.png a map of the patches
###
### HPC: No for a site region (Donana: seconds). For the whole of Europe the
###   patches() call on ~2x10^7 cells is the only heavy part; not tried.
###
### Run from the project folder (e4w), after 02 and 03 (03 writes the Ramsar mask
### this script restricts the water to):
###   Rscript spillover/scripts/check_8_water_patches.R 2020
###   Rscript spillover/scripts/check_8_water_patches.R 2020 --site=Donana
###   Rscript spillover/scripts/check_8_water_patches.R 2020 --sites=all
###     (--sites=all: every Ramsar site in the region, not only the outbreak one;
###      it writes to ..._allsites.* so the two cannot be confused)
###   Rscript spillover/scripts/check_8_water_patches.R 2020 --minarea=5
###     (--minarea= drops patches below that many km2 of CELL area from the
###      outputs; 0, the default, keeps every single-cell puddle)

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(terra)
  library(tidyterra)
})

# the year is the first plain argument; it is only used in the file TAG, because
# the PROBA layers are a single 2019 epoch (decided 2026-12-19). It is kept so
# that the file names of this script line up with 03's.
args_cl <- grep(pattern = "^--", x = commandArgs(trailingOnly = TRUE),
                value = TRUE, invert = TRUE)
yr <- if (length(args_cl) >= 1) as.integer(args_cl[1]) else 2020L

source(file.path("spillover", "scripts", "00_settings.R"))

arg_val <- function(name, default) {
  a <- grep(sprintf("^--%s=", name), commandArgs(trailingOnly = TRUE), value = TRUE)
  if (!length(a)) return(default)
  sub(sprintf("^--%s=", name), "", a[1])
}
min_patch_km2 <- as.numeric(arg_val("minarea", 0))
# WHICH Ramsar sites the water is cut to. "active" (the default) is the outbreak
# site of this run alone - Donana, picked by `site_id` / `site_pattern` exactly as
# 05-07 pick their start cells, so the wetlands here are the wetlands the model
# can start from. "all" takes every Ramsar site inside the region, which is the
# landscape around the outbreak rather than the outbreak wetland.
# WHICH water is grouped into wetlands. Answered 2026-12-23 (open questions 1.1
# and 1.5): "Ramsar is just an orientation, any wetland can be selected... the
# aim is to select contiguous wet areas that make up 'one' wetland. no mandatory
# ramsar." So the DEFAULT is every wet cell of the region, designated or not.
#   none   - all wet cells of the region (the default)
#   active - only the Ramsar polygon of this run's site, as 05-07 select their
#            start cells (what this script did on 2026-12-22, kept as an option)
#   all    - every Ramsar site inside the region
# --sites= is the old spelling of --ramsar= and still works.
which_sites <- arg_val("ramsar", arg_val("sites", "none"))
if (which_sites %in% c("FALSE", "false", "no")) which_sites <- "none"
if (which_sites %in% c("TRUE", "true", "yes")) which_sites <- "active"
if (!which_sites %in% c("none", "active", "all"))
  stop("--ramsar= must be 'none' (any wetland, the default), 'active' (this run's ",
       "Ramsar site only) or 'all' (every Ramsar site in the region)")

if (wet_source != "proba")
  message("NOTE: wet_source is '", wet_source, "' in 00_settings.R, but this script ",
          "always uses the PROBA layers - it is about the water, not about the ",
          "comparison of sources (check_4 is).")

template  <- hsm_grid()
cell_area <- cellSize(x = template, unit = "km")
src_tag   <- "proba2019"
# the file says which sites it covers, so an --sites=all run cannot overwrite the
# outbreak site's wetlands or be mistaken for them
base_name <- sprintf("%swater_patches%g_%s%s",
                     if (which_sites == "none") "" else "ramsar_",
                     wet_min_share_pct, src_tag,
                     if (which_sites == "all") "_allsites" else "")

message("=== check_8_water_patches.R  region=", region_name,
        "  wet (", src_tag, ") >= ", wet_min_share_pct, " %  ",
        if (which_sites == "none") "any wetland (no Ramsar restriction)" else
          paste0("inside Ramsar ", if (which_sites == "all") "sites" else "site of the run",
                 " (cover >= ", ramsar_min_cover_pct, " %)"),
        "  ", directions, "-neighbour patches ===")

#-------------------------------------------------------------------------------
# A. Wet share, exactly as 03 builds it for wet_source = "proba"

pf <- c(seasonal  = "erprobavLLC2019pcseaswat1km.tif",
        permanent = "erprobavLLC2019pcpermwat1km.tif")[wet_proba_layers]
f  <- file.path(proba_raw_dir, pf)
miss <- f[!file.exists(f)]
if (length(miss) > 0)
  stop("PROBA layer(s) not found:\n  ", paste(miss, collapse = "\n  "),
       "\n  (run 02_download_layers.R, which fetches them into ", proba_raw_dir, ")")
pr <- rast(lapply(f, function(x) {
  r <- crop(x = rast(x = x), y = template, snap = "near")
  ifel(test = r == 128, yes = NA, no = r) / 100          # 128 = no data / sea
}))
wet <- sum(pr, na.rm = TRUE)
wet <- ifel(test = wet > 1, yes = 1, no = wet)           # seasonal + permanent overlap
if (!compareGeom(x = wet, y = template, stopOnError = FALSE))
  stop("the wet share layer is not on the grid of the suitability maps")
cat("PROBA water layers used: ", paste(wet_proba_layers, collapse = " + "), "\n", sep = "")

# land only (cells touching a country polygon), as in 03: without it the open sea
# joins every coastal marsh into one patch the size of the Atlantic
if (wet_land_only) {
  eu   <- vect(x = eu_file)
  if (!same.crs(x = eu, y = template)) eu <- project(x = eu, y = crs(template))
  land <- rasterize(x = crop(x = eu, y = ext(template)), y = template, touches = TRUE)
  wet  <- mask(x = wet, mask = land)
}

wet_cells <- ifel(test = wet >= wet_min_share_pct / 100, yes = wet, no = NA)
n_wet_region <- sum(!is.na(values(wet_cells, mat = FALSE)))
if (n_wet_region == 0) stop("no cell in ", region_name, " reaches a wet share of ",
                            wet_min_share_pct, " %")

# ---- inside a Ramsar site, and nowhere else -------------------------------------
# The mask is 03's own ramsar_cover raster, not a second rasterisation of the
# polygons here: the cells grouped into wetlands must be exactly the cells the
# model can start from. Water outside the sites is dropped (decided 2026-12-22) -
# it is kept only as the `touches_site_edge` flag below, which says that a patch
# is the designated part of a wetland that continues past the polygon.
cover_file <- file.path(out_dir, sprintf("ramsar_cover%g.tif", ramsar_min_cover_pct))
ram_file   <- file.path(out_dir, "ramsar_site_id.tif")
have_03 <- all(file.exists(c(cover_file, ram_file)))
if (which_sites != "none") for (f03 in c(cover_file, ram_file))
  if (!file.exists(f03))
    stop("03's Ramsar layers are missing: ", f03, "\n  run 03 first:\n",
         "    Rscript spillover/scripts/03_ramsar_wetlands.R ", yr)
ram    <- if (have_03) rast(cover_file) else NULL
ram_id <- if (have_03) rast(ram_file) else NULL
if (have_03 && !compareGeom(x = ram, y = template, stopOnError = FALSE))
  stop("the Ramsar mask of 03 is not on the grid of the suitability maps - rerun 03")
# as.data.frame FIRST: read_ramsar() returns a SpatVector, and `$` on one copies
# its geometry every time. nm() below reads it once per patch, which at 402
# patches took the script from 2 GB to 10 GB and had it killed on a loaded
# machine (measured 2026-12-23). The names are a table; the polygons are not
# wanted here.
ram_names <- unique(as.data.frame(read_ramsar())[, c("ramsarid", "officialna")])
if (!have_03)
  message("NOTE: 03 has not run for this region, so the patches carry no Ramsar ",
          "label. The wetlands themselves are unaffected (--ramsar=none).")

# the outbreak site alone, unless --sites=all. Chosen the way 05-07 choose their
# start cells: by Ramsar id when the site table gives one, otherwise by the name
# pattern - so "the wetland" means the same thing here and in the model.
site_ids <- NULL
if (which_sites == "active") {
  ids_here <- sort(unique(stats::na.omit(values(ram_id, mat = FALSE))))
  site_ids <- if (!is.null(site_id)) {
    intersect(site_id, ids_here)
  } else if (!is.null(site_pattern)) {
    nm_here <- ram_names[match(ids_here, ram_names$ramsarid), ]
    ids_here[grepl(site_pattern, nm_here$officialna)]
  } else NULL
  if (is.null(site_ids) || !length(site_ids))
    stop("no Ramsar site in ", region_name, " matches the site of this run (",
         if (!is.null(site_id)) paste("id", paste(site_id, collapse = ", ")) else
           paste0("pattern \"", site_pattern, "\""),
         ").\n  Check `sites` in 00_settings.R, or run with --sites=all.")
  ram <- mask(x = ram, mask = ifel(test = ram_id %in% site_ids, yes = 1, no = NA))
  cat("restricted to the outbreak site: ",
      paste(unique(ram_names$officialna[match(site_ids, ram_names$ramsarid)]),
            collapse = " | "),
      " (ramsarid ", paste(site_ids, collapse = ", "), ")\n", sep = "")
} else if (which_sites == "all") {
  cat("--ramsar=all: every Ramsar site in ", region_name, "\n", sep = "")
} else {
  cat("--ramsar=none: every wet cell of ", region_name,
      " is a candidate, designated or not (open questions 1.1, 1.5)\n", sep = "")
}
wet_outside <- if (which_sites == "none") NULL else
  mask(x = wet_cells, mask = ram, inverse = TRUE)   # for the site-edge flag
if (which_sites != "none") wet_cells <- mask(x = wet_cells, mask = ram)
n_wet <- sum(!is.na(values(wet_cells, mat = FALSE)))
if (n_wet == 0)
  stop("no wet cell left in ", region_name,
       " - check that 03 ran for this region and that the site has wet parts")
if (which_sites == "none") {
  cat(sprintf("wet cells: %d in the region, all of them grouped\n", n_wet))
} else {
  cat(sprintf("wet cells: %d in the region, %d of them inside the selected Ramsar site(s) (%.0f %%)\n",
              n_wet_region, n_wet, 100 * n_wet / n_wet_region))
}

# A wet cell just outside the site, touching a patch, means the water continues
# and the polygon is what cut it. Computed on the grid, with the same neighbourhood
# as the patches themselves.
outside_near <- if (is.null(wet_outside)) NULL else
  focal(x = ifel(test = is.na(wet_outside), yes = 0, no = 1),
                      w = if (directions == 4)
                            matrix(c(0, 1, 0, 1, 0, 1, 0, 1, 0), nrow = 3) else
                            matrix(c(1, 1, 1, 1, 0, 1, 1, 1, 1), nrow = 3),
                      fun = "sum", na.policy = "all", na.rm = TRUE)

#-------------------------------------------------------------------------------
# B. Contiguous patches

pat <- patches(x = wet_cells, directions = directions, zeroAsNA = FALSE)
names(pat) <- "patch"

#-------------------------------------------------------------------------------
# C. One row per wet cell, one row per patch

cl   <- cells(x = pat)
xy   <- xyFromCell(object = template, cell = cl)
cells_dt <- data.table(cell          = cl,
                       lon           = xy[, 1],
                       lat           = xy[, 2],
                       patch         = pat[cl][, 1],
                       wet_share_pct = 100 * wet_cells[cl][, 1],
                       cell_km2      = cell_area[cl][, 1])
cells_dt[, wet_km2 := cell_km2 * wet_share_pct / 100]

# Which site each cell belongs to (ram_id and ram_names were read with the mask
# above). A cell whose centre falls outside every polygon while the cell still
# passes the cover threshold gets the site 03 assigned it by touch, so NA is
# possible and is reported rather than assumed away.
cells_dt[, ramsarid := if (have_03) ram_id[cell][, 1] else NA_integer_]
if (which_sites != "none" && anyNA(cells_dt$ramsarid))
  message("NOTE: ", sum(is.na(cells_dt$ramsarid)), " wet cells inside the Ramsar mask ",
          "have no site id in ", ram_file, " - they are kept, with an empty site name.")

# cells on the outer ring of the region: a patch touching it is cut by the region
# boundary and its area is a lower bound, not a measurement
edge_r <- init(x = rast(template), fun = "row")
edge_c <- init(x = rast(template), fun = "col")
cells_dt[, on_edge := edge_r[cell][, 1] %in% c(1, nrow(template)) |
                      edge_c[cell][, 1] %in% c(1, ncol(template))]
# does this cell have a wet neighbour OUTSIDE the Ramsar site?
cells_dt[, at_site_edge := if (is.null(outside_near)) FALSE else
                            outside_near[cell][, 1] > 0]

patches_dt <- cells_dt[, .(n_cells      = .N,
                           area_km2     = sum(cell_km2),
                           wet_km2      = sum(wet_km2),
                           mean_wet_pct = mean(wet_share_pct),
                           lon_centroid = mean(lon),
                           lat_centroid = mean(lat),
                           # the wettest cell of the patch: a defensible single
                           # start pixel for check_10, and the point this script
                           # prints when asked "where is this wetland?"
                           lon_wettest  = lon[which.max(wet_share_pct)],
                           lat_wettest  = lat[which.max(wet_share_pct)],
                           cell_wettest = cell[which.max(wet_share_pct)],
                           on_region_edge = any(on_edge),
                           # the polygon, not dry land, is what ends this patch:
                           # the wetland continues outside the designated site
                           touches_site_edge = any(at_site_edge),
                           n_cells_at_site_edge = sum(at_site_edge),
                           n_ramsar_cells = sum(!is.na(ramsarid)),
                           ramsarid     = paste(sort(unique(stats::na.omit(ramsarid))),
                                                collapse = " | ")),
                       by = patch]
nm <- function(ids) {
  if (!nzchar(ids)) return("")
  v <- as.integer(strsplit(ids, " \\| ")[[1]])
  paste(unique(ram_names$officialna[match(v, ram_names$ramsarid)]), collapse = " | ")
}
patches_dt[, ramsar_site := vapply(ramsarid, nm, character(1))]
setorder(patches_dt, -area_km2)

if (min_patch_km2 > 0) {
  keep <- patches_dt[area_km2 >= min_patch_km2, patch]
  cat(sprintf("--minarea=%g km2 keeps %d of %d patches (%.0f %% of the wet cells)\n",
              min_patch_km2, length(keep), nrow(patches_dt),
              100 * cells_dt[patch %in% keep, .N] / nrow(cells_dt)))
  patches_dt <- patches_dt[patch %in% keep]
  cells_dt   <- cells_dt[patch %in% keep]
  pat        <- ifel(test = pat %in% keep, yes = pat, no = NA)
}

#-------------------------------------------------------------------------------
# D. Write

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
tif_file <- file.path(out_dir, paste0(base_name, ".tif"))
writeRaster(x = pat, filename = tif_file, overwrite = TRUE, datatype = "INT4U",
            gdal = c("COMPRESS=DEFLATE"))
message("  saved: ", tif_file)

csv_file <- file.path(out_dir, paste0(base_name, ".csv"))
fwrite(patches_dt, csv_file)
message("  saved: ", csv_file)

cells_file <- file.path(out_dir, paste0(base_name, "_cells.csv"))
fwrite(cells_dt[order(patch, cell)], cells_file)
message("  saved: ", cells_file)

cat(sprintf("\n%d patches%s, %d wet cells, %.0f km2 of cell area (%.0f km2 of water)\n",
            nrow(patches_dt),
            if (which_sites == "none") "" else
              sprintf(" inside %d Ramsar site(s)",
                      length(unique(stats::na.omit(cells_dt$ramsarid)))),
            nrow(cells_dt), sum(patches_dt$area_km2), sum(patches_dt$wet_km2)))
if (which_sites != "none")
  cat(sprintf("patches the SITE boundary cuts (wet water continues outside): %d; patches spanning more than one site: %d\n",
              sum(patches_dt$touches_site_edge), sum(grepl("|", patches_dt$ramsarid, fixed = TRUE))))
cat(sprintf("patches touching the region edge (area is a lower bound): %d\n",
            sum(patches_dt$on_region_edge)))
cat("\nthe 15 largest:\n")
print(head(patches_dt[, .(patch, n_cells, area_km2 = round(area_km2, 1),
                          wet_km2 = round(wet_km2, 1),
                          lon = round(lon_wettest, 4), lat = round(lat_wettest, 4),
                          site_edge = touches_site_edge, edge = on_region_edge,
                          ramsar = substr(ramsar_site, 1, 40))], 15),
      row.names = FALSE)

#-------------------------------------------------------------------------------
# E. A map, so the patches can be looked at rather than only counted

dir.create(plot_dir, recursive = TRUE, showWarnings = FALSE)
# colour by SIZE CLASS and not by patch id: the ids are arbitrary, and at a few
# hundred patches no colour scale can tell them apart anyway. The size class is
# what the reader needs - which of these is a wetland worth starting a run from.
brk <- c(0, 1, 5, 25, 100, Inf)
lab <- c("<= 1 km\u00b2", "1-5 km\u00b2", "5-25 km\u00b2", "25-100 km\u00b2", "> 100 km\u00b2")
cells_dt[, size_class := cut(patches_dt$area_km2[match(patch, patches_dt$patch)],
                             breaks = brk, labels = lab, right = TRUE)]
cls <- rast(template)
cls[cells_dt$cell] <- as.integer(cells_dt$size_class)
levels(cls) <- data.frame(value = seq_along(lab), class = lab)
names(cls) <- "class"

land_v <- crop(x = vect(eu_file), y = ext(template))
# the site(s) the patches were cut to, so the reader sees the boundary that cut
# them; with --sites=all that is every Ramsar polygon in the region
ram_v <- crop(x = makeValid(vect(ramsar_file)), y = ext(template))
if (which_sites == "active") ram_v <- ram_v[ram_v$ramsarid %in% site_ids]
site_label <- if (which_sites == "none") region_name else
  paste(unique(ram_names$officialna[match(
    if (which_sites == "active") site_ids else
      sort(unique(stats::na.omit(cells_dt$ramsarid))), ram_names$ramsarid)]),
    collapse = ", ")
top <- head(patches_dt, 10)
map_ext <- if (which_sites == "active" && length(ram_v)) {
  e <- ext(ram_v)
  pad <- 0.05 * max(e$xmax - e$xmin, e$ymax - e$ymin)
  intersect(ext(e$xmin - pad, e$xmax + pad, e$ymin - pad, e$ymax + pad), ext(template))
} else ext(template)
p <- ggplot() +
  geom_spatvector(data = land_v, fill = "grey96", colour = "grey75", linewidth = 0.2) +
  geom_spatvector(data = ram_v, fill = "#cfe6d8", colour = "#5a9e78", linewidth = 0.25) +
  geom_spatraster(data = cls, maxcell = 2e6) +
  scale_fill_viridis_d(option = "mako", direction = -1, na.value = NA,
                       na.translate = FALSE, name = "patch size") +
  ggrepel::geom_text_repel(data = top, aes(x = lon_wettest, y = lat_wettest,
                                           label = patch),
                           size = 2.8, colour = "grey20", min.segment.length = 0,
                           segment.colour = "grey60", segment.size = 0.2) +
  geom_point(data = top, aes(x = lon_wettest, y = lat_wettest), colour = "red",
             size = 0.8) +
  # zoomed to the site and not to the whole region: with --sites=active the
  # patches occupy a corner of the region and are unreadable at region scale
  coord_sf(xlim = c(xmin(map_ext), xmax(map_ext)),
           ylim = c(ymin(map_ext), ymax(map_ext)), expand = FALSE) +
  labs(title = if (which_sites == "none")
         sprintf("Wetlands as contiguous cells: %s", site_label) else
         sprintf("Wetlands as contiguous cells, inside the Ramsar polygon of %s",
                 site_label),
       subtitle = paste0(
         if (which_sites == "none")
           sprintf("PROBA %s water 2019, a cell is wet at >= %g %% water; patches are %d-neighbour connected groups of those cells.\nAny wetland counts, designated or not (open questions 1.1 and 1.5, answered 2026-12-23); the Ramsar sites are drawn in green for orientation only.\n",
                   paste(wet_proba_layers, collapse = " + "), wet_min_share_pct, directions) else
           sprintf("PROBA %s water 2019, a cell is wet at >= %g %% water AND lies in the site's polygon (cover >= %g %%, green);\npatches are %d-neighbour connected groups of those cells - the same cells the model starts from (03). Region: %s.\n",
                   paste(wet_proba_layers, collapse = " + "), wet_min_share_pct,
                   ramsar_min_cover_pct, directions, region_name),
         sprintf("%d patches, %.0f km\u00b2 of cell area. Red dots and numbers: the ten largest, at their wettest cell. Patch ids are arbitrary; the colour is the patch's total area.\n",
                 nrow(patches_dt), sum(patches_dt$area_km2)),
         if (which_sites == "none") "" else
           sprintf("%d of the %d wet cells in the region lie outside the selected site(s) and are not grouped. ",
                   n_wet_region - n_wet, n_wet_region),
         if (any(patches_dt$touches_site_edge))
           sprintf("%d patches end at the site boundary with water continuing outside.",
                   sum(patches_dt$touches_site_edge)) else ""),
       x = NULL, y = NULL,
       caption = paste0("check_8_water_patches.R \u00b7 ", format(Sys.Date()),
                        " \u00b7 ", tif_file)) +
  theme_minimal(base_size = 11) +
  theme(plot.title = element_text(face = "bold"),
        plot.subtitle = element_text(size = 8, colour = "grey30"),
        plot.caption = element_text(size = 7, colour = "grey50", hjust = 0),
        panel.grid = element_blank())
png_file <- file.path(plot_dir, paste0(base_name, ".png"))
ggsave(filename = png_file, plot = p, width = 10, height = 9, dpi = 160, bg = "white")
message("  saved: ", png_file)
message("Done.")

################################################################################
