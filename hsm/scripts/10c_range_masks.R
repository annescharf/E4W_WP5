### E4Warning
### Habitat suitability of European birds by month
### 10c - Range masks for the maps: BirdLife range + 200 km buffer per species
### Authors: Anne K Scharf
###
### Summary:
###   For every modelled species, rasterises its BirdLife range (presence = 1 extant;
###   origin 1 native and 3 introduced, e.g. parakeets whose only European range is
###   introduced) and buffers it by mask_buffer_km (200 km, geodesic; why 200 km:
###   docs/decisions/range_buffer_choice.md). 11 sets the map pixels outside this mask
###   to NA (the species cannot occur there).
###
###   Raster instead of vector buffer: buffering the full-resolution BirdLife polygons
###   (st_union + st_buffer) takes more than 10 min per large range with sf's planar
###   geometry and fails with spherical geometry (s2: "Loop 0 is not valid", the
###   polygons have self-intersecting edges). Here the range is rasterised (touches =
###   TRUE, no geometry repair needed, as in 10b) on a mask_res_deg grid (0.05 deg,
###   ~5 km) and buffered on that grid (terra::buffer, geodesic distance): ~5-15 s per
###   species.
###   Grid: the study area (Europe.gpkg) + 15 deg longitude / 5 deg latitude on each
###   side, i.e. > 500 km everywhere (15 deg longitude = 540 km at 71 N), so range parts
###   outside the grid are always farther than the buffer (up to 500 km) from the study
###   area.
###
###   Species: those in dir_occ_annot without the species excluded in excl_file (the
###   ones 09b excluded for having no model are kept, the same list as 09 and 11).
###   GBIF names are translated to BirdLife names with syn_file (as in 10a, 10b, 11).
###
###   Output (dir_range_masks = data/range_masks):
###     <Genus_species>.tif  1 = within mask_buffer_km of the range, NA = outside
###                          (all NA if the range is farther than that from Europe)
###     range_masks.csv      species, botw_name, has_range (FALSE: no BirdLife range
###                          found, 11 leaves the maps of the species unmasked),
###                          cells_range, cells_mask, buffer_km (of the mask)
###   Existing masks are skipped (overwrite = FALSE) if they were made with the current
###   mask_buffer_km; masks with another buffer are made again. Rerun with
###   overwrite = TRUE after 10a or syn_file changed.
###
### HPC: Yes — one whole-node job (10c_range_masks.slrm, 72 species at a time; a few
###   minutes). Also runs locally (all physical cores but one; ~10 min).
###
### Run: locally   Rscript hsm/scripts/10c_range_masks.R
###      HPC       sbatch e4w/scripts/10c_range_masks.slrm  (from the parent of e4w/)

# HPC jobs run from the parent of e4w/, local runs from the project folder
# (the config also loads funcs.R)
if (file.exists("e4w/scripts/00_config_hpc.R")) {
  source("e4w/scripts/00_config_hpc.R")
} else {
  source("hsm/scripts/00_config.R")
}

message("=== 10c_range_masks.R ===")
message("  BirdLife range (native + introduced) + ", mask_buffer_km, " km per species,")
message("  on a ", mask_res_deg, " deg grid. Output: ", dir_range_masks)
message("  HPC: Yes (whole node)")

library(sf)
library(terra)
library(parallel)
sf_use_s2(FALSE)   # BirdLife polygons have self-intersecting edges

# SLURM job: the cores it was given; locally: all physical cores but one
n_cores <- as.integer(Sys.getenv("SLURM_CPUS_PER_TASK", unset = NA))
if (is.na(n_cores)) n_cores <- max(1L, parallel::detectCores(logical = FALSE) - 1L)
message("  Using ", n_cores, " core(s).")

if (!file.exists(botw_eu_file)) stop(botw_eu_file, " not found — run 10a first.")
dir.create(dir_range_masks, recursive = TRUE, showWarnings = FALSE)

#-------------------------------------------------------------------------------

# Species and their BirdLife names

files   <- list.files(path = dir_occ_annot, pattern = "\\.rds$")
files   <- drop_excluded(files = files, keep_reason = reason_no_model)
species <- species_from_file(files)
message("  ", length(species), " species.")

synonyms <- if (file.exists(syn_file)) {
  read.csv(file = syn_file, stringsAsFactors = FALSE, na.strings = "NA")
} else {
  message("  ", syn_file, " not found — using GBIF names as-is.")
  data.frame(gbif_name = character(), botw_name = character())
}
idx       <- match(species, synonyms$gbif_name)
botw_name <- ifelse(!is.na(idx) & !is.na(synonyms$botw_name[idx]), synonyms$botw_name[idx], species)

# grid of the masks: study area + 15 deg longitude / 5 deg latitude on each side
# (kept as numbers and rebuilt in the workers: terra objects are not fork-safe)
eu_ext    <- as.vector(ext(vect(sf::st_sf(geometry = read_study_area()))))
grid_ext  <- eu_ext + c(-15, 15, -5, 5)
make_grid <- function () rast(extent = ext(grid_ext), resolution = mask_res_deg, crs = "EPSG:4326")

#-------------------------------------------------------------------------------

# Mask of one species; returns one row of range_masks.csv

mask_file_of <- function (sp) file.path(dir_range_masks, paste0(sp_file(sp), ".tif"))

make_mask <- function (k) {

  sp <- species[k]
  nm <- botw_name[k]
  row <- data.frame(species = sp, botw_name = nm, has_range = NA, cells_range = NA_real_,
                    cells_mask = NA_real_, buffer_km = mask_buffer_km, stringsAsFactors = FALSE)

  tryCatch({
    raw <- st_read(dsn   = botw_eu_file,
                   query = sprintf("SELECT geom FROM all_species WHERE sci_name = '%s' AND presence = 1 AND origin IN (1, 3)",
                                   gsub(pattern = "'", replacement = "''", x = nm)),
                   quiet = TRUE)
    row$has_range <- nrow(raw) > 0
    if (!row$has_range) {
      message("  ", sp, if (nm != sp) paste0(" (", nm, ")"), ": no BirdLife range — maps will not be masked")
      unlink(x = mask_file_of(sp))   # a mask from an earlier run (e.g. other name) must not be used
      return(row)
    }

    grid <- make_grid()
    rng  <- rasterize(x = vect(raw), y = grid, touches = TRUE)
    msk  <- buffer(x = rng, width = mask_buffer_km * 1000, background = NA)
    msk  <- classify(x = msk, rcl = cbind(1, 1), others = NA)   # TRUE -> 1, rest NA

    row$cells_range <- global(x = rng, fun = "notNA")[[1]]
    row$cells_mask  <- global(x = msk, fun = "notNA")[[1]]
    if (row$cells_mask == 0)
      message("  ", sp, ": range farther than ", mask_buffer_km, " km from the study area — maps will be all NA")

    # temporary name first: a job killed mid-write leaves no broken mask
    tmp_file <- sub(pattern = "\\.tif$", replacement = "_part.tif", x = mask_file_of(sp))
    writeRaster(x = msk, filename = tmp_file, overwrite = TRUE, datatype = "INT1U",
                gdal = c("COMPRESS=DEFLATE"))
    file.rename(from = tmp_file, to = mask_file_of(sp))
    row
  }, error = function(e) {
    message("  ERROR ", sp, ": ", conditionMessage(e))
    row
  })
}

#-------------------------------------------------------------------------------

# Masks of all species (existing ones skipped unless overwrite = TRUE)

csv_file <- file.path(dir_range_masks, "range_masks.csv")
old      <- if (file.exists(csv_file)) read.csv(file = csv_file, stringsAsFactors = FALSE) else NULL

# done: mask on disk made with the current buffer (buffer_km in the table of an earlier
# run), or "no range" in that table (same BirdLife name)
done <- rep(FALSE, length(species))
if (!is.null(old)) {
  if (is.null(old$buffer_km)) old$buffer_km <- NA_real_   # table of a run before buffer_km was recorded
  j    <- match(species, old$species)
  done <- (file.exists(mask_file_of(species)) & !is.na(j) & old$buffer_km[j] %in% mask_buffer_km) |
          (!is.na(j) & old$has_range[j] %in% FALSE & old$botw_name[j] %in% botw_name)
}
if (overwrite) done[] <- FALSE
todo <- which(!done)
message("  ", sum(done), " species done before (skipped), ", length(todo), " to do.")

t0  <- Sys.time()
res <- mclapply(X = todo, FUN = make_mask, mc.cores = n_cores, mc.preschedule = FALSE)

failed_proc <- !vapply(res, is.data.frame, logical(1))
if (any(failed_proc))
  message("  ERROR: ", sum(failed_proc), " R processes ended without result (out of memory?): ",
          paste(species[todo[failed_proc]], collapse = ", "))
new  <- do.call(rbind, res[!failed_proc])   # NULL when nothing was to do

# table: the new rows, and the rows of the earlier run for the species skipped
cols <- c("species", "botw_name", "has_range", "cells_range", "cells_mask", "buffer_km")
tab  <- rbind(new, if (!is.null(old)) old[old$species %in% species[done], cols])
tab <- tab[order(tab$species), ]
write.csv(x = tab, file = csv_file, row.names = FALSE)

n_err <- sum(failed_proc) + sum(is.na(new$has_range))
message("\nDone in ", round(as.numeric(difftime(Sys.time(), t0, units = "mins")), 1), " min.")
message("  Species with a mask:        ", sum(file.exists(mask_file_of(species))), " / ", length(species))
message("  No BirdLife range (no mask): ", sum(tab$has_range %in% FALSE))
message("  Failed (rerun 10c):          ", n_err)
message("  Table: ", csv_file)
if (n_err > 0) quit(status = 1)

################################################################################
