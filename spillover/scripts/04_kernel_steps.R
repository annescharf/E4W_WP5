### E4Warning
### Spillover
### 04 - What the REAL kernel data looks like: step and roost-displacement ranges
### Authors: Anne K Scharf
###
### A PIPELINE STEP, and it was not always treated as one: it reads nothing but
### the delivered kernel data and writes one row per species, so that any claim
### about "what is realistic" can be checked instead of remembered - but 06
### STOPS without the table it writes (the tail cut and the roost-fidelity share
### come from here). It was called summarise_real_kernels.R and sat outside the
### numbering until 2026-12-26, which hid that dependency.
###
### WHY IT EXISTS. `side_synthetic_kernels.R` sets its six invented species to
### the measured extremes of the real data. Those six numbers have to come from
### somewhere that can be re-run, or they are folklore. This is that somewhere.
###
### WHAT IT MEASURES, per species, over `spillover/data/kernels/Studies/`:
###   - the maximum daily step `sl_max`: q50, q90, q99, q99.9 and the maximum;
###   - the roost displacement at lag 1: the distance between the roosts of two
###     day cycles ONE DAY apart within the same deployment - q50, q90, q99,
###     the maximum, and `stay_share`, the share of those pairs below stay_km.
###
### CONVENTIONS, the same ones the archived `04_kernel_step_stats.R` used, so
### the two tables are comparable:
###   - non-migratory steps only (`migration_nsd == FALSE`);
###   - a deployment is `file` + `individual_local_identifier`, so no pair is
###     formed across two deployments of the same bird;
###   - distances recomputed with `terra::distance()` on the sphere, not taken
###     from the delivered `sl_` columns, for the roost pairs;
###   - `stay_km` = 0.5.
### VERIFIED 2026-12-23 against
### `archive/results/kernels/step_stats/r999941/kernel_step_stats_nsd_TRUE_sl_max.csv`:
### on the 99 species that table also covers, step_q50, step_q90, q999, max and
### stay_share agree to the last digit.
###
### NEARLY SELF-CONTAINED: on a test folder it sources nothing and runs before
### the pipeline exists. On the real spillover/data/kernels it sources
### 00_settings.R for the name crosswalk, so 02_species_names.R must have run.
### `stay_km` lives HERE and nowhere else - see the block below; it is NOT in
### 00_settings.R, so there is nothing to keep it equal to.
###
### Input : spillover/data/kernels/Studies/{Genus_species}/7_migration/
###           3_active_moves_cleaned.csv                   (the delivered steps)
###         spillover/results/species_names/species_names.csv  (02, on the real
###           kernel folder only: the crosswalk, through 00_settings.R)
### Output: spillover/results/kernels/{folder}_ranges.csv, one row per species.
###
###   Options:
###     --kernels=PATH    summarise any folder with the delivered shape, so the
###                       synthetic set is measured by the same code and the
###                       same conventions
###     --out=PATH        write the table somewhere else
###
###     Rscript spillover/scripts/04_kernel_steps.R
###     Rscript spillover/scripts/04_kernel_steps.R --kernels=spillover/local/kernels_synthetic
###
### HPC: No, but it reads ~1.1 GB and takes a couple of minutes.
###
### Run from the project folder (E4W/):
###   Rscript spillover/scripts/04_kernel_steps.R

suppressPackageStartupMessages({
  library(data.table)
  library(terra)
})

args    <- commandArgs(trailingOnly = TRUE)
arg_val <- function(flag, default) {
  a <- grep(sprintf("^--%s=", flag), args, value = TRUE)
  if (length(a)) sub(sprintf("^--%s=", flag), "", a[1]) else default
}

# The roost-fidelity threshold. It is NOT in 00_settings.R - that file holds
# only what more than one script needs, and the kernel constants were
# deliberately left out of it when it was stripped on 2026-12-25. This is the
# only place it is set, and 06 inherits the value through the `stay_share`
# column of the table written here. Changing it here changes the chain.
stay_km  <- 0.5
# --kernels= points it at any folder with the delivered shape, so the synthetic
# set is summarised by the same code and with the same conventions as the real
# one. --out= names the table; the default follows the folder.
kernel_dir <- arg_val("kernels", file.path("spillover", "data", "kernels"))
kdir       <- file.path(kernel_dir, "Studies")
out_file   <- arg_val("out", file.path("spillover", "results", "kernels",
                                       sprintf("%s_ranges.csv", basename(kernel_dir))))
if (!dir.exists(kdir)) stop("no Studies/ folder in ", kernel_dir)
cat("kernels:", kernel_dir, "\n")

tags <- list.dirs(kdir, full.names = FALSE, recursive = FALSE)
tags <- tags[file.exists(file.path(kdir, tags, "7_migration",
                                   "3_active_moves_cleaned.csv"))]
cat(length(tags), "species with a step table\n")

keep <- c("file", "day_cycle_1", "individual_local_identifier",
          "x_1", "y_1", "sl_max", "sl_median", "migration_nsd")

out <- rbindlist(lapply(seq_along(tags), function(i) {
  tg <- tags[i]
  if (i %% 25 == 0) cat("  ", i, "/", length(tags), "\n")
  d <- tryCatch(fread(file.path(kdir, tg, "7_migration", "3_active_moves_cleaned.csv"),
                      select = keep, showProgress = FALSE),
                error = function(e) NULL)
  if (is.null(d) || !nrow(d)) return(NULL)
  d <- d[migration_nsd %in% FALSE]              # non-migratory only
  d <- d[is.finite(sl_max) & sl_max > 0]
  if (!nrow(d)) return(NULL)
  ind_by <- intersect(c("file", "individual_local_identifier"), names(d))
  setorderv(d, c(ind_by, "day_cycle_1"))
  # roost displacement at lag 1: same deployment, day cycles exactly 1 day apart
  e <- copy(d)[, `:=`(x2 = shift(x_1, -1L), y2 = shift(y_1, -1L),
                      dc2 = shift(day_cycle_1, -1L)), by = ind_by]
  e <- e[is.finite(x2) & is.finite(y2) &
           as.integer(as.IDate(dc2) - as.IDate(day_cycle_1)) == 1L]
  rq <- if (nrow(e)) {
    dd <- terra::distance(as.matrix(e[, .(x_1, y_1)]), as.matrix(e[, .(x2, y2)]),
                          lonlat = TRUE, pairwise = TRUE) / 1000
    list(n_pairs = length(dd), roost_q50 = quantile(dd, .5), roost_q90 = quantile(dd, .9),
         roost_q99 = quantile(dd, .99), roost_max = max(dd),
         stay_share = mean(dd < stay_km))
  } else list(n_pairs = 0L, roost_q50 = NA_real_, roost_q90 = NA_real_,
              roost_q99 = NA_real_, roost_max = NA_real_, stay_share = NA_real_)
  data.table(species = gsub("_", " ", tg),
             n_steps = nrow(d),
             n_ind = uniqueN(d[[tail(ind_by, 1)]]),
             step_q50 = quantile(d$sl_max, .5), step_q90 = quantile(d$sl_max, .9),
             step_q99 = quantile(d$sl_max, .99), step_q999 = quantile(d$sl_max, .999),
             step_max = max(d$sl_max),
             as.data.table(rq))
}))

# the tail, as a ratio and as the lognormal sdlog that would produce it - this
# is the column side_synthetic_kernels.R takes its sdlog values from
out[, spread_q999_q50 := step_q999 / step_q50]
out[, sdlog_equivalent := log(spread_q999_q50) / qnorm(0.999)]

dir.create(dirname(out_file), recursive = TRUE, showWarnings = FALSE)
# the accepted name beside the folder name, so this table joins to the others
# without anyone matching names by hand (02_species_names.R)
if (file.exists(file.path("spillover", "scripts", "00_settings.R")) &&
    basename(kernel_dir) == "kernels") {
  source(file.path("spillover", "scripts", "00_settings.R"))
  nm_tab <- read_names()
  out[, species_ebird_2024 := unname(nm_tab$species_ebird_2024[
        match(name_key(x = species, names_tab = nm_tab), nm_tab$code)])]
  setcolorder(out, c("species", "species_ebird_2024"))
}

fwrite(out, out_file)
cat("\n", nrow(out), " species -> ", out_file, "\n\n", sep = "")

num <- c("step_q50", "step_q90", "step_q99", "step_q999", "step_max",
         "roost_q50", "roost_q90", "roost_q99", "roost_max", "stay_share",
         "spread_q999_q50")
cat("ACROSS THE", nrow(out), "SPECIES - the spread of each per-species statistic (km, except the last two)\n\n")
print(rbindlist(lapply(num, function(v) {
  x <- out[[v]]; x <- x[is.finite(x)]
  data.table(statistic = v, n_species = length(x), min = min(x),
             q25 = quantile(x, .25), median = median(x), q75 = quantile(x, .75),
             max = max(x))
})), digits = 4)

cat("\nEXTREMES - the values the synthetic set is built to bracket\n")
for (v in c("step_q50", "step_q999", "spread_q999_q50", "stay_share")) {
  o <- out[is.finite(get(v))][order(get(v))]
  cat(sprintf("  %-16s min %10.3f  %-24s   max %10.3f  %s\n",
              v, o[[v]][1], o$species[1], o[[v]][nrow(o)], o$species[nrow(o)]))
}
