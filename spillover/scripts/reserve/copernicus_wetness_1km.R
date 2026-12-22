### E4Warning
### Spillover
### 1 km shares of wetness / wetland classes from the CLMS layers downloaded by
### reserve/copernicus_download.R
### Authors: Anne K Scharf
###
### PARKED (2026-12-20): not part of the spillover pipeline, and no longer a
### numbered step - the numbers it was written with ("02" here, "03" for the
### download) belong to live scripts since the renumbering of 2026-12-21. The
### wet parts are
### built from PROBA/CGLS instead (wet_source "proba", see README.md), which
### needs no CLMS portal. Kept here in case the HRL Water & Wetness layers are
### wanted later; run it from the project folder as before.
###
### Summary:
###   Never run on real CLMS data (the portal was down on 2026-12-15, see
###   reserve/copernicus_download.R); tested on synthetic data only. To revive:
###   run that download script, then this one, then set wet_source = "copernicus"
###   in 00_settings.R and run 03_ramsar_wetlands.R, which is what reads it.
###
###   Turns the Copernicus layers in spillover/data/clms/{region}/ into share
###   rasters (fraction of each ~1 km cell covered by a class) on exactly the grid of
###   the Esri share layers of HSM 05a (1/120°, EPSG:4326), cropped to the region of
###   00_settings.R. 03_ramsar_wetlands.R uses `wet_copernicus_layer` (default
###   waw_wet_water) to find the wet parts of the Ramsar sites.
###
###   Sources and classes (codes: CHECK against the downloaded files; the script logs
###   the value table of every input so the codes can be verified):
###     HRL Water and Wetness 2018, 10 m (hrl_waw_2018)
###       0 dry, 1 permanent water, 2 temporary water, 3 permanent wetness,
###       4 temporary wetness, 253 sea water, 254 unclassifiable, 255 outside area
###     CORINE Land Cover 2018, 100 m raster (clc_2018)
###       raster values are grid codes 1–44 (not the 3-digit CLC codes):
###       35 inland marshes (411), 36 peat bogs (412), 37 salt marshes (421),
###       38 salines (422), 39 intertidal flats (423), 40 water courses (511),
###       41 water bodies (512), 42 coastal lagoons (521), 43 estuaries (522),
###       44 sea and ocean (523), 48 no data. If a file holds 3-digit codes
###       instead, they are converted (value table in the log shows which).
###
###   Output layers (`share_layers` below), one GeoTIFF each:
###     waw_perm_water, waw_temp_water, waw_perm_wet, waw_temp_wet,
###     waw_wetness   (permanent + temporary wetness: seasonal marshes, wet meadows)
###     waw_wet_water (all four water/wetness classes)
###     clc_wetland   (CLC 411–423), clc_inland_wetland (411–412),
###     clc_coastal_wetland (421–423), clc_water (511–522, without sea)
###
###   Method per source:
###     1. one 0/1 layer per output class; no-data / unclassifiable / outside-area
###        cells are NA (excluded from the denominator; sea counts as observed,
###        as in 05a, where water is part of the cell)
###     2. in the native CRS (EPSG:3035), averaged to ~100 m blocks (WAW 10 m -> 100 m;
###        CLC is already 100 m) to keep the next step light
###     3. projected onto the 1/120° grid with method "average" (mean of the 100 m
###        blocks falling in each ~1 km cell)
###   Values are stored like 05a: INT2U, 0–10000 = 0–100 % of the cell.
###
###   Input : spillover/data/clms/{region}/hrl_waw_2018/**.tif
###           (from reserve/copernicus_download.R - NOT from 03, which is now the
###            live 03_ramsar_wetlands.R and does something else entirely)
###           spillover/data/clms/{region}/clc_2018/**.tif
###           hsm/data/env/landcover_annual_classes/wetland_{any year}.tif (grid only;
###           grid_template() in 00_settings.R is the supported way to get the grid)
###   Output: spillover/results/wetness_shares/{region}/{layer}_2018.tif
###           spillover/results/wetness_shares/{region}/wetness_shares_log.txt
###
### HPC: No for a small region (Doñana: minutes). For the whole of Europe the 10 m
###   WAW layer (~10^11 cells) needs the HPC.
###
### Run from the project folder (e4w):
###   Rscript spillover/scripts/reserve/copernicus_wetness_1km.R

library(terra)

#-------------------------------------------------------------------------------
# Settings

# region, region_name, lc_dir, clms_dir, wet_dir, helpers: 00_settings.R
source(file.path("spillover", "scripts", "00_settings.R"))

ref_year <- 2018L                  # reference year of both CLMS products

out_dir  <- wet_dir
log_file <- file.path(out_dir, "wetness_shares_log.txt")

# inputs: folder (from reserve/copernicus_download.R) and file-name filters
# (CHECK: names of the CLMS files;
# quality / confidence layers are excluded)
sources <- list(
  waw = list(dir = "hrl_waw_2018", keep = "WAW", drop = "QL|_DQ|CONF|WWPI|QA",
             nodata   = c(254, 255),
             block_m  = 100),
  clc = list(dir = "clc_2018",     keep = "CLC|clc", drop = "QL|_DQ|CONF|QA",
             nodata   = c(48, 49, 50, 128, 255),
             block_m  = 100)
)

# output layers: source and raster values counted as the class
share_layers <- list(
  waw_perm_water      = list(src = "waw", codes = 1),
  waw_temp_water      = list(src = "waw", codes = 2),
  waw_perm_wet        = list(src = "waw", codes = 3),
  waw_temp_wet        = list(src = "waw", codes = 4),
  waw_wetness         = list(src = "waw", codes = c(3, 4)),
  waw_wet_water       = list(src = "waw", codes = 1:4),
  clc_wetland         = list(src = "clc", codes = 35:39),
  clc_inland_wetland  = list(src = "clc", codes = 35:36),
  clc_coastal_wetland = list(src = "clc", codes = 37:39),
  clc_water           = list(src = "clc", codes = 40:43)
)

# 3-digit CLC code -> grid code (for files that hold 3-digit codes)
clc_codes3 <- c(111, 112, 121, 122, 123, 124, 131, 132, 133, 141, 142, 211, 212, 213,
                221, 222, 223, 231, 241, 242, 243, 244, 311, 312, 313, 321, 322, 323,
                324, 331, 332, 333, 334, 335, 411, 412, 421, 422, 423, 511, 512, 521,
                522, 523)

#-------------------------------------------------------------------------------
# Logging (console and file)

dir.create(path = out_dir, recursive = TRUE, showWarnings = FALSE)
cat("", file = log_file)
logm <- function(...) {
  txt <- paste0(format(Sys.time(), "%H:%M:%S "), ...)
  message(txt)
  cat(txt, "\n", sep = "", file = log_file, append = TRUE)
}

logm("=== copernicus_wetness_1km.R  region=", region_name, " ===")

#-------------------------------------------------------------------------------
# Target grid: the 1/120° grid of the Esri share layers, cropped to the region

tmpl_file <- list.files(path = lc_dir, pattern = "^wetland_[0-9]{4}\\.tif$", full.names = TRUE)[1]
if (is.na(tmpl_file)) stop("no Esri share layer in ", lc_dir, " to take the grid from")
template <- rast(x = tmpl_file)
reg      <- get_region()
if (!is.null(reg)) template <- crop(x = template, y = project(x = reg, y = crs(template)), snap = "out")
template <- rast(template)       # grid only, no values
logm("target grid: ", nrow(template), " x ", ncol(template), " cells, extent ",
     paste(signif(as.vector(ext(template)), 7), collapse = ", "))

#-------------------------------------------------------------------------------
# Read a source (several tiles -> one virtual raster), cropped to the region

read_source <- function(s) {
  files <- list.files(path = file.path(clms_dir, s$dir), pattern = "\\.tif$",
                      recursive = TRUE, full.names = TRUE)
  files <- files[grepl(pattern = s$keep, x = basename(files)) &
                 !grepl(pattern = s$drop, x = basename(files))]
  if (length(files) == 0) return(NULL)
  logm("  files: ", paste(basename(files), collapse = ", "))
  r <- if (length(files) == 1) rast(x = files) else vrt(x = files)
  if (nlyr(r) > 1) { logm("  ", nlyr(r), " bands; using band 1"); r <- r[[1]] }
  if (!is.null(reg)) {
    reg_p <- project(x = as.polygons(ext(template), crs = crs(template)), y = crs(r))
    r     <- crop(x = r, y = reg_p, snap = "out")
  }
  r
}

#-------------------------------------------------------------------------------
# Shares per source

for (src_name in names(sources)) {
  s      <- sources[[src_name]]
  layers <- Filter(function(l) l$src == src_name, share_layers)
  logm(src_name, ":")

  r <- read_source(s = s)
  if (is.null(r)) {
    logm("  no input files in ", file.path(clms_dir, s$dir), " — run reserve/copernicus_download.R first; skipped")
    next
  }
  logm("  input: ", nrow(r), " x ", ncol(r), " cells, res ", paste(signif(res(r), 4), collapse = " x "),
       ", crs ", crs(r, describe = TRUE)$code)

  # value table, to check the class codes (CHECK)
  ft <- freq(x = r)
  logm("  value table (value: cells): ",
       paste(sprintf("%g: %.0f", ft$value, ft$count), collapse = ", "))

  # CLC with 3-digit codes -> grid codes
  if (src_name == "clc" && any(ft$value >= 111 & ft$value <= 523 & ft$value %in% clc_codes3)) {
    logm("  CLC holds 3-digit codes: converted to grid codes 1–44")
    r <- classify(x = r, rcl = cbind(clc_codes3, seq_along(clc_codes3)), others = NA)
  }

  # 1. 0/1 per class, NA = no data
  valid <- !(r %in% s$nodata) & !is.na(r)
  ind   <- rast(lapply(layers, function(l) ifel(test = valid, yes = r %in% l$codes, no = NA)))
  names(ind) <- names(layers)

  # 2. average to ~100 m blocks in the native CRS
  fact <- max(1L, round(s$block_m / res(r)[1]))
  if (fact > 1) {
    ind <- aggregate(x = ind, fact = fact, fun = "mean", na.rm = TRUE)
    logm("  aggregated by ", fact, " to ", signif(res(ind)[1], 4), " m")
  }

  # 3. onto the 1/120° grid: mean of the blocks in each cell
  shares <- project(x = ind, y = template, method = "average")

  for (nm in names(layers)) {
    out_file <- file.path(out_dir, sprintf("%s_%d.tif", nm, ref_year))
    writeRaster(x = round(shares[[nm]] * 10000), filename = out_file, overwrite = TRUE,
                datatype = "INT2U", gdal = c("COMPRESS=DEFLATE"))
    st <- global(x = shares[[nm]], fun = c("mean", "max"), na.rm = TRUE)
    n10 <- global(x = shares[[nm]] >= 0.10, fun = "sum", na.rm = TRUE)[1, 1]
    logm(sprintf("  %-20s mean %.2f %%, max %.0f %%, cells >= 10 %%: %d -> %s",
                 nm, 100 * st$mean, 100 * st$max, n10, out_file))
  }
}

logm("Done. Log: ", log_file)

################################################################################
