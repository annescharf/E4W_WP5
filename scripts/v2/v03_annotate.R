################################################################################
### Eu4Warning - pipeline v2
### v03 - Covariates of every recorded cell-year (records and target-group background)
###
### Every unique grid cell x year x month with a bird record (any species) gets each variable
### from the layer closest in time (project aim):
###   monthly : the same year and month, else the closest month on hand
###   annual  : the same year, else the closest year on hand
###   static  : the one layer
### <var>_lag holds the distance in months (monthly) or years (annual) to the layer used.
###
### Output: <dir_annot>/annot_m<MM>.rds, one table per calendar month (cell, year, month, variables,
###         lags), <dir_annot>/lags.csv (how often a layer from another time had to be used)

source("scripts/v2/v00_config.R")
library(parallel)

occ  <- readRDS(file.path(dir_occ, "occ_cells.rds"))
mask_r <- rast(file.path(dir_env, "mask.tif"))
pts  <- unique(occ[, .(cell, year, month)])
pts  <- pts[!is.na(values(mask_r, mat = FALSE)[cell])]
rm(occ); invisible(gc())
message(nrow(pts), " cell-years in the study area")

layers_on_hand <- function (v) {
  d <- file.path(dir_env, if (v$temporal == "monthly") "monthly" else "annual")
  f <- list.files(d, pattern = paste0("^", v$name, "_[0-9-]+\\.tif$"), full.names = TRUE)
  key <- sub(pattern = paste0("^", v$name, "_([0-9-]+)\\.tif$"), replacement = "\\1", x = basename(f))
  if (v$temporal == "monthly") {
    data.table(path = f, t = as.integer(substr(key, 1, 4)) * 12L + as.integer(substr(key, 6, 7)) - 1L)
  } else {
    data.table(path = f, t = as.integer(key))
  }
}

annotate_var <- function (v) {
  if (v$temporal == "static") {
    r <- rast(file.path(dir_env, "static", paste0(v$name, ".tif")))
    return(list(value = extract(x = r, y = pts$cell)[, 1], lag = NULL))
  }
  lay <- layers_on_hand(v)
  t_pt <- if (v$temporal == "monthly") pts$year * 12L + pts$month - 1L else pts$year
  ut <- sort(unique(t_pt))
  j  <- vapply(X = ut, FUN = function(t) which.min(abs(lay$t - t)), FUN.VALUE = integer(1))
  idx <- j[match(t_pt, ut)]
  value <- rep(NA_real_, nrow(pts))
  for (k in unique(idx)) {
    w <- which(idx == k)
    value[w] <- extract(x = rast(lay$path[k]), y = pts$cell[w])[, 1]
  }
  list(value = value, lag = as.integer(abs(lay$t[idx] - t_pt)))
}

t0  <- Sys.time()
res <- mclapply(X = seq_len(nrow(env_vars)), mc.cores = n_cores, mc.preschedule = FALSE,
                FUN = function(i) annotate_var(env_vars[i]))
err <- vapply(X = res, FUN = function(r) inherits(r, "try-error") || is.null(r), FUN.VALUE = logical(1))
if (any(err)) stop("annotation failed for ", paste(env_vars$name[err], collapse = ", "))
for (i in seq_len(nrow(env_vars))) {
  set(x = pts, j = env_vars$name[i], value = res[[i]]$value)
  if (!is.null(res[[i]]$lag)) set(x = pts, j = paste0(env_vars$name[i], "_lag"), value = res[[i]]$lag)
}
message("annotated in ", round(difftime(Sys.time(), t0, units = "mins")), " min")

# per variable: how often the layer of the same time was used, and how many values are missing
# (e.g. NDVI removed by the quality filter under snow)
lags <- rbindlist(lapply(X = env_vars$name, FUN = function(v) {
  l <- pts[[paste0(v, "_lag")]]
  data.table(var = v, share_same_time = if (is.null(l)) NA else round(mean(l == 0), 3),
             share_lag_le1 = if (is.null(l)) NA else round(mean(l <= 1), 3),
             max_lag = if (is.null(l)) NA else max(l), share_NA = round(mean(is.na(pts[[v]])), 3))
}))
fwrite(x = lags, file = file.path(dir_annot, "lags.csv"))
print(lags)

for (m in 1:12) saveRDS(object = pts[month == m], file = file.path(dir_annot, sprintf("annot_m%02d.rds", m)))

################################################################################
