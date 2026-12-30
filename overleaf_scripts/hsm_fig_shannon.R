### E4Warning — Deliverable D5.6, figures of the habitat suitability sections
### Suitability-weighted Shannon index of the bird community, by calendar month
### Authors: Claude (assistant), Anne K Scharf
###
### Summary:
###   Draws equation (1) of the deliverable, H(x,t), for the twelve months of the
###   example year on one shared colour scale: the calendar figure of section 3.2, and
###   each month again on its own so that the panels can be recombined. The index
###   itself is computed by hsm_fig_stacks.R, which writes shannon_5km_<mm>.tif.
###   H = log(P) - (1/P) * sum_i p_i log p_i, with P = sum_i p_i, over all species
###   whose map covers the cell in that month; exp(H) is the number of equally
###   suitable species, which the caption quotes.
###
### Run from the top folder:  Rscript overleaf_scripts/hsm_fig_shannon.R
### Needs  overleaf/local/figures/out/{set}/months/shannon_5km_<mm>.tif (hsm_fig_stacks.R)
### Writes overleaf/local/figures/out/{set}/shannon_calendar_<set>.png
###    and overleaf/local/figures/out/{set}/months/shannon_5km_<mm>.pdf
### Seconds.

source("overleaf_scripts/hsm_fig_config.R")
library(ggplot2)
library(tidyterra)

files <- file.path(dir_mon, sprintf("shannon_5km_%02d.tif", 1:12))
if (!all(file.exists(files))) stop("run hsm_fig_stacks.R first; missing: ",
                                   paste(basename(files[!file.exists(files)]), collapse = " "))

h  <- rast(lapply(X = files, FUN = rast))
eu <- vect(eu_file)
zl <- as.numeric(quantile(values(h, mat = FALSE), probs = c(0.001, 0.999), na.rm = TRUE))
pal <- hcl.colors(n = 100, palette = "Viridis")
mon <- month.name

legend_bar <- function (label) {
  image(x = seq(from = zl[1], to = zl[2], length.out = 101), y = 1,
        z = matrix(data = 1:100, ncol = 1), col = pal, axes = FALSE, xlab = "", ylab = "")
  axis(side = 1, cex.axis = 1.1)
  mtext(text = label, side = 1, line = 2.2, cex = 0.95)
  box(lwd = 0.5)
}
bar_label <- "Shannon index of habitat suitability, H(x,t)"

#-------------------------------------------------------------------------------
# The twelve months together

# Drawn exactly like hsm_richness_12months.png (hsm_fig_richness.R): LAEA Europe, four
# columns, the same theme, borders, legend and page size, so the two read as a pair.
# Only the quantity and its colour limits differ.

h_p <- project(x = h, y = crs_plot, method = "bilinear", res = 5000)
names(h_p) <- month_lab
eu_p <- project(x = eu[eu$ADM0_A3 != "RUS"], y = crs_plot)  # Russia is cut by the extent

p12 <- ggplot() +
  geom_spatraster(data = h_p) +
  geom_spatvector(data = eu_p, fill = NA, colour = "grey30", linewidth = 0.08) +
  facet_wrap(facets = ~lyr, ncol = 4) +
  scale_fill_viridis_c(limits = zl, oob = scales::squish, na.value = "white",
                       name = bar_label) +
  coord_sf(crs = crs_plot, expand = FALSE) +
  theme_void(base_size = 13) +
  theme(legend.position = "bottom", legend.key.width = unit(1.6, "cm"),
        plot.background = element_rect(fill = "white", colour = NA),
        strip.text = element_text(face = "bold", size = 12))

f_cal <- file.path(dir_out, sprintf("shannon_calendar_%s.png", map_year))
ggsave(filename = f_cal, plot = p12, width = 12, height = 10, dpi = 150)
message("written: ", f_cal)

#-------------------------------------------------------------------------------
# And each month on its own, on the same scale

for (i in 1:12) {
  f_one <- file.path(dir_mon, sprintf("shannon_5km_%02d.pdf", i))
  pdf(file = f_one, width = 6.2, height = 7.4)
  layout(mat = matrix(data = c(1, 2), ncol = 1), heights = c(1, 0.17))
  par(mar = c(0.2, 0.2, 1.6, 0.2))
  plot(h[[i]], col = pal, range = zl, legend = FALSE, axes = FALSE, mar = NA,
       main = paste(mon[i], map_year), cex.main = 1.3)
  plot(eu, add = TRUE, border = "grey55", lwd = 0.3)
  par(mar = c(3.2, 4, 0.6, 4))
  legend_bar(label = bar_label)
  invisible(dev.off())
}
message("written: ", file.path(dir_mon, "shannon_5km_<mm>.pdf"))

#-------------------------------------------------------------------------------
# The numbers the caption quotes

rg <- range(values(h, mat = FALSE), na.rm = TRUE)
message("H over the year: ", paste(round(rg, 2), collapse = " to "),
        "  (exp(H) = ", paste(round(exp(rg)), collapse = " to "), " equally suitable species)")
message("colour scale (0.1 % - 99.9 %): ", paste(round(zl, 2), collapse = " to "))
