# Aim
create of each bird species habitat suitability models. 
- the models are based on the last 10 years (complete years) of bird observation data
- each bird observation point should be annotated with the environmental layer closest in time
- predictions are made for:
	- an average month (eg prediction for an average january), for each month
	- for each month of the most current complete year
	- for each month of the current running year for which there a available data

# Pipeline
1. this pipeline is intended to be rerun once a year. The data for the models always will include the last 10 full years, the models will predict monthly habitat suitability for the last year, and for the month of the present year for which environmental data are available. Follow this pieline step for step, do not produce one large script, but separated in cohesive scripts. one step may produce several scripts. were "check with the literature" is mentioned, let me know about what you found before proceeding. Once a script is developed, give me a summary of what it does, and add this summary to the top of the script. Add if this script would be a candidate to run on a HPC.

1. create a script to download data from gbif for the last 10 years, use the script "hsm/local/OLD/scripts_old/01.gbif_download_e4w.R". Make suggestions for improving this code if you found something to improve

1. Download bird range data from ebird, this needs to be done manually (https://datazone.birdlife.org/contact-us/request-our-data). BirdLife Bird range polygons (BirdLife International and Handbook of the Birds of the World (2025) Bird species distribution maps of the world. Version 2021.1. Available at http://datazone.birdlife.org/species/request). Already done, available in the folder "hsm/data/species/"

1. create a script to check for each species the % of observations that fall outside of its corresponding polygon

1. create a script to determine when species are present in Europe (hsm/data/Europe.gpkg). Use the table "hsm/data/MigratorySpeciesDatabase.xlsx". The month that each migrating species is certainly out side of Europe, no habitat suitability predictions should be made.(1: all-year residents (only one polygon), 2: Breeding/Summer, 3: non-breeding/wintering). check with the lab paper code how this was actual done (the assigning of 1,2,3 to each month and species , check here: https://github.com/kamransafi/AnEnvIPaper/blob/main/Scripts_for_publication/01a_Sps_distrib_and_functional_richness.R and here: https://github.com/kamransafi/AnEnvIPaper/blob/main/Scripts_for_publication/00_Functions_library.R

1. check with the literature and the proposal hsm/reference/E4Warning.pdf the most adequate variables to include in the habitat suitability models. Create a script to download each of the identified variables. Take into account that monthly and yearly variables should be available for the last 10 years, and ideally continue collecting data. Environmental variables can be also just for europe, like copernicus Check if there are adequate variables here: hsm/reference/Overview_modelling_and_dataflow.xlsx

1. create a script to annotate all bird observations with all environmental data. Always annotate with the layer closest in time to the observation

1. check with literature how to best deal with observation bias from gbif data, to avoid translating high observation effort with high presence of the species in a certain place. Create a script to deal with it.

1. check with the literature which would be the best approach to do the habitat suitability models. Probably a cross validation will be needed, and each species should get a quality score as some models will perform better than others. Also set a min of observations needed to be able to model. Create the scripts to run the models, to validate them and to calculate the quality score per species.

1. create a script to produce habitat suitability maps at 1km resolution. The area lying outside of the range of each species + a buffer (size to be determined) should be set to NA as the species will not occurr there. propose which of the environmental variable raster could be used as a template

# resources
- the folder structure is described in ../README.md and README.md; all scripts run from the top folder (E4W/), e.g. Rscript hsm/scripts/02_download_gbif.R. On the HPC they run from the parent of e4w/ with scripts/00_config_hpc.R (paths e4w/...)
- "hsm/data/gbif_occurrence_data_per_species_eu_2016_2025" contains one .rds file per species
- "hsm/data/global_MOD13A3.061__1km_monthly_NDVI_filtered_eu" contains the files with the monthly ndvi values (cropped to Europe)
- hsm/data/species/: contais the ranges of all bird species globally

# Working rules for AI-assisted work in this folder
Applies to every project beneath it; a project's own CLAUDE.md wins where they disagree.


# Does and donts
Never commit or push to any git repositroy. Only do this if I tell you so explicitly


## How code should be written
- Authors are listed alphabetically by last name.
- Prefer `move2` / `move2utils` over the legacy `move` package.
- Name arguments explicitly rather than relying on position.

## Working with the person
- Reading, inspecting and read-only `git` need no permission.
- Editing files, `git add`, `git commit`, `git push` are proposed first and applied after approval.
- Never force-push.

## Credentials
The only two here are the assistant's own login and the git key made for this account.
Credentialled downloads happen in the human's account; the assistant works on the local copy.


