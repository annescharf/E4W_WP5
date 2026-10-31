### Eu4Warning
### Modeling for Europe
### Listing of bird species in Eu for which monthly HSMs were produced

#-------------------------------------------------------------------------------

# library(raster)
library(dplyr)
library(tidyr)

# working directory
# setwd("C:/Users/mbiricik/Documents/E4W")
setwd("F:/GISData/E4W/Output_Eu_MPCDF/OK_all")

#---------------------------------
if(FALSE) {
  
# Creating a data frame showing the availability of rasters for every month 

# list of available rasters (select "tif" file names in the directory)
list_rast <- list.files(getwd(), "\\.tif")

# manipulation & saving data
list_sp <- unlist(strsplit(list_rast, "_"))
df <- data.frame(split(list_sp, c(1:3)))
df$sp <- paste(df$X1, df$X2)
df$month <- as.numeric(strsplit(df$X3, ".tif"))
df <- subset(df, select = c(sp, month))
write.csv(table(df), "MonthlyRasters.csv")
df <- read.csv(("MonthlyRasters.csv"))
colnames(df) <- c("sp", 1:12)

# rm(list_rast)
}

#-------------------------------------------------------------------------------

# Evaluation of model performance data

# Ensemble model evaluation

# list of available rasters (select "tif" file names in the directory)
list_EnsModEval <- list.files(getwd(), "_EnsModEval_")

# create an empty data frame
df_EnsModEval <- readRDS(list_EnsModEval[1])
df_EnsModEval <- df_EnsModEval[-c(1:3), ]

# combine data
for (i in 1:length(list_EnsModEval)) {
  df_temp <- readRDS(list_EnsModEval[i])
  # keep the model name
  df_temp$full.name <-list_EnsModEval[i]
  df_EnsModEval <- bind_rows(df_EnsModEval, df_temp)
}

# remove unneeded columns
df_EnsModEval <- df_EnsModEval[ , -c(2:6, 12)]

# select 
df_EnsModEval_TSS <- subset(df_EnsModEval, metric.eval == "TSS")
df_EnsModEval_ROC <- subset(df_EnsModEval, metric.eval == "ROC")
df_EnsModEval_KAPPA <- subset(df_EnsModEval, metric.eval == "KAPPA")

plot(df_EnsModEval_TSS$evaluation)
plot(df_EnsModEval_ROC$evaluation)
plot(df_EnsModEval_KAPPA$evaluation)


# no. occurrence

sp <- df_EnsModEval_ROC$full.name[1]
list_sp <- unlist(strsplit(sp, "_"))
df <- data.frame(split(list_sp, c(1:4)))
sp <- paste0(df$X1, "_", df$X2)

path <- "C:/Users/mbiricik/Documents/E4W/Data/Obs/GBIF raw data - Eu/Done/"
a <- readRDS(paste0(path, sp, ".RDS"))
occ_mon <- 1:12
occ_mon <- NULL

for (i in 1:12) {
  occ_mon[i] <- nrow(a[a$month == i, ])
}

df_temp <- data.frame(sp, t(occ_mon[1:12]))




for (i in 1:length(list_rast1)) {

  # get raster
  r <- raster(paste0(path1, "/", list_rast1[i]))

  # get values
  SS_allVal_month <- na.omit(values(r))

  # remove zeros
  SS_allVal_month <- SS_allVal_month[SS_allVal_month > 0]

  # average
  df1$meanVal[i] <- mean(SS_allVal_month, na.rm = TRUE)
}


list_sp2 <- unlist(strsplit(list_rast2, "_"))
df2 <- data.frame(split(list_sp2, c(1:3)))
df2$sp <- paste0(df2$X1, "_", df2$X2)
df2$month <- as.numeric(strsplit(df2$X3, ".tif"))
df2 <- subset(df2, select = c(sp, month))

for (i in 1:nrow(df2)) {

  # get raster
  r <- raster(paste0(path2, "/", list_rast2[i]))

  # get values
  SS_allVal_month <- na.omit(values(r))

  # remove zeros
  SS_allVal_month <- SS_allVal_month[SS_allVal_month > 0]

  # average
  df2$meanVal[i] <- mean(SS_allVal_month, na.rm = TRUE)
}


list_sp3 <- unlist(strsplit(list_rast3, "_"))
df3 <- data.frame(split(list_sp3, c(1:3)))
df3$sp <- paste0(df3$X1, "_", df3$X2)
df3$month <- as.numeric(strsplit(df3$X3, ".tif"))
df3 <- subset(df3, select = c(sp, month))

for (i in 1:nrow(df3)) {

  # get raster
  r <- raster(paste0(path3, "/", list_rast3[i]))

  # get values
  SS_allVal_month <- na.omit(values(r))

  # remove zeros
  SS_allVal_month <- SS_allVal_month[SS_allVal_month > 0]

  # average
  df3$meanVal[i] <- mean(SS_allVal_month, na.rm = TRUE)
}


list_sp4 <- unlist(strsplit(list_rast4, "_"))
df4 <- data.frame(split(list_sp4, c(1:3)))
df4$sp <- paste0(df4$X1, "_", df4$X2)
df4$month <- as.numeric(strsplit(df4$X3, ".tif"))
df4 <- subset(df4, select = c(sp, month))

for (i in 1:nrow(df4)) {

  # get raster
  r <- raster(paste0(path4, "/", list_rast4[i]))

  # get values
  SS_allVal_month <- na.omit(values(r))

  # remove zeros
  SS_allVal_month <- SS_allVal_month[SS_allVal_month > 0]

  # average
  df4$meanVal[i] <- mean(SS_allVal_month, na.rm = TRUE)
}

# get rid of unnecessaries
rm(path1, path2, path3, path4,
  list_rast1, list_rast2, list_rast3, list_rast4,
  list_sp1, list_sp2, list_sp3, list_sp4, r)

#----------------------------------

# plotting

par(mfrow = c(2, 2), mar = c(5, 5, 5, 5))

{
boxplot(meanVal ~ month,
        data      = df1,
        xlab      = NULL,
        ylab      = "Habitat suitability",
        outline   = FALSE,
        space     = 0.8,
        ylim      = c(0, 1),
        col       = "white",
        cex.axis  = 1.2,
        cex.names = 1.2,
        cex.lab   = 1.4,
        frame     = FALSE,
        axes      = TRUE,
        axisnames = TRUE,
        axis.lty  = 1)
title(SS1, adj = 0.05, line = 0, cex.main = 1.4)
}
abline(h = mean(df1$meanVal, na.rm = TRUE),  lty = 3)

{
boxplot(meanVal ~ month,
        data      = df2,
        xlab      = NULL,
        ylab      = NULL,
        outline   = FALSE,
        space     = 0.8,
        ylim      = c(0, 1),
        col       = "white",
        cex.axis  = 1.2,
        cex.names = 1.2,
        cex.lab   = 1.4,
        frame     = FALSE,
        axes      = TRUE,
        axisnames = TRUE,
        axis.lty  = 1)
title(SS2, adj = 0.05, line = 0, cex.main = 1.4)
}
abline(h = mean(df2$meanVal, na.rm = TRUE),  lty = 3)

{
boxplot(meanVal ~ month,
        data      = df3,
        xlab      = "Months",
        ylab      = "Habitat suitability",
        outline   = FALSE,
        space     = 0.8,
        ylim      = c(0, 1),
        col       = "white",
        cex.axis  = 1.2,
        cex.names = 1.2,
        cex.lab   = 1.4,
        frame     = FALSE,
        axes      = TRUE,
        axisnames = TRUE,
        axis.lty  = 1)
title(SS3, adj = 0.05, line = 0, cex.main = 1.4)
}
abline(h = mean(df3$meanVal, na.rm = TRUE),  lty = 3)

{
boxplot(meanVal ~ month,
        data      = df4,
        xlab      = "Months",
        ylab      = NULL,
        outline   = FALSE,
        space     = 0.8,
        ylim      = c(0, 1),
        col       = "white",
        cex.axis  = 1.2,
        cex.names = 1.2,
        cex.lab   = 1.4,
        frame     = FALSE,
        axes      = TRUE,
        axisnames = TRUE,
        axis.lty  = 1)
title(SS4, adj = 0.05, line = 0, cex.main = 1.4)
}
abline(h = mean(df4$meanVal, na.rm = TRUE),  lty = 3)

# ------------------------------------------------------------------------------
################################################################################

#---------------------------------

# Species which could not be modeled

# working directory
setwd("C:/Users/mbiricik/Documents/E4W/Data/Obs/GBIF raw data - Eu/Done")

# list of species (select "rds" file names in the directory)
list_spec <- list.files(getwd(), "\\.rds")

# create the list of species which were not modeled
list_sp <- NULL
for (i in 1:length(list_spec)) {
  x <- substr(list_spec[i], 1, 1)
  if (x == "_") {list_sp[i] <- list_spec[i]}
}

# manipulation & saving data
list_sp <- unlist(strsplit(list_sp, "_"))
df <- data.frame(split(list_sp, c(1:3)))
df$sp <- paste(df$X2, df$X3)
df$sp <- unlist(strsplit(df$sp, ".rds"))
df <- subset(df, select = sp)
write.csv(df, "Species_unmodelled.csv", row.names = FALSE)

################################################################################
#-------------------------------------------------------------------------------

# Observation numbers

# working directory
setwd("C:/Users/mbiricik/Documents/E4W/Data/Obs/GBIF raw data - Eu/Done")

# list of species (select "rds" file names in the directory)
list_spec <- list.files(getwd(), "\\.rds")


# create an empty data frame
df1 <- data.frame(matrix(nrow = 0, ncol = 13))
colnames(df1) = c("species", 1:12)
#class(df1) <- "character"
#df1 <- as.data.frame(df1)


for (f in 1:510) {
  a <- readRDS(list_spec[f + 600])
  b <- a %>% count(month)
  c <- match(1:12, b$month)
  c[is.na(c)] <- 0

  df <- data.frame(Month = 1:12, no = 0)
  df %>% fill(no)
  df$no <- c

  j <- 1
  for (i in 1:12) {
    if(df$no[i] != 0) {df$no[i] <- b$n[j]
    j <- j + 1
    }
  }

  df1[f + 1, 1] <- list_spec[f + 600]
  df1[f + 1, 2:13] <- df$no
}

write.csv(df1, "Occurrence_Numbers.csv")



for (m in 1:12) {
  if (df[1, m + 1] != NA) { df[1, m + 1] <- b[m]
}


no <- 1:12
no[1:12] <- 0

for (i in 1:510) {
    df[i,1] <- list_spec[i + 600]
    for (m in 1:12) {
      df[i, m + 1] <- 
    }
    df[i, ]

}

# create the list of species which were not modeled
list_sp <- NULL
for (i in 1:length(list_spec)) {
  x <- substr(list_spec[i], 1, 1)
  if (x == "_") {list_sp[i] <- list_spec[i]}
}

