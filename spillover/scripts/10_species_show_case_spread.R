### E4Warning
### Spillover
### 10 - THE SHOW CASE: a handful of species at ONE pixel, each data set's
###      contribution as its own figure, and the community they make together
### Authors: Anne K Scharf
###
### Summary:
###   06_species_spread.R answers "what does each data set contribute?" and puts
###   that answer in ONE figure per species: four variant rows plus a zoom row
###   and a cumulative row, on one sheet. This script answers the same question
###   for Donana with a list of species (Anne Scharf, 2026-12-29, max six) and
###   writes ONE FILE PER CASE, because the cases are shown and discussed one at
###   a time and a six-row sheet cannot be put on a slide. It then adds up the
###   same species into THE COMMUNITY THEY MAKE, in four cases, one file each.
###
###   It is called a SHOW CASE because the species are hand-picked and the
###   abundances, real since 2026-12-30, are read at one hand-picked cell: it
###   shows what the model does, with birds chosen to differ. 07 is the script
###   that measures a real community, from 05's whole species list and the real
###   eBird index.
###
###   NAMED 06a WHEN IT WAS WRITTEN on 2026-12-29 and renamed to 10 the same
###   day, when the community half was added (Anne Scharf): it is no longer a
###   variant of 06, it is a step of its own that uses 06's chain. Nothing
###   downstream reads it - 08 and 09 read 06 and 07.
###
###   THREE CASES for each species on its own, the three Anne Scharf asked for:
###     1 "kernel"              the movement kernel and nothing else. No
###                             habitat, no land mask: probability spreads over
###                             sea and outside the species' range exactly as
###                             the fitted kernel says. The baseline the other
###                             two are read against, NOT a result on its own.
###     2 "kernel_hsm"          the same chain with habitat suitability choosing
###                             among the cells the bird can reach (conv_day(),
###                             the reachable-set normalisation of 2026-12-21).
###     3 "kernel_hsm_viremia"  case 2 times the daily probability weight
###                             Wp(s,d) = P(s) f(s,d): everything the model has.
###   AND TWO CASES for the roost, where each day STARTS from:
###     r1 "kernel"             roost_d = roost_(d-1) (*) K_roost, kernel alone
###     r2 "kernel_hsm"         the same chain with habitat
###
###   AND FOUR CASES FOR THE COMMUNITY of those same species (2026-12-29), the
###   three above over all of them at once plus a fourth that adds how many
###   birds of each kind there are:
###     1-3  Prob_d(cell) = 1 - prod_s (1 - q_s)
###     4    Prob_d(cell) = 1 - prod_s (1 - q_s)^A(s)
###   with q_s = p_{s,d} in cases 1-2 (no epidemiology: "is any bird of these
###   species here") and q_s = p_{s,d} P(s) f(s,d) in cases 3-4 ("is an
###   INFECTIOUS bird here"). Beside each, the absolute surface
###   C_d = sum_s weight(s,d) p_{s,d}, with weights 1, 1, W(s,d), A(s) W(s,d) -
###   expected infectious bird-days, which is not a probability and is not
###   drawn. The rules are 07's, so a community panel here and 07's variant-5
###   panel are the same kind of number, on the same colour range.
###
###   THE ABUNDANCES ARE REAL since 2026-12-30 (Anne Scharf: "instead of
###   inventing them, use the real ones"): the weekly eBird relative index of
###   the run's week, read at the start pixel and written to
###   species_abundance.csv, which is then THE record: edit a number there, or
###   pass --abundance="Ciconia nigra=8", and only what is named moves.
###   --new-abundance reads the rasters again. It is the same index 07 weights
###   a whole community with, here for the four species of the set.
###
###   CHANGING AN ABUNDANCE IS CHEAP, by construction. The community is summed
###   from the per-species rasters this script has already written, not from a
###   second chain, so no convolution happens in it: tweak a number and run
###   `redraw`, and the four community cases are rebuilt in seconds from
###   surfaces that have not changed. This is the one thing `redraw` does
###   recompute, and it is deliberate - the alternative would be re-flying
###   every bird to change a weight that is applied at the end.
###
###   EVERY SPECIES IS FLOWN FOR THE COMMUNITY'S WINDOW, the longest viraemic
###   window among them, because adding six species on day 5 needs a day-5
###   surface for each. The per-species FIGURES still show only that species'
###   own days, which is 06's rule - a panel of a day the epidemiology does not
###   grant is a panel of zeros. In community cases 1-2 every species flies on
###   every day (a bird goes on flying after it stops being infectious); in
###   3-4 the weight f(s,d) is 0 outside its own window, so it drops out of the
###   sum exactly then. Both are 07's behaviour.
###
###   WHAT IS NOT HERE, and why. 06's variant 3 ("kernel + viraemia", no
###   habitat) is NOT one of these cases: Anne Scharf named kernel, kernel+hsm
###   and kernel+hsm+viraemia on 2026-12-29 and that list is the setting
###   `cases` below. 06 still writes all four, so the missing comparison is one
###   `Rscript 06_species_spread.R` away. Nothing else about the chain differs
###   from 06 - the same two convolutions, the same kernels, the same
###   epidemiology, the same normalisation - so a surface this script writes and
###   the matching surface of 06 are the same number, and the fixed colour scale
###   (prob_lims_species) means a panel of each is directly comparable.
###
###   THE CLOSED-FORM CHECKS ARE NOT REPEATED HERE (assistant's default,
###   2026-12-29). They assert properties of the chain, not of a run, and the
###   chain is 06's and side_check_convolution.R's, run on the same functions.
###   Repeating them would slow every run of this script to re-prove something
###   that is already in chain_checks.csv. Run 06 if a check is wanted.
###
###   THE TWO LEVELS OF A DAY (kernel developer, 2026-12-16; the `sl_` fits are
###   a reachability envelope, not a displacement):
###     roost_d = roost_{d-1} (*) K_roost    where it SLEEPS - this carries state
###     reach_d = roost_d     (*) K_move     where it could GET TO that day
###   The next day always starts from the ROOST surface, never from the reach,
###   or the excursion would be compounded day after day: a bird that flies
###   15 km to feed and comes home is recorded as a 15 km step but has not
###   moved. K_roost is the fitted excursion mixed with a point mass of weight
###   `stay_share` at the origin; K_move is the plain excursion. The reach
###   surface is a READ-OUT and a dead end - nothing is ever chained from it -
###   which is exactly why the roost figures Anne Scharf asked for are their own
###   plots: they are the answer to "if day 1 starts in one pixel, where does
###   day 2 start from?".
###
###   WHAT THE NUMBERS MEAN, per cell:
###     cases 1-2      the chance that the (one) bird is in that cell on that
###                    day. Each day's surface sums to 1 over the grid, so this
###                    is "where is it", not "how much virus". Day n is NOT
###                    cumulative: the chain carries the history, the panel
###                    does not.
###     case 3         p_d(x) * P(s) * f(s,d) - the chance the bird is in that
###                    cell on that day AND is infectious that day. Exact (two
###                    facts about one bird), in [0, 1], and it does NOT sum to
###                    1: the missing mass is the chance that nothing infectious
###                    is anywhere. The intensity I(s) is deliberately out of it
###                    - I = AUC excess / D is a viral load and cannot stand in
###                    a probability (2026-12-28) - and the bird-days surface
###                    that carries I is still written beside it.
###     the last panel 1 - prod_d (1 - value_d), the chance the cell was reached
###     ("any day")    on ANY day of the window. It treats the days as
###                    independent, which they are NOT (one bird, one
###                    trajectory), so it is an UPPER bound and is drawn to be
###                    read against the fading per-day panels, not instead of
###                    them (open question 7.20 and 3.16; it is still open
###                    whether this panel stays).
###
###   HOW MANY DAYS: the COMMUNITY's window - the largest ceiling(L + D) among
###   the species of the run, capped at n_days_max = 6 - is how far every
###   species is FLOWN, because the community needs a surface per species per
###   day (see above). Each species' own ceiling(L + D) is how many days its
###   own FIGURES show. All three cases run the same number of days, or they
###   could not be compared. The bird flies from day 1 in every case: the latent period is
###   handled by the WEIGHT, not by holding the bird at the wetland, because a
###   latent bird is travelling and becomes infectious wherever it has got to.
###
###   THE COLOUR SCALE IS SHARED BY EVERY FIGURE; THE MAP WINDOW IS SHARED BY
###   THE FILES THAT ARE COMPARED. The point of splitting the cases into files
###   is to lay them side by side, so they are all on the fixed range
###   prob_lims_species (10^-8 .. 1, 00_kernel_functions.R) - the one 06 and 08
###   use, so a panel here, a panel of 06's sheet and an urban panel of 08 are
###   the same number in the same colour. 07's and this script's COMMUNITY
###   figures have their own range, prob_lims_community (10^-6 .. 1), because a
###   community of several species reaches much higher than one bird does.
###   The window is not one window but three, and each figure says which it is
###   in (settled 2026-12-29, after looking at the first ones):
###     cases 2 and 3, and community cases 2-4   ONE window, so the difference
###                      between those files is a difference and not a re-zoom
###     case 1           ITS OWN, wider: the kernel alone has no land mask and
###                      covers roughly ten times the area over five days, and
###                      forcing the others into that box left them a few
###                      pixels across
###     the URBAN figures  each zoomed to the box holding 99 % of its own case,
###                      as 09 does, because a town panel that shows no town is
###                      useless
###   The two roost figures share a window of their own.
###
###   Input : spillover/data/show_case_setup.csv   THE SPECIES AND THE PIXEL,
###             one row per species: site, lon, lat, cell, week, species,
###             role, note. ONE SET OF FIVE since 2026-12-29 (it briefly held
###             two sets of six, A and B, marked by a `species_set` column;
###             --species-set= is still read for a file that has one).
###             Hand-maintained; made and explained by
###             side_donana_show_case_pixel.R and docs/show_case_donana.md
###           spillover/results/species_names/species_names.csv              (02)
###           spillover/results/epidemiology/wnv_epi_parameters_kernel_species.csv (03)
###           spillover/results/kernels/kernels_ranges.csv                   (04)
###           spillover/results/start_pixels/start_pixels_chosen.csv         (05)
###           spillover/results/start_pixel_species.csv                      (05)
###           spillover/data/kernels/Studies/{Genus_species}/9_distance_fits/
###           spillover/data/hsm_maps/{hsm_set}/{Genus_species}_{MM}.tif
###           spillover/data/europe/Europe.gpkg                   (the map outline)
###           spillover/results/urban/ghsl_smod_{epoch}.tif                 (01)
###           spillover/results/urban/ghsl_pop_{epoch}.tif        (01, optional:
###             without it the exposure panel says so and the column is NA)
###           spillover/data/gazetteer/geonames_cities1000.csv    (01, optional:
###             the NAMES of the built-up patches; without it they fall back to
###             their coordinates)
###           - the last three are the URBAN half only, and only 01 writes them
###   Output: into spillover/results/show_case/{site}__{start tag}/
###           A setup file with a `species_set` column writes instead into
###           show_case_set{X}/, one folder per set (2026-12-29): the tables
###           at the top of a folder are keyed by site and pixel, not by set,
###           so two sets in one folder would share them. The file holds one
###           set of five since 2026-12-29, so the plain folder is what a run
###           uses.
###             {species}/{case}_{roost|reach}_day{d}.tif
###             {species}/{case}_prob_day{d}.tif        case 3 only: p_d * P * f
###             {species}/{case}_cumulative_prob.tif    the "any day" panel
###             {species}/kernel_hsm_viremia_cumulative.tif   sum_d p_d W(s,d),
###               expected infectious BIRD-DAYS, the surface that keeps I(s)
###             {species}/start_day0.tif
###             run_settings.csv       what this folder was made with
###             FIVE FIGURES PER SPECIES, which is the point of this script:
###               {site}__{species}__case1_kernel.png
###               {site}__{species}__case2_kernel_hsm.png
###               {site}__{species}__case3_kernel_hsm_viremia.png
###               {site}__{species}__roost1_kernel.png
###               {site}__{species}__roost2_kernel_hsm.png
###             THE FIGURES SIT IN THE PIXEL'S OWN FOLDER, beside the rasters
###               they were drawn from, and not at the top of show_case/ as
###               06's are. 06 always uses 05's pixel, one per site, so a site
###               name identifies its figures; here the pixel is a setting, and
###               a file named only for the site and the species would be
###               overwritten by the next pixel while its rasters stayed
###               (found by running --lon=/--lat= on 2026-12-29).
###             species_abundance.csv  the abundance of each species, with
###               where its value came from (the delivery, --abundance= or a
###               hand edit). READ BACK on every later run, so an edit sticks
###             community/{case}_prob_day{d}.tif    what the figures colour:
###               1 - prod_s (1 - q_s), and for case 4 (1 - q_s)^A(s)
###             community/{case}_abs_day{d}.tif     sum_s weight(s,d) p_s, the
###               expected infectious bird-days - not a probability, not drawn
###             community/{case}_envelope_day{d}.tif  max_s q_s, the lockstep
###               LOWER bound the independence estimate is read against (4.9)
###             community/{case}_cumulative_prob.tif  the "any day" panel
###             FOUR COMMUNITY FIGURES, one per case:
###               {site}__community__case1_kernel.png
###               {site}__community__case2_kernel_hsm.png
###               {site}__community__case3_kernel_hsm_viremia.png
###               {site}__community__case4_kernel_hsm_viremia_abundance.png
###             FOUR URBAN FIGURES, one per community case:
###               {site}__urban__case1_kernel.png ... __case4_..._abundance.png
###           and into that same folder
###             cache/{site}_outline_{epoch}.gpkg   the town outlines, so a
###               later run draws them without opening a settlement layer
###             cache/{site}__{case}_townprob_{epoch}.gpkg  the polygons of
###               panel E's towns, per case, for the same reason (2026-12-29)
###             show_case_urban_arrival.csv    one row per site, PIXEL, case and
###               day: the settlement zones, the people under it, the distances
###             show_case_urban_first_day.csv  the levels, and whether they stay
###               passed (they need not: see the urban section)
###             show_case_urban_patches.csv    the named built-up patches
###               holding the most, per case and day
###             show_case_species_urban.csv    PER SPECIES (2026-12-29): that
###               species' own surface summed over each class, with its
###               abundance and its P x f beside it - 07's
###               community_species_urban.csv in this folder's shape
###             show_case_species_patch.csv    the same split by town: `z`, one
###               species' surface summed over one built-up patch
###             show_case_patches.csv          what each `pid` is: the town's
###               name, distance, area, people and coordinates
###             show_case_zone_probability.csv what panel C draws, every day
###             show_case_town_probability.csv what panel E draws, every day and
###               town, with p_pop and the conservative p_one beside it
###             show_case_species_stats.csv   one row per site, PIXEL, species, case
###               and day. `start_tag` is in the key for the same reason.
###             show_case_community_stats.csv  one row per site, PIXEL, case and
###               day, with prob_max, the lockstep bound and their ratio
###             show_case_community_contribution.csv  what each species brought
###               to each case and day, with the abundance it was given
###
###   A SEPARATE RESULTS FOLDER from 06's `spread/` (2026-12-29). The rasters
###   this script writes are the same quantities under the same names, so
###   sharing a folder would have the two scripts overwrite each other's files
###   whenever they are run on the same pixel - harmless while they agree, and
###   impossible to untangle the day they do not (one run with --min-p=, one
###   with another --date=). Separate folders also keep `spread_stats.csv`
###   holding 06's four variants and this table holding these three cases, so
###   neither file has to be read with "which script wrote this row?" in mind.
###
###   THE SPECIES AND THE PIXEL COME FROM A FILE, not from this script and not
###   from 05: `spillover/data/show_case_setup.csv`, one row per species, read
###   for whichever site --site= names (Anne Scharf, 2026-12-29). The file is
###   the record of a choice that four other documents refer to, and it is
###   edited by hand; side_donana_show_case_pixel.R re-makes it and explains
###   how the Donana row set was arrived at.
###     FOR DONANA it names six species - the six movement types of the
###     synthetic design matched to real birds - and cell 20403500,
###     -6.337500 / 36.854167, the one 1 km cell of the Ramsar polygon where
###     all six pass the four-source test at once, in each of the four weeks
###     from 2023-07-26. That is NOT 05's Donana pixel, which lies outside the
###     Ramsar polygon and whose week (2023-08-30) is outside those four.
###   THE START PIXEL IS THEREFORE A SETTING HERE, unlike in 06. The file's
###   lon/lat, or --lon= --lat=, disperse from ANY 1 km cell; with neither the
###   script uses the pixel 05 chose for the site, which is what the rest of
###   the chain is built on. The pixel is in the output folder
###   name either way, so two pixels never overwrite each other (the lesson of
###   check_10, which had exactly that bug). WHEN THE PIXEL IS OVERRIDDEN the
###   check that every species is one 05 found at the pixel becomes a WARNING
###   instead of an error: 05's list belongs to 05's pixel, and a hand-picked
###   cell has no list of its own. A species with no abundance or no suitability
###   at the cell you name is then yours to justify.
###
###   THE DATE, AND THE TWO YEARS THAT ARE NOT IT. As in 06: the date picks the
###   suitability MONTH and labels the figures; hsm_set is a set name, not a
###   year of observation; abundance_year is the eBird epoch 05 used, which this
###   script never opens but records, because the species list came from it.
###
###   THE LATITUDE CAVEAT: one kernel matrix is built per species, for the cell
###   size at the START pixel's latitude. On a lat/lon grid cells narrow towards
###   the north, so a surface reaching far north is convolved at a slightly
###   wrong scale (question 6.4). It is written into run_settings.csv.
###
###   Options (all optional):
###     --setup=...           the file the species and the pixel are read from
###                           (default spillover/data/show_case_setup.csv)
###     --species=Ciconia nigra,Sturnus vulgaris   the list, overriding the
###                           file. Any delivery's spelling is accepted
###     --site=Donana         which site's pixel and suitability month to use
###     --species-set=A       WHICH SET of the setup file, for a file that
###                           carries a `species_set` column (none does now).
###                           Ignored when the column is absent or --species=
###                           is given
###     --lon=-6.2208 --lat=36.9042   disperse from THIS cell instead of the
###                           setup file's
###     --date=2023-08-30     the date of the detection: its month picks the
###                           suitability maps, and it labels the figures
###     --hsm-set=2023        which set of suitability maps
###     --hsm-month=8         pin the map month instead of taking it from the date
###     --min-p=1e-12         cells below this are dropped and the surface trimmed
###     --abundance="Ciconia nigra=8,Sturnus vulgaris=0.4"   set the abundance
###                           of the species named; the rest keep theirs. The
###                           values are written into species_abundance.csv
###     --new-abundance       throw that file away and read the index again
###     --no-community        the per-species half only, no community and no
###                           urban arrival (the urban half measures the
###                           community surfaces)
###     --no-urban            community, but skip the urban arrival
###     --no-cumulative       leave the "any day" panel off every figure
###     --no-figure           write the rasters and the tables, not the figures
###     redraw                draw the figures again from the rasters and the
###                           statistics already on disk. It computes nothing
###                           of the per-species chain; THE COMMUNITY IS STILL
###                           SUMMED, because that is how an abundance tweak is
###                           made cheap - no convolution is involved in it
###
### HPC: Not for a list of this size. The cost is the FFT grid, which grows by
###      the kernel half-width every day: a species with a 99.9 % step of tens
###      of km runs in seconds to a few minutes. Check step_q999 in
###      results/kernels/kernels_ranges.csv before adding a long-distance
###      migrant - several hundred km over 5 days is grids of tens of millions
###      of cells - and ask before running a whole community this way (07 is
###      the script for that, and it has an HPC note).
###
### Run from the project folder (E4W/), after 02, 03, 04 and 05 - and after 01,
### which writes the settlement layers the urban half reads (--no-urban without
### them):
###   Rscript spillover/scripts/10_species_show_case_spread.R
###   Rscript spillover/scripts/10_species_show_case_spread.R                  # set A
###   Rscript spillover/scripts/10_species_show_case_spread.R --species-set=B
###   Rscript spillover/scripts/10_species_show_case_spread.R --species="Ciconia nigra"
###   Rscript spillover/scripts/10_species_show_case_spread.R --lon=-6.3 --lat=37.0
###   Rscript spillover/scripts/10_species_show_case_spread.R redraw
###   # tweak one bird and redraw the community, no convolution:
###   Rscript spillover/scripts/10_species_show_case_spread.R redraw \
###           --abundance="Ciconia nigra=8" 

suppressPackageStartupMessages({
  library(terra)
  library(data.table)
  library(ggplot2)
  library(tidyterra)
  library(patchwork)
})

# hsm_dir, hsm_set, abundance_year, n_days_max, grid_template(), read_names(),
# name_key(), name_as(), epi_weights(), write_keyed(): 00_settings.R
# kernel_pair(), kernel_radius(), conv_day_kernel(), conv_day(), read_fits(),
# parse_pars(), cell_km(), spread_stats(), na_stats(), hdr_polys(),
# scale_fill_prob(), prob_fill_name(), prob_lims_species: 00_kernel_functions.R
source(file.path("spillover", "scripts", "00_settings.R"))
source(file.path("spillover", "scripts", "00_kernel_functions.R"))
# the urban half is 09's, function for function: urban_context(), on_window(),
# urban_row(), first_day_table(), patch_rows(), name_patches(), urban_outline(),
# urban_panel(), zone_curve(), patch_bars(), urban_levels
source(file.path("spillover", "scripts", "00_urban_functions.R"))

#-------------------------------------------------------------------------------
# Settings of this script
#-------------------------------------------------------------------------------

pix_dir     <- file.path("spillover", "results", "start_pixels")
ranges_file <- file.path("spillover", "results", "kernels", "kernels_ranges.csv")
eu_file     <- file.path("spillover", "data", "europe", "Europe.gpkg")
out_dir     <- file.path("spillover", "results", "show_case")

### >>> WHAT THE SHOW CASE IS, AND WHERE IT IS WRITTEN DOWN <<< #####

# THE SPECIES AND THE PIXEL ARE NOT IN THIS FILE. They are in
#   spillover/data/show_case_setup.csv
# one row per species, with the columns
#   species_set site lon lat cell week species role note
# and 10 reads the rows of `site_name` AND `species_set_name` out of it
# (Anne Scharf, 2026-12-29).
#
# TWO SETS OF SIX SPECIES are in the file for Donana, each with its own pixel
# and week (Anne Scharf, 2026-12-29); --species-set= picks one, and only one
# is ever run:
#   A  "present at Donana" - the recommended bird of each movement type, with
#      a fallback where it is absent from the Ramsar polygon. The default.
#   B  "the movement types, as named" - Gyps fulvus, Gelochelidon nilotica,
#      Turdus merula, Circus aeruginosus, Pernis apivorus, Ardeola ralloides.
#      Pernis apivorus was in it for its movement type although it is at one
#      pixel of the polygon. That ended on 2026-12-30 with the real
#      abundances: a bird that is not there cannot carry a real index, so
#      Calidris canutus took the slot and every species of the set is now at
#      the pixel (see side_donana_show_case_pixel.R).
# The two sets sit at different cells, so their figures land in different
# `site__pixel` folders and neither overwrites the other. A file WITHOUT the
# column is read as it was before the column existed: all its rows are used.
# `role` and `note` are for the reader; this script uses site, lon, lat, week
# and species. It is a hand-maintained file: edit it to change the show case,
# or re-make it with
#   Rscript spillover/scripts/side_donana_show_case_pixel.R
# which is also where the Donana choice is explained and reproduced. The
# reasoning is in docs/show_case_donana.md.
#
# WHY A FILE AND NOT A LINE OF CODE. The list and the cell are a RESULT - the
# six movement types of the synthetic design matched to real birds, and the one
# pixel of the Ramsar polygon where all six are present at once - and a result
# that four other documents refer to should not live in a settings block that
# only this script can see.
#
# ANY DELIVERY'S SPELLING is accepted in the `species` column: the crosswalk of
# 02_species_names.R turns it into the kernel-folder name, so "Larus
# ridibundus" and "Chroicocephalus ridibundus" name the same bird.
#
# EVERYTHING IN THE FILE CAN STILL BE OVERRIDDEN for one run, by --site=,
# --lon= --lat=, --date= and --species=, and --setup= points at another file.
# A site that the file has no rows for falls back to 05's pixel for that site
# and needs --species=, exactly as before this file existed.
setup_file <- file.path("spillover", "data", "show_case_setup.csv")

# WHICH SITE. The rows of the setup file with this name are the show case.
site_name <- "Donana"

# WHICH SET OF SPECIES, when the setup file has a `species_set` column (see
# above). Empty means "whatever the file has", which is also what happens
# when the column is absent - and since 2026-12-29 it is absent: the file
# holds one set of five.
species_set_name <- ""
set_label        <- ""      # filled in when the file does carry the column

# Filled in from the setup file below, after the command line has been read
# (so that --site= decides which rows are taken). NA / empty here means "not
# given": the pixel then falls back to the one 05 chose for the site.
start_lon    <- NA_real_
start_lat    <- NA_real_
setup_week   <- NA_character_
from_setup   <- FALSE        # TRUE once the setup file has filled the two in
species_list <- character(0)
species_role <- character(0)

# HOW ABUNDANT EACH SPECIES IS, for case 4 of the community. Until 2026-12-30
# these were invented - a log-uniform draw from a seed - and case 4 showed what
# reweighting a mixture does without measuring one. They are now THE REAL
# weekly eBird relative index of the run's week, read at the start pixel, the
# same quantity 05 tabulates and 07 weights its variant 5 with. The reading
# happens further down (`read_abundance`), beside the file that records it.
#
# species_abundance.csv in the run's folder IS THE RECORD from then on. To
# change a species, either edit its number there, or pass
#   --abundance="Calidris canutus=8,Turdus merula=0.4"
# which overrides only the species named; --new-abundance deletes the file and
# reads the rasters again. A species that is in the list but not in the file
# (because the list grew) is read and appended, so adding a species never
# changes another's number.

### >>> end of the things to fill in <<< ############################

# THE PER-SPECIES CASES, in the order they are computed, measured and drawn.
# Each is a file of its own; the names are also the raster prefixes, so they
# must not change without the folder being rebuilt. 06's "kernel_viremia"
# (viraemia without habitat) is deliberately not among them - see the header.
cases <- c("kernel", "kernel_hsm", "kernel_hsm_viremia")
# what each file and figure is called, in words
case_label <- c(kernel             = "case 1: kernel only",
                kernel_hsm         = "case 2: kernel + habitat suitability",
                kernel_hsm_viremia = "case 3: kernel + habitat + viraemia")
case_file  <- c(kernel = "case1_kernel", kernel_hsm = "case2_kernel_hsm",
                kernel_hsm_viremia = "case3_kernel_hsm_viremia")

# THE COMMUNITY CASES - the three above over all the species at once, plus a
# FOURTH that adds how many birds of each kind there are (Anne Scharf,
# 2026-12-29). Case 4 is the only one whose species mixture is anything but
# "one bird of each".
comm_cases <- c(cases, "kernel_hsm_viremia_abund")
comm_label <- c(case_label,
                kernel_hsm_viremia_abund =
                  "case 4: kernel + habitat + viraemia + abundance")
comm_file  <- c(case_file,
                kernel_hsm_viremia_abund = "case4_kernel_hsm_viremia_abundance")
# the two ROOST figures, which are a separate pair of files
roost_cases <- c("kernel", "kernel_hsm")
roost_label <- c(kernel     = "roost 1: kernel only",
                 kernel_hsm = "roost 2: kernel + habitat suitability")
roost_file  <- c(kernel = "roost1_kernel", kernel_hsm = "roost2_kernel_hsm")

# The fit to use. sl_max = the MAXIMUM daily distance (the reachability
# envelope), nsd TRUE = migratory steps removed (migration is out of scope,
# 2026-12-15). The same four lines as 06: this script is not the place to
# diverge on the kernel.
sl_var      <- "sl_max"
nsd_filter  <- TRUE
fit_key     <- sprintf("3_active_moves_cleaned_filter_%s_%s",
                       if (nsd_filter) "nsd" else "none", sl_var)
kernel_pick <- "best"          # lowest LOOIC
L_km        <- 50 / 1000       # the fits are truncated below at 50 m

# Where the tail is cut: the 99.9 % quantile of that species' OBSERVED steps, so
# a single absurd draw from a half-Cauchy cannot set the window (question 2.2).
# Mass beyond is renormalised inward, among the moving part of the kernel.
tail_rule   <- "quantile_obs"

# dist_q*  the radius around the START PIXEL holding that share - cells ranked
#          by DISTANCE. "How far could it be?"
# area_q*  the SMALLEST area holding that share - cells ranked by PROBABILITY.
#          "How concentrated is it?"
stat_qs     <- c(0.5, 0.9, 0.95, 0.99)
contour_qs  <- c(0.5, 0.9)           # the rings drawn on every panel

#-------------------------------------------------------------------------------
# Command line

.args <- commandArgs(trailingOnly = TRUE)
.arg  <- function(name, default) {
  hit <- grep(sprintf("^--%s=", name), .args, value = TRUE)
  if (length(hit)) sub(sprintf("^--%s=", name), "", hit[length(hit)]) else default
}
min_p      <- as.numeric(.arg("min-p", "1e-12"))
date_arg   <- .arg("date", NA_character_)
hsm_set    <- .arg("hsm-set", hsm_set)          # overrides 00_settings.R, this run
month_arg  <- suppressWarnings(as.integer(.arg("hsm-month", NA)))
site_name  <- .arg("site", site_name)
setup_file <- .arg("setup", setup_file)
species_set_name <- .arg("species-set", species_set_name)

# THE SETUP FILE, read now that --site= has had its say. It fills the species
# list, the pixel and the date; each of them is overridden by its own option
# just below, so the file is a default and never a wall.
if (file.exists(setup_file)) {
  setup <- fread(setup_file, colClasses = c(week = "character"))
  need  <- c("site", "lon", "lat", "species")
  if (!all(need %in% names(setup)))
    stop(setup_file, " needs the columns ", paste(need, collapse = ", "),
         " (it has: ", paste(names(setup), collapse = ", "), ")")
  s <- setup[site == site_name]
  # WHICH SET, when the file carries more than one for this site. A file
  # without the column is used whole, as before the column existed.
  set_label <- ""
  if ("species_set" %in% names(setup) && nrow(s)) {
    have <- sort(unique(as.character(s$species_set)))
    if (!is.na(species_set_name) && nzchar(species_set_name)) {
      if (!species_set_name %in% have)
        stop(setup_file, " has no species_set '", species_set_name, "' for site '",
             site_name, "' (it has: ", paste(have, collapse = ", "), ")")
      s <- s[as.character(species_set) == species_set_name]
      set_label <- sprintf(" [set %s of %s]", species_set_name,
                           paste(have, collapse = ", "))
    } else if (length(have) > 1L)
      stop(setup_file, " holds the species sets ", paste(have, collapse = ", "),
           " for site '", site_name, "': say which one with --species-set=")
  }
  if (nrow(s)) {
    # one pixel and one week per site, or the file is contradicting itself and
    # the run would silently take the first row's cell for everybody
    if (uniqueN(s[, .(lon, lat)]) > 1L)
      stop(setup_file, " gives site '", site_name, "' more than one pixel: ",
           "every row of a site must carry the same lon/lat")
    if ("week" %in% names(s) && uniqueN(s$week) > 1L)
      stop(setup_file, " gives site '", site_name, "' more than one week")
    from_setup   <- TRUE
    start_lon    <- s$lon[1]
    start_lat    <- s$lat[1]
    species_list <- s$species
    species_role <- if ("role" %in% names(s)) s$role else rep(NA_character_, nrow(s))
    if ("week" %in% names(s) && !is.na(s$week[1]) && nzchar(s$week[1]))
      setup_week <- s$week[1]
    cat(sprintf("%s%s: %d species and the pixel %.6f / %.6f from %s\n",
                site_name, set_label, nrow(s), start_lon, start_lat, setup_file))
  } else
    cat(sprintf("%s has no rows in %s - falling back to 05's pixel; --species= is then needed\n",
                site_name, setup_file))
} else
  cat(sprintf("no %s - falling back to 05's pixel; --species= is then needed\n", setup_file))

if (any(grepl("^--lon=", .args))) from_setup <- FALSE
start_lon  <- suppressWarnings(as.numeric(.arg("lon", start_lon)))
start_lat  <- suppressWarnings(as.numeric(.arg("lat", start_lat)))
sp_arg     <- .arg("species", NA_character_)
abund_arg  <- .arg("abundance", NA_character_)
new_abund  <- "--new-abundance" %in% .args
make_fig   <- !"--no-figure" %in% .args
draw_cum   <- !"--no-cumulative" %in% .args
no_comm    <- "--no-community" %in% .args
no_urban   <- "--no-urban" %in% .args
redraw     <- "redraw" %in% .args
sp_override <- !is.na(sp_arg)
if (sp_override) {
  species_list <- trimws(strsplit(sp_arg, ",")[[1]])
  species_role <- rep(NA_character_, length(species_list))   # the roles were the file's
}
if (!is.na(date_arg)) {
  date_arg <- as.Date(date_arg)
  if (is.na(date_arg)) stop("--date= must be YYYY-MM-DD")
}
if (!is.na(month_arg) && (month_arg < 1L || month_arg > 12L))
  stop("--hsm-month= must be a month 1-12")
if (is.na(start_lon) != is.na(start_lat))
  stop("give both --lon= and --lat=, or neither (then 05's pixel is used)")
if (!length(species_list))
  stop("no species for site '", site_name, "': add rows for it to ", setup_file,
       ", or pass --species=")
# the limit is a readability one, not a technical one: six species are thirty
# figures (Anne Scharf, 2026-12-29). It warns rather than stops, because
# nothing breaks at seven.
if (length(species_list) > 6)
  warning(length(species_list), " species: this script was asked for at most six",
          " (it writes five figures per species)")

# ONE RESULT FOLDER PER SPECIES SET (Anne Scharf, 2026-12-29), for a setup
# file that marks sets: set X writes into results/show_case_setX/. A run that
# took no set from the file - --species=, or a file without the column, which
# is the case since the show case became one set of five - keeps the plain
# results/show_case/.
#
# WHY NOT ONE FOLDER WITH TWO PIXEL SUBFOLDERS, which is what the pixel in the
# folder name would already give: the tables at the TOP of the folder
# (show_case_species_stats.csv and the five others) are keyed by site, pixel,
# species and case, so the two sets would sit in one table with nothing but
# the start tag to tell them apart, and `cache/` would hold one site's town
# outline for both. The sets are two different show cases - different birds,
# different pixel, different week - and are kept apart whole.
show_case_set <- if (from_setup && nzchar(set_label)) species_set_name else ""
if (nzchar(show_case_set))
  out_dir <- paste0(out_dir, "_set", gsub("[^A-Za-z0-9]+", "", show_case_set))

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
tag       <- function(x) gsub("[^A-Za-z0-9]+", "_", x)
start_tag <- function(xy) sprintf("p%+d_%+d", round(xy[1] * 1e4), round(xy[2] * 1e4))

#-------------------------------------------------------------------------------
# What 05 decided: the pixel, the week, and which species are there
#-------------------------------------------------------------------------------

chosen_file <- file.path(pix_dir, "start_pixels_chosen.csv")
sp_file     <- file.path(pix_dir, "start_pixel_species.csv")
if (!file.exists(chosen_file) || !file.exists(sp_file))
  stop("05_start_pixels.R has not been run: ", chosen_file, " is missing")
chosen  <- fread(chosen_file, colClasses = c(week = "character"))
at_site <- fread(sp_file,     colClasses = c(week = "character"))
nm_tab  <- read_names()   # the name crosswalk; 00_settings.R stops if 02 has not run

if (!site_name %in% chosen$site)
  stop("05 has no pixel for site '", site_name, "' (it has: ",
       paste(chosen$site, collapse = ", "), ")")
row_site <- chosen[site == site_name][1]
own_pixel <- is.na(start_lon)          # TRUE: 05's pixel, FALSE: one given by hand
if (own_pixel) { start_lon <- row_site$lon; start_lat <- row_site$lat }

# every species must be one 05 found AT THAT PIXEL: a species that is not there
# has no abundance, or no suitability, and must not be dispersed from it. With a
# hand-picked pixel 05's list does not apply, so the test becomes a warning.
key <- name_key(x = species_list, names_tab = nm_tab)
if (any(is.na(key)))
  stop("these names are in no delivery (see species_names.csv): ",
       paste(species_list[is.na(key)], collapse = ", "))
species <- unname(name_as(x = species_list, source = "kernels", names_tab = nm_tab))
if (any(is.na(species)))
  stop("these species have no dispersal kernel: ",
       paste(species_list[is.na(species)], collapse = ", "))
miss <- setdiff(species, at_site[site == site_name, species])
if (length(miss)) {
  msg <- paste0("at ", site_name, " these species are not in 05's list for its pixel: ",
                paste(miss, collapse = ", "),
                "\n  (start_pixel_species.csv says which species are)")
  if (own_pixel) stop(msg) else
    warning(msg, "\n  the pixel was given by hand (", setup_file, " or --lon=/--lat=),",
            " so this is a warning: 05's list belongs to 05's pixel, and the cell",
            " you named has none. Whether these species are AT that cell is then",
            " the setup file's business - side_donana_show_case_pixel.R is what",
            " checks it for Donana.")
}
if (anyDuplicated(species)) {
  warning("the same species is listed twice (after name resolution): ",
          paste(unique(species[duplicated(species)]), collapse = ", "))
  species_role <- species_role[!duplicated(species)]
  species      <- unique(species)
}
if (length(species_role) != length(species)) species_role <- rep(NA_character_, length(species))

# THE WEEK, which is only a label and a default date here. The setup file's
# week is not a free-standing fact: it is "the week in which THESE species were
# found at THAT pixel". So it is used only while both of them are still the
# file's. Override the pixel with --lon=/--lat=, or the list with --species=,
# and the sentence is no longer true of the run, so the week falls back to the
# one 05 chose for the site - which is what the script used before the setup
# file existed (2026-12-29).
#
# WITHOUT THIS the two halves disagreed in a way that showed up in print: a run
# given a pixel and a list on the command line kept the file's week, and the
# check below then warned that "--date= is outside the week the species were
# selected on", naming a week that belonged to neither the pixel nor the
# species of that run. The same stale week also chose the suitability MONTH,
# so the run was built from another month's maps than the date it printed.
week_is_setups <- !is.na(setup_week) && from_setup && !sp_override
run_week <- if (week_is_setups) setup_week else row_site$week
if (!is.na(setup_week) && !week_is_setups)
  message("  the setup file's week (", setup_week, ") does not apply to this run: ",
          if (!from_setup) "the pixel was given by hand" else NULL,
          if (!from_setup && sp_override) " and " else NULL,
          if (sp_override) "the species were given with --species=" else NULL,
          ". Using 05's week for ", site_name, " (", row_site$week, ") instead; ",
          "--date= sets it explicitly.")

todo <- data.table(site = site_name, species = species, role = species_role,
                   lon = start_lon, lat = start_lat,
                   week = run_week)
todo[, species_ebird_2024 := unname(nm_tab$species_ebird_2024[
       match(name_key(x = species, names_tab = nm_tab), nm_tab$code)])]

# The date of the run. Default: the start of the week the setup file names for
# this site, or - if it names none - the week 05 chose. --date= replaces it, and
# the MONTH of the suitability maps follows the date unless --hsm-month= pins it.
todo[, date := if (is.na(date_arg)) as.Date(week) else date_arg]
todo[, month := if (!is.na(month_arg)) month_arg else as.integer(format(date, "%m"))]
if (!is.na(date_arg)) {
  # THE SPECIES LIST BELONGS TO ONE WEEK's abundance, whether 05 chose it or the
  # setup file names it. A date outside that week does not make the run wrong,
  # but the list is then no longer the list that week's data supports, and that
  # must not pass silently.
  off <- as.integer(difftime(as.Date(paste0("2000-", format(todo$date[1], "%m-%d"))),
                             as.Date(paste0("2000-", substr(todo$week[1], 6, 10))),
                             units = "days"))
  if (!off %in% 0:6)
    warning("--date=", format(date_arg), " is outside the week the species were ",
            "selected on (", todo$week[1], ", from ",
            if (week_is_setups) setup_file else "05", "): the suitability ",
            "month is now ", todo$month[1], ". Re-run 05, or ",
            "side_donana_show_case_pixel.R, for this date if the species should ",
            "follow it.")
}
cat(sprintf("site %s | start pixel %.5f, %.5f (%s)\n", site_name, start_lon, start_lat,
            if (own_pixel) "05's choice" else
            if (from_setup) setup_file else "given with --lon=/--lat="))
cat(sprintf("date: %s | suitability: set %s, month %02d | abundance epoch of 05: %s\n",
            format(todo$date[1]), hsm_set, todo$month[1], abundance_year))
cat("species (", nrow(todo), "): ",
    paste(todo$species_ebird_2024, collapse = ", "), "\n", sep = "")

#-------------------------------------------------------------------------------
# What each species brings: the fit, the roost fidelity, the tail cut, the
# viraemic window

fits <- read_fits(species = species, kernel_dir = kernel_dir, fit_key = fit_key,
                  pick = kernel_pick)
miss <- setdiff(species, fits$species)
if (length(miss)) stop("no ", fit_key, " fit for: ", paste(miss, collapse = ", "))

if (!file.exists(ranges_file))
  stop("kernel ranges not found: ", ranges_file,
       "\n  (run spillover/scripts/04_kernel_steps.R first)")
rng  <- fread(ranges_file)
need <- c("species", "stay_share", "step_q999", "step_max")
if (!all(need %in% names(rng)))
  stop(ranges_file, " is missing: ", paste(setdiff(need, names(rng)), collapse = ", "))
miss <- setdiff(species, rng$species)
if (length(miss)) stop("no step summary for: ", paste(miss, collapse = ", "))

# The viraemic window and the daily weights come from 03, through epi_weights()
# in 00_settings.R. The formula is NOT repeated here: one implementation, so a
# redelivery changes one place and not three.
#
# EVERY SPECIES IS FLOWN FOR THE COMMUNITY'S WINDOW, not for its own - the rule
# 07 follows, and the community needs it: to add six species on day 5 there
# must be a day-5 surface for each of them. The weight f(s,d) is 0 outside a
# species' own infectious days, so in cases 3 and 4 a species drops out of the
# sum exactly when it stops being infectious, while in cases 1 and 2 - which
# weight every species alike - it goes on flying, because a bird does.
# The per-species FIGURES still show that species' own days only (`nd_own`):
# a panel of a day the epidemiology does not grant is a panel of zeros.
n_days_own  <- epi_days(sp = species)
n_days_comm <- max(n_days_own)
epi_tab <- epi_weights(sp = species,
                       days = setNames(rep(n_days_comm, length(species)), species))
cat(sprintf("\nthe community window is %d days, the longest of the %d species",
            n_days_comm, length(species)),
    "(each is flown that far; its weight is 0 outside its own window)\n")
cat("\nthe viraemic window, per species (03, following details_table.txt):\n")
print(dcast(epi_tab, species + latent_days + infectious_days + n_days ~ day,
            value.var = "weight_prob")[, lapply(.SD, function(x)
              if (is.numeric(x)) round(x, 3) else x)])

#-------------------------------------------------------------------------------
# One species at this pixel
#-------------------------------------------------------------------------------

site_dir <- file.path(out_dir, sprintf("%s__%s", tag(site_name),
                                       start_tag(c(start_lon, start_lat))))
dir.create(site_dir, recursive = TRUE, showWarnings = FALSE)
sp_dir   <- function(i) file.path(site_dir, tag(todo$species[i]))
ras_file <- function(i, case, kind, d)
  file.path(sp_dir(i), sprintf("%s_%s_day%d.tif", case, kind, d))
# the cumulative PROBABILITY, 1 - prod_d (1 - value_d): the "any day" panel
cum_prob_file <- function(i, case)
  file.path(sp_dir(i), sprintf("%s_cumulative_prob.tif", case))
# case 3 only: sum_d p_d W(s,d), expected infectious BIRD-DAYS, the surface that
# keeps the intensity I(s). Written, never drawn - it is not a probability.
cum_days_file <- function(i, case)
  file.path(sp_dir(i), sprintf("%s_cumulative.tif", case))

#-------------------------------------------------------------------------------
# HOW MANY BIRDS OF EACH KIND: the REAL weekly eBird index at the start pixel
#-------------------------------------------------------------------------------
# CHANGED 2026-12-30 (Anne Scharf: "instead of inventing them, use the real
# ones"). Until today these were drawn log-uniformly, and community case 4
# demonstrated what reweighting a mixture does without measuring any mixture.
# They are now READ from the same delivery 05 and 07 read - the weekly eBird
# relative index of the chosen week - at the start pixel itself, so case 4 is
# the real mixture of the set at that cell in that week.
#
# WHAT THAT COST THE SPECIES SET, and why it is in the other script: a real
# index can be zero, and a species with A(s) = 0 contributes nothing, so every
# species of the set now has to be AT the pixel. Pernis apivorus never is at
# Donana - 1 of 1 658 polygon cells, never with the other three - so
# side_donana_show_case_pixel.R replaced it with Calidris canutus and now
# requires all four.
#
# THE FILE IS STILL THE RECORD. species_abundance.csv is read back, so a value
# edited by hand or set with --abundance= survives every later run, and the
# `source` column says where each number came from:
#   the delivery        the weekly index raster, read at the start pixel
#   --abundance=        the species named there, this run and every later one
#                       (it is written back into the file)
#   editing the file    whatever is in the column when the script next reads it
# --new-abundance deletes the file and reads the rasters again.
abund_file <- file.path(site_dir, "species_abundance.csv")

# the two abundance deliveries, named exactly as 05_start_pixels.R names them
abundance_dir <- file.path("spillover", "data", "abundance")
ab_sets <- c(competence = file.path("Competence Species", "Weekly",
                                    sprintf("Geotiff_index_%d_aligned", abundance_year)),
             prevalence = file.path("Prevalenc Species", "Weekly",
                                    sprintf("ebird_index_average_reference_%d", abundance_year)))

abund_raster <- function(name, week, code = NA_character_, group = NA_character_) {
  if (is.na(name)) return(NA_character_)
  tg <- gsub(" ", "_", name)
  f  <- file.path(abundance_dir, ab_sets[["competence"]], tg,
                  sprintf("weekly_index_%s.tif", week))
  if (file.exists(f)) return(f)
  if (!is.na(code)) for (s in if (is.na(group) || group == "") c("Positive", "Negative")
                              else strsplit(group, " | ", fixed = TRUE)[[1]]) {
    g <- file.path(abundance_dir, ab_sets[["prevalence"]], s, tg,
                   sprintf("%s_abundance_median_%s_index_avg.tif", code, week))
    if (file.exists(g)) return(g)
  }
  NA_character_
}

# the index at ONE cell: the abundance layers are 3 km Equal Earth, so the
# start pixel's centre is projected into them exactly as 05 projects it
read_abundance <- function(sp, week, lon, lat) {
  ab_nm <- unname(name_as(x = sp, source = "abundance", names_tab = nm_tab))
  key   <- name_key(x = sp, names_tab = nm_tab)
  cd    <- unname(nm_tab$code[match(key, nm_tab$code)])
  gp    <- unname(nm_tab$prevalence_group[match(key, nm_tab$code)])
  vapply(seq_along(sp), function(i) {
    f <- abund_raster(ab_nm[i], week, cd[i], gp[i])
    if (is.na(f))
      stop("no weekly abundance raster for ", sp[i], " in the week of ", week,
           " - the species cannot be weighted by a real index")
    r  <- rast(f)
    pt <- geom(project(vect(cbind(lon, lat), crs = crs(grid_template())),
                       crs(r)))[, c("x", "y"), drop = FALSE]
    v  <- as.numeric(terra::extract(r, pt)[, 1])
    if (!length(v) || is.na(v)) 0 else v
  }, numeric(1), USE.NAMES = FALSE)
}

if (new_abund && file.exists(abund_file)) {
  file.remove(abund_file)
  message("--new-abundance: ", basename(abund_file), " deleted, reading the ",
          "weekly index again")
}
ab <- if (file.exists(abund_file)) {
  a <- fread(abund_file)
  if (!all(c("species", "abundance") %in% names(a)))
    stop(abund_file, " must have a `species` and an `abundance` column")
  a[, .(species, abundance = as.numeric(abundance),
        source = if ("source" %in% names(a)) source else "read from file")]
} else data.table(species = character(), abundance = numeric(), source = character())

gap <- setdiff(species, ab$species)
if (length(gap))
  ab <- rbindlist(list(ab, data.table(
    species = gap,
    abundance = read_abundance(gap, todo$week[1], start_lon, start_lat),
    source = sprintf("eBird weekly index at the start pixel, week %s, epoch %d",
                     todo$week[1], abundance_year))), use.names = TRUE)

# A REAL ZERO IS AN ERROR HERE, not a quiet weight of nothing: (1 - q)^0 = 1,
# so a species with index 0 would be in every table and in no result. The
# pixel is chosen so that this cannot happen; if it does, the setup and the
# run have drifted apart.
zero <- ab[species %in% gap & abundance <= 0]
if (nrow(zero))
  stop("the weekly index is 0 at the start pixel for: ",
       paste(zero$species, collapse = ", "),
       " - re-run side_donana_show_case_pixel.R, which requires every species ",
       "of the set to be present, or set a value with --abundance=")

# --abundance="Genus species=8,Other species=0.4". The names go through the
# crosswalk like every other name in this script, so any delivery's spelling
# works - and a name that is not in the run is an error, because silently
# ignoring it would leave the figure captioned with a number nobody set.
if (!is.na(abund_arg)) {
  pieces <- trimws(strsplit(abund_arg, ",")[[1]])
  kv <- do.call(rbind, lapply(pieces, function(p) {
    z <- trimws(strsplit(p, "=", fixed = TRUE)[[1]])
    if (length(z) != 2) stop("--abundance= wants Species=number, got: ", p)
    z
  }))
  nm <- unname(name_as(x = kv[, 1], source = "kernels", names_tab = nm_tab))
  bad <- is.na(nm) | !nm %in% species
  if (any(bad))
    stop("--abundance= names a species that is not in this run: ",
         paste(kv[bad, 1], collapse = ", "))
  v <- suppressWarnings(as.numeric(kv[, 2]))
  if (any(is.na(v) | v < 0)) stop("--abundance= wants a number >= 0 for each species")
  for (k in seq_along(nm))
    ab[species == nm[k], `:=`(abundance = v[k], source = "--abundance=")]
}

ab <- ab[species %in% species]          # species no longer in the list drop out
setkey(ab, species)
if (any(!is.finite(ab$abundance)) || any(ab$abundance < 0))
  stop("every abundance must be a finite number >= 0 (see ", abund_file, ")")
ab[, species_ebird_2024 := unname(nm_tab$species_ebird_2024[
     match(name_key(x = species, names_tab = nm_tab), nm_tab$code)])]
fwrite(ab[, .(species, species_ebird_2024, abundance, source)], abund_file)
abund_of <- function(sp) ab[.(sp), abundance]

cat("\nabundance for community case 4 - the REAL weekly eBird index at the ",
    "start pixel\n(edit ", abund_file, " or pass --abundance= to override):\n", sep = "")
print(ab[order(-abundance), .(species_ebird_2024, abundance = round(abundance, 3),
                              source)], row.names = FALSE)

# everything about a species that does not depend on the chain having run
species_case <- function(i) {
  sp  <- todo$species[i]
  ft  <- fits[species == sp]
  xy  <- c(todo$lon[i], todo$lat[i])
  g0  <- grid_template()
  cl  <- cellFromXY(g0, matrix(xy, ncol = 2))
  if (is.na(cl)) stop("the start pixel ", xy[1], ", ", xy[2], " is off the 1 km grid")
  ctr <- as.numeric(xyFromCell(g0, cl))
  ckm <- cell_km(res(g0), ctr[2])
  rad <- kernel_radius(kernel = ft$kernel, p = parse_pars(ft$parameters), L = L_km,
                       dx_km = ckm[["x"]], rule = tail_rule,
                       obs_quantile_km = rng[species == sp, step_q999],
                       obs_max_km      = rng[species == sp, step_max])
  # the suitability map's own spelling. 05's table has it for the species it
  # found at its pixel; for a hand-picked pixel the crosswalk answers instead.
  hnm <- at_site[site == todo$site[i] & species == sp, hsm_name][1]
  if (is.na(hnm)) hnm <- unname(name_as(x = sp, source = "hsm", names_tab = nm_tab))
  if (is.na(hnm)) stop("no suitability map name for ", sp, " (02's crosswalk)")
  list(sp = sp, site = todo$site[i], ft = ft, pars = parse_pars(ft$parameters),
       stay = rng[species == sp, stay_share], radius_km = rad,
       xy = xy, centre = ctr, cell = cl, grid = g0, dx = ckm[["x"]], dy = ckm[["y"]],
       # nd is the COMMUNITY's window, which every species is flown for; nd_own
       # is this species' own viraemic window, which its figures show
       nd  = epi_tab[species == sp, n_days[1]],
       nd_own = unname(n_days_own[sp]),
       abundance = abund_of(sp),
       # w_d = P I f, the bird-days weight; w_p = P f, the PROBABILITY weight
       # the figures are drawn with (2026-12-28). See 00_settings.R.
       w_d = epi_tab[species == sp][order(day), weight],
       w_p = epi_tab[species == sp][order(day), weight_prob],
       hsm_name = hnm,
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
  # cell this is almost 1, and the roost figures then look static even though
  # the bird relocates every night - the grid cannot show it.
  same_cell <- if (cs$stay >= 1) 1 else
    K$roost[(nrow(K$roost) + 1) / 2, (ncol(K$roost) + 1) / 2]
  cat(sprintf("\n%s @ %s: %s kernel, tail %.0f km (%d x %d cells), stay %.2f,",
              cs$sp, cs$site, cs$ft$kernel, cs$radius_km,
              nrow(K$roost), ncol(K$roost), cs$stay))
  cat(sprintf(" roost stays in its cell %.2f, %d days\n", same_cell, cs$nd))

  hsm_f <- file.path(hsm_dir, hsm_set,
                     sprintf("%s_%02d.tif", gsub(" ", "_", cs$hsm_name), cs$month))
  if (!file.exists(hsm_f)) stop("no suitability map: ", hsm_f)
  hsm <- rast(hsm_f)

  stats <- list()
  # the day surfaces of each case, kept to build the "any day" layer at the end.
  # Each is given its full length up front, so a day a case failed on is a NULL
  # ELEMENT and not a short list: drawn[[case]][[d]] must answer NULL rather
  # than "subscript out of bounds" when the habitat read-out dies on day 1.
  drawn <- setNames(lapply(cases, function(z) vector("list", cs$nd)), cases)
  R_k <- W0; R_h <- W0
  for (d in seq_len(cs$nd)) {
    t0 <- Sys.time()

    #--- case 1: the kernel alone ---------------------------------------------
    ro <- conv_day_kernel(W = R_k, K = K$roost, min_prob = min_p)
    if (is.null(ro)) { warning("roost surface vanished: ", cs$sp, " day ", d); break }
    R_k <- ro$W; names(R_k) <- sprintf("roost_day%d", d)
    re <- conv_day_kernel(W = R_k, K = K$move, min_prob = min_p)
    if (is.null(re)) { warning("reach surface vanished: ", cs$sp, " day ", d); break }
    names(re$W) <- sprintf("day%d", d)
    writeRaster(R_k,  ras_file(i, "kernel", "roost", d), overwrite = TRUE)
    writeRaster(re$W, ras_file(i, "kernel", "reach", d), overwrite = TRUE)
    drawn$kernel[[d]] <- re$W

    #--- case 2: suitability chooses among the reachable cells ----------------
    # BOTH STEPS ARE WEIGHTED (Anne Scharf, 2026-12-27, answering question 7.3):
    # the reach surface means "where the bird could have been during that day",
    # and a daytime position is habitat-selected too. The move step is a READ-OUT
    # and is never chained, so after d days suitability has been applied d times
    # by the roost chain plus one by this day's read-out - not 2d.
    oh <- conv_day(W = R_h, K = K$roost, hsm = hsm, min_prob = min_p, weight = TRUE)
    eh <- if (is.null(oh)) NULL else
      conv_day(W = oh$W, K = K$move, hsm = hsm, min_prob = min_p, weight = TRUE)
    # THE ROOST ADVANCES WHENEVER THE ROOST STEP SUCCEEDED, even if the read-out
    # did not: the read-out is a dead end, and holding R_h back because of it
    # would convolve day d+1 from day d-1's roost while the labels keep counting
    # up - the habitat chain would silently run a day behind (06, 2026-12-27).
    if (!is.null(oh)) {
      R_h <- oh$W; names(R_h) <- sprintf("roost_day%d", d)
      writeRaster(R_h, ras_file(i, "kernel_hsm", "roost", d), overwrite = TRUE)
    }
    if (!is.null(eh)) {
      names(eh$W) <- sprintf("day%d", d)
      writeRaster(eh$W, ras_file(i, "kernel_hsm", "reach", d), overwrite = TRUE)
      drawn$kernel_hsm[[d]] <- eh$W
    } else warning(if (is.null(oh)) "the habitat roost step failed on day "
                   else "the habitat read-out failed on day ", d, " for ",
                   cs$sp, " at ", cs$site,
                   if (is.null(oh)) "" else " - the roost chain carries on")

    #--- case 3: the habitat day under the epidemiology of that day -----------
    # Two files, as 06 writes them. The PROBABILITY one (p_d * P * f) is what
    # the figure colours; the bird-days one (p_d * P * I * f) keeps the
    # intensity I(s) and is written beside it. They differ by the constant I.
    if (!is.null(eh)) {
      vp <- eh$W * cs$w_p[d]
      writeRaster(vp, ras_file(i, "kernel_hsm_viremia", "prob", d), overwrite = TRUE)
      writeRaster(eh$W * cs$w_d[d], ras_file(i, "kernel_hsm_viremia", "reach", d),
                  overwrite = TRUE)
      drawn$kernel_hsm_viremia[[d]] <- vp
    }

    #--- the measurements, one row per case ------------------------------------
    # the roost columns follow THAT case's own chain: cases 1 rides the
    # kernel-only roost, cases 2 and 3 the habitat roost. Writing case 1's roost
    # into the habitat rows made the columns byte-identical across variants in
    # 06 until 2026-12-27 and invited the reading that habitat costs the same
    # mass - it does not.
    rst_k <- spread_stats(W = R_k, centre_xy = cs$centre, qs = stat_qs)
    rst_h <- if (is.null(oh)) NULL else
      spread_stats(W = R_h, centre_xy = cs$centre, qs = stat_qs)
    for (cse in cases) {
      hab <- grepl("hsm", cse)
      W   <- drawn[[cse]][[d]]
      if (is.null(W)) next
      rst <- if (hab) rst_h else rst_k
      if (is.null(rst)) rst <- na_stats(qs = stat_qs)
      sx  <- spread_stats(W = W, centre_xy = cs$centre, qs = stat_qs)
      if (is.null(sx)) sx <- na_stats(qs = stat_qs)
      stats[[length(stats) + 1]] <- data.table(
        site = cs$site, species = cs$sp, species_ebird_2024 = cs$ebird,
        case = cse, day = d, as.data.table(sx),
        roost_q50_km = rst$dist_q50_km, roost_q90_km = rst$dist_q90_km,
        roost_q99_km = rst$dist_q99_km, roost_cells = rst$n_cells,
        # the weight the MAPS are drawn with (P f), and the bird-days one (P I f)
        epi_weight_prob = if (grepl("viremia", cse)) cs$w_p[d] else NA_real_,
        epi_weight      = if (grepl("viremia", cse)) cs$w_d[d] else NA_real_,
        # THE PLACES PROBABILITY LEAVES THE MODEL, for THIS case's own chain:
        # the kernel window, the min_p floor, and - habitat only - origins with
        # no suitable reachable cell at all. mass_redistributed_day is mass
        # MOVED (off the maps' extent, or onto a cell with no suitability
        # value) and handed back to the reachable suitable cells: not a loss,
        # the day's surface still sums to 1 (06, corrected 2026-12-28).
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
        mass_off_map  = if (hab) (if (is.null(eh)) NA_real_ else eh$mass_off_map)
                        else re$mass_off_map,
        mass_no_suit  = if (hab) (if (is.null(eh)) NA_real_ else eh$mass_no_suit)
                        else re$mass_no_suit,
        mass_redistributed_day = if (hab) (if (is.null(eh)) NA_real_
                                           else eh$mass_redistributed_day)
                        else re$mass_redistributed_day,
        mass_kept_day = if (hab) (if (is.null(eh)) NA_real_ else eh$mass_kept_day)
                        else re$mass_kept_day,
        mean_reachable_suit = if (hab && !is.null(oh)) oh$mean_reachable_suit else NA_real_,
        # the species' OWN viraemic window, and whether this day is inside it.
        # Every species is flown for the community's window, so a row with
        # in_own_window FALSE is a day the bird flies but cannot infect: the
        # per-species figures leave it out, the community's cases 1-2 keep it.
        n_days_own = cs$nd_own, in_own_window = d <= cs$nd_own,
        abundance = cs$abundance,       # real index; community case 4 only
        kernel = cs$ft$kernel, stay_share = cs$stay, roost_same_cell = same_cell,
        tail_cut_km = cs$radius_km, dx_km = cs$dx, dy_km = cs$dy,
        # THE PIXEL IS PART OF THE KEY, because here it is a SETTING. Without
        # this column write_keyed() matches rows on site/species/case alone, so
        # a run from a second pixel REPLACES the first pixel's rows while the
        # first pixel's rasters sit on disk beside them - found by running
        # --lon=/--lat= on 2026-12-29, and the same bug 06's folder names were
        # built to avoid (check_10).
        start_tag = start_tag(c(cs$xy[1], cs$xy[2])),
        lon = cs$xy[1], lat = cs$xy[2], pixel_from = if (own_pixel) "05" else "given",
        date = format(cs$date), week_from_05 = cs$week,
        hsm_set = hsm_set, hsm_month = cs$month,
        grid = paste(dim(W)[1:2], collapse = "x"),
        seconds = round(as.numeric(difftime(Sys.time(), t0, units = "secs")), 1))
    }
    st_now <- rbindlist(stats)
    cat(sprintf("  day %d: reach q90 %7.1f km | +hsm %7.1f km | roost q90 %7.1f km | grid %s (%.0f s)\n",
                d, st_now[case == "kernel" & day == d, dist_q90_km],
                { z <- st_now[case == "kernel_hsm" & day == d, dist_q90_km]
                  if (length(z)) z else NA_real_ },
                rst_k$dist_q90_km, paste(dim(re$W)[1:2], collapse = "x"),
                as.numeric(difftime(Sys.time(), t0, units = "secs"))))
  }
  if (!length(stats)) { rm(K); gc(verbose = FALSE); return(NULL) }

  #--- the "any day" layers, on the union grid --------------------------------
  # the days share an origin and a resolution, so extending is exact and not a
  # resample.
  on_union <- function(rs_l) {
    e <- ext(rs_l[[1]]); for (r in rs_l) e <- union(e, ext(r))
    lapply(rs_l, function(r) { x <- extend(r, e); x[is.na(x)] <- 0; x })
  }
  for (cse in cases) {
    # OVER THE SPECIES' OWN WINDOW, not the community's. The extra days exist
    # only so the community can add six species on its last day; folding them
    # into this species' "any day" layer would make it disagree with the figure
    # beside it, and with 06, which knows nothing of a community window.
    have <- which(!vapply(drawn[[cse]], is.null, TRUE))
    have <- have[have <= cs$nd_own]
    if (!length(have)) next
    u <- on_union(drawn[[cse]][have])
    # 1 - prod_d (1 - value_d). The day surfaces of case 3 are ALREADY weighted
    # by P f, so no weight is applied here - that is the difference from 06,
    # which keeps its unweighted reach surfaces and multiplies at this point.
    acc <- 1 - u[[1]]
    for (k in seq_along(u)[-1]) acc <- acc * (1 - u[[k]])
    acc <- 1 - acc
    acc[acc <= 0] <- NA
    names(acc) <- sprintf("%s_cumulative_prob", cse)
    writeRaster(acc, cum_prob_file(i, cse), overwrite = TRUE)

    # case 3 also gets the BIRD-DAYS sum, sum_d p_d W(s,d), which keeps I(s).
    # It is not a probability and is never drawn; it is here because 08 and the
    # force-of-infection reading need it, and because 06 writes it.
    if (grepl("viremia", cse)) {
      # u holds p_d * w_p[d]; dividing by w_p and multiplying by w_d would
      # divide by zero on a day outside the window, so the sum is rebuilt from
      # the ratio w_d/w_p = I(s), a constant of the species.
      intensity <- epi_tab[species == cs$sp, intensity[1]]
      accd <- u[[1]] * intensity
      for (k in seq_along(u)[-1]) accd <- accd + u[[k]] * intensity
      names(accd) <- sprintf("%s_cumulative", cse)
      writeRaster(accd, cum_days_file(i, cse), overwrite = TRUE)
    }
  }

  rm(K); gc(verbose = FALSE)
  rbindlist(stats)
}

#-------------------------------------------------------------------------------
# Figures - FIVE PER SPECIES, one per case
#-------------------------------------------------------------------------------
# Everything here reads from DISK, never from what run_one() happens to still
# hold in memory, so `redraw` can rebuild a figure a run died on without
# computing anything again.

eu <- if (file.exists(eu_file)) vect(eu_file) else NULL

# The tracking data, and therefore this run's folder, is filed under an older
# name for a few species. The figure says so rather than leaving a reader to
# wonder why the folder and the title disagree.
other_name <- function(cs, lead = "\n", trail = "") {
  if (identical(cs$ebird, cs$sp)) "" else
    sprintf("%stracking data and result folder filed under %s%s", lead, cs$sp, trail)
}

# A subtitle is not wrapped by ggplot: a line wider than the figure is cut off
# at the right edge, and the figure's width is set by how many day panels the
# species has. These two turn the paragraph into lines that fit, keeping the
# line breaks that were written by hand (strwrap() alone would run them
# together into one paragraph).
sub_width <- function(n_panels) max(70, floor(10 * (3.1 * n_panels + 1.6)))
sub_wrap  <- function(x, width) {
  paste(vapply(strsplit(x, "\n", fixed = TRUE)[[1]],
               function(s) paste(strwrap(s, width = width), collapse = "\n"),
               character(1), USE.NAMES = FALSE),
        collapse = "\n")
}

read_day <- function(i, case, kind, d) {
  f <- ras_file(i, case, kind, d)
  if (file.exists(f)) rast(f) else NULL
}

# one panel: the surface in log10, the shared colour scale, the containment
# rings, the land outline, a scale bar, and - on the first panel only - the
# start pixel.
panel <- function(r, title, lims, win, mark_start = FALSE, centre = NULL,
                  fill_name) {
  # EVERY PANEL COVERS THE WHOLE SHARED WINDOW. A day-1 surface is a fraction of
  # the size of a day-4 one, and without this it is drawn as a small coloured
  # box floating in white while its neighbours fill their frames - which reads
  # as a different kind of map rather than as a smaller one. The cells added are
  # NA and take the same grey as every other cell the surface does not reach.
  # The days share an origin and a resolution, so extending is exact.
  r <- crop(extend(r, win), win)
  p <- ggplot() +
    geom_spatraster(data = log10(ifel(r <= 0, NA, r)), maxcell = 2.5e5) +
    scale_fill_prob(lims = lims, name = fill_name)
  pl <- hdr_polys(r, contour_qs)
  for (k in seq_along(pl)) if (!is.null(pl[[k]]))
    p <- p + geom_spatvector(data = pl[[k]], fill = NA, colour = "grey15",
                             linewidth = 0.22, linetype = c("solid", "dashed")[k])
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
    theme_void(base_size = 12) +
    theme(plot.title = element_text(size = 11.5, hjust = 0.5),
          legend.title = element_text(size = 11),
          legend.text = element_text(size = 10),
          legend.key.height = unit(0.75, "cm"),
          legend.key.width = unit(0.4, "cm"))
}

# ONE WINDOW over the files that are meant to be compared, and the FIXED colour
# range (Anne Scharf, 2026-12-27: prob_lims_species is the same pair of numbers
# in every figure 06, 10 and 08 draw, so a colour is a number). Only the window
# comes from the data, and it is the union over all the cases of one species -
# which is the kernel-only one in practice, since habitat only ever narrows the
# surface. Three files drawn in three windows would show that narrowing as three
# identical-looking maps.
common_window <- function(rl) {
  rl <- Filter(Negate(is.null), rl)
  if (!length(rl)) return(NULL)
  win <- ext(rl[[1]]); for (r in rl) win <- union(win, ext(r))
  win
}

# the day panels of ONE case, as one figure
figure_case <- function(i, cs, nd, cse, win) {
  viraemic <- grepl("viremia", cse)
  kind <- if (viraemic) "prob" else "reach"
  rl   <- lapply(seq_len(nd), function(d) read_day(i, cse, kind, d))
  have <- which(!vapply(rl, is.null, TRUE))
  if (!length(have)) return(NULL)
  fill_name <- prob_fill_name(what = if (viraemic) "WNV arriving"
                                     else "the bird being")
  # EVERY TITLE IS TWO LINES, even where the second is empty: wrap_plots gives
  # the panels one row, so a one-line title beside a two-line one pushes its map
  # down by a line and the row stops being a row.
  ps <- lapply(have, function(d)
    # THE DAY IS THE DAY, not the position among the days that survived: a
    # missing day must leave its column empty rather than shift every later
    # panel's title down one (the bug 06 fixed on 2026-12-27).
    panel(rl[[d]],
          if (viraemic)
            sprintf("Day %d\n(P x f = %.3f%s)", d, cs$w_p[d],
                    if (cs$w_p[d] <= 0) ", not yet infectious" else "")
          else sprintf("Day %d\n", d),
          prob_lims_species, win, mark_start = (d == have[1]), centre = cs$centre,
          fill_name = fill_name))
  # THE "ANY DAY" PANEL (question 7.20, --no-cumulative turns it off). The per-day
  # panels colour the chance on day d, so the LAST panel of a row can be fainter
  # than the first - a species' window ends mid-window and a reader scanning left
  # to right sees the virus RETREATING. It is not retreating; the bird has
  # stopped being infectious. This panel is the other reading, which only ever
  # rises. It treats the days as independent draws and they are not (one bird,
  # one trajectory, 3.16), so it is an UPPER bound, drawn to be read AGAINST the
  # fading panels and not instead of them.
  if (draw_cum && file.exists(cum_prob_file(i, cse)))
    ps <- c(ps, list(panel(rast(cum_prob_file(i, cse)),
                           "any day of the window\n(upper bound)",
                           prob_lims_species, win, fill_name = fill_name)))
  wrap_plots(ps, nrow = 1, guides = "collect") +
    plot_annotation(
      # LABELLED WITH THE eBIRD 2024 NAME (decision 2026-12-26), not with the
      # kernel folder's spelling the chain is keyed by. The file names keep the
      # kernel spelling - those are keys, not labels.
      title = sprintf("%s at %s - %s", cs$ebird, cs$site, case_label[[cse]]),
      # WRAPPED, not one long line per sentence: the figure is as wide as its
      # day panels make it, and a subtitle line longer than that is simply cut
      # off at the right edge - which is where the first version of this script
      # lost the end of three of its five lines.
      subtitle = sub_wrap(sprintf(paste0(
        "start: one pixel at %.4f, %.4f (red cross, day 1 only; %s) | %s | ",
        "suitability set %s, month %02d | %s kernel, tail cut %.0f km, ",
        "roost fidelity %.2f, cell %.2f x %.2f km\n%s\n",
        "one column per day, as many days as the viraemia gives this species. ",
        "Day n is where the bird could BE that day, not where it has been up to ",
        "then.\nONE colour bar, on the FIXED range of this chain, so the other ",
        "cases of this species, and 06's and 08's panels, carry the same colours.\n",
        "%s",
        "rings: smallest area holding 50 %% (solid) and 90 %% (dashed) of that ",
        "day.%s"),
        cs$xy[1], cs$xy[2], if (own_pixel) "05's pixel" else "pixel given by hand",
        format(cs$date), hsm_set, cs$month, cs$ft$kernel, cs$radius_km, cs$stay,
        cs$dx, cs$dy,
        switch(cse,
          kernel = paste("the movement kernel alone: NO habitat and NO land mask,",
                         "so probability spreads over sea and outside the species'",
                         "range exactly as the fitted kernel says. The baseline the",
                         "other cases are read against, not a result on its own."),
          kernel_hsm = paste("habitat suitability chooses among the cells the bird",
                             "can reach: each origin spreads its own mass over the",
                             "suitable cells WITHIN ITS OWN REACH. Still the",
                             "probability that the BIRD is there - no epidemiology",
                             "in it."),
          kernel_hsm_viremia = paste("everything the model has: the habitat chain",
                                     "times P(s) x f(s,d), the chance the bird is",
                                     "here on day d AND is infectious that day.",
                                     "Exact, and in [0, 1]. The intensity I(s) is a",
                                     "viral load, not a count, and is kept in the",
                                     "bird-days rasters instead.")),
        if (cse == "kernel")
          paste0("WINDOW: this case has its OWN, wider than the other two - the ",
                 "kernel alone has no land mask. Read the scale bar before ",
                 "comparing it with another file.\n")
        else
          paste0("WINDOW: shared by cases 2 and 3, so the difference between those ",
                 "files is a real difference and not a re-zoom. Case 1 is drawn in a ",
                 "wider window of its own.\n"),
        other_name(cs)), width = sub_width(nd + as.integer(draw_cum))),
      theme = theme(plot.title = element_text(face = "bold", size = 15),
                    plot.subtitle = element_text(size = 10.5, lineheight = 1.2)))
}

# "if day 1 starts in one pixel, where does day 2 start from?" - the roost map,
# not the day map. One figure per chain, which is what was asked for.
figure_roost <- function(i, cs, nd, cse, win) {
  rl   <- lapply(seq_len(nd), function(d) read_day(i, cse, "roost", d))
  have <- which(!vapply(rl, is.null, TRUE))
  if (!length(have)) return(NULL)
  # the roost surfaces carry NO viraemic weight at all, so this is where the
  # BIRD sleeps, and the bar must not say "the virus" (2026-12-28)
  fill_name <- prob_fill_name(what = "the bird being")
  ps <- lapply(have, function(d)
    panel(rl[[d]], sprintf("End of day %d\n", d), prob_lims_species, win,
          mark_start = (d == have[1]), centre = cs$centre, fill_name = fill_name))
  wrap_plots(ps, nrow = 1, guides = "collect") +
    plot_annotation(
      title = sprintf("%s at %s - %s: where each day STARTS from",
                      cs$ebird, cs$site, roost_label[[cse]]),
      subtitle = sub_wrap(paste0(other_name(cs, lead = "", trail = "\n"),
        sprintf(paste0("start: one pixel at %.4f, %.4f (red cross, day 1 only - the ",
                       "pixel is the same on every day) | %s | suitability set %s, ",
                       "month %02d | %s kernel, tail cut %.0f km\n"),
                cs$xy[1], cs$xy[2], format(cs$date), hsm_set, cs$month,
                cs$ft$kernel, cs$radius_km),
        "roost_d = roost_(d-1) (*) K_roost: where the bird sleeps at the end of day ",
        "d, and what day d+1 is convolved from.\n",
        "The day maps of the case figures are reach_d = roost_d (*) K_move - a ",
        "read-out, and a dead end: nothing is ever chained from them.\n",
        if (grepl("hsm", cse))
          "Habitat suitability chooses among the cells the bird can reach, on every night.\n"
        else "The kernel alone: no habitat and no land mask.\n",
        sprintf(paste0("Roost fidelity (stay_share) is %.2f; a roost relocation stays ",
                       "in the same 1 km cell with probability %.2f - the point mass ",
                       "plus the kernel's own centre cell, so the two are different ",
                       "numbers. "), cs$stay, cs$roost_same_cell),
        "A species whose median step is under a cell looks static here while ",
        "relocating every night.\n",
        "rings: smallest area holding 50 % (solid) and 90 % (dashed) of that day."),
        width = sub_width(nd)),
      theme = theme(plot.title = element_text(face = "bold", size = 12),
                    plot.subtitle = element_text(size = 8, lineheight = 1.25)))
}

#-------------------------------------------------------------------------------
# Run
#-------------------------------------------------------------------------------

stats_file <- file.path(out_dir, "show_case_species_stats.csv")

if (redraw) {
  if (!file.exists(stats_file))
    stop("redraw: nothing has been computed yet - run the script once without `redraw`")
  stats <- fread(stats_file, colClasses = c(date = "character",
                                            week_from_05 = "character"))
  cat("redraw: reading ", stats_file, " - nothing is computed\n", sep = "")
  # DOES THIS RUN AGREE WITH THE RASTERS IT IS ABOUT TO LABEL? (2026-12-29)
  #
  # `redraw` draws surfaces it did not make and captions them with the settings
  # of the CURRENT run. If a setting has moved since the folder was computed,
  # the figure then states something the rasters do not support - silently.
  # This happened the day the script was written: the folder was computed with
  # 05's week (month 08), the setup file arrived naming another week, and a
  # redraw relabelled every figure month 07 over month-08 rasters. Nothing in
  # the output said so.
  #
  # run_settings.csv is written only by a computing run, so it is exactly the
  # record needed. The mismatch is a WARNING and not an error: relabelling is
  # sometimes what you want (a corrected date, a renamed set), and a redraw
  # that refuses to draw is worse than one that says what it is doing.
  rs_f <- file.path(site_dir, "run_settings.csv")
  if (file.exists(rs_f)) {
    rs  <- fread(rs_f, colClasses = c(date = "character"))
    now <- list(date = format(todo$date[1]), hsm_set = as.character(hsm_set),
                hsm_month = as.character(todo$month[1]),
                min_p = as.character(min_p),
                species = paste(sort(todo$species), collapse = " | "))
    was <- list(date = as.character(rs$date[1]), hsm_set = as.character(rs$hsm_set[1]),
                hsm_month = as.character(rs$hsm_month[1]),
                min_p = as.character(rs$min_p[1]),
                species = paste(sort(trimws(strsplit(
                  as.character(rs$species[1]), "|", fixed = TRUE)[[1]])),
                  collapse = " | "))
    diff <- names(now)[vapply(names(now), function(k)
      !identical(now[[k]], was[[k]]), TRUE)]
    if (length(diff))
      warning("redraw: this run's settings differ from the ones that COMPUTED ",
              "the rasters in\n  ", site_dir, "\n",
              paste(sprintf("    %-9s computed with %-28s drawing as %s",
                            diff, vapply(diff, function(k) was[[k]], ""),
                            vapply(diff, function(k) now[[k]], "")),
                    collapse = "\n"),
              "\n  The figures will carry THIS run's wording over THOSE rasters.",
              " Re-run without `redraw` if the surfaces should follow the ",
              "settings.", call. = FALSE)
  } else message("  redraw: no run_settings.csv in ", site_dir,
                 " - cannot check that the settings still match the rasters")
} else {
  all_stats <- list()
  for (i in seq_len(nrow(todo))) {
    cs <- species_case(i)
    r  <- run_one(i, cs)
    if (is.null(r)) next
    all_stats[[length(all_stats) + 1]] <- r
  }
  stats <- rbindlist(all_stats, fill = TRUE)
  if (!nrow(stats)) stop("no species could be dispersed from the start pixel")
  # COMPOUND the per-day numbers across the chain (06, question 7.11). Each day's
  # surface is renormalised to 1, so neither is visible in the next day's numbers.
  #   mass_kept_cum           what the chain still accounts for by day d. The only
  #                           leaks are origins with nowhere suitable to go and the
  #                           min_p floor, so this sits at essentially 1; a value
  #                           far below 1 is a real leak and worth looking at.
  #   mass_redistributed_cum  the share moved AT LEAST ONCE - off the maps' extent
  #                           or onto a cell with no suitability value - and handed
  #                           back to the reachable suitable cells. It compounds as
  #                           1 - prod(1 - d), because a bird relocated on day 2 can
  #                           be relocated again on day 3.
  setorder(stats, site, start_tag, species, case, day)
  stats[, mass_kept_cum := cumprod(fifelse(is.finite(mass_kept_day),
                                           mass_kept_day, 1)),
        by = .(site, start_tag, species, case)]
  stats[, mass_redistributed_cum :=
          1 - cumprod(1 - fifelse(is.finite(mass_redistributed_day),
                                  mass_redistributed_day, 0)),
        by = .(site, start_tag, species, case)]
  # a run with --species= updates ITS rows and leaves the others standing
  # (write_keyed(), 00_settings.R): this table is not rewritten whole, so running
  # one species no longer erases the rest of it while their figures stay on disk
  write_keyed(dt = stats, file = stats_file,
              keys = c("site", "start_tag", "species", "case"))

  # what this folder was made with: the pixel can change, and a folder that does
  # not say which pixel it holds is unreadable a week later
  fwrite(data.table(
    script = "10_species_show_case_spread.R", written = format(Sys.time()),
    site = site_name, start_lon = start_lon, start_lat = start_lat,
    # which block of the setup file this run is: "" when the file has no
    # species_set column, or when --species= gave the list by hand
    species_set = show_case_set,
    pixel_from = if (own_pixel) "05_start_pixels.R" else "--lon=/--lat=",
    date = format(todo$date[1]), week = todo$week[1],
    week_source = if (!is.na(setup_week)) setup_file else "05",
    hsm_set = hsm_set, hsm_month = todo$month[1], abundance_year = abundance_year,
    cases = paste(cases, collapse = " | "),
    community_cases = paste(comm_cases, collapse = " | "),
    n_days_community = n_days_comm,
    abundance_source = sprintf(
      "eBird weekly relative index at the start pixel, week %s, epoch %d",
      todo$week[1], abundance_year),
    abundance_caveat = paste("the abundances of community case 4 are the REAL",
                             "weekly index at this pixel (species_abundance.csv",
                             "beside this file); it is a relative index on a",
                             "common scale across species, not a density per",
                             "km2, and --abundance= may have overridden a value"),
    species_ebird_2024 = paste(todo$species_ebird_2024, collapse = " | "),
    species = paste(todo$species, collapse = " | "),
    fit_key = fit_key, kernel_pick = kernel_pick, tail_rule = tail_rule,
    L_km = L_km, min_p = min_p, n_days_max = n_days_max,
    latitude_caveat = paste("one kernel matrix per species, built for the cell",
                            "size at the start pixel's latitude (question 6.4)"),
    cumulative_caveat = paste("the 'any day' panel is 1 - prod(1 - p_d), which",
                              "treats the days as independent; an upper bound,",
                              "tight while the daily values are small")),
    file.path(site_dir, "run_settings.csv"))
}

if (make_fig) {
  for (i in seq_len(nrow(todo))) {
    sti <- stats[site == todo$site[i] & species == todo$species[i] &
                 start_tag == start_tag(c(todo$lon[i], todo$lat[i]))]
    if (!nrow(sti)) next
    cs <- species_case(i)
    cs$roost_same_cell <- sti$roost_same_cell[1]
    # THE SPECIES' OWN WINDOW, not the community's: the chain flew it as far as
    # the longest-infectious species of the six, but a panel of a day this bird
    # is no longer infectious on is a panel of zeros, and 06's rule is one
    # column per day the viraemia grants THIS species. The extra rasters stay
    # on disk - the community needs them.
    nd <- if ("n_days_own" %in% names(sti)) min(max(sti$day), sti$n_days_own[1])
          else max(sti$day)
    # TWO WINDOWS, NOT ONE (2026-12-29, after looking at the first figures).
    # The cases that are read against each other - everything from case 2 on,
    # which is the habitat chain - share ONE window, so the difference between
    # them is a real difference and not a re-zoom. CASE 1 GETS ITS OWN: the
    # kernel alone has no land mask and no range, so over five days it covers
    # ten times the area the habitat chain does, and forcing the others into
    # that box left them a few pixels across - unreadable, which is the one
    # thing a show case must not be. Each figure says which window it is in,
    # and every panel carries a scale bar.
    win_hab <- common_window(unlist(lapply(setdiff(cases, "kernel"), function(cse)
      lapply(seq_len(nd), function(d)
        read_day(i, cse, if (grepl("viremia", cse)) "prob" else "reach", d))),
      recursive = FALSE))
    win_k <- common_window(lapply(seq_len(nd), function(d)
      read_day(i, "kernel", "reach", d)))
    if (is.null(win_hab)) win_hab <- win_k
    win_roost <- common_window(unlist(lapply(roost_cases, function(cse)
      lapply(seq_len(nd), function(d) read_day(i, cse, "roost", d))),
      recursive = FALSE))
    # the width follows the number of day panels, so a species with a longer
    # viraemic window does not come out squeezed
    w_cases <- 3.1 * (nd + as.integer(draw_cum)) + 1.6
    # ONE SPECIES, AND ONE CASE, MUST NOT TAKE THE OTHERS DOWN: the rasters and
    # the statistics are on disk either way, and `redraw` can try it again alone
    for (cse in cases) tryCatch({
      win <- if (cse == "kernel") win_k else win_hab
      g <- if (is.null(win)) NULL else figure_case(i, cs, nd, cse, win)
      if (is.null(g)) next
      f <- file.path(site_dir, sprintf("%s__%s__%s.png", tag(cs$site), tag(cs$sp),
                                       case_file[[cse]]))
      ggsave(f, g, width = w_cases, height = 5.0, dpi = 150, limitsize = FALSE)
      message("  saved: ", f)
    }, error = function(e)
      warning("the ", cse, " figure for ", cs$sp, " at ", cs$site,
              " could not be drawn (", conditionMessage(e),
              ") - its rasters are on disk; try `redraw`"))
    for (cse in roost_cases) tryCatch({
      g <- if (is.null(win_roost)) NULL else figure_roost(i, cs, nd, cse, win_roost)
      if (is.null(g)) next
      f <- file.path(site_dir, sprintf("%s__%s__%s.png", tag(cs$site), tag(cs$sp),
                                       roost_file[[cse]]))
      ggsave(f, g, width = 3.1 * nd + 1.6, height = 5.0, dpi = 150, limitsize = FALSE)
      message("  saved: ", f)
    }, error = function(e)
      warning("the ", cse, " roost figure for ", cs$sp, " at ", cs$site,
              " could not be drawn (", conditionMessage(e),
              ") - its rasters are on disk; try `redraw`"))
    gc(verbose = FALSE)
  }
}

#-------------------------------------------------------------------------------
# THE COMMUNITY of these species, in four cases
#-------------------------------------------------------------------------------
# The same four quantities 07 computes for a whole pixel, over the handful of
# species of this show case, and - like everything else here - ONE FIGURE PER
# CASE (Anne Scharf, 2026-12-29).
#
#   the probability map, what the figures colour
#     cases 1-3  Prob_d(cell) = 1 - prod_s (1 - q_s)
#     case 4     Prob_d(cell) = 1 - prod_s (1 - q_s)^A(s)
#   the absolute surface beside it, which is not a probability
#     C_d(cell) = sum_s weight(s,d) * p_{s,d}(cell)
#
# with q_s = p_{s,d} for cases 1-2 (no epidemiology in them, so this is "is any
# bird of these species here") and q_s = p_{s,d} P(s) f(s,d) for cases 3-4 ("is
# an INFECTIOUS bird here"). The weights of the absolute surface are 1, 1,
# W(s,d) and A(s) W(s,d).
#
# CASE 4 TREATS THE A(s) BIRDS OF A SPECIES AS CONTRIBUTING INDEPENDENTLY,
# (1 - q_s)^A(s) - the rule 07 uses (Anne Scharf, 2026-12-29), so a panel here
# and 07's variant-5 panel are the same kind of number. A(s) is a relative
# index and need not be a whole number; the exponent is defined for any
# non-negative real, and A = 0 removes a species from case 4 alone.
#
# THE INDEPENDENCE ASSUMPTION IS THE WHOLE RISK HERE, and it is open question
# 7.18: 1 - prod(1 - q_s) is the probability if the species move independently,
# which they do not - six birds that share a roost share their fate. It is an
# estimate between two bounds, and the lower one, max_s q_s, is written beside
# every day so the gap can be measured rather than argued about (4.9).
#
# IT IS BUILT FROM THE RASTERS THE PER-SPECIES CHAIN ALREADY WROTE, not from a
# second chain: no convolution happens here. That is what makes a tweak cheap -
# change an abundance, run `redraw`, and only case 4 is rebuilt, in seconds,
# from surfaces that have not changed.

comm_dir  <- file.path(site_dir, "community")
comm_ras  <- function(case, kind, d)
  file.path(comm_dir, sprintf("%s_%s_day%d.tif", case, kind, d))
comm_cum  <- function(case) file.path(comm_dir, sprintf("%s_cumulative_prob.tif", case))
comm_stats_file <- file.path(out_dir, "show_case_community_stats.csv")

# which per-species raster each case adds up, and under which weight
comm_src <- function(case) switch(case,
  kernel                   = list(prob = c("kernel", "reach"),
                                  abs  = c("kernel", "reach")),
  kernel_hsm               = list(prob = c("kernel_hsm", "reach"),
                                  abs  = c("kernel_hsm", "reach")),
  kernel_hsm_viremia       = list(prob = c("kernel_hsm_viremia", "prob"),
                                  abs  = c("kernel_hsm_viremia", "reach")),
  kernel_hsm_viremia_abund = list(prob = c("kernel_hsm_viremia", "prob"),
                                  abs  = c("kernel_hsm_viremia", "reach")))

community_day <- function(case, d) {
  src <- comm_src(case)
  use_abund <- case == "kernel_hsm_viremia_abund"
  fs <- lapply(seq_len(nrow(todo)), function(i)
    list(sp = todo$species[i],
         prob = ras_file(i, src$prob[1], src$prob[2], d),
         abs  = ras_file(i, src$abs[1],  src$abs[2],  d)))
  fs <- Filter(function(z) file.exists(z$prob), fs)
  if (!length(fs)) return(NULL)
  # the union extent first, from the files' METADATA - rast() is lazy, so this
  # opens no values and costs nothing. Building the accumulator once and
  # extending each species into it beats growing it species by species.
  e <- ext(rast(fs[[1]]$prob))
  for (z in fs) { e <- union(e, ext(rast(z$prob)))
                  if (file.exists(z$abs)) e <- union(e, ext(rast(z$abs))) }
  keep1 <- function(r) { r <- extend(r, e); r[is.na(r)] <- 0; r }
  acc_q <- NULL     # prod_s (1 - q_s)^A(s)
  acc_a <- NULL     # sum_s weight(s,d) * p_s
  acc_m <- NULL     # max_s q_s, the comonotone lower bound (4.9, 7.18)
  n_in  <- 0L; contrib <- list()
  for (z in fs) {
    A <- if (use_abund) abund_of(z$sp) else 1
    q <- keep1(rast(z$prob))
    # THE A BIRDS OF A SPECIES CONTRIBUTE INDEPENDENTLY (07's rule): the chance
    # that none of them is here is (1 - q)^A. A is a relative index and need
    # not be a whole number; A = 0 drops the species from this case alone.
    if (A != 1) q <- 1 - (1 - q)^A
    acc_q <- if (is.null(acc_q)) (1 - q) else acc_q * (1 - q)
    acc_m <- if (is.null(acc_m)) q else max(acc_m, q)
    if (file.exists(z$abs)) {
      a <- keep1(rast(z$abs))
      if (use_abund) a <- a * abund_of(z$sp)
      acc_a <- if (is.null(acc_a)) a else acc_a + a
    }
    n_in <- n_in + 1L
    contrib[[length(contrib) + 1]] <- data.table(
      species = z$sp, abundance = abund_of(z$sp),
      q_max = global(q, "max", na.rm = TRUE)[[1]],
      q_sum = global(q, "sum", na.rm = TRUE)[[1]])
    rm(q); gc(verbose = FALSE)
  }
  prob <- 1 - acc_q
  prob[prob <= 0] <- NA
  list(prob = prob, abs = acc_a, envelope = acc_m, n_species = n_in,
       contribution = rbindlist(contrib))
}

if (!no_comm && nrow(todo) > 1) {
  dir.create(comm_dir, recursive = TRUE, showWarnings = FALSE)
  cat("\n--------------------------------------------------------------------\n")
  cat(sprintf("the community of these %d species, %d days, %d cases\n",
              nrow(todo), n_days_comm, length(comm_cases)))
  cstats <- list(); ccontr <- list()
  for (cse in comm_cases) {
    per_day <- vector("list", n_days_comm)
    for (d in seq_len(n_days_comm)) {
      t0 <- Sys.time()
      cd <- community_day(cse, d)
      if (is.null(cd)) { warning("no species surface for ", cse, " day ", d); next }
      writeRaster(cd$prob, comm_ras(cse, "prob", d), overwrite = TRUE)
      if (!is.null(cd$abs))
        writeRaster(cd$abs, comm_ras(cse, "abs", d), overwrite = TRUE)
      writeRaster(cd$envelope, comm_ras(cse, "envelope", d), overwrite = TRUE)
      per_day[[d]] <- cd$prob
      sx <- spread_stats(W = cd$prob, centre_xy = c(start_lon, start_lat), qs = stat_qs)
      if (is.null(sx)) sx <- na_stats(qs = stat_qs)
      # THE TWO SIDES OF THE BRACKET, as 07 reports them: the independence
      # estimate the map colours, and max_s q_s, what it would be if the
      # species moved in lockstep. Their ratio is the size of assumption 7.18.
      pmax_i <- global(cd$prob, "max", na.rm = TRUE)[[1]]
      emax   <- global(cd$envelope, "max", na.rm = TRUE)[[1]]
      cstats[[length(cstats) + 1]] <- data.table(
        site = site_name, start_tag = start_tag(c(start_lon, start_lat)),
        case = cse, day = d, n_species = cd$n_species, as.data.table(sx),
        prob_max = pmax_i, prob_envelope_max = emax,
        bound_ratio_max = if (is.finite(pmax_i) && pmax_i > 0) emax / pmax_i else NA_real_,
        abundance_used = cse == "kernel_hsm_viremia_abund",
        abundance_source = "eBird weekly index at the start pixel: see species_abundance.csv",
        lon = start_lon, lat = start_lat,
        date = format(todo$date[1]), week = todo$week[1],
    week_source = if (!is.na(setup_week)) setup_file else "05",
        hsm_set = hsm_set, hsm_month = todo$month[1],
        n_days_community = n_days_comm,
        seconds = round(as.numeric(difftime(Sys.time(), t0, units = "secs")), 1))
      ccontr[[length(ccontr) + 1]] <- cbind(
        site = site_name, start_tag = start_tag(c(start_lon, start_lat)),
        case = cse, day = d, cd$contribution)
      cat(sprintf("  %-26s day %d: %d species, q90 %7.1f km, max %.3g (%.0f s)\n",
                  cse, d, cd$n_species, sx$dist_q90_km, pmax_i,
                  as.numeric(difftime(Sys.time(), t0, units = "secs"))))
      rm(cd); gc(verbose = FALSE)
    }
    # the "any day" layer of the community, the same upper-bound reading as the
    # per-species one and with the same caveat (3.16): the days are not
    # independent draws
    have <- which(!vapply(per_day, is.null, TRUE))
    if (length(have)) {
      e <- ext(per_day[[have[1]]])
      for (k in have) e <- union(e, ext(per_day[[k]]))
      acc <- NULL
      for (k in have) {
        r <- extend(per_day[[k]], e); r[is.na(r)] <- 0
        acc <- if (is.null(acc)) (1 - r) else acc * (1 - r)
      }
      acc <- 1 - acc; acc[acc <= 0] <- NA
      writeRaster(acc, comm_cum(cse), overwrite = TRUE)
    }
    rm(per_day); gc(verbose = FALSE)
  }
  if (length(cstats)) {
    write_keyed(dt = rbindlist(cstats, fill = TRUE), file = comm_stats_file,
                keys = c("site", "start_tag", "case"))
    write_keyed(dt = rbindlist(ccontr, fill = TRUE),
                file = file.path(out_dir, "show_case_community_contribution.csv"),
                keys = c("site", "start_tag", "case"))
  }
}

# the four community figures, one per case, drawn from the rasters above
if (make_fig && !no_comm && nrow(todo) > 1 && dir.exists(comm_dir)) {
  # ONE window over all four cases, as the per-species figures do, and the
  # COMMUNITY colour range prob_lims_community (10^-6 .. 1) - NOT the species
  # one. A community of several species reaches much higher than one bird
  # does, and a range wide enough for both leaves each of them flat
  # (00_kernel_functions.R, 2026-12-27). So a panel here and a panel of 07 are
  # comparable by colour; a panel here and a per-species panel of this same
  # script are not, and the caption says so.
  comm_win_of <- function(css) common_window(unlist(lapply(css, function(cse)
    lapply(seq_len(n_days_comm), function(d) {
      f <- comm_ras(cse, "prob", d); if (file.exists(f)) rast(f) else NULL
    })), recursive = FALSE))
  # the same two windows as the per-species figures, and for the same reason,
  # only more so: the kernel-only case is the union of every species' unmasked
  # kernel and here that is most of a continent
  wins_hab <- comm_win_of(setdiff(comm_cases, "kernel"))
  wins_k   <- comm_win_of("kernel")
  if (is.null(wins_hab)) wins_hab <- wins_k
  for (cse in comm_cases) tryCatch({
    wins <- if (cse == "kernel") wins_k else wins_hab
    if (is.null(wins)) break
    rl   <- lapply(seq_len(n_days_comm), function(d) {
      f <- comm_ras(cse, "prob", d); if (file.exists(f)) rast(f) else NULL })
    have <- which(!vapply(rl, is.null, TRUE))
    if (!length(have)) next
    viraemic  <- grepl("viremia", cse)
    fill_name <- prob_fill_name(what = if (viraemic) "WNV arriving"
                                       else "any of these birds being")
    ps <- lapply(have, function(d)
      panel(rl[[d]], sprintf("Day %d\n", d), prob_lims_community, wins,
            mark_start = (d == have[1]), centre = c(start_lon, start_lat),
            fill_name = fill_name))
    if (draw_cum && file.exists(comm_cum(cse)))
      ps <- c(ps, list(panel(rast(comm_cum(cse)), "any day of the window\n(upper bound)",
                             prob_lims_community, wins, fill_name = fill_name)))
    g <- wrap_plots(ps, nrow = 1, guides = "collect") +
      plot_annotation(
        title = sprintf("The community of %d species at %s - %s",
                        nrow(todo), site_name, comm_label[[cse]]),
        subtitle = sub_wrap(paste0(
          sprintf(paste0("start: one pixel at %.4f, %.4f (red cross, day 1 only; %s) | ",
                         "%s | suitability set %s, month %02d | %d days, the longest ",
                         "viraemic window of these species\n"),
                  start_lon, start_lat,
                  if (own_pixel) "05's pixel" else "pixel given by hand",
                  format(todo$date[1]), hsm_set, todo$month[1], n_days_comm),
          sprintf("species: %s\n", paste(todo$species_ebird_2024, collapse = ", ")),
          if (cse == "kernel_hsm_viremia_abund")
            paste0("the real weekly eBird index at this pixel: ",
                   paste(sprintf("%s %.2f", ab$species_ebird_2024,
                                 ab$abundance), collapse = ", "),
                   ". Each of a species' A birds contributes independently, so a ",
                   "cell's chance is 1 - prod_s (1 - q_s)^A(s).\n")
          else if (viraemic)
            paste0("1 - prod_s (1 - q_s), q_s = p_s x P(s) x f(s,d): the chance that ",
                   "at least one INFECTIOUS bird of these species is in the cell that ",
                   "day. One bird of each kind - abundance is case 4.\n")
          else
            paste0("1 - prod_s (1 - p_s): the chance that at least one bird of these ",
                   "species is in the cell that day. No epidemiology in it, so this ",
                   "is the BIRDS, not the virus. One bird of each kind.\n"),
          "The product assumes the species move INDEPENDENTLY, which they do not ",
          "(open question 7.18). It is an estimate between bounds: max_s q_s, what ",
          "it would be in lockstep, is written beside every day as ",
          "envelope_*.tif, and bound_ratio_max in the statistics says how far ",
          "apart they are.\n",
          "COMMUNITY COLOUR RANGE (10^-6 .. 1), the one 07 uses - NOT the range of ",
          "this script's per-species figures (10^-8 .. 1). A panel here and a panel ",
          "of 07 are the same colours; a panel here and a per-species panel are not.\n",
          if (cse == "kernel")
            paste0("WINDOW: this case has its OWN, much wider than the other three - ",
                   "the kernel alone has no land mask, so it covers far more ground. ",
                   "Read the scale bar before comparing it with another file.\n")
          else
            paste0("WINDOW: shared by cases 2, 3 and 4, so the difference between ",
                   "those three files is a real difference and not a re-zoom. Case 1 ",
                   "is drawn in a wider window of its own.\n"),
          "rings: smallest area holding 50 % (solid) and 90 % (dashed) of that day."),
          width = sub_width(length(have) + as.integer(draw_cum))),
        theme = theme(plot.title = element_text(face = "bold", size = 15),
                      plot.subtitle = element_text(size = 10.5, lineheight = 1.2)))
    f <- file.path(site_dir, sprintf("%s__community__%s.png", tag(site_name),
                                     comm_file[[cse]]))
    ggsave(f, g, width = 3.1 * (length(have) + as.integer(draw_cum)) + 1.6,
           height = 5.4, dpi = 150, limitsize = FALSE)
    message("  saved: ", f)
    gc(verbose = FALSE)
  }, error = function(e)
    warning("the community figure for ", cse, " could not be drawn (",
            conditionMessage(e), ") - its rasters are on disk; try `redraw`"))
}

#-------------------------------------------------------------------------------
# WHEN DOES IT REACH A BUILT-UP AREA? - the urban arrival, as 09 measures it
#-------------------------------------------------------------------------------
# "include the urban arrival like in script 9" (Anne Scharf, 2026-12-29). Same
# question, same functions - every measurement here is 00_urban_functions.R's,
# the file 08 and 09 share, so a number in this table and a number in 09's are
# the same quantity computed by the same code. What differs is only WHAT is
# measured: 09 takes 07's one fullest variant at each site, this takes ALL FOUR
# community cases of the show case, because comparing the cases is what the
# script is for. One figure per case, as everywhere else here.
#
# MEASURED ON THE PROBABILITY SURFACE, the one the maps colour (question 7.21):
# a figure that colours one quantity and prints percentages of another is a
# trap, and 09 used to be one. The absolute surfaces - expected infectious
# bird-days, or birds in case 4 - are measured too, into the parallel `_abs`
# columns, because a MASS is only meaningful there. `measured_on` says which is
# which in every row.
#
# THERE IS NO ARRIVAL DATE, and the share is NOT monotone: a species leaves the
# sum when its viraemic window closes, so the community share can fall back
# under a level it had crossed. The first-day table carries the last day above
# the level and a `sustained` flag beside the first - 09's wording, and its
# reason.
#
# TWO THINGS THE NUMBERS DO NOT SAY, carried over from 08 and 09 because they
# are no less true here: the habitat weighting suppresses urban arrival by
# construction, these being wetland birds (question 5.6); and a bird in a city
# is not an outbreak - that needs a competent mosquito and a susceptible host
# (5.2). And one that is specific to this script: in case 4 the level depends
# on a relative abundance index and not on a density per km2, so its exposure
# figure is the quantity computed, not a count of people at risk.
#
# PANELS C AND E ARE THE SAME PROBABILITIES 09 DRAWS (Anne Scharf, 2026-12-29:
# "make 10 write the per-species sums"). They are built from per-species zone
# and patch sums, which this script did not keep until today - so its panel C
# was an expected number of cells and its panel E a sum over a town's cells,
# and the show case and the community figures answered two different questions
# under the same letters (the residue of question 7.23). The urban block now
# measures each species' own surface in the SAME settlement context, writes it
# as 07 writes it, and hands it to 09's own zone_probs() and patch_probs().
# Nothing is re-implemented and nothing is recomputed from the community
# surface, which cannot yield either probability.
#
# ONE READING DIFFERS FROM 09'S, and it is the honest one here: cases 1-3 give
# every species abundance 1, so their panels are "one bird per species". Only
# case 4 uses the eBird index as an exponent, for the four species of the set
# only, which its subtitle says. 09's community always counts the whole
# population because 07 knows it.
#
# NO "WHICH SPECIES CARRIES IT HOW FAR" PANEL (09's panel F). It is drawn from
# 07's community_contribution.csv, which is a species x distance band x day
# table; this script's contribution table is per species and day without the
# bands, so the panel would need a measurement that is not taken. Everything
# else of 09's sheet is here: the day maps, the zone shares, the amount in
# town, the people under it, and the named built-up patches.

urb_arr_file   <- file.path(out_dir, "show_case_urban_arrival.csv")
urb_first_file <- file.path(out_dir, "show_case_urban_first_day.csv")
urb_patch_file <- file.path(out_dir, "show_case_urban_patches.csv")
urb_cache_dir  <- file.path(out_dir, "cache")
n_patches <- 10L   # patches kept in the table
n_bars    <- 8L    # bars drawn in the figure
unit_prob <- "summed arrival probability over the cells (not a bird count)"
case_unit <- c(kernel = "bird-equivalents", kernel_hsm = "bird-equivalents",
               kernel_hsm_viremia = "expected infectious bird-days",
               kernel_hsm_viremia_abund =
                 "expected infectious birds (weighted by the real eBird index)")

do_urban <- !no_comm && !no_urban && nrow(todo) > 1 && dir.exists(comm_dir) &&
            length(Sys.glob(file.path(comm_dir, "*_prob_day*.tif")))
if (do_urban) {
  cat("\n--------------------------------------------------------------------\n")
  cat("the urban arrival of each community case (00_urban_functions.R, as 09)\n")
  # THE WINDOW IS THE COMMUNITY'S OWN, over every case and day: one settlement
  # context is built and all four cases are measured in it, so their shares
  # have the same denominator and the same towns in them.
  all_prob <- unlist(lapply(comm_cases, function(cse)
    Filter(file.exists, lapply(seq_len(n_days_comm), function(d)
      comm_ras(cse, "prob", d)))))
  ctx <- urban_context(win = window_of(unlist(all_prob)),
                       centre = c(start_lon, start_lat))
  cat(sprintf("  window %d x %d cells | urban %d cells (%.0f km2), suburban %d, rural %d%s\n",
              nrow(ctx$mask), ncol(ctx$mask),
              sum(ctx$is_urban), sum(ctx$area_km2[ctx$is_urban]),
              sum(ctx$is_suburban), sum(ctx$is_rural),
              if (is.null(ctx$pop)) "  (no population layer - exposure is NA)" else
                sprintf(" | %.1f million people in the window", sum(ctx$pop) / 1e6)))
  outline <- urban_outline(ctx = ctx)
  dir.create(urb_cache_dir, recursive = TRUE, showWarnings = FALSE)
  if (!is.null(outline) && length(outline))
    try(writeVector(outline, file.path(urb_cache_dir,
          sprintf("%s_outline_%s.gpkg", tag(site_name), ghsl_epoch)),
          overwrite = TRUE), silent = TRUE)

  uarr <- list(); upatch <- list()
  for (cse in comm_cases) for (d in seq_len(n_days_comm)) {
    fp <- comm_ras(cse, "prob", d); fa <- comm_ras(cse, "abs", d)
    if (!file.exists(fp)) next
    r_prb <- rast(fp)
    v_prb <- on_window(r = r_prb, ctx = ctx)
    row_prb <- urban_row(v = v_prb, ctx = ctx, r = r_prb)
    row_abs <- if (file.exists(fa)) {
      r_abs <- rast(fa); urban_row(v = on_window(r = r_abs, ctx = ctx),
                                   ctx = ctx, r = r_abs)
    } else NULL
    if (!is.null(row_abs)) setnames(row_abs, paste0(names(row_abs), "_abs"))
    uarr[[length(uarr) + 1]] <- cbind(
      data.table(site = site_name, start_tag = start_tag(c(start_lon, start_lat)),
                 case = cse, day = d, n_species = nrow(todo),
                 # HOW MANY OF THEM ARE INFECTIOUS THAT DAY (2026-12-30, as 09
                 # has carried it since 2026-12-28): the species whose weight
                 # f(s,d) is not 0. It is what explains the shape of the day
                 # maps - the surface grows as species join and collapses as
                 # their viraemic windows close - and the maps print it. NA in
                 # the cases that carry no viraemia, where every bird flies
                 # every day and "infectious" names nothing.
                 n_infectious = if (!grepl("viremia", cse)) NA_integer_ else
                   epi_tab[species %in% todo$species & day == d &
                             is.finite(weight_prob) & weight_prob > 0,
                           uniqueN(species)],
                 unit = unit_prob, unit_abs = unname(case_unit[cse]),
                 measured_on = "probability",
                 abundance_used = cse == "kernel_hsm_viremia_abund"),
      row_prb, if (is.null(row_abs)) NULL else row_abs)
    # the towns holding the most, named from the gazetteer when 01 has
    # downloaded it and by their coordinates when it has not
    pr <- name_patches(patch_rows(v = v_prb, ctx = ctx, n = n_patches))
    if (!is.null(pr))
      upatch[[length(upatch) + 1]] <- cbind(
        data.table(site = site_name, start_tag = start_tag(c(start_lon, start_lat)),
                   case = cse, day = d, unit = unit_prob,
                   measured_on = "probability"), pr)
    rm(r_prb); gc(verbose = FALSE)
  }

  #--- PER SPECIES, so panels C and E can be probabilities ---------------------
  # (Anne Scharf, 2026-12-29, choosing this over keeping the fallback: "make 10
  # write the per-species sums".) Until today 10's panel C was an expected
  # number of cells and its panel E a sum over a town's cells, because both
  # probabilities are built from per-species sums and this script kept none -
  # the residue of question 7.23. It keeps them now, in 07's own columns, so
  # zone_probs() and patch_probs() read a show-case folder exactly as they read
  # a community one and NOTHING is re-implemented here.
  #
  # WHICH SURFACE IS MEASURED, and why not the one the community is built from:
  # 07 measures each species' UNWEIGHTED surface (p_d) and carries the weight
  # P(s) x f(s,d) beside it in `epi_weight_prob`, because that is what lets 09
  # ask either question of the same row. The same split is used here, and it is
  # exact rather than merely parallel: the viraemic per-species raster this
  # script writes IS `kernel_hsm` reach x w_p[d] (see run_one()), so
  # epi_weight_prob x mass is the very number community_day() summed.
  #
  # The cases that carry no viraemia (1 and 2) get epi_weight_prob = 1, and
  # their "probability" is then the chance one of these BIRDS is in a cell of
  # that class - not an infectious one. Every figure label switches on the
  # case, as the maps already do.
  sp_src <- function(cse) if (grepl("hsm", cse)) c("kernel_hsm", "reach") else
    c("kernel", "reach")
  spu <- list(); spp10 <- list()
  for (cse in comm_cases) {
    use_abund <- cse == "kernel_hsm_viremia_abund"
    vir <- grepl("viremia", cse)
    src <- sp_src(cse)
    for (i in seq_len(nrow(todo))) {
      sp <- todo$species[i]
      w_p <- epi_tab[species == sp][order(day), weight_prob]
      for (d in seq_len(n_days_comm)) {
        f <- ras_file(i, src[1], src[2], d)
        if (!file.exists(f)) next
        r_sp <- rast(f)
        v_sp <- try(on_window(r = r_sp, ctx = ctx), silent = TRUE)
        if (inherits(v_sp, "try-error")) { rm(r_sp); next }
        w <- if (!vir) 1 else if (d <= length(w_p)) w_p[d] else 0
        key <- data.table(
          site = site_name, start_tag = start_tag(c(start_lon, start_lat)),
          species = sp, species_ebird_2024 = todo$species_ebird_2024[i],
          case = cse, day = d,
          abundance = if (use_abund) abund_of(sp) else 1,
          epi_weight_prob = w)
        spu[[length(spu) + 1]] <- cbind(key, urban_row(v = v_sp, ctx = ctx, r = r_sp))
        # THE SAME VECTOR SPLIT BY TOWN, as 07 does it: `z` is this species'
        # own surface summed over ONE connected built-up patch, and the cells
        # of a patch are mutually exclusive for one bird, so (P f) x z is a
        # probability and not a sum of them.
        okp <- which(!is.na(ctx$patch_id) & v_sp > 0)
        if (length(okp))
          spp10[[length(spp10) + 1]] <- cbind(
            key, data.table(pid = ctx$patch_id[okp], v = v_sp[okp])[
              , .(z = sum(v)), by = pid])
        rm(r_sp); gc(verbose = FALSE)
      }
    }
  }
  suz10 <- if (length(spu)) rbindlist(spu, fill = TRUE) else NULL
  spp_dt <- if (length(spp10)) rbindlist(spp10, fill = TRUE) else NULL
  if (!is.null(suz10))
    write_keyed(dt = suz10, file = file.path(out_dir, "show_case_species_urban.csv"),
                keys = c("site", "start_tag", "case"))
  if (!is.null(spp_dt))
    write_keyed(dt = spp_dt, file = file.path(out_dir, "show_case_species_patch.csv"),
                keys = c("site", "start_tag", "case"))

  # WHAT EACH PATCH ID IS (07's `community_patches.csv`, same shape): a `pid`
  # belongs to the window it was made in, so a table of them is unjoinable
  # without this key. Written once from the context the sums were taken on.
  pkey10 <- NULL
  okp0 <- which(!is.na(ctx$patch_id))
  if (length(okp0)) {
    dmap0 <- setNames(ctx$d_built, ctx$idx_built)
    pk <- data.table(pid = ctx$patch_id[okp0], cell = okp0,
                     km2 = ctx$area_km2[okp0],
                     pop = if (is.null(ctx$pop)) NA_real_ else ctx$pop[okp0],
                     d = unname(dmap0[as.character(okp0)]))
    pk <- pk[, .(km2 = sum(km2),
                 people = if (all(is.na(pop))) NA_real_ else sum(pop, na.rm = TRUE),
                 dist_km = min(d, na.rm = TRUE),
                 cell = cell[which.max(ifelse(is.na(pop), 0, pop))]), by = pid]
    xy0 <- terra::xyFromCell(object = ctx$grid, cell = pk$cell)
    pk[, `:=`(lon = xy0[, 1], lat = xy0[, 2], cell = NULL, site = site_name,
              start_tag = start_tag(c(start_lon, start_lat)))]
    pkey10 <- name_patches(pk)[, .(site, start_tag, pid, place, dist_km, km2,
                                   people, lon, lat)]
    write_keyed(dt = pkey10, file = file.path(out_dir, "show_case_patches.csv"),
                keys = c("site", "start_tag"))
  }

  # and the two quantities themselves, as tables: every day and every town,
  # not only the ones a figure draws (09 writes the same pair)
  zprob10 <- rbindlist(lapply(comm_cases, function(cse) {
    z <- if (is.null(suz10)) NULL else zone_probs(suz10[case == cse])
    if (is.null(z) || !nrow(z)) NULL else cbind(
      data.table(site = site_name, start_tag = start_tag(c(start_lon, start_lat)),
                 case = cse), z)
  }), fill = TRUE)
  if (nrow(zprob10))
    write_keyed(dt = zprob10,
                file = file.path(out_dir, "show_case_zone_probability.csv"),
                keys = c("site", "start_tag", "case"))
  tprob10 <- rbindlist(lapply(comm_cases, function(cse) rbindlist(
    lapply(seq_len(n_days_comm), function(d) {
      p <- if (is.null(spp_dt) || is.null(pkey10)) NULL else
        patch_probs(sp_patch = spp_dt[case == cse], patches = pkey10, day = d,
                    n = n_patches)
      if (is.null(p) || !nrow(p)) NULL else cbind(
        data.table(site = site_name,
                   start_tag = start_tag(c(start_lon, start_lat)),
                   case = cse, day = d), p)
    }), fill = TRUE)), fill = TRUE)
  if (nrow(tprob10))
    write_keyed(dt = tprob10,
                file = file.path(out_dir, "show_case_town_probability.csv"),
                keys = c("site", "start_tag", "case"))

  if (length(uarr)) {
    uarr <- rbindlist(uarr, fill = TRUE)
    setorder(uarr, site, start_tag, case, day)
    write_keyed(dt = uarr, file = urb_arr_file,
                keys = c("site", "start_tag", "case"))
    ufirst <- first_day_table(arr = uarr, by = c("site", "start_tag", "case"))
    write_keyed(dt = ufirst, file = urb_first_file,
                keys = c("site", "start_tag", "case"))
    if (length(upatch))
      write_keyed(dt = rbindlist(upatch, fill = TRUE), file = urb_patch_file,
                  keys = c("site", "start_tag", "case"))
    cat("\nshare of the community surface in URBAN cells (%), by case and day\n")
    print(dcast(uarr, case ~ day, value.var = "share_urban")[
      , lapply(.SD, function(x) if (is.numeric(x)) signif(100 * x, 3) else x)])
    cat("\nfirst day the urban share passes each level (and whether it stays):\n")
    if (nrow(ufirst[!is.na(first_day)]))
      print(ufirst[!is.na(first_day), .(case, level, first_day, last_day, sustained)],
            row.names = FALSE)
    else cat("  none of the levels is ever passed\n")
  } else uarr <- data.table()

  #--- one urban figure per case, the panels of 09's sheet ---------------------
  if (make_fig && nrow(uarr)) {
    upatch_dt <- if (file.exists(urb_patch_file)) fread(urb_patch_file) else data.table()
    for (cse in comm_cases) tryCatch({
      a <- uarr[case == cse]
      rl <- lapply(seq_len(n_days_comm), function(d) {
        f <- comm_ras(cse, "prob", d); if (file.exists(f)) rast(f) else NULL })
      have <- which(!vapply(rl, is.null, TRUE))
      if (!nrow(a) || !length(have)) next
      # ZOOMED TO THE BOX HOLDING 99 % of this case's surface, as 09 does: the
      # towns are the subject here, and at the full window they are specks.
      # This is the one place in the script where the cases do NOT share a
      # window - each is zoomed to its own 99 %, because a town panel that
      # shows no town is useless. Each panel carries a scale bar.
      uwin <- hdr_window(rl = rl[have], q = 0.99)
      if (is.null(uwin) && !is.null(outline)) uwin <- ext(outline)

      # THE DAY PANEL E SPEAKS FOR, and the towns it ranks - both needed before
      # the maps, because that day's map carries the numbered towns (09's
      # arrangement, brought here 2026-12-29 with the town-level probability).
      # The day most of the community is in a built-up area, not the last day:
      # by then most species have stopped being infectious.
      dd <- if (any(a$mass_built > 0, na.rm = TRUE))
        a[which.max(mass_built), day] else max(a$day)
      pp_dd <- if (is.null(spp_dt) || is.null(pkey10)) NULL else
        patch_probs(sp_patch = spp_dt[case == cse], patches = pkey10,
                    day = dd, n = n_bars)
      use_prob <- !is.null(pp_dd) && nrow(pp_dd) > 0
      pt_dd <- if (!nrow(upatch_dt)) data.table() else
        upatch_dt[site == site_name & case == cse &
                  day == dd][seq_len(min(n_bars, .N))][!is.na(pid)]
      mk <- if (use_prob) pp_dd[, .(lon, lat)] else
        if (nrow(pt_dd)) pt_dd[, .(lon, lat)] else data.table()
      bar_cols <- patch_cols(nrow(mk))
      hi <- NULL
      hi_labs <- if (nrow(mk))
        data.frame(x = mk$lon, y = mk$lat,
                   label = as.character(seq_len(nrow(mk))), col = bar_cols) else NULL
      if (nrow(mk)) {
        # the towns as polygons, cached per case beside the outline, so the
        # deliverable script can outline them without opening a GHSL layer -
        # exactly what 09 caches for the community figures
        cl10 <- terra::cellFromXY(ctx$grid, cbind(mk$lon, mk$lat))
        pidh <- unique(ctx$patch_id[cl10[!is.na(cl10)]])
        pidh <- pidh[!is.na(pidh)]
        if (length(pidh)) {
          polys <- patch_polygons(ctx = ctx, pids = pidh)
          if (!is.null(polys) && length(polys)) {
            # named by the CASE as the tables name it (not by comm_file's
            # "case4_..." label), because that is the string the deliverable
            # script is given in --variant=
            try(writeVector(polys, file.path(urb_cache_dir,
                  sprintf("%s__%s_townprob_%s.gpkg", tag(site_name), cse,
                          ghsl_epoch)), overwrite = TRUE),
                silent = TRUE)
            pv  <- terra::vect(as.matrix(mk[, .(lon, lat)]), type = "points",
                               crs = terra::crs(polys))
            rel <- terra::relate(pv, polys, "within")
            idx <- apply(rel, 1, function(z) if (any(z)) which(z)[1] else NA_integer_)
            ok  <- !is.na(idx)
            if (any(ok)) { hi <- polys[idx[ok], ]; hi$col <- bar_cols[ok] }
          }
        }
      }

      maps <- lapply(have, function(d) {
        ad <- a[day == d]
        urban_panel(r = rl[[d]],
                    title = sprintf("Day %d%s\n%s", d,
                      if (!nrow(ad) || !"n_infectious" %in% names(ad) ||
                          is.na(ad$n_infectious[1])) "" else
                        sprintf(" · %d of %d species infectious",
                                ad$n_infectious[1], ad$n_species[1]),
                      if (!nrow(ad) || is.na(ad$share_urban))
                        "nobody is infectious yet" else
                        sprintf("urban %.2f %% · built-up %.2f %%",
                                100 * ad$share_urban, 100 * ad$share_built)),
                    lims = prob_lims_community, win = uwin, outline = outline,
                    land = eu, centre = c(start_lon, start_lat),
                    mark_start = (d == have[1]),
                    highlight = if (d == dd) hi else NULL,
                    highlight_labs = if (d == dd) hi_labs else NULL,
                    fill_name = prob_fill_name(
                      what = if (grepl("viremia", cse)) "WNV arriving"
                             else "any of these birds being"))
      })
      # zone_curve() keys on a column called `variant`; here the cases are the
      # variants, so it is handed a copy under that name rather than renaming
      # the table everyone else reads
      ac <- copy(a)[, variant := case]
      p_share <- zone_curve(arr = ac, show_variant = FALSE,
                            title = "Share of the community in each settlement zone",
                            subtitle = "of the day's whole surface, zone by zone",
                            y_label = "% of the day's surface")
      # PANEL C IS A PROBABILITY HERE TOO since 2026-12-29 (Anne Scharf): the
      # chance one of these birds is in a cell of each class, the same quantity
      # as panel E, by class. It was an expected number of cells until this
      # script kept the per-species sums it is built from - the residue of
      # question 7.23, now closed. A folder measured before that keeps the old
      # curve, from the shared zone_mass_curve().
      # ONE KEY FOR B AND C, BETWEEN THEM (Anne Scharf, 2026-12-29: "Panel B and
      # C can share the legend, but it needs to be clear"). The three classes
      # carry a colour as well as a dash now (zone_colours), so one key serves
      # both panels; it is panel B's, which ggplot puts at B's RIGHT edge - that
      # is, between the two - and C's copy is dropped here. patchwork's
      # guides = "collect" was tried first and is wrong: it floats the key to the
      # end of the whole row, past panel E, where it belongs to nothing.
      vir <- grepl("viremia", cse)
      zp <- if (is.null(suz10)) NULL else zone_probs(suz10[case == cse])
      p_mass <- if (!is.null(zp) && nrow(zp)) zone_prob_curve(
        zp = zp,
        title = if (vir) "The chance an infectious bird is in town" else
          "The chance one of these birds is in town",
        subtitle = paste(if (cse == "kernel_hsm_viremia_abund")
          "every bird counted, as the maps count them (real eBird index)" else
          "one bird per species, as this case's maps count them",
          "- the same quantity as panel E, by class"),
        y_label = if (vir) "probability an infectious bird is there" else
          "probability a bird is there",
        # the full 0-1 range only where a POPULATION is counted (case 4);
        # the one-bird cases get the data's
        # own range, or they are a flat line on the floor
        fixed_scale = cse == "kernel_hsm_viremia_abund")
      else zone_mass_curve(arr = a, title = "How much of the community is in town")
      p_mass <- p_mass + theme(legend.position = "none")
      # WHO IS UNDER IT: sum of P(cell) x people(cell) - the expected number of
      # people in cells the virus reached. NOT a number of infections, and at
      # the same uncalibrated level as the surface it is summed from (5.2).
      p_expo <- if (all(is.na(a$exposure_people)))
        ggplot() + theme_void() +
          labs(title = "How many people are under it",
               subtitle = "no population layer - run 01_download_layers.R")
      else ggplot(a, aes(x = day, y = exposure_people)) +
        geom_line(linewidth = 0.8, colour = "#b2182b") +
        geom_point(size = 1.6, colour = "#b2182b") +
        scale_x_continuous(breaks = seq_len(n_days_comm)) +
        scale_y_continuous(labels = function(x)
          format(x, big.mark = " ", scientific = FALSE)) +
        labs(title = "How many people are under it",
             subtitle = "sum of P(cell) x people(cell) - NOT infections",
             # the expected number of people in a cell an infectious bird
             # reaches that day, as in 09 - and named as 09 names it since the
             # same day's rewording (2026-12-29)
             x = "day post-infection", y = "# of people exposed") +
        theme_minimal(base_size = 11) +
        theme(panel.grid.minor = element_blank(),
              plot.title = element_text(face = "bold", size = 12),
              plot.subtitle = element_text(size = 9, colour = "grey30"))
      # PANEL E IS A PROBABILITY since 2026-12-29 (Anne Scharf), built from
      # this script's own per-species patch sums with 09's patch_probs(): the
      # chance one of these birds is somewhere in that town on day dd. The old
      # bars - a SUM over the town's cells, which leaves the 0-1 scale and was
      # read as a percentage (question 7.23) - are still drawn for a folder
      # measured before the per-species table existed, and the axis label and
      # the subtitle change with the panel, because a bar that runs to 3.56 and
      # a bar that runs to 94 % must never be mistaken for each other.
      p_patch <- if (use_prob) patch_prob_bars(
        pp = pp_dd, cols = bar_cols,
        title = sprintf("%s in a town, day %d",
                        if (vir) "The chance an infectious bird is" else
                          "The chance one of these birds is", dd),
        subtitle = paste(if (cse == "kernel_hsm_viremia_abund")
          "every bird counted (real eBird index)" else
          "one bird per species",
          sprintf("- each bar's colour and number mark that town on the day %d map", dd)),
        x_label = if (vir) "probability an infectious bird is in the town" else
          "probability a bird is in the town",
        fixed_scale = cse == "kernel_hsm_viremia_abund")
      else patch_bars(
        pt = pt_dd, cols = bar_cols,
        title = sprintf("The built-up areas holding most, day %d", dd),
        subtitle = "one connected urban/suburban patch per bar",
        # a sum over the patch's cells, not a chance (question 7.23)
        unit_label = "Σ probability over the town's cells")

      # THE BOTTOM ROW USES THE WHOLE WIDTH (Anne Scharf, 2026-12-29: "use the
      # space"). Stacked plainly, patchwork aligns the rows in one grid and holds
      # the maps' colour-bar column empty under them, squeezing the panels into
      # what is left. wrap_elements() makes the row one element with its own
      # layout, which fills the page width; the row stops aligning column-by-
      # column with the maps above, which it never needed to.
      g <- wrap_plots(list(wrap_plots(maps, nrow = 1, guides = "collect"),
                           wrap_elements(full = (p_share | p_mass | p_expo | p_patch))),
                      ncol = 1, heights = c(1, 0.85)) +
        plot_annotation(
          title = sprintf("%s, %d species - how soon is the virus in a built-up area? %s",
                          site_name, nrow(todo), comm_label[[cse]]),
          subtitle = sub_wrap(paste0(
            sprintf(paste0("the community of one pixel at %.4f, %.4f (red cross on ",
                           "day 1) | %s | suitability set %s, month %02d | GHS-SMOD %d\n"),
                    start_lon, start_lat, format(todo$date[1]), hsm_set,
                    todo$month[1], ghsl_epoch),
            sprintf("species: %s\n", paste(todo$species_ebird_2024, collapse = ", ")),
            if (cse == "kernel_hsm_viremia_abund")
              paste0("abundance, the real weekly eBird index at this pixel (",
                     paste(sprintf("%s %.3g", ab$species_ebird_2024,
                                   ab$abundance), collapse = ", "),
                     "): a relative index on a common scale across species, not ",
                     "a density per km2, so the ORDERING it gives is firmer than ",
                     "the level.\n") else "",
            "measured on the ARRIVAL PROBABILITY, the surface the maps colour ",
            "(question 7.21); the shares of the absolute surface are in the CSV ",
            "under an _abs suffix\n",
            "maps zoomed to the box holding 99 % of THIS case - the one place in ",
            "this script where the cases are not in a shared window, because a town ",
            "panel that shows no town is useless. Blue outlines = urban and suburban\n",
            "urban = SMOD 30 (urban centre), suburban = 21-23 (urban cluster), ",
            "rural = 12-13. Classes 10 (water) and 11 (very low density) are in no zone\n",
            "There is no arrival date and the share is not monotone: a species leaves ",
            "the sum when its viraemic window closes. A bird in a town is not an ",
            "outbreak - that also needs mosquitoes (5.2), and these are wetland birds, ",
            "which the habitat weighting keeps out of cities by construction (5.6)."),
            width = sub_width(max(4, length(have))))  ,
          theme = theme(plot.title = element_text(face = "bold", size = 14),
                        plot.subtitle = element_text(size = 9.5, lineheight = 1.2)))
      f <- file.path(site_dir, sprintf("%s__urban__%s.png", tag(site_name),
                                       comm_file[[cse]]))
      ggsave(f, g, width = max(16, 3.4 * length(have) + 2.4), height = 10.5,
             dpi = 150, bg = "white", limitsize = FALSE)
      message("  saved: ", f)
      gc(verbose = FALSE)
    }, error = function(e)
      warning("the urban figure for ", cse, " could not be drawn (",
              conditionMessage(e), ") - the tables are written"))
  }
  rm(ctx); gc(verbose = FALSE)
} else if (!no_urban && !no_comm && nrow(todo) > 1) {
  message("no community probability surfaces on disk - the urban arrival is skipped")
}

cat("\n--------------------------------------------------------------------\n")
cat("how far the probability has got by the last day of each species\n")
print(stats[, .SD[day == max(day)], by = .(site, start_tag, species, case)][
  , .(site, start_tag, species, case, day, dist_q50_km = round(dist_q50_km, 1),
      dist_q90_km = round(dist_q90_km, 1), dist_q99_km = round(dist_q99_km, 1),
      area_q90_km2 = round(area_q90_km2),
      mass_in_window = round(mass_in_window_reach, 4))])
cat("\nwritten to ", out_dir, "\n", sep = "")
