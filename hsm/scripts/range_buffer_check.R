### E4Warning
### Habitat suitability of European birds by month
### Range buffer check: distance of the GBIF records to the BirdLife range
### Authors: Anne K Scharf
###
### Summary:
###   One-off analysis behind the choice of mask_buffer_km (200 km, see
###   docs/decisions/range_buffer_choice.md). For a random sample of 80 species (seed 1;
###   species without a range are dropped), the distance of every record in data/occ_prepared
###   (thinned modelling records) to the species' BirdLife range — the polygons 10c
###   uses: presence = 1, origin 1 native and 3 introduced — is computed on the 0.05 deg
###   grid of 10c (geodesic distance, terra::distance). Per species: the % of records
###   within 0, 25, 50, 100, 200, 300 and 500 km, and the 99 %, 99.9 % quantiles and
###   the maximum of the distance (km).
###   Output: results/range_check/range_buffer_distances.csv (and .rds)
###
### HPC: No — runs locally in ~15 min (6 cores). Not part of the pipeline; rerun only to
###   revisit the buffer (e.g. with a new BirdLife version).
###
### Run: Rscript hsm/scripts/range_buffer_check.R results/range_check

source("hsm/scripts/00_config.R")
suppressMessages({library(sf); library(terra); library(parallel)}); sf_use_s2(FALSE)
out_dir <- if (length(commandArgs(TRUE)) >= 1) commandArgs(TRUE)[1] else "hsm/results/range_check"
files <- drop_excluded(files = list.files("hsm/data/occ_prepared", pattern = "\\.rds$"))
set.seed(1); files <- sample(files, 80)
species <- species_from_file(files)
syn <- read.csv(syn_file, stringsAsFactors = FALSE)
idx <- match(species, syn$gbif_name)
bn  <- ifelse(!is.na(idx) & !is.na(syn$botw_name[idx]), syn$botw_name[idx], species)
eu_ext <- as.vector(ext(vect(sf::st_sf(geometry = read_study_area())))) + c(-15, 15, -5, 5)
thr <- c(0, 25, 50, 100, 200, 300, 500)
res <- mclapply(seq_along(species), mc.cores = 6, mc.preschedule = FALSE, FUN = function(k) {
  tryCatch({
    raw <- st_read(botw_eu_file, query = sprintf("SELECT geom FROM all_species WHERE sci_name = '%s' AND presence = 1 AND origin IN (1, 3)", gsub("'", "''", bn[k])), quiet = TRUE)
    if (nrow(raw) == 0) return(NULL)
    g   <- rast(extent = ext(eu_ext), resolution = 0.05, crs = "EPSG:4326")
    rng <- rasterize(vect(raw), g, touches = TRUE)
    if (global(rng, "notNA")[[1]] == 0) return(NULL)
    d   <- distance(rng) / 1000
    pts <- readRDS(file.path("hsm/data/occ_prepared", files[k]))
    dd  <- extract(d, as.matrix(pts[, c("x", "y")]))[, 1]
    dd  <- dd[!is.na(dd)]
    data.frame(species = species[k], n = length(dd), t(sapply(thr, function(t) mean(dd <= t) * 100)),
               p99 = unname(quantile(dd, .99)), p999 = unname(quantile(dd, .999)), max = max(dd))
  }, error = function(e) data.frame(species = species[k], n = NA, err = conditionMessage(e)))
})
res <- do.call(rbind, lapply(res, function(r) if (is.data.frame(r) && is.null(r$err)) r))
names(res)[3:9] <- paste0("in_", thr, "km")
saveRDS(res, file.path(out_dir, "range_buffer_distances.rds"))
write.csv(res, file.path(out_dir, "range_buffer_distances.csv"), row.names = FALSE)

################################################################################
