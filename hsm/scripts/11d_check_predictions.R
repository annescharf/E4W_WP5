### E4Warning
### Habitat suitability of European birds by month
### 11d - Status of the predictions (11a, 11b, 11c): which maps are done or failed
### Authors: Anne K Scharf
###
### Summary:
###   Lists every species x month of 11a (avg), 11b (last complete year) and 11c
###   (running year) — the same list and slices as these scripts — with its status, so
###   that the job logs do not have to be read:
###     done          map on disk
###     no model      no m<MM>_model.rds from 09 (nothing to predict)
###     no layers yet 08 has not made the layers of this month yet (running year), or a
###                   variable of the model is missing ("RESULT: no layers" in the log);
###                   made when the script is run again after 08 has added them
###     error         the prediction stopped with an error (message from the last line
###                   of dir_maps/logs/<set>/<species>_m<MM>_log.txt)
###     killed or     the log has no result line: the R process was killed (time limit
###     running       of the job, or out of memory) — or the job is still running
###     not started   no log yet (slice not run yet, or its job ended before this month)
###   For error / killed or running / not started it gives, per set, the slices (array
###   tasks) of 11a / 11b / 11c to resubmit (maps already made are skipped).
###
###   Output: e4w/results/predict_status.csv (one row per set x species x month: set,
###   species, month, slice, status, detail) and e4w/results/predict_status.txt (counts
###   per set, errors, the sbatch commands to resubmit, the temporary folders left in
###   dir_maps/tmp by killed processes and how to delete them). The summary is also
###   printed.
###
###   n_tasks (argument, default 32) must be the N_TASKS of the 11a/11b/11c .slrm files.
###
### HPC: No SLURM job needed — runs in about a minute on the login node, from the parent
###   of e4w/ (reads the small log files and lists the maps):
###     apptainer exec geospatial_latest_updated.sif Rscript e4w/scripts/11d_check_predictions.R 32
###   Locally: Rscript hsm/scripts/11d_check_predictions.R 32

# HPC jobs run from the parent of e4w/, local runs from the project folder
if (file.exists("e4w/scripts/00_config_hpc.R")) {
  source("e4w/scripts/00_config_hpc.R")
} else {
  source("hsm/scripts/00_config.R")
}

message("=== 11d_check_predictions.R ===")

args    <- commandArgs(trailingOnly = TRUE)
n_tasks <- if (length(args) >= 1) suppressWarnings(as.integer(args[1])) else 32L
if (is.na(n_tasks) || n_tasks < 1)
  stop("n_tasks must be a whole number >= 1 (the N_TASKS of the 11a/11b/11c .slrm files), not '", args[1], "'.")

presence_months <- if (file.exists(presence_months_file)) readRDS(presence_months_file) else NULL

# the same list and slices as 11a/11b/11c (and 09)
files <- list.files(path = dir_occ_annot, pattern = "\\.rds$")
files <- drop_excluded(files = files, keep_reason = reason_no_model)

todo       <- model_months(files = files, presence_months = presence_months)
todo$slice <- (seq_len(nrow(todo)) - 1) %% n_tasks + 1
model_file <- file.path(dir_models, sp_file(todo$species), sprintf("m%02d_model.rds", todo$month))

# the three sets and the script that makes each
sets <- data.frame(set    = c("avg", as.character(year_last_complete), as.character(year_running)),
                   script = c("11a_predict_avg", "11b_predict_year_last", "11c_predict_year_running"),
                   stringsAsFactors = FALSE)

#-------------------------------------------------------------------------------

# Status of each set x species x month

last_line <- function (file) {
  l <- readLines(con = file, warn = FALSE)
  l <- l[nzchar(trimws(l))]
  if (length(l) == 0) "" else l[length(l)]
}

out <- do.call(rbind, lapply(X = seq_len(nrow(sets)), FUN = function(i) {

  set        <- sets$set[i]
  map_file   <- file.path(dir_maps, set, sprintf("%s_%02d.tif", sp_file(todo$species), todo$month))
  log_file   <- file.path(dir_maps, "logs", set, sprintf("%s_m%02d_log.txt", sp_file(todo$species), todo$month))
  has_layers <- set_month_has_layers(set = set, month = todo$month)

  status <- vapply(X = seq_len(nrow(todo)), FUN.VALUE = character(2), FUN = function(k) {

    if (file.exists(map_file[k]))      return(c("done", ""))
    if (!file.exists(model_file[k]))   return(c("no model", ""))
    if (!has_layers[k])                return(c("no layers yet", "no prediction layers of this month (08)"))
    if (!file.exists(log_file[k]))     return(c("not started", ""))

    line <- last_line(log_file[k])
    if (startsWith(line, "RESULT: no layers")) return(c("no layers yet", sub(pattern = "^RESULT: no layers: *", replacement = "", x = line)))
    if (startsWith(line, "RESULT: ERROR:"))    return(c("error", sub(pattern = "^RESULT: ERROR: *", replacement = "", x = line)))
    if (startsWith(line, "RESULT: "))          return(c("error", sub(pattern = "^RESULT: *", replacement = "", x = line)))
    return(c("killed or running", paste("last log line:", substr(line, 1, 200))))
  })

  data.frame(set = set, species = todo$species, month = todo$month, slice = todo$slice,
             status = status[1, ], detail = status[2, ], stringsAsFactors = FALSE)
}))

dir_out <- dirname(dir_maps)
write.csv(x = out, file = file.path(dir_out, "predict_status.csv"), row.names = FALSE)

#-------------------------------------------------------------------------------

# Summary

lvl <- c("done", "no model", "no layers yet", "error", "killed or running", "not started")
txt <- c(paste0("11 predictions — status on ", format(Sys.time(), "%Y-%m-%d %H:%M")),
         paste0(nrow(todo), " species x months (", length(unique(todo$species)), " species), ",
                sum(file.exists(model_file)), " with a model, ", n_tasks, " slices per set"))

for (i in seq_len(nrow(sets))) {

  o   <- out[out$set == sets$set[i], ]
  txt <- c(txt, "", paste0("Set ", sets$set[i], " (", sets$script[i], "):"),
           sprintf("  %-17s %5d", lvl, as.integer(table(factor(o$status, levels = lvl)))))

  err <- o[o$status %in% c("error", "killed or running"), ]
  if (nrow(err) > 0)
    txt <- c(txt, "  Errors, and processes killed or still running (species, month, slice: message):",
             sprintf("    %s, %d, slice %d: %s — %s", err$species, err$month, err$slice, err$status, err$detail))

  redo <- sort(unique(o$slice[o$status %in% c("error", "killed or running", "not started")]))
  txt <- c(txt,
           if (length(redo) == 0) "  All species x months with a model and layers done." else
             c(paste0("  Slices with months not done: ", paste(redo, collapse = ",")),
               "  If their jobs are no longer running, resubmit them (maps made are skipped):",
               paste0("    sbatch --array=", paste(redo, collapse = ","), " e4w/scripts/", sets$script[i], ".slrm")),
           if (sum(o$status == "no layers yet") > 0)
             paste0("  'no layers yet': run ", sets$script[i], " again after 08 has made the layers of these months."))
}

# temporary folders: of running processes, or left by killed ones (up to ~1 GB each)
dir_tmp  <- file.path(dir_maps, "tmp")
tmp_dirs <- list.dirs(path = dir_tmp, recursive = FALSE)
if (length(tmp_dirs) > 0) {
  tmp_gb <- sum(file.info(list.files(path = dir_tmp, recursive = TRUE, full.names = TRUE))$size, na.rm = TRUE) / 1024^3
  txt <- c(txt, "",
           sprintf("Temporary folders in %s: %d (%.1f GB), of running processes or left by killed ones.",
                   dir_tmp, length(tmp_dirs), tmp_gb),
           "  When no 11a/11b/11c job is running (check with: squeue -u $USER), delete them with:",
           paste0("    rm -r ", dir_tmp, "/*"))
}

txt <- c(txt, "",
         "Errors repeat on resubmission unless their cause is fixed (see",
         paste0(file.path(dir_maps, "logs"), "/<set>/<species>_m<MM>_log.txt)."),
         paste0("Table of all sets x species x months: ", file.path(dir_out, "predict_status.csv")))

writeLines(text = txt, con = file.path(dir_out, "predict_status.txt"))
message(paste(txt, collapse = "\n"))
message("Written: ", file.path(dir_out, "predict_status.txt"))

################################################################################
