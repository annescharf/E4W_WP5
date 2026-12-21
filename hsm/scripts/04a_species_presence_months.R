### E4Warning
### Habitat suitability of European birds by month
### 04a - Determine which calendar months each species is present in Europe
### Authors: Anne K Scharf
###
### Summary:
###   Combines data/MigratorySpeciesDatabase.xlsx with the BirdLife seasonal polygon types
###   in the global BirdLife file (botw_global_file, data/species/BOTW_2025.gpkg) to
###   determine, for each GBIF species × month, whether the species is present in Europe.
###
###   MigratorySpeciesDatabase month column codes:
###     "2"  = species in Europe as breeder this month
###     "3"  = species in Europe as non-breeder / wintering this month
###     "NA" = migration month (species passes through Europe)
###
###   BirdLife BOTW seasonal polygon types (relevant values):
###     1 = resident year-round
###     2 = breeding / summer range
###     3 = non-breeding / wintering range
###     4 = passage / migration route
###
###   Presence rule (present = TRUE) for a given species × month:
###     - Species has seasonal = 1 polygon in BOTW (resident): ALL months present
###     - Database month code = "NA" (migration): ALWAYS present
###     - Database month code = "2"  AND species has seasonal = 2 polygon: present (breeding)
###     - Database month code = "3"  AND species has seasonal = 3 polygon: present (wintering)
###     - Otherwise: absent (present = FALSE) — e.g. month = "3" but no wintering polygon
###
###   Priority order for each species:
###     1. data/species_presence_manual.csv (research-based manual assignments — highest priority)
###     2. BOTW seasonal=1 (resident): all months present
###     3. MigratorySpeciesDatabase month codes, cross-checked with BOTW seasonal types
###     4. BOTW seasonal type only (no DB entry): generic European phenology
###          seasonal=2 → Apr-Sep present (breeding); seasonal=3 → Oct-Mar present (wintering)
###          seasonal=4 → all months present (passage, conservative)
###     5. Not in BOTW or DB: all months present (conservative resident fallback)
###
###   Before matching, species names are translated via data/species_name_synonyms.csv
###   (produced by 04b_check_name_synonyms.R) to resolve known nomenclature differences
###   between GBIF taxonomy (used in occurrence filenames) and the taxonomies used by
###   BOTW 2025 and MigratorySpeciesDatabase:
###     - Sylvia → Curruca (Fregin et al. 2009 split, adopted by BirdLife 2019)
###     - Porzana → Zapornia, Aquila → Clanga, Stercorarius → Catharacta, etc.
###     - Spelling typos (sibillatrix, pygmeus, rueppellii, Dendrocopus)
###     - BOTW 2025 retaining old Larus names for Chroicocephalus/Ichthyaetus
###
###   Only species with exclusion = FALSE in data/species_exclusion.rds are processed;
###   excluded species (hybrids, marine) are silently skipped.
###   At the end the script reports included species that could not be matched to
###   BOTW or data/MigratorySpeciesDatabase.xlsx (potential name mismatches).
###
###   Output: data/species_presence_months.rds / .csv
###     species, month (1-12), present (TRUE/FALSE), month_type
###     month_type: "resident", "breeding", "non_breeding", "migration", "absent"
###
###   Months with present = FALSE are skipped by 11a–11c (11_predict_core.R).
###
### HPC: No — single pass over lookup tables, completes in seconds.
###
### Run: Rscript hsm/scripts/04a_species_presence_months.R

source("hsm/scripts/00_config.R")

message("=== 04a_species_presence_months.R ===")
message("  Combines MigratorySpeciesDatabase.xlsx + BOTW seasonal polygons")
message("  to assign presence/absence per species × calendar month.")
message("  Output: data/species_presence_months.rds — used by 11a–11c (11_predict_core.R).")
message("  HPC: No")

library(readxl)
library(sf)
sf_use_s2(FALSE)

#-------------------------------------------------------------------------------

migr_file  <- "hsm/data/MigratorySpeciesDatabase.xlsx"
syn_file   <- "hsm/data/species_name_synonyms.csv"
man_file   <- "hsm/data/species_presence_manual.csv"
dir.create("hsm/data", showWarnings = FALSE)
out_rds   <- "hsm/data/species_presence_months.rds"
out_csv   <- "hsm/data/species_presence_months.csv"

#-------------------------------------------------------------------------------
# Load synonym table: maps GBIF names → BOTW names and/or DB names

synonyms <- if (file.exists(syn_file)) {
  s <- read.csv(syn_file, stringsAsFactors = FALSE, na.strings = "NA")
  message("  Synonym table loaded: ", nrow(s), " name mappings from ", syn_file)
  s
} else {
  message("  Synonym table not found (", syn_file, ") — using GBIF names as-is.")
  data.frame(gbif_name = character(), botw_name = character(),
             db_name   = character(), note = character(),
             stringsAsFactors = FALSE)
}

# helpers: translate one GBIF name to its BOTW / DB counterpart (NA → keep original)
to_botw <- function(sp) {
  idx <- match(sp, synonyms$gbif_name)
  ifelse(!is.na(idx) & !is.na(synonyms$botw_name[idx]), synonyms$botw_name[idx], sp)
}
to_db <- function(sp) {
  idx <- match(sp, synonyms$gbif_name)
  ifelse(!is.na(idx) & !is.na(synonyms$db_name[idx]), synonyms$db_name[idx], sp)
}

#-------------------------------------------------------------------------------
# Load manual supplementary presence table
# Covers species in BOTW but absent from MigratorySpeciesDatabase where we have
# research-based month assignments (seabirds, passage waders, etc.).
# Checked BEFORE the main DB — entries here take full priority.

mon_names <- c("Jan", "Feb", "Mar", "Apr", "May", "Jun",
               "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")

manual_db <- if (file.exists(man_file)) {
  m <- read.csv(man_file, stringsAsFactors = FALSE, na.strings = "")
  # keep only relevant columns; month columns contain "2", "3", "NA", or ""
  m <- m[, c("species", mon_names)]
  message("  Manual presence table loaded: ", nrow(m), " species from ", man_file)
  m
} else {
  message("  Manual presence table not found (", man_file, ") — skipping.")
  data.frame(species = character(), stringsAsFactors = FALSE)
}

#-------------------------------------------------------------------------------
# Load MigratorySpeciesDatabase

db <- read_excel(path      = migr_file,
                 sheet     = 1,
                 col_types = "text")
db <- as.data.frame(db[, c("species", mon_names, "season")])

message(nrow(db), " species in MigratorySpeciesDatabase.")

#-------------------------------------------------------------------------------
# Load BOTW seasonal polygon types (presence = 1, origin = 1 only)
# Result: named list — species name → integer vector of seasonal polygon types

if (!file.exists(botw_global_file)) {
  stop("BirdLife file not found: ", botw_global_file)
}

botw_attr <- st_read(
  dsn   = botw_global_file,
  query = "SELECT sci_name, seasonal FROM all_species WHERE presence = 1 AND origin = 1",
  quiet = TRUE
)
botw_attr    <- as.data.frame(botw_attr)[, c("sci_name", "seasonal")]
botw_by_sp   <- tapply(botw_attr$seasonal, botw_attr$sci_name, unique, simplify = FALSE)

message(length(botw_by_sp), " species in BOTW (presence = 1, origin = 1).")

#-------------------------------------------------------------------------------
# Load exclusion table and restrict to non-excluded species

excl_file <- "hsm/data/species_exclusion.rds"
occ_files <- list.files(path = dir_occ_raw, pattern = "\\.rds$", full.names = FALSE)

if (file.exists(excl_file)) {
  excl      <- readRDS(excl_file)
  excl_flag <- excl$exclusion[match(occ_files, excl$file)]
  keep      <- is.na(excl_flag) | !excl_flag
  n_skip    <- sum(!is.na(excl_flag) & excl_flag)
  occ_files <- occ_files[keep]
  message("  Exclusion table loaded: skipping ", n_skip, " excluded species; ",
          length(occ_files), " remaining.")
} else {
  message("  data/species_exclusion.rds not found — processing all species ",
          "(run 03a first to filter excluded species).")
}

#-------------------------------------------------------------------------------
# Determine presence per species × month

sp_names  <- gsub(pattern = "_", replacement = " ",
                  x = sub(pattern = "\\.rds$", replacement = "", x = occ_files))

presence_list <- lapply(sp_names, function(sp) {

  sp_botw   <- to_botw(sp)              # translated name for BOTW lookup
  sp_db     <- to_db(sp)               # translated name for DB lookup

  botw_seas <- botw_by_sp[[sp_botw]]   # NULL if species not in BOTW

  # ---- 1. Manual supplementary table (research-based, highest priority) ----
  man_row <- manual_db[manual_db$species == sp, ]
  if (nrow(man_row) > 0) {
    month_vals <- as.character(unlist(man_row[1, mon_names]))
    is_mig <- month_vals == "NA"
    present    <- month_vals %in% c("2", "3") | is_mig
    month_type <- ifelse(!present,     "absent",
                  ifelse(month_vals == "2", "breeding",
                  ifelse(month_vals == "3", "non_breeding",
                                            "migration")))
    return(data.frame(species    = sp,
                      month      = 1:12,
                      present    = present,
                      month_type = month_type,
                      stringsAsFactors = FALSE))
  }

  # ---- 2. Resident: BOTW has a year-round polygon ----------------------
  if (!is.null(botw_seas) && 1L %in% botw_seas) {
    return(data.frame(species    = sp,
                      month      = 1:12,
                      present    = TRUE,
                      month_type = "resident",
                      stringsAsFactors = FALSE))
  }

  # ---- 3. MigratorySpeciesDatabase lookup ------------------------------
  db_row <- db[db$species == sp_db, ]

  if (nrow(db_row) == 0) {
    # Not in DB: use BOTW seasonal type to assign generic European phenology.
    # Breeding season (Europe): Apr-Sep (months 4-9)
    # Non-breeding / wintering season (Europe): Oct-Mar (months 10-12, 1-3)
    # Passage only (seasonal=4): all months present (conservative)
    if (is.null(botw_seas)) {
      # No BOTW info at all: conservative resident fallback
      return(data.frame(species    = sp,
                        month      = 1:12,
                        present    = TRUE,
                        month_type = "resident",
                        stringsAsFactors = FALSE))
    }
    has_breed  <- 2L %in% botw_seas
    has_winter <- 3L %in% botw_seas
    has_pass   <- 4L %in% botw_seas

    breed_m  <- 4:9
    winter_m <- c(10:12, 1:3)

    present <- (has_breed  & 1:12 %in% breed_m)  |
               (has_winter & 1:12 %in% winter_m) |
               has_pass   # passage: conservative all months
    month_type <- ifelse(!present,                    "absent",
                  ifelse(1:12 %in% breed_m,           "breeding",
                  ifelse(1:12 %in% winter_m,          "non_breeding",
                                                       "migration")))
    return(data.frame(species    = sp,
                      month      = 1:12,
                      present    = present,
                      month_type = month_type,
                      stringsAsFactors = FALSE))
  }

  if (nrow(db_row) > 1) {
    warning("Multiple rows for '", sp, "' in MigratorySpeciesDatabase; using first.")
    db_row <- db_row[1, ]
  }

  month_vals <- as.character(unlist(db_row[1, mon_names]))

  # ---- 4. Species in DB; cross-check with BOTW seasonal types ----------
  if (!is.null(botw_seas)) {
    has_breed  <- 2L %in% botw_seas
    has_winter <- 3L %in% botw_seas

    present <- (month_vals == "NA" | is.na(month_vals)) |  # migration: always present
               (month_vals == "2"  & has_breed)  |          # breeding months
               (month_vals == "3"  & has_winter)            # wintering months

  } else {
    # species in DB but no BOTW polygon: present for any coded month
    present <- month_vals %in% c("2", "3") | (month_vals == "NA" | is.na(month_vals))
  }

  month_type <- ifelse(!present,           "absent",
                ifelse(month_vals == "2",  "breeding",
                ifelse(month_vals == "3",  "non_breeding",
                                           "migration")))

  data.frame(species    = sp,
             month      = 1:12,
             present    = present,
             month_type = month_type,
             stringsAsFactors = FALSE)
})

presence_tbl <- do.call(rbind, presence_list)

#-------------------------------------------------------------------------------

saveRDS(object = presence_tbl, file = out_rds)
write.csv(x = presence_tbl, file = out_csv, row.names = FALSE)

#-------------------------------------------------------------------------------

resident <- length(unique(presence_tbl$species[presence_tbl$month_type == "resident"]))
in_db    <- length(unique(presence_tbl$species[presence_tbl$month_type != "resident"]))
n_absent <- sum(!presence_tbl$present)

message("\nPresence characterisation across GBIF species:")
message("  Residents (all months present)            : ", resident)
message("  Species with month-level presence data    : ", in_db)
message("  Species x month combinations excluded     : ", n_absent,
        "  (present = FALSE; 11a–11c skip these)")
message("Saved to ", out_rds)

#-------------------------------------------------------------------------------
# Diagnostic: included species not found in reference tables
# Names are translated via the synonym table before checking, so a species
# appearing here is genuinely unresolved after all known synonyms are applied.
# Residents (seasonal = 1 in BOTW) are not expected in MigratorySpeciesDatabase.

botw_residents <- names(botw_by_sp)[vapply(botw_by_sp, function(x) 1L %in% x, logical(1))]

sp_botw_all  <- vapply(sp_names, to_botw, character(1))
sp_db_all    <- vapply(sp_names, to_db,   character(1))

# exclude species already resolved via the manual table — they have correct
# month assignments by design and must not be flagged as unresolved
manual_species <- if (nrow(manual_db) > 0) manual_db$species else character(0)

not_in_botw   <- sp_names[!sp_botw_all %in% names(botw_by_sp) & !sp_names %in% manual_species]
non_residents  <- sp_names[!sp_botw_all %in% botw_residents   & !sp_names %in% manual_species]
not_in_db      <- non_residents[!sp_db_all[match(non_residents, sp_names)] %in% db$species]

both_miss <- intersect(not_in_botw, not_in_db)
only_botw <- setdiff(not_in_botw, not_in_db)
only_db   <- setdiff(not_in_db,   not_in_botw)

message("\nDiagnostic — included species not found in reference tables:")
message("  Not in BOTW (treated as resident or database-only)       : ", length(not_in_botw))
message("  Non-residents not in MigratorySpeciesDatabase (unexpected)  : ", length(not_in_db))
message("  Not in EITHER table (treated as resident)                   : ", length(both_miss))

if (length(both_miss) > 0) {
  message("\n  Species in neither BOTW nor MigratorySpeciesDatabase (all months set present):")
  for (s in sort(both_miss)) message("    ", s)
}
if (length(only_botw) > 0) {
  message("\n  Species missing from BOTW only (month-level data from database used):")
  for (s in sort(only_botw)) message("    ", s)
}
if (length(only_db) > 0) {
  message("\n  Non-resident species missing from MigratorySpeciesDatabase (BOTW seasonal types used):")
  for (s in sort(only_db)) message("    ", s)
}

# save diagnostic lists
all_miss  <- sort(c(both_miss, only_botw, only_db))
miss_tbl  <- data.frame(
  species        = all_miss,
  botw_lookup    = vapply(all_miss, to_botw, character(1)),
  db_lookup      = vapply(all_miss, to_db,   character(1)),
  not_in_botw = all_miss %in% not_in_botw,
  not_in_migr_db = all_miss %in% not_in_db,
  stringsAsFactors = FALSE
)
write.csv(x         = miss_tbl,
          file      = "hsm/data/species_presence_months_missing.csv",
          row.names = FALSE)
message("\nMissing-species diagnostic saved to data/species_presence_months_missing.csv")

################################################################################
