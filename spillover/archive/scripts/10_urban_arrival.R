### E4Warning
### Spillover
### 10 - When does the virus reach urban areas? Urban arrival per day
### Authors: Anne K Scharf
###
### Summary:
###   Takes the day surfaces of 07 (per species) and 09 (community) and asks how
###   much of the dispersing community is in urban and suburban cells on each day,
###   where it gets there first, and how many people live there.
###
###   There is no arrival DATE: the model gives a probability surface, so "the
###   virus has reached a city" is only defined against a stated level. The script
###   therefore reports
###     P_urban(n)    share of the day-n surface that lies on urban cells
###     P_suburban(n) the same for suburban cells
###     P_rural(n)    the same for rural (settled countryside) cells
###     first day P_urban >= each level in `urban_levels` (named in the output)
###     exposure(n)   sum over cells of P(cell) x people(cell) - "how many people
###                   live where the birds are" (needs the GHS-POP layer of 02)
###     the urban patches with the most probability, with distance from the wetland
###   all of it per species as well as for the community, because which species
###   carries the virus into town decides what one would do about it.
###
###   Urban definition: `urban_source` in 00_settings.R, either the GHSL degree of
###   urbanisation (02) or a stand-in built from the Esri built-up shares. The
###   stand-in needs a patch rule, because a plain threshold makes every hamlet
###   "urban" (Doñana window, built >= 20 %: 1871 patches, of which 115 hold
###   >= 20 km² of built area). See spillover/docs/archive/urban_arrival_proposal.md.
###
###   Two things the numbers do NOT say:
###     - the daily habitat weighting suppresses urban arrival by construction
###       (wetland birds have low suitability in cities); the species that matter
###       for spillover are the bridge species that use both (house sparrow,
###       blackbird, magpie), only some of which have a fitted kernel
###     - a bird in a city is not an outbreak: that needs a competent mosquito and
###       a susceptible host there (open questions 5.1, 5.2)
###
###   Input : community/community_{weights}_{fit}_hsm{set}_{MM}_day{n}.tif of the run (09)
###           days/conv_{species}_*_day{n}.tif of the run (07)
###           spillover/results/urban/ghsl_smod_{epoch}.tif + ghsl_pop_{epoch}.tif (02)
###             or hsm/data/env/landcover_annual_classes/built_{year}.tif (Esri stand-in,
###             outside the spillover data set - comparison only)
###           spillover/results/layers/{region}/ramsar_wet*_cells.csv (03)
###   Output: the tables and the figure depend on the dispersal run and go into its
###           run folder, spillover/results/kernels/{region}/{run_hash}/urban/:
###             urban_arrival_{fit}_{source}_{weights}.csv
###             urban_first_day_{fit}_{source}_{weights}.csv
###             urban_patches_{fit}_{source}_{weights}.csv
###             urban_arrival_{fit}_{source}_{weights}.png
###           the mask depends only on the region and is shared by every run:
###             spillover/results/urban/{region}/urban_mask_{source}_{classes}.tif
###             ({classes} = a hash of the class thresholds, urban_mask_file())
###             (1 urban, 2 suburban, 3 rural)
###
### HPC: No for one outbreak site. The urban mask is built once per region and
###   reused, so repeated runs are quick.
###
### Run from the project folder (e4w), after 01, 07, 09 and (for the GHSL source) 02:
###   Rscript spillover/scripts/10_urban_arrival.R 2020
###   Rscript spillover/scripts/10_urban_arrival.R 2020 --weights=ap
###   (--weights= picks which community the arrival is measured on, and is part of
###    every output name)

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
  library(terra)
  library(tidyterra)
})

# the year is the first plain argument (the LAND-COVER year, not the outbreak
# date - that is `date` in the site's entry); --site= and --date= are skipped
args <- grep(pattern = "^--", x = commandArgs(trailingOnly = TRUE),
             value = TRUE, invert = TRUE)
yr <- if (length(args) >= 1) as.integer(args[1]) else 2020L

# species, site_pattern, sl_var, nsd_filter, n_days, urban_source, urban_extent,
# urban_smod, suburb_smod, rural_smod, urban_built_pct, urban_min_km2, suburb_min_km2,
# urban_levels, ghsl_epoch, directions, days_dir, com_dir, urban_dir, ghsl_dir, lc_dir,
# out_dir, eu_file: 00_settings.R
# Which run folder this step writes into: see "ONE RUN = ONE FOLDER" in
# 00_settings.R. "attach" = join the newest run with these settings (--run=ID to pick another)
run_role <- "attach"
run_needs <- c("community")   # the run must already hold this
source(file.path("spillover", "scripts", "00_settings.R"))
# one line in the run folder's run_log.csv: what made it, when, with which
# arguments (00_settings.R, "ONE RUN = ONE FOLDER")
log_run_step("10_urban_arrival.R")
source(file.path("spillover", "scripts", "00_kernel_functions.R"))   # select_site(), species_palette()

dir.create(urban_dir, recursive = TRUE, showWarnings = FALSE)   # the derived mask
dir.create(arr_dir, recursive = TRUE, showWarnings = FALSE)     # this script's results
# src_tag names the SOURCE of the urban layer; the mask file name additionally
# carries the classification that built it, because the mask is cached and reused
# whenever its geometry matches - changing urban_smod would otherwise silently
# reuse the old mask. Both come from 00_settings.R so that 11 reads the same name
# this script writes.
src_tag <- urban_src_tag()

# The community file carries the suitability set and month, so a run for another
# month cannot be paired with this one by accident.
# ... and the weighting tag (08, applied by 09), so an urban arrival computed from
# the step-1 community cannot be confused with an abundance-weighted one.
wtag <- weight_tag()
com_file <- function(dd) file.path(com_dir, sprintf("community_%s_%s_hsm%s_%02d_day%d.tif",
                                                    wtag, fit_id, hsm_set, hsm_month, dd))
sp_file  <- function(sp, dd) file.path(days_dir, sprintf("conv_%s_%s_hsm%s_%02d_day%d.tif",
                                                         gsub(" ", "_", sp), fit_id,
                                                         hsm_set, hsm_month, dd))
# Species without day surfaces are DROPPED with a warning, as 07 and 09 do. This script used
# to stop, which at the full species count would halt every run for the species
# that have no kernel.
# Days per species: with use_epi each species was propagated for its own
# infectious window (07), so it must not be required to have surfaces beyond it.
days_sp <- if (use_epi) epi_days(sp = species) else
                        stats::setNames(rep(n_days, length(species)), species)
has_days <- vapply(species, function(sp) all(file.exists(
  vapply(seq_len(days_sp[[sp]]), function(d) sp_file(sp, d), ""))), logical(1))
if (any(!has_days))
  warning("no day surfaces (run 07): ", paste(species[!has_days], collapse = ", "))
species <- species[has_days]
if (!length(species)) stop("no species has day surfaces - run 07 first")
days_sp    <- days_sp[species]
n_days_run <- max(days_sp)          # the community runs as long as its longest species
com_need <- vapply(seq_len(n_days_run), com_file, "")
if (any(!file.exists(com_need)))
  stop("run 09 first; missing: ", paste(com_need[!file.exists(com_need)], collapse = ", "))

# Written HERE, not before the species list is filtered: run_settings.csv is now
# overwritten by whichever step writes last, so a step must not record a species
# list it has not actually measured. Writing it at the top of the script made 10
# claim the full 99 and overwrite 09's correct count of what really ran.
write_run_settings(dir = run_dir, settings = run_settings, hash = run_hash,
                   extra = list(n_species = length(species),
                                species_hash = hash_of(sort(species)),
                                urban_source = urban_source, ghsl_epoch = ghsl_epoch,
                                urban_built_pct = urban_built_pct,
                                urban_min_km2 = urban_min_km2,
                                suburb_min_km2 = suburb_min_km2))

#-------------------------------------------------------------------------------
# Urban / suburban / rural mask on the ~1 km grid
# (1 = urban, 2 = suburban, 3 = rural, NA = none of the three)

mask_file <- urban_mask_file()
pop_file  <- file.path(ghsl_dir, sprintf("ghsl_pop_%d.tif", ghsl_epoch))

build_mask <- function(tmpl) {
  if (urban_source == "ghsl") {
    f <- file.path(ghsl_dir, sprintf("ghsl_smod_%d.tif", ghsl_epoch))
    if (!file.exists(f)) stop("missing ", f, " - run 02 first, or set urban_source <- \"esri\"")
    smod <- crop(rast(f), tmpl)
    m <- classify(smod, rbind(cbind(urban_smod, 1), cbind(suburb_smod, 2),
                              cbind(rural_smod, 3)), others = NA)
  } else {
    f <- file.path(lc_dir, sprintf("built_%d.tif", yr))
    if (!file.exists(f)) stop("missing ", f)
    b <- crop(rast(f), tmpl) / 100                     # INT2U 0-10000 -> % of cell
    cand <- b >= urban_built_pct
    cand[cand == 0] <- NA
    pch <- patches(cand, directions = directions)
    # built area of each patch (km²): share x cell area, summed
    ar <- zonal(b / 100 * cellSize(b, unit = "km"), pch, fun = "sum", na.rm = TRUE)
    names(ar) <- c("id", "built_km2")
    # the stand-in has no DEGURBA rural class: built patches too small to be a
    # town stand in for it, so class 3 is "settled countryside", as in the GHSL
    m <- classify(pch, cbind(ar$id,
                             ifelse(ar$built_km2 >= urban_min_km2, 1,
                                    ifelse(ar$built_km2 >= suburb_min_km2, 2, 3))),
                  others = NA)
  }
  names(m) <- "urban_class"
  m
}

# the mask must cover the largest day surface
tmpl <- rast(com_file(n_days_run))
if (file.exists(mask_file) &&
    tryCatch(compareGeom(rast(mask_file), tmpl, stopOnError = FALSE), error = function(e) FALSE)) {
  um <- rast(mask_file)
  cat("urban mask: reusing", mask_file, "\n")
} else {
  cat("urban mask: building from source \"", urban_source, "\"\n", sep = "")
  um <- build_mask(tmpl)
  writeRaster(um, mask_file, overwrite = TRUE, datatype = "INT1U")
}
um_v <- values(um, mat = FALSE)
is_urb <- !is.na(um_v) & um_v == 1
is_sub <- !is.na(um_v) & um_v == 2
is_rur <- !is.na(um_v) & um_v == 3
area_v <- values(cellSize(um, unit = "km"), mat = FALSE)
cat(sprintf(paste0("  urban: %d cells (%.0f km²), suburban: %d cells (%.0f km²),",
                   " rural: %d cells (%.0f km²)\n"),
            sum(is_urb), sum(area_v[is_urb]), sum(is_sub), sum(area_v[is_sub]),
            sum(is_rur), sum(area_v[is_rur])))

# people per cell (optional)
pop_v <- NULL
if (file.exists(pop_file)) {
  # without this, a population layer that cropped to a different cell count would
  # recycle silently against the surface in `sum(v * pop_v)` and give a plausible
  # but wrong number of people
  pop_r <- crop(x = rast(x = pop_file), y = um)
  if (!compareGeom(x = pop_r, y = um, stopOnError = FALSE))
    stop("the population layer does not land on the community grid after cropping - ",
         "rebuild it with 02")
  pop_v <- values(pop_r, mat = FALSE)
  pop_v[is.na(pop_v)] <- 0
  cat(sprintf("  population layer: %.1f million people in the window\n", sum(pop_v) / 1e6))
} else {
  cat("  no population layer (run 02) - exposure columns will be NA\n")
}

# distance (km) from the outbreak wetland, for the patch table
cells <- fread(file.path(out_dir, sprintf("ramsar_wet%s_%s_cells.csv",
                                          wet_min_share_pct, wet_tag(yr))))
cells <- select_site(cells = cells, id = site_id, pattern = site_pattern)
site_name <- cells$site[1]
s_r <- rast(um)
s_cells <- cellFromXY(object = s_r, xy = as.matrix(cells[, .(lon, lat)]))
s_r[s_cells[!is.na(s_cells)]] <- 1
d_v <- values(distance(s_r), mat = FALSE) / 1000

# urban patches (connected urban or suburban cells), for "which town first".
# Rural cells are left out on purpose: they would merge the towns into one patch.
pid <- patches(classify(um, cbind(c(1, 2), c(1, 1)), others = NA), directions = directions)
pid_v <- values(pid, mat = FALSE)

#-------------------------------------------------------------------------------
# Per day: share of the surface on urban / suburban / rural cells

on_grid <- function(f) {
  v <- values(extend(crop(rast(f), um, snap = "near"), um, snap = "near"), mat = FALSE)
  v[is.na(v)] <- 0
  v
}

who <- c("community", species)
arr <- rbindlist(lapply(seq_len(n_days_run), function(dd) {
  # the community always exists; a species only on the days it was propagated for
  # (with use_epi that is its own infectious window, so the shorter-lived species
  # simply stop appearing)
  who_d <- c("community", species[days_sp[species] >= dd])
  rbindlist(lapply(who_d, function(w) {
    v <- on_grid(if (w == "community") com_file(dd) else sp_file(w, dd))
    data.table(day = dd, who = w,
               p_urban    = sum(v[is_urb]),
               p_suburban = sum(v[is_sub]),
               p_rural    = sum(v[is_rur]),
               p_built_any = sum(v[is_urb | is_sub]),
               exposure_people = if (is.null(pop_v)) NA_real_ else sum(v * pop_v),
               dist_nearest_urban_km = if (any(v[is_urb] > 0)) min(d_v[is_urb][v[is_urb] > 0]) else NA_real_)
  }))
}))
fwrite(arr, file.path(arr_dir, sprintf("urban_arrival_%s_%s_%s.csv", fit_id, src_tag, wtag)))
print(arr[who == "community"])

# First day each level is passed, and whether it STAYS passed. P(urban) is not
# monotone: a species with a lot of urban probability leaves the community when
# its infectious window closes, and the community share drops back below the
# level it had crossed. It was seen at Donana on the runs of December 2026 (the
# community crossed 0.1 % on day 3 and fell back under it later), and the point
# does not depend on those numbers, which were measured under the simulated
# epidemiology. "Reached a town on day 3" with no qualifier reads as an arrival
# that holds, so the last day above the level travels with the first.
first <- rbindlist(lapply(who, function(w) rbindlist(lapply(urban_levels, function(L) {
  d <- arr[who == w & p_urban >= L, day]
  data.table(who = w, level = L,
             first_day   = if (length(d)) min(d) else NA_integer_,
             last_day    = if (length(d)) max(d) else NA_integer_,
             days_above  = length(d),
             sustained   = length(d) > 0 && identical(sort(d), seq(min(d), max(d))) &&
                             max(d) == max(arr[who == w]$day))
}))))
# written, not only printed: this is the quantity the whole step is named after
fwrite(first, file.path(arr_dir, sprintf("urban_first_day_%s_%s_%s.csv", fit_id, src_tag, wtag)))
cat("\nfirst day P(urban) reaches each level (and whether it stays there):\n")
print(first[who == "community"])
if (nrow(first[who == "community" & !is.na(first_day) & !sustained]))
  cat("NOTE: at least one level is crossed and then lost again - the community",
      "\n      changes membership from day to day, so this is not a monotone arrival.\n")

# the urban patches holding the most probability, per day (community)
patch_tab <- rbindlist(lapply(seq_len(n_days_run), function(dd) {
  v <- on_grid(com_file(dd))
  ok <- which(!is.na(pid_v) & v > 0)
  if (!length(ok)) return(NULL)
  dt <- data.table(pid = pid_v[ok], p = v[ok], d = d_v[ok],
                   pop = if (is.null(pop_v)) NA_real_ else pop_v[ok],
                   km2 = area_v[ok], cell = ok)
  top <- dt[, .(p = sum(p), dist_km = min(d), km2 = sum(km2),
                people = if (all(is.na(pop))) NA_real_ else sum(pop, na.rm = TRUE),
                cell = cell[which.max(p)]), by = pid][order(-p)][seq_len(min(10, .N))]
  xy <- xyFromCell(um, top$cell)
  cbind(data.table(day = dd), top[, .(pid, p, dist_km, km2, people)],
        data.table(lon = xy[, 1], lat = xy[, 2]))
}))
# a run whose surface never touches a built-up cell returns NULL for every day,
# and rbindlist gives back an empty table with no columns to subset on
if (!nrow(patch_tab)) {
  warning("the community surface never reaches a built-up cell - no patch table")
  patch_tab <- data.table(day = integer(), pid = integer(), p = numeric(),
                          dist_km = numeric(), km2 = numeric(), people = numeric(),
                          lon = numeric(), lat = numeric())
}
fwrite(patch_tab, file.path(arr_dir, sprintf("urban_patches_%s_%s_%s.csv", fit_id, src_tag, wtag)))
cat("\ntop urban/suburban patches on day", n_days_run, ":\n")
print(patch_tab[day == n_days_run][seq_len(min(5, .N)),
                               .(p = signif(p, 3), dist_km = round(dist_km), km2 = round(km2),
                                 people = round(people), lon = round(lon, 3), lat = round(lat, 3))])

#-------------------------------------------------------------------------------
# Figure

land  <- vect(eu_file)
# only urban and suburban are outlined on the maps: rural covers too much of
# the window to be readable as an outline
urb_poly <- as.polygons(classify(um, cbind(c(1, 2, 3), c(1, 1, NA)), others = NA),
                        dissolve = TRUE)
# Map window: the last day that HAS a surface, not simply the last day - under a
# step-2 weighting the final days can be all NA (every weight 0), and trim()
# errors on an all-NA raster. Same fix as 09_community_surface.R (2026-12-22).
com_r <- lapply(seq_len(n_days_run), function(dd) rast(com_file(dd)))
live_days <- which(vapply(com_r,
                          function(r) any(!is.na(values(r, mat = FALSE))), TRUE))
win <- if (length(live_days)) ext(trim(com_r[[max(live_days)]])) else ext(com_r[[n_days_run]])
if (!length(live_days))
  warning("no day has a surface: the maps use the full community extent as window")
start_pts <- vect(as.matrix(cells[, .(lon, lat)]), crs = "EPSG:4326")

allv <- unlist(lapply(seq_len(n_days_run), function(dd) {
  v <- values(crop(rast(com_file(dd)), win), mat = FALSE); v[!is.na(v) & v > 0]
}))
lims <- prob_lims(allv)   # fixed floor, see 00_kernel_functions.R

maps <- lapply(seq_len(n_days_run), function(dd) {
  r <- crop(rast(com_file(dd)), win)
  a <- arr[day == dd & who == "community"]
  ggplot() +
    geom_spatvector(data = crop(land, win), fill = "grey95", colour = "grey70", linewidth = 0.2) +
    geom_spatraster(data = log10(r), maxcell = 3e5) +
    scale_fill_prob(lims) +
    geom_spatvector(data = crop(urb_poly, win), fill = NA, colour = "#1b64be", linewidth = 0.25) +
    geom_spatvector(data = start_pts, colour = "cyan3", size = 0.1) +
    coord_sf(xlim = c(xmin(win), xmax(win)), ylim = c(ymin(win), ymax(win)), expand = FALSE) +
    labs(title = sprintf("Day %d  ·  %s", dd, format(day_date(dd), "%d %b")),
         subtitle = sprintf("in urban cells: %.1f %%  ·  urban + suburban: %.1f %%",
                            100 * a$p_urban, 100 * a$p_built_any),
         x = NULL, y = NULL) +
    theme_minimal(base_size = 10) +
    theme(plot.title = element_text(face = "bold"),
          plot.subtitle = element_text(size = 8, colour = "grey30"),
          axis.text = element_text(size = 6))
})

# Every species is measured, but only the community and the `map_species_max`
# species with the most urban probability are drawn in colour. Ranked on the
# species' OWN maximum over days, not on the global last day: with use_epi a
# species whose infectious window has closed is simply absent from the last day,
# so ranking there picks the species with the longest window rather than the one
# that got closest to a town. At Donana it coloured the mallard (p_urban 0.0006)
# and left the blackbird (0.0024, four times the community's best) grey.
top_who <- c("community",
             head(arr[who != "community", .(p_urban = max(p_urban, na.rm = TRUE)),
                      by = who][order(-p_urban)]$who,
                  map_species_max))
cols <- species_palette(top_who)
pl <- melt(arr, id.vars = c("day", "who"), measure.vars = c("p_urban", "p_suburban", "p_rural"),
           variable.name = "zone", value.name = "p")
pl[, zone := factor(zone, levels = c("p_urban", "p_suburban", "p_rural"),
                    labels = c("urban", "suburban", "rural"))]
pl[, shown := who %in% top_who]
p_curve <- ggplot(mapping = aes(x = day, y = 100 * p, linetype = zone)) +
  geom_hline(yintercept = 100 * urban_levels, colour = "grey85", linewidth = 0.4) +
  geom_line(data = pl[shown == FALSE], aes(group = interaction(who, zone)),
            colour = "grey85", linewidth = 0.3) +
  geom_line(data = pl[shown == TRUE], aes(colour = who), linewidth = 0.8) +
  geom_point(data = pl[shown == TRUE], size = 2.4, colour = "white") +
  geom_point(data = pl[shown == TRUE], aes(colour = who), size = 1.8) +
  # species that end the run at a similar share overprint each other, so the
  # end labels are repelled vertically instead of placed at the line's exact y
  ggrepel::geom_text_repel(
    data = pl[day == n_days_run & zone == "urban" & shown == TRUE],
    aes(label = who, colour = who), size = 3.2, show.legend = FALSE,
    direction = "y", hjust = 0, nudge_x = 0.1, segment.size = 0.25,
    segment.colour = "grey70", min.segment.length = 0, box.padding = 0.12) +
  annotate("text", x = 1, y = 100 * urban_levels, label = paste0(100 * urban_levels, " %"),
           hjust = -0.1, vjust = -0.4, size = 2.9, colour = "grey45") +
  scale_x_continuous(breaks = seq_len(n_days_run), expand = expansion(mult = c(0.03, 0.3))) +
  scale_colour_manual(values = cols, guide = "none") +
  scale_linetype_manual(values = c(urban = "solid", suburban = "dashed",
                                   rural = "dotted"), name = NULL) +
  labs(title = "Share of the dispersing community in built-up areas",
       subtitle = sprintf("urban = %s", if (urban_source == "ghsl")
         "GHS-SMOD urban centre (suburban = urban cluster, rural = SMOD 12-13)" else
         sprintf("built patch >= %g km² built area (suburban: >= %g km², rural: below that), Esri %d",
                 urban_min_km2, suburb_min_km2, yr)),
       x = "day", y = NULL) +
  scale_y_continuous(labels = function(v) paste0(v, " %")) +
  theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(), legend.position = "top",
        plot.title = element_text(face = "bold", size = 12),
        plot.subtitle = element_text(size = 9, colour = "grey30"))

pt <- patch_tab[day == n_days_run][seq_len(min(8, .N))]
pt[, lab := sprintf("%.2f°W %.2f°N\n%.0f km away", abs(lon), lat, dist_km)]
p_patch <- ggplot(pt, aes(x = reorder(lab, p), y = 100 * p)) +
  geom_col(fill = "#1b64be", width = 0.7) +
  coord_flip() +
  scale_y_continuous(labels = function(v) paste0(v, " %"), expand = expansion(mult = c(0, 0.12))) +
  labs(title = sprintf("Which built-up areas hold the most probability on day %d?", n_days_run),
       subtitle = "share of the whole community surface, per connected urban/suburban patch",
       x = NULL, y = NULL) +
  theme_minimal(base_size = 11) +
  theme(panel.grid.major.y = element_blank(), panel.grid.minor = element_blank(),
        axis.text.y = element_text(size = 8),
        plot.title = element_text(face = "bold", size = 12),
        plot.subtitle = element_text(size = 9, colour = "grey30"))

p <- wrap_plots(list(wrap_plots(maps, nrow = 1, guides = "collect"),
                     (p_curve | p_patch)), ncol = 1, heights = c(1, 0.85)) +
  plot_annotation(
    title = sprintf("How soon is the virus in a built-up area? Outbreak at %s on %s, day 1 to %d",
                    site_name, outbreak_label(), n_days_run),
    subtitle = paste0(sprintf("Community surface of %d species.\n", length(species)),
                      weight_sentence(wrap = 180), "\n",
                      "Blue outlines = urban and suburban areas, cyan = the outbreak wetland.\n",
                      "There is no arrival date: the model gives a probability, so the level that counts as \"reached\" is stated above. ",
                      "A bird in a town is not an outbreak - that also needs mosquitoes."),
    theme = theme(plot.title = element_text(face = "bold", size = 15),
                  plot.subtitle = element_text(size = 10, colour = "grey30")))
png_file <- file.path(arr_dir, sprintf("urban_arrival_%s_%s_%s.png", fit_id, src_tag, wtag))
ggsave(png_file, p, width = 19, height = 11, dpi = 150, bg = "white")
cat("\nwritten:", png_file, "\n")
