### E4Warning
### Habitat suitability of European birds by month
### 05g - Check the outputs of 05a (land cover), 05b (ERA5-Land), 05c (snow), 05e (NDVI), 05i
### Authors: Anne K Scharf
###
### Summary:
###   Lists every file that 05a, 05b, 05c, 05e and 05i should have produced and checks each one:
###     missing        file not on disk
###     unreadable     terra cannot open or read it (e.g. broken by a killed job)
###     wrong_grid     resolution differs from the one the script writes, or the
###                    raster does not cover the study extent (Europe.gpkg)
###     all_na         no value at all
###     out_of_range   values outside the plausible range of the variable
###     ok
###   and marks months/years that cannot exist, so they are not reported as missing:
###     known_gap      snow 2016-02 and 2022-10 (Terra MODIS outages, see 05c)
###     not_in_source  land cover (and its heterogeneity) outside the years of
###                    io-lulc-annual-v02 (see 05a)
###     not_released   running year: month not yet published (see 05b/05c/05e lag
###                    rules); yearly layers of 05i for the running year
###
###   Expected files (from env_vars in 00_config_hpc.R and the SLURM arrays):
###     05a  land_cover_annual/{trees,crops,grass_shrub,built,wetland,bare,water}_{yr}.tif
###          years_window (+ running year) within lc_source_years
###     05b  era5/{temp,prec}_{yr}_{mm}.tif   years_window + running year
###          (Tmax is not downloaded by design, see 05b, and not checked)
###     05c  snow/snow_{yr}_{mm}.tif          years_window + running year
###     05e  data/env/global_MOD13A3.061__1km_monthly_NDVI_filtered_eu/{yr}{mm}01.tif
###          years_window + running year (older files are global, newer ones Europe;
###          both pass, as long as they cover Europe on the 1/120° grid)
###     05i  elevation/elevation.tif, dist_water/dist_water.tif, alan/alan_mean.tif (static);
###          land_cover_heterogeneity/{yr}.tif (years of the land cover),
###          ndvi_mean/{yr}.tif, ndvi_variation/{yr}.tif (years_window)
###
###   It also lists leftovers of unfinished runs (*.part, *.part.tif, _tmp_{yr}/ of 05a),
###   and prints the sbatch line that resubmits only the years with problems.
###
###   deep_check = TRUE reads the cell values within the study extent (min/max/all-NA
###   test); FALSE only opens the files (header, grid) and takes a few seconds.
###
###   Output: e4w/results/env_check/download_check.csv
###             script, variable, year, month, file, status, detail
###           summary and resubmit lines on the console / in the SLURM .out file
###
###   HPC: Yes — the data are on the HPC; run via scripts/05g_check_downloads.slrm
###   (one task, ~10-30 min with deep_check = TRUE; a few seconds with FALSE).
###
### Usage (from the parent of the e4w/ folder, e.g. /u/ascharf/):
###   sbatch e4w/scripts/05g_check_downloads.slrm
###   or interactively:
###   apptainer exec geospatial_latest_updated.sif Rscript e4w/scripts/05g_check_downloads.R

source("e4w/scripts/00_config_hpc.R")

message("=== 05g_check_downloads.R ===")

library(terra)
terraOptions(memfrac = 0.3, progress = 0)

deep_check      <- FALSE       # TRUE: read all values; FALSE: open files only
lc_source_years <- 2017:2023  # years in io-lulc-annual-v02 (05a, checked 2026-10-24)
snow_gaps       <- c("2016-02", "2022-10")   # months that do not exist in MOD10CM (05c)

out_dir <- "e4w/results/env_check"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

years_check <- c(years_window, year_running)
mon_now     <- as.integer(format(Sys.Date(), "%m"))
day_now     <- as.integer(format(Sys.Date(), "%d"))

#-------------------------------------------------------------------------------
# 1. Expected files
#    dir and file pattern from env_vars, so the check follows 00_config_hpc.R

ev <- function(var) env_vars[env_vars$name == var, ]

# per variable: script, expected resolution (degrees) and plausible value range
var_info <- data.frame(
  variable = c("Temp", "Prec", "Snow", "NDVI",
               "LC_tree", "LC_crop", "LC_grass", "LC_built",
               "LC_wetland", "LC_bare", "LC_water",
               "LC_heterogeneity", "NDVI_mean", "NDVI_var", "Elev", "Dist_water", "ALAN"),
  script   = c("05b", "05b", "05c", "05e", rep("05a", 7), rep("05i", 6)),
  res      = c(0.1, 0.1, 0.05, 1/120, rep(1/120, 7), rep(1/120, 6)),
  # °C, mm/day, %, NDVI, share x 10000; Shannon H (max ln 7), NDVI, NDVI max - min,
  # m, km, nW/cm²/sr
  min_ok   = c(-70, 0, 0, -0.2, rep(0, 7),     0, -0.2, 0,  -500,    0,    -5),
  max_ok   = c(50, 200, 100, 1, rep(10000, 7), 1.95, 1, 1.2, 5000, 1000, 1e5),
  stringsAsFactors = FALSE
)

# months of the running year that should exist (same lag rules as 05b / 05c / 05e;
# 05c and 05e also skip months not yet in NASA CMR, so the last one can be missing)
running_months <- function(script) {
  if (script == "05b") {
    lag <- if (day_now <= 7) 2L else 1L
    seq_len(max(0L, mon_now - lag))
  } else {
    seq_len(max(0L, mon_now - 1L))
  }
}

# every checked variable must be in env_vars; if not, 00_config_hpc.R is older than this script
not_in_config <- setdiff(var_info$variable, env_vars$name)
if (length(not_in_config) > 0)
  stop("not in env_vars of the config: ", paste(not_in_config, collapse = ", "),
       " — the config is older than this script; copy the current scripts/00_config_hpc.R ",
       "(and the rest of scripts/) to e4w/scripts/ on the HPC.")

expected <- do.call(rbind, lapply(seq_len(nrow(var_info)), function(i) {
  vi <- var_info[i, ]
  e  <- ev(vi$variable)
  if (e$temporal == "static") {
    return(data.frame(script = vi$script, variable = vi$variable,
                      year = NA_integer_, month = NA_integer_,
                      file = file.path(e$dir, e$file), stringsAsFactors = FALSE))
  }
  if (e$temporal == "monthly") {
    grid <- expand.grid(year = years_check, month = 1:12)
  } else {
    grid <- data.frame(year = years_check, month = NA_integer_)
  }
  dates <- as.Date(sprintf("%d-%02d-15", grid$year, ifelse(is.na(grid$month), 7L, grid$month)))
  data.frame(script   = vi$script,
             variable = vi$variable,
             year     = as.integer(grid$year),
             month    = grid$month,
             file     = file.path(e$dir, format(dates, e$file)),
             stringsAsFactors = FALSE)
}))
expected <- expected[order(expected$script, expected$variable, expected$year, expected$month), ]
rownames(expected) <- NULL

# status of entries that cannot exist
expected$status <- NA_character_
expected$detail <- ""

ym <- sprintf("%d-%02d", expected$year, expected$month)
is_snow <- expected$variable == "Snow"
expected$status[is_snow & ym %in% snow_gaps] <- "known_gap"

# land cover and its heterogeneity (05i) exist only for the years of the source
is_lc <- grepl(pattern = "^LC_", x = expected$variable)
expected$status[is_lc & !expected$year %in% lc_source_years] <- "not_in_source"

for (s in c("05b", "05c", "05e")) {
  late <- expected$script == s & expected$year == year_running &
          !expected$month %in% running_months(script = s)
  expected$status[late] <- "not_released"
}
# the running year of land cover and of the yearly 05i layers is never complete
yearly_05i <- expected$script == "05i" & !is.na(expected$year)
expected$status[(is_lc | yearly_05i) & expected$year == year_running &
                is.na(expected$status)] <- "not_released"

message("  ", nrow(expected), " expected entries; ",
        sum(is.na(expected$status)), " to check, ",
        sum(!is.na(expected$status)), " cannot exist (gap / not in source / not released).")

#-------------------------------------------------------------------------------
# 2. Study extent (each raster must cover it)

eu_poly <- terra::vect(eu_file)
if (!terra::is.lonlat(eu_poly)) eu_poly <- terra::project(eu_poly, "EPSG:4326")
eu_ext  <- as.vector(terra::ext(eu_poly))   # xmin, xmax, ymin, ymax

#-------------------------------------------------------------------------------
# 3. Check each file

check_file <- function(f, vi) {
  if (!file.exists(f)) return(c(status = "missing", detail = ""))

  r <- tryCatch(terra::rast(f), error = function(e) e)
  if (inherits(r, "error")) return(c(status = "unreadable", detail = conditionMessage(r)))

  # grid: resolution and coverage of the study extent (half a cell tolerance)
  rr  <- terra::res(r)
  rex <- as.vector(terra::ext(r))
  tol <- vi$res / 2
  if (any(abs(rr - vi$res) > 1e-6))
    return(c(status = "wrong_grid",
             detail = sprintf("res %.5f x %.5f, expected %.5f", rr[1], rr[2], vi$res)))
  if (rex[1] > eu_ext[1] + tol || rex[2] < eu_ext[2] - tol ||
      rex[3] > eu_ext[3] + tol || rex[4] < eu_ext[4] - tol)
    return(c(status = "wrong_grid",
             detail = paste0("extent ", paste(round(rex, 2), collapse = ", "),
                             " does not cover Europe ", paste(round(eu_ext, 2), collapse = ", "))))

  if (!deep_check) return(c(status = "ok", detail = ""))

  # values within the study extent (the older NDVI files are global); reading
  # them also catches truncated files
  mm <- tryCatch(terra::global(x = terra::crop(x = r, y = terra::ext(eu_ext)),
                               fun = "range", na.rm = TRUE),
                 error = function(e) e)
  if (inherits(mm, "error")) return(c(status = "unreadable", detail = conditionMessage(mm)))
  v_min <- as.numeric(mm[1, 1])
  v_max <- as.numeric(mm[1, 2])
  if (!is.finite(v_min) || !is.finite(v_max)) return(c(status = "all_na", detail = ""))
  # small tolerance: values stored as 32-bit floats, e.g. -0.2 is read as -0.2000000030
  tol_v <- 1e-4 * (vi$max_ok - vi$min_ok)
  if (v_min < vi$min_ok - tol_v || v_max > vi$max_ok + tol_v)
    return(c(status = "out_of_range",
             detail = sprintf("min %.2f, max %.2f; expected %g to %g",
                              v_min, v_max, vi$min_ok, vi$max_ok)))
  c(status = "ok", detail = sprintf("min %.2f, max %.2f", v_min, v_max))
}

todo <- which(is.na(expected$status))
message("  Checking ", length(todo), " files (deep_check = ", deep_check, ") ...")
for (k in seq_along(todo)) {
  i  <- todo[k]
  vi <- var_info[var_info$variable == expected$variable[i], ]
  res_i <- check_file(f = expected$file[i], vi = vi)
  expected$status[i] <- res_i[["status"]]
  expected$detail[i] <- gsub(pattern = "\\s*\n\\s*", replacement = " ", x = res_i[["detail"]])
  if (k %% 100 == 0) message("    ", k, " / ", length(todo))
}

#-------------------------------------------------------------------------------
# 4. Leftovers of unfinished runs

dirs_checked <- unique(dirname(expected$file))
leftovers <- c(
  unlist(lapply(dirs_checked, list.files, pattern = "\\.part(\\.tif)?$", full.names = TRUE)),
  list.files(path = ev("LC_tree")$dir, pattern = "^_tmp_[0-9]{4}$", full.names = TRUE,
             include.dirs = TRUE)
)

#-------------------------------------------------------------------------------
# 5. Write and report

write.csv(x = expected, file = file.path(out_dir, "download_check.csv"), row.names = FALSE)

message("\nStatus per variable:")
print(table(variable = factor(expected$variable, levels = var_info$variable),
            status   = expected$status))

problem <- expected$status %in% c("missing", "unreadable", "wrong_grid", "all_na", "out_of_range")
if (any(problem)) {
  message("\nProblems (", sum(problem), "):")
  p <- expected[problem, ]
  for (i in seq_len(nrow(p)))
    message(sprintf("  %-4s %-16s %s%s  %-12s %s %s",
                    p$script[i], p$variable[i],
                    if (is.na(p$year[i])) "static" else as.character(p$year[i]),
                    if (is.na(p$month[i])) "   " else sprintf("-%02d", p$month[i]),
                    p$status[i], basename(p$file[i]), p$detail[i]))

  # 05a-05i skip existing files: a broken file must be deleted before resubmitting
  broken <- p$status %in% c("unreadable", "wrong_grid", "all_na", "out_of_range")
  if (any(broken))
    message("\n  Delete these broken files before resubmitting (05a-05i skip existing files):\n  ",
            paste(p$file[broken], collapse = "\n  "))

  message("\nResubmit only the years with problems (from the parent of e4w/):")
  slrm <- c("05a" = "05a_lulc.slrm", "05b" = "05b_era5.slrm", "05c" = "05c_snow.slrm",
            "05e" = "05e_ndvi.slrm")
  for (s in names(slrm)) {
    yrs <- sort(unique(p$year[p$script == s]))
    if (length(yrs) > 0)
      message("  sbatch --array=", paste(yrs, collapse = ","), " e4w/scripts/", slrm[[s]])
  }
  # 05i is one job for all its layers; it also needs the 05a/05e/05h inputs of those years
  if (any(p$script == "05i"))
    message("  sbatch e4w/scripts/05i_process_env.slrm   (after fixing 05a/05e/05h problems)")
} else {
  message("\nNo problems: every file that can exist is there and readable.")
}

if (length(leftovers) > 0)
  message("\nLeftovers of unfinished runs (a job is still running, or one was killed;\n",
          "05a reuses its _tmp_ tiles when resubmitted):\n  ",
          paste(leftovers, collapse = "\n  "))

message("\nTable: ", file.path(out_dir, "download_check.csv"))

################################################################################
