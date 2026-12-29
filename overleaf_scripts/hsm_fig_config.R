### E4Warning — Deliverable D5.6, figures of the habitat suitability sections
### Shared settings of the hsm_fig_* scripts
### Authors: Claude (assistant), Anne K Scharf
###
### Summary:
###   Settings shared by every figure script of this folder: which suitability set is
###   the example year of the deliverable, where its maps are, where the figures go,
###   and the few helpers they have in common. Nothing here writes into hsm/.
###
###   The example year is 2023 (Anne Scharf, 2026-12-28): the same models — fitted
###   per calendar month on the occurrence window 2016-2025 — projected onto the
###   environmental conditions of 2023, so that suitability, the eBird abundance
###   epoch and the modelled outbreak date are all 2023. The 2025 projections are
###   no longer used by anything; their figure files stay in out/2025/.
###
### Sourced by the other scripts; not run on its own.

library(terra)
library(data.table)

#-------------------------------------------------------------------------------
# Which set, and where its maps are

map_year <- "2023"

# The HSM pipeline writes to hsm/results/maps/{set}/; of the two sets only 2025 was
# ever copied there, while 2023 was downloaded from the HPC straight into the
# spillover copy. Either location is read, hsm/ first, and neither is written to.
map_dirs <- c(file.path("hsm/results/maps", map_year),
              file.path("spillover/data/hsm_maps", map_year))
dir_maps <- map_dirs[dir.exists(map_dirs)][1]
if (is.na(dir_maps)) {
  stop("no suitability maps for set ", map_year, " in: ", paste(map_dirs, collapse = ", "))
}

# <Genus>_<species>_<MM>.tif, integer suitability 0-1000, 1/120 degrees (~1 km),
# EPSG:4326, NA outside the BirdLife range + 200 km and outside the months of
# presence in Europe
map_file <- function (sp, m) file.path(dir_maps, sprintf("%s_%02d.tif", sp, m))

# every species x month map of the set
map_inventory <- function () {
  f <- list.files(path = dir_maps, pattern = "[.]tif$")
  data.table(file    = f,
             species = sub(pattern = "_[0-9]{2}[.]tif$", replacement = "", x = f),
             month   = as.integer(sub(pattern = "^.*_([0-9]{2})[.]tif$", replacement = "\\1", x = f)))
}

#-------------------------------------------------------------------------------
# Other inputs (all read-only)

eu_file  <- "hsm/data/Europe.gpkg"       # country borders for the maps
dir_occ  <- "hsm/data/gbif_occurrence_data_per_species_eu_2016_2025"  # one .rds per species
occ_years <- 2016:2025                   # the window the models were fitted on

# order, family, marine and waterbird flag per species, from the BirdLife checklist
# (written by hsm/scripts/presentation/p01_inventory.R, read here only)
species_table_file <- "hsm/local/presentation/derived/inventory_species.csv"

#-------------------------------------------------------------------------------
# Output

dir_out <- file.path("overleaf/local/figures/out", map_year)
dir_mon <- file.path(dir_out, "months")   # the single maps, one file per month
for (d in c(dir_out, dir_mon)) dir.create(d, showWarnings = FALSE, recursive = TRUE)

#-------------------------------------------------------------------------------
# Processing

n_workers <- 3L     # this machine has 8 cores and ~8 GB free while a spillover run is on
agg_fact  <- 5L     # 1 km -> 5 km for the Europe-wide figures
crs_plot  <- "EPSG:3035"   # ETRS89 / LAEA Europe, for the ggplot maps

# threshold per species and month: this quantile of the suitability at the GBIF records
# of that calendar month (10th percentile training presence), as in the presentation chain
thr_quantile    <- 0.10
thr_min_records <- 20      # fewer records -> median threshold over all species x months
thr_max_records <- 5000    # random subsample of record cells per species x month

# marine species are left out of the richness figures (project aim: all birds but marine)
marine_families <- c("Alcidae", "Diomedeidae", "Fregatidae", "Hydrobatidae", "Oceanitidae",
                     "Phaethontidae", "Procellariidae", "Stercorariidae", "Sulidae")

month_lab <- substr(month.name, start = 1, stop = 3)

sp_label <- function (sp) gsub(pattern = "_", replacement = " ", x = sp)
