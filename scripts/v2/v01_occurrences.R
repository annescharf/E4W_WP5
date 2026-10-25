################################################################################
### Eu4Warning - pipeline v2
### v01 - Bird records on the grid
###
### Per GBIF file: records PRESENT, year in years_window, coordinate uncertainty
### <= occ_max_uncert_m (or unknown), inside the study area. Records are reduced to unique
### species x grid cell x year x month ("cell-years"; n_rec = number of records).
### The pooled table is also the target group for the background (v04).
###
### Output: <dir_occ>/occ_cells.rds, <dir_occ>/species.csv (records per species and month)

source("scripts/v2/v00_config.R")
library(parallel)

grid <- grid_template()
area <- rasterize(x = vect(eu_file), y = grid, touches = TRUE)
in_area <- !is.na(values(area, mat = FALSE))

files <- list.files(dir_occ_raw, pattern = "\\.rds$", full.names = TRUE)

one_file <- function (f) {
  x <- readRDS(f)
  if (nrow(x) == 0) return(data.table())
  x <- as.data.table(x)[, .(species, family, order, occurrenceStatus, year, month,
                            x = decimalLongitude, y = decimalLatitude,
                            unc = coordinateUncertaintyInMeters)]
  x <- x[occurrenceStatus == "PRESENT" & year %in% years_window & !is.na(month) &
         !is.na(x) & !is.na(y) & (is.na(unc) | unc <= occ_max_uncert_m)]
  if (nrow(x) == 0) return(data.table())
  x[, cell := cellFromXY(object = grid, xy = cbind(x, y))]
  x <- x[!is.na(cell)][in_area[cell]]
  x[, .(n_rec = .N), by = .(species, family, order, cell, year = as.integer(year), month = as.integer(month))]
}

# large files (up to 1 GB): 3 workers; a worker killed for lack of memory returns NULL,
# so those files are read again one at a time
res  <- mclapply(X = files, FUN = function(f) tryCatch(one_file(f), error = function(e) NULL),
                 mc.cores = 3, mc.preschedule = FALSE)
redo <- which(vapply(X = res, FUN = is.null, FUN.VALUE = logical(1)))
if (length(redo) > 0) message("reading ", length(redo), " files again one at a time")
for (i in redo) res[[i]] <- one_file(files[i])
occ <- rbindlist(res)
occ <- occ[, .(n_rec = sum(n_rec)), by = .(species, family, order, cell, year, month)]

if (!all(years_window %in% occ$year))
  message("NOTE: no records for ", paste(setdiff(years_window, occ$year), collapse = ", "),
          " - the GBIF files do not cover the whole window (run scripts/01_download_gbif.R)")

saveRDS(object = occ, file = file.path(dir_occ, "occ_cells.rds"))

# species list: proper binomials only (no hybrids such as "Turdus atrogularis x eunomus/naumanni")
sp <- occ[!is.na(species), .(n_rec = sum(n_rec), n_cellyears = .N), by = .(species, family, order)]
sp[, binomial := grepl(pattern = "^[A-Z][a-z]+ [a-z-]+$", x = species)]
sp[, marine := family %in% marine_families]
sp[, model := binomial & !marine]
by_month <- dcast(occ[!is.na(species), .N, by = .(species, month)], species ~ month, value.var = "N", fill = 0)
setnames(by_month, as.character(1:12), sprintf("m%02d", 1:12), skip_absent = TRUE)
sp <- merge(sp, by_month, by = "species")
fwrite(x = sp[order(species)], file = file.path(dir_occ, "species.csv"))

message(nrow(sp), " taxa, ", sum(sp$model), " species to model; ",
        sum(occ$n_rec), " records in ", nrow(occ), " species cell-years, years ",
        paste(range(occ$year), collapse = "-"))

################################################################################
