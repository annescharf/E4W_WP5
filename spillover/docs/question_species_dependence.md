# Do the species move independently of one another?

**Question 7.18 · the reasoning behind a decision already taken**

> **Status, 2026-12-28.** This began as an open question with four options. Anne
> Scharf has since chosen **Option C** — report both surfaces as a range — and
> that is now what the code does and how the result is written up. The question
> has moved to [`answered_questions.md`](answered_questions.md) (7.18); it is
> **not** in `open_questions.md` any more. The page is kept because the
> reasoning is worth having in one place, and because two things in it are open
> for comment: the positive-dependence judgement, and whether Option D is worth
> scoping. Nothing here needs a decision before the model can run.
>
> **Corrected the same day, after an external review**, in two places that
> mattered: these are not both Fréchet bounds (see "What the figure shows"), and
> the 0.31 figure for the kernel + habitat chain is withdrawn for want of an
> artifact (see the table below).

![The Doñana community surface under two extreme assumptions: independence, lockstep, and their ratio, on days 2, 3 and 4](../results/checks/envelope_bounds/envelope_bounds_Donana.png)

*Doñana, 27 species, fully weighted chain. The two left-hand columns are the two
extreme answers to the question in the title — and the point of the figure is
that they look the same while being a factor of two apart. The panels are
described under "What the figure shows". Source files:
`../results/checks/envelope_bounds/envelope_bounds_Donana__kernel_hsm_viremia_abund.png`
and `…__kernel_hsm_viremia_abund.csv`.*

> **The figure is generated, not stored in git** — `results/` is gitignored, so
> in a fresh clone the image above is a broken link. Rebuild it with
> `Rscript spillover/scripts/side_check_bounds.R --site=Donana
> --variant=kernel_hsm_viremia_abund`, which needs 07 to have run for that site.
> If this page is sent outside the project, send the PNG with it.

---

## The issue, in one paragraph

Our community map answers: **"what is the chance that at least one infectious
bird is in this 1 km cell on this day?"** We compute it for each species
separately — call that species' chance `q_s` — and then we have to combine 27 of
them into one number. There is no way to do that without saying how the species
relate to each other, and **nobody has ever been asked which assumption to make.**
The code assumed they are statistically independent, because that is the easy
formula, not because anyone chose it — until 7.18 was put and answered on
2026-12-28.

They are plainly **not** independent. All 27 species start from the same pixel,
every one of them is steered day by day by habitat suitability, and whatever
weather moved the birds that day moved all of them. When one species is pushed
north-east, so is the next.

## Why it is not a footnote

Two things make this bigger than it looks.

**The two extreme assumptions are a factor of two apart, everywhere.** They are
not a rounding difference. Measured at Doñana on the fully weighted chain, over
every cell the day reaches:

| day | independence (A) peaks at | lockstep (B) peaks at | B as a share of A — 10 % / median / 90 % |
|:--|--:|--:|:--|
| 2 | 0.783 | 0.620 | 0.36 / **0.45** / 0.64 |
| 3 | 1.000 | 0.998 | 0.33 / **0.46** / 0.61 |
| 4 | 1.000 | 0.989 | 0.33 / **0.47** / 0.62 |

> **Withdrawn 2026-12-28.** This paragraph used to add: *"on the kernel +
> habitat chain the median is 0.31 on every day of the five, the 10–90 % range
> is 0.23–0.43, and there is not one cell where the two come within 10 % of each
> other."* Neither claim can be checked. The script wrote its output under a
> filename with no variant in it, so the kernel + habitat run was overwritten by
> the fully weighted run shown in the table above; and "within 10 %" is a
> statement about the ratio's **maximum**, which the script never recorded — only
> the 10th, 50th and 90th percentiles. Both are fixed now (the variant is in the
> filename, `ratio_min` and `ratio_max` are in the table), so the kernel +
> habitat figures can be remeasured with
> `--variant=kernel_hsm`. Until then the honest statement is the table above:
> **the lower side is 0.445–0.465 of the upper on the mapped chain.**

**The gap is a property of how many species there are, not of how big the
chances are.** An earlier draft of this page argued that the assumption bites
because our chances are large (the surfaces peak at 0.75 and 1.0). That
reasoning is wrong and the table above refutes it: the kernel + habitat chain,
where the chances are *smaller* because no epidemiological weight is applied,
has the *wider* gap. What drives the gap is that many species contribute
comparably in the same cells — with 27 of them the largest single one is around
0.45 of their combined chance however you combine them. The size of `q` is
close to irrelevant; the ratio is also nearly unchanged by `--abund-scale`,
which is a useful robustness property.

**And you cannot see it in the maps.** Look at the first two columns of the
figure: on a logarithmic colour scale the independence map and the lockstep map
are nearly indistinguishable. The third column is the same information as a
ratio, and it is obviously not 1. This is the main reason to report a number
rather than trust the picture.

## What the figure shows

*(the figure is at the top of this page)*

Nine maps, three days (2, 3, 4) down the rows, plus a summary panel.

- **Column 1 — Option A, independence.** `1 − ∏_s (1 − q_s)`. This is what the
  model draws. It is an **estimate, not a bound** — see the note below.
- **Column 2 — Option B, lockstep.** `max_s q_s` — the single most likely species
  in each cell, ignoring every other species. This is perfect positive
  dependence, and it **is** a mathematical lower bound: the truth cannot be
  below it, whatever the dependence.
- **Column 3 — B ÷ A.** 1 would mean the assumption makes no difference. It sits
  around 0.45 and never approaches 1.
- **Bottom panel — Option C.** The distribution of that ratio over every reached
  cell, one curve per day. It is a tight, unimodal distribution around 0.45: the
  gap is a systematic property of the model, not noise in a few cells.

**One correction, made 2026-12-28 after an external review, because the earlier
wording was wrong and a reader would have caught it.** This page used to call
the two columns "the Fréchet bounds". Only column 2 is one. The Fréchet–Hoeffding
bounds on "at least one of several events happened", when you know each event's
probability but not how they co-occur, are

> `max_s q_s  ≤  P(at least one)  ≤  min(1, Σ_s q_s)`

and the independence product sits **strictly inside** that interval. Two species
at 0.4 each that never occur together give a union of 0.8, well above the
product's 0.64 — so the true answer *can* exceed column 1. Column 1 is above the
truth only if the species are **positively** dependent, which we argue below but
have not demonstrated.

We deliberately do not draw the real upper bound. With 27 species `Σ_s q_s`
exceeds 1 over most of the reached area, so it would be a map that reads 1.0
nearly everywhere and brackets nothing. The pair we report — **the comonotone
lower bound and the independence estimate** — is the informative one, and this
paragraph is the price of using it honestly.

**What does hold without qualification:** no amount of extra care with the
kernels, the maps or the viraemia will narrow the gap. It is set by the
dependence between species, not by the quality of the per-species numbers.

## The options

### Option A — keep the independence product alone *(what the code does today)*

One number, one map, no change to anything.

- **For:** simple; it is the conventional choice; it never understates risk, so
  it errs on the side of caution for a public-health reader.
- **Against:** it is a **bound presented as an estimate**. Where the figure says
  0.45, we would be publishing a number about twice the lower end of what is
  defensible, with nothing in the figure to say so. And our species are
  *positively* dependent — shared start, shared habitat steering, shared weather
  — which is exactly the direction that makes this bound loose rather than tight.

### Option B — use the envelope alone

Report the single most likely species per cell and ignore the rest.

- **For:** it is a quantity with a clean meaning ("the best single species says
  this"), it needs no independence assumption at all, and it is immune to the
  criticism above.
- **Against:** it is the other bound, and it is wrong in the more dangerous
  direction — it **understates** the chance, by discarding the genuine fact that
  two species each at 20 % really do add up to more than 20 %. For a
  public-health statement, systematically understating arrival is the worse
  error. It also throws away the community premise the whole model is built on.

### Option C — report the range *(recommended)*

Publish A as the headline and B beside it as the stated floor: *"on day 3 the
chance is about 1 in 1 000, and at least 1 in 2 200"* rather than a single
figure. (Those two numbers are an illustration of the shape of the statement,
not a measurement from this site — at Doñana day 3 both surfaces are close to
1 near the source.) The per-day ratio goes in the tables.

- **For:** it is the honest statement of what the model can support, it needs no
  new data or assumption, and **the computation is already done** — 07 writes
  both rasters and `community_stats.csv` already carries
  `bound_ratio_q10 / median / q90`. The cost is presentational only.
- **Against:** every statement becomes a range, which is weaker and harder to
  write around; the figures need either two panels or a band; and a factor-of-two
  range may read as "the model does not know much". That last objection is the
  uncomfortable one, and it is also the honest answer.

### Option D — model the dependence explicitly

Give the species a shared latent field — one random effect per day that moves all
of them together — and compute the combination properly.

- **For:** it is the only thing that actually narrows the range instead of
  reporting it.
- **Against:** it needs a covariance structure between species that we have no
  data to estimate, it has never been costed, and it would be a substantial
  modelling project in its own right. Not available on this timescale.

## Recommendation

**Option C**, with A as the headline number and B as a stated floor. *(Taken by
Anne Scharf on 2026-12-28; what follows is why.)*

Three reasons:

1. **It costs nothing to compute.** Both surfaces and the summary statistics are
   already written on every run. This is a decision about what we print, not
   about what we calculate.
2. **A and B alone are both defensible bounds presented as estimates**, and we
   would be choosing which direction to be wrong in. A overstates, B understates.
   Neither is more "correct"; stating both is the only option that is not a quiet
   choice.
3. **Better per-species data cannot narrow it.** The width is set by the
   dependence between species, not by the quality of the kernels, the habitat
   maps or the viraemia curves — improving any of those leaves it where it is.
   Narrowing it needs an estimate of the dependence itself (Option D), which we
   have not attempted.

**One judgement, flagged as a judgement.** Because the dependence between our
species is on balance *positive* (shared start pixel, shared weather), the truth
should sit nearer the lower end than the upper. If we have to quote a single
number in a sentence where a range will not fit, quote A — never understate
arrival in a health context — but say in the same sentence that it assumes
independence.

**The one mechanism that runs the other way, and we should say so rather than
wait to be told.** Shared *habitat* is listed above as a source of positive
dependence, and across similar species it is. Across 27 species spanning
*Phoenicopterus roseus* and *Milvus migrans* it also **partitions**: a cell that
suits one can be poor for another, which makes their presences *negatively*
related exactly where the suitability maps differ most. Shared start pixel and
shared weather are unambiguously positive; habitat is mixed. The net sign is
what the judgement above rests on, and it is a judgement, not a measurement.

**A second assumption, bigger than this one, that the range does NOT cover.**
For the abundance variant each species' own term is `1 − (1 − q_s)^{A(s)}`:
`A(s)` birds of the *same* species, treated as independent of one another. At
Doñana `A(s)` runs from 0.007 to **90.3** (*Phoenicopterus roseus*). Ninety
flamingos are the least independent birds in the model — they flock — and this
assumption is made by **both** columns, so it cancels in the ratio and is
invisible in the figure. It is what drives the day-3 and day-4 peaks to exactly
1.000. It is a separate question from 7.18 and is not answered by Option C;
anyone reading the range as "the total uncertainty from dependence" would be
wrong.

**What this does and does not touch.** The species-combination step is in the
**community** maps only (07, and the urban numbers 10 takes from them); the
single-species maps from 06 have no such step. Note though that the
within-species assumption in the paragraph above is inside variant 5 of 07, not
only in the combination across species.

## What is settled, and what we would still like back

**Settled (Anne Scharf, 2026-12-28): Option C.** The code reports both surfaces,
`community_stats.csv` carries `bound_ratio_q10 / median / q90`, and the write-up
states a range. How the range is phrased in the deliverable, and whether the
figures carry two map columns or one map plus a ratio panel, is still being
worked out in the text — comments welcome, but nothing is blocked on them.

**Still genuinely open, and worth a reply:**

1. **Does anyone object to the positive-dependence judgement?** If you think the
   species are closer to independent than we assume — different habitats, or
   different times of day — that argues for quoting A, and is worth saying. The
   habitat-partitioning mechanism above is the strongest argument against us.
2. **Is Option D worth scoping?** One correction to its "against" column, made
   after a review: the page used to say we have no data from which to estimate a
   dependence structure. That is too strong. `spillover/data/kernels` holds
   daily step data for 191 species with a migration classification — day-by-day
   co-movement is exactly what would be needed, and nobody has looked at whether
   it supports an estimate. That is a check, not a modelling project. Cheaper
   still, and needing no new data: the species already share one deterministic
   suitability surface and one start pixel, so re-running the existing kernels
   with a common random day effect would bracket the dependence directly.
3. **Is the within-species assumption** (ninety independent flamingos) worth
   opening as a question of its own? It is larger than the one this page is
   about, and the range here does not cover it.

Anything decided goes into `../../collaboration/decision_log.md` with the name
and the date. Question 7.18 itself is answered and lives in
[`answered_questions.md`](answered_questions.md) — under the rule adopted on
2026-12-28, an answered row **moves** there rather than staying here with a
changed status.
