### E4Warning — Deliverable D5.6, figures of the habitat suitability sections
### Species richness of the modelled community, January against June
### Authors: Claude (assistant), Anne K Scharf
###
### Summary:
###   Draws the richness figure of section 3.2: S(x,t), the number of modelled species
###   whose suitability at the cell reaches their own tenth-percentile training-presence
###   threshold, for January and June of the example year, side by side on one scale.
###   Each month is drawn again on its own, and the twelve months as small multiples,
###   so that the panels can be recombined. The counts themselves are computed by
###   hsm_fig_stacks.R, which writes richness_5km_<mm>.tif; here they are only
###   projected to LAEA Europe and plotted. White is no data: no species is mapped
###   there in that month.
###
### Run from the top folder:  Rscript overleaf_scripts/hsm_fig_richness.R
### Needs  overleaf/local/figures/out/{set}/months/richness_5km_<mm>.tif (hsm_fig_stacks.R)
### Writes overleaf/local/figures/out/{set}/hsm_richness_jan_jun.png,
###        hsm_richness_12months.png and months/richness_5km_<mm>.png
### A few minutes.

source("overleaf_scripts/hsm_fig_config.R")
library(ggplot2)
library(tidyterra)
library(patchwork)

files <- file.path(dir_mon, sprintf("richness_5km_%02d.tif", 1:12))
if (!all(file.exists(files))) stop("run hsm_fig_stacks.R first; missing: ",
                                   paste(basename(files[!file.exists(files)]), collapse = " "))

rich <- rast(lapply(X = files, FUN = rast))
names(rich) <- month_lab
eu <- vect(eu_file)
eu <- project(x = eu[eu$ADM0_A3 != "RUS"], y = crs_plot)  # Russia is cut by the extent

rich_p   <- project(x = rich, y = crs_plot, method = "bilinear", res = 5000)
rich_lim <- c(0, unname(quantile(x = values(rich_p, mat = FALSE), probs = 0.995, na.rm = TRUE)))
fill_name <- "Species with suitable habitat"

theme_map <- theme_void(base_size = 13) +
  theme(plot.title = element_text(face = "bold", hjust = 0.5),
        legend.position = "bottom", legend.key.width = unit(1.6, "cm"),
        plot.background = element_rect(fill = "white", colour = NA))

map_layer <- function (r, title) {
  ggplot() +
    geom_spatraster(data = r) +
    geom_spatvector(data = eu, fill = NA, colour = "grey30", linewidth = 0.15) +
    scale_fill_viridis_c(limits = rich_lim, oob = scales::squish, na.value = "grey95",
                         name = fill_name) +
    coord_sf(crs = crs_plot, expand = FALSE) +
    labs(title = title) +
    theme_map
}

#-------------------------------------------------------------------------------
# January and June side by side — the figure of the deliverable

pw <- map_layer(r = rich_p[["Jan"]], title = paste("January", map_year))
ps <- map_layer(r = rich_p[["Jun"]], title = paste("June", map_year))
f_fig <- file.path(dir_out, "hsm_richness_jan_jun.png")
ggsave(filename = f_fig,
       plot = (pw | ps) + plot_layout(guides = "collect") & theme(legend.position = "bottom"),
       width = 13, height = 7.5, dpi = 150)
message("written: ", f_fig)

#-------------------------------------------------------------------------------
# The twelve months, together and one by one

p12 <- ggplot() +
  geom_spatraster(data = rich_p) +
  geom_spatvector(data = eu, fill = NA, colour = "grey30", linewidth = 0.08) +
  facet_wrap(facets = ~lyr, ncol = 4) +
  scale_fill_viridis_c(limits = rich_lim, oob = scales::squish, na.value = "grey95",
                       name = fill_name) +
  coord_sf(crs = crs_plot, expand = FALSE) +
  theme_map + theme(strip.text = element_text(face = "bold", size = 12))
ggsave(filename = file.path(dir_out, "hsm_richness_12months.png"), plot = p12,
       width = 12, height = 10, dpi = 150)

for (m in 1:12) {
  ggsave(filename = file.path(dir_mon, sprintf("richness_5km_%02d.png", m)),
         plot = map_layer(r = rich_p[[m]], title = paste(month.name[m], map_year)),
         width = 7, height = 7, dpi = 130)
}
message("written: ", file.path(dir_mon, "richness_5km_<mm>.png"))

#-------------------------------------------------------------------------------
# The numbers the caption quotes

st <- data.table(month = 1:12,
                 mean_5km = round(global(x = rich, fun = "mean", na.rm = TRUE)$mean, 1),
                 max_5km  = round(global(x = rich, fun = "max",  na.rm = TRUE)$max, 1))
print(st)
message("colour scale: 0 to ", round(rich_lim[2], 1), " species (99.5 % quantile)")
