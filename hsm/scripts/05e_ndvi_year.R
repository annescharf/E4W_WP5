### E4Warning
### Habitat suitability of European birds by month
### 05e - MODIS NDVI: download and process one year via NASA appeears (HPC array-job worker)
### Authors: Murat Biricik, Anne K Scharf
###
### Summary:
###   Downloads MODIS MOD13A3.061 monthly NDVI for ONE calendar year from NASA
###   Earthdata via the appeears package, restricting the download to the
###   bounding box of the European study area (Europe.gpkg).  A single appeears
###   area-sample task is submitted for that rectangle, avoiding the quarter-globe
###   tiling used for full-globe downloads; this reduces download volume by ~10×.
###   The rectangle (not the polygon) is used so that new files cover exactly the
###   same cells as the older files cropped by 05d_crop_ndvi_local.R.
###
###   After the appeears queue completes, monthly files are cloud-masked
###   (pixel_reliability == 3, cloudy → NA; snow/ice is kept, as for the older
###   files, see scripts_download_ndvi/B.NDVI_filter_by_reliability.R),
###   cropped to the European study extent, and
###   saved as YYYYmm01.tif in the NDVI folder of env_vars (on the HPC
###   data/env/global_MOD13A3.061__1km_monthly_NDVI_filtered_eu/).
###   Only months missing from that folder are downloaded; existing files are kept.
###
###   Credentials (set once, on the HPC login node, in your own account):
###     1. Register at https://urs.earthdata.nasa.gov/ (free) and log in once at
###        https://appeears.earthdatacloud.nasa.gov/ to activate AppEEARS.
###     2. Store user name (not the e-mail) and password in ~/.Renviron. Use an
###        editor, not echo (the shell would change passwords containing $ or !):
###          nano ~/.Renviron          # add these two lines, then save:
###            APPEEARS_USER=YOUR_USERNAME
###            APPEEARS_PASSWORD='YOUR_PASSWORD'
###          chmod 600 ~/.Renviron
###        The single quotes make R read $, # etc. in the password literally.
###     3. Check that R inside the container sees both (should print two numbers > 0):
###          module load apptainer/1.2.2
###          apptainer exec geospatial_latest_updated.sif \
###            Rscript -e 'nchar(Sys.getenv(c("APPEEARS_USER", "APPEEARS_PASSWORD")))'
###
###     Why this way: appeears::rs_set_key() stores the password in a keyring.
###     On the HPC there is no desktop keychain, so it falls back to a
###     password-protected keyring file that a SLURM job cannot unlock
###     ("Aborted setting keyring password"). Instead this script uses the
###     keyring "env" backend and hands the password from ~/.Renviron to appeears
###     at run time. Do not use rs_set_key().
###     apptainer mounts $HOME by default, so R in the container reads ~/.Renviron.
###     Do NOT add --no-home to the apptainer call in 05e_ndvi.slrm.
###     R reads ./.Renviron instead of ~/.Renviron if one exists in the working
###     directory, so run from your home folder (e.g. /u/ascharf/) or put the
###     lines there too.
###
###   Output: data/env/global_MOD13A3.061__1km_monthly_NDVI_filtered_eu/YYYYmm01.tif
###   Temp:   data/ndvi_raw/ndvi_eu_{start}_{end}/ (removed on success)
###
### HPC: Yes — run as SLURM array job via scripts/05e_ndvi.slrm
###   Array index = year.  Only years with missing months need to run.
###   --time=24:00:00 (maximum on Raven); the script waits for appeears at most
###   appeears_timeout (22 h, below) so it can still report before the job is killed.
###   If appeears was slower, the job exits with status 1 and the task keeps
###   running on the appeears server; just resubmit the year later — the script
###   finds the task by its name and downloads it instead of submitting a new one.
###   The job also exits with status 1 if months are still missing at the end.
###   A finished task that was already downloaded is not reused; a rerun then
###   submits a new task. For the running year only months already in the NASA
###   catalogue (CMR) are requested.
###   With overwrite = TRUE (00_config_hpc.R) all months of the year are fetched again.
###
### Run locally (single year; source("hsm/scripts/00_config.R") and drop the e4w/ prefixes):
###   Rscript hsm/scripts/05e_ndvi_year.R 2025

source("e4w/scripts/00_config_hpc.R")

args_cl <- commandArgs(trailingOnly = TRUE)
if (length(args_cl) < 1) stop("Usage: Rscript hsm/scripts/05e_ndvi_year.R YEAR")
yr      <- as.integer(args_cl[1])
yr_now  <- as.integer(format(Sys.Date(), "%Y"))
if (is.na(yr) || yr < 2000 || yr > yr_now)
  stop("YEAR must be between 2000 and ", yr_now, "; got: ", args_cl[1])

message("=== 05e_ndvi_year.R  year=", yr, " ===")

for (p in c("appeears", "keyring", "jsonlite"))
  if (!requireNamespace(p, quietly = TRUE))
    stop("Install '", p, "' into the container: install.packages('", p, "')\n",
         "(credentials: see header of this script; do not use rs_set_key())")

library(terra)
library(appeears)
library(sf)

terraOptions(memfrac = 0.3, progress = 0)

#-------------------------------------------------------------------------------
# Credentials: from ~/.Renviron into the keyring "env" backend (works in batch
# jobs; the "file" backend needs an interactive password, see header)

appeears_user <- Sys.getenv("APPEEARS_USER")
appeears_pass <- Sys.getenv("APPEEARS_PASSWORD")
if (nchar(appeears_user) == 0 || nchar(appeears_pass) == 0)
  stop("Set APPEEARS_USER and APPEEARS_PASSWORD in ~/.Renviron ",
       "(see header of this script) and run apptainer without --no-home.")

options(keyring_backend = "env")
keyring::key_set_with_value(service = "appeears", username = appeears_user,
                            password = appeears_pass)
rm(appeears_pass)

appeears_timeout <- 22 * 3600   # stay below the 24 h SLURM wall time

#-------------------------------------------------------------------------------
# Paths

ndvi_src <- env_vars$dir[env_vars$name == "NDVI"]   # NDVI folder of 00_config_hpc.R
raw_dir  <- file.path("e4w", "data", "ndvi_raw")
dir.create(ndvi_src, recursive = TRUE, showWarnings = FALSE)

#-------------------------------------------------------------------------------
# Study extent

eu_poly   <- terra::vect(eu_file)
if (!terra::is.lonlat(eu_poly)) eu_poly <- terra::project(eu_poly, "EPSG:4326")
eu_extent <- terra::ext(eu_poly)

#-------------------------------------------------------------------------------
# Determine available months

mon_now    <- as.integer(format(Sys.Date(), "%m"))
last_month <- if (yr < yr_now) 12L else mon_now - 1L

# MOD13A3 appears ~2–3 weeks after the end of a month: never ask appeears for a
# month that is not yet in the NASA catalogue (CMR, public, no login), because
# such a task finishes "done" but without that month
if (yr == yr_now && last_month >= 1L) {
  cmr_last <- tryCatch({
    g <- jsonlite::fromJSON(txt = paste0(
      "https://cmr.earthdata.nasa.gov/search/granules.json?short_name=MOD13A3",
      "&version=061&sort_key=-start_date&page_size=1&temporal=",
      yr, "-01-01T00:00:00Z,", yr, "-12-31T23:59:59Z"), simplifyVector = FALSE)
    if (length(g$feed$entry) == 0) 0L else as.integer(substr(g$feed$entry[[1]]$time_start, 6, 7))
  }, error = function(e) NA_integer_)
  if (!is.na(cmr_last) && cmr_last < last_month) {
    message("  Latest MOD13A3 month in CMR: ", cmr_last, " — later months not yet released.")
    last_month <- cmr_last
  }
}

if (last_month < 1L) {
  message("  No months available for ", yr, " yet — skipping.")
  quit(save = "no", status = 0)
}

all_months  <- 1:last_month
all_files   <- file.path(ndvi_src, sprintf("%d%02d01.tif", yr, all_months))
missing_idx <- if (overwrite) seq_along(all_files) else which(!file.exists(all_files))

if (length(missing_idx) == 0) {
  message("  All required NDVI months for ", yr, " already present — skipping.")
  quit(save = "no", status = 0)
}
message("  Missing months: ", paste(all_months[missing_idx], collapse = ", "))

#-------------------------------------------------------------------------------
# Common grid: 1/120° on the study extent = older NDVI files after 05d_crop_ndvi_local.R
template <- rast(extent = eu_extent, resolution = 1/120, crs = "EPSG:4326")

#-------------------------------------------------------------------------------
# Bounding box of Europe as ROI
# Restricts the appeears download to the study area, reducing download volume
# by ~10× compared with the quarter-globe approach. A rectangle instead of the
# polygon (~70 000 vertices): small request, and no masking outside the polygon,
# so new files match the older ones cropped to eu_extent.

eu_sf  <- sf::st_read(eu_file, quiet = TRUE)
eu_sf  <- sf::st_transform(eu_sf, crs = 4326)
eu_roi <- sf::st_sf(
  id       = "Europe",
  geometry = sf::st_as_sfc(sf::st_bbox(eu_sf))
)

#-------------------------------------------------------------------------------
# One appeears task for Europe, from the first missing month to the last
# available month (months already on disk before that are not downloaded again)

first_miss <- all_months[min(missing_idx)]
start_d    <- if (yr == 2000 && first_miss == 1L) "2000-02-01" else sprintf("%d-%02d-01", yr, first_miss)
end_d      <- sprintf("%d-%02d-01", yr, last_month)

# the name holds the date range, so a task from an earlier run is only reused
# when it covers exactly the same months
task_name <- sprintf("ndvi_eu_%s_%s", gsub("-", "", start_d), gsub("-", "", end_d))
task_dir  <- file.path(raw_dir, task_name)
dir.create(task_dir, recursive = TRUE, showWarnings = FALSE)

task_df <- data.frame(
  task    = task_name,
  subtask = "europe",
  start   = start_d,
  end     = end_d,
  product = "MOD13A3.061",
  layer   = c("_1_km_monthly_NDVI", "_1_km_monthly_pixel_reliability"),
  stringsAsFactors = FALSE
)

# months of this task whose NDVI file is already in task_dir
months_in_dir <- function() {
  f <- list.files(task_dir, pattern = "_NDVI_doy[0-9]+")
  d <- as.Date(sub("^([0-9]{4})", "\\1-", gsub(".*doy([0-9]+)_.*", "\\1", f)), format = "%Y-%j")
  as.integer(format(d, "%m"))
}
need_dl <- !all(all_months[missing_idx] %in% months_in_dir())

# A job killed at the wall time leaves its appeears task running on the server.
# On resubmission that task (same name) is picked up instead of submitting a new
# one. A task that is already "done" and was downloaded before (marker file in
# task_dir) is not reused: then a new task is submitted.
if (need_dl) {

  marker <- function(id) file.path(task_dir, paste0(".transferred_", id))

  tasks <- tryCatch(rs_list_task(user = appeears_user), error = function(e) NULL)
  prev  <- if (is.data.frame(tasks) && nrow(tasks) > 0)
    tasks[tasks$task_name == task_name & !tasks$status %in% c("error", "expired"), ]
  else NULL
  if (!is.null(prev) && nrow(prev) > 0) {
    if ("created" %in% names(prev)) prev <- prev[order(prev$created, decreasing = TRUE), ]
    prev <- prev[1, ]
    if (prev$status == "done" && file.exists(marker(prev$task_id))) prev <- NULL
  }

  if (!is.null(prev) && nrow(prev) > 0) {
    task_id <- prev$task_id
    message("  Reusing appeears task '", task_name, "' (", task_id, ", ", prev$status, ")")
  } else {
    message("  Submitting appeears task '", task_name, "' (Europe bounding box, ",
            start_d, " to ", end_d, ") ...")
    req     <- tryCatch(
      rs_request(request  = rs_build_task(df = task_df, roi = eu_roi),
                 user     = appeears_user,
                 transfer = FALSE,
                 path     = raw_dir,
                 verbose  = TRUE),
      error = function(e) stop(conditionMessage(e), " — check APPEEARS_USER / ",
                               "APPEEARS_PASSWORD in ~/.Renviron (see header)", call. = FALSE))
    task_id <- req$get_task_id()
  }

  # wait for appeears (queue can take many hours), then download
  t_end  <- Sys.time() + appeears_timeout
  status <- ""
  repeat {
    status <- tryCatch(rs_list_task(task_id = task_id, user = appeears_user)$status,
                       error = function(e) "unknown")
    if (identical(status, "done") || status %in% c("error", "expired") ||
        Sys.time() > t_end) break
    Sys.sleep(time = 300)
  }

  if (!identical(status, "done")) {
    message("  appeears task ", task_id, " not finished (status: ", status, ").\n",
            "  Resubmit this job later; the task will be picked up again.")
    quit(save = "no", status = 1)
  }

  # rs_transfer() only warns when single files fail: collect the warnings
  dl_warn <- character(0)
  withCallingHandlers(
    rs_transfer(task_id = task_id, user = appeears_user, path = task_dir),
    warning = function(w) {
      dl_warn <<- c(dl_warn, conditionMessage(w))
      invokeRestart("muffleWarning")
    })
  if (length(dl_warn) == 0) {
    file.create(marker(task_id))
  } else {
    message("  Some files failed to download: ", paste(dl_warn, collapse = "; "),
            "\n  Resubmit this job; the task will be downloaded again.")
  }
}
#-------------------------------------------------------------------------------
# Cloud-mask, crop to EU extent, save

ndvi_files <- list.files(task_dir, pattern = "_NDVI_", full.names = FALSE)

if (length(ndvi_files) == 0) {
  message("  WARNING: No NDVI files found in ", task_dir, " — check download log above.")
  quit(save = "no", status = 1)
}

n_saved <- 0L
for (mth_file in ndvi_files) {

  # extract date from MODIS doy filename (format: ...doyYYYYDDD...)
  ydoy  <- gsub(".*doy([0-9]+)_.*", "\\1", mth_file)
  dte   <- as.Date(sub("^([0-9]{4})", "\\1-", ydoy), format = "%Y-%j")
  out_f <- file.path(ndvi_src, format(dte, "%Y%m01.tif"))

  if (file.exists(out_f) && !overwrite) next

  # the reliability layer is required: without it clouds would stay in the data
  rel_path <- file.path(task_dir, sub("_NDVI_", "_pixel_reliability_", mth_file))
  if (!file.exists(rel_path)) {
    message("  ", basename(out_f), ": pixel_reliability file missing — month not saved")
    next
  }

  ndvi_r <- rast(file.path(task_dir, mth_file))
  rel_r  <- rast(rel_path)

  # cloud mask: pixel_reliability == 3 (cloudy) → NA; snow/ice (2) kept
  ndvi_r <- mask(x = ndvi_r, mask = rel_r, maskvalues = 3)

  ndvi_r <- crop(x = ndvi_r, y = eu_extent, snap = "out")
  if (!compareGeom(ndvi_r, template, stopOnError = FALSE)) {
    message("  ", basename(out_f), ": grid differs from the older NDVI files — resampled")
    ndvi_r <- resample(x = ndvi_r, y = template, method = "near")
  }
  # write to a temporary name first: a job killed mid-write leaves no broken file
  tmp_f <- sub("\\.tif$", ".part.tif", out_f)
  writeRaster(x         = ndvi_r,
              filename  = tmp_f,
              overwrite = TRUE,
              datatype  = "FLT4S",
              gdal      = c("COMPRESS=DEFLATE"))
  file.rename(from = tmp_f, to = out_f)
  message("  saved: ", basename(out_f))
  n_saved <- n_saved + 1L
}

# Remove task download directory if all target months are now present
expected <- file.path(ndvi_src, sprintf("%d%02d01.tif", yr, all_months[missing_idx]))
if (all(file.exists(expected))) {
  unlink(task_dir, recursive = TRUE)
  message("Task directory for ", yr, " removed.")
  message("Year ", yr, " complete: ", n_saved, " month(s) saved.")
} else {
  message("WARNING: months still missing: ",
          paste(basename(expected[!file.exists(expected)]), collapse = ", "),
          "\n  task files kept in: ", task_dir)
  quit(save = "no", status = 1)
}

################################################################################
