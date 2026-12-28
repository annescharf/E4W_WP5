# Questions for the kernel developer

> *Folder and script names in this exchange predate the layout of 2026-12-21:
> `scripts_spillover/` is `spillover/scripts/`, `docs_spillover/` is
> `spillover/docs/`, and the chain referred to as `07`–`10` is today's 06
> (per species, day by day), 07 (the community surface) and 08/09 (urban
> arrival). The text is left as it was written.*
>
> *(The script numbers in this banner were themselves one renumbering out of
> date until 2026-12-28.)*

Revised 2026-12-15. **Answered by Nina:** [`answers_Nina.md`](answers_Nina.md)
(written as `kernel_questions_answer_Nina.md`; the files were renamed with the
folder on 2026-12-21).
What those answers settle, and what is still open, is audited in
[`audit.md`](audit.md) (written as `kernel_answers_audit.md`) — read that one
first.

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

1. 🔴 **What exactly is `sl_`?** The table has the day's start location
   (`x_1, y_1`), one location (`x_2, y_2, t_2`) and a median location
   (`x_2_med, y_2_med`). Is `sl_` the largest distance from the day's start
   reached during that day, or the distance to the next day's start?
   The multi-day chain needs the **net displacement from one day to the next**:
   if `sl_` is the farthest excursion, chaining it over 5 days overestimates the
   spread, because birds that fly out and come back are counted as having moved
   away. Which column, if either, gives net displacement?
2. 🔴 **What is `sl_median`?** Is it the distance from the start to the median
   location of the day? Which of the two would you recommend for simulating
   where a bird is after several days?
3. 🟠 **What is a "day"?** How is `day_cycle` defined: calendar day, 24 h window,
   or a night-to-night cycle? How are days with few fixes handled (`sl_n_locs`),
   and is there a minimum?
4. ⚪ **Units and parameterisation:** please confirm distances are in km and that
   the parameters follow R's conventions: gamma `shape = alpha, rate = beta`,
   Weibull `shape = alpha, scale = sigma`, half-Cauchy `scale = sigma`,
   lognormal `meanlog = mu, sdlog = sigma`.

## B. Which fit to use

5. 🟠 **Migratory filter:** we use the `nsd_TRUE` fits (NSD-GAM filter applied,
   i.e. migratory steps removed, as in `Details_on_folders.odt`). Is that the
   right set for local movement around wetlands, and are those fits really free
   of migratory steps? (Small thing: the labels in `fin_str_map` in
   `Data_transfer_Anne.R` are the other way round from the document.)
6. 🟠 **Choosing the kernel when fits are close:** for *Ciconia nigra*
   (`nsd_TRUE_sl`), half-Cauchy and lognormal differ by only 6.4 in LOOIC, yet
   they differ a lot in the tail. Always take the top-ranked kernel, use a rule
   (e.g. prefer lognormal when ΔLOOIC < 10), or average the kernels with LOO
   weights? Could you supply such weights?
7. 🔴 **Heavy tails and an upper limit:** the half-Cauchy draws distances of
   thousands of km, which is impossible in a day. We currently cut the kernel at
   its 99 % distance (388 km/day for *C. nigra*), which leaves a visible ring in
   the day-1 map. Should the cut-off be the largest observed step (661 km for
   *C. nigra*), a species-specific maximum (e.g. from flight speed × hours
   aloft), or should the fits themselves be truncated at the top?
8. 🟠 **Days without movement:** the fits are truncated at 50 m, so days with
   less movement are not represented. What share of days is that per species?
   Without it, the probability of simply staying in the wetland is missing, and
   the surfaces drift outward too fast. Could it be reported with each fit?
9. ⚪ **Parameter uncertainty:** is the posterior median enough, or should we
   propagate uncertainty by sampling parameter sets? If the latter, a compact
   table of draws (say 500 per kernel) would be easier to use than the Stan CSVs.

## C. Is the data representative?

10. 🟠 **Season:** are the kernels pooled over the year? Daily distances probably
    differ between breeding, post-breeding and wintering, and outbreaks are
    seasonal (late summer). We already weight with monthly suitability maps, so
    seasonal or monthly kernels would fit straight in. Are they planned?
11. 🟠 **Individuals:** how many individuals per species (*C. nigra*: 40), and are
    steps weighted per individual? Do a few birds with many tracking days
    dominate a fit? Is age, sex or breeding status recorded — juveniles may
    disperse much further, and they also matter most for WNV.
12. ⚪ **Subsampling:** *Anas platyrhynchos* has `_subsampled_idx.rds`
    (10,000 of 23,167 steps). Why, and is the subsample random or stratified by
    individual? There is also `nsd_FALSE_sl_fit_list_fixed.rds` — which file is
    the right one?
13. 🟠 **Fix rate:** studies differ in GPS schedule. Does a lower fix rate shorten
    the measured daily maximum? Is that corrected, or at least recorded per study,
    so we know how comparable species are?
14. 🟠 **Where the birds were tracked:** which regions do the tracked populations
    come from? Can a kernel fitted on, say, central European birds be used for a
    Mediterranean wetland like Doñana?

## D. Assumptions of the multi-day chain

15. 🟠 **Independence between days:** we assume each day's step is independent of
    the last, with a uniform direction. Real birds keep a heading and return to
    roosts. Is there information on persistence (direction or distance) between
    consecutive days, or on site fidelity? A simple number — the share of birds
    back within X km after n days — would already help.
16. 🟠 **Does the kernel already contain habitat selection?** The fitted distances
    come from birds moving through real landscapes, so habitat is implicitly in
    them. We then multiply by a habitat suitability map each day, which may count
    habitat twice. Would you expect that to be a problem, and is there a way to
    separate "how far a bird can fly" from "where it chooses to land"?
17. 🟠 **Water crossing:** do the tracked birds cross open sea? Our surfaces
    currently redistribute any probability that lands on sea back onto land,
    which assumes birds avoid it. Is that supported by the tracks?
18. 🔴 **Checking the chain:** could you provide observed net displacement after
    2, 3, ... 5 days from the tracking data (the distribution, or just the
    50/90/99 % quantiles per species)? That is the only direct way to check
    whether our day-by-day chaining matches reality, and it would settle
    questions 1 and 15 at the same time.

## E. Scaling to hundreds of species

19. 🔴 **Species without tracking data:** how will they get a kernel — related
    species, trait or body-mass models, guild averages? Will the source be marked
    per species, so we can report how much of a result rests on surrogates?
20. 🔴 **Species names:** which taxonomy? Our habitat maps use `Genus_species`
    with a synonym table (`HSM/data/species_name_synonyms.csv`), and the
    abundance tables use eBird taxonomy. Could you use one of those, or supply a
    matching table?
21. 🟠 **Delivery format:** ideally one table, one row per species × fit (season /
    filter / distance type) × kernel, with: species, fit_id, kernel, **one column
    per parameter** (not a text string), posterior median and 95 % interval,
    LOOIC, ΔLOOIC, LOO weight, max R-hat, divergences, number of steps, number of
    individuals, share of days under 50 m, largest observed distance, and kernel
    source (tracked or surrogate). Then the Stan objects are not needed at all —
    and nor is the path-rewrite step, which overwrites the `.rds` files.
22. ⚪ **Quality flags:** which thresholds count as a failed fit (R-hat,
    divergences, Pareto-k), and how will failures be marked in the table?

---

## What we assume meanwhile

> **Snapshot of 2026-12-15; do not read as current.** Several of these have been
> decided since and some are no longer what the code does (the tail cut-off, for
> one, is now the empirical 99.9 % of observed steps, not the 99 %). The live
> list is `spillover/docs/open_questions.md`, with the settled ones in
> `spillover/docs/answered_questions.md` (they moved there on 2026-12-28; the
> first build's own settled list is in `spillover/archive/docs/`). Left as
> written, as the record.

So the code runs, it currently assumes: `sl_` is a daily step; maximum daily
distance (`sl_`) rather than median; the kernel with the lowest LOOIC;
posterior medians; cut-off at the 99 % distance; no stationary days; one kernel
for the whole year; days independent with uniform direction. Every one of these
is listed above, and each can be changed in one place
(`scripts_spillover/00_settings.R`).
