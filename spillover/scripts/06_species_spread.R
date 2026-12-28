### E4Warning
### Spillover
### 06 - From the start pixel outwards: the probability of the virus reaching the
###      surrounding pixels, per species, in four variants
### Authors: Anne K Scharf
###
### Summary:
###   For each site, for a handful of named species, the chain the aim asks for:
###   the virus starts in ONE pixel (05_start_pixels.R chose it), the birds of
###   that pixel carry it outwards, and this script says how likely it is to be
###   in each surrounding pixel on each day of the viraemic window.
###
###   It runs that chain TWICE - with and without habitat - and rescales each
###   result by the epidemiology, so FOUR variants come out of two chains and
###   what each data set contributes can be seen on its own (user, 2026-12-25):
###     1 "kernel"         the movement kernel and nothing else. No habitat, no
###                        land mask: probability spreads over sea and outside
###                        the species' range exactly as the fitted kernel says.
###                        NOT a result to show on its own - it is the baseline
###                        the other three are read against.
###     2 "kernel_hsm"     the same chain with habitat suitability choosing among
###                        the cells the bird can reach (conv_day(), the
###                        reachable-set normalisation decided 2026-12-21). This
###                        is the one that behaves like the model.
###     3 "kernel_viremia" the kernel chain, each day multiplied by that species'
###                        daily epidemiological weight W(s,d) = P(s) I(s) f(s,d)
###                        from details_table.txt. Habitat plays no part.
###     4 "kernel_hsm_viremia"  variant 2 under the same weight: everything the
###                        model has. Added 2026-12-26 - with 1, 2 and 3 beside
###                        it a reader can see what each data set contributes
###                        and what the two together do.
###   Variants 3 and 4 are 1 and 2 rescaled by the same daily scalar, so TWO
###   CHAINS are run per species, not four, and 1 vs 2 and 3 vs 4 differ by
###   habitat alone while 1 vs 3 and 2 vs 4 differ by viraemia alone.
###   UNITS. Every variant is written TWICE since 2026-12-28:
###     {variant}_reach_day{d}.tif  variants 1-2 the probability p_d, variants
###                        3-4 that probability times W = P I f, which is an
###                        expected number of infectious bird-days
###     {variant}_prob_day{d}.tif   variants 3-4 only: p_d times Wp = P f, which
###                        is Pr(the bird is in this cell on day d AND is
###                        infectious that day). Variants 1-2 need no such file
###                        because their reach surface already is one.
###   THE FIGURES COLOUR THE PROBABILITY (Anne Scharf, 2026-12-28), so every
###   panel of every row carries the same kind of number, between 0 and 1, and
###   two panels can be read against each other. The bird-days surfaces are
###   kept: I(s) = AUC excess / D is a mean excess viraemia, which belongs in a
###   force-of-infection quantity and not in a presence probability, and the two
###   differ by that constant alone. The FIXED range prob_lims_species
###   (2026-12-27) means the same colour is the same number in every figure of
###   this script - across days, species and sites. 07's community surfaces have
###   their own range, prob_lims_community.
###
###   THE TWO LEVELS OF A DAY (kernel developer, 2026-12-16; the `sl_` fits are a
###   reachability envelope, not a displacement):
###     roost_d = roost_{d-1} (*) K_roost    where it SLEEPS - this carries state
###     reach_d = roost_d     (*) K_move     where it could GET TO that day
###   The next day always starts from the ROOST surface, never from the reach, or
###   the excursion would be compounded day after day: a bird that flies 15 km to
###   feed and comes home is recorded as a 15 km step but has not moved. K_roost
###   is the fitted excursion mixed with a point mass of weight `stay_share` at
###   the origin; K_move is the plain excursion. BOTH surfaces are written, and
###   the roost figure is the answer to "if day 1 starts in one pixel, where does
###   day 2 start from?" - it is the roost map, not the day map.
###
###   WHAT THE NUMBERS MEAN, per cell:
###     day surface      the chance that the (one) infected bird is in that cell
###                      on that day. Every day's surface sums to 1 over the
###                      grid, so this is "where is it", not "how much virus".
###                      Day n is NOT cumulative: the chain carries the history,
###                      the panel does not.
###     prob surface     variants 3-4 only: p_d * P(s) * f(s,d), the chance that
###                      the bird is in that cell on that day AND is infectious
###                      that day. Exact - two facts about one bird - and the
###                      surface the figures colour (2026-12-28). It does NOT
###                      sum to 1: P f <= 1 is the share of the day the bird can
###                      infect a mosquito at all, so the missing mass is the
###                      chance that nothing infectious is anywhere.
###     cumulative       variants 1-2: 1 - prod_d (1 - p_d), the chance the cell
###                      was reached on ANY day of the window. That treats the
###                      days as independent, which they are not (one bird, one
###                      trajectory); it is an upper bound that is tight while
###                      the per-day values are small, and it is NOT a quantity
###                      to quote without that caveat.
###                      variants 3-4: sum_d p_d W(s,d), which is not a
###                      probability at all but expected INFECTIOUS bird-days
###                      per cell, and the column is named accordingly.
###
###   HOW MANY DAYS: ceiling(L + D) of that species, capped at n_days_max = 6 -
###   the upper of the two days details_table.txt allows ("a maximum of 5 or 6
###   days post-infection"). The cap does not bind on the delivered table, whose
###   longest window is 4.42 days; epi_days() warns if it ever does.
###   All four variants run the same number of days, or they could not be
###   compared. The bird flies from day 1 in every variant: the latent period is
###   handled by the WEIGHT, not by holding the bird at the wetland, because a
###   latent bird is travelling and becomes infectious wherever it has got to.
###
###   THE SPECIES ARE A SETTING, not a result: `species_per_site` below. TWO per
###   site (Anne Scharf, 2026-12-26), one of MEDIUM and one of LONG daily step,
###   chosen by a rule against 04_kernel_steps.R's table rather than by eye, over
###   the species 05 found at that site's own pixel - the rule itself is written
###   out where the list is set. They are a demonstration: change the list and
###   the script runs whatever is in it.
###
###   WHAT IT CHECKS WHILE IT RUNS (--no-checks turns it off). Taken from
###   side_check_convolution.R, where the same chain is run on species
###   whose truth is known; here the same identities are asserted on the REAL
###   species and the real grid, and written to chain_checks.csv:
###     1. the kernel matrix holds the mass the fitted distribution puts inside
###        the window: sum(K) == F_trunc(radius). The discretisation alone, no
###        chain involved.
###     2. day 1's ROOST surface IS K_roost. The start is one cell of mass 1, and
###        convolving a point mass with a kernel must reproduce that kernel cell
###        for cell. An off-by-one or a misplaced window breaks this and nothing
###        else would notice.
###     3. the roost after d nights against an INDEPENDENT Monte Carlo of the
###        same quantity: d nights drawn from the same mixture (stay put with
###        probability `stay`, else a step from the truncated fit in a uniform
###        direction), added as vectors. This is the convolution-versus-random-
###        points comparison in its cleanest form. Both sides are measured in the
###        PLANAR lattice metric the convolution works in, so the check isolates
###        the convolution from the map projection.
###        TOLERANCE: a grid cannot answer more precisely than its own cells, so
###        a quantile carries a discretisation error of about half a cell. The
###        tolerance is whichever is larger, 5 % or half a cell at that distance;
###        under one cell the convolution can only answer 0 and the check is
###        recorded as not resolvable rather than as a failure.
###
###   NAMES. Everything a reader sees is labelled with the eBird 2024 accepted
###   name (`species_ebird_2024` in the crosswalk, 02_species_names.R). The
###   folders and file names under results/spread/ keep the kernel spelling,
###   because those are keys: renaming them would orphan a run. Where the two
###   differ the figure footer says so.
###
###   THE DATE, AND THE TWO YEARS THAT ARE NOT IT (user, 2026-12-25). A run is
###   dated by a DAY - the detection - but the layers behind it come from
###   different vintages, and none of them is that day's year:
###     the date       sets WHICH MONTH's suitability map is used, and labels the
###                    figures. By default it is the start of the week 05 chose
###                    (2023-08-30 under the current settings); --date=YYYY-MM-DD
###                    overrides it. The year of --date is free: nothing is read
###                    by it. If the date falls outside 05's week the script says
###                    so and keeps going, because the SPECIES LIST was chosen
###                    for that week's abundance and no longer matches.
###     hsm_set        the suitability maps' set, "2023" since 2026-12-28 ("2025"
###                    is the other set on disk) - a set name, not a year
###                    of observation. --hsm-set= overrides it, --hsm-month= pins
###                    the month against the date.
###     abundance_year the eBird layers' epoch, 2023. THIS script never opens
###                    them; 05 does, and 05 takes --abundance-year=.
###                    It is written into run_settings.csv all the same, because
###                    the species list came from it.
###
###   THE LATITUDE CAVEAT: one kernel matrix is built per species, for the cell
###   size at the START pixel's latitude. On a lat/lon grid cells narrow towards
###   the north, so a surface reaching far north is convolved at a slightly wrong
###   scale (question 6.4). It is written into run_settings.csv.
###
###   Input : spillover/results/species_names/species_names.csv              (02)
###           spillover/results/epidemiology/wnv_epi_parameters_kernel_species.csv (03)
###           spillover/results/start_pixels/start_pixels_chosen.csv        (05)
###           spillover/results/start_pixels/start_pixel_species.csv        (05)
###           spillover/results/kernels/kernels_ranges.csv  (04_kernel_steps.R:
###             stay_share and the observed steps that cut the tail)
###           spillover/data/kernels/Studies/{Genus_species}/9_distance_fits/
###           spillover/data/hsm_maps/{hsm_set}/{Genus_species}_{MM}.tif
###           spillover/data/europe/Europe.gpkg                   (the map outline)
###   Output: into spillover/results/spread/{site}__{start tag}/
###             {species}/{variant}_{roost|reach}_day{d}.tif
###             {species}/{variant}_prob_day{d}.tif   the viraemic variants as
###               a probability, p_d * P * f - what the maps colour (2026-12-28)
###             {species}/{variant}_cumulative.tif
###             {species}/start_day0.tif
###             run_settings.csv       what this folder was made with
###           and into spillover/results/spread/
###             spread_stats.csv       one row per site, species, variant and day
###             chain_checks.csv       the assertions above and their result
###             {site}__{species}_maps.png     the four variants day by day, plus
###                                    a fifth row: variant 4 zoomed to its 99 %
###             {site}__{species}_roost.png    where each day starts from
###             spread_curves.png      how far the probability has got, by day
###           The START TAG is in the path because the pixel can change: 05 run
###           with another season or threshold chooses another pixel, and two
###           runs from different pixels must not overwrite each other's rasters
###           (the lesson of check_10, which had exactly that bug).
###
###   Options (all optional):
###     --date=2023-08-30     the date of the detection: its month picks the
###                           suitability maps, and it labels the figures
###     --hsm-set=2023        which set of suitability maps ("the HSM year").
###                           2023 by default since 2026-12-28; 2025 also on disk
###     --hsm-month=8         pin the map month instead of taking it from the date
###     --sites=Donana        only these sites (comma separated)
###     --species=Anas platyrhynchos,Ciconia ciconia   only these species
###     --min-p=1e-12         cells below this are dropped and the surface trimmed
###     --no-checks           skip the closed-form checks and the Monte Carlo
###     --no-figure           write the rasters and the tables, not the figures
###     redraw                draw the figures again from the rasters and the
###                           statistics already on disk, computing nothing
###
### HPC: Not for this list. The cost is the FFT grid, which grows by the kernel
###      half-width every day: the species here run in seconds to a few minutes
###      each, about half an hour for all six. A species with a 99.9 % step of
###      several hundred km over 5 days is a different matter (grids of tens of
###      millions of cells) - check kernels_ranges.csv before adding one, and ask
###      before running the whole community this way.
###
### Run from the project folder (E4W/), last: after 02, 03, 04 and 05:
###   Rscript spillover/scripts/06_species_spread.R
###   Rscript spillover/scripts/06_species_spread.R --date=2021-07-15 --hsm-set=2025
###   Rscript spillover/scripts/06_species_spread.R --sites=Donana --no-figure
###   Rscript spillover/scripts/06_species_spread.R redraw

suppressPackageStartupMessages({
  library(terra)
  library(data.table)
  library(ggplot2)
  library(tidyterra)
  library(patchwork)
})

# hsm_dir, hsm_set, grid_template(): 00_settings.R. kernel_matrix(),
# kernel_pair(), kernel_radius(), conv_fft(), conv_day_kernel(), conv_day(),
# read_fits(), parse_pars(), F_trunc(), q_trunc(), the colour scale:
# 00_kernel_functions.R
source(file.path("spillover", "scripts", "00_settings.R"))
source(file.path("spillover", "scripts", "00_kernel_functions.R"))

#-------------------------------------------------------------------------------
# Settings of this script

# kernel_dir, epi_file, n_days_max, hsm_dir, hsm_set and abundance_year are in
# 00_settings.R: 03, 05 and this script all need them, which is that file's rule
# for holding an entry.
pix_dir     <- file.path("spillover", "results", "start_pixels")
ranges_file <- file.path("spillover", "results", "kernels", "kernels_ranges.csv")
eu_file     <- file.path("spillover", "data", "europe", "Europe.gpkg")
out_dir     <- file.path("spillover", "results", "spread")

# WHICH SPECIES, per site. Kernel spelling (the folder names of data/kernels),
# which is also what 05 writes in its `species` column. Each must be one of the
# species 05 found at that site's pixel, or the script stops and says so.
# Chosen 2026-12-25 to span the two axes of the chain - see the header.
# The four variants, in the order they are written, measured and drawn. Each
# adds one data set to the one before it, so a reader can see what each brings:
#   1 kernel                movement alone
#   2 kernel + habitat      suitability chooses among the reachable cells
#   3 kernel + viraemia     movement scaled by W(s,d)
#   4 kernel + habitat + viraemia   everything the model has
# 3 and 4 cost no convolution - each is 1 and 2 rescaled by the same daily
# scalar - so the four variants are two chains, not four.
variants <- c("kernel", "kernel_hsm", "kernel_viremia", "kernel_hsm_viremia")

# TWO SPECIES PER SITE, one of MEDIUM and one of LONG daily step (Anne Scharf,
# 2026-12-26). Chosen by a rule against 04_kernel_steps.R's table, not by eye,
# over the species 05 found at that site's own pixel:
#
#   medium  the species whose step_q90 is closest to the MEDIAN step_q90 of
#           that site's pool; ties to the larger tracking sample
#   long    the largest step_q90 whose step_q999 is still under 500 km
#
# The 500 km cap is a machine limit, not a biological one: the kernel matrix and
# its FFT grow with the square of the tail, and the tail is cut at the empirical
# 99.9 % of observed steps. It costs one genuinely long-range candidate -
# Pernis apivorus at Valle Averto, step_q90 195.6 km, q999 555 km. Raise the cap
# and it comes in, slower.
#
# The medium species comes out the same at all three sites (Sturnus vulgaris,
# step_q90 10.2 km against site medians of 10.3-11.2), which is useful rather
# than a flaw: the same bird in three places is the cleanest comparison the
# design allows.
species_per_site <- list(
  # medium: q90 10.2 km, stay .47, 102 tracked birds | long: q90 57.0 km,
  # q999 465 km, stay .48, 407 tracked birds - the site's longest that fits
  "Haringvliet"  = c("Sturnus vulgaris", "Larus fuscus"),
  # medium: the same starling | long: q90 89.8 km, q999 458 km, stay .35
  "Valle Averto" = c("Sturnus vulgaris", "Ciconia nigra"),
  # medium: the same starling (site median 10.3) | long: the same black stork,
  # which is also the site's longest-stepping species under the cap
  "Donana"       = c("Sturnus vulgaris", "Ciconia nigra"))

# The fit to use. sl_max = the MAXIMUM daily distance (the reachability
# envelope), nsd TRUE = migratory steps removed (migration is out of scope,
# 2026-12-15).
sl_var      <- "sl_max"
nsd_filter  <- TRUE
fit_key     <- sprintf("3_active_moves_cleaned_filter_%s_%s",
                       if (nsd_filter) "nsd" else "none", sl_var)
kernel_pick <- "best"          # lowest LOOIC
L_km        <- 50 / 1000       # the fits are truncated below at 50 m

# Where the tail is cut: the 99.9 % quantile of that species' OBSERVED steps, so
# a single absurd draw from a half-Cauchy cannot set the window (open question
# 2.2). Mass beyond is renormalised inward.
tail_rule   <- "quantile_obs"

# dist_q*  the radius around the START PIXEL holding that share - cells ranked by
#          DISTANCE. "How far could it be?"
# area_q*  the SMALLEST area holding that share - cells ranked by PROBABILITY, a
#          highest-density region. "How concentrated is it?"
# They answer different questions: a surface can reach far and still sit in a
# few cells.
stat_qs     <- c(0.5, 0.9, 0.95, 0.99)
contour_qs  <- c(0.5, 0.9)           # the rings drawn on every panel
mc_n        <- 200000L               # draws in the Monte Carlo check

.args <- commandArgs(trailingOnly = TRUE)
.arg  <- function(name, default) {
  hit <- grep(sprintf("^--%s=", name), .args, value = TRUE)
  if (length(hit)) sub(sprintf("^--%s=", name), "", hit[length(hit)]) else default
}
min_p      <- as.numeric(.arg("min-p", "1e-12"))
date_arg   <- .arg("date", NA_character_)
hsm_set    <- .arg("hsm-set", hsm_set)          # overrides 00_settings.R for this run
month_arg  <- suppressWarnings(as.integer(.arg("hsm-month", NA)))
if (!is.na(date_arg)) {
  date_arg <- as.Date(date_arg)
  if (is.na(date_arg)) stop("--date= must be YYYY-MM-DD")
}
if (!is.na(month_arg) && (month_arg < 1L || month_arg > 12L))
  stop("--hsm-month= must be a month 1-12")
only_sites <- .arg("sites", NA_character_)
only_sp    <- .arg("species", NA_character_)
make_fig   <- !"--no-figure" %in% .args
run_checks <- !"--no-checks" %in% .args
redraw     <- "redraw" %in% .args
if (!is.na(only_sites)) only_sites <- trimws(strsplit(only_sites, ",")[[1]])
if (!is.na(only_sp))    only_sp    <- trimws(strsplit(only_sp, ",")[[1]])

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
tag       <- function(x) gsub("[^A-Za-z0-9]+", "_", x)
start_tag <- function(xy) sprintf("p%+d_%+d", round(xy[1] * 1e4), round(xy[2] * 1e4))

#-------------------------------------------------------------------------------
# What 05 decided: the pixels, the week, and which species are there

chosen_file <- file.path(pix_dir, "start_pixels_chosen.csv")
sp_file     <- file.path(pix_dir, "start_pixel_species.csv")
if (!file.exists(chosen_file) || !file.exists(sp_file))
  stop("05_start_pixels.R has not been run: ", chosen_file, " is missing")
chosen  <- fread(chosen_file, colClasses = c(week = "character"))
at_site <- fread(sp_file,     colClasses = c(week = "character"))
nm_tab  <- read_names()   # the name crosswalk; 00_settings.R stops if 02 has not run
if (!is.na(only_sites[1])) {
  bad <- setdiff(only_sites, chosen$site)
  if (length(bad)) stop("--sites= names a site 05 has no pixel for: ",
                        paste(bad, collapse = ", "))
  chosen <- chosen[site %in% only_sites]
}
cat("start pixels (05), week ", chosen$week[1], ":\n", sep = "")
print(chosen[, .(site, lon, lat, month, n_species)])

# every species asked for must be one 05 found AT that pixel: a species that is
# not there has no abundance, or no suitability, and must not be dispersed from it
todo <- rbindlist(lapply(chosen$site, function(s) {
  want <- species_per_site[[s]]
  if (is.null(want)) stop("no species listed for site '", s, "' in species_per_site")
  # species_per_site may be written in ANY delivery's spelling: the crosswalk
  # (02_species_names.R) turns each one into the kernel-folder name, which is
  # what 05's list and the fit folders are keyed by. So "Larus ridibundus" and
  # "Chroicocephalus ridibundus" both name the same bird here.
  key  <- name_key(x = want, names_tab = nm_tab)
  if (any(is.na(key)))
    stop("at ", s, " these names are in no delivery (see species_names.csv): ",
         paste(want[is.na(key)], collapse = ", "))
  want <- unname(name_as(x = want, source = "kernels", names_tab = nm_tab))
  if (any(is.na(want)))
    stop("at ", s, " these species have no dispersal kernel: ",
         paste(species_per_site[[s]][is.na(want)], collapse = ", "))
  # --species= is resolved the same way, so it too may be given in any spelling
  if (!is.na(only_sp[1])) {
    pick <- unname(name_as(x = only_sp, source = "kernels", names_tab = nm_tab))
    if (any(is.na(pick)))
      stop("--species= names something with no dispersal kernel: ",
           paste(only_sp[is.na(pick)], collapse = ", "))
    want <- intersect(want, pick)
  }
  if (!length(want)) return(NULL)
  miss <- setdiff(want, at_site[site == s, species])
  if (length(miss))
    stop("at ", s, " these species are not in 05's list for the chosen pixel: ",
         paste(miss, collapse = ", "),
         "\n  (start_pixel_species.csv says which species are)")
  data.table(site = s, species = want)
}))
if (!nrow(todo)) stop("nothing to run - --species= left no species")
todo <- merge(todo, chosen[, .(site, lon, lat, week, month)], by = "site", sort = FALSE)
todo[, species_ebird_2024 := unname(nm_tab$species_ebird_2024[
       match(name_key(x = species, names_tab = nm_tab), nm_tab$code)])]

# The date of the run. Default: the start of the week 05 chose. --date= replaces
# it, and then the MONTH of the suitability maps follows the date unless
# --hsm-month= pins it.
todo[, date := if (is.na(date_arg)) as.Date(week) else date_arg]
todo[, month := if (!is.na(month_arg)) month_arg else as.integer(format(date, "%m"))]
if (!is.na(date_arg)) {
  # 05 chose the SPECIES for one week's abundance. A date outside that week does
  # not make the run wrong, but the species list is then no longer the list that
  # week's data supports, and that must not pass silently.
  off <- todo[!(format(date, "%m-%d") >= substr(week, 6, 10) &
                as.integer(difftime(as.Date(paste0("2000-", format(date, "%m-%d"))),
                                    as.Date(paste0("2000-", substr(week, 6, 10))),
                                    units = "days")) %in% 0:6)]
  if (nrow(off))
    warning("--date=", format(date_arg), " is outside the week 05 chose (",
            paste(unique(off$week), collapse = ", "),
            "): the species list was selected on THAT week's abundance, and the ",
            "suitability month is now ", todo$month[1],
            ". Re-run 05 for this date if the species should follow it.")
}
cat(sprintf("date: %s | suitability: set %s, month %02d | abundance epoch of 05: %s\n",
            format(todo$date[1]), hsm_set, todo$month[1], abundance_year))

#-------------------------------------------------------------------------------
# What each species brings: the fit, the roost fidelity, the tail cut, the
# viraemic window

species <- unique(todo$species)
fits <- read_fits(species = species, kernel_dir = kernel_dir, fit_key = fit_key,
                  pick = kernel_pick)
miss <- setdiff(species, fits$species)
if (length(miss)) stop("no ", fit_key, " fit for: ", paste(miss, collapse = ", "))

if (!file.exists(ranges_file))
  stop("kernel ranges not found: ", ranges_file,
       "\n  (run spillover/scripts/04_kernel_steps.R first)")
rng <- fread(ranges_file)
need <- c("species", "stay_share", "step_q999", "step_max")
if (!all(need %in% names(rng)))
  stop(ranges_file, " is missing: ", paste(setdiff(need, names(rng)), collapse = ", "))
miss <- setdiff(species, rng$species)
if (length(miss)) stop("no step summary for: ", paste(miss, collapse = ", "))

# The viraemic window and the daily weight W(s,d) = P I f come from 05, through
# epi_weights() in 00_settings.R. The formula is NOT repeated here: 03 checks the
# delivery (including the worked example of details_table.txt) and 00_settings.R
# holds the one implementation, so a redelivery changes one place, not three.
epi_tab <- epi_weights(sp = species)
cat("\nthe viraemic window, per species (05, following details_table.txt):\n")
print(dcast(epi_tab, species + latent_days + infectious_days + n_days ~ day,
            value.var = "weight")[, lapply(.SD, function(x)
              if (is.numeric(x)) round(x, 3) else x)])

#-------------------------------------------------------------------------------
# Measuring a surface
#-------------------------------------------------------------------------------
# Distances are great-circle, from the START PIXEL's centre, measured per cell
# rather than from a distance raster: the grids run to millions of cells and the
# quantile only needs the distances of the cells that hold probability.

# spread_stats(), stat_names_for() and na_stats() moved into
# 00_kernel_functions.R on 2026-12-27, when 07 began measuring the community
# surfaces: one definition, so the two scripts cannot drift apart.

# The smallest area holding `q` of a surface - the map form of area_q*. Coarsened
# first when the raster is large: polygonising rings off a 10-million-cell raster
# is what kills a figure, and summing cells into coarser ones keeps the MASS
# exact - only the ring becomes blockier.
# hdr_polys(), fit_aspect() and hdr_window() moved into 00_kernel_functions.R
# on 2026-12-27, when 07's figure gained the same zoom row.

#-------------------------------------------------------------------------------
# One species at one site
#-------------------------------------------------------------------------------

site_dir <- function(i) file.path(out_dir, sprintf("%s__%s", tag(todo$site[i]),
                                                   start_tag(c(todo$lon[i], todo$lat[i]))))
sp_dir   <- function(i) file.path(site_dir(i), tag(todo$species[i]))
ras_file <- function(i, variant, kind, d)
  file.path(sp_dir(i), sprintf("%s_%s_day%d.tif", variant, kind, d))
cum_file <- function(i, variant) file.path(sp_dir(i), sprintf("%s_cumulative.tif", variant))
# the cumulative PROBABILITY, added 2026-12-28 for the figure row of open
# question 7.20: 1 - prod_d (1 - p_d * P * f), drawable beside the day panels
cum_prob_file <- function(i, variant)
  file.path(sp_dir(i), sprintf("%s_cumulative_prob.tif", variant))

# cell_km() and R_earth_km moved into 00_kernel_functions.R on 2026-12-27, when
# 07 needed the same latitude correction - see THE LATITUDE CAVEAT above.

# everything about a species that does not depend on the chain having run
species_case <- function(i) {
  sp   <- todo$species[i]
  ft   <- fits[species == sp]
  xy   <- c(todo$lon[i], todo$lat[i])
  g0   <- grid_template()
  cl   <- cellFromXY(g0, matrix(xy, ncol = 2))
  if (is.na(cl)) stop("the start pixel of ", todo$site[i], " is off the 1 km grid")
  ctr  <- as.numeric(xyFromCell(g0, cl))
  ckm  <- cell_km(res(g0), ctr[2])
  rad  <- kernel_radius(kernel = ft$kernel, p = parse_pars(ft$parameters), L = L_km,
                        dx_km = ckm[["x"]], rule = tail_rule,
                        obs_quantile_km = rng[species == sp, step_q999],
                        obs_max_km      = rng[species == sp, step_max])
  list(sp = sp, site = todo$site[i], ft = ft, pars = parse_pars(ft$parameters),
       stay = rng[species == sp, stay_share], radius_km = rad,
       xy = xy, centre = ctr, cell = cl, grid = g0, dx = ckm[["x"]], dy = ckm[["y"]],
       nd = epi_tab[species == sp, n_days[1]],
       w_d = epi_tab[species == sp][order(day), weight],
       # the probability weight Wp = P * f, without the intensity I: what the
       # drawn surfaces are scaled by (2026-12-28). See 00_settings.R.
       w_p = epi_tab[species == sp][order(day), weight_prob],
       month = todo$month[i], week = todo$week[i], date = todo$date[i],
       ebird = todo$species_ebird_2024[i])
}

run_one <- function(i, cs) {
  dir.create(sp_dir(i), recursive = TRUE, showWarnings = FALSE)
  # the start surface: the chosen pixel, probability 1, on the real 1 km grid
  W0 <- crop(cs$grid, ext(cs$centre[1] - res(cs$grid)[1] / 2,
                          cs$centre[1] + res(cs$grid)[1] / 2,
                          cs$centre[2] - res(cs$grid)[2] / 2,
                          cs$centre[2] + res(cs$grid)[2] / 2))
  values(W0) <- 1
  writeRaster(W0, file.path(sp_dir(i), "start_day0.tif"), overwrite = TRUE)

  K <- kernel_pair(kernel = cs$ft$kernel, p = cs$pars, L = L_km,
                   radius_km = cs$radius_km, dx_km = cs$dx, dy_km = cs$dy,
                   stay = cs$stay)
  # the centre cell of K_roost is the probability that one night's relocation
  # lands in the cell it started in. For a species whose median step is under a
  # cell this is almost 1, and the roost row then looks static even though the
  # bird relocates every night - the grid cannot show it.
  same_cell <- if (cs$stay >= 1) 1 else
    K$roost[(nrow(K$roost) + 1) / 2, (ncol(K$roost) + 1) / 2]
  cat(sprintf("\n%s @ %s: %s kernel, tail %.0f km (%d x %d cells), stay %.2f,",
              cs$sp, cs$site, cs$ft$kernel, cs$radius_km,
              nrow(K$roost), ncol(K$roost), cs$stay))
  cat(sprintf(" roost stays in its cell %.2f, %d days\n", same_cell, cs$nd))

  hsm_f <- file.path(hsm_dir, hsm_set,
                     sprintf("%s_%02d.tif",
                             gsub(" ", "_", at_site[site == cs$site & species == cs$sp,
                                                    hsm_name][1]), cs$month))
  if (!file.exists(hsm_f)) stop("no suitability map: ", hsm_f)
  hsm <- rast(hsm_f)

  stats <- list(); reach <- list(kernel = list(), kernel_hsm = list())
  roost1 <- NULL              # kept for check 2, in memory - see there
  R_k <- W0; R_h <- W0
  for (d in seq_len(cs$nd)) {
    t0 <- Sys.time()
    # --- variant 1: the kernel alone
    ro <- conv_day_kernel(W = R_k, K = K$roost, min_prob = min_p)
    if (is.null(ro)) { warning("roost surface vanished: ", cs$sp, " day ", d); break }
    R_k <- ro$W; names(R_k) <- sprintf("roost_day%d", d)
    if (d == 1) roost1 <- R_k
    re <- conv_day_kernel(W = R_k, K = K$move, min_prob = min_p)
    if (is.null(re)) { warning("reach surface vanished: ", cs$sp, " day ", d); break }
    names(re$W) <- sprintf("day%d", d)
    writeRaster(R_k,  ras_file(i, "kernel", "roost", d), overwrite = TRUE)
    writeRaster(re$W, ras_file(i, "kernel", "reach", d), overwrite = TRUE)
    reach$kernel[[d]] <- re$W

    # --- variant 2: suitability chooses among the reachable cells
    # BOTH STEPS ARE WEIGHTED (Anne Scharf, 2026-12-27, answering open question
    # 7.3): the reach surface means "where the bird could have been during that
    # day", and a daytime position is habitat-selected too. The move step is a
    # READ-OUT and is never chained, so after d days suitability has been applied
    # d times by the roost chain plus one by this day's read-out - not 2d. The
    # read-out application does nearly all the work, because its kernel is wide.
    oh <- conv_day(W = R_h, K = K$roost, hsm = hsm, min_prob = min_p, weight = TRUE)
    eh <- if (is.null(oh)) NULL else
      conv_day(W = oh$W, K = K$move, hsm = hsm, min_prob = min_p, weight = TRUE)
    # THE ROOST ADVANCES WHENEVER THE ROOST STEP SUCCEEDED, even if the read-out
    # did not: the read-out is a dead end, and holding R_h back because of it
    # would convolve day d+1 from day d-1's roost while the labels keep counting
    # up - the habitat chain would silently run a day behind (fixed 2026-12-27).
    if (!is.null(oh)) {
      R_h <- oh$W; names(R_h) <- sprintf("roost_day%d", d)
      writeRaster(R_h, ras_file(i, "kernel_hsm", "roost", d), overwrite = TRUE)
    }
    if (!is.null(eh)) {
      names(eh$W) <- sprintf("day%d", d)
      writeRaster(eh$W, ras_file(i, "kernel_hsm", "reach", d), overwrite = TRUE)
      reach$kernel_hsm[[d]] <- eh$W
    } else warning(if (is.null(oh)) "the habitat roost step failed on day "
                   else "the habitat read-out failed on day ", d, " for ",
                   cs$sp, " at ", cs$site,
                   if (is.null(oh)) "" else " - the roost chain carries on")

    # --- variant 3: the kernel day, weighted by the epidemiology of that day
    v <- re$W * cs$w_d[d]
    writeRaster(v, ras_file(i, "kernel_viremia", "reach", d), overwrite = TRUE)

    # --- variant 4: the HABITAT day, weighted the same way. Everything the
    # model has, in one surface. It is variant 2 rescaled by the same scalar
    # that makes 3 out of 1, so it costs no convolution: the shape is variant
    # 2's and the level is variant 3's.
    vh <- if (is.null(eh)) NULL else eh$W * cs$w_d[d]
    if (!is.null(vh))
      writeRaster(vh, ras_file(i, "kernel_hsm_viremia", "reach", d), overwrite = TRUE)

    # --- the PROBABILITY read of the same two days (Anne Scharf, 2026-12-28).
    # Same surfaces, scaled by Wp = P * f instead of W = P * I * f, so the cell
    # value is Pr(the bird is here on day d AND is infectious on day d) rather
    # than an expected number of infectious bird-days. This is what the maps
    # colour; the bird-days rasters above are untouched and still written, and
    # the two differ by the constant I(s) alone. Variants 1 and 2 need no such
    # file: their reach surface IS already a probability.
    writeRaster(re$W * cs$w_p[d], ras_file(i, "kernel_viremia", "prob", d),
                overwrite = TRUE)
    if (!is.null(eh))
      writeRaster(eh$W * cs$w_p[d], ras_file(i, "kernel_hsm_viremia", "prob", d),
                  overwrite = TRUE)

    # the roost the day ENDS on, per chain: variant 1 and 3 ride the kernel-only
    # roost, variants 2 and 4 the habitat roost. Writing variant 1's roost
    # distances and losses into the habitat rows (as this did until 2026-12-27)
    # made the columns byte-identical across variants and invited the reading
    # that habitat costs the same mass - it does not.
    rst_k <- spread_stats(W = R_k, centre_xy = cs$centre, qs = stat_qs)
    rst_h <- if (is.null(oh)) NULL else
      spread_stats(W = R_h, centre_xy = cs$centre, qs = stat_qs)
    for (vr in variants) {
      hab <- grepl("hsm", vr)
      W <- switch(vr, kernel = re$W, kernel_hsm = if (is.null(eh)) NULL else eh$W,
                  kernel_viremia = v, kernel_hsm_viremia = vh)
      if (is.null(W)) next
      rst <- if (hab) rst_h else rst_k
      if (is.null(rst)) rst <- na_stats(qs = stat_qs)
      sx <- spread_stats(W = W, centre_xy = cs$centre, qs = stat_qs)
      if (is.null(sx)) sx <- na_stats(qs = stat_qs)
      stats[[length(stats) + 1]] <- data.table(
        site = cs$site, species = cs$sp, species_ebird_2024 = cs$ebird, variant = vr, day = d,
        as.data.table(sx),
        roost_q50_km = rst$dist_q50_km, roost_q90_km = rst$dist_q90_km,
        roost_q99_km = rst$dist_q99_km, roost_cells = rst$n_cells,
        epi_weight = if (grepl("viremia", vr)) cs$w_d[d] else NA_real_,
        # the weight the MAPS are drawn with, P * f (2026-12-28): epi_weight
        # divided by this species' intensity I, and the factor that turns a
        # bird-days surface into a probability one
        epi_weight_prob = if (grepl("viremia", vr)) cs$w_p[d] else NA_real_,
        # THE THREE PLACES PROBABILITY LEAVES THE MODEL, for THIS variant's own
        # chain: the kernel window, the min_p floor, and - for the habitat
        # variants only - origins with no suitable reachable cell at all.
        mass_in_window_roost = if (hab) (if (is.null(oh)) NA_real_ else oh$mass_in_window)
                               else ro$mass_in_window,
        mass_in_window_reach = if (hab) (if (is.null(eh)) NA_real_ else eh$mass_in_window)
                               else re$mass_in_window,
        mass_below_min_p = if (hab)
            (if (is.null(oh)) NA_real_ else oh$mass_below_min_p) +
            (if (is.null(eh)) NA_real_ else eh$mass_below_min_p)
          else ro$mass_below_min_p + re$mass_below_min_p,
        mass_unreachable_roost = if (hab && !is.null(oh)) oh$mass_unreachable else NA_real_,
        mass_unreachable_reach = if (hab && !is.null(eh)) eh$mass_unreachable else NA_real_,
        # WHERE THE LOST MASS WENT, and the COMPOUNDED total (2026-12-28,
        # questions 7.11 and 7.14). mass_off_map is the share of the day's
        # mass that landed beyond the EXTENT of the suitability maps - for
        # Doñana that edge is Morocco, 210 km south, not sea - and
        # mass_no_suit the share that landed inside the modelled area on a cell
        # with no suitability value (sea, or out of this species' range).
        # Both are pushed back inland by the renormalisation; now they are
        # visible. Being pushed back inland is NOT a loss - the day's surface
        # still sums to 1 - so their sum is reported as
        # mass_redistributed_day, and mass_kept_day counts only the two real
        # leaks (nowhere suitable to go, and the numerical floor). Corrected
        # 2026-12-28 after an external review; see 00_kernel_functions.R.
        mass_off_map  = if (hab) (if (is.null(eh)) NA_real_ else eh$mass_off_map)
                        else re$mass_off_map,
        mass_no_suit  = if (hab) (if (is.null(eh)) NA_real_ else eh$mass_no_suit)
                        else re$mass_no_suit,
        mass_redistributed_day = if (hab) (if (is.null(eh)) NA_real_
                                           else eh$mass_redistributed_day)
                        else re$mass_redistributed_day,
        mass_kept_day = if (hab) (if (is.null(eh)) NA_real_ else eh$mass_kept_day)
                        else re$mass_kept_day,
        mean_reachable_suit    = if (hab && !is.null(oh)) oh$mean_reachable_suit else NA_real_,
        kernel = cs$ft$kernel, stay_share = cs$stay, roost_same_cell = same_cell,
        tail_cut_km = cs$radius_km, dx_km = cs$dx, dy_km = cs$dy,
        lon = cs$xy[1], lat = cs$xy[2], date = format(cs$date),
        week_from_05 = cs$week, hsm_set = hsm_set, hsm_month = cs$month,
        grid = paste(dim(W)[1:2], collapse = "x"),
        seconds = round(as.numeric(difftime(Sys.time(), t0, units = "secs")), 1))
    }
    st_now <- rbindlist(stats)
    cat(sprintf("  day %d: reach q90 %7.1f km | +hsm %7.1f km | roost q90 %7.1f km | grid %s (%.0f s)\n",
                d, st_now[variant == "kernel" & day == d, dist_q90_km],
                { z <- st_now[variant == "kernel_hsm" & day == d, dist_q90_km]
                  if (length(z)) z else NA_real_ },
                rst_k$dist_q90_km, paste(dim(re$W)[1:2], collapse = "x"),
                as.numeric(difftime(Sys.time(), t0, units = "secs"))))
  }
  if (!length(stats)) { rm(K); gc(verbose = FALSE); return(NULL) }

  # the cumulative surfaces, on the union grid: the days share an origin and a
  # resolution, so extending is exact and not a resample
  on_union <- function(rs_l) {
    e <- ext(rs_l[[1]]); for (r in rs_l) e <- union(e, ext(r))
    lapply(rs_l, function(r) { x <- extend(r, e); x[is.na(x)] <- 0; x })
  }
  for (vr in variants) {
    src <- reach[[switch(vr, kernel_viremia = "kernel",
                             kernel_hsm_viremia = "kernel_hsm", vr)]]
    # KEEP THE DAY NUMBER. Filtering first and then indexing the weights by
    # position would scale day 3's surface by day 2's W(s,d) as soon as any
    # interior day is missing - a factor of 7 on these data (fixed 2026-12-27).
    have <- which(!vapply(src, is.null, TRUE))
    if (!length(have)) next
    u <- on_union(src[have])
    if (grepl("viremia", vr)) {
      acc <- u[[1]] * cs$w_d[have[1]]
      for (k in seq_along(u)[-1]) acc <- acc + u[[k]] * cs$w_d[have[k]]
    } else {
      acc <- 1 - u[[1]]
      for (k in seq_along(u)[-1]) acc <- acc * (1 - u[[k]])
      acc <- 1 - acc
    }
    acc[acc <= 0] <- NA
    names(acc) <- sprintf("%s_cumulative", vr)
    writeRaster(acc, cum_file(i, vr), overwrite = TRUE)

    # THE CUMULATIVE **PROBABILITY**, for the figure row Anne Scharf asked for
    # on 2026-12-28 (question 7.20). The layer above is the one this
    # script has always written, and for a viraemic variant it is a SUM of
    # bird-days, which cannot be drawn beside a probability map. This one is
    # 1 - prod_d (1 - p_d * P * f): the chance the cell held an infectious bird
    # on ANY day of the window, on the same 0-1 scale as every panel of the
    # figure, and built from `w_p` (the probability weight, P * f) and not from
    # `w_d` (which carries the viral intensity I).
    #
    # It inherits 3.16 WHOLE: the days are not independent draws - one bird,
    # one trajectory - so this is an UPPER bound, and it is why the per-day
    # reading was chosen twice (3.15) and why 3.16 will not be reopened. It is
    # drawn so the fade of the per-day row can be read against it, not because
    # it is the model's answer.
    wp <- if (grepl("viremia", vr)) cs$w_p[have] else rep(1, length(have))
    accp <- 1 - u[[1]] * wp[1]
    for (k in seq_along(u)[-1]) accp <- accp * (1 - u[[k]] * wp[k])
    accp <- 1 - accp
    accp[accp <= 0] <- NA
    names(accp) <- sprintf("%s_cumulative_prob", vr)
    writeRaster(accp, cum_prob_file(i, vr), overwrite = TRUE)
  }

  #--- the closed-form checks, on the kernel-only chain ------------------------
  chk <- list()
  if (run_checks) {
    # 1. the discretised kernel holds the mass the fit puts inside the window
    an <- F_trunc(cs$radius_km, cs$ft$kernel, cs$pars, L_km)
    chk[[1]] <- data.table(
      check = "kernel mass == analytic F_trunc(radius)",
      value = abs(sum(K$move) - an), tolerance = 1e-3,
      passed = abs(sum(K$move) - an) <= 1e-3,
      note = sprintf("matrix %.6f, analytic %.6f", sum(K$move), an))

    # 2. a point source convolved with K_roost must reproduce K_roost, cell for
    #    cell, after the same normalise / drop / trim / renormalise.
    #    IN MEMORY, not from the .tif: the rasters are written as float32, whose
    #    7 significant digits put a floor of about 1e-9 on any comparison and
    #    would turn an exact convolution into a failed check (measured
    #    2026-12-25: 2.4e-9 against the file, 1e-16 against the surface).
    if (!is.null(roost1)) {
      Kn <- K$roost / sum(K$roost)
      Kn[Kn < 1e-14] <- 0                      # conv_fft's own round-off floor
      Kn[Kn < min_p] <- NA
      rk <- which(rowSums(!is.na(Kn)) > 0); ck <- which(colSums(!is.na(Kn)) > 0)
      Kn <- Kn[min(rk):max(rk), min(ck):max(ck), drop = FALSE]
      Kn <- Kn / sum(Kn, na.rm = TRUE)
      A  <- as.matrix(roost1, wide = TRUE)
      same <- identical(dim(A), dim(Kn))
      dmax <- if (same) max(abs(A - Kn), na.rm = TRUE) else NA_real_
      chk[[length(chk) + 1]] <- data.table(
        check = "day 1 roost == K_roost (point source reproduces the kernel)",
        value = dmax, tolerance = 1e-12, passed = isTRUE(same && dmax <= 1e-12),
        note = if (same) sprintf("%d x %d cells", nrow(A), ncol(A)) else
          sprintf("different size: surface %s, kernel %s",
                  paste(dim(A), collapse = "x"), paste(dim(Kn), collapse = "x")))
    }

    # 3. the roost after d nights against a Monte Carlo of the same mixture,
    #    both measured in the planar lattice metric (see the header)
    planar_q <- function(r, qs) {
      v <- values(r, mat = FALSE); k <- which(is.finite(v) & v > 0)
      if (!length(k)) return(NULL)
      p  <- v[k] / sum(v[k])
      rc <- rowColFromCell(r, k)
      c0 <- cellFromXY(r, matrix(cs$centre, ncol = 2))
      if (is.na(c0)) return(NULL)
      r0 <- rowColFromCell(r, c0)
      d  <- sqrt(((rc[, 2] - r0[, 2]) * cs$dx)^2 + ((rc[, 1] - r0[, 1]) * cs$dy)^2)
      o  <- order(d)
      d[o][pmin(findInterval(qs, cumsum(p[o])) + 1L, length(o))]
    }
    set.seed(1)
    ax <- numeric(mc_n); ay <- numeric(mc_n)
    diag_km <- sqrt(cs$dx^2 + cs$dy^2)
    qs <- c(0.5, 0.9)
    for (d in seq_len(cs$nd)) {
      # one night: stay put with probability `stay`, else a step drawn from the
      # same truncated distribution the kernel matrix integrates, cut at the same
      # radius, in a uniform direction
      moved <- runif(mc_n) >= cs$stay
      rr <- numeric(mc_n)
      if (any(moved)) {
        u <- runif(sum(moved))
        rr[moved] <- q_trunc(u = u * F_trunc(cs$radius_km, cs$ft$kernel, cs$pars, L_km),
                             kernel = cs$ft$kernel, p = cs$pars, L = L_km)
      }
      th <- runif(mc_n, 0, 2 * pi)
      ax <- ax + rr * cos(th); ay <- ay + rr * sin(th)
      f <- ras_file(i, "kernel", "roost", d)
      if (!file.exists(f)) next
      mc <- unname(quantile(sqrt(ax^2 + ay^2), qs))
      cv <- planar_q(rast(f), qs)
      if (is.null(cv)) next
      for (j in seq_along(qs)) {
        resolvable <- mc[j] >= diag_km
        tol <- max(0.05, 0.5 * diag_km / mc[j])
        rel <- if (mc[j] > 0) abs(cv[j] - mc[j]) / mc[j] else NA_real_
        chk[[length(chk) + 1]] <- data.table(
          check = sprintf("roost day %d, q%g: convolution == Monte Carlo of %d nights",
                          d, qs[j] * 100, d),
          value = rel, tolerance = tol, passed = if (resolvable) rel <= tol else NA,
          note = sprintf("conv %.3f km, MC %.3f km%s", cv[j], mc[j],
                         if (resolvable)
                           sprintf("  [tolerance %.0f %%: half a cell at this distance]",
                                   100 * tol) else
                           sprintf("  [under one cell (%.2f km): the grid can only answer 0]",
                                   diag_km)))
      }
    }
  }
  rm(K); gc(verbose = FALSE)
  list(stats = rbindlist(stats),
       checks = if (length(chk)) cbind(site = cs$site, species = cs$sp,
                                       rbindlist(chk, fill = TRUE)) else NULL)
}

# The tracking data, and therefore this run's folder, is filed under an older
# name for a few species. The figure says so rather than leaving a reader to
# wonder why the folder and the title disagree.
other_name <- function(cs, lead = "\n", trail = "") {
  if (identical(cs$ebird, cs$sp)) "" else
    sprintf("%stracking data and result folder filed under %s%s", lead, cs$sp, trail)
}

#-------------------------------------------------------------------------------
# Figures
#-------------------------------------------------------------------------------
# Everything here reads from DISK, never from what run_one() happens to still
# hold in memory, so `redraw` can rebuild a figure a run died on without
# computing anything again (the lesson of check_10, where one heavy species took
# the figures of the species after it down with it).

eu <- if (file.exists(eu_file)) vect(eu_file) else NULL

read_day <- function(i, variant, kind, d) {
  f <- ras_file(i, variant, kind, d)
  if (file.exists(f)) rast(f) else NULL
}

# one panel: the surface in log10, the shared colour scale, the containment
# rings, the land outline, a scale bar, and - on day 1 only - the start pixel
# `fill_name` TITLES THE COLOUR BAR (2026-12-27). The maps figure carries two
# readings on one bar and says both; the roost figure has only probabilities on
# it, so it says only that.
#
# ONE UNIT SINCE 2026-12-28 (Anne Scharf): every row is now a probability per
# 1 km cell, so the bar carries one quantity and not two. Rows 1-2 ask where
# the bird is, rows 3-5 where an INFECTIOUS bird is - different events, same
# kind of number. Until that date rows 3-5 were expected infectious bird-days
# and the bar had to name two units at once.
maps_fill_name  <- paste0("rows 1-2: ", prob_fill_name(what = "the bird being"),
                          "\nrows 3-5: ", prob_fill_name())
panel <- function(r, title, lims, win, mark_start = FALSE, centre = NULL,
                  rings = TRUE, fill_name = maps_fill_name) {
  p <- ggplot() +
    geom_spatraster(data = log10(ifel(r <= 0, NA, r)), maxcell = 2.5e5) +
    scale_fill_prob(lims = lims, name = fill_name)
  if (rings) {
    pl <- hdr_polys(r, contour_qs)
    for (k in seq_along(pl)) if (!is.null(pl[[k]]))
      p <- p + geom_spatvector(data = pl[[k]], fill = NA, colour = "grey15",
                               linewidth = 0.22,
                               linetype = c("solid", "dashed")[k])
  }
  if (!is.null(eu))
    p <- p + geom_spatvector(data = eu, fill = NA, colour = "grey45", linewidth = 0.15)
  if (mark_start && !is.null(centre))
    p <- p + annotate("point", x = centre[1], y = centre[2], colour = "red",
                      shape = 3, size = 1.6, stroke = 0.7)
  p +
    ggspatial::annotation_scale(location = "bl", width_hint = 0.33, style = "ticks",
                                height = unit(0.14, "cm"), text_cex = 0.75,
                                line_width = 0.5, text_col = "grey20",
                                line_col = "grey20") +
    coord_sf(xlim = c(xmin(win), xmax(win)), ylim = c(ymin(win), ymax(win)),
             expand = FALSE) +
    labs(title = title) +
    # type sizes raised on 2026-12-27: these figures are read in a talk and on
    # paper, not only at full resolution on a screen
    theme_void(base_size = 12) +
    theme(plot.title = element_text(size = 11.5, hjust = 0.5),
          legend.title = element_text(size = 11),
          legend.text = element_text(size = 10),
          legend.key.height = unit(0.75, "cm"),
          legend.key.width = unit(0.4, "cm"))
}

# ONE window and ONE colour scale over every panel of a figure, so the days and
# the variants ARE comparable: each panel stretched to its own maximum would
# make day 1 and day 5 look alike.
#
# THE SCALE IS FIXED, NOT READ OFF THE RASTERS (Anne Scharf, 2026-12-27). It was
# the range of the figure's own data, which made the days of one species
# comparable but not two species or two sites. prob_lims_species is the same
# pair of numbers in every figure this script draws - fitted to what one
# species' surfaces hold, and NOT the pair 07 uses for its community sums; only
# the window still comes from the data. Values outside are squished into the end
# colour (scale_fill_prob).
common <- function(rl) {
  rl <- Filter(Negate(is.null), rl)
  win <- ext(rl[[1]]); for (r in rl) win <- union(win, ext(r))
  list(win = win, lims = prob_lims_species)
}

figure_maps <- function(i, cs, sti) {
  nd  <- max(sti$day)
  vrs <- c(kernel = "1 kernel only", kernel_hsm = "2 kernel + habitat",
           kernel_viremia = "3 kernel + viraemia",
           kernel_hsm_viremia = "4 kernel + habitat + viraemia")
  # THE MAPS ARE DRAWN FROM THE PROBABILITY SURFACES (Anne Scharf, 2026-12-28):
  # the viraemic variants from their "prob" rasters (p_d * P * f), variants 1
  # and 2 from their reach rasters, which are already probabilities. Every
  # panel of this figure is therefore the same kind of number - a chance per
  # 1 km cell, between 0 and 1 - which is what the one colour bar now claims.
  # The bird-days rasters are still written and still carry I(s); they are not
  # what is coloured here.
  day_r <- lapply(names(vrs), function(vr)
    lapply(seq_len(nd), function(d)
      read_day(i, vr, if (grepl("viremia", vr)) "prob" else "reach", d)))
  names(day_r) <- names(vrs)
  # the cumulative layers are still written by run_one() and still on disk;
  # this figure no longer draws them (2026-12-27)
  # ONE SCALE, not two: `common()` returns the fixed `prob_lims_species`
  # whatever it is given, since the range was fixed on 2026-12-27. The second
  # call is kept only for the window it computes, which is NOT used - the
  # viraemic rows are drawn in cm$win so the columns line up. The comment that
  # stood here claimed two scales and was simply false (corrected 2026-12-27).
  cm <- common(c(day_r$kernel, day_r$kernel_hsm))

  # THE FIFTH ROW is variant 4 again, drawn in the window that holds 99 % of it
  # (decision 2026-12-27). Same rasters, same colour scale, smaller box: the
  # other four rows share the window of the kernel-only variant, whose thin tail
  # reaches the cut and leaves the habitat structure a few pixels across.
  zoom_win <- fit_aspect(hdr_window(day_r$kernel_hsm_viremia, 0.99), cm$win)
  rows <- list()
  row_of <- function(vr, lims, win, lab) {
    # the DAY is the position in day_r, not the position among the days that
    # survived: a missing day must leave its column empty, not shift every later
    # panel's title down one (fixed 2026-12-27)
    have <- which(!vapply(day_r[[vr]], is.null, TRUE))
    if (!length(have) || is.null(win)) return(NULL)
    ps <- lapply(seq_along(have), function(j) {
      d <- have[j]
      panel(day_r[[vr]][[d]],
            paste0(if (j == 1) paste0(lab, "\n") else "",
                   # the weight the panel is DRAWN with, not the bird-days one
                   # (2026-12-28): a panel must name the number it shows
                   if (grepl("viremia", vr))
                     sprintf("day %d (P x f = %.3f)", d, cs$w_p[d]) else
                     sprintf("day %d", d)),
            lims, win, mark_start = (j == 1), centre = cs$centre)
    })
    # ONE LEGEND PER FIGURE (Anne Scharf, 2026-12-27): with the scale fixed,
    # every panel of every row is on the SAME bar, so the rows no longer collect
    # a bar each - the figure collects one for all of them.
    # NO CUMULATIVE PANEL (2026-12-27). The figure is one column per day and
    # nothing else, so the number of columns IS the number of days the viraemia
    # gives that species - epi_days(), the days on which it can infect a
    # mosquito. The "any day of the window" and "sum over days" layers are still
    # computed and still on disk; they are just not part of this figure, where
    # they invited reading a fifth day that the epidemiology does not grant.
    wrap_plots(ps, nrow = 1)
  }
  for (vr in names(vrs))
    rows[[vr]] <- row_of(vr, cm$lims, cm$win, vrs[[vr]])
  rows[["zoom"]] <- row_of("kernel_hsm_viremia", cm$lims, zoom_win,
                           "5 kernel + habitat + viraemia,\nzoomed to the 99 %")

  # THE CUMULATIVE ROW (2026-12-28, question 7.20, asked for by Anne
  # Scharf: "add it, and then we decide if we keep it").
  #
  # Why it is here. The rows above colour the chance on day d, so the LAST
  # panel of a row can be fainter than the first - Ciconia nigra's window ends
  # at 4.07 d and its day-5 panel peaks at 6.2e-5 against day 4's 1.6e-3 - and
  # a reader scanning left to right sees the virus RETREATING. It is not
  # retreating; the bird has stopped being infectious. This row is the other
  # reading, 1 - prod_d (1 - p_d P f), which only ever rises.
  #
  # Why it is NOT the model's answer. It treats the days as independent draws,
  # and they are not: one bird, one trajectory (3.16). It is an upper bound.
  # The per-day reading was chosen twice for exactly that reason (3.15), so
  # this row is here to be read AGAINST the fading one, not instead of it - and
  # whether it stays is still to be decided.
  cum_row <- {
    ps <- lapply(names(vrs), function(vr) {
      f <- cum_prob_file(i, vr)
      if (!file.exists(f)) return(NULL)
      panel(crop(extend(rast(f), cm$win), cm$win), sprintf("%s\n(any day)", vrs[[vr]]),
            cm$lims, cm$win, mark_start = (vr == names(vrs)[1]), centre = cs$centre)
    })
    ps <- Filter(Negate(is.null), ps)
    if (length(ps)) wrap_plots(ps, nrow = 1) else NULL
  }
  if (!is.null(cum_row)) rows[["cumulative"]] <- cum_row

  rows <- Filter(Negate(is.null), rows)

  # ONE COLOUR BAR FOR THE FIGURE, and since 2026-12-28 ONE UNIT on it: every
  # row is a probability per 1 km cell. Rows 1-2 are the chance the bird is
  # there, rows 3-5 the chance an infectious bird is there. The bar used to
  # carry two units at once (probabilities and expected infectious bird-days)
  # and had to say both.
  wrap_plots(rows, ncol = 1, guides = "collect") +
    plot_annotation(
      # LABELLED WITH THE eBIRD 2024 NAME (decision 2026-12-26), not with the
      # kernel folder's spelling the chain is keyed by: a figure that says
      # "Larus ridibundus" beside a viraemia weight taken from a table that
      # calls the bird Chroicocephalus ridibundus is one bird under two names.
      # The file names keep the kernel spelling - those are keys, not labels.
      title = sprintf("%s at %s - where the virus could be, day by day",
                      cs$ebird, cs$site),
      subtitle = sprintf(paste0(
        "start: one pixel at %.4f, %.4f (red cross, day 1 only) | %s | suitability set %s, month %02d | %s kernel, ",
        "tail cut %.0f km, roost fidelity %.2f, cell %.2f x %.2f km\n",
        "rows: 1 kernel alone (no habitat, no land mask) | 2 habitat chooses among ",
        "reachable cells | 3 kernel x P x f | 4 both | 5 row 4 again, ",
        "zoomed to the box holding 99 %% of it\n",
        "one column per day, and as many days as the viraemia gives this species\n",
        "ONE colour bar, on a FIXED range, so other days, species and sites of this script ",
        "carry the same colours (07's community figures have their own range)\n",
        "every row is a PROBABILITY per 1 km cell: rows 1-2 that the bird is there, ",
        "rows 3-5 that an INFECTIOUS bird is there (p x P x f, exact - the intensity I ",
        "is a viral load, not a count, and is kept in the bird-days rasters instead)\n",
        "rings: smallest area holding 50 %% (solid) and 90 %% (dashed) of that day. ",
        "Day n is where the bird could BE that day, not where it has been up to then.%s"),
        cs$xy[1], cs$xy[2], format(cs$date), hsm_set, cs$month, cs$ft$kernel,
        cs$radius_km, cs$stay, cs$dx, cs$dy, other_name(cs)),
      theme = theme(plot.title = element_text(face = "bold", size = 15),
                    plot.subtitle = element_text(size = 10.5)))
}

# "if day 1 starts in one pixel, where does day 2 start from?" - the roost map,
# not the day map. This figure is that answer, for the two chained variants.
figure_roost <- function(i, cs, sti) {
  nd  <- max(sti$day)
  vrs <- c(kernel = "roost, kernel only", kernel_hsm = "roost, kernel + habitat")
  rl_all <- lapply(names(vrs), function(vr)
    lapply(seq_len(nd), function(d) read_day(i, vr, "roost", d)))
  names(rl_all) <- names(vrs)
  if (!length(Filter(Negate(is.null), unlist(rl_all, recursive = FALSE)))) return(NULL)
  cm <- common(unlist(rl_all, recursive = FALSE))
  rows <- list()
  for (vr in names(vrs)) {
    have <- which(!vapply(rl_all[[vr]], is.null, TRUE))
    if (!length(have)) next
    # the row label ONCE, on the first panel, as figure_maps does - repeating it
    # on every panel overruns the neighbouring titles (fixed 2026-12-27); and
    # the day is the day, not the position among the surviving days
    ps <- lapply(seq_along(have), function(j) {
      d <- have[j]
      panel(rl_all[[vr]][[d]],
            paste0(if (j == 1) paste0(vrs[[vr]], "\n") else "",
                   sprintf("end of day %d", d)),
            cm$lims, cm$win, mark_start = (j == 1), centre = cs$centre,
            # the roost surfaces carry no viraemic weight at all, so this is
            # where the BIRD sleeps - the same wording as rows 1-2 of the maps
            # figure, and not "the virus" (2026-12-28)
            fill_name = prob_fill_name(what = "the bird being"))
    })
    rows[[vr]] <- wrap_plots(ps, nrow = 1)
  }
  wrap_plots(rows, ncol = 1, guides = "collect") +
    plot_annotation(
      title = sprintf("%s at %s - where each day STARTS from", cs$ebird, cs$site),
      subtitle = paste0(other_name(cs, lead = "", trail = "\n"),
        sprintf(paste0("start: one pixel at %.4f, %.4f (red cross, day 1 only - the pixel ",
                       "is the same on every day) | %s | suitability set %s, month %02d | ",
                       "%s kernel, tail cut %.0f km\n"),
                cs$xy[1], cs$xy[2], format(cs$date), hsm_set, cs$month,
                cs$ft$kernel, cs$radius_km),
        "roost_d = roost_(d-1) (*) K_roost: where the bird sleeps at the end of day d, ",
        "and what day d+1 is convolved from.\n",
        "The day maps of the other figure are reach_d = roost_d (*) K_move - a read-out, ",
        "and a dead end: nothing is ever chained from them.\n",
        sprintf(paste0("Roost fidelity (stay_share) is %.2f; a roost relocation stays in ",
                       "the same 1 km cell with probability %.2f - the point mass plus the ",
                       "kernel's own centre cell, so the two are different numbers. "),
                cs$stay, sti$roost_same_cell[1]),
        "A species whose median step is under a cell looks static here while relocating ",
        "every night.\n",
        "rings: smallest area holding 50 % (solid) and 90 % (dashed) of that day."),
      theme = theme(plot.title = element_text(face = "bold", size = 11),
                    plot.subtitle = element_text(size = 7.5)))
}

figure_curves <- function(stats) {
  d <- stats[variant %in% c("kernel", "kernel_hsm")]
  if (!nrow(d)) return(NULL)
  # the sites in 05's own order (its id), not alphabetically, so this figure and
  # start_pixels.png name them in the same order (2026-12-27)
  lv <- if ("id" %in% names(chosen)) chosen[order(id), site] else sort(unique(d$site))
  d[, site := factor(site, levels = intersect(lv, unique(site)))]
  d[, variant := factor(variant, levels = c("kernel", "kernel_hsm"),
                        labels = c("kernel only", "kernel + habitat"))]
  # the legend carries the eBird 2024 name, as every other label does
  d[, species := species_ebird_2024]
  ggplot(d, aes(day, dist_q90_km, colour = species, linetype = variant)) +
    geom_line(linewidth = 0.7) + geom_point(size = 1.2) +
    facet_wrap(~ site, nrow = 1) +
    scale_y_log10() +
    labs(title = "How far the probability has got, by day",
         subtitle = paste("the radius around the start pixel holding 90 % of that day's",
                          "probability (log scale)"),
         x = "day post-infection", y = "90 % within ... km",
         colour = "species", linetype = "variant",
         caption = paste("only the two chains are drawn: variants 3 and 4 are these",
                         "two times one scalar a day, so their q90 is identical")) +
    theme_minimal(base_size = 10) + theme(legend.position = "bottom")
}

#-------------------------------------------------------------------------------
# Run

stats_file  <- file.path(out_dir, "spread_stats.csv")
checks_file <- file.path(out_dir, "chain_checks.csv")

if (redraw) {
  if (!file.exists(stats_file))
    stop("redraw: nothing has been computed yet - run the script once without `redraw`")
  stats <- fread(stats_file, colClasses = c(date = "character", week_from_05 = "character"))
  cat("redraw: reading ", stats_file, " - nothing is computed\n", sep = "")
} else {
  all_stats <- list(); all_checks <- list()
  for (i in seq_len(nrow(todo))) {
    cs <- species_case(i)
    r  <- run_one(i, cs)
    if (is.null(r)) next
    all_stats[[length(all_stats) + 1]]  <- r$stats
    if (!is.null(r$checks)) all_checks[[length(all_checks) + 1]] <- r$checks
  }
  stats <- rbindlist(all_stats, fill = TRUE)
  if (!nrow(stats)) stop("no species could be dispersed from any start pixel")
  # COMPOUND the per-day numbers across the chain (2026-12-28, open question
  # 7.11). Each day's surface is renormalised to 1, so neither of these is
  # visible in the next day's numbers.
  #
  # mass_kept_cum        what the chain still accounts for by day d. Now that
  #                      redistribution is out of mass_kept_day (corrected
  #                      2026-12-28 after an external review) this sits at
  #                      essentially 1: the only leaks are origins with nowhere
  #                      suitable to go and the 1e-12 floor. A value far below
  #                      1 means a real leak and is worth looking at.
  # mass_redistributed_cum  the share of the original probability that was
  #                      moved AT LEAST ONCE - off the maps' extent, or onto a
  #                      cell with no suitability value - and handed back to
  #                      the reachable suitable cells. It compounds as
  #                      1 - prod(1 - d) because a bird relocated on day 2 can
  #                      be relocated again on day 3, and we want the share
  #                      touched at any point, not the sum of the daily shares.
  #                      THIS is the quantity the 60.5 % at Doñana belonged to;
  #                      until today it was written into mass_kept_cum and read
  #                      as loss.
  setorder(stats, site, species, variant, day)
  stats[, mass_kept_cum := cumprod(fifelse(is.finite(mass_kept_day),
                                           mass_kept_day, 1)),
        by = .(site, species, variant)]
  stats[, mass_redistributed_cum :=
          1 - cumprod(1 - fifelse(is.finite(mass_redistributed_day),
                                  mass_redistributed_day, 0)),
        by = .(site, species, variant)]
  # a run with --sites= or --species= updates ITS rows and leaves the others
  # standing (2026-12-27): this table used to be rewritten whole, so a one-species
  # run erased the rest of it while their rasters and figures stayed on disk
  write_keyed(dt = stats, file = stats_file, keys = c("site", "species", "variant"))
  if (length(all_checks)) {
    checks <- rbindlist(all_checks, fill = TRUE)
    write_keyed(dt = checks, file = checks_file,
                keys = intersect(c("site", "species", "check"), names(checks)))
    cat("\nCLOSED-FORM CHECKS\n")
    print(checks[, .(species, check, value = signif(value, 4),
                     tol = signif(tolerance, 3), passed)], row.names = FALSE)
    n_fail <- sum(checks$passed %in% FALSE); n_skip <- sum(is.na(checks$passed))
    cat(sprintf("%d passed, %d failed, %d not resolvable on this grid\n",
                sum(checks$passed %in% TRUE), n_fail, n_skip))
    if (n_fail) {
      print(checks[passed %in% FALSE, .(species, check, note)], row.names = FALSE)
      warning(n_fail, " closed-form check(s) FAILED - see ", checks_file)
    }
  }
  # what this folder was made with, one file per site: the pixel can change, and
  # a folder that does not say which pixel it holds is unreadable a week later
  for (s in unique(todo$site)) {
    i <- which(todo$site == s)[1]
    fwrite(data.table(
      script = "06_species_spread.R", written = format(Sys.time()),
      site = s, start_lon = todo$lon[i], start_lat = todo$lat[i],
      date = format(todo$date[i]), week_from_05 = todo$week[i],
      hsm_set = hsm_set, hsm_month = todo$month[i],
      abundance_year = abundance_year,
      species_ebird_2024 = paste(todo[site == s, species_ebird_2024], collapse = " | "),
      species = paste(todo$species[todo$site == s], collapse = " | "),
      fit_key = fit_key, kernel_pick = kernel_pick, tail_rule = tail_rule,
      L_km = L_km, min_p = min_p, n_days_max = n_days_max,
      latitude_caveat = paste("one kernel matrix per species, built for the cell",
                              "size at the start pixel's latitude (question 6.4)"),
      cumulative_caveat = paste("1 - prod(1 - p_d) treats the days as independent;",
                                "it is an upper bound, tight while p_d are small")),
      file.path(site_dir(i), "run_settings.csv"))
  }
}

if (make_fig) {
  for (i in seq_len(nrow(todo))) {
    sti <- stats[site == todo$site[i] & species == todo$species[i]]
    if (!nrow(sti)) next
    cs <- species_case(i)
    # one species must not take the others down with it: its rasters and
    # statistics are on disk either way, and `redraw` can try it again alone
    tryCatch({
      f <- file.path(out_dir, sprintf("%s__%s_maps.png", tag(cs$site), tag(cs$sp)))
      # the height follows the number of variant rows, so adding one does not
      # squeeze the maps or cut the colour bars off
      ggsave(f, figure_maps(i, cs, sti), width = 3.1 * max(sti$day) + 1.6,
             height = 3.2 * (uniqueN(sti$variant) + 1) + 1.4, dpi = 150,
             limitsize = FALSE)
      message("  saved: ", f)
      g <- figure_roost(i, cs, sti)
      if (!is.null(g)) {
        f2 <- file.path(out_dir, sprintf("%s__%s_roost.png", tag(cs$site), tag(cs$sp)))
        ggsave(f2, g, width = 3.1 * max(sti$day), height = 6.6, dpi = 150,
               limitsize = FALSE)
        message("  saved: ", f2)
      }
    }, error = function(e)
      warning("the figures for ", cs$sp, " at ", cs$site, " could not be drawn (",
              conditionMessage(e), ") - its rasters are on disk; try `redraw`"))
    gc(verbose = FALSE)
  }
  g <- figure_curves(copy(stats))
  if (!is.null(g)) {
    f <- file.path(out_dir, "spread_curves.png")
    ggsave(f, g, width = 11, height = 4.6, dpi = 150)
    message("  saved: ", f)
  }
}

cat("\n--------------------------------------------------------------------\n")
cat("how far the probability has got by the last day of each species\n")
print(stats[, .SD[day == max(day)], by = .(site, species, variant)][
  , .(site, species, variant, day, dist_q50_km = round(dist_q50_km, 1),
      dist_q90_km = round(dist_q90_km, 1), dist_q99_km = round(dist_q99_km, 1),
      area_q90_km2 = round(area_q90_km2),
      mass_in_window = round(mass_in_window_reach, 4))])
cat("\nwritten to ", out_dir, "\n", sep = "")
