### Eu4Warning
### Modeling for Europe
### Preparation of occurrence data

# Removing observation data of other species which were accidentally added to the GBIF tables
# & check available number of occurrences for sufficiency of modeling

library(dplyr)
library(dynamicSDM)
library(sf)
library(spThin)

# working directory
setwd("C:/Users/mbiricik/Documents/E4W/Data/Obs/GBIF raw data - Eu/Occ_prepared")

# make a list of RDS files
list.of.files <- list.files("C:/Users/mbiricik/Documents/E4W/Data/Obs/GBIF raw data - Eu/Occ_GBIF")

# remove non-RDS file/directory name (if any)
#list.of.files <- list.of.files[-49]

# get Europe polygon
Eu <- read_sf("C:/Users/mbiricik/Documents/E4W/Data/Europe/Europe.gpkg")

for (i in 1:length(list.of.files)) {

  # get all observations
  Obs <- readRDS(paste0("C:/Users/mbiricik/Documents/E4W/Data/Obs/GBIF raw data - Eu/Occ_GBIF/", list.of.files[i]))

  # select columns to be used
  Obs <- dplyr::select(Obs, c(species, decimalLongitude, decimalLatitude, month))

  # remove data of other species
  {
  sp <- list.of.files[i]
  j <- regexpr("_", sp)
  regmatches(sp, j) <- " "
  j <- regexpr(".rds", sp)
  regmatches(sp, j) <- ""
  Obs <- subset(Obs, species == sp)
  }
  # remove species column
  Obs <- subset(Obs, select = -species)
  
  # remove NAs, if any
  Obs <- na.omit(Obs)

  # remove duplicates
  Obs <- Obs %>% distinct()

  # change column names
  colnames(Obs) <- c("x", "y", "month")
    
  # exclude occurrences outside the study area
  Obs <- spatiotemp_extent(Obs, spatial.ext = Eu)


  # remove rows with insufficient number of monthly observations
  mon <- 1:12
  for (j in 1:12) {
    mon[j] <- nrow(subset(Obs, month == j))
    if (mon[j] <= 10) {mon[j] <- 0}
  }

  # mark file with insufficient number of observations
  if (sum(mon) == 0) {list.of.files[i] <- paste0("_", list.of.files[i])
                      saveRDS(Obs, list.of.files[i])
                      next}

  # create an empty data frame for filtered observations
  Obs1 <- data.frame(matrix(nrow = 0, ncol = 3))
  colnames(Obs1) <- c("x", "y", "month")

  for (k in 1:12) {
    # extract points for the corresponding month
    Obs_mon <- Obs[Obs$month == k,]

    # exclude data with insufficient number of monthly observations
    if (nrow(Obs_mon) <= 10) {next}

    # limit number of occurrences
    set.seed(12345)
    if (nrow(Obs_mon) > 4000) { Obs_mon <- Obs_mon[sample(nrow(Obs_mon), 4000), ] }

    # add a species column to define occurrences
    #Obs_mon <- data.frame(species = 1, Obs_mon)

    # spatial thinning
    thin(Obs_mon,
         long.col       = "x",
         lat.col        = "y",
         spec.col       = "month",                 # use month column as species
         thin.par       = 2,                         # set minimum distance (km)
         reps           = 1,
         out.dir        = getwd(),
         write.log.file = F,
         max.files      = 1)

    # get thinned data & delete the file created by 'spThin'
    Obs_mon <- read.csv("./thinned_data_thin1.csv")
    file.remove("./thinned_data_thin1.csv")

    # limit number of occurrences 
    set.seed(12345)
    if (nrow(Obs_mon) > 2500) { Obs_mon <- Obs_mon[sample(nrow(Obs_mon), 2500), ] }

    # check
    if (nrow(Obs_mon) < 10) {next}
    
    Obs1 <- rbind(Obs1, Obs_mon)
  }
  
  Obs <- Obs1
  rm(Obs1)
  
  # mark file with insufficient number of observations
  if (nrow(Obs) == 0) { list.of.files[i] <- paste0("_", list.of.files[i]) }
  saveRDS(Obs, list.of.files[i])

}

################################################################################
