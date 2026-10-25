### Eu4Warning
### Habitat suitability of European birds by month
### 11 - Predictions: habitat suitability maps
### Authors: Safi K.
### Based on scripts_old/09_E4W_array_GlobusData.R
###
### Summary:
###   Per species and calendar month (with an ensemble model from 09), projects
###   habitat suitability onto the prediction layers from 08 for three sets:
###     "avg"              – average month over years_window
###     year_last_complete – each month of the most recent complete year
###     year_running       – each month of the running year (where layers exist)
###   Only months flagged as present in Europe (04a) are projected.
###   After projection, pixels outside the species' BirdLife extant native + introduced range
###   + a 500 km buffer are set to NA (species cannot occur outside its range).
###   Range names are translated GBIF -> BirdLife with data/species_name_synonyms.csv.
###   With a PCA, the transformation saved in 09 is applied unchanged.
###
### HPC: Yes — one job per species (SLURM array).
###
### Output:
###   dir_maps/<set>/<species_file>_<MM>.tif
###   Habitat suitability 0–1000 (biomod2 scale; divide by 1000 for 0–1).
###   Pixels outside the 500 km-buffered BirdLife range are NA.
###
### Run for all species:              Rscript scripts/11_predict.R
### Run for species number i (SLURM): Rscript scripts/11_predict.R i

source("scripts/00_config.R")

message("=== 11_predict.R ===")
message("  Projects each ensemble model onto prediction layers for three sets")
message("  (avg, year_last_complete, year_running); masks pixels outside the")
message("  BirdLife range + 500 km buffer; skips months absent from Europe (04a).")
message("  Output: dir_maps/<set>/<species>_<MM>.tif  (habitat suitability 0-1000).")
message("  HPC: Yes — one SLURM array job per species.")

library(biomod2)
library(terra)
library(sf)

#-------------------------------------------------------------------------------

# BirdLife range polygons (for masking) — Europe-clipped version produced by 10a
botw_file <- botw_eu_file

# GBIF -> BirdLife names: botw_eu_file stores ranges under BirdLife names (10a
# translated them with this table), so the same translation is needed for the lookup
syn_file <- "data/species_name_synonyms.csv"
synonyms <- if (file.exists(syn_file)) {
  read.csv(file = syn_file, stringsAsFactors = FALSE, na.strings = "NA")
} else {
  message("  ", syn_file, " not found — using GBIF names as-is for the range lookup.")
  data.frame(gbif_name = character(), botw_name = character())
}
to_botw <- function(sp) {
  idx <- match(sp, synonyms$gbif_name)
  ifelse(!is.na(idx) & !is.na(synonyms$botw_name[idx]), synonyms$botw_name[idx], sp)
}

# presence-months table from 04a (all months present = TRUE since migration included)
pm_file <- "data/species_presence_months.rds"
presence_months <- if (file.exists(pm_file)) readRDS(pm_file) else NULL

sets  <- prediction_sets()
files <- list.files(path = dir_occ_annot, pattern = "\\.rds$")

for (f in items_to_run(files)) {

  sp     <- species_from_file(f)
  dir_sp <- file.path(dir_models, sp_file(sp))

  model_files <- list.files(path = dir_sp, pattern = "^m[0-9]{2}_model\\.rds$", full.names = TRUE)

  # load the BirdLife range for this species once (buffered 500 km, LAEA → WGS84)
  # origin 1 = native, 3 = introduced (e.g. parakeets, whose only European range is introduced)
  sp_range_buf <- tryCatch({
    raw <- st_read(dsn   = botw_file,
                   layer = "all_species",
                   query = sprintf("SELECT geom FROM all_species WHERE sci_name = '%s' AND presence = 1 AND origin IN (1, 3)",
                                   gsub(pattern = "'", replacement = "''", x = to_botw(sp))),
                   quiet = TRUE)
    if (nrow(raw) == 0) {
      message("  no BirdLife range for ", sp, " (", to_botw(sp), ") — maps are not masked")
      NULL
    } else {
      r_union <- st_union(raw)
      r_laea  <- st_transform(r_union, crs = 3035)
      r_buf   <- st_buffer(r_laea, dist = 500000)   # 500 km buffer
      st_transform(r_buf, crs = 4326)
    }
  }, error = function(e) { message("  range load failed: ", conditionMessage(e)); NULL })

  for (model_file in model_files) {

    mod <- readRDS(model_file)
    mm  <- sprintf("%02d", mod$month)

    # skip months where the species is not present in Europe (from 04a)
    if (!is.null(presence_months)) {
      pm_row <- presence_months[presence_months$species == sp & presence_months$month == mod$month, ]
      if (nrow(pm_row) > 0 && !pm_row$present[1]) {
        message(sp, ", month ", mod$month, ": absent from Europe — skipping")
        next
      }
    }

    for (set in sets$set[sets$month == mod$month]) {

      map_file <- file.path(dir_maps, set, paste0(sp_file(sp), "_", mm, ".tif"))
      if (file.exists(map_file) && !overwrite) next

      # environmental layers for the variables this model was trained on
      var_idx <- which(env_vars$name %in% mod$vars)
      paths   <- vapply(X         = var_idx,
                        FUN       = function(v) layer_path(set = set, var = env_vars[v, ], month = mod$month),
                        FUN.VALUE = character(1))
      names(paths) <- env_vars$name[var_idx]
      if (!all(file.exists(paths))) next

      message(sp, ", month ", mod$month, ", set ", set)

      env <- rast(paths)
      names(env) <- env_vars$name[var_idx]
      env <- env[[mod$vars]]

      # apply the PCA of the model
      if (!is.null(mod$pca)) {
        env <- predict(object = env, model = mod$pca, index = seq_len(mod$n_pc))
        names(env) <- paste0("PC", seq_len(mod$n_pc))
      }

      # projection of the single models kept in the ensemble, then of the ensemble
      em        <- mod$model_ens_bm
      proj_name <- paste0("pred_", set)
      proj_dir  <- file.path(em@dir.name, em@sp.name, paste0("proj_", proj_name))
      model_bm  <- get(load(file.path(em@dir.name, em@sp.name, paste0(em@sp.name, ".", em@modeling.id, ".models.out"))))

      dir.create(proj_dir, recursive = TRUE, showWarnings = FALSE)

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
      names(map) <- paste0(sp_file(sp), "_", set, "_", mm)

      # mask: pixels outside the 500 km-buffered BirdLife range → NA
      if (!is.null(sp_range_buf)) {
        mask <- rasterize(x = vect(sp_range_buf), y = map, field = 1, touches = TRUE)
        map[is.na(mask)] <- NA
      }

      dir.create(dirname(map_file), recursive = TRUE, showWarnings = FALSE)
      writeRaster(x        = map,
                  filename = map_file,
                  overwrite = TRUE,
                  datatype  = "INT2U",
                  gdal      = c("COMPRESS=DEFLATE", "PREDICTOR=2"))

      unlink(x = proj_dir, recursive = TRUE)
    }
  }
}

################################################################################
