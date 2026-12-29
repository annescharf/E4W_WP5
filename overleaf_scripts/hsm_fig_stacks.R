### E4Warning — Deliverable D5.6, figures of the habitat suitability sections
### The two community surfaces of section 3: species richness and the suitability-weighted
### Shannon index, month by month, from every map of the example year
### Authors: Claude (assistant), Anne K Scharf
###
### Summary:
###   One streaming pass per calendar month over all species x month maps of the set
###   (4,705 maps in 12 passes), computing two surfaces at the native 1 km grid:
###
###     richness  S(x,t) = number of species whose suitability at the cell reaches their
###                        own species x month threshold (hsm_fig_thresholds.R);
###                        marine species are left out, as in the deliverable.
###     Shannon   H(x,t) = log(P) - (1/P) * sum_i p_i log p_i,  P = sum_i p_i,
###                        over every species whose map covers the cell that month.
###
###   A cell with no value in any map of the month is no-data in both (the polar night
###   in the far north, the Russian part of the extent), not zero species. Both are
###   aggregated to 5 km (mean) for display and written as GeoTIFFs, one file per month,
###   together with a table of the monthly ranges. The drawing is done by
###   hsm_fig_richness.R and hsm_fig_shannon.R, which read these files.
###
### Run from the top folder:  Rscript overleaf_scripts/hsm_fig_stacks.R
### Needs  overleaf/local/figures/out/{set}/thresholds_species_month.csv
### Writes overleaf/local/figures/out/{set}/months/{richness,shannon}_5km_<mm>.tif
###    and overleaf/local/figures/out/{set}/stack_stats.csv
### About an hour with three workers; months already written are skipped.

source("overleaf_scripts/hsm_fig_config.R")
library(parallel)

inv <- map_inventory()

thr_file <- file.path(dir_out, "thresholds_species_month.csv")
if (!file.exists(thr_file)) stop("run hsm_fig_thresholds.R first: ", thr_file, " is missing")
thr <- fread(thr_file)
inv <- merge(x = inv, y = thr[, .(species, month, thr)], by = c("species", "month"), all.x = TRUE)

# marine species are left out of the richness count (project aim: all birds but marine)
if (file.exists(species_table_file)) {
  sp_tab <- fread(species_table_file)[, .(species, marine)]
} else {
  sp_tab <- unique(inv[, .(species)])[, marine := FALSE]   # no checklist: nothing excluded
}
inv <- merge(x = inv, y = sp_tab, by = "species", all.x = TRUE)
inv[is.na(marine), marine := FALSE]

f_rich <- function (m) file.path(dir_mon, sprintf("richness_5km_%02d.tif", m))
f_shan <- function (m) file.path(dir_mon, sprintf("shannon_5km_%02d.tif", m))

#-------------------------------------------------------------------------------

stack_month <- function (m) {
  terraOptions(progress = 0, memfrac = 0.08)
  rows <- inv[month == m]
  if (nrow(rows) == 0) return(NULL)

  tmpl <- rast(map_file(sp = rows$species[1], m = m))
  n    <- ncell(tmpl)
  sum_p     <- numeric(n)    # P = sum_i p_i
  sum_p_log <- numeric(n)    #     sum_i p_i log p_i
  n_sp      <- integer(n)    # species whose map covers the cell
  rich      <- integer(n)    # species above their own threshold (marine left out)

  for (k in seq_len(nrow(rows))) {
    v  <- values(x = rast(map_file(sp = rows$species[k], m = m)), mat = FALSE)
    ok <- which(!is.na(v) & v > 0)
    if (length(ok) == 0) next
    vo <- v[ok] / 1000                      # maps store suitability as integers 0-1000
    sum_p[ok]     <- sum_p[ok] + vo
    sum_p_log[ok] <- sum_p_log[ok] + vo * log(vo)
    n_sp[ok]      <- n_sp[ok] + 1L
    if (!rows$marine[k] && !is.na(rows$thr[k])) {
      hit <- ok[v[ok] >= rows$thr[k]]
      rich[hit] <- rich[hit] + 1L
    }
    rm(v, ok, vo)
  }

  has_data <- n_sp >= 1L
  h <- rep(NA_real_, n)
  two <- which(n_sp >= 2L)                  # one species alone gives H = 0, not informative
  h[two] <- log(sum_p[two]) - sum_p_log[two] / sum_p[two]
  s <- rep(NA_real_, n)
  s[has_data] <- rich[has_data]

  write_one <- function (x, f, nm) {
    r <- rast(tmpl)
    values(r) <- x
    names(r)  <- nm
    r5 <- aggregate(x = r, fact = agg_fact, fun = "mean", na.rm = TRUE)
    names(r5) <- nm
    writeRaster(x = r5, filename = f, overwrite = TRUE)
    range(values(r5, mat = FALSE), na.rm = TRUE)
  }
  rg_s <- write_one(x = s, f = f_rich(m), nm = month_lab[m])
  rg_h <- write_one(x = h, f = f_shan(m), nm = month_lab[m])

  message("month ", m, ": ", nrow(rows), " maps (", sum(!rows$marine), " non-marine)",
          ", richness ", paste(round(rg_s, 1), collapse = "-"),
          ", H ", paste(round(rg_h, 2), collapse = "-"))

  data.table(map_set = map_year, month = m, n_maps = nrow(rows),
             n_maps_nonmarine = sum(!rows$marine),
             richness_min = rg_s[1], richness_max = rg_s[2],
             shannon_min = rg_h[1], shannon_max = rg_h[2])
}

todo <- (1:12)[!(file.exists(sapply(X = 1:12, FUN = f_rich)) &
                 file.exists(sapply(X = 1:12, FUN = f_shan)))]
if (length(todo) > 0) {
  stats <- rbindlist(mclapply(X = todo, FUN = stack_month, mc.cores = n_workers))
  f_stats <- file.path(dir_out, "stack_stats.csv")
  if (file.exists(f_stats)) {
    old <- fread(f_stats)
    stats <- rbind(old[!(month %in% stats$month)], stats)
  }
  fwrite(x = stats[order(month)], file = f_stats)
  message("written: ", f_stats)
} else {
  message("all twelve months already in ", dir_mon)
}
