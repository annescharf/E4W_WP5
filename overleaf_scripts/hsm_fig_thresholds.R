### E4Warning — Deliverable D5.6, figures of the habitat suitability sections
### Suitability threshold per species and calendar month, on the maps of the example year
### Authors: Claude (assistant), Anne K Scharf
###
### Summary:
###   Suitability values rarely approach 0, so a stack of maps cannot be summed into a
###   species count directly. Each map is cut at the 10 % quantile of its own suitability
###   at the GBIF records (2016-2025) of the same calendar month — the 10th-percentile
###   training-presence threshold. The threshold therefore belongs to the projection
###   year: the same model gives different values at the same records when it is
###   projected onto a different year, which is why this is recomputed for 2023 rather
###   than taken from the 2025 run of the presentation chain.
###   Species x months with fewer than 20 record cells get the median threshold.
###
### Run from the top folder:  Rscript overleaf_scripts/hsm_fig_thresholds.R
### Reads  hsm/results/maps/{set} or spillover/data/hsm_maps/{set}, and the GBIF .rds files
### Writes overleaf/local/figures/out/{set}/thresholds_species_month.csv
### About 25 minutes with three workers. Read by hsm_fig_stacks.R.

source("overleaf_scripts/hsm_fig_config.R")
library(parallel)

inv    <- map_inventory()
f_out  <- file.path(dir_out, "thresholds_species_month.csv")

#-------------------------------------------------------------------------------

thr_one_species <- function (sp) {
  terraOptions(progress = 0, memfrac = 0.05)
  f <- file.path(dir_occ, paste0(sp, ".rds"))
  if (!file.exists(f)) return(NULL)
  x <- as.data.table(readRDS(f))
  x <- x[!is.na(decimalLatitude) & !is.na(decimalLongitude) & year %in% occ_years]

  rbindlist(lapply(X = inv[species == sp, month], FUN = function (m) {
    r  <- rast(map_file(sp = sp, m = m))
    xm <- x[month == m]
    # one value per 1 km cell, so that heavily visited places do not dominate
    cells <- unique(cellFromXY(object = r, xy = as.matrix(xm[, .(decimalLongitude, decimalLatitude)])))
    cells <- cells[!is.na(cells)]
    if (length(cells) > thr_max_records) {
      set.seed(1)
      cells <- sample(x = cells, size = thr_max_records)
    }
    v <- if (length(cells) > 0) r[cells][, 1] else numeric(0)
    v <- v[!is.na(v)]   # records outside the range mask have no suitability
    data.table(species = sp, month = m, n_cells = length(v),
               thr = if (length(v) >= thr_min_records) {
                 unname(quantile(x = v, probs = thr_quantile))
               } else NA_real_)
  }))
}

thr <- rbindlist(mclapply(X = sort(unique(inv$species)), FUN = thr_one_species,
                          mc.cores = n_workers, mc.preschedule = FALSE))

thr_fallback <- median(thr$thr, na.rm = TRUE)
thr[, thr_source := fifelse(is.na(thr), "median of all", "GBIF records")]
thr[is.na(thr), thr := thr_fallback]
thr[, map_set := map_year]

fwrite(x = thr, file = f_out)

message("thresholds for ", nrow(thr), " species x months of set ", map_year,
        "; median ", round(thr_fallback),
        "; fallback used for ", sum(thr$thr_source == "median of all"))
message("written: ", f_out)
