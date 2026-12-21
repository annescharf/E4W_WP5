# DOIs for the spillover section (and alternatives)

Everything the drafted spillover section leans on, plus alternatives for the same point,
so the PDFs can be collected today. Nothing here is cited in `main.tex` yet — I cite only
what I have read. Companion files: `dois_to_add.md` (habitat-suitability methods),
`dois_in_bib.md` (what is already in `biblio.bib`).

Each entry: author, year, short title, DOI. A bare-DOI block for bulk import into Zotero
is at the end. The last section lists references I could not pin to a DOI I trust —
search those by title.

---

## 1. Movement ecology: daily distances, kernels, home ranges

- Nathan et al. 2008, A movement ecology paradigm for unifying organismal movement research — 10.1073/pnas.0800375105
- Tucker et al. 2018, Moving in the Anthropocene: global reductions in terrestrial mammalian movements — 10.1126/science.aam9712
- Kays et al. 2022, The Movebank system for studying global animal movement and demography — 10.1111/2041-210X.13767
- Signer, Fieberg & Avgar 2019, Animal movement tools (amt): R package for managing tracking data — 10.1002/ece3.4823
- Calabrese, Fleming & Gurarie 2016, ctmm: an R package for analyzing animal relocation data as a continuous-time stochastic process — 10.1111/2041-210X.12559
- Fleming et al. 2015, Rigorous home range estimation with movement data: autocorrelated kernel density estimation — 10.1890/14-2010.1
- Horne et al. 2007, Analyzing animal movements using Brownian bridges — 10.1890/06-0957.1
- Kranstauber, Kays, LaPoint, Wikelski & Safi 2012, A dynamic Brownian bridge movement model — 10.1111/j.1365-2656.2012.01955.x
- Riotte-Lambert & Matthiopoulos 2020, Environmental predictability as a cause and consequence of animal movement — 10.1016/j.tree.2019.09.009
- Potts & Lewis 2014, How do animal territories form and change? — 10.1098/rspb.2014.0231

*Alternatives / background for the random-walk framing already cited in the draft
(Codling, Morales, Hodel, Patterson, Avgar, Fieberg are already in `biblio.bib`).*

## 2. Dispersal kernels and spatial spread (the convolution argument)

- Kot, Lewis & van den Driessche 1996, Dispersal data and the spread of invading organisms — 10.2307/2265698
- Clark 1998, Why trees migrate so fast: confronting theory with dispersal biology — 10.1086/286162
- Bullock et al. 2017, A synthesis of empirical plant dispersal kernels — 10.1111/1365-2745.12666
- Meyer, Held & Höhle 2017, Spatio-temporal analysis of epidemic phenomena using the R package surveillance — 10.18637/jss.v077.i11
- Brockmann, Hufnagel & Geisel 2006, The scaling laws of human travel — 10.1038/nature04292

*Use these for: heavy tails and why they need a cap; integro-difference spread as the
continuous counterpart of the daily convolution; epidemic spatial kernels as prior art.
`meyerPowerLawModelsInfectious2014` is already in the bib and covers the same ground.*

## 3. Bayesian fitting of the distance kernels

- Carpenter et al. 2017, Stan: a probabilistic programming language — 10.18637/jss.v076.i01
- Vehtari, Gelman & Gabry 2017, Practical Bayesian model evaluation using leave-one-out cross-validation and WAIC — 10.1007/s11222-016-9696-4

## 4. WNV and birds: hosts, competence, prevalence

- Pérez-Ramírez, Llorente & Jiménez-Clavero 2014, Experimental infections of wild birds with West Nile virus — 10.3390/v6020752
- Chancey et al. 2015, The global ecology and epidemiology of West Nile virus — 10.1155/2015/376230
- Hamer et al. 2009, Host selection by Culex pipiens mosquitoes and West Nile virus amplification — 10.4269/ajtmh.2009.80.268
- Rappole, Derrickson & Hubálek 2000, Migratory birds and spread of West Nile virus in the Western Hemisphere — 10.3201/eid0604.000401
- Hubálek 2004, An annotated checklist of pathogenic microorganisms associated with migratory birds — 10.7589/0090-3558-40.4.639
- Bakonyi & Haussig 2020, West Nile virus keeps on moving up in Europe — 10.2807/1560-7917.ES.2020.25.46.2001938
- Paz 2015, Climate change impacts on West Nile virus transmission in a global context — 10.1098/rstb.2013.0561
- García-Carrasco et al. 2021, Predicting the spatio-temporal spread of West Nile virus in Spain — 10.1371/journal.pntd.0009022

*Already in the bib and not repeated here: Komar 2003, Kilpatrick 2006, Jourdain 2007,
Durand 2017, Tolsa 2018, Mull 2021, Vogels 2017, Marini 2022, Giesen 2023.*

## 5. Spillover as a concept, and land use

- Plowright et al. 2017, Pathways to zoonotic spillover — 10.1038/nrmicro.2017.45
- Plowright et al. 2021, Land use-induced spillover: a call to action — 10.1038/s41579-021-00534-7
- Carlson et al. 2022, Climate change increases cross-species viral transmission risk — 10.1038/s41586-022-04788-w

*Already in the bib: Becker 2020, Keesing & Ostfeld 2021, Hassell 2017/2023,
Johnson 2019, Luis 2018, Strauss 2024.*

## 6. Urban definition, population and land cover

- Dijkstra et al. 2021, Applying the degree of urbanisation to the globe (DEGURBA / GHS-SMOD) — 10.1016/j.jue.2020.103312
- Buchhorn et al. 2020, Copernicus Global Land Cover Layers — Collection 2 — 10.3390/rs12061044
- Karra et al. 2021, Global land use/land cover with Sentinel-2 and deep learning (Esri IO LULC) — 10.1109/IGARSS47720.2021.9553499
- Pekel et al. 2016, High-resolution mapping of global surface water — 10.1038/nature20584 *(already in the bib)*
- Lehner et al. 2025, Mapping the world's inland surface waters (GLWD v2) — *already in the bib*

*No DOI, cite by URL: the GHS-SMOD and GHS-POP data sets (JRC Data Catalogue), the
Copernicus HRL Water and Wetness product, and the Ramsar Sites Information Service.*

## 7. Mosquito side (needed as soon as the vector weight enters)

- Verdonschot & Besse-Lototskaya 2014, Flight distance of mosquitoes (Culicidae): a metadata analysis — 10.1016/j.limno.2013.04.002

*Already in the bib: Hamer 2014 (dispersal of adult Culex), Cummins 2012,
Vogels 2017, Marcolin 2025.*

---

## Verify before use — DOI uncertain, or search by title

I am not confident enough in these DOIs to hand them over as correct; search the title in
Zotero instead, and check the year.

- Rappole & Hubálek 2003, Migratory birds and West Nile virus (J Appl Microbiol suppl.)
- Michel et al. 2018, West Nile virus and Usutu virus monitoring of wild birds in Germany
- Napp, Petrić & Busquets 2018, West Nile virus and other mosquito-borne viruses in Europe
- Benhamou 2014, Of scales and stationarity in animal movements
- Bobek et al. 2008, African odyssey project: satellite tracking of black storks *Ciconia nigra*
- van Toor et al., mallard *Anas platyrhynchos* movement and migratory flexibility in Europe
- Kölzsch et al., waterfowl daily movement and roost use (any of the Movebank-based analyses)
- Hubálek & Halouzka 1999, West Nile fever — a reemerging mosquito-borne viral disease in Europe
- ECDC/EFSA annual West Nile virus transmission reports (reports, not papers — cite by URL)

---

## Bare DOIs for bulk import

```
10.1073/pnas.0800375105
10.1126/science.aam9712
10.1111/2041-210X.13767
10.1002/ece3.4823
10.1111/2041-210X.12559
10.1890/14-2010.1
10.1890/06-0957.1
10.1111/j.1365-2656.2012.01955.x
10.1016/j.tree.2019.09.009
10.1098/rspb.2014.0231
10.2307/2265698
10.1086/286162
10.1111/1365-2745.12666
10.18637/jss.v077.i11
10.1038/nature04292
10.18637/jss.v076.i01
10.1007/s11222-016-9696-4
10.3390/v6020752
10.1155/2015/376230
10.4269/ajtmh.2009.80.268
10.3201/eid0604.000401
10.7589/0090-3558-40.4.639
10.2807/1560-7917.ES.2020.25.46.2001938
10.1098/rstb.2013.0561
10.1371/journal.pntd.0009022
10.1038/nrmicro.2017.45
10.1038/s41579-021-00534-7
10.1038/s41586-022-04788-w
10.1016/j.jue.2020.103312
10.3390/rs12061044
10.1109/IGARSS47720.2021.9553499
10.1016/j.limno.2013.04.002
```
