### E4Warning
### Habitat suitability of European birds by month
### 04b - Check nomenclature for species not found in BOTW or MigratorySpeciesDatabase
### Authors: Anne K Scharf
###
### Summary:
###   Reads data/species_presence_months_missing.csv (produced by 04a) and tries to
###   find matching names in BOTW (botw_global_file, data/species/BOTW_2025.gpkg) and
###   data/MigratorySpeciesDatabase.xlsx using:
###     1. Fuzzy string matching (base R adist, normalised by string length)
###     2. Genus-level matching: if the genus matches exactly, rank candidates by
###        epithet similarity
###   The top candidate per source table is reported, along with a similarity score
###   (0 = identical, 1 = completely different).
###
###   Output: data/species_presence_months_synonyms.csv
###     columns: species, not_in_botw, not_in_migr_db,
###              botw_best_match, botw_score,
###              db_best_match,   db_score
###
###   Interpret: a low score (< 0.25) with a matching genus is a strong synonym hint.
###   Verify each suggestion against the BirdLife / IOC master list before updating
###   the GBIF occurrence filenames or the MigratorySpeciesDatabase.
###
### HPC: No
### Run: Rscript hsm/scripts/04b_check_name_synonyms.R

source("hsm/scripts/00_config.R")

message("=== 04b_check_name_synonyms.R ===")
message("  Fuzzy-matches missing species names against BOTW and MigratorySpeciesDatabase.")
message("  Output: data/species_presence_months_synonyms.csv")
message("  HPC: No")

library(readxl)
library(sf)
sf_use_s2(FALSE)

#-------------------------------------------------------------------------------

miss_file <- "hsm/data/species_presence_months_missing.csv"
if (!file.exists(miss_file)) {
  stop("Missing-species file not found: ", miss_file, "\nRun 04a_species_presence_months.R first.")
}
miss <- read.csv(miss_file, stringsAsFactors = FALSE)
message(nrow(miss), " species to check.")

#-------------------------------------------------------------------------------
# Candidate names from BOTW

botw_attr <- st_read(
  dsn   = botw_global_file,
  query = "SELECT DISTINCT sci_name FROM all_species",
  quiet = TRUE
)
botw_names <- sort(unique(as.character(botw_attr$sci_name)))
message(length(botw_names), " unique names in BOTW.")

#-------------------------------------------------------------------------------
# Candidate names from MigratorySpeciesDatabase

mon_names <- c("Jan", "Feb", "Mar", "Apr", "May", "Jun",
               "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")
db        <- read_excel(path      = "hsm/data/MigratorySpeciesDatabase.xlsx",
                        sheet     = 1,
                        col_types = "text")
db_names  <- sort(unique(as.character(db$species)))
message(length(db_names), " unique names in MigratorySpeciesDatabase.")

#-------------------------------------------------------------------------------
# Fuzzy matching helper
# Returns the best-matching name and a normalised edit distance (0 = identical,
# 1 = completely different).  Genus-exact matches are preferred over cross-genus.

best_match <- function(query, candidates) {
  if (length(candidates) == 0) return(c(match = NA_character_, score = NA_real_))

  query_genus <- strsplit(query, " ")[[1]][1]

  # normalised edit distances
  d     <- adist(x = query, y = candidates, ignore.case = TRUE)[1, ]
  d_norm <- d / pmax(nchar(query), nchar(candidates))

  # exact-genus bonus: halve the normalised distance to push same-genus candidates up
  cand_genus <- vapply(strsplit(candidates, " "), `[`, character(1), 1)
  d_adj       <- ifelse(cand_genus == query_genus, d_norm * 0.5, d_norm)

  best_idx   <- which.min(d_adj)
  c(match = candidates[best_idx],
    score = round(d_norm[best_idx], 3))
}

#-------------------------------------------------------------------------------

results <- lapply(seq_len(nrow(miss)), function(i) {
  sp <- miss$species[i]

  botw_res <- if (miss$not_in_botw[i]) best_match(sp, botw_names) else c(match = NA, score = NA)
  db_res   <- if (miss$not_in_migr_db[i]) best_match(sp, db_names)   else c(match = NA, score = NA)

  data.frame(
    species        = sp,
    not_in_botw = miss$not_in_botw[i],
    not_in_migr_db = miss$not_in_migr_db[i],
    botw_best_match = botw_res["match"],
    botw_score      = as.numeric(botw_res["score"]),
    db_best_match   = db_res["match"],
    db_score        = as.numeric(db_res["score"]),
    stringsAsFactors = FALSE,
    row.names        = NULL
  )
})

out <- do.call(rbind, results)
out <- out[order(out$not_in_botw * out$botw_score +
                 out$not_in_migr_db * ifelse(is.na(out$db_score), 1, out$db_score)), ]

write.csv(x = out, file = "hsm/data/species_presence_months_synonyms.csv", row.names = FALSE)

#-------------------------------------------------------------------------------
# Console summary: strong synonym candidates (score < 0.25)

strong_botw <- out[!is.na(out$botw_score) & out$botw_score < 0.25, ]
strong_db   <- out[!is.na(out$db_score)   & out$db_score   < 0.25, ]

message("\nStrong synonym candidates for BOTW (score < 0.25):")
if (nrow(strong_botw) == 0) {
  message("  none")
} else {
  for (i in seq_len(nrow(strong_botw))) {
    message(sprintf("  %-40s -> %-40s  (score %.3f)",
                    strong_botw$species[i],
                    strong_botw$botw_best_match[i],
                    strong_botw$botw_score[i]))
  }
}

message("\nStrong synonym candidates for MigratorySpeciesDatabase (score < 0.25):")
if (nrow(strong_db) == 0) {
  message("  none")
} else {
  for (i in seq_len(nrow(strong_db))) {
    message(sprintf("  %-40s -> %-40s  (score %.3f)",
                    strong_db$species[i],
                    strong_db$db_best_match[i],
                    strong_db$db_score[i]))
  }
}

message("\nFull results saved to data/species_presence_months_synonyms.csv")

################################################################################
