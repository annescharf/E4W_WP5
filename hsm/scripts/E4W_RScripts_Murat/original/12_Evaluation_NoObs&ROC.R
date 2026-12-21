### Eu4Warning
### Modeling for Europe
### Evaluation of model evaluation data

# Observation data

setwd("C:/Users/mbiricik/Documents/E4W/Data/Obs/GBIF raw data - Eu/Done")


# Number of species occurrences in every month


OccNumb <- read.csv("C:/Users/mbiricik/Documents/E4W/OccNumb.csv")

OccNumb$roc <- list_Ens[["ROC"]]

plot(OccNumb$obs, OccNumb$roc)

OccNumb$category <- cut(OccNumb$obs, seq(10, 2500, by = 20))

sd(OccNumb$category)
plot(OccNumb$category, OccNumb$roc, outline = FALSE)

################################################################################


# create temporary empty data frames
df_temp1 <- readRDS(list_files[1])
df_temp1 <- df_temp1[-c(1:3), ]
#df_TSS_Ens <- df_temp1
df_ROC_Ens <- df_temp1
#df_KAPPA_Ens <- df_temp1}

#---------------------------------------------

for (i in 1:length(list_files)) {
  df_temp2 <- readRDS(list_files[i])

  #df_TSS_Ens <- rbind(df_TSS_Ens, subset(df_temp2, metric.eval == "TSS"))
  df_ROC_Ens <- rbind(df_ROC_Ens, subset(df_temp2, metric.eval == "ROC"))
  #df_KAPPA_Ens <- rbind(df_KAPPA_Ens, subset(df_temp2, metric.eval == "KAPPA"))
}

list_Ens <- list(#"TSS"   = df_TSS_Ens$evaluation,
                 "ROC"   = df_ROC_Ens$evaluation)
                 #"KAPPA" = df_KAPPA_Ens$evaluation)



#-------------------------------------------------------------------------------
