# When does the virus reach the first urban area?

Proposal, 2026-12-15. What to count as urban and suburban, and how to compute
the answer from the surfaces we already produce (09, 10).

## 1. The question needs rephrasing first

"When does it hit the first urban area" sounds like a date, but the model gives
a probability surface, not a trajectory. On the Doñana test the community
surface already has **5.5 % of its probability on built cells (≥ 10 % built) on
day 1**, because built-up cells are scattered everywhere: 12 % of the land cells
in the dispersal window have ≥ 10 % built area. There is no day on which the
virus "arrives" — the probability simply grows.

So the answerable questions are:

| Question | What is computed |
|---|---|
| **How much** of the community is in urban cells on day *n*? | `P_urban(n)` = sum of the community surface over urban cells |
| **When** does that pass a stated level? | first day `P_urban(n) ≥ p*`, with `p*` named in the output |
| **Where** first? | the urban patch with the highest probability per day, and its distance from the wetland |
| **How many** infectious birds? | step 2 only: expected number = `P_urban(n) × (number of infectious birds)` |

The last one is the only version that is epidemiologically meaningful, and it
needs the abundance and competence weights (step 2). Until then, report
`P_urban(n)` and be explicit that it is "the share of the dispersing community",
not a risk.

## 2. What to call urban and suburban

### Recommended: GHSL Degree of Urbanisation (GHS-SMOD)

The EU/UN standard (DEGURBA), population-based, free, 1 km, global, and the
definition our partners and any health authority will already use:

| DEGURBA | GHS-SMOD class | Our label |
|---|---|---|
| Urban centre (city) | 30 | **urban** |
| Dense + semi-dense urban cluster, suburban | 23, 22, 21 | **suburban / peri-urban** |
| Rural cluster, low density rural, very low density rural | 13, 12, 11 | rural (not counted) |
| Water | 10 | — |

Product: `GHS-SMOD R2023A`, epoch 2020 (or 2025), 1 km. A WGS 84 version exists,
so it can be resampled onto our 1/120° grid with `method = "near"` in one step,
exactly as 03 does for the Copernicus layers. `GHS-POP` on the same grid gives
the number of people per cell, which is what turns the result into a risk
statement later (open question 5.2).

**Why population and not built area:** WNV risk is about people and about
*Culex pipiens*, which breeds in gardens, drains and storm water, i.e. in
residential areas — not in industrial estates, airports or greenhouses, all of
which are "built area" in a land-cover layer.

### Available right now: Esri built-up share (no download needed)

We already have `built_{year}.tif` (share of each 1 km cell, 2017–2023), and 01
already groups it into patches. A plain threshold is **not** enough: with
built ≥ 20 % and no patch rule, 1,871 separate "urban" patches appear in the
Doñana window, most of them hamlets and farm clusters. Adding a patch rule
sorts them:

| Definition (built ≥ 20 % cells, 8-connected) | Patches | Cells | P(day 5) |
|---|---|---|---|
| patch built area ≥ 1 km² | 1,871 | 68,212 | 0.074 |
| patch built area ≥ 5 km² (town and larger) | 417 | 55,493 | 0.061 |
| patch built area ≥ 20 km² (city) | 115 | 45,940 | 0.058 |

So as a stand-in:
- **urban** = contiguous patch of cells with ≥ 20 % built area whose total built
  area is ≥ 20 km² (city);
- **suburban** = the rest of a patch with ≥ 5 km² built area, plus cells of
  5–20 % built share adjoining one (the thinner edge of a town);
- everything below that is rural settlement and is reported separately, not as
  "urban".

These cut-offs are chosen to reproduce DEGURBA's intent with the layer we have.
They should be **calibrated against GHS-SMOD once it is downloaded**, and the
comparison reported — that is the honest way to use a land-cover proxy.

## 3. How to proceed

1. **Download GHS-SMOD and GHS-POP** (epoch 2020, 1 km, WGS 84) and bring them
   onto our grid — a short script in the style of 02/03. No credentials needed.
2. **Script 11 `urban_arrival.R`**: reads the day surfaces of 09 (per species)
   and 10 (community), the urban/suburban mask and the population grid, and
   writes per day:
   - `P_urban(n)`, `P_suburban(n)`, and the same per species;
   - the first day each passes the stated levels (e.g. 0.1 %, 1 %, 5 %);
   - the 10 urban patches with the highest probability, with name, distance from
     the wetland and population;
   - population-weighted exposure `sum(P(cell) × people(cell))`, which answers
     "how many people are where the birds are";
   - one figure: the community surface with urban areas outlined, plus a curve of
     `P_urban` per day and a bar chart of the first patches reached.
3. **Keep the species breakdown.** It is the interesting part: for Doñana the
   nearest urban cells with the most probability on day 5 are around
   −6.32, 36.84 (Sanlúcar de Barrameda / Chipiona, just across the Guadalquivir),
   and it is worth showing whether they are reached by the local duck or by the
   far-ranging stork, because the two imply very different control measures.

## 4. Two warnings to carry into the result

- **The habitat weighting works against urban arrival.** Each day the surface is
  multiplied by habitat suitability, and for wetland birds that is low in cities.
  So `P_urban` is suppressed by construction. The species that actually matter
  for WNV spillover are the *bridge* species that use both wetland and urban
  habitat (house sparrow, blackbird, magpie, pigeon). With only two wetland
  species in the test, this is invisible — it will not be once the full species
  list is in. Worth checking that the suitability maps really allow the bridge
  species into towns.
- **A bird in a city is not an outbreak.** The virus still needs a competent
  mosquito at the destination and a susceptible host. The urban arrival number
  is an upper bound on the bird side only, and should always be reported with
  that sentence attached (open questions 5.1, 5.2).

## 5. Added to the open questions

- Which definition is authoritative for the deliverable: GHS-SMOD (DEGURBA) or
  the built-area proxy?
- Which probability levels count as "reached"? That choice is arbitrary and must
  be stated in every figure rather than hidden in the code.
- Should the clock be the day the probability passes a level, or the expected
  number of infectious birds crossing 1 (step 2)?
