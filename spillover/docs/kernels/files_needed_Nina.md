---
output:
  pdf_document: default
  html_document: default
---
# Which kernel files we need, per species

> **Delivered 2026-12-17, and this request is closed.** What arrived is
> `9_distance_fits_parameters.csv` and `9_distance_fits_loo_comparison.csv` per
> species for 191 species (`spillover/data/kernels/`), not the whole-set summary
> and diagnostics tables asked for below. Nothing in the chain needs them, so
> they were not chased. Left here as the record of what was asked.


For Nina. 2026-12-16.

What we need is **one small table per species plus four tables for the whole
set** — on the order of a few MB per species.

---

## 1. Per species

| File | What we use it for |
|---|---|
| `Studies/{Genus_species}/7_migration/3_active_moves_cleaned_nsd.rds` | the raw daily distances |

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

