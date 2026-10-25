### Eu4Warning
### Habitat suitability of European birds by month
### 09 - Model fitting: one ensemble model per species & calendar month
### Authors: Safi K.
### Based on scripts_old/09_E4W_array_GlobusData.R
###
###
### Summary:
###   Per species and calendar month: fits a biomod2 ensemble of GAM, GBM, GLM,
###   MAXNET and RF models on presences (07) and target-group background
###   pseudo-absences (07).  A PCA is applied when more than one variable is
###   available.  The ensemble is built by TSS-weighted mean of models whose TSS
###   on independent test data meets a threshold (mod_tss_start, lowered in steps
###   of mod_tss_step until mod_tss_min is reached).  The model object, PCA and
###   full evaluation metrics are saved per species × month.
###
### HPC: Yes — one SLURM array job per species; each job loops over all months.
###
### Run for all species:              Rscript scripts/09_fit_models.R
### Run for species number i (SLURM): Rscript scripts/09_fit_models.R i
###
### Key references:
###   Elith, J., Graham, C.H., Anderson, R.P., Dudík, M., Ferrier, S.,
###     Guisan, A., Hijmans, R.J., Huettmann, F., Leathwick, J.R., Lehmann, A.,
###     Li, J., Lohmann, L.G., Loiselle, B.A., Manion, G., Moritz, C.,
###     Nakamura, M., Nakazawa, Y., Overton, J.McC., Peterson, A.T.,
###     Phillips, S.J., Richardson, K.S., Scachetti-Pereira, R., Schapire, R.E.,
###     Soberón, J., Williams, S., Wisz, M.S. & Zimmermann, N.E. (2006).
###     Novel methods improve prediction of species' distributions from
###     occurrence data. Ecography, 29(2), 129–151.
###     doi:10.1111/j.2006.0906-7590.04596.x
###   Araújo, M.B. & New, M. (2007). Ensemble forecasting of species
###     distributions. Trends in Ecology & Evolution, 22(1), 42–47.
###     doi:10.1016/j.tree.2006.09.010
###   Allouche, O., Tsoar, A. & Kadmon, R. (2006). Assessing the accuracy of
###     species distribution models: prevalence, kappa and the true skill
###     statistic (TSS). Journal of Applied Ecology, 43(6), 1223–1232.
###     doi:10.1111/j.1365-2664.2006.01214.x
###   Thuiller, W., Lafourcade, B., Engler, R. & Araújo, M.B. (2009).
###     BIOMOD – A platform for ensemble forecasting of species distributions.
###     Ecography, 32(3), 369–373. doi:10.1111/j.1600-0587.2008.05742.x

# Per species & calendar month:
# - presences (06) & pseudo-absences (07) with their environment closest in time;
#   points without complete environmental data are dropped
# - with 2 or more variables: PCA on the points, keeping components with eigenvalue > 1;
#   the PCA is saved and applied unchanged to the prediction layers in 11
# - random split into training & independent test data (mod_test_perc)
# - biomod2: GAM, GBM, GLM, MAXNET, RF with mod_cv_rep cross-validation repeats
#   (MAXNET replaces MAXENT of the old scripts; it needs no Java/maxent.jar)
# - ensemble: TSS-weighted mean of the models with TSS >= threshold; the threshold starts
#   at mod_tss_start and is lowered until an ensemble can be built
#
# Output:
# - dir_models/<species>/        biomod2 model files
# - dir_models/<species>/m<MM>_model.rds   ensemble model, PCA & variables (used by 11)
# - dir_eval/<species>_m<MM>.rds           evaluation of single & ensemble models, or the reason
#                                          why no model was made (used by 12)
#
# Run for all species:              Rscript scripts/09_fit_models.R
# Run for species number i (SLURM): Rscript scripts/09_fit_models.R i

source("scripts/00_config.R")

message("=== 09_fit_models.R ===")
message("  Fits a biomod2 ensemble (GAM, GBM, GLM, MAXNET, RF) per species & month.")
message("  Uses TSS-weighted mean ensemble; threshold lowered until ensemble builds.")
message("  Output: dir_models/<species>/m<MM>_model.rds + dir_eval/<species>_m<MM>.rds")
message("  HPC: Yes — one SLURM array job per species.")

library(biomod2)

dir.create(dir_models, recursive = TRUE, showWarnings = FALSE)
dir.create(dir_eval,   recursive = TRUE, showWarnings = FALSE)

files <- list.files(path = dir_occ_annot, pattern = "\\.rds$")

for (f in items_to_run(files)) {

  sp  <- species_from_file(f)
  Obs <- readRDS(file.path(dir_occ_annot, f))
  PA  <- readRDS(file.path(dir_pa, f))

  # only the variables that are actually present as columns (annotate_env skips
  # variables whose raster files were not on disk when 06 and 07 ran)
  vars <- intersect(env_vars$name, names(Obs))

  dir_sp <- file.path(dir_models, sp_file(sp))
  dir.create(dir_sp, showWarnings = FALSE)

  for (mon in sort(unique(Obs$month))) {

    mm         <- sprintf("%02d", mon)
    model_file <- file.path(dir_sp, paste0("m", mm, "_model.rds"))
    eval_file  <- file.path(dir_eval, paste0(sp_file(sp), "_m", mm, ".rds"))

    if (file.exists(eval_file) && !overwrite) next

    message(sp, ", month ", mon)

    # keep the reason if no model can be made
    skip <- function (reason) {
      message("  no model: ", reason)
      saveRDS(object = list(species = sp, month = mon, status = reason), file = eval_file)
    }

    #---------------------------------------------------------------------------

    # Data

    dat <- rbind(data.frame(pa = 1, Obs[Obs$month == mon, c("x", "y", vars)]),
                 data.frame(pa = 0, PA[PA$month == mon, c("x", "y", vars)]))

    dat <- dat[complete.cases(dat), ]

    n_pres <- sum(dat$pa == 1)
    n_abs  <- sum(dat$pa == 0)

    if (n_pres < mod_min_presences) { skip("too few presences with environmental data"); next }

    #---------------------------------------------------------------------------

    # PCA (only with 2 or more variables)

    if (length(vars) > 1) {
      pca  <- prcomp(x = dat[, vars], center = TRUE, scale. = TRUE)
      n_pc <- max(1, sum(pca$sdev^2 > 1))
      expl <- as.data.frame(predict(object = pca, newdata = dat[, vars]))[, seq_len(n_pc), drop = FALSE]
    } else {
      pca  <- NULL
      n_pc <- NA
      expl <- dat[, vars, drop = FALSE]
    }

    # MAXNET fails with a single input variable (CRAN version of maxnet)
    algos <- if (ncol(expl) == 1) setdiff(mod_algos, "MAXNET") else mod_algos

    #---------------------------------------------------------------------------

    # Training & testing data (at least 2 presences in the testing data, up to 5 tries)

    set.seed(seed)
    for (k in 1:5) {
      test <- sample(nrow(dat), size = round(mod_test_perc * nrow(dat)))
      if (sum(dat$pa[test]) >= 2) break
    }
    if (sum(dat$pa[test]) < 2) { skip("too few presences in the testing data"); next }

    #---------------------------------------------------------------------------

    # Single models

    data_bm <- BIOMOD_FormatingData(resp.name     = paste0(sp_file(sp), "_m", mm),
                                    resp.var      = dat$pa[-test],
                                    resp.xy       = dat[-test, c("x", "y")],
                                    expl.var      = expl[-test, , drop = FALSE],
                                    eval.resp.var = dat$pa[test],
                                    eval.resp.xy  = dat[test, c("x", "y")],
                                    eval.expl.var = expl[test, , drop = FALSE],
                                    dir.name      = dir_sp,
                                    data.type     = "binary",
                                    na.rm         = TRUE)

    model_bm <- tryCatch(
      BIOMOD_Modeling(bm.format    = data_bm,
                      modeling.id  = "AllModels",
                      models       = algos,
                      CV.strategy  = "random",
                      CV.nb.rep    = mod_cv_rep,
                      CV.perc      = mod_cv_perc,
                      OPT.strategy = "bigboss",
                      metric.eval  = mod_metrics,
                      var.import   = 3,
                      seed.val     = seed),
      error = function(e) { message("  ", conditionMessage(e)); NULL })

    if (!has_models(model_bm)) { skip("single models failed"); next }

    #---------------------------------------------------------------------------

    # Ensemble model (lower the TSS threshold until an ensemble can be built)

    model_ens_bm <- NULL
    thres        <- mod_tss_start

    while (thres >= mod_tss_min) {
      model_ens_bm <- tryCatch(
        BIOMOD_EnsembleModeling(bm.mod               = model_bm,
                                models.chosen        = "all",
                                em.by                = "all",
                                em.algo              = "EMwmean",
                                metric.select        = "TSS",
                                metric.select.thresh = thres,
                                metric.eval          = mod_metrics,
                                var.import           = 3,
                                seed.val             = seed),
        error = function(e) NULL)
      if (has_models(model_ens_bm)) break
      model_ens_bm <- NULL
      thres        <- thres - mod_tss_step
    }

    if (is.null(model_ens_bm)) { skip("no single model reached the TSS threshold"); next }

    #---------------------------------------------------------------------------

    # Keeping the model & evaluation data

    saveRDS(object = list(species = sp, month = mon, vars = vars, pca = pca, n_pc = n_pc,
                          model_ens_bm = model_ens_bm),
            file   = model_file)

    saveRDS(object = list(species         = sp,
                          month           = mon,
                          status          = "ok",
                          n_pres          = n_pres,
                          n_abs           = n_abs,
                          n_pc            = n_pc,
                          tss_thresh      = thres,
                          models_eval     = get_evaluations(model_bm),
                          ens_models_eval = get_evaluations(model_ens_bm),
                          ens_models_kept = get_kept_models(model_ens_bm),
                          var_importance  = get_variables_importance(model_bm)),
            file   = eval_file)
  }
}

################################################################################
