### E4Warning
### Habitat suitability of European birds by month
### 05h - Environmental data: download of the static / yearly source files
### Authors: Murat Biricik, Anne K Scharf
###
### Summary:
###   Downloads the raw source files of the variables that do not have a
###   dedicated download script, and checks the ones that must be downloaded by
###   hand.  Nothing is computed here: 05i_process_env.R turns these files (and
###   the outputs of 05a, 05d/05e and 05f) into the layers on the common 1 km grid.
###
###     05a_lulc_year.R   / 05a_lulc.slrm   — Esri IO LULC land-cover shares (B)
###     05b_era5_year.R   / 05b_era5.slrm   — ERA5-Land monthly climate         (C1)
###     05c_snow_year.R   / 05c_snow.slrm   — MODIS MOD10CM monthly snow        (C2)
###     05d_crop_ndvi_local.R              — crop the older global NDVI files  (D0)
###     05e_ndvi_year.R   / 05e_ndvi.slrm   — MODIS MOD13A3 NDVI via appeears   (D1)
###     05f_download_euhydro.R              — EU-Hydro GeoPackage via CLMS API  (E)
###
###   This script:
###     A.  Elevation (WorldClim 2.1, 30 s, ~1 km) — downloads wc2.1_30s_elev.zip
###         (open access, ~330 MB) and keeps the global GeoTIFF in
###         data/env/elevation/raw/
###     F.  Artificial light at night, VIIRS VNL v2 — MANUAL DOWNLOAD (free EOG
###         account): lists the years of years_window (from 2012) with an
###         average_masked file in data/env/alan/raw/ and the archive link of the
###         others; fails only if there is none (05i averages the available
###         years into one static layer)
###
###   Every download is written under a temporary name and renamed when complete,
###   so a killed run leaves no broken file.  Existing files are skipped unless
###   overwrite = TRUE.  A section that fails (or finds no ALAN year at all) is
###   reported in the log and makes the script exit with status 1.
###
### HPC: No — runs locally (one small download; the ALAN files are downloaded by
###   hand into the local data/env/alan/raw/).  Afterwards copy to the HPC, where
###   05i runs:
###     data/env/elevation/raw/  →  e4w/data/env/elevation/raw/
###     data/env/alan/raw/       →  e4w/data/env/alan/raw/
###
### Run: Rscript hsm/scripts/05h_download_env.R   (from the project folder)
### Next: copy the raw folders to the HPC, then sbatch e4w/scripts/05i_process_env.slrm

source("hsm/scripts/00_config.R")

message("=== 05h_download_env.R ===")
message("  Sections: A (elevation download), F (ALAN manual download check).")
message("  For B/C1/C2/D0/D1 see 05a-05e, the EU-Hydro download (E) is 05f;")
message("  all layers are computed by 05i_process_env.R.")
message("  HPC: No (runs locally; copy the raw folders to the HPC for 05i)")

#-------------------------------------------------------------------------------

# output folder of a variable, from env_vars
var_dir <- function(name) env_vars$dir[env_vars$name == name]
dir_env <- dirname(var_dir("Elev"))   # data/env

options(timeout = 7200)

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
# A. Elevation (WorldClim 2.1, 30 s, ~1 km); the WorldClim grid is the 1/120° grid
#    Reference: Fick, S.E. & Hijmans, R.J. (2017). WorldClim 2: new 1-km spatial
#      resolution climate surfaces for global land areas. International Journal
#      of Climatology, 37(12), 4302–4315. doi:10.1002/joc.5086
#===============================================================================

elev_url    <- "https://geodata.ucdavis.edu/climate/worldclim/2_1/base/wc2.1_30s_elev.zip"
elev_member <- "wc2.1_30s_elev.tif"

step("Elevation (WorldClim 2.1, 30 s)", {
  raw_dir  <- file.path(var_dir("Elev"), "raw")
  dest     <- file.path(raw_dir, elev_member)
  if (file.exists(dest) && !overwrite) {
    message("  ", elev_member, " already exists, skipping.")
  } else {
    dir.create(raw_dir, recursive = TRUE, showWarnings = FALSE)
    zip_file <- file.path(raw_dir, basename(elev_url))
    zip_tmp  <- paste0(zip_file, ".part")
    message("  downloading ", basename(elev_url), " ...")
    utils::download.file(url = elev_url, destfile = zip_tmp, mode = "wb", quiet = TRUE)
    file.rename(from = zip_tmp, to = zip_file)

    tif_tmp <- file.path(raw_dir, "unzip.part")
    utils::unzip(zipfile = zip_file, files = elev_member, exdir = tif_tmp)
    file.rename(from = file.path(tif_tmp, elev_member), to = dest)
    unlink(x = c(tif_tmp, zip_file), recursive = TRUE)

    # the file must open and be on the 1/120° grid
    r <- terra::rast(x = dest)
    if (!isTRUE(all.equal(terra::res(r), c(1/120, 1/120))))
      stop(elev_member, " has resolution ", paste(terra::res(r), collapse = " x "),
           ", expected 1/120°")
    message("  saved: ", dest)
  }
})

#===============================================================================
# F. Artificial light at night (ALAN) — VIIRS EOG VNL v2.2 annual composite
#    Earth Observation Group (EOG) VIIRS Night Lights v2.2 (VNL v22)
#    Average radiance (nW/cm²/sr), cloud-masked, fires and gas-flares removed.
#    Coverage: 2012–present (new year added ~6 months after year end).
#    ** FREE ACCOUNT REQUIRED at https://eogdata.mines.edu/ (register once) **
#    The server redirects unauthenticated requests to a login page since ~2024,
#    so the files are downloaded by hand: the "average_masked" .dat.tif.gz file
#    of each year goes to data/env/alan/raw/ (other products of the same year —
#    average, median, cf_cvg, lit_mask — are not used).
#    Browse archive: https://eogdata.mines.edu/nighttime_light/annual/v22/
#    Reference: Elvidge, C.D., Baugh, K., Zhizhin, M., Hsu, F.C. & Ghosh, T.
#      (2017). VIIRS night-time lights. International Journal of Remote Sensing,
#      38(21), 5860–5879. doi:10.1080/01431161.2017.1342050
#
#    Filename pattern (v22, 2012–2021 batch processed 2022-05-30):
#      VNL_v22_npp_{YYYY}_global_vcmslcfg_c202205302300.average_masked.dat.tif.gz
#    Years 2022+ have different processing-date suffixes — check the archive.
#===============================================================================

step("VIIRS annual night lights — EOG VNL v2 (manual download, check only)", {

  raw_dir <- file.path(var_dir("ALAN"), "raw")
  dir.create(raw_dir, recursive = TRUE, showWarnings = FALSE)

  years_alan <- years_window[years_window >= 2012]
  found      <- character(0)
  for (yr in years_alan) {
    raw_files <- list.files(path    = raw_dir,
                            pattern = sprintf("_%d_.*average_masked.*\\.tif(\\.gz)?$", yr))
    if (length(raw_files) == 0) {
      message("  not on disk ", yr, ": https://eogdata.mines.edu/nighttime_light/annual/v22/", yr, "/")
    } else {
      found <- c(found, as.character(yr))
      message("  ", yr, ": ", raw_files[1],
              if (length(raw_files) > 1) paste0("  (+", length(raw_files) - 1, " more; 05i uses the first)"))
    }
  }
  # 05i averages the available years into one static layer: one year is enough,
  # more years make the mean more robust
  if (length(found) == 0)
    stop("no VNL file for ", min(years_alan), "-", max(years_alan), " in ", raw_dir)
  message("  05i will average ", length(found), " year(s): ", paste(found, collapse = ", "))
})

#===============================================================================
# Log
#===============================================================================

write.csv(x = log_env, file = file.path(dir_env, "download_log.csv"), row.names = FALSE)
print(log_env, right = FALSE)

n_fail <- sum(log_env$status != "ok")
message(
  "\n", nrow(log_env) - n_fail, " of ", nrow(log_env), " sections ok",
  if (n_fail > 0) paste0("; ", n_fail, " FAILED (see the log above)"), ".\n",
  "\nThe other downloads (submit from the parent of e4w/):\n",
  "  B:  sbatch e4w/scripts/05a_lulc.slrm   (Esri IO LULC, no credentials)\n",
  "  C1: sbatch e4w/scripts/05b_era5.slrm   (ERA5-Land — ecmwfr_PAT in ~/.Renviron)\n",
  "  C2: sbatch e4w/scripts/05c_snow.slrm   (MODIS snow — ~/.netrc NASA Earthdata)\n",
  "  D0: Rscript hsm/scripts/05d_crop_ndvi_local.R (crop the older global NDVI files)\n",
  "  D1: sbatch e4w/scripts/05e_ndvi.slrm   (MODIS NDVI — APPEEARS_USER in ~/.Renviron)\n",
  "  E:  Rscript hsm/scripts/05f_download_euhydro.R (CLMS service key), then copy\n",
  "      data/env/dist_water/raw/ to the HPC\n",
  "  F:  VNL average_masked .dat.tif.gz → data/env/alan/raw/ (free account eogdata.mines.edu)\n",
  "\nThen copy data/env/elevation/raw/ and data/env/alan/raw/ to e4w/data/env/ on the HPC\n",
  "and compute the layers there: sbatch e4w/scripts/05i_process_env.slrm"
)

# non-zero exit status, so a failed section shows up as FAILED in SLURM (sacct)
if (n_fail > 0) quit(save = "no", status = 1)

################################################################################
