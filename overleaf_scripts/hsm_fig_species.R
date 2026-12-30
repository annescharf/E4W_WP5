### E4Warning — Deliverable D5.7, figures of the habitat suitability section
### One species through the twelve months of the example year
### Authors: Claude (assistant), Anne K Scharf
###
### Summary:
###   Draws the example-species figures of section "Monthly suitability of a single
###   species": the twelve monthly suitability maps of one species in the example
###   year. Each panel is an independent model, fitted on the records of that
###   calendar month; white is outside the BirdLife range + 200 km, or a month the
###   species is not in Europe. Maps are read at 1 km, aggregated to 5 km (mean) and
###   shown in LAEA Europe.
###
###   TWO species are drawn (Anne Scharf, 2026-12-29), chosen to differ in what they
###   do in winter: the Blackbird (Turdus merula), present in Europe the whole year,
###   and the Barn Swallow (Hirundo rustica), which winters in sub-Saharan Africa.
###   The earlier example was the White Stork (Ciconia ciconia); any species of the
###   set can be put in species_shown instead.
###
###   TWO colour scalings are written for each species, because they answer different
###   questions and neither answers both:
###     - "common": one scale 0-1 over all twelve panels. Comparable between months,
###       so a month in which the species is barely in Europe goes dark everywhere.
###     - "per_month_scale": every panel stretched between its own minimum and
###       maximum. Shows where the species does best WITHIN that month, and says
###       nothing about the level of one month against another.
###   The common-scale figures are the ones used in the deliverable (changed
###   2026-12-30); the per-month ones
###   are kept because they are the only view of where a species does best inside
###   a month when its overall level is low.
###
###   Besides the twelve-panel figures, every month is written on its own, as a 5 km
###   GeoTIFF and as a PNG, so that the panels can be recombined differently.
###
### Run from the top folder:  Rscript overleaf_scripts/hsm_fig_species.R
### Writes overleaf/local/figures/out/{set}/hsm_species_<genus>_<set>.png
###        overleaf/local/figures/out/{set}/hsm_species_<genus>_<set>_per_month_scale.png
###    and overleaf/local/figures/out/{set}/months/<species>_5km_<mm>.{tif,png}
### A few minutes per species; the 5 km layers are kept and reused.

source("overleaf_scripts/hsm_fig_config.R")
library(ggplot2)
library(tidyterra)

species_shown <- c("Turdus_merula", "Hirundo_rustica")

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

  f_stem <- file.path(dir_out, sprintf("hsm_species_%s_%s",
                                       tolower(sub("_.*$", "", sp)), map_year))

  #--- one scale for all twelve panels ------------------------------------------
  p_common <- ggplot() +
    geom_spatraster(data = r12) +
    geom_spatvector(data = eu, fill = NA, colour = "grey30", linewidth = 0.08) +
    facet_wrap(facets = ~lyr, ncol = 6) +
    scale_fill_viridis_c(option = "turbo", limits = c(0, 1), na.value = "white",
                         name = "Habitat suitability") +
    coord_sf(crs = crs_plot, expand = FALSE) +
    # the species name alone: the projection year belongs in the caption, not in
    # the picture (Anne Scharf, 2026-12-30)
    labs(title = sp_label(sp)) +
    theme_map + theme(strip.text = element_text(face = "bold", size = 12))
  ggsave(filename = paste0(f_stem, ".png"), plot = p_common,
         width = 14, height = 6.5, dpi = 150)
  message("written: ", paste0(f_stem, ".png"))

  #--- every panel stretched between its own minimum and maximum ----------------
  # The stretch throws the absolute level away, so each panel is labelled with the
  # two suitability values its colour range runs between, and the whole set of them
  # is printed for the caption. Without that a dark January and a dark June look
  # alike and a bright winter remnant reads as a full continent.
  mn <- global(x = r12, fun = "min", na.rm = TRUE)[, 1]
  mx <- global(x = r12, fun = "max", na.rm = TRUE)[, 1]
  r12_rel <- r12
  for (m in which(is.finite(mn) & mx > mn)) r12_rel[[m]] <- (r12[[m]] - mn[m]) / (mx[m] - mn[m])
  lab_rel <- ifelse(test = is.finite(mn) & mx > mn,
                    yes  = sprintf("%s   %.2f to %.2f", month_lab, mn, mx),
                    no   = month_lab)        # a month with no map keeps the bare name
  names(r12_rel) <- lab_rel

  p_rel <- ggplot() +
    geom_spatraster(data = r12_rel) +
    geom_spatvector(data = eu, fill = NA, colour = "grey30", linewidth = 0.08) +
    facet_wrap(facets = ~lyr, ncol = 6) +
    scale_fill_viridis_c(option = "turbo", limits = c(0, 1), na.value = "white",
                         breaks = c(0, 1), labels = c("lowest", "highest"),
                         name = "Habitat suitability within each month") +
    coord_sf(crs = crs_plot, expand = FALSE) +
    labs(title = sp_label(sp),
         subtitle = paste0("colour runs from the lowest to the highest suitability of each month; ",
                           "the two values are given under the month")) +
    theme_map +
    theme(plot.subtitle = element_text(hjust = 0.5, size = 11, colour = "grey25"),
          strip.text = element_text(face = "bold", size = 12),
          legend.title.position = "top", legend.title = element_text(hjust = 0.5))
  ggsave(filename = paste0(f_stem, "_per_month_scale.png"), plot = p_rel,
         width = 14, height = 6.5, dpi = 150)
  message("written: ", paste0(f_stem, "_per_month_scale.png"))
  message(sp, ": suitability range per month (5 km cells) ",
          paste(month_lab, paste(round(mn, 2), round(mx, 2), sep = "-"),
                sep = " ", collapse = ", "))

  #--- and each month on its own, on the common scale ---------------------------
  for (m in 1:12) {
    f_png <- file.path(dir_mon, sprintf("%s_5km_%02d.png", sp, m))
    p_one <- ggplot() +
      geom_spatraster(data = r12[[m]]) +
      geom_spatvector(data = eu, fill = NA, colour = "grey30", linewidth = 0.15) +
      scale_fill_viridis_c(option = "turbo", limits = c(0, 1), na.value = "white",
                           name = "Habitat suitability") +
      coord_sf(crs = crs_plot, expand = FALSE) +
      labs(title = paste0(sp_label(sp), " — ", month.name[m], " ", map_year)) +
      theme_map
    ggsave(filename = f_png, plot = p_one, width = 7, height = 7, dpi = 130)
  }
  message("written: ", file.path(dir_mon, paste0(sp, "_5km_<mm>.{tif,png}")))
}

for (sp in species_shown) species_12(sp)
