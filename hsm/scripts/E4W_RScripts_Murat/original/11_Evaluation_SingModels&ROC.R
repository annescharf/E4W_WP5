### Eu4Warning
### Modeling for Europe
### Evaluation of model evaluation data

# set working directory (the folder where the evaluation data is stored)
setwd("F:/GISData/E4W/Output_Eu")

#-------------------------------------------------------------------------------

# Single Models Evaluation

# list of Models Evaluation data
list_files <- list.files(getwd(), "_ModelsEval_")

# create temporary empty data frames
{ df_temp1 <- readRDS(list_files[1])
df_temp1 <- df_temp1[-c(1:165), ]
df_TSS_GAM <- df_temp1
df_TSS_GBM <- df_temp1
df_TSS_GLM <- df_temp1
df_TSS_MAXENT <- df_temp1
df_TSS_RF <- df_temp1
df_ROC_GAM <- df_temp1
df_ROC_GBM <- df_temp1
df_ROC_GLM <- df_temp1
df_ROC_MAXENT <- df_temp1
df_ROC_RF <- df_temp1
df_KAPPA_GAM <- df_temp1
df_KAPPA_GBM <- df_temp1
df_KAPPA_GLM <- df_temp1
df_KAPPA_MAXENT <- df_temp1
df_KAPPA_RF <- df_temp1}

#---------------------------------------------

# TSS

for (i in 1:length(list_files)) {
  df_temp2 <- readRDS(list_files[i])

  df_TSS_GAM <- rbind(df_TSS_GAM, subset(df_temp2, c(algo == "GAM" & metric.eval == "TSS")))
  df_TSS_GBM <- rbind(df_TSS_GBM, subset(df_temp2, c(algo == "GBM" & metric.eval == "TSS")))
  df_TSS_GLM <- rbind(df_TSS_GLM, subset(df_temp2, c(algo == "GLM" & metric.eval == "TSS")))
  df_TSS_MAXENT <- rbind(df_TSS_MAXENT, subset(df_temp2, c(algo == "MAXENT" & metric.eval == "TSS")))
  df_TSS_RF <- rbind(df_TSS_RF, subset(df_temp2, c(algo == "RF" & metric.eval == "TSS")))

}

list_TSS <- list("GAM"    = df_TSS_GAM$evaluation,
                 "GBM"    = df_TSS_GBM$evaluation,
                 "GLM"    = df_TSS_GLM$evaluation,
                 "MAXENT" = df_TSS_MAXENT$evaluation,
                 "RF"     = df_TSS_RF$evaluation)

boxplot(list_TSS, main = "TSS", ylim = c(0, 1))
boxplot(list_TSS, main = "TSS", ylim = c(0, 1), outline = FALSE)

# average & standard deviation
if (FALSE) {
mean(list_TSS[["GAM"]])
sd(list_TSS[["GAM"]])
mean(list_TSS[["GBM"]])
sd(list_TSS[["GBM"]])
mean(list_TSS[["GLM"]])
sd(list_TSS[["GLM"]])
mean(list_TSS[["MAXENT"]])
sd(list_TSS[["MAXENT"]])
mean(list_TSS[["RF"]])
sd(list_TSS[["RF"]])
}

#---------------------------------------------

# ROC

for (i in 1:length(list_files)) {
  df_temp2 <- readRDS(list_files[i])

  df_ROC_GAM <- rbind(df_ROC_GAM, subset(df_temp2, c(algo == "GAM" & metric.eval == "ROC")))
  df_ROC_GBM <- rbind(df_ROC_GBM, subset(df_temp2, c(algo == "GBM" & metric.eval == "ROC")))
  df_ROC_GLM <- rbind(df_ROC_GLM, subset(df_temp2, c(algo == "GLM" & metric.eval == "ROC")))
  df_ROC_MAXENT <- rbind(df_ROC_MAXENT, subset(df_temp2, c(algo == "MAXENT" & metric.eval == "ROC")))
  df_ROC_RF <- rbind(df_ROC_RF, subset(df_temp2, c(algo == "RF" & metric.eval == "ROC")))

}

list_ROC <- list("GAM"    = df_ROC_GAM$evaluation,
                 "GBM"    = df_ROC_GBM$evaluation,
                 "GLM"    = df_ROC_GLM$evaluation,
                 "MAXENT" = df_ROC_MAXENT$evaluation,
                 "RF"     = df_ROC_RF$evaluation)

boxplot(list_ROC, main = "ROC", ylim = c(0, 1))
boxplot(list_ROC, main = "ROC", ylim = c(0, 1), outline = FALSE)

# average & standard deviation
if (FALSE) {
mean(list_ROC[["GAM"]])
sd(list_ROC[["GAM"]])
mean(list_ROC[["GBM"]])
sd(list_ROC[["GBM"]])
mean(list_ROC[["GLM"]])
sd(list_ROC[["GLM"]])
mean(list_ROC[["MAXENT"]])
sd(list_ROC[["MAXENT"]])
mean(list_ROC[["RF"]])
sd(list_ROC[["RF"]])
}
#---------------------------------------------

# KAPPA

for (i in 1:length(list_files)) {
  df_temp2 <- readRDS(list_files[i])

  df_KAPPA_GAM <- rbind(df_KAPPA_GAM, subset(df_temp2, c(algo == "GAM" & metric.eval == "KAPPA")))
  df_KAPPA_GBM <- rbind(df_KAPPA_GBM, subset(df_temp2, c(algo == "GBM" & metric.eval == "KAPPA")))
  df_KAPPA_GLM <- rbind(df_KAPPA_GLM, subset(df_temp2, c(algo == "GLM" & metric.eval == "KAPPA")))
  df_KAPPA_MAXENT <- rbind(df_KAPPA_MAXENT, subset(df_temp2, c(algo == "MAXENT" & metric.eval == "KAPPA")))
  df_KAPPA_RF <- rbind(df_KAPPA_RF, subset(df_temp2, c(algo == "RF" & metric.eval == "KAPPA")))

}

list_KAPPA <- list("GAM"    = df_KAPPA_GAM$evaluation,
                 "GBM"    = df_KAPPA_GBM$evaluation,
                 "GLM"    = df_KAPPA_GLM$evaluation,
                 "MAXENT" = df_KAPPA_MAXENT$evaluation,
                 "RF"     = df_KAPPA_RF$evaluation)


boxplot(list_KAPPA, main = "KAPPA", ylim = c(0, 1))
boxplot(list_KAPPA, main = "KAPPA", ylim = c(0, 1), outline = FALSE)


# average & standard deviation
if (FALSE) {
mean(list_KAPPA[["GAM"]])
sd(list_KAPPA[["GAM"]])
mean(list_KAPPA[["GBM"]])
sd(list_KAPPA[["GBM"]])
mean(list_KAPPA[["GLM"]])
sd(list_KAPPA[["GLM"]])
mean(list_KAPPA[["MAXENT"]])
sd(list_KAPPA[["MAXENT"]])
mean(list_KAPPA[["RF"]])
sd(list_KAPPA[["RF"]])
}
#-------------------------------------------------------------------------------

# Ensemble Models Evaluation

# list of Models Evaluation data
list_files <- list.files(getwd(), "_EnsModEval_")

# create temporary empty data frames
{ df_temp1 <- readRDS(list_files[1])
df_temp1 <- df_temp1[-c(1:3), ]
df_TSS_Ens <- df_temp1
df_ROC_Ens <- df_temp1
df_KAPPA_Ens <- df_temp1}

#---------------------------------------------

for (i in 1:length(list_files)) {
  df_temp2 <- readRDS(list_files[i])

  df_TSS_Ens <- rbind(df_TSS_Ens, subset(df_temp2, metric.eval == "TSS"))
  df_ROC_Ens <- rbind(df_ROC_Ens, subset(df_temp2, metric.eval == "ROC"))
  df_KAPPA_Ens <- rbind(df_KAPPA_Ens, subset(df_temp2, metric.eval == "KAPPA"))
}

list_Ens <- list("TSS"   = df_TSS_Ens$evaluation,
                 "ROC"   = df_ROC_Ens$evaluation,
                 "KAPPA" = df_KAPPA_Ens$evaluation)


boxplot(list_Ens, main = "Ensemble Models", ylim = c(0, 1))
boxplot(list_Ens, main = "Ensemble Models", ylim = c(0, 1), outline = FALSE)

# average & standard deviation
if (FALSE) {
mean(list_Ens[["TSS"]])
sd(list_Ens[["TSS"]])
mean(list_Ens[["ROC"]])
sd(list_Ens[["ROC"]])
mean(list_Ens[["KAPPA"]])
sd(list_Ens[["KAPPA"]])
}

#-------------------------------------------------------------------------------

# Single Models Kept for Ensemble Model

# list of Models Evaluation data
list_files <- list.files(getwd(), "_EnsModKept_")

# create an empty vector
EnsModKept <- NULL

#---------------------------------------------

# accumulation of data

for (i in 1:length(list_files)) {
  df_temp <- readRDS(list_files[i])
  EnsModKept <- append(EnsModKept, df_temp)
}

# data manipulation
EnsModKept <- strsplit(EnsModKept, "_")
models <- 1:length(EnsModKept)
for (i in 1:length(EnsModKept)) {
  models[i] <- EnsModKept[[i]][4]
}

# count and proportion models
{
no_GAM    <- sum(models == "GAM")
no_GBM    <- sum(models == "GBM")
no_GLM    <- sum(models == "GLM")
no_MAXENT <- sum(models == "MAXENT")
no_RF     <- sum(models == "RF")
no_total  <- length(models)
pr_GAM    <- round(no_GAM /no_total, 3)
pr_GBM    <- round(no_GBM /no_total, 3)
pr_GLM    <- round(no_GLM /no_total, 3)
pr_MAXENT <- round(no_MAXENT /no_total, 3)
pr_RF     <- round(no_RF /no_total, 3)
}

# visualization
pie(c(pr_GAM, pr_GBM, pr_GLM, pr_MAXENT, pr_RF),
      labels = c("GAM", "GBM", "GLM", "MAXENT", "RF"))

################################################################################