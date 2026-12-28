---
title: "Spillover model — what it does not do"
author: "Anne K Scharf"
date: "2026-12-21"
output:
  html_document:
    df_print: paged
---

# What the model does not do

One list, so that the limitation stated to a partner, written in a figure caption
and carried in the deliverable is the same sentence. A limitation is something we
have **decided to live with**; something still to be decided is an entry in
[`open_questions.md`](open_questions.md) instead, and several of these have one
(the number is given).

---

## What the output is, and is not

- **It is a reachability surface, not a position.** The fitted distances are
  excursion radii from the night roost, so a day surface says how far the virus
  *could* have been carried by day *n*, not where the birds are (kernel
  developer, 2026-12-16).
- **It is a bird surface, not a risk map.** No mosquitoes: where the virus can
  actually be passed on also depends on the vector, and on temperature (5.1).
- **No human exposure layer.** Population, horses and poultry are not in the
  product (5.2).
- **The envelope is not a probability distribution.** It is the highest
  single-species value per cell and tends to be one wide-ranging bird.
- **The absolute surface is an index, not a count.** Its units are the units of
  the weights — the eBird abundance index — until question 4.2 is answered.
- **"The virus reaches the city on day n" does not exist.** There is only a
  rising probability; every statement must name the level that counts as reached
  (5.5).

## Which birds are in it

- **Only species with a kernel fitted from real tracking data.** No surrogate
  kernels from related species, body mass or guild means: a species without
  tracking data does not appear in the community (decided 2026-12-16).
- **Which species are in the community depends on the weighting**, and that is
  not yet a decision (4.11): 99 species with a kernel and a suitability map, 29
  of them with abundance and prevalence. Epidemiology no longer narrows the set —
  the estimated WNV parameters cover all 99 — and competence is not a filter any
  more, being part of every weighting since 2026-12-22.
- **A species can be dropped for having no habitat at the site** even though
  eBird says it is there, because the suitability maps are range-masked (3.11).
- **Fits are blind to individual, age and sex,** and some are carried by a few
  birds — the top five black storks hold 51 % of the steps. There is no
  per-species reliability flag yet (2.8).
- **The tracked populations are often not the local ones.** 86 % of the mallard
  tracking is central/eastern European and none Iberian; we assume the movement
  scales transfer (2.9).
- **Species naming is not reconciled** across suitability maps, abundance tables
  and kernels; four species are **dropped from every run by their spelling
  alone** — *Larus ridibundus*, *L. melanocephalus*, *L. genei* and
  *L. audouinii*, which the maps, the abundance tables and the viraemia curves
  file under *Chroicocephalus* / *Ichthyaetus* (6.1). (Corrected 2026-12-23:
  this entry said they were double-counted. Checked on the files — no suitability
  map exists under the *Larus* spelling, so `kernel_species()` never picks them
  up: 99 of the 191 kernel species have a July 2025 map, 103 would have one with
  the synonyms applied.)

## What the movement model leaves out

- **Local movement only.** Migratory steps are filtered out of the fits by
  design, so this is about the weeks after an outbreak, not seasonal transport
  along flyways.
- **One movement distribution per species for the whole year.** Distances differ
  by season and outbreaks are a late-summer phenomenon; only the habitat
  suitability varies by month (answered 2.5: seasonal kernels are not planned).
- **Directions are uniform.** The fits give distance only, so the kernel is
  circular; real birds hold a heading (3.1).
- **Birds start at the centre of a start cell**, not at a random point in it,
  which overstates how much probability is still in the start cell on day 1 —
  measured at 0.27 against 0.21 for the mallard, about 25 % too high (3.8).
- **The modelled chain is narrower than the birds.** Against the observed
  roost-to-roost displacement the modelled reach is 0.76 (mallard) and 0.41
  (stork) of it by day 5. The model has deliberately **not** been tuned to close
  the gap, because the benchmark is not clean enough to tune against
  (`validation.md` §5).
- **q90 is blind for high-fidelity species**, whose probability never leaves the
  start cells (3.12).

## What the landscape leaves out

- **The wet parts are a single 2019 epoch** (PROBA/CGLS). The wetland cannot be
  matched to the outbreak year, and there is no dry-year / wet-year contrast
  (accepted 2026-12-20; the alternative put the start cells on the coast).
- **Habitat suitability is an occurrence map used as a landing weight.** Whether
  that is the right quantity at all is open (3.3); that it does not double-count
  the habitat already in the kernels was confirmed by the kernel developer
  (answered 3.2).
- **Probability that lands on sea or off the map is redistributed**, not treated
  as lost. On the weighted roost step the normalisation works within what each
  origin can reach, so no mass is put on an undefined cell; on the reach surface
  2–8 % per species per day lands there at Doñana and is spread over the rest
  (3.4). The 9.7 % / 22 % figures in `validation.md` §6 are from the older,
  globally normalised scheme and do not describe the current code.
- **The grid is lat/lon.** The kernel matrix assumes constant cell size around the
  site; the Doñana day-5 surface already reaches 48° N, where cells are ~20 %
  narrower than assumed. This blocks a Europe-wide run (6.4).

## What is uncertain, and what it costs to run

- **The epidemiology is real but uncalibrated** (since 2026-12-22).
  `01_epi_parameters.R` reads the estimated WNV infection parameters —
  probability of exceeding 6 log₁₀ PFU/mL, latent period, infectious duration,
  mean infectious intensity — and the chain weights each species by
  *W = P·I·f* per day, as the delivery's `details_table.txt` prescribes. The
  curves are imputed and uncalibrated, so the **ordering** of species is the
  usable part and the absolute level is not; every figure says so. Nothing in
  the chain is simulated any more (4.5 and 4.4 answered, 4.6 still open).
- **Compute is hours, not minutes.** 100 species × 5 days at one site took 57
  minutes; Europe-wide across sites and months is firmly an HPC job, and no HPC
  script is written without asking first (6.5).
- **Storage** is about 1100 rasters and 3 GB per run folder (measured on the
  74-species, 10-day Doñana runs `rc3b151` and `r565fb5`), and a site collects
  several run folders. At 99 species × 5 days a folder will be smaller.
