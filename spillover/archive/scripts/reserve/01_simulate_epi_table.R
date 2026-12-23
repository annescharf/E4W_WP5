### E4Warning
### Spillover
### 01 - Simulated WNV epidemiology per species (incubation and infectious window)
### Authors: Anne K Scharf
###
### RETIRED on 2026-12-22, kept because the record is never deleted. The real
### estimates arrived that day (spillover/data/estimated_WNV_infection_parameters/)
### and `01_epi_parameters.R` replaced this script as step 01. NOTHING READS WHAT
### THIS WRITES any more, and nothing in the live pipeline should: the placeholder's
### `incubation_days + transmission_days` is not the latent period of the real
### table, and its `infectious_period_days` was drawn from a range, not estimated.
###
### It no longer writes to `epi_file`. Until 2026-12-22 it did, and after the
### overhaul `epi_file` points at the REAL table - so running this script
### overwrote the estimates with placeholders and then stopped the whole pipeline,
### `read_epi()` finding neither `prob_exceedance` nor `infectious_intensity`.
### The output path below is now hard-coded into the retired folder.
###
### Everything under "Summary" describes the state of the project BEFORE that day
### and is left as it was written, except where it would mislead about the live
### pipeline: `apc` no longer exists (the weightings are `step1` and `ap`), and
### host competence is not a separate factor any more - it is P(s) x I(s) inside
### the daily epidemiological weight W(s,d) = P(s) x I(s) x f(s,d).
###
### Summary:
###   The community weights of 08 (step 2) need, per species, when a bird becomes
###   infectious after it is bitten and for how long it stays infectious:
###     w_s,n = abundance x prevalence x competence x "infectious on day n"
###   Those numbers are not in the project yet, so this script writes a PLACEHOLDER
###   table for every species that has a fitted dispersal kernel in `spillover/data/kernels`,
###   i.e. for every species the dispersal model can actually propagate.
###
###   **Nothing here is from the literature.** Incubation time, transmission time
###   and the duration of the infectious period are drawn from ranges that are of
###   the right order for WNV in birds, so the pipeline can be run end to end and
###   the shape of the result inspected; every row says so in its `source` column.
###   Replace the table with measured or literature values before any result from it
###   is reported.
###
###   Draws are seeded by the species name, so a species always gets the same values,
###   whatever else is in the table and in whatever order the species are read.
###
###   Columns (all ten, in the order written):
###     species                "Genus species", as 08 and the kernel folders spell it
###     sp_tag                 "Genus_species", the join key to the HSM file names
###     incubation_days        days from infection until the bird is viraemic
###     transmission_days      days from then until the viraemia can infect a vector
###     infectious_period_days days of viraemia above the infectious threshold
###     infectious_from_day    = incubation + transmission   (day the weight turns on)
###     infectious_to_day      = from + infectious_period    (day it turns off again)
###     has_kernel_fit         a fitted dispersal kernel exists (TRUE for every row
###                            at the moment: the species list comes from those folders)
###     has_hsm_month          a suitability map for hsm_month exists - THIS is the
###                            rule the pipeline selects on (kernel_species(), 99 of
###                            191 for July 2025)
###     has_hsm_all_months     all 12 monthly maps exist (82 of 191); information only
###     source                 the "SIMULATED" marker, one per row
###
###   The two definitions above are the convention this placeholder uses; the real
###   table may split infection -> infectiousness differently. Whoever fills it in
###   has to state which of the two durations ends where, because
###   infectious_from_day adds them.
###
###   Input : spillover/data/kernels/Studies/{Genus_species}/   (folder names = the species)
###           spillover/data/hsm_maps/{hsm_set}/      (for the two has_hsm* columns)
###   Output: spillover/results/simulated/epidemiology/wnv_epi_parameters_kernel_species.csv
###           (hard-coded below as `sim_epi_file` - NOT `epi_file`, which is the
###            real table since 2026-12-22)
###
###   The older 100-species table in the same folder (wnv_epi_parameters_simulated.csv)
###   is read by nothing: it drew its values in sequence from one seed, so a species
###   in both tables has DIFFERENT values there. Do not mix the two.
###
### HPC: No. Seconds.
###
### Run from the project folder (e4w):
###   Rscript spillover/scripts/reserve/01_simulate_epi_table.R

suppressPackageStartupMessages({
  library(data.table)
})

# kernel_dir, hsm_dir, hsm_set, hsm_month, kernel_species(): 00_settings.R
# (sourcing the settings evaluates kernel_species(), which needs the HSM maps; this
#  script does not use `species` itself and builds its own list from the folders)
source(file.path("spillover", "scripts", "00_settings.R"))

#-------------------------------------------------------------------------------
# Settings of this script

kernel_studies <- file.path(kernel_dir, "Studies")
master_seed    <- 20261217L

# simulated ranges (WNV in birds; orders of magnitude only, NOT literature values)
incub_range  <- c(0.5, 3.0)     # days from infection to infectiousness
transm_range <- c(0.2, 1.5)     # days from infectiousness to onward transmission
infect_range <- c(1.0, 6.0)     # days of viraemia above the infectious threshold

#-------------------------------------------------------------------------------
# Species: the folders of the kernel data

if (!dir.exists(kernel_studies)) stop("no kernel folder: ", kernel_studies)
sp_tag <- list.dirs(path = kernel_studies, full.names = FALSE, recursive = FALSE)
if (!length(sp_tag)) stop("no species folders in ", kernel_studies)
has_fit <- file.exists(file.path(kernel_studies, sp_tag, "9_distance_fits",
                                 "9_distance_fits_parameters.csv"))
cat(sprintf("%d species in %s, %d of them with fitted parameters\n",
            length(sp_tag), kernel_studies, sum(has_fit)))

epi <- data.table(species = gsub(pattern = "_", replacement = " ", x = sp_tag), sp_tag = sp_tag,
                  has_kernel_fit = has_fit)
setorder(epi, species)

# Habitat suitability maps. TWO flags, because the pipeline and "complete data"
# are not the same rule: kernel_species() in 00_settings.R selects on hsm_month
# alone (99 of 191 species in July 2025), while all 12 months is a stricter
# 82. Filtering this table on the 12-month flag would drop 17 species that
# 05-09 do run.
hsm_files <- list.files(path = file.path(hsm_dir, hsm_set), pattern = "_[0-9]{2}\\.tif$")
hsm_all12 <- data.table(tag = sub(pattern = "_[0-9]{2}\\.tif$", replacement = "",
                                  x = hsm_files))[, .N, by = tag][N == 12L, tag]
epi[, has_hsm_month := file.exists(file.path(hsm_dir, hsm_set,
                                             sprintf("%s_%02d.tif", sp_tag, hsm_month)))]
epi[, has_hsm_all_months := sp_tag %in% hsm_all12]

#-------------------------------------------------------------------------------
# Simulated parameters, one reproducible seed per species

# A real hash, not a checksum. The previous version summed the character codes
# weighted by position and scaled by a prime, which never reached the modulo and
# therefore collided whenever two names shared a weighted sum: over the 489
# species with suitability maps it gave only 482 distinct seeds (e.g. Anas crecca
# / Iduna opaca). Colliding species get IDENTICAL parameters, silently.
sp_seed <- function(sp) {
  h <- 2166136261                      # FNV-1a, 32 bit, in doubles
  for (ch in utf8ToInt(sp)) {
    h <- bitwXor(as.integer(h %% 2^31), ch)
    h <- (h * 16777619 + master_seed) %% 2^31
  }
  as.integer(h)
}

draw <- function(sp) {
  # kind = is pinned: set.seed() keeps whatever RNGkind() is current, so a session
  # that switched to L'Ecuyer-CMRG (parallel::clusterSetRNGStream does that) would
  # otherwise produce a different table from the same seeds
  set.seed(sp_seed(sp), kind = "Mersenne-Twister")
  data.table(
    incubation_days        = round(x = runif(n = 1, min = incub_range[1],  max = incub_range[2]),  digits = 2),
    transmission_days      = round(x = runif(n = 1, min = transm_range[1], max = transm_range[2]), digits = 2),
    infectious_period_days = round(x = runif(n = 1, min = infect_range[1], max = infect_range[2]), digits = 2))
}
# every species must get its own seed: a collision would hand two species the
# same parameters without any sign of it in the output
seeds <- vapply(epi$species, sp_seed, integer(1))
if (anyDuplicated(seeds))
  stop("seed collision for: ",
       paste(epi$species[seeds %in% seeds[duplicated(seeds)]], collapse = ", "))

epi <- cbind(epi, rbindlist(lapply(epi$species, draw)))
epi[, infectious_from_day := round(x = incubation_days + transmission_days, digits = 2)]
epi[, infectious_to_day   := round(x = infectious_from_day + infectious_period_days, digits = 2)]
epi[, source := "SIMULATED - placeholder, not from the literature"]

setcolorder(epi, c("species", "sp_tag", "incubation_days", "transmission_days",
                   "infectious_period_days", "infectious_from_day", "infectious_to_day",
                   "has_kernel_fit", "has_hsm_month", "has_hsm_all_months", "source"))
# NOT `epi_file`: that setting points at the real table of 01_epi_parameters.R
# since 2026-12-22, and writing this placeholder over it breaks every script that
# reads it. This script writes into the retired folder and nothing reads it.
sim_epi_file <- file.path("spillover", "results", "simulated", "epidemiology",
                          "wnv_epi_parameters_kernel_species.csv")
dir.create(dirname(sim_epi_file), recursive = TRUE, showWarnings = FALSE)
fwrite(epi, sim_epi_file)

cat(sprintf("written: %s (%d species; %d with a map for month %02d - the pipeline's rule - and %d with all 12)\n",
            sim_epi_file, nrow(epi), sum(epi$has_hsm_month), hsm_month,
            sum(epi$has_hsm_all_months)))
print(epi[1:5, .(species, incubation_days, transmission_days, infectious_period_days,
                 infectious_from_day, infectious_to_day, has_hsm_month)])
cat(sprintf("\nranges: incubation %.2f-%.2f, transmission %.2f-%.2f, infectious %.2f-%.2f days\n",
            min(epi$incubation_days), max(epi$incubation_days),
            min(epi$transmission_days), max(epi$transmission_days),
            min(epi$infectious_period_days), max(epi$infectious_period_days)))
