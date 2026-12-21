# References still needed to finish methods, results and discussion

Written 2026-12-17. Basis: every claim-bearing passage of `main.tex` checked against
the 130 PDFs now in `/srv/aiwork/reference/zotero`.

**Short answer: yes, but not many.** The library covers the discussion almost
completely. The gaps are concentrated in the two sections I wrote, which currently
carry 5 citations across 230 lines because I added none without a PDF. Most of
those 230 lines can be cited from what is already here; **nine things cannot.**

Legend: **[1]** must have — a claim in the text has no support at all.
**[2]** should have — the claim stands on a weaker substitute.
**[3]** data citation — no PDF involved, just the right identifier.

---

## A. Methods — habitat suitability

| | what the text claims | status |
|---|---|---|
| **[1]** | "fitted with the `biomod2` framework" | **Thuiller et al. 2009, BIOMOD, Ecography 32: 369–373 — `10.1111/j.0906-7590.2008.05742.x`**. Still the one real hole in this section. Fallback: cite the biomod2 package version instead. |
| **[1]** | range masking with BirdLife polygons, "a region can be perfectly suitable for a species that has never colonised it" | Nothing in the library addresses accessible area. **Barve et al. 2011, The crucial role of the accessible area in ecological niche modeling, Ecol Model 222: 1810–1819 — `10.1016/j.ecolmodel.2011.02.011`**. Companion with no DOI: Soberón & Peterson 2005, Biodiversity Informatics 2: 1–10 (open access). |
| **[1]** | "eBird complete checklists … are the most promising improvement of the data basis" | Nothing on eBird in the library. **Sullivan et al. 2014, eBird: a citizen-based bird observation network, Biol Conserv — `10.1016/j.biocon.2013.11.003`**, and Johnston et al. 2021, analytical guidelines for community-science data, Divers Distrib — `10.1111/ddi.13271` *(verify this second DOI)*. |
| **[2]** | "the spatial distribution of records reflects observer access as much as bird distribution" | Carried at present by VanDerWal 2009 ✓ and Phillips 2009 ✓, which are about the remedy rather than the bias. Beck et al. 2014, Spatial bias in the GBIF database, Ecol Inform 19: 10–15 — `10.1016/j.ecoinf.2013.11.002` *(verify)*. |
| **[2]** | 100 km spatial blocks, 20 % held out, five folds | Roberts et al. 2017 ✓ covers the principle and may be enough. The implementation citation is Valavi et al. 2019, blockCV, MEE — `10.1111/2041-210X.13107`. |
| **[2]** | two of your own papers fit this section directly and are not in the bib | Kramer-Schadt et al. 2013, sampling bias in MaxEnt — `10.1111/ddi.12096`; Scharf & Fernández 2018, up-scaling local-habitat models — `10.1111/ddi.12796`. |
| — | thinning at 2 km; <10 records dropped; AUC/TSS unreliable on background; Boyce as primary; maxnet; down-sampled RF; relative suitability ≠ probability; ensembles | **All covered**: Aiello-Lammens ✓, Boria ✓, Wisz ✓, Lobo ✓, Leroy ✓, Hirzel ✓, Phillips 2017 ✓, Valavi 2021 ✓, Valavi 2022 ✓, Araújo & New ✓, Dallas ✓, Boyce 2016 ✓, Estrada ✓, Monnier-Corbel ✓. Nothing to add. |
| **[3]** | predictor sources | ERA5-Land ✓, WorldClim ✓, VIIRS ✓ and the two MODIS products are in. Still needed as identifiers: **the GBIF download DOI**, the **EU-Hydro v1.3** product citation (CLMS, no paper), the **BirdLife *Birds of the World*** range-map version, and the Esri Impact Observatory LULC product (Karra 2021 is in without a PDF). |

## B. Methods — spillover

| | what the text claims | status |
|---|---|---|
| **[1]** | the roost / excursion distinction — "a bird that commutes 20 km to a feeding site and returns has not moved at all", and the measured roost-fidelity mixture | **This is the conceptual core of the section and has no citation support at all.** The library has nothing on central-place foraging, roosting or commuting. Needed: a central-place-foraging reference (classically Orians & Pearson 1979, book chapter, no DOI) and ideally one empirical study of waterbird roost-to-foraging commuting. **Search by title — I will not invent DOIs here.** |
| **[1]** | "migratory steps removed by an NSD-based classifier" | The method is named but not cited. Bunnefeld et al. 2011, A model-driven approach to quantify migration patterns, J Anim Ecol — `10.1111/j.1365-2656.2010.01776.x` *(verify)*. |
| **[2]** | the convolution machinery, $g(r)=f(r)/2\pi r$, chaining daily kernels | Kot et al. 1996 ✓, Clark 1998 ✓, Bullock et al. 2017 ✓, Nathan et al. 2008 ✓, Codling et al. 2008 ✓ carry this adequately. A formal integrodifference citation would be Neubert & Caswell 2000, Ecology 81: 1613 *(verify by title)* — optional. |
| **[2]** | "the virus only has to reach within mosquito flight range of the city" | Hamer et al. 2014 ✓ and Cummins et al. 2012 ✓ are usable. Better: Verdonschot & Besse-Lototskaya 2014, flight distance of mosquitoes, Limnologica 45: 69–79 — **search by title**. |
| **[2]** | $v_s$, "prevalence, from the European WNV screening compilation" | The text names a source I cannot identify. Michel et al. ✓ and Napp et al. ✓ cover parts of it. **Tell me which compilation this is** and I will cite it properly. |
| **[2]** | $a_{s,t}$, the weekly abundance index | Still undocumented — the open question from `dois_still_missing.md`. eBird Status & Trends is a versioned data DOI; EBBA2 is a book. |
| — | random-walk vs. real movement, sub-linear displacement growth, memory and return | **Covered well**: Benhamou ✓, Boyer ✓, Potts ✓, Riotte-Lambert ✓, Tucker ✓, Codling ✓, Morales ✓, Duchesne ✓. |
| — | Stan, LOO, amt, Movebank | Carpenter ✓, Vehtari ✓, Signer ✓, Kays ✓. If the pipeline uses `move2`, cite Kranstauber, Safi & Scharf 2024 — `10.1111/2041-210x.14383`. |
| **[3]** | urban definition | Dijkstra et al. 2021 ✓ gives DEGURBA. Still needed: the **GHS-SMOD** and **GHS-POP** JRC release DOIs, the **Copernicus HRL Water and Wetness** product, and **Ramsar Sites Information Service** with an access date. |

## C. Results and discussion

The discussion is the best-covered part of the deliverable; WNV ecology, dilution
versus amplification, urbanisation and spillover theory all have PDFs on hand
(Plowright ✓, Johnson ✓, Keesing ✓, Swaddle ✓, Ezenwa ✓, Luis ✓, Strauss ✓,
Searle ✓, Hassell ×2 ✓, Mathieu ✓, Lee ✓, Saucedo ✓, Bakonyi ✓, Chancey ✓,
Giesen ✓, Marini ✓, Mbaoma ✓, Angelou ✓, García-Carrasco ✓, Froxán-Grabalosa ✓,
Tolsá ×2 ✓, Jourdain ✓, Durand ✓). Two gaps:

- **[1] The Doñana worked example has no WNV literature behind it.** The 2020
  Andalusia outbreak is the obvious anchor and nothing in the library covers Spain
  specifically. **Search by title**, e.g. the 2020 Andalusian human-outbreak report
  in *Eurosurveillance*, and a Doñana/Guadalquivir avian-surveillance study. Without
  one, the example reads as an arbitrary test site rather than the place where this
  actually happened.
- **[2] Bridge species** (house sparrow, blackbird, magpie) in the limitations.
  Komar et al. 2003 ✓ and Kilpatrick et al. 2006 ✓ carry the competence and the
  mosquito host-shift part; the bridge-host framing itself is thin. Hamer et al.
  2009, host selection by *Culex pipiens* — `10.4269/ajtmh.2009.80.268` — was on my
  earlier list and is still without a PDF.

## D. Bare DOIs for bulk import

```
10.1111/j.0906-7590.2008.05742.x
10.1016/j.ecolmodel.2011.02.011
10.1016/j.biocon.2013.11.003
10.1111/ddi.13271
10.1016/j.ecoinf.2013.11.002
10.1111/2041-210X.13107
10.1111/ddi.12096
10.1111/ddi.12796
10.1111/j.1365-2656.2010.01776.x
10.1111/2041-210x.14383
10.4269/ajtmh.2009.80.268
```

Search by title instead, no DOI I trust: central-place foraging (Orians & Pearson
1979) and a waterbird roost-commuting study; Verdonschot & Besse-Lototskaya 2014;
Neubert & Caswell 2000; the 2020 Andalusia WNV outbreak report.
