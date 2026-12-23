### E4Warning
### Spillover
### Download Copernicus (CLMS) wetness / wetland layers for the region
### Authors: Anne K Scharf
###
### PARKED (2026-12-20): not part of the spillover pipeline, and no longer a
### numbered step - the step numbers it was written with (it was "03", and the
### script below "02") belong to live scripts since the renumbering of
### 2026-12-21 and have been removed here to avoid the collision. The wet parts are
### built from PROBA/CGLS instead (wet_source "proba", see README.md), which
### needs no CLMS portal. Kept here in case the HRL Water & Wetness layers are
### wanted later; run it from the project folder as before.
###
### Summary:
###   Never run against the live portal (it was down on 2026-12-15). To revive this
###   route: create a CLMS service key, run this script and then
###   reserve/copernicus_wetness_1km.R, set wet_source = "copernicus" and run 03
###   (03_ramsar_wetlands.R is what reads the wet source), and compare the result
###   with the PROBA wet parts using check_4_compare_wet_sources.R.
###
###   Downloads through the CLMS API, clipped to the bounding box of the region of
###   00_settings.R:
###     - HRL Water and Wetness 2018 (10 m): permanent / temporary water and
###       permanent / temporary wetness (wetness = soil or vegetation wet for part
###       of the year, which is what seasonal marshes are)
###     - CORINE Land Cover 2018 (100 m raster): wetland classes 411 inland marshes,
###       412 peat bogs, 421 salt marshes, 422 salines, 423 intertidal flats
###   The API needs a personal CLMS service key (EU Login account, free):
###     1. log in at https://land.copernicus.eu  (top right, EU Login)
###     2. profile -> "API tokens" -> create a token; save the JSON it shows ONCE
###        to the file given in `clms_key_file` (outside the project folder)
###   Without a key file the script prints the manual download links instead.
###   Steps per dataset: find the dataset and its download option in the CLMS
###   catalogue (@search, by title) -> request a clip of the bounding box
###   (@datarequest_post) -> poll the task (@datarequest_status_get) -> download
###   and unzip. CLMS also emails when a request is ready (links valid ~72 h).
###   For the whole of Europe use the pre-packaged files of the portal instead
###   (the API refuses full-dataset requests); links are printed by the script.
###
###   NOT YET TESTED against the live service. API details follow the CLMS API
###   documentation (https://eea.github.io/clms-api-docs/); unverified points are
###   marked "CHECK" below. The script writes a log file, so problems can be
###   reported without copying from the console.
###
###   Output: spillover/data/clms/{region}/{dataset}/   (unzipped CLMS files)
###           spillover/data/clms/{region}/clms_download_log.txt
###
### HPC: No for a small region (Doñana). For the whole of Europe the CLMS layers are
###   large (HRL WAW 10 m: tens of GB): download the pre-packaged files manually to
###   the HPC.
###
### Run from the project folder (e4w):
###   Rscript spillover/scripts/reserve/copernicus_download.R

library(httr2)
library(jsonlite)
library(openssl)

#-------------------------------------------------------------------------------
# Settings

# region, region_name and clms_dir: 00_settings.R
source(file.path("spillover", "scripts", "00_settings.R"))

# personal CLMS service key (JSON from the portal); keep it outside the project
clms_key_file <- Sys.getenv("CLMS_KEY_FILE", unset = "~/.config/clms/service_key.json")

clms_api <- "https://land.copernicus.eu/api"

# datasets: regular expressions matched against the catalogue title and against the
# name of the download option (CHECK: titles as listed in the CLMS catalogue)
clms_datasets <- list(
  hrl_waw_2018 = list(title = "Water and Wetness 2018",          option = "10 ?m",
                      manual = "https://land.copernicus.eu/en/products/high-resolution-layer-water-and-wetness"),
  clc_2018     = list(title = "CORINE Land Cover 2018.*raster",  option = "100 ?m",
                      manual = "https://land.copernicus.eu/en/products/corine-land-cover/clc2018")
)
clms_format   <- "Geotiff"
clms_crs      <- "EPSG:3035"     # native CRS of both products; reprojected later
poll_every_s  <- 60
poll_max_h    <- 12

log_file <- file.path(clms_dir, "clms_download_log.txt")

#-------------------------------------------------------------------------------
# Logging (console and file)

dir.create(path = clms_dir, recursive = TRUE, showWarnings = FALSE)
cat("", file = log_file)
logm <- function(...) {
  txt <- paste0(format(Sys.time(), "%H:%M:%S "), ...)
  message(txt)
  cat(txt, "\n", sep = "", file = log_file, append = TRUE)
}

logm("=== copernicus_download.R  region=", region_name, " ===")

#-------------------------------------------------------------------------------
# Bounding box of the region (lon/lat)

reg <- get_region()
if (is.null(reg)) {
  bbox <- NULL
  logm("region = NULL (whole Europe): the CLMS API does not serve full datasets.")
} else {
  e    <- terra::ext(terra::project(x = reg, y = "EPSG:4326"))
  bbox <- setNames(unname(c(e$xmin, e$ymin, e$xmax, e$ymax)), c("xmin", "ymin", "xmax", "ymax"))
  logm("bounding box (lon/lat): ", paste(names(bbox), signif(bbox, 7), collapse = ", "))
}

#-------------------------------------------------------------------------------
# CLMS helpers

b64url <- function(x) {
  if (is.character(x)) x <- charToRaw(x)
  gsub(pattern = "=+$", replacement = "", x = chartr(old = "+/", new = "-_", x = base64_encode(x)))
}

# access token from the service key: JWT (RS256) signed with the key, exchanged at token_uri
clms_token <- function(key_file) {
  key <- fromJSON(txt = key_file)
  now <- as.integer(Sys.time())
  hdr <- b64url(toJSON(list(alg = "RS256", typ = "JWT"), auto_unbox = TRUE))
  clm <- b64url(toJSON(list(iss = key$client_id, sub = key$user_id, aud = key$token_uri,
                            iat = now, exp = now + 3600L), auto_unbox = TRUE))
  sig <- signature_create(data = charToRaw(paste0(hdr, ".", clm)), hash = sha256,
                          key = read_key(file = textConnection(key$private_key)))
  jwt <- paste0(hdr, ".", clm, ".", b64url(sig))

  resp <- request(key$token_uri) |>
    req_headers(Accept = "application/json") |>
    req_body_form(grant_type = "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion = jwt) |>
    req_perform()
  resp_body_json(resp)$access_token
}

clms_get <- function(path, query = list(), token = NULL) {
  req <- request(paste0(clms_api, "/", path)) |>
    req_headers(Accept = "application/json") |>
    req_url_query(!!!query, .multi = "explode") |>
    req_retry(max_tries = 3)
  if (!is.null(token)) req <- req_auth_bearer_token(req, token = token)
  resp_body_json(req_perform(req))
}

# dataset UID and download-option id, matched by title / option name
clms_find <- function(ds) {
  res <- clms_get(path = "@search",
                  query = list(portal_type = "DataSet", SearchableText = gsub("\\.\\*.*$", "", ds$title),
                               b_size = 100,
                               metadata_fields = c("UID", "dataset_download_information")))
  hits <- Filter(function(it) grepl(pattern = ds$title, x = it$title, ignore.case = TRUE), res$items)
  logm("  catalogue matches for '", ds$title, "': ",
       if (length(hits) == 0) "none" else paste(vapply(hits, `[[`, "", "title"), collapse = " | "))
  if (length(hits) != 1) return(NULL)
  opts <- hits[[1]]$dataset_download_information$items
  logm("  download options: ", paste(vapply(opts, function(o) paste0(o$name, " [", o$`@id`, "]"), ""),
                                     collapse = " | "))
  opt <- Filter(function(o) grepl(pattern = ds$option, x = o$name, ignore.case = TRUE), opts)
  if (length(opt) != 1) return(NULL)
  list(uid = hits[[1]]$UID, option_id = opt[[1]]$`@id`)
}

clms_request <- function(ids, bbox, token) {
  # CHECK: the docs describe BoundingBox as [N, E, S, W] but their example reads as
  # [W, N, E, S] (lon first). The example order is used here; the downloaded extent
  # is compared with the region afterwards.
  body <- list(Datasets = list(list(
    DatasetID                    = ids$uid,
    DatasetDownloadInformationID = ids$option_id,
    BoundingBox                  = unname(c(bbox["xmin"], bbox["ymax"], bbox["xmax"], bbox["ymin"])),
    OutputFormat                 = clms_format,
    OutputGCS                    = clms_crs
  )))
  resp <- request(paste0(clms_api, "/@datarequest_post")) |>
    req_headers(Accept = "application/json") |>
    req_auth_bearer_token(token = token) |>
    req_body_json(data = body, auto_unbox = TRUE) |>
    req_error(is_error = function(r) FALSE) |>
    req_perform()
  out <- resp_body_json(resp)
  if (resp_status(resp) >= 300 || length(out$TaskIds) == 0)
    stop("request refused (HTTP ", resp_status(resp), "): ", toJSON(out, auto_unbox = TRUE))
  out$TaskIds[[1]]$TaskID
}

# CHECK: status endpoint, status values and the name of the download field
clms_wait <- function(task_id, key_file) {
  t_end <- Sys.time() + poll_max_h * 3600
  repeat {
    token <- clms_token(key_file = key_file)      # tokens last 1 h; renew each poll
    st    <- clms_get(path = "@datarequest_status_get", query = list(TaskID = task_id), token = token)
    if (!is.null(st$Status) && grepl("^Finished_ok$", st$Status)) return(st$DownloadURL)
    if (!is.null(st$Status) && grepl("nok|Cancel|Rejected", st$Status, ignore.case = TRUE))
      stop("task ", task_id, " ended with status ", st$Status)
    if (Sys.time() > t_end) stop("task ", task_id, " not finished after ", poll_max_h, " h")
    logm("    task ", task_id, ": ", if (is.null(st$Status)) toJSON(st, auto_unbox = TRUE) else st$Status,
         " — waiting ", poll_every_s, " s")
    Sys.sleep(poll_every_s)
  }
}

#-------------------------------------------------------------------------------
# CLMS download

have_key <- file.exists(path.expand(clms_key_file))

if (is.null(bbox) || !have_key) {
  if (!have_key) logm("No CLMS service key at ", clms_key_file, " — manual download:")
  for (nm in names(clms_datasets))
    logm("  ", nm, ": ", clms_datasets[[nm]]$manual,
         "\n           -> unzip into ", file.path(clms_dir, nm))
} else {
  key_file <- path.expand(clms_key_file)
  for (nm in names(clms_datasets)) {
    ds     <- clms_datasets[[nm]]
    ds_dir <- file.path(clms_dir, nm)
    if (length(list.files(path = ds_dir, pattern = "\\.tif$", recursive = TRUE)) > 0) {
      logm(nm, ": already downloaded in ", ds_dir, " — skipped")
      next
    }
    logm(nm, ":")
    ok <- tryCatch({
      ids <- clms_find(ds = ds)
      if (is.null(ids)) stop("dataset or download option not found uniquely — adjust `clms_datasets` ",
                             "(matches are listed above)")
      task <- clms_request(ids = ids, bbox = bbox, token = clms_token(key_file = key_file))
      logm("  task ", task, " submitted")
      url  <- clms_wait(task_id = task, key_file = key_file)

      dir.create(path = ds_dir, recursive = TRUE, showWarnings = FALSE)
      zip_file <- file.path(ds_dir, paste0(nm, ".zip"))
      request(url) |> req_timeout(seconds = 6 * 3600) |> req_perform(path = zip_file)
      unzip(zipfile = zip_file, exdir = ds_dir)
      # nested zips (CLMS packs each file in its own zip)
      for (z in setdiff(list.files(path = ds_dir, pattern = "\\.zip$", recursive = TRUE, full.names = TRUE),
                        zip_file))
        unzip(zipfile = z, exdir = dirname(z))
      tifs <- list.files(path = ds_dir, pattern = "\\.tif$", recursive = TRUE, full.names = TRUE)
      logm("  downloaded: ", length(tifs), " GeoTIFF(s) in ", ds_dir)

      # extent check (catches a wrong BoundingBox order)
      if (length(tifs) > 0) {
        r_ext <- terra::ext(terra::project(x = terra::as.polygons(terra::ext(terra::rast(tifs[1])),
                                                                   crs = terra::crs(terra::rast(tifs[1]))),
                                           y = "EPSG:4326"))
        logm("  extent of ", basename(tifs[1]), " (lon/lat): ",
             paste(signif(c(r_ext$xmin, r_ext$ymin, r_ext$xmax, r_ext$ymax), 6), collapse = ", "))
        if (r_ext$xmax < bbox["xmin"] || r_ext$xmin > bbox["xmax"] ||
            r_ext$ymax < bbox["ymin"] || r_ext$ymin > bbox["ymax"])
          logm("  WARNING: downloaded extent does not overlap the region — BoundingBox order is ",
               "probably wrong (see CHECK in clms_request)")
      }
      TRUE
    }, error = function(err) {
      logm("  FAILED: ", conditionMessage(err))
      logm("  manual download: ", ds$manual, "\n           -> unzip into ", ds_dir)
      FALSE
    })
  }
}

logm("Done. Log: ", log_file)

################################################################################
