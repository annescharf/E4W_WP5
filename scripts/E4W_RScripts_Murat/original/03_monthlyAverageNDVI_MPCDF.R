### Eu4Warning
### Modeling for Europe
### Creating average NDVI rasters for specific months

# MPCDF version
# Globus Data

#-------------------------------------------------------------------------------

# load packages

library(raster)
library(sf)

args <- commandArgs(trailingOnly = TRUE)
i <- as.numeric(args[1])

#---------------------------------------------

# Path to NDVI data (Globus)

PathGlobusNDVI <- "/MVPR-anenvi/NDVI/global_MOD13A3.061__1_km_monthly_NDVI_filtered/"

#-------------------------------------------------------------------------------

# main data

# get Europe raster
Eu_rast <- raster("Eu_rast.tif")


# create a list of NDVI files
list_files <- list.files(PathGlobusNDVI)
list_files_mon <- substr(list_files, 5, 6)

#------------
# set month
mon <- "04"
#------------

# START
{

# define a variable
files_mon <- NULL

# creating a list of files corresponding to the selected month
for (i in 1:length(list_files_mon)) {
  ifelse((list_files_mon[i] == mon), files_mon[i] <- list_files[i], next)
}

# list of available rasters for the selected month
files_mon <- na.omit(files_mon)
files_mon
#----------------------------------

# Cropping NDVI rasters to the study area (Eu)

# define an empty list for the rasters to be produced
list_r_mon <- as.list(NULL)

for (i in 1:length(files_mon)) {
  r <- raster(paste0(PathGlobusNDVI, files_mon[i]))
  r <- projectRaster(r, Eu_rast)
  # replace NAs with 0
  r[is.na(r[])] <- 0
  r <- mask(r, Eu_rast)
  list_r_mon[i] <- r
  r <- NULL
}

# create a temporary data frame
df_temp <- data.frame(matrix(nrow = (4988 * 4320), ncol = length(list_r_mon)))

# calculate mean values for each cell
for (i in 1:length(list_r_mon)) {
  r_mean <- lapply(list_r_mon[[i]][[1]], FUN = mean)
  df_temp[, i]  <- unlist(r_mean)
}

# get a "template" raster (any raster already used in raster stack)
templ <- raster("/MVPR-anenvi/NDVI/NDVI_1.tif")

# create a data frame
df <- data.frame(templ_val = values(templ), mean = rowMeans(df_temp, na.rm = FALSE))

# remove duplicated values in reference (templ_val) column
df <- df[!duplicated(df$templ_val, ), ]

# raster name to be saved
filename <- paste0("meanNDVI_2000_2025_", mon, ".tif")

# substitute raster values & save
subs(templ, df,
     by         = "templ_val",
     which      = "mean",
     subsWithNA = FALSE,
     filename   = filename)

# visualization
plot(raster(filename))

}
# END

################################################################################