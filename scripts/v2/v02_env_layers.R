################################################################################
### Eu4Warning - pipeline v2
### v02 - Environmental layers on the grid
###
### For every variable in env_vars (v00_config.R):
###   1. lists the downloaded files and writes <dir_env>/availability.csv; stops if a variable
###      has no files at all
###   2. brings each needed layer onto the grid (crop; resample or project if the grid differs),
###      applies the transform and masks the study area:
###        monthly : every month of years_window and of the running year
###        annual  : every year from 5 years before the window to the running year
###        static  : the one file
###   3. average layers for the "avg" prediction set: per calendar month the mean over the years
###      of years_window (a year with a gap in a cell is left out there); annual variables: mean
###      over the years of the window on hand (or the year closest to the window)
###   4. mask.tif: study area cells where all static layers have values
###
### Run again whenever new data are downloaded (e.g. a new month of the running year); layers
### that exist are skipped (overwrite in v00_config.R).
###
### Output: <dir_env>/{monthly,annual,static,avg}/*.tif, mask.tif, availability.csv

source("scripts/v2/v00_config.R")
library(parallel)

grid <- grid_template()
area <- rasterize(x = vect(eu_file), y = grid, touches = TRUE)
for (d in c("monthly", "annual", "static", "avg")) dir.create(file.path(dir_env, d), showWarnings = FALSE)
wopt <- list(datatype = "FLT4S", gdal = c("COMPRESS=DEFLATE", "PREDICTOR=3"))

#-------------------------------------------------------------------------------
# 1. Files on hand

source_files <- function (v) {
  if (v$temporal == "static") {
    return(data.table(var = v$name, year = NA_integer_, month = NA_integer_, path = file.path(v$dir, v$file)))
  }
  if (v$temporal == "monthly") {
    d <- seq(from = as.Date("2000-01-01"), to = Sys.Date(), by = "month")
    out <- data.table(var = v$name, year = as.integer(format(d, "%Y")), month = as.integer(format(d, "%m")),
                      path = file.path(v$dir, format(d, v$file)))
  } else {
    y <- 2000:year_running
    out <- data.table(var = v$name, year = y, month = NA_integer_,
                      path = file.path(v$dir, format(as.Date(sprintf("%d-07-01", y)), v$file)))
  }
  out[file.exists(path)]
}

src <- rbindlist(lapply(X = seq_len(nrow(env_vars)), FUN = function(i) source_files(env_vars[i])))

avail <- rbindlist(lapply(X = seq_len(nrow(env_vars)), FUN = function(i) {
  v <- env_vars[i]; s <- src[var == v$name]
  if (nrow(s) == 0) return(data.table(var = v$name, temporal = v$temporal, n_files = 0L, first = NA, last = NA,
                                      missing_in_window = NA, running_year = NA))
  if (v$temporal == "static") return(data.table(var = v$name, temporal = v$temporal, n_files = 1L, first = NA, last = NA,
                                                missing_in_window = "", running_year = "static"))
  if (v$temporal == "monthly") {
    need <- CJ(year = years_window, month = 1:12)
    miss <- need[!s, on = .(year, month)]
    data.table(var = v$name, temporal = v$temporal, n_files = nrow(s),
               first = sprintf("%d-%02d", s$year[1], s$month[1]), last = sprintf("%d-%02d", tail(s$year, 1), tail(s$month, 1)),
               missing_in_window = if (nrow(miss) == 0) "" else paste(sprintf("%d-%02d", miss$year, miss$month), collapse = " "),
               running_year = paste(s[year == year_running, sprintf("%02d", month)], collapse = " "))
  } else {
    data.table(var = v$name, temporal = v$temporal, n_files = nrow(s), first = as.character(min(s$year)),
               last = as.character(max(s$year)),
               missing_in_window = paste(setdiff(years_window, s$year), collapse = " "),
               running_year = if (year_running %in% s$year) "yes" else paste("no, uses", max(s$year)))
  }
}))
fwrite(x = avail, file = file.path(dir_env, "availability.csv"))
print(avail)
if (any(avail$n_files == 0)) {
  stop("No files for: ", paste(avail[n_files == 0, var], collapse = ", "),
       ". Download them or correct dir/file in env_vars (v00_config.R).")
}
if (any(nzchar(avail$missing_in_window) & avail$temporal == "monthly"))
  message("NOTE: monthly layers missing inside the window (records there get the closest month): see availability.csv")

#-------------------------------------------------------------------------------
# 2. Layers on the grid

to_grid <- function (path, v, out) {
  if (file.exists(out) && !overwrite) return(invisible(out))
  r <- rast(path)[[1]]
  if (!same.crs(r, grid)) {
    r <- project(x = r, y = grid, method = v$resample)
  } else {
    r <- crop(x = r, y = ext(grid) + 10 * max(res(r)), snap = "out")
    if (!compareGeom(r, grid, stopOnError = FALSE, messages = FALSE)) r <- resample(x = r, y = grid, method = v$resample)
  }
  if (v$transform == "log1p") r <- log1p(clamp(x = r, lower = 0))
  r <- mask(x = r, mask = area)
  names(r) <- v$name
  writeRaster(x = r, filename = out, overwrite = TRUE, wopt = wopt)
  invisible(out)
}

jobs <- rbindlist(lapply(X = seq_len(nrow(env_vars)), FUN = function(i) {
  v <- env_vars[i]; s <- src[var == v$name]
  if (v$temporal == "monthly") {
    s <- s[year %in% c(years_window, year_running)]
    s[, out := file.path(dir_env, "monthly", sprintf("%s_%d-%02d.tif", var, year, month))]
  } else if (v$temporal == "annual") {
    s <- s[year >= min(years_window) - 5]
    s[, out := file.path(dir_env, "annual", sprintf("%s_%d.tif", var, year))]
  } else {
    s[, out := file.path(dir_env, "static", paste0(var, ".tif"))]
  }
  s
}))

t0 <- Sys.time()
res <- mclapply(X = seq_len(nrow(jobs)), mc.cores = n_cores, mc.preschedule = FALSE, FUN = function(j) {
  tryCatch({ to_grid(path = jobs$path[j], v = env_vars[name == jobs$var[j]], out = jobs$out[j]); "ok" },
           error = function(e) paste("error:", conditionMessage(e)))
})
jobs[, status := unlist(res)]
fwrite(x = jobs, file = file.path(dir_env, "layers_made.csv"))
message(sum(jobs$status == "ok"), " of ", nrow(jobs), " layers on the grid in ",
        round(difftime(Sys.time(), t0, units = "mins")), " min")
if (any(jobs$status != "ok")) {
  print(jobs[status != "ok", .(var, year, month, status)])
  stop("Some layers failed, see ", file.path(dir_env, "layers_made.csv"))
}

#-------------------------------------------------------------------------------
# 3. Average layers ("avg" set)

avg_jobs <- list()
for (i in seq_len(nrow(env_vars))) {
  v <- env_vars[i]
  if (v$temporal == "monthly") {
    for (m in 1:12) {
      f <- jobs[var == v$name & year %in% years_window & month == m, out]
      avg_jobs[[length(avg_jobs) + 1]] <- list(var = v$name, files = f, out = file.path(dir_env, "avg", sprintf("%s_%02d.tif", v$name, m)),
                                               what = sprintf("%s month %02d", v$name, m))
    }
  } else if (v$temporal == "annual") {
    yrs <- jobs[var == v$name, year]
    use <- yrs[yrs %in% years_window]
    if (length(use) == 0) use <- yrs[which.min(abs(yrs - mean(years_window)))]
    avg_jobs[[length(avg_jobs) + 1]] <- list(var = v$name, files = jobs[var == v$name & year %in% use, out],
                                             out = file.path(dir_env, "avg", paste0(v$name, ".tif")),
                                             what = sprintf("%s years %s", v$name, paste(range(use), collapse = "-")))
  }
}
res <- mclapply(X = avg_jobs, mc.cores = n_cores, mc.preschedule = FALSE, FUN = function(a) {
  if (file.exists(a$out) && !overwrite) return("exists")
  if (length(a$files) == 0) return(paste("no layers for", a$what))
  r <- app(x = rast(a$files), fun = mean, na.rm = TRUE)
  names(r) <- a$var
  writeRaster(x = r, filename = a$out, overwrite = TRUE, wopt = wopt)
  paste("ok:", a$what, "from", length(a$files), "layers")
})
bad <- grep(pattern = "^no layers", x = unlist(res), value = TRUE)
if (length(bad) > 0) stop("Average layers missing: ", paste(bad, collapse = "; "))
message(length(res), " average layers ready")

#-------------------------------------------------------------------------------
# 4. Mask

f_mask <- file.path(dir_env, "mask.tif")
st <- env_vars[temporal == "static", name]
ok <- if (length(st) > 0) !is.na(sum(rast(file.path(dir_env, "static", paste0(st, ".tif"))))) else !is.na(area)
ok <- mask(x = classify(x = ok, rcl = cbind(0, NA)), mask = area)
writeRaster(x = ok, filename = f_mask, overwrite = TRUE, datatype = "INT1U")
message("mask: ", global(ok, "notNA")$notNA, " cells")

# months of the running year that can be predicted (all monthly layers on hand)
ready <- sapply(X = 1:12, FUN = function(m) set_month_ready(set = as.character(year_running), month = m))
message("running year ", year_running, ": layers complete for months ",
        if (any(ready)) paste(which(ready), collapse = ", ") else "none")

################################################################################
