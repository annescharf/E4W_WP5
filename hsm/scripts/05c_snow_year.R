### E4Warning
### Habitat suitability of European birds by month
### 05c - MODIS MOD10CM monthly snow cover: download one year (HPC array-job worker)
### Authors: Murat Biricik, Anne K Scharf
###
### Summary:
###   Downloads MODIS MOD10CM v61 monthly snow cover HDF files for ONE calendar year
###   from NASA Earthdata (NSIDC DAAC, Earthdata Cloud), crops them to the European
###   study extent and saves them as data/env/snow/snow_{yr}_{mm}.tif.
###
###   The file URLs are looked up in the NASA CMR granule search (public, no login).
###   The old NSIDC data pool (n5eil01u.ecs.nsidc.org) no longer serves the files.
###
###   Each HDF file contains a global 0.05° (~5.5 km) grid; the Snow_Cover_Monthly_CMG
###   field is read. Values 0–100 are % snow cover; the codes 211 (night), 250 (cloud),
###   253 (no decision), 254 (water) and 255 (fill) are set to NA
###   (MOD10CM v61 user guide, Table 1).
###
###   Coastal gap filling: cells under the MOD10CM water mask (254) are NA, so
###   ~2–5 % of the GBIF records of most species and 7–9 % of coastal/wetland
###   species (Egretta garzetta, Chroicocephalus ridibundus, Phalacrocorax carbo)
###   would have no snow value and be dropped (estimated 2026-10-25 with a 1 km
###   NDVI land mask). Water-mask cells are therefore filled outward by 2 cells
###   (~10 km) from the neighbouring land cells (3x3 focal mean); open water,
###   night and cloud cells stay NA. Output stays on the native 0.05° grid.
###
###   Polar night (211) is deliberately left NA (decision 2026-10-25): roughly
###   December north of ~63°N, January ~68°N, November ~71°N. Records there in
###   those months (~2 % of all records, up to ~13 % of the Nov–Jan records of
###   northern species such as Lagopus lagopus) have no snow value, and winter
###   maps have no prediction in those areas.
###
###   For the running year, months not yet in CMR are reported as unavailable and
###   skipped. Two months do not exist at all (CMR, checked 2026-10-24):
###   2016-02 and 2022-10 (Terra MODIS outages). Step 06 then annotates with the
###   same month of the nearest year (2017-02, 2021-10 or 2023-10; ties -> earlier);
###   in step 08 the long-term monthly average simply has one year less for
###   February and October. The job exits with status 1 if a download or conversion failed, so
###   failed years show up as FAILED in SLURM (sacct) and can simply be resubmitted;
###   existing files are skipped unless overwrite = TRUE in 00_config_hpc.R.
###
###   Credentials (set once, on the HPC login node, in your own account):
###     1. Register at https://urs.earthdata.nasa.gov/ (free).
###     2. Store login and password in ~/.netrc. Use an editor, not echo (the
###        shell would change passwords containing $ or !):
###          nano ~/.netrc             # add this line, then save:
###            machine urs.earthdata.nasa.gov login YOUR_USERNAME password YOUR_PASSWORD
###          chmod 600 ~/.netrc
###        (a password containing spaces must be put in double quotes in .netrc)
###     3. Check that R inside the container sees it (should print TRUE):
###          module load apptainer/1.2.2
###          apptainer exec geospatial_latest_updated.sif \
###            Rscript -e 'any(grepl("urs.earthdata.nasa.gov", readLines("~/.netrc")))'
###
###     The download uses the R package curl with netrc = 1, so the login is read
###     from ~/.netrc when NASA redirects to urs.earthdata.nasa.gov (R's own
###     download.file(method = "curl") does NOT read ~/.netrc).
###     apptainer mounts $HOME by default, so ~/.netrc is visible in the container.
###     Do NOT add --no-home to the apptainer call in 05c_snow.slrm.
###
###   Output: data/env/snow/snow_{yr}_{mm}.tif   (INT1U, 0–100 %, NA = 255)
###
### HPC: Yes — run as SLURM array job via scripts/05c_snow.slrm
###   Array index = year (2016–2026).
###
### Run locally (single year; source("hsm/scripts/00_config.R") and drop the e4w/ prefixes):
###   Rscript hsm/scripts/05c_snow_year.R 2022

source("e4w/scripts/00_config_hpc.R")

args_cl <- commandArgs(trailingOnly = TRUE)
if (length(args_cl) < 1) stop("Usage: Rscript hsm/scripts/05c_snow_year.R YEAR")
yr     <- as.integer(args_cl[1])
yr_now <- as.integer(format(Sys.Date(), "%Y"))
if (is.na(yr) || yr < 2000 || yr > yr_now)
  stop("YEAR must be between 2000 and ", yr_now, "; got: ", args_cl[1])

message("=== 05c_snow_year.R  year=", yr, " ===")

library(terra)
terraOptions(memfrac = 0.3, progress = 0)

#-------------------------------------------------------------------------------
# Checks before downloading anything

netrc <- path.expand("~/.netrc")
if (!file.exists(netrc) ||
    !any(grepl("urs.earthdata.nasa.gov", readLines(netrc, warn = FALSE), fixed = TRUE)))
  stop("No Earthdata login found in ", netrc, ".\n",
       "Add: machine urs.earthdata.nasa.gov login YOUR_USERNAME password YOUR_PASSWORD\n",
       "and run apptainer without --no-home (see header of this script).")

for (p in c("curl", "jsonlite"))
  if (!requireNamespace(p, quietly = TRUE))
    stop("Install '", p, "' into the container: install.packages('", p, "')")

if (!"HDF4" %in% terra::gdal(drivers = TRUE)$name)
  stop("The GDAL in this container has no HDF4 driver; MOD10CM files cannot be read.")

#-------------------------------------------------------------------------------
# Paths and extents

dir_env  <- "e4w/data/env"
snow_dir <- file.path(dir_env, "snow")
dir.create(snow_dir, recursive = TRUE, showWarnings = FALSE)

eu_poly   <- terra::vect(eu_file)
if (!terra::is.lonlat(eu_poly)) eu_poly <- terra::project(eu_poly, "EPSG:4326")
eu_extent <- terra::ext(eu_poly)

# For the running year only completed months (~1 month release lag; months not
# yet released are simply not found in CMR below)
mon_now    <- as.integer(format(Sys.Date(), "%m"))
all_months <- if (yr < yr_now) 1:12 else seq_len(mon_now - 1L)

if (length(all_months) == 0) {
  message("  No completed months yet for ", yr, " — nothing to download.")
  quit(save = "no", status = 0)
}

#-------------------------------------------------------------------------------
# Look up the file URLs of this year in NASA CMR (public, no login needed)
#
# NOTE on spatial extent: MOD10CM is distributed as single global HDF files
# (~7-10 MB each). We download the global file and crop immediately after
# reading; at this size spatial subsetting services are not worth the complexity.

cmr_query <- list(short_name = "MOD10CM",
                  version    = "61",
                  temporal   = sprintf("%d-01-01T00:00:00Z,%d-12-31T23:59:59Z", yr, yr),
                  page_size  = "100")
cmr_url <- paste0("https://cmr.earthdata.nasa.gov/search/granules.json?",
                  paste(names(cmr_query),
                        vapply(cmr_query, URLencode, character(1), reserved = TRUE),
                        sep = "=", collapse = "&"))
granules <- jsonlite::fromJSON(txt = cmr_url, simplifyVector = FALSE)$feed$entry

hdf_urls <- character(0)   # named by month "01".."12"
for (g in granules) {
  links <- vapply(g$links, function(l) l$href, character(1))
  href  <- grep("^https://.*\\.hdf$", links, value = TRUE)
  if (length(href) == 0) next
  hdf_urls[format(as.Date(substr(g$time_start, 1, 10)), "%m")] <- href[1]
}
message("  CMR: ", length(hdf_urls), " monthly file(s) found for ", yr)

#-------------------------------------------------------------------------------
# Download and convert each month

# libcurl reads ~/.netrc when NASA redirects to urs.earthdata.nasa.gov;
# the cookie engine keeps the Earthdata session across the redirects.
# A fresh handle per attempt: reusing one after a failed request gave SSL
# handshake errors in testing. 401 (wrong login) is not retried.
download_earthdata <- function(url, destfile, tries = 3) {
  for (i in seq_len(tries)) {
    h <- curl::new_handle(netrc          = 1L,
                          netrc_file     = netrc,
                          followlocation = TRUE,
                          cookiefile     = "")
    res <- tryCatch(curl::curl_download(url = url, destfile = destfile,
                                        quiet = TRUE, handle = h),
                    error = function(e) e)
    if (!inherits(res, "error")) return(invisible(destfile))
    if (i == tries || grepl("401", conditionMessage(res))) stop(res)
    Sys.sleep(time = 10 * i)
  }
}

n_saved   <- 0L
n_skipped <- 0L
n_unavail <- 0L
n_failed  <- 0L

for (mon in all_months) {

  mm       <- sprintf("%02d", mon)
  out_snow <- file.path(snow_dir, sprintf("snow_%d_%s.tif", yr, mm))

  if (file.exists(out_snow) && !overwrite) {
    n_skipped <- n_skipped + 1L
    next
  }

  if (is.na(hdf_urls[mm])) {
    message("  ", yr, "-", mm, ": not in CMR (not yet released or missing month)")
    n_unavail <- n_unavail + 1L
    next
  }

  tmp_hdf <- tempfile(fileext = ".hdf")
  result  <- tryCatch({
    download_earthdata(url = hdf_urls[[mm]], destfile = tmp_hdf)

    sds_info <- terra::describe(x = tmp_hdf, sds = TRUE)
    sds_snow <- grep("Snow_Cover_Monthly_CMG$", sds_info$name, value = TRUE)
    if (length(sds_snow) == 0) stop("no Snow_Cover_Monthly_CMG field in ", basename(hdf_urls[[mm]]))
    snow_r <- rast(x = sds_snow[1])
    # global 0.05° CMG grid in lon/lat; set explicitly in case GDAL reads the
    # HDF-EOS grid corners differently
    if (nrow(snow_r) == 3600 && ncol(snow_r) == 7200) {
      ext(snow_r) <- c(-180, 180, -90, 90)
      crs(snow_r) <- "EPSG:4326"
    }
    # 1° larger than the study extent, so border cells have neighbours for the fill
    snow_r <- crop(x = snow_r, y = eu_extent + 1, snap = "out")
    is_wat <- snow_r == 254                                         # water mask
    snow_r <- classify(x = snow_r, rcl = cbind(100.5, Inf, NA))   # codes 211–255 → NA
    # fill coastal cells masked as water (see header): 2 x 3x3 focal mean from
    # the neighbouring land cells; night/cloud cells and open water stay NA
    filled <- snow_r
    for (k in 1:2)
      filled <- focal(x = filled, w = 3, fun = "mean", na.policy = "only", na.rm = TRUE)
    snow_r <- ifel(test = is_wat, yes = round(filled), no = snow_r)
    snow_r <- crop(x = snow_r, y = eu_extent, snap = "out")
    # temporary name first: a job killed mid-write leaves no broken file
    tmp_tif <- sub("\\.tif$", ".part.tif", out_snow)
    writeRaster(x = snow_r, filename = tmp_tif, overwrite = TRUE,
                datatype = "INT1U", gdal = c("COMPRESS=DEFLATE"))
    file.rename(from = tmp_tif, to = out_snow)
    "ok"
  }, error = function(e) paste("FAILED:", conditionMessage(e)))

  unlink(tmp_hdf)

  if (result == "ok") {
    message("  saved: ", basename(out_snow))
    n_saved <- n_saved + 1L
  } else {
    message("  ", yr, "-", mm, ": ", result)
    n_failed <- n_failed + 1L
    if (grepl("401", result)) {
      message("    -> Earthdata login refused: check user/password in ~/.netrc; ",
              "remaining months not tried.")
      break
    }
  }
}

#-------------------------------------------------------------------------------

message("\nYear ", yr, " done: ",
        n_saved,   " saved, ",
        n_skipped, " already existed, ",
        n_unavail, " not available, ",
        n_failed,  " failed.")

if (n_failed > 0) quit(save = "no", status = 1)

################################################################################
