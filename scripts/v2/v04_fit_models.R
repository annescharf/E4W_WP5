################################################################################
### Eu4Warning - pipeline v2
### v04 - Models per species and calendar month, with evaluation on held-out data
###
### Presences : grid cells with records of the species in that calendar month, one per cell and
###             year ("cell-years"), with the covariates of that year and month (v03)
### Background: target-group background (Phillips et al. 2009, doi:10.1890/07-2153.1), drawn
###             from all bird records of that calendar month (species x cell-year), so cell-years
###             with long species lists are drawn more often, as they are for presences. The same
###             background is used for all species of a month.
###             (Drawing unique cell-years instead gave cells with short lists the same weight:
###             in a test run in May 2026, Britain had 2.3 species per recorded cell-year against
###             9.6 in Sweden, and most species looked rare in Britain.)
### Covariates: screened per calendar month on the background: variables without variation are
###             dropped, and of each pair with |Spearman r| > mod_cor_max the one with the higher
###             priority number (env_vars) is dropped
### Algorithms: boosted regression trees (gbm; Elith et al. 2008, doi:10.1111/j.1365-2656.2008.01390.x)
###             and a GLM with linear and quadratic terms (covariates clamped to the fitted range
###             when predicting); presences and background weighted equally. Ensemble = mean of
###             both, weighted by cross-validated AUC - 0.5.
### Evaluation: - spatial block cross-validation: mod_cv_block degree blocks in mod_cv_folds folds
###               (Roberts et al. 2017, doi:10.1111/ecog.02881)
###             - temporal hold-out: fitted on the years before the last year with records,
###               tested on that year
###             - AUC (presences vs background) and continuous Boyce index (Hirzel et al. 2006,
###               doi:10.1016/j.ecolmodel.2006.05.017)
### Threshold : thr10 = value exceeded by 90 % of the presences (for richness maps)
###
### Output: <dir_mod>/<Genus_species>.rds (per month: status, numbers, covariates, scores,
###         weights, threshold, influence, fitted models), <dir_mod>/background_info.rds
###
### Rscript scripts/v2/v04_fit_models.R          all species
### Rscript scripts/v2/v04_fit_models.R 5        species number 5 only (e.g. SLURM array)

source("scripts/v2/v00_config.R")
suppressPackageStartupMessages({ library(gbm); library(parallel) })

mask_r <- rast(file.path(dir_env, "mask.tif"))
annot  <- lapply(X = 1:12, FUN = function(m) readRDS(file.path(dir_annot, sprintf("annot_m%02d.rds", m))))
occ    <- readRDS(file.path(dir_occ, "occ_cells.rds"))
occ    <- occ[!is.na(values(mask_r, mat = FALSE)[cell])]
sp_tab <- fread(file.path(dir_occ, "species.csv"))
species <- sp_tab[model == TRUE][order(-n_cellyears), species]   # largest first (load balance)
vars_all <- env_vars[order(priority), name]

#-------------------------------------------------------------------------------
# Background and covariate screening per calendar month

set.seed(seed)
bg <- list(); vars_month <- list()
for (m in 1:12) {
  cand <- occ[month == m, .(cell, year, month)]                 # one row per species x cell-year
  b <- cand[sample(.N, min(.N, mod_n_bg))]
  b <- annot[[m]][b, on = .(cell, year, month)]
  keep <- character(0)
  for (v in vars_all) {
    x <- b[[v]]
    ok <- !is.na(x)
    if (mean(ok) < 0.5) next                                   # mostly missing in this month (e.g. snow-free months)
    if (sd(x[ok]) == 0 || max(table(x[ok])) / sum(ok) > 0.98) next   # (almost) no variation
    if (length(keep) > 0) {
      r <- abs(cor(x, as.matrix(b[, ..keep]), method = "spearman", use = "pairwise.complete.obs"))
      if (any(r > mod_cor_max, na.rm = TRUE)) next
    }
    keep <- c(keep, v)
  }
  vars_month[[m]] <- keep
  bg[[m]] <- b
}
saveRDS(object = list(vars = vars_month, n_bg = sapply(bg, nrow),
                      cor = lapply(bg, function(b) round(cor(as.matrix(b[, ..vars_all]), method = "spearman",
                                                                 use = "pairwise.complete.obs"), 2))),
        file = file.path(dir_mod, "background_info.rds"))

#-------------------------------------------------------------------------------
# Scores

auc <- function (p, a) {
  r <- rank(c(p, a))
  (sum(r[seq_along(p)]) - length(p) * (length(p) + 1) / 2) / (length(p) * length(a))
}

boyce <- function (p, a, n_win = 101, width = 0.1) {
  lo <- min(c(p, a)); hi <- max(c(p, a)); w <- (hi - lo) * width
  if (w == 0) return(NA_real_)
  mids <- seq(from = lo + w / 2, to = hi - w / 2, length.out = n_win)
  f <- vapply(X = mids, FUN = function(x) {
    ex <- mean(a >= x - w / 2 & a <= x + w / 2)
    if (ex == 0) NA_real_ else mean(p >= x - w / 2 & p <= x + w / 2) / ex
  }, FUN.VALUE = numeric(1))
  ok <- !is.na(f)
  if (sum(ok) < 5) return(NA_real_)
  suppressWarnings(cor(mids[ok], f[ok], method = "spearman"))
}

scores <- function (pred, pres) {
  c(auc = auc(pred[pres == 1], pred[pres == 0]), boyce = boyce(pred[pres == 1], pred[pres == 0]))
}

#-------------------------------------------------------------------------------
# Models (the functions from "strip_glm" to "ensemble" are also used by v05)

# GLM without the data copies (keeps saved models small; predict() still works)
strip_glm <- function (m) {
  for (el in c("data", "y", "model", "residuals", "fitted.values", "effects", "weights",
               "prior.weights", "linear.predictors")) m[[el]] <- NULL
  m$qr$qr <- NULL
  m
}

# quadratic terms explode outside the data: clamp covariates to the fitted range
clamp_df <- function (nd, rng) {
  for (v in names(rng)) nd[[v]] <- pmin(pmax(nd[[v]], rng[[v]][1]), rng[[v]][2])
  nd
}

fit_models <- function (d, vars) {
  w   <- ifelse(d$pres == 1, 1, sum(d$pres == 1) / sum(d$pres == 0))
  g   <- gbm(formula = as.formula(paste("pres ~", paste(vars, collapse = " + "))), data = d, weights = w,
             distribution = "bernoulli", n.trees = mod_gbm_trees, interaction.depth = mod_gbm_depth,
             shrinkage = mod_gbm_shrink, bag.fraction = 0.5, n.minobsinnode = 10, keep.data = FALSE, verbose = FALSE)
  fgl <- as.formula(paste("pres ~", paste(c(vars, sprintf("I(%s^2)", vars)), collapse = " + ")))
  gl  <- tryCatch(strip_glm(suppressWarnings(glm(formula = fgl, data = d, weights = w, family = binomial()))),
                  error = function(e) NULL)
  list(gbm = g, glm = gl, vars = vars, n_trees = mod_gbm_trees,
       range = lapply(X = setNames(vars, vars), FUN = function(v) range(d[[v]])))
}

predict_models <- function (fm, newdata) {
  nd <- as.data.frame(newdata)[, fm$vars, drop = FALSE]
  cbind(gbm = predict(object = fm$gbm, newdata = nd, n.trees = fm$n_trees, type = "response"),
        glm = if (is.null(fm$glm)) rep(NA_real_, nrow(nd)) else
          as.numeric(predict(object = fm$glm, newdata = clamp_df(nd, fm$range), type = "response")))
}

ensemble <- function (pm, wts) {
  wts[is.na(wts) | wts <= 0] <- 0
  ok <- colSums(!is.na(pm)) > 0 & wts > 0
  if (!any(ok)) ok <- colSums(!is.na(pm)) > 0
  w <- if (all(wts[ok] == 0)) rep(1, sum(ok)) else wts[ok]
  as.numeric(pm[, ok, drop = FALSE] %*% (w / sum(w)))
}

#-------------------------------------------------------------------------------

one_month <- function (sp, m) {
  vars <- vars_month[[m]]
  pr <- unique(occ[species == sp & month == m, .(cell, year, month)])
  n_all <- nrow(pr)
  pr <- annot[[m]][pr, on = .(cell, year, month)]
  pr <- pr[complete.cases(pr[, ..vars])]
  out <- list(n_records_cellyears = n_all, n_pres = nrow(pr), vars = vars)
  if (nrow(pr) < mod_min_pres) return(c(list(status = "too few records"), out))
  if (nrow(pr) > mod_max_pres) pr <- pr[sample(.N, mod_max_pres)]
  b <- bg[[m]][complete.cases(bg[[m]][, ..vars])]
  d <- rbind(cbind(pres = 1, pr[, c("cell", "year", vars), with = FALSE]),
             cbind(pres = 0, b[, c("cell", "year", vars), with = FALSE]))

  # spatial blocks -> folds, same assignment for presences and background
  xy   <- xyFromCell(mask_r, d$cell)
  blk  <- paste(floor(xy[, 1] / mod_cv_block), floor(xy[, 2] / mod_cv_block))
  ub   <- unique(blk)
  fold <- sample(rep_len(seq_len(mod_cv_folds), length(ub)))[match(blk, ub)]

  cv <- matrix(NA_real_, nrow = nrow(d), ncol = 2, dimnames = list(NULL, c("gbm", "glm")))
  for (k in seq_len(mod_cv_folds)) {
    tr <- fold != k
    if (sum(d$pres[tr]) < 10 || sum(d$pres[!tr]) < 1) next
    cv[!tr, ] <- predict_models(fm = fit_models(d = d[tr], vars = vars), newdata = d[!tr])
  }
  okcv <- !is.na(cv[, "gbm"])
  if (sum(d$pres[okcv]) < 10) return(c(list(status = "too few blocks for cross-validation"), out))
  sc_alg <- sapply(X = c("gbm", "glm"), FUN = function(a) {
    if (all(is.na(cv[okcv, a]))) c(auc = NA_real_, boyce = NA_real_) else scores(pred = cv[okcv, a], pres = d$pres[okcv])
  })
  wts    <- sc_alg["auc", ] - 0.5
  sc_ens <- scores(pred = ensemble(pm = cv[okcv, , drop = FALSE], wts = wts), pres = d$pres[okcv])

  # temporal hold-out
  y_last <- max(d$year[d$pres == 1])
  tr <- d$year < y_last; te <- d$year == y_last
  sc_time <- c(auc = NA_real_, boyce = NA_real_)
  if (sum(d$pres[tr]) >= mod_min_pres && sum(d$pres[te]) >= 10 && sum(d$pres[te] == 0) >= 10) {
    sc_time <- scores(pred = ensemble(pm = predict_models(fm = fit_models(d = d[tr], vars = vars), newdata = d[te]), wts = wts),
                      pres = d$pres[te])
  }

  # final model on all data
  fm   <- fit_models(d = d, vars = vars)
  infl <- summary(fm$gbm, plotit = FALSE)
  p_pr <- ensemble(pm = predict_models(fm = fm, newdata = d[d$pres == 1]), wts = wts)

  c(list(status = "modelled"), out,
    list(n_pres_used = sum(d$pres), n_bg = sum(d$pres == 0), n_blocks_pres = length(unique(blk[d$pres == 1])),
         cv_gbm = sc_alg[, "gbm"], cv_glm = sc_alg[, "glm"], cv_ens = sc_ens, time = sc_time, time_year = y_last,
         weights = wts, glm_ok = !is.null(fm$glm), thr10 = as.integer(round(1000 * quantile(p_pr, 0.1))),
         influence = setNames(infl$rel.inf, as.character(infl$var)), models = fm))
}

one_species <- function (sp) {
  f_mod <- file.path(dir_mod, paste0(sp_file(sp), ".rds"))
  if (file.exists(f_mod) && !overwrite) return("skipped")
  set.seed(seed)
  t0  <- Sys.time()
  res <- lapply(X = 1:12, FUN = function(m) tryCatch(one_month(sp = sp, m = m),
                                                   error = function(e) list(status = paste("error:", conditionMessage(e)))))
  saveRDS(object = list(species = sp, months = res, minutes = as.numeric(difftime(Sys.time(), t0, units = "mins"))),
          file = f_mod)
  "done"
}

#-------------------------------------------------------------------------------

todo <- items_to_run(species)
invisible(gc())
message(length(todo), " species on ", n_cores, " cores; covariates per month:")
for (m in 1:12) message("  ", month.abb[m], ": ", paste(vars_month[[m]], collapse = ", "))
t0  <- Sys.time()
out <- mclapply(X = todo, mc.cores = n_cores, mc.preschedule = FALSE, FUN = function(sp)
  tryCatch(one_species(sp), error = function(e) paste("error:", conditionMessage(e))))
out <- vapply(X = out, FUN = function(o) if (is.character(o)) o[1] else "worker failed (memory?)", FUN.VALUE = "")
message("finished in ", round(difftime(Sys.time(), t0, units = "hours"), 2), " h: ",
        paste(names(table(out)), table(out), collapse = "; "))
if (any(out != "done" & out != "skipped")) message("not done: ", paste(todo[out != "done" & out != "skipped"], collapse = ", "),
                                                  " - run the script again to retry them")

################################################################################
