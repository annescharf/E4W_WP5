---
title: "Where could the birds have carried it? — how the wetland-to-city dispersal
  analysis works"
author: "Anne K Scharf"
date: "2026-12-21"
output:
  html_document:
    df_print: paged
  pdf_document: default
---

> **ARCHIVED.** Renamed and rewritten as `../for_collaborators.md` on
> 2026-12-21, which is the live version. Its statement that the epidemiological
> values are simulated placeholders stopped being true on 2026-12-22, when the
> estimated WNV infection parameters replaced them. Left here as it was written.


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
- **Decide how long each species runs.** From its incubation time plus infectious
  period: currently 3 to 10 days depending on the species, rather than one length
  for all.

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
  same number of days. The ratio is reported, not tuned away, and a run fails
  outright if the agreement degrades.

**Combining species**

- **Weight each species by whether it can transmit that day** — 0 while
  incubating, on during its infectious window. Abundance, prevalence and
  competence are still to be added.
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
- The **epidemiological values are simulated placeholders**. They now set run
  length and weights, so results that depend on them are not yet reportable.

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

**Epidemiology, for the weighted version.** Per species: abundance at the site,
infection prevalence, probability of transmitting, incubation time and duration of
the infectious period.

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

Species are weighted by **whether they can actually transmit on day *n***. Each
species has its own incubation time and infectious period, so each is propagated
for its own number of days — currently 3 to 10, where before every species was run
for a flat 5 — and its weight is 0 while it is still incubating, rises on the day
the infectious window opens, and falls away when it closes. A bird keeps flying
while incubating, so the surface propagates from day 1 and only the weight is
switched on later: infectiousness then starts wherever the bird has got to by
then, not back at the wetland. Abundance, prevalence and competence are the
remaining factors of the weight and are not yet included.

---

# Reaching the towns

For each day the analysis reports the share of the community surface that lies in
urban and in suburban cells, which built-up areas are reached and how far they
are from the wetland, and how many people live in the areas reached.

**There is no arrival date.** The probability of the virus being in a town rises
continuously from day 1 — at our test site some of it is on built-up cells
immediately, because there is a town a kilometre from the wetland. Any statement
of the form "it reaches the city on day *n*" is really "the probability of it
being in the city passes *x* % on day *n*", and the level has to be stated. The
analysis reports several levels rather than picking one.

---

# What the output means

**It is a reachability surface, not a location.** Because the underlying
measurement is how far a bird ranges from its roost in a day, the chained result
says *where the virus could have got to*, not *where it is*. Every map should be
read and labelled that way.

**It is a probability, not a count.** Each day's surface sums to one across the
map. It says where the infectious fraction of the community could be, not how
many birds that is; that needs the abundance and prevalence terms, which are not
in yet.

**The epidemiological numbers are placeholders.** Incubation times and infectious
periods are currently simulated values of the right order of magnitude, not
literature or measured values. They are now load-bearing — they set how long each
species is propagated and how it is weighted — so no number that depends on them
should be reported until they are replaced.

**Spread is validated against the birds themselves.** The modelled roost movement
is compared, every run, against the roost-to-roost displacement measured directly
from the tracking data over the same number of days. This comparison is reported
rather than tuned away, so the direction and size of the model's error is visible
in the output.

The comparison is genuinely out of sample beyond the first day: the roost-fidelity
figure is measured from one-day movements, so days 2 onwards are a prediction the
model has not been fitted to. Across all species and lags, the modelled 90th
percentile is 0.93 times the observed one — close, and if anything slightly
conservative — with about half of all species-days within a factor of two. The
species that look too narrow are mostly birds whose observed roost movement is a
few hundred metres, which a 1 km grid cannot resolve either way. A run stops with
an error if this agreement degrades, so the check cannot be passed silently.

---

# Open questions

These are genuinely open and we would value your view.

**Should return-to-roost be modelled at all?** The tracked birds keep the same
roost on a large share of days, and the model currently carries that fidelity
explicitly: the roost mostly stays put, and the day's excursion radiates from it.
The alternative is to ignore roost fidelity and let the bird's position move
freely each day. The two give very different answers over five days — with
fidelity the spread is much slower and stays anchored near the wetland, without it
the surface diffuses outward steadily. The case for keeping it is that it is what
the tracking data shows. The case against is that an infected bird's behaviour
during viraemia may not resemble a healthy bird's, that roost fidelity measured
over a whole year may not hold in the weeks after an outbreak, and that for a
precautionary risk product the faster, wider answer may be the more useful one.
We can run it either way; which is the more defensible assumption for a
public-health deliverable?

**Is habitat suitability the right daily weight?** A suitability map says where a
species *occurs*, not where it *lands* after a day's flight. Two parts of this we
have now settled, and would still welcome a challenge on: it applies to **the
choice of night roost** rather than to the day's excursion, and it acts **within
the bird's reach** rather than across the whole map (see "The principle" above for
why the second matters). What remains open is the first question — whether an
occurrence map is the right thing to steer a daily landing at all.

**What happens to birds that fly out over the sea or off the map?** They are
currently treated as if they had not gone there, and their probability is spread
over the remaining land. The alternative is to treat them as lost to the system.

**How far into the tail of the movement distribution should we go?** The fitted
distributions for wide-ranging species have tails that imply flights no bird makes
in a day, so they have to be cut somewhere. Where the cut goes barely matters for
compact species and matters a great deal for the wide-ranging ones — which are
exactly the species that carry the virus furthest.

**Is the abundance index comparable between species, or only within a species?**
If only within, the weighted community sum needs a conversion before it means
anything.

**Does day 1 count from infection or from detection?** A bird infected some days
before the outbreak was noticed has fewer infectious days left than the model
assumes.

---

# Known limitations

- **Only species with tracking data are modelled.** There are no surrogate kernels
  borrowed from related species, body mass or guild averages; a species without
  tracking data simply does not appear in the community.
- **Local movement only.** Migration is deliberately excluded — migratory steps
  are filtered out of the fits — so this is about the weeks after an outbreak, not
  about seasonal transport along flyways.
- **One movement distribution per species for the whole year.** Distances differ
  by season, and outbreaks are a late-summer phenomenon; only the habitat
  suitability varies by month.
- **Directions are uniform.** Real birds hold a heading; the fits give distance
  only, so the kernel is circular.
- **The tracked populations are not always the local ones.** For some species most
  of the tracking comes from a different part of Europe than the outbreak site,
  and we assume the movement scales transfer.
