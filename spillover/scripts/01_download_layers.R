### E4Warning
### Spillover
### 01 - Download the external layers: Ramsar sites, PROBA surface water, GHSL
### Authors: Anne K Scharf
###
### Summary:
###   Fetches the three data sets the chain needs but does not produce itself, so
###   that spillover/data/ can be rebuilt without anyone downloading by hand.
###
###   A. Ramsar site boundaries (RSIS). NOTHING IN THE LIVE CHAIN READS THESE:
###      05 starts from data/sample_areas.gpkg, not from Ramsar. RSIS serves
###      them from its GeoServer as a zipped shapefile, which is what the
###      "Boundaries" link on rsis.ramsar.org produces; the centroids come with
###      it because they are small and make a site easy to find on a map. The
###      file is republished as sites are designated, so a fresh download holds
###      a few sites more than an older copy (7467 polygons on 2026-12-21 against
###      7465 on 2026-12-15) - which is why it is NOT re-fetched when it is
###      already there: a run must not change the wetlands under its own results.
###      The centroid layer carries far fewer features than the polygon layer
###      (2537), on the server as in the hand-made download; nothing in the chain
###      reads it. Licence: https://ramsar.org/licence-information
###
###   B. PROBA / Copernicus surface water (Wint 2024, Zenodo 11164943), the wet
###      candidate start cells of 05 (the wet share). Only the two
###      1 km percentage layers are taken - seasonal and permanent water, about
###      7 MB together. The record is one 446 MB archive that unpacks to about
###      950 MB - 100 m rasters and distance-to-water layers that nothing in the
###      chain reads - so only the wanted files are extracted and the archive is
###      then deleted (`proba_files`, `proba_all`, `proba_keep_zip` below).
###
###   C. The GeoNames `cities1000` gazetteer: every populated place of at least
###      1000 inhabitants, cropped to the study extent. It carries the NAMES
###      that the patch bars of 08 and 09 print; the GHSL rasters hold a class
###      and a head count per cell and no name at all. Optional - without it
###      those bars fall back to coordinates (added 2026-12-29).
###
###   D. The two Global Human Settlement Layer products that the urban-arrival
###      script (10) needs, resampled onto the 1/120° grid of the habitat
###      suitability maps:
###     - GHS-SMOD: degree of urbanisation (the EU/UN DEGURBA standard), 1 km.
###       Classes: 30 urban centre; 23 dense, 22 semi-dense, 21 suburban urban
###       cluster; 13 rural cluster, 12 low density rural, 11 very low density
###       rural; 10 water. 08 and 09 count class 30 as urban, 21-23 as suburban
###       and 12-13 as rural (classes 11 and 10 are left out).
###     - GHS-POP: people per cell, used to weight the result by how many people
###       live where the birds are.
###   No account or key is needed: all three sources are open. Any part can be
###   skipped (--skip=ramsar,proba,ghsl) and every part leaves files alone that are
###   already there, so re-running costs nothing.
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
###   Release: GHSL R2023A, epoch 2020. If the JRC moves to a newer release the
###   download fails with a clear message and prints the manual links; set
###   `ghsl_release` / `ghsl_epoch` accordingly.
###
###   Input : https://rsis.ramsar.org/ (open, see the licence link above)
###           https://zenodo.org/records/11164943 (open, CC-BY)
###           https://download.geonames.org/export/dump/ (open, CC BY 4.0)
###           https://jeodpp.jrc.ec.europa.eu/ftp/jrc-opendata/GHSL/ (open)
###           spillover/data/grid_template_1km.tif (geometry only; grid_template()
###             writes it from a suitability map on first use)
###   Output: spillover/data/ramsar/features_published/                (the site polygons)
###           spillover/data/ERProbaLLC2019Water/*.tif                (the water layers)
###           spillover/data/gazetteer/geonames_cities1000.csv      (the place names)
###           spillover/results/urban/ghsl_smod_{epoch}.tif          (INT1U, classes)
###           spillover/results/urban/ghsl_pop_{epoch}.tif           (people per cell)
###           spillover/results/urban/download_log.txt
###           spillover/data/ghsl/   (the downloaded zips and their contents)
###
###   Order: 01 comes before 05, which reads the water
###   layers. It is a download step, run once and not per site (the chain does
###   not call it).
###
### HPC: No. The GHSL files are a few hundred MB; the download is the slow part.
###   Run it once; 08 and 09 then only read the two cropped outputs.
###
### Run from the project folder (e4w):
###   Rscript spillover/scripts/01_download_layers.R
###   Rscript spillover/scripts/01_download_layers.R --skip=proba,ghsl
###   Rscript spillover/scripts/01_download_layers.R --skip=ramsar,proba,ghsl   # names only

suppressPackageStartupMessages({
  library(terra)
  library(data.table)   # the GeoNames dump, part C
})

# region, urban_extent, ghsl_dir, raw dirs: 00_settings.R
source(file.path("spillover", "scripts", "00_settings.R"))

#-------------------------------------------------------------------------------
# Settings of this script

ghsl_release <- "R2023A"      # JRC release
# ghsl_epoch comes from 00_settings.R and must NOT be defined again here: a local
# copy would shadow it, so 01 would download one epoch and a reader look for another.
pop_res      <- "30ss"        # "30ss" (~1 km, ~300 MB) or "3ss" (~100 m, several GB)
timeout_s    <- 3600          # the global files are large

ghsl_raw  <- file.path("spillover", "data", "ghsl")
log_file  <- file.path(ghsl_dir, "download_log.txt")
dir.create(ghsl_raw,   recursive = TRUE, showWarnings = FALSE)
dir.create(ghsl_dir,   recursive = TRUE, showWarnings = FALSE)

# Ramsar: the RSIS GeoServer WFS, which is what the "Boundaries" and "Centroids"
# links on rsis.ramsar.org call. typename -> the zip and the shapefile inside it.
ramsar_wfs   <- "https://rsis.ramsar.org/geoserver/wfs"
ramsar_sets  <- c(features_published          = "ramsar_sdi:features_published",
                  features_centroid_published = "ramsar_sdi:features_centroid_published")
ramsar_dir   <- dirname(dirname(ramsar_file))   # spillover/data/ramsar (00_settings.R)

# PROBA surface water: Zenodo record, and the files 05 reads. The .tfw sidecars
# are not needed (the GeoTIFFs carry their own CRS and extent) but are small and
# come with the record, so they are taken when they are there.
proba_record <- "11164943"
proba_zip    <- "ERProbaLLC2019Water.zip"              # the record holds this one archive
proba_files  <- c("erprobavLLC2019pcseaswat1km.tif",   # % seasonal water  (wet_proba_layers)
                  "erprobavLLC2019pcpermwat1km.tif")   # % permanent water
# The archive is 446 MB and unpacks to about 950 MB: 100 m rasters and
# distance-to-water layers that nothing here reads. Only the two 1 km percentage
# layers above are kept (7 MB). Set proba_all to TRUE to unpack everything, and
# proba_keep_zip to TRUE to keep the archive after unpacking.
proba_all      <- FALSE
proba_keep_zip <- FALSE
proba_cite   <- paste0("Wint, W. (2024). 2019_ERPROBA__SeasonalSurfaceWater [Dataset]. ",
                       "Zenodo. https://doi.org/10.5281/zenodo.", proba_record)

# GeoNames: the place names of the patch bars (part C). cities1000 = every
# populated place of at least 1000 inhabitants, 11 MB zipped. Licence CC BY 4.0.
gaz_url  <- "https://download.geonames.org/export/dump/cities1000.zip"
gaz_dir  <- dirname(gazetteer_file)      # spillover/data/gazetteer (00_settings.R)
gaz_cite <- "GeoNames cities1000, https://www.geonames.org/, CC BY 4.0"

# --skip=proba / --skip=ghsl / ...: do only the other parts
args  <- commandArgs(trailingOnly = TRUE)
skip  <- unlist(strsplit(sub("^--skip=", "", grep("^--skip=", args, value = TRUE)), ","))
if (!all(skip %in% c("ramsar", "proba", "gazetteer", "ghsl")))
  stop("--skip= takes ramsar, proba, gazetteer and/or ghsl, comma separated; got: ",
       paste(skip, collapse = ", "))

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
cat("### 01_download_layers.R  ", format(Sys.time()), "\n", file = log_file)

manual_links <- function() {
  say("")
  say("Download manually from the GHSL download page and unzip into ", ghsl_raw, ":")
  say("  https://human-settlement.emergency.copernicus.eu/download.php")
  say("  - GHS-SMOD, epoch ", ghsl_epoch, ", 1 km, Mollweide")
  say("  - GHS-POP,  epoch ", ghsl_epoch, ", ", pop_res, ", WGS 84")
  say("Then run this script again: it skips products whose .tif is already there.")
}

#-------------------------------------------------------------------------------
# A. Ramsar site boundaries and centroids (RSIS GeoServer)

get_ramsar <- function() {
  dir.create(ramsar_dir, recursive = TRUE, showWarnings = FALSE)
  ok_all <- TRUE
  for (nm in names(ramsar_sets)) {
    out <- file.path(ramsar_dir, nm)              # features_published/ , ..._centroid_.../
    # The archive goes to a temporary file: a hand-downloaded {nm}.zip may be
    # sitting in the folder, and overwriting someone else's copy of the source
    # data is not this script's business.
    zip <- tempfile(pattern = nm, fileext = ".zip")
    on.exit(unlink(zip), add = TRUE)
    if (dir.exists(out) && length(list.files(out, pattern = "\\.shp$")) > 0) {
      say("  already there: ", out)
      next
    }
    url <- sprintf(paste0("%s?request=GetFeature&service=wfs&version=1.0.0",
                          "&typename=%s&outputformat=SHAPE-ZIP"),
                   ramsar_wfs, ramsar_sets[[nm]])
    say("  downloading ", nm, " from the RSIS GeoServer")
    ok <- tryCatch({
      old <- options(timeout = timeout_s); on.exit(options(old), add = TRUE)
      utils::download.file(url = url, destfile = zip, mode = "wb", quiet = TRUE)
      TRUE
    }, error = function(e) { say("  FAILED: ", conditionMessage(e)); FALSE })
    # WFS reports an error as an XML document with status 200, which would be
    # saved as the zip; the boundaries are ~100 MB, the centroids ~150 kB.
    if (ok && file.size(zip) < 5e4) {
      say("  FAILED: ", nm, " came back as ", file.size(zip),
          " bytes - the server answered with a message, not a shapefile")
      ok <- FALSE
    }
    if (!ok) { unlink(zip); ok_all <- FALSE; next }
    dir.create(out, recursive = TRUE, showWarnings = FALSE)
    utils::unzip(zipfile = zip, exdir = out, junkpaths = TRUE)
    shp <- list.files(out, pattern = "\\.shp$")
    say("  -> ", out, " (", paste(shp, collapse = ", "), ", ",
        round(file.size(zip) / 1e6, 1), " MB downloaded)")
    unlink(zip)
  }
  if (!ok_all) {
    say("")
    say("Download them by hand from https://rsis.ramsar.org/ (tab \"Exports\",")
    say("links \"Boundaries\" and \"Centroids\") and unzip into ", ramsar_dir,
        "/features_published/ and /features_centroid_published/.")
  }
  ok_all
}

if ("ramsar" %in% skip) {
  say("Ramsar sites: skipped (--skip=ramsar)")
} else {
  say("Ramsar sites, RSIS GeoServer:")
  # A RAMSAR FAILURE IS NOT FATAL (2026-12-27). Nothing in the live chain reads
  # these polygons, and quitting here - as this did - meant an RSIS outage also
  # blocked the water layers 05 needs and the settlement layers 08 and 09 need.
  if (!get_ramsar()) {
    say("")
    say("Ramsar failed, and is not read by the live chain (05 uses")
    say("data/sample_areas.gpkg). Carrying on with the layers that are read.")
    ramsar_failed <- TRUE
  }
}

#-------------------------------------------------------------------------------
# B. PROBA / Copernicus surface water (Zenodo)
#
# Zenodo serves a record's file at
#   https://zenodo.org/records/{record}/files/{name}?download=1
# and answers with 403 to clients it takes for robots, which is what a blocked
# network looks like as well. Either way the script says which files to put where,
# rather than leaving 01 to fail later on a missing file.

proba_manual <- function() {
  say("")
  say("Download ", proba_zip, " by hand from https://zenodo.org/records/", proba_record)
  say("and unzip at least these files into ", proba_raw_dir, ":")
  for (f in proba_files) say("  - ", f)
  say("Then run this script again: it stops as soon as the files are there.")
}

get_proba <- function() {
  dir.create(proba_raw_dir, recursive = TRUE, showWarnings = FALSE)
  if (all(file.exists(file.path(proba_raw_dir, proba_files)))) {
    say("  already there: ", paste(proba_files, collapse = ", "), " in ", proba_raw_dir)
    return(TRUE)
  }
  zip <- file.path(proba_raw_dir, proba_zip)
  if (!file.exists(zip)) {
    url <- sprintf("https://zenodo.org/api/records/%s/files/%s/content", proba_record, proba_zip)
    say("  downloading ", url, " (446 MB)")
    ok <- tryCatch({
      old <- options(timeout = timeout_s); on.exit(options(old), add = TRUE)
      utils::download.file(url = url, destfile = zip, mode = "wb", quiet = FALSE)
      TRUE
    }, error = function(e) { say("  FAILED: ", conditionMessage(e)); FALSE })
    # Zenodo answers a client it takes for a robot with a page, status 200, which
    # download.file saves as if it were the archive; a blocked network looks the
    # same. The size says which it is: the real archive is ~446 MB.
    if (ok && file.size(zip) < 1e8) {
      say("  FAILED: ", proba_zip, " came back as ", round(file.size(zip) / 1e6, 1),
          " MB - Zenodo served a page, not the archive")
      ok <- FALSE
    }
    if (!ok) { unlink(zip); proba_manual(); return(FALSE) }
  } else {
    say("  archive already downloaded: ", zip)
  }

  inside <- utils::unzip(zipfile = zip, list = TRUE)$Name
  want   <- if (proba_all) inside else inside[basename(inside) %in% proba_files]
  if (!proba_all && length(want) < length(proba_files)) {
    say("  FAILED: the archive does not hold ",
        paste(setdiff(proba_files, basename(inside)), collapse = ", "),
        " - has the record changed? Its files are:")
    for (f in inside) say("    ", f)
    proba_manual()
    return(FALSE)
  }
  # junkpaths: the layers go straight into proba_raw_dir, whatever folder the
  # archive wraps them in, because 05 reads them by name from there.
  utils::unzip(zipfile = zip, files = want, exdir = proba_raw_dir, junkpaths = TRUE)
  for (f in proba_files) say("  -> ", file.path(proba_raw_dir, f))
  if (!proba_keep_zip) {
    unlink(zip)
    say("  archive deleted (proba_keep_zip = FALSE); re-run to fetch it again")
  }
  writeLines(proba_cite, file.path(proba_raw_dir, "citation.txt"))
  TRUE
}

if ("proba" %in% skip) {
  say("PROBA surface water: skipped (--skip=proba)")
} else {
  say("")
say("PROBA surface water, Zenodo record ", proba_record, ":")
  if (!get_proba()) {
    say("")
    say("The water layers are missing, so 05 cannot build the wet start cells.")
    quit(save = "no", status = 1)
  }
}

#-------------------------------------------------------------------------------
# C. GeoNames: the gazetteer that gives the built-up patches their NAMES

# Why this is here at all: GHS-SMOD holds a class per cell and GHS-POP a head
# count, and neither carries a name, so the patch bars of 08 and 09 could only
# be labelled "37.21 N, 6.03 W". The GHSL family's named product (GHS-UCDB)
# names urban centres only - a purely suburban patch would stay unnamed - so the
# GeoNames dump is used instead: every populated place of at least 1000
# inhabitants, which is the scale of the rural clusters these patches often are
# (Anne Scharf, 2026-12-29).
#
# The dump is tab separated and has no header; the column order is the one
# GeoNames documents at https://download.geonames.org/export/dump/readme.txt.
# Only populated places (feature class P) inside urban_extent are kept, which
# turns an 11 MB zip into a table of a few MB.

get_gazetteer <- function() {
  if (file.exists(gazetteer_file)) {
    say("  already there: ", gazetteer_file)
    return(TRUE)
  }
  dir.create(gaz_dir, recursive = TRUE, showWarnings = FALSE)
  zipf <- file.path(gaz_dir, basename(gaz_url))
  if (!file.exists(zipf)) {
    say("  downloading ", gaz_url)
    ok <- tryCatch({
      old <- options(timeout = timeout_s); on.exit(options(old), add = TRUE)
      utils::download.file(url = gaz_url, destfile = zipf, mode = "wb", quiet = TRUE)
      TRUE
    }, error = function(e) { say("  FAILED: ", conditionMessage(e)); FALSE })
    if (!ok || !file.exists(zipf)) return(FALSE)
  } else {
    say("  archive already downloaded: ", zipf)
  }
  ex <- file.path(tempdir(), "geonames")
  dir.create(ex, recursive = TRUE, showWarnings = FALSE)
  txt <- tryCatch(utils::unzip(zipfile = zipf, exdir = ex), error = function(e) NULL)
  txt <- grep("\\.txt$", txt, value = TRUE)
  if (!length(txt)) { say("  no .txt inside ", zipf); return(FALSE) }
  g <- data.table::fread(file = txt[1], sep = "\t", quote = "", header = FALSE,
                         encoding = "UTF-8", showProgress = FALSE,
                         select = c(2, 5, 6, 7, 8, 9, 15),
                         col.names = c("name", "lat", "lon", "fclass", "fcode",
                                       "country", "population"))
  g <- g[fclass == "P" &
           lon >= urban_extent[1] & lon <= urban_extent[2] &
           lat >= urban_extent[3] & lat <= urban_extent[4]]
  g[, fclass := NULL]
  data.table::setorder(g, -population)
  data.table::fwrite(x = g, file = gazetteer_file)
  say(sprintf("  %d populated places inside the study extent -> %s",
              nrow(g), gazetteer_file))
  TRUE
}

if ("gazetteer" %in% skip) {
  say("")
  say("GeoNames gazetteer: skipped (--skip=gazetteer)")
} else {
  say("")
  say("GeoNames gazetteer (", gaz_cite, "):")
  if (!get_gazetteer())
    # NOT fatal, unlike the water and the GHSL layers: without it the patch bars
    # of 08 and 09 fall back to coordinates, which is what they did before
    # 2026-12-29. Nothing that is measured depends on it.
    say("  the gazetteer is missing - 08 and 09 will label their patches with ",
        "coordinates")
}

#-------------------------------------------------------------------------------
# D. GHSL: download and unzip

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

if ("ghsl" %in% skip) {
  say("")
  say("GHSL: skipped (--skip=ghsl). Done.")
  cat("Log:", log_file, "\n")
  quit(save = "no", status = 0)
}

say("")
say("GHSL ", ghsl_release, ", epoch ", ghsl_epoch, ", region ", region_name)
src <- lapply(products, get_product)
if (anyNA(unlist(src))) {
  say("")
  say("At least one product could not be downloaded (see above).")
  manual_links()
  # non-zero: a driver script has to be able to tell a failed
  # download from a successful one, and 08 and 09 stop outright without these layers
  quit(save = "no", status = 1)
}

#-------------------------------------------------------------------------------
# Target grid: the ~1 km grid of the habitat suitability maps, cut to urban_extent

# grid_template() takes the grid from a suitability map and caches it as a small
# raster (00_settings.R); it used to be read from an Esri class layer, which meant
# carrying 488 MB of land cover to Globus for a geometry.
tmpl <- grid_template(ext = urban_extent)
say("target grid: ", nrow(tmpl), " x ", ncol(tmpl), " cells, extent ",
    paste(round(as.vector(ext(tmpl)), 3), collapse = ", "))

# ---- SMOD: categorical -> nearest neighbour ------------------------------------
say("SMOD:")
smod <- rast(src$smod)
smod <- project(x = smod, y = tmpl, method = "near")
names(smod) <- sprintf("GHS_SMOD_%d", ghsl_epoch)
smod_out <- file.path(ghsl_dir, sprintf("ghsl_smod_%d.tif", ghsl_epoch))
writeRaster(x = smod, filename = smod_out, overwrite = TRUE, datatype = "INT1U")
tab <- freq(x = smod)
say("  classes (cells): ", paste(sprintf("%s=%d", tab$value, tab$count), collapse = ", "))
say("  -> ", smod_out)

# ---- POP: counts -> density -> resample -> counts -------------------------------
say("POP:")
pop <- rast(src$pop)
pop_crop <- crop(x = pop, y = ext(urban_extent) + 1)   # a margin, so edge cells are complete
dens <- pop_crop / cellSize(pop_crop, unit = "km")  # people per km²
dens <- project(x = dens, y = tmpl, method = "average")
pop_t <- dens * cellSize(tmpl, unit = "km")         # back to people per cell
names(pop_t) <- sprintf("GHS_POP_%d", ghsl_epoch)
pop_out <- file.path(ghsl_dir, sprintf("ghsl_pop_%d.tif", ghsl_epoch))
writeRaster(x = pop_t, filename = pop_out, overwrite = TRUE)
# Conservation check. Both totals must be taken over the SAME window: the crop
# above carries a 1 degree margin so that edge cells are complete, and comparing
# that against the margin-free output always reported a loss that was not real.
cmp_ext <- ext(tmpl)
tot_before <- global(x = crop(x = pop, y = cmp_ext), fun = "sum", na.rm = TRUE)[[1]]
tot_after  <- global(x = crop(x = pop_t, y = cmp_ext), fun = "sum", na.rm = TRUE)[[1]]
say(sprintf("  population in the window: %.0f before, %.0f after resampling (%+.2f %%)",
            tot_before, tot_after, 100 * (tot_after / tot_before - 1)))
if (abs(tot_after / tot_before - 1) > 0.01)
  warning("population changed by more than 1 % in the resampling - check the grids")
say("  -> ", pop_out)

say("")
say("Done. 05 reads the water layers (start-pixel eligibility); 08 and 09 read")
say("the GHSL layers through 00_urban_functions.R. The Ramsar polygons are kept")
say("for context and are read by no script in the live chain.")
if (exists("ramsar_failed")) say("NOTE: the Ramsar download failed; everything else is in place.")
cat("Log:", log_file, "\n")
