### E4Warning
### Spillover
### CHECK 4 - Compare the wet-part definitions: Esri years vs PROBA/CGLS seasonal
###            water (not part of the pipeline: the evidence behind wet_source)
### Authors: Anne K Scharf
###
### NOT A PIPELINE STEP. Nothing downstream reads what it writes; it is run when
### you want to look at or describe the layers, not to produce a result. The
### pipeline is 01, 02 -> 03 -> 04 -> 05, 06 -> 07 -> 08 -> 09 -> 10 -> 11 -> 12
### -> 13 (README.md).
###
### Summary:
###   The wet parts of the Ramsar sites are the STARTING CELLS of the whole
###   dispersal model, so which layer defines them is not a detail. Three
###   definitions are available (wet_source / wet_esri_rule in 00_settings.R):
###
###     esri{YEAR}             Esri IO LULC water + wetland share of one year
###     esri{N}of{M}_{y1}_{y2} the same, but a cell counts as wet only if it
###                            passed the threshold in at least N of M years
###     proba2019              Copernicus Global Land Service 100 m land cover,
###                            epoch 2019 (PROBA-V), aggregated to 1 km by ERGO
###                            (Zenodo 10.5281/zenodo.11164943): SEASONAL and
###                            permanent water as separate percentages
###
###   Why it matters: Esri's "flooded vegetation" class misses seasonal marshes,
###   which is why the wet parts of Donana came out as coast and estuary rather
###   than the marismas. PROBA/CGLS has a seasonal-water percentage, so it can
###   see them. The Esri persistence rule fixes a different problem - the
###   arbitrariness of the year (Donana: 260 wet cells in 2021, 361 in 2018).
###
###   This script compares the layers that 03 has written for the region: how
###   many cells each gives, how much they overlap (Jaccard), which cells only
###   one of them has, and where those sit. It decides nothing; it is the
###   evidence for choosing wet_source.
###
###   Input : spillover/results/layers/{region}/ramsar_wet{pct}_{tag}.tif (03, one
###           run per source: Rscript ...03_ramsar_wetlands.R YEAR --wet=proba)
###           spillover/results/layers/{region}/ramsar_wetyears_{y1}_{y2}.tif (03,
###           persistence rule) and the raw PROBA layers, for the seasonal split
###   Output: spillover/results/layers/{region}/compare_wet_sources.csv  (per source)
###           spillover/results/layers/{region}/compare_wet_sources_pairs.csv (overlap)
###           spillover/results/layers/{region}/plots/compare_wet_sources.png
###
### HPC: No. Seconds for one region.
###
### Run from the project folder (e4w), after 03 has run for each source:
###   Rscript spillover/scripts/check_4_compare_wet_sources.R 2020 --site=Donana

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
  library(terra)
  library(tidyterra)
})

# the year is the first plain argument (the LAND-COVER year, not the outbreak
# date - that is `date` in the site's entry); --site= and --date= are skipped
args_cl <- grep(pattern = "^--", x = commandArgs(trailingOnly = TRUE),
                value = TRUE, invert = TRUE)
yr <- if (length(args_cl) >= 1) as.integer(args_cl[1]) else 2020L

# out_dir, plot_dir, wet_min_share_pct, proba_raw_dir, eu_file: 00_settings.R
source(file.path("spillover", "scripts", "00_settings.R"))

dir.create(path = plot_dir, recursive = TRUE, showWarnings = FALSE)

# ---- the layers 03 has written -------------------------------------------------
pat   <- sprintf("^ramsar_wet%g_(.+)\\.tif$", wet_min_share_pct)
files <- list.files(path = out_dir, pattern = pat, full.names = TRUE)
if (length(files) < 2)
  stop("fewer than two wet layers in ", out_dir,
       " - run 03 once per source, e.g. --wet=esri and --wet=proba")
tags  <- sub(pattern = pat, replacement = "\\1", x = basename(files))
names(files) <- tags
cat("comparing: ", paste(tags, collapse = ", "), "\n", sep = "")

lay  <- lapply(files, rast)
tmpl <- lay[[1]]
for (i in seq_along(lay))
  if (!compareGeom(x = lay[[i]], y = tmpl, stopOnError = FALSE))
    stop("layer ", tags[i], " is not on the same grid as ", tags[1])

ram   <- rast(file.path(out_dir, sprintf("ramsar_cover%s.tif", ramsar_min_cover_pct)))
sid   <- rast(file.path(out_dir, "ramsar_site_id.tif"))
area  <- cellSize(x = tmpl, unit = "km")
in_ram <- !is.na(values(ram, mat = FALSE))
a_v    <- values(area, mat = FALSE)

# presence/absence and share per source
pres <- lapply(lay, function(r) !is.na(values(r, mat = FALSE)))
shr  <- lapply(lay, function(r) values(r, mat = FALSE) / 10000)

# ---- per source ----------------------------------------------------------------
per <- rbindlist(lapply(tags, function(tg) {
  p <- pres[[tg]]
  data.table(tag = tg, wet_cells = sum(p),
             wet_km2 = sum(a_v[p] * shr[[tg]][p], na.rm = TRUE),
             mean_share_pct = 100 * mean(shr[[tg]][p], na.rm = TRUE),
             share_of_ramsar_cells = sum(p) / sum(in_ram))
}))
fwrite(per, file.path(out_dir, "compare_wet_sources.csv"))
print(per)

# ---- pairwise overlap ------------------------------------------------------------
prs <- rbindlist(lapply(seq_along(tags), function(i) {
  rbindlist(lapply(seq_along(tags), function(j) {
    if (j <= i) return(NULL)
    a <- pres[[i]]; b <- pres[[j]]
    data.table(tag_a = tags[i], tag_b = tags[j],
               both = sum(a & b), only_a = sum(a & !b), only_b = sum(b & !a),
               jaccard = sum(a & b) / sum(a | b))
  }))
}))
fwrite(prs, file.path(out_dir, "compare_wet_sources_pairs.csv"))
print(prs)

# ---- what PROBA adds: seasonal water ----------------------------------------------
# The question Esri cannot answer: how much of the wet area is SEASONAL? If the
# seasonal-only cells sit inland, they are the marshes that Esri misses.
seas <- NULL
sf <- file.path(proba_raw_dir, c(seasonal = "erprobavLLC2019pcseaswat1km.tif",
                                 permanent = "erprobavLLC2019pcpermwat1km.tif"))
if (all(file.exists(sf))) {
  pr <- lapply(sf, function(f) {
    r <- crop(x = rast(x = f), y = tmpl, snap = "near")
    # same guard as in 03: a site whose extent runs past the PROBA tiles would
    # otherwise give a different cell count and recycle silently through every
    # count below
    if (!compareGeom(x = r, y = tmpl, stopOnError = FALSE))
      stop("the PROBA layer does not land on the template grid after cropping: ", f)
    ifel(test = r == 128, yes = NA, no = r)               # 128 = no data / sea
  })
  sv <- values(pr[[1]], mat = FALSE); pv <- values(pr[[2]], mat = FALSE)
  thr <- wet_min_share_pct
  # the same land mask 03 applies, so the start-cell count below is 03's and not
  # a near-miss of it
  land_v <- if (wet_land_only) {
    eu <- vect(x = eu_file)
    if (!same.crs(x = eu, y = tmpl)) eu <- project(x = eu, y = crs(tmpl))
    !is.na(values(rasterize(x = crop(x = eu, y = ext(tmpl)), y = tmpl, touches = TRUE),
                  mat = FALSE))
  } else rep(TRUE, ncell(tmpl))
  # TWO counts, because they answer different questions and only one of them is
  # about start cells. The per-layer decomposition (each layer thresholded on its
  # own) says what seasonal water adds as a LAYER. 03's rule is different: it sums
  # seasonal + permanent, caps at 100 %, thresholds the SUM and then drops cells
  # that touch no land polygon - so "seasonal-only" cells that are really start
  # cells is the second number. At Donana they are 174 and 170; quote the second
  # whenever the claim is about start cells - at a site where a cell is 6 % + 6 %
  # the two rules disagree outright.
  wet_sum <- pmin(rowSums(cbind(sv, pv), na.rm = TRUE) / 100, 1)
  in_wet  <- in_ram & wet_sum >= thr / 100 & land_v
  seas <- data.table(
    ramsar_cells          = sum(in_ram),
    seasonal_ge_thr       = sum(in_ram & sv >= thr, na.rm = TRUE),
    permanent_ge_thr      = sum(in_ram & pv >= thr, na.rm = TRUE),
    seasonal_only_layer   = sum(in_ram & sv >= thr & pv < thr, na.rm = TRUE),
    start_cells_03_rule   = sum(in_wet, na.rm = TRUE),
    start_cells_seas_only = sum(in_wet & sv >= thr & pv < thr, na.rm = TRUE))
  print(seas)
  cat("\n  seasonal_only_layer   = each layer thresholded on its own (what the layer adds)\n",
      "  start_cells_seas_only = the same cells that 03 would actually start the model from\n",
      "  the second is the one to quote when the claim is about start cells\n", sep = "")
  seas_r <- ifel(test = !is.na(ram) & pr[[1]] >= thr & pr[[2]] < thr, yes = pr[[1]], no = NA)
  names(seas_r) <- "seasonal_only_pct"
  writeRaster(x = seas_r, filename = file.path(out_dir, "proba_seasonal_only.tif"),
              overwrite = TRUE)
}

# ---- figure -----------------------------------------------------------------------
land <- vect(x = eu_file)
win  <- ext(trim(ram))
ram_poly <- as.polygons(x = crop(x = ram, y = win) > 0, dissolve = TRUE)

panel <- function(r, title, subtitle, fill_name = "wet share (%)") {
  ggplot() +
    geom_spatvector(data = crop(x = land, y = win), fill = "grey96", colour = "grey70") +
    geom_spatraster(data = r) +
    scale_fill_viridis_c(option = "mako", direction = -1, na.value = NA, name = fill_name,
                         limits = c(0, 100)) +
    geom_spatvector(data = ram_poly, fill = NA, colour = "steelblue", linewidth = 0.3) +
    coord_sf(xlim = c(xmin(win), xmax(win)), ylim = c(ymin(win), ymax(win)), expand = FALSE) +
    labs(title = title, subtitle = subtitle, x = NULL, y = NULL) +
    theme_minimal(base_size = 10) +
    theme(plot.title = element_text(face = "bold"),
          plot.subtitle = element_text(size = 8, colour = "grey30"))
}

panels <- lapply(tags, function(tg) {
  s <- per[tag == tg]
  panel(crop(x = lay[[tg]], y = win) / 100, title = tg,
        subtitle = sprintf("%d cells, %.1f km2 wet, mean share %.0f %%",
                           s$wet_cells, s$wet_km2, s$mean_share_pct))
})

# agreement between the two sources that differ most (lowest Jaccard)
if (nrow(prs)) {
  p0 <- prs[which.min(jaccard)]
  a  <- pres[[p0$tag_a]]; b <- pres[[p0$tag_b]]
  agr <- rast(tmpl)
  values(agr) <- ifelse(a & b, 3, ifelse(a, 1, ifelse(b, 2, NA)))
  levels(agr) <- data.frame(value = 1:3,
                            label = c(paste("only", p0$tag_a), paste("only", p0$tag_b), "both"))
  p_agr <- ggplot() +
    geom_spatvector(data = crop(x = land, y = win), fill = "grey96", colour = "grey70") +
    geom_spatraster(data = agr) +
    scale_fill_manual(values = c("#f47230", "#257de0", "#1a9850"), na.value = NA,
                      name = NULL, na.translate = FALSE) +
    geom_spatvector(data = ram_poly, fill = NA, colour = "steelblue", linewidth = 0.3) +
    coord_sf(xlim = c(xmin(win), xmax(win)), ylim = c(ymin(win), ymax(win)), expand = FALSE) +
    labs(title = "Agreement",
         subtitle = sprintf("%s vs %s: %d both, %d only %s, %d only %s (Jaccard %.2f)",
                            p0$tag_a, p0$tag_b, p0$both, p0$only_a, p0$tag_a,
                            p0$only_b, p0$tag_b, p0$jaccard),
         x = NULL, y = NULL) +
    theme_minimal(base_size = 10) +
    theme(plot.title = element_text(face = "bold"),
          plot.subtitle = element_text(size = 8, colour = "grey30"))
  panels <- c(panels, list(p_agr))
}

p <- wrap_plots(panels, ncol = 2) +
  plot_annotation(
    title = sprintf("Wet parts of the Ramsar sites of %s: which layer defines the starting cells?",
                    region_name),
    subtitle = sprintf(paste0("Cell counts as wet at >= %g %% water/wetland. Esri = IO LULC annual shares; ",
                              "proba2019 = Copernicus Global Land Service 100 m (PROBA-V) epoch 2019, 1 km (Zenodo 11164943).\n",
                              "%sBlue outline = Ramsar sites."),
                       wet_min_share_pct,
                       if (!is.null(seas)) sprintf(
                         "PROBA inside Ramsar cells: %d seasonal, %d permanent, %d seasonal-only START CELLS (the marsh signal Esri lacks). ",
                         seas$seasonal_ge_thr, seas$permanent_ge_thr,
                         # the start-cell count, not the per-layer one: the claim
                         # here is about where the model starts (see above)
                         seas$start_cells_seas_only) else ""),
    theme = theme(plot.title = element_text(face = "bold", size = 14),
                  plot.subtitle = element_text(size = 9, colour = "grey30")))
png_file <- file.path(plot_dir, "compare_wet_sources.png")
ggsave(filename = png_file, plot = p, width = 15,
       height = 3.4 * ceiling(length(panels) / 2) + 1, dpi = 150, bg = "white")
cat("written:", png_file, "\n")
