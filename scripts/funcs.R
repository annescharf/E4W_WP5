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

# Species files without the species excluded in the exclusion table (excl_file, from
# 03a/03c), so that outputs of earlier steps written before a species was excluded
# are not processed further. Species missing from the table are kept (with a warning).
# Stops if the table does not exist.
# keep_reason : species excluded for these reasons are kept anyway (09 and 09b keep the
#               species that 09b excluded, reason_no_model, so their list and slices
#               do not change when the table is updated)

# reason given by 09b to species without a model in any month
reason_no_model <- "no month with a model (09)"

drop_excluded <- function (files, table = excl_file, keep_reason = NULL) {

  if (!file.exists(table)) stop("Exclusion table '", table, "' not found — run 03a and 03c first.")
  excl <- readRDS(table)

  excl$exclusion[excl$reason %in% keep_reason] <- FALSE
  flag <- excl$exclusion[match(basename(files), excl$file)]
  if (any(is.na(flag)))
    message("  WARNING: ", sum(is.na(flag)), " species not in the exclusion table ",
            "(re-run 03a if the GBIF folder changed); they are processed.")
  if (any(flag, na.rm = TRUE))
    message("  Skipping ", sum(flag, na.rm = TRUE), " excluded species (", table, ").")

  return(files[is.na(flag) | !flag])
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
# "<name>_date" with the date of the layer the value comes from
#
# Layer closest in time:
#   monthly variables : same calendar month, nearest year (a missing month is NOT
#                       replaced by a neighbouring month, which would be another season)
#   annual variables  : nearest year
#   ties              : the earlier year
#   more than max_gap years away, or no layer at all: NA (and NA in "<name>_date")
# Value of a point, tried in this order until one is found:
#   1. the cell of the point in the closest layer
#   2. the mean of the valid cells around it (8 neighbours, on the layer's own grid:
#      ~1 km for the 1/120° layers, ~11 km for ERA5-Land) — records on the coast,
#      in harbours or on mudflats, where the land cell is empty
#   3. steps 1-2 in the next-closest layer (same calendar month for monthly
#      variables), up to max_gap years away — cloud gaps in NDVI or snow
#   Records more than one cell from land, or without a value in any layer within
#   max_gap years (e.g. polar night), stay NA.  Categorical variables (env_vars
#   $categorical) skip step 2.
# Every variable must have files on disk; otherwise the function stops, so that all
# species, and presences (06) and pseudo-absences (07b), get the same variables.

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
  xy        <- cbind(pts$x, pts$y)

  for (v in seq_len(nrow(vars))) {

    var   <- vars[v, ]
    files <- layer_files(var)   # sorted by date

    # candidate layers per point, closest in time first
    if (var$temporal == "static") {
      cand <- rep(list(1L), nrow(pts))
    } else {
      f_year  <- as.integer(format(files$date, "%Y"))
      f_month <- as.integer(format(files$date, "%m"))

      # per unique year x month, then matched back to the points
      key    <- paste(pts_year, pts_month)
      ukey   <- !duplicated(key)
      cand_u <- mapply(FUN = function(y, m) {
        if (is.na(y) || (var$temporal == "monthly" && is.na(m))) return(integer(0))
        cc  <- if (var$temporal == "monthly") which(f_month == m) else seq_along(f_year)
        gap <- abs(f_year[cc] - y)
        keep <- gap <= max_gap
        cc[keep][order(gap[keep], f_year[cc][keep])]   # ties: earlier year first
      }, pts_year[ukey], pts_month[ukey], SIMPLIFY = FALSE)
      cand <- cand_u[match(key, key[ukey])]
    }

    val  <- rep(NA_real_, nrow(pts))
    used <- rep(NA_integer_, nrow(pts))   # index of the layer the value comes from
    n_nb <- 0L                            # values from the neighbouring cells

    for (rank in seq_len(max(lengths(cand)))) {
      j <- vapply(cand, function(cc) if (length(cc) >= rank) cc[rank] else NA_integer_,
                  integer(1))
      j[!is.na(val)] <- NA_integer_       # only points still without a value

      # one raster at a time
      for (k in unique(j[!is.na(j)])) {
        idx <- which(j == k)
        r   <- terra::rast(files$path[k])
        val_k <- terra::extract(x = r, y = xy[idx, , drop = FALSE])[, 1]

        # empty cell: mean of the valid cells around it
        na_k <- which(is.na(val_k))
        if (length(na_k) > 0 && !isTRUE(var$categorical)) {
          cells <- terra::cellFromXY(object = r, xy = xy[idx[na_k], , drop = FALSE])
          in_r  <- !is.na(cells)
          if (any(in_r)) {
            adj   <- terra::adjacent(x = r, cells = cells[in_r], directions = 8)
            adj_c <- as.vector(adj)                 # NA/NaN outside the raster
            nb_v  <- rep(NA_real_, length(adj_c))
            ok_c  <- !is.na(adj_c)
            nb_v[ok_c] <- r[adj_c[ok_c]][, 1]
            nb    <- matrix(data = nb_v, nrow = nrow(adj))
            nb_mean <- rowMeans(x = nb, na.rm = TRUE)
            nb_mean[is.nan(nb_mean)] <- NA_real_
            val_k[na_k[in_r]] <- nb_mean
            n_nb <- n_nb + sum(!is.na(nb_mean))
          }
        }

        ok <- !is.na(val_k)
        val[idx[ok]]  <- val_k[ok]
        used[idx[ok]] <- k
      }
    }

    if (var$temporal != "static") pts[[paste0(var$name, "_date")]] <- files$date[used]
    pts[[var$name]] <- val

    n_later <- if (var$temporal == "static") 0L else
      sum(!is.na(used) & used != vapply(cand, function(cc) if (length(cc) > 0) cc[1] else NA_integer_, integer(1)), na.rm = TRUE)
    message(sprintf("  %-17s NA %5.1f %%  (filled: %d from neighbouring cells, %d from another year)",
                    var$name, 100 * mean(is.na(val)), n_nb, n_later))
  }

  return(pts)
}

#-------------------------------------------------------------------------------

# Thinning points on a grid: one random point per grid cell
# pts     : data frame with columns "x", "y" (longitude, latitude)
# cell_km : grid cell size in km, on the equal-area LAEA Europe projection (EPSG:3035)

grid_thin <- function (pts, cell_km) {

  pts <- pts[sample(nrow(pts)), , drop = FALSE]
  xy  <- sf::st_coordinates(sf::st_transform(x = sf::st_as_sf(x = pts, coords = c("x", "y"), crs = 4326),
                                             crs = 3035))
  key <- paste(floor(xy[, "X"] / (cell_km * 1000)), floor(xy[, "Y"] / (cell_km * 1000)))

  return(pts[!duplicated(key), , drop = FALSE])
}

#-------------------------------------------------------------------------------

# Species x months to model (09, 09b): the months with records of each species
# (n = number of records), without the months in which the species is absent from
# Europe (presence_months from 04a, as in 11), in a fixed order
# files : species files in dir_occ_annot (after drop_excluded())

model_months <- function (files, presence_months) {

  todo <- do.call(rbind, lapply(X = files, FUN = function(f) {
    n_mon <- table(readRDS(file.path(dir_occ_annot, f))$month)
    data.frame(file = rep(f, length(n_mon)), month = as.integer(names(n_mon)), n = as.integer(n_mon))
  }))

  if (!is.null(presence_months)) {
    absent    <- with(presence_months[presence_months$present %in% FALSE, ], paste(species, month))
    is_absent <- paste(species_from_file(todo$file), todo$month) %in% absent
    message("  ", sum(is_absent), " species x months with records but absent from Europe (04a): not modelled.")
    todo <- todo[!is_absent, ]
  }

  todo$species   <- species_from_file(todo$file)
  todo$eval_file <- file.path(dir_eval, sprintf("%s_m%02d.rds", sp_file(todo$species), todo$month))
  todo$log_file  <- file.path(dir_models, sp_file(todo$species), sprintf("m%02d_log.txt", todo$month))
  rownames(todo) <- NULL

  return(todo)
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

# TRUE for the months for which 08 made at least one prediction layer of the set
# (the running year: only the months with data so far); month : vector of 1-12
set_month_has_layers <- function (set, month) {
  have <- list.files(path = file.path(dir_layers, set), pattern = "_[0-9]{2}\\.tif$")
  sprintf("_%02d.tif", month) %in% unique(sub(pattern = ".*(_[0-9]{2}\\.tif)$", replacement = "\\1", x = have))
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
