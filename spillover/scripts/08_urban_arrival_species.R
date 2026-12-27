### E4Warning
### Spillover
### 08 - When does ONE species carry the virus into a built-up area?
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
###   ONE VARIANT ONLY: kernel + habitat + viraemia, 06's fullest chain
###   (decision 2026-12-27, Anne Scharf). The other three of 06 are not measured
###   and not drawn. Nothing is lost on the SHARES by leaving variants 3 and 4
###   out: for a single species variants 3 and 4 are variants 1 and 2 multiplied
###   by ONE SCALAR PER DAY, W(s,d), so their shares are identical to those of 1
###   and 2 and only the MASS differs - for one bird the epidemiology decides HOW
###   MUCH infectiousness arrives, the kernel and the habitat decide WHERE. What
###   IS given up is the comparison with the kernel-only chain, i.e. what the
###   suitability layer does to urban arrival; `--variant=` still measures any
###   one of the four if that comparison is wanted again. (In 09 the shares do
###   differ between variants, because there the weight is per species.)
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
###       and a susceptible host there (open questions 5.1, 5.2).
###
###   Input : spillover/results/spread/spread_stats.csv                   (06)
###           spillover/results/spread/{site}__{pixel}/{species}/
###             {variant}_reach_day{d}.tif                                (06)
###           spillover/results/urban/ghsl_smod_{epoch}.tif               (01)
###           spillover/results/urban/ghsl_pop_{epoch}.tif                (01, optional)
###           spillover/data/europe/Europe.gpkg                 (the map outline)
###   Output: into spillover/results/urban_arrival/
###             urban_arrival_species.csv    one row per site, species, variant, day
###             urban_first_day_species.csv  the levels, and whether they stay passed
###             urban_patches_species.csv    the towns holding the most, per day
###             {site}__{species}_urban.png
###
###   Options:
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
###   Rscript spillover/scripts/08_urban_arrival_species.R --sites=Haringvliet
###   Rscript spillover/scripts/08_urban_arrival_species.R --species="Ciconia nigra"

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
out_dir    <- file.path("spillover", "results", "urban_arrival")
eu_file    <- file.path("spillover", "data", "europe", "Europe.gpkg")

# THE ONE VARIANT this script measures and draws: everything the model has for a
# single species. 06 writes four; the other three are left on disk untouched
# (decision 2026-12-27). `vlab` keeps all four names so --variant= can still
# pick one of them.
head_variant <- "kernel_hsm_viremia"
vlab <- c(kernel = "1 kernel only", kernel_hsm = "2 kernel + habitat",
          kernel_viremia = "3 kernel + viraemia",
          kernel_hsm_viremia = "4 kernel + habitat + viraemia")
n_patches <- 10L
# what ONE unit of a variant is: variants 1-2 are a probability for one infected
# bird (each day's surface sums to 1), 3-4 are that probability weighted by
# W(s,d) and so are expected infectious bird-days. Used on the panel labels, so
# --variant= relabels the figure instead of mislabelling it.
vunit_of <- function(vr) if (grepl("viremia", vr))
  "expected infectious bird-days" else "probability (one infected bird)"

.args <- commandArgs(trailingOnly = TRUE)
.arg  <- function(name, default) {
  hit <- grep(sprintf("^--%s=", name), .args, value = TRUE)
  if (length(hit)) sub(sprintf("^--%s=", name), "", hit[length(hit)]) else default
}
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
# the same start tag 06 writes its folders with - the pixel is in the path
# because 05 run with another season or threshold chooses another pixel
start_tag <- function(xy) sprintf("p%+d_%+d", round(xy[1] * 1e4), round(xy[2] * 1e4))

#-------------------------------------------------------------------------------
# What 06 produced

stats_file <- file.path(spread_dir, "spread_stats.csv")
if (!file.exists(stats_file))
  stop("06_species_spread.R has not been run: ", stats_file, " is missing")
st <- fread(stats_file, colClasses = c(date = "character", week_from_03 = "character"))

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

cases <- unique(st[, .(site, species, species_ebird_2024, lon, lat, date,
                       hsm_set, hsm_month)])
cat("measuring the urban arrival of ", nrow(cases), " species-site pair(s)\n", sep = "")

land <- if (file.exists(eu_file)) vect(eu_file) else NULL

ras_file <- function(cs, variant, d)
  file.path(spread_dir, sprintf("%s__%s", tag(cs$site), start_tag(c(cs$lon, cs$lat))),
            tag(cs$species), sprintf("%s_reach_day%d.tif", variant, d))

#-------------------------------------------------------------------------------
# One species at one site

arr <- list(); patch <- list(); figs <- list()
for (k in seq_len(nrow(cases))) {
  cs <- cases[k]
  days <- sort(unique(st[site == cs$site & species == cs$species, day]))
  vrs  <- intersect(head_variant, unique(st[site == cs$site & species == cs$species,
                                            variant]))
  if (!length(vrs)) {
    warning("06 has no ", head_variant, " for ", cs$species, " at ", cs$site)
    next
  }
  files <- unlist(lapply(vrs, function(v) vapply(days, function(d) ras_file(cs, v, d), "")))
  if (!any(file.exists(files))) {
    warning("no day surfaces on disk for ", cs$species, " at ", cs$site,
            " - run 06 again (its rasters are what this script measures)")
    next
  }
  # ONE window and ONE context for the whole case: every variant and every day
  # is measured on the same cells, so the numbers of two panels can be compared
  win <- window_of(files)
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

  head_r <- vector("list", length(days))
  for (vr in vrs) for (d in days) {
    f <- ras_file(cs, vr, d)
    if (!file.exists(f)) next
    r <- rast(f)
    v <- on_window(r = r, ctx = ctx)
    arr[[length(arr) + 1]] <- cbind(
      data.table(site = cs$site, species = cs$species,
                 species_ebird_2024 = cs$species_ebird_2024,
                 variant = vr, day = d,
                 unit = vunit_of(vr)),
      urban_row(v = v, ctx = ctx))
    if (vr == head_variant) {
      head_r[[which(days == d)]] <- r
      pr <- patch_rows(v = v, ctx = ctx, n = n_patches)
      if (!is.null(pr))
        patch[[length(patch) + 1]] <- cbind(
          data.table(site = cs$site, species = cs$species,
                     species_ebird_2024 = cs$species_ebird_2024,
                     variant = vr, day = d), pr)
    }
  }
  figs[[length(figs) + 1]] <- list(cs = cs, ctx = ctx, days = days,
                                   head_r = head_r)
  gc(verbose = FALSE)
}
if (!length(arr)) stop("nothing could be measured - are 06's rasters on disk?")

arr <- rbindlist(arr)
setorder(arr, site, species, variant, day)
fwrite(arr, file.path(out_dir, "urban_arrival_species.csv"))

first <- first_day_table(arr = arr, by = c("site", "species", "species_ebird_2024",
                                           "variant"))
fwrite(first, file.path(out_dir, "urban_first_day_species.csv"))

patch <- if (length(patch)) rbindlist(patch) else
  data.table(site = character(), species = character(),
             species_ebird_2024 = character(), variant = character(),
             day = integer(), pid = integer(), mass = numeric(),
             dist_km = numeric(), km2 = numeric(), people = numeric(),
             lon = numeric(), lat = numeric())
fwrite(patch, file.path(out_dir, "urban_patches_species.csv"))

#-------------------------------------------------------------------------------
# What it found

cat("\n--------------------------------------------------------------------\n")
cat("share of the day surface in built-up cells (%), variant ", head_variant, "\n", sep = "")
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
  cs <- fg$cs; ctx <- fg$ctx; days <- fg$days
  tryCatch({
    a <- arr[site == cs$site & species == cs$species]
    outline <- urban_outline(ctx = ctx)
    # the window of the maps: the box holding 99 % of the headline variant, so
    # the towns near the source are not a few pixels wide. The thin tail of the
    # kernel reaches the cut and would otherwise set the frame (as in 06).
    win <- hdr_window(rl = Filter(Negate(is.null), fg$head_r), q = 0.99)
    if (is.null(win)) win <- ctx$win
    maps <- lapply(seq_along(days), function(j) {
      r <- fg$head_r[[j]]
      if (is.null(r)) return(NULL)
      ad <- a[variant == head_variant & day == days[j]]
      # a day on which the weight is 0 has no surface and no share to report -
      # the latent period has not run out yet, and saying "NA %" invites the
      # reading that something failed
      urban_panel(r = r,
                  title = if (is.na(ad$share_urban))
                    sprintf("day %d\nno infectious bird yet", days[j]) else
                    sprintf("day %d\nurban %.2f %% · built-up %.2f %%",
                            days[j], 100 * ad$share_urban, 100 * ad$share_built),
                  lims = prob_lims_species, win = win, outline = outline,
                  land = land, centre = c(cs$lon, cs$lat), mark_start = (j == 1))
    })
    maps <- Filter(Negate(is.null), maps)

    # SHARES of the one variant, one line per zone. The share of this variant is
    # the share of variant 2 as well: W(s,d) is one scalar a day for one species
    # and cancels out of a fraction - see the header.
    p_share <- zone_curve(
      arr = a, title = "Share of the surface in built-up cells",
      subtitle = sprintf("variant %s", head_variant),
      variant_labels = vlab[head_variant])

    # MASS: what the viraemic weight decides - how much infectiousness is in town
    am <- melt(a, id.vars = "day",
               measure.vars = c("mass_urban", "mass_suburban"),
               variable.name = "zone", value.name = "mass")
    am[, zone := factor(zone, levels = c("mass_urban", "mass_suburban"),
                        labels = c("urban", "suburban"))]
    p_mass <- ggplot(am, aes(x = day, y = mass, linetype = zone)) +
      geom_line(linewidth = 0.8, colour = "#1b64be") +
      geom_point(size = 1.6, colour = "#1b64be") +
      scale_x_continuous(breaks = days) +
      labs(title = "How much infectiousness is in town",
           subtitle = sprintf("%s, of ONE infected bird", vunit_of(head_variant)),
           x = "day post-infection", y = NULL, linetype = NULL) +
      theme_minimal(base_size = 11) +
      theme(panel.grid.minor = element_blank(), legend.position = "right",
            plot.title = element_text(face = "bold", size = 12),
            plot.subtitle = element_text(size = 9, colour = "grey30"))

    # THE DAY OF THE BAR CHART is the day the most of the surface is in a
    # built-up area, not simply the last one: the last day of a viraemic window
    # can be a sliver of a day (f(s,d) is a part day at the end), and a chart of
    # it says the towns hold almost nothing when the day before they held most.
    peak <- a[variant == head_variant & !is.na(mass_built)][which.max(mass_built), day]
    if (!length(peak)) peak <- max(days)
    pt <- patch[site == cs$site & species == cs$species & day == peak]
    p_patch <- patch_bars(
      pt = pt[seq_len(min(8, .N))],
      title = sprintf("The built-up areas holding most, day %d", peak),
      subtitle = "one connected urban/suburban patch per bar - the day with the most in town",
      unit_label = vunit_of(head_variant))

    g <- wrap_plots(list(wrap_plots(maps, nrow = 1, guides = "collect"),
                         (p_share | p_mass | p_patch)),
                    ncol = 1, heights = c(1, 0.8)) +
      plot_annotation(
        title = sprintf("%s at %s - how soon is the virus in a built-up area?",
                        cs$species_ebird_2024, cs$site),
        subtitle = sprintf(paste0(
          "maps: variant %s, one pixel at %.4f, %.4f (red cross, day 1) | %s | ",
          "suitability set %s, month %02d | blue outlines = urban and suburban (GHS-SMOD %d)\n",
          "zoomed to the box holding 99 %% of the surface; the colour bar is the FIXED range ",
          "of 06, so these panels and 06's are the same colours\n",
          "urban = SMOD 30 (urban centre), suburban = 21-23 (urban cluster), rural = 12-13. ",
          "Classes 10 (water) and 11 (very low density) are in no zone\n",
          "There is no arrival date: the model gives a probability, so \"reached\" is only ",
          "defined against a level - the grey lines. A bird in a town is not an outbreak: ",
          "that also needs mosquitoes."),
          head_variant, cs$lon, cs$lat, cs$date, cs$hsm_set, cs$hsm_month, ghsl_epoch),
        theme = theme(plot.title = element_text(face = "bold", size = 15),
                      plot.subtitle = element_text(size = 10)))
    f <- file.path(out_dir, sprintf("%s__%s_urban.png", tag(cs$site), tag(cs$species)))
    ggsave(f, g, width = max(16, 3.4 * length(maps) + 2.4), height = 10.5,
           dpi = 150, bg = "white", limitsize = FALSE)
    message("  saved: ", f)
  }, error = function(e)
    warning("the figure for ", cs$species, " at ", cs$site,
            " could not be drawn (", conditionMessage(e), ") - the tables are written"))
  gc(verbose = FALSE)
}

cat("\nwritten to ", out_dir, "\n", sep = "")
