### E4Warning
### Spillover
### 03 - WNV infection parameters per species, from the estimated viraemia curves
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
###   none past day 5 - comfortably inside the txt's "maximum of 5 or 6 days
###   post-infection", of which n_days_max takes the upper, 6.
###
###   NAMES. The source follows a newer checklist than the kernel folders, so 49
###   of the 191 kernel species do not match on the name alone. The translation
###   comes from spillover/results/species_names/species_names.csv
###   (02_species_names.R), not from a list in this file, and is written into the
###   `epi_species` column and printed. The rest are
###   species the delivered table does not cover - non-European birds, mostly
###   Neotropical and Nearctic, with some African and Asian hornbills and
###   vultures - and they are written with NA parameters. They are simply not
###   modelled (05 drops them), so this script only reports them.
###   Of the 99 species of the July Donana run, exactly one needed a
###   synonym (Ixobrychus minutus = Botaurus minutus) and none is left uncovered.
###   That count was taken before the 2023 suitability set replaced the 2025 one
###   (2026-12-28): the species list depends on the maps, so re-measure it with
###   the rerun. The synonym itself does not depend on the maps.
###
###   REDUCED 2026-12-25, when it came out of the archive into spillover/scripts/
###   (user). Two things of the first build are NOT carried over:
###     * has_hsm_month / has_hsm_all_months - "does a map file exist". The gate
###       is now 05_start_pixels.R, which asks the sharper question: does this
###       species have a suitability VALUE AT THE START PIXEL in the modelled
###       week? File existence cannot answer that and would read as a second,
###       looser species list.
###     * the `epi_missing` fallback - under the one-pixel aim a species without
###       all four data sets is not modelled at all, so there is nothing to
###       configure about what a species with no parameters is worth.
###   What it is FOR, now: it is the one place that (a) checks the delivery, (b)
###   names the species as the WNV table does, (c) turns L and D into the window
###   the chain reads.
###   The curves are uncalibrated and WILL be redelivered; a redelivery should
###   break this script loudly rather than change numbers quietly in two others.
###
###   Columns written (in this order):
###     species                "Genus species", as the kernel folders spell it
###     sp_tag                 "Genus_species", the join key to the HSM file names
###     species_ebird_2024     the accepted eBird 2024 name, from the crosswalk
###     epi_species            the name the WNV table uses (differs where the
###                            checklists do)
###     name_match             "exact", "crosswalk" or "none"
###     threshold_log10        6
###     prob_exceedance        P(s)
###     latent_period_days     L(s)
###     infectious_duration_days D(s)
###     infectious_from_day    = L(s)
###     infectious_to_day      = L(s) + D(s)
###     auc_excess             AUC above the threshold over the whole window
###     infectious_intensity   I(s) = auc_excess / D(s)
###     has_kernel_fit         a fitted dispersal kernel exists
###     source                 the file the numbers come from
###
###   Input : spillover/results/species_names/species_names.csv          (02)
###           spillover/data/estimated_WNV_infection_parameters/*.xlsx
###           spillover/data/kernels/Studies/{Genus_species}/   (folder names = the species)
###   Output: spillover/results/epidemiology/wnv_epi_parameters_kernel_species.csv
###           Read by 05_start_pixels.R and by
###           06_species_spread.R, through epi_weights() in 00_settings.R.
###
###
### HPC: No. Seconds.
###
### Run from the project folder (e4w):
###   Rscript spillover/scripts/03_epi_parameters.R

suppressPackageStartupMessages({
  library(data.table)
  library(readxl)
})

# kernel_dir, epi_file, epi_source_file, n_days_max: 00_settings.R
source(file.path("spillover", "scripts", "00_settings.R"))

#-------------------------------------------------------------------------------
# Settings of this script

kernel_studies <- file.path(kernel_dir, "Studies")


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
# BOTH fit files, as read_fits() in 00_kernel_functions.R requires: testing only the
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

# The name this species has in the WNV table, from the crosswalk
# (02_species_names.R). This script used to carry an eight-entry synonym list of
# its own; it was built kernels -> WNV table and then applied, by 05, to the
# maps and the eBird layers too, which it had never been checked against. It
# missed Clanga pomarina = Aquila pomarina on the map side. The list is gone:
# the crosswalk resolves all four deliveries against the eBird 2024 taxonomy and
# is the only place a name is translated (decision 2026-12-26).
nm_tab <- read_names()
epi[, species_ebird_2024 := unname(nm_tab$species_ebird_2024[
      match(name_key(x = species, names_tab = nm_tab), nm_tab$code)])]
epi[, epi_species := unname(name_as(x = species, source = "viremia", names_tab = nm_tab))]
epi[, name_match := fifelse(is.na(epi_species), "none",
                    fifelse(epi_species == species, "exact", "crosswalk"))]
no_key <- epi[is.na(species_ebird_2024), species]
if (length(no_key))
  stop(length(no_key), " kernel species are not in the crosswalk - it was built ",
       "from a different kernel delivery. Re-run 02_species_names.R.\n  ",
       paste(head(no_key, 5), collapse = ", "))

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

epi[, source := basename(epi_source_file)]

setcolorder(epi, c("species", "sp_tag", "species_ebird_2024", "epi_species",
                   "name_match", "threshold_log10",
                   "prob_exceedance", "latent_period_days", "infectious_duration_days",
                   "infectious_from_day", "infectious_to_day", "auc_excess",
                   "infectious_intensity", "has_kernel_fit", "source"))
setorder(epi, species)
dir.create(dirname(epi_file), recursive = TRUE, showWarnings = FALSE)
fwrite(epi, epi_file)

#-------------------------------------------------------------------------------
# What was matched, what was not, and whether it matters for the run

cat(sprintf("\nwritten: %s (%d species; %d matched by name, %d through the crosswalk, %d not covered)\n",
            epi_file, nrow(epi), sum(epi$name_match == "exact"),
            sum(epi$name_match == "crosswalk"), sum(epi$name_match == "none")))
if (any(epi$name_match == "crosswalk")) {
  cat("names translated by the crosswalk:\n")
  print(epi[name_match == "crosswalk", .(species, species_ebird_2024, epi_species)])
}
uncovered <- epi[name_match == "none"]
if (nrow(uncovered))
  cat(sprintf("not covered by the WNV table: %d of %d species with a kernel folder
  %s
",
              nrow(uncovered), nrow(epi), paste(uncovered$species, collapse = ", ")))

ok <- epi[!is.na(prob_exceedance)]
print(head(ok[, .(species, prob_exceedance, latent_period_days, infectious_duration_days,
                  infectious_intensity, infectious_to_day)], 5))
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
  # as many days as the window needs, not a hardcoded 5: a redelivery with a
  # longer window would otherwise be checked on a truncated example
  dd   <- seq_len(max(5L, as.integer(ceiling(to))))
  f    <- pmax(0, pmin(dd, to) - pmax(dd - 1, from))
  w    <- ex$prob_exceedance * ex$mean_excess_viremia * f
  cat(sprintf("check (details_table.txt example, Acanthis flammea; expected f 0.000 0.188 1.000 0.867 0.000, total W 1.036)\n  f = %s, W = %s, total W %.3f\n",
              paste(sprintf("%.3f", f), collapse = " "),
              paste(sprintf("%.3f", w), collapse = " "), sum(w)))
  # AND IT IS A CHECK, not a print (2026-12-27): until today the expected values
  # were only quoted in the message and nothing compared them, so the one
  # regression guard on W(s,d) depended on a human reading stdout.
  f_exp <- c(0.000, 0.188, 1.000, 0.867, 0.000)
  d_f <- max(abs(f[seq_along(f_exp)] - f_exp))
  d_w <- abs(sum(w) - 1.036)
  if (d_f > 5e-4 || d_w > 5e-4)
    stop("the worked example of details_table.txt no longer reproduces: f differs by ",
         signif(d_f, 3), ", total W by ", signif(d_w, 3),
         " - the formula and the delivery disagree, or the delivery changed")
  if (length(f) > length(f_exp) && any(f[-seq_along(f_exp)] > 0))
    warning("the example species now has a window longer than the 5 days ",
            "details_table.txt tabulates - check the delivery's own example")
}
