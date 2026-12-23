# Three decisions due now that the full kernel set is here

> **ARCHIVED.** The three decisions were taken on 2026-12-19 and implemented; the
folder and script names below predate the layout of 2026-12-21 (`data_spillover/`,
"05 (was 07b)"). Left here as it was written, as the record.

**DECIDED 2026-12-19 (user): all three as recommended below, and implemented.**
> 1. `tail_rule` stays `quantile_obs` at 99.9 %, and the truncated mass is now a
>    reported column (`mass_truncated`) in the statistics of 05 (was 07b) and 09.
> 2. `kernel_pick` stays `"best"` (lowest LOOIC); `read_fits()` additionally
>    carries `second_kernel` and `delta_looic_second`, 05 (was 07b) prints the species
>    where the two best families are within 4 LOOIC, and both columns are in the
>    05 (was 07b) and 09 statistics. The best-vs-runner-up sensitivity run stays a paper
>    task, not a report task.
> 3. Every run writes into `data_spillover/kernels/{region}/{run_hash}/` with a
>    `run_settings.csv` beside it, and 04 (was 07a) into
>    `data_spillover/kernels/step_stats/{step_hash}/`. Scripts 09, 10 and 12
>    write into the same run folder; 12's results moved there from the urban
>    folder, which now holds only 11's downloaded layers.
>
> Also decided 2026-12-19: the kernels stay the **maximum** daily distance
> (`sl_var = "sl_max"`). Mixing the median and maximum fits was considered and
> set aside: the maximum is not a rare event (every day cycle has one), so a
> mixture weight would describe time spent out at the far end, which the
> delivered tables cannot measure - it needs the within-day distances from the
> kernel developer.

Written 2026-12-19, after the switch to `Data_kernels` (191 species, 100 of them
with a June 2025 suitability map) and an independent review of the three `00_`
scripts. Each section gives the numbers measured on those 100 species, the
options, and a recommendation. Nothing here is implemented — the scripts run on
the current defaults until you decide.

Related: `open_questions.md` 2.2, `answered_questions.md` 4.10, `kernel_answers_audit.md`.

---

## 1. Where to cut the fitted kernel's tail (`tail_rule`)

**Why it has to be decided.** The fitted families are unbounded: 33 of the 100
species pick a half-Cauchy, which draws distances impossible in a day. Every
surface therefore has a cut-off, and the cut-off sets both the realism and the
cost: the kernel matrix grows with the square of the radius.

**Measured on the 100 run species** (maximum daily distance, migratory steps
removed):

| rule | window radius, median | maximum | largest matrix |
|---|---|---|---|
| `quantile_obs` (99.9 % of observed steps, current default) | 370 km | 1209 km (*Numenius phaeopus*) | 2805 × 2611 ≈ 7.3 M cells |
| `max_observed` (largest observed non-migratory step) | 634 km | 1685 km | ≈ 14.2 M cells |

The ratio of the two is median 1.48 but reaches 9.8, i.e. for some species the
maximum is a lone outlier (the mallard: 278 km against a 99.9 % of 74 km) while
for others the tail is real and the choice barely matters.

**The honesty cost either way.** Truncated mass is renormalised *inward*: cutting
a tail does not delete those long jumps, it converts them into probability near
home. So the cut has to be reported, not just made.

**Recommendation: keep `quantile_obs` at 99.9 %**, and report the truncated mass
per species in the stats CSV (one new column; `05 (was 07b)` already computes the exact
mass within the radius). Reasons: it is data-based and species-specific like
`max_observed`, it is not hostage to a single outlier, and it halves the median
window. The one thing `max_observed` has going for it — "we never claim a bird
went further than one was ever seen to go" — is weakened by the fact that the
largest step is itself often a filter failure (see §3).

**Already done:** the figure captions now print the rule actually used
(`tail_rule_label()`), so this setting can no longer be contradicted by a caption,
whichever way you decide.

---

## 2. Which kernel family, when LOO cannot tell them apart (`kernel_pick`)

**Current behaviour:** lowest LOOIC wins, full stop. That gives
lognormal 53, **half-Cauchy 33**, gamma 7, weibull 5, exponential 2.

**The problem.** For **10 of the 100 species the runner-up is within 4 LOOIC**
(16 within 10) — the delivered comparison file flags exactly these with
`diag_diff = "|elpd_diff| < 4"`, i.e. the fitters themselves call the difference
not significant. The choice nevertheless moves the tail by a factor of 2–4:

| species | best | runner-up | Δ LOOIC | q99 best | q99 runner-up |
|---|---|---|---|---|---|
| *Pelecanus onocrotalus* | lognormal | hcauchy | 1.1 | 161 km | 326 km |
| *Columba livia* | lognormal | hcauchy | 1.3 | 31 km | 87 km |
| *Tadorna ferruginea* | hcauchy | lognormal | 2.2 | 147 km | 46 km |
| *Turdus iliacus* | hcauchy | lognormal | 3.2 | 23 km | 5 km |
| *Dendrocygna bicolor* | lognormal | hcauchy | 3.6 | 46 km | 102 km |

So for 10 species the spread of the virus is decided by a difference the fit
itself says is noise — and in half of those cases it is decided *in favour of*
the half-Cauchy whose tail we then spend §1 cutting.

**Options**

1. *Keep lowest LOOIC.* Simple, defensible, already what the delivery ranks.
2. *Tie-break towards the lighter tail:* if the runner-up is within 4 LOOIC,
   take the family with the smaller 99 % distance. Removes the "noise decides
   the tail" problem and reduces half-Cauchy picks, at the price of a rule we
   invented.
3. *Carry both through:* run the community with best and runner-up for the 10
   species and report the spread as an uncertainty band.

**Recommendation: option 1 for the report, plus the runner-up margin in the
stats CSV** (`second_kernel`, `delta_looic_second`), and option 3 as a sensitivity
check for the paper. Changing the selection rule is a modelling decision that
should be visible in the methods, not buried in a default; but a reader must be
able to see which species were coin flips. Worth asking the kernel developer
which family they would pick in a tie — they fitted them.

---

## 3. Output naming, so two settings cannot be mixed in one result

**The hazard, confirmed.** Everything 05 (was 07b)/09/10/12/10 writes is keyed on
`fit_id` (= `nsd_filter` + `sl_var`) and the HSM set and month. A rerun with a
different `tail_rule`, `tail_quant`, `kernel_pick`, `suit_step`,
`use_roost_fidelity`, `stay_km`, `L_km` or `min_p` **overwrites the previous
one under the same name**. Worse, 10 and 12 only check that the per-species day
rasters *exist*, so a partial rerun silently produces a community surface built
from two different models. Two of those settings (`tail_rule`, `suit_step`) are
documented as undecided, so this is a live hazard, not a theoretical one. There
is already a stale `kernel_step_stats_nsd_TRUE_sl.csv` next to the current one
from the pre-rename naming.

**Options**

1. *Longer file names* — append the settings. Unreadable fast, and still only
   covers the settings someone remembered to add.
2. *Short run hash* — append the first 6 characters of a hash over all
   model-relevant settings, e.g. `conv_day1_Anas_platyrhynchos_nsd_TRUE_sl_max_a3f91c.tif`,
   and write one `run_settings_{hash}.csv` per run listing every setting in full.
3. *Run folder* — `data_spillover/kernels/{region}/{hash}/…`, same idea, one
   level up, so a whole run is one directory that can be kept or deleted.

**Recommendation: option 3, plus a check in 10 and 12 that every input raster
carries the hash of the run being assembled.** A run becomes a folder you can
point at, and mixing becomes impossible rather than merely unlikely. Cost is
about half a day across 05 (was 07b)–13 and one extra helper in `00_settings.R`
(`run_hash()` over a named list of the model settings). If that is too much
before the report, option 2 alone already removes the silent overwrite.

---

## Not a decision, but it should go to the kernel developer

With the NSD-GAM filter applied (`filter_nsd`, i.e. migratory steps removed),
the 99.9 % daily step still reaches **1209 km** and the maximum **1685 km**
(*Numenius phaeopus*; *Recurvirostra avosetta* 1049 km, *Streptopelia turtur*
859 km). A bird cannot forage 1200 km from its roost and come back, so either
the filter leaves migration in the data for some species, or those steps are
tracking artefacts. This matters for us because the spillover model is explicitly
about **local** movement, and because these are the species that set the size of
every grid we compute. Suggested question: how was the NSD-GAM filter validated
per species, and is there a sensible per-species check we should apply on top?
