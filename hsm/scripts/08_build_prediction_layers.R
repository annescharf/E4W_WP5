### E4Warning
### Habitat suitability of European birds by month
### 08 - Environmental layers for the predictions
### Authors: Anne K Scharf
### Based on scripts_old/03_monthlyAverageNDVI_MPCDF.R
###
### Summary:
###   For every variable in env_vars, builds raster layers on the common 1 km grid
###   (1/120° on the extent of Europe.gpkg, EPSG:4326 — the grid of 05a/05e/05i),
###   masked to the study area, for three prediction sets:
###     "avg"               — average month, mean over years_window (e.g. average January)
###     year_last_complete  — each month of the most recent complete year
###     year_running        — each month of the running year (skips future months)
###   Monthly variables: the exact month must exist (missing → no layer, no
###                      prediction); "avg" = mean of that month over years_window.
###   Annual variables:  closest available year; "avg" = mean over years_window
###                      (categorical: year nearest the window midpoint).
###   Static variables:  one layer in dir_layers/static (built by item 1 only).
###   For the running year, months for which no monthly variable has data yet are
###   skipped completely (no annual layers either: 11 could not use them).
###
###   Every layer ends up on the common 1 km grid, so 11 can stack them:
###     - layers already on the 1/120° grid are only cropped;
###     - coarser layers (ERA5-Land Temp/Prec 0.1°, snow 0.05°) are resampled
###       bilinearly (smooth surface instead of 11 km blocks); categorical layers
###       would be resampled with "near".
###   Each layer is checked against the grid before it is saved, and written
###   under a temporary name and renamed when complete, so a killed task leaves no
###   broken file.
###
###   Rebuilding: next to each layer, <layer>.inputs.txt lists the input files it
###   was built from. A layer is skipped if it is up to date and rebuilt if
###     - it does not exist, or overwrite = TRUE;
###     - the list of input files changed — e.g. at the yearly rerun the 10-year
###       window of "avg" moves, or the former running year (now the last complete
###       year) can fill its empty cells from newer years;
###     - an input file is newer than the layer — e.g. alan_mean.tif recomputed by
###       05i after a new VNL year, or a broken input re-downloaded.
###   So the script can simply be rerun every year (and resubmitted after
###   failures); only layers whose inputs changed are rebuilt.
###
###   Empty (NA) cells are filled as for the occurrence records in 06
###   (annotate_env() in funcs.R), so that maps and training data match:
###     1. the cell's own value in the layer (for "avg": the mean over the years,
###        which ignores NA years);
###     2. empty: the mean of the valid cells among its 8 neighbours, on the
###        layer's own grid (before resampling) — so the coast does not get a
###        band of NA where an 11 km ERA5 cell or a 1 km land cell is sea;
###        skipped for categorical variables;
###     3. still empty (year sets only): steps 1-2 in the same calendar month
###        (monthly variables) or another year (annual variables) up to
###        annot_max_year_gap years away, nearest first, earlier year on ties —
###        cloud gaps in NDVI and snow;
###     4. still empty: NA (open sea, polar night) — no prediction in that cell.
###   Afterwards the layer is masked to Europe.gpkg.
###
###   Config: on the HPC (run from the parent of e4w/) e4w/scripts/00_config_hpc.R
###   is used, locally (run from the project folder) scripts/00_config.R.
###
### HPC: Yes — one SLURM array task per set × month via scripts/08_build_prediction_layers.slrm
###   (--array=1-36). Items 1–12 = avg Jan–Dec; 13–24 = last complete year;
###   25–36 = running year. Run after all 05 steps are complete.
###   Test (fake HPC folder, 17 variables): ~2 min and < 5 GB per task.
###
### Output: dir_layers/<set>/<variable>_<MM>.tif  (static variables: dir_layers/static/)
###
### Run for all sets & months:          Rscript hsm/scripts/08_build_prediction_layers.R
### Run for set/month number i (SLURM): Rscript e4w/scripts/08_build_prediction_layers.R i

# HPC jobs run from the parent of e4w/, local runs from the project folder
if (file.exists("e4w/scripts/00_config_hpc.R")) {
  source("e4w/scripts/00_config_hpc.R")
} else {
  source("hsm/scripts/00_config.R")
}

message("=== 08_build_prediction_layers.R ===")
message("  Builds env rasters on the common 1 km grid for three prediction sets:")
message("  'avg' (average month), year_last_complete, year_running.")
message("  Output: dir_layers/<set>/<variable>_<MM>.tif  — used by 11.")
message("  HPC: Yes — one SLURM array task per set × month (08_build_prediction_layers.slrm, items 1-36).")

library(terra)

# terra's memfrac refers to the RAM of the whole node, not to the SLURM limit;
# give terra an explicit share of the job memory instead
mem_job_gb <- as.numeric(Sys.getenv("SLURM_MEM_PER_NODE", unset = "16000")) / 1024
terraOptions(memmax = 0.5 * mem_job_gb, progress = 0)

# study area and common 1 km grid — identical to the template of 05a, 05e and 05i
Eu       <- read_study_area()
Eu_v     <- vect(sf::st_sf(geometry = Eu))   # st_sf() wraps sfc → sf before vect()
template <- rast(extent = ext(Eu_v), resolution = 1/120, crs = "EPSG:4326")
eu_mask  <- rasterize(x = Eu_v, y = template)

# grid of the written layers (coarser if layer_agg_factor > 1)
template_out <- if (layer_agg_factor > 1) aggregate(x = template, fact = layer_agg_factor) else template

#-------------------------------------------------------------------------------

# read one file, cropped to the template plus a margin of two of its own cells
# (so the neighbour fill and the bilinear resampling have values at the edge)
read_crop <- function (path) {
  r <- rast(path)
  crop(x = r, y = extend(x = ext(template), y = 2 * res(r)), snap = "out")
}

# step 2: empty cells get the mean of the valid cells among their 8 neighbours
fill_neighbours <- function (r, categorical) {
  if (categorical) return(r)
  focal(x = r, w = 3, fun = "mean", na.rm = TRUE, na.policy = "only")
}

# bring a layer onto the template: crop if it is already on the 1/120° grid,
# otherwise resample (bilinear; categorical: near)
to_template <- function (r, categorical) {
  if (isTRUE(all.equal(res(r), res(template)))) {
    r <- crop(x = r, y = template, snap = "near")
    if (compareGeom(x = r, y = template, stopOnError = FALSE)) return(r)
  }
  resample(x = r, y = template, method = if (categorical) "near" else "bilinear")
}

# one layer from a list of candidate files:
#   first = the main layer (or, for "avg", all files of the window, averaged);
#   fill  = further files, used in this order for cells still empty (step 3)
make_layer <- function (first, fill = character(0), categorical) {

  r <- rast(lapply(first, read_crop))
  if (nlyr(r) > 1) r <- if (categorical) r[[1]] else mean(r, na.rm = TRUE)
  r <- fill_neighbours(r = r, categorical = categorical)

  for (p in fill) {
    if (global(x = is.na(r), fun = "sum")[1, 1] == 0) break   # nothing left to fill
    r_p <- fill_neighbours(r = read_crop(p), categorical = categorical)
    r   <- cover(x = r, y = r_p)
  }

  r <- to_template(r = r, categorical = categorical)
  r <- mask(x = r, mask = eu_mask)

  if (layer_agg_factor > 1) {
    r <- aggregate(x = r, fact = layer_agg_factor, fun = if (categorical) "modal" else "mean", na.rm = TRUE)
  }

  return(r)
}

# check the grid, write under a temporary name, then rename
write_layer <- function (r, var, file) {
  if (!compareGeom(x = r, y = template_out, stopOnError = FALSE))
    stop(basename(file), " is not on the common grid")
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  names(r) <- var$name
  tmp <- sub(pattern = "\\.tif$", replacement = ".part.tif", x = file)
  writeRaster(x = r, filename = tmp, overwrite = TRUE,
              datatype = if (var$categorical) "INT2S" else "FLT4S",
              gdal = c("COMPRESS=DEFLATE", "PREDICTOR=2"))
  file.rename(from = tmp, to = file)
}

# candidate files for step 3, ordered by distance to target_year (ties: earlier year)
fill_files <- function (files, target_year, exclude) {
  yr   <- as.integer(format(files$date, "%Y"))
  gap  <- abs(yr - target_year)
  keep <- gap <= annot_max_year_gap & !files$path %in% exclude
  files$path[keep][order(gap[keep], yr[keep])]
}

# file next to a layer listing the input files it was built from
inputs_file <- function (file) sub(pattern = "\\.tif$", replacement = ".inputs.txt", x = file)

# reason to (re)build a layer, or NA if it is up to date: the layer is missing,
# overwrite = TRUE, it was built from other input files (e.g. the 10-year window
# moved at the yearly rerun, or new years can fill its empty cells), or an input
# file is newer than the layer (e.g. alan_mean.tif recomputed by 05i)
build_reason <- function (file, inputs) {
  if (overwrite)                            return("overwrite = TRUE")
  if (!file.exists(file))                   return("new")
  if (!file.exists(inputs_file(file)))      return("no list of input files")
  if (!identical(readLines(con = inputs_file(file)), inputs)) return("input files changed")
  if (any(file.mtime(inputs) > file.mtime(file))) return("input files updated")
  NA_character_
}

#-------------------------------------------------------------------------------

sets <- prediction_sets()
monthly_vars <- env_vars[env_vars$temporal == "monthly", ]
n_failed <- 0L

for (i in items_to_run(seq_len(nrow(sets)))) {

  set <- sets$set[i]
  mon <- sets$month[i]

  # running year: skip months for which no monthly variable has data yet
  # (static layers are built by item 1 = avg, so nothing is lost here)
  if (set != "avg" && nrow(monthly_vars) > 0) {
    has_month <- vapply(seq_len(nrow(monthly_vars)), function(v) {
      f <- layer_files(monthly_vars[v, ])
      any(f$date == as.Date(sprintf("%04d-%02d-15", sets$year[i], mon)))
    }, logical(1))
    if (!any(has_month)) {
      message("Set ", set, ", month ", mon, ": no monthly variable has data yet - skipped")
      next
    }
  }

  for (v in seq_len(nrow(env_vars))) {

    var  <- env_vars[v, ]
    file <- layer_path(set = set, var = var, month = mon)

    # static variables: one layer, made with item 1
    if (var$temporal == "static" && i != 1) next

    files <- layer_files(var)
    fill  <- character(0)

    if (var$temporal == "static") {
      first <- files$path

    } else if (var$temporal == "monthly") {
      same_month <- files[as.integer(format(files$date, "%m")) == mon, ]
      if (set == "avg") {
        first <- same_month$path[as.integer(format(same_month$date, "%Y")) %in% years_window]
      } else {
        # the exact month must exist; other years only fill its empty cells
        first <- same_month$path[as.integer(format(same_month$date, "%Y")) == sets$year[i]]
        fill  <- fill_files(files = same_month, target_year = sets$year[i], exclude = first)
      }

    } else if (var$temporal == "annual") {
      if (set == "avg" && !var$categorical) {
        first <- files$path[as.integer(format(files$date, "%Y")) %in% years_window]
      } else {
        target_year <- if (set == "avg") round(mean(years_window)) else sets$year[i]
        target      <- as.Date(sprintf("%04d-07-01", target_year))
        first       <- files$path[which.min(abs(as.numeric(files$date - target)))]
        if (set != "avg")
          fill <- fill_files(files = files, target_year = target_year, exclude = first)
      }
    }

    if (length(first) == 0) {
      message("No data for ", var$name, ", set ", set, ", month ", mon, " - skipped")
      next
    }

    # skip layers that are up to date
    inputs <- c(first, fill)
    reason <- build_reason(file = file, inputs = inputs)
    if (is.na(reason)) next

    message(var$name, ", set ", set, ", month ", mon, ": ", length(first), " file(s)",
            if (length(fill) > 0) paste0(" + ", length(fill), " for empty cells"),
            "  [", reason, "]")

    ok <- tryCatch({
      write_layer(r = make_layer(first = first, fill = fill, categorical = var$categorical),
                  var = var, file = file)
      # written after the layer: a task killed in between rebuilds the layer next time
      writeLines(text = inputs, con = inputs_file(file))
      TRUE
    }, error = function(e) {
      message("  ERROR ", var$name, ", set ", set, ", month ", mon, ": ", conditionMessage(e))
      FALSE
    })
    if (!ok) n_failed <- n_failed + 1L
  }
}

# non-zero exit status, so failed tasks show up as FAILED in SLURM (sacct)
if (n_failed > 0) {
  message(n_failed, " layer(s) failed.")
  quit(save = "no", status = 1)
}

################################################################################
