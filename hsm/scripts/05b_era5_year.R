### E4Warning
### Habitat suitability of European birds by month
### 05b - ERA5-Land monthly climate: download one year (HPC array-job worker)
### Authors: Anne K Scharf
###
### Summary:
###   Downloads ERA5-Land monthly means (2 m temperature, total precipitation)
###   for ONE calendar year from the Copernicus CDS.
###   Issues 2 CDS API requests — one per variable, requesting all missing months
###   at once — instead of 12 per-month requests.  This reduces CDS queue submissions
###   and is the recommended approach for batch runs.
###
###   Each wf_request() returns a multi-layer NetCDF; months are extracted from the
###   time() dimension and saved as individual GeoTIFFs.
###   Conversions applied: temperature K → °C; precipitation m/day → mm/day.
###
###   Coastal gap filling: ERA5-Land is masked over the oceans ("the fields are
###   masked for all oceans", ECMWF ERA5-Land documentation), so 0.1° cells that
###   are mostly sea are NA. Without filling, ~3–5 % of the GBIF records of most
###   species and 10–13 % of coastal/wetland species (Egretta garzetta,
###   Chroicocephalus ridibundus, Phalacrocorax carbo) fall into such cells and
###   would be dropped (estimated 2026-10-25 with a 1 km NDVI land mask). Each
###   layer is therefore filled outward by 2 cells (~20 km) from the neighbouring
###   land cells (3x3 focal mean, only NA cells are changed); open sea stays NA.
###   Output stays on the native 0.1° grid; resampling to the 1 km grid happens
###   when the prediction layers are built.
###
###   Daily-max temperature (Tmax) is NOT downloaded: it does not exist in
###   reanalysis-era5-land-monthly-means. Options for later: monthly mean of
###   derived-era5-land-daily-statistics (daily_maximum) or E-OBS "tx".
###
###   The job exits with status 1 if any expected file is missing, so failed
###   years show up as FAILED in SLURM (sacct) and can simply be resubmitted;
###   existing files are skipped unless overwrite = TRUE in 00_config_hpc.R.
###
###   Credentials (set once, on the HPC login node, in your own account):
###     1. Register / log in at https://cds.climate.copernicus.eu/
###     2. Copy your "Personal Access Token" from
###        https://cds.climate.copernicus.eu/profile
###     3. Accept the dataset licence once: open
###        https://cds.climate.copernicus.eu/datasets/reanalysis-era5-land-monthly-means
###        -> tab "Download" -> scroll to "Terms of use" -> "Accept".
###        Without this every request is refused.
###     4. Store the token in ~/.Renviron (plain shell, outside the container):
###          echo 'ecmwfr_PAT=PASTE_YOUR_TOKEN_HERE' >> ~/.Renviron
###          chmod 600 ~/.Renviron
###     5. Check that R inside the container sees it (should print a number > 0):
###          module load apptainer/1.2.2
###          apptainer exec geospatial_latest_updated.sif \
###            Rscript -e 'nchar(Sys.getenv("ecmwfr_PAT"))'
###
###     Why this way: ecmwfr (>= 2.0) reads the token from the environment
###     variable ecmwfr_PAT before trying the system keyring. The keyring
###     (ecmwfr::wf_set_key()) does NOT work in batch jobs on the HPC: without a
###     desktop keychain it falls back to a password-protected file that a SLURM
###     job cannot unlock. So do not use wf_set_key(); no user name/email is needed.
###     apptainer mounts $HOME by default, so R in the container reads ~/.Renviron.
###     Do NOT add --no-home to the apptainer call (then ~/.Renviron is invisible).
###     R reads ./.Renviron instead of ~/.Renviron if one exists in the working
###     directory, so run from your home folder (e.g. /u/ascharf/) or put the line
###     there too.
###
###   Output: data/env/era5/temp_{yr}_{mm}.tif
###           data/env/era5/prec_{yr}_{mm}.tif
###
### HPC: Yes — run as SLURM array job via scripts/05b_era5.slrm
###   Array index = year (2016–2026).  --time=24:00:00 (CDS queue can add many
###   hours of wait; each request waits up to cds_time_out seconds, see below).
###
### Run locally (single year):
###   Rscript hsm/scripts/05b_era5_year.R 2022

source("e4w/scripts/00_config_hpc.R")

args_cl <- commandArgs(trailingOnly = TRUE)
if (length(args_cl) < 1) stop("Usage: Rscript hsm/scripts/05b_era5_year.R YEAR")
yr     <- as.integer(args_cl[1])
yr_now <- as.integer(format(Sys.Date(), "%Y"))
if (is.na(yr) || yr < 1950 || yr > yr_now)
  stop("YEAR must be between 1950 and ", yr_now, "; got: ", args_cl[1])

message("=== 05b_era5_year.R  year=", yr, " ===")

if (!requireNamespace("ecmwfr", quietly = TRUE))
  stop("Install ecmwfr (>= 2.0) into the container: install.packages('ecmwfr')")
if (utils::packageVersion("ecmwfr") < "2.0.0")
  stop("ecmwfr >= 2.0 is needed for the current CDS API; found ",
       utils::packageVersion("ecmwfr"))
library(ecmwfr)
library(terra)

options(timeout = 7200)
# max. seconds to wait for ONE CDS request (queue + processing); 2 requests
# must fit in the 24 h SLURM limit of 05b_era5.slrm
cds_time_out <- 10 * 3600
terraOptions(memfrac = 0.3, progress = 0)

if (nchar(Sys.getenv("ecmwfr_PAT")) == 0)
  stop("CDS token not found. Add this line to ~/.Renviron on the HPC:\n",
       "  ecmwfr_PAT=YOUR_CDS_TOKEN\n",
       "(token from https://cds.climate.copernicus.eu/profile; ",
       "see the header of this script for all steps)")

#-------------------------------------------------------------------------------
# Paths and extents

dir_env  <- "e4w/data/env"
era5_dir <- file.path(dir_env, "era5")
dir.create(era5_dir, recursive = TRUE, showWarnings = FALSE)

eu_poly   <- terra::vect(eu_file)
if (!terra::is.lonlat(eu_poly)) eu_poly <- terra::project(eu_poly, "EPSG:4326")
eu_extent <- terra::ext(eu_poly)
dl_extent <- eu_extent + 1

#-------------------------------------------------------------------------------
# Determine which months are available
# Running year: only months already completed (at least 1 month lag for processing)
# Complete years: all 12 months

mon_now <- as.integer(format(Sys.Date(), "%m"))
if (yr < yr_now) {
  avail_months <- 1:12
} else {
  # ERA5-Land monthly means appear ~5 days after the end of a month (ECMWF
  # ERA5-Land documentation); in the first week also leave out last month,
  # otherwise the request for the whole year fails
  lag <- if (as.integer(format(Sys.Date(), "%d")) <= 7) 2L else 1L
  avail_months <- seq_len(max(0L, mon_now - lag))
  if (length(avail_months) == 0) {
    message("  No completed months yet for ", yr, " — nothing to download.")
    quit(save = "no", status = 0)
  }
}

# Which months still need both output files?
need_months <- avail_months[vapply(avail_months, function(m) {
  mm <- sprintf("%02d", m)
  any(!file.exists(c(
    file.path(era5_dir, sprintf("temp_%d_%s.tif", yr, mm)),
    file.path(era5_dir, sprintf("prec_%d_%s.tif", yr, mm))
  ))) || overwrite
}, logical(1))]

if (length(need_months) == 0) {
  message("  All ERA5 files for ", yr, " already exist — skipping.")
  quit(save = "no", status = 0)
}
message("  Downloading months: ", paste(need_months, collapse = ", "))

#-------------------------------------------------------------------------------
# Helper: split a multi-layer NetCDF (one layer per time step) into monthly TIFFs

save_monthly <- function(nc_path, prefix, scale = 1, offset = 0) {
  nc  <- rast(nc_path)
  tms <- time(nc)
  if (is.null(tms) || all(is.na(tms))) {
    # fall back: layers come in the order of the requested months
    if (nlyr(nc) != length(need_months))
      stop("NetCDF has no time information and ", nlyr(nc), " layer(s) for ",
           length(need_months), " requested month(s); cannot assign months.")
    tms <- as.Date(sprintf("%d-%02d-01", yr, need_months))
  }
  months_in_nc <- as.integer(format(as.Date(tms), "%m"))
  if (anyDuplicated(months_in_nc) || !all(months_in_nc %in% need_months))
    stop("months in NetCDF (", paste(months_in_nc, collapse = ","),
         ") do not match the requested months (", paste(need_months, collapse = ","), ")")
  n_saved <- 0L
  for (i in seq_len(nlyr(nc))) {
    m  <- months_in_nc[i]
    mm <- sprintf("%02d", m)
    out_f <- file.path(era5_dir, sprintf("%s_%d_%s.tif", prefix, yr, mm))
    if (file.exists(out_f) && !overwrite) next
    lyr <- nc[[i]] * scale + offset
    # fill coastal cells masked as sea (see header): 2 x 3x3 focal mean on NA
    # cells only, done on the download extent so border cells have neighbours
    for (k in 1:2)
      lyr <- focal(x = lyr, w = 3, fun = "mean", na.policy = "only", na.rm = TRUE)
    lyr <- crop(x = lyr, y = eu_extent, snap = "out")
    # temporary name first: a job killed mid-write leaves no broken file
    tmp_tif <- sub("\\.tif$", ".part.tif", out_f)
    writeRaster(x = lyr, filename = tmp_tif, overwrite = TRUE,
                gdal = c("COMPRESS=DEFLATE"))
    file.rename(from = tmp_tif, to = out_f)
    n_saved <- n_saved + 1L
  }
  n_saved
}

#-------------------------------------------------------------------------------
# CDS request template (shared across variables)

cds_base <- list(
  dataset_short_name = "reanalysis-era5-land-monthly-means",
  product_type       = "monthly_averaged_reanalysis",
  year               = as.character(yr),
  month              = sprintf("%02d", need_months),
  time               = "00:00",
  area               = c(ymax(dl_extent), xmin(dl_extent),
                         ymin(dl_extent), xmax(dl_extent)),  # N, W, S, E
  data_format        = "netcdf",
  download_format    = "unarchived"
)

# Helper: submit one CDS request, wait for it, save monthly TIFFs
get_era5 <- function(variable, prefix, scale, offset) {
  tmp_f <- tempfile(fileext = ".nc")
  on.exit(unlink(tmp_f))
  req <- c(cds_base, list(variable = variable, target = basename(tmp_f)))
  res <- wf_request(request = req, transfer = TRUE, path = dirname(tmp_f),
                    time_out = cds_time_out, verbose = FALSE)
  # on success wf_request() returns the file path; on time-out the request object
  if (!is.character(res) || !file.exists(res))
    stop("CDS request not finished within ", cds_time_out / 3600, " h ",
         "(queue too long?) or no file returned. Resubmit this year later.")
  save_monthly(res, prefix = prefix, scale = scale, offset = offset)
}

#-------------------------------------------------------------------------------
# Variable 1: 2 m mean temperature (K → °C)

message("  Requesting 2 m mean temperature ...")
tryCatch({
  n <- get_era5(variable = "2m_temperature", prefix = "temp",
                scale = 1, offset = -273.15)
  message("  temp: ", n, " month(s) saved.")
}, error = function(e) message("  temp FAILED: ", conditionMessage(e)))

#-------------------------------------------------------------------------------
# Variable 2: total precipitation (m/day → mm/day)

message("  Requesting total precipitation ...")
tryCatch({
  n <- get_era5(variable = "total_precipitation", prefix = "prec",
                scale = 1000, offset = 0)
  message("  prec: ", n, " month(s) saved.")
}, error = function(e) message("  prec FAILED: ", conditionMessage(e)))

#-------------------------------------------------------------------------------

all_out <- unlist(lapply(need_months, function(m) {
  mm <- sprintf("%02d", m)
  file.path(era5_dir, sprintf(c("temp_%d_%s.tif", "prec_%d_%s.tif"),
                              yr, mm))
}))
n_ok   <- sum(file.exists(all_out))
n_miss <- length(all_out) - n_ok
message("\nYear ", yr, " done: ", n_ok, " file(s) written, ", n_miss, " missing.")
if (n_miss > 0) {
  message("  Missing files (check CDS errors above):\n  ",
          paste(basename(all_out[!file.exists(all_out)]), collapse = "\n  "))
  quit(save = "no", status = 1)
}

################################################################################
