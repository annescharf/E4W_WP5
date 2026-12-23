### E4Warning
### Spillover
### CHECK 2 - Plot each map layer of 03 and check 1, for ONE year
###            (not part of the pipeline: eyes on the layers)
### Authors: Anne K Scharf
###
### NOT A PIPELINE STEP. Nothing downstream reads what it writes; it is run when
### you want to look at or describe the layers, not to produce a result. The
### pipeline is 01, 02 -> 03 -> 04 -> 05, 06 -> 07 -> 08 -> 09 -> 10 -> 11 -> 12 -> 13
### (README.md).
###
### Summary:
###   Makes one map (PNG) per layer of the year in spillover/results/layers/{region}/
###   (built patches of check 1; Ramsar cells and wet parts of 03, see list_layers() in
###   00_settings.R): cells coloured by their value (built share, Ramsar cover or wet
###   share, %), drawn over the country outlines (spillover/data/europe/Europe.gpkg; region
###   countries in black). All cells are drawn (no down-sampling).
###
###   Region and paths: 00_settings.R
###   Input : spillover/results/layers/{region}/ layers of check 1 and 03
###   Output: spillover/results/layers/{region}/plots/{layer}.png
###
### HPC: No — runs locally.
###
### Run from the project folder (e4w), after 03 (and check 1):
###   Rscript spillover/scripts/check_2_plot_layers.R 2020
### or set `yr` below and source the script in RStudio.

library(terra)

#-------------------------------------------------------------------------------
# Settings

# the year is the first plain argument (the LAND-COVER year, not the outbreak
# date - that is `date` in the site's entry); --site= and --date= are skipped
args_cl <- grep(pattern = "^--", x = commandArgs(trailingOnly = TRUE),
                value = TRUE, invert = TRUE)
yr <- if (length(args_cl) >= 1) as.integer(args_cl[1]) else 2020L

# region and paths: 00_settings.R
source(file.path("spillover", "scripts", "00_settings.R"))

#-------------------------------------------------------------------------------
# Layers of check 1 and 03 for this year

layers <- list_layers(yr = yr)

dir.create(path = plot_dir, recursive = TRUE, showWarnings = FALSE)

# outlines: region (if set) on top of all countries
eu  <- if (file.exists(eu_file)) vect(x = eu_file) else NULL
reg <- get_region()

#-------------------------------------------------------------------------------
# Plot

message("=== check_2_plot_layers.R  year=", yr, "  region=", region_name, " ===")

for (i in seq_len(nrow(layers))) {
  r <- rast(x = layers$file[i]) / 100            # 0–10000 -> 0–100 %
  if (!is.null(eu) && !same.crs(x = eu, y = r)) eu <- project(x = eu, y = crs(r))

  n_kept   <- global(x = !is.na(r), fun = "sum", na.rm = TRUE)[1, 1]
  out_file <- file.path(plot_dir, sub(pattern = "\\.tif$", replacement = ".png",
                                      x = basename(layers$file[i])))

  # PNG height from the map's aspect ratio (lon/lat degrees shrink with latitude),
  # plus room for the title and axes
  e      <- ext(r)
  asp    <- (e$ymax - e$ymin) / ((e$xmax - e$xmin) * cos(mean(c(e$ymin, e$ymax)) * pi / 180))
  height <- min(max(round(3300 * asp) + 500, 1500), 6000)
  png(filename = out_file, width = 4000, height = height, res = 300)
  # drop the near-white start of the palette so low shares stay visible
  plot(x = r, col = hcl.colors(n = 70, palette = "YlOrRd", rev = TRUE)[-(1:20)],
       range = c(layers$threshold[i], 100), maxcell = ncell(r),
       main = sprintf("%s %s  (%d pixels)", region_name, layers$label[i], n_kept),
       plg = list(title = layers$legend[i]), axes = TRUE, mar = c(3, 3, 3, 6))
  if (!is.null(eu))  lines(x = eu,  col = "grey40", lwd = 0.4)
  if (!is.null(reg) && !is.numeric(region)) lines(x = reg, col = "black", lwd = 0.8)  # countries only
  dev.off()

  message("  saved: ", out_file)
}

message("Done.")

################################################################################
