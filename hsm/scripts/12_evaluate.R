### E4Warning
### Habitat suitability of European birds by month
### 12 - Summary of data, models & maps, and the model quality of each species
### Authors: Safi K.
### Based on scripts_old/10_modelEvaluation.R, 11_Evaluation_SingModels&ROC.R,
###   13_listHabSuitMonthEu.R
###
### Summary:
###   Compiles occurrence counts, model status, single-model and ensemble evaluation
###   metrics (mod_metrics: Boyce index, AUCroc, TSS on the independent spatial test
###   blocks of 09), the models kept per ensemble and the maps made (11a-11c) into CSV
###   tables, and rates the quality of the models of every species:
###
###   Quality class per species x month (quality_classes in 00_config.R), from the
###   ensemble's Boyce index and AUC on the test blocks:
###     good        Boyce >= 0.7 and AUC >= 0.8   reliable map
###     fair        Boyce >= 0.5 and AUC >= 0.7   usable map
###     poor        Boyce >  0   and AUC >= 0.6   better than random, use with care
###     unreliable  below "poor"                  no better than random on the test data
###     not evaluable  a metric is missing (e.g. no presence in the test blocks)
###   Months with fewer than quality_few_pres (50) presences are flagged "few data": their
###   test result rests on few points.
###   Boyce is the main measure: the recommended measure for presence-only data, -1 to 1,
###   > 0 = better than random (Hirzel et al. 2006). Its cut-offs are a project
###   convention (0.5 = mod_ens_min of 09; there is no published standard). AUC computed
###   against background is not comparable between species — species with small ranges
###   get high values because the background covers all of Europe (Lobo et al. 2008) —
###   so it is only used as a minimum, with the usual classes (0.6 / 0.7 / 0.8). TSS is
###   reported but not used: without real absences it is not reliable (Leroy et al. 2018).
###
###   Per species (model_quality_species.csv), ranked by the median Boyce index of its
###   months with a model: months with a model, median and worst Boyce, median AUC,
###   median presences and the number of "few data" months, number of months per class, the class of the median values, and for species
###   rated poor / unreliable the probable cause:
###     "few data"                 median presences < quality_few_pres: more data may help
###     "poor despite enough data" e.g. generalists, or habitat not captured by the
###                                variables: more data will not help
###   Species without any model are listed at the end (class "no model").
###
###   boyce_cv (mean cross-validation Boyce of the algorithms in the ensemble) is given for
###   information only: it is optimistic, as 09 chose the algorithms because their
###   cross-validation Boyce was >= mod_ens_min. The classes use the test blocks only.
###
###   Only the evaluation files of the current species x months are used (files of
###   earlier runs, or of species / months excluded since, are left out and counted).
###
###   Per species x month (model_quality_months.csv): all 12 months of every modelled
###   species with the reason when there is no map:
###     "absent from Europe (04a)", "no records", "not fitted (yet)", "no model: <reason
###     from 09>", or "model" (with quality class and the maps made per set).
###
### Output (dir_eval = results/evaluation):
###   model_quality_species.csv   one row per species, ranked (see above)
###   model_quality_months.csv    one row per species x month (see above)
###   model_quality_summary.txt   counts per class, best and worst species, the files
###   model_quality_ranking.pdf   median and range of the Boyce index per species, by class
###   occurrence_numbers.csv      records per species & month after preparation (03b)
###   model_status.csv            per species & month: model made or why not, numbers of
###                               presences & background points, algorithms used
###   species_not_modelled.csv    all species without a model, with the reason: "hybrid" /
###                               "marine" / "too few records" / "no month with a model
###                               (09)" (from excl_file, 03a/03c/09b), "no month with a
###                               model", or "not fitted yet (no evaluation file from 09)"
###   eval_single_models.csv      mod_metrics of all single models
###   eval_ensembles.csv          mod_metrics of the ensemble models
###   models_kept.csv             single models kept in the ensembles
###   maps.csv                    maps made per set & month
###   evaluation_plots.pdf        metrics per algorithm, ensembles, AUC vs presences,
###                               models per month
###   ("evaluation" = independent test data; "validation" = cross-validation)
###
###   The number of presences in the test blocks is not saved by 09 (2026 run); the
###   "few data" flag uses all presences of the month (see docs/improvements_next_run.md).
###
### HPC: No SLURM job needed — reads the evaluation files of 09 (small) and lists the
###   maps; a few minutes on the login node, from the parent of e4w/:
###     apptainer exec geospatial_latest_updated.sif Rscript e4w/scripts/12_evaluate.R
###   Locally: Rscript hsm/scripts/12_evaluate.R
###   Run after 09 (+ 09b) for the model quality, after 11a-11c for the maps.
###
### Key references:
###   Hirzel, A.H., Le Lay, G., Helfer, V., Randin, C. & Guisan, A. (2006). Evaluating
###     the ability of habitat suitability models to predict species presences.
###     Ecological Modelling, 199(2), 142–152. doi:10.1016/j.ecolmodel.2006.05.017
###   Lobo, J.M., Jiménez-Valverde, A. & Real, R. (2008). AUC: a misleading measure of
###     the performance of predictive distribution models. Global Ecology and
###     Biogeography, 17(2), 145–151. doi:10.1111/j.1466-8238.2007.00358.x
###   Leroy, B., Delsol, R., Hugueny, B., Meynard, C.N., Barhoumi, C., Barbet-Massin, M.
###     & Bellard, C. (2018). Without quality presence–absence data, discrimination
###     metrics such as TSS can be misleading measures of model performance. Journal of
###     Biogeography, 45(9), 1994–2002. doi:10.1111/jbi.13402
###   Araújo, M.B., Pearson, R.G., Thuiller, W. & Erhard, M. (2005). Validation of
###     species–climate impact models under climate change. Global Change Biology,
###     11(9), 1504–1513. doi:10.1111/j.1365-2486.2005.001000.x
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

# HPC runs from the parent of e4w/, local runs from the project folder
# (the config also loads funcs.R)
if (file.exists("e4w/scripts/00_config_hpc.R")) {
  source("e4w/scripts/00_config_hpc.R")
} else {
  source("hsm/scripts/00_config.R")
}

message("=== 12_evaluate.R ===")
message("  Compiles occurrence counts, model status, evaluation metrics (Boyce, AUC, TSS)")
message("  and map counts, and rates the model quality of every species (good / fair /")
message("  poor / unreliable). Output: ", dir_eval)
message("  HPC: No SLURM job needed (login node).")

dir.create(dir_eval, recursive = TRUE, showWarnings = FALSE)

# species exclusion table (03a/03c: hybrid / marine / too few records; 09b: no model)
excl <- if (file.exists(excl_file)) readRDS(excl_file) else NULL

presence_months <- if (file.exists(presence_months_file)) readRDS(presence_months_file) else NULL
if (is.null(presence_months)) message("  ", presence_months_file, " not found — no month counted as absent.")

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

# the species x months 09 models now (the same list as 09, 11a-11c); evaluation files of
# other species x months (earlier runs, species excluded or months set absent since) are
# left out, so all tables describe the same models
files   <- list.files(path = dir_occ_annot, pattern = "\\.rds$")
files   <- drop_excluded(files = files, keep_reason = reason_no_model)
todo    <- model_months(files = files, presence_months = presence_months)
sp_list <- species_from_file(files)

eval_files <- list.files(path = dir_eval, pattern = "_m[0-9]{2}\\.rds$", full.names = TRUE)
evals      <- lapply(eval_files, readRDS)
ev_key     <- vapply(evals, function(e) paste(e$species, e$month), character(1))
current    <- ev_key %in% paste(todo$species, todo$month)
if (any(!current))
  message("  ", sum(!current), " evaluation files in ", dir_eval, " are not in the current list of species x ",
          "months (earlier runs, or species / months excluded since) — left out.")
evals  <- evals[current]
ev_key <- ev_key[current]

# status of a month in its evaluation file ("ok" = model made); a file without status
# (incomplete) counts as no model
ev_status <- function (e) if (is.character(e$status) && length(e$status) == 1) e$status else "no status in the evaluation file"

status <- do.call(rbind, lapply(evals, function(e) {
  data.frame(species    = e$species,
             month      = e$month,
             status     = ev_status(e),
             n_pres     = if (is.null(e$n_pres))     NA else e$n_pres,
             n_abs      = if (is.null(e$n_abs))      NA else e$n_abs,
             algos_used = if (is.null(e$algos_used)) NA else paste(e$algos_used, collapse = ", "))
}))
write.csv(x = status, file = file.path(dir_eval, "model_status.csv"), row.names = FALSE)

# species without any model (incl. the species excluded in 03 and 09b)
# use the exclusion table as the species list when available; fall back to files_raw
sp_all    <- if (!is.null(excl)) excl$species else species_from_file(files_raw)
sp_model  <- if (!is.null(status)) unique(status$species[status$status == "ok"]) else character(0)
not_model <- data.frame(species = setdiff(sp_all, sp_model), stringsAsFactors = FALSE)

if (nrow(not_model) > 0) {
  fitted <- !is.null(status) & not_model$species %in% unique(status$species)
  reason <- ifelse(fitted, "no month with a model (see model_status.csv)", "not fitted yet (no evaluation file from 09)")
  if (!is.null(excl)) {
    excl_idx <- match(not_model$species, excl$species)
    has_excl <- !is.na(excl_idx) & excl$exclusion[excl_idx]
    reason   <- ifelse(has_excl, excl$reason[excl_idx], reason)   # "hybrid", "marine", "too few records", 09b
  }
  not_model$reason <- reason   # "too few records" etc. only from the exclusion table (03a/03c)
}
write.csv(x = not_model, file = file.path(dir_eval, "species_not_modelled.csv"), row.names = FALSE)

ok <- evals[vapply(evals, function(e) ev_status(e) == "ok", logical(1))]

eval_single <- do.call(rbind, lapply(ok, function(e) data.frame(species = e$species, month = e$month, e$models_eval)))
eval_ens    <- do.call(rbind, lapply(ok, function(e) data.frame(species = e$species, month = e$month, n_pres = e$n_pres, e$ens_models_eval)))
kept        <- do.call(rbind, lapply(ok, function(e) data.frame(species = e$species, month = e$month, model = e$ens_models_kept)))

write.csv(x = eval_single, file = file.path(dir_eval, "eval_single_models.csv"), row.names = FALSE)
write.csv(x = eval_ens,    file = file.path(dir_eval, "eval_ensembles.csv"),     row.names = FALSE)
write.csv(x = kept,        file = file.path(dir_eval, "models_kept.csv"),        row.names = FALSE)

#-------------------------------------------------------------------------------

# Maps made

sets <- unique(prediction_sets()$set)
maps <- do.call(rbind, lapply(sets, function(s) {
  data.frame(set = s, month = 1:12,
             n_maps = vapply(X         = 1:12,
                             FUN       = function(m) length(list.files(path = file.path(dir_maps, s), pattern = sprintf("_%02d\\.tif$", m))),
                             FUN.VALUE = integer(1)))
}))
write.csv(x = maps, file = file.path(dir_eval, "maps.csv"), row.names = FALSE)

#-------------------------------------------------------------------------------

# Model quality per species x month

# class from the ensemble's test Boyce index and AUC (quality_classes, 00_config.R):
# the best class whose minima are reached; every class needs Boyce > 0
quality_class <- function (boyce, auc) {
  out <- rep("unreliable", length(boyce))
  for (i in rev(seq_len(nrow(quality_classes)))) {          # poor, fair, good: a better class overwrites
    reached <- !is.na(boyce) & !is.na(auc) & boyce > 0 &
               boyce >= quality_classes$boyce_min[i] & auc >= quality_classes$auc_min[i]
    out[reached] <- quality_classes$class[i]
  }
  out[is.na(boyce) | is.na(auc)] <- "not evaluable"
  out
}
class_levels <- c(quality_classes$class, "unreliable", "not evaluable")

# all 12 months of every species 09 models (sp_list, todo: see above)
months <- expand.grid(month = 1:12, species = sp_list, stringsAsFactors = FALSE)[, c("species", "month")]
key    <- paste(months$species, months$month)

absent <- if (is.null(presence_months)) rep(FALSE, nrow(months)) else
  key %in% with(presence_months[presence_months$present %in% FALSE, ], paste(species, month))
j      <- match(key, paste(todo$species, todo$month))

k      <- match(key, ev_key)

# one evaluation value of the ensemble on the test blocks (NA if missing)
ens_metric <- function (e, metric) {
  v <- e$ens_models_eval$evaluation[e$ens_models_eval$metric.eval == metric]
  if (length(v) == 0) NA_real_ else v[1]
}

months$status <- ifelse(absent, "absent from Europe (04a)",
                 ifelse(is.na(j), "no records",
                 ifelse(is.na(k), "not fitted (yet)", "")))
months$n_records <- todo$n[j]

ev_cols <- c("n_pres", "boyce_test", "auc_test", "tss_test", "boyce_cv", "algos_used")
months[ev_cols] <- NA
for (r in which(months$status == "")) {
  e <- evals[[k[r]]]
  if (ev_status(e) != "ok") {
    months$status[r] <- paste("no model:", ev_status(e))
    if (!is.null(e$n_pres)) months$n_pres[r] <- e$n_pres
    next
  }
  months$status[r]     <- "model"
  months$n_pres[r]     <- e$n_pres
  months$boyce_test[r] <- ens_metric(e = e, metric = "BOYCE")
  months$auc_test[r]   <- ens_metric(e = e, metric = "AUCroc")
  months$tss_test[r]   <- ens_metric(e = e, metric = "TSS")
  months$boyce_cv[r]   <- mean(e$algo_cv_mean[e$algos_used])   # mean CV Boyce of the algorithms used
  months$algos_used[r] <- paste(e$algos_used, collapse = ", ")
}

has_mod <- months$status == "model"
months$class    <- ifelse(has_mod, quality_class(boyce = months$boyce_test, auc = months$auc_test), NA)
months$few_data <- ifelse(has_mod, months$n_pres < quality_few_pres, NA)

# maps made per set (11a-11c)
for (s in sets)
  months[[paste0("map_", s)]] <- file.exists(file.path(dir_maps, s, sprintf("%s_%02d.tif", sp_file(months$species), months$month)))

write.csv(x = months, file = file.path(dir_eval, "model_quality_months.csv"), row.names = FALSE)

#-------------------------------------------------------------------------------

# Model quality per species, ranked

species_q <- do.call(rbind, lapply(sp_list, function(sp) {

  m  <- months[months$species == sp, ]
  mm <- m[m$status == "model", ]
  ev <- mm[mm$class != "not evaluable", ]
  worst <- if (nrow(ev) > 0) ev[which.min(ev$boyce_test), ] else NULL

  data.frame(species         = sp,
             months_present  = sum(m$status != "absent from Europe (04a)"),
             months_records  = sum(!m$status %in% c("absent from Europe (04a)", "no records")),
             months_model    = nrow(mm),
             median_boyce    = if (nrow(ev) > 0) median(ev$boyce_test) else NA,
             min_boyce       = if (nrow(ev) > 0) worst$boyce_test else NA,
             worst_month     = if (nrow(ev) > 0) worst$month else NA,
             median_auc      = if (nrow(ev) > 0) median(ev$auc_test) else NA,
             median_n_pres   = if (nrow(mm) > 0) median(mm$n_pres) else NA,
             months_few_data = sum(mm$few_data),
             t(setNames(object = as.vector(table(factor(mm$class, levels = class_levels))),
                        nm     = paste0("n_", sub(pattern = " ", replacement = "_", x = class_levels)))),
             stringsAsFactors = FALSE)
}))

species_q$class <- ifelse(species_q$months_model == 0, "no model",
                          quality_class(boyce = species_q$median_boyce, auc = species_q$median_auc))
species_q$cause <- ifelse(species_q$class %in% c("poor", "unreliable"),
                          ifelse(species_q$median_n_pres < quality_few_pres, "few data", "poor despite enough data"),
                          NA)

# why species without a model have none (09b reason, or the reasons of their months)
no_mod <- species_q$class == "no model"
species_q$cause[no_mod] <- vapply(species_q$species[no_mod], FUN.VALUE = character(1), FUN = function(sp) {
  st <- months$status[months$species == sp & startsWith(months$status, "no model")]
  if (length(st) == 0) return("no month fitted (yet)")
  paste(unique(sub(pattern = "^no model: ", replacement = "", x = st)), collapse = "; ")
})

# ranking: by median Boyce, then median AUC; species without an evaluated model last
ord <- order(is.na(species_q$median_boyce), -species_q$median_boyce, -species_q$median_auc)
species_q <- species_q[ord, ]
species_q$rank <- ifelse(is.na(species_q$median_boyce), NA, seq_len(nrow(species_q)))
species_q <- species_q[, c("rank", setdiff(names(species_q), "rank"))]
rownames(species_q) <- NULL

write.csv(x = species_q, file = file.path(dir_eval, "model_quality_species.csv"), row.names = FALSE)

#-------------------------------------------------------------------------------

# Summary of the model quality (text file, as it cannot be copied from the HPC terminal)

sp_lvl <- c(class_levels, "no model")
fmt_sp <- function (d) sprintf("  %4s  %-32s Boyce %5.2f (worst %5.2f, month %2s)  AUC %4.2f  %2d months  %s",
                               ifelse(is.na(d$rank), "-", d$rank), d$species, d$median_boyce, d$min_boyce,
                               d$worst_month, d$median_auc, d$months_model, d$class)
ranked <- species_q[!is.na(species_q$rank), ]

txt <- c(paste0("Model quality — ", format(Sys.time(), "%Y-%m-%d %H:%M")),
         "",
         "Classes (ensemble on the independent test blocks of 09; quality_classes in 00_config.R):",
         sprintf("  %-10s Boyce >= %.1f and AUC >= %.1f", quality_classes$class, quality_classes$boyce_min,
                 quality_classes$auc_min),
         paste0("  unreliable below 'poor' (Boyce <= 0 or AUC < ", min(quality_classes$auc_min),
                "); 'few data': fewer than ", quality_few_pres, " presences"),
         "",
         paste0("Species (class of the median over their months), ", nrow(species_q), " in total:"),
         sprintf("  %-14s %5d", sp_lvl, as.integer(table(factor(species_q$class, levels = sp_lvl)))),
         sprintf("  poor/unreliable because of %-26s %5d", c("few data:", "poor despite enough data:"),
                 c(sum(species_q$cause %in% "few data"), sum(species_q$cause %in% "poor despite enough data"))),
         "",
         paste0("Species x months with a model: ", sum(has_mod)),
         sprintf("  %-14s %5d", class_levels, as.integer(table(factor(months$class[has_mod], levels = class_levels)))),
         sprintf("  %-14s %5d", "few data", sum(months$few_data %in% TRUE)),
         "",
         "Species x months without a model:",
         sprintf("  %-26s %5d", c("absent from Europe (04a)", "no records", "not fitted (yet)", "no model (09)"),
                 c(sum(months$status == "absent from Europe (04a)"), sum(months$status == "no records"),
                   sum(months$status == "not fitted (yet)"), sum(startsWith(months$status, "no model")))),
         "",
         "Best 20 species:", if (nrow(ranked) > 0) fmt_sp(head(ranked, 20)),
         "",
         "Worst 20 species with a model (not listed above):",
         if (nrow(ranked) > 20) fmt_sp(tail(ranked[-(1:20), ], 20)) else "  (all listed above)",
         "",
         "Use boyce_test / auc_test (independent test blocks). boyce_cv is optimistic: 09 chose",
         "the algorithms because their cross-validation Boyce was >= mod_ens_min.",
         "",
         "Tables: model_quality_species.csv (ranked), model_quality_months.csv (all months),",
         paste0("        in ", dir_eval))
writeLines(text = txt, con = file.path(dir_eval, "model_quality_summary.txt"))
message(paste(txt, collapse = "\n"))

#-------------------------------------------------------------------------------

# Plots

class_col <- c(good = "#1a9850", fair = "#91cf60", poor = "#fc8d59", unreliable = "#d73027",
               "not evaluable" = "grey60")

# ranking: median and range (worst to best month) of the Boyce index per species
if (nrow(ranked) > 0) {
  rng <- do.call(rbind, lapply(ranked$species, function(sp) {
    b <- months$boyce_test[months$species == sp & months$status == "model" & months$class != "not evaluable"]
    c(min = min(b), max = max(b))
  }))
  n <- nrow(ranked)
  pdf(file = file.path(dir_eval, "model_quality_ranking.pdf"), width = 8, height = max(7, 1 + 0.11 * n))
  par(mar = c(4, 13, 3, 1))
  y <- rev(seq_len(n))
  plot(x = ranked$median_boyce, y = y, xlim = c(-1, 1), ylim = c(0.5, n + 0.5), yaxt = "n",
       pch = 19, col = class_col[ranked$class], xlab = "Boyce index on the test blocks (median, range over months)",
       ylab = "", main = "Model quality per species", cex = 0.6)
  segments(x0 = rng[, "min"], x1 = rng[, "max"], y0 = y, y1 = y, col = class_col[ranked$class])
  abline(v = c(0, quality_classes$boyce_min[quality_classes$boyce_min > 0]), lty = 3, col = "grey50")
  axis(side = 2, at = y, labels = ranked$species, las = 1, cex.axis = 0.5, font = 3)
  legend(x = "bottomright", legend = names(class_col)[1:4], col = class_col[1:4], pch = 19, bg = "white", cex = 0.8)
  invisible(dev.off())
}

pdf(file = file.path(dir_eval, "evaluation_plots.pdf"), width = 10, height = 7)

if (length(ok) > 0) {

  par(mfrow = c(2, 2))

  # single models: test data, per algorithm
  for (metric in mod_metrics) {
    d <- eval_single[eval_single$metric.eval == metric & !is.na(eval_single$evaluation), ]
    if (nrow(d) > 0)                      # no test value at all: no plot
      boxplot(evaluation ~ algo, data = d, main = paste("Single models -", metric, "(test data)"),
              ylim = c(-1, 1), xlab = "", ylab = metric, outline = FALSE)
  }

  # ensemble models: test data, per metric
  d <- eval_ens[!is.na(eval_ens$evaluation), ]
  if (nrow(d) > 0)
    boxplot(evaluation ~ metric.eval, data = d, main = "Ensemble models (test data)",
            ylim = c(-1, 1), xlab = "", ylab = "", outline = FALSE)

  # share of single models kept in the ensembles
  algo_kept <- sub(pattern = ".*_", replacement = "", x = kept$model)
  pie(x = table(algo_kept), main = "Single models kept in the ensembles")

  # ensemble AUC vs. number of presences
  d <- eval_ens[eval_ens$metric.eval == "AUCroc", ]
  plot(x = d$n_pres, y = d$evaluation, log = "x", xlab = "Presences (log)", ylab = "AUC (test data)",
       main = "Ensemble AUC vs. number of presences", ylim = c(0, 1))

  # model status per month
  tab <- table(ifelse(status$status == "ok", "model", "no model"), status$month)
  barplot(height = tab, legend.text = TRUE, xlab = "Month", ylab = "Species", main = "Models per month",
          ylim = c(0, 1.25 * max(colSums(tab))),           # room for the legend above the bars
          args.legend = list(x = "top", horiz = TRUE, cex = 0.7, bty = "n"))

  # quality: Boyce vs. presences, coloured by class; classes per month
  d <- months[has_mod, ]
  plot(x = d$n_pres, y = d$boyce_test, log = "x", col = class_col[d$class], pch = 19, cex = 0.5,
       xlab = "Presences (log)", ylab = "Boyce index (test data)", ylim = c(-1, 1),
       main = "Ensemble Boyce index vs. number of presences")
  abline(v = quality_few_pres, lty = 3, col = "grey50")
  tab <- table(factor(d$class, levels = class_levels), d$month)
  barplot(height = tab, col = class_col[class_levels], xlab = "Month", ylab = "Species",
          main = "Model quality per month", ylim = c(0, 1.25 * max(colSums(tab))),
          legend.text = TRUE, args.legend = list(x = "top", horiz = TRUE, cex = 0.6, bty = "n"))
}

invisible(dev.off())

message("Summary written to ", dir_eval)

################################################################################
