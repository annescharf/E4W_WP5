# Do the species move independently of one another?

**Open question 7.18 · a decision we need, with four options and a recommendation**

![The two Fréchet bounds on the Doñana community surface: independence, lockstep, and their ratio, on days 2, 3 and 4](../results/checks/envelope_bounds/envelope_bounds_Donana.png)

*Doñana, 27 species, fully weighted chain. The two left-hand columns are the two
extreme answers to the question in the title — and the point of the figure is
that they look the same while being a factor of two apart. The panels are
described under "What the figure shows". Source files:
`../results/checks/envelope_bounds/envelope_bounds_Donana.png` and
`envelope_bounds_Donana.csv`.*

---

## The issue, in one paragraph

Our community map answers: **"what is the chance that at least one infectious
bird is in this 1 km cell on this day?"** We compute it for each species
separately — call that species' chance `q_s` — and then we have to combine 27 of
them into one number. There is no way to do that without saying how the species
relate to each other, and **nobody has ever been asked which assumption to make.**
The code currently assumes they are statistically independent, because that is
the easy formula, not because anyone chose it.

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

On the kernel + habitat chain (no epidemiology, all 27 species contributing on
every day) it is worse and flatter: the median is **0.31** on every day of the
five, the 10–90 % range is 0.23–0.43, and **there is not one cell where the two
come within 10 % of each other**.

**The usual excuse does not apply here.** The independence product is a good
approximation when the individual chances are small — and ours are not. The
mapped surfaces peak at 0.75 and 1.0. Near the start pixel we are deep in the
range where the assumption bites hardest. (Our own documentation claimed the
opposite until this was measured.)

**And you cannot see it in the maps.** Look at the first two columns of the
figure: on a logarithmic colour scale the independence map and the lockstep map
are nearly indistinguishable. The third column is the same information as a
ratio, and it is obviously not 1. This is the main reason to report a number
rather than trust the picture.

## What the figure shows

*(the figure is at the top of this page)*

Nine maps, three days (2, 3, 4) down the rows, plus a summary panel.

- **Column 1 — Option A, independence.** `1 − ∏_s (1 − q_s)`. This is what the
  model draws today. Because assuming independence is the most generous way to
  accumulate chances, **this is a mathematical upper bound**: the true answer
  cannot be higher, whatever the real dependence is.
- **Column 2 — Option B, lockstep.** `max_s q_s` — the single most likely species
  in each cell, ignoring every other species. This is the opposite extreme,
  perfect dependence, and it is the **mathematical lower bound**.
- **Column 3 — B ÷ A.** 1 would mean the assumption makes no difference. It sits
  around 0.45 and never approaches 1.
- **Bottom panel — Option C.** The distribution of that ratio over every reached
  cell, one curve per day. It is a tight, unimodal distribution around 0.45: the
  gap is a systematic property of the model, not noise in a few cells.

These two bounds are not our invention — they are the Fréchet bounds, the
tightest range you can state about "at least one of several events happened" when
you know each event's probability but not how they co-occur. **The truth is
somewhere between the two columns, and no amount of extra care with the kernels,
the maps or the viraemia will narrow it.** Only an assumption about dependence
will.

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
chance is at most 1 in 1 000 and at least 1 in 2 200"* rather than a single
figure. The per-day ratio goes in the tables.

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

**Option C**, with A as the headline number and B as a stated floor.

Three reasons:

1. **It costs nothing to compute.** Both surfaces and the summary statistics are
   already written on every run. This is a decision about what we print, not
   about what we calculate.
2. **A and B alone are both defensible bounds presented as estimates**, and we
   would be choosing which direction to be wrong in. A overstates, B understates.
   Neither is more "correct"; stating both is the only option that is not a quiet
   choice.
3. **Nothing else can narrow it.** The gap is not reducible by better data on
   kernels, habitat or viraemia — only Option D would narrow it, and Option D is
   not available.

**One judgement, flagged as a judgement.** Because the dependence between our
species is *positive* (shared start pixel, shared habitat surface, shared
weather), the truth should sit nearer the lower bound than the upper. If we have
to quote a single number in a sentence where a range will not fit, I would quote
A — never understate arrival in a health context — but say in the same sentence
that it is an upper bound.

**What this does and does not touch.** It affects only the **community** maps
(07, and the urban numbers 09 takes from them). The single-species maps from 06
have no species-combination step and are unaffected.

## What we need back

1. **A, B, C or D?** If C, we also need to agree how the range is written in the
   text and whether the figures carry two map columns or one map with a ratio
   panel.
2. **Does anyone object to the positive-dependence judgement above?** If someone
   thinks the species are closer to independent than we assume — for example
   because they use different habitats at different times of day — that argues
   for A and is worth saying.
3. **Is Option D worth scoping at all**, or do we accept the range as a stated
   limitation of this model?

Whatever is decided goes into `../../collaboration/decision_log.md` with the name
and the date, and the row in [`open_questions.md`](open_questions.md) (7.18)
changes status rather than disappearing.
