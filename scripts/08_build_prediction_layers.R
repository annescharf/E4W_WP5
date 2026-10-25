### Eu4Warning
### Habitat suitability of European birds by month
### 08 - Environmental layers for the predictions
### Authors: Safi K.
### Based on scripts_old/03_monthlyAverageNDVI_MPCDF.R
###
### Summary:
###   For every variable in env_vars, builds raster layers cut to the study area
###   for three prediction sets:
###     "avg"               — average month, mean over years_window (e.g. average January)
###     year_last_complete  — each month of the most recent complete year
###     year_running        — each month of the running year (skips future months)
###   Monthly variables: only the exact month; missing → no layer, no prediction.
###   Annual variables:  closest available year; "avg" = mean over years_window
###                      (categorical: year nearest the window midpoint).
###   Static variables:  one layer in dir_layers/static (built on item 1 only).
###   Missing values (e.g. cloud-filtered NDVI) stay NA; "avg" mean ignores them.
###
### HPC: Yes — one SLURM array job per set × month combination.
###   Items 1–12 = avg Jan–Dec; 13–24 = last complete year; 25–36 = running year.
###
### Output: dir_layers/<set>/<variable>_<MM>.tif
###
### Run for all sets & months:          Rscript scripts/08_build_prediction_layers.R
### Run for set/month number i (SLURM): Rscript scripts/08_build_prediction_layers.R i

source("scripts/00_config.R")

message("=== 08_build_prediction_layers.R ===")
message("  Builds cropped env rasters for three prediction sets:")
message("  'avg' (average month), year_last_complete, year_running.")
message("  Output: dir_layers/<set>/<variable>_<MM>.tif  — used by 11.")
message("  HPC: Yes — one SLURM array job per set × month combination (items 1-36).")

library(terra)

# study area
Eu     <- read_study_area()
Eu_v   <- vect(sf::st_sf(geometry = Eu))   # st_sf() wraps sfc → sf before vect()
Eu_ext <- ext(Eu_v)

# cut a list of raster files to the study area & combine them
# (mean over the files; for categorical data the first file is used)
make_layer <- function (paths, categorical) {

  r <- rast(lapply(paths, function(p) crop(x = rast(p), y = Eu_ext, snap = "out")))

  if (nlyr(r) > 1) {
    r <- if (categorical) r[[1]] else mean(r, na.rm = TRUE)
  }

  r <- mask(x = r, mask = Eu_v)

  if (layer_agg_factor > 1) {
    r <- aggregate(x = r, fact = layer_agg_factor, fun = if (categorical) "modal" else "mean", na.rm = TRUE)
  }

  return(r)
}

write_layer <- function (r, var, file) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  names(r) <- var$name
  writeRaster(x = r, filename = file, overwrite = TRUE,
              datatype = if (var$categorical) "INT2S" else "FLT4S",
              gdal = c("COMPRESS=DEFLATE", "PREDICTOR=2"))
}

#-------------------------------------------------------------------------------

sets <- prediction_sets()

for (i in items_to_run(seq_len(nrow(sets)))) {

  set <- sets$set[i]
  mon <- sets$month[i]

  for (v in seq_len(nrow(env_vars))) {

    var  <- env_vars[v, ]
    file <- layer_path(set = set, var = var, month = mon)

    # static variables: one layer, made with item 1
    if (var$temporal == "static" && i != 1) next

    if (file.exists(file) && !overwrite) next

    files <- layer_files(var)

    if (var$temporal == "static") {
      paths <- files$path

    } else if (var$temporal == "monthly") {
      if (set == "avg") {
        wanted <- as.Date(sprintf("%04d-%02d-15", years_window, mon))
      } else {
        wanted <- as.Date(sprintf("%04d-%02d-15", sets$year[i], mon))
      }
      paths <- files$path[files$date %in% wanted]

    } else if (var$temporal == "annual") {
      if (set == "avg" && !var$categorical) {
        paths <- files$path[as.integer(format(files$date, "%Y")) %in% years_window]
      } else {
        target <- if (set == "avg") as.Date(sprintf("%04d-07-01", round(mean(years_window)))) else as.Date(sprintf("%04d-07-01", sets$year[i]))
        paths  <- files$path[which.min(abs(as.numeric(files$date - target)))]
      }
    }

    if (length(paths) == 0) {
      message("No data for ", var$name, ", set ", set, ", month ", mon, " - skipped")
      next
    }

    message(var$name, ", set ", set, ", month ", mon, ": ", length(paths), " file(s)")

    write_layer(r = make_layer(paths = paths, categorical = var$categorical), var = var, file = file)
  }
}

################################################################################
