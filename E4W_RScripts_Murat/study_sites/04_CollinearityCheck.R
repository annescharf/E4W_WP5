### Eu4Warning
### Modeling for Europe
### Determining collinear variables


#-------------------------------------------------------------------------------

# load packages

{
library(corrplot)
library(dismo)
library(raster)
library(usdm)
}

# working directory
setwd("C:/Users/mbiricik/Documents/E4W")

#-------------------------------------------------------------------------------

# Environmental variables

{
  # bioclimate (WorldClim data) 
  Bio01         <- raster("./Data/rs_Eu/Bio01.tif")
  Bio02         <- raster("./Data/rs_Eu/Bio02.tif")
  Bio03         <- raster("./Data/rs_Eu/Bio03.tif")
  Bio04         <- raster("./Data/rs_Eu/Bio04.tif")
  Bio05         <- raster("./Data/rs_Eu/Bio05.tif")
  Bio06         <- raster("./Data/rs_Eu/Bio06.tif")
  Bio07         <- raster("./Data/rs_Eu/Bio07.tif")
  Bio08         <- raster("./Data/rs_Eu/Bio08.tif")
  Bio09         <- raster("./Data/rs_Eu/Bio09.tif")
  Bio10         <- raster("./Data/rs_Eu/Bio10.tif")
  Bio11         <- raster("./Data/rs_Eu/Bio11.tif")
  Bio12         <- raster("./Data/rs_Eu/Bio12.tif")
  Bio13         <- raster("./Data/rs_Eu/Bio13.tif")
  Bio14         <- raster("./Data/rs_Eu/Bio14.tif")
  Bio15         <- raster("./Data/rs_Eu/Bio15.tif")
  Bio16         <- raster("./Data/rs_Eu/Bio16.tif")
  Bio17         <- raster("./Data/rs_Eu/Bio17.tif")
  Bio18         <- raster("./Data/rs_Eu/Bio18.tif")
  Bio19         <- raster("./Data/rs_Eu/Bio19.tif")

  # day length on 1st Jul 2022 (calendar day 181)
  DayLength_181 <- raster("./Data/rs_Eu/DayLength_181.tif")
  
  # distance to the nearest water body as Jul 2022
  DistWat_Jul22 <- raster("./Data/rs_Eu/DistWat_Jul22.tif")
  
  # elevation above sea level  (WorldClim data)
  Elev          <- raster("./Data/rs_Eu/Elev.tif")

  # night light (NASA data)
  NLight        <- raster("./Data/rs_Eu/NLight.tif")
  
  # average monthly precipitation (historical WorldClim data)
  PrecAvrg01    <- raster("./Data/rs_Eu/PrecAvrg01.tif")
  PrecAvrg02    <- raster("./Data/rs_Eu/PrecAvrg02.tif")
  PrecAvrg03    <- raster("./Data/rs_Eu/PrecAvrg03.tif")
  PrecAvrg04    <- raster("./Data/rs_Eu/PrecAvrg04.tif")
  PrecAvrg05    <- raster("./Data/rs_Eu/PrecAvrg05.tif")
  PrecAvrg06    <- raster("./Data/rs_Eu/PrecAvrg06.tif")
  PrecAvrg07    <- raster("./Data/rs_Eu/PrecAvrg07.tif")
  PrecAvrg08    <- raster("./Data/rs_Eu/PrecAvrg08.tif")
  PrecAvrg09    <- raster("./Data/rs_Eu/PrecAvrg09.tif")
  PrecAvrg10    <- raster("./Data/rs_Eu/PrecAvrg10.tif")
  PrecAvrg11    <- raster("./Data/rs_Eu/PrecAvrg11.tif")
  PrecAvrg12    <- raster("./Data/rs_Eu/PrecAvrg12.tif")
  
  # soil categories
  Soil          <- raster("./Data/rs_Eu/Soil.tif")
  
  # average monthly temperature (historical WorldClim data)
  TempAvrg01    <- raster("./Data/rs_Eu/TempAvrg01.tif")
  TempAvrg02    <- raster("./Data/rs_Eu/TempAvrg02.tif")
  TempAvrg03    <- raster("./Data/rs_Eu/TempAvrg03.tif")
  TempAvrg04    <- raster("./Data/rs_Eu/TempAvrg04.tif")
  TempAvrg05    <- raster("./Data/rs_Eu/TempAvrg05.tif")
  TempAvrg06    <- raster("./Data/rs_Eu/TempAvrg06.tif")
  TempAvrg07    <- raster("./Data/rs_Eu/TempAvrg07.tif")
  TempAvrg08    <- raster("./Data/rs_Eu/TempAvrg08.tif")
  TempAvrg09    <- raster("./Data/rs_Eu/TempAvrg09.tif")
  TempAvrg10    <- raster("./Data/rs_Eu/TempAvrg10.tif")
  TempAvrg11    <- raster("./Data/rs_Eu/TempAvrg11.tif")
  TempAvrg12    <- raster("./Data/rs_Eu/TempAvrg12.tif")
  
  # land cover (WorldCover data)
    # built-up
  WCovBuilt     <- raster("./Data/rs_Eu/WCovBuilt.tif")
    # crop land
  WCovCrop      <- raster("./Data/rs_Eu/WCovCrop.tif")
    # grass land
  WCovGrass     <- raster("./Data/rs_Eu/WCovGrass.tif")
    # shrub land
  WCovShrub     <- raster("./Data/rs_Eu/WCovShrub.tif")
    # snow and ice
  WCovSnow      <- raster("./Data/rs_Eu/WCovSnow.tif")
    # bare / sparse vegetation
  WCovSparBare  <- raster("./Data/rs_Eu/WCovSparBare.tif")
    # tree cover
  WCovTree      <- raster("./Data/rs_Eu/WCovTree.tif")

  # NDVI
  NDVI          <- raster("./Data/rs_Eu/NDVI.tif")
  
  # human population (WorldPop data)
  WorldPop      <- raster("./Data/rs_Eu/WorldPop.tif")

} 

# create a raster stack

rs_Eu <- stack(
	Bio01, Bio02, Bio03, Bio04, Bio05, Bio06, Bio07, Bio08, Bio09, Bio10,
	Bio11, Bio12, Bio13, Bio14, Bio15, Bio16, Bio17, Bio18, Bio19,
  DayLength_181,
	DistWat_Jul22,
  Elev,
  NLight,
  PrecAvrg01, PrecAvrg02, PrecAvrg03, PrecAvrg04, PrecAvrg05, PrecAvrg06,
	PrecAvrg07, PrecAvrg08, PrecAvrg09, PrecAvrg10, PrecAvrg11, PrecAvrg12,
  Soil,
  TempAvrg01, TempAvrg02, TempAvrg03, TempAvrg04, TempAvrg05, TempAvrg06,
  TempAvrg07, TempAvrg08, TempAvrg09, TempAvrg10, TempAvrg11, TempAvrg12,
  WCovBuilt, WCovCrop, WCovGrass, WCovShrub, WCovSnow, WCovSparBare, WCovTree,
	NDVI,
  WorldPop
)

# set coordinate reference system
crs(rs_Eu) <- "+init=epsg:4326 +WGS84"

# get rid of single rasters
rm(
  Bio01, Bio02, Bio03, Bio04, Bio05, Bio06, Bio07, Bio08, Bio09, Bio10,
  Bio11, Bio12, Bio13, Bio14, Bio15, Bio16, Bio17, Bio18, Bio19,
  DayLength_181,
  DistWat_Jul22,
  Elev,
  NLight,
  PrecAvrg01, PrecAvrg02, PrecAvrg03, PrecAvrg04, PrecAvrg05, PrecAvrg06,
  PrecAvrg07, PrecAvrg08, PrecAvrg09, PrecAvrg10, PrecAvrg11, PrecAvrg12,
  Soil,
  TempAvrg01, TempAvrg02, TempAvrg03, TempAvrg04, TempAvrg05, TempAvrg06,
  TempAvrg07, TempAvrg08, TempAvrg09, TempAvrg10, TempAvrg11, TempAvrg12,
  WCovBuilt, WCovCrop, WCovGrass, WCovShrub, WCovSnow, WCovSparBare, WCovTree,
  NDVI,
  WorldPop
)

#-------------------------------------------------------------------------------

# Data

# creating random coordinates
set.seed(12345)
pts <- randomPoints(rs_Eu, 10000)

# sampling
data <- data.frame(extract(rs_Eu, pts))
data <- na.omit(data)

#-------------------------------------------------------------------------------

# Checking multicollinearity & excluding collinear variables

# Variance Inflation Factor

vif(data)
vifcor(data, th = 0.7)        # variables with linear correlation greater than threshold
(v <- vifstep(data, th = 7))  # variables with VIF greater than threshold
data <- exclude(data, v)      # exclude collinear variables 
head(data)

#-------------------------------------------------------------------------------

# Correlation

# creating correlation matrix
m <- cor(data)

# visualization
corrplot(m, method = "number")

#-------------------------------------------------------------------------------

# Cleaning Global Environment

# rm(data, m, pts, rs_Eu, v)

################################################################################
