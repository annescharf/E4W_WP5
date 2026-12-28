### E4Warning
### Spillover
### CHECK 1 - Built-up patches from the annual Esri land-cover shares of HSM 05a
###            (not part of the pipeline: a description of the landscape)
### Authors: Anne K Scharf
###
### NOT A PIPELINE STEP. Nothing downstream reads what it writes; it is run when
### you want to look at or describe the layers, not to produce a result. The
### pipeline is 01, 02 -> 03 -> 04 -> 05, 06 -> 07 -> 08 -> 09 -> 10 -> 11 -> 12 -> 13
### (README.md).
###
### Summary:
###   Reads the yearly built-area share raster made by hsm/scripts/05a_lulc_year(_fresh).R
###   (Esri IO LULC 10 m "built area" -> share of each ~1 km cell, 1/120° grid) and
###   selects built-up patches that contain at least `min_area_km2` of built area:
###     1. candidate cells: built share >= min_share_pct
###     2. neighbouring candidate cells are grouped into patches (terra::patches,
###        `directions` 8 = sides or corners, 4 = sides only)
###     3. built area of a patch = sum over its cells of share x cell area (km²;
###        cell area from terra::cellSize, it shrinks with latitude on the lon/lat grid)
###     4. patches with built area >= min_area_km2 are kept; all other cells -> NA
###   Kept cells retain their share value. Each value in `min_share_pct` gives its own
###   output layer. 03 builds its layers on the same grid, taken from hsm_grid().
###
###   Region: set in 00_settings.R (`region`: an extent such as Doñana, country code(s)
###           such as "ESP", or NULL = whole Europe). The input is cropped (and masked)
###           to the region before patches are formed, so patches crossing the region
###           border are cut there.
###   Settings (region, min_share_pct, min_area_km2, directions, paths): 00_settings.R
###
###   Input : hsm/data/env/landcover_annual_classes/built_{year}.tif (NOT part of the
###           spillover data set: this check describes the landscape, it is not a step)
###           INT2U, 0–10000 = 0–100 % of the cell (HSM 05a covers 2017–2023)
###   Output: spillover/results/layers/{region}/built_{year}_share{min_share}_minarea{min_area}.tif
###           same grid and units as the input (0–10000), NA outside kept patches
###
### HPC: No for a small region. For the whole of Europe (region = NULL) use the HPC:
###   the patch step on the full grid took > 10 min per layer locally.
###
### Run from the project folder (e4w):
###   Rscript spillover/scripts/check_1_built_patches.R 2020
### or set `yr` below and source the script in RStudio.

library(terra)

#-------------------------------------------------------------------------------
# Settings
# the year is the first plain argument (the LAND-COVER year, not the outbreak
# date - that is `date` in the site's entry); --site= and --date= are skipped
args_cl <- grep(pattern = "^--", x = commandArgs(trailingOnly = TRUE),
                value = TRUE, invert = TRUE)
yr <- if (length(args_cl) >= 1) as.integer(args_cl[1]) else 2020L

# region, min_share_pct, min_area_km2, directions and paths: 00_settings.R
source(file.path("spillover", "scripts", "00_settings.R"))

#-------------------------------------------------------------------------------
# Checks

if (is.na(yr) || yr < 2017 || yr > 2023)
  stop("Year must be between 2017 and 2023 (coverage of Esri IO LULC v03); got: ", yr)
if (any(min_share_pct <= 0))
  stop("min_share_pct must be > 0 (with 0 all cells would form one patch)")

in_file <- file.path(lc_dir, sprintf("built_%d.tif", yr))
if (!file.exists(in_file))
  stop("Input file not found. The Esri class shares are not part of the spillover data set - ",
       "copy them from the HPC folder e4w/data/env/landcover_annual_classes/ into ",
       lc_dir, ":\n  ", in_file)

dir.create(path = out_dir, recursive = TRUE, showWarnings = FALSE)
reg <- get_region()

#-------------------------------------------------------------------------------
# Select patches

message("=== check_1_built_patches.R  year=", yr, "  region=", region_name,
        "  min_area=", min_area_km2, " km²  directions=", directions, " ===")

r         <- clip_to_region(r = rast(x = in_file), reg = reg)   # 0–10000
cell_area <- cellSize(x = r, unit = "km")

for (ms in min_share_pct) {
  # 1. candidate cells (input stored as 0–10000, so 10 % -> 1000)
  cand <- ifel(test = r >= ms * 100, yes = r, no = NA)

  # 2. patches of neighbouring candidate cells
  p <- patches(x = cand, directions = directions, zeroAsNA = FALSE, allowGaps = FALSE)

  # 3. built area per patch (km²) = sum(share * cell area)
  cls_area <- zonal(x = cand / 10000 * cell_area, z = p, fun = "sum", na.rm = TRUE)
  names(cls_area) <- c("patch_id", "class_km2")

  # 4. keep patches with enough built area
  keep_ids <- cls_area$patch_id[cls_area$class_km2 >= min_area_km2]
  if (length(keep_ids) > 0) {
    keep_mask <- classify(x = p, rcl = cbind(keep_ids, 1), others = NA)
    kept      <- mask(x = r, mask = keep_mask)
  } else {
    kept <- ifel(test = is.na(r), yes = NA, no = NA)   # all NA, same grid
  }

  lyr_name    <- sprintf("built_%d_share%g_minarea%g", yr, ms, min_area_km2)
  names(kept) <- lyr_name
  out_file    <- file.path(out_dir, paste0(lyr_name, ".tif"))
  writeRaster(x = kept, filename = out_file, overwrite = TRUE,
              datatype = "INT2U", gdal = c("COMPRESS=DEFLATE"))

  message(sprintf("  share >= %g %%: %d candidate patches, %d kept (>= %g km² built, %.0f km² in total) -> %s",
                  ms, nrow(cls_area), length(keep_ids), min_area_km2,
                  sum(cls_area$class_km2[cls_area$class_km2 >= min_area_km2]), out_file))
}

message("Done.")

################################################################################
