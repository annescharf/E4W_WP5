### E4Warning
### Habitat suitability of European birds by month
### 01 - Study area polygon (Europe)
### Authors: Anne K Scharf, Murat Biricik
###
### Summary:
###   Downloads Natural Earth 1:10 m country borders and clips them to the
###   study extent, excluding countries outside continental Europe.
###   Run once; output is Europe.gpkg (eu_file in 00_config.R).
###
### HPC: No — run once on a workstation.

# Downloads the country borders of Natural Earth (1:10 million, public domain) and keeps
# - the countries of Europe (Natural Earth field CONTINENT == "Europe")
# - without Greenland, Iceland, Belarus, Moldova, Ukraine, Turkey, Cyprus (incl. Northern Cyprus)
# - cut to longitude -10.0 to 31.5 and latitude 35 to 71 (this also removes Svalbard,
#   Jan Mayen and the parts of the Azores, Madeira & the Canaries outside the extent)
#
# Output: Europe.gpkg in the project folder (eu_file in 00_config.R)
#
# Run once: Rscript hsm/scripts/01_study_area.R

source("hsm/scripts/00_config.R")

message("=== 01_study_area.R ===")
message("  Creates Europe.gpkg from Natural Earth 1:10 m country borders.")
message("  Run once on a workstation; output used by 03b, 04, 05, 08, 10 and 11.")
message("  HPC: No")

library(sf)

#-------------------------------------------------------------------------------

# Settings

ne_url <- "https://naciscdn.org/naturalearth/10m/cultural/ne_10m_admin_0_countries.zip"

# xmax = 31.5 intentionally excludes eastern Europe and Turkey: the GBIF download
# polygon extends further east (to ~48°E) but the habitat-suitability model domain
# is restricted to the core EU study area.  Script 04 clips occurrences to this polygon.
extent <- c(xmin = -10.0, xmax = 31.5, ymin = 35, ymax = 71)

# ISO-like codes of Natural Earth (field ADM0_A3)
exclude <- c(GRL = "Greenland",
             ISL = "Iceland",
             BLR = "Belarus",
             MDA = "Moldova",
             UKR = "Ukraine",
             TUR = "Turkey",
             CYP = "Cyprus",
             CYN = "Northern Cyprus")

#-------------------------------------------------------------------------------

# Download

zip_file <- tempfile(fileext = ".zip")
download.file(url = ne_url, destfile = zip_file, mode = "wb")

dir_unzip <- tempfile()
unzip(zipfile = zip_file, exdir = dir_unzip)

countries <- read_sf(dsn = file.path(dir_unzip, "ne_10m_admin_0_countries.shp"))

#-------------------------------------------------------------------------------

# Selection & cutting

eu <- countries[countries$CONTINENT == "Europe" & !(countries$ADM0_A3 %in% names(exclude)), ]
eu <- eu[, c("ADM0_A3", "ADMIN")]
names(eu)[names(eu) == "ADMIN"] <- "country"

# planar cutting along the meridians & parallels of the extent
sf_use_s2(FALSE)
eu <- st_make_valid(eu)
eu <- st_crop(x = eu, y = st_bbox(obj = extent, crs = st_crs(4326)))
eu <- eu[!st_is_empty(eu), ]
sf_use_s2(TRUE)

#-------------------------------------------------------------------------------

# Saving

write_sf(obj = eu, dsn = eu_file, delete_dsn = file.exists(eu_file))

message(nrow(eu), " countries saved to ", eu_file, ":\n", paste(sort(eu$country), collapse = ", "))

unlink(c(zip_file, dir_unzip), recursive = TRUE)

################################################################################
