### E4Warning
### Spillover
### 14 - Which species have which data, month by month, over the transmission season
### Authors: Anne K Scharf
###
### Summary:
###   One table that says, per species and per month of the season (May-October
###   by default), whether each of the four data sets the model needs is there:
###
###     kernels    a fitted dispersal kernel AND raw non-migratory steps from
###                that month (the fit itself is pooled over the year - see the
###                note below on what "a kernel for July" can mean)
###     hsm        a monthly habitat suitability map for that month
###     abundance  the weekly eBird index layers whose weeks start in that month
###     viremia    the estimated WNV infection parameters (NOT month-resolved:
###                one set of numbers per species, so it is all months or none)
###
###   and then marks, in `overall`, whether the species has ALL FOUR for the
###   WHOLE period ("full"), for part of it ("partial"), or never has all four
###   at once ("none"). `months_all_four` names the months that overlap.
###
###   This is the inventory behind open question 4.11 ("which species should the
###   analysis use - only those with all four, or everything with a kernel and a
###   map?") and the seasonal half of 4.1. It DECIDES NOTHING: it is a count, so
###   that whatever is decided is decided on numbers. The run itself still picks
###   its species with `kernel_species()` in 00_settings.R.
###
###   WHAT "COVERAGE" MEANS PER SOURCE - they are not the same kind of thing:
###     * hsm and abundance are genuinely monthly: a file either exists for that
###       month/week or it does not.
###     * viremia is not seasonal at all. A species with parameters is counted as
###       covered in every month, and `viremia_monthly = FALSE` is written into
###       the table so the column is not read as something it is not.
###     * kernels are in between. ONE kernel is fitted per species from all its
###       steps, so a species with a fit has a usable kernel in every month;
###       what this script counts is whether the TRACKING DATA BEHIND IT covers
###       the season, i.e. whether the fitted distances were measured in the
###       months the outbreak is modelled in. A kernel carried entirely by
###       winter data is used by the chain without a word today, and that is
###       what `kernel_months` makes visible. Migratory steps are left out
###       (`nsd_filter`, decision 2026-12-15: migration is out of scope), so a
###       species tracked only on passage shows up as empty months.
###
###   NAMES. The four data sets follow two checklists (open question 6.1): the
###   kernel folders use the older names, while the suitability maps, the eBird
###   layers and the WNV table use the newer ones (Larus ridibundus is
###   Chroicocephalus ridibundus in the other three). The synonym list lives in
###   01_epi_parameters.R and is read back from its output table, so there is
###   ONE list; it is applied to all four sources here, and `name_used` says
###   which spelling matched. `kernel_species()` in 00_settings.R does NOT do
###   this - it tests the kernel spelling against the map names only - so a
###   species that needs a synonym can be counted here and still be missing from
###   a run. Those are named at the end.
###
###   Input : spillover/results/epidemiology/wnv_epi_parameters_kernel_species.csv  (01)
###           spillover/data/estimated_WNV_infection_parameters/*.xlsx
###           spillover/data/kernels/Studies/{Genus_species}/7_migration/3_active_moves_cleaned.csv
###           spillover/data/kernels/Studies/{Genus_species}/9_distance_fits/
###           spillover/data/hsm_maps/{hsm_set}/{Genus_species}_{MM}.tif
###           spillover/data/abundance/{Competence,Prevalenc} Species/Weekly/...
###   Output: spillover/results/coverage/species_data_coverage_{set}_{months}.csv
###           spillover/results/coverage/species_data_coverage_months_{set}_{months}.csv  (long)
###           spillover/results/coverage/species_data_coverage_{set}_{months}.png
###
###   Options (all optional):
###     --months=5:10        the season to report on (a range or a list, 5,6,7)
###     --universe=kernel    the 191 species with a kernel folder (default; the
###                          model cannot use a species without one)
###     --universe=all       every species named in ANY of the four sources
###                          (thousands of rows, for the data inventory only)
###     --no-steps           skip reading the raw step tables (fast; the kernel
###                          columns then only say whether a fit exists)
###     --no-figure          write the tables, not the heatmap
###
### HPC: No. About ten seconds for the 191 kernel species, most of it reading the
###      raw step tables (710 MB, only the three columns it needs).
###
### Run from the project folder (e4w):
###   Rscript spillover/scripts/14_data_coverage.R
###   Rscript spillover/scripts/14_data_coverage.R --months=5:10 --universe=all

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(readxl)
})

# kernel_dir, hsm_dir, hsm_set, abundance_dir, abundance_sets, epi_file,
# epi_source_file, nsd_filter: 00_settings.R
source(file.path("spillover", "scripts", "00_settings.R"))

#-------------------------------------------------------------------------------
# Settings of this script
#
# Off-chain and region-independent (like 01 and 02): it reads no run folder and
# writes outside them, so its output path is set here and not in 00_settings.R.

cov_dir <- file.path("spillover", "results", "coverage")

.args <- commandArgs(trailingOnly = TRUE)
.arg  <- function(name, default = NULL) {
  hit <- grep(sprintf("^--%s=", name), .args, value = TRUE)
  if (length(hit)) sub(sprintf("^--%s=", name), "", hit[length(hit)]) else default
}

# the season. "5:10" or "5,6,7"; always sorted and unique
season <- .arg("months", "5:10")
months <- sort(unique(as.integer(unlist(lapply(
  strsplit(season, ",", fixed = TRUE)[[1]],
  function(x) if (grepl(":", x, fixed = TRUE)) do.call(seq, as.list(as.integer(
    strsplit(x, ":", fixed = TRUE)[[1]]))) else as.integer(x))))))
if (anyNA(months) || !length(months) || any(months < 1L | months > 12L))
  stop("--months= must be months 1-12, e.g. --months=5:10 or --months=5,7,9 (got '",
       season, "')")

universe <- match.arg(.arg("universe", "kernel"), c("kernel", "all"))
read_steps <- !"--no-steps" %in% .args
make_fig   <- !"--no-figure" %in% .args

# How much tracking data a month needs before it counts as covered for the
# kernels. One step is not a month of data, but any threshold above 1 is a
# judgement nobody has made, so the default counts presence and the counts
# themselves (kernel_steps_*, kernel_individuals_*) are written out per month so
# a stricter rule can be applied to the table without re-reading 710 MB.
min_steps <- as.integer(.arg("min-steps", "1"))

month_tag <- sprintf("%02d-%02d", min(months), max(months))
set_tag   <- universe

#-------------------------------------------------------------------------------
# Helpers

# "5,6,7,9,10" -> "5-7,9-10": the months a source covers, readable in one cell
compact_months <- function(m) {
  m <- sort(unique(m[!is.na(m)]))
  if (!length(m)) return("")
  brk <- c(0, which(diff(m) != 1L), length(m))
  paste(vapply(seq_len(length(brk) - 1L), function(i) {
    run <- m[(brk[i] + 1L):brk[i + 1L]]
    if (length(run) == 1L) as.character(run) else sprintf("%d-%d", run[1], run[length(run)])
  }, character(1)), collapse = ",")
}

# the three words the whole table is built on
status_of <- function(n_covered, n_target = length(months)) {
  fifelse(n_covered >= n_target, "full", fifelse(n_covered > 0L, "partial", "none"))
}

#-------------------------------------------------------------------------------
# The synonym bridge, read back from 01 so the list exists only once

if (!file.exists(epi_file))
  stop("01 has not been run: ", epi_file, " is missing, and its `epi_species` column\n",
       "  is where this script gets the one synonym list from.\n",
       "  Run: Rscript spillover/scripts/01_epi_parameters.R")
epi01 <- fread(epi_file)
syn <- epi01[name_match == "synonym", setNames(gsub(" ", "_", epi_species),
                                               gsub(" ", "_", species))]
cat(sprintf("%d synonyms read from %s\n", length(syn), basename(epi_file)))

#-------------------------------------------------------------------------------
# What each source holds, as plain lists of names

kernel_studies <- file.path(kernel_dir, "Studies")
if (!dir.exists(kernel_studies)) stop("no kernel folder: ", kernel_studies)
kern_tags <- list.dirs(path = kernel_studies, full.names = FALSE, recursive = FALSE)
has_fit_tag <- kern_tags[
  file.exists(file.path(kernel_studies, kern_tags, "9_distance_fits",
                        "9_distance_fits_parameters.csv")) &
  file.exists(file.path(kernel_studies, kern_tags, "9_distance_fits",
                        "9_distance_fits_loo_comparison.csv"))]

# suitability maps: tag -> the months that exist
hsm_files <- list.files(path = file.path(hsm_dir, hsm_set), pattern = "_[0-9]{2}\\.tif$")
if (!length(hsm_files)) stop("no suitability maps in ", file.path(hsm_dir, hsm_set))
hsm <- data.table(tag = sub("_[0-9]{2}\\.tif$", "", hsm_files),
                  month = as.integer(sub("^.*_([0-9]{2})\\.tif$", "\\1", hsm_files)))

# weekly eBird layers: tag -> the week-start dates that exist, in either delivered
# set (a species missing from "Competence Species" may still have a layer under
# the prevalence set, as abundance_file_any() in 00_settings.R knows)
ab_roots <- c(
  competence = file.path(abundance_dir, abundance_sets[["competence"]]),
  prevalence_positive = file.path(abundance_dir, abundance_sets[["prevalence"]], "Positive"),
  prevalence_negative = file.path(abundance_dir, abundance_sets[["prevalence"]], "Negative"))
ab <- rbindlist(lapply(names(ab_roots), function(set) {
  root <- ab_roots[[set]]
  if (!dir.exists(root)) return(NULL)
  sp <- list.dirs(path = root, full.names = FALSE, recursive = FALSE)
  rbindlist(lapply(sp, function(s) {
    f <- list.files(path = file.path(root, s), pattern = "^weekly_index_.*\\.tif$")
    if (!length(f)) return(NULL)
    data.table(set = set, tag = s,
               week = sub("^weekly_index_(.*)\\.tif$", "\\1", f))
  }))
}))
if (!nrow(ab)) stop("no weekly eBird layers under ", abundance_dir)
# the week belongs to the month its FIRST DAY falls in, and the year of the file
# plays no part (decision 2026-12-20: only month and day choose a weekly layer)
ab[, month := as.integer(substr(week, 6, 7))]
# how many weeks each month HAS in the delivered epoch, so "partial" can be said
# about a month with 3 of its 4 weeks
weeks_per_month <- unique(ab[, .(month, week)])[, .(n_weeks_total = .N), by = month]

# the WNV parameter table
if (!file.exists(epi_source_file)) stop("WNV parameter table not found: ", epi_source_file)
vir <- as.data.table(read_excel(epi_source_file))[, .(
  tag = gsub(" ", "_", species), prob_exceedance)]
vir <- vir[!is.na(prob_exceedance)]

#-------------------------------------------------------------------------------
# The species the table has a row for

tags <- switch(universe,
               kernel = kern_tags,
               all    = unique(c(kern_tags, hsm$tag, ab$tag, vir$tag)))
tags <- sort(unique(tags))
cat(sprintf("%d species in the table (--universe=%s), season %s\n",
            length(tags), universe, compact_months(months)))

cov <- data.table(sp_tag = tags)
cov[, species := gsub("_", " ", sp_tag)]
# the name the other three sources use, when it differs
cov[, alt_tag := unname(syn[sp_tag])]
cov[, name_used := fifelse(is.na(alt_tag), sp_tag, alt_tag)]
# both spellings, for every lookup below
tags_of <- function(i) unique(c(cov$sp_tag[i], cov$alt_tag[i]))

#-------------------------------------------------------------------------------
# 1. Kernels: the fit, and the months the steps behind it come from

cov[, has_kernel_fit := sp_tag %in% has_fit_tag]

steps_long <- data.table(sp_tag = character(), month = integer(), n_steps = integer(),
                         n_individuals = integer(), n_individuals_season = integer())
if (read_steps) {
  todo <- cov[has_kernel_fit == TRUE, sp_tag]
  cat(sprintf("reading the raw step tables of %d species%s ...\n", length(todo),
              if (nsd_filter) " (migratory steps left out)" else ""))
  steps_long <- rbindlist(lapply(seq_along(todo), function(i) {
    f <- file.path(kernel_studies, todo[i], "7_migration", "3_active_moves_cleaned.csv")
    if (!file.exists(f)) return(NULL)
    d <- fread(f, select = c("day_cycle_1", "individual_local_identifier", "migration_nsd"),
               showProgress = FALSE)
    if (nsd_filter) d <- d[migration_nsd %in% FALSE]
    if (!nrow(d)) return(NULL)
    d[, month := as.integer(substr(as.character(day_cycle_1), 6, 7))]
    out <- d[, .(n_steps = .N, n_individuals = uniqueN(individual_local_identifier)),
             by = month]
    # birds tracked anywhere in the season, not the largest month: the same bird
    # usually appears in several months, so a sum would double-count it and a
    # maximum would undercount it
    out[, `:=`(sp_tag = todo[i],
               n_individuals_season = d[month %in% months,
                                        uniqueN(individual_local_identifier)])][]
  }), fill = TRUE)
  if (!nrow(steps_long))
    warning("no steps read from any species - are the 7_migration tables there?")
} else {
  cat("--no-steps: the kernel columns only say whether a fit exists\n")
}

kern_m <- if (nrow(steps_long)) steps_long[month %in% months & n_steps >= min_steps] else
  steps_long[0]
kern_sum <- if (nrow(kern_m))
  kern_m[, .(kernel_n_months = uniqueN(month),
             kernel_months   = compact_months(month),
             kernel_steps    = sum(n_steps),
             kernel_individuals_season = n_individuals_season[1]), by = sp_tag] else
  data.table(sp_tag = character(), kernel_n_months = integer(),
             kernel_months = character(), kernel_steps = integer(),
             kernel_individuals_season = integer())
cov <- merge(cov, kern_sum, by = "sp_tag", all.x = TRUE)
for (j in c("kernel_n_months", "kernel_steps", "kernel_individuals_season"))
  set(cov, which(is.na(cov[[j]])), j, 0L)
cov[is.na(kernel_months), kernel_months := ""]
# Without the step tables the only honest answer is "the fit is there"; the fit is
# pooled over the year, so it is counted as covering the whole season and the
# seasonal question is simply not asked.
cov[, kernel_status := if (read_steps) status_of(kernel_n_months) else
      fifelse(has_kernel_fit, "full", "none")]
cov[has_kernel_fit == FALSE, kernel_status := "none"]
# what the kernel columns mean in THIS table, written into it: with --no-steps
# they say only that a fit exists, and `kernel_months` is empty although the
# status is "full". Without this column the two runs are indistinguishable.
cov[, kernel_months_from := if (read_steps) "raw steps" else "fit only (--no-steps)"]

#-------------------------------------------------------------------------------
# 2. Habitat suitability maps

hsm_m <- hsm[month %in% months]
hsm_sum <- rbindlist(lapply(seq_len(nrow(cov)), function(i) {
  m <- hsm_m[tag %in% tags_of(i), unique(month)]
  data.table(sp_tag = cov$sp_tag[i], hsm_n_months = length(m),
             hsm_months = compact_months(m))
}))
cov <- merge(cov, hsm_sum, by = "sp_tag", all.x = TRUE)
cov[, hsm_status := status_of(hsm_n_months)]

#-------------------------------------------------------------------------------
# 3. Weekly abundance
#
# A month counts as covered when EVERY week starting in it is on disk; a month
# with some of its weeks is reported through ab_n_weeks and the long table. In
# the delivered epoch a species folder holds either all 52 weeks or none, so this
# is a guard against a partial delivery rather than something seen today.

ab_m <- ab[month %in% months]
ab_sum <- rbindlist(lapply(seq_len(nrow(cov)), function(i) {
  w <- ab_m[tag %in% tags_of(i)]
  if (!nrow(w)) return(data.table(sp_tag = cov$sp_tag[i], ab_set = NA_character_,
                                  ab_n_weeks = 0L, ab_n_months = 0L, ab_months = ""))
  # one set per species: the competence set first, as abundance_file_any() does
  set_use <- if ("competence" %in% w$set) "competence" else w$set[1]
  w <- w[set == set_use]
  per <- merge(w[, .(n_weeks = uniqueN(week)), by = month], weeks_per_month, by = "month")
  full <- per[n_weeks >= n_weeks_total, month]
  data.table(sp_tag = cov$sp_tag[i], ab_set = set_use, ab_n_weeks = uniqueN(w$week),
             ab_n_months = length(full), ab_months = compact_months(full))
}))
cov <- merge(cov, ab_sum, by = "sp_tag", all.x = TRUE)
cov[, abundance_status := status_of(ab_n_months)]

#-------------------------------------------------------------------------------
# 4. Viraemia / WNV infection parameters - one set of numbers, no month in them

cov[, has_viremia := vapply(seq_len(.N), function(i) any(tags_of(i) %in% vir$tag), logical(1))]
cov[, viremia_status := fifelse(has_viremia, "full", "none")]
cov[, viremia_monthly := FALSE]   # see the header: not month-resolved, all or nothing
cov[, viremia_months := fifelse(has_viremia, compact_months(months), "")]

#-------------------------------------------------------------------------------
# The answer to the question: all four, for the whole season or part of it

month_cov <- function(i, src) switch(
  src,
  kernels   = if (!cov$has_kernel_fit[i]) integer(0) else
                if (!read_steps) months else
                  kern_m[sp_tag == cov$sp_tag[i], unique(month)],
  hsm       = hsm_m[tag %in% tags_of(i), unique(month)],
  abundance = {
    w <- ab_m[tag %in% tags_of(i)]
    if (!nrow(w)) integer(0) else {
      set_use <- if ("competence" %in% w$set) "competence" else w$set[1]
      per <- merge(w[set == set_use, .(n_weeks = uniqueN(week)), by = month],
                   weeks_per_month, by = "month")
      per[n_weeks >= n_weeks_total, month]
    }
  },
  viremia   = if (cov$has_viremia[i]) months else integer(0))

sources <- c("kernels", "hsm", "abundance", "viremia")
long <- rbindlist(lapply(seq_len(nrow(cov)), function(i) {
  rbindlist(lapply(sources, function(s) {
    have <- month_cov(i, s)
    data.table(species = cov$species[i], sp_tag = cov$sp_tag[i], source = s,
               month = months, available = months %in% have)
  }))
}))
# the counts, for a stricter rule later without re-reading the step tables
long <- merge(long, steps_long[, .(sp_tag, source = "kernels", month,
                                   n_steps, n_individuals)],
              by = c("sp_tag", "source", "month"), all.x = TRUE)

both <- long[, .(n_sources = sum(available)), by = .(sp_tag, month)]
all4 <- both[n_sources == length(sources), .(months_all_four = compact_months(month),
                                             n_months_all_four = .N), by = sp_tag]
cov <- merge(cov, all4, by = "sp_tag", all.x = TRUE)
cov[is.na(n_months_all_four), `:=`(n_months_all_four = 0L, months_all_four = "")]
cov[, overall := status_of(n_months_all_four)]
cov[, n_sources_full := (kernel_status == "full") + (hsm_status == "full") +
      (abundance_status == "full") + (viremia_status == "full")]
cov[, season := compact_months(months)]
cov[, hsm_set_used := hsm_set]

setnames(cov, c("ab_set", "ab_n_weeks", "ab_n_months", "ab_months"),
         c("abundance_set", "abundance_n_weeks", "abundance_n_months", "abundance_months"))
setcolorder(cov, c("species", "sp_tag", "name_used", "alt_tag", "season",
                   "overall", "months_all_four", "n_months_all_four", "n_sources_full",
                   "kernel_status", "kernel_months", "kernel_n_months", "has_kernel_fit",
                   "kernel_steps", "kernel_individuals_season", "kernel_months_from",
                   "hsm_status", "hsm_months", "hsm_n_months", "hsm_set_used",
                   "abundance_status", "abundance_months", "abundance_n_months",
                   "abundance_n_weeks", "abundance_set",
                   "viremia_status", "viremia_months", "has_viremia", "viremia_monthly"))
setorder(cov, species)

dir.create(cov_dir, recursive = TRUE, showWarnings = FALSE)
wide_file <- file.path(cov_dir, sprintf("species_data_coverage_%s_%s.csv", set_tag, month_tag))
long_file <- file.path(cov_dir, sprintf("species_data_coverage_months_%s_%s.csv", set_tag, month_tag))
fwrite(cov, wide_file)
fwrite(long[order(species, source, month)], long_file)
cat(sprintf("written: %s\n         %s\n", wide_file, long_file))

#-------------------------------------------------------------------------------
# What it says

cat(sprintf("\nSeason %s, %d species, suitability set %s\n",
            compact_months(months), nrow(cov), hsm_set))
for (s in c("overall", sources)) {
  col <- switch(s, overall = "overall", kernels = "kernel_status", hsm = "hsm_status",
                abundance = "abundance_status", viremia = "viremia_status")
  tb <- cov[, .N, by = c(col)]
  setnames(tb, col, "status")
  setorder(tb, -N)
  cat(sprintf("%-10s %s\n", s, paste(sprintf("%s %d", tb$status, tb$N), collapse = "  ")))
}
cat(sprintf("\nall four for the whole season : %d species\n", cov[overall == "full", .N]))
cat(sprintf("all four for part of it       : %d species (%s)\n",
            cov[overall == "partial", .N],
            paste(head(cov[overall == "partial", species], 6), collapse = ", ")))
cat(sprintf("never all four at once        : %d species\n", cov[overall == "none", .N]))

# The species the pipeline would lose for a reason that is not missing data: it
# matches the maps only under the other checklist's name (open question 6.1).
lost <- cov[!is.na(alt_tag) & hsm_n_months > 0 &
              !sapply(sp_tag, function(t) any(hsm$tag == t))]
if (nrow(lost))
  cat(sprintf(paste0("\nNOTE  %d species have suitability maps only under their synonym",
                     " (%s):\n      %s\n",
                     "      kernel_species() in 00_settings.R matches on the kernel spelling",
                     " alone,\n      so these are counted here and still missing from a run",
                     " - open question 6.1.\n"),
              nrow(lost), paste(unique(lost$name_used)[1:min(3, nrow(lost))], collapse = ", "),
              paste(lost$species, collapse = ", ")))

#-------------------------------------------------------------------------------
# The heatmap: species x month, one panel per source

if (make_fig) {
  pl <- copy(long)
  ord <- cov[order(-n_months_all_four, -n_sources_full, species), species]
  pl[, species := factor(species, levels = rev(ord))]
  pl[, source := factor(source, levels = sources,
                        labels = c("kernels (steps)", "habitat suitability",
                                   "abundance", "viraemia (not monthly)"))]
  png_file <- file.path(cov_dir, sprintf("species_data_coverage_%s_%s.png", set_tag, month_tag))
  p <- ggplot(pl, aes(x = factor(month), y = species, fill = available)) +
    geom_tile(colour = "white", linewidth = 0.2) +
    facet_wrap(~source, nrow = 1) +
    scale_fill_manual(values = c(`TRUE` = "#2c7fb8", `FALSE` = "grey88"),
                      labels = c(`TRUE` = "data", `FALSE` = "none"), name = NULL) +
    labs(x = "month", y = NULL,
         title = sprintf("Data per species and month, %s (%s species)",
                         compact_months(months), nrow(cov)),
         subtitle = paste("ordered by how many months have all four;",
                          "viraemia is one estimate per species, not monthly;",
                          "\nkernels = raw non-migratory steps from that month, the fit itself",
                          "is pooled over the year")) +
    theme_minimal(base_size = 8) +
    theme(panel.grid = element_blank(),
          axis.text.y = element_text(size = max(2, min(7, 600 / nrow(cov)))))
  h <- max(4, min(60, 0.11 * nrow(cov) + 2))
  ggsave(png_file, p, width = 9, height = h, dpi = 150, bg = "white", limitsize = FALSE)
  cat(sprintf("figure : %s\n", png_file))
}
