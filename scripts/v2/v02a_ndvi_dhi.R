################################################################################
### Eu4Warning - pipeline v2
### v02a - Yearly NDVI productivity indices (run before v02)
###
### From the monthly NDVI (env_vars row "ndvi"), per calendar year with all 12 monthly files:
###   ndvi_cum : cumulative productivity = mean NDVI of the months with data x 12
###   ndvi_var : seasonal variation = SD / mean of the monthly NDVI
### (Dynamic Habitat Indices, Hobi et al. 2017, doi:10.1016/j.rse.2017.04.018). A cell needs data in
### at least 6 months; months removed by the MODIS quality filter (snow, cloud) are left out, so
### in the far north the indices describe the snow-free season.
###
### Output: the files named in env_vars for ndvi_cum and ndvi_var (default env/ndvi_dhi/)

source("scripts/v2/v00_config.R")
library(parallel)

v_ndvi <- env_vars[name == "ndvi"]
v_cum  <- env_vars[name == "ndvi_cum"]
v_var  <- env_vars[name == "ndvi_var"]
if (nrow(v_ndvi) == 0 || nrow(v_cum) == 0 || nrow(v_var) == 0) stop("env_vars needs rows ndvi, ndvi_cum and ndvi_var")
dir.create(v_cum$dir, recursive = TRUE, showWarnings = FALSE)
dir.create(v_var$dir, recursive = TRUE, showWarnings = FALSE)

grid_ext_buf <- ext(grid_ext) + 0.1
wopt <- list(datatype = "FLT4S", gdal = c("COMPRESS=DEFLATE", "PREDICTOR=3"))

years <- (min(years_window) - 5):year_running
res <- mclapply(X = years, mc.cores = n_cores, mc.preschedule = FALSE, FUN = function(y) {
  f_in  <- file.path(v_ndvi$dir, format(as.Date(sprintf("%d-%02d-01", y, 1:12)), v_ndvi$file))
  f_cum <- file.path(v_cum$dir, format(as.Date(sprintf("%d-07-01", y)), v_cum$file))
  f_var <- file.path(v_var$dir, format(as.Date(sprintf("%d-07-01", y)), v_var$file))
  if (file.exists(f_cum) && file.exists(f_var) && !overwrite) return(paste(y, "exists"))
  if (!all(file.exists(f_in))) return(paste(y, "skipped:", sum(!file.exists(f_in)), "months missing"))
  r <- crop(x = rast(f_in), y = grid_ext_buf, snap = "out")
  n <- sum(!is.na(r))
  m <- mean(r, na.rm = TRUE)
  s <- stdev(r, na.rm = TRUE, pop = FALSE)
  cum <- mask(x = m * 12, mask = n >= 6, maskvalues = FALSE)
  cv  <- mask(x = s / m,  mask = n >= 6 & m > 0, maskvalues = FALSE)
  names(cum) <- "ndvi_cum"; names(cv) <- "ndvi_var"
  writeRaster(x = cum, filename = f_cum, overwrite = TRUE, wopt = wopt)
  writeRaster(x = cv,  filename = f_var, overwrite = TRUE, wopt = wopt)
  paste(y, "done")
})
print(unlist(res))

################################################################################
