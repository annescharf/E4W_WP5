### Eu4Warning
### Modeling for Europe
### Selection & saving model evaluation data:
  # * Coordinates of occurrences used for modeling
  # * Evaluation of all single models created
  # * Single models kept for ensemble models
  # * Evaluation of ensemble models


library(biomod2)

# working directory
setwd("F:/GISData/E4W/Output_Eu_Evaluation")

# make a list of folders
(list.of.folders <- list.files("F:/GISData/E4W/Output_Eu_C"))

# remove non-modeling folder name
(list.of.folders <- list.of.folders[-767])

# create empty data frames & variables
{
occ_coordinates <- setNames(data.frame(matrix(ncol = 3, nrow = 0)), 
                            c("model", "X", "Y"))
models_evaluation <- setNames(data.frame(matrix(ncol = 12, nrow = 0)), 
                              c("model", "full.name", "PA", "run", "algo", "metric.eval",
                                "cutoff", "sensitivity", "specificity", "calibration",
                                "validation", "evaluation"))
em_models_evaluation <- setNames(data.frame(matrix(ncol = 14, nrow = 0)), 
                                 c("model", "full.name", "merged.by.PA", "merged.by.run",
                                   "merged.by.algo", "filtered.by", "algo", "metric.eval",
                                   "cutoff", "sensitivity", "specificity", "calibration",
                                   "validation", "evaluation"))
em_models_kept <- NULL
}

# collect evaluation data

for (i in 1:length(list.of.folders)) {

  # coordinates of occurrences used for modeling
  load(paste0("F:/GISData/E4W/Output_Eu_C/", list.of.folders[i], "/.BIOMOD_DATA/AllModels/formated.input.data"))
  df <- data.frame(model = list.of.folders[i], X = objValue@coord[["X"]], Y = objValue@coord[["Y"]])
  occ_coordinates <- rbind(occ_coordinates, df)
  
  # single models evaluation
  load(paste0("F:/GISData/E4W/Output_Eu_C/", list.of.folders[i], "/.BIOMOD_DATA/AllModels/models.evaluation"))
  df <- data.frame(model = list.of.folders[i], objValue)
  models_evaluation <- rbind(models_evaluation, df)

  # ensemble models evaluation
  load(paste0("F:/GISData/E4W/Output_Eu_C/", list.of.folders[i], "/.BIOMOD_DATA/AllModels/ensemble.models/models.evaluation"))
  df <- data.frame(model = list.of.folders[i], objValue)
  em_models_evaluation <- rbind(em_models_evaluation, df)

  # single models kept for building ensemble models
  sp <- list.of.folders[i]
  j  <- regexpr("_", list.of.folders[i])
  sp <- strtrim(sp, j - 1)
  load(paste0("F:/GISData/E4W/Output_Eu_C/", list.of.folders[i], "/", sp, ".AllModels.ensemble.models.out"))
  em_kept <- eval(parse(text = paste0(sp, ".AllModels.ensemble.models.out@em.models_kept")))
  # add to the list of all models kept 
  em_models_kept <- append(em_models_kept, paste(list.of.folders[i], em_kept))
  
}

# save data to be kept
{
# avoiding to overwrite any already existing data file
if(!"occ_coordinates.rds" %in% dir()) saveRDS(occ_coordinates, "occ_coordinates.rds")
if(!"models_evaluation.rds" %in% dir()) saveRDS(models_evaluation, "models_evaluation.rds")
if(!"em_models_evaluation.rds" %in% dir()) saveRDS(em_models_evaluation, "em_models_evaluation.rds")
if(!"em_models_kept.rds" %in% dir()) saveRDS(em_models_kept, "em_models_kept.rds")
}

# check
(occ_coord      <- readRDS("occ_coordinates.rds"))
(models_eval    <- readRDS("models_evaluation.rds"))
(em_models_eval <- readRDS("em_models_evaluation.rds"))
(em_models_k    <- readRDS("em_models_kept.rds"))


################################################################################
