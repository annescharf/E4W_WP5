### E4Warning
### Spillover
### 01 - WNV infection parameters per species, from the estimated viraemia curves
### Authors: Anne K Scharf
###
### Summary:
###   Turns the delivered table of estimated WNV infection parameters into the
###   per-species epidemiology the chain reads (`epi_file`): when a bird becomes
###   infectious after it is bitten, for how long, and how much it contributes on
###   each day.
###
###   **These are real estimates, not placeholders.** They come from
###     spillover/data/estimated_WNV_infection_parameters/
###       WNV_uncalibrated_T6_dispersal_parameters.xlsx   (1597 species)
###       details_table.txt                               (what the columns mean)
###   The txt is the instruction this script follows, and it is followed as
###   written - no earlier assumption about WNV epidemiology survives in the
###   chain (decided with the user, 2026-12-22). The curves are imputed and
###   UNCALIBRATED, at a threshold of 6 log10 PFU/mL.
###
###   The delivered columns, and what the chain calls them:
###     species                        | "Genus species", the source checklist's spelling
###     threshold_log10                | 6, the viraemia threshold the rest is conditional on
###     prob_exceedance                | P(s), share of imputed curves above the threshold
###     latent_period_mean_cond        | L(s), days from infection to infectious viraemia
###     infectious_duration_mean_cond  | D(s), days of viraemia above the threshold
###     infectious_end_mean_cond       | L + D (checked, not assumed)
###     auc_excess_mean_cond           | viraemia above the threshold, summed over the window
###     mean_excess_viremia            | I(s) = AUC excess / D, the mean infectious intensity
###
###   The daily epidemiological contribution the txt prescribes is
###
###       W(s,d) = P(s) * I(s) * f(s,d)
###       f(s,d) = max(0, min(d, L+D) - max(d-1, L))
###
###   i.e. the fraction of day d the bird spends infectious, scaled by how likely
###   it is to become infectious at all and by how infectious it then is. The
###   chain's window is therefore
###       infectious_from_day = L(s)        (nothing before this)
###       infectious_to_day   = L(s) + D(s)
###   and `epi_weights()` in 00_settings.R computes f and multiplies P and I in.
###   There is no separate incubation / transmission split: the source gives one
###   latent period, and the placeholder table that added two durations is gone.
###
###   Day 1 is the interval (0, 1]. L is never below 1.57 days in the delivered
###   table and L + D never above 4.42, so no species is infectious on day 1 and
###   none past day 5 - which is the txt's "no need to model more than 5 days".
###
###   NAMES. The source follows a newer checklist than the kernel folders, so 49
###   of the 191 kernel species do not match on the name alone. `synonyms` below
###   lists the ones that are the same bird under a changed genus; they are
###   applied, written into the `epi_species` column and printed. The rest are
###   species the delivered table does not cover - non-European birds, mostly
###   Neotropical and Nearctic, with some African and Asian hornbills and
###   vultures - and they are written with NA parameters: 00_settings.R
###   decides what happens to them (`epi_missing`), this script only reports.
###   Of the 99 species of the July 2025 Donana run, exactly one needed a
###   synonym (Ixobrychus minutus = Botaurus minutus) and none is left uncovered.
###
###   Columns written (in this order):
###     species                "Genus species", as the kernel folders spell it
###     sp_tag                 "Genus_species", the join key to the HSM file names
###     epi_species            the name the source table uses (differs for synonyms)
###     name_match             "exact", "synonym" or "none"
###     threshold_log10        6
###     prob_exceedance        P(s)
###     latent_period_days     L(s)
###     infectious_duration_days D(s)
###     infectious_from_day    = L(s)
###     infectious_to_day      = L(s) + D(s)
###     auc_excess             AUC above the threshold over the whole window
###     infectious_intensity   I(s) = auc_excess / D(s)
###     has_kernel_fit         a fitted dispersal kernel exists
###     has_hsm_month          a suitability map for hsm_month exists - THIS is the
###                            rule the pipeline selects on (kernel_species())
###     has_hsm_all_months     all 12 monthly maps exist; information only
###     source                 the file the numbers come from
###
###   Input : spillover/data/estimated_WNV_infection_parameters/*.xlsx
###           spillover/data/kernels/Studies/{Genus_species}/   (folder names = the species)
###           spillover/data/hsm_maps/{hsm_set}/      (for the two has_hsm* columns)
###   Output: spillover/results/epidemiology/wnv_epi_parameters_kernel_species.csv
###
###   The simulated placeholder this replaces is still on disk, in
###   spillover/results/simulated/epidemiology/, and nothing reads it. Do not mix
###   the two: the placeholder's `incubation_days + transmission_days` is not the
###   latent period of this table.
###
### HPC: No. Seconds.
###
### Run from the project folder (e4w):
###   Rscript spillover/scripts/01_epi_parameters.R

suppressPackageStartupMessages({
  library(data.table)
  library(readxl)
})

# kernel_dir, hsm_dir, hsm_set, hsm_month, epi_file, epi_source_file: 00_settings.R
# (sourcing the settings evaluates kernel_species(), which needs the HSM maps; this
#  script does not use `species` itself and builds its own list from the folders)
source(file.path("spillover", "scripts", "00_settings.R"))

#-------------------------------------------------------------------------------
# Settings of this script

kernel_studies <- file.path(kernel_dir, "Studies")

# Kernel-folder name -> name in the delivered table. Only genus changes of the
# same bird, each one a standard split or transfer; the epithet is unchanged in
# every case, which is what makes them safe to apply automatically. Anything not
# listed here and not matching exactly is reported as uncovered, never guessed.
synonyms <- c(
  "Accipiter gularis"    = "Tachyspiza gularis",       # Japanese sparrowhawk
  "Anthropoides virgo"   = "Grus virgo",               # demoiselle crane
  "Grus vipio"           = "Antigone vipio",           # white-naped crane
  "Ixobrychus minutus"   = "Botaurus minutus",         # little bittern
  "Larus audouinii"      = "Ichthyaetus audouinii",    # Audouin's gull
  "Larus genei"          = "Chroicocephalus genei",    # slender-billed gull
  "Larus melanocephalus" = "Ichthyaetus melanocephalus", # Mediterranean gull
  "Larus ridibundus"     = "Chroicocephalus ridibundus") # black-headed gull

#-------------------------------------------------------------------------------
# The delivered parameters

if (!file.exists(epi_source_file)) stop("WNV parameter table not found: ", epi_source_file)
src <- as.data.table(read_excel(epi_source_file))
need <- c("species", "threshold_log10", "prob_exceedance", "latent_period_mean_cond",
          "infectious_duration_mean_cond", "infectious_end_mean_cond",
          "auc_excess_mean_cond", "mean_excess_viremia")
if (!all(need %in% names(src)))
  stop(epi_source_file, " is missing the columns: ",
       paste(setdiff(need, names(src)), collapse = ", "))
if (anyDuplicated(src$species))
  stop("the WNV parameter table has repeated species: ",
       paste(unique(src$species[duplicated(src$species)]), collapse = ", "))

# The two identities the txt states, checked rather than trusted: a delivery in
# which the "end" column is not L + D, or the intensity not AUC/D, would silently
# place every infectious window wrongly.
# NA first, and a non-zero duration before dividing by it: without these a single
# missing value makes both differences NA and the `if` below dies with "missing
# value where TRUE/FALSE needed" - an unreadable failure in the one script whose
# job is to check the delivery.
if (anyNA(src[, ..need]))
  stop(epi_source_file, " has missing values in: ",
       paste(names(which(colSums(is.na(src[, ..need])) > 0)), collapse = ", "))
if (any(src$infectious_duration_mean_cond <= 0))
  stop("infectious_duration_mean_cond is <= 0 for ",
       sum(src$infectious_duration_mean_cond <= 0),
       " species - the intensity I = AUC excess / D is undefined for them")
d_end <- max(abs(src$infectious_end_mean_cond -
                   (src$latent_period_mean_cond + src$infectious_duration_mean_cond)))
d_int <- max(abs(src$mean_excess_viremia -
                   (src$auc_excess_mean_cond / src$infectious_duration_mean_cond)))
if (d_end > 1e-6) stop("infectious_end_mean_cond is not latent + duration (max diff ", d_end, ")")
if (d_int > 1e-6) stop("mean_excess_viremia is not auc_excess / duration (max diff ", d_int, ")")
if (uniqueN(src$threshold_log10) != 1L)
  warning("more than one viraemia threshold in the table: ",
          paste(unique(src$threshold_log10), collapse = ", "))
cat(sprintf("%d species in %s (threshold %s log10 PFU/mL)\n",
            nrow(src), basename(epi_source_file), src$threshold_log10[1]))

#-------------------------------------------------------------------------------
# Species: the folders of the kernel data

if (!dir.exists(kernel_studies)) stop("no kernel folder: ", kernel_studies)
sp_tag <- list.dirs(path = kernel_studies, full.names = FALSE, recursive = FALSE)
if (!length(sp_tag)) stop("no species folders in ", kernel_studies)
# BOTH fit files, as kernel_species() in 00_settings.R requires: testing only the
# parameters file would make this column, and the count printed below, looser than
# the rule the pipeline actually selects on
has_fit <- file.exists(file.path(kernel_studies, sp_tag, "9_distance_fits",
                                 "9_distance_fits_parameters.csv")) &
           file.exists(file.path(kernel_studies, sp_tag, "9_distance_fits",
                                 "9_distance_fits_loo_comparison.csv"))
cat(sprintf("%d species in %s, %d of them with fitted parameters\n",
            length(sp_tag), kernel_studies, sum(has_fit)))

epi <- data.table(species = gsub(pattern = "_", replacement = " ", x = sp_tag),
                  sp_tag = sp_tag, has_kernel_fit = has_fit)
setorder(epi, species)

# exact first, then the synonym list; anything left over is uncovered
epi[, epi_species := fifelse(species %in% src$species, species,
                             unname(synonyms[species]))]
epi[, name_match := fifelse(species %in% src$species, "exact",
                    fifelse(!is.na(epi_species), "synonym", "none"))]
bad_syn <- epi[name_match == "synonym" & !epi_species %in% src$species]
if (nrow(bad_syn))
  stop("`synonyms` maps to names the WNV table does not have: ",
       paste(sprintf("%s -> %s", bad_syn$species, bad_syn$epi_species), collapse = ", "))

epi <- merge(epi, src[, .(epi_species = species, threshold_log10,
                          prob_exceedance,
                          latent_period_days       = latent_period_mean_cond,
                          infectious_duration_days = infectious_duration_mean_cond,
                          auc_excess               = auc_excess_mean_cond,
                          infectious_intensity     = mean_excess_viremia)],
             by = "epi_species", all.x = TRUE)

# The window the chain reads. L is the latent period, so nothing is infectious
# before it; the window closes at L + D.
epi[, infectious_from_day := round(latent_period_days, 6)]
epi[, infectious_to_day   := round(latent_period_days + infectious_duration_days, 6)]

#-------------------------------------------------------------------------------
# Habitat suitability maps. TWO flags, because the pipeline and "complete data"
# are not the same rule: kernel_species() in 00_settings.R selects on hsm_month
# alone (99 of 191 species in July 2025), while all 12 months is a stricter 82.

hsm_files <- list.files(path = file.path(hsm_dir, hsm_set), pattern = "_[0-9]{2}\\.tif$")
hsm_all12 <- data.table(tag = sub(pattern = "_[0-9]{2}\\.tif$", replacement = "",
                                  x = hsm_files))[, .N, by = tag][N == 12L, tag]
epi[, has_hsm_month := file.exists(file.path(hsm_dir, hsm_set,
                                             sprintf("%s_%02d.tif", sp_tag, hsm_month)))]
epi[, has_hsm_all_months := sp_tag %in% hsm_all12]
epi[, source := basename(epi_source_file)]

setcolorder(epi, c("species", "sp_tag", "epi_species", "name_match", "threshold_log10",
                   "prob_exceedance", "latent_period_days", "infectious_duration_days",
                   "infectious_from_day", "infectious_to_day", "auc_excess",
                   "infectious_intensity", "has_kernel_fit", "has_hsm_month",
                   "has_hsm_all_months", "source"))
setorder(epi, species)
dir.create(dirname(epi_file), recursive = TRUE, showWarnings = FALSE)
fwrite(epi, epi_file)

#-------------------------------------------------------------------------------
# What was matched, what was not, and whether it matters for the run

cat(sprintf("\nwritten: %s (%d species; %d matched by name, %d by synonym, %d not covered)\n",
            epi_file, nrow(epi), sum(epi$name_match == "exact"),
            sum(epi$name_match == "synonym"), sum(epi$name_match == "none")))
if (any(epi$name_match == "synonym")) {
  cat("synonyms applied:\n")
  print(epi[name_match == "synonym", .(species, epi_species)])
}
miss_run <- epi[name_match == "none" & has_hsm_month == TRUE]
if (nrow(miss_run))
  warning(nrow(miss_run), " species of the current run (kernel + map for month ", hsm_month,
          ") have NO entry in the WNV parameter table: ",
          paste(miss_run$species, collapse = ", "),
          " - `epi_missing` in 00_settings.R decides what they are worth")
cat(sprintf("not covered, but in the run for month %02d: %d of %d\n",
            hsm_month, nrow(miss_run), sum(epi$has_hsm_month)))
if (sum(epi$name_match == "none"))
  cat("not covered at all (no kernel species of this month among them unless warned above):\n  ",
      paste(epi[name_match == "none"]$species, collapse = ", "), "\n")

ok <- epi[!is.na(prob_exceedance)]
print(head(ok[, .(species, prob_exceedance, latent_period_days, infectious_duration_days,
                  infectious_intensity, infectious_to_day, has_hsm_month)], 5))
cat(sprintf("\nranges over the %d covered species: P %.3f-%.3f, latent %.2f-%.2f d, infectious %.2f-%.2f d, intensity %.2f-%.2f\n",
            nrow(ok), min(ok$prob_exceedance), max(ok$prob_exceedance),
            min(ok$latent_period_days), max(ok$latent_period_days),
            min(ok$infectious_duration_days), max(ok$infectious_duration_days),
            min(ok$infectious_intensity), max(ok$infectious_intensity)))
cat(sprintf("longest window: %.2f days -> %d modelled days (n_days_max = %d)\n",
            max(ok$infectious_to_day), as.integer(ceiling(max(ok$infectious_to_day))), n_days_max))

# The worked example of details_table.txt, recomputed from the table that was
# just written: if this stops matching, the formula and the delivery disagree.
# (taken from the source table, because the example species need not have a kernel)
ex <- src[species == "Acanthis flammea"]
if (nrow(ex)) {
  from <- ex$latent_period_mean_cond
  to   <- ex$infectious_end_mean_cond
  dd   <- 1:5
  f    <- pmax(0, pmin(dd, to) - pmax(dd - 1, from))
  cat(sprintf("check (details_table.txt example, Acanthis flammea; expected f 0.000 0.188 1.000 0.867 0.000, total W 1.036)\n  f = %s, W = %s, total W %.3f\n",
              paste(sprintf("%.3f", f), collapse = " "),
              paste(sprintf("%.3f", ex$prob_exceedance * ex$mean_excess_viremia * f), collapse = " "),
              sum(ex$prob_exceedance * ex$mean_excess_viremia * f)))
}
