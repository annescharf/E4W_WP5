# Eu4Warning

# Plotting the observed bird numbers (according to GBIF data) in the study areas
# during the months of 2022

#-------------------------------------------------------------------------------

# working directory
setwd("C:/Users/mbiricik/Documents/E4W")

#---------------------------------

# define study sites
{
SS1 <- "CH"
SS2 <- "DE"
SS3 <- "ES"
SS4 <- "GR"
}

# bird data

# edit SS-observations file names
{
SS1_file <- paste0("./Data/Obs/GBIF row data/", SS1, "_GBIFdata.csv")
SS2_file <- paste0("./Data/Obs/GBIF row data/", SS2, "_GBIFdata.csv")
SS3_file <- paste0("./Data/Obs/GBIF row data/", SS3, "_GBIFdata.csv")
SS4_file <- paste0("./Data/Obs/GBIF row data/", SS4, "_GBIFdata.csv")
}

# get all observations in the SSs
{
SS1_allObs <- read.csv(SS1_file)
SS2_allObs <- read.csv(SS2_file)
SS3_allObs <- read.csv(SS3_file)
SS4_allObs <- read.csv(SS4_file)
}

# get rid of unnecessaries
rm(SS1_file, SS2_file, SS3_file, SS4_file)

#----------------------------------

# list of species
{
SS1_allObs_month <- split(SS1_allObs, SS1_allObs$month)
SS2_allObs_month <- split(SS2_allObs, SS2_allObs$month)
SS3_allObs_month <- split(SS3_allObs, SS3_allObs$month)
SS4_allObs_month <- split(SS4_allObs, SS4_allObs$month)
}

# no. species

{
months <- 1:12
SS1_no_birds <- months
SS2_no_birds <- months
SS3_no_birds <- months
SS4_no_birds <- months
}

{
  for (i in months) {
    SS1_no_birds[i] <- length(unique(SS1_allObs_month[[i]][["species"]]))
  }

  for (i in months) {
    SS2_no_birds[i] <- length(unique(SS2_allObs_month[[i]][["species"]]))
  }

  for (i in months) {
    SS3_no_birds[i] <- length(unique(SS3_allObs_month[[i]][["species"]]))
  }

  for (i in months) {
    SS4_no_birds[i] <- length(unique(SS4_allObs_month[[i]][["species"]]))
  }
}

rm(i, SS1_allObs, SS2_allObs, SS3_allObs, SS4_allObs,
   SS1_allObs_month, SS2_allObs_month, SS3_allObs_month, SS4_allObs_month)

#-------------------------------------------------------------------------------

# no. rasters created

{
path1 <- paste0("F:/GISData/E4W/Output/", SS1, "_2022")
path2 <- paste0("F:/GISData/E4W/Output/", SS2, "_2022")
path3 <- paste0("F:/GISData/E4W/Output/", SS3, "_2022")
path4 <- paste0("F:/GISData/E4W/Output/", SS4, "_2022")
}

{
list_rast <- list.files(path1)
list_sp <- unlist(strsplit(list_rast, "_"))
df_rast <- data.frame(split(list_sp, c(1:3)))
df_rast$sp <- paste0(df_rast$X1, "_", df_rast$X2)
SS1_no_rast <- length(unique(df_rast$sp))
}

{
list_rast <- list.files(path2)
list_sp <- unlist(strsplit(list_rast, "_"))
df_rast <- data.frame(split(list_sp, c(1:3)))
df_rast$sp <- paste0(df_rast$X1, "_", df_rast$X2)
SS2_no_rast <- length(unique(df_rast$sp))
}

{
list_rast <- list.files(path3)
list_sp <- unlist(strsplit(list_rast, "_"))
df_rast <- data.frame(split(list_sp, c(1:3)))
df_rast$sp <- paste0(df_rast$X1, "_", df_rast$X2)
SS3_no_rast <- length(unique(df_rast$sp))
}

{
list_rast <- list.files(path4)
list_sp <- unlist(strsplit(list_rast, "_"))
df_rast <- data.frame(split(list_sp, c(1:3)))
df_rast$sp <- paste0(df_rast$X1, "_", df_rast$X2)
SS4_no_rast <- length(unique(df_rast$sp))
}

rm(path1, path2, path3, path4, list_rast, list_sp, df_rast)

#----------------------------------

# plotting

par(mfrow = c(2, 2), mar = c(5, 5, 5, 5))

{
barplot(SS1_no_birds, space = 0.8, ylim = c(0, 250), names.arg = months, col = "white",
  cex.axis = 1.2, cex.names = 1.2, cex.lab = 1.4,
        # xlab = "Months",
        ylab = "No. bird species",
        axes = TRUE, axisnames = TRUE, axis.lty = 1)
title(SS1, adj = 0.05, line = 0, cex.main = 1.4)
abline(h = SS1_no_rast,  lty = 3)
}

{
barplot(SS2_no_birds, space = 0.8, ylim = c(0, 250), names.arg = months, col = "white",
  cex.axis = 1.2, cex.names = 1.2, cex.lab = 1.4,
        # xlab = "Months",
        # ylab = "No. bird species",
        axes = TRUE, axisnames = TRUE, axis.lty = 1)
title(SS2, adj = 0.05, line = 0, cex.main = 1.4)
abline(h = SS2_no_rast,  lty = 3)
}

{
barplot(SS3_no_birds, space = 0.8, ylim = c(0, 250), names.arg = months, col = "white",
  cex.axis = 1.2, cex.names = 1.2, cex.lab = 1.4,
        xlab = "Months",
        ylab = "No. bird species",
        axes = TRUE, axisnames = TRUE, axis.lty = 1)
title(SS3, adj = 0.05, line = 0, cex.main = 1.4)
abline(h = SS3_no_rast,  lty = 3)
}

{
barplot(SS4_no_birds, space = 0.8, ylim = c(0, 250), names.arg = months, col = "white",
  cex.axis = 1.2, cex.names = 1.2, cex.lab = 1.4,
        xlab = "Months",
        # ylab = "No. bird species",
        axes = TRUE, axisnames = TRUE, axis.lty = 1)
title(SS4, adj = 0.05, line = 0, cex.main = 1.4)
abline(h = SS4_no_rast,  lty = 3)
}


#----------------------------------




#-------------------------------------------------------------------------------





# table with unique species & binary availability for all months 2022
table_2022 <- table(df_rast)

# save table
# write.table(table_2022, paste0(site_selected, "_MonthlySpeciesAvailability2022.txt"))

# add raster file names to the data frame
df_rast$rast <- list_rast

# available rasters for the selected month
df_mon <- subset(df_rast, mon == mon_selected)

# get rid of unnecessaries
rm(list_rast, list_sp)

#-------------------------------------------------------------------------------

# Creating raster stacks

# list of rasters
r <- 1:nrow(df_mon)

for (i in 1:nrow(df_mon)) {
  r[i] <- paste0(path, "/", df_mon$rast[i])
}

# stack
rs <- stack(r)

# visualization (an example)
# plot(rs[[1]])

#---------------------------------

# average probability of occurrences for the selected month 
# plot(mean(rs), main = paste(site_selected, ", ", mon_selected, "/ 2022 - Average suitability"))

# save raster
# writeRaster(mean(rs), paste0(site_selected, "_AvrgSuit_", mon_selected, ".tif"))

#---------------------------------

# Binary raster of suitability

# create a reclassification matrix
rcl_mtx <- matrix(c(0, 1, 1), ncol = 3)

# reclassify raster stack
rs_bin <- reclassify(rs, rcl_mtx)

# visualization
# plot(rs_bin)
# plot(rs_bin[[1]])

#-------------------------------

# total species for the selected month 
plot(sum(rs_bin), main = paste(site_selected, ", ", mon_selected, "/ 2022 - Number of bird species"))

# save raster
# writeRaster(sum(rs_bin), paste0(site_selected, "_SpecNmbr_", mon_selected, ".tif"))

# get rid of unnecessaries
rm(i, r, rcl_mtx)

}

table_2022

#-------------------------------------------------------------------------------

# List of species at a specified location

# (if not already plotted...)
# plot(sum(rs_bin), main = paste(site_selected, ", ", mon_selected, "/ 2022 - Number of bird species"))

# CAUTION! Screen display scale should be 100% for a proper locating!
# (Windows Settings -> System -> Display -> Scale)

# select location
# (mouse click & 'Esc')

{
# catch coordinates
coord <- locator()

# list of rasters
list_rast <- extract(rs_bin, data.frame(coord)) #, df = T)

# list of species
list_sp <- gsub("_", " ", df_mon$sp)

# list of species at the selected locality
(list_sp <- list_sp[which(list_rast == 1)])
}

# ------------------------------------------------------------------------------
################################################################################

