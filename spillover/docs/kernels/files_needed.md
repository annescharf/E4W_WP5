# Which kernel files we need, per species

For Nina. 2026-12-16.

> **Delivered 2026-12-17, and this request is closed.** What arrived is
> `9_distance_fits_parameters.csv` and `9_distance_fits_loo_comparison.csv` per
> species for 191 species (`spillover/data/kernels/`), not the whole-set summary
> and diagnostics tables asked for below. Nothing in the chain needs them, so
> they were not chased. Left here as the record of what was asked.


**The short version: please do not send the Stan fit objects.** For the two test
species `kernels_test` is 31 GB, and 32 GB of that is `9_distance_fits/*.rds`,
which our pipeline never opens. For a few hundred species that would be several
terabytes and would not tell us anything the summary tables do not already.

What we need is **one small table per species plus four tables for the whole
set** — on the order of a few MB per species.

---

## 1. Per species

| File | What we use it for | Size, test species |
|---|---|---|
| `Studies/{Genus_species}/7_migration/3_active_moves_cleaned_nsd.rds` | the raw daily distances | 2.4–6.0 MB |

This one file does a lot of work for us, so it is the one we really cannot do
without:

- `sl_`, `sl_median`, `migration_nsd` → the **largest observed non-migratory
  step per species**, which is how we now cap the heavy tail of the fitted
  kernel (your Q7: nobody had a rule, so we take the data's own maximum);
- `x_1, y_1` with `individual_local_identifier` and `day_cycle_1` → the
  **roost-to-roost displacement** and **roost fidelity** we approximate
  ourselves, following your suggestion on Q15. This is also our only check that
  the day-by-day chaining is realistic (your Q18);
- `individual_local_identifier` → how many birds a kernel rests on, and whether
  a few dominate it (for *Ciconia nigra* the top 5 of 40 birds hold 51 % of the
  steps, so we want to flag this per species);
- `x_1, y_1` → which regions the tracked population comes from (your Q14).

Two small things about these files as they are now:

- despite the `.rds` extension they are **CSV text**, so `readRDS()` fails on
  them — either is fine for us, we just need to know which;
- distances in them are in **metres** while the fits are in **km**, as you said.
  A note in the file or a consistent unit would remove one chance to get it
  wrong across hundreds of species.

## 2. Once for the whole set

| File | What we use it for |
|---|---|
| `9_distance_fits_summary.csv` | the fitted parameters per species × `fit_id` × kernel, plus `looic` and `delta_looic` — this is what 07–10 actually read |
| `9_distance_fits_diagnostics.csv` | `median`, `q5`, `q95`, `rhat`, `ess_bulk`, `ess_tail`, `n_divergent` per parameter — our parameter uncertainty (your Q9) and our fit-quality filter (your Q22) come from here, not from the Stan objects |
| `9_distance_fits_loo_comparison.csv` | `elpd_diff`, `se_diff` — for deciding between kernels when the ranking is close (your Q6) |
| the **parameter table you offered in Q21** | if it carries one column per parameter, the number of steps, the number of individuals and the kernel source, it replaces all three of the above |

The `..._fits_overlay.png` files are useful for eyeballing a fit, but they are
not needed for the pipeline — send them only if they are cheap to include.

## 3. Species list and naming

We are limiting the analysis to **species that have a kernel fitted from real
tracking data**. There will be no surrogate kernels from related species or
body mass; species without tracking data simply drop out of the community. It
is a real limitation of the deliverable and we will state it as one, but it is
better than a result that rests on invented kernels.

So what we need alongside the files is simply **the list of species you have
fits for**, in BirdLife names. We will send you our own list to run through
`rename_to_birdlife`, and match on the result.

## 4. Still open on your side

Not file requests, but the two things still blocking us:

- **Fit quality (your Q22).** Once you, Fede and Guille agree what counts as a
  failed fit, we will apply it as a filter. Until then we keep every fit and
  flag high `rhat` or non-zero `n_divergent` in our own output.
- **Fix rate (your Q13).** If the GPS schedule per study is recorded anywhere,
  we would like it. A coarser schedule shortens the measured daily maximum, so
  without it we cannot tell whether two species differ biologically or only in
  how they were tracked.
