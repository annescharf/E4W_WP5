### E4Warning
### Habitat suitability of European birds by month
### 10a - Subset BOTW_2025.gpkg to the study species (run once)
### Authors: Anne K Scharf, Murat Biricik
###
### Summary:
###   The global BirdLife GeoPackage (species/BOTW_2025.gpkg) contains range polygons
###   for ~11 000 species worldwide.  This script keeps only polygons for species that
###   appear in data/species_exclusion.rds (all species in the GBIF download, produced
###   by 03a), translating names from GBIF/IOC taxonomy to BOTW 2025 / BirdLife taxonomy
###   using data/species_name_synonyms.csv before the lookup.
###
###   This name-based approach replaces the earlier geographic bounding-box clip.
###   The geographic clip dropped species whose formal BirdLife range polygon does not
###   overlap the European extent (e.g. rare migrants and vagrants recorded in GBIF whose
###   BOTW range is centred outside Europe).  The name-based filter is exact: every
###   species in the GBIF download is included if it has a BOTW entry, regardless of
###   where its range polygon falls.
###
###   Only species with exclusion = FALSE are included (hybrids, marine species and
###   other excluded taxa are omitted), keeping the subset focused on the species
###   that will actually be modelled.
###
###   All columns and all seasonal polygon types are preserved; semantic filtering
###   (presence = 1, origin = 1) is left to the scripts that consume the file.
###
###   Output: species/BOTW_2025_eu.gpkg  (same layer name "all_species")
###   Typical size reduction: ~11 000 → ~1 000–1 200 species.
###
###   Re-run if GBIF species list (data/species_exclusion.rds) or synonym table
###   (data/species_name_synonyms.csv) change.  Safe to re-run: skips if output
###   already exists, unless overwrite_10a = TRUE (below) or overwrite = TRUE in 00_config.R.
###
### HPC: No — run once locally (< 5 min).
###
### Run: Rscript scripts/10a_clip_botw_to_europe.R

source("scripts/00_config.R")

message("=== 10a_clip_botw_to_europe.R ===")
message("  Subsets BOTW_2025.gpkg to species in data/species_exclusion.rds.")
message("  Names translated via data/species_name_synonyms.csv before lookup.")
message("  Output: ", botw_eu_file)
message("  HPC: No")

library(sf)
sf_use_s2(FALSE)   # BOTW polygons may have self-intersecting edges

#-------------------------------------------------------------------------------

botw_src  <- botw_global_file
excl_file <- "data/species_exclusion.rds"
syn_file  <- "data/species_name_synonyms.csv"

# TRUE rebuilds botw_eu_file even if it exists (e.g. after editing syn_file);
# only affects this script, unlike overwrite in 00_config.R
overwrite_10a <- TRUE

if (!file.exists(botw_src))  stop("Global BOTW file not found: ",      botw_src)
if (!file.exists(excl_file)) stop("Species exclusion table not found: ", excl_file,
                                  "\nRun 03a first.")

# Skip if the output exists. Not quit(): that would also close an interactive R / RStudio session.
if (file.exists(botw_eu_file) && !overwrite && !overwrite_10a) {
  message("  ", botw_eu_file, " already exists — skipping (set overwrite_10a = TRUE to redo).")
} else {
  #-------------------------------------------------------------------------------
  # Build the list of BOTW sci_names to query

  excl       <- readRDS(excl_file)
  excl       <- excl[!excl$exclusion, ]          # keep only exclusion = FALSE
  gbif_names <- gsub("_", " ", sub("\\.rds$", "", excl$file))
  message("  ", length(gbif_names), " non-excluded species from ", excl_file, ".")

  # Synonym table: maps GBIF / IOC names → BOTW 2025 / BirdLife names
  synonyms <- if (file.exists(syn_file)) {
    s <- read.csv(syn_file, stringsAsFactors = FALSE, na.strings = "NA")
    message("  Synonym table loaded: ", nrow(s), " mappings from ", syn_file, ".")
    s
  } else {
    message("  Synonym table not found (", syn_file, ") — using GBIF names as-is.")
    message("  Run 04b_check_name_synonyms.R first for best results.")
    data.frame(gbif_name = character(), botw_name = character(),
               stringsAsFactors = FALSE)
  }

  to_botw <- function(sp) {
    idx <- match(sp, synonyms$gbif_name)
    ifelse(!is.na(idx) & !is.na(synonyms$botw_name[idx]), synonyms$botw_name[idx], sp)
  }

  # Translated names; unique() keeps the query lean
  botw_query_names <- unique(to_botw(gbif_names))
  message("  Querying BOTW for ", length(botw_query_names), " unique translated names.")

  #-------------------------------------------------------------------------------
  # Read BOTW using an SQL IN filter on sci_name (no spatial restriction)

  safe_names <- gsub("'", "''", botw_query_names)          # escape any embedded quotes
  in_clause  <- paste0("'", safe_names, "'", collapse = ", ")
  sql_query  <- paste0("SELECT * FROM all_species WHERE sci_name IN (", in_clause, ")")

  message("  Reading BOTW with species-name filter (may take a minute) ...")
  botw_sub <- st_read(dsn   = botw_src,
                      layer = "all_species",
                      query = sql_query,
                      quiet = TRUE)

  n_spp <- length(unique(botw_sub$sci_name))
  message("  Retained ", nrow(botw_sub), " polygons for ", n_spp, " species.")

  # Report GBIF species absent from BOTW (introduced species, extreme vagrants, or
  # remaining name gaps not yet in the synonym table)
  unmatched <- sort(botw_query_names[!botw_query_names %in% unique(botw_sub$sci_name)])
  if (length(unmatched) > 0) {
    message("\n  ", length(unmatched),
            " species not found in BOTW 2025 (introduced/extinct/name gap):")
    for (sp in unmatched) message("    ", sp)
  }

  #-------------------------------------------------------------------------------

  dir.create(dirname(botw_eu_file), recursive = TRUE, showWarnings = FALSE)
  st_write(obj        = botw_sub,
           dsn        = botw_eu_file,
           layer      = "all_species",
           delete_dsn = TRUE,
           quiet      = TRUE)

  message("\n  Saved: ", botw_eu_file,
          "  (", n_spp, " species / ", nrow(botw_sub), " polygons)")
}

################################################################################
