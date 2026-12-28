### E4Warning
### Spillover
### 08 - How much each species weighs in the community: abundance, prevalence
###       and the daily epidemiological contribution
### Authors: Anne K Scharf
###
### Summary:
###   Writes the weights table that 09 multiplies the per-species day surfaces
###   with. One row per species and day:
###
###     weight_s,n = A_s * v_s * W_s(n)
###
###   | term | meaning | source |
###   |------|---------|--------|
###   | A_s  | birds of species s at the outbreak wetland in the week of the outbreak | weekly eBird abundance index (abundance_file_any()), read at the wet start cells of 03 |
###   | v_s  | probability that such a bird carries WNV (prevalence) - whether a
###     field prevalence belongs in the same product as P_s is open question 7.5,
###     and which value it should be is 4.3 | All_Species_Merged.xlsx, global_ratio or the region entry of regions_ratios |
###   | W_s(n) = P_s * I_s * f_s(n) | the daily epidemiological contribution: probability of reaching infectious viraemia, mean viraemia above the 6 log10 PFU/mL threshold, and the fraction of day n the bird is infectious (0 while it is latent) | epi_weights(), estimated WNV infection parameters of 01 |
###
###   Two weightings are written, one file each, so that the approaches can be
###   compared without re-running 07 (`community_weights` / --weights= picks which
###   one 09-12 read):
###     step1  A = v = 1       the potential reach of the community
###     ap     A * v           step 2
###
###   HOST COMPETENCE IS NOT A SEPARATE TERM ANY MORE. Until 2026-12-22 a third
###   weighting `apc` multiplied in `AUC_above_PFU6` from All_Species_Merged.xlsx.
###   The estimated WNV infection parameters delivered that day give competence as
###   P_s * I_s, with I_s the AUC above the SAME 6 log10 PFU/mL threshold divided
###   by the infectious duration, so `apc` would have counted competence twice.
###   The instruction that came with the real data is followed as written and the
###   earlier assumption is not mixed into it (user, 2026-12-22).
###
###   EVERY species of the run gets a row in every file, including those with no
###   abundance or no prevalence: they carry weight 0 and a `status` saying why,
###   so a species never disappears from the community silently. Which ones those
###   are, and what they were worth in step 1, is in the terms table and in the
###   message this script prints.
###
###   A_s is ONE NUMBER PER SPECIES, not a per-cell layer: the eBird index is read
###   at the wet start cells and summarised (`abundance_stat`). The day surfaces of
###   07 are therefore unchanged and step 1 and step 2 are the same run (decided
###   with the user, 2026-12-21). Weighting the start cells by abundance cell by
###   cell would be more faithful and means re-running 07 for every species.
###
###   Input : spillover/results/layers/{region}/ramsar_wet*_cells.csv            (03)
###           spillover/data/abundance/... weekly eBird index layers
###           spillover/data/abundance/All_Species_Merged.xlsx
###           spillover/results/epidemiology/...                                 (01)
###   Output (run folder, spillover/results/kernels/{region}/{run_hash}/community/):
###           community_weights_{step1|ap}_{fit}_hsm{set}_{MM}.csv       species, day, weight
###           community_weight_terms_{fit}_hsm{set}_{MM}.csv            one row per species
###           community_weight_terms_{fit}_hsm{set}_{MM}.png            what the weights look like
###
### HPC: No. One point extraction per species from a global 3 km raster.
###
### Run from the project folder (e4w), after 03 and 01 (07 is not needed):
###   Rscript spillover/scripts/08_species_weights.R 2020 --site=Donana

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(readxl)
  library(terra)
})

# the year is the first plain argument (the LAND-COVER year of the wet layer,
# not the outbreak date); --site=, --date= and --weights= are skipped
args <- grep(pattern = "^--", x = commandArgs(trailingOnly = TRUE),
             value = TRUE, invert = TRUE)
yr <- if (length(args) >= 1) as.integer(args[1]) else 2020L

# species, site_pattern, abundance_*, prevalence_*, merged_file,
# weights_file(), com_dir, out_dir: 00_settings.R
# Which run folder this step writes into: see "ONE RUN = ONE FOLDER" in
# 00_settings.R. "attach_or_new" = join the newest run with these settings, or start one if there is none
run_role <- "attach_or_new"
source(file.path("spillover", "scripts", "00_settings.R"))
# one line in the run folder's run_log.csv: what made it, when, with which
# arguments (00_settings.R, "ONE RUN = ONE FOLDER")
log_run_step("08_species_weights.R")
source(file.path("spillover", "scripts", "00_kernel_functions.R"))   # select_site()

dir.create(com_dir, recursive = TRUE, showWarnings = FALSE)

#-------------------------------------------------------------------------------
# The wet start cells of the site - the place whose bird community this is

cells <- fread(file.path(out_dir, sprintf("ramsar_wet%s_%s_cells.csv",
                                          wet_min_share_pct, wet_tag(yr))))
cells <- select_site(cells = cells, id = site_id, pattern = site_pattern)
site_name <- cells$site[1]
cat(sprintf("%s: %d wet start cells, outbreak %s\n", site_name, nrow(cells), outbreak_label()))

#-------------------------------------------------------------------------------
# A_s: the weekly eBird abundance index at those cells
#
# The layers are global, 3 km, Equal Earth - not the model grid - so the start
# cells are projected into the layer's own CRS and read as points. Reading the
# layer at the points keeps this independent of the model grid: no resampling,
# and a species whose layer is missing is simply NA.

week <- abundance_week()
cat(sprintf("weekly abundance layer: week beginning %s (epoch %d, the outbreak YEAR is ignored)\n",
            week, abundance_epoch))

pts_ll <- vect(as.matrix(cells[, .(lon, lat)]), crs = "EPSG:4326")

read_abundance <- function(sp) {
  f <- abundance_file_any(sp = sp, week = week)
  if (is.na(f)) return(list(file = NA_character_, mean = NA_real_, sum = NA_real_,
                            n_cells = NA_integer_))
  r <- rast(f)
  p <- project(pts_ll, crs(r))
  v <- terra::extract(r, p, ID = FALSE)[[1]]
  # Mean over the START CELLS (one value per 1 km model cell, so a 3 km eBird
  # cell is counted as often as it is covered) and sum over the DISTINCT eBird
  # cells (each counted once) - the two answer different questions, see
  # `abundance_stat` in 00_settings.R.
  cl <- unique(cellFromXY(r, crds(p)))
  cl <- cl[!is.na(cl)]
  vu <- if (length(cl)) r[cl][[1]] else numeric(0)
  # NA outside the species' range means "no birds here", not "unknown": these are
  # modelled surfaces that cover the globe. A species with no valid cell at all
  # keeps NA and is dropped, which is a different thing and is reported as such.
  list(file = f,
       mean = if (all(is.na(v))) NA_real_ else mean(v, na.rm = TRUE),
       sum  = if (all(is.na(vu))) NA_real_ else sum(vu, na.rm = TRUE),
       n_cells = sum(!is.na(v)))
}

ab <- rbindlist(lapply(species, function(sp) {
  a <- read_abundance(sp)
  data.table(species = sp, abund_layer = basename(dirname(a$file)),
             abund_mean = a$mean, abund_sum = a$sum, abund_n_cells = a$n_cells,
             has_layer = !is.na(a$file))
}))
cat(sprintf("abundance layers found for %d of %d species\n", sum(ab$has_layer), nrow(ab)))

#-------------------------------------------------------------------------------
# v_s: prevalence from All_Species_Merged.xlsx (competence is no longer read here)

if (!file.exists(merged_file)) stop("prevalence table not found: ", merged_file)
mg <- as.data.table(read_excel(merged_file))
setnames(mg, make.names(names(mg)))
if (!"Species" %in% names(mg)) stop(merged_file, " has no column `Species`")

# the regional prevalence lives in a JSON string, {"10": 0.22, "9": 0.12, ...}
region_ratio <- function(s, code = prevalence_region) {
  if (is.na(s)) return(NA_real_)
  m <- regmatches(s, regexpr(sprintf('"%s"\\s*:\\s*[0-9.eE+-]+', code), s))
  if (!length(m)) return(NA_real_)
  as.numeric(sub('^.*:\\s*', '', m))
}
mg[, prevalence := switch(prevalence_source,
                          global = as.numeric(global_ratio),
                          region = vapply(regions_ratios, region_ratio, 0.0),
                          stop("unknown prevalence_source '", prevalence_source, "'"))]

w <- merge(ab, mg[, .(species = Species, prevalence)],
           by = "species", all.x = TRUE)
w[, abundance := if (abundance_stat == "mean") abund_mean else abund_sum]

#-------------------------------------------------------------------------------
# What is missing, and what it was worth
#
# A species without abundance or without prevalence cannot be weighted, so it
# carries weight 0 in step 2 (decided with the user, 2026-12-21: drop and report,
# rather than invent a median). `status` says which of the two it was, and it is
# written per species so that no species leaves the community unnamed.

w[, status := fifelse(!has_layer, "no_abundance_layer",
              fifelse(is.na(abundance), "abundance_all_NA",
              fifelse(is.na(prevalence), "no_prevalence",
              fifelse(abundance <= 0, "abundance_zero", "ok"))))]
cat("\nstatus for ap (abundance x prevalence):\n"); print(w[, .N, by = status][order(-N)])

#-------------------------------------------------------------------------------
# W_s(n): the daily epidemiological contribution, and the two weight tables
#
# epi_weights() already returns P_s * I_s * f_s(n) as `weight`, and the three
# parts beside it, so the whole of the epidemiology enters here as one column
# and the parts stay visible in the written table.

epi     <- if (use_epi) read_epi() else NULL
days_sp <- if (use_epi) epi_days(sp = species, epi = epi) else
                        setNames(rep(n_days, length(species)), species)
inf     <- if (use_epi) epi_weights(sp = species, days = days_sp, epi = epi) else
                        CJ(species = species, day = seq_len(n_days))[
                          , `:=`(inf_fraction = 1, p_exceed = 1, intensity = 1, weight = 1)]
setnames(inf, "weight", "epi_weight")

no_epi <- setdiff(species, if (use_epi) epi$species else species)
if (length(no_epi))
  cat(sprintf("%d species have no WNV infection parameters (epi_missing = '%s'): %s\n",
              length(no_epi), epi_missing, paste(no_epi, collapse = ", ")))

# the species-level factors, in one place
w[, a_step1 := 1]
w[, a_ap    := fifelse(status == "ok", abundance * prevalence, 0)]

for (v in c("step1", "ap")) {
  tab <- merge(inf, w[, .(species, a = get(paste0("a_", v)))], by = "species", all.x = TRUE)
  if (anyNA(tab$a)) stop("no species factor for: ",
                         paste(unique(tab[is.na(a)]$species), collapse = ", "))
  tab[, weight := a * epi_weight]
  f <- weights_file(w = v)
  fwrite(tab[order(species, day), .(species, day, weight, epi_weight, inf_fraction,
                                    p_exceed, intensity, a_species = a)], f)
  cat(sprintf("written: %s  (%d species, days 1-%d, %d species with weight > 0 on some day)\n",
              f, uniqueN(tab$species), max(tab$day),
              tab[, .(any = any(weight > 0)), by = species][, sum(any)]))
}

terms_file <- file.path(com_dir, sprintf("community_weight_terms_%s_hsm%s_%02d.csv",
                                         fit_id, hsm_set, hsm_month))
# the epidemiology is per species and day, but P, I and the window are not: they
# belong in the per-species table too, so one file says what a species is worth
epi_sp <- if (use_epi) {
  # a species the WNV table does not cover is given p_exceed 0 / intensity 1 by
  # epi_weights() so that W comes out 0 under epi_missing = "zero"; in the TERMS
  # table those would read as measured values, so they are put back to NA
  inf[, .(p_exceed = p_exceed[1], intensity = intensity[1], n_days_epi = max(day),
          epi_total = sum(epi_weight)), by = species
    ][!species %in% epi$species, `:=`(p_exceed = NA_real_, intensity = NA_real_)][]
} else {
  data.table(species = species, p_exceed = 1, intensity = 1,
             n_days_epi = n_days, epi_total = n_days)
}
w <- merge(w, epi_sp, by = "species", all.x = TRUE)

out <- w[order(-a_ap), .(species, abundance, abund_mean, abund_sum, abund_n_cells,
                         prevalence, status, p_exceed, intensity, n_days_epi, epi_total,
                         a_step1, a_ap)]
out[, `:=`(run_hash = run_hash, site = site_name, week = week,
           abundance_stat = abundance_stat, prevalence_source = prevalence_source,
           epi_source = basename(epi_source_file))]
fwrite(out, terms_file)
cat("written:", terms_file, "\n")
print(head(out[, .(species, abundance, prevalence, p_exceed, intensity, epi_total,
                   a_ap, status)], 15))

# share of the step-2 weight the top species hold, and what the dropped ones are
# worth in step 1 - "we lost 24 species" means nothing without "they were a third
# of the community"
for (v in c("ap")) {
  a  <- w[[paste0("a_", v)]]
  cat(sprintf("%s: %d of %d species carry weight; top 3 hold %.0f %% of it; the %d without it are %.0f %% of step 1\n",
              v, sum(a > 0), nrow(w), 100 * sum(head(sort(a, decreasing = TRUE), 3)) / sum(a),
              sum(a <= 0), 100 * mean(a <= 0)))
  cat("   dropped: ", paste(w$species[a <= 0], collapse = ", "), "\n")
}

#-------------------------------------------------------------------------------
# Figure: what the weighting does to the community
#
# One bar per species, step 1 against step 2, each normalised to its own total:
# the question the figure answers is "whose community is it?", not "how many
# birds are there". The bars are the weight SUMMED OVER THE DAYS of the species'
# infectious window, so the epidemiology is in them - under step1 the species no
# longer count equally, because P x I and the length of the window differ.

pl <- melt(w[, .(species, step1 = a_step1 * epi_total, ap = a_ap * epi_total)],
           id.vars = "species", variable.name = "weighting", value.name = "a")
pl[, share := 100 * a / sum(a), by = weighting]
top <- pl[weighting == "ap"][order(-share)]$species[1:min(20, nrow(w))]
pl  <- pl[species %in% top]
pl[, species := factor(species, levels = rev(top))]

p <- ggplot(pl, aes(x = share, y = species, fill = weighting)) +
  geom_col(position = position_dodge(width = 0.8), width = 0.75) +
  scale_fill_manual(values = c(step1 = "grey70", ap = "#257de0"),
                    name = NULL,
                    labels = c(step1 = "step 1: epidemiology only",
                               ap = "step 2: abundance x prevalence x epidemiology")) +
  scale_x_continuous(labels = function(v) paste0(v, " %"),
                     expand = expansion(mult = c(0, 0.05))) +
  labs(title = sprintf("Who makes up the community at %s in the week of %s?", site_name, week),
       subtitle = paste(strwrap(width = 125, x = paste0(
                   "Share of the total species weight summed over the infectious window, each ",
                   "weighting normalised to itself; the ",
                   min(20, nrow(w)), " species with the largest step-2 weight. ",
                   "Abundance: weekly eBird index (", abundance_stat,
                   " over the wet start cells), present for ", sum(w$has_layer), " of ", nrow(w),
                   " species. Prevalence: ", prevalence_source, ", present for ",
                   sum(!is.na(w$prevalence)), ". Epidemiology: P x I x f from the estimated WNV ",
                   "infection parameters (01, uncalibrated, threshold 6 log10 PFU/mL), present for ",
                   sum(!is.na(w$p_exceed)), ". Host competence is not a separate term any more - ",
                   "it is the P x I in both bars (2026-12-22).")), collapse = "\n"),
       x = NULL, y = NULL) +
  theme_minimal(base_size = 11) +
  theme(axis.text.y = element_text(face = "italic"),
        legend.position = "top",
        panel.grid.major.y = element_blank(),
        plot.title = element_text(face = "bold"),
        plot.subtitle = element_text(size = 9, colour = "grey30"))
png_file <- sub("\\.csv$", ".png", terms_file)
ggsave(png_file, p, width = 11, height = 7, dpi = 150, bg = "white")
cat("written:", png_file, "\n")
