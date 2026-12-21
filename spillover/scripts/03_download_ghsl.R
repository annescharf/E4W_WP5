### E4Warning
### Spillover
### 03 - Download the GHSL urbanisation layers and put them on the ~1 km grid
### Authors: Anne K Scharf
###
### Summary:
###   Downloads the two Global Human Settlement Layer products that 09 needs and
###   resamples them onto the 1/120° grid of the habitat suitability maps:
###     - GHS-SMOD: degree of urbanisation (the EU/UN DEGURBA standard), 1 km.
###       Classes: 30 urban centre; 23 dense, 22 semi-dense, 21 suburban urban
###       cluster; 13 rural cluster, 12 low density rural, 11 very low density
###       rural; 10 water. 09 counts 30 as urban, 21-23 as suburban and 12-13
###       as rural (11 and 10 are left out).
###     - GHS-POP: people per cell, used to weight the result by how many people
###       live where the birds are.
###   No account or key is needed: the JRC files are open.
###
###   Resampling:
###     SMOD is categorical -> method "near".
###     POP is a count per cell, so it must not be averaged directly: the script
###     converts it to people per km², resamples that, and multiplies by the area
###     of the target cells, which conserves the population total (the script
###     reports the before/after totals so this can be checked).
###
###   Region: the layers are cropped to `urban_extent` of 00_settings.R, which must
###   cover the whole dispersal surface, not just the outbreak wetland (the black
###   stork reaches most of Iberia in 5 days). Default: the full HSM study extent.
###
###   Release: GHSL R2023A, epoch 2020, run against the live server on 2026-12-20
###   (population conserved to -0.00 % by the resampling). If the JRC moves to a
###   newer release the download fails with a clear message and prints the manual
###   links; set `ghsl_release` / `ghsl_epoch` accordingly.
###
###   Input : https://jeodpp.jrc.ec.europa.eu/ftp/jrc-opendata/GHSL/ (open)
###   Output: spillover/results/urban/ghsl_smod_{epoch}.tif          (INT1U, classes)
###           spillover/results/urban/ghsl_pop_{epoch}.tif           (people per cell)
###           spillover/results/urban/ghsl_download_log.txt
###           spillover/data/raw/ghsl/   (the downloaded zips and their contents)
###
### HPC: No. The global files are a few hundred MB; the download is the slow part.
###   Run it once; 09 then only reads the two cropped outputs.
###
### Run from the project folder (e4w):
###   Rscript spillover/scripts/03_download_ghsl.R

suppressPackageStartupMessages({
  library(terra)
})

# region, urban_extent, ghsl_dir, raw dirs: 00_settings.R
source(file.path("spillover", "scripts", "00_settings.R"))

#-------------------------------------------------------------------------------
# Settings of this script

ghsl_release <- "R2023A"      # JRC release
# ghsl_epoch comes from 00_settings.R and must NOT be defined again here: a local
# copy would shadow it, so 03 would download one epoch and 09 look for another.
pop_res      <- "30ss"        # "30ss" (~1 km, ~300 MB) or "3ss" (~100 m, several GB)
timeout_s    <- 3600          # the global files are large

ghsl_raw  <- file.path("spillover", "data", "raw", "ghsl")
log_file  <- file.path(ghsl_dir, "ghsl_download_log.txt")
dir.create(ghsl_raw,   recursive = TRUE, showWarnings = FALSE)
dir.create(ghsl_dir,   recursive = TRUE, showWarnings = FALSE)

base_url <- "https://jeodpp.jrc.ec.europa.eu/ftp/jrc-opendata/GHSL"
# name pattern: GHS_{PROD}_E{epoch}_GLOBE_{release}_{crs}_{res}/V1-0/<same>_V1_0.zip
products <- list(
  smod = list(prod = "SMOD", crs = "54009", res = "1000"),       # Mollweide, 1 km
  pop  = list(prod = "POP",  crs = "4326",  res = pop_res)       # WGS 84
)

say <- function(...) {
  msg <- paste0(...)
  cat(msg, "\n", sep = "")
  cat(msg, "\n", file = log_file, sep = "", append = TRUE)
}
cat("### 03_download_ghsl.R  ", format(Sys.time()), "\n", file = log_file)

manual_links <- function() {
  say("")
  say("Download manually from the GHSL download page and unzip into ", ghsl_raw, ":")
  say("  https://human-settlement.emergency.copernicus.eu/download.php")
  say("  - GHS-SMOD, epoch ", ghsl_epoch, ", 1 km, Mollweide")
  say("  - GHS-POP,  epoch ", ghsl_epoch, ", ", pop_res, ", WGS 84")
  say("Then run this script again: it skips products whose .tif is already there.")
}

#-------------------------------------------------------------------------------
# Download and unzip

get_product <- function(p) {
  stem <- sprintf("GHS_%s_E%d_GLOBE_%s_%s_%s", p$prod, ghsl_epoch, ghsl_release, p$crs, p$res)
  dir  <- file.path(ghsl_raw, stem)
  tif  <- file.path(dir, paste0(stem, "_V1_0.tif"))
  if (file.exists(tif)) {
    say("  already there: ", tif)
    return(tif)
  }
  url <- sprintf("%s/GHS_%s_GLOBE_%s/%s/V1-0/%s_V1_0.zip",
                 base_url, p$prod, ghsl_release, stem, stem)
  zip <- file.path(ghsl_raw, paste0(stem, ".zip"))
  say("  downloading ", url)
  ok <- tryCatch({
    old <- options(timeout = timeout_s); on.exit(options(old), add = TRUE)
    utils::download.file(url = url, destfile = zip, mode = "wb", quiet = FALSE)
    TRUE
  }, error = function(e) { say("  FAILED: ", conditionMessage(e)); FALSE })
  if (!ok || !file.exists(zip)) return(NA_character_)
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  utils::unzip(zipfile = zip, exdir = dir)
  found <- list.files(dir, pattern = "\\.tif$", full.names = TRUE)
  if (length(found) == 0) { say("  no .tif inside ", zip); return(NA_character_) }
  found[1]
}

say("GHSL ", ghsl_release, ", epoch ", ghsl_epoch, ", region ", region_name)
src <- lapply(products, get_product)
if (anyNA(unlist(src))) {
  say("")
  say("At least one product could not be downloaded (see above).")
  manual_links()
  # non-zero: run_site.sh and any other driver has to be able to tell a failed
  # download from a successful one, and 09 stops outright without these layers
  quit(save = "no", status = 1)
}

#-------------------------------------------------------------------------------
# Target grid: the ~1 km grid of the habitat suitability maps, cut to urban_extent

tmpl_file <- list.files(lc_dir, pattern = "^built_[0-9]{4}\\.tif$", full.names = TRUE)[1]
if (is.na(tmpl_file)) stop("no built_{year}.tif in ", lc_dir, " to use as grid template")
tmpl <- crop(rast(tmpl_file), ext(urban_extent))
tmpl <- rast(tmpl)                                  # keep grid, drop values
say("target grid: ", nrow(tmpl), " x ", ncol(tmpl), " cells, extent ",
    paste(round(as.vector(ext(tmpl)), 3), collapse = ", "))

# ---- SMOD: categorical -> nearest neighbour ------------------------------------
say("SMOD:")
smod <- rast(src$smod)
smod <- project(x = smod, y = tmpl, method = "near")
names(smod) <- sprintf("GHS_SMOD_%d", ghsl_epoch)
smod_out <- file.path(ghsl_dir, sprintf("ghsl_smod_%d.tif", ghsl_epoch))
writeRaster(smod, smod_out, overwrite = TRUE, datatype = "INT1U")
tab <- freq(smod)
say("  classes (cells): ", paste(sprintf("%s=%d", tab$value, tab$count), collapse = ", "))
say("  -> ", smod_out)

# ---- POP: counts -> density -> resample -> counts -------------------------------
say("POP:")
pop <- rast(src$pop)
pop_crop <- crop(pop, ext(urban_extent) + 1)        # a margin, so edge cells are complete
dens <- pop_crop / cellSize(pop_crop, unit = "km")  # people per km²
dens <- project(x = dens, y = tmpl, method = "average")
pop_t <- dens * cellSize(tmpl, unit = "km")         # back to people per cell
names(pop_t) <- sprintf("GHS_POP_%d", ghsl_epoch)
pop_out <- file.path(ghsl_dir, sprintf("ghsl_pop_%d.tif", ghsl_epoch))
writeRaster(pop_t, pop_out, overwrite = TRUE)
# Conservation check. Both totals must be taken over the SAME window: the crop
# above carries a 1 degree margin so that edge cells are complete, and comparing
# that against the margin-free output always reported a loss that was not real.
cmp_ext <- ext(tmpl)
tot_before <- global(crop(pop, cmp_ext), fun = "sum", na.rm = TRUE)[[1]]
tot_after  <- global(crop(pop_t, cmp_ext), fun = "sum", na.rm = TRUE)[[1]]
say(sprintf("  population in the window: %.0f before, %.0f after resampling (%+.2f %%)",
            tot_before, tot_after, 100 * (tot_after / tot_before - 1)))
if (abs(tot_after / tot_before - 1) > 0.01)
  warning("population changed by more than 1 % in the resampling - check the grids")
say("  -> ", pop_out)

say("")
say("Done. 09 uses these with urban_source <- \"ghsl\" in 00_settings.R.")
cat("Log:", log_file, "\n")
