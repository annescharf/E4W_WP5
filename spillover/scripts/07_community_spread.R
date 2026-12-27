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
###   carrying WNV) is NOT in the weight: it is open question 4.3 and the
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
###   Output: spillover/results/community/{site}__{start tag}/
###             {variant}_day{d}.tif         the normalised surface C_d / sum C_d
###             {variant}_abs_day{d}.tif     C_d itself, in the units above
###             envelope_{variant}_day{d}.tif  the highest single-species value
###             community_species.csv        who is in, with their weights
###             community_species_dropped.csv who is out, and why
###             run_settings.csv
###           spillover/results/community/community_stats.csv
###           spillover/results/community/community_contribution.csv
###           spillover/results/community/{site}_community.png
###             six rows: the five variants, plus variant 5 again zoomed to the
###             box holding 99 % of it. One colour bar for all of them - every
###             surface is normalised, so they share a unit - and it is the
###             FIXED bar (prob_lims_community), the same in every site's figure
###             in 06's, so any two panels of this project can be compared.
###
###   Options:
###     --sites=Donana          only these sites (comma separated)
###     --max-tail-km=500       the machine limit above; raise it and more of the
###                             community comes in, more slowly
###     --max-species=10        only the first n species (by abundance), to try
###                             the script out without running the whole pixel
###     --keep-species          also write every per-species day surface
###     --date=, --hsm-set=, --hsm-month=   as in 06
###     --no-figure
###
###   HPC: PROBABLY, for the full community - ASK FIRST (E4W/CLAUDE.md). With the
###   default 500 km cap one site is roughly 25-30 species and runs in about an
###   hour on this machine; without the cap the widest species (Cuculus canorus,
###   920 km; Limosa lapponica, 722 km) each build grids of tens of millions of
###   cells and the three sites together are an overnight job at best. Run one
###   site first and read the printed grid sizes before starting all three.
###
### Run from the project folder (E4W/), after 02, 03, 04 and 05:
###   Rscript spillover/scripts/07_community_spread.R --sites=Donana --max-species=5
###############################################################################

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
  library(terra)
  library(tidyterra)
})

source(file.path("spillover", "scripts", "00_settings.R"))
source(file.path("spillover", "scripts", "00_kernel_functions.R"))

#-------------------------------------------------------------------------------
# Settings

# the same fit as 06, or the two are not comparable
sl_var      <- "sl_max"
nsd_filter  <- TRUE
fit_key     <- sprintf("3_active_moves_cleaned%s_%s",
                       if (nsd_filter) "_filter_nsd" else "", sl_var)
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

out_dir <- file.path("spillover", "results", "community")
pix_dir <- file.path("spillover", "results", "start_pixels")
ranges_file <- file.path("spillover", "results", "kernels", "kernels_ranges.csv")
eu_file     <- file.path("spillover", "data", "europe", "Europe.gpkg")

.args <- commandArgs(trailingOnly = TRUE)
.arg  <- function(name, default) {
  hit <- grep(sprintf("^--%s=", name), .args, value = TRUE)
  if (length(hit)) sub(sprintf("^--%s=", name), "", hit[length(hit)]) else default
}
max_tail_km <- as.numeric(.arg("max-tail-km", "500"))
max_species <- suppressWarnings(as.integer(.arg("max-species", NA)))
only_sites  <- .arg("sites", NA_character_)
hsm_set     <- .arg("hsm-set", hsm_set)
date_arg    <- .arg("date", NA_character_)
month_arg   <- suppressWarnings(as.integer(.arg("hsm-month", NA)))
keep_sp     <- "--keep-species" %in% .args
make_fig    <- !"--no-figure" %in% .args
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

chain_one <- function(sp, cs, nd, hsm_name) {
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
  for (d in seq_len(nd)) {
    ro <- conv_day_kernel(W = R_k, K = K$roost, min_prob = min_p)
    if (is.null(ro)) break
    R_k <- ro$W
    re <- conv_day_kernel(W = R_k, K = K$move, min_prob = min_p)
    if (is.null(re)) break
    out$kernel[[d]] <- re$W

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
  }
  list(days = out, radius_km = rad, kernel = ft$kernel,
       stay = rng[species == sp, stay_share],
       grid = paste(dim(re$W)[1:2], collapse = "x"))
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

stats <- list(); contrib <- list()
for (s in chosen$site) {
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
  # nothing today - the longest window in the delivery is 4.42 days - and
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

  # the accumulators: one per variant per day, plus one envelope per chain
  acc <- setNames(lapply(variants$variant, function(v) vector("list", nd)),
                  variants$variant)
  env <- list(kernel = vector("list", nd), hsm = vector("list", nd))
  n_in <- 0L
  for (k in seq_len(nrow(com))) {
    sp <- com$species[k]
    t0 <- Sys.time()
    ch <- try(chain_one(sp = sp, cs = cs, nd = nd,
                        hsm_name = com$hsm_name[k]), silent = TRUE)
    if (inherits(ch, "try-error") || is.null(ch)) {
      warning("chain failed for ", sp, " at ", s, ": ", conditionMessage(attr(ch, "condition")))
      next
    }
    n_in <- n_in + 1L
    a_s  <- com$abundance[k]
    for (d in seq_len(nd)) {
      w_epi <- wt[species == sp & day == d, weight]
      if (!length(w_epi)) stop("no weight for ", sp, " on day ", d)
      for (vi in seq_len(nrow(variants))) {
        vr <- variants$variant[vi]
        v  <- ch$days[[variants$chain[vi]]][[d]]
        if (is.null(v)) next
        w  <- 1
        if (variants$use_epi[vi]) w <- w * w_epi
        if (variants$use_ab[vi])  w <- w * a_s
        if (w == 0) next                    # nothing to add, and extending costs
        acc[[vr]][[d]] <- add_into(acc[[vr]][[d]], v, w)
      }
      for (cn in c("kernel", "hsm")) {
        v <- ch$days[[cn]][[d]]
        if (!is.null(v)) env[[cn]][[d]] <- max_into(env[[cn]][[d]], v)
      }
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
      if (keep_sp) {
        sd_ <- file.path(site_dir, "species", tag(sp))
        dir.create(sd_, recursive = TRUE, showWarnings = FALSE)
        for (cn in c("kernel", "hsm")) if (!is.null(ch$days[[cn]][[d]]))
          writeRaster(ch$days[[cn]][[d]],
                      file.path(sd_, sprintf("%s_day%d.tif", cn, d)), overwrite = TRUE)
      }
    }
    cat(sprintf("  %-28s %s kernel, tail %4.0f km, grid %-12s %4.0f s  (%d/%d)\n",
                com$species_ebird_2024[k], ch$kernel, ch$radius_km, ch$grid,
                as.numeric(difftime(Sys.time(), t0, units = "secs")), k, nrow(com)))
    rm(ch); gc(verbose = FALSE)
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
  for (cn in c("kernel", "hsm")) for (d in seq_len(nd))
    if (!is.null(env[[cn]][[d]])) full <- union(full, ext(env[[cn]][[d]]))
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
        total = tot, n_species = n_in,
        n_infectious = n_pos[day == d, n_infectious], n_dropped = nrow(dropped),
        lon = cs0$lon, lat = cs0$lat, date = format(cs0$date),
        week_from_05 = cs0$week, hsm_set = hsm_set, hsm_month = cs0$month,
        abundance_year = abundance_year, max_tail_km = max_tail_km)
    }
  }
  for (cn in c("kernel", "hsm")) for (d in seq_len(nd)) {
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
                    abundance_year = abundance_year, max_tail_km = max_tail_km,
                    n_species = n_in, n_dropped = nrow(dropped), fit_key = fit_key,
                    tail_rule = tail_rule, min_p = min_p),
         file.path(site_dir, "run_settings.csv"))
  rm(acc, env); gc(verbose = FALSE)
}

st <- rbindlist(stats)
fwrite(st, file.path(out_dir, "community_stats.csv"))
if (length(contrib)) {
  cb <- rbindlist(contrib)
  cb <- cb[, .(mass = sum(mass)), by = .(site, species, species_ebird_2024, day, band)]
  cb[, share := mass / sum(mass), by = .(site, day)]
  fwrite(cb, file.path(out_dir, "community_contribution.csv"))
}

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

if (make_fig) {
  eu <- if (file.exists(eu_file)) vect(eu_file) else NULL

  # One window over the figure, and ONE FIXED colour scale over everything this
  # this script draws (prob_lims_community, 2026-12-27). It is NOT 06's range:
  # a community sum is spread over millions of cells and never reaches as far
  # down as one species' faintest day, so it gets a shallower floor.
  common <- function(rl) {
    rl <- Filter(Negate(is.null), rl)
    win <- ext(rl[[1]]); for (r in rl) win <- union(win, ext(r))
    # the LIMITS ARE NOT READ OFF THESE RASTERS (2026-12-27): they are
    # prob_lims_community, the same numbers in every figure of THIS script
    # colour of a cell means the same thing at Donana as at Haringvliet. Only
    # the window still comes from the data.
    list(win = win, lims = prob_lims_community)
  }
  panel <- function(r, title, lims, win, mark_start = FALSE, centre = NULL) {
    # log10 of the surface, not the surface: prob_lims() returns limits in log10
    # space (it is a scale of "1 in 10^k cells"), so a raw raster paints every
    # cell at the top of the scale and the map comes out solid black.
    p <- ggplot() +
      geom_spatraster(data = log10(ifel(r <= 0, NA, r)), maxcell = 2.5e5) +
      scale_fill_prob(lims = lims, name = NULL)
    if (!is.null(eu))
      p <- p + geom_spatvector(data = eu, fill = NA, colour = "grey45", linewidth = 0.15)
    if (mark_start && !is.null(centre))
      p <- p + annotate("point", x = centre[1], y = centre[2], shape = 3,
                        size = 1.6, colour = "red")
    p + ggspatial::annotation_scale(location = "bl", width_hint = 0.33,
                                    style = "ticks", height = unit(0.1, "cm"),
                                    text_cex = 0.45, line_width = 0.4,
                                    text_col = "grey20", line_col = "grey20") +
      coord_sf(xlim = c(xmin(win), xmax(win)), ylim = c(ymin(win), ymax(win)),
               expand = FALSE) +
      labs(title = title, x = NULL, y = NULL) +
      theme_void(base_size = 12) +
      theme(plot.title = element_text(size = 11.5, hjust = 0.5),
            legend.title = element_text(size = 11),
            legend.text = element_text(size = 10),
            legend.key.width = unit(0.4, "cm"),
            legend.key.height = unit(0.75, "cm"))
  }
  vlab <- c(kernel = "1 kernel", kernel_hsm = "2 + habitat",
            kernel_viremia = "3 + viraemia", kernel_hsm_viremia = "4 + both",
            kernel_hsm_viremia_abund = "5 + abundance")
  for (s in unique(st$site)) {
    cs0 <- chosen[site == s]
    site_dir <- file.path(out_dir, sprintf("%s__%s", tag(s), stag(cs0$lon, cs0$lat)))
    nd <- max(st[site == s, day])
    # A day with no infectious bird has no normalised surface - there is nothing
    # to divide by - so its ABSOLUTE file, which is all zeros on the same grid,
    # is drawn instead. log10() turns those zeros into NA, so the panel comes
    # out as an empty map of exactly the size of its neighbours, which is the
    # honest picture of "nobody is infectious yet" (2026-12-27). Before this it
    # was a hole in the figure.
    day_r <- lapply(variants$variant, function(vr)
      lapply(seq_len(nd), function(d) {
        f <- file.path(site_dir, sprintf("%s_day%d.tif", vr, d))
        if (file.exists(f)) return(rast(f))
        fa <- file.path(site_dir, sprintf("%s_abs_day%d.tif", vr, d))
        if (file.exists(fa)) rast(fa) else NULL
      }))
    names(day_r) <- variants$variant
    # ONE colour scale and ONE window for the whole figure (2026-12-27). Every
    # row here is a surface NORMALISED to itself - a probability over the cells,
    # the same unit in all five - so one bar is right and five would invite
    # reading a difference that is not there. The bar is now the FIXED one, so
    # it is also the same bar as the other sites' figures and as 06's.
    cm <- common(unlist(day_r, recursive = FALSE))
    # the sixth row: variant 5 again, in the box holding 99 % of it, grown to
    # the shape of the rows above so patchwork's equal row heights do not make
    # it look like a different kind of map
    zoom_win <- fit_aspect(hdr_window(day_r$kernel_hsm_viremia_abund, 0.99), cm$win)

    row_of <- function(vr, win, lab) {
      rl <- day_r[[vr]]
      if (!length(Filter(Negate(is.null), rl)) || is.null(win)) return(NULL)
      ps <- lapply(seq_len(nd), function(d) {
        if (is.null(rl[[d]])) return(NULL)
        n_i <- st[site == s & day == d, n_infectious[1]]
        panel(rl[[d]], paste0(if (d == 1) paste0(lab, " - ") else "",
                              sprintf("day %d", d),
                              if (vr %in% variants[use_epi == TRUE, variant])
                                sprintf("\n%d of %d species infectious",
                                        n_i, st[site == s, n_species[1]]) else ""),
              cm$lims, win, mark_start = (d == 1), centre = c(cs0$lon, cs0$lat))
      })
      ps <- Filter(Negate(is.null), ps)
      if (!length(ps)) return(NULL)
      wrap_plots(ps, nrow = 1)
    }
    rows <- lapply(variants$variant, function(vr) row_of(vr, cm$win, vlab[[vr]]))
    names(rows) <- variants$variant
    rows[["zoom"]] <- row_of("kernel_hsm_viremia_abund", zoom_win,
                             "6 + abundance,\nzoomed to the 99 %")
    rows <- Filter(Negate(is.null), rows)
    if (!length(rows)) next
    g <- wrap_plots(rows, ncol = 1, guides = "collect") +
      plot_annotation(
        title = sprintf("%s - the whole community of the start pixel, day by day", s),
        subtitle = sprintf(paste0(
          "%d species at one pixel (%.4f, %.4f), %s | suitability set %s, month %02d",
          " | %d species left out (see community_species_dropped.csv)\n",
          "every species flies all %d days; rows 1-2 weight them all alike, rows 3-6 drop",
          " a species as its viraemic weight falls to 0\n",
          "each surface is normalised to itself - WHERE the virus is on that day, given that ",
          "it is somewhere - so all six rows share ONE colour bar\n",
          "that bar is FIXED and is this script's own: every site's community figure carries ",
          "the same colours, but 06's single-species figures run on a different range\n",
          "row 6 is row 5 again, in the box holding 99 %% of it. Every panel of a site is on ",
          "the same grid: an empty map means nobody is infectious that day, not no data."),
          st[site == s, n_species[1]], cs0$lon, cs0$lat, format(cs0$date), hsm_set,
          cs0$month, st[site == s, n_dropped[1]], nd),
        theme = theme(plot.title = element_text(face = "bold", size = 15),
                      plot.subtitle = element_text(size = 10.5)))
    f <- file.path(out_dir, sprintf("%s_community.png", tag(s)))
    ggsave(f, g, width = 3.1 * nd + 1.4, height = 3.2 * length(rows) + 1.4,
           dpi = 150, limitsize = FALSE)
    message("  saved: ", f)
  }
}
