### E4Warning
### Habitat suitability of European birds by month
### 05i - Environmental data: static and computed layers on the 1 km grid
### Authors: Murat Biricik, Anne K Scharf
###
### Summary:
###   Post-processing of the downloaded environmental source files: brings them
###   onto the common 1 km grid and computes the derived variables.  Nothing is
###   downloaded here; the inputs come from
###
###     05a_lulc_year.R         — land-cover shares                        (B2)
###     05d/05e                 — monthly NDVI                             (D2)
###     05f_download_euhydro.R  — EU-Hydro GeoPackages, data/env/dist_water/raw/ (E)
###     05h_download_env.R      — WorldClim elevation, data/env/elevation/raw/ (A);
###                               checks the manually downloaded VNL files,
###                               data/env/alan/raw/                         (F)
###
###   Sections:
###     A.  Elevation                        — cropped to the template
###     B2. Yearly land-cover heterogeneity  — computed from the 05a shares
###     D2. Yearly NDVI mean and seasonality — computed from the monthly NDVI
###     E.  Distance to nearest water body   — computed from the EU-Hydro GeoPackages
###     F.  Artificial light at night        — mean of the available VNL years,
###                                            one static layer
###
###   Output folders are those of env_vars in 00_config(_hpc).R.  All outputs are on
###   the common 1 km grid: 1/120° on the extent of Europe.gpkg (EPSG:4326) — the
###   grid of the NDVI (05e/05d), land cover (05a) and elevation, so all layers line
###   up cell by cell; every output is checked against this grid before it is saved.
###   Every file is written under a temporary name and renamed when complete, so a
###   killed run leaves no broken file.
###
###   Runs last of the 05 scripts: after 05a, 05d/05e, 05f and 05h (local) are
###   complete and their raw files are on this machine.  Sections whose input is missing
###   fail with a message; the others still run.  Existing outputs are skipped
###   unless overwrite = TRUE.  Check the result with 05g_check_downloads.slrm.
###
###   Config: on the HPC (run from the parent of e4w/) e4w/scripts/00_config_hpc.R
###   is used, locally (run from the project folder) scripts/00_config.R.
###
### HPC: Yes — the land cover and NDVI it needs, and step 06 that uses its output,
###   are on the HPC: run via scripts/05i_process_env.slrm (one task, ~1-3 h;
###   section E is the slowest).  Before submitting, copy to the HPC:
###     data/env/dist_water/raw/   (EU-Hydro GeoPackages from 05f)
###     data/env/alan/raw/         (VNL average_masked files, section F)
###     data/env/elevation/raw/    (WorldClim elevation from 05h, run locally)
###
### Run: sbatch e4w/scripts/05i_process_env.slrm   (from the parent of e4w/)
###      or locally: Rscript hsm/scripts/05i_process_env.R

# HPC jobs run from the parent of e4w/, local runs from the project folder
if (file.exists("e4w/scripts/00_config_hpc.R")) {
  source("e4w/scripts/00_config_hpc.R")
} else {
  source("hsm/scripts/00_config.R")
}

message("=== 05i_process_env.R ===")
message("  Sections: A (elevation), B2 (land-cover heterogeneity), D2 (NDVI yearly indices),")
message("            E (dist water), F (ALAN).")
message("  Inputs: 05a (land cover), 05d/05e (NDVI), 05f (EU-Hydro), 05h (elevation, ALAN).")
message("  HPC: Yes (05i_process_env.slrm)")

library(terra)

#-------------------------------------------------------------------------------

# output folder of a variable, from env_vars (with e4w/ on the HPC)
var_dir <- function(name) env_vars$dir[env_vars$name == name]
dir_env <- dirname(var_dir("Elev"))   # data/env

eu_poly   <- terra::vect(eu_file)
if (!terra::is.lonlat(eu_poly)) eu_poly <- terra::project(x = eu_poly, y = "EPSG:4326")
eu_extent <- terra::ext(eu_poly)

# common 1 km grid — identical to the template of 05a, 05e and 05d
template <- terra::rast(extent = eu_extent, resolution = 1/120, crs = "EPSG:4326")

# terra's memfrac refers to the RAM of the whole node, not to the SLURM limit
# (05i_process_env.slrm: --mem=48000); give terra an explicit share of the job
# memory instead, so it uses temporary files rather than exceeding the limit
mem_job_gb <- as.numeric(Sys.getenv("SLURM_MEM_PER_NODE", unset = "16000")) / 1024
terraOptions(memmax = 0.5 * mem_job_gb, progress = 0)

# bring a raster onto the template: crop(snap = "out") can add an edge row/column
# through floating-point noise, so crop to the nearest cells and resample if the
# grid still differs
on_template <- function(r, method = "near") {
  r <- crop(x = r, y = template, snap = "near")
  if (!compareGeom(x = r, y = template, stopOnError = FALSE))
    r <- resample(x = r, y = template, method = method)
  r
}

# write under a temporary name, check the grid, then rename
write_layer <- function(r, dest, datatype = "FLT4S") {
  if (!compareGeom(x = r, y = template, stopOnError = FALSE))
    stop(basename(dest), " is not on the common 1/120° grid")
  dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)
  tmp <- sub("\\.tif$", ".part.tif", dest)
  writeRaster(x = r, filename = tmp, overwrite = TRUE,
              datatype = datatype, gdal = c("COMPRESS=DEFLATE"))
  file.rename(from = tmp, to = dest)
  invisible(dest)
}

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
# A. Elevation (WorldClim 2.1, 30 s, ~1 km), downloaded by 05h into
#    data/env/elevation/raw/; the WorldClim grid is the 1/120° grid, so the
#    global file is only cropped
#===============================================================================

step("Elevation (WorldClim 2.1, 30 s, from 05h download)", {
  dest <- file.path(var_dir("Elev"), "elevation.tif")
  src  <- file.path(var_dir("Elev"), "raw", "wc2.1_30s_elev.tif")
  if (file.exists(dest) && !overwrite) {
    message("  elevation.tif already exists, skipping.")
  } else {
    if (!file.exists(src))
      stop(src, " not found — run scripts/05h_download_env.R first.")
    write_layer(r = on_template(r = rast(x = src)), dest = dest)
    message("  saved: elevation.tif")
  }
})

#===============================================================================
# B2. Yearly land-cover heterogeneity — Shannon diversity of the 7 land-cover
#     shares of 05a (trees, crops, grass_shrub, built, wetland, bare, water):
#       H = -sum(p_i * ln p_i),  0 * ln 0 = 0,   0 (one class) to ln 7 = 1.95
#     The shares (0-10000 = 0-100 % of the observed 10 m cells) do not add up to
#     100 % where there is snow/ice (counted in the denominator, no layer of its
#     own, see 05a), so they are rescaled to sum to 1 first; a cell with only
#     snow/ice gets H = 0.  Cells without observed 10 m cells are NA.
#     Computed for every year with all 7 share files (2017-2023, see 05a); 06
#     uses the nearest year for the other years.
#===============================================================================

step("Yearly land-cover heterogeneity (Shannon, from 05a)", {

  lc_names <- c("LC_tree", "LC_crop", "LC_grass", "LC_built", "LC_wetland", "LC_bare", "LC_water")
  het_dir  <- var_dir("LC_heterogeneity")
  het_file <- env_vars$file[env_vars$name == "LC_heterogeneity"]
  n_saved  <- 0L

  for (yr in c(years_window, year_running)) {

    out_het <- file.path(het_dir, format(as.Date(sprintf("%d-07-01", yr)), het_file))
    if (file.exists(out_het) && !overwrite) next

    lc_files <- vapply(lc_names, function(nm) {
      file.path(var_dir(nm), format(as.Date(sprintf("%d-07-01", yr)),
                                    env_vars$file[env_vars$name == nm]))
    }, character(1))
    if (!all(file.exists(lc_files))) next   # year not in the land-cover source

    shares <- rast(x = lc_files) / 10000
    total  <- sum(shares)
    p      <- shares / total
    het    <- -sum(ifel(test = p > 0, yes = p * log(p), no = 0))
    het    <- ifel(test = total == 0, yes = 0, no = het)   # only snow/ice
    names(het) <- "LC_heterogeneity"

    write_layer(r = on_template(r = het), dest = out_het)
    message("  saved land-cover heterogeneity for ", yr)
    n_saved <- n_saved + 1L
  }
  n_have <- length(list.files(path = het_dir, pattern = "^[0-9]{4}\\.tif$"))
  if (n_have == 0)
    stop("no land-cover share files of 05a found in ", var_dir("LC_tree"))
  message("  ", n_saved, " year(s) computed, ", n_have, " on disk.")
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
#     years_window; 06 and 08 use the closest year for the running year.
#===============================================================================

ndvi_min_valid <- 3   # minimum number of valid months per cell and year

step("Yearly NDVI mean and seasonality", {

  ndvi_var      <- env_vars[env_vars$name == "NDVI", ]
  ndvi_mean_dir <- var_dir("NDVI_mean")
  ndvi_var_dir  <- var_dir("NDVI_var")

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
    ndvi_stack <- rast(x = lapply(ndvi_files, function(f) on_template(r = rast(x = f))))
    n_valid    <- sum(!is.na(ndvi_stack))
    too_few    <- n_valid < ndvi_min_valid

    ndvi_mean <- mask(x = mean(ndvi_stack, na.rm = TRUE), mask = too_few, maskvalues = 1)
    ndvi_amp  <- mask(x = max(ndvi_stack, na.rm = TRUE) - min(ndvi_stack, na.rm = TRUE),
                      mask = too_few, maskvalues = 1)

    write_layer(r = ndvi_mean, dest = out_mean)
    write_layer(r = ndvi_amp,  dest = out_var)

    message("  saved NDVI mean and variation for ", yr)
    rm(ndvi_stack, n_valid, too_few, ndvi_mean, ndvi_amp)
    gc(verbose = FALSE)   # 12 x 1 km layers per year: free them before the next year
  }
})

#===============================================================================
# E. Distance to nearest water body (EU-Hydro River Network Database v1.3)
#    Source: Copernicus Land Monitoring Service — EU-Hydro (free, open), downloaded
#    by 05f_download_euhydro.R into data/env/dist_water/raw/ (one euhydro_<basin>
#    GeoPackage per basin, in any subfolder of raw/; the drainage_network_* files
#    next to them are not used).  Basins in basins_skip (French Guiana, in South
#    America, outside the study area) are not read.
#    Water features: the layers in water_layers (rivers, canals, lakes/reservoirs,
#    transitional and coastal waters).  Each layer is read in chunks and
#    rasterised on a 1 km grid in EPSG:3035 (LAEA Europe, the CRS of EU-Hydro;
#    touches = TRUE, so streams narrower than a cell are kept); terra::distance()
#    then gives, for every cell, the distance to the nearest water cell (0 = water
#    in the cell), and the result is projected (bilinear) onto the 1/120° template.
#    Computing the distance on the metric grid is ~20x faster than on the lon/lat
#    grid (which did not finish in 10 min for Europe); LAEA distances are within
#    ~1-2 % of geodesic distances in Europe.
#    Coverage: EEA39.  Cells outside the EU-Hydro basins (the RiverBasins layer of
#    each GeoPackage, e.g. the parts of Russia in Europe.gpkg not drained by the
#    Neva basin) are set to NA: there the nearest mapped water is not the nearest
#    real water, so the distance would be too large.
#    Result: one static raster (km to the nearest EU-Hydro water feature).
#    Reference: European Environment Agency (EEA). EU-Hydro River Network Database.
#      Copernicus Land Monitoring Service. https://land.copernicus.eu/imagery-in-situ/eu-hydro
#===============================================================================

water_layers <- c("River_Net_l", "Canals_l", "InlandWater", "Transit_p", "Coastal_p")
basin_layer  <- "RiverBasins"
chunk_size   <- 250000L   # features read at a time
basins_skip  <- c("fr_guiana")   # euhydro_<basin>_*.gpkg outside the study area

step("Distance to water (EU-Hydro, from 05f download)", {

  dist_dir <- var_dir("Dist_water")
  raw_dir  <- file.path(dist_dir, "raw")
  out_dist <- file.path(dist_dir, env_vars$file[env_vars$name == "Dist_water"])

  if (file.exists(out_dist) && !overwrite) {
    message("  ", basename(out_dist), " already exists, skipping.")
  } else {

  gpkg <- list.files(path = raw_dir, pattern = "^euhydro_.*\\.gpkg$", recursive = TRUE,
                     full.names = TRUE)
  if (length(gpkg) == 0)
    stop("No euhydro_*.gpkg in ", raw_dir, " — run scripts/05f_download_euhydro.R ",
         "and copy data/env/dist_water/raw/ to this machine first.")
  skip <- grepl(pattern = paste0("^euhydro_(", paste(basins_skip, collapse = "|"), ")_"),
                x = basename(gpkg))
  if (any(skip)) message("  not used (outside the study area): ",
                         paste(basename(gpkg[skip]), collapse = ", "))
  gpkg <- gpkg[!skip]
  message("  ", length(gpkg), " EU-Hydro GeoPackage(s).")

  # 1 km grid in EPSG:3035 covering the template
  grid_3035 <- terra::rast(extent = terra::ext(terra::project(x = template, y = "EPSG:3035")),
                           resolution = 1000, crs = "EPSG:3035")

  # rasterise one layer of one GeoPackage in chunks; NULL if it has no features
  rasterise_layer <- function(f, lyr, n_feat) {
    out <- NULL
    for (s in seq(from = 0L, to = max(0L, n_feat - 1L), by = chunk_size)) {
      v <- terra::vect(x = f, layer = lyr,
                       query = sprintf("SELECT * FROM \"%s\" ORDER BY rowid LIMIT %d OFFSET %d",
                                       lyr, chunk_size, s))
      if (nrow(v) == 0) next
      if (!terra::same.crs(x = v, y = grid_3035)) v <- terra::project(x = v, y = grid_3035)
      r   <- terra::rasterize(x = v, y = grid_3035, touches = TRUE)
      out <- if (is.null(out)) r else terra::cover(x = out, y = r)
    }
    out
  }

  water_r <- NULL
  basin_r <- NULL
  n_used  <- 0L
  for (f in gpkg) {
    lyr_info <- sf::st_layers(dsn = f)
    lyr_use  <- base::intersect(water_layers, lyr_info$name)
    message("  ", basename(f), ": ", paste(lyr_use, collapse = ", "))

    for (lyr in lyr_use) {
      r <- rasterise_layer(f = f, lyr = lyr, n_feat = lyr_info$features[lyr_info$name == lyr])
      if (!is.null(r)) water_r <- if (is.null(water_r)) r else terra::cover(x = water_r, y = r)
      n_used <- n_used + 1L
    }
    if (basin_layer %in% lyr_info$name) {
      r <- rasterise_layer(f = f, lyr = basin_layer,
                           n_feat = lyr_info$features[lyr_info$name == basin_layer])
      if (!is.null(r)) basin_r <- if (is.null(basin_r)) r else terra::cover(x = basin_r, y = r)
    }
  }
  if (n_used == 0)
    stop("None of the layers ", paste(water_layers, collapse = ", "),
         " found in the GeoPackage(s) — check the layer names printed above.")
  if (is.null(basin_r))
    stop("No ", basin_layer, " layer found — cannot mask the area outside EU-Hydro.")

  message("  Computing distance raster ...")
  dist_r <- terra::distance(x = water_r) / 1000
  # outside the EU-Hydro basins the nearest mapped water is not the nearest water;
  # water cells themselves (coast, sea) are kept even if outside a basin polygon
  dist_r <- terra::mask(x = dist_r, mask = terra::cover(x = basin_r, y = water_r))
  dist_r <- terra::project(x = dist_r, y = template, method = "bilinear")
  names(dist_r) <- "dist_water_km"

  write_layer(r = dist_r, dest = out_dist)
  message("  saved: ", basename(out_dist), "  (km to nearest EU-Hydro water feature; ",
          "NA outside EU-Hydro)")
  }
})

#===============================================================================
# F. Artificial light at night (ALAN) — VIIRS EOG VNL v2 annual composites,
#    averaged into ONE static layer
#    Earth Observation Group (EOG) VIIRS Night Lights v2 (VNL v2/v22)
#    Average radiance (nW/cm²/sr), cloud-masked, fires and gas-flares removed.
#    Coverage: 2012–present (new year added ~6 months after year end).
#    Resolution: 15 arc-seconds (~500 m) → averaged onto the 1 km template.
#    The "average_masked" .dat.tif.gz file of each year is downloaded by hand
#    into data/env/alan/raw/ (free EOG account, see 05h, which checks them).
#    Other products of the same year (average, median, cf_cvg, lit_mask) are ignored.
#    Browse archive: https://eogdata.mines.edu/nighttime_light/annual/v22/
#    Reference: Elvidge, C.D., Baugh, K., Zhizhin, M., Hsu, F.C. & Ghosh, T.
#      (2017). VIIRS night-time lights. International Journal of Remote Sensing,
#      38(21), 5860–5879. doi:10.1080/01431161.2017.1342050
#
#    Why one static layer: only some years of years_window are on disk (2022-2025
#    on 2026-10-26), and in Europe the years correlate at r = 0.97-0.99 (log
#    radiance, 1 km); the year-to-year change of lit cells (~8-10 %) is partly
#    sensor change (2022: NOAA-20, 2023+: Suomi NPP) and the LED switch, which
#    VIIRS (blind below 500 nm) sees as dimming (Kyba et al. 2017, Science
#    Advances 3:e1701528).  ALAN is used as a spatial proxy of urbanisation /
#    human disturbance, so the mean of all available years in years_window is
#    used for every record and prediction.  The years used are written to
#    alan_mean_years.txt; the layer is recomputed when that set changes (e.g. a
#    new year downloaded at the yearly rerun, or an old one leaving the window).
#===============================================================================

step("Night lights — mean of the EOG VNL annual composites (manual download, see 05h)", {

  alan_dir   <- var_dir("ALAN")
  raw_dir    <- file.path(alan_dir, "raw")
  out_alan   <- file.path(alan_dir, env_vars$file[env_vars$name == "ALAN"])
  years_file <- file.path(alan_dir, "alan_mean_years.txt")

  # one raw file per year of years_window (VNL starts 2012)
  years_alan <- years_window[years_window >= 2012]
  raw_files  <- vapply(years_alan, function(yr) {
    f <- list.files(path       = raw_dir,
                    pattern    = sprintf("_%d_.*average_masked.*\\.tif(\\.gz)?$", yr),
                    full.names = TRUE)
    if (length(f) > 1) message("  ", yr, ": several files, using ", basename(f[1]))
    if (length(f) == 0) NA_character_ else f[1]
  }, character(1))
  names(raw_files) <- years_alan
  raw_files <- raw_files[!is.na(raw_files)]
  if (length(raw_files) == 0)
    stop("no average_masked VNL file for ", min(years_alan), "-", max(years_alan),
         " in ", raw_dir, " (see 05h)")
  message("  years on disk: ", paste(names(raw_files), collapse = ", "),
          "  (", length(years_alan) - length(raw_files), " of ", length(years_alan),
          " years of the window missing)")

  years_done <- if (file.exists(years_file)) readLines(con = years_file) else character(0)
  if (file.exists(out_alan) && !overwrite && identical(years_done, names(raw_files))) {
    message("  ", basename(out_alan), " already exists for these years, skipping.")
  } else {
    yearly <- lapply(seq_along(raw_files), function(k) {
      message("  reading ", names(raw_files)[k], ": ", basename(raw_files[k]))
      src <- if (grepl(pattern = "\\.gz$", x = raw_files[k])) paste0("/vsigzip/", raw_files[k]) else raw_files[k]
      r   <- crop(x = rast(x = src), y = template, snap = "out")
      resample(x = r, y = template, method = "average")
    })
    alan <- mean(rast(x = yearly), na.rm = TRUE)
    names(alan) <- "alan_mean"
    rm(yearly); gc(verbose = FALSE)

    write_layer(r = alan, dest = out_alan)
    writeLines(text = names(raw_files), con = years_file)
    message("  saved: ", basename(out_alan), "  (mean nW/cm²/sr of ",
            paste(names(raw_files), collapse = ", "), ")")
  }
})

#===============================================================================
# Log
#===============================================================================

write.csv(x = log_env, file = file.path(dir_env, "process_log.csv"), row.names = FALSE)
print(log_env, right = FALSE)

n_fail <- sum(log_env$status != "ok")
message(
  "\n", nrow(log_env) - n_fail, " of ", nrow(log_env), " sections ok",
  if (n_fail > 0) paste0("; ", n_fail, " FAILED (see the log above)"), ".\n",
  "A failed section usually means a missing input: the downloads are 05a-05f and\n",
  "05h (summary printed by 05h_download_env.R).  Fix it and resubmit; existing\n",
  "outputs are skipped.\n",
  "Check all layers with: sbatch e4w/scripts/05g_check_downloads.slrm"
)

# non-zero exit status, so a failed section shows up as FAILED in SLURM (sacct)
if (n_fail > 0) quit(save = "no", status = 1)

################################################################################
