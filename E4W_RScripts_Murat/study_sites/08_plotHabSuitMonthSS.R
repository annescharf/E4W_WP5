# Eu4Warning

# Plotting habitat suitability in the study areas during the months of 2022

#-------------------------------------------------------------------------------

library(raster)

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

# edit paths
{
path1 <- paste0("F:/GISData/E4W/Output/", SS1, "_2022")
path2 <- paste0("F:/GISData/E4W/Output/", SS2, "_2022")
path3 <- paste0("F:/GISData/E4W/Output/", SS3, "_2022")
path4 <- paste0("F:/GISData/E4W/Output/", SS4, "_2022")
}

# list rasters
{
list_rast1 <- list.files(path1)
list_rast2 <- list.files(path2)
list_rast3 <- list.files(path3)
list_rast4 <- list.files(path4)
}

#---------------------------------

# calculating values

list_sp1 <- unlist(strsplit(list_rast1, "_"))
df1 <- data.frame(split(list_sp1, c(1:3)))
df1$sp <- paste0(df1$X1, "_", df1$X2)
df1$month <- as.numeric(strsplit(df1$X3, ".tif"))
df1 <- subset(df1, select = c(sp, month))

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

