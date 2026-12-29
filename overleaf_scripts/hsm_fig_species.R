### E4Warning — Deliverable D5.6, figures of the habitat suitability section
### One species through the twelve months of the example year
### Authors: Claude (assistant), Anne K Scharf
###
### Summary:
###   Draws the example-species figure of section "Monthly projections and range
###   masking": the twelve monthly suitability maps of the White Stork
###   (Ciconia ciconia) of the example year on one colour scale. Each panel is an
###   independent model, fitted on the records of that calendar month; white is
###   outside the BirdLife range + 200 km, or a month the species is not in Europe.
###   Maps are read at 1 km, aggregated to 5 km (mean) and shown in LAEA Europe.
###   Besides the twelve-panel figure, every month is written on its own, as a 5 km
###   GeoTIFF and as a PNG, so that the panels can be recombined differently.
###
### Run from the top folder:  Rscript overleaf_scripts/hsm_fig_species.R
### Writes overleaf/local/figures/out/{set}/hsm_species_<species>_<set>.png
###    and overleaf/local/figures/out/{set}/months/<species>_5km_<mm>.{tif,png}
### A few minutes per species.

source("overleaf_scripts/hsm_fig_config.R")
library(ggplot2)
library(tidyterra)

species_shown <- "Ciconia_ciconia"

eu  <- vect(eu_file)
eu  <- project(x = eu[eu$ADM0_A3 != "RUS"], y = crs_plot)  # Russia is cut by the extent
inv <- map_inventory()

theme_map <- theme_void(base_size = 13) +
  theme(plot.title = element_text(face = "bold.italic", hjust = 0.5),
        legend.position = "bottom", legend.key.width = unit(1.6, "cm"),
        plot.background = element_rect(fill = "white", colour = NA))

#-------------------------------------------------------------------------------

species_12 <- function (sp) {
  months_sp <- sort(inv[species == sp, month])
  message(sp, ": maps for months ", paste(months_sp, collapse = " "))

  # 5 km mean suitability per month, kept on disk for reuse
  layers <- lapply(X = 1:12, FUN = function (m) {
    f5 <- file.path(dir_mon, sprintf("%s_5km_%02d.tif", sp, m))
    if (file.exists(f5)) return(rast(f5))
    r <- rast(map_file(sp = sp, m = months_sp[1]))
    if (m %in% months_sp) {
      r <- aggregate(x = rast(map_file(sp = sp, m = m)), fact = agg_fact,
                     fun = "mean", na.rm = TRUE) / 1000
    } else {
      r <- aggregate(x = r, fact = agg_fact, fun = "mean", na.rm = TRUE) * NA  # month not modelled
    }
    names(r) <- month_lab[m]
    writeRaster(x = r, filename = f5, overwrite = TRUE)
    r
  })
  r12 <- rast(layers)
  names(r12) <- month_lab
  r12 <- project(x = r12, y = crs_plot, method = "bilinear", res = 5000)

  one_panel <- function (r, title) {
    ggplot() +
      geom_spatraster(data = r) +
      geom_spatvector(data = eu, fill = NA, colour = "grey30", linewidth = 0.15) +
      scale_fill_viridis_c(option = "turbo", limits = c(0, 1), na.value = "grey95",
                           name = "Habitat suitability") +
      coord_sf(crs = crs_plot, expand = FALSE) +
      labs(title = title) +
      theme_map
  }

  # the twelve panels together
  p <- ggplot() +
    geom_spatraster(data = r12) +
    geom_spatvector(data = eu, fill = NA, colour = "grey30", linewidth = 0.08) +
    facet_wrap(facets = ~lyr, ncol = 6) +
    scale_fill_viridis_c(option = "turbo", limits = c(0, 1), na.value = "grey95",
                         name = "Habitat suitability") +
    coord_sf(crs = crs_plot, expand = FALSE) +
    labs(title = paste0(sp_label(sp), " — ", map_year)) +
    theme_map + theme(strip.text = element_text(face = "bold", size = 12))
  # named after the genus, as in the deliverable: hsm_species_ciconia_2023.png
  f_fig <- file.path(dir_out, sprintf("hsm_species_%s_%s.png", tolower(sub("_.*$", "", sp)), map_year))
  ggsave(filename = f_fig, plot = p, width = 14, height = 6.5, dpi = 150)
  message("written: ", f_fig)

  # and each month on its own
  for (m in 1:12) {
    f_png <- file.path(dir_mon, sprintf("%s_5km_%02d.png", sp, m))
    ggsave(filename = f_png,
           plot = one_panel(r = r12[[m]], title = paste0(sp_label(sp), " — ", month.name[m], " ", map_year)),
           width = 7, height = 7, dpi = 130)
  }
  message("written: ", file.path(dir_mon, paste0(sp, "_5km_<mm>.{tif,png}")))
}

for (sp in species_shown) species_12(sp)
