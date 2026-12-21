### E4Warning
### Habitat suitability of European birds by month
### 05a - Esri IO LULC: download and aggregate tiles for ONE year (HPC array-job worker)
### Authors: Murat Biricik, Anne K Scharf
###
### Summary:
###   Downloads all Esri IO LULC 10 m tiles (collection io-lulc-annual-v02) covering
###   Europe for the given year from the Planetary Computer STAC API and turns them
###   into 7 land-cover share rasters (fraction of the ~1 km cell covered by a class):
###     trees, crops, grass_shrub (Esri "rangeland"), built, wetland (Esri "flooded
###     vegetation"), bare, water
###
###   Per tile (UTM zone x latitude band, ~4e9 cells at 10 m):
###     1. all 7 class shares are computed in ONE pass while aggregating 10 m -> ~1 km
###        in the native UTM projection (no 10 m reprojection, no 10 m temp rasters)
###     2. the 7-layer ~1 km result is projected directly onto the common 1/120°
###        grid (the grid of the MODIS NDVI files and WorldClim elevation), so tiles
###        are aligned and merged without further resampling.
###   Shares are relative to observed cells: no data (0) and clouds (10) are
###   excluded; snow/ice (9) counts in the denominator but has no layer of its own.
###
###   Year selection: STAC items span start_datetime yr-01-01 to end_datetime
###   yr+1-01-01, so a date query for one year also returns the previous year.
###   Items are therefore filtered on start_datetime == yr. Tiles across the
###   antimeridian (zones 01/60), which the bbox search also returns, are dropped
###   by keeping only the UTM zones overlapping the study extent.
###   The collection covers 2017–2023 (checked 2026-10-24). For other years the
###   job stops with status 1; step 06 then uses the nearest available year.
###
###   Tiles are processed in parallel with parallel::mclapply (cores from
###   SLURM_CPUS_PER_TASK). Each tile's SAS token is fetched just before the
###   download (tokens expire after ~47 min). Finished tiles are kept in the tmp
###   folder, so a rerun only redoes failed tiles. Final rasters are written only
###   when ALL tiles succeeded; otherwise the job exits with status 1 and can
###   simply be resubmitted.
###
###   Grid check: existing outputs and cached tiles that are not on the 1/120°
###   grid (e.g. from an older run on the former 1/112° grid) are deleted and
###   redone — the tile is downloaded again.  Just resubmit; nothing needs to be
###   deleted by hand.  As a last guard, the merged result must match the
###   template exactly, otherwise nothing is written and the job exits with 1.
###
###   Output: data/env/land_cover_annual/{class}_{year}.tif
###           INT2U, 0–10000 = 0–100 % of the cell; grid 1/120° on the study extent
###   Temp:   data/env/land_cover_annual/_tmp_{year}/ (removed on success; also
###           used as terra temp folder so large temp files do not go to node /tmp)
###
### HPC: Yes — run as SLURM array job via scripts/05a_lulc.slrm
###   Array index = year (2017–2023). --cpus-per-task=4, --mem=48G, --time=24:00:00
###
### Run locally (single year; source("hsm/scripts/00_config.R") and drop the e4w/ prefixes):
###   Rscript hsm/scripts/05a_lulc_year.R 2020

source("e4w/scripts/00_config_hpc.R")

args_cl <- commandArgs(trailingOnly = TRUE)
if (length(args_cl) < 1) stop("Usage: Rscript hsm/scripts/05a_lulc_year.R YEAR")
yr     <- as.integer(args_cl[1])
yr_max <- as.integer(format(Sys.Date(), "%Y")) - 1L
if (is.na(yr) || yr < 2017 || yr > yr_max)
  stop("YEAR must be between 2017 and ", yr_max, "; got: ", args_cl[1])

message("=== 05a_lulc_year.R  year=", yr, " ===")

library(terra)
library(rstac)
library(parallel)

n_cores <- min(
  as.integer(Sys.getenv("SLURM_CPUS_PER_TASK", unset = "1")),
  parallel::detectCores(logical = FALSE)
)
message("  Using ", n_cores, " core(s) for tile-level parallelism.")

#-------------------------------------------------------------------------------
# Paths and output files

lc_dir  <- file.path("e4w", "data", "env", "land_cover_annual")
tmp_dir <- file.path(lc_dir, sprintf("_tmp_%d", yr))
dir.create(lc_dir,  recursive = TRUE, showWarnings = FALSE)
dir.create(tmp_dir, recursive = TRUE, showWarnings = FALSE)

options(timeout = 7200)
Sys.setenv(GDAL_DISABLE_READDIR_ON_OPEN = "EMPTY_DIR",
           GDAL_HTTP_MAX_RETRY          = "5",
           GDAL_HTTP_RETRY_DELAY        = "10")

# terra's memfrac refers to the RAM of the whole node, not to the SLURM limit;
# give each fork an explicit share of the job memory instead
mem_job_gb <- as.numeric(Sys.getenv("SLURM_MEM_PER_NODE", unset = "16000")) / 1024
terraOptions(memmax = 0.6 * mem_job_gb / n_cores, tempdir = tmp_dir, progress = 0)

# io-lulc-annual-v02 class values:
#   0=No data  1=Water  2=Trees  4=Flooded vegetation  5=Crops  7=Built area
#   8=Bare ground  9=Snow/ice  10=Clouds  11=Rangeland
# Names = output file prefixes; must match env_vars$file in 00_config(_hpc).R
lc_classes <- c(trees       = 2L, crops   = 5L, grass_shrub = 11L,
                built       = 7L, wetland = 4L, bare        =  8L,
                water       = 1L)

out_files <- setNames(
  file.path(lc_dir, sprintf("%s_%d.tif", names(lc_classes), yr)),
  names(lc_classes)
)

#-------------------------------------------------------------------------------
# Study extent and common 1 km grid

eu_poly   <- terra::vect(eu_file)
if (!terra::is.lonlat(eu_poly)) eu_poly <- terra::project(eu_poly, "EPSG:4326")
eu_ext_v  <- as.vector(terra::ext(eu_poly))   # plain vector: safe across fork()
dl_ext_v  <- eu_ext_v + c(-1, 1, -1, 1)       # xmin, xmax, ymin, ymax +1° margin

# 1/120° grid on the study extent = grid of the MODIS NDVI files (05e) and
# WorldClim elevation, so the layers line up without resampling
template_args <- list(xmin = eu_ext_v[1], xmax = eu_ext_v[2],
                      ymin = eu_ext_v[3], ymax = eu_ext_v[4],
                      resolution = 1/120, crs = "EPSG:4326")

# TRUE when raster file f lies on the common grid (same CRS, resolution and cell
# alignment as the template; the extent may be smaller, as for single tiles).
# Files from older runs (e.g. the former 1/112° grid) fail and are redone.
on_grid <- function(f) {
  r   <- tryCatch(terra::rast(x = f), error = function(e) NULL)
  if (is.null(r)) return(FALSE)
  tpl <- do.call(terra::rast, template_args)
  d   <- abs(terra::origin(r) - terra::origin(tpl)) %% terra::res(tpl)
  terra::same.crs(x = r, y = tpl) &&
    all(abs(terra::res(r) - terra::res(tpl)) < 1e-9) &&
    all(pmin(d, terra::res(tpl) - d) < 1e-6)
}

# outputs on another grid (older runs) are deleted, so the year is redone
out_exist <- out_files[file.exists(out_files)]
out_wrong <- out_exist[!vapply(out_exist, on_grid, logical(1))]
if (length(out_wrong) > 0) {
  message("  ", length(out_wrong), " existing output(s) not on the 1/120° grid — deleted, ",
          "year ", yr, " is redone: ", paste(basename(out_wrong), collapse = ", "))
  unlink(x = out_wrong)
}

if (!overwrite && all(file.exists(out_files))) {
  message("  All output files for ", yr, " already exist on the 1/120° grid — skipping.")
  quit(save = "no", status = 0)
}

# UTM zones overlapping the study extent (excludes antimeridian tiles)
utm_zones <- seq(from = floor((dl_ext_v[1] + 180) / 6) + 1,
                 to   = floor((dl_ext_v[2] + 180) / 6) + 1)

#-------------------------------------------------------------------------------
# STAC query (unsigned; each tile is signed individually in the worker)

stac_url <- "https://planetarycomputer.microsoft.com/api/stac/v1"
bbox_vec <- c(dl_ext_v[1], dl_ext_v[3], dl_ext_v[2], dl_ext_v[4])  # xmin,ymin,xmax,ymax

items <- stac(base_url = stac_url) |>
  stac_search(collections = "io-lulc-annual-v02",
              bbox        = bbox_vec,
              datetime    = sprintf("%d-01-01/%d-12-31", yr, yr),
              limit       = 1000) |>
  get_request()

# keep tiles of this year, in the UTM zones of the study area, and overlapping
# the study extent itself (not only the 1° search margin)
feats <- Filter(function(f) {
  b <- unlist(f$bbox)   # xmin, ymin, xmax, ymax (lon/lat)
  substr(f$properties$start_datetime, 1, 4) == as.character(yr) &&
    as.integer(sub("^([0-9]+).*", "\\1", f$id)) %in% utm_zones &&
    b[1] < eu_ext_v[2] && b[3] > eu_ext_v[1] && b[2] < eu_ext_v[4] && b[4] > eu_ext_v[3]
}, items$features)

n_features <- length(feats)
if (n_features == 0) {
  message("  No io-lulc-annual-v02 tiles for ", yr,
          " (collection covers 2017–2023 as of 2026-10; check\n",
          "  ", stac_url, "/collections/io-lulc-annual-v02 for newer years).")
  unlink(tmp_dir, recursive = TRUE)
  quit(save = "no", status = 1)
}
message("  ", n_features, " tiles for ", yr, " in UTM zones ",
        min(utm_zones), "–", max(utm_zones), ".")

#-------------------------------------------------------------------------------
# Per-tile worker
# Called in forked child processes via mclapply; returns the path of a 7-layer
# share raster on the common grid, or NULL on failure.

# share of each class among the observed 10 m cells of one ~1 km block;
# no data (0, also when the file lacks its nodata tag) and clouds (10) are
# excluded from the denominator
share_fun <- function(v, ...) {
  v <- v[!is.na(v) & v != 0L & v != 10L]
  if (length(v) == 0) return(rep(NA_real_, length(lc_classes)))
  tabulate(bin = match(v, lc_classes), nbins = length(lc_classes)) / length(v)
}

sign_href <- function(feat) {
  sign_planetary_computer()(feat)$assets[["data"]]$href
}

process_tile <- function(i) {

  feat     <- feats[[i]]
  tile_out <- file.path(tmp_dir, sprintf("shares_%s.tif", feat$id))
  if (file.exists(tile_out)) {
    if (on_grid(f = tile_out)) return(tile_out)   # done in an earlier run
    # tile from an older run on another grid: delete and redo (the raw 10 m file
    # was deleted after that run, so the tile is downloaded again)
    message("  tile ", feat$id, ": cached tile not on the 1/120° grid — redoing")
    unlink(x = tile_out)
  }

  raw_path <- file.path(tmp_dir, sprintf("raw_%s.tif", feat$id))

  tryCatch({
    if (!file.exists(raw_path)) {
      tmp          <- paste0(raw_path, ".part")
      max_attempts <- 5L
      for (attempt in seq_len(max_attempts)) {
        # fresh SAS token right before every attempt (avoids expiry)
        dl_result <- tryCatch({
          download.file(url = sign_href(feat), destfile = tmp, mode = "wb", quiet = TRUE)
          "ok"
        }, error = function(e) conditionMessage(e))
        if (dl_result == "ok") break
        if (attempt == max_attempts)
          stop("download failed after ", max_attempts, " attempts: ", dl_result)
        wait <- if (grepl("429", dl_result)) 65L * attempt else 15L * attempt
        message("  tile ", feat$id, ": ", dl_result, "; retry in ", wait, " s")
        Sys.sleep(time = wait)
      }
      file.rename(from = tmp, to = raw_path)
    }

    r        <- rast(x = raw_path)
    agg_fact <- max(1L, round(1000 / mean(res(r))))   # 10 m -> ~1 km
    shares   <- aggregate(x = r, fact = agg_fact, fun = share_fun)
    names(shares) <- names(lc_classes)

    # project straight onto the common grid (cropped to this tile). The lon/lat
    # extent comes from the STAC bbox: the 4 projected UTM corners alone miss the
    # curved tile edges (~0.05° = ~5 km strip, tested on tile 33V)
    b       <- unlist(feat$bbox)   # xmin, ymin, xmax, ymax
    tile_ll <- ext(b[1], b[3], b[2], b[4])
    tpl     <- crop(x = do.call(rast, template_args), y = tile_ll, snap = "out")
    shares  <- project(x = shares, y = tpl, method = "average")

    writeRaster(x = shares, filename = paste0(tile_out, ".part.tif"), overwrite = TRUE,
                datatype = "FLT4S", gdal = c("COMPRESS=DEFLATE"))
    file.rename(from = paste0(tile_out, ".part.tif"), to = tile_out)
    unlink(raw_path)   # free disk space immediately
    tile_out

  }, error = function(e) {
    message("  tile ", feat$id, " FAILED: ", conditionMessage(e))
    NULL
  })
}

#-------------------------------------------------------------------------------
# Process all tiles (parallel within this job)

message("  Processing tiles (", n_cores, " core(s)) ...")
tile_results <- mclapply(X              = seq_len(n_features),
                         FUN            = process_tile,
                         mc.cores       = n_cores,
                         mc.preschedule = FALSE)

ok     <- vapply(tile_results, function(p) is.character(p) && file.exists(p), logical(1))
n_fail <- sum(!ok)
message("  Tiles done: ", sum(ok), " ok, ", n_fail, " failed.")

if (n_fail > 0) {
  message("  Final rasters NOT written (they would have holes). Finished tiles are\n",
          "  kept in ", tmp_dir, "; resubmit this year to redo only the failed tiles.")
  quit(save = "no", status = 1)
}

#-------------------------------------------------------------------------------
# Merge the aligned tiles and write one raster per class

template <- do.call(rast, template_args)
tiles    <- lapply(unlist(tile_results), rast)
merged   <- if (length(tiles) == 1) tiles[[1]] else mosaic(x = sprc(tiles), fun = "mean")
merged   <- extend(x = crop(x = merged, y = template, snap = "near"), y = template)

# never write outputs that are not exactly on the common grid
if (!compareGeom(x = merged, y = template, stopOnError = FALSE)) {
  message("  ERROR: merged raster is not on the 1/120° template grid (res ",
          paste(signif(res(merged), 4), collapse = " x "), ") — nothing written.\n",
          "  Delete ", tmp_dir, " and resubmit this year.")
  quit(save = "no", status = 1)
}

for (cl_name in names(lc_classes)) {
  writeRaster(x = round(merged[[cl_name]] * 10000), filename = out_files[cl_name],
              overwrite = TRUE, datatype = "INT2U", gdal = c("COMPRESS=DEFLATE"))
  message("  saved: ", basename(out_files[cl_name]))
}

unlink(tmp_dir, recursive = TRUE)
message("Year ", yr, " complete — tmp files removed.")

################################################################################
