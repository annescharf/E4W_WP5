### E4Warning
### Spillover
### 03 - Ramsar sites and their wet parts on the ~1 km grid (the starting cells)
### Authors: Anne K Scharf
###
### Summary:
###   Wetlands are defined by the Ramsar sites (wetlands of international importance).
###   A Ramsar site is a designated area and can include dry land (e.g. Doñana's dunes
###   and pine forest, the whole Vascão river valley) and sea, so within each site the
###   wet cells are identified; these wet parts are the starting cells of the
###   dispersal simulation.
###
###   A. Ramsar sites on the grid of the habitat suitability maps (1/120°,
###      EPSG:4326, cropped to the region of 00_settings.R), so the starting cells
###      line up with the maps that weight them:
###        1. polygons cropped to the region, repaired (makeValid), site names
###           converted from Latin-1 to UTF-8
###        2. overlapping / nested sites dissolved; share of every cell covered by a
###           site (terra::rasterize, cover = TRUE)
###        3. cells with cover >= ramsar_min_cover_pct belong to a site (value = cover)
###        4. site id per cell: the site containing the cell centre; for cells whose
###           centre lies outside every site, a site touching the cell
###   B. Wet parts: Ramsar cells whose wet share is >= wet_min_share_pct, with
###        wet_source = "esri"       : sum of the Esri IO LULC shares (HSM 05a) of
###                                    wet_esri_classes (wetland + water) for the year
###        wet_source = "copernicus" : HRL Water and Wetness 2018 share from reserve/
###        wet_source = "proba"      : Copernicus Global Land Service 100 m land
###                                    cover, epoch 2019 (PROBA-V), aggregated to
###                                    1 km by ERGO (Zenodo 10.5281/zenodo.11164943,
###                                    E4COV35), seasonal + permanent water.
###                                    THE DEFAULT since 2026-12-19.
###      "copernicus"                  the CLMS water & wetness shares of
###                                    reserve/copernicus_wetness_1km.R
###                                    (wet_copernicus_layer, default all four water /
###                                    wetness classes). PARKED, never run on real
###                                    CLMS data.
###      Optionally (wet_land_only) only cells touching land, so open sea inside a
###      site is not a starting cell.
###      Why "proba" is the default (check_4): Esri "flooded vegetation" misses the
###      seasonal marshes, so its wet parts at Donana are the coastal/estuary ribbon
###      (a third of those cells partly sea) and not the marismas. "proba" sees the
###      marshes (174 seasonal-only cells inside the Ramsar sites); "esri" stays for
###      the comparison.
###
###   Settings (region, ramsar_*, wet_*): 00_settings.R
###   Input : spillover/data/ramsar/features_published/features_publishedPolygon.shp
###           (Ramsar Sites Information Service, features_published.zip)
###           spillover/data/hsm_maps/{hsm_set}/*_{MM}.tif (grid only, hsm_grid())
###           wet_source "proba"     : spillover/data/ERProbaLLC2019Water/*.tif
###                                    (downloaded by 02, which therefore runs first)
###           wet_source "esri"      : hsm/data/env/landcover_annual_classes/{wetland,water}_{year}.tif
###                                    (outside the spillover data set; the default source is proba)
###           wet_source "copernicus": spillover/results/wetness_shares/{region}/waw_wet_water_2018.tif
###                                    (parked - the scripts are in spillover/scripts/reserve/)
###   Output: spillover/results/layers/{region}/
###             ramsar_cover{c}.tif             cover share of Ramsar cells (INT2U 0–10000)
###             ramsar_site_id.tif              ramsarid of each Ramsar cell (INT4U)
###             ramsar_wet{w}_{tag}.tif         wet share of the wet-part cells (INT2U 0–10000);
###                                             {tag} = proba2019 | esri{year} |
###                                             esri{N}of{M}_{y1}_{y2} (wet_tag())
###             ramsar_wet{w}_{tag}_cells.csv
###                                             starting cells: one row per wet-part cell
###                                             (cell, lon, lat, ramsarid, site name,
###                                             wet share, cell and wet area in km²)
###             ramsar_sites_wet{w}_{tag}.csv
###                                             one row per site in the region: official
###                                             and polygon area, Ramsar cells, wet cells
###                                             and wet area (sites with 0 wet cells have
###                                             no starting cell)
###
### HPC: No for a small region. For the whole of Europe probably yes (dissolving and
###   rasterising ~1000 European site polygons on the full grid); not yet tried.
###
### Run from the project folder (e4w), after 02, which downloads both the Ramsar
### polygons and the PROBA water layers this script reads:
###   Rscript spillover/scripts/03_ramsar_wetlands.R 2020
###   Rscript spillover/scripts/03_ramsar_wetlands.R 2020 --wet=esri   (comparison)
### or set `yr` below and source the script in RStudio.

library(terra)

#-------------------------------------------------------------------------------
# Settings

# the year is the first plain argument (the LAND-COVER year, not the outbreak
# date - that is `date` in the site's entry); --site= and --date= are skipped
args_cl <- grep(pattern = "^--", x = commandArgs(trailingOnly = TRUE),
                value = TRUE, invert = TRUE)
yr <- if (length(args_cl) >= 1) as.integer(args_cl[1]) else 2020L

# region, out_dir, ramsar_*, wet_*, lc_dir, wet_dir, eu_file: 00_settings.R
source(file.path("spillover", "scripts", "00_settings.R"))

#-------------------------------------------------------------------------------
# Checks and template grid

if (!file.exists(ramsar_file)) stop("Ramsar polygons not found: ", ramsar_file)
if (!wet_source %in% c("esri", "copernicus", "proba"))
  stop("wet_source must be \"esri\", \"copernicus\" or \"proba\"; got: ", wet_source)

# The grid comes from the habitat suitability maps (hsm_grid(), 00_settings.R):
# they are what weights the dispersal, so the starting cells must line up with
# them. It is the same 1/120 deg grid as the Esri land-cover layers.
template  <- hsm_grid()
cell_area <- cellSize(x = template, unit = "km")

src_tag <- wet_tag(yr)      # esri2020 | esrimean.. | esri5of7.. | copernicus2018 | proba2019

message("=== 03_ramsar_wetlands.R  year=", yr, "  region=", region_name,
        "  Ramsar cover >= ", ramsar_min_cover_pct, " %  wet (", src_tag, ") >= ",
        wet_min_share_pct, " %  grid from the ", hsm_set, " suitability maps ===")

write_int <- function(r, file, type = "INT2U") {
  writeRaster(x = r, filename = file, overwrite = TRUE, datatype = type, gdal = c("COMPRESS=DEFLATE"))
  message("  saved: ", file)
}

#-------------------------------------------------------------------------------
# A1. Ramsar polygons in the region

v <- vect(x = ramsar_file)
if (!same.crs(x = v, y = template)) v <- project(x = v, y = crs(template))
v <- crop(x = v, y = ext(template))
if (nrow(v) == 0) stop("No Ramsar site in the extent of ", region_name)
v <- makeValid(x = v)
v$officialna <- iconv(x = v$officialna, from = "latin1", to = "UTF-8")
v$country_en <- iconv(x = v$country_en, from = "latin1", to = "UTF-8")
message("  ", nrow(v), " Ramsar polygon(s) of ", length(unique(v$ramsarid)), " site(s) in the region")

#-------------------------------------------------------------------------------
# A2–A3. Cover share (overlaps dissolved) and Ramsar cells

cover  <- rasterize(x = aggregate(x = v), y = template, cover = TRUE, background = 0)
in_ram <- if (ramsar_min_cover_pct > 0) cover >= ramsar_min_cover_pct / 100 else cover > 0
ram    <- ifel(test = in_ram, yes = round(cover * 10000), no = NA)
names(ram) <- sprintf("ramsar_cover%g", ramsar_min_cover_pct)
write_int(r = ram, file = file.path(out_dir, paste0(names(ram), ".tif")))

#-------------------------------------------------------------------------------
# A4. Site id per Ramsar cell

id_centre <- rasterize(x = v, y = template, field = "ramsarid")
id_touch  <- rasterize(x = v, y = template, field = "ramsarid", touches = TRUE)
site_id   <- mask(x = cover(x = id_centre, y = id_touch), mask = ram)
names(site_id) <- "ramsarid"
write_int(r = site_id, file = file.path(out_dir, "ramsar_site_id.tif"), type = "INT4U")

#-------------------------------------------------------------------------------
# B1. Wet share (0–1) on the template grid

if (wet_source == "esri") {
  # The year is not a neutral choice: at Donana the wet cells of the Ramsar site
  # range from 260 (2021) to 361 (2018) over 2017-2023. wet_esri_rule says how
  # the years are combined (00_settings.R).
  esri_year <- function(y) {
    f <- file.path(lc_dir, sprintf("%s_%d.tif", wet_esri_classes, y))
    miss <- f[!file.exists(f)]
    if (length(miss) > 0) stop("Esri share layer(s) not found:\n  ", paste(miss, collapse = "\n  "))
    sum(crop(x = rast(x = f), y = template, snap = "near")) / 10000
  }
  if (wet_esri_rule == "single") {
    wet <- esri_year(yr)
  } else {
    yrs <- wet_esri_years
    st  <- rast(lapply(yrs, esri_year))                 # one layer per year
    names(st) <- paste0("y", yrs)
    if (wet_esri_rule == "mean") {
      wet <- mean(st)
    } else if (wet_esri_rule == "persistence") {
      # wet = the share passes the threshold in at least wet_min_years of the
      # years. The share kept for the cells that qualify is the MEDIAN over the
      # years they were wet, so the start weights (wet km2) stay meaningful and
      # are not dragged down by the dry years that the rule already tolerates.
      thr   <- wet_min_share_pct / 100
      n_wet <- sum(st >= thr)
      med   <- median(ifel(test = st >= thr, yes = st, no = NA), na.rm = TRUE)
      wet   <- ifel(test = n_wet >= wet_min_years, yes = med, no = 0)
      names(n_wet) <- "wet_years"
      write_int(r = n_wet, file = file.path(out_dir,
                sprintf("ramsar_wetyears_%d_%d.tif", min(yrs), max(yrs))), type = "INT1U")
      cat(sprintf("Esri persistence rule: wet in >= %d of %d years (%d-%d)\n",
                  wet_min_years, length(yrs), min(yrs), max(yrs)))
    } else {
      stop("unknown wet_esri_rule '", wet_esri_rule, "'")
    }
  }
} else if (wet_source == "proba") {
  # Copernicus Global Land Service 100 m land cover, epoch 2019 (PROBA-V),
  # aggregated to 1 km by ERGO (Zenodo 10.5281/zenodo.11164943). Percentages
  # 0-100 with 128 as the no-data / sea flag, already on the 1/120 deg grid.
  pf <- c(seasonal  = "erprobavLLC2019pcseaswat1km.tif",
          permanent = "erprobavLLC2019pcpermwat1km.tif")[wet_proba_layers]
  f  <- file.path(proba_raw_dir, pf)
  miss <- f[!file.exists(f)]
  if (length(miss) > 0) stop("PROBA layer(s) not found:\n  ", paste(miss, collapse = "\n  "),
                             "\n  (run 02_download_layers.R, which fetches them into ", proba_raw_dir, ")")
  pr <- rast(lapply(f, function(x) {
    r <- crop(x = rast(x = x), y = template, snap = "near")
    ifel(test = r == 128, yes = NA, no = r) / 100          # 128 = no data / sea
  }))
  wet <- sum(pr, na.rm = TRUE)
  wet <- ifel(test = wet > 1, yes = 1, no = wet)           # seasonal + permanent can overlap
  cat("PROBA water layers used: ", paste(wet_proba_layers, collapse = " + "), "\n", sep = "")
} else {
  wet_file <- file.path(wet_dir, sprintf("%s_2018.tif", wet_copernicus_layer))
  if (!file.exists(wet_file))
    stop("Copernicus wetness share not found: ", wet_file, " — run reserve/copernicus_download.R and reserve/copernicus_wetness_1km.R first.")
  wet <- crop(x = rast(x = wet_file), y = template, snap = "near") / 10000
}
if (!compareGeom(x = wet, y = template, stopOnError = FALSE))
  stop("the wet share layer is not on the grid of the suitability maps")

# B2. land only (cells touching a country polygon)
if (wet_land_only) {
  eu   <- vect(x = eu_file)
  if (!same.crs(x = eu, y = template)) eu <- project(x = eu, y = crs(template))
  land <- rasterize(x = crop(x = eu, y = ext(template)), y = template, touches = TRUE)
  wet  <- mask(x = wet, mask = land)
}

# B3. wet parts of the Ramsar sites
wet_part <- ifel(test = !is.na(ram) & wet >= wet_min_share_pct / 100, yes = round(wet * 10000), no = NA)
wet_name <- sprintf("ramsar_wet%g_%s", wet_min_share_pct, src_tag)
names(wet_part) <- wet_name
write_int(r = wet_part, file = file.path(out_dir, paste0(wet_name, ".tif")))

#-------------------------------------------------------------------------------
# Starting cells (one row per wet-part cell)

cells <- cells(x = wet_part)                 # cells with a value
xy    <- xyFromCell(object = template, cell = cells)
start <- data.frame(cell          = cells,
                    lon           = xy[, 1],
                    lat           = xy[, 2],
                    ramsarid      = site_id[cells][, 1],
                    wet_share_pct = wet_part[cells][, 1] / 100,
                    cell_km2      = cell_area[cells][, 1])
start$wet_km2 <- start$cell_km2 * start$wet_share_pct / 100
names_tab     <- unique(data.frame(ramsarid = v$ramsarid, site = v$officialna))
start         <- merge(x = start, y = names_tab[!duplicated(names_tab$ramsarid), ],
                       by = "ramsarid", all.x = TRUE, sort = FALSE)
start         <- start[order(start$ramsarid, start$cell),
                       c("cell", "lon", "lat", "ramsarid", "site", "wet_share_pct", "cell_km2", "wet_km2")]
out_cells <- file.path(out_dir, paste0(wet_name, "_cells.csv"))
write.csv(x = start, file = out_cells, row.names = FALSE)
message("  saved: ", out_cells)

#-------------------------------------------------------------------------------
# Site table

v$polygon_km2 <- expanse(x = v, unit = "km")
# NOT `sites`: that is the settings list of report sites from 00_settings.R, and
# overwriting it here would silently replace it for anything added below this line
site_tab <- aggregate(x = data.frame(polygon_km2 = v$polygon_km2),
                   by = list(ramsarid = v$ramsarid, name = v$officialna, iso3 = v$iso3,
                             country = v$country_en, area_official_ha = v$area_off),
                   FUN = sum)

ram_tab <- data.frame(ramsarid = site_id[cells(x = site_id)][, 1],
                      km2      = cell_area[cells(x = site_id)][, 1])
ram_tab <- aggregate(x = list(ramsar_km2 = ram_tab$km2, ramsar_cells = rep(1L, nrow(ram_tab))),
                     by = list(ramsarid = ram_tab$ramsarid), FUN = sum)
wet_tab <- if (nrow(start) > 0) {
  aggregate(x = list(wet_cells = rep(1L, nrow(start)), wet_km2 = start$wet_km2),
            by = list(ramsarid = start$ramsarid), FUN = sum)
} else {
  data.frame(ramsarid = integer(0), wet_cells = integer(0), wet_km2 = numeric(0))
}

site_tab <- merge(x = merge(x = site_tab, y = ram_tab, by = "ramsarid", all.x = TRUE),
                  y = wet_tab, by = "ramsarid", all.x = TRUE)
for (cl in c("ramsar_cells", "ramsar_km2", "wet_cells", "wet_km2"))
  site_tab[[cl]][is.na(site_tab[[cl]])] <- 0
site_tab <- site_tab[order(-site_tab$polygon_km2), ]
out_sites <- file.path(out_dir, sprintf("ramsar_sites_wet%g_%s.csv", wet_min_share_pct, src_tag))
write.csv(x = site_tab, file = out_sites, row.names = FALSE)
message("  saved: ", out_sites)

message(sprintf("  Ramsar cells: %d (%.0f km²); wet-part (starting) cells: %d (%.0f km² of wet area)",
                sum(site_tab$ramsar_cells), sum(site_tab$ramsar_km2), nrow(start), sum(start$wet_km2)))
message(sprintf("  sites without Ramsar cell: %d; sites without wet cell (no starting cell): %d of %d",
                sum(site_tab$ramsar_cells == 0), sum(site_tab$wet_cells == 0), nrow(site_tab)))
print(transform(site_tab[, c("ramsarid", "name", "iso3", "polygon_km2", "ramsar_cells", "wet_cells", "wet_km2")],
                polygon_km2 = round(polygon_km2, 1), wet_km2 = round(wet_km2, 1)),
      row.names = FALSE)
message("Done.")

################################################################################
