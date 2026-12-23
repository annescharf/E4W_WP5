# Decision log

Newest first, for the whole project. One entry per decision, including decisions
**against** something and defaults nobody confirmed. Everything so far concerns
the spillover component; an `hsm/` decision belongs here too — say which
pipeline it is in the heading. Nothing here is deleted: a reversal is a new
entry plus one line added to the old one.

Entries sit by the date the decision was **made**. One written down later than
that carries "recorded late" in its heading and sits where the decision belongs,
not where it was typed.

Format: **date — who** · what was decided · why · what it changed.
"Who" is the person who decided; `assistant default` means the code does this
because nobody said otherwise, and it is open to being overruled.

How to use this file, and the rest of the shared record:
[`working_together.md`](working_together.md).

---

## 2026-12-23 — Anne Scharf (asked), conventions assistant default · A synthetic kernel set: the four corners of step length x roost fidelity

*"create synthetic data for kernels: 1. long max step, high roost fidelity,
2. long max step, low roost fidelity, 3. short max step, high roost fidelity,
4. short max step, low roost fidelity. High roost fidelity: it returns to a
100 % to the same roost. low roost fidelity: it never returns to the same
roost"*. `spillover/scripts/check_12_synthetic_kernels.R` writes those four as a
full copy of the delivered kernel folder (`spillover/local/kernels_synthetic/`),
and `--kernels=DIR` in `00_settings.R` puts it in the place of the real one for
one run, so 04, check_5, check_6 and check_7 read it without knowing. Why:
check_5 illustrates the same 2 x 2 with REAL species, where a surprise in a
figure can always be the data; here the truth is known, so the machinery can be
held against it. First use already paid: the day surfaces of the two
high-fidelity cases do not grow at all over five days (90 % stays at 81 km /
2.6 km) while the low-fidelity ones double, which is what the two numbers are
supposed to do.

Four conventions were nobody's decision but the assistant's, and each is open to
being overruled:

- **What "long" and "short" mean.** Excursion distances are lognormal with
  median 25 km (long) and 0.8 km (short), `sdlog` 0.9, truncated at `L_km` —
  roughly the spread of the real species, not a measurement of any of them.
- **"Never returns to the same roost" = the roost move is conditioned on
  exceeding `stay_km`.** Returning to a roost is about places and the model only
  knows distances (`stay_share` = share of nights the roost moved less than
  0.5 km), so without the condition a short-stepped bird would land inside the
  threshold on a third of its nights and measure as partly faithful. With it,
  04 measures exactly 0.
- **100 % fidelity is written as it was asked for, and it stops the chain.**
  `kernel_matrix()` refuses `stay >= 1`, so cases 1 and 3 stop 07 and check_5.
  The guard was not weakened: `--maxstay=0.999` writes a set that runs instead
  (at 150 day cycles the finest expressible value is 0.993, and the script says
  so).
- **The fits are not Stan fits.** The five families are refitted to the draws by
  maximum likelihood on this project's own `f_trunc()`, with the maximised
  log-likelihood minus the parameter count standing in for `elpd_loo` — it ranks
  the families, which is all `read_fits()` uses it for. `rhat` is 1 and
  `n_divergent` 0 by construction. Recovery of the drawn lognormal is within
  0.03 on `meanlog` and 0.01 on `sdlog`, and lognormal wins the ranking in all
  four cases.

Also changed, because the synthetic set hit it: check_5 skipped its two step-3
(epidemiology) figures when no case has WNV infection parameters. Every surface
is then weighted 0 and the log colour scale has no range, which stopped the
script after four of its six figures — for any species list the epidemiology
table does not cover, not only for invented ones.

05 and 07-13 still cannot run on a synthetic set: it has no suitability maps, no
abundance and no WNV parameters. It tests the kernel half of the model.

## 2026-12-23 — Anne Scharf (asked) · `docs/start_surfaces.md`: what each day is convolved from, written down

*"save the explanation about how startinpoints are calculated in a md"*. The
explanation given in the session is now a document instead of a chat answer:
`spillover/docs/start_surfaces.md`, one job — the day-0 start surface and what
every later day starts from.

It holds: the two kernels (`K_roost` with the measured stay-at-home mass,
`K_move` without it); the chain `roost_d = roost_(d-1) * K_roost`,
`reach_d = roost_d * K_move`, and why the reach is never convolved from; the
three start surfaces side by side (07's 209 Doñana wet cells weighted by wet
area, check_10's single pixel, check_11's connected patch or whole site); the
worked numbers measured that day for *Tetrax tetrax* from (−6.3033, 36.9445) —
roost 90 % 741 m / 928 m / 1.2 km against reach 90 % 1.7 / 1.9 / 2.0 km from a
pixel, and 3.5 km against 3.6–3.8 km from the 15-cell patch, with the
wetland-to-pixel ratio falling 2.04 → 1.92 → 1.89; which raster on disk is
which; and a closing list of what it does NOT settle (1.5, 1.3, 7.7, 3.8, 7.1).

Why a new file rather than a section of `how_it_works.md`: the method and its
justification stay there and are linked, not repeated — `docs/README.md` says
each fact has one home. The index, `how_it_works.md` §2 and §4, and the
check_10/11 rows of `scripts/README.md` now point at it.

## 2026-12-23 — Anne Scharf (asked) · the "where each day starts from" figure rebuilt: a column per day, roost over reach

*"I do not understand the plots startpt_daystart_{species}_{fit}_kernelonly.png"*
— then, to the diagnosis and the proposed redesign: *"yes implement the
changes"*.

**Why it was unreadable.** The figure drew only the roost surfaces, in a row,
on the same window and the same colour scale as the OTHER figure of the same
script, which draws the reach surfaces. The two therefore looked the same, and
the difference between them — one excursion — was legible only by reading
titles across two files. On top of that: every panel was named twice ("Start of
day 2" in the title, "the roost surface at the end of day 1" under it, one of
them off by a day); the first panel was empty, because a single 1 km cell is
two pixels on a 50 km window and nothing was drawn; the zoom row repeated that
empty panel instead of zooming, and gave every other panel its own window, so
all days looked identical; the last panel was a surface the chain never uses;
and the colour floor of 1 in 10 million made a pale halo that is none of the
probability the visual subject of the figure, while the 90 % region it is about
was a few pixels wide.

**What it is now**: ONE COLUMN PER DAY, three rows.

1. **The chain** — roost₀ → roost₁ → roost₂ …, one shared window. Each panel
   says what it is once (`roost 1`, "where it sleeps at the end of day 1",
   "▶ day 2 is convolved from this").
2. **What each roost produces** — reach_d directly under the roost_d that made
   it, titled `↓ K_move → reach d`, with "the map of day d (the other figure)",
   its 90 % against the roost's above it, and "DEAD END - nothing is convolved
   from it". Column 0 says there is no reach on day 0.
3. **The same roosts, zoomed** — one shared zoom window (so the roost's creep
   outward is visible instead of each panel being rescaled to look the same),
   with **the day's reach 90 % ring drawn in cyan on top of the roost**. This is
   the one place where "one excursion wider" can be seen rather than read.

Also: the start surface is drawn as an outlined cell (point start) or as the
patch's cells (wetland start), so the day-0 panel is no longer blank; the colour
floor is 1 in 100 000 **in this figure only** (`prob_lims(..., floor_log10 =
-5)`), the global `prob_floor_log10` is untouched; the middle-row titles are
short, because at four columns a long one ran into its neighbour.

Measured on *Tetrax tetrax* at Doñana from (−6.3033, 36.9445), 3 days: roost 90 %
741 m / 928 m / 1.2 km against reach 90 % 1.7 / 1.9 / 2.0 km — the gap the cyan
ring now shows. The wetland twin (check_11) was checked in the same pass: its
roost₀ is the 15-cell patch and the 50 % region stays the patch itself.

`chain_panel()` gained `cell_poly`, `ring` and a per-panel `lims`; both scripts
share it, so the two figures cannot drift apart.

## 2026-12-23 — Anne Scharf (asked) · ONE RUN = ONE FOLDER: results are named by the moment they were made, and a check is not a run

*"the way the results are saved is a mess, {run_hash} seems arbitrary to me,
runs get mixed, now I have in one folder results of multiple runs and I can only
assume that they come from a different run because of the timestamp. can you do
something about this. every run needs a new folder so I can tell them apart"* —
and, asked which rule should govern it: *"the problem is that I do not always
use the run_site.sh, because I am testing scripts, like the check_ ones and
these are not necessarily part of a run, but I still need the results to be
clearly identifiable"*.

**What was wrong.** The run folder was named after `run_hash` ALONE, i.e. after
the settings. Same settings meant the same folder, so a two-species test, a
partial rerun, a redraw and the full 99-species run all wrote into one place and
silently replaced each other's statistics tables and figures — and since
`species` is deliberately not hashed, a test run could not be told from a
production one. `rc3b151` is the evidence: day-1 surfaces from 00:36, `days/`
from 04:01, community from 10:32, figures from the day before. The same design
had already bitten twice (check_10 on 2026-12-23, `species_subset` on
2026-12-21), and both times it was patched rather than fixed.

**What was decided** (the naming and the treatment of the old folders chosen by
the user from three options each; the role rules are the assistant's default):

1. **A run folder is named after the moment the run started, with the settings
   hash in the name**:
   `spillover/results/kernels/{site}/runs/{YYYY-MM-DD_HHMM}_{run_hash}/`, plus
   `_subNsp` when `--species=` restricted it and `_{label}` from `--label=`.
   The folders sort chronologically and two folders with the same hash are the
   same model. The hash keeps its job — a later step never joins a run built
   with other settings — but it no longer decides whether two runs share a
   folder.
2. **A check is not a run.** `check_10` and `check_11` used to write into
   `run_dir/start_point/{point}/`, inside a pipeline run they have nothing to do
   with, and `check_5`, `check_6`, `check_7` into 04's cache, where every
   invocation overwrote the one before. Each invocation now gets its own folder:
   `spillover/results/checks/{site}/{check}/{stamp}_{what}/`, or
   `checks/kernels/{check}/{stamp}_{fit}/` for the kernel-set checks. `what` is
   whatever the check varies (the start point, the fit).
   `check_9` is the exception and still writes into `step_dir`, because its case
   list is an INPUT other scripts read, not a report.
3. **Each script declares a role** before sourcing the settings (`run_role`):
   `new` (05, 07) creates a folder — running 07 twice is two folders; `attach`
   (06, 09–13) joins the newest run whose hash matches AND which holds what it
   needs (`run_needs`); `attach_or_new` (08, which reads nothing of 07's);
   `check`; and `none` (01–04, 14), where `run_dir` is not defined at all, so a
   script with no business in a run cannot write into one by accident.
   Overrides: `--run=ID`, `E4W_RUN_ID` (exported by `run_site.sh`, so one driver
   call is one folder across its ten R processes), `--new-run`, `--label=`.
4. **Every step says where it is writing** as its first line of output and
   appends a row to that folder's `run_log.csv` (time, script, arguments,
   species count). `runs_index.csv` beside the run folders lists every run on
   disk — id, hash, site, outbreak date, species count, test-run flag, how many
   day and community rasters — **including the folders from before**, which are
   left exactly where they are (the user's choice: leave them, write an index).
   Figures and statistics tables now carry the run id, not only the hash, so a
   figure says which folder it came from.

**Tested** on Doñana: 07 for one species created
`runs/2026-12-23_0940_r00b900_sub1sp_layouttest/`; 08, 09 and 12 joined it and
said so; a second 07 landed in `2026-12-23_0942_r00b900_sub1sp` instead of on
top of the first; 12 skipped the newer, empty run because it needs
`community/`; check_10 and check_11 wrote under `results/checks/Donana/` and
`--compare` found check_10's newest folder for the same point.

Costs, accepted: the per-species surfaces of 07 are no longer reused across
runs by default — a new 07 run recomputes them (an hour at 99 species) unless it
is given `--run=ID`. That is the price of never mixing two runs, and the escape
hatch is one argument.

## 2026-12-23 — Anne Scharf (asked) · the open list re-read against the code; nine unasked assumptions written down

*"go though the open questions and reasses which are still relevant and which
not. if there any other assumpltions made in the code that you did not ask for
confimation add them at the end of the open questions"*. No model decision was
taken here — what changed is the record. Four kinds of change, all marked in the
rows themselves:

1. **One question closed by reassessment, not by an answer: 3.9** (a quarter of
   the day-1 mass lands on cells with no suitability and is redistributed). Both
   its halves were already settled elsewhere: the "does it change once Copernicus
   gives proper marsh start cells" half died with the PROBA decision of
   2026-12-20 (the CLMS route is parked and the start cells are inland), and what
   to do about the mass is answered 3.4. Moved to `answered_questions.md` with
   its number; 07 still reports the share per day.
2. **2.2 is ready to decide.** It deferred itself to "once the kernels for all
   species are in"; they have been in since 2026-12-17, and the 99-species
   measurement in the row was made on them. Nothing is waiting.
3. **Four proposed for closing as limitations, pending one word**: 2.9 (the
   tracked populations are not Iberian), 2.11 (GPS fix rate — not ours to
   decide; either a question to the kernel developer or a limitation), 3.6 (the
   suitability month cannot bind on a 4–5 day run unless an outbreak date falls
   within five days of a month end) and 6.2 (2025 is the only suitability set on
   disk; priority lowered to ⚪). **Four reframed** because an answer elsewhere
   moved them: 6.4 (no longer "before the EU run", since 6.5 says there is none,
   but still a ~20 % cell-width error at the far edge of a Doñana day-5
   surface), 4.1 (narrowed by 4.11 but NOT answered by it), 5.2 and 5.3
   (narrowed by 5.1). 3.1 was marked as measurable here rather than only a
   limitation: the roost coordinates in the delivered step tables give turning
   angles without asking anyone.
4. **New part 7 of `open_questions.md`: nine assistant defaults nobody was asked
   about**, each with the setting, the file and what it changes — 7.1 the roost
   is moved with the excursion kernel (check_6's "weakest joint"), 7.2 one global
   `stay_km` of 0.5 km for 191 species, 7.3 suitability weights the roost step
   only and is normalised inside each origin's reach, 7.4 `abundance_stat =
   "mean"` makes A_s a density so wetland size drops out of step 2, 7.5
   prevalence and P multiplied in the same weight although v comes from
   dead/sick-bird surveillance that over-represents viraemic species, 7.6
   `epi_missing = "zero"`, 7.7 the 10 % wet share / 50 % Ramsar cover /
   land-only rules that decide what a start cell is, 7.8 the urban class sets
   leave SMOD 11 and 10 in no column so the shares do not sum to 1, 7.9 the
   numerical floors and `yr` being hashed although a default run never reads a
   land-cover layer. Each is now also a comment in the code at the line that sets
   it (`00_settings.R`, `00_kernel_functions.R`, 08), as
   `working_together.md` requires.

**One factual correction to `limitations.md`**: it said four species "have
suitability maps under two names and are currently double-counted". Checked on
the files — there is no map under the *Larus* spelling at all, so the four are
*dropped*, which is what 6.1 and `14_data_coverage.R` say. 99 of the 191 kernel
species have a July 2025 map; 103 would with the synonyms applied.

Open count after the pass: 37 (was 29), the rise being part 7 minus 3.9.

## 2026-12-23 — Anne Scharf (asked) · the clash of this morning is restored, and the kernel surfaces are drawn semi-transparent

**Transparency** (asked): *"make the kernels a bit transparent so the country
border can still be seen."* `chain_panel()` draws the surface at `alpha = 0.72`
and redraws the land outline ON TOP of it, thin and grey. Without a habitat
these surfaces cover whole countries, and an opaque fill hid the coast and the
borders, which are the only landmarks a panel has. One constant,
`raster_alpha`, in `00_start_chain_functions.R`, so both checks change together.

**The clash of 01:44-01:49 is restored.** The one-day test run from this session
had overwritten four *Tetrax tetrax* rasters, the statistics table and three
figures of a full kernel-only run made minutes earlier from the same point
(-6.3033, 36.9445). The successor scripts were shown to reproduce the retired
one BIT FOR BIT first - the day-1 surfaces of the three species that were never
touched are identical to the last decimal, max |difference| = 0 over 0.25 to 7.4
million cells, both start surfaces - and on that basis the four rasters were
copied back and the statistics table was rebuilt from the successors' tables, in
the original column order and now holding the whole run (34 rows, four species,
both starts) rather than what the test had left. The three figures could NOT be
restored: they were drawn in a layout no script still produces. The stale copies
were deleted rather than kept, and `start_compare/README.txt` records all of it.

**Two things found while doing it, both in the other session's work of today**
(the run folders moved to `spillover/results/checks/{site}/{check}/{stamp}_{what}/`,
one folder per invocation, with `run_role <- "check"` and `check_dir()`):

* `redraw` could never work under the new layout: `check_dir()` names a folder
  after the moment it runs, so a redraw opened an empty one and recomputed the
  whole chain instead - which it did, silently, for twenty minutes. Both checks
  now resolve `cmp_dir` with `last_check_dir()` when `redraw` is given, and stop
  with a clear message if nothing has been computed for that start point yet.
* the restoration above was written to the OLD location
  (`kernels/Donana/r00b900/start_compare/`), which is correct: that is where the
  clashed run lives, and the new tree starts empty.

## 2026-12-23 — Anne Scharf (asked) · one script per start surface: check_10 is the pixel, check_11 is the wetland

*"separate check_10 into 2 separate ones, one for the single starting point, and
one for the wetland as starting point."* `check_10_point_vs_wetland.R`, which
ran both as two rows of one figure, is replaced by

* `check_10_start_point.R`   — the start surface is ONE PIXEL,
* `check_11_start_wetland.R` — the start surface is ONE WETLAND (the connected
  check_8 patch the coordinate falls in; `--whole-site` for 03's Ramsar cells,
  which is what 07 convolves),

and everything the two must do identically — the kernel-only day, the quantiles,
the contours, the chain and all three figures — lives in a new
`00_start_chain_functions.R` that both source. Two scripts each carrying their
own copy would drift apart within a week and the comparison, which is the whole
point of the exercise, would quietly stop being one. `check_11 … --compare`
prints the day-by-day 90 % distance against check_10's table for the same
coordinate, which is what the two rows of the old figure showed.

**The contours are now 50 / 90 / 99 %** (asked). The middle one was 95 % since
2026-12-22; 90 % replaces it so that the ring on the map, the window of the zoom
row and the `dist_q90_km` column are the same number. The zoom row still cuts to
the 90 % region and still draws the 50 % ring inside it.

**New figure: where each day starts from** (asked — *"if in day 1 the starting
point is one pixel, where is the starting point on day 2, and 3 and so on?"*).
The answer is the ROOST surface, and it is NOT the map of the day before:

```
roost_d = roost_(d-1) * K_roost      <- what day d+1 starts from
reach_d = roost_d     * K_move       <- what the maps show; a dead end
```

Nothing is ever convolved from a reach surface: it is one excursion wider than
the roost surface it came from, so a chain built on it would run a day too far
every day. The second figure of each script draws roost₀ (the start surface),
roost₁, roost₂ … on one window, with the same contours and a zoom row, and the
roost quantiles are now columns of the statistics table (`roost_q*`,
`roost_area*`) and a dashed curve in the curves figure. Measured for *Tetrax
tetrax* from a pixel at Doñana: after day 1 the roost surface holds 90 % within
741 m while the reach surface of the same day holds 90 % within 1.7 km.

**The start coordinate is now part of the output path**
(`start_point/{point}/`, `start_wetland/{point}/`, e.g. `p-63033_+369445`).
Before this, file names carried the species and the weighting but not the start
point, so two runs from different coordinates overwrote each other's rasters and
figures silently — which is what `run_hash` prevents everywhere else, and which
happened between the two sessions on 2026-12-23: a one-day test run from this
session replaced the statistics table, the *Tetrax tetrax* rasters and two
figures of a run made minutes earlier from (−6.3033, 36.9445). Nothing else was
lost, and the two full runs were redone from that same point under the new
layout.

**Also fixed, in check_8**: `read_ramsar()` returns a SpatVector, and the patch
table called `$` on it once per patch, copying the geometry each time. With the
Ramsar restriction lifted that is 402 patches instead of 46, and the script went
from 2 GB to 10 GB and was killed by the kernel. It now converts the attribute
table once with `as.data.frame()`; peak is 2.2 GB.

## 2026-12-23 — Anne Scharf · Nineteen open questions answered in one pass

Answered from the open list, in the user's own words. Nine are closed and moved
to `answered_questions.md` (1.1, 3.3, 3.4, 3.10, 4.7, 4.8, 5.1, 6.3, 6.5), four
are decided but **not yet built**, four became assessments, and two were
questions back to us. The open count falls from 38 to 29.

**Closed, and the code already does it**: suitability is the daily weight and it
is a probability (3.3, 6.3 — so ÷1000 and multiplying it with the kernel's mass
is legitimate); mass on sea or off-map is redistributed (3.4); the roost is
modelled and `use_roost_fidelity` stays on (3.10); day 1 counts from infection
at the wetland (4.7).

**Closed by scope — these are limitations now, and must be written as such**:
sick or dying birds are not modelled (4.8); no vector or temperature weighting,
so **the deliverable is a bird map, not a risk map** (5.1); and there is no
Europe-wide run — three or four specific sites only, so no HPC scripts (6.5).

**Decided, not yet in the code** (the work queue, in the order it has to be done):

1. **6.1 first — one taxonomy.** *"needs to be closely addressed."* Four of the
   191 kernel species are dropped from every run by their spelling alone
   (*Larus ridibundus*, *L. melanocephalus*, *L. genei*, *L. audouinii*, which
   the other three sources file under *Chroicocephalus* / *Ichthyaetus*). It has
   to be settled before 4.11, or the all-four filter drops them twice over.
2. **4.11 — only species that have all four** (kernel, suitability, abundance,
   viraemia). One species set for every weighting. Measured cost: 69 of the 191
   kernel species have all four in every month of May–October, 13 in some months,
   109 never. At Doñana in July `step1` falls from 99 species and `ap` rises from
   29, both to the intersection. The filter belongs in `kernel_species()`;
   `run_hash` changes, so every result is recomputed.
3. **1.5 / 1.1 — a wetland is any contiguous wet area, Ramsar or not.**
   *"Ramsar is just an orientation"*; *"the aim is to select contiguous wet areas
   that make up 'one' wetland. no mandatory ramsar."* This **reverses the
   narrowing of 2026-12-22**. Done the same day: `check_8_water_patches.R` takes
   `--ramsar=none|active|all` and **defaults to `none`**, grouping every wet cell
   of the region again; the Ramsar-restricted outputs keep their own file names,
   so both can exist side by side and check_10 reads whichever is there.
   **03 and 07 still start from Ramsar wet cells**, so the pipeline itself has
   not moved — what a default run starts from (the patch a coordinate falls in,
   or a named site) is the open part of 1.5.
4. **3.14 — nocturnal species should be inverted.** Cannot be done here: the
   roost anchor is computed upstream in the delivered `7_migration` table, so it
   needs the kernel developer to recompute it for nocturnal species (or us to
   rebuild it from the raw positions), plus a per-species diurnality source,
   which does not exist in `spillover/` at all. Five species of the July Doñana
   run are affected.

**Turned into assessments, not decisions** — each is a measurement to make and
report, after which the row closes: 3.8 (point start vs uniform-within-cell:
*"the relevance of both options needs to be assessed"* — the day-1 centre cell
holds 0.894 of the mass for *Tetrax tetrax*), 3.12 (does q90 still fail to
resolve high-fidelity species, on a current run), 4.6 (is the single-number
latent/infectious window still a problem, i.e. are quantiles obtainable) and 5.6
(do the bridge species reach towns at all — now measurable from what 10 writes).

**Two questions came back to us, and are answered in the row, not by a decision**:

* **2.8, "isn't this addressed by including the abundance?" — no.** Abundance is
  how many birds of a species are at the wetland; the question is that the
  species' kernel was fitted from three tracked individuals rather than forty.
  A common species with a one-bird kernel gets a large weight on a shaky
  distance distribution: the two multiply, they do not cancel. The per-species
  reliability flag is still to be written.
* **3.1, "is this not solved by including roosts?" — only half of it.**
  Return-to-roost is in the model (2.3, 3.10). What remains is directional
  persistence: direction is drawn uniformly each day and days are independent,
  so the envelope is circular — too wide across a real heading, too narrow along
  it. Roost fidelity does not touch that.

**4.3 was not answered but rewritten**, because the user could not read it:
*"expand, this question is not understandable."* It now says what the quantity
is (the share of tested birds of that species found WNV-positive), where it
enters (08, as a multiplier in the `ap` weighting), and what is actually unknown
(global or regional, and which undocumented numeric code is Spain — the
`prevalence_region = "10"` in the code was a guess and has never been checked).

## 2026-12-23 — Anne Scharf · check_10 shows the KERNEL ALONE, from a point and from one wetland

Four changes to `check_10_point_vs_wetland.R`, all asked for:

1. **No habitat suitability.** The chain there is now the kernel and nothing
   else, so that whatever 07 adds on top of it can be attributed to the habitat.
   This needed more than `weight = FALSE`: `conv_day()` still MASKS its result
   with the suitability raster, so the species' range polygon and the coastline
   would have kept shaping the surface and the mass outside them would have been
   renormalised inward. check_10 therefore has its own `conv_day_kernel()` —
   convolve, normalise, drop below `min_p`, trim, normalise — and no land mask at
   all: probability sits on the sea if that is where the kernel puts it. The
   figures say so in the subtitle, because these surfaces are **not** the
   model's.
2. **Only the point and the wetland it sits in.** The `site` mode (every wet
   cell of the Ramsar site, which is what 07 convolves — at Doñana 209 cells in
   46 disconnected patches) is no longer run unless it is named. The code is
   kept, not deleted.
3. **Containment contours at 50 %, 95 % and 99 %** on every map (solid, dashed,
   dotted), the highest-density regions fig 1 of 12 draws. Without the habitat
   they are near-circles, so the spacing between them is the weight of the
   kernel's tail and nothing else. `dist_q95_km` joins the statistics table;
   `dist_q90_km` stays, because the zoom row and the comparison with 07 use it.
4. **A zoom row**: one more row of maps, each day cut to its own 90 % region
   (`--zoom=`, the wetland by default). The rows above share one window across
   all days, which is what makes them comparable and also what makes day 1 a dot
   in the middle of it.

The output files carry `kernelonly` where they carried `hsm{set}_{MM}`, so the
habitat-weighted maps of earlier runs stay on disk under their own names and
`redraw` cannot mix the two. Checked on *Tetrax tetrax* (15 km window) and
*Columba livia* (226 km window, roost fidelity 0.98, whose 90 % region is the
wetland patch itself).

## 2026-12-22 — Anne Scharf (asked) · check_8 groups only the water inside the outbreak site's Ramsar polygon

*(**Reversed 2026-12-23** by the answer to 1.1 / 1.5 — Ramsar is orientation
only and any contiguous wet area is a wetland. The restriction survives as
`--ramsar=active|all` and is no longer the default. See the entry of 2026-12-23
on the nineteen answers.)*

Asked, hours after the first version: *"in check_8, apply only within ramsar
polygon in the case for donana"*. The script had grouped every wet cell of the
region, designated or not. It now masks the water with 03's `ramsar_cover{c}.tif`
**and** with the Ramsar id of the site this run is about (`site_id` /
`site_pattern`, the same selection 05–07 use for their start cells), so the cells
it groups and the cells the model can start from are one set. `--sites=all`
widens it to every Ramsar site in the region and writes to `..._allsites.*`, so
the two cannot be confused. The outputs were renamed
`water_patches*` → `ramsar_water_patches*`.

Why it matters, and it is not cosmetic: of the 1730 wet cells in the Doñana
region only **209 (12 %) lie inside the Doñana polygon**, and the 570-cell patch
the first version called "the marismas" was mostly undesignated water. Those 209
cells are exactly 03's start cells for the site — and they fall into **46
disconnected patches**, the largest 44 cells (30 km²), 6 of them cut by the site
boundary with water continuing outside. So "the wetland" and "the site" are two
different objects at Doñana, and the model starts from the second.

Consequence for check_10, decided with it: it now runs **three** start surfaces,
not two — `point` (one pixel), `wetland` (the connected patch that pixel sits
in) and `site` (every wet cell of the Ramsar site, i.e. exactly what 07
convolves). All three by default. A start point in water just outside the
polygon now has no wetland patch and the script says so instead of inventing one.

**Still an assistant default**: that a patch is cut by the site boundary rather
than followed into undesignated water. The flag `touches_site_edge` names the
patches where that happens (6 at Doñana), so the cost of the rule is visible.

---

## 2026-12-22 — Anne Scharf (asked) · Three new checks: wetlands as patches, four fixed case species, one pixel vs the whole wetland

Asked for, in order to decide the next steps: a raster of wetlands as contiguous
cells; four species fixed once (high / low roost fidelity, short / long max
step) and reusable across exercises; and the chain run from a **specific
starting point**, both from that one pixel and — as the model does it — from the
whole wetland. Written as `check_8_water_patches.R`, `check_9_case_species.R`
and `check_10_point_vs_wetland.R`. None of them is a pipeline step and nothing
downstream reads them.

Four choices in them, all **assistant defaults** unless marked, open to being
overruled:

1. **A wetland is an 8-neighbour connected group of wet cells** (check_8),
   *(the "whole region" part of this was **narrowed the same day** — see the entry
   above: the water is cut to the outbreak site's Ramsar polygon.)*
   `directions` from `00_settings.R`, with the wet rule taken unchanged from 03
   (PROBA seasonal + permanent 2019, `wet_min_share_pct`, land only) so the two
   cannot drift apart. The Ramsar id is attached afterwards as a **label**: a
   patch may carry none (undesignated water) or several (it bridges two sites).
   Consequence: two marshes one dry kilometre apart are two wetlands, and a
   patch cut by the region boundary has an area that is only a lower bound
   (flagged `on_region_edge`). At Doñana: 402 patches, the marismas one patch of
   570 cells / 390 km².
2. **The four cases are chosen once and written to a file** (check_9), because
   check_5 chose them inside itself and a rerun of 04, a changed `tail_rule` or a
   changed species list silently moved the choice. check_5 now reads that file
   too (`--ownpick` to choose its own). "Short / long max step" is the kernel
   **window** under the current `tail_rule`, not the raw largest observed step.
3. **A case species must have a suitability defined at the start point**
   (check_9 `--start=`): with only "has a map for this month", case 1 came out
   *Tetrao urogallus*, which 07 drops at Doñana for exactly this reason. With the
   marismas start point the four are *Tetrax tetrax*, *Numenius phaeopus*,
   *Columba livia*, *Aquila chrysaetos*.
4. **Both starts are compared on the same ground** (check_10): the same chain
   (`conv_day()`), the same real monthly suitability map, the same day count per
   species from 01, distances measured from the **same point** in both runs. The
   start surface is the only difference. Day 0 is drawn as a panel, because it is
   that difference.
   *(**Superseded 2026-12-23**, see the entry at the top of this log: check_10
   now runs the kernel ALONE — no suitability map, no land mask, its own
   `conv_day_kernel()` — from the point and the wetland only, with 50/95/99 %
   contours and a 90 % zoom row. The numbers quoted just below were measured
   WITH the suitability and are not comparable with what it writes now.)*

What it already says, from the marismas point (−6.0875, 37.2542), 90 % distance
wetland / point: *Tetrax tetrax* ×14, *Columba livia* ×3.5, *Aquila chrysaetos*
×0.96. The wider the kernel, the less the shape of the wetland matters — at a
kernel window of 226 km the single pixel and the 390 km² wetland are the same
answer. Nothing is decided from it yet.

**One shared-code change**: 07's `one_day()` moved **unchanged** into
`00_kernel_functions.R` as `conv_day()`, with `rs` and the probability floor as
arguments; 07 calls it through a one-line wrapper. Two copies of the
reachable-set normalisation would have been two models.

---

## 2026-12-22 — Anne Scharf (asked) · The seasonal data inventory is a script, `14_data_coverage.R`

Asked for a table saying which species have kernel, habitat suitability,
abundance and viraemia data between May and October, marked full or partial. It
is the inventory open question 4.11 needs, so it was written as a numbered
script rather than a one-off query: `14_data_coverage.R`, outside the per-site
chain, reading only 01 and the four data folders.

What it says for May–October over the 191 kernel species (suitability set 2025):
**69 have all four for the whole season**, 13 for part of it and 109 never have
all four at once. Per source: kernels full 149 / partial 37 / none 5, suitability
97 / 11 / 83, abundance 103 / – / 88, viraemia 150 / – / 41. It decides nothing —
4.11 is still open — but it is now a count rather than an impression.

Four choices in it are **assistant defaults**, open to being overruled:

1. **The universe is the 191 species with a kernel folder** (`--universe=all`
   widens it to all 1692 species named anywhere, for the data inventory only).
   A species without a kernel cannot be dispersed (decision 2026-12-15).
2. **A month counts for the kernels when the raw non-migratory steps include it**
   (`min_steps = 1`). The *fit* is pooled over the year, so a species with a fit
   has a usable kernel in every month; what is counted is whether the tracking
   behind it was measured in the season we model. 37 species are partial under
   this and 5 have a fit but no non-migratory step between May and October at
   all (*Balearica pavonina*, *Ithaginis cruentus*, *Puffinus yelkouan*,
   *Rynchops niger*, *Uria aalge*). Nobody has decided what a kernel measured
   out of season should mean, and the chain uses it today without a word.
3. **Viraemia is counted as covering every month**, because the delivered table
   has no month in it; the table carries `viremia_monthly = FALSE` so the column
   is not read as seasonal.
4. **A month of abundance is covered when every week starting in it is on disk.**
   Today a species folder holds all 52 weeks or none, so this only guards against
   a partial delivery.

## 2026-12-22 — measured, nobody has decided · Four species are dropped from runs by their NAME, not by missing data

Found by 14: the suitability maps, the eBird layers and the WNV table all follow
the newer checklist, the kernel folders the older one. `kernel_species()` in
`00_settings.R` matches the kernel spelling against the map names alone, so
*Larus ridibundus*, *L. melanocephalus*, *L. genei* and *L. audouinii* are left
out of every run although they have maps (as *Chroicocephalus ridibundus* etc.),
abundance and viraemia — black-headed gull among them. 01 already bridges these
names for the epidemiology, with a synonym list; 14 reads that list back and
applies it to all four sources, which is why the two disagree: for July 2025, 14
counts 103 kernel species with a suitability map where `kernel_species()` finds
99, and the difference is exactly these four. **Nothing was changed in the
pipeline** — this is open question 6.1 and the fix (one synonym bridge in
`kernel_species()`) would change which species are in every run, so it is for
Anne Scharf to decide.

## 2026-12-22 — Anne Scharf (asked) · `stay_km` stays at 500 m, now because it was measured

Asked why `stay_km` is 500 m and what another value would do. Two answers.

**Why it was 500 m: nobody wrote it down.** It was in the code before today, it
has no entry in this log, and the only justification anywhere was the inline
comment "~half a cell" — i.e. it was chosen for the raster (1/120° ≈ 0.927 km),
not for the birds. That is an unrecorded default of exactly the kind this log
exists to prevent.

**What another value does: measured, and 500 m wins.** The observed
roost-to-roost displacement does not depend on `stay_km`, so the threshold can
be scored objectively — recompute `stay_share` at each candidate, re-chain as
`check_6` does, and compare the modelled q90 against the observed one at
lags ≥ 2, which is out of sample because `stay_share` is calibrated on lag 1.
Over the 99 July species and 470 species-lags, with the verdict set held fixed:

| `stay_km` | median model/observed q90 | within 2× | median \|log₂ ratio\| |
|--:|--:|--:|--:|
| 0.10 km | 1.305 | 62 % | 0.779 |
| 0.25 km | 1.155 | 64 % | 0.728 |
| **0.50 km** | **0.979** | **63 %** | **0.699** |
| 1.00 km | 0.806 | 61 % | 0.737 |
| 2.00 km | 0.578 | 53 % | 0.939 |

The chain is **insensitive between 0.25 and 1 km** and degrades outside it (30 %
too wide at 100 m, 42 % too narrow at 2 km). A finer sweep puts the perfectly
calibrated value at about 0.47 km, and 0.50 km minimises the typical error over
0.35–0.70 km. **Decision: leave it at 0.5 km** — the raster-convenient value is
also the calibrated one, and moving it to 0.47 would be false precision inside a
flat optimum.

Recorded in `validation.md` §5b, `roosts.md` §2 and the comment on `stay_km` in
`00_settings.R`, which no longer claims the value was never varied. Caveats on
the record: the criterion rests on the same roost positions as the model, so it
cannot detect an error in the roost definition (open question 3.14); and it
varies one global number, not the rule — a per-species threshold scaled to each
species' own movement is untried.

The sweep is in the repository as `spillover/scripts/check_7_stay_km_sensitivity.R`
(added the same day, on request), so the numbers are reproducible rather than
quoted. Unlike `check_6` it does **not** assert: it is a sweep, not a pass/fail,
and it always includes the value in use so the table says where we stand.

## 2026-12-22 — Anne Scharf (asked) · What a roost is, written down — and nocturnal species are an open gap

Asked how roosts are defined, how "the same roost" is told from a new one,
whether the criterion is species-specific, and whether nocturnal species were
inverted. Answering it needed no code change; it needed the definition written
down, because it was spread across a delivered CSV, one setting and two scripts.
New document `spillover/docs/roosts.md`, registered in `docs/README.md`.

What it records, all of it pre-existing behaviour rather than new decisions:

- **A roost is the median NIGHT position of a day cycle**, nautical dawn to
  nautical dawn. We do not compute it: it arrives as `x_1, y_1`, one row per day
  cycle, in the kernel developer's `3_active_moves_cleaned.csv`. We never see a
  raw fix. A roost here is a daily summary statistic, not a place.
- **"Stayed" is one distance threshold and nothing else**: consecutive cycles
  whose roosts are < `stay_km` = 500 m apart. No clustering, no site identity, no
  revisitation — a bird alternating between two roosts 2 km apart scores
  `stay_share` 0 although it only ever uses two.
- **The threshold is global, the result is per species.** 500 m is half a grid
  cell (1/120° ≈ 0.927 km), chosen for the raster and never varied; `stay_share`
  is measured per species and runs 0.15–0.98 over the July Doñana 99, median
  0.56. A threshold scaled to each species' own movement would be defensible and
  has not been tried.

**The gap, raised as open question 3.14 (🔴):** nothing in `spillover/` treats a
nocturnal species differently — there is no diurnality flag anywhere. The kernel
developer's answer says the excursion is measured "from the median night
position to day locations *(for diurnal species)*", and **that parenthesis was
never followed up**; it is not in `kernels/questions.md`, so it was never asked.
If one rule was applied to all 191 species, then for a nocturnal bird the anchor
is the centre of its active night range rather than its roost, and `sl_max` is an
offset between two places rather than an excursion radius. The validation would
not catch it, because `check_6` builds model and benchmark on the same anchor.

Measured, so the size of it is on the record: five species of the July Doñana
run are nocturnal or crepuscular (*Asio flammeus*, *Bubo bubo*, *Gallinago
gallinago*, *Ixobrychus minutus*, *Nycticorax nycticorax*). They move less and
stay put more than the other 94 (median `stay_share` 0.74 against 0.55, median
excursion 0.61 km against 2.80 km) — consistent with the swap, but equally with
the genuine ecology of owls, bitterns and snipe, and with n = 5 the comparison
cannot settle it. They hold 3.6 % of the `step1` weight and 2.4 % of `ap`, and
only the night heron carries any `ap` weight, so no Doñana number turns on it
today. It should be asked of the kernel developer before the deliverable claims
the kernels are species-appropriate.

## 2026-12-22 — Anne Scharf · The real WNV infection parameters replace the simulated epidemiology, and competence with it

The estimated WNV infection parameters arrived
(`spillover/data/estimated_WNV_infection_parameters/`,
`WNV_uncalibrated_T6_dispersal_parameters.xlsx`, 1597 species, threshold
6 log₁₀ PFU/mL, with a `details_table.txt` that says how to use them). **The
instruction that came with the data is followed as written and no earlier
assumption is mixed into it** (user's words: "take the instructions of the true
data as truth, and ignore any previous way of doing it ... there should be no
mix"). What changed:

- **`01_simulate_epi_table.R` is gone**, replaced by `01_epi_parameters.R`; the
  old script is parked in `spillover/scripts/reserve/` and the placeholder table
  it wrote stays in `spillover/results/simulated/epidemiology/`, read by
  nothing. The new table is `spillover/results/epidemiology/`. **No input of
  the chain is simulated any more.**
- **The daily weight is `W(s,d) = P(s) · I(s) · f(s,d)`**, exactly as the txt
  prescribes: *P* the probability of exceeding the threshold, *I* the mean
  infectious intensity (AUC excess ÷ infectious duration), *f* the fraction of
  day *d* inside the window *L … L+D*. `epi_weights()` in `00_settings.R`
  computes it and returns *f*, *P* and *I* beside it; 07, 08 and 09 pick it up
  so the epidemiology still enters the chain through one function. 07 and 09
  needed only their wording changed; 08 lost its competence branch, its
  `status_apc` / `a_apc` machinery and renamed the weight column `infectious` to
  `epi_weight`, and `check_5`, which read that column, had to follow. `infectious_from_day` is now *L* and `infectious_to_day` *L+D*; the
  placeholder's `incubation_days + transmission_days` split has no counterpart
  in the data and is gone.
- **P·I applies to every weighting, `step1` included** (user, asked
  explicitly). `step1` therefore no longer means "every species counts
  equally": it means "the epidemiology alone, no abundance". `weight_label()`
  and every figure caption say so.
- **The `apc` weighting is removed.** It multiplied `AUC_above_PFU6` from
  `All_Species_Merged.xlsx` in as host competence; the new *I* is the AUC above
  the *same* 6 log₁₀ PFU/mL threshold divided by the infectious duration, so
  `apc` would have counted competence twice. `community_weights = "apc"` now
  stops with that message, 08 writes two tables and 13 compares two.
  `All_Species_Merged.xlsx` is still read by 08, for prevalence (`global_ratio`)
  alone.

  *(Confirmed by the data provider later the same day: a "clarification" added
  to the foot of `details_table.txt` says that P "substitutes AUC above 6
  PFU/ml.....this was one of your questions.....now is a continuum and you will
  be able to play with more species." So the removal rests on the provider's own
  statement, not only on our reading that I is the AUC above the same threshold.
  Measured: the old column is > 0 for 11 of the 99 July species, P for all 99.
  No code changed — the formula W = P x I x f is the same one the txt
  prescribed before the clarification.)*

  This answers open questions **4.5** (yes, the new table replaces
  `AUC_above_PFU6`) and **4.4** (the column is not used any more); both moved
  to `answered_questions.md`.
- **`n_days_max` is 6 instead of 14.** The longest window in the delivery is
  4.42 days, and the txt says there is no need to model more than 5 days of
  dispersion. The cap stays one day above the data so it is a guard rail, not a
  silent truncation (**assistant default**: the txt allows 5 or 6, and 6 was
  chosen so the cap never binds on the delivered data). Because *L* ≥ 1.57 d,
  **no species is infectious on day 1** and the day-1 community surface is empty
  for every weighting.
- **The latent period is a weight, not a delay.** 07 propagates every species
  from day 1; the days inside *L* simply carry W = 0. A bird that becomes
  infectious on day 3 is therefore infectious wherever three days of dispersal
  have taken it, not back at the wetland. This was already how the code worked,
  but with *L* ≥ 1.57 d it is now the most load-bearing assumption of the
  epidemiology — it is what makes the day-3 surface wide rather than a one-day
  kernel — so it is written down here rather than only in a code comment.
  A species whose window is longer than `n_days_max` is truncated and 07 says
  so; one with a degenerate window (end ≤ start) is flown for one day at
  weight 0.
- **Names.** The delivery follows a newer checklist than the kernel folders, so
  142 of the 191 kernel species match outright. `01_epi_parameters.R` carries a
  list of **8 genus changes of the same bird** (*Larus ridibundus* →
  *Chroicocephalus ridibundus*, *Ixobrychus minutus* → *Botaurus minutus*,
  *Anthropoides virgo* → *Grus virgo*, *Grus vipio* → *Antigone vipio*,
  *Accipiter gularis* → *Tachyspiza gularis*, and the three other *Larus*),
  taking it to 150. The remaining 41 are non-European birds the table does not
  cover — mostly Neotropical and Nearctic, with a handful of African and Asian
  hornbills and vultures (only two are Australasian); **none of them is in the 99-species July 2025
  Doñana run**, so the epidemiology filters nobody there (bears on 4.11).
  **Assistant default:** the synonym list is the assistant's own. Every entry is
  a genus change with an unchanged epithet, which is what makes it safe to apply
  automatically; anything else is reported as uncovered and never guessed. It
  decides whether 8 of the 191 species get an epidemiology at all, and one of
  them — *Ixobrychus minutus* — is in the live Doñana run, so it is worth a
  second pair of eyes.
- **Verified** against the worked example of `details_table.txt`: for
  *Acanthis flammea* the script reproduces f = 0.000, 0.188, 1.000, 0.867,
  0.000 and W = 0.000, 0.095, 0.504, 0.437, 0.000, total 1.036, to three
  decimals. 01, 04 and 08 have been run and their outputs are on disk
  (`results/epidemiology/`, `results/kernels/step_stats/rfc291e/`, and the two
  weights tables under `r00b900/community/`). 07, 09, 10, 11, 12 and 13 were
  exercised on a two-species Doñana run to prove the chain end to end, and that
  run folder was then DELETED so a 2-species result could not be mistaken for a
  99-species one — so **no full run of this epidemiology exists yet**: 05
  onwards still has to be run before there is a figure to quote.
- **The run hash changed** (`epi_digest` is a digest of the table's contents,
  and `epi_missing` was added to `run_settings`): Doñana July 2025 is now
  `r00b900`. Every day surface has to be recomputed — which is the point of
  putting the table in the hash. *(Added 2026-12-22, same day: the **step hash**
  moved too, `rbc7616` → `rfc291e`, because `n_days_max` 14 → 6 is part of
  `step_settings`. So **04 has to be re-run as well**, not only 05 onwards.)*

**Assistant default, nobody having decided it:** `epi_missing = "zero"` in
`00_settings.R`. A species with no WNV infection parameters is propagated for
one day and contributes nothing, instead of the old fallback of `n_days` days at
weight 1 — a bird with no evidence that it amplifies WNV must not become the
most infectious bird in the community. Nothing triggers it at Doñana; set
`epi_missing = "one"` for the old behaviour. The other side should overrule this
if a run on species the table does not cover is planned.

**Still open:** the curves are **imputed and uncalibrated**, so the ordering of
species is usable and the absolute level is not. Every figure says so, and
question 4.6 (single numbers or distributions) is unchanged — the delivery gives
conditional means, not spreads.

## 2026-12-22 — Anne Scharf (asked), the fixes an assistant default · Every script and document audited against the code

Asked for after the epidemiology overhaul: go through all the scripts, the checks
and the reserve ones, and all the documents, and make them true again. Four
sweeps (pipeline scripts, checks + reserve, `spillover/docs/`, the READMEs and
this record), each one checking claims against the **code and the data**, never
against another document. What was found, beyond terminology:

**One real trap.** `reserve/01_simulate_epi_table.R`, retired that morning, still
wrote to `epi_file` — which now names the REAL table. Running it overwrote the
estimates with placeholders and then stopped the whole pipeline, `read_epi()`
finding no `prob_exceedance`. It happened once in this session before it was
noticed. The script now writes a hard-coded path into `results/simulated/` and
carries a retirement banner. **Decision: a retired script must not be able to
touch a live path** — parking it is not enough.

**Two real bugs in `check_5`.** Since the overhaul `epi_weights()` returns both
`inf_fraction` (f) and `weight` (W = P·I·f), and check_5 was still reading the
weight as if it were the fraction of the day: a fully infectious day of
*Numenius phaeopus* was titled "infectious 51 %", and a species that never
becomes infectious would have been labelled "incubating" on every day. The stats
now carry f as well, the titles give both ("infectious 95 % of the day · weight
0.348"), and the latent branch keys on f. `check_4` quoted `seas$seasonal_only`,
a column that does not exist and only worked through `$` partial matching, in the
one place its own comment says to quote the start-cell count instead.

**Numbers that cannot be reproduced were marked, not deleted.** Day counts of
"3 to 10 days", the day-8 suitability slopes, the day-10 Doñana example in 09 and
in open question 3.13, the urban arrival "day 3 … fell back from day 5", the
abundance comparison of validation.md §7: all measured under the simulated
epidemiology, on run hashes that no longer exist. Each now says so where it
stands. The rule applied throughout: a measurement from a superseded run is
evidence for the choice it motivated, not a current number, and it keeps its
place with a banner.

**Also changed:** `apc` and `AUC_above_PFU6` are gone from the live documents
(how_it_works §5 now carries W = P·I·f, the two-weighting table and the
uncalibrated-curves caveat); "incubation" is "latent period" everywhere the code
and the source use that word; four wrong output file names in the script headers
(05, 07, 09 and the urban mask of 10/12); the dead step numbers 03b and 06b in
`00_settings.R` and the pre-renumbering headers of the two Copernicus scripts;
the undocumented flags (`--species=` in 07, `--weights=` in 10–12, `--named=` in
12, `--weights=LIST` in run_site.sh); `01` added to the "run after" lines of 07,
09 and 10, which stop without its table. The five archived documents got the
banner they were missing. The question register: **3.7 moved to
`answered_questions.md`** (the delivered windows all close by 4.42 days, so "5
days or until the infectious period is over" coincide), 3.13 restated without its
simulated-table example, and the header recounted — **37 open, 8 🔴 / 23 🟠 /
6 ⚪**. `step_hash` `rfc291e` / `run_hash` `r00b900` are now quoted in
`scripts/README.md`, and the note that 04 must be re-run too was added to the
overhaul entry below.

Not changed, deliberately: `hsm/` (nothing in the overhaul touched it), the
contents of `docs/archive/` and `docs/kernels/` beyond their banners, and the
older entries in this log, which history supersedes rather than edits.

## 2026-12-22 — Anne Scharf · `check_5` draws every step twice, per case and on one scale

The three figures of `check_5` put each of the four cases on its own window and
its own colour scale, which is the only way to SEE a species whose surface is
three orders of magnitude smaller than its neighbour's — and makes the rows
impossible to COMPARE, which is what the check is for. Each step is now drawn
twice, six figures: `check_kernel_cases*.png` as before, and
`check_kernel_cases*_same_scale.png` with one window and one colour scale for
all four rows. Nothing about the model changed; these are display settings and
move no hash.

Two sub-decisions, **assistant defaults**:
- **The shared window is the 90 % distance of the widest case on its last day**
  (`--sharedzoom=`, 1.05 ×), as asked, and not the 99 % the per-case figures use:
  the cases span orders of magnitude, so a window cut at the widest 99 % leaves
  the compact ones a single pixel. Today that is 92 km (step 1) / 75 km (step 3).
- **The same-scale figures are drawn on one grid as well as one scale**
  (`--sharedcells=`, 120 from centre to edge, so 0.77 km at Doñana's step-1
  window). The rows are COMPUTED at a cell size set per species by construction
  (the kernel window spans `cells_per_radius` cells), and a common cell size
  cannot be computed: a 1209 km kernel window on a 0.8 km grid is a kernel of
  3000² cells and a day-5 surface of ~10⁸. The finished surfaces are therefore
  **re-gridded for drawing**: a row computed more finely has its probability
  summed into the common cells (mass-conserving), a row computed more coarsely is
  drawn in blocks of its own cell size (`regrid_centred()`). Nothing is
  interpolated — the blocks of the wide-ranging row ARE the resolution it was
  computed at, now visible instead of hidden by a per-row cell size — and a pixel
  means the same thing in every row: the chance of being in that cell. The
  alternative considered and rejected was colouring probability density per km²
  on each row's own grid, which equalises the units but leaves the pixels
  different sizes. The shared colour scale is anchored on the WEAKEST row's peak,
  `--shareddecades=` (2) below it, up to the strongest — a fixed number of decades
  below the strongest peak paints the widest species flat, the peaks themselves
  lying several decades apart.

The per-case figures now carry the **95 % and 99 % circles** beside the 90 % one
(dotted and dot-dashed), and the panel subtitles name all four distances: the gap
between the 90 % and the 99 % circle is the weight of the tail, which is what
tells *Columba livia* (90 % 8.4 km, 99 % 32 km) from *Numenius phaeopus* (90 %
57 km, 99 % 385 km) and is invisible when only the 90 % is drawn. The same-scale
figures keep the 90 % alone, the other two being outside their window by
construction. `q95_km` is a new column in `check_kernel_cases_{fit_id}.csv`.

## 2026-12-22 — assistant default · A figure takes its window from the last day that HAS a surface

`run_site.sh Donana` failed at step `09_ap` (run `20261222_003526`), after every
raster and CSV had been written, in the figure block: `win <-
ext(trim(com_list[[n_days_run]]))`, and `trim()` errors on an all-NA raster
("only cells with NA found"). Day 10 is all NA under `ap` because the only two
species still being propagated that day — *Circus cyaneus* and *Falco
columbarius* — are winter visitors with an eBird abundance of 0 at Doñana in
July, so every weight is 0. That is the right answer, and 09 already warns about
it; what was wrong is that the map insisted on drawing that day.

09 and 10 now pick the window from the **last day with any non-NA cell**, falling
back to the full grid, which is what 12 already did (`live_days`). Nothing about
the model changed — the surfaces of the failed run are valid — and no step
before 09 has to be re-run: `run_site.sh Donana 2020 --from 09 --weights=ap`.
13 was left alone: it chooses the day with the most infectious species, which
cannot be an empty one.

Whether the chain should instead stop at the last day somebody is infectious is a
real question, not a bug; it is now **open question 3.13** and the trailing empty
days stay, written as zero surfaces with `total_weight = 0`.

## 2026-12-21 — Anne Scharf (asked), format an assistant default · `run_site.sh` times every step

Asked for: a table of how long each script took, as a guide to how long the next
run will take. Runs before this have no timings: the logs carried no start time
and are overwritten per day, so they could not be reconstructed. The format
and where it goes are an **assistant default**: one row per step (run_id = start of
the run, site, outbreak date, year, weightings, step, script, weighting, start,
end, seconds, h:mm:ss, ok/failed), printed with a total at the end of a run (also
a failed one), written to `spillover/local/logs/{site}_timings_{run_id}.tsv`, and
appended to `spillover/local/logs/timings.tsv`, which keeps all runs. The
species count is not recorded there (the shell cannot see it), so a 4-species test
run and a 99-species run must be told apart via `n_species` / `species_subset` in
`run_settings.csv`.

## 2026-12-21 — Anne Scharf · The documents are split by job, one home per fact

Five documents overlapped: the "reachability envelope" correction appeared in 7
files, roost fidelity in 6, the mallard's 79 % in 4, the PROBA/Esri comparison in
3 — numbers that drift apart as soon as one copy is edited. `spillover/docs/` is
now one job per file: `how_it_works.md` (the method), `validation.md` (what was
measured), `limitations.md` (what it does not do), `open_questions.md` and
`answered_questions.md` (the register), `for_collaborators.md` (the same model
for partners, renamed from `pipeline_for_collaborators.md`), with `README.md` as
the index that says where a new fact goes. Operating detail stayed with the
scripts, in `spillover/scripts/README.md`; reasoning stays here in this log.

`pipeline_steps.md` and `decided_steps.md` were split three ways and are now
stubs pointing at what replaced them, because other documents name them. The
originals, the three decided proposals (`community_dispersal_approach.md`,
`urban_arrival_proposal.md`, `decisions_due_full_kernel_set.md`) and the kernel
correspondence moved whole and unedited into `docs/archive/` and `docs/kernels/`
— nothing was rewritten or deleted. Checked afterwards: every number in the three
originals appears in the live set, except the stale "220 starting cells" from
before PROBA, and no markdown link in the live documents is broken.

## 2026-12-21 — Anne Scharf · The question tables drop the "who" column

`open_questions.md` and `answered_questions.md` are now four columns: number,
priority, question, status. Who could answer a question was judged not relevant
to keep per row — it was mostly "project" anyway, and for the settled ones who
decided is in this log. The number and priority columns are given tiny relative
widths in the separator row, so the question and the status share the page.

## 2026-12-22 — assistant default · The documents were audited against the code

Every live document was checked claim by claim against the scripts, not against
the other documents. Seven things were wrong and are fixed: `for_collaborators.md`
said abundance, prevalence and competence were "still to be added" (they are in
08/09 since 2026-12-21) and that a run "fails outright" when the chain disagrees
with the tracking data (it reports the ratio; `check_6`, run per kernel set, is
what fails); the tail rule had changed in the code without an entry (see below);
`how_it_works.md` and `limitations.md` described off-map mass as redistributed,
which the reachable-set normalisation changed — the weighted step now never puts
mass on an undefined cell, and the 9.7 %/22 % figures belong to the older scheme;
`scripts/README.md` said 09 uses the DEGURBA classes (it is 10), still told the
reader to unzip the PROBA archive and fetch Ramsar by hand, and implied all four
report sites were configured when only Doñana is; `results/simulated/README.md`
still used the pre-renumbering script and folder names and said nothing read
`epi_file`, which has been load-bearing since 2026-12-18.

Mechanical checks that now pass: every setting, function and file name in
backticks exists in the code; every path named exists on disk; no document names
a retired script or folder. The numbers were re-measured rather than copied — 99
species with a kernel and a July map, 191 kernel deliveries, 4705 suitability
maps, run lengths 3–10 days, `stay_km` 0.5, `urban_levels` 0.1/1/5 %.

## 2026-12-22 — recorded late · The tail is cut at the empirical 99.9 %, not at the largest observed step

Found while auditing the documents against the code: `tail_rule` has been
`"quantile_obs"` with `tail_quant = 0.999` since the full kernel set arrived (it
is already `quantile_obs` in commit fda6be8, 2026-12-21), which **reverses the
entry of 2026-12-17 below**, and no entry was written at the time. The reason is
in `00_settings.R` and was demonstrated by the 100-species run: under
`max_observed` one absurd step sets the kernel radius, and a single GPS outlier
made a run impossible. Over the 99 species of the July run the truncation
distance is median 362 km / max 1209 km under `quantile_obs` against median
631 km / max 1685 km under `max_observed`. Open question 2.2 stays open — this is
what the code does meanwhile, not the final rule. `how_it_works.md` and 2.2 said
the old rule until today and now say this one.

## 2026-12-21 — Anne Scharf · New open question 4.11: which species the analysis uses

Raised, not decided: should the analysis use only species that have all four of
a kernel, a suitability map, an abundance and epidemiological data, or everything
with a kernel and a map? Today the answer falls out of the weighting rather than
a decision — 99 species for `step1`, 29 for `ap`, 1 for `apc` — and epidemiology
filters nothing because 01 simulates a row per species with a kernel. Recorded as
`open_questions.md` 4.11 and as a comment on `kernel_species()` in
`00_settings.R`, which is where the species set is built.

*(Superseded 2026-12-22: the epidemiology is no longer simulated. It covers 150
of the 191 kernel species and all 99 of the July run, so it still filters
nobody at Doñana, and `apc` is gone — the split is 99 for `step1`, 29 for `ap`.
See the entry at the top of this file.)*

## 2026-12-21 — Anne Scharf · Open questions and answered ones live in two files

`open_questions.md` had grown to 49 rows of which 11 were settled, so the list
that is meant to show what still needs deciding was mostly archive. The settled
rows moved to `spillover/docs/answered_questions.md` keeping their numbers
(1.2, 1.4, 2.1, 2.3–2.7, 3.2, 4.10, 5.4), because code and documents refer to
them by number. `open_questions.md` now holds the 38 that are genuinely open —
18 unanswered, 14 running on a provisional assumption, 2 waiting on someone, 4
half implemented — sorted by priority within each part, with a count of the nine
that block the model at the top. The rule is unchanged and restated in both
files: a question is closed by moving it with its number, never by deleting it.

## 2026-12-21 — Anne Scharf · The downloads are step 02, the wetlands step 03

The Ramsar site boundaries were the last input nobody could rebuild. RSIS serves
them from its GeoServer (`ramsar_sdi:features_published`, zipped shapefile),
which is what the "Boundaries" export on rsis.ramsar.org calls, so
`02_download_layers.R` now fetches them too — verified by downloading the live
file: same seven columns, Doñana present under `ramsarid` 234, 7467 sites against
the 7465 of the hand-made copy of 2026-12-15, because RSIS republishes as sites
are designated. For that reason 02 never re-fetches a Ramsar folder that is
already there: a run must not change the wetlands under its own results. The
centroid layer is taken as well and nothing reads it; it holds 2537 features on
the server, exactly as in the hand-made download, so that is the layer and not a
server-side cap. Archives go to a temporary file, so a hand-downloaded zip in the
folder is left alone.

With the downloads now covering everything 03 reads, the two swapped numbers:
**02 is `02_download_layers.R`** and **03 is `03_ramsar_wetlands.R`**, so the
numbering follows the order of work. The order is
`01, 02 → 03 → 04 → 05, 06 → 07 → … → 13`; 180 references and the file names
were updated across 27 files, and `run_site.sh` calls the wetlands step as 03
(the download stays outside it, being run once rather than per site).

## 2026-12-21 — Anne Scharf · The PROBA water layers are downloaded by script, not by hand

02 was `02_download_layers.R` and is now `02_download_layers.R`: it fetches both
data sets the chain needs but does not make — the PROBA/Copernicus surface water
of Zenodo 11164943 (for 03) and the GHSL layers (for 10) — so `spillover/data/`
can be rebuilt without anyone downloading anything by hand. `--skip=proba` and
`--skip=ghsl` do one half; files already present are left alone.

The record turned out to be a single 446 MB archive rather than separate files,
and the chain reads only two of the rasters in it, so 02 unpacks just those
(7 MB) and deletes the archive — `proba_all` and `proba_keep_zip` at the top of
the script change that. Verified by downloading the archive for real into a
scratch folder: both extracted layers are byte-identical to the manual download.

**This moves 02 before 03** in the order (03 reads the water layers), so the
pipeline is now `01, 02 → 03 → 04 → 05, 06 → 07 → … → 13`. 02 is still not part
of `run_site.sh`: it is run once, not per site.

## 2026-12-21 — Anne Scharf · `spillover/data/` is flat, and documents itself

The `raw/` sublevel is gone: `kernels/`, `abundance/`, `ramsar/`, `ghsl/` and
`ERProbaLLC2019Water/` moved up beside `hsm_maps/`, `europe/` and
`grid_template_1km.tif`, so one folder with no sublevels holds everything that
goes to Globus and a colleague sees the whole input set at a glance. Every path
in the scripts and documents was rewritten. `spillover/data/README.md` is new:
one row per folder — content, origin, size, which scripts read it — plus what to
transfer when the full 315 GB is not worth moving.

## 2026-12-21 — Anne Scharf · The shared record gets its own top-level folder

`collaboration/` (this folder) holds `working_together.md` and this log, instead
of `spillover/docs/`: they govern both pipelines, and inside a component's docs
folder they were easy to miss. `spillover/README.md` was written at the same
time, in the shape of `hsm/README.md`, so each pipeline has one overview —
aim, folders, order of the scripts, and what to keep in mind — and the top-level
`README.md` now links all three.

## 2026-12-21 — Anne Scharf · The repository is the shared memory of two assistants

Two people work on this model, each with their own Claude Code session, and
neither sees the other's conversation. `collaboration/working_together.md` says
what each side must write down and where; this log and
`spillover/docs/open_questions.md` are the two files to read at the start of a
session. The collaboration documents sit in their own top-level folder rather
than inside `spillover/docs/`, because they govern both pipelines. The top-level `CLAUDE.md` says
the same in short, so an assistant is told before its first edit. Nothing is
deleted from the record: a reversed decision gets a new entry, an answered
question keeps its row and changes status.

## 2026-12-21 — assistant default · Comments and documents swept for stale numbering

Every script's comments were gone through after the renumbering. Comments were
removed when they described something that no longer exists, repeated the line
below them, or told the story of a fixed bug that teaches nothing; comments that
say *why* a choice was made, what a magic number means, or what repeating a past
mistake would cost were kept and trimmed. Three stale references to an even
older numbering were corrected rather than translated (06's "the grid of 07" is
05; `decided_steps.md`'s "every run of 09" is 07; the urban proposal's "script
11" is 02). Correspondence with the kernel developer was **annotated, not
rewritten**: those documents keep the names they were written with.

## 2026-12-21 — Anne Scharf · Abundance enters the community weighting (step 2)

The second of the two approaches CLAUDE.md asks for is implemented, as **the
same run with different weights**: `08_species_weights.R` writes the weights,
`09_community_surface.R` applies them, `13_compare_weighting.R` compares them,
and `--weights=step1|ap|apc` picks which. Four sub-decisions:

- **09 writes the absolute surface and derives the normalised one** (closes open
  question 4.10 as recommended). `C_n = Σ_s A_s·p_s·c_s·I_s(n)·W_s,n` is
  additive, summable over a city, comparable between days and sites and
  correctly all-zero while everyone incubates; `C_n/sum(C_n)` is what 10–12 read.
  Units are those of the weights — the eBird index, so an *index* of infectious
  birds, not a count, until question 4.2 is answered.
- **Abundance is one number per species**, the weekly eBird index at the wet
  start cells, not a per-cell start weight: the alternative means re-running 07
  for every species, for a difference small beside 4.2 and 4.4.
- **A species without abundance or prevalence carries weight 0 and is named**
  (`status` column), rather than a median stand-in. At Doñana in July that is 70
  of 99 species, worth 71 % of the step-1 community.
- **`apc` is kept separate from `ap`** because `AUC_above_PFU6`, the only
  competence number on hand, is > 0 for 11 of the 99 species and only **one** of
  those 11 also has an abundance layer and a prevalence — so `apc` is a community
  of one bird. It is produced to show the problem (question 4.4), not
  to be used.

  *(Reversed 2026-12-22: `apc` was removed altogether. Host competence is the
  `P·I` of the estimated WNV infection parameters, inside the daily weight of
  every weighting, so a separate competence factor would double-count it. See
  the entry at the top of this file.)*

Measured, four test species: the abundance-weighted community is far more
concentrated — 90 % within 1.2 km of the wetland on day 4 against 7.6 km —
because the far-ranging species that dominate the step-1 envelope have little
abundance there.

## 2026-12-21 — Anne Scharf · The 1 km grid comes from a suitability map, not from the land cover

02 read an Esri class layer only to copy its geometry, which was the sole live
use of `landcover_annual_classes/` in a default run — 488 MB travelling to
Globus for a grid. `grid_template()` (`00_settings.R`) now takes the grid from a
suitability map and caches it in `spillover/data/grid_template_1km.tif`, 97 kB.
Verified before removing anything: the two templates compare equal cell for
cell, and 02 re-run on the new one produced a SMOD layer identical to the old
(max cell difference 0). The copy under `spillover/data/` was deleted; the Esri
shares stay in `hsm/data/env/landcover_annual_classes/` and are read only by the
comparison paths (`wet_source = "esri"`, `urban_source = "esri"`, `check_1`,
the parked Copernicus script), which therefore need the HSM half of the
repository. Amends the entry below.

## 2026-12-21 — Anne Scharf · Everything the spillover chain reads lives under `spillover/data/`

The suitability maps (`data/hsm_maps/`), the Esri land-cover classes
(`data/landcover_annual_classes/`) and `Europe.gpkg` (`data/europe/`) are now
copies inside `spillover/`, so the Globus transfer carries one half of the
project rather than both and `spillover/` reads nothing from `hsm/`. Costs 489 MB
of duplication plus the maps. *(The land-cover copy was removed the same day —
see the entry above; only `Europe.gpkg` and the maps remain copies.)* When a new suitability run is produced it is
copied into `data/hsm_maps/{set}/` and nothing else changes.

## 2026-12-21 — assistant default · Paths are recorded, not hashed

`kernel_dir` left `step_settings` and `hsm_dir` left `run_settings`; what is
hashed instead is `kernel_set`, a digest of the species the kernel delivery
contains. Renaming a folder used to orphan every run built from it, while a
genuinely different delivery at the same path changed nothing. The paths are
written into `run_settings.csv` (`path_kernels`, `path_hsm_maps`, …).
Consequence: both hashes changed again — `step_hash` **rbc7616**, `run_hash`
**rc3b151** for the default Doñana settings. Everything from 04 on has to be
re-run.

## 2026-12-21 — Anne Scharf · The scripts are one numbered sequence, 01 → 13

The weights script had been added as `08a` and the comparison as `08b`, which
put the alphabet in front of the order of work. The chain is now
01, 02 → 03 → 04 → 05, 06 → 07 → 08 → 09 → 10 → 11 → 12 → 13, with the community
surface at 09, urban arrival 10, run summary 11, result figures 12 and the
weighting comparison 13. Old comments and docs were renumbered with it; comments
written under a still older numbering (where today's 07 was called 09) were
corrected at the same time.

## 2026-12-21 — assistant default · `species_subset` survives a rewrite

`run_settings.csv` is rewritten by every step that writes into a run folder,
last writer winning. Only 07 parses `--species=`, so 09 and 10 were erasing the
flag and a four-species test run was recorded as an ordinary run of four
species. `write_run_settings(keep = "species_subset")` now carries it forward.

## 2026-12-21 — Anne Scharf · Habitat suitability is a choice among reachable cells

The weighting is normalised inside each origin's kernel reach
(`Z = w ⊛ K`, `R_n = normalise(conv(R_{n-1} / Z, K) × w)`) instead of over the
whole surface, so suitability steers where a bird roosts tonight and does not
compound to suitability^n by day n. Measured on *Anas platyrhynchos*: the
regression of log(surface day n / day 1) on log(suitability) fell from +1.40
(day 5) and +1.93 (day 8) to −0.06 and −0.02. It changed the results: `p_urban`
fell 13 % on day 3 rising to 51 % on day 8.

## 2026-12-21 — Anne Scharf · The roost kernel is borrowed and checked, not refitted

`K_roost = (1-stay)·K_excursion + stay·δ(0)` with `stay_share` from 04, tested
against observed roost displacement by `check_6_roost_chain.R` (out of sample
median model/observed q90 ratio 0.93). Refitting a true roost-to-roost kernel
belongs in the kernel delivery; until then the check is the guard.

## 2026-12-21 — Anne Scharf · One probability colour scale for every map

`scale_fill_prob()` / `prob_lims()` in `00_kernel_functions.R`, with a fixed
floor at 1 in 10 million per cell and labels that say what the number means.
A data-driven floor spent the palette on a tail nobody acts on and made two
days, species or sites incomparable by colour.

## 2026-12-20 — Anne Scharf · Urban is GHS-SMOD (EU DEGURBA), not our Esri patches

`urban_source <- "ghsl"`: urban = 30, suburban = 21–23, rural = 12–13. The Esri
built-area stand-in stays in the code for comparison. Reasoning in
`archive/urban_arrival_proposal.md`.

## 2026-12-20 — Anne Scharf · The Copernicus CLMS route is parked

The portal was down on 2026-12-15 and PROBA answers the same question better.
The two CLMS scripts moved to `spillover/scripts/reserve/`; they were never
tested against real CLMS data.

## 2026-12-20 — Anne Scharf · The outbreak **year** does not choose the abundance week

Only month and day decide which weekly eBird layer is read, so any outbreak year
can use the one epoch on disk (2023).

## 2026-12-19/20 — Anne Scharf · PROBA/CGLS 2019 defines the wet start cells

`wet_source <- "proba"`. Esri's "flooded vegetation" misses the seasonal
marismas and put the start cells on the coast; Esri and PROBA overlap by Jaccard
0.30 and 174 of PROBA's Ramsar cells are seasonal-only. Trade-off accepted: a
single 2019 epoch instead of an annual series, so the wetland year no longer
follows the outbreak year (open question 1.4).
*(`scripts/README.md` dates this 2026-12-19, `open_questions.md` 1.2 dates it
2026-12-20; same decision.)*

## 2026-12-19 — Anne Scharf · Every run writes into its own hashed folder

`run_hash` over every setting that changes a number, `step_hash` over what 04
depends on, each folder carrying `run_settings.csv`. Before this, a rerun with
different settings silently overwrote the previous one and 09/10 could assemble
a community out of two different models without a word.

## 2026-12-17 — Anne Scharf · The heavy tail is cut at the largest observed non-migratory step

`tail_rule = "max_observed"` (mallard 278 km/day, black stork 661 km/day),
**provisional**: revisit once all kernels are in, because truncated mass is
renormalised inward and so turns rare long jumps into extra probability near
home (open question 2.2).

## 2026-12-17 — Anne Scharf · What step 2 writes is deferred

Deferred to "when the full kernel data set arrives", with the recommendation on
record to write `C_n`. **Superseded 2026-12-21** by the first entry in this log.

## 2026-12-16 — Nina (kernel developer) · The surfaces are a reachability envelope

`sl_` is the farthest point reached from the night roost within a day, not a net
displacement — *"shouldn't be used as it is"*. So the day surfaces say how far
the virus **could** have been carried, not where the birds are, and the chain
was rebuilt in two levels (roost relocation + daily excursion).

## 2026-12-15 — Anne Scharf · Migration is out of scope

All kernels are the non-migratory ones (`nsd_TRUE`). The model is about local
movement; a bird that leaves on migration is a separate question.

## 2026-12-15 — assistant proposal, accepted · Dispersal by grid convolution, not random points

The project plan was 1000 random starting points per wetland and day. On a fixed
1 km grid that Monte Carlo only approximates the convolution of the start
surface with the 2-D kernel, which can be computed exactly: no sampling noise,
no noise accumulating over days, no arbitrary number of points to justify, one
FFT per species and day. `06_validate_convolution.R` measures the gap (mallard:
76 % of mass in the wrong place with 100 points, 4 % with 100,000).

## 2026-12-15 — assistant proposal, accepted · The community is a weighted mixture of per-species surfaces

`C_n = Σ_s a_s·v_s·c_s·π_s(n)·W_s,n`, species run separately and combined
afterwards, because the suitability weighting is species-specific and not
linear, and because the sum can then be broken down into "which species carries
it how far". Written up in `archive/community_dispersal_approach.md`.

## 2026-12-15 — Anne Scharf · Only species with a kernel fitted from real tracking data are modelled

No surrogate kernels from related species, body mass or guild means: a species
without tracking data drops out of the community. This is a stated limitation of
the deliverable (open question 2.6).
