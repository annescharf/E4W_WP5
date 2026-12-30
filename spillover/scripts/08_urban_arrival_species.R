### E4Warning
### Spillover
### 08 - When does ONE species carry the virus into an urban area?
### Authors: Anne K Scharf
###
### Summary:
###   Takes the day surfaces 06_species_spread.R wrote for one species at one
###   site and asks how much of them sits in urban, suburban and rural cells on
###   each day, where the first towns are, and how many people live there.
###   Rebuilt from archive/scripts/10_urban_arrival.R for the new chain: that
###   one measured the first build's community files and carried its run-hash
###   machinery; this one reads 06's folders and 09 does the community.
###
###   THERE IS NO ARRIVAL DATE. The model gives a probability surface, so "the
###   virus has reached the city" only means something against a stated level.
###   The script therefore reports, per day:
###     share_urban / share_suburban / share_rural
###                        the fraction of that day's surface on cells of each
###                        zone (GHS-SMOD, see 00_urban_functions.R)
###     mass_urban etc.    the same sums unscaled, in the variant's own unit
###     exposure_people    sum over cells of surface x people in the cell
###     dist_nearest_urban_km   how close to the start pixel the nearest urban
###                        cell the surface reaches actually is
###   and, over the days, the first day each level of `urban_levels` is passed
###   and whether it stays passed.
###
###   ONE VARIANT ONLY: variant 4, kernel + habitat + viraemia, 06's fullest
###   chain (decision 2026-12-27, Anne Scharf). Variants 1, 2 and 3 are not
###   measured and not drawn. Nothing is lost on the SHARES by leaving variant 2
###   out: for a single species variant 4 IS variant 2 multiplied by one scalar
###   a day, W(s,d), so the two have identical shares and differ only in MASS -
###   for one bird the epidemiology decides HOW MUCH infectiousness arrives, the
###   kernel and the habitat decide WHERE. What IS given up is the comparison
###   with the kernel-only chain (variant 1), i.e. what the suitability layer
###   does to urban arrival; `--variant=` still measures any one of the four if
###   that comparison is wanted again. (In 09 the shares do differ between
###   variants, because there the weight is per species.)
###
###   UNITS, from 06: this variant is expected infectious bird-days, so
###   mass_urban is "expected infectious bird-days spent in a town".
###
###   TWO THINGS THE NUMBERS DO NOT SAY:
###     - the habitat variants suppress urban arrival by construction: a wetland
###       bird has low suitability in a city. The species that matter for
###       spillover are the bridge species that use both (house sparrow,
###       blackbird, magpie), and only some of them have a fitted kernel
###       (decision 2026-12-15: no surrogate kernels).
###     - a bird in a city is not an outbreak. That needs a competent mosquito
###       and a susceptible host there (question 5.2; 5.1 was answered
###       and is in the archive).
###
###   Input : spillover/results/spread/{site}__{pixel}/run_settings.csv   (06,
###             one per site: which sites and species exist, and the start pixel)
###           spillover/results/spread/{site}__{pixel}/{species}/
###             {variant}_prob_day{d}.tif   for the viraemic variants, else
###             {variant}_reach_day{d}.tif                                (06)
###           spillover/results/urban/ghsl_smod_{epoch}.tif               (01)
###           spillover/results/urban/ghsl_pop_{epoch}.tif                (01, optional)
###           spillover/data/gazetteer/geonames_cities1000.csv  (01, optional: the
###             NAMES of the urban/suburban patches; without it panel D falls back to
###             coordinates, which is what it printed until 2026-12-29)
###           spillover/data/europe/Europe.gpkg                 (the map outline)
###   Output: into spillover/results/urban_arrival_species/  (its own folder
###           since 2026-12-28; 09 writes into results/urban_arrival_community/)
###             urban_arrival_species.csv    one row per site, species, variant, day
###             urban_first_day_species.csv  the levels, and whether they stay passed
###             urban_patches_species.csv    the towns holding the most, per day
###               (with a `place` column since 2026-12-29)
###             {site}__{species}_urban.png    the whole sheet
###             panels/{site}__{species}_{letter}_{name}.png   every panel on its
###               own, so a talk or a paper can take one without cropping the
###               sheet (2026-12-29)
###
###   THE PANELS, by the letters they are referred to by:
###     A  the day maps: the surface of the headline variant, one panel per day
###     B  the share of the day's whole surface by degree of urbanisation
###     C  the chance THIS bird is in an urban, suburban or rural cell that day
###        (2026-12-29; it drew "the same sums undivided" until then). The
###        surface measured is one bird's own probability surface, so its sum
###        over a class IS that chance - a bird is in one cell, so the cells of
###        a class are mutually exclusive for it. It is the ONE-BIRD reading,
###        which is what 08 follows; 09's panel C is the same quantity for a
###        whole community, with the eBird index as the exponent. A variant
###        measured on the absolute surface keeps the old summed curve
###     D  the named urban and suburban patches holding most, on the worst day
###   The VARIANT is named in no panel since 2026-12-29: 08 measures one, and
###   every row of every CSV carries it. 09 has the same four panels (its D is
###   lettered E) plus a population-exposure panel and a species-by-distance
###   one; 08 writes exposure_people into its table and draws no panel for it.
###
###   Options:
###     redraw                         the figures again from the tables and the
###                                    rasters on disk, measuring NOTHING and
###                                    writing no table (2026-12-28). The town
###                                    outlines come from cache/*.gpkg, written
###                                    by the last full run, so a redraw opens
###                                    no GHSL layer; a cache miss builds that
###                                    one context and says so
###     --sites=Donana                 only these sites (comma separated)
###     --species=Sturnus vulgaris     only these species (any spelling: the
###                                    crosswalk of 02 resolves it)
###     --variant=kernel_hsm_viremia   the ONE variant measured and drawn
###                                    (default: that one, the fullest chain)
###     --no-figure                    the tables only
###
### HPC: No. It opens rasters that already exist and sums them; the slow part is
###   polygonising the towns for the maps, which is seconds to a minute per site.
###
### Run from the project folder (E4W/), after 06 and after 01 has written the
### GHSL layers:
###   Rscript spillover/scripts/08_urban_arrival_species.R
###   Rscript spillover/scripts/08_urban_arrival_species.R redraw
###   Rscript spillover/scripts/08_urban_arrival_species.R --sites=Haringvliet
###   Rscript spillover/scripts/08_urban_arrival_species.R --species="Ciconia nigra" --sites=Donana

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
  library(terra)
  library(tidyterra)
})

source(file.path("spillover", "scripts", "00_settings.R"))
source(file.path("spillover", "scripts", "00_kernel_functions.R"))
source(file.path("spillover", "scripts", "00_urban_functions.R"))

#-------------------------------------------------------------------------------
# Settings of this script

spread_dir <- file.path("spillover", "results", "spread")
# A FOLDER OF ITS OWN (Anne Scharf, 2026-12-28): 08 and 09 used to share
# results/urban_arrival/, which put a species figure and a community figure
# side by side under names differing only by a suffix.
out_dir    <- file.path("spillover", "results", "urban_arrival_species")
# the drawing furniture a redraw needs and cannot cheaply rebuild
cache_dir  <- file.path(out_dir, "cache")
eu_file    <- file.path("spillover", "data", "europe", "Europe.gpkg")

# THE ONE VARIANT this script measures and draws: everything the model has for a
# single species. 06 writes four; the other three are left on disk untouched
# (decision 2026-12-27). `vlab` keeps all four names so --variant= can still
# pick one of them.
head_variant <- "kernel_hsm_viremia"
vlab <- c(kernel = "1 kernel only", kernel_hsm = "2 kernel + habitat",
          kernel_viremia = "3 kernel + viraemia",
          kernel_hsm_viremia = "4 kernel + habitat + viraemia")
n_patches <- 10L   # patches kept in the table
n_bars    <- 8L    # bars drawn in the figure
# what ONE unit of a variant is: variants 1-2 are a probability for one infected
# bird (each day's surface sums to 1), 3-4 are that probability weighted by
# W(s,d) and so are expected infectious bird-days. Used on the panel labels, so
# --variant= relabels the figure instead of mislabelling it.
# SINCE 2026-12-28 there is one unit: the viraemic variants are measured and
# drawn on their _prob_ rasters (p_d * P * f), not on their bird-days rasters,
# so every row of every figure of 06-09 is a chance per 1 km cell. The shares
# below are unchanged by the switch - they are shares of one surface, and the
# two surfaces differ by the constant I(s) - but the colour bar and the `unit`
# column now say what is actually on the map.
vunit_of <- function(vr) if (grepl("viremia", vr))
  "probability (one infectious bird)" else "probability (one infected bird)"

.args <- commandArgs(trailingOnly = TRUE)
.arg  <- function(name, default) {
  hit <- grep(sprintf("^--%s=", name), .args, value = TRUE)
  if (length(hit)) sub(sprintf("^--%s=", name), "", hit[length(hit)]) else default
}
# REDRAW: the figures again, from what is already on disk, with nothing
# measured (Anne Scharf, 2026-12-28, the same switch 06 has). The measuring is
# this script's cost - a settlement context per case, then every day surface
# pushed onto that grid - and a change to a title or a colour should not pay it.
# The three CSVs are read instead of being built, and the urban outline comes
# from a cached .gpkg written by the last full run. A cache that is missing, or
# was written for another GHSL epoch, is simply rebuilt.
redraw       <- "redraw" %in% .args
only_sites   <- .arg("sites", NA_character_)
only_sp      <- .arg("species", NA_character_)
head_variant <- .arg("variant", head_variant)
make_fig     <- !"--no-figure" %in% .args
if (!is.na(only_sites)) only_sites <- trimws(strsplit(only_sites, ",")[[1]])
if (!is.na(only_sp))    only_sp    <- trimws(strsplit(only_sp, ",")[[1]])
if (!head_variant %in% names(vlab))
  stop("--variant= must be one of: ", paste(names(vlab), collapse = ", "))

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
tag       <- function(x) gsub("[^A-Za-z0-9]+", "_", x)

#-------------------------------------------------------------------------------
# What 06 produced

# THE CASES COME FROM THE FOLDERS, NOT FROM spread_stats.csv (2026-12-27, the
# same reasoning 09 already followed for 07's table). 06 writes one
# run_settings.csv per site folder and never overwrites another site's, while
# the statistics table used to be rewritten whole on every run: taking the work
# list from it meant a run after `06 --species=X` silently measured X alone and
# said nothing about the rasters sitting complete beside it. The species of a
# site are its subfolders; the days are the files in them.
run_files <- Sys.glob(file.path(spread_dir, "*", "run_settings.csv"))
if (!length(run_files))
  stop("06_species_spread.R has not been run: no site folder under ", spread_dir)
runs <- rbindlist(lapply(run_files, function(f) {
  r <- fread(f, colClasses = c(date = "character"))
  sp  <- trimws(strsplit(r$species[1], "|", fixed = TRUE)[[1]])
  eb  <- trimws(strsplit(r$species_ebird_2024[1], "|", fixed = TRUE)[[1]])
  if (length(eb) != length(sp)) eb <- sp
  data.table(site = r$site[1], dir = dirname(f), species = sp,
             species_ebird_2024 = eb, lon = r$start_lon[1], lat = r$start_lat[1],
             date = r$date[1], hsm_set = r$hsm_set[1], hsm_month = r$hsm_month[1])
}), fill = TRUE)
# a species folder that is not on disk was never run, whatever the settings say
runs <- runs[file.exists(file.path(dir, tag(species)))]
st <- runs

if (!is.na(only_sites[1])) {
  bad <- setdiff(only_sites, unique(st$site))
  if (length(bad)) stop("06 has no results for: ", paste(bad, collapse = ", "))
  st <- st[site %in% only_sites]
}
if (!is.na(only_sp[1])) {
  # --species= may be given in any delivery's spelling; 06's folders and this
  # table are keyed by the kernel spelling (decision 2026-12-26: no synonym
  # list in any script, the crosswalk resolves names)
  pick <- unname(name_as(x = only_sp, source = "kernels"))
  if (any(is.na(pick)))
    stop("--species= names something that is in no delivery: ",
         paste(only_sp[is.na(pick)], collapse = ", "))
  bad <- setdiff(pick, unique(st$species))
  if (length(bad)) stop("06 has no results for: ", paste(bad, collapse = ", "))
  st <- st[species %in% pick]
}
if (!nrow(st)) stop("nothing to measure - the options left no site or species")

cases <- unique(st[, .(site, species, species_ebird_2024, dir, lon, lat, date,
                       hsm_set, hsm_month)])
cat("measuring the urban arrival of ", nrow(cases), " species-site pair(s)\n", sep = "")

land <- if (file.exists(eu_file)) vect(eu_file) else NULL

# the folder is the one run_settings.csv was found in, so the start tag is never
# rebuilt here - 06 and 07 spell it differently for coordinates under 1 degree,
# and a rebuilt tag would simply not find the folder
sp_dir   <- function(cs) file.path(cs$dir, tag(cs$species))
# the viraemic variants have two files per day - the bird-days reach surface
# and the probability one - and this script wants the probability (2026-12-28)
ras_file <- function(cs, variant, d)
  file.path(sp_dir(cs), sprintf("%s_%s_day%d.tif", variant,
                                if (grepl("viremia", variant)) "prob" else "reach", d))
ras_kind <- function(variant) if (grepl("viremia", variant)) "prob" else "reach"

#-------------------------------------------------------------------------------
# One species at one site

arr <- list(); patch <- list(); figs <- list()
for (k in seq_len(nrow(cases))) {
  cs <- cases[k]
  # the days THIS variant has on disk
  have <- basename(Sys.glob(file.path(sp_dir(cs),
                                      sprintf("%s_%s_day*.tif", head_variant,
                                              ras_kind(head_variant)))))
  if (!length(have)) {
    warning("no ", head_variant, " day surfaces on disk for ", cs$species, " at ",
            cs$site, " - run 06 again (its rasters are what this script measures)")
    next
  }
  days  <- sort(as.integer(sub("^.*_day(\\d+)\\.tif$", "\\1", have)))
  vrs   <- head_variant
  files <- vapply(days, function(d) ras_file(cs, head_variant, d), "")
  # ONE window and ONE context for the whole case: every variant and every day
  # is measured on the same cells, so the numbers of two panels can be compared
  win <- window_of(files)

  # the outline of the towns: the one piece of drawing furniture that costs a
  # settlement context. Cached per case and per GHSL epoch, so `redraw` needs
  # no GHSL layer at all; a miss falls back to building the context and says so.
  outl_f <- file.path(cache_dir, sprintf("%s__%s_outline_%s.gpkg", tag(cs$site),
                                         tag(cs$species), ghsl_epoch))
  ctx <- NULL; outline <- NULL
  if (redraw && file.exists(outl_f))
    outline <- try(vect(outl_f), silent = TRUE)
  if (inherits(outline, "try-error")) outline <- NULL
  if (is.null(outline)) {
    if (redraw)
      message("  redraw: no cached outline for ", cs$species, " at ", cs$site,
              " - building the settlement context once to make it")
    ctx <- urban_context(win = win, centre = c(cs$lon, cs$lat))
    cat(sprintf("\n=== %s at %s: %d days, variant %s, window %d x %d cells\n",
                cs$species_ebird_2024, cs$site, length(days), head_variant,
                nrow(ctx$mask), ncol(ctx$mask)))
    cat(sprintf("    urban %d cells (%.0f km²), suburban %d (%.0f km²), rural %d (%.0f km²)%s\n",
                sum(ctx$is_urban), sum(ctx$area_km2[ctx$is_urban]),
                sum(ctx$is_suburban), sum(ctx$area_km2[ctx$is_suburban]),
                sum(ctx$is_rural), sum(ctx$area_km2[ctx$is_rural]),
                if (is.null(ctx$pop)) "  (no population layer - exposure is NA)" else
                  sprintf(", %.1f million people in the window", sum(ctx$pop) / 1e6)))
    outline <- urban_outline(ctx = ctx)
    dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
    if (!is.null(outline) && length(outline))
      try(writeVector(outline, outl_f, overwrite = TRUE), silent = TRUE)
  } else {
    cat(sprintf("\n=== %s at %s: %d days, variant %s (redraw - nothing measured)\n",
                cs$species_ebird_2024, cs$site, length(days), head_variant))
  }

  # the rasters are read either way: they are what the maps draw, and reading a
  # written .tif is cheap next to measuring it
  head_r <- vector("list", length(days))
  for (vr in vrs) for (d in days) {
    f <- ras_file(cs, vr, d)
    if (!file.exists(f)) next
    r <- rast(f)
    if (vr == head_variant) head_r[[which(days == d)]] <- r
    if (redraw) next                      # the CSVs below hold the measurement
    v <- on_window(r = r, ctx = ctx)
    arr[[length(arr) + 1]] <- cbind(
      data.table(site = cs$site, species = cs$species,
                 species_ebird_2024 = cs$species_ebird_2024,
                 variant = vr, day = d,
                 unit = vunit_of(vr)),
      urban_row(v = v, ctx = ctx, r = r))
    if (vr == head_variant) {
      # NAMED, not just located (2026-12-29, the same change as in 09):
      # name_patches() looks each patch's peak cell up in the GeoNames
      # gazetteer 01 writes, so the bars say "Jerez de la Frontera (ES)"
      # instead of "36.69 N, 6.15 W". The name is written into the table, so a
      # `redraw` keeps it without opening the gazetteer.
      pr <- name_patches(patch_rows(v = v, ctx = ctx, n = n_patches))
      if (!is.null(pr))
        patch[[length(patch) + 1]] <- cbind(
          data.table(site = cs$site, species = cs$species,
                     species_ebird_2024 = cs$species_ebird_2024,
                     variant = vr, day = d), pr)
    }
  }
  figs[[length(figs) + 1]] <- list(cs = cs, outline = outline, days = days,
                                   head_r = head_r)
  rm(ctx); gc(verbose = FALSE)
}

arr_file   <- file.path(out_dir, "urban_arrival_species.csv")
first_file <- file.path(out_dir, "urban_first_day_species.csv")
patch_file <- file.path(out_dir, "urban_patches_species.csv")

if (redraw) {
  # NOTHING IS WRITTEN on a redraw: the tables on disk are the measurement, and
  # rewriting them from themselves could only lose something.
  if (!file.exists(arr_file))
    stop("redraw: nothing has been measured yet - run the script once without `redraw`")
  arr   <- fread(arr_file)
  patch <- if (file.exists(patch_file)) fread(patch_file) else data.table()
  first <- if (file.exists(first_file)) fread(first_file) else
    first_day_table(arr = arr, by = c("site", "species", "species_ebird_2024", "variant"))
  cat("redraw: reading ", arr_file, " - nothing is measured\n", sep = "")
} else {

if (!length(arr)) stop("nothing could be measured - are 06's rasters on disk?")

arr <- rbindlist(arr)
setorder(arr, site, species, variant, day)
# the rows of THIS run replace the rows with the same keys and leave the rest of
# the table alone - see write_keyed() in 00_urban_functions.R
write_keyed(dt = arr, file = arr_file,
            keys = c("site", "species", "variant"))

first <- first_day_table(arr = arr, by = c("site", "species", "species_ebird_2024",
                                           "variant"))
write_keyed(dt = first, file = first_file,
            keys = c("site", "species", "variant"))

patch <- if (length(patch)) rbindlist(patch) else
  data.table(site = character(), species = character(),
             species_ebird_2024 = character(), variant = character(),
             day = integer(), pid = integer(), mass = numeric(),
             dist_km = numeric(), km2 = numeric(), people = numeric(),
             lon = numeric(), lat = numeric(), place = character())
write_keyed(dt = patch, file = patch_file,
            keys = c("site", "species", "variant"))
}

#-------------------------------------------------------------------------------
# What it found

cat("\n--------------------------------------------------------------------\n")
cat("share of the day surface in urban + suburban cells (%), variant ",
    head_variant, "\n", sep = "")
print(dcast(arr[variant == head_variant],
            site + species_ebird_2024 ~ day,
            value.var = "share_built")[, lapply(.SD, function(x)
              if (is.numeric(x)) signif(100 * x, 3) else x)])
cat("\nfirst day the urban share passes each level (and whether it stays there):\n")
print(first[variant == head_variant & !is.na(first_day),
            .(site, species_ebird_2024, level, first_day, last_day, sustained)])
if (!nrow(first[variant == head_variant & !is.na(first_day)]))
  cat("  none of the levels is ever passed under this variant\n")

#-------------------------------------------------------------------------------
# Figure: the maps of the headline variant, the share curves, the towns

if (make_fig) for (fg in figs) {
  cs <- fg$cs; days <- fg$days; outline <- fg$outline
  tryCatch({
    a <- arr[site == cs$site & species == cs$species]
    # the window of the maps: the box holding 99 % of the headline variant, so
    # the towns near the source are not a few pixels wide. The thin tail of the
    # kernel reaches the cut and would otherwise set the frame (as in 06).
    win <- hdr_window(rl = Filter(Negate(is.null), fg$head_r), q = 0.99)
    if (is.null(win) && !is.null(outline)) win <- ext(outline)
    maps <- lapply(seq_along(days), function(j) {
      r <- fg$head_r[[j]]
      if (is.null(r)) return(NULL)
      ad <- a[variant == head_variant & day == days[j]]
      # a day on which the weight is 0 has no surface and no share to report -
      # the latent period has not run out yet, and saying "NA %" invites the
      # reading that something failed
      urban_panel(r = r,
                  title = if (is.na(ad$share_urban))
                    sprintf("Day %d\nno infectious bird yet", days[j]) else
                    sprintf("Day %d\nurban %.2f %% · urban + suburban %.2f %%",
                            days[j], 100 * ad$share_urban, 100 * ad$share_built),
                  lims = prob_lims_species, win = win, outline = outline,
                  land = land, centre = c(cs$lon, cs$lat), mark_start = (j == 1),
                  # the surface drawn is the _prob_ one since 2026-12-28, so
                  # the bar's "1 in N" labels and its title agree: both are a
                  # chance. Before that the numbers were bird-days and the
                  # title had to say so against the tick labels.
                  fill_name = if (grepl("viremia", head_variant))
                    prob_fill_name() else
                    prob_fill_name(what = "the bird being"))
    })
    maps <- Filter(Negate(is.null), maps)

    # SHARES of the one variant, one line per zone. The share of this variant is
    # the share of variant 2 as well: W(s,d) is one scalar a day for one species
    # and cancels out of a fraction - see the header.
    # THE VARIANT IS NO LONGER NAMED in the panel (2026-12-29, Anne Scharf):
    # 08 measures one, so the legend had a single entry and
    # "kernel_hsm_viremia" is a word from the code. Every row of the CSV
    # carries it.
    p_share <- zone_curve(
      arr = a, title = "Share of the surface by degree of urbanisation",
      subtitle = "of the day's whole surface, class by class",
      show_variant = FALSE,
      y_label = "% of the day's surface")

    # PANEL C IS A PROBABILITY (Anne Scharf, 2026-12-29, "also update panel C
    # in 8" - the same change 09's panel C had the same day, question 7.23).
    #
    # The surface this script measures is ONE bird's own probability surface,
    # so summing it over the urban cells is already the chance that bird is in
    # SOME urban cell that day: a bird is in exactly one cell, so the cells of
    # a class are mutually exclusive for it. No per-species table and no
    # abundance are needed - see zone_probs_one() in 00_urban_functions.R.
    #
    # IT IS THE ONE-BIRD READING, and that is the difference from 09, whose
    # panel C counts every bird of the community through the eBird index. 08
    # follows a single infected individual and must not invent a population
    # for it, so the title says whose chance it is. The three classes are
    # separate lines, as in 09: the gradient from rural to urban is the point.
    #
    # A variant measured on a surface that is not a probability (the absolute
    # one, expected infectious bird-days) gets the old summed curve back, from
    # the shared zone_mass_curve().
    # ONE KEY FOR B AND C, BETWEEN THEM (Anne Scharf, 2026-12-29: "Panel B and
    # C can share the legend, but it needs to be clear"). The three classes
    # carry a colour as well as a dash now (zone_colours), so one key serves
    # both panels; it is panel B's, which ggplot puts at B's RIGHT edge - that
    # is, between the two - and C's copy is dropped here. patchwork's
    # guides = "collect" was tried first and is wrong: it floats the key to the
    # end of the whole row, past panel E, where it belongs to nothing.
    zp1 <- zone_probs_one(arr = a)
    infectious <- grepl("viremia", head_variant)
    p_mass <- if (!is.null(zp1)) zone_prob_curve(
      zp = zp1,
      title = if (infectious) "The chance this infectious bird is in town" else
        "The chance this bird is in town",
      subtitle = paste("ONE infected bird - the bird this script follows -",
                       "class by class; 09's panel C is the same quantity",
                       "for the whole community"),
      y_label = if (infectious) "probability the infectious bird is there" else
        "probability the bird is there",
      # ONE bird: its chance of being over a town is a few per cent by
      # construction, so the axis is the data's own range. 09's community,
      # counted through its abundances, keeps the full 0-1 range because it
      # saturates - the two panels are the same quantity on two scales, and
      # only the axis says so.
      fixed_scale = FALSE)
    else zone_mass_curve(
      arr = a, title = "How much infectiousness is in town",
      subtitle = "the same sums undivided, for ONE infected bird",
      y_label = sprintf("summed %s", vunit_of(head_variant)))
    p_mass <- p_mass + theme(legend.position = "none")

    # THE DAY OF THE BAR CHART is the day the most of the surface is in a
    # built-up area, not simply the last one: the last day of a viraemic window
    # can be a sliver of a day (f(s,d) is a part day at the end), and a chart of
    # it says the towns hold almost nothing when the day before they held most.
    # mass_built is a sum and is 0, never NA, when nothing is in town: pick the
    # peak only if there IS something, otherwise the last day (2026-12-27 - the
    # old guard could not fire and titled an empty chart "day 1")
    peak <- if (any(a$mass_built > 0, na.rm = TRUE))
      a[which.max(mass_built), day] else max(days)
    # THE HEAD VARIANT'S ROWS ONLY (fixed 2026-12-29, the same defect as in
    # 09): the variant was left out of this filter, so a patch table that still
    # holds an older variant's rows - urban_patches_species.csv keeps every
    # variant ever measured - drew THAT variant's patches under this variant's
    # title, and without the place names, which only rows measured since today
    # carry.
    pt <- patch[site == cs$site & species == cs$species & day == peak &
                  variant == head_variant]
    p_patch <- patch_bars(
      pt = pt[seq_len(min(n_bars, .N))],
      title = sprintf("The urban and suburban areas holding most, day %d", peak),
      subtitle = "one connected urban/suburban patch per bar",
      unit_label = vunit_of(head_variant))

    p_maps <- wrap_plots(maps, nrow = 1, guides = "collect")

    # THE BOTTOM ROW USES THE WHOLE WIDTH (Anne Scharf, 2026-12-29: "use the
    # space"). Stacked plainly, patchwork aligns the rows in one grid and holds
    # the maps' colour-bar column empty under them, squeezing the panels into
    # what is left. wrap_elements() makes the row one element with its own
    # layout, which fills the page width; the row stops aligning column-by-
    # column with the maps above, which it never needed to.
    g <- wrap_plots(list(p_maps,
                         wrap_elements(full = (p_share | p_mass | p_patch))),
                    ncol = 1, heights = c(1, 0.8)) +
      plot_annotation(
        title = sprintf("%s at %s - how soon is the virus in an urban or suburban area?",
                        cs$species_ebird_2024, cs$site),
        subtitle = sprintf(paste0(
          "maps: start pixel at %.4f, %.4f (red cross on day 1; the ",
          "pixel is the same on every day) | %s | ",
          "suitability set %s, month %02d | blue outlines = urban and suburban (GHS-SMOD %d)\n",
          "zoomed to the box holding 99 %% of the surface; the colour bar is the FIXED range ",
          "of 06, so these panels and 06's are the same colours\n",
          "degree of urbanisation (GHS-SMOD, the EU/UN DEGURBA standard): urban = ",
          "SMOD 30 (urban centre), suburban = 21-23 (urban cluster), rural = 12-13. ",
          "Classes 10 (water) and 11 (very low density) are in no class. ",
          "Grey is sea, outside the range, or no surface at all\n",
          "There is no arrival date: the model gives a probability, so \"reached\" is only ",
          "defined against a level - the grey lines. A bird in a town is not an outbreak: ",
          "that also needs mosquitoes."),
          cs$lon, cs$lat, cs$date, cs$hsm_set, cs$hsm_month, ghsl_epoch),
        theme = theme(plot.title = element_text(face = "bold", size = 15),
                      plot.subtitle = element_text(size = 10)))
    f <- file.path(out_dir, sprintf("%s__%s_urban.png", tag(cs$site), tag(cs$species)))
    # the bottom row needs ~6 in a panel; at 4 maps the old floor of 16 in gave
    # 5.3 and cut the bar chart's subtitle mid-word (fixed 2026-12-27)
    ggsave(f, g, width = max(18.5, 3.4 * length(maps) + 2.4), height = 10.5,
           dpi = 150, bg = "white", limitsize = FALSE)
    message("  saved: ", f)

    # EVERY PANEL ALSO ON ITS OWN (Anne Scharf, 2026-12-29, as in 09). The
    # combined sheet is for reading the whole story at once; a talk or a paper
    # takes one panel, and cropping it out of an 18-inch PNG loses its
    # resolution. The letters are the ones the panels are referred to by:
    # A the day maps, B the zone shares, C the amount in town, D the named
    # built-up patches.
    panel_dir <- file.path(out_dir, "panels")
    dir.create(panel_dir, recursive = TRUE, showWarnings = FALSE)
    stem <- sprintf("%s__%s", tag(cs$site), tag(cs$species))
    one <- list(
      list(key = "A_maps", p = p_maps,
           w = max(8, 3.4 * length(maps) + 1.6), h = 4.6),
      list(key = "B_zone_shares",    p = p_share, w = 7.5, h = 5.0),
      list(key = "C_amount_in_town", p = p_mass,  w = 7.5, h = 5.0),
      list(key = "D_built_up_areas", p = p_patch, w = 8.0, h = 5.0))
    for (o in one) {
      fp <- file.path(panel_dir, sprintf("%s_%s.png", stem, o$key))
      ggsave(fp, o$p, width = o$w, height = o$h, dpi = 150, bg = "white",
             limitsize = FALSE)
    }
    message("  saved: ", length(one), " single panels in ", panel_dir)
  }, error = function(e)
    warning("the figure for ", cs$species, " at ", cs$site,
            " could not be drawn (", conditionMessage(e), ") - the tables are written"))
  gc(verbose = FALSE)
}

cat("\nwritten to ", out_dir, "\n", sep = "")
