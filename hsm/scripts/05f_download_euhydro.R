### E4Warning
### Habitat suitability of European birds by month
### 05f - Download EU-Hydro River Network Database (GeoPackage) via the CLMS API
### Authors: Anne K Scharf
###
### Summary:
###   Downloads the pan-European EU-Hydro River Network Database v1.3
###   (EU_hydro_gpkg_eu.zip, ~4 GB, one GeoPackage for all EEA39 basins) through
###   the Copernicus Land Monitoring Service (CLMS) download API, as a
###   "prepackaged file" (https://eea.github.io/clms-api-docs/download.html):
###     1. @search (public)       — find the dataset UID and the file id (@id of
###                                 the downloadable_files item EU_hydro_gpkg_eu.zip)
###     2. @@oauth2-token         — access token from the service key (JWT, RS256)
###     3. @datarequest_post      — request {DatasetID, FileID}; returns a TaskID
###     4. @datarequest_status_get — poll until Status = "Finished_ok"
###     5. DownloadURL            — download the zip (valid 72 h), unzip until the
###                                 .gpkg is found
###   The TaskID is saved to data/env/dist_water/raw/clms_task.json, so a re-run
###   continues with the same request instead of placing a new one.  The CLMS also
###   e-mails you when the package is ready; just re-run the script then.
###
###   Credentials — one-time setup, ~5 min (your own account; the key is a personal
###   password-like file and is never stored in the project folder):
###
###   A. Get an account and log in
###     1. Open https://land.copernicus.eu/ in your browser.
###     2. Click "Register/Login" in the green bar at the top of the page.  You are
###        sent to "EU Login" (the European Commission's login).  Log in, or click
###        "Create an account" there and follow the e-mail confirmation.
###     3. After login you come back to land.copernicus.eu and your name is shown
###        in the green bar at the top.
###
###   B. Create the API token ("service key")
###     4. Click your name in the green bar → your profile page opens.
###     5. In the menu on the left of the profile page, click "API Tokens".
###     6. Click "Create new Token", type any name (e.g. "e4w"), confirm.
###     7. The token is now shown on the page as a block of text that starts with
###        {  and ends with  }  and contains "client_id", "private_key",
###        "token_uri" and "user_id".
###        !! It is shown ONLY THIS ONCE. Do not close the page before step 9. !!
###        (If you lose it: delete it in the token list and create a new one.)
###
###   C. Save the token as a file on the machine where you run this script
###     8. In a terminal on that machine, create a private folder and open an
###        empty file in an editor:
###          mkdir -p ~/.clms
###          nano ~/.clms/service_key.json
###     9. Copy the WHOLE text block from the web page, from the first { to the
###        last }, and paste it into the editor unchanged.  The private key contains
###        many "\n" — leave them exactly as they are, do not add line breaks.
###        Save and close (nano: Ctrl+O, Enter, Ctrl+X).
###    10. Make the file readable only by you:
###          chmod 600 ~/.clms/service_key.json
###    11. Check it (run from the project folder; prints the fields, not the key):
###          Rscript -e 'names(jsonlite::fromJSON("~/.clms/service_key.json"))'
###        must list client_id, private_key, token_uri and user_id.
###
###   Optional: to keep the file elsewhere, add the line
###     CLMS_SERVICE_KEY=/path/to/service_key.json
###   to ~/.Renviron (restart R afterwards).  The script checks the file and says
###   what is wrong if it cannot be used.
###
###   Output: data/env/dist_water/raw/<...>.gpkg — used by 05i_process_env.R section E.
###
###   HPC: No — one 4 GB download; run in your own account (service key).
###
### Run: Rscript hsm/scripts/05f_download_euhydro.R

source("hsm/scripts/00_config.R")

message("=== 05f_download_euhydro.R ===")
message("  EU-Hydro River Network Database (GeoPackage) via the CLMS download API.")
message("  HPC: No — run in your own account (CLMS service key).")

library(httr2)
library(jsonlite)

api_base     <- "https://land.copernicus.eu/api"
dataset_text <- "EU-Hydro River Network Database"   # title of the CLMS dataset
file_wanted  <- "EU_hydro_gpkg_eu.zip"               # pan-European GeoPackage
key_file     <- Sys.getenv(x = "CLMS_SERVICE_KEY", unset = "~/.clms/service_key.json")
raw_dir      <- "hsm/data/env/dist_water/raw"
task_file    <- file.path(raw_dir, "clms_task.json")
poll_min     <- 5      # minutes between status checks
max_wait_h   <- 6      # give up after this many hours; re-run later to continue
keep_zip     <- FALSE  # delete the zip(s) after the .gpkg has been extracted

dir.create(raw_dir, recursive = TRUE, showWarnings = FALSE)

if (length(list.files(path = raw_dir, pattern = "\\.gpkg$", recursive = TRUE)) > 0) {
  message("A .gpkg is already in ", raw_dir, " — nothing to do.")
  quit(save = "no")
}

#-------------------------------------------------------------------------------
# 1. Dataset UID and file id (public search, no token needed)

search_resp <- request(base_url = api_base) |>
  req_url_path_append("@search") |>
  req_url_query(portal_type = "DataSet", SearchableText = dataset_text,
                metadata_fields = "UID", metadata_fields = "downloadable_files",
                b_size = 50, .multi = "explode") |>
  req_headers(Accept = "application/json") |>
  req_retry(max_tries = 5) |>
  req_perform() |>
  resp_body_json()

hit <- Filter(function(it) startsWith(x = it$title, prefix = dataset_text), search_resp$items)
if (length(hit) != 1) stop("Expected one dataset titled '", dataset_text, "', found ", length(hit), ".")
dataset_uid <- hit[[1]]$UID
file_item   <- Filter(function(f) identical(f$file, file_wanted), hit[[1]]$downloadable_files$items)
if (length(file_item) != 1) stop("File '", file_wanted, "' not listed for ", hit[[1]]$title, ".")
file_id <- file_item[[1]]$`@id`
message("  Dataset: ", hit[[1]]$title, " (UID ", dataset_uid, ")")
message("  File:    ", file_wanted, " (", file_item[[1]]$size, ", id ", file_id, ")")

#-------------------------------------------------------------------------------
# 2. Access token from the service key (valid 1 h; a new one is made for every call)

key_file <- path.expand(key_file)
key_help <- "See the steps under 'Credentials' at the top of scripts/05f_download_euhydro.R."
if (!file.exists(key_file))
  stop("CLMS service key not found at ", key_file, ".\n", key_help)

service_key <- tryCatch(fromJSON(txt = key_file), error = function(e)
  stop("Cannot read ", key_file, " as JSON: ", conditionMessage(e), "\n",
       "The file must contain the whole token text from the web page, from the first {\n",
       "to the last }, pasted unchanged (step 9). ", key_help, call. = FALSE))

key_fields <- c("client_id", "private_key", "token_uri", "user_id")
if (!all(key_fields %in% names(service_key)))
  stop(key_file, " lacks the field(s) ",
       paste(setdiff(key_fields, names(service_key)), collapse = ", "),
       " — was only part of the token copied? ", key_help)

if (is.null(tryCatch(openssl::read_key(file = service_key$private_key), error = function(e) NULL)))
  stop("The private_key in ", key_file, " cannot be read. Its \"\\n\" must stay as they\n",
       "were on the web page (no added or removed line breaks). ", key_help)

if (.Platform$OS.type == "unix" && (file.info(key_file)$mode & as.octmode("077")) != 0)
  message("  Note: ", key_file, " is readable by others — run: chmod 600 ", key_file)

message("  Service key: ", key_file, " (user ", service_key$user_id, ")")

# JWT signed with RS256 by openssl (httr2's jwt helpers would need the jose package)
b64url <- function(x) {
  s <- openssl::base64_encode(bin = x, linebreaks = FALSE)
  gsub(pattern = "=+$", replacement = "", x = chartr(old = "+/", new = "-_", x = s))
}

make_grant <- function() {
  now    <- as.integer(Sys.time())
  header <- toJSON(x = list(alg = "RS256", typ = "JWT"), auto_unbox = TRUE)
  claim  <- toJSON(x = list(iss = service_key$client_id, sub = service_key$user_id,
                            aud = service_key$token_uri, iat = now, exp = now + 3600L),
                   auto_unbox = TRUE)
  body   <- paste0(b64url(x = charToRaw(header)), ".", b64url(x = charToRaw(claim)))
  sig    <- openssl::signature_create(data = charToRaw(body), hash = openssl::sha256,
                                      key = openssl::read_key(file = service_key$private_key))
  paste0(body, ".", b64url(x = sig))
}

get_token <- function() {
  resp <- request(base_url = service_key$token_uri) |>
    req_headers(Accept = "application/json") |>
    req_body_form(grant_type = "urn:ietf:params:oauth:grant-type:jwt-bearer",
                  assertion  = make_grant()) |>
    req_retry(max_tries = 5) |>
    req_perform() |>
    resp_body_json()
  resp$access_token
}

api_req <- function(endpoint) {
  request(base_url = api_base) |>
    req_url_path_append(endpoint) |>
    req_headers(Accept = "application/json") |>
    req_auth_bearer_token(token = get_token()) |>
    req_retry(max_tries = 5)
}

#-------------------------------------------------------------------------------
# 3. Request the prepackaged file — or continue with the saved request

task_id <- NULL
if (file.exists(task_file)) {
  saved <- fromJSON(txt = task_file)
  if (identical(saved$file_id, file_id)) {
    task_id <- saved$task_id
    message("  Continuing with saved request, TaskID ", task_id)
  }
}

if (is.null(task_id)) {
  post_resp <- api_req(endpoint = "@datarequest_post") |>
    req_body_json(data = list(Datasets = list(list(DatasetID = dataset_uid,
                                                   FileID    = file_id)))) |>
    req_perform() |>
    resp_body_json()
  task_id <- post_resp$TaskIds[[1]]$TaskID
  if (is.null(task_id)) stop("No TaskID in the response: ", toJSON(x = post_resp, auto_unbox = TRUE))
  write_json(x = list(task_id = task_id, file_id = file_id, requested = format(Sys.time())),
             path = task_file, auto_unbox = TRUE)
  message("  Download requested, TaskID ", task_id, " (saved to ", task_file, ")")
}

#-------------------------------------------------------------------------------
# 4. Wait until the package is ready

t_end <- Sys.time() + max_wait_h * 3600
repeat {
  status <- api_req(endpoint = "@datarequest_status_get") |>
    req_url_query(TaskID = task_id) |>
    req_perform() |>
    resp_body_json()
  message("  ", format(Sys.time(), "%H:%M"), "  status: ", status$Status)

  if (identical(status$Status, "Finished_ok")) break
  if (status$Status %in% c("Finished_nok", "Rejected", "Cancelled")) {
    unlink(task_file)
    stop("Request ", task_id, " ended with status ", status$Status, ": ", status$Message,
         "\nThe saved TaskID was removed; re-run to place a new request.")
  }
  if (Sys.time() > t_end) {
    message("Not ready after ", max_wait_h, " h. Re-run this script later ",
            "(e.g. after the CLMS e-mail); it continues with TaskID ", task_id, ".")
    quit(save = "no")
  }
  Sys.sleep(time = poll_min * 60)
}

#-------------------------------------------------------------------------------
# 5. Download (link valid 72 h) and unzip until the .gpkg is found

zip_f <- file.path(raw_dir, basename(status$DownloadURL))
if (!file.exists(zip_f)) {
  message("  Downloading ", status$DownloadURL, " ...")
  tmp_f <- paste0(zip_f, ".part")
  request(base_url = status$DownloadURL) |>
    req_retry(max_tries = 5) |>
    req_timeout(seconds = 6 * 3600) |>
    req_perform(path = tmp_f)
  file.rename(from = tmp_f, to = zip_f)
}

# the CLMS package can contain the prepackaged zip; both may be > 4 GB (zip64),
# so the system unzip is used when available
unzip_all <- function(zip_path, exdir) {
  if (nzchar(Sys.which("unzip"))) {
    rc <- system2(command = "unzip", args = c("-o", "-q", shQuote(zip_path), "-d", shQuote(exdir)))
    if (rc != 0) stop("unzip failed for ", zip_path)
  } else {
    utils::unzip(zipfile = zip_path, exdir = exdir)
  }
}

done_zips <- character(0)
repeat {
  zips <- setdiff(list.files(path = raw_dir, pattern = "\\.zip$", recursive = TRUE, full.names = TRUE),
                  done_zips)
  if (length(zips) == 0) break
  for (z in zips) {
    message("  Unzipping ", basename(z), " ...")
    unzip_all(zip_path = z, exdir = dirname(z))
    done_zips <- c(done_zips, z)
  }
}

gpkg <- list.files(path = raw_dir, pattern = "\\.gpkg$", recursive = TRUE, full.names = TRUE)
if (length(gpkg) == 0) stop("No .gpkg found after unzipping in ", raw_dir, ".")
if (!keep_zip) unlink(x = done_zips)
unlink(x = task_file)

message("\nDone. GeoPackage(s):\n  ", paste(gpkg, collapse = "\n  "))
message("Next: copy data/env/dist_water/raw/ to the HPC, then 05i_process_env.R (section E computes dist_water.tif)")

################################################################################
