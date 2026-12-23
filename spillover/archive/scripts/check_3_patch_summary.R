### E4Warning
### Spillover
### CHECK 3 - Number and size of patches in each map layer of 03 and check 1
###            (not part of the pipeline: counts for checking)
### Authors: Anne K Scharf
###
### NOT A PIPELINE STEP. Nothing downstream reads what it writes; it is run when
### you want to look at or describe the layers, not to produce a result. The
### pipeline is 01, 02 -> 03 -> 04 -> 05, 06 -> 07 -> 08 -> 09 -> 10 -> 11 -> 12 -> 13
### (README.md).
###
### Summary:
###   A patch is a group of connected cells with a value (terra::patches).
###   Connectivity is set by `directions` in 00_settings.R (8 = sides or corners,
###   4 = sides only), the same value check 1 uses, so the built patches here are
###   exactly the patches it kept.
###   For every layer of the year (built patches of check 1; Ramsar cells and wet parts of
###   03, see list_layers() in 00_settings.R) the script reports n_patches and patch
###   size min / median / mean / max as
###     n_pixels   : number of ~1 km cells in the patch
###     extent_km2 : area of those cells
###     class_km2  : area of the class itself (sum of value x cell area: built area,
###                  Ramsar area or wet area)
###   Cell area varies with latitude on the 1/120° lon/lat grid, so areas come from
###   terra::cellSize, not pixels x 1 km².
###
###   Region, directions and paths: 00_settings.R
###   Input : spillover/results/layers/{region}/ layers of check 1 and 03
###   Output: spillover/results/layers/{region}/patch_summary_{year}.csv
###             one row per layer (overview)
###           spillover/results/layers/{region}/patches_{year}.csv
###             one row per patch (layer, patch_id, n_pixels, extent_km2, class_km2)
###
### HPC: No for a small region.
###
### Run from the project folder (e4w), after 03 (and check 1):
###   Rscript spillover/scripts/check_3_patch_summary.R 2020
### or set `yr` below and source the script in RStudio.

library(terra)

#-------------------------------------------------------------------------------
# Settings

# the year is the first plain argument (the LAND-COVER year, not the outbreak
# date - that is `date` in the site's entry); --site= and --date= are skipped
args_cl <- grep(pattern = "^--", x = commandArgs(trailingOnly = TRUE),
                value = TRUE, invert = TRUE)
yr <- if (length(args_cl) >= 1) as.integer(args_cl[1]) else 2020L

# region, directions and paths: 00_settings.R (same `directions` as used by check 1)
source(file.path("spillover", "scripts", "00_settings.R"))

#-------------------------------------------------------------------------------
# Layers of check 1 and 03 for this year

layers <- list_layers(yr = yr)

#-------------------------------------------------------------------------------
# Patches

message("=== check_3_patch_summary.R  year=", yr, "  region=", region_name, "  directions=", directions, " ===")

stat <- function(v, f) if (length(v) == 0) NA_real_ else f(v)

summary_rows <- vector(mode = "list", length = nrow(layers))
patch_rows   <- vector(mode = "list", length = nrow(layers))

for (i in seq_len(nrow(layers))) {
  r         <- rast(x = layers$file[i])                    # 0–10000, NA outside patches
  cell_area <- cellSize(x = r, unit = "km")

  p <- patches(x = r, directions = directions, zeroAsNA = FALSE, allowGaps = FALSE)

  n_pix  <- freq(x = p)[, c("value", "count")]
  extent <- zonal(x = cell_area, z = p, fun = "sum", na.rm = TRUE)
  cls    <- zonal(x = r / 10000 * cell_area, z = p, fun = "sum", na.rm = TRUE)
  names(n_pix)  <- c("patch_id", "n_pixels")
  names(extent) <- c("patch_id", "extent_km2")
  names(cls)    <- c("patch_id", "class_km2")

  pt <- merge(x = merge(x = n_pix, y = extent, by = "patch_id"), y = cls, by = "patch_id")
  pt <- cbind(layer = rep(layers$layer[i], nrow(pt)), pt)
  patch_rows[[i]] <- pt

  summary_rows[[i]] <- data.frame(
    region            = region_name,
    layer             = layers$layer[i],
    kind              = layers$kind[i],
    threshold_pct     = layers$threshold[i],
    year              = yr,
    n_patches         = nrow(pt),
    n_pixels_total    = sum(pt$n_pixels),
    size_px_min       = stat(pt$n_pixels, min),
    size_px_median    = stat(pt$n_pixels, median),
    size_px_mean      = stat(pt$n_pixels, mean),
    size_px_max       = stat(pt$n_pixels, max),
    extent_km2_min    = stat(pt$extent_km2, min),
    extent_km2_median = stat(pt$extent_km2, median),
    extent_km2_max    = stat(pt$extent_km2, max),
    class_km2_min     = stat(pt$class_km2, min),
    class_km2_median  = stat(pt$class_km2, median),
    class_km2_mean    = stat(pt$class_km2, mean),
    class_km2_max     = stat(pt$class_km2, max),
    class_km2_total   = sum(pt$class_km2)
  )

  with(summary_rows[[i]], message(sprintf(
    "  %-30s %6d patches | px min %d, median %g, max %d | %s km² min %.2f, median %.2f, max %.1f",
    layer, n_patches, size_px_min, size_px_median, size_px_max, kind,
    class_km2_min, class_km2_median, class_km2_max)))
}

#-------------------------------------------------------------------------------
# Save

summary_tab <- do.call(rbind, summary_rows)
patch_tab   <- do.call(rbind, patch_rows)

out_summary <- file.path(out_dir, sprintf("patch_summary_%d.csv", yr))
out_patches <- file.path(out_dir, sprintf("patches_%d.csv", yr))
write.csv(x = summary_tab, file = out_summary, row.names = FALSE)
write.csv(x = patch_tab,   file = out_patches, row.names = FALSE)

message("  saved: ", out_summary)
message("  saved: ", out_patches)
print(summary_tab[, c("layer", "n_patches", "size_px_min", "size_px_median", "size_px_max",
                      "class_km2_min", "class_km2_median", "class_km2_max")])
message("Done.")

################################################################################
