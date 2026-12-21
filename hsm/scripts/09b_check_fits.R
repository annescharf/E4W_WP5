### E4Warning
### Habitat suitability of European birds by month
### 09b - Status of the model fitting (09): which species x months are done or failed
### Authors: Anne K Scharf
###
### Summary:
###   Lists every species x month that 09 should model (model_months() in funcs.R, the
###   same list as 09) with its status, so that the 09 job logs do not have to be read:
###     ok            evaluation file with status "ok" (model made)
###     no model      evaluation file with the reason why no model could be made
###                   (e.g. too few presences, no algorithm reached mod_ens_min)
###     error         the fit stopped with an error (message from the last line of
###                   dir_models/<species>/m<MM>_log.txt)
###     killed or     the log has no result line: the R process was killed (time limit
###     running       of the job, or out of memory) — or the job is still running
###     not started   no log yet (slice not run yet, or its job ended before this month)
###   For error / killed or running / not started it also gives the slice (array task) of 09, so
###   that only those slices need to be resubmitted (months done are skipped).
###
###   Exclusion table: species whose months are all finished, none of them with a model
###   ("no model" only), are set to exclusion = TRUE with reason "no month with a model
###   (09)" in excl_file (data/species_exclusion.rds), so that 10a, 10b and 11 skip
###   them. A species excluded this way that has a model in a later run is set back
###   to exclusion = FALSE. Species with months not finished (error, killed, not
###   started) are not changed, so 09b can be run while 09 is still running.
###
###   Output: e4w/results/fit_status.csv (one row per species x month: species, month,
###   number of records, slice, status, detail) and e4w/results/fit_status.txt (counts,
###   the reasons for "no model", all errors, the sbatch command to resubmit). The
###   summary is also printed.
###
###   n_tasks (argument, default 16) must be the N_TASKS of 09_fit_models.slrm.
###
### HPC: No SLURM job needed — runs in about a minute on the login node, from the parent
###   of e4w/ (reads the small evaluation and log files only):
###     apptainer exec geospatial_latest_updated.sif Rscript e4w/scripts/09b_check_fits.R 16
###   Locally: Rscript hsm/scripts/09b_check_fits.R 16

# HPC jobs run from the parent of e4w/, local runs from the project folder
if (file.exists("e4w/scripts/00_config_hpc.R")) {
  source("e4w/scripts/00_config_hpc.R")
} else {
  source("hsm/scripts/00_config.R")
}

message("=== 09b_check_fits.R ===")

args    <- commandArgs(trailingOnly = TRUE)
n_tasks <- if (length(args) >= 1) suppressWarnings(as.integer(args[1])) else 16L
if (is.na(n_tasks) || n_tasks < 1)
  stop("n_tasks must be a whole number >= 1 (the N_TASKS of 09_fit_models.slrm), not '", args[1], "'.")

presence_months <- if (file.exists(presence_months_file)) readRDS(presence_months_file) else NULL

files <- list.files(path = dir_occ_annot, pattern = "\\.rds$")
# as in 09: the species excluded by an earlier 09b stay in (same slices, and they can
# be set back if they get a model)
files <- drop_excluded(files = files, keep_reason = reason_no_model)

todo       <- model_months(files = files, presence_months = presence_months)
todo$slice <- (seq_len(nrow(todo)) - 1) %% n_tasks + 1

#-------------------------------------------------------------------------------

# Status of each species x month

last_line <- function (file) {
  l <- readLines(con = file, warn = FALSE)
  l <- l[nzchar(trimws(l))]
  if (length(l) == 0) "" else l[length(l)]
}

status <- vapply(X = seq_len(nrow(todo)), FUN.VALUE = character(2), FUN = function(k) {

  if (file.exists(todo$eval_file[k])) {
    ev <- readRDS(todo$eval_file[k])
    if (identical(ev$status, "ok")) return(c("ok", paste(ev$algos_used, collapse = ", ")))
    return(c("no model", ev$status))
  }

  if (!file.exists(todo$log_file[k])) return(c("not started", ""))

  line <- last_line(todo$log_file[k])
  if (startsWith(line, "RESULT: ERROR:")) return(c("error", sub(pattern = "^RESULT: ERROR: *", replacement = "", x = line)))
  if (startsWith(line, "RESULT: "))       return(c("error", sub(pattern = "^RESULT: *", replacement = "", x = line)))
  return(c("killed or running", paste("last log line:", substr(line, 1, 200))))
})

todo$status <- status[1, ]
todo$detail <- status[2, ]

out <- todo[, c("species", "month", "n", "slice", "status", "detail")]
names(out)[names(out) == "n"] <- "n_records"

dir_out <- dirname(dir_eval)
write.csv(x = out, file = file.path(dir_out, "fit_status.csv"), row.names = FALSE)

#-------------------------------------------------------------------------------

# Exclusion table: species without a model in any month

done_sp  <- tapply(X = out$status %in% c("ok", "no model"), INDEX = out$species, FUN = all)
model_sp <- tapply(X = out$status == "ok",                  INDEX = out$species, FUN = any)
no_model <- names(done_sp)[done_sp & !model_sp]
has_mod  <- names(model_sp)[model_sp]

excl     <- readRDS(excl_file)
to_excl  <- excl$species %in% no_model & !excl$exclusion
to_back  <- excl$species %in% has_mod  & excl$reason %in% reason_no_model
excl$exclusion[to_excl] <- TRUE
excl$reason[to_excl]    <- reason_no_model
excl$exclusion[to_back] <- FALSE
excl$reason[to_back]    <- NA_character_

if (any(to_excl | to_back)) {
  tmp_file <- paste0(excl_file, ".part")   # a broken write leaves the old table
  saveRDS(object = excl, file = tmp_file)
  file.rename(from = tmp_file, to = excl_file)
}

n_excl_09 <- sum(excl$reason %in% reason_no_model)

#-------------------------------------------------------------------------------

# Summary

lvl <- c("ok", "no model", "error", "killed or running", "not started")
txt <- c(paste0("09 model fitting — status on ", format(Sys.time(), "%Y-%m-%d %H:%M")),
         paste0(nrow(out), " species x months (", length(unique(out$species)), " species), ",
                n_tasks, " slices"),
         "",
         sprintf("  %-17s %5d", lvl, as.integer(table(factor(out$status, levels = lvl)))),
         "",
         paste0("Species without a model in any month: ", n_excl_09, " excluded in ", excl_file,
                " (reason '", reason_no_model, "'; ", sum(to_excl), " new, ",
                sum(to_back), " set back to included in this run)"),
         if (n_excl_09 > 0) paste0("  ", paste(sort(excl$species[excl$reason %in% reason_no_model]),
                                             collapse = ", ")),
         if (sum(to_excl | to_back) > 0) "  -> rerun 10a, 10b (and 11) so they use the updated table")

nm <- out[out$status == "no model", ]
if (nrow(nm) > 0)
  txt <- c(txt, "", "Reasons for 'no model':",
           sprintf("  %5d  %s", as.integer(sort(table(nm$detail), decreasing = TRUE)),
                   names(sort(table(nm$detail), decreasing = TRUE))))

err <- out[out$status %in% c("error", "killed or running"), ]
if (nrow(err) > 0)
  txt <- c(txt, "", "Errors, and processes killed or still running (species, month, slice: message):",
           sprintf("  %s, %d, slice %d: %s — %s", err$species, err$month, err$slice, err$status, err$detail))

redo <- sort(unique(out$slice[out$status %in% c("error", "killed or running", "not started")]))
txt <- c(txt, "",
         if (length(redo) == 0) "All species x months done (ok or no model)." else
           c(paste0("Slices with months not done: ", paste(redo, collapse = ",")),
             "If their jobs are no longer running, resubmit them (months done are skipped):",
             paste0("  sbatch --array=", paste(redo, collapse = ","), " e4w/scripts/09_fit_models.slrm"),
             "Errors repeat on resubmission unless their cause is fixed (see the m<MM>_log.txt",
             "of the species in the models folder)."),
         "",
         paste0("Table of all species x months: ", file.path(dir_out, "fit_status.csv")))

writeLines(text = txt, con = file.path(dir_out, "fit_status.txt"))
message(paste(txt, collapse = "\n"))
message("Written: ", file.path(dir_out, "fit_status.txt"))

################################################################################
