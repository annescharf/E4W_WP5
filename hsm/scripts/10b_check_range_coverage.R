### E4Warning
### Habitat suitability of European birds by month
### 10b - Range coverage check: % of GBIF observations inside BirdLife range polygon,
###       with one map per species
### Authors: Anne K Scharf
###
### Summary:
###   For each species in the GBIF occurrence data (dir_occ_raw), counts the fraction
###   of observations that fall outside the species' BirdLife extant range
###   (presence = 1), using all six origin types together:
###     1 native, 2 reintroduced, 3 introduced, 4 vagrant, 5 origin uncertain,
###     6 assisted colonisation.
###   In addition, the % of records inside the polygons of each origin type is given
###   separately (NA when the species has no polygon of that type).  Origin polygons
###   can overlap, so these % do not add up to the overall % inside.
###   The same rasterised ranges are used to draw a map per species (make_plots), so
###   the range is read and rasterised only once for the table and the maps.
###
###   Range test (raster):
###   Each origin type of a species' range is rasterised on its own grid at
###   range_res = 1 deg (~111 km N-S, ~70 km E-W at 50 N) in EPSG:4326 with
###   touches = TRUE, i.e. every cell the polygon touches counts as inside; records
###   are then looked up by cell, and a record is inside when it is inside any origin
###   type.  Records up to ~1 cell outside the drawn range edge therefore count as
###   inside, so the check flags records far outside the range (vagrants,
###   misidentifications), not those just past the edge.  The full-resolution
###   BirdLife coastlines (e.g. Acanthis flammea: 4 polygons, 1.8 million vertices)
###   made an exact point-in-polygon test take many minutes per species; rasterising
###   is fast and needs no geometry repair (identical raster with and without makeValid).
###
###   Name matching (GBIF -> BirdLife):
###   species/BOTW_2025_eu.gpkg stores ranges under BirdLife names (10a translated
###   them with data/species_name_synonyms.csv), so the same table is applied here
###   before the lookup (pass 1).  Species still without a range are resolved with
###   taxize::gna_verifier (batched in chunks of 50, cached to data/synonym_cache.rds)
###   and the candidate names are looked up in the global species/BOTW_2025.gpkg
###   (pass 2), since 10a did not copy them into the European file.
###
###   Maps (make_plots = TRUE; species with more than min_pct_outside % outside):
###   on one map per species
###     - the rasterised range (filled cells) and the range polygons (outlines),
###       coloured by origin type (origin_pal; semi-transparent, so overlapping
###       origin types stay visible); only the origin types the species has are listed,
###     - the GBIF observations, blue when inside and red when outside the range,
###     - the Europe outline (Europe.gpkg) underneath for orientation.
###   The title gives the GBIF name and, when it differs, the BirdLife name.
###   Map extent (plot_extent):
###     "all"    - Europe, the records and the whole range, even when they do not
###                overlap (e.g. a range far from the records: a sign of a wrong
###                name match)
###     "europe" - Europe and the records only; the range is cut to that window
###
###   Species (first command-line argument, or `species` below):
###     "all"           - every species not excluded in data/species_exclusion.rds
###                       (run after 09b, which excludes species without any model)
###     "Genus species" - one species (GBIF name): its row is printed and its map
###                       saved, but range_coverage.csv is not overwritten.
###                       Use it as a smoke test before a full run.
###
###   Output: results/range_check/range_coverage.csv (species = "all" only)
###     species, n_records, n_inside, n_outside, pct_outside, has_range, resolved_name,
###     pct_in_native, pct_in_reintroduced, pct_in_introduced, pct_in_vagrant,
###     pct_in_uncertain, pct_in_assisted
###     (resolved_name = BirdLife name used when it differs from the GBIF name;
###      n_inside / n_outside / pct_outside refer to all origin types together)
###   results/range_check/range_coverage_no_range.txt — species without a BirdLife match.
###   results/range_check/plots/<Genus_species>_range_check.png (GBIF name)
###     A full run ("all") first deletes the maps of earlier runs, so the folder only
###     holds the species of this run (e.g. not those 09b excluded since).
###
###   Paths: syn_file, syn_cache_file and dir_range_check are set in 00_config.R
###   (results/range_check/ locally, e4w/results/range_check/ on the HPC).
###
###   HPC: Yes — one whole-node job (10b_check_range_coverage.slrm, 72 cores), because
###        the BirdLife files and GBIF records are on the HPC (a few seconds per species
###        including the map). Also runs locally (all physical cores but one).
###        Pass 2 needs internet (Global Names Verifier). Without it (Raven compute
###        nodes) or without taxize, pass 2 is skipped with a message and the species stay
###        "no range"; the names already in syn_cache_file are still used.
###
### Usage:
###   locally (project folder):
###     Rscript hsm/scripts/10b_check_range_coverage.R                    # all species
###     Rscript hsm/scripts/10b_check_range_coverage.R "Ciconia ciconia"  # one species
###     or set `species` below and source the script in RStudio.
###   HPC (parent of e4w/):
###     sbatch e4w/scripts/10b_check_range_coverage.slrm              # all species

# HPC jobs run from the parent of e4w/, local runs from the project folder
# (the config also loads funcs.R)
if (file.exists("e4w/scripts/00_config_hpc.R")) {
  source("e4w/scripts/00_config_hpc.R")
} else {
  source("hsm/scripts/00_config.R")
}

library(sf)
library(terra)
library(parallel)
sf_use_s2(FALSE)   # BirdLife polygons have self-intersecting edges

args    <- commandArgs(trailingOnly = TRUE)
species <- if (length(args) > 0) args[1] else "all"   # GBIF name, or "all"

message("=== 10b_check_range_coverage.R: ", species, " ===")

# SLURM job: the cores it was given; locally: all physical cores but one
n_cores <- as.integer(Sys.getenv("SLURM_CPUS_PER_TASK", unset = NA))
if (is.na(n_cores)) n_cores <- max(1L, parallel::detectCores(logical = FALSE) - 1L)
message("  Using ", n_cores, " core(s).")

flag_threshold  <- 20      # % outside range to flag in console
range_res       <- 1       # degrees; raster resolution of the range test (~100 km)
make_plots      <- TRUE    # draw one map per species
min_pct_outside <- 0       # map only species with more than this % of records outside
plot_extent     <- "all"   # "all" = Europe + records + whole range; "europe" = Europe + records

plot_dir         <- file.path(dir_range_check, "plots")

# BirdLife origin codes -> column names of the per-origin % inside
origin_cols <- c("1" = "pct_in_native",    "2" = "pct_in_reintroduced",
                 "3" = "pct_in_introduced", "4" = "pct_in_vagrant",
                 "5" = "pct_in_uncertain",  "6" = "pct_in_assisted")
# BirdLife origin types on the maps: label and colour (outline; the cells get a
# transparent fill)
origin_lab <- c("1" = "native",          "2" = "reintroduced", "3" = "introduced",
                "4" = "vagrant",         "5" = "origin uncertain",
                "6" = "assisted colonisation")
origin_pal <- c("1" = "#009E73", "2" = "#CC79A7", "3" = "#E69F00",
                "4" = "#7B3294", "5" = "#8C6D31", "6" = "#BDB000")
fill_alpha <- "59"   # hex alpha of the cell fill (~35 %)

dir.create(dir_range_check, recursive = TRUE, showWarnings = FALSE)
if (make_plots) {
  dir.create(plot_dir, recursive = TRUE, showWarnings = FALSE)
  # full run: remove the maps of earlier runs (species since excluded would stay)
  if (species == "all") {
    old_maps <- list.files(path = plot_dir, pattern = "_range_check\\.png$", full.names = TRUE)
    if (length(old_maps) > 0) {
      unlink(x = old_maps)
      message("  Deleted ", length(old_maps), " maps of the previous run in ", plot_dir, ".")
    }
  }
}

#-------------------------------------------------------------------------------
# 1. Species files — filter exclusions, apply the single-species choice early
#    (before range loading so we only load the ranges we will actually need)

rds_files <- list.files(path = dir_occ_raw, pattern = "\\.rds$", full.names = TRUE)
if (length(rds_files) == 0)
  stop("No .rds files in dir_occ_raw = '", dir_occ_raw, "'")

if (species == "all") {
  if (file.exists(excl_file)) {
    excl      <- readRDS(excl_file)
    excl_flag <- excl$exclusion[match(basename(rds_files), excl$file)]
    rds_files <- rds_files[is.na(excl_flag) | !excl_flag]
    message("  Exclusion: ", sum(!is.na(excl_flag) & excl_flag), " skipped; ",
            length(rds_files), " remaining.")
  } else {
    message("  ", excl_file, " not found — checking all species.")
  }
} else {
  rds_files <- rds_files[basename(rds_files) == paste0(sp_file(species), ".rds")]
  if (length(rds_files) == 0) stop("No occurrence file for '", species, "'.")
  message("  Single species: range_coverage.csv is not overwritten.")
}

needed_sp <- vapply(rds_files, species_from_file, character(1), USE.NAMES = FALSE)

# Europe outline for the maps; sf, converted to terra inside the workers (fork-safe)
eu <- if (make_plots) read_study_area()

#-------------------------------------------------------------------------------
# 2. GBIF -> BirdLife names (same synonym table as 10a), then load the ranges
#    Stored as a named list of sf objects (keyed by BirdLife name) — sf objects are
#    pure-R and fork-safe.

synonyms <- if (file.exists(syn_file)) {
  read.csv(file = syn_file, stringsAsFactors = FALSE, na.strings = "NA")
} else {
  message("  ", syn_file, " not found — using GBIF names as-is in pass 1.")
  data.frame(gbif_name = character(), botw_name = character())
}
idx       <- match(needed_sp, synonyms$gbif_name)
botw_name <- setNames(ifelse(!is.na(idx) & !is.na(synonyms$botw_name[idx]),
                             synonyms$botw_name[idx], needed_sp),
                      needed_sp)
message("  ", sum(botw_name != needed_sp), " species renamed via ", syn_file, ".")

# Extant range polygons (all origin types) for the given BirdLife names
read_ranges <- function(dsn, names) {
  r <- st_read(
    dsn   = dsn,
    query = paste0("SELECT sci_name, origin, geom FROM all_species WHERE presence = 1",
                   " AND sci_name IN ('",
                   paste(gsub(pattern = "'", replacement = "''", x = names),
                         collapse = "','"), "')"),
    quiet = TRUE
  )
  setNames(lapply(unique(r$sci_name), function(nm) r[r$sci_name == nm, ]),
           unique(r$sci_name))
}

message("\nLoading BirdLife ranges for ", length(needed_sp), " species ...")
ranges_list <- read_ranges(dsn = botw_eu_file, names = unique(botw_name))
message("  Loaded ", length(ranges_list), " species (",
        sum(vapply(ranges_list, nrow, integer(1))), " polygons).")

#-------------------------------------------------------------------------------
# 3. Range rasters — one per origin type, each on its own grid
#    Called inside workers; terra objects are created locally (fork-safe pattern).

rasterise_range <- function(range_v) {
  origins <- as.character(sort(unique(range_v$origin)))
  setNames(lapply(as.integer(origins), function(o) {
    range_o <- range_v[range_v$origin == o, ]
    tmpl    <- terra::rast(extent = terra::ext(range_o), resolution = range_res,
                           crs = "EPSG:4326")
    terra::rasterize(x = range_o, y = tmpl, touches = TRUE)
  }), origins)
}

# records outside the raster extent get NA, i.e. outside the range
in_raster <- function(r, xy) !is.na(terra::extract(x = r, y = xy)[, 1])

#-------------------------------------------------------------------------------
# 4. Map of one species (records, rasterised range, polygons, Europe)

fmt_ex <- function(e) paste(round(as.vector(e), 1), collapse = ", ")

plot_range_map <- function(sp, nm, xy, inside, pct_out, range_v, range_r, in_global) {
  msg     <- function(...) message("  [", sp, "] ", ...)
  origins <- names(range_r)

  # map extent
  eu_v   <- terra::vect(eu)
  occ_ex <- terra::ext(terra::vect(x = xy, crs = "EPSG:4326"))
  msg(if (nm != sp) paste0("BirdLife: ", nm, "; "),
      if (in_global) "range from global file; ",
      nrow(xy), " records, ", pct_out, " % outside",
      " | extents (xmin, xmax, ymin, ymax) Europe: ", fmt_ex(terra::ext(eu_v)),
      "; records: ", fmt_ex(occ_ex), "; range: ", fmt_ex(terra::ext(range_v)))

  plot_ex <- terra::union(terra::ext(eu_v), occ_ex)
  if (plot_extent == "all") plot_ex <- terra::union(plot_ex, terra::ext(range_v))
  plot_ex <- plot_ex + 1
  # the range can lie completely outside the "europe" window
  range_in_window <- !is.null(terra::intersect(terra::ext(range_v), plot_ex))
  if (!range_in_window) msg("range does not overlap the map window — not drawn.")

  main <- paste0("GBIF: ", sp,
                 if (nm != sp) paste0("  |  BirdLife: ", nm),
                 "\n", pct_out, " % of ", nrow(xy), " records outside; ",
                 range_res, "° cells",
                 if (in_global) "; range from global BirdLife file")

  out_file <- file.path(plot_dir, paste0(sp_file(sp), "_range_check.png"))
  png(filename = out_file, width = 2400, height = 2000, res = 200)
  on.exit(dev.off())

  # Europe first, so the map frame does not depend on the range
  # mar: room for the two-line title
  terra::plot(x = eu_v, col = NA, border = "grey50", lwd = 0.5, ext = plot_ex,
              axes = TRUE, main = main, mar = c(3.1, 3.1, 4.5, 2.1))
  if (range_in_window) {
    for (o in origins) {
      r <- range_r[[o]]
      if (is.null(terra::intersect(terra::ext(r), plot_ex))) next
      terra::plot(x = terra::crop(x = r, y = plot_ex), legend = FALSE, add = TRUE,
                  col = paste0(origin_pal[[o]], fill_alpha))
    }
    terra::lines(x = eu_v, col = "grey50", lwd = 0.5)
    for (o in origins) {
      range_o <- range_v[range_v$origin == as.integer(o), ]
      if (is.null(terra::intersect(terra::ext(range_o), plot_ex))) next
      terra::lines(x = terra::crop(x = range_o, y = plot_ex), col = origin_pal[[o]], lwd = 1)
    }
  }
  # inside first, so the outside records are drawn on top
  points(x = xy[inside, 1],  y = xy[inside, 2],  pch = 16, cex = 0.2, col = "#2166ac80")
  points(x = xy[!inside, 1], y = xy[!inside, 2], pch = 16, cex = 0.4, col = "#b2182b")
  legend(x = terra::xmin(plot_ex) + 0.5, y = terra::ymax(plot_ex) - 0.5, bg = "white",
         cex = 0.8,
         title  = "range: cells (fill) + polygon (line)",
         legend = c(paste0(origin_lab[origins], " (", origins, ")"), "Europe",
                    "record inside", "record outside"),
         fill   = c(paste0(origin_pal[origins], fill_alpha), NA, NA, NA),
         border = c(origin_pal[origins], NA, NA, NA),
         lty    = c(rep(NA, length(origins)), 1, NA, NA),
         col    = c(rep(NA, length(origins)), "grey50", "#2166ac", "#b2182b"),
         pch    = c(rep(NA, length(origins)), NA, 16, 16))
  invisible(out_file)
}

#-------------------------------------------------------------------------------
# 5. Per-species worker (called via mclapply)
#    ranges_list is inherited by fork as a pure-R list — no terra objects shared.

read_occ <- function(f) {
  occ <- readRDS(f)
  occ[!is.na(occ$decimalLongitude) & !is.na(occ$decimalLatitude), ]
}

# One result row (and the map); resolved_name is the BirdLife name when it differs
# from the GBIF name; in_global = range read from the global BirdLife file (pass 2)
range_row <- function(sp, occ_valid, range_sf, nm, in_global = FALSE) {
  n_total  <- nrow(occ_valid)
  pct_orig <- setNames(as.list(rep(NA_real_, length(origin_cols))), origin_cols)
  if (is.null(range_sf))
    return(data.frame(species = sp, n_records = n_total,
                      n_inside = NA_integer_, n_outside = NA_integer_,
                      pct_outside = NA_real_, has_range = FALSE,
                      resolved_name = NA_character_, pct_orig, stringsAsFactors = FALSE))

  # inside per origin type; inside overall = inside any of them
  range_v <- terra::vect(range_sf)
  range_r <- rasterise_range(range_v = range_v)
  xy      <- as.matrix(occ_valid[, c("decimalLongitude", "decimalLatitude")])
  inside  <- rep(FALSE, n_total)
  if (n_total > 0) {
    for (o in names(range_r)) {
      in_o <- in_raster(r = range_r[[o]], xy = xy)
      pct_orig[[origin_cols[[o]]]] <- round(100 * mean(in_o), 1)
      inside <- inside | in_o
    }
  }

  n_in    <- sum(inside)
  n_out   <- n_total - n_in
  pct_out <- if (n_total > 0) round(100 * n_out / n_total, 1) else NA_real_

  if (!is.na(pct_out) && pct_out > flag_threshold)
    message("  [flag] ", sp, if (nm != sp) paste0(" (as '", nm, "')"), ": ",
            pct_out, "% outside range")

  if (make_plots && !is.na(pct_out) && pct_out > min_pct_outside)
    tryCatch(
      plot_range_map(sp = sp, nm = nm, xy = xy, inside = inside, pct_out = pct_out,
                     range_v = range_v, range_r = range_r, in_global = in_global),
      error = function(e) message("  [", sp, "] map failed: ", e$message)
    )

  data.frame(species = sp, n_records = n_total,
             n_inside = n_in, n_outside = n_out,
             pct_outside = pct_out, has_range = TRUE,
             resolved_name = if (nm != sp) nm else NA_character_,
             pct_orig, stringsAsFactors = FALSE)
}

process_species <- function(f) {
  tryCatch({
    sp <- species_from_file(f)
    nm <- botw_name[[sp]]
    range_row(sp = sp, occ_valid = read_occ(f), range_sf = ranges_list[[nm]], nm = nm)
  }, error = function(e) {
    message("  ERROR: ", basename(f), ": ", e$message)
    NULL
  })
}

#-------------------------------------------------------------------------------
# 6. Pass 1 — parallel range test, names translated via the synonym table

message("\nPass 1: ", length(rds_files), " species ...")
results <- mclapply(X              = rds_files,
                    FUN            = process_species,
                    mc.cores       = n_cores,
                    mc.preschedule = FALSE)

failed <- vapply(results, is.null, logical(1))
if (any(failed)) message("  WARNING: ", sum(failed), " species failed.")
out <- do.call(rbind, results[!failed])

message("  Matched: ", sum(out$has_range), " / ", nrow(out), " species (",
        sum(!is.na(out$resolved_name)), " via ", syn_file, ").")

#-------------------------------------------------------------------------------
# 7. Pass 2 — GNR synonyms for species still without a range,
#    looked up in the global BOTW file (10a only copied pass-1 names to Europe)

no_match_sps <- out$species[!out$has_range]

if (length(no_match_sps) > 0) {
  message("\nPass 2: synonyms for ", length(no_match_sps), " unmatched species ...")

  syn_cache   <- if (file.exists(syn_cache_file)) readRDS(syn_cache_file) else list()
  need_lookup <- no_match_sps[!no_match_sps %in% names(syn_cache)]

  if (length(need_lookup) > 0 && !requireNamespace("taxize", quietly = TRUE)) {
    message("  taxize is not installed — no online lookup for ", length(need_lookup),
            " names (install.packages('taxize'), or run 10b where it is installed).")
  } else if (length(need_lookup) > 0) {
    # gna_verifier: Global Names Verifier (the old gnr_resolve service returns HTTP 404)
    message("  Querying Global Names Verifier for ", length(need_lookup),
            " names in chunks of 50 ...")
    chunks <- split(need_lookup, ceiling(seq_along(need_lookup) / 50L))

    for (k in seq_along(chunks)) {
      chunk <- chunks[[k]]
      message("  Chunk ", k, "/", length(chunks), " (", length(chunk), " names) ...")
      gna_res <- tryCatch(
        as.data.frame(taxize::gna_verifier(names = chunk, all_matches = TRUE)),
        error = function(e) {
          message("    Chunk ", k, " failed: ", e$message)
          NULL
        }
      )
      # a failed chunk is not cached, so it is queried again on the next run
      if (is.null(gna_res)) next
      for (sp in chunk) {
        rows  <- gna_res[gna_res$submittedName == sp, ]
        cands <- unique(c(rows$currentCanonicalSimple, rows$matchedCanonicalSimple))
        syn_cache[[sp]] <- cands[!is.na(cands) & nzchar(trimws(cands)) & cands != sp]
      }
    }
    dir.create(dirname(syn_cache_file), recursive = TRUE, showWarnings = FALSE)
    saveRDS(syn_cache, syn_cache_file)
    message("  Cache saved: ", syn_cache_file)
  } else {
    message("  All unmatched species found in cache.")
  }

  cand_names <- setdiff(unique(unlist(syn_cache[no_match_sps])), names(ranges_list))
  if (length(cand_names) > 0) {
    if (!file.exists(botw_global_file))
      stop(botw_global_file, " not found — needed to look up pass-2 synonyms.")
    message("  Loading ranges for ", length(cand_names), " candidate names from ",
            botw_global_file, " ...")
    ranges_list <- c(ranges_list, read_ranges(dsn = botw_global_file, names = cand_names))
  }

  rds_by_sp  <- setNames(rds_files, needed_sp)
  n_resolved <- 0L

  for (sp in no_match_sps) {
    hit <- Filter(function(nm) !is.null(ranges_list[[nm]]), syn_cache[[sp]])
    if (length(hit) == 0) next

    nm <- hit[[1]]
    message("  resolved: '", sp, "' -> '", nm, "'")
    out[out$species == sp, ] <- range_row(sp = sp, occ_valid = read_occ(rds_by_sp[[sp]]),
                                          range_sf = ranges_list[[nm]], nm = nm,
                                          in_global = TRUE)
    n_resolved <- n_resolved + 1L
  }

  message("  Resolved: ", n_resolved, " / ", length(no_match_sps), ".")
  message("  Add confirmed pass-2 matches to ", syn_file,
          " (and re-run 10a) so later steps use them too.")
}

#-------------------------------------------------------------------------------
# 8. Write outputs (full run only; a single species is printed)

out <- out[order(out$pct_outside, decreasing = TRUE, na.last = TRUE), ]
if (species == "all") {
  write.csv(x = out, file = file.path(dir_range_check, "range_coverage.csv"), row.names = FALSE)
  writeLines(text = out$species[!out$has_range],
             con  = file.path(dir_range_check, "range_coverage_no_range.txt"))
} else {
  print(out)
}

message("\nDone.")
message("  Species checked:          ", nrow(out))
message("  Renamed (BirdLife name):  ", sum(!is.na(out$resolved_name)))
message("  No BirdLife entry:        ", sum(!out$has_range))
flagged <- !is.na(out$pct_outside) & out$pct_outside > flag_threshold
message("  Flagged (>", flag_threshold, "% outside): ", sum(flagged))
if (species == "all") message("  Results: ", file.path(dir_range_check, "range_coverage.csv"))
if (make_plots) message("  Maps:    ", plot_dir)

################################################################################
