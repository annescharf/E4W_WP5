# Packages required by all HPC scripts (03b, 05a-05e, 06-11)
pkgs <- c("terra", "sf", "rstac", "ecmwfr", "appeears",
          "biomod2", "mgcv", "gbm", "maxnet", "randomForest",
          "dplyr", "spThin", "doParallel", "foreach")

missing <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing) == 0) message("All packages available.") else message("Missing: ", paste(missing, collapse = ", "))
