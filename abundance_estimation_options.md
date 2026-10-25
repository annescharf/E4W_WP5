# Estimating bird abundance for E4Warning: options

*Written 2026-10-22. A starting point for building block ③ ("how many") once the habitat suitability maps are finished. Nothing here has been run yet.*

## Why abundance matters here

West Nile virus transmission scales with **abundance × host competence × how often mosquitoes bite the species** (Kilpatrick et al. 2006). A species that is present but rare contributes little, however competent it is. The E4Warning proposal already plans this: WP5 step B says "model abundance and occurrence", and T5.6 uses "species compositions and relative abundances". For the dispersal shadows we probably need a **relative abundance index per species, 1 km pixel and month**, on the same grid as the habitat suitability maps. Absolute numbers would be a bonus.

## Short answer

1. **Habitat suitability alone is not abundance.** At best it is a weak proxy, or an upper limit (see the literature below). It is still useful as a spatial weight or a covariate.
2. **The quickest usable source is eBird Status & Trends.** It provides weekly relative abundance on a 3 km grid, corrected for observer effort, for about 2,980 species worldwide, Europe included. Check how many of our 530 species it covers and how well it agrees with our maps.
3. **For absolute numbers, combine population totals with our maps.** Take national population sizes (EU Birds Directive Article 12 reports) or EBBA2 abundance classes, and spread them over the pixels using the habitat suitability maps.
4. **The most rigorous option is an integrated model.** It combines GBIF presence-only data, complete checklists (eBird, ornitho) and structured counts (breeding bird surveys, waterbird counts) in one model. It is worth doing for the WNV-relevant species and should be validated with counts at the Aiguamolls and Bodanrück.

## What the literature says about suitability and abundance

| Study | Finding |
|---|---|
| VanDerWal et al. 2009, *Am Nat* 174:282–291 | Suitability from niche models predicts the **upper limit** of local abundance: low suitability → low abundance, but high suitability can have any abundance (a wedge-shaped relationship). |
| Weber et al. 2017, *Ecography* 40:817–828 (meta-analysis) | The abundance–suitability relationship is **significantly positive but generally weak**. It is stronger in some settings (extent, method) than others. |
| Dallas & Hastings 2018, *Global Ecol Biogeogr* 27:1448–1456 | For 396 mammal and tree species, suitability was **largely unrelated** to abundance. |

**Consequence for us.** Using the maps directly as abundance would mostly reproduce suitability, and with it the observer bias in GBIF. The maps are better used as:
- an **upper bound** (quantile regression on the 90th–95th percentile of counts against suitability), or
- a **spatial weight** for spreading known totals, or
- a **covariate** in a count model.

## Options in detail

### A. eBird Status & Trends (relative abundance, ready-made)
- **What it is:** weekly estimates of occurrence, count and relative abundance on a 3 × 3 km grid. Relative abundance is the expected count on a standard 1 h, 2 km checklist by an expert observer at the best time of day. The current release covers 2,980 species for 2023 (Fink et al. 2020 describe the method).
- **Access:** via the R package `ebirdst`. You need an access key from the eBird access request form, which is a credentialled download and so is done in your account.
- **Use:**
  - Average the weeks into months.
  - Resample to our 1 km template.
  - Set values to NA outside the range + buffer, as for the maps.
  - Use directly as relative abundance, or as a covariate or prior.
- **Pros:**
  - Effort-corrected.
  - Monthly is possible.
  - Free.
  - Little work.
- **Cons:**
  - It is a relative index, not individuals.
  - eBird coverage in Europe is uneven, being dense in some countries (e.g. Spain, Portugal) and sparse in others. I haven't checked per-country density.
  - It is a single-year product, so it doesn't follow our 10-year window.
  - Some of our species are probably not covered.
- **First check:** species overlap with our 530, plus a correlation per species and month between eBird relative abundance and our suitability. This also tells us how much our maps reflect abundance.

### B. Downscale population totals with the habitat suitability maps (absolute numbers)
- **Data:**
  - **EU Birds Directive Article 12:** breeding and wintering population sizes per member state (EEA tabular data for 2013–2018; check whether the 2019–2024 round is published). EU countries only.
  - **EBBA2** (Keller et al. 2020): abundance classes per 50 km square in the breeding season, plus 10 km modelled occurrence for about 220 species. Data access is through the European Bird Census Council; I haven't checked the conditions.
  - **Global totals per species** (Callaghan et al. 2021, *PNAS*; data on Zenodo). Only for sanity checks.
- **Method:** spread each total (country × season, or 50 km square) over its pixels in proportion to suitability, or to the suitable area above the threshold.
  - Breeding totals → breeding months.
  - Wintering totals → winter months.
  - Use the presence-months table (script 05) to decide which months count as breeding, wintering or migration.
- **Pros:** gives numbers of individuals, and the totals come from structured monitoring rather than GBIF.
- **Cons:**
  - It assumes density is proportional to suitability, which the literature says is weak.
  - Migration months are not covered.
  - National totals are coarse and partly expert guesses.

### C. Count models from GBIF / checklist counts
- **Our own data:** the raw GBIF download (`gbif_download/0038166-…csv`, 21 GB) contains `individualCount`. It is filled in about 98 % of a first sample of 2 million rows (median 2, 99th percentile 110). That sample is not random: it holds only two datasets. `recordedBy` is filled in about 66 %. Script 03b drops both columns.
- **Method:** a hurdle model.
  - **Expected count where present:** a negative binomial model on `individualCount` with environmental covariates and effort proxies (dataset, records per observer-day).
  - **Probability of presence:** taken from the habitat suitability maps.
  - Relative abundance = presence probability × expected count when present.
- **Problem:** opportunistic records have no true zeros and no effort. Johnston et al. (2021, *Divers Distrib* 27:1265–1277) show that **complete checklists plus effort covariates** give the largest gains. In Europe those come from:
  - the **eBird Basic Dataset** (EBD; download needs an eBird account);
  - the **ornitho / Faune-… / observation.org** portals, which also hold complete lists. Data agreements per country.
- **Note on our GBIF download:** the filter `coordinateUncertaintyInMeters ≤ 100` in `02_download_gbif.R` excludes all eBird records, because eBird does not report coordinate uncertainty. In five common test species (blackbird, yellow-legged gull, barn swallow, house sparrow, grey heron) eBird's share is 0 %. The biggest sources are naturgucker (NABU), observation.org, Artportalen, the Norwegian Species Observation Service and iNaturalist. This is worth knowing for the occurrence models too.

### D. Integrated species distribution models (most rigorous)
- **Idea:** all data types share one underlying intensity surface, which is the relative abundance. Each data type has its own observation model:
  - presence-only GBIF as a thinned point process with a bias term;
  - checklists as detection or non-detection with effort;
  - counts as Poisson or negative binomial.
- **Literature:** Isaac et al. 2020 (*Trends Ecol Evol*, review of data integration); Mäkinen, Merow & Jetz 2023 (*Ecography*, presence-only + presence-absence); Farr et al. 2020 (*Ecology*, distance sampling + presence-only for abundance).
- **Tools (R):** `PointedSDMs` / `inlabru` (INLA-based) and `intSDM`.
- **Pros:** corrects observer bias properly and uses structured counts where they exist.
- **Cons:** a lot of work and compute, so it isn't feasible for 530 species × 12 months. Do it for a **subset of WNV-relevant species**, e.g. the competent groups of the outbreak scenario: songbirds such as blackbird, house sparrow and magpie, and gulls/waders such as the yellow-legged gull.

### E. Density priors from the literature
- **TetraDENSITY 2.0:** more than 54,000 population density estimates for 3,717 tetrapod species, birds included.
- **Use:** typical densities per species and habitat, to scale relative indices to individuals per km², or to check the results of B and C.

### F. Waterbird and local counts (calibration and validation)
- **International Waterbird Census (IWC, Wetlands International):** January site counts. Requests go to iwc@wetlands.org; the data belong to the national schemes, need national consent, and a fee usually applies.
- **Lake Constance:** monthly waterbird counts exist from the regional ornithological working group (OAB). Ask them directly; I haven't verified data access.
- **E4W field campaigns:** point counts during the tagging work at the Aiguamolls and Bodanrück would give an independent validation set at exactly our focal sites.

## Proposed plan

| Phase | When | What | Output |
|---|---|---|---|
| 1 | Right after the new maps | eBird S&T for the 530 species: coverage; monthly means at 1 km; correlation with our suitability | Relative abundance for the covered species; a measure of how well suitability tracks abundance |
| 2 | Next | Species without eBird S&T: hurdle model (C) using `individualCount` from the raw GBIF download, or downscaled Article 12 / EBBA2 totals (B) | Relative abundance for all modelled species, flagged by method |
| 3 | For the WNV-key species | Integrated model (D) with eBird checklists, national monitoring and IWC; validate with site counts (F) | Best estimates where they matter most, with uncertainty |

Common output: one raster per species and month on the habitat-suitability template, NA outside the range + buffer, plus a quality flag per species (data source, agreement with counts).

## Changes to keep in mind in the pipeline

- **Count columns:** if counts are used, keep `individualCount`, `recordedBy` and `datasetKey` in 02/03b (currently dropped), and keep the counts before thinning.
- **The ≤ 100 m filter:** decide whether `coordinateUncertaintyInMeters ≤ 100` should stay. It removes eBird and all records without a stated uncertainty.
- **Downloads:** eBird access keys and EBD downloads are credentialled, so they happen in your account.

## Open questions for you

1. Is a relative index enough for the dispersal shadows, or are numbers of individuals needed?
2. Which species list matters most for WNV in our sites? This decides the subset for phase 3.
3. Do the E4W partners (CSIC in Spain; the Bodensee colleagues) have count data we could use?

## References

- Callaghan, C.T., Nakagawa, S. & Cornwell, W.K. (2021) Global abundance estimates for 9,700 bird species. *PNAS* 118:e2023170118. Data: <https://zenodo.org/records/4723365>
- Dallas, T.A. & Hastings, A. (2018) Habitat suitability estimated by niche models is largely unrelated to species abundance. *Global Ecology and Biogeography* 27:1448–1456. <https://repository.lsu.edu/biosci_pubs/1028>
- EEA. Article 12 database – Birds Directive 2009/147/EC (2013–2018). <https://www.eea.europa.eu/data-and-maps/data/article-12-database-birds-directive-2009-147-ec>
- eBird Status and Trends, data version 2023 (`ebirdst` documentation). <https://ebird.r-universe.dev/ebirdst/doc/status.html>
- Farr, M.T. et al. (2020) Integrating distance sampling and presence-only data to estimate species abundance. *Ecology*. (cited via <https://par.nsf.gov/servlets/purl/10206413>)
- Fink, D. et al. (2020) Modeling avian full annual cycle distribution and population trends with citizen science data. *Ecological Applications* 30:e02056. <https://research-portal.st-andrews.ac.uk/en/publications/modeling-avian-full-annual-cycle-distribution-and-population-tren/>
- International Waterbird Census – requesting data. <https://iwc.wetlands.org/index.php/requestingdata>
- Isaac, N.J.B. et al. (2020) Data integration for large-scale models of species distributions. *Trends in Ecology & Evolution* 35:56–67.
- Johnston, A. et al. (2021) Analytical guidelines to increase the value of community science data: an example using eBird data to estimate species distributions. *Diversity and Distributions* 27:1265–1277. <https://research-repository.st-andrews.ac.uk/handle/10023/24396>
- Keller, V. et al. (2020) *European Breeding Bird Atlas 2: Distribution, Abundance and Change*. European Bird Census Council & Lynx Edicions. <https://britishbirds.co.uk/journal/article/european-breeding-bird-atlas-2-distribution-abundance-and-change>
- Kilpatrick, A.M. et al. (2006) Host heterogeneity dominates West Nile virus transmission. *Proc R Soc B* 273:2327–2333. <https://pure.psu.edu/en/publications/host-heterogeneity-dominates-west-nile-virus-transmission/>
- Mäkinen, J., Merow, C. & Jetz, W. (2023) Integrated species distribution models to account for sampling biases and improve range-wide occurrence predictions. *Global Ecology and Biogeography*. <https://www.citedrive.com/en/discovery/integrated-species-distribution-models-to-account-for-sampling-biases-and-improve-rangewide-occurrence-predictions>
- Santini, L., Isaac, N.J.B. & Ficetola, G.F. (2018) TetraDENSITY: a database of population density estimates in terrestrial vertebrates. *Global Ecology and Biogeography* 27:787–791; TetraDENSITY 2.0: <https://research-portal.uu.nl/en/publications/tetradensity-20a-database-of-population-density-estimates-in-tetr/>
- VanDerWal, J. et al. (2009) Abundance and the environmental niche: environmental suitability estimated from niche models predicts the upper limit of local abundance. *American Naturalist* 174:282–291. <https://researchonline.jcu.edu.au/5183/>
- Weber, M.M. et al. (2017) Is there a correlation between abundance and environmental suitability derived from ecological niche modelling? A meta-analysis. *Ecography* 40:817–828. <https://repositorio.bc.ufg.br/items/cbcf795f-691b-4507-a05c-8a7069d8d044>
