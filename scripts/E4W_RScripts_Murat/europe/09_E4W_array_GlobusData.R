# Eu4Warning

# Modeling for Europe

# MPCDF version

#-------------------------------------------------------------------------------
# load packages
{
library(biomod2)
library(dplyr)
library(dynamicSDM)
library(ENMTools)
library(factoextra)
library(pROC)
library(raster)
library(sf)
library(spThin)
library(terra)
}

# source
source("funcs.RDS") 

# get Europe polygon
Eu <- read_sf("./GISData/Europe.gpkg")

args <- commandArgs(trailingOnly = TRUE)
i <- as.numeric(args[1])

# Bird observation data
rdsFilesList <- list.files("./BirdData", full.names = T)
sp_Occ_Eu <- readRDS(rdsFilesList[i])

#---------------------------------------------
sp <- sub("./BirdData/", "", rdsFilesList[i])
sp <- sub(".rds", "", sp)
sp
#---------------------------------------------

# Paths to environmental data (Globus)

PathGlobus <- "/MVPR-anenvi/"

getwd()

#-------------------------------------------------------------------------------

{ # START

# ATTENTION:
# Twenty-four hours maximum run time may not be enough for year-round model building!.. 
# Select a smaller number of months by changing the "(mon in 1:12)" part below.

for (mon in 1:2) {

# edit dynamic environmental data file names

# NDVI
NDVIFile <- paste0(PathGlobus, "NDVI/NDVI_", mon, ".tif")

# average precipitation
PrecipitationFile <- paste0(PathGlobus, "WORLDCLIM/PrecAvrg_", mon, ".tif")

# average temperature
TemperatureFile <- paste0(PathGlobus, "WORLDCLIM/TempAvrg_", mon, ".tif")

# get dynamic environmental data
NDVI          <- raster(NDVIFile)
print("NDVI OK")

PrecAvrg      <- raster(PrecipitationFile)
print("Prec OK")

TempAvrg      <- raster(TemperatureFile)
print("Temp OK")

# static environmental variables

{
  # bioclimate (WorldClim data)

  Bio07         <- raster(paste0(PathGlobus, "WORLDCLIM/Bio07.tif"))
  Bio15         <- raster(paste0(PathGlobus, "WORLDCLIM/Bio15.tif"))
print("Bios OK")
  # distance to the nearest water body
  # (averaged using water bodies [Copernicus Sentinel-2 data] May-Sep 21-22)
  DistWat       <- raster(paste0(PathGlobus, "Landcover/DistWat.tif"))
  print("DistWat OK")
  # elevation above sea level (WorldClim DEM data)
  Elev          <- raster(paste0(PathGlobus, "DEM/Elev.tif"))
print("Elev OK")

  # land cover (WorldCover data)
    # built-up
  WCovBuilt     <- raster(paste0(PathGlobus, "Landcover/WCovBuilt.tif"))
    # crop land
  WCovCrop      <- raster(paste0(PathGlobus, "Landcover/WCovCrop.tif"))
    # grass land
  WCovGrass     <- raster(paste0(PathGlobus, "Landcover/WCovGrass.tif"))
    # shrub land
  WCovShrub     <- raster(paste0(PathGlobus, "Landcover/WCovShrub.tif"))
    # sparse vegetation & bare land
  WCovSparBare  <- raster(paste0(PathGlobus, "Landcover/WCovSparBare.tif"))
    # tree cover
  WCovTree      <- raster(paste0(PathGlobus, "Landcover/WCovTree.tif"))
print("WCovers OK")
} 

# create a raster stack
rs_Eu <- stack(Bio07, Bio15, DistWat, Elev, NDVI, PrecAvrg, TempAvrg,
               WCovBuilt, WCovCrop, WCovGrass, WCovShrub, WCovSparBare, WCovTree)

# set coordinate reference system
crs(rs_Eu) <- "epsg:4326"

# get rid of single rasters
rm(Bio07, Bio15, DistWat, Elev, NDVI, PrecAvrg, TempAvrg,
   WCovBuilt, WCovCrop, WCovGrass, WCovShrub, WCovSparBare, WCovTree)

# get rid of unneeded objects
rm(NDVIFile, PrecipitationFile, TemperatureFile)

#-------------------------------------------------------------------------------

# Bird data

# extract coordinates for the corresponding month
sp_Occ_Eu_mon <- sp_Occ_Eu[sp_Occ_Eu$month == mon, ]

if (nrow(sp_Occ_Eu_mon) == 0) {next}

#-------------------------------------------------------------------------------

# Sampling of the Pseudo-absences (PAs)

#----------------------------------
set.seed(12345)

# sample 12-times more PAs than occurrences
PA <- st_sample(Eu, size = 12 * nrow(sp_Occ_Eu_mon))

# get PA coordinates as a data frame
sp_PA_Eu <- as.data.frame(st_coordinates(PA))

# get rid of unneeded objects
rm(PA)

# get Occ coordinates as a data frame
sp_Occ_Eu_mon <- data.frame(X = sp_Occ_Eu_mon$x, Y = sp_Occ_Eu_mon$y)

#----------------------------------

# Removing PAs that are too close (<0.03 degrees) to the occurrences

sp_PA_Coord_Eu <- RemoveClosePAs(sp_Occ_Eu_mon, sp_PA_Eu, 0.03)

#----------------------------------

# Spatial thinning

# add a species column
sp_PA_Eu <- data.frame(species = 0, sp_PA_Coord_Eu)

rm(sp_PA_Coord_Eu)

# thinning
thin(sp_PA_Eu,
    long.col       = "X",
    lat.col        = "Y",
    spec.col       = "species",
    thin.par       = 2,                              # set minimum distance (km)
    reps           = 2,
    out.dir        = getwd(),
    write.log.file = F,
    max.files      = 1)

# get thinned data & delete the file created by 'spThin'
sp_PA_Eu <- read.csv("./thinned_data_thin1.csv")
file.remove("./thinned_data_thin1.csv")

# randomly select 10 times more than Occ
set.seed(12345)
sp_PA_Eu <- sp_PA_Eu[sample(nrow(sp_PA_Eu), (10 * nrow(sp_Occ_Eu_mon))), ]

#-------------------------------------------------------------------------------


## Modeling
#------------

# add a species column to define occurrences
sp_Occ_Eu_mon <- data.frame(species = 1, sp_Occ_Eu_mon)

# combine Occs & PAs
sp_Eu <- rbind(sp_Occ_Eu_mon, sp_PA_Eu)

# coordinates
sp_Eu_Coord <- subset(sp_Eu, select = c(X, Y))

# sample environmental variables
Eu_data <- data.frame(extract(rs_Eu, sp_Eu_Coord))

# add species & coordinate columns
Eu_data <- data.frame(sp_Eu, Eu_data)

# remove NAs, if any
Eu_data <- na.omit(Eu_data)

# get rid of unneeded objects
rm(sp_Eu, sp_Eu_Coord)

#----------------------------------

# Creating PCA rasters

# select environmental variables
Eu_data_pca <- subset(Eu_data, select = -c(species, X, Y))

# list of final variables
EnvVars <- colnames(Eu_data_pca)

# create a final raster stack for PCA
rs_Eu_pca <- subset(rs_Eu, EnvVars)

# PCA
Eu_pca <- prcomp(Eu_data_pca, scale = T)

# eigenvalues
eigval <- get_eigenvalue(Eu_pca)

# define the number of PCA rasters to be included in the modeling
pca_no <- 0

for (j in 1:nrow(eigval)) {
  if (eigval[j, "eigenvalue"] > 1) {pca_no <- pca_no + 1}
}

# create PCA rasters in defined numbers
rs_Eu_pca <- raster.pca(rs_Eu_pca, pca_no)

# create a stack of pca rasters
rs_Eu_pca <- stack(rs_Eu_pca["rasters"])

# set coordinate reference system
crs(rs_Eu_pca) <- "epsg:4326"

# get rid of unneeded objects
rm(EnvVars, Eu_pca, Eu_data_pca, eigval)

#----------------------------------

# Sampling

# sample predictor data
Eu_alldata <- extract(rs_Eu_pca, Eu_data[, c("X", "Y")])

# merge columns that indicate Occ and PA along with their coordinates
Eu_alldata <- as.data.frame(cbind(species = Eu_data$species,
                                  X       = Eu_data$X,
                                  Y       = Eu_data$Y,
                                  Eu_alldata))

# get rid of unneeded objects
rm(Eu_data)

#----------------------------------

# sample training & testing data

# randomly select 80% of the rows as training data
set.seed(12345)
i <- sample(seq_len(nrow(Eu_alldata)), size = round(0.8 * nrow(Eu_alldata)))

# subset the training and testing data
data_train <- Eu_alldata[i, ]
data_test  <- Eu_alldata[-i, ]

# get corresponding Occ & PA data
spec_train <- as.numeric(data_train[, "species"])
spec_test  <- as.numeric(data_test[, "species"])

# get corresponding coordinates
coord_train <- data_train[, c("X", "Y")]
coord_test  <- data_test[, c("X", "Y")]

# get rid of unneeded objects
rm(data_train, data_test, i)

#----------------------------------

# format data for 'biomod2'
data_bm <- BIOMOD_FormatingData(resp.var      = spec_train,
                                resp.xy       = coord_train,
                                expl.var      = rs_Eu_pca,
                                resp.name     = sp,
                                eval.resp.var = spec_test,
                                eval.resp.xy  = coord_test,
                                eval.expl.var = rs_Eu_pca,
                                na.rm         = T)

# set modeling options

bm_options <- bm_ModelingOptions(data.type = "binary",
                                 models    = c("GAM", "GBM", "GLM", "MAXENT", "RF"),
                                 strategy  = "bigboss",
                                 bm.format = data_bm)

# single models
model_bm <- BIOMOD_Modeling(bm.format        = data_bm,
                            modeling.id      = "AllModels",
                            models           = c("GAM",
                                                 "GBM",
                                                 "GLM", 
                                                 "MAXENT",
                                                 "RF"),
                            OPT.user         = bm_options,                
                            metric.eval      = c("TSS", "ROC", "KAPPA"),
                            CV.nb.rep        = 10,
                            CV.perc          = 0.8,
                            var.import       = 3,
                            seed.val         = 12345)

# get rid of unneeded objects
rm(coord_test, coord_train, data_bm, spec_test)

#-------------------------------------------------------------------------------

# Ensemble model

# ensemble model creation

thres <- 0.6

try(
  while (thres > 0.4) {
    model_ens_bm <- BIOMOD_EnsembleModeling(bm.mod               = model_bm,
                                            models.chosen        = "all",
                                            em.by                = "all",
                                            metric.select        = "TSS",
                                            metric.select.thresh = thres,
                                            metric.eval          = c("TSS", "ROC", "KAPPA"),
                                            var.import           = 3,
                                            em.algo              = "EMwmean",
                                            seed.val             = 11111)
    ifelse((!exists("model_ens_bm") | model_ens_bm@em.computed == "none"),
            thres <- thres - 0.04,
            thres <- 0)
  }
)

#-------------------------------------------------------------------------------

# Prediction

# ensemble model projection
proj_ens_bm <- BIOMOD_EnsembleForecasting(bm.em         = model_ens_bm,
                                          new.env       = rs_Eu_pca,
                                          proj.name     = "EnsPred",
                                          models.chosen = "all",
                                          na.rm         = FALSE,
                                          output.format = ".tif")

#-------------------------------------------------------------------------------

# Keeping evaluation data

# single models evaluation
saveRDS(model_bm@models.evaluation@val,
        paste0("./Results/", sp, "_ModelsEval_", mon, ".rds"))
  
# ensemble models evaluation
saveRDS(model_ens_bm@models.evaluation@val,
        paste0("./Results/", sp, "_EnsModEval_", mon, ".rds"))
  
# single models kept for building ensemble models
saveRDS(model_ens_bm@em.models_kept,
        paste0("./Results/", sp, "_EnsModKept_", mon, ".rds"))

#-------------------------------------------------------------------------------

# Prediction map

# name & location of ensemble map
em <- raster(proj_ens_bm@proj.out@link[1])

writeRaster(em, paste0("./Results/", sp, "_", mon, ".tif"))

} # END
}
################################################################################

