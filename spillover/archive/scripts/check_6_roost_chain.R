### E4Warning
### Spillover
### CHECK 6 - Does the chained roost kernel reproduce the OBSERVED multi-day
###           roost displacement? (the model's one out-of-sample validation)
### Authors: Anne K Scharf
###
### NOT A PIPELINE STEP, but unlike the other checks this one ASSERTS. It exits
### non-zero when the model fails its own benchmark, so it can be run in a
### driver. The pipeline is 01, 02 -> 03 -> 04 -> 05, 06 -> 07 -> 08 -> 09 ->
### 10 -> 11 -> 12 -> 13 (README.md).
###
### Summary:
###   07 moves the roost with K_roost = (1 - stay) * K_excursion + stay * delta_0:
###   the bird stays put with its measured probability, and when it does move the
###   roost it is assumed to move like a daytime foraging EXCURSION, because that
###   is the distribution that was fitted. That assumption is the weakest joint in
###   the model - 04 measures the real roost-to-roost displacement and 07 does not
###   use it - so it has to be tested rather than asserted.
###
###   The test: draw N birds, chain them through K_roost for 1..n_days_max days
###   (stay put with probability `stay`, otherwise draw a distance from the
###   truncated fitted kernel and a uniform angle), and compare the q90 of the net
###   displacement against 04's observed roost displacement at the same lag.
###
###   WHY LAG 1 IS NOT THE TEST. `stay_share` is measured from the lag-1
###   displacements, so at lag 1 the model is reproducing its own calibration.
###   Lags 2 and up are out of sample and are what this script reports on.
###
###   This is a KERNEL test, deliberately. It runs on the bare kernel with no
###   habitat weighting and no grid, so a failure points at the kernel and not at
###   the suitability map or the raster resolution. It is also why it is fast
###   (seconds for all 99 species) and needs nothing but 04's output.
###
###   What it does NOT test: the habitat weighting, the reach step, the community
###   sum, or anything downstream of 07. 06 tests the convolution numerics on day
###   1; check_5 draws the kernel machinery; this tests the roost kernel against
###   data. Nothing yet tests the weighted chain end to end.
###
### Outputs (step_dir of 04, so it travels with the statistics it tests):
###   roost_chain_check_{fit_id}.csv  - per species and lag: modelled vs observed
###   roost_chain_check_{fit_id}.png  - the same as a figure
###
### Run from the project folder (e4w), after 04:
###   Rscript spillover/scripts/check_6_roost_chain.R
###   Rscript spillover/scripts/check_6_roost_chain.R --draws=50000

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
})

# species, kernel_dir, fit_id, step_dir, n_days_max, L_km, stay_km: 00_settings.R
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
n_draw <- as.integer(arg_val(name = "draws", default = "20000"))
if (is.na(n_draw) || n_draw < 1000)
  stop("--draws= must be a whole number of at least 1000")

# How far the median species-lag may be from the observations before this script
# calls the model wrong. A factor of 2 on a q90 is loose, and deliberately so:
# the point is to catch a kernel that is wrong by an order of magnitude, which is
# what a mis-specified roost step would look like.
tol_lo <- 0.5
tol_hi <- 2.0

set.seed(1)

st <- step_stats(fit_id = fit_id)
obs_file <- file.path(step_dir, sprintf("roost_displacement_%s.csv", fit_id))
if (!file.exists(obs_file))
  stop("run 04 first - missing ", obs_file)
obs <- fread(obs_file)
kt  <- suppressWarnings(read_fits(sp_list = st$species))

cat("chaining ", nrow(kt), " kernels, ", n_draw, " draws, lags 1-", n_days_max, "\n", sep = "")

res <- rbindlist(lapply(seq_len(nrow(kt)), function(i) {
  sp <- kt$species[i]
  k  <- kt$kernel[i]
  p  <- parse_pars(kt$parameters[i])
  s  <- st$stay_share[st$species == sp]
  if (!length(s) || !is.finite(s)) return(NULL)
  # the same window 07 cuts the kernel at, so the test uses the kernel the model
  # actually flies and not the untruncated fit
  radius_km <- kernel_radius(sp = sp, kernel = k, p = p, L = L_km,
                             dx_km = 1, st = st)
  x <- numeric(n_draw)
  y <- numeric(n_draw)
  out <- vector("list", n_days_max)
  for (lag in seq_len(n_days_max)) {
    moved <- runif(n = n_draw) >= s
    nm <- sum(moved)
    if (nm) {
      r  <- q_trunc(u = runif(n = nm), kernel = k, p = p, L = L_km)
      r  <- pmin(r, radius_km)
      th <- runif(n = nm, min = 0, max = 2 * pi)
      x[moved] <- x[moved] + r * cos(th)
      y[moved] <- y[moved] + r * sin(th)
    }
    o <- obs[species == sp & lag_days == lag]
    if (!nrow(o)) next
    d <- sqrt(x^2 + y^2)
    out[[lag]] <- data.table(
      species = sp, kernel = k, lag_days = lag, stay_share = s,
      n_pairs = o$n_pairs[1],
      mod_q50_km = unname(quantile(x = d, probs = 0.50)),
      mod_q90_km = unname(quantile(x = d, probs = 0.90)),
      obs_q50_km = o$obs_q50_km[1],
      obs_q90_km = o$obs_q90_km[1])
  }
  rbindlist(out)
}))

if (!nrow(res)) stop("no species could be compared - check that 04 wrote both files")

res[, ratio_q90 := fifelse(obs_q90_km > 0, mod_q90_km / obs_q90_km, NA_real_)]
res[, fit_id := fit_id]
# a species whose observed q90 is below the grid cell cannot be told apart from
# zero by the model either, so it is reported but kept out of the verdict
res[, below_grid := obs_q90_km < stay_km]

out_check <- check_dir(check = "roost_chain", what = fit_id, site = "kernels")
cat("writing this check into:", out_check, "\n")
fwrite(res, file.path(out_check, sprintf("roost_chain_check_%s.csv", fit_id)))

# ---- the verdict -----------------------------------------------------------
out_of_sample <- res[lag_days >= 2 & !below_grid & is.finite(ratio_q90)]
by_lag <- res[is.finite(ratio_q90), .(
  species      = .N,
  below_grid   = sum(below_grid),
  median_ratio = round(median(ratio_q90[!below_grid]), 2),
  within_2x    = sum(ratio_q90 >= tol_lo & ratio_q90 <= tol_hi & !below_grid),
  too_wide     = sum(ratio_q90 > tol_hi & !below_grid),
  too_narrow   = sum(ratio_q90 < tol_lo & !below_grid)), by = lag_days][order(lag_days)]

cat("\nmodelled / observed roost displacement q90, by lag",
    "\n(lag 1 is CALIBRATION - stay_share is measured from it - lags 2+ are the test)\n\n")
print(by_lag, row.names = FALSE)

med <- median(out_of_sample$ratio_q90)
within <- mean(out_of_sample$ratio_q90 >= tol_lo & out_of_sample$ratio_q90 <= tol_hi)
cat(sprintf("\nout of sample (lag >= 2, %d species-lags): median ratio %.2f, %.0f %% within a factor of 2\n",
            nrow(out_of_sample), med, 100 * within))
cat(sprintf("species whose observed q90 is below one roost move (%.1f km) and cannot be resolved: %d\n",
            stay_km, uniqueN(res[below_grid == TRUE]$species)))

# ---- the figure ------------------------------------------------------------
pl <- res[is.finite(ratio_q90) & !below_grid]
p <- ggplot(pl, aes(x = factor(lag_days), y = ratio_q90)) +
  geom_hline(yintercept = 1, colour = "grey30") +
  geom_hline(yintercept = c(tol_lo, tol_hi), linetype = "dashed", colour = "grey60") +
  geom_boxplot(outlier.size = 0.6, fill = "grey92") +
  scale_y_log10() +
  labs(x = "lag (days between the two roosts)",
       y = "modelled / observed q90   (1 = agreement)",
       title = "Does the chained roost kernel match the tracking data?",
       subtitle = paste0(
         "Each box is ", uniqueN(pl$species), " species at one lag. The model chains K_roost = (1-stay)*K_excursion + stay*delta;\n",
         "the benchmark is the roost-to-roost displacement measured directly from the tracking data (04).\n",
         "LAG 1 IS CALIBRATION, not a test: stay_share is measured from exactly those pairs. Lags 2 and up are out of sample."),
       caption = paste0(
         sprintf("Out of sample (lag >= 2): median ratio %.2f, %.0f %% of species-lags within a factor of 2 (dashed). ",
                 med, 100 * within),
         sprintf("%d species whose observed q90 is below %.1f km are left out - the model cannot resolve them either.\n",
                 uniqueN(res[below_grid == TRUE]$species), stay_km),
         "Bare kernel: no habitat weighting, no grid, so a failure here is the kernel and not the suitability map. ",
         tail_rule_label(), ". fit ", fit_id, ", ", n_draw, " draws.")) +
  theme_minimal(base_size = 11) +
  theme(plot.caption = element_text(hjust = 0, colour = "grey30"),
        plot.subtitle = element_text(colour = "grey30"))

png_file <- file.path(out_check, sprintf("roost_chain_check_%s.png", fit_id))
ggsave(filename = png_file, plot = p, width = 10, height = 6.5, dpi = 200)
cat("written:", png_file, "\n")

# ---- assert ----------------------------------------------------------------
# The whole point of a check: it fails. A median out-of-sample ratio outside the
# tolerance means the chained roost kernel does not reproduce the displacements
# the birds were actually observed to make, and no result downstream of 07 should
# be believed until that is understood.
if (!is.finite(med) || med < tol_lo || med > tol_hi)
  stop(sprintf("FAILED: out-of-sample median ratio %.2f is outside [%.1f, %.1f]. ",
               med, tol_lo, tol_hi),
       "The chained roost kernel does not reproduce the observed roost displacement; ",
       "see ", png_file)
if (within < 0.5)
  warning(sprintf("only %.0f %% of out-of-sample species-lags are within a factor of 2 ",
                  100 * within),
          "(median is still acceptable) - the kernel fits the community on average ",
          "but not species by species; see ", png_file)

cat("\nPASSED: the chained roost kernel reproduces the observed displacement out of sample.\n")
