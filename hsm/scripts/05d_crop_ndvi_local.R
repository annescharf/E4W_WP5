### E4Warning
### Habitat suitability of European birds by month
### 05d - Crop the existing global NDVI files on this disk to the extent and grid of 05e
### Authors: Anne K Scharf
###
### Summary:
###   The older monthly NDVI files in data/global_MOD13A3.061__1km_monthly_NDVI_filtered/
###   are global (43202 x 21601 cells, ~600 MB each, ~200 GB in total). 05e writes new
###   months for Europe only. This script brings every existing file to exactly the
###   same extent and grid as 05e_ndvi_year.R does:
###     1. crop to the extent of Europe.gpkg (crop(snap = "out")),
###     2. if the grid then differs from the 05e template (1/120° on the extent of
###        Europe.gpkg, i.e. the same grid as the land cover of 05a), resample with
###        method "near" onto that template. The global files' grid is offset by half
###        a cell (xmin = -180.0083), so this is the case for them; 05e does the same.
###     3. write FLT4S, DEFLATE, as 05e.
###   Files already on the template grid (e.g. written by 05e) are copied unchanged.
###
###   Nothing is overwritten: the cropped files go to a new folder (out_dir), each is
###   checked (opens, template grid, values within -0.2..1, not all NA), and at the
###   end the commands to swap the folders are printed. The global originals stay
###   in place until you delete them yourself after the swap.
###   Files already in out_dir are skipped, so an interrupted run can be restarted.
###
###   Unlike the former section D0 of 06_download_env.R (crop in place, source grid kept), the
###   result lines up cell by cell with the new 05e months and the 05a land cover.
###
###   Output: data/global_MOD13A3.061__1km_monthly_NDVI_filtered_eu/YYYYmm01.tif
###
###   HPC: No — local disk, run in your own account (the NDVI folder belongs to it);
###   ~10-30 min on 4 cores.
###
### Usage (from the project folder /srv/aiwork/e4w):
###   Rscript hsm/scripts/05d_crop_ndvi_local.R

source("hsm/scripts/00_config.R")

message("=== 05d_crop_ndvi_local.R ===")

library(terra)
library(parallel)
terraOptions(memfrac = 0.2, progress = 0)

ndvi_src <- "hsm/data/global_MOD13A3.061__1km_monthly_NDVI_filtered"
out_dir  <- paste0(ndvi_src, "_eu")
n_cores  <- min(4L, max(1L, parallel::detectCores(logical = FALSE) - 1L))

dir.create(out_dir, showWarnings = FALSE)

#-------------------------------------------------------------------------------
# 1. Extent and template — identical to 05e_ndvi_year.R

eu_poly   <- terra::vect(eu_file)
if (!terra::is.lonlat(eu_poly)) eu_poly <- terra::project(eu_poly, "EPSG:4326")
eu_extent <- terra::ext(eu_poly)
eu_ext_v  <- as.vector(eu_extent)   # plain vector: safe across fork()

make_template <- function() {
  terra::rast(extent = terra::ext(eu_ext_v), resolution = 1/120, crs = "EPSG:4326")
}

#-------------------------------------------------------------------------------
# 2. Files

ndvi_files <- list.files(path = ndvi_src, pattern = "^[0-9]{8}\\.tif$", full.names = TRUE)
if (length(ndvi_files) == 0) stop("No NDVI files in ", ndvi_src)
todo <- ndvi_files[!file.exists(file.path(out_dir, basename(ndvi_files)))]
message("  ", length(ndvi_files), " NDVI files; ", length(ndvi_files) - length(todo),
        " already in ", out_dir, "; ", length(todo), " to crop on ", n_cores, " core(s).")

#-------------------------------------------------------------------------------
# 3. Crop one file (as 05e), write, check

crop_one <- function(f) {
  out_f <- file.path(out_dir, basename(f))
  tryCatch({
    template <- make_template()
    r        <- terra::rast(f)

    if (terra::compareGeom(r, template, stopOnError = FALSE)) {
      file.copy(from = f, to = out_f)   # already on the 05e grid
      how <- "copied"
    } else {
      r <- terra::crop(x = r, y = terra::ext(eu_ext_v), snap = "out")
      how <- "cropped"
      if (!terra::compareGeom(r, template, stopOnError = FALSE)) {
        r   <- terra::resample(x = r, y = template, method = "near")
        how <- "cropped + resampled"
      }
      # temporary name first: an interrupted run leaves no broken file
      tmp_f <- sub("\\.tif$", ".part.tif", out_f)
      terra::writeRaster(x = r, filename = tmp_f, overwrite = TRUE,
                         datatype = "FLT4S", gdal = c("COMPRESS=DEFLATE"))
      file.rename(from = tmp_f, to = out_f)
    }

    # check the written file
    chk <- terra::rast(out_f)
    if (!terra::compareGeom(chk, template, stopOnError = FALSE))
      stop("written file is not on the 05e grid")
    mm <- as.numeric(terra::global(x = chk, fun = "range", na.rm = TRUE)[1, ])
    if (!all(is.finite(mm))) stop("written file is all NA")
    if (mm[1] < -0.2 - 1e-4 || mm[2] > 1 + 1e-4)
      stop(sprintf("values %.3f to %.3f outside -0.2..1", mm[1], mm[2]))

    data.frame(file = basename(f), status = "ok", how = how,
               min = mm[1], max = mm[2], stringsAsFactors = FALSE)
  }, error = function(e) {
    unlink(c(out_f, sub("\\.tif$", ".part.tif", out_f)))
    data.frame(file = basename(f), status = "FAILED", how = conditionMessage(e),
               min = NA_real_, max = NA_real_, stringsAsFactors = FALSE)
  })
}

res <- mclapply(X = todo, FUN = crop_one, mc.cores = n_cores, mc.preschedule = FALSE)
res <- do.call(rbind, res)

#-------------------------------------------------------------------------------
# 4. Report and swap commands

if (!is.null(res)) {
  print(table(status = res$status, how = ifelse(res$status == "ok", res$how, "-")))
  failed <- res[res$status != "ok", ]
  if (nrow(failed) > 0) {
    message("\nFAILED (", nrow(failed), "); rerun the script to retry them:")
    for (i in seq_len(nrow(failed))) message("  ", failed$file[i], ": ", failed$how[i])
  }
}

n_out <- sum(file.exists(file.path(out_dir, basename(ndvi_files))))
message("\n", n_out, " / ", length(ndvi_files), " files in ", out_dir, ".")

if (n_out == length(ndvi_files)) {
  message("\nAll files cropped. To use them, swap the folders (in /srv/aiwork/e4w):\n",
          "  mv ", ndvi_src, " ", ndvi_src, "_global_backup\n",
          "  mv ", out_dir, " ", ndvi_src, "\n",
          "then delete ", ndvi_src, "_global_backup once you are happy (~200 GB).")
} else {
  message("Not all files are done — do not swap the folders yet.")
}

################################################################################
