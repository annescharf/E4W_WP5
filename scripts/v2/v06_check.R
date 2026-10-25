################################################################################
### Eu4Warning - pipeline v2
### v06 - Checks: are the models good, and do the maps make sense?
###
### 1. Model table of all species x months: status, records, share of records lost to missing
###    covariates, CV and temporal scores, quality class, most influential covariates
### 2. Map checks on a fixed random sample of land cells: values outside 0-1000, flat maps,
###    missing cells; mean suitability per set and month
### 3. Species richness per set and month (cells at or above the species-month threshold thr10,
###    good models only), full grid
### 4. Observer bias: (a) richness by number of bird records per cell; (b) per country, mean
###    species list length per recorded cell-year against mean richness
### 5. Agreement with the old keeper_HSM maps (Spearman r per species and month)
### 6. Report: <dir_check>/model_check.md
###
### Output: <dir_check>/*.csv, richness_<set>.tif, richness_<set>.png, model_check.md

source("scripts/v2/v00_config.R")
library(parallel)

mask_r <- rast(file.path(dir_env, "mask.tif"))
cells  <- which(!is.na(values(mask_r, mat = FALSE)))
set.seed(seed)
smp    <- sort(sample(cells, min(length(cells), 200000)))       # sample of land cells for checks
xy_smp <- xyFromCell(mask_r, smp)
# values of a map at the sample: by cell number on the model grid, by coordinates otherwise
at_smp <- function (r) {
  if (compareGeom(r, mask_r, stopOnError = FALSE, messages = FALSE)) return(as.matrix(extract(x = r, y = smp)))
  e <- extract(x = r, y = xy_smp); as.matrix(e[, setdiff(names(e), "ID"), drop = FALSE])
}
map_file <- function (sp, set, m) file.path(dir_maps, set, sprintf("%s_%02d.tif", sp_file(sp), m))

#-------------------------------------------------------------------------------
# 1. Model table

files <- list.files(dir_mod, pattern = "^[A-Z].*\\.rds$", full.names = TRUE)
tab <- rbindlist(mclapply(X = files, mc.cores = n_cores, FUN = function(f) {
  x <- readRDS(f)
  rbindlist(lapply(X = 1:12, FUN = function(m) {
    r <- x$months[[m]]
    base <- data.table(species = x$species, month = m, status = r$status,
                       n_records_cellyears = r$n_records_cellyears %||% NA_integer_, n_pres = r$n_pres %||% NA_integer_)
    if (r$status != "modelled") return(base)
    infl <- sort(r$influence, decreasing = TRUE)
    cbind(base, data.table(
      n_pres_used = r$n_pres_used, n_blocks = r$n_blocks_pres, n_vars = length(r$vars), vars = paste(r$vars, collapse = " "),
      auc_gbm = r$cv_gbm[["auc"]], auc_glm = r$cv_glm[["auc"]], auc_cv = r$cv_ens[["auc"]], boyce_cv = r$cv_ens[["boyce"]],
      auc_time = r$time[["auc"]], boyce_time = r$time[["boyce"]], time_year = r$time_year,
      w_gbm = r$weights[["gbm"]], w_glm = r$weights[["glm"]], glm_ok = r$glm_ok, thr10 = r$thr10,
      var1 = names(infl)[1], infl1 = round(infl[[1]], 1), var2 = names(infl)[2], infl2 = round(infl[[2]], 1)))
  }), fill = TRUE)
}), fill = TRUE)
tab[, lost_to_na := round(1 - n_pres / n_records_cellyears, 3)]
tab[, quality := fifelse(status != "modelled", NA_character_,
                 fifelse(auc_cv >= q_auc_min & !is.na(boyce_cv) & boyce_cv >= q_boyce_min &
                         (is.na(auc_time) | auc_time >= q_auc_min), "good",
                 fifelse(auc_cv >= 0.55 & !is.na(boyce_cv) & boyce_cv >= 0, "fair", "poor")))]
sp_info <- fread(file.path(dir_occ, "species.csv"))[, .(species, family, order)]
tab <- merge(tab, sp_info, by = "species", all.x = TRUE)
fwrite(x = tab[order(species, month)], file = file.path(dir_check, "models_species_month.csv"))

mod  <- tab[status == "modelled"]
good <- mod[quality == "good"]
q3   <- function (x) paste(round(quantile(x, c(0.1, 0.5, 0.9), na.rm = TRUE), 2), collapse = " / ")
summ <- list(
  status   = tab[, .N, by = status][order(-N)],
  quality  = mod[, .N, by = quality][order(quality)],
  by_month = dcast(mod[, .N, by = .(month, quality)], month ~ quality, value.var = "N", fill = 0),
  scores   = data.table(score = c("CV AUC", "CV Boyce", "temporal AUC", "temporal Boyce", "CV AUC gbm", "CV AUC glm"),
                        q10_median_q90 = c(q3(mod$auc_cv), q3(mod$boyce_cv), q3(mod$auc_time), q3(mod$boyce_time),
                                           q3(mod$auc_gbm), q3(mod$auc_glm))),
  by_npres = mod[, .(n = .N, auc = round(median(auc_cv), 2), boyce = round(median(boyce_cv, na.rm = TRUE), 2),
                     good = round(mean(quality == "good"), 2)),
                 by = .(n_pres = cut(n_pres_used, c(0, 50, 100, 300, 1000, Inf)))][order(n_pres)],
  top_var  = mod[, .N, by = var1][order(-N)],
  lost_na  = mod[, .(median = median(lost_to_na), q90 = quantile(lost_to_na, 0.9)), by = month][order(month)]
)
print(summ)

#-------------------------------------------------------------------------------
# 2. Map checks (sample of land cells)

jobs <- CJ(i = seq_len(nrow(mod)), set = pred_sets)
mc <- rbindlist(mclapply(X = split(jobs, by = "set"), mc.cores = length(pred_sets), FUN = function(j) {
  rbindlist(lapply(X = j$i, FUN = function(i) {
    f <- map_file(mod$species[i], j$set[1], mod$month[i])
    if (!file.exists(f)) return(data.table(species = mod$species[i], month = mod$month[i], set = j$set[1], exists = FALSE))
    v <- at_smp(rast(f))[, 1]
    data.table(species = mod$species[i], month = mod$month[i], set = j$set[1], exists = TRUE,
               share_na = round(mean(is.na(v)), 4), min = min(v, na.rm = TRUE), max = max(v, na.rm = TRUE),
               mean = round(mean(v, na.rm = TRUE), 1), sd = round(sd(v, na.rm = TRUE), 1),
               share_above_thr = round(mean(v >= mod$thr10[i], na.rm = TRUE), 3))
  }), fill = TRUE)
}), fill = TRUE)
mc[exists == TRUE, flag := fifelse(max > 1000 | min < 0, "out of range",
                         fifelse(sd < 5, "flat map", fifelse(share_na > 0.05, "> 5 % of land cells NA", "ok")))]
mc[exists == FALSE, flag := fifelse(mapply(set_month_ready, set, month), "no map (layers on hand)", "no layers yet")]
fwrite(x = mc, file = file.path(dir_check, "map_checks.csv"))
map_summ <- mc[, .N, by = .(set, flag)][order(set, flag)]
mean_suit <- dcast(mc[exists == TRUE, .(mean = round(mean(mean))), by = .(set, month)], month ~ set, value.var = "mean")
print(map_summ); print(mean_suit)

#-------------------------------------------------------------------------------
# 3. Richness (good models), full grid, block-wise via app()

rich_jobs <- CJ(set = pred_sets, month = 1:12)
rich_files <- mclapply(X = seq_len(nrow(rich_jobs)), mc.cores = n_cores, mc.preschedule = FALSE, FUN = function(k) {
  s <- rich_jobs$set[k]; m <- rich_jobs$month[k]
  g <- good[month == m]
  f <- map_file(g$species, s, m); ok <- file.exists(f)
  if (sum(ok) == 0) return(NA_character_)
  terraOptions(memfrac = 0.1, progress = 0)
  thr <- g$thr10[ok]
  out <- file.path(dir_check, sprintf("richness_%s_%02d.tif", s, m))
  app(x = rast(f[ok]), fun = function(v) { v <- as.matrix(v); n <- rowSums(sweep(v, 2, thr, ">="), na.rm = TRUE); n[rowSums(!is.na(v)) == 0] <- NA; n },
      filename = out, overwrite = TRUE, wopt = list(datatype = "INT2U", names = month.abb[m]))
  out
})
rich <- list(); rich_tab <- list()
for (s in pred_sets) {
  f <- unlist(rich_files[rich_jobs$set == s])
  have <- !is.na(f)
  if (!any(have)) next
  r <- rast(f[have])
  writeRaster(x = r, filename = file.path(dir_check, sprintf("richness_%s.tif", s)), overwrite = TRUE, datatype = "INT2U")
  file.remove(f[have])
  rich[[s]] <- r
  v <- at_smp(r)
  rich_tab[[s]] <- data.table(set = s, month = rich_jobs[set == s]$month[have], good_models = sapply(rich_jobs[set == s]$month[have], function(m) nrow(good[month == m])),
                              mean_richness = round(colMeans(v, na.rm = TRUE), 1), max_richness = apply(v, 2, max, na.rm = TRUE))
  png(filename = file.path(dir_check, sprintf("richness_%s.png", s)), width = 2400, height = 1800, res = 150)
  plot(r, col = hcl.colors(n = 50, palette = "YlGnBu", rev = TRUE), nc = 4, axes = FALSE, maxcell = 2e6,
       main = paste(names(r), if (s == "avg") "(average)" else s))
  dev.off()
}
rich_tab <- rbindlist(rich_tab)
fwrite(x = rich_tab, file = file.path(dir_check, "richness_by_month.csv"))
print(dcast(rich_tab, month ~ set, value.var = "mean_richness"))

#-------------------------------------------------------------------------------
# 4. Observer bias

occ <- readRDS(file.path(dir_occ, "occ_cells.rds"))
rec <- occ[, .(n = sum(n_rec)), by = cell]
dens <- integer(ncell(mask_r)); dens[rec$cell] <- rec$n
rich_avg <- rowMeans(at_smp(rich[["avg"]]), na.rm = TRUE)
bias <- data.table(records = cut(dens[smp], breaks = c(-1, 0, 10, 100, 1000, Inf), labels = c("0", "1-10", "11-100", "101-1000", ">1000")),
                   richness = rich_avg)[, .(n_cells = .N, mean_richness = round(mean(richness, na.rm = TRUE), 1)), by = records][order(records)]
bias[, relative := round(mean_richness / mean_richness[1], 2)]
rho_bias <- round(cor(dens[smp], rich_avg, method = "spearman", use = "complete.obs"), 2)
fwrite(x = bias, file = file.path(dir_check, "bias_richness_vs_records.csv"))

# list length per country (species per recorded cell-year) against richness
eu <- vect(eu_file)
cty_r <- rasterize(x = eu, y = mask_r, field = "country")
cty_v <- as.character(values(cty_r, mat = FALSE, dataframe = TRUE)[[1]])
cell_cty <- data.table(cell = unique(occ$cell))[, country := cty_v[cell]][!is.na(country)]
lists <- occ[!is.na(species), .(n_sp = .N), by = .(cell, year, month)][cell_cty, on = "cell", nomatch = 0]
cty_tab <- lists[, .(cellyears = .N, species_per_cellyear = round(mean(n_sp), 1)), by = country]
cty_rich <- data.table(country = cty_v[smp], richness = rich_avg)[, .(mean_richness = round(mean(richness, na.rm = TRUE), 1)), by = country]
cty_tab <- merge(cty_tab, cty_rich, by = "country")[order(-cellyears)]
rho_lists <- round(cor(cty_tab$species_per_cellyear, cty_tab$mean_richness, method = "spearman"), 2)
fwrite(x = cty_tab, file = file.path(dir_check, "bias_country_list_length.csv"))
print(bias); print(cty_tab)

#-------------------------------------------------------------------------------
# 5. Agreement with keeper_HSM (old biomod2 maps, 2013-2022)

cmp <- rbindlist(mclapply(X = seq_len(nrow(mod)), mc.cores = n_cores, FUN = function(i) {
  f_old <- file.path("keeper_HSM", sprintf("%s_%d.tif", sp_file(mod$species[i]), mod$month[i]))
  f_new <- map_file(mod$species[i], "avg", mod$month[i])
  if (!file.exists(f_old) || !file.exists(f_new)) return(NULL)
  o <- at_smp(rast(f_old))[, 1]; o[o < 0] <- NA        # keeper_HSM NoData is -3.4e38
  n <- at_smp(rast(f_new))[, 1]
  data.table(species = mod$species[i], month = mod$month[i], quality = mod$quality[i],
             rho = suppressWarnings(cor(o, n, method = "spearman", use = "complete.obs")))
}))
if (nrow(cmp) > 0) {
  fwrite(x = cmp, file = file.path(dir_check, "agreement_with_keeper_HSM.csv"))
  cmp_summ <- cmp[, .(n = .N, median_rho = round(median(rho, na.rm = TRUE), 2)), by = quality]
  print(cmp_summ)
} else cmp_summ <- data.table()

#-------------------------------------------------------------------------------
# 6. Report

md <- function (x) paste(c(paste("|", paste(names(x), collapse = " | "), "|"),
                           paste("|", paste(rep("---", ncol(x)), collapse = " | "), "|"),
                           apply(x, 1, function(r) paste("|", paste(r, collapse = " | "), "|"))), collapse = "\n")
writeLines(con = file.path(dir_check, "model_check.md"), text = c(
  "# Model check", "", paste("Made by scripts/v2/v06_check.R on", Sys.Date()), "",
  "## Models", "", md(summ$status), "", md(summ$quality), "",
  "Scores on held-out data (10 % quantile / median / 90 % quantile):", "", md(summ$scores), "",
  "By number of presences:", "", md(summ$by_npres), "",
  "Most influential covariate (counts of species-months):", "", md(summ$top_var), "",
  "Share of presence cell-years lost to missing covariates, per month:", "", md(summ$lost_na), "",
  "## Maps", "", md(map_summ), "", "Mean suitability (sample of land cells):", "", md(mean_suit), "",
  "## Richness (good models)", "", md(dcast(rich_tab, month ~ set, value.var = "mean_richness")), "",
  "## Observer bias", "", paste("Spearman r between records per cell and mean richness:", rho_bias), "", md(bias), "",
  paste("Spearman r across countries between species per recorded cell-year and mean richness:", rho_lists,
        "(a strong positive value means richness follows how complete the species lists are)"), "",
  md(cty_tab), "",
  "## Agreement with keeper_HSM (Spearman r)", "", if (nrow(cmp_summ) > 0) md(cmp_summ) else "no overlapping maps"))
message("report: ", file.path(dir_check, "model_check.md"))

################################################################################
