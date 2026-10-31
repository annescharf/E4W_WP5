# Improvements for the next run

Changes noted while the current run was going on, to apply after all scripts have run.
(Done already: 09 deletes the old evaluation file at the start of each month, 2026-10-28.)

## 09_fit_models.R

- **Yearly rerun:** with `overwrite = FALSE`, 09 skips every month whose evaluation file
  exists, i.e. all months of the previous year. For a new year, run with
  `overwrite = TRUE` or move the old `results/models` and `results/evaluation` away first.

- **Number of test presences:** save the number of presences in the test blocks
  (`sum(dat$pa[test] == 1)`) in the evaluation file. 12 rates the reliability of the
  test metrics ("few data") with all presences of the month instead, as this number is
  missing in the 2026 run.

## 00_config.R / 00_config_hpc.R

- **Yearly rerun:** the years are set by hand since 2026-10-29 (`year_running <- 2026L`;
  `year_last_complete` and `years_window` follow from it). Set `year_running` to the
  new year in **both** configs before starting the new run. A run that goes past
  1 January keeps its years; every script prints a note when `year_running` is not
  the current year.

## 10c / 11

- The range buffer is `mask_buffer_km` (200 km since 2026-10-29, before 500 km; reasons in `decisions/range_buffer_choice.md`). After
  changing it, rerun 10c (it redoes the masks made with another buffer); 11a–11c stop
  until the masks match. Maps made with the old buffer are not redone automatically:
  delete them (or run 11 with `overwrite = TRUE`).
