# Questions for the kernel developer

> *Folder and script names in this exchange predate the layout of 2026-12-21:
> `scripts_spillover/` is `spillover/scripts/`, `docs_spillover/` is
> `spillover/docs/`, and the chain referred to as `07`–`10` is today's 06
> (per species, day by day), 07 (the community surface) and 08/09 (urban
> arrival). The text is left as it was written.*
>
> *(The script numbers in this banner were themselves one renumbering out of
> date until 2026-12-28.)*

Revised 2026-12-15.

Context: the dispersal kernels feed the E4W spillover step. A WNV outbreak is
detected at a wetland; we ask how far the bird community of that wetland could
have carried the virus after day 1, 2, 3 ... Per species we spread a start
surface (the wet parts of the wetland) over a 1 km grid with the fitted
distance kernel, weight the result by the monthly habitat suitability map and
repeat for the next day (`scripts_spillover/07`–`10`). The kernel enters as a
**distance distribution per day**; direction is drawn uniformly.

Scope: **local movement only**. Migration is a separate question and is not
modelled here, so we use the fits with the migratory steps removed.

Tested with the two species in `kernels_test`; these questions came up doing
that, and before scaling to hundreds of species.

**Priority:** 🔴 blocks the model · 🟠 changes the results · ⚪ good to know.

---

## A. What the distances mean

- I reply below, but here you can find the pipline explanation in more details,
it's not fully up to date, but covers the basics:
https://github.com/kosmickizaborav/DISPERSAL/blob/main/Scripts/Pipeline_overview.qmd

1. 🔴 **What exactly is `sl_`?** The table has the day's start location
   (`x_1, y_1`), one location (`x_2, y_2, t_2`) and a median location
   (`x_2_med, y_2_med`). Is `sl_` the largest distance from the day's start
   reached during that day, or the distance to the next day's start?
   The multi-day chain needs the **net displacement from one day to the next**:
   if `sl_` is the farthest excursion, chaining it over 5 days overestimates the
   spread, because birds that fly out and come back are counted as having moved
   away. Which column, if either, gives net displacement?
   - there is no net displacement, the maximum and median distance are used for
   setting the scale of the movement - we originally picked maximum as representative of the 
   furthest zones that bird would reach during that day, and median is the median zone
   (we calculate the distances from the median night position to all folowwing day position
   and them pick the points that produce max and median distance). these distances are used 
   to fit the two types of kernels, they shouldn't be used as it is.
   - x_2, y_2, t_2 - are the coordinates that produced the maximum distance
   - x_2_med, y_2_med - are the coordinates that produced the minimum distance
   - x_1, y_1 - are the night location coordinates
2. 🔴 **What is `sl_median`?** Is it the distance from the start to the median
   location of the day? Which of the two would you recommend for simulating
   where a bird is after several days?
   - sl_median is the median distance that the bird reached during that day cycle - 
   we compute all the distances from the previous median night location, i.e. x_1, y_1
   and then save the median value
3. 🟠 **What is a "day"?** How is `day_cycle` defined: calendar day, 24 h window,
   or a night-to-night cycle? How are days with few fixes handled (`sl_n_locs`),
   and is there a minimum?
   - day_cycle is from NauticalDawn of one day to the NauticalDawn of the following, 
   if the night period is less than 10 hours, we would find Nadir and define the night
   limits as nadir -+ 5. each day_cycle is split like this in day and night periods
   and then the movement is calucated from the median night position to day locations
   (for diurnal species)
4. ⚪ **Units and parameterisation:** please confirm distances are in km and that
   the parameters follow R's conventions: gamma `shape = alpha, rate = beta`,
   Weibull `shape = alpha, scale = sigma`, half-Cauchy `scale = sigma`,
   lognormal `meanlog = mu, sdlog = sigma`.
   - distances fitted are in kilometers, the ones in the 6_distances folder are in 
   meters (the original calculations are in meters)

## B. Which fit to use

5. 🟠 **Migratory filter:** we use the `nsd_TRUE` fits (NSD-GAM filter applied,
   i.e. migratory steps removed, as in `Details_on_folders.odt`). Is that the
   right set for local movement around wetlands, and are those fits really free
   of migratory steps? (Small thing: the labels in `fin_str_map` in
   `Data_transfer_Anne.R` are the other way round from the document.)
   - not all migratory steps are removed in this way. it's not perfect, 
   there is another algorithm that we were exploring that seemed to pick out better
   the migration, but we didn't include it for the deliverable. 
   - In any case, if we want the scales of the movement, migration might not be 
   that problematic, because worst case we just get the upper limit of the movemnt
   capacity
6. 🟠 **Choosing the kernel when fits are close:** for *Ciconia nigra*
   (`nsd_TRUE_sl`), half-Cauchy and lognormal differ by only 6.4 in LOOIC, yet
   they differ a lot in the tail. Always take the top-ranked kernel, use a rule
   (e.g. prefer lognormal when ΔLOOIC < 10), or average the kernels with LOO
   weights? Could you supply such weights?
   - I am not sure, you should be able to access all the fit information from stan
7. 🔴 **Heavy tails and an upper limit:** the half-Cauchy draws distances of
   thousands of km, which is impossible in a day. We currently cut the kernel at
   its 99 % distance (388 km/day for *C. nigra*), which leaves a visible ring in
   the day-1 map. Should the cut-off be the largest observed step (661 km for
   *C. nigra*), a species-specific maximum (e.g. from flight speed × hours
   aloft), or should the fits themselves be truncated at the top?
   - I am not sure about this
8. 🟠 **Days without movement:** the fits are truncated at 50 m, so days with
   less movement are not represented. What share of days is that per species?
   Without it, the probability of simply staying in the wetland is missing, and
   the surfaces drift outward too fast. Could it be reported with each fit?
   - the decision to remove the days that didn't pass 50 meters was to eliminate the 
   potentially dead birds or anything alike, it sounds unrealistic that the bird didn't move
   at all, even if it stayed in the wetland. we were also thinking that the spatial grid
   we would always use is going to be anyways higher than 50 meters, so it seemed 
   adequate as the choice. 
9. ⚪ **Parameter uncertainty:** is the posterior median enough, or should we
   propagate uncertainty by sampling parameter sets? If the latter, a compact
   table of draws (say 500 per kernel) would be easier to use than the Stan CSVs.
   - that depends on what we want. 

## C. Is the data representative?

10. 🟠 **Season:** are the kernels pooled over the year? Daily distances probably
    differ between breeding, post-breeding and wintering, and outbreaks are
    seasonal (late summer). We already weight with monthly suitability maps, so
    seasonal or monthly kernels would fit straight in. Are they planned?
    - we can discuss this. but not planned as long as I know
11. 🟠 **Individuals:** how many individuals per species (*C. nigra*: 40), and are
    steps weighted per individual? Do a few birds with many tracking days
    dominate a fit? Is age, sex or breeding status recorded — juveniles may
    disperse much further, and they also matter most for WNV.
    - none of this is considered, they are fitted blidnly with the data we have it can be
    only one individual per species. all of these would be interesting and we 
    were entering loops regarding it, but in the end decided to go with the blindest one
12. ⚪ **Subsampling:** *Anas platyrhynchos* has `_subsampled_idx.rds`
    (10,000 of 23,167 steps). Why, and is the subsample random or stratified by
    individual? There is also `nsd_FALSE_sl_fit_list_fixed.rds` — which file is
    the right one?
    - they are random. I am sorry for the "fit_list_fixed.rds" it is a leftover of 
    me trying to fix the access the stan fits, with changing the root - once I realized
    it worked I did it on the fit_fist.rds, but evidently forgot to delete the trial file
    - so the correct one is fit_list.rds
13. 🟠 **Fix rate:** studies differ in GPS schedule. Does a lower fix rate shorten
    the measured daily maximum? Is that corrected, or at least recorded per study,
    so we know how comparable species are?
    - we didn't check this
14. 🟠 **Where the birds were tracked:** which regions do the tracked populations
    come from? Can a kernel fitted on, say, central European birds be used for a
    Mediterranean wetland like Doñana?
    - I don't know, our assumptions is that we are playing with the scales that 
    birds do not with the specific local behaviours. but yes, that is a question
    behind all of this analysis from the start. 

## D. Assumptions of the multi-day chain

15. 🟠 **Independence between days:** we assume each day's step is independent of
    the last, with a uniform direction. Real birds keep a heading and return to
    roosts. Is there information on persistence (direction or distance) between
    consecutive days, or on site fidelity? A simple number — the share of birds
    back within X km after n days — would already help.
    - we are exploring roost fidelity and return frequency, but I have nothing
    ready to share with you. if you want, you can access roost coordinates through
    the x_1 and y_2 and do some approximation. 
16. 🟠 **Does the kernel already contain habitat selection?** The fitted distances
    come from birds moving through real landscapes, so habitat is implicitly in
    them. We then multiply by a habitat suitability map each day, which may count
    habitat twice. Would you expect that to be a problem, and is there a way to
    separate "how far a bird can fly" from "where it chooses to land"?
    - I think it's okey to multiply, because the distance gives us a circle with 
    where the bird might be at that moment and the habitat suitability narrows the
    direction. I don't think it matters that the distances implicity hold the habitat, 
    we cannot access the scales of the movement without habitat anyways. 
17. 🟠 **Water crossing:** do the tracked birds cross open sea? Our surfaces
    currently redistribute any probability that lands on sea back onto land,
    which assumes birds avoid it. Is that supported by the tracks?
    - there are sea birds in the data. I don't know details of the individual tracks. 
18. 🔴 **Checking the chain:** could you provide observed net displacement after
    2, 3, ... 5 days from the tracking data (the distribution, or just the
    50/90/99 % quantiles per species)? That is the only direct way to check
    whether our day-by-day chaining matches reality, and it would settle
    questions 1 and 15 at the same time.
    - I don't have this sadly, I used to have calculations with different time
    interval, but they will not be ready for this deliverable. 

## E. Scaling to hundreds of species

19. 🔴 **Species without tracking data:** how will they get a kernel — related
    species, trait or body-mass models, guild averages? Will the source be marked
    per species, so we can report how much of a result rests on surrogates?
20. 🔴 **Species names:** which taxonomy? Our habitat maps use `Genus_species`
    with a synonym table (`HSM/data/species_name_synonyms.csv`), and the
    abundance tables use eBird taxonomy. Could you use one of those, or supply a
    matching table?
    - I use birdlife one. you can send me your list and I can run rename_to_birdlife and see
    what comes out
21. 🟠 **Delivery format:** ideally one table, one row per species × fit (season /
    filter / distance type) × kernel, with: species, fit_id, kernel, **one column
    per parameter** (not a text string), posterior median and 95 % interval,
    LOOIC, ΔLOOIC, LOO weight, max R-hat, divergences, number of steps, number of
    individuals, share of days under 50 m, largest observed distance, and kernel
    source (tracked or surrogate). Then the Stan objects are not needed at all —
    and nor is the path-rewrite step, which overwrites the `.rds` files.
    - I will send you these!
22. ⚪ **Quality flags:** which thresholds count as a failed fit (R-hat,
    divergences, Pareto-k), and how will failures be marked in the table?
    - I didn't have any chance to discuss the quality of the fits with Fede or Guille
    neither I have looked it up yet. I've been just setting things to run as they were
    set up. 

---

## What we assume meanwhile

So the code runs, it currently assumes: `sl_` is a daily step; maximum daily
distance (`sl_`) rather than median; the kernel with the lowest LOOIC;
posterior medians; cut-off at the 99 % distance; no stationary days; one kernel
for the whole year; days independent with uniform direction. Every one of these
is listed above, and each can be changed in one place
(`scripts_spillover/00_settings.R`).
