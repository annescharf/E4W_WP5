### E4Warning
### Spillover
### side - THE TWO BOUNDS on the community surface: does the independence
###        assumption matter, and by how much? (open question 7.18)
### Authors: Anne K Scharf
###
### NOT THE PIPELINE. Nothing downstream reads what this writes. It redraws a
### check figure from rasters 07 has already written, measures nothing new, and
### can be run at any time or never.
###
### WHAT IT IS FOR. 07 combines the species of a pixel into one arrival
### probability with 1 - prod_s (1 - q_s), which assumes the species move
### INDEPENDENTLY of one another. They do not: they share the start pixel, the
### suitability map that steers every step, and the day's weather. That formula
### is therefore the UPPER Frechet bound, and 07 writes the LOWER one beside it
### as envelope_{variant}_prob_day{d}.tif = max_s q_s. This script draws the two
### side by side with their ratio, which is the only way to see that two maps
### that look identical on a log scale are a factor of two apart.
###
### THE COLOURS ARE 07's, not this script's (2026-12-28). The two bound maps are
### community probability surfaces, so they take prob_lims_community (10^-6 .. 1)
### and magma reversed, exactly as scale_fill_prob() builds it, and a panel here
### can be laid beside a panel of 07 or 09. The RATIO panel is deliberately
### another palette: it is a dimensionless 0-1 fraction, not a probability, and
### painting it in the probability colours would invite reading it as one.
###
### Needs: 07 to have run at this site, at a version that writes the envelope
###        rasters (2026-12-28 or later).
###
### Run from the project folder (E4W/):
###   Rscript spillover/scripts/side_check_bounds.R
###   Rscript spillover/scripts/side_check_bounds.R --site=Haringvliet --variant=kernel_hsm
###
### Writes: results/checks/envelope_bounds/envelope_bounds_{site}.png and .csv
###         - the figure the briefing in docs/question_species_dependence.md
###         embeds.

suppressMessages({library(terra); library(data.table); library(viridisLite)})
# THE PROJECT'S OWN SCALE, not a new one (2026-12-28). The two bound maps are
# probability surfaces of a COMMUNITY, so they take 07's fixed range
# prob_lims_community = 10^-6 .. 1 and 07's palette, magma reversed, exactly as
# scale_fill_prob() builds it. A check figure on its own colours was the one
# figure in the project that could not be laid beside the panels it is about.
# The RATIO panel is deliberately a different palette: it is not a probability,
# it is a dimensionless 0-1 fraction, and painting it in the probability colours
# would invite reading it as one.
source("spillover/scripts/00_kernel_functions.R")
prob_cols  <- rev(viridisLite::magma(100))
ratio_cols <- hcl.colors(100, "Plasma")
.args <- commandArgs(trailingOnly = TRUE)
.arg  <- function(name, default) {
  hit <- grep(sprintf("^--%s=", name), .args, value = TRUE)
  if (length(hit)) sub(sprintf("^--%s=", name), "", hit[length(hit)]) else default
}
site <- .arg("site", "Donana")
VR   <- .arg("variant", "kernel_hsm_viremia_abund")
DAYS <- as.integer(strsplit(.arg("days", "2,3,4"), ",", fixed = TRUE)[[1]])
if (anyNA(DAYS) || !length(DAYS)) stop("--days= must be day numbers, e.g. --days=2,3,4")

# the site folder is named {site}__p{lon}_{lat} by 07; match on the site part so
# a pixel that moved does not have to be typed in here
base <- "spillover/results/community"
hits <- list.dirs(base, recursive = FALSE, full.names = TRUE)
hits <- hits[grepl(sprintf("^%s__", gsub("[^A-Za-z0-9]+", "_", site)), basename(hits))]
if (!length(hits)) stop("07 has not run at '", site, "' - no folder under ", base)
d <- hits[1]
out <- "spillover/results/checks/envelope_bounds"
dir.create(out, recursive = TRUE, showWarnings = FALSE)
eu  <- tryCatch(vect("spillover/data/europe/Europe.gpkg"), error = function(e) NULL)

# the start pixel, for the red cross: read it rather than typed in, so this
# script cannot drift from 05's choice (which --seed= can move)
cs <- fread(file.path("spillover/results/start_pixels/start_pixels_chosen.csv"))
site_want <- site
cs <- cs[rule == "shared week"][site == site_want]
ctr <- if (nrow(cs)) c(cs$lon[1], cs$lat[1]) else c(NA_real_, NA_real_)

need <- sprintf("%s/envelope_%s_prob_day%d.tif", d, VR, DAYS)
if (!all(file.exists(need)))
  stop("no envelope rasters for variant '", VR, "' at ", site,
       " - run 07 again (they exist only from 2026-12-28)")

png(file.path(out, sprintf("envelope_bounds_%s.png", gsub("[^A-Za-z0-9]+", "_", site))), width = 1800, height = 1740, res = 130)
layout(matrix(c(1:9, 10, 10, 10), nrow = 4, byrow = TRUE), heights = c(1, 1, 1, 0.9))
par(mar = c(1, 1, 3.6, 4.5), oma = c(0, 0, 7.5, 0))

tab <- data.table(); rat <- list()
n_sp <- {
  f <- file.path(d, "community_species.csv")
  if (file.exists(f)) nrow(fread(f)) else NA_integer_
}
for (day in DAYS) {
  hi <- rast(sprintf("%s/%s_prob_day%d.tif", d, VR, day))             # independence
  lo <- rast(sprintf("%s/envelope_%s_prob_day%d.tif", d, VR, day))    # lockstep
  e <- union(ext(lo), ext(hi)); lo <- extend(lo, e); hi <- extend(hi, e)
  r <- ifel(hi > 1e-6, lo / hi, NA)
  w <- trim(ifel(hi > 1e-6, 1, NA))
  lo <- crop(lo, w); hi <- crop(hi, w); r <- crop(r, w)
  vl <- values(lo, mat = FALSE); vh <- values(hi, mat = FALSE)
  ok <- is.finite(vl) & is.finite(vh) & vh > 1e-6
  rat[[as.character(day)]] <- vl[ok] / vh[ok]
  tab <- rbind(tab, data.table(day = day, cells = sum(ok),
    A_upper_max = round(max(vh[ok]), 4), B_lower_max = round(max(vl[ok]), 4),
    ratio_q10 = round(quantile(vl[ok]/vh[ok], .10), 3),
    ratio_median = round(median(vl[ok]/vh[ok]), 3),
    ratio_q90 = round(quantile(vl[ok]/vh[ok], .90), 3)))
  for (p in 1:3) {
    x   <- if (p < 3) log10(list(hi, lo)[[p]]) else r
    ttl <- c(sprintf("OPTION A - independence\n1 - prod(1 - q_s), day %d  [what we draw now]", day),
             sprintf("OPTION B - lockstep\nmax_s q_s (the envelope), day %d", day),
             sprintf("B / A    1 = the choice does not matter\nday %d", day))[p]
    plot(x, main = ttl, cex.main = 0.95, axes = FALSE, mar = c(1, 1, 3.6, 4.5),
         col = if (p < 3) prob_cols else ratio_cols,
         range = if (p < 3) prob_lims_community else c(0, 1))
    if (!is.null(eu)) plot(eu, add = TRUE, border = "grey30", lwd = .5)
    if (all(is.finite(ctr))) points(ctr[1], ctr[2], pch = 3, cex = 1.4, col = "red", lwd = 2)
  }
}
par(mar = c(4.2, 4.5, 3, 2))
plot(NA, xlim = c(0, 1), ylim = c(0, 7),
     xlab = "B / A  -  how much of the upper bound the lower one keeps",
     ylab = "density", main = "OPTION C: report the range. How wide it is, over every reached cell")
for (i in seq_along(rat)) lines(density(rat[[i]], from = 0, to = 1),
                                col = c("#1b9e77", "#d95f02", "#7570b3")[i], lwd = 2.5)
legend("topleft", legend = paste("day", names(rat)), bty = "n", lwd = 2.5,
       col = c("#1b9e77", "#d95f02", "#7570b3"))
abline(v = 1, lty = 2, col = "grey40")
mtext(paste0(site, ", ", n_sp, " species, variant ", VR, ": do the species move INDEPENDENTLY of one another?\n",
             "A and B are the two extreme answers. The maps look alike on a log scale; the ratio says they are not.\n",
             "Maps: log10 probability per 1 km cell on 07's fixed range (10^-6 .. 1), the same colours as the community figures."),
      outer = TRUE, cex = 1.0, font = 2, line = 1.0, adj = 0.5)
dev.off()
tab[, `:=`(site = site, variant = VR)]
fwrite(tab, file.path(out, sprintf("envelope_bounds_%s.csv", gsub("[^A-Za-z0-9]+", "_", site))))
print(tab)
