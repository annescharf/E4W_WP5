### Eu4Warning
### Modeling for Europe
### Retrieving bird data from GBIF

usethis::edit_r_environ()
# GBIF_USER="xxx"
# GBIF_PWD="xxx"
# GBIF_EMAIL="xxx@xx"

library(rgbif)

occ_d <- occ_download(
  pred("hasGeospatialIssue", FALSE),
  pred("hasCoordinate", TRUE),
  pred("occurrenceStatus","PRESENT"), 
  pred_and(pred_gte("year", 2013),pred_lte("year", 2022)),
  pred_within("POLYGON((-26.01051 33.20471,-25.27652 33.20471,47.9298 32.46067,48.89006 71.94297,-25.27652 71.22729,-26.01051 71.22729,-26.01051 33.20471))"), # eu, drew poygon on gbif as tukey is not included in the continet:europe
  # pred_within("POLYGON((8.96136 47.7155,9.02477 47.7155,9.02477 47.74642,8.96136 47.74642,8.96136 47.7155))"), # metnau for testing code
  pred("taxonKey", 212), # dowload all of class Aves
  pred_lte("coordinateUncertaintyInMeters","100"),
  format = "SIMPLE_CSV"
)

occ_download_wait(occ_d) # check now and again, as conection fails. Status can also be looked up on gbif webpage names in "occ_d"
dwn <- occ_download_get(occ_d,path="/home/ascharf/Documents/Projects/E4Warning")
# dta <- occ_download_import(dwn) # if dwn is loaded, else
dta <- occ_download_import(as.download("/home/ascharf/Documents/Projects/E4Warning/0015360-231002084531237.zip"))

################# doing some tests ##############
library(readr)
bb <- read_delim(pipe('cat "/home/ascharf/Documents/Projects/E4Warning/0015360-231002084531237.csv" | grep "Turdus merula\\|species"'),delim="\t")

names(bb)
summary(bb)
str(bb)
unique(bb$occurrenceStatus)
hist(bb$coordinateUncertaintyInMeters)
table(bb$institutionCode)
unique(bb$issue)
table(bb$basisOfRecord)

library(ggplot2)
library(rnaturalearth)
ggplot()+
  geom_point(data=bb, aes(decimalLongitude,decimalLatitude, color=basisOfRecord))+
geom_sf(data = ne_coastline(returnclass = "sf", 50))+
  coord_sf(xlim=c(-25.836,48.336), ylim=c(32.72, 71.09))

############# getting table per focal species ##########################
library(readr)
spsL <- c("Anas platyrhynchos","Columba livia","Chroicocephalus ridibundus","Turdus merula","Sturnus vulgaris")
lapply(spsL, function(x){
  bb <- read_delim(pipe(paste0("cat ","'","/home/ascharf/Documents/Projects/E4Warning/gbifData/0015360-231002084531237.csv","'"," | grep ","'",x,"\\|species","'")),delim="\t")
  print(nrow(bb))
saveRDS(bb, paste0("/home/ascharf/Documents/Projects/E4Warning/gbifData/",gsub(" ","_",x),".rds"))
})

