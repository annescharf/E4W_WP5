### E4Warning
### Habitat suitability of European birds by month
### 03a - Build species exclusion table
### Authors: Anne K Scharf
###
### Summary:
###   Builds and saves data/species_exclusion.rds: a table of every species file
###   in dir_occ_raw with columns 'exclusion' (TRUE/FALSE) and 'reason':
###     "hybrid"          — GBIF hybrid taxa (file name contains _x_)
###     "marine"          — pelagic seabirds with no land habitat (genus list below)
###   The "too few records" flag is added later by 03c after thinning (03b).
###   Run this script once locally before submitting 03b as a SLURM array job.
###
### HPC: No — seconds; run once locally before the array job.
###
### Run: Rscript hsm/scripts/03a_build_exclusion_table.R

source("hsm/scripts/00_config.R")

message("=== 03a_build_exclusion_table.R ===")
message("  Flags hybrids and marine species in data/species_exclusion.rds.")
message("  Run once locally before submitting 03b as a SLURM array.")
message("  HPC: No.")

dir.create("hsm/data", showWarnings = FALSE)

files <- list.files(path = dir_occ_raw, pattern = "\\.rds$")

# Genera of truly pelagic seabirds: their records in Europe are at sea, so
# terrestrial habitat-suitability models are not meaningful for them.
marine_genera <- c(
  # Diomedeidae — albatrosses
  "Diomedea", "Thalassarche", "Phoebastria", "Phoebetria",
  # Procellariidae — fulmars, petrels, shearwaters
  "Fulmarus", "Daption", "Pterodroma", "Puffinus", "Ardenna", "Calonectris", "Bulweria",
  # Hydrobatidae / Oceanitidae — storm petrels
  "Hydrobates", "Oceanodroma", "Oceanites", "Pelagodroma", "Fregetta",
  # Phaethontidae — tropicbirds
  "Phaethon",
  # Fregatidae — frigatebirds
  "Fregata",
  # Sulidae — gannets and boobies
  "Morus", "Sula",
  # Alcidae — auks, guillemots, puffins
  "Alca", "Alle", "Fratercula", "Uria", "Cepphus", "Synthliboramphus",
  # Laridae — kittiwakes
  "Rissa"
)

excl <- data.frame(
  file      = files,
  species   = species_from_file(files),
  exclusion = FALSE,
  reason    = NA_character_,
  stringsAsFactors = FALSE
)

# hybrids: GBIF writes hybrid names as "Genus sp1 x Genus sp2"; after sp_file() → _x_
is_hybrid <- grepl(pattern = "_x_", x = files, fixed = TRUE)
excl$exclusion[is_hybrid] <- TRUE
excl$reason[is_hybrid]    <- "hybrid"

# marine: genus (first word of the file name) matches a known pelagic genus
genera    <- sub(pattern = "_.*$", replacement = "", x = files)
is_marine <- genera %in% marine_genera & !excl$exclusion
excl$exclusion[is_marine] <- TRUE
excl$reason[is_marine]    <- "marine"

saveRDS(object = excl, file = "hsm/data/species_exclusion.rds")

message(sum(is_hybrid), " hybrid(s) and ", sum(is_marine),
        " marine species flagged for exclusion.")
message("Exclusion table saved: data/species_exclusion.rds (",
        sum(!excl$exclusion), " of ", nrow(excl), " species to be processed by 03b).")

################################################################################
