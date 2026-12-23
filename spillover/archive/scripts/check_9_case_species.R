### E4Warning
### Spillover
### CHECK 9 - The four case species, chosen once and written down
### Authors: Anne K Scharf
###
### NOT A PIPELINE STEP. Nothing in the pipeline reads what it writes; check_10
### does, and check_5 can be pointed at it with --species=. The pipeline is
### 01, 02 -> 03 -> 04 -> 05, 06 -> 07 -> 08 -> 09 -> 10 -> 11 -> 12 -> 13.
###
### Summary:
###   Several exercises want to be run on the SAME four contrasting species - one
###   per corner of the two numbers that drive the spread:
###
###     1. short max step   - the smallest kernel window (how far it can go at all)
###     2. long max step    - the largest kernel window
###     3. high roost fidelity - the largest stay_share (rarely changes roost)
###     4. low roost fidelity  - the smallest stay_share (often changes roost)
###
###   check_5 picked these on the fly, inside itself, so a second script asking the
###   same question could silently get a different four (a rerun of 04, a changed
###   tail_rule or a changed species list moves the choice). This script makes the
###   choice ONCE and writes it to a CSV that every later script reads, so the
###   exercises are about the species and not about the selection.
###
###   WHAT "SHORT" AND "LONG" MEAN HERE: the kernel WINDOW radius under the current
###   `tail_rule` - what the chain actually uses as the farthest a bird can get in a
###   day - not the raw largest observed step. Under tail_rule = "quantile_obs" the
###   two differ: the window is a high quantile of the observed steps and is robust
###   to a single GPS outlier, which `max_step_km` is not. Both are written out.
###
###   ELIGIBILITY. A species may only illustrate a case if
###     - 04 wrote step statistics for it, and it has a kernel fit (read_fits);
###     - it rests on at least `min_steps` used steps and `min_inds` individuals,
###       so a corner case is never a single bird with a handful of days;
###     - `--hsm` (default on): it has a habitat suitability map for hsm_month, so
###       that check_10 can actually disperse it from a real coordinate;
###     - `--start=lon,lat` (optional): that map is DEFINED at the coordinate the
###       later exercises start from. Having the file is not enough - the HSM range
###       mask excludes 25 of the 99 Donana species from SW Spain, and 07 drops
###       them. Pass the start point here and a case can never be illustrated with
###       a species that cannot fly from it.
###   The four are taken GREEDILY in the order above, and a species already taken
###   cannot take a second case: the first case that claims it keeps it and the next
###   case takes its runner-up. Four distinct species, always.
###
###   WHAT IT IS NOT: not a sample of the community, and not the four species that
###   matter most for WNV. They are the corners of the kernel machinery, chosen to
###   make its behaviour visible. Abundance, prevalence and competence play no part.
###
###   Input : spillover/results/kernels/step_stats/{step_hash}/
###             kernel_step_stats_{fit_id}.csv                    (04)
###           spillover/data/kernels/Studies/{Genus_species}/9_distance_fits/*.csv
###           spillover/data/hsm_maps/{hsm_set}/{Genus_species}_{MM}.tif  (--hsm)
###   Output: spillover/results/kernels/step_stats/{step_hash}/
###             case_species_{fit_id}.csv   one row per case: case, species, kernel,
###                                         window radius, stay_share, sample sizes,
###                                         the settings it was chosen under and the
###                                         date it was chosen
###
### HPC: No. Seconds.
###
### Run from the project folder (e4w), after 04:
###   Rscript spillover/scripts/check_9_case_species.R
###   Rscript spillover/scripts/check_9_case_species.R --minsteps=500 --minind=3
###   Rscript spillover/scripts/check_9_case_species.R --species="Anas platyrhynchos,Ciconia nigra,Corvus corone,Turdus merula"
###     (--species= writes those four in the given order instead of choosing; they
###      still have to be in the 04 table and have a fit)
###   Rscript spillover/scripts/check_9_case_species.R --start=-6.3375,37.0292
###     (only species whose suitability map is defined at that coordinate - the
###      point check_10 will start from - may illustrate a case)
###   Rscript spillover/scripts/check_9_case_species.R --hsm=FALSE
###     (drop the "must have a suitability map" condition - then check_10 may not
###      be able to run every case)
###
### The file it writes is the shared record of the choice: check_10 stops if it is
### missing rather than choosing for itself.

### used: Rscript spillover/scripts/check_9_case_species.R --start=-6.3033,36.9445
suppressPackageStartupMessages({
  library(data.table)
  library(terra)
})

# check_9 writes an INPUT, not a report: the case list is a deterministic
# function of the kernel set, every script that needs it looks for it at one
# place, and rewriting it with the same step_hash changes nothing. It is
# therefore the one check that still writes into step_dir (2026-12-23).
run_role <- "check"
source(file.path("spillover", "scripts", "00_settings.R"))
source(file.path("spillover", "scripts", "00_kernel_functions.R"))

arg_val <- function(name, default) {
  a <- grep(sprintf("^--%s=", name), commandArgs(trailingOnly = TRUE), value = TRUE)
  if (!length(a)) return(default)
  sub(sprintf("^--%s=", name), "", a[1])
}
min_steps <- as.integer(arg_val("minsteps", 500L))
min_inds  <- as.integer(arg_val("minind", 3L))
need_hsm  <- as.logical(arg_val("hsm", TRUE))
sp_arg    <- arg_val("species", NA_character_)
# optional: the coordinate the later exercises start from. A species whose HSM
# range mask does not cover that point cannot be dispersed from it at all (07
# drops 25 of the 99 Donana species for exactly this), so a case illustrated with
# one would be a case nobody can run. Given here, it is a condition on eligibility.
start_arg <- arg_val("start", NA_character_)
start_xy  <- if (is.na(start_arg)) NULL else {
  v <- as.numeric(trimws(strsplit(start_arg, ",")[[1]]))
  if (length(v) != 2 || anyNA(v)) stop("--start= must be lon,lat in degrees (EPSG:4326)")
  v
}

# the four cases, in the order they are taken. `by` is the column they are the
# extreme of, `dec` whether the extreme is the largest value.
cases_def <- list(
  list(case = "1. short max step",      by = "radius_km",  dec = FALSE,
       what = "smallest kernel window: the shortest a day can carry it"),
  list(case = "2. long max step",       by = "radius_km",  dec = TRUE,
       what = "largest kernel window: the farthest a day can carry it"),
  list(case = "3. high roost fidelity", by = "stay_share", dec = TRUE,
       what = "largest measured chance of keeping the roost"),
  list(case = "4. low roost fidelity",  by = "stay_share", dec = FALSE,
       what = "smallest measured chance of keeping the roost"))

st <- step_stats(fit_id = fit_id)
cat(sprintf("04 table: %d species (%s)\n", nrow(st), step_dir))

hsm_map_file <- function(sp)
  file.path(hsm_dir, hsm_set, sprintf("%s_%02d.tif", gsub(" ", "_", sp), hsm_month))
has_hsm_map <- function(sp) file.exists(hsm_map_file(sp))
# suitability defined at the start coordinate: the test 07 does on the start
# cells before it builds a kernel for a species
suit_at_start <- function(sp) {
  f <- hsm_map_file(sp)
  if (!file.exists(f)) return(FALSE)
  v <- terra::extract(x = rast(f),
                      y = vect(matrix(start_xy, ncol = 2), crs = "EPSG:4326"))[, 2]
  any(is.finite(v))
}

if (!is.na(sp_arg)) {
  chosen <- trimws(strsplit(sp_arg, ",")[[1]])
  if (length(chosen) != length(cases_def))
    stop("--species= needs exactly ", length(cases_def), " species, in the order ",
         paste(vapply(cases_def, `[[`, character(1), "case"), collapse = ", "))
  miss <- setdiff(chosen, st$species)
  if (length(miss))
    stop("not in the 04 table: ", paste(miss, collapse = ", "),
         "\n  (04 only writes the species of `species` in 00_settings.R)")
  fits <- read_fits(sp_list = chosen)
  gone <- setdiff(chosen, fits$species)
  if (length(gone)) stop("no usable kernel fit for: ", paste(gone, collapse = ", "))
  picked <- data.table(case = vapply(cases_def, `[[`, character(1), "case"),
                       species = chosen, chosen_by = "named with --species=")
  cat("--species= : the four cases are taken as given, not chosen\n")
} else {
  elig <- st[n_steps_used >= min_steps & n_individuals >= min_inds]
  cat(sprintf("sample-size filter (>= %d steps, >= %d individuals): %d of %d species\n",
              min_steps, min_inds, nrow(elig), nrow(st)))
  if (need_hsm) {
    keep <- vapply(elig$species, has_hsm_map, logical(1))
    cat(sprintf("habitat suitability map for month %02d: %d of %d remain\n",
                hsm_month, sum(keep), nrow(elig)))
    elig <- elig[keep]
  }
  if (!is.null(start_xy)) {
    keep <- vapply(elig$species, suit_at_start, logical(1))
    cat(sprintf("suitability defined at the start point (%.4f, %.4f): %d of %d remain\n",
                start_xy[1], start_xy[2], sum(keep), nrow(elig)))
    if (!any(keep))
      stop("no eligible species has a defined suitability at that point - is it on land ",
           "and inside the HSM domain?")
    elig <- elig[keep]
  }
  fits <- suppressWarnings(read_fits(sp_list = elig$species))
  elig <- elig[species %in% fits$species]
  if (nrow(elig) < length(cases_def))
    stop("only ", nrow(elig), " eligible species - lower --minsteps / --minind, ",
         "run 04 for the full species set, or name four with --species=")
  # the window radius is what the chain uses, not max_step_km itself: it is
  # `tail_rule` applied to the observed steps (00_settings.R)
  elig[, radius_km := vapply(seq_len(.N), function(i) {
    k <- fits[species == elig$species[i]]
    kernel_radius(sp = elig$species[i], kernel = k$kernel, p = parse_pars(k$parameters),
                  L = L_km, dx_km = 1, st = st)
  }, numeric(1))]
  taken <- character(0)
  picked <- rbindlist(lapply(cases_def, function(w) {
    pool <- elig[!species %in% taken][order(get(w$by), decreasing = w$dec)]
    taken <<- c(taken, pool$species[1])
    data.table(case = w$case, species = pool$species[1],
               chosen_by = sprintf("%s %s", if (w$dec) "largest" else "smallest", w$by))
  }))
}

out <- merge(picked, fits[, .(species, kernel, parameters, second_kernel,
                              delta_looic_second)], by = "species", sort = FALSE)
out <- merge(out, st[, .(species, max_step_km, q999_step_km = get(
  sprintf("q%s_step_km", sub("^0\\.", "", format(tail_quant)))),
  stay_share, n_steps_used, n_individuals)], by = "species", sort = FALSE)
# recomputed here rather than carried over from the selection, so the column is
# the same whether the four were chosen or named with --species=
out[, radius_km := vapply(seq_len(.N), function(i)
  kernel_radius(sp = out$species[i], kernel = out$kernel[i],
                p = parse_pars(out$parameters[i]), L = L_km, dx_km = 1, st = st),
  numeric(1))]
out[, what := vapply(cases_def, `[[`, character(1), "what")[match(case,
      vapply(cases_def, `[[`, character(1), "case"))]]
setorder(out, case)
# the settings the choice was made under travel with it, so that a CSV found on
# disk in three months can be told from one made under a different tail_rule
out[, `:=`(fit_id = fit_id, step_hash = step_hash, tail_rule = tail_rule,
           start_lon = if (is.null(start_xy)) NA_real_ else start_xy[1],
           start_lat = if (is.null(start_xy)) NA_real_ else start_xy[2],
           tail_quant = tail_quant, hsm_set = hsm_set, hsm_month = hsm_month,
           min_steps = min_steps, min_individuals = min_inds,
           required_hsm_map = need_hsm, chosen_on = format(Sys.Date()))]
setcolorder(out, c("case", "species", "what", "chosen_by", "kernel", "radius_km",
                   "stay_share", "max_step_km", "q999_step_km",
                   "n_steps_used", "n_individuals"))

dir.create(step_dir, recursive = TRUE, showWarnings = FALSE)
case_file <- file.path(step_dir, sprintf("case_species_%s.csv", fit_id))
if (file.exists(case_file)) {
  old <- fread(case_file)
  if (!identical(sort(old$species), sort(out$species)))
    message("NOTE: this replaces an earlier choice (", format(Sys.Date()),
            ").\n  was: ", paste(old$species, collapse = ", "),
            "\n  now: ", paste(out$species, collapse = ", "),
            "\n  Anything already computed for the old four is now about other species.")
}
fwrite(out, case_file)
cat("\nwritten: ", case_file, "\n", sep = "")
print(out[, .(case, species, kernel, window_km = round(radius_km, 1),
              stay = round(stay_share, 3), max_step_km = round(max_step_km, 1),
              steps = n_steps_used, inds = n_individuals)], row.names = FALSE)
cat("\nRead it in another script with:\n",
    "  cases <- fread(file.path(step_dir, sprintf(\"case_species_%s.csv\", fit_id)))\n",
    sep = "")

################################################################################
