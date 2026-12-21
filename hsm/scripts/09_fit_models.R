### E4Warning
### Habitat suitability of European birds by month
### 09 - Model fitting: one ensemble model per species & calendar month
### Authors: Anne K Scharf, Murat
### Based on scripts_old/09_E4W_array_GlobusData.R
###
###
### Summary:
###   Per species and calendar month: fits a biomod2 ensemble of GAM, GBM, GLM,
###   MAXNET and RFd (down-sampled random forest) models on the presences (06) and the
###   target-group background (07b), evaluated with spatial blocks, and saves the
###   ensemble model, the PCA and the evaluation per species × month.
###   The methods follow docs/decisions/methods_review_07b_09.md (2026-10-26):
###
###   - Months in which the species is absent from Europe (04a, presence_months_file)
###     are not fitted; 11 skips them as well.
###   - Points without complete environmental data are dropped; variables that do not
###     vary in a month (e.g. snow = 0 everywhere in summer) are left out for that month.
###   - PCA on the variables, keeping the components that explain mod_pca_var (95 %) of
###     the variance (instead of eigenvalue > 1, which kept too few). The PCA is saved
###     and applied unchanged to the prediction layers in 11.
###   - Spatial blocks of mod_block_km (100 km, on EPSG:3035): mod_test_perc (20 %) of the
###     blocks are kept back as independent test data, the remaining blocks are split
###     into mod_cv_folds (5) cross-validation folds. Blocks with and without presences
###     are assigned separately, so every fold and the test data get presences. Random
###     splits would overestimate model quality, as nearby records are correlated
###     (Roberts et al. 2017).
###   - Single models: one per algorithm and fold, plus one on all training data
###     ("allRun"), with biomod2's preset parameters (OPT.strategy = "bigboss"; no tuning).
###     RFd instead of RF: random forest with the background down-sampled in each tree,
###     which handles the many background points (Valavi et al. 2021). Presences and
###     background get the same total weight (biomod2 prevalence = 0.5).
###   - Ensemble: algorithms are selected by their MEAN cross-validation value of
###     mod_ens_metric (Boyce index); algorithms with a mean >= mod_ens_min are used, and
###     their models fitted on all training data are averaged, weighted by that mean.
###     (Selecting the best single cross-validation runs, as before, rewards chance.)
###   - Evaluation with mod_metrics (Boyce index, AUC, TSS) on the cross-validation
###     folds (single models) and on the test blocks (single and ensemble models). The
###     Boyce index is the recommended measure for presence-only data; TSS and AUC
###     computed with background instead of real absences are less reliable
###     (Leroy et al. 2018).
###   - Single-model files that the ensemble does not use are deleted, and the whole
###     biomod2 folder of a month without a model (disk space). Its evaluation is kept
###     in dir_eval, also for months where no algorithm reached mod_ens_min.
###
###   The data are GBIF presence-only records; using eBird complete checklists (with
###   real non-detections and observer effort) would be a stronger alternative, see the
###   note in the header of 07b_sample_pseudoabsences.R.
###
###   Species: the files in dir_occ_annot (from 06) minus the species marked
###   exclusion = TRUE in excl_file (data/species_exclusion.rds, 03a/03c). Species that
###   09b excluded because no month got a model are kept, so the slices stay the same
###   (their months are done and skipped).
###
###   What is run: the list of all species x months to model (months with records,
###   without the months the species is absent from Europe) is split into n_tasks
###   slices; slice i holds entries i, i + n_tasks, i + 2 n_tasks, ... (so every
###   slice gets large and small species). The species x months of a slice are fitted
###   n_proc at a time, each in its own R process on one core (parallel::mclapply,
###   biomod2 with nb.cpu = 1), the ones with most records first. Each species x month
###   writes its biomod2 output to its own log file, dir_models/<species>/m<MM>_log.txt;
###   the job log gets one line per species x month (result and duration).
###
###   A month is finished when its evaluation file exists (dir_eval); it is written
###   last and under a temporary name first, so a job killed mid-month redoes that
###   month on resubmission. An error in one month is reported, the other months
###   are still fitted, and the job ends with exit status 1 (FAILED in sacct).
###
###   Config: on the HPC (run from the parent of e4w/) e4w/scripts/00_config_hpc.R
###   is used, locally (run from the project folder) scripts/00_config.R.
###
### HPC: Yes — via scripts/09_fit_models.slrm: each SLURM array task takes a whole node
###   (72 cores) and fits one slice of the species x months, 72 at a time. Whole-node
###   jobs do not count against the CPU limit of the shared-node QOS (QOSGrpCpuLimit),
###   and fitting one month per core uses the cores fully.
###
### ---- Files and folders needed on the HPC (under /u/ascharf/) ----------------
###   geospatial_latest_updated.sif        <- Apptainer container (R with biomod2, mgcv,
###                                           gbm, maxnet, randomForest, doParallel),
###                                           in /u/ascharf/ (the folder sbatch is run from)
###   e4w/scripts/
###     00_config_hpc.R                    <- paths, env_vars, mod_* settings, overwrite
###     funcs.R                            <- drop_excluded(), has_models(), sp_file(),
###                                           species_from_file()
###     09_fit_models.R
###     09_fit_models.slrm                 <- SLURM submission script
###   e4w/data/
###     species_exclusion.rds              <- from 03a + 03c (excl_file)
###     species_presence_months.rds        <- from 04a (presence_months_file; optional:
###                                           without it all months with records are fitted)
###     occ_annotated/                     <- from 06, one .rds per species (dir_occ_annot)
###     pseudoabsences/                    <- from 07b, one .rds per species (dir_pa)
###   e4w/messages/                        <- SLURM log folder (mkdir -p e4w/messages)
###   (no environmental rasters: the points are already annotated)
###
###   Written: e4w/results/models/<species>/ (dir_models; biomod2 files + m<MM>_model.rds,
###   read by 11, which must run from the same folder because biomod2 stores the
###   relative path e4w/results/models/...) and e4w/results/evaluation/ (dir_eval, read by 12).
### ---------------------------------------------------------------------------
###
### Run (arguments: slice number i, number of slices n_tasks, parallel processes n_proc):
###   locally, all species, one process:  Rscript hsm/scripts/09_fit_models.R
###   locally, all species, 4 processes:  Rscript hsm/scripts/09_fit_models.R 1 1 4
###   SLURM array task i of 16, 72 proc.: Rscript e4w/scripts/09_fit_models.R i 16 72
###
### Key references:
###   Leroy, B. et al. (2018). Without quality presence–absence data, discrimination
###     metrics such as TSS can be misleading measures of model performance. Journal of
###     Biogeography, 45, 1994–2002. doi:10.1111/jbi.13402
###   Roberts, D.R. et al. (2017). Cross-validation strategies for data with temporal,
###     spatial, hierarchical, or phylogenetic structure. Ecography, 40, 913–929.
###     doi:10.1111/ecog.02881
###   Valavi, R., Elith, J., Lahoz-Monfort, J.J. & Guillera-Arroita, G. (2021). Modelling
###     species presence-only data with random forests. Ecography, 44, 1731–1742.
###   Valavi, R., Guillera-Arroita, G., Lahoz-Monfort, J.J. & Elith, J. (2022). Predictive
###     performance of presence-only species distribution models: a benchmark study with
###     reproducible code. Ecological Monographs, 92, e01486. doi:10.1002/ecm.1486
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

# Output:
# - dir_models/<species>/                  biomod2 model files
# - dir_models/<species>/m<MM>_model.rds   ensemble model, PCA & variables (used by 11)
# - dir_models/<species>/m<MM>_log.txt     log of the fit of that month
# - dir_eval/<species>_m<MM>.rds           evaluation of single & ensemble models, or the reason
#                                          why no model was made (used by 12)

# HPC jobs run from the parent of e4w/, local runs from the project folder
if (file.exists("e4w/scripts/00_config_hpc.R")) {
  source("e4w/scripts/00_config_hpc.R")
} else {
  source("hsm/scripts/00_config.R")
}

message("=== 09_fit_models.R ===")
message("  Fits a biomod2 ensemble (", paste(mod_algos, collapse = ", "), ") per species & month,")
message("  evaluated with spatial blocks; algorithms selected & weighted by mean CV ", mod_ens_metric, ".")
message("  Output: dir_models/<species>/m<MM>_model.rds + dir_eval/<species>_m<MM>.rds")
message("  HPC: Yes — one whole node per SLURM array task, one species x month per core (09_fit_models.slrm).")

library(biomod2)
library(sf)
library(parallel)

dir.create(dir_models, recursive = TRUE, showWarnings = FALSE)
dir.create(dir_eval,   recursive = TRUE, showWarnings = FALSE)

# arguments: slice number, number of slices, number of parallel processes
args    <- commandArgs(trailingOnly = TRUE)
task    <- if (length(args) >= 1) as.integer(args[1]) else 1L
n_tasks <- if (length(args) >= 2) as.integer(args[2]) else 1L
n_proc  <- if (length(args) >= 3) as.integer(args[3]) else 1L
if (anyNA(c(task, n_tasks, n_proc)) || task < 1 || task > n_tasks || n_proc < 1)
  stop("Arguments must be: slice number (1 to n_tasks), n_tasks, n_proc; got: ", paste(args, collapse = " "))
message("  Slice ", task, " of ", n_tasks, ", ", n_proc, " parallel process(es).")

# months in which each species is present in Europe (04a)
presence_months <- if (file.exists(presence_months_file)) readRDS(presence_months_file) else NULL
if (is.null(presence_months))
  message("  WARNING: ", presence_months_file, " not found (04a) — all months with records are fitted.")

files <- list.files(path = dir_occ_annot, pattern = "\\.rds$")
# species excluded after 06 ran; those excluded by 09b stay in, so the slices do not change
files <- drop_excluded(files = files, keep_reason = reason_no_model)
message("  ", length(files), " species.")

#-------------------------------------------------------------------------------

# Species x months to model (model_months() in funcs.R): months with records, without
# the months in which the species is absent from Europe (as in 11). The list is the
# same in every array task, so the slices do not overlap.

todo <- model_months(files = files, presence_months = presence_months)
message("  ", nrow(todo), " species x months in total.")

# this slice, without the months already done, the ones with most records first
todo$slice <- (seq_len(nrow(todo)) - 1) %% n_tasks + 1
todo <- todo[todo$slice == task, ]
done <- file.exists(todo$eval_file) & !overwrite
message("  This slice: ", nrow(todo), " species x months, ", sum(done), " already done, ",
        sum(!done), " to fit.")
todo <- todo[!done, ]
todo <- todo[order(todo$n, decreasing = TRUE), ]

#-------------------------------------------------------------------------------

# temporary name first: a job killed mid-write leaves no broken file
save_atomic <- function (object, file) {
  tmp_file <- paste0(file, ".part")
  saveRDS(object = object, file = tmp_file)
  file.rename(from = tmp_file, to = file)
}

# Fits one species x month; returns "ok", or the reason why no model was made
# f : file of the species in dir_occ_annot / dir_pa;  mon : calendar month

fit_month <- function (f, mon) {

  sp         <- species_from_file(f)
  mm         <- sprintf("%02d", mon)
  dir_sp     <- file.path(dir_models, sp_file(sp))
  model_file <- file.path(dir_sp, paste0("m", mm, "_model.rds"))
  eval_file  <- file.path(dir_eval, paste0(sp_file(sp), "_m", mm, ".rds"))

  # a model from an earlier run must not remain if this run ends without a model
  # (11 predicts from every m<MM>_model.rds it finds); nor its evaluation file, so that
  # 09b reports a month killed during fitting as killed, not with the earlier result
  # (only months being fitted get here: done months are skipped unless overwrite = TRUE)
  unlink(x = c(model_file, eval_file))

  # keep the reason if no model can be made
  # (...: further elements to keep, e.g. the CV values when no algorithm was good enough)
  skip <- function (reason, ...) {
    message("no model: ", reason)
    save_atomic(object = c(list(species = sp, month = mon, status = reason), list(...)), file = eval_file)
    return(paste("no model:", reason))
  }

  #-----------------------------------------------------------------------------

  # Data

  if (!file.exists(file.path(dir_pa, f))) stop("no pseudo-absences in ", dir_pa, " — run 07b first")

  Obs <- readRDS(file.path(dir_occ_annot, f))
  PA  <- readRDS(file.path(dir_pa, f))

  # all variables of env_vars must be columns of both (annotate_env stops if a variable
  # has no files); a missing one means the 06 or 07b output is from an older env_vars
  vars     <- env_vars$name
  miss_obs <- setdiff(vars, names(Obs))
  miss_pa  <- setdiff(vars, names(PA))
  if (length(miss_obs) > 0)
    stop(paste(miss_obs, collapse = ", "), " missing in ", dir_occ_annot, " — re-run 06 for this species")
  if (length(miss_pa) > 0)
    stop(paste(miss_pa, collapse = ", "), " missing in ", dir_pa, " — re-run 07b for this species")

  dat <- rbind(data.frame(pa = 1, Obs[Obs$month == mon, c("x", "y", vars)]),
               data.frame(pa = 0, PA[PA$month == mon, c("x", "y", vars)]))

  dat <- dat[complete.cases(dat), ]

  n_pres <- sum(dat$pa == 1)
  n_abs  <- sum(dat$pa == 0)
  message(sp, ", month ", mon, ": ", n_pres, " presences, ", n_abs, " background points")

  if (n_pres < mod_min_presences) return(skip("too few presences with environmental data"))
  if (n_abs == 0)                  return(skip("no background points with environmental data"))

  # variables that vary in this month (a constant variable, e.g. snow = 0 everywhere
  # in summer, cannot be scaled in the PCA and carries no information)
  vars_mon <- vars[vapply(vars, function(v) sd(dat[[v]]) > 0, logical(1))]
  if (length(vars_mon) == 0) return(skip("no environmental variable varies"))

  #-----------------------------------------------------------------------------

  # PCA (only with 2 or more variables): components explaining mod_pca_var of the variance

  if (length(vars_mon) > 1) {
    pca     <- prcomp(x = dat[, vars_mon], center = TRUE, scale. = TRUE)
    pca_var <- cumsum(pca$sdev^2) / sum(pca$sdev^2)
    n_pc    <- which(pca_var >= mod_pca_var - 1e-9)[1]
    pca_var <- pca_var[n_pc]
    expl    <- as.data.frame(predict(object = pca, newdata = dat[, vars_mon]))[, seq_len(n_pc), drop = FALSE]
  } else {
    pca     <- NULL
    n_pc    <- NA
    pca_var <- NA
    expl    <- dat[, vars_mon, drop = FALSE]
  }

  # MAXNET fails with a single input variable (CRAN version of maxnet)
  algos <- if (ncol(expl) == 1) setdiff(mod_algos, "MAXNET") else mod_algos

  #-----------------------------------------------------------------------------

  # Spatial blocks (mod_block_km on EPSG:3035) for the test data and the CV folds.
  # Blocks with and without presences are assigned separately, so that the test data
  # and every fold contain presences.

  xy    <- sf::st_coordinates(sf::st_transform(x   = sf::st_as_sf(x = dat, coords = c("x", "y"), crs = 4326),
                                               crs = 3035))
  block <- paste(floor(xy[, "X"] / (mod_block_km * 1000)), floor(xy[, "Y"] / (mod_block_km * 1000)))

  blocks_pres  <- unique(block[dat$pa == 1])
  blocks_other <- setdiff(unique(block), blocks_pres)

  if (length(blocks_pres) < mod_cv_folds + 1)
    return(skip("presences in too few spatial blocks for test data and cross-validation"))

  set.seed(seed)
  shuffle      <- function (x) x[sample(length(x))]
  blocks_pres  <- shuffle(blocks_pres)
  blocks_other <- shuffle(blocks_other)

  n_test_pres  <- max(1, round(mod_test_perc * length(blocks_pres)))
  n_test_other <- round(mod_test_perc * length(blocks_other))
  test_blocks  <- c(blocks_pres[seq_len(n_test_pres)], blocks_other[seq_len(n_test_other)])
  test         <- which(block %in% test_blocks)

  if (sum(dat$pa[test]) < 2) return(skip("too few presences in the test data"))

  # folds: training blocks dealt out in turn, first those with presences
  train_blocks <- c(setdiff(blocks_pres, test_blocks), setdiff(blocks_other, test_blocks))
  fold_of      <- setNames(object = rep_len(seq_len(mod_cv_folds), length(train_blocks)), nm = train_blocks)
  fold         <- fold_of[block[-test]]

  # biomod2 table: TRUE = used for calibration; the last column ("allRun") uses all
  # training data and gives the models that go into the ensemble
  cv_table <- cbind(sapply(seq_len(mod_cv_folds), function(k) fold != k), TRUE)
  colnames(cv_table) <- c(paste0("_allData_RUN", seq_len(mod_cv_folds)), "_allData_allRun")

  #-----------------------------------------------------------------------------

  # Single models (1 core: the parallelisation is over species x months)

  dir.create(dir_sp, showWarnings = FALSE)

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
    BIOMOD_Modeling(bm.format     = data_bm,
                    modeling.id   = "AllModels",
                    models        = algos,
                    CV.strategy   = "user.defined",
                    CV.user.table = cv_table,
                    OPT.strategy  = "bigboss",
                    metric.eval   = mod_metrics,
                    var.import    = 3,
                    nb.cpu        = 1,
                    seed.val      = seed,
                    do.progress   = FALSE),
    error = function(e) { message(conditionMessage(e)); NULL })

  # biomod2 files of this month, deleted when no model is kept (disk space)
  dir_month <- file.path(dir_sp, data_bm@sp.name)

  if (!has_models(model_bm)) {
    unlink(x = dir_month, recursive = TRUE)
    return(skip("single models failed"))
  }

  #-----------------------------------------------------------------------------

  # Ensemble: algorithms selected & weighted by their mean CV value of mod_ens_metric;
  # the ensemble averages their models fitted on all training data ("allRun")

  ev_single <- get_evaluations(model_bm)

  ev_cv     <- ev_single[ev_single$metric.eval == mod_ens_metric & ev_single$run != "allRun", ]
  algo_mean <- tapply(X = ev_cv$validation, INDEX = ev_cv$algo, FUN = mean, na.rm = TRUE)

  full_models <- unique(ev_single$full.name[ev_single$run == "allRun"])
  names(full_models) <- unique(ev_single[ev_single$run == "allRun", c("full.name", "algo")])$algo

  algos_used <- names(algo_mean)[!is.na(algo_mean) & algo_mean >= mod_ens_min &
                                 names(algo_mean) %in% names(full_models)]

  if (length(algos_used) == 0) {
    unlink(x = dir_month, recursive = TRUE)
    return(skip(reason       = paste0("no algorithm reached a mean CV ", mod_ens_metric, " of ", mod_ens_min),
                n_pres       = n_pres,
                n_abs        = n_abs,
                algo_cv_mean = algo_mean,
                models_eval  = ev_single))
  }

  chosen    <- unname(full_models[algos_used])
  sel_table <- as.data.frame(matrix(data     = algo_mean[algos_used], nrow = 1,
                                    dimnames = list(mod_ens_metric, chosen)),
                             check.names = FALSE)

  model_ens_bm <- tryCatch(
    BIOMOD_EnsembleModeling(bm.mod               = model_bm,
                            models.chosen        = chosen,
                            em.by                = "all",
                            em.algo              = "EMwmean",
                            metric.select        = "user.defined",
                            metric.select.table  = sel_table,
                            metric.select.thresh = mod_ens_min,
                            metric.eval          = mod_metrics,
                            var.import           = 3,
                            nb.cpu               = 1,
                            seed.val             = seed,
                            do.progress          = FALSE),
    error = function(e) { message(conditionMessage(e)); NULL })

  if (!has_models(model_ens_bm)) {
    unlink(x = dir_month, recursive = TRUE)
    return(skip("ensemble model failed"))
  }

  #-----------------------------------------------------------------------------

  # Keeping the model & evaluation data

  var_importance <- get_variables_importance(model_bm)

  # model first, evaluation last: the evaluation file marks the month as done
  save_atomic(object = list(species = sp, month = mon, vars = vars_mon, pca = pca, n_pc = n_pc,
                            model_ens_bm = model_ens_bm),
              file   = model_file)

  save_atomic(object = list(species         = sp,
                            month           = mon,
                            status          = "ok",
                            n_pres          = n_pres,
                            n_abs           = n_abs,
                            vars            = vars_mon,
                            n_pc            = n_pc,
                            pca_var         = pca_var,
                            n_blocks_pres   = length(blocks_pres),
                            algo_cv_mean    = algo_mean,
                            algos_used      = algos_used,
                            models_eval     = ev_single,
                            ens_models_eval = get_evaluations(model_ens_bm),
                            ens_models_kept = get_kept_models(model_ens_bm),
                            var_importance  = var_importance),
              file   = eval_file)

  # single-model files not used by the ensemble are not needed by 11 (disk space)
  dir_mod <- file.path(dir_month, "models", "AllModels")
  unused  <- list.files(path = dir_mod, full.names = TRUE)
  unused  <- unused[!basename(unused) %in% get_kept_models(model_ens_bm) & !grepl("EMwmean", basename(unused))]
  unlink(x = unused)

  return(paste0("ok (", paste(algos_used, collapse = ", "), ")"))
}

#-------------------------------------------------------------------------------

# Runs entry k of todo: the biomod2 output goes to the month's log file, the job log
# gets one line with the result and the duration

run_one <- function (k) {

  f   <- todo$file[k]
  mon <- todo$month[k]
  sp  <- species_from_file(f)
  t0  <- Sys.time()

  dir.create(file.path(dir_models, sp_file(sp)), showWarnings = FALSE)
  con <- file(todo$log_file[k], open = "wt")
  sink(file = con)
  sink(file = con, type = "message")

  status <- tryCatch(fit_month(f = f, mon = mon),
                     error = function(e) paste("ERROR:", conditionMessage(e)))

  # last line of the log, read by 09b (no RESULT line: the process was killed)
  message("RESULT: ", status)

  sink(type = "message")
  sink()
  close(con)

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
  message(species_from_file(todo$file[k]), ", month ", todo$month[k],
          ": ERROR: the R process ended without result (out of memory?)")

n_failed <- sum(died) + sum(grepl(": ERROR: ", unlist(res[!died]), fixed = TRUE))
message("  Done in ", round(as.numeric(difftime(Sys.time(), t_start, units = "hours")), 2), " h: ",
        nrow(todo), " species x months, ", n_failed, " failed.")

# non-zero exit status, so failed tasks show up as FAILED in SLURM (sacct)
if (n_failed > 0) quit(save = "no", status = 1)

################################################################################
