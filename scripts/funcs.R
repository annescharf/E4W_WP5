### E4Warning
### Helper functions, loaded by 00_config.R
### Authors: Anne K Scharf, Murat Biricik


#-------------------------------------------------------------------------------

# Species (or other items) to process in this run
# - called with a number (e.g. by a SLURM array job): only that item
# - called without arguments: all items

items_to_run <- function (items) {

  args <- commandArgs(trailingOnly = TRUE)

  if (length(args) == 0) return(items)

  i <- as.integer(args[1])
  if (is.na(i) || i < 1 || i > length(items)) {
    message("Index ", args[1], " is outside 1-", length(items), ", nothing to do.")
    return(character(0))
  }

  return(items[i])
}

#-------------------------------------------------------------------------------

# Species name from a file name, e.g. "Accipiter_nisus.rds" -> "Accipiter nisus"
# gsub() replaces every underscore; binomial names have exactly one, but this is safe
# for any multi-word name that may have been stored with underscores.

species_from_file <- function (file) {
  gsub(pattern = "_", replacement = " ", x = sub(pattern = "\\.rds$", replacement = "", x = basename(file)))
}

#-------------------------------------------------------------------------------

# Study area polygon

read_study_area <- function (file = eu_file) {

  if (!file.exists(file)) stop("Study area polygon '", file, "' not found in the project folder.")

  eu <- sf::read_sf(file)
  eu <- sf::st_transform(x = eu, crs = 4326)
  eu <- sf::st_union(sf::st_make_valid(eu))

  return(eu)
}

#-------------------------------------------------------------------------------

# Available files of an environmental variable
# var : one row of env_vars
# returns a data frame with the date each file stands for (middle of the month / year) and its path

layer_files <- function (var) {

  if (var$temporal == "static") {
    return(data.frame(date = as.Date(NA), path = file.path(var$dir, var$file)))
  }

  if (var$temporal == "monthly") {
    cand <- seq(from = as.Date("1980-01-15"), to = Sys.Date(), by = "month")
  } else if (var$temporal == "annual") {
    cand <- seq(from = as.Date("1980-07-01"), to = Sys.Date(), by = "year")
  } else {
    stop("Unknown temporal type '", var$temporal, "' for variable ", var$name)
  }

  path <- file.path(var$dir, format(cand, var$file))
  ok   <- file.exists(path)

  return(data.frame(date = cand[ok], path = path[ok]))
}

#-------------------------------------------------------------------------------

# Annotating points with the environmental layer closest in time
# pts      : data frame with columns "x", "y" (WGS84), "year", "month"
# vars     : env_vars (or a subset of its rows)
# max_gap  : max. number of years between a point and its layer (annot_max_year_gap)
# returns pts with one column per variable, and for time-dependent variables a column
# "<name>_date" with the date of the layer used
#
# Layer closest in time:
#   monthly variables : same calendar month, nearest year (a missing month is NOT
#                       replaced by a neighbouring month, which would be another season)
#   annual variables  : nearest year
#   ties              : the earlier year
#   more than max_gap years away, or no layer at all: NA (and NA in "<name>_date")
# Every variable must have files on disk; otherwise the function stops, so that all
# species, and presences (06) and pseudo-absences (07), get the same variables.

annotate_env <- function (pts, vars = env_vars, max_gap = annot_max_year_gap) {

  no_files <- vars$name[vapply(seq_len(nrow(vars)),
                               function(i) nrow(layer_files(vars[i, ])) == 0,
                               logical(1))]
  if (length(no_files) > 0)
    stop("annotate_env: no files on disk for ", paste(no_files, collapse = ", "),
         ". Download them, or remove them from env_vars in 00_config(_hpc).R.")

  if (nrow(pts) == 0) return(pts)

  pts_year  <- as.integer(pts$year)
  pts_month <- as.integer(pts$month)

  for (v in seq_len(nrow(vars))) {

    var   <- vars[v, ]
    files <- layer_files(var)   # sorted by date

    if (var$temporal == "static") {
      j <- rep(1L, nrow(pts))
    } else {
      f_year  <- as.integer(format(files$date, "%Y"))
      f_month <- as.integer(format(files$date, "%m"))

      # layer index per unique year x month, then matched back to the points
      key  <- paste(pts_year, pts_month)
      ukey <- !duplicated(key)
      j_u  <- mapply(FUN = function(y, m) {
        if (is.na(y) || (var$temporal == "monthly" && is.na(m))) return(NA_integer_)
        cand <- if (var$temporal == "monthly") which(f_month == m) else seq_along(f_year)
        if (length(cand) == 0) return(NA_integer_)
        gap <- abs(f_year[cand] - y)
        if (min(gap) > max_gap) return(NA_integer_)
        cand[which.min(gap)]   # first minimum = earlier year
      }, pts_year[ukey], pts_month[ukey])
      j <- unname(j_u[match(key, key[ukey])])

      pts[[paste0(var$name, "_date")]] <- files$date[j]
    }

    pts[[var$name]] <- NA_real_

    # extract values, one raster at a time
    for (k in unique(j[!is.na(j)])) {
      idx <- which(j == k)
      r   <- terra::rast(files$path[k])
      pts[[var$name]][idx] <- terra::extract(x = r, y = cbind(pts$x[idx], pts$y[idx]))[, 1]
    }
  }

  return(pts)
}

#-------------------------------------------------------------------------------

# Removing pseudo-absences which are too close to the occurrences
# occ, pa : data frames with columns "x", "y"
# dist    : minimum distance in degrees

remove_close_pas <- function (occ, pa, dist) {

  # no CRS set intentionally: treats coordinates as planar (degrees),
  # matching the pa_min_dist_deg parameter name and unit.
  occ_st <- sf::st_as_sf(x = occ, coords = c("x", "y"))
  pa_st  <- sf::st_as_sf(x = pa,  coords = c("x", "y"))

  close <- lengths(sf::st_is_within_distance(x = pa_st, y = occ_st, dist = dist)) > 0

  return(pa[!close, , drop = FALSE])
}

#-------------------------------------------------------------------------------

# Thinning points on a grid: one random point per grid cell
# pts  : data frame with columns "x", "y"
# cell : grid cell size in degrees

grid_thin <- function (pts, cell) {

  pts <- pts[sample(nrow(pts)), , drop = FALSE]
  key <- paste(floor(pts$x / cell), floor(pts$y / cell))

  return(pts[!duplicated(key), , drop = FALSE])
}

#-------------------------------------------------------------------------------

# Prediction sets
# "avg"                 : average month over years_window (12 layers)
# year_last_complete    : each month of the most recent complete year
# year_running          : each month of the running year (only months with data)

prediction_sets <- function () {

  rbind(
    data.frame(set = "avg",                        year = NA_integer_,         month = 1:12),
    data.frame(set = as.character(year_last_complete), year = year_last_complete, month = 1:12),
    data.frame(set = as.character(year_running),    year = year_running,        month = 1:12)
  )
}

# file of a prediction layer
# set : "avg" or a year; var : one row of env_vars; month : 1-12
# (static variables have one layer for all sets & months)
layer_path <- function (set, var, month) {
  if (var$temporal == "static") return(file.path(dir_layers, "static", paste0(var$name, ".tif")))
  file.path(dir_layers, set, sprintf("%s_%02d.tif", var$name, month))
}

#-------------------------------------------------------------------------------

# File-system friendly species name, e.g. "Accipiter nisus" -> "Accipiter_nisus"

sp_file <- function (sp) gsub(pattern = " ", replacement = "_", x = sp)


#-------------------------------------------------------------------------------

# TRUE if a biomod2 (ensemble) modeling object contains at least one model
# (biomod2 returns "none" when no model could be built)

has_models <- function (bm) {
  if (is.null(bm)) return(FALSE)
  built <- biomod2::get_built_models(bm)
  return(length(built) > 0 && !all(built == "none"))
}

################################################################################
