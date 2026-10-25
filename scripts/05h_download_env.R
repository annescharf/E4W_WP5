### E4Warning
### Habitat suitability of European birds by month
### 05h - Environmental data: static and computed layers (run locally)
### Authors: Murat Biricik, Anne K Scharf
###
### Summary:
###   Downloads and computes the environmental variables that do not need long
###   HPC queue times.  Variables needing credentials, large tile downloads or
###   external processing queues are handled by dedicated scripts:
###
###     05a_lulc_year.R   / 05a_lulc.slrm   — Esri IO LULC land-cover shares (B, B2)
###     05b_era5_year.R   / 05b_era5.slrm   — ERA5-Land monthly climate         (C1)
###     05c_snow_year.R   / 05c_snow.slrm   — MODIS MOD10CM monthly snow        (C2)
###     05d_crop_ndvi_local.R              — crop the older global NDVI files  (D0)
###     05e_ndvi_year.R   / 05e_ndvi.slrm   — MODIS MOD13A3 NDVI via appeears   (D1)
###     05f_download_euhydro.R              — EU-Hydro GeoPackage via CLMS API  (E)
###
###   This script handles the remaining four sections:
###
###     A.  Elevation (WorldClim 2.1, 30 s, ~1 km) — single file, open access
###     D2. Yearly NDVI mean and seasonality       — computed from the monthly NDVI
###     E.  Distance to nearest water body          — computed from the EU-Hydro
###                                                    GeoPackage downloaded by 05f
###     F.  Artificial light at night, VIIRS VNL v22 — MANUAL DOWNLOAD required
###
###   All outputs are on the common 1 km grid: 1/120° on the extent of Europe.gpkg
###   (EPSG:4326) — the grid of the NDVI (05e/05d), land cover (05a) and elevation,
###   so all layers line up cell by cell.
###
###   Runs last of the 05 scripts: after the monthly NDVI is complete (05d/05e), after 05f, and after the
###   EOG VNL files have been placed in data/env/alan/raw/ (F).  Sections whose
###   input is missing fail with a message; the others still run.
###
### HPC: No — minutes to about an hour on a workstation (section E is the slowest).
###
### Run: Rscript scripts/05h_download_env.R

source("scripts/00_config.R")

message("=== 05h_download_env.R ===")
message("  Sections: A (elevation), D2 (NDVI yearly indices), E (dist water), F (ALAN).")
message("  For B/C1/C2/D0/D1 see 05a-05e; the EU-Hydro download (E) is 05f.")
message("  HPC: No")

library(terra)

#-------------------------------------------------------------------------------

dir_env <- "data/env"
dir.create(dir_env, recursive = TRUE, showWarnings = FALSE)

eu_poly   <- terra::vect(eu_file)
if (!terra::is.lonlat(eu_poly)) eu_poly <- terra::project(x = eu_poly, y = "EPSG:4326")
eu_extent <- terra::ext(eu_poly)

# common 1 km grid — identical to the template of 05a, 05e and 05d
template <- terra::rast(extent = eu_extent, resolution = 1/120, crs = "EPSG:4326")

options(timeout = 7200)
Sys.setenv(GDAL_DISABLE_READDIR_ON_OPEN = "EMPTY_DIR",
           GDAL_HTTP_MAX_RETRY = "5",
           GDAL_HTTP_RETRY_DELAY = "10")
terraOptions(memfrac = 0.3, progress = 0)

crop_save <- function(src, dest) {
  if (file.exists(dest) && !overwrite) return(invisible(dest))
  dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)
  r <- rast(x = src)
  r <- crop(x = r, y = eu_extent, snap = "out")
  writeRaster(x = r, filename = dest, overwrite = TRUE,
              gdal = c("COMPRESS=DEFLATE", "TILED=YES"))
  invisible(dest)
}

remote_zip <- function(zip_url, member) paste0("/vsizip//vsicurl/", zip_url, "/", member)

log_env <- data.frame()
step <- function(dataset, expr) {
  message("== ", dataset)
  status <- tryCatch({
    force(expr)
    "ok"
  }, error = function(e) paste("FAILED:", conditionMessage(e)))
  message("   ", status)
  log_env <<- rbind(log_env, data.frame(dataset = dataset, status = status))
}

#===============================================================================
# A. Open-access static layers
#===============================================================================

# A1. Elevation (WorldClim 2.1, 30 s, ~1 km); the WorldClim grid is the 1/120° grid
step("Elevation (WorldClim 2.1, 30 s)", {
  crop_save(
    src  = remote_zip(zip_url = "https://geodata.ucdavis.edu/climate/worldclim/2_1/base/wc2.1_30s_elev.zip",
                      member  = "wc2.1_30s_elev.tif"),
    dest = file.path(dir_env, "elevation", "elevation.tif")
  )
})

#===============================================================================
# D2. Yearly layers computed from the monthly NDVI — mean and seasonal variation
#     Source: the monthly NDVI of env_vars ("NDVI"; cropped by 05d, new months 05e)
#     1. Mean NDVI of the valid months      — yearly productivity proxy
#     2. Seasonal variation (max - min)     — phenological amplitude
#     The mean (not the sum) is used because snow- and cloud-filtered months are
#     NA: at 69° N only ~7 of 12 months are valid, at 45° N all 12, so a sum would
#     mostly measure the length of the snow season.  In the north the mean is thus
#     the mean of the snow-free season.  Cells with fewer than ndvi_min_valid valid
#     months (permanent snow, water) are set to NA.
#     Computed only for complete years (all 12 monthly files on disk) in
#     years_window; 08 uses the closest year for the running year.
#===============================================================================

ndvi_min_valid <- 3   # minimum number of valid months per cell and year

step("Yearly NDVI mean and seasonality", {

  ndvi_var      <- env_vars[env_vars$name == "NDVI", ]
  ndvi_mean_dir <- env_vars$dir[env_vars$name == "NDVI_mean"]
  ndvi_var_dir  <- env_vars$dir[env_vars$name == "NDVI_var"]
  dir.create(ndvi_mean_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(ndvi_var_dir,  recursive = TRUE, showWarnings = FALSE)

  for (yr in years_window) {

    out_mean <- file.path(ndvi_mean_dir, sprintf("%d.tif", yr))
    out_var  <- file.path(ndvi_var_dir,  sprintf("%d.tif", yr))
    if (file.exists(out_mean) && file.exists(out_var) && !overwrite) next

    ndvi_files <- file.path(ndvi_var$dir,
                            format(as.Date(sprintf("%d-%02d-01", yr, 1:12)), ndvi_var$file))
    if (!all(file.exists(ndvi_files))) {
      message("  ", yr, ": only ", sum(file.exists(ndvi_files)),
              " of 12 NDVI months on disk — skipped")
      next
    }

    # bring each month onto the template, so global and European files can be mixed
    on_template <- function(f) {
      r <- crop(x = rast(x = f), y = template, snap = "near")
      if (!compareGeom(x = r, y = template, stopOnError = FALSE))
        r <- resample(x = r, y = template, method = "near")
      r
    }
    ndvi_stack <- rast(x = lapply(ndvi_files, on_template))
    n_valid    <- sum(!is.na(ndvi_stack))
    too_few    <- n_valid < ndvi_min_valid

    ndvi_mean <- mask(x = mean(ndvi_stack, na.rm = TRUE), mask = too_few, maskvalues = 1)
    ndvi_amp  <- mask(x = max(ndvi_stack, na.rm = TRUE) - min(ndvi_stack, na.rm = TRUE),
                      mask = too_few, maskvalues = 1)

    writeRaster(x = ndvi_mean, filename = out_mean, overwrite = TRUE,
                datatype = "FLT4S", gdal = c("COMPRESS=DEFLATE"))
    writeRaster(x = ndvi_amp, filename = out_var, overwrite = TRUE,
                datatype = "FLT4S", gdal = c("COMPRESS=DEFLATE"))

    message("  saved NDVI mean and variation for ", yr)
  }
})

#===============================================================================
# E. Distance to nearest water body (EU-Hydro River Network Database v1.3)
#    Source: Copernicus Land Monitoring Service — EU-Hydro (free, open), downloaded
#    as GeoPackage by 05f_download_euhydro.R into data/env/dist_water/raw/.
#    Water features: the layers in water_layers (rivers, canals, lakes/reservoirs,
#    transitional and coastal waters).  Each layer is read in chunks and
#    rasterised on a 1 km grid in EPSG:3035 (LAEA Europe, the CRS of EU-Hydro;
#    touches = TRUE, so streams narrower than a cell are kept); terra::distance()
#    then gives, for every cell, the distance to the nearest water cell (0 = water
#    in the cell), and the result is projected (bilinear) onto the 1/120° template.
#    Computing the distance on the metric grid is ~20x faster than on the lon/lat
#    grid (which did not finish in 10 min for Europe); LAEA distances are within
#    ~1-2 % of geodesic distances in Europe.
#    Coverage: EEA39.  The small part of Russia west of 31.5° E in Europe.gpkg is
#    outside EU-Hydro, so distances there are too large.
#    Result: one static raster (km to the nearest EU-Hydro water feature).
#    Reference: European Environment Agency (EEA). EU-Hydro River Network Database.
#      Copernicus Land Monitoring Service. https://land.copernicus.eu/imagery-in-situ/eu-hydro
#===============================================================================

water_layers <- c("River_Net_l", "Canals_l", "InlandWater", "Transit_p", "Coastal_p")
chunk_size   <- 250000L   # features read at a time

step("Distance to water (EU-Hydro, from 05f download)", {

  dist_dir <- file.path(dir_env, "dist_water")
  raw_dir  <- file.path(dist_dir, "raw")
  out_dist <- file.path(dist_dir, "dist_water.tif")

  if (file.exists(out_dist) && !overwrite) {
    message("  dist_water.tif already exists, skipping.")
  } else {

  gpkg <- list.files(path = raw_dir, pattern = "\\.gpkg$", recursive = TRUE, full.names = TRUE)
  if (length(gpkg) == 0)
    stop("No EU-Hydro GeoPackage in ", raw_dir, " — run scripts/05f_download_euhydro.R first.")

  # 1 km grid in EPSG:3035 covering the template
  grid_3035 <- terra::rast(extent = terra::ext(terra::project(x = template, y = "EPSG:3035")),
                           resolution = 1000, crs = "EPSG:3035")

  water_r <- NULL
  n_used  <- 0L
  for (f in gpkg) {
    lyr_info <- sf::st_layers(dsn = f)
    lyr_use  <- base::intersect(water_layers, lyr_info$name)
    message("  ", basename(f), ": using ", paste(lyr_use, collapse = ", "),
            " (available: ", paste(lyr_info$name, collapse = ", "), ")")

    for (lyr in lyr_use) {
      n_feat <- lyr_info$features[lyr_info$name == lyr]
      starts <- seq(from = 0L, to = max(0L, n_feat - 1L), by = chunk_size)
      message("    ", lyr, ": ", n_feat, " features in ", length(starts), " chunk(s)")
      for (s in starts) {
        v <- terra::vect(x = f, layer = lyr,
                         query = sprintf("SELECT * FROM \"%s\" ORDER BY rowid LIMIT %d OFFSET %d",
                                         lyr, chunk_size, s))
        if (nrow(v) == 0) next
        if (!terra::same.crs(x = v, y = grid_3035)) v <- terra::project(x = v, y = grid_3035)
        r <- terra::rasterize(x = v, y = grid_3035, touches = TRUE)
        water_r <- if (is.null(water_r)) r else terra::cover(x = water_r, y = r)
      }
      n_used <- n_used + 1L
    }
  }
  if (n_used == 0)
    stop("None of the layers ", paste(water_layers, collapse = ", "),
         " found in the GeoPackage(s) — check the layer names printed above.")

  message("  Computing distance raster ...")
  dist_r        <- terra::distance(x = water_r) / 1000
  dist_r        <- terra::project(x = dist_r, y = template, method = "bilinear")
  names(dist_r) <- "dist_water_km"

  dir.create(dist_dir, recursive = TRUE, showWarnings = FALSE)
  writeRaster(x = dist_r, filename = out_dist, overwrite = TRUE,
              datatype = "FLT4S", gdal = c("COMPRESS=DEFLATE"))
  message("  saved: dist_water.tif  (km to nearest EU-Hydro water feature)")
  }
})

#===============================================================================
# F. Artificial light at night (ALAN) — VIIRS EOG VNL v2.2 annual composite
#    Earth Observation Group (EOG) VIIRS Night Lights v2.2 (VNL v22)
#    Average radiance (nW/cm²/sr), cloud-masked, fires and gas-flares removed.
#    Coverage: 2012–present (new year added ~6 months after year end).
#    Resolution: 15 arc-seconds (~500 m) → averaged onto the 1 km template.
#    ** FREE ACCOUNT REQUIRED at https://eogdata.mines.edu/ (register once) **
#    The server redirects unauthenticated requests to a login page since ~2024.
#    Once you have an account, download the "average_masked" .dat.tif.gz file of
#    each year and place it in data/env/alan/raw/ — this section crops and
#    resamples it.  Other products of the same year (average, median, cf_cvg,
#    lit_mask) are ignored.
#    Browse archive: https://eogdata.mines.edu/nighttime_light/annual/v22/
#    Reference: Elvidge, C.D., Baugh, K., Zhizhin, M., Hsu, F.C. & Ghosh, T.
#      (2017). VIIRS night-time lights. International Journal of Remote Sensing,
#      38(21), 5860–5879. doi:10.1080/01431161.2017.1342050
#
#    Filename pattern (v22, 2012–2021 batch processed 2022-05-30):
#      VNL_v22_npp_{YYYY}_global_vcmslcfg_c202205302300.average_masked.dat.tif.gz
#    Years 2022+ have different processing-date suffixes — check the archive.
#===============================================================================

step("VIIRS annual night lights — EOG VNL v22 (free account + manual download required)", {

  alan_dir <- file.path(dir_env, "alan")
  raw_dir  <- file.path(alan_dir, "raw")
  dir.create(raw_dir, recursive = TRUE, showWarnings = FALSE)

  years_alan <- years_window[years_window >= 2012]
  failed     <- character(0)

  for (yr in years_alan) {
    out_alan <- file.path(alan_dir, sprintf("%d.tif", yr))
    if (file.exists(out_alan) && !overwrite) { message("  ", yr, ": exists, skipping"); next }

    raw_files <- list.files(path       = raw_dir,
                            pattern    = sprintf("_%d_.*average_masked.*\\.tif(\\.gz)?$", yr),
                            full.names = TRUE)

    if (length(raw_files) == 0) {
      message("  SKIP ", yr, ": no average_masked VNL file in ", raw_dir,
              "\n    Download from https://eogdata.mines.edu/nighttime_light/annual/v22/", yr,
              "/ (free account required)")
      failed <- c(failed, paste(yr, "(no file)"))
      next
    }
    if (length(raw_files) > 1) message("  ", yr, ": several files, using ", basename(raw_files[1]))

    message("  Processing ALAN ", yr, " from ", basename(raw_files[1]), " ...")
    src <- if (grepl(pattern = "\\.gz$", x = raw_files[1])) paste0("/vsigzip/", raw_files[1]) else raw_files[1]
    ok  <- tryCatch({
      r <- rast(x = src)
      r <- crop(x = r, y = template, snap = "out")
      r <- resample(x = r, y = template, method = "average")
      writeRaster(x = r, filename = out_alan, overwrite = TRUE,
                  datatype = "FLT4S", gdal = c("COMPRESS=DEFLATE"))
      message("  saved: ", basename(out_alan), "  (nW/cm²/sr)")
      TRUE
    }, error = function(e) {
      message("  FAILED for ", yr, ": ", conditionMessage(e))
      FALSE
    })
    if (!ok) failed <- c(failed, as.character(yr))
  }

  # report missing/failed years in the log instead of "ok"
  if (length(failed) > 0) stop("years missing or failed: ", paste(failed, collapse = ", "))
})

#===============================================================================
# Log
#===============================================================================

write.csv(x = log_env, file = file.path(dir_env, "download_log.csv"), row.names = FALSE)
print(log_env, right = FALSE)

message(
  "\nSections A, D2, E, F completed (or skipped where files already exist).\n",
  "\nFor the remaining variables, run:\n",
  "  B/B2: sbatch scripts/05a_lulc.slrm   (Esri IO LULC, no credentials)\n",
  "  C1:   sbatch scripts/05b_era5.slrm   (ERA5-Land — ecmwfr_PAT in ~/.Renviron)\n",
  "  C2:   sbatch scripts/05c_snow.slrm   (MODIS snow — ~/.netrc NASA Earthdata)\n",
  "  D0:   Rscript scripts/05d_crop_ndvi_local.R (crop the older global NDVI files)\n",
  "  D1:   sbatch scripts/05e_ndvi.slrm   (MODIS NDVI — APPEEARS_USER in ~/.Renviron)\n",
  "  E:    Rscript scripts/05f_download_euhydro.R (CLMS service key), then re-run this script\n",
  "\nManual download needed before F:\n",
  "  F: VNL average_masked .dat.tif.gz → data/env/alan/raw/ (free account eogdata.mines.edu)"
)

################################################################################
