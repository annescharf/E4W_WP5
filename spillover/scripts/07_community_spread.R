###############################################################################
### 07 - THE WHOLE COMMUNITY of the start pixel, not one species at a time
###
### Anne K Scharf
###
###   06 disperses a few named species from the start pixel. This does the same
###   chain for EVERY species 05 found at that pixel - 38 to 42 of them - and
###   adds them into one surface per day, so the question stops being "how far
###   could a starling carry it" and becomes "where is the virus, given the
###   birds that are actually there".
###
###   It is the rebuild of the archived 09_community_surface.R, whose decisions
###   are carried over rather than re-made: one species at a time (the whole
###   cells x species matrix cost about 6 GB at the full species count); the
###   absolute surface AND the normalised one (answered question 4.10, decided
###   2026-12-21); a day on which every weight is 0 is a surface of ZEROS, which
###   is the right answer and not a division by zero; a species missing a weight
###   is an ERROR, never a silent zero; and the envelope - the highest single-
###   species value per cell - beside the sum.
###
###   FIVE VARIANTS, one more than 06 has. Each adds one data set to the one
###   before it, and each is a weighted sum over the species of that pixel:
###
###     C_d(cell) = sum_s  weight(s,d) * surface_s,d(cell)
###
###     | # | variant                  | surface  | weight(s,d)     | unit |
###     | 1 | kernel                   | kernel   | 1               | birds-equivalent |
###     | 2 | kernel_hsm               | habitat  | 1               | birds-equivalent |
###     | 3 | kernel_viremia           | kernel   | W(s,d)          | infectious bird-days |
###     | 4 | kernel_hsm_viremia       | habitat  | W(s,d)          | infectious bird-days |
###     | 5 | kernel_hsm_viremia_abund | habitat  | A(s) * W(s,d)   | infectious birds |
###
###   AND, SINCE 2026-12-28, a probability beside each of those sums:
###
###     Prob_d(cell) = 1 - prod_s (1 - q_s)   q_s as in the _prob_ files above
###
###   The sum answers "how many infectious birds are here"; the product answers
###   "is at least one here". Only the second is what the figures claim to show,
###   and only the second can be read against 06's one-species maps. Both are
###   written; neither replaces the other.
###
###   W(s,d) = P(s) I(s) f(s,d) is the daily epidemiological weight (03), A(s)
###   the species' weekly eBird abundance index AT THE START PIXEL in the chosen
###   week (05). Variants 1 and 2 weight every species the same, so they say
###   where ANY bird of that community could be; 3 and 4 add how infectious each
###   species is; 5 adds how many of them there are, and is the only one whose
###   species mixture reflects the real community.
###
###   WHAT VARIANT 5 IS NOT. The abundance index is an eBird relative index read
###   from a 3 km cell, not a count of birds in a 1 km pixel, and it is open
###   question 4.2 whether it is comparable BETWEEN species at all - the whole
###   weighting rests on that. Prevalence (the share of birds of that species
###   carrying WNV) is NOT in the weight: question 4.3, which is now void
###   (nothing reads a prevalence value), and the
###   delivered values are global ratios. So variant 5 is "weighted by how many
###   birds of each kind are there", not "the expected number of infected
###   birds". At Donana in the first build three species held 58 % of the weight.
###
###   THE WINDOW IS THE COMMUNITY'S, NOT THE SPECIES'. Every species is flown for
###   as many days as the longest-infectious species of that pixel - the viraemic
###   period of the species that are actually IN the run, under the provider's
###   cap n_days_max, which warns if it ever binds (2026-12-27). Rows 1 and 2
###   weight every species alike, so they keep all of them on every day - birds
###   go on flying after they stop being infectious. Rows 3-5 carry W(s,d), which
###   is 0 outside a species' own infectious days, so there a species drops out
###   exactly when it stops being infectious.
###
###   THE SPECIES ARE NOT A SETTING HERE. 06 takes a list; this takes everyone
###   05 found at the pixel. Two things can still remove a species, and both are
###   written down rather than done quietly:
###     - no fitted kernel, or no entry in 04's step table: it cannot be flown.
###     - a tail wider than --max-tail-km (default 500). This is a MACHINE limit:
###       the kernel matrix and its FFT grow with the square of the tail, and the
###       widest-ranging species of these pixels reach 700-900 km. Every species
###       dropped this way is written to community_species_dropped.csv with its
###       tail, so the community is never quietly smaller than it looks.
###
###   MEMORY. One species at a time: its chain is run, its day surfaces are added
###   into the running sums, and it is freed. The sums live on a grid that grows
###   as species are added (terra extends; the days share an origin and a
###   resolution, so extending is exact and not a resample). The per-species
###   surfaces are NOT written unless --keep-species is given: at 40 species x 5
###   days x 2 chains that is several gigabytes of rasters nobody reads twice.
###
###   Input : spillover/results/start_pixels/start_pixel_species.csv        (05)
###           spillover/results/start_pixels/start_pixels_chosen.csv        (05)
###           spillover/results/epidemiology/wnv_epi_parameters_kernel_species.csv (03)
###           spillover/results/kernels/kernels_ranges.csv                  (04)
###           spillover/data/kernels/Studies/{Genus_species}/9_distance_fits/
###           spillover/data/hsm_maps/{hsm_set}/{Genus_species}_{MM}.tif
###           (variant 5's abundance comes from 05's table, not from the
###            abundance delivery: this script opens no abundance raster)
###           spillover/data/europe/Europe.gpkg                   (the land mask)
###   Output: spillover/results/community/{site}__{start tag}/
###             {variant}_day{d}.tif         the normalised surface C_d / sum C_d
###             {variant}_abs_day{d}.tif     C_d itself, in the units above
###             {variant}_prob_day{d}.tif    1 - prod_s (1 - q_s): the chance at
###               least one infectious bird of the community is in that cell on
###               that day. THIS is what the figure colours (2026-12-28), and
###               it is a probability where the two files above are a share and
###               an expected count. q_s = p_{s,d} * P(s) * f(s,d), and for
###               variant 5 each of the A(s) birds contributes independently,
###               (1 - q_s)^A(s).
###             envelope_{variant}_day{d}.tif  the highest single-species value
###             community_species.csv        who is in, with their weights
###             community_species_dropped.csv who is out, and why
###             run_settings.csv
###           spillover/results/community/community_stats.csv
###           spillover/results/community/community_contribution.csv
###           spillover/results/community/community_species_urban.csv
###             one row per site, species and day: how much of THAT species'
###             own day surface sits in urban, suburban and rural cells, with
###             its abundance and both epidemiological weights beside it. 09
###             draws the per-species curves from this (2026-12-28) - the
###             measurement has to happen here, because the per-species
###             surfaces are freed as soon as they are summed
###           spillover/results/community/{site}_community.png
###             six rows: the five variants, plus variant 5 again zoomed to the
###             box holding 99 % of it, drawn from the _prob_ surfaces. One
###             colour bar for all of them - every row is an arrival
###             probability, so they share a unit - and it is the FIXED bar
###             (prob_lims_community), the same in every site's figure, so any
###             two community panels can be compared. Since 2026-12-28 a
###             community panel and one of 06's are the same kind of number too,
###             but the two scripts keep DIFFERENT RANGES (prob_lims_species is
###             10^-8..1, this one 10^-6..1): a community of 27 species reaches
###             much higher than one bird, and a range wide enough for both
###             leaves each of them flat.
###
###   Options:
###     --sites=Donana          only these sites (comma separated)
###     --max-tail-km=500       the machine limit above; raise it and more of the
###                             community comes in, more slowly
###     --max-species=10        only the first n species (by abundance), to try
###                             the script out without running the whole pixel
###     --variants=kernel_hsm_viremia_abund
###                             only these of the five variants (comma
###                             separated). Default: all five. This is not only
###                             a filter on the output - the variants decide
###                             which CHAINS are convolved, and the fullest one
###                             alone needs the habitat chain only. Measured
###                             2026-12-29 on a 3-species test site, one
###                             variant against five: 24 s against 39 s,
###                             0.50 GB against 0.76 GB peak, 24 rasters
###                             against 107
###     --skip-done             pass over a site that is already computed (its
###                             rows in community_stats.csv and its day rasters
###                             on disk). Give the SAME command again after a
###                             crash and it carries on where it stopped
###     --par-species=N         compute N species at a time (forked workers,
###                             unix only). Default 1, the serial loop. The
###                             result does not depend on it: the fold is
###                             serial and a sum, a product and a maximum are
###                             associative. For the HPC run, see
###                             scripts/raven/
###     --keep-species          also write every per-species day surface
###     --out-dir=spillover/results/community_test
###                             write everything there instead of into
###                             results/community (2026-12-29). EVERY TABLE
###                             HERE IS KEYED BY SITE and replaces that site's
###                             rows, so a trial run with --max-species= aimed
###                             at the default folder destroys the real result
###                             for that site. Trial runs go to their own
###                             folder; 09 and plot_07 read the default one
###     --date=, --hsm-set=, --hsm-month=   as in 06
###
###   THERE IS NO FIGURE SWITCH. This script computes and writes; the figure is
###   `plot_07_community.R` (split out 2026-12-29). `redraw` and `--no-figure`
###   are refused with a message rather than ignored.
###
###   HPC: PROBABLY, for the full community - ASK FIRST (E4W/CLAUDE.md). With the
###   default 500 km cap one site is roughly 25-30 species and runs in about an
###   hour on this machine.
###
###   WITHOUT THE CAP (--max-tail-km=Inf), measured on the three start pixels
###   2026-12-28: 38, 43 and 42 species have a fit and a step summary, of which
###   15-18 per site are dropped by the 500 km cap, so uncapped is about 40 %
###   more species AND they are the widest ones. The radii reach 1209 km
###   (Numenius phaeopus at Donana), 1104 km (Anser albifrons at Haringvliet)
###   and 951 km (Calidris canutus at Valle Averto), so every surface is
###   clipped by the suitability maps' own extent and the accumulators sit near
###   the full European grid (4980 x 4320 = 21.5 M cells, 172 MB each as
###   double). With all five variants this script holds 17 accumulator rasters
###   PER DAY (5 x acc, 5 x pac, 5 x env_q, 2 x env), which at a 5-day window is
###   85 of them: about 15 GB if terra keeps them in memory, against 31 GB on
###   this machine. With --variants=kernel_hsm_viremia_abund it is 3 per day.
###   terra spills to disk rather than fail, so the run is bounded by TIME and
###   TEMP DISK, not by RAM. RUN ONE SITE FIRST, with --skip-done so the next
###   two can be added without redoing it, and watch the per-species seconds
###   the loop prints.
###
### Run from the project folder (E4W/), after 02, 03, 04 and 05:
###   Rscript spillover/scripts/07_community_spread.R --sites=Donana --max-tail-km=500
###
###   THE OVERNIGHT / NEXT-MORNING SPLIT (2026-12-28, sharpened 2026-12-29 when
###   the figure moved out). Compute once; then draw as often as you like, in
###   scripts that compute nothing:
###     Rscript spillover/scripts/07_community_spread.R --max-tail-km=Inf \
###             --variants=kernel_hsm_viremia_abund --skip-done   # the night
###     Rscript spillover/scripts/plot_07_community.R                # 07's figure
###     Rscript spillover/scripts/09_urban_arrival_community.R redraw   # 09's
###   `spillover/scripts/run_community_overnight.sh` is that night run with
###   logging, one site at a time, and 09 measured once at the end so that its
###   own redraw has tables and cached town outlines to read.
###############################################################################

suppressPackageStartupMessages({
  library(data.table)
  library(terra)
})
# THE PLOTTING PACKAGES ARE OPTIONAL HERE (2026-12-29, for the Raven run).
# This script has drawn nothing since the figure moved to plot_07_community.R;
# it needs ggplot2, patchwork and tidyterra only because it sources
# 00_urban_functions.R, whose FUNCTIONS use them - and none of those functions
# is called on this path. A container that has terra but not tidyterra can
# therefore still run the computation, instead of failing at line 1.
for (pk in c("ggplot2", "patchwork", "tidyterra"))
  if (requireNamespace(pk, quietly = TRUE))
    suppressPackageStartupMessages(library(pk, character.only = TRUE)) else
      message("note: ", pk, " is not installed - fine here, ",
              "but plot_07_community.R and 09 need it")

source(file.path("spillover", "scripts", "00_settings.R"))
source(file.path("spillover", "scripts", "00_kernel_functions.R"))
# WHY 07 SOURCES THE URBAN HELPERS (Anne Scharf, 2026-12-28). Measuring
# settlement zones is 08's and 09's job, and the logic stays there. But the
# PER-SPECIES day surfaces exist only inside this script's loop - they are
# freed as soon as they are added into the sums, and writing them all out is
# the several gigabytes --keep-species warns about. So the measurement is taken
# here, where the surface is in memory, with the same helpers 09 uses, and only
# the resulting table leaves: community_species_urban.csv.
source(file.path("spillover", "scripts", "00_urban_functions.R"))

#-------------------------------------------------------------------------------
# Settings

# the same fit as 06, or the two are not comparable
sl_var      <- "sl_max"
nsd_filter  <- TRUE
# the SAME template as 06 (fixed 2026-12-28). Both yield
# ..._filter_nsd_sl_max today, but 07's old template dropped the "filter_none"
# half, so with nsd_filter = FALSE it asked for a fit id the delivery does not
# have - the delivered ids are ..._filter_none_* and ..._filter_nsd_*.
fit_key     <- sprintf("3_active_moves_cleaned_filter_%s_%s",
                       if (nsd_filter) "nsd" else "none", sl_var)
kernel_pick <- "best"
L_km        <- 50 / 1000
tail_rule   <- "quantile_obs"
stat_qs     <- c(.5, .9, .95, .99)
stat_names  <- stat_names_for(qs = stat_qs)
min_p       <- 1e-12
dist_breaks <- c(0, 1, 10, 50, 100, 500, Inf)      # km, for the contribution table
band_lab    <- c("0-1 km", "1-10 km", "10-50 km", "50-100 km", "100-500 km", "> 500 km")

# surface and weight of each variant: this table IS the definition above
variants <- data.table(
  variant = c("kernel", "kernel_hsm", "kernel_viremia", "kernel_hsm_viremia",
              "kernel_hsm_viremia_abund"),
  chain   = c("kernel", "hsm",        "kernel",         "hsm",
              "hsm"),
  use_epi = c(FALSE,    FALSE,        TRUE,             TRUE,  TRUE),
  use_ab  = c(FALSE,    FALSE,        FALSE,            FALSE, TRUE))

# WHERE IT WRITES. `--out-dir=` moves the whole output - the site folders, the
# three shared tables, everything - somewhere else (2026-12-29). Every table
# here is keyed by SITE and replaces that site's rows, so a cut-down run
# (`--max-species=5`) aimed at the default folder silently destroys the real
# result for that site: its rasters, its row in community_stats.csv, its
# per-species table. That is what this exists to prevent. A trial run goes to
# its own folder and nothing of the real run is touched.
# out_dir is set from --out-dir= below, once .arg() exists
pix_dir <- file.path("spillover", "results", "start_pixels")
ranges_file <- file.path("spillover", "results", "kernels", "kernels_ranges.csv")
eu_file     <- file.path("spillover", "data", "europe", "Europe.gpkg")

.args <- commandArgs(trailingOnly = TRUE)
.arg  <- function(name, default) {
  hit <- grep(sprintf("^--%s=", name), .args, value = TRUE)
  if (length(hit)) sub(sprintf("^--%s=", name), "", hit[length(hit)]) else default
}
# THE ABUNDANCE SENSITIVITY KNOB (2026-12-28, question 7.19, decided by
# Anne Scharf: keep the power form, state the caveat, and add a sensitivity
# run). Variant 5 raises the survival to the power A(s), which is the chance
# that none of A(s) independent birds is infectious and here - so A(s) is being
# read as a HEAD COUNT. It is not: it is eBird Status & Trends relative
# abundance, "the median expected value for a standard 2 km, 1 hour eBird
# Traveling Count by an expert observer" (ebirdst manual, confirmed 2026-12-28,
# question 4.2). The exponent therefore has no units and variant 5's
# ABSOLUTE level is not calibrated; only the ordering of species is.
# --abund-scale= multiplies every A(s) by a constant, so running 0.5, 1 and 2
# shows how far the level moves for a factor of four in the assumed density.
# It is recorded in run_settings.csv and in every row of community_stats.csv.
# Calibrating it properly needs birds per km2, which the delivery does not give.
out_dir <- .arg("out-dir", file.path("spillover", "results", "community"))
abund_scale <- as.numeric(.arg("abund-scale", "1"))
if (!is.finite(abund_scale) || abund_scale <= 0)
  stop("--abund-scale= must be a positive number, e.g. --abund-scale=0.5")
max_tail_km <- as.numeric(.arg("max-tail-km", "500"))
# WHICH VARIANTS TO COMPUTE (2026-12-29, Anne Scharf: "I actually only need to
# run the kernel_hsm_viremia_abund variant. all others are not relevant").
# The default is still all five, because that is what the figure's five rows
# and the variant-to-variant comparisons are; --variants= narrows it.
#
# IT IS NOT ONLY A FILTER ON THE OUTPUT. The variants that remain decide which
# CHAINS chain_one has to convolve: the five sit on two chains, kernel-only and
# habitat-weighted, and asking for kernel_hsm_viremia_abund alone leaves only
# the habitat chain - half the convolutions, and 3 accumulator rasters per day
# in place of 17.
want_var <- .arg("variants", NA_character_)
if (!is.na(want_var)) {
  want <- trimws(strsplit(want_var, ",")[[1]])
  bad  <- setdiff(want, variants$variant)
  if (length(bad))
    stop("--variants=: no such variant: ", paste(bad, collapse = ", "),
         "\n  the five are: ", paste(variants$variant, collapse = ", "))
  variants <- variants[variant %in% want]
}
chains_needed <- unique(variants$chain)
max_species <- suppressWarnings(as.integer(.arg("max-species", NA)))
only_sites  <- .arg("sites", NA_character_)
hsm_set     <- .arg("hsm-set", hsm_set)
date_arg    <- .arg("date", NA_character_)
month_arg   <- suppressWarnings(as.integer(.arg("hsm-month", NA)))
keep_sp     <- "--keep-species" %in% .args
# HOW MANY SPECIES AT A TIME (2026-12-29, for the Raven run). 1 is the serial
# loop this script has always had, and the default everywhere: forking costs
# memory, and a laptop has none to spare. On a whole node it is the whole point
# - the species work is 137 minutes at Valle Averto and the longest single
# species 564 s, so the loop is bounded by its slowest member once the rest run
# beside it. Each worker holds one species' day surfaces, so peak memory is
# roughly --par-species x the largest species, not the sum of all of them.
par_species <- as.integer(.arg("par-species", "1"))
if (is.na(par_species) || par_species < 1L) par_species <- 1L
if (par_species > 1L) {
  if (!requireNamespace("parallel", quietly = TRUE))
    stop("--par-species= needs the parallel package")
  if (.Platform$OS.type != "unix")
    stop("--par-species= uses mclapply, which forks: unix only")
}
# REDRAW: the figures again from the rasters and tables on disk, computing
# NOTHING (Anne Scharf, 2026-12-28; 06, 08 and 09 have the same switch). This
# is the one that matters - a full three-site run is hours of convolution and
# seconds of drawing, so a change to a title or a colour must not pay for the
# chain again. Nothing is written but the .png files.
# `redraw` AND `--no-figure` ARE GONE (2026-12-29), with the figure itself.
# They are refused rather than ignored: `redraw` used to mean "draw, compute
# nothing", so silently accepting it here would start HOURS of convolution for
# someone who wanted a picture, and `--no-figure` would promise a saving this
# script no longer has to make.
if ("redraw" %in% .args)
  stop("`redraw` is no longer a switch of this script (2026-12-29).\n",
       "  07 computes; the figure is drawn by:\n",
       "    Rscript spillover/scripts/plot_07_community.R")
if ("--no-figure" %in% .args)
  stop("--no-figure is no longer a switch of this script (2026-12-29): it ",
       "never draws one.\n  The figure is drawn by plot_07_community.R")
# RESUME (2026-12-28): pass over a site that is already computed, so the same
# command can be given again after a crash or a stop. See checkpoint_site().
skip_done   <- "--skip-done" %in% .args
if (!is.na(only_sites)) only_sites <- trimws(strsplit(only_sites, ",")[[1]])
if (!is.na(date_arg)) date_arg <- as.Date(date_arg)

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

#-------------------------------------------------------------------------------
# What 05 decided, and what 03 and 04 know about those species

chosen_file <- file.path(pix_dir, "start_pixels_chosen.csv")
sp_file     <- file.path(pix_dir, "start_pixel_species.csv")
if (!file.exists(chosen_file) || !file.exists(sp_file))
  stop("05_start_pixels.R has not been run: ", chosen_file, " is missing")
chosen  <- fread(chosen_file, colClasses = c(week = "character"))
at_site <- fread(sp_file,     colClasses = c(week = "character"))
if (!is.na(only_sites[1])) {
  bad <- setdiff(only_sites, chosen$site)
  if (length(bad)) stop("--sites= names a site 05 has no pixel for: ",
                        paste(bad, collapse = ", "))
  chosen  <- chosen[site %in% only_sites]
  at_site <- at_site[site %in% only_sites]
}
if (!file.exists(ranges_file))
  stop("kernel step ranges not found: ", ranges_file,
       "\n  run: Rscript spillover/scripts/04_kernel_steps.R")
rng <- fread(ranges_file)
epi <- read_epi()

chosen[, date := if (is.na(date_arg)) as.Date(week) else date_arg]
chosen[, month := if (!is.na(month_arg)) month_arg else as.integer(format(date, "%m"))]
cat(sprintf("date: %s | suitability: set %s, month %02d | abundance epoch of 05: %s\n",
            format(chosen$date[1]), hsm_set, chosen$month[1], abundance_year))

#-------------------------------------------------------------------------------
# One species' chain, exactly as 06 runs it
#
# The two levels of a day (kernel developer, 2026-12-16):
#   roost_d = roost_{d-1} (*) K_roost    where it sleeps - this carries state
#   reach_d = roost_d     (*) K_move     where it could have been that day
# Nothing is ever chained from the reach. Both chains - with and without
# habitat - are run here, because variants 1/3 need one and 2/4/5 the other.

chain_one <- function(sp, cs, nd, hsm_name, chains = chains_needed) {
  ft <- cs$fits[species == sp]
  if (!nrow(ft)) return(NULL)
  pars <- parse_pars(ft$parameters)
  rad  <- kernel_radius(kernel = ft$kernel, p = pars, L = L_km, dx_km = cs$dx,
                        rule = tail_rule,
                        obs_quantile_km = rng[species == sp, step_q999],
                        obs_max_km      = rng[species == sp, step_max])
  K <- kernel_pair(kernel = ft$kernel, p = pars, L = L_km, radius_km = rad,
                   dx_km = cs$dx, dy_km = cs$dy, stay = rng[species == sp, stay_share])
  hsm_f <- file.path(hsm_dir, hsm_set,
                     sprintf("%s_%02d.tif", gsub(" ", "_", hsm_name), cs$month))
  if (!file.exists(hsm_f)) stop("no suitability map: ", hsm_f)
  hsm <- rast(hsm_f)

  W0 <- crop(cs$grid, ext(cs$centre[1] - res(cs$grid)[1] / 2,
                          cs$centre[1] + res(cs$grid)[1] / 2,
                          cs$centre[2] - res(cs$grid)[2] / 2,
                          cs$centre[2] + res(cs$grid)[2] / 2))
  values(W0) <- 1
  R_k <- W0; R_h <- W0
  out <- list(kernel = vector("list", nd), hsm = vector("list", nd))
  # only the chains the wanted variants sit on (2026-12-29): with
  # --variants=kernel_hsm_viremia_abund the kernel-only chain is never
  # convolved at all.
  need_k <- "kernel" %in% chains
  need_h <- "hsm"    %in% chains
  last_w <- NULL
  for (d in seq_len(nd)) {
    if (need_k) {
      ro <- conv_day_kernel(W = R_k, K = K$roost, min_prob = min_p)
      if (is.null(ro)) break
      R_k <- ro$W
      re <- conv_day_kernel(W = R_k, K = K$move, min_prob = min_p)
      if (is.null(re)) break
      out$kernel[[d]] <- re$W
      last_w <- re$W
    }

    if (need_h) {
      oh <- conv_day(W = R_h, K = K$roost, hsm = hsm, min_prob = min_p, weight = TRUE)
      eh <- if (is.null(oh)) NULL else
        conv_day(W = oh$W, K = K$move, hsm = hsm, min_prob = min_p, weight = TRUE)
      if (is.null(oh) || is.null(eh)) {
        # the habitat chain is dropped from here on rather than carried stale: a
        # day that re-uses the previous day's roost would be a quiet lie
        warning("the habitat chain died on day ", d, " for ", sp)
        break
      }
      R_h <- oh$W
      out$hsm[[d]] <- eh$W
      last_w <- eh$W
    }
  }
  if (is.null(last_w)) return(NULL)
  list(days = out, radius_km = rad, kernel = ft$kernel,
       stay = rng[species == sp, stay_share],
       grid = paste(dim(last_w)[1:2], collapse = "x"))
}

# add `v` (a species day surface, times its weight) into the running sum `acc`,
# growing the grid when the species reaches further than everything before it
add_into <- function(acc, v, w) {
  x <- v * w
  if (is.null(acc)) { x[is.na(x)] <- 0; return(x) }
  e <- union(ext(acc), ext(x))
  acc <- extend(acc, e); acc[is.na(acc)] <- 0
  x   <- extend(x, e);   x[is.na(x)]   <- 0
  acc + x
}
# THE PROBABILITY ACCUMULATOR (Anne Scharf, 2026-12-28), beside the sums above.
# A sum over species is an expected number of birds, not a chance; the chance
# that AT LEAST ONE species has an infectious bird in the cell is
#
#   1 - prod_s (1 - q_s),   q_s = p_{s,d}(cell) * P(s) * f(s,d)
#
# and this carries the surviving product prod_s (1 - q_s). It is EXACT given
# that the species are independent of one another - no Poisson step, no
# 1 - exp(-lambda), and nothing that needs the weight to be a count. It is also
# the one place where an absent species must extend the grid with ONES and not
# with zeros: a species that never reaches a cell leaves (1 - 0) = 1 there, and
# padding with 0 would say instead that it is certainly present.
#
# `pow` is for variant 5 only: A(s) birds of that species, each independently,
# give (1 - q_s)^A(s). A(s) is an eBird RELATIVE index and not a head count, so
# variant 5's absolute level is not calibrated - see WHAT VARIANT 5 IS NOT.
mult_into <- function(acc, v, w, pow = 1) {
  q <- v * w
  q[is.na(q)] <- 0
  q <- terra::ifel(q > 1, 1, q)       # a weight can never push a chance over 1
  srv <- (1 - q)^pow
  if (is.null(acc)) { srv[is.na(srv)] <- 1; return(srv) }
  e   <- union(ext(acc), ext(srv))
  acc <- extend(acc, e); acc[is.na(acc)] <- 1
  srv <- extend(srv, e); srv[is.na(srv)] <- 1
  acc * srv
}
# ONE species' own arrival probability on the q scale: 1 - (1 - q_s)^A(s), the
# chance that at least one bird of this species is infectious and in this cell.
# It is the per-species term the envelope takes the maximum of, and the exact
# complement of the factor mult_into() multiplies into the survival product -
# the two must stay in step, so they are written from the same two lines
# (2026-12-28, question 7.18).
one_minus_surv <- function(v, w, pow = 1) {
  q <- v * w
  q[is.na(q)] <- 0
  q <- terra::ifel(q > 1, 1, q)
  1 - (1 - q)^pow
}

# the envelope: the highest single-species value per cell, NOT a sum
max_into <- function(acc, v) {
  if (is.null(acc)) { v[is.na(v)] <- 0; return(v) }
  e <- union(ext(acc), ext(v))
  acc <- extend(acc, e); acc[is.na(acc)] <- 0
  v   <- extend(v, e);   v[is.na(v)]   <- 0
  max(acc, v)
}

#-------------------------------------------------------------------------------
# Run, one site at a time

tag  <- function(x) gsub("[^A-Za-z0-9]+", "_", x)
stag <- function(lon, lat) sprintf("p%+06.0f_%+06.0f", lon * 10000, lat * 10000)

stats_file   <- file.path(out_dir, "community_stats.csv")
contrib_file <- file.path(out_dir, "community_contribution.csv")

stats <- list(); contrib <- list(); sp_urban <- list(); sp_patch_all <- list()

# ONE SITE'S ROWS, ONTO DISK, THE MOMENT THAT SITE IS FINISHED (2026-12-28).
# All three tables are keyed by site, so this replaces the site's own rows and
# leaves every other site's standing - the same rule the post-loop writes used,
# only per site instead of once at the end. An overnight run that dies on
# species 30 of site 3 now keeps sites 1 and 2.
checkpoint_site <- function(site, stats, contrib, sp_urban, sp_patch_all = list()) {
  this <- site                       # not `site`: that is a column name below
  if (length(stats)) {
    st1 <- rbindlist(stats)[site == this]
    if (nrow(st1)) write_keyed(dt = st1, file = stats_file,
                               keys = c("site", "variant"))
  }
  su1 <- sp_urban[[this]]
  if (!is.null(su1) && nrow(su1))
    write_keyed(dt = su1, file = file.path(out_dir, "community_species_urban.csv"),
                keys = c("site", "species"))
  # the per-species x patch sums, question 7.23 (2026-12-29): same key, same
  # rule - this site's rows replace this site's rows
  sp1 <- sp_patch_all[[this]]
  if (!is.null(sp1) && nrow(sp1))
    write_keyed(dt = sp1, file = file.path(out_dir, "community_species_patch.csv"),
                keys = c("site", "species"))
  if (length(contrib)) {
    cb1 <- rbindlist(contrib)[site == this]
    if (nrow(cb1)) {
      cb1 <- cb1[, .(mass = sum(mass)),
                 by = .(site, species, species_ebird_2024, day, band)]
      cb1[, share := mass / sum(mass), by = .(site, day)]
      write_keyed(dt = cb1, file = contrib_file, keys = c("site", "species"))
    }
  }
  invisible(NULL)
}

# WHICH SITES STILL NEED COMPUTING. --skip-done lets a crashed or interrupted
# overnight run be restarted with the same command: a site that already has its
# rows in community_stats.csv and its day rasters on disk is passed over
# (2026-12-28). Without the switch every named site is computed again.
todo_sites <- chosen$site
if (skip_done) {
  have <- if (file.exists(stats_file)) unique(fread(stats_file)$site) else character()
  keep <- vapply(chosen$site, function(s) {
    cs0 <- chosen[site == s]
    sd  <- file.path(out_dir, sprintf("%s__%s", tag(s), stag(cs0$lon, cs0$lat)))
    !(s %in% have && file.exists(file.path(sd, "run_settings.csv")) &&
      length(list.files(sd, pattern = "_prob_day[0-9]+\\.tif$")) > 0)
  }, logical(1))
  if (any(!keep))
    cat("--skip-done: already computed, passing over: ",
        paste(chosen$site[!keep], collapse = ", "), "\n", sep = "")
  todo_sites <- chosen$site[keep]
  if (!length(todo_sites))
    cat("--skip-done: every named site is already on disk - nothing to compute\n")
}

for (s in todo_sites) {
  cs0 <- chosen[site == s]
  here <- at_site[site == s]
  site_dir <- file.path(out_dir, sprintf("%s__%s", tag(s), stag(cs0$lon, cs0$lat)))
  dir.create(site_dir, recursive = TRUE, showWarnings = FALSE)

  # the community: everyone 05 found at the pixel, with a fit and a step summary
  fits <- read_fits(species = here$species, kernel_dir = kernel_dir,
                    fit_key = fit_key, pick = kernel_pick)
  com <- merge(here[, .(species, species_ebird_2024, hsm_name, abundance, suitability)],
               rng[, .(species, step_q999, step_max, stay_share)],
               by = "species", all.x = TRUE)
  com[, has_fit := species %in% fits$species]
  com[, radius_km := NA_real_]
  for (k in which(com$has_fit)) {
    ft <- fits[species == com$species[k]]
    com$radius_km[k] <- kernel_radius(
      kernel = ft$kernel, p = parse_pars(ft$parameters), L = L_km,
      dx_km = cell_km(res(grid_template()), cs0$lat)[["x"]], rule = tail_rule,
      obs_quantile_km = com$step_q999[k], obs_max_km = com$step_max[k])
  }
  com[, reason_out := fifelse(!has_fit, "no fitted kernel",
                      fifelse(is.na(stay_share), "no step summary (04)",
                      fifelse(radius_km > max_tail_km,
                              sprintf("tail %.0f km > --max-tail-km=%.0f",
                                      radius_km, max_tail_km), NA_character_)))]
  dropped <- com[!is.na(reason_out)]
  com     <- com[is.na(reason_out)]
  setorder(com, -abundance)
  if (!is.na(max_species)) com <- head(com, max_species)
  if (!nrow(com)) stop("no species left at ", s, " - raise --max-tail-km")

  # the daily weights, from 03. A species with no parameters is an ERROR here,
  # not weight 0: a silent 0 deletes a bird from the epidemic without a word.
  # EVERY SPECIES IS FLOWN FOR THE WHOLE WINDOW, not for its own infectious days
  # (2026-12-27). The window is as long as the longest-infectious species of the
  # pixel. Flying each species only through its own days made day 5 of rows 1
  # and 2 the surface of the ONE species that is still infectious on day 5,
  # which is nonsense for a row whose weight is 1: those rows ask where any bird
  # of this community could be, and the birds keep flying after they stop being
  # infectious. Asking epi_weights() for the full window gives weight 0 outside
  # a species' own days - f(s,d) = max(0, ...) - so rows 3-5 still drop a
  # species exactly when it stops being infectious, which is what they mean.
  # THE WINDOW IS THE LONGEST VIRAEMIA OF THIS PIXEL, under the provider's cap
  # (Anne Scharf, 2026-12-27, replacing the cap = Inf of earlier the same day).
  # details_table.txt allows "a maximum of 5 or 6 days post-infection", and
  # n_days_max is the upper of the two; the instruction is followed here as it
  # is in 03 and 06, rather than this one script running uncapped. It costs
  # nothing today - the longest window in the delivery is 4.42 days
  # (Sarkidiornis melanotos) - and
  # epi_days() now WARNS if the cap ever binds, which was the reason for
  # cap = Inf in the first place: a truncation that nobody is told about.
  nd_sp <- epi_days(sp = com$species, epi = epi)             # each species' own
  nd    <- max(nd_sp)                                        # the window, for everyone
  wt    <- epi_weights(sp = com$species, epi = epi,
                       days = setNames(rep(nd, nrow(com)), com$species))
  com[, n_infectious_days := nd_sp[species]]
  # how many species still carry a viraemic weight on each day. The viraemic
  # rows shrink from day to day for this reason and no other, and the figure
  # says so on the panel rather than leaving it to be guessed at.
  n_pos <- wt[, .(n_infectious = sum(weight > 0)), by = day]

  cat(sprintf("\n=== %s (%.4f, %.4f): %d species in, %d out, %d days (every species flies all of them)\n",
              s, cs0$lon, cs0$lat, nrow(com), nrow(dropped), nd))
  if (nrow(dropped))
    cat(sprintf("    out: %s\n", paste(sprintf("%s (%s)", dropped$species_ebird_2024,
                                               dropped$reason_out), collapse = "; ")))
  fwrite(com, file.path(site_dir, "community_species.csv"))
  fwrite(dropped, file.path(site_dir, "community_species_dropped.csv"))

  g0  <- grid_template()
  cl  <- cellFromXY(g0, cbind(cs0$lon, cs0$lat))
  ctr <- xyFromCell(g0, cl)[1, ]
  ckm <- cell_km(res(g0), ctr[2])
  cs  <- list(grid = g0, centre = ctr, dx = ckm[["x"]], dy = ckm[["y"]],
              month = cs0$month, fits = fits)

  # ---- the settlement context for the PER-SPECIES measurement ---------------
  # ONE context per site, not one per species: urban_context() crops the GHSL
  # layers and computes a distance-to-built-up surface, which is far too costly
  # to repeat for every species and day. The window is the box every species
  # must fit inside - the start pixel plus the tail cap, which is exactly what
  # the drop rule above enforces - so no species can reach past it, and a
  # species that somehow did would be reported by urban_row()'s
  # mass_outside_window rather than silently mis-measured.
  sp_urb <- list(); sp_patch <- list()   # sp_patch: question 7.23, see below
  ctx_sp <- try({
    # The widest species ACTUALLY IN this community, with a small margin - not
    # the cap (changed 2026-12-28). They were the same thing while the cap was
    # finite and binding, but --max-tail-km=Inf made mkm infinite, which asked
    # urban_context() for the whole of Europe and a distance-to-built-up
    # surface over 21 million cells. The drop rule guarantees no species
    # reaches past max(radius_km), so this window is still the box every
    # species fits inside.
    mkm  <- min(max_tail_km, max(com$radius_km, na.rm = TRUE)) * 1.05 + 5
    dlat <- mkm / 111.32
    dlon <- mkm / (111.32 * max(cos(ctr[2] * pi / 180), 0.2))
    win_sp <- ext(max(cs0$lon - dlon, urban_extent[1]), min(cs0$lon + dlon, urban_extent[2]),
                  max(cs0$lat - dlat, urban_extent[3]), min(cs0$lat + dlat, urban_extent[4]))
    urban_context(win = win_sp, centre = c(cs0$lon, cs0$lat))
  }, silent = TRUE)
  if (inherits(ctx_sp, "try-error")) {
    warning("no settlement context at ", s, " - the per-species urban table is ",
            "skipped (01 writes the GHSL layers): ", conditionMessage(attr(ctx_sp, "condition")))
    ctx_sp <- NULL
  }

  # WHAT EACH PATCH ID IS (2026-12-29, with the per-species patch sums of
  # question 7.23). A `pid` is WINDOW-SPECIFIC - 00_urban_functions.R says so -
  # so a table of pids is unreadable, and unjoinable to 09's, without the key
  # that says which town each one is. This writes that key once per site, from
  # the same ctx_sp the sums are taken on: every built-up patch in the window
  # with its area, its people, its distance from the start pixel, the
  # coordinates of its most populous cell and the name the gazetteer gives it.
  if (!is.null(ctx_sp)) {
    okp0 <- which(!is.na(ctx_sp$patch_id))
    if (length(okp0)) {
      dmap0 <- setNames(ctx_sp$d_built, ctx_sp$idx_built)
      pk <- data.table(pid = ctx_sp$patch_id[okp0], cell = okp0,
                       km2 = ctx_sp$area_km2[okp0],
                       pop = if (is.null(ctx_sp$pop)) NA_real_ else ctx_sp$pop[okp0],
                       d = unname(dmap0[as.character(okp0)]))
      pk <- pk[, .(km2 = sum(km2),
                   people = if (all(is.na(pop))) NA_real_ else sum(pop, na.rm = TRUE),
                   dist_km = min(d, na.rm = TRUE),
                   cell = cell[which.max(ifelse(is.na(pop), 0, pop))]), by = pid]
      xy0 <- terra::xyFromCell(object = ctx_sp$grid, cell = pk$cell)
      pk[, `:=`(lon = xy0[, 1], lat = xy0[, 2], cell = NULL, site = s)]
      pk <- name_patches(pk)
      write_keyed(dt = pk[, .(site, pid, place, dist_km, km2, people, lon, lat)],
                  file = file.path(out_dir, "community_patches.csv"), keys = "site")
    }
  }

  # the accumulators: one per variant per day, plus one envelope per chain
  acc <- setNames(lapply(variants$variant, function(v) vector("list", nd)),
                  variants$variant)
  # the survival products, one per variant per day: prod_s (1 - q_s), turned
  # into the drawn probability 1 - prod below (2026-12-28)
  pac <- setNames(lapply(variants$variant, function(v) vector("list", nd)),
                  variants$variant)
  # the unweighted per-chain envelope, for the chains actually being computed
  # (2026-12-29): with one variant there is one of these, not two.
  env <- setNames(lapply(chains_needed, function(cn) vector("list", nd)),
                  chains_needed)
  # the per-variant envelope on the q scale: the comonotone lower bound that
  # goes with pac's independence estimate (2026-12-28, question 7.18; named
  # correctly 2026-12-28 after a review). The unweighted `env`
  # above stays as it was - it is on the per-species share scale and is NOT
  # comparable with a prob surface, which is how it was being misread.
  env_q <- setNames(lapply(variants$variant, function(v) vector("list", nd)),
                    variants$variant)
  n_in <- 0L
  # ---- ONE SPECIES, AND NOTHING SHARED --------------------------------------
  # Everything that depends on a single species: its chains, the distance-band
  # rows, the per-species urban and patch rows, and (with --keep-species) its
  # own rasters. Nothing here touches an accumulator, which is what lets the
  # species run in parallel (--par-species=, 2026-12-29, for the Raven run).
  # The FOLD below stays serial, because `acc`, `pac`, `env` and `env_q` are
  # shared; folding is cheap beside the convolutions. The arithmetic does not
  # change: a sum, a product and a maximum are associative and the fold keeps
  # the order of `com` whatever --par-species= is, so a parallel run and a
  # serial one give the same surfaces.
  one_species <- function(k, wrap = FALSE) {
    sp <- com$species[k]
    t0 <- Sys.time()
    ch <- try(chain_one(sp = sp, cs = cs, nd = nd,
                        hsm_name = com$hsm_name[k]), silent = TRUE)
    if (inherits(ch, "try-error") || is.null(ch))
      return(list(k = k, ok = FALSE,
                  msg = if (inherits(ch, "try-error"))
                    conditionMessage(attr(ch, "condition")) else "chain returned NULL"))
    a_s  <- com$abundance[k] * abund_scale
    contrib <- list(); sp_urb <- list(); sp_patch <- list()
    for (d in seq_len(nd)) {
      w_epi   <- wt[species == sp & day == d, weight]
      if (!length(w_epi)) stop("no weight for ", sp, " on day ", d)
      w_epi_p <- wt[species == sp & day == d, weight_prob]
      # which species carries how far: the weighted mass per distance band,
      # under the fullest weighting (variant 5)
      vv <- ch$days$hsm[[d]]
      if (!is.null(vv) && w_epi * a_s > 0) {
        p  <- values(vv, mat = FALSE)
        kk <- which(is.finite(p) & p > 0)
        if (length(kk)) {
          dd <- terra::distance(x = xyFromCell(vv, kk), y = matrix(ctr, ncol = 2),
                                lonlat = TRUE, pairwise = FALSE)[, 1] / 1000
          bb <- cut(dd, breaks = dist_breaks, labels = band_lab,
                    right = TRUE, include.lowest = TRUE)
          contrib[[length(contrib) + 1]] <- data.table(
            site = s, species = sp, species_ebird_2024 = com$species_ebird_2024[k],
            day = d, band = bb, p = p[kk] * w_epi * a_s)[
              , .(mass = sum(p)), by = .(site, species, species_ebird_2024, day, band)]
        }
      }
      # WHICH SPECIES PUTS THE VIRUS IN TOWN (Anne Scharf, 2026-12-28, restoring
      # what archive/scripts/10_urban_arrival.R drew). The species' OWN surface
      # is measured - the habitat chain, the one the community's fullest variant
      # is built from - so `share_urban` is "of this bird's probability, how
      # much is over a town", a number that does not depend on how many other
      # species are in the run. The weights are carried beside it so 09 can
      # also ask the other question, how much of the COMMUNITY's urban mass this
      # species accounts for.
      if (!is.null(ctx_sp) && !is.null(ch$days$hsm[[d]])) {
        vv_u <- try(on_window(r = ch$days$hsm[[d]], ctx = ctx_sp), silent = TRUE)
        if (!inherits(vv_u, "try-error")) {
          sp_urb[[length(sp_urb) + 1]] <- cbind(
            data.table(site = s, species = sp,
                       species_ebird_2024 = com$species_ebird_2024[k],
                       day = d, abundance = a_s,
                       epi_weight = w_epi, epi_weight_prob = w_epi_p),
            urban_row(v = vv_u, ctx = ctx_sp, r = ch$days$hsm[[d]]))
          # THE SAME VECTOR, SPLIT BY TOWN (2026-12-29, for question 7.23).
          # `z` is this species' own surface summed over ONE connected
          # built-up patch: because a bird is in exactly one cell, the cells
          # of a patch are mutually exclusive for it, so (P x f) x z is a
          # PROBABILITY - the chance this species puts an infectious bird
          # somewhere in that town on that day - and not a sum of
          # probabilities the way the community surface is. That is the one
          # quantity from which a town-level chance can be built honestly:
          #   one bird per species   1 - prod_s (1 - (P f z_s))
          #   as the maps count them 1 - prod_s (1 - (P f z_s))^A_s
          # Nothing new is computed here: `vv_u` is already in hand and this
          # is one tapply over it. The patch ids are ctx_sp's, so they mean
          # the same thing as 09's `pid` for the same site and epoch.
          okp <- which(!is.na(ctx_sp$patch_id) & vv_u > 0)
          if (length(okp)) {
            zz <- data.table(pid = ctx_sp$patch_id[okp], v = vv_u[okp])[
              , .(z = sum(v)), by = pid]
            sp_patch[[length(sp_patch) + 1]] <- cbind(
              data.table(site = s, species = sp,
                         species_ebird_2024 = com$species_ebird_2024[k],
                         day = d, abundance = a_s, epi_weight_prob = w_epi_p),
              zz)
          }
        }
      }
      if (keep_sp) {
        sd_ <- file.path(site_dir, "species", tag(sp))
        dir.create(sd_, recursive = TRUE, showWarnings = FALSE)
        for (cn in c("kernel", "hsm")) if (!is.null(ch$days[[cn]][[d]]))
          writeRaster(ch$days[[cn]][[d]],
                      file.path(sd_, sprintf("%s_day%d.tif", cn, d)), overwrite = TRUE)
      }
    }
    line <- sprintf("  %-28s %s kernel, tail %4.0f km, grid %-12s %4.0f s  (%d/%d)\n",
                    com$species_ebird_2024[k], ch$kernel, ch$radius_km, ch$grid,
                    as.numeric(difftime(Sys.time(), t0, units = "secs")), k, nrow(com))
    # ACROSS A PROCESS BOUNDARY the surfaces have to be packed, and a packed
    # raster that is still on disk carries only its file name - which is in the
    # worker's temp folder and gone when the worker exits. set.values() pulls
    # the cells into memory first, so what the parent unpacks is the surface
    # and not a dangling path.
    if (wrap)
      ch$days <- lapply(ch$days, function(dl) lapply(dl, function(r) {
        if (is.null(r)) return(NULL)
        if (!terra::inMemory(r)) terra::set.values(r)
        terra::wrap(r)
      }))
    list(k = k, ok = TRUE, days = ch$days, line = line,
         contrib = contrib, sp_urb = sp_urb, sp_patch = sp_patch)
  }

  # ---- THE SPECIES, AND THEN THE FOLD ---------------------------------------
  # --par-species=1 (the default) is the old serial loop: lapply, no packing,
  # nothing else changed. Above 1 the species are computed in chunks of that
  # many forked processes and folded in as each chunk returns, so at most
  # --par-species surfaces are in memory at once.
  n_par  <- max(1L, par_species)
  chunks <- split(seq_len(nrow(com)), ceiling(seq_len(nrow(com)) / n_par))
  for (kk in chunks) {
    res <- if (n_par == 1L) lapply(X = kk, FUN = one_species, wrap = FALSE) else
      parallel::mclapply(X = kk, FUN = one_species, wrap = TRUE,
                         mc.cores = n_par, mc.preschedule = FALSE)
    for (r in res) {
      # a forked worker that died returns the condition, not the list
      if (inherits(r, "try-error") || !is.list(r) || is.null(r$ok)) {
        warning("a species worker returned nothing at ", s,
                " (out of memory?): ", paste(utils::capture.output(print(r)),
                                             collapse = " "))
        next
      }
      if (!r$ok) {
        warning("chain failed for ", com$species[r$k], " at ", s, ": ", r$msg)
        next
      }
      k  <- r$k
      sp <- com$species[k]
      ch <- list(days = if (n_par == 1L) r$days else
        lapply(r$days, function(dl) lapply(dl, function(p)
          if (is.null(p)) NULL else terra::unwrap(p))))
      n_in <- n_in + 1L
      a_s  <- com$abundance[k] * abund_scale
      for (d in seq_len(nd)) {
      w_epi <- wt[species == sp & day == d, weight]
      if (!length(w_epi)) stop("no weight for ", sp, " on day ", d)
      # the probability weight of the same species and day, P * f without the
      # intensity I (2026-12-28): see 00_settings.R for why I cannot stand in a
      # probability
      w_epi_p <- wt[species == sp & day == d, weight_prob]
      for (vi in seq_len(nrow(variants))) {
        vr <- variants$variant[vi]
        v  <- ch$days[[variants$chain[vi]]][[d]]
        if (is.null(v)) next
        w  <- 1
        if (variants$use_epi[vi]) w <- w * w_epi
        if (variants$use_ab[vi])  w <- w * a_s
        # the two accumulators run side by side on the SAME surface: a weighted
        # sum (expected birds or bird-days) and a product of survivals (the
        # chance at least one of them is infectious and here)
        w_p <- if (variants$use_epi[vi]) w_epi_p else 1
        pw  <- if (variants$use_ab[vi])  a_s     else 1
        # w_p = 0 leaves (1 - 0)^pw = 1 and changes nothing, so skipping it
        # costs no accuracy and saves an extend
        if (w_p > 0 && pw > 0) {
          pac[[vr]][[d]] <- mult_into(pac[[vr]][[d]], v, w_p, pw)
          # THE OTHER SIDE OF THE BRACKET (2026-12-28, questions 7.18
          # and 4.9, decided by Anne Scharf: report both). pac holds
          # 1 - prod_s (1 - q_s), the chance at least one species is infectious
          # and here IF THE SPECIES ARE INDEPENDENT. That is an ESTIMATE, not a
          # bound: the Frechet upper bound is min(1, sum_s q_s) and the product
          # lies strictly inside it (corrected 2026-12-28 after a review). It
          # exceeds the truth only under POSITIVE dependence, which is what we
          # expect here - shared start pixel, shared suitability map, shared
          # weather - but have not established.
          # The envelope, max_s of each species' own contribution, is what you
          # get if they move in lockstep, and IS a genuine lower bound.
          # The truth is between the two, and the gap is NOT small: measured at
          # Doñana on the kernel+habitat chain the lower bound is 0.31 of the
          # upper (10-90 % 0.23-0.43) on every day, and in no cell do they come
          # within 10 % of each other. On a log colour scale the two maps look
          # alike, which is exactly why the number has to be reported.
          # For variant 5 a species' own contribution is 1 - (1 - q_s)^A(s),
          # not q_s, because A(s) birds get A(s) chances.
          env_q[[vr]][[d]] <- max_into(env_q[[vr]][[d]], one_minus_surv(v, w_p, pw))
        }
        if (w == 0) next                    # nothing to add, and extending costs
        acc[[vr]][[d]] <- add_into(acc[[vr]][[d]], v, w)
      }
      for (cn in names(env)) {
        v <- ch$days[[cn]][[d]]
        if (!is.null(v)) env[[cn]][[d]] <- max_into(env[[cn]][[d]], v)
      }
      }
      contrib  <- c(contrib,  r$contrib)
      sp_urb   <- c(sp_urb,   r$sp_urb)
      sp_patch <- c(sp_patch, r$sp_patch)
      cat(r$line)
      rm(ch, r); gc(verbose = FALSE)
    }
    rm(res); gc(verbose = FALSE)
  }
  if (!n_in) stop("no species could be flown at ", s)

  # ---- ONE GRID FOR THE WHOLE SITE ------------------------------------------
  # Until now each day of each variant was written on its own extent - the union
  # of the species that happened to carry weight that day. Day 2 of a viraemic
  # row covered the two species that were infectious, day 3 all four, day 5 the
  # one that was left, so the data box jumped about from panel to panel and the
  # figure looked broken even where the arithmetic was right (Anne Scharf,
  # 2026-12-27). Every surface of a site is now extended to the SAME extent -
  # the union of all of them - with 0 in the cells it did not reach. Zero is the
  # true value there: no bird of this community could be in that cell that day.
  full <- NULL
  for (vr in variants$variant) for (d in seq_len(nd))
    if (!is.null(acc[[vr]][[d]]))
      full <- if (is.null(full)) ext(acc[[vr]][[d]]) else
                union(full, ext(acc[[vr]][[d]]))
  for (cn in names(env)) for (d in seq_len(nd))
    if (!is.null(env[[cn]][[d]])) full <- union(full, ext(env[[cn]][[d]]))
  for (vr in variants$variant) for (d in seq_len(nd))
    if (!is.null(env_q[[vr]][[d]])) full <- union(full, ext(env_q[[vr]][[d]]))
  # and the probability accumulators, which grow on the same species surfaces
  # but need not be asked to: a variant whose weights are all 0 on a day is
  # skipped in one and not the other, so the union is taken over both rather
  # than assumed equal (2026-12-28)
  for (vr in variants$variant) for (d in seq_len(nd))
    if (!is.null(pac[[vr]][[d]])) full <- union(full, ext(pac[[vr]][[d]]))
  zero_grid <- function() {
    z <- extend(crop(grid_template(), full), full)
    values(z) <- 0
    z
  }

  # ---- write the day surfaces, measure them ---------------------------------
  for (vi in seq_len(nrow(variants))) {
    vr <- variants$variant[vi]
    for (d in seq_len(nd)) {
      a <- acc[[vr]][[d]]
      # Every weight can be 0 on a day - on day 1 ALL of them are, because the
      # shortest latent period is 1.57 days. "No infectious bird anywhere" is
      # the right answer, so it is written as a surface of ZEROS on the common
      # grid, not skipped: the figure then has a panel to draw for that day
      # instead of a hole where a map should be.
      a <- if (is.null(a)) zero_grid() else {
        x <- extend(a, full); x[is.na(x)] <- 0; x
      }
      names(a) <- sprintf("%s_abs_day%d", vr, d)
      writeRaster(a, file.path(site_dir, sprintf("%s_abs_day%d.tif", vr, d)),
                  overwrite = TRUE)

      # THE PROBABILITY SURFACE (2026-12-28): 1 - prod_s (1 - q_s), what the
      # figures colour. An untouched accumulator means no species carried a
      # weight that day, so the survival is 1 everywhere and the chance is 0 -
      # the same all-zero grid the sum gets, and for the same reason. Cells
      # outside any species' reach extend with ONE, not zero, because that is
      # the survival there.
      pz <- pac[[vr]][[d]]
      pz <- if (is.null(pz)) zero_grid() else {
        y <- extend(pz, full); y[is.na(y)] <- 1; 1 - y
      }
      names(pz) <- sprintf("%s_prob_day%d", vr, d)
      writeRaster(pz, file.path(site_dir, sprintf("%s_prob_day%d.tif", vr, d)),
                  overwrite = TRUE)
      p_max <- global(pz, "max", na.rm = TRUE)[1, 1]

      # THE LOWER FRECHET BOUND for the same day and variant (2026-12-28, open
      # question 7.18): max_s of each species' own arrival probability, i.e.
      # what the community map would say if the species moved in lockstep
      # instead of independently. Written beside the prob surface, on the same
      # grid and the same scale, so the two can be read and divided cell by
      # cell. `bound_ratio` below is that division, summarised.
      ez <- env_q[[vr]][[d]]
      ez <- if (is.null(ez)) zero_grid() else {
        x <- extend(ez, full); x[is.na(x)] <- 0; x
      }
      names(ez) <- sprintf("envelope_%s_prob_day%d", vr, d)
      writeRaster(ez, file.path(site_dir,
                                sprintf("envelope_%s_prob_day%d.tif", vr, d)),
                  overwrite = TRUE)
      # how wide the bracket is, over the cells the day actually reaches
      br <- {
        vp <- values(pz, mat = FALSE); ve <- values(ez, mat = FALSE)
        ok <- is.finite(vp) & is.finite(ve) & vp > 1e-6
        if (any(ok)) unname(quantile(ve[ok] / vp[ok], c(.10, .50, .90)))
        else rep(NA_real_, 3)
      }

      tot <- global(a, "sum", na.rm = TRUE)[1, 1]
      if (tot > 0) {
        n_r <- a / tot
        n_r[n_r <= 0] <- NA
        names(n_r) <- sprintf("%s_day%d", vr, d)
        writeRaster(n_r, file.path(site_dir, sprintf("%s_day%d.tif", vr, d)),
                    overwrite = TRUE)
        sx <- spread_stats(W = n_r, centre_xy = ctr, qs = stat_qs)
      } else {
        # no normalised surface exists when the total is 0 - there is nothing to
        # divide by. The absolute (all-zero) file above is what the day has.
        unlink(file.path(site_dir, sprintf("%s_day%d.tif", vr, d)))
        sx <- NULL
      }
      if (is.null(sx)) sx <- na_stats(qs = stat_qs)
      stats[[length(stats) + 1]] <- data.table(
        site = s, variant = vr, day = d, as.data.table(sx),
        total = tot,
        # the highest arrival probability anywhere on that day's map: the one
        # number that says how far from certainty the drawn surface is
        prob_max = p_max,
        # THE DEPENDENCE BRACKET (2026-12-28, question 7.18). The map is
        # the independence product, an UPPER bound; the envelope beside it is
        # the lockstep LOWER bound. These are the 10th, 50th and 90th
        # percentiles of lower/upper over the cells the day reaches: 1 would
        # mean the assumption does not matter, and at Doñana it is about 0.31.
        prob_envelope_max = global(ez, "max", na.rm = TRUE)[1, 1],
        bound_ratio_q10 = br[1], bound_ratio_median = br[2],
        bound_ratio_q90 = br[3],
        n_species = n_in,
        n_infectious = n_pos[day == d, n_infectious], n_dropped = nrow(dropped),
        lon = cs0$lon, lat = cs0$lat, date = format(cs0$date),
        week_from_05 = cs0$week, hsm_set = hsm_set, hsm_month = cs0$month,
        abundance_year = abundance_year, max_tail_km = max_tail_km, abund_scale = abund_scale)
    }
  }
  for (cn in names(env)) for (d in seq_len(nd)) {
    if (is.null(env[[cn]][[d]])) next
    e <- extend(env[[cn]][[d]], full); e[e <= 0] <- NA
    names(e) <- sprintf("envelope_%s_day%d", cn, d)
    writeRaster(e, file.path(site_dir, sprintf("envelope_%s_day%d.tif", cn, d)),
                overwrite = TRUE)
  }

  fwrite(data.table(script = "07_community_spread.R", written = format(Sys.time()),
                    site = s, lon = cs0$lon, lat = cs0$lat,
                    date = format(cs0$date), week_from_05 = cs0$week,
                    hsm_set = hsm_set, hsm_month = cs0$month,
                    abundance_year = abundance_year, max_tail_km = max_tail_km, abund_scale = abund_scale,
                    n_species = n_in, n_dropped = nrow(dropped), fit_key = fit_key,
                    tail_rule = tail_rule, min_p = min_p,
                    variants = paste(variants$variant, collapse = "|")),
         file.path(site_dir, "run_settings.csv"))
  if (length(sp_urb)) sp_urban[[s]] <- rbindlist(sp_urb)
  if (length(sp_patch)) sp_patch_all[[s]] <- rbindlist(sp_patch)

  # CHECKPOINT, as each site finishes (2026-12-28, for the uncapped overnight
  # run). Until now the three shared tables were written only after the LAST
  # site, so a crash in site 3 threw away sites 1 and 2 - which is exactly what
  # happened on 2026-12-28 and left community_stats.csv holding one site. All
  # three are keyed by site, so writing them here replaces this site's rows and
  # leaves the others standing; the post-loop block now only assembles what is
  # already on disk for the summary and the figures.
  checkpoint_site(site = s, stats = stats, contrib = contrib, sp_urban = sp_urban,
                  sp_patch_all = sp_patch_all)
  rm(acc, pac, env, sp_urb, sp_patch); gc(verbose = FALSE)
  cat(sprintf("    [checkpoint] %s written to %s\n", s, out_dir))
}

# THE TABLES ARE ALREADY ON DISK: each site wrote its own rows as it finished
# (checkpoint_site, 2026-12-28). What is left here is to read back what the
# SUMMARY below prints, so that what is printed is what a reader would find in
# the tables rather than what this process happens to hold in memory.
if (!file.exists(stats_file))
  stop("no ", stats_file, " after the run - every site must have failed")
st <- fread(stats_file, colClasses = c(date = "character", week_from_05 = "character"))
st <- st[site %in% chosen$site]
if (!nrow(st))
  stop(stats_file, " holds no row for ", paste(chosen$site, collapse = ", "))
if (file.exists(contrib_file)) cb <- fread(contrib_file)[site %in% chosen$site]
cat("reading back ", stats_file, " - nothing is computed from here on\n", sep = "")

#-------------------------------------------------------------------------------
# What it found

cat("\n--------------------------------------------------------------------\n")
print(dcast(st[!is.na(dist_q90_km)], site + day ~ variant, value.var = "dist_q90_km"))
cat("\n90 % of the surface is within ... km. Variants 1-2 weight every species\n")
cat("the same; 3-4 add the viraemic weight; 5 adds abundance.\n")
if (exists("cb")) {
  top <- cb[, .(mass = sum(mass)), by = .(site, species_ebird_2024)]
  top[, share := mass / sum(mass), by = site]
  setorder(top, site, -share)
  cat("\nthe species carrying most of the weight (variant 5):\n")
  print(top[, head(.SD, 5), by = site][, .(site, species_ebird_2024,
                                           share = round(share, 3))])
}
cat(sprintf("\nwritten to %s\n", out_dir))

#-------------------------------------------------------------------------------
# Figure: five rows, the days across

#-------------------------------------------------------------------------------
# THE FIGURE IS NOT HERE ANY MORE
#
# Split out on 2026-12-29 into `plot_07_community.R` (Anne Scharf: "take out
# the plots produced by 07 into an extra script so avoid any mixing up. these
# should be separate things"). This script computes; that one draws. With the
# figure went `redraw` and `--no-figure`, which only existed to choose between
# the two halves - see the argument check at the top, which stops rather than
# letting either be a silent no-op.
#
#   Rscript spillover/scripts/plot_07_community.R
#
cat("\nthe figure is drawn by a separate script, which computes nothing:\n",
    "  Rscript spillover/scripts/plot_07_community.R",
    if (!is.na(only_sites[1])) sprintf(" --sites=%s", paste(only_sites, collapse = ",")) else "",
    "\n", sep = "")
