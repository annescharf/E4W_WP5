# Range buffer for the habitat suitability maps: why 200 km

Decision of 2026-10-29: map pixels farther than **200 km** from a species' BirdLife range
are set to NA (`mask_buffer_km <- 200` in `scripts/00_config.R` and `00_config_hpc.R`;
masks made by `10c_range_masks.R`, applied by `11a`–`11c`). Before that the buffer was
500 km, then briefly 100 km.

The range is the BirdLife International & HBW range map 2025 (`species/BOTW_2025_eu.gpkg`):
polygons with presence = 1 (extant) and origin 1 (native) or 3 (introduced), all seasons
together. The mask is therefore not seasonal; the months a species is absent from Europe
are handled by 04a.

## What the mask is for

The models (09) describe suitable *environment*. Without a mask, a species of Iberia would
also be predicted in suitable environment in Turkey or Scandinavia, where it does not live
(over-prediction; Mendes et al. 2020; Merow et al. 2017). The mask removes such areas. It
should not cut off areas where the species does occur, because the maps feed the West Nile
virus risk model: missing a host near its range edge (under-prediction) is worse than some
extra suitability there.

## Evidence 1: our own data

`scripts/range_buffer_check.R` measured how far the modelling records (`data/occ_prepared`,
after thinning) lie from the range, for a random sample of 80 species (71 with a range;
519 672 records). Table per species: `results/range_check/range_buffer_distances.csv`.

| Buffer | Records within (pooled) | Records within (median species) | Species with ≥ 99 % within | Species with ≥ 95 % within |
|---|---|---|---|---|
| 0 km | 89.7 % | 91.0 % | 16 / 71 | 29 / 71 |
| 50 km | 94.3 % | 96.3 % | 25 | 43 |
| 100 km | 95.9 % | 97.9 % | 29 | 46 |
| **200 km** | **97.4 %** | **99.3 %** | **38** | **49** |
| 300 km | 98.3 % | 99.7 % | 45 | 52 |
| 500 km | 99.1 % | 99.96 % | 48 | 55 |

(0 km includes up to ~5 km of tolerance from the 0.05° raster with `touches = TRUE`.)

- From 100 to 200 km the typical species goes from ~98 % to > 99 % of its records within
  the mask, and 9 more species reach 99 %. Beyond 200 km each step gains less, while the
  masked area keeps growing.
- The species with many records far outside are not helped by any reasonable buffer:
  vagrants or irruptive species (e.g. *Emberiza pusilla*, *Phalaropus lobatus*, *Pastor
  roseus*, records > 1000 km out) and escaped or feral birds not mapped as introduced by
  BirdLife (e.g. *Anser indicus*, *Anser caerulescens*, *Phoenicopterus chilensis*).
  Vagrants should stay outside the maps; feral populations are a matter of the range
  data (10b lists such species), not of the buffer.

## Evidence 2: literature

- **Range maps are coarse.** Hurlbert & Jetz (2007), 834 bird species on two continents:
  range maps reflect the actual occurrence only at a grain of about 2° (~200 km) or
  coarser; at finer grain they misplace where species occur. Their edges are therefore
  uncertain on about that scale, which a buffer of similar size absorbs.
- **Ranges move.** The breeding ranges of European birds shifted north by on average
  ~28 km (~1 km per year) between the first and the second European Breeding Bird Atlas
  (Keller et al. 2020); wetland birds by ~3.9 km per year (Environmental Research Letters
  2022). Over the 10-year model window that is ~10–40 km, well within 200 km.
- **Range constraints help.** Constraining SDMs by distance or by expert ranges reduces
  over-prediction without increasing under-prediction (Mendes et al. 2020, 40 simulated
  species, several methods; Merow et al. 2017 for expert range maps).
- **No fixed value in the literature.** The tools that combine SDMs and expert ranges
  (`maskRangeR`, `bossMaps`; Merow et al. 2017) leave the buffer distance, or the distance
  decay, to the user. The choice is a judgement; our own data (Evidence 1) are the most
  direct basis.

## Alternatives not chosen

- **100 km:** cuts off noticeably more records of typical species (median 97.9 % within)
  and is below the ~200 km at which range maps are reliable.
- **≥ 300 km:** little gain in records; brings back the over-prediction the mask is meant
  to remove.
- **A buffer per species** (e.g. the distance that contains 95 % of the species' records,
  limited to 50–300 km): fits each species better, but is more complex and harder to
  explain. Worth considering only if the 200 km maps look wrong for particular species.

## Revisit when

- a new BirdLife range version is used (rerun `scripts/range_buffer_check.R`), or
- the maps of single species show suitable areas cut off at the mask edge.

After changing `mask_buffer_km`, rerun 10c (it redoes masks made with another buffer);
11a–11c stop until the masks match, and maps made with the old masks have to be deleted
or remade (`overwrite = TRUE`).

## References

- Hurlbert, A. H. & Jetz, W. (2007). Species richness, hotspots, and the scale dependence of
  range maps in ecology and conservation. *PNAS* 104(33), 13384–13389.
  doi:10.1073/pnas.0704469104 — https://pmc.ncbi.nlm.nih.gov/articles/PMC1948922
- Keller, V. et al. (2020). *European Breeding Bird Atlas 2: Distribution, Abundance and
  Change.* European Bird Census Council & Lynx Edicions, Barcelona. Range shift summary:
  https://www.bto.org/press-releases/europes-breeding-birds-get-long-overdue-stocktake
- The future distribution of wetland birds breeding in Europe validated against observed
  changes in distribution (2022). *Environmental Research Letters.*
  https://www.bto.org/our-work/science/publications/papers/future-distribution-wetland-birds-breeding-europe
- Mendes, P., Velazco, S. J. E., de Andrade, A. F. A. & De Marco, P. (2020). Dealing with
  overprediction in species distribution models: how adding distance constraints can
  improve model accuracy. *Ecological Modelling* 431, 109180.
  doi:10.1016/j.ecolmodel.2020.109180 —
  https://ideas.repec.org/a/eee/ecomod/v431y2020ics0304380020302519.html
- Merow, C., Wilson, A. M. & Jetz, W. (2017). Integrating occurrence data and expert maps
  for improved species range predictions. *Global Ecology and Biogeography* 26, 243–258.
  doi:10.1111/geb.12539 — tools: https://cmerow.r-universe.dev/maskRangeR/doc/manual.html,
  https://www.rdocumentation.org/packages/bossMaps
- Stacked generalisation of SDMs and expert range maps (data and code):
  https://datadryad.org/dataset/doi:10.5061/dryad.6q573n65m
- BirdLife International and Handbook of the Birds of the World (2025). Bird species
  distribution maps of the world. http://datazone.birdlife.org/species/request
