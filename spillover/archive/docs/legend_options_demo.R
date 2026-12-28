suppressMessages({library(terra); library(ggplot2); library(tidyterra); library(patchwork); library(scales)})
f <- "spillover/results/kernels/Donana/r565fb5/community/community_step1_nsd_TRUE_sl_max_hsm2025_07_day8.tif"
r <- rast(f)
v <- values(r, mat = FALSE); v <- v[!is.na(v) & v > 0]
# window holding 99.9 % of the probability, as fig 1 does
thr <- sort(v, decreasing = TRUE)[which(cumsum(sort(v, decreasing = TRUE)) >= 0.999 * sum(v))[1]]
m <- r; m[m < thr] <- NA
win <- ext(trim(m))
rc <- crop(r, win)
lims <- log10(c(quantile(v, 0.02), max(v)))
brk <- pretty(lims, n = 5); brk <- brk[brk >= lims[1] & brk <= lims[2]]
peak <- max(v)

lab_one_in <- function(x) {
  n <- 1 / 10^x
  paste0("1 in ", label_number(accuracy = 1, scale_cut = cut_short_scale())(n))
}
lab_pct <- function(x) {
  p <- 100 * 10^x
  vapply(p, function(z) {
    if (z >= 0.001) paste0(formatC(z, format = "f",
                                   digits = max(0, ceiling(-log10(z)) + 1)), " %")
    else sub("e-0?", " x 10-", sprintf("%.0e %%", z))
  }, "")
}
lab_peak <- function(x) {
  rr <- 10^x / peak
  vapply(rr, function(z) {
    if (z >= 0.999) "the peak"
    else paste0("1/", label_number(accuracy = 1, scale_cut = cut_short_scale())(1 / z),
                " of peak")
  }, "")
}

mk <- function(labfun, nm, sub, lim = lims, bk = brk) {
  ggplot() +
    geom_spatraster(data = log10(rc), maxcell = 3e5) +
    scale_fill_viridis_c(option = "magma", direction = -1, na.value = NA,
                         limits = lim, oob = squish, breaks = bk,
                         labels = labfun, name = nm) +
    coord_sf(expand = FALSE) +
    labs(title = sub) +
    theme_minimal(base_size = 11) +
    theme(axis.title = element_blank(), axis.text = element_text(size = 7),
          legend.key.height = unit(1.5, "lines"),
          plot.title = element_text(face = "bold", size = 12))
}
# the scale as the figures draw it today, for comparison
lab_now <- function(x) as.character(x)

# D: same labels as A, but the colour range stops at 1 in 10 million.
# Everything rarer than that is squished onto the palest colour, so the
# colours are spent on the part of the map that carries the probability.
floor_log10 <- -7
lims_cut <- c(floor_log10, lims[2])
brk_cut <- pretty(lims_cut, n = 5)
brk_cut <- brk_cut[brk_cut >= lims_cut[1] & brk_cut <= lims_cut[2]]
if (!floor_log10 %in% brk_cut) brk_cut <- sort(c(floor_log10, brk_cut))
lab_one_in_floor <- function(x) {
  out <- lab_one_in(x)
  out[x <= floor_log10] <- paste0(out[x <= floor_log10], " or rarer")
  out
}

p <- wrap_plots(
  mk(lab_now, "log10 probability\nper 1 km cell", "CURRENT  log10"),
  mk(lab_one_in, "chance the virus\nis in this 1 km cell", "A  \"1 in N cells\""),
  mk(lab_pct, "probability\nper 1 km cell", "B  percent per cell"),
  mk(lab_peak, "relative to the\nmost likely cell", "C  share of the hottest cell"),
  mk(lab_one_in_floor, "chance the virus\nis in this 1 km cell",
     "D  as A, but the scale stops at 1 in 10M",
     lim = lims_cut, bk = brk_cut),
  nrow = 2)
p <- p + plot_annotation(
  title = "The legend as it is now, and four alternatives",
  subtitle = paste("Donana, community surface, day 8. A, B and C use identical data and identical colours -",
                   "only the legend labels differ.\nThe first panel is what the figures draw today.",
                   "D relabels as A does AND cuts the bottom of the colour range."),
  theme = theme(plot.title = element_text(face = "bold", size = 15)))
ggsave("/tmp/claude-1002/s/328918793348/scratchpad/legend_options.png", p,
       width = 15.5, height = 8.2, dpi = 150)
cat("peak =", format(peak, digits = 3), " lims(log10) =", round(lims, 2), "\nbreaks:", brk, "\n")
cat("CURRENT:", lab_now(brk), "\nA:", lab_one_in(brk), "\nB:", lab_pct(brk), "\nC:", lab_peak(brk),
    "\nD:", lab_one_in_floor(brk_cut), "\n")
