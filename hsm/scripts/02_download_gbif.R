### E4Warning
### Habitat suitability of European birds by month
### 02 - Bird observations from GBIF: download & split into one file per species
### Authors: Anne K Scharf, Murat Biricik
### Based on scripts_old/01.gbif_download_e4w.R
###
### Summary:
###   Submits a GBIF occurrence download for all Aves within the European polygon
###   for years_window, waits for it, and splits the result into one .rds per species.
###   Requires GBIF credentials in ~/.Renviron (GBIF_USER, GBIF_PWD, GBIF_EMAIL).
###
### HPC: No — must be run in the user's own account (GBIF credentials required).
###
# Run this in your own account: it needs GBIF credentials in ~/.Renviron
#   GBIF_USER="..."
#   GBIF_PWD="..."
#   GBIF_EMAIL="..."
# (usethis::edit_r_environ() opens the file to add them)
#
# The download covers years_window (the last 10 complete years, see 00_config.R).
# Output: one .rds per species in data/gbif_occurrence_data_per_species_eu_<first>_<last>/
# Afterwards set dir_occ_raw in 00_config.R to that folder.
#
# If the script is interrupted after the download was submitted, set resume_key
# to the key that was printed / saved to gbif_download/download_key.txt and re-run.

source("hsm/scripts/00_config.R")

message("=== 02_download_gbif.R ===")
message("  Submits GBIF download for all Aves in Europe for years_window,")
message("  waits, and saves one .rds per species into a dated folder.")
message("  Run in your own account (GBIF credentials required).")
message("  HPC: No")

library(rgbif)
library(readr)
library(data.table)

#-------------------------------------------------------------------------------

# Resume an interrupted download (leave NULL to start a new one)
resume_key <- "0038166-260928105237408" # NULL   # e.g. "0012345-230828120925497" # can be found in download_key.txt

#-------------------------------------------------------------------------------

# Check credentials before hitting the API
creds <- c(GBIF_USER  = Sys.getenv("GBIF_USER"),
           GBIF_PWD   = Sys.getenv("GBIF_PWD"),
           GBIF_EMAIL = Sys.getenv("GBIF_EMAIL"))
if (any(creds == "")) {
  stop("GBIF credentials missing in ~/.Renviron. ",
       "Run usethis::edit_r_environ() and add GBIF_USER, GBIF_PWD, GBIF_EMAIL.")
}

#-------------------------------------------------------------------------------

# Download

# hand-drawn polygon around Europe incl. Turkey
# (records are cut to the study-area polygon in script 03)
download_area <- "POLYGON((-26.01051 33.20471,-25.27652 33.20471,47.9298 32.46067,48.89006 71.94297,-25.27652 71.22729,-26.01051 71.22729,-26.01051 33.20471))"

dir_download <- "hsm/data/gbif_download"
dir.create(dir_download, showWarnings = FALSE)
key_file <- file.path(dir_download, "download_key.txt")

if (!is.null(resume_key)) {
  occ_d <- as.download(resume_key)
  message("Resuming existing download: ", resume_key)
} else {
  occ_d <- occ_download(
    pred(key = "hasGeospatialIssue", value = FALSE),
    pred(key = "hasCoordinate",      value = TRUE),
    pred(key = "occurrenceStatus",   value = "PRESENT"),
    pred_and(pred_gte(key = "year", value = min(years_window)),
             pred_lte(key = "year", value = max(years_window))),
    pred_within(value = download_area),
    pred(key = "taxonKey",                       value = 212),   # class Aves
    pred_lte(key = "coordinateUncertaintyInMeters", value = 100),
    format = "SIMPLE_CSV"
  )
  writeLines(text = as.character(occ_d), con = key_file)
  message("Download submitted.  Key: ", as.character(occ_d),
          "\nSaved to ", key_file, " — set resume_key to this value if the script is interrupted.")
}

# wait until GBIF has prepared the archive (can take hours)
occ_download_wait(x = occ_d)

dwn <- occ_download_get(key = occ_d, path = dir_download, overwrite=T)

writeLines(text = gbif_citation(x = dwn)$download,
           con  = file.path(dir_download, "gbif_citation.txt"))

#-------------------------------------------------------------------------------

# Split into one file per species

all_files <- unzip(zipfile = dwn, exdir = dir_download)
csv_file  <- all_files[grepl(pattern = "\\.csv$", x = all_files)]
if (length(csv_file) != 1) {
  stop("Expected exactly one CSV after unzipping; found ", length(csv_file), ".")
}

cols_keep <- c("gbifID", "datasetKey", "species", "infraspecificEpithet", "taxonRank",
               "decimalLatitude", "decimalLongitude", "coordinateUncertaintyInMeters",
               "eventDate", "day", "month", "year", "basisOfRecord", "issue")

# the table is too large for memory: read in chunks and append to per-species TSVs
dir_tmp <- file.path(dir_download, "per_species_tsv")
dir.create(dir_tmp, showWarnings = FALSE)

n_records <- 0L

split_chunk <- function(chunk, pos) {
  chunk <- as.data.frame(chunk)
  chunk <- chunk[!is.na(chunk$species) & nzchar(chunk$species), cols_keep]
  n_records <<- n_records + nrow(chunk)
  for (grp in split(chunk, chunk$species)) {
    fwrite(x         = grp,
           file      = file.path(dir_tmp, paste0(sp_file(grp$species[1]), ".tsv")),
           sep       = "\t",
           append    = TRUE,
           col.names = FALSE)
  }
  message(format(Sys.time(), "%H:%M:%S"), "  processed chunk at row ", pos,
          "  (", n_records, " species records so far)")
}

read_tsv_chunked(
  file       = csv_file,
  callback   = SideEffectChunkCallback$new(split_chunk),
  chunk_size = 1e6,
  col_types  = do.call(cols_only, setNames(as.list(rep("c", length(cols_keep))), cols_keep)),
  quote      = "",
  na         = ""
)

message("All chunks processed. Total species records: ", n_records)

# convert per-species TSVs to RDS
dir_out   <- sprintf("hsm/data/gbif_occurrence_data_per_species_eu_%d_%d",
                     min(years_window), max(years_window))
dir.create(dir_out, showWarnings = FALSE)

tsv_files <- list.files(path = dir_tmp, pattern = "\\.tsv$", full.names = TRUE)
message("Converting ", length(tsv_files), " species TSVs to RDS ...")

for (f in tsv_files) {
  d <- fread(file = f, sep = "\t", header = FALSE, col.names = cols_keep,
             colClasses = "character", quote = "", na.strings = "")
  d <- as.data.frame(d)
  for (col in c("decimalLatitude", "decimalLongitude", "coordinateUncertaintyInMeters")) {
    d[[col]] <- as.numeric(d[[col]])
  }
  for (col in c("day", "month", "year")) {
    d[[col]] <- as.integer(d[[col]])
  }
  saveRDS(object = d,
          file   = file.path(dir_out,
                             sub(pattern = "\\.tsv$", replacement = ".rds", x = basename(f))))
}

unlink(x = dir_tmp, recursive = TRUE)

message("Done. ", length(tsv_files), " species written to '", dir_out, "'.")
message("Set dir_occ_raw <- \"", dir_out, "\" in scripts/00_config.R")

################################################################################
