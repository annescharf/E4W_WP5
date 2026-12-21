---
output:
  html_document: default
  word_document: default
  pdf_document: default
---
# Environmental variables for the E4W bird habitat suitability models – proposal

Date: 2026-10-15; updated 2026-10-21
Status: implemented — 17 variables in `scripts/00_config.R` (env_vars), produced by `scripts/05a`–`05i` (2026-10-25: Tmax and canopy height removed, not available)

## Aim and requirements

- Habitat suitability models for **all bird species except marine species**. WNV prevalence in birds is not yet reliably known, so no species can be left out on that basis.
- The models must describe the habitat of all guilds: forest, farmland, grassland, wetland, urban, alpine and Mediterranean birds.
- 1 km resolution, monthly time steps.
- 10-year moving window of complete years, re-run every year.
- Each observation is annotated with the environmental layer closest in time.
- Predictions: an average month (each month), each month of the most recent complete year, and each month of the running year with data.
- The bird models feed a later WNV risk model (wetland → urban spillover; E4Warning WP5). WNV-specific drivers belong in that model, not in the bird models.

## Data currently on hand

Only `global_MOD13A3.061__1km_monthly_NDVI_filtered/` (monthly NDVI, ends 2025-05) and `gbif_ocurrence_data_per_species_all_eu/` (GBIF records 2013–2022). Every other variable below still has to be downloaded.

## What the literature says

| Finding | Consequence for the models |
|---|---|
| At European scale, climate (especially temperature) outweighs land use for bird abundance, but adding land use improves the models of most species (Howard et al.; Böhning-Gaese group). | Both climate and land cover are needed. |
| Across 432 bird species, models with short-term weather beat models with long-term climate averages, most clearly for long-distance migrants (ESA 2013). | Monthly climate of the actual year instead of WorldClim averages. |
| Vegetation productivity indices (cumulative, minimum and seasonal variation of greenness, the "Dynamic Habitat Indices") predict bird richness well (Hobi et al. 2017; Radeloff et al. 2019). | Keep monthly NDVI and add yearly productivity indices computed from it. |
| Snow cover is among the top 3 predictors for > 90 % of 150 winter bird species, yet it is rarely included (Keyser et al. 2022; Gudex-Cross et al. 2021). | Monthly snow cover is essential for the winter months. |
| Vegetation structure (canopy height) is the second most important group of predictors after climate, especially for forest birds (Burns et al. 2020; GEDI Mediterranean study). | Add canopy height. |
| Habitat heterogeneity from satellite texture explains bird richness better than heterogeneity from land-cover classes or topography (Tuanmu & Jetz 2015). | Add one heterogeneity measure. |
| WNV in Europe occurs mostly around wetlands, arable land and dense urban areas (reviews and regional studies). | Land-cover variables must clearly separate wetland, cropland and built-up areas. |
| Pseudo-absences drawn from all bird records (target-group background) correct observer bias; the choice of background matters as much as the algorithm (Phillips et al. 2009). | Change `scripts/04_sample_pseudoabsences.R`. |
| Variables correlated at \|r\| > 0.7 distort models (Dormann et al. 2013). | Remove duplicates before the PCA. |

## Recommended variables

### Core set (19 variables)

| # | Variable | Temporal | Source | Resolution | Access |
|---|---|---|---|---|---|
| 1 | Mean air temperature (`Temp`) | monthly | ERA5-Land 2 m temperature | 9 km → 1 km | Copernicus CDS account |
| 2 | Max air temperature (`Tmax`) | monthly | ERA5-Land 2 m daily-max mean | 9 km → 1 km | Copernicus CDS account |
| 3 | Precipitation (`Prec`) | monthly | ERA5-Land total precipitation | 9 km → 1 km | Copernicus CDS account |
| 4 | Snow cover (`Snow`) | monthly | MODIS MOD10CM monthly 0.05° | 5.5 km → 1 km | NASA Earthdata account |
| 5 | NDVI (`NDVI`) | monthly | MODIS MOD13A3.061 1 km | 1 km | NASA Earthdata (appeears) |
| 6 | Mean NDVI (`NDVI_mean`) | yearly | computed from NDVI (mean of valid months; the sum was biased by snow-masked months) | 1 km | none |
| 7 | Seasonal NDVI variation (`NDVI_var`) | yearly | computed from NDVI (max − min) | 1 km | none |
| 8 | Tree share (`LC_tree`) | yearly | Esri IO LULC 10 m → 1 km | 1 km | open (Planetary Computer) |
| 9 | Cropland share (`LC_crop`) | yearly | Esri IO LULC | 1 km | open |
| 10 | Grassland/shrub share (`LC_grass`) | yearly | Esri IO LULC | 1 km | open |
| 11 | Built-up share (`LC_built`) | yearly | Esri IO LULC | 1 km | open |
| 12 | Wetland share (`LC_wetland`) | yearly | Esri IO LULC flooded vegetation | 1 km | open |
| 13 | Bare/rock share (`LC_bare`) | yearly | Esri IO LULC | 1 km | open |
| 14 | Open water share (`LC_water`) | yearly | Esri IO LULC water class | 1 km | open |
| 15 | Land-cover heterogeneity (`LC_heterogeneity`) | yearly | Shannon diversity of LC classes 8–14; computed from existing rasters | 1 km | none |
| 16 | Canopy height (`CanopyH`) | fixed (2020) | ETH global canopy height (Lang et al. 2023) | 1 km | open (CC BY 4.0) |
| 17 | Elevation (`Elev`) | fixed | WorldClim 2.1 30 s | 1 km | open |
| 18 | Distance to water (`Dist_water`) | fixed | EU-Hydro River Network Database v1.3 (vector → raster) | 1 km | free, manual download |
| 19 | Night lights (`ALAN`) | static (mean of the available years, 2026-10-26) | VIIRS EOG VNL v2 annual composites | 500 m → 1 km | open (EOG) |

### Extra variables (add when testing shows they help)

| Variable | Source | Priority |
|---|---|---|
| Conifer share of tree cover | Copernicus HRL Dominant Leaf Type | Low — relevant for forest specialists only |
| Terrain ruggedness index | computed from elevation raster | Low — relevant for montane species; WNV risk concentrated in flat lowlands |

### Reduced set for rare species or months with few records

Temperature, precipitation, snow, NDVI, tree share, cropland share, built-up share, wetland share, elevation.

## Changes compared with earlier proposals

- **Air temperature (ERA5-Land, downscaled) instead of land surface temperature.** LST has gaps under cloud and snow, the same problem NDVI has in winter. ERA5-Land has no gaps, and the weather–climate study used air temperature.
- **Added:** canopy height, yearly NDVI productivity indices, wetland and bare/rock shares.
- **Dropped:** ERGO's Fourier climate layers (E4COV88, E4COV92/93), which would mostly duplicate the monthly climate and NDVI productivity (\|r\| > 0.7); travel time to cities (E4COV20), which describes where observers go more than where birds live; soils, day length and population.
- **Old 2023 variables replaced:** WorldClim long-term means (PrecAvrg, TempAvrg, Bio07, Bio15) are replaced by monthly ERA5-Land; WorldCover 2020/21 shares by yearly Esri/IO shares; DistWat by JRC surface water distance (optional).

## Kept outside the bird models

- *Culex* suitability (E4COV91), WNV prevalence per bird species (E4COV90), mosquito temperature thresholds: inputs for the WNV risk model.
- eBird weekly abundance of WNV hosts (E4COV81–83): for validating or weighting species, not as covariates.
- BirdLife ranges (E4COV37): as a mask or for checking predictions, not as a covariate.

## Methods to change together with the variables

- Target-group background for pseudo-absences (`scripts/04_sample_pseudoabsences.R`).
- Correlation screening at \|r\| < 0.7 before the PCA; keep about 10–15 variables.

## Data access

- Open, no login: Esri/IO annual land cover (Planetary Computer), ETH canopy height, EarthEnv, JRC Global Surface Water, Copernicus DEM / GMTED.
- Free NASA Earthdata account: snow cover, NDVI updates, night lights.
- Free Copernicus account: ERA5-Land, HRL Dominant Leaf Type.
- Credentialled downloads run in the user's own account (see `CLAUDE.md`).

## Next step

Revise `scripts/00_download_env.R` for this variable set: open sources first, account-based downloads as code to run in the user's own account.

## Sources

- [Howard et al. – climate vs. land use, 342 European birds (Durham)](https://dro.dur.ac.uk/16459)
- [Land-use variables improve European bird SDMs](https://data.landportal.info/node/57624)
- [Weather vs. climate predictors, 432 species (ESA 2013)](https://eco.confex.com/eco/2013/webprogram/Paper42729.html)
- [Hobi et al. 2017 – Dynamic Habitat Indices and bird richness](https://agris.fao.org/search/fr/records/65e008df7c7033e84befd805)
- [Radeloff et al. 2019 – global DHIs and biodiversity](https://pure.ecnu.edu.cn/zh/publications/the-dynamic-habitat-indices-dhis-from-modis-and-global-biodiversi/)
- [Keyser et al. 2022 – snow cover dynamics and winter birds](https://silvis.forest.wisc.edu/wp-content/uploads/sites/379/2024/12/Ecography-2022-Keyser-Snow-cover-dynamics-an-overlooked-yet-important-feature-of-winter-bird-occurrence-and.pdf)
- [Gudex-Cross et al. 2021 – Winter Habitat Indices](https://modis.gsfc.nasa.gov/sci_team/pubs/abstract_new.php?id=43479)
- [Burns et al. 2020 – GEDI canopy structure in bird SDMs](https://experts.nau.edu/en/publications/incorporating-canopy-structure-from-simulated-gedi-lidar-into-bir/)
- [GEDI and Mediterranean bird richness (Évora)](https://rdpc.uevora.pt/handle/10174/42064)
- [Tuanmu & Jetz 2015 – habitat heterogeneity (Yale)](https://jetzlab.yale.edu/node/31)
- [Lang et al. 2023 – ETH global canopy height](https://research-collection.ethz.ch/handle/20.500.11850/636572?show=full)
- [Phillips et al. 2009 – sample selection bias and target-group background](https://www.whoi.edu/cms/files/Phillips_EcolApp_2009_53454.pdf)
- [Dormann et al. 2013 – collinearity review](https://eprints.soton.ac.uk/350382)
- [Environmental drivers of West Nile fever in Europe – review](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC3774453/)
- [Rise of WNV in southern and southeastern Europe](https://www.biorxiv.org/content/10.1101/2021.02.22.432294.full.pdf)
- [WNV drivers in Culex, Emilia-Romagna 2013–2022](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC12680267/)
