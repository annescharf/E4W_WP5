### Eu4Warning
### Habitat suitability of European birds by month
### 12 - Summary of data, models & maps
### Authors: Safi K.
### Based on scripts_old/10_modelEvaluation.R, 11_Evaluation_SingModels&ROC.R,
###   13_listHabSuitMonthEu.R
###
### Summary:
###   Compiles occurrence counts, model status, single-model and ensemble
###   evaluation metrics (TSS, AUCroc, KAPPA on independent test data), the
###   list of models kept per ensemble, and a count of maps produced, all into
###   CSV tables in dir_eval.  Also produces a diagnostic PDF with boxplots per
###   algorithm and metric, an AUC-vs-presences scatter and a per-month bar chart.
###   Reads data/species_exclusion.rds (from 03a/03c) to report exclusion reasons
###   (hybrid, marine, too few records) in species_not_modelled.csv.
###
### HPC: No — reads existing output files; fast sequential pass over CSVs and RDS.
###
### Run: Rscript scripts/12_evaluate.R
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

# Tables (dir_eval):
# - occurrence_numbers.csv  : records per species & month after preparation (03b)
# - model_status.csv        : per species & month: model made or why not, numbers of presences &
#                             pseudo-absences, TSS threshold of the ensemble
# - species_not_modelled.csv: all species without a model, with reason:
#                             "hybrid" / "marine" / "too few records" (from species_exclusion.rds, 03a/03c)
#                             or "no month with a model" (from model_status.csv)
# - eval_single_models.csv  : TSS, AUCroc, KAPPA of all single models
# - eval_ensembles.csv      : TSS, AUCroc, KAPPA of the ensemble models
# - models_kept.csv         : single models kept in the ensembles
# - maps.csv                : maps made per set & month
# Plots: evaluation_plots.pdf
# ("evaluation" = independent test data; "validation" = cross-validation)
#
# Run: Rscript scripts/12_evaluate.R

source("scripts/00_config.R")

# species exclusion table from 03a/03c (hybrid / marine / too few records)
excl_file <- "data/species_exclusion.rds"
excl      <- if (file.exists(excl_file)) readRDS(excl_file) else NULL

message("=== 12_evaluate.R ===")
message("  Compiles occurrence counts, model status, TSS/AUC/KAPPA metrics and")
message("  map counts into CSV tables and an evaluation PDF in dir_eval.")
message("  HPC: No — fast sequential pass over existing output files.")

dir.create(dir_eval, recursive = TRUE, showWarnings = FALSE)

#-------------------------------------------------------------------------------

# Occurrence numbers

files_raw  <- list.files(path = dir_occ_raw,  pattern = "\\.rds$")
files_prep <- list.files(path = dir_occ_prep, pattern = "\\.rds$")

occ_numbers <- do.call(rbind, lapply(files_prep, function(f) {
  d <- readRDS(file.path(dir_occ_prep, f))
  data.frame(species = species_from_file(f), t(as.vector(table(factor(d$month, levels = 1:12)))))
}))
if (is.null(occ_numbers)) {
  occ_numbers <- data.frame(matrix(ncol = 13, nrow = 0))
}
colnames(occ_numbers) <- c("species", month.abb)
write.csv(x = occ_numbers, file = file.path(dir_eval, "occurrence_numbers.csv"), row.names = FALSE)

#-------------------------------------------------------------------------------

# Model status & evaluation

eval_files <- list.files(path = dir_eval, pattern = "_m[0-9]{2}\\.rds$", full.names = TRUE)
evals      <- lapply(eval_files, readRDS)

status <- do.call(rbind, lapply(evals, function(e) {
  data.frame(species    = e$species,
             month      = e$month,
             status     = e$status,
             n_pres     = if (is.null(e$n_pres))     NA else e$n_pres,
             n_abs      = if (is.null(e$n_abs))      NA else e$n_abs,
             tss_thresh = if (is.null(e$tss_thresh)) NA else e$tss_thresh)
}))
write.csv(x = status, file = file.path(dir_eval, "model_status.csv"), row.names = FALSE)

# species without any model (incl. excluded species from 03)
# use the exclusion table as the species list when available; fall back to files_raw
sp_all    <- if (!is.null(excl)) excl$species else species_from_file(files_raw)
sp_model  <- if (!is.null(status)) unique(status$species[status$status == "ok"]) else character(0)
not_model <- data.frame(species = setdiff(sp_all, sp_model), stringsAsFactors = FALSE)

if (nrow(not_model) > 0) {
  if (!is.null(excl)) {
    excl_idx         <- match(not_model$species, excl$species)
    has_excl_reason  <- !is.na(excl_idx) & excl$exclusion[excl_idx]
    not_model$reason <- ifelse(
      has_excl_reason,
      excl$reason[excl_idx],                                   # "hybrid", "marine", "too few records"
      ifelse(!is.null(status) & not_model$species %in% unique(status$species),
             "no month with a model (see model_status.csv)",
             "too few records")
    )
  } else {
    not_model$reason <- ifelse(!is.null(status) & not_model$species %in% unique(status$species),
                               "no month with a model (see model_status.csv)",
                               "too few records")
  }
}
write.csv(x = not_model, file = file.path(dir_eval, "species_not_modelled.csv"), row.names = FALSE)

ok <- evals[vapply(evals, function(e) e$status == "ok", logical(1))]

eval_single <- do.call(rbind, lapply(ok, function(e) data.frame(species = e$species, month = e$month, e$models_eval)))
eval_ens    <- do.call(rbind, lapply(ok, function(e) data.frame(species = e$species, month = e$month, n_pres = e$n_pres, e$ens_models_eval)))
kept        <- do.call(rbind, lapply(ok, function(e) data.frame(species = e$species, month = e$month, model = e$ens_models_kept)))

write.csv(x = eval_single, file = file.path(dir_eval, "eval_single_models.csv"), row.names = FALSE)
write.csv(x = eval_ens,    file = file.path(dir_eval, "eval_ensembles.csv"),     row.names = FALSE)
write.csv(x = kept,        file = file.path(dir_eval, "models_kept.csv"),        row.names = FALSE)

#-------------------------------------------------------------------------------

# Maps made

sets <- prediction_sets()
maps <- do.call(rbind, lapply(unique(sets$set), function(s) {
  data.frame(set = s, month = 1:12,
             n_maps = vapply(X         = 1:12,
                             FUN       = function(m) length(list.files(path = file.path(dir_maps, s), pattern = sprintf("_%02d\\.tif$", m))),
                             FUN.VALUE = integer(1)))
}))
write.csv(x = maps, file = file.path(dir_eval, "maps.csv"), row.names = FALSE)

#-------------------------------------------------------------------------------

# Plots

pdf(file = file.path(dir_eval, "evaluation_plots.pdf"), width = 10, height = 7)

if (length(ok) > 0) {

  par(mfrow = c(2, 2))

  # single models: test data, per algorithm
  for (metric in mod_metrics) {
    d <- eval_single[eval_single$metric.eval == metric, ]
    boxplot(evaluation ~ algo, data = d, main = paste("Single models -", metric, "(test data)"),
            ylim = c(0, 1), xlab = "", ylab = metric, outline = FALSE)
  }

  # ensemble models: test data, per metric
  boxplot(evaluation ~ metric.eval, data = eval_ens, main = "Ensemble models (test data)",
          ylim = c(0, 1), xlab = "", ylab = "", outline = FALSE)

  # share of single models kept in the ensembles
  algo_kept <- sub(pattern = ".*_", replacement = "", x = kept$model)
  pie(x = table(algo_kept), main = "Single models kept in the ensembles")

  # ensemble AUC vs. number of presences
  d <- eval_ens[eval_ens$metric.eval == "AUCroc", ]
  plot(x = d$n_pres, y = d$evaluation, log = "x", xlab = "Presences (log)", ylab = "AUC (test data)",
       main = "Ensemble AUC vs. number of presences", ylim = c(0, 1))

  # model status per month
  barplot(height = table(status$status, status$month), legend.text = TRUE, xlab = "Month",
          ylab = "Species", main = "Models per month",
          args.legend = list(x = "topright", cex = 0.6, bg = "white"))
}

dev.off()

message("Summary written to ", dir_eval)

################################################################################
