################################################################################
### Eu4Warning - pipeline v2
### v05 - Predictions from the saved models (no refitting)
###
### For every species and modelled calendar month, a map (suitability 0-1000) is made for each
### prediction set (v00_config.R, pred_sets):
###   avg                  average month of years_window
###   <last complete year> that month of the most recent complete year
###   <running year>       that month of the running year, if all its monthly layers exist
### Annual layers of a year not on hand come from the closest year (env_path in v00_config.R).
### A map is (re)made when it is missing or older than one of its layers, so after new data
### (e.g. a new month of the running year): v02 -> v05 -> v06, and only the new maps are made.
### Months without a model get no map (they are "not modelled", not "unsuitable").
###
### Output: <dir_maps>/<set>/<Genus_species>_<MM>.tif (INT2U, 0-1000), <dir_check>/maps_made.csv
###
### Rscript scripts/v2/v05_predict.R        all species;  Rscript scripts/v2/v05_predict.R 5   species number 5

source("scripts/v2/v00_config.R")
suppressPackageStartupMessages({ library(gbm); library(parallel) })

# the model functions of v04 (from "strip_glm" to "ensemble")
src <- readLines("scripts/v2/v04_fit_models.R")
eval(parse(text = src[grep("^strip_glm <- function", src):(grep("^one_month <- function", src) - 1)]))

f_mask  <- file.path(dir_env, "mask.tif")
sp_tab  <- fread(file.path(dir_occ, "species.csv"))
species <- sp_tab[model == TRUE][order(-n_cellyears), species]       # same order as v04
for (s in pred_sets) dir.create(file.path(dir_maps, s), showWarnings = FALSE)

pred_fun <- function (model, data, ...) {
  as.integer(round(1000 * ensemble(pm = predict_models(fm = model$fm, newdata = data), wts = model$wts)))
}

predict_species <- function (sp) {
  f_mod <- file.path(dir_mod, paste0(sp_file(sp), ".rds"))
  if (!file.exists(f_mod)) return(data.table(species = sp, set = NA, month = NA, status = "no model file"))
  terraOptions(memfrac = 0.1, progress = 0)
  x   <- readRDS(f_mod)
  log <- list()
  for (m in 1:12) {
    r <- x$months[[m]]
    if (is.null(r$status) || r$status != "modelled") next
    for (s in pred_sets) {
      out <- file.path(dir_maps, s, sprintf("%s_%02d.tif", sp_file(sp), m))
      if (!set_month_ready(set = s, month = m)) { log[[length(log) + 1]] <- data.table(species = sp, set = s, month = m, status = "no layers"); next }
      f_in <- c(vapply(X = r$models$vars, FUN = env_path, FUN.VALUE = "", set = s, month = m), f_mask)
      if (file.exists(out) && !overwrite && file.mtime(out) > max(file.mtime(f_in))) next
      stk <- rast(f_in)
      names(stk) <- c(r$models$vars, "mask")
      predict(object = stk, model = list(fm = r$models, wts = r$weights), fun = pred_fun, na.rm = TRUE,
              filename = out, overwrite = TRUE,
              wopt = list(datatype = "INT2U", names = sprintf("%s_%s_%02d", sp_file(sp), s, m),
                          gdal = c("COMPRESS=DEFLATE", "PREDICTOR=2")))
      log[[length(log) + 1]] <- data.table(species = sp, set = s, month = m, status = "made")
    }
  }
  rbindlist(log)
}

todo <- items_to_run(species)
t0   <- Sys.time()
res  <- mclapply(X = todo, mc.cores = n_cores, mc.preschedule = FALSE, FUN = function(sp)
  tryCatch(predict_species(sp), error = function(e) data.table(species = sp, set = NA, month = NA,
                                                               status = paste("error:", conditionMessage(e)))))
res  <- rbindlist(lapply(X = seq_along(res), FUN = function(i)
  if (is.data.frame(res[[i]])) res[[i]] else data.table(species = todo[i], set = NA, month = NA, status = "worker failed (memory?)")),
  fill = TRUE)
f_log <- file.path(dir_check, "maps_made.csv")
fwrite(x = res, file = f_log, append = file.exists(f_log))
message("finished in ", round(difftime(Sys.time(), t0, units = "hours"), 2), " h")
print(res[, .N, by = .(set, status)])

################################################################################
