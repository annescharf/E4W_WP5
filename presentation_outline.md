# Presentation outline – monthly habitat suitability of Europe's birds

Date: 2026-10-15
Audience: a larger, mixed audience. Length: about 14 slides.
Status: outline only; the maps do not exist yet.

**Common thread:** "Where are the birds, month by month, and what does that mean for West Nile virus?"

**Zoomed-in example:** the Llobregat Delta (Delta del Llobregat), at the south-western edge of Barcelona. Lagoons, reed beds, farmland, the airport, El Prat and the city lie within about 10 km, so the whole wetland–urban gradient fits in one view.

---

## 1. The hook: a living map of Europe's birds
- Animation of predicted species richness from January to December.
- Show the spring wave moving north and the autumn retreat.
- Message: "Europe's bird community is never the same two months in a row."

## 2. Why it matters: West Nile virus
- Birds are the reservoir and mosquitoes are the vector. People and horses are dead-end hosts.
- Outbreaks start in wetlands and spill over into towns.
- To predict risk, we need to know which birds are where, and when.

## 3. The gap
- Infection rates per bird species are still poorly known.
- So we can't model only "the WNV birds". We model all of them, about 800–1000 non-marine species.
- Existing maps are mostly static range maps, one per species, with no seasons.

## 4. How we did it, in one slide
- About 10 years of citizen-science records (GBIF): millions of observations.
- Satellite and climate data, monthly, at 1 km: temperature, precipitation, snow, greenness, land cover.
- One model per species per month, giving about 10,000 monthly maps a year.
- Keep it visual: a pipeline icon strip, no methods detail.

## 5. One species up close
- Pick a familiar migrant (e.g. barn swallow or white stork).
- 12 small monthly maps of arrival, breeding and departure.
- Builds trust: "the model gets it right for a bird you know."

## 6. A resident vs. a migrant
- Blackbird next to a long-distance migrant.
- Show the seasonal difference in how much of Europe is suitable.
- Blackbird links to WNV and Usutu virus, which is easy to explain.

## 7. Hotspots change with the season
- Richness maps for winter and summer, side by side.
- Winter hotspots: Mediterranean and Atlantic wetlands. Summer hotspots: central and eastern Europe.
- Message: where biodiversity is concentrated depends on the month.

## 8. Turnover: how much the community changes
- Map how many species arrive or leave per month at each location.
- Peaks show migration corridors and stopover wetlands.
- These are the places where viruses could move long distances.

---

## Zoomed-in example: the Llobregat Delta, Barcelona (slides 9–11)

## 9. Zoom in: from Europe to Barcelona
- Fly in from the European richness map to the Llobregat Delta.
- Show an aerial or satellite image with the 1 km grid on top: lagoons and reed beds, farmland (Parc Agrari), the airport, El Prat and the Barcelona city edge.
- Draw a transect from the beach and lagoons, through the farmland, into the city.
- Message: "Here wetland and city are only a few kilometres apart."

## 10. The wetland–urban gradient through the year
- Along the transect, plot the number of suitable species per month: wetland cells, farmland cells, urban cells.
- Show how composition shifts: wintering ducks, waders and gulls in winter; herons, egrets and passerine migrants in spring and autumn; breeding species in summer.
- Highlight "bridge" species that use both wetland and town, e.g. yellow-legged gull, house sparrow, blackbird, magpie, feral pigeon, cattle egret.
- Optional: small maps of 2–3 bridge species for one summer month.

## 11. When birds and mosquitoes meet, in Barcelona
- Plot the monthly suitability of the bridge species against the mosquito season (*Culex* activity or temperature), July–September.
- Mark the months when both peak and bridge species reach into the city.
- Present this as a hypothesis, not a result.
- Optional comparison: the same plot for Aiguamolls de l'Empordà, the E4Warning study site about 130 km to the north.

---

## 12. This year vs. an average year
- Anomaly maps: this year's month minus the average month (Europe, then the Llobregat Delta).
- Examples: early spring, drought, missing snow cover.
- Message: the system updates every year and can flag unusual seasons.

## 13. How confident are we?
- Model performance across species, and which species and regions are uncertain.
- Bias: observers cluster around cities and reserves, which we corrected for. Barcelona and the delta are heavily surveyed, which is good for the example.
- Be clear that the maps show suitability, not bird numbers.

## 14. What's next and take-home
- Feed the maps into the European WNV spillover risk model (E4Warning).
- Add prevalence data as it comes in, to weight species by their role as hosts.
- The maps are reusable for conservation, wetland management and other bird-borne diseases such as avian influenza and Usutu.
- Three take-home bullets: the bird community is dynamic; hotspots shift with the season; risk depends on when birds and mosquitoes meet.
- End on the opening animation, looping.

---

## Tips

- **Animation:** keep to one (slide 1, reused at the end). Use static small multiples elsewhere.
- **Example species:** pick 2–3 that the audience recognises and use them throughout, including in the Barcelona example.
- **Uncertainty:** one honest slide. "Suitability, not abundance" prevents over-interpretation.

## Notes for the Llobregat Delta example

- **Resolution:** the reserves (e.g. Remolar-Filipines, Ca l'Arana, La Ricarda) cover only a few km², so many 1 km cells mix wetland, farmland and built-up land. Show the 1 km grid on the image so the audience sees what a cell is. Choose transect cells that are as "pure" as possible.
- **Records:** check the number of GBIF records in the delta per month before choosing the example species.
- **Study area:** Barcelona lies inside the model extent (`Europe.gpkg`), so no extra modelling is needed; the example is a crop of the European predictions.
- **Mosquito data:** a *Culex* layer is not part of the bird models. For slide 11 use E4Warning WP4 output (T4.4 Culex suitability) or a temperature-based proxy.
