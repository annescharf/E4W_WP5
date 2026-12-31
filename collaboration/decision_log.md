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

## 2026-12-31 — Anne Scharf · The top README is shaped for a reader coming from the deliverable, and says in its first screen that this is work in progress

*"update the readme of the top folder and state clearly that it is work in
progress"*, then *"remove the stale community is capped"*.

**The top README is written for a reader arriving from the deliverable**
(*"this repository will be linked to the deliverable, shape the readme
accordingly. Maintain that it is work in progress"*). It names D5.6 and
E4Warning in the first line, and a section **"If you came here from the
deliverable"** points such a reader at the figure scripts, the chain, the
decision log, the open questions, the limitations list and the input origins,
one row each. It says plainly what can and cannot be re-run: the code is
complete here, `data/` and `results/` are on Globus, the kernels belong to a
project partner and the abundances to eBird, while the public layers are
downloaded by 01. It names the MIT licence and asks anyone reproducing a number
to get in touch, since only the record says which run it came from.

`README.md` opens with a **Work in progress** block: numbers belong to the run
that made them; the decision log and `open_questions.md` are the source of
truth, not the prose; where a document and the code disagree the code is right;
and the viraemia curves are uncalibrated, so the ordering of species is usable
and the level is not. It also drops the Esri land-cover classes from the inputs
copied out of `hsm/` (nothing in the rebuilt chain reads them) and names
`gazetteer/`, `show_case/`, the superseded run folders and
`overleaf/local/figures/out/spillover/`.

`spillover/README.md` reported the capped run of 2026-12-28 (27 of 42 species
at Doñana, "the community is capped, for now", "a temporary state") after the
uncapped run of 2026-12-29 had replaced it on disk — all three sites,
`max_tail_km=Inf`, 42 / 43 / 38 species, none dropped. The cap is now described
as what it is: a switch whose default in the script is still 500 km, which the
overnight runner and the Raven job both override. The bound ratio is given as
the three sites' medians (0.39-0.67 on days 2-4, rising on the last day to
0.73 / 0.76 / 0.90) instead of the single "about 0.45" from the capped run, and
the `results/` row no longer says everything was measured on the 2025 maps.

This came out of a check of all 23 live `.md` files under `spillover/` on
2026-12-31. The rest of what that check found is NOT fixed yet - including
`docs/question_species_dependence.md`, whose whole quantitative core is the
capped 27-species run, and `scripts/HPC/README.md`, which says the GHSL layers
need not go to Raven although 07 reads them.

## 2026-12-31 — Anne Scharf · Four texts that no longer matched what they label were corrected

Found while cleaning the comments and fixed on the next instruction (*"yes"*).
Nothing is computed differently; 06, 09 and 10 were rerun with `redraw`, and
every table they write is byte-identical to the run before.

- **the town bars are urban centres.** Their titles said "the urban and
  suburban areas holding most" and their subtitles "one connected
  urban/suburban patch per bar", but the patches have been urban centres alone
  since question 7.12 (2026-12-28). Now "The urban centres holding most" and
  "one connected urban centre per bar", in 09, 10 and 11, with the three
  empty-panel messages of `00_urban_functions.R` to match. The MAP outlines are
  still urban + suburban and still say so.
- **panel C is a probability, not an amount.** The single-panel files of 09 and
  10 are `{...}_C_chance_in_town.png`, not `C_amount_in_town.png` (the panel
  itself has been a probability since question 7.23). The files already on
  disk were renamed; the letters and the other names are unchanged.
- **06's figure now names its last row.** The subtitle described rows 1-5 and
  said nothing about the cumulative row drawn under them, which is the only
  row that is not a single day; it is now named there, with its caveat.
- **10's subtitle no longer dates itself.** "since 2026-12-28 the middle row is
  measured on THAT SAME SURFACE" - a reader of the figure cannot use the date,
  and the figure is not a changelog. The fact stays, the date goes.

## 2026-12-30 — Anne Scharf · The comments in `spillover/scripts/` describe the current code only

*"only keep the comments that are relevant for the current code. If there is a
comment of why this was chosen oposit to a previous version, also leave that
in"*.

Removed: when and from where a file or function was moved, renamed or split,
accounts of past bugs and audits, and text about things that no longer exist.
Kept: every reason for a choice over an earlier version or an alternative, with
its numbers, its question number and who decided. Comments that contradicted
the code were corrected. **No calculation changed.** What was removed is in the
git history.

One record is kept here because it stood nowhere else: on 2026-12-23 the table
of `04_kernel_steps.R` was compared with the first build's
`kernel_step_stats_nsd_TRUE_sl_max.csv`, and on the 99 species they share
`step_q50`, `step_q90`, `q999`, `max` and `stay_share` agreed to the last digit.

## 2026-12-30 — Anne Scharf · 07's figure becomes script 08, the scripts after it move up by one, and `raven/` becomes `HPC/`

*"go to spillover/scripts and ensure they are numbered in the correct order,
plot_07_cominity needs to be renamed to fit in ... also for raven scripts.
rename the folder raven to HPC"*.

| was | is |
|:--|:--|
| `plot_07_community.R` | `08_plot_community.R` |
| `08_urban_arrival_species.R` | `09_urban_arrival_species.R` |
| `09_urban_arrival_community.R` | `10_urban_arrival_community.R` |
| `10_species_show_case_spread.R` | `11_species_show_case_spread.R` |
| `spillover/scripts/raven/` | `spillover/scripts/HPC/` |

01-07 were in the right order already. **Every entry below this one, and every
row of `answered_questions.md`, uses the OLD numbers** and is left as written.

**Assistant default:** a number of its own straight after 07, rather than `07b`,
because letter suffixes were given up before (2026-12-21, and `06a` on
2026-12-29). `setup_raven.sh` keeps its name: it names the machine.

**Only names and text changed**, no calculation and no output path. A
`run_settings.csv` written before today still names the old script.

Changed: all references in `spillover/scripts/`, `overleaf_scripts/`, the
READMEs, `CLAUDE.md`, `open_questions.md`, `show_case_donana.md`,
`question_species_dependence.md` and `working_together.md`.

## 2026-12-30 — Anne Scharf · Everything the deliverable-figure scripts produce goes to `overleaf/local/`

*"ensure all scripts for the overleaf plots are in the overleaf_scripts folder.
than move all that these scripts produde to the overleaf/local folder"*.

The scripts were all there already (11 files). The `hsm_fig_*` ones already
wrote to `overleaf/local/figures/out/`; the four `fig_spillover_*` ones wrote to
`spillover/results/overleaf/`. Its 20 files were moved, unchanged, and that
folder is gone. The entries below that name it describe where the figures were
then.

**Assistant default:** the subfolder, `overleaf/local/figures/out/spillover/`,
beside the habitat suitability output.

**Consequence:** `overleaf/` is in neither git nor the Globus copy of
`spillover/`, so the spillover figures no longer travel with
`spillover/results/`; the other side redraws them or is sent them.

Changed: the default `out_dir` and header of the four
`overleaf_scripts/fig_spillover_*.R`, `overleaf_scripts/README.md`,
`spillover/scripts/README.md`.

## 2026-12-30 — Anne Scharf · The show case uses the REAL eBird index, and *Pernis apivorus* leaves the species set

*"for the show case abundances, instead of inventing them, use the real ones"*,
and, when told that no Doñana pixel holds all four species at once,
*"the pixel can be chosen outside may-october. it is just a show case"*,
then the choice of *Calidris canutus* as the replacement bird.

**What was decided.** Three things, which stand or fall together:

1. `10_species_show_case_spread.R` no longer draws abundances log-uniformly
   from a seed. It reads the **weekly eBird relative index of the run's week at
   the start pixel** — the same delivery 05 tabulates and 07 weights variant 5
   with. `species_abundance.csv` is still the record and `--abundance=` still
   overrides; `--new-abundance` now re-reads the rasters instead of drawing,
   and `--seed=` is gone.
2. **Every species of the set must now be present at the pixel**, because a
   real index can be zero and a species with `A(s) = 0` contributes nothing to
   `1 - prod_s (1 - q_s)^{A(s)}` while still appearing in every table.
   `side_donana_show_case_pixel.R` therefore requires all four
   (`require_present = TRUE` throughout) and searches June–September rather
   than June–August.
3. ***Pernis apivorus* is out of the set, *Calidris canutus* is in**, taking
   the "heavy tail, low fidelity" slot: fidelity 0.35 against 0.29, spread 251
   against 258, median step 3.8 km against 2.2 km, 12 tracked individuals, and
   present in 224 of the polygon's cells.

**Why the buzzard had to go.** Measured on 2026-12-30 over all 52 weeks of
2023 and all 1,658 cells of the Doñana Ramsar polygon: *Pernis apivorus* has an
eBird index above zero in **one** cell, in six weeks (28 June to 2 August), and
never in a cell where the other three also are. The maximum anywhere in the
year is three of the four together. It is not a data gap — the honey buzzard
does not use the marsh in the breeding season — so no choice of week or pixel
could have saved the set. The alternatives offered were: keep it with a real
`A(s) = 0` (case 4 becomes three species and day 5 empties), or
*Arenaria interpres* (fidelity 0.54, which is on the wrong side of the 0.5
threshold the figures label "low fidelity"). Anne Scharf chose the knot.

**What it changed.** The show case moves to cell 20403500,
**6.3375°W, 36.8542°N, week 2023-07-26**, 100 % PROBA water, inside the
hand-drawn polygon, where all four pass the four-source test in 9 weeks of the
summer. The chain is now **four days, not five**: with the buzzard gone the
longest viraemic window of the set is 3.90 days (*Turdus merula*), so
`ceiling(L+D)` is 4 for every species. Case 4 is for the first time a real
mixture, so the caveat it carried — "the level is a demonstration, not an
estimate" — is replaced by the caveat the three sites carry: a relative index
on a common scale across species, not a density per km².

**What it did not change.** The site, the species of the other three slots, the
2×2 design, the case structure, and every script from 00 to 09.


## 2026-12-30 — Anne Scharf · The figure legends live in the Overleaf `\caption{}`, and the separate file is deleted

*"I will update the legend if the figures in the .tex directly."*
`overleaf_scripts/figure_legends.md`, created 2026-12-29, is deleted.
**Reverses the entry of 2026-12-29 "Every deliverable figure has a written
legend"**, which stays below as the record.

**Why.** Two copies drift, and within one day they had: the md still described
the show case as six species, the figures as drawn in the 99 % window and
panels C and E of the urban figures as sums, while
`overleaf/E4WarningWP5_Finalreport/sections/30_spillover.tex` already carried
the four-species run, the full-surface (`_winmax`) window and the two
probabilities. The `.tex` is the copy that is published; the other was a
second source of truth with no reader.

**What stands from the reversed entry.** A figure and its legend still change
in the same edit, and an assistant still **asks before rewriting a caption it
did not write**, saying what moved in the figure and proposing the sentence.
Figures that differ only by site keep one full legend — Doñana — with the
others referring back to it by `\ref{}`.

Changed: `overleaf_scripts/figure_legends.md` (deleted by Anne Scharf),
`overleaf_scripts/README.md` (the rule above section 1).

---

## 2026-12-29 — Anne Scharf · The show case is four species: *Ardeola ralloides* dropped from the set of five

**Decided.** *Ardeola ralloides* leaves the show case. It is **Ardea alba**,
**Turdus merula**, **Gallinago gallinago** and **Pernis apivorus**: two
movement classes (medium step, heavy tail) x two roost fidelities, each role
filled once.

**Why.** In the set of five, *A. ralloides* and *G. gallinago* shared the role
"heavy tail, high fidelity"; four species make a clean 2 x 2 and no row is a
near-duplicate of the one above it. What is lost with it is the
better-tracked heavy tail: 21 birds and a spread of 306, against
*G. gallinago*'s 10 birds and 1 926, whose q99.9 is effectively its single
largest recorded step. Worth remembering if the extreme bird ever has to
carry an argument on its own.

**What it changed.** `species_set_tbl` in `side_donana_show_case_pixel.R`,
and `show_case_setup.csv`, are four rows. **The pixel did not move**:
20328783 still wins with the three required species in 7 weeks, and dropping
a species only widened the field (37 candidate cells instead of 27). 10 was
re-run so that the community cases and the urban arrival are the four
species, and the deliverable figures were redrawn.

---

## 2026-12-29 — Anne Scharf · The show case is ONE set of FIVE species, replacing the two sets of six

**Decided.** The Donana show case is *Ardea alba*, *Turdus merula*,
*Ardeola ralloides*, *Gallinago gallinago* and *Pernis apivorus* - "a mix of
both" earlier sets. Sets A and B are dropped: the setup file has no
`species_set` column any more and 10 needs no `--species-set=`.

**Why.** The two sets were an attempt to fill six synthetic movement roles
(long / medium / heavy-tailed step x loose / faithful roost) with real species
at Donana; what the show case is for is the contrast between movement types,
and these five carry it with no stand-ins. There is deliberately **no
long-step species** left, so the figures contrast tail weight rather than
daily distance, and two species share the role "heavy tail, high fidelity"
(*A. ralloides* spread 306, *G. gallinago* spread 1 926) because that pair is
the comparison.

**What it changed.** `side_donana_show_case_pixel.R` holds one
`species_set_tbl` of five and checks each role against the measured pool;
`spillover/data/show_case_setup.csv` is five rows at a new pixel;
`10_species_show_case_spread.R` writes into `results/show_case/` again (the
`--species-set=` machinery stays for a file that marks sets);
`docs/show_case_donana.md` rewritten, with the two sets of six kept as a
"what came before" section. The old result folders `results/show_case_setA/`
and `_setB/` are stale and read by nothing.

---

## 2026-12-29 — assistant default · The show-case pixel must lie inside `sample_areas.gpkg`, not only inside the Ramsar polygon

**Decided.** In `side_donana_show_case_pixel.R` a candidate cell must now be
**inside the hand-drawn Donana polygon** as well as hold PROBA water.
`--allow-outside` restores the old behaviour, which was to warn and carry on.

**Why.** The rule was always the documented intent - the show case is read
against 06-09, which run on `sample_areas.gpkg` - but it was only a warning,
and no set had ever tripped it. The set of five wins on weeks and water at
cell 20224223, which is in the Ramsar polygon and **outside** the hand-drawn
one; taking it would have put the show case in a different place from the
rest of the chain with nothing but a warning to say so.

**What it changed.** The chosen pixel is **20328783**, -6.479167 / 36.979167,
100 % water, the four required species in 7 weeks from 2023-07-19, inside
`sample_areas.gpkg`. 139 of the 216 water-bearing candidate pixel-weeks
survive the new filter. Marked as a default: overrule it if the Ramsar
polygon is the area that matters.

---

## 2026-12-30 — Anne Scharf · Each day map says how many species are infectious that day

**Decided**: *"panel A should include X of XX species infectious for each
day"*. The maps are where a reader meets the community, and the count is what
explains the shape of the series — the surface grows as species pass their
latent period and collapses as their viraemic windows close. Doñana runs
**0, 28, 42, 42, 5 of 42**, which is why day 5 is paler than day 4 and not a
mistake.

**Nothing is computed for it.** 09 has written `n_infectious` beside
`n_species` in `urban_arrival_community.csv` since 2026-12-28 and prints it on
its own sheet; the deliverable figure was dropping it along with the rest of
the panel title. It now prints the same two numbers.

**10 did not have the column and does now**: the species whose weight
`f(s,d)` is not 0, counted from the epidemiological table it already holds, and
its day maps print it in 09's wording.

**Left out where it would name nothing**: a variant or case that carries no
viraemia weights every bird alike on every day, so there is no such thing as an
infectious count for it, and the line is simply absent rather than reading
"6 of 6". 08 is untouched - it follows one bird, and its maps already say
"no infectious bird yet" on the days before the latent period runs out.

Changed in `fig_spillover_urban_arrival.R` and 10, with
`overleaf_scripts/figure_legends.md` and the two READMEs.

## 2026-12-29 — Anne Scharf · Panel E prints its values, and the three classes get a colour so panels B and C can share one key

**Panel E keeps the 0–1 axis and prints the number at the end of each bar.**
Asked for after the three sites were measured and the axis turned out to cut
both ways: the fixed scale is what makes the sites comparable — the top town is
**The Hague 98 %, Valle Averto 22 %, Doñana 5.8 %** — and it is exactly what
makes the small site's bars unreadable. *"keep it 0-1, but at the end of each
bar add the % number so the values can be read"*. The label sits just past the
bar in grey, and — **on the fixed axis only** — inside it in white once the bar
passes 0.82, where the 0–1 range leaves no room beside it. On the free axis
(the show case's one-bird cases) every label stays outside and the panel
carries 35 % headroom instead: there the top bar defines the range, and white
text on a light bar would be worse than the clipping it fixed. The number is
formatted by size: 98 %, 5.8 %, 0.13 %. In `patch_prob_bars()`, so 09, 10 and
the deliverable all get it.

**The three classes now have a colour as well as a dash**, and panels B and C
share one key. The two panels drew three blue lines apiece and carried a legend
apiece — the same key printed twice, and still ambiguous at a glance. Anne
Scharf: *"maybe give panel b lines also a colour... or each urban type gets
also a colour and then it is clear. whatever is more intuitive."*

`zone_colours` is a **sequential ramp of one hue**, dark to light — urban
`#08306b`, suburban `#2b7bba`, rural `#7fb9dd` — because the three classes are
**ordered**: rural → suburban → urban is a gradient of built-up-ness, which is
what DEGURBA measures, and a ramp says "more urban is darker" without a key at
all. Blue because the map ramp owns yellow-orange-black and panel D owns red.
**The linetypes stay**: colour and dash carry the same information twice, which
is what keeps the panel readable in greyscale and to a colour-blind reader —
the reason the dashes were picked by hand this morning.

**Where the shared key sits, and one thing that did not work.** It is panel
B's, which ggplot puts at B's right edge — that is, physically between B and C
— and panel C's copy is dropped. patchwork's `guides = "collect"` was tried
first and is wrong here: it floats the key to the end of the whole row, past
panel E, where it belongs to nothing. Both scales carry the same name
(`zone_legend`) so ggplot merges colour and dash into a single key.

**And the bottom row now uses the whole width** (*"use the space"*). Stacked
plainly, patchwork aligns the rows of a figure in ONE grid, so the column the
maps' colour bar occupies was held empty under them and panels B–E were
squeezed into what was left — an inch and a half of white down the right edge
of a figure that is already tight. The row is now wrapped in
`wrap_elements(full = …)`, which gives it its own layout and the full page
width. What that gives up is column-by-column alignment with the maps above,
which the row never had any use for: four panels do not sit under five maps.
It was checked against a sheet with a `plot_annotation()` title, because that
is how 08, 09 and 10 build theirs.

Changed in `00_urban_functions.R` (`zone_curve()`, `zone_prob_curve()`,
`zone_mass_curve()`, `patch_prob_bars()`) and in the four scripts that draw the
pair — 08, 09, 10 and `fig_spillover_urban_arrival.R`. The figures on disk are
one `redraw` away, as before.

## 2026-12-29 — Anne Scharf · Two labels on the urban figure: the map numbers shrink to 2.9, and panel D's axis is "# of people exposed"

Asked of the deliverable figure, and both are set **once** where every script
reads them, so 09, 10 and `fig_spillover_urban_arrival.R` cannot drift apart.

**The town numbers on the map are size 2.9**, in `urban_panel()`
(`00_urban_functions.R`). This is the second decision on that number the same
day — it went 2.5 → 3.4 in the morning, *"at 2.5 the rank is hard to read on a
400 km window printed a page wide"*, and 3.4 turned out to crowd the map and
hide the surface under the boxes. 2.9 is the middle. The earlier entry stands
as written; this one supersedes its number.

**Panel D's y axis reads `# of people exposed`**, was `expected # of people`
(itself a rewording of "people, probability-weighted" earlier the same day).
**The quantity is unchanged**: the sum over cells of P(cell) × people(cell),
the expected number of people living in a cell an infectious bird reaches that
day. "Expected" was reading as a hedge on the head count rather than as the
statistical word it is. **Exposed means living under the surface — not bitten,
not infected**, and that sentence now has to live in the subtitle (09, 10) and
in the LaTeX legend (the deliverable carries no subtitle), which is where it
is. Changed in 09, 10, the deliverable script and
`overleaf_scripts/figure_legends.md`.

## 2026-12-29 — Anne Scharf · 08's panel C becomes a probability too, 10 keeps the per-species sums, and ONE script draws the deliverable urban figure for both pipelines

**Decided**, after Anne asked whether the panel work of the morning had reached
every script: *"also update panel C in 8. and ideally the results of script 10
can also be run with fig_spillover_urban_arrival to only have to maintain one
code"*. The audit that question prompted found the code had propagated to 09
and to the deliverable script and the DOCUMENTATION had not — the figure
legends and `overleaf_scripts/README.md` still described panels C and E as the
sums they had stopped being. Both are corrected here.

**08's panel C is now a probability, and it needs no table and no new run.**
The surface 08 measures is ONE bird's own probability surface, so its sum over
the urban cells already is the chance that bird is in some urban cell: a bird
is in exactly one cell, so the cells of a class are mutually exclusive for it.
`mass_urban` therefore already IS 09's per-species `a_s`, and
`zone_probs_one()` only has to check that the masses are on a surface that
sums to at most 1 — an absolute-surface variant returns NULL and keeps the old
curve. It is the **one-bird** reading, and that is the real difference from 09:
08 follows a single infected individual and must not invent a population for
it, where 09 counts a community through the eBird index. The two titles say
which.

**A scale decision came out of it.** A one-bird chance is a few per cent by
construction — *Ciconia nigra* at Doñana: rural 3.7 %, suburban 0.7 %, urban
0.09 % on day 4 — and on 09's fixed 0–1 axis it is a flat line on the floor,
which reads as "nothing happens" of a day when the bird is more likely over a
town than not to be alive. So `zone_prob_curve()` and `patch_prob_bars()` took
a `fixed_scale` argument: **the full 0–1 range where a population is counted**
(it saturates, and that is the point), **the data's own range for a one-bird
reading**. The caller says which, never the data — an axis that switches itself
would make two figures of the same kind incomparable without saying so.

**10 now writes the per-species sums, and its C and E are 09's probabilities.**
Chosen over keeping the fallback: the alternative left the show case and the
community figures answering two different questions under the same panel
letters, which is the residue question 7.23 left behind this morning. 10's
urban block measures each species' own surface in the SAME settlement context
it already builds, in 07's own columns — `show_case_species_urban.csv`,
`show_case_species_patch.csv`, `show_case_patches.csv` — and hands them to
09's `zone_probs()` and `patch_probs()`. Nothing is re-implemented, and the
split is exact rather than merely parallel: 10's viraemic per-species raster
IS `kernel_hsm` reach × `w_p[d]`, so `epi_weight_prob × mass` is the very
number `community_day()` summed. It also writes
`show_case_zone_probability.csv` and `show_case_town_probability.csv`, numbers
the towns on the peak day's map as 09 does, and caches their polygons per case.

**One reading differs from 09's, and it is the honest one here**: cases 1–3
give every species abundance 1, so their panels are "one bird per species";
only case 4 raises each species to a bird count, and those abundances are
INVENTED, which its subtitle says. 09's community always counts the whole
population, because 07 knows it.

**`fig_spillover_urban_arrival.R` draws both pipelines** (`--source=showcase
--sc-dir=`). Only the loader knows the difference — 10 calls them cases where
09 calls them variants, keys its tables by the start pixel as well as the site,
and keeps its rasters and cache under the set folder — and the column is
renamed once, so every panel, colour, label and probability below the loader is
shared. A presentation decision taken for the community figure is now taken for
the show case by construction. The figure is named
`fig_urban_{folder}_{site}_{case}.png`, because two sets or two cases in one
`results/overleaf/` would otherwise overwrite each other, as the show-case
figures did once before. **Panel F is refused for the show case**: it needs a
species × distance band table, which only 07 writes.

**A fourth copy of one panel was deleted.** The expected-cells curve that panel
C falls back to stood as its own block of ggplot in 08, 09, 10 and the
deliverable script, under *three* different axis labels for one quantity
("summed arrival probability", "summed expected infectious bird-days",
"expected # of 1 km cells with an infectious bird"). It is now
`zone_mass_curve()` in `00_urban_functions.R`, with the last of those names,
which is the one that is true: the sum of a probability surface over a class's
cells is an expected number of occupied cells, exact by linearity.

**What was checked.** `zone_probs_one()` against 08's real table (the guard
refuses a doctored non-probability table); the per-species measurement against
the show-case rasters on disk, where the class probability sits between the
largest single species' `a_s` and the sum of them, as it must, and the towns
come out named — Jerez de la Frontera 24 km away at 0.33 %, Sevilla at 59 km;
and the deliverable script in **both** modes, show case and community, which
draws panels A–E as before. **Nothing in the pipeline was re-run**: 08's and
10's figures on disk still predate all of this, and panels C and E of the
community figure still fall back, because `results/community/` has no
per-species patch table until 07 is re-run (the Raven run).

**Documentation corrected in the same pass**, which is what the question was
really about: `overleaf_scripts/figure_legends.md` (panels C and E described
the sums they had replaced; panel A still said the towns were "ringed", which
decision 9 of this morning dropped in favour of the outline and the number),
`overleaf_scripts/README.md` §2, and the 08, 10 and `00_urban_functions.R`
rows of `spillover/scripts/README.md`.

## 2026-12-29 — Anne Scharf · The three Raven sites run one at a time, and 07 needs the GHSL layers on the cluster

**Decided**, after Anne asked for an external audit of the HPC scripts before
paying for another run. Two independent reviewers read
`spillover/scripts/raven/`, the institute's own Raven guide
(`/srv/aiwork/mpcdf_hpc-main`) and the R code, and both arrived at the same
finding, which neither I nor the earlier runs had seen.

**The array is now `--array=1-3%1`: one site at a time, not three at once.**
The three tasks write the same five tables in `results/community`, and
`write_keyed()` (`00_settings.R`) is a read-modify-write with no lock —
`fread`, drop this site's rows, `fwrite` the whole file. Two tasks that
interleave lose one site's rows or leave a truncated file. The run of
2026-12-29 escaped it only because its three checkpoints happened to fall
15 minutes apart, and the next run is worse: `community_patches.csv` is
written a minute or two into each task, so simultaneous tasks collide there
by construction. The institute guide says the same
(`06_slurm_for_R.md`: each array task should write to a path carrying the task
id). `%1` costs wall clock — 45–90 minutes for the three — and nothing else.
The alternative, a `--out-dir=` per task merged at home, was **decided
against** for now: it needs a merge step and the tables are keyed anyway.

**`spillover/results/urban` goes to Raven after all.** My reasoning of earlier
the same day — that the GHSL layers could stay at home because 09 runs here —
was **wrong**: 07 itself reads them, to measure each species per settlement
class and per town. Without them `urban_context()` fails, 07 warns and carries
on, and three tables are never written:
`community_species_urban.csv`, `community_species_patch.csv`,
`community_patches.csv` — exactly what the new panels C and E are built from.
That is what happened to the run of 19:00–20:00, which otherwise succeeded
(31 min for the largest site). The layers are 42 MB and are now in step 1 of
the runbook and in `setup_raven.sh`'s check.

**Also changed, same audit.** The job scripts now exit with `srun`'s status —
with a trailing `echo` the batch script always exited 0, so two failed runs
today were reported as COMPLETED and mailed as successes. `setup_raven.sh`
checks files rather than folders (`hsm_maps/2023`, `start_pixel_species.csv`,
the epidemiology CSV, both GHSL layers) and reports the gazetteer separately
as optional. The rsync commands use `-P`, so a transfer broken at the gate
resumes instead of restarting the file. `check_packages.txt`'s advice to
`export R_LIBS_USER` was corrected to `--bind` + `--env`, which is the only
form that survives `--cleanenv`.

**Two of the audit's open points were then closed by Anne.** The gazetteer
*is* on Raven: everything in `spillover/data` is on Globus, so
`community_patches.csv` comes back with real town names and panel E's bars are
labelled, not numbered. And `N_PROC` **stays at 24** — *"keep 24"* — rather
than dropping to 12 for the first site: the last run peaked at 57.7 GB of
240 GB without the urban path, and a reviewer's worst case for the added FFT
work is 70–90 GB, so the margin holds. If a worker is killed for memory the
site is written with fewer species and the run still exits 0, so the post-run
check of `n_species` against `community_species.csv` is what would catch it.

**Not settled.** Whether
to pin `TMPDIR` to `/ptmp` and set `terraOptions(memmax=)` from the Slurm
limit, as `hsm/` does — terra inside the container sizes itself from the whole
node, not from the job's 240 GB.

## 2026-12-29 — Anne Scharf · 07 runs on Raven, one node per site and the species in parallel; the HPC scripts live in `spillover/scripts/raven/`

**Decided.** The community run goes to Raven, which has direct access to the
Globus copy of `spillover/data` at `/nexus/posix0/MVPR-anenvi/E4Warning`. The
HPC scripts are kept apart in **`spillover/scripts/raven/`** and the folder on
Raven is called `spillover/`, leaving `E4W/` as it is.

**Why.** Uncapped, a site is ~2¼ hours here and the machine cannot hold more
than about two at once: 31 GB of RAM, of which the running Doñana job already
held 6 GB and growing. Three sites in parallel locally risks an OOM kill, which
costs a whole site. On Raven the memory ceiling disappears and the species can
run beside one another.

**How 07 was changed: `--par-species=N`.** The species loop is the entire cost
and each species is independent — `chain_one()` plus that species' own rows.
Everything the loop then does is **associative**: `mult_into()` a product,
`add_into()` a sum, `max_into()` a maximum. So the species are computed N at a
time in forked workers (`mclapply`, chunked, surfaces packed with
`terra::wrap()` after `set.values()` so nothing crosses the process boundary as
a dangling temp path) and the **fold stays serial in the parent**, in the order
of `com`. **Default 1**, so every local run is exactly what it was.

**It was checked, not argued.** Haringvliet, 6 species, `--par-species=1`
against `--par-species=4`: all 24 rasters bit-identical (max |difference| 0)
and all five CSVs equal. Wall time 163 s against 134 s — only 1.2×, because one
species is 86 s of the 135 s and the machine was busy with the Doñana run. The
gain is in the uncapped case: at Valle Averto the loop was 137 minutes with the
slowest species at 564 s, so a site should fall to **15–30 minutes**.

**Decided against: a second settings file.** `hsm/` carries
`00_config_hpc.R`, a copy of the settings with every path prefixed `e4w/`, and
the two must be kept in step by hand. Here `setup_raven.sh` makes
`spillover/data` a **symlink** to the Globus folder, so one `00_settings.R`
serves both machines and there is nothing to forget. Also decided against the
array-task-per-species design: it would write every species' day rasters to
disk and re-read them, and a single node is enough.

**Also changed.** 07 no longer requires `ggplot2`, `patchwork` and `tidyterra`
— it has drawn nothing since the figure moved to `plot_07_community.R`, and it
only loaded them because it sources `00_urban_functions.R`. They are now loaded
if present, so a container without `tidyterra` can still compute.

**Only 07 goes to Raven** (same day, after the scripts were written): 09 takes
minutes, so it runs at home on the rasters that come back. That settles the
open question about the container's drawing packages — 07 needs only
`data.table`, `terra` and `parallel` — and it keeps the GHSL layers and the
gazetteer off Raven, so nothing is ever written into the symlinked data folder.
`09_urban.slrm` is kept but is not part of the procedure.

**Still unknown, and in the README as such**: whether the results should sit
under `/u/` or `/ptmp/`.
`N_PROC=24` is a first guess from the memory arithmetic, not a measurement.

## 2026-12-29 — Anne Scharf · The urban panels answer a question in probabilities: the chance an infectious bird is in a town (panel E) and in each class of cell (panel C)

**Decided.** Panel E of 09 is the **chance an infectious bird is in that town**
on that day, one bar per town, and panel C is the **same quantity by class** —
urban, suburban and rural as three separate lines, not urban and
urban+suburban. Both count **every bird of the community**, with the eBird
index `A(s)` as the exponent, exactly as 07's maps count them.

**Why.** Asked of the Haringvliet figure, *"is there over 3% change that it
arrives rotterdam?"*, the honest answer was that the bar was not a chance at
all: it was the per-cell arrival probability **summed over the patch's 1 413
cells**, 3.563, with the single most likely km² at 0.0155. The axis was
relabelled the same hour, but a sum is not what a reader wants of a town, and
a deliverable will be asked for the chance. The same applied to panel C, whose
"summed arrival probability" is an expected number of occupied cells under a
name that reads like a probability.

**How it is built.** Per species `a_s = P(s)·f(s,d)·z_s`, with `z_s` that
species' own surface summed over the town's or the class's cells. That is a
real probability because one bird's cells are **mutually exclusive within a
species** — which is what makes the naive `1 − ∏(1 − p_i)` over cells wrong
(it gave 0.97 for Rotterdam). Then `A(s)` as the exponent and the species
combined as independent, the assumptions already recorded in 7.18 and 7.19:
`p_pop = 1 − ∏_s (1 − (1 − (1 − a_s)^A(s)))`.

**Decided against.** Drawing the conservative reading `p_one` — one infectious
bird per species — as a **diamond on each bar**. It was built, shown, and
dropped within the hour: *"lets just use the population values ... it is a
clearer message"*. `p_one` is still computed and written to
`urban_town_probability.csv`; it is the fallback if the saturation below bites.
Also decided against for panel C: a secondary axis carrying both the
probability and the expected-cell count.

**What it changed.** `zone_probs()`, `zone_prob_curve()`, `patch_probs()` and
`patch_prob_bars()` in `00_urban_functions.R`; panels C and E of 09 and of the
deliverable figure script; two new tables, `urban_zone_probability.csv` and
`urban_town_probability.csv` (all days and all towns, not just the drawn
ones). 07 now writes `community_species_patch.csv` and `community_patches.csv`
and takes `--out-dir=`, because every table it writes is keyed by site and a
capped trial run into the default folder replaces a real site's rows.

**What it costs.** Panel C needs only `community_species_urban.csv`, which 07
has written since 2026-12-28, so it works on the folders that exist. **Panel E
needs 07 to be re-run**; without the two new tables both panels fall back to
what they drew before, so nothing already on disk changed.

**A defect found and fixed on the way.** The map numbered the towns of one
ranking while the bars ranked another, so map "1" and bar "1" were different
towns. The two are now matched **by the town's point, not by `pid`** — a patch
id belongs to the window it was made in, and 07's window is not 09's.

**What is NOT settled** (three loose ends at the end of `open_questions.md`):
the probabilities **saturate** — five species already put Haringvliet's day-3
rural class at 100.0 % and urban at 95.7 %, and the full community will pin all
three on the peak days; the same Randstad polygon is called **Rotterdam** by
`patch_rows()` and **The Hague** by 07's new key, two naming rules in one
folder; and 10 draws neither probability, because it keeps no per-species zone
or patch sums — its panel C was renamed to `expected # of 1 km cells with an
infectious bird` and its panel E keeps the summed bars.

**Nothing was re-run.** Every number above is from a **five-species trial** of
07 at Haringvliet, written to `results/community_test5/` and
`results/urban_arrival_test5/`, both disposable. `results/community/` and
`results/urban_arrival_community/` were checked and are untouched.

## 2026-12-29 — Anne Scharf · Each species set gets its own result folder, and its own figure names

*"add in the code that depending if the set A or B is chosen the result folder
contains that name. I already edited the name of the folders"* — the folders
on disk were renamed by hand to `spillover/results/show_case_setA/` and
`show_case_setB/`, and the code now does the same by itself.

`10_species_show_case_spread.R` appends `_set<X>` to its output folder
whenever the species set came from the setup file; a run that names its
species by hand (`--species=`, or a setup file without the column) keeps the
plain `results/show_case/`.

**Why the pixel in the inner folder name was not enough.** The six tables at
the TOP of the folder — `show_case_species_stats.csv` and the rest — are keyed
by site, pixel, species and case, so both sets would land in one table with
nothing but the start tag to tell them apart, and `cache/` would hold one
site's town outline for both sets. The sets are two different show cases and
are now kept apart whole.

**The same for the deliverable figures**: `fig_spillover_show_case.R` writes
`fig_showcase_setB_kernel.png` and so on, because without the set in the name
drawing one set silently overwrote the other's figures — which it did once
before the name was changed. It searches every `results/show_case*` folder,
and a run made before 10 recorded `species_set` is recognised by the folder's
name.

Changed: `spillover/scripts/10_species_show_case_spread.R`,
`overleaf_scripts/fig_spillover_show_case.R`, `spillover/scripts/README.md`,
`overleaf_scripts/README.md`, `overleaf_scripts/figure_legends.md`.

---

## 2026-12-29 — Anne Scharf · The show-case figures are ordered by role: medium, long, heavy tail, faithful roost first

Asked for by listing the order: *"median step - high fidelity, median step low
fidelity, long step high fidelity, long step low fidelity, heavy tail high
fidelity, heavy tail low fidelity"*. The classes run from the shortest daily
step to the heaviest tail, and inside each class the **faithful** roost is
above the loose one — the page reads from the bird that stays to the bird that
goes, twice over, with the pair of each class adjacent.

**The setup file keeps its own order** (`show_case_setup.csv`: long / medium /
heavy tail, loose roost first). It is the record of which species fills which
role, not of how the figures are laid out. The row order lives in `role_order`
in `overleaf_scripts/fig_spillover_show_case.R`; `--order=file` draws the
file's order instead, and a role the list does not name keeps its place at the
end rather than disappearing.

Changed: `overleaf_scripts/fig_spillover_show_case.R`,
`overleaf_scripts/figure_legends.md`, `overleaf_scripts/README.md`.

---

## 2026-12-29 — Anne Scharf · The show-case row label is the reach of the surface, not the size of the window

*"show the radius of day 1 - day 5 from starting cell to q99 for the kernels,
and kernel+hsm. when adding the viremia, day 1 is the first infectious day - to
last"*. Until then the number under each species in `fig_showcase_*` was the
half-width of that row's map window, which is a property of the figure and
tells the reader nothing about the bird. It is now `dist_q99_km` — the
great-circle radius from the start cell holding 99 % of that day's probability
mass, which the pipeline already measures — printed for the **first and the
last day drawn**, e.g. *Gyps fulvus* 180 → 260 km over days 1–5.

**In the viraemic figure the days are the infectious ones**, first to last, so
that figure reads "days 2–4" where the other two read "days 1–5". It falls out
of the data rather than being coded as a special case: 10 writes no
`dist_q99_km` for a day whose weight is zero, because there is no surface to
measure. The contrast is the point — the bird travels for more days than the
virus does. The roost figures (`--roost`) print `roost_q99_km` instead, the
radius of what they actually draw.

**Added the same day, twice.** First the growth from the first number to the
second, in brackets — *Gyps fulvus* `183 → 258 km (+41 %)` — so that a bird whose reach
grows by two fifths and one whose reach creeps outward are told apart without
dividing in one's head. The radii are printed as whole kilometres rather than
two significant digits, because a reader dividing the two printed numbers must
get the printed percentage.

Then **90 % and 50 % beside the 99 %**, one line each, same form (*"now do the
same for the 90 % and the 50 %. once all are there I might only choose one or
two"*). They answer different questions and need not agree: 99 % is how far
the rare long jump goes, 50 % where the bulk of the probability sits —
*Turdus merula* over days 1–5 grows +39 % at 99 % and +121 % at 50 %, which is
a surface filling in behind a front that was already there. `--quantiles=` is
the switch for keeping one or two of them; the pipeline measures 50, 90, 95
and 99 for the day surface and 50, 90 and 99 for the roost one.

The windows are unchanged: still the kernel-only 99 % box of the last day, per
species row.

Changed: `overleaf_scripts/fig_spillover_show_case.R` (`reach_line()`),
`overleaf_scripts/figure_legends.md` (the three legends, under the rule of the
entry below), `overleaf_scripts/README.md`.

---

## 2026-12-29 — Anne Scharf · Every deliverable figure has a written legend, and the legend is updated with the figure

***Superseded 2026-12-30** (first entry of this log): the file is deleted and the legends live in the Overleaf `\caption{}`. The rule below — one edit for figure and legend, ask before rewriting a legend you did not write, one legend for the site variants — still holds.*

Asked for as *"create a md with the planned figure legends for all figures
contained in the results/overleaf folder. If the figure changes, always
remember to update the figure legend. I might also edit it, accept those edits
and ask before changing them. When figures are the same, but for different
sites, no need to repeat the figure legend 3 times, one is enough"*.

New: `overleaf_scripts/figure_legends.md` — one legend per figure of
`spillover/results/overleaf/`, as the prose that goes into `\caption{}`. Four
rules written into the file itself:

1. a figure and its legend change in the **same edit**;
2. **Anne Scharf's wording stands**: an assistant may add a legend for a new
   figure, but asks before rewriting one it did not write — including when the
   figure has changed, where it says what moved and proposes the sentence;
3. one legend for a figure that exists per site (`fig_urban_{site}`,
   `fig_carriers_{site}`), with `{Site}` where the name goes;
4. run-specific numbers stay in the text; the legend says what the colour and
   the axes are, so it survives a rerun.

**It lives in `overleaf_scripts/`, not in `spillover/results/overleaf/`**,
because `results/` is not in git: a file there is invisible to the other
session and is lost with the next clean-up.

Changed: `overleaf_scripts/README.md` (the rule, above section 1).

---

## 2026-12-29 — Anne Scharf · The deliverable shows the show case species-by-species on one sheet per case

Asked for as *"a plot putting together the plots of the different species when
only including kernel, and then when including kernel+hsm, and so on"*. 10
writes one file per species **and** case, which is right for a slide and wrong
for the document: the question the text asks is what each data set does to
**all** the species at once.

New: `overleaf_scripts/fig_spillover_show_case.R` — three figures, species down
the page and days across it, one per case (`fig_showcase_kernel.png`,
`fig_showcase_kernel_hsm.png`, `fig_showcase_kernel_hsm_viremia.png`; `--roost`
adds the roost pair). It **computes nothing**: it reads 10's rasters and draws
them on `prob_lims_species`, so a panel here and a panel of 10's own sheet are
the same number in the same colour. It follows whichever species set 10 was
last run on, from `run_settings.csv`.

Two choices inside it, both *assistant defaults*:

1. **One window per species row**, the 99 % box of that species' kernel
   surface on the last day — not one window for the whole figure. The six
   differ by a factor of 20 in reach (*Pernis apivorus* ± 570 km, *Ardeola
   ralloides* ± 30 km) and a shared window draws the small-ranging species as a
   dot. The row keeps the same window in all three files, so habitat and
   viraemia show up as shrinking and fading, every panel has a scale bar and
   the row label prints the half-width. `--window=shared` for when size is the
   point being made.
2. **One colour bar per figure, not one across the three**: cases 1–2 colour
   "the bird is here" and case 3 "an infectious bird is here" (the rule of
   2026-12-28), and the viraemic panels each print their own `P×f`, which is a
   different number in every cell of the grid.

Changed: `overleaf_scripts/README.md` (new section 3; the hsm half became
section 4).

---

## 2026-12-29 — Anne Scharf · The Doñana show case has TWO alternative sets of six species, each with its own pixel

Asked for as *"create in `side_donana_show_case_pixel` two alternatives options
to be selected"*: the set already in the file, and a second one given species
by species.

| role | **set A** (the default) | **set B** |
|:--|:--|:--|
| long step, low fidelity | *Gyps fulvus* | *Gyps fulvus* |
| long step, high fidelity | *Hydroprogne caspia* | *Gelochelidon nilotica* |
| medium step, low fidelity | *Turdus merula* | *Turdus merula* |
| medium step, high fidelity | *Ardea alba* | *Circus aeruginosus* |
| heavy tail, low fidelity | *Calidris canutus* | *Pernis apivorus* |
| heavy tail, high fidelity | *Gallinago gallinago* | *Ardeola ralloides* |

**Both live in `spillover/data/show_case_setup.csv`**, six rows each, told
apart by the new first column `species_set`; `10_species_show_case_spread.R`
runs on exactly one of them, `--species-set=A` (the default, so every earlier
command line keeps its meaning) or `=B`. A setup file without the column is
read as before. The set is written into `run_settings.csv` of the run folder.

**Three choices inside this one** (Anne Scharf, 2026-12-29, asked and
answered):

1. ***Pernis apivorus* stays in set B although it is not at Doñana** — index
   > 0 in 1 of the 1 658 Ramsar pixels, which is why set A replaced it with
   *Calidris canutus* on the same day. It is kept for its movement type (the
   cleanest heavy tail + loose roost of the pool, on 77 birds) and is marked
   `require_present = FALSE`, so set B's pixel is chosen by its other five.
   The show case's abundances are invented anyway; 07 is what measures a real
   community. The `note` column of the csv and a warning in every run of set B
   say it.
2. **Each set gets its own pixel**, by the same rule, rather than sharing one.
   The script also *forbids* the two from landing on the same cell, because
   10's result folder and the keys of its stat tables are site + pixel: one
   cell for both sets would have one set overwriting the other's figures and
   rows.
3. **Only cells with PROBA water are candidates** (*assistant default*, from
   the project aim "one pixel of a wetland"): set B's five required species
   are common, so on weeks alone it won at a **dry** cell of the polygon
   (20403504, 0 % water, 9 weeks). Set A's winner is unchanged by the filter.

**Result**: set A cell 20403500, −6.337500 / 36.854167, week 2023-07-26, as
before. Set B cell 20408481, −6.329167 / 36.845833, week 2023-07-05 — 1 km
away in the same wetland block, 100 % water, its five required species there
in 7 weeks.

Changed: `spillover/scripts/side_donana_show_case_pixel.R` (the `roles` table
became a `sets` table with `species_set` and `require_present`; the choice and
the pixel search run once per set), `spillover/scripts/10_species_show_case_spread.R`
(`--species-set=`), `spillover/data/show_case_setup.csv` (12 rows),
`spillover/docs/show_case_donana.md`, `spillover/scripts/README.md`,
`spillover/data/README.md`.

---

## 2026-12-29 — Anne Scharf · How the urban-arrival figures are drawn: eleven presentation decisions, and one of them found a defect

All taken in one session, while turning 09's sheet into a deliverable figure.
None of them changes a number; the last one changes what a number is *called*,
which is why it is here and not only in the figure.

**The deliverable gets its own script, and the pipeline sheet stays a
diagnostic.** `overleaf_scripts/fig_spillover_urban_arrival.R` redraws 09's
tables and 07's rasters with 09's own functions, so a panel in the deliverable
and a panel of the pipeline are the same number in the same colour. It
computes nothing, opens no GHSL layer (it reads 09's cache) and writes into
`spillover/results/overleaf/`. **Split in two per site**, because six panels do
not fit one A4 width: `fig_urban_{site}.png` carries panels A–E and
`fig_carriers_{site}.pdf` panel F. All three sites are drawn in the same form.

**The presentation decisions, in the order they were made:**

1. **No titles, no subtitles, no settings block** in the deliverable figures,
   and the panel letters A–F printed in the figure so a caption can name them.
2. **NA cells are `grey95`** — sea, out-of-range and exactly-zero cells —
   everywhere, not only in the deliverable: `scale_fill_prob()` in
   `00_kernel_functions.R`, which every probability map in the project goes
   through, plus `colNA` by hand in `side_check_bounds.R` (base graphics) and
   `na.value` in the two HSM figure scripts, which had been `white`. It was
   ggplot2's unstated `grey50`, which on paper is nearly as dark as the deep
   end of magma, so a day on which nobody is infectious read as a day on which
   everybody is. Went grey90 first, then grey95 the same hour. **Cost,
   recorded**: the palette's floor is a pale yellow, so "no surface" and
   "rarer than 1 in a million" are now a subtler distinction than they were.
3. **The colour bar says `Probability of WNV arriving in this 1 km cell`** —
   the virus by name, and a capital first letter. The surfaces that carry no
   viraemic weight are untouched and still say "the bird being" / "any of
   these birds being": naming WNV on those would be the one wrong label.
4. **Panel titles are `Day 3`, not `day 3`**, in 06, 08, 09, 10,
   `plot_07_community.R`, the per-day facets of `contribution_bars()` and the
   deliverable script. Axis labels stay lower case.
5. **Panel B's three lines are solid / `"22"` / dotted** (urban, suburban,
   rural), from one definition, `zone_linetypes`. ggplot2's default set is
   solid and two dash patterns differing only in dash length, so suburban and
   rural were one line. **Panel C uses the same key** for its two.
6. **Panel B's caption leaves the deliverable figure** (`zone_curve(caption =
   NULL)`): what the grey lines are belongs in the LaTeX legend. The pipeline's
   own figures keep it, and the sentence lives in `zone_caption` so figure and
   text cannot drift. Its wording was rewritten first — it used to say 'the
   "reached" levels', which names a convention of ours without explaining it.
7. **Panel D's y axis is `expected # of people`**, was "people,
   probability-weighted", which named the arithmetic and not the quantity. It
   is the expected number of people living in a cell an infectious bird
   reaches that day; the rest goes in the caption.
8. **Panel E's colours avoid the map's palette** (Anne Scharf: "choose a set of
   colors that do not overlap with the probability scale of the maps").
   `patch_palette`, eight colours picked by measurement, not by eye: candidates
   from hue 110–230 at middle lightness, greedy maximin in CIE Lab, ≥25 from
   every magma colour, ≥26 from the NA grey / coastline / start cross, ≥45 from
   the urban-outline blue. A first set was discarded because its dark green and
   dark teal vanished into the black core of the surface.
9. **The ring on each highlighted town is gone** ("highlighting the polygon is
   enough"); the outline went 0.7 → 0.9 as it is now the only mark.
   `highlight_pts` is kept, unused, so it can come back.
10. **The towns are NUMBERED 1–8**, on the map in a small white box with a
    **black** number, and the same number starts the bar's label. Chosen over
    "fewer towns" and "a full-wheel palette" when eight cool-only colours
    turned out to be indistinguishable: colour now groups, the number
    identifies, and the figure survives greyscale and colour blindness. A town
    outside the zoomed box has a bar and no number — at Doñana that is
    7 · San Pedro Alcántara, 116 km out.
11. **Panel E's axis says it is a sum, not a chance** — see the question below.

### The one that is not cosmetic: panel E's bars are sums, and were read as chances

Anne Scharf, of the Haringvliet figure: *"is there over 3% change that it
arrives rotterdam?"* — and the answer is that the figure invited the question.
The Rotterdam bar is **3.563**, the sum of the arrival probability over the
patch's **1 413 cells**; the most likely single km² in it carries **0.0155**
(1 in 64), the mean cell 0.0025, and the absolute surface puts **3.26 expected
infectious birds** in the patch. A sum over cells is not on a 0–1 scale and
3.563 is not 3.5 %.

**Decided: relabel now, and do not invent the missing quantity in a figure.**
The axis of panel E reads "sum of the arrival probability over the patch's
cells (a sum, not a chance: it can exceed 1)" in 09, 10 and the deliverable
script. The town-level probability a reader actually wants — the chance the
virus is *somewhere* in Rotterdam — is **open question 7.23**: combining cells
as independent gives 0.97 and is wrong, since one bird is in one cell and the
cells of a patch are strongly negatively correlated; a Poisson reading of the
absolute surface gives ≈0.96 and is defensible but unsigned, and it needs the
absolute surface while every headline column is on the probability one (7.21).

### What was NOT done

**Nothing was re-run.** Anne Scharf, mid-session: *"no need to run all the
scripts, I will do that, I just need you to edit them... it is not worth it to
run everything everytime I change one color."* So the figures on disk are a
mixture of vintages — 08's and 09's were redrawn under grey90 before that
instruction, 06's, 07's and 10's are older still — and **every figure in
`../results/` predates most of this entry**. They are all one `redraw` away.
The deliverable text was not touched either: `main_part2_spillover.tex` still
includes the pipeline sheet `pics/Donana_community_urban.png`.

## 2026-12-29 — Anne Scharf · 10 measures the urban arrival of each community case, with 09's own functions

Asked for as the last step of the show case: *"now, final step, include the
urban arrival like in script 9"*.

**Every measurement is 09's**, function for function, from the file 08 and 09
already share (`00_urban_functions.R`): `urban_context()`, `on_window()`,
`urban_row()`, `first_day_table()`, `patch_rows()`, `name_patches()`,
`urban_outline()`, `urban_panel()`, `zone_curve()`, `patch_bars()`. Nothing was
re-implemented, so a number in `show_case_urban_arrival.csv` and a number in
`urban_arrival_community.csv` are the same quantity computed by the same code.
Measured on the **arrival-probability** surface, with the absolute surface in
the parallel `_abs` columns and `measured_on` in every row — question 7.21,
which is what keeps a figure from colouring one quantity and printing
percentages of another.

**What differs from 09, and why.** 09 measures ONE variant at each of three
sites; this measures **all four community cases** at one pixel, because
comparing the cases is the whole point of the script, and writes **one urban
figure per case**, as everything else here does. One settlement context is
built and all four cases are measured in it, so their shares have the same
denominator and the same towns in them.

**One panel of 09's sheet is missing and it is not an oversight**: panel F,
"which species carries the virus how far", is drawn from 07's
`community_contribution.csv`, a species × distance band × day table. This
script's contribution table has no distance bands, so the panel would need a
measurement that is not taken. Panels A–E are all here.

**The maps are the one place in the script where the cases are NOT in a shared
window** (assistant's default): each urban figure is zoomed to the box holding
99 % of its own case, as 09 does, because a town panel that shows no town is
useless. Every panel carries a scale bar and the caption says so.

**Verified on the two-species placeholder pixel**, the only folder with a
complete chain at the time: habitat roughly halves the urban share (day 1,
0.254 % → 0.136 %), which is the direction question 5.6 predicts for wetland
birds; cases 3 and 4 are **not monotone** — the urban share rises to day 4 and
falls on day 5 as the starling's viraemic window closes, exactly the behaviour
09's `sustained` flag exists for; and the patches come out named now that the
gazetteer is on disk: Jerez de la Frontera 23 km away, Sevilla at 51 km,
Cadiz at 41 km.

**Two caveats on those numbers, recorded because they are not results:** the
abundances of case 4 are invented, so its level and its exposure figure are a
demonstration of the quantity and not an estimate of it; and that placeholder
folder briefly **mixed vintages** — its per-species rasters were computed under
month 08 (05's week) before `show_case_setup.csv` existed, while a later
`redraw` relabelled the figures with the setup file's week, month 07. **Both
repaired the same day**: the folder was redrawn at the date its rasters were
actually made under, so `results/show_case/Donana__p-62208_+369042/` is
internally consistent again, and the guard of point 2 above now stops that
happening unnoticed. It is still only a two-species placeholder — the real
show case is the six-species pixel of the entry below.

### What the two sessions broke in 10, and what was done about it

Gone through line by line afterwards (Anne Scharf: *"go again through the
script and fix what the two parallel sessions messed up"*). Four things were
wrong, three of them repaired here and one deliberately left:

**1. The header described a script that no longer existed.** It still said all
three per-species cases share one map window - untrue since case 1 was given
its own, wider one - and it listed neither the settlement layers the urban
half reads, nor the urban figures and tables it writes, nor `--no-urban`, nor
01 among the scripts that must have run. Its "HOW MANY DAYS" paragraph still
said each species runs its own window, which the community rule had replaced.
All corrected. A header that lies is worse than no header: it is the only
description of this script anybody reads before running it.

**2. `redraw` relabelled rasters it had not made, silently.** It draws
surfaces from disk and captions them with the CURRENT run's settings, so when
the setup file arrived naming another week, a redraw stamped month 07 on
month-08 rasters and nothing said so. `redraw` now compares the run against
the `run_settings.csv` that the COMPUTING run left in the folder - date,
suitability set, month, `--min-p` and the species list - and warns, naming
each setting, what computed the rasters and what is being drawn over them. A
warning and not an error: relabelling is sometimes exactly what is wanted.

**3. The setup file's week outlived the things it was a week OF.** That week
means "the week these species were found at that pixel", and it was being
used whatever else was overridden: a run given `--lon=/--lat=` and
`--species=` kept it, which then chose the suitability MONTH and made the
run's own date-check warn about a week belonging to neither its pixel nor its
species. The week now applies only while both the pixel and the list are
still the file's, and falls back to 05's week - what the script used before
the file existed - with a line saying so. Checked both ways round: the real
six-species show case still runs on 2023-07-26 / month 07 from the file, and
an overridden run comes out on 2023-08-30 / month 08, matching its rasters.

**4. Not fixed, on purpose: `mass_in_window_reach` is nonsense for the
habitat cases** - 4.46 for *Sturnus vulgaris*, where a probability mass cannot
exceed 1. It is **pre-existing and shared with 06**, which prints the same
column from the same `conv_day()`, so it is not collision damage, and fixing
it in 10 alone would make the two tables disagree while leaving the misleading
name in both. Written up as **open question 7.22** instead.

### Two sessions edited this script at the same time, and this is how it went

Worth recording, because `working_together.md` assumes the two sides exchange
work through branches and this did not. While the urban half was being written
into `10_species_show_case_spread.R`, the other session was editing **the same
file**: it emptied the `species_list` setting, added `species_role`, and moved
the species, the pixel and the week into `spillover/data/show_case_setup.csv`.
Nothing was lost in either direction — the urban section and the setup-file
section are in the file side by side — but two things did go wrong and both
were caught by running the script rather than by reading it:

- a verification run wrote community and urban results **into the other
  session's in-progress folder** (`Donana__p-63375_+368542`), measuring a
  community of the one species that had been computed so far. Those rows are
  partial and will be replaced when that run finishes;
- `--lon=`/`--lat=` moves the pixel but the week still comes from the setup
  file, so pinning the pixel on the command line while the setup file supplies
  the week produced a run labelled with one month and built from another
  month's rasters. Not a defect of either half on its own; a consequence of
  overriding one of two settings that travel together.

**Nothing of the other session's work was reverted**, and this entry does not
change their design. What is still to be agreed is who owns this file from
here.

## 2026-12-29 — Anne Scharf · The show case's six species and its pixel live in `spillover/data/show_case_setup.csv`, which 10 reads

*"take the species from the table `synthetic_species_real_equivalents_Donana.md`,
and for each type pick the one that you would recommend. once you have the
list, try to find a pixel within the donana ramsar polygon were all 6 co ocurr"*,
and then *"I need a document that script 10 can read in, with the species names
and the starting pixel."*

**The file, not the script, is now where the choice lives.** `10` used to carry
`species_list` and `start_lon`/`start_lat` in its settings block, with 06's two
demonstration species as a placeholder and `NA` for the pixel. It now reads
`spillover/data/show_case_setup.csv` — one row per species, columns `site lon
lat cell week species role note` — for whichever site `--site=` names. The
reason is that the list and the cell are a **result** that four other documents
refer to, and a result should not sit where only one script can see it.
`--species=`, `--lon=`/`--lat=`, `--date=` and the new `--setup=` still override
it for one run; a site with no rows falls back to 05's pixel exactly as before.

**The six, one per movement type** (assistant's recommendation from the two per
type in `synthetic_species_real_equivalents_Donana.md`; Anne Scharf asked for
one each): *Gyps fulvus* (long step, low fidelity), *Hydroprogne caspia* (long,
high), *Turdus merula* (medium, low), *Ardea alba* (medium, high),
***Calidris canutus*** (heavy tail, low), *Gallinago gallinago* (heavy tail,
high). Where the two picks of a cell differ, the better-tracked one was taken
unless the role itself would be lost: *H. caspia* (76 birds) over *L. audouinii*
(**4 birds, 162 steps**), *G. gallinago* (10 birds, the heaviest tail of all
191 species) over *Fulica atra* (**1 bird**). *T. merula* and *A. alba* are the
thin-but-extreme picks kept on purpose, because they are what makes the medium
class a *medium* class.

**Against *Pernis apivorus*, and the measurement that decided it.** It was the
recommended heavy-tail, low-fidelity bird (fidelity 0.291, spread 258, 77
tracked birds). Over the 1 658 pixels of the Doñana Ramsar polygon and the 13
weeks of June–August its weekly eBird index is **> 0 in one single pixel**, 6
of 21 554 pixel-weeks: the honey buzzard is not at Doñana in the breeding
season, and with it in the list no pixel holds more than five of the six.
*Calidris canutus* replaces it — fidelity 0.347, the next-lowest of the
heavy-tail class, and the second pick of that cell in the equivalents document.
*Cuculus canorus* (0.547) never completes the set anywhere and *Anas acuta*
(0.580) completes it in 3 weeks instead of 4, so neither is a better
substitute. The first choice and its fallback are both in
`side_donana_show_case_pixel.R`, so a delivery that later does put honey
buzzards at Doñana picks it up again.

**The pixel: cell 20403500, −6.337500 / 36.854167**, PROBA water share 100 %,
all six present in each of the four weeks 2023-07-26 … 2023-08-16, 39.2 of the
53 candidates present on average. It is one of 21 pixels where all six
co-occur; within a 3 km eBird cell the counts are identical, so the *block* is
the result and the single cell is a tie-break on water share and then on the
pool count. The full table is
`results/checks/donana_show_case_pixels.csv`.

**This does NOT move 05's start pixel.** 06–09 still run Doñana from cell
20373634, −6.2208 / 36.9042, week 2023-08-30 — which lies **outside** the
Ramsar polygon, in the hand-drawn polygon only, and whose week is outside those
four. The show case has its own folder and nothing downstream reads it, so no
figure of 06–09 changes. Whether the two should be the same pixel is a question
this entry does not answer.

**Why the Ramsar polygon and not `sample_areas.gpkg`**: the pool of the
equivalents document is the Ramsar one, and keeping the same polygon makes the
53 candidates literally the same 53. The winning cell was then checked to lie
inside the hand-drawn polygon as well, and it does (732 of the 1 658 Ramsar
pixels are).

New: `spillover/scripts/side_donana_show_case_pixel.R` (makes the csv and the
two check tables), `spillover/data/show_case_setup.csv`,
`spillover/docs/show_case_donana.md`. Measured on the 2023 suitability set and
the 2023 eBird epoch.

---

## 2026-12-29 — Anne Scharf · The show case grows a community and a tweakable abundance, and `06a` becomes `10_species_show_case_spread.R`

The second half of the same request as the entry below, which created `06a`:
*"now take these species, and assign them a random abundance, but provide the
possibility to tweak the abundance … Then calculate the community spread for
these 6 species also for case 1,2,3 and 4 including abundance. rename the
script to 10_species_show_case_spread.R."*

**The rename is the substantive part of it.** `06a` said "a variant of 06"; with
a community in it the script is no longer that, so it is a step of its own —
and the last one, because **nothing downstream reads it**. 08 and 09 still read
06 and 07. The letter-suffix convention I had added to
`spillover/scripts/README.md` that morning is removed again, having lasted one
script. The results folder moved with it, `results/spread_cases/` →
`results/show_case/`, and the two tables are now `show_case_species_stats.csv`
and `show_case_community_stats.csv`.

**The community, in four cases**, one figure each, over the same species the
per-species half flies:

| case | probability map | the surface beside it |
|---|---|---|
| 1 kernel | `1 − ∏_s (1 − p_s)` | `Σ_s p_s` |
| 2 + habitat | the same, on the habitat chain | the same |
| 3 + viraemia | `1 − ∏_s (1 − q_s)`, `q_s = p_s·P·f` | `Σ_s W(s,d)·p_s` |
| 4 + abundance | `1 − ∏_s (1 − q_s)^A(s)` | `Σ_s A(s)·W(s,d)·p_s` |

**Anne Scharf chose the exponent rule when asked**: each of a species' `A(s)`
birds contributes independently, as in 07, so a case-4 panel here and 07's
variant-5 panel are the same kind of number on the same colour range
(`prob_lims_community`, 10⁻⁶…1 — *not* the per-species range of the same
script's other figures, and the captions say so). The alternative offered, and
declined, was to let abundance touch only the bird-days surface, which would
have made case 4's map identical to case 3's.

**The abundances are invented, and that is the point.** A log-uniform draw over
0.1–10 from `--seed=`, written to `species_abundance.csv` — and **that file is
the record from then on**: it is read back on every later run, so a number
edited by hand sticks. `--abundance="Ciconia nigra=8"` moves one bird and
writes the change into the file with its provenance in a `source` column;
`--new-abundance` draws again. A species added to the list is drawn and
appended, and the others keep their values, because re-rolling five birds
because a sixth arrived would silently change figures that had been looked at.
**Log-uniform and not uniform** (assistant's choice): a uniform draw over
0.1–10 puts nine tenths of its mass above 1 and makes every species roughly
equally common, which is the one thing case 4 exists to break.

**Changing an abundance is cheap by construction, and this is the design
decision worth knowing.** The community is summed from the per-species rasters
the script has already written — no convolution happens in it — so a tweak is a
`redraw`. **Measured: 75 s to rebuild all four community cases against 7 min 18
for the whole run.** The price is that `redraw`, documented everywhere else as
computing nothing, *does* re-sum the community here. That is deliberate and
said in the header: the alternative is re-flying every bird to change a weight
applied at the end.

**Verified on the two placeholder species**, not asserted: setting *Ciconia
nigra* from its drawn 0.241 to 8 moved case 4's day-5 peak from 1.45e−5 to
4.8e−4 and its day-3 `dist_q90_km` from 26.6 to 62.6 km — the far-ranging stork
taking over the community — while **cases 1, 2 and 3 did not move at all**
(day-5 maxima 0.0634, 0.113, 6e−5 before and after). The file recorded the new
value with `source = --abundance=`, and `--new-abundance` put the draw back.

**Two decisions taken by the assistant while building it:**
- **Every species is now flown for the COMMUNITY's window**, the longest
  viraemic window among them, because adding six species on day 5 needs a day-5
  surface for each — 07's rule. The per-species *figures* still show only that
  species' own days, which is 06's rule, and the per-species "any day" layer is
  still built over its own window alone, so it still agrees with 06. A
  `n_days_own` / `in_own_window` pair in the statistics says which is which.
- **Two map windows, not one** — found by looking at the first community
  figures. The cases that are read against each other (everything from case 2
  on, the habitat chain) share one window; **case 1 gets its own**, because the
  kernel alone has no land mask and over five days covers roughly ten times the
  area, which squeezed the cases that matter into a few pixels. Each figure
  says which window it is in, and every panel carries a scale bar. The same
  split now applies to the per-species figures, so the rule is one rule.

**Still open, and not closed by any of this:** the community probability
assumes the species move independently (7.18). The lockstep lower bound
`max_s q_s` is written beside every day as `{case}_envelope_day{d}.tif` and
`bound_ratio_max` is in the statistics, so the size of the assumption can be
measured here as it can in 07.

## 2026-12-29 — Anne Scharf · 09's figure: six panels, each also saved on its own, the species curves dropped, the towns named

Asked for directly, after a panel-by-panel walk through `09_urban_arrival_community.R`'s
figure (the panels were lettered A, B, C … by row for that conversation, and the
script's header now keeps those letters):

- **The per-species urban curves are dropped** — *"it is not informative"*. The
  panel drew 07's `community_species_urban.csv`, each species measured on its
  own day surface. **Nothing is deleted**: 07 still writes the table and
  `species_curve()` is still in `00_urban_functions.R`, so the panel can be put
  back in one line. The figure now has three rows, not four.
- **Every panel is also saved on its own**, into
  `results/urban_arrival_community/panels/{site}_{letter}_{name}.png`. The
  combined sheet is for reading the whole story at once; a talk or a paper takes
  one panel, and cropping it out of a 19-inch PNG loses its resolution.
- **The built-up patches are named, not located.** The bars said
  "37.21 W 36.85 N"; they now say "Jerez de la Frontera (ES)". GHS-SMOD and
  GHS-POP carry a class and a head count per cell and **no name anywhere**, and
  the GHSL family's named product (GHS-UCDB) names urban centres only — a
  suburban-only patch would stay unnamed — so the names come from the
  **GeoNames `cities1000`** dump (CC BY 4.0), which 01 now downloads and crops
  to `urban_extent` (69 457 places, `data/gazetteer/geonames_cities1000.csv`).
  The rule is the **most populous** place within the patch's own radius
  (`5 + sqrt(area/pi)` km), not the nearest: a peak cell in a suburb of Sevilla
  should say Sevilla. The name is written into `urban_patches_community.csv`,
  so a `redraw` needs no gazetteer. It is optional everywhere: without the file
  the bars fall back to coordinates.
- **The y axes are labelled** (B, C, D and F had none) and the **variant is
  named in no panel**: 09 measures one variant, so the legend had a single
  entry and "kernel_hsm_viremia_abund" is a word from the code. Every row of
  every CSV still carries it.

Found while doing it, and fixed the same day: the patch bars selected on site
and day but **not on variant**, so a `urban_patches_community.csv` that still
held an older variant's rows — it keeps every variant ever measured — drew
those under this variant's title.

**Panel E is colour-keyed to the map, same day.** *"would it be possible to
give each bar of plot E a different colour, and mark the corresponding polygon
of the selected day, in this case day 3, on the map?"* — done, in 09 only. Each
bar gets its own colour from a qualitative palette, and the same colour draws
that town's **urban-centre polygon** and a ringed dot at its peak cell on the
map of **the day the bars are for** (the day with the most in town, not every
day: marking all five would say the towns are the same every day, which panel E
does not claim). The polygons come from `ctx$patch_id` through the new
`patch_polygons()`, built once while the context is in memory and **cached** as
`cache/{site}_patches_{epoch}.gpkg` beside the outline, so a `redraw` opens no
GHSL layer. A town further out than the zoomed map box has a bar and no ring,
and the figure's caption says so. 08 keeps its single blue: `patch_bars(cols=)`
defaults to the old behaviour.

**The words on the plots, same day.** *"in all plots referring to urban areas,
do not write built up areas or settlements, just urbanized areas … or is there
a better expression?"* — there is, and it was taken: the three classes together
are the **degree of urbanisation**, the EU/UN DEGURBA standard that GHS-SMOD is
built to, so the legend and the share panels now say "degree of urbanisation:
urban, suburban, rural". "Urbanized areas" was the alternative and was turned
down for one reason: a rural cell is not an urbanized area, and a reviewer
would say so. The union of urban + suburban, which the code calls `*_built` and
the figures called "built-up", is now **spelled out as "urban + suburban"** in
every title and map label rather than given a name of its own. The COLUMN names
(`share_built`, `mass_built`) are unchanged - renaming them would break every
table written so far - and `00_urban_functions.R` still documents what they
mean. "Settlement zone" and "built-up area" appear in no plot any more.

**08 got the same treatment the same day**, asked for right after
(*"make the same update in 8"*): named patches, every panel also on its own in
`results/urban_arrival_species/panels/{site}__{species}_{letter}_{name}.png`
(**A** maps · **B** zone shares · **C** amount in town · **D** named patches),
labelled y axes, no variant in any panel, and the same missing variant filter
on its patch bars fixed. What 08 did NOT take from 09: it has no
population-exposure panel and no species-by-distance panel, and it draws no
per-species curves to drop. All three sites of both scripts were rerun on
2026-12-29, so every patch row written that day carries a `place`; rows from
earlier runs keep an empty one.

## 2026-12-29 — Anne Scharf · A Doñana script that draws each case as its own figure: `06a_species_spread.R`

> **Superseded the same day, in name and in scope**: the script is now
> `10_species_show_case_spread.R` and has a community half. See the entry
> above. Everything below still describes its per-species half, and the file
> paths in it have moved: `results/spread_cases/` → `results/show_case/`,
> `spread_cases_stats.csv` → `show_case_species_stats.csv`. The one thing below
> that was reversed outright is the shared map window across a species' three
> cases — case 1 now has its own, for the reason the newer entry gives.

Asked for directly: *"I need a script 6a_species_spread.r … for a set of
species that occur in Donana, the exact pixel still needs to be determined. For
each of species I need the probability of a virus present in a 1km pixel for
the following cases, and the plots should be saved separately for each case:
only kernel, kernel+hsm, kernel+hsm+viremia. and also for the roosts, two
separate plots of kernel, and kernel+hsm."*

**What it is.** The same chain as 06 — the same two convolutions, the same
kernels, the same `conv_day()` normalisation, the same epidemiology — run for
one site and a short named list of species, writing **five figures per
species** instead of one sheet: three spread cases (kernel / + habitat / +
habitat + viraemia) and two roost cases (kernel / + habitat). Nothing about the
model is new; what is new is that each case is a file, because the cases are
shown one at a time and a six-row sheet cannot go on a slide.

**What Anne Scharf decided when asked, the same session:**
- **the species are a list she gives**, at most six, not a rule over 05's pool;
- **the pixel is one she gives**, not 05's choice, and it was still to be
  determined when the script was written;
- **one figure per species per case** (not one file per case with the species
  as rows);
- the file is **`06a_species_spread.R`**, keeping the folder's two-digit,
  capital-`.R` convention rather than the `6a_…r` of the request.

**Decisions taken by the assistant because nobody said otherwise** — each is
open to being overruled:
- **06's variant 3 (viraemia WITHOUT habitat) is not one of the cases.** Three
  were named and that list is the setting `cases`. 06 still writes all four, so
  the comparison is one command away.
- **A separate results folder, `results/spread_cases/`.** The rasters are the
  same quantities under the same names as 06's, so a shared folder would have
  the two scripts overwrite each other's files whenever they ran on the same
  pixel — harmless while they agree, impossible to untangle the day they do not
  (one run with another `--min-p=` or `--date=`). It also keeps
  `spread_stats.csv` holding 06's four variants and `spread_cases_stats.csv`
  these three cases, so neither table needs reading with "which script wrote
  this row?" in mind.
- **The closed-form checks and the Monte Carlo of 06 are NOT repeated.** They
  assert properties of the chain, not of a run, and the chain is the one 06 and
  `side_check_convolution.R` already test through the same functions. Repeating
  them would slow every run to re-prove what is in `chain_checks.csv`.
- **An "any day of the window" panel is appended to each spread figure**
  (`--no-cumulative` removes it). This is 06's cumulative row in a one-row
  figure, and it exists for the same reason: the per-day panels fade as a
  species stops being infectious and read as the virus retreating. It is an
  upper bound and labelled as one — open question 7.20, which is still open and
  which this does not close.
- **One window and one colour scale across a species' five files.** The point
  of separate files is comparing them, so the three spread figures share the
  map window of the widest case and the two roost figures share theirs; the
  colour range is the fixed `prob_lims_species`, the one 06 and 08 use. Three
  files each zoomed to their own data would show the narrowing that habitat
  causes as three identical-looking maps.
- **With `--lon=`/`--lat=` the "is this species at the pixel?" test becomes a
  warning**, not an error. 05's species list belongs to 05's pixel; a cell
  picked by hand has none, and a species with no abundance or no suitability
  there is then the user's to justify. With 05's own pixel it is still an error,
  as in 06.

**Verified by running it, not asserted.** *Sturnus vulgaris* at the Doñana
pixel (41 s, 4 days) and *Ciconia nigra* (4 min 50 s, 5 days, tail 458 km): the
five figures are written for each, and `redraw` rebuilds them from disk without
computing. **It reproduces 06 exactly**, which is the test that matters for a
script that claims to run the same chain: all **18** shared rows of
`dist_q90_km` (two species × two chains × their days) are identical to 06's
`spread_stats.csv` to the last digit, difference 0 — the black stork's day 5 is
125.191 km kernel-only against 86.726 km with habitat in both tables.

**One real defect came out of testing the hand-picked pixel, and it is the
reason that path was run at all.** With `--lon=-6.35 --lat=37.05` the rasters
went to their own folder, as the folder naming intends — but the figures were
named for the site and the species only, and `spread_cases_stats.csv` was keyed
on site/species/case, so **the second pixel's rows replaced the first pixel's
while the first pixel's rasters stayed on disk beside them**: the exact bug 06's
folder names exist to prevent (check_10). Fixed by putting `start_tag` in the
table and in the key, and by filing the five figures **inside the pixel's own
folder** instead of at the top of `spread_cases/`. Re-tested: the two pixels now
coexist, six rows each, and neither one's figures touch the other's.

Three cosmetic defects were found and fixed the same way, by looking at the
output rather than at the code:
the subtitle ran off the right edge of the image (it is now wrapped to the
figure's own width), a one-line panel title beside a two-line one pushed its map
down out of the row, and a day-1 surface was drawn as a small box floating in
white because it is smaller than the shared window (every panel is now extended
to that window first).

**Left as it is, deliberately:** the placeholder list in the script is 06's two
Doñana species and the placeholder pixel is 05's, both marked as placeholders
and not as decisions. `results/spread_cases/` currently holds those two species,
computed today with `hsm_set = "2023"` — as `results/spread/` now is too: the
Doñana rows of `spread_stats.csv` carry `hsm_set 2023` and are dated
2026-12-28 23:42, so 06 was rerun after the set changed.

## 2026-12-29 — Anne Scharf · The deliverable is split into two documents, and the habitat suitability one is written first

*"instead of editing the existing main.tex, we'll create two documents. one for
habitat suitability, and one for spillover."* The single D5.6 `main.tex` had grown
into two reports that share a title page and little else, and the two halves are
written by different people at different times.

**What was done.** `overleaf/habitat_suitability/` is a self-contained Overleaf
project (its own `main.tex`, plus copies of `packages/config/macros/frontmatter/
partners/revision`, `biblio.bib`, `logos/` and only the six figures it uses). Its
text is **extracted, not rewritten**: §4 of `main.tex` and the parts of §1.2, §3.1
and §3.2 that describe the maps, reorganised into Introduction, Methods, Results,
Limitations, Data and code availability. The numbers that sat in the methods prose
(1,229 → 524 → 489, the 4,705 maps, the quality classes, the algorithm medians)
moved into Results; the equations for H and S moved from the old §3.2 into Methods,
because they describe the product rather than the spillover model. Title:
"D5.6 Part 1: Bird habitat suitability models for Europe". It compiles clean —
24 pages, no unresolved reference or citation.

**Sections beyond the two that were asked for**, decided by the assistant and open
to being overruled: an Introduction (what the document covers, what the maps are
and what they are not, and the open-data choice), Limitations and next steps (the
bullet list that was §4.8, plus "relative, not calibrated"), and a short Data and
code availability. The reasoning is that a reader of the standalone document has no
surrounding deliverable to supply any of it.

**Both parts live in one Overleaf project, and the standalone folders were deleted**
(asked for the same evening: *"what I need is a document containing the section now
written in a separate folder to be uploaded to the overleaf"*, then *"yes, delete
them"*). The project folder keeps one set of shared files and one complete `.tex` per
document, `main_part1_habitat_suitability.tex` and `main_part2_spillover.tex`; on
Overleaf the Main-document setting picks which is compiled. Only the title and the
title-page abstract differ per part, redefined with `\renewcommand` after
`\input{config}` — there is no `\renewcommandx`, because `packages.tex` defines
`\newcommandx` as `\newcommand` + `\xspace`. Both compile inside the project folder
with no unresolved reference. `overleaf/habitat_suitability/` and
`overleaf/spillover/` were removed once their contents were in the project folder,
and `assemble_spillover_doc.py` now writes straight into it, so there is one copy of
each text and no drift.

**Part 2 followed the same day** (`overleaf/spillover/`, "D5.6 Part 2:
Wetland-to-urban WNV spillover models", 59 pages, compiles clean). It is assembled
by a script, `overleaf/local/assemble_spillover_doc.py`, which cuts the blocks out
of the deliverable's `main.tex` at named markers and re-orders them, so that what is
extracted verbatim and what was newly written is visible in one place and the build
can be repeated after an edit to the source. Structure: Introduction (§1 of the
source, minus the SDM paragraph that went to Part 1), WP5 objectives (§2 unchanged),
Methods (the four inputs — suitability from Part 1, abundance, kernels, viraemia and
its imputation — then the chain), Results (the competence phylogeny, then the
build-up: one species, the community, the mixture, urban arrival, the checks),
"Towards a European reservoir risk surface (planned)" for the parts of old §3 that
are designed and not built (competence weights V_i, the risk index, the wetland
mask, the suitability–abundance comparison, the seasonality), and Limitations.
One duplicated paragraph in the competence section was dropped; three sentences that
pointed at "this deliverable" or "this section" were repointed.

**Still open:** the old `main.tex` is untouched and still holds both halves; the
**Executive Summary of the old document is in neither part** — it summarises the
whole deliverable and would have to be split or rewritten, which was not done; the
author list of both new documents was copied from the deliverable unchanged, which
is Anne Scharf's call, not the assistant's.

**Also today:** `.gitignore` line 27 was a bare `overleaf`, which matched every
folder of that name and so hid `hsm/scripts/overleaf/` — the deliverable figure
scripts — from git. It is now `/overleaf`, the top-level copy only.

## 2026-12-29 — Anne Scharf · Every deliverable-figure script moves to one top-level folder, `overleaf_scripts/`

*"Move the scripts used to do figures for the overleaf to the overleaf_scripts
folder."* They were in two places, neither obvious:

| was | now |
|:--|:--|
| `hsm/scripts/overleaf/` — `hsm_fig_config.R`, `_thresholds`, `_stacks`, `_richness`, `_shannon`, `_species`, `_evaluation`, README | `overleaf_scripts/` |
| `spillover/scripts/deliverable/fig_spillover_buildup.R` | `overleaf_scripts/` |

Both source folders are now **gone**, and nothing else in the repository draws
a deliverable figure, so the folder is the whole set. The spillover file was
moved with `git mv`, so its history follows; the HSM ones were untracked.

**What had to change with them.** Five scripts sourced
`"hsm/scripts/overleaf/hsm_fig_config.R"` and now source
`"overleaf_scripts/hsm_fig_config.R"`; every "Run from the top folder" line in
their headers; the folder README, rewritten to cover both halves instead of
only the HSM one; and the pointers in `overleaf/README.md` (four),
`spillover/scripts/README.md`, the top-level `README.md` tree and its
"kept in git" table.

**Two things this tidies up beyond the tidying.**
- `hsm/scripts/overleaf/` was **the one place this project wrote inside
  `hsm/`**, an exception granted on 2026-12-23. The exception is no longer
  needed: `hsm/` is read-only again, without a carve-out.
- `.gitignore` holds a `/overleaf` rule. It is anchored, so only the top-level
  copy is ignored — but a bare `overleaf` would have matched a directory of
  that name at any depth, which is why the spillover script was called
  `deliverable/` in the first place (2026-12-28). `overleaf_scripts` matches no
  rule at all, so the question is closed rather than worked around; the
  comment in `.gitignore` now says so.

**Verified, not assumed:** all eight scripts parse from the new location;
`hsm_fig_config.R` loads and resolves `map_year = 2023`;
`overleaf_scripts/hsm_fig_shannon.R` was **run in full** and rewrote
`shannon_calendar_2023.pdf`; and `fig_spillover_buildup.R`, run with its output
redirected to a scratch folder, drew its first two figures and then stopped on
a DATA problem it names correctly — Valle Averto has no rows in
`community_stats.csv`, from the `write_keyed` loss of 2026-12-28 — not on a
path problem. That site returns with the overnight run.

## 2026-12-29 — Anne Scharf · 07's figure moves into a script of its own

*"Take out the plots produced by 07 into an extra script so avoid any mixing
up. these should be separate things."* The compute/draw split of earlier the
same day was a SWITCH inside one script; this makes it two files.

**Added:** `spillover/scripts/plot_07_community.R` — the per-site community
figure and nothing else. It reads `community_stats.csv` and the
`{variant}_prob_day{d}.tif` rasters, opens no suitability map, convolves
nothing, and writes `.png` files and no table. Options `--sites=`,
`--variants=`, `--dpi=`.

**Removed from 07:** the whole figure block, `make_fig`, `--no-figure` and
`redraw`. The two switches are **refused with a message** rather than ignored:
`redraw` used to mean "draw, compute nothing", so quietly accepting it would
start hours of convolution for someone who wanted a picture. 07 ends by
printing the command that draws.

**One improvement the split forced, and it is worth stating.** The caption now
takes the pixel, the date, the suitability set and month, and the species
counts from `community_stats.csv` — the run's own record — instead of from the
settings the drawing process happens to load. A figure drawn today of a run
from last week therefore says **last week's** settings. In one script that bug
was impossible to see; in two it was impossible to avoid noticing.

**A new file-name prefix, `plot_`** — "draws what a numbered script has already
written, computes nothing" — documented in `scripts/README.md` beside `00_`,
the number, the letter and `side_`. *Assistant's choice of name because nobody
had said otherwise; rename it freely.* A letter (`07a`) would have been wrong
by the README's own rule: a letter marks a variant run **instead of** a step,
never after it.

**Verified:** 07 with one variant wrote its rasters and tables and **no .png**;
`plot_07_community.R` then drew the figure and left all three tables at their
earlier timestamps; `07 redraw` and `07 --no-figure` both stop with the
pointer; and the plot script, asked for a site with no rows, names the sites
that do have them.

## 2026-12-29 — Anne Scharf · The community chain is split into one overnight computation and many cheap redraws

Asked for directly: *"run over night the complete code of 7 for all sites
without a max tail, and then tomorrow run the different plots in 7 and also in
9 without it needing to do any heavy calculations."* The `redraw` switch of
2026-12-28 already did the second half; what was missing was a computation that
survives the night and a way to resume it.

**Changed in `07_community_spread.R`:**
- **Checkpoint per site.** `community_stats.csv`, `community_contribution.csv`
  and `community_species_urban.csv` were written only after the LAST site, so a
  crash in site 3 discarded sites 1 and 2 — exactly what happened on
  2026-12-28. All three are keyed by site, so each site now writes its own rows
  as it finishes (`checkpoint_site()`).
- **`--skip-done`**, so the same command given again after a crash carries on
  instead of starting over.
- **One post-loop path.** The summary and the figure now always read the tables
  back from disk, for a fresh run as for a `redraw`, so a figure can only ever
  show what a reader would find in the tables.
- **The settlement window comes from the widest species actually in the
  community, not from the cap.** With `--max-tail-km=Inf` the old line asked
  `urban_context()` for the whole of Europe and a distance-to-built-up surface
  over 21 M cells. The drop rule guarantees no species reaches past
  `max(radius_km)`, so nothing is lost.

**Changed in `09_urban_arrival_community.R`:** a redraw for a site that was
never measured said "argument is of length zero" several frames deep; it now
names the site and the command to run.

**Added:** `spillover/scripts/run_community_overnight.sh` — 07 once per site
(uncapped, no figures, `--skip-done`, one log per site), then 09 once over the
sites that succeeded so that its tables and cached town outlines exist for the
morning. One site at a time, so one failure does not take the others down.

**Extended the same day, asked for by Anne Scharf** (*"run each site at a time,
but do not have to manually trigger each of them"*, with 180 GB free by then):
the sites were already chained in one command; what was added is what an
unattended night needs. Each site is a **separate `Rscript` process**, started
only when the previous ends — so a killed site costs one site, terra's temp
rasters are freed between sites (peak temp disk is one site's worth, not
three), and so is memory. Before each site the runner checks free disk and
**refuses to start another below `MIN_FREE_GB`, default 25**, naming the sites
it would not start; the finished ones stay valid and `--skip-done` resumes.
It prints each site's minutes and the free space after it, ends with a summary
of computed / failed / not-started, and is documented to be launched with
`nohup … &` so it survives a closed terminal.

**Only one variant is computed from now on** (Anne Scharf, 2026-12-29: *"I
actually only need to run the kernel_hsm_viremia_abund variant. all others are
not relevant"*). 07 takes **`--variants=`**, comma separated, defaulting to all
five so nothing else changes; the overnight runner passes
`--variants=kernel_hsm_viremia_abund`. It is not only a filter on the output:
the five variants sit on **two chains**, and the fullest one needs the habitat
chain alone, so `chain_one()` never convolves the kernel-only chain and the
per-day accumulators drop from 17 to 3. The unweighted envelope is written for
the chains in use, `run_settings.csv` gains a `variants` column, and the
figure's zoom row is drawn only when variant 5 is among them. Measured on a
3-species test site, one variant against five: **24 s against 39 s wall,
0.50 GB against 0.76 GB peak RSS, 24 rasters written against 107**. The
variants left out are not deleted from the code and `--variants=` brings any of
them back, because the five-row figure is still what the deliverable shows.

**Verified on the real pixels, writing to a scratch output folder so no result
was touched:** a one-variant run wrote only `kernel_hsm_viremia_abund*` and
`envelope_hsm` (no `envelope_kernel`), its figure drew, and
`community_stats.csv` held that variant alone; the three sites chain in order and "Valle Averto" survives the
space in its name; with a 20 km cap two sites fail and the runner reports each
and carries on; with 150 km all three finish; the same command again skips all
three through `--skip-done`; and with `MIN_FREE_GB` set absurdly high it starts
nothing, says why for each site, and exits 1 before 09.

**Measured before writing any of it** (2026-12-28, on the three start pixels):
uncapped is 38, 43 and 42 species with a fit, of which 15–18 per site are the
ones the 500 km cap drops, and the radii run to 1209 km (*Numenius phaeopus*,
Doñana), 1104 km (*Anser albifrons*, Haringvliet) and 951 km (*Calidris
canutus*, Valle Averto). Every surface is clipped by the suitability maps'
extent, so the accumulators sit near the full European grid — 17 of them per
day, 85 at a 5-day window, about 15 GB if terra holds them in memory, against
31 GB on this machine with ~9 GB free and 87 GB of disk. terra spills to disk
rather than fail, so the limit is time and temp disk. **The recommendation on
record is to run ONE site first and read the per-species seconds**, and the
standing answer to 6.7 is still that the uncapped run belongs on an HPC.

**Verified, not assumed:** `07 redraw --sites=Haringvliet` rewrote only the
`.png` and left all three tables at their earlier timestamps; `09 redraw` drew
Doñana and refused Haringvliet with the new message, writing nothing.

## 2026-12-28 — Anne Scharf · 2023 is the example year of the deliverable, and the habitat suitability figures were redrawn from it

Asked for the habitat suitability section of D5.6 to be rewritten with 2023 as the
example year, and for every figure of it to be rerun: *"From now on the example
year used for the HSM is 2023. all figures must be rerun too."*

**The provenance of the 2023 maps, which the record did not hold.** Asked where
the set comes from, Anne Scharf answered: **the same models — fitted per calendar
month on the occurrence window 2016–2025 — projected onto the environmental
conditions of 2023.** It is a projection set, not a new model generation. So the
evaluation, the ensemble rule, the range masks and all the quality numbers of
§4.6/§4.8 are unchanged, and §4.1 no longer says "the most recent complete year":
set (ii) is "the twelve months of a complete year", computed for 2025 and for
2023, with 2023 the one this deliverable uses.

**What was redrawn** (from `spillover/data/hsm_maps/2023/`, the only local copy of
the set; `hsm/results/maps/` holds 2025 only):
`hsm_species_ciconia_2023.png` (§4.7), `shannon_calendar_2023.pdf` and
`hsm_richness_jan_jun.png` (§3.2). The per-species-month thresholds τ_i(t) of
equation (2) were recomputed as well: the 10th-percentile training-presence
threshold is taken at the records *in the projected map*, so it moves with the
projection year. The evaluation figures (`hsm_algorithms.pdf`,
`hsm_model_quality.pdf`) were rerun and came out **byte-identical**, as they must:
they read the fits, which the projection year does not touch.

**New scripts, in `hsm/scripts/overleaf/`** (the one place in `hsm/` this project
writes, by the exception of 2026-12-23): `hsm_fig_config.R` (the example year, map
location, shared settings), `hsm_fig_thresholds.R`, `hsm_fig_stacks.R` (richness
and Shannon per month in one pass over the 4,705 maps), `hsm_fig_richness.R`,
`hsm_fig_species.R`; `hsm_fig_shannon.R` now only draws. Figures go to
`overleaf/local/figures/out/2023/`, and **each month is written on its own** as a
5 km GeoTIFF and an image, beside the assembled figures, because Anne asked to be
able to recompose the panels.

**Also decided: §6.2 of the deliverable now calls the chain a 2023 run** (asked
for explicitly). Suitability, abundance epoch and modelled date are all 2023;
PROBA water (2019) and GHSL (epoch 2020) are named in the same paragraph as the
two that stay off-year. The numbers and maps of §6 still come from the
2025-suitability runs until the three-site rerun (7.15) replaces them — that is
recorded in `overleaf/README.md` as the one thing the upload still owes.

## 2026-12-28 — Anne Scharf · The 2025 suitability set is dropped, not kept for comparison

Asked, the same evening the 2023 set went in, whether the 2025 results should be
preserved before the rerun overwrites them: *"I am not interested in 2025
anymore, I just need the results for 2023."*

**What it settles.** Open question 6.8, opened an hour earlier — the output path
carries the site and the start pixel but not the suitability set, so a rerun
overwrites the 2025 surfaces in place. That is now the intended outcome rather
than a trap, so **the path layout is left alone**: no set in the folder name, no
second copy of the results, and `run_settings.csv` plus the `hsm_set` column
remain the record of which maps made a file, which is enough when only one set
is ever used. 6.8 is answered and moved to `answered_questions.md`.

**What was NOT done.** `spillover/data/hsm_maps/2025/` (34 GB, 4705 maps) is
still on disk and `--hsm-set=2025` still reads it. Nothing in the chain points
at it; deleting it is a data deletion and was not done without being asked.
`spillover/data/README.md` says it is superseded, should not travel to Globus,
and can be deleted.

**What stands.** The results in `spillover/results/` are still 2025-suitability
results until the manual rerun replaces them (7.15). Anne Scharf is doing those
runs by hand.

## 2026-12-28 — Anne Scharf · The 2023 suitability set is on disk and is now the default

The set 6.2 and 6.6 were waiting for was delivered: `spillover/data/hsm_maps/2023/`,
4705 maps, the same species, the same twelve months and the same grid as the
2025 set (checked: identical file lists; `compareGeom()` TRUE on a sample of
twelve; 1/120°, EPSG:4326, −10/31.5/35/71). The values differ, the shapes do
not — over that sample the mean suitability moves by up to 24 % (*Cyanopica
cooki* February, 474 against 548) and the range masks by a few hundred cells.

**Changed:** `hsm_set <- "2023"` in `00_settings.R`, in place of `"2025"`. The
2025 set stays on disk and `--hsm-set=2025` still reads it, so the change is a
default and not a removal. `02`, `05`, `06`, `07` need no code change: each
already takes `--hsm-set=` and writes what it used into `run_settings.csv` and
into its statistics tables.

**Why it matters beyond a setting.** This is the condition 6.6 was waiting on:
suitability, abundance and the modelled date are now all 2023, so a run made
from today may be *called* a 2023 run — with the PROBA water layer (2019) and
the GHSL settlement and population layers (epoch 2020) still named beside it,
as that answer requires.

**What it costs.** Every surface, table and figure in `spillover/results/` was
computed from the 2025 maps and none of it is a 2023 run. Nothing was deleted
and nothing was relabelled; the owed three-site rerun (7.15) is now owed for
this reason as well, and until it exists the results on disk must keep being
described as 2025-suitability results.

**And a trap in the way that rerun will be done.** The output path carries the
site and the start pixel but **not the suitability set**
(`results/spread/{site}__{tag}/`, `results/community/…`), so the rerun will
overwrite the 2025 surfaces in place, and the only record of which set made a
file will be the `hsm_set` column in `run_settings.csv` and in the statistics
tables beside it. Not changed today, because the path layout is a decision of
its own and the two sets would double the results folder; noted in
`00_settings.R` beside the setting and raised as open question 6.8.

## 2026-12-28 — Anne Scharf · An external review of the day's work, and the four things it found wrong (corrections to 7.11, 7.18, and to `write_keyed`)

After the day's changes were made, and after a crash that interrupted the
three-site rerun, Anne Scharf asked for the code and the documents to be read by
reviewers that had none of the session's context. Three read in parallel: the
chain (`00_*`, 05, 06, 07, 09), the shared record, and the check and deliverable
figure scripts. Every finding below was reproduced before it was acted on; the
ones that did not survive checking are listed at the end, because a review's
misses are part of its record.

**1. `mass_kept_cum` was reporting redistribution as loss. The 60.5 % is wrong.**
`conv_day()` divides by `wsum`, so the surface handed to the next day sums to 1:
probability landing where the suitability map has no value is given back to the
reachable suitable cells — the behaviour decided for the African edge (7.14).
`mass_kept_day` nevertheless multiplied `(1 - mass_off_map - mass_no_suit)` in,
as though that mass had leaked. Reproduced on a test grid with an NA block in
reach: `mass_no_suit` 0.1166, `mass_kept_day` 0.8834, and `sum(W)` of the
returned surface exactly **1**. So "by day 5 the chain accounts for only 60.5 %
of the original probability" is not a leak — it is the share of the probability
that was **relocated at least once**, which is a real quantity under the wrong
name. The genuine loss is the 1e-12 floor, of order 1e-6.
**Changed:** `mass_kept_day` is now `(1 - mass_unreachable) * kept`;
`mass_redistributed_day` carries the moved share; 06 writes
`mass_redistributed_cum = 1 - prod(1 - d)` beside `mass_kept_cum`.

**2. `write_keyed()` deleted every other site's rows whenever a column changed.**
The merge ran only when the old and new column sets were identical; anything else
fell through to a `message()` and a whole-file overwrite. `abund_scale` was added
to `community_stats.csv` during the day, so the Haringvliet run at 20:05 erased
Doñana and Valle Averto — the table now holds one site, and
`urban_arrival_community.csv` one site and one variant. Reproduced on a copy. The
guard was stricter than the code it protected: the merge already used
`rbindlist(fill = TRUE)`. **Changed:** the merge no longer requires matching
columns; a column missing on one side becomes NA for those rows, and the column
change is announced. Only a table with no key column is still replaced.

**3. The two community surfaces are not the Fréchet bounds.** The lower one is:
`max_s q_s` is the Fréchet lower bound on a union. The upper one is not — the
Fréchet upper bound is `min(1, sum_s q_s)`, and the independence product sits
strictly inside it. Two species at q = 0.4 that are mutually exclusive give a
union of 0.8, above the product's 0.64. So "the true answer cannot be higher,
whatever the real dependence is" is false: it holds only under positive
dependence, which is argued for but not established. Found independently by two
of the three reviewers. **Decided (Anne Scharf):** keep the pair that is
computed — it is the useful one, since with 27 species `sum_s q_s` saturates at 1
over most reached cells and brackets nothing — but call it what it is, **the
comonotone lower bound and the independence estimate**, and say in the same
breath that the independence side is an assumption rather than a bound. The true
upper bound is named and its uselessness stated, rather than left out.

**4. Two numbers had no artifact behind them.** `side_check_bounds.R` wrote
`envelope_bounds_{site}.csv` with no variant in the name, so the `kernel_hsm` run
overwrote the `kernel_hsm_viremia_abund` one and only the latter survives; the
"median 0.31, 10–90 % 0.23–0.43" quoted for the kernel + habitat chain is in no
file. And "there is not one cell where the two come within 10 % of each other" is
a claim about the ratio's **maximum**, which the script never recorded — only
q10, median and q90. **Changed:** the variant is in both filenames, `ratio_max`
and `ratio_min` are in the table, and the unsupported sentences are withdrawn
until re-measured.

**What the reviewers got wrong, recorded so it is not re-raised.** One reported
that 05's tie-break draws over (pixel × week) rows rather than pixels, making
`n_tied` wrong and the draw non-uniform. It does not touch the published pixels:
`start_pixels_chosen.csv` holds only `rule == "shared week"`, and that sweep
filters to one week before drawing, so the draw is over pixels and `n_tied` is
right (Doñana 2, as 7.17 records). The defect is real only for the `per-site
week` sweep, which nothing downstream reads. Its companion point stands, though,
and is worth knowing: the per-site sweep consumes random draws **before** the
shared-week sweep, so changing `--months`, `--wet` or the set of sample areas
moves the published pixels even at the same `--seed=`. The seed alone does not
pin a published pixel; the full argument set does.

**Not yet verified, left open deliberately:** that `mass_kept_cum` compounds the
read-out step's survival rather than the roost chain's; the measurement of
floating-point cancellation in `1 - prod(1 - q)`; and how often 07 silently drops
a species whose chain fails. Each is plausible and none was reproduced here.

---

## 2026-12-28 — Anne Scharf · The settled questions move to a file of their own

`spillover/docs/open_questions.md` had 58 numbered rows and **41 of them were
answered** — section 0 and every ✅ — so two thirds of the file was history and
the 17 rows that still need work were buried in it. Anne Scharf asked for the
answered ones to be moved out.

They are now in **`spillover/docs/answered_questions.md`**, whole: every row
keeps its number, its full question text and its measurements, and nothing was
shortened. Checked after the move: 17 + 41 = 58, no number in both files, no
number lost.

**What this changes about the rules, and it is a real change.**
`collaboration/working_together.md` said an answered row "STAYS" in
`open_questions.md` and "never move or delete a row". The first half is now
wrong and has been rewritten: an answer **moves** the row. The second half
stands — nothing is deleted or shortened, a number lives in exactly one of the
two files, and if it is not in one it is in the other.
`collaboration/README.md`, `spillover/README.md` and the two files' own headers
say the same.

**One thing the split could have lost, and does not.** Several answered rows
left a *residue* — a smaller question that outlived the one it came from: who
reconciles the two abundance deliveries (4.2), whether the viraemia table
supersedes the older competence table (4.3), the missing livestock layer (5.2),
the 13 hand-curated name entries (6.1), naming the town patches (7.12). Those
would have left the open file with their rows. `open_questions.md` now ends with
a **Loose ends** table that lists them and points back, so closing a row cannot
quietly close its remainder.

---

## 2026-12-28 — Anne Scharf · Twenty-eight open questions answered in one session, and what changed in the code

Anne Scharf worked through the whole of `spillover/docs/open_questions.md` and
answered every row that was waiting on a person. The entries below record each
decision separately, newest first within the day. A single-question briefing was
written for collaborators on the one decision that still needs outside input —
[`../spillover/docs/question_species_dependence.md`](../spillover/docs/question_species_dependence.md),
on open question 7.18. A whole-session version of this entry was drafted the
same day and **deleted on request**: this log is the record, and one more
retelling of it was not wanted.

**Five of them change numbers on disk**: the roost-fidelity mixing (7.13), the
town patches (7.12), the urban percentages (7.21), the new envelope rasters
(7.18) and the mass-loss columns (7.11 / 7.14). Everything in `results/` written
before 2026-12-28 was made with the old roost mixing and is **not** comparable
with anything written after it. A full rerun of 06 and 07 at all three sites is
owed.

---

## 2026-12-28 — Anne Scharf · Roost fidelity is mixed into a NORMALISED kernel (open question 7.13)

Four options were put; Anne Scharf took the first. `kernel_matrix()` now
renormalises the moving part to 1 **before** mixing in the roost point mass, so
the realised roost fidelity equals the fitted `stay_share` exactly.

**Why.** The fitted kernel has its heavy tail cut, so it holds slightly less than
its full mass. The point mass was being added at full weight to that
short-weight kernel and the whole thing rescaled, which handed the truncated
tail to the roost and pushed realised fidelity above the fitted value:
`stay / (stay + (1-stay)·sum(mass))`. The cut tail is 1.70 % for *Larus
michahellis*, 0.86 % for *Ciconia nigra*, 0.02 % for *Turdus merula*; on a
synthetic half-Cauchy with 13 % of mass cut a fitted 0.400 came out as 0.529.
The truncated tail is now redistributed among the birds that **moved**.

**What it changed.** `00_kernel_functions.R`, `kernel_matrix()`. Verified:
`sum(K)` is now exactly 1 for any `stay > 0`, and the centre cell holds exactly
`stay` plus the genuine moving mass that lands back home. The three rejected
options — mix before the cut, keep the old behaviour and argue it, do not
truncate at all — are recorded here as rejected, not as untried.

---

## 2026-12-28 — Anne Scharf · A tie between start pixels is broken AT RANDOM (open question 7.17)

`05_start_pixels.R` used to fall through, after the species count and the water
share, to the **lowest cell number** — a property of the grid, not of the place.
Anne Scharf decided the remaining tie is drawn at random, from `--seed=`
(default 1) so a run is still reproducible.

**What it showed, and it corrects the record.** 7.17 said the tie bit at
Haringvliet. It does not: the Haringvliet tie is between *weeks*, and at the
pixel level `n_tied` is 1 there and at Valle Averto. **The pixel tie is at
Doñana**, between two adjacent cells. With the default seed the chosen pixels
are **unchanged** — Haringvliet 4.095833, 51.804167 · Valle Averto 12.137500,
45.270833 · Doñana −6.220833, 36.904167 — so nothing downstream is invalidated.
With `--seed=7` Doñana moves about 2 km, to −6.237500, 36.895833.

**What it changed.** `05_start_pixels.R`: `pick()` draws with `sample.int()`,
`set.seed(tie_seed)` is called once before both sweeps, and
`start_pixels_chosen.csv` gains `n_tied` and `tie_seed`, so a tie can never
again pass unnoticed (`lost = own − shared` is 0 in a tie and says nothing).

---

## 2026-12-28 — Anne Scharf · The probability that leaks out of the chain is compounded and reported (open question 7.11)

Each day's surface is renormalised to 1, so every day's loss is invisible in the
next day's numbers and nobody had ever been shown the total. `conv_day()` now
returns the day's survival and 06 compounds it across the chain as
`mass_kept_cum`.

**What it showed, measured the same day on *Ciconia nigra* at Doñana,
kernel + habitat.** About **11 % of the probability is lost per day**, and by
day 5 the chain still accounts for only **60.5 %** of the original. The leak is
almost entirely `mass_no_suit` (8–11 % a day: sea, or outside the species' range
mask, inside the modelled area). `mass_off_map` is 0.27 % a day, the numerical
floor is 1e−8, and `mass_unreachable` is exactly 0. The row's one previous
measurement — "1.23 % of day 5 lies outside the settlement layer" — was a
different and much smaller quantity.

**What it changed.** `00_kernel_functions.R` (`conv_day()` and
`conv_day_kernel()` both return `mass_off_map`, `mass_no_suit`,
`mass_kept_day`); `06_species_spread.R` writes those plus `mass_kept_cum` into
`spread_stats.csv`. The suitability multiplication itself is deliberately **not**
counted as a leak: it shrinks every cell because suitability is below 1, which
is a re-weighting, not probability leaving.

> **Corrected the same day, 2026-12-28, by the external review at the top of
> this file.** The measurement above is wrong: `mass_off_map` and
> `mass_no_suit` are redistributed, not lost, so the 11 % a day and the 60.5 %
> by day 5 are the share of probability **relocated**, not leaked. The real
> loss is the 1e-12 floor. The formula and the column names were fixed; the
> numbers here stand only as the redistributed share, and are quoted under the
> new name `mass_redistributed_cum`.

---

## 2026-12-28 — Anne Scharf · Europe is the scope and Africa is out of it, but the edge loss is now measured (open question 7.14)

Suitability outside the maps' extent is treated as 0 and the day renormalised
over what is left, so a bird reaching the edge is pushed back inland. Anne
Scharf confirmed that is intended for the sea. The assistant pointed out that
the same line catches the **southern map edge at latitude 35 N, which is
Morocco, not sea** — Doñana sits 36.90 N, about 210 km from it, and a 458 km
tail reaches it on day 1, in late August, heading south. Anne Scharf decided:
**we model Europe, Africa is out of scope.** The birds are still pushed back
inland; the size of it is now reported.

**What it changed.** `conv_day()` splits the previously invisible loss into
`mass_off_map` (beyond the maps' extent) and `mass_no_suit` (inside it, but no
value: sea or out of range). At Doñana the off-map share is 0.27 % a day.

> **One line added 2026-12-28, same day.** The decision stands unchanged; only
> the word for it was wrong elsewhere. Both shares are **redistributed** — the
> day's surface still sums to 1 — so neither is a loss, and they are now
> summed into `mass_redistributed_day`. See the external-review entry at the
> top of this file.

---

## 2026-12-28 — Anne Scharf · The community map is reported as a BRACKET, not one number (open questions 7.18 and 4.9)

Four options were put; Anne Scharf took the third: report both Fréchet bounds.
The community arrival probability `1 − ∏(1 − q_s)` assumes the species are
independent, which they are not — they share the start pixel, the suitability
map that steers every step, and the day's weather — so it is an **upper** bound.
The envelope `max_s q_s` is the **lower** bound. The truth is between them.

**Why this stopped being a footnote.** The row claimed the product was "tight
while the q_s are small, which on the runs so far they are". They are not: the
mapped variants peak at 0.75 (`kernel_hsm_viremia`) and 1.0
(`kernel_hsm_viremia_abund`) at Doñana. Measured over all reached cells on the
kernel + habitat chain, **the lower bound is 0.31 of the upper** (10–90 %
0.23–0.43) on every day, and in **no cell** do the two come within 10 % of each
other. On a log colour scale the two maps look alike, which is exactly why the
number has to be reported rather than left to the picture. The check figure is
`spillover/results/checks/envelope_bounds/`.

**This also answers 4.9** ("is the envelope map useful or confusing?"): it is
useful, as the lower bound, and it was previously unusable for that — it was
written for the `kernel` and `hsm` chains only, and on the per-species share
scale rather than the q scale, so comparing it with a prob surface gave
nonsense (`envelope_hsm_day3` sums to 4.125, `kernel_hsm_day3` to 1).

**What it changed.** `07_community_spread.R`: a per-variant `env_q`
accumulator, a shared `one_minus_surv()` so the envelope term and the survival
factor can never drift apart, `envelope_{variant}_prob_day{d}.tif` written
beside each prob surface on the same grid and scale, and
`prob_envelope_max`, `bound_ratio_q10`, `bound_ratio_median`,
`bound_ratio_q90` in `community_stats.csv`. The old unweighted `envelope_*`
rasters are kept unchanged.

> **Corrected the same day, 2026-12-28, by the external review at the top of
> this file.** The decision — report a bracket, not one number — stands, and so
> does every surface and column it produced. Two statements above are wrong.
> (a) **"Fréchet bounds" is the wrong name.** `max_s q_s` is the Fréchet lower
> bound; the independence product is **not** the upper one (that is
> `min(1, sum_s q_s)`) but an estimate that only bounds the truth from above if
> the species are positively dependent. The pair is now called **the comonotone
> lower bound and the independence estimate**. (b) **"the lower bound is 0.31 of
> the upper … in no cell within 10 %"** has no artifact behind it: the 0.31 was
> measured on the kernel + habitat chain, whose CSV was overwritten by the
> abundance-chain run of the same filename, and the "within 10 %" is a claim
> about the ratio's maximum, which was never recorded. The figure that does
> survive is **0.445–0.465 on the `kernel_hsm_viremia_abund` chain at Doñana**,
> days 2–4. The 0.31 is withdrawn until re-measured.

---

## 2026-12-28 — Anne Scharf · Variant 5 keeps the power form, and gets a sensitivity knob (open question 7.19)

Four options were put; Anne Scharf took the first: keep `(1 − q_s)^A(s)`, state
the caveat loudly, and add a sensitivity run. `A(s)` is a relative index, not a
head count, so the exponent has no units and the variant's absolute level is not
calibrated — only the ordering of species is.

**What it changed.** `07_community_spread.R` gains `--abund-scale=` (default 1),
which multiplies every `A(s)`; running 0.5, 1 and 2 shows how far the level
moves for a factor of four in assumed density. Recorded in `run_settings.csv`
and in every row of `community_stats.csv`. Calibrating it properly needs birds
per km², which the delivery does not give.

---

## 2026-12-28 — Anne Scharf · The urban percentages are measured on the surface the map colours (open question 7.21)

Three options were put; Anne Scharf took the first. 09 drew the arrival
probability and reported, in the same panel's title, a share of the **absolute**
surface (expected infectious birds). Both were labelled, but two quantities in
one panel is a trap and nobody had chosen the combination.

**What it changed.** `09_urban_arrival_community.R` measures the shares on the
probability surface; the absolute ones are kept beside them with an `_abs`
suffix, and a new `measured_on` column says which surface the headline numbers
came from. A folder with no prob surface falls back to the absolute one rather
than losing the row. 08 needs no change: there the two surfaces differ by the
constant `I(s)`, which a share cancels.

---

## 2026-12-28 — Anne Scharf · A "town" is an urban centre, not a conurbation (open question 7.12)

The assistant's proposal was taken. Town patches are now built on **urban
centres alone** (GHS-SMOD class 1 after our reclassification), not on urban +
suburban together.

**Why.** Rural was already excluded because including it merges every town in
the window into one patch; suburban does the same at a larger scale. The top
patch at Haringvliet came out as the **whole Randstad**, 5.3 million people in a
single table row, and at Valle Averto as the Venice–Padova belt. Patching on
urban centres separates Rotterdam from The Hague from Amsterdam.

**What it changed.** `00_urban_functions.R`, `urban_context()`. The zone shares
never used the patches and are unchanged; so is the outline drawn on the maps,
which is still urban + suburban. Naming the patches was left open — it needs a
settlement-names layer we do not hold.

---

## 2026-12-28 — Anne Scharf · "Reached" means 0.1 %, with 1 % as the stricter line (open question 5.5)

The assistant's recommendation was taken. The model gives a continuous
probability and a sentence like "the virus reached the Randstad on day 3" needs
a cut-off, which is ours.

**Why this one.** The choice is nearly forced by the runs: across everything on
disk, **only 0.1 % is ever crossed** at Doñana and Valle Averto. Haringvliet
also crosses 1 % on every day and 5 % exactly once (day 5, `kernel_hsm`). **10 %
is never reached anywhere.** 5 % and 10 % stay in the tables precisely as the
evidence that they are not reached. The four levels themselves remain ours
(open question 7.8).

---

## 2026-12-28 — Anne Scharf · Population-weighted exposure becomes a figure (open question 5.2)

`exposure = Σ P(cell) × people(cell)` was already computed and appeared in no
figure. Anne Scharf asked for the figure. It turns "it reached 300 km²" into
"it reached 1.2 million people", and it reorders the sites: a small probability
over the Randstad outweighs a large one over empty marsh.

The livestock half of the row stays open — there is no horse or poultry layer,
and for WNV those are arguably the exposure that matters.

---

## 2026-12-28 — Anne Scharf · The grid stays lat/lon; sites are compared by area, never by cell count (open question 6.4)

The assistant's recommendation was taken. A cell is 0.93 km north–south
everywhere but 0.74 km east–west at Doñana (36.9 N) and 0.57 km at Haringvliet
(51.8 N) — areas of 0.687 km² and 0.532 km², a **23 % difference**.

Distances and the kernels are unaffected: each run builds its own kernel matrix
at its own latitude. The areas in the town tables are already computed with
`cellSize()` and are right. What is not comparable between sites is anything
counted in **cells**, so cross-site statements use areas and people.

---

## 2026-12-28 — Anne Scharf · Every variant is flown for the community's five days (open question 7.16)

In the two unweighted variants there is no weight to switch a species off when
it stops being infectious, so a bird whose window closed on day 2 still
contributes to day 5. Anne Scharf first proposed running those two for a full
six days — "without viraemia we know nothing about the duration" — and then
settled on **five**: all variants run the same days, so the panels line up and
the variants differ only in what they are weighted by.

**No code change.** The run length is derived (the longest viraemic window among
the species that survive the tail cap, under the provider's cap of 6) and comes
out as 5 at all three sites today. It is left derived rather than pinned, so a
future site with a longer-window species would give 6.

---

## 2026-12-28 — Anne Scharf · The figures get a cumulative row, and whether it stays is decided later (open question 7.20)

A per-day map fades as a species stops being infectious and reads as the virus
retreating: *Ciconia nigra*'s window ends at 4.07 d, and its day-5 panel peaks
at 6.2e−5 against day 4's 1.6e−3. That is the epidemiology ending, not the virus
retreating, and it is the price of a quantity that needs no
independence-across-days assumption (3.15, confirmed twice).

Anne Scharf asked for the cumulative row to be **added to the figures** so both
readings are visible, and for the decision on keeping it to be taken after
seeing it. 06's cumulative rasters already exist.

---

## 2026-12-28 — Anne Scharf · The roost moves like a daytime excursion, and that stays (open question 7.1)

Three options were put; Anne Scharf took the first: leave it as it is and state
the bias. A relocating roost is drawn from the fitted **daytime excursion**
kernel, because that is what was fitted.

**What it costs, measured the same day.** It is not a data problem: 04 measures
real roost-to-roost displacement from a median of **2123 day-pairs per species**
(368 000 for *Milvus milvus*). The two distributions differ most in the middle
(*Larus fuscus*: median step 15.8 km, median roost displacement 0.60 km), but
that gap is mostly the roost not moving at all, which `stay_share` already
handles. In the upper tail they are close: across all 191 species the median
ratio `roost_q90 / step_q90` is **0.81**, so the excursion kernel is about 20 %
too wide for a roost move. Fitting kernels to the roost displacements directly
was offered and not taken.

---

## 2026-12-28 — Anne Scharf · One roost-fidelity threshold of 500 m for all 191 species (open question 7.2)

"Given that the 0.5 km fits, it is ok to use it for everybody in this pipeline."
The value was calibrated by a sweep on 2026-12-22; the *rule* — a fixed distance,
the same for a blackbird and a griffon vulture — is what nobody had chosen, and
is now chosen. A bird alternating between two roosts 2 km apart still scores
zero fidelity, and a species whose whole home range is 300 m still scores near
one. Scaling the threshold to each species' own step distribution was offered
and not taken.

---

## 2026-12-28 — Anne Scharf · The start-pixel wetness rule is settled (open question 7.7b, CLOSED)

A cell may be the start pixel if at least 10 % of it is PROBA surface water and
its centre lies inside the sample polygon. Both numbers are the assistant's, and
the rule was measured insensitive: with `--wet=0` the winning pixels do not
change, because ties break on water share anyway. Anne Scharf closed it.

---

## 2026-12-28 — Anne Scharf · The bird starts at the exact centre of the start pixel (open question 3.8)

"Yes, the bird starts in the exact center of the pixel, that is fine, let's keep
it simple." Sub-sampling the start uniformly within the pixel was offered and
not taken. It overstates how much probability stays put on day 1 — mallard 0.27
against 0.21, about 25 % too high; 0.894 for *Tetrax tetrax*, 0.983 for *Columba
livia* — and with a single start pixel the whole result grows out of that one
cell. Stated as a known bias.

---

## 2026-12-28 — Anne Scharf · No directional persistence; the envelope stays circular (open question 3.1)

"Let's keep it simple for now and not include direction. Anyway the species are
recorded in one place and the kernel is applied to another, so the direction
does not make much sense." Turning angles are computable for all 191 species
from the roost coordinates in `3_active_moves_cleaned.csv` and will not be.

---

## 2026-12-28 — Anne Scharf · Birds may return to the detection pixel (open question 3.5)

Yes, and only implicitly, through suitability. No explicit site-fidelity term
pulls them back.

---

## 2026-12-28 — Anne Scharf · Suitability is taken from the outbreak month (open question 3.6)

"Suitability of the outbreak month is fine for now, let's keep it simple." A run
is five days, so the difference is immaterial today. Noted as something to
revisit if run lengths grow.

---

## 2026-12-28 — Anne Scharf · The chain runs to the last day anything is propagated (open question 3.13)

The assumption the code already made is confirmed correct: the maximum over
species, with trailing empty days written as zero surfaces. No species is
infectious on day 1 (shortest latent period among the 150 flown species: 1.72 d,
*Circus aeruginosus*) and none past day 5 (longest window 4.23 d, *Mareca
penelope*).

---

## 2026-12-28 — Anne Scharf · Nocturnal species: check whether any is at our pixels (open question 3.14)

Already decided on 2026-12-23 that they should be inverted and that we cannot do
it — the anchor is computed upstream in the delivered table and no per-species
diurnality source exists in `spillover/`. Anne Scharf added the task that
**remains open**: check whether any species at the three sample pixels is
nocturnal, so the size of the problem is known rather than assumed.

---

## 2026-12-28 — Anne Scharf · "Present" is decided by the four-way filter, and a blank map removes a species anyway (open question 4.1)

"Ideally both, but in the end, if the HSM is blank it will get removed anyway,
so it does not really matter if there is abundance in there." The pixel-level
four-way filter (4.12) is therefore the operative rule, and suitability is the
binding one of the two.

---

## 2026-12-28 — Anne Scharf · Abundance is read from the eBird cell that overlaps the pixel (open question 7.4b)

"For now just use the abundance value that overlaps with the pixel." The layers
are 3 km and the pixel is 1 km, so one eBird cell stands in for the 1 km patch.
Averaging over an n-km neighbourhood is noted as a possible improvement and not
done.

---

## 2026-12-28 — Anne Scharf · The eBird layers are Status & Trends relative abundance, and are read as comparable between species (open question 4.2)

Settled **from the data itself**, without asking the provider, after Anne Scharf
asked whether that was possible:

- the rasters are not normalised per species — the mean over occupied cells is
  0.089 for *Ciconia nigra*, 3.75 for *Chroicocephalus ridibundus*, 16.2 for
  *Sturnus vulgaris*, 42.2 for *Phoenicopterus roseus*;
- the "yearly" file is simply the mean of the 52 weekly ones (*Ciconia nigra*
  over Iberia: 0.06076 against 0.06019, correlation 0.997), so "index" in the
  folder names is not a transformation — the weekly values are the product;
- `abundance_median_3km` is the literal download pattern of the `ebirdst`
  package, and our prevalence delivery's file names carry it.

The `ebirdst` manual defines the quantity: "All estimates are the median
expected value for a standard 2 km, 1 hour eBird Traveling Count by an expert
eBird observer at the optimal time of day and for optimal weather conditions to
observe the given species." So it is on a common scale across species, and
summing and comparing is legitimate.

**The caveat that goes with it.** The scale is *expected count seen on a
standardised checklist*, not birds per km². The standardisation covers effort,
time of day and weather; it does **not** correct for intrinsic detectability. A
flamingo on an open lagoon is counted, a little bittern in reeds is not — so the
index over-weights conspicuous flocking birds, and the species dominating
Doñana's day 3 at 67.9 % is *Phoenicopterus roseus*, the most conspicuous bird
in that community.

**What stays open:** 05 reads two deliveries (Competence first, Prevalence as
fallback) and they disagree for species in both — *Acrocephalus scirpaceus* has
mean 0.0234 in one and 0.0130 in the other, across 385 shared species. One
question for the provider, no longer blocking.

---

## 2026-12-28 — Anne Scharf · The viraemia delivery is the single competence source (open question 4.3)

"This table `WNV_uncalibrated_T6_dispersal_parameters.xlsx` is the one to use."
`All_Species_Merged.xlsx` is read by nothing and stays that way.

**Why it had to be said out loud.** The two tables do not agree. Of the 932
species in both, the old table gives **786 a competence of exactly zero** and
flags 142 as competent; the new one gives every species a continuous probability
of exceeding the threshold, with a median of **0.40** among those the old table
calls non-competent (against 0.53 for the competent ones). For the communities
we fly, the old table would call **24 of 26 species non-competent at Doñana, 18
of 19 at Haringvliet, 23 of 24 at Valle Averto** — only *Phoenicopterus roseus*
and *Circus aeruginosus* survive it. Where both are non-zero they agree at the
top (the ten highest under the new table are all flagged competent under the
old) but the rank correlation is weak, Spearman 0.43.

The curves remain **imputed and uncalibrated**: the ordering of species is
usable, the absolute level is not.

---

## 2026-12-28 — Anne Scharf · `sample_areas.gpkg` was drawn by hand in QGIS (open question 1.7, provenance closed)

"I drew the polygons on QGIS." The reopened half of 1.7 — who drew the three
polygons, from what, and why these three wetlands — is answered: by Anne Scharf,
in QGIS. The coordinates and the week were never in doubt.

---

## 2026-12-28 — Anne Scharf · 3.15 will not be reopened (open question 3.16)

The per-day reading stands and the cumulative layer is not promoted to the
model's answer. 3.16 — that the cumulative layer treats the days as independent
— therefore stays a caveat on a layer nothing reads, and is the reason the
cumulative reading was rejected a second time. 06 still writes the rasters, and
they now get a figure row for inspection (7.20).

---

## 2026-12-28 — Anne Scharf · The 2023 suitability set is being computed, and the run may be called a 2023 run (open questions 6.2 and 6.6)

The HSM set for 2023 is in computation and will be used, matching the abundance
epoch. With suitability, abundance and the modelled date all 2023, what remains
off-year is the **PROBA surface water (2019)** — which only decides which cells
are *eligible* to be the start pixel and never enters a surface — and the
**GHSL settlement and population layers (epoch 2020)**. With those two stated,
"a 2023 run" is honest.

---

## 2026-12-28 — Anne Scharf · The 500 km tail cap is for local work only; the final run is uncapped, on an HPC (open questions 7.10 and 6.7)

"Max tail cap is done for local calculations, the final calculation will be done
without the cap." And: "The script can be run on HPC once the script is really
final. The script should be done in a way that the heavy calcs are done on the
HPC and then plotting can be done locally, as it will require several changes
probably."

This settles the *intent* of 7.10 — a default community figure is of residents
and short-distance movers, with every long-distance migrant dropped (15 of 42 at
Doñana, 16 of 43 at Valle Averto, 18 of 38 at Haringvliet, all 49 drops the tail
cap and nothing else) — and makes it a **temporary** state rather than a
modelling choice. It does not settle 6.7, which asks what hardware exists: that
is still unanswered, and the `redraw` switch already added to 06–09 is the first
half of the compute/plot split the instruction asks for.

---

## 2026-12-28 — Anne Scharf · A full three-site run is still owed (open question 7.15)

"A full run is still to be done." With five number-changing code changes landing
today, this is now a requirement rather than a tidy-up: nothing in `results/`
written before 2026-12-28 is comparable with anything written after it.

---

## 2026-12-28 — Anne Scharf · 08 and 09 are run for every variant, so the build-up reaches the urban number too

Until now 08 and 09 measured the **fullest chain only** (decision of 2026-12-27):
one variant per run, because the other four are mostly the same picture at
another level. That is true of 06's single-species surfaces and **not** true of
a community: the weight there is per species, so each variant is a different
mixture of the same birds and its urban share is a different number.

Anne Scharf asked for the whole progression to be visible in D5.6, so
`09_urban_arrival_community.R` was run once for each of the five variants and
`08_urban_arrival_species.R` for four, at all three sites. `write_keyed()` means
the rows accumulate: `urban_arrival_community.csv` and
`urban_arrival_species.csv` now hold every variant, and nothing was overwritten.
The runs ended with the head variant so the figures on disk are still the
fullest chain's.

**What it showed, and why it was worth the compute.** The share of the community
surface on urban cells is governed first by the *site* — 2.7-5.6 % at
Haringvliet, 0.8-1.2 % at Valle Averto, 0.04-0.5 % at Donana — and only then by
what the model adds. Within a site: habitat **raises** the urban share at
Haringvliet (2.69 -> 3.17 % on day 1) and lowers it at the other two; viraemia
turns a share that rises smoothly with the day into one that peaks on day 3-4
and collapses as the community empties out; abundance changes it by a factor of
two **in both directions** (day 3: 3.83 -> 5.61 % at Haringvliet, 0.195 ->
0.106 % at Donana). Open question 5.6 — does habitat weighting suppress urban
arrival by construction — is now answered for these three sites: **not
uniformly**, and the sign depends on whether the community holds a bridge
species. Measured per species on day 3, habitat cuts *Ciconia nigra*'s urban
share to 0.23 (Donana) and 0.28 (Valle Averto) of its kernel-only value, and
raises *Larus fuscus*'s by a third and *Sturnus vulgaris*'s by a fifth to a half
at two sites of three.

---

## 2026-12-28 — Anne Scharf · A deliverable figure script, in `scripts/deliverable/` and not in `scripts/overleaf/`

D5.6 needs the build-up drawn the way a reader meets it — the three sites side
by side, one row per variant — and the pipeline's own figures are diagnostic:
six rows, five lines of settings in the subtitle, each read on its own. Rather
than make 06-09 draw two kinds of figure, a separate script redraws from the
rasters and tables already on disk:
`spillover/scripts/deliverable/fig_spillover_buildup.R`. It computes nothing and
writes no table, so it cannot disagree with the pipeline about a number; where
it needs the epidemiological weight it calls the same `epi_weights()`.

Two choices inside it, both the opposite of what the pipeline does, and both
because the figures land in LaTeX: **no figure carries its own title** (the
caption says what it is), and **the panels of one column share a window** — the
box holding 99 % of that column's kernel-only surface — so that the narrowing
habitat causes is visible rather than hidden by re-zooming each panel.

**The folder name is a git decision, not a taste one.** It was written as
`scripts/overleaf/` first, to match `hsm/scripts/overleaf/`. `.gitignore` holds a
bare `overleaf` rule, which matches a directory of that name at any depth, so
the script was invisible to git and could never have been committed — the
repository is the shared record, and a script that cannot enter it is lost work.
Renamed rather than narrowing the rule to `/overleaf`, because the rule is there
to keep the Overleaf *copy* out and narrowing it would need checking against
every other `overleaf` folder in the tree. `hsm/scripts/overleaf/` keeps its
name: all of `hsm/` is outside this repository's record anyway.

---

## 2026-12-28 — Anne Scharf · The colour bar says "probability of the virus arriving", and 09 regains the per-day species bars

**The wording.** The bars read "chance an infectious bird is in this 1 km cell",
which is what the quantity literally is; Anne Scharf asked for the sentence the
aim itself uses, **"probability of the virus arriving in this 1 km cell"**. Same
number, better name. Changed in ONE place, `prob_fill_name()` in
`00_kernel_functions.R`, so 06, 07, 08, 09 and the side check all follow.

Two things kept deliberately. The variants that carry **no viraemic weight** —
06 rows 1-2, 07 rows 1-2, 08's non-viraemic variant — still say "the bird
being" / "a bird of this community being", because nothing in them is about
infection and calling them the virus would be the one wrong thing this label
could do. And "arriving" means arriving **on that day**: the surfaces are
per-day, not cumulative (3.15, decided twice), and the day is in every panel
title. Putting it on the bar as well is one word, left undone.

**The per-day bars.** Asked for as "the bar plot created in the archive/10_urban
...", then narrowed by "a bar plot was created for each day". It is not in
`10_urban_arrival.R`, which has exactly one bar chart (the built-up patches of
one day, and 09 has drawn that since the rebuild). It is in
`archive/scripts/09_community_surface.R`: **"Which species carries the virus how
far?"** — stacked bars of each species' share of the day's community surface per
distance band, one facet per day. It was lost when that script was split into
today's 07 and 09.

It is back as 09's bottom row, from `community_contribution.csv`, which **07 has
been writing all along** — so nothing had to be recomputed, and `09 redraw`
produced it. The top 8 species by mass are coloured and named; the rest are one
grey block labelled with their count (at Haringvliet, "other species (12)",
which with the 8 named is the site's 20). The distance bands are ordered by
their leading number rather than alphabetically, or "10-50 km" would sort before
"1-10 km"; taking the order from the labels rather than repeating 07's
`band_lab` means the two cannot drift apart.

---

## 2026-12-28 — Anne Scharf · `redraw` in all four of 06–09, so a plotting change costs no recomputation

**Asked for**: "split it in a way that only the plots can be run again when only
some plot specific code has been changed". 06 already had `redraw`; 07, 08 and
09 now take the same word, and it means the same thing in all four — the figures
again from the rasters and tables on disk, computing and measuring nothing, and
writing no table. Not writing is part of it: on a redraw the tables on disk
**are** the measurement, and rewriting them from themselves could only lose
something.

**What it is worth, measured rather than assumed.** 07 at Doñana: 25 minutes of
convolution against **74 seconds**, and the redrawn figure was compared
byte-for-byte with the full run's and is identical. 09: ~32 s a site against
13 s. 08: 19 s against 17 s.

**So 08 and 09 gain almost nothing, and that is worth recording.** Measuring was
never their cost — ggplot rendering five large rasters is, and a redraw still
has to do that. The switch there buys certainty, not speed. The lever for
making those two faster to iterate on is the drawing itself, or the `--sites=`
and `--species=` filters they already have.

**The outline cache.** The one piece of drawing furniture that would otherwise
force a full settlement context is the town outline, so 08 and 09 write it to
`cache/{case}_outline_{epoch}.gpkg` on a full run and read it on a redraw. A
redraw then opens no GHSL layer at all. The GHSL epoch is in the file name, so a
cache written for another epoch simply misses; a miss builds that one context
and says so rather than drawing a map with no towns on it.

---

## 2026-12-28 — Anne Scharf · The per-species contribution curves come back, and 08 and 09 get a folder each

**The curves.** `archive/scripts/10_urban_arrival.R` drew one line per species of
the share of that species' surface sitting over a town, with the community line
on top, the highest few coloured and named and the rest in grey. The rebuild
split that script into 08 and 09 and the per-species lines were lost with it.
They are back, as the bottom row of 09's figure.

**Where the measurement had to happen, and why it is not in 09.** 09 cannot do
it: 07 frees each species' day surfaces as soon as they are added into the sums,
and `--keep-species` writes them all out at the cost its own header names —
several gigabytes of rasters. So **07** takes the measurement, with 08's and
09's own helpers (it now sources `00_urban_functions.R`), while the surface is
in memory, and writes one small table, `community_species_urban.csv`: a row per
site, species and day, with the settlement shares and both weights. 09 reads it
and draws it. The GHSL logic stays in one file; only the measuring point moved.

**One settlement context per site, not one per species.** `urban_context()`
crops the GHSL layers and builds a distance-to-built-up surface, far too costly
to repeat 27 × 5 times. The window is the start pixel plus the tail cap, which
is exactly the box the drop rule already guarantees every species fits inside;
a species that somehow reached past it would be reported by `urban_row()`'s
`mass_outside_window` rather than quietly mis-measured.

**What the curve means.** Each species is measured on **its own** surface, so
`share_urban` is "of this bird's probability, how much is over a town" and does
not change when the run holds more or fewer species. The ranking that picks the
coloured species is each species' **own maximum over the days**, never the last
day: a species whose viraemic window closed early is absent from the last day
altogether, and ranking there picks the longest-lived species instead of the one
that got closest to a town — the mistake the archived script had recorded
against itself.

**The folders.** 08 and 09 both wrote into `results/urban_arrival/`, so a
species figure and a community figure sat side by side under names differing
only by a suffix, and six tables from two scripts interleaved in one listing.
They now have `results/urban_arrival_species/` and
`results/urban_arrival_community/`. The existing outputs were moved, not
rewritten.

---

## 2026-12-28 — Anne Scharf · The maps of 06–09 colour a probability, and the intensity `I` is left out of it

**The question.** "In script 6, 7, 8, 9 the colour scale of the maps should
represent the probability of a virus arriving at a pixel. Is that not possible?"
It was only partly possible as the scripts stood: 06 rows 1–2 and 08's
non-viraemic variant already coloured a probability, but 06 rows 3–5 and 08's
viraemic variant coloured expected infectious bird-days, and 07 and 09 coloured
a *share of that day's community*. Three quantities on bars that all read
"1 in N".

**What was chosen, and what was rejected.** Two readings were offered and drawn
side by side for *Ciconia nigra* at Doñana before deciding
(`spillover/results/checks/option1_vs_option2/`, kept):

- *cumulative* — `1 − ∏_d (1 − q_d)`, the chance the cell has been reached by
  day *d*. Only ever grows. **Rejected**: it needs the days to be independent,
  and they are not — one bird, one trajectory — so it is an upper bound.
- *per day* — the chance an infectious bird is in the cell **on** day *d*.
  **Chosen.** It assumes nothing beyond the convolution itself. Its known cost
  is that a row can fade: the stork's window ends at 4.07 d, so its day-5 panel
  is fainter than its day-2 one (per-day maximum 6.2e−5 against 8.7e−4, and
  5 961 cells above 1 in 1M against 30 632 on day 4). That is the epidemiology
  ending, not the virus retreating, and the figures must not be read as the
  latter.

**The intensity `I` is not in a presence probability.** `W(s,d) = P(s)·I(s)·f(s,d)`
cannot be made into one: `I = AUC excess / D` is a mean excess viraemia, a viral
load, so neither `p·W` nor `1 − exp(−p·W)` is a chance of anything — the second
exponentiates a quantity that is not a count. Dropping `I` gives

    q(x,d) = p_d(x) · P(s) · f(s,d) = Pr(the bird is in cell x on day d AND is infectious that day)

which is **exact** — two facts about one bird, no Poisson step — and lies in
[0, 1]. For the community, `1 − ∏_s (1 − q_s)` is exact too, given only that the
species are independent of one another. `I` runs 0.62–1.39 over the 150 species
flown (median 1.01), so the maps barely move; what changes is that they are now
a quantity that can be named.

**Nothing was deleted.** The bird-days surfaces are still built and still
written — `{variant}_reach_day{d}.tif` in 06, `{variant}_abs_day{d}.tif` in 07 —
and they are where `I` belongs, in a force-of-infection reading. The new
`{variant}_prob_day{d}.tif` sits beside them and is what the figures colour.
`epi_weights()` now returns both weights, `weight` and `weight_prob`, and both
are defined in `00_settings.R` only.

**What changed.** 06 writes a prob raster per viraemic variant per day and draws
it; its bar carries one unit instead of two ("the bird" in rows 1–2, "an
infectious bird" in rows 3–5) and its panel titles name `P × f` rather than `W`.
07 carries a second accumulator, `mult_into()`, holding `∏_s (1 − q_s)`; it is
the one place an absent species extends the grid with **ones**, since a species
that never reaches a cell leaves the survival there untouched. 08 measures and
draws the prob rasters — its zone shares are unchanged, because the two surfaces
differ by the constant `I(s)` and a share cancels it. 09 draws the prob surface
while its zone statistics stay on the absolute one, as its header prescribes;
the panel titles and the bar now say which is which. `spread_stats.csv` gains
`epi_weight_prob`, `community_stats.csv` gains `prob_max`.

**The one uncalibrated corner.** Variant 5 weights each species by `A(s)`, an
eBird *relative* abundance index. The product form treats it as a head count,
`(1 − q_s)^A(s)`, so variant 5's absolute level is not calibrated — the same
caveat the variant already carried, and it is on the figure.

---

## 2026-12-28 — Anne Scharf · An external review of every markdown file, and a bug it uncovered in `write_keyed()`

Three independent reviewers were run over the written record: one on
`spillover/docs/open_questions.md` row by row against the code, one on
`collaboration/` plus the top-level README and CLAUDE.md, one on the spillover
documents. What they found, and what changed the same day.

**A real bug, found by a documentation claim.** The log said both vintages and
the date are "written into every row of `spread_stats.csv`". They were not:
`write_keyed()`, added 2026-12-27 so a one-site run stops erasing the other
sites, read the old table with `fread`, which parses a written date back as
`IDate` - an integer - and `rbindlist` then coerced the NEW character
"2023-08-30" to integer, warned, and wrote NA. Every `date` and `week_from_05`
cell of `spread_stats.csv` and `community_stats.csv` was empty. `write_keyed()`
now reconciles the types first (both sides to character where they disagree),
and 06 and 07 were re-run so the tables on disk carry their dates again. The
lesson is the reviewers': a claim in the record is a test of the code.

**Wrong numbers, corrected everywhere they appear.** The community cap drops
**15 of 42 at Doñana** (27 ran) and **18 of 38 at Haringvliet** - the "18 of 22"
in three documents took the `--max-species=4` trial cap for the tail cap, and
"15 of 35" predated the 27-species run. The pixel pool is **60** species, not
59. The shortest latent period among the 150 species the chain flies is
**1.72 d** (*Circus aeruginosus*); 1.57 d is the minimum over the whole
1597-species delivery. The top black stork holds **14 %** of steps, not 16 %. At
Doñana the top three species now hold **80.5 %** of day 3 and *Phoenicopterus
roseus* alone 67.9 %, replacing a first-build 58 %. The maps ship **two**
`Sylvia`/`Curruca` pairs plus `Muscicapa striata`/`tyrrhenica`, not three pairs.
*Anas platyrhynchos* is 4.09 days, not 4.42.

**Instructions that could not be followed.** `working_together.md`, the file
every assistant is told to read first, said a run is identified by its
`run_hash` and `step_hash`: the rebuilt chain has neither, and
`spillover/README.md` says so two folders away. It now names the output folder
and `run_settings.csv`. It also told the other side to order
`{Genus_species}/weekly_index_{date}.tif` through a function `abundance_week()`
that does not exist - the function is `abund_file()`, and the prevalence
delivery is named differently, which is exactly the bug the 2026-12-26 entry
below was written about.

**`spillover/data/README.md` was not in git.** `.gitignore` excluded `data`,
three documents point readers at that manifest, and a fresh clone had none of
it. The folder is unexcluded, its contents excluded again, and the one file let
back in. The rendered `docs/*.html` copies are now ignored.

**The log itself.** Ten entries were out of date order (three 12-26 entries
above 12-27 ones, two 12-22 below 12-21); they are sorted newest-first again,
stably, with nothing moved across its own date. One entry read "02 was
`02_download_layers.R` and is now `02_download_layers.R`" - a renumbering sed
sweep had eaten both halves - and three decisions that were reversed the same
day had no back-reference. `rebuild_plan.md` is now plainly marked superseded,
and its item "`K_move` is recovered algebraically from `K_roost`" is struck
through: that was **reversed on 2026-12-23** because the algebra blows up as
`stay` approaches 1, and it sat in a list headed *what the rebuild must not
re-derive*.

**Opened as questions rather than decided**: 6.7 (what machine is there, and is
the 500 km cap negotiable - 7.10's remedy pointed at an answered archived
question), 7.15 (the three community runs are not comparable and `run_settings`
does not record `--max-species`), 7.16 (every species flies the community's
longest window, not its own), 7.17 (the Haringvliet pixel rests on a tie broken
by cell number). **Reopened in part**: 1.7 - the pixels are settled, but nobody
recorded who drew `sample_areas.gpkg` or why these three wetlands. **Renumbered**:
the vintages question 6.5 → **6.6**, because the archived 6.5 was the HPC
question and this file letters a reuse rather than taking a dead number.
**Recorded late**: `sl_max` over `sl_median`, and the 50 m lower truncation.

**Not changed, and why.** `CLAUDE.md` has two stale lines - it says
`details_table.txt` is "the instruction script 01 follows" (it is 03) and
attributes the Esri classes to comparison options that were not rebuilt. It is
the user's own instruction file and the assistant does not edit it. 7.15's fix
(recording `max_species` in `run_settings.csv`, or re-running the two short
communities) is a choice for Anne Scharf, so the row states the options rather
than the code taking one.

## 2026-12-27 — assistant default, recorded late · Two load-bearing kernel settings nobody was asked about: `sl_max` and the 50 m lower truncation

Recorded 2026-12-28, after an external review of the record found both in the
code and in no entry. They are defaults, and they are open to being overruled.

**`sl_var <- "sl_max"`** (`06:262`, `07:136`). The delivery fits every species
twice, to the daily MAXIMUM distance and to the daily MEDIAN, with and without
the migration filter; the chain uses the maximum throughout. It follows from the
kernel developer's reading (2026-12-16) that `sl_` is a reachability envelope
rather than a displacement, and from the aim — "where could the virus have been
carried" — but nobody chose it in so many words, and the median fits are on disk
for every species. A run on `sl_median` would be a different, defensible model:
not "how far could it have got" but "how far does it usually go".

**`L_km <- 50 / 1000`** (`06:267`, `07:139`, and the synthetic generator). Every
fit is truncated below at 50 m, so the kernel is a distribution over steps
longer than that, renormalised. It is the fitter's lower bound, inherited
without discussion. It is load-bearing: the 2026-12-26 synthetic-species entry
blames it for a third of the mass of the heavy-tailed species.

## 2026-12-27 — Anne Scharf · An external review of the whole pipeline, and what was done about it

Four independent reviewers were run over the rebuilt chain: 00_settings +
00_kernel_functions + 01-04; 05-06 and their figures; 07-09, 00_urban_functions
and their figures; and the pipeline as a chain against its written record. What
they found, and what changed the same day. Everything below is in the code or
the documents now unless it says otherwise.

**Bugs fixed in 06.** (1) The cumulative surfaces filtered out missing days and
then indexed the daily weights BY POSITION, so one absent interior day would
scale every later day by the wrong `W(s,d)` - a factor of 7 on these data. It
indexes by day now. (2) The same confusion labelled the figure panels, in both
`figure_maps` and `figure_roost`. (3) `R_h` was only advanced when the read-out
convolution succeeded, so a failed read-out left the habitat chain convolving
day d+1 from day d-1's roost while the labels counted up; the roost now advances
whenever the roost step succeeded, which is what "the read-out is a dead end"
means. (4) Every variant's row carried VARIANT 1's roost distances and mass
losses, which made those columns byte-identical across variants and invited the
reading that habitat costs the same mass; each variant now carries its own, and
`mass_unreachable_roost/reach` and `mean_reachable_suit` - computed by
`conv_day()` and thrown away until today - are written out.
None of the four could fire on the six species-site pairs on disk: every day is
present for all six, so no result that exists was wrong.

**The measuring window of 08/09 was silently clipped.** `terra::crop()` returns
the intersection without a word, and the settlement layer stops at the modelled
area, so a surface reaching past it was measured on less than it asked for and
every share was divided by a truncated total. Measured: 1.23 % of *Ciconia
nigra*'s day-5 kernel-only surface at Doñana. The clip is now reported when it
happens and the lost share is a column, `mass_outside_window`. Open question
7.11 carries it.

**The summary tables stopped erasing each other.** `spread_stats.csv`,
`chain_checks.csv`, `community_stats.csv`, `community_contribution.csv` and the
three urban-arrival tables were each rewritten whole, so a `--sites=` run left
the table describing one site while the other sites' figures sat beside it - and
that is exactly what was on disk when the review ran. They go through
`write_keyed()` now (new, in `00_settings.R`): same keys replaced, everything
else left alone. For the same reason **08 takes its work list from the folders**
rather than from `spread_stats.csv`, as 09 already did for 07.

**A Ramsar outage no longer blocks the download step.** 01 quit non-zero when
the RSIS fetch failed, one line after printing that nothing in the live chain
reads Ramsar - so an outage of an unused dataset blocked the water and
settlement layers that ARE used. It warns and carries on.

**Figures.** Every colour bar now has a title (`prob_fill_name()` existed for
this and was called by no pipeline script); the zone curves name their colour and
linetype legends; 05's species legend and 06's curve legends are titled. The
"reached" level labels moved off the y-axis they were colliding with. The share
panel was titled "in built-up cells" while drawing the rural line, which is the
largest line in it - it says "in each settlement zone" now, and the level lines
say they are read against the urban share. The zoomed maps were drawn from a
~4x-downsampled raster, because `geom_spatraster` thins the WHOLE raster before
`coord_sf` zooms: they are cropped before drawing now. The 4-day species figures
cut the bar chart's subtitle mid-word (the canvas was exactly 16 inches); the
canvas floor is 18.5. 06's roost figure repeated the full row label on every
panel and overran its neighbours; it labels the row once, as the maps figure
does. 05's lower panel sorted its facets alphabetically while the panel above it
used the site order, because the point layer never got the factor.

**The written record was substantially false, and is now not.**
`spillover/README.md` still opened with "scripts/ and docs/ are empty" and
described the first build start to finish - rewritten for the chain that exists.
`collaboration/working_together.md`, the file every assistant is told to read
first, pointed at five documents that live only in `archive/docs/` and
prescribed moving answered questions to a file that does not exist, against
`open_questions.md`'s own rule - both fixed. `spillover/data/README.md`'s entire
"Read by" column was archived numbering (ten rows). `00_settings.R`, which the
whole chain sources, had nine wrong script numbers in its comments, including
"02 writes the cropped GHSL layers ... 10 reads these". 01, 04, 05, 06 and 07
carried the same kind of dangling reference; 06's header contradicted its own
code in five places, 04 claimed to be self-contained while sourcing
00_settings.R, and the column `week_from_03` - an archived script number baked
into a delivered CSV - is now `week_from_05`.

**Two numbers were wrong in the record and are corrected.** The longest viraemic
window in the delivery is 4.4182 days and belongs to *Sarkidiornis melanotos*,
not *Anas platyrhynchos* (verified in the delivered xlsx; among the 191 species
with a kernel the longest is 4.2279, *Mareca penelope*). 05's header said the
shared week is "three species worse, 119 against 122"; it is 119 against 123.

**Opened as questions rather than decided**: 7.10 the 500 km community cap as a
scientific assumption, 7.11 the per-day renormalisation and the mass that leaves
the map, 7.12 what a "town" is when patches are 8-connected. **Marked void**:
4.3 and 7.5, which describe a prevalence weighting no script has. **Answered by
the code**: 7.6. **Recorded late**: `urban_levels` gained a fourth level (10 %)
during the rebuild with no entry - 5.5 and 7.8 say four now.

**A second pass over the smaller findings, same day.** 03's worked example of
`details_table.txt` printed the expected values in the message and compared
nothing, so the one regression guard on `W(s,d)` depended on a human reading
stdout - it is an `stop()`ing check now, and it covers as many days as the
delivery's window needs rather than a hardcoded 5. 02 crashed with "object
'sign' not found" when the prevalence delivery was empty (reachable: a folder
typo, or an `--abundance-year=` with competence folders only) - it warns and
builds the crosswalk from the competence delivery alone. `read_fits()` carried
`max_rhat` and `n_divergent` from the fitter and nothing ever looked at them;
a chosen fit above rhat 1.05, or with divergent transitions, now warns by name -
not a gate, because that is the fitter's call, but not silent either. 06 lost
two dead assignments and a comment that claimed two colour scales where the code
has had one since the range was fixed. Each 06 figure's colour bar now says what
IT carries: the maps figure two units, the roost figure only probabilities - the
roost figure was being told it had rows 3-5. That figure now also identifies its
run (start pixel, date, suitability set, kernel, tail) and distinguishes
`stay_share` from the chance of staying in the same 1 km cell, which it had been
presenting as one number. The curve figure's facets follow 05's site order. The
patch bar chart drew `min(8, .N)` bars from a table of 10 kept patches with the
8 written nowhere; it is `n_bars` beside `n_patches`. 05's cross-week tie-break
falls through to the lowest cell number, a grid artefact - it bites at
Haringvliet today, and the header says so. Positional `terra` calls in 01 and
00_kernel_functions.R were named, per this folder's rule.

**Two more assumptions opened as questions, not changed**: 7.13, roost fidelity
is mixed into an UNNORMALISED kernel, so the realised fidelity sits above the
fitted `stay_share` (the point mass is added at full weight to a kernel holding
only the mass inside the tail cut, and the renormalisation then hands the cut
tail to the roost - 1.70 % for *Larus michahellis*, 0.02 % for *Turdus
merula*); 7.14, suitability outside the suitability map is treated as 0 rather
than unknown, so a bird reaching the western edge is redistributed inland.

**Not acted on, and why.** The centre-cell bias (3.8), the suitability-outside-
the-map-is-zero assumption and the compounding of the per-day losses are
measurements somebody has to want; they are in the questions, not in the code.
`exposure_people` keeps its name although its unit now follows the variant - the
header says so. `dist_nearest_urban_km` keeps its level-free definition, with
the header admitting it is the one number that ignores the "no arrival without a
level" rule.

## 2026-12-27 — Anne Scharf · Habitat suitability weights BOTH steps of the day, and that is the single biggest lever on urban arrival

The archived build had a setting `suit_step`, defaulting to `"roost"`: suitability
chose where the bird settled for the night, and the daytime read-out was left
unweighted (masked by the map, but not weighted by it). The rebuild dropped the
setting and has always run the equivalent of `"both"` — `06:526-528` and
`07:244-246` pass `weight = TRUE` to the roost convolution AND to the move
convolution. Nobody recorded that, and open question 7.3 went on describing the
archived model until today.

Decided: **both steps stay weighted.** The reach surface means "where the bird
could have been during that day" (Anne Scharf, 2026-12-27, settling the reading
the question turned on). A daytime position is habitat-selected — a stork spends
its day in marsh, not over tarmac — and the mosquito that infects it bites where
it stops. "Roost only" says the opposite: that where the bird sleeps is chosen by
habitat and where it spends its day is not, which is not an exposure envelope.

It is not a double count. The move step is a READ-OUT and is never chained
(`06:529` advances `R_h` from the roost convolution alone), so after d days the
surface has had suitability applied d times by the roost chain plus ONE more by
that day's read-out — d+1 applications, not 2d. A `sqrt(s)` variant was
considered to "undo" a squaring that does not happen, and dropped.

Measured, one species each way at Doñana, same window, kernel-only as the
baseline (the run reproduces the committed numbers where they overlap):

| suitability enters | *C. nigra* day-5 urban share | vs kernel | *S. vulgaris* day-4 | vs kernel |
|:--|--:|--:|--:|--:|
| nowhere | 0.802 % | 1.00 | 0.210 % | 1.00 |
| roost step only | 0.605 % | 0.75 | 0.279 % | 1.33 |
| both, sqrt(s) each | 0.385 % | 0.48 | 0.261 % | 1.24 |
| **both, s each (the code)** | **0.183 %** | **0.23** | **0.328 %** | **1.56** |

Why the one extra application dominates: five roost applications move the stork's
urban share only 0.802 → 0.605, while the single read-out application takes it
0.605 → 0.183. The roost kernel is narrow (stay 0.35, short median step) and
re-weights among neighbouring cells that are all alike; the move kernel is wide
(458 km tail) and re-weights across an enormous reachable set. The same lever
pushes the other way for a species that likes built-up land: 0.279 → 0.328.

So this is the single biggest lever on every urban number — larger than
habitat-versus-no-habitat as usually discussed — and it now has an owner.

Noted, not acted on: the suitability maps are fitted on GBIF occurrence records,
which are mostly DAYTIME observations (`hsm/README.md`). That matches the
read-out application well; the roost application is the weaker-founded of the
two, and is also the one doing almost nothing numerically.

Reproduction: `/tmp/.../suit_step_compare.R` was a scratch script, not part of
the pipeline; the three chains were built from `conv_day()` directly with the
same constants 06 runs with. Nothing in `spillover/` was changed by it.

## 2026-12-27 — Anne Scharf · 08 and 09 measure and draw ONE variant each, the fullest chain

08 now reads only `kernel_hsm_viremia` (kernel + habitat + viraemia) and 09 only
`kernel_hsm_viremia_abund` (+ abundance). The other three variants of 06 and the
other four of 07 are still written to disk by those scripts and are simply not
opened here, so nothing has to be re-run to get them back: `--variant=` measures
any single one of them instead.

Why it costs little in 08: for ONE species the viraemic weight W(s,d) is a
single scalar a day, so variants 3 and 4 are variants 1 and 2 times that scalar
and the scalar cancels out of a share. The share curve of the fullest chain is
therefore also the share curve of kernel + habitat. What is given up is the
comparison between the habitat and the kernel-only chain, i.e. the measurement
behind open question 5.6 — that table stays in this log (entry below) but the
script no longer re-computes it on every run.

Why it costs more in 09: there the weight is per species, so each variant is a
different mixture of the same birds and the shares genuinely differ. Reading
variant 1 against variant 5 is no longer in the figure; it needs two runs with
`--variant=` and the two tables side by side.

Changed: `vrs` in both scripts is the head variant alone; 09 takes its day list
from that variant's files rather than the folder's; the share panel draws one
variant, the mass panel of 08 lost its variant colour; the headers of both
scripts and the two rows of `scripts/README.md` say so.

## 2026-12-27 — Anne Scharf · The urban-arrival step comes back as TWO scripts, 08 and 09

The archived `10_urban_arrival.R` measured the species surfaces and the
community surface in one run and carried the first build's run-hash machinery.
Asked for "one like 10 for a given species at one of the sites, and another one
for the community", it is rebuilt as `08_urban_arrival_species.R` (reads 06) and
`09_urban_arrival_community.R` (reads 07), with everything they share in
`00_urban_functions.R` so that "how much of the surface is in town" is defined
once. Both write into `results/urban_arrival/`.

Carried over from the archived script, unchanged and not re-decided: the GHS-SMOD
zones (urban = 30, suburban = 21-23, rural = 12-13; classes 10 and 11 in **no**
zone, open question 7.8), that there is **no arrival date** - only the first day
a stated level is passed, with the last day and a `sustained` flag beside it,
because the share is not monotone - and `exposure_people` as a weighted count of
people, not of infections.

Decided here, all **assistant defaults** and open to being overruled:
- **GHS-SMOD only.** The Esri built-up stand-in and the `urban_source` switch of
  the first build are not rebuilt; the rebuilt `01` already writes the SMOD and
  POP layers onto the 1 km grid, and the comparison route has no reader.
- **The maps use each source script's fixed colour range** (`prob_lims_species`
  for 08, `prob_lims_community` for 09), so an urban panel and the 06 or 07
  panel it came from carry the same colours.
- **The town bar chart is drawn for the day with the most mass in a built-up
  area**, not the last day of the window: the last day of a viraemic window is
  often a sliver of a day, and a chart of it says the towns hold almost nothing
  when the day before they held most.
- **09 takes its site list from the per-site `run_settings.csv` files**, not from
  `community_stats.csv`, which 07 rewrites whole on every run - after a run with
  `--sites=Haringvliet` that table holds Haringvliet alone while Donana's
  rasters sit complete on disk beside it. The statistics table is still read for
  "how many species are infectious", a panel label, and a site missing from it
  is measured all the same.

What it changed: `spillover/results/urban/ghsl_smod_2020.tif` and
`ghsl_pop_2020.tif` were built from the zips already in `data/ghsl/` (01 with
`--skip=ramsar,proba`); 08 ran for all six species-site pairs and 09 for
Haringvliet and Donana. `scripts/README.md` now lists the pipeline as 01-09.

## 2026-12-27 — assistant, from the first run of 08 and 09 · Habitat does NOT suppress urban arrival uniformly - it depends on the species

Open question 5.6 asked whether the daily habitat weighting suppresses urban
arrival by construction, because wetland birds score low in cities. Measured on
the first run, as the share of a day's surface lying on urban cells, habitat
over kernel alone:

| | kernel only | + habitat | ratio |
|:--|--:|--:|--:|
| *Ciconia nigra*, Donana, day 2 | 0.53 % | 0.13 % | **0.24** |
| *Ciconia nigra*, Valle Averto, day 2 | 1.78 % | 0.52 % | **0.29** |
| *Sturnus vulgaris*, Donana, day 2 | 0.14 % | 0.21 % | **1.55** |
| *Larus fuscus*, Haringvliet, day 2 | 9.06 % | 11.66 % | **1.29** |
| community, Haringvliet, day 5 | 4.63 % | 6.99 % | **1.51** |
| community, Donana, day 5 | 0.33 % | 0.30 % | **0.92** |

So the suppression is real for the strictly wetland species - the black stork
loses three quarters of its urban share to the habitat layer - and the opposite
holds for the species that use built-up land, the starling and the gull, whose
suitability maps **raise** it. The community figure is then whichever of the two
kinds of bird dominates the pixel. The question stays open: this is one week,
one suitability set and six species, and it says nothing about the bridge
species that have no kernel at all.

## 2026-12-27 — Anne Scharf · Two fixed colour ranges, one per script, and one colour bar per PNG

The single fixed range of this morning covered both scripts, and it left 07's
first two rows a flat sheet of pale yellow. A community sum is a different kind
of picture from one species' day: it is spread over millions of cells, so it
never reaches as far down as a single species' faintest viraemic day, and a
range wide enough for both wastes most of the palette on each. **Two ranges
now**, each fitted to what the written rasters actually hold:

| | panel maxima | 95 % of a panel's mass lies above | range |
|:--|:--|:--|:--|
| 06, one species | 10^-5.28 … 10^-0.48 | 10^-8.39 … 10^-4.41 | `prob_lims_species` = **10^-8 … 1** |
| 07, the community | 10^-1.34 … 10^-0.68 | 10^-5.93 … 10^-3.89 | `prob_lims_community` = **10^-6 … 1** |

The top is 1 for both - the whole probability in one cell, the ceiling no
surface can pass - and the floor is where 95 % of the mass of even the faintest
panel of that script is still inside the palette. Within a script, two days, two
species and two sites are comparable by colour, as this morning's entry wanted.
**Across the two scripts they are not**, and both subtitles say so.

**One colour bar per PNG**, in 06 as well as 07 (06's maps figure, and its roost
figure). With the range fixed, every panel of every row sits on the same bar, so
the five bars of this morning were the same picture printed five times. 06's bar
carries two units - rows 1-2 probabilities, rows 3-5 expected infectious
bird-days - which is why it had been split; the subtitle now carries that
warning instead of the duplication. This supersedes "ONE COLOUR BAR PER ROW"
from earlier today; that entry stands on the record, and the reason it gave was
right at the time - the two units were then on different ranges.


## 2026-12-27 — Anne Scharf · 07: one grid for a whole site, and an empty map for a day with no infectious bird

Anne: in 07's figure day 5 was still wrong in the viraemic rows, the other
panels of those rows disagreed with each other, and day 1 had no map at all.
Both are the same cause, and it was a presentation of the arithmetic rather than
the arithmetic itself.

**Each day was written on its own extent** - the union of the species that
happened to carry weight that day. At Haringvliet, variant 3 came out as
557 x 901 cells on day 2, 1051 x 1699 on day 3, 1077 x 1741 on day 4 and
281 x 453 on day 5, so the data box jumped about from panel to panel and a row
could not be read across. **Every surface of a site is now extended to one
extent** - the union of all of them, all variants and all days - with **0** in
the cells it did not reach, which is the true value there: no bird of this
community could be in that cell that day.

**A day with no infectious bird now has a map.** Its absolute surface (all
zeros, on that same grid) is written, and the figure draws it when no normalised
surface exists - there is nothing to divide by - so day 1 of rows 3-6 is an
EMPTY map of exactly the size of its neighbours, titled "0 of 4 species
infectious", instead of a hole where a panel should be.

No number changes: `community_stats.csv` and the contribution table are computed
from the same cells as before, zeros contribute nothing to a sum, and the
normalised surfaces are identical where they existed.


## 2026-12-27 — Anne Scharf · `n_days_max` back to 6, and 07 back under it

**The cap is 6 again.** `details_table.txt` says "You can use a maximum of 5 or
6 days post-infection, as any species go over 5 days considering the Latent
period (L) + Infectious period (D)", and the archived default took the upper of
the two so the guard rail would sit one day above the data rather than on it.
The rebuilt `00_settings.R` carried **5**, and no entry in this log reverses the
6 - the tightening happened during the rebuild without being written down, which
is the thing this file exists to prevent. Restored to `n_days_max <- 6L`, with
the provider's sentence quoted in full beside it.

**Nothing in the current numbers moves.** The longest window among species with
WNV parameters is **4.23 days**, no species trips a cap of 6 (or of 5), and the
start-pixel species still run 4 or 5 days: the community window at Haringvliet
is 5, set by *Anas platyrhynchos*. No figure or statistic changes; 06 and 07 did
not need redrawing.

**`epi_days()` now WARNS when the cap binds**, naming each species and its
L + D. That was the worry behind this morning's `cap = Inf` in 07 - a window
quietly cut short looks like an answer - and it is better answered by saying so
than by letting one script of the pipeline ignore the provider's instruction.

**07 is therefore back under the cap**, replacing `epi_days(cap = Inf)` from
earlier today. The instruction is now followed the same way in 03, 06 and 07.
The reasoning of that entry stands on the record and is not deleted: it was
right that a silent truncation is unacceptable; the warning is what makes the
cap safe to keep.


## 2026-12-27 — Anne Scharf · One FIXED colour scale for every map 06 and 07 draw, and no ceiling over 07's day window

Two things Anne asked for, both about being able to lay two panels side by side.

**The day window is the viraemia of the species that are in the run, full stop.**
07 already flew every species for `max(ceil(L + D))` over the species it kept at
the pixel, but through `epi_days()`'s default `cap = n_days_max = 5`. That cap is
the provider's note ("no need to model more than 5 days"), true of the table as
delivered — the longest window in it is 4.42 days — and it binds nothing today.
It would bind silently the day a recalibrated table carries a longer species, so
07 now calls `epi_days(cap = Inf)`: **the number of columns in the figure IS the
longest viraemic period among the included species**, after the kernel and
`--max-tail-km` drops. Nothing in the current numbers changes (Haringvliet is
still 5 days, set by *Anas platyrhynchos* at 4.42). `n_days_max` stays in
`00_settings.R` and still caps 03 and 06, where it is per species and never
binds either; it is no longer able to truncate a community.

*Corrected 2026-12-28: the window numbers in this entry are wrong, the decision
is not. **Anas platyrhynchos** is 4.09 days, not 4.42; 4.42 days (4.4182) is
**Sarkidiornis melanotos**, and among the 191 species that have a kernel the
longest is 4.23 (**Mareca penelope**). Haringvliet is still 5 days.*

> **Reversed the same day** by "`n_days_max` back to 6, and 07 back under it"
> (above), written in the other session: 07 is capped again, like 03 and 06, and
> `epi_days()` now warns when the cap binds — which answers the worry that put
> `cap = Inf` here. The window is still the longest viraemia of the included
> species; it is simply not allowed to exceed the provider's 6 days unheard.
> The header of 07 was still describing `cap = Inf` and has been corrected.

**The colour bar is fixed, not stretched to each figure.** `prob_floor_log10`
gave every map the same BOTTOM since 2026-12-21, but the top was still that
figure's own maximum, so Donana's bar ran to "1 in 10" and another site's to
something else, and no two figures could be compared by colour — which is the
one thing a reader does first. New constant in `00_kernel_functions.R`:

    prob_lims_fixed <- c(prob_floor_log10, 0)      # 1 in 10M or rarer ... 1 in 1

The top is 1, the whole probability in one cell, which no normalised surface can
exceed, so nothing of interest is squished (the observed maxima are 0.05–0.2,
i.e. log10 −1.3 to −0.7, and 06's run from −0.14 to −4.4). `common()` in BOTH 06
and 07 now returns these limits instead of reading the rasters; only the window
is still taken from the data. `prob_lims()` is kept for the side checks, where a
single surface is looked at on its own.

What this costs: a panel no longer uses the full palette, so the day maps are a
little flatter than they were. That is the point — the flatness is the real
difference between a day-2 surface and a day-5 one.

06 keeps **two** bars, not one (the 2026-12-27 decision below stands): rows 1–2
are probabilities and rows 3–5 expected infectious bird-days. The two now share
a numeric range but not a unit, and both subtitles say so.

*Superseded later the same day: since the range was fixed the two bars are
identical, so 06 collects ONE bar per figure, titled with both readings
("rows 1-2 … rows 3-5"). The distinction survives in the title, not in the
scale. Noted 2026-12-28.*

Figures made before today were each stretched to their own range and **must not
be compared** with ones made after it. Every figure of 06 and 07 has to be
redrawn before any two are shown together.


## 2026-12-27 — Anne Scharf · 06's figure: no cumulative column, and each row keeps its own colour bar

> *Superseded the same day by "Two fixed colour ranges, one per script, and one
> colour bar per PNG": once the ranges were fixed, each row's own bar became the
> same bar, and 06 collects one per figure. Noted 2026-12-28.*

Two corrections to the same day's changes, both Anne's:

**The cumulative column is gone.** "any day of the window" (rows 1-2) and "sum
over days" (rows 3-5) were drawn as a sixth panel on each row; they are no
longer in the figure. The figure is now one column per day and nothing else, so
**the number of columns IS the number of days the viraemia gives that species** -
`epi_days()`, which is 4 for *Larus fuscus* and 5 for *Ciconia nigra*. The
cumulative layers are still computed and still written to disk; only the figure
drops them. (This also sidesteps, without settling, the cumulative layer's
contradiction with answered question 3.15 - still open.)

**Each row carries its own colour bar again**, reversing this morning's
collect-them-all. The bars are not the same: rows 1-2 are probabilities, rows
3-5 expected infectious bird-days, and the two pairs are stretched to different
ranges, so one bar beside the figure would be read as describing rows it does
not. With the cumulative panel gone, a row's panels all share one scale, so one
bar per row is exact. The subtitle says which row is which unit.


## 2026-12-27 — Anne Scharf · 07: every species flies the whole window (a bug), a sixth zoomed row, one colour bar

**The bug Anne spotted in day 5.** 07 flew each species only through its OWN
infectious days (`epi_days(s)`), so on day 5 rows 1 and 2 showed the surface of
the single species whose viraemia lasts that long, and the community appeared to
COLLAPSE on the last day (90 % within 32.3 km on day 4, 8.1 km on day 5). Wrong
for a row whose weight is 1: those rows ask where any bird of this community
could be, and a bird goes on flying after it stops being infectious. **Every
species is now flown for the whole window** - as long as the
longest-infectious species of that pixel - and `epi_weights()` is asked for all
of those days, which returns 0 outside a species' own window because
f(s,d) = max(0, min(d, L+D) - max(d-1, L)). Rows 3-5 therefore still drop a
species exactly when it stops being infectious, which is what they mean. Day 5
of row 1 is now 35.5 km, and the series is monotone: 20.7, 25.0, 28.8, 32.3,
35.5 km.

The viraemic rows do still shrink from day to day, and that is real: fewer
species are infectious. The panels now say so - "2 of 4 species infectious" -
and `community_stats.csv` gained an `n_infectious` column, so the shrinking is
read off the figure instead of guessed at.

**A sixth row**: variant 5 again, in the box holding 99 % of it, as 06's fifth
row does for its variant 4. Same rasters, same scale, smaller box.

**ONE colour bar for the whole figure.** Unlike 06, where the rows carry two
units, every row here is a surface normalised to itself - a probability over the
cells - so one bar is right and six would invite reading a difference that is
not there. Type sizes raised to match 06.

`hdr_polys()`, `hdr_window()` and `fit_aspect()` moved from 06 into
`00_kernel_functions.R`, so both figures zoom by the same rule.


## 2026-12-27 — Anne Scharf · 06's figure: a fifth row zoomed to the 99 %, one colour bar per unit, larger type

Three changes to `figure_maps()` in `06_species_spread.R`, all asked for:

1. **A fifth row**: variant 4 (kernel + habitat + viraemia) drawn again, in the
   box holding **99 %** of it instead of the figure's common window. The common
   window is set by the kernel-only variant, whose thin tail reaches the cut, so
   at that zoom the habitat structure near the source is a few pixels wide. New
   helpers `hdr_window()` (the box around the 99 % highest-density set, unioned
   over the days) and `fit_aspect()` (grow it to the shape of the other rows, so
   patchwork's equal row heights do not make it a different-looking map).
   The row is the SAME rasters and the SAME colour scale as row 4 - a zoom, not
   a new calculation, and nothing in `spread_stats.csv` changes.

2. **One colour bar per unit**, collected for the whole figure instead of one
   per row: rows 1-2 are probabilities, rows 3-5 expected infectious bird-days.
   **Two bars, not one**, and deliberately: a single bar would put two units on
   one scale. For this the cumulative panel of each row now uses its row's
   limits rather than being stretched to itself; its peak sits a little above
   the day maxima and squishes into the top colour, which does not move the
   shape the panel is there to show.

3. **Larger type** throughout: panel base 8 -> 12, panel titles 7.5 -> 11.5,
   figure title 11 -> 15, subtitle 7.5 -> 10.5, legend text 10, scale-bar text
   0.45 -> 0.75. These figures are read on paper and in a talk.

Figure height now counts five rows.


## 2026-12-27 — Anne Scharf · `07_community_spread.R`: the whole community of the pixel, with abundance as a fifth variant

06 flies two named species per site; 07 flies **everyone 05 found at the start
pixel** and adds them into one surface per day. It is the rebuild of the
archived `09_community_surface.R`, and that script's decisions are carried over
rather than re-made: one species at a time (the whole cells x species matrix
cost about 6 GB at the full species count), the absolute surface **and** the
normalised one (answered question 4.10, 2026-12-21), a day on which every weight
is 0 written as a surface of **zeros** rather than skipped, a species missing a
weight treated as an **error** and never a silent zero, and the envelope beside
the sum.

**Five variants**, each a weighted sum `C_d = sum_s weight(s,d) * surface_s,d`:

| # | surface | weight | unit |
|:--|:--|:--|:--|
| 1 kernel | kernel | 1 | bird-equivalents |
| 2 + habitat | habitat | 1 | bird-equivalents |
| 3 + viraemia | kernel | W(s,d) | infectious bird-days |
| 4 + both | habitat | W(s,d) | infectious bird-days |
| **5 + abundance** | habitat | **A(s)** W(s,d) | infectious birds |

Variant 5 is the new one and the only one whose species mixture is the real
community. **What it is not**: A(s) is an eBird relative index read from a 3 km
cell, open question 4.2 asks whether it is comparable between species at all,
and prevalence is deliberately NOT in the weight (open question 4.3, global
ratios only). So 5 means "weighted by how many birds of each kind are there",
not "the expected number of infected birds". On the four-species trial at
Haringvliet, *Sturnus vulgaris* alone held **45 %** of the weight — the
concentration the first build saw at Donana is already visible.

**The species are not a setting here**, unlike in 06. Two things remove one, and
both are written to `community_species_dropped.csv` rather than done quietly: no
fitted kernel, or a tail wider than `--max-tail-km` (default **500**). That cap
is a machine limit, not a biological one, and **it is severe: at Haringvliet it
drops 18 of the 38 species at the pixel** (*corrected 2026-12-28: this said
"18 of 22", which took the `--max-species=4` trial cap for the tail cap*), including every long-distance migrant (*Cuculus
canorus* 920 km, *Anser albifrons* 1104 km, *Calidris canutus* 951 km). A
community run under the default cap is a community of residents and
short-distance movers, and must be read as one.

Shared code rather than a second copy: `spread_stats()`, `stat_names_for()`,
`na_stats()` and `cell_km()` moved out of 06 into `00_kernel_functions.R`, so
"90 % within X km" is the same arithmetic in both scripts. 06 re-run afterwards:
unchanged.

**Not yet run at full size.** Only a four-species trial exists. Whether the full
community goes on this machine or the HPC is open - see the HPC note in the
script's header.


## 2026-12-26 — Anne Scharf · The curves caption was false for *brevivagans*; the exception is now worked out from the data

`chain_curves.png` printed "A flat roost line at the floor is a species that
never relocates (stay = 1)". *Synthavis brevivagans* has **stay = 0** and a
roost line as flat as any faithful species, because every distance it travels
is below one cell — so the figure stated a rule that was false for exactly the
species it most needed to explain. Found by an external review of the figures
document (see the entry below), confirmed against `chain_stats.csv`: all four
of its series are flat, three on the 0.1 km floor and `reach q99` pinned at
0.93 km on all five days.

`check_1_convolution_synthetic.R` now derives the exception instead of
asserting a rule: the species whose `max(roost_q90_km) <= km_floor` while
`stay < 1` are named in the caption, and the clause disappears if no species
is sub-cell. It therefore stays true if the species set, the kernels or the
cell size change. Anne Scharf reran the script: 52 passed, 0 failed, 12 not
resolvable — unchanged, the correction touches nothing but the caption.

A stale comment in the same script ("3 km … 900 km" for the window sizes) was
corrected at the same time; it was the source of the same wrong numbers in the
document. 3 km was the short species' kernel *radius*, not its window, and
900 km is *longifidelis*' window, not *longivagans*', which is about 3 000 km.


## 2026-12-26 — Anne Scharf · The synthetic-species documents were reviewed by two independent readers, and twelve claims were wrong

**"ask an external reviewer to go though the synthetic_species_figures.md and
make sure all is correct"** — two reviewers were run, one auditing every number
against the CSVs, rasters and scripts, one opening all nine PNGs and checking
the document against the pictures. Neither was told what the assistant believed
to be true, and neither could edit. Every finding below was re-verified before
anything was changed; the corrections are in both documents, since six of them
were inherited by the lay version.

What was wrong:

- ***mediofidelis*' reach map is a ring, not "darkest at the centre"** — centre
  cell 3.9e-4 against 1.7e-2 at 1.84 km, a 44-fold difference. This one was an
  **assistant correction made on 2026-12-25 that made the document worse**: the
  original "ring" wording was right and was changed after eyeballing the PNG,
  where the ring sits a pixel or two from the centre.
- *brevifidelis*' neighbouring cells hold **0.0024** each, about 1 in 400 — not
  "far below one in a million".
- The Monte Carlo comparisons agree to **0.01 %–6.4 %** (median 0.7 %), not
  "0.4–1.5 %". All still pass their own distance-scaled tolerances.
- The window sizes were wrong and self-contradictory (see the entry above).
- *longivagans* was called "149 km a day" in one place; it is 147 (149 is its
  twin).
- The heavy-tail median drift was blamed on the fitted quantity being a daily
  maximum. The cause is the **lower truncation at L = 0.05 km**, which removes
  a third of the mass at `sdlog = 2.447` and lifts the median of the remainder
  to about 0.41 km. The short pair, same `meanlog`, narrow spread, loses almost
  nothing.
- The document said the figures quote what the fit recovered. **They quote the
  drawn data**: measured median and drawn `sdlog`, not the kernel's parameters.
  For *caudafidelis* the fit recovered a median of 0.108 km with sdlog 2.62
  against the 0.40 km and 2.4 on the figure. Both honest, about different
  things; now said out loud.
- "Not five-fold because a random walk spreads with √t" is backwards — √t
  spreading gives area ∝ t. The real reason is that the reach of day d is the
  **(d+1)-fold** convolution: day 1 to day 5 is 2 to 6 smears, ×3 in area and
  ×1.73 in radius, matching the q90's 9.26 → 16.01 km.
- "*brevivagans* is visually almost identical to *brevifidelis*" is false. It is
  *statistically* almost identical; the pictures differ plainly, and they do not
  even share a window or a colour range.
- "On day 1 the origin cell is empty" is true of the **roost** row only, and it
  is in the raster — at that window one cell is a tenth of a pixel, so the
  figure cannot show it either way.
- Five of the twelve "not resolvable" rows are **q90s**, not medians.
- "94.5 % in the start cell however long it wanders" is a decline from 98.9 %
  on day 1, not a floor.

Two things were added because both reviewers said a reader would be lost
without them: **why the centre of several maps is pale** (the step density is
shared over a circumference, so probability per cell peaks at
`exp(meanlog − 2·sdlog²)` — 1.83 km predicted against 1.84 measured for
*mediofidelis*, 106.9 against ~107 for *longifidelis*), and a short list of
rough edges in the figures themselves (colliding axis labels, no grey swatch in
the key).

**What this says about the method**: a document written from a run can be
internally consistent and still wrong about what the pictures show. The verbatim
legend blocks — mechanically extracted and checked — were correct in all 17
cases. Everything that was wrong was prose written by eye.


## 2026-12-26 — Anne Scharf · One self-contained document for the synthetic species and their figures

**"add to the syntethyc_species_figures.md all information needed from the
systhetic_species.md so it is not necesary to open both"** —
`spillover/docs/synthetic_species_figures.md` now carries the lay description
(why the birds were invented, the two dials, the real-bird analogues, the
caveats, the file locations) as well as the nine figures and, quoted verbatim,
every word printed on them. The figures' captions are set at 7 pt and are
mostly unreadable on screen or paper; the quoted blocks are the same text at a
size that can be read.

- The quoted blocks are **extracted mechanically**, not retyped: a scratch copy
  of the script dumps the strings as it builds them, and a check confirms all
  17 appear in the document character for character. That check is rerun after
  every edit to either side.
- `synthetic_species.md` is kept as the shorter, figure-free version rather than
  deleted. Nothing in the record is removed, and it is the better entry point
  for a reader who does not want the figures.
- The "typical day / variation" table was being misread — "0.4 km" and
  "enormous" sat in adjacent columns, so the spread looked like a claim about
  the distance. It now carries `sdlog`, the ratio of the longest of 3 000
  bird-days to an ordinary day, and that longest day, all measured on the
  `-vagans` member of each pair so the row is internally consistent.


## 2026-12-26 — Anne Scharf · A fourth variant (habitat AND viraemia), and two species per site chosen by step length

**The fourth variant.** `06` drew three variants; it now draws four, and the
fourth is the one that uses everything the model has:

| | variant | unit |
|:--|:--|:--|
| 1 | kernel alone | probability |
| 2 | kernel + habitat | probability |
| 3 | kernel + viraemia | expected infectious bird-days |
| 4 | **kernel + habitat + viraemia** | expected infectious bird-days |

It costs no convolution: 3 is 1 rescaled by the daily weight W(s,d) and 4 is 2
rescaled by the same scalar, so **two chains are still run per species, not
four**. What the arrangement buys is that 1 vs 2 and 3 vs 4 differ by habitat
alone, while 1 vs 3 and 2 vs 4 differ by viraemia alone. The colour scales are
deliberately two, not four: 1 and 2 share one because they are probabilities,
3 and 4 share the other because they are not, and the figure says so.

**Two species per site instead of three, one of medium and one of long daily
step**, chosen by a rule against `04_kernel_steps.R` rather than by eye, over
the species `05` found at that site's own pixel:

- *medium*: the species whose `step_q90` is closest to the **median** `step_q90`
  of that site's pool, ties to the larger tracking sample.
- *long*: the largest `step_q90` whose `step_q999` is still under **500 km**.

| site | medium | long |
|:--|:--|:--|
| Haringvliet | *Sturnus vulgaris* (q90 10.2 km, 102 birds) | *Larus fuscus* (q90 57.0, tail 465 km, 407 birds) |
| Valle Averto | *Sturnus vulgaris* | *Ciconia nigra* (q90 89.8, tail 458 km) |
| Doñana | *Sturnus vulgaris* | *Ciconia nigra* |

Two things to know about that outcome. The medium species is the **same bird at
all three sites** — the site medians are 10.3, 10.8 and 11.2 km and the starling
sits at 10.2 — which is useful rather than a flaw: the same species in three
places is the cleanest comparison this design allows. And the 500 km cap is a
**machine limit, not a biological one**: the kernel matrix and its FFT grow with
the square of the tail. It costs one genuinely long-range candidate, *Pernis
apivorus* at Valle Averto (q90 195.6 km, tail 555 km). Raising the cap brings it
in, more slowly. Both are written into `species_per_site`'s comment in `06`, so
the rule and its price travel with the setting.


## 2026-12-26 — Anne Scharf · The scripts are renumbered so the pipeline reads in run order, and the side scripts are visibly not in it

Three things were wrong with the old numbering and each had already cost
something: `00_species_names.R` shared the `00_` prefix with the two files that
are *sourced and never run*; `02_download_layers.R` ran before `01_`; and
`summarise_real_kernels.R` had no number at all although `04` STOPPED without
the table it writes — an external review found that dependency recorded nowhere.

| before | now | |
|:--|:--|:--|
| `02_download_layers.R` | `01_download_layers.R` | run once, fetches the external layers |
| `00_species_names.R` | `02_species_names.R` | |
| `01_epi_parameters.R` | `03_epi_parameters.R` | |
| `summarise_real_kernels.R` | `04_kernel_steps.R` | **now numbered**: 06 stops without it |
| `03_start_pixels.R` | `05_start_pixels.R` | |
| `04_species_spread.R` | `06_species_spread.R` | |
| `make_synthetic_kernels.R` | `side_synthetic_kernels.R` | |
| `check_1_convolution_synthetic.R` | `side_check_convolution.R` | |

The convention, now written at the top of the new `spillover/scripts/README.md`:
`00_` is sourced and never run, `01_`–`06_` is the pipeline in run order, and
`side_` is not the pipeline — nothing downstream reads it. The `side_` rename
also ends a name collision: the archive has its own `check_1_built_patches.R`,
and "check_1" meant two different scripts depending on the folder.

**`spillover/scripts/README.md` exists at last.** Four documents linked to it
and `E4W/CLAUDE.md` requires it to be kept true in the same edit that changes a
script's inputs, outputs or number — a rule that could not be obeyed while the
file did not exist. It carries the run order with timings, what each script
needs and writes, the two sourced files, the side scripts and the table above.

Nothing is deleted from the record: **entries in this log written before today
use the old names**, and the mapping table above is how to read them. The whole
chain was re-run after the rename (02 → 03 → 04 → 05, and 06 on one species);
every output is unchanged.


## 2026-12-26 — Anne Scharf · The 42 reviewed name matches are confirmed, and the per-site species table is keyed by the eBird name

**"I just reviewed the species_names_review table and all is correct"** — the 42
rows of `species_names_review.csv` that rest on something other than an exact
eBird match are checked and accepted, the 13 curated entries among them
included. They were assistant judgements until now; they are a decision from
here on, and a redelivery that changes them has to be re-reviewed, not assumed.

`start_pixel_species_by_site.csv` was rebuilt around that: the first column is
`species_ebird_2024`, and beside it sit `kernels_name`, `hsm_name`,
`abundance_name` and `viremia_name` — what has to be typed to open each
delivery's files for that bird — plus `one_spelling`, true when all four agree.
60 species at the three pixels, 23 at all three sites, 17 at two, 20 at one;
**three of the 60 are spelled differently by some delivery** (*Chroicocephalus
ridibundus*, *Botaurus minutus* whose map is still filed as *Ixobrychus
minutus*, and *Ichthyaetus melanocephalus*). `kernels_name` is also the folder a
run is filed under and the spelling `species_per_site` takes in 04.


## 2026-12-26 — Anne Scharf · Results are labelled with the eBird 2024 name

Everything a reader sees in `04`'s figures now carries `species_ebird_2024` —
the map panels, the roost figure and the legend of `spread_curves.png`. Before
this, titles used the kernel folder's spelling, so a figure could say *Larus
ridibundus* above a viraemic weight taken from a table that calls the bird
*Chroicocephalus ridibundus*: one bird under two names inside one result.

- **Folders and file names keep the kernel spelling.** They are keys, not
  labels; renaming them would orphan a finished run. Where the two differ the
  figure footer says so in one line ("tracking data and result folder filed
  under Larus ridibundus"), so nobody has to wonder why the title and the path
  disagree.
- Two species would print under a name no delivery of ours uses (*Anarhynchus
  montanus*, *Oressochen jubatus*). That is correct — it is what a reader
  looking the bird up today will find — but the methods text has to say results
  are labelled by eBird 2024 and point at the crosswalk.
- `--species=` and `species_per_site` accept any delivery's spelling, so the
  label changing does not change how a run is asked for.

Redrawn with `04 redraw`, which rebuilds the figures from the rasters on disk
without recomputing the chain; no number moved.


## 2026-12-26 — Anne Scharf · One table of species names, and no script keeps a synonym list of its own

Asked for after an external review found *Clanga pomarina* (kernels, WNV table)
and `Aquila_pomarina` (maps) failing to match: a species dropped for a spelling,
which is what open question 6.1 is about. `00_species_names.R` writes
`spillover/results/species_names/species_names.csv`: one row per species, one
column per delivery holding that delivery's own spelling, columns ordered by how
many species the source carries — viremia 1597, abundance 1023, hsm 489,
kernels 191.

- **The backbone is the eBird 2024 taxonomy**, which was already in
  `data/abundance/`, not a list of ours: 1594/1597, 1022/1023, 460/489 and
  180/191 of the four sources' names match it exactly. The key is the stable
  `SPECIES_CODE`, so a later rename does not break the join.
- The rest are placed by five further rules, each recorded per row: `subspecies`
  (through the taxonomy's own `REPORT_AS` — this is the authority for lumps),
  `spelling` (same genus, two characters), `genus_move` (learned from species
  already placed: *Larus ridibundus* → *Chroicocephalus* is unambiguous, so
  *Larus genei* follows), `epithet` (a single candidate in the whole taxonomy),
  and 13 `curated` entries written out with their reasons. **All 2032 names are
  placed; nothing is unresolved.** Everything not placed by `exact` — 42 rows —
  is written to `species_names_review.csv` for a person to check.
- **A unique epithet is not enough to merge on**, and the rule that says so is
  worth keeping: the kernel folder `Neochen_jubata` is the Orinoco goose, and
  exactly one eBird species is called "… jubata" — *Chenonetta jubata*, the
  Australian wood duck. Counting gender variants brings in *Oressochen jubatus*,
  the set stops being unique, and the species falls through to `curated` instead
  of being silently merged with the wrong bird.
- **The column is `species_ebird_2024`, not `species`** (Anne Scharf), so nobody
  has to ask where the name comes from. It is a key, not a label of any source:
  for two rows it is a name no delivery uses.

**Every other script now reads it** (Anne Scharf, same day): 01 lost its
eight-entry synonym list, 03 lost the "try both spellings" logic, 04 accepts a
species in any delivery's spelling on the command line and in `species_per_site`,
and `summarise_real_kernels.R` carries the accepted name beside the folder name.
`read_names()`, `name_key()` and `name_as()` live in `00_settings.R`. 01's
answer is unchanged by the switch (142 exact, 8 translated, 41 uncovered), which
is the check that the crosswalk reproduces the hand list it replaced.

Found by the table and recorded here because they change numbers:

- **The maps ship seven species twice**, under two names each
  (`Parus_montanus` *and* `Poecile_montanus`, `Microcarbo_pygmeus` *and*
  `pygmaeus`, `Acanthis_flammea` *and* `hornemanni`, `Anas_carolinensis` *and*
  `crecca`, two `Sylvia`/`Curruca` pairs — *cantillans* and *melanocephala* —
  and `Muscicapa_striata` *and* `tyrrhenica`). `name_as()` warns and takes the
  first. *(List corrected 2026-12-28: it said three `Sylvia`/`Curruca` pairs and
  missed the flycatcher; the total of seven was right.)* Written into `hsm/docs/improvements_next_run.md` for the next HSM run,
  where the real fix belongs — the two copies are modelled on split records.
- **75 species are in both the Positive and the Negative prevalence folders.**
  Not investigated.


## 2026-12-26 — assistant, enabled by the crosswalk · the prevalence abundance delivery was unreachable, and is now read

`03_start_pixels.R` looked for the prevalence layers as
`{Genus_species}/weekly_index_{date}.tif`. They are named
`{ebird_code}_abundance_median_{date}_index_avg.tif`: **0 of that delivery's
42 432 rasters match the pattern the code looked for**, so the fallback could
never return a path and 741 species' abundance read as absent. The wrong pattern
came from `spillover/data/README.md`, which asserted one naming for both
deliveries; the README is corrected in the same edit.

The crosswalk is what makes the fix possible — the path needs the eBird code,
which is now a column. **It changes a published number: Doñana goes from 41
species to 42** (*Numenius phaeopus*, which has only prevalence data), and the
three sites' total from 122 to 123. The chosen week and all three pixels are
unchanged. Flagged rather than folded in quietly, because 03's output is the
species list everything downstream rests on.


## 2026-12-26 — Anne Scharf · `01_epi_parameters.R` comes back out of the archive, reduced; `W(s,d)` lives in one place; the two vintages become settings

Asked after it emerged that `04_species_spread.R` ran without 01 at all: it
opened the delivered xlsx itself and recomputed `f(s,d)`, while `03` carried its
own copy of the synonym list. Three copies of the epidemiology, none of them
checking the delivery. The curves are **uncalibrated and will be redelivered**,
and a redelivery should break one script loudly rather than change numbers
quietly in two.

- **01 moved back** (`git mv`, so `git log --follow` reaches its history) and is
  now the only script that reads
  `WNV_uncalibrated_T6_dispersal_parameters.xlsx`. It keeps its three jobs:
  checking the delivery (the two identities `end = L + D` and `I = AUC/D`, no
  duplicates, no NAs, one threshold), the synonym list, and the per-species
  window. Its worked example — recomputing the `details_table.txt` figures for
  *Acanthis flammea* — passes: f = 0.000 0.188 1.000 0.867 0.000, total W 1.036.
  150 of the 191 kernel species are covered; the 41 that are not are named.
- **Reduced on the way**, deliberately: `has_hsm_month` / `has_hsm_all_months`
  are gone, because 03 asks the sharper question (a suitability *value at the
  pixel*, not a file that exists), and two species lists would disagree. The
  `epi_missing` fallback is gone too: under the one-pixel aim a species without
  all four is not modelled, so there is nothing to configure.
- **`epi_days()` and `epi_weights()` moved into `00_settings.R`**, with
  `read_epi()`. `W(s,d) = P·I·f` is now implemented once. 04 calls it; 03 reads
  `epi_species` / `name_match` from 01's output and its own synonym list was
  deleted. Chain: **01 → 03 → 04**.
- `00_settings.R` grew by the rule it set itself ("one entry at a time as each
  is needed"): `kernel_dir`, `epi_source_file`, `epi_file`, `n_days_max`.

**The two years, which are not the same year and now say so.** A run is dated by
a day — the detection — but no layer behind it comes from that day's year:

| setting | what it is | read by | override |
|:--|:--|:--|:--|
| `abundance_year` = 2023 | the eBird layers' epoch, part of their folder names | 03 | `--abundance-year=` |
| `hsm_set` = "2025" | the suitability map set — a set name, not a year of observation | 03, 04 | `--hsm-set=` |
| the date | picks the suitability **month** and labels the figures | 04 | `--date=`, `--hsm-month=` |

The year of `--date=` is free: nothing is read by it. The **species list is
not** — it was chosen for one week's abundance, so 04 warns when the date falls
outside 03's week and names the consequence. Both vintages and the date are
written into `run_settings.csv` and into every row of `spread_stats.csv`, so a
result always says which vintage it rests on.

Verified: 03 re-run after the rewiring gives an identical answer (same week,
same three pixels, 122 species), and 04's 96 closed-form checks still pass.


## 2026-12-25 — Anne Scharf · recorded late · Figure captions round their numbers, and the short-step pair says its roost change is sub-pixel

Two changes to `check_1_convolution_synthetic.R`'s captions, made on 2026-12-25
and written down on 2026-12-26.

- **"ad to short step plots, that roost change monstly happens within one pixel
  so change cannot be appreciated"** — a species with `stay < 1` whose kernel
  puts more than half its roost moves in the start cell now says so, with the
  share and the two distances being compared: *brevivagans* 99 % against a
  0.93 km cell, *caudavagans* 54 %. Without it the roost row looks like a bird
  that does not move, when in fact it moves every night by less than a pixel.
- **"round the numbers in the plots caption for easier interpretation"** — a
  `km_lab()` helper rounds by significant figures rather than fixed decimals, so
  one call suits 0.15 km and 628 km. Every map caption and the curves caption
  end with a line saying the numbers are rounded and naming `chain_stats.csv`
  and `synthetic_kernel_truth.csv` as where the exact values are. Precision is
  moved, not lost.


## 2026-12-25 — Anne Scharf · The start pixels: one shared week, 30 August, one pixel per site

The three sample areas of `spillover/data/sample_areas.gpkg` (id 1 Haringvliet,
2 Valle Averto, 3 Doñana) each get **one** pixel, chosen by counting, for every
candidate pixel and every week, how many species have **all four** data sets
*there and then* (`03_start_pixels.R`). Answers open question 1.7.

**Week 2023-08-30**, the same for all three — "the pixel that falls in the same
week and maximises the number of species in all 3 sites". The week maximises the
species summed over the sites; ties go to the week whose worst site is best,
then to the earlier date.

| site | lon | lat | species | water share |
|:--|--:|--:|--:|--:|
| Haringvliet | 4.095833 | 51.804167 | 38 | 100 % |
| Valle Averto | 12.137500 | 45.270833 | 43 | 100 % |
| Doñana | −6.220833 | 36.904167 | 41 | 100 % |

Decided in two steps. First the season was May–October, whose optimum is
2023-09-06 with 124 species; then **1 June – 31 August** (user), whose optimum is
2023-08-30 with 122, and that is now the script's default (`--months=6:8`).
Three things are written into the script rather than left to be rediscovered:
a week belongs to the season by its **start** date, so 2023-08-30 runs on to
5 September; the last week lying wholly inside August is 2023-08-23 and costs
three species; and over May–October the count is still rising when this season
ends. On the chosen week the shared week costs nothing — it is also each site's
own best week.

**Both answers are kept**: `start_pixels_per_site_week.csv` holds the best week
per site, so what a shared week costs is a number and not an argument.

Measured on the way: of 191 kernel species, 150 have WNV parameters (8 via a
synonym), 82 also have a suitability map and a weekly abundance layer in the
season, and 59 distinct species are present at the three chosen pixels — 23 at
all three sites, 17 at two, 19 at one.


## 2026-12-25 — Anne Scharf · Only wet pixels may be the start pixel (PROBA water ≥ 10 %)

The candidates inside each sample-area polygon are the 1 km cells whose **centre**
is inside it and whose PROBA seasonal + permanent water share is at least
`wet_min_share_pct = 10` — "one pixel of a wetland", the rule the archived
`03_ramsar_wetlands.R` used. Chosen over "any pixel in the polygon", which could
have let a species count win on a dry cell inside the boundary.

This **revives open question 7.7**, which the new aim had closed as moot: the
10 % threshold is still an assistant default nobody confirmed. It bites here —
at Valle Averto only 46 of 186 cells pass it, at Haringvliet 46 of 579, at
Doñana 208 of 844. `--wet=0` turns the test off; with it off the winners are
still wet cells, because ties break on the water share.

**Also decided here, so the wet layer's fate is on record:** the PROBA layer
survives in the pipeline as this filter and nothing else (open question 1.6),
and the four-way filter is tested **at the pixel**, not globally (open question
4.12) — a suitability *value* and a positive abundance index at that cell in
that week, not a file that exists somewhere.


## 2026-12-25 — Anne Scharf · Three variants per species, and the demonstration species

`04_species_spread.R` runs the chain from the start pixel three times, so what
each data set contributes can be seen on its own:

1. **kernel** — movement only. No habitat and no land mask, so probability
   crosses the sea exactly as the fitted kernel says. The baseline, never a
   result on its own.
2. **kernel + hsm** — suitability choosing among the cells the bird can reach
   (`conv_day()`, the reachable-set normalisation of 2026-12-21).
3. **kernel + viraemia** — the kernel chain, each day scaled by `W(s,d)`.

Variants 1 and 3 share surfaces (3 is 1 reweighted), so two chains run per
species. All three run the same number of days, `ceiling(L + D)` capped at 5,
or they could not be compared.

**The species are a setting** (`species_per_site`), not a result. The three per
site are an *assistant choice* (marked as such), picked from the species 03 found
at each pixel to span the two axes that drive the chain — step length and roost
fidelity — while keeping a real tracking sample and a non-trivial abundance:
Haringvliet *Anas platyrhynchos*, *Larus ridibundus*, *Anser anser*; Valle
Averto *Anas platyrhynchos*, *Sturnus vulgaris*, *Larus ridibundus*; Doñana
*Phoenicopterus roseus*, *Plegadis falcinellus*, *Ciconia ciconia*.

Measured, last day, 90 % of the probability within: mallard 8.1 km (5.6 with
habitat), black-headed gull 64.7 (45.9), white stork 113.7 (62.5). **Habitat
always pulls the spread in**, hardest for the wide-ranging species.


## 2026-12-25 — assistant · `conv_day()` carried into `00_kernel_functions.R`, and 04 checks itself with `check_1`'s identities

Two carry-overs from the archive, both the rebuild plan's own instruction:

- **`conv_day()`** (the habitat-weighted day) came over with the comment warning
  against global renormalisation kept verbatim, its settings globals turned into
  arguments. It is the only shared file this session changed.
- **The closed-form checks of `check_1_convolution_synthetic.R`** now run inside
  04, on the real species and the real grid, into `chain_checks.csv`:
  `sum(K) == F_trunc(radius)`; **day-1 roost == `K_roost`** (a point source must
  reproduce the kernel); and the roost after *d* nights against an independent
  **Monte Carlo** of the same mixture, with `check_1`'s tolerance rule — the
  larger of 5 % and half a cell at that distance, and *not resolvable* rather
  than *failed* below one cell. 96 checks, 73 passed, 0 failed, 23 not
  resolvable; worst Monte Carlo q90 error 9.8 %.

The second check fails at 2.4e-9 when compared against the written `.tif` and
passes at 3e-16 against the surface in memory: the rasters are float32. It is
done in memory, and the header says why — a reader would otherwise "fix" the
tolerance.

Also from `check_10`: the start pixel is now in the output path
(`Donana__p-62208_+369042/`), because two runs from different pixels used to
overwrite each other; figures read only from disk and are wrapped so one heavy
species cannot take another's figures down; `redraw` rebuilds them without
recomputing; and `run_settings.csv` records what each folder was made with.


## 2026-12-25 — assistant default, NOT CONFIRMED · 04 writes a cumulative layer, which answered question 3.15 said not to build

`04` writes, beside the per-day surfaces, a cumulative layer per variant:
`1 − ∏(1 − p_d)` for the two probability variants and `Σ p_d·W(s,d)` for the
viraemic one. **This contradicts the answer recorded on 2026-12-24** (question
3.15: *"where the virus IS on day n"*, the cumulative layer is **not** built).
It was written before that row was re-read, and it is flagged here rather than
left to be found.

It is an **extra**, not a replacement: every per-day surface is written and
measured exactly as 3.15 requires, nothing downstream reads the cumulative file,
and no statistic is derived from it. Two ways out — delete it, or keep it as a
clearly-labelled extra. **Anne Scharf decides.** The quantity also rests on an
approximation that is new to the record and is now open question 3.16: the days
are treated as independent, which they are not — one bird, one trajectory — so
it is an upper bound, tight only while the per-day values are small.


## 2026-12-25 — Anne Scharf · `00_settings.R` is stripped to what is used today, and will be grown back one entry at a time

Following the move out of the archive. Decided rather than keep the file whole:
**"this is the safest option to not accidentally carry old stuff along."** The
risk was not the file size but silent inheritance — every constant left in it is
a decision of the first build that the rebuild would adopt without anyone
choosing it again.

**1327 lines and 127 objects down to 121 lines and 12 objects.** What stayed was
not chosen by eye. `02_download_layers.R` is the only script that sources this
file, and `codetools::findGlobals` on it names exactly five variables —
`ghsl_dir`, `ghsl_epoch`, `proba_raw_dir`, `ramsar_file`, `urban_extent` — plus
`region_name`, which the automatic scan missed because the original assigned it
inside a conditional, and the function `grid_template()` with its own
dependencies (`grid_template_file`, `hsm_grid`, `hsm_dir`, `hsm_set`,
`hsm_month`).

A first pass using `all.names` found only 9 of the needed objects and would have
produced a broken file: it does not descend into a function's **default
arguments**, so `hsm_grid`'s `month = hsm_month, set = hsm_set, dir = hsm_dir`
were invisible. The closure was redone with a deliberately over-inclusive
word-boundary scan and then checked against `findGlobals`.

Two things were simplified rather than copied:

- **`hsm_grid()` lost its `reg` argument.** `grid_template()` only ever called
  it with `reg = NULL`, so the region branch was dead code — and it was the one
  thing dragging in `get_region()`, the site table and the country-code
  handling.
- **`hsm_set` and `hsm_month` are plain constants** (`"2025"`, `1`). They were
  derived from `outbreak_date`, which tied the grid to a site. They choose which
  suitability map supplies the GRID GEOMETRY and nothing else — any map does,
  they all share one grid — and they are **not** the per-place dates of the new
  aim, which remain open question 1.7.

Verified: the file sources to 12 objects, `grid_template(ext = urban_extent)`
returns the expected 4320 x 4980 grid at 1/120 degree, EPSG:4326, extent
-10, 31.5, 35, 71, and `hsm_grid()` reading a real map gives the same geometry
as the cached template. Every name `02` uses now resolves except `terra`
functions, which it loads itself. **`02` was not run**: it downloads about a
gigabyte from the JRC and RSIS.

The header lists what is deliberately absent — sites, region, run hashing,
`start_weight`, the weighting switches, the kernel constants — so nobody hunts
for them. The full original stays reachable: the file was moved with `git mv`,
so `git log --follow spillover/scripts/00_settings.R` reaches it.


## 2026-12-25 — Anne Scharf · The two scripts that create or obtain `spillover/data/` come back out of the archive

Asked for: the scripts needed to create or obtain what sits in
`spillover/data/`. Going through `data/README.md` folder by folder, there are
exactly **two**, and both are now back in `spillover/scripts/` (moved with
`git mv`, so history follows):

- **`02_download_layers.R`** — the only script that *obtains* anything in
  `data/`: `ghsl/` (GHS-SMOD and GHS-POP from the JRC), `ramsar/` (the site
  polygons from the RSIS GeoServer) and `ERProbaLLC2019Water/` (the Copernicus
  PROBA water layer). Delete a folder and it fetches it again.
- **`00_settings.R`** — needed, not optional: `02` sources it at line 87 from
  that exact live path, and `grid_template()`, which writes
  `data/grid_template_1km.tif`, is defined in it (line 1250).

Everything else in `data/` is **delivered, not generated**, so no script
exists to move: `kernels/` (Nina), `abundance/` (eBird plus the project's
compilation), `estimated_WNV_infection_parameters/` (Alex), `hsm_maps/` (a copy
of `hsm/results/maps/`). One exception worth naming: `europe/Europe.gpkg` **is**
script-made, but by `hsm/scripts/01_study_area.R`, which lives in the read-only
`hsm/` tree and was never in the spillover archive, so it stays where it is.

`archive/README.md` now strikes both rows through and says where they went, so
the index does not claim to hold scripts it no longer has.

**Left open on purpose.** `00_settings.R` came back whole — 1327 lines carrying
the entire first build: the four report sites, region handling, run hashing, the
weighting comparison, Esri land cover. The rebuild plan calls for a stripped
version (places instead of sites; no Ramsar/PROBA block, `start_weight`,
`site_id` or `--weights=`). Moving it wholesale makes the OLD settings the live
ones, which is a bigger change than it looks and was not decided here. It loads
cleanly (125 objects, `grid_template()` present) and `02` parses against it.


## 2026-12-25 — Anne Scharf · A *medium step* pair is added, so the roost dial can be seen above the pixel

The "short step" pair (median 0.145 km) is a real but extreme case: only **32 of
the 191** tracked species have a typical daily step under one grid cell. At that
size the model cannot draw the second dial at all — *brevivagans* relocates
every night yet keeps **94.5 %** of its probability in the start cell, and every
distance it reports is 0.0 km. Roost fidelity 1 and roost fidelity 0 therefore
produce visually identical maps, which defeats the purpose of the pair.

Added `Synthavis mediofidelis` and `Synthavis mediovagans` at a median step of
**3.243 km — the median typical daily step of all 191 real species**, and 3.5
cells on the 0.927 km grid. The narrow tail of the short pair is kept
(`sdlog` 0.535), so **only the step-length dial moves** and the comparison stays
clean. These are now the clearest demonstration in the set: `mediofidelis` is
frozen at 6.5 km on all five days, `mediovagans` grows 9.3 → 16.0 km over 4125
to 12 085 cells. Same movement, and only one of them spreads anything.

Recorded for whoever edits the generator next: there is **one** `set.seed()`
before the drawing loop, so the species share a random stream. The new pair was
**appended**, never inserted, and the first six were verified unchanged
afterwards. Inserting a case would silently redraw everything below it.

## 2026-12-25 — Anne Scharf · The start cross is drawn on the day 1 panel only

It was on every panel and was read as "where the bird starts that day". It is
not: from day 2 the starting point is no longer a point but the previous day's
whole roost map, drawn in the panel above. Restricted to the day 1 panel by
giving the point the facet variable. Distances in `chain_stats.csv` are still
all measured from it.

Two related things were written into
[`../spillover/docs/synthetic_species.md`](../spillover/docs/synthetic_species.md)
as caveats rather than being left to be rediscovered:

- **The modal cell is the start cell for every wandering species from night 2
  on**, and it means nothing. The start cell is simply reachable by the most
  combinations of moves. `longivagans` shows the clean version: after one night
  its start cell is *empty* (dropped below `min_p`) and the peak sits on a ring
  **107 km** out, but from night two the start cell leads again. What separates
  the species is how much probability sits there — 0.945 for `brevivagans`
  against 0.0000018 for `longivagans`.
- A scale bar is drawn on every panel (`ggspatial::annotation_scale`), because
  the figures span 3 km to 900 km and degrees of longitude tell the eye nothing.

## 2026-12-25 — assistant default · Two figure captions were saying things that were not true

Found when the scale bar made the panels legible. Both are fixed; recorded
because both were confidently wrong rather than merely unclear.

- "ROOST row looks empty" fired for every `stay = 1` species, including
  `brevifidelis`, whose single roost cell is plainly visible as a black square
  because its window is only 3 km across. Now conditional on the window being
  wide enough to actually hide it (`window_cells > 50`).
- The roost-threshold artefact note fired for fidelity-1 species, where it is
  meaningless: it describes roost **moves**, and those birds never move their
  roost. Now restricted to the wandering species.


## 2026-12-24 — Anne Scharf · The day-n surface is where the virus IS on day n; nothing is accumulated (answers open question 3.15)

Asked because the aim says *probability of virus arriving*, which reads as
cumulative, while the archived model propagates a per-day surface. **Decided:
as the code already is.** Each day stands on its own, nothing is carried over
and added up, and the surface is renormalised each day.

What that means concretely, so nobody has to re-derive it from the code:

- `reach_d` is **where the bird could be on day d**, not where the virus has
  arrived by day d. Every day's surface sums to exactly 1; it is a conditional
  location distribution, not an arrival probability.
- The chain renormalises **twice a day**, not once at the end:
  `conv_day_kernel()` rescales to sum 1 after the convolution (the tail past the
  window edge pushed back inward, the `tail_quant = 0.999` convention), then
  drops cells under `min_p = 1e-12`, trims and rescales again. Over five days
  that is twenty renormalisations.
- Only the **roost** normalisation compounds, because `roost_d` carries into the
  next day. The **reach** is a dead end, rebuilt from that day's roost and never
  convolved from, so its normalisation cannot accumulate.

Visible in `check_1`: for the `stay = 1` species the day-5 map equals the day-1
map **exactly** (difference 0.000). Under a cumulative reading that is
impossible. Their roost never moves, so each day is the same excursion out and
home again — the chance of being 249 km out on day 5 is the chance of being
there on day 1, not five chances added together.

Consequences, which were part of the question: **P(urban) is not monotone in
time**, and the cumulative layer `1 − ∏(1 − P_d)` is **not** built, so no extra
raster per day. Open question 5.5 ("which level counts as reached") keeps its
per-day meaning. Unblocks `06`, `08`, `09` and `11`.

## 2026-12-24 — Anne Scharf · `check_1` starts at the origin (0, 0), not at a real place

The convolution check was starting from a Doñana pixel (−6.3033, 36.9445).
Changed so it does not look like a result for Doñana: it is a conceptual check
of the convolution on species that were drawn, not observed.

Two things follow. The start cell is now centred **exactly on the requested
point** instead of being snapped to a cell of `grid_template_1km.tif`, because
0,0 lies outside that template's extent (35–71 °N); the template is still read,
but only for cell size and CRS. And at the equator the cell is **square,
0.927 × 0.927 km**, where at Doñana it was 0.741 × 0.927 — so no result of the
check is a latitude artefact. Output moved to
`results/checks/convolution_synthetic/origin_0_0/`. `--start=lon,lat` still
takes any real pixel.

## 2026-12-24 — assistant default · A grid is not asked for more precision than its cells can give

In `check_1` the convolution is compared with an independent Monte Carlo of the
same d-fold sum. A flat 5 % tolerance **failed** `caudavagans` day-5 q50 (6.1 %)
once the cell became square — wrongly: distances on a grid are quantised in
steps of about one cell, so a quantile at 4.4 km on a 0.93 km cell carries an
unavoidable discretisation error near 15 %. The 5 % was unachievable, and the
check was recording discretisation as a convolution error.

The tolerance now scales: **whichever is larger, 5 % or half a cell at that
distance**. Below one cell the convolution can only answer 0, so no comparison
is made and the row is reported as "not resolvable" rather than passed or
failed — that is archived open question 3.12 appearing concretely. This
replaced an arbitrary three-cell rule. Marked as an assistant default: the
principle is not in question, the half-cell constant is open to being overruled.

## 2026-12-24 — assistant default · Roost fidelity of 1 is made runnable: two bugs in the shared kernel code

Implementing the decision of 2026-12-23 (fidelity 1 is written honestly rather
than as `0.999`) exposed two faults in the ported code, both unreachable before
because the old code refused `stay = 1`:

- `kernel_matrix()` rejected `stay >= 1`. It now returns the 1 × 1 point mass
  directly, which is both the honest kernel of a bird that never relocates and
  cheaper: convolving with it leaves the surface and its extent untouched.
- `conv_fft()` dropped its matrix dimensions to a bare scalar when a 1 × 1
  surface met that 1 × 1 kernel, so the next day failed with a non-numeric
  argument. Fixed with `drop = FALSE`.

A new exact check guards the day indexing: with `stay = 0`, `K_roost` **is**
`K_move`, so day d+1's roost must equal day d's reach cell for cell. It passes
at 0.0 on all 12 pairs.

## 2026-12-24 — Anne Scharf (asked) · Every figure says which row is which, and what makes each species different

Two readability faults in `check_1`'s figures, both reported by the person
reading them. The maps are now two stacked rows sharing one window and one
colour scale, labelled down the left — **ROOST**, where it sleeps at the end of
that day, which the next day is built from, and **REACH**, where it can be
during that day, a read-out nothing is built from. Columns are `day 1 … day 5`.

And every species now carries its own numbers in the subtitle (case, median
step, `sdlog` with the tail in words, roost fidelity in words), because the old
caption collided: "lognormal, roost fidelity 1" was equally true of
`brevifidelis` and `caudafidelis`, which behave nothing alike — one never leaves
its cell, the other reaches 467 km.

One trap recorded so it is not rediscovered: for a `stay = 1` species the roost
row **renders as solid grey**. All the probability is in one cell inside a
900 km window and disappears when the figure is downsampled. It reads as missing
data when it is in fact complete certainty, so the caption now says so.


## 2026-12-23 — Anne Scharf · The synthetic species are set to the measured extremes of the real kernels, and a tail pair is added

Measured over all 191 delivered species by the new
`spillover/scripts/summarise_real_kernels.R`, which writes one row per species
to `spillover/results/kernels/real_kernel_ranges.csv` (not in git) so the six
numbers in the generator can be re-derived instead of remembered. Conventions
are the archived `04`'s: non-migratory steps, `sl_max`, roost pairs one day
apart within a deployment, `stay_km` = 0.5. Verified against
`archive/results/kernels/step_stats/r999941/kernel_step_stats_nsd_TRUE_sl_max.csv`
— on the 99 species that table also covers, every shared statistic agrees to
the last digit.

| | real minimum | real maximum |
|---|---|---|
| median step | 0.145 km (*Centropus grillii*) | 147.2 km (*Fulmarus glacialis*) |
| q99.9 step | 0.758 km (*Tragopan satyra*) | 1630 km (*Limosa haemastica*) |
| q99.9 / median | 2.1 | 1926 (*Gallinago gallinago*) |
| `stay_share` | 0.000 (*Calonectris diomedea*) | 0.9933 (*Tragopan satyra*) |

The set grows from four species to **six**, each parameter a real extreme and
each `sdlog` solved rather than chosen:

| species | median step | sdlog | q99.9 | fidelity |
|---|---|---|---|---|
| *S. longifidelis* / *longivagans* | 147.2 km | 0.400 | 507 km | 1 / 0 |
| *S. brevifidelis* / *brevivagans* | 0.145 km | 0.535 | 0.76 km | 1 / 0 |
| *S. caudafidelis* / *caudavagans* | 0.145 km | 2.447 | 279 km | 1 / 0 |

Four decisions inside that:

* **The long pair stops at a 507 km tail, not the real maximum of 1630 km.**
  1630 km needs a 4407 × 4407 kernel (19.4 M cells), twice the most expensive
  real species ever run (*Numenius phaeopus*, 3279², 10.8 M). 507 km is
  *Fulmarus*'s own tail and costs 1371² (1.9 M). The long pair therefore
  brackets the median extreme and **not** the tail extreme.
* **The tail gets its own pair** (*caudafidelis* / *caudavagans*), at exactly
  the short pair's median so the only difference is `sdlog`. Tail heaviness is
  a separate axis in the real data — the extreme medians come with tame tails,
  and the heaviest tails belong to short-median species — and it is what the
  truncation rule throws away and renormalises **inward**, so it is the part of
  the kernel a risk product is most likely to get wrong.
* **The unnatural corners are kept on purpose.** Step length and roost fidelity
  are anti-correlated in the real data (Spearman −0.69), so "long step + always
  the same roost" and "short step + never the same roost" barely exist. Asked
  whether to drop them: *"keep as is, it is for a conceptual purpose, it does
  not have to represent nature."*
* **An artefact to carry into the plot legends.** For a species whose whole
  kernel is sub-kilometre, "moves its roost more than 500 m every night" asks
  for an extreme slice of its own distribution: only 1.0 % of
  *S. brevivagans*'s draws clear the threshold, so its roost moves pile up just
  above 0.5 km — about one grid cell a night — instead of spreading over the
  kernel. That is the 0.5 km threshold, not a behaviour. It is quantified per
  species as `p_move_above_stay_km` in `synthetic_kernel_truth.csv` (1.000 long,
  0.010 short, 0.306 heavy tail) and **must appear in legends and captions**
  showing these species. Agreed 2026-12-23: *"keep this artifact in mind, and
  add it afterwards to plot legends and so on."*

Verified on the written set: CSV headers byte-identical to the delivered
kernels, lognormal recovered as the best of five families for all six species,
and `stay_share` exactly 1, 0, 1, 0, 1, 0. The exactness needed a 1 % margin on
the conditioning threshold — without it the short vagrant measured 7 × 10⁻⁴,
because its draws sit within metres of 0.5 km and re-measuring on the sphere
tipped two of them under. **Known weakness:** the heavy-tail pair's fit recovers
its parameters loosely (median 0.108 against 0.145 km, `sdlog` 2.62 against
2.447 for *caudafidelis*) — that is what estimating a 1926-fold tail from 3000
steps does, and the real heavy-tail species have far fewer (*Gallinago* 910,
*Crex crex* 163). Both the drawn and the recovered values are in the truth table.

## 2026-12-23 — Anne Scharf · One synthetic kernel set, and roost fidelity of 1 is written honestly

The first script of the rebuild is not a chain step: `make_synthetic_kernels.R`,
which writes four invented species whose truth is known, so the convolution can
be understood and tested against a closed-form answer before any real data is
involved. The four are the corners asked for — long / short maximum daily step ×
always / never returning to the same roost:

| species | median step | roost fidelity |
|---|---|---|
| *Synthavis longifidelis* | 25 km | 1 (always the same roost) |
| *Synthavis longivagans* | 25 km | 0 (never) |
| *Synthavis brevifidelis* | 0.8 km | 1 |
| *Synthavis brevivagans* | 0.8 km | 0 |

**Decided against the `--maxstay=0.999` workaround, and the second folder with
it.** The archived `check_12_synthetic_kernels.R` had been run twice, producing
`kernels_synthetic` (fidelity 1) and `kernels_synthetic_runnable`
(fidelity 0.999) — confusing, and for a bad reason. A bird that always returns
to the same roost has `K_roost = δ₀`: its roost surface never spreads, so
`roost_d = roost_0` for every day and each day's reach map is the same single
excursion around the start cell. That is a perfectly well-defined chain, and the
cleanest possible test of the convolution. The archived code could not run it
only because it recovers the excursion kernel as
`K_move = (K_roost − stay·δ₀)/(1 − stay)`, which divides by zero at `stay = 1`,
and because `kernel_matrix()` refuses `stay >= 1`. That is **a gap in the code,
not in the data**: `K_move` can be built directly with `stay = 0` instead of
subtracted back out. The generator now writes the honest value, there is one
output folder, and the new chain is expected to cope. Recorded here because the
rebuilt `00_kernel_functions.R` must not simply copy the old guard across.

**The generator sources nothing from the pipeline** (assistant's default, not
confirmed): it repeats `L_km = 0.05`, `stay_km = 0.5` and `R_earth_km` as its own
constants, with a comment saying they must stay equal to `00_settings.R`. Test
data that imports the settings of the thing it tests cannot contradict it, and
`00_settings.R` does not exist yet in the rebuilt `scripts/`.

Verified on the written set: all three CSV headers are byte-identical to
`spillover/data/kernels/Studies/Anas_platyrhynchos/`, all four delivered
`fit_id`s are present, `lognormal` is recovered as the best family for all four
species (meanlog 3.2189 → 3.2454 / 3.2100, −0.2231 → −0.2304 / −0.2429), and the
measured `stay_share` is exactly 1, 0, 1, 0. Output:
`spillover/local/kernels_synthetic/` (not in git, rebuildable in seconds).

## 2026-12-23 — Anne Scharf · The aim is narrowed to one pixel, all four data sets, one weighting

`CLAUDE.md` was rewritten the same day as the clean slate. The model now starts
from **one pixel** of a wetland at each of 3–4 selected places, with a monofocal
WNV detection, and gives the **probability of the virus arriving in the
surrounding pixels** day by day, the number of days set by each species'
viraemic response. Only species with **all four** of kernel, habitat
suitability, abundance and viraemic response are included. The deliverable shows
**selected contrasting species first** — differing in movement and roost
fidelity — and then the whole community. Kernels stay a convolution.

Three things follow, and are decisions in their own right:

* **The wetland-wide start is gone**, and with it script 03 and the whole
  Ramsar/PROBA wet-cell apparatus (`wet_source`, `start_weight`, `select_site()`,
  `site_id`/`site_pattern`). This answers open questions 1.5 and 1.3 and makes
  7.7 moot. Whether any wet layer survives as a lookup or a check is deferred
  (new question 1.6).
* **The two-weighting comparison ends.** One species set and one weighting mean
  `--weights=`, `weight_tag()`, `weight_label()`, 08's two-file loop and the
  whole of script 13 go. This retires the "second step" of the original project
  plan — abundance is no longer an alternative weighting but a required data
  layer. Recorded as a decision against, not dropped silently.
* **The four-way filter becomes the premise**, which settles 4.11 (decided
  2026-12-23, never implemented). Measured by the archived `14_data_coverage.R`:
  **69 of the 191 kernel species have all four in every month May–October**, 13
  in some months, 109 never. Taxonomy (6.1) must be settled with it, and
  carrying `14` forward as the gate does that, since it already applies 01's
  synonym list to all four sources while `kernel_species()` never did.

**The plan for the new chain is `spillover/docs/rebuild_plan.md`** — twelve
scripts, each naming what it is rebuilt from, plus what is retired and what is
kept as a check. It is a plan, not a decision: nothing in `scripts/` exists yet,
and Anne Scharf is building it script by script.

Two findings from reading the archive that the rebuild should not rediscover:
`05_kernel_day1_surface.R` must **not** come back, because it normalises day 1
globally while `conv_day()` normalises inside each origin's reach — the two
agreed at Doñana only by coincidence of a many-cell start, and from a single
pixel they will not. And the four case species do not survive the four-way
filter: *Tetrax tetrax* and *Numenius phaeopus* are not among the 69.

**Four questions were asked and deliberately deferred** — *"ask the question
later again when relevant"* — to be taken as each script is built: 1.6 (does any
wet layer survive), 3.15 (is the day surface per-day or cumulative), 3.8
(the centre-of-pixel start bias, reopened and promoted to 🔴 because a single
pixel no longer dilutes it) and 4.12 (is the four-way filter tested globally or
at the pixel). They are rows in `spillover/docs/open_questions.md`, which was
rebuilt the same day carrying every still-live question forward **with its
original number**.

## 2026-12-23 — Anne Scharf · The spillover model starts again from a clean slate

Every script, check and document in `spillover/scripts/` and `spillover/docs/`
was moved unchanged into **`spillover/archive/`** (`archive/scripts/`,
`archive/docs/`, with the older `docs/archive/` nested inside it), so the model
can be rebuilt step by step for a new, narrower aim. `archive/README.md` indexes
what is there and names the pieces worth reusing. Git history follows the files:
they were moved with `git mv`, so `git log --follow` still works.

Not archived, and still live: `spillover/docs/kernels/` (the correspondence with
the kernel developer — true whatever the aim), `spillover/data/` and its
`README.md`, `collaboration/`, and the two orientation READMEs, which are
rewritten for the new aim rather than restarted. `spillover/results/` (8.8 GB,
not in git) followed the scripts into `spillover/archive/results/` the same day;
the new chain writes to a fresh `spillover/results/`, and the old outputs stay
readable, identified as always by the `run_hash` in their `run_settings.csv`.
**`hsm/` is not touched at all**: it may be read, never modified.

Nothing is reversed by this. Every decision below still stands as the record of
why the first build was the way it was, and the rebuild is expected to inherit
most of them — in particular convolution instead of random points (2026-12-15),
suitability as a choice among reachable cells (2026-12-21), the reachability
envelope reading of `sl_` (2026-12-16) and real-tracking-data kernels only
(2026-12-15). A decision that the new aim actually overturns gets its own entry
here when that happens.

**Handover:** `spillover/scripts/` and `spillover/docs/` are empty but for
`docs/kernels/`. Nothing runs until the new chain is written. The new aim itself
is not yet written down here — it goes in the next entry, with the first
scripts.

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

## 2026-12-22 — assistant default, recorded late · The tail is cut at the empirical 99.9 %, not at the largest observed step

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

A download script fetches both data sets the chain needs but does not make —
the PROBA/Copernicus surface water of Zenodo 11164943 and the GHSL layers — so
`spillover/data/` can be rebuilt without anyone downloading anything by hand.
*(2026-12-28: the first sentence of this entry read "02 was
`02_download_layers.R` and is now `02_download_layers.R`", which says nothing —
a renumbering sed sweep rewrote both halves. git shows the file was added at
`spillover/scripts/02_download_layers.R`; it is `01_download_layers.R` today,
and the layers it fetches are read by 05, 08 and 09.)* `--skip=proba` and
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
