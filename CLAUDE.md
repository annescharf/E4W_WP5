#Aim
- focus on one pixel of a wetland (we will select 3 or 4 specific places). Our starting point is that this pixel has a monofocal detection of WNV. Birds of the community of this pixel get infected and can spread the virus into the surroundings. At some point it will hit with probability X a urban area.
- we want to describe the probability of virus arriving in the surrounding pixels, and how this evolves over several days (length depending on species and viremic response)
- we only include species for which we have data for kernels, HSM, abundance and viremic response
- we first show the process for selected species that differ in movement and roost fidelity, and than we show what happens if we include the entire community.
- the kernels will be implemented as a convolution
- scripts should be written in the spillover/scripts folder
- the folder structure is described in README.md; all scripts run from the top folder (E4W/)

# Shared record — read this before editing anything
Two people work on this model, each with their own Claude Code session, and
neither session sees the other's conversation. The repository is the shared
memory: **`collaboration/working_together.md` says how it works and what an
assistant must do** (`collaboration/README.md` is the one-page version). The
short form:
- Read `collaboration/decision_log.md` and `spillover/docs/open_questions.md`
  at the start of a session, before the first edit. The other side may have
  decided something that makes your plan wrong.
- `spillover/docs/answered_questions.md` is the other half of that file: what
  **is** settled, one row each, with who answered it and when. A numbered
  question lives in exactly one of the two — **if it is not in
  `open_questions.md`, look there before concluding it was never asked.**
  Read it when a number is quoted at you, or before reopening anything.
- Write every decision into `collaboration/decision_log.md` in the session it is
  made, with
  the date and who decided — including decisions against something, and
  defaults you chose yourself because nobody said otherwise (mark those).
- An assumption that rests on an open question goes into that question's row as
  "what the code does meanwhile", and into the code as a comment.
- Keep `spillover/scripts/README.md` true in the same edit that changes a
  script's inputs, outputs or numbering.
- Nothing is deleted from the record: a reversed decision gets a new entry, and
  an answered question keeps its number and its full text and **moves** from
  `open_questions.md` to `answered_questions.md` (changed 2026-12-28 — it used
  to stay put with a ✅, until the settled rows were two thirds of the file).
  Never shorten a row, and if the answer leaves a residue, put that under
  "Loose ends" at the end of `open_questions.md`.

#Resources
- hsm/ folder for all related to the habitat suitability modeling. Scripts have mostly run on a HPC, when you need specific files or folders, name them exactly so I can download them from the HPC into the hsm/ folder
- a default spillover run reads NOTHING from hsm/: the suitability maps and Europe.gpkg live in spillover/data/hsm_maps/ and spillover/data/europe/, and the 1 km grid comes from spillover/data/grid_template_1km.tif (grid_template()), so only spillover/ has to go to Globus (2026-12-21). The Esri land-cover classes stay in hsm/data/env/ and are read by NOTHING in the rebuilt chain: the comparison options that used them (wet_source/urban_source = "esri") were not rebuilt, and 00_settings.R lists them among the settings deliberately left out. Settlement comes from GHS-SMOD alone (01 downloads it)
- spillover/local/kernels_test contains just data for two species, this is how it will look for all species and scripts can be based on this
- spillover/data/kernels contains the kernel data for all species (191): same Studies/{Genus_species}/7_migration and 9_distance_fits folders as spillover/local/kernels_test, but as CSV (3_active_moves_cleaned.csv, 9_distance_fits_parameters.csv, 9_distance_fits_loo_comparison.csv) instead of the stan .rds files
- spillover/data/abundance, contains weekly abundances for many species. All_Species_Merged.xlsx in it holds the WNV prevalence per species; its AUC_above_PFU6 competence column is NOT read any more (see the next line)
- spillover/data/estimated_WNV_infection_parameters contains the estimated WNV infection parameters for 1597 bird species (WNV_uncalibrated_T6_dispersal_parameters.xlsx: probability of exceeding the 6 log10 PFU/mL viraemia threshold P, latent period L, infectious duration D, AUC excess, and mean infectious intensity I) plus details_table.txt, which explains the columns and prescribes the daily epidemiological weight W(s,d) = P(s) x I(s) x f(s,d). That txt is the instruction script 03 follows, and host competence is the P x I in it. The MAPS of 06-10 colour a probability and so leave I out: p_d x P x f, the chance the bird is in that cell on that day and is infectious then (2026-12-28, decision log). The P x I x f surfaces are still written beside them. The curves are imputed and UNCALIBRATED: the ordering of species is usable, the absolute level is not (delivered 2026-12-22)
- the full list of input folders, with sizes, origins and which script reads each, is spillover/data/README.md

#Details for the spillover/local/kernels_test folder
Folder structure:
1. Folder Studies - contains data divided by species; within species folder there are:
- 7_migration contains the data.tables with raw daily distances obtained from the tracking data and used to fit kernels; column sl_ indicates maximum daily distance, and column sl_median is the median daily distance; migration_nsd is whether the step is classified as migratory or not. 
- 9_distance_fits is where is all the fit information. Fits are done for both maximum and median distance and with and without migratory filter. If the file name has nsd_TRUE it means NSD-GAM filter was applied, and FALSE are the fits without migratory filter. sl_fit indicates maximum daily distance fits, while sl_median_fit indicates median fits. 
2. Folder Scripts - contains small script for you and the one needed to get fit predictions
3. Files summarizing stan fits and parameters

It is important to run the code snippet from Data_transfer_Anne.R that changes the relative paths in the stan fits list - you need to do this in order to access the stan outputs from your PC. Below that, you will find a copy of the code for plotting density kernels - I hope this is clear enough to indicate how to access the raw and predicted data and navigate through the stan outputs, depending on what you need.


# Working rules for AI-assisted work in this folder
Applies to every project beneath it; a project's own CLAUDE.md wins where they disagree.


# Does and donts
Never commit or push to any git repository. Only do this if I tell you so explicitly


## How code should be written
- Authors are listed alphabetically by last name.
- Prefer `move2` / `move2utils` over the legacy `move` package.
- Name arguments explicitly rather than relying on position.
- if the script should rather be run on a HPC ask first before implementing it

## Working with the person
- Reading, inspecting and read-only `git` need no permission.
- Editing files, `git add`, `git commit`, `git push` are proposed first and applied after approval.
- Never force-push.

## Credentials
The only two here are the assistant's own login and the git key made for this account.
Credentialled downloads happen in the human's account; the assistant works on the local copy.

