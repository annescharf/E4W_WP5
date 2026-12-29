### E4Warning — Deliverable D5.6, figures of the habitat suitability section
### Model performance: quality classes per month, Boyce against data quantity,
### and the single algorithms against the ensemble
### Authors: Claude (assistant), Anne K Scharf
###
### Summary:
###   Redraws, as two standalone figures for the deliverable, panels that
###   hsm/scripts/12_evaluate.R writes into results/evaluation/evaluation_plots.pdf.
###   Nothing is recomputed: the three tables written by 12 are read as they are
###   (hsm/ is read-only).
###     fig_model_quality.pdf  (a) quality class per calendar month
###                            (b) ensemble Boyce index vs. number of presences,
###                                coloured by class, with the "few data" line at 50
###     fig_algorithms.pdf     (a) Boyce of the single algorithms on the test blocks
###                            (b) the same for AUC, (c) for TSS, (d) the ensembles
###   All values are those of the independent test blocks (biomod2 "evaluation").
###
### Run from the top folder:  Rscript overleaf_scripts/hsm_fig_evaluation.R
### Writes into overleaf/local/figures/out/ ; the figures are then copied to pics/.

dir_eval <- "hsm/results/evaluation"
dir_out  <- "overleaf/local/figures/out"
dir.create(dir_out, showWarnings = FALSE, recursive = TRUE)

# classes and colours as in hsm/scripts/00_config.R and 12_evaluate.R
class_levels <- c("good", "fair", "poor", "unreliable")
class_col    <- c(good = "#1B7837", fair = "#A6DBA0", poor = "#F4A582", unreliable = "#CA0020")
few_pres     <- 50

months <- read.csv(file.path(dir_eval, "model_quality_months.csv"))
months <- months[months$status == "model" & !is.na(months$class), ]
months$class <- factor(months$class, levels = class_levels)

#-------------------------------------------------------------------------------
# (1) quality per month and quality against the number of presences

pdf(file = file.path(dir_out, "fig_model_quality.pdf"), width = 11, height = 4.6)
par(mfrow = c(1, 2), mar = c(4.2, 4.4, 2.4, 0.8), cex.lab = 1.05)

tab <- table(months$class, months$month)
barplot(height = tab, col = class_col[class_levels], border = NA,
        xlab = "Calendar month", ylab = "Species with a model",
        main = "Model quality by month", ylim = c(0, 1.3 * max(colSums(tab))))
legend(x = "top", legend = class_levels, fill = class_col[class_levels], border = NA,
       horiz = TRUE, bty = "n", cex = 0.85)

plot(x = months$n_pres, y = months$boyce_test, log = "x", pch = 19, cex = 0.45,
     col = class_col[as.character(months$class)], ylim = c(-1, 1),
     xlab = "Presences in the month (log scale)", ylab = "Boyce index (test blocks)",
     main = "Model quality against data quantity")
abline(v = few_pres, lty = 3, col = "grey40")
abline(h = 0, lty = 2, col = "grey40")
text(x = few_pres, y = -0.92, labels = " 50 presences", adj = 0, cex = 0.8, col = "grey30")
invisible(dev.off())

#-------------------------------------------------------------------------------
# (2) single algorithms and ensembles on the test blocks

single <- read.csv(file.path(dir_eval, "eval_single_models.csv"))
ens    <- read.csv(file.path(dir_eval, "eval_ensembles.csv"))
single <- single[!is.na(single$evaluation), ]
ens    <- ens[!is.na(ens$evaluation), ]

metrics <- c(BOYCE = "Boyce index", AUCroc = "AUC", TSS = "TSS")

pdf(file = file.path(dir_out, "fig_algorithms.pdf"), width = 11, height = 3.6)
par(mfrow = c(1, 4), mar = c(5.2, 4.2, 2.4, 0.6), cex.lab = 1.05)
for (m in names(metrics)) {
  d <- single[single$metric.eval == m, ]
  boxplot(evaluation ~ algo, data = d, ylim = c(-0.4, 1), outline = FALSE, col = "grey88",
          xlab = "", ylab = metrics[[m]], main = paste("Single models:", metrics[[m]]),
          las = 2, cex.axis = 0.85)
  abline(h = 0, lty = 2, col = "grey50")
}
boxplot(evaluation ~ factor(metric.eval, levels = names(metrics), labels = c("Boyce", "AUC", "TSS")),
        data = ens, ylim = c(-0.4, 1), outline = FALSE, col = "grey70",
        xlab = "", ylab = "", main = "Ensembles", las = 2, cex.axis = 0.85)
abline(h = 0, lty = 2, col = "grey50")
invisible(dev.off())

message("written: ", dir_out)
