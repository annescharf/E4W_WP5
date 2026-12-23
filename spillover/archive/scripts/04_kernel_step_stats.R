### E4Warning
### Spillover
### 04 - Per-species step statistics from the raw tracking data
### Authors: Anne K Scharf
###
### Summary:
###   The first of the kernel scripts. The fitted kernels alone are not enough to
###   run the dispersal chain: three numbers have to come from the raw daily-step
###   tables, and this script derives them once per species so that 05, 06 and 07
###   only have to read a small CSV.
###
###   1. The observed step distribution (`sl_max` or `sl_median`, migratory steps
###      removed): its maximum (max_step_km) and its upper quantile
###      (q{tail_quant}_step_km). One of the two cuts the fitted kernel off - the
###      heavy tail of a half-Cauchy draws thousands of km, which is impossible in
###      a day, and the kernel developer had no rule for it. Which one is used is
###      `tail_rule` in 00_settings.R (currently the quantile).
###
###   2. stay_share - the share of consecutive day cycles on which the bird kept
###      its roost, i.e. moved it less than `stay_km`. That threshold is ONE
###      GLOBAL VALUE (0.5 km, half a grid cell) for all species, not a per-species
###      one, and it is a distance test only - no clustering, no site identity, so
###      a bird alternating between two roosts counts as keeping neither. The fitted kernels are
###      EXCURSION distances from the night roost (see below), so they always move
###      the bird; in reality a mallard's roost moves a median of 40 m in a day.
###      Without this, the chain has no "stayed put" mass and spreads too fast.
###      07 mixes the kernel with a point mass of this size at the origin.
###
###   3. roost displacement quantiles after 1..n_days_max - the observed benchmark
###      the modelled chain is checked against. The kernel developer could not supply
###      it (question 18), but suggested deriving it from the roost coordinates,
###      which is what this does.
###
###   WHAT THE FITTED DISTANCES ARE (kernel developer, 2026-12-16): `x_1, y_1` is
###   the median NIGHT position (the roost) of a day cycle; `sl_max` is the largest
###   distance from it to any daytime position of that cycle and `sl_median` the
###   median of those distances. Neither is a net displacement - "they shouldn't be
###   used as it is". Chaining them therefore gives how far a bird could have
###   REACHED, not where it is; see spillover/docs/kernels/audit.md.
###
###   NOCTURNAL SPECIES ARE NOT INVERTED (open question 3.14, raised 2026-12-22).
###   The night position is taken as the roost for EVERY species, because that is
###   how the delivered table is built; the kernel developer's answer adds "(for
###   diurnal species)" and it was never followed up. For a nocturnal bird the
###   anchor would be the centre of its active range rather than its roost, and
###   check_6 would not catch it (model and benchmark share the anchor). Five
###   species of the July Donana run are affected; see spillover/docs/roosts.md.
###
###   A day cycle runs from nautical dawn to nautical dawn. Pairs are only used
###   when the two cycles are exactly `k` days apart and belong to the same
###   individual, so gaps in a track do not become long steps.
###
###   Note on the input files (spillover/data/kernels, delivered 2026-12-17): plain CSV, one
###   row per day cycle, distances in KM (as the fits) and coordinates in lon/lat.
###   The distance columns are `sl_max` and `sl_median`, the migratory flag is
###   `migration_nsd` (TRUE = the step was classified as migratory).
###
###   Input : spillover/data/kernels/Studies/{Genus_species}/7_migration/3_active_moves_cleaned.csv
###   Output: spillover/results/kernels/step_stats/{step_hash}/kernel_step_stats_{fit}.csv
###           spillover/results/kernels/step_stats/{step_hash}/roost_displacement_{fit}.csv
###
### HPC: No. A few seconds per species; the tables are a few MB each.
###
### Run from the project folder (e4w), before 05, 06 and 07:
###   Rscript spillover/scripts/04_kernel_step_stats.R

suppressPackageStartupMessages({
  library(data.table)
  library(terra)
})

# species, kernel_dir, sl_var, nsd_filter, fit_id, n_days_max, stay_km, tail_quant,
# step_dir: 00_settings.R
source(file.path("spillover", "scripts", "00_settings.R"))

dir.create(step_dir, recursive = TRUE, showWarnings = FALSE)

read_steps <- function(path) {
  d <- fread(path)
  setDT(d)
  need <- c("individual_local_identifier", "day_cycle_1", "x_1", "y_1",
            "sl_max", "sl_median", "migration_nsd")
  if (any(!need %in% names(d)))
    stop(path, " is missing: ", paste(setdiff(need, names(d)), collapse = ", "))
  d[, day_cycle_1 := as.IDate(day_cycle_1)]
  d
}

stats <- list()
displ <- list()

for (sp in species) {
  sp_tag <- gsub(" ", "_", sp)
  f <- file.path(kernel_dir, "Studies", sp_tag, "7_migration",
                 "3_active_moves_cleaned.csv")
  if (!file.exists(f)) {
    warning("no step table for ", sp, " - skipped (it will have no kernel)")
    next
  }
  d <- read_steps(f)
  n_all <- nrow(d)
  # `%in% FALSE` rather than `== FALSE`: data.table treats an NA in `i` as no
  # match, so a row with an unknown migration flag would be dropped silently.
  # No current table has one; the next delivery might.
  if (nsd_filter) d <- d[migration_nsd %in% FALSE]     # TRUE = migratory steps removed
  if (!nrow(d)) { warning("no steps left for ", sp); next }

  # sl_var ("sl_max" / "sl_median") is both the fit-id suffix and the column name
  if (!sl_var %in% names(d)) stop("no column ", sl_var, " in ", f)
  sl <- d[[sl_var]]                                     # already in km
  # A deployment is file + individual, not the individual alone:
  # individual_local_identifier repeats across files in 20 of the 191 species
  # (Geronticus eremita: 1201 files, 717 ids). Grouping on the id alone chained
  # one bird's night to another bird's, and counted the two as one animal.
  # Measured effect on the kernels is small (Pelecanus onocrotalus q90 37.3 ->
  # 38.7 km, the worst of them), but n_individuals was simply wrong.
  ind_by  <- c("file", "individual_local_identifier")
  ind_by  <- intersect(ind_by, names(d))
  per_ind <- d[, .N, by = ind_by][order(-N)]

  # ---- roost displacement over 1..n_days_max --------------------------------
  # n_days_max, not n_days: with use_epi a species is chained for as long as its
  # infectious window lasts (4 or 5 days per species under the estimated
  # parameters of 01, cap n_days_max = 6), and 07 compares every one of those days
  # against this benchmark. Writing only n_days lags would leave obs_q90_km and
  # ratio_q90 empty for whatever runs longer than that - which is why the lags
  # follow the cap and not the default day count.
  setorderv(d, c(ind_by, "day_cycle_1"))
  lag_rows <- rbindlist(lapply(seq_len(n_days_max), function(k) {
    e <- copy(d)[, `:=`(x2  = data.table::shift(x_1, -k),
                        y2  = data.table::shift(y_1, -k),
                        dc2 = data.table::shift(day_cycle_1, -k)),
                 by = ind_by]
    e <- e[!is.na(x2) & !is.na(x_1) & !is.na(y_1) &
             as.integer(dc2 - day_cycle_1) == k]
    if (!nrow(e)) return(NULL)
    dd <- terra::distance(x = as.matrix(e[, .(x_1, y_1)]),
                          y = as.matrix(e[, .(x2, y2)]),
                          lonlat = TRUE, pairwise = TRUE) / 1000
    # terra::distance returns NaN for a pair of IDENTICAL coordinates (the great
    # circle formula rounds past acos's domain), which happens whenever a bird's
    # median night position repeats exactly - common in a species that keeps its
    # roost. Those pairs are a zero displacement, not a missing one.
    same <- e$x_1 == e$x2 & e$y_1 == e$y2
    dd[same] <- 0
    if (anyNA(dd)) {
      warning(sp, " lag ", k, ": ", sum(is.na(dd)), " of ", length(dd),
              " roost pairs gave no distance - dropped")
      dd <- dd[!is.na(dd)]
    }
    if (!length(dd)) return(NULL)
    data.table(species = sp, fit_id = fit_id, lag_days = k, n_pairs = length(dd),
               obs_q50_km = unname(quantile(dd, 0.50)),
               obs_q90_km = unname(quantile(dd, 0.90)),
               obs_q99_km = unname(quantile(dd, 0.99)),
               obs_stay_share = mean(dd < stay_km))
  }))
  displ[[sp]] <- lag_rows

  stay_share <- if (is.null(lag_rows)) NA_real_ else lag_rows[lag_days == 1, obs_stay_share]

  stats[[sp]] <- data.table(
    species        = sp,
    fit_id         = fit_id,
    n_steps_all    = n_all,
    n_steps_used   = nrow(d),
    # distinct tag ids, and distinct DEPLOYMENTS (file + id). They differ for the
    # 20 species whose ids repeat across files; the deployment is the unit the
    # lag chaining and the independence shares are built on.
    n_individuals  = data.table::uniqueN(d$individual_local_identifier),
    n_deployments  = nrow(per_ind),
    top_ind_share  = per_ind$N[1] / sum(per_ind$N),
    top5_ind_share = sum(per_ind$N[seq_len(min(5, nrow(per_ind)))]) / sum(per_ind$N),
    max_step_km    = max(sl, na.rm = TRUE),
    step_q50_km    = unname(quantile(sl, 0.50, na.rm = TRUE)),
    step_q90_km    = unname(quantile(sl, 0.90, na.rm = TRUE)),
    step_q99_km    = unname(quantile(sl, 0.99, na.rm = TRUE)),
    # the cut-off for tail_rule = "quantile_obs"; the column name carries the
    # quantile so a change of tail_quant cannot silently reuse an old column
    tmp_q          = unname(quantile(sl, tail_quant, na.rm = TRUE)),
    stay_share     = stay_share,
    lon_min = min(d$x_1), lon_max = max(d$x_1),
    lat_min = min(d$y_1), lat_max = max(d$y_1))

  cat(sprintf("%-22s %6d steps, %3d birds (top5 %2.0f%%), max step %7.1f km, stays put %4.1f%% of days\n",
              sp, nrow(d), nrow(per_ind), 100 * stats[[sp]]$top5_ind_share,
              stats[[sp]]$max_step_km, 100 * stay_share))
}

if (!length(stats)) stop("no species had a step table")

stats <- rbindlist(stats)
# the quantile used by tail_rule = "quantile_obs" is named after its own quantile
setnames(stats, "tmp_q", sprintf("q%s_step_km", sub("^0\\.", "", format(tail_quant))))
displ <- rbindlist(displ)
fwrite(stats, file.path(step_dir, sprintf("kernel_step_stats_%s.csv", fit_id)))
fwrite(displ, file.path(step_dir, sprintf("roost_displacement_%s.csv", fit_id)))

cat("\nobserved roost-to-roost displacement (km), the benchmark for 07:\n")
print(displ[, .(species, lag_days, n_pairs,
                q50 = round(obs_q50_km, 2), q90 = round(obs_q90_km, 2),
                q99 = round(obs_q99_km, 2))])
cat("\nwritten to", step_dir, "\n")
