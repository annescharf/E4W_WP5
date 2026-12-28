### E4Warning
### Spillover
### CHECK 7 - How much does `stay_km` matter, and is 0.5 km the right value?
### Authors: Anne K Scharf
###
### NOT A PIPELINE STEP, and unlike check_6 it does NOT assert: it is a sweep,
### not a pass/fail. The pipeline is 01, 02 -> 03 -> 04 -> 05, 06 -> 07 -> 08 ->
### 09 -> 10 -> 11 -> 12 -> 13 (README.md).
###
### Summary:
###   `stay_km` decides what counts as "the bird kept its roost": consecutive day
###   cycles whose median night positions are less than this far apart. That share
###   (`stay_share`, 04) becomes the point mass at the origin of
###   K_roost = (1 - stay) * K_excursion + stay * delta_0 in 07, so `stay_km`
###   directly controls how fast the chain spreads. It was set to 0.5 km because
###   that is half a grid cell (1/120 deg ~ 0.927 km) - a raster convenience, with
###   no entry in collaboration/decision_log.md justifying it.
###
###   THE OBSERVED ROOST DISPLACEMENT DOES NOT DEPEND ON `stay_km`, so the
###   threshold can be chosen by measurement instead of by convenience. For each
###   candidate this script:
###     1. recomputes stay_share per species from the raw lag-1 displacements;
###     2. chains the kernel exactly as check_6 does (stay put with probability
###        stay_share, else draw from the truncated fitted kernel, uniform angle);
###     3. scores the modelled q90 against 04's OBSERVED q90 at lags >= 2.
###
###   Lags 2 and up are out of sample: stay_share is calibrated on lag 1, so
###   scoring on lag 1 would reward a threshold for reproducing its own
###   calibration. The set of species left out of the verdict is held FIXED at
###   the current definition (observed q90 < 0.5 km), because `below_grid` in
###   check_6 depends on stay_km and a moving exclusion set would make the
###   candidates incomparable.
###
###   Result when this was first run (2026-12-22, 99 July species, 470
###   species-lags): the chain is INSENSITIVE between 0.25 and 1 km and 0.5 km is
###   where the modelled q90 matches the observed one best - median ratio 0.979,
###   against 1.305 at 0.1 km (too wide) and 0.578 at 2 km (too narrow). A finer
###   sweep puts the perfectly calibrated value near 0.47 km. The value in use is
###   therefore the calibrated one, and was left alone. See validation.md 5b and
###   docs/roosts.md 2.
###
###   WHAT IT CANNOT TELL YOU. The criterion rests on the same roost positions as
###   the model, so a systematic error in the roost DEFINITION - the nocturnal
###   species of open question 3.14 - would pass this test invisibly. And it
###   varies one global number: a per-species threshold scaled to each species'
###   own movement is a different rule and is not tested here.
###
###   Input : spillover/data/kernels/Studies/{Genus_species}/7_migration/3_active_moves_cleaned.csv
###           spillover/results/kernels/step_stats/{step_hash}/roost_displacement_{fit}.csv  (04)
###           spillover/results/kernels/step_stats/{step_hash}/kernel_step_stats_{fit}.csv   (04)
###   Output: {step_dir}/stay_km_sensitivity_{fit}.csv   one row per candidate
###           {step_dir}/stay_km_sensitivity_{fit}.png   the same as a figure
###
### HPC: No. About a minute for 5 candidates over 99 species at 10000 draws.
###
### Run from the project folder (e4w), after 04:
###   Rscript spillover/scripts/check_7_stay_km_sensitivity.R
###   Rscript spillover/scripts/check_7_stay_km_sensitivity.R --draws=20000
###   Rscript spillover/scripts/check_7_stay_km_sensitivity.R --stay=0.35,0.4,0.45,0.5,0.55,0.6,0.7

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(terra)
})

# species, kernel_dir, fit_id, step_dir, n_days_max, L_km, stay_km, nsd_filter:
# 00_settings.R
# A check is not a run, and its report is not a cache: every invocation writes
# into its own folder under spillover/results/checks/kernels/{check}/{stamp}/
# (00_settings.R, check_dir()). What it READS - 04's tables - stays in
# step_dir, which is a cache of the kernel set and is meant to be rewritten.
run_role <- "check"
source(file.path("spillover", "scripts", "00_settings.R"))
source(file.path("spillover", "scripts", "00_kernel_functions.R"))

arg_val <- function(name, default) {
  a <- grep(pattern = sprintf("^--%s=", name), x = commandArgs(trailingOnly = TRUE),
            value = TRUE)
  if (!length(a)) return(default)
  sub(pattern = sprintf("^--%s=", name), replacement = "", x = a[1])
}
n_draw <- as.integer(arg_val(name = "draws", default = "10000"))
if (is.na(n_draw) || n_draw < 1000)
  stop("--draws= must be a whole number of at least 1000")
cands <- as.numeric(strsplit(x = arg_val(name = "stay", default = "0.1,0.25,0.5,1,2"),
                             split = ",")[[1]])
if (anyNA(cands) || any(cands <= 0))
  stop("--stay= must be a comma-separated list of positive distances in km")
# the value in use is always swept, so the table always says where we stand
cands <- sort(unique(c(cands, stay_km)))

st  <- step_stats(fit_id = fit_id)
obs_file <- file.path(step_dir, sprintf("roost_displacement_%s.csv", fit_id))
if (!file.exists(obs_file)) stop("run 04 first - missing ", obs_file)
obs <- fread(obs_file)
kt  <- suppressWarnings(read_fits(sp_list = st$species))

cat(sprintf("sweeping stay_km over %s km; %d kernels, %d draws, lags 1-%d\n",
            paste(cands, collapse = ", "), nrow(kt), n_draw, n_days_max))

#-------------------------------------------------------------------------------
# The lag-1 roost displacements, exactly as 04 derives them
#
# 04 writes only the summary, not the distances, so they are recomputed here:
# the whole point is to re-threshold them, which needs the raw values.

lag1 <- rbindlist(lapply(species, function(sp) {
  f <- file.path(kernel_dir, "Studies", gsub(" ", "_", sp), "7_migration",
                 "3_active_moves_cleaned.csv")
  if (!file.exists(f)) return(NULL)
  d <- fread(f)
  setDT(d)
  d[, day_cycle_1 := as.IDate(day_cycle_1)]
  if (nsd_filter) d <- d[migration_nsd %in% FALSE]
  if (!nrow(d)) return(NULL)
  # file + individual, as 04: individual_local_identifier repeats across files
  ind_by <- intersect(c("file", "individual_local_identifier"), names(d))
  setorderv(d, c(ind_by, "day_cycle_1"))
  e <- copy(d)[, `:=`(x2  = data.table::shift(x_1, -1L),
                      y2  = data.table::shift(y_1, -1L),
                      dc2 = data.table::shift(day_cycle_1, -1L)),
               by = ind_by]
  e <- e[!is.na(x2) & !is.na(x_1) & !is.na(y_1) &
           as.integer(dc2 - day_cycle_1) == 1L]
  if (!nrow(e)) return(NULL)
  dd <- terra::distance(x = as.matrix(e[, .(x_1, y_1)]),
                        y = as.matrix(e[, .(x2, y2)]),
                        lonlat = TRUE, pairwise = TRUE) / 1000
  # identical coordinates give NaN from the great-circle formula; they are a
  # zero displacement, not a missing one (same fix as 04)
  dd[e$x_1 == e$x2 & e$y_1 == e$y2] <- 0
  dd <- dd[!is.na(dd)]
  if (!length(dd)) return(NULL)
  data.table(species = sp, d_km = dd)
}))
if (!nrow(lag1)) stop("no lag-1 roost displacements could be computed")
cat(sprintf("lag-1 roost displacements for %d species\n", uniqueN(lag1$species)))

# held fixed across candidates, see the header
fixed_below <- obs[lag_days == 1L & obs_q90_km < 0.5, species]

#-------------------------------------------------------------------------------
# One species, one stay_share: the chain of check_6

chain_one <- function(sp, s) {
  i <- match(sp, kt$species)
  if (is.na(i) || !is.finite(s)) return(NULL)
  k <- kt$kernel[i]
  p <- parse_pars(kt$parameters[i])
  radius_km <- kernel_radius(sp = sp, kernel = k, p = p, L = L_km, dx_km = 1, st = st)
  x <- numeric(n_draw)
  y <- numeric(n_draw)
  out <- vector("list", n_days_max)
  for (lag in seq_len(n_days_max)) {
    moved <- runif(n = n_draw) >= s
    nm <- sum(moved)
    if (nm) {
      r  <- pmin(q_trunc(u = runif(n = nm), kernel = k, p = p, L = L_km), radius_km)
      th <- runif(n = nm, min = 0, max = 2 * pi)
      x[moved] <- x[moved] + r * cos(th)
      y[moved] <- y[moved] + r * sin(th)
    }
    o <- obs[species == sp & lag_days == lag]
    if (!nrow(o)) next
    d <- sqrt(x^2 + y^2)
    out[[lag]] <- data.table(species = sp, lag_days = lag, stay_share = s,
                             mod_q90_km = unname(quantile(x = d, probs = 0.90)),
                             obs_q90_km = o$obs_q90_km[1])
  }
  rbindlist(out)
}

#-------------------------------------------------------------------------------
# The sweep

per_lag <- rbindlist(lapply(cands, function(sk) {
  ss <- lag1[, .(stay_share = mean(d_km < sk)), by = species]
  # the same seed for every candidate, so the differences are the threshold and
  # not the draws
  set.seed(1)
  r <- rbindlist(lapply(ss$species, function(sp)
    chain_one(sp = sp, s = ss$stay_share[ss$species == sp])))
  if (!nrow(r)) return(NULL)
  r[, `:=`(stay_km_cand = sk,
           ratio = fifelse(obs_q90_km > 0, mod_q90_km / obs_q90_km, NA_real_),
           in_verdict = lag_days >= 2L & !species %in% fixed_below)]
  r[]
}))
if (!nrow(per_lag)) stop("no species could be compared - check that 04 wrote both files")

# mean stay_share is taken over SPECIES, not over the verdict species-lags, so
# it is the same quantity the documentation quotes and is not weighted by how
# many lags each species happens to contribute
sp_share <- per_lag[, .(stay_share = stay_share[1]), by = .(stay_km_cand, species)
                   ][, .(mean_stay_share = round(mean(stay_share), 3)), by = stay_km_cand]

res <- per_lag[in_verdict == TRUE & is.finite(ratio),
               .(n_species_lags  = .N,
                 median_ratio    = round(median(ratio), 3),
                 pct_within_2x   = round(100 * mean(ratio > 0.5 & ratio < 2)),
                 median_abs_log2 = round(median(abs(log2(ratio))), 3)),
               by = .(stay_km = stay_km_cand)][order(stay_km)]
res <- merge(x = res, y = sp_share, by.x = "stay_km", by.y = "stay_km_cand",
             all.x = TRUE, sort = TRUE)
setcolorder(res, c("stay_km", "mean_stay_share", "n_species_lags"))
# the setting is copied out first: inside the table `stay_km` is the column
stay_km_in_use <- stay_km
res[, in_use := abs(stay_km - stay_km_in_use) < 1e-9]

cat("\n=== stay_km sensitivity (lags >= 2, verdict set fixed at observed q90 < 0.5 km) ===\n")
print(res, row.names = FALSE)
cat("\nmedian_ratio 1.0 = the chain matches the observed q90; < 1 too narrow, > 1 too wide.\n")
cat("median_abs_log2 is the typical factor-error in log2 units; smaller is better.\n")
best_cal <- res$stay_km[which.min(abs(res$median_ratio - 1))]
best_err <- res$stay_km[which.min(res$median_abs_log2)]
cat(sprintf("\nbest calibrated: %.2f km (ratio closest to 1).  smallest typical error: %.2f km.\n",
            best_cal, best_err))
cat(sprintf("in use (00_settings.R): %.2f km", stay_km))
if (isTRUE(all.equal(best_cal, stay_km)) || isTRUE(all.equal(best_err, stay_km)))
  cat(" - which this sweep supports.\n") else
  cat(" - which this sweep does NOT pick; see docs/roosts.md 2 before changing it.\n")

out_check <- check_dir(check = "stay_km_sensitivity", what = fit_id, site = "kernels")
cat("writing this check into:", out_check, "\n")
csv_file <- file.path(out_check, sprintf("stay_km_sensitivity_%s.csv", fit_id))
fwrite(res, csv_file)
cat("written:", csv_file, "\n")

#-------------------------------------------------------------------------------
# Figure: the ratio against the threshold, per lag and overall

pl <- per_lag[in_verdict == TRUE & is.finite(ratio)]
# a species that never moves its roost in the simulation has a modelled q90 of
# exactly 0, which has no place on a log axis; they are counted, not hidden
n_zero <- pl[ratio <= 0, .N]
pl <- pl[ratio > 0]
p <- ggplot(pl, aes(x = factor(stay_km_cand), y = ratio)) +
  geom_hline(yintercept = 1, colour = "grey30") +
  geom_hline(yintercept = c(0.5, 2), linetype = "dashed", colour = "grey60") +
  geom_boxplot(outlier.size = 0.5, fill = "grey92") +
  scale_y_log10() +
  labs(x = "stay_km (km) - a roost move below this counts as 'stayed'",
       y = "modelled / observed q90   (1 = agreement)",
       title = "How much does stay_km matter?",
       subtitle = paste0(
         "Each box is ", uniqueN(pl$species), " species at lags 2-", n_days_max,
         ", out of sample (stay_share is calibrated on lag 1).\n",
         "The observed benchmark does not depend on stay_km, so the threshold can be chosen by measurement."),
       caption = paste0(
         sprintf("In use: %.2f km (half a grid cell). Best calibrated here: %.2f km. ",
                 stay_km, best_cal),
         "A threshold that is too small leaves the chain too wide, too large pins it in place.\n",
         "Bare kernel: no habitat weighting, no grid. ", tail_rule_label(),
         ". fit ", fit_id, ", ", n_draw, " draws. Species whose observed q90 is below 0.5 km are left out.",
         if (n_zero) sprintf("\n%d species-lags whose modelled q90 is exactly 0 (the roost never moved) are off the log scale.", n_zero) else "")) +
  theme_minimal(base_size = 11) +
  theme(plot.caption = element_text(hjust = 0, colour = "grey30"),
        plot.subtitle = element_text(colour = "grey30"))

png_file <- file.path(out_check, sprintf("stay_km_sensitivity_%s.png", fit_id))
ggsave(filename = png_file, plot = p, width = 10, height = 6.5, dpi = 200)
cat("written:", png_file, "\n")
