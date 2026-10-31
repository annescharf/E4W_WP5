### E4Warning
### Habitat suitability of European birds by month
### 11 - Predictions: the code shared by 11a, 11b and 11c (not run directly)
### Authors: Anne K Scharf
### Based on scripts_old/09_E4W_array_GlobusData.R
###
### Summary:
###   Sourced by the three prediction scripts, each of which sets pred_set first:
###     11a_predict_avg.R           pred_set = "avg"        average month over years_window
###     11b_predict_year_last.R     pred_set = year_last_complete
###     11c_predict_year_running.R  pred_set = year_running (only months with layers)
###   Per species and calendar month with an ensemble model from 09, projects habitat
###   suitability onto the prediction layers of pred_set from 08. With a PCA, the
###   transformation saved in 09 is applied unchanged. The ensemble is projected from
###   the single models it keeps (allRun, see 09).
###   Pixels outside the species' BirdLife range (native + introduced) + mask_buffer_km
###   (200 km) are set to NA, using the mask of 10c (data/range_masks/<species>.tif).
###   Only the extent of the mask is projected (the layers are cropped to it first, then
###   the map is extended back to the full grid): species with small ranges take a
###   fraction of the time. A range that does not reach the study area gives an all-NA
###   map without projection. Species without a BirdLife range (has_range = FALSE in
###   range_masks.csv) are not masked and projected on the full grid.
###
###   What is run: the same list of species x months as 09 (model_months() in funcs.R)
###   is split into n_tasks slices (slice i: entries i, i + n_tasks, ...). Each slice
###   runs n_proc species x months at a time (mclapply), one per core. Skipped:
###     - months without a model (09: no model, or species excluded by 09b)
###     - months whose map exists (overwrite = FALSE), so a slice can simply be resubmitted
###     - months of the set without any prediction layer yet (running year; made by a
###       later run once 08 has made their layers)
###   Each species x month writes its own log, dir_maps/logs/<set>/<species>_m<MM>_log.txt,
###   ending with a line "RESULT: ..." (ok / no layers / ERROR); 11d_check_predictions.R
###   reads them. terra gets a share of the job memory (memmax) and a temporary folder
###   per species x month in dir_maps/tmp/, deleted when done.
###   The three scripts can run at the same time: each set has its own biomod2
###   projection folder (proj_pred_<set>), log folder and map folder.
###
### HPC: Yes — via 11a/11b/11c and their .slrm (whole nodes, see there).
###
### Input:
###   dir_models/<species>/m<MM>_model.rds + its biomod2 folder (09). biomod2 stores
###                                     the absolute path of the folder it ran in; 11
###                                     points the objects to the folder of the model
###                                     file instead, so the models can be moved/copied
###   dir_layers/<set>/<variable>_<MM>.tif, dir_layers/static/ (08)
###   dir_range_masks/<species>.tif, range_masks.csv (10c)
###   presence_months_file (04a), excl_file (03a/03c/09b): the same list as 09
###
### Output:
###   dir_maps/<set>/<species_file>_<MM>.tif
###   Habitat suitability 0–1000 (biomod2 scale; divide by 1000 for 0–1), INT2U.

if (!exists("pred_set")) stop("pred_set is not set — run 11a, 11b or 11c, not 11_predict_core.R")
pred_set <- as.character(pred_set)

message("  Set ", pred_set, ": projects each ensemble model onto the prediction layers of")
message("  this set; pixels outside the BirdLife range + ", mask_buffer_km, " km (10c) are NA.")
message("  Output: ", file.path(dir_maps, pred_set), "/<species>_<MM>.tif  (habitat suitability 0-1000).")

library(biomod2)
library(terra)
library(parallel)

# packages of the algorithms (mod_algos): biomod2 calls predict() on the stored
# models, which needs their predict methods (in 09 they were loaded while fitting;
# without them e.g. MAXNET fails: "no applicable method for 'predict' ... maxnet")
for (p in c("mgcv", "gbm", "maxnet", "randomForest"))   # GAM, GBM, MAXNET, RFd (GLM: stats)
  suppressPackageStartupMessages(loadNamespace(p))

# arguments: slice number, number of slices, number of parallel processes
args    <- commandArgs(trailingOnly = TRUE)
task    <- if (length(args) >= 1) suppressWarnings(as.integer(args[1])) else 1L
n_tasks <- if (length(args) >= 2) suppressWarnings(as.integer(args[2])) else 1L
n_proc  <- if (length(args) >= 3) suppressWarnings(as.integer(args[3])) else 1L
if (anyNA(c(task, n_tasks, n_proc)) || task < 1 || task > n_tasks || n_proc < 1)
  stop("Arguments must be: slice number (1 to n_tasks), n_tasks, n_proc; got: ", paste(args, collapse = " "))
message("  Slice ", task, " of ", n_tasks, ", ", n_proc, " parallel process(es).")

# terra's memfrac refers to the RAM of the whole node, not to the SLURM limit; give
# each process an explicit share of the job memory (locally terra's default)
mem_job_mb <- as.numeric(Sys.getenv("SLURM_MEM_PER_NODE", unset = NA))
mem_proc_gb <- if (is.na(mem_job_mb)) NA else 0.5 * mem_job_mb / 1024 / n_proc

dir_logs <- file.path(dir_maps, "logs", pred_set)
dir_tmp  <- file.path(dir_maps, "tmp")
dir.create(dir_logs, recursive = TRUE, showWarnings = FALSE)
dir.create(dir_tmp,  recursive = TRUE, showWarnings = FALSE)
dir.create(file.path(dir_maps, pred_set), recursive = TRUE, showWarnings = FALSE)

#-------------------------------------------------------------------------------

# Range masks (10c)

mask_csv <- file.path(dir_range_masks, "range_masks.csv")
if (!file.exists(mask_csv)) stop(mask_csv, " not found — run 10c first.")
range_masks <- read.csv(file = mask_csv, stringsAsFactors = FALSE)
# masks made with another buffer than mask_buffer_km (e.g. before it was changed)
wrong_buf <- range_masks$has_range %in% TRUE & !(range_masks$buffer_km %in% mask_buffer_km)
if (is.null(range_masks$buffer_km) || any(wrong_buf))
  stop("range masks of 10c not made with mask_buffer_km = ", mask_buffer_km, " km (",
       if (is.null(range_masks$buffer_km)) "no buffer_km in " else paste0(sum(wrong_buf), " species in "),
       mask_csv, ") — run 10c first.")

#-------------------------------------------------------------------------------

# Species x months: the same list and slices as 09

presence_months <- if (file.exists(presence_months_file)) readRDS(presence_months_file) else NULL

files <- list.files(path = dir_occ_annot, pattern = "\\.rds$")
files <- drop_excluded(files = files, keep_reason = reason_no_model)

todo <- model_months(files = files, presence_months = presence_months)
message("  ", nrow(todo), " species x months in total.")

todo$slice <- (seq_len(nrow(todo)) - 1) %% n_tasks + 1
todo <- todo[todo$slice == task, ]

todo$model_file <- file.path(dir_models, sp_file(todo$species), sprintf("m%02d_model.rds", todo$month))
todo$log_file   <- file.path(dir_logs, sprintf("%s_m%02d_log.txt", sp_file(todo$species), todo$month))
todo$map_file   <- file.path(dir_maps, pred_set, sprintf("%s_%02d.tif", sp_file(todo$species), todo$month))

has_model  <- file.exists(todo$model_file)
has_layers <- set_month_has_layers(set = pred_set, month = todo$month)
done       <- file.exists(todo$map_file) & !overwrite

message("  This slice: ", nrow(todo), " species x months, ", sum(!has_model), " without a model, ",
        sum(has_model & !has_layers), " without layers yet, ",
        sum(has_model & has_layers & done), " with a map, ",
        sum(has_model & has_layers & !done), " to project.")
todo <- todo[has_model & has_layers & !done, ]
todo <- todo[order(todo$n, decreasing = TRUE), ]

#-------------------------------------------------------------------------------

# Map of one species x month; returns "ok" or "no layers: ..."

predict_month <- function (sp, mon, model_file, map_file) {

  mod <- readRDS(model_file)

  # environmental layers for the variables this model was trained on
  var_idx <- which(env_vars$name %in% mod$vars)
  paths   <- vapply(X         = var_idx,
                    FUN       = function(v) layer_path(set = pred_set, var = env_vars[v, ], month = mon),
                    FUN.VALUE = character(1))
  names(paths) <- env_vars$name[var_idx]
  if (!all(file.exists(paths)))               # e.g. a variable of the running year not yet available
    return(paste0("no layers: ", paste(names(paths)[!file.exists(paths)], collapse = ", "),
                  " missing for set ", pred_set, " (made by a later run)"))

  # range mask of 10c, NULL = species without a BirdLife range (not masked)
  mrow <- range_masks[range_masks$species == sp, ]
  if (nrow(mrow) == 0 || is.na(mrow$has_range[1]))
    stop("no range mask for ", sp, " in ", mask_csv, " — run 10c")
  mask_file <- file.path(dir_range_masks, paste0(sp_file(sp), ".tif"))
  if (mrow$has_range[1] && !file.exists(mask_file))
    stop("range mask ", mask_file, " missing — run 10c")
  if (!mrow$has_range[1]) message("no BirdLife range for ", sp, " — map is not masked")
  range_mask <- if (mrow$has_range[1]) rast(mask_file) else NULL

  # biomod2 objects of 09: they store the absolute path of the folder 09 ran in;
  # use the folder of the model file instead (works after moving / copying the models)
  em <- mod$model_ens_bm
  em@dir.name <- dirname(model_file)
  out_file <- file.path(em@dir.name, em@sp.name, paste0(em@sp.name, ".", em@modeling.id, ".models.out"))
  if (!file.exists(out_file)) stop("biomod2 file ", out_file, " not found")
  model_bm <- get(load(out_file))
  model_bm@dir.name <- em@dir.name

  env <- rast(paths)
  names(env) <- env_vars$name[var_idx]
  env  <- env[[mod$vars]]
  grid <- rast(env[[1]])                       # the full grid of the maps (empty)
  map_name <- sprintf("%s_%s_%02d", sp_file(sp), pred_set, mon)

  # range mask on the grid of the layers; the layers are cropped to the extent of the
  # mask, so only that part is projected (terra / biomod2 predict every cell of the
  # extent, also NA cells, so cropping is what saves the time)
  if (!is.null(range_mask)) {
    m <- resample(x = range_mask, y = grid, method = "near")
    if (global(x = m, fun = "notNA")[[1]] == 0) {
      message("range + ", mask_buffer_km, " km does not reach the study area — map is all NA")
      write_map(map = setNames(object = init(x = grid, fun = NA), nm = map_name), map_file = map_file)
      return("ok (all NA: range outside the study area)")
    }
    m   <- trim(x = m)
    env <- crop(x = env, y = m)
    message("projecting ", round(100 * ncell(m) / ncell(grid)), " % of the grid (extent of the range mask)")
  }

  message("set ", pred_set, ": projecting")

  # apply the PCA of the model
  if (!is.null(mod$pca)) {
    env <- predict(object = env, model = mod$pca, index = seq_len(mod$n_pc))
    names(env) <- paste0("PC", seq_len(mod$n_pc))
  }

  # projection of the single models kept in the ensemble, then of the ensemble;
  # the projection folder of an earlier, killed run is removed first
  proj_name <- paste0("pred_", pred_set)
  proj_dir  <- file.path(em@dir.name, em@sp.name, paste0("proj_", proj_name))
  unlink(x = proj_dir, recursive = TRUE)
  dir.create(proj_dir, recursive = TRUE, showWarnings = FALSE)   # biomod2 does not create it

  proj_bm <- BIOMOD_Projection(bm.mod              = model_bm,
                               proj.name           = proj_name,
                               new.env             = env,
                               models.chosen       = get_kept_models(em),
                               build.clamping.mask = FALSE,
                               output.format       = ".tif")

  proj_ens_bm <- BIOMOD_EnsembleForecasting(bm.em         = em,
                                            bm.proj       = proj_bm,
                                            models.chosen = "all",
                                            output.format = ".tif")

  map <- rast(proj_ens_bm@proj.out@link[1])[[1]]
  names(map) <- map_name

  # mask: pixels outside the buffered BirdLife range → NA; then back to the full grid,
  # so all maps have the same extent
  if (!is.null(range_mask)) {
    map <- mask(x = map, mask = m)
    map <- extend(x = map, y = grid)
    if (!compareGeom(x = map, y = grid, stopOnError = FALSE)) stop("map does not match the grid of the layers")
  }

  write_map(map = map, map_file = map_file)
  unlink(x = proj_dir, recursive = TRUE)
  "ok"
}

# temporary name first: a job killed mid-write leaves no broken map (which would be
# skipped as done in the next run)
write_map <- function (map, map_file) {
  tmp_file <- sub(pattern = "\\.tif$", replacement = "_part.tif", x = map_file)
  writeRaster(x         = map,
              filename  = tmp_file,
              overwrite = TRUE,
              datatype  = "INT2U",
              gdal      = c("COMPRESS=DEFLATE", "PREDICTOR=2"))
  if (!file.rename(from = tmp_file, to = map_file)) stop("could not rename ", tmp_file)
}

#-------------------------------------------------------------------------------

# Runs entry k of todo: the output goes to the month's log file, the job log gets one
# line with the result and the duration

run_one <- function (k) {

  sp  <- todo$species[k]
  mon <- todo$month[k]
  t0  <- Sys.time()

  con <- file(todo$log_file[k], open = "wt")
  sink(file = con)
  sink(file = con, type = "message")

  # own temporary folder for terra (biomod2 and the PCA write large temporary rasters)
  tmp <- file.path(dir_tmp, sprintf("%s_%s_m%02d", pred_set, sp_file(sp), mon))
  dir.create(tmp, showWarnings = FALSE)
  terraOptions(tempdir = tmp, progress = 0)
  if (!is.na(mem_proc_gb)) terraOptions(memmax = mem_proc_gb)

  status <- tryCatch(predict_month(sp = sp, mon = mon, model_file = todo$model_file[k],
                                   map_file = todo$map_file[k]),
                     error = function(e) paste("ERROR:", conditionMessage(e)))

  # last line of the log, read by 11d (no RESULT line: the process was killed)
  message("RESULT: ", status)

  sink(type = "message")
  sink()
  close(con)
  unlink(x = tmp, recursive = TRUE)

  line <- sprintf("%s, month %d: %s (%.1f min)", sp, mon, status,
                  as.numeric(difftime(Sys.time(), t0, units = "mins")))
  message(line)
  return(line)
}

t_start <- Sys.time()

# one process per species x month, started as soon as a core is free (mc.preschedule = FALSE)
res <- mclapply(X = seq_len(nrow(todo)), FUN = run_one, mc.cores = n_proc, mc.preschedule = FALSE)

# a process killed from outside (e.g. out of memory) returns NULL or an error object
died <- vapply(res, function(r) !is.character(r), logical(1))
for (k in which(died))
  message(todo$species[k], ", month ", todo$month[k],
          ": ERROR: the R process ended without result (out of memory?)")

n_failed <- sum(died) + sum(grepl(": ERROR: ", unlist(res[!died]), fixed = TRUE))
message("  Done in ", round(as.numeric(difftime(Sys.time(), t_start, units = "hours")), 2), " h: ",
        nrow(todo), " species x months, ", n_failed, " failed.")

# non-zero exit status, so failed tasks show up as FAILED in SLURM (sacct)
if (n_failed > 0) quit(save = "no", status = 1)

################################################################################
