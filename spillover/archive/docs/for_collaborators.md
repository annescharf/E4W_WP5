---
title: "Where could the birds have carried it? — how the wetland-to-city dispersal
  analysis works"
author: "Anne K Scharf"
date: "2026-12-22"
output:
  html_document:
    df_print: paged
  pdf_document: default
---

# The question

A West Nile virus outbreak is detected among birds at a wetland. Where could the
birds of that wetland have carried the virus by the end of day 1, day 2, day 3 …?
And when does that reach a town?

The analysis answers this for any wetland, any starting date and any number of
days, and produces, for each day: a map of where the virus could be, a breakdown
of which bird species carries it how far, and the share of that spread that is in
urban and suburban areas.

---

# The analysis in steps

*The short version. Each point is expanded in the sections below.*

**Setting up the landscape**

- **Define the starting cells.** Take the Ramsar site, keep only its genuinely wet
  cells, on the same 1 km grid as the habitat suitability maps. Wet = seasonal or
  permanent water in the Copernicus 100 m land cover (2019). Starting probability
  in a cell is proportional to how much wet area it holds.
- **Prepare the urban layers.** Degree of urbanisation (urban / suburban / rural)
  and gridded population, resampled to the same grid, conserving the population
  total.

**Preparing each species**

- **Measure three things from the raw tracking data, per species**: how far the
  bird can plausibly go in a day (used to cut the unrealistic tail off the fitted
  distribution); how often it keeps the same night roost; and how far its roost
  actually moves over 1, 2, 3 … days — the last of these is the benchmark, not an
  input.
- **Build the daily kernel.** Turn the fitted distance distribution into
  probability mass per grid cell, isotropic, truncated at the measured limit, and
  mix in the measured "kept its roost" mass.
- **Decide how long each species runs.** From its latent period plus its
  infectious duration: 4 or 5 days depending on the species, rather than one
  length for all. Nobody is infectious on day 1 — the shortest latent period in
  the estimated parameters is 1.6 days.

**Spreading the virus, day by day**

- **Day 1.** Convolve the wetland start surface with the kernel, then weight by
  that species' habitat suitability for the relevant month — as a choice among
  the cells the bird could actually reach, not as a reweighting of the whole map.
- **Day n.** Repeat from the previous day's surface. The roost is moved first
  (mostly it does not move) and habitat suitability applies there; the day's
  excursion then radiates freely from the new roost. The map reported is the
  excursion — everywhere the bird could have been that day.
- **Check it against the birds.** Every run compares the modelled roost movement
  with the roost-to-roost displacement measured from the tracking data over the
  same number of days, and reports the ratio rather than tuning it away. A
  separate check, run whenever the kernels change, fails outright if the
  community median drifts out of tolerance.

**Combining species**

- **Weight each species by how much it can transmit that day** — zero while it
  is still latent, then the part of the day that falls inside its infectious
  window, multiplied by how likely that species is to become infectious at all
  and by how infectious it then is (its *competence*). In the weighted version,
  multiply in **how many of that species are at the wetland and how many of them
  carry the virus**: abundance × prevalence. Both versions carry the
  epidemiology; only the second carries abundance, and both are produced from the
  same run, so they can be compared directly.
- **Sum into a community surface** (where the virus most likely is) and an
  **envelope** (could *any* species have carried it here).
- **Attribute the spread**: each species' share of the probability per distance
  band from the wetland.

**Reading off the answer**

- **Urban arrival.** Per day: the share of the surface on urban, suburban and
  rural cells; which built-up areas are reached and how far away; and how many
  people live where the birds are. Reported at several probability levels, because
  there is no single arrival date.
- **Run summary.** One figure covering all species in the run: how far they get
  per day, how the model compares with the tracking data, and how much probability
  sits in built-up area.

**Two caveats carried throughout**

- The result is a **reachability** surface — where the virus could have got to,
  not where it is — because the tracking measures daily excursions from a roost,
  not net displacement.
- The **epidemiological values are real estimates but uncalibrated**: imputed
  viraemia curves at a 6 log₁₀ PFU/mL threshold (since 2026-12-22). They set run
  length and weights, so the ordering of species is usable and the absolute
  level is not.

---

# What goes in

**Bird movement.** Daily movement distances from GPS tracking, fitted per species
as a distance distribution. What the tracking measures is a bird's *daily
excursion*: the farthest it goes from its night roost and back during one day.
This is not a net displacement from one place to another, and that distinction
shapes the whole analysis — see "What the output means" below.

**Habitat suitability.** A monthly map per species, at 1 km resolution, giving how
suitable each cell is for that species. These come from the habitat suitability
models built in the parallel work package.

**Wetlands.** Ramsar sites, reduced to their genuinely wet parts: a protected-area
polygon contains a lot of dry land and often sea, and the birds start where the
water is. Starting probability within the site is proportional to how much wet
area each cell holds. The wet parts come from the Copernicus Global Land Service
100 m land cover, epoch 2019, aggregated to 1 km — chosen because it reports
*seasonal* water separately. That matters more than it sounds: the annual 10 m
land-cover product we used first misses seasonal marshes, so at Doñana it put the
starting cells on the coast and in the estuary rather than in the marismas, and
the two maps agree on less than a third of their cells. The price is that the
wetland is a single 2019 snapshot and no longer follows the outbreak year.

**Urban areas.** The EU/UN degree-of-urbanisation classification (GHS-SMOD):
urban centres and the urban clusters around them, with gridded population counts
so exposure can be expressed in people rather than in area.

**Epidemiology, for both versions.** Per species, from the estimated WNV
infection parameters: the probability of reaching infectious viraemia, how
infectious the bird then is, the latent period and the infectious duration. The
weighted version adds abundance at the site and infection prevalence.

---

# How the spread is computed

## The principle

A dispersal kernel says that a bird starting at a point is, by the end of the day,
at some distance from it with a known probability, in a random direction. The
obvious way to use this is simulation: scatter a thousand birds across the
wetland, move each one, see where they land, scatter a thousand more from there
for the next day.

We compute the exact answer instead. If the starting location is not a single
point but a probability surface — "the bird is somewhere in the wet part of this
wetland" — then the end-of-day probability surface is that starting surface
**convolved** with the kernel. The simulation estimates this quantity; the
convolution is the quantity itself.

```
surface after day n  =  normalise( ( surface after day n−1  ⊛  kernel )  ×  habitat suitability )
```

Each day the surface is spread by the kernel, weighted by how suitable the
landscape is, and renormalised. The next day starts from the result.

**One subtlety about the weighting, changed in December 2026.** Written as above,
the habitat weight is applied to the whole map at once and the whole map is then
rescaled. That sounds harmless but compounds: a cell twice as attractive as
another is twice as likely on day 1, four times by day 2, and so on, so by day 8
the surface says more about the ranking of the landscape than about where a bird
could have flown. Worse, it moves probability between places no bird could travel
between in a day — a good patch 200 km away can draw mass away from the wetland
simply by being good.

The weight is now applied **within each bird's own reach**. A bird that is
somewhere tonight picks among the cells it can actually get to tomorrow, in
proportion to how suitable those cells are; it cannot be moved to a better cell
outside its range. Every starting point keeps exactly its own share of the
probability and only redistributes it locally:

```
reachable suitability  =  habitat suitability  ⊛  kernel
surface after day n     =  normalise( ( surface after day n−1 ÷ reachable suitability )  ⊛  kernel  ×  habitat suitability )
```

Habitat suitability still decides where a bird settles each night, and the result
still sits on better-than-average habitat — but the preference stops accumulating.
At our test site the surface sits a constant amount above the suitability of what
it can reach from day 2 onwards, where previously that gap grew every day.

This **changed the numbers**. Measured as a controlled comparison — the same
species, the same site, the same settings, only the weighting changed — the share
of the probability on urban cells fell by 13 % on day 3 and by 51 % by day 8, and
the share on any built-up cell by 21 % to 44 %. The effect grows with the day,
which is what one would expect of something that had been compounding. The
earlier, higher figures were partly an artefact of probability being
redistributed across the map rather than flown there.

(Measured in December 2026 on an eight-day run, under the epidemiology of the
time. With the estimated parameters no species is propagated past day 5, so
these are figures from a run that cannot now be repeated — the direction is the
point, not the day-8 number.)

## Why not simulate

- **Simulation is noisy at any affordable number of birds.** Measured against the
  exact answer at our test site, over 20 repeats: a thousand simulated birds put
  35 % of the probability in the wrong place for a short-ranging species and 69 %
  for a wide-ranging one. You need on the order of a hundred thousand birds per
  species per day to get within a few per cent.
- **The noise compounds.** Re-scattering birds at the start of every day injects
  fresh error every day, and the errors accumulate over exactly the multi-day
  horizon the question is about.
- **Rare long flights are where the epidemiology lives.** A species with a
  heavy-tailed movement distribution has a small chance of a very long flight,
  and those are the events that introduce the virus somewhere new. With a thousand
  simulated birds, that tail is a few scattered dots that appear or vanish between
  runs. The convolution carries the whole tail, every day, deterministically.
- **Nothing arbitrary to defend.** No number of birds, no random seed, no "it
  looked stable at a thousand". The result is reproducible exactly.
- **It is faster.** One fast Fourier transform per species per day.

## The roost and the day's range

Because the tracking measures excursions from a roost rather than displacements,
the model keeps the two apart. Each day it first moves the bird's **roost** —
which for many species mostly means not moving it, since the birds are measured to
keep the same roost on a large share of days — and then applies the day's
**excursion** out from wherever that roost now is. The map reported for each day
is the excursion surface: everywhere the bird could have been during that day.

Treating the fitted distances as if they were displacements, and simply chaining
them, makes the roost itself wander at foraging speed and spreads the virus about
twice as fast as the tracked birds actually move.

---

# From one species to the community

Each species gives its own surface for each day. These are combined in two ways.

**The community surface** — the species-averaged probability — answers *where is
the virus most likely to be*.

**The envelope** — the highest single-species probability in each cell — answers
*could any species of this community have carried it here*. A cell is bright in
the envelope if even one species could plausibly have reached it.

Alongside the maps, a table gives each species' share of the spread by distance
band, which is what identifies the species that matter: typically a handful of
wide-ranging species carry everything beyond a few tens of kilometres, while
abundant short-ranging species dominate close to the wetland.

Species are weighted by **how much they can actually transmit on day *n***. Each
species has its own latent period and infectious duration, so each is propagated
for its own number of days — 4 for most, 5 for a few, where before every species
was run for a flat 5 — and its weight is 0 while it is still latent, rises on the
day the infectious window opens, and falls away when it closes. On top of that
fraction of a day comes how likely that species is to become infectious at all
and how infectious it then is. A bird keeps flying while it is latent, so the
surface propagates from day 1 and only the weight is switched on later:
infectiousness then starts wherever the bird has got to by then, not back at the
wetland. Nobody is infectious on day 1.

**The analysis is run twice, and the two answers differ.** The first version
weights each species only by its epidemiology, which answers *could the community
have carried it here* — the potential reach. The second also weights it by its
abundance at the wetland and the prevalence of infection in it, which answers
*where the infectious birds actually are*. At Doñana in July the weighted
community is far more concentrated: in a four-species test, 90 % of it lay within
1.2 km of the wetland on day 4, against 7.6 km in the first version, because the
far-ranging species that dominate it are scarce there. (Those distances were
measured in December 2026, before the estimated epidemiology replaced the
placeholder one; the contrast is the point, not the numbers.) Both belong in the
result; neither is the answer on its own.

Two things keep the weighted version provisional. Of the 99 species in the July
run, **29 have both an abundance and a prevalence**, so the rest carry weight
zero and are named rather than guessed at. And whether the abundance index is
comparable *between* species is unanswered (4.2) — the species ranking of the
weighted version rests on it. Host competence is no longer a third, separate
factor: since 2026-12-22 it comes from the estimated infection parameters as
*P·I* and sits inside the weight of **both** versions.

---

# Reaching the towns

For each day the analysis reports the share of the community surface that lies in
urban and in suburban cells, which built-up areas are reached and how far they
are from the wetland, and how many people live in the areas reached.

**There is no arrival date.** The probability of the virus being in a town rises
continuously from the first day anybody is infectious — at our test site some of
it is on built-up cells immediately, because there is a town a kilometre from the
wetland. Any statement
of the form "it reaches the city on day *n*" is really "the probability of it
being in the city passes *x* % on day *n*", and the level has to be stated. The
analysis reports several levels rather than picking one.

---

# What the output means

**It is a reachability surface, not a location.** Because the underlying
measurement is how far a bird ranges from its roost in a day, the chained result
says *where the virus could have got to*, not *where it is*. Every map should be
read and labelled that way.

**The maps are probabilities; the counts are an index, not birds.** Each day's
mapped surface sums to one across the map: it says where the infectious fraction
of the community could be, not how many birds that is. The weighted version also
produces an unnormalised surface that *is* additive — it can be summed over a
city and compared between days and sites — but its units are the units of the
abundance index, so it is an index of infectious birds per cell rather than a
number of birds. Turning it into birds needs the comparability question (4.2)
answered first.

**The epidemiological numbers are estimates, and uncalibrated.** Since
2026-12-22 the chain reads the estimated WNV infection parameters for 1597
species: the probability *P* of exceeding 6 log₁₀ PFU/mL, the latent period *L*,
the infectious duration *D* and the mean infectious intensity *I* (AUC above the
threshold ÷ *D*). Each species contributes *W = P·I·f* on each day, where *f* is
the fraction of the day inside *L … L+D*, so the window is never rounded to
whole days. They are load-bearing — they set how long each species is propagated
and how it is weighted. The curves are **imputed and uncalibrated**, so the
relative ordering of species is the usable part and the absolute level is not.
Over the 150 of the 191 kernel species the table covers, *L* is at least 1.72
days and *L+D* at most 4.23 (over the full delivery of 1597 species, 1.57 and
4.42), so no species is infectious on day 1 and none after day 5.

**Spread is validated against the birds themselves.** The modelled roost movement
is compared, every run, against the roost-to-roost displacement measured directly
from the tracking data over the same number of days. This comparison is reported
rather than tuned away, so the direction and size of the model's error is visible
in the output.

The comparison is genuinely out of sample beyond the first day: the roost-fidelity
figure is measured from one-day movements, so days 2 onwards are a prediction the
model has not been fitted to. Across all species and lags, the modelled 90th
percentile is 0.94 times the observed one — close, and if anything slightly
conservative — with about two thirds of all species-days within a factor of two
(485 out-of-sample species-lags, re-measured 2026-12-22 over lags 1–6; the
earlier 0.93 and "about half" were measured over lags 1–14, before the
estimated epidemiology shortened every run to at most 5 days). The
species that look too narrow are mostly birds whose observed roost movement is a
few hundred metres, which a 1 km grid cannot resolve either way. The ratio is
reported on every run, and a dedicated check — run when the kernels change rather
than on every site — stops with an error if the median leaves its tolerance band,
so the agreement cannot quietly degrade.

---

# Open questions

These are genuinely open and we would value your view. The four below are the
ones where your judgement would change what we build. The number after each is
its row in `open_questions.md`, the full register of what is undecided and what
the code does meanwhile — quote it in a reply and we can record your answer
against the right question.

**Should return-to-roost be modelled at all? (3.10)** The tracked birds keep the same
roost on a large share of days, and the model carries that fidelity explicitly:
the roost mostly stays put, and the day's excursion radiates from it. The
alternative is to let the bird's position move freely each day. Over five days
the two differ a great deal — with fidelity the spread stays anchored near the
wetland, without it the surface diffuses outward steadily. For: it is what the
tracking shows. Against: an infected bird may not behave like a healthy one,
fidelity measured over a year may not hold in the weeks after an outbreak, and a
precautionary product may want the wider answer. We can run it either way; which
is the more defensible assumption for a public-health deliverable?

**Is habitat suitability the right daily weight? (3.3)** A suitability map says where a
species *occurs*, not where it *lands* after a day's flight. Two parts of this we
have settled and would still welcome a challenge on: it applies to the choice of
night roost rather than to the day's excursion, and it acts within the bird's
reach rather than across the whole map. What remains open is whether an
occurrence map is the right thing to steer a daily landing at all.

**Which birds should be in the community? (4.11)** Only species with all of a movement
kernel, a habitat map, an abundance and epidemiological data — or everything with
a kernel and a map, with the missing pieces set aside? The data sets cover
different species, so the two answers give communities of different size and
composition.

**Does day 1 count from infection or from detection? (4.7)** A bird infected some days
before the outbreak was noticed has fewer infectious days left than the model
assumes.

Three more are open and more technical: what happens to birds that fly out over
the sea (3.4), how far into the tail of the movement distribution to go (2.2),
and whether the abundance index is comparable between species (4.2).

---

# Known limitations

The full list, kept in one place so that it cannot drift between documents, is in
`limitations.md`. In short: this is a **bird surface, not a risk map** (no
mosquitoes, no human exposure layer); it shows **how far the virus could have
been carried, not where the birds are**; only species with real tracking data are
in it; migration is deliberately excluded; there is one movement distribution per
species for the whole year and directions are uniform; the tracked populations
are often not the local ones; and the epidemiological parameters, though real
estimates since 2026-12-22, come from imputed and **uncalibrated** viraemia
curves, so species can be ranked against one another but the absolute level
cannot be read off.
