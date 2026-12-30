# Improvements for the next run

Changes noted while the current run was going on, to apply after all scripts have run.
(Done already: 09 deletes the old evaluation file at the start of each month, 2026-10-28.)

**Decision (2026-12-16):** the report uses the results as they are now. For the
scientific publication the whole analysis is rerun with all the improvements listed
here and the open points of `decisions/methods_review_07b_09.md` (tuning of maxnet and
GBM, the `mod_ens_min` Boyce threshold).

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

## 04b / species names

- **Species present under two names.** The 2026 maps hold four species twice, modelled
  from two separate record sets:
  `Microcarbo pygmaeus` / `Microcarbo pygmeus`, `Parus montanus` / `Poecile montanus`,
  `Sylvia cantillans` / `Curruca cantillans`,
  `Sylvia melanocephala` / `Curruca melanocephala`.
  The synonym matching in 04b (2026-10-25) did not catch these pairs. Merge the records
  under one accepted name before 07b/09 in the next run; until then each copy is built
  on part of the data only, and a community sum over species (spillover) counts these
  birds twice. Found on 2026-12-16 while listing the species with maps
  (`../../spillover/docs/hsm_species_list.csv`).

- **Check the species list against an accepted checklist BEFORE modelling, and fit one
  model per species rather than one per name** (2026-12-26). The point above found the
  duplicates by eye, four of them. A full cross-check of the 489 map names against the
  eBird 2024 taxonomy (`../../spillover/data/abundance/eBird_taxonomy_v2024.xlsx`, which
  carries every species with a stable `SPECIES_CODE`, plus the subspecies and forms with
  the parent species in `REPORT_AS`) finds **seven** names that collapse onto a species
  already modelled under another name — the four above and three more:

  | modelled twice as | one species | why |
  |:--|:--|:--|
  | `Microcarbo pygmeus` / `Microcarbo pygmaeus` | *Microcarbo pygmaeus* | spelling |
  | `Parus montanus` / `Poecile montanus` | *Poecile montanus* | genus moved |
  | `Sylvia cantillans` / `Curruca cantillans` | *Curruca cantillans* | genus moved |
  | `Sylvia melanocephala` / `Curruca melanocephala` | *Curruca melanocephala* | genus moved |
  | `Acanthis hornemanni` / `Acanthis flammea` | *Acanthis flammea* | lumped by eBird 2024 |
  | `Anas carolinensis` / `Anas crecca` | *Anas crecca* | subspecies modelled as a species |
  | `Muscicapa tyrrhenica` / `Muscicapa striata` | *Muscicapa striata* | lumped by eBird 2024 |

  The last three are not spelling variants: they are a lump and a subspecies, so merging
  the records is a taxonomic decision and not only a cleanup. Decide each one
  deliberately — but decide it, because today each pair is two models on split records
  and a community sum counts the bird twice.

  Twenty-two further map names are not eBird 2024 names but are the *only* name under
  which that species is modelled, so they produce no duplicate — they only have to be
  translated whenever the maps are joined to anything else (`Aquila pomarina` =
  *Clanga pomarina*, `Ixobrychus minutus` = *Botaurus minutus*, `Bubulcus ibis` =
  *Ardea ibis*, `Charadrius dubius` = *Thinornis dubius*, the remaining `Sylvia` and
  `Porzana` species, and so on). The full list, with how each name was resolved, is
  `../../spillover/results/species_names/species_names_review.csv`.

  **The practical rule for the next run:** resolve every name to an accepted checklist
  (the eBird code, not the name) at the point the species list is built — 04b — and
  model the *code*. Then a name change upstream cannot create a second model, and the
  maps can be joined to the tracking, abundance and viraemia data without a hand-made
  synonym list. The cross-check that produced this note is
  `../../spillover/scripts/00_species_names.R`; it runs in seconds and places every one
  of the 2032 names used by the four spillover data sets.

## 03b_prepare_occurrences.R

- **Is the cap of 2,500 records still needed?** (2026-12-30) `occ_max_prethin = 4000`
  and `occ_max_postthin = 2500` are inherited verbatim from the earlier pipeline
  (`local/OLD/scripts_old/02_OccDataPreparation.R`, which already sampled to 4,000
  before `spThin` and to 2,500 after it). `00_config.R` records them as "computational
  cap, no literature basis", and nothing in the repository says who chose them or on
  what machine they were a limit. They are not harmless: 1,661 of the 4,705 models sit
  at or near the cap, every common and widespread species is truncated to the same
  record count, and those are exactly the species the quality classification demotes
  (median AUC 0.76 above 1,000 presences against 0.92 between 100 and 300, so only a
  third of them are classed good though their median Boyce is 0.99). Before the next
  run, time one species x month at 2,500, 10,000 and uncapped on the HPC, and either
  raise the cap to what the node can carry or keep it with a measured justification in
  the config comment. If it stays, say in the deliverable that the common species are
  modelled on a subsample.

## The whole pipeline

- **Find the assumptions before the rerun, do not wait for them to be found.**
  (2026-12-30) Two were found by accident while the report was being written: the
  months-of-presence table constrains nothing, because it contains no month marked
  absent (491 of 524 species present in all twelve, 33 unmatched, zero FALSE), and
  the suitability-weighted Shannon index divides each species' suitability by the sum
  over species, which is the cross-species comparison the maps are documented as not
  supporting. Both had been in the code for months and neither was written down.
  Before the next run, go through the chain step by step — 02 to 12 and the figure
  scripts — and list for each step what it assumes about the data, what it silently
  falls back on when the data are missing, and whether the fallback was chosen or
  inherited. Keep the list in this folder and check it off against the code, rather
  than against what the scripts' headers say they do. Candidates already known:
  the record caps above, the one static range mask for all twelve months, the
  continental background extent for every species whatever its range, the AUC
  thresholds in the quality classes, and `annot_max_year_gap = 2`.
